"""髪を自動で外へ出す：体・顔・服の「内側」を立体のます目で調べ、入っている髪を面の外まで押し出す。服を替えても、同じ処理でその服に合わせる。
耳の後ろに隠す根元だけは、わざと中のままにする（出すと耳の上で浮く）。
使い方：soto(npz) で直して上書き／python tools/yoko_soto.py で、埋まりを測るだけ（単位は立体の長さ）"""
import os, sys, numpy as np, scipy.ndimage as ni
A = np.array; H = .8; LO, HI = A([-132., -78., 540.]), A([132., 96., 912.]); ss = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
KARADA = ('head', 'neck', 'mune', 'torso', 'sleeve', 'collar', 'eriin', 'eye', 'tail', 'band', 'knot')
def kami(n): return n.startswith('fuda') or n == 'bangs'
def men(d):
    """外からの距離（中は負）の、ます目"""
    nm = d['names'].astype(str); V, F = d['V'].astype(float), d['F'][np.isin(d['fpart'], [i for i, n in enumerate(nm) if n.startswith(KARADA)])]; t = V[F]; t = t[((t.max(1) > LO) & (t.min(1) < HI)).all(1)]; r = np.random.default_rng(0)
    a = np.linalg.norm(np.cross(t[:, 1]-t[:, 0], t[:, 2]-t[:, 0]), axis=1)/2; j = np.repeat(np.arange(len(t)), np.ceil(a/H**2*9).astype(int)+4); q = r.dirichlet((1, 1, 1), len(j)); p = np.concatenate([(t[j]*q[:, :, None]).sum(1), t.reshape(-1, 3)]); k = np.floor((p-LO)/H).astype(int); n = np.ceil((HI-LO)/H).astype(int); k = k[((k >= 0) & (k < n)).all(1)]; w = np.zeros(n, bool); w[tuple(k.T)] = True
    far = ni.distance_transform_edt(~w); fr = far > 2.2      # 細いすき間（襟と服の間など）は、中とみなす
    lb, _ = ni.label(fr); ids = np.unique(np.concatenate([lb[:, 0].ravel(), lb[:, -1].ravel(), lb[:, :, -1].ravel()])); out = np.isin(lb, ids[ids > 0]); out = (ni.distance_transform_edt(~out) <= 2.2) & ~w
    return ((ni.distance_transform_edt(out)-ni.distance_transform_edt(~out))*H).astype(np.float32)
def yomu(P, p): return ni.map_coordinates(P, ((p-LO)/H-.5).T, order=1, mode='nearest')
def mimi(p, V):
    """耳の後ろと耳の上に隠す根元：0=そのまま、1=外へ出す"""
    z0 = V['z']; y0 = V['y']; return 1-ss(p[:, 1], y0-13, y0-7)*ss(p[:, 2]-z0, -44, -34)*(1-ss(p[:, 2]-z0, 21, 27))*(1-ss(p[:, 1], y0+22, y0+30))
def basho(d):
    """耳の真ん中（いちばん横へ出ている所）"""
    nm = d['names'].astype(str); v = d['V'][d['part'] == list(nm).index('head')]; q = v[v[:, 0] > v[:, 0].max()-1.5]; return dict(y=float(q[:, 1].mean()), z=float(q[:, 2].mean()))
BC = A([(i/6, j/6, 1-(i+j)/6) for i in range(7) for j in range(7-i)])
def soto(fn, kai=14, q=.4):
    d = dict(np.load(fn)); nm = d['names'].astype(str); P = men(d); g = np.stack(np.gradient(ni.gaussian_filter(P, 1.3)), 0); E = basho(d); V = d['V'].astype(float); V0 = V.copy(); mae = hakaru(d, P, E)
    j = np.flatnonzero([kami(n) for n in nm]); F = d['F'][np.isin(d['fpart'], j)]; u, iv = np.unique(F, return_inverse=True); F = iv.reshape(-1, 3); X = V[u]; mg = q+.09*(d['part'][u] % 5); n = len(u); e_ = np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]); e_ = np.concatenate([e_, e_[:, ::-1]]); dg = np.maximum(np.bincount(e_[:, 0], minlength=n), 1)[:, None]
    nara = lambda x: np.stack([np.bincount(e_[:, 0], x[e_[:, 1], c], n) for c in range(3)], 1)/dg
    for _ in range(kai):
        D, W = np.zeros((n, 3)), np.zeros(n)
        for b in BC:      # 点と点の間も見る
            p = (X[F]*b[None, :, None]).sum(1); m = (mg[F]*b).sum(1); e = np.clip(m-yomu(P, p), 0, 4)*mimi(p, E)*((p > LO+3) & (p < HI-3)).all(1); h = np.flatnonzero(e > .02)
            if not len(h): continue
            G = np.stack([yomu(c, p[h]) for c in g], 1); G /= np.linalg.norm(G, axis=1)[:, None]+1e-6; S = G*e[h, None]
            for c in range(3):
                w = b[c]*e[h]
                if b[c] > .2: np.add.at(D, F[h, c], S*w[:, None]); np.add.at(W, F[h, c], w)
        if W.max() < 1e-3: break
        D /= np.maximum(W, 1e-6)[:, None]; k = nara(D); L = np.linalg.norm(D, axis=1); D = np.where((L > .02)[:, None], D, .5*k); X = X+D; dX = X-V[u]; l_ = np.linalg.norm(dX, axis=1)[:, None]; X = V[u]+dX*np.minimum(1, 5/np.maximum(l_, 1e-6))      # 一度に動かすのは5まで（それより深い束は、道の方を直す）。 隣も半分ついて行かせて、折れ目を作らない
    V[u] = X; d['V'] = V.astype(d['V'].dtype); np.savez(fn, **d); ato = hakaru(d, P, E); print('髪を外へ', os.path.basename(fn), f'埋まり {mae[0]:.2f}% → {ato[0]:.2f}%', '動かした最大', round(float(np.abs(V-V0).max()), 1), 'まだ深い束', ato[1][:6])
    if ato[0] > 1: print('SOTO_NOKORI 髪がまだ埋まっている')
def hakaru(d, P=None, E=None):
    """見える毛（抜きを除く）のうち、中に入っている割合。耳の後ろは数えない"""
    import cv2; T = cv2.imread(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/art/tex/yoko_hair_color.png', -1)[..., 3]; P = men(d) if P is None else P; E = E or basho(d); nm = d['names'].astype(str); j = np.flatnonzero([kami(n) for n in nm]); k = np.isin(d['fpart'], j); F, fp = d['F'][k], d['fpart'][k]; al = mm = 0; w = {}
    for b in BC:
        p = (d['V'][F]*b[None, :, None]).sum(1); u = ((d['uv'][F]*b[None, :, None]).sum(1)*T.shape[0]).astype(int).clip(0, T.shape[0]-1); o = (T[u[:, 1], u[:, 0]] > 128) & (mimi(p, E) > .9) & ((p > LO+3) & (p < HI-3)).all(1); s = yomu(P, p); al += o.sum(); h = o & (s < -.3); mm += h.sum()
        for q, x in zip(fp[h], s[h]): w[nm[q]] = min(w.get(nm[q], 0), round(float(x), 1))
    return mm/max(al, 1)*100, sorted(w.items(), key=lambda q: q[1])
if __name__ == '__main__':
    for f in sys.argv[2:] if sys.argv[1:2] == ['naosu'] else (): soto(os.environ['WORK']+f'/{f}.npz')
    for f in () if len(sys.argv) > 1 else ('yoko_parts', 'yoko_final'): r = hakaru(dict(np.load(os.environ['WORK']+f'/{f}.npz'))); print(f, f'埋まり {r[0]:.2f}%', '埋まった束', len(r[1]), r[1][:10])
