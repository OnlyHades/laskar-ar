extends Node
## Angka semua senjata, granat, dan aturan. Dipakai sama oleh permainan dan pemeriksa di tuan rumah.

const VERSI := "0.1.4"
const PROTOKOL := 1
const DARAH_PENUH := 100
const TINGGI_ORANG := 1.70

## rusak: kerusakan badan, kepala: pengali kepala, rpm: peluru per menit, tarik: auto|semi|tiga|baut|pompa
## sebar: derajat saat tidak membidik, sebar_b: saat membidik, tendang: [naik, samping, mundur]
## teropong: perbesaran lensa (0 = tanpa teropong), gaya: cara isi ulang
const SENJATA := {
	"m4a1": {nama = "M4A1", kelas = "senapan", rusak = 25, kepala = 2.0, rpm = 780, tarik = "auto", mag = 30, sedia = 150, isi = 2.3, isi_k = 2.9, sebar = 1.6, sebar_b = 0.25, tendang = [1.0, 0.45, 1.0], zoom = 1.35, teropong = 0.0, gaya = "mag", selongsong = "S556", jauh = 60.0, asal = "USA", peluru = "5.56 mm"},
	"m16a4": {nama = "M16A4", kelas = "senapan", rusak = 28, kepala = 2.0, rpm = 850, tarik = "tiga", mag = 30, sedia = 150, isi = 2.3, isi_k = 2.9, sebar = 1.5, sebar_b = 0.18, tendang = [0.95, 0.35, 0.95], zoom = 1.5, teropong = 0.0, gaya = "mag", selongsong = "S556", jauh = 75.0, asal = "USA", peluru = "5.56 mm"},
	"ak47": {nama = "AK-47", kelas = "senapan", rusak = 33, kepala = 2.0, rpm = 600, tarik = "auto", mag = 30, sedia = 120, isi = 2.6, isi_k = 3.3, sebar = 2.1, sebar_b = 0.42, tendang = [1.55, 0.75, 1.4], zoom = 1.3, teropong = 0.0, gaya = "mag_ak", selongsong = "S762", jauh = 55.0, asal = "USSR", peluru = "7.62 mm"},
	"ak74m": {nama = "AK-74M", kelas = "senapan", rusak = 26, kepala = 2.0, rpm = 650, tarik = "auto", mag = 30, sedia = 150, isi = 2.5, isi_k = 3.1, sebar = 1.7, sebar_b = 0.30, tendang = [0.95, 0.5, 1.05], zoom = 1.3, teropong = 0.0, gaya = "mag_ak", selongsong = "S556", jauh = 60.0, asal = "Russia", peluru = "5.45 mm"},
	"ss2v1": {nama = "SS2-V1", kelas = "senapan", rusak = 27, kepala = 2.0, rpm = 700, tarik = "auto", mag = 30, sedia = 150, isi = 2.4, isi_k = 3.0, sebar = 1.6, sebar_b = 0.24, tendang = [1.0, 0.45, 1.05], zoom = 1.35, teropong = 0.0, gaya = "mag", selongsong = "S556", jauh = 65.0, asal = "Indonesia", peluru = "5.56 mm"},
	"mp5": {nama = "MP5", kelas = "smg", rusak = 19, kepala = 1.8, rpm = 800, tarik = "auto", mag = 30, sedia = 180, isi = 2.2, isi_k = 2.9, sebar = 1.3, sebar_b = 0.35, tendang = [0.55, 0.35, 0.6], zoom = 1.25, teropong = 0.0, gaya = "mag", selongsong = "Spistol", jauh = 28.0, asal = "Germany", peluru = "9 mm"},
	"ump45": {nama = "UMP45", kelas = "smg", rusak = 25, kepala = 1.8, rpm = 600, tarik = "auto", mag = 25, sedia = 150, isi = 2.3, isi_k = 2.9, sebar = 1.4, sebar_b = 0.38, tendang = [0.8, 0.4, 0.8], zoom = 1.25, teropong = 0.0, gaya = "mag", selongsong = "Spistol", jauh = 30.0, asal = "Germany", peluru = ".45 ACP"},
	"aks74u": {nama = "AKS-74U", kelas = "smg", rusak = 24, kepala = 1.9, rpm = 700, tarik = "auto", mag = 30, sedia = 150, isi = 2.4, isi_k = 3.0, sebar = 1.9, sebar_b = 0.48, tendang = [1.1, 0.65, 1.05], zoom = 1.25, teropong = 0.0, gaya = "mag_ak", selongsong = "S556", jauh = 35.0, asal = "USSR", peluru = "5.45 mm"},
	"m870": {nama = "M870", kelas = "shotgun", rusak = 13, kepala = 1.4, rpm = 75, tarik = "pompa", mag = 7, sedia = 35, isi = 0.62, isi_k = 0.62, sebar = 3.2, sebar_b = 2.3, tendang = [3.2, 0.8, 3.0], zoom = 1.15, teropong = 0.0, gaya = "peluru", selongsong = "S12", jauh = 13.0, butir = 8, asal = "USA", peluru = "12 gauge"},
	"awm": {nama = "AWM", kelas = "jitu", rusak = 95, kepala = 2.5, rpm = 42, tarik = "baut", mag = 5, sedia = 25, isi = 2.9, isi_k = 3.6, sebar = 4.0, sebar_b = 0.03, tendang = [4.2, 0.8, 3.6], zoom = 1.0, teropong = 6.0, gaya = "mag", selongsong = "S338", jauh = 200.0, asal = "UK", peluru = ".338 LM"},
	"kar98k": {nama = "Kar98k", kelas = "jitu", rusak = 80, kepala = 2.5, rpm = 48, tarik = "baut", mag = 5, sedia = 30, isi = 2.9, isi_k = 2.9, sebar = 2.6, sebar_b = 0.08, tendang = [3.6, 0.8, 3.2], zoom = 1.7, teropong = 0.0, gaya = "klip", selongsong = "S762", jauh = 120.0, asal = "Germany", peluru = "7.92 mm"},
	"svd": {nama = "SVD", kelas = "jitu", rusak = 58, kepala = 2.2, rpm = 200, tarik = "semi", mag = 10, sedia = 40, isi = 2.6, isi_k = 3.2, sebar = 3.4, sebar_b = 0.06, tendang = [2.8, 0.8, 2.4], zoom = 1.0, teropong = 4.0, gaya = "mag_ak", selongsong = "S762", jauh = 150.0, asal = "USSR", peluru = "7.62 mm"},
	"m110": {nama = "M110", kelas = "jitu", rusak = 52, kepala = 2.2, rpm = 240, tarik = "semi", mag = 20, sedia = 60, isi = 2.5, isi_k = 3.1, sebar = 3.2, sebar_b = 0.05, tendang = [2.2, 0.6, 2.0], zoom = 1.0, teropong = 5.0, gaya = "mag", selongsong = "S762", jauh = 150.0, asal = "USA", peluru = "7.62 mm"},
	"glock20": {nama = "Glock 20", kelas = "pistol", rusak = 27, kepala = 2.0, rpm = 420, tarik = "semi", mag = 15, sedia = 60, isi = 1.7, isi_k = 2.1, sebar = 1.5, sebar_b = 0.45, tendang = [1.9, 0.6, 1.2], zoom = 1.15, teropong = 0.0, gaya = "pistol", selongsong = "Spistol", jauh = 25.0, asal = "Austria", peluru = "10 mm"},
	"m1911": {nama = "M1911", kelas = "pistol", rusak = 32, kepala = 2.0, rpm = 360, tarik = "semi", mag = 7, sedia = 42, isi = 1.7, isi_k = 2.1, sebar = 1.6, sebar_b = 0.45, tendang = [2.1, 0.6, 1.3], zoom = 1.15, teropong = 0.0, gaya = "pistol", selongsong = "Spistol", jauh = 22.0, asal = "USA", peluru = ".45 ACP"},
	"deagle": {nama = "Desert Eagle", kelas = "pistol", rusak = 52, kepala = 2.0, rpm = 230, tarik = "semi", mag = 7, sedia = 35, isi = 1.9, isi_k = 2.3, sebar = 2.0, sebar_b = 0.5, tendang = [3.6, 1.0, 2.0], zoom = 1.2, teropong = 0.0, gaya = "pistol", selongsong = "Spistol", jauh = 35.0, asal = "Israel", peluru = ".50 AE"},
}

const URUTAN := ["m4a1", "ak47", "ss2v1", "m16a4", "ak74m", "mp5", "ump45", "aks74u", "m870", "awm", "kar98k", "svd", "m110", "glock20", "m1911", "deagle"]
const KELAS := ["senapan", "smg", "shotgun", "jitu", "pistol"]

## Granat: sumbu dalam detik, jari dalam meter.
const GRANAT := {
	"granat": {nama = "M67", sumbu = 3.2, jari = 6.0, rusak = 110, jumlah = 2},
	"kilat": {nama = "M84", sumbu = 1.6, jari = 9.0, rusak = 0, jumlah = 2},
	"asap": {nama = "M18", sumbu = 1.8, jari = 4.0, rusak = 0, jumlah = 2, lama = 15.0},
}
const URUTAN_GRANAT := ["granat", "kilat", "asap"]

const OBAT := {jumlah = 2, pulih = 50, lama = 2.6}

const MODE := {
	"tim": {skor = 25, menit = 5, balik = 5.0},
	"bebas": {skor = 15, menit = 5, balik = 5.0},
	"eliminasi": {ronde = 4, menit = 2.5, balik = 0.0},
}


func utama(id: String) -> bool:
	return SENJATA[id].kelas != "pistol"


func jeda(id: String) -> float:
	return 60.0 / SENJATA[id].rpm


## Kerusakan satu tembakan setelah dihitung bagian tubuh dan jarak.
func kerusakan(id: String, bagian: String, jarak: float, butir := 1) -> int:
	var s: Dictionary = SENJATA[id]
	var r: float = s.rusak
	if bagian == "kepala":
		r *= s.kepala
	elif bagian == "kaki":
		r *= 0.75
	var lebih: float = maxf(0.0, jarak - s.jauh) / s.jauh
	var sisa := 0.25 if s.kelas == "shotgun" else 0.55
	r *= clampf(1.0 - lebih * 0.6, sisa, 1.0)
	return int(round(r * clampi(butir, 1, s.get("butir", 1))))


## Kerusakan granat pada jarak tertentu (meter).
func kerusakan_granat(jenis: String, jarak: float) -> int:
	var g: Dictionary = GRANAT[jenis]
	if g.rusak <= 0 or jarak >= g.jari:
		return 0
	var t: float = clampf(1.0 - (jarak - 1.0) / (g.jari - 1.0), 0.0, 1.0)
	return int(round(g.rusak * pow(t, 1.15)))
