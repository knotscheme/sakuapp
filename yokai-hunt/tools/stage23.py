# およう編二章　十三段目。階段の間 → 二階の廊下 → 鏡の踊り場 → 用具置き場 → 屋上の戸の前 → 屋上。部屋どうしは離れていて、暗転で移る
# 部屋と道具の作り方は 21 番（一章の校舎）をそのまま使う。夜なので、窓は 22 番の青い霧（yoru21）。章の並びとは別の 23 番
import re as re6; _s = open(f'{ROOT}/tools/stage21.py').read(); _i = _s.index
_l = lambda *q: '\n'.join(b for b in re6.split(r'\n(?=\S)', _s) if b.startswith(q))
exec(_s[:_i('# ---------------- 昇降口')]); exec(_l('def heya(', 'def dai(', "gs = GG(); gs['akab21']")); L.clear(); SOLID.clear(); LIGHT.clear()
KA, RK, KG, YG, TO, RF = (0, -204), (0, -168), (0, -136), (0, -108), (0, -84), (0, 260)      # 屋上だけ、ずっと遠く（ほかの部屋が見えないように）
ST0, STEP, RISE, NS = -206.2, .40, .17, 13; ST1 = ST0+STEP*NS; UP = round(RISE*NS, 2)      # 階段：十三段。下の床は 0、上の床は 2.21 m
H = [(-260, 0), (ST0, 0), (ST1, UP), (-196, UP), (-192, 0), (700, 0)]
def land(x, y): return 0.
CLEAR = [(0, -211, 1.5), (0, -199.2, 1.5), (0, KG[1], 3.6), (0, YG[1], 5.6), (0, TO[1], 1.9), (0, RF[1], 10.6)]
CORR = [(0, -212.4, 0, -198, 1.5), (0, -181, 0, -155, 1.7), (-2.4, KG[1]+1.6, 2.4, KG[1]+1.6, 2.0), (0, YG[1]-3, 0, YG[1]+3, 5.2), (0, TO[1]-1.2, 0, TO[1]+1.2, 1.9), (0, RF[1]-4, 0, RF[1]+4, 10.2)]
KEYS6 = (*KEYS6, 'yoru21', 'hoko23', 'kaga23', 'conk23', 'mat23', 'kiri23', 'tsuki23', 'kage23'); V23 = 'yoru21'
if need('yoru21'): a = cv2.imread(f'{OUT}/mado21_color.jpg').astype(np.float32); save('yoru21', a*np.array([.60, .44, .33]), .3, .4)
if need('hoko23'):      # ほこりの積もった段。上履きの足あと（赤茶にしない＝汚れの赤みに見せない）（横に四段ぶん。絵は縦に縮めて貼る）
    a = cv2.resize(cv2.imread(f'{OUT}/yuka21_color.jpg'), (S, S)).astype(np.float32); a = a*.6+a.mean((0, 1))*.4; a = a*.12+a.mean(2, keepdims=True)*.88*np.float32((.97, 1, 1.03)); d = np.clip(.80+.10*nz(3, 9)+.10*nz(40, 90), .45, .97); r = np.random.default_rng(23); f = np.zeros((S, S), np.float32)
    for k in range(4):
        for _ in range(7):
            x, y = r.uniform(60, S-60), k*S/4+S/8+r.uniform(-14, 14); m = np.zeros((S, S), np.uint8); sx = S/3.5/1000; sy = S/4/.40/1000; n_ = lambda u, v: (int(x+u*sx), int(y+v*sy)); cv2.ellipse(m, n_(0, -40), (int(42*sx), int(78*sy)), 0, 0, 360, 255, -1, cv2.LINE_AA); cv2.ellipse(m, n_(0, 78), (int(32*sx), int(42*sy)), 0, 0, 360, 255, -1, cv2.LINE_AA); f = np.maximum(f, cv2.GaussianBlur(m, (0, 0), 1.6)/255.*r.uniform(.5, .95))
    for k in range(5): d[max(0, k*S//4-10):k*S//4+10] = .9      # 段の奥の隅に、ほこりがたまる
    d = d*(1-.78*f); save('hoko23', a*(1-d[..., None])+np.array([112, 121, 126.])*d[..., None], .95, 3)
if need('kaga23'):      # くもった古い鏡。ふちに、しみ
    y_, x_ = np.mgrid[0:S, 0:S]/S; e = np.minimum(np.minimum(x_, 1-x_), np.minimum(y_, 1-y_)); k = np.clip((.07+.03*nz(7)-e)*12, 0, 1)*.7+np.clip(nz(26)-1.5, 0, 1)*.5*np.clip(1-e*4, 0, 1); save('kaga23', np.array([112, 106, 96.])*(1+.012*nz(4)+.04*nz(80))[..., None]*(1-k[..., None])+np.array([40, 48, 54.])*k[..., None], .12, .3)
if need('conk23'):      # 雨の跡の残る、屋上のコンクリート
    h = nz(3)*.5+nz(9)*.3+nz(40)*.15+nz(150)*.15; h = h*.4+nz(90)*.5; c = np.array([92, 97, 95.])*(1+.10*h)[..., None]; w = np.clip(nz(16, 150)*.6+nz(60)*.6-.3, 0, 1)[..., None]; c = c*(1-.09*w); m = np.zeros((S, S), np.uint8); r = np.random.default_rng(5)
    for _ in range(7):
        p = np.array([r.uniform(0, S), r.uniform(0, S)]); q = [p.copy()]; a_ = r.uniform(0, 6.28)
        for _ in range(16): a_ += r.normal(0, .45); p += np.array([math.cos(a_), math.sin(a_)])*22; q.append(p.copy())
        cv2.polylines(m, [np.array(q, np.int32)], False, int(r.uniform(110, 220)), 2, cv2.LINE_AA)
    g_ = np.zeros((S, S), np.float32); g_[:5] = g_[-5:] = 1; g_[:, :5] = g_[:, -5:] = 1; c = c*(1-.5*(m/255.)[..., None])*(1-.55*g_[..., None]); save('conk23', c, .92, 4)
if need('kiri23'): save('kiri23', np.array([104, 84, 66.])*(1+.10*nz(40)+.14*nz(130))[..., None], 1., .2)      # 町を沈めている霧
if need('kage23'): save('kage23', np.array([52, 42, 34.])*(1+.06*nz(6))[..., None], 1., .5)      # 灯りの無い町の影
if need('tsuki23'):      # 月の面
    m = np.zeros((S, S), np.float32)
    for x, y, a, b, w in ((.36, .34, .13, .10, .9), (.58, .30, .09, .08, .8), (.68, .44, .08, .10, .7), (.30, .52, .10, .14, .8), (.44, .58, .08, .06, .5), (.62, .66, .07, .05, .4), (.40, .74, .05, .04, .35)): cv2.ellipse(m, (int(x*S), int(y*S)), (int(a*S), int(b*S)), 20, 0, 360, w, -1)
    m = cv2.GaussianBlur(m, (0, 0), S*.022); m = np.clip(m*(1+.35*nz(14))+.10*nz(5)*(m > .05), 0, 1.2)[..., None]; save('tsuki23', np.array([196, 226, 236.])*(1-.17*m), 1., .2)
if need('mat23'): y_, x_ = np.mgrid[0:S, 0:S]; save('mat23', np.array([128, 148, 154.])*(1+.05*np.sin(x_*.55)*np.sin(y_*.55)+.08*nz(4)+.05*nz(70)-.16*np.clip(nz(8)-.6, 0, 1))[..., None], .95, 4)      # 体操のマットの帆布
# ---------------- 階段の間
W, D, HH = 3.6, 20., 5.6; cx, cy = KA; g = GG(); random.seed(231); y0, y1 = -214.-cy, -194.-cy; s0, s1 = ST0-cy, ST1-cy
fl(g, -W/2, W/2, y0, s0); fl(g, -W/2, W/2, s1, y1, UP); ten(g, -W/2, W/2, y0, y1, HH, 1.)
for q in (-1, 1):      # 両の壁。腰板は、階段に沿って上がる
    x = q*W/2; kosi(g, x, (y0+s0)/2, s0-y0, True, .95, -q); kabe(g, x, (y0+s0)/2, s0-y0, True, .95, HH); u = random.random()
    wall(g, 'kabe21', (x, s0), (x, y1), .95, HH, ((u, .4), (u+(y1-s0)/2.4, .4+(HH-.95)/2.4)))
    g['kosi21'] += [quad([(x-q*.012, s0, 0), (x-q*.012, s1, UP), (x-q*.012, s1, UP+.95), (x-q*.012, s0, .95)], [(0, 0), (s1-s0, 0), (s1-s0, .86), (0, .86)], 'kosi21', True), quad([(x-q*.012, s1, UP), (x-q*.012, y1, UP), (x-q*.012, y1, UP+.95), (x-q*.012, s1, UP+.95)], [(0, 0), (y1-s1, 0), (y1-s1, .86), (0, .86)], 'kosi21', True)]
    a = math.atan2(UP, s1-s0); ln = math.hypot(UP, s1-s0); B(g, (x-q*.03, (s0+s1)/2, UP/2+.95), (.07, ln, .07), al=1, rot=(a, 0, 0)); B(g, (x-q*.13, (s0+s1)/2, UP/2+.86), (.06, ln+.5, .07), 'tsuku21', 1, (a, 0, 0), .012); B(g, (x-q*.03, (s0+s1)/2, UP/2+.10), (.05, ln, .22), al=1, rot=(a, 0, 0)); B(g, (x-q*.03, (s1+y1)/2, UP+.95), (.07, y1-s1, .07), al=1)
    for k in range(5): y = s0+.2+(s1-s0-.4)*k/4; z = (y-s0)/(s1-s0)*UP; g['iron'].append(bx((x-q*.07, y, z+.83), (.12, .03, .03), 'iron'))
    [hasira(g, x, y, HH, .15) for y in (y0, s0-.1, s1+.1, y1)]; keta(g, x, 0, D, True, (HH-.06, UP+.95))
kosi(g, 0, y0, W, False, .95); kabe(g, 0, y0, W, False, .95, HH); [to(g, q*.5, y0+.04, 1.02, 2.12, False) for q in (-1, 1)]; [hasira(g, q*1.07, y0+.03, 2.3, .12) for q in (-1, 1)]; keta(g, 0, y0+.03, W, False, (2.19, UP+.95))      # 手前：宿直室の側の戸
kabe(g, 0, y1, W, False, UP+2.3, HH); keta(g, 0, y1-.03, W, False, (UP+2.24,)); [(hasira(g, q*1.07, y1-.03, UP+2.3, .12), kosi(g, q*1.45, y1, .72, False, UP+.95, -1), kabe(g, q*1.45, y1, .72, False, UP+.95, HH)) for q in (-1, 1)]; g['yami'] += [bx((0, y1+1.6, UP+1.1), (2.2, .05, 2.4), 'yami'), *[bx((q*1.08, y1+.8, UP+1.1), (.05, 1.6, 2.4), 'yami') for q in (-1, 1)]]; fl(g, -1.07, 1.07, y1, y1+1.6, UP)      # 奥：次の階の、暗い口
for z0, y in ((1.15, y0+2.2), (UP+1.1, y1-2.4)): B(g, (-W/2+.05, y, z0-.03), (.16, 1.9, .06), al=1); [sash(g, -W/2+.03+q*.02, y+q*.46, .92, z0, z0+1.5, True, 2, 3, V23) for q in (-1, 1)]; [B(g, (-W/2+.03, y, z), (.12, 1.96, .09), al=1) for z in (z0-.04, z0+1.54)]; [B(g, (-W/2+.03, y+q*.95, z0+.75), (.12, .09, 1.6), al=2) for q in (-1, 1)]
TOBAN = (cx+W/2-.03, cy+y0+2.3); B(g, (W/2-.03, y0+2.3, 1.62), (.03, 1.5, .84), 'koku21', 1); [B(g, (W/2-.045, y0+2.3, 1.62+q*.43), (.05, 1.6, .05), al=1) for q in (-1, 1)]; [B(g, (W/2-.045, y0+2.3+q*.78, 1.62), (.05, .05, .9), al=2) for q in (-1, 1)]      # 掃除当番の板（字は画面側で載せる）
for i in range(12): y = y0+1.35+i*.17; g['mat23'].append(quad([(W/2-.05, y-.07, .98), (W/2-.05, y+.07, .98), (W/2-.07, y+.075, .70), (W/2-.07, y-.075, .70)], [(0, 0), (.12, 0), (.12, .2), (0, .2)], 'mat23', True))      # ぞうきん。十二枚
g['iron'].append(tube([(W/2-.05, y0+1.2, .985), (W/2-.05, y0+3.4, .985)], .006, 'iron', 5))
KGM = (cx-W/2+.05, ST1-.9); B(g, (-W/2+.04, ST1-.9-cy, UP+1.25), (.05, .62, .92), al=2); g['kaga23'].append(quad([(-W/2+.07, ST1-.9-cy-.26, UP+.84), (-W/2+.07, ST1-.9-cy+.26, UP+.84), (-W/2+.07, ST1-.9-cy+.26, UP+1.66), (-W/2+.07, ST1-.9-cy-.26, UP+1.66)], [(0, 0), (1, 0), (1, 1), (0, 1)], 'kaga23', True))      # 小さな鏡
bl('Kaidan23', g); put('Kaidan23', cx, cy, 0)
for nm, mt in (('DanA23', 'hoko23'), ('DanB23', 'yuka21')):      # 一段。A=ほこりと足あと　B=何も無い、磨いたような段
    for v in range(4 if nm == 'DanA23' else 1):
        g = GG(); w = W/2-.02; z = RISE; B(g, (0, STEP/2, z-.022), (2*w, STEP+.03, .044), 'ki21', 0); B(g, (0, .02, (z-.044)/2), (2*w, .03, z-.044), 'kosi21', 0); P = [(-w, -.014, z+.002), (w, -.014, z+.002), (w, STEP+.01, z+.002), (-w, STEP+.01, z+.002)]
        g[mt].append(quad(P, [(0, 1-(v+.96)/4), (1, 1-(v+.96)/4), (1, 1-(v+.04)/4), (0, 1-(v+.04)/4)] if v or nm == 'DanA23' else [(0, 0), (.285, 0), (.285, 2.5), (0, 2.5)], mt)); bl(nm+(str(v) if nm == 'DanA23' else ''), g)
for i in range(NS): LOOK and i == 8 or put(f'DanA23{i % 4}', cx, ST0+i*STEP, i*RISE)
put('DanB23', cx, ST0+8*STEP, 8*RISE)      # ほこりの無い一段は、画面側で当たりの段へ動かし、そこの DanA23 を隠す
denki(cx, -210.6, HH-.9, True, 10, 1.0); denki(cx, -197.4, HH, True, 10, 1.0); put('Bake21', cx+W/2-.20, -213.0, 0, 90); put('Bake21', cx+W/2-.20, -212.6, 0, 90)
solid((cx, 0, 0, 0), (0, -211, -1), (W+3, 9.8, 2), 'Floor'); solid((cx, 0, 0, 0), (0, -197, UP-1), (W+3, 8, 2), 'Floor'); [solid((cx, 0, 0, 0), (0, ST0+(i+.5)*STEP, (i+1)*RISE-.5), (W, STEP, 1.0), 'Floor') for i in range(NS)]; [solid((cx, cy, 0, 0), (q*(W/2+.25), 0, HH/2), (.5, D+1, HH), 'House') for q in (-1, 1)]; [solid((cx, 0, 0, 0), (0, y, HH/2), (W+1, .5, HH), 'House') for y in (-214.25, -193.7)]
# ---------------- 二階の廊下：一章の廊下と同じ一間を、夜の窓で七つ
cx, cy = RK; R, L_, HH, N = 2.1, 4.0, 3.2, 7; random.seed(232); _r = _l('def rou(').replace("mado(g, -R, q*L_/4, L_/2-.15, True, HH, 1)", "mado(g, -R, q*L_/4, L_/2-.15, True, HH, 1, V23)"); exec(_r)
bl('RouA23', rou(0)); bl('RouB23', rou(1))
for i in range(N): y = cy+(i-(N-1)/2)*L_; put('RouB23' if i in (1, 4) else 'RouA23', cx, y, 0); denki(cx, y, HH, i in (0, 3, 6), 12, 1.0)
g = GG()
for q in (-1, 1): kosi(g, 0, q*N*L_/2, 2*R, False, .95, -q); kabe(g, 0, q*N*L_/2, 2*R, False, .95, HH); [to(g, s_*.5, q*(N*L_/2-.04), 1.02, 2.12, False) for s_ in (-1, 1)]; [hasira(g, s_*1.05, q*(N*L_/2-.03), 2.3, .12) for s_ in (-1, 1)]; keta(g, 0, q*(N*L_/2-.03), 2.2, False, (2.19,))
bl('RouZ23', g); put('RouZ23', cx, cy, 0); shell(cx, cy, 2*R, N*L_, HH); [put('Bake21', cx+R-.19, cy+y, .98, 90) for y in (-8+1.0, -8+1.42, 4+1.0)]
# ---------------- 鏡の踊り場：奥の壁に、同じ枠の大きな鏡が三枚。一枚だけは鏡ではなく、向こうの廊下が見える窓
cx, cy = KG; W, D, HH = 9.6, 9., 3.6; g = GG(); random.seed(233); MX = (-3.0, 0., 3.0); MW, MZ0, MZ1, MD = 1.7, .34, 2.74, 2.3; fl(g, -W/2, W/2, -D/2, D/2); ten(g, -W/2, W/2, -D/2, D/2, HH, .9)
for q in (-1, 1): [mado(g, q*W/2, y, D/3-.17, True, HH, -q, V23) for y in (-D/3, 0, D/3)]; [hasira(g, q*W/2, y, HH, .17) for y in np.linspace(-D/2, D/2, 4)]; keta(g, q*W/2, 0, D, True, (HH-.06,))
kosi(g, 0, -D/2, W, False, .95); kabe(g, 0, -D/2, W, False, .95, HH); [to(g, q*.5, -D/2+.04, 1.02, 2.12, False) for q in (-1, 1)]; [hasira(g, q*1.07, -D/2+.03, 2.3, .12) for q in (-1, 1)]; keta(g, 0, -D/2+.03, W, False, (2.19, HH-.06))
e = [-W/2]+[v for x in MX for v in (x-MW/2, x+MW/2)]+[W/2]
for a, b in zip(e[::2], e[1::2]): kosi(g, (a+b)/2, D/2, b-a, False, .95, -1); kabe(g, (a+b)/2, D/2, b-a, False, .95, HH)
keta(g, 0, D/2-.02, W, False, (HH-.06,))
for x in MX: wall(g, 'kosi21', (x-MW/2, D/2), (x+MW/2, D/2), 0, MZ0, ((0, 0), (1.5, .3))); kabe(g, x, D/2, MW, False, MZ1, HH)
bl('Odori23', g); put('Odori23', cx, cy, 0)
g = GG()      # 枠と、その向こう：短い廊下。奥の壁に貼り紙（字は画面側）
for q in (-1, 1): B(g, (q*(MW/2+.04), -.05, (MZ0+MZ1)/2), (.14, .12, MZ1-MZ0+.28), 'tsuku21', 2, b=.012); wall(g, 'kabe21', (q*MW/2, 0), (q*MW/2, MD), 1.1, MZ1+.1, ((0, 0), (1, .7))); wall(g, 'kosi21', (q*MW/2, 0), (q*MW/2, MD), 0, 1.1, ((0, 0), (2, 1)))
[B(g, (0, -.05, z), (MW+.3, .13, .14), 'tsuku21', 0, b=.012) for z in (MZ0-.05, MZ1+.05)]; fl(g, -MW/2, MW/2, 0, MD, .02); fl(g, -MW/2, MW/2, 0, MD, MZ1+.08, 'ten21', False); wall(g, 'kosi21', (-MW/2, MD), (MW/2, MD), 0, 1.0, ((0, 0), (1.5, .9))); wall(g, 'kabe21', (-MW/2, MD), (MW/2, MD), 1.0, MZ1+.1, ((.2, .1), (.9, .8))); B(g, (0, MD-.03, 1.0), (MW, .05, .06), al=0); B(g, (0, MD-.02, 1.75), (1.16, .02, .80), 'shoji', 0); [g['shin21'].append(bx((q*.52, MD-.035, 2.08), (.03, .02, .03), 'shin21')) for q in (-1, 1)]
bl('Kagami23', g); g = GG(); g['kaga23'].append(quad([(-MW/2+.02, 0, MZ0), (MW/2-.02, 0, MZ0), (MW/2-.02, 0, MZ1), (-MW/2+.02, 0, MZ1)], [(0, 0), (1, 0), (1, 1), (0, 1)], 'kaga23', True)); bl('Men23', g)      # 鏡の面は、別の部品（画面側で透かす）
for x in MX: put('Kagami23', cx+x, cy+D/2, 0); put('Men23', cx+x, cy+D/2-.02, 0)
g = GG(); B(g, (0, 0, 0), (1.5, .02, .62), 'shoji', 0); [g['shin21'].append(bx((q*.69, -.015, .25), (.03, .02, .03), 'shin21')) for q in (-1, 1)]; bl('Hari23', g); HARI = (cx+2.9, cy-D/2+.06); put('Hari23', *HARI, 1.72, 180)      # 後ろの壁の、本物の貼り紙
denki(cx-2.4, cy, HH, True, 10, 1.0); denki(cx+2.4, cy, HH, False); shell(cx, cy, W, D, HH)
# ---------------- 用具置き場
cx, cy = YG; W, D, HH = 14., 14., 4.4; g = GG(); random.seed(234); r = random.Random(234); heya(g, W, D, HH, [(-3.4, 2.0), (0, 2.0), (3.4, 2.0)], 0, 'kabe21', V23); [B(g, (0, y, HH-.16), (W, .16, .22), al=0) for y in (-4.6, 0, 4.6)]
bl('Yogu23', g); put('Yogu23', cx, cy, 0); shell(cx, cy, W, D, HH); b = lambda x, y, w, d, h_, yaw=0: solid((cx+x, cy+y, 0, yaw), (0, 0, h_/2), (w, d, h_), 'Block')
def matto(n, m=8):      # 積んだ体操のマット。角は丸く、少しずつずれる
    g = GG(); rr = random.Random(n)
    for i in range(n): o = bx((rr.gauss(0, .035), rr.gauss(0, .03), .06+i*.115), (2.3, 1.22, .11), 'mat23', .03, (0, 0, rr.gauss(0, .018)), 1.1, 0); g['mat23'].append(o); [g['tsuku21'].append(bx((q*1.17+o.location.x*0, p*.36, .06+i*.115), (.05, .10, .03), 'tsuku21', .008)) for q in (-1, 1) for p in (-1, 1)]
    return g
bl('MatA23', matto(7)); bl('MatB23', matto(3)); g = GG()      # 巻いたマット
P = [(.10+.030*t, t) for t in np.linspace(0, 5*math.pi, 64)]; V = [((a*math.cos(t)), q*.60, .58+a*math.sin(t)) for a, t in P for q in (-1, 1)]; o = mesh('mk', V, [(i*2, i*2+1, i*2+3, i*2+2) for i in range(len(P)-1)], mat=M('mat23')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x/1.1+c.z/1.1, c.y/1.1)); mo = o.modifiers.new('s', 'SOLIDIFY'); mo.thickness = .05; bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier='s'); g['mat23'].append(o); bl('MatC23', g)
g = GG(); w = .55      # 球かご：鉄の枠と、中の白い球
for z in (.18, .55, .95): g['iron'].append(tube([(w*a, w*c, z) for a, c in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))], .014, 'iron', 5))
[g['iron'].append(tube([(w*a, w*c, .08), (w*a, w*c, .95)], .016, 'iron', 5)) for a in (-1, -.5, 0, .5, 1) for c in (-1, 1)]; [g['iron'].append(tube([(w*c, w*a, .18), (w*c, w*a, .95)], .012, 'iron', 5)) for a in (-.5, 0, .5) for c in (-1, 1)]; [g['yami'].append(bx((w*a, w*c, .05), (.05, .10, .10), 'yami', .01)) for a in (-1, 1) for c in (-1, 1)]; B(g, (0, 0, .18), (2*w, 2*w, .02), 'tsuku21', 0)
def kyu(g, x, y, z, q=.105, m='shoji'): bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=q); o = bpy.context.view_layer.objects.active; o.location = (x, y, z); o.data.materials.clear(); o.data.materials.append(M(m)); bpy.ops.object.shade_smooth(); uvs(o, lambda u, v, c, p: (c.x/.9, c.z/.9)); g[m].append(o)
for z, k in ((.30, 4), (.49, 4), (.67, 3)): [kyu(g, (i-(k-1)/2)*.235+r.gauss(0, .01), (j-(k-1)/2)*.235+r.gauss(0, .01), z, .112) for i in range(k) for j in range(k)]
bl('Kago23', g); g = GG(); kyu(g, 0, 0, .112, .112); bl('Tama23', g); g = GG()      # 平均台
B(g, (0, 0, .34), (4.2, .11, .12), 'tsuku21', 0, b=.012); [(B(g, (q*1.6, 0, .17), (.08, .10, .30), al=2), B(g, (q*1.6, 0, .03), (.12, .62, .06), al=1)) for q in (-1, 1)]; bl('Dai23', g); g = GG()      # ふみ切り板
V = [(x, y, z) for x in (-.32, .32) for y, z in ((-.55, .03), (.55, .22), (.55, .18), (-.55, 0))]; o = mesh('mk', V, [(0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0), (0, 1, 2, 3), (7, 6, 5, 4)], mat=M('tsuku21')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x/1.4, c.y/1.4)); g['tsuku21'].append(o); B(g, (0, .5, .09), (.6, .06, .18), 'ki21', 0); bl('Fumi23', g)
# 奥の壁ぎわ：旗の竿立て・輪・巻いた綱・棚
g = GG(); B(g, (0, 0, .98), (2.6, .42, .05), 'tsuku21', 0); B(g, (0, 0, .50), (2.6, .42, .04), 'tsuku21', 0); B(g, (0, 0, .08), (2.6, .42, .04), 'tsuku21', 0); [B(g, (q*1.28, 0, .55), (.06, .44, 1.1), 'tsuku21', 2) for q in (-1, 0, 1)]
[kyu(g, -1.05+i*.27, r.gauss(0, .03), .63, .11) for i in range(4)]; [g['akab21' if i % 2 else 'shoji'].append(lathe([(0, .001), (.005, .17), (.04, .16), (.30+.02*(i % 2), .03), (.32, .001)], 14, 'akab21' if i % 2 else 'shoji', .5, (.25+i*.36, 0, 1.005))) for i in range(3)]      # 球と、走る目じるしの三角
for i in range(3): g['straw'].append(tube([(.35+.0*i+(.26-.02*i)*math.cos(t_), (.17)*math.sin(t_), .14+i*.06+.004*t_) for t_ in np.linspace(0, 6.28, 25)], .032, 'straw', 7))
[g['shoji'].append(bx((-.9+i*.30, 0, .17), (.20, .32, .14), 'shoji', .02)) for i in range(3)]; bl('Tana23', g); g = GG()
for i in range(5): R_ = .42; x0 = -1.0+i*.5; g['tsuku21' if i % 2 else 'akab21'].append(tube([(x0+R_*math.sin(t_), -.03-.012*i, 2.0-R_+R_*math.cos(t_)) for t_ in np.linspace(0, 6.283, 29)], .014, 'tsuku21' if i % 2 else 'akab21', 6)); g['iron'].append(tube([(x0, .02, 2.0), (x0, -.10, 2.0), (x0, -.11, 2.04)], .008, 'iron', 5))
bl('Wa23', g); g = GG()      # 走り高跳びの柱と竿・玉入れの籠
for q in (-1, 1): B(g, (q*1.1, 0, 1.0), (.07, .07, 2.0), 'tsuku21', 2); B(g, (q*1.1, 0, .04), (.10, .60, .08), al=1); B(g, (q*1.1, 0, .04), (.50, .10, .08), al=0)
g['shoji'].append(tube([(-1.15, -.06, 1.25), (1.15, -.06, 1.25)], .016, 'shoji', 6)); bl('Taka23', g); g = GG(); g['tsuku21'].append(tube([(0, 0, 0), (0, 0, 3.1)], .035, 'tsuku21', 8)); [B(g, (0, 0, .05), s_, al=k_) for s_, k_ in (((.9, .09, .09), 0), ((.09, .9, .09), 1))]; n_ = 12
[g['straw'].append(tube([(.17*math.cos(a), .17*math.sin(a), 2.95), (.30*math.cos(a+s_*.5), .30*math.sin(a+s_*.5), 3.5)], .010, 'straw', 4)) for s_ in (-1, 1) for a in np.linspace(0, 6.283, n_+1)[:-1]]; [g['straw'].append(tube([(w_*math.cos(a), w_*math.sin(a), z_) for a in np.linspace(0, 6.283, 21)], .016, 'straw', 5)) for w_, z_ in ((.17, 2.95), (.235, 3.22), (.30, 3.5))]; bl('Kagot23', g)
for n_, x, y, a, s_ in (('MatA23', -5.2, 5.2, 88, (1.3, 2.4, .8)), ('MatB23', -5.3, 1.9, 93, (1.3, 2.4, .4)), ('MatC23', 5.7, 5.6, 20, (1.3, 1.3, 1.1)), ('MatC23', 5.9, 4.2, -8, (1.2, 1.3, 1.1)), ('Kago23', 5.7, 1.6, 4, (1.2, 1.2, 1)), ('Kago23', 5.6, .2, -7, (1.2, 1.2, 1)), ('Tana23', -2.2, 6.7, 0, (2.7, .5, 1.1)), ('Wa23', 2.3, 6.95, 0, None), ('Taka23', 2.4, 6.55, 3, (2.6, .6, 1.4)), ('Kagot23', 6.2, 2.9, 0, (.6, .6, 2)), ('Kagot23', -6.2, -.4, 30, (.6, .6, 2)), ('Dai23', 6.1, -4.2, 90, (.3, 4.2, .5)), ('Fumi23', -5.6, -2.6, 120, (.9, .9, .25)), ('Fumi23', -5.9, -4.4, 84, (.9, .9, .25))): put(n_, cx+x, cy+y, 0, a); s_ and b(x, y, *s_)
for x, y in ((3.9, 2.6), (-3.8, .4), (4.5, -1.2), (-4.2, -5.6), (2.8, 5.9)): put('Tama23', cx+x, cy+y, 0, r.uniform(0, 360))
[denki(cx+x, cy+y, HH-.3, (x, y) in ((-3, -3), (3, 3)), 13, 1.2) for x in (-3, 3) for y in (-3, 3)]
# ---------------- 屋上の戸の前：左に、名札を掛ける板（釘は十三本、札は十二枚）
cx, cy = TO; W, D, HH = 5.4, 6., 3.2; g = GG(); random.seed(235); fl(g, -W/2, W/2, -D/2, D/2); ten(g, -W/2, W/2, -D/2, D/2, HH, .9)
for q in (-1, 1): kosi(g, q*W/2, 0, D, True, .95, -q); kabe(g, q*W/2, 0, D, True, .95, HH); [hasira(g, q*W/2, y, HH, .15) for y in np.linspace(-D/2, D/2, 3)]; keta(g, q*W/2, 0, D, True, (HH-.06,))
for q in (-1, 1): [(kosi(g, s_*(W/2+1.02)/2, q*D/2, W/2-1.02, False, .95, -q), kabe(g, s_*(W/2+1.02)/2, q*D/2, W/2-1.02, False, .95, HH), hasira(g, s_*1.07, q*(D/2-.01), HH, .14)) for s_ in (-1, 1)]; kabe(g, 0, q*D/2, 2.04, False, 2.28, HH); keta(g, 0, q*(D/2-.02), W, False, (2.24, HH-.06))
[to(g, q*.5, -D/2+.04, 1.02, 2.18, False) for q in (-1, 1)]; BAN = (cx-1.72, cy+D/2-.05); B(g, (-1.78, D/2-.04, 1.56), (1.30, .035, .96), 'tsuku21', 0, b=.008); [B(g, (-1.78, D/2-.06, 1.56+q*.49), (1.38, .05, .05), al=0) for q in (-1, 1)]; [B(g, (-1.78+q*.67, D/2-.06, 1.56), (.05, .05, 1.0), al=2) for q in (-1, 1)]
KUGI = [(-1.78+(i-3)*.168, 1.90) for i in range(7)]+[(-1.78+(i-2.5)*.168, 1.44) for i in range(6)]; AKI = 9      # 釘の所。十番目だけ、札が無い
for i, (x, z) in enumerate(KUGI): g['iron'].append(tube([(x, D/2-.055, z), (x, D/2-.095, z+.004)], .005, 'iron', 5)); i == AKI or (B(g, (x, D/2-.075, z-.145), (.082, .012, .27), 'kosi21', 2, (0, random.gauss(0, .03), 0), .003))
x, z = KUGI[AKI]; B(g, (x, D/2-.062, z-.145), (.084, .006, .27), 'shoji', 2)      # 空いた釘の下だけ、日に焼けていない
bl('Mae23', g); put('Mae23', cx, cy, 0); denki(cx, cy, HH, True, 10, 1.0); shell(cx, cy, W, D, HH); g = GG()
for q in (-1, 1): B(g, (q*.5, 0, 1.09), (1.0, .05, 2.18), 'mel21', 2, b=.01); [B(g, (q*.5, -.035, z), (.72, .03, .76), 'mel21', 2, b=.012) for z in (.58, 1.58)]; g['iron'].append(bx((q*.10, -.07, 1.05), (.04, .05, .18), 'iron', .008))
bl('To23', g); put('To23', cx, cy+D/2-.02, 0); g = GG(); B(g, (0, 0, 0), (.082, .012, .27), 'tsuku21', 2, b=.003); bl('Fuda23', g); put('Fuda23', cx+KUGI[AKI][0], cy+D/2-.085, KUGI[AKI][1]-.145)      # およう の名札。掛けるまでは隠す
# ---------------- 屋上：低い手すり壁と高い柵。手前に階段室、奥に水の桶。まわりは霧の海
cx, cy = RF; W, D = 25., 27.; g = GG(); random.seed(236); flat(g, 'conk23', -W/2, W/2, -D/2, D/2, 0, sc=3.4)
for q in (-1, 1):
    for side, a, ln in ((True, W/2, D), (False, D/2, W)):
        c = lambda u, v, z: (q*(a+v), u, z) if side else (u, q*(a+v), z); s_ = lambda u, v, z: (v, u, z) if side else (u, v, z); B(g, c(0, .12, .40), s_(ln+.5, .24, .80), 'conk23', 1 if side else 0); B(g, c(0, .12, .83), s_(ln+.6, .36, .09), 'conk23', 1 if side else 0, b=.01); nn = round(ln/2.2)
        for i in range(nn+1): u = -ln/2+ln*i/nn; g['iron'].append(bx(c(u, .12, 1.75), s_(.07, .07, 1.9), 'iron'))
        for z in (1.02, 2.62): g['iron'].append(bx(c(0, .12, z), s_(ln, .05, .05), 'iron'))
        for i in range(round(ln/.20)): u = -ln/2+.1+i*.20; g['iron'].append(bx(c(u, .12, 1.82), s_(.018, .018, 1.6), 'iron'))
bl('Okujo23', g); put('Okujo23', cx, cy, 0); g = GG()      # 階段室
PW, PD, PH = 5.0, 3.6, 2.9; y = -D/2+PD; [wall(g, 'conk23', *p, 0, PH, ((0, 0), (1.4, .85))) for p in (((-PW/2, y), (-1.05, y)), ((1.05, y), (PW/2, y)), ((-PW/2, -D/2), (-PW/2, y)), ((PW/2, -D/2), (PW/2, y)))]; wall(g, 'conk23', (-1.05, y), (1.05, y), 2.28, PH, ((0, 0), (.6, .2))); B(g, (0, y-PD/2+.1, PH+.08), (PW+.6, PD+.5, .18), 'conk23', 0, b=.015); [B(g, (q*1.10, y+.02, 1.14), (.12, .16, 2.3), 'mel21', 2) for q in (-1, 1)]; B(g, (0, y+.02, 2.30), (2.3, .16, .12), 'mel21', 0); g['yami'] += [bx((0, y-1.0, 1.14), (2.1, .05, 2.3), 'yami'), *[bx((q*1.05, y-.5, 1.14), (.05, 1.0, 2.3), 'yami') for q in (-1, 1)]]
g['iron'].append(tube([(0, y+.02, 2.72), (0, y+.18, 2.76), (0, y+.26, 2.68)], .012, 'iron', 6)); bl('Koya23', g); put('Koya23', cx, cy, 0); LIGHT.append((cx, cy+y+.5, 2.6, 9, 1.0)); put('DenA21', cx, cy+y+.27, 2.45, 0, 0, .7); [solid((cx, cy, 0, 0), c, s_, 'House') for c, s_ in (((0, y-PD/2, PH/2), (PW, PD, PH)),)]
g = GG(); z = 1.9; [B(g, (p*.95, q*.95, z/2), (.14, .14, z), 'mel21', 2) for p in (-1, 1) for q in (-1, 1)]; [B(g, (0, q*.95, z*.5), (2.0, .07, .07), 'mel21', 0) for q in (-1, 1)]; [B(g, (q*.95, 0, z*.5), (.07, 2.0, .07), 'mel21', 1) for q in (-1, 1)]; B(g, (0, 0, z+.05), (2.3, 2.3, .12), 'ki21', 0); nb = 26      # 水の桶：板を鉄の輪で締めた、古い形
for i in range(nb): a = 2*math.pi*i/nb; g['plank' if False else 'tsuku21'].append(bx((1.06*math.cos(a), 1.06*math.sin(a), z+1.0), (.07, 2*math.pi*1.06/nb*1.03, 1.8), 'tsuku21', .006, (0, 0, a), 1.4, 2))
[g['iron'].append(tube([(1.11*math.cos(t), 1.11*math.sin(t), z+h_) for t in np.linspace(0, 2*math.pi, 33)], .022, 'iron', 5)) for h_ in (.35, 1.0, 1.65)]; g['mel21'].append(lathe([(z+1.9, 1.22), (z+1.96, 1.22), (z+2.35, .12), (z+2.40, .001)], 26, 'mel21', .8)); g['iron'].append(tube([(1.0, -.3, z+.1), (1.0, -.3, .3), (1.3, -.3, .1), (2.2, -.3, .1)], .045, 'iron', 7))
TANK = (cx+9.0, cy+10.2); bl('Oke23', g); put('Oke23', *TANK, 0, 0); solid((*TANK, 0, 0), (0, 0, 1.5), (2.5, 2.5, 3), 'Block'); g = GG()      # 空気抜きの、曲がった管
g['mel21'] += [tube([(0, 0, 0), (0, 0, .75), (.05, 0, .92), (.20, 0, 1.0), (.38, 0, .96)], .10, 'mel21', 10), lathe([(0, .19), (.06, .19), (.10, .12)], 14, 'mel21', .5)]; bl('Kuda23', g)
for x, y, a in ((-9.6, 9.4, 30), (-10.2, 7.8, 200), (10.3, -3.2, 140)): put('Kuda23', cx+x, cy+y, 0, a); solid((cx+x, cy+y, 0, 0), (0, 0, .5), (.4, .4, 1), 'Block')
for x, y, n_, a in ((-10.0, -9.8, 'Tsuku21', 20), (-10.9, -10.5, 'Isu21', 200), (-9.2, -10.9, 'Isu21', 70)): put(n_, cx+x, cy+y, 0, a)      # 置き去りの机と椅子
solid((-10, -10.4, 0, 0), (0, 0, .5), (2.2, 1.7, 1), 'Block'); solid((cx, cy, 0, 0), (0, 0, -1), (W+4, D+4, 2), 'Floor'); [solid((cx, cy, 0, 0), (q*(W/2+.15), 0, 2), (.5, D+1, 4), 'House') for q in (-1, 1)]; [solid((cx, cy, 0, 0), (0, q*(D/2+.15), 2), (W+1, .5, 4), 'House') for q in (-1, 1)]
# まわり：霧の海に沈んだ、灯りの一つも無い町。屋根と電柱の影だけ。東の空に月
r = random.Random(239); g = GG(); n_ = 0
def ie23(g, x, y, z, w, d, h_, a):      # 家の影：切妻の屋根だけ
    c_, s_ = math.cos(a), math.sin(a); P = lambda u, v, q: (x+u*c_-v*s_, y+u*s_+v*c_, q); V = [P(u, v, q) for u in (-w/2, w/2) for v, q in ((-d/2, z), (d/2, z), (0, z+h_))]+[P(u*.92, v*.84, q) for u in (-w/2, w/2) for v in (-d/2, d/2) for q in (-6.4, z+.1)]
    o = mesh('mk', V, [(0, 3, 5, 2), (4, 1, 2, 5), (0, 2, 1), (3, 4, 5), (0, 1, 4, 3), (6, 7, 11, 10), (8, 12, 13, 9), (6, 8, 9, 7), (10, 11, 13, 12)], mat=M('kage23')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x/3, c.y/3)); g['kage23'].append(o)
while n_ < 74:
    t_, q = r.uniform(0, 6.283), 25+37*r.random()**.8; x, y = q*math.cos(t_), q*math.sin(t_)
    if abs(x) < 19 and abs(y) < 20 or abs(x-8) < 9 and 0 < y < 38: continue      # 鳥居のまわりは、校庭
    ie23(g, x, y, -3.6+r.uniform(-.4, 1.1)+(q-25)*.075, r.uniform(6, 10), r.uniform(4.6, 6.4), r.uniform(1.3, 2.2), round(t_/1.571)*1.571+r.gauss(0, .14)); n_ += 1
for i in range(13): t_ = i*6.283/13+.2; q = 27+r.uniform(0, 16); x, y = q*math.cos(t_), q*math.sin(t_); h_ = r.uniform(1.0, 2.6); g['kage23'].append(tube([(x, y, -9), (x, y, h_)], .13, 'kage23', 6)); [g['kage23'].append(bx((x, y, h_-k_), (1.7, .12, .12), 'kage23', 0, (0, 0, t_+1.57))) for k_ in (.35, .85)]
for p_, s_ in ((-1, -1), (1, -1), (1, 1), (-1, 1)): g['kage23'].append(tube([(-31+p_*1.5, 21+s_*1.5, -9), (-31+p_*.7, 21+s_*.7, 3.0)], .12, 'kage23', 6))      # 火の見やぐら
g['kage23'] += [bx((-31, 21, 3.0), (2.4, 2.4, .2), 'kage23'), lathe([(4.6, 1.9), (5.9, .05)], 4, 'kage23', 1, (-31, 21, 0)), *[bx((-31+p_*.7, 21+s_*.7, 3.9), (.12, .12, 1.6), 'kage23') for p_ in (-1, 1) for s_ in (-1, 1)]]
flat(g, 'kiri23', -95, 95, -95, 95, -4.6, sc=40); bl('Machi23', g); put('Machi23', cx, cy, 0); g = GG(); o = mesh('mk', [(4.6*math.cos(k*math.pi/20), 0, 4.6*math.sin(k*math.pi/20)) for k in range(40)], [tuple(range(40))], mat=M('tsuki23')); ul = o.data.uv_layers.new(); [setattr(ul.data[l_.index], 'uv', (.5+o.data.vertices[l_.vertex_index].co.x/9.3, .5+o.data.vertices[l_.vertex_index].co.z/9.3)) for l_ in o.data.loops]; g['tsuki23'].append(o); bl('Tsuki23', g); put('Tsuki23', cx+20, cy+76, 27, -14, 18)
g = GG(); TR = (cx+8.0, cy+26.); g['kosi21'] += [tube([(q*1.55, 0, -4.8), (q*1.35, 0, .1)], .17, 'kosi21', 10) for q in (-1, 1)]; B(g, (0, 0, -1.0), (3.5, .18, .24), 'kosi21', 0, b=.02)      # 校庭の隅の、古い鳥居。章の終わりに現れる（画面側で出す）
V = [(u, v, z_+.16*abs(u/2.3)**2) for u in np.linspace(-2.3, 2.3, 9) for v, z_ in ((-.16, .08), (.16, .08), (.22, .36), (-.22, .36))]; o = mesh('mk', V, [(i*4+k, i*4+4+k, i*4+4+(k+1) % 4, i*4+(k+1) % 4) for i in range(8) for k in range(4)]+[(0, 1, 2, 3), (35, 34, 33, 32)], mat=M('kosi21')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x/1.1, c.z/1.1+c.y)); g['kosi21'].append(o); B(g, (0, 0, -.45), (.32, .10, .60), 'kosi21', 2)
bl('Torii23', g); put('Torii23', *TR, 0, 8)
used = {k for n, *_ in L for k in (SETS.get(n) or [n])}      # 置いていない部品は、持って行かない
for k in list(K):
    if k not in used: bpy.data.objects.remove(K.pop(k))
for k in [k for k in SETS if not any(q in K for q in SETS[k])]: SETS.pop(k)
PT = dict(toban=TOBAN, kagami0=KGM, ue=(0, -198), shita=(0, -211), rouka=RK, kagami=(0, KG[1]-3.2), yoguto=(0, YG[1]-5), banto=(0, TO[1]-2.2), **{f'kaga{i+1}': (KG[0]+x, KG[1]+4.5) for i, x in enumerate(MX)}, hari=HARI, yogu=(0, YG[1]+1), ban=(BAN[0], BAN[1]-1.0), to=(0, TO[1]+2.9), dan=(0, RF[1]+2), okujo=(0, RF[1]-8.4), nagame=(0, RF[1]+11.6), torii=TR)
FAR0 = (0, 0, -300); rf = lambda c, t_, l, h_=None: ((c[0], RF[1]+c[1], c[2]), (t_[0], RF[1]+t_[1], t_[2]), l, (h_[0], RF[1]+h_[1], h_[2]) if h_ else FAR0)
VIEWS = dict(tj1=((.25, -208.6, 2.2), (0, -203.0, 1.15), 27, FAR0), tj2=((.1, KG[1]-2.6, 1.6), (0, KG[1]+5, 1.5), 22, FAR0), tj3=((BAN[0]+.35, TO[1]+.9, 1.62), (BAN[0], TO[1]+3, 1.56), 27, FAR0), tj4=rf((-3.5, -9.0, 2.0), (1.5, 12, 5.0), 20, FAR0), dan=((.5, -207.6, 2.3), (0, -203.6, .9), 24, FAR0), kaidan=((.5, -213.2, 1.7), (0, -201, 2.2), 20, (-.3, -207.8, 0)), kaidan2=((.9, -196.4, UP+1.7), (-.3, -206, .4), 20, FAR0), rouka=((-.3, RK[1]-13.2, 1.6), (.15, RK[1]+8, 1.2), 22, (0, RK[1]-6, 0)), kagami=((.6, KG[1]-3.9, 1.65), (-.3, KG[1]+5, 1.5), 19, (-.8, KG[1]+.6, 0)), yogu=((4.6, YG[1]-6.2, 1.9), (-1.6, YG[1]+3, 1.0), 19, (.4, YG[1]+1, 0)), yogu2=((-5.2, YG[1]-1.2, 1.9), (5.5, YG[1]+2, .8), 19, FAR0), mae=((1.3, TO[1]-2.5, 1.6), (-.6, TO[1]+3, 1.35), 19, (.9, TO[1]+.9, 0)), torii=rf((2.5, 10.2, 2.3), (7.2, 26, -1.2), 26), okujo=rf((-5.5, -9.0, 2.4), (5.5, 12, 4.2), 18, (-.5, -2, 0)), okujo3=rf((4, 2, 2.6), (-13, 9, 2.2), 20, (-9, 6, 0)), okujo2=rf((5.5, 9.5, 2.0), (-1.5, -12, 1.5), 20, (1, -2, 0)))
