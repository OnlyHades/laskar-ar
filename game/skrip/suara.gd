extends Node
## Memutar suara. Suara di dunia punya arah; telinga berdenging meredam semua suara lain.

const ULANG := ["musik_menu", "angin", "jantung", "drone_pengintai", "drone_penyerang", "drone_bos"]
const RAGAM := {"selongsong": 3, "luka": 3, "peluru_lewat": 3, "pantul_peluru": 2, "dinding": 3, "pantul": 2}

var _isi := {}
var _dua: Array[AudioStreamPlayer] = []
var _tiga: Array[AudioStreamPlayer3D] = []
var _musik: AudioStreamPlayer
var _denging: AudioStreamPlayer
var _jantung: AudioStreamPlayer
var _angin: AudioStreamPlayer
var _redam := 0.0
var _saring: AudioEffectLowPassFilter
var wadah_3d: Node3D = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in ["Efek", "Musik", "Telinga"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	_saring = AudioEffectLowPassFilter.new()
	_saring.cutoff_hz = 20000
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Efek"), _saring)
	var batas := AudioEffectHardLimiter.new()
	AudioServer.add_bus_effect(0, batas)
	for i in 20:
		var p := AudioStreamPlayer.new()
		p.bus = "Efek"
		add_child(p)
		_dua.append(p)
	_musik = _buat("Musik")
	_denging = _buat("Telinga")
	_jantung = _buat("Efek")
	_angin = _buat("Efek")
	terapkan()


func _buat(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func terapkan() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Efek"), linear_to_db(maxf(Simpan.suara, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Telinga"), linear_to_db(maxf(Simpan.suara, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Musik"), linear_to_db(maxf(Simpan.musik, 0.0001)))


func ambil(nama: String) -> AudioStream:
	if RAGAM.has(nama):
		nama = "%s_%d" % [nama, randi_range(1, RAGAM[nama])]
	if not _isi.has(nama):
		var s: AudioStreamWAV = load("res://aset/suara/%s.wav" % nama)
		if s and nama in ULANG:
			s = s.duplicate()
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_begin = 0
			s.loop_end = int(round(s.get_length() * s.mix_rate))
		_isi[nama] = s
	return _isi[nama]


func main(nama: String, db := 0.0, nada := 1.0, acak := 0.03) -> void:
	var s := ambil(nama)
	if s == null:
		return
	var p: AudioStreamPlayer = null
	for q in _dua:
		if not q.playing:
			p = q
			break
	if p == null:
		p = _dua[0]
		for q in _dua:
			if q.get_playback_position() > p.get_playback_position():
				p = q
	p.stream = s
	p.volume_db = db
	p.pitch_scale = nada * randf_range(1.0 - acak, 1.0 + acak)
	p.play()


func di(nama: String, pos: Vector3, db := 0.0, nada := 1.0, jauh := 60.0) -> void:
	if wadah_3d == null or not is_instance_valid(wadah_3d):
		main(nama, db - 4.0, nada)
		return
	var s := ambil(nama)
	if s == null:
		return
	var p: AudioStreamPlayer3D = null
	_tiga = _tiga.filter(func(q): return is_instance_valid(q))
	for q in _tiga:
		if not q.playing:
			p = q
			break
	if p == null:
		if _tiga.size() >= 24:
			p = _tiga.pick_random()
		else:
			p = AudioStreamPlayer3D.new()
			p.bus = "Efek"
			p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
			wadah_3d.add_child(p)
			_tiga.append(p)
	if p.get_parent() != wadah_3d:
		p.reparent(wadah_3d)
	p.global_position = pos
	p.stream = s
	p.volume_db = db
	p.unit_size = jauh * 0.25
	p.max_distance = 0.0
	p.pitch_scale = nada * randf_range(0.96, 1.04)
	p.play()


func musik(nyala: bool) -> void:
	if nyala and not _musik.playing:
		_musik.stream = ambil("musik_menu")
		_musik.volume_db = -5.0
		_musik.play()
	elif not nyala and _musik.playing:
		var t := create_tween()
		t.tween_property(_musik, "volume_db", -50.0, 0.7)
		t.tween_callback(_musik.stop)


func angin(nyala: bool) -> void:
	if nyala and not _angin.playing:
		_angin.stream = ambil("angin")
		_angin.volume_db = -20.0
		_angin.play()
	elif not nyala:
		_angin.stop()


func jantung(nyala: bool) -> void:
	if nyala and not _jantung.playing:
		_jantung.stream = ambil("jantung")
		_jantung.volume_db = -3.0
		_jantung.play()
	elif not nyala and _jantung.playing:
		_jantung.stop()


## Granat kilat atau ledakan dekat: telinga berdenging, suara lain jadi pendam.
func tulikan(kuat: float) -> void:
	kuat = clampf(kuat, 0.0, 1.0)
	if kuat < 0.05:
		return
	_redam = maxf(_redam, kuat)
	_denging.stream = ambil("denging")
	_denging.volume_db = lerpf(-24.0, -5.0, kuat)
	_denging.play()


func bersih() -> void:
	_redam = 0.0
	_denging.stop()
	jantung(false)
	angin(false)
	for p in _dua:
		p.stop()
	for p in _tiga:
		if is_instance_valid(p):
			p.stop()


func _process(delta: float) -> void:
	if _redam > 0.0:
		_redam = maxf(0.0, _redam - delta * 0.24)
	_saring.cutoff_hz = lerpf(20000.0, 320.0, pow(clampf(_redam * 1.3, 0.0, 1.0), 0.35)) if _redam > 0.001 else 20000.0
