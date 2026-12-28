"""着せ替え「紅蓮」：部品をまとめて絵を描き、$WORK/guren_parts.npz と art/tex/guren_*.png を作る。
生成りの布・鬼面・籠手は設定画から写し、黒い布・黒鉄・縄・熔岩のひびは描き起こす"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import cv2, shogatsu_fold as FD, guren_shape as M, guren_mask as MK, nanashi_shape as NS
from sculpt import raster, normals, ndi, RAW
from scipy.spatial import cKDTree
WORK = os.environ['WORK']; A = np.array; T = 2048; K = M.K; ss = M.ss; rng = np.random.default_rng(5)
DEC = dict(hakama=3400, sleeve=1900, sleeve_R=1900, torso_front=2000, torso_h=1000, torso_h_back=2200, kyahan=520, obi=900, tabi=950, ude=420, yurugi=420, g_men=5000, g_mimi=420, **{f'suso{k}{q}': 760 for k in 'BCD' for q in 'LR'}, **{f'suso{k}{q}_in': 420 for k in 'BCD' for q in 'LR'}, sleeve_in=700, sleeve_R_in=700)
ROPE = dict(nawa=3800, nawa_k=700, hoso=1500, oonawa=3400, oonawa_k=1200, hachi=1500, hachi_k=160, hachi_w=360, hachi_t=300, fusa=1900)


def simplify(p, n):
    """面を減らす。絵の座標は保つ"""
    V, F, U = p['V'], p['F'], p['UV']; _, i, inv = np.unique(np.round(V, 3), axis=0, return_index=True, return_inverse=True); f = inv.ravel()[F]; ok = (f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 2] != f[:, 0]); F, f = F[ok], f[ok]
    if n >= len(f) and not p.get('smart'): return
    o = mesh('x', V[i], f.tolist(), [[tuple(U[a]) for a in t] for t in F] if not p.get('smart') else None); me = o.data; md = o.modifiers.new('d', 'DECIMATE'); md.ratio = min(1, n/len(f)); bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.modifier_apply(modifier='d')
    if p.get('smart'): bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=np.radians(66), island_margin=.01); bpy.ops.object.mode_set(mode='OBJECT')
    me.calc_loop_triangles(); co = A([v.co for v in me.vertices]); tl = A([t.loops for t in me.loop_triangles]); lv = A([l.vertex_index for l in me.loops]); uv = A([d.uv for d in me.uv_layers[0].data]); _, i, inv = np.unique(np.c_[lv, np.round(uv*4000)], axis=0, return_index=True, return_inverse=True); V0, U0, E0 = V, U, p.get('ex'); p.update(V=co[lv[i]], UV=uv[i], F=inv.ravel()[tl])
    if E0 is not None: d, j = cKDTree(np.c_[U0*900, V0*.3]).query(np.c_[p['UV']*900, p['V']*.3], k=3); w = 1/(d+.01)**2; p['ex'] = (E0[j]*w[..., None]).sum(1)/w.sum(1)[:, None]      # 模様の座標
    bpy.data.objects.remove(o)


reset(); P = [p for p in M.everything()]; by = {}
def groups(n):      # 同じ名前・同じ骨の縄は、まとめて減らす
    global P
    al = sum(len(p['F']) for p in P if p['name'] == n)
    for w_ in sorted({p['w'] for p in P if p['name'] == n}):
        L_ = [p for p in P if p['name'] == n and p['w'] == w_]; o = np.cumsum([0]+[len(p['V']) for p in L_]); q = dict(L_[0]); q.update(V=np.concatenate([p['V'] for p in L_]), F=np.concatenate([p['F']+o[i] for i, p in enumerate(L_)]), UV=np.concatenate([np.c_[p['UV'][:, 0], p['UV'][:, 1]*max(p.get('rep') or 1., .2)] for p in L_])); q['rep'] = 1. if n != 'fusa' else None; simplify(q, int(len(q['F'])*min(1, ROPE[n]/al))); P = [p for p in P if not (p['name'] == n and p['w'] == w_)]+[q]
for n in ROPE: groups(n)
MEN = {}      # 間引く前の鬼面の向き
for p in P:
    if p['mat'] in ('g_men', 'g_mimi'): MEN.setdefault((p['mat'], p['w']), []).append(np.c_[p['V'], normals(p['V'], p['F'].astype(np.int32))])
def extra_coords(p):
    if p['name'].replace('_R', '') == 'hakama': m = 46; G = p['V'].reshape(-1, m, 3); L = np.concatenate([np.zeros((1, m)), np.cumsum(np.linalg.norm(np.diff(G, axis=0), axis=2), 0)]); i = 30; f = np.where(np.arange(len(G))[:, None] <= i, L/L[i], 1-(L-L[i])/(L[-1]-L[i])); return np.c_[f.ravel(), p['V'][:, 2], np.repeat(np.arange(len(G)) > i, m)*1.]
    return np.c_[p['UV'], np.zeros(len(p['V']))]
FOLD = dict(hakama='hakama', torso_h_back='torso_back', torso_front='torso_front')
for p in P:
    n = p['name'].replace('_R', '') if p.get('right') else p['name']; p['ex'] = extra_coords(p) if p['mat'] in ('kuro', 'suso', 'hakama', 'kinari', 'enji', 'hai') else None
    if p['ex'] is None: p.pop('ex')
    if n in FOLD:      # 布のひだを、形にする
        N_ = normals(p['V'], p['F'].astype(np.int32)); _, iv = np.unique(np.round(p['V'], 2), axis=0, return_inverse=True); iv = iv.ravel(); S_ = np.zeros((iv.max()+1, 3)); np.add.at(S_, iv, N_); S_ /= np.linalg.norm(S_, axis=1, keepdims=True)+1e-9; h_ = FD.height(FOLD[n], p['V'], p['ex']); q_ = np.zeros(iv.max()+1); np.add.at(q_, iv, h_); h_ = (q_/np.bincount(iv))[iv]; p['V'] = p['V']+S_[iv]*(np.clip(h_, -1.2, 9)*(.8 if n != 'torso_front' else .45))[:, None]
    if p['mat'] == 'hem': p['mat'] = 'kinari_h' if n.startswith(('torso_f', 'eri')) else 'darkhem' if not n.startswith('cloth') else p['mat']
for p in P:
    n = p['name'].replace('_R', '') if p.get('right') else p['name']
    if n in DEC:
        q = by.get(n) if p.get('right') else None
        if q is not None: p.update(V=q['V']*[-1, 1, 1], F=q['F'][:, ::-1], UV=q['UV'].copy(), **({'ex': q['ex'].copy()} if 'ex' in q else {}))
        else: simplify(p, DEC[n]); by[n] = p if n[:2] != 'g_' else None
for w_ in sorted({p['w'] for p in P if p['name'] == 'lock'}):      # 毛束は房ごとまとめて減らす
    L_ = [p for p in P if p['name'] == 'lock' and p['w'] == w_]; o = np.cumsum([0]+[len(p['V']) for p in L_]); q = dict(L_[0]); q.update(V=np.concatenate([p['V'] for p in L_]), F=np.concatenate([p['F']+o[i] for i, p in enumerate(L_)]), UV=np.concatenate([p['UV'] for p in L_])); simplify(q, int(len(q['F'])*.5)); P = [p for p in P if not (p['name'] == 'lock' and p['w'] == w_)]+[q]
for nm, n_, d_ in (('hakama', 700, 8.5), ('torso_front', 260, 4), ('torso_h_back', 260, 4)):      # 裏地
    for p in [p for p in P if p['name'].replace('_R', '') == nm]:
        q = dict(p); q.pop('ex', 0); q.update(V=p['V'].copy(), UV=p['UV'].copy(), F=p['F'].copy()); simplify(q, n_); N_ = normals(q['V'], q['F'].astype(np.int32)); _, iv = np.unique(np.round(q['V'], 2), axis=0, return_inverse=True); iv = iv.ravel(); S_ = np.zeros((iv.max()+1, 3)); np.add.at(S_, iv, N_); S_ /= np.linalg.norm(S_, axis=1, keepdims=True)+1e-9; q.update(src=q['V'].copy(), V=q['V']-S_[iv]*d_, F=q['F'][:, ::-1], name='ura_'+p['name'], mat='darkhem', tex='extra', wh=(48, 48), share='ura', w='ura_'+p['w'], right=False); P.append(q)
HEM = ('inner', 'darkhem', 'kurou', 'kinari_u', 'kinari_h')
for p in P:
    if p['mat'] in HEM+('hair', 'cord', 'zori', 'shiro', 'black', 'suso_h'): p['tex'] = 'extra'
    if p['mat'] in HEM: p.update(share=p.get('share') or 'c_'+p['mat'], wh=(120, 120) if p['mat'] in ('kurou', 'kinari_u') else (48, 48))
    if p['mat'] == 'suso_h': p.update(share='suso_h', wh=(300, 12))


def pack(ps, W):
    keys = {}
    for p in ps: k = p.get('share') or p['name'].replace('_R', ''); p['key'] = k; keys.setdefault(k, p['wh'])
    ks = sorted(keys, key=lambda k: -keys[k][1])
    def tr(s):
        x = y = h = 0; at = {}
        for k in ks:
            w_, h_ = [max(8, int(v*s)) for v in keys[k]]
            if w_+4 > W: return None
            if x+w_+4 > W: x, y, h = 0, y+h, 0
            at[k] = (x+2, y+2, w_, h_); x += w_+4; h = max(h, h_+4)
        return at if y+h <= W else None
    lo, hi = .1, 4
    for _ in range(24): m = (lo+hi)/2; lo, hi = (m, hi) if tr(m) else (lo, m)
    print('絵の倍率', round(lo, 2), len(ks)); return tr(lo)
def weld(V, F):
    N0 = normals(V, F.astype(np.int32)); _, iv = np.unique(np.round(V, 2), axis=0, return_inverse=True); iv = iv.ravel(); N = np.zeros((iv.max()+1, 3)); np.add.at(N, iv, N0); N = N[iv]; N /= np.linalg.norm(N, axis=1, keepdims=True)+1e-9; b = (N*N0).sum(1) < .45; N[b] = N0[b]; return N
for p in P: p['N'] = weld(p['V'], p['F']) if 'N0' not in p or p['name'] == 'skin' else p['N0']
out = {}
for tex in ('body', 'extra'):
    ps = [p for p in P if p['tex'] == tex]; at = pack(ps, T)
    for p in ps:
        u = p['UV'].copy()
        if p.get('rep'): v = u[:, 1]*(p['rep'] if p['name'] in ROPE else max(p['rep'], .2)); u[:, 1] = 1-np.abs((v % 2)-1)
        x, y, w, h = at[p['key']]; p['px'] = np.c_[x+.5+np.clip(u[:, 0], 0, 1)*(w-1), y+.5+np.clip(u[:, 1], 0, 1)*(h-1)]
    out[tex] = (ps, at)
VV = np.concatenate([p['V'] for p in P]); off = np.cumsum([0]+[len(p['V']) for p in P]); FF = np.concatenate([p['F']+o for p, o in zip(P, off)]).astype(np.int32); own = np.concatenate([np.full(len(p['F']), i) for i, p in enumerate(P)])
# 物陰の暗さ。裂け布は動くので、体に影を焼き付けない
_k = ~np.isin(own, [i for i, p in enumerate(P) if p['w'].startswith('suso')]); _lo = VV.min(0)-30; _h = 4.; _n = np.ceil((VV.max(0)+30-_lo)/_h).astype(int)
def grid_(F): g = np.zeros(_n, np.float32); c = VV[F].mean(1); a = np.linalg.norm(np.cross(VV[F[:, 1]]-VV[F[:, 0]], VV[F[:, 2]]-VV[F[:, 0]]), axis=1)/2; np.add.at(g, tuple(((c-_lo)/_h).astype(int).T), np.minimum(a, 60)); g = np.minimum(g/16, 1.6); return ndi.gaussian_filter(g, 1.6), ndi.gaussian_filter(g, 4.)
GA = grid_(FF[_k]); GC = grid_(FF[~_k])
def ao(p, n, G=GA): f = lambda g, d: ndi.map_coordinates(g, ((p+n*d-_lo)/_h).T, order=1); return np.clip(1.06-0.95*np.clip(f(G[0], 9)-.10, 0, 1)-.8*np.clip(f(G[1], 22)-.09, 0, 1), .5, 1.04)
def paint(p):
    x, y, w, h = out[p['tex']][1][p['key']]; ex = p.get('ex', np.zeros((len(p['V']), 3))); _, at, fid = raster((p['px']-[x, y]).astype(float), np.zeros(len(p['V'])), p['F'].astype(np.int32), np.c_[p['V'], p['N'], ex].astype(float), w, h); on = fid >= 0; n = at[..., 3:6][on]; return on, at[..., :3][on], n/(np.linalg.norm(n, axis=1, keepdims=True)+1e-9), at[..., 6:][on]
def fill(img, on): return img[tuple(ndi.distance_transform_edt(~on, return_distances=False, return_indices=True))]
def noise(h, w, a, b=None): q = cv2.GaussianBlur(rng.normal(0, 1, (h, w)).astype(np.float32), (0, 0), a, sigmaY=b or a); return (q-q.mean())/q.std()
def weave(h, w): yy, xx = np.mgrid[0:h, 0:w]; return .5*np.sin(xx*2.1)*np.sin(yy*2.1)+.35*noise(h, w, .7)+.3*noise(h, w, 5, .7)+.3*noise(h, w, .7, 5)


# ---------------------------------------------------------------- 生成りの布：設定画の正面から、墨と汚れを写す
UP = 3
def cream():
    im = cv2.imread(f'{RAW}/guren_front.jpg'); h, w = im.shape[:2]; g = np.zeros((h, w), np.uint8)
    cv2.fillPoly(g, [A([(334, 256), (333, 300), (331, 340), (328, 380), (327, 410), (332, 440), (345, 446), (420, 446), (430, 436), (428, 400), (427, 350), (427, 300), (425, 256)], np.int32)], 255); cv2.fillPoly(g, [A([(352, 244), (366, 282), (380, 310), (398, 282), (418, 244)], np.int32)], 0)
    ok = cv2.erode(g, np.ones((3, 3), np.uint8)) > 0; inn = cv2.inpaint(im, ((g > 0) & ~ok).astype(np.uint8), 4, cv2.INPAINT_TELEA); k = g > 0; d_, i = ndi.distance_transform_edt(~k, return_indices=True); q = inn[tuple(i)]; q = cv2.GaussianBlur(q, (0, 0), 3)*(~k)[..., None]+inn*k[..., None]; a_ = np.clip(d_/7, 0, 1)[..., None]; q = (q*(1-a_)+A([150, 172, 184.])*a_).astype(np.uint8)
    q = cv2.fastNlMeansDenoisingColored(q, None, 2, 3, 5, 15); q = cv2.resize(q, None, fx=UP, fy=UP, interpolation=cv2.INTER_CUBIC); b = cv2.bilateralFilter(q, 9, 20, 5).astype(np.float32); return np.clip(b+1.1*(b-cv2.GaussianBlur(b, (0, 0), 1.8)), 0, 255)
CR = cream()
def from_sheet(pos): px, py = 384+pos[:, 0]/K, 972-pos[:, 2]/K; return np.stack([ndi.map_coordinates(CR[..., i], [(py+.5)*UP-.5, (px+.5)*UP-.5], order=1, mode='nearest') for i in range(3)], 1).astype(float)
_cl = lambda n, a, s: sum(np.sin(n @ A(k_)*s+f_) for k_, f_ in (((.11, .07, .05), 0), ((-.06, .13, .09), 2), ((.21, -.17, .12), 4)))/3*a
RUST, ASH = A([42, 53, 67.]), A([74, 80, 84.])


NEX = cv2.imread(f'{ROOT}/art/tex/nanashi_extra_color.jpg'); PRT = cv2.imread(f'{RAW}/guren_parts.jpg')
def lava(h, w, L, seed=0):
    """熔岩のひび。L: (点の列(0〜1), 太さ)。→ 筋の強さ, まわりの熱"""
    q = np.zeros((h*2, w*2), np.float32); g = np.random.default_rng(seed)
    for P, wd in L:
        P = A(P, float)*[w*2, h*2]; Q = []
        for a, b in zip(P[:-1], P[1:]): n = max(2, int(np.linalg.norm(b-a)/16)); t = np.linspace(0, 1, n, endpoint=False)[:, None]; m = A([-(b-a)[1], (b-a)[0]])/(np.linalg.norm(b-a)+1e-6); Q += list(a+(b-a)*t+m*(g.uniform(-1, 1, (n, 1))*5.))
        Q.append(P[-1]); n = len(Q)
        for i in range(n-1): th = wd*2*(.12+1.35*np.sin(np.pi*(i+.7)/n)**1.5)*g.uniform(.7, 1.3); cv2.line(q, tuple(np.int32(Q[i])), tuple(np.int32(Q[i+1])), 1., max(1, int(round(th*(1.5 if (i*5+seed) % 7 == 0 else 1)))), cv2.LINE_AA)
    q = cv2.resize(q, (w, h), interpolation=cv2.INTER_AREA); return np.clip(cv2.GaussianBlur(q, (0, 0), .7)*1.15, 0, 1), np.clip(cv2.GaussianBlur(q, (0, 0), 9)*2.2, 0, 1)
def heat(c, k, hz):
    """ひびの色：縁は暗い赤、芯は橙から黄"""
    c = c*(1-.45*hz)[..., None]+A([10, 26, 112.])*(.80*hz)[..., None]; hot = A([18, 48, 206.])+(A([56, 150, 255.])-A([18, 48, 206.]))*np.clip(k*2.2-1.2, 0, 1)[..., None]; return c*(1-k)[..., None]+hot*k[..., None]
def iron(h, w, rim=9, L=(), seed=0):
    """槌目の残る黒鉄。縁は擦れて明るい"""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); d = np.minimum(np.minimum(xx, w-1-xx), np.minimum(yy, h-1-yy)); n = noise(h, w, 15, 12)*.6+noise(h, w, 4.5)*.3+noise(h, w, 1.1)*.16; lit = np.clip(1.24-.55*yy/h, 0, 2); c = A([54, 55, 58.])*np.ones((h, w, 1))*((1+.27*n)*lit)[..., None]; e = np.exp(-((d-rim*.45)/(rim*.32))**2); c = c+A([44, 44, 45.])*(e*(.7+.3*noise(h, w, 9)))[..., None]; c *= (1-.55*np.exp(-((d-rim*1.25)/(rim*.35))**2)-.3*np.exp(-(d/1.6)**2))[..., None]
    sc = np.zeros((h, w), np.float32); g = np.random.default_rng(seed+5)
    for _ in range(int(h*w/9000)+2): p = g.uniform(0, 1, 2)*[w, h]; a = g.uniform(-1.2, .4); l = g.uniform(8, 34); cv2.line(sc, tuple(np.int32(p)), tuple(np.int32(p+l*A([np.cos(a), np.sin(a)]))), 1., 1, cv2.LINE_AA)
    c = c+A([46, 46, 46.])*(cv2.GaussianBlur(sc, (0, 0), .6)*.8)[..., None]; k, hz = lava(h, w, L, seed) if len(L) else (np.zeros((h, w)), np.zeros((h, w))); return heat(np.clip(c, 0, 255), k, hz), k, n*.5+e*2.5-k*3
def dots(c, hg, P, r, col, lift=2.5):
    h, w = c.shape[:2]; yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    for x, y in P: d = np.hypot(xx-x*w, yy-y*h); k = np.clip(r-d+.5, 0, 1); s_ = np.exp(-((d-r-1)/1.4)**2); c = c*(1-.6*s_*(1-k))[..., None]; hl = np.exp(-(((xx-x*w+r*.3)/(r*.5))**2+((yy-y*h+r*.35)/(r*.45))**2)); c = c*(1-k)[..., None]+(A(col, float)*(.8+.9*hl[..., None]))*k[..., None]; hg = hg+k*lift
    return c, hg
def lace(c, hg, w, h, j, seed):
    """赤い威し糸：上に十字の綴じ、下に二本ずつの糸"""
    g = np.random.default_rng(seed); q = np.zeros((h, w), np.float32); n = 5 if w > 380 else 4
    for x in np.linspace(.10, .90, n):
        cx = x*w; cv2.line(q, (int(cx), int(h*.15)), (int(cx), int(h*.24)), 1., 13, cv2.LINE_AA)
        if j < 2:
            for o in (-9, 9): cv2.line(q, (int(cx+o), int(h*.70)), (int(cx+o), int(h*1.02)), 1., 11, cv2.LINE_AA)
    c = c*(1-.8*np.clip(cv2.dilate(q, np.ones((7, 7)))-q, 0, 1))[..., None]; sh = cv2.GaussianBlur(q, (0, 0), 3); c = c*(1-.65*np.clip(sh, 0, 1)*(1-q))[..., None]; f = .8+.35*np.sin(np.mgrid[0:h, 0:w][0]*1.1)*.5+.12*noise(h, w, 1.2); c = c*(1-q)[..., None]+A([42, 40, 98.])*(f*q)[..., None]; return c, hg+q*3
CR_K = {'kusaF0': [([(.74, .22), (.64, .46), (.54, .60), (.47, .92)], 5)], 'kusaF1': [([(.80, .06), (.67, .34), (.56, .52), (.44, .95)], 6), ([(.56, .52), (.55, .80)], 2.5)], 'kusaF2': [([(.05, .22), (.14, .48), (.20, .62), (.27, .95)], 6), ([(.20, .62), (.32, .42)], 3), ([(.88, .30), (.80, .60), (.74, .92)], 4)], 'kusaS0': [([(.30, .15), (.42, .55), (.48, .95)], 5)], 'kusaS1': [([(.42, .10), (.52, .55), (.62, .95)], 5), ([(.80, .15), (.74, .70)], 3)], 'kusaS2': [([(.45, .12), (.58, .55), (.60, .95)], 5), ([(.58, .55), (.76, .38)], 3), ([(.12, .55), (.28, .85)], 3.5)], 'kusaB0': [([(.30, .30), (.36, .62), (.33, .95)], 3)], 'kusaB1': [([(.72, .10), (.62, .40), (.52, .60), (.44, .92)], 5)], 'kusaB2': [([(.08, .25), (.18, .55), (.30, .90)], 5), ([(.92, .30), (.82, .60), (.78, .92)], 4.5), ([(.82, .60), (.70, .50)], 2.5)],
        'sode': [([(.12, .35), (.24, .60), (.30, .92)], 5), ([(.24, .60), (.38, .45)], 3), ([(.88, .25), (.78, .55), (.66, .85)], 4.5)], 'sode_u': [([(.18, .10), (.24, .45), (.15, .80)], 3)]}
def cut(x0, x1, y0, y1):
    q = PRT[y0:y1, x0:x1].copy(); f_ = q.astype(int); bg = ndi.binary_dilation((f_.min(2) > 150) & (f_.max(2)-f_.min(2) < 24), iterations=2); q = q[tuple(ndi.distance_transform_edt(bg, return_distances=False, return_indices=True))]; q = cv2.bilateralFilter(q, 5, 14, 3); q = cv2.resize(q, None, fx=6, fy=6, interpolation=cv2.INTER_CUBIC).astype(np.float32); return np.clip(q+.8*(q-cv2.GaussianBlur(q, (0, 0), 4)), 0, 255)
def hotmask(c): return np.clip((c[..., 2]-c[..., 0]-60)/70, 0, 1)*np.clip((c[..., 2]-c[..., 1]-28)/40, 0, 1)*(c[..., 2] > 100)
def tile(k, mt, w, h, p):
    """描き起こす絵。(色, 粗さ, 光, 凹凸)"""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); u, v = xx/w, yy/h; f = lambda c: np.ones((h, w, 1))*A(c, float); nz_ = lambda a=1: noise(h, w, a); O = np.zeros((h, w))
    if mt == 'copy': x0, y0, w0, h0 = p['src']; return cv2.resize(NEX[y0:y0+h0, x0:x0+w0], (w, h), interpolation=cv2.INTER_AREA).astype(float), .8, O, None
    if mt == 'hair': x0, y0, w0, h0 = [int(v) for v in np.load(f'{WORK}/common.npz')['r_hair']]; return cv2.resize(NEX[y0:y0+h0, x0:x0+w0], (w, h), interpolation=cv2.INTER_CUBIC).astype(float), .5, O, None
    if mt in ('inner', 'kinari_u', 'kinari_h'): return f((104, 118, 128) if mt == 'inner' else (70, 82, 90) if mt != 'kinari_h' else (128, 146, 156))*(1+.03*weave(h, w)+.09*noise(h, w, 9))[..., None], .92, O, None
    if mt in ('darkhem', 'kurou'): return f({'darkhem': (28, 30, 31), 'kurou': (28, 31, 34)}[mt])*(1+.05*nz_()+.08*noise(h, w, 9))[..., None], .92, O, None
    if mt == 'suso_h': e = np.clip(noise(h, w, 9, 4)*.6+.5, 0, 1); return f((26, 40, 70))*(1-e)[..., None]+A([40, 116, 246.])*e[..., None], .8, e, None
    if mt == 'suso_u': e = np.clip((v-.45)/.55, 0, 1)**1.4; n = noise(h, w, 12, 20); return (f((26, 26, 34))*(1-e)[..., None]+A([22, 26, 62.])*e[..., None])*(1+.16*n+.06*nz_())[..., None], .92, O, n*.5
    if mt == 'shiro': return f((172, 190, 198))*(1+.03*weave(h, w)+.06*noise(h, w, 8))[..., None], .9, O, None
    if mt in ('nawa', 'hoso'):      # 三つ撚りの藁縄。u は撚りに沿って回る
        g = np.abs(np.sin(3*u*np.pi)); fib = noise(h, w, 1.1, 14)*.6+noise(h, w, 2.4, 26)*.4; dirt = np.clip(noise(h, w, 24, 18)-.5, 0, 1); c = f((90, 122, 142) if mt == 'nawa' else (66, 94, 114))*(.26+.86*np.clip(g*1.5, 0, 1)**.8*(.80+.20*g)+.15*fib)[..., None]; return c*(1-.28*dirt)[..., None], .88, O, fib*.8+np.clip(g*1.5, 0, 1)*5
    if mt == 'fusa': fib = noise(h, w, .9, 30)*.6+noise(h, w, 2, 40)*.4; k_ = np.clip((v-.30)/.02, 0, 1); return f((90, 122, 142))*((1.05-.30*v+.24*fib)*k_+(.62+.42*(.5+.5*np.sin(v*h*.75)))*(1-k_))[..., None], .9, O, fib*1.2
    if mt == 'kami': st = np.clip(noise(h, w, 12)-.35, 0, 1)*np.clip(v*1.4, 0, 1); d = np.minimum(np.minimum(u, 1-u), np.minimum(v, 1-v)); return (f((200, 214, 222))*(1+.03*weave(h, w)-.14*np.exp(-(d/.03)**2))[..., None])*(1-.6*st)[..., None]+A([72, 112, 148.])*(.6*st)[..., None], .92, O, None
    if mt == 'yurugi': g = np.abs(np.sin(u*13*np.pi)); return f((40, 36, 80))*((.35+.85*g**.6)*(1+.14*noise(h, w, 1., 9))*(1.1-.35*(1-v)))[..., None], .88, O, g*5
    if mt in ('kawa', 'kawa2'): e = np.minimum(v, 1-v) if mt == 'kawa' else np.minimum(u, 1-u); return f((38, 50, 74))*(1+.14*noise(h, w, 9, 2)+.08*nz_()-.45*np.exp(-(e/.07)**2)+.22*np.exp(-((e-.2)/.08)**2))[..., None], .7, O, noise(h, w, 6, 2)*.4
    if mt == 'tetsu_u': return f((30, 31, 34))*(1+.10*noise(h, w, 8)+.05*nz_())[..., None], .75, O, None
    if mt == 'tetsu_h': return f((82, 82, 84))*(1+.20*noise(h, w, 14, 2))[..., None], .45, O, None
    if mt in CR_K:
        c, k_, hg = iron(h, w, 9 if mt != 'sode' else 10, CR_K[mt], sum(map(ord, mt)))
        if mt[:4] == 'kusa': c, hg = lace(c, hg, w, h, int(mt[5]), 3)
        else: c, hg = dots(c, hg, [(.08, .20), (.92, .20), (.5, .16), (.08, .82), (.92, .82)] if mt == 'sode' else [(.10, .06), (.90, .06), (.08, .5), (.92, .5)], 6.5, (74, 74, 76))
        hot = np.clip((v-.55)/.45, 0, 1)*np.clip(noise(h, w, 20)*.6, 0, 1)*(mt[-1] == '2' or mt == 'sode'); c = c*(1-.35*hot)[..., None]+A([14, 30, 96.])*(.45*hot)[..., None]; return c, .46, k_, hg
    if mt in ('kote', 'tekkou'):      # 籠手は設定画の小物から写す
        t = (u*2-1)
        if mt == 'kote': py = 44+v*173; hw = np.interp(py, [44, 70, 90, 130, 170, 200, 217], [44, 46, 45, 41, 36, 33.5, 33]); q = cut(700, 816, 36, 226); X, Y = 758+hw*.90*np.sin(t*np.pi/2)-700, np.clip(py, 47+18*np.clip(np.abs(t)-.36, 0, 1)**.5*1.2, 214)-36
        else: py = 226+v*42; hw = np.interp(py, [224, 262, 270], [31, 38, 36]); q = cut(712, 804, 216, 278); X, Y = 758+hw*.88*t-712, py-216
        c = cv2.remap(q, ((X+.5)*6-.5).astype(np.float32), ((Y+.5)*6-.5).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE).astype(float); k_ = hotmask(c); g = c.mean(2); c = c*(1+.03*nz_())[..., None]; c = c*(1+.45*k_)[..., None]; return np.clip(c, 0, 255), .46, k_, (g-cv2.GaussianBlur(g.astype(np.float32), (0, 0), 6))*.05
    if mt in ('tsuno', 'g_mtsuno'):
        s_ = v; fib = noise(h, w, 5, 1.6)*.5+noise(h, w, 1.4, 16)*.6; ring_ = np.sin(v*70+2*np.sin(u*2*np.pi)+.8*noise(h, w, 20, 6))*(v < .6)
        if mt == 'g_mtsuno': c = f((42, 43, 46))*(1+.22*fib+.12*ring_)[..., None]; k_ = np.clip((v-.62)/.38, 0, 1)**1.6; return c*(1-.6*k_)[..., None]+A([44, 50, 104.])*(.6*k_)[..., None], .5, O, fib+ring_
        c = f((36, 38, 46))*(1+.26*fib+.20*ring_)[..., None]; k1 = np.clip((v-.50)/.42, 0, 1)**1.3; c = c*(1-k1)[..., None]+A([26, 44, 176.])*(1+.14*fib)[..., None]*k1[..., None]; k2 = np.clip((v-.80)/.20, 0, 1)**1.2; c = c*(1-k2)[..., None]+A([70, 140, 250.])*k2[..., None]
        L = [([(.10+o, .10), (.20+o, .22), (.12+o, .34), (.26+o, .46), (.20+o, .60)], 2.4) for o in (0, .33, .66)]+[([(.20+o, .22), (.36+o, .30)], 1.6) for o in (0, .33, .60)]; cr, hz = lava(h, w, L, 4); c = heat(c, cr, hz*.7); return np.clip(c, 0, 255), .5, np.clip(cr+k2*.8+k1*.25, 0, 1), fib+ring_*1.5-cr*2
    if mt == 'g_men2': return f((58, 58, 62))*(1+.12*noise(h, w, 6))[..., None], .46, O, None
    if mt == 'g_ha': return f((132, 168, 190))*(1.04-.42*np.clip((.25-v)/.25, 0, 1)+.08*noise(h, w, 3, 8))[..., None], .4, O, None
    if mt == 'g_me': return f((14, 44, 226))+(A([70, 168, 255.])-A([14, 44, 226.]))*np.exp(-((v-.5)/.17)**2)[..., None], .5, O+1, None
    if mt == 'g_kuchi': return f((12, 20, 60)), .8, O+.4, None
    if mt in ('cord', 'black'): fib = np.sin((u*2+v*9)*2*np.pi)*.5+.4*noise(h, w, .8, 3); return f((52, 78, 100))*(1+.22*fib)[..., None], .85, O, fib*.5
    if mt == 'zori': st = np.sin(u*2*np.pi*46)*.4+.4*np.sin(v*30)+.3*noise(h, w, 1.2); return f((56, 76, 94))*(1+.2*st)[..., None], .9, O, st
    raise KeyError(mt)
def solid(p):
    """場所ごとに塗る絵。(on, 色, 粗さ, 灯りの濃さ)"""
    mt = p['mat']; on, pos, nor, ex = paint(p); X, Y, Z = pos.T; r = np.full(len(pos), .90); g = np.zeros(len(pos)); sh = ao(pos, nor); up_ = np.clip(.5+.5*nor[:, 2], 0, 1); n = p['key']; one = lambda c: np.tile(A(c, float), (len(pos), 1)); cl = noise(*on.shape, 15, 22)[on]*.5; cl2 = noise(*on.shape, 3.5, 6)[on]*.5
    def rust(col, a): a = np.clip(a, 0, 1)[:, None]; return col*(1-a)+RUST*(1+.35*cl2)[:, None]*a
    if mt == 'kuro':
        col = one((38, 40, 41))*(.84+.28*up_)[:, None]*(1+.10*cl)[:, None]; lo = 0
        if n[:6] == 'sleeve': lo = ss(ex[:, 1], .5, 1.)*(1.1+.8*_cl(pos, 1., 1.3))
        if n == 'torso_h_back': lo = .35*np.clip(np.exp(-((np.abs(X)-60)/26)**2)*ss(Z, 690, 730), 0, 1)
        col = rust(col, lo*(.50+.35*cl2+(.75*cl if n[:6] != 'sleeve' else 0)))
        if n in ('torso_h', 'heri_L', 'heri_R') and mt == 'kuro':      # 羽織に走る、熾火の裂け目
            for (x0, z0), (x1, z1), wd in (((70, 694), (61, 664), 1.35), ((57, 676), (66, 650), 1.1)): d_ = A([x1-x0, z1-z0], float); q = np.c_[np.abs(X)-x0, Z-z0]; t = np.clip(q @ d_/(d_ @ d_), 0, 1); e = np.linalg.norm(q-t[:, None]*d_, axis=1)+.8*cl2; k_ = np.exp(-(e/(wd*(.4+np.sin(np.pi*t))))**2); hz = np.exp(-(e/7)**2); col = col*(1-.3*hz)[:, None]+A([10, 24, 84.])*(.4*hz)[:, None]; col = col*(1-k_)[:, None]+(A([22, 62, 214.])+(A([90, 190, 255.])-A([22, 62, 214.]))*np.clip(k_*1.6-.7, 0, 1)[:, None])*k_[:, None]; g = np.maximum(g, k_)
        if n == 'torso_h_back': col *= (1-.35*np.exp(-(X/.9)**2)*(Z < 715))[:, None]      # 背中の縫い目
    elif mt == 'suso':
        v = ex[:, 1]; u = ex[:, 0]; col = one((40, 42, 43))*(.86+.24*up_)[:, None]*(1+.10*cl)[:, None]; col = rust(col, ss(v, .45, .9)*(.36+.6*cl+.4*cl2)); q = np.minimum(np.minimum(u, 1-u)*96, (1-v)*330)+3.*cl2; hz = np.exp(-(np.maximum(q, 0)/26)**2)*ss(v, .52, .86)*np.clip(.75+.7*cl, 0, 1); col = col*(1-.55*hz)[:, None]+A([20, 27, 84.])*(.60*hz)[:, None]; h_ = np.random.default_rng(ord(n[4])*3+(n[5] == 'L')); em = np.zeros(len(u)); inn = np.zeros(len(u))
        for _ in range(4): cu, cv_, ru, rv = h_.uniform(.15, .85), h_.uniform(.70, .93), h_.uniform(.028, .055), h_.uniform(.012, .026); d = np.sqrt(((u-cu+.25*(v-cv_))/ru)**2+((v-cv_)/rv)**2)+.35*cl2; em = np.maximum(em, np.exp(-((d-1.15)/.28)**2)); inn = np.maximum(inn, np.clip((1.-d)*5, 0, 1)); hz = np.maximum(hz, np.exp(-(d/2.6)**2)*.8)
        ed = np.exp(-((q-1.6)/2.4)**2)*ss(v, .74, .95)*np.clip(.62+1.1*cl, 0, 1); em = np.clip(np.maximum(em, ed)*np.clip(1+.5*cl2, .3, 1.3), 0, 1); col = col*(1-.9*inn)[:, None]; col = col*(1-em[:, None])+(A([20, 58, 206.])+(A([84, 186, 255.])-A([20, 58, 206.]))*np.clip(em*1.6-.6, 0, 1)[:, None])*em[:, None]; g = em; sh = np.maximum(sh, em)      # 焼けて赤く縮れた縁と、焼け穴
    elif mt == 'hakama': col = one((40, 42, 42))*(.86+.24*up_)[:, None]*(1+.10*cl)[:, None]; col = rust(col, ss(Z, 350, 235)*(.46+.8*cl+.4*cl2))
    elif mt == 'kinari':
        if n in ('torso_front', 'eri_L', 'eri_R'):
            q = pos.copy()
            q[:, 2] = np.clip(q[:, 2], 541, 728); q[:, 0] = np.clip(q[:, 0], -50, 41); col = from_sheet(q)
            col = col*np.where(col.mean(1) > 110, 1.0, .92)[:, None]; sh = np.clip(sh, .62, 1.03)
            if n[:3] == 'eri': u = ex[:, 0]; col = col*(1-.22*np.exp(-(np.minimum(u, 1-u)/.05)**2))[:, None]
        else: v = ex[:, 1]; col = one((168, 186, 196))*(.86+.18*up_)[:, None]*(1+.07*cl)[:, None]; a = np.clip(ss(v, .25, 1.)*(.30+.55*cl+.35*cl2), 0, .8)[:, None]; col = col*(1-a)+A([92, 118, 140.])*a; h_w = on.shape; ink = (np.clip((noise(*h_w, 5, 34)-1.35)*3, 0, 1)*np.clip(noise(*h_w, 1., 14)*.5+.8, 0, 1))[on]*.75*(n != 'eri_R'); a = a*(1. if n != 'eri_R' else .15); col = col if n != 'eri_R' else one((172, 188, 197))*(.93+.05*cl)[:, None]; col = col*(1-ink[:, None])+A([40, 42, 44.])*ink[:, None]
    elif mt == 'hai': col = one((66, 69, 71))*(.85+.3*up_)[:, None]
    elif mt == 'enji': col = one((38, 32, 84))*(.82+.3*up_)[:, None]*(1+.10*cl2)[:, None]; u = ex[:, 0]; col = col*(1-.25*np.exp(-(np.minimum(u, 1-u)/.05)**2))[:, None]
    elif mt in ('g_men', 'g_mimi'):      # 鬼面：設定画の色を写す
        sg = 1 if p['w'][-1] == 'L' else -1; q = MK.unplace(pos, sg); HI = np.concatenate(MEN[mt, p['w']]) if mt == 'g_men' else np.concatenate(MEN[mt, 'kataL']+MEN[mt, 'kataR']); d_, j_ = cKDTree(HI[:, :3]).query(pos, k=4); wt = 1/(d_+.2)[..., None]; n_ = (HI[j_, 3:]*wt).sum(1); n_ /= np.linalg.norm(n_, axis=1, keepdims=True)+1e-9; n_ = n_ @ MK.frame(sg).T; col, g = MK.paint(q, n_, mt[2:]); col = col*(1+.03*cl2)[:, None]; r = np.full(len(pos), .46); sh = np.maximum(np.clip(sh, .7, 1), g)
    elif mt in ('dark', 'maki'): col = one((35, 38, 41))*(.85+.3*up_)[:, None]*(1+.10*cl2)[:, None]; col = rust(col, .18+.4*cl)
    elif mt == 'tabi': col = one((36, 38, 41)); d_ = np.c_[np.abs(X), pos[:, 1:]]-NS.FO; q_ = d_ @ NS.FD; t_ = d_ @ NS.FT; du = np.clip((40-Z)/40, 0, 1); mud = np.clip(du*.22+.12*np.clip((q_-95)/40, 0, 1)+.2*cl, 0, .5); col = col+(A([58, 74, 88])-col)*mud[:, None]*.7; col *= (1-.6*np.exp(-((t_+7+.05*(q_-110))/1.5)**2)*(q_ > 104)-.28*np.exp(-((t_-1.5)/.7)**2)*(q_ > 62)*(q_ < 104))[:, None]
    else: raise KeyError(mt)
    return on, col*sh[:, None], r, g
CLOTH = dict(torso_front=2., torso_h_back=2., hakama=2.)
def ridges(h, w, L):
    """縦に走るひだ。L: (横の位置, 太さ, 高さ, はじまり, おわり)"""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); u, v = xx/w+.012*noise(h, w, 50, 110), yy/h; H = np.zeros((h, w), np.float32)
    for u0, wd, a, v0, v1 in L: d = u-u0-.035*np.sin(v*3.3+u0*21)*v; W_ = wd*(.6+.6*v); H += a*np.clip((v-v0)/.12, 0, 1)*np.clip((v1-v)/.15, 0, 1)*(np.exp(-(d/np.where(d > 0, W_*1.25, W_*.5))**2)-.6*np.exp(-((d+W_)/(W_*.5))**2))
    return H
def folds(p, h, w):
    n = p['key']; r_ = np.random.default_rng(sum(map(ord, n)))
    if n.startswith('suso'): return ridges(h, w, [(x+r_.uniform(-.06, .06), r_.uniform(.07, .13), r_.uniform(1.2, 2.6), r_.uniform(-.3, .25), r_.uniform(.8, 1.3)) for x in (.2, .52, .82)])
    if n == 'mae': return ridges(h, w, [(x, .05, 2., -.2, 1.3) for x in (.16, .42, .74)])*.6
    if n.startswith(('sleeve', 'rag')):
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); u, v = xx/w, yy/h; H = ridges(h, w, [(x+r_.uniform(-.03, .03), r_.uniform(.03, .055), r_.uniform(1.2, 2.8), r_.uniform(.0, .5), 1.3) for x in np.linspace(.07, .93, 6)]); return H+3.0*np.sin((v*4.2+.55*np.sin(u*2*np.pi+1))*2*np.pi)*np.exp(-((v-.42)/.24)**2)*np.clip(noise(h, w, 34, 30)*.5+.6, 0, 1)
    if n == 'obi': return 3.2*np.sin((np.mgrid[0:h, 0:w][0]/h*4+.3*noise(h, w, 90, 40))*2*np.pi)
    if n == 'torso_h': return ridges(h, w, [(.3, .10, 4, .3, 1.2), (.62, .12, 4.5, -.2, .9), (.86, .08, 3.5, .1, 1.2)])
    if n.startswith('kyahan') or n == 'ude': return 1.8*(((np.mgrid[0:h, 0:w][0]/h*(8.4 if n[0] == 'k' else 6.2)+np.mgrid[0:h, 0:w][1]/w) % 1)-.5)
    return None
def crease(h, w, a): q = 1-np.abs(noise(h, w, a, a*1.3))*1.1; return np.clip(q, -1, 1)      # 細かい揉みじわ
def fabric(p, on, im, H0=None):
    """ひだの影と光、揉みじわ、織り目を布に入れる。(色, 凹凸)"""
    h, w = on.shape; k = p['key']; s = CLOTH.get(k, 2.3); H = np.zeros((h, w), np.float32); c, g = im[..., :3], im[..., 4:]
    if k in FOLD: _, pos, _, ex = paint(p); H[on] = FD.height(FOLD[k], pos, ex)*(1 if k != 'torso_front' else .5); H = fill(H, on)
    if H0 is not None: H = H0.astype(np.float32)
    m = .55*crease(h, w, 9)+.35*crease(h, w, 4)+.5*noise(h, w, 26, 40); m = cv2.GaussianBlur(m.astype(np.float32), (0, 0), 1.1); G = lambda q, a: cv2.GaussianBlur(q.astype(np.float32), (0, 0), a)
    cav = G(H, 5*s)-G(H, .7*s); lit = cv2.Sobel(G(H, 1.0*s), cv2.CV_32F, 0, 1, ksize=3)/8*s+.6*cv2.Sobel(G(H, 1.0*s), cv2.CV_32F, 1, 0, ksize=3)/8*s; fine = m-G(m, 9)
    dark = np.clip(1-.42*np.clip(cav, 0, 3)-.06*np.clip(-fine, 0, 2)-.34*np.clip(-lit, 0, 2), .10, 1); hi = np.clip(.42*np.clip(-cav, 0, 3)+.42*np.clip(lit, 0, 2)+.07*np.clip(fine, 0, 2), 0, 1.5)
    yy, xx = np.mgrid[0:h, 0:w]; tw = np.where((xx+yy) % 4 < 2, 1., -1.)*.015+.03*noise(h, w, .6, 3.5)+.03*noise(h, w, 3.5, .6); old = np.clip(.5+.5*noise(h, w, 40, 60), 0, 1)
    q = c*dark[..., None]*(1+tw)[..., None]; q = q+(c*(.55-.25*g)+A([19, 21, 22.])*(1-g*.7))*hi[..., None]*(1+2*tw)[..., None]; q += A([-2, 1, 5.])*(old*.7)[..., None]*(1-g)      # 山は擦れて白茶け、古い布の赤みがさす
    return q, H*s/9*.6+m*.09*(1-.6*g[..., 0])+tw*.22
SOLID = ('kuro', 'suso', 'hakama', 'kinari', 'hai', 'enji', 'dark', 'maki', 'tabi', 'g_men', 'g_mimi'); EM = {}
for tex in ('body', 'extra'):
    ps, at = out[tex]; C, R_, Hg, On, E_ = np.zeros((T, T, 3)), np.full((T, T), .85), np.zeros((T, T)), np.zeros((T, T), bool), np.zeros((T, T)); done = set()
    for p in ps:
        if p['key'] in done: continue
        done.add(p['key']); x, y, w, h = at[p['key']]; mt = p['mat']; sl = np.s_[y-2:y+h+2, x-2:x+w+2]; pad = lambda q: np.pad(q, ((2, 2), (2, 2))+((0, 0),)*(q.ndim-2), mode='edge'); em = np.zeros((h, w))
        if mt in SOLID:
            on, col, ro, gd = solid(p); im = np.zeros((h, w, 5)); im[on] = np.c_[col, ro, gd]; im = fill(im, on); r = im[..., 3]; em = im[..., 4]
            if mt[:2] == 'g_': c = im[..., :3]; q_ = c.mean(2).astype(np.float32); hg = (q_-cv2.GaussianBlur(q_, (0, 0), 5))*.03-em*.6
            elif mt == 'kinari': H = folds(p, h, w); c, hf = fabric(p, on, im, H); k_ = .55 if p['key'] in ('torso_front', 'eri_L', 'eri_R') else .85; c = im[..., :3]*(1-k_)+np.minimum(c, im[..., :3]*1.16+4)*k_; c *= (1+.03*weave(h, w))[..., None]; hg = hf
            elif mt == 'enji': c = im[..., :3]*(1+.05*noise(h, w, .8, 3))[..., None]; hg = .1*noise(h, w, .8, 3)
            else: c, hg = fabric(p, on, im, folds(p, h, w)); k_ = .62; c = im[..., :3]*(1-k_)+np.minimum(c, im[..., :3]*1.55+3)*k_; c = c*(1-em[..., None])+im[..., :3]*em[..., None]
        else: c, r, em, hg = tile(p['key'], mt, w, h, p); hg = np.zeros((h, w)) if hg is None else hg*.12
        full = lambda q: np.broadcast_to(np.asarray(q, float), (h, w)); C[sl] = pad(np.clip(c, 0, 255)); R_[sl] = pad(full(r)); Hg[sl] = pad(full(hg)); On[sl] = True; E_[sl] = pad(full(em))
    C = fill(C, On); gx, gy = cv2.Sobel(Hg.astype(np.float32), cv2.CV_32F, 1, 0)/8, cv2.Sobel(Hg.astype(np.float32), cv2.CV_32F, 0, 1)/8; e = ndi.binary_erosion(On, iterations=2); gx[~e] = gy[~e] = 0; nm = np.stack([-gx*9, gy*9, np.ones_like(gx)], 2); nm = nm/np.linalg.norm(nm, axis=2, keepdims=True)*.5+.5
    t = f'{ROOT}/art/tex/guren_{tex}_'; cv2.imwrite(t+'color.jpg', C.astype(np.uint8), [1, 95]); cv2.imwrite(t+'normal.png', (nm[..., ::-1]*255).astype(np.uint8)); cv2.imwrite(t+'rough.png', (np.clip(R_, 0, 1)*255).astype(np.uint8)); cv2.imwrite(t+'glow.png', (np.clip(E_, 0, 1)*255).astype(np.uint8)); print(tex, sum(len(p['F']) for p in ps))
np.savez(f'{WORK}/guren_parts.npz', **{f'sp_{n}': q[0] for n, q in M.SPN.items()}, **{f'sn_{n}': q[1] for n, q in M.SPN.items()}, src=np.concatenate([p['src'] if isinstance(p.get('src'), np.ndarray) else p['V'] for p in P]), V=VV, F=FF, N=np.concatenate([p['N'] for p in P]), uv=np.concatenate([p['px']/T for p in P]), part=np.concatenate([np.full(len(p['V']), i) for i, p in enumerate(P)]), fpart=own, names=[p['name'] for p in P], w=[p['w'] for p in P], tex=[p['tex'] for p in P], mat=[p['mat'] for p in P], right=[bool(p.get('right')) for p in P])
from collections import Counter
cn = Counter(); [cn.update({p['name']: len(p['F'])}) for p in P]; print(len(FF), cn.most_common(22))
