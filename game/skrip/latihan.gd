class_name Latihan
extends Permainan
## Latihan sendirian: gelombang drone. Hanya di mode ini drone muncul.

var gelombang := 0
var skor := 0
var jatuh := 0
var drone: Array[Drone] = []
var peluru: Array = []             ## peluru drone di udara: {pos, arah, laju, rusak, jejak, lewat}
var roket: Array = []              ## {n, pos, arah, umur, darah, ekor}
var tunggu := 3.2
var usai := false
var _petunjuk := false


func _mulai() -> void:
	dunia.senjata.tak_habis = true
	hud.beri_pesan(Kata.k("latihan"), Kata.k("cari_drone"), 3.0)


func susunan(n: int) -> Array:
	match n:
		1: return ["pengintai", "pengintai"]
		2: return ["pengintai", "pengintai", "penyerang"]
		3: return ["pengintai", "pengintai", "pengintai", "penyerang"]
		4: return ["pengintai", "pengintai", "penyerang", "penyerang"]
		5: return ["bos", "pengintai"]
	var a: Array = []
	if n % 5 == 0:
		a.append("bos")
		for i in mini(4, n / 5):
			a.append("penyerang")
		return a
	for i in mini(4, 1 + n / 3):
		a.append("penyerang")
	for i in mini(4, 2 + n / 4):
		a.append("pengintai")
	return a


func _datang() -> void:
	gelombang += 1
	var bos := gelombang % 5 == 0
	hud.beri_pesan(Kata.k("bos") if bos else Kata.k("gelombang", gelombang), Kata.k("miring") if gelombang == 1 else "", 2.4)
	Suara.main("peluit" if not bos else "hitung", -4.0)
	var depan := atan2(dunia.arah_bidik().x, -dunia.arah_bidik().z)
	var s := susunan(gelombang)
	for i in s.size():
		var x := Drone.baru(s[i], 1.0 + maxf(0, gelombang - 5) * 0.06)
		dunia.add_child(x)
		x.sudut = depan + (0.0 if i == 0 else randf_range(-1.0, 1.0) * minf(PI, 0.7 + gelombang * 0.35))
		x.pilih_tuju()
		x.global_position = x.tuju * 2.6 + Vector3(0, 7, 0)
		x.menembak.connect(_drone_tembak)
		x.roket.connect(_drone_roket)
		x.jatuh.connect(_drone_jatuh)
		x.hancur.connect(_drone_hancur)
		drone.append(x)


func _drone_jatuh(x: Drone) -> void:
	drone.erase(x)
	jatuh += 1
	Simpan.jumlah.drone += 1
	skor += x.d.poin
	hud.beri_kabar("+%d" % x.d.poin, Ui.AKSEN)
	if drone.is_empty() and not usai:
		skor += 50 * gelombang
		tunggu = 4.0
		hud.beri_pesan(Kata.k("bersih"), "+%d" % (50 * gelombang), 2.0)
		for g in Data.URUTAN_GRANAT:
			dunia.senjata.granat[g] = mini(Data.GRANAT[g].jumlah, dunia.senjata.granat[g] + 1)
		if gelombang % 2 == 0:
			dunia.senjata.obat = mini(Data.OBAT.jumlah, dunia.senjata.obat + 1)


func _drone_hancur(pos: Vector3, x: Drone) -> void:
	dunia.efek.ledakan(pos, 1.0 if x.jenis == "bos" else 0.5)


func _drone_tembak(dari: Vector3, arah: Vector3, rusak: int, laju: float) -> void:
	peluru.append({pos = dari, asal = dari, arah = arah, laju = laju, rusak = rusak, lewat = false})
	dunia.efek.jejak(dari, dari + arah * 40.0, 3.2, 0.030, laju, Color(1.0, 0.36, 0.16))
	Suara.di("meriam", dari, -5.0, randf_range(1.1, 1.3))


func _drone_roket(dari: Vector3, arah: Vector3) -> void:
	var n := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = 0.045
	c.height = 0.42
	c.radial_segments = 10
	n.mesh = c
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.20, 0.21, 0.19)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	n.material_override = m
	dunia.add_child(n)
	var api := MeshInstance3D.new()
	api.mesh = Bahan.ukuran_mesh(0.55)
	var ma := StandardMaterial3D.new()
	ma.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ma.albedo_texture = load("res://aset/efek/cahaya.png")
	ma.albedo_color = Color(1.0, 0.62, 0.25)
	ma.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ma.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ma.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	api.material_override = ma
	api.position = Vector3(0, -0.22, 0)
	n.add_child(api)
	var e := dunia.efek.asap_ekor()
	dunia.add_child(e)
	e.emitting = true
	Suara.di("roket", dari, 3.0)
	roket.append({n = n, pos = dari, arah = arah, umur = 0.0, darah = 30, ekor = e})
	hud.beri_pesan("!", "", 0.6)


func _buang_roket(r: Dictionary) -> void:
	r.n.queue_free()
	var e: GPUParticles3D = r.ekor
	e.emitting = false
	get_tree().create_timer(2.0).timeout.connect(e.queue_free)
	roket.erase(r)


# ------------------------------------------------------------------ tembakan pemain

func _menembak(id: String, butir: Array) -> void:
	tembakan += 1
	var asal := dunia.kamera.global_position
	var laras := dunia.moncong()
	var longgar := lerpf(0.017, 0.010, dunia.senjata.t_bidik) / maxf(1.0, dunia.zoom_lihat * 0.6)
	var per := {}
	var ada_kena := false
	for i in butir.size():
		var d := dunia.arah_tembak(butir[i])
		var dekat := {}
		var siapa: Drone = null
		for x in drone:
			var h := x.kena_garis(asal, d, longgar)
			if not h.is_empty() and (dekat.is_empty() or h.jarak < dekat.jarak):
				dekat = h
				siapa = x
		var kena_roket := false
		for r in roket.duplicate():
			var t: float = (r.pos - asal).dot(d)
			if t > 0.5 and (asal + d * t).distance_to(r.pos) < maxf(0.22, t * 0.02):
				r.darah -= Data.SENJATA[id].rusak
				kena_roket = true
				if r.darah <= 0:
					dunia.efek.ledakan(r.pos, 0.5)
					skor += 50
					_buang_roket(r)
		if siapa:
			ada_kena = true
			dunia.efek.jejak(laras, dekat.titik, 2.6)
			dunia.efek.kena_benda(dekat.titik, (asal - dekat.titik).normalized(), true)
			if not per.has(siapa):
				per[siapa] = {n = 0, kepala = false, jarak = dekat.jarak}
			per[siapa].n += 1
			per[siapa].kepala = per[siapa].kepala or dekat.bagian == "kepala"
		else:
			var u := meleset(d)
			dunia.efek.jejak(laras, u, 2.2)
			if i < 3 and not kena_roket and d.y < 0.25:
				dunia.efek.kena_benda(u, -d, false)
			ada_kena = ada_kena or kena_roket
	if ada_kena:
		kena += 1
	for x: Drone in per:
		var h: Dictionary = per[x]
		var mati := x.luka(Data.kerusakan(id, "kepala" if h.kepala else "badan", h.jarak, h.n))
		hud.kena(3 if mati else (2 if h.kepala else 1))
		Suara.main("kena_mati" if mati else ("kena_kepala" if h.kepala else "kena"), -5.0)


func _granat_meledak(g: Dictionary) -> void:
	if g.jenis == "granat":
		for x: Drone in drone.duplicate():
			var j: float = x.global_position.distance_to(g.pos + Vector3(0, 1, 0))
			var r := Data.kerusakan_granat("granat", j * 0.8)
			if r > 0:
				var mati := x.luka(r * 2)
				hud.kena(3 if mati else 1)
				Suara.main("kena_mati" if mati else "kena", -5.0)
		var k := Data.kerusakan_granat("granat", g.pos.length())
		if k > 0 and hidup:
			_kena_pemain(k / 2, g.pos.normalized())
	elif g.jenis == "kilat":
		for x in drone:
			if x.global_position.distance_to(g.pos) < 11.0:
				x._status = "terbang"
				x._laser.visible = false
				x._hitung = randf_range(4.0, 5.5)


func _terobati() -> void:
	darah = mini(Data.DARAH_PENUH, darah + Data.OBAT.pulih)


func _kena_pemain(r: int, arah: Vector3) -> void:
	if not hidup or usai:
		return
	terluka(r, arah)
	if darah <= 0:
		_gugur()


func _gugur() -> void:
	hidup = false
	usai = true
	hud.lepas_semua()
	dunia.senjata.gugur()
	hud.gugur = true
	dunia.gelap_mau = 0.55
	Suara.main("kalah", -4.0)
	for x in drone:
		x.tenang = true
		x._laser.visible = false
	get_tree().create_timer(2.0).timeout.connect(_hasil)


func _hasil() -> void:
	if menu:
		menu.queue_free()
	hud.visible = false
	var baru: bool = skor > Simpan.rekor.skor
	Simpan.rekor.skor = maxi(skor, Simpan.rekor.skor)
	Simpan.rekor.gelombang = maxi(gelombang, Simpan.rekor.gelombang)
	Simpan.tulis()
	menu = _tirai(560)
	var k: VBoxContainer = menu.get_meta("kolom")
	k.add_child(Ui.teks(Kata.k("rekor") if baru else Kata.k("hasil"), 44, Ui.AKSEN if baru else Ui.TEKS, 800, true))
	k.add_child(Ui.teks(str(skor), 92, Ui.TEKS, 800, true))
	for x in [["gelombang_", Kata.k("gelombang", gelombang).capitalize()], ["jatuh", str(jatuh)], ["akurasi", "%d%%" % (roundi(100.0 * kena / tembakan) if tembakan > 0 else 0)], ["terbaik", str(Simpan.rekor.skor)]]:
		if x[0] == "gelombang_":
			k.add_child(Ui.teks(x[1], 26, Ui.REDUP, 600, true))
			continue
		var h := Ui.baris()
		h.add_child(Ui.teks(Kata.k(x[0]), 25, Ui.REDUP))
		h.add_child(Ui.celah())
		h.add_child(Ui.teks(x[1], 25, Ui.TEKS, 700))
		k.add_child(h)
	k.add_child(Ui.celah(0, 8))
	var h2 := Ui.baris(14)
	var a := Ui.tombol(Kata.k("ke_menu"))
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a.pressed.connect(func(): selesai.emit("menu"))
	var b := Ui.tombol(Kata.k("ulang"), true)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func(): selesai.emit("latihan"))
	h2.add_child(a)
	h2.add_child(b)
	k.add_child(h2)


func _saat_jeda(nyala: bool) -> void:
	jeda = nyala
	get_tree().paused = nyala


func _exit_tree() -> void:
	get_tree().paused = false
	super()


func _jalan(delta: float) -> void:
	hud.atas = str(gelombang) if gelombang > 0 else ""
	hud.atas_kiri = str(skor)
	hud.atas_kanan = ""
	var mata := dunia.kamera.global_position
	if not usai:
		if drone.is_empty():
			tunggu -= delta
			if tunggu <= 0.0:
				_datang()
	hud.tanda = []
	hud.sasaran = 0
	for x in drone:
		x.mata = mata
		var d := (x.global_position - mata).normalized()
		hud.tanda.append({arah = d, warna = Ui.MERAH if x._status != "terbang" else Ui.AKSEN, teks = "", tepi = true})
		if not x.kena_garis(mata, dunia.arah_bidik(), 0.012).is_empty():
			hud.sasaran = 1
	# peluru drone: kena hanya kalau lewat di dekat kepala saat ini, jadi bisa dihindari
	for p in peluru.duplicate():
		var lama: Vector3 = p.pos
		p.pos += p.arah * p.laju * delta
		var a: float = (mata - lama).dot(p.arah)
		if a <= p.laju * delta and not p.lewat:
			p.lewat = true
			var j: float = (lama + p.arah * a).distance_to(mata)
			if j < 0.21:
				_kena_pemain(p.rusak, -p.arah)
				peluru.erase(p)
				continue
			elif j < 1.3 and hidup:
				Suara.main("peluru_lewat", -4.0 - j * 5.0)
		if p.pos.distance_to(p.asal) > 44.0:
			peluru.erase(p)
	for r in roket.duplicate():
		r.umur += delta
		r.arah = r.arah.slerp((mata - r.pos).normalized(), minf(1.0, delta * 0.8)).normalized()
		r.pos += r.arah * 6.5 * delta
		var n: Node3D = r.n
		n.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, r.arah)), r.pos)
		r.ekor.global_position = r.pos
		hud.tanda.append({arah = (r.pos - mata).normalized(), warna = Ui.MERAH, teks = "", tepi = true})
		if r.pos.distance_to(mata) < 0.9 or r.umur > 8.0:
			var ar: Vector3 = (r.pos - mata).normalized()
			dunia.efek.ledakan(r.pos + ar * 1.5, 0.5)
			_kena_pemain(34, ar)
			_buang_roket(r)
