# 百灯の塔。ふつうの階（中心 0,0）と、主の階（中心 0,120）。塔の外（里に建てる）の部品も、ここで作る。
# 見本は art/raw の key_tou（外）・key_tou_naka（中）・key_tou_nushi（主の階）・tou_kodougu（小道具）
import re as re6; _s = open(f'{ROOT}/tools/stage6.py').read()
_l = lambda *q: '\n'.join(b for b in re6.split(r'\n(?=\S)', _s) if b.startswith(q))
H = [(-400, 0), (400, 0)]; land = lambda x, y: 0.
BOSS = 120.
CLEAR = [(0, 0, 12.2), (0, BOSS, 12.2)]; CORR = [(0, -8, 0, 6, 11.4), (-6, -8, 6, -8, 6.), (0, BOSS-8, 0, BOSS+6, 11.4), (-6, BOSS-8, 6, BOSS-8, 6.)]
exec(_l('bx = ', 'def quad(', 'def wall('))
wall0 = wall; ANA = cv2.resize((cv2.imread(f'{OUT}/kabe6_color.jpg').mean(2) < 45).astype(np.float32), (64, 64), interpolation=cv2.INTER_AREA); _e = open(f'{ROOT}/tools/stage8.py').read(); exec('\n'.join(b for b in re6.split(r'\n(?=\S)', _e) if b.startswith('def wall(')))      # 土壁は、剥げが同じ間隔で並ばないように貼る（八章と同じ）
_u = open(f'{ROOT}/tools/stage20.py').read(); exec('\n'.join(b for b in re6.split(r'\n(?=\S)', _u) if b.startswith(('def twist(', 'def shide20('))))
KEYS = ('plank', 'yuka6', 'ita6', 'kabe6', 'fusu6', 'shoji', 'shu', 'iron', 'straw', 'koke', 'kawara', 'glow', 'yami', 'nuno6', 'bronze')
GG = lambda: {k: [] for k in KEYS}
def bl(n, g):
    d = {}
    for o in (o for v in g.values() for o in v): d.setdefault(o.data.materials[0].name, []).append(o)
    build(n, d)
W, Y0, Y1, TOP = 15., -14.5, 14.5, 7.2      # 半分の幅、手前、奥、軒の高さ
R = random.Random(40)
def yuka(boss):      # 板の間。奥行きの向きに張る
    n = 74; w = 2*W/n; out = []
    for i in range(n):
        x = -W+(i+.5)*w; y = Y0-.4-R.uniform(0, 4)
        while y < Y1+.4:
            l = R.uniform(4.2, 7.5); a, b = max(y, Y0-.4), min(y+l, Y1+.4); y += l
            if b-a < .2: continue
            edge = max(abs(x)/W, abs((a+b)/2)/Y1) if boss else 0
            if edge > .86 and R.random() < .30:      # 割れた板。根元だけが残り、ささくれて起きる
                c = a+(b-a)*R.uniform(.25, .6); out.append(box(((x, (a+c)/2, -.045)), (w*.95, c-a, .09), 'yuka6', 0, (R.uniform(-.05, .05), 0, R.gauss(0, .02)), 2.2)); [out.append(box((x+R.uniform(-.1, .1), c+R.uniform(-.1, .5), R.uniform(.0, .07)), (w*R.uniform(.12, .3), R.uniform(.4, 1.0), .025), 'yuka6', 0, (R.uniform(.05, .3), R.uniform(-.2, .2), R.uniform(-.3, .3)), 1.2)) for _ in range(2)]; continue
            o = box((x, (a+b)/2, -.045+R.uniform(-.006, .0)), (w*.972, b-a-.012, .09), 'yuka6', 0, (0, R.gauss(0, .004), 0), 2.2); du, dv = R.random(), R.random(); uvs(o, lambda u, v, c, q: (u+du, v+dv)); out.append(o)
    return out
for nm, bs in (('YukaA40', 0), ('YukaB40', 1)):
    part(nm, 'yuka6', yuka(bs)); g = GG(); g['yami'].append(quad([(-W-1, Y0-1, -.16), (W+1, Y0-1, -.16), (W+1, Y1+1, -.16), (-W-1, Y1+1, -.16)], [(0, 0), (1, 0), (1, 1), (0, 1)], 'yami'))
    if bs:
        for cx, cy, a in ((-9.5, -7, .5), (9, -9.5, -.4), (10.5, 5.5, .9), (-10.6, 6.6, -.7), (-4.5, 10.6, 1.2)):      # 爪の跡。三本ずつ
            for k in (-1, 0, 1):
                d = Vector((math.cos(a), math.sin(a), 0)); n_ = Vector((-d.y, d.x, 0)); l = 1.5-.3*abs(k); c = Vector((cx, cy, .006))+n_*k*.27
                g['yami'].append(quad([tuple(c-d*l-n_*.012), tuple(c-d*l*.1-n_*.045), tuple(c+d*l), tuple(c-d*l*.1+n_*.045)], [(0, 0), (1, 0), (1, 1), (0, 1)], 'yami'))
    bl(nm+'u', g); SETS[nm] += SETS.pop(nm+'u')
def mado(g, y, w, z0, z1, torn):      # 破れ障子の窓。x=0 の面に立つ
    nx, nz = 5, 6; cw, ch = w/nx, (z1-z0)/nz
    holes = set()
    for _ in range(torn):
        a, b = R.randrange(nx), R.randrange(nz); holes |= {(a, b), (a+R.choice((-1, 0, 1)), b), (a, b+1), (a+1, b+R.choice((0, 1)))}
    for i in range(nx):
        for j in range(nz):
            a, b = y-w/2+i*cw, y-w/2+(i+1)*cw; c, d = z0+j*ch, z0+(j+1)*ch; u = (i*.14+y*.07) % 1, j*.13
            if (i, j) in holes:
                if R.random() < .75:      # 角にだけ残る紙
                    q = R.choice((0, 1)); e = R.uniform(.25, .7); P = [(0, a, d-ch*e), (0, b, d), (0, a, d)] if q else [(0, a, d), (0, b, d-ch*e), (0, b, d)]; P = [P[0], P[1], P[2], P[2]]
                    P = [tuple(p) for p in P]; me = bpy.data.meshes.new('q'); me.from_pydata(P[:3]+[(p[0]+.004, p[1], p[2]) for p in P[:3]], [], [(0, 1, 2), (5, 4, 3)]); ul = me.uv_layers.new(); ul.data.foreach_set('uv', np.array([(0, 0), (.1, .1), (0, .1), (0, .1), (.1, .1), (0, 0)], np.float32).ravel()); me.materials.append(M('shoji')); o = bpy.data.objects.new('q', me); bpy.context.collection.objects.link(o); g['shoji'].append(o)
                continue
            wall(g, 'shoji', (0, a), (0, b), c, d, (u, (u[0]+.16, u[1]+.14)))
    g['plank'] += [bx((0, y-w/2+w*i/nx, (z0+z1)/2), (.05, .028 if 0 < i < nx else .09, z1-z0), 'plank') for i in range(nx+1)]+[bx((0, y, z0+(z1-z0)*j/nz), (.045, w, .024 if 0 < j < nz else .09), 'plank', al=1) for j in range(nz+1)]
def kawa(boss, seed, back=False):      # 壁ひと側。x=0 の面、y は -14.5〜14.5。back は 奥の壁（階段の口を空ける）
    global R
    R = random.Random(seed); g = GG(); P = [-14.5, -8.7, -2.9, 2.9, 8.7, 14.5]
    g['plank'] += [bx((0, y, TOP/2), (.36, .36, TOP), 'plank', .02) for y in P]
    for z, t, d in ((3.55, .30, .24), (5.15, .26, .22), (TOP-.1, .42, .36)): g['plank'].append(bx((0, 0, z), (d, 29.2, t), 'plank', .02, al=1, sc=2.2))
    for i in range(5):
        a, b = P[i]+.18, P[i+1]-.18; c = (a+b)/2; mouth = back and i == 2
        if not mouth: wall(g, 'kabe6', (0, a), (0, b), 3.7, 5.03, ((R.random(), R.random()),)*1+((0, 0),) if False else None); wall(g, 'kabe6', (0, a), (0, b), 5.27, TOP-.3, ((.3*i, .5), (.3*i+(b-a)/2.6, .5+1.6/2.6)))
        g['plank'] += [bx((0, a+(b-a)*k/3, 4.35), (.12, .11, 1.4), 'plank') for k in (1, 2) if not mouth]
        if mouth: continue
        if boss: continue      # 主の階は、手すりだけ
        if back:      # 襖四枚
            for k in range(4):
                w_ = (b-a)/4; y = a+(k+.5)*w_; r = R.random(); wall(g, 'fusu6', (0 if k % 2 else .05, y-w_/2), (0 if k % 2 else .05, y+w_/2), .1, 3.4, ((r, .05), (r+w_/2.4, .05+3.3/2.4))); g['plank'] += [bx((.02, y+q*(w_/2-.02), 1.75), (.09, .05, 3.4), 'plank') for q in (-1, 1)]
            g['plank'] += [bx((0, c, z), (.16, b-a, .1), 'plank', al=1) for z in (.05, 3.38)]; continue
        g['plank'].append(bx((0, c, 1.12), (.16, b-a, .12), 'plank', .01, al=1)); g['ita6'] += boards(a, b, 0, True, .0, 1.06, .0, .24, 'ita6')
        if i == (3 if seed % 2 else 1):      # 障子の外れた間。桟だけが傾いて残る
            g['plank'] += [box((.0, a+.5+q*.5, 2.2), (.05, .05, 2.3), 'plank', 0, (.10+.07*q, 0, 0)) for q in range(3)]+[box((.1, a+1.1, 1.9+.5*q), (.04, 1.7, .03), 'plank', 0, (.14, 0, 0), 1.2, 1) for q in range(3)]; continue
        for q in (-1, 1): mado(g, c+q*(b-a)/4, (b-a)/2-.05, 1.2, 3.38, R.choice((1, 2, 2, 3)))
    return g
bl('KabeA40', kawa(0, 1)); bl('KabeB40', kawa(0, 2)); bl('KabeC40', kawa(0, 3, True)); bl('KabeN40', kawa(1, 5)); bl('KabeO40', kawa(1, 6, True))
def ran(l=5.44):      # 朱の低い手すり。鉄の金具
    g = GG(); g['shu'] += [bx((-l/2+.08, 0, .55), (.17, .17, 1.10), 'shu', .015), bx((0, 0, .98), (l, .11, .11), 'shu', .03, al=0), bx((0, 0, .66), (l, .09, .10), 'shu', .01, al=0), bx((0, 0, .14), (l, .12, .13), 'shu', .01, al=0)]+[lathe(((.70, .05), (.76, .065), (.80, .04), (.86, .065), (.93, .05)), 10, 'shu', .5, (x, 0)) for x in np.linspace(-l/2+1.0, l/2-.5, 4)]+[bx((x, 0, .4), (.075, .05, .46), 'shu') for x in np.linspace(-l/2+.45, l/2-.25, 11)]
    g['iron'] += [bx((-l/2+.08, 0, .14), (.19, .19, .26), 'iron', .01), bx((-l/2+.08, 0, 1.08), (.19, .19, .06), 'iron', .01)]+[bx((x, 0, .66), (.24, .10, .115), 'iron', .005) for x in (-l/2+.28, l/2-.2)]+[bx((x, 0, .14), (.24, .13, .145), 'iron', .005) for x in (-l/2+.28, l/2-.2)]; return g
bl('Ran40', ran())
g = GG(); g['plank'] += [lathe(((0, .44), (.1, .43), (3.5, .41), (TOP+.1, .39)), 18, 'plank', 1.3)]+[bx((0, 0, TOP+.05), (1.3, .34, .30), 'plank', .03, al=0), bx((0, 0, TOP+.05), (.34, 1.3, .30), 'plank', .03, al=1), bx((0, 0, TOP+.32), (.66, .66, .26), 'plank', .04)]; g['iron'] += [lathe(((0, .47), (.02, .485), (.20, .485), (.23, .46)), 18, 'iron', .8)]+[box((.452*math.cos(a), .452*math.sin(a), .46), (.03, .15, .50), 'iron', .005, (0, 0, a)) for a in np.arange(8)*math.pi/4]+[box((.478*math.cos(a), .478*math.sin(a), z), (.03, .04, .04), 'iron', .012, (0, 0, a)) for a in np.arange(8)*math.pi/4 for z in (.11, .36, .60)]; bl('Hashira40', g)
def hari():      # 太い梁と、闇へ上がる屋根裏
    g = GG(); z = TOP+.55
    for y in (-10.8, -3.6, 3.6, 10.8): g['plank'] += [tube([(-15.2, y, z), (-7, y, z+.14), (0, y, z+.20), (7, y, z+.14), (15.2, y, z)], .34, 'plank', 9, 2.0), bx((0, y, z+1.9), (17, .30, .40), 'plank', .03, al=0, sc=2)]+[bx((x, y, z+1.1), (.30, .28, 1.6), 'plank', .02) for x in (-8.2, -4.1, 0, 4.1, 8.2)]
    for x in (-12.3, 12.3): g['plank'].append(bx((x, 0, z-.02), (.42, 29.6, .46), 'plank', .03, al=1, sc=2))
    for x in (-5.2, 5.2): g['plank'].append(bx((x, 0, z+.50), (.40, 29.4, .46), 'plank', .03, al=1, sc=2))
    an = math.atan2(4.6, 15.2); L_ = math.hypot(4.6, 15.2)
    for q in (-1, 1):
        g['plank'] += [box((q*7.6, y, z+.15+2.3), (L_, .13, .17), 'plank', 0, (0, q*an, 0), 2, 0) for y in np.linspace(Y0, Y1, 30)]; P = [(q*15.3, Y0-.6, z+.1), (0, Y0-.6, z+4.75), (0, Y1+.6, z+4.75), (q*15.3, Y1+.6, z+.1)]; g['ita6'].append(quad(P, [(0, 0), (6, 0), (6, 11), (0, 11)], 'ita6', True))
    for q in (-1, 1):      # 壁の上と、妻の板。外の明かりが漏れないように塞ぐ
        g['ita6'].append(quad([(q*15.02, Y0-.3, TOP-.2), (q*15.02, Y1+.3, TOP-.2), (q*15.02, Y1+.3, z+.4), (q*15.02, Y0-.3, z+.4)], [(0, 0), (11, 0), (11, .4), (0, .4)], 'ita6', True)); y = q*(Y1+.02)
        for e in (-1, 1): g['ita6'].append(quad([(e*15.2, y, TOP-.2), (0, y, TOP-.2), (0, y, z+4.75), (e*15.2, y, z+.2)], [(0, 0), (6, 0), (6, 2.2), (0, .4)], 'ita6', True))
    g['plank'].append(bx((0, 0, z+4.5), (.4, 29.6, .5), 'plank', .02, al=1, sc=2)); return g
bl('Hari40', hari())
def kaidan():      # 急で広い階段。奥の口から霧の中へ。足元が y=0、奥へ 7.2m、上へ 7.0m
    g = GG(); n = 20; D_, Z_ = 7.2, 7.0
    for i in range(n): g['plank'] += [bx((0, (i+.5)*D_/n, (i+1)*Z_/n-.04), (3.7, D_/n+.07, .075), 'plank', .012, al=0, sc=1.6), bx((0, (i+.98)*D_/n, (i+.5)*Z_/n), (3.6, .03, Z_/n), 'plank', 0, al=0)]
    a = math.atan2(Z_, D_); L_ = math.hypot(Z_, D_)
    for q in (-1, 1): g['plank'] += [box((q*1.92, D_/2, Z_/2+.02), (.14, L_, .46), 'plank', .015, (a, 0, 0), 2, 1), box((q*1.92, D_/2, Z_/2+1.05), (.10, L_, .12), 'plank', .03, (a, 0, 0), 2, 1), box((q*1.92, D_/2, Z_/2+.68), (.06, L_, .08), 'plank', .01, (a, 0, 0), 2, 1), bx((q*1.92, -.02, .75), (.22, .22, 1.6), 'plank', .03), bx((q*1.92, D_, Z_+.5), (.20, .20, 1.7), 'plank', .03)]+[bx((q*1.92, (i+.5)*D_/7, (i+.5)*Z_/7+.55), (.07, .07, 1.1), 'plank') for i in range(1, 7)]
    return g
bl('Kaidan40', kaidan())
def chochin(lit, r=.62, h=1.35):      # 大きな提灯。黒い鉄の口、鎖と鉤。z=0 が底
    g = GG(); m = 'glow' if lit else 'shoji'; n = 15; pf = []
    for i in range(n*2+1): t = i/(n*2); pf.append((.10+h*t, r*(.56+.44*math.sin(math.pi*t)**.62)*(1 if i % 2 else .965)))
    o = lathe(pf, 22, m, 1.2); g[m].append(o)
    if lit: g['plank'] += [lathe(((.10+h*t-.006, r*(.56+.44*math.sin(math.pi*t)**.62)*.972), (.10+h*t+.006, r*(.56+.44*math.sin(math.pi*t)**.62)*.972)), 22, 'ita6', .5) for t in np.arange(1, n)/n]
    g['iron'] += [lathe(((-.06, r*.50), (-.05, r*.56), (.10, r*.58), (.12, r*.52)), 20, 'iron', .6), lathe(((-.05, .001), (-.05, r*.52)), 20, 'iron', .6), lathe(((h+.08, r*.52), (h+.10, r*.58), (h+.26, r*.56), (h+.27, r*.46)), 20, 'iron', .6), tube([(-r*.56, 0, h+.2), (-r*.50, 0, h+.52), (0, 0, h+.74), (r*.50, 0, h+.52), (r*.56, 0, h+.2)], .018, 'iron', 6)]+[tube([(0, 0, h+.72+.19*k), (.045, 0, h+.80+.19*k), (0, 0, h+.92+.19*k), (-.045, 0, h+.80+.19*k), (0, 0, h+.72+.19*k)] if k % 2 else [(0, 0, h+.72+.19*k), (0, .045, h+.80+.19*k), (0, 0, h+.92+.19*k), (0, -.045, h+.80+.19*k), (0, 0, h+.72+.19*k)], .012, 'iron', 5) for k in range(5)]; g['plank'].append(tube([(0, 0, h+1.6), (0, 0, h+4.2)], .012, 'iron', 4)); return g
bl('ChoA40', chochin(True)); bl('ChoX40', chochin(False))
for n_, l_ in (('HiA40', True), ('HiX40', False)): g = chochin(l_); g['plank'] = g['plank'][:-1]; bl(n_, g)      # 塔の軒に下げる。吊り紐の無い物
def andon():      # 細い黒い枠の、背の高い置き行灯
    g = GG(); a = .25
    for x in (-a, a):
        for y in (-a, a): g['plank'].append(bx((x, y, .70), (.045, .045, 1.28), 'plank', .004))
    g['plank'] += [bx((0, 0, .06), (.68, .68, .05), 'plank', .01)]+[bx((x, y, .02), (.14, .14, .05), 'plank') for x in (-.24, .24) for y in (-.24, .24)]
    for z in (.50, 1.33): g['plank'] += [bx((0, q*a, z), (.55, .05, .05), 'plank', al=0) for q in (-1, 1)]+[bx((q*a, 0, z), (.05, .55, .05), 'plank', al=1) for q in (-1, 1)]
    g['plank'] += [bx((q*.14, 0, 1.42), (.04, .04, .17), 'plank') for q in (-1, 1)]+[bx((0, 0, 1.51), (.40, .05, .045), 'plank', .01, al=0), bx((0, 0, 1.345), (.05, .5, .03), 'plank')]
    for q in (-1, 1): wall(g, 'glow', (-a, q*(a-.012)), (a, q*(a-.012)), .52, 1.31, ((0, 0), (.25, .4))); wall(g, 'glow', (q*(a-.012), -a), (q*(a-.012), a), .52, 1.31, ((0, 0), (.25, .4)))
    return g
bl('Andon40', andon())
g = GG(); g['plank'] += [bx((0, 0, .46), (.78, .60, .05), 'plank', .01, al=0)]+[bx((0, q*.285, .50), (.78, .04, .05), 'plank', al=0) for q in (-1, 1)]+[bx((q*.37, 0, .50), (.04, .60, .05), 'plank', al=1) for q in (-1, 1)]+[box((a*.31, b*.22, .22), (.075, .075, .46), 'plank', .01, (b*-.08, a*.08, 0)) for a in (-1, 1) for b in (-1, 1)]+[bx((0, 0, .17), (.56, .05, .05), 'plank', al=0), box((.16, -.10, .505), (.46, .022, .022), 'plank', .005, (0, 0, .5), 1, 0)]; g['bronze'].append(lathe(((.49, .09), (.50, .12), (.56, .19), (.57, .18), (.53, .12), (.53, .001)), 18, 'bronze', .5, (-.08, .05))); g['glow'].append(lathe(((.57, .012), (.60, .026), (.64, .018), (.70, .001)), 8, 'glow', .3, (-.08, .05))); bl('Abura40', g)
def shime():      # 柱のあいだに張る、太い注連縄。幅 6.9、垂れ 1.1
    g = GG(); sg = lambda x: 5.6-1.15*(1-(x/3.45)**2); g['straw'] += twist([(-3.45+6.9*i/26, 0, sg(-3.45+6.9*i/26)) for i in range(27)], .17)+[lathe(((sg(x)-.66, .10), (sg(x)-.58, .12), (sg(x)-.22, .075), (sg(x)-.10, .03)), 9, 'straw', .4, (x, -.02)) for x in (-1.7, 0, 1.7)]
    for x in (-2.55, -.85, .85, 2.55): g['shoji'] += shide20(x, -.04, sg(x)-.12, 1.45)
    return g
bl('Shime40', shime())
# ---------------- 置く（ふつうの階）
def heya(cy, boss):
    put('YukaB40' if boss else 'YukaA40', 0, cy, 0); put('Hari40', 0, cy, 0)
    a, b, c = ('KabeN40', 'KabeN40', 'KabeO40') if boss else ('KabeA40', 'KabeB40', 'KabeC40')
    put(a, -W, cy, 0, 180); put(b, W, cy, 0, 0); put(c, 0, cy+Y1, 0, 90); put('KabeN40' if boss else 'KabeC40', 0, cy+Y0, 0, 270)
    for x in (-12.3, 12.3):
        for y in (-10.8, -3.6, 3.6, 10.8): put('Hashira40', x, cy+y, 0); solid((x, cy+y, 0, 0), (0, 0, 3.6), (.9, .9, 7.2))
    for x in (-4.2, 4.2): put('Hashira40', x, cy+13.2, 0)
    put('Kaidan40', 0, cy+12.4, 0); solid((0, cy+16, 0, 0), (0, 0, 3), (4.2, 7.2, 6)); put('Abura40', 6.0, cy+12.6, 0, 12)
    put('ChoA40' if boss else 'ChoX40', 5.7, cy+12.1, 2.35)      # 階を越えると灯る。画面側で、灯の入った方と差し替える
    for q in (-1, 1): solid((0, cy, 0, 0), (q*(W+.25), 0, 5), (.5, 31, 10), 'House'); solid((0, cy, 0, 0), (0, q*(Y1+.25) if q < 0 else Y1+8, 5), (31, .5, 10), 'House')
    solid((0, cy, 0, 0), (0, 0, -1), (34, 50, 2), 'Floor'); solid((0, cy, 0, 0), (0, 0, TOP+5.8), (34, 34, .5), 'House')
    if not boss:
        for x, y in ((-13.9, -9.6), (-13.9, 5.4), (13.9, -5.2), (13.9, 8.4), (-7.6, 13.5), (8.9, 13.6), (-8.5, -13.6), (7.5, -13.6)): put('Andon40', x, cy+y, 0, R.uniform(-9, 9)); LIGHT.append((x*.95, cy+y*.95, 1.1, 15, 1.15))
        return
    for q in (-1, 1):
        for i in range(5): put('Ran40', q*W, cy-11.6+5.8*i, 0, 90)
        for i in range(5): i == 2 and q > 0 or put('Ran40', -11.6+5.8*i, cy+q*Y1, 0, 0)
        for y in (-7.2, 0, 7.2): put('Shime40', q*12.3, cy+y, 0, 90*q)
    k = random.Random(9)
    for q in (-1, 1):      # 灯の無い白い提灯が、梁から音もなく並ぶ
        for i in range(8): put('ChoX40', q*8.6+k.uniform(-.25, .25), cy-11+3.1*i, k.uniform(5.7, 6.5), k.uniform(0, 90), 0, k.choice((.5, .58, .68, .8)))
        for i in range(5): put('ChoX40', q*5.6+k.uniform(-.2, .2), cy-6+4.1*i, k.uniform(6.2, 6.8), k.uniform(0, 90), 0, k.choice((.42, .5, .6)))
    LIGHT.append((5.5, cy+11.6, 2.9, 20, 1.6))
heya(0, False); heya(BOSS, True)
PT['enter'] = (0, -9); PT['enterB'] = (0, BOSS-9); PT['hi'] = (5.7, 12.1, 3.1); PT['hiB'] = (5.7, BOSS+12.1, 3.1)
# ---------------- 塔の外。里に建てる（置く所は Village.luau）
def kai(w=8.6, h=3.5, lod=1):      # 一層。下の屋根の上に載る。z=0 が縁の高さ、屋根の軒が h
    g = GG(); a = w/2; g['plank'] += [bx((0, 0, -.08), (w+2.0, w+2.0, .16), 'plank', 0, sc=2)]
    for q in (-1, 1):      # 回り縁の手すり
        for z, t in ((.34, .07), (.62, .08)): g['plank'] += [bx((0, q*(a+.86), z), (w+2.3, t, t), 'plank', al=0), bx((q*(a+.86), 0, z), (t, w+2.3, t), 'plank', al=1)]
        for x in np.linspace(-a-.86, a+.86, 7): g['plank'] += [bx((x, q*(a+.86), .34), (.09, .09, .74), 'plank'), bx((q*(a+.86), x, .34), (.09, .09, .74), 'plank')]
        for x in np.linspace(-a, a, 4): g['plank'] += [bx((x, q*a, h/2), (.26, .26, h), 'plank'), bx((q*a, x, h/2), (.26, .26, h), 'plank')]
        for z, t in ((.12, .24), (2.15, .2), (h-.1, .3)): g['plank'] += [bx((0, q*a, z), (w+.3, .2, t), 'plank', al=0), bx((q*a, 0, z), (.2, w+.3, t), 'plank', al=1)]
        for k in range(3):
            b = -a+w*(k+.5)/3; c = w/6-.1
            for side in (0, 1):
                p = (lambda u: (q*a*.985, u)) if side else (lambda u: (u, q*a*.985))
                if k == 1: wall(g, 'yami', p(b-c*.42), p(b+c*.42), .24, 2.05); [wall(g, 'shoji', p(b+s*c*.72-c*.28), p(b+s*c*.72+c*.28), .3, 2.05) for s in (-1, 1)]; g['plank'] += [bx((*p(b+s*c*.72+c*e), 1.15), (.05, .03, 1.8) if not side else (.05, .03, 1.8), 'plank') for s in (-1, 1) for e in (-.28, -.09, .1, .28)]
                else: wall(g, 'kabe6', p(b-c), p(b+c), .2, 2.1, ((.3*k+.1*side, 0), (.3*k+.1*side+c*2/2.6, .75)))
                wall(g, 'kabe6', p(b-c-.1), p(b+c+.1), 2.2, h-.2, ((.2*k, .8), (.2*k+1, 1.2)))
    t, b, pt = roof(w+4.4, w+4.4, h-.12, h+2.5, .3, up=.55, nu=10, nt=4, sc=2.4); g['kawara'] += t; g['plank'] += b
    for s in range(4): p = [Vector(pt(s, -1, t_))+Vector((0, 0, .07)) for t_ in np.linspace(0, .9, 6)]; g['kawara'] += [tube(p, .13, 'kawara', 6, 1.4), box(tuple(p[0]+Vector((0, 0, .14))), (.28, .28, .34), 'kawara', .04, sc=2.4)]
    for i in range(13):
        x = -(w+3.6)/2+(w+3.6)*i/12
        for s in (-1, 1): g['plank'] += [box((x, s*(a+1.25), h-.02), (.10, 1.7, .12), 'plank', 0, (s*-.10, 0, 0)), box((s*(a+1.25), x, h-.02), (1.7, .10, .12), 'plank', 0, (0, s*.10, 0))]
    return g
bl('Kai40', kai())
def dai():      # 石垣と石段、一層目（暖簾の口）。正面が -y、z=0 が地面
    g = GG(); r = random.Random(12); HW, HZ = 6.8, 1.5
    g['koke'] += [box((0, 0, HZ/2-.1), (2*HW-.5, 2*HW-.5, HZ+.1), 'koke', .02, sc=1.9), box((0, 0, HZ-.04), (2*HW+.1, 2*HW+.1, .16), 'koke', .05, sc=1.9)]
    for s in range(4):
        for j in range(3):
            x = -HW
            while x < HW-.05:
                w = min(r.uniform(.55, 1.05), HW-x); u = x+w/2; z = (j+.5)*(HZ-.1)/3; q = HW-.10+r.uniform(-.06, .08); x += w
                if s == 0 and abs(u) < 2.2: continue
                p = ((u, -q), (q, u), (-u, q), (-q, -u))[s]; g['koke'].append(box((*p, z), (w*.97, .55, (HZ-.1)/3*.97) if s % 2 == 0 else (.55, w*.97, (HZ-.1)/3*.97), 'koke', .07, (r.gauss(0, .02), r.gauss(0, .02), r.gauss(0, .02)), 1.6))
    for i in range(6): g['koke'].append(box((0, -HW-.25-.42*(5-i), .125+.25*i-.05), (4.3, .50, .30), 'koke', .04, (r.gauss(0, .006), 0, 0), 1.7))
    for q in (-1, 1): g['koke'] += [box((q*2.45, -HW-1.3, .72), (.5, 3.1, .42), 'koke', .05, (math.atan2(1.5, 2.6), 0, 0), 1.7)]
    a = 4.9; h = 4.0; z0 = HZ+.04; g['plank'].append(bx((0, 0, z0+.02), (2*a+.5, 2*a+.5, .08), 'plank', sc=2))
    for q in (-1, 1):
        for x in (-a, -1.75, 1.75, a): g['plank'] += [bx((x, q*a, z0+h/2), (.34, .34, h), 'plank', .02), bx((q*a, x, z0+h/2), (.34, .34, h), 'plank', .02)]
        for z, t in ((.16, .3), (2.9, .26), (h-.1, .34)): (g['plank'].append(bx((0, q*a, z0+z), (2*a+.4, .24, t), 'plank', .01, al=0)) if not (q < 0 and z < 1) else g['plank'].extend(bx((e*3.3, q*a, z0+z), (3.2, .24, t), 'plank', .01, al=0) for e in (-1, 1))); g['plank'].append(bx((q*a, 0, z0+z), (.24, 2*a+.4, t), 'plank', .01, al=1))
        for k in (-1, 0, 1):
            b, c = ((0, 1.6) if k == 0 else (k*3.32, 1.42))
            for side in (0, 1):
                p = (lambda u: (q*a, u)) if side else (lambda u: (u, q*a))
                wall(g, 'kabe6', p(b-c), p(b+c), z0+3.0, z0+h-.2)
                if k == 0 and not side and q < 0: continue
                wall(g, 'kabe6', p(b-c), p(b+c), z0+1.1, z0+2.8, ((.35*k+.2*side, 0), (.35*k+.2*side+c*2/2.6, .65))); g['ita6'] += boards(b-c, b+c, q*(a+.03), bool(side), z0+.25, z0+1.12, 0, .26, 'ita6')
    g['yami'] += [quad([(-1.6, -a+.9, z0), (1.6, -a+.9, z0), (1.6, -a+.9, z0+2.9), (-1.6, -a+.9, z0+2.9)], [(0, 0), (1, 0), (1, 1), (0, 1)], 'yami', True)]+[quad([(e*1.58, -a, z0), (e*1.58, -a+.9, z0), (e*1.58, -a+.9, z0+2.9), (e*1.58, -a, z0+2.9)], [(0, 0), (1, 0), (1, 1), (0, 1)], 'yami', True) for e in (-1, 1)]
    for k in range(4): x = -1.14+.76*k; w = .36; g['nuno6'].append(quad([(x-w, -a-.16-.03*(k % 2), z0+1.55+.06*(k % 2)), (x+w, -a-.13, z0+1.52+.05*(k // 2)), (x+w, -a-.14, z0+2.8), (x-w, -a-.14, z0+2.8)], [(.07+.25*k, .55), (.18+.25*k, .55), (.18+.25*k, .9), (.07+.25*k, .9)], 'nuno6', True))
    g['plank'].append(bx((0, -a-.14, z0+2.82), (3.5, .06, .06), 'plank', al=0))
    t, b, pt = roof(2*a+5.2, 2*a+5.2, z0+h-.15, z0+h+2.7, .3, up=.6, nu=14, nt=5, sc=2.4); g['kawara'] += t; g['plank'] += b
    for s in range(4): p = [Vector(pt(s, -1, t_))+Vector((0, 0, .08)) for t_ in np.linspace(0, .9, 7)]; g['kawara'] += [tube(p, .15, 'kawara', 6, 1.4), box(tuple(p[0]+Vector((0, 0, .16))), (.32, .32, .4), 'kawara', .04, sc=2.4)]
    for i in range(17):
        x = -7.1+14.2*i/16
        for s in (-1, 1): g['plank'] += [box((x, s*(a+1.5), z0+h-.02), (.11, 2.0, .13), 'plank', 0, (s*-.10, 0, 0)), box((s*(a+1.5), x, z0+h-.02), (2.0, .11, .13), 'plank', 0, (0, s*.10, 0))]
    return g
bl('Dai40', dai())
g = GG(); g['koke'] += [box((0, 0, .12), (1.15, 1.15, .28), 'koke', .05), lathe(((.24, .42), (.36, .36), (.5, .26), (1.45, .22), (1.55, .30), (1.72, .46), (1.80, .44)), 12, 'koke', 1.3), lathe(((2.28, .74), (2.34, .72), (2.48, .44), (2.62, .24), (2.70, .12), (2.78, .17), (2.90, .13), (2.98, .01)), 12, 'koke', 1.3)]+[box((x, y, 2.03), (.16, .16, .5), 'koke', .02) for x in (-.27, .27) for y in (-.27, .27)]; g['yami'].append(box((0, 0, 2.03), (.42, .42, .42), 'yami')); bl('Ishi40', g)
LO = 400.      # 塔の下見だけ、遠くに建てて見る（list には入れない）
if LOOK:
    L2 = len(L); put('Dai40', 0, LO, 0); z = 1.54+4.0+1.15; s = 1.
    for i in range(12): put('Kai40', 0, LO, z, 0, 0, s); z += 3.5*s+1.05*s; s *= .955
    for q in (-1, 1): put('Ishi40', q*3.7, LO-9.6, 0)
    z = 5.4
    for i in range(12):
        for q in (-1, 1): put('HiA40' if i < 3 else 'HiX40', q*7.2*.955**i, LO-7.2*.955**i, z-1.6, 0, 0, .55)
        z += 4.55*.955**i
FAR0 = (0, 0, -300)
VIEWS = dict(a=((-1.2, -13.6, 2.5), (.3, 6, 2.6), 18, (1.5, -2, 0)), b=((-1.2, BOSS-13.6, 2.5), (.3, BOSS+6, 2.6), 18, (1.5, BOSS-2, 0)), c=((3, 2, 1.9), (5.4, 12, 2.6), 24, FAR0), d=((-4, -8, 1.8), (-14, 4, 2.4), 24, FAR0), e=((-7, LO-27, 2.0), (0, LO, 9.5), 22, (-2, LO-15, 0)), f=((2.5, LO-16, 2), (0, LO-5, 3.6), 24, FAR0))
