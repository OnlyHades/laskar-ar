// Hitungan murni tanpa pustaka Apple, supaya bisa diuji di mana saja. Padanan Matematika.kt di Android.
#pragma once

#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <mutex>
#include <vector>

namespace laskar {

using Arah = std::array<float, 4>; // x, y, z, w

/// Campuran bulat (slerp) dua arah.
inline Arah campur(const Arah &a, const Arah &b, float f) {
	float titik = a[0] * b[0] + a[1] * b[1] + a[2] * b[2] + a[3] * b[3];
	const float tanda = titik < 0 ? -1.0f : 1.0f;
	titik = std::fabs(titik);
	float ka = 1 - f;
	float kb = f;
	if (titik <= 0.9995f) {
		const float sudut = std::acos(titik);
		const float s = std::sin(sudut);
		ka = std::sin((1 - f) * sudut) / s;
		kb = std::sin(f * sudut) / s;
	}
	Arah h;
	float p = 0;
	for (int i = 0; i < 4; i++) {
		h[i] = ka * a[i] + kb * tanda * b[i];
		p += h[i] * h[i];
	}
	p = std::sqrt(p);
	for (float &x : h) {
		x /= p;
	}
	return h;
}

/// Memutar v dengan arah q.
inline std::array<float, 3> putar(const Arah &q, const std::array<float, 3> &v) {
	const float tx = 2 * (q[1] * v[2] - q[2] * v[1]);
	const float ty = 2 * (q[2] * v[0] - q[0] * v[2]);
	const float tz = 2 * (q[0] * v[1] - q[1] * v[0]);
	return { v[0] + q[3] * tx + q[1] * tz - q[2] * ty,
		v[1] + q[3] * ty + q[2] * tx - q[0] * tz,
		v[2] + q[3] * tz + q[0] * ty - q[1] * tx };
}

/// Permainan mengira HP dipegang mendatar dengan sisi atas di kiri. Kalau sisi atasnya di kanan, sumbu HP diputar setengah lingkaran.
inline Arah setengah_putaran(const Arah &q) {
	return { q[1], -q[0], q[3], -q[2] };
}

/// Riwayat arah HP, supaya setiap gambar kamera tahu arah HP tepat saat gambar itu diambil.
class RiwayatArah {
	static constexpr int KAPASITAS = 256;
	mutable std::mutex kunci;
	std::array<double, KAPASITAS> waktu{};
	std::array<Arah, KAPASITAS> nilai{};
	int jumlah = 0;
	int kepala = 0;

public:
	void tambah(double t, const Arah &q) {
		std::lock_guard<std::mutex> k(kunci);
		waktu[kepala] = t;
		nilai[kepala] = q;
		kepala = (kepala + 1) % KAPASITAS;
		jumlah = std::min(jumlah + 1, KAPASITAS);
	}

	bool terakhir(Arah &q) const {
		std::lock_guard<std::mutex> k(kunci);
		if (jumlah == 0) {
			return false;
		}
		q = nilai[(kepala - 1 + KAPASITAS) % KAPASITAS];
		return true;
	}

	/// Arah pada waktu t, dihitung di antara dua catatan terdekat.
	bool pada(double t, Arah &q) const {
		std::lock_guard<std::mutex> k(kunci);
		int sesudah = -1;
		for (int i = 0; i < jumlah; i++) {
			const int n = (kepala - 1 - i + 2 * KAPASITAS) % KAPASITAS;
			if (waktu[n] <= t) {
				if (sesudah < 0) {
					q = nilai[n];
				} else {
					const double beda = waktu[sesudah] - waktu[n];
					q = campur(nilai[n], nilai[sesudah], beda <= 0 ? 0.0f : float((t - waktu[n]) / beda));
				}
				return true;
			}
			sesudah = n;
		}
		if (sesudah < 0) {
			return false;
		}
		q = nilai[sesudah];
		return true;
	}
};

/// Menyalin satu bidang gambar dan membuang bantalan di ujung tiap baris.
inline void salin_bidang(const uint8_t *dari, size_t langkah, size_t lebar, size_t tinggi, std::vector<uint8_t> &ke) {
	ke.resize(lebar * tinggi);
	if (langkah == lebar) {
		std::memcpy(ke.data(), dari, lebar * tinggi);
		return;
	}
	for (size_t y = 0; y < tinggi; y++) {
		std::memcpy(ke.data() + y * lebar, dari + y * langkah, lebar);
	}
}

/// Rata-rata terang gambar, 0 sampai 1.
inline float terang_rata(const std::vector<uint8_t> &y) {
	uint64_t jumlah = 0;
	uint32_t n = 0;
	for (size_t i = 0; i < y.size(); i += 997) {
		jumlah += y[i];
		n++;
	}
	return n == 0 ? 0.0f : float(jumlah) / (n * 255.0f);
}

/// Potongan gambar Y + UV diperkecil menjadi warna BGRA untuk pencari orang.
inline void ke_bgra(const std::vector<uint8_t> &y, const std::vector<uint8_t> &uv, int lebar, int tinggi,
		int x0, int y0, int w, int h, int keluar_w, int keluar_h, uint8_t *tujuan, size_t langkah, bool balik) {
	auto batas = [](int v) { return uint8_t(std::clamp(v, 0, 255)); };
	for (int j = 0; j < keluar_h; j++) {
		const int jj = balik ? keluar_h - 1 - j : j;
		const int sy = std::clamp(y0 + (jj * h + h / 2) / keluar_h, 0, tinggi - 1);
		const uint8_t *baris = y.data() + size_t(sy) * lebar;
		const uint8_t *baris_uv = uv.data() + size_t(sy / 2) * lebar;
		uint8_t *o = tujuan + size_t(j) * langkah;
		for (int i = 0; i < keluar_w; i++) {
			const int ii = balik ? keluar_w - 1 - i : i;
			const int sx = std::clamp(x0 + (ii * w + w / 2) / keluar_w, 0, lebar - 1);
			const int l = baris[sx];
			const int u = int(baris_uv[sx & ~1]) - 128;
			const int v = int(baris_uv[(sx & ~1) + 1]) - 128;
			o[0] = batas(l + ((454 * u) >> 8));
			o[1] = batas(l - ((88 * u + 183 * v) >> 8));
			o[2] = batas(l + ((359 * v) >> 8));
			o[3] = 255;
			o += 4;
		}
	}
}

} // namespace laskar
