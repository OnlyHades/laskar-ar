class_name SenjataTangan
extends Node3D
## Senjata yang dipegang pemain: gerak ikut HP, bidik, tembak, tendangan, isi ulang, granat, dan obat.
## Dipasang sebagai anak kamera. Semua gerak dihitung langsung, bukan rekaman.

signal menembak(id: String, sebaran: Array)          ## sebaran: Vector2 sudut (radian) tiap butir
signal berubah                                       ## peluru, senjata, atau granat berubah
signal melempar(jenis: String)
signal terobati
signal selongsong(pos: Transform3D, jenis: String)

const PINGGUL := {
	"senapan": Vector3(0.108, -0.106, -0.515), "smg": Vector3(0.108, -0.104, -0.485), "shotgun": Vector3(0.108, -0.106, -0.515),
	"jitu": Vector3(0.112, -0.118, -0.535), "pistol": Vector3(0.070, -0.080, -0.475),
}
const MATA := {"senapan": 0.36, "smg": 0.36, "shotgun": 0.38, "jitu": 0.20, "pistol": 0.62}

## Siku di ruang kamera dan di ruang senjata (kanan, kiri). Yang dipakai tengah-tengahnya.
const SIKU_KAMERA := [Vector3(0.285, -0.535, 0.05), Vector3(-0.32, -0.62, 0.08)]
const SIKU_SENJATA := [Vector3(0.18, -0.43, 0.57), Vector3(-0.29, -0.44, 0.54)]

## Ujung pejera depan (diukur dari model), untuk senjata yang garis bidiknya sedikit menurun.
const PEJERA := {
	"ak47": Vector3(0, 0.0515, -0.511), "ak74m": Vector3(0, 0.0515, -0.511), "aks74u": Vector3(0, 0.0515, -0.281),
	"ss2v1": Vector3(0, 0.081, -0.434), "m870": Vector3(0, 0.0263, -0.606), "kar98k": Vector3(0, 0.0295, -0.732),
}

var rak: Array = []            ## [{id, isi, sedia}]
var aktif := 0
var granat := {}
var obat := 0
var status := "siap"           ## siap, isi, ganti, baut, lempar, obat, mati
var bidik := false
var t_bidik := 0.0
var tekan := false
var boleh := true              ## boleh menembak (fase pertandingan)
var tak_habis := false

var id := ""
var data: Dictionary
var pangkal: Node3D            ## goyang dan miring
var badan: Node3D              ## tendangan
var model: Node3D
var ka: Tangan
var ki: Tangan
var bagian := {}
var titik := {}
var diam := {}
var titik_merah: MeshInstance3D
var kilat: Array[MeshInstance3D] = []
var lampu: OmniLight3D
var granat_model: Node3D
var granat_bagian := {}

var _model_simpan := {}
var _jeda := 0.0
var _sisa_tiga := 0
var _sejak := 99.0
var _panas := 0.0
var _waktu := 0.0
var _gerak := {}               ## gerakan terjadwal: {t, lama, jalur, bunyi, usai}
var _r_pos := Vector3.ZERO     ## tendangan
var _r_kec := Vector3.ZERO
var _r_put := Vector3.ZERO
var _r_kput := Vector3.ZERO
var _g_put := Vector3.ZERO     ## goyang ikut giroskop
var _g_kec := Vector3.ZERO
var _miring := 0.0
var _miring_kec := 0.0
var _baut := 0.0               ## 0 maju, 1 mundur
var _baut_putar := 0.0
var _tahan := false            ## slide terkunci di belakang (magasin kosong)
var _kilat_sisa := 0.0
var _lempar_jenis := ""
var _l_pos := Vector3.ZERO     ## letak senjata dari gerakan terjadwal, dikejar dengan pegas
var _l_kpos := Vector3.ZERO
var _l_put := Vector3.ZERO
var _l_kput := Vector3.ZERO
var _lompat := true
var _diam_m := {}              ## letak bagian di ruang senjata saat diam
var _pusat_mag := Vector3.ZERO
var _engsel := Vector3.ZERO    ## kait depan magasin AK
var _pegangan := {}            ## genggaman senjata ini: nama -> [Transform3D, lekuk jari]
var _gelisah := 3.0            ## hitung mundur sampai jari membetulkan pegangan
var _gelisah_t := 9.0
var _tg_cabut := Transform3D.IDENTITY
var _turun := 0.0
var _peluru_masuk := 0


func _ready() -> void:
	pangkal = Node3D.new()
	add_child(pangkal)
	badan = Node3D.new()
	pangkal.add_child(badan)
	ka = Tangan.buat(false)
	ki = Tangan.buat(true)
	badan.add_child(ka)
	badan.add_child(ki)
	for i in 3:
		var q := MeshInstance3D.new()
		q.mesh = Bahan.ukuran_mesh(1.0)
		var m := ShaderMaterial.new()
		m.shader = load("res://skrip/shader/kilat_moncong.gdshader")
		m.set_shader_parameter("gambar", load("res://aset/efek/%s.png" % ("moncong" if i == 0 else "moncong_samping")))
		m.set_shader_parameter("kisi", Vector2i(4, 2) if i == 0 else Vector2i(2, 2))
		m.set_shader_parameter("hadap", i == 0)
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.visible = false
		badan.add_child(q)
		kilat.append(q)
	lampu = OmniLight3D.new()
	lampu.light_color = Color(1.0, 0.70, 0.38)
	lampu.omni_range = 2.2
	lampu.light_energy = 0.0
	lampu.visible = false
	badan.add_child(lampu)
	titik_merah = MeshInstance3D.new()
	titik_merah.mesh = Bahan.ukuran_mesh(0.0042)
	_bahan_titik = ShaderMaterial.new()
	_bahan_titik.shader = load("res://skrip/shader/titik.gdshader")
	titik_merah.material_override = _bahan_titik
	titik_merah.sorting_offset = 0.5
	titik_merah.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	badan.add_child(titik_merah)


# ------------------------------------------------------------------ perlengkapan

func bekali(utama: String, pistol: String) -> void:
	rak = []
	for s in [utama, pistol]:
		rak.append({id = s, isi = Data.SENJATA[s].mag, sedia = Data.SENJATA[s].sedia})
	granat = {}
	for g in Data.URUTAN_GRANAT:
		granat[g] = Data.GRANAT[g].jumlah
	obat = Data.OBAT.jumlah
	aktif = 0
	status = "siap"
	bidik = false
	t_bidik = 0.0
	_gerak = {}
	_pasang(rak[0].id)
	_turun = 1.0
	_lompat = true
	_mulai_gerak("angkat", 0.70)
	berubah.emit()


func kini() -> Dictionary:
	return rak[aktif]


func _pasang(baru: String) -> void:
	if model:
		model.visible = false
	id = baru
	data = Data.SENJATA[id]
	if not _model_simpan.has(id):
		var m := Bahan.model("senjata", id, false, true)
		badan.add_child(m)
		_model_simpan[id] = m
	model = _model_simpan[id]
	model.visible = true
	bagian = {}
	titik = {}
	diam = {}
	_diam_m = {}
	for n: Node3D in model.find_children("*", "Node3D", true, false):
		var dunia := _dalam_model(n)
		if n.name.begins_with("T_"):
			titik[String(n.name).trim_prefix("T_")] = dunia.origin
		elif n is MeshInstance3D:
			bagian[String(n.name)] = n
			diam[String(n.name)] = n.transform
			_diam_m[String(n.name)] = dunia
	_pegangan = {}
	for n in Genggaman.D[id]:
		if n != "_bola":
			_pegangan[n] = Tangan.pegangan(id, n)
	if bagian.has("Magasin"):
		var k: AABB = _diam_m["Magasin"] * (bagian["Magasin"] as MeshInstance3D).get_aabb()
		_pusat_mag = k.get_center()
		_engsel = Vector3(0, k.end.y - 0.012, k.position.z + 0.004)
	titik_merah.visible = titik.has("TitikMerah")
	if titik_merah.visible:
		titik_merah.position = titik["TitikMerah"]
	_baut = 0.0
	_baut_putar = 0.0
	_tahan = kini().isi <= 0 and data.gaya == "pistol"
	if bagian.has("Magasin"):
		bagian["Magasin"].visible = not (data.gaya in ["klip", "peluru"])
	_panas = 0.0
	_sisa_tiga = 0
	_letak_bagian({})
	_letak_tangan({}, 0.0)


func _dalam_model(n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var x: Node = n
	while x != model and x is Node3D:
		t = (x as Node3D).transform * t
		x = x.get_parent()
	return t


# ------------------------------------------------------------------ perintah pemain

func tembak(nyala: bool) -> void:
	if nyala and not tekan:
		_sisa_tiga = 3
	tekan = nyala
	if nyala and status == "isi" and data.gaya == "peluru" and kini().isi > 0:
		_gerak = {}
		status = "siap"
		_jeda = 0.18
	if nyala and status == "siap" and kini().isi <= 0 and boleh and _jeda <= 0.0:
		Suara.main("klik_kosong", -4.0)
		if kini().sedia > 0 or tak_habis:
			isi_ulang()


func ganti_bidik() -> void:
	atur_bidik(not bidik)


func atur_bidik(b: bool) -> void:
	if b and not (status in ["siap", "baut"]):
		return
	if b != bidik:
		bidik = b
		Suara.main("bidik_naik" if b else "bidik_turun", -8.0)


func isi_ulang() -> void:
	var k := kini()
	if status != "siap" or k.isi >= data.mag or (k.sedia <= 0 and not tak_habis):
		return
	status = "isi"
	var kosong: bool = k.isi <= 0
	if data.gaya in ["mag", "mag_ak", "pistol", "klip"]:
		atur_bidik_diam(false)
		_mulai_gerak(data.gaya + ("_kosong" if kosong and data.gaya != "klip" else ""), data.isi_k if kosong else data.isi)
	else:
		atur_bidik_diam(false)
		_peluru_masuk = 0
		_mulai_gerak("peluru", data.isi * 1.4)


func atur_bidik_diam(b: bool) -> void:
	bidik = b


func ganti(ke := -1) -> void:
	if status in ["mati", "lempar", "obat"]:
		return
	var tuju := (aktif + 1) % rak.size() if ke < 0 else ke
	if tuju == aktif:
		return
	bidik = false
	status = "ganti"
	_gerak = {}
	Suara.main("ganti_senjata", -6.0)
	_mulai_gerak("turun", 0.28, func():
		aktif = tuju
		_pasang(rak[aktif].id)
		berubah.emit()
		_mulai_gerak("angkat", 0.50, func(): status = "siap"))


func lempar(jenis: String) -> bool:
	if status in ["mati", "lempar", "obat", "ganti"] or granat.get(jenis, 0) <= 0 or not boleh:
		return false
	bidik = false
	status = "lempar"
	_lempar_jenis = jenis
	_gerak = {}
	granat[jenis] -= 1
	berubah.emit()
	_mulai_gerak("turun", 0.22, func():
		_siapkan_granat(jenis)
		model.visible = false
		titik_merah.visible = false
		_mulai_gerak("lempar", 1.35, func():
			if granat_model:
				granat_model.visible = false
			model.visible = true
			titik_merah.visible = titik.has("TitikMerah")
			_mulai_gerak("angkat", 0.46, func(): status = "siap")))
	return true


func pakai_obat() -> bool:
	if not (status in ["siap"]) or obat <= 0:
		return false
	bidik = false
	status = "obat"
	obat -= 1
	berubah.emit()
	Suara.main("obat", -3.0)
	_mulai_gerak("turun", 0.25, func():
		_mulai_gerak("tunggu", Data.OBAT.lama, func():
			terobati.emit()
			_mulai_gerak("angkat", 0.4, func(): status = "siap")))
	return true


func gugur() -> void:
	status = "mati"
	tekan = false
	bidik = false
	_gerak = {}
	if granat_model:
		granat_model.visible = false
	model.visible = true
	_mulai_gerak("turun", 0.5, func(): pass)


# ------------------------------------------------------------------ menembak

func _coba_tembak() -> void:
	if not tekan or status != "siap" or not boleh or _jeda > 0.0:
		return
	var k := kini()
	if k.isi <= 0:
		return
	match data.tarik:
		"semi", "baut", "pompa":
			if _sisa_tiga <= 0:
				return
			_sisa_tiga = 0
		"tiga":
			if _sisa_tiga <= 0:
				return
			_sisa_tiga -= 1
	k.isi -= 1
	_jeda = Data.jeda(id)
	if data.tarik == "tiga" and _sisa_tiga == 0:
		_jeda = 0.26
	_letuskan()
	berubah.emit()
	if data.tarik in ["baut", "pompa"]:
		status = "baut"
		_mulai_gerak(data.tarik, _jeda * 0.92, func(): status = "siap")
	elif k.isi <= 0 and data.gaya == "pistol":
		_tahan = true


func sebar_kini() -> float:
	return lerpf(data.sebar, data.sebar_b, smoothstep(0.55, 1.0, t_bidik)) * (1.0 + _panas * (0.9 if t_bidik < 0.6 else 1.5)) + Alat.putaran.length() * (0.5 if t_bidik < 0.6 else 0.10)


func _letuskan() -> void:
	_sejak = 0.0
	var s := deg_to_rad(sebar_kini())
	var butir: Array = []
	for i in data.get("butir", 1):
		butir.append(Vector2.from_angle(randf() * TAU) * s * sqrt(randf()))
	_panas = minf(1.0, _panas + 0.12 + 0.05 * data.tendang[0])
	var td: Array = data.tendang
	var kecil := lerpf(1.0, 0.62, t_bidik)
	_r_kec += Vector3(randf_range(-0.10, 0.10) * td[1], 0.10 * td[0], 1.05 * td[2]) * kecil
	_r_kput += Vector3(1.55 * td[0], randf_range(-1.0, 1.0) * 1.2 * td[1], randf_range(-1.0, 1.0) * 1.9 * td[1]) * kecil
	_baut = 1.0 if data.tarik in ["auto", "semi", "tiga"] else 0.0
	ka.tekan_x = 4.0 + 2.0 * minf(td[2], 2.5)
	ki.tekan_x = 3.0 + 2.0 * minf(td[2], 2.5)
	_nyalakan_kilat()
	Suara.main("tembak_" + id, -1.0, 1.0, 0.025)
	Alat.getar(int(14 + 9 * td[2]), 0.35 + 0.16 * td[2])
	if data.tarik in ["auto", "semi", "tiga"] and titik.has("Keluar"):
		selongsong.emit(badan.global_transform * Transform3D(Basis.IDENTITY, titik["Keluar"]), data.selongsong)
	menembak.emit(id, butir)


func _nyalakan_kilat() -> void:
	var p: Vector3 = titik.get("Moncong", Vector3(0, 0, -0.5))
	var besar: float = {"senapan": 0.20, "smg": 0.15, "shotgun": 0.34, "jitu": 0.30, "pistol": 0.17}[data.kelas]
	if id == "m110":
		besar = 0.05
	if Simpan.kilat_pelan:
		besar *= 0.6
	for i in 3:
		var q := kilat[i]
		q.visible = true
		var m: ShaderMaterial = q.material_override
		m.set_shader_parameter("bingkai", randi() % (8 if i == 0 else 4))
		m.set_shader_parameter("kuat", 1.0)
		if i == 0:
			q.transform = Transform3D(Basis(Vector3.BACK, randf() * TAU).scaled(Vector3.ONE * besar * randf_range(0.85, 1.25)), p + Vector3(0, 0, -0.012))
		else:
			var pj := besar * randf_range(1.0, 1.5)
			# lembar memanjang searah laras, bersilang
			var b := Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))
			b = Basis(Vector3.BACK, randf_range(-0.3, 0.3) + (PI / 2 if i == 2 else 0.0)) * b
			q.transform = Transform3D(b * Basis.from_scale(Vector3(pj, pj * 0.62, 1.0)), p + Vector3(0, 0, -pj * 0.46))
	lampu.visible = true
	lampu.position = p + Vector3(0, 0.02, -0.03)
	lampu.light_energy = (0.7 if Simpan.kilat_pelan else 1.6) * (0.2 if id == "m110" else 1.0)
	_kilat_sisa = 0.045


# ------------------------------------------------------------------ gerakan terjadwal

## Jalur: [[waktu 0..1, nilai], ...]. Kecepatan disambung antar titik (tidak berhenti di tiap titik) dan tidak pernah
## melewati nilai titiknya. Angka ketiga = 1: titik benturan, datang cepat lalu berhenti mendadak.
static func _nilai(j: Array, t: float) -> Variant:
	var n := j.size()
	if n == 0:
		return null
	if t <= j[0][0]:
		return j[0][1]
	for i in range(1, n):
		if t <= j[i][0]:
			var a: Array = j[i - 1]
			var b: Array = j[i]
			if a[1] == b[1]:
				return a[1]
			var h := maxf(b[0] - a[0], 0.0001)
			var u: float = (t - a[0]) / h
			var u2 := u * u
			var u3 := u2 * u
			return a[1] * (2.0 * u3 - 3.0 * u2 + 1.0) + _singgung(j, i - 1, false) * (h * (u3 - 2.0 * u2 + u)) + b[1] * (3.0 * u2 - 2.0 * u3) + _singgung(j, i, true) * (h * (u3 - u2))
	return j[-1][1]


static func _singgung(j: Array, i: int, masuk: bool) -> Variant:
	var nol: Variant = j[i][1] * 0.0
	var keras: bool = j[i].size() > 2
	if i == 0 or (keras and not masuk):
		return nol
	var h0 := maxf(j[i][0] - j[i - 1][0], 0.0001)
	var s0: Variant = (j[i][1] - j[i - 1][1]) / h0
	if keras:
		return s0 * 1.8
	if i == j.size() - 1:
		return nol
	var h1 := maxf(j[i + 1][0] - j[i][0], 0.0001)
	var s1: Variant = (j[i + 1][1] - j[i][1]) / h1
	if s0 is Vector3:
		return Vector3(_landai(s0.x, s1.x, h0, h1), _landai(s0.y, s1.y, h0, h1), _landai(s0.z, s1.z, h0, h1))
	return _landai(s0, s1, h0, h1)


static func _landai(a: float, b: float, h0: float, h1: float) -> float:
	if a * b <= 0.0:
		return 0.0
	var m := (a * h1 + b * h0) / (h0 + h1)
	return signf(m) * minf(absf(m), 3.0 * minf(absf(a), absf(b)))


func _mulai_gerak(nama: String, lama: float, usai := Callable()) -> void:
	_gerak = {nama = nama, t = 0.0, lama = lama, usai = usai, bunyi = [], jalur = {}, tanda = []}
	var g := _gerak
	var O := Vector3.ZERO
	match nama:
		"turun":
			# tangan kiri lepas lebih dulu, lalu senjata jatuh ke samping
			g.jalur = {turun = [[0.0, _turun], [0.25, maxf(_turun, 0.10)], [1.0, 1.0]], ki = [[0.0, "depan"], [0.18, "depan"], [0.95, "kantong"], [1.0, "kantong"]]}
		"angkat":
			# tangan kanan mengangkat, tangan kiri menyusul dan menangkap senjata
			g.jalur = {turun = [[0.0, 1.0], [0.62, 0.06], [1.0, 0.0]], ki = [[0.0, "kantong"], [0.22, "kantong"], [0.86, "depan"], [1.0, "depan"]]}
			g.tanda = [[0.84, func(): _r_kec += Vector3(0.03, 0.07, 0.05); ki.tekan_x = 7.0]]
		"tunggu":
			g.jalur = {turun = [[0.0, 1.0], [1.0, 1.0]], ki = [[0.0, "kantong"], [1.0, "kantong"]]}
		"mag", "mag_kosong", "mag_ak", "mag_ak_kosong":
			var kosong := nama.ends_with("_kosong")
			var ak := nama.begins_with("mag_ak")
			var x: float = (data.isi / data.isi_k) if kosong else 1.0    # bagian magasin sama lamanya
			var logam: bool = ak or data.kelas == "jitu"
			var pendek := 0.7 if data.kelas == "jitu" else 1.0
			g.jalur = {
				# senjata diangkat dan dimiringkan supaya magasinnya terlihat; turun sedikit saat ditarik, terdorong saat dipasang
				pos = [[0.0, O], [0.05 * x, Vector3(-0.004, -0.008, 0.004)], [0.17 * x, Vector3(-0.050, 0.094, -0.066)], [0.235 * x, Vector3(-0.054, 0.076, -0.070)], [0.33 * x, Vector3(-0.058, 0.098, -0.074)], [0.47 * x, Vector3(-0.050, 0.104, -0.070)], [0.60 * x, Vector3(-0.050, 0.088, -0.070)], [0.665 * x, Vector3(-0.048, 0.112, -0.068)], [0.75 * x, Vector3(-0.044, 0.084, -0.056)], [0.92 * x, Vector3(-0.012, 0.018, -0.012) if not kosong else Vector3(-0.036, 0.056, -0.024)], [0.95, Vector3(-0.022, 0.034, -0.016) if kosong else Vector3(-0.005, 0.006, 0.0)], [1.0, O]],
				put = [[0.0, O], [0.05 * x, Vector3(-0.02, 0.01, 0.05)], [0.17 * x, Vector3(0.19, 0.22, -0.54)], [0.235 * x, Vector3(0.12, 0.26, -0.63)], [0.33 * x, Vector3(0.22, 0.27, -0.56)], [0.47 * x, Vector3(0.24, 0.24, -0.50)], [0.60 * x, Vector3(0.17, 0.25, -0.60)], [0.665 * x, Vector3(0.28, 0.21, -0.50)], [0.75 * x, Vector3(0.19, 0.17, -0.40)], [0.92 * x, Vector3(0.05, 0.04, -0.08) if not kosong else Vector3(0.10, 0.02, 0.30 if not bagian.has("Tuas") else -0.14)], [0.95, Vector3(0.07, 0.0, 0.22 if not bagian.has("Tuas") else -0.10) if kosong else Vector3(0.01, 0.01, -0.02)], [1.0, O]],
				ki = [[0.0, "depan"], [0.02, "depan"], [0.165 * x, "mag"], [0.71 * x, "mag"]] + ([[0.80, "tuas"], [0.895, "tuas"], [1.0, "depan"]] if kosong else [[0.95, "depan"], [1.0, "depan"]]),
				mag = [[0.0, O], [0.185 * x, O], [0.205 * x, Vector3(0, 0.0015, 0)], [0.25 * x, Vector3(0, -0.052, 0.004) * pendek], [0.31 * x, Vector3(-0.022, -0.17, 0.050)], [0.40 * x, Vector3(-0.115, -0.42, 0.20)], [0.45 * x, Vector3(-0.125, -0.42, 0.17)], [0.545 * x, Vector3(-0.040, -0.17, 0.050)], [0.600 * x, Vector3(-0.002, -0.082, 0.003) * pendek], [0.630 * x, Vector3(0, -0.062, 0.0) * pendek], [0.665 * x, O, 1], [1.0, O]],
				mag_put = [[0.0, O], [0.25 * x, O], [0.31 * x, Vector3(-0.16, 0.10, 0.20)], [0.40 * x, Vector3(-0.60, 0.45, 0.65)], [0.45 * x, Vector3(-0.75, 0.30, 0.50)], [0.545 * x, Vector3(-0.30, 0.10, 0.16)], [0.605 * x, Vector3(-0.03, 0.0, 0.02)], [0.63 * x, O], [1.0, O]],
			}
			if ak:
				# kait depan dulu, lalu diayun; keluar dengan arah sebaliknya
				g.jalur.mag = [[0.0, O], [0.235 * x, O], [0.27 * x, Vector3(0, -0.030, -0.006)], [0.32 * x, Vector3(-0.020, -0.15, 0.020)], [0.41 * x, Vector3(-0.115, -0.42, 0.18)], [0.45 * x, Vector3(-0.125, -0.42, 0.15)], [0.54 * x, Vector3(-0.030, -0.13, 0.010)], [0.595 * x, Vector3(0, -0.016, -0.004)], [0.615 * x, O], [1.0, O]]
				g.jalur.mag_put = [[0.0, O], [0.27 * x, O], [0.32 * x, Vector3(-0.10, 0.08, 0.16)], [0.41 * x, Vector3(-0.60, 0.40, 0.60)], [0.45 * x, Vector3(-0.70, 0.30, 0.45)], [0.54 * x, Vector3(-0.20, 0.08, 0.10)], [0.60 * x, O], [1.0, O]]
				g.jalur.ungkit = [[0.0, 0.0], [0.185 * x, 0.0], [0.245 * x, 0.42], [0.32 * x, 0.30], [0.41 * x, 0.0], [0.45 * x, 0.0], [0.56 * x, 0.46], [0.615 * x, 0.44], [0.665 * x, 0.0, 1], [1.0, 0.0]]
			g.bunyi = [[0.185 * x, "mag_logam_lepas" if logam else "mag_lepas"], [0.625 * x, "mag_logam_pasang" if logam else "mag_pasang"]]
			g.tanda = [[0.665 * x, func(): _r_kec += Vector3(0, 0.20, 0.05); _r_kput += Vector3(0.7, 0, 0.5); ki.tekan_x = 6.0; Alat.getar(20, 0.35)], [0.70 * x, _isikan]]
			if kosong and data.tarik == "baut":
				# senapan bolt: tangan kanan yang mengokang, tangan kiri kembali memegang depan
				g.jalur.ki = [[0.0, "depan"], [0.02, "depan"], [0.165 * x, "mag"], [0.71 * x, "mag"], [0.775, "depan"], [1.0, "depan"]]
				g.jalur.ka = [[0.0, "pegang"], [0.76, "pegang"], [0.83, "baut"], [0.94, "baut"], [1.0, "pegang"]]
				g.jalur.baut_put = [[0.0, 0.0], [0.83, 0.0], [0.86, 1.0], [0.915, 1.0], [0.94, 0.0]]
				g.jalur.baut = [[0.0, 0.0], [0.86, 0.0], [0.885, 1.0, 1], [0.895, 1.0], [0.917, 0.0, 1], [1.0, 0.0]]
				g.bunyi += [[0.835, "baut_buka"], [0.895, "baut_tutup"]]
				g.tanda += [[0.917, func(): _r_kec += Vector3(0, 0.03, -0.25); Alat.getar(18, 0.4)]]
			elif kosong:
				var tahan: float = 1.0 if not logam else 0.0
				g.jalur.baut = [[0.0, tahan], [0.835, tahan], [0.88, 1.0], [0.895, 1.0], [0.912, 0.0, 1], [1.0, 0.0]]
				g.jalur.tuas = [[0.0, 0.0], [0.815, 0.0], [0.88, 1.0], [0.895, 1.0], [0.912, 0.0, 1], [1.0, 0.0]]
				g.bunyi += [[0.82, "kokang_mundur"], [0.897, "kokang_maju"]]
				g.tanda += [[0.86, func(): _r_kec += Vector3(0, 0, 0.16)], [0.912, func(): _r_kec += Vector3(0, 0.05, -0.34); _r_kput += Vector3(-0.8, 0, 0); Alat.getar(18, 0.4)]]
			g.usai = _selesai_isi
		"pistol", "pistol_kosong":
			var kosong2 := nama == "pistol_kosong"
			g.jalur = {
				pos = [[0.0, O], [0.04, Vector3(0.0, -0.006, 0.0)], [0.16, Vector3(-0.046, 0.140, -0.094)], [0.30, Vector3(-0.050, 0.146, -0.104)], [0.52, Vector3(-0.050, 0.136, -0.102)], [0.66, Vector3(-0.046, 0.140, -0.100)], [0.695, Vector3(-0.044, 0.164, -0.100)], [0.78, Vector3(-0.040, 0.120 if kosong2 else 0.100, -0.080)], [0.90, Vector3(-0.022, 0.060, -0.040) if kosong2 else Vector3(-0.010, 0.020, -0.012)], [1.0, O]],
				put = [[0.0, O], [0.04, Vector3(-0.03, 0.0, 0.04)], [0.10, Vector3(0.20, 0.18, -0.52)], [0.16, Vector3(0.27, 0.34, -0.42)], [0.30, Vector3(0.22, 0.38, -0.56)], [0.52, Vector3(0.24, 0.36, -0.58)], [0.66, Vector3(0.22, 0.35, -0.55)], [0.695, Vector3(0.34, 0.33, -0.46)], [0.78, Vector3(0.18, 0.22, -0.20 if kosong2 else -0.30)], [0.90, Vector3(0.10, 0.06, 0.10) if kosong2 else Vector3(0.03, 0.04, -0.05)], [1.0, O]],
				ki = [[0.0, "depan"], [0.02, "depan"], [0.21, "kantong"], [0.25, "kantong"], [0.37, "mag"], [0.575, "mag"], [0.655, "dorong"], [0.72, "dorong"]] + ([[0.83, "slide"], [0.90, "slide"], [1.0, "depan"]] if kosong2 else [[0.93, "depan"], [1.0, "depan"]]),
				jempol = [[0.0, 0.0], [0.05, 0.0], [0.09, 1.0], [0.13, 1.0], [0.20, 0.0]],
				mag = [[0.0, O], [0.095, O], [0.15, Vector3(0, -0.050, 0.019)], [0.21, Vector3(0, -0.20, 0.07)], [0.275, Vector3(0, -0.52, 0.12), 1], [0.28, Vector3(-0.16, -0.40, 0.16)], [0.34, Vector3(-0.14, -0.34, 0.15)], [0.47, Vector3(-0.030, -0.165, 0.066)], [0.53, Vector3(-0.002, -0.112, 0.043)], [0.575, Vector3(0, -0.056, 0.0215)], [0.65, Vector3(0, -0.046, 0.0177)], [0.69, O, 1], [1.0, O]],
				mag_put = [[0.0, O], [0.15, O], [0.275, Vector3(0.35, 0, 0.25)], [0.28, Vector3(-0.8, 0.3, 0.5)], [0.34, Vector3(-0.7, 0.25, 0.45)], [0.47, Vector3(-0.22, 0.05, 0.10)], [0.55, Vector3(0.03, 0, -0.02)], [0.60, O], [1.0, O]],
			}
			g.bunyi = [[0.09, "mag_lepas"], [0.62, "mag_pasang"]]
			g.tanda = [[0.69, func(): _r_kec += Vector3(0, 0.22, 0.02); _r_kput += Vector3(0.9, 0, 0); ki.tekan_x = 6.0; Alat.getar(18, 0.35)], [0.715, _isikan]]
			if kosong2:
				g.jalur.baut = [[0.0, 1.0], [0.855, 1.0], [0.875, 1.06], [0.892, 0.0, 1], [1.0, 0.0]]
				g.bunyi += [[0.872, "slide_maju"]]
				g.tanda += [[0.888, func(): _tahan = false; _r_kec += Vector3(0, 0.02, -0.28); _r_kput += Vector3(-0.8, 0, 0); Alat.getar(16, 0.4)]]
			g.usai = _selesai_isi
		"peluru":
			var awal: bool = _peluru_masuk == 0
			var P0 := Vector3(-0.055, 0.080, -0.05)
			var R0 := Vector3(0.16, 0.30, -0.95)
			g.jalur = {
				pos = [[0.0, O if awal else P0], [0.42, P0], [0.60, P0 + Vector3(0, -0.006, 0.004)], [0.73, P0 + Vector3(0, 0.012, -0.010)], [1.0, P0]],
				put = [[0.0, O if awal else R0], [0.42, R0], [0.60, R0 + Vector3(-0.03, 0, 0.05)], [0.73, R0 + Vector3(0.05, 0, -0.05)], [1.0, R0]],
				ki = ([[0.0, "depan"], [0.02, "depan"], [0.34, "peluru"]] if awal else [[0.0, "peluru"]]) + [[1.0, "peluru"]],
				mag = [[0.0, Vector3(-0.10, -0.30, 0.10)], [0.18, Vector3(-0.11, -0.32, 0.10)], [0.36, Vector3(-0.050, -0.15, 0.03)], [0.52, Vector3(-0.002, -0.062, -0.004)], [0.60, Vector3(0, -0.046, -0.020)], [0.74, Vector3(0, -0.040, -0.082), 1], [0.84, Vector3(-0.020, -0.090, -0.030)], [1.0, Vector3(-0.10, -0.30, 0.10)]],
				mag_put = [[0.0, Vector3(-0.5, 0.3, 0.3)], [0.18, Vector3(-0.5, 0.3, 0.3)], [0.36, Vector3(-0.1, 0.12, 0.1)], [0.52, Vector3(0.20, 0, 0)], [0.74, O], [0.84, Vector3(-0.2, 0.1, 0.1)], [1.0, Vector3(-0.5, 0.3, 0.3)]],
			}
			g.bunyi = [[0.62, "isi_peluru"]]
			g.tanda = [[0.16, func(): bagian["Magasin"].visible = true], [0.74, func(): _r_kec += Vector3(0, 0.05, -0.10)], [0.77, func():
				bagian["Magasin"].visible = false
				_satu_peluru()]]
			g.usai = func():
				_peluru_masuk += 1
				if kini().isi < data.mag and (kini().sedia > 0 or tak_habis) and not tekan:
					_mulai_gerak("peluru", data.isi)
				else:
					_mulai_gerak("peluru_usai", 0.42, _selesai_isi)
		"peluru_usai":
			g.jalur = {pos = [[0.0, Vector3(-0.055, 0.080, -0.05)], [1.0, O]], put = [[0.0, Vector3(0.16, 0.30, -0.95)], [1.0, O]], ki = [[0.0, "peluru"], [0.85, "depan"], [1.0, "depan"]],
				mag = [[0.0, Vector3(-0.10, -0.30, 0.10)], [1.0, Vector3(-0.10, -0.30, 0.10)]], mag_put = [[0.0, Vector3(-0.5, 0.3, 0.3)], [1.0, Vector3(-0.5, 0.3, 0.3)]]}
		"klip":
			g.jalur = {
				pos = [[0.0, O], [0.13, Vector3(-0.045, 0.030, -0.09)], [0.22, Vector3(-0.045, 0.026, -0.080)], [0.40, Vector3(-0.047, 0.034, -0.092)], [0.52, Vector3(-0.045, 0.030, -0.09)], [0.62, Vector3(-0.045, 0.014, -0.088)], [0.72, Vector3(-0.045, 0.032, -0.09)], [0.91, Vector3(-0.034, 0.026, -0.066)], [1.0, O]],
				put = [[0.0, O], [0.13, Vector3(0.02, 0.10, 0.28)], [0.22, Vector3(0.05, 0.11, 0.33)], [0.40, Vector3(0.0, 0.10, 0.26)], [0.62, Vector3(-0.06, 0.10, 0.30)], [0.72, Vector3(0.0, 0.10, 0.26)], [0.91, Vector3(0.03, 0.09, 0.22)], [1.0, O]],
				# selalu ada satu tangan yang memegang senapan
				ka = [[0.0, "pegang"], [0.01, "pegang"], [0.09, "baut"], [0.19, "baut"], [0.265, "pegang"], [0.775, "pegang"], [0.845, "baut"], [0.935, "baut"], [1.0, "pegang"]],
				ki = [[0.0, "depan"], [0.215, "depan"], [0.335, "klip"], [0.655, "klip"], [0.79, "depan"], [1.0, "depan"]],
				baut_put = [[0.0, 0.0], [0.09, 0.0], [0.13, 1.0], [0.895, 1.0], [0.935, 0.0]],
				baut = [[0.0, 0.0], [0.13, 0.0], [0.18, 1.0, 1], [0.85, 1.0], [0.895, 0.0, 1]],
				mag = [[0.0, Vector3(-0.15, -0.52, 0.14)], [0.33, Vector3(-0.15, -0.52, 0.14)], [0.345, Vector3(-0.15, -0.50, 0.14)], [0.435, Vector3(-0.07, 0.045, 0.03)], [0.495, Vector3(0, 0.010, 0)], [0.51, O, 1], [0.54, O], [0.615, Vector3(0, -0.052, 0), 1], [0.655, Vector3(-0.004, -0.030, 0)], [0.70, Vector3(-0.05, 0.03, 0.03)], [1.0, Vector3(-0.12, -0.2, 0.12)]],
				mag_put = [[0.0, Vector3(-0.3, 0.3, 0.5)], [0.35, Vector3(-0.3, 0.3, 0.5)], [0.435, Vector3(-0.12, 0.12, 0.22)], [0.495, O], [1.0, O]],
			}
			g.bunyi = [[0.10, "baut_buka"], [0.497, "isi_klip"], [0.855, "baut_tutup"]]
			g.tanda = [[0.335, func(): bagian["Magasin"].visible = true], [0.51, func(): _r_kec += Vector3(0, -0.05, 0)], [0.62, func(): _isikan(); _r_kec += Vector3(0, -0.10, 0); Alat.getar(16, 0.3)], [0.67, func(): bagian["Magasin"].visible = false]]
			g.usai = _selesai_isi
		"baut":
			g.jalur = {
				# senjata dinaikkan dan dimiringkan supaya baut dan tangannya terlihat
				pos = [[0.0, O], [0.08, Vector3(0.0, -0.004, 0.006)], [0.30, Vector3(-0.050, 0.040, -0.040)], [0.42, Vector3(-0.052, 0.046, -0.044)], [0.55, Vector3(-0.054, 0.036, -0.020)], [0.62, Vector3(-0.054, 0.042, -0.030)], [0.75, Vector3(-0.050, 0.038, -0.052)], [0.86, Vector3(-0.040, 0.026, -0.036)], [1.0, O]],
				put = [[0.0, O], [0.08, Vector3(0.015, 0.0, -0.03)], [0.30, Vector3(0.05, 0.10, 0.22)], [0.42, Vector3(0.04, 0.11, 0.32)], [0.55, Vector3(0.11, 0.13, 0.29)], [0.62, Vector3(0.09, 0.12, 0.30)], [0.75, Vector3(0.02, 0.10, 0.25)], [0.86, Vector3(0.02, 0.07, 0.11)], [1.0, O]],
				ka = [[0.0, "pegang"], [0.12, "pegang"], [0.30, "baut"], [0.86, "baut"], [1.0, "pegang"]],
				baut_put = [[0.0, 0.0], [0.31, 0.0], [0.42, 1.0], [0.75, 1.0], [0.86, 0.0]],
				baut = [[0.0, 0.0], [0.42, 0.0], [0.54, 1.0, 1], [0.60, 1.0], [0.74, 0.0, 1]],
			}
			g.bunyi = [[0.32, "baut_buka"], [0.61, "baut_tutup"]]
			g.tanda = [[0.54, func():
				if titik.has("Keluar"):
					selongsong.emit(badan.global_transform * Transform3D(Basis.IDENTITY, titik["Keluar"]), data.selongsong)
				_r_kec += Vector3(0, 0, 0.26)], [0.74, func(): _r_kec += Vector3(0, 0, -0.18)]]
		"pompa":
			g.jalur = {
				pos = [[0.0, O], [0.27, Vector3(0, 0.003, -0.004)], [0.48, Vector3(0, -0.010, 0.024)], [0.58, Vector3(0, -0.010, 0.024)], [0.77, Vector3(0, 0.004, -0.008)], [1.0, O]],
				put = [[0.0, O], [0.27, Vector3(-0.01, 0, -0.02)], [0.48, Vector3(0.075, 0.01, 0.07)], [0.58, Vector3(0.080, 0.01, 0.08)], [0.77, Vector3(-0.030, 0, -0.01)], [1.0, O]],
				pompa = [[0.0, 0.0], [0.28, 0.0], [0.48, 1.0, 1], [0.58, 1.0], [0.76, 0.0, 1]],
				baut = [[0.0, 0.0], [0.30, 0.0], [0.48, 1.0, 1], [0.58, 1.0], [0.76, 0.0, 1]],
			}
			g.bunyi = [[0.29, "pompa_mundur"], [0.58, "pompa_maju"]]
			g.tanda = [[0.47, func():
				selongsong.emit(badan.global_transform * Transform3D(Basis.IDENTITY, titik["Keluar"]), "S12")
				_r_kec += Vector3(0, 0, 0.20)], [0.76, func(): _r_kec += Vector3(0, 0, -0.22); ki.tekan_x = 6.0]]
		"lempar":
			g.jalur = {
				turun = [[0.0, 0.0], [1.0, 0.0]],
				# granat di ruang kamera: naik ke depan dada, pin dicabut, ditarik ke belakang telinga, dilempar, tangan terus mengayun
				g_ka = [[0.0, Vector3(0.18, -0.42, -0.30)], [0.17, Vector3(0.062, -0.108, -0.43)], [0.27, Vector3(0.056, -0.094, -0.43)], [0.31, Vector3(0.066, -0.098, -0.425)], [0.40, Vector3(0.105, -0.085, -0.39)], [0.53, Vector3(0.215, 0.000, -0.225)], [0.58, Vector3(0.222, 0.006, -0.205)], [0.665, Vector3(0.085, 0.035, -0.520)], [0.76, Vector3(-0.030, -0.130, -0.520)], [0.86, Vector3(-0.060, -0.290, -0.440)], [1.0, Vector3(-0.060, -0.50, -0.34)]],
				g_put = [[0.0, Vector3(0.6, 0.5, -0.6)], [0.17, Vector3(0.10, 0.34, 0.10)], [0.27, Vector3(0.04, 0.40, 0.16)], [0.31, Vector3(0.10, 0.30, 0.02)], [0.40, Vector3(0.30, 0.18, -0.12)], [0.53, Vector3(0.95, 0.10, -0.42)], [0.58, Vector3(1.00, 0.08, -0.45)], [0.665, Vector3(-0.35, 0.20, 0.05)], [0.76, Vector3(-1.25, 0.45, 0.40)], [1.0, Vector3(-1.3, 0.5, 0.5)]],
				g_ki = [[0.0, Vector3(-0.18, -0.28, 0.06)], [0.10, Vector3(-0.10, -0.10, 0.02)], [0.20, O], [0.268, O], [0.285, Vector3(0.004, 0.0, 0.0)], [0.33, Vector3(-0.075, -0.004, 0.020)], [0.42, Vector3(-0.165, -0.020, 0.005)], [0.57, Vector3(-0.190, -0.015, -0.080)], [0.68, Vector3(-0.200, -0.150, 0.010)], [1.0, Vector3(-0.26, -0.44, 0.06)]],
				g_kiput = [[0.0, Vector3(-0.3, 0.2, -0.5)], [0.20, O], [0.28, O], [0.33, Vector3(0.0, 0.10, 0.45)], [0.42, Vector3(0.10, 0.30, 0.65)], [0.57, Vector3(0.30, 0.2, 0.35)], [1.0, Vector3(-0.3, 0.1, 0.2)]],
			}
			g.bunyi = [[0.28, "pin"], [0.58, "lempar"], [0.655, "tuas_lepas"]]
			g.tanda = [[0.285, func(): _cabut_pin()], [0.655, func():
				if granat_model:
					granat_model.visible = false
				Alat.getar(25, 0.3)
				melempar.emit(_lempar_jenis)]]


func _siapkan_granat(jenis: String) -> void:
	if granat_model:
		granat_model.queue_free()
	granat_model = Bahan.model("senjata", jenis, false, true)
	badan.add_child(granat_model)
	granat_bagian = {}
	for n: MeshInstance3D in granat_model.find_children("*", "MeshInstance3D", true, false):
		granat_bagian[String(n.name)] = n


func _cabut_pin() -> void:
	_pin_lepas = true


var _pin_lepas := false
var _bahan_titik: ShaderMaterial


func _isikan() -> void:
	var k := kini()
	var perlu: int = data.mag - k.isi
	if tak_habis:
		k.isi = data.mag
	else:
		var ambil: int = mini(perlu, k.sedia)
		k.isi += ambil
		k.sedia -= ambil
	berubah.emit()


func _satu_peluru() -> void:
	var k := kini()
	if k.isi < data.mag and (k.sedia > 0 or tak_habis):
		k.isi += 1
		if not tak_habis:
			k.sedia -= 1
	berubah.emit()


func _selesai_isi() -> void:
	_tahan = false
	status = "siap"
	berubah.emit()


# ------------------------------------------------------------------ setiap bingkai

func _process(delta: float) -> void:
	if model == null:
		return
	delta = minf(delta, 0.05)
	_waktu += delta
	_sejak += delta
	_gelisah_t += delta
	_gelisah -= delta
	if _gelisah <= 0.0:
		_gelisah = randf_range(4.0, 8.5)
		_gelisah_t = 0.0
	_jeda = maxf(0.0, _jeda - delta)
	_panas = maxf(0.0, _panas - delta * (1.4 if _sejak > 0.18 else 0.3))
	# kilat
	if _kilat_sisa > 0.0:
		_kilat_sisa -= delta
		if _kilat_sisa <= 0.0:
			for q in kilat:
				q.visible = false
			lampu.visible = false
		else:
			lampu.light_energy *= 0.6
	_coba_tembak()
	var j := _jalankan(delta)
	# bidik
	var mau := 1.0 if bidik and status in ["siap", "baut"] else 0.0
	if status == "baut" and data.teropong > 0.0 and data.tarik == "baut":
		mau = 0.0 if j.has("ka") and _gerak.t > 0.16 and _gerak.t < 0.90 else mau
	t_bidik = move_toward(t_bidik, mau, delta / (0.30 if data.kelas == "jitu" else 0.19))
	var b := smoothstep(0.0, 1.0, t_bidik)
	# slide/baut kembali maju sendiri
	if j.has("baut"):
		_baut = j.baut
	elif _tahan:
		_baut = 1.0
	else:
		_baut = move_toward(_baut, 0.0, delta * 26.0)
	_baut_putar = j.get("baut_put", 0.0)
	# pegas dihitung dengan langkah pendek supaya sama halusnya di HP yang lambat
	var langkah := maxi(1, ceili(delta * 120.0))
	for i in langkah:
		_gerak_pegas(delta / langkah, j)
	_letak(b, j)
	Bahan.kaca(true).set_shader_parameter("bening", b)
	_bahan_titik.set_shader_parameter("nyala", smoothstep(0.35, 0.95, t_bidik))
	_letak_bagian(j)
	_letak_tangan(j, delta)
	_letak_granat(j, delta)
	ka.perbarui(delta)
	ki.perbarui(delta)


func _jalankan(delta: float) -> Dictionary:
	if _gerak.is_empty():
		_turun = move_toward(_turun, 1.0 if status == "mati" else 0.0, delta * 3.0)
		return {}
	var g := _gerak
	var lama: float = g.t
	g.t = minf(1.0, g.t + delta / g.lama)
	for x in g.bunyi:
		if x[0] > lama and x[0] <= g.t or (x[0] == 0.0 and lama == 0.0):
			Suara.main(x[1], -2.0)
	for x in g.tanda:
		if x[0] > lama and x[0] <= g.t:
			x[1].call()
	var h := {}
	for n in g.jalur:
		if n in ["ka", "ki"]:
			h[n] = _antara_jangkar(g.jalur[n], g.t)
		else:
			h[n] = _nilai(g.jalur[n], g.t)
	if h.has("turun"):
		_turun = h.turun
	if g.t >= 1.0:
		if _gerak == g:
			_gerak = {}
		if g.usai.is_valid():
			g.usai.call()
	return h


## Tangan berpindah di antara titik pegangan: [dari, ke, 0..1 menurut waktu].
func _antara_jangkar(j: Array, t: float) -> Array:
	if t <= j[0][0]:
		return [j[0][1], j[0][1], 0.0]
	for i in range(1, j.size()):
		if t <= j[i][0]:
			return [j[i - 1][1], j[i][1], (t - j[i - 1][0]) / maxf(j[i][0] - j[i - 1][0], 0.0001)]
	return [j[-1][1], j[-1][1], 1.0]


func _gerak_pegas(delta: float, j: Dictionary) -> void:
	# senjata mengejar letak yang dijadwalkan: mulai pelan, sedikit melewati, lalu tenang
	var kuat_j := 1.0 - 0.85 * t_bidik if status == "baut" else 1.0      # tetap terbidik saat mengokang
	var mp: Vector3 = j.get("pos", Vector3.ZERO) * kuat_j + Vector3(0.02, -0.34, 0.06) * _turun
	var mr: Vector3 = j.get("put", Vector3.ZERO) * kuat_j + Vector3(-0.75, 0.25, 0.15) * _turun
	if _lompat:
		_lompat = false
		_l_pos = mp
		_l_put = mr
		_l_kpos = Vector3.ZERO
		_l_kput = Vector3.ZERO
	_l_kpos += ((mp - _l_pos) * 620.0 - _l_kpos * 36.0) * delta
	_l_pos += _l_kpos * delta
	_l_kput += ((mr - _l_put) * 480.0 - _l_kput * 29.0) * delta
	_l_put += _l_kput * delta
	# tendangan
	var td: float = 1.0 if data.kelas != "jitu" else 0.8
	_r_kec += (-_r_pos * 260.0 * td - _r_kec * 21.0) * delta
	_r_pos += _r_kec * delta
	_r_kput += (-_r_put * 190.0 * td - _r_kput * 17.0) * delta
	_r_put += _r_kput * delta
	# goyang: senjata tertinggal sedikit saat HP diputar cepat
	var p := Alat.putaran
	var kuat := lerpf(1.0, 0.35, t_bidik)
	var mau := Vector3(clampf(-p.x * 0.050, -0.16, 0.16), clampf(-p.y * 0.055, -0.18, 0.18), clampf(-p.z * 0.040, -0.14, 0.14)) * kuat
	_g_kec += ((mau - _g_put) * 120.0 - _g_kec * 15.0) * delta
	_g_put += _g_kec * delta
	# miring kiri/kanan ikut kemiringan HP
	var m := clampf(Alat.miring(), -0.75, 0.75)
	_miring_kec += ((m - _miring) * 90.0 - _miring_kec * 13.0) * delta
	_miring += _miring_kec * delta


func _letak(b: float, _j: Dictionary) -> void:
	var pinggul: Vector3 = PINGGUL[data.kelas]
	if Simpan.kidal:
		pinggul.x = -pinggul.x
	var tb: Vector3 = titik.get("Bidik", Vector3(0, 0.06, 0))
	var angkat := 0.0
	if PEJERA.has(id):
		angkat = asin(clampf(-((PEJERA[id] as Vector3) - tb).normalized().y, -0.2, 0.2))
	var pos_b := Vector3(0, 0, -MATA[data.kelas]) - Basis(Vector3.RIGHT, angkat) * tb
	var pos := pinggul.lerp(pos_b, b)
	# lengkung halus saat naik ke mata
	pos.y += sin(b * PI) * -0.012
	var napas := lerpf(1.0, 0.12, b)
	pos += Vector3(sin(_waktu * 0.9) * 0.0016, sin(_waktu * 1.8) * 0.0024, 0) * napas
	# ujung laras mengarah ke tengah layar
	var put := Vector3(0.030, 0.085 * (-1.0 if Simpan.kidal else 1.0), 0.0) * (1.0 - b)
	put.x += angkat * b
	put += Vector3(sin(_waktu * 1.8 + 0.6) * 0.0045 + sin(_waktu * 0.53) * 0.0030, sin(_waktu * 0.9) * 0.0035 + sin(_waktu * 0.41 + 2.0) * 0.0030, sin(_waktu * 0.67 + 1.0) * 0.0060) * napas
	var lm := lerpf(1.0, 0.42, b)
	put.z += _miring * 0.42 * lm
	pos.x -= _miring * 0.055 * lm
	pos.y -= absf(_miring) * 0.022 * lm
	put += _g_put
	pos += Vector3(_g_put.y * 0.10, -_g_put.x * 0.08, 0) * (1.0 - b * 0.8)
	pos += _l_pos
	put += _l_put
	# bahu dan pergelangan ikut berputar sebentar saat senjata dinaikkan ke mata
	put += Vector3(0.0, 0.02, 0.055) * sin(b * PI)
	pangkal.transform = Transform3D(Basis.from_euler(put), pos)
	badan.transform = Transform3D(Basis.from_euler(Vector3(_r_put.x, _r_put.y, _r_put.z) * 0.11), Vector3(_r_pos.x, _r_pos.y, _r_pos.z) * 0.30)


func _letak_bagian(j: Dictionary) -> void:
	if bagian.has("Baut"):
		var jauh: float = {"pistol": 0.042, "jitu": 0.092 if data.tarik == "baut" else 0.075, "shotgun": 0.078}.get(data.kelas, 0.052)
		var t: Transform3D = diam["Baut"]
		t.origin.z += _baut * jauh
		if _baut_putar > 0.0:
			t.basis = Basis(Vector3.BACK, _baut_putar * 1.10) * t.basis
		bagian["Baut"].transform = t
	if bagian.has("Tuas") and data.kelas != "pistol":
		var t2: Transform3D = diam["Tuas"]
		t2.origin.z += j.get("tuas", 0.0) * 0.062
		bagian["Tuas"].transform = t2
	if bagian.has("Pompa"):
		var t3: Transform3D = diam["Pompa"]
		t3.origin.z += j.get("pompa", 0.0) * 0.085
		bagian["Pompa"].transform = t3
	if bagian.has("Palu"):
		var t4: Transform3D = diam["Palu"]
		t4.basis = Basis(Vector3.RIGHT, 0.55 * minf(1.0, _baut * 2.0)) * t4.basis
		bagian["Palu"].transform = t4
	if bagian.has("Pelatuk"):
		var t5: Transform3D = diam["Pelatuk"]
		t5.basis = Basis(Vector3.RIGHT, -0.22 if tekan and status == "siap" else 0.0) * t5.basis
		bagian["Pelatuk"].transform = t5
	if bagian.has("Magasin"):
		var t6: Transform3D = diam["Magasin"]
		if j.has("mag"):
			# berputar di titik tengahnya (di dalam genggaman); magasin AK diungkit di kait depannya
			var g := Transform3D(Basis.IDENTITY, j.mag + _pusat_mag) * Transform3D(Basis.from_euler(j.get("mag_put", Vector3.ZERO)), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -_pusat_mag)
			if j.has("ungkit"):
				g = g * Transform3D(Basis.IDENTITY, _engsel) * Transform3D(Basis(Vector3.RIGHT, j.ungkit), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -_engsel)
			t6 = g * t6
		bagian["Magasin"].transform = t6


# ------------------------------------------------------------------ tangan

## Pindahnya sebuah bagian senjata dari letak diamnya, di ruang senjata.
func _geser(n: String) -> Transform3D:
	return _dalam_model(bagian[n]) * (_diam_m[n] as Transform3D).affine_inverse()


## Letak tangan dan lekuk jari untuk setiap pegangan, di ruang senjata.
func _jangkar(nama: String) -> Array:
	match nama:
		"pegang":
			var a: Array = _pegangan["pegang"]
			var jari: PackedFloat32Array = a[1]
			if tekan and status == "siap":
				jari = Tangan.telunjuk(jari, _pegangan["tekan"][1])
			elif status != "siap" or (_sejak > 2.6 and t_bidik < 0.3):
				jari = Tangan.telunjuk(jari, _pegangan["siaga"][1])
			return [a[0], jari]
		"depan":
			if bagian.has("Pompa"):
				return [_geser("Pompa") * (_pegangan["depan"][0] as Transform3D), _pegangan["depan"][1]]
			return _pegangan["depan"]
		"mag", "peluru", "klip", "dorong":
			return [_geser("Magasin") * (_pegangan[nama][0] as Transform3D), _pegangan[nama][1]]
		"tuas":
			return [_geser("Tuas" if bagian.has("Tuas") else "Baut") * (_pegangan["tuas"][0] as Transform3D), _pegangan["tuas"][1]]
		"slide":
			return [_geser("Baut") * (_pegangan["slide"][0] as Transform3D), _pegangan["slide"][1]]
		"baut":
			# bola bolt: tangan ikut bergeser, tetapi hanya setengah ikut berputar
			var c0: Array = Genggaman.D[id]._bola["baut0"]
			var bola := _geser("Baut") * Vector3(c0[0], c0[1], c0[2])
			var h: Transform3D = (_pegangan["baut0"][0] as Transform3D).interpolate_with(_pegangan["baut1"][0], _baut_putar)
			h.origin += bola
			return [h, Tangan.campur(_pegangan["baut0"][1], _pegangan["baut1"][1], _baut_putar)]
		"kantong":
			# saku magasin di rompi, tetap di tempatnya walau senjata diputar
			var k := Tangan.arah(Vector3(-0.17, -0.50, -0.20), Vector3(0.30, -0.70, -0.60), Vector3(0.90, 0.10, 0.10))
			return [(pangkal.transform * badan.transform).affine_inverse() * k, PackedFloat32Array(Tangan.RILEKS)]
	return [Transform3D.IDENTITY, PackedFloat32Array(Tangan.RILEKS)]


func _letak_tangan(j: Dictionary, delta: float) -> void:
	if status == "lempar" and _gerak.get("nama", "") == "lempar":
		return
	ka.bebas = 0.0
	_pasang_tangan(ka, j.get("ka", ["pegang", "pegang", 0.0]), j, delta)
	_pasang_tangan(ki, j.get("ki", ["depan", "depan", 0.0]), j, delta)


static func _sentak(u: float) -> float:
	return u * u * u * (10.0 + u * (6.0 * u - 15.0))


## Tangan berpindah pegangan seperti orang: jari membuka, tangan lepas searah punggungnya, melengkung,
## jari bersiap, lalu telapak menempel dan jari menutup satu per satu.
func _pasang_tangan(t: Tangan, x: Array, j: Dictionary, delta: float) -> void:
	var a := _jangkar(x[0])
	var u: float = x[2]
	var letak: Transform3D = a[0]
	var jari: PackedFloat32Array = a[1]
	var cepat := 1.0
	if x[0] != x[1] and u > 0.0:
		var b := _jangkar(x[1])
		var ta: Transform3D = a[0]
		var tb: Transform3D = b[0]
		var s := _sentak(u)
		var jauh := ta.origin.distance_to(tb.origin)
		var lepas := minf(0.036, 0.014 + jauh * 0.09)
		var q := ta.basis.get_rotation_quaternion().slerp(tb.basis.get_rotation_quaternion(), _sentak(clampf(u * 1.15 - 0.03, 0.0, 1.0)))
		var o := ta.origin.lerp(tb.origin, s)
		o += ta.basis.z * lepas * pow(sin(PI * minf(u / 0.62, 1.0)), 2.0)
		o += tb.basis.z * lepas * 1.15 * pow(sin(PI * minf((1.0 - u) / 0.62, 1.0)), 2.0)
		o += _lengkung(t, x[0], x[1]) * (sin(PI * s) * jauh * 0.20)
		letak = Transform3D(Basis(q), o)
		var lebar := PackedFloat32Array(Tangan.LEBAR)
		if u < 0.34:
			jari = Tangan.campur(lebar, a[1], 0.15)
		elif u < 0.76:
			jari = Tangan.campur(lebar, b[1], 0.42)
		else:
			jari = b[1]
		cepat = 1.15
	t.transform = letak
	jari = _bumbu(t, jari, j, x)
	t.tuju(jari, cepat)
	if not t.kiri:
		t.gesit(0, 2.6 if tekan or _sejak < 0.25 else 0.55)
		if j.has("jempol"):
			t.gesit(4, 1.6)
	var ke_kamera := pangkal.transform * badan.transform
	var n := 1 if t.kiri else 0
	var titik_siku: Vector3 = SIKU_KAMERA[n].lerp(ke_kamera * SIKU_SENJATA[n], 0.5)
	if Simpan.kidal:
		titik_siku.x -= 0.12
	t.siku(titik_siku, ke_kamera, delta)


## Arah lengkung perjalanan tangan supaya tidak menembus senjata.
func _lengkung(t: Tangan, dari: String, ke: String) -> Vector3:
	if not t.kiri:
		return Vector3(0.75, 0.55, 0.35)
	if "slide" in [dari, ke] or "klip" in [dari, ke]:
		return Vector3(-0.9, 0.35, 0.1)
	if "tuas" in [dari, ke]:
		return Vector3(-1.0, 0.25, 0.1) if _pegangan["tuas"][0].origin.y > -0.02 else Vector3(-0.35, -0.9, 0.0)
	return Vector3(-0.75, -0.65, 0.0)


## Gerakan kecil di atas pose: jempol menekan pelepas magasin, dan jari sesekali membetulkan pegangan.
func _bumbu(t: Tangan, p: PackedFloat32Array, j: Dictionary, x: Array) -> PackedFloat32Array:
	var h := p
	if not t.kiri and j.get("jempol", 0.0) > 0.0:
		h = p.duplicate()
		h[16] += 12.0 * j.jempol
		h[18] -= 8.0 * j.jempol
		h[19] += 14.0 * j.jempol
		h[20] += 10.0 * j.jempol
	if _gelisah_t < 1.3 and x[0] == x[1] and status == "siap" and _sejak > 0.8:
		h = h.duplicate()
		for f in 4:
			if f == 0 and not t.kiri:
				continue
			# gelombang dari kelingking ke telunjuk; tangan kanan menyusul
			var w := (_gelisah_t - (0.42 if not t.kiri else 0.0) - (3 - f) * 0.075) / 0.36
			if w > 0.0 and w < 1.0:
				var k := pow(sin(PI * w), 2.0) * (15.0 if t.kiri else 9.0)
				h[f * 4] -= k
				h[f * 4 + 1] -= k * 0.5
		var w2 := (_gelisah_t - 0.30) / 0.45
		if w2 > 0.0 and w2 < 1.0:
			h[18] -= pow(sin(PI * w2), 2.0) * 9.0
			h[16] -= pow(sin(PI * w2), 2.0) * 5.0
	return h


func _letak_granat(j: Dictionary, delta: float) -> void:
	if granat_model == null or not j.has("g_ka"):
		_pin_lepas = false if status != "lempar" else _pin_lepas
		return
	# gerak lempar memakai ruang kamera, jadi letak senjata dibatalkan dulu
	var senjata_ke_kamera := pangkal.transform * badan.transform
	var balik := senjata_ke_kamera.affine_inverse()
	var tg := Transform3D(Basis.from_euler(j.g_put), j.g_ka)
	var t: float = _gerak.get("t", 1.0)
	granat_model.transform = balik * tg
	var bola := Tangan.pegangan(_lempar_jenis, "bola")
	ka.transform = balik * tg * (bola[0] as Transform3D)
	if t < 0.645:
		ka.tuju(bola[1], 1.0)
	elif t < 0.80:
		ka.tuju(PackedFloat32Array(Tangan.LURUS), 2.6)
	else:
		ka.tuju(PackedFloat32Array(Tangan.RILEKS), 0.6)
	ka.bebas = smoothstep(0.645, 0.70, t)
	ka.siku(Vector3(0.36, -0.40, -0.02).lerp(j.g_ka + Vector3(0.20, -0.30, 0.30), 0.45), senjata_ke_kamera, delta)
	var pin := Tangan.pegangan(_lempar_jenis, "pin")
	if not _pin_lepas:
		_tg_cabut = tg
	var tk := Transform3D(Basis.IDENTITY, j.g_ki) * _tg_cabut * (pin[0] as Transform3D) * Transform3D(Basis.from_euler(j.g_kiput), Vector3.ZERO)
	ki.transform = balik * tk
	if t < 0.13:
		ki.tuju(Tangan.campur(PackedFloat32Array(Tangan.LEBAR), pin[1], 0.35), 1.0)
	elif t < 0.44:
		ki.tuju(pin[1], 1.3)
	else:
		ki.tuju(PackedFloat32Array(Tangan.RILEKS), 0.6)
	ki.siku(Vector3(-0.32, -0.50, 0.04), senjata_ke_kamera, delta)
	if granat_bagian.has("Pin"):
		var n: Node3D = granat_bagian["Pin"]
		if not _pin_diam.has(n):
			_pin_diam = {n: n.transform}
		if _pin_lepas:
			# pin terbawa jari sampai tangan kiri membuka
			n.transform = tg.affine_inverse() * tk * (pin[0] as Transform3D).affine_inverse() * (_pin_diam[n] as Transform3D)
			n.visible = t < 0.46


var _pin_diam := {}


## Arah laras di dunia, untuk asal garis peluru.
func moncong_dunia() -> Vector3:
	return badan.global_transform * (titik.get("Moncong", Vector3(0, 0, -0.5)) as Vector3)
