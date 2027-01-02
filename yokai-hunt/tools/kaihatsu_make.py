"""開発者：頭・手・着物・髪をまとめて絵を描く。 → art/tex/kaihatsu_{body,extra,hair}_*, $WORK/kaihatsu_parts.npz
布は設定画の織り目の見本に、立ち姿の絵の陰影（輪郭線を除いた物）を重ねる"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import cv2, body_base as B, kaihatsu_head as KH, kaihatsu_shape as M
from sculpt import raster, normals, ndi
from scipy.spatial import cKDTree
from scipy.ndimage import map_coordinates as mc
WORK = os.environ['WORK']; A = np.array; T = 2048; ss = M.ss; nz = M.nz; K = M.K; rng = np.random.default_rng(11); RAW = f'{ROOT}/art/raw/'
DEC = dict(torso=4400, torso_in=700, sleeve=2300, sleeve_in=520, skirt=4600, skirt_in=900, tabi=1100, obi=1300, geta=300)


def simplify(p, n, smart=False):
    V, F, U, S0 = p['V'], p['F'], p['UV'], p['src']; _, i, inv = np.unique(np.round(V, 3), axis=0, return_index=True, return_inverse=True); f = inv.ravel()[F]; ok = (f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 2] != f[:, 0]); F, f = F[ok], f[ok]
    o = mesh('x', V[i], f.tolist(), [[tuple(U[a]) for a in t] for t in F] if not smart else None); me = o.data; md = o.modifiers.new('d', 'DECIMATE'); md.ratio = min(1, n/len(f)); bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.modifier_apply(modifier='d')
    if smart: bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=np.radians(66), island_margin=.01); bpy.ops.object.mode_set(mode='OBJECT')
    me.calc_loop_triangles(); co = A([v.co for v in me.vertices]); tl = A([t.loops for t in me.loop_triangles]); lv = A([l.vertex_index for l in me.loops]); uv = A([d.uv for d in me.uv_layers[0].data]); _, i, inv = np.unique(np.c_[lv, np.round(uv*4000)], axis=0, return_index=True, return_inverse=True); V1 = co[lv[i]]
    d, j = cKDTree(V).query(V1, k=4); w = 1/(d+.01)**2; p.update(V=V1, UV=uv[i], F=inv.ravel()[tl], src=(S0[j]*w[..., None]).sum(1)/w.sum(1)[:, None]); bpy.data.objects.remove(o)


reset(); P = M.everything(); by = {}
for p in P:
    n = p['name'].replace('_R', '')
    if n in DEC:
        if p.get('right'): q = by[n]; p.update(V=q['V']*[-1, 1, 1], src=q['src']*[-1, 1, 1], F=q['F'][:, ::-1], UV=q['UV'].copy())
        else: simplify(p, DEC[n], n == 'tabi'); by[n] = p
    p['tex'] = 'body' if p['mat'] in ('kon', 'obi', 'uchi') else 'extra'
SZ = dict(torso=(900, 420), sleeve=(560, 500), skirt=(940, 620), obi=(880, 92), eri_L=(74, 420), eri_R=(74, 330), uchi_L=(40, 200), uchi_R=(40, 200), yoke=(300, 40), musubi_a=(140, 96), musubi_b=(140, 96), musubi_c=(140, 90), tare=(60, 70), tabi=(330, 330), geta=(300, 150), ha0=(120, 60), ha1=(120, 60), hanao=(40, 110))
for p in P: p['wh'] = SZ.get(p['name'][:-2] if p.get('right') else p['name'], (40, 40)); p['base'] = p['name'][:-2] if p.get('right') else p['name']; p['key'] = p['base'] if p['mat'] not in ('inner', 'hem') else p['mat']

# ---------------------------------------------------------------- 肌
X0, FQ, _ = KH.head(); BP, _, uv0, UV0, *_ = B.load(); X = KH.Hair().sink(X0); so = KH.soft(X); h = KH.Hair(); face = KH.Face()
SK = nz(A([0., 0, 0])+1)*0
def corner(F4, name, box, mat, wh, V=None, w='head'):
    """四角の網を、角ごとの絵の座標で切り分ける"""
    f = FQ[F4]; u = UV0[F4]; key = np.stack([f, u], -1).reshape(-1, 2); k, inv = np.unique(key, axis=0, return_inverse=True); g = inv.ravel().reshape(-1, 4); U = uv0[k[:, 1]]; U = (np.c_[U[:, 0], 1-U[:, 1]]-[box[0], box[2]])/[box[1]-box[0], box[3]-box[2]]
    V_ = X[k[:, 0]]; return dict(name=name, V=V_, F=np.r_[g[:, [0, 1, 2]], g[:, [0, 2, 3]]], UV=U, src=V_, mat=mat, w=w, wh=wh, key=name, tex='extra', so=so[k[:, 0]], bi=k[:, 0])
zc, xc, U_ = X[FQ][:, :, 2], np.abs(X[FQ][:, :, 0]), uv0[UV0]; um = U_.mean(1); isl = (um[:, 0] > .62) & (um[:, 1] > .14) & (zc.min(1) > 690); C_ = X[FQ].mean(1); d_ = C_-KH.C0; r_ = np.linalg.norm(d_, axis=1); d_ /= r_[:, None]; hid = (h.alpha(C_, d_) > .97) & (C_[:, 2] > 850) & (C_[:, 1] > -60)      # 髪の下で見えない所は捨てる
P.append(corner(isl & ~hid, 'head', (.638, .997, .178, .856), 'head', (1000, 1888)))
nk = (um[:, 0] < .6) & (um[:, 1] > .86) & (zc.min(1) > 640) & (xc.max(1) < 60) & ((C_[:, 1] < 8) | (C_[:, 2] > 735)); P.append(corner(nk, 'neck', (.24, .53, .02, .24), 'head', (420, 320)))
for i, (v, q) in enumerate(KH.eyes(X, FQ)): u = (v[:, [0, 2]]-v[:, [0, 2]].min(0))/np.ptp(v[:, [0, 2]], axis=0); P.append(dict(name=f'eye{i}', key=f'eye{i}', V=v, F=np.r_[q[:, [0, 1, 2]], q[:, [0, 2, 3]]], UV=u, src=v, so=np.tile([0, -1., 0], (len(v), 1)), mat='head', w='head', wh=(150, 70), tex='extra'))
k = np.load(WORK+'/common.npz'); V, F, N = k['skV'].copy(), k['skF'], k['skN']
for sg in (1, -1):      # 袖の中の腕は、奥へ行くほど細く。曲げた肘から肌がのぞかない
    q = V[:, 0]*sg > 106; t = np.clip((V[q, 2]-440)/125, 0, 1); ax = np.c_[sg*(148-13*t), 30+8*t]; V[q, :2] = ax+(V[q, :2]-ax)*(1-.55*np.clip((V[q, 2]-490)/50, 0, 1))[:, None]
c = V[F]; F = F[(np.abs(c[..., 0]).min(1) > 106) & (c[..., 2].max(1) < 575)]; u, inv = np.unique(F, return_inverse=True); r = k['r_skin']; ha = k['skuv'][u]*T; b0, b1 = ha.min(0)-3, ha.max(0)+3; P.append(dict(name='hand', key='hand', V=V[u], F=inv.reshape(F.shape), UV=(ha-b0)/(b1-b0), src=V[u], N0=N[u], bi=k['bi'][u], mat='hand', w='hand', wh=tuple(((b1-b0)*.9).astype(int)), tex='extra', box=(b0, b1)))
# 襟の内の胸元は、布より外へ出さない
for p in P:
    if p['name'] in ('head', 'neck'): V = p['V'].copy(); m = (V[:, 2] < 744) & (V[:, 1] < 30); q = M.nod(V); lim = M.tsurf(np.clip(V[:, 0], -70, 70), np.maximum(V[:, 2], 474))+5; q[m, 1] = np.maximum(q[m, 1], lim[m]); p['V'] = q
    elif p['name'][:3] == 'eye': p['V'] = M.nod(p['V'])
for p in P:      # 同じ向き（外向き）か確かめる
    if p['name'] in ('head', 'neck'): n = np.cross(p['V'][p['F'][:, 1]]-p['V'][p['F'][:, 0]], p['V'][p['F'][:, 2]]-p['V'][p['F'][:, 0]]); c = p['V'][p['F']].mean(1)-[0, 10, 800]; p['F'] = p['F'] if (n*c*[1, 1, 0]).sum() > 0 else p['F'][:, ::-1]
    if p['name'][:3] == 'eye': n = np.cross(p['V'][p['F'][:, 1]]-p['V'][p['F'][:, 0]], p['V'][p['F'][:, 2]]-p['V'][p['F'][:, 0]]).sum(0); p['F'] = p['F'] if n[1] < 0 else p['F'][:, ::-1]


def pack(ps):
    keys = {}; [keys.setdefault(p['key'], p['wh']) for p in ps]; ks = sorted(keys, key=lambda k: (k != 'head', -keys[k][1]))
    def tr(s):
        at, sky = {}, [(0, 0, T)]      # 地平線へ詰める
        for k in ks:
            w_, h_ = [max(8, int(v*s))+4 for v in keys[k]]; best = None
            for i in range(len(sky)):
                x = sky[i][0]
                if x+w_ > T: break
                y = max(q[1] for q in sky if q[0] < x+w_ and q[0]+q[2] > x)
                if y+h_ <= T and (best is None or y < best[1]): best = (x, y)
            if best is None: return None
            x, y = best; at[k] = (x+2, y+2, w_-4, h_-4); new = []
            for a, b, c in sky:
                if a < x: new.append((a, b, min(c, x-a)))
                if a+c > x+w_: e = max(a, x+w_); new.append((e, b, a+c-e))
            sky = sorted([q for q in new if q[2] > 0]+[(x, y+h_, w_)])
        return at
    lo, hi = .1, 4
    for _ in range(24): m = (lo+hi)/2; lo, hi = (m, hi) if tr(m) else (lo, m)
    print('絵の倍率', round(lo, 2)); return tr(lo), lo


def weld(V, F):
    N0 = normals(V, F.astype(np.int32)); _, iv = np.unique(np.round(V, 2), axis=0, return_inverse=True); iv = iv.ravel(); fn = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]); S = np.zeros((iv.max()+1, 3)); [np.add.at(S, iv[F[:, j]], fn) for j in range(3)]; N = nz(S[iv]); N0 = nz(N0); b = (N*N0).sum(1) < .45; N[b] = N0[b]; return N
for p in P: p['N'] = p['N0'] if 'N0' in p else weld(p['V'], p['F']); p['NS'] = weld(p['src'], p['F']) if p['name'].startswith('sleeve') else p['N']

# ---------------------------------------------------------------- 設定画の布の陰影
SH = cv2.imread(RAW+'kaihatsu_sheet.jpg').astype(np.float32); L = SH.max(2); blue = (SH[..., 0] > SH[..., 2]+7) & (L < 150); bg = SH.min(2) > 175
def shade(ok, blur=1.6):
    ok = cv2.erode(ok.astype(np.uint8), np.ones((3, 3))).astype(bool) & (L > 44); q = KH.fill(np.repeat(L[..., None], 3, 2).astype(np.float32), ok.astype(np.float32))[..., 0]; return cv2.GaussianBlur(q, (0, 0), blur)
SB = shade(blue); SO = shade(~blue & ~bg & (L < 100) & (np.mgrid[0:SH.shape[0], 0:SH.shape[1]][0] > 335) & (np.mgrid[0:SH.shape[0], 0:SH.shape[1]][0] < 392))
m_ = blue & (L > 44); MB = SH[m_].mean(0); LB = np.median(SB[m_]); PARTS_ = cv2.imread(RAW+'kaihatsu_parts.jpg').astype(np.float32)
def swatch(x0): q = PARTS_[326:529, x0:x0+204]; q = q/cv2.GaussianBlur(q, (0, 0), 6); q = np.hstack([q, q[:, ::-1]]); return np.vstack([q, q[::-1]])
WK, WO = swatch(509), swatch(758); print('布の色', MB.round(), LB)
def look(S, p, n, side=True):
    """体の点 → 絵の明るさ。正面・後ろ・横を向きで混ぜる"""
    x, y, z = p.T; v = M.GY-z/K; f = mc(S, [v, M.CX+x/K], order=1); b = mc(S, [v, M.BX-x/K], order=1); s = mc(S, [v, M.SX+y/K], order=1); g = np.degrees(np.arctan2(np.abs(n[:, 0]), -n[:, 1])); wf = 1-ss(g, 52, 78); wb = ss(g, 102, 128); ws = (1-wf-wb)*side; t = wf+wb+ws; fb = np.where(g < 90, f, b); return np.where(t > .02, (f*wf+b*wb+s*ws)/np.maximum(t, .02), fb)*np.clip(t*2, 0, 1)+fb*(1-np.clip(t*2, 0, 1))


out = {}
for tex in ('body', 'extra'):
    ps = [p for p in P if p['tex'] == tex]; at, sc = pack(ps)
    for p in ps: x, y, w, h_ = at[p['key']]; p['px'] = np.c_[x+.5+np.clip(p['UV'][:, 0], 0, 1)*(w-1), y+.5+np.clip(p['UV'][:, 1], 0, 1)*(h_-1)]
    out[tex] = ps, at, sc
def fill(im, on): return im[tuple(ndi.distance_transform_edt(~on, return_distances=False, return_indices=True))]
def noise(h, w, a, b=None): q = cv2.GaussianBlur(rng.normal(0, 1, (h, w)).astype(np.float32), (0, 0), a, sigmaY=b or a); return (q-q.mean())/q.std()
VV = np.concatenate([p['V'] for p in P]); off = np.cumsum([0]+[len(p['V']) for p in P]); FF = np.concatenate([p['F']+o for p, o in zip(P, off)]).astype(np.int32); own = np.concatenate([np.full(len(p['F']), i) for i, p in enumerate(P)])
_lo = VV.min(0)-30; g_ = np.zeros(np.ceil((VV.max(0)+30-_lo)/4).astype(int), np.float32); _c = VV[FF].mean(1); _a = np.linalg.norm(np.cross(VV[FF[:, 1]]-VV[FF[:, 0]], VV[FF[:, 2]]-VV[FF[:, 0]]), axis=1)/2; np.add.at(g_, tuple(((_c-_lo)/4).astype(int).T), np.minimum(_a, 60)); g_ = np.minimum(g_/16, 1.6); G1, G2 = ndi.gaussian_filter(g_, 1.6), ndi.gaussian_filter(g_, 4.)
def ao(p, n): f = lambda g, d: mc(g, ((p+n*d-_lo)/4).T, order=1); return np.clip(1.05-.8*np.clip(f(G1, 9)-.10, 0, 1)-.6*np.clip(f(G2, 22)-.09, 0, 1), .55, 1.03)
line = lambda d, w: np.exp(-(d/w)**2)
SKIN = None
def paint(p, at):
    global SKIN
    x, y, w, h_ = at[p['key']]; mt, n = p['mat'], p.get('base', p['name']); at_ = np.c_[p['V'], p['N'], p['src'], p.get('so', p['NS'])]; dz = p['src'][:, 1].astype(float) if n == 'head' else np.zeros(len(p['V'])); _, a, fi = raster((p['px']-[x, y]).astype(float), dz, p['F'].astype(np.int32), at_.astype(float), w, h_); on = fi >= 0; a = a[on]; V, N, S, D = a[:, :3], nz(a[:, 3:6]), a[:, 6:9], nz(a[:, 9:12]); C = np.zeros((h_, w, 3)); H = np.zeros((h_, w), np.float32); R = np.full((h_, w), .9); yy, xx = np.mgrid[0:h_, 0:w]
    if mt in ('kon', 'uchi', 'obi'):
        sw = WO if mt == 'obi' else WK; s = look(SO, V, N)/np.median(SO[345:385, 200:320]) if mt == 'obi' else look(SB, S, D, n in ('sleeve', 'skirt'))/LB
        if n.startswith('eri'): s = s*.9+.1
        s = np.clip(s, .4, 1.6)**1.2*np.clip(ao(V, N), .72, 1.02)
        if n == 'skirt': s *= 1-.55*line(S[:, 0]+9, 1.1)*(D[:, 1] < -.3)-.45*line(S[:, 0], 1.1)*(D[:, 1] > .3)-.5*line(S[:, 0]+78, 1.4)*(D[:, 1] < 0)
        if n == 'torso': s *= 1-.45*line(S[:, 0], 1.1)*(D[:, 1] > .3)
        sm = np.zeros((h_, w)); sm[on] = s; sm = fill(sm, on)
        if n == 'sleeve': q = np.clip((xx*0+yy)/h_, 0, 1); sm *= 1-.22*line(q-.34, .0025)-.35*line(q-.975, .003)
        if n[:3] == 'eri' or n[:4] == 'uchi': u = xx/w; sm *= .80+.20*np.clip(np.minimum(np.abs((u*2) % 1), 1-np.abs((u*2) % 1))*14, 0, 1)
        k = 1.32/(out[p['tex']][2]*1.02); i, j = (yy*k).astype(np.float32), (xx*k).astype(np.float32); W_ = np.stack([mc(sw[..., c], [i % (sw.shape[0]-1), j % (sw.shape[1]-1)], order=1) for c in range(3)], 2); base = A([64, 66, 74.])*.86 if mt == 'obi' else MB*(.52 if mt == 'uchi' else 1.); base = base.mean()*.1+base*.86; C = base*sm[..., None]*W_**1.15; H = (W_.mean(2)-1)*2.6+(cv2.GaussianBlur(sm.astype(np.float32), (0, 0), 3)-1)*7; R[:] = .93
    elif mt == 'head':
        c = face(S, D)*0+[38, 42, 72] if n == 'eye2' else face(S, D); d = S-KH.C0; d /= np.linalg.norm(d, axis=1, keepdims=True)+1e-9; kk = np.clip(h.alpha(S, d), 0, 1)*((np.abs(S[:, 0]) < 40) | (S[:, 2] > 835))*(S[:, 2] > 778); kk = np.maximum(kk, KH.under(h, S))[:, None]*(n == 'head'); c = c*(1-kk)+h.color(S, d)*kk; nk_ = ss(-S[:, 2], -758, -722)[:, None]
        if n == 'head': m = (np.abs(S[:, 0]) < 30) & (S[:, 1] < -50) & (S[:, 2] > 770) & (S[:, 2] < 790); SKIN = np.median(c[m], 0)
        c = c*(1-nk_)+SKIN*.86*nk_; c = c*np.where(S[:, 2] < 762, np.clip(ao(V, N), .7, 1), 1)[:, None]*(.93 if n[:3] == 'eye' else 1); C[on] = c; C = fill(C, on); q = C.mean(2).astype(np.float32); H = (cv2.GaussianBlur(q, (0, 0), 1)-cv2.GaussianBlur(q, (0, 0), 5))*.006; R[:] = .66
        if n[:3] == 'eye': H *= 0; R[:] = .25
    elif mt == 'hand':
        b0, b1 = p['box']; im = cv2.imread(f'{ROOT}/art/tex/nanashi_extra_color.jpg').astype(np.float32); q = im[int(b0[1]):int(b1[1])+1, int(b0[0]):int(b1[0])+1]; q = cv2.resize(q, (w, h_), interpolation=cv2.INTER_AREA); q = q/np.median(q[on], 0); C = SKIN*.95*np.clip(q, .3, 1.5)**.9; C = fill(C, cv2.erode(on.astype(np.uint8), np.ones((3, 3))).astype(bool)); q = C.mean(2).astype(np.float32); H = (q-cv2.GaussianBlur(q, (0, 0), 5))*.03; R[:] = .68
    elif mt in ('tabi', 'hanao'):
        s = np.zeros((h_, w)); q_ = (np.c_[np.abs(S[:, 0])+9, S[:, 1:]]-M.NS.FO); t_, f_ = q_ @ M.NS.FT, q_ @ M.NS.FD; e = np.clip(ao(V, N), .55, 1)*(.8+.35*np.clip(N[:, 2], 0, 1)); e *= (1-.5*line(t_-1.5, .8)*(f_ > 55)*(f_ < 104)) if mt == 'tabi' else 1; s[on] = e; s = fill(s, on); fo = noise(h_, w, 9, 5); C = (A([64, 48, 40.]) if mt == 'tabi' else A([50, 42, 40.]))*(s*(1+.09*fo+.04*noise(h_, w, .8)))[..., None]; H = fo*.6+.12*noise(h_, w, .8); R[:] = .92
    elif mt == 'ki':
        gr = noise(h_, w, 40, 1.1)*.6+noise(h_, w, 90, 3)*.7; s = np.ones((h_, w)); s[on] = np.clip(ao(V, N), .6, 1)*(1-.12*(V[:, 2] < 6)); s = fill(s, on); C = A([112, 160, 196.])*(s*(1+.075*gr))[..., None]; H = gr*.25; R[:] = .7
    else: C[:] = MB*(.42 if mt == 'inner' else .8); C *= (1+.05*noise(h_, w, .8))[..., None]
    if mt not in ('inner', 'hem', 'kon', 'uchi', 'obi', 'ki', 'tabi', 'hanao', 'hand'): R = np.where(on, R, .8)
    return np.clip(C, 0, 255), R, H


for tex in ('body', 'extra'):
    ps, at, _ = out[tex]; C, R_, Hg, On = np.zeros((T, T, 3)), np.full((T, T), .9), np.zeros((T, T), np.float32), np.zeros((T, T), bool); done = set()
    for p in ps:
        if p['key'] in done: continue
        done.add(p['key']); x, y, w, h_ = at[p['key']]; c, r, hg = paint(p, at); sl = np.s_[y-2:y+h_+2, x-2:x+w+2]; pad = lambda q: np.pad(q, ((2, 2), (2, 2))+((0, 0),)*(q.ndim-2), mode='edge'); C[sl], R_[sl], Hg[sl], On[sl] = pad(c), pad(r), pad(hg), True
    C = fill(C, On); gx, gy = cv2.Sobel(Hg, cv2.CV_32F, 1, 0)/8, cv2.Sobel(Hg, cv2.CV_32F, 0, 1)/8; e = ndi.binary_erosion(On, iterations=2); gx[~e] = gy[~e] = 0; nm = np.stack([-gx*3, gy*3, np.ones_like(gx)], 2); nm = nz(nm)*.5+.5; t = f'{ROOT}/art/tex/kaihatsu_{tex}_'; cv2.imwrite(t+'color.jpg', C.astype(np.uint8), [1, 95]); cv2.imwrite(t+'normal.png', (nm[..., ::-1]*255).astype(np.uint8)); cv2.imwrite(t+'rough.png', (np.clip(R_, 0, 1)*255).astype(np.uint8))

# ---------------------------------------------------------------- 髪。面の格子をそのまま絵にし、毛先は透かす
V, F, PS, DS, HN = KH.cap(h, X); nb, nq = 120, 54; HW, HH = 1024, 1024; h1 = 900; im = np.zeros((HH, HW, 4)); g = lambda Q: Q[:-1].reshape(nb+1, nq, 3); i, j = np.meshgrid(np.linspace(0, nb, HW), np.linspace(0, nq-1, h1)); smp = lambda Q: np.stack([mc(Q[..., c], [i.ravel(), j.ravel()], order=1) for c in range(3)], 1)
ps_, ds_, hn_ = smp(g(PS)), smp(g(DS)), smp(g(HN)); ds_ /= np.linalg.norm(ds_, axis=1, keepdims=True); hn_ = nz(hn_); a = np.clip((h.alpha(ps_, ds_, hn_)-.3)/.4, 0, 1)*ss(ps_[:, 2], 762, 770); im[:h1, :, :3] = h.color(ps_, ds_, hn_).reshape(h1, HW, 3)*.98; im[:h1, :, 3] = a.reshape(h1, HW)
gi, gj = np.meshgrid(np.arange(nb+1), np.arange(nq), indexing='ij'); U = np.stack([(gi/nb*(HW-1)+.5)/HW, (gj/(nq-1)*(h1-1)+.5)/HH], -1).reshape(-1, 2); top = len(V)-1; m = (F == top).any(1); Ft = F[m]; F = F[~m]; o = len(V)-1; Vh, Uh, Fh = [V[:-1]], [U], [F]
tv = np.repeat(V[top][None], len(Ft), 0); ab = A([[q for q in f if q != top] for f in Ft]); tu = np.c_[U[ab].mean(1)[:, 0], np.full(len(Ft), .5/HH)]; Ft = Ft.copy(); Ft[Ft == top] = o+np.arange(len(Ft)); Vh.append(tv); Uh.append(tu); Fh.append(Ft); o += len(Ft); fr = F[V[F][:, :, 1].min(1) < -34]; Fh.append(fr[:, ::-1])
Nh = [np.r_[HN[:-1], np.tile([0, 0, 1.], (len(tv), 1))]]
for q, (v, f) in enumerate(KH.strays(h)+[h.rim]):
    x0, y0, w, hh = (q % 10)*102+4, h1+6+(q//10)*58, 94, 50; d = v-KH.C0; d /= np.linalg.norm(d, axis=1, keepdims=True); st = q < 18; c = h.color(KH.C0+d*h.rad(d)[:, None], d, d)*(1 if st else .8)
    from scipy.spatial import cKDTree as KT
    ax = v[:, 2] if not st else np.linalg.norm(v-v[0], axis=1); t = np.argsort(np.argsort(ax))/(len(v)-1); th = np.arctan2(*(v-v.mean(0))[:, :2].T)/np.pi*.5+.5; u = np.stack([t, th], 1); cc = np.stack([np.interp(np.linspace(0, 1, w), np.sort(t), np.clip(ndi.gaussian_filter1d(c[np.argsort(t), e], 3), 6, 90)) for e in range(3)], 1); st_ = cv2.GaussianBlur(rng.normal(0, 1, (hh, w)).astype(np.float32), (0, 0), 9, sigmaY=1.); st_ = st_/st_.std()*(.16 if st else .4)+(1 if st else 1.25); im[y0-3:y0+hh+3, x0-3:x0+w+3, :3] = np.pad(cc[None]*st_[..., None], ((3, 3), (3, 3), (0, 0)), mode='edge'); im[y0-3:y0+hh+3, x0-3:x0+w+3, 3] = 1; Vh.append(v); Uh.append((A([x0, y0])+.5+u*[w-1, hh-1])/[HW, HH]); Fh.append(f+o); Nh.append(weld(v, f) if st else nz(v-KH.C0)); o += len(v)
Vh, Uh, Fh, Nh = map(np.concatenate, (Vh, Uh, Fh, Nh)); im[..., :3] = np.clip(im[..., :3], 0, 255); L_ = im[..., :3].mean(2).astype(np.float32); H = (cv2.GaussianBlur(L_, (0, 0), .8)-cv2.GaussianBlur(L_, (0, 0), 6))*.05; gx, gy = cv2.Sobel(H, cv2.CV_32F, 1, 0)/8, cv2.Sobel(H, cv2.CV_32F, 0, 1)/8; nm = nz(np.stack([-gx*3, gy*3, np.ones_like(gx)], 2))*.5+.5
t = f'{ROOT}/art/tex/kaihatsu_hair_'; cv2.imwrite(t+'color.png', np.dstack([im[..., :3], im[..., 3]*255]).astype(np.uint8)); cv2.imwrite(t+'normal.png', (nm[..., ::-1]*255).astype(np.uint8)); cv2.imwrite(t+'rough.png', np.full((HH, HW), 150, np.uint8))
u, inv = np.unique(Fh, return_inverse=True); Vh, Uh, Nh, Fh = Vh[u], Uh[u], Nh[u], inv.reshape(-1, 3); P.append(dict(name='hair', V=M.nod(Vh), F=Fh, UV=Uh, px=Uh*T, N=Nh, src=Vh, w='head', tex='hair', mat='hair'))
off = np.cumsum([0]+[len(p['V']) for p in P]); cat = lambda k: np.concatenate([p[k] for p in P]); np.savez(f'{WORK}/kaihatsu_parts.npz', V=cat('V'), F=np.concatenate([p['F']+o for p, o in zip(P, off)]).astype(np.int32), N=cat('N'), uv=cat('px')/T, src=cat('src'), bi=np.concatenate([p['bi'] if 'bi' in p else np.full(len(p['V']), -1) for p in P]), part=np.concatenate([np.full(len(p['V']), i) for i, p in enumerate(P)]), fpart=np.concatenate([np.full(len(p['F']), i) for i, p in enumerate(P)]), names=[p['name'] for p in P], w=[p['w'] for p in P], tex=[p['tex'] for p in P], mat=[p['mat'] for p in P])
print({p['name']: len(p['F']) for p in P}, sum(len(p['F']) for p in P))
