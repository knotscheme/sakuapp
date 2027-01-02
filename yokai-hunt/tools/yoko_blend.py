"""陽子の立体を Blender のファイルにして手で直せるようにし、直した分を取り込む。
書き出し WORK=… python tools/yoko_blend.py dasu 出力.blend ／ 取り込み … modosu 直した.blend → tools/yoko_te.npz（部品ごとの動かした量）
足す … kakeru（yoko_tsukuru.sh の B の中で毎回。作り直しても手の直しが消えない）"""
import os, sys, numpy as np
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); WORK = os.environ['WORK']; TE = os.environ.get('TE', ROOT+'/tools/yoko_te.npz'); SC = .002; A = np.array
def kumi(n, x, k):
    """部品名 → (まとまりの名前, 動かしてよいか)。x=左右の平均、k=揺れの種類"""
    s = '左' if x > 0 else '右'
    if n in ('hair', 'hair_in'): return '髪_地の髪', 1
    if n == 'bangs': return '髪_前髪', 1
    if n == 'fuda_us': return '髪_後ろの表', 1
    if n.startswith('fuda_ne'): return '髪_こめかみ_'+s, 1
    if n.startswith('fuda_ta'): return '髪_耳の前の束_'+s, 1
    if n.startswith('fuda'): i = int(n[4:]); return ('髪_胸の束_'+s if k == 1 else '髪_後ろの毛束' if i < 67 else '髪_首の横_'+s), 1
    if n.startswith(('himo', 'wa_', 'sage', 'musubi', 'fusa', 'suzu', 'kan')): return '組紐と鈴', 1
    if n.startswith(('head', 'neck', 'mune', 'eye', 'mouth', 'matsuge')): return '顔と首', 0
    return ('手' if n.startswith('hand') else '服'), 0
def yomu(f):
    d = dict(np.load(f)); nm = d['names'].astype(str); G = {}
    for i, n in enumerate(nm): v = np.flatnonzero(d['part'] == i); g, ok = kumi(n, d['V'][v, 0].mean(), int(d['hang'][v[0], 0])); G.setdefault((g, ok), []).append(i)
    return d, nm, G
def awase(d, ps):
    """同じ部品の同じ場所の点を一つにする（縫い目で裂けないように）。→ 元の点の番号, まとめた後の番号, 代表の点"""
    v = np.flatnonzero(np.isin(d['part'], ps)); _, f, iv = np.unique(np.c_[d['part'][v], d['V'][v].round(3)], axis=0, return_index=True, return_inverse=True); return v, iv.ravel(), v[f]
def chijime(R, a, b, c, x0, u=1.0685, K=4):
    """設計図の絵の頭を、立体と同じだけ（yoko_atama.py の 0.93）首の付け根から小さくする。線をそのまま重ねて比べられる"""
    import cv2; zz = np.linspace(600, 960, 2000); t = np.clip((zz-715)/60, 0, 1); f = 1-.07*t*t*(3-2*t); zo = 752+(zz-752)*f; yy, xx = np.mgrid[0:266*K, 0:(b-a)*K]; z1 = 905-((yy+.5)/K+250-257)*u; z = np.interp(z1, zo, zz); g = np.interp(z, zz, f); X = ((xx+.5)/K+a-c)*u; X = x0+(X-x0)/g; mx = X/u+c-.5; return cv2.remap(R[:, a:b], (mx-a).astype(np.float32), ((905-z)/u+257-.5).astype(np.float32), cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)
def dasu(out):
    import bpy, cv2; bpy.ops.wm.read_factory_settings(use_empty=False); [bpy.data.objects.remove(o) for o in list(bpy.data.objects)]; [bpy.data.collections.remove(c) for c in list(bpy.data.collections)]; d, nm, G = yomu(WORK+'/yoko_final.npz'); sc = bpy.context.scene; col = {}
    for ok, n in ((1, 'なおす所（髪とひも）'), (0, 'さわらない所（顔・服）'), (2, '設計図（真正面・真横・真後ろで見える）')): col[ok] = bpy.data.collections.new(n); sc.collection.children.link(col[ok])
    mats = {}
    for t in ('hair', 'extra', 'face', 'body'):
        m = bpy.data.materials.new('絵_'+t); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); out_ = nt.nodes.new('ShaderNodeOutputMaterial'); b = nt.nodes.new('ShaderNodeEmission'); tr = nt.nodes.new('ShaderNodeBsdfTransparent'); mix = nt.nodes.new('ShaderNodeMixShader'); mix.inputs[0].default_value = 1; nt.links.new(tr.outputs[0], mix.inputs[1]); nt.links.new(b.outputs[0], mix.inputs[2]); nt.links.new(mix.outputs[0], out_.inputs[0]); i = nt.nodes.new('ShaderNodeTexImage'); i.image = bpy.data.images.load(f'{ROOT}/art/tex/yoko_{t}_color.'+('png' if t == 'hair' else 'jpg')); i.image.pack(); nt.links.new(i.outputs['Color'], b.inputs['Color'])
        if t == 'hair': nt.links.new(i.outputs['Alpha'], mix.inputs[0])
        nt.nodes.active = i; mats[t] = m
    for (g, ok), ps in G.items():
        v, iv, rep = awase(d, ps); lut = np.full(len(d['V']), -1); lut[v] = iv; fk = np.isin(d['fpart'], ps); F = d['F'][fk]; f = lut[F]; good = (f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2]); F, f = F[good], f[good]; tx = d['tex'].astype(str)[d['fpart'][fk][good]]
        me = bpy.data.meshes.new(g); me.from_pydata((d['V'][rep]*SC).tolist(), [], f.tolist()); assert len(me.polygons) == len(f); uv = me.uv_layers.new(name='uv'); q = d['uv'][F.ravel()].copy(); q[:, 1] = 1-q[:, 1]; uv.data.foreach_set('uv', q.ravel().astype(np.float32)); a = me.attributes.new('moto', 'INT', 'POINT'); a.data.foreach_set('value', rep.astype(np.int32)); a = me.attributes.new('moto_ichi', 'FLOAT_VECTOR', 'POINT'); a.data.foreach_set('vector', d['V'][rep].ravel().astype(np.float32))
        ts = sorted(set(tx)); [me.materials.append(mats[t]) for t in ts]; me.polygons.foreach_set('material_index', A([ts.index(t) for t in tx], np.int32)); me.polygons.foreach_set('use_smooth', np.ones(len(f), bool)); me.update(); o = bpy.data.objects.new(g, me); col[ok].objects.link(o); o.hide_select = not ok
    R = cv2.imread(ROOT+'/art/raw/yoko_head8.jpg'); P = {'正面': (108.1, 15, 200, 0), '本人の左': (438.1, 376, 520, 90), '真後ろ': (761., 672, 856, 180), '本人の右': (1091., 1012, 1152, 270)}; u = 1.0685
    for n, (c, a, b, y) in P.items():
        fn = f'{WORK}/sekkei_{y}.png'; cv2.imwrite(fn, chijime(R, a, b, c, {0: 0, 90: 10, 180: 0, 270: -10}[y])); im = bpy.data.images.load(fn); im.pack(); im.name = '設計図_'+n; o = bpy.data.objects.new('設計図_'+n, None); col[2].objects.link(o); o.empty_display_type = 'IMAGE'; o.data = im; w, h = (b-a)*u*SC, 266*u*SC; o.empty_display_size = max(w, h); th = np.radians(y); mx = ((a+b)/2-c)*u*SC; o.location = (mx*np.cos(th), mx*np.sin(th), (905-(383-257)*u)*SC); o.rotation_euler = (np.pi/2, 0, th)
        o.empty_image_depth = 'BACK'; o.empty_image_side = 'FRONT'; o.show_empty_image_perspective = False; o.use_empty_image_alpha = True; o.color[3] = .6; o.hide_select = True
    # 開いた時から色つき・髪は透ける・真正面・設計図が後ろに出る（色なしの表示では髪がただの板に見えて直せない）
    from mathutils import Euler, Vector; sc.view_settings.view_transform = 'Standard'
    for a in [a for s in bpy.data.screens for a in s.areas if a.type == 'VIEW_3D']:
        v = a.spaces.active; v.shading.type = 'MATERIAL'; v.shading.color_type = 'TEXTURE'; v.overlay.show_floor = v.overlay.show_axis_x = v.overlay.show_axis_y = v.overlay.show_cursor = v.overlay.show_relationship_lines = False; q = v.region_3d; q.view_perspective = 'ORTHO'; q.view_rotation = Euler((np.pi/2, 0, 0)).to_quaternion(); q.view_location = Vector((0, 0, 1.6)); q.view_distance = .9
    sc.world = bpy.data.worlds.new('w'); bpy.context.preferences.filepaths.save_version = 0; bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(out), compress=True); print({g: len(x) for (g, _), x in G.items()}, os.path.getsize(out)//1024, 'KB')
def modosu(fn):
    """元の点の番号で引き当て、書き出した時の位置（moto_ichi）との差を部品ごとにしまう（前の手の直しへ足す）"""
    import bpy; bpy.ops.wm.open_mainfile(filepath=os.path.abspath(fn)); d, nm, G = yomu(WORK+'/yoko_final.npz'); D = np.zeros_like(d['V'])
    for (g, ok), ps in G.items():
        o = bpy.data.objects.get(g)
        if not o or o.type != 'MESH': print('無い', g); continue
        n = len(o.data.vertices); q = np.zeros(n*3); o.data.vertices.foreach_get('co', q); M = A(o.matrix_world); q = (q.reshape(-1, 3)@M[:3, :3].T+M[:3, 3])/SC; id_ = np.zeros(n, np.int32); o.data.attributes['moto'].data.foreach_get('value', id_); p0 = np.zeros(n*3); o.data.attributes['moto_ichi'].data.foreach_get('vector', p0); q = q-p0.reshape(-1, 3); v, iv, rep = awase(d, ps); at = dict(zip(rep.tolist(), range(len(rep)))); e = np.zeros((len(rep), 3)); seen = np.zeros(len(rep), bool)
        for i, p in zip(id_, q):
            j = at.get(int(i))
            if j is not None and not seen[j]: e[j] = p; seen[j] = True
        r = np.abs(e).max(1); e[r < .01] = 0; D[v] = e[iv]
        if (r > .01).any() or not seen.all() or n != len(rep): print(g, '動いた点', int((r > .01).sum()), '最大', round(float(r.max()), 1), '消えた点', int((~seen).sum()), '足された点', max(n-len(rep), 0))
    old = dict(np.load(TE)) if os.path.exists(TE) else {}; T = {}
    for i, n in enumerate(nm):
        e = D[d['part'] == i]; e = e+old[n] if n in old and len(old[n]) == len(e) else e
        if np.abs(e).max() > .01: T[n] = e.astype(np.float32)
    np.savez_compressed(TE, **T); print('しまった部品', len(T))
def kakeru():
    if not os.path.exists(TE): return
    T = np.load(TE); f = WORK+'/yoko_final.npz'; d = dict(np.load(f)); nm = d['names'].astype(str)
    for i, n in enumerate(nm):
        if n in T.files:
            k = d['part'] == i
            if k.sum() != len(T[n]): print('点の数が変わったので、手の直しを使えない', n); continue
            d['V'][k] += T[n]
    np.savez(f, **d); print('手の直し', len(T.files), '部品')
if __name__ == '__main__': c = sys.argv[1]; kakeru() if c == 'kakeru' else dasu(sys.argv[2]) if c == 'dasu' else modosu(sys.argv[2])
