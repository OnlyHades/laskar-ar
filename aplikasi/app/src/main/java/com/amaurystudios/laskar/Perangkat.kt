package com.amaurystudios.laskar

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.hardware.camera2.CameraCaptureSession
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CaptureRequest
import android.hardware.camera2.CaptureResult
import android.hardware.camera2.TotalCaptureResult
import android.net.ConnectivityManager
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.os.SystemClock
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.util.Log
import android.util.Range
import android.util.Size
import android.view.WindowManager
import androidx.annotation.OptIn
import androidx.camera.camera2.interop.Camera2CameraInfo
import androidx.camera.camera2.interop.Camera2Interop
import androidx.camera.camera2.interop.ExperimentalCamera2Interop
import androidx.camera.core.Camera
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy
import androidx.camera.core.resolutionselector.AspectRatioStrategy
import androidx.camera.core.resolutionselector.ResolutionSelector
import androidx.camera.core.resolutionselector.ResolutionStrategy
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.core.content.ContextCompat
import androidx.lifecycle.LifecycleOwner
import com.google.mediapipe.framework.image.BitmapImageBuilder
import com.google.mediapipe.tasks.core.BaseOptions
import com.google.mediapipe.tasks.vision.core.RunningMode
import com.google.mediapipe.tasks.vision.objectdetector.ObjectDetector
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.SignalInfo
import org.godotengine.godot.plugin.UsedByGodot
import java.net.Inet4Address
import java.net.NetworkInterface
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Jembatan antara permainan (Godot) dan HP: kamera belakang, sensor gerak, pendeteksi orang, getar, dan Wi-Fi.
 * Gambar kamera hanya dipakai di HP ini; tidak pernah disimpan atau dikirim ke mana pun.
 */
class Perangkat(godot: Godot) : GodotPlugin(godot), SensorEventListener {

    override fun getPluginName() = "LaskarPerangkat"

    override fun getPluginSignals() = setOf(
        SignalInfo("izin_kamera", Boolean::class.javaObjectType),
        SignalInfo("kamera_gagal", String::class.java),
    )

    private val konteks: Context get() = activity!!.applicationContext

    // ---------------------------------------------------------------- izin

    @UsedByGodot
    fun punyaIzinKamera(): Boolean =
        ContextCompat.checkSelfPermission(konteks, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED

    @UsedByGodot
    fun mintaIzinKamera() {
        if (punyaIzinKamera()) {
            emitSignal("izin_kamera", true)
            return
        }
        runOnUiThread { activity?.requestPermissions(arrayOf(Manifest.permission.CAMERA), KODE_KAMERA) }
    }

    override fun onMainRequestPermissionsResult(requestCode: Int, permissions: Array<out String>?, grantResults: IntArray?) {
        if (requestCode == KODE_KAMERA) {
            emitSignal("izin_kamera", grantResults?.firstOrNull() == PackageManager.PERMISSION_GRANTED)
        }
    }

    // ---------------------------------------------------------------- sensor gerak

    private val riwayat = RiwayatArah()
    private val putaran = FloatArray(3)
    private var sensorNyala = false
    private var adaGiroskop = false

    @UsedByGodot
    fun mulaiSensor(): Boolean {
        if (sensorNyala) return adaGiroskop
        val sm = konteks.getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val arah = sm.getDefaultSensor(Sensor.TYPE_GAME_ROTATION_VECTOR) ?: sm.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        val giro = sm.getDefaultSensor(Sensor.TYPE_GYROSCOPE)
        adaGiroskop = arah != null && giro != null
        arah?.let { sm.registerListener(this, it, SELANG_SENSOR) }
        giro?.let { sm.registerListener(this, it, SELANG_SENSOR) }
        sensorNyala = arah != null
        return adaGiroskop
    }

    private fun hentikanSensor() {
        if (!sensorNyala) return
        (konteks.getSystemService(Context.SENSOR_SERVICE) as SensorManager).unregisterListener(this)
        sensorNyala = false
    }

    private val kuat = FloatArray(4)

    override fun onSensorChanged(e: SensorEvent) {
        when (e.sensor.type) {
            Sensor.TYPE_GYROSCOPE -> synchronized(putaran) { e.values.copyInto(putaran, 0, 0, 3) }
            else -> {
                SensorManager.getQuaternionFromVector(kuat, e.values)
                riwayat.tambah(e.timestamp, kuat[1], kuat[2], kuat[3], kuat[0])
            }
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit

    /** [x, y, z, w, putaranX, putaranY, putaranZ] dalam sumbu HP tegak; kosong kalau sensor belum memberi data. */
    @UsedByGodot
    fun orientasi(): FloatArray {
        val q = riwayat.terakhir() ?: return FloatArray(0)
        return synchronized(putaran) { floatArrayOf(q[0], q[1], q[2], q[3], putaran[0], putaran[1], putaran[2]) }
    }

    // ---------------------------------------------------------------- kamera

    private class Bingkai(val lebar: Int, val tinggi: Int) {
        val y = ByteArray(lebar * tinggi)
        val uv = ByteArray(lebar * tinggi / 2)
        var arah = floatArrayOf(0f, 0f, 0f, 1f)
        var nomor = 0
        var putar = 0
        var zoom = 1f
        var terang = 0f
        var tunda = 0f
    }

    private var pelaksana: ExecutorService? = null
    private var penyedia: ProcessCameraProvider? = null
    private var kamera: Camera? = null
    private val kunci = Any()
    private var bingkai: Array<Bingkai>? = null
    private var siap: Bingkai? = null
    private var nomorBingkai = 0
    private var sudut = 65f
    private var tampung = arrayOf(ByteArray(0), ByteArray(0))
    @Volatile private var zoomDiminta = 1f
    @Volatile private var zoomBerlaku = 1f
    @Volatile private var zoomSejak = 0L
    @Volatile private var tengahNs = Lensa.tengahGambar(null, null)

    @UsedByGodot
    fun mulaiKamera() {
        if (!punyaIzinKamera()) {
            emitSignal("kamera_gagal", "izin")
            return
        }
        runOnUiThread {
            val masa = ProcessCameraProvider.getInstance(konteks)
            masa.addListener({
                try {
                    pasangKamera(masa.get())
                } catch (e: Exception) {
                    Log.e(TANDA, "Kamera gagal dibuka", e)
                    emitSignal("kamera_gagal", e.message ?: "tidak diketahui")
                }
            }, ContextCompat.getMainExecutor(konteks))
        }
    }

    @OptIn(ExperimentalCamera2Interop::class)
    private fun pasangKamera(p: ProcessCameraProvider) {
        penyedia = p
        p.unbindAll()
        val ukuran = ResolutionSelector.Builder()
            .setAspectRatioStrategy(AspectRatioStrategy.RATIO_16_9_FALLBACK_AUTO_STRATEGY)
            .setResolutionStrategy(ResolutionStrategy(Size(1280, 720), ResolutionStrategy.FALLBACK_RULE_CLOSEST_LOWER_THEN_HIGHER))
            .build()
        val pembangun = ImageAnalysis.Builder()
            .setResolutionSelector(ukuran)
            .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
            .setOutputImageFormat(ImageAnalysis.OUTPUT_IMAGE_FORMAT_YUV_420_888)
        Camera2Interop.Extender(pembangun)
            // Peredam goyang digeser-geser oleh HP sendiri dan membuat drone terlihat berenang, jadi dimatikan.
            .setCaptureRequestOption(CaptureRequest.CONTROL_VIDEO_STABILIZATION_MODE, CaptureRequest.CONTROL_VIDEO_STABILIZATION_MODE_OFF)
            .apply {
                val sedia = Camera2CameraInfo.from(p.getCameraInfo(CameraSelector.DEFAULT_BACK_CAMERA))
                    .getCameraCharacteristic(CameraCharacteristics.CONTROL_AE_AVAILABLE_TARGET_FPS_RANGES)
                Lensa.pilihLaju(sedia?.map { it.lower to it.upper }.orEmpty())?.let {
                    setCaptureRequestOption(CaptureRequest.CONTROL_AE_TARGET_FPS_RANGE, Range(it.first, it.second))
                }
            }
            .setSessionCaptureCallback(object : CameraCaptureSession.CaptureCallback() {
                override fun onCaptureCompleted(session: CameraCaptureSession, request: CaptureRequest, result: TotalCaptureResult) {
                    tengahNs = Lensa.tengahGambar(result.get(CaptureResult.SENSOR_EXPOSURE_TIME), result.get(CaptureResult.SENSOR_ROLLING_SHUTTER_SKEW))
                }
            })
        val analisis = pembangun.build()
        val ex = pelaksana ?: Executors.newSingleThreadExecutor().also { pelaksana = it }
        analisis.setAnalyzer(ex) { terima(it) }
        val k = p.bindToLifecycle(activity as LifecycleOwner, CameraSelector.DEFAULT_BACK_CAMERA, analisis)
        kamera = k
        val info = Camera2CameraInfo.from(k.cameraInfo)
        val besar = info.getCameraCharacteristic(CameraCharacteristics.SENSOR_INFO_PHYSICAL_SIZE)
        val fokus = info.getCameraCharacteristic(CameraCharacteristics.LENS_INFO_AVAILABLE_FOCAL_LENGTHS)?.firstOrNull()
        if (besar != null && fokus != null) sudut = Lensa.sudutMendatar(besar.width, besar.height, fokus, 16, 9)
    }

    @UsedByGodot
    fun hentikanKamera() {
        runOnUiThread {
            tundaan.removeCallbacksAndMessages(null)
            senter(false)
            penyedia?.unbindAll()
            kamera = null
        }
        synchronized(kunci) { siap = null }
    }

    private fun terima(gambar: ImageProxy) {
        gambar.use { g ->
            val w = g.width and 1.inv()
            val h = g.height and 1.inv()
            val sedia = bingkai?.takeIf { it[0].lebar == w && it[0].tinggi == h }
                ?: Array(3) { Bingkai(w, h) }.also { bingkai = it }
            val f = synchronized(kunci) { sedia.first { it !== siap && it !== dipinjam } }
            val b = g.planes
            Yuv.salinBidang(b[0].buffer, b[0].rowStride, w, h, f.y)
            if (tampung[0].size < b[1].rowStride + 2) tampung = Array(2) { ByteArray(b[1].rowStride + 2) }
            Yuv.gabungUv(b[1].buffer, b[2].buffer, b[1].rowStride, b[1].pixelStride, w / 2, h / 2, f.uv, tampung)

            // Waktu gambar memakai jam yang berbeda di sebagian HP; samakan dengan jam sensor gerak.
            val sekarang = SystemClock.elapsedRealtimeNanos()
            val selisih = sekarang - System.nanoTime()
            val t0 = g.imageInfo.timestamp
            val t = if (Math.abs(sekarang - t0) <= Math.abs(sekarang - (t0 + selisih))) t0 else t0 + selisih
            f.arah = riwayat.pada(t + tengahNs) ?: f.arah
            f.tunda = ((sekarang - t) / 1e6f).coerceIn(0f, 999f)
            f.putar = g.imageInfo.rotationDegrees
            // Perbesaran lensa baru terlihat di gambar beberapa saat setelah diminta.
            if (zoomBerlaku != zoomDiminta && SystemClock.elapsedRealtime() - zoomSejak > 170) zoomBerlaku = zoomDiminta
            f.zoom = zoomBerlaku
            var jumlah = 0L
            var i = 0
            var n = 0
            while (i < f.y.size) {
                jumlah += f.y[i].toInt() and 0xff
                i += 997
                n++
            }
            f.terang = jumlah / (n * 255f)
            f.nomor = ++nomorBingkai
            synchronized(kunci) { siap = f }
            cariOrang(f)
        }
    }

    private var dipinjam: Bingkai? = null

    /**
     * Mengunci gambar terbaru untuk dibaca permainan.
     * [nomor, lebar, tinggi, putar, sudutMendatar, zoom, x, y, z, w, terang, tundaMs]; kosong kalau tidak ada gambar baru.
     */
    @UsedByGodot
    fun ambilBingkai(nomorLama: Int): FloatArray {
        val f = synchronized(kunci) {
            val s = siap
            if (s == null || s.nomor == nomorLama) return FloatArray(0)
            dipinjam = s
            s
        }
        return floatArrayOf(
            f.nomor.toFloat(), f.lebar.toFloat(), f.tinggi.toFloat(), f.putar.toFloat(), sudut, f.zoom,
            f.arah[0], f.arah[1], f.arah[2], f.arah[3], f.terang, f.tunda
        )
    }

    @UsedByGodot
    fun gambarY(): ByteArray = dipinjam?.y ?: ByteArray(0)

    @UsedByGodot
    fun gambarUv(): ByteArray = dipinjam?.uv ?: ByteArray(0)

    @UsedByGodot
    fun aturZoom(besar: Float) {
        val k = kamera ?: return
        val batas = k.cameraInfo.zoomState.value
        val z = besar.coerceIn(1f, batas?.maxZoomRatio ?: 1f)
        if (z == zoomDiminta) return
        zoomDiminta = z
        zoomSejak = SystemClock.elapsedRealtime()
        k.cameraControl.setZoomRatio(z)
    }

    @UsedByGodot
    fun zoomTerbesar(): Float = kamera?.cameraInfo?.zoomState?.value?.maxZoomRatio ?: 1f

    private val tundaan = Handler(Looper.getMainLooper())
    private val padamkan = Runnable { senter(false) }

    private fun senter(nyala: Boolean) {
        kamera?.takeIf { it.cameraInfo.hasFlashUnit() }?.cameraControl?.enableTorch(nyala)
    }

    @UsedByGodot
    fun punyaSenter(): Boolean = konteks.packageManager.hasSystemFeature(PackageManager.FEATURE_CAMERA_FLASH)

    /** Satu kedipan lampu, padam sendiri. Banyaknya kedipan dibatasi permainan (Alat.kedip_senter). */
    @UsedByGodot
    fun kedipSenter(ms: Int) {
        tundaan.removeCallbacks(padamkan)
        tundaan.post { senter(true) }
        tundaan.postDelayed(padamkan, ms.coerceIn(20, 150).toLong())
    }

    // ---------------------------------------------------------------- pendeteksi orang

    private var pendeteksi: ObjectDetector? = null
    private var pencari: ExecutorService? = null
    private val sibuk = AtomicBoolean(false)
    private var giliran = 0
    @Volatile private var cariLagi = 0L
    @Volatile private var cariNyala = false
    @Volatile private var hasil = FloatArray(0)
    private var nomorHasil = 0
    private val titik = IntArray(LEBAR_CARI * TINGGI_CARI)
    private val lukisan by lazy { Bitmap.createBitmap(LEBAR_CARI, TINGGI_CARI, Bitmap.Config.ARGB_8888) }

    @UsedByGodot
    fun aturPendeteksi(nyala: Boolean) {
        cariNyala = nyala
        if (!nyala || pendeteksi != null) return
        val ex = pencari ?: Executors.newSingleThreadExecutor { kerja ->
            // Sedikit mengalah kepada permainan. Utas milik pendeteksi ikut memakai prioritas ini.
            Thread({
                Process.setThreadPriority(PRIORITAS_CARI)
                kerja.run()
            }, "pencari-orang")
        }.also { pencari = it }
        ex.execute {
            if (pendeteksi != null) return@execute
            try {
                val pilihan = ObjectDetector.ObjectDetectorOptions.builder()
                    .setBaseOptions(BaseOptions.builder().setModelAssetPath("pendeteksi_orang.tflite").build())
                    .setRunningMode(RunningMode.IMAGE)
                    .setCategoryAllowlist(listOf("person"))
                    .setScoreThreshold(0.34f)
                    .setMaxResults(8)
                    .build()
                pendeteksi = ObjectDetector.createFromOptions(konteks, pilihan)
            } catch (e: Throwable) {
                // Permainan tetap jalan: pemain lain dikenali dari arah yang dikunci di awal.
                Log.e(TANDA, "Pendeteksi orang gagal dibuka", e)
            }
        }
    }

    private fun cariOrang(f: Bingkai) {
        if (!cariNyala || pendeteksi == null || SystemClock.elapsedRealtime() < cariLagi) return
        if (!sibuk.compareAndSet(false, true)) return
        // Bergantian: seluruh gambar, lalu bagian tengah yang diperbesar supaya orang yang jauh tetap terlihat.
        val tengah = giliran++ % 2 == 1
        val w = if (tengah) (f.lebar * 0.45f).toInt() else f.lebar
        val h = if (tengah) (f.tinggi * 0.45f).toInt() else f.tinggi
        val x0 = (f.lebar - w) / 2
        val y0 = (f.tinggi - h) / 2
        val balik = f.putar == 180
        Yuv.keArgb(f.y, f.uv, f.lebar, f.tinggi, x0, y0, w, h, LEBAR_CARI, TINGGI_CARI, titik, balik)
        val arah = f.arah
        val zoom = f.zoom
        val lx = w.toFloat() / f.lebar
        val ly = h.toFloat() / f.tinggi
        pencari!!.execute {
            val mulai = SystemClock.elapsedRealtime()
            try {
                lukisan.setPixels(titik, 0, LEBAR_CARI, 0, 0, LEBAR_CARI, TINGGI_CARI)
                val r = pendeteksi!!.detect(BitmapImageBuilder(lukisan).build())
                val d = r.detections()
                val o = FloatArray(9 + d.size * 5)
                o[0] = (++nomorHasil).toFloat()
                arah.copyInto(o, 1)
                o[5] = sudut
                o[6] = zoom
                o[7] = if (tengah) 1f else 0f
                o[8] = d.size.toFloat()
                d.forEachIndexed { i, x ->
                    val k = x.boundingBox()
                    val a = 9 + i * 5
                    o[a] = (1 - lx) / 2 + k.left / LEBAR_CARI * lx
                    o[a + 1] = (1 - ly) / 2 + k.top / TINGGI_CARI * ly
                    o[a + 2] = (1 - lx) / 2 + k.right / LEBAR_CARI * lx
                    o[a + 3] = (1 - ly) / 2 + k.bottom / TINGGI_CARI * ly
                    o[a + 4] = x.categories().firstOrNull()?.score() ?: 0f
                }
                hasil = o
            } catch (e: Throwable) {
                Log.e(TANDA, "Pencarian orang gagal", e)
            } finally {
                // Paling banyak 15 kali per detik, dan selalu istirahat sepertiga waktu supaya HP tidak panas lalu melambat.
                val lama = SystemClock.elapsedRealtime() - mulai
                cariLagi = mulai + maxOf(JEDA_CARI, lama * 3 / 2)
                sibuk.set(false)
            }
        }
    }

    /** [nomor, x, y, z, w, sudut, zoom, hanyaTengah, jumlah, (kiri, atas, kanan, bawah, yakin)...] dengan ukuran 0..1. */
    @UsedByGodot
    fun orangTerlihat(nomorLama: Int): FloatArray {
        val h = hasil
        return if (h.isEmpty() || h[0].toInt() == nomorLama) FloatArray(0) else h
    }

    @UsedByGodot
    fun pendeteksiSiap(): Boolean = pendeteksi != null

    // ---------------------------------------------------------------- getar, layar, jaringan

    private val penggetar: Vibrator by lazy {
        if (Build.VERSION.SDK_INT >= 31) (konteks.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
        else @Suppress("DEPRECATION") (konteks.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator)
    }

    @SuppressLint("MissingPermission")
    @UsedByGodot
    fun getar(ms: Int, kuat: Float) {
        if (ms <= 0) return
        val besar = if (penggetar.hasAmplitudeControl()) (kuat * 255).toInt().coerceIn(1, 255) else VibrationEffect.DEFAULT_AMPLITUDE
        penggetar.vibrate(VibrationEffect.createOneShot(ms.toLong(), besar))
    }

    @UsedByGodot
    fun jagaLayar(nyala: Boolean) = runOnUiThread {
        val w = activity?.window ?: return@runOnUiThread
        if (nyala) w.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON) else w.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    private var kunciSiaran: WifiManager.MulticastLock? = null

    /** Tanpa ini sebagian HP membuang pesan pencarian ruang dari HP lain. */
    @UsedByGodot
    fun dengarSiaran(nyala: Boolean) {
        if (nyala == (kunciSiaran != null)) return
        if (nyala) {
            val w = konteks.getSystemService(Context.WIFI_SERVICE) as WifiManager
            kunciSiaran = w.createMulticastLock("laskar").apply {
                setReferenceCounted(false)
                acquire()
            }
        } else {
            kunciSiaran?.release()
            kunciSiaran = null
        }
    }

    /** Daftar "alamat/siaran" untuk semua sambungan Wi-Fi dan hotspot, dipisah koma. */
    @UsedByGodot
    fun alamatJaringan(): String = try {
        NetworkInterface.getNetworkInterfaces().toList()
            .filter { it.isUp && !it.isLoopback && !it.name.startsWith("rmnet") && !it.name.startsWith("tun") && !it.name.startsWith("dummy") }
            .flatMap { n -> n.interfaceAddresses }
            .filter { it.address is Inet4Address && it.address.isSiteLocalAddress }
            .joinToString(",") { "${it.address.hostAddress}/${it.broadcast?.hostAddress ?: ""}" }
    } catch (e: Exception) {
        ""
    }

    @UsedByGodot
    fun pakaiWifi(): Boolean {
        val c = konteks.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        val k = c.getNetworkCapabilities(c.activeNetwork) ?: return false
        return k.hasTransport(android.net.NetworkCapabilities.TRANSPORT_WIFI)
    }

    // ---------------------------------------------------------------- daur hidup

    override fun onMainResume() {
        if (perluSensor) mulaiSensor()
    }

    private var perluSensor = false

    override fun onMainPause() {
        tundaan.removeCallbacksAndMessages(null)
        senter(false)
        perluSensor = perluSensor || sensorNyala
        hentikanSensor()
    }

    override fun onMainDestroy() {
        hentikanSensor()
        dengarSiaran(false)
        penyedia?.unbindAll()
        pelaksana?.shutdown()
        pencari?.shutdown()
    }

    private companion object {
        const val TANDA = "LaskarAR"
        const val KODE_KAMERA = 7101
        const val SELANG_SENSOR = 5_000
        const val LEBAR_CARI = 320
        const val TINGGI_CARI = 180
        const val JEDA_CARI = 60L
        const val PRIORITAS_CARI = 4
    }
}
