class_name Permainan
extends Node
## Dasar bersama untuk Latihan dan pertandingan: senjata, tombol, darah, dan granat yang terbang.

signal selesai(ke: String)

const TARIK := 9.8
const LEMPAR := 10.5               ## kecepatan lempar (meter/detik)

var dunia: Dunia
var hud: Hud
var lapis: CanvasLayer
var menu: Control
var atur: AturTombol
var darah := Data.DARAH_PENUH
var hidup := true
var jeda := false
var terbang: Array = []            ## granat di udara: {n, pos, kec, putar, jenis, sisa, milik, pantul}
var tembakan := 0
var kena := 0
var panorama: Texture2D


func _ready() -> void:
	dunia = Dunia.new()
	dunia.panorama = panorama
	add_child(dunia)
	lapis = CanvasLayer.new()
	lapis.layer = 2
	add_child(lapis)
	hud = Hud.new()
	hud.dunia = dunia
	lapis.add_child(hud)
	hud.ditekan.connect(_ditekan)
	hud.dilepas.connect(_dilepas)
	dunia.senjata.menembak.connect(_menembak)
	dunia.senjata.menembak.connect(func(_id: String, _butir: Array): Alat.kedip_senter())
	dunia.senjata.melempar.connect(_melempar)
	dunia.senjata.terobati.connect(_terobati)
	dunia.senjata.bekali(Simpan.utama, Simpan.pistol)
	dunia.efek.panaskan()
	dunia.gelap_mau = 1.0
	get_tree().create_timer(0.35).timeout.connect(func(): dunia.gelap_mau = 0.0)
	Suara.musik(false)
	Suara.angin(true)
	_mulai()
	Mutu.main(true)


func _mulai() -> void:
	pass


func _exit_tree() -> void:
	Mutu.main(false)
	Suara.bersih()


# ------------------------------------------------------------------ tombol

func _ditekan(k: String) -> void:
	var s := dunia.senjata
	match k:
		"tembak":
			s.tembak(true)
		"bidik":
			s.ganti_bidik()
		"isi":
			s.isi_ulang()
		"ganti":
			s.ganti()
		"granat", "kilat", "asap":
			s.lempar(k)
		"obat":
			if darah < Data.DARAH_PENUH and s.pakai_obat():
				_mulai_obat()
		"jeda":
			buka_jeda()


func _dilepas(k: String) -> void:
	if k == "tembak":
		dunia.senjata.tembak(false)


func _mulai_obat() -> void:
	pass


# ------------------------------------------------------------------ granat

func _melempar(jenis: String) -> void:
	var b := dunia.kamera.global_basis
	var pos := dunia.kamera.global_position + b * Vector3(0.10, -0.05, -0.45)
	var kec := (-b.z * LEMPAR + Vector3.UP * 2.6)
	terbangkan(jenis, pos, kec, 0, Data.GRANAT[jenis].sumbu)
	_granat_dilempar(jenis, pos, kec)


func _granat_dilempar(_jenis: String, _pos: Vector3, _kec: Vector3) -> void:
	pass


func terbangkan(jenis: String, pos: Vector3, kec: Vector3, milik: int, sisa: float) -> void:
	var n := Bahan.model("senjata", jenis, true)
	dunia.add_child(n)
	for g: Node3D in n.find_children("Pin*", "", true, false):
		g.visible = false
	n.global_position = pos
	terbang.append({n = n, pos = pos, kec = kec, putar = Vector3(randf_range(4, 9), randf_range(-2, 2), randf_range(-3, 3)), jenis = jenis, sisa = sisa, milik = milik, pantul = 0})


func _granat_jalan(delta: float) -> void:
	var i := 0
	while i < terbang.size():
		var g: Dictionary = terbang[i]
		g.sisa -= delta
		g.kec.y -= TARIK * delta
		g.pos += g.kec * delta
		if g.pos.y < Efek.LANTAI + 0.04 and g.kec.y < 0.0:
			g.pos.y = Efek.LANTAI + 0.04
			if g.kec.y < -0.8:
				Suara.di("pantul", g.pos, -1.0)
			g.kec = Vector3(g.kec.x * 0.52, -g.kec.y * 0.34, g.kec.z * 0.52)
			g.putar *= 0.55
			g.pantul += 1
		var n: Node3D = g.n
		n.global_position = g.pos
		n.rotate_x(g.putar.x * delta)
		n.rotate_y(g.putar.y * delta)
		n.rotate_z(g.putar.z * delta)
		if g.sisa <= 0.0:
			n.queue_free()
			terbang.remove_at(i)
			_ledakkan(g)
			continue
		i += 1


func _ledakkan(g: Dictionary) -> void:
	match g.jenis:
		"granat":
			dunia.efek.ledakan(g.pos)
			if g.pos.length() < 4.0:
				Suara.tulikan(clampf(1.0 - g.pos.length() / 4.0, 0.1, 0.7))
		"kilat":
			dunia.efek.kilat(g.pos)
			dunia.silaukan(kuat_kilat(g.pos))
		"asap":
			dunia.efek.asap(g.pos, Data.GRANAT.asap.lama)
	_granat_meledak(g)


func _granat_meledak(_g: Dictionary) -> void:
	pass


## Kilat paling kuat kalau dilihat langsung dan dekat.
func kuat_kilat(pos: Vector3) -> float:
	var d := pos - dunia.kamera.global_position
	var jauh := clampf(1.0 - (d.length() - 2.0) / (Data.GRANAT.kilat.jari - 2.0), 0.0, 1.0)
	var lihat := dunia.arah_bidik().dot(d.normalized())
	return jauh * lerpf(0.22, 1.0, smoothstep(0.15, 0.75, lihat))


# ------------------------------------------------------------------ tembakan

func _menembak(_id: String, _butir: Array) -> void:
	pass


## Garis peluru yang meleset: berakhir jauh di depan dengan percikan debu.
func meleset(d: Vector3, jauh := 0.0) -> Vector3:
	var asal := dunia.kamera.global_position
	var j := jauh if jauh > 0.0 else randf_range(18.0, 34.0)
	if d.y < -0.04:
		j = minf(j, (Efek.LANTAI - asal.y) / d.y)
	return asal + d * j


func _terobati() -> void:
	pass


## Pemain terkena: arah = dari mana datangnya.
func terluka(jumlah: int, arah: Vector3) -> void:
	darah = maxi(0, darah - jumlah)
	hud.terluka(arah)
	dunia.luka = clampf(dunia.luka + 0.35 + jumlah / 60.0, 0.0, 1.0)
	dunia.guncang(0.35 + jumlah / 70.0)
	Suara.main("luka", -2.0)
	Alat.getar(60 + jumlah, 0.9)


# ------------------------------------------------------------------ setiap bingkai

func _process(delta: float) -> void:
	_granat_jalan(delta)
	hud.darah = darah
	dunia.darah_isi = float(darah) / Data.DARAH_PENUH if hidup else 1.0
	Suara.jantung(hidup and darah <= 30)
	hud.obat_t = -1.0
	if dunia.senjata.status == "obat" and dunia.senjata._gerak.get("nama", "") == "tunggu":
		hud.obat_t = dunia.senjata._gerak.t
	_jalan(delta)


func _jalan(_delta: float) -> void:
	pass


# ------------------------------------------------------------------ jeda dan hasil

func buka_jeda() -> void:
	if menu:
		return
	hud.lepas_semua()
	_saat_jeda(true)
	menu = _tirai()
	menu.set_meta("jeda", true)
	var k: VBoxContainer = menu.get_meta("kolom")
	k.add_child(Ui.teks(Kata.k("jeda"), 44, Ui.TEKS, 800, true))
	k.add_child(Ui.celah(0, 10))
	var b := Ui.tombol(Kata.k("lanjut"), true)
	b.pressed.connect(tutup_jeda)
	k.add_child(b)
	_isi_jeda(k)
	var a := Ui.tombol(Kata.k("tata"))
	a.pressed.connect(_atur_tombol)
	k.add_child(a)
	var c := Ui.tombol(Kata.k("keluar"))
	c.set_meta("mundur", true)
	c.pressed.connect(func(): selesai.emit("menu"))
	k.add_child(c)


## Mengatur tombol langsung di atas permainan, lalu kembali ke layar jeda.
func _atur_tombol() -> void:
	if atur:
		return
	menu.visible = false
	hud.visible = false
	atur = AturTombol.new()
	atur.process_mode = Node.PROCESS_MODE_ALWAYS
	atur.selesai.connect(func():
		atur.queue_free()
		atur = null
		hud.visible = true
		hud.muat_tata()
		if menu:
			menu.visible = true)
	lapis.add_child(atur)


func _isi_jeda(_k: VBoxContainer) -> void:
	pass


func _saat_jeda(_nyala: bool) -> void:
	pass


func tutup_jeda() -> void:
	if menu:
		menu.queue_free()
		menu = null
	_saat_jeda(false)


## Layar gelap dengan satu kolom di tengah.
func _tirai(lebar := 460.0) -> Control:
	var c := ColorRect.new()
	c.color = Color(0.03, 0.035, 0.033, 0.78)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.process_mode = Node.PROCESS_MODE_ALWAYS
	lapis.add_child(c)
	var t := CenterContainer.new()
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(t)
	var k := Ui.kolom(14)
	k.custom_minimum_size = Vector2(lebar, 0)
	t.add_child(k)
	c.set_meta("kolom", k)
	return c


func _notification(apa: int) -> void:
	if apa == NOTIFICATION_WM_GO_BACK_REQUEST:
		if atur:
			atur.batal()
		elif menu and menu.has_meta("jeda"):
			tutup_jeda()
		elif menu == null:
			buka_jeda()
	elif apa == NOTIFICATION_APPLICATION_PAUSED and menu == null and hud:
		buka_jeda()
