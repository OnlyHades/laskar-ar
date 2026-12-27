class_name Panggung
extends Node3D
## Panggung senjata di menu: model asli berputar pelan di bawah lampu studio.

var kamera: Camera3D
var poros: Node3D
var isi: Node3D
var id := ""
var geser_x := 0.0               ## letak senjata di layar: -1 kiri .. 1 kanan
var dekat := 1.0
var latar: ShaderMaterial
var _putar := 0.0
var _tarik := 0.0
var _kec := 0.0
var _masuk := 1.0
var _simpan := {}


func _ready() -> void:
	kamera = Camera3D.new()
	kamera.keep_aspect = Camera3D.KEEP_HEIGHT
	kamera.fov = 26
	kamera.near = 0.05
	kamera.far = 20
	var l := Environment.new()
	l.background_mode = Environment.BG_COLOR
	l.background_color = Color(0.030, 0.036, 0.033)
	l.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	l.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	l.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	kamera.environment = l
	kamera.position = Vector3(0, 0.02, 2.0)
	add_child(kamera)
	var a := DirectionalLight3D.new()
	a.light_energy = 5.0
	a.light_color = Color(0.90, 0.96, 1.0)
	a.rotation_degrees = Vector3(-58, -34, 0)
	a.shadow_enabled = Mutu.bayangan
	a.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	a.directional_shadow_max_distance = 3.5
	add_child(a)
	var b := DirectionalLight3D.new()
	b.light_energy = 5.0
	b.light_color = Color(1.0, 0.66, 0.32)
	b.rotation_degrees = Vector3(-24, -146, 0)
	add_child(b)
	latar = ShaderMaterial.new()
	latar.shader = load("res://skrip/shader/latar_menu.gdshader")
	latar.set_shader_parameter("derau", load("res://aset/efek/derau.png"))
	var q := MeshInstance3D.new()
	q.mesh = Bahan.ukuran_mesh(1.0)
	q.material_override = latar
	q.extra_cull_margin = 100.0
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.position = Vector3(0, 0, -5)
	add_child(q)
	poros = Node3D.new()
	add_child(poros)


func tampilkan(baru: String) -> void:
	if baru == id:
		return
	id = baru
	if isi:
		isi.visible = false
	if not _simpan.has(id):
		var n := Bahan.model("senjata", id)
		poros.add_child(n)
		var kb := AABB()
		var awal := true
		for g: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if g.name == "Magasin" and Data.SENJATA.has(id) and Data.SENJATA[id].gaya in ["klip", "peluru"]:
				g.visible = false
				continue
			var t := g.transform
			var x: Node = g.get_parent()
			while x != n and x is Node3D:
				t = (x as Node3D).transform * t
				x = x.get_parent()
			var k := t * g.get_aabb()
			kb = k if awal else kb.merge(k)
			awal = false
		n.position = -kb.get_center()
		n.set_meta("panjang", kb.size.z)
		n.set_meta("tinggi", kb.size.y)
		_simpan[id] = n
	isi = _simpan[id]
	isi.visible = true
	_masuk = 0.0
	_putar = 0.0
	_kec = 0.0


func _process(delta: float) -> void:
	if isi == null:
		return
	RenderingServer.global_shader_parameter_set("skala_senjata", 1.0)
	_masuk = move_toward(_masuk, 1.0, delta * 2.2)
	_kec = lerpf(_kec, 0.0, 1.0 - exp(-delta * 2.0))
	_tarik += _kec * delta
	_putar += delta
	var h := ease(_masuk, 0.3)
	var p: float = maxf(isi.get_meta("panjang"), isi.get_meta("tinggi") * 1.6)
	var s := 0.80 / p * dekat * lerpf(0.88, 1.0, h)
	poros.scale = Vector3.ONE * s
	poros.rotation = Vector3(0.10 + sin(_putar * 0.5) * 0.02, PI * 0.5 + 0.42 + sin(_putar * 0.42) * 0.22 + _tarik + (1.0 - h) * 0.7, 0)
	var v := get_viewport().get_visible_rect().size
	latar.set_shader_parameter("pusat", 0.5 + geser_x * 0.5)
	poros.position = Vector3(geser_x * tan(deg_to_rad(13.0)) * 2.0 * v.x / v.y, sin(_putar * 0.8) * 0.006, 0)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenDrag:
		_kec = clampf(e.relative.x * 0.12, -9, 9)
		_tarik += e.relative.x * 0.006
