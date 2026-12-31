# 陽子編一章　席のない教室。昇降口 → 教室 → 廊下 →（写真室 → 放送室 → 講堂 → 祠と家）。部屋どうしは離れていて、画面が暗転してつなぐ
# 見本は art/raw の key_y1_shokoguchi（昇降口・廊下）・_kyoshitsu・_shashin（写真室・放送室）・_kodo・_hokora_ie。章の並びとは別の 21 番
H = [(-260, 0), (300, 0)]
SG, KS, RK = (0, -150), (0, -118), (0, -78)
CLEAR = [(0, -150, 4.6), (0, -118, 4.9), (0, -78, 2.0)]
CORR = [(0, -154, 0, -146, 5.2), (0, -122.6, 0, -113.6, 4.6), (0, -96, 0, -60, 2.0)]
def land(x, y): return 0.
# ---------------- 質感：木・漆喰・黒板・霧の窓（床・腰板・壁・天井は、利用者の絵が来たら貼り替える）
def ita21(n, col, seed, nb=7, gap=.42, wear=0.):
    if not need(n): return
    r = np.random.default_rng(seed); w = S//nb; c = np.zeros((S, S, 3), np.float32); gr = nz(1.1, 46)*.5+nz(2.8, 120)*.45+nz(9, 200)*.3
    for i in range(nb):
        a, b = i*S//nb, (i+1)*S//nb; o = int(r.integers(0, S)); q = np.roll(gr, (o, int(r.integers(0, S))), (0, 1))[:, a:b]; c[:, a:b] = np.array(col)*(1+.065*np.clip(r.normal(), -1.6, 1.6))*(1+.11*q)[..., None]
        c[:, a:a+4] *= gap; c[:, b-3:b] *= .72; e = int(r.integers(80, S-80)); c[e:e+4, a:b] *= gap+.1
    k = np.clip(nz(60, 120), -1.5, 1.5)[..., None]; c = c*(1+.10*k)+wear*np.clip(nz(40, 160), 0, 2)[..., None]*np.array([16, 22, 26]); save(n, c, .62 if wear else .8, 5)
def kosha21(q, k, tate=True):      # 利用者の質感の絵（一枚に四つ）。明るさの傾きを取り、板は縦だけつなぐ（横は板の境で切れている）
    a = cv2.imread(f'{RAW}/tex_kosha21.jpg').astype(np.float32); h = a.shape[0]//2; e = 2; a = a[(q//2)*h+e:(q//2+1)*h-e, (q % 2)*h+e*(not tate):(q % 2+1)*h-e*(not tate)]; l = a.mean(2); a = a*(l.mean()/cv2.GaussianBlur(np.pad(l, 200, mode='reflect'), (0, 0), 90)[200:-200, 200:-200])[..., None]
    if tate: m = 60; t = np.linspace(0, 1, m)[:, None, None]; n = len(a)-m; o = a[:n].copy(); o[:m] = a[:m]*t+a[n:]*(1-t); a = cv2.resize(o, (S, S), interpolation=cv2.INTER_CUBIC)
    else: a = tile(a)
    return np.clip(a, 0, 255)*k
if need('yuka21'): save('yuka21', kosha21(0, .82), .55, 5)
if need('yake21'): save('yake21', sat(kosha21(0, 1.22), .78)+8, .7, 5)      # 日に焼けた教室の床
if need('koi21'): save('koi21', kosha21(0, .46), .5, 5)      # 机の下で、焼けずに残った床
if need('kosi21'): save('kosi21', kosha21(1, .84), .6, 5)
if need('kabe21'): save('kabe21', kosha21(2, .80, False)*np.array([.93, .98, 1.]), .94, 3)
if need('ten21'): save('ten21', kosha21(3, .78), .8, 5)
ita21('tsuku21', (62, 92, 130), 27, 3, .7, .4)
if need('ki21'): save('ki21', np.array([30, 41, 55.])*(1+.16*(nz(1.1, 50)*.6+nz(4, 160)*.6)+.07*nz(40))[..., None], .75, 5)
if need('koku21'): save('koku21', np.array([54, 66, 46.])*(1+.05*nz(3)+.05*nz(50))[..., None]+np.clip(nz(70, 26)*.6+nz(9, 5)*.4, 0, 2)[..., None]*np.array([15, 16, 14.]), .85, 1.2)
if need('mado21'):      # 霧で何も見えない窓。うっすら木の影
    y_, x_ = np.mgrid[0:S, 0:S]/S; tr = np.clip(nz(26, 60)*.6+nz(9)*.3-.5, 0, 1)*np.clip((y_-.35)*2, 0, 1); save('mado21', np.array([196, 206, 208.])*(1-.16*y_)[..., None]*(1-.10*tr)[..., None]*(1+.008*nz(3)+.02*nz(80))[..., None], .3, .4)
if need('suri21'): save('suri21', np.array([84, 96, 100.])*(1+.02*nz(2)+.05*nz(60))[..., None], .35, .6)      # 向こうが暗い、すりガラス
if need('chichi21'): save('chichi21', np.array([186, 202, 206.])*(1+.03*nz(70))[..., None], .25, .4)      # 乳白の電灯
if need('shin21'): save('shin21', np.array([58, 128, 150.])*(1+.10*nz(5)+.10*nz(40))[..., None], .35, 2)      # 真鍮
if need('akab21'): save('akab21', np.array([38, 44, 118.])*(1+.10*nz(9)+.08*nz(50))[..., None], .6, 2)      # 防火用の赤いバケツの塗り
# ---------------- 道具：六章・八章の部品を写して使う
_k = open(f'{ROOT}/tools/stage6.py').read(); g6 = np.random.default_rng(66); exec(_k[_k.index('# ---------------- 道具'):_k.index('def cushion(')])
_e = open(f'{ROOT}/tools/stage8.py').read(); exec(_e[_e.index('def soft(g'):_e.index('def e8(g')])
KEYS6 = ('ki21', 'yuka21', 'yake21', 'koi21', 'kosi21', 'ten21', 'tsuku21', 'kabe21', 'koku21', 'mado21', 'suri21', 'chichi21', 'shin21', 'akab21', 'glow', 'yami', 'iron', 'shoji', 'straw', 'doma', 'zabu', 'plaster')
def B(g, c, s, m='ki21', al=None, rot=(0, 0, 0), b=0): g[m].append(bx(c, s, m, b, rot, 1.4, al if al is not None else int(np.argmax(s))))
def fl(g, x0, x1, y0, y1, z=0., m='yuka21', up=True): flat(g, m, x0, x1, y0, y1, z, up, 1.4)      # 板は奥へ向かって走る
def ten(g, x0, x1, y0, y1, HH, st=1.0): fl(g, x0, x1, y0, y1, HH, 'ten21', False); [B(g, ((x0+x1)/2, y, HH-.045), (x1-x0, .09, .09), al=0) for y in np.arange(y0+st/2, y1, st)]
def ax(x, y, side): return (lambda u, v, z: (x+v, y+u, z)) if side else (lambda u, v, z: (x+u, y+v, z)), (lambda a, b, c: (b, a, c)) if side else (lambda a, b, c: (a, b, c))
def kosi(g, x, y, w, side, z1, inn=1):      # 腰板と幅木と見切り。inn: 部屋の内の向き
    at, sz = ax(x, y, side); a, b = at(-w/2, 0, 0), at(w/2, 0, 0); r = random.random(); wall(g, 'kosi21', a[:2], b[:2], 0, z1, ((r, 0), (r+w/1.1, z1/1.1))); B(g, at(0, inn*.02, .07), sz(w, .05, .14), al=1 if side else 0); B(g, at(0, inn*.025, z1), sz(w, .07, .07), al=1 if side else 0)
def kabe(g, x, y, w, side, z0, z1): at, _ = ax(x, y, side); a, b = at(-w/2, 0, 0), at(w/2, 0, 0); u, v = random.random(), random.random(); wall(g, 'kabe21', a[:2], b[:2], z0, z1, ((u, v), (u+w/2.4, v+(z1-z0)/2.4)))
def sash(g, x, y, w, z0, z1, side, nx, nz, m='mado21', t=.045):      # 硝子戸一枚
    at, sz = ax(x, y, side); a, b = at(-w/2, 0, 0), at(w/2, 0, 0); r = random.random(); wall(g, m, a[:2], b[:2], z0, z1, ((r, .1), (r+w/2.6, .1+(z1-z0)/2.6))); d = 1 if side else 0
    [B(g, at(-w/2+w*i/nx, 0, (z0+z1)/2), sz(t*.62 if 0 < i < nx else t*1.5, .06, z1-z0), al=2) for i in range(nx+1)]; [B(g, at(0, 0, z0+(z1-z0)*j/nz), sz(w, .06, t*.62 if 0 < j < nz else t*1.5), al=d) for j in range(nz+1)]
def mado(g, x, y, w, side, HH, inn=1, m='mado21', zs=(.92, 2.18, 2.80), low=True):      # 一間の窓：腰板・引き違いの窓・欄間の窓・小壁
    at, sz = ax(x, y, side); z0, z1, z2 = zs; d = 1 if side else 0; low and kosi(g, x, y, w, side, z0-.05, inn); B(g, at(0, inn*.05, z0-.02), sz(w, .16, .06), al=d)
    for q in (-1, 1): p = at(q*w/4, q*.03, 0); sash(g, p[0], p[1], w/2-.02, z0+.02, z1-.03, side, 2, 3, m); p = at(q*w/4, 0, 0); sash(g, p[0], p[1], w/2-.02, z1+.06, z2, side, 2, 1, m)
    B(g, at(0, 0, z1+.015), sz(w, .12, .10), al=d); B(g, at(0, 0, z2+.05), sz(w, .12, .10), al=d); kabe(g, x, y, w, side, z2+.05, HH)
def to(g, x, y, w, h_, side, m='suri21'):      # 引き戸：上は硝子、下は板
    at, sz = ax(x, y, side); sash(g, x, y, w, .84, h_, side, 2, 3, m); a, b = at(-w/2, 0, 0), at(w/2, 0, 0); r = random.random(); wall(g, 'kosi21', a[:2], b[:2], .02, .80, ((r, 0), (r+w/1.1, .7))); [B(g, at(q*(w/2-.04), 0, .42), sz(.09, .07, .84), al=2) for q in (-1, 1)]; B(g, at(0, 0, .06), sz(w, .07, .12), al=1 if side else 0); [g['iron'].append(bx(at(w/2-.10, v*.04, 1.0), sz(.035, .01, .14), 'iron')) for v in (-1, 1)]
def hasira(g, x, y, HH, w=.17): B(g, (x, y, HH/2), (w, w, HH), al=2, b=.008)
def keta(g, x, y, w, side, zs, t=.13):
    at, sz = ax(x, y, side); [B(g, at(0, 0, z), sz(w, t, .11), al=1 if side else 0) for z in zs]
def den(lit):      # 鎖で吊った乳白の電灯。原点は、傘のいちばん下
    g = GG(); m = 'glow' if lit else 'chichi21'; g[m].append(lathe([(0, .001), (.004, .05), (.03, .095), (.08, .125), (.15, .165), (.19, .172), (.215, .160), (.23, .10)], 20, m, .5)); g['iron'] += [lathe([(.225, .105), (.25, .10), (.29, .055), (.34, .045), (.36, .001)], 12, 'iron', .4), tube([(0, 0, .35), (0, 0, .92)], .008, 'iron', 5)]; return g
bl('Den21', den(False)); bl('DenA21', den(True))
def denki(x, y, HH, lit=False, r=11, e=1.1): put('DenA21' if lit else 'Den21', x, y, HH-.92); lit and LIGHT.append((round(x, 2), round(y, 2), round(HH-1.05, 2), r, e))
# 机と椅子。蓋の開く小さな机。椅子は手前（-y）、黒板は奥
g = GG(); r = random.Random(5); B(g, (0, 0, .705), (.64, .44, .03), 'tsuku21', 0, b=.006); B(g, (0, .16, .725), (.60, .012, .012), 'ki21', 0); [B(g, (q*.285, 0, .625), (.025, .39, .13)) for q in (-1, 1)]; B(g, (0, .185, .625), (.57, .025, .13)); B(g, (0, 0, .565), (.57, .38, .015), 'ki21', 0); [B(g, (a*.275, b*.175, .35), (.045, .045, .70), al=2) for a in (-1, 1) for b in (-1, 1)]; [B(g, (a*.275, 0, .13), (.03, .32, .035), al=1) for a in (-1, 1)]; B(g, (0, .175, .13), (.52, .03, .035), al=0); bl('Tsuku21', g)
g = GG(); B(g, (0, 0, .40), (.37, .36, .028), 'tsuku21', 0, b=.006); [B(g, (a*.155, .14, .20), (.036, .036, .40), al=2) for a in (-1, 1)]; [B(g, (a*.155, -.165, .40), (.036, .036, .80), al=2, rot=(.05, 0, 0)) for a in (-1, 1)]; [B(g, (0, -.180+.02*k, z), (.31, .02, .085), 'tsuku21', 0) for k, z in enumerate((.735, .575))]; [B(g, (a*.155, -.01, .14), (.022, .30, .028), al=1) for a in (-1, 1)]; B(g, (0, .14, .20), (.29, .022, .028), al=0); bl('Isu21', g)
def seki(x, y, a=0., r=None, blk=True):
    j = r.gauss(0, 1.6) if r else 0; put('Tsuku21', x, y, 0, a+j); u, v = rot2((r.gauss(0, .03) if r else 0), -.42, a); put('Isu21', x+u, y+v, 0, a+j*1.5+(r.gauss(0, 4) if r else 0)); blk and solid((x, y, 0, a), (0, -.14, .4), (.64, .80, .8), 'Block')
# ---------------- 昇降口：左に下駄箱、右に霧の窓、奥が廊下へ
cx, cy = SG; W, D, HH = 11., 10., 3.35; g = GG(); random.seed(211); flat(g, 'doma', -W/2, W/2, -D/2, .4, 0, sc=2.4); fl(g, -W/2, W/2, .4, D/2, .0); B(g, (0, .4, .0), (W, .14, .05), al=0); ten(g, -W/2, W/2, -D/2, D/2, HH, 1.25)
for i in range(4):      # 右の窓
    y = -D/2+D*(i+.5)/4; mado(g, W/2, y, D/4-.16, True, HH, -1); hasira(g, W/2, -D/2+D*i/4, HH)
hasira(g, W/2, D/2, HH); keta(g, W/2, 0, D, True, (HH-.06,)); kosi(g, -W/2, 0, D, True, .95); kabe(g, -W/2, 0, D, True, .95, HH); [hasira(g, -W/2, y, HH) for y in np.linspace(-D/2, D/2, 5)]; keta(g, -W/2, 0, D, True, (HH-.06, 2.62))
for i in range(4): x = -3.3+i*2.2; sash(g, x, -D/2+.02+(i % 2)*.05, 2.16, .62, 2.42, False, 3, 3); a_ = random.random(); wall(g, 'kosi21', (x-1.08, -D/2+.02), (x+1.08, -D/2+.02), 0, .6, ((a_, 0), (a_+1.9, .55))); B(g, (x, -D/2+.03, .60), (2.16, .08, .08), al=0); sash(g, x, -D/2+.02, 2.16, 2.56, 3.0, False, 3, 1)      # 表の戸（硝子戸四枚。開かない）
for q in (-1, 1): kosi(g, q*4.95, -D/2, 1.1, False, .95); kabe(g, q*4.95, -D/2, 1.1, False, .95, HH); hasira(g, q*4.42, -D/2, HH)
keta(g, 0, -D/2, W, False, (2.49, 3.05, HH-.06)); kabe(g, 0, -D/2, 8.8, False, 3.05, HH); hasira(g, -W/2, -D/2, HH)
for x0, x1 in ((-5.5, -1.3), (1.3, 5.5)): kosi(g, (x0+x1)/2, D/2, x1-x0, False, .95, -1); kabe(g, (x0+x1)/2, D/2, x1-x0, False, .95, HH); hasira(g, x0 if x0 > 0 else x1, D/2, HH)      # 奥：廊下の口
kabe(g, 0, D/2, 2.6, False, 2.55, HH); keta(g, 0, D/2, W, False, (2.5, HH-.06)); fl(g, -1.3, 1.3, D/2, D/2+3.0); g['yami'] += [bx((0, D/2+3.0, 1.5), (2.6, .05, 3.), 'yami'), bx((0, D/2+1.5, 2.55), (2.6, 3., .05), 'yami')]; [kosi(g, q*1.3, D/2+1.5, 3., True, .95, -q) or kabe(g, q*1.3, D/2+1.5, 3., True, .95, 2.55) for q in (-1, 1)]
def getabako(nx=5, nz=6, hole=None, w=.44, h_=.335):      # 下駄箱：蓋の並び、名札の枠、小さなつまみ。向きは +y（手前）
    g = GG(); W_ = nx*w; H_ = nz*h_+.14; B(g, (0, 0, H_/2), (W_+.06, .36, H_), 'ki21', 2); B(g, (0, .02, H_+.02), (W_+.14, .46, .04), al=0, b=.006); B(g, (0, .02, .06), (W_+.10, .42, .12), al=0)
    for i in range(nx):
        for j in range(nz):
            x, z = -W_/2+(i+.5)*w, .14+(j+.5)*h_
            if (i, j) == hole: B(g, (x, .183, z), (w-.05, .012, h_-.05), 'yami'); [B(g, (x+q*(w/2-.02), .20, z), (.035, .05, h_)) for q in (-1, 1)]; [B(g, (x, .20, z+q*(h_/2-.02)), (w, .05, .035), al=0) for q in (-1, 1)]; g['ki21'].append(bx((x-w/2+.01, .20+.18, z), (.022, .36, h_-.05), 'ki21')); continue
            B(g, (x, .19, z), (w-.028, .028, h_-.028), 'kosi21', 2); B(g, (x, .208, z+.055), (.15, .010, .062), 'shin21', 0); B(g, (x, .2135, z+.055), (.13, .004, .044), 'shoji', 0); g['iron'].append(bx((x+w/2-.07, .215, z-.03), (.026, .03, .026), 'iron'))
    return g, W_, H_
g_, gw, gh = getabako(); bl('Geta21', g_); g_, _, _ = getabako(hole=(3, 3)); bl('GetaX21', g_)
for i in range(4): put('GetaX21' if i == 2 else 'Geta21', cx-W/2+.30, cy-3.55+i*2.32, .16, -90); 
B(g, (-W/2+.72, -.05, .08), (1.44, 9.5, .16), 'ki21', 1); flat(g, 'yuka21', -W/2, -W/2+1.44, -4.8, 4.7, .165, sc=1.4); solid((cx, cy, 0, 0), (-W/2+.72, -.05, -.92), (1.44, 9.5, 2.16), 'Floor'); solid((cx, cy, 0, 0), (-W/2+.30, -.05, 1.2), (.5, 9.5, 2.4), 'Block')
gs = GG(); [B(gs, (0, -.30+i*.12, .075), (1.75, .095, .022), 'tsuku21', 0) for i in range(6)]; [B(gs, (x, 0, .035), (.07, .68, .06), 'ki21', 1) for x in (-.7, 0, .7)]; bl('Suno21', gs); [put('Suno21', cx-W/2+1.88, cy-3.5+i*1.82, 0, 90+random.gauss(0, 1.2)) for i in range(4)]
gs = GG()      # 運動靴一足
for q in (-1, 1): soft(gs, (q*.065, 0, .018), (.092, .27, .036), 'plaster', .55); soft(gs, (q*.065, .055, .052), (.084, .15, .062), 'shoji', .8); soft(gs, (q*.065, -.085, .058), (.080, .10, .080), 'shoji', .75); B(gs, (q*.065, -.02, .078), (.05, .10, .004), 'yami', 1)
bl('Kutu21', gs); [put('Kutu21', cx+x, cy+y, z, a) for x, y, z, a in ((-3.0, -2.2, 0, 24), (-2.6, .9, 0, -40), (-2.9, 2.6, 0, 200), (-4.5, 1.8, .165, 95))]
gs = GG(); [gs['iron'].append(tube([(a*.40, b*.14, 0), (a*.40, b*.14, .72)], .012, 'iron', 6)) for a in (-1, 1) for b in (-1, 1)]; [gs['iron'].append(tube([(a*.40, -.14, z), (a*.40, .14, z)], .009, 'iron', 5)) for a in (-1, -.33, .33, 1) for z in (.14, .70)]; [gs['iron'].append(tube([(-.40, b*.14, z), (.40, b*.14, z)], .010, 'iron', 5)) for b in (-1, 1) for z in (.14, .70)]
def kasa(g, x, y, t, m): d = Vector((t, .04, 1)).normalized(); p = lambda s: tuple(Vector((x, y, .05))+d*s); g[m].append(tube([p(.10), p(.16), p(.50), p(.66)], [.006, .030, .036, .014], m, 9, .5)); g['ki21'].append(tube([p(.0), p(.10)], .006, 'ki21', 5)); q = p(.66); g['ki21'].append(tube([q, p(.86), (p(.90)[0]+.03, y+.05, p(.90)[2]+.015), (p(.86)[0]+.08, y+.05, p(.86)[2]), (p(.80)[0]+.085, y+.05, p(.80)[2])], .011, 'ki21', 6))
kasa(gs, -.22, 0, .10, 'yami'); kasa(gs, .12, .02, -.12, 'plaster'); bl('Kasa21', gs); put('Kasa21', cx+W/2-.38, cy+3.9, 0, 90); solid((cx+W/2-.38, cy+3.9, 0, 90), (0, 0, .4), (.9, .4, .8), 'Block')
[denki(cx+x, cy+y, HH, lit) for x, y, lit in ((1.4, -2.4, False), (1.4, 2.4, True))]; bl('Shoko21', g); put('Shoko21', cx, cy, 0); shell(cx, cy, W, D, HH)
# ---------------- 教室「ない席」：奥に黒板、左に霧の窓、右は廊下の側。床は日に焼け、一か所だけ色が濃い
cx, cy = KS; W, D, HH = 9.8, 10.6, 3.35; g = GG(); random.seed(212); fl(g, -W/2, W/2, -D/2, D/2, 0, 'yake21'); ten(g, -W/2, W/2, -D/2, D/2, HH, .95)
for i in range(4): y = -D/2+D*(i+.5)/4; mado(g, -W/2, y, D/4-.17, True, HH, 1); hasira(g, -W/2, -D/2+D*i/4, HH, .2)
hasira(g, -W/2, D/2, HH, .2); hasira(g, W/2, D/2, HH, .2); keta(g, -W/2, 0, D, True, (HH-.06,))
for y, k in ((-D/2+1.05, 1), (-1.35, 0), (1.35, 0), (D/2-1.05, 1)):      # 廊下の側：前と後ろの戸、間はすりガラスの窓
    w = 1.9 if k else 2.5
    if k: [to(g, W/2+(q > 0)*.05-.02, y+q*w/4, w/2+.02, 2.18, True) for q in (-1, 1)]; [sash(g, W/2, y+q*w/4, w/2-.02, 2.32, 2.80, True, 2, 1, 'suri21') for q in (-1, 1)]; keta(g, W/2, y, w, True, (2.25, 2.86)); kabe(g, W/2, y, w, True, 2.85, HH)
    else: mado(g, W/2, y, w, True, HH, -1, 'suri21')
[hasira(g, W/2, y, HH, .16) for y in (-D/2, -D/2+2.05, -2.68, 0, 2.68, D/2-2.05)]; [(kosi(g, W/2, q*2.92, .42, True, .87, -1), kabe(g, W/2, q*2.92, .42, True, .87, HH)) for q in (-1, 1)]; keta(g, W/2, 0, D, True, (HH-.06,))
for q in (-1, 1): kosi(g, 0, q*D/2, W, False, .95, -q); kabe(g, 0, q*D/2, W, False, .95, HH); keta(g, 0, q*D/2-q*.02, W, False, (HH-.06, 2.62)); [hasira(g, x, q*D/2-q*.01, HH, .13) for x in (-2.75, 2.75)]
Y = D/2-.05; flat(g, 'yuka21', -2.9, 2.9, D/2-1.35, D/2, .20, sc=1.4); B(g, (0, D/2-1.35, .10), (5.8, .05, .20), al=0); [B(g, (q*2.9, D/2-.68, .10), (.05, 1.36, .20), al=1) for q in (-1, 1)]; solid((cx, cy, 0, 0), (0, D/2-.68, -.9), (5.8, 1.36, 2.2), 'Floor')      # 教壇
wall(g, 'koku21', (-2.45, Y), (2.45, Y), 1.06, 2.46, ((.05, .1), (1.75, .6))); [B(g, (0, Y-.01, z), (5.02, .07, .08), al=0, b=.006) for z in (1.04, 2.48)]; [B(g, (q*2.47, Y-.01, 1.76), (.08, .07, 1.5), al=2, b=.006) for q in (-1, 1)]; B(g, (0, Y-.07, 1.0), (4.9, .13, .025), al=0); [B(g, (x, Y-.08, 1.02), (.07, .012, .012), 'chichi21', 0, (0, 0, a)) for x, a in ((-1.3, .2), (-1.18, -.3), (.4, .1))]; [B(g, (x, Y-.08, 1.035), (.15, .06, .045), 'kosi21', 0) for x in (1.5, 1.72)]
def tokei(g, x, y, z, R=.27):      # 丸い柱時計。字は無い。二時前で止まっている
    for m, pr in (('ki21', [(0, R), (.05, R), (.075, R*.93), (.075, R*.84), (.05, R*.82)]), ('chichi21', [(.053, R*.83), (.054, .001)])): o = lathe(pr, 28, m, .5); o.rotation_euler = (math.pi/2, 0, 0); o.location = (x, y, z); bpy.context.view_layer.update(); g[m].append(o)
    for a, L_, w in ((-.95, .11, .018), (.42, .17, .012)): B(g, (x+math.sin(a)*L_/2, y-.060, z+math.cos(a)*L_/2), (w, .006, L_), 'yami', 2, (0, a, 0))
    for k in range(12): a = k*math.pi/6; B(g, (x+math.sin(a)*R*.70, y-.057, z+math.cos(a)*R*.70), (.010, .004, .032 if k % 3 else .05), 'yami', 2, (0, a, 0))
tokei(g, 0, D/2-.02, 2.88, .25)
B(g, (0, D/2-1.0, .70), (1.15, .52, 1.0), 'kosi21', 2); B(g, (0, D/2-1.02, 1.22), (1.30, .66, .05), al=0, b=.008); [B(g, (q*.56, D/2-1.27, .70), (.06, .04, 1.0), al=2) for q in (-1, 0, 1)]; B(g, (.18, D/2-1.05, 1.265), (.30, .22, .035), 'yami', 0, (0, 0, .15)); solid((cx, cy, 0, 0), (0, D/2-1.0, .6), (1.3, .7, 1.2), 'Block')      # 教卓と出席簿
B(g, (-3.85, D/2-.30, .70), (1.5, .46, 1.40), 'kosi21', 2); B(g, (-3.85, D/2-.32, 1.42), (1.6, .54, .05), al=0, b=.008); [B(g, (-3.85+q*.37, D/2-.54, .72), (.68, .02, 1.22), 'ki21', 2) for q in (-1, 1)]; [g['iron'].append(bx((-3.85+q*.07, D/2-.56, .80), (.025, .03, .025), 'iron')) for q in (-1, 1)]; solid((cx, cy, 0, 0), (-3.85, D/2-.32, .7), (1.6, .54, 1.4), 'Block')
XS, YS = (-3.35, -1.70, 0., 1.70, 3.35), (2.35, .75, -.85, -2.45); NAI = (cx+XS[1], cy+YS[2]); r = random.Random(33)
for i, x in enumerate(XS):
    for j, y in enumerate(YS):
        if (i, j) == (1, 2): flat(g, 'koi21', x-.36, x+.36, y-.62, y+.26, .006, sc=1.4); continue
        seki(cx+x, cy+y, 0, r)
        if (i+j) % 2 == 0: flat(g, 'koi21', x-.30, x+.30, y-.20, y+.20, .005, sc=1.4)      # 机の下も、日が当たらない
[denki(cx+x, cy+y, HH, (x, y) == (0, 1.9)) for x in (-2.9, 0, 2.9) for y in (-2.4, 1.9)]; bl('Kyosi21', g); put('Kyosi21', cx, cy, 0); shell(cx, cy, W, D, HH)
# ---------------- 廊下：左に霧の窓、右に教室の戸。同じ一間（4 m）を九つ並べる
cx, cy = RK; R, L_, HH, N = 2.1, 4.0, 3.2, 9; random.seed(213)
def rou(k):
    g = GG(); fl(g, -R, R, -L_/2, L_/2); ten(g, -R, R, -L_/2, L_/2, HH, .8)
    for q in (-1, 1): mado(g, -R, q*L_/4, L_/2-.15, True, HH, 1); hasira(g, -R, -L_/2+(q > 0)*L_/2, HH, .16)
    if k == 0: [to(g, R-(q > 0)*.05, -1.0+q*.5, 1.02, 2.12, True) for q in (-1, 1)]; [sash(g, R, -1.0+q*.5, .96, 2.26, 2.78, True, 2, 1, 'suri21') for q in (-1, 1)]; keta(g, R, -1.0, 2.0, True, (2.19, 2.84)); kabe(g, R, -1.0, 2.0, True, 2.84, HH); mado(g, R, 1.0, 1.85, True, HH, -1, 'suri21')
    else: kosi(g, R, 0, L_, True, .95, -1); kabe(g, R, 0, L_, True, .95, HH); B(g, (R-.03, -.9, 1.75), (.03, 1.2, .10), al=1); [g['iron'].append(tube([(R-.04, -.9+u, 1.76), (R-.13, -.9+u, 1.73), (R-.14, -.9+u, 1.79)], .009, 'iron', 5)) for u in (-.5, -.25, 0, .25, .5)]
    [hasira(g, R, y, HH, .16) for y in (-L_/2, 0)]; keta(g, -R, 0, L_, True, (HH-.06,)); keta(g, R, 0, L_, True, (HH-.06,)); return g
bl('RouA21', rou(0)); bl('RouB21', rou(1))
for i in range(N): y = cy+(i-(N-1)/2)*L_; put('RouB21' if i in (2, 5) else 'RouA21', cx, y, 0); denki(cx, y, HH, i in (1, 4, 7), 12, 1.1)
g = GG()
for q in (-1, 1): kosi(g, 0, q*N*L_/2, 2*R, False, .95, -q); kabe(g, 0, q*N*L_/2, 2*R, False, .95, HH); [to(g, s_*.5, q*(N*L_/2-.04), 1.02, 2.12, False) for s_ in (-1, 1)]; [hasira(g, s_*1.05, q*(N*L_/2-.03), 2.3, .12) for s_ in (-1, 1)]; keta(g, 0, q*(N*L_/2-.03), 2.2, False, (2.19,))
bl('RouZ21', g); put('RouZ21', cx, cy, 0); shell(cx, cy, 2*R, N*L_, HH)
gs = GG(); gs['akab21'].append(lathe([(0, .001), (.004, .10), (.02, .105), (.24, .145), (.25, .152), (.245, .138), (.03, .098), (.028, .001)], 18, 'akab21', .5)); gs['iron'].append(tube([(.146*math.cos(t), 0, .24+.17*math.sin(t)) for t in np.linspace(0, math.pi, 13)], .006, 'iron', 5)); bl('Bake21', gs)
for i in (2, 5): y = cy+(i-(N-1)/2)*L_; put('Bake21', cx+R-.19, y+1.0, .98, 90); put('Bake21', cx+R-.19, y+1.42, .98, 90)
HAMI = (cx+1.35, cy-9.4); solid((*HAMI, 0, 0), (0, -.14, .4), (.64, .8, .8), 'Block')      # 廊下に出された、陽子の机
put('Tsuku21', *HAMI, 0, 4); put('Isu21', HAMI[0]+.02, HAMI[1]-.44, 0, -7)
EXTRA = ['nai = { '+f'{NAI[0]:.2f}, {NAI[1]:.2f}'+' }, hami = { '+f'{HAMI[0]:.2f}, {HAMI[1]:.2f}'+' },']
PT.update(start=(1.0, SG[1]-3.4), kyosi=(3.6, KS[1]-4.2), rouka=(0, RK[1]-16.6))
FAR0 = (0, 0, -300)
VIEWS = dict(shoko=((3.6, SG[1]-4.4, 1.65), (-3.2, SG[1]+2.4, 1.25), 22, (0, SG[1]+1.6, 0)), shoko2=((-2.6, SG[1]+4.2, 1.65), (3.2, SG[1]-2.6, 1.3), 22, FAR0), kyosi=((2.6, KS[1]-5.0, 1.65), (-.7, KS[1]+3, 1.15), 22, (.8, KS[1]+3.2, 0)), kyosi2=((-3.6, KS[1]+3.9, 1.7), (3.0, KS[1]-3, 1.0), 22, FAR0), nai=((.6, KS[1]-3.6, 1.7), (NAI[0], NAI[1], .1), 28, FAR0), rouka=((-.3, RK[1]-17.2, 1.6), (.15, RK[1]+8, 1.2), 22, (0, RK[1]-9, 0)), rouka2=((-1.2, RK[1]-12.6, 1.5), (1.6, RK[1]-8.2, 1.0), 26, FAR0))
