class_name LayarMenu
extends CanvasLayer
## Semua layar di luar permainan: menu, gudang senjata, setelan, kredit, keamanan, izin, dan ruang.

signal main_latihan
signal ganti_senjata(id: String)

var wadah: Control
var kini := ""
var panggung: Panggung
var _isi_daftar: Callable
var _pesan: Label


func _ready() -> void:
	layer = 5
	wadah = Control.new()
	wadah.set_anchors_preset(Control.PRESET_FULL_RECT)
	wadah.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wadah)
	Jaringan.berubah.connect(func():
		if kini == "ruang":
			buka("ruang"))
	Jaringan.tersambung.connect(func(): buka("ruang"))
	Jaringan.putus.connect(func(k: String):
		if kini in ["ruang", "sambung"]:
			buka("lobi")
			beri_pesan(Kata.k(k)))
	Jaringan.ditemukan_baru.connect(func():
		if kini == "lobi" and _isi_daftar.is_valid():
			_isi_daftar.call())
	get_viewport().size_changed.connect(func():
		if kini not in ["", "lobi", "tata"]:
			buka(kini))


func tutup() -> void:
	kini = ""
	_bersih()
	Jaringan.dengar(false)


func _bersih() -> void:
	for c in wadah.get_children():
		wadah.remove_child(c)
		c.queue_free()
	_isi_daftar = Callable()


func buka(nama: String) -> void:
	kini = nama
	_bersih()
	Jaringan.dengar(nama == "lobi")
	match nama:
		"menu": _menu()
		"gudang": _gudang()
		"setelan": _setelan()
		"tata": _tata()
		"kredit": _kredit()
		"aman": _aman()
		"izin": _izin()
		"lobi": _lobi()
		"sambung": _sambung()
		"ruang": _ruang()


func beri_pesan(s: String, lama := 3.2) -> void:
	if s == "":
		return
	var p := Ui.panel(Color(0.32, 0.10, 0.075, 0.95), Vector4(26, 14, 26, 14))
	p.add_child(Ui.teks(s, 23, Ui.TEKS, 620, true))
	wadah.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 34)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var t := p.create_tween()
	t.tween_interval(lama)
	t.tween_property(p, "modulate:a", 0.0, 0.4)
	t.tween_callback(p.queue_free)


func kembali() -> void:
	match kini:
		"menu", "": get_tree().quit()
		"ruang", "sambung":
			Jaringan.keluar()
			buka("lobi")
		"aman", "izin": buka("menu")
		"tata": buka("setelan")
		_:
			Simpan.tulis()
			buka("menu")


## Kerangka layar: judul di atas dengan tombol kembali, isi di bawahnya.
func _kerangka(judul: String, gelap := 0.0) -> VBoxContainer:
	if gelap > 0.0:
		var g := ColorRect.new()
		g.color = Color(Ui.GELAP, gelap)
		g.set_anchors_preset(Control.PRESET_FULL_RECT)
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wadah.add_child(g)
	var m := Ui.layar(self)
	wadah.add_child(m)
	var k := Ui.kolom(18)
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(k)
	var h := Ui.baris(22)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b := Ui.tombol("‹  " + Kata.k("kembali"), false, 24, 64)
	b.set_meta("mundur", true)
	b.pressed.connect(kembali)
	h.add_child(b)
	h.add_child(Ui.teks(judul, 36, Ui.TEKS, 800))
	k.add_child(h)
	return k


# ------------------------------------------------------------------ menu utama

func _menu() -> void:
	if panggung:
		panggung.geser_x = 0.32
		panggung.dekat = 1.28
		panggung.tampilkan(Simpan.utama)
	var m := Ui.layar(self)
	wadah.add_child(m)
	var k := Ui.kolom(0)
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(k)
	var j := Ui.kolom(12)
	j.mouse_filter = Control.MOUSE_FILTER_IGNORE
	j.add_child(Ui.celah(0, 2))
	j.add_child(Ui.logo(76.0))
	var sl := Ui.teks(Kata.k("semboyan"), 19, Ui.REDUP, 640)
	sl.add_theme_font_override("font", Ui.huruf(640, 4))
	j.add_child(sl)
	k.add_child(j)
	k.add_child(Ui.celah())
	var t := Ui.kolom(14)
	t.custom_minimum_size = Vector2(470, 0)
	t.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	for x in [["main", true], ["latihan", false]]:
		var b := Ui.tombol("", x[1], 30, 96)
		var kb := Ui.kolom(-2)
		kb.set_anchors_preset(Control.PRESET_FULL_RECT)
		kb.offset_left = 28
		kb.alignment = BoxContainer.ALIGNMENT_CENTER
		kb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var w := Color(0.08, 0.065, 0.04) if x[1] else Ui.TEKS
		kb.add_child(Ui.teks(Kata.k(x[0]), 31, w, 800))
		kb.add_child(Ui.teks(Kata.k(x[0] + "_ket"), 19, Color(w, 0.78), 560))
		b.add_child(kb)
		b.pressed.connect(func():
			if x[0] == "main":
				buka("lobi")
			else:
				main_latihan.emit())
		t.add_child(b)
	var h := Ui.baris(14)
	for x in ["gudang", "setelan"]:
		var b2 := Ui.tombol(Kata.k(x), false, 22, 70)
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b2.pressed.connect(func(): buka(x))
		h.add_child(b2)
	t.add_child(h)
	k.add_child(t)
	k.add_child(Ui.celah(0, 20))
	var f := Ui.baris(16)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_child(Ui.teks(Kata.k("oleh"), 21, Ui.TEKS, 640))
	var c := Ui.tombol(Kata.k("kredit"), false, 18, 46)
	c.pressed.connect(func(): buka("kredit"))
	f.add_child(c)
	f.add_child(Ui.celah())
	f.add_child(Ui.teks("%s   ·   v%s" % [Simpan.nama, Data.VERSI], 19, Ui.REDUP, 550))
	k.add_child(f)


func _kredit() -> void:
	var k := _kerangka(Kata.k("kredit"), 0.80)
	var g := ScrollContainer.new()
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	g.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	k.add_child(g)
	var i := Ui.kolom(18)
	i.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_child(i)
	var lg := Ui.logo(58.0)
	lg.alignment = BoxContainer.ALIGNMENT_CENTER
	i.add_child(lg)
	i.add_child(Ui.teks(Kata.k("oleh"), 30, Ui.AKSEN, 750, true))
	var l := Ui.isi(Kata.k("kredit_isi"), 23)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	i.add_child(l)


# ------------------------------------------------------------------ gudang senjata

var _lihat := ""


func _gudang() -> void:
	if _lihat == "":
		_lihat = Simpan.utama
	if panggung:
		panggung.geser_x = 0.02
		panggung.dekat = 1.18
		panggung.tampilkan(_lihat)
	var s: Dictionary = Data.SENJATA[_lihat]
	var k := _kerangka(Kata.k("gudang"))
	# kelas di kanan atas
	var h: HBoxContainer = k.get_child(0)
	h.add_child(Ui.celah())
	h.add_child(Ui.pilihan(Data.KELAS.map(func(x): return Kata.k(x)), Data.KELAS.find(s.kelas), func(i: int):
		for id in Data.URUTAN:
			if Data.SENJATA[id].kelas == Data.KELAS[i]:
				_lihat = id
				break
		buka("gudang"), 20, 58))
	k.add_child(Ui.celah())
	var b := Ui.baris(24)
	b.alignment = BoxContainer.ALIGNMENT_END
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	k.add_child(b)
	# keterangan
	var p := Ui.panel(Ui.PANEL, Vector4(22, 16, 22, 18))
	p.custom_minimum_size = Vector2(430, 0)
	p.size_flags_vertical = Control.SIZE_SHRINK_END
	b.add_child(p)
	var pk := Ui.kolom(7)
	p.add_child(pk)
	pk.add_child(Ui.teks(s.nama, 40, Ui.TEKS, 820))
	pk.add_child(Ui.teks("%s   ·   %s   ·   %d" % [s.asal, s.peluru, s.mag], 19, Ui.REDUP, 560))
	pk.add_child(Ui.celah(0, 2))
	var tepat: float = clampf(1.0 - s.sebar_b * 1.1, 0.12, 1.0) if s.kelas != "shotgun" else 0.2
	for x in [["kerusakan", clampf(s.rusak * s.get("butir", 1) / 104.0, 0.05, 1.0)], ["laju", clampf(s.rpm / 850.0, 0.05, 1.0)], ["tepat", tepat], ["jangkau", clampf(sqrt(s.jauh / 200.0), 0.05, 1.0)], ["kendali", clampf(1.1 - s.tendang[0] / 4.6, 0.08, 1.0)]]:
		var r := Ui.baris(12)
		var t := Ui.teks(Kata.k(x[0]), 18, Ui.REDUP, 560)
		t.custom_minimum_size = Vector2(130, 0)
		r.add_child(t)
		var bg := ProgressBar.new()
		bg.show_percentage = false
		bg.max_value = 1.0
		bg.value = x[1]
		bg.custom_minimum_size = Vector2(0, 9)
		bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bg.add_theme_stylebox_override("background", Ui.kotak(Color(1, 1, 1, 0.12), 2, Color.TRANSPARENT, 0, Vector4.ZERO))
		bg.add_theme_stylebox_override("fill", Ui.kotak(Ui.TEKS, 2, Color.TRANSPARENT, 0, Vector4.ZERO))
		r.add_child(bg)
		pk.add_child(r)
	# pilihan senjata di kelas ini
	var kn := Ui.kolom(14)
	kn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kn.size_flags_vertical = Control.SIZE_SHRINK_END
	kn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(kn)
	var pakai: bool = _lihat in [Simpan.utama, Simpan.pistol]
	var tp := Ui.tombol(Kata.k("terpakai") if pakai else Kata.k("pakai"), not pakai, 28, 78)
	tp.custom_minimum_size.x = 300
	tp.size_flags_horizontal = Control.SIZE_SHRINK_END
	tp.disabled = pakai
	tp.pressed.connect(func():
		if Data.utama(_lihat):
			Simpan.utama = _lihat
		else:
			Simpan.pistol = _lihat
		Simpan.tulis()
		Suara.main("ganti_senjata", -2.0)
		buka("gudang"))
	kn.add_child(tp)
	var d := Ui.baris(10)
	d.alignment = BoxContainer.ALIGNMENT_END
	kn.add_child(d)
	for id in Data.URUTAN:
		if Data.SENJATA[id].kelas != s.kelas:
			continue
		var kb := Ui.tombol("", false, 18, 108)
		kb.custom_minimum_size.x = 184
		kb.add_theme_stylebox_override("normal", Ui.kotak(Ui.PANEL2 if id == _lihat else Color(Ui.PANEL, 0.75), 4, Ui.AKSEN if id == _lihat else Ui.GARIS, 2 if id == _lihat else 1))
		var kv := Ui.kolom(4)
		kv.set_anchors_preset(Control.PRESET_FULL_RECT)
		kv.alignment = BoxContainer.ALIGNMENT_CENTER
		kv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kv.add_child(Ui.gambar("res://aset/gambar/%s.png" % id, Vector2(150, 48), Color(1, 1, 1, 0.95)))
		var dipakai: bool = id in [Simpan.utama, Simpan.pistol]
		kv.add_child(Ui.teks(Data.SENJATA[id].nama, 18, Ui.AKSEN if dipakai else Ui.TEKS, 680, true))
		kb.add_child(kv)
		kb.pressed.connect(func():
			_lihat = id
			buka("gudang"))
		d.add_child(kb)


# ------------------------------------------------------------------ setelan

func _setelan() -> void:
	var k := _kerangka(Kata.k("setelan"), 0.80)
	var g := ScrollContainer.new()
	g.size_flags_vertical = Control.SIZE_EXPAND_FILL
	g.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	k.add_child(g)
	var r := GridContainer.new()
	r.columns = 2
	r.add_theme_constant_override("h_separation", 60)
	r.add_theme_constant_override("v_separation", 16)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var susun := Ui.kolom(16)
	susun.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_child(susun)
	susun.add_child(r)
	# pilihan nyala/mati pendek, jadi cukup tiga per baris
	var r3 := GridContainer.new()
	r3.columns = 3
	r3.add_theme_constant_override("h_separation", 40)
	r3.add_theme_constant_override("v_separation", 16)
	susun.add_child(r3)
	var tambah := func(kunci: String, isi: Control, ke: Container = r):
		var kv := Ui.kolom(6)
		kv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		kv.add_child(Ui.teks(Kata.k(kunci), 20, Ui.REDUP, 600))
		kv.add_child(isi)
		ke.add_child(kv)
	var n := LineEdit.new()
	n.text = Simpan.nama
	n.max_length = 14
	n.custom_minimum_size = Vector2(380, 60)
	n.add_theme_font_override("font", Ui.huruf(600))
	n.add_theme_font_size_override("font_size", 24)
	n.add_theme_color_override("font_color", Ui.TEKS)
	n.add_theme_stylebox_override("normal", Ui.kotak(Ui.PANEL2, 4, Ui.GARIS))
	n.add_theme_stylebox_override("focus", Ui.kotak(Ui.PANEL2, 4, Ui.AKSEN))
	n.text_changed.connect(func(s: String):
		if Simpan.bersihkan(s) != "":
			Simpan.nama = Simpan.bersihkan(s))
	tambah.call("nama", n)
	tambah.call("bahasa", Ui.pilihan(["English", "Indonesia"], 1 if Kata.bahasa == "id" else 0, func(i: int):
		Kata.bahasa = "id" if i == 1 else "en"
		Simpan.tulis()
		buka("setelan")))
	var at := Ui.tombol(Kata.k("atur"), true, 22, 60)
	at.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	at.custom_minimum_size.x = 380
	at.pressed.connect(func():
		Simpan.tulis()
		buka("tata"))
	tambah.call("tata", at)
	tambah.call("suara", Ui.geser(Simpan.suara, func(v: float):
		Simpan.suara = v
		Suara.terapkan()))
	tambah.call("musik", Ui.geser(Simpan.musik, func(v: float):
		Simpan.musik = v
		Suara.terapkan()))
	var pil := func(kunci: String, nilai: bool, ganti: Callable):
		tambah.call(kunci, Ui.pilihan([Kata.k("mati_"), Kata.k("nyala")], 1 if nilai else 0, func(i: int): ganti.call(i == 1)), r3)
	tambah.call("mutu", Ui.pilihan([Kata.k("otomatis"), Kata.k("rendah"), Kata.k("sedang"), Kata.k("tinggi")], 0 if Simpan.otomatis else Simpan.mutu + 1, func(i: int):
		Simpan.otomatis = i == 0
		if i > 0:
			Simpan.mutu = i - 1
		Mutu.terapkan()))
	pil.call("hitung_fps", Simpan.tampil_fps, func(b: bool): Simpan.tampil_fps = b)
	pil.call("getar", Simpan.getar, func(b: bool):
		Simpan.getar = b
		Alat.getar(60, 0.7))
	if Alat.punya_senter():
		pil.call("senter", Simpan.senter, func(b: bool):
			Simpan.senter = b
			if b:
				Simpan.kilat_pelan = false
				buka("setelan")
				beri_pesan(Kata.k("senter_awas"), 6.0))
	pil.call("kilat_pelan", Simpan.kilat_pelan, func(b: bool):
		Simpan.kilat_pelan = b
		if b and Simpan.senter:
			Simpan.senter = false
			buka("setelan"))
	pil.call("kidal", Simpan.kidal, func(b: bool): Simpan.kidal = b)


## Memindah dan mengubah ukuran tombol permainan.
func _tata() -> void:
	if panggung:
		panggung.geser_x = 0.0
		panggung.dekat = 1.0
		panggung.tampilkan(Simpan.utama)
	var a := AturTombol.new()
	a.selesai.connect(func(): buka("setelan"))
	wadah.add_child(a)


# ------------------------------------------------------------------ keamanan dan izin

func _aman() -> void:
	var k := _kerangka(Kata.k("aman_judul"), 0.88)
	k.add_child(Ui.celah())
	for i in range(1, 6):
		var h := Ui.baris(20)
		var l := Ui.teks(str(i), 30, Ui.AKSEN, 800)
		l.custom_minimum_size = Vector2(34, 0)
		h.add_child(l)
		h.add_child(Ui.isi(Kata.k("aman%d" % i), 27, Ui.TEKS, 520))
		k.add_child(h)
	k.add_child(Ui.celah())
	var b := Ui.tombol(Kata.k("mengerti"), true, 28, 80)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.pressed.connect(func(): sudah_aman.emit())
	k.add_child(b)


signal sudah_aman
signal minta_izin


func _izin(ditolak := false) -> void:
	var k := _kerangka(Kata.k("izin_judul"), 0.88)
	k.add_child(Ui.celah())
	k.add_child(Ui.isi(Kata.k("izin_isi"), 30, Ui.TEKS, 560))
	k.add_child(Ui.isi(Kata.k("aman5"), 24, Ui.REDUP))
	if ditolak:
		k.add_child(Ui.isi(Kata.k("izin_tolak_ios" if Alat.iphone else "izin_tolak"), 24, Ui.MERAH, 600))
	k.add_child(Ui.celah())
	var b := Ui.tombol(Kata.k("izinkan"), true, 28, 80)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.pressed.connect(func(): minta_izin.emit())
	k.add_child(b)


func izin_ditolak() -> void:
	kini = "izin"
	_bersih()
	_izin(true)


# ------------------------------------------------------------------ mencari dan membuat ruang

var _mode := "tim"


func _lobi() -> void:
	var k := _kerangka(Kata.k("main"), 0.80)
	var h := Ui.baris(28)
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	k.add_child(h)
	# kiri: buat ruang
	var a := Ui.panel()
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	var ak := Ui.kolom(12)
	a.add_child(ak)
	ak.add_child(Ui.teks(Kata.k("buat"), 25, Ui.AKSEN, 780))
	var modes := Data.MODE.keys()
	for m in modes:
		var b := Ui.tombol("", false, 24, 84)
		b.add_theme_stylebox_override("normal", Ui.kotak(Ui.PANEL2 if m == _mode else Color(Ui.PANEL, 0.6), 4, Ui.AKSEN if m == _mode else Ui.GARIS, 2 if m == _mode else 1))
		var kv := Ui.kolom(0)
		kv.set_anchors_preset(Control.PRESET_FULL_RECT)
		kv.offset_left = 22
		kv.alignment = BoxContainer.ALIGNMENT_CENTER
		kv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kv.add_child(Ui.teks(Kata.k(m), 25, Ui.TEKS, 760))
		kv.add_child(Ui.teks(Kata.k(m + "_ket"), 18, Ui.REDUP, 540))
		b.add_child(kv)
		b.pressed.connect(func():
			_mode = m
			buka("lobi"))
		ak.add_child(b)
	ak.add_child(Ui.celah())
	var c := Ui.tombol(Kata.k("buat"), true, 27, 78)
	c.pressed.connect(func():
		if Jaringan.buat_ruang(_mode):
			buka("ruang")
		else:
			beri_pesan(Kata.k("tak_wifi")))
	ak.add_child(c)
	# kanan: gabung
	var g := Ui.panel()
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(g)
	var gk := Ui.kolom(12)
	g.add_child(gk)
	gk.add_child(Ui.teks(Kata.k("gabung"), 25, Ui.AKSEN, 780))
	var d := Ui.kolom(10)
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gk.add_child(d)
	_isi_daftar = func():
		for x in d.get_children():
			d.remove_child(x)
			x.queue_free()
		if Jaringan.ditemukan.is_empty():
			d.add_child(Ui.isi(Kata.k("cari_ruang"), 22, Ui.TEKS, 560))
			d.add_child(Ui.isi(Kata.k("wifi_sama"), 19, Ui.REDUP))
			if Alat.iphone:
				d.add_child(Ui.isi(Kata.k("wifi_iphone"), 19, Ui.REDUP))
			return
		for ip in Jaringan.ditemukan.keys().slice(0, 3):
			var r: Dictionary = Jaringan.ditemukan[ip]
			var b := Ui.tombol("", false, 22, 74)
			var hb := Ui.baris()
			hb.set_anchors_preset(Control.PRESET_FULL_RECT)
			hb.offset_left = 20
			hb.offset_right = -20
			hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.add_child(Ui.teks(r.nama, 25, Ui.TEKS, 720))
			hb.add_child(Ui.celah())
			hb.add_child(Ui.teks("%s   %d/8" % [Kata.k(r.mode) if r.fase == "lobi" else Kata.k("sedang_main"), r.jumlah], 20, Ui.REDUP, 600))
			b.add_child(hb)
			b.disabled = r.fase != "lobi" or r.jumlah >= 8
			b.pressed.connect(func(): _gabung(ip))
			d.add_child(b)
	_isi_daftar.call()
	var kh := Ui.baris(12)
	gk.add_child(kh)
	var e := LineEdit.new()
	e.placeholder_text = Kata.k("masukkan_kode")
	e.max_length = 8
	e.custom_minimum_size = Vector2(0, 78)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.add_theme_font_override("font", Ui.huruf(700, 4))
	e.add_theme_font_size_override("font_size", 27)
	e.add_theme_color_override("font_color", Ui.TEKS)
	e.add_theme_stylebox_override("normal", Ui.kotak(Ui.PANEL2, 4, Ui.GARIS))
	e.add_theme_stylebox_override("focus", Ui.kotak(Ui.PANEL2, 4, Ui.AKSEN))
	kh.add_child(e)
	var o := Ui.tombol(Kata.k("gabung").split(" ")[0], true, 25, 78)
	kh.add_child(o)
	var jalan := func():
		var ip := Jaringan.dari_kode(e.text)
		if ip == "":
			beri_pesan(Kata.k("tak_ketemu"))
		else:
			_gabung(ip)
	o.pressed.connect(jalan)
	e.text_submitted.connect(func(_s): jalan.call())


func _gabung(ip: String) -> void:
	if Jaringan.gabung(ip):
		buka("sambung")
	else:
		beri_pesan(Kata.k("tak_ketemu"))


func _sambung() -> void:
	var k := _kerangka(Kata.k("gabung"), 0.80)
	k.add_child(Ui.celah())
	k.add_child(Ui.teks(Kata.k("menyambung"), 34, Ui.TEKS, 650, true))
	k.add_child(Ui.celah())


# ------------------------------------------------------------------ ruang tunggu

func _ruang() -> void:
	if not Jaringan.pemain.has(Jaringan.saya):
		return
	var saya: Dictionary = Jaringan.pemain[Jaringan.saya]
	var mode: String = Jaringan.ruang.mode
	var k := _kerangka(Kata.k(mode), 0.80)
	var h: HBoxContainer = k.get_child(0)
	h.add_child(Ui.celah())
	h.add_child(Ui.teks(Kata.k("kode"), 22, Ui.REDUP, 560))
	var f := Ui.teks(Jaringan.kode_ruang(), 44, Ui.AKSEN, 820)
	f.add_theme_font_override("font", Ui.huruf(820, 6))
	h.add_child(f)
	var t := Ui.baris(22)
	t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	k.add_child(t)
	for g in ([-1] if mode == "bebas" else [0, 1]):
		var p := Ui.panel(Ui.PANEL, Vector4(22, 16, 22, 16))
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_child(p)
		var pk := Ui.kolom(8)
		p.add_child(pk)
		var ids := Jaringan.pemain.keys().filter(func(x): return g < 0 or Jaringan.pemain[x].tim == g)
		pk.add_child(Ui.teks("%s   %d/%d" % [Kata.k("bebas") if g < 0 else (Kata.k("merah") if g == 0 else Kata.k("biru")), ids.size(), 8 if g < 0 else 4], 22, Ui.AKSEN if g < 0 else Ui.tim(g), 780))
		var gr := GridContainer.new()
		gr.columns = 2 if g < 0 else 1
		gr.add_theme_constant_override("h_separation", 26)
		gr.add_theme_constant_override("v_separation", 6)
		pk.add_child(gr)
		for id in ids:
			var x: Dictionary = Jaringan.pemain[id]
			var r := Ui.baris(12)
			r.custom_minimum_size = Vector2(560 if g < 0 else 0, 58)
			r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r.add_child(Ui.gambar("res://aset/gambar/%s.png" % x.utama, Vector2(112, 40), Color(1, 1, 1, 0.85)))
			r.add_child(Ui.teks(x.nama, 25, Ui.AKSEN if id == Jaringan.saya else Ui.TEKS, 680))
			r.add_child(Ui.celah())
			r.add_child(Ui.teks(Kata.k("tuan") if id == 1 else (Kata.k("siap") if x.siap else Kata.k("belum")), 19, Ui.AKSEN if id == 1 else (Ui.HIJAU if x.siap else Ui.REDUP), 680))
			gr.add_child(r)
	var b := Ui.baris(14)
	k.add_child(b)
	if mode != "bebas":
		var pt := Ui.tombol(Kata.k("pindah"), false, 23, 76)
		pt.pressed.connect(func(): Jaringan.ubah("tim", 1 - saya.tim))
		b.add_child(pt)
	var s1 := _pemilih("utama", saya.utama)
	b.add_child(s1)
	b.add_child(_pemilih("pistol", saya.pistol))
	b.add_child(Ui.celah())
	if Jaringan.tuan:
		var al := Jaringan.alasan_belum()
		if al != "":
			b.add_child(Ui.teks(Kata.k(al), 20, Ui.REDUP, 580))
		var mu := Ui.tombol(Kata.k("mulai"), true, 28, 76)
		mu.custom_minimum_size.x = 260
		mu.disabled = al != ""
		mu.pressed.connect(Jaringan.mulai)
		b.add_child(mu)
	else:
		b.add_child(Ui.teks(Kata.k("tunggu_tuan") if saya.siap else "", 20, Ui.REDUP, 580))
		var si := Ui.tombol(Kata.k("siap"), not saya.siap, 28, 76)
		si.custom_minimum_size.x = 260
		si.pressed.connect(func(): Jaringan.ubah("siap", not saya.siap))
		b.add_child(si)


## Tombol gambar senjata: ditekan untuk pindah ke senjata berikutnya.
func _pemilih(kunci: String, id: String) -> Button:
	var b := Ui.tombol("", false, 18, 76)
	b.custom_minimum_size.x = 208 if kunci == "utama" else 160
	var kv := Ui.kolom(0)
	kv.set_anchors_preset(Control.PRESET_FULL_RECT)
	kv.alignment = BoxContainer.ALIGNMENT_CENTER
	kv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kv.add_child(Ui.gambar("res://aset/gambar/%s.png" % id, Vector2(120, 38)))
	kv.add_child(Ui.teks(Data.SENJATA[id].nama + "  ›", 17, Ui.TEKS, 660, true))
	b.add_child(kv)
	b.pressed.connect(func():
		var d := Data.URUTAN.filter(func(x): return Data.utama(x) == (kunci == "utama"))
		var baru: String = d[(d.find(id) + 1) % d.size()]
		if kunci == "utama":
			Simpan.utama = baru
		else:
			Simpan.pistol = baru
		Simpan.tulis()
		Jaringan.ubah(kunci, baru))
	return b
