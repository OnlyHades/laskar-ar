package com.amaurystudios.laskar

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import java.nio.ByteBuffer
import kotlin.math.cos
import kotlin.math.sin

class MatematikaTest {
    private fun putarZ(derajat: Double) = Math.toRadians(derajat / 2).let { floatArrayOf(0f, 0f, sin(it).toFloat(), cos(it).toFloat()) }

    @Test
    fun riwayatKosong() {
        assertNull(RiwayatArah().terakhir())
        assertNull(RiwayatArah().pada(5))
    }

    @Test
    fun arahDiTengahDuaCatatan() {
        val r = RiwayatArah(8)
        for (i in 0..20) putarZ(i * 10.0).let { r.tambah(i * 100L, it[0], it[1], it[2], it[3]) }
        assertArrayEquals(putarZ(175.0), r.pada(1750), 1e-4f)
        assertArrayEquals(putarZ(200.0), r.pada(9999), 1e-4f)
        assertArrayEquals(putarZ(200.0), r.terakhir(), 1e-4f)
        // lebih lama daripada catatan tertua (yang tersimpan hanya 8): pakai yang tertua
        assertArrayEquals(putarZ(130.0), r.pada(10), 1e-4f)
    }

    @Test
    fun tandaBerlawananTidakMemutarJauh() {
        val a = putarZ(10.0)
        val b = putarZ(20.0).map { -it }.toFloatArray()
        assertArrayEquals(putarZ(15.0), RiwayatArah.campur(a, b, 0.5f), 1e-4f)
    }

    @Test
    fun sudutLensa() {
        // sensor 4:3 selebar 6,4 mm, fokus 4,25 mm
        assertEquals(73.96f, Lensa.sudutMendatar(6.4f, 4.8f, 4.25f, 16, 9), 0.1f)
        assertEquals(65f, Lensa.sudutMendatar(0f, 0f, 4f, 16, 9), 0f)
    }

    @Test
    fun lajuKamera() {
        assertEquals(30 to 30, Lensa.pilihLaju(listOf(15 to 15, 15 to 30, 30 to 30, 60 to 60)))
        assertEquals(24 to 30, Lensa.pilihLaju(listOf(7 to 30, 24 to 30, 15 to 24)))
        assertNull(Lensa.pilihLaju(emptyList()))
    }

    @Test
    fun bidangDenganBantalan() {
        val s = ByteBuffer.wrap(byteArrayOf(1, 2, 3, 4, 0, 0, 5, 6, 7, 8))   // baris terakhir tanpa bantalan
        val t = ByteArray(8)
        Yuv.salinBidang(s, 6, 4, 2, t)
        assertArrayEquals(byteArrayOf(1, 2, 3, 4, 5, 6, 7, 8), t)
    }

    @Test
    fun uvTerpisahDanBerselang() {
        val mau = byteArrayOf(1, 11, 2, 12, 3, 13, 4, 14)
        val tampung = Array(2) { ByteArray(16) }
        val a = ByteArray(8)
        Yuv.gabungUv(ByteBuffer.wrap(byteArrayOf(1, 2, 0, 3, 4)), ByteBuffer.wrap(byteArrayOf(11, 12, 0, 13, 14)), 3, 1, 2, 2, a, tampung)
        assertArrayEquals(mau, a)
        // susunan NV21/NV12: titik berselang, bidang kedua mulai satu bait kemudian
        val b = ByteArray(8)
        Yuv.gabungUv(ByteBuffer.wrap(byteArrayOf(1, 11, 2, 12, 3, 13, 4)), ByteBuffer.wrap(byteArrayOf(11, 2, 12, 3, 13, 4, 14)), 4, 2, 2, 2, b, tampung)
        assertArrayEquals(mau, b)
    }

    @Test
    fun tengahGambarDiAntaraPencahayaanDanPembacaan() {
        assertEquals(15_000_000L, Lensa.tengahGambar(10_000_000L, 20_000_000L))
        assertEquals(14_000_000L, Lensa.tengahGambar(null, null))
        assertEquals(40_000_000L, Lensa.tengahGambar(500_000_000L, null))
    }

    @Test
    fun warnaDanBalik() {
        // gambar 4x2: kiri merah, kanan biru (YUV penuh)
        val y = byteArrayOf(76, 76, 29, 29, 76, 76, 29, 29)
        val uv = byteArrayOf(85, 255.toByte(), 255.toByte(), 107)
        val t = IntArray(8)
        Yuv.keArgb(y, uv, 4, 2, 0, 0, 4, 2, 4, 2, t, false)
        fun merah(p: Int) = (p shr 16 and 0xff) > 240 && (p and 0xff) < 15
        fun biru(p: Int) = (p and 0xff) > 240 && (p shr 16 and 0xff) < 15
        assertEquals(true, merah(t[0]) && merah(t[5]) && biru(t[2]) && biru(t[7]))
        Yuv.keArgb(y, uv, 4, 2, 0, 0, 4, 2, 4, 2, t, true)
        assertEquals(true, biru(t[0]) && merah(t[3]))
    }
}
