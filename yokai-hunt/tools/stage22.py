# 陽子編のホーム　霧の校舎の宿直室。昇降口 → 廊下（右に 宿直室・工作室・図書室）→ 裏口 → 祠。暗転なしで、歩いてつながる
# 見本は art/raw の key_y1_shukuchoku・key_y1_kosaku_tosho・key_y1_soto・y1_home_kodougu。里と同じサーバーの、遠い所（奥 400 m）に置く
import re as re6; _s = open(f'{ROOT}/tools/stage21.py').read(); _i = _s.index      # 部屋と道具の作り方は、21番をそのまま使う（使わない部屋は読まない）
_l = lambda *q: '\n'.join(b for b in re6.split(r'\n(?=\S)', _s) if b.startswith(q))
exec(_s[:_i('# ---------------- 教室「')]); exec(_l('def dai(', 'def mawari(', "gs = GG(); gs['akab21']")); exec(_s[_i('# ---------------- 外：家'):_i('# 家。正面')]); exec(_l('def oku(')); exec(_s[_i('# 祠。正面'):_i('# 道・草・木・石垣')])
L.clear(); SOLID.clear(); LIGHT.clear(); K_OLD = set(K)
OY = 400; H = [(-260, 0), (800, 0)]; CLEAR = [(0, OY+36, 4)]; CORR = [(0, OY-8, 0, OY+24, 2.6)]
def land(x, y): d = max(0, math.hypot(x*.9, y-OY-33)-7.5); return .02*wob(x*2, y*2)-.02+(.10*d**1.15 if y > OY+27 else 0)
KEYS6 = (*KEYS6, 'yoru21', 'renga21', 'tatami21', 'hi21', 'hon21')
if need('yoru21'): a = cv2.imread(f'{OUT}/mado21_color.jpg').astype(np.float32); save('yoru21', a*np.array([.60, .44, .33]), .3, .4)      # 夜の霧の窓。青い
if need('renga21'):      # 煤けた煉瓦
    y_, x_ = np.mgrid[0:S, 0:S]; nh = 12; hh = S/nh; j = (y_/hh).astype(int); xx = (x_+(j % 2)*S/12) % S; i = (xx/(S/6)).astype(int); r = np.random.default_rng(221); t_ = r.uniform(.72, 1.18, (nh, 6))[np.minimum(j, nh-1), np.minimum(i, 5)]; e_ = np.minimum(np.minimum(xx % (S/6), S/6-xx % (S/6)), np.minimum(y_ % hh, hh-y_ % hh)); k = np.clip((e_-S*.006)/(S*.006), 0, 1)[..., None]
    save('renga21', (np.array([48, 62, 104.])*t_[..., None]*k+np.array([70, 76, 80.])*(1-k))*(1+.12*nz(4)+.16*nz(50))[..., None], .92, 7)
if need('tatami21'): a = cv2.imread(f'{OUT}/tatami_color.jpg').astype(np.float32); f = cv2.GaussianBlur(a, (0, 0), 11); save('tatami21', a/f*(np.array([78, 118, 136.])*.80+f*.16), .95, 4)      # 手入れされた畳
if need('hi21'): save('hi21', np.array([30, 96, 214.])*(1+.5*nz(20)+.3*nz(6))[..., None], .9, 2)      # おき火
if need('hon21'):      # 本の背。八色を横に並べる。金の筋が二本
    c = np.zeros((S, S, 3), np.float32); w = S//8
    for i, q in enumerate(([36, 42, 70], [50, 62, 52], [62, 58, 48], [46, 70, 98], [40, 50, 58], [84, 108, 120], [34, 36, 44], [58, 86, 106])): c[:, i*w:(i+1)*w] = q
    c *= (1+.10*nz(5)+.12*nz(60))[..., None]
    for a, b in ((.14, .165), (.80, .825)): c[int(a*S):int(b*S)] = c[int(a*S):int(b*S)]*.45+np.array([60, 110, 140.])*.55
    save('hon21', c, .8, 2)
V22 = 'yoru21'
def lz(g, m, pr, at, n=20, sc=.4): g[m].append(lathe(pr, n, m, sc, at))
def at22(cx, cy): return lambda c, s_, n='Block': solid((cx, OY+cy, 0, 0), c, s_, n)
# ---------------- 本：背の絵の一色を選んで貼る
def hon(g, x, y, z, w, h_, d, a, r, tilt=0.):      # 背は a の向き（度）。0 = -y
    k = r.randrange(8); u0, u1 = (k+.08)/8, (k+.92)/8; c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a)); P = lambda p, q, v: (x+(p+v*tilt)*c-q*s_, y+(p+v*tilt)*s_+q*c, z+v)
    g['hon21'].append(quad([P(-w/2, 0, 0), P(w/2, 0, 0), P(w/2, 0, h_), P(-w/2, 0, h_)], [(u0, 0), (u1, 0), (u1, 1), (u0, 1)], 'hon21')); g['hon21'] += [quad([P(q*w/2, 0, 0), P(q*w/2, d, 0), P(q*w/2, d, h_), P(q*w/2, 0, h_)][::q], [(u0, .2), (u1, .2), (u1, .75), (u0, .75)][::q], 'hon21') for q in (-1, 1)]; g['shoji'].append(quad([P(-w/2, 0, h_-.004), P(w/2, 0, h_-.004), P(w/2, d, h_-.004), P(-w/2, d, h_-.004)], [(0, 0), (.1, 0), (.1, .2), (0, .2)], 'shoji'))
def hondana(g, x, y, W, a, r, hs=(.10, .50, .88, 1.26, 1.64, 2.02), top=2.42, d=.34, full=.82):      # 本棚。正面は a の向き
    c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a)); P = lambda u, v, z: (x+u*c-v*s_, y+u*s_+v*c, z); R_ = (0, 0, math.radians(a))
    [B(g, P(q*(W/2-.025), 0, top/2), (.05, d, top), al=2, rot=R_) for q in (-1, 1)]; [B(g, P(0, 0, z-.018), (W-.06, d-.01, .036), al=0, rot=R_) for z in (*hs, top)]; B(g, P(0, d/2-.01, top/2), (W, .02, top), 'ki21', 2, R_); B(g, P(0, -.02, top+.02), (W+.08, d+.08, .05), al=0, rot=R_, b=.006)
    for j, z in enumerate(hs):
        u = -W/2+.06; gap = (hs+(top,))[j+1]-z
        while u < W/2-.12:
            if r.random() > full: u += r.uniform(.08, .34); continue
            n = r.randrange(4, 10); h0 = r.uniform(.60, .82)*gap
            for i in range(n):
                w = r.uniform(.026, .052)
                if u+w > W/2-.05: break
                p = P(u+w/2, -d/2+.05+r.uniform(0, .02), z); hon(g, p[0], p[1], z, w, h0*r.uniform(.88, 1.04), d-.10, a, r, .22 if i == n-1 and r.random() < .5 else 0); u += w+.002
            u += .05
# ---------------- 部屋の壁：廊下の側は、開いた引き戸と、すりガラスの窓
X0, X1, HH = 2.1, 9.1, 3.1
def heya22(y0, y1, wins, dy, seed, end=False):      # wins: 奥（x=X1）の窓 (y, 幅)。dy: 戸の真ん中
    g = GG(); random.seed(seed); fl(g, X0, X1, y0, y1); [B(g, ((X0+X1)/2, y, HH-.045), (X1-X0, .09, .09), al=0) for y in np.arange(y0+.45, y1, .9)]; fl(g, X0, X1, y0, y1, HH, 'ten21', False)
    cy = (y0+y1)/2; D = y1-y0
    for x, inn in ((X1, -1), (X0+.06, 1)):
        op = [(dy, 2.1)] if inn > 0 else []; cut = sorted(op+(wins if inn < 0 else [(y, 1.9) for y in (dy-2.15, dy+2.15) if y-.95 > y0+.1 and y+.95 < y1-.1])); e = [y0]+[v for y, w in cut for v in (y-w/2, y+w/2)]+[y1]
        for a, b in zip(e[::2], e[1::2]):
            if b-a > .03: kosi(g, x, (a+b)/2, b-a, True, .87, inn); kabe(g, x, (a+b)/2, b-a, True, .87, HH)
        for y, w in cut:
            if (y, w) in op: kabe(g, x, y, w, True, 2.30, HH); keta(g, x, y, w+.1, True, (2.25,)); B(g, (x, y, .01), (.16, w, .03), al=1); continue
            mado(g, x, y, w, True, HH, inn, V22 if inn < 0 else 'suri21')
        [hasira(g, x, y, HH, .14) for y in sorted({y0, y1, *[v for y, w in cut for v in (y-w/2, y+w/2)]})]; keta(g, x, cy, D, True, (HH-.06,))
    for y, inn in ((y0+.04, 1), (y1-.04, -1)):
        if end and inn < 0:
            for x in (3.55, 6.0): mado(g, x, y, 2.2, False, HH, inn, V22)
            for a, b in ((X0, 2.45), (4.65, 4.9), (7.1, X1)): kosi(g, (a+b)/2, y, b-a, False, .87, inn); kabe(g, (a+b)/2, y, b-a, False, .87, HH)
        else: kosi(g, (X0+X1)/2, y, X1-X0, False, .87, inn); kabe(g, (X0+X1)/2, y, X1-X0, False, .87, HH); keta(g, (X0+X1)/2, y, X1-X0, False, (2.30,))
        [hasira(g, x, y, HH, .13) for x in (X0+.1, 4.45, 6.75, X1-.05)]; keta(g, (X0+X1)/2, y, X1-X0, False, (HH-.06,))
    [to(g, X0+.10+.05*(q > 0), dy+q*1.52, 1.0, 2.2, True) for q in (-1,)]      # 引いてある戸
    return g
def kabe_solid(y0, y1, dy):      # 廊下と部屋の間・部屋の奥・境
    b = at22(0, 0); [b((X0+.05, (a+c)/2, HH/2), (.3, c-a, HH), 'House') for a, c in ((y0, dy-1.05), (dy+1.05, y1))]; b((X0+.05, dy, 2.75), (.3, 2.1, .9), 'House'); b((X1+.2, (y0+y1)/2, HH/2), (.5, y1-y0, HH), 'House'); [b(((X0+X1)/2, y, HH/2), (X1-X0, .3, HH), 'House') for y in (y0, y1)]
def den22(x, y, lit=True, r=11, e=1.1, z=None): put('DenA21' if lit else 'Den21', x, OY+y, (z or HH)-.92); lit and LIGHT.append((round(x, 2), OY+round(y, 2), (z or HH)-1.05, r, e))
b0 = at22(0, 0)
# ---------------- 宿直室 y 0〜8：左奥にだるまストーブと姿見、右に一段上がった畳
g = heya22(0, 8, [(5.0, 2.3)], 5.9, 301); r = random.Random(301); TX, TY, TZ = 4.7, 4.5, .34      # 畳の上がり：x TX〜X1、y 0〜TY
B(g, ((TX+X1)/2, TY-.03, TZ-.07), (X1-TX, .09, .15), al=0, b=.006); B(g, (TX+.03, TY/2, TZ-.07), (.09, TY, .15), al=1, b=.006); wall(g, 'kosi21', (TX+.06, TY-.06), (X1, TY-.06), 0, TZ-.1, ((0, 0), (4, .22))); wall(g, 'kosi21', (TX+.06, 0), (TX+.06, TY-.06), 0, TZ-.1, ((0, 0), (4, .22)))
aw, ah = (X1-TX-.12)/4.4, (TY-.10)/4.4
for x, y, w, h_ in ((0, 0, 2.2, 1.1), (0, 1.1, 2.2, 1.1), (2.2, 0, 1.1, 2.2), (3.3, 0, 1.1, 2.2), (0, 2.2, 1.1, 2.2), (1.1, 2.2, 1.1, 2.2), (2.2, 2.2, 2.2, 1.1), (2.2, 3.3, 2.2, 1.1)):      # 八畳
    a, b = TX+.10+x*aw, .04+y*ah; w, h_ = w*aw, h_*ah; t = w > h_; P = [(a+.02, b+.02, TZ), (a+w-.02, b+.02, TZ), (a+w-.02, b+h_-.02, TZ), (a+.02, b+h_-.02, TZ)]; u = r.random(); g['tatami21'].append(quad(P, [((p[0] if t else p[1])/1.6+u, (p[1] if t else p[0])/1.6) for p in P], 'tatami21'))
    for q in (0, 1): B(g, (a+w/2, b+.03+q*(h_-.06), TZ+.002), (w, .05, .008), 'yami', 0) if t else B(g, (a+.03+q*(w-.06), b+h_/2, TZ+.002), (.05, h_, .008), 'yami', 1)
fl(g, TX+.08, X1, 0, TY-.06, TZ-.006, 'yami'); b0(((TX+X1)/2, TY/2, TZ/2-.5), (X1-TX, TY, TZ+1.0), 'Floor'); b0((TX-.2, TY/2, TZ/4-.5), (.42, TY, TZ/2+1.0), 'Floor'); B(g, (TX-.20, 3.3, .085), (.36, 1.1, .17), 'kosi21', 1, b=.008)      # 上がり口の踏み台
# だるまストーブ（正面 -x）
SX, SY = 8.10, 6.85; g['iron'].append(bx((SX, SY, .012), (1.05, 1.05, .024), 'iron')); lz(g, 'iron', [(.17, .001), (.171, .19), (.20, .21), (.24, .205), (.28, .175), (.34, .20), (.46, .262), (.50, .285), (.53, .285), (.56, .262), (.66, .270), (.76, .235), (.84, .19), (.86, .245), (.895, .255), (.90, .24), (.905, .001)], (SX, SY), 24)
for i in range(16): a = i*math.pi/8; g['iron'].append(tube([(SX+math.cos(a)*r_, SY+math.sin(a)*r_, z) for z, r_ in ((.36, .205), (.47, .268), (.56, .268), (.66, .276), (.76, .240), (.83, .195))], .009, 'iron', 4))
for i in range(4): a = math.pi/4+i*math.pi/2; c, s_ = math.cos(a), math.sin(a); g['iron'].append(tube([(SX+c*.15, SY+s_*.15, .20), (SX+c*.24, SY+s_*.24, .16), (SX+c*.27, SY+s_*.27, .05), (SX+c*.32, SY+s_*.32, .03)], [.030, .026, .018, .024], 'iron', 6))
B(g, (SX-.262, SY, .655), (.05, .23, .17), 'iron', 1, b=.008); B(g, (SX-.290, SY, .655), (.012, .165, .115), 'hi21', 1); [B(g, (SX-.300, SY+q*.042, .655), (.012, .010, .12), 'iron', 2) for q in (-1, 0, 1)]; B(g, (SX-.25, SY, .30), (.10, .19, .09), 'iron', 1, b=.008); lz(g, 'iron', [(.28, .012), (.32, .012), (.321, .001)], (SX-.305, SY), 8); LIGHT.append((SX-.95, OY+SY, .75, 6, .9))
g['iron'].append(tube([(SX+.13, SY, .88), (SX+.13, SY, 2.30), (SX+.17, SY, 2.45), (SX+.30, SY, 2.52), (X1, SY, 2.52)], .068, 'iron', 12)); [lz(g, 'iron', [(z, .070), (z+.004, .080), (z+.03, .080), (z+.034, .070)], (SX+.13, SY), 12) for z in (.92, 1.6, 2.2)]; B(g, (X1-.02, SY, 2.52), (.04, .36, .36), 'iron')
KX = SX-.10; lz(g, 'mel21', [(.905, .001), (.906, .105), (.93, .125), (1.00, .130), (1.05, .105), (1.075, .065), (1.08, .070), (1.095, .055), (1.105, .012), (1.115, .018), (1.13, .014), (1.135, .001)], (KX, SY), 20); g['mel21'].append(tube([(KX, SY-.10, .96), (KX, SY-.175, 1.00), (KX, SY-.215, 1.075)], [.030, .020, .013], 'mel21', 8)); g['iron'].append(tube([(KX, SY+.10*math.cos(t), 1.07+.15*math.sin(t)) for t in np.linspace(0, math.pi, 11)], .008, 'iron', 6))      # やかん
b0((SX, SY, .55), (.8, .8, 1.1)); YUGE = (KX, OY+SY-.21, 1.10)
B(g, (8.72, 7.72, .19), (.46, .32, .38), 'kosi21', 2); [B(g, (8.60+i*.08, 7.70, .39+.015*(i % 2)), (.05, .30, .05), 'bark', 1, (0, 0, r.uniform(-.2, .2))) for i in range(4)]      # 薪の箱
# 姿見（左の壁ぎわ、正面 -y）
MX, MY = 5.55, 7.30; t = -.10
for q in (-1, 1): B(g, (MX+q*.36, MY, .52), (.05, .06, 1.0), al=2, b=.005); B(g, (MX+q*.36, MY, .035), (.07, .52, .07), al=1, b=.01); [B(g, (MX+q*.36, MY+p*.12, .12), (.045, .20, .05), al=1, rot=(p*-.7, 0, 0)) for p in (-1, 1)]; lz(g, 'shin21', [(.90, .001), (.901, .018), (.93, .018), (.931, .001)], (MX+q*.39, MY), 8)
B(g, (MX, MY, .16), (.70, .05, .06), al=0); c = lambda u, z: (MX+u, MY+math.sin(-t)*(z-.92), .92+(z-.92)*math.cos(t)); [B(g, c(q*.285, .96), (.055, .045, 1.50), al=2, rot=(t, 0, 0), b=.006) for q in (-1, 1)]; [B(g, c(0, z), (.62, .045, .06), al=0, rot=(t, 0, 0), b=.006) for z in (.235, 1.69)]; P = [c(q*.262, z) for q, z in ((-1, .26), (1, .26), (1, 1.67), (-1, 1.67))]; g['yoru21'].append(quad([(p[0], p[1]-.012, p[2]) for p in P], [(0, .1), (.2, .1), (.2, .7), (0, .7)], 'yoru21')); g['ki21'].append(quad([(p[0], p[1]+.02, p[2]) for p in P][::-1], [(0, 0), (.4, 0), (.4, 1), (0, 1)], 'ki21')); b0((MX, MY, .8), (.85, .5, 1.6)); SUGATA = (MX, OY+MY-.9)
# 丸いちゃぶ台・急須・湯呑み
CX, CY = 6.75, 2.35; z = TZ; lz(g, 'tsuku21', [(z+.29, .001), (z+.291, .50), (z+.30, .52), (z+.325, .52), (z+.332, .50), (z+.333, .001)], (CX, CY), 32, .5); [B(g, (CX+a*.30, CY+b*.30, z+.15), (.055, .055, .30), 'ki21', 2, (b*-.06, a*.06, 0)) for a in (-1, 1) for b in (-1, 1)]; lz(g, 'suya21', [(z+.333, .001), (z+.334, .06), (z+.37, .088), (z+.41, .082), (z+.435, .05), (z+.44, .052), (z+.45, .03), (z+.46, .010), (z+.475, .012), (z+.476, .001)], (CX-.05, CY+.12), 16); g['suya21'] += [tube([(CX-.12, CY+.12, z+.38), (CX-.17, CY+.12, z+.40), (CX-.19, CY+.12, z+.43)], [.018, .013, .010], 'suya21', 7), tube([(CX-.05, CY+.04, z+.39), (CX-.05, CY-.06, z+.41)], [.014, .018], 'suya21', 7)]; [lz(g, 'chichi21', [(z+.333, .001), (z+.334, .022), (z+.35, .034), (z+.40, .037), (z+.398, .032), (z+.35, .028), (z+.349, .001)], (CX+x, CY+y), 12) for x, y in ((.20, .10), (.12, -.16), (-.22, -.18))]; b0((CX, CY, TZ+.16), (.9, .9, .34))
for x, y, a in ((CX, CY-.95, .1), (CX-1.0, CY+.1, .3)): soft(g, (x, y, TZ+.03), (.55, .55, .07), 'zabu', .55)
# ラジオと低い棚（奥の壁）・畳んだ布団・外套
B(g, (8.88, 3.35, TZ+.40), (.38, 1.5, .035), 'tsuku21', 1, b=.005); [B(g, (8.88, 3.35+q*.73, TZ+.20), (.38, .035, .40), al=2) for q in (-1, 0, 1)]; B(g, (8.88, 3.35, TZ+.10), (.36, 1.45, .03), al=1); B(g, (9.05, 3.35, TZ+.2), (.02, 1.46, .4), al=1); [hon(g, 8.74, 3.75+i*.05, TZ+.115, .04, .19, .22, -90, r) for i in range(5)]; B(g, (8.86, 3.0, TZ+.20), (.30, .5, .17), 'kosi21', 1)
RX, RY, z = 8.86, 3.62, TZ+.42; B(g, (RX, RY, z+.16), (.24, .52, .30), 'tsuku21', 1, b=.022); B(g, (RX-.122, RY, z+.205), (.012, .44, .17), 'straw', 1); B(g, (RX-.124, RY, z+.075), (.012, .22, .055), 'akari21', 1); [mawari(g, 'kosi21', [(0, .030), (.02, .027), (.021, .001)], (RX-.142, RY+q*.17, z+.075), n=12) for q in (-1, 1)]; [B(g, (RX-.13, RY-.05+i*.034, z+.030), (.03, .026, .014), 'chichi21') for i in range(4)]; g['iron'].append(tube([(RX, RY-.12, z+.31), (RX, RY-.12, z+.36), (RX, RY-.24, z+.43), (RX, RY, z+.43), (RX, RY-.12, z+.36)], .003, 'iron', 4)); RADIO = (RX, OY+RY, z+.2)
soft(g, (8.15, .62, TZ+.10), (1.35, .85, .20), 'zabu', .35); soft(g, (8.15, .60, TZ+.28), (1.30, .80, .18), 'indigo', .35); soft(g, (8.30, .60, TZ+.43), (.60, .38, .14), 'chichi21', .6); b0((8.15, .62, TZ+.2), (1.35, .85, .4)); b0((8.86, 3.35, TZ+.4), (.45, 1.5, .8))
B(g, (6.9, .085, 1.95), (2.0, .03, .09), al=0); [g['iron'].append(tube([(x, .10, 1.95), (x, .20, 1.93), (x, .21, 1.99)], .008, 'iron', 5)) for x in (6.1, 6.6, 7.1, 7.6)]
P = [((0, 1.90), .10, .05), ((0, 1.84), .24, .075), ((0, 1.70), .27, .085), ((0, 1.40), .25, .08), ((0, 1.10), .28, .085), ((0, .92), .30, .08)]; o = sweep('c', [[(7.1+w*math.cos(a), .19+d*math.sin(a), q[1]+TZ*.3) for a in np.arange(14)*2*math.pi/14] for q, w, d in P], M('zabu'), smooth=True); uvs(o, lambda u, v, c_, q_: (c_.x/.8, c_.z/.8)); g['zabu'].append(o); [g['zabu'].append(tube([(7.1+q*.22, .19, 1.90), (7.1+q*.31, .20, 1.62), (7.1+q*.32, .22, 1.24)], [.07, .062, .055], 'zabu', 10)) for q in (-1, 1)]; [B(g, (7.1, .275+.004*i, 1.86-i*.17), (.022, .012, .022), 'shin21') for i in range(4)]      # 掛かった外套（吊った服だけ）
lz(g, 'straw', [(1.84, .15), (1.845, .15), (1.855, .085), (1.95, .075), (1.965, .001)], (6.1, .22), 18)      # 帽子
put('Shashin21', 8.84, OY+2.93, TZ+.418, -78); put('Kaban21', 5.25, OY+3.55, TZ, -38); put('GetaS21', 4.22, OY+.22, 0, 180); b0((4.22, .22, .47), (.70, .38, .95))      # 誰も写っていない写真、陽子の鞄、小さな下駄箱
bl('Shuku22', g); put('Shuku22', 0, OY, 0); den22(6.6, 4.3, True, 13, 1.5); kabe_solid(0, 8, 5.9)
# ---------------- 工作室 y 8〜16：奥に霧の窓、右に煉瓦の炉、真ん中に作業台と金床
g = heya22(8, 16, [(11.9, 2.0), (14.1, 2.0)], 12.6, 302); r = random.Random(302); FX, FY = 7.9, 8.62
B(g, (FX, FY+.05, .40), (1.5, 1.0, .80), 'renga21', 2, b=.008); g['yami'].append(bx((FX, FY+.52, .30), (.72, .10, .40), 'yami')); [g['bark'].append(tube([(FX-.26+i*.13, FY+.20, .16+.09*(i % 2)), (FX-.26+i*.13, FY+.60, .16+.09*(i % 2))], .055, 'bark', 7)) for i in range(5)]; B(g, (FX, FY-.10, 1.30), (1.5, .66, 1.0), 'renga21', 2, b=.008); g['yami'].append(bx((FX, FY+.20, 1.12), (.96, .10, .56), 'yami')); [soft(g, (FX+r.uniform(-.34, .34), FY+.32+r.uniform(-.05, .14), .83), (.17, .15, .10), 'yami' if i % 3 else 'hi21', .7) for i in range(16)]; [B(g, (FX+q*.60, FY+.36, .92), (.26, .40, .24), 'renga21', 2) for q in (-1, 1)]
o = sweep('f', [[(FX-w, FY-.42, z), (FX+w, FY-.42, z), (FX+w, FY-.42+d, z), (FX-w, FY-.42+d, z)] for z, w, d in ((1.76, .92, 1.15), (1.86, .92, 1.15), (2.36, .34, .52), (3.1, .30, .48))], M('iron'), smooth=False); cube(o, 1.) ; g['iron'].append(o); LIGHT.append((FX, OY+FY+.8, 1.05, 8, 1.6)); HIBANA = (FX, OY+FY+.35, .95); b0((FX, FY, 1.0), (1.6, 1.2, 2.0))
lz(g, 'mel21', [(0, .001), (.001, .14), (.30, .17), (.31, .175), (.305, .16), (.05, .13), (.051, .001)], (FX+.98, FY+.25), 16)
BX, BY = 5.35, 13.1      # 作業台
B(g, (BX, BY, .80), (1.0, 2.2, .09), 'tsuku21', 1, b=.012); [B(g, (BX+a*.40, BY+b*.95, .38), (.11, .11, .76), al=2, b=.006) for a in (-1, 1) for b in (-1, 1)]; B(g, (BX, BY, .22), (.86, 1.9, .05), 'tsuku21', 1); [B(g, (BX+a*.40, BY, .66), (.06, 1.8, .12), al=1) for a in (-1, 1)]; [B(g, (BX+r.uniform(-.25, .25), BY+r.uniform(-.6, .6), .28+.05*(i % 3)), (.07, r.uniform(.5, .9), .05), 'kosi21', 1, (0, 0, r.uniform(-.15, .15))) for i in range(8)]
VX, VY, z = BX-.28, BY-.80, .845; B(g, (VX, VY, z+.03), (.24, .20, .06), 'iron', b=.01); B(g, (VX, VY, z+.12), (.14, .14, .14), 'iron', b=.01); [B(g, (VX+q*.07, VY, z+.22), (.07, .20, .10), 'iron', b=.008) for q in (-1, 1)]; g['iron'] += [tube([(VX-.10, VY, z+.15), (VX-.30, VY, z+.15)], .018, 'iron', 8), tube([(VX-.29, VY-.13, z+.15), (VX-.29, VY+.13, z+.15)], .008, 'iron', 6)]      # 万力
def kana(g, x, y, z, a, L_=.32, big=1.): c, s_ = math.cos(a), math.sin(a); g['kosi21'].append(tube([(x, y, z), (x+c*L_, y+s_*L_, z)], .013*big, 'kosi21', 6)); B(g, (x+c*L_, y+s_*L_, z), (.035*big, .11*big, .035*big), 'iron', 1, (0, 0, a))
kana(g, BX+.10, BY+.10, .87, .8); kana(g, BX-.05, BY+.62, .87, 2.2, .26); [B(g, (BX+.25, BY-.30+i*.12, .853), (.20, .022, .014), 'iron', 0, (0, 0, r.uniform(-.3, .3))) for i in range(3)]; soft(g, (BX+.20, BY+.72, .87), (.34, .26, .05), 'zabu', .4); b0((BX, BY, .43), (1.05, 2.25, .87)); KAJI = (BX-1.0, OY+BY)
AX, AY = 6.15, 10.35; lz(g, 'bark', [(0, .30), (.10, .275), (.50, .265), (.52, .25)], (AX, AY), 16, .8); lz(g, 'kosi21', [(.52, .25), (.521, .001)], (AX, AY), 16)      # 金床と切り株
for z, s_ in ((.55, (.34, .24, .06)), (.63, (.18, .15, .12)), (.735, (.44, .17, .10))): B(g, (AX, AY, z), s_, 'iron', 0, b=.012)
g['iron'].append(tube([(AX-.20, AY, .745), (AX-.36, AY, .755), (AX-.47, AY, .77)], [.055, .036, .006], 'iron', 10)); kana(g, AX-.02, AY-.05, .80, .5, .30, 1.2); b0((AX, AY, .4), (.6, .6, .8)); [g['iron'].append(tube([(AX+.36+q*.03, AY+.10, .02), (AX+.28, AY+.04, .42), (AX+.24-q*.02, AY, .62)], .010, 'iron', 5)) for q in (-1, 1)]
for j, z in enumerate((1.95, 1.45)):      # 道具掛け（右の壁）
    B(g, (4.55, 8.10, z), (2.2, .03, .10), al=0)
    for i in range(9): x = 3.62+i*.23; L_ = r.uniform(.24, .36); g['kosi21'].append(tube([(x, 8.16, z-.02), (x, 8.16, z-L_)], .014, 'kosi21', 5)); (B(g, (x, 8.16, z-.03), (.12, .035, .04), 'iron') if (i+j) % 3 == 0 else B(g, (x, 8.16, z-L_-.07), (.035 if (i+j) % 3 == 1 else .07, .010, .16), 'iron', 2))
[B(g, (X1-.16, 8.95+i*.09, .75+.1*(i % 3)), (.05, .07, 1.5+.2*(i % 3)), 'kosi21', 2, (0, .06, 0)) for i in range(5)]
gs = GG(); [B(gs, (r.gauss(0, .55), r.gauss(0, .55), .006), (.05, .012, .008), 'straw', 0, (r.uniform(-.4, .4), 0, r.uniform(0, 3))) for i in range(26)]; bl('Kuzu22', gs); [put('Kuzu22', x, OY+y, 0, a) for x, y, a in ((BX+.9, BY+.3, 0), (BX-.9, BY-.6, 120), (BX+.2, BY-1.5, 230))]
put('Shinai21', BX+.425, OY+BY-.30, .892, 90)      # 作業台の竹刀
bl('Kosaku22', g); put('Kosaku22', 0, OY, 0); den22(5.9, 12.2, True, 13, 1.3); kabe_solid(8, 16, 12.6)
# ---------------- 図書室 y 16〜24：奥と右の壁に本棚、左に霧の窓と目録の箱、真ん中に机
g = heya22(16, 24, [], 20.2, 303, True); g2 = GG(); r = random.Random(303)
[hondana(g2, X1-.24, y, 1.86, -90, r) for y in (17.4, 19.3, 21.2)]; [hondana(g2, x, 16.29, 1.86, 180, r) for x in (4.2, 6.1)]; b0((X1-.22, 19.3, 1.2), (.5, 5.8, 2.5)); b0((5.15, 16.3, 1.2), (3.9, .5, 2.5))
P = lambda q, t: (X1-.50-(1-t)*.62, 20.55+q*.20, t*2.55)      # 梯子
[g['kosi21'].append(tube([P(q, 0), P(q, 1)], .026, 'kosi21', 4)) for q in (-1, 1)]; [g['kosi21'].append(tube([P(-1, t), P(1, t)], .017, 'kosi21', 5)) for t in np.linspace(.10, .92, 8)]; b0((X1-.8, 20.55, .7), (.5, .5, 1.4))
DX, DY = 5.55, 20.2; dai(g, DX, DY, 1.1, 1.8, .76); a = random.Random(9); [B(g, (DX+q*.115, DY-.05, .797), (.22, .30, .016), 'shoji', 1, (0, q*-.06, 0)) for q in (-1, 1)]; B(g, (DX, DY-.05, .790), (.48, .33, .010), 'maku21', 1); [B(g, (DX+q*.115, DY-.17+i*.024, .8075), (.16, .004, .001), 'yami', 0, (0, q*-.06, 0)) for q in (-1, 1) for i in range(10)]; g['akab21'].append(tube([(DX+.01, DY+.09, .81), (DX+.02, DY-.22, .806), (DX+.03, DY-.26, .79)], .003, 'akab21', 4))      # 開いた書き物
lz(g, 'shin21', [(.788, .001), (.789, .075), (.80, .078), (.812, .03), (.815, .010)], (DX+.32, DY+.55), 16); g['shin21'].append(tube([(DX+.32, DY+.55, .81), (DX+.32, DY+.56, 1.05), (DX+.27, DY+.47, 1.17), (DX+.18, DY+.33, 1.19)], .008, 'shin21', 6)); g['shin21'].append(tube([(DX+.20, DY+.36, 1.215), (DX+.16, DY+.29, 1.16), (DX+.145, DY+.265, 1.125)], [.022, .055, .085], 'shin21', 14, .4, False)); g['glow'].append(tube([(DX+.17, DY+.31, 1.165), (DX+.15, DY+.275, 1.135)], [.028, .036], 'glow', 10)); LIGHT.append((DX+.10, OY+DY+.2, 1.02, 5, 1.2)); put('Isu21', DX-.92, OY+DY-.05, 0, -78); b0((DX, DY, .4), (1.15, 1.85, .8)); FUMI = (DX-.95, OY+DY+.75)
CX, CY = 7.95, 23.66; B(g, (CX, CY, .32), (1.4, .44, .05), al=0); [B(g, (CX+a*.64, CY+b*.17, .16), (.06, .06, .32), al=2) for a in (-1, 1) for b in (-1, 1)]; B(g, (CX, CY, .78), (1.36, .44, .88), 'kosi21', 0, b=.006)      # 目録の箱
for i in range(6):
    for j in range(4): x, z = CX-.565+i*.226, .46+j*.21; B(g, (x, CY-.225, z), (.205, .018, .185), 'tsuku21', 0); B(g, (x, CY-.236, z+.035), (.09, .008, .045), 'shin21', 0); B(g, (x, CY-.241, z+.035), (.074, .004, .031), 'shoji', 0); lz(g, 'shin21', [(z-.055, .001), (z-.054, .012), (z-.035, .012), (z-.034, .001)], (x, CY-.245), 7)
for i in range(6): hon(g, CX-.50+i*.055, CY-.10, 1.225, .05, .26, .20, 0, r)
B(g, (CX+.30, CY, 1.245), (.30, .22, .045), 'maku21', 0); B(g, (CX+.31, CY, 1.29), (.27, .20, .04), 'suya21', 0, (0, 0, .15)); b0((CX, CY, .65), (1.45, .5, 1.3)); ZUKAN = (7.3, OY+19.0)
bl('Tosho22', g); bl('Hon22', g2); [put(n, 0, OY, 0) for n in ('Tosho22', 'Hon22')]; den22(5.6, 20.9, True, 13, 1.3); kabe_solid(16, 24, 20.2)
# ---------------- 廊下 y 0〜24：左は霧の窓。宿直室の向かいに、掲示板
R = 2.1; random.seed(304); g = GG(); fl(g, -R, R, 0, 24); ten(g, -R, R, 0, 24, 3.2, .8)
for i in range(12):
    y = 1+i*2
    if i in (2, 3): kosi(g, -R, y, 2, True, .95); kabe(g, -R, y, 2, True, .95, 3.2)
    else: mado(g, -R, y, 1.85, True, 3.2, 1, V22)
    hasira(g, -R, y-1, 3.2, .16)
hasira(g, -R, 24, 3.2, .16); keta(g, -R, 12, 24, True, (3.14,)); keta(g, R, 12, 24, True, (3.14,)); wall(g, 'kabe21', (R, 0), (R, 24), HH-.05, 3.2)
B(g, (-R+.02, 0, 0), (.01, .01, .01))
KEI = (-R+.55, OY+6); x = -R+.10; [B(g, (x, 6+q*.86, 1.0), (.09, .09, 2.0), al=2, b=.006) for q in (-1, 1)]; [B(g, (x+.05, 6+q*.86, .05), (.40, .11, .10), al=0, b=.01) for q in (-1, 1)]; B(g, (x, 6, 1.42), (.04, 1.66, .98), 'kosi21', 1); [B(g, (x+.01, 6, z), (.08, 1.72, .07), al=1) for z in (.92, 1.92)]; [B(g, (x+q*.10, 6, 2.06), (.26, 2.04, .03), al=1, rot=(0, q*.38, 0)) for q in (-1, 1)]; b0((x, 6, 1), (.3, 1.9, 2.1))
for y, z, w, h_, a in ((-.60, 1.60, .26, .36, .05), (-.26, 1.64, .20, .30, -.04), (.08, 1.50, .27, .40, .03), (.52, 1.62, .24, .34, -.06), (-.55, 1.16, .22, .30, -.05), (-.20, 1.20, .24, .30, .06), (.52, 1.17, .25, .34, .04)): B(g, (x+.032, 6+y, z), (.006, w, h_), 'shoji', 2, (a, 0, 0)); lz(g, 'shin21', [(z+h_*.40, .001), (z+h_*.40+.001, .010), (z+h_*.40+.012, .010), (z+h_*.40+.013, .001)], (x+.042, 6+y), 6)
SP = (-R+.13, 9.85+.15); B(g, (SP[0], 8.0, 2.62), (.20, .36, .36), 'kosi21', 2, b=.012); mawari(g, 'straw', [(0, .125), (.008, .12), (.012, .001)], (SP[0]+.10, 8.0, 2.62), n=22); mawari(g, 'ki21', [(0, .145), (.012, .145), (.013, .125)], (SP[0]+.095, 8.0, 2.62), n=22); HOSO = (SP[0]+.1, OY+8.0, 2.62)      # 放送の拡声器
bl('Rou22', g); put('Rou22', 0, OY, 0); [den22(0, y, lit, 11, .9, 3.2) for y, lit in ((3, True), (9, False), (15, True), (21, False))]; b0((-R-.2, 12, 1.6), (.5, 24, 3.2), 'House'); put('Bake21', -R+.22, OY+4.35, 0, 90)
# ---------------- 昇降口 y -8〜0
g = GG(); random.seed(305); W = 9.; flat(g, 'doma', -W/2, W/2, -8, -2.4, 0, sc=2.4); fl(g, -W/2, W/2, -2.4, 0); B(g, (0, -2.4, .0), (W, .14, .05), al=0); ten(g, -W/2, W/2, -8, 0, 3.35, 1.25)
for q in (-1, 1):
    kosi(g, q*W/2, -4, 8, True, .95, -q); kabe(g, q*W/2, -4, 8, True, .95, 3.35); [hasira(g, q*W/2, y, 3.35) for y in (-8, -5.3, -2.6, 0)]; keta(g, q*W/2, -4, 8, True, (3.29, 2.62)); kosi(g, q*(R+W/2)/2, 0, W/2-R, False, .95, -1); kabe(g, q*(R+W/2)/2, 0, W/2-R, False, .95, 3.35); hasira(g, q*R, 0, 3.35); hasira(g, q*4.42, -8, 3.35)
    [put('Geta21' if (i, q) != (1, -1) else 'GetaX21', q*(W/2-.30), OY-6.4+i*2.32, 0, q*90) for i in range(2)]; b0((q*(W/2-.3), -5.2, 1.2), (.55, 4.8, 2.4)); b0((q*(W/2+.2), -4, 1.7), (.5, 8, 3.4), 'House'); b0((q*(R+W/2)/2, .1, 1.7), (W/2-R, .3, 3.4), 'House')
kabe(g, 0, 0, 2*R, False, 3.0, 3.35); keta(g, 0, 0, W, False, (2.97, 3.29))
for i in range(4): x = -3.3+i*2.2; sash(g, x, -7.98+(i % 2)*.05, 2.16, .62, 2.42, False, 3, 3, V22); a_ = random.random(); wall(g, 'kosi21', (x-1.08, -7.98), (x+1.08, -7.98), 0, .6, ((a_, 0), (a_+1.9, .55))); B(g, (x, -7.97, .60), (2.16, .08, .08), al=0); sash(g, x, -7.98, 2.16, 2.56, 3.0, False, 3, 1, V22)
[B(g, (x, -7.95, 1.25), (.09, .10, 2.5), al=2) for x in (-4.38, -2.2, 0, 2.2, 4.38)]; keta(g, 0, -8, W, False, (2.49, 3.05, 3.29)); kabe(g, 0, -8, 8.8, False, 3.05, 3.35); b0((0, -8.1, 1.7), (W, .4, 3.4), 'House'); [put('Suno21', x, OY-2.95, 0, random.gauss(0, 1)) for x in (-1.0, 1.0)]; put('Kasa21', -3.3, OY-.4, 0, 0); b0((-3.3, -.4, .4), (.9, .4, .8)); put('Kutu21', 1.0, OY-2.95, .09, 184)
bl('Shoko22', g); put('Shoko22', 0, OY, 0); den22(0, -4.6, True, 12, 1.0, 3.35); TO = (0, OY-7.2); b0((3, 12, -1), (24, 44, 2), 'Floor'); b0((3, 12, 3.7), (18, 42, .6), 'House')
# ---------------- 裏口と祠 y 24〜：校舎の妻（板壁・二階の窓・瓦）が後ろに立つ。まわりは霧
g = GG(); random.seed(306)
def gaiheki(g, x0, x1, y, z0, z1):      # 横の下見板
    n = round((z1-z0)/.30)
    for i in range(n): z = z0+(i+.5)*(z1-z0)/n; B(g, ((x0+x1)/2, y+.02, z), (x1-x0, .035, (z1-z0)/n*1.08), 'plank', 0, (-.06, 0, 0))
gaiheki(g, -4.6, -1.05, 24.16, 0, 7.2); gaiheki(g, 1.05, 9.4, 24.16, 0, 7.2); gaiheki(g, -1.05, 1.05, 24.16, 2.35, 7.2); [B(g, (x, 24.22, 3.6), (.15, .15, 7.2), al=2) for x in (-4.6, -1.08, 1.08, 4.75, 7.2, 9.4)]; B(g, (2.4, 24.24, 3.55), (14.1, .16, .20), al=0); B(g, (0, 24.22, 2.33), (2.3, .16, .14), al=0)
for x, z, m in ((3.55, .95, 'akari21'), (6.0, .95, 'akari21'), (-2.8, .95, V22), (-2.8, 4.5, V22), (0, 4.5, V22), (3.2, 4.5, V22), (6.0, 4.5, V22)): sash(g, x-.52, 24.27, 1.02, z, z+1.5, False, 2, 3, m); sash(g, x+.52, 24.30, 1.02, z, z+1.5, False, 2, 3, m); B(g, (x, 24.30, z-.05), (2.2, .16, .07), al=0); B(g, (x, 24.30, z+1.55), (2.2, .16, .09), al=0)
B(g, (0, 24.0, .02), (2.1, .5, .05), al=0); [kosi(g, q*(1.05+R)/2, 23.98, R-1.05, False, .95, -1) or kabe(g, q*(1.05+R)/2, 23.98, R-1.05, False, .95, 3.2) for q in (-1, 1)]; kabe(g, 0, 23.98, 2.1, False, 2.33, 3.2); [B(g, (q*1.08, 23.98, 1.2), (.13, .13, 2.4), al=2) for q in (-1, 1)]; to(g, -1.55, 23.90, 1.0, 2.2, False); B(g, (0, 24.55, .07), (2.2, .62, .16), 'iwa', 0, b=.02)
g['kawara'].append(quad([(-5.4, 24.9, 7.15), (10.2, 24.9, 7.15), (10.2, 21.5, 9.2), (-5.4, 21.5, 9.2)], [(0, 0), (6.5, 0), (6.5, 1.7), (0, 1.7)], 'kawara', True)); g['iron'].append(tube([(-5.4, 24.95, 7.1), (10.2, 24.95, 7.05)], .06, 'iron', 7)); g['iron'].append(tube([(-4.4, 24.9, 7.05), (-4.4, 24.32, 6.6), (-4.4, 24.30, .1)], .045, 'iron', 7)); bl('Ura22', g); put('Ura22', 0, OY, 0)
[b0((q[0], 24.1, 1.7), (q[1], .4, 3.4), 'House') for q in ((-1.9, 1.6), (5.2, 8.2))]; b0((0, 24.1, 5), (2.2, .4, 5.2), 'House'); b0((-3.4, 24.2, 2), (2.6, .4, 4), 'House')
bl('Niwa22', GG()) if 0 else None; ground('Kusa22', -20, 24, OY+24, OY+62, 'oka', 1.3, 3.2); HK = (0, OY+37.4); put('Hokora21', *HK, 0, 0); solid((*HK, 0, 0), (0, .1, 1), (2.7, 2.5, 2), 'House')
for q in (-1, 1): put('Kitune21', q*1.95, HK[1]-1.75, .58, q*14, 0, 1.30); solid((q*1.95, HK[1]-1.75, 0, 0), (0, 0, .7), (.7, .9, 1.4), 'Block')
put('Toro', -2.35, HK[1]+.2, -.05, 10, 0, .92); LIGHT.append((-2.1, HK[1]-.3, 1.4, 7, 1.0)); LIGHT.append((0, OY+26.0, 2.2, 7, .8))
r = random.Random(307); g = GG(); [soft(g, (r.uniform(-.22, .22), y, .012), (r.uniform(.62, .85), r.uniform(.42, .58), .07), 'iwa', .4) for y in np.arange(25.3, 34.9, .74)]; bl('Tobi22', g); put('Tobi22', 0, OY, 0)
for i in range(9): put('Isi21', -9.0+i*2.35, OY+41.2+.35*math.sin(i), -.06, 0, 0, 1.15)
k = 0
while k < 44:
    a = r.uniform(-1.2, 4.3); d = r.uniform(8.6, 20); x, y = d*math.cos(a), OY+33+d*math.sin(a)
    if y < OY+27.5 or (abs(x) < 10 and OY+24 < y < OY+40) or x > 22 or x < -19: continue
    k += 1; put(('Sugi21', 'Sugi21', 'Momiji21', 'Kare21')[k % 4], x, y, land(x, y)-.15, r.uniform(0, 360), 0, r.uniform(.9, 1.45))
for x, y, s_ in ((-5.6, 38.6, 1.45), (5.4, 39.6, 1.3)): put('Momiji21', x, OY+y, 0, r.uniform(0, 360), 0, s_)
for i in range(34):
    x, y = r.choice((-1, 1))*r.uniform(2.6, 7.5), OY+r.uniform(26, 40)
    if abs(x) < 3.6 and y > OY+35: continue
    put('Susuki21' if i % 3 == 0 else 'Ochiba21', x, y, .02 if i % 3 else -.03, r.uniform(0, 360), 0, r.uniform(.6, 1.05))
[solid((x, OY+33, 0, 0), (0, 0, 1.5), (.6, 18, 3), 'Block') for x in (-7.6, 7.6)]; solid((0, OY+40.4, 0, 0), (0, 0, 1.5), (16, .8, 3), 'Block'); solid((0, OY+42, 0, 0), (0, 0, -1), (50, 40, 2), 'Floor')
used = {k for n, *_ in L for k in (SETS.get(n) or [n])}      # 置いていない部品は、持って行かない
for k in list(K):
    if k not in used: bpy.data.objects.remove(K.pop(k))
for k in [k for k in SETS if not any(q in K for q in SETS[k]) and k != 'Toro']: SETS.pop(k)
PT = dict(iri=(6.75-2.6, OY+5.9), to=TO, sugata=SUGATA, kaji=KAJI, fumi=FUMI, zukan=ZUKAN, kei=KEI, hokora=(0, HK[1]-2.9), radio=RADIO, hoso=HOSO, yuge=YUGE, hibana=HIBANA)
FAR0 = (0, 0, -300); v = lambda c, t, l=21, h_=FAR0: ((c[0], OY+c[1], c[2]), (t[0], OY+t[1], t[2]), l, (h_[0], OY+h_[1], h_[2]) if h_ is not FAR0 else FAR0)
VIEWS = dict(shuku=v((1.6, 5.9, 1.6), (8.4, 3.9, 1.0), 21, (4.0, 5.0, 0)), shuku2=v((8.6, 4.2, 1.9), (4.6, 5.9, 1.0), 18), kosaku=v((2.5, 14.9, 1.75), (7.6, 9.9, 1.0), 20), tosho=v((2.6, 17.4, 1.75), (7.9, 21.6, 1.1), 20), rouka=v((.7, .6, 1.7), (-.4, 12, 1.4), 20, (.6, 4, 0)), shoko=v((.8, -.2, 1.7), (0, -8, 1.3), 19), ura=v((1.4, 28.2, 1.7), (-.3, 38, 1.4), 22, (.3, 33.2, 0)), ura2=v((-3.6, 36.6, 1.7), (1.6, 25, 2.6), 19), kei=v((1.4, 6.2, 1.6), (-2.1, 6.4, 1.5), 22))
