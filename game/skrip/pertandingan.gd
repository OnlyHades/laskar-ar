class_name Pertandingan
extends Permainan
## Melawan pemain lain di tempat nyata, 1 lawan 1 sampai 4 lawan 4.
## Setiap HP mengingat ke arah mana tiap pemain berada, lalu memperbaruinya dari orang yang terlihat kamera.

const JARAK_AWAL := 6.0

var wasit: Wasit
var mode := "tim"
var fase := "kunci"
var sisa := 0.0
var ronde := 1
var skor := [0, 0]
var papan := {}                    ## id -> [tumbang, gugur, darah, hidup]
var arah := {}                     ## id -> {yaw, tegak, jarak, waktu}: letak pemain dari HP ini
var peta := {}                     ## id -> {id lain -> yaw}: letak menurut HP lain
var antre: Array = []              ## pemain yang belum dikunci
var _jeda_arah := 0.0
var _waktu := 0.0
var _hitung_lama := 0
var _balik := 0.0
var _kunci_n := [0, 0]
var _tembakan_lain := {}
var saya := 0


func _mulai() -> void:
	saya = Jaringan.saya
	mode = Jaringan.ruang.mode
	dunia.senjata.boleh = false
	for id in Jaringan.pemain:
		papan[id] = [0, 0, Data.DARAH_PENUH, true]
	Jaringan.pesan.connect(_pesan)
	Jaringan.putus.connect(_putus)
	Alat.orang_baru.connect(_orang_baru)
	_siapkan_antrean()
	if Jaringan.tuan:
		wasit = Wasit.new()
		add_child(wasit)


func _putus(kunci: String) -> void:
	selesai.emit("putus:" + kunci)


func kawan(id: int) -> bool:
	return mode != "bebas" and Jaringan.pemain.has(id) and Jaringan.pemain[id].tim == Jaringan.pemain[saya].tim


func nama(id: int) -> String:
	return Jaringan.pemain[id].nama if Jaringan.pemain.has(id) else "?"


# ------------------------------------------------------------------ mengunci pemain

func _siapkan_antrean() -> void:
	antre = Jaringan.pemain.keys().filter(func(x): return x != saya)
	# lawan dulu, lalu kawan
	antre.sort_custom(func(a, b): return int(kawan(a)) < int(kawan(b)))
	hud.mode_kunci = not antre.is_empty()
	hud.lepas_semua()


func _kunci_sekarang() -> void:
	if antre.is_empty():
		return
	var id: int = antre[0]
	var d := dunia.arah_bidik()
	var jarak := JARAK_AWAL
	var o := _orang_dekat_tengah(9.0)
	if not o.is_empty():
		d = o.arah
		jarak = o.jarak
	elif Alat.di_hp() and Alat.plugin.pendeteksiSiap() and Alat.terang > 0.10:
		hud.beri_pesan("", Kata.k("kunci_tak_ada"), 1.2)
		Suara.main("klik_kosong", -4.0)
		return
	arah[id] = {yaw = yaw_dari(d), tegak = asin(d.y), jarak = jarak, waktu = _waktu, lihat = _waktu}
	Suara.main("kunci_target", -4.0)
	Alat.getar(40, 0.6)
	antre.pop_front()
	if antre.is_empty():
		hud.mode_kunci = false
		_kirim_arah()
		Jaringan.ke_tuan("kunci", {})


static func yaw_dari(d: Vector3) -> float:
	return atan2(d.x, -d.z)


static func arah_yaw(y: float, tegak := 0.0) -> Vector3:
	return Vector3(sin(y) * cos(tegak), sin(tegak), -cos(y) * cos(tegak))


# ------------------------------------------------------------------ orang yang terlihat kamera

## Kotak orang dari pendeteksi, dipindah ke arah kamera sekarang.
func _kotak_kini() -> Array:
	var h: Array = []
	if Time.get_ticks_msec() / 1000.0 - Alat.orang_waktu > 0.7:
		return h
	var f := Alat.sudut_zoom(Alat.fov_h, Alat.zoom)
	for o in Alat.orang:
		var k := Alat.pindah_kotak(o.kotak, Alat.orang_arah, Alat.orang_fov, dunia.kamera.global_basis, f)
		if k.size.x > 0.0:
			h.append({kotak = k, asli = o, id = o.get("id", 0), fov = f})
	return h


func _ukur(o: Dictionary) -> Dictionary:
	var k: Rect2 = o.kotak
	var atas := Alat.titik_ke_arah(Vector2(k.get_center().x, k.position.y), Alat.orang_arah, Alat.orang_fov)
	var tengah := Alat.titik_ke_arah(Vector2(k.get_center().x, k.position.y + minf(k.size.y * 0.35, k.size.x * 0.9)), Alat.orang_arah, Alat.orang_fov)
	var bawah := Alat.titik_ke_arah(Vector2(k.get_center().x, k.end.y), Alat.orang_arah, Alat.orang_fov)
	var utuh := k.position.y > 0.015 and k.end.y < 0.985
	var s := atas.angle_to(bawah)
	return {arah = tengah, utuh = utuh, jarak = clampf(Data.TINGGI_ORANG / (2.0 * tan(maxf(s, 0.02) * 0.5)), 1.0, 60.0)}


func _orang_dekat_tengah(derajat: float) -> Dictionary:
	var pilih := {}
	var dekat := deg_to_rad(derajat)
	if Time.get_ticks_msec() / 1000.0 - Alat.orang_waktu > 0.7:
		return {}
	for o in Alat.orang:
		var u := _ukur(o)
		var s := absf(angle_difference(yaw_dari(u.arah), yaw_dari(dunia.arah_bidik())))
		if s < dekat:
			dekat = s
			pilih = u
			if not u.utuh:
				pilih.jarak = minf(u.jarak, JARAK_AWAL)
	return pilih


## Mencocokkan orang yang terlihat dengan pemain yang sudah dikunci.
func _orang_baru(daftar: Array) -> void:
	if arah.is_empty() or fase == "kunci" and not antre.is_empty():
		return
	var pasangan: Array = []
	var ukur: Array = []
	for i in daftar.size():
		var u := _ukur(daftar[i])
		ukur.append(u)
		var y := yaw_dari(u.arah)
		for id in arah:
			var a: Dictionary = arah[id]
			var batas := deg_to_rad(minf(40.0, 11.0 + 9.0 * (_waktu - a.lihat)))
			if arah.size() == 1:
				batas = PI
			var s := absf(angle_difference(a.yaw, y))
			if s < batas:
				# dua orang yang segaris dibedakan lewat jaraknya
				if u.utuh:
					s += 0.12 * absf(log(u.jarak / maxf(a.jarak, 0.5)))
				pasangan.append([s, i, id])
	pasangan.sort_custom(func(a, b): return a[0] < b[0])
	var pakai_i := {}
	var pakai_id := {}
	for x in pasangan:
		if pakai_i.has(x[1]) or pakai_id.has(x[2]):
			continue
		pakai_i[x[1]] = true
		pakai_id[x[2]] = true
		daftar[x[1]]["id"] = x[2]
		var a2: Dictionary = arah[x[2]]
		var u2: Dictionary = ukur[x[1]]
		a2.yaw = a2.yaw + angle_difference(a2.yaw, yaw_dari(u2.arah)) * 0.6
		a2.tegak = lerpf(a2.tegak, asin(clampf(u2.arah.y, -1, 1)), 0.5)
		if u2.utuh:
			a2.jarak = lerpf(a2.jarak, u2.jarak, 0.2)
		a2.lihat = _waktu


## Letak pemain lain di dunia HP ini (setinggi dada).
func letak(id: int) -> Vector3:
	var a: Dictionary = arah[id]
	return arah_yaw(a.yaw, clampf(a.tegak, -0.6, 0.6)) * a.jarak


## Mengubah titik dari dunia HP pemain lain ke dunia HP ini.
func dari_pemain(id: int, titik: Vector3, hanya_arah := false) -> Vector3:
	if id == saya or not arah.has(id):
		return titik
	var a: Dictionary = arah[id]
	var beta: float = peta.get(id, {}).get(saya, NAN)
	var putar := 0.0
	if not is_nan(beta):
		putar = beta - a.yaw - PI
	# yaw_saya = yaw_dia - putar; sumbu Y Godot berputar berlawanan dengan yaw di sini
	var b := Basis(Vector3.UP, putar)
	return b * titik + (Vector3.ZERO if hanya_arah else arah_yaw(a.yaw) * a.jarak)


func _kirim_arah() -> void:
	var a := {}
	for id in arah:
		a[id] = snappedf(arah[id].yaw, 0.001)
	Jaringan.ke_tuan("arah", {a = a}, false)


# ------------------------------------------------------------------ menembak

func _ditekan(k: String) -> void:
	if fase == "kunci" and not antre.is_empty():
		if k == "tembak":
			_kunci_sekarang()
		elif k == "jeda":
			buka_jeda()
		return
	super(k)


func _menembak(id: String, butir: Array) -> void:
	tembakan += 1
	var asal := dunia.kamera.global_position
	var laras := dunia.moncong()
	var kotak := _kotak_kini()
	var pasti: bool = Alat.di_hp() and Alat.plugin.pendeteksiSiap() and Alat.terang > 0.10 or not Alat.di_hp()
	var f := Alat.sudut_zoom(Alat.fov_h, Alat.zoom)
	var per := {}
	for i in butir.size():
		var d := dunia.arah_tembak(butir[i])
		var h := _periksa_kena(d, kotak, f, pasti)
		if h.is_empty():
			var u := meleset(d)
			dunia.efek.jejak(laras, u, 2.2)
			if i < 3 and d.y < 0.25:
				dunia.efek.kena_benda(u, -d, false)
			continue
		var titik: Vector3 = asal + d * h.jarak
		dunia.efek.jejak(laras, titik, 2.4)
		dunia.efek.kena_orang(titik, -d)
		if h.id == 0 or not papan.has(h.id) or not papan[h.id][3]:
			continue
		if kawan(h.id):
			hud.beri_pesan("", Kata.k("kawan_kena"), 0.9)
			continue
		if not per.has(h.id):
			per[h.id] = [h.id, h.bagian, 0, h.jarak]
		per[h.id][2] += 1
		if h.bagian == "kepala":
			per[h.id][1] = "kepala"
	if not per.is_empty():
		kena += 1
	Jaringan.ke_tuan("tembak", {s = id, k = per.values()}, not per.is_empty())


func _periksa_kena(d: Vector3, kotak: Array, f: float, pasti: bool) -> Dictionary:
	var p := Alat.arah_ke_titik(d, dunia.kamera.global_basis, f)
	var pilih := {}
	var luas := 1e9
	for o in kotak:
		var k: Rect2 = o.kotak
		var g := k.grow_individual(k.size.x * 0.06 + 0.004, k.size.y * 0.02 + 0.004, k.size.x * 0.06 + 0.004, 0.0)
		if g.has_point(p) and k.get_area() < luas:
			var y := (p.y - k.position.y) / maxf(k.size.y, 0.001)
			var x := absf(p.x - k.get_center().x) / maxf(k.size.x, 0.001)
			var bagian := "badan"
			var tinggi_kepala := minf(0.17, k.size.x * float(Alat.ukuran.x) / Alat.ukuran.y * 0.55 / maxf(k.size.y, 0.001))
			if y < maxf(tinggi_kepala, 0.13):
				if x > 0.30:
					continue
				bagian = "kepala"
			elif y > 0.58:
				bagian = "kaki"
			luas = k.get_area()
			var id: int = o.id
			if id == 0:
				id = _terdekat(d, 24.0)
			var j: float = arah[id].jarak if arah.has(id) else _ukur(o.asli).jarak
			pilih = {id = id, bagian = bagian, jarak = j}
	if pilih.is_empty() and not pasti:
		# tanpa pendeteksi (gelap): pakai arah yang diingat
		for id in arah:
			var a: Dictionary = arah[id]
			var l := letak(id)
			if d.angle_to(l.normalized()) < atan(0.30 / a.jarak):
				return {id = id, bagian = "badan", jarak = a.jarak}
	return pilih


func _terdekat(d: Vector3, derajat: float) -> int:
	var pilih := 0
	var dekat := deg_to_rad(derajat)
	for id in arah:
		var s := absf(angle_difference(arah[id].yaw, yaw_dari(d)))
		if s < dekat:
			dekat = s
			pilih = id
	return pilih


# ------------------------------------------------------------------ granat dan obat

func _granat_dilempar(jenis: String, pos: Vector3, kec: Vector3) -> void:
	Jaringan.ke_tuan("granat", {j = jenis, p = pos, v = kec})


func _granat_meledak(g: Dictionary) -> void:
	if g.jenis != "granat" or g.milik != 0:
		return
	var k: Array = []
	for id in arah:
		if papan.has(id) and papan[id][3] and not kawan(id):
			var l := arah_yaw(arah[id].yaw) * float(arah[id].jarak)
			var j: float = Vector2(l.x - g.pos.x, l.z - g.pos.z).length()
			if j < Data.GRANAT.granat.jari:
				k.append([id, snappedf(j, 0.1)])
	var js := Vector2(g.pos.x, g.pos.z).length()
	if js < Data.GRANAT.granat.jari * 0.6:
		k.append([saya, snappedf(js * 1.6, 0.1)])
	Jaringan.ke_tuan("ledak", {k = k})


func _mulai_obat() -> void:
	Jaringan.ke_tuan("obat", {})


func _terobati() -> void:
	Jaringan.ke_tuan("obat_selesai", {})


# ------------------------------------------------------------------ kabar dari tuan rumah

func _pesan(jenis: String, x: Dictionary) -> void:
	match jenis:
		"fase":
			_fase(x)
		"keadaan":
			sisa = x.sisa
			skor = x.skor
			papan.merge(x.papan, true)
			if x.f == "main" and hidup and papan.has(saya) and papan[saya][3]:
				darah = papan[saya][2]
		"kunci":
			_kunci_n = [x.n, x.dari]
		"arah":
			if x.dari != saya and x.a is Dictionary:
				peta[x.dari] = x.a
		"tembakan":
			if x.dari != saya:
				_tembakan(x)
		"granat":
			if x.dari != saya and arah.has(x.dari):
				var d := dari_pemain(x.dari, x.p)
				var j: String = x.j
				terbangkan(j, d, dari_pemain(x.dari, x.v, true), x.dari, Data.GRANAT[j].sumbu)
				if j == "granat" and arah[x.dari].jarak < 14.0 and not kawan(x.dari):
					hud.beri_pesan("", Kata.k("granat_awas"), 1.2)
		"luka":
			if x.ke == saya:
				var a := arah_yaw(arah[x.dari].yaw) if arah.has(x.dari) else -dunia.arah_bidik()
				terluka(x.n, a)
				darah = x.darah
			if x.dari == saya and x.ke != saya:
				hud.kena(2 if x.b == "kepala" else 1)
				Suara.main("kena_kepala" if x.b == "kepala" else "kena", -5.0)
			if papan.has(x.ke):
				papan[x.ke][2] = x.darah
		"darah":
			if x.id == saya:
				darah = x.darah
		"gugur":
			_kabar_gugur(x)
		"hidup":
			if papan.has(x.id):
				papan[x.id][3] = true
				papan[x.id][2] = Data.DARAH_PENUH
			if x.id == saya:
				_hidup_lagi()
		"pergi":
			papan.erase(x.id)
			arah.erase(x.id)
			antre.erase(x.id)
			hud.beri_kabar("%s ←" % x.nama, Ui.REDUP)
			if fase == "kunci" and hud.mode_kunci and antre.is_empty():
				hud.mode_kunci = false
				Jaringan.ke_tuan("kunci", {})


func _fase(x: Dictionary) -> void:
	fase = x.f
	sisa = x.sisa
	ronde = x.ronde
	skor = x.skor
	papan.merge(x.papan, true)
	match fase:
		"hitung":
			_hitung_lama = 0
			_hidup_lagi()
			dunia.senjata.boleh = false
			if mode == "eliminasi":
				hud.beri_pesan(Kata.k("ronde", ronde), "", 1.5)
		"main":
			dunia.senjata.boleh = true
			hud.beri_pesan(Kata.k("ayo"), "", 1.2)
			Suara.main("peluit", -3.0)
		"jeda":
			dunia.senjata.boleh = false
			var m: int = x.get("menang", -1)
			hud.beri_pesan(Kata.k("seri") if m < 0 else (Kata.k("menang") if m == Jaringan.pemain[saya].tim else Kata.k("kalah")), "%d : %d" % [skor[0], skor[1]], 3.0)
		"selesai":
			dunia.senjata.boleh = false
			hud.lepas_semua()
			_tamat(x.get("menang", -1))


func _tembakan(x: Dictionary) -> void:
	if not arah.has(x.dari):
		return
	var asal := letak(x.dari)
	var j: float = arah[x.dari].jarak
	var kelas: String = Data.SENJATA[x.s].kelas
	var n: String = "tembak_" + x.s if j < 7.0 else "jauh_" + {"smg": "pistol"}.get(kelas, kelas)
	Suara.di(n, asal, 3.0 if j < 7.0 else 5.0)
	var saya_kena := false
	for h in x.k:
		if h is Array and h.size() > 0 and int(h[0]) == saya:
			saya_kena = true
	var mata := dunia.kamera.global_position
	var ujung := asal + Vector3(0, -0.05, 0)
	if saya_kena:
		dunia.efek.jejak(ujung, mata + Vector3(randf_range(-0.1, 0.1), -0.2, 0), 3.0, 0.028, 190.0)
	elif not kawan(x.dari) and randf() < 0.7:
		# peluru lawan yang meleset terdengar lewat di dekat telinga
		var geser := Vector3(randf_range(-1.6, 1.6), randf_range(-0.2, 1.2), randf_range(-1.6, 1.6))
		var d := (mata + geser - ujung).normalized()
		dunia.efek.jejak(ujung, ujung + d * (j + 14.0), 2.6, 0.026, 190.0)
		if geser.length() < 1.4:
			Suara.main("peluru_lewat", -6.0)


func _kabar_gugur(x: Dictionary) -> void:
	skor = x.skor
	if papan.has(x.ke):
		papan[x.ke][1] = x.gugur
		papan[x.ke][3] = false
		papan[x.ke][2] = 0
	if papan.has(x.dari):
		papan[x.dari][0] = x.bunuh
	var s: String = Data.SENJATA[x.s].nama if Data.SENJATA.has(x.s) else Data.GRANAT[x.s].nama
	var w := Ui.TEKS
	if x.dari == saya:
		w = Ui.AKSEN
	elif x.ke == saya:
		w = Ui.MERAH
	hud.beri_kabar("%s  [%s]  %s" % [nama(x.dari), s, nama(x.ke)] if x.ke != x.dari else "%s  [%s]" % [nama(x.ke), s], w)
	if x.dari == saya and x.ke != saya:
		Simpan.jumlah.tumbang += 1
		hud.kena(3)
		hud.beri_pesan(Kata.k("tumbang", nama(x.ke)), Kata.k("kepala") if x.b == "kepala" else "", 1.5)
		Suara.main("kena_mati", -3.0)
	if x.ke == saya:
		Simpan.jumlah.gugur += 1
		hidup = false
		darah = 0
		_balik = _waktu + Data.MODE[mode].balik
		hud.lepas_semua()
		hud.gugur = true
		dunia.senjata.gugur()
		dunia.gelap_mau = 0.55
		Alat.getar(350, 1.0)
		hud.set_meta("oleh", nama(x.dari))


func _hidup_lagi() -> void:
	var tadi := hidup
	hidup = true
	darah = Data.DARAH_PENUH
	hud.gugur = false
	dunia.gelap_mau = 0.0
	if not tadi or fase == "hitung":
		var q: Dictionary = Jaringan.pemain[saya]
		dunia.senjata.bekali(q.utama, q.pistol)
		Suara.main("ganti_senjata", -4.0)


# ------------------------------------------------------------------ setiap bingkai

func _jalan(delta: float) -> void:
	_waktu += delta
	_jeda_arah -= delta
	if _jeda_arah <= 0.0 and not arah.is_empty():
		_jeda_arah = 0.5
		_kirim_arah()
	if fase == "main":
		sisa = maxf(0.0, sisa - delta)
	hud.atas = "%d:%02d" % [int(sisa) / 60, int(sisa) % 60] if fase == "main" else ""
	if mode == "bebas":
		hud.atas_kiri = str(papan[saya][0]) if papan.has(saya) else "0"
		var u := 0
		for id in papan:
			if id != saya:
				u = maxi(u, papan[id][0])
		hud.atas_kanan = str(u)
		hud.warna_kiri = Ui.AKSEN
		hud.warna_kanan = Ui.REDUP
	else:
		hud.atas_kiri = str(skor[0])
		hud.atas_kanan = str(skor[1])
		hud.warna_kiri = Ui.MERAH
		hud.warna_kanan = Ui.BIRU
	if fase == "kunci":
		if not antre.is_empty():
			var id: int = antre[0]
			hud.pesan = nama(id)
			hud.pesan_kecil = "%s  ·  %s" % [Kata.k("kunci_kawan") if kawan(id) else Kata.k("kunci_lawan"), Kata.k("kunci_isi", nama(id))]
		else:
			hud.pesan = ""
			hud.pesan_kecil = Kata.k("kunci_tunggu", [_kunci_n[0], Jaringan.pemain.size()])
		hud._pesan_t = 1.0
		hud._pesan_lama = 2.0
	elif fase == "hitung":
		sisa -= delta
		var n := ceili(sisa - 0.5)
		if n != _hitung_lama and n > 0 and n <= 3:
			_hitung_lama = n
			hud.beri_pesan(str(n), "", 0.95)
			Suara.main("hitung", -4.0)
	if hud.gugur:
		var s := ceili(_balik - _waktu)
		hud.gugur_teks = Kata.k("ditembak", hud.get_meta("oleh", "?"))
		hud.pesan = ""
		hud.pesan_kecil = Kata.k("lihat") if mode == "eliminasi" else Kata.k("kembali_dlm", maxi(1, s))
		hud._pesan_t = 1.0
		hud._pesan_lama = 2.0
	# nama kawan di atas kepala, dan warna bidikan
	hud.tanda = []
	for id in arah:
		if kawan(id) and papan.has(id):
			hud.tanda.append({arah = arah_yaw(arah[id].yaw, clampf(arah[id].tegak + 0.35 / arah[id].jarak * 2.0, -0.6, 0.6)), warna = Ui.HIJAU if papan[id][3] else Ui.REDUP, teks = nama(id), tepi = false})
	hud.sasaran = 0
	if fase in ["main", "hitung", "kunci"]:
		var f := Alat.sudut_zoom(Alat.fov_h, Alat.zoom)
		var h := _periksa_kena(dunia.arah_bidik(), _kotak_kini(), f, true)
		if not h.is_empty():
			var tebal := dunia.efek.tebal_asap(dunia.kamera.global_position, dunia.arah_bidik() * h.jarak)
			if tebal < 0.4:
				hud.sasaran = 2 if h.id != 0 and kawan(h.id) else 1


# ------------------------------------------------------------------ jeda dan hasil

func _isi_jeda(k: VBoxContainer) -> void:
	k.add_child(_papan_skor())
	if fase != "selesai":
		var b := Ui.tombol(Kata.k("kunci_ulang"))
		b.pressed.connect(func():
			tutup_jeda()
			_kunci_ulang())
		k.add_child(b)


var _ulang := false


## Mengunci ulang tanpa menghentikan pertandingan orang lain.
func _kunci_ulang() -> void:
	if fase == "kunci":
		arah = {}
		_siapkan_antrean()
		return
	# arah lama dihapus; orang berikutnya di tengah layar dikunci satu per satu
	_ulang = true
	var lama := fase
	arah = {}
	_siapkan_antrean()
	fase = "kunci"
	while is_inside_tree() and not antre.is_empty():
		await get_tree().process_frame
	_ulang = false
	if is_inside_tree() and fase == "kunci":
		fase = lama


func _papan_skor() -> Control:
	var h := Ui.baris(18)
	var id2 := papan.keys()
	id2.sort_custom(func(a, b): return papan[a][0] > papan[b][0] if papan[a][0] != papan[b][0] else papan[a][1] < papan[b][1])
	var grup: Array = [[-1, id2]] if mode == "bebas" else [[0, []], [1, []]]
	if mode != "bebas":
		for id in id2:
			if Jaringan.pemain.has(id):
				grup[Jaringan.pemain[id].tim][1].append(id)
	for g in grup:
		var p := Ui.panel(Ui.PANEL, Vector4(18, 12, 18, 12))
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.custom_minimum_size = Vector2(400, 0)
		var k := Ui.kolom(4)
		p.add_child(k)
		var a := Ui.baris()
		a.add_child(Ui.teks(Kata.k("bebas") if g[0] < 0 else "%s  %d" % [Kata.k("merah") if g[0] == 0 else Kata.k("biru"), skor[g[0]]], 22, Ui.AKSEN if g[0] < 0 else Ui.tim(g[0]), 780))
		a.add_child(Ui.celah())
		a.add_child(Ui.teks("%s / %s" % [Kata.k("bunuh"), Kata.k("mati")], 16, Ui.REDUP))
		k.add_child(a)
		for id in g[1]:
			var b := Ui.baris()
			b.add_child(Ui.teks(nama(id), 23, Ui.AKSEN if id == saya else Ui.TEKS, 620))
			b.add_child(Ui.celah())
			b.add_child(Ui.teks("%d / %d" % [papan[id][0], papan[id][1]], 23, Ui.TEKS, 680))
			k.add_child(b)
		h.add_child(p)
	return h


func _tamat(pemenang: int) -> void:
	var menang: bool = pemenang == (saya if mode == "bebas" else Jaringan.pemain[saya].tim)
	Simpan.jumlah.main += 1
	if menang:
		Simpan.jumlah.menang += 1
	Simpan.tulis()
	Suara.main("menang" if menang else "kalah", -3.0)
	dunia.gelap_mau = 0.45
	await get_tree().create_timer(1.0).timeout
	if menu:
		menu.queue_free()
	hud.visible = false
	menu = _tirai(880)
	menu.set_meta("tamat", true)
	var k: VBoxContainer = menu.get_meta("kolom")
	k.add_child(Ui.teks(Kata.k("seri") if pemenang < 0 else (Kata.k("menang") if menang else Kata.k("kalah")), 60, Ui.TEKS if pemenang < 0 else (Ui.AKSEN if menang else Ui.MERAH), 800, true))
	if mode == "bebas" and pemenang > 0:
		k.add_child(Ui.teks(nama(pemenang), 30, Ui.TEKS, 650, true))
	k.add_child(_papan_skor())
	k.add_child(Ui.celah(0, 6))
	var h := Ui.baris(14)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var a := Ui.tombol(Kata.k("keluar"))
	a.custom_minimum_size.x = 260
	a.pressed.connect(func(): selesai.emit("menu"))
	h.add_child(a)
	var b := Ui.tombol(Kata.k("lanjut"), true)
	b.custom_minimum_size.x = 260
	b.pressed.connect(func(): selesai.emit("lobi"))
	h.add_child(b)
	k.add_child(h)
