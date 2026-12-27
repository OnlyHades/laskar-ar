class_name AturTombol
extends Control
## Layar untuk memindah tombol permainan, mengubah ukurannya, dan mengatur kepekatannya.

signal selesai

const LEKAT := 9.0             ## jarak tempel ke garis tombol lain
## Susunan empat jari: tembak dan bidik juga ada di atas, untuk telunjuk.
const EMPAT := {
	"tembak2": [0.0, 0.0, 92.0, 196.0, 1.15],
	"bidik": [1.0, 0.0, -92.0, 196.0, 1.15],
	"isi": [1.0, 1.0, -290.0, -108.0, 1.1],
}

var hud: Hud
var pilih := ""
var _seret := false
var _sudah := false            ## jari sudah cukup jauh bergeser
var _awal := Vector2.ZERO
var _beda := Vector2.ZERO
var _garis: Array = []         ## garis bantu: [dari, ke]
var _atas: Control
var _panel: PanelContainer
var _ket: Label
var _l_ukur: Label
var _s_ukur: HSlider
var _s_pekat: HSlider
var _diam := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var g := ColorRect.new()
	g.color = Color(0.03, 0.035, 0.033, 0.45)
	g.set_anchors_preset(Control.PRESET_FULL_RECT)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(g)
	hud = Hud.new()
	hud.contoh = true
	add_child(hud)
	_atas = Control.new()
	_atas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_atas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_atas.draw.connect(_gambar)
	add_child(_atas)
	_bangun()
	_segarkan()
	get_viewport().size_changed.connect(_segarkan)


func _bangun() -> void:
	_panel = Ui.panel(Color(Ui.PANEL, 0.95), Vector4(26, 14, 26, 18))
	add_child(_panel)
	var k := Ui.kolom(10)
	k.custom_minimum_size = Vector2(860, 0)
	_panel.add_child(k)
	var h := Ui.baris(18)
	k.add_child(h)
	h.add_child(Ui.teks(Kata.k("tata_judul"), 25, Ui.TEKS, 800))
	_ket = Ui.teks("", 18, Ui.REDUP, 540)
	_ket.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ket.clip_text = true
	_ket.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_ket)
	var b := Ui.baris(36)
	k.add_child(b)
	_l_ukur = Ui.teks("", 18, Ui.AKSEN, 640)
	_s_ukur = Ui.geser(1.0, _ubah_ukuran)
	_s_ukur.min_value = Hud.KECIL
	_s_ukur.max_value = Hud.BESAR
	_s_pekat = Ui.geser(hud.pekat, func(v: float): hud.pekat = v)
	_s_pekat.min_value = 0.2
	for x in [[_l_ukur, _s_ukur], [Ui.teks(Kata.k("pekat"), 18, Ui.REDUP, 600), _s_pekat]]:
		var v := Ui.kolom(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(x[0])
		(x[1] as Control).custom_minimum_size = Vector2(0, 48)
		v.add_child(x[1])
		b.add_child(v)
	var c := Ui.baris(10)
	k.add_child(c)
	var kr := Ui.tombol("", false, 18, 58)
	var tulis := func():
		kr.text = "%s: %s" % [Kata.k("tembak_kiri"), Kata.k("nyala") if hud.kiri else Kata.k("mati_")]
	tulis.call()
	kr.pressed.connect(func():
		hud.kiri = not hud.kiri
		if pilih == "tembak2":
			pilih = ""
		hud._susun()
		tulis.call()
		_segarkan())
	c.add_child(kr)
	var bawaan := func(isi: Dictionary):
		hud.tata = isi.duplicate(true)
		hud.kiri = true
		pilih = ""
		hud._susun()
		tulis.call()
		_segarkan()
	for x in [["dua_jari", {}], ["empat_jari", EMPAT]]:
		var t := Ui.tombol(Kata.k(x[0]), false, 18, 58)
		t.pressed.connect(func(): bawaan.call(x[1]))
		c.add_child(t)
	c.add_child(Ui.celah())
	var n := Ui.tombol(Kata.k("batal"), false, 20, 58)
	n.set_meta("mundur", true)
	n.pressed.connect(batal)
	c.add_child(n)
	var s := Ui.tombol(Kata.k("simpan"), true, 22, 58)
	s.pressed.connect(simpan)
	c.add_child(s)


func simpan() -> void:
	Simpan.tata = Simpan.periksa_tata(hud.tata)
	Simpan.pekat = hud.pekat
	Simpan.tembak_kiri = hud.kiri
	Simpan.tulis()
	selesai.emit()


func batal() -> void:
	selesai.emit()


func _segarkan() -> void:
	var tindih := bertumpuk()
	_ket.text = Kata.k("tindih") if not tindih.is_empty() else Kata.k("tata_isi")
	_ket.add_theme_color_override("font_color", Ui.MERAH if not tindih.is_empty() else Ui.REDUP)
	_diam = true
	if pilih != "":
		_s_ukur.value = hud.ukuran(pilih)
	else:
		var j := 0.0
		for k: String in hud.tombol:
			j += hud.ukuran(k)
		_s_ukur.value = j / hud.tombol.size()
	_diam = false
	_l_ukur.text = "%s: %s" % [Kata.k("ukuran"), Kata.k("tb_" + pilih) if pilih != "" else Kata.k("semua")]
	_panel.reset_size()
	_panel.position = Vector2((get_viewport_rect().size.x - _panel.get_combined_minimum_size().x) * 0.5, hud.daerah().position.y)
	_atas.queue_redraw()


## Tanpa pilihan, semua tombol berubah bersama.
func _ubah_ukuran(v: float) -> void:
	if _diam:
		return
	for k: String in ([pilih] if pilih != "" else hud.tombol.keys()):
		hud.pindah(k, hud.tombol[k].pos, v)
	_segarkan()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			pilih = hud._pada(e.position)
			_seret = pilih != ""
			_sudah = false
			_awal = e.position
			if _seret:
				_beda = hud.tombol[pilih].pos - e.position
			_segarkan()
		elif _seret:
			_seret = false
			_garis = []
			_panel.modulate.a = 1.0
			_segarkan()
		accept_event()
	elif e is InputEventMouseMotion and _seret:
		if not _sudah and e.position.distance_to(_awal) > 8.0:
			_sudah = true
			_panel.modulate.a = 0.12
		if _sudah:
			_geser(e.position + _beda)
		accept_event()


func _geser(p: Vector2) -> void:
	_garis = []
	var s := hud.ukuran(pilih)
	p = Hud.jepit(pilih, p, s, hud.daerah())
	var dx := LEKAT
	var dy := LEKAT
	var q := p
	for k: String in hud.tombol:
		if k == pilih:
			continue
		var o: Vector2 = hud.tombol[k].pos
		if absf(o.x - p.x) < dx:
			dx = absf(o.x - p.x)
			q.x = o.x
		if absf(o.y - p.y) < dy:
			dy = absf(o.y - p.y)
			q.y = o.y
	if dx < LEKAT:
		_garis.append([Vector2(q.x, 0), Vector2(q.x, size.y)])
	if dy < LEKAT:
		_garis.append([Vector2(0, q.y), Vector2(size.x, q.y)])
	hud.pindah(pilih, q, s)
	_atas.queue_redraw()


static func _kotak(t: Dictionary, k: String, s: float) -> Rect2:
	var b := Hud.badan(k, s)
	return Rect2(t.pos.x - b.x, t.pos.y - b.y, b.x + b.z, b.y + b.w)


## Tombol-tombol yang saling menutupi.
func bertumpuk() -> Array:
	var h := {}
	var d: Array = hud.tombol.keys()
	for i in d.size():
		for j in range(i + 1, d.size()):
			var a: Dictionary = hud.tombol[d[i]]
			var b: Dictionary = hud.tombol[d[j]]
			var kena: bool
			if d[i] == "ganti" or d[j] == "ganti":
				var g: bool = d[i] == "ganti"
				var kt := _kotak(a if g else b, "ganti", hud.ukuran("ganti"))
				var l: Dictionary = b if g else a
				kena = (l.pos as Vector2).distance_to((l.pos as Vector2).clamp(kt.position, kt.end)) < l.r - 4.0
			else:
				kena = (a.pos as Vector2).distance_to(b.pos) < a.r + b.r - 6.0
			if kena:
				h[d[i]] = true
				h[d[j]] = true
	return h.keys()


func _gambar() -> void:
	for g in _garis:
		_atas.draw_line(g[0], g[1], Color(Ui.AKSEN, 0.55), 2.0)
	var tindih := bertumpuk()
	for k: String in hud.tombol:
		var w := Color(1, 1, 1, 0.16)
		var l := 2.0
		if k in tindih:
			w = Ui.MERAH
			l = 3.0
		if k == pilih:
			w = Ui.AKSEN if k not in tindih else Ui.MERAH
			l = 4.0
		var t: Dictionary = hud.tombol[k]
		if k == "ganti":
			_atas.draw_rect(_kotak(t, k, hud.ukuran(k)).grow(6), w, false, l)
		else:
			_atas.draw_arc(t.pos, t.r + 7.0, 0, TAU, 64, w, l, true)
