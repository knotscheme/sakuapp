# 陽子編一章　席のない教室。昇降口 → 教室 → 廊下 →（写真室 → 放送室 → 講堂 → 祠と家）。部屋どうしは離れていて、画面が暗転してつなぐ
# 見本は art/raw の key_y1_shokoguchi（昇降口・廊下）・_kyoshitsu・_shashin（写真室・放送室）・_kodo・_hokora_ie。章の並びとは別の 21 番
H = [(-260, 0), (300, 0)]
SG, KS, RK, SH, HO, KD = (0, -150), (0, -118), (0, -78), (0, -44), (0, -26), (0, -190)
CLEAR = [(0, -150, 4.6), (0, -118, 4.9), (0, -78, 2.0), (0, -44, 3.4), (0, -26, 3.2), (0, -190, 8.6), (0, 58, 3), (-3, 88, 3), (0, 142, 6)]
CORR = [(0, -154, 0, -146, 5.2), (0, -122.6, 0, -113.6, 4.6), (0, -96, 0, -60, 2.0), (0, -198, 0, -182, 8.6), (0, 40, 0, 110, 2.6)]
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
ita21('tsuku21', (60, 84, 112), 27, 3, .7, .4)
if need('ki21'): save('ki21', np.array([30, 41, 55.])*(1+.16*(nz(1.1, 50)*.6+nz(4, 160)*.6)+.07*nz(40))[..., None], .75, 5)
if need('koku21'): save('koku21', np.array([54, 66, 46.])*(1+.05*nz(3)+.05*nz(50))[..., None]+np.clip(nz(70, 26)*.6+nz(9, 5)*.4, 0, 2)[..., None]*np.array([15, 16, 14.]), .85, 1.2)
if need('mado21'):      # 霧で何も見えない窓。うっすら木の影
    y_, x_ = np.mgrid[0:S, 0:S]/S; tr = np.clip(nz(26, 60)*.6+nz(9)*.3-.5, 0, 1)*np.clip((y_-.35)*2, 0, 1); save('mado21', np.array([196, 206, 208.])*(1-.16*y_)[..., None]*(1-.10*tr)[..., None]*(1+.008*nz(3)+.02*nz(80))[..., None], .3, .4)
if need('suri21'): save('suri21', np.array([84, 96, 100.])*(1+.02*nz(2)+.05*nz(60))[..., None], .35, .6)      # 向こうが暗い、すりガラス
if need('chichi21'): save('chichi21', np.array([186, 202, 206.])*(1+.03*nz(70))[..., None], .25, .4)      # 乳白の電灯
if need('shin21'): save('shin21', np.array([50, 92, 112.])*(1+.10*nz(5)+.10*nz(40))[..., None], .35, 2)      # 真鍮
if need('akab21'): save('akab21', np.array([44, 62, 176.])*(1+.012*nz(4)+.02*nz(120))[..., None], .45, .6)      # 防火用の赤いバケツの塗り
if need('maku21'): save('maku21', np.array([30, 26, 74.])*(1+.10*nz(1.2, 30)+.08*nz(50))[..., None], .95, 3)      # 幕のえんじ
if need('mel21'): save('mel21', np.array([92, 104, 98.])*(1+.05*nz(4)+.06*nz(50))[..., None], .5, 1.5)      # 機械の、灰緑の塗り
if need('ana21'):      # 音を吸う、穴の並んだ板
    y_, x_ = np.mgrid[0:S, 0:S]; d_ = np.hypot(x_ % 32-16, y_ % 32-16); save('ana21', cv2.imread(f'{OUT}/kabe21_color.jpg').astype(np.float32)*np.array([.92, .97, 1.])*(1-.72*np.clip((5-d_)/2, 0, 1))[..., None], .95, 5)
# ---------------- 道具：六章・八章の部品を写して使う
_k = open(f'{ROOT}/tools/stage6.py').read(); g6 = np.random.default_rng(66); exec(_k[_k.index('# ---------------- 道具'):_k.index('def cushion(')])
_e = open(f'{ROOT}/tools/stage8.py').read(); exec(_e[_e.index('def soft(g'):_e.index('def e8(g')])
KEYS6 = ('ki21', 'yuka21', 'yake21', 'koi21', 'kosi21', 'ten21', 'tsuku21', 'kabe21', 'koku21', 'mado21', 'suri21', 'chichi21', 'shin21', 'akab21', 'maku21', 'ana21', 'mel21', 'glow', 'yami', 'iron', 'shoji', 'straw', 'doma', 'zabu', 'plaster')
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
def getabako(nx=6, nz=6, hole=None, w=.365, h_=.365):      # 下駄箱：蓋の並び、名札の枠、小さなつまみ。向きは +y（手前）
    g = GG(); W_ = nx*w; H_ = nz*h_+.14; B(g, (0, 0, H_/2), (W_+.06, .36, H_), 'ki21', 2); B(g, (0, .02, H_+.02), (W_+.14, .46, .04), al=0, b=.006); B(g, (0, .02, .06), (W_+.10, .42, .12), al=0)
    for i in range(nx):
        for j in range(nz):
            x, z = -W_/2+(i+.5)*w, .14+(j+.5)*h_
            if (i, j) == hole: B(g, (x, .183, z), (w-.05, .012, h_-.05), 'yami'); [B(g, (x+q*(w/2-.02), .20, z), (.035, .05, h_)) for q in (-1, 1)]; [B(g, (x, .20, z+q*(h_/2-.02)), (w, .05, .035), al=0) for q in (-1, 1)]; g['ki21'].append(bx((x-w/2+.01, .20+.18, z), (.022, .36, h_-.05), 'ki21')); continue
            B(g, (x, .19, z), (w-.028, .028, h_-.028), 'kosi21', 2); B(g, (x, .208, z+.055), (.10, .010, .050), 'shin21', 0); B(g, (x, .2135, z+.055), (.084, .004, .034), 'shoji', 0); g['iron'].append(bx((x+w/2-.07, .215, z-.03), (.026, .03, .026), 'iron'))
    return g, W_, H_
g_, gw, gh = getabako(); bl('Geta21', g_); g_, _, _ = getabako(hole=(3, 2)); bl('GetaX21', g_)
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
# ---------------- 写真室「写っていない人」：左に現像の机、奥に白い幕、天井に紐で吊った写真
def maku(g, m, x0, x1, y, z0, z1, n=9, amp=.07, tie=0., seed=1, side=False):      # 襞のある幕。tie: 片側へ寄せて束ねる（+ は x1 側）
    r = random.Random(seed); nu, nv = n*6, 9; V = []; ph = r.uniform(0, 6)
    for j in range(nv+1):
        v = j/nv; z = z0+(z1-z0)*v; pull = abs(tie)*math.exp(-((v-.32)/.24)**2)
        for i in range(nu+1): u = i/nu; k = (u+(1-u)*pull) if tie > 0 else u*(1-pull); xx = x0+(x1-x0)*k; dd = amp*(1.05-.35*v)*math.sin(u*n*6.283+ph+.4*math.sin(u*9)); V.append((y+dd, xx, z) if side else (xx, y+dd, z))
    F = [(j*(nu+1)+i, j*(nu+1)+i+1, (j+1)*(nu+1)+i+1, (j+1)*(nu+1)+i) for j in range(nv) for i in range(nu)]; o = mesh('mk', V+V, F+[tuple(q+len(V) for q in f[::-1]) for f in F], mat=M(m)); [setattr(q, 'use_smooth', True) for q in o.data.polygons]; o.data.uv_layers.new(); w_ = abs(x1-x0); uvs(o, lambda u, v, c, q: ((c.y if side else c.x)/1.1, c.z/1.1)); g[m].append(o)
def heya(g, W, D, HH, wins, dr, kabe_='kabe21', mm='mado21'):      # 小さな部屋：床・天井・四方の壁。wins: 窓の一間（左の壁の y）、手前に引き戸
    fl(g, -W/2, W/2, -D/2, D/2); ten(g, -W/2, W/2, -D/2, D/2, HH, .9)
    for q in (-1, 1):
        kosi(g, q*W/2, 0, D, True, .87, -q)
        for a, b in (([(-D/2, D/2)]) if q > 0 else [(p, r_) for p, r_ in zip([-D/2]+[y+w/2 for y, w in wins], [y-w/2 for y, w in wins]+[D/2]) if r_-p > .02]): wall(g, kabe_, (q*W/2, a), (q*W/2, b), .87, HH, ((a/2, .87/2), (b/2, HH/2)))
        [hasira(g, q*W/2, y, HH, .15) for y in np.linspace(-D/2, D/2, 4)]; keta(g, q*W/2, 0, D, True, (HH-.06, 2.30))
        if q > 0: kosi(g, 0, D/2, W, False, .87, -1); wall(g, kabe_, (-W/2, D/2), (W/2, D/2), .87, HH, ((0, .87/2), (W/2, HH/2))); keta(g, 0, D/2-.02, W, False, (HH-.06, 2.30)); [hasira(g, x, D/2-.01, HH, .13) for x in np.linspace(-W/2, W/2, 4)[1:3]]
        else:
            for a, b in ((-W/2, dr-1.02), (dr+1.02, W/2)): kosi(g, (a+b)/2, -D/2, b-a, False, .87); wall(g, kabe_, (a, -D/2), (b, -D/2), .87, HH, ((a/2, .43), (b/2, HH/2)))
            wall(g, kabe_, (dr-1.02, -D/2), (dr+1.02, -D/2), 2.28, HH, ((0, 1.1), (1, HH/2))); [to(g, dr+s_*.5, -D/2+(s_ > 0)*.05, 1.02, 2.18, False) for s_ in (-1, 1)]; [hasira(g, dr+s_*1.07, -D/2, HH, .13) for s_ in (-1, 1)]; keta(g, 0, -D/2+.02, W, False, (2.25, HH-.06))
    for y, w in wins: B(g, (-W/2+.05, y, .90), (.16, w, .06), al=1); [sash(g, -W/2+s_*.02, y+s_*w/4, w/2-.02, .94, 2.22, True, 2, 3, mm) for s_ in (-1, 1)]; wall(g, kabe_, (-W/2, y-w/2), (-W/2, y+w/2), 2.25, HH, ((y/2, 1.1), (y/2+w/2, HH/2))); [hasira(g, -W/2, y+s_*w/2, 2.3, .11) for s_ in (-1, 1)]
def dai(g, x, y, w, d, h_=.80, m='tsuku21', yaw=0):      # 作業の机
    P = lambda u, v, z: (x+rot2(u, v, yaw)[0], y+rot2(u, v, yaw)[1], z); a = math.radians(yaw); B(g, P(0, 0, h_), (w, d, .055), m, 0 if w > d else 1, (0, 0, a), .008); [B(g, P(p*(w/2-.07), q*(d/2-.07), h_/2), (.075, .075, h_), al=2, rot=(0, 0, a)) for p in (-1, 1) for q in (-1, 1)]; [B(g, P(0, q*(d/2-.07), h_-.09), (w-.1, .03, .12), al=0, rot=(0, 0, a)) for q in (-1, 1)]; [B(g, P(p*(w/2-.07), 0, .20), (.05, d-.12, .06), al=1, rot=(0, 0, a)) for p in (-1, 1)]; B(g, P(0, 0, .20), (w-.12, .06, .05), al=0, rot=(0, 0, a))
def bin_(g, x, y, z, r, h_, m): g[m].append(lathe([(z, .001), (z+.001, r*.94), (z+.02*h_/.2, r), (z+h_*.66, r), (z+h_*.80, r*.42), (z+h_*.93, r*.42), (z+h_*.94, r*.50), (z+h_, r*.48), (z+h_+.001, .001)], 14, m, .4, (x, y)))
def shaki():      # 三脚の写真機。蛇腹と真鍮の輪。この後「影法師」が起き上がる
    g = GG(); z = 1.38; B(g, (0, .02, z-.17), (.34, .46, .03), 'tsuku21', 1, b=.004)
    for y, w in ((.20, .34), (-.16, .26)): [B(g, (0, y, z+q*(w/2-.015)), (w, .05, .03), 'tsuku21', 0) for q in (-1, 1)]; [B(g, (q*(w/2-.015), y, z), (.03, .05, w), 'tsuku21', 2) for q in (-1, 1)]
    B(g, (0, .235, z), (.30, .02, .30), 'yami', 0); B(g, (0, -.17, z), (.22, .02, .22), 'tsuku21', 0); n = 9
    for i in range(n): a, b = .175-.31*i/n, .175-.31*(i+1)/n; w0 = .29-.09*i/n; g['yami'].append(sweep('jb', [[(p*w_/2, y_, z+q*w_/2) for p, q in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y_, w_ in ((a, w0-.03), ((a+b)/2, w0), (b, w0-.035))], M('yami'), cap=True)); uvs(g['yami'][-1], lambda u, v, c, q: (u, v))
    for m, pr in (('shin21', [(0, .085), (.02, .085), (.02, .062), (.07, .062), (.075, .056), (.075, .048)]), ('mado21', [(.066, .050), (.074, .030), (.077, .001)])): o = lathe(pr, 20, m, .4); o.rotation_euler = (math.pi/2, 0, 0); o.location = (0, -.18, z); bpy.context.view_layer.update(); g[m].append(o)
    g['shin21'] += [lathe([(z-.24, .06), (z-.185, .075), (z-.184, .001)], 12, 'shin21', .4)]
    for k in range(3): a = 1.571+k*2.094; p = lambda t: (math.cos(a)*(.05+.52*t), math.sin(a)*(.05+.52*t), (z-.22)*(1-t)); u = Vector((-math.sin(a), math.cos(a), 0))*.022; [g['tsuku21'].append(tube([tuple(Vector(p(0))+u*q), tuple(Vector(p(.55))+u*q)], .014, 'tsuku21', 6)) for q in (-1, 1)]; g['tsuku21'].append(tube([p(.45), p(.96)], .015, 'tsuku21', 6)); g['shin21'] += [tube([p(.52), p(.57)], .034, 'shin21', 8), tube([p(.95), p(1.0)], [.018, .004], 'shin21', 6)]
    return g
bl('Shaki21', shaki())
cx, cy = SH; W, D, HH = 7.2, 7.4, 3.0; g = GG(); random.seed(214); r = random.Random(214); heya(g, W, D, HH, [], 1.2)
maku(g, 'yami', .3, 3.0, -W/2+.12, .75, 2.55, 9, .05, 0, 3, True); g['iron'].append(tube([(-W/2+.12, .1, 2.56), (-W/2+.12, 3.2, 2.56)], .014, 'iron', 6))      # 窓を塞ぐ黒い布
maku(g, 'chichi21', -1.5, 2.3, D/2-.42, .03, 2.45, 5, .045, 0, 4); g['iron'] += [tube([(x, D/2-.42, 0), (x, D/2-.42, 2.5)], .016, 'iron', 6) for x in (-1.6, 2.4)]+[tube([(-1.65, D/2-.42, 2.47), (2.45, D/2-.42, 2.47)], .013, 'iron', 6)]; flat(g, 'chichi21', -1.45, 2.25, D/2-1.5, D/2-.42, .012, sc=2)
dai(g, -W/2+.62, -.55, .95, 3.1); X = -W/2+.62      # 現像の机：引き伸ばし機、皿、瓶
B(g, (X-.05, .10, .85), (.56, .60, .05), 'tsuku21', 0, b=.005); g['iron'].append(tube([(X-.27, .25, .85), (X-.27, .25, 1.92)], .028, 'iron', 8)); B(g, (X-.15, .24, 1.42), (.30, .10, .10), 'iron', 0); g['akab21'].append(lathe([(1.40, .075), (1.44, .13), (1.62, .125), (1.72, .075), (1.80, .035), (1.81, .001)], 18, 'akab21', .5, (X, .22))); g['iron'].append(lathe([(1.20, .001), (1.201, .045), (1.30, .05), (1.40, .09)], 14, 'iron', .4, (X, .22))); B(g, (X, .08, .88), (.30, .24, .006), 'shoji', 0, (0, 0, .1))
for y, m in ((-1.62, 'chichi21'), (-1.02, 'mel21')): B(g, (X, y, .845), (.56, .42, .016), m, 0); [B(g, (X+q*.28, y, .875), (.02, .44, .07), m, 1) for q in (-1, 1)]; [B(g, (X, y+q*.21, .875), (.56, .02, .07), m, 0) for q in (-1, 1)]; B(g, (X, y, .862), (.52, .38, .004), 'yami', 0)
[bin_(g, X+r.uniform(-.3, .25), .62+i*.17, .83, .045, .20, ('koi21', 'mel21', 'koi21')[i % 3]) for i in range(3)]; [bin_(g, X+.0+r.uniform(-.2, .2), -.9+i*.36, .0, .10, .36, ('mel21', 'koi21')[i % 2]) for i in range(4)]; B(g, (X, .55, .20), (.62, .5, .38), 'kosi21', 2)
B(g, (-W/2+.14, -2.6, 1.55), (.26, 1.0, .035), al=1); [bin_(g, -W/2+.15, -2.95+i*.2, 1.57, .05, .22, ('koi21', 'mel21')[i % 2]) for i in range(4)]
def tana(g, x, y, w, d, hs, m='ki21'): [B(g, (x, y, z), (w, d, .035), m, 0 if w > d else 1) for z in hs]; [B(g, (x+(p*(w/2-.02) if w > d else 0), y+(0 if w > d else p*(d/2-.02)), hs[-1]/2), (.04, d, hs[-1]) if w > d else (w, .04, hs[-1]), m, 2) for p in (-1, 1)]
tana(g, -2.55, D/2-.28, 1.3, .42, (.08, .48, .90)); [bin_(g, -3.0+i*.22, D/2-.28, z, .075, .17, ('mel21', 'koi21', 'iron')[(i+k) % 3]) for k, z in enumerate((.10, .50, .92)) for i in range(5) if r.random() < .8]
SHASIN = []      # 紐と洗濯ばさみで吊った写真。どれも灰色で、何も写っていない
for (x0, y0, z0), (x1, y1, z1), n in (((-W/2, -1.6, 2.46), (W/2, -.4, 2.52), 6), ((-W/2, 1.5, 2.36), (W/2, 1.9, 2.42), 7)):
    P = lambda t: (x0+(x1-x0)*t, y0+(y1-y0)*t, z0+(z1-z0)*t-.18*math.sin(math.pi*t)); g['iron'].append(tube([P(t) for t in np.linspace(0, 1, 13)], .004, 'iron', 4))
    for i in range(n): x, y, z = P((i+.6+r.uniform(-.15, .15))/n); w = r.choice((.20, .24, .28)); a = r.gauss(.1, .25); t = r.gauss(0, .05); B(g, (x, y, z-.03-w*.65), (w, .004, w*1.3), 'chichi21', 2, (r.gauss(0, .08), t, a)); B(g, (x, y, z-.03-w*.62), (w-.03, .007, w*1.12), 'suri21', 2, (0, t, a)); B(g, (x, y, z-.015), (.014, .02, .07), 'tsuku21', 2, (0, t, a))
bl('Shasin21', g); put('Shasin21', cx, cy, 0); put('Shaki21', cx+1.55, cy+.5, 0, 200); shell(cx, cy, W, D, HH); solid((cx, cy, 0, 0), (X, -.55, .5), (1., 3.1, 1.), 'Block'); solid((cx+1.55, cy+.5, 0, 0), (0, 0, .8), (.7, .7, 1.6), 'Block'); denki(cx+.5, cy+1.6, HH, True, 10, 1.2); LIGHT.append((round(cx-W/2+1.0, 2), round(cy+.1, 2), 1.75, 8, 1.5, 2))      # 暗室の赤い灯り
KAO = (cx+.4, cy+D/2-.62)      # 集合写真の仕掛けは、奥の白い幕に映す
# ---------------- 放送室「下校の鐘」：左に窓と放送の机、奥に鐘と時間割
cx, cy = HO; W, D, HH = 7.0, 6.8, 3.0; g = GG(); random.seed(215); r = random.Random(215); heya(g, W, D, HH, [(.9, 2.5)], 1.2, 'ana21')
X = -W/2+.75; dai(g, X, .85, 1.05, 2.7); [B(g, (X+.50, .85+q*.62, .70), (.04, .56, .15), 'kosi21', 1) for q in (-1, 1)]; [g['shin21'].append(bx((X+.53, .85+q*.62, .70), (.03, .10, .02), 'shin21')) for q in (-1, 1)]
B(g, (X-.12, .10, 1.02), (.42, .82, .36), 'mel21', 1, b=.012); B(g, (X-.12, .10, 1.21), (.36, .74, .03), 'iron', 1)      # 増幅器：つまみと、小さな灯り
def mawari(g, m, pr, at, ax_='x', n=14): o = lathe(pr, n, m, .3); o.rotation_euler = (0, math.pi/2, 0) if ax_ == 'x' else (math.pi/2, 0, 0); o.location = at; bpy.context.view_layer.update(); g[m].append(o)
[mawari(g, 'yami', [(0, .034), (.025, .030), (.026, .001)], (X+.09, -.20+i*.15, .93)) for i in range(5)]; [mawari(g, 'chichi21', [(0, .055), (.008, .052), (.009, .001)], (X+.09, -.13+i*.24, 1.09), n=18) for i in range(2)]; [mawari(g, 'glow', [(0, .012), (.008, .001)], (X+.09, .30+i*.07, 1.10), n=8) for i in range(2)]
B(g, (X-.05, 1.55, .90), (.44, .48, .13), 'tsuku21', 1, b=.01); g['yami'].append(lathe([(.966, .001), (.967, .19), (.978, .19), (.979, .001)], 28, 'yami', .4, (X-.05, 1.55))); g['akab21'].append(lathe([(.9795, .055), (.980, .001)], 16, 'akab21', .4, (X-.05, 1.55))); g['mel21'].append(tube([(X+.10, 1.74, .97), (X+.10, 1.74, 1.02), (X+.06, 1.62, 1.005)], .008, 'mel21', 6))      # レコードの皿
g['iron'].append(lathe([(.83, .10), (.845, .10), (.865, .03), (.866, .001)], 18, 'iron', .4, (X+.32, 1.02))); g['mel21'].append(tube([(X+.32, 1.02, .86), (X+.32, 1.02, 1.12), (X+.35, 1.0, 1.17)], .010, 'mel21', 7)); g['mel21'].append(tube([(X+.33, 1.01, 1.15), (X+.40, .97, 1.22), (X+.43, .955, 1.245)], [.030, .040, .024], 'mel21', 12))      # マイク
g['tsuku21'].append(lathe([(.50, .001), (.501, .18), (.535, .185), (.536, .001)], 20, 'tsuku21', .5, (X+1.25, .55))); [g['ki21'].append(tube([(X+1.25+a*.10, .55+b*.10, .50), (X+1.25+a*.16, .55+b*.16, 0)], .018, 'ki21', 6)) for a in (-1, 1) for b in (-1, 1)]
KANE = (cx+.55, cy+D/2-.05); mawari(g, 'shin21', [(.10, .001), (.10, .05), (.16, .05), (.13, .20), (.17, .24), (.21, .20), (.24, .10), (.25, .001)], (.55, D/2, 2.42), 'y', 24); B(g, (.55, D/2-.05, 2.42), (.20, .10, .34), 'ki21', 2); g['straw'].append(tube([(.55, D/2-.26, 2.22), (.56, D/2-.24, 1.5)], .010, 'straw', 5)); g['zabu'].append(lathe([(1.38, .001), (1.39, .03), (1.48, .022), (1.50, .012)], 8, 'zabu', .3, (.56, D/2-.24)))
B(g, (-.65, D/2-.035, 1.66), (.60, .012, .84), 'shoji', 2); B(g, (-.65, D/2-.045, 1.84), (.54, .010, .36), 'suri21', 0); [B(g, (-.65, D/2-.045, 1.30+i*.072), (.52, .004, .004), 'yami', 0) for i in range(5)]; [B(g, (-.65-.26+i*.0866, D/2-.045, 1.444), (.004, .004, .29), 'yami', 2) for i in range(7)]      # 暦（字は画面が描く）
B(g, (2.1, D/2-.05, 1.66), (1.30, .05, .92), 'koku21', 0); [B(g, (2.1, D/2-.06, 1.66+q*.47), (1.38, .07, .06), al=0) for q in (-1, 1)]; [B(g, (2.1+q*.67, D/2-.06, 1.66), (.06, .07, .98), al=2) for q in (-1, 1)]; [B(g, (2.1, D/2-.077, 1.30+i*.145), (1.22, .004, .005), 'chichi21', 0) for i in range(6)]; [B(g, (2.1-.61+i*.203, D/2-.077, 1.66), (.005, .004, .74), 'chichi21', 2) for i in range(7)]      # 時間割の黒板
tana(g, W/2-.30, 1.2, .46, 1.3, (.10, .50, .92)); B(g, (W/2-.32, 1.2, .64), (.36, .62, .22), 'mel21', 1, b=.01); B(g, (W/2-.32, 1.05, .97), (.36, .5, .06), 'yami', 1); B(g, (W/2-.32, 1.4, .20), (.30, .44, .16), 'kosi21', 1); [mawari(g, 'yami', [(0, .03), (.02, .001)], (W/2-.51, 1.0+i*.13, .64)) for i in range(4)]
g['yami'] += [tube([(X-.2, .1, .85), (X-.42, 0, .5), (X-.35, -.2, .02), (X+.1, -.55, .012), (X+.35, -.2, .012), (X+.05, .1, .012)], .010, 'yami', 5)]
bl('Hoso21', g); put('Hoso21', cx, cy, 0); shell(cx, cy, W, D, HH); solid((cx, cy, 0, 0), (X, .85, .5), (1.1, 2.7, 1.), 'Block'); solid((cx, cy, 0, 0), (W/2-.3, 1.2, .5), (.5, 1.3, 1.), 'Block'); denki(cx+.6, cy+.4, HH, True, 11, 1.0)
# ---------------- 講堂「点呼」：広い板の間、二段の高い窓、奥に幕の開いた舞台
cx, cy = KD; W, D, HH, RZ = 18.5, 26., 6.2, 2.9; g = GG(); g2 = GG(); g3 = GG(); random.seed(216); r = random.Random(216); fl(g, -W/2, W/2, -D/2, D/2); nb = 8; bw = D/nb
gm = GG()      # 窓の一間を、部品として並べる
mado(gm, 0, 0, bw-.26, True, 3.35, 1); B(gm, (0, 0, 3.42), (.15, bw, .16), al=1); kabe(gm, 0, 0, bw-.2, True, 3.4, 3.95)
for q in (-1, 1): sash(gm, q*.02, q*(bw-.26)/4, (bw-.26)/2-.02, 4.0, 5.62, True, 2, 4)
B(gm, (.04, 0, 3.96), (.15, bw-.2, .07), al=1); B(gm, (0, 0, 5.68), (.13, bw, .12), al=1); kabe(gm, 0, 0, bw-.2, True, 5.7, HH); bl('KoMado21', gm)
for i in range(nb): y = cy-D/2+(i+.5)*bw; put('KoMado21', cx-W/2, y, 0); put('KoMado21', cx+W/2, y, 0, 180)
for q in (-1, 1): [B(g2, (q*W/2, -D/2+i*bw, HH/2), (.26, .26, HH), al=2, b=.012) for i in range(nb+1)]; B(g2, (q*W/2, 0, HH), (.26, D, .24), al=1); P = [(q*W/2, -D/2, HH), (q*W/2, D/2, HH), (0, D/2, HH+RZ), (0, -D/2, HH+RZ)]; U = [(0, 0), (0, D/1.4), (7.2, D/1.4), (7.2, 0)]; g['ten21'].append(quad(P if q < 0 else P[::-1], U if q < 0 else U[::-1], 'ten21', True))
a = math.atan2(RZ, W/2); sl = math.hypot(W/2, RZ)
for i in range(nb+1):      # 小屋組：梁・束・斜め
    y = -D/2+i*bw; B(g2, (0, y, HH-.05), (W, .22, .30), al=0, b=.015); B(g2, (0, y, HH+RZ/2-.1), (.20, .20, RZ-.1), al=2)
    for q in (-1, 1): B(g2, (q*W/4, y, HH+RZ/2-.14), (sl, .18, .20), al=0, rot=(0, q*a, 0)); B(g2, (q*W/4, y, HH+RZ/4), (.15, .15, RZ/2), al=2); t_ = math.atan2(RZ*.62, W*.22); B(g2, (q*W*.12, y, HH+RZ*.33), (math.hypot(W*.23, RZ*.6), .13, .14), al=0, rot=(0, -q*-t_ if False else q*-t_, 0)); B(g2, (q*(W/2-.75), y, HH-.78), (2.0, .16, .18), al=0, rot=(0, q*.80, 0))
[B(g2, (q*W/2*u, 0, HH+RZ*(1-u)-.12), (.14, D, .14), al=1) for q in (-1, 1) for u in (.25, .5, .75)]; B(g2, (0, 0, HH+RZ-.14), (.2, D, .2), al=1)
for q, y in ((-1, -D/2), (1, D/2)):      # 妻の壁
    op = 4.7 if q > 0 else 1.9; zt = 4.5 if q > 0 else 2.5
    for s_ in (-1, 1): x = s_*(op+W/2)/2; kosi(g, x, y, W/2-op, False, .95, -q); kabe(g, x, y, W/2-op, False, .95, HH); B(g2, (s_*op, y, HH/2), (.26, .26, HH), al=2, b=.012); keta(g2, x, y-q*.02, W/2-op, False, (3.42,), .15)
    kabe(g, 0, y, 2*op, False, zt, HH); B(g2, (0, y-q*.02, zt), (2*op+.3, .24, .24), al=0, b=.01); g['kabe21'].append(quad([(-W/2, y, HH), (W/2, y, HH), (.02, y, HH+RZ), (-.02, y, HH+RZ)], [(0, 0), (7.7, 0), (3.85, 1.2), (3.85, 1.2)], 'kabe21', True))
[to(g, -1.42+i*.95, -D/2+(i % 2)*.05, .97, 2.4, False) for i in range(4)]
SD, SZ = 4.6, 1.05; Y0 = D/2; flat(g, 'yuka21', -4.7, 4.7, Y0-.9, Y0+SD, SZ, sc=1.4); wall(g, 'kosi21', (-4.7, Y0-.9), (4.7, Y0-.9), 0, SZ, ((0, 0), (7.8, .85))); [wall(g, 'kosi21', (q*4.7, Y0-.9), (q*4.7, Y0), 0, SZ, ((0, 0), (.75, .85))) for q in (-1, 1)]; B(g, (0, Y0-.91, SZ), (9.5, .10, .10), al=0, b=.008); B(g, (0, Y0-.93, .08), (9.5, .06, .16), al=0)      # 舞台
for q in (-1, 1): [B(g, (q*(4.95+k*.27), Y0-.45, SZ*(1-(k+.5)/5)/2), (.27, .86, SZ*(1-(k+.5)/5)), 'kosi21', 1) for k in range(5)]; g['yami'].append(bx((q*4.75, Y0+SD/2, 2.8), (.05, SD, 5.6), 'yami'))
g['yami'] += [bx((0, Y0+SD, 2.8), (9.5, .05, 5.6), 'yami'), bx((0, Y0+SD/2, 5.2), (9.5, SD, .05), 'yami')]
maku(g3, 'maku21', -4.65, -2.0, Y0+.45, SZ+.02, 4.5, 9, .10, -.55, 7); maku(g3, 'maku21', 2.0, 4.65, Y0+.45, SZ+.02, 4.5, 9, .10, .55, 8); maku(g3, 'maku21', -4.65, 4.65, Y0+.25, 3.95, 4.5, 26, .07, 0, 9); maku(g3, 'maku21', -4.65, -2.9, Y0+1.7, SZ+.02, 4.6, 7, .10, 0, 10); maku(g3, 'maku21', 2.9, 4.65, Y0+1.7, SZ+.02, 4.6, 7, .10, 0, 11); [g3['shin21'].append(bx((0, Y0+.17, 3.95), (9.3, .012, .05), 'shin21')) for _ in (0,)]
B(g3, (0, Y0+.75, SZ+.58), (.86, .52, 1.12), 'kosi21', 2); B(g3, (0, Y0+.72, SZ+1.17), (1.0, .64, .05), al=0, rot=(-.12, 0, 0), b=.008); [B(g3, (q*.42, Y0+.48, SZ+.58), (.06, .05, 1.12), al=2) for q in (-1, 1)]
[B(g2, (q*6.1, Y0-.16, 3.75), (.26, .22, .42), 'yami', 2, b=.01) for q in (-1, 1)]      # 拡声器
for q in (-1, 1):      # 壁ぎわに寄せた椅子
    y = -D/2+1.6; k = 0
    while y < D/2-3.2: put('Isu21', cx+q*(W/2-.62-(.18 if k % 5 == 3 else 0)), cy+y, 0, (-90 if q < 0 else 90)+r.gauss(0, 12), 0, 1.08); y += r.choice((.62, .66, .74, 1.3)); k += 1
gs = GG(); [B(gs, (r.gauss(0, .55), r.gauss(0, .42), .004+i*.0016), (.21, .29, .002), 'shoji', 1, (0, 0, r.uniform(0, 3))) for i in range(9)]; bl('Kami21', gs)
for x, y in ((-5.2, 9.2), (-3.0, 10.4), (3.4, 10.2), (6.2, 8.0), (6.6, 3.4), (-6.8, 2.2), (-6.4, -6.0), (5.8, -7.6)): put('Kami21', cx+x, cy+y, 0, r.uniform(0, 360))
bl('Kodo21', g); bl('KodoK21', g2); bl('KodoM21', g3); [put(n_, cx, cy, 0) for n_ in ('Kodo21', 'KodoK21', 'KodoM21')]
for x, y, lit in ((-4.6, -6, 0), (4.6, -6, 0), (-4.6, 3, 0), (4.6, 3, 0), (0, 5.5, 1), (-2.8, 10, 0), (2.8, 10, 0)): put('DenA21' if lit else 'Den21', cx+x, cy+y, HH-1.6, 0, 0, 1.75); lit and LIGHT.append((cx+x, cy+y, HH-1.8, 20, 1.6))
solid((cx, cy, 0, 0), (0, 0, -1), (W+3, D+3, 2), 'Floor'); [solid((cx, cy, 0, 0), (q*(W/2-.45), 0, HH/2), (.9+.6, D+1, HH), 'House') for q in (-1, 1)]; solid((cx, cy, 0, 0), (0, -D/2-.2, HH/2), (W+1, .5, HH), 'House'); solid((cx, cy, 0, 0), (0, Y0-.65, HH/2), (W+1, .5, HH), 'House')
# ---------------- 外：家「どちらさま」→ 山道の祠。その先、離れた所に江戸の霧竹
def yane(g, W, pr, m='kawara', y=0., x=0., up=0., th=.10, ribs=.27, r=.050, mune=True, oni=True):      # 切妻の瓦屋根。pr: 手前の軒 → 棟 → 奥の軒 の (y, z)。up: 両端の反り
    n = 12; f = lambda u, p: (x+W*u, y+p[0], p[1]+up*abs(2*u)**4); V = [f(i/n-.5, p) for p in pr for i in range(n+1)]; F = [(j*(n+1)+i, j*(n+1)+i+1, (j+1)*(n+1)+i+1, (j+1)*(n+1)+i) for j in range(len(pr)-1) for i in range(n)]; ln = np.r_[0, np.cumsum([math.hypot(b[0]-a[0], b[1]-a[1]) for a, b in zip(pr, pr[1:])])]
    o = mesh('y', V, F, mat=M(m)); o.data.uv_layers.new(); e = o.data.uv_layers.active.data
    for p in o.data.polygons:
        for li in p.loop_indices: v = o.data.loops[li].vertex_index; e[li].uv = (V[v][0]/2.4, ln[v//(n+1)]/2.4)
    g[m].append(o); w = [(a, b, c-th) for a, b, c in V]; q = mesh('u', w, [k[::-1] for k in F], mat=M('ki21')); q.data.uv_layers.new(); cube(q, 1.2); g['ki21'].append(q)
    k = max(1, round(W/ribs)); [g[m].append(tube([tuple(Vector(f(i/k-.5, p))+Vector((0, 0, r*.7))) for p in pr], r, m, 5, 1.2)) for i in range(k+1)]
    for p in (pr[0], pr[-1]): g[m].append(tube([tuple(Vector(f(i/n-.5, p))+Vector((0, 0, -.02))) for i in range(n+1)], r*1.15, m, 6, 1.2))
    for u in (-.5, .5): g['ki21'].append(tube([tuple(Vector(f(u, p))+Vector((0, 0, -th*.8))) for p in pr], th*.75, 'ki21', 4, 1.2))      # 破風
    if mune:
        t = max(pr, key=lambda p: p[1]); [g[m].append(tube([tuple(Vector(f(i/n*1.03-.515, t))+Vector((0, 0, h_))) for i in range(n+1)], r_, m, 6, 1.4)) for h_, r_ in ((r*1.2, r*2.4), (r*4., r*2.), (r*6.2, r*1.3))]
        if oni: [g[m].append(bx(tuple(Vector(f(q*.518, t))+Vector((0, 0, r*3.6))), (r*1.6, r*5.4, r*8), m, r*.5)) for q in (-1, 1)]
def ita(g, x0, x1, y, z0, z1, side=False, m='plank', w=.24):      # 縦の板壁
    n = max(1, round((x1-x0)/w)); s_ = (x1-x0)/n
    for i in range(n): c = x0+(i+.5)*s_; k = random.uniform(-.008, .008); g[m].append(bx((y+k, c, (z0+z1)/2) if side else (c, y+k, (z0+z1)/2), (.04, s_*.975, z1-z0) if side else (s_*.975, .04, z1-z0), m, 0, (0, 0, 0), 1.4, 2))
if need('momiji21'):      # もみじの葉のひとかたまり（2×2、透ける）
    r = np.random.default_rng(77); im = np.zeros((S*2, S*2, 3), np.float32)+np.array([34, 58, 120.]); al = np.zeros((S*2, S*2), np.float32)
    for q in range(4):
        ox, oy = (q % 2)*S, (q//2)*S
        for t in range(6): a = r.uniform(0, 6.28); cv2.line(al, (ox+S//2, oy+S//2), (int(ox+S/2+S*.36*math.cos(a)), int(oy+S/2+S*.36*math.sin(a))), 1., 7, cv2.LINE_AA)
        for t in range(64):
            d_ = S*.40*math.sqrt(r.random()); a = r.uniform(0, 6.28); cx_, cy_ = ox+S/2+d_*math.cos(a), oy+S/2+d_*math.sin(a); L_ = S*r.uniform(.055, .085); b_ = r.uniform(0, 6.28); P = []
            for i in range(14): k = b_+(i-6.5)*.40; P.append((cx_+L_*(1 if i % 2 else .42)*(1.15-.05*abs(i-6.5))*math.cos(k), cy_+L_*(1 if i % 2 else .42)*(1.15-.05*abs(i-6.5))*math.sin(k)))
            c_ = [np.array([28, 46, 128.]), np.array([32, 78, 150.]), np.array([36, 104, 146.]), np.array([30, 62, 104.])][r.integers(4)]*r.uniform(.45, .85); P = np.array(P).astype(np.int32); cv2.fillPoly(im, [P], tuple(map(float, c_)), cv2.LINE_AA); cv2.fillPoly(al, [P], 1., cv2.LINE_AA)
    save('momiji21', cv2.resize(im, (S, S), interpolation=cv2.INTER_AREA), .9, 2, cv2.resize(al, (S, S), interpolation=cv2.INTER_AREA)*255)
if need('suya21'): save('suya21', np.array([44, 66, 104.])*(1+.08*nz(6)+.08*nz(50))[..., None], .9, 2)      # 素焼き
if need('akari21'): save('akari21', np.array([66, 104, 126.])*(1+.02*nz(2)+.10*nz(120))[..., None], .35, .6)      # 灯りのついた、すりガラス
KEYS6 = (*KEYS6, 'plank', 'koke', 'kawara', 'momiji21', 'akari21', 'suya21', 'bark', 'iwa', 'indigo'); _t = open(f'{ROOT}/tools/stage20.py').read(); exec(_t[_t.index('def twist('):_t.index("g = G_('shu', 'kurot'")])
TIPS = []; _w = open(f'{ROOT}/tools/stage8.py').read(); exec(_w[_w.index('def karaki('):_w.index("karaki('Karaki8'")].replace("o.append(tube(P", "TIPS.append(P[-1]) if k > 1 else 0; o.append(tube(P")); r = random.Random(5)
for n_, sd_, h_, leaf in (('Momiji21', 5, 3.4, 1), ('Kare21', 9, 4.4, 0)):
    TIPS.clear(); karaki(n_, sd_, h_)
    if leaf: cs = []; [cs.append((Vector(p)-Vector((0, 0, .5)), Vector((math.cos(a), math.sin(a), r.gauss(0, .3)))*1.2, Vector((r.gauss(0, .4), r.gauss(0, .4), 1.1)), r.randrange(4))) for p in TIPS if r.random() < .8 for a in [r.uniform(0, 3.14)]]; part(n_, 'momiji21', [cards(cs, 'momiji21')])
_g = _w[_w.index("g = GG(); cs = []; r = random.Random(20)"):_w.index("r = random.Random(33); k = 0")]; exec(_g.replace('Sugi8', 'Sugi21'))
cs = [((r.gauss(0, .22), r.gauss(0, .22), -.05), Vector((math.cos(a), math.sin(a), 0))*.6, Vector((r.gauss(0, .16), r.gauss(0, .16), r.uniform(1.0, 1.6))), r.randrange(4)) for a in np.arange(8)*.8]; part('Susuki21', 'ashi', [cards(cs, 'ashi', 4, 1)])
part('Ochiba21', 'momiji21', [cards([((r.uniform(-.9, .9), r.uniform(-.9, .9), .015+.006*i), Vector((math.cos(a), math.sin(a), 0))*1.1, Vector((-math.sin(a), math.cos(a), 0))*1.1, i % 4) for i in range(4) for a in [r.uniform(0, 6)]], 'momiji21', two=False)])
def katamari(ps, vox=.014, sm_=6, dec=.18, m='koke', sc=1.1):      # いくつもの形を、ひとかたまりの石にまとめる
    o = join(ps, 'kt'); bpy.context.view_layer.objects.active = o; mo = o.modifiers.new('r', 'REMESH'); mo.mode = 'VOXEL'; mo.voxel_size = vox; mo = o.modifiers.new('s', 'SMOOTH'); mo.iterations = sm_; mo.factor = .5; mo = o.modifiers.new('d', 'DECIMATE'); mo.ratio = dec
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()); me = bpy.data.meshes.new_from_object(e); bpy.data.objects.remove(o); q = bpy.data.objects.new('kt', me); bpy.context.collection.objects.link(q); me.materials.clear(); me.materials.append(M(m)); [setattr(f, 'use_smooth', True) for f in me.polygons]; [me.uv_layers.remove(u) for u in list(me.uv_layers)]; me.uv_layers.new(); cube(q, sc); return q
def tama(c, s_, rot=(0, 0, 0)): bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=1); o = bpy.context.view_layer.objects.active; o.scale = s_; o.rotation_euler = rot; o.location = c; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); o.data.materials.append(M('koke')); return o
def kitune():      # 座った石の狐。顔は -y。胸を張り、耳を立て、太い尾を背に立てる
    T = lambda p, r_: tube(p, r_, 'koke', 12); o = [T([(0, .16, .05), (0, .15, .20), (0, .06, .36), (0, -.03, .50), (0, -.07, .60)], [.13, .150, .118, .088, .070]), tama((0, -.015, .37), (.092, .10, .15), (.3, 0, 0)), tama((0, -.11, .665), (.078, .088, .068)), T([(0, -.13, .655), (0, -.21, .637), (0, -.268, .625)], [.056, .036, .018])]
    for q in (-1, 1): o += [T([(q*.058, -.055, .42), (q*.062, -.085, .24), (q*.060, -.095, .06), (q*.060, -.10, 0)], [.050, .034, .027, .030]), tama((q*.060, -.125, .022), (.034, .055, .024)), tama((q*.105, .09, .145), (.070, .135, .125), (.25, 0, 0)), tama((q*.115, -.02, .028), (.036, .10, .030)), T([(q*.044, -.085, .70), (q*.056, -.075, .765), (q*.063, -.070, .830)], [.036, .025, .004])]
    o.append(T([(0, .22, .06), (.02, .33, .12), (.03, .375, .28), (.02, .355, .45), (0, .325, .58), (0, .335, .67)], [.040, .062, .090, .092, .058, .006])); o.append(bx((0, .04, -.03), (.32, .52, .08), 'koke', .01)); return katamari(o)
g = GG(); g['koke'] += [kitune(), bx((0, .04, -.17), (.44, .64, .22), 'koke', .025, sc=1.1), bx((0, .04, -.42), (.58, .78, .34), 'koke', .03, sc=1.1)]; bl('Kitune21', g)
g = GG(); r = random.Random(41); g['koke'] = []      # 野面の石垣、一区切り 2.4m
for j, z in enumerate((.14, .42, .68, .90)):
    x = -1.2+r.uniform(-.1, .1)
    while x < 1.2:
        w = r.uniform(.26, .50); bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1); o = bpy.context.view_layer.objects.active; ds = [Vector([r.gauss(0, 1) for _ in range(3)]).normalized() for _ in range(9)]
        for v in o.data.vertices: p = v.co; v.co = Vector((p.x*w*.58, p.y*.28, p.z*.185))/max(1, max(p.dot(d) for d in ds)/.78)
        o.location = (x+w/2, .06*j+r.gauss(0, .025), z+r.gauss(0, .02)); o.rotation_euler = (0, r.gauss(0, .12), 0); mo = o.modifiers.new('d', 'DECIMATE'); mo.ratio = .42; bpy.ops.object.modifier_apply(modifier='d'); o.data.materials.append(M('koke')); [setattr(f, 'use_smooth', False) for f in o.data.polygons]; bpy.context.view_layer.update(); cube(o, 1.6); g['koke'].append(o); x += w*.97
g['yami'].append(bx((0, .30, .5), (2.5, .2, .9), 'yami')); bl('Isi21', g)
def land(x, y):
    if y < 36: return 0.
    d = max(0, abs(x)-(9 if y > 115 else 3.4)); return .05*wob(x*1.7, y*1.7)*min(1, d)+(.16*max(0, d-3)**1.25 if y < 115 and (x < 0 or y > 70) else .10*max(0, d-7 if y < 115 else d-4)**1.2)
IE, HK, ED = (4.7, 57), (-4.9, 88), (0, 142)
# 家。正面が y=0、奥へ 6
g = GG(); random.seed(217); W, D, HH = 11.4, 6., 3.75; X0 = -W/2; r = random.Random(217)
B(g, (0, D/2, .10), (W+.1, D+.1, .22), 'iwa', 0); ita(g, -W/2, -4.9, 0, .2, HH); ita(g, .75, W/2, 0, .2, HH); [ita(g, 0, D, q*W/2, .2, HH, True) for q in (-1, 1)]; [B(g, (x, -.01, HH/2+.1), (.14, .14, HH), al=2, b=.006) for x in (-W/2, -4.9, .75, 3.2, W/2)]; keta(g, 0, -.02, W, False, (HH, .24)); [keta(g, q*W/2, D/2, D, True, (HH,)) for q in (-1, 1)]
for q in (-1, 1): g['kabe21'].append(quad([(q*W/2, 0, HH), (q*W/2, D, HH), (q*W/2, D/2+.02, HH+1.75), (q*W/2, D/2-.02, HH+1.75)], [(0, 0), (2.5, 0), (1.25, .7), (1.25, .7)], 'kabe21', True)); B(g, (q*W/2, D/2, HH+.8), (.12, .14, 1.6), al=2)
yane(g, W+1.3, [(-.95, HH-.10), (D/2, HH+1.95), (D+.95, HH-.10)], ribs=.30, r=.055)
G0, G1 = -4.9, .75; gc = (G0+G1)/2; gw = G1-G0; YG = -1.25      # 張り出した玄関。小屋根、漆喰の袖、二枚の硝子戸
B(g, (gc, YG/2-.25, .09), (gw+.5, 1.9, .18), 'iwa', 0, b=.02); [ita(g, YG, 0, x, .2, 2.55, True) for x in (G0, G1)]; [B(g, (x, YG, 1.4), (.15, .15, 2.5), al=2, b=.006) for x in (G0, gc-1.42, gc+1.42, G1)]; keta(g, gc, YG, gw, False, (2.36, 2.72))
for a, b in ((G0, gc-1.42), (gc+1.42, G1)): ita(g, a+.07, b-.07, YG, .2, .98); wall(g, 'kabe21', (a, YG), (b, YG), .98, 2.32, ((a/2, .5), (b/2, 1.1))); B(g, ((a+b)/2, YG-.02, .98), (b-a, .09, .07), al=0)
wall(g, 'kabe21', (G0, YG), (G1, YG), 2.42, 2.72, ((0, 0), (2.4, .13)))
def garasu(g, x, y, q):      # 硝子戸：上が灯りのついた、すりガラス
    wall(g, 'akari21', (x-.68, y), (x+.68, y), 1.02, 2.30, ((0, 0), (.6, .5))); ita(g, x-.64, x+.64, y, .24, .98, w=.21); [B(g, (x+p*.65, y, 1.27), (.09, .06, 2.1), al=2) for p in (-1, 1)]; [B(g, (x, y, z), (1.38, .06, h_), al=0) for z, h_ in ((.26, .12), (1.0, .08), (2.28, .08))]; g['iron'].append(bx((x-q*.60, y-.035, 1.05), (.035, .012, .14), 'iron'))
garasu(g, gc-.69, YG-.03, -1); _st = random.getstate(), r.getstate(); gt = GG(); garasu(gt, 0, 0, 1); bl('IeTo21', gt)      # 右の一枚は、母が中から開けるので、別の部品（IeTo21）
B(g, (gc, .32, .15), (gw-.1, 2.9, .10), 'iwa', 0); B(g, (gc, 1.42, .36), (gw-.1, .9, .34), al=0); wall(g, 'kabe21', (G0, 1.80), (G1, 1.80), .5, 2.7, ((0, 0), (2.4, .9))); [ita(g, .0, 1.8, x, .2, 2.7, True) for x in (G0+.02, G1-.02)]; B(g, (gc, .3, 2.74), (gw, 3.1, .05), al=0); [wall(g, 'suri21', (gc+a, 1.76), (gc+a+.84, 1.76), .60, 2.2, ((0, 0), (.4, .7))) for a in (-.10, .80)]; [B(g, (gc+a, 1.74, 1.38), (.06, .05, 1.72), al=2) for a in (-.12, .77, 1.66)]; B(g, (gc+.77, 1.74, 2.24), (1.84, .06, .08), al=0)      # 開いた戸の向こう：土間と上がり口、奥の障子戸
random.setstate(_st[0]); r.setstate(_st[1])
yane(g, gw+1.0, [(YG-.75, 2.62), (.02, 3.16)], x=gc, ribs=.30, mune=False); B(g, (gc-1.75, YG-.05, 1.62), (.16, .03, .60), 'kosi21', 2)      # 表札（字は消えている）
g['iron'] += [tube([(gc, YG-.02, 2.55), (gc, YG-.28, 2.62), (gc, YG-.32, 2.52)], .012, 'iron', 6), lathe([(2.42, .16), (2.47, .12), (2.52, .04), (2.53, .001)], 16, 'iron', .4, (gc, YG-.32))]; g['glow'].append(lathe([(2.33, .001), (2.34, .035), (2.38, .05), (2.43, .03)], 12, 'glow', .4, (gc, YG-.32)))
[g['iron'].append(tube(p, .045, 'iron', 8)) for p in ([(-W/2-.6, -1.0, HH-.18), (W/2+.6, -1.0, HH-.22)], [(-W/2-.15, -.95, HH-.2), (-W/2-.12, -.2, HH-.55), (-W/2-.1, -.08, HH-.8), (-W/2-.1, -.08, .15)])]      # 雨どい
sash(g, 3.25+.85, -.03, 1.62, 1.12, 2.10, False, 4, 3, 'suri21'); B(g, (4.1, -.05, 1.08), (1.8, .16, .07), al=0); B(g, (4.1, -.35, 2.36), (2.3, .75, .03), 'iron', 0, (.28, 0, 0)); [B(g, (4.1+q*1.05, -.3, 2.24), (.05, .6, .05), al=1) for q in (-1, 1)]; ita(g, 5.02, 5.62, -.06, 1.05, 2.15)
B(g, (-5.3, -.09, 1.95), (.26, .16, .40), 'mel21', 2, b=.03); g['mel21'].append(lathe([(0, .10), (.06, .09), (.061, .001)], 14, 'mel21', .4)); o = g['mel21'][-1]; o.rotation_euler = (math.pi/2, 0, 0); o.location = (-5.3, -.16, 1.98); bpy.context.view_layer.update(); g['iron'].append(tube([(-5.3, -.06, 2.1), (-5.3, -.05, HH)], .015, 'iron', 5))      # 電気の計量器
def hati(x, y, s_, k):      # 鉢植えの菊
    g['suya21' if k else 'chichi21'].append(lathe([(0, .001), (.001, .10*s_), (.22*s_, .145*s_), (.225*s_, .165*s_), (.26*s_, .165*s_), (.255*s_, .14*s_), (.23*s_, .001)], 14, 'suya21' if k else 'chichi21', .5, (x, y)))
    for i in range(13): a = i*2.4; d_ = .035*s_*math.sqrt(i); p = (x+d_*1.5*math.cos(a), y+d_*1.5*math.sin(a), (.50-.02*i*.6)*s_+r.uniform(-.03, .03)); g['koke'].append(tube([(x, y, .24*s_), (p[0], p[1], p[2])], [.012, .006], 'koke', 4)); m = 'shoji' if k == 2 else 'akab21' if i % 3 else 'shin21'; g[m].append(lathe([(p[2]-.018, .012), (p[2], .042*s_), (p[2]+.022, .034*s_), (p[2]+.03, .001)], 7, m, .3, (p[0], p[1])))
    cs = [((x, y, .22*s_), Vector((math.cos(a), math.sin(a), 0))*.36*s_, Vector((0, 0, .24*s_)), i % 4) for i, a in enumerate((.2, 1.2, 2.2))]; g['frond'] = g.get('frond', []); g['frond'].append(cards(cs, 'frond'))
for x, y, s_, k in ((-4.55, -1.95, 1.1, 1), (-4.05, -1.72, 1.45, 2), (-3.65, -2.02, 1.0, 1), (-5.15, -1.75, 1.2, 1), (1.25, -.55, 1.0, 0)): hati(x, y, s_, k)
g['ki21'].append(lathe([(.0, .001), (.001, .18), (.36, .22), (.361, .20), (.06, .17), (.061, .001)], 16, 'ki21', .5, (1.75, -.75))); [g['iron'].append(lathe([(z, .19+.045*z/.36*2), (z+.02, .193+.045*z/.36*2)], 16, 'iron', .5, (1.75, -.75), False)) for z in (.07, .27)]; [B(g, (1.75+q*.20, -.75, .42), (.03, .07, .36), 'ki21', 2) for q in (-1, 1)]; B(g, (1.75, -.75, .59), (.44, .05, .04), 'ki21', 0)      # 木の桶
bl('Ie21', g); g = GG()      # 自転車。黒い実用車
wa = lambda x, y, z, R_, t, m, n=28: g[m].append(tube([(x+R_*math.cos(a), y, z+R_*math.sin(a)) for a in np.linspace(0, 2*math.pi, n+1)], t, m, 6, .4, False)); RW = .33
for x in (-.55, .55): wa(x, 0, RW, RW-.02, .020, 'yami'); wa(x, 0, RW, RW-.045, .010, 'mel21'); g['iron'] += [tube([(x, 0, RW), (x+(RW-.045)*math.cos(a), 0, RW+(RW-.045)*math.sin(a))], .0025, 'iron', 3) for a in np.arange(14)*math.pi/7]; g['iron'].append(tube([(x, -.05, RW), (x, .05, RW)], .022, 'iron', 8)); g['iron'].append(tube([(x+(RW+.035)*math.cos(a), 0, RW+(RW+.035)*math.sin(a)) for a in np.linspace(.4 if x > 0 else .15, 2.7 if x > 0 else 3.0, 12)], .018, 'iron', 6))
for p, t in (([(-.55, 0, RW), (-.12, 0, .30)], .012), ([(-.12, 0, .30), (-.22, 0, .82)], .016), ([(-.12, 0, .30), (.36, 0, .70)], .017), ([(-.20, 0, .76), (.34, 0, .80)], .016), ([(-.55, 0, RW), (-.20, 0, .74)], .012), ([(.55, 0, RW), (.47, 0, .48), (.32, 0, .95)], .016), ([(.18, -.26, .90), (.27, -.24, .98), (.33, 0, .97), (.27, .24, .98), (.18, .26, .90)], .012), ([(-.55, 0, .70), (-.22, 0, .70)], .010), ([(-.12, -.09, .20), (-.12, .09, .40)], .010)): g['iron'].append(tube(p, t, 'iron', 7))
wa(-.12, .035, .30, .085, .008, 'iron', 16); g['yami'].append(tube([(-.36, 0, .87), (-.22, 0, .875), (-.06, 0, .87)], [.085, .06, .02], 'yami', 8)); B(g, (-.60, 0, .715), (.34, .20, .015), 'iron', 0); g['chichi21'].append(lathe([(.86, .02), (.87, .045), (.93, .05), (.95, .02)], 10, 'chichi21', .3, (.42, 0))); g['yami'] += [tube([(.17, q*.27, .893), (.10, q*.29, .86)], .017, 'yami', 6) for q in (-1, 1)]; bl('Jiten21', g)
g = GG(); g['ki21'].append(tube([(0, 0, -.5), (0, 0, 8.2)], [.15, .10], 'ki21', 10, 1.4)); [B(g, (0, -.10, z), (w, .09, .11), al=0) for z, w in ((7.7, 1.7), (7.1, 1.3))]; [g['chichi21'].append(lathe([(z+.05, .02), (z+.09, .035), (z+.15, .03), (z+.17, .001)], 8, 'chichi21', .3, (x, -.10))) for z, x in ((7.7, -.75), (7.7, 0.3), (7.7, .75), (7.1, -.55), (7.1, .55))]; bl('Denchu21', g)
def oku(n, x, y, yaw, *so): put(n, x, y, 0, yaw); [solid((x, y, 0, yaw), c, s_, 'House') for c, s_ in so]
oku('Ie21', *IE, -90, ((0, D/2, 2), (W, D, 4)), ((gc, YG/2, 1.4), (gw, 1.3, 2.8))); jx, jy = rot2(3.6, -.55, -90); put('Jiten21', IE[0]+jx, IE[1]+jy, 0, -90+186, 0, 1.12); solid((IE[0]+jx, IE[1]+jy, 0, -90), (0, 0, .5), (1.7, .5, 1), 'Block')
PO = [(8.6, 36), (8.2, 49.5), (-6.2, 71), (-7.6, 100)]; [put('Denchu21', x, y, land(x, y), 90+random.gauss(0, 4), random.gauss(0, 1.5)) for x, y in PO]; g = GG()
for (a, b), (c, d) in zip(PO, PO[1:]):
    for o_, z in ((-.75, 7.86), (.3, 7.86), (.75, 7.86), (-.55, 7.26)): P = [(a+(c-a)*t, b+(d-b)*t+o_, land(a, b)+(land(c, d)-land(a, b))*t+z-.9*4*t*(1-t)*.6) for t in np.linspace(0, 1, 11)]; g['yami'].append(tube(P, .012, 'yami', 3))
bl('Sen21', g); put('Sen21', 0, 0, 0); lx, ly = rot2(gc, YG-.32, -90); LIGHT.append((round(IE[0]+lx, 2), round(IE[1]+ly, 2), 2.25, 9, 1.4)); ex, ey = rot2(gc, YG-1.5, -90); PT_IE = (IE[0]+ex, IE[1]+ey); tx, ty = rot2(gc+.69, YG+.03, -90); put('IeTo21', IE[0]+tx, IE[1]+ty, 0, -90); tx, ty = rot2(gc+.66, YG+.58, -90); PT['kaasan'] = (IE[0]+tx, IE[1]+ty)
# 祠。正面が y=0 より手前、石の台、開いた格子戸、反った瓦屋根、しめ縄
g = GG(); random.seed(218); [B(g, (0, y, z), s_, 'koke', 0, b=.025) for y, z, s_ in ((.1, .16, (2.7, 2.5, .36)), (.12, .47, (2.35, 2.1, .30)), (-1.42, .12, (1.7, .55, .26)), (-1.85, .02, (1.95, .55, .20)))]; F = .62; B(g, (0, .12, F+.06), (1.95, 1.75, .13), al=0)
[B(g, (q*.80, y, F+.95), (.14, .14, 1.9), al=2, b=.008) for q in (-1, 1) for y in (-.55, .85)]; [ita(g, -.50, .85, q*.80, F+.10, F+1.75, True) for q in (-1, 1)]; ita(g, -.8, .8, .87, F+.1, F+1.75); [B(g, (0, y, F+1.80), (2.05, .14, .16), al=0, b=.006) for y in (-.55, .85)]; [B(g, (q*.80, .15, F+1.80), (.13, 1.9, .14), al=1) for q in (-1, 1)]; [B(g, (0, -.52, z), (1.6, .10, .10), al=0) for z in (F+.17, F+.52)]; ita(g, -.72, .72, -.50, F+.2, F+.5)
g['yami'].append(bx((0, .1, F+1.1), (1.5, .02, 1.3), 'yami')); g['yami'].append(bx((0, -.2, F+1.74), (1.55, 1.2, .02), 'yami'))
for q in (-1, 1):      # 格子の扉。片方だけ、少し開いている
    a = q*(.05 if q < 0 else 1.15); c = Vector((q*.72, -.52, 0)); P = lambda u, z: tuple(c+Vector((-q*u*math.cos(a), -u*abs(math.sin(a)), z))); [g['ki21'].append(tube([P(u, F+.58), P(u, F+1.70)], .020 if 0 < i < 5 else .035, 'ki21', 4)) for i, u in enumerate(np.linspace(.02, .66, 6))]; [g['ki21'].append(tube([P(.02, z), P(.66, z)], .018 if 0 < i < 6 else .032, 'ki21', 4)) for i, z in enumerate(np.linspace(F+.58, F+1.70, 7))]
yane(g, 3.1, [(-1.55, F+1.78), (-1.1, F+1.94), (-.6, F+2.20), (-.15, F+2.56), (.15, F+2.88), (.5, F+2.56), (.95, F+2.20), (1.45, F+1.86)], up=.10, th=.12, ribs=.22, r=.042); [g['kabe21' if 0 else 'ki21'].append(quad([(q*.82, -.55, F+1.86), (q*.82, .85, F+1.86), (q*.82, .16, F+2.74), (q*.82, .14, F+2.74)], [(0, 0), (1, 0), (.5, .6), (.5, .6)], 'ki21', True)) for q in (-1, 1)]; [B(g, (q*.80, -1.0, F+1.80), (.11, 1.0, .13), al=1, rot=(.18, 0, 0)) for q in (-1, 1)]
sg = lambda x: F+1.66-.20*(1-(x/.86)**2); g['straw'] += twist([(-.86+1.72*i/16, -.68, sg(-.86+1.72*i/16)) for i in range(17)], .045)+[lathe(((sg(x)-.26, .045), (sg(x)-.22, .05), (sg(x)-.09, .034), (sg(x)-.03, .012)), 8, 'straw', .3, (x, -.69)) for x in (-.45, 0, .45)]; [g['shoji'].extend(shide20(x, -.70, sg(x)-.03, .42)) for x in (-.68, -.22, .22, .68)]; bl('Hokora21', g)
oku('Hokora21', *HK, 90, ((0, .1, 1), (2.7, 2.5, 2)))
for q in (-1, 1): x, y = rot2(q*1.75, -1.35, 90); put('Kitune21', HK[0]+x, HK[1]+y, .58, 90-q*14, 0, 1.30); solid((HK[0]+x, HK[1]+y, 0, 90), (0, 0, .7), (.7, .9, 1.4), 'Block')
x, y = rot2(-1.95, .35, 90); put('Toro', HK[0]+x, HK[1]+y, -.05, 10, 0, .92); LIGHT.append((round(HK[0]+x+.4, 2), round(HK[1]+y, 2), 1.35, 7, 1.0))
# 道・草・木・石垣
ground('Kusa21', -26, 26, 30, 116, 'oka', 1.7, 3.2); mt = lambda x, y: .028+.02*wob(x*2.2, y*2.2)-.03*math.exp(-((abs(x)-.75)/.22)**2)
V = [(x*(1+.10*math.sin(y*.9)+.06*math.sin(y*2.3+x)), y, mt(x, y) if abs(x) < 2.3 else -.06) for y in np.linspace(31, 114, 120) for x in np.linspace(-2.7, 2.7, 13)]; o = mesh('mc', V, [(j*13+i, j*13+i+1, (j+1)*13+i+1, (j+1)*13+i) for j in range(119) for i in range(12)], mat=M('doma')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x/2.6, c.y/2.6)); part('Michi21', 'doma', [o], 'Michi21'); put('Michi21', 0, 0, 0)
r = random.Random(219)
for i in range(7): put('Isi21', -4.6-.04*i, 40.5+i*2.38, land(-4.6, 40+i*2.38)-.08, 90, 0, 1.); put('Isi21', 4.9, 73.5+i*2.38, land(4.9, 73+i*2.38)-.08, -90, 0, 1.)
[put('Isi21', -7.6, 84.6+i*2.38, land(-7.6, 86)-.1, 90, 0, 1.25) for i in range(4)]
near = lambda x, y: (x > 2.4 and 48 < y < 67) or math.hypot(x-HK[0], y-HK[1]) < 3.3 or (x-HK[0] > 0 and x < 0 and abs(y-HK[1]) < 2.2)
k = 0
while k < 84:
    x, y = r.uniform(-24, 24), r.uniform(32, 113)
    if abs(x) < 5.6 or near(x, y) or (x > 0 and 46 < y < 69 and x < 13): continue
    k += 1; put(('Sugi21', 'Sugi21', 'Momiji21', 'Kare21')[k % 4], x, y, land(x, y)-.15, r.uniform(0, 360), 0, r.uniform(.85, 1.45))
for x, y, s_ in ((-8.6, 91.5, 1.5), (-8.8, 85.4, 1.35), (6.2, 86, 1.4), (-6.6, 62, 1.3)): put('Momiji21', x, y, land(x, y)-.1, r.uniform(0, 360), 0, s_)
k = 0
while k < 90:
    x, y = r.choice((-1, 1))*r.uniform(2.9, 6), r.uniform(34, 112)
    if near(x, y): continue
    k += 1; put('Susuki21' if k % 3 else 'Ochiba21', x, y, land(x, y)+(.02 if k % 3 == 0 else -.03), r.uniform(0, 360), 0, r.uniform(.7, 1.15))
for i in range(16): put('Ochiba21', HK[0]+r.uniform(0, 4.6), HK[1]+r.uniform(-3.4, 3.4), .05, r.uniform(0, 360), 0, r.uniform(.6, 1.))
solid((0, 73, 0, 0), (0, 0, -1), (50, 90, 2), 'Floor'); solid((-4.9, 49, 0, 0), (0, 0, 1), (.6, 20, 2.4), 'Block'); solid((-5.4, 71, 0, 0), (0, 0, 1), (.6, 25, 2.4), 'Block'); solid((-7.4, 89, 0, 0), (0, 0, 1), (.6, 12, 2.4), 'Block'); solid((-5.4, 104, 0, 0), (0, 0, 1), (.6, 19, 2.4), 'Block'); solid((5.2, 90, 0, 0), (0, 0, 1), (.6, 46, 2.4), 'Block'); solid((5.4, 41, 0, 0), (0, 0, 1), (.6, 20, 2.4), 'Block'); [solid((0, y, 0, 0), (0, 0, 1), (12, .6, 2.4), 'Block') for y in (38, 111)]
# 江戸の霧竹：里の竹を、そのまま立てる。真ん中が開いて、白い着物の人が倒れている所
ground('Take21', -26, 26, 118, 168, 'ground', 1.7, 2.6); k = 0; pts = []
while k < 210:
    x, y = r.uniform(-25, 25), r.uniform(119, 167); d = math.hypot(x, (y-ED[1])*.8)
    if d < 6.4 or (abs(x) < 1.7 and y < ED[1]) or any((x-a)**2+(y-b)**2 < 1.1 for a, b in pts): continue
    k += 1; pts.append((x, y)); i = r.randrange(3); q = (r.uniform(0, 360), r.gauss(0, 2.8), r.uniform(.85, 1.2)); [put(f'{n_}{i}', x, y, land(x, y)-.05, *q) for n_ in ('Bamboo', 'Leaves')]
for x, y, s_ in ((-4.6, 145.5, .9), (4.9, 140, .8), (3.6, 147.6, 1.1)): put('Susuki21', x, y, land(x, y), 0, 0, s_)
solid((0, 142, 0, 0), (0, 0, -1), (50, 50, 2), 'Floor'); [solid((*ED, 0, a), (0, 8.2, 1.5), (7, .6, 3), 'Block') for a in range(0, 360, 45)]
# 八章の宿の、名札の無い部屋（引きの映像だけ。歩いては来ない）。八章の作り方をそのまま読んで、同じ部屋を組む
_e = open(f'{ROOT}/tools/stage8.py').read(); _n = dict(globals(), YO=(0, 200)); exec(_e[_e.index("_k = open(f'{ROOT}/tools/stage6.py')"):_e.index('exec(open(f\'{ROOT}/tools/kodougu8.py\')')]+_e[_e.index('def soft(g'):_e.index('def oke(g')]+_e[_e.index('def futon(g'):_e.index('# ---------------- 外')], _n); _i = _e.index('# ---------------- 名札の無い部屋'); exec(_e[_i:_e.index('# ----------------', _i+20)], _n)
PT.update(nai=NAI, hami=HAMI, ie=(1.2, 44), haha=PT_IE, hokora=(-2.0, HK[1]), michi=(0, 74), edo=(0, 137.5), taore=(.4, 143.4), shashin=(SH[0]+1.2, SH[1]-2.6), hoso=(HO[0]+1.2, HO[1]-2.4), kane=KANE, kao=KAO, kodo=(0, KD[1]-11), tenko=(0, KD[1]+4), start=(1.0, SG[1]-3.4), kyosi=(3.6, KS[1]-4.2), rouka=(0, RK[1]-16.6))
FAR0 = (0, 0, -300)
VIEWS = dict(yado=((1.6, 197.6, 1.5), (-.4, 201.6, .8), 20, (0, 200, 0)), ie=((-3.4, 62.6, 1.65), (5.2, 56.4, 1.75), 20, (2.0, 52.2, 0)), hokora=((1.9, 83.0, 1.6), (-4.2, 88.9, 1.45), 22, (-1.6, 91.0, 0)), michi=((.4, 72, 1.7), (-.6, 92, 1.6), 22, (-1.2, 82, 0)), edo=((0, 133.4, 1.7), (0, 146, 1.6), 22, (.4, 143.4, 0)), kitune=((-1.0, 85.0, 1.1), (-3.6, 86.3, 1.0), 40, FAR0), shashin=((SH[0]+1.9, SH[1]-3.4, 1.6), (SH[0]-1.1, SH[1]+1.8, 1.3), 21, (SH[0]-.6, SH[1]+1.6, 0)), hoso=((HO[0]+1.6, HO[1]-3.1, 1.6), (HO[0]-.9, HO[1]+2.0, 1.3), 21, FAR0), kodo=((KD[0]+.4, KD[1]-12.4, 1.7), (KD[0], KD[1]+8, 2.6), 21, (KD[0]+1, KD[1]+4, 0)), kodo2=((KD[0]-6, KD[1]+8, 2.0), (KD[0]+5, KD[1]-8, 2.0), 21, FAR0), shoko=((3.6, SG[1]-4.4, 1.65), (-3.2, SG[1]+2.4, 1.25), 22, (0, SG[1]+1.6, 0)), shoko2=((-2.6, SG[1]+4.2, 1.65), (3.2, SG[1]-2.6, 1.3), 22, FAR0), kyosi=((2.6, KS[1]-5.0, 1.65), (-.7, KS[1]+3, 1.15), 22, (.8, KS[1]+3.2, 0)), kyosi2=((-3.6, KS[1]+3.9, 1.7), (3.0, KS[1]-3, 1.0), 22, FAR0), nai=((.6, KS[1]-3.6, 1.7), (NAI[0], NAI[1], .1), 28, FAR0), rouka=((-.3, RK[1]-17.2, 1.6), (.15, RK[1]+8, 1.2), 22, (0, RK[1]-9, 0)), rouka2=((-1.2, RK[1]-12.6, 1.5), (1.6, RK[1]-8.2, 1.0), 26, FAR0))
