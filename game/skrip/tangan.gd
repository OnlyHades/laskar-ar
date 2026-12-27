class_name Tangan
extends Node3D
## Satu tangan bersarung. Letak dan lekuk jarinya berasal dari Genggaman (dihitung dari bentuk senjata),
## sedangkan geraknya dihitung di sini: tiap jari punya pegas sendiri sehingga tidak bergerak serempak.
## Titik nol di pergelangan; jari ke arah -Y, telapak menghadap -Z.

const JARI := ["Telunjuk", "Tengah", "Manis", "Kecil", "Jempol"]
## Kecepatan pegas (radian/detik): telunjuk paling gesit, kelingking paling lambat.
const LAJU := [30.0, 25.0, 21.5, 19.0, 23.0]
## Urutan angka: empat jari x (lekuk 1, 2, 3, renggang), lalu jempol (lekuk 1, putar, renggang, lekuk 2, lekuk 3).
const RILEKS := [14, 24, 14, 5, 20, 30, 18, 0, 26, 34, 20, -2, 32, 36, 20, -6, 8, 0, 0, 12, 12]
const LEBAR := [4, 14, 8, 8, 6, 16, 10, 1, 8, 18, 10, -4, 10, 20, 12, -9, -8, 0, -8, 4, 4]
const LURUS := [2, 6, 4, 9, 2, 6, 4, 2, 4, 8, 4, -5, 6, 8, 4, -11, -12, 0, -14, 0, 0]

var kiri := false
var rangka: Skeleton3D
var tekan_x := 0.0                 ## remasan sesaat (derajat) saat senjata menendang
var _s := 1.0
var _tulang := PackedInt32Array()
var _diam: Array[Quaternion] = []
var _kini := PackedFloat32Array()
var _kec := PackedFloat32Array()
var _mau := PackedFloat32Array()
var _cepat := PackedFloat32Array([1, 1, 1, 1, 1])
var bebas := 0.0                  ## 1 = tangan tidak memegang apa-apa: telapak mengikuti lengan, bukan sebaliknya
var _lengan := -1
var _lengan_diam: Basis
var _siku := Vector3.ZERO
var _siku_kec := Vector3.ZERO
var _siku_ada := false
var _waktu := 0.0
static var _bahan: ShaderMaterial


static func buat(sisi_kiri: bool) -> Tangan:
	var t := Tangan.new()
	t.kiri = sisi_kiri
	t._s = -1.0 if sisi_kiri else 1.0
	t._waktu = 3.7 if sisi_kiri else 0.0
	var m: Node3D = load("res://aset/tangan/tangan_%s.glb" % ("kiri" if sisi_kiri else "kanan")).instantiate()
	t.add_child(m)
	t.rangka = m.find_children("*", "Skeleton3D", true, false)[0]
	for g: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		g.material_override = bahan()
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		g.extra_cull_margin = 1.0
	for n in JARI:
		for j in 3:
			var i := t.rangka.find_bone("%s%d" % [n, j + 1])
			t._tulang.append(i)
			t._diam.append(t.rangka.get_bone_rest(i).basis.get_rotation_quaternion())
	t._lengan = t.rangka.find_bone("Lengan")
	t._lengan_diam = t.rangka.get_bone_global_rest(t._lengan).basis.orthonormalized()
	t.langsung(PackedFloat32Array(RILEKS))
	return t


static func bahan() -> ShaderMaterial:
	if _bahan == null:
		_bahan = Bahan.benda("res://aset/tangan/tangan")
		_bahan.set_shader_parameter("dekat", 1.0)
	return _bahan


## Genggaman tersimpan: [Transform3D di ruang senjata, 21 sudut jari].
static func pegangan(id: String, nama: String) -> Array:
	var d: Dictionary = Genggaman.D[id][nama]
	var t: Array = d.t
	return [Transform3D(Vector3(t[0], t[1], t[2]), Vector3(t[3], t[4], t[5]), Vector3(t[6], t[7], t[8]), Vector3(t[9], t[10], t[11])), PackedFloat32Array(d.p)]


## Letak pergelangan dari arah jari dan arah telapak, untuk titik di udara (kantong, ayunan).
static func arah(asal: Vector3, jari: Vector3, telapak: Vector3) -> Transform3D:
	var f := jari.normalized()
	var p := (telapak - f * telapak.dot(f)).normalized()
	return Transform3D(Basis(f.cross(p), -f, -p), asal)


static func campur(a: PackedFloat32Array, b: PackedFloat32Array, f: float) -> PackedFloat32Array:
	var h := a.duplicate()
	for i in h.size():
		h[i] = lerpf(a[i], b[i], f)
	return h


## Mengganti telunjuk saja (pelatuk, siaga) di atas pose lain.
static func telunjuk(p: PackedFloat32Array, dari: PackedFloat32Array) -> PackedFloat32Array:
	var h := p.duplicate()
	for i in 4:
		h[i] = dari[i]
	return h


## Sasaran lekuk jari; pegas tiap jari yang mengejarnya. cepat = pengali untuk semua jari.
func tuju(p: PackedFloat32Array, cepat := 1.0) -> void:
	_mau = p
	for i in 5:
		_cepat[i] = cepat


func gesit(jari: int, cepat: float) -> void:
	_cepat[jari] = cepat


func langsung(p: PackedFloat32Array) -> void:
	_mau = p.duplicate()
	_kini = p.duplicate()
	_kec = PackedFloat32Array()
	_kec.resize(21)
	_siku_ada = false
	_pasang()


func perbarui(delta: float) -> void:
	_waktu += delta
	tekan_x = move_toward(tekan_x, 0.0, delta * 60.0)
	for i in 21:
		var jr := mini(i / 4, 4)
		var ruas: int = (i % 4) if jr < 4 else [0, 0, 0, 1, 2][i - 16]
		# ruas ujung sedikit tertinggal dari pangkalnya
		var w: float = LAJU[jr] * _cepat[jr] * (1.0 - 0.10 * ruas)
		var mau := _mau[i]
		if ruas < 3 and i != 17 and i != 18:
			# denyut kecil yang berbeda di tiap jari, dan remasan saat menembak
			mau += sin(_waktu * (1.1 + jr * 0.17) + jr * 1.9 + ruas) * 0.55 - 0.4
			if jr > 0:
				mau += tekan_x * (0.5 if ruas == 0 else 0.8)
		# pegas teredam kritis, stabil untuk langkah waktu berapa pun
		var x := _kini[i] - mau
		var e := exp(-w * delta)
		var t := (_kec[i] + w * x) * delta
		_kec[i] = (_kec[i] - w * t) * e
		_kini[i] = mau + (x + t) * e
	_pasang()


func _pasang() -> void:
	for f in 4:
		var a := f * 4
		rangka.set_bone_pose_rotation(_tulang[f * 3], _diam[f * 3] * Quaternion(Vector3.BACK, deg_to_rad(_kini[a + 3]) * _s) * Quaternion(Vector3.RIGHT, deg_to_rad(_kini[a])))
		rangka.set_bone_pose_rotation(_tulang[f * 3 + 1], _diam[f * 3 + 1] * Quaternion(Vector3.RIGHT, deg_to_rad(_kini[a + 1])))
		rangka.set_bone_pose_rotation(_tulang[f * 3 + 2], _diam[f * 3 + 2] * Quaternion(Vector3.RIGHT, deg_to_rad(_kini[a + 2])))
	rangka.set_bone_pose_rotation(_tulang[12], _diam[12] * Quaternion(Vector3.BACK, deg_to_rad(_kini[18]) * _s) * Quaternion(Vector3.UP, deg_to_rad(_kini[17]) * _s) * Quaternion(Vector3.RIGHT, deg_to_rad(_kini[16])))
	rangka.set_bone_pose_rotation(_tulang[13], _diam[13] * Quaternion(Vector3.RIGHT, deg_to_rad(_kini[19])))
	rangka.set_bone_pose_rotation(_tulang[14], _diam[14] * Quaternion(Vector3.RIGHT, deg_to_rad(_kini[20])))


## Siku menyusul tangan dengan pegas di ruang kamera, jadi pergelangan ikut menekuk saat senjata bergerak.
## titik: siku di ruang kamera; ke_kamera: dari ruang induk tangan ke ruang kamera.
func siku(titik: Vector3, ke_kamera: Transform3D, delta: float) -> void:
	if not _siku_ada:
		_siku = titik
		_siku_kec = Vector3.ZERO
		_siku_ada = true
	_siku_kec += ((titik - _siku) * 150.0 - _siku_kec * 17.0) * delta
	_siku += _siku_kec * delta
	arahkan_siku(ke_kamera.affine_inverse() * _siku)


## Mengarahkan lengan bawah ke siku (titik di ruang induk tangan).
func arahkan_siku(s: Vector3) -> void:
	var d := (transform.affine_inverse() * s).normalized()
	var asal := _lengan_diam.y.normalized()
	# pergelangan tidak bisa menekuk lebih dari sekitar 50 derajat
	var sudut := asal.angle_to(d)
	if sudut > 0.88:
		var batas := asal.slerp(d, 0.88 / sudut)
		if bebas > 0.0:
			transform.basis = transform.basis * Basis(Quaternion.IDENTITY.slerp(Quaternion(batas, d), bebas))
		d = batas
	var putar := Basis(Quaternion(asal, d))
	var induk := rangka.get_bone_global_pose(rangka.get_bone_parent(_lengan)).basis.orthonormalized()
	rangka.set_bone_pose_rotation(_lengan, (induk.inverse() * (putar * _lengan_diam)).get_rotation_quaternion())
