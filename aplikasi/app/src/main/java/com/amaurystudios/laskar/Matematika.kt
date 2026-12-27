package com.amaurystudios.laskar

import kotlin.math.abs
import kotlin.math.acos
import kotlin.math.atan
import kotlin.math.sin
import kotlin.math.sqrt

/** Riwayat arah HP, supaya setiap gambar kamera tahu arah HP tepat saat gambar itu diambil. */
class RiwayatArah(private val kapasitas: Int = 256) {
    private val waktu = LongArray(kapasitas)
    private val nilai = FloatArray(kapasitas * 4)
    private var jumlah = 0
    private var kepala = 0

    @Synchronized
    fun tambah(t: Long, x: Float, y: Float, z: Float, w: Float) {
        waktu[kepala] = t
        nilai[kepala * 4] = x
        nilai[kepala * 4 + 1] = y
        nilai[kepala * 4 + 2] = z
        nilai[kepala * 4 + 3] = w
        kepala = (kepala + 1) % kapasitas
        if (jumlah < kapasitas) jumlah++
    }

    @Synchronized
    fun terakhir(): FloatArray? = if (jumlah == 0) null else ambil((kepala - 1 + kapasitas) % kapasitas)

    /** Arah pada waktu t, dihitung di antara dua catatan terdekat. */
    @Synchronized
    fun pada(t: Long): FloatArray? {
        if (jumlah == 0) return null
        var sesudah = -1
        for (i in 0 until jumlah) {
            val n = (kepala - 1 - i + 2 * kapasitas) % kapasitas
            if (waktu[n] <= t) {
                if (sesudah < 0) return ambil(n)
                val beda = (waktu[sesudah] - waktu[n]).toDouble()
                val f = if (beda <= 0) 0.0 else (t - waktu[n]) / beda
                return campur(ambil(n), ambil(sesudah), f.toFloat())
            }
            sesudah = n
        }
        return ambil(sesudah)
    }

    private fun ambil(i: Int) = nilai.copyOfRange(i * 4, i * 4 + 4)

    companion object {
        /** Campuran bulat (slerp) dua arah. */
        fun campur(a: FloatArray, b: FloatArray, f: Float): FloatArray {
            var titik = a[0] * b[0] + a[1] * b[1] + a[2] * b[2] + a[3] * b[3]
            val tanda = if (titik < 0) -1f else 1f
            titik = abs(titik)
            val ka: Float
            val kb: Float
            if (titik > 0.9995f) {
                ka = 1 - f
                kb = f
            } else {
                val sudut = acos(titik)
                val s = sin(sudut)
                ka = sin((1 - f) * sudut) / s
                kb = sin(f * sudut) / s
            }
            val h = FloatArray(4) { ka * a[it] + kb * tanda * b[it] }
            val p = sqrt(h[0] * h[0] + h[1] * h[1] + h[2] * h[2] + h[3] * h[3])
            return FloatArray(4) { h[it] / p }
        }
    }
}

object Lensa {
    /**
     * Jarak (nanodetik) dari cap waktu gambar sampai saat bagian tengah gambar benar-benar terekam.
     * Cap waktu dihitung dari awal baris pertama; tengah gambar terekam setengah pembacaan dan setengah pencahayaan kemudian.
     */
    fun tengahGambar(pencahayaanNs: Long?, pembacaanNs: Long?): Long =
        (((pencahayaanNs ?: 12_000_000L) + (pembacaanNs ?: 16_000_000L)) / 2).coerceIn(0L, 40_000_000L)

    /** Laju gambar yang benar-benar didukung HP: paling dekat dengan 30 tetap, supaya gambar tidak tersendat. */
    fun pilihLaju(sedia: List<Pair<Int, Int>>): Pair<Int, Int>? =
        sedia.filter { it.second <= 60 }.minByOrNull { abs(it.second - 30) * 100 + abs(it.second - it.first) }

    /**
     * Lebar pandang mendatar (derajat) untuk gambar berukuran lebar x tinggi yang dipotong dari tengah sensor.
     * Sensor umumnya 4:3; gambar 16:9 memakai seluruh lebarnya dan memotong tingginya.
     */
    fun sudutMendatar(sensorLebarMm: Float, sensorTinggiMm: Float, fokusMm: Float, lebar: Int, tinggi: Int): Float {
        if (fokusMm <= 0 || sensorLebarMm <= 0 || sensorTinggiMm <= 0) return 65f
        val rasioSensor = sensorLebarMm / sensorTinggiMm
        val rasioGambar = lebar.toFloat() / tinggi
        val terpakai = if (rasioGambar >= rasioSensor) sensorLebarMm else sensorTinggiMm * rasioGambar
        return Math.toDegrees(2.0 * atan(terpakai / (2.0 * fokusMm))).toFloat().coerceIn(35f, 110f)
    }
}

/** Perubahan gambar kamera YUV menjadi bentuk yang dipakai permainan dan pendeteksi. */
object Yuv {
    /** Menyalin satu bidang gambar dan membuang bantalan di ujung tiap baris. */
    fun salinBidang(sumber: java.nio.ByteBuffer, langkahBaris: Int, lebar: Int, tinggi: Int, tujuan: ByteArray) {
        val b = sumber.duplicate()
        if (langkahBaris == lebar) {
            b.position(0)
            b.get(tujuan, 0, minOf(lebar * tinggi, b.remaining()))
            return
        }
        for (y in 0 until tinggi) {
            b.position(y * langkahBaris)
            b.get(tujuan, y * lebar, minOf(lebar, b.remaining()))
        }
    }

    /** Menggabungkan bidang U dan V menjadi pasangan UVUV..., apa pun susunan yang diberikan HP. */
    fun gabungUv(
        u: java.nio.ByteBuffer, v: java.nio.ByteBuffer, langkahBaris: Int, langkahTitik: Int,
        lebar: Int, tinggi: Int, tujuan: ByteArray, tampung: Array<ByteArray>
    ) {
        val bu = u.duplicate()
        val bv = v.duplicate()
        val panjang = (lebar - 1) * langkahTitik + 1
        val pu = tampung[0]
        val pv = tampung[1]
        var o = 0
        for (y in 0 until tinggi) {
            bu.position(y * langkahBaris)
            bu.get(pu, 0, minOf(panjang, bu.remaining()))
            bv.position(y * langkahBaris)
            bv.get(pv, 0, minOf(panjang, bv.remaining()))
            var i = 0
            for (x in 0 until lebar) {
                tujuan[o++] = pu[i]
                tujuan[o++] = pv[i]
                i += langkahTitik
            }
        }
    }

    /** Potongan gambar diperkecil menjadi warna ARGB untuk pendeteksi orang. */
    fun keArgb(
        y: ByteArray, uv: ByteArray, lebar: Int, tinggi: Int,
        x0: Int, y0: Int, w: Int, h: Int, keluarW: Int, keluarH: Int, tujuan: IntArray, balik: Boolean
    ) {
        val lebarUv = lebar / 2
        for (j in 0 until keluarH) {
            val jj = if (balik) keluarH - 1 - j else j
            val sy = (y0 + (jj * h + h / 2) / keluarH).coerceIn(0, tinggi - 1)
            val baris = sy * lebar
            val barisUv = (sy / 2) * lebarUv * 2
            for (i in 0 until keluarW) {
                val ii = if (balik) keluarW - 1 - i else i
                val sx = (x0 + (ii * w + w / 2) / keluarW).coerceIn(0, lebar - 1)
                val terang = y[baris + sx].toInt() and 0xff
                val k = barisUv + (sx / 2) * 2
                val u = (uv[k].toInt() and 0xff) - 128
                val v = (uv[k + 1].toInt() and 0xff) - 128
                val r = (terang + ((359 * v) shr 8)).coerceIn(0, 255)
                val g = (terang - ((88 * u + 183 * v) shr 8)).coerceIn(0, 255)
                val b = (terang + ((454 * u) shr 8)).coerceIn(0, 255)
                tujuan[j * keluarW + i] = (0xff shl 24) or (r shl 16) or (g shl 8) or b
            }
        }
    }
}
