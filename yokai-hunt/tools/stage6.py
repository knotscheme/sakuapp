# 六章　裏ノ里。灯ノ里の通り（Village.luau の部品をそのまま借りる）→ 三十一軒目の家 → 膳の座敷 → 同じ座敷 → 手の廊下 → 家主の間 → 畳の下の穴
import re as re6
H = [(-260, 0), (200, 0)]
SATO, ZEN, ONA, NUS, PIT = -210, (0, -121), (0, -66), (0, 27), (0, 108)
CLEAR = [(0, SATO-23, 3.2), (-3.4, SATO+7.6, 3.0), (3.4, SATO-19.4, 2.2), (0, SATO+27, 3.6), (5.0, SATO-1.5, 1.6), (0, ZEN[1]-10, 4.4), (0, ZEN[1], 4.4), (0, ZEN[1]+10, 4.0), (0, 27, 8.0), (0, 23, 7.4), (0, 31, 7.4), (0, 108, 16.4)]
CORR = [(0, SATO-23.6, 0, SATO+25.5, 4.4), (-3, ZEN[1]-13, -3, ZEN[1]+13, 1.4), (3, ZEN[1]-13, 3, ZEN[1]+13, 1.4), (0, ZEN[1]-14, 0, ZEN[1]+14.2, 1.5), (-4, ONA[1]-2, 4, ONA[1]-2, 3.2), (-4, ONA[1]+2.4, 4, ONA[1]+2.4, 3.4), (0, ONA[1]-6.2, 0, ONA[1], 1.6), (-3.3, ONA[1], -3.3, ONA[1]+6.3, 1.0), (3.3, ONA[1], 3.3, ONA[1]+6.3, 1.0), (0, -36, 0, 20, 1.42), (0, 92, 0, 108, 3)]
land = lambda x, y: 0.
def mk(n, f):
    if need(n) or os.environ.get('RETEX') == n: save(n, *f())
g6 = np.random.default_rng(66); A6 = lambda *q: np.array(q, np.float32); nz6 = lambda s, n=S: (lambda a: a/a.std())(cv2.GaussianBlur(np.pad(g6.normal(0, 1, (n, n)).astype(np.float32), 200, mode='wrap'), (0, 0), s)[200:-200, 200:-200])[..., None]
raw6 = lambda n: cv2.imread(f'{RAW}/{n}.jpg').astype(np.float32)
def grime(im, k=.5):      # 雨染みと、隅の黒ずみ
    a = np.clip(nz6(70)*.5+nz6(24)*.32-.25, 0, 1); im = im*(1-k*.5*a); e = np.exp(-((nz6(40)-.35)/.10)**2)*.16*k; return im*(1-e)*(1+.05*nz6(3))
def lath(n=S):      # 剥げた壁の下地：竹と縄の小舞
    im = np.zeros((n, n, 3), np.float32)+A6(16, 20, 26); st_ = tile(raw6('tex_ita'))
    for i in range(13): x = int((i+.5)*n/13); im[:, max(0, x-13):x+13] = st_[:, max(0, x-13):x+13]*A6(.50, .56, .62)*(1.05-.5*np.abs(np.linspace(-1, 1, im[:, max(0, x-13):x+13].shape[1]))[None, :, None])
    for j in range(17): y = int((j+.5)*n/17); im[max(0, y-10):y+10] = st_[max(0, y-10):y+10]*A6(.62, .70, .78)*(1.1-.6*np.abs(np.linspace(-1, 1, im[max(0, y-10):y+10].shape[0]))[:, None, None])
    return im
def peel(im, k):      # 所々、上塗りが剥がれ落ちる。縁は白く欠け、影が落ちる
    f = (nz6(80)*.72+nz6(22)*.36+nz6(6)*.13)[..., 0]; t = np.quantile(f, 1-k); m = cv2.GaussianBlur((f > t).astype(np.float32), (0, 0), 1.2)[..., None]; mid = cv2.GaussianBlur((f > t-.24).astype(np.float32), (0, 0), 1.2)[..., None]; sh = cv2.GaussianBlur(np.roll(1-m[..., 0], (9, 7), (0, 1)), (0, 0), 7)[..., None]
    im = im*(1-mid*.34)+A6(8, 14, 20)*mid*.34; ed = np.exp(-((f-t+.02)/.035)**2)[..., None]; im = im*(1+.35*ed); return im*(1-m)+lath()*(1-.72*sh)*m
def t_kabe(): im = sat(cv2.resize(tile(raw6('tex_fusuma')), (S, S)), .55)*A6(.52, .57, .60); return peel(grime(im, .9), .10), .96, 7
def t_fusu(): im = sat(cv2.resize(tile(raw6('tex_fusuma')), (S, S)), .55)*A6(.60, .66, .70); return peel(grime(im, 1.), .035), .95, 5
def t_tata():      # 擦れて、所々黒ずんだ畳。緑の縁
    im = cv2.resize(cv2.imread(f'{OUT}/tatamiw_color.jpg').astype(np.float32), (S, S))*A6(.62, .74, .80)*(1+.07*nz6(60)); im = sat(im, .62)*A6(.94, .88, .84); im = grime(im, .9); h_ = S//2; w = 17
    for y in (0, h_-w, h_, S-w): im[y:y+w] = A6(40, 50, 34)*(1+.14*nz6(2)[y:y+w])
    wr = np.clip(nz6(14)-1.5, 0, 1)*.55; im = im*(1-wr)+A6(20, 26, 32)*wr; im[:, :3] *= .45; im[:, -3:] *= .45; return im, .96, 5
def t_yukan(): im = tile(raw6('tex_yuka'))*A6(.40, .42, .46); w = np.clip(nz6(60)*.6-.1, 0, 1); return im*(1-.45*w), .62, 5
def t_nuno():      # 天井から垂れる、裂けた白布。4枚
    c = sat(cv2.resize(tile(raw6('tex_nuno')), (S, S)), .5)*A6(.70, .74, .78); al = np.zeros((S, S), np.float32); q_ = S//4; X = np.arange(S)
    n1 = lambda s: (lambda a_: a_/a_.std())(cv2.GaussianBlur(g6.normal(0, 1, (S, 1)).astype(np.float32), (0, 0), s)[:, 0]); yy = np.linspace(0, 1, S)
    for i in range(4):
        x0, w0 = i*q_+q_/2, q_*.40
        for k in range(4):
            L_ = g6.uniform(.42, .97); w1 = w0*g6.uniform(.22, .42); cxl = x0+w0*(k-1.5)/2.0+(10*np.sin(yy*4+k*2)+6*n1(60))*yy; wd = w1*(1-np.clip((yy-L_*.55)/(L_*.45), 0, 1)**1.6)+n1(5)*1.6+n1(26)*3; wd = np.where(yy < L_, np.maximum(wd, 0), 0); u_ = (X[None]-cxl[:, None])/(wd[:, None]+1e-3); m_ = np.clip((wd[:, None]-np.abs(X[None]-cxl[:, None])), 0, 1)*(wd[:, None] > 2.5); m_ *= (X[None] > i*q_+5)*(X[None] < (i+1)*q_-5); al = np.maximum(al, m_); fo = .80+.24*np.sin(u_*4.2+k+yy[:, None]*3)-.30*np.clip(np.abs(u_), 0, 1)**4; c = c*(1-m_[..., None])+(cv2.resize(tile(raw6('tex_nuno')), (S, S))*A6(.60, .66, .70)*fo[..., None])*m_[..., None] if k == 0 else c*(1-m_[..., None])+np.roll(cv2.resize(tile(raw6('tex_nuno')), (S, S)), (k*97, k*141), (0, 1))*A6(.60, .66, .70)*fo[..., None]*m_[..., None]
    al[-6:] = 0; hole = nz6(12)[..., 0] > 2.0; al[hole] = 0; return grime(c, .7)*(1-.45*np.linspace(0, 1, S)[:, None, None]**2), .97, 5, np.clip(al, 0, 1)*255
def press(hz, cx, cy, an, sc, fl, dep, sp=1., ben=0.):      # 襖の裏から押す手：掌・五本の指・前腕を、布越しに押し当てた丸み
    n = hz.shape[0]; Y, X = np.mgrid[0:n, 0:n].astype(np.float32); u, v = (X-cx)/sc, (Y-cy)*.84/sc      # 絵一ますに 2.5×2.1m の襖。縦の画素が少し細かい
    ca, sa = math.cos(an), math.sin(an); x, y = (u*ca+v*sa)*fl, u*sa-v*ca      # y+ = 指先
    f = np.full((n, n), 9., np.float32); top = np.zeros((n, n), np.float32)
    def cap(a, b, r0, r1, h0, h1):
        nonlocal top
        ax_, ay = b[0]-a[0], b[1]-a[1]; k = np.clip(((x-a[0])*ax_+(y-a[1])*ay)/(ax_*ax_+ay*ay), 0, 1); d = np.hypot(x-a[0]-ax_*k, y-a[1]-ay*k); r = r0+(r1-r0)*k; h = (h0+(h1-h0)*k)*np.sqrt(np.clip(1-(d/r)**2, 0, 1)); top = np.maximum(top, h)
    for q in range(5): cap((-.20+.10*q, -.30), (-.22+.11*q, .16), .15, .13, .72, .92)      # 掌
    cap((-.16, -.34), (.02, -1.6), .20, .17, .55, .0); cap((.16, -.34), (.10, -1.6), .20, .17, .55, .0)      # 手首から先は、奥へ沈む
    for k, (bx_, L1, L2, L3, a_) in enumerate(((-.235, .30, .19, .15, -.20), (-.08, .34, .22, .16, -.04), (.08, .32, .20, .15, .09), (.235, .24, .15, .13, .26))):
        a_ = a_*sp; p0 = (bx_, .20)
        for m, (L_, rr) in enumerate(((L1, .098), (L2, .092), (L3, .084))): a_2 = a_+ben*(m-.5)*(1 if k < 2 else -1)*.5; p1 = (p0[0]+math.sin(a_2)*L_, p0[1]+math.cos(a_2)*L_); cap(p0, p1, rr+.008, rr, .80-.05*m, .84-.06*m+(.16 if m == 2 else 0)); p0 = p1
    p0 = (-.22, -.22)
    for L_, rr, a_ in ((.26, .11, -.95*sp), (.22, .09, -.75*sp), (.16, .082, -.60*sp)): p1 = (p0[0]+math.sin(a_)*L_, p0[1]+math.cos(a_)*L_); cap(p0, p1, rr+.01, rr, .74, .82); p0 = p1
    web = cv2.GaussianBlur(top, (0, 0), sc*.10, sigmaY=sc*.12)*1.10; so = cv2.GaussianBlur(np.maximum(top, np.minimum(web, .58)), (0, 0), sc*.034, sigmaY=sc*.040); return np.maximum(hz, so*dep)
def t_te():
    hz = np.zeros((S, S), np.float32); C_ = S//2
    for i, row in enumerate((((.30, .40, -.12, 82, 1, 1., 1., .1), (.66, .33, .20, 90, -1, .95, 1.1, 0), (.82, .66, .45, 70, 1, .8, .8, .3)), ((.50, .36, .04, 104, -1, 1., 1.2, 0), (.20, .55, -.30, 74, 1, .85, .9, .2), (.78, .62, .35, 80, -1, .9, 1., .1)), ((.22, .34, .10, 88, 1, 1., 1.1, 0), (.50, .56, -.08, 76, -1, .9, .9, .2), (.80, .38, .15, 92, -1, 1., 1.1, .1)), ((.36, .30, .28, 78, 1, .9, 1., .1), (.70, .48, -.18, 100, -1, 1., 1.15, 0), (.18, .68, -.4, 66, 1, .75, .8, .3)))):
        ox, oy = i % 2*C_, i//2*C_
        for u, cy_, an, sc, fl, dp, sp, bn in row: q = np.zeros((C_, C_), np.float32); q = press(q, u*C_, cy_*C_, an, sc, fl, dp, sp, bn); q[:, :5] = 0; q[:, -5:] = 0; hz[oy:oy+C_, ox:ox+C_] = np.maximum(hz[oy:oy+C_, ox:ox+C_], q)
    pull = cv2.GaussianBlur(hz, (0, 0), 26); yy = np.mgrid[0:S, 0:S].astype(np.float32); fold = np.clip(np.sin(yy[1]*.075+nz6(40)[..., 0]*2.2+yy[0]*.03), 0, 1)**4*np.clip(pull*1.8, 0, 1)*.16; hh = cv2.GaussianBlur((hz+pull*.6+fold).astype(np.float32), (0, 0), 1.8)
    im = sat(cv2.resize(tile(raw6('tex_fusuma')), (S, S)), .5)*A6(.60, .66, .70); im = grime(im, .7); gx, gy = cv2.Sobel(hh, cv2.CV_32F, 1, 0, ksize=3)/8, cv2.Sobel(hh, cv2.CV_32F, 0, 1, ksize=3)/8; sh = np.clip(1+gx*7+gy*8, .42, 1.34)[..., None]; ao = 1-.45*np.clip(cv2.GaussianBlur(hz, (0, 0), 12)*1.6-hz*1.3, 0, 1)[..., None]; im = im*sh*ao*(1+.08*hz[..., None])
    for e in (0, C_, S): im[max(0, e-3):e+3] *= .4; im[:, max(0, e-3):e+3] *= .4
    return im, .95, 7
def t_ihai(): im = tile(raw6('tex_ita')); return grime(sat(im, .4)*A6(.40, .42, .46), .9), .95, 8
for n_, f_ in (('kabe6', t_kabe), ('fusu6', t_fusu), ('tata6', t_tata), ('yuka6', t_yukan), ('nuno6', t_nuno), ('te6', t_te), ('ita6', t_ihai)): mk(n_, f_)
mk('taku6', lambda: (tile(raw6('tex_ita'))*A6(.40, .46, .56), .72, 6)); mk('sode6', lambda: (sat(cv2.resize(tile(raw6('tex_cloth')), (S, S)), .3)*A6(.30, .27, .25), .97, 6)); HAND_ = (.565, .005, .77, .21)      # 素体の肌の絵のうち、手の所だけ（u0, v0, u1, v1）。体の写った絵は、送らない
def t_hada():
    a = cv2.imread(f'{ROOT}/art/base/skin.png').astype(np.float32); h, w = a.shape[:2]; u0, v0, u1, v1 = HAND_; a = cv2.resize(a[int((1-v1)*h):int((1-v0)*h), int(u0*w):int(u1*w)], (S, S), interpolation=cv2.INTER_CUBIC); a = cv2.bilateralFilter(a, 9, 18, 7)
    sys.path.insert(0, f'{ROOT}/tools'); import body_base as B; _, _, uv, UV, _, _ = B.rig(); q = (np.asarray(uv, float)-(u0, v0))/((u1-u0), (v1-v0)); t = q[UV]; t = t[((t > -.02) & (t < 1.02)).all((1, 2)) & (np.asarray(uv, float)[UV][..., 1].max(1) < .19)]; m = np.zeros((S, S), np.uint8)
    for p in t: cv2.fillConvexPoly(m, np.round(np.c_[p[:, 0]*S, (1-p[:, 1])*S]).astype(np.int32), 1)
    n_, l_, st_, _ = cv2.connectedComponentsWithStats(m); m = (l_ == 1+st_[1:, 4].argmax()).astype(np.uint8); base = np.median(a[m > 0], 0); m = cv2.GaussianBlur(cv2.dilate(m, np.ones((9, 9), np.uint8)).astype(np.float32), (0, 0), 4)[..., None]; a = a*m+base*(1-m)      # 手のまわりは、ただの肌の色
    return sat(a, .72)*A6(.50, .54, .58)*(1+.035*nz6(2)+.03*nz6(9)), .85, 2
mk('hada6', t_hada)
mk('tetsu6', lambda: ((np.zeros((S, S, 3), np.float32)+A6(26, 27, 28))*(1+.16*nz6(5)+.10*nz6(1.5))+A6(12, 22, 38)*np.clip(nz6(22)-1.1, 0, 1), .7, 5))
mk('yami', lambda: (np.zeros((S, S, 3), np.float32)+A6(8, 6, 6)+nz6(6), 1., 0))
if os.environ.get('TEXONLY'): raise SystemExit
# ---------------- 道具
bx = lambda c, s_, m='plank', b=0, rot=(0, 0, 0), sc=1.4, al=2: box(c, s_, m, b, rot, sc, al)
KEYS6 = ('plank', 'kabe6', 'fusu6', 'tata6', 'yuka6', 'te6', 'ita6', 'shoji', 'glow', 'yami', 'iron', 'stone', 'nuno6', 'zabu', 'shu', 'bronze', 'straw', 'doro')
GG = lambda: {k: [] for k in KEYS6}
def bl(n, g):      # 質感ごとに分け直してから組む
    d = {}
    for o in (o for v in g.values() for o in v): d.setdefault(o.data.materials[0].name, []).append(o)
    build(n, d)
def quad(P, uv, m, two=False):
    V = [tuple(p) for p in P]; F = [(0, 1, 2, 3)]; U = [uv]
    if two: d_ = (Vector(P[1])-Vector(P[0])).cross(Vector(P[2])-Vector(P[0])).normalized()*-.004; V += [tuple(Vector(p)+d_) for p in P]; F.append((7, 6, 5, 4)); U.append(uv[::-1])      # 裏は、わずかにずらす（同じ場所の面は、まとめる時に消える）
    me = bpy.data.meshes.new('q'); me.from_pydata(V, [], F); ul = me.uv_layers.new(); ul.data.foreach_set('uv', np.array(U, np.float32).ravel()); me.materials.append(M(m)); o = bpy.data.objects.new('q', me); bpy.context.collection.objects.link(o); return o
def wall(g, m, a, b, z0, z1, uv=None, th=0.):      # 縦の一枚。a→b の左手（-法線）ではなく、部屋の内を向く面。表裏とも描く
    L_ = math.hypot(b[0]-a[0], b[1]-a[1]); u = uv or ((0, 0), (L_/2.6, (z1-z0)/2.6)); g[m].append(quad([(*a, z0), (*b, z0), (*b, z1), (*a, z1)], [(u[0][0], u[0][1]), (u[1][0], u[0][1]), (u[1][0], u[1][1]), (u[0][0], u[1][1])], m, True))
def fusuma(g, x, y, w, h_, side=False, m='fusu6', q=0, s_=1, k=4):      # 襖一枚：黒い縁、丸い引手
    at = (lambda u, v, z: (x+v, y+u, z)) if side else (lambda u, v, z: (x+u, y+v, z)); sz = (lambda a, b, c: (b, a, c)) if side else (lambda a, b, c: (a, b, c)); a, b = at(-w/2, 0, 0), at(w/2, 0, 0); u0 = q/k+.004; u1 = (q+1)/k-.004
    if m == 'te6': c_, r_ = q % 2, q//2; wall(g, m, a[:2], b[:2], .10, h_, ((c_/2+.006, r_/2+.006), (c_/2+.494, r_/2+.494)))
    else: r = random.random(); wall(g, m, a[:2], b[:2], .10, h_, ((r, .02+r*.1), (r+w/2.4, .02+r*.1+(h_-.1)/2.4)))
    g['plank'] += [bx(at(0, 0, z), sz(w, .05, .05), 'plank', 0, al=0) for z in (.10, h_-.02)]+[bx(at(q_*(w/2-.02), 0, h_/2), sz(.045, .05, h_), 'plank') for q_ in (-1, 1)]
    for d in (-1, 1): o = lathe([(0, .055), (.012, .05), (.004, .03), (.002, .001)], 12, 'iron', .3, (0, 0)); o.rotation_euler = (math.pi/2*(-d if not side else 0), math.pi/2*(d if side else 0), 0); o.location = at(s_*(w/2-.13), d*.008, .92); bpy.context.view_layer.update(); g['iron'].append(o)
def frame(g, x, y, W_, D_, HH, zk=2.35, posts=True):      # 鴨居・長押・小壁・柱（四辺）
    for q in (-1, 1):
        g['plank'] += [bx((x, y+q*D_/2, zk), (W_, .16, .15), 'plank', al=0, sc=2), bx((x+q*W_/2, y, zk), (.16, D_, .15), 'plank', al=1, sc=2), bx((x, y+q*D_/2, HH-.06), (W_, .14, .12), 'plank', al=0, sc=2), bx((x+q*W_/2, y, HH-.06), (.14, D_, .12), 'plank', al=1, sc=2), bx((x, y+q*D_/2, .03), (W_, .16, .06), 'plank', al=0, sc=2), bx((x+q*W_/2, y, .03), (.16, D_, .06), 'plank', al=1, sc=2)]
        wall(g, 'kabe6', (x-W_/2, y+q*(D_/2)), (x+W_/2, y+q*(D_/2)), zk+.07, HH, ((random.random(), .1), (random.random()+W_/2.8, .1+(HH-zk)/2.8))); wall(g, 'kabe6', (x+q*(W_/2), y-D_/2), (x+q*(W_/2), y+D_/2), zk+.07, HH, ((random.random(), .4), (random.random()+D_/2.8, .4+(HH-zk)/2.8)))
        if posts: g['plank'] += [bx((x+q*W_/2, y+q2*D_/2, HH/2), (.20, .20, HH), 'plank', .01) for q2 in (-1, 1)]
def tatami(g, x0, x1, y0, y1, z, up=True, m='tata6'):      # 畳の敷き詰め。二畳で絵一枚（1.82 角）
    nx, ny = max(1, round((x1-x0)/1.82)), max(1, round((y1-y0)/1.82)); w, d = (x1-x0)/nx, (y1-y0)/ny
    for i in range(nx):
        for j in range(ny):
            P = [(x0+i*w, y0+j*d, z), (x0+(i+1)*w, y0+j*d, z), (x0+(i+1)*w, y0+(j+1)*d, z), (x0+i*w, y0+(j+1)*d, z)]; U = [(0, 0), (1, 0), (1, 1), (0, 1)]; U = U if (i+j) % 2 else U[1:]+U[:1]
            g[m].append(quad(P if up else P[::-1], U if up else U[::-1], m))
def nuno(g, x, y, z, w, L_, a, q): L_ *= 1.25; v1 = min(.995, .10+L_/(4*w)*1.7); dx, dy = math.cos(a)*w/2, math.sin(a)*w/2; g['nuno6'].append(quad([(x-dx, y-dy, z-L_), (x+dx, y+dy, z-L_), (x+dx, y+dy, z), (x-dx, y-dy, z)], [(q/4+.004, .06), ((q+1)/4-.004, .06), ((q+1)/4-.004, v1), (q/4+.004, v1)], 'nuno6', True))
def shoji6(g, x, y, w, h_, side=False, s_=1, z0=.55, broken=0):      # 古い障子。紙は暗く、所々破れて闇が見える
    at = (lambda u, v, z: (x+v, y+u, z)) if side else (lambda u, v, z: (x+u, y+v, z)); sz = (lambda a, b, c: (b, a, c)) if side else (lambda a, b, c: (a, b, c)); nx, nz = 4, 6; cw, ch = w/nx, (h_-z0)/nz; r = random.Random(int(x*7+y*13)+broken)
    for i in range(nx):
        for j in range(nz):
            if r.random() < .14+.1*broken: continue
            a, b = at(-w/2+i*cw, -.012, 0), at(-w/2+(i+1)*cw, -.012, 0); wall(g, 'shoji', a[:2], b[:2], z0+j*ch, z0+(j+1)*ch, ((r.random(), r.random()),)*1 and ((.1*i, .1*j), (.1*i+.25, .1*j+.25)))
    g['plank'] += [bx(at(-w/2+w*i/nx, 0, (h_+z0)/2), sz(.022 if 0 < i < nx else .05, .035, h_-z0), 'plank') for i in range(nx+1)]+[bx(at(0, 0, z0+(h_-z0)*j/nz), sz(w, .035, .02 if 0 < j < nz else .05), 'plank', al=1 if side else 0) for j in range(nz+1)]+[bx(at(0, 0, z0/2), sz(w, .04, z0), 'ita6')]
def shell(cx, cy, W_, D_, HH): solid((cx, cy, 0, 0), (0, 0, -1), (W_+3, D_+3, 2), 'Floor'); [solid((cx, cy, 0, 0), (q*(W_/2+.25), 0, HH/2), (.5, D_+1, HH), 'House') for q in (-1, 1)]; [solid((cx, cy, 0, 0), (0, q*(D_/2+.25), HH/2), (W_+1, .5, HH), 'House') for q in (-1, 1)]; solid((cx, cy, 0, 0), (0, 0, HH+.25), (W_, D_, .5), 'House')
def cushion(at, w, a=0.):
    n = 9; V = []
    for j in range(n):
        for i in range(n): u, v = i/(n-1)*2-1, j/(n-1)*2-1; e = max(abs(u), abs(v)); V.append((u*w/2*(1-.03*(1-abs(v))), v*w/2*(1-.03*(1-abs(u))), .025+.075*(1-e**4)**.7-.03*math.exp(-(u*u+v*v)*26)))
    F = [(j*n+i, j*n+i+1, (j+1)*n+i+1, (j+1)*n+i) for j in range(n-1) for i in range(n-1)]; o = mesh('z', V, F, mat=M('zabu')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x/.7, c.y/.7)); o.rotation_euler = (0, 0, a); o.location = at; return o
def bowl(g, x, y, z, s_=1., ink=True):      # 椀。中身は墨
    g['stone'].append(lathe([(z, .035*s_), (z+.015*s_, .038*s_), (z+.03*s_, .062*s_), (z+.065*s_, .088*s_), (z+.068*s_, .084*s_), (z+.045*s_, .072*s_)], 14, 'stone', .25, (x, y)))
    if ink: g['yami'].append(lathe([(z+.052*s_, .076*s_), (z+.053*s_, .001)], 14, 'yami', .3, (x, y)))
# ---------------- 小道具
g = GG(); g['zabu'] = [cushion((0, 0, 0), .66)]; bl('Zabu6', g)
g = GG(); g['plank'] += [bx((0, 0, .24), (.50, .40, .03), 'plank', .006)]+[bx((x, y, .265), a, 'plank') for x, y, a in ((0, .19, (.50, .02, .04)), (0, -.19, (.50, .02, .04)), (.24, 0, (.02, .40, .04)), (-.24, 0, (.02, .40, .04)))]+[bx((a*.20, b*.15, .115), (.045, .045, .23), 'plank', .006) for a in (-1, 1) for b in (-1, 1)]+[bx((.02+q*.012, -.13, .262), (.24, .007, .006), 'plank', 0, (0, 0, .06*q)) for q in (-1, 1)]; bl('Zen6', g)
g = GG(); bowl(g, 0, 0, 0, 1.25); bl('Wan6', g)
def andon(g, lit=True):
    g['plank'] += [bx((x, y, .33), (.03, .03, .66), 'plank', .003) for x in (-.15, .15) for y in (-.15, .15)]+[bx((0, 0, z), (.33, .33, .022), 'plank') for z in (.05, .62)]
    for z in (.10, .27, .44, .60): g['plank'] += [bx((0, q*.15, z), (.30, .014, .014), 'plank', al=0) for q in (-1, 1)]+[bx((q*.15, 0, z), (.014, .30, .014), 'plank', al=1) for q in (-1, 1)]
    g['plank'] += [bx((0, q*.15, .35), (.012, .012, .5), 'plank') for q in (-1, 1)]+[bx((q*.15, 0, .35), (.012, .012, .5), 'plank') for q in (-1, 1)]; m = 'glow' if lit else 'shoji'
    for q in (-1, 1): wall(g, m, (-.142, q*.142), (.142, q*.142), .09, .60, ((0, 0), (.25, .4))); wall(g, m, (q*.142, -.142), (q*.142, .142), .09, .60, ((0, 0), (.25, .4)))
g = GG(); andon(g); bl('Andon6', g); g = GG(); andon(g, False); bl('AndonX6', g)
def jiku(g):      # 掛け軸：墨で塗りつぶされた名
    wall(g, 'fusu6', (-.24, -.02), (.24, -.02), 1.02, 2.12, ((.1, .1), (.28, .5))); wall(g, 'nuno6', (-.17, -.026), (.17, -.026), 1.2, 1.95, ((.10, .90), (.14, .97))); g['plank'] += [bx((0, -.02, z), (.56, .03, .035), 'plank', al=0) for z in (1.01, 2.13)]; g['yami'].append(quad([(-.05, -.03, 1.34), (.05, -.03, 1.32), (.055, -.03, 1.80), (-.045, -.03, 1.82)], [(0, 0), (1, 0), (1, 1), (0, 1)], 'yami', True))
g = GG(); jiku(g); bl('Jiku6', g)
def hansho(g):      # 半鐘：梁から吊る。木槌
    g['bronze'].append(lathe([(1.62, .27), (1.63, .30), (1.70, .29), (1.78, .27), (2.05, .24), (2.16, .20), (2.22, .10), (2.24, .001)], 20, 'bronze', .6)); g['bronze'].append(lathe([(1.62, .27), (1.66, .24), (2.05, .20), (2.15, .10)], 20, 'bronze', .6)); g['bronze'] += [lathe([(z, r+.012), (z+.03, r+.012)], 20, 'bronze', .6) for z, r in ((1.72, .285), (1.80, .268), (2.02, .243))]+[tube([(-.06, 0, 2.22), (-.05, 0, 2.32), (.05, 0, 2.32), (.06, 0, 2.22)], .02, 'bronze', 6)]
    g['bronze'] += [lathe([(0, .016), (.014, .010), (.018, .001)], 6, 'bronze', .2) for _ in range(0)]; g['straw'] = [tube([(0, 0, 2.30), (0, 0, 2.58)], .022, 'straw', 6, .3)]
g = GG(); hansho(g); g['plank'] += [bx((q*.75, 0, 1.38), (.15, .15, 2.76), 'plank', .01) for q in (-1, 1)]+[bx((0, 0, 2.66), (2.0, .16, .17), 'plank', .01, al=0), bx((0, 0, .5), (1.5, .08, .10), 'plank', al=0)]+[bx((0, q*.34, 2.98), (2.3, .78, .05), 'ita6', 0, (q*-.42, 0, 0), al=0) for q in (-1, 1)]+[bx((0, 0, 3.15), (2.35, .12, .10), 'plank', al=0), tube([(.52, -.12, 1.55), (.52, -.12, 2.05)], .018, 'plank', 6), bx((.52, -.12, 1.50), (.20, .09, .09), 'plank', .02, al=0)]; g['straw'].append(tube([(.52, -.12, 2.05), (.52, -.10, 2.60)], .010, 'straw', 5, .3)); bl('Hansho6', g)
def gando():      # 龕灯：黒い鉄の筒、中に蝋燭、木の取っ手、赤い紐と鈴。口は -y
    g = GG(); g['shu'] = []; P = [(-.20, .150), (-.19, .158), (-.15, .148), (-.02, .125), (.09, .105), (.115, .08), (.12, .001)]; o = lathe([(-z, r) for z, r in P][::-1], 20, 'tetsu6', .4); i_ = lathe([(-z, r) for z, r in ((-.198, .148), (-.02, .115), (.08, .09), (.10, .001))], 20, 'bronze', .4); r1 = [lathe([(-z-.012, r+.008), (-z+.012, r+.008)], 20, 'tetsu6', .4) for z, r in ((-.17, .152), (.0, .121))]
    for q in [o, i_]+r1: q.rotation_euler = (math.pi/2, 0, 0)
    g['iron'] += [o]+r1; g['bronze'].append(i_); g['iron'].append(tube([(0, .11, .0), (0, .16, .03), (0, .17, .13)], .012, 'tetsu6', 6)); g['plank'].append(tube([(0, .17, .12), (0, .10, .20), (0, -.02, .215), (0, -.10, .20)], (.018, .021, .021, .017), 'plank', 8, .4)); g['iron'].append(tube([(0, -.10, .20), (0, -.10, .13)], .010, 'tetsu6', 6)); g['glow'].append(lathe([(-.06, .014), (.0, .014), (.02, .008), (.045, .001)], 8, 'glow', .3, (0, -.03)))
    g['shu'].append(tube([(0, .165, .06), (.03, .175, -.02), (.02, .17, -.11), (-.01, .165, -.18)], .007, 'shu', 5, .2)); g['kin6'] = [] ; g['bronze'].append(lathe([(-.232, .001), (-.225, .016), (-.205, .025), (-.185, .016), (-.180, .001)], 10, 'bronze', .2, (-.01, .165))); g.pop('kin6'); return g
bpy.context.view_layer.update(); bl('Gando6', gando())
def te():      # 灯りを差し出す手。右手で取っ手を握り、黒い袖が、闇へ続く
    sys.path.insert(0, f'{ROOT}/tools'); import body_base as B; V, F, uv, UV, Wt, H5 = B.rig(); G_ = json.load(open(f'{ROOT}/art/base/grips.json')); sk = B.Skin(V, Wt, H5, G_); D = {n: np.eye(3) for n in B.NAMES}; P = {n: np.array(sk.rest(n), float) for n in B.NAMES}; sk.fingers(D, P, 'L', G_['main'] if isinstance(G_['main'], str) is False else 'main'); X = sk.skin(D, P); w = np.array([148., 30, 440]); el = np.array([135., 38, 565]); fa = (el-w)/np.linalg.norm(el-w)
    arm = [i for i, n in enumerate(B.NAMES) if n[-1] == 'L' and (n[:4] in ('Hand', 'Fore', 'FTwi', 'Wris') or n[:-2] in ('Thumb', 'Index', 'Middle', 'Ring', 'Pinky'))]; k = (Wt[:, arm].sum(1) > .5) & (np.linalg.norm(V-w, axis=1) < 260) & ((V-w)@fa < 105); fk_ = k[F].all(1); id_ = -np.ones(len(V), int); id_[k] = np.arange(k.sum()); Q = X[k]
    kn = [X[np.argmin(np.linalg.norm(V-np.array(H5.J[n][1], float), axis=1))] for n in ('Index', 'Middle', 'Ring', 'Pinky')]; ax = kn[0]-kn[3]; ax /= np.linalg.norm(ax); tips = np.mean([X[np.argmin(np.linalg.norm(V-np.array(H5.J[n][3], float), axis=1))] for n in ('Index', 'Middle', 'Ring', 'Pinky')], 0); base = np.mean([H5.J[n][0] for n in ('Index', 'Middle', 'Ring', 'Pinky')], 0); c = (np.mean(kn, 0)+tips+base)/3; f2 = fa-ax*(fa@ax); f2 /= np.linalg.norm(f2)
    R_ = np.stack([ax, f2, np.cross(ax, f2)]); L_ = (Q-c) @ R_.T      # 列: 前（人差し指側）, 前腕の向き, のこり
    side = 1. if ((np.mean(kn, 0)-c) @ R_.T)[2] > 0 else -1.; s_ = .001*1.88; an = math.radians(float(os.environ.get('TEAN', 14))); fx, fz = -math.cos(an), -math.sin(an); ux, uz = -math.sin(an)*-1, math.cos(an)*-1; up_ = np.array([-fz, 0, fx])*-1.; o_ = np.stack([-L_[:, 0], L_[:, 1], L_[:, 2]*side], 1)*s_; W3 = o_[:, :1]*np.array([[0, 1., 0]])+o_[:, 1:2]*np.array([[fx, 0, fz]])+o_[:, 2:]*np.array([[fz, 0, -fx]]); W3 += np.array([0, .04, .205]); Fs = id_[F[fk_]]; M3 = np.linalg.det(np.stack([[0, -1., 0], [fx, 0, fz], [side*fz, 0, -side*fx]])@np.eye(3))*np.linalg.det(R_); Fs = Fs if M3 > 0 else Fs[:, ::-1]
    o = mesh('te', W3.tolist(), [tuple(map(int, q)) for q in Fs], mat=M('hada6')); ul = o.data.uv_layers.new(); U_ = (np.asarray(uv, float)[UV[fk_]]-np.array(HAND_[:2]))/(np.array(HAND_[2:])-np.array(HAND_[:2])); print('手の絵', U_.reshape(-1, 2).min(0).round(3), U_.reshape(-1, 2).max(0).round(3)); U_ = np.where((U_[..., 1] > 1.).any(1)[:, None, None], .03, U_); U_ = U_ if M3 > 0 else U_[:, ::-1]; ul.data.foreach_set('uv', np.asarray(U_, np.float32).reshape(-1)); al_ = W3 @ np.array([fx, 0, fz]); e = W3[al_ > np.quantile(al_, .96)].mean(0)-np.array([fx, 0, fz])*.07
    d_ = np.array([fx, 0, fz]); sl = tube([tuple(e+d_*q+np.array([0, a, b])) for q, a, b in ((.05, 0, 0), (.0, 0, 0), (.10, .005, -.01), (.30, .03, -.03), (.62, .10, -.08), (1.1, .20, -.18))], (.050, .074, .080, .092, .11, .12), 'sode6', 14, .5); g = gando(); g['hada6'] = [o]; g['sode6'] = [sl]; return g
bl('Te6', te())
def taku():      # 長い卓。椀が七つ
    g = GG(); g['yuka7'] = [bx((0, 0, .36), (2.5, 1.02, .06), 'taku6', .012, sc=1.6, al=0), bx((0, 0, .29), (2.3, .86, .08), 'taku6', .01, al=0)]+[bx((a*1.12, b*.40, .17), (.11, .11, .34), 'taku6', .015) for a in (-1, 1) for b in (-1, 1)]
    for i, x in enumerate((-.80, 0, .80)): bowl(g, x, .33, .39, 1.2); bowl(g, x, -.33, .39, 1.2) if i != 1 else None
    bowl(g, 0, -.33, .39, 1.3); g['stone'].append(lathe([(.39, .09), (.40, .15), (.43, .21), (.434, .20), (.41, .12)], 18, 'stone', .3)); g['yami'].append(lathe([(.424, .185), (.425, .001)], 18, 'yami', .3)); return g
bl('Taku6', taku())
for i in range(3):      # 名の無い、立て板
    g = GG(); r = random.Random(70+i)
    for k in range(9): h_ = r.uniform(.7, 1.9); x, y = r.uniform(-1.5, 1.5), r.uniform(-.7, .7); g['ita6'].append(bx((x, y, h_/2-.1), (r.uniform(.12, .22), .035, h_), 'ita6', 0, (r.gauss(0, .16), r.gauss(0, .13), r.uniform(-.7, .7)), 1.2))
    bl('Tate6'+'ABC'[i], g)
# ---------------- 里：灯の無い灯ノ里
t_ = open(f'{ROOT}/rbx/src/shared/Village.luau').read(); t_ = t_[:t_.index('\ngrow')]
for q in re6.findall(r'\{ "(\w+)", (-?[\d.]+), (-?[\d.]+), (-?[\d.]+), (-?[\d.]+), (-?[\d.]+), ([\d.]+) \}', t_):
    n, x, y, z, yw, tl, s_ = q[0], *map(float, q[1:])
    if q[0] in ('plank', 'plaster', 'glow', 'stone', 'thatch', 'iron', 'bark', 'indigo', 'torii', 'bamboo', 'earth', 'shima', 'mono', 'raidflag', 'shu', 'kurot', 'kin', 'byobu', 'ground', 'PathG', 'Hokora', 'Yao', 'Mushi', 'Fude', 'Mato', 'NoboriA', 'NoboriB', 'Otorii', 'Shime', 'Dan', 'Kazari', 'Koukan', 'Ema', 'Taiko', 'Ishi', 'DevIta', 'DevDai', 'DevKake', 'Omocha', 'Tanmono', 'Monohoshi', 'Kagari') or x > 13.5 and n[:3] in ('Toro', 'Kag') or x < -15 and n in ('Machi', 'Hachi') or n == 'Lamp' and abs(x) > 12: continue
    if n[:6] == 'Bamboo' and math.hypot(x*.9, y-4) > 38: continue
    L.append((n, x, round(y+SATO, 2), z, yw, tl, s_))
for q in re6.findall(r'\{ ([-\d., ]+) \}', [l for l in t_.split('\n') if l.startswith('solid')][0]):
    q = [float(a) for a in q.split(',')]
    if q[0] > 13.5 or q[0] < -13.5 or (q[0], q[1]) in ((0., 33.5), (-5.35, -.4), (5.35, -6.75), (4.95, -16.4), (-5.35, 18.6), (-5.7, -13.0)): continue
    SOLID.append((q[0], round(q[1]+SATO, 2), q[5]/2, q[2], 0, q[3], q[4], q[5], 'House' if q[5] > 2.5 else 'Block'))
solid((0, SATO+4, 0, 0), (0, 0, -1), (90, 96, 2), 'Floor')
put('Hansho6', -3.55, SATO+4.2, 0, 60); solid((-3.55, SATO+4.2, 0, 60), (0, 0, 1.3), (1.7, .3, 2.6), 'Block')
def ie():      # 三十一軒目：表には無い家。閉じた雨戸に布が垂れ、口だけが開いている
    g = GG(); W_, z1 = 9.6, 3.1
    for q in (-1, 1): g['ita6'] += [o for o in boards(q*1.2 if q > 0 else -W_/2, W_/2 if q > 0 else -1.2, 0, False, .05, 2.3, 0, .30, 'ita6')]; wall(g, 'kabe6', (min(q*1.2, q*W_/2), .02), (max(q*1.2, q*W_/2), .02), 2.3, z1); g['plank'] += [bx((q*x, -.06, z1/2), (.22, .22, z1), 'plank', .01) for x in (1.2, 3.0, W_/2)]; wall(g, 'kabe6', (q*W_/2, 0), (q*W_/2, 6.0), 0, z1)
    wall(g, 'kabe6', (-1.2, .02), (1.2, .02), 2.45, z1); g['plank'] += [bx((0, -.06, 2.42), (W_, .2, .2), 'plank', al=0), bx((0, -.06, z1), (W_+.3, .22, .22), 'plank', al=0), bx((0, -.35, .10), (2.9, .7, .20), 'ita6', .01, al=0)]; g['yami'] += [bx((0, .9, 1.2), (2.4, .05, 2.4), 'yami')]+[bx((q*1.2, .45, 1.2), (.04, .9, 2.4), 'yami') for q in (-1, 1)]+[bx((0, .45, 2.4), (2.4, .9, .04), 'yami')]
    r = random.Random(31); [nuno(g, -1.1+i*.31+r.gauss(0, .04), -.10+r.gauss(0, .05), 2.42, .44, r.uniform(.7, 1.5), r.gauss(0, .2), i % 4) for i in range(8)]; [nuno(g, r.uniform(-4.6, 4.6), -1.0+r.gauss(0, .1), 2.95, .5, r.uniform(.6, 1.6), r.gauss(0, .3), i % 4) for i in range(12)]
    t, b_, pt = roof(W_+2.2, 8.4, z1-.15, z1+3.6, 5.0, 'kaya', .34, .10, 1.0, 2.2)
    for o in t+b_: o.location.y += 3.0
    bpy.context.view_layer.update(); g['kaya'] = t; g['plank'] += b_; g['kaya'].append(bx((0, 3.0, z1+3.66), (5.4, .8, .5), 'kaya', .08, sc=2.2)); return g
bl('Ie6', ie()); put('Ie6', 0, SATO+32.4, 0, 0)
solid((0, SATO+32.4, 0, 0), (0, 3.2, 2), (9.6, 6.0, 5), 'House')
g = GG(); r = random.Random(5)      # 裏の通りに垂れる布（軒から軒）
for i in range(9): nuno(g, r.uniform(-3, 3), r.uniform(-.4, .4), 4.1, .62, r.uniform(1.2, 2.4), r.gauss(0, .35), i % 4)
g['straw'].append(tube([(x, 0, 4.12-.35*(1-(x/5.2)**2)+.2) for x in np.linspace(-5.2, 5.2, 11)], .022, 'straw', 5, .4)); bl('Tare6', g); [put('Tare6', 0, SATO+y, 0, a) for y, a in ((-13, 4), (-4, -6), (5, 5), (14, -3), (22.5, 6))]
# ---------------- 膳の座敷：同じ部屋が、奥へ三つ続く
W, HH = 10.8, 3.35; cx, cy = ZEN; g = GG(); random.seed(6)
tatami(g, -W/2, W/2, -15, 15, 0.); tatami(g, -W/2, W/2, -15, 15, HH, False); g['plank'] += [bx((0, y, HH-.05), (W, .10, .10), 'plank', al=0) for y in np.arange(-13.2, 15, 1.82)]
for k in range(3):
    y = -10+k*10; frame(g, 0, y, W, 10, HH)
    for q in (-1, 1):
        for i in range(4):
            yy = y-3.75+i*2.5; wn = (q > 0 and i in (1, 2))
            (shoji6(g, q*W/2, yy, 2.44, 2.28, True, broken=k) if wn else fusuma(g, q*W/2, yy, 2.44, 2.28, True, s_=(1 if i % 2 else -1))); wn and wall(g, 'yami', (q*(W/2+.1), yy-1.3), (q*(W/2+.1), yy+1.3), .05, 2.4)
    for q in (-1, 1): [fusuma(g, q*(2.35+i*1.75)+q*.0, y+5 if k < 2 else y+5, 1.74, 2.28, s_=-q) for i in (0, 1)]
    if k == 0: [fusuma(g, -4.5+i*1.8, -15, 1.8, 2.28, s_=(1 if i % 2 else -1)) for i in range(6)]
r = random.Random(61); [nuno(g, r.uniform(-1.4, 1.4), -5+k*10+r.uniform(-.1, .1), 2.32, .5, r.uniform(.25, .8), r.gauss(0, .2), i % 4) for k in range(3) for i in range(3)]; [nuno(g, r.uniform(-4.5, 4.5), r.uniform(-13, 14), HH, .6, r.uniform(.3, .9), r.uniform(0, 3), i % 4) for i in range(12)]
[g['nuno6'].append(quad([(x-.2, y-.15, .012), (x+.2, y-.15, .012), (x+.2, y+.15, .012), (x-.2, y+.15, .012)], [(.10, .88), (.15, .88), (.15, .96), (.10, .96)], 'nuno6')) for x, y in ((r.uniform(-4.6, 4.6), r.uniform(-14, 14)) for _ in range(26))]
g['yami'].append(bx((0, 15.6, 1.2), (3.2, .05, 2.6), 'yami')); bl('Zashi6', g); put('Zashi6', cx, cy, 0); shell(cx, cy, W, 30, HH); [solid((cx, cy, 0, 0), (q*3.45, y, 1.2), (3.6, .2, 2.4), 'House') for q in (-1, 1) for y in (-5, 5)]
put('Taku6', 0, ZEN[1], 0); solid((0, ZEN[1], 0, 0), (0, 0, .25), (2.5, 1.0, .5), 'Block')
SEAT6 = [(-.80, .92, 0), (0, .92, 0), (.80, .92, 0), (-.80, -.92, 180), (.80, -.92, 180), (1.72, 0, 270)]; [put('Zabu6', x, ZEN[1]+y, 0, a+random.gauss(0, 5)) for x, y, a in SEAT6+[(0, -.98, 180)]]
for i, (x, y) in enumerate(((3.1, 8.0), (3.1, 9.9), (3.1, 11.8), (3.1, 13.7))): put('Zen6', x-.62, ZEN[1]+y, 0, 90); put('Wan6', x-.62, ZEN[1]+y, .26); put('Zabu6', x+.05, ZEN[1]+y, 0, 90)
put('Andon6', -3.6, ZEN[1]+13.6, 0, 8); put('Andon6', -4.4, ZEN[1]-9, 0, 20); LIGHT += [(-3.6, ZEN[1]+13.4, .5, 15, 1.1), (-4.4, ZEN[1]-9, .5, 15, 1.1)]
# ---------------- 同じ座敷：左右が鏡写しの部屋
cx, cy = ONA; W, D, HH = 13.0, 12.6, 3.5; g = GG(); random.seed(8); tatami(g, -W/2, W/2, -D/2, D/2, 0.); tatami(g, -W/2, W/2, -D/2, D/2, HH, False); g['plank'] += [bx((0, y, HH-.05), (W, .10, .10), 'plank', al=0) for y in np.arange(-D/2+.9, D/2, 1.8)]; frame(g, 0, 0, W, D, HH)
for i in range(6): x = -W/2+W*(i+.5)/6; fusuma(g, x, -D/2, W/6-.02, 2.28, s_=(1 if i % 2 else -1))
for q in (-1, 1): [fusuma(g, q*W/2, -D/2+D*(i+.5)/5, D/5-.02, 2.28, True, s_=(1 if i % 2 else -1)) for i in range(5)]; wall(g, 'kabe6', (min(q*4.45, q*W/2), D/2), (max(q*4.45, q*W/2), D/2), .05, 2.3); g['plank'] += [bx((q*x, D/2, 1.17), (.14, .16, 2.34), 'plank') for x in (2.15, 4.45)]
wall(g, 'kabe6', (-2.15, D/2), (2.15, D/2), .05, 2.3); g['plank'].append(bx((0, D/2, 1.17), (.14, .16, 2.34), 'plank')); r = random.Random(9); [nuno(g, r.uniform(-5.5, 5.5), r.uniform(-5, 5.5), HH, .6, r.uniform(.3, .8), r.uniform(0, 3), i % 4) for i in range(10)]
bl('Onaji6', g); put('Onaji6', cx, cy, 0); shell(cx, cy, W, D, HH)
for q, nm_ in ((-1, 'FusuA6'), (1, 'FusuB6')): g = GG(); [fusuma(g, i*1.14, 0, 1.15, 2.28, s_=-i*2, m='fusu6') for i in (-.5, .5)]; bl(nm_, g); put(nm_, q*3.3, cy+D/2-.04, 0)
# 左右で同じ物。名を分け、違う所を画面が作る（L/R）
def twin(n, src, x, y, z, yaw=0):
    for q, s_ in ((-1, 'L'), (1, 'R')):
        for k in SETS[src]: nk = k.replace(src, n+s_); K[nk] = K[k].copy(); K[nk].data = K[k].data.copy(); K[nk].name = f'{nk}__'+K[k].name.split('__')[1].split('.')[0]; bpy.context.collection.objects.link(K[nk]); SETS.setdefault(n+s_, []).append(nk)
        put(n+s_, cx+q*x, cy+y, z, yaw*q)
twin('AnO', 'Andon6', 5.3, 4.6, 0); twin('AnX', 'AndonX6', 5.3, 4.6, 0); twin('ZaO', 'Zabu6', 3.3, 2.2, 0); twin('WaO', 'Wan6', 5.0, 1.0, .26); twin('JiO', 'Jiku6', 5.45, 6.24, 0)
for q in (-1, 1): put('Zen6', q*5.0, cy+1.0, 0); LIGHT.append((q*5.3, cy+4.4, .5, 14, 1.0))
# ---------------- 手の廊下
W, HH = 3.1, 2.75; y0, y1 = -38., 17.4; n = 22; g = GG(); g2 = GG(); random.seed(12); d = (y1-y0)/n; mid = (y0+y1)/2; r = random.Random(13)
for i in range(n):
    y = y0+(i+.5)*d; G_6 = g if i < n//2 else g2; yy = y-mid
    for q in (-1, 1): h6 = r.random() < .8; fusuma(G_6, q*W/2, yy, d-.02, 2.2, True, 'te6' if h6 else 'fusu6', r.randrange(4), 1 if i % 2 else -1); i % 2 == 0 and G_6['plank'].append(bx((q*(W/2+.02), yy-d/2, HH/2), (.16, .16, HH), 'plank', .01)); wall(G_6, 'kabe6', (q*W/2, yy-d/2), (q*W/2, yy+d/2), 2.28, HH, ((i*.9, .1), (i*.9+.9, .3)))
    [nuno(G_6, r.uniform(-1.3, 1.3), yy+r.uniform(-1, 1), HH, .7, r.uniform(.3, .85), r.uniform(-.6, .6), r.randrange(4)) for _ in range(2)]
for q in (-1, 1): g['plank'] += [bx((q*W/2, 0, z), (.14, y1-y0, .13), 'plank', al=1, sc=2) for z in (2.24, HH-.05, .03)]
g['yuka6'].append(quad([(-W/2, y0-mid, 0), (W/2, y0-mid, 0), (W/2, y1-mid, 0), (-W/2, y1-mid, 0)], [(0, 0), (W/2.2, 0), (W/2.2, (y1-y0)/2.2), (0, (y1-y0)/2.2)], 'yuka6')); g['ita6'].append(quad([(-W/2, y0-mid, HH), (W/2, y0-mid, HH), (W/2, y1-mid, HH), (-W/2, y1-mid, HH)][::-1], [(0, 0), (W/2.2, 0), (W/2.2, (y1-y0)/2.2), (0, (y1-y0)/2.2)], 'ita6')); g['plank'] += [bx((0, y-mid, HH-.06), (W, .12, .12), 'plank', al=0) for y in np.arange(y0+.5, y1, 1.6)]
[fusuma(g, q*.78, y0-mid, 1.55, 2.2, s_=-q) for q in (-1, 1)]; wall(g, 'kabe6', (-W/2, y0-mid), (W/2, y0-mid), 2.2, HH)
bl('RoukaA6', g); bl('RoukaB6', g2); put('RoukaA6', 0, mid, 0); put('RoukaB6', 0, mid, 0); solid((0, mid, 0, 0), (0, 0, -1), (6, y1-y0+2, 2), 'Floor'); [solid((0, mid, 0, 0), (q*(W/2+.25), 0, HH/2), (.5, y1-y0, HH), 'House') for q in (-1, 1)]; solid((0, y0, 0, 0), (0, -.25, HH/2), (W, .5, HH), 'House'); solid((0, mid, 0, 0), (0, 0, HH+.25), (W, y1-y0, .5), 'House')
for i, (x, y) in enumerate(((-1.15, -29), (1.15, -13), (-1.15, 3))): put('Andon6', x, y, 0, 12*i); LIGHT.append((x*.9, y, .6, 16, 1.2))
# ---------------- 家主の間
cx, cy = NUS; W, D, HH = 19.0, 18.8, 8.2; g = GG(); random.seed(21); tatami(g, -W/2, W/2, -D/2, D/2, 0.); zk = 2.35
for q in (-1, 1):
    n = 7
    for i in range(n): fusuma(g, q*W/2, -D/2+D*(i+.5)/n, D/n-.02, 2.28, True, 'te6' if i % 3 == 1 else 'fusu6', i % 4, 1 if i % 2 else -1)
    for z0, z1 in ((zk, 4.7), (4.7, HH)): u_ = random.random(); wall(g, 'kabe6' if z0 > 4 else 'fusu6', (q*W/2, -D/2), (q*W/2, D/2), z0, z1, ((u_, z0/4.4), (u_+D/4.4, z1/4.4)))
    g['plank'] += [bx((q*W/2, 0, z), (.24, D, .22), 'plank', al=1, sc=2) for z in (zk, 4.7, HH-.1, .04)]+[bx((q*W/2, -D/2+D*i/4, HH/2), (.34, .34, HH), 'plank', .02) for i in range(5)]
    for i in range(8):
        x = -W/2+W*(i+.5)/8
        if q < 0 and i in (3, 4): continue
        fusuma(g, x, q*D/2, W/8-.02, 2.28, False, 'fusu6', 0, 1 if i % 2 else -1)
    [wall(g, m_, (-W/2, q*D/2), (W/2, q*D/2), z0, z1, ((.3*q, z0/4.4), (.3*q+W/4.4, z1/4.4))) for m_, z0, z1 in (('fusu6', zk, 4.7), ('kabe6', 4.7, HH))]; g['plank'] += [bx((0, q*D/2, z), (W, .24, .22), 'plank', al=0, sc=2) for z in (zk, 4.7, HH-.1)]+[bx((q2*(W/4+.8), q*D/2, .06), (W/2-1.6, .16, .12), 'plank', al=0, sc=2) for q2 in (-1, 1)]+([bx((0, D/2, .06), (3.4, .16, .12), 'plank', al=0)] if q > 0 else [])+[bx((-W/2+W*i/4, q*D/2, HH/2), (.34, .34, HH), 'plank', .02) for i in (0, 1, 3, 4)]
for q in (-1, 1): wall(g, 'kabe6', (min(q*1.6, q*W/8), -D/2), (max(q*1.6, q*W/8), -D/2), 0, zk); g['plank'].append(bx((q*1.62, -D/2, 1.2), (.2, .24, 2.4), 'plank'))
r = random.Random(22); g['plank'] += [bx((0, y, 6.3), (W, .42, .46), 'plank', .03, al=0, sc=2) for y in (-6, 0, 6)]+[bx((x, 0, 6.8), (.36, D, .40), 'plank', .03, al=1, sc=2) for x in (-5, 5)]+[bx((x, y, 7.3), (.24, .24, 1.7), 'plank') for x in (-5, 5) for y in (-6, 0, 6)]; g['yami'].append(quad([(-W/2, -D/2, HH), (W/2, -D/2, HH), (W/2, D/2, HH), (-W/2, D/2, HH)][::-1], [(0, 0), (1, 0), (1, 1), (0, 1)], 'yami'))
[nuno(g, r.uniform(-8, 8), y+r.uniform(-.2, .2), 6.1, .9, r.uniform(1.0, 2.8), r.gauss(0, .3), i % 4) for y in (-6, 0, 6) for i in range(9)]; [shoji6(g, q*(W/2-.10), y, 2.2, 6.4, True, z0=5.0) for q in (-1, 1) for y in (-3, 3)]
bl('Nushi6', g); put('Nushi6', cx, cy, 0); shell(cx, cy, W, D, HH); SOLID.pop(-3); [solid((cx, cy-D/2-.25, 0, 0), (q*(W/4+.8), 0, HH/2), (W/2-1.6, .5, HH), 'House') for q in (-1, 1)]; solid((cx, cy-D/2-.25, 0, 0), (0, 0, 5.4), (3.4, .5, 5.6), 'House')
g = GG(); hansho(g); g['plank'] += [bx((q*.75, 0, 1.38), (.15, .15, 2.76), 'plank', .01) for q in (-1, 1)]+[bx((0, 0, 2.66), (2.0, .16, .17), 'plank', .01, al=0), tube([(.52, -.12, 1.55), (.52, -.12, 2.05)], .018, 'plank', 6), bx((.52, -.12, 1.50), (.20, .09, .09), 'plank', .02, al=0)]; bl('HanshoB6', g); put('HanshoB6', 0, cy+8.4, 0); solid((0, cy+8.4, 0, 0), (0, 0, 1.3), (1.7, .3, 2.6), 'Block')
[(put('Andon6', x, cy+y, 0, 15*i), LIGHT.append((x*.95, cy+y*.95, .7, 20, 1.5))) for i, (x, y) in enumerate(((-8.4, -8.2), (8.4, -8.2), (-8.4, 8.2), (8.4, 8.2)))]
# 畳の下の口：半鐘のあと、畳が一枚、落ちている
g = GG(); g['yami'].append(quad([(-.95, -.95, .012), (.95, -.95, .012), (.95, .95, .012), (-.95, .95, .012)], [(0, 0), (1, 0), (1, 1), (0, 1)], 'yami')); g['plank'] += [bx((0, q*.98, .03), (2.08, .12, .08), 'plank', al=0) for q in (-1, 1)]+[bx((q*.98, 0, .03), (.12, 2.08, .08), 'plank', al=1) for q in (-1, 1)]+[bx((q*.24, -.6, .06), (.05, .06, .5), 'plank') for q in (-1, 1)]; g['tata6'].append(bx((1.75, .2, .30), (1.8, .9, .06), 'tata6', 0, (0, .5, .15))); bl('Kuchi6', g); put('Kuchi6', 0, cy, 0)
# ---------------- 畳の下の穴
cx, cy = PIT; R_ = 17.4; random.seed(33); r = random.Random(33)
def pitz(x, y): d_ = math.hypot(x, y-cy); return .02*wob(x*2, y*2)+max(0, d_-R_)**1.6*.16
ground('LandAna', -30, 30, cy-30, cy+30, 'doro', 1.1, 3.2, pitz)
g = GG()      # 落ちて、沈んだ畳
for i in range(74):
    a = r.uniform(0, 6.283); d_ = math.sqrt(r.random())*14.6; x, y = d_*math.cos(a), d_*math.sin(a); P = [(-.92, -.46), (.92, -.46), (.92, .46), (-.92, .46)]; t = r.uniform(0, 3.14); z = .035+.0006*i; tz = r.gauss(0, .012); g['tata6'].append(quad([(x+a_*math.cos(t)-b*math.sin(t), y+a_*math.sin(t)+b*math.cos(t), z+tz*a_+.0) for a_, b in P], [(0, 0), (1, 0), (1, .5), (0, .5)], 'tata6'))
bl('Shizu6', g); put('Shizu6', cx, cy, 0)
g = GG(); g3 = GG()      # 頭の上に広がる、逆さの家：欄間・梁・垂れる布・灯の入らない障子
for q in range(12):
    a = q*math.pi/6; a2 = a+math.pi/6; R1 = 20.5; p, p2 = (R1*math.cos(a), R1*math.sin(a)), (R1*math.cos(a2), R1*math.sin(a2)); c_ = ((p[0]+p2[0])/2, (p[1]+p2[1])/2); an = math.atan2(p2[1]-p[1], p2[0]-p[0]); ln = math.hypot(p2[0]-p[0], p2[1]-p[1]); wall(g, 'kabe6', p, p2, 8.6, 12.4); g['plank'] += [bx((*c_, z), (ln, .3, .32), 'plank', 0, (0, 0, an), 2, 0) for z in (8.5, 10.0, 12.3)]+[bx((*p, 10), (.4, .4, 6.4), 'plank', .02)]
    for k in range(3): u = (k+.5)/3; x, y = p[0]+(p2[0]-p[0])*u, p[1]+(p2[1]-p[1])*u; nuno(g3, x*.98, y*.98, 8.6, 1.3, r.uniform(1.6, 4.2), an+r.gauss(0, .2), r.randrange(4))
    if q % 2: wall(g3, 'shoji', (c_[0]*.985-math.cos(an)*1.1, c_[1]*.985-math.sin(an)*1.1), (c_[0]*.985+math.cos(an)*1.1, c_[1]*.985+math.sin(an)*1.1), 6.2, 8.4, ((0, 0), (1.4, 1.4))); g3['plank'] += [bx((c_[0]*.98+math.cos(an)*(i-2)*.55, c_[1]*.98+math.sin(an)*(i-2)*.55, 7.3), (.05, .06, 2.3), 'plank', 0, (0, 0, an)) for i in range(5)]+[bx((c_[0]*.98, c_[1]*.98, 6.2+j*.55), (2.25, .06, .05), 'plank', 0, (0, 0, an), al=0) for j in range(5)]
for i in range(-3, 4): g3['plank'] += [bx((i*5.2, 0, 11.6), (.34, 2*math.sqrt(max(1, 20.5**2-(i*5.2)**2)), .38), 'plank', .02, al=1, sc=2), bx((0, i*5.2, 12.0), (2*math.sqrt(max(1, 20.5**2-(i*5.2)**2)), .30, .34), 'plank', .02, al=0, sc=2)]
for i in range(26): a = r.uniform(0, 6.28); d_ = r.uniform(5, 18); nuno(g3, d_*math.cos(a), d_*math.sin(a), 11.6, 1.2, r.uniform(1.5, 4.6), r.uniform(0, 3), r.randrange(4))
for i in range(-5, 6):
    for j in range(-5, 6):
        x, y = i*3.64, j*3.64
        if math.hypot(x, y) < 19.5 and r.random() < .78 and math.hypot(x, y) > 3: g['tata6'].append(quad([(x-1.8, y-1.8, 12.5), (x+1.8, y-1.8, 12.5), (x+1.8, y+1.8, 12.5), (x-1.8, y+1.8, 12.5)][::-1], [(0, 0), (2, 0), (2, 2), (0, 2)], 'tata6'))
bl('Sakasa6', g); bl('Tareru6', g3); put('Sakasa6', cx, cy, 0); put('Tareru6', cx, cy, 0)
for i in range(46): a = i/46*6.283+r.gauss(0, .03); d_ = r.uniform(17.8, 23.5); put('Tate6'+'ABC'[i % 3], cx+d_*math.cos(a), cy+d_*math.sin(a), pitz(cx+d_*math.cos(a), cy+d_*math.sin(a))-.05, math.degrees(a)+90+r.gauss(0, 14), 0, r.uniform(.9, 1.35))
ANA6 = [(16.2*math.cos(a), cy+16.2*math.sin(a)) for a in (.6, 1.75, 2.75, 3.75, 5.6)]; [(put('Andon6', x, y, 0, 30*i, 0, 1.3), LIGHT.append((x*.97, cy+(y-cy)*.97, .9, 24, 1.7))) for i, (x, y) in enumerate(ANA6)]
solid((cx, cy, 0, 0), (0, 0, -1), (70, 70, 2), 'Floor')
g = GG(); g['yami'] += [quad([(26*math.cos(a), 26*math.sin(a), -2), (26*math.cos(a+.5236), 26*math.sin(a+.5236), -2), (26*math.cos(a+.5236), 26*math.sin(a+.5236), 14), (26*math.cos(a), 26*math.sin(a), 14)], [(0, 0), (1, 0), (1, 1), (0, 1)], 'yami', True) for a in np.arange(0, 6.28, .5236)]+[quad([(-27, -27, 13.6), (27, -27, 13.6), (27, 27, 13.6), (-27, 27, 13.6)][::-1], [(0, 0), (1, 0), (1, 1), (0, 1)], 'yami')]; bl('Yami6', g); put('Yami6', cx, cy, 0)
PT.update(seki=(2.6, -128.6), dochou=(1.7, 98.4), start=(0, SATO-21), bell=(-3.0, SATO+4.6), smith=(-4.8, SATO-6.5), tea=(4.7, SATO-1.5), door=(0, SATO+31.0), zen=(0, ZEN[1]-1.3), zenOut=(0, ZEN[1]+13.9), fuL=(-3.3, ONA[1]+5.6), fuR=(3.3, ONA[1]+5.6), look=(0, ONA[1]+4.6), bell2=(0, NUS[1]+7.5), hole=(0, NUS[1]-1.2), seats=(0, ZEN[1]))
VIEWS = dict(a=((0, SATO-20, 2.2), (0, SATO+10, 1.6), 24, (0, SATO-17, 0)), b=((0, SATO+16, 2.0), (0, SATO+34, 2.2), 26, (0, SATO+20, 0)), c=((-1.6, ZEN[1]-9, 1.9), (.4, ZEN[1]+2, 1.0), 24, (-.6, ZEN[1]-4, 0)), d=((0, ONA[1]-5.6, 2.1), (0, ONA[1]+5, 1.2), 20, (0, ONA[1]-2, 0)), e=((.3, -36, 1.8), (0, -10, 1.3), 24, (0, -31, 0)), f=((0, 19.4, 2.2), (0, 34, 2.6), 18, (0, 24, 0)), g=((0, 92.5, 2.4), (0, 112, 3.4), 18, (0, 97, 0)), k=((0, 400.9, .62), (0, 399.6, .02), 42, (0, 0, -300)), h=((2.6, SATO+1, 1.9), (-3.5, SATO+4.2, 1.6), 30, (0, SATO+4, 0)))

if os.environ.get('VIEW') == 'k': put('Te6', -.12, 400, 0, 0); LIGHT += [(.5, 400.8, 1.2, 20, 2.)]
