# 八章　湯けむりの客。橋と宿の外 → 帳場 → 同じ廊下（四つ角）→ 大浴場 → 三つの客間 → 綴の部屋 → 名札の無い部屋 → 奥座敷
# 見本は art/raw の key_ch8（外）・_choba・_rouka・_yu・_kyaku・_oku。部屋どうしは離れていて、画面が暗転してつなぐ
H = [(-260, 0), (-203.6, 0), (-198.6, .62), (-193.6, 0), (-171.9, 0), (-171.3, .36), (-160, .36), (-158, 0), (200, 0)]
CB, TS, YU, KY, FU, YO, OK = (0, -171), (0, -140), (0, -98), (0, -70), (0, -38), (0, -15), (0, 43)
CLEAR = [(0, -207, 2.6), (0, -185, 4.6), (-1.2, -168, 2.6), (0, -140, 2.0), (0, -99, 6.0), (0, -73, 1.5), (0, -38, 4.8), (0, -15.4, 1.7), (0, 43, 8.6)]
CORR = [(0, -207, 0, -188, 1.55), (0, -175.4, 0, -172.6, 2.3), (-2.9, -171, -2.9, -166, 1.0), (.9, -171, .9, -166, 1.0), (-2.6, -166, .9, -166, .9), (-8, -184, 8, -184, 2.4), (0, -186, 0, -174, 1.35), (-1.2, -175, -1.2, -167, 2.2), (0, -151, 0, -129, 1.45), (-11, -140, 11, -140, 1.45), (0, -106, 0, -95.5, 5.8), (-6.4, -73.2, 6.4, -73.2, 1.3), *[(x, -73, x, -69, 1.3) for x in (-4.6, 0, 4.6)], (0, -42, 0, -34, 4.6), (0, -16.6, 0, -14, 1.6), (0, 28.5, 0, 57, 8.4)]
def bed(y): return math.exp(-((y+198.6)/4.9)**14)      # 沢
def land(x, y):
    if y > -160: return hy(y)
    b = bed(y); fl = hy(y) if b < .02 or abs(x) > 60 else 0.; far = max(0, abs(x)-15-2*math.sin(y*.3)); return fl-b*(2.0+.25*wob(x*2, y*2))+(1-b)*(.05*wob(x*2, y*2)*min(1, max(0, abs(x)-3)/3)+far**1.25*.16)
# ---------------- 道具：六章の屋内の部品を、そのまま使う
_k = open(f'{ROOT}/tools/stage6.py').read(); g6 = np.random.default_rng(66); HAND_ = (.565, .005, .77, .21); _a = _k.index('# ---------------- 道具'); _b = _k.index('def jiku(g)'); exec(_k[_a:_b]); [SETS.pop(n) and [K.pop(k) for k in list(K) if k.startswith(n)] for n in ('Zen6', 'Wan6')]
KEYS6 = (*KEYS6, 'yuka', 'kinp', 'tata8', 'taku6', 'e8', 'ishi8', 'mizu', 'doma', 'plaster', 'kawara', 'bamboo', 'iwa', 'indigo', 'ita', 'kin')
def B(g, c, s, m='plank', al=None, rot=(0, 0, 0), b=0): g[m].append(bx(c, s, m, b, rot, 1.4, al if al is not None else int(np.argmax(s))))
wall0 = wall; ANA = cv2.resize((cv2.imread(f'{OUT}/kabe6_color.jpg').mean(2) < 45).astype(np.float32), (64, 64), interpolation=cv2.INTER_AREA)
def wall(g, m, a, b, z0, z1, uv=None, th=0.):      # 土壁は一間ずつ分け、絵の別の所を使う（剥げが同じ間隔で並ばない）
    if m != 'kabe6': return wall0(g, m, a, b, z0, z1, uv, th)
    L_ = math.hypot(b[0]-a[0], b[1]-a[1]); n = max(1, round(L_/2.3)); r = random.Random(int(a[0]*31+a[1]*17+z0*13+b[0]*7))
    for i in range(n): p, q = [(a[0]+(b[0]-a[0])*t, a[1]+(b[1]-a[1])*t) for t in (i/n, (i+1)/n)]; w, h = L_/n/4.8, (z1-z0)/4.8; c = [(r.random(), r.random()) for _ in range(1 if r.random() < .22 else 9)]; u, v = min(c, key=lambda p: ANA[np.ix_(np.arange(int((1-p[1]-h)*64), int((1-p[1])*64)+1) % 64, np.arange(int(p[0]*64), int((p[0]+w)*64)+1) % 64)].mean()); wall0(g, m, p, q, z0, z1, ((u, v), (u+w, v+h)))
def soft(g, c, s, m='plaster', e=.45, rot=0.):      # 綿の入った物。角の丸い箱
    pw = lambda v: math.copysign(abs(v)**e, v); nu, nv = 14, 7; V = [(pw(math.cos(v))*pw(math.cos(u))*s[0]/2, pw(math.cos(v))*pw(math.sin(u))*s[1]/2, pw(math.sin(v))*s[2]/2) for v in np.linspace(-1.5, 1.5, nv) for u in np.linspace(0, 6.2832, nu+1)[:-1]]; F = [(j*nu+i, j*nu+(i+1) % nu, (j+1)*nu+(i+1) % nu, (j+1)*nu+i) for j in range(nv-1) for i in range(nu)]+[tuple(range(nu))[::-1], tuple((nv-1)*nu+i for i in range(nu))]
    o = mesh('so', V, F, mat=M(m)); o.data.uv_layers.new(); uvs(o, lambda u, v, c_, q: (c_.x/1.6, (c_.y+c_.z)/1.6)); o.location = c; o.rotation_euler = (0, 0, rot); [setattr(q, 'use_smooth', True) for q in o.data.polygons]; bpy.context.view_layer.update(); g[m].append(o)
def flat(g, m, x0, x1, y0, y1, z, up=True, sc=2.2, turn=False):
    P = [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)]; U = [(p[1]/sc, p[0]/sc) if turn else (p[0]/sc, p[1]/sc) for p in P]; g[m].append(quad(P if up else P[::-1], U if up else U[::-1], m))
def e8(g, x, y, w, h_, q, half, side=False, s_=1):      # 絵のある襖。half 0=左 1=右。絵は二枚で一組
    fusuma(g, x, y, w, h_, side, 'fusu6', 0, s_); o = [v for v in g['fusu6']][-1]; g['fusu6'].remove(o); u0 = (q % 2)/2+half/4*.98+.003; v0 = 1-(q//2+1)/2+.004; u1, v1 = u0+.243, v0+.49; a, b = ((x, y-w/2), (x, y+w/2)) if side else ((x-w/2, y), (x+w/2, y)); wall(g, 'e8', a, b, .10, h_, ((u0, v0), (u1, v1)))
def sho(g, x, y, w, h_, side=False, z0=.62, nx=5, nz=7, lit=False, low=True):      # 障子。破れは無い（掃除の行き届いた宿）
    at = (lambda u, v, z: (x+v, y+u, z)) if side else (lambda u, v, z: (x+u, y+v, z)); sz = (lambda a, b, c: (b, a, c)) if side else (lambda a, b, c: (a, b, c)); a, b = at(-w/2, 0, 0), at(w/2, 0, 0); wall(g, 'glow' if lit else 'shoji', a[:2], b[:2], z0, h_, ((0, 0), (w/2.2, (h_-z0)/2.2)))
    for i in range(nx+1): B(g, at(-w/2+w*i/nx, 0, (h_+z0)/2), sz(.022 if 0 < i < nx else .055, .04, h_-z0), al=2)
    for j in range(nz+1): B(g, at(0, 0, z0+(h_-z0)*j/nz), sz(w, .04, .022 if 0 < j < nz else .055), al=1 if side else 0)
    if low: B(g, at(0, 0, z0/2), sz(w, .035, z0), 'plank', al=2)
def lamp(x, y, z, r=14, e=1., put_=True, yaw=0, n='Andon6', s=1.3): put_ and put(n, x, y, z, yaw, 0, s); LIGHT.append((round(x, 2), round(y, 2), round(z+.5, 2), r, e))
def oke(g, x, y, z=0., s=1.): g['ita'].append(lathe([(z, .15*s), (z+.02*s, .16*s), (z+.24*s, .185*s), (z+.24*s, .165*s), (z+.05*s, .145*s), (z+.05*s, .001)], 16, 'ita', .5, (x, y))); g['straw'] += [tube([(x+r*s*math.cos(t), y+r*s*math.sin(t), z+h_*s) for t in np.linspace(0, 6.283, 17)], .008*s, 'straw', 5, .3, False) for h_, r in ((.05, .168), (.18, .184))]; [B(g, (x+q*.175*s, y, z+.28*s), (.025*s, .06*s, .12*s), 'ita', 2) for q in (-1, 1)]
g = GG(); oke(g, 0, 0); bl('Oke8', g)
g = GG(); B(g, (0, 0, .235), (.40, .24, .035), 'ita', 0); [B(g, (q*.14, 0, .11), (.035, .21, .22), 'ita', 2, (0, q*-.12, 0)) for q in (-1, 1)]; B(g, (0, 0, .10), (.28, .03, .04), 'ita', 0); bl('Isu8', g)
g = GG(); r = random.Random(3)      # 草履一足
for q in (-1, 1):
    n = 14; P = [(q*.065+.045*math.cos(t)*(1+.12*math.sin(t)), .125*math.sin(t)) for t in np.linspace(0, 6.283, n+1)[:-1]]; V = [(*p, z) for z in (.004, .026) for p in P]; o = mesh('zo', V, [tuple(range(n, 2*n))]+[(i, (i+1) % n, n+(i+1) % n, n+i) for i in range(n)], mat=M('straw')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, w: (c.x/.3, c.y/.3)); g['straw'].append(o)
    g['zabu'] += [tube([(q*.065+s_*.04, -.02, .028), (q*.065+s_*.025, .03, .052), (q*.065, .075, .03)], .006, 'zabu', 5, .3) for s_ in (-1, 1)]
bl('Zori8', g)
g = GG(); andon(g, True)      # 四つ角の行灯。手前の一面が開いていて、火が見える
for o in list(g['glow']):
    if max(v.co.y for v in o.data.vertices) < -.13: g['glow'].remove(o); wall(g, 'shoji', (.15, -.145), (.40, -.30), .09, .60, ((0, 0), (.25, .4)))
for z in (.09, .345, .60): g['plank'].append(tube([(.15, -.148, z), (.40, -.303, z)], .008, 'plank', 4))
g['plank'].append(tube([(.40, -.303, .09), (.40, -.303, .60)], .009, 'plank', 4)); g['straw'].append(lathe([(.06, .03), (.20, .026), (.20, .001)], 10, 'plaster', .3)); g['plaster'] += g.pop('straw'); bl('Tomo8', g)
def futon(g, x, y): [soft(g, (x+random.gauss(0, .012), y, .07+i*.105), (.98-.03*i, .66, .125), 'shoji', .38, random.gauss(0, .03)) for i in range(4)]; soft(g, (x, y+.02, .50), (.50, .27, .15), 'shoji', .6, .1)
def tsukue(g, x, y, w=1.25, d=.62): B(g, (x, y, .36), (w, d, .05), 'taku6', 0, b=.008); [B(g, (x+a*(w/2-.09), y+b*(d/2-.08), .17), (.07, .07, .34), 'taku6', 2) for a in (-1, 1) for b in (-1, 1)]; B(g, (x, y, .30), (w-.16, d-.14, .06), 'taku6', 0)
def ceil(g, x0, x1, y0, y1, HH, st=.62, m='ita6'):      # 棹縁天井
    flat(g, m, x0, x1, y0, y1, HH, False, 2.0); [B(g, ((x0+x1)/2, y, HH-.02), (x1-x0, .045, .05), al=0) for y in np.arange(y0+st/2, y1, st*1.5)]; B(g, ((x0+x1)/2, (y0+y1)/2, HH-.05), (.07, y1-y0, .07), al=1)
# ---------------- 外：沢と橋、庭、三階建ての宿
random.seed(80); MM = {}
ground('Land0', -46, 46, -232, -178.1, 'doro', 1.1, 3.2); LANDN = 1
g = GG(); n = 22      # 太鼓橋
for i in range(n*2): y = -204+(i+.5)*10.8/(n*2); B(g, (random.gauss(0, .015), y, hy(y)-.045), (3.7, .235, .07), 'plank', 0, (math.atan((hy(y+.1)-hy(y-.1))/.2), 0, random.gauss(0, .004)))
for q in (-1, 1):
    ys = np.linspace(-204.1, -193.1, 9); P = [(q*1.86, y, hy(y)) for y in ys]; [B(g, (p[0], p[1], p[2]+(.5 if 0 < i < 8 else .62)), ((.15, .15, 1.06) if 0 < i < 8 else (.22, .22, 1.34)), 'plank', 2, b=.01) for i, p in enumerate(P)]
    for a, b in zip(P[:-1], P[1:]):
        t = math.atan2(b[2]-a[2], b[1]-a[1]); c = [(u+v)/2 for u, v in zip(a, b)]; [B(g, (c[0], c[1], c[2]+z), (.09, math.dist(a, b)+.02, h_), 'plank', 1, (t, 0, 0)) for z, h_ in ((1.0, .10), (.68, .07), (.36, .07))]; solid((0, 0, 0, 0), (c[0], c[1], c[2]+.8), (.3, math.dist(a, b)+.1, 1.8), 'Block')
    B(g, (q*1.55, -198.6, .30), (.22, 9.6, .26), 'plank', 1); [B(g, (q*1.4, y, -.9), (.26, .26, 2.6), 'plank', 2) for y in (-201.4, -198.6, -195.8)]
bl('Hashi8', g); put('Hashi8', 0, 0, 0)
g = GG(); flat(g, 'mizu', -46, 46, -203.2, -194, -1.25); bl('Sawa8', g); put('Sawa8', 0, 0, 0)
for i in range(3): rock2('Iwa8'+'ABC'[i], (.55, .45, .40), 81+i, 'iwa', 3)
r = random.Random(4)
for y0, d in ((-203.9, 1), (-193.3, -1)):      # 両岸の石積みと、川原の石
    for i in range(116):
        x = -23+i*.4+r.gauss(0, .08); lv = i % 3
        if abs(x) < 2.05: continue
        put('Iwa8'+r.choice('ABC'), x, y0+d*(.42-.2*lv)+r.gauss(0, .06), -.95+.42*lv, r.uniform(0, 360), r.uniform(-14, 14), r.uniform(1.15, 1.5))
    for q in (-1, 1): solid((q*24.0, y0, 0, 0), (0, 0, .6), (44, .6, 2.4), 'Block')
for i in range(52): x = r.choice((-1, 1))*r.uniform(2.4, 22); put('Iwa8'+r.choice('ABC'), x, r.uniform(-201.8, -195.2), r.uniform(-1.7, -1.2), r.uniform(0, 360), r.uniform(-20, 20), r.uniform(.6, 2.1))
def yado():      # 三階建て。幅 26、正面が y=0、奥へ 9
    g = GG(); W_, D_ = 26., 9.; z = [0, 3.1, 5.9, 8.6]; c = 0
    def band(f, x0, x1, h0, h1, kind):      # 一間ぶん
        w, x = x1-x0, (x0+x1)/2
        if kind == 'g': sho(g, x-w/4, .0-f, w/2-.02, h1, False, h0, 4, 5, True, False); sho(g, x+w/4, .0-f, w/2-.02, h1, False, h0, 4, 5, True, False)
        elif kind == 'd': g['yami'].append(bx((x, .3-f, (h0+h1)/2), (w, .04, h1-h0), 'yami')); sho(g, x-w/2+.35, -f, .7, h1, False, h0, 2, 5, False, False)
        elif kind == 'k': wall(g, 'glow', (x0, .02-f), (x1, .02-f), h0, h1, ((0, 0), (w/2.2, .5))); [B(g, (x0+w*(i+.5)/14, -.04-f, (h0+h1)/2), (.05, .06, h1-h0), al=2) for i in range(14)]; [B(g, (x, -.05-f, v), (w, .05, .06), al=0) for v in (h0, (h0+h1)/2, h1)]
        elif kind == 'w': wall(g, 'kabe6', (x0, .0-f), (x1, .0-f), h0, h1)
        else: g['ita'] += boards(x0, x1, -f, False, h0, h1, 0, .24, 'plank')
    KI = (('i', 'w', 'k', 'k', None, 'w', 'k', 'w'), ('i', 'g', 'g', 'g', 'g', 'i', 'g', 'i'), ('i', 'g', 'g', 'd', 'd', 'g', 'g', 'i')); X = [-13, -10.4, -7.1, -4.0, -1.75, 1.75, 5.0, 9.3, 13]; X2 = [-13, -11.4, -7.6, -3.8, 0, 3.8, 5.4, 11.2, 13]
    for s_ in range(3):
        XS = X if s_ == 0 else X2; b0 = z[s_]
        for i, k in enumerate(KI[s_]):
            if k is None: continue
            band(0, XS[i], XS[i+1], b0+.85, b0+2.25, k); g['ita'] += boards(XS[i], XS[i+1], .0, False, b0+.05, b0+.85, 0, .24, 'plank'); wall(g, 'kabe6', (XS[i], .01), (XS[i+1], .01), b0+2.25, z[s_+1]-.1)
        for x in XS: B(g, (x, -.04, b0+(z[s_+1]-b0)/2), (.22, .22, z[s_+1]-b0), al=2, b=.01)
        for v in (b0+.85, b0+2.27, z[s_+1]-.12): (B(g, (0, -.05, v), (W_, .14, .12), al=0) if s_ or v > b0+1 else [B(g, ((a+b)/2, -.05, v), (b-a, .14, .12), al=0) for a, b in ((-13, -1.75), (1.75, 13))])
        for q in (-1, 1): g['ita'] += [bx((q*W_/2, D_/2, b0+(z[s_+1]-b0)/2), (.05, D_, z[s_+1]-b0), 'ita', 0, al=2)]
        if s_:      # 縁と手すり
            B(g, (0, -.55, b0+.08), (W_-.4, 1.0, .08), al=0); [B(g, (0, -1.0, b0+h_), (W_-.4, .07, .06), al=0) for h_ in (.28, .55, .80)]; [B(g, (x, -1.0, b0+.45), (.08, .08, .82), al=2) for x in np.linspace(-W_/2+.25, W_/2-.25, 15)]
            t = [quad([(-W_/2-.9, -2.0, b0-.62), (W_/2+.9, -2.0, b0-.62), (W_/2+.2, .0, b0+.04), (-W_/2-.2, .0, b0+.04)], [(0, 0), ((W_+1.8)/2.6, 0), ((W_+1.1)/2.6, .82), (.27, .82)], 'kawara')]; g['kawara'] += t; g['ita'].append(quad([(-W_/2-.9, -2.0, b0-.70), (W_/2+.9, -2.0, b0-.70), (W_/2+.2, 0, b0-.08), (-W_/2-.2, 0, b0-.08)][::-1], [(0, 0), (9, 0), (9, .8), (0, .8)], 'ita')); B(g, (0, -2.0, b0-.65), (W_+1.8, .07, .12), al=0); [B(g, (x, -1.0, b0-.40), (.08, 2.0, .09), al=1, rot=(math.atan2(.66, 2.0), 0, 0)) for x in np.linspace(-W_/2, W_/2, 40)]
    t, b_, pt = roof(W_+2.6, D_+3.0, z[3]-.1, z[3]+3.1, 19., 'kawara', .16, .30, 1.2, 2.6); rg = []; ridges(rg, W_+2.6, D_+3.0, z[3]-.1, z[3]+3.1, 19., pt)
    for o in t+b_+rg: o.location.y += D_/2
    g['kawara'] += t+rg; g['plank'] += b_
    # 玄関：唐破風の庇、暖簾、提灯二つ
    n = 18; prof = [(x, 3.02+1.0*math.exp(-(x/1.45)**2)+.10*(abs(x)/3.1)**3) for x in np.linspace(-3.1, 3.1, n+1)]
    for d, m, up in ((0, 'kawara', True), (-.13, 'ita', False)):
        V = [(x, y, v+d) for y in (-3.2, .1) for x, v in prof]; o = mesh('hf', V, [((i, i+1, n+2+i, n+1+i) if up else (n+1+i, n+2+i, i+1, i)) for i in range(n)], mat=M(m)); o.data.uv_layers.new(); uvs(o, lambda u, v, c, w: (c.x/2.6, c.y/2.6)); g[m].append(o)
    g['plank'].append(tube([(x, -3.2, v-.12) for x, v in prof], .10, 'plank', 6, 1.)); g['kawara'].append(tube([(x, -3.24, v+.04) for x, v in prof], .09, 'kawara', 6, 1.)); g['kawara'].append(bx((0, -1.6, 4.10), (.26, 3.4, .22), 'kawara', .04, sc=2.6)); B(g, (0, -3.15, 3.35), (1.3, .08, .5), 'ita', 0, b=.03)
    for q in (-1, 1): B(g, (q*2.35, -2.9, 1.5), (.24, .24, 3.0), al=2, b=.01); B(g, (q*2.35, -1.5, 2.78), (.16, 2.9, .2), al=1); [B(g, (q*1.75, -.02, 1.2), (.2, .24, 2.4), al=2)]
    B(g, (0, -2.9, 2.78), (5.1, .2, .24), al=0); B(g, (0, -.04, 2.42), (3.7, .24, .24), al=0); wall(g, 'kabe6', (-1.75, .01), (1.75, .01), 2.5, 3.0)
    for i in range(6): x = -1.5+i*.6; g['indigo'].append(quad([(x-.29, -2.86, 2.02), (x+.29, -2.86, 2.02), (x+.29, -2.86, 2.66), (x-.29, -2.86, 2.66)], [(i*.2, 0), (i*.2+.2, 0), (i*.2+.2, .25), (i*.2, .25)], 'indigo', True))
    B(g, (0, -2.86, 2.67), (3.7, .04, .04), al=0); g['stone'].append(bx((0, -1.4, .02), (4.6, 2.8, .10), 'stone', .02)); return g
g = yado(); bl('Yado8', g); put('Yado8', 0, -178, 0)
for q in (-1, 1): solid((0, -178, 0, 0), (q*7.4, .3, 1.8), (11.3, .5, 3.6), 'House'); solid((0, -178, 0, 0), (q*2.35, -2.9, 1.4), (.4, .4, 2.8), 'Block')
g = GG(); g['glow'].append(lathe(((-.27, .10), (-.23, .15), (-.10, .175), (.10, .175), (.23, .15), (.27, .10)), 14, 'glow', .5)); g['plank'] += [lathe(((v, .01), (v, .115), (v+.05, .115), (v+.05, .01)), 12, 'plank', .5) for v in (-.31, .26)]+[tube([(0, 0, .30), (0, 0, .62)], .010, 'plank', 5)]; bl('Chochin8', g)
for q in (-1, 1): put('Chochin8', q*2.35, -181.2, 2.0); LIGHT.append((q*2.35, -181.35, 1.95, 15, 1.5))
LIGHT.append((0, -174.6, 2.4, 14, .9)); r = random.Random(12); [put('Zori8', q*(1.9+.34*i), -181.6+r.gauss(0, .04), None, r.gauss(0, 7), 0, 1.25) for q in (-1, 1) for i in range(5)]
def karaki(name, seed, h_):      # 葉の落ちた木
    r = random.Random(seed); o = []
    def eda(p, d, L_, R_, k):
        n = 5; P = [p]; v = Vector(d).normalized()
        for i in range(n): v = (v+Vector((r.gauss(0, .16), r.gauss(0, .16), .07))).normalized(); P.append(tuple(Vector(P[-1])+v*L_/n))
        o.append(tube(P, [R_*(1-.55*i/n) for i in range(n+1)], 'bark', 6 if k < 2 else 4, 1.))
        if k < 3:
            for i in range(4 if k == 0 else 3): j = r.randrange(2, n+1); a = r.uniform(0, 6.28); w = (v*.6+Vector((math.cos(a), math.sin(a), r.uniform(.1, .7)))).normalized(); eda(P[j], w, L_*r.uniform(.5, .72), R_*(.62-.06*j), k+1)
    eda((0, 0, -.3), (r.gauss(0, .1), r.gauss(0, .1), 1), h_, .20, 0); part(name, 'bark', o)
karaki('Karaki8', 5, 3.6); karaki('Karaki8b', 9, 4.4)
g = GG(); cs = []; r = random.Random(20); g['bark'] = [tube([(0, 0, -.4), (0, 0, 6), (0, 0, 11)], (.30, .18, .04), 'bark', 7, 1.)]      # 杉
for i in range(74): u = i/74; a = i*2.4; R_ = 2.5*(1-u)**.8+.25; v = 1.6+u*9.2; d = Vector((math.cos(a), math.sin(a), 0)); cs.append((d*R_*.5+Vector((0, 0, v)), Vector((-d.y, d.x, 0))*1.35, d*R_*.55+Vector((0, 0, -1.15)), i % 4))
o = cards([(c, d, u, q) for c, d, u, q in cs], 'frond'); part('Sugi8', 'bark', g['bark']); part('Sugi8', 'frond', [o]); r = random.Random(33); k = 0
while k < 120:
    x, y = r.uniform(-44, 44), r.uniform(-230, -164)
    if abs(x) < 9.5 and y < -205 and abs(x) < 4.5 or -205.5 < y < -192 or (abs(x) < 15.5 and y > -192) or math.hypot(x, y+207) < 5: continue
    k += 1; put('Sugi8' if k % 5 else r.choice(('Karaki8', 'Karaki8b')), x, y, land(x, min(y, -178.2))-.2, r.uniform(0, 360), 0, r.uniform(.8, 1.7))
for x, y, n_, a in ((-10.5, -188, 'Karaki8b', 20), (13.2, -186.5, 'Karaki8', 100), (-14, -205.6, 'Karaki8', 200), (7.6, -206.6, 'Karaki8b', 60)): put(n_, x, y, None, a)
solid((0, -206, 0, 0), (0, 0, -1), (90, 5.2, 2), 'Floor'); solid((0, -183, 0, 0), (0, 0, -1), (90, 21.4, 2), 'Floor')
for a, b in zip(H[1:4], H[2:4]): solid((0, (a[0]+b[0])/2, 0, 0), (0, 0, (a[1]+b[1])/2-1/math.cos(math.atan2(b[1]-a[1], b[0]-a[0]))), (3.9, math.hypot(b[0]-a[0], b[1]-a[1])+.05, 2), 'Floor', math.degrees(math.atan2(b[1]-a[1], b[0]-a[0])))
for q in (-1, 1): solid((q*5.6, -207, 0, 0), (0, 0, 1.2), (.5, 8, 2.4), 'Block'); solid((q*12.6, -186, 0, 0), (0, 0, 1.2), (.5, 16, 2.4), 'Block')
solid((0, -210.6, 0, 0), (0, 0, 1.2), (12, .5, 2.4), 'Block'); [put('Iwa8'+r.choice('ABC'), q*(5.3+r.gauss(0, .2)), -210+i*1.0, .1, r.uniform(0, 360), 0, r.uniform(1., 1.6)) for q in (-1, 1) for i in range(7)]; [put('Iwa8'+r.choice('ABC'), -5+i*.95, -210.4, .1, r.uniform(0, 360), 0, r.uniform(1., 1.7)) for i in range(12)]; [put('Iwa8'+r.choice('ABC'), q*(12.5+r.gauss(0, .2)), -192.6+i*1.05, .1, r.uniform(0, 360), 0, r.uniform(.8, 1.3)) for q in (-1, 1) for i in range(14)]
# ---------------- 帳場：土間、式台、囲炉裏の間
cx, cy = CB; W, D, HH, F = 12., 14., 3.6, .36; g = GG(); random.seed(82); flat(g, 'doma', -W/2, W/2, -7, -.5, 0, sc=2.6); flat(g, 'yuka', -W/2, W/2, -.5, 7, F, sc=2.2); B(g, (0, -.5, F/2), (W, .10, F), 'plank', 0); B(g, (0, -.72, F/4), (W, .50, F/2), 'plank', 0); B(g, (0, -.46, F-.02), (W, .20, .07), 'plank', 0, b=.01)
for x0, x1, y0, y1 in ((-5.9, -1.95, .9, 5.1), (.95, 4.9, .9, 5.1)): tatami(g, x0, x1, y0, y1, F+.02, m='tata8')
g['iwa'].append(bx((-1.4, -1.35, .09), (2.3, .7, .18), 'iwa', .05)); ceil(g, -W/2, W/2, -7, 7, HH, .9); [B(g, (0, y, HH-.28), (W, .24, .30), al=0, b=.01) for y in (-4.2, -.5, 3.2)]; [B(g, (x, 0, HH-.55), (.20, D, .24), al=1, b=.01) for x in (-2.2, 2.4)]; zk = 2.55
for q in (-1, 1):
    for z in (zk, .05, HH-.06): B(g, (q*W/2, 0, z), (.16, D, .15), al=1)
    wall(g, 'kabe6', (q*W/2, -7), (q*W/2, 7), zk, HH, ((.2*q, .1), (.2*q+5, .5))); [B(g, (q*W/2, y, HH/2), (.22, .22, HH), al=2, b=.01) for y in (-7, -4.2, -.5, 3.2, 7)]
for i in range(6): sho(g, -W/2+.02, -.5+.63+i*1.25, 1.24, zk-F+.36, True, .8, 4, 6)
[sho(g, -W/2+.02, -6.4+i*1.48, 1.46, zk, True, .62, 4, 6) for i in range(4)]; [sho(g, W/2-.02, .82+i*1.24, 1.22, zk, True, .8, 4, 6) for i in range(3)]; wall(g, 'kabe6', (W/2, -.6), (W/2, .22), 0, zk); wall(g, 'kabe6', (W/2, 3.8), (W/2, 7), F, zk)
g['ita'] += boards(-7, -.5, W/2-.02, True, .05, zk, 0, .28, 'plank')
for x0, x1 in ((-6, -2.4), (1.3, 6)):      # 奥の襖と、暗い廊下の口
    n = 2 if x0 < 0 else 3; [fusuma(g, x0+(x1-x0)*(i+.5)/n, 6.98, (x1-x0)/n-.02, zk, s_=(1 if x0 < 0 else -1)) for i in range(n)]
wall(g, 'kabe6', (-W/2, 7), (W/2, 7), zk, HH, ((.4, .1), (5, .5))); [B(g, (0, 7, z), (W, .16, .16), al=0) for z in (zk, HH-.06, F+.02)]; [B(g, (x, 6.95, HH/2), (.2, .2, HH), al=2, b=.01) for x in (-6, -2.4, 1.3, 6)]; g['yami'] += [bx((-.55, 9.6, 1.5), (3.8, .05, 3.), 'yami'), bx((-2.45, 8.3, 1.5), (.05, 2.6, 3.), 'yami'), bx((1.35, 8.3, 1.5), (.05, 2.6, 3.), 'yami'), bx((-.55, 8.3, zk), (3.8, 2.6, .05), 'yami')]; flat(g, 'yuka', -2.4, 1.3, 7, 9.6, F)
for q in (-1, 1): wall(g, 'kabe6', (min(q*1.75, q*6), -6.9), (max(q*1.75, q*6), -6.9), 0, HH); B(g, (q*1.75, -6.92, 1.25), (.18, .2, 2.5), al=2)
wall(g, 'kabe6', (-1.75, -6.9), (1.75, -6.9), 2.5, HH); B(g, (0, -6.9, 2.5), (3.7, .2, .2), al=0)
X, Y = -1.0-.0, 2.9; [B(g, (X+a*.62, Y+b*.0, F+.05), (.16, 1.40, .12), 'plank', 1, b=.01) for a in (-1, 1) for b in (0,)]; [B(g, (X, Y+b*.62, F+.05), (1.08, .16, .12), 'plank', 0, b=.01) for b in (-1, 1)]; flat(g, 'doma', X-.55, X+.55, Y-.55, Y+.55, F+.03)      # 囲炉裏と自在鉤
g['bamboo'].append(tube([(X, Y, HH), (X, Y, F+1.25)], .045, 'bamboo', 8, 1.)); g['iron'] += [tube([(X, Y, F+1.30), (X, Y, F+.62)], .012, 'iron', 5)]; B(g, (X, Y, F+1.12), (.42, .06, .09), 'ita', 0, (0, .2, 0)); z = F+.22; g['iron'] += [lathe([(z, .06), (z+.04, .15), (z+.12, .185), (z+.20, .16), (z+.235, .09), (z+.25, .09), (z+.27, .02), (z+.30, .02), (z+.31, .001)], 16, 'iron', .5, (X, Y)), tube([(X-.16, Y, z+.16), (X-.13, Y, z+.36), (X, Y, z+.43), (X+.13, Y, z+.36), (X+.16, Y, z+.16)], .011, 'iron', 5), tube([(X+.16, Y, z+.10), (X+.24, Y, z+.17), (X+.27, Y, z+.24)], (.03, .022, .017), 'iron', 6)]; r = random.Random(7); g['yami'] += [bx((X+r.gauss(0, .10), Y+r.gauss(0, .10), F+.07), (.05, .19, .05), 'yami', .01, (0, r.gauss(0, .3), r.uniform(0, 3))) for _ in range(9)]
# 帳場格子の台、宿帳、部屋札の棚（三つの鉤だけ空いている）
X, Y0, Y1 = 3.35, -5.0, -1.05; Yc = (Y0+Y1)/2; B(g, (X, Yc, 1.0), (1.05, Y1-Y0+.1, .08), 'plank', 1, b=.01); B(g, (X+.03, Yc, .06), (.86, Y1-Y0-.06, .12), 'plank', 1); B(g, (X-.10, Yc, .52), (.04, Y1-Y0-.16, .86), 'yami', 1); [B(g, (X-.42, y, .54), (.05, .035, .84), 'plank', 2) for y in np.linspace(Y0+.1, Y1-.1, 27)]; [B(g, (X-.43, Yc, z), (.05, Y1-Y0-.06, .045), 'plank', 1) for z in (.14, .40, .66, .92)]; [B(g, (X+.02, y, .5), (.9, .07, .92), 'plank', 2) for y in (Y0+.03, Y1-.03)]
Y = Y0+1.75; g['plaster'] += [bx((X-.06, Y+q*.185, 1.075+.0), (.50, .36, .05), 'plaster', .018, (q*.07, 0, 0), .8) for q in (-1, 1)]; B(g, (X-.06, Y, 1.048), (.54, .78, .014), 'indigo', 1); B(g, (X+.05, Y+.85, 1.075), (.20, .30, .06), 'yami', 1, b=.01); g['stone'].append(lathe([(1.045, .05), (1.075, .07), (1.08, .062), (1.06, .04), (1.06, .001)], 12, 'stone', .3, (X-.1, Y-.62))); g['plank'].append(tube([(X-.25, Y-.50, 1.055), (X+.02, Y-.78, 1.06)], .010, 'plank', 5))
Xb = W/2-.14; r = random.Random(14); B(g, (Xb+.05, -3.2, 1.72), (.04, 2.9, 1.5), 'plank', 1)
for j in range(5): B(g, (Xb-.02, -3.2, 1.0+j*.36), (.12, 2.96, .045), 'plank', 1)
for q in (-1, 1): B(g, (Xb-.02, -3.2+q*1.47, 1.72), (.12, .05, 1.5), 'plank', 2)
for j in range(4):
    for i in range(9):
        y = -4.45+i*.312; g['iron'].append(bx((Xb-.03, y, 1.31+j*.36), (.05, .012, .012), 'iron', 0))
        if (j, i) not in ((2, 3), (2, 4), (2, 5)): B(g, (Xb-.05, y, 1.19+j*.36), (.022, .11, .20), 'ita', 2, (r.gauss(0, .05), 0, 0)); g['straw'].append(tube([(Xb-.055, y, 1.28+j*.36), (Xb-.05, y, 1.31+j*.36)], .006, 'straw', 4, .2))
bl('Choba8', g); put('Choba8', cx, cy, 0); r = random.Random(15)
for i in range(7): put('Zori8', cx-5.0+i*.58+(.35 if i > 3 else 0), cy-1.55-(.0 if i > 1 else .15)-r.random()*.1+(-.55 if i in (0, 3, 5) else 0), 0, r.gauss(0, 6), 0, 1.25)
for i in range(6): put('Zori8', cx+.9+.22*i, cy-1.5-.62*i, 0, 20+r.gauss(0, 7), 0, 1.25)
lamp(-3.6, cy+6.2, F, 13, 1.2, s=1.5); lamp(2.3, cy+6.2, F, 13, 1.2, s=1.5); LIGHT += [(-1.0, cy+2.9, .8, 8, .9), (3.0, cy-4.2, 2.3, 9, .5)]
solid((cx, cy, 0, 0), (0, -3.75, -1), (W+3, 6.6, 2), 'Floor'); solid((cx, cy, 0, 0), (0, 4.55, F-1), (W+3, 10.1, 2), 'Floor'); solid((cx, cy, 0, 0), (0, -.72, F/2-1), (W, .5, 2), 'Floor')
for q in (-1, 1): solid((cx, cy, 0, 0), (q*(W/2+.25), 0, HH/2), (.5, D+1, HH), 'House')
solid((cx, cy, 0, 0), (0, 7.3, HH/2), (W+1, .5, HH), 'House'); solid((cx, cy, 0, 0), (0, 0, HH+.25), (W, D, .5), 'House'); solid((cx, cy, 0, 0), (X, Yc, .55), (1.05, Y1-Y0+.1, 1.1), 'Block'); solid((cx, cy, 0, 0), (-1., 2.9, F+.35), (1.3, 1.3, .7), 'Block')
# ---------------- 同じ廊下：四つ角と、同じ腕が四本
R, L_, HH, zk = 1.7, 12., 2.9, 2.35
def ude(lit=0):
    g = GG(); n = 5; d = (L_-R)/n
    for q in (-1, 1):
        x = q*R
        for i in range(n):
            y = R+(i+.5)*d
            if i == 0: wall(g, 'kabe6', (x, y-d/2), (x, y+d/2), .05, zk, ((.3, .1), (1.1, .95)))
            else: [sho(g, x, y+s_*d/4, d/2-.05, zk, True, .75, 4, 7) for s_ in (-1, 1)]
            B(g, (x, y+d/2, HH/2), (.18, .18, HH), al=2, b=.01); B(g, (x-q*.0, y, zk+.03), (.16, d, .15), al=1); B(g, (x, y, .05), (.14, d, .10), al=1); wall(g, 'kabe6', (x, y-d/2), (x, y+d/2), zk+.1, HH, ((i*.9, .1), (i*.9+.8, .35)))
            if q > 0: B(g, (0, y+d/2, HH-.10), (2*R, .20, .22), al=0, b=.01); [B(g, (0, y+d/2-.35-k*.42, HH-.03), (2*R, .06, .07), al=0) for k in range(4)]
    flat(g, 'yuka', -R, R, R, L_, 0, sc=2.0); flat(g, 'ita6', -R, R, R, L_, HH, False, 2.0); g['yami'].append(bx((0, L_, HH/2), (2*R, .05, HH), 'yami')); return g
bl('Ude8', ude()); [put('Ude8', *TS, 0, a) for a in (0, 90, 180, 270)]
g = GG(); flat(g, 'yuka', -R, R, -R, R, 0, sc=2.0); flat(g, 'ita6', -R, R, -R, R, HH, False, 2.0)
for a in (-1, 1):
    B(g, (0, a*R, HH-.16), (2*R+.3, .26, .30), al=0, b=.01); B(g, (a*R, 0, HH-.16), (.26, 2*R+.3, .30), al=1, b=.01); [B(g, (a*R, b*R, HH/2), (.26, .26, HH), al=2, b=.015) for b in (-1, 1)]
    for b in (-1, 1): B(g, (a*(R-.42), b*R, HH-.52), (.95, .12, .14), al=0, rot=(0, a*.75, 0)); B(g, (a*R, b*(R-.42), HH-.52), (.12, .95, .14), al=1, rot=(-b*.75, 0, 0))
bl('Tsuji8', g); put('Tsuji8', *TS, 0); lamp(TS[0], TS[1], 0, 13, 1.7, True, 0, 'Tomo8'); solid((*TS, 0, 0), (0, 0, .35), (.4, .4, .7), 'Block')
for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)): solid((*TS, 0, 0), (a*(R+5.4), b*(R+5.4), HH/2), (10.7, 10.7, HH), 'House')
for dx, dy, w, d in ((0, 12.2, 5, .5), (0, -12.2, 5, .5), (12.2, 0, .5, 5), (-12.2, 0, .5, 5)): solid((*TS, 0, 0), (dx, dy, HH/2), (w, d, HH), 'House')
solid((*TS, 0, 0), (0, 0, -1), (26, 26, 2), 'Floor'); solid((*TS, 0, 0), (0, 0, HH+.25), (26, 26, .5), 'House'); put('Oke8', 1.35, TS[1]-2.1, 0, 20, 0, 1.4); put('Oke8', -1.35, TS[1]-4.6, 0, 70, 0, 1.4)
# ---------------- 大浴場
cx, cy = YU; W, D, HH, zk = 15., 22., 4.6, 3.2; g = GG(); gb = GG(); random.seed(84); flat(g, 'ishi8', -W/2, W/2, -D/2, D/2, 0, sc=4.2)
for q in (-1, 1):
    x = q*W/2; wall(g, 'kabe6', (x, -D/2), (x, D/2), 1.15, HH, ((.1+.3*q, .1), (.1+.3*q+D/3.2, .1+3.4/3.2))); g['ita'] += boards(-D/2, D/2, x-q*.03, True, .05, 1.15, 0, .26, 'plank')
    for z, w in ((.08, .2), (1.18, .13), (zk, .24), (HH, .28)): B(g, (x-q*.02, 0, z), (.18, D, w), al=1)
    for i in range(8): y = -D/2+D*i/7; B(g, (x-q*.02, y, HH/2), (.26, .26, HH), al=2, b=.012)
    y = q*D/2; wall(g, 'kabe6', (-W/2, y), (W/2, y), 1.15, HH, ((.2, .1), (.2+W/3.2, 1.2))); g['ita'] += boards(-W/2, W/2, y-q*.03, False, .05, 1.15, 0, .26, 'plank'); [B(g, (0, y-q*.02, z), (W, .18, .16), al=0) for z in (.08, 1.18, zk, HH)]; [B(g, (-W/2+W*i/5, y-q*.02, HH/2), (.24, .24, HH), al=2, b=.012) for i in range(6)]
[g['kabe6'].append(quad([(-W/2, q*D/2, HH+.0), (W/2, q*D/2, HH+.0), (.02, q*D/2, HH+3.4), (-.02, q*D/2, HH+3.4)], [(0, 0), (5, 0), (2.5, 1.1), (2.5, 1.1)], 'kabe6', True)) for q in (-1, 1)]
rz = lambda x: HH+3.3*(1-abs(x)/(W/2))      # 小屋組。棟は暗く、天窓から薄い光
for q in (-1, 1): P = [(q*W/2, -D/2, HH), (q*W/2, D/2, HH), (0, D/2, HH+3.3), (0, -D/2, HH+3.3)]; g['ita6'].append(quad(P if q < 0 else P[::-1], [(0, 0), (D/2, 0), (D/2, 4.5), (0, 4.5)] if q < 0 else [(0, 4.5), (D/2, 4.5), (D/2, 0), (0, 0)], 'ita6', True))
for i in range(1, 7):
    y = -D/2+D*i/7; B(gb, (0, y, HH-.02), (W, .34, .38), al=0, b=.02); B(gb, (0, y, HH+1.5), (.24, .24, 2.9), al=2, b=.01); [B(gb, (q*W/4, y, HH+.75), (.2, .2, 1.4), al=2) for q in (-1, 1)]; [B(gb, (q*(W/2-1.0), y, HH-1.0), (2.3, .20, .22), al=0, rot=(0, q*.78, 0)) for q in (-1, 1)]; a = math.atan2(3.3, W/2); [B(gb, (q*W/4, y, HH+1.52), (math.hypot(W/2, 3.3), .20, .24), al=0, rot=(0, q*a, 0)) for q in (-1, 1)]
[B(gb, (x, 0, rz(x)-.12), (.22, D, .22), al=1) for x in (-W/4, 0, W/4)]
for i in range(23): y = -D/2+.5+i*.95; a = math.atan2(3.3, W/2); [B(gb, (q*W/4, y, HH+1.60), (math.hypot(W/2, 3.3), .07, .09), al=0, rot=(0, q*a, 0)) for q in (-1, 1)]
TW, T0, T1, TH = 10.6, 5.2, 10.6, .50; T = (T0+T1)/2      # 湯船
for y in (T0, T1): B(g, (0, y, TH/2), (TW, .14, TH), 'plank', 0); B(g, (0, y, TH), (TW+.5, .42, .10), 'plank', 0, b=.015)
for q in (-1, 1): B(g, (q*TW/2, T, TH/2), (.14, T1-T0, TH), 'plank', 1); B(g, (q*TW/2, T, TH), (.42, T1-T0+.4, .10), 'plank', 1, b=.015)
[B(g, (x, T0-.09, TH/2), (.16, .10, TH), 'plank', 2) for x in np.linspace(-TW/2, TW/2, 7)]; B(g, (0, T0-.55, .13), (4.2, .75, .26), 'iwa', 0, b=.04); flat(g, 'ishi8', -TW/2, TW/2, T0, T1, .06, sc=4.2)
B(g, (-3.9, T1-.2, .95), (.55, .4, .6), 'plank', 2, b=.01); B(g, (-3.9, T1-.62, .95), (.24, .7, .08), 'plank', 1, (.15, 0, 0))
for i in range(3):      # 縦長の鏡三枚（左の壁）。硝子は別の部品＝曇りと文字は画面が描く
    y = -6.8+i*2.7; x = -W/2+.22; [B(g, (x, y+q*.72, 1.72), (.12, .13, 2.7), al=2, b=.01) for q in (-1, 1)]; [B(g, (x, y, z), (.12, 1.56, .13), al=1, b=.01) for z in (.42, 3.02)]; B(g, (x-.05, y, 1.72), (.03, 1.4, 2.6), 'yami', 2)
gk = GG()
for i in range(3): y = -6.8+i*2.7; x = -W/2+.20; gk['mizu'].append(quad([(x, y-.66, .48), (x, y+.66, .48), (x, y+.66, 2.96), (x, y-.66, 2.96)], [(0, 0), (.6, 0), (.6, 1), (0, 1)], 'mizu'))
bl('Kagami8', gk); put('Kagami8', cx, cy, 0)
for i in range(2):      # 水門の栓二つ（右の壁）
    y = -3.6+i*3.9; x = W/2-.30; [B(g, (x, y+q*.62, 1.35), (.22, .22, 2.7), al=2, b=.015) for q in (-1, 1)]; B(g, (x, y, 2.62), (.26, 1.75, .26), al=1, b=.02); B(g, (x, y, 1.25), (.10, 1.06, 1.3), 'plank', 2); [B(g, (x-.06, y, z), (.06, 1.1, .10), 'plank', 1) for z in (.72, 1.25, 1.78)]; g['iron'].append(tube([(x-.02, y, 1.9), (x-.02, y, 3.12)], .032, 'iron', 7))
    B(g, (x-.85, y, .32), (1.25, 1.25, .06), 'plank', 0); [B(g, (x-.85+q*.62, y, .36), (.07, 1.3, .72), 'plank', 1) for q in (-1, 1)]; [B(g, (x-.85, y+q*.62, .36), (1.3, .07, .72), 'plank', 0) for q in (-1, 1)]; g['bamboo'].append(tube([(x-.02, y, 1.02), (x-.62, y, .95)], .075, 'bamboo', 10, .8)); flat(g, 'ishi8', x-1.4, x-.3, y-.55, y+.55, .40, sc=3)
    h = GG(); h['iron'] += [tube([(.0, .36*math.cos(t), .36*math.sin(t)) for t in np.linspace(0, 6.283, 17)], .022, 'iron', 6, .5, False)]+[tube([(0, -.36*math.cos(t), -.36*math.sin(t)), (0, .36*math.cos(t), .36*math.sin(t))], .016, 'iron', 5) for t in (.3, 1.87)]+[tube([(0, 0, .30*0), (-.1, 0, 0)], .05, 'iron', 7)]; n_ = f'Sen8{"AB"[i]}'; bl(n_, h); put(n_, x-.28, cy+y, 2.02); solid((cx, cy, 0, 0), (x-.75, y, .5), (1.7, 1.7, 1.), 'Block')
bl('Yudono8', g); bl('Koya8', gb); put('Yudono8', cx, cy, 0); put('Koya8', cx, cy, 0); shell(cx, cy, W, D, HH+3.4); solid((cx, cy, 0, 0), (0, T, .4), (TW+.5, T1-T0+.4, .8), 'Block')
g = GG(); flat(g, 'mizu', -TW/2, TW/2, T0, T1, .46); bl('Yu8', g); put('Yu8', cx, cy, 0)
g = GG(); z = -.16; g['glow'].append(lathe([(z+.02, .075), (z+.14, .10), (z+.26, .075)], 12, 'glow', .4)); g['iron'] += [lathe([(z-.05, .11), (z, .12), (z+.03, .07)], 10, 'iron', .4), lathe([(z+.25, .07), (z+.27, .12), (z+.34, .07), (z+.38, .03), (z+.39, .001)], 10, 'iron', .4)]+[tube([(.105*math.cos(a), .105*math.sin(a), z), (.105*math.cos(a), .105*math.sin(a), z+.28)], .007, 'iron', 4) for a in np.arange(0, 6.28, 1.57)]+[tube([(0, 0, z+.36), (0, 0, 1.5)], .009, 'iron', 4)]; bl('Tsuri8', g)
for x, y in ((-2.9, -4.4), (2.9, -4.4), (-2.9, 4.4), (2.9, 4.4)): put('Tsuri8', cx+x, cy+y, 3.05); LIGHT.append((cx+x, cy+y, 2.9, 17, 1.5))
for n_, x, y, a, s_ in (('Isu8', -6.0, -4.8, 80, 1.2), ('Isu8', 5.2, -1.6, 100, 1.2), ('Oke8', 6.7, -6.0, 0, 1.9), ('Oke8', 6.0, -6.6, 40, 1.9), ('Oke8', 6.8, -7.2, 10, 1.7), ('Isu8', -5.9, 1.2, 20, 1.2), ('Oke8', -6.2, 4.6, 0, 1.4), ('Oke8', 5.9, 4.7, 0, 1.7)): put(n_, cx+x, cy+y, 0, a, 0, s_)
put('Oke8', cx+6.5, cy-6.6, .43, 25, 0, 1.8)
# ---------------- 三つの客間と、前の縁
cx, cy = KY; W, HH, zk = 13.8, 2.75, 2.15; g = GG(); random.seed(85); y0, y1, y2 = -5.0, -1.9, 3.2; flat(g, 'yuka', -W/2, W/2, y0, y1, 0, sc=2.0, turn=True); flat(g, 'ita6', -W/2, W/2, y0, y1, HH, False, 2.0); w = W/3
for i in range(6): sho(g, -W/2+W*(i+.5)/6, y0+.02, W/6-.03, zk+.1, False, .75, 5, 7)
wall(g, 'kabe6', (-W/2, y0), (W/2, y0), zk+.1, HH); [B(g, (0, y0+.02, z), (W, .14, .13), al=0) for z in (.05, zk+.13, HH-.05)]; [B(g, (x, y0+.02, HH/2), (.18, .18, HH), al=2, b=.01) for x in np.linspace(-W/2, W/2, 4)]
for q in (-1, 1): g['ita'] += boards(y0, y1, q*W/2, True, .0, HH, 0, .26, 'plank'); B(g, (q*W/2, y1, HH/2), (.2, .2, HH), al=2)
for k in range(3):
    X = (k-1)*w; a, b = X-w/2, X+w/2; tatami(g, a, b, y1, y2, .02, m='tata8'); ceil(g, a, b, y1, y2, HH, .55); B(g, (X, y1, .04), (w, .16, .10), al=0); B(g, (X, y1, HH-.10), (w, .16, .22), al=0)
    [e8(g, X+(h_-.5)*w/2*.98, y2-.02, w/2*.985, zk, k, h_, s_=(-1 if h_ == 0 else 1)) for h_ in (0, 1)]; [B(g, (X, y2-.02, z), (w, .14, .13), al=0) for z in (.05, zk+.05, HH-.05)]; B(g, (a+.08, (y1+y2)/2, .05), (.13, y2-y1, .11), al=1); wall(g, 'kabe6', (a, y2), (b, y2), zk+.1, HH, ((k*.37, .2), (k*.37+1.6, .42)))
    for i in range(2): sho(g, a+.07, y1+.55+(i+.5)*1.75, 1.72, zk, True, .72, 4, 7)      # 左は障子、右は板壁か土壁
    wall(g, 'kabe6', (a+.07, y1), (a+.07, y2), zk+.1, HH); wall(g, 'kabe6', (a+.07, y2-1.05), (a+.07, y2), .05, zk); wall(g, 'kabe6', (a+.07, y1), (a+.07, y1+.55), .05, zk); B(g, (a+.08, (y1+y2)/2, zk+.05), (.12, y2-y1, .13), al=1)
    (wall(g, 'kabe6', (b-.07, y1), (b-.07, y2), .05, HH, ((k*.2, .1), (k*.2+1.9, 1.1))) if k == 0 else g['ita'].extend(boards(y1, y2, b-.07, True, .05, zk, 0, .26, 'plank')+[])); k and wall(g, 'kabe6', (b-.07, y1), (b-.07, y2), zk, HH); B(g, (b-.08, (y1+y2)/2, zk+.05), (.12, y2-y1, .13), al=1); [B(g, (x_, y_, HH/2), (.17, .17, HH), al=2, b=.01) for x_ in (a+.02, b-.02) for y_ in (y1, y2-.02)]
    futon(g, a+.85, y2-.55); tsukue(g, b-1.05, y1+2.35); Xt, Yt = b-1.05, y1+2.35
    if k == 0:      # 松：櫛と鋏、鏡台
        B(g, (Xt-.32, Yt+.02, .395), (.17, .05, .014), 'ita', 0, (0, 0, .4)); g['iron'] += [tube([(Xt+.02+q*.035, Yt-.12, .395), (Xt+.02-q*.012, Yt+.02, .395), (Xt+.02-q*.03, Yt+.14, .395)], .008, 'iron', 5) for q in (-1, 1)]; Xm, Ym = b-.75, y1+1.35; B(g, (Xm, Ym, .13), (.62, .34, .26), 'taku6', 0, b=.01); [B(g, (Xm+q*.25, Ym+.06, .60), (.035, .04, .72), 'taku6', 2, (.12, 0, 0)) for q in (-1, 1)]; B(g, (Xm, Ym+.02, .66), (.46, .03, .62), 'taku6', 2, (.16, 0, 0)); g['mizu'].append(bx((Xm, Ym, .66), (.38, .012, .53), 'mizu', 0, (.16, 0, 0)))
    if k == 1:      # 竹：大工箱、木のお守り
        Xm, Ym = b-1.0, y1+1.25; B(g, (Xm, Ym, .03), (.72, .42, .03), 'ita', 0); [B(g, (Xm, Ym+q*.20, .14), (.74, .03, .24), 'ita', 0) for q in (-1, 1)]; [B(g, (Xm+q*.36, Ym, .14), (.03, .42, .24), 'ita', 1) for q in (-1, 1)]; B(g, (Xm-.18, Ym+.05, .27), (.10, .30, .08), 'taku6', 1, (.5, 0, .2)); g['iron'].append(bx((Xm+.12, Ym+.02, .34), (.012, .13, .42), 'iron', 0, (.3, .5, .2))); g['plank'] += [tube([(Xm-.02, Ym, .16), (Xm+.02, Ym-.08, .42)], .018, 'plank', 6), tube([(Xm+.2, Ym-.05, .16), (Xm+.30, Ym-.02, .40)], .016, 'plank', 6)]; B(g, (Xt-.30, Yt-.02, .395), (.09, .16, .02), 'ita', 1, (0, 0, .3)); g['straw'].append(tube([(Xt-.27, Yt+.06, .40), (Xt-.18, Yt+.14, .395), (Xt-.12, Yt+.05, .395), (Xt-.24, Yt+.05, .395)], .006, 'straw', 4, .2)); B(g, (Xt+.25, Yt+.02, .40), (.34, .05, .03), 'ita', 0, (0, 0, -.2))
    if k == 2:      # 梅：高い棚の飴の壺、小さな下駄
        B(g, (b-.26, y2-1.5, 1.72), (.30, 1.0, .035), 'ita', 1); [B(g, (b-.24, y2-1.5+q*.38, 1.62), (.24, .035, .16), 'ita', 0) for q in (-1, 1)]; z = 1.74; g['stone'].append(lathe([(z, .06), (z+.10, .075), (z+.14, .05), (z+.16, .055)], 12, 'stone', .3, (b-.27, y2-1.18))); r = random.Random(3); g['shoji'].append(lathe([(z, .085), (z+.02, .095), (z+.20, .095), (z+.24, .065), (z+.26, .068)], 14, 'shoji', .3, (b-.27, y2-1.62))); g['taku6'].append(lathe([(z+.26, .075), (z+.29, .075), (z+.29, .001)], 12, 'taku6', .3, (b-.27, y2-1.62)))
        for q in (-1, 1): Xg, Yg = b-1.0+q*.10, y1+1.05; B(g, (Xg, Yg, .062), (.085, .17, .022), 'ita', 1, (0, 0, .5)); [B(g, (Xg-math.sin(.5)*t, Yg+math.cos(.5)*t, .036), (.085, .02, .05), 'ita', 0, (0, 0, .5)) for t in (-.045, .045)]; g['zabu'] += [tube([(Xg+s_*.035+.02, Yg-.03, .075), (Xg+s_*.02, Yg+.02, .10), (Xg-.025, Yg+.055, .075)], .006, 'zabu', 4, .3) for s_ in (-1, 1)]
    lamp(cx+b-.75, cy+y2-.55, .02, 9, 1.0, True, 6*k)
bl('Kyaku8', g); put('Kyaku8', cx, cy, 0); solid((cx, cy, 0, 0), (0, -.9, -1), (W+3, y2-y0+3, 2), 'Floor'); [solid((cx, cy, 0, 0), (q*(W/2+.2), -.9, HH/2), (.5, y2-y0+1, HH), 'House') for q in (-1, 1)]; [solid((cx, cy, 0, 0), (x_, (y1+y2)/2, HH/2), (.22, y2-y1, HH), 'House') for x_ in (-w/2, w/2)]; [solid((cx, cy, 0, 0), (0, y_, HH/2), (W+1, .5, HH), 'House') for y_ in (y0-.2, y2+.25)]; solid((cx, cy, 0, 0), (0, -.9, HH+.25), (W, y2-y0, .5), 'House'); [solid((cx, cy, 0, 0), ((k+.5)*w-1.05, y1+2.35, .25), (1.3, .7, .5), 'Block') for k in (-1, 0, 1)]; LIGHT += [(cx-4.6, cy-3.6, 2.2, 9, .5), (cx+4.6, cy-3.6, 2.2, 9, .5)]
# ---------------- 綴の部屋：十畳余り。奥に、布を掛けた大きな鏡
cx, cy = FU; W, D, HH, zk = 13., 13., 3.4, 2.3; g = GG(); random.seed(86); tatami(g, -W/2, W/2, -D/2, D/2, 0., m='tata8'); ceil(g, -W/2, W/2, -D/2, D/2, HH, .8); frame(g, 0, 0, W, D, HH, zk)
for q in (-1, 1):
    for i in range(6): (sho(g, q*W/2, -D/2+D*(i+.5)/6, D/6-.03, zk-.06, True, .72, 4, 6) if q < 0 else fusuma(g, q*W/2, -D/2+D*(i+.5)/6, D/6-.03, zk-.06, True, s_=1 if i % 2 else -1))
    for i in range(6): x = -W/2+W*(i+.5)/6; e8(g, x, q*D/2, W/6-.02, zk-.06, (0, 1, 2)[i//2], i % 2, s_=1 if i % 2 else -1) if q > 0 else fusuma(g, x, q*D/2, W/6-.02, zk-.06, s_=1 if i % 2 else -1)
bl('Futari8', g); put('Futari8', cx, cy, 0); shell(cx, cy, W, D, HH); [lamp(x, cy+y, 0, 15, 1.3, True, 15) for x, y in ((-5.7, 5.7), (5.7, 5.7), (-5.7, -5.7), (5.7, -5.7))]
# ---------------- 名札の無い部屋
cx, cy = YO; W, D, HH, zk = 5.6, 6.2, 2.75, 2.2; g = GG(); random.seed(87); tatami(g, -W/2, W/2, -D/2, D/2, 0., m='tata8'); ceil(g, -W/2, W/2, -D/2, D/2, HH, .55); frame(g, 0, 0, W, D, HH, zk)
for i in range(3): sho(g, -W/2+.02, -D/2+D*(i+.5)/3, D/3-.03, zk-.06, True, .72, 5, 7); fusuma(g, W/2-.02, -D/2+D*(i+.5)/3, D/3-.03, zk-.06, True); fusuma(g, -W/2+W*(i+.5)/3, D/2-.02, W/3-.02, zk-.06, s_=1 if i % 2 else -1); fusuma(g, -W/2+W*(i+.5)/3, -D/2+.02, W/3-.02, zk-.06, s_=1 if i % 2 else -1)
futon(g, -1.9, 2.3); tsukue(g, 1.6, 1.9); bl('Nashi8', g); put('Nashi8', cx, cy, 0); shell(cx, cy, W, D, HH); lamp(2.2, cy+2.6, 0, 10, 1.3, True, 10); solid((cx, cy, 0, 0), (1.6, 1.9, .25), (1.3, .7, .5), 'Block')
# ---------------- 奥座敷：柱の並ぶ大広間。畳が抜け、湯が満ちている。奥は崩れて空が見える
cx, cy = OK; W, D, HH, zk = 23., 36., 6.4, 2.75; g = GG(); g2 = GG(); random.seed(88); flat(g, 'doma', -W/2, W/2, -D/2, D/2, 0, sc=3.); CX_ = 7.0; n = 7
for q in (-1, 1):
    x = q*W/2
    for i in range(14):
        y = -D/2+D*(i+.5)/14
        if i > 11 and q > 0: continue
        e8(g, x, y, D/14-.02, zk, 3 if (i//2) % 3 else 3, (i % 2) if q > 0 else 1-(i % 2), True, 1 if i % 2 else -1)
        for z in np.arange(3.0, 3.75, .10): B(g2, (x-q*.02, y, z), (.03, D/14, .03), al=1)      # 欄間の格子
        [B(g2, (x-q*.02, y+u, 3.36), (.03, .03, .8), al=2) for u in (-.9, -.3, .3, .9)]
    wall(g, 'kabe6', (x+q*.06, -D/2), (x+q*.06, D/2), 2.9, HH, ((0, 0), (D/3.2, 1.1)))
    for z, h_ in ((zk+.08, .20), (3.84, .20), (5.1, .14), (HH, .3)): B(g2, (x, 0, z), (.24, D, h_), al=1)
    [B(g2, (x, -D/2+D*i/7, HH/2), (.30, .30, HH), al=2, b=.015) for i in range(8)]
    for i in range(n): B(g2, (q*CX_, -D/2+1.6+i*5.3, HH/2-.1), (.46, .46, HH), al=2, b=.03); solid((cx, cy, 0, 0), (q*CX_, -D/2+1.6+i*5.3, 1.6), (.5, .5, 3.2), 'Block')
    B(g2, (q*CX_, 0, HH-.55), (.34, D, .40), al=1, b=.02); B(g2, (q*(CX_+.0), 0, .13), (.24, D, .26), al=1, b=.02)
    ceil(g2, min(q*CX_, q*W/2), max(q*CX_, q*W/2), -D/2, D/2, HH-.1, 1.2)
nt = 10      # 折り上げの格天井
for j in range(nt):
    a0, a1 = [(u/nt*2-1) for u in (j, j+1)]; f = lambda u: (u*CX_, HH-.4+1.7*(1-abs(u)**3.2)); (xa, za), (xb, zb) = f(a0), f(a1); g['ita6'].append(quad([(xa, -D/2, za), (xa, D/2, za), (xb, D/2, zb), (xb, -D/2, zb)], [(0, j*.7), (D/2, j*.7), (D/2, j*.7+.7), (0, j*.7+.7)], 'ita6', True)); B(g2, (xa, 0, za-.05), (.09, D, .12), al=1)
for i in range(18): y = -D/2+1+i*2.05; P = [(u*CX_, y, HH-.46+1.7*(1-abs(u)**3.2)) for u in np.linspace(-1, 1, 13)]; g2['plank'].append(tube(P, .06, 'plank', 4, 1.))
for i in range(n): B(g2, (0, -D/2+1.6+i*5.3, HH-.50), (2*CX_, .40, .44), al=0, b=.03)
for i in range(6): x = -W/2+W*(i+.5)/6; fusuma(g, x, -D/2+.02, W/6-.02, zk, s_=1 if i % 2 else -1)
wall(g, 'kabe6', (-W/2, -D/2), (W/2, -D/2), zk, HH+1.4); [B(g2, (0, -D/2+.03, z), (W, .2, .2), al=0) for z in (zk+.08, HH)]
SHIMA = [(0, -15.6, W-.3, 4.6), (-9.2, 0, 4.0, D-10), (9.2, -1, 4.0, D-12), (-3.4, -10.3, 3.64, 1.82), (3.2, -8.0, 3.64, 2.73), (-1.2, -4.4, 2.73, 1.82), (-4.6, -1.4, 1.82, 3.64), (3.9, -.6, 3.64, 1.82), (.4, 3.4, 3.64, 2.73), (-4.2, 6.4, 3.64, 1.82), (4.6, 7.4, 1.82, 3.64), (.6, 10.6, 2.73, 1.82)]; r = random.Random(41)
for k, (x, y, w, d) in enumerate(SHIMA):
    tatami(g, x-w/2, x+w/2, y-d/2, y+d/2, .22, m='tata8'); [B(g, (x, y+q*d/2, .10), (w, .05, .235), 'taku6', 0) for q in (-1, 1)]; [B(g, (x+q*w/2, y, .10), (.05, d, .235), 'taku6', 1) for q in (-1, 1)]; solid((cx, cy, 0, 0), (x, y, -.89), (w, d, 2.22), 'Floor')
for i in range(34): x, y = r.uniform(-6.4, 6.4), r.uniform(-12, 17); B(g2, (x, y, .17), (r.uniform(.9, 2.4), .12, .04), 'ita', 0, (r.gauss(0, .05), r.gauss(0, .06), r.uniform(0, 3)))
for i in range(66): x, y = r.uniform(-11, 11), D/2+r.uniform(-1.4, 3.2); B(g2, (x, y, r.uniform(.1, 1.0)), (r.uniform(1.2, 4.2), .16, .13), 'plank' if i % 3 else 'ita', 0, (r.gauss(0, .3), r.gauss(0, .45), r.uniform(0, 3)))
for i in range(26): x = r.uniform(-10.5, 10.5); B(g2, (x, D/2+r.uniform(-.6, .8), HH-.3+r.uniform(-1.4, 1.2)), (.13, r.uniform(1, 2.8), .11), 'plank', 1, (r.gauss(-.5, .3), 0, r.gauss(0, .5)))
bl('Oku8', g); bl('OkuK8', g2); put('Oku8', cx, cy, 0); put('OkuK8', cx, cy, 0); solid((cx, cy, 0, 0), (0, 0, -1), (W+3, D+3, 2), 'Floor'); [solid((cx, cy, 0, 0), (q*(W/2+.25), 0, HH/2), (.5, D+1, HH), 'House') for q in (-1, 1)]; solid((cx, cy, 0, 0), (0, -D/2-.25, HH/2), (W+1, .5, HH), 'House'); solid((cx, cy, 0, 0), (0, D/2-.6, 1.6), (W, .5, 3.2), 'Block')
g = GG(); flat(g, 'mizu', -W/2, W/2, -D/2, D/2+4, .14); bl('YuOku8', g); put('YuOku8', cx, cy, 0)
for x, y in ((-6.1, -13.6), (6.1, -13.6), (-8.0, -3.0), (8.0, -5.0), (-8.0, 8.4), (8.0, 7.6)): put('Andon6', cx+x, cy+y, .22, 10*x, 0, 1.5); LIGHT.append((cx+x*.94, cy+y, 1.0, 20, 1.6))
EXTRA = ['shima = { '+', '.join(f'{{ {round(cx+x, 2)}, {round(cy+y, 2)}, {w}, {d} }}' for x, y, w, d in SHIMA)+' },']
Yb = CB[1]-3.25; PT.update(start=(0, -206.6), choba=(0, -174), okami=(3.9, -174.9), yado=(3.3, Yb), tsuji=TS, oke1=(1.35, TS[1]-2.1), oke2=(-1.35, TS[1]-4.6), yudono0=(0, YU[1]-9.4), yudono=(0, YU[1]-2.4), tekagami=(-5.6, YU[1]-6.4), sen1=(5.2, YU[1]-3.6), sen2=(5.2, YU[1]+.3), kagami=(-7.2, YU[1]-4.1), kyaku0=(0, KY[1]-3.6), fuda=(0, KY[1]-3.4), futari0=(0, FU[1]-5.0), futari=(0, FU[1]+2.2), you0=(0, YO[1]-2.2), you=(-.6, YO[1]+1.2), oku0=(0, OK[1]-16.2), oku=(0, OK[1]+1.0), kutsu=(0, -180.6), guchi=(-.55, CB[1]+5.0))
VIEWS = dict(soto=((-1.6, -205.6, 2.7), (1.6, -178, 4.6), 21, (0, -198.6, .62)), choba=((-1.6, -177.6, 1.9), (1.2, -170, .95), 20, (0, 0, -300)), tsuji=((0, -146.4, 1.6), (0, -138, 1.15), 23, (0, 0, -300)), yu=((0, -108.2, 2.5), (0, -96, 1.3), 19, (-2.6, -100, 0)), kyaku=((0, -74.6, 1.5), (0, -68, 1.05), 15, (0, 0, -300)), matsu=((-4.6, -72.6, 1.45), (-4.6, -67, 1.0), 17, (0, 0, -300)), futari=((0, -44, 1.8), (0, -34, 1.2), 18, (0, -41, 0)), you=((0, -17.8, 1.6), (0, -13, .9), 18, (0, 0, -300)), oku=((0, 26.0, 1.9), (0, 44, 1.9), 19, (0, 31, .22)))
