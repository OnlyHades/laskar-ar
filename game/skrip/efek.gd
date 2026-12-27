class_name Efek
extends Node3D
## Semua efek di medan perang: jejak peluru, percikan, ledakan, asap, dan selongsong.
## Partikel dibuat sekali lalu dipakai bergantian supaya tidak tersendat saat ramai.

signal guncang(kuat: float, pos: Vector3)

const LANTAI := -1.45           ## tinggi lantai dari mata pemain (meter)
const TARIK := Vector3(0, -9.8, 0)

var _kolam := {}                ## nama -> [GPUParticles3D]
var _jejak: Array = []          ## {n, dari, ke, t, lama, kuat}
var _kosong: Array = []
var _selongsong: Array = []     ## {n, kec, put, umur, pantul}
var _model_s := {}
var _lampu: Array[OmniLight3D] = []
var _asap: Array = []           ## {pos, jari, mulai, lama}: dipakai untuk menutup pandangan
var _waktu := 0.0


static func warna(titik: Array) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(titik.map(func(x): return x[0]))
	g.colors = PackedColorArray(titik.map(func(x): return x[1]))
	var t := GradientTexture1D.new()
	t.gradient = g
	t.width = 64
	return t


static func lengkung(titik: Array) -> CurveTexture:
	var c := Curve.new()
	c.max_value = 4.0
	for x in titik:
		c.add_point(Vector2(x[0], x[1]))
	var t := CurveTexture.new()
	t.curve = c
	t.width = 64
	return t


func _partikel(nama: String) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	p.process_material = m
	p.one_shot = true
	p.explosiveness = 1.0
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-12, -6, -12), Vector3(24, 18, 24))
	p.fixed_fps = 0
	p.interpolate = false
	var mutu: float = [0.5, 0.8, 1.0][Mutu.kelas]
	m.gravity = Vector3.ZERO
	m.particle_flag_align_y = false
	m.angle_min = -180
	m.angle_max = 180
	m.anim_offset_min = 0.0
	m.anim_offset_max = 1.0
	var sisi := 1.0
	match nama:
		"ledakan":
			p.amount = 1
			p.lifetime = 2.3
			sisi = 6.4
			m.angle_min = 0
			m.angle_max = 0
			p.material_override = Bahan.efek("ledakan", Vector2i(8, 8), 1.9)
		"ledakan_kecil":
			p.amount = 1
			p.lifetime = 1.5
			sisi = 2.6
			m.angle_min = -30
			m.angle_max = 30
			p.material_override = Bahan.efek("ledakan", Vector2i(8, 8), 1.9)
		"kilas":
			p.amount = 1
			p.lifetime = 0.14
			sisi = 7.0
			m.color_ramp = warna([[0.0, Color(1.0, 0.86, 0.62, 1.0)], [1.0, Color(1.0, 0.5, 0.2, 0.0)]])
			p.material_override = Bahan.efek("cahaya", Vector2i.ONE, 1.6, 1.0)
		"percik_ledak":
			p.amount = int(90 * mutu)
			p.lifetime = 1.2
			sisi = 0.05
			m.direction = Vector3.UP
			m.spread = 85
			m.initial_velocity_min = 4
			m.initial_velocity_max = 19
			m.gravity = Vector3(0, -9, 0)
			m.damping_min = 2
			m.damping_max = 6
			m.particle_flag_align_y = true
			m.scale_min = 0.5
			m.scale_max = 1.5
			m.color_ramp = warna([[0.0, Color(1.0, 0.85, 0.55, 1)], [0.4, Color(1.0, 0.45, 0.12, 1)], [1.0, Color(0.6, 0.08, 0.01, 0)]])
			p.randomness = 0.6
			p.material_override = Bahan.percik(9.0)
		"serpih_ledak":
			p.amount = int(46 * mutu)
			p.lifetime = 1.7
			sisi = 0.10
			m.direction = Vector3.UP
			m.spread = 62
			m.initial_velocity_min = 3
			m.initial_velocity_max = 13
			m.gravity = Vector3(0, -11, 0)
			m.angular_velocity_min = -700
			m.angular_velocity_max = 700
			m.scale_min = 0.3
			m.scale_max = 1.6
			m.color = Color(0.16, 0.14, 0.12)
			m.color_ramp = warna([[0.0, Color(1, 1, 1, 1)], [0.8, Color(1, 1, 1, 1)], [1.0, Color(1, 1, 1, 0)]])
			p.material_override = Bahan.efek("serpihan", Vector2i(2, 2), 1.2, 0.0, true, 2)
		"debu_lantai":
			p.amount = int(26 * mutu)
			p.lifetime = 2.6
			sisi = 1.7
			m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
			m.emission_ring_axis = Vector3.UP
			m.emission_ring_height = 0.1
			m.emission_ring_radius = 0.8
			m.emission_ring_inner_radius = 0.2
			m.direction = Vector3.UP
			m.spread = 40
			m.initial_velocity_min = 0.3
			m.initial_velocity_max = 0.9
			m.radial_velocity_min = 2.0
			m.radial_velocity_max = 5.5
			m.damping_min = 3
			m.damping_max = 5
			m.scale_curve = lengkung([[0.0, 0.35], [0.3, 1.0], [1.0, 1.7]])
			m.color = Color(0.62, 0.55, 0.46)
			m.color_ramp = warna([[0.0, Color(1, 1, 1, 0)], [0.08, Color(1, 1, 1, 0.62)], [0.5, Color(1, 1, 1, 0.30)], [1.0, Color(1, 1, 1, 0)]])
			p.material_override = Bahan.efek("asap", Vector2i(4, 4), 1.0, 0.0, true, 1, 0.35)
		"asap_sisa":
			p.amount = int(12 * mutu)
			p.lifetime = 5.0
			p.explosiveness = 0.75
			sisi = 2.4
			m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			m.emission_sphere_radius = 0.7
			m.direction = Vector3.UP
			m.spread = 35
			m.initial_velocity_min = 0.4
			m.initial_velocity_max = 1.3
			m.damping_min = 0.2
			m.damping_max = 0.5
			m.scale_curve = lengkung([[0.0, 0.5], [0.35, 1.1], [1.0, 2.0]])
			m.color = Color(0.42, 0.405, 0.39)
			m.color_ramp = warna([[0.0, Color(1, 1, 1, 0)], [0.15, Color(1, 1, 1, 0.40)], [0.5, Color(1, 1, 1, 0.26)], [1.0, Color(1, 1, 1, 0)]])
			p.material_override = Bahan.efek("asap", Vector2i(4, 4), 1.0, 0.0, true, 1, 0.35)
		"percik":
			p.amount = int(16 * mutu)
			p.lifetime = 0.42
			sisi = 0.016
			m.direction = Vector3(0, 0, 1)
			m.spread = 52
			m.initial_velocity_min = 2
			m.initial_velocity_max = 9
			m.gravity = Vector3(0, -9, 0)
			m.particle_flag_align_y = true
			m.scale_min = 0.6
			m.scale_max = 1.4
			m.color_ramp = warna([[0.0, Color(1.0, 0.92, 0.7, 1)], [0.5, Color(1.0, 0.55, 0.18, 1)], [1.0, Color(0.7, 0.12, 0.02, 0)]])
			p.randomness = 0.7
			p.material_override = Bahan.percik(11.0)
		"debu_peluru":
			p.amount = 5
			p.lifetime = 0.8
			sisi = 0.34
			m.direction = Vector3(0, 0, 1)
			m.spread = 28
			m.initial_velocity_min = 0.3
			m.initial_velocity_max = 1.6
			m.damping_min = 1
			m.damping_max = 2
			m.scale_curve = lengkung([[0.0, 0.3], [0.3, 0.9], [1.0, 1.5]])
			m.color = Color(0.66, 0.62, 0.56)
			m.color_ramp = warna([[0.0, Color(1, 1, 1, 0.75)], [0.4, Color(1, 1, 1, 0.35)], [1.0, Color(1, 1, 1, 0)]])
			p.material_override = Bahan.efek("debu", Vector2i(2, 2), 1.0, 0.0, true, 2)
		"serpih":
			p.amount = 7
			p.lifetime = 0.7
			sisi = 0.028
			m.direction = Vector3(0, 0, 1)
			m.spread = 45
			m.initial_velocity_min = 1
			m.initial_velocity_max = 5
			m.gravity = Vector3(0, -9.8, 0)
			m.angular_velocity_min = -600
			m.angular_velocity_max = 600
			m.scale_min = 0.4
			m.scale_max = 1.5
			m.color = Color(0.42, 0.40, 0.37)
			p.material_override = Bahan.efek("serpihan", Vector2i(2, 2), 1.0, 0.0, true, 2)
		"kena_rompi":
			# peluru mengenai orang: hanya debu kain, tanpa darah
			p.amount = 6
			p.lifetime = 0.55
			sisi = 0.30
			m.direction = Vector3(0, 0.3, 1)
			m.spread = 60
			m.initial_velocity_min = 0.3
			m.initial_velocity_max = 1.4
			m.damping_min = 1
			m.damping_max = 2
			m.scale_curve = lengkung([[0.0, 0.3], [0.4, 1.0], [1.0, 1.4]])
			m.color = Color(0.86, 0.82, 0.74)
			m.color_ramp = warna([[0.0, Color(1, 1, 1, 0.8)], [1.0, Color(1, 1, 1, 0)]])
			p.material_override = Bahan.efek("debu", Vector2i(2, 2), 1.1, 0.0, true, 2)
		"kilat_putih":
			p.amount = 1
			p.lifetime = 0.28
			sisi = 16.0
			m.color_ramp = warna([[0.0, Color(1, 1, 1, 1)], [0.35, Color(0.9, 0.95, 1, 0.9)], [1.0, Color(0.6, 0.7, 1, 0)]])
			p.material_override = Bahan.efek("cahaya", Vector2i.ONE, 2.5, 1.0)
		"percik_putih":
			p.amount = int(60 * mutu)
			p.lifetime = 0.9
			sisi = 0.035
			m.direction = Vector3.UP
			m.spread = 120
			m.initial_velocity_min = 3
			m.initial_velocity_max = 13
			m.gravity = Vector3(0, -7, 0)
			m.particle_flag_align_y = true
			m.color_ramp = warna([[0.0, Color(1, 1, 1, 1)], [0.6, Color(0.9, 0.9, 1, 1)], [1.0, Color(0.6, 0.6, 1, 0)]])
			p.randomness = 0.6
			p.material_override = Bahan.percik(9.0)
		"asap_granat":
			p.one_shot = false
			p.explosiveness = 0.0
			p.amount = [16, 26, 58][Mutu.kelas]
			m.angular_velocity_min = -9
			m.angular_velocity_max = 9
			p.lifetime = 6.5
			sisi = 3.1
			m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
			m.emission_sphere_radius = 0.35
			m.direction = Vector3.UP
			m.spread = 80
			m.initial_velocity_min = 0.7
			m.initial_velocity_max = 2.2
			m.damping_min = 0.35
			m.damping_max = 0.8
			m.gravity = Vector3(0.10, 0.02, 0.05)
			m.turbulence_enabled = Mutu.kelas > 0
			m.turbulence_noise_strength = 0.5
			m.turbulence_noise_scale = 3.0
			m.turbulence_influence_min = 0.02
			m.turbulence_influence_max = 0.06
			m.scale_min = 0.8
			m.scale_max = 1.3
			m.scale_curve = lengkung([[0.0, 0.10], [0.18, 0.55], [0.5, 1.0], [1.0, 1.35]])
			m.color = Color(0.90, 0.90, 0.89)
			m.color_ramp = warna([[0.0, Color(1, 1, 1, 0)], [0.05, Color(1, 1, 1, 0.9)], [0.6, Color(1, 1, 1, 0.75)], [1.0, Color(1, 1, 1, 0)]])
			p.visibility_aabb = AABB(Vector3(-9, -4, -9), Vector3(18, 13, 18))
			# asap tebal menutupi layar berlapis-lapis: di HP biasa cukup satu gambar per gumpalan, berputar pelan
			p.material_override = Bahan.efek("asap", Vector2i(4, 4), 1.05, 0.0, true, 1 if Mutu.kelas == 2 else 2, 0.30, 1.8)
			p.material_override.set_shader_parameter("padat", Mutu.kelas < 2)
		"asap_ekor":
			p.one_shot = false
			p.explosiveness = 0.0
			p.amount = int(34 * mutu)
			p.lifetime = 1.6
			p.local_coords = false
			sisi = 0.75
			m.direction = Vector3.UP
			m.spread = 40
			m.initial_velocity_min = 0.1
			m.initial_velocity_max = 0.6
			m.scale_curve = lengkung([[0.0, 0.3], [0.4, 1.0], [1.0, 1.8]])
			m.color = Color(0.13, 0.125, 0.12)
			m.color_ramp = warna([[0.0, Color(1, 1, 1, 0)], [0.1, Color(1, 1, 1, 0.85)], [0.5, Color(1, 1, 1, 0.45)], [1.0, Color(1, 1, 1, 0)]])
			p.visibility_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
			p.material_override = Bahan.efek("asap", Vector2i(4, 4), 1.0, 0.0, true, 1, 0.5)
	p.draw_pass_1 = Bahan.segi_delapan(sisi) if nama.begins_with("asap") or nama == "debu_lantai" else Bahan.ukuran_mesh(sisi)
	return p


func siapkan() -> void:
	# Semua jenis efek dibuat dan digambar sekali di awal, supaya tembakan pertama tidak tersendat.
	for x in [["ledakan", 3], ["ledakan_kecil", 3], ["kilas", 3], ["percik_ledak", 3], ["serpih_ledak", 3], ["debu_lantai", 3], ["asap_sisa", 3], ["percik", 8], ["debu_peluru", 8], ["serpih", 6], ["kena_rompi", 4], ["kilat_putih", 2], ["percik_putih", 2]]:
		_kolam[x[0]] = []
		for i in x[1]:
			var p := _partikel(x[0])
			add_child(p)
			_kolam[x[0]].append(p)
	for i in 3:
		var l := OmniLight3D.new()
		l.visible = false
		l.omni_range = 9.0
		add_child(l)
		_lampu.append(l)
	var s: Node3D = Bahan.model("senjata", "selongsong")
	for n: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		_model_s[String(n.name)] = n.mesh
	s.free()


func panaskan() -> void:
	# digambar jauh sekali selama beberapa bingkai, lalu disembunyikan
	var p: Array = []
	for n in _kolam:
		p.append(pancar(n, Vector3(0, -2.0, -70), Vector3.UP))
	for i in 6:
		await get_tree().process_frame
	for x: GPUParticles3D in p:
		x.visible = false
		x.emitting = false


func pancar(nama: String, pos: Vector3, arah := Vector3.UP) -> GPUParticles3D:
	var k: Array = _kolam[nama]
	var p: GPUParticles3D = k.pop_front()
	k.append(p)
	var b := Basis.IDENTITY
	if nama in ["percik", "debu_peluru", "serpih", "kena_rompi"]:
		var a := arah.normalized()
		b = Basis.looking_at(-a, Vector3.UP if absf(a.y) < 0.95 else Vector3.RIGHT)
	p.global_transform = Transform3D(b, pos)
	p.visible = true
	p.restart()
	p.emitting = true
	return p


func _cahaya(pos: Vector3, w: Color, kuat: float, jangkau: float, lama: float) -> void:
	var l: OmniLight3D = _lampu.pop_front()
	_lampu.append(l)
	l.visible = true
	l.global_position = pos
	l.light_color = w
	l.omni_range = jangkau
	l.light_energy = kuat * (0.5 if Simpan.kilat_pelan else 1.0)
	var t := create_tween()
	t.tween_property(l, "light_energy", 0.0, lama)
	t.tween_callback(func(): l.visible = false)


# ------------------------------------------------------------------ peluru

func jejak(dari: Vector3, ke: Vector3, kuat := 3.0, lebar := 0.022, laju := 230.0, warna_ := Color(1.0, 0.72, 0.36)) -> void:
	var n: MeshInstance3D
	if _kosong.is_empty():
		n = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		q.orientation = PlaneMesh.FACE_Y
		n.mesh = q
		var m := ShaderMaterial.new()
		m.shader = load("res://skrip/shader/jejak.gdshader")
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.extra_cull_margin = 5.0
		add_child(n)
	else:
		n = _kosong.pop_back()
	var j := dari.distance_to(ke)
	(n.material_override as ShaderMaterial).set_shader_parameter("warna", Vector3(warna_.r, warna_.g, warna_.b))
	(n.material_override as ShaderMaterial).set_shader_parameter("kuat", kuat)
	n.visible = false
	_jejak.append({n = n, dari = dari, ke = ke, t = 0.0, jarak = j, laju = laju, lebar = lebar, panjang = minf(j * 0.6, 5.0 if laju > 100 else 1.1)})


func kena_benda(pos: Vector3, arah: Vector3, logam: bool) -> void:
	pancar("percik", pos, arah)
	if logam:
		Suara.di("dinding", pos, 0.0, 1.15)
	else:
		pancar("debu_peluru", pos, arah)
		if Mutu.kelas > 0:
			pancar("serpih", pos, arah)
		Suara.di("dinding" if randf() < 0.75 else "pantul_peluru", pos, -3.0)


func kena_orang(pos: Vector3, arah: Vector3) -> void:
	pancar("kena_rompi", pos, arah)


# ------------------------------------------------------------------ granat

func ledakan(pos: Vector3, besar := 1.0) -> void:
	var naik := pos + Vector3(0, 1.25 * besar, 0)
	var penuh := besar > 0.7
	pancar("ledakan" if penuh else "ledakan_kecil", naik if penuh else pos)
	pancar("kilas", naik if penuh else pos)
	pancar("percik_ledak", pos + Vector3(0, 0.1, 0))
	pancar("serpih_ledak", pos + Vector3(0, 0.1, 0))
	pancar("asap_sisa", naik if penuh else pos)
	if penuh:
		pancar("debu_lantai", pos + Vector3(0, 0.15, 0))
	_cahaya(naik, Color(1.0, 0.62, 0.30), 9.0 * besar, 14.0, 0.5)
	guncang.emit(clampf(9.0 * besar / maxf(pos.length(), 1.0), 0.15, 2.2), pos)
	if penuh:
		Suara.di("ledakan" if pos.length() < 14.0 else "ledakan_jauh", pos, 5.0)
	else:
		Suara.di("ledakan_drone", pos, 4.0)


func kilat(pos: Vector3) -> void:
	pancar("kilat_putih", pos + Vector3(0, 0.3, 0))
	pancar("percik_putih", pos + Vector3(0, 0.1, 0))
	pancar("asap_sisa", pos + Vector3(0, 0.3, 0))
	_cahaya(pos + Vector3(0, 0.6, 0), Color(0.9, 0.95, 1.0), 16.0, 18.0, 0.35)
	Suara.di("kilat", pos, 5.0)
	guncang.emit(clampf(3.0 / maxf(pos.length(), 1.0), 0.05, 0.8), pos)


func asap(pos: Vector3, lama: float) -> void:
	var p := _partikel("asap_granat")
	add_child(p)
	p.global_position = pos + Vector3(0, 0.25, 0)
	p.emitting = true
	Suara.di("asap", pos, 0.0)
	_asap.append({pos = pos + Vector3(0, 1.2, 0), jari = Data.GRANAT.asap.jari, mulai = _waktu, lama = lama + 4.0})
	get_tree().create_timer(lama, false).timeout.connect(func():
		if is_instance_valid(p):
			p.emitting = false)
	get_tree().create_timer(lama + 8.0, false).timeout.connect(func():
		if is_instance_valid(p):
			p.queue_free())


## Seberapa tebal asap di antara mata dan titik tujuan (0..1).
func tebal_asap(dari: Vector3, ke: Vector3) -> float:
	var t := 0.0
	for a in _asap:
		var umur: float = _waktu - a.mulai
		var kuat := smoothstep(0.5, 3.5, umur) * (1.0 - smoothstep(a.lama - 4.0, a.lama, umur))
		var jari: float = a.jari * lerpf(0.4, 1.0, smoothstep(0.0, 4.0, umur))
		var d := ke - dari
		var f := clampf((a.pos - dari).dot(d) / maxf(d.length_squared(), 0.001), 0.0, 1.0)
		var j: float = (dari + d * f).distance_to(a.pos)
		t = maxf(t, kuat * (1.0 - smoothstep(jari * 0.55, jari * 1.05, j)))
	return t


func asap_ekor() -> GPUParticles3D:
	return _partikel("asap_ekor")


# ------------------------------------------------------------------ selongsong

func selongsong(t: Transform3D, jenis: String, kidal := false) -> void:
	if not _model_s.has(jenis):
		return
	var x: Dictionary
	if _selongsong.size() < 10:
		var n := MeshInstance3D.new()
		var m := Bahan.benda("res://aset/senjata/selongsong", true)
		m.set_shader_parameter("dekat", 1.0)
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.extra_cull_margin = 2.0
		add_child(n)
		x = {n = n}
	else:
		x = _selongsong.pop_front()
	x.n.mesh = _model_s[jenis]
	x.n.visible = true
	x.n.global_transform = t
	x.n.scale = Vector3.ONE
	x.n.material_override.set_shader_parameter("dekat", 1.0)
	var b := t.basis.orthonormalized()
	x.kec = b.x * randf_range(1.5, 2.4) * (-1.0 if kidal else 1.0) + b.y * randf_range(0.9, 1.7) + b.z * randf_range(0.1, 0.7)
	x.put = Vector3(randf_range(-22, 22), randf_range(-8, 8), randf_range(-22, 22))
	x.umur = 0.0
	x.pantul = 0
	x.jenis = jenis
	_selongsong.append(x)


func bersihkan() -> void:
	for a in _jejak:
		a.n.visible = false
		_kosong.append(a.n)
	_jejak = []
	_asap = []
	for x in _selongsong:
		x.n.visible = false


func _process(delta: float) -> void:
	_waktu += delta
	_asap = _asap.filter(func(a): return _waktu - a.mulai < a.lama)
	var kam := get_viewport().get_camera_3d()
	var mata := kam.global_position if kam else Vector3.ZERO
	var i := 0
	while i < _jejak.size():
		var a: Dictionary = _jejak[i]
		a.t += delta * a.laju
		var ujung: float = minf(a.t, a.jarak)
		var ekor: float = maxf(0.0, a.t - a.panjang)
		if ekor >= a.jarak:
			a.n.visible = false
			_kosong.append(a.n)
			_jejak.remove_at(i)
			continue
		var d: Vector3 = (a.ke - a.dari) / maxf(a.jarak, 0.001)
		var p0: Vector3 = a.dari + d * ekor
		var p1: Vector3 = a.dari + d * ujung
		var tengah := (p0 + p1) * 0.5
		var hadap := (mata - tengah).normalized()
		var sisi := d.cross(hadap)
		if sisi.length() < 0.001:
			sisi = d.cross(Vector3.UP)
		sisi = sisi.normalized()
		var jarak_mata := (mata - tengah).length()
		a.n.global_transform = Transform3D(Basis(sisi * a.lebar * (1.0 + jarak_mata * 0.10), sisi.cross(d), d * -maxf(p0.distance_to(p1), 0.01)), tengah)
		a.n.visible = p0.distance_to(p1) > 0.02
		i += 1
	for x in _selongsong:
		if not x.n.visible:
			continue
		x.umur += delta
		x.kec += TARIK * delta
		var n: MeshInstance3D = x.n
		n.global_position += x.kec * delta
		n.rotate_object_local(Vector3.RIGHT, x.put.x * delta)
		n.rotate_y(x.put.y * delta)
		if n.global_position.y < LANTAI and x.kec.y < 0.0:
			x.kec = Vector3(x.kec.x * 0.45, -x.kec.y * 0.35, x.kec.z * 0.45)
			x.put *= 0.5
			x.pantul += 1
			if x.pantul == 1:
				Suara.di("selongsong_shotgun" if x.jenis == "S12" else "selongsong", n.global_position, -8.0)
		if x.umur > 2.0:
			n.visible = false
