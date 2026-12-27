# Tangan prajurit: dasar CC0 Blender "Hand - Realistic", diberi sarung tangan, pelindung buku jari, lengan loreng, dan rangka.
# blender -b --factory-startup --python tangan.py
import bpy, bmesh, sys, os, math, time
import numpy as np
from mathutils import Vector, Matrix, noise
sys.dont_write_bytecode = True
DI = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(DI, 'sumber', 'manusia', 'human-base-meshes-bundle-v1.4.1', 'human_base_meshes_bundle.blend')
ASET = os.path.join(DI, '..', 'game', 'aset', 'tangan')
os.makedirs(ASET, exist_ok=True)
RES = 1024
UKURAN = 0.94      # panjang tangan bersarung sekitar 19,5 cm
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
with bpy.data.libraries.load(SRC) as (a, b):
    b.objects = [n for n in a.objects if n.startswith('Hand') and 'Realistic' in n]
src = b.objects[0]
sc.collection.objects.link(src)
src.matrix_world = Matrix()
for m in src.modifiers:
    if m.type == 'MULTIRES':
        m.levels = 1
bpy.context.view_layer.update()
dg = bpy.context.evaluated_depsgraph_get()
me = bpy.data.meshes.new_from_object(src.evaluated_get(dg))
bpy.data.objects.remove(src)
ob = bpy.data.objects.new('Tangan', me)
sc.collection.objects.link(ob)
C = Vector((0.018757, 0.001892, -0.063346))
co = np.empty(len(me.vertices) * 3)
me.vertices.foreach_get('co', co)
co = co.reshape(-1, 3)


def titik(X, Z, rx=0.011, rz=0.007):
    x, z = C.x + X / 100, C.z + Z / 100
    s = co[(abs(co[:, 0] - x) < rx) & (abs(co[:, 2] - z) < rz)]
    y = (s[:, 1].min() + s[:, 1].max()) / 2 if len(s) else C.y
    return Vector((x, y, z))


J = {
    'Telunjuk': [titik(1.6, -2.8), titik(2.6, -7.5), titik(3.12, -10.1), titik(3.5, -12.3)],
    'Tengah': [titik(-0.75, -3.0), titik(-0.6, -8.0), titik(-0.2, -11.1), titik(0.0, -13.7)],
    'Manis': [titik(-2.95, -2.6), titik(-3.35, -7.5), titik(-3.2, -10.4), titik(-3.05, -12.7)],
    'Kecil': [titik(-4.85, -2.0), titik(-6.3, -6.3), titik(-6.8, -8.3), titik(-7.0, -10.0)],
    'Jempol': [titik(1.3, 3.4), titik(3.9, 0.9), titik(5.5, -1.9), titik(7.0, -4.5)],
}
P = Vector((C.x - 0.019, C.y, C.z + 0.065))    # pergelangan

# ---------- sarung tangan: tebalkan sedikit, bersihkan ujung lengan ----------
bm = bmesh.new()
bm.from_mesh(me)
bm.normal_update()
for v in bm.verts:
    v.co += v.normal * 0.0011
hapus = [v for v in bm.verts if v.co.z > P.z + 0.045]
bmesh.ops.delete(bm, geom=hapus, context='VERTS')
bm.to_mesh(me)
bm.free()
for p in me.polygons:
    p.use_smooth = True


def bhn(nm):
    m = bpy.data.materials.get(nm) or bpy.data.materials.new(nm)
    return m


me.materials.clear()
me.materials.append(bhn('sarung'))
# batas kain punggung dan kulit telapak: arah permukaan yang dihaluskan, supaya jahitannya mulus
tl_ = np.empty(len(me.vertices) * 3, np.float32)
me.vertices.foreach_get('normal', tl_)
tl_ = tl_.reshape(-1, 3)[:, 1].copy()
sisi = np.empty(len(me.edges) * 2, np.int32)
me.edges.foreach_get('vertices', sisi)
sisi = sisi.reshape(-1, 2)
for _ in range(14):
    j_, c_ = tl_.copy(), np.ones(len(tl_), np.float32)
    for a, b in ((0, 1), (1, 0)):
        np.add.at(j_, sisi[:, a], tl_[sisi[:, b]])
        np.add.at(c_, sisi[:, a], 1)
    tl_ = j_ / c_
me.attributes.new('telapak', 'FLOAT', 'POINT').data.foreach_set('value', tl_ - 0.10)

bagian = [ob]


def tambah(nama, bm, mat, bevel=0, tulang='Tangan'):
    m = bpy.data.meshes.new(nama)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(m)
    bm.free()
    o = bpy.data.objects.new(nama, m)
    sc.collection.objects.link(o)
    m.materials.append(bhn(mat))
    for p in m.polygons:
        p.use_smooth = True
    o['tulang'] = tulang
    if bevel:
        b = o.modifiers.new('b', 'BEVEL')
        b.width, b.segments, b.limit_method = bevel, 2, 'ANGLE'
        b.angle_limit = math.radians(35)
        d = bpy.context.evaluated_depsgraph_get()
        mm = bpy.data.meshes.new_from_object(o.evaluated_get(d))
        o.modifiers.clear()
        o.data = mm
    bagian.append(o)
    return o


from mathutils.bvhtree import BVHTree
bv = BVHTree.FromObject(ob, bpy.context.evaluated_depsgraph_get())


def tempel(x, z, angkat, arah=Vector((0, 1, 0))):
    """Titik di punggung tangan pada (x, z) dinaikkan sebesar angkat."""
    h = bv.ray_cast(Vector((x, -0.2, z)), arah)
    if h[0] is None:
        return None
    return h[0] + h[1] * angkat, h[1]


# pelindung buku jari: lempeng melengkung mengikuti punggung tangan
def lempeng(nama, x0, x1, z0, z1, tebal, mat, nx=20, nz=9, kubah=0.0, buku=(), tulang='Tangan'):
    bm = bmesh.new()
    atas, bawah = [], []
    for j in range(nz + 1):
        ra, rb = [], []
        for i in range(nx + 1):
            u, v = i / nx, j / nz
            # sudut membulat
            uu, vv = u * 2 - 1, v * 2 - 1
            k = (abs(uu) ** 5 + abs(vv) ** 5) ** 0.2
            m = max(abs(uu), abs(vv), 1e-6)
            f = m / k if k > 0 else 1
            x = (x0 + x1) / 2 + uu * f * (x1 - x0) / 2
            z = (z0 + z1) / 2 + vv * f * (z1 - z0) / 2
            r = tempel(x, z, 0)
            for _ in range(24):
                # di luar tepi tangan: mundur ke tengah sampai kena kulit
                if r is not None and r[1].y < -0.25:
                    break
                x += ((x0 + x1) / 2 - x) * 0.05
                r = tempel(x, z, 0) or r
            if r is None:
                r = (Vector((x, 0, z)), Vector((0, -1, 0)))
            tepi = 1 - max(abs(uu), abs(vv)) ** 6
            t = tebal * (0.25 + 0.75 * tepi) + kubah * tepi * (1 - vv * vv)
            for bx in buku:
                d = ((x - bx[0]) / 0.0085) ** 2 + ((z - bx[1]) / 0.011) ** 2
                t += 0.0026 * math.exp(-d * 1.2) * tepi
            ra.append(bm.verts.new(r[0] + Vector((r[1].x * .5, r[1].y, r[1].z * .5)).normalized() * t))
            rb.append(bm.verts.new(r[0] - r[1] * 0.001))
        atas.append(ra)
        bawah.append(rb)
    for g in (atas, bawah):
        for j in range(nz):
            for i in range(nx):
                bm.faces.new((g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]))
    for j in range(nz):
        for i in (0, nx):
            bm.faces.new((atas[j][i], atas[j + 1][i], bawah[j + 1][i], bawah[j][i]))
    for i in range(nx):
        for j in (0, nz):
            bm.faces.new((atas[j][i], atas[j][i + 1], bawah[j][i + 1], bawah[j][i]))
    return tambah(nama, bm, mat, 0, tulang)


bk = [(J[n][0].x, J[n][0].z) for n in ('Telunjuk', 'Tengah', 'Manis', 'Kecil')]
lempeng('buku_jari', C.x - 0.0575, C.x + 0.0265, C.z - 0.040, C.z - 0.014, 0.0022, 'pelindung', 34, 12, 0.0008, bk)
lempeng('punggung', C.x - 0.050, C.x + 0.012, C.z - 0.008, C.z + 0.030, 0.0016, 'bantal', 18, 10, 0.0012)
# bantalan tiap ruas jari
for n in ('Telunjuk', 'Tengah', 'Manis', 'Kecil'):
    a, b_, c_, d_ = J[n]
    for (p, q, tl, lb) in ((a, b_, n + '1', 0.0066), (b_, c_, n + '2', 0.0058)):
        m_ = p.lerp(q, 0.62 if tl.endswith('1') else 0.5)
        pj = (p - q).length * (0.24 if tl.endswith('1') else 0.30)
        lempeng('ruas' + tl, m_.x - lb, m_.x + lb, m_.z - pj, m_.z + pj, 0.0013, 'pelindung', 8, 8, 0.0007, (), tl)

# manset sarung + tali perekat
def tabung(nama, prof, mat, n=36, tulang='Lengan', keriput=0.0, bibit=0):
    """prof = [(jarak dari pergelangan ke siku, jari x, jari y, tebal)]"""
    bm = bmesh.new()
    rg = []
    for (d, rx, ry) in prof:
        ring = []
        for i in range(n):
            a = 2 * math.pi * i / n
            p = Vector((P.x + math.cos(a) * rx, P.y - 0.0035 + math.sin(a) * ry, P.z + d))
            if keriput:
                # lipatan kain melingkar agak miring + gumpalan besar
                w = noise.noise(Vector((math.cos(a) * 1.5 + bibit, math.sin(a) * 1.5, d * 16)))
                l = math.sin(d * 260 + math.sin(a * 2 + bibit) * 1.8 + w * 4.0)
                q = keriput * (0.55 * l * (0.6 + 0.4 * math.sin(a * 3 + d * 40)) + 0.9 * w)
                p += Vector((math.cos(a), math.sin(a), 0)) * q
            ring.append(bm.verts.new(p))
        rg.append(ring)
    for a, b in zip(rg, rg[1:]):
        for i in range(n):
            bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    o = tambah(nama, bm, mat, 0, tulang)
    # tabung terbuka: penghitung arah permukaan bisa membaliknya, jadi dipastikan menghadap keluar
    sb = Vector((P.x, P.y - 0.0035, 0))
    luar = 0.0
    for p in o.data.polygons:
        r = p.center - sb
        luar += p.area * p.normal.dot(Vector((r.x, r.y, 0)))
    print('ARAH', nama, round(luar * 1e6, 2))
    if luar < 0:
        o.data.flip_normals()
    return o


tabung('manset', [(0.016, .0020, .0015), (0.002, .0262, .0194), (-0.004, .0275, .0205), (0.0, .0300, .0232), (0.004, .0312, .0242), (0.030, .0325, .0258), (0.036, .0322, .0255), (0.037, .0290, .0225)], 'kain_sarung', 36)
tabung('tali', [(0.0085, .0318, .0248), (0.0092, .0332, .0262), (0.0250, .0340, .0272), (0.0258, .0326, .0258)], 'bantal', 36)
# pengisi pergelangan: supaya sela di luar tekukan tidak bolong
bm = bmesh.new()
bmesh.ops.create_uvsphere(bm, u_segments=28, v_segments=16, radius=1.0)
for v in bm.verts:
    v.co = Vector((P.x + v.co.x * .0278, P.y - 0.0035 + v.co.y * .0212, P.z + 0.002 + v.co.z * .0225))
tambah('sumbat', bm, 'kain_sarung', 0, 'Lengan')
# lidah perekat
lb = tabung('lidah', [(0.0110, .0340, .0270), (0.0114, .0350, .0280), (0.0228, .0355, .0285), (0.0232, .0344, .0274)], 'pelindung', 36)
bm = bmesh.new()
bm.from_mesh(lb.data)
bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y > P.y - 0.012], context='VERTS')
bm.to_mesh(lb.data)
bm.free()
# lengan baju loreng
tabung('tutup_lengan', [(0.040, .0020, .0015), (0.031, .0300, .0240), (0.0275, .0335, .0272)], 'kain_sarung', 36)
pr = [(0.026, .0300, .0240), (0.0265, .0375, .0310), (0.029, .0395, .0330), (0.040, .0400, .0335), (0.0415, .0385, .0322)]
n_ = 60
for i in range(1, n_ + 1):
    t = i / n_
    pr.append((0.0415 + t * 0.42, .0395 + .0195 * t ** 0.8, .0335 + .0215 * t ** 0.8))
tabung('lengan', pr, 'loreng', 56, keriput=0.0024, bibit=3.1)

# ---------- rangka ----------
arm = bpy.data.armatures.new('Rangka')
ao = bpy.data.objects.new('Rangka', arm)
sc.collection.objects.link(ao)
bpy.context.view_layer.objects.active = ao
bpy.ops.object.mode_set(mode='EDIT')
eb = arm.edit_bones
t = eb.new('Tangan')
t.head = P
t.tail = J['Tengah'][0]
t.align_roll(Vector((0, 1, 0)))
l = eb.new('Lengan')
l.head = P
l.tail = P + Vector((0, 0, 0.26))
l.align_roll(Vector((0, 1, 0)))
l.parent = t
for n, j in J.items():
    par = t
    for i in range(3):
        b_ = eb.new('%s%d' % (n, i + 1))
        b_.head, b_.tail = j[i], j[i + 1]
        if n == 'Jempol':
            d = (j[i + 1] - j[i]).normalized()
            b_.align_roll((Vector((-0.80, 0.60, 0)) - d * Vector((-0.80, 0.60, 0)).dot(d)).normalized())
        else:
            b_.align_roll(Vector((0, 1, 0)))
        b_.parent = par
        b_.use_connect = i > 0
        par = b_
bpy.ops.object.mode_set(mode='OBJECT')

bpy.ops.object.select_all(action='DESELECT')
ob.select_set(True)
ao.select_set(True)
bpy.context.view_layer.objects.active = ao
bpy.ops.object.parent_set(type='ARMATURE_AUTO')
print('BOBOT', len(ob.vertex_groups), sum(1 for v in ob.data.vertices if not v.groups))
from mathutils.kdtree import KDTree
kd = KDTree(len(ob.data.vertices))
for v in ob.data.vertices:
    kd.insert(v.co, v.index)
kd.balance()
for o in bagian[1:]:
    tl = o['tulang']
    if o.name in ('buku_jari', 'punggung') or o.name.startswith('ruas'):
        # pelindung ikut lentur bersama kulit di bawahnya
        for v in o.data.vertices:
            w = {}
            for (_, i_, d_) in kd.find_n(v.co, 6):
                for g_ in ob.data.vertices[i_].groups:
                    nm_ = ob.vertex_groups[g_.group].name
                    w[nm_] = w.get(nm_, 0) + g_.weight / (d_ + 1e-4)
            jm = sum(w.values())
            for nm_, x in w.items():
                (o.vertex_groups.get(nm_) or o.vertex_groups.new(name=nm_)).add([v.index], x / jm, 'REPLACE')
        continue
    g = o.vertex_groups.new(name=tl)
    g.add(range(len(o.data.vertices)), 1.0, 'REPLACE')
    if o.name == 'sumbat':
        o.vertex_groups.new(name='Tangan').add(range(len(o.data.vertices)), 0.5, 'REPLACE')
        g.add(range(len(o.data.vertices)), 0.5, 'REPLACE')
    if o.name in ('manset', 'tali', 'lidah'):
        g2 = o.vertex_groups.new(name='Tangan')
        for v in o.data.vertices:
            f = max(0, min(1, 1 - (v.co.z - P.z) / 0.030))
            g2.add([v.index], f * 0.7, 'REPLACE')
            g.add([v.index], 1 - f * 0.7, 'REPLACE')

bpy.ops.object.select_all(action='DESELECT')
for o in bagian:
    o.select_set(True)
bpy.context.view_layer.objects.active = ob
bpy.ops.object.join()
ob.name = ob.data.name = 'TanganKanan'
me = ob.data
print('SEGITIGA', sum(len(p.vertices) - 2 for p in me.polygons))
at = me.attributes.new('asal', 'FLOAT_VECTOR', 'POINT')
co = np.empty(len(me.vertices) * 3, np.float32)
me.vertices.foreach_get('co', co)
at.data.foreach_set('vector', co * 1000)

# ---------- bahan panggang ----------
W = {
    'sarung': ((.030, .029, .026), .88, 'sarung'),
    'kain_sarung': ((.030, .029, .026), .88, 'tenun'),
    'kulit_sarung': ((.052, .043, .032), .66, 'kulit'),
    'pelindung': ((.022, .022, .022), .62, 'plastik'),
    'bantal': ((.022, .022, .021), .80, 'kulit'),
    'loreng': ((0, 0, 0), .92, 'loreng'),
}


def isi(m, mode):
    warna, kasar, jenis = W[m.name]
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    N, L = nt.nodes, nt.links

    def n(t, **k):
        x = N.new(t)
        for a, b in k.items():
            setattr(x, a, b)
        return x

    def mth(op, a, b=None, jepit=False):
        x = n('ShaderNodeMath', operation=op, use_clamp=jepit)
        for i, v in enumerate((a, b)):
            if v is None:
                continue
            if isinstance(v, (int, float)):
                x.inputs[i].default_value = v
            else:
                L.new(v, x.inputs[i])
        return x.outputs[0]

    def mix(f, a, b):
        x = n('ShaderNodeMix', data_type='RGBA')
        if isinstance(f, (int, float)):
            x.inputs[0].default_value = f
        else:
            L.new(f, x.inputs[0])
        for i, v in ((6, a), (7, b)):
            if isinstance(v, tuple):
                x.inputs[i].default_value = (*v, 1)
            else:
                L.new(v, x.inputs[i])
        return x.outputs[2]

    at = n('ShaderNodeAttribute', attribute_name='asal').outputs['Vector']

    def derau(s, d=4, r=.6, off=0.0, dist=0.0):
        mp = n('ShaderNodeMapping')
        mp.inputs['Location'].default_value = (off, off * .7, -off)
        L.new(at, mp.inputs['Vector'])
        x = n('ShaderNodeTexNoise')
        x.inputs['Scale'].default_value = s
        x.inputs['Detail'].default_value = d
        x.inputs['Roughness'].default_value = r
        x.inputs['Distortion'].default_value = dist
        L.new(mp.outputs[0], x.inputs['Vector'])
        return x.outputs[0]

    def ramp(v, a, b):
        x = n('ShaderNodeMapRange', interpolation_type='SMOOTHSTEP')
        L.new(v, x.inputs['Value'])
        x.inputs['From Min'].default_value, x.inputs['From Max'].default_value = a, b
        return x.outputs[0]

    def tenun(s):
        a = n('ShaderNodeTexWave', wave_type='BANDS', bands_direction='Z')
        b = n('ShaderNodeTexWave', wave_type='BANDS', bands_direction='X')
        for q in (a, b):
            q.inputs['Scale'].default_value = s
            L.new(at, q.inputs['Vector'])
        return mth('MULTIPLY', a.outputs[1], b.outputs[1])

    ao = n('ShaderNodeAmbientOcclusion', samples=10)
    ao.inputs['Distance'].default_value = 0.014
    cel = ao.outputs['AO']
    h = derau(.09, 5)
    halus = derau(1.4, 3)
    if jenis == 'loreng':
        a = ramp(derau(.034, 3, .5, 0, .6), .50, .515)
        b = ramp(derau(.040, 3, .5, 137, .8), .535, .55)
        c = ramp(derau(.052, 3, .5, 311, 1.0), .59, .605)
        d = mix(a, (.118, .110, .068), (.052, .068, .036))
        d = mix(b, d, (.070, .046, .026))
        d = mix(c, d, (.016, .017, .014))
        t = tenun(1.1)
        d = mix(mth('MULTIPLY', t, .22), d, (.16, .15, .11))
        tinggi = mth('ADD', mth('MULTIPLY', t, .9), mth('MULTIPLY', halus, .5))
    else:
        d = mix(h, tuple(c * .75 for c in warna), tuple(c * 1.35 for c in warna))
        if jenis == 'tenun':
            t = tenun(1.6)
            d = mix(mth('MULTIPLY', t, .25), d, tuple(min(1, c * 2.2) for c in warna))
            tinggi = mth('ADD', mth('MULTIPLY', t, 1.0), mth('MULTIPLY', halus, .4))
        elif jenis == 'sarung':
            w2 = W['kulit_sarung'][0]
            tp = n('ShaderNodeAttribute', attribute_name='telapak').outputs['Fac']
            m_ = ramp(tp, -.012, .012)
            t = tenun(1.6)
            d1 = mix(mth('MULTIPLY', t, .25), d, tuple(min(1, c * 2.2) for c in warna))
            v = n('ShaderNodeTexVoronoi', feature='DISTANCE_TO_EDGE')
            v.inputs['Scale'].default_value = .75
            L.new(at, v.inputs['Vector'])
            d2 = mix(h, tuple(c * .75 for c in w2), tuple(c * 1.35 for c in w2))
            d2 = mix(mth('SUBTRACT', 1.0, ramp(v.outputs[0], 0.0, .10)), d2, tuple(c * .5 for c in w2))
            d = mix(m_, d1, d2)
            # jahitan: alur gelap dan benang di sepanjang batasnya
            alur = mth('SUBTRACT', 1.0, ramp(mth('ABSOLUTE', tp), .010, .034))
            d = mix(mth('MULTIPLY', alur, .7), d, (.010, .009, .008))
            t1 = mth('ADD', mth('MULTIPLY', t, 1.0), mth('MULTIPLY', halus, .4))
            t2 = mth('MULTIPLY', ramp(v.outputs[0], 0.0, .12), 1.1)
            tinggi = mth('ADD', mth('MULTIPLY', t1, mth('SUBTRACT', 1.0, m_)), mth('MULTIPLY', t2, m_))
            tinggi = mth('SUBTRACT', tinggi, mth('MULTIPLY', alur, 1.6))
            kasar = mth('SUBTRACT', kasar, mth('MULTIPLY', m_, .20))
        elif jenis == 'kulit':
            v = n('ShaderNodeTexVoronoi', feature='DISTANCE_TO_EDGE')
            v.inputs['Scale'].default_value = .75
            L.new(at, v.inputs['Vector'])
            tinggi = mth('MULTIPLY', ramp(v.outputs[0], 0.0, .12), 1.1)
            d = mix(mth('SUBTRACT', 1.0, ramp(v.outputs[0], 0.0, .10)), d, tuple(c * .5 for c in warna))
        else:
            tinggi = mth('MULTIPLY', derau(2.2, 2), .5)
            bvn = n('ShaderNodeBevel', samples=6)
            bvn.inputs['Radius'].default_value = .0014
            g = n('ShaderNodeNewGeometry')
            dt = n('ShaderNodeVectorMath', operation='DOT_PRODUCT')
            L.new(bvn.outputs[0], dt.inputs[0])
            L.new(g.outputs['Normal'], dt.inputs[1])
            aus = ramp(mth('ADD', mth('MULTIPLY', mth('SUBTRACT', 1.0, dt.outputs['Value']), 4.0), mth('MULTIPLY', derau(.3, 5), .5)), .42, .62)
            d = mix(mth('MULTIPLY', aus, .6), d, (.075, .075, .078))
    debu = mth('MULTIPLY', ramp(derau(.028, 4, .6, 55), .48, .70), .30)
    d = mix(debu, d, (.120, .095, .065))
    d = mix(mth('MULTIPLY', mth('SUBTRACT', 1.0, ramp(cel, .2, .8)), .38), d, (.010, .009, .008))
    k = mth('MINIMUM', mth('ADD', mth('ADD', kasar, mth('MULTIPLY', mth('SUBTRACT', h, .5), .2)), mth('MULTIPLY', debu, .4)), .98)
    out = n('ShaderNodeOutputMaterial')
    if mode == 'normal':
        p = n('ShaderNodeBsdfPrincipled')
        bp = n('ShaderNodeBump')
        bp.inputs['Strength'].default_value = .7
        bp.inputs['Distance'].default_value = .00022 if jenis != 'loreng' else .00030
        L.new(tinggi, bp.inputs['Height'])
        L.new(bp.outputs[0], p.inputs['Normal'])
        L.new(p.outputs[0], out.inputs[0])
        return
    e = n('ShaderNodeEmission')
    if mode == 'warna':
        L.new(d, e.inputs[0])
    else:
        cc = n('ShaderNodeCombineColor')
        ao2 = n('ShaderNodeAmbientOcclusion', samples=12)
        ao2.inputs['Distance'].default_value = .022
        # bagian yang tertutup pelindung tidak dibuat hitam total: bisa sedikit terlihat saat tangan menekuk
        L.new(mth('MAXIMUM', ao2.outputs['AO'], .34), cc.inputs[0])
        L.new(k, cc.inputs[1])
        cc.inputs[2].default_value = 0.0
        L.new(cc.outputs[0], e.inputs[0])
    L.new(e.outputs[0], out.inputs[0])


bpy.ops.object.select_all(action='DESELECT')
ob.select_set(True)
bpy.context.view_layer.objects.active = ob
while me.uv_layers:
    me.uv_layers.remove(me.uv_layers[0])
me.uv_layers.new(name='UV')
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.003, area_weight=0.0)
bpy.ops.uv.pack_islands(rotate=True, margin_method='FRACTION', margin=0.003, shape_method='CONCAVE')
bpy.ops.object.mode_set(mode='OBJECT')
sc.render.engine = 'CYCLES'
sc.cycles.device = 'CPU'
sc.render.bake.margin = 8
ims = {}
for mode, s in (('warna', 24), ('orm', 24), ('normal', 6)):
    t0 = time.time()
    im = bpy.data.images.new(mode, RES, RES, alpha=False)
    im.colorspace_settings.name = 'sRGB' if mode == 'warna' else 'Non-Color'
    for m in me.materials:
        isi(m, mode)
        nd = m.node_tree.nodes.new('ShaderNodeTexImage')
        nd.image = im
        m.node_tree.nodes.active = nd
    sc.cycles.samples = s
    if mode == 'normal':
        bpy.ops.object.bake(type='NORMAL', normal_space='TANGENT')
    else:
        bpy.ops.object.bake(type='EMIT')
    im.filepath_raw = os.path.join(ASET, 'tangan_%s.png' % mode)
    im.file_format = 'PNG'
    im.save()
    ims[mode] = im
    print('PANGGANG', mode, round(time.time() - t0), flush=True)

fm = bpy.data.materials.new('Tangan')
me.materials.clear()
me.materials.append(fm)
for p in me.polygons:
    p.material_index = 0
me.attributes.remove(me.attributes['asal'])
if me.attributes.get('telapak'):
    me.attributes.remove(me.attributes['telapak'])

# ---------- tangan kiri: cermin mesh dan rangka ----------
ao2 = ao.copy()
ao2.data = ao.data.copy()
ob2 = ob.copy()
ob2.data = ob.data.copy()
for o in (ao2, ob2):
    sc.collection.objects.link(o)
S = Matrix.Scale(-1, 4, Vector((1, 0, 0)))
ob2.data.transform(S)
ob2.data.flip_normals()
bpy.ops.object.select_all(action='DESELECT')
ao2.select_set(True)
bpy.context.view_layer.objects.active = ao2
bpy.ops.object.mode_set(mode='EDIT')
arah = {}
for b_ in ao2.data.edit_bones:
    z = b_.z_axis.copy()
    arah[b_.name] = (b_.head.copy(), b_.tail.copy(), z)
for b_ in ao2.data.edit_bones:
    b_.use_connect = False
for b_ in ao2.data.edit_bones:
    h, t_, z = arah[b_.name]
    b_.head = Vector((-h.x, h.y, h.z))
    b_.tail = Vector((-t_.x, t_.y, t_.z))
    b_.align_roll(Vector((-z.x, z.y, z.z)))
bpy.ops.object.mode_set(mode='OBJECT')
ob2.name = ob2.data.name = 'TanganKiri'
ao2.name = ao2.data.name = 'RangkaKiri'
ao.name = ao.data.name = 'RangkaKanan'
ob2.parent = ao2
for m in ob2.modifiers:
    if m.type == 'ARMATURE':
        m.object = ao2
# pindahkan pergelangan ke titik nol
for a_, o_, sx in ((ao, ob, 1), (ao2, ob2, -1)):
    g = Matrix.Scale(UKURAN, 4) @ Matrix.Translation(-Vector((P.x * sx, P.y, P.z)))
    a_.data.transform(g)
    o_.data.transform(g)
for (a_, o_, nm) in ((ao, ob, 'kanan'), (ao2, ob2, 'kiri')):
    bpy.ops.object.select_all(action='DESELECT')
    a_.select_set(True)
    o_.select_set(True)
    bpy.context.view_layer.objects.active = a_
    bpy.ops.export_scene.gltf(filepath=os.path.join(ASET, 'tangan_%s.glb' % nm), use_selection=True, export_format='GLB', export_yup=True, export_tangents=True, export_animations=False, export_skins=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(DI, 'hasil', 'tangan.blend'))
print('SELESAI tangan')
