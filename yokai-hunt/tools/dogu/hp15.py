p='tools/fox.py'; s=open(p).read()
def R(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:70]); s=s.replace(a,b)
def cut(a,b,new):
    global s
    assert s.count(a)==1,(s.count(a),a); i=s.index(a); j=s.index(b,i); s=s[:i]+new+s[j:]
R("46-150*t**1.55+78*st((t-.80)/.20)))","44-150*t**1.5+138*st((t-.70)/.30)))")
R("PROF = ((0, 15), (.06, 20), (.16, 31), (.30, 45), (.44, 54), (.54, 53), (.66, 41), (.76, 28), (.86, 17), (.94, 8), (1, 1))","PROF = ((0, 15), (.06, 21), (.16, 34), (.30, 49), (.44, 57), (.54, 56), (.64, 46), (.74, 31), (.84, 18), (.93, 8), (1, 1))")
cut("def extra():","def tail_paint(",'''def lock(P, V, N, L, w, lift, bend, pt=3):
    """先の尖った毛束。P 付け根, V 流れ, N 面の向き → 点, 三角形, 先への割合, 幅の割合"""
    V = V/np.linalg.norm(V); s_ = np.cross(V, N); s_ /= np.linalg.norm(s_); o, u = [], []; T = (0, .42, 1) if pt == 3 else (0, .3, .65, 1)
    for t in T:
        c = P+V*L*t+N*(L*(lift*t-.30*lift*t*t)-w*.35*(t == 0))+bend*L*t*t; r = w*(.72, 1., .02)[T.index(t)] if pt == 3 else w*(.7, 1., .6, .02)[T.index(t)]
        for a in (-1, 0, 1): o.append(c+s_*r*a+N*r*.55*(a == 0)); u.append((t, a))
    f = [q for j in range(len(T)-1) for k in range(3) for q in ((j*3+k, j*3+(k+1) % 3, (j+1)*3+(k+1) % 3), (j*3+k, (j+1)*3+(k+1) % 3, (j+1)*3+k))]
    o, f = A(o), A(f); c = o.mean(0); q = np.einsum('ij,ij->i', o[f[:, 0]]-c, np.cross(o[f[:, 1]]-o[f[:, 0]], o[f[:, 2]]-o[f[:, 0]])).sum(); return o, f if q > 0 else f[:, ::-1], A(u, float)


def extra():
    """九本の尾と、体の輪郭に立つ毛束。絵は一枚を共に使う"""
    m, k = 42, 12; o = []; r = np.random.default_rng(8)
    for i in range(9):
        P, T, N, B = path(i); t = np.linspace(0, 1, m+1); at = lambda q: np.stack([np.interp(t, np.linspace(0, 1, len(q)), q[:, c]) for c in range(3)], 1); P, N, B = at(P), at(N), at(B); w = np.interp(t, [a for a, _ in PROF], [b for _, b in PROF]); w = ndi.gaussian_filter1d(w, 1.2, mode='nearest'); w[-1] = .6; V, U = [], []; ph = r.uniform(0, 1, k)
        for j in range(m+1):
            for q in range(k+1):
                f = 2*np.pi*q/k; c, z = np.cos(f), np.sin(f); u = t[j]; saw = (u*8.5+ph[q % k]*.8) % 1; h = w[j]*(1+(.13*saw**1.5-.03)*st(u/.15)*(1-st((u-.86)/.12))); V.append(P[j]+N[j]*c*h+B[j]*z*h*.78); U.append((.004+.992*u, q/k*2 if q <= k/2 else 2-q/k*2))      # 絵は、左右で折り返す
        F = [q for j in range(m) for a in range(k) for q in ((j*(k+1)+a, j*(k+1)+a+1, (j+1)*(k+1)+a+1), (j*(k+1)+a, (j+1)*(k+1)+a+1, (j+1)*(k+1)+a))]; V, U, F = A(V), A(U), A(F); u = np.repeat(t, k+1)
        if np.einsum('ij,ij->i', V[F[:, 0]]-V.mean(0), np.cross(V[F[:, 1]]-V.mean(0), V[F[:, 2]]-V.mean(0))).sum() < 0: F = F[:, ::-1]
        def add(v_, f_, u_, j):
            nonlocal V, F, U, u
            F = np.vstack([F, f_+len(V)]); V = np.vstack([V, v_]); U = np.vstack([U, u_]); u = np.r_[u, np.full(len(v_), t[j])]
        for u0, g, L in ((.60, 1, 96), (.66, -1, 104), (.74, 1, 84), (.80, -1, 66)):      # 先へ流れる、炎の舌
            j = int(u0*m); q = P[j]+N[j]*g*w[j]*.45; T_ = P[min(j+3, m)]-P[j]; T_ /= np.linalg.norm(T_); d = np.linspace(0, 1, 6)[:, None]; v_, f_ = sweep(q+T_*L*d+N[j]*g*L*(.62*d-.95*d**2+.60*d**3), [w[j]*.46, w[j]*.44, w[j]*.34, w[j]*.22, w[j]*.10, .5], 5); d = np.repeat(np.linspace(0, 1, 6), 5); add(v_, f_, np.c_[np.clip(u0+.02+d*(.97-u0), 0, 1), .5+.2*np.cos(np.tile(np.arange(5), 6)*np.pi*.4)], j)
        for n in range(15):      # 縁の毛束
            u0 = .10+.50*(n+r.uniform(0, .8))/15; j = int(u0*m); a = (0, np.pi)[n % 2]+r.uniform(-.55, .55)+(np.pi/2*r.choice((-1, 1)) if n % 5 == 4 else 0); nn = N[j]*np.cos(a)+B[j]*np.sin(a); T_ = P[min(j+3, m)]-P[j]; T_ /= np.linalg.norm(T_); L = r.uniform(50, 78)*(.6+.9*u0); v_, f_, q_ = lock(P[j]+(N[j]*np.cos(a)+B[j]*np.sin(a)*.78)*w[j]*.86, T_, nn, L, r.uniform(9, 14), .34, 0*nn); add(v_, f_, np.c_[np.clip(u0+q_[:, 0]*L/TLEN, 0, .98), np.clip((a/np.pi) % 1, .08, .92)+q_[:, 1]*.03], j)
        a, b, c = st((u-.02)/.18), st((u-.26)/.24), st((u-.52)/.26); o.append((f'Tail{i}', V, F, U, {'Tail1': 1-a, f'Q{i}a': a*(1-b), f'Q{i}b': a*b*(1-c), f'Q{i}c': a*b*c}))
    o.append(coat(19700-sum(len(q[2]) for q in o))); return o


def flow(pos, nor):
    """毛の流れ：背は後ろへ、首と胸は下へ、腿は斜め後ろへ"""
    y, z = pos[:, 1], pos[:, 2]; px, py = y/K+CX, GY-z/K; w = lambda a, b, v: st((v-a)/(b-a))[:, None]; mix = lambda a, b, w: a*(1-w)+b*w
    fl = np.zeros_like(pos)+[0, .92, -.38]; fl = mix(fl, A([[0, .38, -.92]]), w(455, 415, px)*w(490, 440, py)); fl = mix(fl, A([[0, .35, -.93]]), w(505, 535, px)*w(405, 440, py)); fl = mix(fl, A([[0, .1, -.99]]), w(470, 505, py)); fl = fl-nor*(fl*nor).sum(1)[:, None]; return fl/(np.linalg.norm(fl, axis=1)[:, None]+1e-6)


def coat(tris):
    """体の毛束。付け根の骨に丸ごと従う（伸びない）"""
    from mob_rig import chain
    Z = np.load(f'{os.environ["WORK"]}/fox_pts.npz'); f = Z['f'].astype(np.float32); lo, h = Z['lo'], float(Z['h']); r = np.random.default_rng(12); g = np.argwhere(np.abs(f) < .9); p = lo+g[r.permutation(len(g))[:60000]]*h; gr = lambda p_: np.stack([ndi.map_coordinates(f, ((p_+e-lo)/h).T, order=1, mode='nearest')-ndi.map_coordinates(f, ((p_-e-lo)/h).T, order=1, mode='nearest') for e in np.eye(3)*7], 1); n = gr(p); n /= np.linalg.norm(n, axis=1)[:, None]+1e-6
    px, py = p[:, 1]/K+CX, GY-p[:, 2]/K; x = np.abs(p[:, 0]); d = np.zeros(len(p))      # どこに、どれだけ生やすか
    d += 1.6*(px > 362)*(px < 432)*(py > 372)*(py < 470)      # 首と胸
    d += 1.1*(px > 408)*(px < 440)*(py > 318)*(py < 380)*(n[:, 2] > -.3)      # うなじ
    d += .9*(px >= 432)*(px < 556)*(py > 366)*(py < 398)*(n[:, 2] > .1)      # 背
    d += .55*(px >= 432)*(px < 575)*(py >= 398)*(py < 455)*(np.abs(n[:, 0]) > .5)      # 脇腹
    d += 1.3*(px > 440)*(px < 525)*(py > 445)*(py < 482)*(n[:, 2] < -.2)      # 腹
    d += 1.7*(px > 556)*(px < 600)*(py > 415)*(py < 505)*(n[:, 1] > .1)      # 腿の後ろ
    d += 1.2*(px > 430)*(px < 460)*(py > 470)*(py < 515)*(n[:, 1] > .3)      # 肘
    q = np.flatnonzero(r.uniform(0, 1.7, len(p)) < d); keep = []; from_ = np.zeros((0, 3))
    for i in q:
        if len(keep)*12 >= tris-12: break
        if len(keep) and (np.linalg.norm(from_-p[i], axis=1) < 19).any(): continue
        keep.append(i); from_ = np.vstack([from_, p[i]])
    i = A(keep); p, n = p[i], n[i]; fl = flow(p, n); B = {'Root': (None, (0, 0, 0))}; skel(B, {}, {}); W = weights('Body', p, B, chain); V, F, U, I = [], [], [], []
    for j in range(len(p)): L = r.uniform(34, 56); v_, f_, u_ = lock(p[j], fl[j]+r.normal(0, .10, 3), n[j], L, r.uniform(7.5, 11), .20, A([0, 0, -.06])); F.append(f_+9*j); V.append(v_); U.append(np.c_[.17+.20*r.uniform()+u_[:, 0]*.09, r.uniform(.12, .88)+u_[:, 1]*.035]); I += [j]*9
    print('毛束', len(p)); return 'Coat', np.vstack(V), np.vstack(F), np.vstack(U), {b: q[I] for b, q in W.items() if q.max() > .01}


''')
i=s.index("def tail_paint(out):"); j=s.index("def paint(nm, pos, nor):")
s=s[:i]+'''def tail_paint(out):
    """尾の絵：設計図の描き方で、毛束を付け根側から重ねて描く。先は、澄んだ狐火へ移る。横=付け根→先, 縦=縁から縁"""
    import cv2
    H_, W_, Q = 512, 1024, 2; r = np.random.default_rng(6); im = np.zeros((H_*Q, W_*Q, 3), np.float32); ht = np.zeros((H_*Q, W_*Q), np.float32)
    def base(u, v):      # 三面図から拾った色（BGR）
        a = np.stack([np.interp(u, (0, .07, .20, .42, .56, .63, .72, .84, 1), c) for c in ((132, 168, 210, 216, 214, 226, 234, 240, 250), (138, 176, 220, 226, 214, 208, 206, 214, 236), (142, 182, 226, 232, 212, 184, 160, 158, 196))], -1); e = np.abs(v-.5)*2; return a*(1-.17*e**2.2)[..., None]
    u, v = np.meshgrid(np.linspace(0, 1, W_*Q), np.linspace(0, 1, H_*Q)); im[:] = base(u, v)
    L_ = [(a, b) for a in np.arange(-.04, .74, .0115) for b in (np.arange(0, 1, .062)+r.uniform(0, .062))]; L_ = sorted(L_, key=lambda q: -q[0]+r.uniform(0, .02))      # 先の側から描き、付け根の毛が上に重なる
    for a, b in L_:
        a += r.uniform(-.01, .01); fire = float(st((a-.50)/.16)); L = r.uniform(.07, .13)*(1+.6*fire); w = r.uniform(.022, .040); sw = (b-.5)*.10*(1-a)+r.normal(0, .012)+fire*.035*np.sin(a*46+b*9); t = np.linspace(0, 1, 12); cu = a+L*t; cv_ = b+sw*t+.02*np.sin(t*3+b*20)*fire; hw = w*np.sin(np.pi*np.clip(t*.86+.14, 0, 1))**.8*(1-t**3); up = np.c_[cu, cv_-hw]; dn = np.c_[cu, cv_+hw]; P = np.vstack([up, dn[::-1]])*[W_*Q, H_*Q]
        x0, y0 = np.maximum(np.floor(P.min(0)).astype(int)-2, 0); x1, y1 = np.minimum(np.ceil(P.max(0)).astype(int)+2, [W_*Q, H_*Q])
        if x1-x0 < 3 or y1-y0 < 3: continue
        m = np.zeros((y1-y0, x1-x0), np.uint8); cv2.fillPoly(m, [np.round((P-[x0, y0])*8).astype(np.int32)], 255, cv2.LINE_AA, 3); m = m.astype(np.float32)/255; uu, vv = u[y0:y1, x0:x1], v[y0:y1, x0:x1]; q = np.clip((uu-a)/L, 0, 1); side = np.clip((vv-(b+sw*q))/w, -1, 1)
        c = base(uu, vv)*(1+r.normal(0, .035)); c = c*(.90+.13*q-.05*side*(1-fire))[..., None]; c = c*(1-.07*(np.sin(side*9+q*2) > .75)*(1-fire))[..., None]; hot = fire*np.exp(-(side/.42)**2)*np.sin(np.pi*q)**.7*r.uniform(0, 1)**.7; c = c*(1-.8*hot[..., None])+A([255, 252, 238.])*.8*hot[..., None]; al = (m*(1-.45*fire))[..., None]; Z = im[y0:y1, x0:x1]; Z[:] = Z*(1-al)+c*al; hh = ht[y0:y1, x0:x1]; hh[:] = hh*(1-m)+(1-side**2+.8*q)*m
        if r.uniform() < .42*(1-.75*fire):      # 毛先の墨の線
            k = np.round((np.vstack([up[6:], dn[:8:-1]])*[W_*Q, H_*Q]-[x0, y0])*8).astype(np.int32); ln = np.zeros(m.shape, np.uint8); cv2.polylines(ln, [k], False, 255, 2, cv2.LINE_AA, 3); ln = (ln/255.*r.uniform(.25, .6))[..., None]; Z[:] = Z*(1-ln)+(A([112, 118, 122.])*(1-fire)+A([196, 160, 96.])*fire)*ln
    n = ndi.gaussian_filter(r.standard_normal((H_*Q, W_*Q)).astype(np.float32), (1.3, 38)); im *= (1+.030*n/n.std())[..., None]; im = cv2.resize(np.clip(im, 0, 255), (W_, H_), interpolation=cv2.INTER_AREA); g = cv2.resize(cv2.GaussianBlur(ht, (0, 0), 2.), (W_, H_), interpolation=cv2.INTER_AREA); gx, gy = cv2.Sobel(g, cv2.CV_32F, 1, 0), cv2.Sobel(g, cv2.CV_32F, 0, 1); fa = 1-.7*st((np.linspace(0, 1, W_)-.55)/.15)[None]; n = np.dstack([-gx*.30*fa, gy*.30*fa, np.ones_like(g)]); n /= np.linalg.norm(n, axis=2, keepdims=True); cv2.imwrite(out+'color.jpg', im, [1, 95]); cv2.imwrite(out+'normal.png', ((n*.5+.5)*255).astype(np.uint8)[..., ::-1]); cv2.imwrite(out+'rough.jpg', np.full((512, 1024), 235, np.uint8))


'''+s[j:]
# 体：毛束の凹凸を彫る
R("    f = np.maximum(s.f, .7-zz); s.f = f.astype(np.float32); j = F_","""    g = np.argwhere(np.abs(s.f) < 9); p = s.lo+g*s.h; sf = ndi.gaussian_filter(s.f, 2.); n = np.stack([np.gradient(sf, axis=a_)[tuple(g.T)] for a_ in range(3)], 1); n /= np.linalg.norm(n, axis=1)[:, None]+1e-6; fl = flow(p, n); vol = ndi.gaussian_filter(r.standard_normal((96,)*3).astype(np.float32), .9, mode='wrap'); fl = fl+.22*np.sin(p @ A([.031, .043, .021]))[:, None]*np.cross(n, fl); ups = [sum(ndi.map_coordinates(vol, ((p+fl*t)/q_).T % 95, order=1, mode='wrap')*(1.25-.5*(t/l_+.5)) for t in np.linspace(-l_/2, l_/2, 8)) for q_, l_ in ((5.2, 58), (9.5, 96))]; bump = 1.15*ups[0]/ups[0].std()+1.7*ups[1]/ups[1].std()      # 流れに沿った毛束の凹凸
    py_ = GY-p[:, 2]/K; px_ = p[:, 1]/K+CX; am = (1-.62*st((py_-478)/40)-.25*st((py_-540)/30))*(1-.88*st((400-px_)/14)*st((372-py_)/14))*(1-.9*(ndi.map_coordinates(er, g.T, order=0) < 6)); s.f[tuple(g.T)] -= (bump*am).astype(np.float32)
    f = np.maximum(s.f, .7-zz); s.f = f.astype(np.float32); j = F_""")
# 絵の毛筋：茶ではなく、墨のうすい灰で
R("dk = np.clip((-b-1.15)/.8, 0, 1)*.09*q;","dk = np.clip((-b-.95)/.8, 0, 1)*.10*q; ik = np.clip((-a-1.15)/.7, 0, 1)*np.clip(b+.9, 0, 1)*.30*(1-head)*(1-.5*leg); col = mix(col, A([[138, 142, 144.]]), ik);")
open(p,'w').write(s)
