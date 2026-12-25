"""使い方: python3 build.py 出力フォルダ キャラ [preview]   （bpy が いる。PYTHONPATH で わたす）
部品ごとに まとめる → 影と しつかんを 1まいの 絵に やきこむ → GLB と 位置の JSON を 書き出す"""
import sys, os, json, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import chars, gear, boss, evo, evo2, sboss, chrono, oni, moon, duck, onigiri, girls
evo.EVO.update(evo2.EVO2)
chars.ALL.update(boss.BOSS); chars.ALL.update(evo.EVO); chars.ALL.update(sboss.SBOSS); chars.ALL.update(chrono.CHRONO); chars.ALL.update(oni.ONI); chars.ALL.update(moon.MOON); chars.ALL.update(duck.DUCK); chars.ALL.update(onigiri.ONIGIRI); chars.ALL.update(girls.GIRLS); import girls2; girls.GIRLS.update(girls2.GIRLS2); import girls3, sboss2; chars.ALL.update(sboss2.SBOSS2); sboss.SBOSS.update(sboss2.SBOSS2); girls.GIRLS.update(girls3.GIRLS3); import girls4; girls.GIRLS.update(girls4.G4); chars.ALL.update(girls.GIRLS); import base2; chars.ALL.update(base2.BASE2); import base3; chars.ALL.update(base3.BASE3)
out, name = sys.argv[1], sys.argv[2]; TEX = int(os.environ.get('TEX', 1024)); T0 = time.time()
fn, neoncol = chars.ALL[name]; K = Kit(7); fn(K)
import face3, face4, face5, face6, face7
if name in face3.FACES:   # 3代目の 顔に とりかえる
    for o_ in K.objs.pop(HEAD, []) + K.neon.pop(HEAD, []): bpy.data.objects.remove(o_)
    face3.make(name, K)
print(name, 'model', round(time.time() - T0, 1))
sc = bpy.context.scene


# ---------------------------------------------------------------- しつかん
def facemat(kind):
    '''正面から 顔の 絵を うつす（よこ・うしろは はだの 色）。girlface.py の 絵'''
    import girlface, wingart
    k = kind[5:]; f = f'{out}/face_{k}.png'
    if kind.startswith('wing:'): wingart.draw(f, k[0], k[2:])
    else: girlface.draw(f, girlface.FACES[k])
    m = bpy.data.materials.new(kind); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links; N.clear()
    # 頂点の 色に 絵の いち（x, y）と 正面の つよさ を 入れて ある
    a = N.new('ShaderNodeAttribute'); a.attribute_name = 'Col'; sp = N.new('ShaderNodeSeparateColor'); L.new(a.outputs[0], sp.inputs[0]); cb = N.new('ShaderNodeCombineXYZ'); L.new(sp.outputs[0], cb.inputs[0]); L.new(sp.outputs[1], cb.inputs[1])
    t = N.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f); t.extension = 'EXTEND'; t.interpolation = 'Cubic'; L.new(cb.outputs[0], t.inputs[0]); mx = N.new('ShaderNodeMix'); mx.data_type = 'RGBA'; L.new(sp.outputs[2], mx.inputs[0]); mx.inputs[6].default_value = (*rgb(girlface.FACES.get(k, {}).get('side') or {'mirror': 'cfdbec', 'mirror2': '2c2c3a'}.get(k, 'fad0b8')), 1); L.new(t.outputs[0], mx.inputs[7])
    em = N.new('ShaderNodeEmission'); L.new(mx.outputs[2], em.inputs[0]); o = N.new('ShaderNodeOutputMaterial'); L.new(em.outputs[0], o.inputs[0]); return m


def inkmat(kind):
    '''コミックの インク：すきまの 黒い 線・うえからの ひかり（段の ある 明るさ）・かげの ふちの 細い 斜線'''
    # dark かげの こさ, hi ひかりの 色と つよさ, lo ひかりの はじまり, ink 黒い 線の つよさ, tex ざらつき, hat 斜線
    P = dict(ink=dict(hi=(.26, .28, .36), a=.55, lo=.8), inky=dict(hi=(1, .9, .45), a=.5, lo=.76), inkfur=dict(hi=(.2, .24, .31), a=.4, lo=.74, fur=1), inkrock=dict(hi=(.86, .72, .52), a=.2, lo=.78, rock=1), inkgoo=dict(hi=(.62, 1, .42), a=.6, lo=.9, goo=1), inkm=dict(hi=(.74, .79, .9), a=.5, lo=.88, metal=1), inkice=dict(hi=(1, 1, 1), a=.5, lo=.62, ice=1), inkstar=dict(hi=(.4, .6, 1), a=.28, lo=.82, star=1), inkw=dict(hi=(1, 1, 1), a=.5, lo=.6), inkb=dict(hi=(0, 0, 0), a=0, lo=.9), inkcl=dict(hi=(.7, .7, .8), a=.18, lo=.7), inkgem=dict(hi=(1, .93, .55), a=.5, lo=.78, ice=1), inksfur=dict(hi=(1, 1, 1), a=.55, lo=.6, fur=1, light=1), inkgfur=dict(hi=(1, .93, .6), a=.5, lo=.62, fur=1, light=1), inksfur2=dict(hi=(1, 1, 1), a=.45, lo=.7, paint=1, light=1), inkfur2=dict(hi=(.5, .54, .64), a=.22, lo=.78, paint=1), inkp=dict(hi=(.45, .49, .58), a=.3, lo=.84, paint=1), inkgold=dict(hi=(1, .95, .66), a=.6, lo=.84, metal=1), inklava=dict(hi=(.6, .56, .56), a=.2, lo=.78, rock=1), inkhorn=dict(hi=(.72, .4, .33), a=.45, lo=.84, paint=1), inkjade=dict(hi=(.6, 1, .75), a=.28, lo=.86, ice=1), inkwfur=dict(hi=(1, 1, 1), a=.35, lo=.7, paint=1), inkgoo2=dict(hi=(.62, 1, .42), a=.15, lo=.9, paint=1))[kind.split(':')[-1]]; cyl = kind[:4] == 'cyl:'
    if cyl: P = dict(hi=P['hi'], a=.16, lo=.8, paint=1)   # 絵を まきつける 顔
    m = bpy.data.materials.new(kind); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links; N.clear()
    def n(t, **k):
        x = N.new(t)
        for a, v in k.items(): setattr(x, a, v)
        return x
    def M(op, a, b=0.0, c=False):
        x = n('ShaderNodeMath', operation=op, use_clamp=c)
        for i, v in enumerate((a, b)):
            if isinstance(v, (int, float)): x.inputs[i].default_value = v
            else: L.new(v, x.inputs[i])
        return x.outputs[0]
    def mul(c, f):
        x = n('ShaderNodeVectorMath', operation='SCALE'); L.new(c, x.inputs[0]); L.new(f, x.inputs[3]) if not isinstance(f, (int, float)) else setattr(x.inputs[3], 'default_value', f); return x.outputs[0]
    def mix(c, col, f):
        x = n('ShaderNodeMix', data_type='RGBA'); L.new(f, x.inputs[0]); L.new(c, x.inputs[6]); x.inputs[7].default_value = (*col, 1); return x.outputs[2]
    step = lambda v, lo, w: M('DIVIDE', M('SUBTRACT', v, lo), w, True)
    tc = n('ShaderNodeTexCoord').outputs['Object']; geo = n('ShaderNodeNewGeometry')
    def noise(sc_, det=3, st=(1, 1, 1), ro=.6):
        mp = n('ShaderNodeMapping'); mp.inputs[3].default_value = st; L.new(tc, mp.inputs[0]); x = n('ShaderNodeTexNoise'); x.inputs['Scale'].default_value = sc_; x.inputs['Detail'].default_value = det; x.inputs['Roughness'].default_value = ro; L.new(mp.outputs[0], x.inputs['Vector']); return x.outputs[0]
    def dot(v, nn): x = n('ShaderNodeVectorMath', operation='DOT_PRODUCT'); L.new(nn, x.inputs[0]); x.inputs[1].default_value = V(v).normalized(); return x.outputs['Value']
    col = n('ShaderNodeAttribute', attribute_name='Col').outputs[0]; nn = geo.outputs['Normal']
    if cyl: t = n('ShaderNodeTexImage', interpolation='Cubic', extension='EXTEND'); t.image = bpy.data.images.load(f'{out}/cyl_{kind.split(":")[1]}.png'); L.new(col, t.inputs[0]); col = t.outputs[0]
    if P.get('ice'): nn = geo.outputs['True Normal']
    lit = M('MAXIMUM', dot((0, .62, -.78), nn), M('SUBTRACT', dot((0, .6, .8), nn), .06))      # まえ・うしろ どちらも 左右 おなじ
    # 斜線：ひかりと かげの さかいに ペンの 線
    wv = n('ShaderNodeTexWave', bands_direction='DIAGONAL'); wv.inputs['Scale'].default_value = 13 if not P.get('fur') else 8; wv.inputs['Distortion'].default_value = 1.6; wv.inputs['Detail'].default_value = 1; L.new(tc, wv.inputs[0]); hatch = M('MULTIPLY', M('SUBTRACT', wv.outputs['Fac'], .5), 0 if P.get('goo') or P.get('ice') or P.get('paint') else 0 if P.get('metal') else .13)
    v = M('ADD', lit, hatch)
    if P.get('fur'):
        fr = noise(7, 3, (2.4, .3, 2.4), .7); v = M('ADD', v, M('MULTIPLY', M('SUBTRACT', fr, .5), .9)); col = mul(col, M('ADD', M('MULTIPLY', step(fr, .4, .22), .75 if not P.get('light') else .3), .42 if not P.get('light') else .76))
    if P.get('rock'):
        col = mul(col, M('ADD', M('MULTIPLY', noise(3, 6, ro=.7), .7), .42)); sp = noise(26, 2); col = mul(col, M('SUBTRACT', 1, M('MULTIPLY', step(sp, .64, .05), .4)))
        vo = n('ShaderNodeTexVoronoi', feature='DISTANCE_TO_EDGE'); vo.inputs['Scale'].default_value = 1.5; wob = n('ShaderNodeVectorMath', operation='ADD'); L.new(tc, wob.inputs[0]); q = n('ShaderNodeTexNoise'); q.inputs['Scale'].default_value = 4; L.new(tc, q.inputs['Vector']); w2 = n('ShaderNodeVectorMath', operation='SCALE'); L.new(q.outputs[1], w2.inputs[0]); w2.inputs[3].default_value = .22; L.new(w2.outputs[0], wob.inputs[1]); L.new(wob.outputs[0], vo.inputs['Vector']); col = mul(col, M('SUBTRACT', 1, M('MULTIPLY', M('MULTIPLY', M('SUBTRACT', 1, step(vo.outputs['Distance'], .004, .014)), step(noise(1.3, 1), .46, .06)), .75)))
    if P.get('metal'): col = mul(col, M('ADD', M('MULTIPLY', noise(3, 5, ro=.75), .4), .8)); col = mul(col, M('SUBTRACT', 1, M('MULTIPLY', step(noise(14, 2, (.12, 2.2, 1)), .69, .02), .35)))
    if P.get('star'):
        nb = noise(1.25, 4); col = mul(col, M('ADD', M('MULTIPLY', step(nb, .36, .3), .75), .2)); col = mix(col, rgb('7a35c4'), M('MULTIPLY', step(nb, .52, .16), .7)); col = mix(col, rgb('d66ad2'), M('MULTIPLY', step(nb, .61, .12), .6)); col = mix(col, rgb('2f86d8'), M('MULTIPLY', step(noise(1.7, 3, (1, 1, 1.3)), .55, .16), .5))
        for sc_, k_, c_ in ((5.5, 9, (.85, .97, 1)), (11, 8.5, (1, .85, 1))): vo = n('ShaderNodeTexVoronoi'); vo.inputs['Scale'].default_value = sc_; L.new(tc, vo.inputs['Vector']); col = mix(col, c_, M('SUBTRACT', 1, M('MULTIPLY', vo.outputs['Distance'], k_), True))
    if P.get('ice'):
        fac = M('ADD', M('MULTIPLY', dot((.2, .7, -.68), nn), .3), .8); col = mul(col, fac); col = mul(col, M('ADD', M('MULTIPLY', noise(2.2, 2), .5), .76)); vo = n('ShaderNodeTexVoronoi', feature='DISTANCE_TO_EDGE'); vo.inputs['Scale'].default_value = 2.6; L.new(tc, vo.inputs['Vector']); col = mix(col, (1, 1, 1), M('MULTIPLY', M('SUBTRACT', 1, step(vo.outputs['Distance'], .004, .022)), .5))
    # 段の ある かげ → ひかり
    sh = step(v, -.02, .16); col = mul(col, M('ADD', M('MULTIPLY', sh, .2 if P.get('ice') else .72 if P.get('metal') else .7 if P.get('rock') or P.get('star') else .5 if P.get('light') else .56), .8 if P.get('ice') else .28 if P.get('metal') else .3 if P.get('rock') or P.get('star') else .5 if P.get('light') else .44)); col = mix(col, P['hi'], M('MULTIPLY', step(v, P['lo'], .07), P['a']))
    if P.get('goo'): col = mix(col, rgb('4fdc4c'), M('MULTIPLY', step(dot((.05, .28, -1), nn), .8, .19), .8)); col = mix(col, rgb('0d3016'), M('MULTIPLY', step(dot((0, -1, .1), nn), .0, .45), .92))
    if P.get('goo'):   # みずみずしい つや・ふちの 明るい はんしゃ
        rim = M('SUBTRACT', 1, M('ABSOLUTE', dot((0, .25, -1), nn))); col = mix(col, rgb('0c3216'), M('MULTIPLY', step(rim, .38, .45), .86)); col = mix(col, rgb('a9e8a0'), M('MULTIPLY', step(M('MULTIPLY', rim, dot((0, .75, .2), nn)), .5, .2), .6)); col = mix(col, (1, 1, 1), M('MULTIPLY', step(M('MAXIMUM', dot((.34, .72, -.6), nn), dot((.2, .8, .55), nn)), .955, .02), .75))
        pass   # （あわの もようは なし）
    ao = n('ShaderNodeAmbientOcclusion', samples=6, only_local=True); ao.inputs['Distance'].default_value = .5; col = mul(col, M('ADD', M('MULTIPLY', M('POWER', ao.outputs['AO'], 2.6 if P.get('goo') else 1.2), .8), .2))
    a2 = n('ShaderNodeAmbientOcclusion', samples=8, only_local=True); a2.inputs['Distance'].default_value = .11; ln = step(a2.outputs['AO'], .34 if not P.get('rock') else .42, .16); col = mul(col, M('ADD', M('MULTIPLY', ln, .93), .07))   # 黒い 線
    bv = n('ShaderNodeBevel', samples=6); bv.inputs[0].default_value = .025; e = M('MULTIPLY', M('SUBTRACT', .985, dot_(n, L, bv.outputs[0], geo.outputs['Normal']), True), 3 if P.get('metal') or P.get('ice') or P.get('rock') else 1, True); col = mix(col, P['hi'], M('MULTIPLY', M('MULTIPLY', e, a2.outputs['AO']), .7))
    em = n('ShaderNodeEmission'); L.new(col, em.inputs[0]); o = n('ShaderNodeOutputMaterial'); L.new(em.outputs[0], o.inputs[0]); return m


def dot_(n, L, a, b): x = n('ShaderNodeVectorMath', operation='DOT_PRODUCT'); L.new(a, x.inputs[0]); L.new(b, x.inputs[1]); return x.outputs['Value']


def material(kind):
    if kind[:3] == 'ink' or kind[:4] == 'cyl:': return inkmat(kind)
    if kind[:5] in ('face:', 'wing:'): return facemat(kind)
    pic = None
    if kind[:4] == 'pic:': _, pic, kind = kind.split(':')   # 絵を はる（頂点の 色 = UV）。しつかんは うしろの なまえ
    m = bpy.data.materials.new(f'pic:{pic}:{kind}' if pic else kind); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links; N.clear()
    def n(t, **k):
        x = N.new(t)
        for a, v in k.items():
            if a.startswith('i_'): x.inputs[int(a[2:]) if a[2:].isdigit() else a[2:]].default_value = v
            else: setattr(x, a, v)
        return x
    def math_(op, a, b=0.0, clamp=False):
        x = n('ShaderNodeMath', operation=op, use_clamp=clamp)
        for i, v in enumerate((a, b)):
            if isinstance(v, (int, float)): x.inputs[i].default_value = v
            else: L.new(v, x.inputs[i])
        return x.outputs[0]
    def mul(c, f):   # 色 × 数
        x = n('ShaderNodeVectorMath', operation='SCALE'); L.new(c, x.inputs[0])
        if isinstance(f, (int, float)): x.inputs[3].default_value = f
        else: L.new(f, x.inputs[3])
        return x.outputs[0]
    def addc(c, col, f):
        x = n('ShaderNodeMix', data_type='RGBA', blend_type='MIX'); L.new(f, x.inputs[0]) if not isinstance(f, (int, float)) else setattr(x.inputs[0], 'default_value', f)
        L.new(c, x.inputs[6]); x.inputs[7].default_value = (*col, 1); return x.outputs[2]
    col = n('ShaderNodeAttribute', attribute_name='Col').outputs[0]
    if pic:
        t = n('ShaderNodeTexImage', interpolation='Cubic', extension='REPEAT'); t.image = bpy.data.images.load(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'tex', pic + '.png')); L.new(col, t.inputs[0]); col = t.outputs[0]
    geo = n('ShaderNodeNewGeometry'); tc = n('ShaderNodeTexCoord').outputs['Object']
    def noise(sc_, det=4, stretch=(1, 1, 1), rough=.6):
        mp = n('ShaderNodeMapping'); mp.inputs[3].default_value = stretch; L.new(tc, mp.inputs[0]); x = n('ShaderNodeTexNoise'); x.inputs['Scale'].default_value = sc_; x.inputs['Detail'].default_value = det; x.inputs['Roughness'].default_value = rough; L.new(mp.outputs[0], x.inputs['Vector']); return x.outputs[0]
    tex = lambda v, lo, hi: math_('ADD', math_('MULTIPLY', v, hi - lo), lo)
    if kind == 'dia':   # ピエロの ひしがた：頂点の 色に (u, v) が 入って いる
        q = n('ShaderNodeSeparateXYZ'); L.new(col, q.inputs[0]); fl = lambda v: math_('FLOOR', v); a_, b_ = math_('ADD', q.outputs[0], q.outputs[1]), math_('SUBTRACT', q.outputs[0], q.outputs[1]); par = math_('FLOORED_MODULO', math_('ADD', fl(a_), fl(b_)), 2.0); x = n('ShaderNodeMix', data_type='RGBA'); L.new(par, x.inputs[0]); x.inputs[6].default_value = (*rgb('c4d0de'), 1); x.inputs[7].default_value = (*rgb('202027'), 1); col = mul(x.outputs[2], tex(noise(4, 5, rough=.7), .7, 1.2))
    sep = n('ShaderNodeSeparateXYZ'); L.new(geo.outputs['Normal'], sep.inputs[0]); up, side = sep.outputs[1], sep.outputs[2]
    if kind != 'flame':
        light = math_('ADD', math_('MULTIPLY', up, .2), math_('ADD', math_('MULTIPLY', side, -.08), .92)); col = mul(col, light)
    if kind == 'fur': col = mul(col, tex(noise(9, 3, (1.6, .35, 1.6), .7), .35, 1.75))
    elif kind == 'wood': col = mul(col, tex(noise(7, 5, (1.8, .28, 1.8), .7), .25, 1.85))
    elif kind in ('bark', 'vine'):   # コミックの 木：こまかい 木目 ＋ たての こい ひび（インク）
        bk_ = kind == 'bark'; col = mul(col, tex(noise(8, 5, (1.9, .22, 1.9), .72), .5, 1.5)); col = mul(col, tex(noise(2.2, 3), .8, 1.2)); mp = n('ShaderNodeMapping'); mp.inputs[3].default_value = (1.15, .13, 1.15) if bk_ else (1, .1, 1); wob = n('ShaderNodeVectorMath', operation='ADD'); L.new(tc, wob.inputs[0]); nn_ = n('ShaderNodeTexNoise'); nn_.inputs['Scale'].default_value = 3.2; L.new(tc, nn_.inputs['Vector']); ws = n('ShaderNodeVectorMath', operation='SCALE'); L.new(nn_.outputs[1], ws.inputs[0]); ws.inputs[3].default_value = .16; L.new(ws.outputs[0], wob.inputs[1]); L.new(wob.outputs[0], mp.inputs[0])
        for sc2, wd, st in (((4.2, .075, .95), (8.5, .07, .7)) if bk_ else ((9, .06, .6),)):
            vo = n('ShaderNodeTexVoronoi', feature='DISTANCE_TO_EDGE'); vo.inputs['Scale'].default_value = sc2; L.new(mp.outputs[0], vo.inputs['Vector']); col = mul(col, math_('SUBTRACT', 1, math_('MULTIPLY', math_('SUBTRACT', 1, math_('DIVIDE', vo.outputs['Distance'], wd), True), st)))
    elif kind == 'rock': col = mul(col, tex(noise(5, 8, rough=.72), .45, 1.6))
    elif kind == 'metal': col = mul(col, tex(noise(3.5, 6, (1, 1, 1), .75), .8, 1.22))
    elif kind in ('suit', 'cloth', 'skin', 'leaf'): col = mul(col, tex(noise(6, 4), .8, 1.22))
    elif kind == 'hair': col = mul(col, tex(noise(16, 2, (1.5, .12, 1.5), .5), .84, 1.18))
    elif kind in ('crystal', 'gem'):
        d = n('ShaderNodeVectorMath', operation='DOT_PRODUCT'); L.new(geo.outputs['True Normal'], d.inputs[0]); d.inputs[1].default_value = (.35, .62, -.7); a = math_('ADD', math_('MULTIPLY', d.outputs['Value'], .38), .72); col = mul(col, a); w = noise(2.5, 2); col = mul(col, tex(w, .72, 1.3))
    elif kind == 'star':
        nb = noise(1.7, 5, rough=.62); col = mul(col, tex(nb, .35, 1.7)); v = n('ShaderNodeTexVoronoi'); v.inputs['Scale'].default_value = 7; L.new(tc, v.inputs['Vector']); s = math_('SUBTRACT', 1, math_('MULTIPLY', v.outputs['Distance'], 13), True); col = addc(col, (.75, .9, 1), s)
        v = n('ShaderNodeTexVoronoi'); v.inputs['Scale'].default_value = 15; L.new(tc, v.inputs['Vector']); col = addc(col, (.8, .6, 1), math_('SUBTRACT', .8, math_('MULTIPLY', v.outputs['Distance'], 12), True)); col = addc(col, (.5, .12, .75), math_('MULTIPLY', math_('SUBTRACT', nb, .52, True), 2.4, True))
    if kind in ('chrome', 'chromef'):   # 鏡の 体：地平線の うつりこみ
        rf = n('ShaderNodeVectorMath', operation='DOT_PRODUCT'); L.new(geo.outputs['Normal'], rf.inputs[0]); rf.inputs[1].default_value = (.12, .9, -.42); rp = n('ShaderNodeValToRGB'); cr = rp.color_ramp; L.new(math_('ADD', math_('MULTIPLY', rf.outputs['Value'], .5), math_('ADD', .5, math_('MULTIPLY', math_('SUBTRACT', noise(1.6, 1), .5), .07 if kind == 'chrome' else 0))), rp.inputs[0])
        E_ = [(0, '4a5464'), (.24, '8f9bac'), (.38, 'dde6ee'), (.46, '39424f'), (.53, '6f7c8d'), (.6, 'f6faff'), (.78, 'b4c0ce'), (.86, 'ffffff')]
        if kind == 'chromef': E_ = [(0, '66727f'), (.22, '98a4b2'), (.42, 'c9d3de'), (.55, 'b4bfcc'), (.7, 'dde5ed'), (.8, 'ffffff'), (.87, 'c3ceda'), (.96, 'ffffff')]
        for i, (q, h) in enumerate(E_):
            e_ = cr.elements[i] if i < 2 else cr.elements.new(q); e_.position = q; e_.color = (*rgb(h), 1)
        x = n('ShaderNodeVectorMath', operation='MULTIPLY'); L.new(col, x.inputs[0]); L.new(rp.outputs[0], x.inputs[1]); col = x.outputs[0]
        ir = n('ShaderNodeValToRGB'); L.new(noise(1.4, 1), ir.inputs[0]); ir.color_ramp.elements[0].color = (*rgb('b8c8ff'), 1); ir.color_ramp.elements[1].color = (*rgb('ffd8ec'), 1); ir.color_ramp.elements[0].position = .4; ir.color_ramp.elements[1].position = .62; e_ = ir.color_ramp.elements.new(.5); e_.color = (*rgb('d4fff0'), 1); x = n('ShaderNodeMix', data_type='RGBA', blend_type='MULTIPLY'); x.inputs[0].default_value = .28; L.new(col, x.inputs[6]); L.new(ir.outputs[0], x.inputs[7]); col = x.outputs[2]
    if kind in ('gloss', 'gold', 'hair'):
        rf = n('ShaderNodeVectorMath', operation='DOT_PRODUCT'); L.new(geo.outputs['Normal'], rf.inputs[0]); rf.inputs[1].default_value = (.28, .62, -.73); g_ = rf.outputs['Value']
        hard = math_('MULTIPLY', math_('SUBTRACT', g_, {'gloss': .9, 'gold': .86, 'hair': .93}[kind], True), {'gloss': 12, 'gold': 8, 'hair': 3}[kind], True); r2 = n('ShaderNodeVectorMath', operation='DOT_PRODUCT'); L.new(geo.outputs['Normal'], r2.inputs[0]); r2.inputs[1].default_value = (-.75, -.35, .55); rim_ = math_('MULTIPLY', math_('SUBTRACT', r2.outputs['Value'], .72, True), 2.6, True)
        dark = math_('ADD', math_('MULTIPLY', math_('ADD', g_, .5, True), .5), .58); col = mul(col, dark); col = addc(col, {'gloss': (.62, .66, .78), 'gold': (1, .86, .5), 'hair': (.5, .42, .34)}[kind], math_('MULTIPLY', hard, {'gloss': .8, 'gold': .85, 'hair': .22}[kind])); col = addc(col, (.25, .3, .45), math_('MULTIPLY', rim_, .5 if kind == 'gloss' else .2))
    if kind != 'flame':
        # すきまの かげ（インクっぽく こく）＋ ふちの ひかり
        ao = n('ShaderNodeAmbientOcclusion', samples=8, only_local=False); ao.inputs['Distance'].default_value = .34; a = math_('POWER', ao.outputs['AO'], {'goo': .9, 'crystal': .9, 'hair': .28, 'clean': .55, 'gloss': 1.0, 'gold': .9, 'chrome': .8}.get(kind, 1.5)); col = mul(col, math_('ADD', math_('MULTIPLY', a, .5 if kind == 'hair' else .86), .5 if kind == 'hair' else .14))
        bv = n('ShaderNodeBevel', samples=6); bv.inputs[0].default_value = .035; d = n('ShaderNodeVectorMath', operation='DOT_PRODUCT'); L.new(bv.outputs[0], d.inputs[0]); L.new(geo.outputs['Normal'], d.inputs[1]); e = math_('MULTIPLY', math_('SUBTRACT', .985, d.outputs['Value'], True), {'metal': 3.2, 'rock': 2.6, 'crystal': 3.4, 'gem': 3, 'gloss': 2.2, 'chrome': 2.6, 'gold': 2.6, 'hair': 0, 'clean': 0}.get(kind, 1.2), True); e = math_('MULTIPLY', e, ao.outputs['AO']); col = addc(col, {'crystal': (1, 1, 1), 'gem': (1, .95, .7), 'rock': (.62, .52, .4)}.get(kind, (.75, .8, .9)), math_('MULTIPLY', e, .5))
    if kind == 'gloss':   # まるみに そう 白い おび（エナメルの つや）
        r3 = n('ShaderNodeVectorMath', operation='DOT_PRODUCT'); L.new(geo.outputs['Normal'], r3.inputs[0]); r3.inputs[1].default_value = (.72, .2, -.66); bd = math_('MULTIPLY', math_('SUBTRACT', 1, math_('MULTIPLY', math_('ABSOLUTE', math_('SUBTRACT', r3.outputs['Value'], .8)), 14), True), .34); col = addc(col, (.5, .56, .72), bd)
    em = n('ShaderNodeEmission'); L.new(col, em.inputs[0]); o = n('ShaderNodeOutputMaterial'); L.new(em.outputs[0], o.inputs[0]); return m


MATS = {}
def group(D):
    R = {}
    for p, L in D.items():
        for o in L:
            k = o['kind']; MATS.setdefault(k, None); MATS[k] = MATS[k] or material(k); o.data.materials.clear(); o.data.materials.append(MATS[k])
        R[p] = K.join(L); R[p].name = '_' + p
    return R


if 'HANDONLY' in os.environ:   # 手だけ すばやく 見る：HEAD の かわりに HAND を 頭の 高さへ
    M_ = Matrix.Translation((0, 1.68, 0)) @ Matrix.Scale(.72, 4) @ Matrix.Rotation(math.radians(90), 4, 'Y') @ Matrix.Translation((-1.5, 1.75, 0))
    for D_ in (K.objs, K.neon):
        D_[HEAD] = D_.pop(base3.HAND, [])
        for o in D_[HEAD]: o.data.transform(M_)
if 'CHESTONLY' in os.environ:   # 胸だけ すばやく 見る
    M_ = Matrix.Translation((0, 1.6, 0)) @ Matrix.Scale(.52, 4)
    for D_ in (K.objs, K.neon):
        D_[HEAD] = D_.pop(base3.CHEST, [])
        for o in D_[HEAD]: o.data.transform(M_)
if 'HEADONLY' in os.environ:   # 顔だけ すばやく 見る（やきこむ 絵と おなじ 色）
    glow_ = bpy.data.materials.new('g'); glow_.use_nodes = True; b_ = glow_.node_tree.nodes['Principled BSDF']; b_.inputs['Base Color'].default_value = (0, 0, 0, 1); b_.inputs['Emission Color'].default_value = (*rgb(neoncol), 1); b_.inputs['Emission Strength'].default_value = 1
    for D_, neon_ in ((K.objs, 0), (K.neon, 1)):
        for p, L_ in D_.items():
            for o in L_:
                if p != HEAD: o.hide_render = True; continue
                k = o['kind']; o.data.materials.clear(); o.data.materials.append(glow_ if neon_ else MATS.setdefault(k, material(k)) if k not in MATS else MATS[k])
    Q_ = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    for o in K.objs[HEAD] + K.neon.get(HEAD, []): o.matrix_world = Q_ @ o.matrix_world
    cam = bpy.data.cameras.new('c'); cam.lens = 70; co = bpy.data.objects.new('c', cam); bpy.context.collection.objects.link(co); sc.camera = co; sc.render.resolution_x = sc.render.resolution_y = 500; sc.render.film_transparent = True; sc.view_settings.view_transform = 'Standard'; sc.render.engine = 'CYCLES'; sc.cycles.samples = 16; sc.cycles.use_denoising = False; sc.render.threads_mode = 'FIXED'; sc.render.threads = 1
    for i, (a, e) in enumerate(((0, 0), (42, 6), (90, 2))):
        a, e = math.radians(a), math.radians(e); d_ = V((math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e))); t_ = V((0, .1, 1.68)); co.location = t_ + d_ * 3.5; co.rotation_euler = (-d_).to_track_quat('-Z', 'Y').to_euler(); sc.render.filepath = f'{out}/{name}_h_{i}.png'; bpy.ops.render.render(write_still=True)
    print('HEAD ok'); os._exit(0)


LIGHT = dict(plant=29000, g_plant=20000, melody=30000, melody2=34000, papillon=30000, papillon2=30000, mirror=28000, mirror2=28000, noiseking=28000, jester=25000, g_melody=17000, g_melody2=22000, g_papillon=17000, g_papillon2=17000, melodyfx=14000, papillonfx=9000, mirrorfx=11000, bee=32000, glass=32000, diva=36000, g_bee=20000, g_glass=20000, g_diva=22000, beefx=9000, glassfx=11000, divafx=11000)
if name in LIGHT:   # スマホでも 重く ならない よう、面を へらす（顔・羽は そのまま）
    A_ = [(o, len(o.data.polygons)) for L in K.objs.values() for o in L]; tr_ = lambda o: sum(len(q.vertices) - 2 for q in o.data.polygons); mir = lambda p: 2 if p.startswith('Right') and name[-2:] != 'fx' else 1
    tot = sum(tr_(o) * mir(p) for D_ in (K.objs, K.neon) for p, L in D_.items() for o in L); cut = [(o, p) for D_ in (K.objs, K.neon) for p, L in D_.items() for o in L if tr_(o) > 60 and o.get('kind', '')[:5] not in ('face:', 'wing:', 'dia') and o.get('kind', '')[:4] != 'pic:']; big_ = sum(tr_(o) * mir(p) for o, p in cut); r_ = max(.25, 1 - (tot - LIGHT[name]) / big_)
    if r_ < 1:
        for o, p in cut: q = o.modifiers.new('d', 'DECIMATE'); q.ratio = min(1, r_ * (1.25 if p == HEAD else 1)); K.apply(o)
    print(name, 'light', tot, round(r_, 2))
HI = None
if name in base3.B3:   # こまかい もと → かるい 形。もとは やきこみに だけ つかう
    for p, L in K.objs.items():
        for o in L: o.data.validate()
    low = {p: [o.copy() for o in L] for p, L in K.objs.items()}; tr_ = lambda o: sum(len(q.vertices) - 2 for q in o.data.polygons); mir = lambda p: 2 if p.startswith('Right') else 1
    want = base3.B3[name][2] - sum(tr_(o) * mir(p) for p, L in K.neon.items() for o in L); big, small = [], 0
    for p, L in low.items():
        for o in L:
            o.data = o.data.copy(); bpy.context.collection.objects.link(o); t = tr_(o)
            if t > 48 and not o.get('keep'): big.append((o, p, t))
            else: small += t * mir(p)
    W_ = {HEAD: 1.9 if name in face3.FACES else 1.5, HAND: 1.15, FOOT: .8, HIP: .7}; tot = sum(o['area'] if 0 else t ** .62 * W_.get(p, 1) * mir(p) for o, p, t in big)   # 大きい 部品ほど 多く、でも 小さい 部品も のこす
    for o, p, t in big:
        g = max(24, (want - small) * t ** .62 * W_.get(p, 1) / tot)
        if g < t: q = o.modifiers.new('d', 'DECIMATE'); q.ratio = g / t; q.use_symmetry = p in (HEAD, CHEST, HIP) and bool(o.get('done')); q.symmetry_axis = 'X'; K.apply(o)
        for f in o.data.polygons: f.use_smooth = True
        o.data.set_sharp_from_angle(angle=math.radians(180 if o.get('done') and o['kind'] not in ('inkrock', 'inklava') else 42))
    HI = group(K.objs)
    for o in HI.values(): o.name = 'HI' + o.name
    body = {p: K.join(L) for p, L in low.items()}; neon = K.neon; print(name, 'hi', sum(tr_(o) for o in HI.values()), 'low', sum(tr_(o) * mir(p) for p, o in body.items()))
    for p, o in body.items(): o.name = '_' + p; o.visible_shadow = o.visible_diffuse = o.visible_glossy = False
else: body, neon = group(K.objs), K.neon
neon = {p: K.join(L) for p, L in neon.items()}
order = list(body); tri = lambda o: sum(len(q.vertices) - 2 for q in o.data.polygons)
# ---------------------------------------------------------------- UV と やきこみ（部品どうしの かげが うつらない よう 間を あける）
def bigface(k=2.4):
    '''顔の 面の UV だけ k ばい（頂点の 色の 青 = 正面）'''
    if name in face3.FACES:   # 3代目：頭の 絵を こまかく
        bm = bmesh.from_edit_mesh(body[HEAD].data); uv = bm.loops.layers.uv.active
        for f in bm.faces:
            for l in f.loops: l[uv].uv *= 1.7
        bmesh.update_edit_mesh(body[HEAD].data)
    for p, o in body.items():   # はった もよう（pic:）も こまかく
        KS = {i: (k if m.name.startswith('face:') else 1.25 if m.name.endswith(':flame') else 2.0) for i, m in enumerate(o.data.materials) if m and m.name[:4] in ('face', 'pic:')}
        if not KS: continue
        bm = bmesh.from_edit_mesh(o.data); uv = bm.loops.layers.uv.active
        for f in bm.faces:
            if f.material_index in KS:
                for l in f.loops: l[uv].uv *= KS[f.material_index]
        bmesh.update_edit_mesh(o.data)


def tame():
    '''ほそ長すぎる UV の 島（つぶれた 面で のびた もの）を なおす'''
    I = []; tot = 0; keep = []
    for o in body.values():
        bm = bmesh.from_edit_mesh(o.data); uv = bm.loops.layers.uv.active; seen = set(); bm.faces.ensure_lookup_table(); keep.append(bm)
        for f0 in bm.faces:
            if f0.index in seen: continue
            st, L_ = [f0], []; seen.add(f0.index)
            while st:
                f = st.pop(); L_ += f.loops
                for l in f.loops:
                    for m in l.edge.link_loops:
                        if m.face.index not in seen and min((l[uv].uv - m[uv].uv).length + (l.link_loop_next[uv].uv - m.link_loop_next[uv].uv).length, (l[uv].uv - m.link_loop_next[uv].uv).length + (l.link_loop_next[uv].uv - m[uv].uv).length) < 1e-5: seen.add(m.face.index); st.append(m.face)
            X, Y = [l[uv].uv.x for l in L_], [l[uv].uv.y for l in L_]; w, h = max(X) - min(X), max(Y) - min(Y); I.append((o, L_, uv, w, h)); tot += w * h
    bad = lambda w, h: max(w, h) > .06 and max(w, h) > 30 * min(w, h)
    good = sorted(sum((l[uv].uv - l.link_loop_next[uv].uv).length for l in L_) / max(1e-9, sum((l.vert.co - l.link_loop_next.vert.co).length for l in L_)) for o, L_, uv, w, h in I if len(L_) > 20 and not bad(w, h)); den = good[len(good) // 2]
    for o, L_, uv, w, h in I:
        if bad(w, h):   # まよこから うつして つぶれた：面の むきで うつしなおす
            N_ = sum((l.face.normal for l in L_), V((0, 0, 0))); N_ = N_.normalized() if N_.length > 1e-6 else L_[0].face.normal; a_ = N_.orthogonal().normalized(); b_ = N_.cross(a_); print('UV', o.name, round(w, 3), round(h, 3), len(L_))
            for l in L_: l[uv].uv = (l.vert.co.dot(a_) * den, l.vert.co.dot(b_) * den)
    for o in body.values(): bmesh.update_edit_mesh(o.data)


bpy.ops.object.select_all(action='DESELECT')
for i, p in enumerate(order): body[p].location.x = i * 12; body[p].select_set(True)
bpy.context.view_layer.objects.active = body[order[0]]
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
if name in girls4.G4: bpy.ops.mesh.dissolve_degenerate(threshold=.0015); bpy.ops.mesh.select_all(action='SELECT')   # つぶれた 面が あると UV が かたよる
bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=.0, scale_to_bounds=False); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bigface(); name in girls4.G4 and tame(); bpy.ops.uv.pack_islands(margin=.012 if name == 'duckwave' else .0035, rotate=True); bpy.ops.object.mode_set(mode='OBJECT')
img = bpy.data.images.new('T_' + name, TEX, TEX); 
for m in MATS.values() if HI is None else []: t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = img; m.node_tree.nodes.active = t
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = int(os.environ.get('SPP', 12)); sc.cycles.use_denoising = False; sc.render.bake.margin = 5; sc.view_settings.view_transform = 'Standard'; sc.render.threads_mode = 'FIXED'; sc.render.threads = int(os.environ.get('THR', 2))
if HI is None: bpy.ops.object.bake(type='EMIT', margin=5)
else:
    bm_ = bpy.data.materials.new('B'); bm_.use_nodes = True; t = bm_.node_tree.nodes.new('ShaderNodeTexImage'); t.image = img; bm_.node_tree.nodes.active = t
    for i, p in enumerate(order):
        lo, hi = body[p], HI[p]; lo.data.materials.clear(); lo.data.materials.append(bm_); hi.location.x = i * 12
        for q in lo.data.polygons: q.material_index = 0
    for i, p in enumerate(order):
        bpy.ops.object.select_all(action='DESELECT'); HI[p].select_set(True); body[p].select_set(True); bpy.context.view_layer.objects.active = body[p]
        bpy.ops.object.bake(type='EMIT', margin=5, use_selected_to_active=True, cage_extrusion=.045, max_ray_distance=.16, use_clear=i == 0)
    for o in HI.values(): bpy.data.objects.remove(o)
print(name, 'baked', round(time.time() - T0, 1))
if name.startswith('g_') or name in boss.BOSS or name in evo.EVO or name in sboss.SBOSS or name in chrono.CHRONO or name in oni.ONI or name in moon.MOON or name in duck.DUCK or name in onigiri.ONIGIRI or name in girls.GIRLS or name in base2.BASE2 or name in base3.B3:   # ゲームの ライトは 明るいので、その ぶん こく しておく（darken.py と おなじ）
    import numpy as np
    a = np.empty(TEX * TEX * 4, 'f4'); img.pixels.foreach_get(a); c = a.reshape(-1, 4)[:, :3]; g = c.mean(1, keepdims=True); c[:] = np.clip(g + (c - g) * 1.12, 0, 1) ** 1.12 * (base3.DARK.get(name, .97 if name.endswith('beast2') else .84) if name in base3.B3 else {'plant': .84, 'g_plant': .84, 'g_rock': .6, 'g_shadow': .78, 'g_beast': .76, 'g_galaxy': .74, 'g_beast2': .84, 'beast2': .84, 'flame2': 1.05, 'shadow2': .84, 'evofx': .85, 'g_flame2': 1.0, 'g_shadow2': .84, 'gigarock': .85, 'gigaice': 1.0, 'nullmech': .9, 'bastion': .95, 'tempest': .9, 'rotwood': 1.0, 'scrapking': .9, 'meltdown': .9, 'rapidzero': .85, 'mistral': .85, 'astral': 1.0, 'eclipse': 1.0, 'nullomega': .85, 'kyubi': 1.05, 'magnet2': .9, 'g_magnet2': .9, 'plant2': 1.15, 'g_plant2': 1.15, 'rock2': .95, 'g_rock2': .95, 'ice2': 1.05, 'g_ice2': 1.05, 'volt2': .95, 'g_volt2': .95, 'slime2': 1.0, 'g_slime2': 1.0, 'wind2': 1.0, 'g_wind2': 1.0, 'galaxy2': 1.05, 'g_galaxy2': 1.05, 'chrono': .92, 'g_chrono': .92, 'chrono2': .95, 'g_chrono2': .95, 'clockfx': .95, 'oni': .95, 'g_oni': .95, 'oni2': .95, 'g_oni2': .95, 'onifx': .95, 'moon': 1.0, 'g_moon': 1.0, 'moonfx': 1.05, 'moong': 1.0, 'g_moong': 1.0, 'moongfx': 1.05, 'g_duck': .74, 'duck': .77, 'noiseking': .88, 'mantis': .8, 'jester': .95, 'duckfx': 1.05, 'duckwave': 1.05, 'g_onigiri': .77, 'onigiri': .88, 'onigirifx': .88}.get(name, .95 if name in girls.GIRLS else .7)); img.pixels.foreach_set(a); img.update()
img.filepath_raw = f'{out}/{name}.png'; img.file_format = 'PNG'; img.save()
for o in body.values(): o.location.x = 0
# ---------------------------------------------------------------- 書き出し
skin = bpy.data.materials.new('Skin'); skin.use_nodes = True; bs = skin.node_tree.nodes['Principled BSDF']; ti = skin.node_tree.nodes.new('ShaderNodeTexImage'); ti.image = img; skin.node_tree.links.new(ti.outputs[0], bs.inputs['Base Color']); bs.inputs['Roughness'].default_value = .7
glow = bpy.data.materials.new('Glow'); glow.use_nodes = True; glow.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (*rgb(neoncol), 1); glow.node_tree.nodes['Principled BSDF'].inputs['Emission Color'].default_value = (*rgb(neoncol), 1); glow.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value = 1.6
pieces, final = [], []
if name == 'kyubi':   # 目だけ 金
    gold = glow.copy()
    for k in ('Base Color', 'Emission Color'): gold.node_tree.nodes['Principled BSDF'].inputs[k].default_value = (*rgb('ffc21f'), 1)
MG = {}
for q_, h_ in (('Righ', 'ff4a4a'), ('Left', '3f9bff')):
    MG[q_] = glow.copy()
    for k in ('Base Color', 'Emission Color'): MG[q_].node_tree.nodes['Principled BSDF'].inputs[k].default_value = (*rgb(h_), 1)
def put(o, part, isneon, nm):
    me = o.data; me.materials.clear(); me.materials.append((gold if name == 'kyubi' and part == 'Head' else MG[part[:4]] if name in ('magnet', 'g_magnet') and part[:4] in MG else glow) if isneon else skin)
    for q in me.polygons: q.material_index = 0
    for a in [a.name for a in me.color_attributes]: me.color_attributes.remove(me.color_attributes[a])
    c = V(CENTER.get(part.replace('Left', 'Right'), (0, 0, 0)));  c.x *= -1 if part.startswith('Left') else 1
    v = [x.co for x in me.vertices]; lo, hi = V([min(q[i] for q in v) for i in range(3)]), V([max(q[i] for q in v) for i in range(3)]); mid = (lo + hi) / 2
    o.name = nm; me.name = nm; final.append(o); pieces.append(dict(part=part, name=nm, neon=isneon, tris=tri(o), off=[round(x, 4) for x in mid - c], size=[round(x, 4) for x in hi - lo]))
for isn, D in ((False, body), (True, neon)):
    for p, o in list(D.items()):
        put(o, p, isn, p + ('_X' if p.startswith('Left') else '') + ('_N' if isn else ''))   # Left… だけの 部品（左右 ちがう かたち）は _X
        if p.startswith('Right'):
            m = o.copy(); m.data = o.data.copy(); bpy.context.collection.objects.link(m); m.data.transform(Matrix.Diagonal((-1, 1, 1, 1))); m.data.flip_normals(); put(m, p.replace('Right', 'Left'), isn, p.replace('Right', 'Left') + ('_N' if isn else ''))
# Roblox（Y が 上）→ Blender（Z が 上）
Q = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
bpy.ops.object.select_all(action='DESELECT')
for o in final: o.data.transform(Q); o.select_set(True)
bpy.ops.wm.save_as_mainfile(filepath=f'{out}/{name}.blend')
json.dump(dict(neon=neoncol, pieces=pieces), open(f'{out}/{name}.json', 'w'), indent=0)
# Roblox に 取りこむと 180度 まわるので 先に まわして おく
for o in final: o.data.transform(Matrix.Rotation(math.pi, 4, 'Z'))
bpy.ops.export_scene.gltf(filepath=f'{out}/{name}.glb', use_selection=True, export_image_format='AUTO', export_apply=False, export_yup=True, export_animations=False)
print(name, 'tris', sum(p['tris'] for p in pieces), 'pieces', len(pieces), 'sec', round(time.time() - T0, 1), {p['name']: p['tris'] for p in pieces if p['tris'] > 1800})
