"""二章・三章の舞台。python tools/rbx_stage.py 2|3 [--look] → art/rbx/stage2.glb と rbx/src/shared/Stage2.luau。
見本は art/raw の temple_* / village_ch3 / kura_ch3 / well_ch3。単位 m、奥 = +y。地面の高さは y だけで決まる（H の折れ線）。"""
import json, sys, os
CH = int(sys.argv[1]); LOOK = '--look' in sys.argv; TEXONLY = '--tex' in sys.argv; sys.argv = sys.argv[:1]
from rbx_arena import *
import bmesh
from mathutils import Matrix
random.seed(200+CH); rng = np.random.default_rng(200+CH)
if not os.path.exists(f'{OUT}/iron_color.jpg'): raise SystemExit('先に rbx_village.py')
def nored(a, k=1.25):      # 赤い切れ端を、まわりの色へなじませる
    m = ((a[..., 2] > a[..., 1]*k+18) & (a[..., 2] > a[..., 0]*k+18)).astype(np.uint8); m = cv2.dilate(m, np.ones((9, 9)))
    return cv2.inpaint(np.clip(a, 0, 255).astype(np.uint8), m, 9, cv2.INPAINT_TELEA).astype(np.float32)
def sat(a, s): g = a.mean(2, keepdims=True); return g+(a-g)*s
if True:
    def need(n): return not os.path.exists(f'{OUT}/{n}_color.jpg') and not os.path.exists(f'{OUT}/{n}_color.png')
    T = lambda n: tile(cv2.imread(f'{RAW}/tex_{n}.jpg'))
    for n, src, k, rough, bump in (('cedar', lambda: sat(tile(nored(cv2.imread(f'{RAW}/tex_cedar.jpg').astype(np.float32), 1.9)), .8), .95, .97, 7), ('kawara', lambda: T('kawara'), .85, .8, 9), ('iwa', lambda: sat(T('iwa'), .8), .82, .95, 7), ('sugi', lambda: sat(T('sugi'), .62), .78, .95, 10), ('bronze', lambda: T('bronze'), .95, .7, 5),
                                   ('tatami', lambda: tile(nored(cv2.imread(f'{RAW}/tex_tatami.jpg').astype(np.float32))), .72, .95, 4), ('shoji', lambda: T('shoji'), .80, .95, 2), ('sutra', lambda: T('sutra'), .85, .95, 1.5), ('koke', lambda: T('stone'), .85, .95, 6),
                                   ('kaya', lambda: T('kaya'), .95, .97, 9), ('ita', lambda: T('ita'), .75, .92, 7), ('doro', lambda: T('doro'), .80, .96, 7), ('ido', lambda: T('ido'), .85, .92, 10), ('zabu', lambda: sat(T('cloth'), .35), .42, .97, 4)):
        if need(n): save(n, src()*k, rough, bump)
    if need('frond'):      # 杉の枝：房になった短い針葉が重なって垂れる（2×2）
        Q = S; im = np.zeros((Q*2, Q*2, 3), np.float32); al = np.zeros((Q*2, Q*2), np.float32); g = np.random.default_rng(5)
        for q in range(4):
            ox, oy = (q % 2)*Q, (q//2)*Q; a = np.zeros((Q, Q), np.float32); c = np.zeros((Q, Q, 3), np.float32)+np.array([34, 50, 42.]); tw = []
            for i in range(19):      # 軸から左右へ出る小枝。先は下へ垂れ、間はすいている
                u = .02+.86*(i+g.uniform(-.4, .4))/19; u = max(.01, u); s_ = g.choice((-1, 1)) if g.random() < .3 else (1 if i % 2 else -1); L_ = Q*.42*math.sin(math.pi*min(1, .22+u*.70))**.6*g.uniform(.40, 1.12); an = math.radians(g.uniform(34, 84)); x, y = Q/2+g.normal(0, 10), 14+u*(Q-190)
                pts = [(x, y)]; n_ = 13
                for k in range(n_): an2 = an*(1-.65*k/n_); x += s_*math.sin(an2)*L_/n_; y += math.cos(an2)*L_/n_*1.1; pts.append((x, y))
                tw.append(pts)
            tw.append([(Q/2+math.sin(k*.5)*5, 6+k*(Q-40)/24) for k in range(25)]); g.shuffle(tw)
            for lay in range(3):
                for pts in tw:
                    for k in range(len(pts)-1):
                        (x, y), (x2, y2) = pts[k], pts[k+1]; dx, dy = x2-x, y2-y; m_ = math.hypot(dx, dy)+1e-6; dx /= m_; dy /= m_
                        for _ in range(5):
                            t = g.random(); si = g.choice((-1, 1)); w = g.uniform(.25, .95); e = g.uniform(13, 30)*(1.15-.6*k/len(pts)); X, Y = x+(x2-x)*t, y+(y2-y)*t; p1 = (int(X), int(Y)); p2 = (int(X+(dx*w-si*dy*(1-w*.6))*e), int(Y+(dy*w+si*dx*(1-w*.6))*e)); v = (.50, .82, 1.22)[lay]*g.uniform(.8, 1.2); cv2.line(c, p1, p2, tuple(map(float, np.array([46, 68, 58])*v)), 4, cv2.LINE_AA); cv2.line(a, p1, p2, 1., 4, cv2.LINE_AA)
            a[:4] = a[-6:] = 0; a[:, :6] = a[:, -6:] = 0; im[oy:oy+Q, ox:ox+Q] = c; al[oy:oy+Q, ox:ox+Q] = a
        im = np.where(al[..., None] > .3, im, np.array([34, 58, 48.])); save('frond', cv2.resize(im, (S, S), interpolation=cv2.INTER_AREA), .92, 3, cv2.resize(al, (S, S), interpolation=cv2.INTER_AREA)*255)
    if need('shida'):      # しだ：左右に小さな葉が並ぶ一枚の葉（4枚）
        im = np.zeros((S*2, S*2, 3), np.float32)+np.array([36, 62, 50.]); al = np.zeros((S*2, S*2), np.float32); g = np.random.default_rng(8); W2 = S//2
        for q in range(4):
            cx = q*W2+W2//2; bend = g.uniform(-30, 30)
            for i in range(46):
                u = i/46; y = 60+u*(S*2-120); x = cx+bend*math.sin(u*3); L_ = (W2*.47-8)*math.sin(math.pi*min(1, .10+u*.72+.0))**.8*(1-.92*max(0, u-.35)/.65)
                for s_ in (-1, 1):
                    d = np.array([s_*.93, .36]); d /= np.linalg.norm(d); nr = np.array([-d[1], d[0]]); v = g.uniform(.72, 1.2); n_ = max(3, int(L_/13))
                    for k in range(n_):
                        t = k/n_; c0 = np.array([x, y])+d*L_*t; w = 26*(1-t)**.7+4
                        for z in (-1, 1): poly = np.array([c0, c0+d*7+nr*z*w, c0+d*15+nr*z*w*.45], np.int32); cv2.fillPoly(im, [poly], tuple(map(float, np.array([40, 84, 66])*v*(1.1 if z > 0 else .85))), cv2.LINE_AA); cv2.fillPoly(al, [poly], 1., cv2.LINE_AA)
                    e = np.array([x, y])+d*L_; cv2.line(im, (int(x), int(y)), tuple(int(k) for k in e), (40., 74., 74.), 4, cv2.LINE_AA); cv2.line(al, (int(x), int(y)), tuple(int(k) for k in e), 1., 4, cv2.LINE_AA)
            P2 = np.array([(cx+bend*math.sin(u*3), 60*u*0+u*(S*2-70)) for u in np.linspace(0, 1, 40)], np.int32); cv2.polylines(im, [P2], False, (38., 60., 78.), 8, cv2.LINE_AA); cv2.polylines(al, [P2], False, 1., 8, cv2.LINE_AA)
        save('shida', cv2.resize(im, (S, S), interpolation=cv2.INTER_AREA), .9, 3, cv2.resize(al, (S, S), interpolation=cv2.INTER_AREA)*255)
    if need('yanagi'):      # 柳の枝：まっすぐ垂れる細い葉
        im = np.zeros((S*2, S*2, 3), np.float32)+np.array([48, 84, 74.]); al = np.zeros((S*2, S*2), np.float32); g = np.random.default_rng(6)
        for q in range(4):
            ox = q*S//2
            for t in range(9):
                x = ox+S/4+g.normal(0, S*.075); L = S*2*g.uniform(.6, .97); px = x
                for y in range(6, int(L), 15):
                    x2 = px+g.normal(0, 1.5); cv2.line(al, (int(px), y), (int(x2), y+15), 1., 3, cv2.LINE_AA); cv2.line(im, (int(px), y), (int(x2), y+15), (50., 78., 84.), 3); px = np.clip(x2, ox+30, ox+S/2-30)
                    s = g.choice((-1, 1)); e = (px+s*g.uniform(9, 17), y+g.uniform(28, 50)); col = np.array([50, 98, 88])*g.uniform(.6, 1.25); cv2.line(im, (int(px), y), tuple(map(int, e)), tuple(map(float, col)), 6, cv2.LINE_AA); cv2.line(al, (int(px), y), tuple(map(int, e)), 1., 6, cv2.LINE_AA)
        save('yanagi', cv2.resize(im, (S, S), interpolation=cv2.INTER_AREA), .9, 2, cv2.resize(al, (S, S), interpolation=cv2.INTER_AREA)*255)
    if need('ashi'):      # 枯れた葦：細い葉と穂
        im = np.zeros((S*2, S*2, 3), np.float32)+np.array([58, 92, 108.]); al = np.zeros((S*2, S*2), np.float32); g = np.random.default_rng(9)
        for q in range(4):
            ox = q*S//2
            for t in range(30):
                x0 = ox+S/4+g.normal(0, S*.05); L_ = S*2*g.uniform(.35, .94); ln = g.normal(0, .10); cv = g.normal(0, .16); v = g.uniform(.45, 1.25); col = np.array([58, 104, 124])*v*(np.array([.9, 1.1, .9]) if g.random() < .4 else 1); pts = [(np.clip(x0+L_*(ln*u+cv*u*u*u), ox+16, ox+S/2-16), S*2-4-L_*u) for u in np.linspace(0, 1, 20)]
                for i in range(19): w = max(2, int(11*(1-i/19)**.6)); a_, b_ = [tuple(int(k) for k in p) for p in pts[i:i+2]]; cv2.line(im, a_, b_, tuple(map(float, col*(.6+.5*i/19))), w, cv2.LINE_AA); cv2.line(al, a_, b_, 1., w, cv2.LINE_AA)
                if t % 6 == 0:
                    for k in range(34): u = k/34; c = np.array(pts[-1])+np.array([g.normal(0, 7), u*150-40]); e = c+np.array([g.normal(0, 9), -26]); cv2.line(im, tuple(int(j) for j in c), tuple(int(j) for j in e), (90., 118., 136.), 4, cv2.LINE_AA); cv2.line(al, tuple(int(j) for j in c), tuple(int(j) for j in e), 1., 4, cv2.LINE_AA)
        save('ashi', cv2.resize(im, (S, S), interpolation=cv2.INTER_AREA), .95, 2, cv2.resize(al, (S, S), interpolation=cv2.INTER_AREA)*255)
    if CH == 7 and need('higata'):      # 濡れた干潟の泥。低い所に水が残って光る
        a = sat(T('doro'), .55); a = cv2.resize(cv2.GaussianBlur(a, (0, 0), 2.2), (S, S)); h = nz(46)*.62+nz(20)*.34+nz(8)*.16+nz(4, 26)*.10; wet = np.clip((-1.35-h)/.22, 0, 1)[..., None]; k = (1+.10*nz(3)+.13*nz(9)+.16*h)[..., None]
        c = (a*.36+np.array([42, 50, 56.])*.66)*k*(1-wet)+np.array([46, 50, 50.])*wet; save('higata', c, .5, 20); r = np.clip(.40+.13*h+.05*nz(5), .16, .72)*(1-wet[..., 0])+.10*wet[..., 0]; cv2.imwrite(f'{OUT}/higata_rough.png', cv2.resize((r*255).astype(np.uint8), (512, 512)))
        n_ = cv2.imread(f'{OUT}/higata_normal.png').astype(np.float32); n_ = n_*(1-wet)+np.array([255, 128, 128.])*wet; cv2.imwrite(f'{OUT}/higata_normal.png', n_.astype(np.uint8))
    if CH == 7 and need('mizu'): save('mizu', np.zeros((S, S, 3), np.float32)+np.array([58, 60, 56.])*(1+.03*nz(40))[..., None], .15, .6); cv2.imwrite(f'{OUT}/mizu_rough.png', np.full((512, 512), 20, np.uint8))      # 泥に残った水たまり
    if CH == 7 and need('fuji'):      # フジツボがびっしり付いた面。灰白い小さな山と、黒い穴
        im = np.zeros((S, S, 3), np.float32)+np.array([44, 50, 54.]); hh = np.zeros((S, S), np.float32); g = np.random.default_rng(71); Y_, X_ = np.mgrid[0:S, 0:S].astype(np.float32)
        for i in range(950):
            r = g.choice((13, 19, 27, 38), p=(.34, .34, .22, .10))*S/1024*g.uniform(.85, 1.2); x, y = g.uniform(0, S, 2); f = g.uniform(0, 6.28); v = g.uniform(.72, 1.1); R_ = int(r*1.5)+2; ix = np.arange(int(x)-R_, int(x)+R_) % S; iy = np.arange(int(y)-R_, int(y)+R_) % S; dx, dy = np.meshgrid(np.arange(int(x)-R_, int(x)+R_)-x, np.arange(int(y)-R_, int(y)+R_)-y); t = np.arctan2(dy, dx); d = np.hypot(dx, dy)/(r*(1+.10*np.sin(t*5+f)+.05*np.sin(t*9+f*2))); m = d < 1; hole = d < .34
            col = np.array([142, 152, 156.])*v*(1+.16*np.sin(t*12+f))[..., None]*np.clip(1.12-.45*d, .5, 1.1)[..., None]; col = np.where(hole[..., None], np.array([18, 20, 22.]), col); q = np.ix_(iy, ix); im[q] = np.where(m[..., None], col, im[q])
        save('fuji', cv2.GaussianBlur(im, (0, 0), .8), .85, 12)
    if CH == 7 and need('iso'): a = sat(T('iwa'), .5); save('iso', a*np.array([.44, .47, .50])*(1-.20*np.clip(nz(40), -1, 1.5))[..., None], .62, 12)      # 潮で濡れた黒い磯の岩
    if CH == 7 and need('oka'): a = sat(T('stone'), .8); save('oka', (a*.62+np.array([22, 36, 38.])*.62)*(1+.13*nz(3, 6)+.09*nz(30))[..., None], .96, 12)      # 岬の、草の枯れかけた土
if TEXONLY: raise SystemExit
for k in list(K): K[k].hide_render = True
m = bpy.data.materials.new('glow'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Emission Color'].default_value = (1, .42, .12, 1); b.inputs['Emission Strength'].default_value = 3; mats['glow'] = m
OLD = {o.name.split('__')[0]: o.name.split('__')[1] for o in objs}; K = {}; SETS = {}; L = []; SOLID = []; LIGHT = []; PT = {}
P_ = lambda c, s, b=.0, rot=(0, 0, 0), along=2, m='plank', sc=1.2: box(c, s, m, b, rot, sc, along)
def lathe(prof, n, m, sc=1., at=(0, 0), sm=True):
    o = sweep('l', [ring(at[0], at[1], z, r, n) for z, r in prof], M(m), smooth=sm); R_ = max(r for _, r in prof); uvs(o, lambda u, v, c, q: (u*max(1, round(2*math.pi*R_/sc)), c.z/sc)); return o
def tube(pts, r, m, n=8, sc=.6, cap=True):
    rs = []; pts = [Vector(p) for p in pts]
    for i, p in enumerate(pts):
        d = (pts[min(i+1, len(pts)-1)]-pts[max(i-1, 0)]).normalized(); a = d.cross(Vector((0, 0, 1)) if abs(d.z) < .9 else Vector((0, 1, 0))).normalized(); b = d.cross(a); q = r[i] if hasattr(r, '__len__') else r; rs.append([tuple(p+a*q*math.cos(2*math.pi*k/n)+b*q*math.sin(2*math.pi*k/n)) for k in range(n)])
    o = sweep('t', rs, M(m), cap=cap); ln = [0]
    for i in range(1, len(pts)): ln.append(ln[-1]+(pts[i]-pts[i-1]).length)
    uvs(o, lambda u, v, c, q: (u*max(1, round(6.28*(max(r) if hasattr(r, '__len__') else r)/sc)), v*ln[-1]/sc)); return o
def part(set_, m, ps, name=None):
    """同じ質感をまとめて一つの部品にする"""
    n = name or set_+m.capitalize(); K[n] = join(ps, f'{n}__{m}'); assert len(K[n].data.materials) == 1, (n, '質感が混ざると、Roblox で二つの部品に割れて、引き伸ばされる', [q.name for q in K[n].data.materials]); SETS.setdefault(set_, []).append(n); assert tris([K[n]]) < 19900, (n, tris([K[n]]))
def build(set_, g):
    for m, ps in g.items():
        if ps: part(set_, m, ps)
if CH == 7:      # 斜め45度の面で絵が伸びないように、いちばん強い向きから貼る。粗さの絵も下見に使う（水たまりを見るため）
    def cube(o, s=1.):
        if not o.data.uv_layers.active: o.data.uv_layers.new()
        uvs(o, lambda u, v, c, n: (c.x/s, c.y/s) if abs(n.z) >= max(abs(n.x), abs(n.y)) else (c.y/s, c.z/s) if abs(n.x) > abs(n.y) else (c.x/s, c.z/s))
    M0 = M
    def M(n):
        new = n not in mats; m = M0(n)
        if new and n != 'glow':
            nt = m.node_tree; t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f'{OUT}/{n}_rough.png'); t.image.colorspace_settings.name = 'Non-Color'; nt.links.new(t.outputs[0], nt.nodes['Principled BSDF'].inputs['Roughness'])
        return m
G_ = lambda *ks: {k: [] for k in ks}
def fix(o): bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o
def roof(W, D, z0, z1, RL, skin='kawara', th=.16, up=.35, pw=1.35, sc=2.6, nu=18, nt=7, under='plank', sagg=.0):
    """四方へ流れる屋根。軒の四隅が反る"""
    top, bot = [], []
    def pt(side, u, t):
        a, b = (W/2*(1-t)+RL/2*t, D/2*(1-t)) if side < 2 else (D/2*(1-t), W/2*(1-t)+RL/2*t); z = z0+(z1-z0)*t**pw+up*abs(u)**5*(1-t)**2-sagg*math.sin(t*3.1)*(1-u*u)
        x, y = (u*a, -b) if side < 2 else (b, u*a)
        return (x, y, z) if side in (0, 2) else (-x, -y, z)
    for s in range(4):
        n = nu if s < 2 else max(6, int(nu*D/W)); V = [pt(s, i/n*2-1, j/nt) for j in range(nt+1) for i in range(n+1)]; F = [(j*(n+1)+i, j*(n+1)+i+1, (j+1)*(n+1)+i+1, (j+1)*(n+1)+i) for j in range(nt) for i in range(n)]
        o = mesh('r', V, F, mat=M(skin)); o.data.uv_layers.new(); dd = math.hypot((D/2 if s < 2 else (W-RL)/2), z1-z0); e = o.data.uv_layers.active.data
        for p in o.data.polygons:
            for li in p.loop_indices: v = o.data.loops[li].vertex_index; c = V[v]; e[li].uv = ((c[0] if s < 2 else c[1])/sc, (v//(n+1))/nt*dd/sc)
        top.append(o); w = [(x, y, z-th*(.6+.4*(1-abs(0)))) for x, y, z in V]; q = mesh('u', w, [f[::-1] for f in F], mat=M(under)); q.data.uv_layers.new(); cube(q, 1.2); bot.append(q)
        E_ = [(i, i+1) for i in range(n)]; k = len(V); f = mesh('e', [V[i] for i in range(n+1)]+[w[i] for i in range(n+1)], [(i+n+1, i+n+2, i+1, i) for i in range(n)], mat=M(skin)); f.data.uv_layers.new(); uvs(f, lambda u, v, c, q: ((c.x+c.y)/sc, c.z/sc)); top.append(f)
    return top, bot, pt
def ridges(g, W, D, z0, z1, RL, pt, r=.13, skin='kawara'):      # 棟と隅棟、鬼瓦
    g.append(box((0, 0, z1+.10), (RL+.35, .30, .34), skin, .03, sc=2.6)); g.append(box((0, 0, z1+.31), (RL+.5, .20, .10), skin, .02, sc=2.6))
    for q in (-1, 1): g.append(box((q*(RL/2+.2), 0, z1+.22), (.12, .44, .62), skin, .05, sc=2.6))
    for s, u in ((0, -1), (0, 1), (1, -1), (1, 1)): p = [Vector(pt(s, u, t))+Vector((0, 0, .06)) for t in np.linspace(0, 1, 9)]; g.append(tube(p, r, skin, 6, 1.4)); g.append(box(tuple(p[0]+Vector((0, 0, .12))), (.26, .26, .30), skin, .04, sc=2.6))
def rafters(g, W, D, z, H_, n, L_=.9, m='plank'):      # 軒下の垂木
    for i in range(n):
        x = -W/2+.3+(W-.6)*i/(n-1)
        for s in (-1, 1): g.append(box((x, s*(D/2-L_/2-.05), z), (.09, L_, .10), m, 0, (s*-.12, 0, 0)))
    k = int(n*D/W)
    for i in range(k):
        y = -D/2+.3+(D-.6)*i/(k-1)
        for s in (-1, 1): g.append(box((s*(W/2-L_/2-.05), y, z), (L_, .09, .10), m, 0, (0, s*.12, 0)))
def boards(a, b, at, side, z0, z1, gap=.03, w=.27, m='plank'):
    n = int((b-a)/w); out = []
    for i in range(n):
        c = a+(i+.5)*(b-a)/n; k = random.uniform(-.012, .012)
        if random.random() < gap: continue
        out.append(box((at+k, c, (z0+z1)/2) if side else (c, at+k, (z0+z1)/2), (.045, (b-a)/n*.965, z1-z0) if side else ((b-a)/n*.965, .045, z1-z0), m, 0, (random.gauss(0, .004), 0, 0) if side else (0, random.gauss(0, .004), 0)))
    return out
def rock2(name, s, seed, m='iwa', sub=4, amp=.05, sc=2.2, hs=(.6, .95), k=11):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=1); o = bpy.context.view_layer.objects.active; g = np.random.default_rng(seed); ds = g.normal(0, 1, (k, 3)); ds /= np.linalg.norm(ds, axis=1)[:, None]; h_ = g.uniform(*hs, k); fr = g.normal(0, 3, (5, 3)); ph = g.uniform(0, 6, 5)
    for v in o.data.vertices: p = np.array(v.co); q = p/max(np.max(ds @ p/h_), 1.); v.co = q*(1+amp*float(np.sin(fr @ p+ph).mean()+.35*np.sin(p @ fr[0]*4+1)))*np.array(s)
    o.data.update(); o.data.materials.clear(); o.data.materials.append(M(m)); bpy.ops.object.shade_smooth_by_angle(angle=.6) if hasattr(bpy.ops.object, 'shade_smooth_by_angle') else None; cube(o, sc); part(name, m, [o])
def cards(cs, skin, cols=2, rows=2, two=True):
    lv, lf, lu = [], [], []
    for c, d, u, q in cs:
        c, d, u = Vector(c), Vector(d), Vector(u)
        for s in (1, -1) if two else (1,): i = len(lv); lv += [c-d*.5, c+d*.5, c+d*.5+u, c-d*.5+u]; lf.append((i, i+1, i+2, i+3) if s > 0 else (i+3, i+2, i+1, i)); a, b = q % cols, q//cols; w = [(a/cols, b/rows), ((a+1)/cols, b/rows), ((a+1)/cols, (b+1)/rows), (a/cols, (b+1)/rows)]; lu.append(w if s > 0 else w[::-1])
    me = bpy.data.meshes.new('l'); me.from_pydata([tuple(v) for v in lv], [], lf); ul = me.uv_layers.new(); ul.data.foreach_set('uv', np.array(lu, np.float32).ravel()); me.materials.append(M(skin)); o = bpy.data.objects.new('l', me); bpy.context.collection.objects.link(o); return o
def put(n, x, y, z=None, yaw=0., tilt=0., s=1.): L.append((n, round(x, 2), round(y, 2), round(land(x, y) if z is None else z, 2), round(yaw % 360, 1), round(tilt, 1), round(s, 2)))
def rot2(x, y, yaw): a = math.radians(yaw); return x*math.cos(a)-y*math.sin(a), x*math.sin(a)+y*math.cos(a)
def solid(base, c, s, name='Block', tilt=0.):      # base = (x, y, z, 向き)。c は部品の中の座標、箱の真ん中
    x, y = rot2(c[0], c[1], base[3]); SOLID.append((round(base[0]+x, 2), round(base[1]+y, 2), round(base[2]+c[2], 2), base[3], round(tilt, 2), *s, name))
def seg(x, y, a, b, c, e): t = max(0, min(1, ((x-a)*(c-a)+(y-b)*(e-b))/((c-a)**2+(e-b)**2))); return math.hypot(x-a-t*(c-a), y-b-t*(e-b))
def sd(x, y): return min(min(math.hypot(x-a, y-b)-r for a, b, r in CLEAR), min(seg(x, y, *q[:4])-q[4] for q in CORR))
hy = lambda y: float(np.interp(y, [q[0] for q in H], [q[1] for q in H]))
def ground(name, x0, x1, y0, y1, m, step=.95, sc=2.8, fn=None):
    nx, ny = int((x1-x0)/step), int((y1-y0)/step); V = [(x0+(x1-x0)*i/nx, y0+(y1-y0)*j/ny) for j in range(ny+1) for i in range(nx+1)]; o = mesh('g', [(x, y, (fn or land)(x, y)) for x, y in V], [(j*(nx+1)+i, j*(nx+1)+i+1, (j+1)*(nx+1)+i+1, (j+1)*(nx+1)+i) for j in range(ny) for i in range(nx)], mat=M(m)); o.data.uv_layers.new(); uvs(o, lambda u, v, c, n: (c.x/sc, c.y/sc)); part(name, m, [o], name); L.append((name, 0, 0, 0, 0, 0, 1))
sm = lambda t: (lambda q: q*q*(3-2*q))(max(0., min(1., t)))
wob = lambda x, y: math.sin(x*.21+1)*math.sin(y*.17)+.6*math.sin(x*.5+y*.33)+.3*math.sin(x*1.1-y*.9)
exec(open(f'{ROOT}/tools/stage{CH}.py').read())
objs = [K[k] for k in K]; print('部品', len(objs), '三角', tris(objs), '置いた数', len(L))
bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in objs]; SHOTS = json.loads(os.environ.get('SHOTS', 'null')); KEEP = SHOTS or os.environ.get('KEEP')      # 場面のカメラ割りを確かめる時は、舞台を書き出さない
if not KEEP: bpy.ops.export_scene.gltf(filepath=f'{OUT}/stage{CH}.glb', use_selection=True, export_image_format='NONE', export_animations=False)
BB = {k: (lambda c: ((c.max(0)+c.min(0))/2, c.max(0)-c.min(0)))(np.array([v.co for v in o.data.vertices])) for k, o in K.items()}
num = lambda v: '{ '+', '.join(f'"{q}"' if isinstance(q, str) else f'{q:.3f}'.rstrip('0').rstrip('.') for q in v)+' }'
o = [f'-- tools/rbx_stage.py {CH} が作る（m・度）。list: 組, x, y(奥), z(高さ), 向き, 傾き, 大きさ／solid: x, y, z, 向き, 傾き, 幅, 奥行き, 高さ, 名前', 'return {', 'clear = { '+', '.join(map(num, CLEAR))+' },', 'corr = { '+', '.join(map(num, CORR))+' },', 'high = { '+', '.join(map(num, H))+' },', 'set = {']+[f'{k} = {num(v)},' for k, v in SETS.items()]+['},', 'mesh = {']+[f'{k} = {num([o_.name.split("__")[1].split(".")[0], *BB[k][0], *BB[k][1]])},' for k, o_ in K.items()]+['},', 'solid = {']+[num(q)+',' for q in SOLID]+['},', 'light = {']+[num(q)+',' for q in LIGHT]+['},', 'pt = {']+[f'{k} = {num(v)},' for k, v in PT.items()]+['},', 'list = {']+[num(q)+',' for q in L]+['},']+globals().get('EXTRA', [])+['}']
if not KEEP: open(f'{ROOT}/rbx/src/shared/Stage{CH}.luau', 'w').write('\n'.join(o)+'\n')
if LOOK:
    for o in objs: o.location = (0, 0, -300)
    b = type('B', (), {'objects': []}); HB = f'{os.environ["WORK"]}/hero.blend'
    if os.path.exists(HB):
        with bpy.data.libraries.load(HB) as (a, b): b.objects = a.objects
    bpy.ops.import_scene.gltf(filepath=f'{OUT}/path.glb'); got_ = list(bpy.context.selected_objects)
    if CH == 6: bpy.ops.import_scene.gltf(filepath=f'{OUT}/village.glb'); got_ += list(bpy.context.selected_objects); SETS.update({k: re6.findall(r'"(\w+)"', v) for k, v in re6.findall(r'(\w+) = \{ ((?:"\w+"(?:, )?)+) \}', t_) if k not in SETS})
    for o in got_:
        if o.type == 'MESH' and '__' in o.name: n_, k_ = o.name.split('__'); k_ = k_.split('.')[0]; o.hide_render = True; o.location = (0, 0, -300); (os.path.exists(f'{OUT}/{k_}_color.jpg') or os.path.exists(f'{OUT}/{k_}_color.png')) and (o.data.materials.clear(), o.data.materials.append(M(k_))); OLD.setdefault(n_, k_)
    hx = VIEWS[os.environ.get('VIEW', 'a')]; c, t, lens, he = hx
    if SHOTS: c, t, he = SHOTS[0]['cam'], SHOTS[0]['at'], (0, 0, -300)
    if not b.objects: q_ = mesh('hito', *(lambda R: ([(r*math.cos(k*.785), r*math.sin(k*.785), z) for z, r in R for k in range(8)], [(i*8+k, i*8+(k+1) % 8, i*8+8+(k+1) % 8, i*8+8+k) for i in range(len(R)-1) for k in range(8)]))(((0, .16), (.8, .2), (1.4, .24), (1.5, .08), (1.55, .12), (1.72, .1), (1.75, .02))), mat=M('kawara')); q_.data.uv_layers.new(); q_.location = he      # 背丈の目安（1.75 m）
    for o in b.objects:
        if o and o.type == 'MESH': bpy.context.collection.objects.link(o); o.location, o.rotation_euler = he, (0, 0, math.pi)
    far = float(os.environ.get('FAR', 62))
    for n, x, y, z, yw, tl, s in L:
        if n[:4] != 'Land' and (x or y) and math.hypot(x-c[0], y-c[1]) > far: continue
        for k in SETS.get(n) or [n]:
            if k not in K:
                old = bpy.data.objects.get(f'{k}__{OLD.get(k)}')
                if not old: continue
                o = old.copy(); o.hide_render = False
            else: o = K[k].copy()
            bpy.context.collection.objects.link(o); o.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(yw), 4, 'Z') @ Matrix.Rotation(math.radians(tl), 4, 'X') @ Matrix.Scale(s, 4)
    if CH in (3, 7) and WATER is not None:
        if CH == 7:
            for n_, al_ in (('MizuMenMizu', .28),): m = K[n_].data.materials[0].copy(); K[n_].data.materials[0] = m; q = m.node_tree.nodes['Principled BSDF']; q.inputs['Alpha'].default_value = al_; q.inputs['Specular IOR Level'].default_value = 0; [m.node_tree.links.remove(l_) for l_ in list(m.node_tree.links) if l_.to_socket == q.inputs['Roughness']]; q.inputs['Roughness'].default_value = 1      # 本番と同じに、水面を透かして見る（映り込みは使わない）
            if os.environ.get('VIEW', '')[:4] == 'fune': WATER = -30; light('POINT', (PT['ike'][0]-1.5, PT['ike'][1]-1, PT['ike'][2]-1.6), (0, 0, -99), 60, (.75, .85, .9), .3)
        w = mesh("w", [(-70, -190, WATER), (70, -190, WATER), (70, 14 if CH == 3 else 400, WATER), (-70, 14 if CH == 3 else 400, WATER)], [(0, 1, 2, 3)]); m = bpy.data.materials.new('w'); m.use_nodes = True; q = m.node_tree.nodes['Principled BSDF']; q.inputs['Base Color'].default_value = (.012, .018, .018, 1); q.inputs['Roughness'].default_value = .12; q.inputs['Alpha'].default_value = .9; w.data.materials.append(m)
    for x, y, z, r, e, *cc in LIGHT:
        if math.hypot(x-c[0], y-c[1]) < 40: light('POINT', (x, y, z), (x, y, z-1), 26*e*r/8, (1, .62, .32) if not cc else (1, .10, .06) if cc[0] == 2 else (.6, .75, .85), .1)
    light('AREA', (c[0]-8, c[1]+12, c[2]+26), (t[0], t[1], t[2]), 9000 if CH not in (23, 24) or c[1] < -30 else 2600, (.80, .92, .95), 18); light('AREA', (c[0]+3, c[1]-4, c[2]+6), tuple(t), 420, (.85, .93, 1), 5)
    if CH == 4 and c[1] > 20: [light('AREA', (x_, c[1]+dy_, 5.2), (x_*.6, c[1]+dy_+2, 0), 420, (.72, .84, .90), 7) for dy_ in (4, 13) for x_ in (-4, 4)]      # 屋内の明るさ（本番の Ambient の代わり）
    if CH == 5 and -100 < c[1] < 50: [light('AREA', (0, c[1]+dy_, 6.0 if c[1] < -30 else 3.0), (0, c[1]+dy_+.1, 0), 700 if c[1] < -30 else 130, (1, .80, .62), 8 if c[1] < -30 else 4) for dy_ in (4, 14, 26)[:3 if c[1] < -30 else 2]]
    if CH == 6 and c[1] > -160: h_ = 7.6 if c[1] > 90 else 5.6 if c[1] > 15 else 2.7; [light('AREA', (0, c[1]+dy_, h_), (0, c[1]+dy_+.1, 0), 420 if h_ > 5 else 70, (.82, .84, .80), 7 if h_ > 5 else 2.5) for dy_ in (2, 8, 15)]
    if CH == 8:
        for n_, al_ in (('Yu8Mizu', .55), ('YuOku8Mizu', .45), ('Sawa8Mizu', .6), ('Kagami8Mizu', 1.)): m = K[n_].data.materials[0].copy(); K[n_].data.materials[0] = m; q = m.node_tree.nodes['Principled BSDF']; [m.node_tree.links.remove(l_) for l_ in list(m.node_tree.links) if l_.to_socket == q.inputs['Base Color']]; q.inputs['Base Color'].default_value = (.10, .17, .13, 1) if n_ == 'Yu8Mizu' else (.16, .17, .15, 1) if n_ == 'Kagami8Mizu' else (.02, .03, .035, 1); q.inputs['Alpha'].default_value = al_; q.inputs['Roughness'].default_value = .35 if n_ == 'Kagami8Mizu' else .08
        for m in list(mats.values()):      # 本番の Ambient の代わり：自分の色で、うっすら光らせる
            if m.name.split('.')[0] in ('glow', 'mizu'): continue
            q = m.node_tree.nodes['Principled BSDF']; f_ = [l_.from_socket for l_ in m.node_tree.links if l_.to_socket == q.inputs['Base Color']]
            if f_: m.node_tree.links.new(f_[0], q.inputs['Emission Color']); q.inputs['Emission Strength'].default_value = .30 if c[1] > -178 else .10
        if c[1] > -178: h_ = 4.2 if c[1] > 20 or c[1] < -104 and c[1] > -115 else 2.55; [light('AREA', (0, c[1]+dy_, h_), (0, c[1]+dy_+.1, 0), 260 if h_ > 4 else 60, (.82, .86, .84), 6 if h_ > 4 else 2.4) for dy_ in ((3, 11, 20) if h_ > 4 else (1.5, 6, 10))]
    if CH in (40, 41):      # 塔：本番の Ambient の代わり。中は青い薄明かり
        for m in list(mats.values()):
            if m.name.split('.')[0] == 'glow': continue
            q = m.node_tree.nodes['Principled BSDF']; f_ = [l_.from_socket for l_ in m.node_tree.links if l_.to_socket == q.inputs['Base Color']]
            if f_: m.node_tree.links.new(f_[0], q.inputs['Emission Color']); q.inputs['Emission Strength'].default_value = .34 if CH == 41 else .20 if c[1] < 300 else .07
        if c[1] < 300 and CH == 40: y_ = 0 if c[1] < 60 else 120; light('AREA', (0, y_, 7.0), (0, y_+.1, 0), 900, (.70, .82, .95), 16)
    if CH in (21, 22, 23, 24):      # 校舎：本番の Ambient の代わりに、自分の色で、うっすら光らせる。窓の霧は明るい
        for m in list(mats.values()):
            if m.name.split('.')[0] == 'glow': continue
            q = m.node_tree.nodes['Principled BSDF']; f_ = [l_.from_socket for l_ in m.node_tree.links if l_.to_socket == q.inputs['Base Color']]
            if f_: m.node_tree.links.new(f_[0], q.inputs['Emission Color']); q.inputs['Emission Strength'].default_value = {'tsuki23': 1.1, 'mado21': .62, 'chichi21': .35}.get(m.name.split('.')[0], .30 if CH not in (23, 24) else .36 if c[1] < -30 else .10)
        for q_ in (-1, 1): light('AREA', (c[0]+q_*1.2, c[1]+(3 if t[1] > c[1] else -3), 2.6), (c[0]+q_*1.2, t[1], 0), 70, (.90, .93, .92), 2.4)
        if c[1] > (425 if CH == 22 else -30 if CH == 23 else 30):      # 外は霧。遠いほど、灰色に溶ける
            for m in list(mats.values()):
                nt = m.node_tree; ou = next((n_ for n_ in nt.nodes if n_.type == 'OUTPUT_MATERIAL'), None)
                if ou and ou.inputs[0].links: s0 = ou.inputs[0].links[0].from_socket; cd = nt.nodes.new('ShaderNodeCameraData'); mt_ = nt.nodes.new('ShaderNodeMath'); mt_.operation = 'MULTIPLY'; mt_.inputs[1].default_value = -.026 if CH not in (23, 24) else -.020; ex_ = nt.nodes.new('ShaderNodeMath'); ex_.operation = 'EXPONENT'; em_ = nt.nodes.new('ShaderNodeEmission'); em_.inputs[0].default_value = (.36, .40, .41, 1) if CH == 21 else (.022, .034, .052, 1) if CH in (23, 24) else (.10, .13, .16, 1); mx_ = nt.nodes.new('ShaderNodeMixShader'); nt.links.new(cd.outputs['View Distance'], mt_.inputs[0]); nt.links.new(mt_.outputs[0], ex_.inputs[0]); nt.links.new(ex_.outputs[0], mx_.inputs[0]); nt.links.new(em_.outputs[0], mx_.inputs[1]); nt.links.new(s0, mx_.inputs[2]); nt.links.new(mx_.outputs[0], ou.inputs[0]); al_ = [(q_, l_, l_.from_socket) for q_ in nt.nodes if q_.type == 'BSDF_PRINCIPLED' for l_ in q_.inputs['Alpha'].links]
                if ou and ou.inputs[0].links and al_: q_, l_, fr_ = al_[0]; nt.links.remove(l_); q_.inputs['Alpha'].default_value = 1; tr_ = nt.nodes.new('ShaderNodeBsdfTransparent'); m2 = nt.nodes.new('ShaderNodeMixShader'); nt.links.new(fr_, m2.inputs[0]); nt.links.new(tr_.outputs[0], m2.inputs[1]); nt.links.new(mx_.outputs[0], m2.inputs[2]); nt.links.new(m2.outputs[0], ou.inputs[0])      # 透ける葉は、透けた所まで霧で塗らない
            light('SUN', (0, 0, 60), (12, 20, 0), 1.0 if CH == 21 else .25, (.86, .92, .95), 1.2)
        elif c[1] < -170: [light('AREA', (0, KD[1]+y_, 5.8), (0, KD[1]+y_+.1, 0), 420, (.90, .92, .90), 8) for y_ in (-6, 5)]
    if CH == 20 and os.environ.get('LION'):      # 大きさを見る：実寸の獅子
        o0 = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{OUT}/shishi.glb'); nw = [o for o in bpy.data.objects if o not in o0]; e_ = bpy.data.objects.new('e', None); bpy.context.collection.objects.link(e_)
        for o in nw:
            if o.parent is None: o.parent = e_
            if o.type == 'MESH': o.data.materials.clear(); o.data.materials.append(M('shishihead' if 'Extra' in o.name else 'shishi'))
        e_.scale = (12,)*3; e_.location = (0, 12, 19.7); print([(o.name, tuple(round(v, 2) for v in o.dimensions)) for o in nw][:8])
    if CH == 7: light('SUN', (0, 0, 300), (30, 60, 0), 1.3, (.80, .88, .95), .6)
    if CH == 20: light('SUN', (0, 0, 300), (40, -80, 0), 1.1, (.62, .74, 1.), .2); light('SUN', (-60, 300, 60), (0, 0, 20), .5, (1., .66, .40), .1)
    sc = bpy.context.scene; sc.cycles.transparent_max_bounces = 24
    if SHOTS:
        B_ = float(os.environ.get('BASE', 0)); sys.path.insert(0, f'{ROOT}/tools'); import preview_mob as pm; hold = []
        for q in SHOTS:
            for o_ in hold: bpy.data.objects.remove(o_)
            hold = []
            for nm_, zx, zy in q.get('zurasu', ()): [setattr(o_, 'location', o_.location+Vector((zx, zy, 0))) for o_ in bpy.data.objects if o_.name.startswith(nm_) and o_.name not in K]      # 戸など、動く部品をずらす
            for n, clip, u, x, y, dx, dy in q.get('folk', ()):
                if n == 'yoko':      # 陽子は、tools/yoko_shita.py が書いた形を読む
                    k_ = np.load(f'{os.environ["WORK"]}/after_yoko.npz'); me = bpy.data.meshes.new('f'); me.from_pydata(k_[f'{clip}_{u}'].tolist(), [], k_['F'].tolist()); ul = me.uv_layers.new(); ul.data.foreach_set('uv', k_['uv'][k_['F'].ravel()].ravel().astype('float32')); ts = list(dict.fromkeys(k_['ft'].tolist())); me.polygons.foreach_set('material_index', np.array([ts.index(t_) for t_ in k_['ft']], np.int32)); [setattr(z_, 'use_smooth', True) for z_ in me.polygons]
                    for t_ in ts:
                        m = bpy.data.materials.new('y'); m.use_nodes = True; nt = m.node_tree; ti = nt.nodes.new('ShaderNodeTexImage'); ti.image = bpy.data.images.load(f'{OUT}/yoko{"" if t_ == "body" else "_"+t_}_color.{"png" if t_ == "hair" else "jpg"}'); p_ = nt.nodes['Principled BSDF']; nt.links.new(ti.outputs[0], p_.inputs['Base Color']); p_.inputs['Roughness'].default_value = .8; t_ == 'hair' and nt.links.new(ti.outputs[1], p_.inputs['Alpha']); me.materials.append(m)
                    o_ = bpy.data.objects.new('f', me); bpy.context.collection.objects.link(o_); o_.location = (x, y, B_); o_.rotation_euler = (0, 0, math.atan2(dx, -dy)); hold.append(o_); continue
                P_v, _, F_v, U_v, *_ = pm.load(n); im = f'{ROOT}/art/tex/{n}_color.jpg'; H_ = pm.CFG_H(n); fr = int(u*(len(pm.load(n)[7][clip+'_R'])-1)); V_ = pm.posed(n, clip, fr)[0]*H_; me = bpy.data.meshes.new('f'); me.from_pydata(V_.tolist(), [], F_v.tolist()); ul = me.uv_layers.new(); ul.data.foreach_set('uv', U_v[F_v.ravel()].ravel().astype('float32')); o_ = bpy.data.objects.new('f', me); bpy.context.collection.objects.link(o_); [setattr(z_, 'use_smooth', True) for z_ in me.polygons]
                m = bpy.data.materials.new('f'); m.use_nodes = True; nt = m.node_tree; ti = nt.nodes.new('ShaderNodeTexImage'); ti.image = bpy.data.images.load(im); nt.links.new(ti.outputs[0], nt.nodes['Principled BSDF'].inputs['Base Color']); nt.nodes['Principled BSDF'].inputs['Roughness'].default_value = .85; me.materials.append(m)
                o_.location = (x, y, B_); o_.rotation_euler = (0, 0, math.atan2(dx, -dy)); hold.append(o_)
                for a_, h_, e_, c_ in ((.9, 2.0, 60, (1, .8, .6)), (-1.2, 2.1, 70, (.6, .8, 1))):
                    l_ = bpy.data.lights.new('l', 'POINT'); l_.energy = e_; l_.color = c_; l_.shadow_soft_size = .3; ol = bpy.data.objects.new('l', l_); bpy.context.collection.objects.link(ol); ol.location = (x+dx*1.4*(1 if a_ > 0 else -.9)-dy*a_, y+dy*1.4*(1 if a_ > 0 else -.9)+dx*a_, B_+h_); hold.append(ol)
            cull(); render(f"{os.environ['WORK']}/shot_{q['name']}.jpg", (*q['cam'][:2], q['cam'][2]+B_), (*q['at'][:2], q['at'][2]+B_), 36*9/16/2/math.tan(math.radians(q['fov'])/2), (900, 510), 8, (.20, .24, .24))
        sys.exit()
    cull(); render(f'{os.environ["WORK"]}/stage{CH}_{os.environ.get("VIEW", "a")}.jpg', c, t, lens, tuple(map(int, os.environ.get('SIZE', '900,510').split(','))), int(os.environ.get('SPP', 8)), (.36, .40, .41) if CH == 21 and c[1] > 30 else (.022, .034, .052) if CH in (23, 24) and c[1] > -30 else (.10, .13, .16) if CH == 22 else (.09, .125, .15) if CH == 40 and c[1] < 300 else (.20, .24, .24))
