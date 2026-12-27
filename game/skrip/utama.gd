extends Node
## Pintu masuk: berpindah antara menu, Latihan, dan pertandingan.

var suasana: Suasana
var panggung: Panggung
var layar: LayarMenu
var permainan: Permainan
var tempat: Texture2D            ## tempat tiruan untuk uji di komputer
var _tirai: ColorRect
var _mau := ""


func _ready() -> void:
	get_tree().auto_accept_quit = true
	get_tree().quit_on_go_back = false
	Engine.max_fps = 60
	suasana = Suasana.new()
	add_child(suasana)
	layar = LayarMenu.new()
	layar.main_latihan.connect(func(): minta("latihan"))
	layar.sudah_aman.connect(func():
		Simpan.sudah_aman = true
		_lanjut())
	layar.minta_izin.connect(func(): Alat.minta_izin())
	add_child(layar)
	var c := CanvasLayer.new()
	c.layer = 20
	add_child(c)
	_tirai = ColorRect.new()
	_tirai.color = Color(0, 0, 0, 0)
	_tirai.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tirai.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_tirai)
	Alat.izin.connect(func(b: bool):
		if _mau == "":
			return
		if b:
			_lanjut()
		else:
			layar.izin_ditolak())
	Alat.kamera_gagal.connect(func(s: String):
		push_warning("kamera: " + s)
		if permainan:
			ke_menu("menu")
			layar.beri_pesan("Camera: " + s))
	Jaringan.mulai_main.connect(func(): minta("tanding"))
	ke_menu("menu")
	if not Array(OS.get_cmdline_user_args()).any(func(a: String): return a.begins_with("uji=") and a != "uji=pembuka"):
		add_child(Pembuka.new())
	for a in OS.get_cmdline_user_args():
		if a.begins_with("uji=") and ResourceLoader.exists("res://uji/uji.gd"):
			var u: Node = load("res://uji/uji.gd").new()
			u.utama = self
			u.nama = a.trim_prefix("uji=")
			add_child(u)


func ke_menu(nama: String) -> void:
	_mau = ""
	if permainan:
		permainan.queue_free()
		permainan = null
	Alat.henti()
	suasana.dari_panorama(load("res://aset/efek/studio.png"), 2.1)
	if panggung == null:
		panggung = Panggung.new()
		add_child(panggung)
	layar.panggung = panggung
	panggung.kamera.make_current()
	Suara.musik(true)
	layar.buka(nama)


## Sebelum bermain: baca keamanan sekali tiap aplikasi dibuka, lalu izin kamera.
func minta(apa: String) -> void:
	_mau = apa
	_lanjut()


func _lanjut() -> void:
	if not Simpan.sudah_aman and _mau == "latihan":
		layar.buka("aman")
		return
	if not Alat.punya_izin():
		layar.buka("izin")
		return
	var apa := _mau
	_mau = ""
	if apa != "":
		_masuk(apa)


func _masuk(apa: String) -> void:
	_tirai.color.a = 1.0
	layar.tutup()
	if permainan:
		permainan.queue_free()
		permainan = null
	if panggung:
		panggung.queue_free()
		panggung = null
		layar.panggung = null
	await get_tree().process_frame
	Alat.mulai(apa == "tanding")
	if Alat.di_hp():
		suasana.dari_kamera()
	else:
		suasana.dari_panorama(tempat if tempat else load("res://aset/efek/studio.png"), 1.0)
	permainan = Latihan.new() if apa == "latihan" else Pertandingan.new()
	permainan.panorama = tempat if tempat else load("res://aset/efek/studio.png")
	permainan.selesai.connect(_selesai)
	add_child(permainan)
	move_child(permainan, 0)
	permainan.dunia.kamera.make_current()
	create_tween().tween_property(_tirai, "color:a", 0.0, 0.4)


func _selesai(ke: String) -> void:
	get_tree().paused = false
	if ke == "latihan":
		_masuk("latihan")
	elif ke == "lobi" and Jaringan.aktif:
		Jaringan.ke_lobi()
		ke_menu("ruang")
	elif ke.begins_with("putus:"):
		ke_menu("lobi")
		layar.beri_pesan(Kata.k(ke.trim_prefix("putus:")))
	else:
		Jaringan.keluar()
		ke_menu("menu")


func _notification(apa: int) -> void:
	if apa == NOTIFICATION_WM_GO_BACK_REQUEST and permainan == null and layar:
		layar.kembali()
	elif apa == NOTIFICATION_APPLICATION_PAUSED:
		Simpan.tulis()
