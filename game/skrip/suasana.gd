class_name Suasana
extends Node
## Mengumpulkan gambar sekeliling pemain menjadi peta cahaya kecil.
## Logam senjata memantulkan tempat nyata di mana pemain berdiri.

var _v: Array[SubViewport] = []
var _m: Array[ShaderMaterial] = []
var _hitung := 0
var _awal := 3
var _kamera := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var ukuran := [Vector2i(256, 128), Vector2i(64, 32), Vector2i(32, 16)]
	for i in 3:
		var v := SubViewport.new()
		v.size = ukuran[i]
		v.disable_3d = true
		v.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER if i == 0 else SubViewport.CLEAR_MODE_ALWAYS
		v.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(v)
		var r := ColorRect.new()
		r.size = ukuran[i]
		var m := ShaderMaterial.new()
		m.shader = load("res://skrip/shader/%s.gdshader" % ("lingkungan" if i == 0 else "kabur"))
		r.material = m
		v.add_child(r)
		_v.append(v)
		_m.append(m)
	_m[1].set_shader_parameter("sumber", _v[0].get_texture())
	_m[1].set_shader_parameter("lebar", 0.035)
	_m[2].set_shader_parameter("sumber", _v[1].get_texture())
	_m[2].set_shader_parameter("lebar", 0.20)
	RenderingServer.global_shader_parameter_set("ling_tajam", _v[0].get_texture())
	RenderingServer.global_shader_parameter_set("ling_sedang", _v[1].get_texture())
	RenderingServer.global_shader_parameter_set("ling_kabur", _v[2].get_texture())


## Memakai panorama tetap (studio di menu, atau tempat tiruan di komputer).
func dari_panorama(t: Texture2D, kuat := 1.0) -> void:
	_kamera = false
	_m[0].set_shader_parameter("pakai_kamera", false)
	_m[0].set_shader_parameter("panorama", t)
	RenderingServer.global_shader_parameter_set("ling_kuat", kuat)
	_awal = 4


func dari_kamera() -> void:
	_kamera = true
	_m[0].set_shader_parameter("pakai_kamera", true)
	_awal = 4


func _process(_d: float) -> void:
	_hitung += 1
	var giliran := _hitung % 12          # satu lukisan kecil per giliran, supaya bebannya terbagi rata
	if _awal <= 0 and (not _kamera or giliran % 4 != 0):
		return
	if _kamera and Alat.tex_y and (_awal > 0 or giliran == 0):
		var m := _m[0]
		m.set_shader_parameter("tex_y", Alat.tex_y)
		m.set_shader_parameter("tex_uv", Alat.tex_uv)
		m.set_shader_parameter("balik", Alat.balik)
		m.set_shader_parameter("arah", Alat.arah_gambar)
		var t := tan(deg_to_rad(Alat.fov_h) * 0.5) / maxf(Alat.zoom, 0.01)
		m.set_shader_parameter("tan_gambar", Vector2(t, t * Alat.ukuran.y / Alat.ukuran.x))
		m.set_shader_parameter("awal", _awal > 0)
		m.set_shader_parameter("laju", 0.45)
		RenderingServer.global_shader_parameter_set("ling_kuat", lerpf(0.75, 1.15, Alat.terang))
	if _awal > 0:
		if not _kamera or Alat.tex_y:
			_awal -= 1
		for v in _v:
			v.render_target_update_mode = SubViewport.UPDATE_ONCE
	else:
		_v[giliran / 4].render_target_update_mode = SubViewport.UPDATE_ONCE
