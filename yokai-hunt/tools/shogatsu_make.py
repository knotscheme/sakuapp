"""着せ替え「初春の獅子」：部品をまとめて絵を描き、$WORK/shogatsu_parts.npz と art/tex/shogatsu_*.png を作る。
金の模様は、設定画から金色の所だけを抜き出し、大きくして縁をはっきりさせ、布の形に沿って貼る"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import cv2, shogatsu_shape as M, shogatsu_mask as MK, nanashi_shape as NS
from sculpt import raster, normals, ndi, RAW
from scipy.spatial import cKDTree
WORK = os.environ['WORK']; A = np.array; T = 2048; K = M.K; ss = M.ss; rng = np.random.default_rng(5)
DEC = dict(hakama=3300, sleeve=1500, torso_front=1500, torso_back=1300, kyahan=520, ude=420, obi=1100, tabi=950, cape=3000, cape_in=2200, neck=1900, shime=2000, musubi=520, tare=620, fusa=360, sune=560, hiza=360, ura_s=200, m_men=3600, m_mimi=420)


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
def extra_coords(p):
    """模様の座標 (横の割合, 縦の割合)。前は 0〜1、後ろは 2〜3"""
    n = p['name'].replace('_R', '')
    if n == 'sleeve': f = p['frac'][:, 0]; s = np.tile(np.linspace(0, 1, 32), 45); return np.c_[np.where(f <= 1, f, 2-f), s, (f > 1)*1.]
    if n == 'hakama':
        m = 46; G = p['V'].reshape(-1, m, 3); L = np.concatenate([np.zeros((1, m)), np.cumsum(np.linalg.norm(np.diff(G, axis=0), axis=2), 0)]); i = 30; f = np.where(np.arange(len(G))[:, None] <= i, L/L[i], 1-(L-L[i])/(L[-1]-L[i])); return np.c_[f.ravel(), p['V'][:, 2], np.repeat(np.arange(len(G)) > i, m)*1.]
    return None
for p in P:
    e = extra_coords(p); p.update(ex=e) if e is not None else None; n = p['name'].replace('_R', '')
    if n == 'cape_e': p['mat'] = 'cape_h'
    if p['mat'] == 'hem': p['mat'] = 'shiro' if n.startswith('uchi') else 'hachi' if n.startswith('hachi') else 'gold' if n.startswith('torso') else 'darkhem'
for p in P:
    n = p['name'].replace('_R', '') if p.get('right') else p['name']
    if n in DEC:
        q = by.get(n) if p.get('right') and n not in ('sleeve',) else None
        if q is not None: p.update(V=q['V']*[-1, 1, 1], F=q['F'][:, ::-1], UV=q['UV'].copy(), **({'ex': q['ex'].copy()} if 'ex' in q else {}))
        else: simplify(p, DEC[n]); by[n] = p
for w_ in sorted({p['w'] for p in P if p['name'] == 'lock'}):      # 毛束は房ごとまとめて減らす
    L_ = [p for p in P if p['name'] == 'lock' and p['w'] == w_]; o = np.cumsum([0]+[len(p['V']) for p in L_]); q = dict(L_[0]); q.update(V=np.concatenate([p['V'] for p in L_]), F=np.concatenate([p['F']+o[i] for i, p in enumerate(L_)]), UV=np.concatenate([p['UV'] for p in L_])); simplify(q, int(len(q['F'])*.62)); P = [p for p in P if not (p['name'] == 'lock' and p['w'] == w_)]+[q]
for nm, n_, d_ in (('hakama', 700, 8.5), ('torso_front', 260, 4), ('torso_back', 260, 4)):      # 裏地
    for p in [p for p in P if p['name'].replace('_R', '') == nm]:
        q = dict(p); q.pop('ex', 0); q.update(V=p['V'].copy(), UV=p['UV'].copy(), F=p['F'].copy()); simplify(q, n_); N_ = normals(q['V'], q['F'].astype(np.int32)); _, iv = np.unique(np.round(q['V'], 2), axis=0, return_inverse=True); iv = iv.ravel(); S_ = np.zeros((iv.max()+1, 3)); np.add.at(S_, iv, N_); S_ /= np.linalg.norm(S_, axis=1, keepdims=True)+1e-9; q.update(src=q['V'].copy(), V=q['V']-S_[iv]*d_, F=q['F'][:, ::-1], name='ura_'+p['name'], mat='darkhem', tex='extra', wh=(48, 48), share='ura', w='ura_'+p['w'], right=False); P.append(q)
for p in P:
    if p['mat'] in ('hair', 'cord', 'inner', 'darkhem', 'zori', 'gold', 'shiro', 'hachi', 'obi_h', 'shu_h', 'cape_h', 'black'): p['tex'] = 'extra'
    if p['mat'] in ('inner', 'darkhem', 'gold', 'obi_h', 'shu_h', 'cape_h'): p.update(share=p.get('share') or 'c_'+p['mat'], wh=(48, 48))
    if p['name'] in ('ura_k',): p['mat'] = 'hair'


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
        if p.get('rep'): v = u[:, 1]*max(p['rep'], .2); u[:, 1] = 1-np.abs((v % 2)-1) if p['mat'] != 'shime' else u[:, 1]
        x, y, w, h = at[p['key']]; p['px'] = np.c_[x+.5+np.clip(u[:, 0], 0, 1)*(w-1), y+.5+np.clip(u[:, 1], 0, 1)*(h-1)]
    out[tex] = (ps, at)
VV = np.concatenate([p['V'] for p in P]); off = np.cumsum([0]+[len(p['V']) for p in P]); FF = np.concatenate([p['F']+o for p, o in zip(P, off)]).astype(np.int32); own = np.concatenate([np.full(len(p['F']), i) for i, p in enumerate(P)])
# 物陰の暗さ。肩掛けは動くので、体に影を焼き付けない
_k = ~np.isin(own, [i for i, p in enumerate(P) if p['w'] == 'cape']); _lo = VV.min(0)-30; _h = 4.; _n = np.ceil((VV.max(0)+30-_lo)/_h).astype(int)
def grid_(F): g = np.zeros(_n, np.float32); c = VV[F].mean(1); a = np.linalg.norm(np.cross(VV[F[:, 1]]-VV[F[:, 0]], VV[F[:, 2]]-VV[F[:, 0]]), axis=1)/2; np.add.at(g, tuple(((c-_lo)/_h).astype(int).T), np.minimum(a, 60)); g = np.minimum(g/16, 1.6); return ndi.gaussian_filter(g, 1.6), ndi.gaussian_filter(g, 4.)
GA = grid_(FF[_k]); GC = grid_(FF[~_k])
def ao(p, n, G=GA): f = lambda g, d: ndi.map_coordinates(g, ((p+n*d-_lo)/_h).T, order=1); return np.clip(1.06-0.95*np.clip(f(G[0], 9)-.10, 0, 1)-.8*np.clip(f(G[1], 22)-.09, 0, 1), .5, 1.04)
def paint(p):
    x, y, w, h = out[p['tex']][1][p['key']]; ex = p.get('ex', np.zeros((len(p['V']), 3))); _, at, fid = raster((p['px']-[x, y]).astype(float), np.zeros(len(p['V'])), p['F'].astype(np.int32), np.c_[p['V'], p['N'], ex].astype(float), w, h); on = fid >= 0; n = at[..., 3:6][on]; return on, at[..., :3][on], n/(np.linalg.norm(n, axis=1, keepdims=True)+1e-9), at[..., 6:][on]
def fill(img, on): return img[tuple(ndi.distance_transform_edt(~on, return_distances=False, return_indices=True))]
def noise(h, w, a, b=None): q = cv2.GaussianBlur(rng.normal(0, 1, (h, w)).astype(np.float32), (0, 0), a, sigmaY=b or a); return (q-q.mean())/q.std()
def weave(h, w): yy, xx = np.mgrid[0:h, 0:w]; return .5*np.sin(xx*2.1)*np.sin(yy*2.1)+.35*noise(h, w, .7)+.3*noise(h, w, 5, .7)+.3*noise(h, w, .7, 5)


# ---------------------------------------------------------------- 金の模様を抜く
SH = cv2.imread(f'{RAW}/shogatsu_sheet.jpg'); UPS = 6
def gold(x0, y0, x1, y1, no=()):
    """設定画のその場所の、金の所の濃さ(0〜1)と色。no: 除く四角"""
    im = cv2.fastNlMeansDenoisingColored(SH, None, 2, 4, 5, 15)[y0:y1, x0:x1] if False else SH[y0:y1, x0:x1]; f = im.astype(np.float32); b, g, r = f[..., 0], f[..., 1], f[..., 2]; s = np.clip((r-b-22)/16, 0, 1)*np.clip((g-b-6)/8, 0, 1)*np.clip((r-58)/22, 0, 1)*np.clip((14-(r-g-26))/10, 0, 1)
    for a, c, d, e in no: s[max(0, c-y0):max(0, e-y0), max(0, a-x0):max(0, d-x0)] = 0
    lab, n = ndi.label(s > .35); sz = ndi.sum(s > .35, lab, np.arange(n+1)); s = s*np.isin(lab, np.flatnonzero(sz > 5)) if n else s
    S_ = cv2.resize(s, None, fx=UPS, fy=UPS, interpolation=cv2.INTER_CUBIC); S_ = cv2.GaussianBlur(S_, (0, 0), 2.0); m = np.clip((S_-.40)/.16, 0, 1); full = cv2.morphologyEx(m, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (9, 9)))
    c = cv2.resize(im, None, fx=UPS, fy=UPS, interpolation=cv2.INTER_CUBIC).astype(np.float32); c = c+1.2*(c-cv2.GaussianBlur(c, (0, 0), 5)); core = m > .9; c = fill(c, core) if core.any() else c; return m, c, full
class Src:
    def __init__(s, *box, no=()): s.b = box; s.m, s.c, s.f = gold(*box, no=no)
    def at(s, px, py):
        q = [(py-s.b[1])*UPS-.5+UPS/2, (px-s.b[0])*UPS-.5+UPS/2]; f = lambda a: ndi.map_coordinates(a, q, order=1, mode='constant'); return f(s.m), np.stack([ndi.map_coordinates(s.c[..., i], q, order=1, mode='nearest') for i in range(3)], 1)
FT = Src(190, 164, 332, 326, no=((190, 164, 224, 238), (242, 164, 332, 199), (242, 199, 266, 256), (284, 199, 332, 238), (248, 228, 271, 258), (203, 170, 218, 252), (215, 246, 262, 326)) and ((190, 164, 224, 238), (246, 164, 269, 256), (269, 164, 332, 199), (286, 199, 332, 238), (203, 238, 217, 247)))
BT = Src(1050, 230, 1154, 322); FS = Src(84, 255, 196, 366, no=((84, 356, 120, 366), (120, 361, 196, 366))); BS = Src(1144, 255, 1262, 415, no=((1144, 255, 1158, 280),)); BSM = None
FH = Src(152, 450, 262, 576); BH = Src(1086, 448, 1198, 576)
def line(q, t): return np.stack([np.interp(t, A(q)[:, 0], A(q)[:, i]) for i in (1, 2)], -1)
def motif(p, pos, ex):
    """この場所の金の濃さと色"""
    n = p['key']; m = np.zeros(len(pos)); c = np.zeros((len(pos), 3)); X, Y, Z = pos.T
    if n == 'torso_front':
        px, py = M.CX+X/K, M.GY-Z/K; m, c = FT.at(px, py); d = np.abs((px-255)*(320-232)-(py-232)*(213-255))/np.hypot(88, 42); m = m*np.clip((d-2.6)/1., 0, 1)*((py > 200) | (px < 246)); m = m*np.clip((86-np.abs(X))/4, 0, 1)
    if n == 'torso_back': px = M.BX+np.abs(X-(-0.))/K*1.0; px = np.where(X < 4, M.BX-X/K, M.BX+X/K); m, c = BT.at(px, M.GY-Z/K); m = m*np.clip((84-np.abs(X))/4, 0, 1)
    if n == 'sleeve':
        f, s, b = ex.T; b = b > .5; O, I = line([(.40, 131, 258), (.72, 109, 308), (1, 91, 360)], s), line([(.40, 192, 262), (.72, 184, 325), (1, 161, 390)], s); q = O+(I-O)*f[:, None]; m1, c1 = FS.at(q[:, 0], q[:, 1]); O, I = line([(.40, 1212, 256), (.72, 1236, 308), (1, 1256, 360)], s), line([(.40, 1156, 256), (.72, 1157, 335), (1, 1172, 424)], s); q = O+(I-O)*f[:, None]; m2, c2 = BS.at(q[:, 0], q[:, 1]); m = np.where(b, m2, m1)*(s > .40)*np.clip((.955-s)/.02, 0, 1); c = np.where(b[:, None], c2, c1)
        e = np.exp(-((s-.972)/.011)**4); m = np.maximum(m, e*.95); c = np.where((e > .3)[:, None], A([62, 112, 140.]), c)      # 袖口の金の縁
    if n == 'hakama':
        f, z, b = ex.T; b = b > .5; xo, xi = NS.v_(NS.HO, Z)/K, NS.v_(NS.HI, Z)/K; x = xo+(xi-xo)*f; m1, c1 = FH.at(M.CX-x, M.GY-Z/K); m2, c2 = BH.at(M.BX+x, M.GY-Z/K); m = np.where(b, m2, m1)*np.clip((np.where(b, .985, .985)-f)/.02, 0, 1); c = np.where(b[:, None], c2, c1)
    return m, c


# ---------------------------------------------------------------- 肩掛けの唐草
def karakusa(p, w, h, on, pos, nor):
    k = 2; P0, _ = M.cape_grid(); gu = np.linalg.norm(np.diff(P0, axis=0), axis=2).mean(0)*(M.CN-1); L = np.linalg.norm(np.diff(P0, axis=1), axis=2).sum(1).mean()      # 段ごとの横の実寸、縦の実寸
    m = np.zeros((h*k, w*k), np.float32); rg = np.random.default_rng(3); row = 0; y = 30.
    while y < L+20:
        v = min(y/L, 1); W_ = np.interp(v, np.linspace(0, 1, M.CM), gu); nx = max(3, int(round(W_/63))); 
        for i in range(-1, nx+1):
            u = (i+.5+.5*(row % 2))/nx+rg.uniform(-.02, .02); yy_ = y+rg.uniform(-7, 7); rot_ = rg.uniform(0, 6.3); R = rg.uniform(16.5, 19.5); sx, sy = w*k/W_, h*k/L; c = A([u*w*k, yy_*sy]); pin = (i+row) % 2 == 0
            def draw(P, wd):      # P: 実寸の点の列。wd: 太さ
                q = P*[sx, sy]+c; T_ = np.gradient(P, axis=0); N_ = np.stack([-T_[:, 1], T_[:, 0]], 1); N_ /= np.linalg.norm(N_, axis=1, keepdims=True)+1e-9; e = N_*(wd/2)[:, None]*[sx, sy]; cv2.fillPoly(m, [np.round(np.r_[q+e, (q-e)[::-1]]*16).astype(np.int32)], 1., cv2.LINE_AA, 4)
            t = np.linspace(0, 1, 26)
            if pin:
                for j in range(9): a = rot_+j*2*np.pi/9+t*1.15; r = R*(.27+.73*t**.8); draw(np.stack([r*np.cos(a), r*np.sin(a)], 1), .7+2.6*np.sin(t*np.pi*.92+.12)**.7)
            else: t = np.linspace(0, 1, 60); a = rot_+t*2*np.pi*1.85; r = R*.92*(.07+.93*t); draw(np.stack([r*np.cos(a), r*np.sin(a)], 1), 1.2+2.3*np.sin(np.clip(t*1.05, 0, 1)*np.pi)**.5)
        y += 57; row += 1
    m = cv2.resize(m, (w, h), interpolation=cv2.INTER_AREA); wear = np.clip(.86+.16*noise(h, w, 3)+.13*noise(h, w, .9), .35, 1); m = np.clip(m, 0, 1)*wear
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); v = yy/h; br = noise(h, w, 9, 60)*.5+noise(h, w, 30, 90)*.5; base = A([62, 92, 62.])*(1+.09*br+.025*weave(h, w))[..., None]; old = np.clip((v-.70+.05*noise(h, w, 20))/.30, 0, 1)[..., None]; base = base*(1-.72*old)+A([52, 78, 84.])*.72*old*(1+.12*br)[..., None]
    c = base*(1-.80*m[..., None])+A([150, 176, 168.])*.80*m[..., None]*(1-.35*old); im = c.reshape(h, w, 3); sh = np.ones((h, w)); sh[on] = np.clip(ao(pos, nor, GC), .6, 1.04); sh = fill(sh[..., None], on)[..., 0]; return im*cv2.GaussianBlur(sh.astype(np.float32), (0, 0), 1.5)[..., None], .9, 0, m*.3+.05*weave(h, w)


NEX = cv2.imread(f'{ROOT}/art/tex/nanashi_extra_color.jpg')
def tile(k, mt, w, h, p):
    """描き起こす絵。(色, 粗さ, 金属, 凹凸)"""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); u, v = xx/w, yy/h; f = lambda c: np.ones((h, w, 1))*A(c, float); nz_ = lambda a=1: noise(h, w, a)
    if mt == 'copy': x0, y0, w0, h0 = p['src']; return cv2.resize(NEX[y0:y0+h0, x0:x0+w0], (w, h), interpolation=cv2.INTER_AREA).astype(float), .8, 0, None
    if mt == 'hair': x0, y0, w0, h0 = [int(v) for v in np.load(f'{WORK}/common.npz')['r_hair']]; return cv2.resize(NEX[y0:y0+h0, x0:x0+w0], (w, h), interpolation=cv2.INTER_CUBIC).astype(float), .5, 0, None
    if mt == 'inner': return f((104, 118, 128))*(1+.03*weave(h, w)+.04*noise(h, w, 9))[..., None], .92, 0, None
    if mt == 'darkhem': return f((30, 32, 33))*(1+.05*nz_())[..., None], .92, 0, None
    if mt == 'gold': fib = np.sin((u*3+v*14)*2*np.pi); return f((62, 110, 142))*(1+.10*fib+.10*nz_())[..., None], .5, .4, fib*.4
    if mt == 'shiro': return f((176, 194, 202))*(1+.03*weave(h, w)+.05*noise(h, w, 8))[..., None], .9, 0, None
    if mt == 'hachi': fo = np.sin(v*6*np.pi+1.4*np.sin(u*7)+.5*noise(h, w, 14, 3)); return f((47, 51, 53))*(1+.16*fo+.05*weave(h, w)+.06*noise(h, w, 20, 2))[..., None], .88, 0, fo*.6
    if mt == 'obi_h': return f((30, 28, 84))*(1+.05*nz_())[..., None], .9, 0, None
    if mt == 'shu_h': return f((26, 30, 88))*(1+.05*nz_())[..., None], .6, 0, None
    if mt in ('cape_h', 'midori'): return f((54, 80, 58))*(1+.07*nz_()+.12*np.sin(u*2*np.pi*2+v*9)*(mt == 'midori'))[..., None], .9, 0, None
    if mt == 'shime':      # 撚り糸の片方が赤、片方が生成り
        a = u % 1; red = np.clip((np.cos((a-.25)*2*np.pi))/.10, -1, 1)*.5+.5; g = np.abs(np.sin(a*2*np.pi))**.6; fib = .55*np.sin((a*26+v*34)*2*np.pi)+.45*noise(h, w, .8, 5); c = A([42, 40, 158.])*red[..., None]+A([172, 192, 200.])*(1-red[..., None]); return c*((.44+.60*g)*(1+.10*fib)*(1+.05*noise(h, w, 12)))[..., None], .82, 0, g+.2*fib
    if mt == 'fusa': fib = noise(h, w, .8, 30)*.6+noise(h, w, 2, 40)*.4; k_ = np.clip((v-.18)/.02, 0, 1); band = .5+.5*np.sin(v*h*.9); return (f((168, 186, 194))*(1.02-.20*v+.15*fib)[..., None])*k_[..., None]+f((150, 170, 180))*(.75+.35*band)[..., None]*(1-k_[..., None]), .88, 0, fib
    if mt == 'kami': e = np.minimum(np.minimum(u, 1-u)*w, np.minimum(v, 1-v)*h); return f((214, 224, 229))*(1+.02*nz_(2)-.10*np.exp(-e/2.5)+.04*(v-.5))[..., None], .8, 0, None
    if mt in ('himo', 'cord', 'kawa', 'kuroh', 'shiroh', 'black'): fib = np.sin((u*2+v*9)*2*np.pi)*.5+.4*noise(h, w, .8, 3); return f(dict(himo=(66, 92, 112), cord=(47, 62, 76), kawa=(36, 46, 60), kuroh=(40, 47, 56), shiroh=(178, 190, 196), black=(47, 62, 76))[mt])*(1+(.12 if mt == 'shiroh' else .22)*fib)[..., None], .85, 0, fib*.5
    if mt == 'himof': fib = noise(h, w, .8, 30); return f((56, 88, 112))*(1.1-.3*v+.16*fib)[..., None], .85, 0, fib
    if mt == 'zori': st = np.sin(u*2*np.pi*46)*.4+.4*np.sin(v*30)+.3*noise(h, w, 1.2); return f((56, 76, 94))*(1+.2*st)[..., None], .9, 0, st
    if mt == 'rope': g = np.abs(np.cos(3*u*np.pi)); fib = noise(h, w, .8, 7); return f((72, 116, 148))*(.34+.76*g**.7+.10*fib)[..., None], .75, 0, fib*.35+g
    if mt == 'gold2': fib = np.sin((u*6+v*2)*2*np.pi)*.6+.4*nz_(); return f((74, 118, 146))*(1+.16*fib)[..., None], .5, .3, fib*.6
    if mt == 'bell':
        el = (v-.5)*np.pi; du = np.abs(((u-.75+.5) % 1)-.5)*2*np.pi*np.cos(el); y_ = np.sin(el); g = 1+.12*noise(h, w, 9)+.05*noise(h, w, 1.5); c = f((72, 128, 158))*(g*(.72+.4*np.clip(y_*.8+.35, 0, 1)))[..., None]; c = c*(1-.18*np.clip(-y_, 0, 1))[..., None]
        belt = np.minimum(np.abs(y_-.13), np.abs(y_+.13)); c *= (1-.62*np.exp(-(belt/.030)**2))[..., None]; c *= (1+.18*(np.abs(y_) < .11))[..., None]; slot = np.minimum(np.hypot(du, y_+.36)-.17, np.maximum(du-.065, np.maximum(y_+.36, -.97-y_))); k_ = np.clip(.5-slot/.03, 0, 1); rim = np.exp(-((slot-.05)/.03)**2)*(slot > 0); c = c*(1+.35*rim)[..., None]; c = c*(1-k_)[..., None]+A([14, 20, 26])*k_[..., None]; return c, .34+.3*k_, .85*(1-k_), -slot.clip(-.05, .1)*2
    if mt.startswith('m_'):
        q = mt[2:]
        if q in ('kin', 'nawa'): return f((66, 124, 166) if q == 'kin' else (70, 116, 148))*(1+.07*nz_(2)+.05*nz_()+(.30*np.abs(np.cos(3*u*np.pi))-.2)*(q == 'nawa'))[..., None], .42 if q == 'kin' else .8, .6, None
        if q == 'ha': return f((112, 172, 198))*(1.02-.42*np.clip(.35-v, 0, 1)-.10*np.clip(v-.8, 0, 1)+.05*nz_(2))[..., None], .5, 0, None
        if q == 'me': r_ = v; return f((84, 164, 200))*(.62+.5*np.clip((r_-.2)/.5, 0, 1)+.03*nz_(2))[..., None], .3, 0, None
        if q == 'kuro': return f((12, 12, 13)), .25, 0, None
        if q == 'kuchi': return f((16, 14, 40))*(1+.05*nz_(2))[..., None], .7, 0, None
        if q == 'shita': return f((52, 44, 112))*(1+.06*nz_(2)-.25*np.exp(-((u % .5-.25)/.02)**2))[..., None], .5, 0, None
        if q == 'himo': fib = np.sin((u*2+v*9)*2*np.pi); return f((84, 112, 134))*(1+.16*fib)[..., None], .85, 0, fib*.4
        if q == 'fusa': return f((90, 118, 138))*(1.05-.25*v+.12*noise(h, w, .8, 20))[..., None], .88, 0, None
    raise KeyError(mt)
def unplace(W):
    q = W-MK.place(A([[0., 0, 0]]))[0]; E = [MK.place(A([e]))[0]-MK.place(A([[0., 0, 0]]))[0] for e in np.eye(3)]; return np.stack([q @ e/(e @ e) for e in E], 1)
_cl = lambda n, a, s: sum(np.sin(n @ A(k_)*s+f_) for k_, f_ in (((.11, .07, .05), 0), ((-.06, .13, .09), 2), ((.21, -.17, .12), 4)))/3*a
def solid(p):
    """場所ごとに塗る絵。(on, 色, 粗さ, 金の濃さ)"""
    mt = p['mat']; on, pos, nor, ex = paint(p); X, Y, Z = pos.T; g = np.zeros(len(pos)); r = np.full(len(pos), .88); sh = ao(pos, nor); up_ = np.clip(.5+.5*nor[:, 2], 0, 1)
    if mt == 'nishiki':
        col = np.tile(A([40, 43, 43.]), (len(pos), 1))*(.86+.26*up_)[:, None]; m, c = motif(p, pos, ex); hs = c*A([.92, 1.02, 1.06]); lum = hs.mean(1); hs = hs*(.62+.38*np.clip(lum/95, .6, 1.35))[:, None]/np.maximum(1, lum/150)[:, None]; hs = np.maximum(hs, A([26, 46, 62.])*.8); col = col*(1-m[:, None])+hs*1.12*m[:, None]; g = m; r = .88-.36*m
        if p['key'] == 'hakama': col = col*(1-.35*np.clip((226-Z)/22, 0, 1))[:, None]
    elif mt == 'kuro': col = np.tile(A([37, 40, 40.]), (len(pos), 1))*(.9+.2*up_)[:, None]
    elif mt == 'dark': col = np.tile(A([48, 51, 53.]), (len(pos), 1))*(.85+.3*up_)[:, None]
    elif mt == 'obi': fo = np.sin(Z*.52+1.2*np.sin(X*.05)+.4*np.sin(X*.13)); col = np.tile(A([42, 40, 122.]), (len(pos), 1))*(.86+.16*fo+.12*up_)[:, None]
    elif mt == 'shu':      # 朱の漆。筋と、縁の擦れ
        a = np.arctan2(np.abs(X)-84, -(Y-22)); u = p['px']; fr = p['key']; hi = np.clip(.75+.45*nor[:, 2]+.25*np.clip(-nor[:, 1], 0, 1)**3, .6, 1.25); col = np.tile(A([36, 40, 150.]), (len(pos), 1))*hi[:, None]*(1+_cl(pos, .07, 1.))[:, None]
        if fr == 'sune': s_ = np.exp(-((np.abs(((a+.12*0)*2.35+100.5) % 1-.5)-.5)/.035)**2)*(Z < 184)*(Z > 82); col = col*(1-.42*s_)[:, None]; st = np.exp(-((((a*2.35+100.5) % 1)-.5)**2/.0012+(((Z-88) % 30)-15)**2/2.2)); col = col*(1-.7*st)[:, None]
        wear = np.clip((_cl(pos, 1., 3.1)-.62)*2.2, 0, 1)*np.exp(-np.minimum(np.abs(Z-190), np.abs(Z-77))/16); col = col*(1-wear[:, None])+A([40, 46, 62.])*wear[:, None]; r = np.full(len(pos), .38)+.3*wear; sh = np.maximum(sh, .72)
    elif mt == 'm_aka':
        q = unplace(pos); x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]; S0 = 1.7; hi = .70+.34*up_+.28*np.clip(nor[:, 2]*.7+nor @ MK_F*.5, 0, 1)**6; col = np.tile(A([34, 36, 156.]), (len(pos), 1))*hi[:, None]*(1+_cl(pos, .06, 2.))[:, None]
        inside = np.clip((1-((x/64)**2+((y+8)/64)**2+((z-78)/43)**2))*3+.35, 0, 1)*np.clip((y+44)/18, 0, 1); col = col*(1-inside[:, None])+A([20, 16, 50.])*inside[:, None]; ey = np.exp(-(((x-42)/23)**2+((z-164)/17)**2)**2)*(y < 20); col = col*(1-.62*ey)[:, None]; ns = np.exp(-(((x-25)/7)**2+((z-128)/5)**2)); col = col*(1-.75*ns*(y < -40))[:, None]
        for z0, dz, w_ in ((230, 5, 60), (219, 9, 54), (206, 13, 40)): col = col*(1-.42*np.exp(-((z-z0+dz*np.cos(x/w_*3))/1.9)**2)*(x < w_)*(y < 14))[:, None]
        r = np.full(len(pos), .34)+.4*inside; sh = np.maximum(sh, .55)
    elif mt == 'm_mimi': b = np.clip((-nor[:, 2]*.9-.15+.4*np.clip(nor @ MK_F, 0, 1))*4, 0, 1); col = A([36, 37, 38.])*(.8+.5*up_)[:, None]*(1-b[:, None])+A([32, 32, 118.])*b[:, None]; r = np.full(len(pos), .45); sh = np.maximum(sh, .7)
    elif mt == 'tabi':
        col = np.tile(A([50, 53, 55.]), (len(pos), 1)); d_ = np.c_[np.abs(X), pos[:, 1:]]-NS.FO; q_ = d_ @ NS.FD; t_ = d_ @ NS.FT; du = np.clip((40-Z)/40, 0, 1); mud = np.clip(du*.22+.12*np.clip((q_-95)/40, 0, 1)+_cl(pos, .2, 1.), 0, .5); col = col+(A([58, 74, 88])-col)*mud[:, None]*.7; col *= (1-.6*np.exp(-((t_+7+.05*(q_-110))/1.5)**2)*(q_ > 104)-.28*np.exp(-((t_-1.5)/.7)**2)*(q_ > 62)*(q_ < 104))[:, None]
    else: raise KeyError(mt)
    return on, col*sh[:, None], r, g
MK_F = M.nz(MK.place(A([[0, -1., 0]]))[0]-MK.place(A([[0., 0, 0]]))[0])
SOLID = ('nishiki', 'kuro', 'dark', 'obi', 'shu', 'm_aka', 'm_mimi', 'tabi')
for tex in ('body', 'extra'):
    ps, at = out[tex]; C, R_, Hg, On = np.zeros((T, T, 3)), np.full((T, T), .85), np.zeros((T, T)), np.zeros((T, T), bool); done = set()
    for p in ps:
        if p['key'] in done: continue
        done.add(p['key']); x, y, w, h = at[p['key']]; mt = p['mat']; sl = np.s_[y-2:y+h+2, x-2:x+w+2]; pad = lambda q: np.pad(q, ((2, 2), (2, 2))+((0, 0),)*(q.ndim-2), mode='edge')
        if mt in SOLID:
            on, col, ro, gd = solid(p); im = np.zeros((h, w, 5)); im[on] = np.c_[col, ro, gd]; im = fill(im, on); g = im[..., 4]; we = weave(h, w); soft = mt in ('nishiki', 'kuro', 'dark', 'obi', 'tabi'); th = noise(h, w, .8, 2.4); c = im[..., :3]*(1+(.05 if soft else .008)*we+.09*g*th)[..., None]; r = im[..., 3]; hg = (.05*we*(1-g) if soft else 0*we)+g*.34+.06*g*th
        elif mt == 'cape': on, pos, nor, _ = paint(next(q for q in ps if q['name'] == 'cape')); c, r, _, hg = karakusa(p, w, h, on, pos, nor); hg = hg*.6
        else: c, r, _, hg = tile(p['key'], mt, w, h, p); hg = np.zeros((h, w)) if hg is None else hg*.10
        full = lambda q: np.broadcast_to(np.asarray(q, float), (h, w)); C[sl] = pad(np.clip(c, 0, 255)); R_[sl] = pad(full(r)); Hg[sl] = pad(full(hg)); On[sl] = True
    C = fill(C, On); gx, gy = cv2.Sobel(Hg.astype(np.float32), cv2.CV_32F, 1, 0)/8, cv2.Sobel(Hg.astype(np.float32), cv2.CV_32F, 0, 1)/8; e = ndi.binary_erosion(On, iterations=2); gx[~e] = gy[~e] = 0; nm = np.stack([-gx*9, gy*9, np.ones_like(gx)], 2); nm = nm/np.linalg.norm(nm, axis=2, keepdims=True)*.5+.5
    t = f'{ROOT}/art/tex/shogatsu_{tex}_'; cv2.imwrite(t+'color.jpg', C.astype(np.uint8), [1, 95]); cv2.imwrite(t+'normal.png', (nm[..., ::-1]*255).astype(np.uint8)); cv2.imwrite(t+'rough.png', (np.clip(R_, 0, 1)*255).astype(np.uint8)); print(tex, sum(len(p['F']) for p in ps))
np.savez(f'{WORK}/shogatsu_parts.npz', src=np.concatenate([p['src'] if isinstance(p.get('src'), np.ndarray) else p['V'] for p in P]), V=VV, F=FF, N=np.concatenate([p['N'] for p in P]), uv=np.concatenate([p['px']/T for p in P]), part=np.concatenate([np.full(len(p['V']), i) for i, p in enumerate(P)]), fpart=own, names=[p['name'] for p in P], w=[p['w'] for p in P], tex=[p['tex'] for p in P], mat=[p['mat'] for p in P], right=[bool(p.get('right')) for p in P])
from collections import Counter
cn = Counter(); [cn.update({p['name']: len(p['F'])}) for p in P]; print(len(FF), cn.most_common(22))
