"""出来た立体を、設計図と同じ向きで絵にする（絵を貼り、透ける毛も重ねる）"""
import os, sys, numpy as np, cv2
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import yoko_sk as Y
from sculpt import raster
A = np.array; ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); nz = lambda v: v/(np.linalg.norm(v, axis=-1, keepdims=True)+1e-9)
import numba
@numba.njit(cache=True)
def blend(out, zb, xy, d, uv, nr, F, ims, light):
    """奥から順に三角形を塗り重ねる（透ける毛）"""
    Hh, Ww = zb.shape; T0 = ims[0].shape[0]
    for t in range(len(F)):
        a, b, c = F[t]; x0, y0 = xy[a]; x1, y1 = xy[b]; x2, y2 = xy[c]; D = (x1-x0)*(y2-y0)-(x2-x0)*(y1-y0)
        if abs(D) < 1e-9: continue
        ux = ((uv[b, 0]-uv[a, 0])*(y2-y0)-(uv[c, 0]-uv[a, 0])*(y1-y0))/D; uy = ((uv[c, 0]-uv[a, 0])*(x1-x0)-(uv[b, 0]-uv[a, 0])*(x2-x0))/D; vx = ((uv[b, 1]-uv[a, 1])*(y2-y0)-(uv[c, 1]-uv[a, 1])*(y1-y0))/D; vy = ((uv[c, 1]-uv[a, 1])*(x1-x0)-(uv[b, 1]-uv[a, 1])*(x2-x0))/D
        r_ = max(ux*ux+vx*vx, uy*uy+vy*vy)*T0*T0; lv = min(max(int(.5*np.log2(max(r_, 1e-6))+.5), 0), len(ims)-1); im = ims[lv]; T = im.shape[0]      # 遠い時は小さくした絵を使う（ゲームと同じ）
        for j in range(max(0, int(np.ceil(min(y0, y1, y2)))), min(Hh-1, int(max(y0, y1, y2)))+1):
            for i in range(max(0, int(np.ceil(min(x0, x1, x2)))), min(Ww-1, int(max(x0, x1, x2)))+1):
                w1 = ((i-x0)*(y2-y0)-(x2-x0)*(j-y0))/D; w2 = ((x1-x0)*(j-y0)-(i-x0)*(y1-y0))/D; w0 = 1-w1-w2
                if w0 < 0 or w1 < 0 or w2 < 0: continue
                if w0*d[a]+w1*d[b]+w2*d[c] > zb[j, i]+.15: continue
                u = (w0*uv[a, 0]+w1*uv[b, 0]+w2*uv[c, 0])*T-.5; v = (w0*uv[a, 1]+w1*uv[b, 1]+w2*uv[c, 1])*T-.5; ui = min(max(int(u), 0), T-2); vi = min(max(int(v), 0), T-2); fu = u-ui; fv = v-vi; s = im[vi, ui]*(1-fu)*(1-fv)+im[vi, ui+1]*fu*(1-fv)+im[vi+1, ui]*(1-fu)*fv+im[vi+1, ui+1]*fu*fv; al = s[3]/255
                if al < .02: continue
                nx = w0*nr[a, 0]+w1*nr[b, 0]+w2*nr[c, 0]; ny = w0*nr[a, 1]+w1*nr[b, 1]+w2*nr[c, 1]; nz_ = w0*nr[a, 2]+w1*nr[b, 2]+w2*nr[c, 2]
                if ny > 0: nx, ny, nz_ = -nx, -ny, -nz_
                l = min(max(-ny*.7+nz_*.45-nx*.3, 0.), 1.); l = 1-light+light*(.45+.85*l)
                for q in range(3): out[j, i, q] = out[j, i, q]*(1-al)+s[q]*l*al
class Scene:
    def __init__(s, npz):
        k = np.load(npz); s.V, s.F, s.N, s.uv, s.fp = k['V'].astype(float), k['F'], k['N'].astype(float), k['uv'], k['fpart']; s.tex = [str(x) for x in k['tex']]; s.names = [str(x) for x in k['names']]; s.im = {}; s.nm = {}
        for t in set(s.tex): e = 'png' if t == 'hair' else 'jpg'; i = cv2.imread(f'{ROOT}/art/tex/yoko_{t}_color.{e}', -1).astype(np.float32); s.im[t] = i if i.shape[2] == 4 else np.dstack([i, np.full(i.shape[:2], 255, np.float32)]); s.nm[t] = cv2.imread(f'{ROOT}/art/tex/yoko_{t}_normal.png').astype(np.float32)[..., ::-1]/127.5-1
        s.ft = A(s.tex)[s.fp]; pt = k['part']; s.ushi = [i for i, n in enumerate(s.names) if n[:4] == 'fuda' and n[4:].isdigit() and k['hang'][pt == i][0, 0] == 0]      # 後ろの毛束
    def kigae(s, n):
        """服の絵を、着せ替えの物にする"""
        i = cv2.imread(f'{ROOT}/art/tex/yoko_{n}_color.jpg').astype(np.float32); s.im['body'] = np.dstack([i, np.full(i.shape[:2], 255, np.float32)]); s.nm['body'] = cv2.imread(f'{ROOT}/art/tex/yoko_{n}_normal.png').astype(np.float32)[..., ::-1]/127.5-1; return s
    def mip(s):
        if not hasattr(s, '_mip'):
            i = s.im['hair']; o = [i]
            for _ in range(4): p = i.copy(); p[..., :3] *= p[..., 3:]/255+1e-3; q = cv2.resize(p, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA); q[..., :3] /= q[..., 3:]/255+1e-3; q = np.ascontiguousarray(q); o.append(q); i = q
            s._mip = tuple(np.ascontiguousarray(q.astype(np.float32)) for q in o)
        return s._mip
    def shot(s, yaw, k, w, h, cz, cx=0., light=.35, V=None, N=None, pitch=0., bg=228, aa=2, lay=6):
        V = s.V if V is None else V; N = s.N if N is None else N; k, W, H = k*aa, w*aa, h*aa; a, b = np.radians(yaw), np.radians(pitch); c, q = np.cos(a), np.sin(a); R = A([[c, q, 0], [-q, c, 0], [0, 0, 1]]); Rp = A([[1, 0, 0], [0, np.cos(b), np.sin(b)], [0, -np.sin(b), np.cos(b)]]); R = Rp @ R; P = (V-[0, 0, cz]) @ R.T; M = N @ R.T; xy = np.c_[(P[:, 0]-cx)*k+W/2+.00137, H/2-P[:, 2]*k+.00171]; d = P[:, 1]
        fn = np.cross(P[s.F[:, 1]]-P[s.F[:, 0]], P[s.F[:, 2]]-P[s.F[:, 0]]); hair = s.ft == 'hair'; vis = (fn[:, 1] < 0) | hair; at = np.c_[s.uv, M].astype(float); out = np.full((H, W, 3), float(bg), np.float32); zb = np.full((H, W), 1e9)
        def layer(F, ft):
            z, q_, f = raster(xy.astype(float), d.astype(float), F.astype(np.int32), at, W, H); m = f >= 0; col = np.zeros((H, W, 4), np.float32); t_ = np.where(m, f, 0)
            for t in np.unique(ft): g = m & (ft[t_] == t); im = s.im[t]; T = im.shape[0]; mx, my = (q_[..., 0]*T).astype(np.float32), (q_[..., 1]*T).astype(np.float32); smp = cv2.remap(im, mx, my, cv2.INTER_LINEAR); col[g] = smp[g]
            n = nz(q_[..., 2:5].astype(float)); n = np.where((n[..., 1] > 0)[..., None], n*A([-1, -1, -1]), n); l = 1-light+light*(.45+.85*np.clip(-n[..., 1]*.7+n[..., 2]*.45-n[..., 0]*.3, 0, 1)); col[..., :3] *= l[..., None]; return z, m, col, f
        o = vis & ~hair; z, m, col, _ = layer(s.F[o], s.ft[o]); out[m] = col[m][:, :3]; zb = np.where(m, z, 1e9); F, ft = s.F[hair & vis], s.ft[hair & vis]
        if len(F):      # 奥から順に重ねる
            fp = s.fp[hair & vis]; dm = np.bincount(fp, d[F].mean(1))/np.maximum(np.bincount(fp), 1); us = np.isin(fp, [i for i, n in enumerate(s.names) if n == 'fuda_us']); uk = np.isin(fp, s.ushi); dk = np.where(us, np.minimum(d[F].mean(1)-14, dm[fp[uk]].min()-1 if uk.any() else 1e9), dm[fp]); ok_ = ~us | (fn[hair & vis][:, 1] < 0); F, fp, dk = F[ok_], fp[ok_], dk[ok_]; od = np.lexsort((-d[F].mean(1), fp, -np.round(dk/1.)))      # 後ろ髪の表は、毛束の後に描く（ゲームでも三角形の順を毛束の後にし、裏は描かない）
            blend(out, zb, xy, d, s.uv.astype(float), M, F[od].astype(np.int64), s.mip(), light)
        return cv2.resize(out, (w, h), interpolation=cv2.INTER_AREA).clip(0, 255).astype(np.uint8)
def ref(im, q, cu, cv_, k, w, h, cx=0): R = cv2.imread(f'{ROOT}/art/raw/{im}'); sc = k*q; return cv2.warpAffine(R, np.float32([[sc, 0, w/2-cx*k-cu*sc], [0, sc, h/2-cv_*sc]]), (w, h), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)
CALM = dict(Thumb=[14, 4, 14, 14, 0], Index=[-7, 9, 15, 8], Middle=[-1, 12, 18, 9], Ring=[6, 15, 20, 10], Pinky=[14, 18, 21, 11])
def calm(s, g=CALM, turn=-5.):
    """力を抜いた手にする（見比べ用。立体そのものは変えない）"""
    import json, body_base as B; R = B.rig(); V0, W, H5 = R[0], R[4], R[5]; bi = np.load(os.environ['WORK']+'/yoko_parts.npz')['bi']; sk = B.Skin(V0, W, H5, {}); D = {n: np.eye(3) for n in B.NAMES}; P = {n: np.array(sk.rest(n), float) for n in B.NAMES}; pt = np.zeros(len(s.V), int); pt[s.F.ravel()] = np.repeat(s.fp, 3)
    for q in 'LR': D['Hand'+q] = B.axang(A([0, 1., 0]), turn*(1 if q == 'L' else -1)); sk.fingers(D, P, q, g)
    for nm in ('hand_L', 'hand_R'):
        k = np.flatnonzero(pt == s.names.index(nm)); b = bi[k]; m = nm[-1]; v = s.V[k]*(1 if m == 'L' else A([-1, 1, 1])); w = W[b]; s.V[k] = sk.skin(D, P, v if m == 'L' else v, w)*(1 if m == 'L' else A([-1, 1, 1]))
        f = s.F[s.fp == s.names.index(nm)]; fn = np.cross(s.V[f[:, 1]]-s.V[f[:, 0]], s.V[f[:, 2]]-s.V[f[:, 0]]); _, iv = np.unique(np.round(v, 2), axis=0, return_inverse=True); iv = iv.ravel(); n = np.zeros((iv.max()+1, 3)); mp = np.full(len(s.V), 0); mp[k] = iv; [np.add.at(n, mp[f[:, j]], fn) for j in range(3)]; s.N[k] = nz(n)[iv]
    return s


def heads(s, out, k=3.3, w=470, h=760, cz=758): o = [np.vstack([s.shot(y, k, w, h, cz), ref('yoko_head.jpg', Y.Q, cu, 137+(905-cz)/Y.Q, k, w, h)]) for y, cu in ((0, 179.5), (20, 505), (90, 818.5), (180, 1160))]; cv2.imwrite(out, np.hstack(o))
def body(s, out, k=.95, w=440, h=880): o = [np.hstack([s.shot(y, k, w, h, 450), ref('yoko_sheet.jpg', Y.K, cu, 719-450/Y.K, k, w, h)]) for y, cu in ((0, 337), (90, 672), (180, 1016))]; cv2.imwrite(out, np.hstack(o))
if __name__ == '__main__':
    W = os.environ['WORK']; s = Scene(W+'/yoko_parts.npz'); D = sys.argv[1]; heads(s, D+'/k_head.jpg'); body(s, D+'/k_body.jpg')
