extends Node
## Mutu gambar. Pada pilihan Otomatis, ketajaman gambar 3D diturunkan atau dinaikkan sedikit demi sedikit
## sampai permainan jalan 60 gambar per detik di HP ini. Tulisan dan tombol selalu digambar setajam layar.

signal berubah

## [tinggi gambar 3D dalam titik, bayangan, kelas efek]. Gambar kamera sendiri hanya 720 titik.
const TANGGA := [[400, false, 0], [480, false, 0], [600, false, 0], [720, false, 1], [864, true, 1], [1080, true, 2]]
const AWAL := 3
const TETAP := [[540, false, 0], [720, true, 1], [1440, true, 2]]    ## Rendah, Sedang, Tinggi
const JENDELA := 1200.0            ## lama satu kali penilaian (milidetik)

var bayangan := true
var kelas := 1                     ## 0 ringan, 1 sedang, 2 penuh: jumlah partikel dan ketelitian model
var baris := 720
var tingkat := AWAL
var fps := 60.0                    ## rata-rata tanpa sentakan sesaat
var gpu_ms := 0.0
var cpu_ms := 0.0
var _main := false
var _tahan := 0.0                  ## belum dinilai sampai waktu ini (detik)
var _lama := 0
var _kumpul: Array[float] = []
var _jumlah := 0.0
var _buruk := 0
var _mulus := 0.0
var _sabar := 15.0                 ## detik lancar sebelum mencoba lebih tajam
var _atas := 5
var _naik_pada := -100.0
var _mentok := false
var _catat := {}
var _t_skrip := 0
var _label: Label
var _kamera_n := 0
var _kamera_lama := -1
var _tulis_pada := 0.0
var _n := 0


func _ready() -> void:
	process_priority = -200
	process_mode = Node.PROCESS_MODE_ALWAYS
	tingkat = Simpan.tingkat
	_atas = mini(TANGGA.size() - 1, tingkat + 1)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	RenderingServer.frame_pre_draw.connect(func(): cpu_ms = lerpf(cpu_ms, (Time.get_ticks_usec() - _t_skrip) / 1000.0, 0.1))
	get_window().size_changed.connect(terapkan)
	terapkan()


## Dipanggil saat permainan mulai dan selesai; menu tidak ikut dinilai.
func main(nyala: bool) -> void:
	_main = nyala
	_tahan = _detik() + 3.0
	_kumpul.clear()
	_jumlah = 0.0
	_buruk = 0
	_mulus = 0.0
	_mentok = false
	_catat = {}


func terapkan() -> void:
	var a: Array = TANGGA[tingkat] if Simpan.otomatis else TETAP[Simpan.mutu]
	var v := get_viewport()
	var layar := maxi(1, mini(get_window().size.x, get_window().size.y))
	baris = mini(a[0], layar)
	v.scaling_3d_scale = clampf(float(baris) / layar, 0.25, 1.0)
	bayangan = a[1]
	kelas = a[2]
	v.mesh_lod_threshold = [4.0, 2.5, 1.0][kelas]
	v.msaa_3d = Viewport.MSAA_4X if not Simpan.otomatis and Simpan.mutu == 2 else Viewport.MSAA_2X
	berubah.emit()


func _pasang(t: int) -> void:
	tingkat = clampi(t, 0, TANGGA.size() - 1)
	Simpan.tingkat = tingkat
	_tahan = _detik() + 1.0
	_buruk = 0
	_mulus = 0.0
	terapkan()


func _detik() -> float:
	return Time.get_ticks_msec() / 1000.0


func _process(_delta: float) -> void:
	_t_skrip = Time.get_ticks_usec()
	var d := (_t_skrip - _lama) / 1000.0
	_lama = _t_skrip
	var g := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	if g > 0.0 and g < 200.0:
		gpu_ms = lerpf(gpu_ms, g, 0.1)
	_angka()
	if d > 250.0:
		return
	_n += 1
	_kumpul.append(d)
	_jumlah += d
	if _jumlah < JENDELA:
		return
	# sentakan sesaat (memuat gambar, membuka aplikasi lain) tidak dihitung
	_kumpul.sort()
	var pakai := maxi(1, _kumpul.size() - ceili(_kumpul.size() * 0.05))
	var j := 0.0
	for i in pakai:
		j += _kumpul[i]
	fps = 1000.0 * pakai / maxf(j, 0.001)
	_kumpul.clear()
	_jumlah = 0.0
	if _main and Simpan.otomatis and _detik() > _tahan:
		_nilai()


func _nilai() -> void:
	_catat[tingkat] = fps
	if fps < 55.0:
		_mulus = 0.0
		_buruk += 1
		if _mentok or (_buruk < 2 and fps > 45.0):
			return
		if tingkat > 0:
			if _detik() - _naik_pada < 10.0:
				_atas = tingkat - 1        # tingkat ini terlalu berat untuk HP ini
			_sabar = minf(120.0, _sabar * 2.0)
			_pasang(tingkat - (2 if fps < 38.0 else 1))
		else:
			# Sudah paling ringan. Kalau tidak menolong, penyebabnya bukan ketajaman gambar: kembalikan.
			var dulu: float = _catat.get(AWAL, _catat.get(AWAL + 1, 0.0))
			_mentok = true
			if dulu > 0.0 and fps < dulu * 1.12:
				_pasang(AWAL)
	elif fps > 58.0:
		_buruk = 0
		_mulus += JENDELA / 1000.0
		if _mulus > _sabar and tingkat < _atas and not _mentok:
			var besar := pow(float(TANGGA[tingkat + 1][0]) / TANGGA[tingkat][0], 2.0)
			if gpu_ms <= 0.0 or gpu_ms * besar < 12.0:
				_naik_pada = _detik()
				_pasang(tingkat + 1)
			_mulus = 0.0
	else:
		_buruk = 0


# ------------------------------------------------------------------ angka di pojok layar

func _angka() -> void:
	if not Simpan.tampil_fps:
		if _label:
			_label.get_parent().queue_free()
			_label = null
		return
	if _label == null:
		var c := CanvasLayer.new()
		c.layer = 19
		add_child(c)
		_label = Ui.teks("", 17, Ui.TEKS, 650)
		_label.add_theme_constant_override("outline_size", 5)
		_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
		_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(_label)
	if Alat.nomor != _kamera_lama:
		_kamera_lama = Alat.nomor
		_kamera_n += 1
	var t := _detik()
	if t - _tulis_pada < 0.5:
		return
	var s := "%d FPS   %dp   GPU %.1f   CPU %.1f" % [roundi(_n / (t - _tulis_pada)), baris, gpu_ms, cpu_ms]
	if Alat.ada_kamera:
		s += "   CAM %d" % roundi(_kamera_n / (t - _tulis_pada))
	_n = 0
	_kamera_n = 0
	_tulis_pada = t
	_label.text = s
	var aman := Ui.aman(_label)
	_label.position = Vector2(aman.x + 96.0, aman.y + 8.0)
