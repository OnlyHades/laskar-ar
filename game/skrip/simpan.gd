extends Node
## Setelan dan rekor pemain, disimpan di HP ini saja.

const BERKAS := "user://laskar.cfg"

var nama := ""
var suara := 1.0
var musik := 0.6
var getar := true
var mutu := 1                 ## 0 rendah, 1 sedang, 2 tinggi
var otomatis := true          ## mutu gambar mengikuti kemampuan HP (lihat Mutu)
var tingkat := 3              ## tingkat otomatis yang terakhir cocok
var tampil_fps := false
var kilat_pelan := false
var senter := false           ## lampu flash HP berkedip saat menembak
var kidal := false
var tata := {}                ## tombol yang dipindah pemain: id -> [sisi x, sisi y, geser x, geser y, ukuran]
var pekat := 1.0              ## kepekatan tombol, 0.2 .. 1
var tembak_kiri := true       ## tombol tembak kedua di sisi kiri
var sudah_aman := false
var utama := "m4a1"
var pistol := "glock20"
var rekor := {skor = 0, gelombang = 0}
var jumlah := {main = 0, menang = 0, tumbang = 0, gugur = 0, drone = 0}
var berkas := BERKAS


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("simpan="):
			berkas = "user://%s.cfg" % a.trim_prefix("simpan=")
	muat()


func muat() -> void:
	var c := ConfigFile.new()
	var ada := c.load(berkas) == OK
	nama = str(c.get_value("pemain", "nama", "")) if ada else ""
	if bersihkan(nama) == "":
		nama = "%s-%02d" % [["Garuda", "Elang", "Rajawali", "Macan", "Komodo", "Badak", "Banteng", "Kobra"].pick_random(), randi_range(1, 99)]
	if not ada:
		return
	utama = c.get_value("pemain", "utama", utama)
	pistol = c.get_value("pemain", "pistol", pistol)
	if not Data.SENJATA.has(utama) or not Data.utama(utama):
		utama = "m4a1"
	if not Data.SENJATA.has(pistol) or Data.utama(pistol):
		pistol = "glock20"
	suara = clampf(c.get_value("setelan", "suara", suara), 0.0, 1.0)
	musik = clampf(c.get_value("setelan", "musik", musik), 0.0, 1.0)
	getar = c.get_value("setelan", "getar", getar)
	mutu = clampi(c.get_value("setelan", "mutu", mutu), 0, 2)
	otomatis = bool(c.get_value("setelan", "otomatis", otomatis))
	tingkat = clampi(c.get_value("setelan", "tingkat", tingkat), 0, 5)
	tampil_fps = bool(c.get_value("setelan", "fps", tampil_fps))
	kilat_pelan = c.get_value("setelan", "kilat_pelan", kilat_pelan)
	senter = bool(c.get_value("setelan", "senter", senter)) and not kilat_pelan
	kidal = c.get_value("setelan", "kidal", kidal)
	tata = periksa_tata(c.get_value("tombol", "tata", {}))
	var pk: Variant = c.get_value("tombol", "pekat", pekat)
	pekat = clampf(pk, 0.2, 1.0) if (pk is float or pk is int) else 1.0
	tembak_kiri = bool(c.get_value("tombol", "kiri", tembak_kiri))
	Kata.bahasa = c.get_value("setelan", "bahasa", Kata.bahasa)
	rekor.merge(c.get_value("rekor", "latihan", {}), true)
	jumlah.merge(c.get_value("rekor", "jumlah", {}), true)


func tulis() -> void:
	var c := ConfigFile.new()
	c.set_value("pemain", "nama", nama)
	c.set_value("pemain", "utama", utama)
	c.set_value("pemain", "pistol", pistol)
	c.set_value("setelan", "suara", suara)
	c.set_value("setelan", "musik", musik)
	c.set_value("setelan", "getar", getar)
	c.set_value("setelan", "mutu", mutu)
	c.set_value("setelan", "otomatis", otomatis)
	c.set_value("setelan", "tingkat", tingkat)
	c.set_value("setelan", "fps", tampil_fps)
	c.set_value("setelan", "kilat_pelan", kilat_pelan)
	c.set_value("setelan", "senter", senter)
	c.set_value("setelan", "kidal", kidal)
	c.set_value("setelan", "bahasa", Kata.bahasa)
	c.set_value("tombol", "tata", tata)
	c.set_value("tombol", "pekat", pekat)
	c.set_value("tombol", "kiri", tembak_kiri)
	c.set_value("rekor", "latihan", rekor)
	c.set_value("rekor", "jumlah", jumlah)
	c.save(berkas)


## Buang isi yang rusak, supaya berkas simpanan yang aneh tidak pernah menghilangkan tombol.
static func periksa_tata(d: Variant) -> Dictionary:
	var h := {}
	if not d is Dictionary:
		return h
	for k in d:
		var a: Variant = d[k]
		if not Hud.TATA.has(k) or not a is Array or a.size() != 5:
			continue
		var baik := true
		for x in a:
			baik = baik and (x is float or x is int) and is_finite(x)
		if baik:
			h[k] = [clampf(a[0], 0.0, 1.0), clampf(a[1], 0.0, 1.0), clampf(a[2], -4000.0, 4000.0), clampf(a[3], -4000.0, 4000.0), clampf(a[4], Hud.KECIL, Hud.BESAR)]
	return h


## Nama pendek tanpa tanda aneh; dipakai juga oleh tuan rumah untuk nama kiriman HP lain.
static func bersihkan(s: String) -> String:
	var k := ""
	for h in s.strip_edges():
		if h.unicode_at(0) >= 32 and h != "\"" and h != "[" and h != "]":
			k += h
	return k.strip_edges().left(14)
