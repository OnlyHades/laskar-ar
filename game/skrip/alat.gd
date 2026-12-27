extends Node
## Mata dan rasa gerak permainan: kamera, sensor, dan pendeteksi orang di HP.
## Di komputer semuanya ditiru: tetikus untuk menoleh, panorama untuk tempat, dan orang tiruan.

signal izin(boleh: bool)
signal kamera_gagal(sebab: String)
signal orang_baru(daftar: Array)

var plugin: Object = null
var iphone := OS.has_feature("ios")
var ada_kamera := false
var kamera_nyala := false
var arah_gambar := Basis.IDENTITY   ## arah kamera saat gambar terakhir diambil
var arah_kini := Basis.IDENTITY     ## arah HP saat ini
var arah_lihat := Basis.IDENTITY    ## arah pandangan: arah HP saat ini, sejauh masih tertutup gambar kamera
var batas_putar := Vector2(0.04, 0.10)   ## sisa gambar di pinggir layar, mendatar dan tegak (radian)
var tan_layar := Vector2(0.6, 0.3)
var putaran := Vector3.ZERO         ## kecepatan putar di sumbu layar (radian/detik)
var fov_h := 65.0                   ## lebar pandang mendatar gambar, sebelum diperbesar
var zoom := 1.0                     ## perbesaran lensa pada gambar terakhir
var zoom_mau := 1.0
var balik := false
var terang := 0.45
var tunda_ms := 0.0
var ukuran := Vector2i(1280, 720)
var tex_y: ImageTexture
var tex_uv: ImageTexture
var nomor := -1
var orang: Array = []               ## hasil terakhir: [{kotak: Rect2, yakin}], ukuran 0..1 dari gambar
var orang_arah := Basis.IDENTITY
var orang_fov := 65.0
var orang_waktu := -10.0
var _nomor_orang := -1
var _nol := Basis.IDENTITY
var _sudah_nol := false

# tiruan di komputer
var tiru_menoleh := Vector2.ZERO    ## yaw, pitch
var tiru_miring := 0.0
var tiru_orang: Array = []          ## Vector3 kaki orang tiruan di dunia
var tiru_bebas := true              ## tetikus boleh memutar pandangan
var _lama := Basis.IDENTITY
var _jeda_orang := 0.0
var _senter_lagi := 0

const JEDA_SENTER := 350            ## milidetik; paling banyak 3 kedipan dalam satu detik, batas aman untuk orang yang peka cahaya
const LAMA_SENTER := 70


func _ready() -> void:
	process_priority = -100
	process_mode = Node.PROCESS_MODE_ALWAYS
	if Engine.has_singleton("LaskarPerangkat"):
		plugin = Engine.get_singleton("LaskarPerangkat")
		plugin.connect("izin_kamera", func(b): izin.emit(b))
		plugin.connect("kamera_gagal", func(s): kamera_gagal.emit(s))


func di_hp() -> bool:
	return plugin != null


func punya_izin() -> bool:
	return plugin.punyaIzinKamera() if plugin else true


func minta_izin() -> void:
	if plugin:
		plugin.mintaIzinKamera()
	else:
		izin.emit.call_deferred(true)


func mulai(cari_orang: bool) -> void:
	if plugin:
		plugin.mulaiSensor()
		if plugin.punyaIzinKamera():
			plugin.mulaiKamera()
			kamera_nyala = true
		plugin.aturPendeteksi(cari_orang)
		plugin.jagaLayar(true)
	_sudah_nol = false


func henti() -> void:
	if plugin:
		atur_zoom(1.0)
		plugin.aturPendeteksi(false)
		plugin.hentikanKamera()
		plugin.jagaLayar(false)
	kamera_nyala = false
	ada_kamera = false
	orang = []


## Menjadikan arah hadap sekarang sebagai arah utara permainan.
func nol_kan() -> void:
	_sudah_nol = false


func getar(ms: int, kuat := 0.6) -> void:
	if Simpan.getar and plugin:
		plugin.getar(ms, clampf(kuat, 0.05, 1.0))


func punya_senter() -> bool:
	return plugin.punyaSenter() if plugin else true


## Lampu flash HP berkedip bersama tembakan, kalau pemain menyalakannya.
func kedip_senter() -> void:
	if plugin == null or not Simpan.senter or Simpan.kilat_pelan:
		return
	var t := Time.get_ticks_msec()
	if t < _senter_lagi:
		return
	_senter_lagi = t + JEDA_SENTER
	plugin.kedipSenter(LAMA_SENTER)


func atur_zoom(z: float) -> void:
	zoom_mau = z
	if plugin:
		plugin.aturZoom(z)
	else:
		zoom = z


func _process(delta: float) -> void:
	if plugin:
		_dari_hp()
	else:
		_dari_tiruan(delta)
	arah_lihat = _putar_gambar() if ada_kamera else arah_gambar


func _dari_hp() -> void:
	var o: PackedFloat32Array = plugin.orientasi()
	if o.size() >= 7:
		var b := _ke_kamera(Quaternion(o[0], o[1], o[2], o[3]))
		if not _sudah_nol:
			# Hanya arah mendatar yang disetel ulang; atas tetap atas.
			var maju := -b.z
			if Vector2(maju.x, maju.z).length() > 0.2:
				_nol = Basis(Vector3.UP, -atan2(-maju.x, -maju.z))
				_sudah_nol = true
		arah_kini = _nol * b
		# sumbu HP tegak -> sumbu layar mendatar: kanan = -y, atas = +x, belakang = +z
		putaran = Vector3(-o[5], o[4], o[6])
	if not kamera_nyala:
		arah_gambar = arah_kini
		return
	var f: PackedFloat32Array = plugin.ambilBingkai(nomor)
	if f.size() >= 12:
		nomor = int(f[0])
		var u := Vector2i(int(f[1]), int(f[2]))
		var y := Image.create_from_data(u.x, u.y, false, Image.FORMAT_R8, plugin.gambarY())
		var uv := Image.create_from_data(u.x / 2, u.y / 2, false, Image.FORMAT_RG8, plugin.gambarUv())
		if tex_y == null or u != ukuran:
			tex_y = ImageTexture.create_from_image(y)
			tex_uv = ImageTexture.create_from_image(uv)
		else:
			tex_y.update(y)
			tex_uv.update(uv)
		ukuran = u
		balik = int(f[3]) == 180
		fov_h = f[4]
		zoom = f[5]
		arah_gambar = _nol * _ke_kamera(Quaternion(f[6], f[7], f[8], f[9]))
		terang = lerpf(terang, f[10], 0.15)
		tunda_ms = f[11]
		ada_kamera = true
	var d: PackedFloat32Array = plugin.orangTerlihat(_nomor_orang)
	if d.size() >= 9:
		_nomor_orang = int(d[0])
		var baru: Array = []
		for i in int(d[8]):
			var a := 9 + i * 5
			baru.append({kotak = Rect2(d[a], d[a + 1], d[a + 2] - d[a], d[a + 3] - d[a + 1]), yakin = d[a + 4]})
		_terima_orang(baru, _nol * _ke_kamera(Quaternion(d[1], d[2], d[3], d[4])), sudut_zoom(d[5], d[6]), d[7] > 0.5)


## Gambar kamera datang 30 kali per detik dan sedikit terlambat. Di antaranya gambar terakhir diputar
## mengikuti sensor, asalkan pinggir gambar tidak sampai terlihat.
func _putar_gambar() -> Basis:
	var q := (arah_gambar.inverse() * arah_kini).get_rotation_quaternion()
	if q.w < 0.0:
		q = -q
	var a := q.get_angle()
	if a < 0.00001:
		return arah_kini
	var p := q.get_axis() * a
	var pakai := maxf((absf(p.y) + absf(p.z) * tan_layar.y) / maxf(batas_putar.x, 0.0001), (absf(p.x) + absf(p.z) * tan_layar.x) / maxf(batas_putar.y, 0.0001))
	if pakai <= 1.0:
		return arah_kini
	return (arah_gambar * Basis(Quaternion(q.get_axis(), a / pakai))).orthonormalized()


## Arah HP (sumbu dunia Z ke atas) menjadi arah kamera mendatar (sumbu Y ke atas).
static func _ke_kamera(q: Quaternion) -> Basis:
	q = q.normalized()
	var ka := q * Vector3(0, -1, 0)
	var at := q * Vector3(1, 0, 0)
	var bl := q * Vector3(0, 0, 1)
	return Basis(Vector3(ka.x, ka.z, -ka.y), Vector3(at.x, at.z, -at.y), Vector3(bl.x, bl.z, -bl.y)).orthonormalized()


static func sudut_zoom(fov: float, z: float) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(fov) * 0.5) / maxf(z, 0.01)))


## Hasil "hanya tengah" tidak boleh menghapus orang yang terlihat di pinggir gambar.
func _terima_orang(baru: Array, arah: Basis, fov: float, hanya_tengah: bool) -> void:
	if hanya_tengah and Time.get_ticks_msec() / 1000.0 - orang_waktu < 0.35:
		var tengah := Rect2(0.275, 0.275, 0.45, 0.45)
		var gabung: Array = baru.duplicate()
		for o in orang:
			var p := pindah_kotak(o.kotak, orang_arah, orang_fov, arah, fov)
			if p.size.x > 0.0 and not tengah.grow(-0.03).has_point(p.get_center()):
				var bertumpuk := false
				for n in baru:
					if n.kotak.intersects(p) and n.kotak.intersection(p).get_area() > p.get_area() * 0.3:
						bertumpuk = true
				if not bertumpuk:
					gabung.append({kotak = p, yakin = o.yakin})
		baru = gabung
	orang = baru
	orang_arah = arah
	orang_fov = fov
	orang_waktu = Time.get_ticks_msec() / 1000.0
	orang_baru.emit(orang)


## Memindahkan kotak dari satu arah kamera ke arah kamera lain.
func pindah_kotak(k: Rect2, a: Basis, fa: float, b: Basis, fb: float) -> Rect2:
	var c := titik_ke_arah(k.get_center(), a, fa)
	var p := arah_ke_titik(c, b, fb)
	if p.x < -5.0:
		return Rect2()
	var besar := tan(deg_to_rad(fa) * 0.5) / tan(deg_to_rad(fb) * 0.5)
	return Rect2(p - k.size * besar * 0.5, k.size * besar)


## Titik gambar (0..1) menjadi arah di dunia.
func titik_ke_arah(p: Vector2, b: Basis, fov: float) -> Vector3:
	var t := tan(deg_to_rad(fov) * 0.5)
	var r := float(ukuran.y) / ukuran.x
	return (b * Vector3((p.x * 2.0 - 1.0) * t, (1.0 - p.y * 2.0) * t * r, -1.0)).normalized()


## Arah di dunia menjadi titik gambar (0..1); x = -10 kalau di belakang.
func arah_ke_titik(d: Vector3, b: Basis, fov: float) -> Vector2:
	var l := b.inverse() * d
	if l.z > -0.02:
		return Vector2(-10, -10)
	var t := tan(deg_to_rad(fov) * 0.5)
	var r := float(ukuran.y) / ukuran.x
	return Vector2(l.x / -l.z / t * 0.5 + 0.5, 0.5 - l.y / -l.z / (t * r) * 0.5)


func miring() -> float:
	return asin(clampf(arah_kini.x.y, -1.0, 1.0))


# ------------------------------------------------------------------ tiruan

func _input(e: InputEvent) -> void:
	if plugin == null and tiru_bebas and e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		tiru_menoleh -= e.relative * 0.0022 / maxf(zoom, 1.0)
		tiru_menoleh.y = clampf(tiru_menoleh.y, -1.3, 1.3)


func _dari_tiruan(delta: float) -> void:
	var mau := 0.0
	if tiru_bebas:
		mau = (float(Input.is_key_pressed(KEY_Q)) - float(Input.is_key_pressed(KEY_E))) * 0.45
		tiru_miring = lerpf(tiru_miring, mau, 1.0 - exp(-delta * 7.0))
	arah_kini = Basis(Vector3.UP, tiru_menoleh.x) * Basis(Vector3.RIGHT, tiru_menoleh.y) * Basis(Vector3.BACK, tiru_miring)
	arah_gambar = arah_kini
	if delta > 0.0:
		var r := (_lama.inverse() * arah_kini).get_rotation_quaternion()
		putaran = r.get_axis() * r.get_angle() / delta if r.get_angle() > 0.00001 else Vector3.ZERO
	_lama = arah_kini
	_jeda_orang -= delta
	if _jeda_orang <= 0.0 and not tiru_orang.is_empty():
		_jeda_orang = 0.07
		var baru: Array = []
		var f := sudut_zoom(fov_h, zoom)
		for k in tiru_orang:
			var bawah := arah_ke_titik((k as Vector3).normalized(), arah_gambar, f)
			var atas := arah_ke_titik((k + Vector3.UP * Data.TINGGI_ORANG).normalized(), arah_gambar, f)
			if bawah.x < -5.0 or atas.x < -5.0:
				continue
			var t := absf(bawah.y - atas.y)
			var kotak := Rect2(atas.x - t * 0.36 * ukuran.y / ukuran.x * 0.5, atas.y, t * 0.36 * ukuran.y / ukuran.x, t)
			var tampak := kotak.intersection(Rect2(0, 0, 1, 1))
			if tampak.get_area() > kotak.get_area() * 0.3:
				baru.append({kotak = tampak, yakin = 0.8})
		_terima_orang(baru, arah_gambar, f, false)
