extends Node
## Uji otomatis di komputer. Tidak ikut ke aplikasi.
## godot --path game -- uji=<nama> [senjata=a,b] [port=..] [simpan=..]

var KELUAR := "E:/LaskarSinar/uji/layar/"
var utama: Node
var nama := ""
var arg := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			arg[a.get_slice("=", 0)] = a.get_slice("=", 1)
	KELUAR = arg.get("keluar", KELUAR)
	DirAccess.make_dir_recursive_absolute(KELUAR)
	if ResourceLoader.exists("res://uji/tempat.jpg"):
		utama.tempat = load("res://uji/tempat.jpg")
	Simpan.sudah_aman = true
	Alat.tiru_bebas = arg.has("bebas")
	await get_tree().process_frame
	await get_tree().process_frame
	call(nama)


func tunggu(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


## Menunggu menurut waktu permainan (langkah permainan dibatasi 0,05 detik).
func tunggu_main(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05)


func ambil() -> Image:
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func potret(n: String) -> void:
	var i: Image = await ambil()
	i.save_png(KELUAR + n + ".png")
	print("POTRET ", n)


func potret_dekat(n: String, r: Rect2i) -> void:
	var i: Image = await ambil()
	i = i.get_region(r)
	i.resize(r.size.x * 2, r.size.y * 2, Image.INTERPOLATE_CUBIC)
	i.save_png(KELUAR + n + ".png")


## Beberapa gambar kecil dalam satu lembar.
func lembar(n: String, g: Array, kolom: int, lebar := 640) -> void:
	if g.is_empty():
		return
	var t := int(lebar * float(g[0].get_height()) / g[0].get_width())
	var b := ceili(float(g.size()) / kolom)
	var h := Image.create(kolom * lebar, b * t, false, Image.FORMAT_RGB8)
	for i in g.size():
		var x: Image = g[i]
		x.convert(Image.FORMAT_RGB8)
		x.resize(lebar, t, Image.INTERPOLATE_LANCZOS)
		h.blit_rect(x, Rect2i(0, 0, lebar, t), Vector2i((i % kolom) * lebar, (i / kolom) * t))
	h.save_png(KELUAR + n + ".png")
	print("LEMBAR ", n)


func usai() -> void:
	print("USAI ", nama)
	get_tree().quit()


func punya() -> Array:
	var d: Array = Data.URUTAN.filter(func(x): return ResourceLoader.exists("res://aset/senjata/%s.glb" % x))
	if arg.has("senjata"):
		d = Array(String(arg.senjata).split(","))
	return d


# ------------------------------------------------------------------ layar

func menu() -> void:
	await tunggu(1.2)
	await potret("menu")
	if arg.has("satu"):
		await potret_dekat("menu_dekat", Rect2i(760, 160, 640, 360))
		return usai()
	if arg.has("iphone"):
		Alat.iphone = true
	for x in ["kredit", "gudang", "setelan", "lobi", "aman", "izin"]:
		utama.layar.buka(x)
		await tunggu(0.8)
		await potret("menu_" + x)
	utama.layar.izin_ditolak()
	await tunggu(0.4)
	await potret("menu_izin_ditolak")
	Jaringan.buat_ruang("tim")
	utama.layar.buka("ruang")
	await tunggu(0.5)
	for i in 6:
		Jaringan._tambah(10 + i, {nama = ["Bima", "Sari", "Gatot", "Rangga", "Dewi", "Joko"][i], utama = punya()[i % punya().size()], pistol = "glock20"})
		Jaringan.pemain[10 + i].siap = i != 3
	Jaringan.berubah.emit()
	await tunggu(0.4)
	await potret("menu_ruang")
	Jaringan.ruang.mode = "bebas"
	Jaringan.berubah.emit()
	await tunggu(0.3)
	await potret("menu_ruang_bebas")
	usai()


## Pengaturan tata letak tombol: geser, ukuran, empat jari, kidal, simpan, lalu dipakai di permainan.
func _tetikus(p: Vector2, tekan: Variant) -> void:
	var e: InputEvent
	if tekan == null:
		e = InputEventMouseMotion.new()
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
	else:
		e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = tekan
	var t := get_viewport().get_screen_transform() if false else get_tree().root.get_final_transform()
	e.position = t * p
	e.global_position = e.position
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	await get_tree().process_frame


func _seret_ke(dari: Vector2, ke: Vector2) -> void:
	await _tetikus(dari, true)
	for i in 8:
		await _tetikus(dari.lerp(ke, (i + 1) / 8.0), null)


func tata() -> void:
	var n: String = "tata" + str(arg.get("akhir", ""))
	Simpan.tata = {}
	Simpan.pekat = 1.0
	Simpan.tembak_kiri = true
	Simpan.kidal = arg.has("kidal")
	utama.layar.buka("tata")
	await tunggu(1.0)
	var a: AturTombol = utama.layar.wadah.find_children("*", "AturTombol", true, false)[0]
	print("TUMPUK bawaan ", a.bertumpuk())
	await potret(n + "_1")
	# geser tombol tembak, tahan, lalu lepas
	var p: Vector2 = a.hud.tombol.tembak.pos
	await _seret_ke(p, p + Vector2(-70 if not Simpan.kidal else 70, -120))
	await potret(n + "_2")
	await _tetikus(p + Vector2(-70 if not Simpan.kidal else 70, -120), false)
	print("GESER ", p, " -> ", a.hud.tombol.tembak.pos, " pilih=", a.pilih)
	a._s_ukur.value = 1.4
	a._s_pekat.value = 0.5
	await tunggu(0.2)
	print("UKURAN ", a.hud.tombol.tembak.r, " pekat ", a.hud.pekat)
	await potret(n + "_3")
	# seret jauh ke luar layar: harus tetap di dalam
	p = a.hud.tombol.obat.pos
	await _seret_ke(p, Vector2(-400, 5000))
	await _tetikus(Vector2(-400, 5000), false)
	print("LUAR ", a.hud.tombol.obat.pos, " daerah ", a.hud.daerah(), " tumpuk ", a.bertumpuk())
	await potret(n + "_4")
	a.hud.tata = AturTombol.EMPAT.duplicate(true)
	a.hud._susun()
	a._segarkan()
	print("TUMPUK empat ", a.bertumpuk())
	a.pilih = "ganti"
	a._s_ukur.value = 1.3
	await tunggu(0.2)
	await potret(n + "_5")
	var letak: Vector2 = a.hud.tombol.bidik.pos
	a.simpan()
	await tunggu(0.3)
	print("KEMBALI ke ", utama.layar.kini)
	Simpan.tata = {}
	Simpan.pekat = 1.0
	Simpan.muat()
	print("TERSIMPAN ", Simpan.tata, " pekat ", Simpan.pekat)
	var g: Permainan = await _latihan()
	print("DI PERMAINAN ", g.hud.tombol.bidik.pos.distance_to(letak) < 0.5)
	await potret(n + "_6")
	g.buka_jeda()
	await tunggu(0.3)
	await potret(n + "_7")
	g._atur_tombol()
	await tunggu(0.3)
	await potret(n + "_8")
	g.atur.hud.tata = {}
	g.atur.simpan()
	await tunggu(0.3)
	print("JEDA lagi ", g.menu.visible, " bidik ", g.hud.tombol.bidik.pos)
	Simpan.tata = {}
	Simpan.pekat = 1.0
	Simpan.kidal = false
	Simpan.tulis()
	usai()


# ------------------------------------------------------------------ senjata

func _latihan() -> Permainan:
	utama._masuk("latihan")
	while utama.permainan == null:
		await get_tree().process_frame
	await tunggu(1.0)
	utama.permainan.tunggu = 9999.0
	return utama.permainan


func senjata() -> void:
	var p: Permainan = await _latihan()
	var s: SenjataTangan = p.dunia.senjata
	if arg.has("tanpa_hud"):
		p.hud.visible = false
	for id in punya():
		if Data.utama(id):
			s.bekali(id, "glock20")
		else:
			s.bekali("ak47", id)
			await tunggu(0.8)
			s.ganti(1)
			await tunggu(0.9)
		await tunggu(1.1)
		var g: Array = [await ambil()]
		s.atur_bidik(true)
		await tunggu(0.8)
		g.append(await ambil())
		if arg.has("besar"):
			await potret("b_" + id)
		s.atur_bidik(false)
		await tunggu(0.5)
		s.tembak(true)
		await s.menembak
		g.append(await ambil())
		s.tembak(false)
		await tunggu(0.7)
		Alat.tiru_miring = 0.42
		await tunggu(0.6)
		g.append(await ambil())
		Alat.tiru_miring = 0.0
		await tunggu(0.4)
		lembar("s_" + id, g, 2, 800)
	usai()


func isi() -> void:
	var p: Permainan = await _latihan()
	var s: SenjataTangan = p.dunia.senjata
	p.hud.visible = false
	for id in punya():
		s.tak_habis = true
		if Data.utama(id):
			s.bekali(id, "glock20")
		else:
			s.bekali("ak47", id)
			await tunggu(0.8)
			s.ganti(1)
		await tunggu(1.1)
		for kosong in [false, true]:
			if kosong and Data.SENJATA[id].gaya in ["klip", "peluru"]:
				continue
			s.kini().isi = 0 if kosong else 1
			s._tahan = kosong and Data.SENJATA[id].gaya == "pistol"
			s.isi_ulang()
			var g: Array = []
			var lama: float = Data.SENJATA[id].isi_k if kosong else Data.SENJATA[id].isi
			var n := int(arg.get("bingkai", "9"))
			for i in n:
				# tunggu sampai gerakannya benar-benar di saat itu, supaya lambatnya memotret tidak berpengaruh
				while s._gerak.get("t", 1.0) < (i + 0.5) / n and s.status == "isi":
					await get_tree().process_frame
				g.append(await ambil())
			if arg.has("besar"):
				# beberapa bingkai ukuran penuh
				for x in String(arg.besar).split(","):
					if int(x) < g.size():
						(g[int(x)] as Image).save_png("E:/LaskarSinar/uji/layar/b_%s%s_%s.png" % [id, "_kosong" if kosong else "", x])
			lembar("i_%s%s" % [id, "_kosong" if kosong else ""], g, 3 if n == 9 else 4, 660 if n == 9 else 480)
			await tunggu(lama * 0.4 + 0.5)
			s.status = "siap"
			s._gerak = {}
			await tunggu(0.3)
	usai()


func pembuka() -> void:
	var p: Pembuka = utama.find_children("*", "Pembuka", true, false)[0]
	var g: Array = []
	for x in [0.5, 1.22, 1.34, 1.5, 1.66, 1.74, 1.9, 2.08, 2.2, 2.6, 3.2, 3.42]:
		while is_instance_valid(p) and p.t < x:
			await get_tree().process_frame
		g.append(await ambil())
	lembar("pembuka", g, 3, 640)
	await tunggu(0.8)
	print("HASIL pembuka hilang sendiri: ", not is_instance_valid(p))
	usai()


## Rekaman pendek gerak tangan (dijalankan dengan --write-movie).
func rekam() -> void:
	var p: Permainan = await _latihan()
	var s: SenjataTangan = p.dunia.senjata
	p.hud.visible = false
	for id in ["m4a1", "ak47", "glock20", "kar98k", "m870"]:
		s.tak_habis = true
		if Data.utama(id):
			s.bekali(id, "glock20")
			await tunggu_main(1.0)
		else:
			s.ganti(1)
			await tunggu_main(1.1)
		if id in ["kar98k", "m870"]:
			s.tembak(true)
			await tunggu_main(0.1)
			s.tembak(false)
			await tunggu_main(Data.jeda(id) + 0.25)
			s.kini().isi = 0 if id == "kar98k" else Data.SENJATA[id].mag - 2
		else:
			s.tembak(true)
			await tunggu_main(0.30 if id != "glock20" else 0.05)
			s.tembak(false)
			await tunggu_main(0.35)
			s.kini().isi = 0
			s._tahan = Data.SENJATA[id].gaya == "pistol"
		s.isi_ulang()
		while s.status == "isi":
			await get_tree().process_frame
		await tunggu_main(0.45)
	s.lempar("granat")
	await tunggu_main(2.7)
	usai()


func licin() -> void:
	# mencari loncatan: jarak dan perubahan kecepatan tangan tiap bingkai (60 per detik) selama semua gerakan
	var p: Permainan = await _latihan()
	var s: SenjataTangan = p.dunia.senjata
	s.set_process(false)
	var dt := 1.0 / 60.0
	for id in punya():
		var utama := Data.utama(id)
		for apa in ["isi", "kosong", "tembak", "ganti", "granat"]:
			if apa == "kosong" and Data.SENJATA[id].gaya in ["klip", "peluru"]:
				continue
			s.tak_habis = true
			s.bekali(id if utama else "ak47", "glock20" if utama else id)
			for i in 60:
				s._process(dt)
			if not utama:
				s.ganti(1)
				for i in 90:
					s._process(dt)
			match apa:
				"isi", "kosong":
					s.kini().isi = 0 if apa == "kosong" else 1
					s._tahan = apa == "kosong" and Data.SENJATA[id].gaya == "pistol"
					s.isi_ulang()
				"tembak":
					s.tembak(true)
				"ganti":
					s.ganti()
				"granat":
					s.lempar("granat")
			var lalu := {}
			var kec := {}
			var parah := {}
			for i in 270:
				if apa == "tembak" and i == 40:
					s.tembak(false)
				s._process(dt)
				var k := s.pangkal.transform * s.badan.transform
				for t in [["kanan", s.ka], ["kiri", s.ki]]:
					var x: Transform3D = k * (t[1] as Tangan).transform
					if lalu.has(t[0]):
						var g: float = x.origin.distance_to(lalu[t[0]].origin)
						var r: float = rad_to_deg(x.basis.get_rotation_quaternion().angle_to(lalu[t[0]].basis.get_rotation_quaternion()))
						var lk: Vector3 = (x.origin - lalu[t[0]].origin)
						var a: float = lk.distance_to(kec.get(t[0], lk))
						kec[t[0]] = lk
						var b: Array = parah.get(t[0], [0.0, 0, 0.0, 0, 0.0, 0])
						if g > b[0]:
							b[0] = g
							b[1] = i
						if r > b[2]:
							b[2] = r
							b[3] = i
						if a > b[4]:
							b[4] = a
							b[5] = i
						parah[t[0]] = b
					lalu[t[0]] = x
			var teks := ""
			var tanda := ""
			for t in parah:
				var b: Array = parah[t]
				teks += "  %s geser %.1f cm (%d) putar %.0f drj (%d) sentak %.1f cm (%d)" % [t, b[0] * 100, b[1], b[2], b[3], b[4] * 100, b[5]]
				if b[4] > 0.022 or b[2] > 22.0:
					tanda = " <<<"
			print("LICIN %-8s %-7s%s%s" % [id, apa, teks, tanda])
	usai()


func gerak() -> void:
	# urutan baut/pompa setelah menembak, dan lemparan granat
	var p: Permainan = await _latihan()
	var s: SenjataTangan = p.dunia.senjata
	p.hud.visible = false
	for id in ["awm", "kar98k", "m870"]:
		if not ResourceLoader.exists("res://aset/senjata/%s.glb" % id):
			continue
		s.bekali(id, "glock20")
		await tunggu(1.1)
		s.tembak(true)
		var g: Array = []
		for i in 12:
			g.append(await ambil())
			await tunggu_main(Data.jeda(id) / 12.0 * 0.9)
			s.tembak(false)
		lembar("g_" + id, g, 4, 480)
		await tunggu(0.6)
	for j in Data.URUTAN_GRANAT:
		if not ResourceLoader.exists("res://aset/senjata/%s.glb" % j):
			continue
		s.lempar(j)
		var g: Array = []
		for i in 16:
			g.append(await ambil())
			await tunggu_main(0.085)
		for i in 8:
			g.append(await ambil())
			await tunggu_main(0.28)
		lembar("g_" + j, g, 6, 400)
		await tunggu(2.0 if j != "asap" else 6.0)
		if j == "asap":
			await potret("asap_penuh")
	usai()


func efek() -> void:
	var p: Permainan = await _latihan()
	p.hud.visible = false
	var e: Efek = p.dunia.efek
	var g: Array = []
	e.ledakan(Vector3(0.6, Efek.LANTAI, -6.5))
	for i in 12:
		g.append(await ambil())
		await tunggu(0.055 if i < 6 else 0.22)
	lembar("e_ledakan", g, 4, 480)
	await tunggu(2.5)
	g = []
	e.asap(Vector3(0.4, Efek.LANTAI, -6.0), 15.0)
	for i in 8:
		await tunggu(0.6)
		g.append(await ambil())
	lembar("e_asap", g, 4, 480)
	usai()


# ------------------------------------------------------------------ latihan dengan drone

func drone() -> void:
	var p: Permainan = await _latihan()
	p.gelombang = int(arg.get("mulai", "0"))
	p.tunggu = 0.1
	var s: SenjataTangan = p.dunia.senjata
	var g: Array = []
	var t := 0.0
	var foto := 0.0
	var batas := float(arg.get("lama", "40"))
	while t < batas and p.hidup:
		await get_tree().process_frame
		var d := get_process_delta_time()
		t += d
		foto += d
		if not p.drone.is_empty():
			var x: Drone = p.drone[0]
			var a := x.global_position - p.dunia.kamera.global_position
			var ya := atan2(-a.x, -a.z)
			var pi := asin(a.normalized().y)
			Alat.tiru_menoleh.x = lerp_angle(Alat.tiru_menoleh.x, ya, 1.0 - exp(-d * 5.0))
			Alat.tiru_menoleh.y = lerpf(Alat.tiru_menoleh.y, pi, 1.0 - exp(-d * 5.0))
			s.atur_bidik(fmod(t, 9.0) > 4.0)
			var pas: bool = not x.kena_garis(p.dunia.kamera.global_position, p.dunia.arah_bidik(), 0.02).is_empty()
			s.tembak(pas and fmod(t, 0.5) < 0.4)
			if s.kini().isi == 0:
				s.tembak(false)
				s.isi_ulang()
		if foto > batas / 20.0 and g.size() < 20:
			foto = 0.0
			g.append(await ambil())
	lembar("d_%s" % arg.get("mulai", "0"), g, 4, 640)
	print("HASIL gelombang=", p.gelombang, " skor=", p.skor, " jatuh=", p.jatuh, " darah=", p.darah, " fps=", Engine.get_frames_per_second())
	usai()


func laju() -> void:
	var p: Permainan = await _latihan()
	var n := 0
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 4000:
		await get_tree().process_frame
		n += 1
	print("LAJU ", n / 4.0, " bingkai/detik; gambar ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " segitiga ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	usai()


## Lampu flash HP: mengikuti tembakan, tidak pernah lebih dari 3 kedipan dalam satu detik.
func senter() -> void:
	utama.layar.buka("setelan")
	await tunggu(1.0)
	await potret("senter_mati")
	Simpan.kilat_pelan = true
	utama.layar.buka("setelan")
	await tunggu(0.3)
	var cari := func(teks: String) -> Button:
		for l: Label in utama.layar.find_children("*", "Label", true, false):
			if l.text == teks and not l.is_queued_for_deletion() and l.is_visible_in_tree():
				return l.get_parent().get_child(1).get_child(1)
		return null
	(cari.call(Kata.k("senter")) as Button).pressed.emit()
	await tunggu(0.6)
	await potret("senter_nyala")
	print("HASIL senter dinyalakan: senter %s, kurangi kilatan %s" % [Simpan.senter, Simpan.kilat_pelan])
	(cari.call(Kata.k("kilat_pelan")) as Button).pressed.emit()
	await tunggu(0.3)
	print("HASIL kurangi kilatan dinyalakan: senter %s, kurangi kilatan %s" % [Simpan.senter, Simpan.kilat_pelan])
	var h := HpTiruan.new()
	Alat.plugin = h
	var p: Permainan = await _latihan()
	var s := p.dunia.senjata
	var n := [0]
	s.menembak.connect(func(_a, _b): n[0] += 1)
	for x in [["mati", false, false, true], ["otomatis", true, false, true], ["satu-satu", true, false, false], ["kurangi kilatan", true, true, true]]:
		Simpan.senter = x[1]
		Simpan.kilat_pelan = x[2]
		s.bekali("m4a1", "glock20")
		await tunggu(1.5)
		h.kedip.clear()
		n[0] = 0
		if x[3]:
			s.tembak(true)
			await tunggu(2.2)
			s.tembak(false)
		else:
			for i in 5:
				s.tembak(true)
				await tunggu(0.05)
				s.tembak(false)
				await tunggu(0.55)
		var padat := 0
		for a in h.kedip:
			padat = maxi(padat, h.kedip.filter(func(b): return b >= a and b < a + 1000).size())
		print("HASIL senter %s: %d tembakan, %d kedipan, terbanyak %d dalam satu detik" % [x[0], n[0], h.kedip.size(), padat])
	usai()


## Beban puncak: ledakan dan granat asap yang dekat, saat menembak terus.
func puncak() -> void:
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Simpan.otomatis = true
	var p: Permainan = await _latihan()
	Mutu.main(false)
	Mutu.tingkat = int(arg.get("tingkat", "3"))
	Mutu.terapkan()
	var v := get_viewport().get_viewport_rid()
	for n in ["diam", "tembak", "ledakan", "asap"]:
		match n:
			"tembak": p.dunia.senjata.tembak(true)
			"ledakan":
				p.dunia.senjata.tembak(false)
				await tunggu(1.0)
				p.dunia.efek.ledakan(Vector3(0.5, -1.2, -4.0))
			"asap": p.dunia.efek.asap(Vector3(0.3, -1.2, -3.0), 12.0)
		var g: Array = []
		var t := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t < (7000 if n == "asap" else 2000):
			await get_tree().process_frame
			g.append(RenderingServer.viewport_get_measured_render_time_gpu(v))
		g.sort()
		print("HASIL puncak %-8s gpu tengah %.2f ms, tertinggi %.2f ms (%dp)" % [n, g[g.size() / 2], g[int(g.size() * 0.97)], Mutu.baris])
	await potret("puncak_asap")
	usai()


## Mutu otomatis dengan HP tiruan yang lambat. gpu = beban di 720 titik (ms), tetap = beban yang tidak ikut ketajaman (ms).
func oto() -> void:
	Simpan.otomatis = true
	Mutu.tingkat = Mutu.AWAL
	Mutu._atas = 5
	Mutu.terapkan()
	await _latihan()
	Mutu._sabar = 4.0
	var gpu := float(arg.get("gpu", "0"))
	var tetap := float(arg.get("tetap", "0"))
	get_tree().process_frame.connect(func(): OS.delay_usec(int((gpu * pow(Mutu.baris / 720.0, 2.0) + tetap) * 1000.0)))
	var jejak := ""
	var lama := -1
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 26000:
		await get_tree().process_frame
		if Mutu.tingkat != lama:
			lama = Mutu.tingkat
			jejak += " %.1fs:%dp" % [(Time.get_ticks_msec() - t) / 1000.0, Mutu.baris]
	print("HASIL oto gpu %.0f tetap %.0f ->%s; akhir %.0f fps" % [gpu, tetap, jejak, Mutu.fps])
	usai()


## Tampilan tiap pilihan mutu.
func mutu() -> void:
	var p: Permainan = await _latihan()
	for a in [["rendah", false, 0], ["sedang", false, 1], ["tinggi", false, 2], ["oto0", true, 0], ["oto1", true, 1], ["oto2", true, 2]]:
		Simpan.otomatis = a[1]
		if a[1]:
			Mutu.tingkat = a[2]
		else:
			Simpan.mutu = a[2]
		Mutu.terapkan()
		await tunggu(0.6)
		await potret("mutu_" + a[0])
	Simpan.tampil_fps = true
	p.dunia.senjata.ganti_bidik()
	await tunggu(1.5)
	await potret("mutu_bidik")
	usai()


## Gambar kamera lama yang diputar mengikuti sensor harus sama dengan pandangan sebenarnya.
func putar() -> void:
	var p: Permainan = await _latihan()
	p.hud.visible = false
	p.dunia.senjata.visible = false
	var h := HpTiruan.new()
	var geser := [Vector3(0, 0, 0), Vector3(0.018, 0, 0), Vector3(-0.018, 0.02, 0), Vector3(0, -0.05, 0), Vector3(0, 0, 0.05), Vector3(0.09, 0, 0)]
	var a: Array = []
	var lihat: Array = []
	for g: Vector3 in geser:
		var x: Dictionary = h.arah[0]
		# geser = yaw, pitch, miring di sumbu kamera
		var b := Basis(Vector3.UP, x.yaw) * Basis(Vector3.RIGHT, x.pitch) * Basis(Vector3.BACK, x.roll) * Basis.from_euler(Vector3(g.y, g.x, g.z))
		lihat.append(b)
		var e := b.get_euler(EULER_ORDER_YXZ)
		Alat.tiru_menoleh = Vector2(e.y, e.x)
		Alat.tiru_miring = e.z
		await tunggu(0.4)
		a.append(await ambil())
	Alat.plugin = h
	p.selesai.emit("menu")
	await tunggu(0.3)
	p = await _latihan()
	p.hud.visible = false
	p.dunia.senjata.visible = false
	h.pilih(0)
	await tunggu(0.5)
	var lembaran: Array = []
	for i in geser.size():
		h.tambah = geser[i]
		await tunggu(0.4)
		var m: Image = await ambil()
		h.tambah = Vector3.ZERO
		await tunggu(0.2)
		var diam: Image = await ambil()
		h.tambah = geser[i]
		await tunggu(0.2)
		print("HASIL putar %s: beda %.1f (tanpa putaran %.1f), pandangan meleset %.2f derajat" % [geser[i], _beda(a[i], m), _beda(a[i], diam), rad_to_deg(p.dunia.kamera.global_basis.get_rotation_quaternion().angle_to(lihat[i].get_rotation_quaternion()))])
		lembaran.append_array([a[i], m])
	lembar("putar", lembaran, 4, 640)
	usai()


## Beban tiap bagian. grafik=0|1|2 (lihat Simpan.mutu), skala=1.0
func beban() -> void:
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var h := HpTiruan.new()
	h.hidup = true
	Alat.plugin = h
	if arg.has("grafik"):
		Simpan.mutu = int(arg.grafik)
		Simpan.otomatis = false
		Mutu.terapkan()
	var v := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(v, true)
	print("HASIL layar ", get_window().size)
	await _catat("menu", v)
	if arg.has("rinci"):
		var pg: Panggung = utama.panggung
		var lt: Node3D = pg.get_children().filter(func(n): return n is MeshInstance3D)[0]
		lt.visible = false
		await _catat("menu tanpa latar", v)
		lt.visible = true
		pg.poros.visible = false
		await _catat("menu tanpa senjata", v)
		pg.poros.visible = true
		utama.layar.visible = false
		await _catat("menu tanpa tulisan", v)
		utama.layar.visible = true
	var p: Permainan = await _latihan()
	p.tunggu = 0.0
	await tunggu(3.5)
	p.tunggu = 9999.0
	for d in p.drone:
		d.tenang = true
	await _catat("latihan (%d drone)" % p.drone.size(), v)
	if arg.has("rinci"):
		p.hud.visible = false
		await _catat("tanpa HUD", v)
		p.dunia.lapis.visible = false
		await _catat("tanpa HUD dan lapisan layar", v)
		p.dunia.matahari.shadow_enabled = false
		await _catat("juga tanpa bayangan", v)
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		await _catat("juga tanpa MSAA", v)
		p.dunia.senjata.visible = false
		await _catat("juga tanpa senjata", v)
		for d in p.drone:
			d.visible = false
		await _catat("juga tanpa drone", v)
		p.dunia.latar.visible = false
		await _catat("juga tanpa gambar kamera", v)
		p.dunia.latar.visible = true
		p.dunia.senjata.visible = true
	# skrip per bagian: dijalankan berulang, dihitung rata-ratanya
	h.hidup = false
	var u := p.dunia.senjata
	var bagian := {
		"alat": func(): Alat._process(0.016), "suasana": func(): utama.suasana._process(0.016), "dunia": func(): p.dunia._process(0.016),
		"senjata": func(): u._process(0.016), "efek": func(): p.dunia.efek._process(0.016), "hud": func(): p.hud._process(0.016),
		"main": func(): p._process(0.016), "suara": func(): Suara._process(0.016),
		"  tangan.perbarui x2": func():
			u.ka.perbarui(0.016)
			u.ki.perbarui(0.016),
		"  letak tangan": func(): u._letak_tangan({}, 0.016),
	}
	if p.drone.size():
		bagian["drone (satu)"] = func(): p.drone[0]._process(0.016)
	for k in bagian:
		var f: Callable = bagian[k]
		var t := Time.get_ticks_usec()
		for i in 400:
			f.call()
		print("HASIL skrip %-24s %.3f ms" % [k, (Time.get_ticks_usec() - t) / 400000.0])
	var gb := {n = 0, t = 0}
	h.hidup = true
	var t0 := Time.get_ticks_usec()
	for i in 60:
		Alat.nomor = -1
		h.nomor += 1
		Alat._dari_hp()
	print("HASIL skrip gambar kamera baru          %.3f ms" % [(Time.get_ticks_usec() - t0) / 60000.0])
	usai()


func _catat(n: String, v: RID) -> void:
	await tunggu(0.5)
	var gpu: Array = []
	var cpu: Array = []
	var pr: Array = []
	var t := Time.get_ticks_usec()
	for i in 240:
		await get_tree().process_frame
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(v))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(v) + RenderingServer.get_frame_setup_time_cpu())
		pr.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	var lama := (Time.get_ticks_usec() - t) / 240000.0
	for a in [gpu, cpu, pr]:
		a.sort()
	print("HASIL %-34s gpu %.2f ms  render cpu %.2f ms  skrip %.2f ms  bingkai %.2f ms  gambar %d  segitiga %d" % [n, gpu[120], cpu[120], pr[120], lama, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])


# ------------------------------------------------------------------ pertandingan antar pemain
# ke=0 tuan rumah, ke=1.. tamu; n = jumlah pemain; mode = tim|bebas|eliminasi

const TEMPAT := [Vector2(0, 0), Vector2(-1.6, -7.2), Vector2(1.9, -6.2), Vector2(4.4, -6.8), Vector2(-4.8, -5.0), Vector2(0.3, -11.5), Vector2(-6.0, 4.0), Vector2(5.0, 6.0)]
const SENJATA_BOT := ["m4a1", "ak47", "mp5", "m870", "ss2v1", "awm", "ump45", "m16a4"]
var ke := 0


func _hadap(i: int) -> float:
	return 0.0 if i == 0 else fposmod(i * 2.17, TAU)


func _tempat(i: int) -> Vector3:
	return Vector3(TEMPAT[i].x, 0, TEMPAT[i].y)


## Titik di dunia nyata menjadi titik di dunia HP nomor i.
func _lokal(i: int, w: Vector3) -> Vector3:
	return Basis(Vector3.UP, _hadap(i)) * (w - _tempat(i))


func _nyata(i: int, l: Vector3) -> Vector3:
	return Basis(Vector3.UP, -_hadap(i)) * l + _tempat(i)


func _nomor(id: int) -> int:
	return int(String(Jaringan.pemain[id].nama).trim_prefix("Bot"))


func lawan() -> void:
	ke = int(arg.get("ke", "0"))
	var n := int(arg.get("n", "2"))
	var mode: String = arg.get("mode", "tim")
	Engine.time_scale = float(arg.get("cepat", "1"))
	seed(ke * 977 + 5)
	Simpan.nama = "Bot%d" % ke
	Simpan.utama = SENJATA_BOT[ke]
	Jaringan.putus.connect(func(k): print("UJI putus ", k))
	if ke == 0:
		if not Jaringan.buat_ruang(mode):
			print("UJI gagal membuat ruang")
			return usai()
		print("UJI ruang ", Jaringan.kode_ruang(), " ", Jaringan.alamat, " kode balik ", Jaringan.dari_kode(Jaringan.kode_ruang()))
	else:
		Jaringan.dengar(ke == 1)
		await tunggu(1.5 + ke * 0.25)
		if ke == 1:
			var cari := Time.get_ticks_msec()
			while arg.has("cari") and Jaringan.ditemukan.is_empty() and Time.get_ticks_msec() - cari < 40000:
				await get_tree().process_frame
			print("UJI ditemukan ", Jaringan.ditemukan, " sistem ", OS.get_name(), " siaran ", Jaringan.pakai_siaran)
			Jaringan.dengar(false)
		var ke_mana: String = "127.0.0.1"
		if arg.has("cari") and not Jaringan.ditemukan.is_empty():
			ke_mana = Jaringan.ditemukan.keys()[0]
		print("UJI bergabung ke ", ke_mana)
		if not Jaringan.gabung(ke_mana):
			print("UJI gagal bergabung")
			return usai()
		while not Jaringan.pemain.has(Jaringan.saya) or Jaringan.saya == 0:
			await get_tree().process_frame
		await tunggu(0.4)
		Jaringan.ubah("siap", true)
	if ke == 0:
		var mulai := Time.get_ticks_msec()
		while Jaringan.pemain.size() < n or Jaringan.alasan_belum() != "":
			await get_tree().process_frame
			if Time.get_ticks_msec() - mulai > int(arg.get("sabar", "40000")):
				print("UJI tidak lengkap ", Jaringan.pemain, " ", Jaringan.alasan_belum())
				return usai()
		Jaringan.mulai()
	while utama.permainan == null:
		await get_tree().process_frame
	print("UJI bertanding di ", OS.get_name())
	Alat.plugin = null      # di iPhone tiruan bot menoleh sendiri
	await _bertanding(utama.permainan, n)


func _bertanding(p: Pertandingan, n: int) -> void:
	var s: SenjataTangan = p.dunia.senjata
	Alat.tiru_orang = []
	var letak := {}
	for id in Jaringan.pemain:
		if id != p.saya:
			letak[id] = _lokal(ke, _tempat(_nomor(id)) + Vector3(0, Efek.LANTAI, 0))
			Alat.tiru_orang.append(letak[id])
	var salah := [0.0, 0]
	Jaringan.pesan.connect(func(jenis: String, x: Dictionary):
		if jenis == "granat" and x.dari != p.saya and p.arah.has(x.dari):
			var benar := _lokal(ke, _nyata(_nomor(x.dari), x.p))
			var e: float = (p.dari_pemain(x.dari, x.p) - benar).length()
			salah[0] = maxf(salah[0], e)
			salah[1] += 1)
	# mengunci satu per satu
	await tunggu(0.6)
	var foto: bool = arg.has("foto")
	var g: Array = []
	while not p.antre.is_empty():
		var id: int = p.antre[0]
		await _menoleh(p, letak[id] + Vector3(0, 1.25, 0), 0.5)
		if foto and g.size() < 2:
			g.append(await ambil())
		p._ditekan("tembak")
		await get_tree().process_frame
		p._dilepas("tembak")
		await tunggu(0.25)
	var sudut := 0.0
	for id in letak:
		if p.arah.has(id):
			sudut = maxf(sudut, absf(angle_difference(p.arah[id].yaw, Pertandingan.yaw_dari(letak[id]))))
	print("UJI terkunci ", p.arah.size(), " salah arah terbesar ", snappedf(rad_to_deg(sudut), 0.1), " derajat; jarak ", p.arah.values().map(func(a): return snappedf(a.jarak, 0.1)))
	var sasar := 0
	var t := 0.0
	var ganti_sasar := 0.0
	var jeda_granat := randf_range(3.0, 9.0)
	var foto_t := 0.0
	var mulai := Time.get_ticks_msec()
	while is_instance_valid(p) and p.fase != "selesai" and Time.get_ticks_msec() - mulai < 240000:
		await get_tree().process_frame
		if not is_instance_valid(p) or not p.is_inside_tree() or p.is_queued_for_deletion():
			print("HASIL kembali ke menu; layar aktif: ", utama.layar.visible, " sambungan: ", Jaringan.aktif)
			return usai()
		var d := get_process_delta_time()
		t += d
		foto_t += d
		if foto and foto_t > 3.0 and g.size() < 20:
			foto_t = 0.0
			g.append(await ambil())
		if arg.get("kabur", "") == str(ke) and t > 9.0:
			print("UJI keluar mendadak")
			return usai()
		if p.fase != "main" or not p.hidup:
			s.tembak(false)
			continue
		ganti_sasar -= d
		if ganti_sasar <= 0.0 or not p.papan.has(sasar) or not p.papan[sasar][3]:
			var bisa := letak.keys().filter(func(x): return p.papan.has(x) and p.papan[x][3] and not p.kawan(x))
			if bisa.is_empty():
				s.tembak(false)
				continue
			sasar = bisa.pick_random()
			ganti_sasar = randf_range(2.0, 5.0)
		var a: Vector3 = letak[sasar] + Vector3(0, 1.05 + sin(t * 1.7 + ke) * 0.45, 0) + Vector3(sin(t * 2.3 + ke * 2.0) * 0.28, 0, cos(t * 1.9) * 0.2)
		var f := 1.0 - exp(-d * 5.0)
		Alat.tiru_menoleh.x = lerp_angle(Alat.tiru_menoleh.x, atan2(-a.x, -a.z), f)
		Alat.tiru_menoleh.y = lerpf(Alat.tiru_menoleh.y, asin(a.normalized().y), f)
		Alat.tiru_miring = sin(t * 0.8 + ke) * 0.3
		s.atur_bidik(fmod(t + ke, 8.0) > 3.5)
		s.tembak(p.dunia.arah_bidik().angle_to(a) < 0.09 and fmod(t, 0.7) < 0.55)
		if s.kini().isi == 0:
			s.tembak(false)
			if s.kini().sedia > 0:
				s.isi_ulang()
			else:
				s.ganti()
		jeda_granat -= d
		if jeda_granat <= 0.0:
			jeda_granat = randf_range(7.0, 14.0)
			s.lempar(Data.URUTAN_GRANAT.pick_random())
		if p.darah < 45 and s.status == "siap":
			p._ditekan("obat")
	s.tembak(false)
	await tunggu(1.8 * Engine.time_scale)
	if foto:
		g.append(await ambil())
		lembar("p_%s_%d" % [p.mode, n], g, 4, 640)
	var h := []
	for id in p.papan:
		h.append("%s %d/%d" % [Jaringan.pemain[id].nama if Jaringan.pemain.has(id) else str(id), p.papan[id][0], p.papan[id][1]])
	h.sort()
	print("HASIL ", p.mode, " fase=", p.fase, " skor=", p.skor, " ronde=", p.ronde, " papan=", h, " tembak=", p.tembakan, " kena=", p.kena, " granat_lain=", salah[1], " salah_letak=", snappedf(salah[0], 0.01), "m fps=", Engine.get_frames_per_second())
	if ke == 0:
		await tunggu(0.5)
		p.selesai.emit("lobi")
		await tunggu(1.0)
		print("UJI kembali ke ruang: fase ", Jaringan.ruang.fase, " pemain ", Jaringan.pemain.size())
		await tunggu(2.0 * Engine.time_scale)
	else:
		await tunggu(2.0 * Engine.time_scale)
	usai()


func _menoleh(p: Permainan, a: Vector3, lama: float) -> void:
	var t := 0.0
	while t < lama:
		await get_tree().process_frame
		var d := get_process_delta_time()
		t += d
		var f := 1.0 - exp(-d * 14.0)
		Alat.tiru_menoleh.x = lerp_angle(Alat.tiru_menoleh.x, atan2(-a.x, -a.z), f)
		Alat.tiru_menoleh.y = lerpf(Alat.tiru_menoleh.y, asin(a.normalized().y), f)


# ------------------------------------------------------------------ HP tiruan
# Mengirim gambar kamera dan sensor dengan bentuk yang sama seperti Perangkat.kt.

class HpTiruan extends RefCounted:
	signal izin_kamera(b: bool)
	signal kamera_gagal(s: String)
	const D := "E:/LaskarSinar/uji/hp/"
	var arah: Array = JSON.parse_string(FileAccess.get_file_as_string(D + "arah.json"))
	var ke := 0
	var nomor := 0
	var zoom := 1.0
	var putar := 0
	var y := PackedByteArray()
	var uv := PackedByteArray()
	var orang := PackedFloat32Array()
	var getaran := 0
	func punyaIzinKamera() -> bool: return true
	func mintaIzinKamera() -> void: izin_kamera.emit(true)
	func mulaiSensor() -> bool: return true
	func mulaiKamera() -> void: pilih(ke)
	func hentikanKamera() -> void: pass
	func aturPendeteksi(_n: bool) -> void: pass
	func pendeteksiSiap() -> bool: return true
	func jagaLayar(_n: bool) -> void: pass
	func dengarSiaran(_n: bool) -> void: pass
	func alamatJaringan() -> String: return "192.168.1.7/192.168.1.255"
	func getar(_ms: int, _k: float) -> void: getaran += 1
	var kedip: Array[int] = []
	func punyaSenter() -> bool: return true
	func kedipSenter(_ms: int) -> void: kedip.append(Time.get_ticks_msec())
	var tambah := Vector3.ZERO         ## HP sudah berputar lagi sejak gambar terakhir
	var hidup := false                 ## gambar baru datang 30 kali per detik, dengan isi yang sama
	func orientasi() -> PackedFloat32Array:
		if hidup:
			nomor = int(Time.get_ticks_msec() / 33.3) + 10
		var q: Array = arah[ke].q
		if tambah != Vector3.ZERO:
			# sumbu kamera mendatar -> sumbu HP tegak: kanan = -y, atas = +x, belakang = +z
			var b := Basis.from_euler(Vector3(tambah.y, tambah.x, tambah.z)).get_rotation_quaternion()
			var n := Quaternion(q[0], q[1], q[2], q[3]) * Quaternion(b.y, -b.x, b.z, b.w)
			return PackedFloat32Array([n.x, n.y, n.z, n.w, 0, 0, 0])
		return PackedFloat32Array([q[0], q[1], q[2], q[3], 0, 0, 0])
	func aturZoom(z: float) -> void:
		if absf(z - zoom) > 0.001:
			zoom = z
			pilih(ke)
	func tiruPilih(i: int, terbalik: bool) -> void:
		putar = 180 if terbalik else 0
		pilih(i)
	func pilih(i: int) -> void:
		ke = i
		nomor += 1
		y = _olah(FileAccess.get_file_as_bytes(D + "%d_y.raw" % i), 1280, 720, Image.FORMAT_R8)
		uv = _olah(FileAccess.get_file_as_bytes(D + "%d_uv.raw" % i), 640, 360, Image.FORMAT_RG8)
	func _olah(b: PackedByteArray, w: int, h: int, f: Image.Format) -> PackedByteArray:
		var g := Image.create_from_data(w, h, false, f, b)
		if zoom > 1.001:
			var u := Vector2i(roundi(w / zoom), roundi(h / zoom))
			g = g.get_region(Rect2i((Vector2i(w, h) - u) / 2, u))
			g.resize(w, h, Image.INTERPOLATE_BILINEAR)
		if putar == 180:
			g.rotate_180()
		return g.get_data()
	func ambilBingkai(lama: int) -> PackedFloat32Array:
		if lama == nomor:
			return PackedFloat32Array()
		var q: Array = arah[ke].q
		return PackedFloat32Array([nomor, 1280, 720, putar, 65.0, zoom, q[0], q[1], q[2], q[3], 0.5, 40.0])
	func gambarY() -> PackedByteArray: return y
	func gambarUv() -> PackedByteArray: return uv
	func orangTerlihat(lama: int) -> PackedFloat32Array:
		return PackedFloat32Array() if orang.is_empty() or int(orang[0]) == lama else orang


func _beda(a: Image, b: Image) -> float:
	var x: Image = a.duplicate()
	var y: Image = b.duplicate()
	for i in [x, y]:
		i.convert(Image.FORMAT_RGB8)
		i.resize(160, 72, Image.INTERPOLATE_LANCZOS)
	var da := x.get_data()
	var db := y.get_data()
	var j := 0
	for i in da.size():
		j += absi(da[i] - db[i])
	return float(j) / da.size()


func hp() -> void:
	var p: Permainan = await _latihan()
	p.hud.visible = false
	var h := HpTiruan.new()
	var a: Array = []
	var g: Array = []
	for i in h.arah.size():
		var x: Dictionary = h.arah[i]
		Alat.tiru_menoleh = Vector2(x.yaw, x.pitch)
		Alat.tiru_miring = x.roll
		await tunggu(0.8)
		a.append(await ambil())
	p.dunia.senjata.ganti_bidik()
	await tunggu(1.2)
	a.append(await ambil())
	p.selesai.emit("menu")
	await tunggu(0.5)
	# sekarang lewat jalur HP
	Alat.plugin = h
	p = await _latihan()
	p.hud.visible = false
	for k in 2:
		h.putar = k * 180
		for i in h.arah.size():
			h.pilih(i)
			await tunggu(0.8)
			var m: Image = await ambil()
			print("HASIL hp arah %d balik %d: beda warna rata-rata %.1f dari 255; miring %.2f (seharusnya %.2f)" % [i, h.putar, _beda(a[i], m), Alat.miring(), asin(sin(h.arah[i].roll) * cos(h.arah[i].pitch))])
			g.append_array([a[i].duplicate(), m])
	p.dunia.senjata.ganti_bidik()
	await tunggu(1.2)
	var z: Image = await ambil()
	print("HASIL hp membidik zoom %.2f: beda %.1f" % [h.zoom, _beda(a[4], z)])
	g.append_array([a[4].duplicate(), z])
	# orang tiruan: kotak dari arah yang sudah diketahui harus kembali ke arah yang sama
	var tuju := Vector3(-1.0, 0.1, -6.0).normalized()
	h.pilih(0)
	await tunggu(0.2)
	var t := Alat.arah_ke_titik(tuju, Alat.arah_gambar, Alat.sudut_zoom(65.0, h.zoom))
	var q: Array = h.arah[0].q
	h.orang = PackedFloat32Array([1, q[0], q[1], q[2], q[3], 65.0, h.zoom, 0.0, 1, t.x - 0.03, t.y - 0.1, t.x + 0.03, t.y + 0.1, 0.8])
	await tunggu(0.2)
	print("HASIL hp orang: %d terlihat, salah arah %.3f derajat" % [Alat.orang.size(), rad_to_deg(Alat.titik_ke_arah(Alat.orang[0].kotak.get_center(), Alat.orang_arah, Alat.orang_fov).angle_to(tuju)) if Alat.orang.size() else -1.0])
	lembar("hp", g, 4, 640)
	usai()


# ------------------------------------------------------------------ ruang penuh dan pertandingan sedang jalan

func tolak() -> void:
	ke = int(arg.get("ke", "0"))
	Simpan.nama = "Bot%d" % ke
	if ke == 0:
		Jaringan.buat_ruang("bebas")
		for i in 7:
			Jaringan._tambah(500 + i, {nama = "Isi%d" % i, utama = "m4a1", pistol = "glock20"})
		await tunggu(5.0)
		print("HASIL penuh: pemain ", Jaringan.pemain.size())
		Jaringan.pemain.erase(506)
		Jaringan.ruang.fase = "main"
		await tunggu(4.0)
		print("HASIL sedang main: pemain ", Jaringan.pemain.size())
		Jaringan.ruang.fase = "lobi"
		await tunggu(4.0)
		print("HASIL lobi: pemain ", Jaringan.pemain.size())
	else:
		Jaringan.putus.connect(func(k): print("HASIL tamu ditolak: ", k))
		for i in 3:
			await tunggu(3.0 if i == 0 else 4.0)
			Jaringan.gabung("127.0.0.1")
		await tunggu(1.5)
		print("HASIL tamu akhirnya masuk: ", Jaringan.aktif and Jaringan.pemain.has(Jaringan.saya), " pemain ", Jaringan.pemain.size())
	usai()


## Mencari ruang tanpa pesan siaran, seperti di iPhone. ke=0 tuan rumah, ke=1 pencari. siar=1 memakai siaran.
func temu() -> void:
	ke = int(arg.get("ke", "0"))
	Jaringan.pakai_siaran = arg.get("siar", "0") == "1"
	Simpan.nama = "Bot%d" % ke
	if ke == 0:
		print("HASIL ruang dibuat ", Jaringan.buat_ruang("tim"), " siaran ", Jaringan.pakai_siaran)
		await tunggu(9.0)
		Jaringan.keluar()
		await tunggu(5.0)
	else:
		await tunggu(1.5)
		var t := Time.get_ticks_msec()
		var hilang := [0]
		Jaringan.dengar(true)
		while Jaringan.ditemukan.is_empty() and Time.get_ticks_msec() - t < 8000:
			await get_tree().process_frame
		print("HASIL ditemukan dalam %d ms: %s" % [Time.get_ticks_msec() - t, Jaringan.ditemukan])
		var m := Time.get_ticks_msec()
		while Time.get_ticks_msec() - m < 5000:
			await get_tree().process_frame
			hilang[0] += int(Jaringan.ditemukan.is_empty())
		print("HASIL selama 5 detik: %d bingkai tanpa ruang" % hilang[0])
		await tunggu(7.0)
		print("HASIL setelah ruang ditutup: ", Jaringan.ditemukan)
	for x in [["192.168.1.7", "192.168.1.255"], ["172.20.10.1", "172.20.10.15"], ["10.0.3.9", "10.0.255.255"]]:
		var a := Jaringan.tetangga(x[0], x[1])
		print("HASIL tetangga %s: %d alamat, %s sampai %s" % [x[0], a.size(), a[0], a[-1]])
	usai()


## iPhone tiruan: rekaman kamera dan arah masuk lewat kode asli iPhone (folder ios), lalu dibandingkan
## dengan gambar yang seharusnya. Orang yang terlihat di rekaman dicari dengan mesin Vision.
const ORANG_REKAMAN := [
	[Rect2(0.280, 0.450, 0.090, 0.330), Rect2(0.490, 0.465, 0.060, 0.210), Rect2(0.695, 0.443, 0.100, 0.385)],
	[Rect2(0.263, 0.655, 0.036, 0.345), Rect2(0.683, 0.660, 0.097, 0.340), Rect2(0.920, 0.672, 0.080, 0.250)]]


func iphone() -> void:
	var h: Object = Alat.plugin
	var map := OS.get_environment("LASKAR_TIRU") + "/"
	if h == null and arg.has("coba"):      # mencoba uji ini sendiri di komputer
		h = HpTiruan.new()
		map = HpTiruan.D
	var gambar := DisplayServer.get_name() != "headless"
	if h == null:
		print("HASIL iphone: kode iPhone tidak termuat")
		return usai()
	var arah: Array = JSON.parse_string(FileAccess.get_file_as_string(map + "arah.json"))
	print("HASIL iphone sistem %s, izin %s, sensor %s, alamat %s, layar %s, aman %s" % [OS.get_name(), h.punyaIzinKamera(), h.mulaiSensor(), h.alamatJaringan(), DisplayServer.window_get_size(), DisplayServer.get_display_safe_area()])
	h.jagaLayar(true)
	h.getar(20, 0.5)
	h.getar(120, 0.8)
	h.kedipSenter(60)
	h.dengarSiaran(true)
	for x in ["menu", "lobi", "ruang"]:
		if x == "ruang":
			print("HASIL iphone membuat ruang ", Jaringan.buat_ruang("tim"), " kode ", Jaringan.kode_ruang())
		utama.layar.buka(x)
		await tunggu(1.5)
		if gambar:
			await potret("iphone_" + x)
	Jaringan.keluar()
	Alat.plugin = null
	var p: Permainan = await _latihan()
	p.hud.visible = false
	var a: Array = []
	var g: Array = []
	for x in arah:
		Alat.tiru_menoleh = Vector2(x.yaw, x.pitch)
		Alat.tiru_miring = x.roll
		if gambar:
			await tunggu(1.5)
			a.append(await ambil())
	p.selesai.emit("menu")
	await tunggu(0.5)
	Alat.plugin = h
	h.tiruPilih(0, false)
	p = await _latihan()
	p.hud.visible = false
	h.aturPendeteksi(true)
	for k in 2:
		for i in arah.size():
			h.tiruPilih(i, k == 1)
			await tunggu(2.5)
			var benar := Basis(Vector3.UP, arah[i].yaw) * Basis(Vector3.RIGHT, arah[i].pitch) * Basis(Vector3.BACK, arah[i].roll)
			var rekam: PackedByteArray = FileAccess.get_file_as_bytes(map + "%d_y.raw" % i)
			var tiba: PackedByteArray = h.gambarY()
			var beda := 0
			for n in range(0, mini(rekam.size(), tiba.size()), 991):
				beda = maxi(beda, absi(rekam[n] - tiba[tiba.size() - 1 - n if k == 1 else n]))
			print("HASIL iphone arah %d terbalik %s: salah arah kamera %.3f derajat, salah arah HP %.3f derajat; gambar %d dari %d bait, beda terbesar %d; miring %.2f; balik %s; tunda %d ms; lebar pandang %.0f" % [i, k == 1,
				rad_to_deg((benar.inverse() * Alat.arah_gambar).get_rotation_quaternion().get_angle()), rad_to_deg((benar.inverse() * Alat.arah_kini).get_rotation_quaternion().get_angle()),
				tiba.size(), rekam.size(), beda, Alat.miring(), Alat.balik, Alat.tunda_ms, Alat.fov_h])
			if gambar:
				var m: Image = await ambil()
				print("HASIL iphone layar %d: beda warna rata-rata %.1f dari 255" % [i, _beda(a[i], m)])
				g.append_array([a[i].duplicate(), m])
			var kotak: Array = Alat.orang.map(func(o): return o.kotak)
			print("HASIL iphone pencari orang %s, terlihat %d: %s" % ["jalan" if h.pendeteksiSiap() else "TIDAK JALAN", kotak.size(), kotak])
			if i < ORANG_REKAMAN.size():
				for r in ORANG_REKAMAN[i]:
					var cocok := 0.0
					for q in kotak:
						cocok = maxf(cocok, r.intersection(q).get_area() / (r.get_area() + q.get_area() - r.intersection(q).get_area()))
					print("HASIL iphone orang di %.2f,%.2f: cocok %d%%" % [r.get_center().x, r.get_center().y, roundi(cocok * 100)])
	lembar("iphone", g, 4, 640)
	print("HASIL iphone selesai, gambar layar ", gambar)
	h.hentikanKamera()
	usai()


## Potret layar dalam bahasa Indonesia.
func indo() -> void:
	Kata.bahasa = "id"
	for x in ["menu", "gudang", "lobi", "aman", "kredit", "tata"]:
		utama.layar.buka(x)
		await tunggu(1.4)
		await potret("id_" + x)
	usai()


# ------------------------------------------------------------------ genggaman dari dekat
# genggam: tiap jangkar satu baris berisi empat sudut pandang. jangkar=pegang,depan jauh=0.42

var _kam: Camera3D
var _pentas: Node3D


func _studio() -> void:
	utama.layar.visible = false
	utama.layar.process_mode = Node.PROCESS_MODE_DISABLED
	if utama.panggung:
		utama.panggung.queue_free()
		utama.panggung = null
		utama.layar.panggung = null
	utama.suasana.dari_panorama(load("res://uji/tempat.jpg"), 1.0)
	_pentas = Node3D.new()
	add_child(_pentas)
	_kam = Camera3D.new()
	_kam.near = 0.01
	_kam.far = 10.0
	_kam.fov = 30.0
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.42, 0.46, 0.50)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_kam.environment = e
	_pentas.add_child(_kam)
	_kam.make_current()
	for x in [[Vector3(-50, 30, 0), 1.6], [Vector3(20, -120, 0), 0.9], [Vector3(-10, 170, 0), 0.8]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = x[0]
		l.light_energy = x[1]
		_pentas.add_child(l)
	RenderingServer.global_shader_parameter_set("skala_senjata", 1.0)


func _lihat(pusat: Vector3, dari: Vector3, jauh: float) -> void:
	_kam.global_position = pusat + dari.normalized() * jauh
	_kam.look_at(pusat, Vector3.UP)


func genggam() -> void:
	_studio()
	var jauh := float(arg.get("jauh", "0.42"))
	var ka := Tangan.buat(false)
	var ki := Tangan.buat(true)
	_pentas.add_child(ka)
	_pentas.add_child(ki)
	var daftar := punya()
	if not arg.has("senjata"):
		daftar += Data.URUTAN_GRANAT
	for id in daftar:
		var m := Bahan.model("senjata", id, false, true)
		_pentas.add_child(m)
		var bag := {}
		for n in ["Baut", "Magasin"]:
			bag[n] = m.find_child(n, true, false)
		var diam_b: Transform3D = bag.Baut.transform if bag.Baut else Transform3D.IDENTITY
		var g: Array = []
		var jk: Array = Genggaman.D[id].keys()
		if arg.has("jangkar"):
			jk = Array(String(arg.jangkar).split(","))
		for n in jk:
			if n == "_bola" or not Genggaman.D[id].has(n):
				continue
			var a := Tangan.pegangan(id, n)
			var kanan: bool = n in ["pegang", "tekan", "siaga", "baut0", "baut1", "bola"]
			var t := ka if kanan else ki
			var lain := ki if kanan else ka
			if bag.Baut:
				bag.Baut.transform = diam_b
			var geser := Transform3D.IDENTITY
			if n == "slide":
				bag.Baut.transform.origin.z += 0.042
				geser.origin.z = 0.042
			if n == "baut1":
				bag.Baut.transform.basis = Basis(Vector3.BACK, 1.10) * diam_b.basis
			if n.begins_with("baut"):
				var c: Array = Genggaman.D[id]._bola[n]
				geser.origin = Vector3(c[0], c[1], c[2])
			t.transform = geser * (a[0] as Transform3D)
			t.langsung(a[1])
			t.arahkan_siku(Vector3(0.20, -0.30, 0.42) if kanan else Vector3(-0.24, -0.34, 0.30))
			t.visible = true
			lain.visible = n in ["depan", "slide", "pin"] and Data.SENJATA.get(id, {}).get("kelas", "pistol") == "pistol"
			if lain.visible:
				var p := Tangan.pegangan(id, "bola" if n == "pin" else "pegang")
				lain.transform = p[0]
				lain.langsung(p[1])
				lain.arahkan_siku(Vector3(0.20, -0.30, 0.42))
			for d in [Vector3(1, 0.10, 0.15), Vector3(-1, 0.10, 0.15), Vector3(-0.35, -0.5, -1), Vector3(-0.35, 0.75, 1)]:
				_lihat(t.transform * Vector3(0, -0.085, -0.02), d, jauh)
				await get_tree().process_frame
				g.append(await ambil())
		lembar("t_" + id, g, 4, 480)
		m.queue_free()
	usai()
