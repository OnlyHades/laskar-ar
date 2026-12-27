class_name Drone
extends Node3D
## Sasaran di Latihan: tiga jenis drone tempur yang terbang mengitari pemain dan menembak balik.

signal menembak(dari: Vector3, arah: Vector3, rusak: int, laju: float)
signal roket(dari: Vector3, arah: Vector3)
signal jatuh(d: Drone)
signal hancur(pos: Vector3, d: Drone)

const JENIS := {
	"pengintai": {darah = 45, skala = 1.5, jari = 0.26, jarak = [5.0, 9.0], tinggi = [0.2, 2.6], laju = 2.6, jeda = [2.4, 4.0], rentet = 3, rusak = 5, sela = 0.13, poin = 100, suara = "drone_pengintai"},
	"penyerang": {darah = 130, skala = 1.35, jari = 0.42, jarak = [7.0, 13.0], tinggi = [0.6, 3.6], laju = 1.9, jeda = [2.6, 4.2], rentet = 6, rusak = 7, sela = 0.10, poin = 200, suara = "drone_penyerang"},
	"bos": {darah = 1100, skala = 1.6, jari = 0.85, jarak = [11.0, 17.0], tinggi = [1.5, 4.5], laju = 1.3, jeda = [2.2, 3.4], rentet = 26, rusak = 5, sela = 0.065, poin = 1000, suara = "drone_bos"},
}

var jenis := ""
var d: Dictionary
var darah := 0
var darah_penuh := 0
var mati := false
var kec := Vector3.ZERO
var tuju := Vector3.ZERO
var sudut := 0.0
var mata := Vector3.ZERO           ## tempat kepala pemain
var _model: Node3D
var _bahan: ShaderMaterial
var _baling: Array[Node3D] = []
var _cakram: Array[Node3D] = []
var _t_kamera: Node3D
var _t_tembak := Vector3.ZERO
var _t_roket := Vector3.ZERO
var _titik_kamera := Vector3.ZERO
var _suara: AudioStreamPlayer3D
var _laser: MeshInstance3D
var _lampu: MeshInstance3D
var _status := "terbang"           ## terbang, bidik, tembak
var _hitung := 0.0
var _sisa := 0
var _ganti_tuju := 0.0
var _waktu := 0.0
var _kedip := 0.0
var _arah_tembak := Vector3.FORWARD
var _ekor: GPUParticles3D
var _putar := Vector3.ZERO
var _roket_lagi := 6.0
var tenang := false


static func baru(jenis_: String, tingkat: float) -> Drone:
	var x := Drone.new()
	x.jenis = jenis_
	x.d = JENIS[jenis_]
	x.darah = int(x.d.darah * tingkat)
	x.darah_penuh = x.darah
	return x


func _ready() -> void:
	_model = Bahan.model("senjata", jenis, true)
	_bahan = (_model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_override
	_model.scale = Vector3.ONE * d.skala
	add_child(_model)
	for n: Node3D in _model.find_children("*", "Node3D", true, false):
		var s := String(n.name)
		if s.begins_with("Baling"):
			_baling.append(n)
			var c := MeshInstance3D.new()
			var q := QuadMesh.new()
			var u := (n as MeshInstance3D).get_aabb().size
			q.size = Vector2.ONE * maxf(u.x, u.z) * 1.0
			q.orientation = PlaneMesh.FACE_Y
			c.mesh = q
			c.material_override = _bahan_cakram()
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.get_parent().add_child(c)
			c.position = n.position + Vector3(0, 0.004, 0)
			_cakram.append(c)
		elif s == "T_Tembak":
			_t_tembak = n.position * d.skala
		elif s == "T_Roket":
			_t_roket = n.position * d.skala
		elif s == "Kamera":
			_t_kamera = n
			_titik_kamera = n.position * d.skala
	_suara = AudioStreamPlayer3D.new()
	_suara.stream = Suara.ambil(d.suara)
	_suara.bus = "Efek"
	_suara.unit_size = 5.0 if jenis != "bos" else 9.0
	_suara.volume_db = -4.0
	_suara.pitch_scale = randf_range(0.94, 1.06)
	add_child(_suara)
	_suara.play(randf() * 0.5)
	_laser = MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(0.012, 0.012, 1.0)
	_laser.mesh = bx
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.10, 0.06, 0.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_laser.material_override = m
	_laser.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_laser.top_level = true
	_laser.visible = false
	add_child(_laser)
	_lampu = MeshInstance3D.new()
	_lampu.mesh = Bahan.ukuran_mesh(0.30 if jenis != "bos" else 0.5)
	var ml := StandardMaterial3D.new()
	ml.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ml.albedo_texture = load("res://aset/efek/cahaya.png")
	ml.albedo_color = Color(1.0, 0.16, 0.08)
	ml.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ml.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ml.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_lampu.material_override = ml
	_lampu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lampu.position = _titik_kamera + Vector3(0, 0, -0.05)
	add_child(_lampu)
	_hitung = randf_range(d.jeda[0], d.jeda[1]) + 1.0


static var _cakram_bahan: StandardMaterial3D


static func _bahan_cakram() -> StandardMaterial3D:
	if _cakram_bahan == null:
		_cakram_bahan = StandardMaterial3D.new()
		_cakram_bahan.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_cakram_bahan.albedo_texture = load("res://aset/efek/cakram.png")
		_cakram_bahan.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_cakram_bahan.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _cakram_bahan


func pilih_tuju() -> void:
	sudut += randf_range(0.35, 1.0) * (1.0 if randf() < 0.55 else -1.0)
	var j := randf_range(d.jarak[0], d.jarak[1])
	tuju = Vector3(sin(sudut) * j, randf_range(d.tinggi[0], d.tinggi[1]), -cos(sudut) * j)
	_ganti_tuju = randf_range(2.2, 4.5)


## Mengembalikan "", "badan", atau "kepala" (kamera drone) untuk satu garis tembak.
func kena_garis(asal: Vector3, arah: Vector3, longgar: float) -> Dictionary:
	if mati:
		return {}
	var p := global_position - asal
	var t := p.dot(arah)
	if t < 0.5:
		return {}
	var j := (asal + arah * t).distance_to(global_position)
	var jari: float = maxf(d.jari, t * longgar)
	if j > jari:
		return {}
	var bagian := "badan"
	var k := global_transform * _titik_kamera
	var tk := (k - asal).dot(arah)
	if (asal + arah * tk).distance_to(k) < maxf(d.jari * 0.34, tk * longgar * 0.45):
		bagian = "kepala"
	return {jarak = t, titik = asal + arah * (t - d.jari * 0.4), bagian = bagian}


func luka(jumlah: int) -> bool:
	if mati:
		return false
	darah -= jumlah
	_kedip = 1.0
	kec += Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)) * minf(1.5, jumlah / 40.0)
	if darah < darah_penuh * 0.4 and _ekor == null:
		_asapi()
	if darah <= 0:
		mati = true
		_status = "jatuh"
		_hitung = 0.0
		_laser.visible = false
		_lampu.visible = false
		_putar = Vector3(randf_range(-3, 3), randf_range(5, 11) * [-1, 1].pick_random(), randf_range(-3, 3))
		kec += Vector3(randf_range(-1.5, 1.5), 1.6, randf_range(-1.5, 1.5))
		Suara.di("drone_jatuh", global_position, 2.0)
		_asapi()
		jatuh.emit(self)
		return true
	return false


func _asapi() -> void:
	if _ekor:
		return
	var e: Efek = get_parent().efek
	_ekor = e.asap_ekor()
	get_parent().add_child(_ekor)
	_ekor.global_position = global_position
	_ekor.emitting = true


func _process(delta: float) -> void:
	_waktu += delta
	for i in _baling.size():
		_baling[i].rotate_y((31.0 if i % 2 == 0 else -31.0) * delta * (0.35 if mati else 1.0))
	_kedip = maxf(0.0, _kedip - delta * 7.0)
	_bahan.set_shader_parameter("pijar", Vector4(1.0, 0.75, 0.55, _kedip * 0.35))
	if _ekor:
		_ekor.global_position = global_position
	if mati:
		kec.y -= 7.5 * delta
		global_position += kec * delta
		rotate_object_local(Vector3.UP, _putar.y * delta)
		rotate_object_local(Vector3.RIGHT, _putar.x * delta * 0.5)
		_suara.pitch_scale = maxf(0.4, _suara.pitch_scale - delta * 0.4)
		_hitung += delta
		_bahan.set_shader_parameter("hangus", minf(0.8, _hitung))
		if global_position.y < Efek.LANTAI + 0.1 or _hitung > 3.0:
			if _ekor:
				var ek := _ekor
				ek.emitting = false
				ek.get_tree().create_timer(2.0).timeout.connect(ek.queue_free)
				_ekor = null
			hancur.emit(global_position, self)
			queue_free()
		return
	# terbang: menuju titik di sekeliling pemain dengan ayunan halus
	_ganti_tuju -= delta
	if _ganti_tuju <= 0.0:
		pilih_tuju()
	var ayun := Vector3(sin(_waktu * 1.3 + sudut), sin(_waktu * 1.9) * 0.6, cos(_waktu * 1.1)) * 0.35
	var mau: Vector3 = (tuju + ayun - global_position)
	var laju: float = d.laju * (0.35 if _status != "terbang" else 1.0)
	var v := mau.limit_length(1.0) * laju * clampf(mau.length() * 0.8, 0.2, 1.6)
	var lama := kec
	kec = kec.lerp(v, 1.0 - exp(-delta * 2.4))
	global_position += kec * delta
	var percepat := (kec - lama) / maxf(delta, 0.001)
	# badan menghadap pemain dan miring searah percepatan
	var ke := (mata - global_position)
	var datar := Vector3(ke.x, 0, ke.z).normalized()
	var hadap := Basis.looking_at(datar, Vector3.UP)
	var lok := hadap.inverse() * (percepat * 0.045 + kec * 0.09)
	var miring := Basis.from_euler(Vector3(clampf(lok.z, -0.5, 0.5), 0, clampf(-lok.x, -0.55, 0.55)))
	global_basis = global_basis.orthonormalized().slerp((hadap * miring).orthonormalized(), 1.0 - exp(-delta * 5.0))
	if _t_kamera:
		_t_kamera.rotation.x = lerp_angle(_t_kamera.rotation.x, clampf(atan2(ke.y, Vector2(ke.x, ke.z).length()), -1.2, 0.5), 1.0 - exp(-delta * 6.0))
	if not tenang:
		_serang(delta)


func _serang(delta: float) -> void:
	_hitung -= delta
	var asal := global_transform * _t_tembak
	match _status:
		"terbang":
			if _hitung <= 0.0:
				_status = "bidik"
				_hitung = 0.95
				Suara.di("kunci_target", global_position, -2.0)
		"bidik":
			_arah_tembak = (mata + Vector3(0, -0.06, 0) - asal).normalized()
			_garis(asal, _arah_tembak, clampf(1.0 - _hitung, 0.2, 0.9))
			if _hitung <= 0.0:
				_status = "tembak"
				_sisa = d.rentet
				_hitung = 0.0
		"tembak":
			_laser.visible = false
			if jenis == "bos":
				_arah_tembak = _arah_tembak.slerp((mata + Vector3(0, -0.06, 0) - asal).normalized(), minf(1.0, delta * 1.6)).normalized()
			while _hitung <= 0.0 and _sisa > 0:
				_hitung += d.sela
				_sisa -= 1
				var s: float = 0.012 if jenis != "bos" else 0.017
				var a := (_arah_tembak + Vector3(randf_range(-s, s), randf_range(-s, s), randf_range(-s, s))).normalized()
				menembak.emit(asal, a, d.rusak, 34.0)
			if _sisa <= 0:
				_status = "terbang"
				_hitung = randf_range(d.jeda[0], d.jeda[1])
	if jenis == "bos":
		_roket_lagi -= delta
		if _roket_lagi <= 0.0:
			_roket_lagi = randf_range(6.5, 9.0)
			var r := global_transform * _t_roket
			roket.emit(r, (mata - r).normalized())


func _garis(dari: Vector3, arah: Vector3, kuat: float) -> void:
	var j := minf((mata - dari).length() - 0.6, 40.0)
	_laser.visible = true
	_laser.global_transform = Transform3D(Basis.looking_at(arah, Vector3.UP) * Basis.from_scale(Vector3(1, 1, j)), dari + arah * j * 0.5)
	(_laser.material_override as StandardMaterial3D).albedo_color.a = kuat * 0.55
