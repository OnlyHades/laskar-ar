// Uji hitungan iPhone, dijalankan di Linux oleh .github/workflows/iphone.yml
#include "Hitung.h"

#include <cstdio>
#include <cstdlib>

using namespace laskar;

static int jumlah = 0;

static void pasti(bool benar, const char *apa) {
	jumlah++;
	if (!benar) {
		std::printf("GAGAL: %s\n", apa);
		std::exit(1);
	}
}

static Arah putar_z(double derajat) {
	const double r = derajat * M_PI / 360;
	return { 0, 0, float(std::sin(r)), float(std::cos(r)) };
}

static bool sama(const Arah &a, const Arah &b) {
	float t = 0;
	for (int i = 0; i < 4; i++) {
		t += a[i] * b[i];
	}
	return std::fabs(std::fabs(t) - 1) < 1e-5f;
}

int main() {
	RiwayatArah r;
	Arah q;
	pasti(!r.terakhir(q) && !r.pada(5, q), "riwayat kosong");
	for (int i = 0; i <= 300; i++) {
		r.tambah(i * 0.01, putar_z(i));
	}
	pasti(r.pada(2.505, q) && sama(q, putar_z(250.5)), "arah di tengah dua catatan");
	pasti(r.pada(99, q) && sama(q, putar_z(300)), "arah sesudah catatan terakhir");
	pasti(r.terakhir(q) && sama(q, putar_z(300)), "arah terakhir");
	pasti(r.pada(0.1, q) && sama(q, putar_z(45)), "lebih lama dari catatan tertua: pakai yang tertua");
	Arah b = putar_z(20);
	for (float &x : b) {
		x = -x;
	}
	pasti(sama(campur(putar_z(10), b, 0.5f), putar_z(15)), "tanda berlawanan tidak memutar jauh");

	// HP dibalik setengah lingkaran: sumbu x dan y berlawanan, sumbu z tetap
	const Arah a = campur({ 0.6876f, -0.1649f, 0.6876f, 0.1649f }, { 0.3353f, 0.6423f, 0.4602f, -0.5130f }, 0.3f);
	const auto v = putar(setengah_putaran(a), { 0.3f, -0.8f, 0.5f });
	const auto w = putar(a, { -0.3f, 0.8f, 0.5f });
	for (int i = 0; i < 3; i++) {
		pasti(std::fabs(v[i] - w[i]) < 1e-5f, "setengah putaran");
	}
	pasti(sama(setengah_putaran(setengah_putaran(a)), a), "dua kali setengah putaran kembali semula");

	const uint8_t s[] = { 1, 2, 3, 4, 0, 0, 5, 6, 7, 8 };
	std::vector<uint8_t> t;
	salin_bidang(s, 6, 4, 2, t);
	pasti(t == std::vector<uint8_t>({ 1, 2, 3, 4, 5, 6, 7, 8 }), "bantalan baris dibuang");

	// gambar 4x2: kiri merah, kanan biru; baris hasil diberi bantalan 8 bait
	const std::vector<uint8_t> y = { 76, 76, 29, 29, 76, 76, 29, 29 };
	const std::vector<uint8_t> uv = { 85, 255, 255, 107 };
	std::vector<uint8_t> o(2 * 24);
	auto merah = [&](int p) { return o[p + 2] > 240 && o[p] < 15; };
	auto biru = [&](int p) { return o[p] > 240 && o[p + 2] < 15; };
	ke_bgra(y, uv, 4, 2, 0, 0, 4, 2, 4, 2, o.data(), 24, false);
	pasti(merah(0) && merah(24 + 4) && biru(8) && biru(24 + 12), "warna");
	ke_bgra(y, uv, 4, 2, 0, 0, 4, 2, 4, 2, o.data(), 24, true);
	pasti(biru(0) && merah(12), "gambar dibalik");
	pasti(std::fabs(terang_rata({ 255 }) - 1) < 1e-6f, "terang");
	std::printf("HITUNG lulus, %d pemeriksaan\n", jumlah);
}
