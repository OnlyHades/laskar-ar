class_name Pembuka
extends CanvasLayer
## Pembuka singkat saat aplikasi dinyalakan: nama studio, lalu logo yang merakit diri. Sentuh layar untuk melewati.

const LAMA := 3.6
var t := 0.0
var _c: Control
var _l: Texture2D
var _siku: Texture2D
var _pangkat: Texture2D
var _logo: Texture2D
var _bunyi := 0
var _tutup := 1.0


func _ready() -> void:
	layer = 40
	_l = load("res://aset/gambar/lambang_l.png")
	_siku = load("res://aset/gambar/lambang_siku.png")
	_pangkat = load("res://aset/gambar/lambang_pangkat.png")
	_logo = load("res://aset/gambar/logo.png")
	_c = Control.new()
	_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_c.draw.connect(_gambar)
	_c.gui_input.connect(func(e: InputEvent):
		if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:
			t = maxf(t, LAMA - 0.35))
	add_child(_c)


func _process(delta: float) -> void:
	t += minf(delta, 0.05)
	for x in [[1.42, "mag_logam_pasang", -9.0], [1.72, "selektor", -8.0], [2.02, "slide_maju", -8.0]]:
		if _bunyi < 3 and [1.42, 1.72, 2.02][_bunyi] == x[0] and t >= x[0]:
			_bunyi += 1
			if t < x[0] + 0.3:
				Suara.main(x[1], x[2], 1.0, 0.0)
	if t >= LAMA:
		queue_free()
		return
	_tutup = 1.0 - smoothstep(LAMA - 0.35, LAMA, t)
	_c.queue_redraw()


## Datang cepat lalu berhenti lembut: 0 sebelum a, 1 sesudah b.
static func _datang(x: float, a: float, b: float) -> float:
	var u := clampf((x - a) / (b - a), 0.0, 1.0)
	return 1.0 - pow(1.0 - u, 4.0)


func _gambar() -> void:
	var v := _c.size
	_c.draw_rect(Rect2(Vector2.ZERO, v), Color(0.035, 0.040, 0.038, _tutup))
	var tengah := v * 0.5
	# nama studio
	var a := smoothstep(0.08, 0.40, t) * (1.0 - smoothstep(1.02, 1.25, t)) * _tutup
	if a > 0.0:
		var f := Ui.huruf(760, 7)
		var s := "AMAURY STUDIO'S"
		var l := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
		_c.draw_string(f, Vector2(tengah.x - l * 0.5 + 3, tengah.y + 8), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, Color(Ui.TEKS, a))
		var f2 := Ui.huruf(600, 6)
		var s2: String = Kata.k("mempersembahkan")
		var l2 := f2.get_string_size(s2, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		_c.draw_string(f2, Vector2(tengah.x - l2 * 0.5 + 3, tengah.y + 52), s2, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(Ui.AKSEN, a))
	if t < 1.15:
		return
	# lambang merakit diri di tengah, lalu bergeser ke kiri saat tulisannya terbuka
	var tinggi := 118.0
	var lebar_logo := tinggi * _logo.get_width() / _logo.get_height()
	var jarak := 30.0
	var buka := _datang(t, 1.98, 2.50)
	var lebar := tinggi + (jarak + lebar_logo) * buka
	var zum := 1.0 + 0.020 * (t - 1.2)
	var x0 := tengah.x - lebar * 0.5
	var y0 := tengah.y - tinggi * 0.5
	_c.draw_set_transform(tengah * (1.0 - zum), 0.0, Vector2(zum, zum))
	var m := _datang(t, 1.16, 1.46)
	var jauh := 130.0 * (1.0 - m)
	var k := Color(1, 1, 1, clampf(m * 1.4, 0.0, 1.0) * _tutup)
	_c.draw_texture_rect(_l, Rect2(x0 - jauh, y0 + jauh, tinggi, tinggi), false, k)
	_c.draw_texture_rect(_siku, Rect2(x0 + jauh, y0 - jauh, tinggi, tinggi), false, k)
	var p := _datang(t, 1.58, 1.80)
	if p > 0.0:
		var b := lerpf(2.1, 1.0, p)
		var pusat := Vector2(x0, y0) + Vector2(0.555, 0.46) * tinggi
		_c.draw_texture_rect(_pangkat, Rect2(pusat - Vector2(0.555, 0.46) * tinggi * b, Vector2.ONE * tinggi * b), false, Color(1, 1, 1, p * _tutup))
		# kilap sesaat ketika terkunci
		var kilap := (1.0 - smoothstep(1.72, 2.05, t)) * smoothstep(1.66, 1.72, t)
		if kilap > 0.0:
			_c.draw_texture_rect(_pangkat, Rect2(pusat - Vector2(0.555, 0.46) * tinggi * (1.0 + 0.5 * (1.0 - kilap)), Vector2.ONE * tinggi * (1.0 + 0.5 * (1.0 - kilap))), false, Color(1, 1, 1, kilap * 0.45 * _tutup))
	if buka > 0.0:
		# tulisan terbuka dari balik lambang
		var w := _logo.get_width() * buka
		_c.draw_texture_rect_region(_logo, Rect2(x0 + tinggi + jarak * buka, y0, lebar_logo * buka, tinggi), Rect2(0, 0, w, _logo.get_height()), Color(1, 1, 1, _tutup))
	_c.draw_set_transform(Vector2.ZERO)
