"""刀に宿る神（鳴神・底守・雨姫・灯守）を、三面図（art/raw/kami_*.jpg）から立体にする。
python tools/kami_make.py 刀 [look] → art/rbx/kami_<刀>.glb, art/rbx/tex/kami_<刀>.png, rbx/src/shared/Kamisama.luau の一行
単位は三面図の点。x=正面図の右, y=奥, z=上（地面 550 が 0）。色は、三面図の正面・背・横をそのまま写す。描かれていない所だけ、近くの地の色"""
import os, sys, cv2, json, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sculpt as sc
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); G = 550
A = lambda *a: np.array(a, float)
def smo(L, n=6):
    L = [np.array(q, float) for q in L]; L = [L[0]]+L+[L[-1]]; o = [.5*(2*b+(c-a)*t+(2*a-5*b+4*c-e)*t*t+(-a+3*b-3*c+e)*t**3) for a, b, c, e in zip(L, L[1:], L[2:], L[3:]) for t in np.linspace(0, 1, n, endpoint=False)]; return np.array(o+[L[-2]])
def nz(v): return v/(np.linalg.norm(v, axis=-1, keepdims=True)+1e-9)
class Zu:       # 一柱ぶん。cx: 正面・横・背の中心の点, yo: 横の図の、奥行き 0 の所
    def __init__(s, n, cf, cs, cb):
        s.n, s.cf, s.cs, s.cb, s.P = n, cf, cs, cb, {}
        im = cv2.imread(f'{R}/art/raw/kami_{n}.jpg'); s.im = im; lab = cv2.cvtColor(im, cv2.COLOR_BGR2LAB).astype(float); bg = lab[8:40, 8:1016].reshape(-1, 3).mean(0); d = np.linalg.norm(lab-bg, axis=2); m = (d > 11).astype(np.uint8); m[G-22:] = 0; m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8)); n_, l, st, _ = cv2.connectedComponentsWithStats(1-m, connectivity=4); m[np.isin(l, [i for i in range(1, n_) if st[i, 4] < 1500 and np.median(d[l == i]) > 5.5])] = 1; s.m = m      # 白い顔や太鼓の皮は、線で囲まれた小さな穴として塗りつぶす
        if n == 'kaminari':      # 羽衣は別に作るので、鎧の上からは消す。煙のすき間の地の色も、体に写さない
            h = cv2.cvtColor(im, cv2.COLOR_BGR2HSV); y, x = np.mgrid[0:576, 0:1024]; w = (h[..., 2] > 132) & (h[..., 1] < 58) & (s.m > 0) & (y > 168) & (y < 440); ok = np.zeros_like(w)
            for c in (cf, cb): ok |= (abs(x-c) > 30) & (abs(x-c) < 108) & ~((c == cb) & (y < 245) & (abs(x-c) < 92)) & ~((y < 165) & (abs(x-c) > 70))
            ok |= (x > cs-18) & (x < cs+52); w = cv2.morphologyEx((w & ok).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)); _, l, st, _ = cv2.connectedComponentsWithStats(w); w = cv2.dilate((w > 0).astype(np.uint8)*(st[l, 4] > 90).astype(np.uint8), np.ones((5, 5), np.uint8)); t = im.copy()
            for c, a, b in ((cf, 0, 330), (cb, 620, 1024), (cs, 410, 620)):
                xx = np.arange(a, b); d = np.full(len(xx), 17) if c == cs else np.where(xx > c, 17, -17); t[:, a:b] = im[:, np.clip(xx+d, 0, 1023)]
            k_ = cv2.GaussianBlur(w.astype(float), (0, 0), .9)[..., None]; v = cv2.dilate(w, np.ones((3, 3), np.uint8)); q = (cv2.cvtColor(t, cv2.COLOR_BGR2HSV)[..., 2] > 132) & (v > 0); t = cv2.inpaint(t, q.astype(np.uint8), 4, cv2.INPAINT_TELEA); s.im = (im*(1-k_)+t*k_).astype(np.uint8); s.m[(y > 372) & (h[..., 2] > 150)] = 0
    def X(s, x, y): return float(x)-s.cf, G-float(y)      # 正面図の点 → x, z
    def add(s, name, V, F, k=None, ita=False):
        V, F = np.array(V, float), np.array(F, np.int32)
        if not ita and outward(V, F) < 0: F = F[:, ::-1]
        s.P.setdefault(name, []).append((np.array(V, float), np.array(F, np.int32), k)); return s
    def f(s, name, h=2., blur=.55, keep=200, k=None):      # 彫る場を開く
        return Hori(s, name, h, blur, keep, k)
    # 管：曲線に沿う。r は太さ（数か並び）、sq: 平たさ、up: 平たい向き
    def tube(s, name, P, r, n=8, sq=1., up=(0, 0, 1), cap=True, k=None):
        P = np.array(P, float); r = np.broadcast_to(r, len(P)); d = nz(np.gradient(P, axis=0)); V, F = [], []
        for i in range(len(P)):
            a = nz(np.cross(d[i], up)); a = a if np.linalg.norm(a) > .1 else A(1, 0, 0); b = np.cross(a, d[i])
            for j in range(n): t = j/n*2*np.pi; V.append(P[i]+a*np.cos(t)*r[i]+b*np.sin(t)*r[i]*sq)
        for i in range(len(P)-1):
            for j in range(n): q, w = i*n+j, i*n+(j+1) % n; F += [[q, w, w+n], [q, w+n, q+n]]
        if cap: V += [P[0], P[-1]]; e = len(V); L = (len(P)-1)*n; F += [[e-2, (j+1) % n, j] for j in range(n)]+[[e-1, L+j, L+(j+1) % n] for j in range(n)]
        return s.add(name, V, F, k)
    def drum(s, name, c, ax, r, w, n=18, k=None, prof=((-1, .90), (-.86, 1.), (0, 1.04), (.86, 1.), (1, .90))):      # 太鼓・輪の板
        c, ax = A(*c), nz(A(*ax)); a = nz(np.cross(ax, (0, 0, 1.))) if abs(ax[2]) < .9 else A(1, 0, 0); b = np.cross(a, ax); V, F = [], []
        for h, q in prof:
            for j in range(n): t = j/n*2*np.pi; V.append(c+ax*h*w+(a*np.cos(t)+b*np.sin(t))*r*q)
        m = len(prof)
        for i in range(m-1):
            for j in range(n): q, e = i*n+j, i*n+(j+1) % n; F += [[q, e, e+n], [q, e+n, q+n]]
        V += [c-ax*w, c+ax*w]; e = len(V); F += [[e-2, (j+1) % n, j] for j in range(n)]+[[e-1, (m-1)*n+j, (m-1)*n+(j+1) % n] for j in range(n)]
        return s.add(name, V, F, k)
    def ring(s, name, c, ax, r, w, t, n=48, k=None, sq=None):      # 輪。w: 太さの半分（半径の向き）, t: 厚みの半分
        c, ax = A(*c), nz(A(*ax)); a = nz(np.cross(ax, (0, 0, 1.))) if abs(ax[2]) < .9 else A(1, 0, 0); b = np.cross(a, ax); V, F = [], []
        pr = [(-w, -t*.8), (-w*.8, -t), (w*.8, -t), (w, -t*.8), (w, t*.8), (w*.8, t), (-w*.8, t), (-w, t*.8)]; m = 8
        for j in range(n):
            u = j/n*2*np.pi; d = a*np.cos(u)+b*np.sin(u); V += [c+d*(r+p)+ax*q for p, q in pr]
        for j in range(n):
            for i in range(m): q, e = j*m+i, j*m+(i+1) % m; q2, e2 = ((j+1) % n)*m+i, ((j+1) % n)*m+(i+1) % m; F += [[q, e, e2], [q, e2, q2]]
        return s.add(name, V, F, k)
    # 図の輪郭のままの板。poly: 図の点, view: f/b, dep(x, z): 奥行き, th: 厚みの半分
    def board(s, name, poly, view, dep, th=1.2, step=4., k=None, mir=False):
        S = 4; M = np.zeros((576*S, 1024*S), np.uint8); cv2.fillPoly(M, [(np.array(poly)*S).astype(np.int32)], 1); M2 = cv2.resize(s.m, None, fx=S, fy=S, interpolation=cv2.INTER_CUBIC); M = cv2.morphologyEx(M & M2, cv2.MORPH_OPEN, np.ones((5, 5), np.uint8)); M = cv2.erode(M, np.ones((3, 3), np.uint8))
        n_, l, st, _ = cv2.connectedComponentsWithStats(M); M = (np.isin(l, [i for i in range(1, n_) if st[i, 4] > 900])).astype(np.uint8)
        y, x = np.nonzero(M); x0, y0, x1, y1 = x.min()-2, y.min()-2, x.max()+3, y.max()+3; c = M[y0:y1, x0:x1]; q = step*S
        D = cv2.distanceTransform(c, cv2.DIST_L2, 5); cs, hi = cv2.findContours(c, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE); from scipy.spatial import Delaunay
        B = [p[::max(1, int(q*.55)), 0] for p in cs if len(p) > 12]; gy, gx = np.mgrid[q/2:c.shape[0]:q, q/2:c.shape[1]:q]; gx[1::2] += q/2; g = np.stack([gx, gy], 2).reshape(-1, 2); gi = g.astype(int); ok = (gi[:, 0] < c.shape[1]); g, gi = g[ok], gi[ok]; g = g[D[gi[:, 1], gi[:, 0]] > q*.55]
        W = np.vstack(B+[g]).astype(float); T = Delaunay(W).simplices; ce = W[T].mean(1).astype(int); T = T[c[ce[:, 1], ce[:, 0]] > 0]; e = np.array([np.linalg.norm(W[T[:, i]]-W[T[:, (i+1) % 3]], axis=1) for i in range(3)]).max(0); T = T[e < q*3.2]
        px, py = (W[:, 0]+x0)/S, (W[:, 1]+y0)/S; X = (px-s.cf) if view == 'f' else (s.cb-px); Z = G-py; Y = np.array([dep(a, b) for a, b in zip(X, Z)]); nb = sum(len(b) for b in B); tt = np.r_[np.full(nb, .25), np.ones(len(W)-nb)]*th
        for sg in ((1, -1) if mir else (1,)):
            V = np.vstack([np.stack([X*sg, Y-tt, Z], 1), np.stack([X*sg, Y+tt, Z], 1)]); m = len(W); F = [T, T[:, ::-1]+m]; i0 = 0
            a_, b_ = V[T[:, 1]]-V[T[:, 0]], V[T[:, 2]]-V[T[:, 0]]
            if np.cross(a_, b_)[:, 1].mean() > 0: F = [T[:, ::-1], T+m]
            s.add(name, V, np.vstack(F), k or view, True)
        return s
class Hori(sc.Field):
    def __init__(s, zu, name, h, blur, keep, k): s.zu, s.name, s.blur, s.keep, s.k, s.q, s.hh = zu, name, blur, keep, k, [], h
    def __enter__(s): return s
    def __getattribute__(s, n):
        if n in ('ell', 'cap', 'loft', 'path'): return lambda *a, **k: object.__getattribute__(s, 'q').append((n, a, k))
        return object.__getattribute__(s, n)
    def __exit__(s, *e):
        if e[0]: return False
        lo, hi = [], []
        for n, a, k in s.q:
            if n == 'ell': p = [np.array(a[0], float)]; r = [max(a[1])]*1
            elif n == 'cap': p = [np.array(a[0], float), np.array(a[1], float)]; r = [max(a[2], a[3])*max(1, k.get('sq', 1))]*2
            elif n == 'path': p = [np.array(q, float) for q in a[0]]; r = [float(np.max(a[1]))]*len(p)
            else: p = [A(q[0], q[1], q[2]) for q in a[0]]; r = [max(q[3], q[4]) for q in a[0]]
            for c, w in zip(p, r):
                for sg in ((1, -1) if k.get('mir', n != 'path') else (1,)): lo.append(c*[sg, 1, 1]-w); hi.append(c*[sg, 1, 1]+w)
        F = sc.Field(np.min(lo, 0)-8, np.max(hi, 0)+8, s.hh)
        for n, a, k in s.q: getattr(F, n)(*a, **k)
        V, T = F.mesh(s.blur); V, T = sc.clean(V, T, s.keep); s.zu.add(s.name, V, T[:, ::-1] if outward(V, T) < 0 else T, s.k); return False
def outward(V, F): a, b, c = V[F[:, 0]], V[F[:, 1]], V[F[:, 2]]; return np.einsum('ij,ij->i', a, np.cross(b, c)).sum()
def herasu(V, F, n):      # 面を減らす
    if len(F) <= n: return V, F
    import bpy
    me = bpy.data.meshes.new('t'); me.from_pydata(V.tolist(), [], F.tolist()); o = bpy.data.objects.new('t', me); bpy.context.collection.objects.link(o); m = o.modifiers.new('d', 'DECIMATE'); m.ratio = n/len(F); e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles()
    v = np.array([q.co[:] for q in e.vertices]); f = np.array([t.vertices[:] for t in e.loop_triangles], np.int32); bpy.data.objects.remove(o); return v, f
def rinkaku(s, name, z0, z1, kuchi=None, w=9.):      # 顔の真ん中の出っぱりを、横の図の輪郭に合わせる。kuchi: 開いた口の高さ（上下の唇からつなぐ）
    V, F, k = s.P[name][-1]; V = V.copy(); zs = np.arange(z0, z1+.1, 1.); d = []
    for z in zs:
        r = s.m[int(round(G-z)), s.cs-60:s.cs]; t = np.nonzero(r)[0]; q = V[(np.abs(V[:, 0]) < 3) & (np.abs(V[:, 2]-z) < 1.3) & (V[:, 1] < -5)]; d.append(np.clip(t[0]-60+.5-q[:, 1].min(), -9, 9) if len(t) and len(q) else np.nan)
    d = np.array(d); bad = np.isnan(d)
    if kuchi: bad |= (zs > kuchi[0]) & (zs < kuchi[1])
    d = np.interp(zs, zs[~bad], d[~bad]); d = np.convolve(np.pad(d, 1, 'edge'), [.25, .5, .25], 'valid'); g = np.interp(V[:, 2], np.r_[z0-5, zs, z1+5], np.r_[0, d, 0])
    V[:, 1] += g*np.exp(-(V[:, 0]/np.interp(V[:, 2], [390, 402], [w, w*1.9]))**2)*np.clip((-V[:, 1]-4)/12, 0, 1); s.P[name][-1] = (V, F, k)
def kao(s, v, f, vn):      # 顔だけの絵：真ん中から見回した向き×高さ。正面と横の図を、目印をそろえて溶け合わせる。返す: 使う面, その UV
    x0, y0, W, H, z0, z1, yc, L = s.kao; an = lambda p: np.degrees(np.arctan2(p[:, 0], -(p[:, 1]-yc))); a = an(v); uv = np.stack([x0+(v[:, 2]-z0)/(z1-z0)*W, y0+(a+100)/200*H], 1)
    T = v[f]; ok = (np.abs(a[f]).max(1) < 86) & (T[..., 2].min(1) > z0+.5) & (T[..., 2].max(1) < z1-.5); R_ = np.hypot(v[:, 0], v[:, 1]-yc); Z, at, fid = sc.raster((uv-[x0, y0]).astype(np.float64), -R_.astype(np.float64), f[ok], np.hstack([v, vn]), W, H); m = fid >= 0
    lab = cv2.distanceTransformWithLabels((~m).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)[1]; ys, xs = np.nonzero(m); t = np.zeros(lab.max()+1, int); t[lab[ys, xs]] = np.arange(len(ys)); at = at[ys[t[lab]], xs[t[lab]]]; p, n = at[..., :3], nz(cv2.GaussianBlur(at[..., 3:].astype(np.float32), (0, 0), 1.6))
    th = np.abs(np.degrees(np.arctan2(p[..., 0], -(p[..., 1]-yc)))); d = np.zeros((H, W)); w_ = np.full((H, W), 1e-3)      # 目印（x, z, 横の図の奥行き）へ、横の図をずらす
    fr = v[(v[:, 1] < yc)]
    for x, z, y in L:
        q = np.abs(np.abs(fr[:, 0])-x)+np.abs(fr[:, 2]-z); e = y-np.median(fr[np.argsort(q)[:5], 1]); g = np.exp(-((np.abs(p[..., 0])-x)**2+(p[..., 2]-z)**2)/2/5.**2); d += g*e; w_ += g
    d = d/np.maximum(w_, .6)*np.clip((84-th)/24, 0, 1); im = e_(s).astype(np.float32); K = 1024/576; sm = lambda a, b: cv2.remap(im, a.astype(np.float32), (b*K).astype(np.float32), cv2.INTER_CUBIC)
    A_ = sm(s.cf+p[..., 0], G-p[..., 2]); B_ = sm(s.cs+np.maximum(p[..., 1]+d, s.hashi(p[..., 2])), G-p[..., 2]); az = np.degrees(np.arctan2(np.abs(n[..., 0]), np.maximum(-n[..., 1], 1e-3))); w = np.clip((az-38)/26, 0, 1); w = np.maximum(w, np.clip((th-44)/18, 0, 1)); w = w*w*(3-2*w); w = cv2.GaussianBlur(w.astype(np.float32), (0, 0), 1.)[..., None]
    s.kaoT = (x0, y0, np.clip(A_*(1-w)+B_*w, 0, 255).astype(np.uint8)); return ok, uv
def nuru(s, budget, jiji):      # 色を写す。budget: 部品ごとの面の数。jiji(name, c): 描かれていない所の、地の絵の範囲（図の点 x0, y0, x1, y1）
    Q = {}
    for n, L in s.P.items():
        tot = sum(len(f) for _, f, _ in L); b = budget.get(n, 9000); fix = sum(len(f) for _, f, _ in L if len(f) < 2500); r = min(1., max(.02, (b-fix)/max(1, tot-fix))); Q[n] = [(*(herasu(v, f, int(len(f)*r)) if len(f) >= 2500 else (v, f)), k) for v, f, k in L]
    VW = dict(f=(lambda V: np.stack([s.cf+V[:, 0], G-V[:, 2]], 1), lambda V: V[:, 1], A(0, -1, 0)), b=(lambda V: np.stack([s.cb-V[:, 0], G-V[:, 2]], 1), lambda V: -V[:, 1], A(0, 1, 0)), s=(lambda V: np.stack([s.cs+V[:, 1], G-V[:, 2]], 1), lambda V: -V[:, 0], A(1, 0, 0)), t=(lambda V: np.stack([s.cs+V[:, 1], G-V[:, 2]], 1), lambda V: V[:, 0], A(-1, 0, 0)))
    av, af, o = [], [], 0
    for L in Q.values():
        for v, f, k in L: av.append(v); af.append(f+o); o += len(v)
    av, af = np.vstack(av), np.vstack(af); ZB = {}
    for w, (uv, dp, _) in VW.items(): ZB[w] = sc.raster(uv(av).astype(np.float64), dp(av).astype(np.float64), af, np.zeros((len(av), 1)), 1024, 576)[0]
    d2 = cv2.erode(s.m, np.ones((5, 5), np.uint8)); out = {}
    for n, L in Q.items():
        VV, UU, FF, NN, o = [], [], [], [], 0
        for ip, (v, f, k) in enumerate(L):
            fn = nz(np.cross(v[f[:, 1]]-v[f[:, 0]], v[f[:, 2]]-v[f[:, 0]])); vn = sc.normals(v, f); c = v[f].mean(1); best = np.full(len(f), -1.); ch = np.full(len(f), '-', object)
            sn = nz(vn[f].mean(1))
            for w, (uv, dp, d) in VW.items():
                u = uv(c); i = np.clip(u.round().astype(int), 0, [1023, 575]); see = dp(c) < ZB[w][i[:, 1], i[:, 0]]+5; ins = d2[i[:, 1], i[:, 0]] > 0; sco = (sn@d)*(1. if w in 'fb' else .62); sco = np.where(see & ins, sco, sco*.02-.04)
                if k and k[0] == '-': sco = np.full(len(f), -1.)
                elif k and k != '*': sco = np.full(len(f), 1. if w == k.lower() else -1.)
                m = sco > best; best[m] = sco[m]; ch[m] = w
            mu = bool(k) and k[0] == '-'; bad = np.ones(len(f), bool) if mu else (best < .1) & (not (k and k != '*'))
            if k is None and n in getattr(s, 'kaku', {}):      # 顔：向きの角度で、正面・横・背の絵を一度だけ切り替える（継ぎはぎにしない）
                K = s.kaku[n]; K = K if isinstance(K, tuple) else (K, None, 128, 0)      # (中心の奥行き, 正面の絵を使う角度, 背の絵を使う角度, 背の絵を使う高さの下限)
                th = np.degrees(np.arctan2(np.abs(c[:, 0]), -(c[:, 1]-K[0]))); ch = np.where(th < (K[1] if K[1] else np.interp(c[:, 2], [376, 384, 404, 412], [62, 70, 70, 50])), 'f', np.where(th > K[2], 'b', np.where(c[:, 0] > 0, 's', 't'))).astype(object); bad = np.zeros(len(f), bool)
                for w in 'fbst': u = VW[w][0](c); i = np.clip(u.round().astype(int), 0, [1023, 575]); bad |= (ch == w) & ((d2[i[:, 1], i[:, 0]] == 0) | ((w == 'b') & (c[:, 2] > 398 if s.n == 'kaminari' else c[:, 2] < K[3])))
            if k is None and n in getattr(s, 'kura', {}):      # 暗いはずの部品に写った、明るい物（顔・袖・地の色）は使わない
                hs = cv2.cvtColor(s.im, cv2.COLOR_BGR2HSV); lo, sa, *ws = s.kura[n]
                for w, (uv, _, _) in VW.items(): i = np.clip(uv(c).round().astype(int), 0, [1023, 575]); q = hs[i[:, 1], i[:, 0]]; bad |= (ch == w) & (q[:, 2] > lo) & (q[:, 1] < sa) & (not ws or w in ws[0])
            if k is None and n in getattr(s, 'ura', ()):      # 正面から見えない輪の面は、背の絵を裏から写す
                i = np.clip(VW['b'][0](c).round().astype(int), 0, [1023, 575]); q = bad & (np.abs(sn[:, 1]) > .5) & (d2[i[:, 1], i[:, 0]] > 0); ch[q] = 'b'; bad &= ~q
            bz = np.floor(c[:, 2]/24).astype(int)
            if n == 'Head' and ip == 0 and hasattr(s, 'kao'):
                kk, ku = kao(s, v, f, vn); ch = ch.copy(); ch[kk] = 'K'; bad = bad & ~kk
                q, inv = np.unique(f[kk], return_inverse=True); VV.append(v[q]); NN.append(vn[q]); UU.append(ku[q]/1024); FF.append(inv.reshape(-1, 3)+o); o += len(q)
            for w in ['f', 'b', 's', 't']+[('-', z_) for z_ in np.unique(bz[bad])]:
                zz = None
                if isinstance(w, tuple): w, zz = w
                m = (ch == w) & ~bad if w != '-' else bad & (bz == zz)
                if not m.any(): continue
                q, inv = np.unique(f[m], return_inverse=True); p = v[q]
                if w == '-': x0, y0, x1, y1 = KIRE[k[1:]] if mu and k[1:] else KIRE[jiji(n, c[m].mean(0))] if isinstance(jiji(n, c[m].mean(0)), str) else jiji(n, c[m].mean(0)); ab = p/46.; a = np.abs(((ab[:, 0]*.9+ab[:, 1]) % 2)-1); b = np.abs((ab[:, 2] % 2)-1); u = np.stack([x0+a*(x1-x0), y0+b*(y1-y0)], 1)
                else: u = VW[w][0](p*[-1, 1, 1] if k == 'B' else p)
                VV.append(p); NN.append(vn[q]); UU.append(u/[1024, 576]); FF.append(inv.reshape(-1, 3)+o); o += len(q)
        out[n] = np.vstack(VV), np.vstack(FF).astype(np.int32), np.vstack(UU), np.vstack(NN)
    return out
# 無地の端切れ（図の上の余白に置く）。暗い色 → 明るい色
IRO = dict(hone=((70, 104, 128), (168, 200, 222)), wara=((34, 62, 84), (110, 162, 190)), shiro=((120, 120, 122), (236, 236, 238)), kinu=((150, 150, 152), (228, 226, 226)), kuro=((16, 14, 14), (52, 46, 46)), tetsu=((22, 22, 24), (74, 72, 76)), iwa=((38, 36, 34), (104, 100, 96)), gin=((120, 118, 116), (226, 224, 220)), ito=((40, 30, 52), (170, 166, 176)), hi=((60, 130, 226), (190, 236, 255)), ki=((40, 62, 84), (92, 128, 158)), sumi=((6, 6, 10), (14, 24, 48)), mura=((56, 30, 50), (96, 56, 84)), beni=((22, 16, 60), (52, 40, 132)))
KIRE = {k: (6+i*72+5, 5, 6+i*72+61, 21) for i, k in enumerate(IRO)}
def e_(s, k=1.):      # 図の背景を、縁の色でうめて、少し締める
    im = s.im.copy(); m = cv2.erode(s.m, np.ones((3, 3), np.uint8)); _, l = cv2.distanceTransformWithLabels(1-m, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); ys, xs = np.nonzero(m); t = np.zeros(l.max()+1, int); t[l[ys, xs]] = np.arange(len(ys)); q = t[l]; D = cv2.distanceTransform(1-m, cv2.DIST_L2, 5); im = np.where((D > 7)[..., None], np.array([58, 56, 56], np.uint8), im[ys[q], xs[q]]); rg = np.random.default_rng(1)
    for i, (a, b) in enumerate(IRO.values()): n = cv2.GaussianBlur(rg.random((26, 72)), (0, 0), 1.1, sigmaY=5); n = (n-n.min())/(n.max()-n.min()); im[0:26, 6+i*72:min(1024, 78+i*72)] = (np.array(a)+(np.array(b)-np.array(a))*n[..., None])[:, :1024-6-i*72]
    im = cv2.resize(im, (1024, 1024), interpolation=cv2.INTER_LANCZOS4); im = np.clip(im.astype(float)+.6*(im.astype(float)-cv2.GaussianBlur(im, (0, 0), 1.6)), 0, 255).astype(np.uint8)
    if hasattr(s, 'kaoT'): x, y, t = s.kaoT; im[y:y+t.shape[0], x:x+t.shape[1]] = t
    return im
def dasu(s, out):
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True); T = {}
    for n, (V, F, U, N) in out.items():
        me = bpy.data.meshes.new(n); me.from_pydata((V/100).tolist(), [], F.tolist()); uv = me.uv_layers.new(); uv.data.foreach_set('uv', np.stack([U[F.ravel(), 0], 1-U[F.ravel(), 1]], 1).ravel()); me.polygons.foreach_set('use_smooth', [True]*len(F)); me.normals_split_custom_set_from_vertices(N.tolist()); o = bpy.data.objects.new(f'{s.n}_{n}', me); bpy.context.collection.objects.link(o); o.select_set(True)
        lo, hi = V.min(0)/100, V.max(0)/100; T[n] = [round(float(x), 4) for x in np.r_[(lo+hi)/2, hi-lo]]
    bpy.ops.export_scene.gltf(filepath=f'{R}/art/rbx/kami_{s.n}.glb', use_selection=True, export_materials='NONE', export_tangents=False)
    t = e_(s); h = cv2.cvtColor(t, cv2.COLOR_BGR2HSV).astype(float); k = dict(kaminari=(h[..., 0] > 12) & (h[..., 0] < 32) & (h[..., 1] > 80) & (h[..., 2] > 172) | (h[..., 0] > 112) & (h[..., 0] < 142) & (h[..., 1] > 95) & (h[..., 2] > 120), naraku=(h[..., 0] > 90) & (h[..., 0] < 115) & (h[..., 1] > 95) & (h[..., 2] > 170), ieji=(h[..., 0] > 8) & (h[..., 0] < 32) & (h[..., 2] > 225) & ((h[..., 1] > 62) & (np.mgrid[0:1024, 0:1024][0] < 560) | (h[..., 1] > 130) | (np.mgrid[0:1024, 0:1024][0] < 48)), namidaame=h[..., 0] < 0)[s.n]
    if s.n == 'kaminari': k |= (h[..., 0] > 112) & (h[..., 0] < 142) & (h[..., 1] > 90) & (h[..., 2] > 88); x, y, q = s.kaoT; w = np.zeros(k.shape, bool); w[y+70:y+q.shape[0]-70, x+66:x+84] = 1; w &= (h[..., 2] > 205) & (h[..., 1] < 45)
    if s.n == 'kaminari': k[:, :] &= ~((np.mgrid[0:1024, 0:1024][0] < 420) & (cv2.blur(t.max(2), (25, 25)) > 128)); k |= w      # 神の目も光る
    if s.n != 'namidaame': cv2.imwrite(f'{R}/art/rbx/kami_{s.n}_glow.png', (t*cv2.GaussianBlur(k.astype(float), (0, 0), 1.2)[..., None]).astype(np.uint8))
    cv2.imwrite(f'{R}/art/rbx/kami_{s.n}_color.png', t)
    p = f'{R}/rbx/src/shared/Kamisama.luau'; L = dict(l.split(' = ', 1) for l in open(p).read().split('\n') if l.startswith('\t') and ' = {' in l) if os.path.exists(p) else {}
    L['\t'+s.n] = '{ '+', '.join(f'{k} = {{ {", ".join(str(x) for x in v)} }}' for k, v in T.items())+' },'
    open(p, 'w').write('--!strict\n-- 刀に宿る神の、部品の中心と大きさ（x, 奥, 高さ。1 = 三面図の百点）。tools/kami_make.py が書く\nreturn {\n'+'\n'.join(f'{k} = {v}' for k, v in sorted(L.items()))+'\n}\n')
    print(s.n, {k: len(v[1]) for k, v in out.items()}, flush=True)
def miru(s, out, path, H=900):      # 立体を、正面・左前・横・背から見て、三面図と並べる
    tex = s.tex if hasattr(s, 'tex') else e_(s); rows = []; V, F, U, N, o = [], [], [], [], 0
    for v, f, u, n in out.values(): V.append(v); F.append(f+o); U.append(u); N.append(n); o += len(v)
    V, F, U, N = np.vstack(V), np.vstack(F), np.vstack(U), np.vstack(N); k = H/580
    for deg in (0, 35, -90, 180, 215):
        a = np.radians(deg); M = np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]]); v, n = V@M.T, N@M.T; W = int(H*.72); uv = np.stack([W/2+v[:, 0]*k, H-20-v[:, 2]*k], 1)
        zb, at, fid = sc.raster(uv, v[:, 1], F, np.hstack([U, n]), W, H); c = cv2.remap(tex, (at[..., 0]*1024).astype(np.float32), (at[..., 1]*1024).astype(np.float32), cv2.INTER_LINEAR); l = np.clip(nz(at[..., 2:])@nz(A(-.4, -.7, .6)), 0, 1)[..., None]*.75+.5; c = np.where(fid[..., None] >= 0, np.clip(c*l, 0, 255), 70); rows.append(c.astype(np.uint8))
    cv2.imwrite(path, np.hstack(rows))
