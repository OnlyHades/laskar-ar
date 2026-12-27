extends Node
## Sambungan antar HP di Wi-Fi atau hotspot yang sama. Satu HP menjadi tuan rumah, tanpa internet.

signal berubah                                       ## daftar pemain atau ruang berubah
signal tersambung
signal putus(kunci: String)
signal ditemukan_baru
signal mulai_main
signal pesan(jenis: String, isi: Dictionary)         ## dari tuan rumah ke semua
signal pesan_tuan(dari: int, jenis: String, isi: Dictionary)

const PORT := 24567
const PORT_SIAR := 24568              ## tempat HP yang mencari mendengar kabar ruang
const PORT_TANYA := 24569             ## tempat tuan rumah mendengar pertanyaan "ada ruang?"
const TANYA := "LASKAR?"
const PALING_BANYAK := 8
const HURUF := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

var pemain := {}               ## id -> {nama, tim, siap, utama, pistol}
var ruang := {mode = "tim", fase = "lobi"}
var ditemukan := {}            ## alamat -> {nama, mode, jumlah, fase, waktu}
var saya := 0
var tuan := false
var aktif := false
var alamat := ""
var port := PORT
var port_siar := PORT_SIAR
var port_tanya := PORT_TANYA
## iPhone melarang pesan siaran ke seluruh Wi-Fi tanpa izin khusus dari Apple. Karena itu setiap HP juga
## bertanya langsung ke alamat tetangganya satu per satu, yang boleh di Android maupun iPhone.
var pakai_siaran := not OS.has_feature("ios")   # tidak lewat Alat supaya bisa diubah saat diuji
var _tetangga: Array = []
var _jeda_sapu := 0.0
var _jeda_ulang := 0.0
var _siar: PacketPeerUDP
var _dengar: PacketPeerUDP
var _jeda_siar := 0.0
var _sasaran: Array = []
var _alasan := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_disconnected.connect(_pergi)
	multiplayer.connected_to_server.connect(_masuk_server)
	multiplayer.connection_failed.connect(func(): _tutup("tak_ketemu"))
	multiplayer.server_disconnected.connect(func(): _tutup(_alasan if _alasan != "" else "putus"))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("port="):
			port = int(a.trim_prefix("port="))
			port_siar = port + 1
			port_tanya = port + 2


func info_saya() -> Dictionary:
	return {nama = Simpan.bersihkan(Simpan.nama), utama = Simpan.utama, pistol = Simpan.pistol, versi = Data.PROTOKOL}


# ------------------------------------------------------------------ alamat dan kode ruang

## [{ip, siaran}], Wi-Fi atau hotspot lebih dulu.
func alamat_saya() -> Array:
	var a: Array = []
	if Alat.plugin:
		for x in String(Alat.plugin.alamatJaringan()).split(",", false):
			var p := x.split("/")
			if p.size() == 2:
				a.append({ip = p[0], siaran = p[1]})
	if a.is_empty():
		for ip in IP.get_local_addresses():
			if ip.count(".") == 3 and not ip.begins_with("127.") and not ip.begins_with("169.254."):
				a.append({ip = ip, siaran = ip.get_slice(".", 0) + "." + ip.get_slice(".", 1) + "." + ip.get_slice(".", 2) + ".255"})
	a.sort_custom(func(x, y): return _nilai_ip(x.ip) > _nilai_ip(y.ip))
	return a


## Semua alamat yang mungkin dipakai HP lain di jaringan yang sama; .1 dulu karena biasanya itu pemilik hotspot.
static func tetangga(ip: String, siaran: String) -> Array:
	var p := ip.split(".")
	if p.size() != 4:
		return []
	var depan := "%s.%s.%s." % [p[0], p[1], p[2]]
	var akhir := 254
	if siaran.begins_with(depan):
		akhir = clampi(int(siaran.get_slice(".", 3)) - 1, 1, 254)
	var a: Array = []
	for i in range(1, akhir + 1):
		a.append(depan + str(i))
	return a


func _nilai_ip(ip: String) -> int:
	return 3 if ip.begins_with("192.168.") else (2 if ip.begins_with("10.") else (1 if ip.begins_with("172.") else 0))


static func ke_kode(ip: String) -> String:
	var p := ip.split(".")
	if p.size() != 4:
		return ""
	var n: int
	var jml: int
	if p[0] == "192" and p[1] == "168":
		n = int(p[2]) * 256 + int(p[3])
		jml = 4
	else:
		n = ((int(p[0]) * 256 + int(p[1])) * 256 + int(p[2])) * 256 + int(p[3])
		jml = 7
	var s := ""
	for i in jml:
		s = HURUF[n % 32] + s
		n /= 32
	return s


static func dari_kode(kode: String) -> String:
	kode = kode.strip_edges().to_upper().replace("0", "O").replace("1", "I").replace(" ", "").replace("-", "")
	var n := 0
	for c in kode:
		var i := HURUF.find(c)
		if i < 0:
			return ""
		n = n * 32 + i
	if kode.length() == 4 and n < 65536:
		return "192.168.%d.%d" % [n / 256, n % 256]
	if kode.length() == 7 and n < 4294967296:
		return "%d.%d.%d.%d" % [n >> 24, (n >> 16) & 255, (n >> 8) & 255, n & 255]
	return ""


func kode_ruang() -> String:
	return ke_kode(alamat)


# ------------------------------------------------------------------ membuat dan bergabung

func buat_ruang(mode: String) -> bool:
	keluar()
	var a := alamat_saya()
	if a.is_empty():
		return false
	var e := ENetMultiplayerPeer.new()
	if e.create_server(port, PALING_BANYAK - 1, 3) != OK:
		return false
	multiplayer.multiplayer_peer = e
	alamat = a[0].ip
	_sasaran = a.map(func(x): return x.siaran)
	saya = 1
	tuan = true
	aktif = true
	_alasan = ""
	ruang = {mode = mode, fase = "lobi"}
	pemain = {}
	_tambah(1, info_saya())
	pemain[1].siap = true
	_siar = PacketPeerUDP.new()
	_siar.set_broadcast_enabled(true)
	if _siar.bind(port_tanya) != OK:
		_siar.bind(0)
	_tetangga = []
	_jeda_sapu = 0.0
	berubah.emit()
	return true


func gabung(ip: String) -> bool:
	keluar()
	var e := ENetMultiplayerPeer.new()
	if ip == "" or e.create_client(ip, port, 3) != OK:
		return false
	multiplayer.multiplayer_peer = e
	e.get_peer(1).set_timeout(0, 4000, 7000)
	alamat = ip
	tuan = false
	aktif = true
	_alasan = ""
	return true


func _masuk_server() -> void:
	saya = multiplayer.get_unique_id()
	_salam.rpc_id(1, info_saya())


func keluar() -> void:
	if _siar:
		_siar.close()
		_siar = null
	if multiplayer.multiplayer_peer and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	aktif = false
	tuan = false
	pemain = {}
	saya = 0


func _tutup(kunci: String) -> void:
	if not aktif:
		return
	keluar()
	putus.emit(kunci)


func _pergi(id: int) -> void:
	if tuan and pemain.has(id):
		pemain.erase(id)
		_kirim_daftar()
		pesan_tuan.emit(id, "pergi", {})


# ------------------------------------------------------------------ mencari ruang

func dengar(nyala: bool) -> void:
	if Alat.plugin:
		Alat.plugin.dengarSiaran(nyala)
	if nyala and _dengar == null:
		_dengar = PacketPeerUDP.new()
		if _dengar.bind(port_siar) != OK:
			_dengar = null
		ditemukan = {}
		_tetangga = []
		_jeda_sapu = 0.0
	elif not nyala and _dengar:
		_dengar.close()
		_dengar = null


func _kabar() -> PackedByteArray:
	return JSON.stringify({g = "LASKAR", v = Data.PROTOKOL, n = pemain[1].nama, m = ruang.mode, j = pemain.size(), f = ruang.fase}).to_utf8_buffer()


## Mengirim pesan ke alamat tetangga satu per satu, sedikit demi sedikit, lalu diulang tiap tiga detik.
func _sapu(s: PacketPeerUDP, isi: PackedByteArray, ke_port: int, delta: float) -> void:
	_jeda_sapu -= delta
	if _tetangga.is_empty() and _jeda_sapu <= 0.0:
		_jeda_sapu = 3.0
		for x in alamat_saya():
			_tetangga.append_array(tetangga(x.ip, x.siaran))
	for i in mini(8, _tetangga.size()):
		s.set_dest_address(_tetangga.pop_front(), ke_port)
		s.put_packet(isi)


func _process(delta: float) -> void:
	if tuan and _siar:
		for i in mini(32, _siar.get_available_packet_count()):
			var t := _siar.get_packet()
			if t.size() < 32 and t.get_string_from_utf8() == TANYA:
				_siar.set_dest_address(_siar.get_packet_ip(), _siar.get_packet_port())
				_siar.put_packet(_kabar())
		if not pakai_siaran:
			_sapu(_siar, _kabar(), port_siar, delta)
		_jeda_siar -= delta
		if _jeda_siar <= 0.0 and pakai_siaran:
			_jeda_siar = 1.0
			var b := _kabar()
			for s in _sasaran + ["255.255.255.255"]:
				_siar.set_dest_address(s, port_siar)
				_siar.put_packet(b)
	if _dengar:
		_sapu(_dengar, TANYA.to_utf8_buffer(), port_tanya, delta)
		_jeda_ulang -= delta
		if _jeda_ulang <= 0.0:
			_jeda_ulang = 1.0
			for ip in ditemukan:
				_dengar.set_dest_address(ip, port_tanya)
				_dengar.put_packet(TANYA.to_utf8_buffer())
		var ada := false
		while _dengar.get_available_packet_count() > 0:
			var p := _dengar.get_packet()
			var ip := _dengar.get_packet_ip()
			if p.size() > 400:
				continue
			var x = JSON.parse_string(p.get_string_from_utf8())
			if x is Dictionary and x.get("g") == "LASKAR":
				ditemukan[ip] = {nama = Simpan.bersihkan(str(x.get("n", ""))), mode = str(x.get("m", "tim")), jumlah = clampi(int(x.get("j", 1)), 1, 8), fase = str(x.get("f", "lobi")), versi = int(x.get("v", 0)), waktu = Time.get_ticks_msec()}
				ada = true
		for ip in ditemukan.keys():
			if Time.get_ticks_msec() - ditemukan[ip].waktu > 3500:
				ditemukan.erase(ip)
				ada = true
		if ada:
			ditemukan_baru.emit()


# ------------------------------------------------------------------ daftar pemain (tuan rumah yang menentukan)

func _tambah(id: int, x: Dictionary) -> void:
	var a := hitung_tim(0)
	var b := hitung_tim(1)
	var nama := Simpan.bersihkan(str(x.get("nama", "")))
	if nama == "":
		nama = "Laskar"
	var u: String = str(x.get("utama", "m4a1"))
	var p: String = str(x.get("pistol", "glock20"))
	pemain[id] = {
		nama = nama, tim = 0 if a <= b else 1, siap = false,
		utama = u if Data.SENJATA.has(u) and Data.utama(u) else "m4a1",
		pistol = p if Data.SENJATA.has(p) and not Data.utama(p) else "glock20",
	}


func hitung_tim(t: int) -> int:
	return pemain.values().filter(func(x): return x.tim == t).size()


@rpc("any_peer", "reliable")
func _salam(x: Dictionary) -> void:
	if not tuan:
		return
	var id := multiplayer.get_remote_sender_id()
	var tolak := ""
	if int(x.get("versi", 0)) != Data.PROTOKOL:
		tolak = "beda_versi"
	elif ruang.fase != "lobi":
		tolak = "sedang_main"
	elif pemain.size() >= PALING_BANYAK:
		tolak = "ruang_penuh"
	if tolak != "":
		_ditolak.rpc_id(id, tolak)
		get_tree().create_timer(0.6).timeout.connect(func():
			if tuan and multiplayer.get_peers().has(id):
				multiplayer.multiplayer_peer.disconnect_peer(id))
		return
	if pemain.has(id):
		return
	_tambah(id, x)
	_kirim_daftar()


@rpc("authority", "reliable")
func _ditolak(kunci: String) -> void:
	_alasan = kunci


func _kirim_daftar() -> void:
	_daftar.rpc(pemain, ruang)
	berubah.emit()


@rpc("authority", "reliable")
func _daftar(p: Dictionary, r: Dictionary) -> void:
	var baru := not pemain.has(saya)
	pemain = p
	ruang = r
	if baru and pemain.has(saya):
		tersambung.emit()
	berubah.emit()


## Mengubah pilihan diri sendiri: tim, siap, utama, pistol.
func ubah(kunci: String, nilai: Variant) -> void:
	if tuan:
		_terapkan(1, kunci, nilai)
	elif aktif:
		_minta.rpc_id(1, kunci, nilai)


@rpc("any_peer", "reliable")
func _minta(kunci: String, nilai: Variant) -> void:
	if tuan:
		_terapkan(multiplayer.get_remote_sender_id(), kunci, nilai)


func _terapkan(id: int, kunci: String, nilai: Variant) -> void:
	if not pemain.has(id) or ruang.fase != "lobi":
		return
	var x: Dictionary = pemain[id]
	match kunci:
		"tim":
			var t := clampi(int(nilai), 0, 1)
			if t != x.tim and hitung_tim(t) < 4:
				x.tim = t
		"siap":
			x.siap = bool(nilai) or id == 1
		"utama":
			if Data.SENJATA.has(nilai) and Data.utama(nilai):
				x.utama = nilai
		"pistol":
			if Data.SENJATA.has(nilai) and not Data.utama(nilai):
				x.pistol = nilai
	_kirim_daftar()


func ganti_mode(m: String) -> void:
	if tuan and ruang.fase == "lobi" and Data.MODE.has(m):
		ruang.mode = m
		_kirim_daftar()


## "" kalau boleh mulai, atau kunci teks alasannya.
func alasan_belum() -> String:
	if pemain.size() < 2:
		return "perlu_dua"
	if ruang.mode != "bebas" and (hitung_tim(0) == 0 or hitung_tim(1) == 0):
		return "tim_kosong"
	for id in pemain:
		if not pemain[id].siap:
			return "tunggu_siap"
	return ""


func mulai() -> void:
	if tuan and ruang.fase == "lobi" and alasan_belum() == "":
		ruang.fase = "main"
		_kirim_daftar()
		_mulai_semua.rpc()


@rpc("authority", "call_local", "reliable")
func _mulai_semua() -> void:
	mulai_main.emit()


func ke_lobi() -> void:
	if tuan:
		ruang.fase = "lobi"
		for id in pemain:
			pemain[id].siap = id == 1
		_kirim_daftar()


# ------------------------------------------------------------------ pesan dalam permainan

func ke_tuan(jenis: String, isi: Dictionary, wajib := true) -> void:
	if not aktif:
		return
	if tuan:
		pesan_tuan.emit(1, jenis, isi)
	elif wajib:
		_ke_tuan.rpc_id(1, jenis, isi)
	else:
		_ke_tuan_cepat.rpc_id(1, jenis, isi)


@rpc("any_peer", "reliable")
func _ke_tuan(jenis: String, isi: Dictionary) -> void:
	_terima(jenis, isi)


@rpc("any_peer", "unreliable", "call_remote", 1)
func _ke_tuan_cepat(jenis: String, isi: Dictionary) -> void:
	_terima(jenis, isi)


func _terima(jenis: String, isi: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if tuan and pemain.has(id):
		pesan_tuan.emit(id, jenis, isi)


func siarkan(jenis: String, isi: Dictionary, wajib := true) -> void:
	if not tuan:
		return
	if wajib:
		_ke_semua.rpc(jenis, isi)
	else:
		_ke_semua_cepat.rpc(jenis, isi)
	pesan.emit(jenis, isi)


@rpc("authority", "reliable")
func _ke_semua(jenis: String, isi: Dictionary) -> void:
	pesan.emit(jenis, isi)


@rpc("authority", "unreliable", "call_remote", 1)
func _ke_semua_cepat(jenis: String, isi: Dictionary) -> void:
	pesan.emit(jenis, isi)
