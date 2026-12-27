# Tempat tiruan untuk uji di komputer (tidak ikut ke aplikasi): halaman dengan rumah, pohon, dan pemain tiruan.
# blender -b --factory-startup --python tempat_uji.py -- [lebar]
import bpy, sys, os, math, random
from mathutils import Vector
DI = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(DI, 'sumber', 'manusia', 'human-base-meshes-bundle-v1.4.1', 'human_base_meshes_bundle.blend')
OUT = os.path.join(DI, '..', 'game', 'uji')
arg = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
W = int(arg[0]) if arg else 3072
random.seed(3)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.world = bpy.data.worlds.new('w')
sc.world.use_nodes = True
nt = sc.world.node_tree
sky = nt.nodes.new('ShaderNodeTexSky')
sky.sun_elevation = math.radians(38)
sky.sun_rotation = math.radians(215)
try:
    sky.sky_type = 'MULTIPLE_SCATTERING'
except Exception:
    pass
sky.sun_intensity = 0.4
nt.links.new(sky.outputs[0], nt.nodes['Background'].inputs[0])
nt.nodes['Background'].inputs[1].default_value = 0.11
M = -1.45                       # tinggi mata


def bahan(nama, a, b, skala=8.0, kasar=.85, bata=None, benjol=.2):
    m = bpy.data.materials.new(nama)
    m.use_nodes = True
    t = m.node_tree
    p = t.nodes['Principled BSDF']
    p.inputs['Roughness'].default_value = kasar
    c = t.nodes.new('ShaderNodeTexCoord')
    n = t.nodes.new('ShaderNodeTexNoise')
    n.inputs['Scale'].default_value = skala
    n.inputs['Detail'].default_value = 12
    n.inputs['Roughness'].default_value = .68
    t.links.new(c.outputs['Object'], n.inputs['Vector'])
    r = t.nodes.new('ShaderNodeValToRGB')
    r.color_ramp.elements[0].position, r.color_ramp.elements[1].position = .35, .68
    r.color_ramp.elements[0].color, r.color_ramp.elements[1].color = (*a, 1), (*b, 1)
    t.links.new(n.outputs[0], r.inputs[0])
    akhir = r.outputs[0]
    if bata:
        k = t.nodes.new('ShaderNodeTexBrick')
        k.inputs['Scale'].default_value = bata
        k.inputs['Mortar'].default_value = (.32, .31, .29, 1)
        k.inputs['Mortar Size'].default_value = .012
        mp = t.nodes.new('ShaderNodeMapping')
        mp.inputs['Rotation'].default_value = (math.radians(90), 0, 0)
        t.links.new(c.outputs['Object'], mp.inputs[0])
        t.links.new(mp.outputs[0], k.inputs['Vector'])
        t.links.new(akhir, k.inputs['Color1'])
        t.links.new(akhir, k.inputs['Color2'])
        akhir = k.outputs[0]
    t.links.new(akhir, p.inputs['Base Color'])
    b_ = t.nodes.new('ShaderNodeBump')
    b_.inputs['Strength'].default_value = benjol
    t.links.new(n.outputs[0], b_.inputs['Height'])
    t.links.new(b_.outputs[0], p.inputs['Normal'])
    return m


def kotak(x, y, z, sx, sy, sz, m, rz=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z + M), rotation=(0, 0, rz))
    o = bpy.context.object
    o.scale = (sx, sy, sz)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(m)
    return o


rumput = bahan('rumput', (.030, .055, .012), (.10, .13, .035), 3.0, .95, None, .6)
beton = bahan('beton', (.17, .165, .155), (.33, .32, .30), 9.0, .85, None, .25)
bata = bahan('bata', (.24, .085, .05), (.36, .15, .09), 5, .85, 3.2, .2)
plester = bahan('plester', (.52, .47, .37), (.66, .61, .50), 1.6, .9, None, .1)
genteng = bahan('genteng', (.22, .07, .035), (.33, .12, .06), 7, .8, 5.0, .4)
kayu = bahan('kayu', (.09, .05, .025), (.19, .11, .055), 14, .7)
kaca = bahan('kaca', (.02, .03, .035), (.03, .045, .05), 1, .08)
daun = bahan('daun', (.018, .045, .008), (.075, .13, .025), 6, .7, None, .4)
kulit_kayu = bahan('kulit', (.07, .05, .032), (.17, .13, .09), 20, .95, None, .7)
bpy.ops.mesh.primitive_plane_add(size=160, location=(0, 0, M))
bpy.context.object.data.materials.append(rumput)
kotak(0, 1, 0.0, 15, 17, .05, beton)
kotak(0, 30, 0.0, 6, 42, .04, beton)
# rumah di depan kiri
kotak(-9, 13, 1.7, 9, 6, 3.4, plester)
for x in (-11.4, -6.6):
    kotak(x, 9.98, 1.75, 1.7, .10, 1.5, kayu)
    kotak(x, 9.95, 1.75, 1.45, .10, 1.25, kaca)
kotak(-9, 9.97, 1.1, 1.1, .12, 2.2, kayu)
for s in (-1, 1):
    o = kotak(-9, 13 + s * 1.95, 4.25, 10, 4.5, .14, genteng)
    o.rotation_euler = (-s * math.radians(27), 0, 0)
# tembok bata keliling
kotak(11, 6, 1.1, .25, 24, 2.2, bata)
kotak(3.5, 20, 1.1, 8, .25, 2.2, bata)
kotak(-13, -12, 1.1, 14, .25, 2.2, bata)
kotak(7, -14, 1.1, 14, .25, 2.2, bata)
# benda di halaman
for x, y, s, r in ((4.6, 9.4, .95, .3), (5.7, 9.0, .95, -.15), (5.1, 9.2, .95, .1), (-4.4, 6.4, .8, .5)):
    kotak(x, y, s * .5 + (.95 if (x, y) == (5.1, 9.2) else 0), s, s, s, kayu, r)
for x, y in ((7.6, 4.2), (8.3, 4.7), (7.9, 5.3)):
    bpy.ops.mesh.primitive_cylinder_add(radius=.29, depth=.9, location=(x, y, .45 + M), vertices=32)
    bpy.context.object.data.materials.append(bahan('tong', (.05, .10, .16), (.10, .16, .22), 6, .5))
    bpy.ops.object.shade_smooth_by_angle()


def pohon(x, y, t):
    bpy.ops.mesh.primitive_cone_add(radius1=.24, radius2=.10, depth=t, location=(x, y, t / 2 + M), vertices=12)
    bpy.context.object.data.materials.append(kulit_kayu)
    # satu daun besar dipakai berulang supaya hemat
    n = 7000
    vs, fs = [], []
    for i in range(n):
        g = random.randrange(9)
        rg = random.Random(int(x * 31 + y * 7) + g)
        c = Vector((rg.uniform(-1.4, 1.4), rg.uniform(-1.4, 1.4), rg.uniform(-.5, 1.6))) * (t * .26)
        d = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, 1))).normalized() * random.random() ** .4 * t * .22
        p = Vector((x, y, t * 1.02 + M)) + c + d
        a = Vector((random.gauss(0, 1), random.gauss(0, 1), random.gauss(0, .6))).normalized() * .15
        b = a.cross(Vector((random.gauss(0, 1), random.gauss(0, 1), 1))).normalized() * .15
        k = len(vs)
        vs += [p - a, p + b, p + a, p - b]
        fs.append((k, k + 1, k + 2, k + 3))
    me = bpy.data.meshes.new('d')
    me.from_pydata(vs, [], fs)
    me.materials.append(daun)
    o = bpy.data.objects.new('d', me)
    sc.collection.objects.link(o)


for x, y, t in ((16, 14, 6), (14.5, 24, 7), (-20, 20, 7), (-2, 26, 6.5), (9, 27, 6), (-19, 4, 6), (-16, -6, 6.5), (16, -3, 6), (2, -20, 7), (-7, -18, 6), (18, -14, 7), (24, 6, 8), (-26, 12, 8), (-12, 30, 8), (4, 36, 8), (22, 26, 8)):
    pohon(x, y, t)

# pemain tiruan
with bpy.data.libraries.load(SRC) as (a, b):
    nm = [o for o in a.objects if 'body' in o.lower() and 'realistic' in o.lower()] or [o for o in a.objects if 'body' in o.lower()]
    print('TUBUH', nm[:12])
    b.objects = ['GEO-body_male_realistic', 'GEO-body_female_realistic']
badan = [o for o in b.objects if o and o.type == 'MESH']


def bahan_orang(i):
    baju = [(.045, .055, .035), (.06, .05, .04), (.03, .035, .05), (.07, .065, .05)][i % 4]
    celana = [(.05, .045, .03), (.02, .02, .022), (.06, .055, .04), (.03, .03, .03)][i % 4]
    m = bpy.data.materials.new('orang%d' % i)
    m.use_nodes = True
    t = m.node_tree
    p = t.nodes['Principled BSDF']
    p.inputs['Roughness'].default_value = .85
    c = t.nodes.new('ShaderNodeTexCoord')
    s = t.nodes.new('ShaderNodeSeparateXYZ')
    t.links.new(c.outputs['Generated'], s.inputs[0])
    r = t.nodes.new('ShaderNodeValToRGB')
    r.color_ramp.interpolation = 'CONSTANT'
    e = r.color_ramp.elements
    e[0].color = (.02, .02, .02, 1)
    e[1].position, e[1].color = .055, (*celana, 1)
    for ps, cl in ((.55, baju), (.835, (.34, .20, .13)), (.945, (.012, .010, .008))):
        x = e.new(ps)
        x.color = (*cl, 1)
    t.links.new(s.outputs[2], r.inputs[0])
    t.links.new(r.outputs[0], p.inputs['Base Color'])
    return m


ORANG = ((-1.6, 7.2), (1.9, 6.2), (4.4, 6.8), (-4.8, 5.0), (0.3, 11.5))
for i, (x, y) in enumerate(ORANG):
    s = badan[i % len(badan)]
    o = s.copy()
    o.data = s.data.copy()
    sc.collection.objects.link(o)
    o.data.materials.clear()
    o.data.materials.append(bahan_orang(i))
    bpy.context.view_layer.update()
    zs = [(o.matrix_world @ Vector(c)) for c in o.bound_box]
    t = max(v.z for v in zs) - min(v.z for v in zs)
    k = 1.70 / t
    o.scale = [q * k for q in o.scale]
    o.rotation_euler.z = math.atan2(-x, y) * -1 + math.pi * 0
    bpy.context.view_layer.update()
    zs = [(o.matrix_world @ Vector(c)) for c in o.bound_box]
    o.location += Vector((x - sum(v.x for v in zs) / 8, y - sum(v.y for v in zs) / 8, M - min(v.z for v in zs)))
    o.data.shade_smooth()

cam = bpy.data.cameras.new('c')
cam.type = 'PANO'
cam.panorama_type = 'EQUIRECTANGULAR'
co = bpy.data.objects.new('c', cam)
co.rotation_euler = (math.radians(90), 0, 0)
sc.collection.objects.link(co)
sc.camera = co
sc.render.engine = 'CYCLES'
sc.cycles.samples = 40
sc.cycles.use_denoising = True
sc.cycles.max_bounces = 5
sc.render.resolution_x, sc.render.resolution_y = W, W // 2
sc.view_settings.view_transform = 'AgX'
sc.view_settings.look = 'AgX - Medium High Contrast'
sc.view_settings.exposure = 0.35
sc.render.image_settings.file_format = 'JPEG'
sc.render.image_settings.quality = 92
sc.render.filepath = os.path.join(OUT, 'tempat.jpg')
bpy.ops.render.render(write_still=True)
print('JADI')
