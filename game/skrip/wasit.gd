class_name Wasit
extends Node
## Hanya berjalan di HP tuan rumah: menghitung darah, skor, waktu, dan memeriksa setiap tembakan.

const LINDUNG := 1.8               ## detik kebal setelah kembali bermain

var mode := "tim"
var fase := "kunci"                ## kunci, hitung, main, jeda, selesai
var sisa := 0.0
var ronde := 1
var skor := [0, 0]
var p := {}                        ## id -> keadaan pemain
var _jeda_kabar := 0.0
var _waktu := 0.0


func _ready() -> void:
	mode = Jaringan.ruang.mode
	for id in Jaringan.pemain:
		p[id] = _baru(Jaringan.pemain[id])
	Jaringan.pesan_tuan.connect(_pesan)
	_kabari_fase()


func _baru(x: Dictionary) -> Dictionary:
	return {tim = x.tim, nama = x.nama, darah = Data.DARAH_PENUH, hidup = true, balik = 0.0, kebal = 0.0, bunuh = 0, gugur = 0, kunci = 0, sudah = false, obat = Data.OBAT.jumlah, granat = {granat = 2, kilat = 2, asap = 2}, ledak = 0, terakhir = {}, sembuh = 0.0}


func lawan(a: int, b: int) -> bool:
	return a != b and (mode == "bebas" or p[a].tim != p[b].tim)


func _pesan(id: int, jenis: String, isi: Dictionary) -> void:
	if not p.has(id):
		return
	var x: Dictionary = p[id]
	match jenis:
		"pergi":
			p.erase(id)
			Jaringan.siarkan("pergi", {id = id, nama = x.nama})
			if fase != "selesai":
				_periksa_sisa()
			if fase == "kunci":
				_periksa_kunci()
		"kunci":
			x.sudah = true
			_periksa_kunci()
		"tembak":
			_tembak(id, x, isi)
		"granat":
			var j := str(isi.get("j", ""))
			if fase == "main" and x.hidup and x.granat.get(j, 0) > 0 and isi.get("p") is Vector3 and isi.get("v") is Vector3:
				x.granat[j] -= 1
				if j == "granat":
					x.ledak += 1
				Jaringan.siarkan("granat", {dari = id, j = j, p = isi.p, v = (isi.v as Vector3).limit_length(16.0)})
		"ledak":
			if x.ledak > 0 and fase == "main":
				x.ledak -= 1
				var k = isi.get("k", [])
				if k is Array:
					for h in k.slice(0, 8):
						if h is Array and h.size() >= 2 and p.has(int(h[0])) and (int(h[0]) == id or lawan(id, int(h[0]))):
							_lukai(int(h[0]), id, Data.kerusakan_granat("granat", maxf(0.0, float(h[1]))), "granat", "badan")
		"obat":
			if fase == "main" and x.hidup and x.obat > 0:
				x.obat -= 1
				x.sembuh = _waktu + Data.OBAT.lama * 0.8
		"obat_selesai":
			if fase == "main" and x.hidup and x.sembuh > 0.0 and _waktu >= x.sembuh:
				x.sembuh = 0.0
				x.darah = mini(Data.DARAH_PENUH, x.darah + Data.OBAT.pulih)
				Jaringan.siarkan("darah", {id = id, darah = x.darah})
		"arah":
			Jaringan.siarkan("arah", {dari = id, a = isi.get("a", {})}, false)


func _tembak(id: int, x: Dictionary, isi: Dictionary) -> void:
	var s := str(isi.get("s", ""))
	if fase != "main" or not x.hidup or not Data.SENJATA.has(s):
		return
	var q: Dictionary = Jaringan.pemain.get(id, {})
	if q.is_empty() or (s != q.utama and s != q.pistol):
		return
	# laju tembak: tabungan kecil supaya paket yang datang bersamaan tetap diterima
	var t: Dictionary = x.terakhir
	var jeda := Data.jeda(s) * 0.92
	var tab: float = minf(4.0, t.get(s + "_n", 4.0) + (_waktu - t.get(s, 0.0)) / jeda)
	if tab < 1.0:
		return
	t[s + "_n"] = tab - 1.0
	t[s] = _waktu
	x.kebal = 0.0
	Jaringan.siarkan("tembakan", {dari = id, s = s, k = isi.get("k", [])}, false)
	var k = isi.get("k", [])
	if not k is Array:
		return
	var butir: int = Data.SENJATA[s].get("butir", 1)
	for h in k.slice(0, 4):
		if not (h is Array and h.size() >= 4):
			continue
		var ke := int(h[0])
		if not p.has(ke) or not lawan(id, ke):
			continue
		var n := clampi(int(h[2]), 1, butir)
		butir -= n
		_lukai(ke, id, Data.kerusakan(s, str(h[1]), clampf(float(h[3]), 1.0, 300.0), n), s, str(h[1]))
		if butir <= 0:
			break


func _lukai(ke: int, dari: int, jumlah: int, senjata: String, bagian: String) -> void:
	var x: Dictionary = p[ke]
	if not x.hidup or jumlah <= 0 or _waktu < x.kebal:
		return
	x.darah = maxi(0, x.darah - jumlah)
	Jaringan.siarkan("luka", {ke = ke, dari = dari, n = jumlah, darah = x.darah, b = bagian})
	if x.darah > 0:
		return
	x.hidup = false
	x.gugur += 1
	x.sembuh = 0.0
	x.balik = _waktu + Data.MODE[mode].balik
	if ke != dari and p.has(dari):
		p[dari].bunuh += 1
		if mode == "tim":
			skor[p[dari].tim] += 1
	Jaringan.siarkan("gugur", {ke = ke, dari = dari, s = senjata, b = bagian, bunuh = p[dari].bunuh if p.has(dari) else 0, gugur = x.gugur, skor = skor})
	_periksa_menang(dari)


func _periksa_menang(dari: int) -> void:
	match mode:
		"tim":
			for t in 2:
				if skor[t] >= Data.MODE.tim.skor:
					_usai(t)
		"bebas":
			if p.has(dari) and p[dari].bunuh >= Data.MODE.bebas.skor:
				_usai(dari)
		"eliminasi":
			_periksa_ronde()


func _hidup_tim(t: int) -> int:
	return p.values().filter(func(x): return x.tim == t and x.hidup).size()


func _periksa_ronde() -> void:
	if fase != "main":
		return
	var a := _hidup_tim(0)
	var b := _hidup_tim(1)
	if a > 0 and b > 0:
		return
	_ronde_usai(-1 if a == b else (0 if a > 0 else 1))


func _ronde_usai(t: int) -> void:
	if t >= 0:
		skor[t] += 1
		if skor[t] >= Data.MODE.eliminasi.ronde:
			_usai(t)
			return
	fase = "jeda"
	sisa = 4.0
	_kabari_fase({menang = t})


## Pemain keluar: jangan biarkan permainan menunggu selamanya.
func _periksa_sisa() -> void:
	if p.size() < 2:
		_usai(p.keys()[0] if mode == "bebas" and p.size() == 1 else (p.values()[0].tim if p.size() == 1 else -1))
	elif mode != "bebas":
		for t in 2:
			if p.values().filter(func(x): return x.tim == t).is_empty():
				_usai(1 - t)
				return
		if mode == "eliminasi":
			_periksa_ronde()


func _periksa_kunci() -> void:
	if fase != "kunci":
		return
	var n := p.values().filter(func(x): return x.sudah).size()
	Jaringan.siarkan("kunci", {n = n, dari = p.size()})
	if n >= p.size() and n > 1:
		_hitung_mundur()


func _hitung_mundur() -> void:
	fase = "hitung"
	sisa = 3.6
	for id in p:
		var x: Dictionary = p[id]
		x.darah = Data.DARAH_PENUH
		x.hidup = true
		x.obat = Data.OBAT.jumlah
		x.granat = {granat = 2, kilat = 2, asap = 2}
		x.ledak = 0
		x.terakhir = {}
	_kabari_fase()


func _usai(pemenang: int) -> void:
	if fase == "selesai":
		return
	fase = "selesai"
	sisa = 0.0
	_kabari_fase({menang = pemenang})


func _papan() -> Dictionary:
	var h := {}
	for id in p:
		h[id] = [p[id].bunuh, p[id].gugur, p[id].darah, p[id].hidup]
	return h


func _kabari_fase(lebih := {}) -> void:
	var x := {f = fase, sisa = sisa, ronde = ronde, skor = skor, papan = _papan(), mode = mode}
	x.merge(lebih, true)
	Jaringan.siarkan("fase", x)


func _process(delta: float) -> void:
	_waktu += delta
	match fase:
		"hitung":
			sisa -= delta
			if sisa <= 0.0:
				fase = "main"
				sisa = Data.MODE[mode].menit * 60.0
				_kabari_fase()
		"jeda":
			sisa -= delta
			if sisa <= 0.0:
				ronde += 1
				_hitung_mundur()
		"main":
			sisa -= delta
			for id in p:
				var x: Dictionary = p[id]
				if not x.hidup and mode != "eliminasi" and _waktu >= x.balik:
					x.hidup = true
					x.darah = Data.DARAH_PENUH
					x.kebal = _waktu + LINDUNG
					x.obat = Data.OBAT.jumlah
					x.granat = {granat = 2, kilat = 2, asap = 2}
					Jaringan.siarkan("hidup", {id = id})
			if sisa <= 0.0:
				_waktu_habis()
	_jeda_kabar -= delta
	if _jeda_kabar <= 0.0 and fase in ["main", "hitung", "jeda"]:
		_jeda_kabar = 0.5
		Jaringan.siarkan("keadaan", {f = fase, sisa = sisa, skor = skor, papan = _papan()}, false)


func _waktu_habis() -> void:
	match mode:
		"tim":
			_usai(-1 if skor[0] == skor[1] else (0 if skor[0] > skor[1] else 1))
		"bebas":
			var u := p.keys()
			u.sort_custom(func(a, b): return p[a].bunuh > p[b].bunuh)
			_usai(-1 if u.size() > 1 and p[u[0]].bunuh == p[u[1]].bunuh else u[0])
		"eliminasi":
			var d := [0, 0]
			for x in p.values():
				if x.hidup:
					d[x.tim] += x.darah
			_ronde_usai(-1 if d[0] == d[1] else (0 if d[0] > d[1] else 1))
