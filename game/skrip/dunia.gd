class_name Dunia
extends Node3D
## Medan perang: gambar kamera nyata di belakang, senjata di tangan, dan efek di antaranya.

const TEPI := 1.09                 ## sedikit gambar disisakan di pinggir untuk goncangan dan putaran HP

var kamera: Camera3D
var senjata: SenjataTangan
var efek: Efek
var matahari: DirectionalLight3D
var latar: MeshInstance3D
var bahan_latar: ShaderMaterial
var bahan_teropong: ShaderMaterial
var bahan_layar: ShaderMaterial
var kotak_layar: ColorRect
var lapis: CanvasLayer
var kotak_teropong: ColorRect
var panorama: Texture2D
var zoom_lihat := 1.0
var tan_h := 0.6
var luka := 0.0                    ## 0..1, tepi merah
var darah_isi := 1.0
var _trauma := 0.0
var _silau := 0.0
var _silau_kuat := 0.0
var _asap := 0.0
var _waktu := 0.0
var _gelap := 0.0
var gelap_mau := 0.0
var _geser_mata := Vector2.ZERO
var geser := Vector3.ZERO          ## kepala pemain bergeser saat miring


func _ready() -> void:
	kamera = Camera3D.new()
	kamera.keep_aspect = Camera3D.KEEP_WIDTH
	kamera.near = 0.03
	kamera.far = 220.0
	var lk := Environment.new()
	lk.background_mode = Environment.BG_COLOR
	lk.background_color = Color.BLACK
	lk.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	lk.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	lk.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	kamera.environment = lk
	add_child(kamera)
	latar = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	latar.mesh = q
	bahan_latar = ShaderMaterial.new()
	bahan_latar.shader = load("res://skrip/shader/kamera.gdshader")
	bahan_latar.render_priority = -100
	latar.material_override = bahan_latar
	latar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	latar.extra_cull_margin = 16384.0
	latar.position = Vector3(0, 0, -1)
	kamera.add_child(latar)
	matahari = DirectionalLight3D.new()
	matahari.light_color = Color(1.0, 0.965, 0.90)
	matahari.light_energy = 1.1
	matahari.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	matahari.directional_shadow_max_distance = 1.6
	matahari.shadow_bias = 0.02
	matahari.shadow_normal_bias = 0.6
	matahari.shadow_blur = 1.4
	add_child(matahari)
	efek = Efek.new()
	add_child(efek)
	efek.siapkan()
	efek.guncang.connect(func(k: float, _p: Vector3): guncang(k))
	senjata = SenjataTangan.new()
	kamera.add_child(senjata)
	senjata.selongsong.connect(func(t, j): efek.selongsong(t, j, Simpan.kidal))
	Suara.wadah_3d = self
	lapis = CanvasLayer.new()
	lapis.layer = 1
	add_child(lapis)
	kotak_teropong = ColorRect.new()
	kotak_teropong.set_anchors_preset(Control.PRESET_FULL_RECT)
	kotak_teropong.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bahan_teropong = ShaderMaterial.new()
	bahan_teropong.shader = load("res://skrip/shader/teropong.gdshader")
	kotak_teropong.material = bahan_teropong
	kotak_teropong.visible = false
	lapis.add_child(kotak_teropong)
	var l := ColorRect.new()
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bahan_layar = ShaderMaterial.new()
	bahan_layar.shader = load("res://skrip/shader/layar.gdshader")
	bahan_layar.set_shader_parameter("derau", load("res://aset/efek/derau.png"))
	l.material = bahan_layar
	l.visible = false
	kotak_layar = l
	lapis.add_child(l)
	Mutu.berubah.connect(_mutu)
	_mutu()


func _mutu() -> void:
	matahari.shadow_enabled = Mutu.bayangan


func _exit_tree() -> void:
	if Suara.wadah_3d == self:
		Suara.wadah_3d = null


func guncang(k: float) -> void:
	_trauma = minf(1.8, maxf(_trauma, k))


## Granat kilat: kuat 0..1.
func silaukan(kuat: float) -> void:
	kuat = clampf(kuat, 0.0, 1.0)
	if kuat < 0.05:
		return
	_silau = maxf(_silau, lerpf(0.5, 4.2, kuat))
	_silau_kuat = maxf(_silau_kuat, clampf(kuat * 1.6, 0.0, 1.0))
	Suara.tulikan(kuat)
	Alat.getar(120, 0.8)


func buta() -> bool:
	return _silau > 1.0 and _silau_kuat > 0.6


func arah_bidik() -> Vector3:
	return -kamera.global_basis.z


## Arah tembakan dengan penyimpangan (sudut dalam radian di sumbu layar).
func arah_tembak(s: Vector2) -> Vector3:
	return (kamera.global_basis * Vector3(tan(s.x), tan(s.y), -1.0)).normalized()


## Titik di layar untuk arah atau tempat di dunia; x = -1e6 kalau di belakang.
func ke_layar(p: Vector3) -> Vector2:
	if kamera.is_position_behind(p):
		return Vector2(-1e6, 0)
	return kamera.unproject_position(p)


## Ujung laras di dunia, sudah disesuaikan dengan pembesaran lensa.
func moncong() -> Vector3:
	var l := kamera.global_transform.affine_inverse() * senjata.moncong_dunia()
	var s := _skala_senjata()
	if kotak_teropong.visible:
		return kamera.global_transform * Vector3(0.0, -0.10, -0.8)
	return kamera.global_transform * Vector3(l.x * s, l.y * s, l.z)


func _skala_senjata() -> float:
	return tan_h / lerpf(tan(deg_to_rad(31.0)), tan(deg_to_rad(19.0)), smoothstep(0.0, 1.0, senjata.t_bidik))


func _process(delta: float) -> void:
	_waktu += delta
	var uk := get_viewport().get_visible_rect().size
	var rasio := uk.x / uk.y
	# lensa
	var d := senjata.data
	var z := 1.0
	var teropong: bool = not d.is_empty() and d.teropong > 0.0
	if not d.is_empty():
		z = lerpf(1.0, d.teropong if teropong else d.zoom, smoothstep(0.45, 1.0, senjata.t_bidik))
	var mau: float = (d.teropong if teropong else d.zoom) if senjata.bidik and not d.is_empty() else 1.0
	if absf(mau - Alat.zoom_mau) > 0.01:
		Alat.atur_zoom(mau)
	zoom_lihat = z
	var lebih := maxf(1.0, zoom_lihat / maxf(Alat.zoom, 0.01))
	var rg := float(Alat.ukuran.x) / Alat.ukuran.y
	var skala := Vector2.ONE / (TEPI * lebih)
	if rasio >= rg:
		skala.y = skala.x * rg / rasio
	else:
		skala.x = skala.y * rasio / rg
	var tg := tan(deg_to_rad(Alat.fov_h) * 0.5) / maxf(Alat.zoom, 0.01)
	tan_h = tg * skala.x
	kamera.fov = rad_to_deg(2.0 * atan(tan_h))
	# goncangan
	_trauma = maxf(0.0, _trauma - delta * 1.9)
	var g := minf(_trauma, 1.4)
	g = g * g * 0.5 + g * 0.12
	var t := _waktu * 34.0
	var gc := Vector3(sin(t * 1.07) + sin(t * 2.3 + 1.0) * 0.5, sin(t * 0.93 + 2.0) + sin(t * 2.7) * 0.5, sin(t * 0.71 + 4.0)) * g * 0.014
	var tan_v := tan_h / rasio
	var maks := (TEPI - 1.0) * 0.8
	gc.y = clampf(gc.y, -maks * tan_h, maks * tan_h)
	gc.x = clampf(gc.x, -maks * tan_v, maks * tan_v)
	gc.z = clampf(gc.z, -0.02, 0.02)
	# kepala bergeser ke samping saat miring
	var mendatar := Vector3(Alat.arah_kini.x.x, 0, Alat.arah_kini.x.z).normalized()
	geser = geser.lerp(mendatar * -sin(clampf(Alat.miring(), -0.8, 0.8)) * 0.55, 1.0 - exp(-delta * 10.0))
	# pandangan ikut arah HP saat ini, bukan menunggu gambar kamera berikutnya
	Alat.batas_putar = Vector2(atan(tg) - atan(tan_h), atan(tg / rg) - atan(tan_v))
	Alat.tan_layar = Vector2(tan_h, tan_v)
	kamera.transform = Transform3D(Alat.arah_lihat * Basis.from_euler(gc), geser)
	# latar
	var b := bahan_latar
	var ar := kamera.basis
	if Alat.ada_kamera:
		ar = Alat.arah_gambar.inverse() * ar
	b.set_shader_parameter("rasio", rasio)
	b.set_shader_parameter("pojok", ar * Vector3(-tan_h, tan_v, -1.0))
	b.set_shader_parameter("kanan", ar.x * (tan_h * 2.0))
	b.set_shader_parameter("bawah", ar.y * (tan_v * -2.0))
	b.set_shader_parameter("per_tan", Vector2(0.5 / tg, 0.5 * rg / tg))
	if Alat.ada_kamera:
		b.set_shader_parameter("pakai_kamera", true)
		b.set_shader_parameter("tex_y", Alat.tex_y)
		b.set_shader_parameter("tex_uv", Alat.tex_uv)
		b.set_shader_parameter("balik", Alat.balik)
	else:
		b.set_shader_parameter("pakai_kamera", false)
		b.set_shader_parameter("panorama", panorama)
	# di HP layar tetap gelap sampai gambar kamera pertama datang
	if Alat.di_hp() and not Alat.ada_kamera:
		_gelap = 1.0
	_gelap = lerpf(_gelap, gelap_mau, 1.0 - exp(-delta * 5.0))
	b.set_shader_parameter("gelap", _gelap)
	var td := senjata.t_bidik
	RenderingServer.global_shader_parameter_set("skala_senjata", _skala_senjata())
	# cahaya
	matahari.transform = Transform3D(Basis.looking_at(Vector3(0.45, -1.0, -0.55).normalized()), Vector3.ZERO)
	matahari.light_energy = lerpf(0.25, 1.35, Alat.terang)
	# teropong
	var lihat := teropong and td > 0.86
	if lihat != kotak_teropong.visible:
		kotak_teropong.visible = lihat
		senjata.visible = not lihat
		_geser_mata = Vector2(0.0, 0.5)
	if lihat:
		_geser_mata = _geser_mata.lerp(Vector2(clampf(Alat.putaran.y * 0.10, -0.3, 0.3) + senjata._r_put.y * 0.02, clampf(Alat.putaran.x * 0.10, -0.3, 0.3) + senjata._r_put.x * 0.05), 1.0 - exp(-delta * 9.0))
		bahan_teropong.set_shader_parameter("rasio", rasio)
		bahan_teropong.set_shader_parameter("geser", _geser_mata)
		bahan_teropong.set_shader_parameter("garis", {"awm": 0, "svd": 1, "m110": 2}.get(senjata.id, 0))
		bahan_teropong.set_shader_parameter("buka", smoothstep(0.86, 1.0, td))
		bahan_teropong.set_shader_parameter("terang", Alat.terang)
	# layar
	_silau = maxf(0.0, _silau - delta)
	if _silau <= 0.0:
		_silau_kuat = 0.0
	var putih := smoothstep(0.0, 1.5, _silau) * _silau_kuat
	b.set_shader_parameter("kabur", smoothstep(0.0, 2.0, _silau) * _silau_kuat * 0.09)
	luka = maxf(0.0, luka - delta * 0.55)
	_asap = lerpf(_asap, efek.tebal_asap(kamera.position, kamera.position + Vector3(0, 0, 0)), 1.0 - exp(-delta * 3.0))
	var sekarat := clampf((0.32 - darah_isi) / 0.32, 0.0, 1.0)
	# lapisan sepenuh layar mahal di HP: hanya digambar kalau ada isinya
	kotak_layar.visible = maxf(maxf(luka, sekarat), maxf(putih, _asap)) > 0.004
	if not kotak_layar.visible:
		return
	var ly := bahan_layar
	ly.set_shader_parameter("rasio", rasio)
	ly.set_shader_parameter("luka", luka)
	ly.set_shader_parameter("sekarat", sekarat)
	if Simpan.kilat_pelan:
		ly.set_shader_parameter("putih", 0.0)
		ly.set_shader_parameter("tutup", putih * 0.94)
	else:
		ly.set_shader_parameter("putih", putih)
		ly.set_shader_parameter("tutup", 0.0)
	ly.set_shader_parameter("asap", _asap)
	var ta := lerpf(0.35, 0.85, Alat.terang)
	ly.set_shader_parameter("warna_asap", Vector3(ta, ta, ta * 1.01))
