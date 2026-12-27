class_name Hud
extends Control
## Tampilan saat bermain dan semua tombolnya. Beberapa jari bisa menekan bersamaan.

signal ditekan(id: String)
signal dilepas(id: String)

## Letak bawaan: [sisi x, sisi y, geser x, geser y]. Sisi 0 = kiri/atas, 1 = kanan/bawah layar yang aman.
const TATA := {
	"tembak": [1.0, 1.0, -108.0, -168.0],
	"bidik": [1.0, 1.0, -292.0, -78.0],
	"isi": [1.0, 1.0, -290.0, -226.0],
	"tembak2": [0.0, 1.0, 72.0, -240.0],
	"granat": [0.0, 1.0, 50.0, -60.0],
	"kilat": [0.0, 1.0, 164.0, -60.0],
	"asap": [0.0, 1.0, 278.0, -60.0],
	"obat": [0.0, 1.0, 196.0, -174.0],
	"ganti": [0.0, 1.0, 540.0, -41.0],
	"jeda": [0.0, 0.0, 36.0, 36.0],
}
const JARI := {"tembak": 88.0, "bidik": 62.0, "isi": 48.0, "tembak2": 62.0, "granat": 48.0, "kilat": 48.0, "asap": 48.0, "obat": 44.0, "jeda": 36.0}
const RAK := Vector2(392, 82)  ## kotak senjata; garis darah ada 58 di atasnya
const KECIL := 0.6
const BESAR := 1.8

var dunia: Dunia
var tombol := {}               ## id -> {pos, r, ikon, tampil}
var _jari := {}                ## nomor jari -> id tombol
var _tekan := {}               ## id -> waktu ditekan
var _aman := Vector4.ZERO

var darah := 100
var darah_lihat := 100.0
var atas := ""                 ## teks tengah atas (waktu atau gelombang)
var atas_kiri := ""            ## skor tim merah / skor latihan
var atas_kanan := ""
var warna_kiri := Ui.TEKS
var warna_kanan := Ui.TEKS
var pesan := ""
var pesan_kecil := ""
var _pesan_t := 0.0
var _pesan_lama := 2.0
var kabar: Array = []          ## kabar tumbang: {teks, warna, t}
var tanda: Array = []          ## penunjuk arah: {arah: Vector3, warna, teks, tepi: bool}
var luka: Array = []           ## {arah: Vector3, t}
var _kena_t := 0.0
var _kena_jenis := 0           ## 1 badan, 2 kepala, 3 tumbang
var sasaran := 0               ## 0 tidak ada, 1 lawan, 2 kawan
var mode_kunci := false        ## hanya tombol tembak yang tampil
var gugur := false
var gugur_teks := ""
var obat_t := -1.0
var _waktu := 0.0
var _ikon := {}
var tata := {}                 ## letak pilihan pemain (lihat Simpan.tata)
var pekat := 1.0
var kiri := true
var contoh := false            ## tampil sebagai contoh di layar pengaturan: tanpa permainan
var _k: CanvasItem             ## lembar yang sedang digambar
var _tetap: Control            ## tombol dan angka: hanya digambar ulang kalau isinya berubah
var _isi_tetap := 0
static var _cakram: Array = [] ## gambar bulat penuh dan cincin, jauh lebih ringan daripada menggambar lingkaran


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for n in ["tembak", "bidik", "isi", "obat", "jeda", "granat", "kilat", "asap"]:
		_ikon[n] = load("res://aset/gambar/ikon_%s.png" % n)
	for s in Data.URUTAN:
		_ikon[s] = load("res://aset/gambar/%s.png" % s)
	if _cakram.is_empty():
		_cakram = [_buat_bulat(0.0), _buat_bulat(0.945)]
	_tetap = Control.new()
	_tetap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tetap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tetap.draw.connect(_gambar_tetap)
	add_child(_tetap)
	muat_tata()
	get_viewport().size_changed.connect(_susun)


static func _buat_bulat(dalam: float) -> ImageTexture:
	const D := 192
	var b := PackedByteArray()
	b.resize(D * D * 2)
	var r := D * 0.5 - 1.5
	for y in D:
		for x in D:
			var j := Vector2(x + 0.5 - D * 0.5, y + 0.5 - D * 0.5).length()
			var a := clampf(r - j + 0.5, 0.0, 1.0)
			if dalam > 0.0:
				a = minf(a, clampf(j - r * dalam + 0.5, 0.0, 1.0))
			b[(y * D + x) * 2] = 255
			b[(y * D + x) * 2 + 1] = roundi(a * 255.0)
	var g := Image.create_from_data(D, D, false, Image.FORMAT_LA8, b)
	g.generate_mipmaps()
	return ImageTexture.create_from_image(g)


## Pakai tata letak yang tersimpan.
func muat_tata() -> void:
	tata = Simpan.tata.duplicate(true)
	pekat = Simpan.pekat
	kiri = Simpan.tembak_kiri
	lepas_semua()
	_susun()


## Bagian layar yang boleh ditempati tombol.
func daerah() -> Rect2:
	_aman = Ui.aman(self)
	var v := get_viewport_rect().size
	return Rect2(_aman.x, _aman.y, v.x - _aman.x - _aman.z, v.y - _aman.y - _aman.w)


## Jarak dari pusat tombol ke tepinya: kiri, atas, kanan, bawah.
static func badan(k: String, s: float) -> Vector4:
	if k == "ganti":
		return Vector4(RAK.x * 0.5, RAK.y * 0.5 + 58.0, RAK.x * 0.5, RAK.y * 0.5) * s
	var r: float = JARI[k] * s
	return Vector4(r, r, r, r)


static func jepit(k: String, p: Vector2, s: float, d: Rect2) -> Vector2:
	var b := badan(k, s)
	return Vector2(clampf(p.x, d.position.x + b.x, maxf(d.position.x + b.x, d.end.x - b.z)), clampf(p.y, d.position.y + b.y, maxf(d.position.y + b.y, d.end.y - b.w)))


func ukuran(k: String) -> float:
	return tata[k][4] if tata.has(k) else 1.0


## Catat letak baru sebuah tombol, diukur dari sisi layar yang terdekat supaya tetap pas di layar lain.
func pindah(k: String, p: Vector2, s: float) -> void:
	var d := daerah()
	s = clampf(s, KECIL, BESAR)
	p = jepit(k, p, s, d)
	if Simpan.kidal and k != "jeda":
		p.x = d.position.x + d.end.x - p.x
	var f := (p - d.position) / d.size
	var x := 0.0 if f.x < 0.42 else (1.0 if f.x > 0.58 else 0.5)
	var y := 0.0 if f.y < 0.42 else (1.0 if f.y > 0.58 else 0.5)
	tata[k] = [x, y, p.x - d.position.x - d.size.x * x, p.y - d.position.y - d.size.y * y, s]
	_susun()


func _susun() -> void:
	var d := daerah()
	tombol = {}
	for k: String in TATA:
		if k == "tembak2" and not kiri:
			continue
		var a: Array = tata.get(k, TATA[k])
		var s := ukuran(k)
		var p := jepit(k, d.position + d.size * Vector2(a[0], a[1]) + Vector2(a[2], a[3]), s, d)
		if Simpan.kidal and k != "jeda":
			p.x = d.position.x + d.end.x - p.x
		tombol[k] = {pos = p, r = JARI.get(k, 0.0) * s}
		if k == "ganti":
			tombol[k].kotak = Rect2(p - RAK * s * 0.5, RAK * s)


func beri_pesan(besar: String, kecil := "", lama := 2.2) -> void:
	pesan = besar
	pesan_kecil = kecil
	_pesan_t = lama
	_pesan_lama = lama


func beri_kabar(s: String, w := Ui.TEKS) -> void:
	kabar.append({teks = s, warna = w, t = 5.0})
	if kabar.size() > 5:
		kabar.pop_front()


func kena(jenis: int) -> void:
	_kena_t = 0.32 if jenis == 3 else 0.22
	_kena_jenis = maxi(jenis, _kena_jenis if _kena_t > 0.15 else 0)


func terluka(arah: Vector3) -> void:
	luka.append({arah = arah, t = 1.6})


# ------------------------------------------------------------------ sentuhan

func _pada(p: Vector2) -> String:
	var pilih := ""
	var dekat := 1e9
	for k in tombol:
		if not _tampil(k):
			continue
		var t: Dictionary = tombol[k]
		if t.has("kotak"):
			if (t.kotak as Rect2).grow(10).has_point(p):
				return k
			continue
		var j: float = p.distance_to(t.pos) - t.r
		if j < 26.0 and j < dekat:
			dekat = j
			pilih = k
	return pilih


func _tampil(k: String) -> bool:
	if mode_kunci:
		return k in ["tembak", "tembak2", "jeda"]
	if gugur:
		return k == "jeda"
	return true


func _input(e: InputEvent) -> void:
	if contoh or not is_visible_in_tree():
		return
	if e is InputEventScreenTouch:
		var p: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * e.position
		if e.pressed:
			var k := _pada(p)
			if k != "":
				_jari[e.index] = k
				_mulai(k)
				get_viewport().set_input_as_handled()
		elif _jari.has(e.index):
			var k2: String = _jari[e.index]
			_jari.erase(e.index)
			if not _jari.values().has(k2):
				_akhir(k2)
	elif e is InputEventKey and not e.echo and not OS.has_feature("mobile"):
		var peta := {KEY_SPACE: "tembak", KEY_F: "bidik", KEY_R: "isi", KEY_TAB: "ganti", KEY_G: "granat", KEY_H: "kilat", KEY_J: "asap", KEY_C: "obat", KEY_ESCAPE: "jeda"}
		if peta.has(e.keycode) and _tampil(peta[e.keycode]):
			if e.pressed:
				_mulai(peta[e.keycode])
			else:
				_akhir(peta[e.keycode])


func _mulai(k: String) -> void:
	_tekan[k] = _waktu
	ditekan.emit("tembak" if k == "tembak2" else k)


func _akhir(k: String) -> void:
	if not _tekan.has(k):
		return
	_tekan.erase(k)
	if k in ["tembak", "tembak2"] and (_tekan.has("tembak") or _tekan.has("tembak2")):
		return
	dilepas.emit("tembak" if k == "tembak2" else k)


func lepas_semua() -> void:
	_jari.clear()
	for k in _tekan.keys():
		_akhir(k)


func _notification(apa: int) -> void:
	if apa == NOTIFICATION_APPLICATION_FOCUS_OUT or apa == NOTIFICATION_APPLICATION_PAUSED:
		lepas_semua()


# ------------------------------------------------------------------ gambar

func _process(delta: float) -> void:
	_waktu += delta
	darah_lihat = lerpf(darah_lihat, darah, 1.0 - exp(-delta * 8.0))
	_pesan_t = maxf(0.0, _pesan_t - delta)
	_kena_t = maxf(0.0, _kena_t - delta)
	if _kena_t <= 0.0:
		_kena_jenis = 0
	for x in kabar:
		x.t -= delta
	kabar = kabar.filter(func(x): return x.t > 0.0)
	for x in luka:
		x.t -= delta
	luka = luka.filter(func(x): return x.t > 0.0)
	queue_redraw()
	var isi := _ringkas()
	if isi != _isi_tetap:
		_isi_tetap = isi
		_tetap.queue_redraw()


## Sidik jari semua yang tampil di lembar tetap.
func _ringkas() -> int:
	var a := [size, tombol, pekat, _tekan.keys(), contoh]
	if not contoh and dunia:
		var s := dunia.senjata
		a.append_array([mode_kunci, gugur, darah, roundi(darah_lihat * 4.0), roundi(obat_t * 200.0), atas, atas_kiri, atas_kanan, warna_kiri, warna_kanan])
		if s.model:
			a.append_array([s.bidik, s.status, s.granat, s.obat, s.rak, s.aktif, s.tak_habis])
	return hash(a)


func _gambar_tetap() -> void:
	_k = _tetap
	if contoh:
		_gambar_contoh()
		return
	if dunia == null or dunia.senjata.model == null:
		return
	var s := dunia.senjata
	if _tampil("tembak"):
		_bulat("tembak", "tembak")
		if tombol.has("tembak2"):
			_bulat("tembak2", "tembak")
	if _tampil("bidik"):
		_bulat("bidik", "bidik", -1, s.bidik)
		_bulat("isi", "isi", -1, s.status == "isi")
		for g in Data.URUTAN_GRANAT:
			_bulat(g, g, s.granat.get(g, 0))
		_bulat("obat", "obat", s.obat, s.status == "obat")
		_gambar_senjata(s.rak, s.aktif, s.tak_habis)
	_gambar_jeda()
	_gambar_atas(size)


func _lingkaran(p: Vector2, r: float, w: Color, cincin := false) -> void:
	_k.draw_texture_rect(_cakram[1 if cincin else 0], Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, w)


func _teks(p: Vector2, s: String, ukuran: int, w: Color, tebal := 600, rata := 0, bayang := true) -> void:
	# rata: -1 kiri, 0 tengah, 1 kanan. Titik p ada di tengah tinggi huruf.
	var f := Ui.huruf(tebal)
	var l := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran).x
	var x := p.x - (l * 0.5 if rata == 0 else (l if rata == 1 else 0.0))
	var y := p.y + (f.get_ascent(ukuran) - f.get_descent(ukuran)) * 0.5
	if bayang:
		_k.draw_string_outline(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran, 6, Color(0, 0, 0, 0.45 * w.a))
	_k.draw_string(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, ukuran, w)


func _ikon_di(n: String, p: Vector2, u: float, w: Color) -> void:
	var t: Texture2D = _ikon[n]
	var s := t.get_size()
	var k := u / maxf(s.x, s.y)
	_k.draw_texture_rect(t, Rect2(p - s * k * 0.5, s * k), false, w)


func _bulat(k: String, ikon: String, jumlah := -1, aktif := false) -> void:
	var t: Dictionary = tombol[k]
	var turun := _tekan.has(k)
	var mati := jumlah == 0
	var u: float = t.r / 48.0
	var r: float = t.r * (0.94 if turun else 1.0)
	var dasar := Color(0.04, 0.05, 0.045, 0.42)
	if turun or aktif:
		dasar = Color(Ui.AKSEN, 0.55)
	_lingkaran(t.pos, r, _p(dasar))
	_lingkaran(t.pos, r + 1.0, _p(Color(1, 1, 1, 0.12 if mati else 0.42)), true)
	_ikon_di(ikon, t.pos, r * 1.12, _p(Color(1, 1, 1, 0.28 if mati else 0.95)))
	if jumlah >= 0:
		var q: Vector2 = t.pos + Vector2(r * 0.72, -r * 0.72)
		_lingkaran(q, 16 * u, _p(Color(0.05, 0.06, 0.055, 0.85)))
		_teks(q, str(jumlah), roundi(20 * u), _p(Ui.REDUP if mati else Ui.TEKS), 750, 0, false)


## Warna tombol menurut kepekatan yang dipilih pemain.
func _p(w: Color) -> Color:
	return Color(w, w.a * pekat)


func _gambar_jeda() -> void:
	var j: Dictionary = tombol["jeda"]
	_lingkaran(j.pos, j.r, _p(Color(0.04, 0.05, 0.045, 0.42)))
	_ikon_di("jeda", j.pos, j.r * 0.95, _p(Color(1, 1, 1, 0.9)))


func _gambar_contoh() -> void:
	_bulat("tembak", "tembak")
	if tombol.has("tembak2"):
		_bulat("tembak2", "tembak")
	_bulat("bidik", "bidik")
	_bulat("isi", "isi")
	for g in Data.URUTAN_GRANAT:
		_bulat(g, g, Data.GRANAT[g].jumlah)
	_bulat("obat", "obat", Data.OBAT.jumlah)
	var rak: Array = []
	for id in [Simpan.utama, Simpan.pistol]:
		rak.append({id = id, isi = Data.SENJATA[id].mag, sedia = Data.SENJATA[id].mag * 3})
	_gambar_senjata(rak, 0, false)
	_gambar_jeda()


func _draw() -> void:
	_k = self
	if contoh or dunia == null or dunia.senjata.model == null:
		return
	var v := size
	var t := v * 0.5
	var s := dunia.senjata
	# penunjuk arah
	for x in tanda:
		_gambar_tanda(x, v)
	# luka dari arah mana
	for x in luka:
		var l: Vector3 = dunia.kamera.global_basis.inverse() * x.arah
		var a := atan2(l.x, -l.z) - PI / 2
		var al := clampf(x.t, 0.0, 1.0)
		_k.draw_arc(t, 176, a - 0.30, a + 0.30, 20, Color(Ui.MERAH, 0.85 * al), 11, true)
	# bidikan
	if not gugur and not mode_kunci and not s.status in ["mati"]:
		_gambar_bidik(t, s)
	if mode_kunci:
		_k.draw_arc(t, 74, 0, TAU, 48, Color(Ui.AKSEN, 0.9), 3, true)
		for i in 4:
			var d := Vector2.from_angle(i * PI / 2)
			_k.draw_line(t + d * 60, t + d * 92, Ui.AKSEN, 3, true)
	if _kena_t > 0.0:
		var w: Color = [Color.WHITE, Color.WHITE, Ui.AKSEN, Ui.MERAH][_kena_jenis]
		var f := _kena_t / 0.32
		w.a = clampf(f * 2.0, 0.0, 1.0)
		for i in 4:
			var d := Vector2.from_angle(PI / 4 + i * PI / 2)
			_k.draw_line(t + d * (13 + 5 * (1.0 - f)), t + d * (31 + 9 * (1.0 - f)), w, 4 if _kena_jenis > 1 else 3, true)
	var yy := _aman.y + 32
	for x in kabar:
		var wk: Color = x.warna
		wk.a = clampf(x.t, 0.0, 1.0)
		_teks(Vector2(v.x - _aman.z - 4, yy), x.teks, 21, wk, 620, 1)
		yy += 32
	# pesan besar
	if _pesan_t > 0.0:
		var al := clampf(_pesan_t * 3.0, 0.0, 1.0) * clampf((_pesan_lama - _pesan_t) * 6.0, 0.0, 1.0)
		_teks(Vector2(t.x, v.y * 0.27), pesan, 54, Color(Ui.TEKS, al), 800)
		if pesan_kecil != "":
			_teks(Vector2(t.x, v.y * 0.27 + 48), pesan_kecil, 26, Color(Ui.TEKS, al), 550)
	if s.kini().isi <= 0 and not gugur and not mode_kunci and s.status == "siap":
		_teks(t + Vector2(0, 92), Kata.k("habis") if s.kini().sedia <= 0 and not s.tak_habis else Kata.k("kosong"), 26, Ui.AKSEN, 750)
	if gugur:
		_teks(t + Vector2(0, -20), Kata.k("gugur") if gugur_teks == "" else gugur_teks, 40, Ui.TEKS, 800)


func _gambar_bidik(t: Vector2, s: SenjataTangan) -> void:
	var w := Color(0.96, 0.96, 0.92, 0.92)
	if sasaran == 1:
		w = Color(1.0, 0.32, 0.25)
	elif sasaran == 2:
		w = Color(0.55, 0.85, 0.45)
	if sasaran == 2:
		_k.draw_line(t - Vector2(14, 14), t + Vector2(14, 14), w, 4, true)
		_k.draw_line(t - Vector2(14, -14), t + Vector2(14, -14), w, 4, true)
		return
	var al := 1.0 - smoothstep(0.3, 0.8, s.t_bidik)
	if al <= 0.01:
		return
	w.a *= al
	var sebar := deg_to_rad(s.sebar_kini())
	var r := tan(sebar) / dunia.tan_h * size.x * 0.5 + 7.0
	var h := Color(0, 0, 0, 0.45 * al)
	for i in 4:
		var d := Vector2.from_angle(i * PI / 2)
		_k.draw_line(t + d * (r - 1), t + d * (r + 16), h, 6, true)
		_k.draw_line(t + d * r, t + d * (r + 15), w, 3, true)
	_lingkaran(t, 3.9, h)
	_lingkaran(t, 2.7, w)


func _gambar_senjata(rak: Array, aktif: int, tak_habis: bool) -> void:
	# digambar pada ukuran asli, lalu digeser dan diperbesar sekaligus; angka penting tidak pernah terlalu pudar
	var kt0: Rect2 = tombol["ganti"].kotak
	var k := Rect2(Vector2.ZERO, RAK)
	var pk := maxf(pekat, 0.55)
	_k.draw_set_transform(kt0.position, 0.0, Vector2.ONE * (kt0.size.x / RAK.x))
	# darah
	var hb := Rect2(k.position.x, k.position.y - 26, k.size.x, 12)
	_k.draw_rect(hb.grow(2), Color(0, 0, 0, 0.45))
	var f := clampf(darah_lihat / Data.DARAH_PENUH, 0.0, 1.0)
	var w := Ui.TEKS if f > 0.35 else Ui.MERAH
	_k.draw_rect(Rect2(hb.position, Vector2(hb.size.x * f, hb.size.y)), w)
	if obat_t >= 0.0:
		_k.draw_rect(Rect2(hb.position, Vector2(hb.size.x * clampf(obat_t, 0.0, 1.0), hb.size.y)), Color(Ui.HIJAU, 0.75))
	_teks(Vector2(hb.position.x, hb.position.y - 20), "+ " + str(maxi(0, darah)), 26, w, 780, -1)
	var x := k.position.x
	for i in rak.size():
		var a := i == aktif
		var l := 250.0 if a else 134.0
		var kt := Rect2(x, k.position.y, l, k.size.y)
		_k.draw_rect(kt, Color(0.04, 0.05, 0.045, (0.58 if a else 0.36) * pk))
		if a:
			_k.draw_rect(Rect2(kt.position, Vector2(kt.size.x, 3)), Ui.AKSEN)
		var r: Dictionary = rak[i]
		var tx: Texture2D = _ikon[r.id]
		var us := tx.get_size()
		var m := minf((118.0 if a else 114.0) / us.x, 52.0 / us.y)
		_k.draw_texture_rect(tx, Rect2(Vector2(x + 10 + (116.0 - us.x * m) * 0.5, kt.get_center().y - us.y * m * 0.5 + 1), us * m), false, Color(1, 1, 1, (0.95 if a else 0.55) * pk))
		if a:
			var sedikit: bool = r.isi <= Data.SENJATA[r.id].mag * 0.25
			_teks(Vector2(x + 188, kt.get_center().y - 7), str(r.isi), 40, Ui.MERAH if sedikit else Ui.TEKS, 780, 0, false)
			_teks(Vector2(x + 188, kt.get_center().y + 25), "/ ∞" if tak_habis else "/ %d" % r.sedia, 19, Ui.REDUP, 600, 0, false)
		x += l + 8
	_k.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _gambar_atas(v: Vector2) -> void:
	var y := _aman.y + 32
	if atas != "":
		var l := 128.0
		_k.draw_rect(Rect2(v.x * 0.5 - l * 0.5, y - 26, l, 52), Color(0.04, 0.05, 0.045, 0.62))
		_teks(Vector2(v.x * 0.5, y), atas, 30, Ui.TEKS, 750, 0, false)
	if atas_kiri != "":
		_k.draw_rect(Rect2(v.x * 0.5 - 166, y - 26, 98, 52), Color(warna_kiri.darkened(0.55), 0.80))
		_teks(Vector2(v.x * 0.5 - 117, y), atas_kiri, 32, Ui.TEKS, 800, 0, false)
	if atas_kanan != "":
		_k.draw_rect(Rect2(v.x * 0.5 + 68, y - 26, 98, 52), Color(warna_kanan.darkened(0.55), 0.80))
		_teks(Vector2(v.x * 0.5 + 117, y), atas_kanan, 32, Ui.TEKS, 800, 0, false)


func _gambar_tanda(x: Dictionary, v: Vector2) -> void:
	var p := dunia.ke_layar(dunia.kamera.global_position + x.arah * 10.0)
	var batas := Rect2(Vector2.ZERO, v).grow(-70)
	var t := v * 0.5
	if p.x > -1e5 and batas.has_point(p):
		if x.get("teks", "") != "":
			_teks(p + Vector2(0, -16), x.teks, 21, x.warna, 700)
			var a := PackedVector2Array([p + Vector2(-8, 2), p + Vector2(8, 2), p + Vector2(0, 12)])
			_k.draw_colored_polygon(a, x.warna)
		return
	if not x.get("tepi", false):
		return
	# di luar layar: panah di pinggir
	var l: Vector3 = dunia.kamera.global_basis.inverse() * x.arah
	var d := Vector2(l.x, -l.y * 0.6)
	if l.z > 0.0:
		d = Vector2(signf(l.x) if absf(l.x) > 0.01 else 1.0, -l.y * 0.4)
	d = d.normalized()
	var ja := Vector2(v.x * 0.5 - 250, v.y * 0.5 - 150)
	var q := t + d * minf(ja.x / maxf(absf(d.x), 0.001), ja.y / maxf(absf(d.y), 0.001))
	var n := Vector2(-d.y, d.x)
	_k.draw_colored_polygon(PackedVector2Array([q + d * 24, q - d * 8 + n * 19, q - d * 1, q - d * 8 - n * 19]), Color(0, 0, 0, 0.35))
	_k.draw_colored_polygon(PackedVector2Array([q + d * 21, q - d * 7 + n * 15, q - d * 1, q - d * 7 - n * 15]), x.warna)
