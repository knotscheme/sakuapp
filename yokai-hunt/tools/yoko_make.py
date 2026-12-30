"""陽子の絵。顔と手（face）／髪と組紐（extra）／透ける毛束（hair）／服（body）の四組に分けて描く。
→ art/tex/yoko_{face,extra,hair,body}_{color,normal,rough}.*, $WORK/yoko_parts.npz"""
import os, sys, pickle; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, cv2, yoko_sk as Y, body_base as B, yoko_shape as M, yoko_face as YF, yoko_head as H
from sculpt import raster, normals
from scipy import ndimage as ndi
from scipy.ndimage import map_coordinates as mc
A = np.array; ss = M.ss; nz = M.nz; K, Q = Y.K, Y.Q; WORK = os.environ['WORK']; ROOT = B.ROOT; T = 2048; rng = np.random.default_rng(5); RAW = ROOT+'/art/raw/'
HEAD = cv2.imread(RAW+'yoko_head.jpg').astype(np.float32); SHT = cv2.imread(RAW+'yoko_sheet.jpg').astype(np.float32); ONLY = os.environ.get('ONLY', '').split(',') if os.environ.get('ONLY') else None


def crease(V, F, deg=52):
    """なめらかな面の向き。同じ場所の点は合わせるが、折り目では分ける"""
    fn = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]); n0 = np.zeros_like(V); [np.add.at(n0, F[:, j], fn) for j in range(3)]; u = nz(n0); _, iv = np.unique(np.round(V, 2), axis=0, return_inverse=True); iv = iv.ravel(); o = np.argsort(iv); st = np.r_[0, np.flatnonzero(np.diff(iv[o]))+1, len(o)]; N = n0.copy()
    for a, b in zip(st[:-1], st[1:]):
        if b-a > 1: g = o[a:b]; k = (u[g] @ u[g].T) > np.cos(np.radians(deg)); N[g] = k @ n0[g]
    return nz(N)


def pack(ps):
    keys = {}; [keys.setdefault(p['key'], p['wh']) for p in ps]; ks = sorted(keys, key=lambda k: -keys[k][1])
    def tr(s):
        at, sky = {}, [(0, 0, T)]
        for k in ks:
            w_, h_ = [max(8, int(v*s))+6 for v in keys[k]]; best = None
            for i in range(len(sky)):
                x = sky[i][0]
                if x+w_ > T: break
                y = max(q[1] for q in sky if q[0] < x+w_ and q[0]+q[2] > x)
                if y+h_ <= T and (best is None or y < best[1]): best = (x, y)
            if best is None: return None
            x, y = best; at[k] = (x+3, y+3, w_-6, h_-6); new = []
            for a, b, c in sky:
                if a < x: new.append((a, b, min(c, x-a)))
                if a+c > x+w_: e = max(a, x+w_); new.append((e, b, a+c-e))
            sky = sorted([q for q in new if q[2] > 0]+[(x, y+h_, w_)])
        return at
    lo, hi = .1, 3.
    for _ in range(22): m = (lo+hi)/2; lo, hi = (m, hi) if tr(m) else (lo, m)
    return tr(lo), lo


# ── 部品を集める ──
P, X0, FQ, uv0, UV0 = M.everything(); P = list(P); KW = np.load(os.environ.get('COMMON', WORK+'/../../common.npz')); V0 = B.rig()[0]; print('服と髪', len(P), sum(len(p['F']) for p in P))
def island(m, name, box, wh, sub=True):
    P_, G, C = YF.subdiv(X0, FQ[m], np.c_[uv0[:, 0], 1-uv0[:, 1]], UV0[m]); P_ = H.jaw(P_)
    E_ = np.sort(np.concatenate([G[:, [i, (i+1) % 4]] for i in range(4)]), 1); e_, n_ = np.unique(E_, axis=0, return_counts=True); fx = np.zeros(len(P_), bool); fx[e_[n_ == 1].ravel()] = 1; a_, u_, v_ = H.pos(P_); d_ = H.under(P_); P_ = H.lap(P_, e_, ss(d_, 2., 7)*ss(u_, 768, 784)*(1-ss(u_, 866, 880))*ss(v_, 316, 326)*(1-ss(v_, 392, 408))*~fx, 60, .3)      # エラの下から首：波打たないようにならす
    key = np.c_[np.repeat(G.reshape(-1, 1), 1, 1), np.round(C.reshape(-1, 2)*2e4)]; k, i, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); g = inv.ravel().reshape(-1, 4); U = (C.reshape(-1, 2)[i]-[box[0], box[2]])/[box[1]-box[0], box[3]-box[2]]; V = P_[k[:, 0].astype(int)]; F = np.r_[g[:, [0, 1, 2]], g[:, [0, 2, 3]]]; n = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]); c = V[F].mean(1)-[0, 5, 815]
    if (n*c*[1, 1, .2]).sum() < 0: F = F[:, ::-1]
    return dict(name=name, V=V, F=F, UV=U, mat=name, tex='face', wh=wh, w='head')
zc, xc, C_ = X0[FQ][:, :, 2], np.abs(X0[FQ][:, :, 0]), X0[FQ].mean(1); um = uv0[UV0].mean(1); hid = (C_[:, 2] > 846) & (C_[:, 1] > np.where(np.abs(C_[:, 0]) < 46, -22, -48)) | (C_[:, 1] > 26) & (C_[:, 2] > 765)      # 髪の下で見えない所は捨てる
isl = (um[:, 0] > .62) & (um[:, 1] > .14) & (zc.min(1) > 690) & ~hid; u_ = np.c_[uv0[:, 0], 1-uv0[:, 1]][UV0[isl]].reshape(-1, 2); P.append(island(isl, 'head', (u_[:, 0].min(), u_[:, 0].max(), u_[:, 1].min(), u_[:, 1].max()), (1180, 1400)))
nk = (um[:, 0] < .6) & (um[:, 1] > .86) & (zc.min(1) > 672) & (xc.max(1) < 52) & ~hid; u_ = np.c_[uv0[:, 0], 1-uv0[:, 1]][UV0[nk]].reshape(-1, 2); P.append(island(nk, 'neck', (u_[:, 0].min(), u_[:, 0].max(), u_[:, 1].min(), u_[:, 1].max()), (420, 320)))
for p in P[-2:]: q = p['V'][p['F']]; p['F'] = p['F'][(q[:, :, 2].max(1) > 766) | (q[:, :, 2].max(1) > 746) & (np.abs(q[:, :, 0]).max(1) < 31) & (q[:, :, 1].max(1) < 30)]
for p in P[-2:]:      # 襟の中の胸元は、服より外へ出さない
    V = p['V']; m = V[:, 2] < Y.Z(166); lim = M.tfront(V[:, 0]/K, np.clip(Y.GY-V[:, 2]/K, 151, 300))+2.6; V[m, 1] = np.maximum(V[m, 1], lim[m]); V[m & (np.abs(V[:, 0]) > 30), 2] -= 2
for p in P[-2:]:      # 首の下の端を、胸元の輪（yoko_shape の chest）の形へなじませる。段を作らない
    V = p['V']; k = (1-ss(V[:, 2], 757, 776))*(V[:, 2] < 776); w_, f_, b_ = (q-e for q, e in zip(M.neck_ring(np.clip(V[:, 2], 702, 790)), (.2, -.2, .2))); cy, ry = (f_+b_)/2, (b_-f_)/2; r = np.hypot(V[:, 0]/w_, (V[:, 1]-cy)/ry)+1e-6; k = k*(r > .5)*(1-ss(V[:, 0]*0+r, 1.5, 1.9)); g = 1+(1.012/r-1)*k; V[:, 0] *= g; V[:, 1] = cy+(V[:, 1]-cy)*g
for p in P:      # 上着の首まわりのうち、首と鎖骨に隠れる面は捨てる
    if p['name'] == 'torso': c = p['V'][p['F']].mean(1); p['F'] = p['F'][~((c[:, 2] > 722) & (c[:, 1] < 12) & (np.abs(c[:, 0]) < 47))]
for n, v, f in M.eyes(X0, FQ):
    u = (v[:, [0, 2]]-v[:, [0, 2]].min(0))/np.ptp(v[:, [0, 2]], axis=0); nn = np.cross(v[f[:, 1]]-v[f[:, 0]], v[f[:, 2]]-v[f[:, 0]]).sum(0); P.append(dict(name=n, V=v, F=f if nn[1] < 0 else f[:, ::-1], UV=np.c_[u[:, 0], 1-u[:, 1]], mat='eye', tex='face', wh=(256, 148) if n[:3] == 'eye' else (120, 30), w='head'))
for p in P:      # 地の髪は、耳の所では耳の裏へ引く
    if p['name'] in ('hair', 'hair_in'): V = p['V']; a_, u_, v_ = H.pos(V); V[:, 0] -= np.sign(V[:, 0])*8*(1-ss(np.hypot((u_-836)/17, (v_-286)/np.where(v_ > 286, 40, 29)), 1., np.where(v_ > 286, 2.4, 1.5)))
HV = V0[KW['bi']]; F = KW['skF']; c = HV[F]; F = F[(c[..., 0].min(1) > 150) & ((c[..., 0]*.515-c[..., 2]*.857).min(1) > -304)]; u, iv = np.unique(F, return_inverse=True); ha = KW['skuv'][u]*T; b0, b1 = ha.min(0)-3, ha.max(0)+3; HU = HV[u].copy(); ax_ = A([.515, 0, -.857]); d_ = HU @ ax_; ce = HU[d_ < -297].mean(0); pj = ce+(d_-ce @ ax_)[:, None]*ax_; HU = pj+(HU-pj)*(1-.20*(1-ss(d_, -302, -272)))[:, None]; h = dict(name='hand_L', V=HU, F=iv.reshape(F.shape), UV=(ha-b0)/(b1-b0), mat='hand', tex='face', wh=tuple(((b1-b0)*1.15).astype(int)), w='hand', box=(b0, b1), bi=KW['bi'][u]); n = np.cross(h['V'][h['F'][:, 1]]-h['V'][h['F'][:, 0]], h['V'][h['F'][:, 2]]-h['V'][h['F'][:, 0]]); P += [h, dict(h, name='hand_R', V=h['V']*[-1, 1, 1], F=h['F'][:, ::-1], mir='hand_L')]
for p in P: p['key'] = p.get('mir', p['name']); p['N'] = crease(p['V'], p['F'], 40 if p['mat'] == 'skirt' else 60)
for p in P:
    if p['name'] in ('head', 'neck', 'mune'):      # 首の継ぎ目：面の向きをそろえて、境目を見せない
        k = ss(-p['V'][:, 2], -770, -758)*(1-ss(-p['V'][:, 2], -738, -728)); k = k[:, None]*(1 if p['name'] != 'mune' else 1); n = nz(np.c_[p['V'][:, 0]/26, (p['V'][:, 1]-8)/24, np.zeros(len(p['V']))]); p['N'] = nz(p['N']*(1-k)+n*k)
    if p['name'] in ('head', 'neck'):      # あごの線の下から首：頭と首の二つの部品で、面の向きをそろえる
        d_ = H.under(p['V']); a_, u_, v_ = H.pos(p['V']); k = (ss(d_, 2.5, 9)*ss(u_, 776, 792)*ss(v_, 318, 328)*(1-ss(v_, 386, 400)))[:, None]; n = nz(np.c_[p['V'][:, 0]/26, (p['V'][:, 1]-10)/26, np.full(len(p['V']), -.06)]); p['N'] = nz(p['N']*(1-k)+n*k)
    if p['name'] == 'hair': c = p['V'][p['F']].mean(1); p['F'] = p['F'][~((c[:, 1] < -28) & (np.abs(c[:, 0]) < 47) & (c[:, 2] < 886))]      # 前髪のすき間から見える額は空ける
if ONLY: P = [p for p in P if p['tex'] in ONLY]

from yoko_yokogami import SIDE_F, SIDE_B
def mimi_iro(c, V, N):
    """耳の陰影を、設計図の真横の耳から写す（ふちの溝・くぼみ・耳たぶの線）。まわりの髪は肌で埋めてから"""
    R = cv2.imread(ROOT+'/art/raw/yoko_head8.jpg'); x0, y0, K_ = 1056, 300, 8; I = R[y0:y0+70, x0:x0+44]; L_ = I.max(2); hm = cv2.dilate((L_ < 96).astype(np.uint8), np.ones((3, 3))); I = cv2.inpaint(I, hm, 3, cv2.INPAINT_TELEA); I = cv2.resize(I, None, fx=K_, fy=K_, interpolation=cv2.INTER_CUBIC).astype(np.float32); I = cv2.GaussianBlur(I, (0, 0), 3.5); I = I+.45*(I-cv2.GaussianBlur(I, (0, 0), 14))
    k = 12*1.0685; X = 256+((17-V[:, 1])*12+300-265)*1.03; Y_ = 300-(V[:, 2]-822)*12; sx = (X-300)/k+1091-17/1.0685; sy = (Y_-300)/k+257+(905-822)/1.0685; g_ = [((sy-y0)+.5)*K_-.5, ((sx-x0)+.5)*K_-.5]; q = np.stack([__import__('scipy.ndimage', fromlist=['x']).map_coordinates(I[..., i], g_, order=1, mode='nearest') for i in range(3)], 1)
    e = (V[:, 1]-11.6)/9.6, (V[:, 2]-816)/17.6; r = np.hypot(e[0]+.22*np.minimum(e[1], 0), e[1]); sd = np.abs(V[:, 0]) > 34; cheek = sd & (np.abs(V[:, 1]+6) < 3) & (np.abs(V[:, 2]-808) < 4); hoho = np.median(c[cheek], 0) if cheek.any() else A([165., 180, 210]); hada = A(R[y0+62:y0+66, x0+38:x0+42]).reshape(-1, 3).mean(0); q = q*(hoho/hada); q = np.clip(q, 40, 245); out = N[:, 0]*np.sign(V[:, 0]); w = (sd*(1-ss(r, 1.02, 1.2))*ss(out, -.25, .1)*(1-.75*ss(-V[:, 1], -4.5, -1)))[:, None]*.92
    c = c*(1-w)+q*w; b = (sd*(1-ss(out, -.3, .05))*(1-ss(r, 1.2, 1.5)))[:, None]; b = np.maximum(b, .9*sd[:, None]*np.exp(-((V[:, 2]-797.5)/1.6)**2-((V[:, 1]-7.5)/5.)**2)[:, None]); return c*(1-.35*b*A([1.1, 1.05, .8]))      # 二つ目は、耳たぶの下に落ちる影

# ── 影の濃さ（まわりの混み具合） ──
VV = np.concatenate([p['V'] for p in P]); off = np.cumsum([0]+[len(p['V']) for p in P]); FF = np.concatenate([p['F']+o for p, o in zip(P, off) if p['tex'] != 'hair']).astype(int); _lo = VV.min(0)-30; g_ = np.zeros(np.ceil((VV.max(0)+30-_lo)/4).astype(int), np.float32); _c = VV[FF].mean(1); _a = np.linalg.norm(np.cross(VV[FF[:, 1]]-VV[FF[:, 0]], VV[FF[:, 2]]-VV[FF[:, 0]]), axis=1)/2; np.add.at(g_, tuple(((_c-_lo)/4).astype(int).T), np.minimum(_a, 60)); g_ = np.minimum(g_/16, 1.6); G1, G2 = ndi.gaussian_filter(g_, 1.6), ndi.gaussian_filter(g_, 4.)
def ao(p, n): f = lambda g, d: mc(g, ((p+n*d-_lo)/4).T, order=1); return np.clip(1.05-.8*np.clip(f(G1, 9)-.10, 0, 1)-.6*np.clip(f(G2, 22)-.09, 0, 1), .55, 1.03)
def noise(h, w, a, b=None): q = cv2.GaussianBlur(rng.normal(0, 1, (h, w)).astype(np.float32), (0, 0), a, sigmaY=b or a); return (q-q.mean())/q.std()
def kami(c, al=30):
    """髪の絵に写り込んだ、紐の赤と肌の色を、髪の色に戻す"""
    w = (c[..., 2]-c[..., 1]); w = np.clip((w-6)/8, 0, 1) if al == 0 else np.clip((w-6)/8, 0, 1)*(c[..., 1] < 45); L = np.minimum(c.min(-1), 46.); g = L[..., None]*(HM/HM.mean()); return c*(1-w[..., None])+g*w[..., None]
def fill(im, on): return im[tuple(ndi.distance_transform_edt(~on, return_distances=False, return_indices=True))] if on.any() else im
line = lambda d, w: np.exp(-(d/w)**2)

# ── 設計図の布の陰影 ──
LS = SHT.max(2); sat = SHT.max(2)-SHT.min(2); yy, xx = np.mgrid[0:756, 0:1344]
def shade(ok, blur): ok = cv2.erode(ok.astype(np.uint8), np.ones((3, 3))).astype(bool); q = YF.fill(np.repeat(LS[..., None], 3, 2).astype(np.float32), ok.astype(np.float32))[..., 0]; return cv2.GaussianBlur(q, (0, 0), blur)
cloth = (LS > 62) & (LS < 150) & (sat < 26); top = cloth & (yy > 168) & (yy < 318) & ~((np.abs(xx-337) < 30) & (yy < 285)) & ~((np.abs(xx-377) < 14) & (yy > 214) & (yy < 256)) & ~((xx > 604) & (xx < 648) & (yy < 282)) & ~((np.abs(xx-1016) < 56) & (yy < 268)); STOP = shade(top, .9); LT = np.median(LS[top]); STOP /= LT; SSK = shade(cloth & (yy > 322) & (yy < 470), 6.); SSK /= np.median(LS[cloth & (yy > 330) & (yy < 460)]); CT = np.median(SHT[top], 0); print('布の色', CT)
# 裾の墨：設計図の三枚から、ひだの細い線を消して、にじみの濃さだけを取る
_sk = (LS < 165) & (sat < 40) & (yy > 440) & (yy < 590) & ~((yy > 572) & (LS < 60) & False); _lim = np.full(1344, 0.)
for _c, _w in ((337, 99), (678, 77), (1016, 99)): _x = np.abs(np.arange(1344)-_c); _lim = np.where(_x < _w+4, 574-19*(np.clip(_x/_w, 0, 1))**2.2, _lim)
_sk &= yy < _lim-3; _L = YF.fill(np.repeat(LS.astype(np.float32)[..., None], 3, 2), cv2.erode(_sk.astype(np.uint8), np.ones((3, 3))).astype(np.float32))[..., 0]; INK = np.zeros((756, 1344), np.float32)
for _c, _i in ((337, 0), (0, 1), (1016, 0)):      # 墨の無い高さの、同じひだの明るさで割る（ひだの線と丸みの影が消えて、墨だけ残る）
    for _v in range(440, 582):
        _t, _r = M.SKT(float(_v)), M.SKT(452.); f_c, f_w, r_c, r_w = (_c, _t[0], _c, _r[0]) if not _i else ((_t[1]+_t[2])/2, (_t[2]-_t[1])/2, (_r[1]+_r[2])/2, (_r[2]-_r[1])/2); _u = np.arange(int(f_c-f_w-8), int(f_c+f_w+9)); _q = r_c+(_u-f_c)*r_w/f_w; _ref = np.median([np.interp(_q, np.arange(1344), cv2.GaussianBlur(_L[z:z+1], (0, 0), 1.2)[0]) for z in range(444, 462, 3)], 0); INK[_v, _u] = 1-np.clip(_L[min(_v, 574)][_u]/np.maximum(_ref, 45), 0, 1.)
INK = cv2.GaussianBlur(INK, (0, 0), .6)
def look(S, p, n):
    x, y, z = p.T; v = Y.GY-z/K; f = mc(S, [v, Y.CXF+x/K], order=1); b = mc(S, [v, Y.CXB-x/K], order=1); s = mc(S, [v, Y.CXS+y/K], order=1); g = np.degrees(np.arctan2(np.abs(n[:, 0]), -n[:, 1])); wf = 1-ss(g, 50, 78); wb = ss(g, 102, 130); return f*wf+b*wb+s*(1-wf-wb)

# ── 髪の色 ──
LH = HEAD.max(2); red = (HEAD[..., 2] > 1.5*HEAD[..., 1]) & (HEAD[..., 2] > 60); hairy = (LH < 128) & ~cv2.dilate(red.astype(np.uint8), np.ones((5, 5))).astype(bool); hy, hx = np.mgrid[0:756, 0:1344]
hairy &= (hy > 138) & (hy < 560) & ~((hx < 350) & (np.abs(hx-179.5) < 62) & (hy > 236)) & ~((hx > 690) & (hx < 985) & (hy > 236) & (hx < 860) & (hy < 420) & (hx > 700) & (LH > 95)); hairy &= ~((hx > 690) & (hx < 985) & (hy > 330) & (hx < 838)); HI = YF.fill(HEAD*1., cv2.erode(hairy.astype(np.uint8), np.ones((3, 3))).astype(np.float32)); HI = np.clip(HI+.5*(HI-cv2.GaussianBlur(HI, (0, 0), 1.6)), 8, 160); HM = np.median(HEAD[hairy & (hy < 420)], 0); print('髪の色', HM)
def haircol(p, n):
    x, y, z = p.T; v = 137+(905-z)/Q; vv = np.minimum(v, 545); at = lambda u: np.stack([mc(HI[..., c], [vv, u], order=1, mode='nearest') for c in range(3)], 1); g = np.degrees(np.arctan2(np.abs(x)/58, -(y-7)/66)); wf = 1-ss(g, 42, 66); wb = ss(g, 112, 138); wt = (ss(n[:, 2], .8, .97)*ss(-v, -165, -150)); f, b, s = at(Y.HF+x/Q), at(Y.HB-x/Q), at(Y.HS_+y/Q); o = f*wf[:, None]+b*wb[:, None]+s*(1-wf-wb)[:, None]; return o*(1-wt[:, None]*.6)+HM*1.1*wt[:, None]*.6

FACE = YF.Face()
def paint(p, at):
    x, y, w, h_ = at; mt, n = p['mat'], p['name']; a_ = np.c_[p['V'], p['N'], p['UV'], np.zeros(len(p['V']))]; px = np.c_[.5+p['UV'][:, 0]*(w-1), .5+p['UV'][:, 1]*(h_-1)]-.5; _, a, fi = raster(px.astype(float), np.zeros(len(px)), p['F'].astype(np.int32), a_.astype(float), w, h_); on = fi >= 0; a = a[on]; V, N = a[:, :3], nz(a[:, 3:6]); C = np.zeros((h_, w, 3)); H_ = np.zeros((h_, w), np.float32); R = np.full((h_, w), .9); v_, u_ = np.mgrid[0:h_, 0:w]/A([max(h_-1, 1), max(w-1, 1)])[:, None, None]
    def put(c): C[on] = c; return fill(C, on)
    def scal(q): m = np.ones((h_, w)); m[on] = q; return fill(m, on)
    weave = lambda: .035*noise(h_, w, .6)+.030*noise(h_, w, .5, 1.5)+.030*noise(h_, w, 1.5, .5)+.010*noise(h_, w, 5)
    if mt in ('head', 'neck', 'mune'):
        so = N; c = FACE(V, nz(so*A([1, 1, 0.])) if mt == 'mune' else so); low = ss(-V[:, 2], -750, -715)[:, None]; e = np.clip(ao(V, N), .72, 1)[:, None]; c = c*(1-ss(-V[:, 2], -775, -765)[:, None]*(1-ss(-V[:, 2], -762, -752))[:, None]*(1-e)); 
        if mt == 'head':      # もみあげの生え際：髪の下の肌へ、毛の流れで色を入れて、はげて見えないようにする
            v_ = 137+(905-V[:, 2])/Q; u_ = 808+(V[:, 1]-float(Y.HY(808)))/Q; uf = np.interp(v_, SIDE_F[0], SIDE_F[1])+2.5; vb = np.interp(u_, SIDE_B[0], SIDE_B[1])-3; t_ = u_-uf+.25*(v_-250); ke = .5+.5*np.sin(t_*1.7+1.3*np.sin(t_*.73+v_*.05)); m_ = ss(np.minimum(u_-uf, (vb-v_)*.7), -3+2*ke, 5)*(1-ss(u_, 808, 818))*(np.abs(V[:, 0]) > 30)*ss(v_, 185, 200)*(.9-.72*ss(v_, 258, 292)); c = c*(1-m_[:, None])+A([44., 42, 44])*m_[:, None]
            c = mimi_iro(c, V, N)
        if mt == 'mune': X_ = np.abs(V[:, 0]); Z_ = V[:, 2]; cb = Z_-(727.8+.10*(X_-6)+.004*np.maximum(X_-14, 0)**2); e_ = ss(X_, 3, 8); c = c*(1+(.07*line(cb-.6, 1.8)*e_-.13*line(cb-4.2, 2.6)*ss(X_, 9, 16)-.12*line(cb+3.4, 2.4)*e_-.14*line(X_, 4.)*line(Z_-731, 4.2)+.04*line(X_-6-9.5*np.clip((Z_-731)/16, 0, 1.6), 2.2)*ss(Z_, 729, 734)*(1-ss(Z_, 746, 754))-.06*line(X_-10.5-9.5*np.clip((Z_-731)/16, 0, 1.6), 2.6)*ss(Z_, 731, 737)*(1-ss(Z_, 746, 754)))[:, None]*A([1.1, 1., .75]))
        if mt != 'head': vn = 137+(905-V[:, 2])/Q; c = c*(1-(.17*(1-ss(vn, 366, 402-.45*np.abs(V[:, 0])/Q))*(1-ss(V[:, 1], -4, 14))*(1-.75*ss(np.abs(V[:, 0])/Q, 20, 34)))[:, None]*A([1.15, 1.05, .8]))      # あごの落とす影
        C = put(c); q = C.mean(2).astype(np.float32); H_ = (cv2.GaussianBlur(q, (0, 0), 1)-cv2.GaussianBlur(q, (0, 0), 6))*.004; R[:] = .62; lp = scal(((np.abs(V[:, 0]) < 13) & (V[:, 2] > Y.HZ(349)) & (V[:, 2] < Y.HZ(329)) & (V[:, 1] < -38)).astype(float)); R -= .2*cv2.GaussianBlur(lp.astype(np.float32), (0, 0), 3)
    elif mt == 'eye':
        ea, ev = np.abs(V[:, 0])/Q, 137+(905-V[:, 2])/Q; er = np.hypot((ea-35.5)/15.5, (ev-270.5)/9.5); C = put((__import__('yoko_me').paint if n[:3] == 'eye' else YF.eye_paint)(FACE, V[:, 0], V[:, 2])*(1 if n[:3] != 'eye' else (1-.2*(1-ss(ev, 262.5, 268.5))*(1-ss(er, .7, .9)))[:, None]*A([.97, .98, 1.]))); R[:] = .22 if n[:3] == 'eye' else .7
    elif mt == 'hand':
        b0, b1 = p['box']; im = cv2.imread(f'{ROOT}/art/tex/nanashi_extra_color.jpg').astype(np.float32); q = im[int(b0[1]):int(b1[1])+1, int(b0[0]):int(b1[0])+1]; q = cv2.resize(q, (w, h_), interpolation=cv2.INTER_CUBIC); q = q/np.median(q[on], 0); g = q.mean(2, keepdims=True); q = g*.55+q*.45; q = np.clip(q, .3, 1.35); C = FACE.skin*.985*q**.34; C = fill(C, cv2.erode(on.astype(np.uint8), np.ones((3, 3))).astype(bool)); L = C.mean(2).astype(np.float32); H_ = (L-cv2.GaussianBlur(L, (0, 0), 5))*.016; R[:] = .64
    elif mt == 'sei':
        s = np.clip(look(STOP, V, N), .45, 1.5)**1.35*np.clip(ao(V, N), .74, 1.02); X_, Z_ = np.abs(V[:, 0]), Y.GY-V[:, 2]/K
        if n == 'torso': s *= 1-.35*line(Z_-307.5, .7)-.55*np.maximum(Z_-316.8, 0).clip(0, 1); fr = V[:, 1] < -20; s *= 1-.22*line(X_/K-49.5, .5)*fr*(Z_ > 246); s *= 1-.35*line(Z_-179.6, .5)*fr*(X_ < 24); pk = (V[:, 0]/K > 26) & (V[:, 0]/K < 54) & fr; bx = np.maximum(np.abs(V[:, 0]/K-40)-13.6, np.abs(Z_-220)-2.7); s *= 1-.42*line(bx, .45)*pk
        S_ = scal(s); wv = weave()
        if n[:6] == 'sleeve': S_ *= 1-.35*line(v_-.075, .003)*0-.3*line(v_-.985, .006); fo = noise(h_, w, 26, 9); ga = np.sin(u_*2*np.pi*13+1.3*np.sin(u_*2*np.pi*5+1)+.5*fo); S_ *= 1+(.16*ga-.34*np.clip(ga, .55, 1)*0-.24*np.clip(-ga-.45, 0, 1)/.55)*ss(v_, .74, .97); S_ *= 1+.05*fo*ss(v_, .3, .6); H_ = fo*1.1
        C = CT*1.02*(S_*(1+wv))[..., None]; H_ = H_+wv*4.5; R[:] = .94
    elif mt == 'cuff': s = scal(np.clip(ao(V, N), .72, 1.02)*(.94+.1*np.clip(-N[:, 1], -1, 1))); wv = weave(); s *= 1-.3*line(v_-.12, .012)-.3*line(v_-.84, .012); C = CT*.97*(s*(1+wv))[..., None]; H_ = wv*4.5; R[:] = .94
    elif mt in ('eri', 'eriin'):
        s = scal(np.clip(ao(V, N), .78, 1.02)); wv = .5*weave(); base = A([184, 196, 203.]) if mt == 'eri' else A([165, 184, 193.]); C = base*(s*(1+wv+.02*noise(h_, w, 30)))[..., None]
        if mt == 'eri':      # 灰色の二本線（ふちから少し内側）
            t = v_/.97; bk = ss(u_, .60, .68); k = np.clip((.95*line(t-.905, .014)+.9*line(t-.80, .012))*bk+(.95*np.exp(-((t-.855)/.034)**6))*(1-bk), 0, 1)*(1-ss(u_, 1.2, 1.3)); ed = .12*ss(t, .97, 1.); C = C*(1-k[..., None])+CT*.86*k[..., None]; C *= (1-ed)[..., None]; H_ = -k*1.2
        H_ = H_+wv*3; R[:] = .9
    elif mt == 'tie':
        s = scal(np.clip(ao(V, N), .6, 1.05)*(.72+.6*np.clip(-N[:, 1]*.8+N[:, 2]*.5, 0, 1))); f1 = cv2.GaussianBlur(noise(h_, w, 60, 3.5) if n[:4] == 'band' else noise(h_, w, 3.5, 60), (0, 0), 2); wv = .03*noise(h_, w, .7); C = A([33, 33, 33.])*(s*(1+.16*f1+wv))[..., None]; H_ = f1*1.6+wv*3; R[:] = .72
    elif mt == 'tag':
        im = cv2.resize(SHT[225:252, 368:386], (w, h_), interpolation=cv2.INTER_CUBIC).mean(2); bl = 1-ss(cv2.GaussianBlur(im.astype(np.float32), (0, 0), 3)+14*noise(h_, w, 3)+10*noise(h_, w, 1.2), 85, 165); e = np.minimum(np.minimum(u_, 1-u_)*w, np.minimum(v_, 1-v_)*h_); bl *= ss(e, 8, 16); C = A([212, 222, 226.])*(1+.03*noise(h_, w, 9))[..., None]; C *= (1-.35*line(e-7, 1.4))[..., None]; C = C*(1-bl[..., None]*.93)+A([30, 28, 28.])*bl[..., None]*.93; R[:] = .8; H_ = -bl*.8
    elif mt == 'skirt':
        th = u_*M.NP; fr = th % 1; s = np.clip(look(SSK, V, N), .6, 1.35); S_ = scal(s*np.clip(ao(V, N), .7, 1.02)); top_ = ss(v_, .02, .16); f_ = 1-.50*line(fr-.955, .030)-.40*line(fr-.90, .030)-.72*line(fr-.018, .034)-.30*np.exp(-np.clip(fr-.0, 0, 1)/.10)*0-.20*ss(fr, .55, .95)*(1-ss(fr, .985, 1.))+.15*line(fr-.10, .10); f_ = 1+(f_-1)*(.45+.55*top_); wv = weave(); C = CT*.95*(S_*f_*(1+wv))[..., None]; H_ = wv*4.5+(1-fr)*2.2*(1-line(fr-.98, .02))
        # 裾の墨：にじんで、上へ這い上がる
        px_ = lambda f: noise(h_, w, f*w/1000, f*w/1000*.8); q = scal(Y.GY-V[:, 2]/K); jt = (.5*px_(6)+.45*px_(2.5)); P2 = V.copy(); P2[:, 2] += jt[on]*K; P2[:, 0] += .5*px_(5)[on]*K; k = scal(look(INK, P2, N)); k = np.clip((k-.08)*1.5, 0, 1)*ss(q, 452, 462); k = k*(.93+.06*px_(16)+.04*px_(3)); g = cv2.GaussianBlur(k.astype(np.float32), (0, 0), 5*w/1000); rim = np.clip(k-g, 0, .3); k = np.clip(k+rim*.8+.06*ss(q, 545, 572), 0, .9); C = C*(1-k[..., None])+A([22, 20, 19.])*(1+.1*wv+.05*f_)[..., None]*k[..., None]; R = .94-.12*k
    elif mt == 'ura': C[:] = CT*.42; C *= (1+.05*noise(h_, w, .8))[..., None]
    elif mt == 'tights': s = scal(np.clip(ao(V, N), .6, 1.02)*(.45+.62*ss(np.abs(N[:, 1])*.9+.1, .25, 1.))); kn = .05*noise(h_, w, .6, 5)+.03*noise(h_, w, .7); C = A([43, 49, 50.])*(s*(1+kn))[..., None]; H_ = kn*3; R[:] = .86
    elif mt == 'kutsu': s = scal(np.clip(ao(V, N), .6, 1.05)*(.70+.55*np.clip(N[:, 2], 0, 1)**2+.9*np.clip(N[:, 2]*.75-N[:, 1]*.62, 0, 1)**8+3.4*np.clip(N[:, 2]*.80-N[:, 1]*.56+np.abs(N[:, 0])*.1, 0, 1)**46+1.1*np.clip(np.abs(N[:, 0])*.83+N[:, 2]*.56, 0, 1)**30)); C = A([34, 32, 32.])*(s*(1+.03*noise(h_, w, 3)))[..., None]; C = C+(96*scal(np.clip(N[:, 2]*.62-N[:, 1]*.78, 0, 1)**34)+60*scal(np.clip(np.abs(N[:, 0])*.86+N[:, 2]*.5, 0, 1)**16)+46*scal(np.clip(N[:, 1]*.92+N[:, 2]*.4, 0, 1)**14))[..., None]*A([1, .98, .96]); H_ = .15*noise(h_, w, 1.2)+(-.9*line(v_-.07, .012)-.9*line(v_-.93, .012) if n[:5] == 'strap' else 0); R[:] = .34
    elif mt == 'soko': C[:] = A([30, 29, 30.]); C *= (1+.06*noise(h_, w, 20, .8))[..., None]; R[:] = .6
    elif mt == 'kin': s = scal(.55+.7*np.clip(N[:, 2]*.6+np.abs(N[:, 0])*.5, 0, 1)); C = A([146, 152, 158.])*s[..., None]; R[:] = .3
    elif mt == 'hair':
        c = kami(haircol(V, N), 0); C = put(c); st = noise(h_, w, .9, 60); C *= (1+.10*st)[..., None]; q = C.mean(2).astype(np.float32); H_ = (q-cv2.GaussianBlur(q, (0, 0), 4))*.05+st*.35; R[:] = .5
    elif mt == 'hairin': C[:] = HM*.62; C *= (1+.12*noise(h_, w, .8, 30))[..., None]; R[:] = .7
    elif mt == 'himo': t = v_*h_; per = 2*np.pi; lon, lat = (v_ if h_ > w else v_), u_; L = {'himo': 46}.get(n[:4], 46); ph = v_*(p['V'].shape[0]/8)*1.25*per; a1 = np.sin(ph+u_*per*2); a2 = np.sin(ph-u_*per*2); b = np.maximum(a1, a2); s = scal(np.clip(ao(V, N), .62, 1.03)); C = A([38, 36, 100.])*(s*(.74+.34*ss(b, -.1, .9)))[..., None]; H_ = b*1.2; R[:] = .8
    elif mt == 'fusa': st = noise(h_, w, .8, 26); s = scal(np.clip(ao(V, N), .65, 1.03)); C = A([37, 35, 98.])*(s*(1+.16*st)*(1-.3*line(v_-.42, .05)))[..., None]; H_ = st*.8; R[:] = .85
    elif mt == 'suzu':
        z = (V-V.mean(0))/5.5 if len(V) else V; s = .62+.45*np.clip(N[:, 2], -1, 1)*.6+.6*np.clip(N[:, 0]*.6+N[:, 2]*.6-N[:, 1]*.4, 0, 1)**6; sl = (np.abs(z[:, 1]) < .13) & (z[:, 2] < -.12) & (z[:, 2] > -.95) | (np.hypot(z[:, 1], z[:, 2]+.18) < .24); sl &= z[:, 0] > 0; c = A([84, 148, 180.])*s[:, None]*(1-.35*line(z[:, 2]-.10, .03)-.35*line(z[:, 2]-.24, .03))[:, None]; c[sl] = (18, 26, 34); C = put(c); R[:] = .32
    else: raise SystemExit('絵が無い: '+mt)
    return np.clip(C, 0, 255), R, H_


def save(tex, C, R_, Hg, On, st=3):
    gx, gy = cv2.Sobel(Hg, cv2.CV_32F, 1, 0)/8, cv2.Sobel(Hg, cv2.CV_32F, 0, 1)/8; e = ndi.binary_erosion(On, iterations=2); gx[~e] = gy[~e] = 0; nm = nz(np.stack([-gx*st, gy*st, np.ones_like(gx)], 2))*.5+.5; t = f'{ROOT}/art/tex/yoko_{tex}_'; cv2.imwrite(t+'color.'+('png' if C.shape[2] == 4 else 'jpg'), C.astype(np.uint8)) if C.shape[2] == 4 else cv2.imwrite(t+'color.jpg', C.astype(np.uint8), [1, 95]); cv2.imwrite(t+'normal.png', (nm[..., ::-1]*255).astype(np.uint8)); cv2.imwrite(t+'rough.png', (np.clip(R_, 0, 1)*255).astype(np.uint8))


for tex in ('face', 'extra', 'body'):
    ps = [p for p in P if p['tex'] == tex]
    if not ps: continue
    at, sc = pack(ps); print(tex, '絵の倍率', round(sc, 2)); C, R_, Hg, On = np.zeros((T, T, 3)), np.full((T, T), .9), np.zeros((T, T), np.float32), np.zeros((T, T), bool); done = set()
    for p in ps:
        x, y, w, h_ = at[p['key']]; p['px'] = np.c_[x+.5+np.clip(p['UV'][:, 0], 0, 1)*(w-1), y+.5+np.clip(p['UV'][:, 1], 0, 1)*(h_-1)]
        if p['key'] in done: continue
        done.add(p['key']); c, r, hg = paint(p, at[p['key']]); sl = np.s_[y-3:y+h_+3, x-3:x+w+3]; pad = lambda q: np.pad(q, ((3, 3), (3, 3))+((0, 0),)*(q.ndim-2), mode='edge'); C[sl], R_[sl], Hg[sl], On[sl] = pad(c), pad(r), pad(hg), True
    save(tex, fill(C, On), R_, Hg, On)


# ── 透ける毛：前髪は絵のまま、毛束は一本ずつ描く ──
def strands(kd, w, h_):
    """一枚の札：細い毛を何十本も、根元から毛先へ。毛先は長さがばらけて細る"""
    k = 2; W_, HH = w*k, h_*k; col, alp = np.zeros((HH, W_), np.float32), np.zeros((HH, W_), np.float32); r = np.random.default_rng(100+kd); n = (210, 200, 190, 180, 200, 210, 44, 26)[kd]; t = np.linspace(0, 1, 90); order = r.permutation(n); nc = (2, 1, 3, 2, 1, 2, 1, 1)[kd]; cc = np.linspace(-.72, .72, nc)+r.uniform(-.1, .1, nc) if nc > 1 else A([0.]); cl = np.clip(1-r.uniform(.02, .14, nc), .5, 1.); cl[r.integers(nc)] = 1.; cb = r.uniform(-.12, .12, nc)
    for q in order:
        u = r.uniform(-1, 1); j = np.abs(cc-u-r.normal(0, .12)).argmin(); fly = r.uniform() < .08; L = min(1., cl[j]*np.clip(1-r.exponential(.075), .5, 1.)*(1.12 if fly else 1)); am = r.uniform(.0, .03); ph = r.uniform(0, 6.3); s = t*L; q_ = np.clip(s/cl[j], 0, 1); con = ss(q_, .46, 1.0)*(.72 if fly else 1.); mid = .5+.47*(u*(1-con)+(cc[j]*.94+(u-cc[j])*.03+cb[j]*q_**2)*con+am*np.sin(s*5+ph)*s); X_ = mid*W_; Y_ = s*(HH-6)+2; g = np.clip(r.normal(1, .045)+.04*np.sin(j*2.1+kd)-.08*abs(u)**3, .7, 1.4); wd = r.choice([2, 3, 3, 4, 4]) if kd < 6 else r.choice([2, 3, 3]); pts = np.round(np.c_[X_, Y_]*8).astype(np.int32)
        for a, b, m in ((0, 62, wd), (62, 80, max(1, wd-1)), (80, 90, 2 if kd < 6 else 1)): cv2.polylines(col, [pts[a:b+1]], 0, float(g), m, cv2.LINE_AA, 3); cv2.polylines(alp, [pts[a:b+1]], 0, 1., m, cv2.LINE_AA, 3)
    f = lambda i: cv2.resize(i, (w, h_), interpolation=cv2.INTER_AREA); a = f(alp); c = f(col)/np.maximum(a, .05); c = YF.fill(np.repeat(c[..., None], 3, 2).astype(np.float32), (a > .3).astype(np.float32))[..., 0]; e_ = np.linspace(0, 1, h_)[:, None]; e_ = e_+.05*np.sin(np.arange(w)[None]*.9+kd)*ss(e_, .7, .9); return c, np.clip(a*1.6, 0, 1)*(1-.95*ss(e_, .80, .985))      # 毛先は、切り落とさずに薄く消す


ps = [p for p in P if p['tex'] == 'hair']
if ps:
    C, Al, Hg = np.zeros((T, T, 3), np.float32), np.zeros((T, T), np.float32), np.zeros((T, T), np.float32); C[:] = HM; bw, bh = 1330, 860; b = [p for p in ps if p['name'] == 'bangs'][0]; b['px'] = np.c_[2+b['UV'][:, 0]*(bw-1), 2+b['UV'][:, 1]*(bh-1)]
    _, a, fi = raster((b['px']-2).astype(float), np.zeros(len(b['V'])), b['F'].astype(np.int32), np.c_[b['V'], b['N']].astype(float), bw, bh); on = fi >= 0; V, N = a[on][:, :3], nz(a[on][:, 3:]); u, v = Y.HF+V[:, 0]/Q, 137+(905-V[:, 2])/Q; im = np.clip(HEAD, 0, 255); up = lambda i: np.stack([mc(i[..., c], [v, u], order=3, mode='nearest') for c in range(3)], 1); raw = up(im); L = raw.max(1); lum = np.zeros((bh, bw), np.float32); lum[on] = L; c = np.zeros((bh, bw, 3), np.float32); c[on] = raw+(kami(raw, 0)-raw)*(1-ss(v, 244, 262))[:, None]; du = np.zeros((bh, bw), np.float32); du[on] = np.abs(V[:, 0])/Q; vv = np.zeros((bh, bw), np.float32); vv[on] = v
    cut = 261+7*np.clip(cv2.GaussianBlur(rng.normal(0, 1, (1, bw)).astype(np.float32), (0, 0), 5)*3.6, -2, 1.1); al = 1-ss(lum, 92, 150); warm = np.zeros((bh, bw), np.float32); warm[on] = raw[:, 2]-raw[:, 0]; al *= 1-ss(warm, 30, 52)*(lum > 70); al *= 1-ss(vv, 256, 262)*(1-ss(du, 50, 56)); al = np.where(vv < 200, 1, al)*ss(vv, 150.3, 161); al *= 1-ss(vv-cut, -5, 3)
    # 横へ回った所は、横顔の絵の毛先を写す
    rd = cv2.dilate(red.astype(np.uint8), np.ones((5, 5))) > 0; HN = YF.fill(HEAD*1., (~rd).astype(np.float32)); us = Y.HS_+V[:, 1]/Q; rs = np.stack([mc(HN[..., q], [v, us], order=1, mode='nearest') for q in range(3)], 1); cs = np.zeros((bh, bw, 3), np.float32); cs[on] = rs; ls = rs.max(1); a_s = np.zeros((bh, bw), np.float32); a_s[on] = (1-ss(ls, 88, 145))*(1-ss(rs[:, 2]-rs[:, 0], 28, 50)*(ls > 66)); tt = np.zeros((bh, bw), np.float32); tt[on] = ss(np.degrees(np.arctan2(np.abs(V[:, 0])/58, -(V[:, 1]-7)/66)), 44, 56); a_s = np.where(vv < 186, 1, a_s)*ss(vv, 150.3, 161)*(1-ss(vv-cut, -5, 3)); uu = np.abs(np.linspace(-1, 1, bw))[None]; a_s *= 1-ss(uu, .90, .99); al = np.where(on, al*(1-tt)+a_s*tt, 0); c = c*(1-tt[..., None])+cs*tt[..., None]
    # 毛先：眉の上から、束ごとに細って尖る（絵の眉や影が前髪に残らないように、束の形は眉より上で決める）
    r0 = np.abs(vv[:, bw//2]-234.).argmin(); g_ = lambda a, q: cv2.GaussianBlur(a.astype(np.float32), (0, 0), q); pf = g_(al[r0-8:r0+1].mean(0)[None], 1.5)[0]; run = np.flatnonzero(np.diff(np.r_[0, (pf > .45).astype(int), 0])); X_ = np.arange(bw)[None].astype(np.float32); lk = np.zeros((bh, bw), np.float32); s6 = bw/200.
    dk = np.zeros((bh, bw), np.float32)
    for x0, x1 in zip(run[::2], run[1::2]):      # 絵の束を、幅の違う房に分ける。房は細い毛の集まりで、毛先へ寄り合って尖る
        ed = [float(x0)]
        while ed[-1] < x1-4*s6: ed.append(ed[-1]+rng.choice([5.5, 8., 11., 14.])*s6*rng.uniform(.85, 1.15))
        ed = A(ed+[x1] if x1-ed[-1] > 3.5*s6 or len(ed) == 1 else ed[:-1]+[x1]) if len(ed) > 1 else A([x0, x1]); ed = np.minimum(ed, x1)
        for q0, q1 in zip(ed[:-1], ed[1:]):
            m_ = (q0+q1)/2; w_ = (q1-q0)/2; sd = abs(m_/bw*2-1); L0 = rng.uniform(21, 36)*(.72+.28*min(1, w_/s6/4))+5*ss(sd, .5, .75); tip = m_+rng.uniform(-.5, .5)*w_+(m_/bw*2-1)*7.
            for xs in np.linspace(q0, q1, max(4, int((q1-q0)/3.2))):
                e = abs(xs-m_)/(w_+1e-6); lf = L0*(1-.34*e**1.5)*rng.uniform(.86, 1.1); tf = np.clip((vv-233)/lf, 0, 1.3); cx_ = xs+(tip-xs)*.8*tf**1.35+rng.uniform(-2.5, 2.5)*tf**2; q = np.where(tf < 1, 1-ss(np.abs(X_-cx_)-2.7*(1-tf**2.2), -.9, .9), 0); dk = np.where(q > lk, .10*rng.uniform(-1, 1)-.13*e, dk); lk = np.maximum(lk, q)
    import yoko_mae as MA; m_al, m_sh = MA.layer(HEAD); q_ = [(v-MA.V0+3)*MA.K, (u-MA.U0)*MA.K]; ma, ms = np.zeros((bh, bw), np.float32), np.zeros((bh, bw), np.float32); ma[on] = mc(m_al, q_, order=1); ms[on] = mc(m_sh, q_, order=1)      # 正面は、設計図から写した房
    up_ = np.zeros((bh, bw), np.float32); up_[on] = MA.cover(raw); up_ = 1-(1-up_)*ss(vv, 200, 210); sd_ = tt*(1-0); lk = lk*sd_+ma*(1-sd_); dk = dk*sd_+ms*(1-sd_); al = al*sd_+up_*(1-sd_)*ss(vv, 150.3, 161); lk = np.clip(lk, 0, 1); mx = ss(vv, 232, 236); al = np.where(on, (al*(1-mx)+lk*mx)*sd_+np.maximum(al*(1-ss(vv, 242.5, 245)), lk*ss(vv, 241.6, 242.6))*(1-sd_), 0); al *= 1-ss(np.abs(np.linspace(-1, 1, bw))[None]+.05*g_(rng.normal(0, 1, (1, bw)), 3), .74, .86); cr = c[r0-3:r0+1].mean(0)[None]; mx = (ss(vv, 230, 237)*sd_+ss(vv, 236, 250)*(1-sd_)*(1-.8*g_(up_, 1.5)*(1-ss(vv, 256, 264))))[..., None]; c = c*(1-mx)+cr*mx*(1+g_(dk, .8)*1.3-.34*ss(vv, 236, 256))[..., None]
    w_ = ss(c[..., 2]-c[..., 0], 8, 26)[..., None]; c = c*(1-w_)+w_*HM*np.clip(c.mean(2, keepdims=True)/HM.mean(), .5, 1.5); core = al > .75; c2 = YF.fill(c, core.astype(np.float32)); k = ss(al, .5, .95)[..., None]; c = c*k+np.minimum(c2, 95)*(1-k); c = np.clip(c+.45*(c-cv2.GaussianBlur(c, (0, 0), 3)), 6, 170); C[2:2+bh, 2:2+bw] = c; Al[2:2+bh, 2:2+bw] = al; L = c.mean(2); Hg[2:2+bh, 2:2+bw] = (L-cv2.GaussianBlur(L, (0, 0), 4))*.05
    # つやの帯は、顔の横へ下りる束（絵 0〜2）だけ。後ろと耳の後ろ（3〜5）は、途中から始まるので付けない
    sw, sh = 250, 1160; box = [(bw+10+(i % 2)*(sw//1+8), 4, sw, bh-10) for i in range(0)]; box = [(4+i*256, bh+12, 246, T-bh-18) for i in range(8)]
    for i, (x, y, w, h_) in enumerate(box):
        c, a = strands(i, w, h_); t = np.linspace(0, 1, h_)[:, None]; r_ = np.random.default_rng(40+i); lane = cv2.GaussianBlur(r_.normal(0, 1, (h_, w)).astype(np.float32), (0, 0), 5.5, sigmaY=150); lane = lane/lane.std()+.7*(lambda q: q/q.std())(cv2.GaussianBlur(r_.normal(0, 1, (h_, w)).astype(np.float32), (0, 0), 1.6, sigmaY=70)); eu = np.minimum(np.arange(w), w-1-np.arange(w))[None]/w+.016*(lambda q: q/q.std())(cv2.GaussianBlur(r_.normal(0, 1, (h_, w)).astype(np.float32), (0, 0), 1., sigmaY=90)); a = a*ss(eu, .0, .12); sheen = .98+.20*(1-ss(t, .0, .30))+(.5 if i < 3 else .16 if i > 5 else .05)*line(t-.23+.012*lane, .085)+(.12 if i < 3 else .30)*line(t-.46+.02*lane, .14)-.10*ss(t, .75, 1.)+(.07 if i < 3 else .12)*lane*(.75+.5*line(t-.42, .2)); a = a*ss(t+.024*(lambda q: q/q.std())(cv2.GaussianBlur(r_.normal(0, 1, (1, w)).astype(np.float32), (0, 0), 1.1)), .03, .12); s = c*sheen; hi = np.clip(s-1.12, 0, 2)[..., None]; q = HM.mean()*A([1.0, .97, .95])*np.clip(s, .45, 1.12)[..., None]+A([64, 60, 58.])*hi; C[y-2:y+h_+2, x-3:x+w+3] = np.pad(q, ((2, 2), (3, 3), (0, 0)), mode='edge'); Al[y:y+h_, x:x+w] = a; Hg[y:y+h_, x:x+w] = c*.5
    assert not any(p.get('kd', 9) in (0, 1, 2) and not p['name'].startswith('matsuge') for p in ps)      # 札の絵 0〜2 の場所は、後ろ髪の表に使う
    p = [p for p in ps if p['name'] == 'fuda_us'][0]; x, y, w, h_ = 4, bh+12, 736, T-bh-18; px = np.c_[p['UV'][:, 0]*(w-1), p['UV'][:, 1]*(h_-1)]; C[bh+6:, :764] = HM; Al[bh+6:, :764] = 0; _, a, fi = raster(px.astype(float), np.zeros(len(px)), p['F'].astype(np.int32), np.c_[p['V'], p['N']].astype(float), w, h_); on = fi >= 0; V = a[on][:, :3]; vv = 137+(905-V[:, 2])/Q
    R8 = cv2.imread(RAW+'yoko_head8.jpg').astype(np.float32); at = lambda i, r, c: np.stack([mc(i[..., q], [r, c], order=1, mode='nearest') for q in range(3)], 1); m8 = ((R8.max(2) < 74) & (R8[..., 2]-R8[..., 0] < 9) & (np.arange(R8.shape[1]) < 985)).astype(np.uint8); R8 = YF.fill(R8, cv2.erode(cv2.morphologyEx(m8, cv2.MORPH_OPEN, np.ones((3, 3))), np.ones((3, 3))).astype(np.float32)); R8 = R8+.7*(R8-cv2.GaussianBlur(R8, (0, 0), 1.2)); x8 = 941+(np.abs(V[:, 0])-(V[:, 1]))*.7071/1.0685; k = ss(np.degrees(np.arctan2(np.abs(V[:, 0])/58, (V[:, 1]-7)/66)), 24, 48)[:, None]; c = at(HI, np.minimum(vv, 545), Y.HB-V[:, 0]/Q)*(1-k)+at(R8, 257+(905-V[:, 2])/1.0685, np.maximum(x8, 868))*k
    q = np.zeros((h_, w, 3), np.float32); c = np.clip(c, 0, 95); c = .15*c+.85*c.mean(1, keepdims=True)*HM/HM.mean(); q[on] = c*(A([42.5, 41., 40.1])/c.mean(0)); q = YF.fill(q, on.astype(np.float32)); r_ = np.random.default_rng(77); n_ = lambda sx, sy: (lambda q: q/q.std())(cv2.GaussianBlur(r_.normal(0, 1, (h_, w)).astype(np.float32), (0, 0), sx, sigmaY=sy)); j1, j2 = n_(1.3, 160), n_(9, 300); q = q*(1+.10*n_(.9, 90)+.05*n_(3., 140))[..., None]; vm = np.linspace(188, 462, h_)[:, None]; e_ = np.abs(np.linspace(-1, 1, w))[None]
    a = ss(vm+7*j1+4*j2, 194, 224)*(1-ss(vm+15*j1+12*j2, 396, 446))*(1-ss(e_+.02*j1, .84, .95))*(1-ss(vm, 432, 460)); C[y:y+h_, x:x+w] = q; Al[y:y+h_, x:x+w] = np.where(on, a, 0); Hg[y:y+h_, x:x+w] = (q.mean(2)-cv2.GaussianBlur(q.mean(2), (0, 0), 4))*.05
    C[1500:1516, 744:760] = A([17., 15., 16.]); Al[1500:1516, 744:760] = 1
    for p in ps:
        if p['name'].startswith('matsuge'): x, y, r_, c_ = 0, 0, 1508, 752; p['px'] = np.tile(A([x+c_, y+r_], float), (len(p['V']), 1))      # まつげは、いちばん暗い所の色
        elif 'box' in p: x, y, w, h_ = ((1338, 4, 396, 852), (1744, 4, 298, 852), (4, bh+12, 736, T-bh-18))[p['box']]; p['px'] = np.c_[x+p['UV'][:, 0]*(w-1), y+p['UV'][:, 1]*(h_-1)]
        elif 'kd' in p: x, y, w, h_ = box[p['kd']]; p['px'] = np.c_[x+p['UV'][:, 0]*(w-1), y+p['UV'][:, 1]*(h_-1)]
    save('hair', np.dstack([np.clip(C, 0, 255), Al*255]), np.full((T, T), .46), Hg, np.ones((T, T), bool))

for p in P:      # 頭のてっぺんの丸み：肩の角（中心から34〜58px）が設計図より約3px低く、上が平らに見えていた
    if p['name'].startswith(('fuda', 'hair', 'bangs')):
        x_, y_, v_ = np.abs(p['V'][:, 0])/Q, p['V'][:, 1]/Q, 137+(905-p['V'][:, 2])/Q; p['V'][:, 2] += Q*ss(y_, -38, 0)*(1-ss(v_, 156, 186))*(1.7*ss(x_, 24, 44)*(1-.45*ss(x_, 50, 66))+.3*np.exp(-((x_-19)/7.)**2)-1.3*np.exp(-(x_/6.)**2))
if os.path.exists(f'{ROOT}/tools/yoko_sen.json'):      # 頭の外の線：全角度の設計図との差（yoko_sen.py --tasu）を、頭の中心からの出し入れで消す
    import json; from scipy.interpolate import RBFInterpolator as RBF_; CC_ = A([0., float(Y.HY(785)), float(Y.HZ(222))])
    for q in json.load(open(f'{ROOT}/tools/yoko_sen.json')):
        q = A(q); q = np.r_[q, q*[-1, 1, 1, 1, 1]]; f_ = RBF_(q[:, :3], np.clip(q[:, 3], -3.5, 3.5)*q[:, 4], kernel='linear', smoothing=.25, neighbors=60)
        kn = [p['V'][-7:].mean(0) for p in P if p['name'] == 'himo_a']; kd_ = nz((kn[0] if kn else CC_+1)-CC_)[None]; KN_ = kd_*f_(kd_)[0]*Q*.95      # 結び目・輪・鈴・房は、結び目の所と同じだけ動かす
        KM_ = ('fuda', 'hair', 'bangs', 'himo'); PK_ = [p for p in P if p['name'].startswith(KM_)]; VA_ = np.concatenate([p['V'] for p in PK_]); VA_ = VA_-nz(VA_-CC_)*(f_(nz(VA_-CC_))*(1-ss(137+(905-VA_[:, 2])/Q, 232, 262))*Q)[:, None]; o_ = 0
        for p in PK_: p['V'] = VA_[o_:o_+len(p['V'])]; o_ += len(p['V'])
        for p in P:
            if p['name'].startswith(('wa_', 'sage', 'fusa', 'suzu', 'kan')): p['V'] -= KN_
for p in P:      # 目と口の穴の縁：内側へ壁を足す。斜めから見て、目玉や唇の横から向こう（白）が透けないように
    if p['name'] == 'head':
        V, F = p['V'], p['F']; iv = np.unique(V.round(3), axis=0, return_inverse=True)[1].ravel(); e = np.r_[F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]; k = np.sort(iv[e], 1); c = np.unique(k, axis=0, return_inverse=True, return_counts=True); b = e[c[2][c[1].ravel()] == 1]; a_, u_, v_ = H.pos(V); m = ((a_ > 10) & (a_ < 62) & (v_ > 250) & (v_ < 292) | (a_ < 30) & (v_ > 325) & (v_ < 352)) & (V[:, 1] < -20); b = b[m[b].all(1)]; n = len(V); q = b.ravel(); j = np.arange(len(q)).reshape(-1, 2)+n; W_ = V[q]+A([0, 6*Q, 0]); p['V'] = np.r_[V, W_]
        for z in ('N', 'UV', 'px', 'hang', 'bi'):
            if z in p and len(p[z]) == n: p[z] = np.r_[p[z], p[z][q]]
        f = np.r_[np.c_[b, j[:, 1]], np.c_[b[:, 0], j[:, 1], j[:, 0]]]; p['F'] = np.r_[F, f, f[:, ::-1]]; print('穴の縁の壁', len(b))
off = np.cumsum([0]+[len(p['V']) for p in P]); cat = lambda k: np.concatenate([p[k] for p in P]); np.savez(f'{WORK}/yoko_parts{"_"+"_".join(ONLY) if ONLY else ""}.npz', V=cat('V'), F=np.concatenate([p['F']+o for p, o in zip(P, off)]).astype(np.int32), N=cat('N'), uv=cat('px')/T, part=np.concatenate([np.full(len(p['V']), i) for i, p in enumerate(P)]), fpart=np.concatenate([np.full(len(p['F']), i) for i, p in enumerate(P)]), hang=np.concatenate([p.get('hang', np.full((len(p['V']), 3), -1.)) for p in P]), bi=np.concatenate([p.get('bi', np.full(len(p['V']), -1)) for p in P]), names=[p['name'] for p in P], w=[p['w'] for p in P], tex=[p['tex'] for p in P], mat=[p['mat'] for p in P])
from collections import Counter; k = Counter(); [k.update({p['tex']: len(p['F'])}) for p in P]; print(dict(k), sum(k.values()))
