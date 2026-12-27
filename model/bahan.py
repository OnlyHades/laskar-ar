# Bahan prosedural untuk dipanggang: warna, ORM (bayangan celah, kekasaran, logam), dan normal.
import bpy

# nama: warna, kasar, logam, warna aus, kasar aus, logam aus, kuat aus, jenis
B = {
    'anod':     ((.040, .041, .044), .50, .15, (.42, .42, .43), .38, .95, .60, 'halus'),
    'baja':     ((.030, .031, .034), .42, .45, (.36, .35, .34), .34, 1.0, .75, 'halus'),
    'polimer':  ((.021, .021, .022), .62, .00, (.050, .050, .052), .45, .0, .45, 'bintik'),
    'polimer2': ((.030, .031, .032), .66, .00, (.060, .060, .062), .48, .0, .45, 'bintik'),
    'karet':    ((.014, .014, .015), .86, .00, (.030, .030, .030), .75, .0, .30, 'bintik'),
    'hijau':    ((.082, .088, .054), .60, .00, (.150, .155, .110), .50, .0, .55, 'bintik'),
    'pasir':    ((.245, .190, .125), .60, .00, (.330, .270, .190), .50, .0, .55, 'bintik'),
    'krom':     ((.300, .300, .310), .33, 1.0, (.520, .520, .520), .25, 1.0, .50, 'gores'),
    'alu':      ((.340, .340, .350), .45, 1.0, (.520, .520, .520), .30, 1.0, .40, 'gores'),
    'alu_mag':  ((.066, .068, .072), .50, .30, (.380, .380, .390), .38, .95, .85, 'gores'),
    'kayu':     ((.170, .058, .020), .38, .00, (.300, .140, .060), .55, .0, .55, 'kayu'),
    'kayu_tua': ((.105, .048, .022), .46, .00, (.220, .120, .060), .60, .0, .55, 'kayu'),
    'kuningan': ((.560, .360, .110), .26, 1.0, (.700, .480, .180), .20, 1.0, .30, 'gores'),
    'tembaga':  ((.500, .215, .095), .30, 1.0, (.650, .320, .170), .22, 1.0, .30, 'gores'),
    'merah':    ((.300, .012, .008), .45, .00, (.400, .060, .040), .45, .0, .40, 'halus'),
    'bakelit':  ((.175, .034, .009), .34, .00, (.260, .070, .022), .42, .05, .70, 'bintik'),
    'putih':    ((.700, .700, .680), .50, .00, (.700, .700, .680), .50, .0, .10, 'halus'),
    'gelap':    ((.003, .003, .003), .95, .00, (.003, .003, .003), .95, .0, .00, 'halus'),
    'kain':     ((.090, .085, .060), .92, .00, (.140, .130, .100), .92, .0, .30, 'bintik'),
}

UKIR = None   # gambar ukiran samping: (image, y0, z0, lebar, tinggi)


def buat(nama, tepi, mode):
    """mode: 'pbr' (pratinjau), 'warna', 'orm', 'normal'."""
    m = bpy.data.materials.new('%s_%d_%s' % (nama, tepi, mode))
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    N, L = nt.nodes, nt.links
    w, kasar, logam, wa, ka, la, kuat, jenis = B[nama]

    def n(t, **kw):
        x = N.new(t)
        for a, b in kw.items():
            setattr(x, a, b)
        return x

    def mth(op, a, b=None, c=None, jepit=False):
        x = n('ShaderNodeMath', operation=op, use_clamp=jepit)
        for i, v in enumerate((a, b, c)):
            if v is None:
                continue
            if isinstance(v, (int, float)):
                x.inputs[i].default_value = v
            else:
                L.new(v, x.inputs[i])
        return x.outputs[0]

    def derau(skala, detail=4, kasar_=0.6, vec=None, dist=0.0):
        x = n('ShaderNodeTexNoise')
        x.inputs['Scale'].default_value = skala
        x.inputs['Detail'].default_value = detail
        x.inputs['Roughness'].default_value = kasar_
        x.inputs['Distortion'].default_value = dist
        L.new(vec if vec is not None else pos, x.inputs['Vector'])
        return x.outputs[0]

    def ramp(v, a, b):
        x = n('ShaderNodeMapRange', interpolation_type='SMOOTHSTEP')
        L.new(v, x.inputs['Value'])
        x.inputs['From Min'].default_value = a
        x.inputs['From Max'].default_value = b
        return x.outputs[0]

    def campur(f, a, b, jenis_='MIX'):
        x = n('ShaderNodeMix', data_type='RGBA', blend_type=jenis_)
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

    at = n('ShaderNodeAttribute', attribute_name='asal')     # posisi asli dalam mm
    pos = at.outputs['Vector']
    geo = n('ShaderNodeNewGeometry')

    # keausan tepi
    bv = n('ShaderNodeBevel', samples=6 if mode == 'pbr' else 8)
    bv.inputs['Radius'].default_value = 0.0016
    dot = n('ShaderNodeVectorMath', operation='DOT_PRODUCT')
    L.new(bv.outputs[0], dot.inputs[0])
    L.new(geo.outputs['Normal'], dot.inputs[1])
    beda = mth('MULTIPLY', mth('SUBTRACT', 1.0, dot.outputs['Value']), 5.0, jepit=True)
    ao = n('ShaderNodeAmbientOcclusion', samples=8 if mode == 'pbr' else 10)
    ao.inputs['Distance'].default_value = 0.012
    celah = ao.outputs['AO']
    if tepi:
        beda = mth('MAXIMUM', beda, 0.62)
    pecah = derau(0.16, 6, 0.72)
    besar = derau(0.022, 3, 0.5)
    ambang = mth('ADD', mth('MULTIPLY', beda, 0.55), mth('MULTIPLY', pecah, 0.62))
    ambang = mth('ADD', ambang, mth('MULTIPLY', mth('SUBTRACT', besar, 0.5), 0.7))
    aus = mth('MULTIPLY', ramp(ambang, 0.66, 0.80), kuat, jepit=True)
    aus = mth('MULTIPLY', aus, ramp(celah, 0.35, 0.8))

    # goresan halus
    peta = n('ShaderNodeMapping')
    peta.inputs['Scale'].default_value = (1.0, 0.05, 1.0)
    peta.inputs['Rotation'].default_value = (0.35, 0.1, 0.0)
    L.new(pos, peta.inputs['Vector'])
    gores = ramp(derau(0.9, 3, 0.6, peta.outputs[0]), 0.66, 0.74)
    gores = mth('MULTIPLY', gores, ramp(derau(0.03, 2), 0.45, 0.62))
    gores = mth('MULTIPLY', gores, 0.55 if jenis == 'gores' else 0.28 if jenis == 'halus' else 0.12)

    halus = derau(0.055, 5, 0.62)
    bintik = derau(1.7, 2, 0.6)

    # warna dasar
    if jenis == 'kayu':
        serat = n('ShaderNodeMapping')
        serat.inputs['Scale'].default_value = (0.55, 0.030, 0.55)
        L.new(pos, serat.inputs['Vector'])
        s1 = derau(0.55, 6, 0.62, serat.outputs[0], 1.4)
        s2 = derau(2.6, 3, 0.7, serat.outputs[0], 0.3)
        dasar = campur(ramp(s1, 0.30, 0.72), tuple(c * 0.42 for c in w), tuple(min(1, c * 1.55) for c in w))
        dasar = campur(mth('MULTIPLY', ramp(s2, 0.52, 0.75), 0.45), dasar, tuple(c * 0.25 for c in w))
        tinggi = mth('MULTIPLY', s2, 0.35)
    else:
        dasar = campur(halus, tuple(c * 0.80 for c in w), tuple(c * 1.24 for c in w))
        tinggi = mth('MULTIPLY', bintik, 0.8 if jenis == 'bintik' else 0.16)
    dasar = campur(aus, dasar, wa)
    dasar = campur(gores, dasar, wa)
    # debu dan kotoran di celah
    kotor = mth('MULTIPLY', mth('SUBTRACT', 1.0, ramp(celah, 0.25, 0.85)), mth('MULTIPLY', ramp(halus, 0.35, 0.65), 0.55))
    if nama != 'gelap':
        dasar = campur(mth('MULTIPLY', kotor, 0.5), dasar, (.034, .029, .022))

    k = mth('ADD', kasar, mth('MULTIPLY', mth('SUBTRACT', halus, 0.5), 0.26))
    k = mth('ADD', k, mth('MULTIPLY', aus, ka - kasar))
    k = mth('ADD', k, mth('MULTIPLY', kotor, 0.3))
    k = mth('MINIMUM', mth('MAXIMUM', k, 0.16), 0.98)
    lg = mth('ADD', logam, mth('MULTIPLY', mth('MAXIMUM', aus, gores), la - logam), jepit=True)
    lg = mth('MULTIPLY', lg, mth('SUBTRACT', 1.0, kotor))

    # ukiran huruf dan garis, diproyeksikan dari samping
    if UKIR is not None:
        im, y0, z0, lb, tg = UKIR
        sp = n('ShaderNodeSeparateXYZ')
        L.new(pos, sp.inputs[0])
        gn = n('ShaderNodeSeparateXYZ')
        L.new(geo.outputs['True Normal'], gn.inputs[0])
        # separuh atas gambar = sisi kanan (+x), separuh bawah = sisi kiri (-x)
        kanan = mth('GREATER_THAN', gn.outputs[0], 0.75)
        kiri = mth('LESS_THAN', gn.outputs[0], -0.75)
        u = mth('DIVIDE', mth('SUBTRACT', sp.outputs[1], y0), lb)
        v = mth('MULTIPLY', mth('DIVIDE', mth('SUBTRACT', sp.outputs[2], z0), tg), 0.5)
        v = mth('ADD', v, mth('MULTIPLY', kanan, 0.5))
        cb = n('ShaderNodeCombineXYZ')
        L.new(u, cb.inputs[0])
        L.new(v, cb.inputs[1])
        tx = n('ShaderNodeTexImage', image=im, extension='CLIP')
        L.new(cb.outputs[0], tx.inputs['Vector'])
        sr = n('ShaderNodeSeparateColor')
        L.new(tx.outputs['Color'], sr.inputs[0])
        dlm = mth('MULTIPLY', mth('GREATER_THAN', sp.outputs[2], z0), mth('LESS_THAN', sp.outputs[2], z0 + tg))
        sah = mth('MULTIPLY', mth('MAXIMUM', kanan, kiri), dlm)
        huruf = mth('MULTIPLY', sr.outputs[0], sah)     # merah: huruf (dicat terang)
        garis = mth('MULTIPLY', sr.outputs[1], sah)     # hijau: garis cekung
        dasar = campur(mth('MULTIPLY', huruf, 0.55), dasar, (.42, .42, .40))
        dasar = campur(mth('MULTIPLY', garis, 0.75), dasar, (.006, .006, .006))
        tinggi = mth('SUBTRACT', tinggi, mth('MULTIPLY', mth('ADD', huruf, mth('MULTIPLY', garis, 2.2)), 1.6))

    out = n('ShaderNodeOutputMaterial')
    if mode in ('warna', 'orm'):
        em = n('ShaderNodeEmission')
        if mode == 'warna':
            L.new(dasar, em.inputs['Color'])
        else:
            cc = n('ShaderNodeCombineColor')
            ao2 = n('ShaderNodeAmbientOcclusion', samples=16)
            ao2.inputs['Distance'].default_value = 0.030
            L.new(ao2.outputs['AO'], cc.inputs[0])
            L.new(k, cc.inputs[1])
            L.new(lg, cc.inputs[2])
            L.new(cc.outputs[0], em.inputs['Color'])
        L.new(em.outputs[0], out.inputs[0])
        return m
    p = n('ShaderNodeBsdfPrincipled')
    bv2 = n('ShaderNodeBevel', samples=6 if mode == 'pbr' else 12)
    bv2.inputs['Radius'].default_value = 0.0005
    bp = n('ShaderNodeBump')
    bp.inputs['Strength'].default_value = 0.55
    bp.inputs['Distance'].default_value = 0.00012
    # saat memanggang, keausan tepi tidak dihitung tiga kali untuk benjolan: jauh lebih cepat
    L.new(mth('ADD', tinggi, mth('MULTIPLY', gores if mode == 'normal' else mth('MAXIMUM', aus, gores), -0.35)), bp.inputs['Height'])
    L.new(bv2.outputs[0], bp.inputs['Normal'])
    L.new(bp.outputs[0], p.inputs['Normal'])
    if mode == 'pbr':
        L.new(dasar, p.inputs['Base Color'])
        L.new(k, p.inputs['Roughness'])
        L.new(lg, p.inputs['Metallic'])
    L.new(p.outputs[0], out.inputs[0])
    return m


def kaca():
    m = bpy.data.materials.new('kaca')
    m.use_nodes = True
    p = m.node_tree.nodes['Principled BSDF']
    p.inputs['Base Color'].default_value = (.10, .04, .06, 1)
    p.inputs['Roughness'].default_value = .03
    p.inputs['Alpha'].default_value = .35
    return m
