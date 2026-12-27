# Gambar kecil tiap senjata untuk tombol: terang di atas bening, moncong ke kiri.
# blender -b --factory-startup --python siluet.py [-- id id ...]
import bpy, os, sys
from mathutils import Vector
DI = os.path.dirname(os.path.abspath(__file__))
ASET = os.path.join(DI, '..', 'game', 'aset')
SEMUA = 'm4a1 ak47 ss2v1 m16a4 ak74m mp5 ump45 aks74u m870 awm kar98k svd m110 glock20 m1911 deagle'.split()
ids = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else SEMUA
for id in ids:
    f = os.path.join(ASET, 'senjata', id + '.glb')
    if not os.path.exists(f):
        print('BELUM ADA', id)
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    bpy.ops.import_scene.gltf(filepath=f)
    m = bpy.data.materials.new('s')
    nt = m.node_tree or (setattr(m, 'use_nodes', True) or m.node_tree)
    nt.nodes.clear()
    g = nt.nodes.new('ShaderNodeNewGeometry')
    ao = nt.nodes.new('ShaderNodeAmbientOcclusion')
    ao.samples = 8
    ao.inputs['Distance'].default_value = .02
    sp = nt.nodes.new('ShaderNodeSeparateXYZ')
    nt.links.new(g.outputs['Normal'], sp.inputs[0])

    def mt(op, a, b):
        x = nt.nodes.new('ShaderNodeMath')
        x.operation = op
        for i, v in enumerate((a, b)):
            if isinstance(v, float):
                x.inputs[i].default_value = v
            else:
                nt.links.new(v, x.inputs[i])
        return x.outputs[0]
    # terang dari depan-atas, celah lebih gelap
    t = mt('ADD', mt('MULTIPLY', sp.outputs[0], -.34), mt('MULTIPLY', sp.outputs[2], .22))
    t = mt('ADD', t, .52)
    t = mt('MULTIPLY', t, mt('POWER', ao.outputs['AO'], 1.6))
    t = mt('MAXIMUM', t, .10)
    em = nt.nodes.new('ShaderNodeEmission')
    nt.links.new(t, em.inputs['Color'])
    ou = nt.nodes.new('ShaderNodeOutputMaterial')
    nt.links.new(em.outputs[0], ou.inputs[0])
    lo, hi = Vector((9, 9, 9)), Vector((-9, -9, -9))
    for o in list(sc.objects):
        if o.type != 'MESH':
            continue
        if o.name.startswith('Magasin') and id in ('kar98k', 'm870'):
            o.hide_render = True
            continue
        o.data.materials.clear()
        o.data.materials.append(m)
        for c in o.bound_box:
            v = o.matrix_world @ Vector(c)
            lo = Vector(map(min, lo, v))
            hi = Vector(map(max, hi, v))
    pj, tg = (hi.y - lo.y) * 1.03, (hi.z - lo.z) * 1.05
    cam = bpy.data.cameras.new('c')
    cam.type = 'ORTHO'
    cam.ortho_scale = pj
    co = bpy.data.objects.new('c', cam)
    co.location = (-3, (lo.y + hi.y) / 2, (lo.z + hi.z) / 2)
    co.rotation_euler = (1.5707963, 0, -1.5707963)
    sc.collection.objects.link(co)
    sc.camera = co
    W = 320 if pj > .4 else 230
    sc.render.resolution_x = W
    sc.render.resolution_y = max(8, round(W * tg / pj))
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = 24
    sc.cycles.use_denoising = False
    sc.render.film_transparent = True
    sc.view_settings.view_transform = 'Standard'
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    sc.render.filepath = os.path.join(ASET, 'gambar', id + '.png')
    bpy.ops.render.render(write_still=True)
    print('SILUET', id, sc.render.resolution_x, sc.render.resolution_y)
