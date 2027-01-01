# およう編三章　弾く人のいない曲。校庭の鳥居 → 渡り廊下（外。ずっと遠くに置く）→ 奥の廊下 → 控えの間 → 音楽室
# 部屋の作り方と道具は 21・23 番（校舎）をそのまま使う。見本は art/raw の key_y3_ongaku・y3_kodougu
import re as re6; _s = open(f'{ROOT}/tools/stage21.py').read(); _i = _s.index; _t = open(f'{ROOT}/tools/stage23.py').read()
_l = lambda *q: '\n'.join(b for b in re6.split(r'\n(?=\S)', _s) if b.startswith(q))
exec(_s[:_i('# ---------------- 昇降口')]); exec(_l('def heya(', 'def dai(', 'def tokei(', "gs = GG(); gs['akab21']")); L.clear(); SOLID.clear(); LIGHT.clear()
WA, RK, HK, OG = (0, 200), (0, -140), (0, -100), (0, -60)
H = [(-260, 0), (700, 0)]
def land(x, y): return 0.
CLEAR = [(0, 193, 5.2), (0, HK[1], 4.6), (0, OG[1]-1.4, 6.2)]
CORR = [(0, 196, 0, 235, 1.9), (0, -153, 0, -127, 1.7), (-2, HK[1]-2, 2, HK[1]-2, 4.0), (-2.2, OG[1]-2, 2.2, OG[1]-2, 5.9)]
KEYS6 = (*KEYS6, 'yoru21', 'mat23', 'conk23', 'kawara', 'kiri23', 'kuro24', 'zoge24'); V24 = 'yoru21'
if need('kuro24'):      # 黒い漆のピアノ。古い擦れ
    a = np.array([22, 22, 24.])*(1+.10*nz(3)+.16*nz(60))[..., None]; k = np.clip(nz(2, 60)*.5+nz(14)*.6-1.35, 0, 1)[..., None]; save('kuro24', a*(1-k*.6)+np.array([52, 62, 74.])*k*.6, .34, .7)
if need('zoge24'): a = np.array([172, 198, 208.])*(1+.02*nz(4)+.05*nz(60))[..., None]; k = np.clip(nz(24, 60)-.9, 0, 1)[..., None]; save('zoge24', a*(1-.22*k), .42, .5)      # 黄ばんだ白い鍵
def prism(g, m, P, z0, z1, sc=1.1):      # 上から見た形を、まっすぐ立ち上げる
    n = len(P); o = mesh('mk', [(x, y, z) for z in (z0, z1) for x, y in P], [tuple(range(n))[::-1], tuple(range(n, 2*n))]+[(i, (i+1) % n, n+(i+1) % n, n+i) for i in range(n)], mat=M(m)); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x/sc, c.y/sc) if abs(q.z) > .5 else ((c.x+c.y)/sc, c.z/sc)); g[m].append(fix(o)); return o
# ---------------- 校庭の隅と渡り廊下。両側は、霧に沈む校舎
cx, cy = WA; L_, N, R = 3.6, 10, 2.16; W0 = cy; W1 = cy+L_*N; random.seed(241); g = GG(); flat(g, 'doma', -46, 46, W0-34, W1+14, -.06, sc=3.2); bl('Niwa24', g); put('Niwa24', cx, 0, 0)
LANE = .80; RET = [(W0+3.4+i*2.3) for i in range(5)]+[(W0+18.6+i*2.3) for i in range(5)]      # 床板：五列×十段。段と段の間は、音の鳴らない太い根太
g = GG(); fl(g, -R, R, 0, L_, .0, 'kosi21'); [B(g, (q*(R-.06), L_/2, .03), (.14, L_, .07), al=1) for q in (-1, 1)]
for q in (-1, 1):
    hasira(g, q*R, 0, 2.9, .19); [B(g, (q*R, L_/2, z), (.10 if z < .9 else .17, L_, .10), al=1) for z in (.16, .96)]; n_ = 12
    wall(g, 'kosi21', (q*R, .09), (q*R, L_-.09), .10, .95, ((0, 0), (3.0, .8))); [B(g, (q*(R-.02), .15+L_*(i+.5)/n_*.96, .54), (.035, .016, .78), al=2) for i in range(n_)]
    B(g, (q*R, L_/2, 2.78), (.17, L_, .20), al=1); [B(g, (q*(R-.01), L_*k+s_*.34, 2.45), (.08, .09, .86), al=2, rot=(s_*-.80, 0, 0)) for k, s_ in ((0, 1), (1, -1))]
B(g, (0, 0, 2.72), (2*R+.5, .17, .24), al=0); B(g, (0, 0, 3.34), (.14, .14, 1.1), al=2)
for q in (-1, 1): a = math.atan2(1.15, R+.55); B(g, (q*(R+.55)/2, 0, 3.24), (math.hypot(R+.55, 1.15), .13, .16), al=0, rot=(0, q*a, 0)); [B(g, (q*(R+.55)/2, y, 3.30), (math.hypot(R+.55, 1.15), .07, .09), al=0, rot=(0, q*a, 0)) for y in (.6, 1.2, 1.8, 2.4, 3.0)]; g['ten21'].append(quad([(q*(R+.62), 0, 2.72), (q*(R+.62), L_, 2.72), (0, L_, 3.90), (0, 0, 3.90)], [(0, 0), (0, 2.6), (2.2, 2.6), (2.2, 0)], 'ten21', True)); g['kawara'].append(quad([(q*(R+.70), 0, 2.76), (q*(R+.70), L_, 2.76), (0, L_, 4.02), (0, 0, 4.02)], [(0, 0), (L_/2.6, 0), (L_/2.6, 1.1), (0, 1.1)], 'kawara', True)); [B(g, (q*x_, L_/2, 2.76+(R+.62-x_)*.43-.05), (.08, L_, .08), al=1) for x_ in (1.1, 2.0)]
B(g, (0, L_/2, 3.80), (.16, L_, .18), al=1); bl('Wata24', g); [put('Wata24', cx, W0+i*L_, 0) for i in range(N)]
g = GG(); hasira(g, -R, 0, 2.9, .19); hasira(g, R, 0, 2.9, .19); B(g, (0, 0, 2.72), (2*R+.5, .17, .24), al=0); B(g, (0, .3, -.03), (3.2, .7, .10), 'conk23', 0); bl('Kuchi24', g); put('Kuchi24', cx, W0-.02, 0)
def itaita():      # 一枚の床板（二枚はぎ）。踏むと、画面側で沈める
    g = GG(); [B(g, (q*LANE/4, 0, .022), (LANE/2-.012, 1.50, .044), 'yuka21', 1, b=.006) for q in (-1, 1)]; [g['iron'].append(bx((q*LANE/4, p*.68, .046), (.022, .022, .006), 'iron')) for q in (-1, 1) for p in (-1, 1)]; return g
bl('Ita24', itaita())
for y in RET: [put('Ita24', cx+(i-2)*LANE, y, 0) for i in range(5)]
g = GG(); [B(g, (0, y+1.15, .02), (2*R-.2, .22, .05), al=0, b=.008) for y in RET]; bl('Neda24', g); put('Neda24', cx, 0, 0)
g = GG(); V = []; nx, ny = 12, 8      # 床に広げた、大きな譜面（五本の線と丸は、画面側で描く）
V = [((i/nx*2-1)*2.0, (j/ny*2-1)*1.05, .030+.012*math.sin(i*1.3+j)*math.cos(j*1.7)+(.05*max(0, abs(i/nx*2-1)-.8)*4*(j % 3 == 0))) for j in range(ny+1) for i in range(nx+1)]; o = mesh('mk', V, [(j*(nx+1)+i, j*(nx+1)+i+1, (j+1)*(nx+1)+i+1, (j+1)*(nx+1)+i) for j in range(ny) for i in range(nx)], mat=M('shoji')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x/3, c.y/3)); g['shoji'].append(o); bl('Fumen24', g); FU = (W0+1.25, W0+15.9); [put('Fumen24', cx, y, 0) for y in FU]
g = GG()      # 散らばった譜面の紙
for i in range(4): a = i*1.9; x, y = .5*math.cos(a), .4*math.sin(a*1.3); d = Vector((math.cos(a), math.sin(a), 0)); e = Vector((-d.y, d.x, 0)); c = Vector((x, y, .012+i*.004)); g['shoji'].append(quad([c-d*.15-e*.105, c+d*.15-e*.105, c+d*.15+e*.105, c-d*.15+e*.105], [(0, 0), (.3, 0), (.3, .2), (0, .2)], 'shoji', True))
bl('Kami24', g); _r = random.Random(7); [put('Kami24', cx+_r.choice((-1, 1))*_r.uniform(1.3, 1.6), W0+y, .03, _r.uniform(0, 360)) for y in (.9, 15.0, 31.0, 33.4)]
g = GG(); W, HH = 6.4, 4.0      # 突き当たり：灯りのついた戸
for q in (-1, 1): kosi(g, q*(W/4+.55), 0, W/2-1.1, False, .95, -1); kabe(g, q*(W/4+.55), 0, W/2-1.1, False, .95, HH); hasira(g, q*1.12, -.02, HH, .15); hasira(g, q*W/2, 0, HH, .17)
kabe(g, 0, 0, 2.2, False, 2.84, HH); [to(g, q*.5, -.03, 1.04, 2.16, False, 'chichi21') for q in (-1, 1)]; [sash(g, q*.5, -.03, 1.0, 2.30, 2.78, False, 2, 1, 'chichi21') for q in (-1, 1)]; keta(g, 0, -.03, W, False, (2.23, 2.84, HH-.06)); bl('Tsuki24', g); put('Tsuki24', cx, W1, 0); LIGHT.append((cx, W1-1.0, 2.2, 10, 1.1))
g = GG(); BW, HE = 7.2, 3.3      # 向かいの校舎の、一間ずつ：下見板・夜の窓・瓦の軒
kosi(g, 0, 0, BW, False, 1.05, -1); [mado(g, q*BW/4, 0, BW/2-.2, False, HE, -1, V24, (1.05, 2.20, 2.74), False) for q in (-1, 1)]; [hasira(g, x, -.02, HE, .17) for x in (-BW/2, 0)]; [B(g, (0, -.03, z), (BW, .03, .03), al=0) for z in (.25, .48, .71)]
g['kawara'] += [quad([(-BW/2, -.9, HE-.12), (BW/2, -.9, HE-.12), (BW/2, 3.4, HE+2.1), (-BW/2, 3.4, HE+2.1)], [(0, 0), (BW/2.6, 0), (BW/2.6, 1.9), (0, 1.9)], 'kawara', True)]; B(g, (0, -.9, HE-.16), (BW, .05, .14), al=0); fl(g, -BW/2, BW/2, -.9, 0, HE-.14, 'ten21', False); bl('Mukai24', g)
for q in (-1, 1): [put('Mukai24', cx+q*(9.2+BW*0), W0-4+BW*(i+.5), 0, -q*90) for i in range(7)]
[put('Mukai24', cx+q*(3.2+BW/2), W1+.05, 0) for q in (-1, 1)]
_a, _b = _t.index("g['kosi21'] += [tube([(q*1.55, 0, -4.8)"), _t.index("bl('Torii23', g)"); g = GG(); exec(_t[_a:_b].replace('-4.8', '-3.05').replace('.1)]', '.1)]')); bl('Torii24', g); put('Torii24', cx, W0-10.5, 3.0)
solid((cx, 0, 0, 0), (0, (W0+W1)/2-6, -1), (60, L_*N+36, 2), 'Floor'); [solid((cx, 0, 0, 0), (q*(R+.22), (W0+W1)/2, 2), (.4, W1-W0, 4), 'House') for q in (-1, 1)]; solid((cx, 0, 0, 0), (0, W1+.2, 2), (8, .5, 4), 'House'); [solid((cx, 0, 0, 0), (q*6.1, W0-7, 2), (.4, 15, 4), 'House') for q in (-1, 1)]; [solid((cx, 0, 0, 0), (q*4.2, W0-.1, 2), (3.9, .5, 4), 'House') for q in (-1, 1)]; solid((cx, 0, 0, 0), (0, W0-13, 2), (13, .5, 4), 'House'); [solid((cx+q*1.5, W0-10.5, 0, 0), (0, 0, 1.5), (.4, .4, 3), 'Block') for q in (-1, 1)]
# ---------------- 奥の廊下：二章の廊下と同じ一間を七つ
cx, cy = RK; R, L_, HH, N = 2.1, 4.0, 3.2, 7; random.seed(232); exec(_l('def rou(').replace("mado(g, -R, q*L_/4, L_/2-.15, True, HH, 1)", "mado(g, -R, q*L_/4, L_/2-.15, True, HH, 1, V24)"))
bl('RouA24', rou(0)); bl('RouB24', rou(1))
for i in range(N): y = cy+(i-(N-1)/2)*L_; put('RouB24' if i in (1, 5) else 'RouA24', cx, y, 0); denki(cx, y, HH, i in (0, 3, 6), 12, 1.0)
g = GG()
for q in (-1, 1): kosi(g, 0, q*N*L_/2, 2*R, False, .95, -q); kabe(g, 0, q*N*L_/2, 2*R, False, .95, HH); [to(g, s_*.5, q*(N*L_/2-.04), 1.02, 2.12, False) for s_ in (-1, 1)]; [hasira(g, s_*1.05, q*(N*L_/2-.03), 2.3, .12) for s_ in (-1, 1)]; keta(g, 0, q*(N*L_/2-.03), 2.2, False, (2.19,))
bl('RouZ24', g); put('RouZ24', cx, cy, 0); shell(cx, cy, 2*R, N*L_, HH); SHO = (cx+R, cy-1.0)      # 職員室の戸（真ん中の一間）
g = GG(); [g['glow'].append(quad([(-.03, q*.5-.42, .86), (-.03, q*.5+.42, .86), (-.03, q*.5+.42, 2.08), (-.03, q*.5-.42, 2.08)], [(0, 0), (1, 0), (1, 1), (0, 1)], 'glow', True)) for q in (-1, 1)]; bl('Akari24', g); put('Akari24', *SHO, 0)
# ---------------- 控えの間：拍子を刻む箱が三つ、盤が一つ。奥の戸は、開いたり閉じたりする
def heya24(W, D, HH, side, left=True, back=True):      # 左右は夜の窓、手前に引き戸、奥は戸の口か壁
    g = GG(); fl(g, -W/2, W/2, -D/2, D/2); ten(g, -W/2, W/2, -D/2, D/2, HH, .9); k = len(side)
    for q in (-1, 1):
        for i in range(k):
            y = -D/2+D*(i+.5)/k; w = D/k
            if side[i] and (q < 0 or left == 2): mado(g, q*W/2, y, w-.17, True, HH, -q, V24)
            else: kosi(g, q*W/2, y, w, True, .95, -q); kabe(g, q*W/2, y, w, True, .95, HH); keta(g, q*W/2, y, w, True, (2.62,))
            hasira(g, q*W/2, -D/2+w*i, HH, .18)
        hasira(g, q*W/2, D/2, HH, .18); keta(g, q*W/2, 0, D, True, (HH-.06,))
    for q in (-1, 1):
        if q > 0 and not back: kosi(g, 0, D/2, W, False, .95, -1); kabe(g, 0, D/2, W, False, .95, HH)
        else: [(kosi(g, s_*(W/2+1.06)/2, q*D/2, W/2-1.06, False, .95, -q), kabe(g, s_*(W/2+1.06)/2, q*D/2, W/2-1.06, False, .95, HH), hasira(g, s_*1.10, q*(D/2-.01), HH, .16)) for s_ in (-1, 1)]; kabe(g, 0, q*D/2, 2.1, False, 2.30, HH); keta(g, 0, q*(D/2-.02), W, False, (2.25,))
        keta(g, 0, q*(D/2-.02), W, False, (HH-.06,)); [hasira(g, x, q*(D/2-.01), HH, .14) for x in np.linspace(-W/2, W/2, 5)[1:4:2]]
    [to(g, q*.5, -D/2+.04, 1.02, 2.18, False) for q in (-1, 1)]; return g
cx, cy = HK; W, D, HH = 13., 13., 3.9; random.seed(242); g = heya24(W, D, HH, (1, 1, 1)); g['yami'] += [bx((0, D/2+1.8, 1.15), (2.2, .05, 2.4), 'yami'), *[bx((q*1.08, D/2+.9, 1.15), (.05, 1.8, 2.4), 'yami') for q in (-1, 1)]]; fl(g, -1.06, 1.06, D/2, D/2+1.8); tokei(g, 2.5, D/2-.02, 2.75, .27); bl('Hikae24', g); put('Hikae24', cx, cy, 0); shell(cx, cy, W, D, HH)
for q, n_ in ((-1, 'DoL24'), (1, 'DoR24')): g = GG(); to(g, 0, 0, 1.06, 2.22, False); bl(n_, g); put(n_, cx+q*.53, cy+D/2+.05+(q > 0)*.05, 0)
def hako(): # 拍子を刻む箱。前の板は開いていて、振り子は別の部品
    g = GG(); b_, t_ = .125, .045
    V = [(x*w, y*w*.9, z) for z, w in ((.0, b_), (.13, b_*.86)) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; F = [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)]; o = mesh('mk', V, F, mat=M('tsuku21')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x/.6+c.y/.6, c.z/.6)); g['tsuku21'].append(fix(o))
    V = [(x*w, y*w*.9, z) for z, w in ((.13, b_*.86), (.40, t_)) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; o = mesh('mk', V, [(1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7)], mat=M('tsuku21')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x/.6+c.y/.6, c.z/.6)); g['tsuku21'].append(o)
    o = mesh('mk', [tuple(Vector(v)*.96+Vector((0, .004, .008))) for v in V], [(5, 6, 2, 1), (6, 7, 3, 2), (7, 4, 0, 3)], mat=M('yami')); o.data.uv_layers.new(); g['yami'].append(o); g['tsuku21'].append(lathe([(.40, .066), (.415, .066), (.45, .001)], 4, 'tsuku21', .5, sm=False)); B(g, (0, -.02, .26), (.018, .004, .24), 'shin21', 2, (-.17, 0, 0)); g['shin21'].append(lathe([(0, .001), (.01, .016), (.03, .016), (.031, .001)], 10, 'shin21', .2, (0, 0))); g['shin21'][-1].rotation_euler = (0, math.pi/2, 0); g['shin21'][-1].location = (b_*.88, 0, .08); return g
bl('Hako24', hako()); g = GG(); B(g, (0, 0, .16), (.008, .004, .32), 'iron', 2); B(g, (0, 0, .22), (.042, .016, .034), 'shin21', 0, b=.004); bl('Furi24', g)      # 振り子。原点は、いちばん下の軸
g = GG(); dai(g, 0, 0, 1.0, .62, .84); B(g, (0, 0, .50), (.9, .5, .03), 'tsuku21', 0); bl('Dai24', g); MET = [(-3.6, 3.2), (0.0, 1.6), (3.6, 3.2)]
HS = 2.5      # 箱は、遠くからも見えるように大きい
for i, (x, y) in enumerate(MET): put('Dai24', cx+x, cy+y, 0, 180 if False else 0); put('Hako24', cx+x, cy+y, .868, 0, 0, HS); put('Furi24', cx+x, cy+y-.125*HS*.55, .868+.135*HS, 0, 0, HS*.82); solid((cx+x, cy+y, 0, 0), (0, 0, .5), (1.05, .7, 1.6), 'Block')
g = GG(); B(g, (0, 0, .10), (.46, .46, .20), 'tsuku21', 0, b=.008); B(g, (0, 0, .01), (.50, .50, .02), 'ki21', 0); B(g, (0, .25, .40), (.46, .035, .44), 'tsuku21', 0, (-.16, 0, 0), .006); B(g, (0, .225, .40), (.40, .01, .38), 'ki21', 0, (-.16, 0, 0)); g['iron'].append(lathe([(.200, .001), (.205, .185), (.212, .185), (.213, .001)], 30, 'iron', .4)); g['shin21'] += [tube([(.19, .17, .20), (.19, .17, .27), (.17, .10, .285), (.10, .02, .275), (.08, -.01, .245)], [.016, .016, .018, .014, .020], 'shin21', 8), tube([(.23, .05, .10), (.30, .05, .10), (.31, -.05, .07), (.35, -.05, .07)], .009, 'shin21', 6)]; bl('Chiku24', g); g = GG()
g['kuro24'].append(lathe([(0, .001), (.001, .18), (.006, .178), (.0065, .06)], 34, 'kuro24', .3)); g['zoge24'].append(lathe([(.0066, .062), (.0075, .001)], 20, 'zoge24', .3)); B(g, (0, .118, .0085), (.022, .112, .003), 'zoge24', 1); [B(g, (0, .034, .009), (.014, .03, .003), 'akab21', 1)]; bl('Ban24', g)      # 盤。白い印が、一定に回る
CHI = (-5.7, .6); CS = 2.1; g = GG(); dai(g, 0, 0, 1.2, 1.15, .62); bl('DaiB24', g); put('DaiB24', cx+CHI[0], cy+CHI[1], 0, 90); put('Chiku24', cx+CHI[0], cy+CHI[1], .648, 90, 0, CS); put('Ban24', cx+CHI[0], cy+CHI[1], .648+.213*CS, 90, 0, CS); solid((cx+CHI[0], cy+CHI[1], 0, 0), (0, 0, .6), (1.2, 1.25, 1.2), 'Block')
def orugan():      # 足踏みの風琴
    g = GG(); [B(g, (q*.60, .06, .52), (.05, .46, 1.04), 'tsuku21', 2, b=.008) for q in (-1, 1)]; B(g, (0, .24, .52), (1.18, .04, 1.0), 'tsuku21', 0); B(g, (0, -.02, .48), (1.16, .03, .42), 'tsuku21', 0); B(g, (0, -.06, .74), (1.24, .46, .05), 'tsuku21', 0, b=.006); B(g, (0, .02, 1.04), (1.26, .50, .04), 'tsuku21', 0, b=.008); B(g, (0, .14, .90), (1.16, .05, .24), 'kuro24', 0); B(g, (0, -.10, .785), (1.06, .22, .02), 'zoge24', 0); [B(g, (-.53+i*.0265*1.0, -.212, .785), (.003, .003, .022), 'yami', 2) for i in range(41)]
    [B(g, (-.51+i*.0265, -.045, .806), (.013, .12, .02), 'kuro24', 1) for i in range(40) if i % 7 not in (2, 6)]; [B(g, (q*.16, -.16, .16), (.26, .36, .03), 'ki21', 1, (.35, 0, 0), .006) for q in (-1, 1)]; B(g, (0, .05, .05), (1.24, .56, .10), 'tsuku21', 0); return g
bl('Orugan24', orugan()); g = GG(); B(g, (0, 0, .44), (1.5, .42, .05), 'tsuku21', 0, b=.008); B(g, (0, 0, .16), (1.3, .34, .03), 'tsuku21', 0); [B(g, (q*.64, 0, .21), (.05, .36, .42), 'tsuku21', 2) for q in (-1, 1)]      # 長い腰掛けと、小さな楽器
g['iron'] += [tube([(.02, 0, .50), (.18, .02, .78), (.34, 0, .50), (.05, 0, .50)], .008, 'iron', 6)]; g['zoge24'].append(lathe([(.565, .125), (.572, .12), (.573, .001)], 20, 'zoge24', .4, (.55, 0))); g['tsuku21'].append(lathe([(.47, .125), (.50, .13), (.57, .13)], 20, 'tsuku21', .4, (.55, 0))); [g['tsuku21'].append(lathe([(0, .001), (.006, .045), (.022, .04), (.028, .001)], 12, 'tsuku21', .3, (x, y, ))) or setattr(g['tsuku21'][-1], 'location', (0, 0, .47+z)) for x, y, z in ((-.50, .05, 0), (-.50, .05, .03), (-.34, -.05, 0))]; bl('Gakki24', g)
def taiko(r, h_): g = GG(); g['tsuku21'].append(lathe([(0, r), (h_, r)], 24, 'tsuku21', .8)); [g['zoge24'].append(lathe([(z, r*.99), (z+k, .001)], 24, 'zoge24', .8)) for z, k in ((0, -.004), (h_, .004))]; [g['ki21'].append(lathe([(z, r+.02), (z+.05, r+.022)], 24, 'ki21', .8)) for z in (0, h_-.05)]; [g['iron'].append(tube([((r+.03)*math.cos(a), (r+.03)*math.sin(a), .03), ((r+.03)*math.cos(a), (r+.03)*math.sin(a), h_-.03)], .007, 'iron', 4)) for a in np.linspace(0, 6.283, 9)[:-1]]; return g
g = taiko(.40, .42); bl('Taiko24', g)
for n_, x, y, a, s_ in (('Orugan24', 5.9, 1.2, -90, (.7, 1.4, 1.2)), ('Gakki24', 5.7, -2.2, -90, (.6, 1.6, .9)), ('Gakki24', -4.2, 6.0, 0, (1.6, .5, .8)), ('Taiko24', 5.4, 5.3, 0, (.9, .9, .6)), ('Taiko24', -5.6, 4.6, 0, (.9, .9, .6))): put(n_, cx+x, cy+y, 0, a); solid((cx+x, cy+y, 0, 0), (0, 0, s_[2]/2), s_, 'Block')
for x, y, a in ((-5.6, -3.6, 80), (-5.5, -4.5, 96), (5.6, -4.9, -84)): put('Isu21', cx+x, cy+y, 0, a+180); solid((cx+x, cy+y, 0, 0), (0, 0, .4), (.5, .5, .8), 'Block')
[denki(cx+x, cy+y, HH, (x < 0) == (y < 0), 13, 1.1) for x in (-3.2, 3.2) for y in (-3, 3)]
# ---------------- 音楽室：奥の段の上に、黒いピアノ。壁に五線の黒板
cx, cy = OG; W, D, HH = 17., 16., 4.8; random.seed(243); g = heya24(W, D, HH, (1, 1, 1, 1), 2, False); PD, PZ = 3.7, .20; Y = D/2-.05
flat(g, 'yuka21', -5.6, 5.6, D/2-PD, D/2, PZ, sc=1.4); B(g, (0, D/2-PD, PZ/2), (11.2, .05, PZ), al=0); [B(g, (q*5.6, D/2-PD/2, PZ/2), (.05, PD, PZ), al=1) for q in (-1, 1)]; solid((cx, cy, 0, 0), (0, D/2-PD/2, PZ-1.1), (11.2, PD, 2.2), 'Floor')
wall(g, 'koku21', (-3.4, Y), (3.4, Y), 1.26, 2.86, ((.05, .1), (2.3, .7))); [B(g, (0, Y-.01, z), (6.92, .07, .08), al=0, b=.006) for z in (1.24, 2.88)]; [B(g, (q*3.42, Y-.01, 2.06), (.08, .07, 1.7), al=2, b=.006) for q in (-1, 1)]; B(g, (0, Y-.07, 1.20), (6.8, .13, .025), al=0)
[B(g, (0, Y-.012, 1.52+j*.44+i*.055), (6.5, .004, .007), 'chichi21', 0) for j in range(3) for i in range(5)]      # 黒板の五線
for x, w, h_, m_ in ((-5.2, .62, .86, 'zoge24'), (4.8, .96, .70, 'zoge24'), (6.6, .60, .80, 'zoge24')): B(g, (x, Y-.05, 3.45), (w, .03, h_), m_, 0, (.10, 0, 0)); [B(g, (x, Y-.06-(.10*z), 3.45+z), (w+.10, .045, .06), 'tsuku21', 0) for z in (-h_/2, h_/2)]; [B(g, (x+q*w/2, Y-.06, 3.45), (.06, .045, h_), 'tsuku21', 2, (.10, 0, 0)) for q in (-1, 1)]      # 額（中は、色あせて何も見えない）
B(g, (0, Y-.10, 3.50), (.56, .20, .42), 'tsuku21', 0, b=.01); g['ki21'].append(lathe([(0, .13), (.01, .13), (.012, .001)], 20, 'ki21', .4)); g['ki21'][-1].rotation_euler = (math.pi/2, 0, 0); g['ki21'][-1].location = (0, Y-.20, 3.50)      # 放送の箱
for q in (-1, 1):      # 引いて束ねた窓かけ
    for i in range(5):
        y = -D/2+.22+i*(D-.44)/4; n_ = 13
        for z0, z1, w0, w1 in ((2.96, 1.55, .30, .17), (1.55, .55, .17, .27)): P = [[(q*(W/2-.14-.05*(k % 2)), y+(k/(n_-1)*2-1)*w_, z) for k in range(n_)] for z, w_ in ((z0, w0), (z1, w1))]; o = mesh('mk', P[0]+P[1], [(k, k+1, n_+k+1, n_+k) for k in range(n_-1)]+[(n_+k, n_+k+1, k+1, k) for k in range(0)], mat=M('mat23')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, p: (c.y/1.2, c.z/1.2)); md = o.modifiers.new('s', 'SOLIDIFY'); md.thickness = .012; bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier='s'); g['mat23'].append(o)
        B(g, (q*(W/2-.17), y, 1.55), (.12, .36, .06), 'kosi21', 1)
    g['iron'].append(tube([(q*(W/2-.16), -D/2+.05, 2.98), (q*(W/2-.16), D/2-.05, 2.98)], .016, 'iron', 6))
bl('Ongaku24', g); put('Ongaku24', cx, cy, 0); shell(cx, cy, W, D, HH)
def piano():      # 黒いグランドピアノ。中は、木と鉄と弦だけ。鍵の側が手前（-y）
    g = GG(); K_ = 'kuro24'; t = np.linspace(0, 1, 9); cv = [(.74-.50*(3*u*u-2*u**3), -.10+1.02*u) for u in t]; O = [(-.74, -.55), (.74, -.55), *cv, (-.10, 1.02), (-.52, 1.02), (-.74, .88)]; I = [(x*.935-.0, -.50 if y < -.5 else (y-.2)*.95+.2) for x, y in O]
    prism(g, K_, O, .60, .74); n_ = len(O)
    for P, s_ in ((O, 1), (I, -1)): o = mesh('mk', [(x, y, z) for z in (.74, .985) for x, y in P], [(i, (i+1) % n_, n_+(i+1) % n_, n_+i)[::s_] for i in range(n_)], mat=M(K_)); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: ((c.x+c.y)/1.1, c.z/1.1)); g[K_].append(o)
    o = mesh('mk', [(x, y, .985) for x, y in O]+[(x, y, .985) for x, y in I], [(i, (i+1) % n_, n_+(i+1) % n_, n_+i) for i in range(n_)], mat=M(K_)); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x/1.1, c.y/1.1)); g[K_].append(o); prism(g, 'tsuku21', I, .74, .80); E_ = [(x*.9-.01, (y-.2)*.86+.24) for x, y in O]; prism(g, 'shin21', E_, .84, .865)
    [g['iron'].append(tube([(x, -.28, .90), (x*.62-.14, min(.84, 1.02-abs(x+.62)*.72), .88)], .0035, 'iron', 4)) for x in np.linspace(-.62, .60, 30)]; [B(g, (x, .30-.10*abs(x), .885), (.035, .9-abs(x+.4)*.6, .03), 'shin21', 1, (0, 0, .22)) for x in (-.45, -.12, .18)]; B(g, (0, -.30, .90), (1.30, .07, .06), 'ki21', 0)
    [B(g, (q*.705, -.76, .76), (.075, .46, .30), K_, 2, b=.012) for q in (-1, 1)]; B(g, (0, -.76, .635), (1.48, .46, .07), K_, 0, b=.008); B(g, (0, -.985, .675), (1.34, .035, .07), K_, 0); B(g, (0, -.545, .845), (1.34, .03, .23), K_, 0); B(g, (0, -.84, .695), (1.33, .30, .035), 'zoge24', 0); [B(g, (-.652+i*.0261, -.9905, .697), (.0028, .004, .036), 'yami', 2) for i in range(51)]; [B(g, (-.652+i*.0261, -.84, .7135), (.0022, .29, .002), 'yami', 1) for i in range(51)]
    [B(g, (-.652+i*.0261, -.765, .722), (.0125, .17, .024), 'yami', 1, b=.002) for i in range(1, 51) if i % 7 not in (2, 6)]
    for x, y in ((-.60, -.66), (.60, -.66), (-.30, .74)): B(g, (x, y, .34), (.12, .12, .52), K_, 2, b=.012); B(g, (x, y, .56), (.18, .18, .08), K_, 2, b=.012); g['shin21'].append(lathe([(0, .02), (.01, .035), (.05, .035), (.08, .015)], 10, 'shin21', .2, (x, y)))
    B(g, (0, -.52, .38), (.045, .05, .46), K_, 2); [B(g, (q*.09, -.52, .38), (.03, .04, .46), K_, 2) for q in (-1, 1)]; B(g, (0, -.52, .15), (.34, .16, .07), K_, 0, b=.01); [B(g, (q*.09, -.66, .125), (.035, .20, .016), 'shin21', 1, b=.004) for q in (-1, 0, 1)]
    h0 = len(g[K_]); o = prism(g, K_, [(x+.74, y) for x, y in O if y > -.2 or True], -.012, .016); o.rotation_euler = (0, -.66, 0); o.location = (-.74, 0, 1.0); g['ki21'].append(tube([(.52, -.25, .96), (.28, -.25, 1.72)], .012, 'ki21', 6)); B(g, (-.02, -.36, 1.13), (.72, .02, .26), K_, 0, (-.30, 0, 0), .006); B(g, (-.02, -.395, 1.01), (.74, .07, .015), K_, 0); [B(g, (q*.15-.02, -.385, 1.14), (.28, .006, .22), 'shoji', 0, (-.30, 0, .03*q)) for q in (-1, 1)]; return g
PI = (0., D/2-2.05); bl('Piano24', piano()); put('Piano24', cx+PI[0], cy+PI[1], PZ, 0, 0, 1.25); PSO = 'PianoBlock'; solid((cx+PI[0], cy+PI[1], PZ, 0), (0, .25, .6), (1.9, 2.0, 1.2), 'Piano24')
g = GG(); B(g, (0, 0, .49), (.56, .38, .09), 'yami', 0, b=.03); B(g, (0, 0, .43), (.52, .34, .04), 'kuro24', 0); [g['kuro24'].append(lathe([(0, .018), (.03, .028), (.10, .018), (.16, .03), (.30, .022), (.34, .032), (.42, .032)], 10, 'kuro24', .3, (p*.22, q*.13))) for p in (-1, 1) for q in (-1, 1)]; bl('IsuP24', g); put('IsuP24', cx+PI[0]-.1, cy+PI[1]-2.0, PZ, 8)
g = GG(); g['tsuku21'].append(lathe([(.16, .018), (.24, .034), (.34, .020), (.52, .030), (.62, .017), (.98, .015)], 10, 'tsuku21', .4)); [g['tsuku21'].append(tube([(0, 0, .26), (.12*math.cos(a), .12*math.sin(a), .22), (.24*math.cos(a), .24*math.sin(a), .07), (.33*math.cos(a), .33*math.sin(a), .02)], [.022, .022, .018, .016], 'tsuku21', 6)) for a in (.5, 2.6, 4.7)]; B(g, (0, .0, 1.16), (.54, .025, .42), 'tsuku21', 0, (-.42, 0, 0), .005); B(g, (0, -.065, .965), (.56, .08, .02), 'tsuku21', 0, (-.42, 0, 0)); [B(g, (q*.11, -.022, 1.165), (.21, .004, .32), 'shoji', 0, (-.42, 0, .0)) for q in (-1, 1)]; bl('Dai_fu24', g)
for x, y, a in ((-3.6, 5.0, 24), (-2.6, 5.5, 8), (3.3, 5.3, -14), (4.5, 5.7, -26)): put('Dai_fu24', cx+x, cy+y, PZ, a)
_r = random.Random(12)
for q in (-1, 1):
    for i in range(4): y = -5.6+i*1.5; x = q*(W/2-.95); put('Isu21', cx+x, cy+y, 0, (90 if q < 0 else -90)+180*0+_r.gauss(0, 6)); solid((cx+x, cy+y, 0, 0), (0, 0, .4), (.5, .5, .8), 'Block')
[put('Kami24', cx+x, cy+y, z, _r.uniform(0, 360)) for x, y, z in ((2.1, 5.4, PZ), (-4.9, 2.6, 0), (4.2, -3.4, 0), (-2.4, -6.2, 0))]
[denki(cx+x, cy+y, HH, (x, y) in ((-4, -3.6), (4, -3.6), (0, 3.2)), 15, 1.3) for x, y in ((-4, -3.6), (4, -3.6), (0, 3.2))]
g = GG(); B(g, (0, 0, .09), (.70, 1.70, .18), 'zoge24', 1, b=.02); k = [(.24*math.cos(a), -.42+.30*math.sin(a)) for a in np.linspace(0, 6.283, 17)[:-1]]; o = mesh('mk', [(x*(1+.12*math.sin(i*2.3)), y, .1815) for i, (x, y) in enumerate(k)], [tuple(range(16))], mat=M('tsuku21')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x, c.y)); g['tsuku21'].append(o); bl('Kagi24', g)      # 床に残る大きな鍵。指の当たる所が、すり減っている。深さは画面側で変える
KG = [(-6.3, -.6), (-4.6, -5.2), (0., -6.7), (4.6, -5.2), (6.3, -.6)]
for x, y in KG: put('Kagi24', cx+x, cy+y, 0, round(math.degrees(math.atan2(-x, y+1.5)))+180)
used = {k for n, *_ in L for k in (SETS.get(n) or [n])}      # 置いていない部品は、持って行かない
for k in list(K):
    if k not in used: bpy.data.objects.remove(K.pop(k))
for k in [k for k in SETS if not any(q in K for q in SETS[k])]: SETS.pop(k)
PT = dict(torii=(0, W0-10.5), iriguchi=(0, W0-1.2), fumen1=(0, FU[0]), fumen2=(0, FU[1]), naka=(0, W0+14.4), oku=(0, W1-1.3), rouka=(0, RK[1]-12.2), rend=(0, RK[1]+12.8), sho=(SHO[0]-.9, SHO[1]), hikae=(0, HK[1]-5.2), **{f'hako{i+1}': (HK[0]+x, HK[1]+y) for i, (x, y) in enumerate(MET)}, ban=(HK[0]+CHI[0], HK[1]+CHI[1]), tokei=(HK[0]+2.5, HK[1]+6.4), mon=(0, HK[1]+6.5), ongaku=(0, OG[1]-6.9), piano=(OG[0]+PI[0], OG[1]+PI[1]-1.45), dan=(0, OG[1]-1.2), **{f'kagi{i+1}': (OG[0]+x, OG[1]+y) for i, (x, y) in enumerate(KG)})
PT['lane'] = (LANE, .75); PT['ret'] = tuple(RET)
FAR0 = (0, 0, -300)
VIEWS = dict(niwa=((1.6, W0-12.4, 1.7), (-.2, W0+4, 2.0), 20, (0, W0-7, 0)), wata=((.5, W0-.6, 1.75), (0, W0+14, 1.1), 19, (1.2, W0+3.4, 0)), wata2=((-.9, W0+13.6, 1.7), (.3, W1, 1.3), 20, FAR0), soto=((-5.0, W0-3.2, 1.9), (2, W0+14, 2.2), 20, FAR0), rouka=((-.3, RK[1]-13.2, 1.6), (.15, RK[1]+8, 1.2), 22, FAR0), hikae=((2.6, HK[1]-5.9, 1.9), (-.8, HK[1]+5, 1.2), 18, (-2, HK[1]-2, 0)), hikae2=((1.2, HK[1]+.2, 1.8), (-5.8, HK[1]+1.4, .9), 24, FAR0), hako=((.1, HK[1]-.2, 1.5), (0, HK[1]+1.6, 1.2), 34, FAR0), ongaku=((4.2, OG[1]-7.4, 2.0), (-1.2, OG[1]+6, 1.4), 18, (0, OG[1]-3, 0)), ongaku2=((-6.5, OG[1]+2.5, 2.1), (4, OG[1]-6, .8), 18, FAR0), piano=((-2.3, OG[1]+2.9, 1.9), (.2, OG[1]+6.2, .9), 26, FAR0), piano2=((.2, OG[1]+4.0, 1.75), (0, OG[1]+5.6, .95), 30, FAR0))
