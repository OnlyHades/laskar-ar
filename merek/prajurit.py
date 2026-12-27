# Prajurit untuk ikon dan gambar promosi. Dasar badan: Blender Studio Human Base Meshes (CC0); perlengkapan dibuat di sini.
# blender -b --factory-startup --python prajurit.py -- <keluar.png> <lebar> <tinggi> <contoh> <pandang>
import bpy, bmesh, sys, os, math, json
import numpy as np
from mathutils import Vector, Matrix, noise
sys.dont_write_bytecode = True
DI = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(DI, '..', 'model', 'sumber', 'manusia', 'human-base-meshes-bundle-v1.4.1', 'human_base_meshes_bundle.blend')
arg = sys.argv[sys.argv.index('--') + 1:]
KELUAR, W, H, SPP = arg[0], int(arg[1]), int(arg[2]), int(arg[3])
PANDANG = arg[4] if len(arg) > 4 else 'ikon'
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
AKAR = bpy.data.objects.new('Prajurit', None)
sc.collection.objects.link(AKAR)


# ------------------------------------------------------------------ bahan
def srgb(h):
    v = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple((x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4) for x in v) + (1,)


class N:
    def __init__(s, nama):
        s.m = bpy.data.materials.new(nama)
        s.m.use_nodes = True
        s.t = s.m.node_tree
        s.t.nodes.clear()
        s.o = s.baru('ShaderNodeOutputMaterial')
        s.b = s.baru('ShaderNodeBsdfPrincipled')
        s.sambung(s.b.outputs[0], s.o.inputs[0])
        s.k = s.baru('ShaderNodeTexCoord').outputs['Object']

    def baru(s, t, **k):
        n = s.t.nodes.new(t)
        for a, v in k.items():
            setattr(n, a, v)
        return n

    def sambung(s, a, b):
        s.t.links.new(a, b)

    def derau(s, skala, rinci=6, kasar=0.55, regang=None, putar=0.0):
        k = s.k
        if regang:
            mp = s.baru('ShaderNodeMapping')
            mp.inputs['Scale'].default_value = regang
            mp.inputs['Location'].default_value = (putar, putar, putar)
            s.sambung(k, mp.inputs[0])
            k = mp.outputs[0]
        n = s.baru('ShaderNodeTexNoise')
        n.inputs['Scale'].default_value = skala
        n.inputs['Detail'].default_value = rinci
        n.inputs['Roughness'].default_value = kasar
        s.sambung(k, n.inputs['Vector'])
        return n.outputs[0]

    def tangga(s, f, *t, tegas=False):
        r = s.baru('ShaderNodeValToRGB')
        e = r.color_ramp
        if tegas:
            e.interpolation = 'CONSTANT'
        while len(e.elements) < len(t):
            e.elements.new(0.5)
        for x, (p, c) in zip(e.elements, t):
            x.position = p
            x.color = c if len(c) == 4 else tuple(c) + (1,)
        s.sambung(f, r.inputs[0])
        return r.outputs[0]

    def campur(s, f, a, b, jenis='MIX'):
        n = s.baru('ShaderNodeMix', data_type='RGBA', blend_type=jenis)
        for i, v in ((0, f), (6, a), (7, b)):
            if hasattr(v, 'links'):
                s.sambung(v, n.inputs[i])
            else:
                n.inputs[i].default_value = v
        return n.outputs[2]

    def timbul(s, *lapis):
        n = None
        for f, kuat, jarak in lapis:
            b = s.baru('ShaderNodeBump')
            b.inputs['Strength'].default_value = kuat
            b.inputs['Distance'].default_value = jarak
            s.sambung(f, b.inputs['Height'])
            if n:
                s.sambung(n, b.inputs['Normal'])
            n = b.outputs[0]
        s.sambung(n, s.b.inputs['Normal'])

    def isi(s, warna, kasar=0.8, logam=0.0, kilap=0.5):
        if hasattr(warna, 'links'):
            s.sambung(warna, s.b.inputs['Base Color'])
        else:
            s.b.inputs['Base Color'].default_value = warna
        if hasattr(kasar, 'links'):
            s.sambung(kasar, s.b.inputs['Roughness'])
        else:
            s.b.inputs['Roughness'].default_value = kasar
        s.b.inputs['Metallic'].default_value = logam
        s.b.inputs['Specular IOR Level'].default_value = kilap
        return s

    def tenun(s, skala):
        """Anyaman kain halus."""
        a = s.baru('ShaderNodeTexWave', bands_direction='Z')
        b = s.baru('ShaderNodeTexWave', bands_direction='DIAGONAL')
        for x in (a, b):
            x.inputs['Scale'].default_value = skala
            s.sambung(s.k, x.inputs['Vector'])
        return s.campur(0.5, a.outputs[0], b.outputs[0])


def loreng(n, terang=1.0):
    d = [srgb(x) for x in ('4b4a37', '2f3526', '6b6448', '1b1c17')]
    d = [tuple(c * terang for c in x[:3]) + (1,) for x in d]
    a = n.tangga(n.derau(17, 5, 0.6, (1, 1, 1.7)), (0.0, d[0]), (0.50, d[1]), tegas=True)
    f = n.tangga(n.derau(24, 6, 0.62, (1, 1, 1.9), 3.7), (0.0, (0, 0, 0)), (0.565, (1, 1, 1)), tegas=True)
    g = n.tangga(n.derau(33, 6, 0.62, (1, 1, 2.2), 9.1), (0.0, (0, 0, 0)), (0.60, (1, 1, 1)), tegas=True)
    return n.campur(g, n.campur(f, a, d[2]), d[3])


def bahan():
    B = {}
    n = N('seragam'); n.isi(loreng(n), 0.92, 0, 0.25)
    n.timbul((n.derau(9, 4, 0.55, (1, 1, 1)), 0.55, 0.02), (n.tenun(420), 0.25, 0.001)); B['seragam'] = n.m
    n = N('helm'); w = loreng(n, 0.95)
    n.isi(n.campur(n.tangga(n.derau(60, 8, 0.7), (0.56, (0, 0, 0)), (0.70, (0.5, 0.5, 0.5))), w, srgb('77705a')), 0.86, 0, 0.3)
    n.timbul((n.derau(42, 5, 0.6), 0.25, 0.004), (n.tenun(520), 0.25, 0.0008)); B['helm'] = n.m
    n = N('kedok'); n.isi(n.campur(n.derau(30, 6), srgb('2b2d2a'), srgb('414239')), 0.95, 0, 0.2)
    n.timbul((n.derau(26, 5, 0.6, (1, 1, 2.6)), 0.5, 0.006), (n.tenun(460), 0.45, 0.0012)); B['kedok'] = n.m
    n = N('syal'); n.isi(n.campur(n.derau(22, 6), srgb('3c3a2c'), srgb('565036')), 0.95, 0, 0.2)
    n.timbul((n.derau(18, 5, 0.6, (1, 1, 3.4)), 0.8, 0.010), (n.tenun(330), 0.5, 0.0016)); B['syal'] = n.m
    n = N('rompi'); n.isi(n.campur(n.derau(40, 7), srgb('2b2d25'), srgb('3d3f33')), 0.9, 0, 0.3)
    n.timbul((n.derau(16, 4), 0.25, 0.006), (n.tenun(300), 0.45, 0.0014)); B['rompi'] = n.m
    n = N('plastik'); n.isi(n.campur(n.tangga(n.derau(70, 8, 0.7), (0.5, (0, 0, 0)), (0.72, (1, 1, 1))), srgb('16181a'), srgb('2b2d2c')), n.tangga(n.derau(55, 7), (0.3, (0.36,) * 3), (0.7, (0.62,) * 3)), 0, 0.5)
    n.timbul((n.derau(900, 2), 0.12, 0.0006)); B['plastik'] = n.m
    n = N('logam'); n.isi(srgb('3a3a38'), n.tangga(n.derau(80, 6), (0.3, (0.25,) * 3), (0.7, (0.5,) * 3)), 0.9, 0.5); B['logam'] = n.m
    n = N('karet'); n.isi(srgb('0e0f0f'), 0.7, 0, 0.4); B['karet'] = n.m
    n = N('tulang'); n.isi(srgb('d9d3c2'), 0.85, 0, 0.2); B['tulang'] = n.m
    n = N('kuning'); n.isi(srgb('e39a2f'), 0.8, 0, 0.2); B['kuning'] = n.m
    # kaca teropong malam: menyala dari dalam, lebih terang di tengah, dengan lapisan kaca di atasnya
    n = N('nyala')
    n.isi((0.01, 0.006, 0.002, 1), 0.06, 0, 1.0)
    n.b.inputs['Coat Weight'].default_value = 1.0
    n.b.inputs['Coat Roughness'].default_value = 0.02
    at = n.baru('ShaderNodeAttribute', attribute_name='jari')
    e = n.tangga(at.outputs['Fac'], (0.0, (1.0, 0.60, 0.16)), (0.30, (1.0, 0.40, 0.040)), (0.66, (0.80, 0.17, 0.006)), (0.90, (0.22, 0.035, 0.002)), (1.0, (0.02, 0.004, 0.0)))
    n.sambung(e, n.b.inputs['Emission Color'])
    n.b.inputs['Emission Strength'].default_value = 2.3
    B['nyala'] = n.m
    return B


B = bahan()


# ------------------------------------------------------------------ bentuk
def benda(nama, P, F, mat, halus=True, siku=35):
    me = bpy.data.meshes.new(nama)
    me.from_pydata([tuple(p) for p in P], [], [tuple(f) for f in F])
    me.update()
    o = bpy.data.objects.new(nama, me)
    sc.collection.objects.link(o)
    o.parent = AKAR
    me.materials.append(B[mat])
    if halus:
        for p in me.polygons:
            p.use_smooth = True
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(siku))
        o.select_set(False)
    return o


def bulatkan(o, r, n=3):
    m = o.modifiers.new('b', 'BEVEL')
    m.width, m.segments, m.limit_method, m.angle_limit = r, n, 'ANGLE', math.radians(30)
    m.harden_normals = False
    return o


def kotak(c, u, mat, r=0.002, M=None):
    x, y, z = [v / 2 for v in u]
    P = [Vector(p) for p in ((-x, -y, -z), (x, -y, -z), (x, y, -z), (-x, y, -z), (-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z))]
    M = (Matrix.Translation(c) @ M.to_4x4()) if M else Matrix.Translation(c)
    F = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    return bulatkan(benda('kotak', [M @ p for p in P], F, mat), r)


def putaran(a, b, prof, mat, n=64, attr=False, tutup=True):
    """Benda bubut dari titik a ke arah b. prof: [(jarak, jari-jari)]."""
    a, b = Vector(a), Vector(b)
    q = (b - a).normalized().to_track_quat('Z', 'Y').to_matrix()
    P, F, J = [], [], []
    rm = max(r for _, r in prof)
    for z, r in prof:
        for i in range(n):
            t = i / n * math.tau
            P.append(a + q @ Vector((r * math.cos(t), r * math.sin(t), z)))
            J.append(r / rm)
    for k in range(len(prof) - 1):
        for i in range(n):
            j = (i + 1) % n
            F.append((k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i))
    if tutup:
        F.append(tuple(range(n - 1, -1, -1)))
        F.append(tuple((len(prof) - 1) * n + i for i in range(n)))
    o = benda('putaran', P, F, mat, True, 40)
    if attr:
        at = o.data.attributes.new('jari', 'FLOAT', 'POINT')
        at.data.foreach_set('value', J)
    return o


def halus_garis(T, n):
    """Lengkung Catmull-Rom lewat titik-titik."""
    T = [Vector(t) for t in T]
    T = [T[0] * 2 - T[1]] + T + [T[-1] * 2 - T[-2]]
    h = []
    for i in range(1, len(T) - 2):
        for k in range(n):
            t = k / n
            a, b, c, d = T[i - 1:i + 3]
            h.append(0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return h + [T[-2]]


def selang(T, r, mat, n=12, halus=10):
    c = bpy.data.curves.new('selang', 'CURVE')
    c.dimensions = '3D'
    c.bevel_depth = r
    c.bevel_resolution = 4
    s = c.splines.new('POLY')
    G = halus_garis(T, halus)
    s.points.add(len(G) - 1)
    for p, g in zip(s.points, G):
        p.co = (*g, 1)
    c.materials.append(B[mat])
    o = bpy.data.objects.new('selang', c)
    sc.collection.objects.link(o)
    o.parent = AKAR
    return o


def tali(T, luar, lebar, tebal, mat, halus=10):
    """Tali pipih lewat titik T; luar(p) = arah keluar permukaan di titik itu."""
    G = halus_garis(T, halus)
    P, F = [], []
    for i, g in enumerate(G):
        d = (G[min(i + 1, len(G) - 1)] - G[max(i - 1, 0)]).normalized()
        n = luar(g)
        n = (n - d * n.dot(d)).normalized()
        s = d.cross(n)
        for a, b in ((-1, 0), (1, 0), (1, 1), (-1, 1)):
            P.append(g + s * a * lebar / 2 + n * b * tebal)
    for i in range(len(G) - 1):
        for k in range(4):
            j = (k + 1) % 4
            F.append((i * 4 + k, i * 4 + j, i * 4 + 4 + j, i * 4 + 4 + k))
    F += [(3, 2, 1, 0), tuple((len(G) - 1) * 4 + k for k in range(4))]
    return bulatkan(benda('tali', P, F, mat), tebal * 0.35, 2)


# ------------------------------------------------------------------ badan, kedok, seragam, syal
with bpy.data.libraries.load(SRC) as (a, b):
    b.objects = ['GEO-body_male_realistic']
src = b.objects[0]
sc.collection.objects.link(src)
src.modifiers[0].levels = 3
bpy.context.view_layer.update()
dasar = bpy.data.meshes.new_from_object(src.evaluated_get(bpy.context.evaluated_depsgraph_get()))
bpy.data.objects.remove(src)


def kulit(nama, pilih, geser, mat, ratakan=0, iris=()):
    """Salin bagian badan, geser keluar. pilih(co) -> bool per titik; geser(co, no) -> jarak."""
    bm = bmesh.new()
    bm.from_mesh(dasar)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not pilih(v.co)], context='VERTS')
    for t, n in iris:
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=t, plane_no=n, clear_outer=True)
    for _ in range(ratakan):
        bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.normal_update()
    G = [(v, v.co + v.normal * geser(v.co, v.normal)) for v in bm.verts]
    for v, p in G:
        v.co = p
    me = bpy.data.meshes.new(nama)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(nama, me)
    sc.collection.objects.link(o)
    o.parent = AKAR
    me.materials.append(B[mat])
    for p in me.polygons:
        p.use_smooth = True
    return o


def tebal(o, t, arah=1):
    m = o.modifiers.new('t', 'SOLIDIFY')
    m.thickness, m.offset = t, arah
    return o


def der(p, s, z=1.0, g=0.0):
    return noise.fractal(Vector((p.x * s + g, p.y * s + g, p.z * s * z)), 0.9, 2.1, 4)


kulit('kedok', lambda c: c.z > 1.43 and abs(c.x) < 0.13, lambda c, n: 0.0035 + 0.0012 * der(c, 26, 2.2), 'kedok', 26)
kulit('seragam', lambda c: 1.02 < c.z < 1.50, lambda c, n: 0.010 + 0.007 * der(c, 11, 0.7) + 0.003 * der(c, 34, 1.0, 5), 'seragam', 8)
tebal(kulit('syal', lambda c: 1.392 < c.z < 1.492 and abs(c.x) < 0.125 and c.y < 0.09,
            lambda c, n: 0.016 + 0.020 * math.exp(-((c.z - 1.435) / 0.030) ** 2) + 0.010 * abs(der(c, 15, 3.6)) + 0.006 * math.sin(c.z * 230 + c.x * 24 + 3 * der(c, 9)), 'syal', 14), 0.004)

# rompi pelindung: panel dada, tali bahu, pita-pita kait
VX = Vector((0, 0, 0))
dada = kulit('rompi', lambda c: 1.02 < c.z < 1.40 and abs(c.x) < 0.17 and c.y < 0.02, lambda c, n: 0.034 + 0.002 * der(c, 9), 'rompi', 60,
             ((Vector((0.135, 0, 0)), Vector((1, 0, 0))), (Vector((-0.135, 0, 0)), Vector((-1, 0, 0))), (Vector((0, 0, 1.335)), Vector((0, 0, 1))),
              (Vector((0.095, 0, 1.335)), Vector((0.75, 0, 0.66))), (Vector((-0.095, 0, 1.335)), Vector((-0.75, 0, 0.66)))))
bulatkan(tebal(dada, 0.022), 0.005)
for sx in (-1, 1):
    s = kulit('bahu', lambda c, sx=sx: c.z > 1.27 and c.z < 1.47 and 0.055 < c.x * sx < 0.125, lambda c, n: 0.018, 'rompi', 30,
              ((Vector((sx * 0.066, 0, 0)), Vector((-sx, 0, 0))), (Vector((sx * 0.118, 0, 0)), Vector((sx, 0, 0)))))
    bulatkan(tebal(s, 0.014), 0.004)


def permukaan(x, z, dalam=0.056):
    """Titik di depan rompi pada x, z."""
    ok, t, n, _ = _bvh.ray_cast(Vector((x, -0.6, z)), Vector((0, 1, 0)))[0] is not None, None, None, None
    h = _bvh.ray_cast(Vector((x, -0.6, z)), Vector((0, 1, 0)))
    return (h[0], h[1]) if h[0] else (Vector((x, -0.1 - dalam, z)), Vector((0, -1, 0)))


from mathutils.bvhtree import BVHTree
bpy.context.view_layer.update()
_bvh = BVHTree.FromObject(dada, bpy.context.evaluated_depsgraph_get())
for z in (1.300, 1.262, 1.224, 1.186):
    T = [permukaan(x, z)[0] for x in np.linspace(-0.122, 0.122, 13)]
    tali(T, lambda p: Vector((p.x * 1.2, -1, 0)).normalized(), 0.025, 0.0022, 'rompi', 6)
    for x in np.linspace(-0.110, 0.110, 7):
        p, n = permukaan(x, z)
        kotak(p + n * 0.002, (0.003, 0.003, 0.026), 'karet', 0.0008, Vector((n.x, n.y, 0)).to_track_quat('-Y', 'Z').to_matrix())
# kantong magasin dan radio
for x in (-0.055, 0.0, 0.055):
    p, n = permukaan(x, 1.185)
    q = Vector((n.x, n.y, 0)).to_track_quat('-Y', 'Z').to_matrix()
    kotak(p + n * 0.020 + Vector((0, 0, -0.03)), (0.050, 0.036, 0.150), 'rompi', 0.007, q)
p, n = permukaan(0.098, 1.30)
kotak(p + Vector((0.010, 0.004, 0.0)), (0.050, 0.040, 0.110), 'rompi', 0.008)
kotak(p + Vector((0.010, 0.004, 0.070)), (0.044, 0.030, 0.040), 'plastik', 0.004)
if PANDANG != 'ikon':
    putaran(p + Vector((0.022, 0.004, 0.085)), p + Vector((0.030, 0.02, 0.3)), [(0, 0.0055), (0.02, 0.0055), (0.021, 0.0035), (0.10, 0.0030), (0.104, 0.001)], 'karet', 20)

# ------------------------------------------------------------------ helm
C = Vector((0, -0.044, 1.600))
JX, JY, JZ = 0.108, 0.134, 0.121


def rim(a):
    """Tinggi bibir helm menurut arah: 0 depan, pi belakang."""
    d = math.degrees(abs((a + math.pi) % math.tau - math.pi))
    t = [(0, 1.622), (28, 1.621), (48, 1.612), (62, 1.600), (72, 1.603), (84, 1.626), (96, 1.632), (112, 1.628), (126, 1.590), (140, 1.560), (180, 1.553)]
    for (x0, y0), (x1, y1) in zip(t, t[1:]):
        if x0 <= d <= x1:
            u = (d - x0) / (x1 - x0)
            u = u * u * (3 - 2 * u)
            return y0 + (y1 - y0) * u
    return t[-1][1]


def tempurung(a, h, g=0.0):
    """Titik permukaan helm: a arah, h 0 puncak .. 1 bibir, g jarak keluar."""
    zr = (rim(a) - C.z) / JZ
    tb = math.acos(max(-1, min(1, zr))) if zr > -1 else math.pi
    t = tb * h
    e = 0.90                                   # sedikit lebih kotak daripada bulat telur
    st, ct = math.sin(t), math.cos(t)
    sg = lambda v: math.copysign(abs(v) ** e, v)
    d = Vector((sg(st) * sg(math.sin(a)), -sg(st) * sg(math.cos(a)), sg(ct)))
    # alis helm maju sedikit di depan
    y = JY + 0.006 * max(0, math.cos(a)) ** 4 * h ** 6
    p = C + Vector((d.x * JX, d.y * y, d.z * JZ))
    n = Vector((d.x / JX, d.y / y, d.z / JZ)).normalized()
    return p + n * g, n


NA, NH = 160, 48
P, F = [], []
for j in range(NH + 1):
    for i in range(NA):
        h = max(j / NH, 0.004)
        p, n = tempurung(i / NA * math.tau, h)
        P.append(p + n * 0.0008 * der(p, 30))
for j in range(NH):
    for i in range(NA):
        k = (i + 1) % NA
        F.append((j * NA + i, (j + 1) * NA + i, (j + 1) * NA + k, j * NA + k))
F.append(tuple(range(NA)))
h = benda('helm', P, F, 'helm', True, 60)
tebal(h, 0.010, -1)
selang([tempurung(i / 120 * math.tau, 1.0, -0.004)[0] for i in range(121)], 0.0062, 'karet', halus=2)


def tempel(a0, a1, h0, h1, g, t, mat, na=14, nh=8, r=0.002):
    """Lempeng yang mengikuti lengkung helm. h diukur dalam tinggi nyata lewat fungsi atau angka."""
    P, F = [], []
    f0 = h0 if callable(h0) else (lambda a: h0)
    f1 = h1 if callable(h1) else (lambda a: h1)
    for lap in (g, g + t):
        for j in range(nh + 1):
            for i in range(na + 1):
                a = a0 + (a1 - a0) * i / na
                P.append(tempurung(a, f0(a) + (f1(a) - f0(a)) * j / nh, lap)[0])
    m = (nh + 1) * (na + 1)
    w = na + 1
    for j in range(nh):
        for i in range(na):
            q = (j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i)
            F.append(q)
            F.append(tuple(m + x for x in reversed(q)))
    tepi = [i for i in range(na)] + [j * w + na for j in range(nh)] + [nh * w + na - i for i in range(na)] + [(nh - j) * w for j in range(nh)]
    for i in range(len(tepi)):
        x, y = tepi[i], tepi[(i + 1) % len(tepi)]
        F.append((y, x, m + x, m + y))
    o = benda('tempel', P, F, mat)
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()
    return bulatkan(o, r, 2)


rd = math.radians
for s in (-1, 1):
    # rel samping dengan alur, sekrup, dan perekat
    tempel(s * rd(58), s * rd(128), 0.80, 0.93, 0.000, 0.009, 'plastik', 30, 5, 0.0022)
    tempel(s * rd(63), s * rd(122), 0.845, 0.885, 0.0085, 0.0035, 'karet', 28, 2, 0.001)
    for a in (61, 92, 125):
        p, n = tempurung(s * rd(a), 0.865, 0.007)
        putaran(p, p + n, [(0, 0.0058), (0.0032, 0.0058), (0.0042, 0.0046), (0.0042, 0.0026), (0.0028, 0.0024)], 'logam', 24)
    tempel(s * rd(66), s * rd(112), 0.44, 0.74, 0.0004, 0.0022, 'kedok', 20, 10, 0.0008)
# lambang di perekat samping: dari merek.py
L = json.load(open(os.path.join(DI, 'hasil', 'lambang.json')))
for s in (-1, 1):
    for kunci, mat in (('putih', 'tulang'), ('pangkat', 'kuning')):
        for luar, _ in L[kunci]:
            P = []
            for x, y in luar:
                u, v = (x - 50) / 100, (y - 50) / 100
                a = s * rd(89 + s * u * 27) if s > 0 else -rd(89 - u * 27)
                P.append(tempurung(a, 0.59 + v * 0.235, 0.0032)[0])
            # rapatkan titik di sisi panjang supaya mengikuti lengkung
            o = benda('tanda', P, [tuple(range(len(P)))], mat, False)
            bm = bmesh.new(); bm.from_mesh(o.data)
            bmesh.ops.triangulate(bm, faces=bm.faces); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            bm.to_mesh(o.data); bm.free()
            tebal(o, 0.0016, 0)
tempel(rd(-24), rd(24), 0.22, 0.44, 0.0004, 0.0022, 'kedok', 20, 8, 0.0008)
# dudukan teropong di dahi
tempel(rd(-15), rd(15), 0.60, 0.90, 0.0, 0.0065, 'plastik', 12, 8, 0.002)
tempel(rd(-8.5), rd(8.5), 0.65, 0.86, 0.006, 0.006, 'logam', 8, 6, 0.0015)
for a, hh in ((-11.5, 0.65), (11.5, 0.65), (-11.5, 0.86), (11.5, 0.86)):
    p, n = tempurung(rd(a), hh, 0.006)
    putaran(p, p + n, [(0, 0.0036), (0.0022, 0.0036), (0.003, 0.0028)], 'logam', 20)

# ------------------------------------------------------------------ teropong malam
ZT = 1.584
m0, mn = tempurung(0, 0.76, 0.012)
lengan = Vector((0, -0.196, 1.640))
kotak((m0 + lengan) / 2 + Vector((0, 0.004, 0.006)), (0.022, 0.046, 0.020), 'plastik', 0.003, Vector((0, -1, -0.55)).to_track_quat('-Y', 'Z').to_matrix())
kotak(Vector((0, -0.200, 1.626)), (0.030, 0.030, 0.034), 'plastik', 0.004)
kotak(Vector((0, -0.202, 1.612)), (0.088, 0.024, 0.014), 'plastik', 0.0035)
putaran((0.018, -0.196, 1.640), (0.03, -0.196, 1.640), [(0, 0.0085), (0.010, 0.0085), (0.012, 0.007)], 'logam', 32)
putaran((-0.018, -0.196, 1.640), (-0.03, -0.196, 1.640), [(0, 0.0085), (0.010, 0.0085), (0.012, 0.007)], 'logam', 32)
for s in (-1, 1):
    x = s * 0.0335
    d = Vector((s * 0.05, -1, -0.05)).normalized()
    a = Vector((x, -0.160, ZT + 0.002))
    kotak(Vector((x, -0.202, 1.604)), (0.022, 0.026, 0.018), 'plastik', 0.003)
    # penutup mata karet, tabung, gelang fokus, corong depan
    putaran(a - d * 0.006, a + d, [(0, 0.0205), (0.004, 0.0220), (0.011, 0.0200), (0.014, 0.0168), (0.020, 0.0168)], 'karet')
    putaran(a + d * 0.013, a + d, [(0, 0.0168), (0.001, 0.0180), (0.018, 0.0180), (0.019, 0.0165), (0.021, 0.0165), (0.022, 0.0188), (0.044, 0.0188), (0.045, 0.0178)], 'plastik')
    prof = []
    for i in range(12):
        z = 0.044 + i * 0.0019
        prof += [(z, 0.0205), (z + 0.0011, 0.0205), (z + 0.0012, 0.0195), (z + 0.0018, 0.0195)]
    putaran(a + d * 0.013, a + d, prof, 'karet')
    putaran(a + d * 0.013, a + d, [(0.066, 0.0195), (0.0665, 0.0225), (0.086, 0.0235), (0.088, 0.0228), (0.088, 0.0200), (0.078, 0.0188)], 'plastik', tutup=False)
    K = [(0.0775 + 0.0030 * (1 - (r / 0.0190) ** 2), max(r, 1e-5)) for r in np.linspace(0.0190, 0.0, 20)]
    putaran(a + d * 0.013, a + d, K, 'nyala', 64, True)
    putaran(a + d * 0.013, a + d, [(0.0800, 0.0202), (0.0835, 0.0202), (0.0835, 0.0178), (0.0800, 0.0172)], 'logam', tutup=False)
kotak(Vector((0.030, 0.0, 0)) + Vector((0.032, -0.188, 1.590)), (0.010, 0.030, 0.012), 'plastik', 0.002)

# ------------------------------------------------------------------ pelindung telinga, mikrofon, tali dagu
for s in (-1, 1):
    q = Matrix.Rotation(s * rd(-6), 3, 'Z') @ Matrix.Rotation(rd(8), 3, 'X')
    kotak(Vector((s * 0.098, -0.034, 1.562)), (0.022, 0.068, 0.084), 'karet', 0.010, q)
    kotak(Vector((s * 0.113, -0.034, 1.562)), (0.026, 0.060, 0.078), 'plastik', 0.010, q)
    kotak(Vector((s * 0.1265, -0.034, 1.560)), (0.006, 0.036, 0.048), 'karet', 0.0025, q)
    selang([(s * 0.118, -0.034, 1.600), (s * 0.121, -0.036, 1.618), (s * 0.117, -0.040, 1.636)], 0.0042, 'logam')
    kel = lambda p, s=s: Vector((s, -0.25, 0)).normalized()
    tali([(s * 0.099, -0.098, 1.606), (s * 0.090, -0.094, 1.560), (s * 0.077, -0.100, 1.512), (s * 0.054, -0.122, 1.480), (s * 0.020, -0.146, 1.468)], lambda p, s=s: Vector((s * max(0.15, abs(p.x) * 12), -0.5, -0.35 if p.z < 1.5 else 0)).normalized(), 0.017, 0.0024, 'kedok')
    tali([(s * 0.088, 0.024, 1.590), (s * 0.090, -0.004, 1.545), (s * 0.083, -0.052, 1.512), (s * 0.074, -0.104, 1.505)], kel, 0.015, 0.0024, 'kedok')
kotak(Vector((0, -0.156, 1.470)), (0.052, 0.018, 0.026), 'kedok', 0.007, Matrix.Rotation(rd(28), 3, 'X'))
selang([(-0.124, -0.056, 1.545), (-0.122, -0.092, 1.528), (-0.098, -0.142, 1.512), (-0.062, -0.176, 1.507)], 0.0026, 'karet')
putaran((-0.066, -0.173, 1.507), (-0.036, -0.186, 1.507), [(0, 0.004), (0.003, 0.0085), (0.024, 0.0085), (0.028, 0.005)], 'karet', 32)

# ------------------------------------------------------------------ cahaya, latar, kamera
lt = N('latar')
lt.t.nodes.remove(lt.b)
em = lt.baru('ShaderNodeEmission')
lt.sambung(em.outputs[0], lt.o.inputs[0])
uv = lt.baru('ShaderNodeTexCoord').outputs['UV']


def jarak(cx, cy, r):
    m = lt.baru('ShaderNodeVectorMath', operation='DISTANCE')
    lt.sambung(uv, m.inputs[0])
    m.inputs[1].default_value = (cx, cy, 0)
    n = lt.baru('ShaderNodeMapRange', interpolation_type='SMOOTHERSTEP')
    lt.sambung(m.outputs['Value'], n.inputs[0])
    n.inputs[1].default_value, n.inputs[2].default_value, n.inputs[3].default_value, n.inputs[4].default_value = 0, r, 1, 0
    return n.outputs[0]


lt.k = uv
asap = lt.tangga(lt.derau(2.3, 8, 0.56, None, 0.0), (0.28, (0.62,) * 3), (0.74, (1.12,) * 3))
w = lt.campur(jarak(0.52, 0.60, 0.80), (0.020, 0.0075, 0.0030, 1), (0.74, 0.205, 0.018, 1))
w = lt.campur(jarak(0.52, 0.62, 0.46), w, (1.18, 0.43, 0.055, 1))
w = lt.campur(1.0, w, asap, 'MULTIPLY')
lt.sambung(w, em.inputs[0])
em.inputs[1].default_value = 0.85
bpy.ops.mesh.primitive_plane_add(size=1)
q = bpy.context.object
q.data.materials.append(lt.m)


def lampu(pos, ke, kuat, warna, ukuran):
    l = bpy.data.lights.new('l', 'AREA')
    l.energy, l.color, l.shape, l.size = kuat, warna, 'DISK', ukuran
    o = bpy.data.objects.new('l', l)
    sc.collection.objects.link(o)
    o.location = pos
    o.rotation_euler = (Vector(ke) - Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
    return o


pusat = Vector((0, -0.07, 1.57))
lampu((0.75, 0.55, 2.05), pusat, 34, (1.0, 0.55, 0.20), 0.45)      # tepi kuning dari belakang kanan
lampu((-0.85, 0.35, 1.75), pusat, 22, (0.62, 0.80, 1.0), 0.40)     # tepi dingin dari belakang kiri
lampu((-0.60, -1.10, 2.10), pusat, 17, (0.95, 0.97, 1.0), 0.70)    # utama dari depan atas
lampu((0.7, -0.9, 1.25), pusat, 3.4, (1.0, 0.75, 0.5), 0.8)
wd = bpy.data.worlds.new('w')
sc.world = wd
wd.use_nodes = True
wd.node_tree.nodes['Background'].inputs[0].default_value = (0.010, 0.012, 0.013, 1)

kam = bpy.data.cameras.new('k')
k = bpy.data.objects.new('k', kam)
sc.collection.objects.link(k)
sc.camera = k
kam.lens = 85
kam.sensor_width = 36
AKAR.rotation_euler = (0, 0, rd(17))
if PANDANG == 'ikon':
    tuju, jauh, lebar = Vector((0.004, -0.05, 1.560)), 1.24, 1.0
elif PANDANG == 'dekat':
    tuju, jauh, lebar = Vector((0.0, -0.05, 1.585)), 0.95, 1.0
else:
    tuju, jauh, lebar = Vector((float(arg[5]), -0.05, float(arg[6]))), float(arg[7]), 1.0
k.location = tuju + Vector((0.0, -jauh, -0.16 if PANDANG == 'ikon' else -0.10))
k.rotation_euler = (tuju - k.location).to_track_quat('-Z', 'Y').to_euler()
kam.dof.use_dof = True
kam.dof.focus_distance = (Vector((0, -0.25, 1.59)) - k.location).length
kam.dof.aperture_fstop = 4.0
# latar selalu memenuhi layar
dl = 1.5
arah = (tuju - k.location).normalized()
q.location = tuju + arah * dl
q.rotation_euler = k.rotation_euler
u = (jauh + dl) * 36 / 85 * 1.06
asp = W / H
q.scale = (u * (1 if asp >= 1 else asp), u / (asp if asp >= 1 else 1), 1)
if '--polos' in arg:
    q.visible_camera = False          # cahayanya tetap ada
    sc.render.film_transparent = True

sc.render.engine = 'CYCLES'
sc.cycles.samples = SPP
sc.cycles.use_denoising = True
sc.cycles.max_bounces = 5
sc.cycles.device = 'CPU'
sc.render.threads_mode = 'FIXED'
sc.render.threads = 4
sc.render.resolution_x, sc.render.resolution_y = W, H
sc.view_settings.view_transform = 'AgX'
sc.view_settings.look = 'AgX - Medium High Contrast'
sc.view_settings.exposure = 0.35
sc.render.image_settings.file_format = 'PNG'
sc.render.image_settings.color_mode = 'RGBA' if '--polos' in arg else 'RGB'
sc.render.use_stamp = False
sc.render.filepath = KELUAR
bpy.ops.render.render(write_still=True)
print('SELESAI', KELUAR)
