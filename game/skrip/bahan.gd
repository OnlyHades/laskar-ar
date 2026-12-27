class_name Bahan
## Pembuat bahan bersama: senjata, tangan, drone, dan efek.

static var _simpan := {}


static func benda(pangkal: String, baru := false) -> ShaderMaterial:
	if _simpan.has(pangkal) and not baru:
		return _simpan[pangkal]
	var m := ShaderMaterial.new()
	m.shader = load("res://skrip/shader/benda.gdshader")
	m.set_shader_parameter("t_warna", load(pangkal + "_warna.png"))
	m.set_shader_parameter("t_orm", load(pangkal + "_orm.png"))
	m.set_shader_parameter("t_normal", load(pangkal + "_normal.png"))
	if not baru:
		_simpan[pangkal] = m
	return m


static func kaca(dekat := false) -> ShaderMaterial:
	var k := "kaca_%s" % dekat
	if not _simpan.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://skrip/shader/kaca.gdshader")
		m.set_shader_parameter("dekat", 1.0 if dekat else 0.0)
		_simpan[k] = m
	return _simpan[k]


static func efek(gambar: String, kisi := Vector2i.ONE, nyala := 1.0, tambah := 0.0, ling := false, cara := 0, laju := 1.0, dekat := 0.0) -> ShaderMaterial:
	var k := "efek_%s_%s_%s_%s_%s_%s_%s" % [gambar, nyala, tambah, ling, cara, laju, dekat]
	if not _simpan.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://skrip/shader/efek.gdshader")
		m.set_shader_parameter("gambar", load("res://aset/efek/%s.png" % gambar))
		m.set_shader_parameter("kisi", kisi)
		m.set_shader_parameter("nyala", nyala)
		m.set_shader_parameter("tambah", tambah)
		m.set_shader_parameter("pakai_ling", ling)
		m.set_shader_parameter("cara", cara)
		m.set_shader_parameter("laju", laju)
		m.set_shader_parameter("dekat", dekat)
		m.set_shader_parameter("api", gambar == "ledakan")
		_simpan[k] = m
	return _simpan[k]


## Percikan yang memanjang searah geraknya.
static func percik(panjang: float) -> ShaderMaterial:
	var k := "percik_%s" % panjang
	if not _simpan.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://skrip/shader/efek.gdshader")
		m.set_shader_parameter("gambar", load("res://aset/efek/percik.png"))
		m.set_shader_parameter("nyala", 3.0)
		m.set_shader_parameter("tambah", 1.0)
		m.set_shader_parameter("panjang", panjang)
		_simpan[k] = m
	return _simpan[k]

## Memuat model dan memasang bahannya. Mengembalikan simpul model.
static func model(folder: String, id: String, baru := false, dekat := false) -> Node3D:
	var n: Node3D = load("res://aset/%s/%s.glb" % [folder, id]).instantiate()
	var b := benda("res://aset/%s/%s" % [folder, id], baru)
	if dekat:
		b.set_shader_parameter("dekat", 1.0)
	for g: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if dekat:
			g.extra_cull_margin = 3.0
		g.material_override = kaca(dekat) if g.name.begins_with("Kaca") else b
		g.sorting_offset = -0.5 if g.name.begins_with("Kaca") else 0.0
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if g.name.begins_with("Kaca") else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return n


## Segi delapan: seperti persegi, tetapi sudut kosong gambar asap tidak ikut digambar.
static func segi_delapan(sisi: float) -> ArrayMesh:
	var k := "segi8_%s" % sisi
	if not _simpan.has(k):
		var v := PackedVector3Array()
		var u := PackedVector2Array()
		var n := PackedVector3Array()
		var j := tan(PI / 8.0)
		for t: Vector2 in [Vector2(-j, -1), Vector2(j, -1), Vector2(1, -j), Vector2(1, j), Vector2(j, 1), Vector2(-j, 1), Vector2(-1, j), Vector2(-1, -j)]:
			v.append(Vector3(t.x, t.y, 0) * sisi * 0.5)
			u.append(Vector2(t.x * 0.5 + 0.5, 0.5 - t.y * 0.5))
			n.append(Vector3.BACK)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_TEX_UV] = u
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3, 0, 3, 4, 0, 4, 5, 0, 5, 6, 0, 6, 7])
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_simpan[k] = m
	return _simpan[k]


static func ukuran_mesh(sisi: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(sisi, sisi)
	return q
