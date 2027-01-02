"""およう編二章の三体：上履き・跳び箱・段数え の形。四つ脚の板と金具の作りを借りる。
部品の名は「材の二文字＋骨の名」：Wd 階段の板, Bo 跳び箱の板, Ka 帆布の座, Hi 縄, Mt 鉄, Nu 上履きの布, Go ゴム, Ha 歯, It 糸, Me 目, Ya 闇。
段数えの脚は、指の無い折れた手すりの棒。上履きの口の中は布と暗い茶（肉に見せない）。単位は画素（x=本人の左, y=奥, z=上）"""
import numpy as np
from yotsuashi_shape import plank, disc, nz, LR
A = np.array; X, Z = A([1., 0, 0]), A([0, 0, 1.])
CXY = dict(uwabaki=dict(CX=368, SY=400, BX=250, H=.98/640, tris=9000, rough=.9, tex=1024), tobibako=dict(CX=378, SY=374, BX=278, H=2.3/704, tris=14000, rough=.8, tex=1024), dankazoe=dict(CX=284, SY=300, BX=250, H=3.5/640, tris=22000, rough=.85, tex=1024))


def slab(c, u, v, out, holes, t, ch=2.5):
    """穴のあいた板。c 中心, u/v 面の向き, out 外の輪郭(左回り), holes 穴の輪郭, t 半分の厚み"""
    from scipy.spatial import Delaunay; from mob_shape import vol
    u, v = nz(u), nz(v); w = np.cross(u, v); c = A(c, float)
    def dens(P, d): P = A(P, float); return A([P[i]+(P[(i+1) % len(P)]-P[i])*k/n for i in range(len(P)) for n in (max(1, int(np.ceil(np.linalg.norm(P[(i+1) % len(P)]-P[i])/d))),) for k in range(n)])
    def area(P): return .5*np.sum(P[:, 0]*np.roll(P[:, 1], -1)-np.roll(P[:, 0], -1)*P[:, 1])
    def inset(P, e):      # 材の内側へ e だけ（左回りなら内、右回りなら外へ広がる）
        a = P-np.roll(P, 1, 0); b = np.roll(P, -1, 0)-P; n = lambda q: np.c_[-q[:, 1], q[:, 0]]/np.linalg.norm(q, axis=1)[:, None]; m = n(a)+n(b); return P+m/np.maximum((m*n(b)).sum(1), .5)[:, None]*e
    def inside(P, g): q = np.roll(P, -1, 0); y = g[:, 1:]; c_ = (P[:, 1] > y) != (q[:, 1] > y); return (c_ & (g[:, :1] < (q[:, 0]-P[:, 0])*(y-P[:, 1])/np.where(q[:, 1] == P[:, 1], 1e-9, q[:, 1]-P[:, 1])+P[:, 0])).sum(1) % 2 == 1
    L = [dens(out, 120)]; L[0] = L[0] if area(L[0]) > 0 else L[0][::-1]
    for h in holes: h = dens(h, 60); L.append(h if area(h) < 0 else h[::-1])
    I = [inset(P, ch) for P in L]; Q = np.concatenate(I); T = Delaunay(Q).simplices; g = Q[T].mean(1); ok = inside(I[0], g)
    for h in I[1:]: ok &= ~inside(h, g)
    T = T[ok]; ar = (lambda a, b: a[:, 0]*b[:, 1]-a[:, 1]*b[:, 0])(Q[T[:, 1]]-Q[T[:, 0]], Q[T[:, 2]]-Q[T[:, 0]]); T = T[np.abs(ar) > 1e-6]; ar = ar[np.abs(ar) > 1e-6]; T[ar < 0] = T[ar < 0][:, ::-1]
    m = len(Q); P3 = lambda q, z: c+q[:, :1]*u+q[:, 1:]*v+w*z; O = np.concatenate(L); V = np.r_[P3(Q, -t), P3(O, -t+ch), P3(O, t-ch), P3(Q, t)]; F = [tuple(a[::-1]) for a in T]+[tuple(a+3*m) for a in T]; b = 0
    for P in L:
        n = len(P)
        for k in range(3):
            for j in range(n): p, q = b+j+k*m, b+(j+1) % n+k*m; F += [(p, q, q+m), (p, q+m, p+m)]
        b += n
    F = A(F, np.int32); return V, (F if vol(V, F) > 0 else F[:, ::-1])


def slot(x, y, a, b, n=10): return [(x+np.sign(np.cos(t))*(a-b)*(abs(np.cos(t)) > 1e-6)+b*np.cos(t), y+b*np.sin(t)) for t in (np.arange(n)+.5)*2*np.pi/n]


def turn(M, c, R): return [((V-c) @ R.T+c, F) for V, F in M]


def rot(ax, deg):
    a = np.radians(deg); k = nz(ax); K = A([[0, -k[2], k[1]], [k[2], 0, -k[0]], [-k[1], k[0], 0]]); return np.eye(3)+np.sin(a)*K+(1-np.cos(a))*K @ K


def sq(P, R):      # 角材：辺を立てる（滑らかにしない）
    from mob_shape import vol
    T = nz(P[-1]-P[0]); s_ = nz(np.cross(T, [0, 1, .2])); w_ = np.cross(s_, T); V = A([p+(s_*x+w_*y)*q for p, q in zip(P, R) for x, y in ((1, .55), (.55, 1), (-.55, 1), (-1, .55), (-1, -.55), (-.55, -1), (.55, -1), (1, -.55))]); m = len(P)
    F = [q for j in range(m-1) for i in range(8) for p, r_ in ((j*8+i, j*8+(i+1) % 8),) for q in ((p, r_, r_+8), (p, r_+8, p+8))]+[(0, i, i+1) for i in range(1, 7)]+[((m-1)*8, (m-1)*8+i+1, (m-1)*8+i) for i in range(1, 7)]; F = A(F, np.int32); return V, (F if vol(V, F) > 0 else F[:, ::-1])


def stud(c, ax, r, h, seg=6):
    """鋲の頭。見える側だけの、面の少ない山"""
    from mob_shape import vol
    ax = nz(ax); u = nz(np.cross(ax, [.1, .3, 1.])); v = np.cross(ax, u); c = A(c, float); a = np.arange(seg)*2*np.pi/seg; ring = lambda q, z: [c+ax*z+q*(np.cos(x)*u+np.sin(x)*v) for x in a]
    V = A(ring(r, -h)+ring(r*.72, h)+[c+ax*h*1.5, c-ax*h]); F = [q for j in range(seg) for k in ((j+1) % seg,) for q in ((j, k, seg+k), (j, seg+k, seg+j), (seg+j, seg+k, 2*seg), (k, j, 2*seg+1))]; F = A(F, np.int32); return V, (F if vol(V-c, F) > 0 else F[:, ::-1])


# ---------- 跳び箱：六段の木の枠と帆布の座。四本の木の脚 ----------
TB = dict(z=lambda i: 146+i*74.5, hx=lambda z: np.interp(z, (146, 596), (200, 138)), hy=lambda z: np.interp(z, (146, 596), (262, 190)))
TJ = dict(hip=(164, 214, 156), kn=(198, 246, 84), an=(178, 226, 30))
YUGAMI = ((0, 0, 0), (1.5, 2, 0), (-3, -3, 1.2), (5, 8, -3.2), (-3, -5, 1.4), (1, 2, -.6))      # 段ごとのずれ：(回り, 横へ, 傾き)


def tobibako(d, trim, h=2.6):
    from mob_shape import join; from ch7_shape import pipe
    O = {}; g = np.random.default_rng(21); add = lambda k, *m: O.setdefault(k, []).extend(m)
    for i in range(6):
        z0, z1 = TB['z'](i), TB['z'](i)+70; x0, x1, y0, y1 = TB['hx'](z0), TB['hx'](z1), TB['hy'](z0), TB['hy'](z1); n = f'Dan{i+1}'; zc = (z0+z1)/2; M, N_, Y_ = [], [], []
        for s in (-1, 1):      # 前後の板・左右の板
            for fr in (True, False):
                a0, a1, b0, b1 = (x0, x1, y0, y1) if fr else (y0, y1, x0, x1); tl = A([0, s*(b1-b0), z1-z0]) if fr else A([s*(b1-b0), 0, z1-z0]); H_ = np.linalg.norm(tl)/2; U = X*s*-1 if fr else A([0, s, 0.]); c = A([0, s*(b0+b1)/2, zc]) if fr else A([s*(b0+b1)/2, 0, zc])
                c = c-np.cross(U, nz(tl))*np.sign(np.cross(U, nz(tl)) @ c*A([1, 1, 0]).any())*0; e0, e1 = a0-(0 if fr else 13), a1-(0 if fr else 13); nt = a0*.66; k = 11
                out = [(-e0, -H_), (-nt-12, -H_), (-nt, -H_+k), (nt, -H_+k), (nt+12, -H_), (e0, -H_), (e1, H_), (-e1, H_)]; eye = i == 4 and fr and s < 0
                hs = [slot(q*a0*(.52 if fr else .56), 3 if not eye else 1, *((27, 8.5) if not eye else (34, 21)), 8 if not eye else 16) for q in (-1, 1)]; M.append(slab(c, U, tl, out, hs, 12))
                # 角の組み手の鋲
                for q in (-1, 1):
                    for zz in (-20, 20): nr = nz(np.cross(U, nz(tl))); nr = nr if nr @ (c-A([0, 0, zc])) > 0 else -nr; N_.append(stud(c+U*q*(a0+a1)/2*(.90 if fr else .88)+nz(tl)*zz+nr*12.5, nr, 4.6, 2.4))
        Y_.append(plank((0, 0, zc-2), X, (0, 1, 0), x1-17, y1-17, 31, 8))      # 中の闇
        yw, sx, tl_ = YUGAMI[i]; R = rot(Z, yw) @ rot((0, 1, 0), tl_); c = A([0, 0, zc]); sh = A([sx, 0, 0.]); f = lambda L: [(V+sh, F) for V, F in turn(L, c, R)]
        add('Bo'+n, *f(M)); add('Mt'+n, *f(N_)); add('Ya'+n, *f(Y_)); q = []
        def drape(a, b, dp, r=5.2): a, b = A(a, float), A(b, float); q.append(pipe([a+(b-a)*t+Z*(-dp*4*t*(1-t))+A([0, 0, 2.])*np.sin(t*9) for t in np.linspace(0, 1, 6)], r, 5, 8))
        def dangle(a, l, r=5.2): a = A(a, float); q.append(pipe([a, a+A([g.uniform(-4, 4), 0, -l*.35]), a+A([g.uniform(-7, 7), 0, -l*.7]), a+A([g.uniform(-9, 9), 0, -l])], (r, r, r, r*1.5), 5, 5)); q.append(pipe([a+A([0, 0, -l*.72]), a+A([0, 0, -l*.80])], r*1.7, 6, 2))
        ya, xa = (y0+y1)/2+14, (x0+x1)/2+14; u = (-.45, .1, .5, -.1, .42, -.5)[i]; w_ = (x0+x1)/2
        if i != 4: drape((w_*(u-.28), -ya, z1-12), (w_*(u+.24), -ya, z1-8), 24+4*(i % 3))
        if i in (0, 2, 5): dangle((w_*(u+.24), -ya-2, z1-8), 78)
        if i in (1, 4): drape((-w_*.3, ya, z1-8), (w_*.3, ya, z1-12), 30); dangle((w_*.3, ya+2, z1-12), 70)
        for s in (1, -1): yy = (-.3, .35, -.5, .2, -.1, .5)[i]*y0*s; drape((s*xa, yy-56, z1-10), (s*xa, yy+50, z1-8), 30); (i+(s > 0)) % 2 and dangle((s*(xa+2), yy+50, z1-8), 84)
        add('Hi'+n, *f(q))
    # 座：ふくらんだ帆布。まわりに鋲
    def puff(c, hw, hd, hh, n=28, L=7):
        from mob_shape import vol
        V, F = [], []; a = np.arange(n)*2*np.pi/n
        for j in range(L):
            t = j/(L-1); z = -hh+2*hh*t; z = hh*(-1, -.72, -.2, .35, .74, .95, 1.0)[j]; k = (1.0, 1.02, 1.03, 1.02, 1.0, .965, .90)[j]; cs, sn = np.cos(a), np.sin(a); e = 2/8.; V.append(np.c_[np.sign(cs)*np.abs(cs)**e*hw*k, np.sign(sn)*np.abs(sn)**e*hd*k, np.full(n, z)+(4*np.sin(a*3+1)+3*np.sin(a*7))*(j > 1)*.6]+c)
        V = np.concatenate(V); F = [q for j in range(L-1) for i in range(n) for p, r in ((j*n+i, j*n+(i+1) % n),) for q in ((p, r, r+n), (p, r+n, p+n))]; b = len(V); V = np.r_[V, [A(c)-Z*hh, A(c)+Z*(hh+7)]]; F += [(b, (i+1) % n, i) for i in range(n)]+[(b+1, (L-1)*n+i, (L-1)*n+(i+1) % n) for i in range(n)]; F = A(F, np.int32); return V, (F if vol(V, F) > 0 else F[:, ::-1])
    add('KaZa', puff(A([0, 0, 645.]), 137, 191, 42)); add('BoZa', plank((0, 0, 598), X, (0, 1, 0), 137, 190, 7, 8))
    for k in range(9): x = -116+k*29; [add('MtZa', stud((x, s*192, 611), (0, s, 0), 4.8, 2.8)) for s in (1, -1)]
    for k in range(13): y = -168+k*28; [add('MtZa', stud((s*138, y, 611), (s, 0, 0), 4.8, 2.8)) for s in (1, -1)]
    # 脚：木を彫った獣の脚。角ばった棒・木の節・三つ割れの先
    for k, s in LR:
        for b, e in (('F', -1), ('B', 1)):
            m = lambda p: A([p[0]*s, p[1]*e, p[2]], float); hp, kn, an = m(TJ['hip']), m(TJ['kn']), m(TJ['an']); q = b+k; fw = A([0, -1., 0])
            add('BoThigh'+q, sq([hp+Z*16, hp-Z*4, (hp+kn)/2, kn], (31, 32, 27, 23)), disc(kn, X*s, 23, 17, 8)); add('MtThigh'+q, disc(kn+X*s*13, X*s, 8, 4, 7, 2))
            add('BoShin'+q, sq([kn, (kn+an)/2, an], (21, 17, 19))); add('BoPaw'+q, disc(an, X*s, 19, 17, 8), plank(an+fw*12-Z*16, X, fw, 24, 24, 13, 8, 2))
            for j in (-1, 0, 1): add('BoPaw'+q, plank(an+X*j*15.5+fw*34-Z*19, X, fw, 7, 13, 10, 5, 2))
    return [(k, join(v), None) for k, v in O.items()]


# ---------- 上履き：つま先が裂けて口になった、古い上履き ----------
HA = []      # 歯の根元・向き・長さ（色を塗る時に使う）
UW_W = lambda y: np.interp(y, (-320, -250, -140, 20, 180, 320), (124, 142, 150, 126, 114, 112))
def outline(t, k=1.): c, s = np.cos(t), np.sin(t); y = -np.sign(c)*np.abs(c)**.86*318; return np.stack([np.sign(s)*np.abs(s)**.80*UW_W(y)*k, y*(1+(k-1)*.5), 0*y], -1)


def uwabaki(d, trim, h=2.6):
    from mob_shape import join, vol; from ch7_shape import pipe
    HA.clear(); O = {}; g = np.random.default_rng(5); add = lambda k, *m: O.setdefault(k, []).extend(m); N = 72; th = np.arange(N)*2*np.pi/N; toe = np.clip(np.cos(th), 0, 1)
    def solid(R):      # 輪を積んで、上下を閉じる
        V = np.concatenate(R); n = len(R[0]); F = [q for j in range(len(R)-1) for i in range(n) for p, r in ((j*n+i, j*n+(i+1) % n),) for q in ((p, r, r+n), (p, r+n, p+n))]; b = len(V); lo, hi = R[0], R[-1]
        m = n//2; cap = lambda o, f: [t if f else t[::-1] for i in range(1, m) for t in ((o+i, o+i+1, o+n-i), (o+i, o+n-i, o+n-i+1)) if len(set(x % b for x in t)) == 3 and max(t) < o+n]+[(o, o+1, o+n-1) if f else (o+n-1, o+1, o)]
        F += cap(0, False)+cap((len(R)-1)*n, True); F = A(F, np.int32); return V, (F if vol(V, F) > 0 else F[:, ::-1])
    spring = lambda P: P+np.c_[0*P[:, 0], 0*P[:, 0], 26*np.clip((-P[:, 1]-170)/150, 0, 1)**2]      # つま先の反り
    ring = lambda k, z: spring(outline(th, k)+np.c_[0*th, 0*th, np.broadcast_to(z, th.shape)])
    add('GsSole', solid([ring(1.0, 0.), ring(1.035, 3.), ring(1.035, 15.), ring(1.01, 17.)])); cap_ = 20*toe**3
    add('GoSole', solid([ring(1.03, 16.), ring(1.055, 20.), ring(1.06, 42+cap_*.5), ring(1.05, 58+cap_*.9), ring(1.0, 64+cap_), ring(.90, 60+cap_*.5)]))
    # 布：靴底のふちから、履き口のふちへ
    rim = lambda t: np.stack([np.sin(t)*(80+8*np.cos(t)), 138-np.cos(t)*152, 196+44*np.clip(np.cos(t), 0, 1)**1.5+34*np.clip(-np.cos(t), 0, 1)**2-16*np.sin(t)**2], -1)
    w = 1.32; a = np.where(th > np.pi, th-2*np.pi, th); op = np.clip(1-(np.abs(a)/w)**2.2, 0, 1)**.8; jag = op**.3*(.026*np.sin(a*19)+.030*np.sin(a*37+1)+.016*np.sin(a*61)); t0 = .40*op+jag
    def surf(t):
        B, C = outline(th, .985)+A([0, 0, 54.]), rim(th); M = outline(th, 1.03); M[:, 2] = 150+34*toe; M[:, 1] = np.where(toe > 0, M[:, 1]*(1-.05*toe), M[:, 1]); t = np.broadcast_to(t, th.shape)[:, None]; P = B*(1-t)**2+2*M*t*(1-t)+C*t*t; P[:, 2] += 20*(t[:, 0]*(1-t[:, 0])*4)*toe**2
        sg = np.sin(P[:, 0]*.05+P[:, 1]*.043)*np.sin(P[:, 1]*.031-1)*3.2+np.sin(P[:, 1]*.085+np.abs(P[:, 0])*.05)*2.4*np.exp(-((P[:, 1]+90)/70)**2); nr = P-A([0, 20, 90]); P = P+nr/np.linalg.norm(nr, axis=1)[:, None]*sg[:, None]*(t*(1-t)*4)
        P[:, 2] += 20*np.clip((-P[:, 1]-170)/150, 0, 1)**2*(1-t[:, 0])+op*(1-t[:, 0])*34; return P      # 口の上は、少しめくれ上がる
    K = 13; Ls = [surf(t0+(1-t0)*k/(K-1)) for k in range(K)]; cen = A([0, 20, 100]); inn = []
    for k, P in enumerate(Ls):
        q = Ls[min(k+1, K-1)]-Ls[max(k-1, 0)]; e = np.roll(P, -1, 0)-np.roll(P, 1, 0); n_ = np.cross(e, q); n_ /= np.linalg.norm(n_, axis=1)[:, None]; n_ *= np.sign((n_*(P-cen)).sum(1))[:, None]; inn.append(P-n_*(8 if 0 < k < K-1 else 7))
    V = np.concatenate(Ls+inn[::-1]); R = 2*K; F = [q for j in range(R) for i in range(N) for p, r, p2, r2 in ((j*N+i, j*N+(i+1) % N, (j+1) % R*N+i, (j+1) % R*N+(i+1) % N),) for q in ((p, r, r2), (p, r2, p2))]; F = A(F, np.int32); add('NuUpper', (V, F if vol(V, F) > 0 else F[:, ::-1]))
    pad = rim(np.linspace(0, 2*np.pi, 40, endpoint=False)); P = pad[np.r_[0:40, 0]]
    add('NuUpper', pipe([tuple(p+A([0, 0, 1])) for p in P], 7.5, 7, 60))      # 履き口の縁どり
    # 踵のつまみ・踵の当て布
    add('NuUpper', pipe([(0, 300, 196), (0, 306, 232), (0, 304, 262), (0, 294, 268), (0, 288, 256), (0, 288, 226)], (15, 15, 15, 15, 15, 15), 4, 14) if False else plank((0, 302, 236), X, (0, .06, 1), 17, 34, 5, 7), plank((0, 318, 140), X, (0, -.05, 1), 15, 76, 4, 4))
    # 中の闇と、奥の目
    def ball(c, r, n=14, m=9): a = np.arange(n)*2*np.pi/n; return solid([A(c)+np.stack([np.cos(a)*np.cos(f)*r[0], np.sin(a)*np.cos(f)*r[1], np.sin(f)*r[2]*np.ones(n)], -1) for f in np.linspace(-1.45, 1.45, m)])
    add('YaUpper', ball((0, 104, 122), (86, 184, 72), 20, 9)); add('YaSole', ball((0, -120, 66), (96, 150, 14), 20, 5))
    add('YaMaku', solid([np.stack([np.cos(u)*w_, y_+10*np.sin(u), 0*u+z_], -1) for u in (np.arange(16)*2*np.pi/16,) for z_, w_, y_ in ((58, 104, 6), (100, 106, 4), (140, 104, 0), (176, 92, -6), (206, 74, -8), (226, 52, -6))]))      # 口から履き口が抜けて見えないよう、奥に張る黒い幕
    for s in (1, -1): add('MeUpper', ball((s*26, 206, 190), (7, 7, 7), 9, 6))
    # 歯：口のふちに、上下から
    def fang(k, p, dr, l, r): dr = nz(dr); p = A(p, float); HA.append((p, dr, l)); sd = nz(np.cross(dr, [0, .3, 1.]) if abs(dr[2]) < .9 else X); add(k, pipe([p-dr*2, p+dr*l*.45+A([0, 4, 0]), p+dr*l*.8+A([0, 3, 0]), p+dr*l], (r, r*.80, r*.42, r*.08), 7, 7))
    U0, S0 = Ls[0], ring(.97, 62+cap_*.9)
    for j, b in enumerate(np.linspace(-1.12, 1.12, 13)):
        i = int(round(b/(2*np.pi)*N)) % N; l = (38, 30, 52, 34, 58, 40, 34, 62, 36, 54, 34, 46, 32)[j]*(1-.35*(abs(b)/1.12)**2); ou = nz(outline(A([b]))[0]); fang('HaUpper', U0[i]-ou*20+A([0, 0, -1]), A([0, 0, -1.])+ou*.14, l*.92, 7+l*.07)
    for j, b in enumerate(np.linspace(-1.06, 1.06, 12)):
        i = int(round(b/(2*np.pi)*N)) % N; l = (28, 44, 32, 50, 30, 46, 52, 30, 48, 34, 42, 28)[j]*(1-.3*(abs(b)/1.06)**2); ou = nz(outline(A([b]))[0]); fang('HaToe', S0[i]-ou*13, A([0, 0, 1.])+ou*.06, l*.80, 7+l*.07)
    # ほつれた糸
    for b in np.linspace(-1.2, 1.2, 15):
        i = int(round(b/(2*np.pi)*N)) % N; p = U0[i]; ou = nz(outline(A([b]))[0]); l = g.uniform(16, 44); add('ItUpper', pipe([p, p+ou*l*.3+Z*g.uniform(-4, 9), p+ou*l*.55+Z*(-l*.35), p+ou*l*.45+X*g.uniform(-8, 8)-Z*l*.8], (2.4, 2.1, 1.8, 1.1), 4, 7))
    # 靴底は、つま先の所で折れる（口の下顎になる）
    return [(k, join(v), None) for k, v in O.items()]


# ---------- 段数え：十三の踏み板でできた長い物 ----------
DZ_P = [(-6, 520), (4, 436), (18, 352), (44, 272), (94, 204), (172, 164), (272, 150), (378, 148), (484, 148), (588, 147), (688, 145), (784, 142), (874, 138)]      # 段の真ん中 (奥, 高さ)
DZ_W = (88, 90, 92, 95, 100, 104, 106, 106, 104, 100, 94, 86, 76)
def dz_frame(i):
    P = A(DZ_P, float); a = P[max(i-1, 0)]-P[min(i+1, 12)]; f = A([0, a[0], a[1]])/np.linalg.norm(a); return A([0, *P[i]]), f, np.cross(f, X)*-1 if np.cross(f, X) @ A([0, .5, 1]) < 0 else np.cross(f, X)      # 真ん中・前への向き・踏む面の向き
def dz_leg(i, s):
    """脚の関節：付け根・膝・先"""
    c, f, n = dz_frame(i); w = DZ_W[i]
    if i < 4: a = c+X*s*(w-4)-n*10; return a, a+X*s*(46-6*i)-Z*(74+4*i)+A([0, 6, 0]), a+X*s*(26-4*i)-Z*(152+6*i)+A([0, -40, 0])
    a = c+X*s*(w-6)-n*12; sp = (0, 0, 0, 0, 92, 100, 104, 104, 102, 96, 88, 80, 70)[i]; return a, a+X*s*sp*.80+Z*(62 if i > 4 else 24), A([a[0]+s*sp*1.55, a[1]+(-26 if i < 7 else 18), 0.])


def dankazoe(d, trim, h=2.6):
    from mob_shape import join; from ch7_shape import pipe
    O = {}; g = np.random.default_rng(13); add = lambda k, *m: O.setdefault(k, []).extend(m)
    def spike(k, p, dr, l, r, n=5): dr = nz(dr); p = A(p, float); add(k, pipe([p-dr*8, p+dr*l*.4, p+dr*l], (r, r*.62, r*.06), n, 3))
    def rail(k, a, b, r):      # 四角い手すりの棒。両端は角材のまま、間に括れと玉
        a, b = A(a, float), A(b, float); u = (0, .22, .26, .32, .38, .42, .72, .76, .81, 1); q = (1.0, 1.0, .60, .98, .60, .78, .70, .58, 1.0, 1.0); add(k, sq([a+(b-a)*x for x in u], [r*1.18*x for x in q]))
    for i in range(13):
        c, f, n = dz_frame(i); w = DZ_W[i]; b = f'Dan{i+1}'; j = A([g.uniform(-3, 3), 0, 0]); hl = 47 if i < 4 else 49
        u = nz(X+f*g.uniform(-.05, .05)); ft = nz(f+n*(.17+g.uniform(-.04, .04))+X*(f @ -u)*0); ft = nz(ft-u*(ft @ u)); add('Wd'+b, plank(c+j+n*20, u, ft, w, 37, 10, 4, 2), plank(c-f*49+n*2, X, n, w-16, 15, 7, 2, 2), *((plank(c-n*22, X, f, w-14, hl-13, 6, 3, 2),) if i > 4 else [plank(c-n*25+f*q, nz(X+f*g.uniform(-.05, .05)), nz(f-n*.24), w-(1 if q > 0 else 7), 18, 7, 3, 2) for q in (21, -21)]), plank(c-n*6+f*(hl-10), X, n, w-7, 17, 5, 2, 2)); [add('Wd'+b, plank(c+X*s*(w-10)-n*8, f, n, hl-6, 19, 6, 2, 2)) for s in (1, -1)]
        add('Ik'+b, pipe([c-f*58-n*6, c-n*6, c+f*58-n*6], (13, 15, 13), 8, 4)); g1, g2 = g.uniform(-.5, .5, 2)
        for s in (1, -1): [add('Mt'+b, stud(c+j+X*s*(w-15)+ft*q*24+np.cross(u, ft)*np.sign(np.cross(u, ft) @ n)*10+n*20, n, 6.4, 2.8)) for q in (1, -1)]
        if i < 5: [add('Mt'+b, stud(c+X*s*(w-20)+f*q-n*33, -n, 5.6, 2.6)) for s in (1, -1) for q in (21, -21)]
        if i % 3 == 1: s = 1 if i % 2 else -1; add('Mt'+b, pipe([c+X*s*w*.4+f*(hl-6)+n*10, c+X*s*w*.4+f*(hl+10)+n*22, c+X*s*w*.43+f*(hl+13)+n*36], (4, 3.6, 3), 6, 5), disc(c+X*s*w*.43+f*(hl+13)+n*37, n, 8, 2, 7))      # 浮いた釘
        for s in (1, -1): e = c+j+X*s*w+n*20; [spike('Wd'+b, e+f*q-X*s*6, X*s+f*g.uniform(-.4, .4), g.uniform(10, 24), 7) for q in (g.uniform(-26, 26),)]
        for k, s in LR:
            a, kn, t = dz_leg(i, s); q = f'{i+1}{k}'; r = 12.5 if 3 < i < 11 else 10.5; rail('WdThigh'+q, a, kn, r); add('MtThigh'+q, disc(kn, nz(np.cross(kn-a, t-kn)+A([1e-3, 0, 0])), r*.62, r*1.5, 7)); e = t+(kn-t)*.20; rail('WdShin'+q, kn, e, r*.92); v = nz(t-kn)
            L = np.linalg.norm(t-e); add('WdShin'+q, sq([e, e+(t-e)*.3], [r*1.05, r*1.0]))      # 折れ口：指ではなく、長さの違う木のささくれ
            p1 = nz(np.cross(v, [.3, .9, .2])); p2 = np.cross(v, p1)
            for o, ln, rr in ((p1*r*.30, .99, .62), (-p1*r*.34+p2*r*.25, .74, .46), (-p2*r*.42, .60, .40)): spike('WdShin'+q, e+(t-e)*.24+o, t-e, L*.76*ln, r*rr, 5)
    # 頭：二枚の踏み板が、本を伏せたように合わさった上顎。下顎は二枚の蹴込み板
    c0, f0, n0 = dz_frame(0); H0 = A([0, -4., 592]); f, u = nz([0, -1, .16]), nz([0, .16, 1]); hd = lambda x, y, z: H0+X*x+f*y+u*z
    add('IkHead', pipe([c0+f0*20, H0+u*-14, hd(0, 20, -10)], (24, 26, 20), 8, 5))
    for s in (1, -1):
        ux = nz(X*s+u*.58); nr = np.cross(f, ux)*s; nr = nr if nr @ u > 0 else -nr
        add('WdHead', plank(hd(s*68, 52, 62), ux, nz(f+X*s*.07), 78, 120, 10, 4, 2), plank(hd(s*126, 50, 62), nz(f+X*s*.07), u, 114, 40, 8, 3, 2), plank(hd(s*74, 166, 40), ux, u, 64, 34, 8, 3, 2), plank(hd(s*46, -58, 22), X, u, 62, 58, 7, 3, 2))
        for e, l in enumerate((58, 26, 40)): spike('WdHead', hd(s*(24+e*42), 166, 42+e*24), f+u*g.uniform(-.2, .1)+X*s*g.uniform(-.1, .2), l*.7, 14)      # 割れた前のふち
        for e, l in enumerate((64, 34, 86, 44)): spike('WdHead', hd(s*(116-e*27), 158, 34-e*14), -u+f*g.uniform(-.1, .25)+X*g.uniform(-.12, .12), l, 7.5)      # ささくれの歯
        for e, l in enumerate((52, 30)): spike('WdHead', hd(s*122, 104-e*56, 26), -u+X*s*-.1, l, 7)
        [add('MtHead', disc(hd(s*(30+q*76), y, 62+(30+q*76-68)*.58)+nr*11, nr, 6.5, 2.6, 7, 1.5)) for q in (0, 1) for y in (-40, 140)]
    b = np.radians(-43); f2 = A([0, -np.cos(b), np.sin(b)]); u2 = np.cross(f2, X); u2 *= np.sign(u2[2]); J0 = A([0, -20., 560]); jw = lambda x, y, z: J0+X*x+f2*y+u2*z
    for s in (1, -1):
        sd = nz(f2-X*s*.30); add('WdJaw', plank(jw(s*82, 96, 2), sd, u2, 112, 36, 8, 3, 2), plank(jw(s*38, 92, -22), nz(X*s+u2*.25), f2, 44, 104, 7, 3, 2))
        for e, l in enumerate((34, 58, 40)): spike('WdJaw', jw(s*(98-e*17), 66+e*52, 26), u2+X*s*-.1+f2*g.uniform(-.15, .2), l, 7.5)
        spike('WdJaw', jw(s*40, 200, 0), f2+X*s*-.1, 40, 10); spike('WdJaw', jw(s*26, 190, -18), f2, 26, 9); add('MtJaw', disc(jw(s*114, 12, 4)+X*s*6, X*s, 13, 6, 9, 2))
    add('YaHead', pipe([hd(0, -30, -10), hd(0, 20, -18), hd(0, 70, -4), hd(0, 104, 14)], (40, 50, 50, 20), 10, 7))
    # 尾：折れた手すりが二本
    c, fb, n = dz_frame(12)
    for s in (1, -1): rail('WdTail', c-fb*36+X*s*34-n*8, c-fb*130+X*s*50-n*2, 11); add('WdTail', pipe([c-fb*126+X*s*50-n*2, c-fb*176+X*s*62+n*4, c-fb*212+X*s*88+n*12], (9.5, 7.5, 1.4), 7, 7))
    add('WdTail', plank(c-fb*62+n*8, X, fb, 54, 20, 8, 3, 2)); return [(k, join(v), None) for k, v in O.items()]


BUILD = dict(uwabaki=uwabaki, tobibako=tobibako, dankazoe=dankazoe)
