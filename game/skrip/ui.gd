class_name Ui
## Gaya tampilan bersama: arang gelap, putih tulang, dan satu aksen kuning tua.

const GELAP := Color(0.043, 0.050, 0.047)
const PANEL := Color(0.060, 0.070, 0.066, 0.90)
const PANEL2 := Color(0.105, 0.118, 0.110, 0.92)
const GARIS := Color(0.91, 0.90, 0.86, 0.13)
const TEKS := Color(0.925, 0.910, 0.870)
const REDUP := Color(0.655, 0.665, 0.620)
const AKSEN := Color(0.925, 0.640, 0.215)
const MERAH := Color(0.880, 0.285, 0.225)
const BIRU := Color(0.330, 0.600, 0.900)
const HIJAU := Color(0.520, 0.700, 0.360)

static var _huruf := {}


static func huruf(tebal := 500, rapat := 0) -> Font:
	var k := tebal * 100 + rapat
	if not _huruf.has(k):
		var f := FontVariation.new()
		f.base_font = load("res://aset/huruf/Inter.woff2")
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): tebal}
		f.spacing_glyph = rapat
		_huruf[k] = f
	return _huruf[k]


static func tim(t: int) -> Color:
	return MERAH if t == 0 else BIRU


static func kotak(warna: Color, sudut := 4, garis := Color.TRANSPARENT, tebal := 1, isi := Vector4(16, 10, 16, 10)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = warna
	s.set_corner_radius_all(sudut)
	s.corner_detail = 5
	if garis.a > 0.0:
		s.border_color = garis
		s.set_border_width_all(tebal)
	s.content_margin_left = isi.x
	s.content_margin_top = isi.y
	s.content_margin_right = isi.z
	s.content_margin_bottom = isi.w
	return s


## Kotak dengan dua sudut dipotong 45 derajat, sama seperti huruf pada logo.
static func potong(warna: Color, sudut := 14, garis := Color.TRANSPARENT, tebal := 1, isi := Vector4(16, 10, 16, 10)) -> StyleBoxFlat:
	var s := kotak(warna, 0, garis, tebal, isi)
	s.corner_radius_top_left = sudut
	s.corner_radius_bottom_right = sudut
	s.corner_detail = 1
	return s


## Lambang dan tulisan LASKAR AR. tinggi = tinggi hurufnya.
static func logo(tinggi := 74.0, lambang := true) -> HBoxContainer:
	var h := baris(int(tinggi * 0.26))
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if lambang:
		h.add_child(gambar("res://aset/gambar/lambang.png", Vector2.ONE * tinggi * 1.04))
	h.add_child(gambar("res://aset/gambar/logo.png", Vector2(tinggi * 1.04 * 1347.0 / 198.0, tinggi * 1.04)))
	return h


static func teks(s: String, ukuran := 24, warna := TEKS, tebal := 500, tengah := false) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_override("font", huruf(tebal))
	l.add_theme_font_size_override("font_size", ukuran)
	l.add_theme_color_override("font_color", warna)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tengah:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Teks panjang yang turun baris sendiri.
static func isi(s: String, ukuran := 24, warna := TEKS, tebal := 450) -> Label:
	var l := teks(s, ukuran, warna, tebal)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_constant_override("line_spacing", 4)
	return l


static func tombol(s: String, utama := false, ukuran := 26, tinggi := 72) -> Button:
	var b := Button.new()
	b.text = s
	b.custom_minimum_size = Vector2(0, tinggi)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", huruf(750 if utama else 620))
	b.add_theme_font_size_override("font_size", ukuran)
	warnai(b, utama)
	b.pressed.connect(func(): Suara.main("kembali" if b.has_meta("mundur") else "tombol", -6.0))
	return b


static func warnai(b: Button, utama: bool) -> void:
	var isi_ := Vector4(26, 8, 26, 8)
	if utama:
		b.add_theme_stylebox_override("normal", potong(AKSEN, 14, Color.TRANSPARENT, 0, isi_))
		b.add_theme_stylebox_override("hover", potong(AKSEN, 14, Color.TRANSPARENT, 0, isi_))
		b.add_theme_stylebox_override("pressed", potong(AKSEN.darkened(0.25), 14, Color.TRANSPARENT, 0, isi_))
		b.add_theme_stylebox_override("disabled", potong(Color(0.2, 0.21, 0.2, 0.9), 14, Color.TRANSPARENT, 0, isi_))
		for n in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(n, Color(0.07, 0.06, 0.04))
	else:
		b.add_theme_stylebox_override("normal", potong(PANEL2, 14, GARIS, 1, isi_))
		b.add_theme_stylebox_override("hover", potong(PANEL2, 14, GARIS, 1, isi_))
		b.add_theme_stylebox_override("pressed", potong(Color(0.2, 0.21, 0.19, 0.95), 14, AKSEN, 1, isi_))
		b.add_theme_stylebox_override("disabled", potong(Color(0.08, 0.09, 0.085, 0.7), 14, GARIS, 1, isi_))
		for n in ["font_color", "font_hover_color"]:
			b.add_theme_color_override(n, TEKS)
		b.add_theme_color_override("font_pressed_color", AKSEN)
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.51, 0.48))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


static func panel(warna := PANEL, isi_ := Vector4(28, 24, 28, 24)) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", potong(warna, 18, GARIS, 1, isi_))
	return p


static func kolom(jarak := 12) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", jarak)
	return v


static func baris(jarak := 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", jarak)
	return h


static func celah(lebar := 0.0, tinggi := 0.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(lebar, tinggi)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if lebar == 0.0 and tinggi == 0.0:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


static func gambar(alamat: String, ukuran: Vector2, warna := Color.WHITE) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(alamat)
	t.custom_minimum_size = ukuran
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.modulate = warna
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Jarak aman dari lubang kamera dan sudut layar, dalam satuan tampilan.
static func aman(n: Node) -> Vector4:
	var v := n.get_viewport().get_visible_rect().size
	var w := Vector2(DisplayServer.window_get_size())
	var a := DisplayServer.get_display_safe_area()
	if not OS.has_feature("mobile") or a.size.x <= 0 or w.x <= 0:
		return Vector4(36, 26, 36, 26)
	var s := v.x / w.x
	return Vector4(maxf(36, a.position.x * s + 10), maxf(26, a.position.y * s), maxf(36, (w.x - a.end.x) * s + 10), maxf(26, (w.y - a.end.y) * s))


## Wadah selebar layar dengan jarak aman.
static func layar(n: Node) -> MarginContainer:
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var a := aman(n)
	m.add_theme_constant_override("margin_left", int(a.x))
	m.add_theme_constant_override("margin_top", int(a.y))
	m.add_theme_constant_override("margin_right", int(a.z))
	m.add_theme_constant_override("margin_bottom", int(a.w))
	return m


## Deretan pilihan; yang terpilih berwarna aksen.
static func pilihan(isi_: Array, terpilih: int, ganti: Callable, ukuran := 22, tinggi := 60) -> HBoxContainer:
	var h := baris(8)
	for i in isi_.size():
		var b := tombol(isi_[i], i == terpilih, ukuran, tinggi)
		b.pressed.connect(func():
			for j in h.get_child_count():
				warnai(h.get_child(j), j == i)
			ganti.call(i))
		h.add_child(b)
	return h


static func geser(nilai: float, ganti: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = nilai
	s.custom_minimum_size = Vector2(380, 60)
	s.focus_mode = Control.FOCUS_NONE
	var r := kotak(Color(1, 1, 1, 0.14), 4, Color.TRANSPARENT, 0, Vector4(0, 5, 0, 5))
	s.add_theme_stylebox_override("slider", r)
	s.add_theme_stylebox_override("grabber_area", kotak(AKSEN, 4, Color.TRANSPARENT, 0, Vector4(0, 5, 0, 5)))
	s.add_theme_stylebox_override("grabber_area_highlight", kotak(AKSEN, 4, Color.TRANSPARENT, 0, Vector4(0, 5, 0, 5)))
	var g := _bulat(40)
	for n in ["grabber", "grabber_highlight", "grabber_disabled"]:
		s.add_theme_icon_override(n, g)
	s.value_changed.connect(func(v): ganti.call(v))
	return s


static func _bulat(d: int) -> ImageTexture:
	if not _huruf.has("bulat"):
		var im := Image.create_empty(d, d, false, Image.FORMAT_RGBA8)
		for y in d:
			for x in d:
				var j := Vector2(x + 0.5 - d * 0.5, y + 0.5 - d * 0.5).length()
				im.set_pixel(x, y, Color(TEKS, clampf(d * 0.5 - 1.0 - j, 0.0, 1.0)))
		_huruf["bulat"] = ImageTexture.create_from_image(im)
	return _huruf["bulat"]
