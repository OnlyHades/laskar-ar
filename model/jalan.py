# blender -b --factory-startup --python jalan.py -- <senjata> <lihat|panggang> [resolusi]
import bpy, sys, os, math, json, time
import numpy as np
sys.dont_write_bytecode = True
DI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, DI)
from mathutils import Vector, Matrix
import kit, bahan
from kit import MM

arg = sys.argv[sys.argv.index('--') + 1:]
nama, tugas = arg[0], arg[1]
RES = int(arg[2]) if len(arg) > 2 else 2048
KELUAR = os.path.join(DI, 'hasil')
ASET = os.path.join(DI, '..', 'game', 'aset', 'senjata')
os.makedirs(KELUAR, exist_ok=True)
os.makedirs(ASET, exist_ok=True)

kit.bersih()
import importlib
for modul in ('senjata_ar', 'senjata_ak', 'senjata_hk', 'senjata_jitu', 'senjata_lain', 'pistol', 'drone'):
    if os.path.exists(os.path.join(DI, modul + '.py')):
        md = importlib.import_module(modul)
        if hasattr(md, nama):
            k = getattr(md, nama)()
            break
else:
    raise SystemExit('senjata tidak ada: ' + nama)

sc = bpy.context.scene


def ukiran():
    """Gambar huruf dan garis dengan ukuran 0.1 mm per titik, lewat objek teks Blender -> numpy sederhana."""
    if not k.tulisan and not k.garis:
        return
    from ukir import gambar
    ys = [t[1] for t in k.tulisan] + [p[0] for g in k.garis for p in g[0]]
    zs = [t[2] for t in k.tulisan] + [p[1] for g in k.garis for p in g[0]]
    y0, y1, z0, z1 = min(ys) - 60, max(ys) + 60, min(zs) - 20, max(zs) + 20
    arr = gambar(k.tulisan, k.garis, y0, y1, z0, z1, 8)
    h, w = arr.shape[:2]
    im = bpy.data.images.new('ukir', w, h, alpha=False, float_buffer=False)
    im.colorspace_settings.name = 'Non-Color'
    im.pixels.foreach_set(arr.astype(np.float32).ravel())
    im.update()
    bahan.UKIR = (im, y0, z0, y1 - y0, z1 - z0)


# ---------- terapkan modifier, beri bahan, satukan per kelompok ----------
MAT = {}


def slot(nm, tepi):
    if (nm, tepi) not in MAT:
        MAT[(nm, tepi)] = bpy.data.materials.new('%s|%d' % (nm, tepi))
    return MAT[(nm, tepi)]


kelompok = {}
for g, obs in k.kel.items():
    jadi = []
    for ob in obs:
        nm = ob['mat']
        ob.data.materials.clear()
        ob.data.materials.append(slot(nm, 0))
        ob.data.materials.append(slot(nm, 1))
        for p in ob.data.polygons:
            p.material_index = 0
        for m in ob.modifiers:
            if m.type == 'BEVEL':
                m.material = 1
        hal = ob['halus']
        k.jadikan(ob)
        me = ob.data
        if len(me.polygons) == 0:
            print('KOSONG', ob.name)
            continue
        for p in me.polygons:
            p.use_smooth = True
        me.set_sharp_from_angle(angle=math.radians(hal))
        for a in list(me.attributes):
            if a.name == 'asal':
                me.attributes.remove(a)
        at = me.attributes.new('asal', 'FLOAT_VECTOR', 'POINT')
        co = np.empty(len(me.vertices) * 3, np.float32)
        me.vertices.foreach_get('co', co)
        at.data.foreach_set('vector', co)
        jadi.append(ob)
    bpy.ops.object.select_all(action='DESELECT')
    for ob in jadi:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = jadi[0]
    if len(jadi) > 1:
        bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = g
    ob.data.name = g
    ob.data.transform(Matrix.Scale(MM, 4))
    if g != 'Kaca':
        m = ob.modifiers.new('wn', 'WEIGHTED_NORMAL')
        m.keep_sharp = True
        m.weight = 60
        k.jadikan(ob)
    kelompok[g] = ob

tris = {g: sum(len(p.vertices) - 2 for p in o.data.polygons) for g, o in kelompok.items()}
print('SEGITIGA', sum(tris.values()), tris)
ukiran()


def pasang(mode):
    for ob in kelompok.values():
        for i, s in enumerate(ob.material_slots):
            nm, tepi = s.material.name.split('|') if '|' in s.material.name else s.material['asli'].split('|')
            if nm == 'kaca':
                ob.data.materials[i] = bahan.kaca()
                ob.data.materials[i]['asli'] = nm + '|' + tepi
                continue
            key = '%s_%s_%s' % (nm, tepi, mode)
            mt = bpy.data.materials.get(key) or bahan.buat(nm, int(tepi), mode)
            mt['asli'] = nm + '|' + tepi
            ob.data.materials[i] = mt


def dunia():
    w = bpy.data.worlds.new('w')
    sc.world = w
    w.use_nodes = True
    nt = w.node_tree
    bg = nt.nodes['Background']
    tc = nt.nodes.new('ShaderNodeTexCoord')
    gr = nt.nodes.new('ShaderNodeSeparateXYZ')
    cr = nt.nodes.new('ShaderNodeValToRGB')
    mp = nt.nodes.new('ShaderNodeMapRange')
    mp.inputs['From Min'].default_value = -1
    nt.links.new(tc.outputs['Generated'], gr.inputs[0])
    nt.links.new(gr.outputs[2], mp.inputs[0])
    nt.links.new(mp.outputs[0], cr.inputs[0])
    e = cr.color_ramp.elements
    e[0].color = (.10, .09, .08, 1)
    e[1].color = (1.0, 1.02, 1.08, 1)
    x = cr.color_ramp.elements.new(0.5)
    x.color = (.45, .45, .46, 1)
    nt.links.new(cr.outputs[0], bg.inputs[0])
    bg.inputs[1].default_value = 0.55
    for loc, uk, e_, rot in (((0.9, -0.3, 1.1), (0.5, 1.4), 40, None), ((-1.0, 0.5, 0.7), (0.3, 1.3), 16, None), ((0.1, -1.1, 0.5), (0.9, 0.3), 9, None)):
        ld = bpy.data.lights.new('l', 'AREA')
        ld.shape = 'RECTANGLE'
        ld.size, ld.size_y, ld.energy = uk[0], uk[1], e_
        lo = bpy.data.objects.new('l', ld)
        sc.collection.objects.link(lo)
        lo.location = loc
        lo.rotation_euler = (Vector((0, 0.05, 0)) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()


def siap_render(w=1500, h=700, s=40):
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = s
    sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = w, h
    sc.render.use_stamp = False
    sc.view_settings.view_transform = 'AgX'
    sc.view_settings.look = 'AgX - Medium High Contrast'


def foto(berkas, dari, ke, fov=30, roll=0):
    cam = bpy.data.cameras.new('c')
    cam.angle = math.radians(fov)
    cam.clip_start = 0.005
    co = bpy.data.objects.new('c', cam)
    sc.collection.objects.link(co)
    co.location = dari
    co.rotation_euler = (Vector(ke) - Vector(dari)).to_track_quat('-Z', 'Y').to_euler()
    sc.camera = co
    sc.render.filepath = berkas
    bpy.ops.render.render(write_still=True)


bpy.context.view_layer.update()
semua = [o for o in kelompok.values()]
lo = Vector((min(min((o.matrix_world @ Vector(c))[i] for c in o.bound_box) for o in semua) for i in range(3)))
hi = Vector((max(max((o.matrix_world @ Vector(c))[i] for c in o.bound_box) for o in semua) for i in range(3)))
pj, tg = hi.y - lo.y, (lo + hi) / 2
print('UKURAN mm', [round(v * 1000) for v in (hi - lo)])

if tugas == 'lihat':
    pasang('pbr')
    dunia()
    siap_render(1500, 720, 24)
    j = max(pj, (hi.z - lo.z) * 2.15, (hi.x - lo.x)) * 2.05
    sudut = arg[3].split(',') if len(arg) > 3 else ['kanan', 'fps']
    if 'kanan' in sudut:
        foto(os.path.join(KELUAR, nama + '_kanan.png'), (tg.x + j, tg.y, tg.z + 0.02), tg, 30)
    if 'kiri' in sudut:
        foto(os.path.join(KELUAR, nama + '_kiri.png'), (tg.x - j, tg.y, tg.z + 0.02), tg, 30)
    if 'depan' in sudut:
        foto(os.path.join(KELUAR, nama + '_depan.png'), (tg.x + j * .55, tg.y + j * .62, tg.z + j * .28), tg, 28)
    if 'fps' in sudut:
        foto(os.path.join(KELUAR, nama + '_fps.png'), (-0.10, -0.42, 0.17), (0.0, 0.30, -0.02), 58)
    if 'miring' in sudut:
        foto(os.path.join(KELUAR, nama + '_miring.png'), (tg.x + j * .62, tg.y + j * .72, tg.z + j * .42), tg, 28)
    raise SystemExit

# ---------- UV satu atlas ----------
t0 = time.time()
gerak = [o for g, o in kelompok.items() if g != 'Kaca']
bpy.ops.object.select_all(action='DESELECT')
for o in gerak:
    while o.data.uv_layers:
        o.data.uv_layers.remove(o.data.uv_layers[0])
    o.data.uv_layers.new(name='UV')
    o.select_set(True)
bpy.context.view_layer.objects.active = gerak[0]
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=0.0, area_weight=0.0, correct_aspect=True, scale_to_bounds=False)
bpy.ops.object.mode_set(mode='OBJECT')
# bagian jauh dari mata dibuat lebih kecil di atlas, bagian dekat lebih besar
from bpy_extras.mesh_utils import mesh_linked_uv_islands
depan = hi.y
for o in gerak:
    me = o.data
    uv = me.uv_layers[0].data
    for isl in mesh_linked_uv_islands(me):
        ls = [l for p in isl for l in me.polygons[p].loop_indices]
        cy = sum(me.polygons[p].center.y for p in isl) / len(isl)
        t = max(0.0, min(1.0, (cy - 0.10) / max(0.05, depan - 0.10)))
        f = 1.25 - 0.62 * t
        cx = Vector((0, 0))
        for l in ls:
            cx += uv[l].uv
        cx /= len(ls)
        for l in ls:
            uv[l].uv = cx + (uv[l].uv - cx) * f
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.select_all(action='SELECT')
bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method='FRACTION', margin=0.0011, shape_method='AABB')
bpy.ops.object.mode_set(mode='OBJECT')
print('UV', round(time.time() - t0), 'dtk')

# ---------- panggang pada salinan yang dipisah-pisah ----------
geser = {'Badan': (0, 0, 0), 'Magasin': (0, 0, -.6), 'Baut': (.6, 0, 0), 'Tuas': (-.6, 0, 0), 'Pelatuk': (0, 0, .6), 'Pompa': (0, 0, -.9), 'Palu': (0, .0, .9), 'Peluru': (1.0, 0, 0)}
asli_mat = {o.name: [m for m in o.data.materials] for o in gerak}


def kartu_grafis():
    sc.cycles.device = 'CPU'
    if 'cpu' in arg:
        return
    try:
        p = bpy.context.preferences.addons['cycles'].preferences
        p.compute_device_type = 'CUDA'
        for d in p.get_devices_for_type('CUDA'):
            d.use = d.type == 'CUDA'
        sc.cycles.device = 'GPU'
    except Exception as e:
        print('TANPA KARTU GRAFIS', e)


def panggang(mode, berkas, sampel):
    t = time.time()
    pasang(mode)
    sal = []
    bpy.ops.object.select_all(action='DESELECT')
    for o in gerak:
        c = o.copy()
        c.data = o.data.copy()
        sc.collection.objects.link(c)
        c.location = geser.get(o.name, (0, 0, 1.4 + 1.1 * len(sal)))
        sal.append(c)
    for o in kelompok.values():
        o.hide_render = True
    for c in sal:
        c.select_set(True)
    bpy.context.view_layer.objects.active = sal[0]
    if len(sal) > 1:
        bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    im = bpy.data.images.new(mode, RES, RES, alpha=False, float_buffer=False)
    im.colorspace_settings.name = 'sRGB' if mode == 'warna' else 'Non-Color'
    for m in ob.data.materials:
        nd = m.node_tree.nodes.new('ShaderNodeTexImage')
        nd.image = im
        m.node_tree.nodes.active = nd
    sc.render.engine = 'CYCLES'
    kartu_grafis()
    sc.cycles.samples = sampel
    sc.cycles.use_adaptive_sampling = False
    sc.render.bake.margin = 6
    sc.render.bake.use_clear = True
    if mode == 'normal':
        bpy.ops.object.bake(type='NORMAL', normal_space='TANGENT')
    else:
        bpy.ops.object.bake(type='EMIT')
    im.filepath_raw = berkas
    im.file_format = 'PNG'
    im.save()
    bpy.data.objects.remove(ob, do_unlink=True)
    for o in kelompok.values():
        o.hide_render = False
    print('PANGGANG', mode, round(time.time() - t), 'dtk', flush=True)
    return im


ims = {}
for mode, s in (('warna', 4), ('orm', 5), ('normal', 3)):
    ims[mode] = panggang(mode, os.path.join(ASET, '%s_%s.png' % (nama, mode)), s)

# ---------- bahan akhir, pusat putar, titik, ekspor ----------
fm = bpy.data.materials.new('Senjata')
fm.use_nodes = True
nt = fm.node_tree
p = nt.nodes['Principled BSDF']
for mode in ims:
    tx = nt.nodes.new('ShaderNodeTexImage')
    tx.image = ims[mode]
    if mode == 'warna':
        nt.links.new(tx.outputs[0], p.inputs['Base Color'])
    elif mode == 'orm':
        sp = nt.nodes.new('ShaderNodeSeparateColor')
        nt.links.new(tx.outputs[0], sp.inputs[0])
        nt.links.new(sp.outputs[1], p.inputs['Roughness'])
        nt.links.new(sp.outputs[2], p.inputs['Metallic'])
    else:
        nm = nt.nodes.new('ShaderNodeNormalMap')
        nt.links.new(tx.outputs[0], nm.inputs['Color'])
        nt.links.new(nm.outputs[0], p.inputs['Normal'])
kc = bahan.kaca()
for g, o in kelompok.items():
    o.data.materials.clear()
    o.data.materials.append(kc if g == 'Kaca' else fm)
    for q in o.data.polygons:
        q.material_index = 0
    for a in [a for a in o.data.attributes if a.name == 'asal']:
        o.data.attributes.remove(a)
dunia()
siap_render(1500, 720, 24)
kartu_grafis()
sc.cycles.samples = 12
foto(os.path.join(KELUAR, nama + '_jadi.png'), (-0.10, -0.42, 0.17), (0.0, 0.30, -0.02), 58)

pangkal = bpy.data.objects.new(nama, None)
sc.collection.objects.link(pangkal)
for g, o in kelompok.items():
    pv = Vector(k.titik.get(g, (0, 0, 0))) * MM
    o.data.transform(Matrix.Translation(-pv))
    o.location = pv
    o.parent = pangkal
for t, v in k.titik.items():
    if t in kelompok:
        continue
    e = bpy.data.objects.new('T_' + t, None)
    sc.collection.objects.link(e)
    e.location = Vector(v) * MM
    e.parent = pangkal
bpy.ops.object.select_all(action='DESELECT')
for o in [pangkal] + list(pangkal.children):
    o.select_set(True)
# ekspor tanpa gambar; bahan dipasang di Godot
kos = bpy.data.materials.new('Senjata_kosong')
for g, o in kelompok.items():
    if g != 'Kaca':
        o.data.materials[0] = kos
bpy.ops.export_scene.gltf(filepath=os.path.join(ASET, nama + '.glb'), use_selection=True, export_format='GLB', export_yup=True,
                          export_tangents=True, export_normals=True, export_animations=False, export_materials='EXPORT', export_apply=False)
print('SELESAI', nama, round(time.time() - t0), 'dtk', sum(tris.values()), 'segitiga')
