# 正月の催しの討伐　獅子ヶ峰。雪の参道を登り、雲の上の丸い祭り場で大獅子と戦う。rbx_stage.py から読み込む（python tools/rbx_stage.py 20）
# 見本は art/raw/raid_sando.jpg と raid_top.jpg。獅子は体長 17m・一度の突進で 22m 進むので、祭り場は直径 90m。戦う円の中には、何も置かない
H = [(-190, 0), (-136, 0), (-114, 7), (-102, 7), (-80, 14), (-70, 14), (-52.4, 19.6), (80, 19.6)]
TOPZ, R0 = 19.6, 45.; STAIRS = ((-136, -114), (-102, -80), (-70, -52.4)); SW = 4.3
CLEAR = [(0, -146, 7.5), (0, -108, 6.2), (0, -75, 5.8), (0, 0, R0)]; CORR = [(0, -146, 0, -40, SW)]
def land(x, y):
    d = sd(x, y); z = hy(y)+.03*wob(x*2, y*2); k = sm((y+66)/14)      # k: 参道の森 → 山の頂
    up = 6.0*sm((d-1.6)/20)-34*sm((d-31)/38)+(.5*wob(x, y)+.35)*sm((d-1)/6); dn = -30*sm((d-11)/20)+(.35*wob(x*1.3, y)+.25)*sm((d-1)/3)-2.5*sm((d-9)/3)
    return z+up*(1-k)+dn*k
def t_eda(): a = cv2.imread(f'{OUT}/frond_color.png', -1).astype(np.float32); g = np.random.default_rng(3); n = cv2.GaussianBlur(np.pad(g.normal(0, 1, (S, S)), 60, mode='wrap'), (0, 0), 15)[60:-60, 60:-60].astype(np.float32); n = np.clip(n/n.std()*.9+.35, 0, 1)[..., None]; l = a[..., :3].mean(2, keepdims=True)/44; return a[..., :3]*.8*(1-n)+A5(196, 184, 172)*np.clip(.55+.42*l, 0, 1.15)*n, a[..., 3]
A5 = lambda *q: np.array(q, np.float32)
if need('yukieda'): c_, a_ = t_eda(); save('yukieda', c_, .95, 2, a_)
if need('kumo'):
    g = np.random.default_rng(12); n = sum(w*(lambda q: q/q.std())(cv2.GaussianBlur(np.pad(g.normal(0, 1, (S, S)), 256, mode='wrap'), (0, 0), s)[256:-256, 256:-256]) for s, w in ((60, .6), (24, .3), (9, .12))); save('kumo', (A5(188, 176, 166)+n[..., None]*A5(9, 9, 10)).astype(np.float32), 1., .6)
if need('taikoe'):      # 太鼓の皮：灰を帯びた革。縁は黒く汚れる
    y, x = np.mgrid[:S, :S]/S-.5; r = np.hypot(x, y)*2; g = np.random.default_rng(4); n = cv2.GaussianBlur(g.normal(0, 1, (S, S)), (0, 0), 14); n /= n.std(); k = np.clip((r-.80)/.2, 0, 1); k2 = np.clip(1-r/.42, 0, 1)*.16; save('taikoe', A5(112, 146, 168)*(1-.55*k-k2+.035*n)[..., None].astype(np.float32), .9, 1.5)
bx = lambda c, s_, m='koke', b=.0, rot=(0, 0, 0), sc=1.4, al=2: box(c, s_, m, b, rot, sc, al)
def field(name, m, x0, x1, y0, y1, n, k, fn, sc=2.6, keep=None):      # 高さの面
    V = [(x0+(x1-x0)*i/n, y0+(y1-y0)*j/k) for j in range(k+1) for i in range(n+1)]; Z = [fn(x, y) for x, y in V]; F = [f for j in range(k) for i in range(n) for f in [(j*(n+1)+i, j*(n+1)+i+1, (j+1)*(n+1)+i+1, (j+1)*(n+1)+i)] if keep is None or keep(*V[f[0]])]
    o = mesh('f', [(x, y, z) for (x, y), z in zip(V, Z)], F, mat=M(m)); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x/sc, c.y/sc)); return o
def snowcap(o, h_=.10, nz_=.45, seed=0, m='yuki'):      # 上を向いた面に雪を載せる
    d = o.data; V, F = [], []; ix = {}
    for p in d.polygons:
        if p.normal.z < nz_: continue
        f = []
        for v in p.vertices:
            if v not in ix: ix[v] = len(V); c = d.vertices[v].co; V.append((c.x*1.015, c.y*1.015, c.z+h_*(.65+.5*math.sin(c.x*2.1+c.y*1.7+seed))))
            f.append(ix[v])
        F.append(tuple(f))
    q = mesh('sn', V, F, mat=M(m)); bm = bmesh.new(); bm.from_mesh(q.data); e = [k for k in bm.edges if k.is_boundary]; r = bmesh.ops.extrude_edge_only(bm, edges=e); vs = [k for k in r['geom'] if isinstance(k, bmesh.types.BMVert)]
    for v in vs: v.co.z -= h_*1.7; v.co.x *= 1.004; v.co.y *= 1.004
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(q.data); bm.free(); up = sum(p.normal.z*p.area for p in q.data.polygons if abs(p.normal.z) > .3)
    if up < 0: q.data.flip_normals()
    q.data.uv_layers.new(); cube(q, 2.2); return q
# ---------------- 地面
for i, (a, b) in enumerate(((-172, -112), (-112, -58))): ground(f'LandY{i}', -82, 82, a, b, 'yuki', 1.5, 3.4)
ground('LandY2', -76, 76, -58, 22, 'yuki', 1.6, 3.4); ground('LandY3', -76, 76, 22, 88, 'yuki', 1.6, 3.4)
# 石畳：同じ三十度の扇を十二枚。目地に雪が残る
PR, NR = 42.5, 30; ps = []
for i in range(NR):
    r0, r1 = 1.2+(PR-1.2)*i/NR, 1.2+(PR-1.2)*(i+1)/NR; n = max(1, round((r0+r1)/2*math.pi/6/1.9)); o_ = random.random()      # 継ぎ目が一直線に揃わないように、輪ごとにずらす
    for j in range(n):
        g0, g1 = .035/r1, .035; a0, a1 = (j+o_)/n*math.pi/6+g0, (j+1+o_)/n*math.pi/6-g0; q0, q1 = r0+g1, r1-g1; z = .10+random.uniform(-.016, .016); t = [random.uniform(-.008, .008) for _ in range(4)]; b_ = .05
        am = (a0+a1)/2; P = [(q0, a0), (q1, a0), (q1, am), (q1, a1), (q0, a1), (q0, am)]; top = [(q+(b_ if q == q0 else -b_), a+(b_/q)*(1 if a == a0 else -1 if a == a1 else 0)) for q, a in P]
        V = [(q*math.cos(a), q*math.sin(a), z+t[k % 4]) for k, (q, a) in enumerate(top)]+[(q*math.cos(a), q*math.sin(a), -.03) for q, a in P]
        o = mesh('s', V, [(0, 1, 2, 3, 4, 5)]+[(k+6, (k+1) % 6+6, (k+1) % 6, k) for k in range(6)], mat=M('koke'), smooth=False); o.data.uv_layers.new(); u0, v0 = random.random(), random.random(); uvs(o, lambda u, v, c, q: (u0+c.x/3.1, v0+c.y/3.1)); ps.append(o)
part('Shiki', 'koke', ps); part('ShikiC', 'koke', [lathe([(-.05, 1.16), (.09, 1.14), (.11, 1.0), (.11, .01)], 20, 'koke', 3.1, sm=False)]); put('ShikiC', 0, 0, TOPZ)
# 縁石：雪をかぶる
ps, sn = [], []
for j in range(8):
    a0, a1 = j/8*math.pi/6+.004, (j+1)/8*math.pi/6-.004; r0, r1 = PR+.05, PR+1.05; h_ = .26+random.uniform(-.02, .02); f = lambda r, a, z: (r*math.cos(a), r*math.sin(a), z); V = [f(r0, a0, -.1), f(r1, a0, -.1), f(r1, a1, -.1), f(r0, a1, -.1), f(r0+.05, a0+.001, h_), f(r1-.05, a0+.001, h_), f(r1-.05, a1-.001, h_), f(r0+.05, a1-.001, h_)]
    o = mesh('e', V, [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], mat=M('koke'), smooth=False); cube(o, 1.9); ps.append(o)
part('Fuchi', 'koke', ps)
for k in range(12): put('Shiki', 0, 0, TOPZ, 30*k); put('Fuchi', 0, 0, TOPZ, 30*k)
# 石畳に吹き溜まった雪：外ほど多い
for k in range(3):
    g = np.random.default_rng(60+k); ph = g.uniform(0, 6, 4); rr = lambda a: 1+.28*math.sin(a*2+ph[0])+.18*math.sin(a*3+ph[1])+.10*math.sin(a*5+ph[2]); V, F = [(0, 0, .07)], []; n = 28
    for j, (q, z) in enumerate(((.4, .065), (.75, .04), (1., -.02))): V += [(q*rr(2*math.pi*i/n)*math.cos(2*math.pi*i/n)*1.5, q*rr(2*math.pi*i/n)*math.sin(2*math.pi*i/n), z) for i in range(n)]
    F = [(0, 1+i, 1+(i+1) % n) for i in range(n)]+[(1+j*n+i, 1+(j+1)*n+i, 1+(j+1)*n+(i+1) % n, 1+j*n+(i+1) % n) for j in range(2) for i in range(n)]; o = mesh('d', V, F, mat=M('yuki')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x/2.6, c.y/2.6)); part(f'Fuki{k}', 'yuki', [o])
n_ = 0
while n_ < 84:
    a, r_ = random.uniform(0, 6.283), PR*math.sqrt(random.random())
    if random.random() > (r_/PR)**3.2: continue
    n_ += 1; put(f'Fuki{n_ % 3}', r_*math.cos(a), r_*math.sin(a), TOPZ+.10, math.degrees(a)+90+random.gauss(0, 14), 0, random.uniform(.7, 1.9))
# ---------------- 石段：一段ずつ、踏面の奥と端に雪
g = G_('koke', 'yuki')
for i in range(10):
    x = -SW
    while x < SW-.05: w = min(random.uniform(.9, 1.7), SW-x); w = SW-x if SW-x-w < .5 else w; g['koke'].append(bx((x+w/2, .22+.44*i+random.uniform(-.015, .015), .07+.14*i-.10+random.uniform(-.01, .01)), (w-.025, .50, .24), 'koke', .03, (random.gauss(0, .008), random.gauss(0, .008), random.gauss(0, .008)), 1.9)); x += w
    y = .44*i; z = .14*i+.09; f = lambda x_: .055+.03*math.sin(x_*1.3+i*2)+.02*math.sin(x_*3.1+i); n = 22; wv = [.10+.10*math.sin(x_*.9+i*1.7)+.05*math.sin(x_*2.7+i)-.09*math.exp(-(x_/1.6)**2)*1.2 for x_ in np.linspace(-SW, SW, n+1)]; V = []
    for k, x_ in enumerate(np.linspace(-SW, SW, n+1)): V += [(x_, y+.47, z+f(x_)), (x_, y+.30-wv[k]*.5, z+f(x_)*.9), (x_, y+.22-wv[k], z-.03)]
    o = mesh('q', V, [(k*3+j+1, (k+1)*3+j+1, (k+1)*3+j, k*3+j) for k in range(n) for j in range(2)], mat=M('yuki')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x/2.6, c.y/2.6+c.z)); g['yuki'].append(o)
an = math.atan2(1.4, 4.4)
for q in (-1, 1): g['koke'].append(bx((q*(SW+.32), 2.2, .72), (.56, 4.62, .62), 'koke', .04, (an, 0, 0), 1.9)); g['yuki'].append(bx((q*(SW+.32), 2.2, 1.07), (.60, 4.66, .13), 'yuki', .05, (an, 0, 0), 2.6))
build('Dan', g); g = G_('koke', 'yuki'); g['koke'].append(bx((0, 0, .45), (.86, .86, 1.5), 'koke', .05, sc=1.9)); g['yuki'].append(bx((0, 0, 1.24), (.84, .84, .16), 'yuki', .06, sc=2.6)); build('Oya', g)
for a, b in STAIRS:
    for k in range(round((b-a)/4.4)): put('Dan', 0, a+4.4*k, hy(a+4.4*k)); [solid((0, a+4.4*k, hy(a+4.4*k), 0), (q*(SW+.32), 2.2, 1.0), (.6, 4.6, 1.4)) for q in (-1, 1)]
    for q in (-1, 1): put('Oya', q*(SW+.32), a-.25, hy(a)); put('Oya', q*(SW+.32), b+.25, hy(b)-.25)
# 獅子の足跡：最初の石段の雪に、深く
def paw(x, y):      # -1..1 の中の深さ
    e = lambda cx, cy, rx, ry: max(0., 1-((x-cx)/rx)**2-((y-cy)/ry)**2); return max(e(0, -.30, .50, .36)**.5, *(e(cx, cy, .165, .23)**.5 for cx, cy in ((-.62, .10), (-.33, .42), (0, .54), (.33, .42), (.62, .10))), *(e(cx, cy, .06, .13)**.5*.9 for cx, cy in ((-.74, .37), (-.40, .73), (0, .86), (.40, .73), (.74, .37))))
def pz(x, y): u, v = x/2.5, (y-2.6)/2.4; r = max(abs(u)**2.6+abs(v)**2.6-.62, 0); d = paw(u*1.08, v*1.08); rim = max(0, paw(u*.93, v*.95)-d)*.30; return y*1.4/4.4+.30-.62*min(1, r*1.6)**1.0+rim*(r < .4)-.58*d+.025*math.sin(x*3+y*2)
part('Ashiato', 'yuki', [field('a', 'yuki', -2.7, 2.7, -.1, 5.3, 54, 54, pz)]); put('Ashiato', 0, -130.4, hy(-130.4)); PT['paw'] = (0, -128)
for x, y, a, s_ in ((-1.2, -107.6, 8, .92), (1.8, -74.6, -10, .92)): put('Ashiato2', x, y-2.5, hy(y), a, 0, s_)
part('Ashiato2', 'yuki', [field('a', 'yuki', -2.7, 2.7, -.1, 5.3, 48, 48, lambda x, y: pz(x, y)-y*1.4/4.4-.10)])
# ---------------- 鳥居：朱塗りに黒い笠木。太い注連縄。笠木に雪
def twist(pts, r, m='straw', tw=2.2, n=8):
    o = [];  P = [np.array(p, float) for p in pts]
    for q in range(3):
        rg = []
        for i, p in enumerate(P): d = P[min(i+1, len(P)-1)]-P[max(i-1, 0)]; d /= np.linalg.norm(d); u = np.cross(d, (0, 1., .01)); u /= np.linalg.norm(u); v = np.cross(d, u); a = q*2.094+i*tw/3; c = p+r*.52*(u*math.cos(a)+v*math.sin(a)); rg.append([tuple(c+r*.56*(u*math.cos(t)+v*math.sin(t))) for t in np.arange(n)*2*math.pi/n])
        s_ = sweep('rp', rg, M(m)); cube(s_, .5); o.append(s_)
    return o
def shide20(x, y, z, s_=1., yaw=0): return [box((x+s_*(.05 if i % 2 else -.05)*math.cos(yaw), y+s_*(.05 if i % 2 else -.05)*math.sin(yaw)-.008*i, z-s_*(.09+.14*i)), (s_*.15, .012, s_*.16), 'shoji', 0, (0, .2, yaw), 1.6) for i in range(4)]
g = G_('shu', 'kurot', 'koke', 'yuki', 'straw', 'shoji', 'kinp')
for q in (-1, 1): p = lathe(((.4, .40), (.9, .37), (5.1, .30)), 18, 'shu', 1.6); p.location = (q*2.6, 0, 0); f_ = lathe(((-.1, .50), (.62, .47), (.66, .42)), 18, 'kurot', 1.6); f_.location = (q*2.6, 0, 0); g['shu'].append(p); g['kurot'].append(f_); g['koke'].append(bx((q*2.6, 0, .02), (1.3, 1.3, .3), 'koke', .05, sc=1.9)); g['shu'].append(bx((q*3.1, 0, 4.05), (.10, .36, .54), 'shu', .01))
bpy.context.view_layer.update(); cv_ = lambda x: .05*(abs(x)/3.6)**3*4
def bar(m, w, prof, n=15): o = sweep('ks', [[(x, y*(1+.05*abs(x)/4), z+cv_(x)) for y, z in prof] for x in np.linspace(-w, w, n)], M(m), smooth=False); cube(o, 1.4); return o
g['kurot'] += [bar('kurot', 4.3, ((-.38, 5.42), (.38, 5.42), (.48, 5.82), (0, 5.95), (-.48, 5.82))), bx((0, -.06, 4.56), (.86, .36, .90), 'kurot', .03)]; g['yuki'].append(bar('yuki', 4.2, ((-.44, 5.84), (.44, 5.84), (.36, 6.03), (0, 6.12), (-.36, 6.03)))); g['shu'] += [bar('shu', 3.95, ((-.29, 5.02), (.29, 5.02), (.32, 5.44), (-.32, 5.44))), bx((0, 0, 4.05), (7.0, .28, .44), 'shu', .02, al=0)]; g['kinp'].append(bx((0, -.25, 4.56), (.60, .02, .66), 'kinp', .005, sc=.8))
sg = lambda x: 3.86-.66*(1-(x/2.2)**2); g['straw'] += twist([(-2.4+4.8*i/22, -.05, sg(-2.4+4.8*i/22)) for i in range(23)], .15)+[lathe(((sg(x)-.52, .09), (sg(x)-.46, .11), (sg(x)-.16, .075), (sg(x)-.08, .03)), 9, 'straw', .4, (x, -.08)) for x in (-1.12, -.38, .38, 1.12)]
for x in (-1.5, -.75, 0, .75, 1.5): g['shoji'] += shide20(x, -.14, sg(x)-.10, 1.2)
build('ToriiR', g)
for x, y, s_ in ((0, -111.6, 1.62), (0, -76.6, 1.5), (0, 48.6, 3.1)):
    z = hy(y) if y < 40 else TOPZ-.4; put('ToriiR', x, y, z, 0, 0, s_); [solid((x, y, z, 0), (q*2.6*s_, 0, 3*s_), (.8*s_, .8*s_, 6*s_), 'House') for q in (-1, 1)]
# 石灯籠：四角い火袋に灯り、笠に厚い雪
g = G_('koke', 'yuki', 'glow'); sq = lambda z0, z1, w0, w1: lathe(((z0, w0*.7071), (z1, w1*.7071)), 4, 'koke', 1.9, sm=False)
def turn(o): o.rotation_euler = (0, 0, math.pi/4); bpy.context.view_layer.update(); return o
g['koke'] += [bx((0, 0, .10), (1.10, 1.10, .28), 'koke', .03, sc=1.9), bx((0, 0, .34), (.84, .84, .24), 'koke', .03, sc=1.9), turn(lathe(((.44, .40), (.52, .30), (.72, .215), (1.02, .20), (1.20, .27), (1.26, .33)), 4, 'koke', 1.9, sm=False)), bx((0, 0, 1.33), (.66, .66, .14), 'koke', .02, sc=1.9)]
g['koke'] += [bx((a*.23, b*.23, 1.60), (.09, .09, .44), 'koke', .01, sc=1.9) for a in (-1, 1) for b in (-1, 1)]+[bx((0, 0, 1.44), (.54, .54, .09), 'koke', .01, sc=1.9), bx((0, 0, 1.81), (.56, .56, .08), 'koke', .01, sc=1.9)]+[bx((a*.235 if k else 0, 0 if k else a*.235, 1.62), (.03, .03, .34) if 1 else 0, 'koke', 0, sc=1.9) for a in (-1, 1) for k in (0, 1)]
g['glow'].append(bx((0, 0, 1.62), (.42, .42, .32), 'glow')); rf = turn(lathe(((1.83, .62), (1.88, .66), (1.97, .46), (2.10, .26), (2.16, .17)), 4, 'koke', 1.9, sm=False)); g['koke'].append(rf); y_ = turn(lathe(((1.89, .67), (1.96, .66), (2.05, .49), (2.18, .28), (2.23, .10)), 4, 'yuki', 2.4)); g['yuki'].append(y_)
g['koke'].append(lathe(((2.15, .10), (2.22, .15), (2.30, .13), (2.37, .02)), 9, 'koke', 1.9)); g['yuki'].append(lathe(((2.29, .135), (2.35, .11), (2.40, .02)), 9, 'yuki', 2.4)); build('Yukidoro', g)
def toro(x, y, s_=1., yaw=0, z=None, lit=True, r=13, e=1.0): z = hy(y) if z is None else z; put('Yukidoro', x, y, z-.05, yaw, random.gauss(0, 1), s_); solid((x, y, z, yaw), (0, 0, s_), (.9*s_, .9*s_, 2.3*s_)); lit and LIGHT.append((round(x-math.copysign(.5, x)*s_, 2), y, round(z+1.62*s_, 2), r, e))
for y, s_ in ((-141.5, 1.35), (-137.2, 1.15), (-113.0, 1.15), (-103.6, 1.2), (-79.2, 1.15), (-71.0, 1.15), (-51.4, 1.25)):
    for q in (-1, 1): toro(q*(5.9 if y != -51.4 else 6.6), y, s_)
for a, b in STAIRS:
    for y in ((a+b)/2,): [toro(q*5.95, y, 1.1, z=hy(y)+.35) for q in (-1, 1)]
# 篝火（部品は里の物と同じ形。火は画面側が焚く）
g = G_('iron', 'sugi', 'glow'); g['iron'] += [tube([(r_*math.cos(t), r_*math.sin(t), z) for t in np.linspace(0, 6.2832, 17)], .022, 'iron', 5, .5, False) for r_, z in ((.42, 1.50), (.37, 1.28), (.27, 1.08))]+[tube([(.14*math.cos(t), .14*math.sin(t), .98), (.28*math.cos(t), .28*math.sin(t), 1.08), (.37*math.cos(t), .37*math.sin(t), 1.28), (.45*math.cos(t), .45*math.sin(t), 1.62)], .02, 'iron', 5, .5) for t in np.arange(8)*math.pi/4]+[tube([(.06*math.cos(t), .06*math.sin(t), 1.0), (.10*math.cos(t+.5), .10*math.sin(t+.5), .55), (.46*math.cos(t), .46*math.sin(t), 0)], .028, 'iron', 6, .5) for t in np.arange(3)*2.094]
for i in range(7): t = i*.9; g['sugi'].append(tube([(-.30*math.cos(t), -.30*math.sin(t), 1.16+.03*i), (.30*math.cos(t), .30*math.sin(t), 1.24+.03*i)], .05, 'sugi', 7, .5))
g['glow'] += [bx((random.uniform(-.16, .16), random.uniform(-.16, .16), 1.24+random.uniform(0, .16)), (.12, .10, .08), 'glow', .02, (random.random(), 0, random.random()*3)) for _ in range(9)]; build('Kagari20', g); FI = []
def fire(x, y, s_, z=None, r=24, e=1.5): z = hy(y) if z is None else z; put('Kagari20', x, y, z-.03, random.uniform(0, 90), 0, s_); solid((x, y, z, 0), (0, 0, .8*s_), (.8*s_, .8*s_, 1.6*s_)); LIGHT.append((round(x, 2), round(y, 2), round(z+1.9*s_, 2), r, e)); FI.append((round(x, 2), round(y, 2), round(z+1.3*s_, 2), s_))
RIM = lambda a, r_: (r_*math.cos(math.radians(a)), r_*math.sin(math.radians(a)))
for a in (-68, -112, -30, -150, 8, 172, 44, 136): fire(*RIM(a, 47.2), 2.1, TOPZ, 44, 1.9)
for y in (-83.2, -54.4): [fire(q*6.2, y if y < -60 else -55.2, 1.25, None if y < -60 else hy(-55.2)+.2, 18, 1.4) for q in (-1, 1)]
# 大太鼓：朱の胴、鋲、台。獅子に見合う大きさで二つ
g = G_('shu', 'taikoe', 'kurot', 'yuki', 'kinp'); C0 = 2.15; cyl = lambda pf, m, n=32, sm_=True, cap=False: sweep('d', [[(r_*math.cos(t), y, C0+r_*math.sin(t)) for t in np.arange(n)*2*math.pi/n] for y, r_ in pf], M(m), smooth=sm_, cap=cap)
o = cyl(((1.0, .80), (.6, .95), (0, 1.02), (-.6, .95), (-1.0, .80)), 'shu'); cube(o, 1.4); g['shu'].append(o)
for q in (-1, 1):
    n = 32; V = [(0, q*1.03, C0)]+[(r_*math.cos(t), y, C0+r_*math.sin(t)) for r_, y in ((.80, q*1.02), (.86, q*.97), (.90, q*.80)) for t in np.arange(n)*2*math.pi/n]; F = [(0, 1+i, 1+(i+1) % n) for i in range(n)]+[(1+j*n+i, 1+(j+1)*n+i, 1+(j+1)*n+(i+1) % n, 1+j*n+(i+1) % n) for j in range(2) for i in range(n)]; F = F if q < 0 else [f[::-1] for f in F]; o = mesh('k', V, F, mat=M('taikoe')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, w: (.5+c.x*.53, .5+(c.z-C0)*.53)); f0 = o.data.polygons[0]; (f0.normal.y*q < 0) and o.data.flip_normals(); g['taikoe'].append(o)
    g['kurot'] += [bx((.915*math.cos(t), q*.82, C0+.915*math.sin(t)), (.06, .07, .06), 'kurot', .012, (0, -t, 0), .5) for t in np.arange(28)*2*math.pi/28]; g['kinp'].append(lathe(((0, .16), (.03, .15), (.05, .03)), 14, 'kinp', .6)); g['kinp'][-1].rotation_euler = (0, q*math.pi/2, 0); g['kinp'][-1].location = (q*1.0, 0, C0); bpy.context.view_layer.update()
    g['shu'] += [bx((q*.78, y, .72), (.17, .17, 1.52), 'shu', .015, (0, -q*.13, 0)) for y in (-.62, .62)]+[bx((q*.55, y, 1.40), (.62, .17, .17), 'shu', .015, (0, -q*.55, 0)) for y in (-.62, .62)]+[bx((q*.84, 0, .34), (.14, 1.5, .14), 'shu', .015)]
g['shu'] += [bx((0, y, z), (w_, .13, .16), 'shu', .015, al=0) for y in (-.62, .62) for z, w_ in ((.34, 2.0), (1.02, 1.6))]; V = []
for j in range(9):
    for i in range(9): y = -.86+1.72*j/8; a_ = -.62+1.24*i/8; r_ = float(np.interp(abs(y), (0, .6, 1.), (1.02, .95, .80)))+.075*(1-(i/4-1)**4)*(1-(j/4-1)**6); V.append((r_*math.sin(a_), y, C0+r_*math.cos(a_)))
o = mesh('y', V, [(j*9+i, j*9+i+1, (j+1)*9+i+1, (j+1)*9+i) for j in range(8) for i in range(8)], mat=M('yuki')); cube(o, 2.4); (o.data.polygons[0].normal.z < 0) and o.data.flip_normals(); g['yuki'].append(o); build('Odaiko', g)
for a in (24, 156): x, y = RIM(a, 50.5); yw = (90 if x > 0 else -90)+(a-(0 if x > 0 else 180)); put('Odaiko', x, y, TOPZ-.1, yw, 0, 3.0); solid((round(x, 2), round(y, 2), TOPZ, yw), (0, 0, 4.4), (6.2, 6.4, 9), 'House'); PT[f'taiko{1 if x > 0 else 2}'] = (round(x, 2), round(y, 2))
# 注連縄の大岩
for k, (s3, sd_) in enumerate((((2.3, 1.9, 2.3), 71), ((1.8, 2.0, 2.0), 86))):
    n = f'Iwakura{k}'; rock2(n, s3, sd_, hs=(.62, .92), k=14, amp=.05); o = K[n+'Iwa']; part(n, 'yuki', [snowcap(o, .14, .62, k)]); pv = np.array([v.co for v in o.data.vertices]); RZ = .15
    q = pv[np.abs(pv[:, 2]-RZ) < .4]; hg = [float((q[:, 0]*math.cos(t)+q[:, 1]*math.sin(t)).max()) for t in np.linspace(0, 2*math.pi, 49)]; hg = np.convolve(np.r_[hg[-4:-1], hg, hg[1:4]], np.ones(5)/5, 'same')[3:-3]; hr = lambda t: float(np.interp(t % (2*math.pi), np.linspace(0, 2*math.pi, 49), hg))+.10
    st = []; zc = lambda t: RZ-.10*math.sin(t+.6)
    for p_ in (0, 2.094, 4.189): st.append(tube([((hr(t)+.075*math.cos(t*19+p_))*math.cos(t), (hr(t)+.075*math.cos(t*19+p_))*math.sin(t), zc(t)+.075*math.sin(t*19+p_)) for t in np.linspace(0, 2*math.pi, 111)], .088, 'straw', 6, .4, False))
    part(n, 'straw', st); part(n, 'shoji', [b for i in range(9) for t in [i*2*math.pi/9] for b in shide20((hr(t)+.14)*math.cos(t), (hr(t)+.14)*math.sin(t), zc(t)-.08, 1.15, t+math.pi/2)])
rock2('YukiIwa', (1.2, 1.0, .75), 93, sub=3); part('YukiIwa', 'yuki', [snowcap(K['YukiIwaIwa'], .10, .55, 5)])
for a, r_, k, s_ in ((-76, 50.5, 0, 1.55), (-104, 50.5, 1, 1.6), (-14, 50, 1, 1.3), (194, 50, 0, 1.3), (62, 50.5, 0, 1.4), (106, 51.5, 1, 1.35)): x, y = RIM(a, r_); put(f'Iwakura{k}', x, y, TOPZ+1.05*s_, random.uniform(0, 360), 0, s_); solid((round(x, 2), round(y, 2), TOPZ, 0), (0, 0, 1.5*s_), (3.8*s_, 3.6*s_, 3.6*s_), 'House')
for a in (-52, -128, -5, 185, 33, 147, 74): x, y = RIM(a, 49.6); toro(round(x, 2), round(y, 2), 1.9, a, TOPZ, True, 20, 1.2)
n_ = 0
while n_ < 70:
    a = random.uniform(0, 360); r_ = random.uniform(48.5, 57); x, y = RIM(a, r_)
    if y < -40 and abs(x) < 9 or abs(x) < 13 and y > 40 or 108 < a < 142 and r_ < 66: continue
    n_ += 1; put('YukiIwa', x, y, land(x, y)+.12, random.uniform(0, 360), random.gauss(0, 5), random.uniform(.4, 1.7))
# ---------------- 崩れかけた社：左の奥。屋根の右前が抜け、垂木が見える
W, D, HH, FL = 12., 9., 4.3, 1.25; g = G_('plank', 'kawara', 'koke', 'yuki', 'straw', 'shoji', 'yami'); wd = g['plank']
g['koke'].append(bx((0, 0, .1), (W+1.6, D+1.6, .7), 'koke', .06, sc=1.9)); g['koke'] += [bx((0, -D/2-2.15-.42*i, .95-.24*i), (4.4, .46, .26), 'koke', .03, sc=1.9) for i in range(5)]; g['yuki'] += [bx((0, -D/2-2.08-.42*i, 1.10-.24*i), (4.3, .30, .06), 'yuki', .02, sc=2.6) for i in range(5)]
for x in np.linspace(-W/2, W/2, 6): wd += [lathe(((.3, .19), (HH, .175)), 12, 'plank', 1.2, (x, y)) for y in (-D/2, D/2)]
for y in (-1.5, 1.5): wd += [lathe(((.3, .19), (HH, .175)), 12, 'plank', 1.2, (x, y)) for x in (-W/2, W/2)]
wd += [P_((-W/2-1.35+.36*(i+.5), -D/2-.75, FL-.04), (.34, 1.6, .08)) for i in range(41)]+[P_((q*(W/2+.72), -D/2+.36*(i+.5), FL-.04), (1.5, .34, .08), along=0) for q in (-1, 1) for i in range(25)]; wd += [bx((0, 0, FL-.05), (W, D, .1), 'plank')]
for x in np.linspace(-W/2-1.3, W/2+1.3, 9):
    if abs(x) > 2.1: wd += [P_((x, -D/2-1.46, FL+.42), (.12, .12, .95)), P_((x, -D/2-1.46, .55), (.16, .16, 1.3))]
for q in (-1, 1): wd += [P_((q*(W/4+1.75), -D/2-1.46, FL+z), (W/2-.9, .09, .09), along=0) for z in (.45, .84)]; wd += boards(-D/2, D/2, q*W/2, True, FL, HH-.2, .10, .32); wd += [P_((q*(W/2+1.36), 0, FL+z), (.09, D+2.8, .09)) for z in (.45, .84)]
wd += boards(-W/2, W/2, D/2, False, FL, HH-.2, .08, .32)+boards(-W/2, -3.6, -D/2, False, FL, 2.3, .05, .3)+boards(3.6, W/2, -D/2, False, FL, 2.3, .15, .3)
for q in (-1, 1): wd += [P_((q*4.8+a, -D/2, 3.1), (.055, .06, 1.6)) for a in np.linspace(-1.1, 1.1, 12)]+[P_((q*3.0+.16*i*q*.0+a, -D/2+.05, 2.6), (.05, .05, 2.6)) for i, a in enumerate(np.linspace(-.55, .55, 7))]
g['yami'].append(bx((0, D/2-.4, 2.8), (W-.6, .1, 3.2), 'yami')); g['yami'].append(bx((0, 1.0, HH-.25), (W-.6, D-2.6, .06), 'yami'))
for y in (-D/2, D/2): wd += [P_((0, y, z), (W+.9, .24, h_), .02, along=0) for z, h_ in ((HH-.12, .36), (3.55, .16), (2.3, .14))]
for x in (-W/2, W/2): wd += [P_((x, 0, z), (.24, D+.9, h_), .02) for z, h_ in ((HH-.12, .36), (3.55, .16))]
rafters(wd, W+3.0, D+3.0, HH+.22, 0, 34, 2.4); RW, RD, z0, z1, RL = W+3.8, D+3.8, HH+.1, HH+5.0, 7.6; hole = lambda x, y, z: (((x-2.6)/2.7)**2+((z-HH-3.4)/1.75)**2 < 1+.30*math.sin(x*5)+.2*math.sin(z*7)) and y < 1.6 or ((x+3.4)/1.0)**2+((z-HH-2.2)/.8)**2 < 1 and y < 0
t, b, pt = roof(RW, RD, z0, z1, RL, up=.8, pw=1.35, nu=34, nt=16, th=.2)
for o in t+b:
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm, geom=[f for f in bm.faces if hole(*f.calc_center_median())], context='FACES'); bm.to_mesh(o.data); bm.free()
g['kawara'] += t; wd += b; tp = []
for s in range(4):      # 屋根の雪：谷ほど厚く、所々滑り落ちている
    n, m_ = 26, 12; V = []; F = []; f = lambda u, v: .10+.05*math.sin(u*9+s)+.05*math.sin(u*4+v*6+s*2)-.02
    for j in range(m_+1):
        for i in range(n+1): u, v = i/n*2-1, j/m_*.96; x, y, z = pt(s, u*.985, v); V.append((x, y, z+max(.02, f(u, v))))
    F = [q for j in range(m_) for i in range(n) for q in [(j*(n+1)+i, j*(n+1)+i+1, (j+1)*(n+1)+i+1, (j+1)*(n+1)+i)] if not hole(*V[q[0]]) and not hole(*V[q[2]]) and math.sin(i*.9+s*2)+math.sin(j*1.1+i*.35+s) > -1.05]
    o = mesh('sn', V, F, mat=M('yuki')); cube(o, 2.6); (sum(p.normal.z for p in o.data.polygons) < 0) and o.data.flip_normals(); g['yuki'].append(o)
h_ = []; ridges(h_, RW, RD, z0, z1, RL, pt, .18); g['kawara'] += h_[1:]; g['kawara'].append(bx((-2.4, 0, z1+.10), (RL-4.6, .30, .34), 'kawara', .03, sc=2.6))
for i in range(15):      # 抜けた所の骨
    x = .2+i*.34; wd.append(tube([(x, -RD/2*.62, HH+1.55+random.uniform(-.1, .1)), (x+random.gauss(0, .04), -.3 if random.random() > .35 else -1.9, HH+4.6 if random.random() > .35 else HH+3.4)], .055, 'plank', 5, 1.2))
wd += [tube([(-.4, y, z), (5.2, y+random.gauss(0, .1), z+random.gauss(0, .1))], .09, 'plank', 6, 1.2) for y, z in ((-2.9, HH+2.2), (-1.7, HH+3.4))]
for i in range(18): x, y = random.uniform(.5, 5), random.uniform(-7.2, -5.6); g['kawara'].append(bx((x, y, FL+.05), (.36, .30, .05), 'kawara', .01, (random.gauss(0, .2), random.gauss(0, .2), random.random()*6), 2.6))
sg = lambda x: 3.75-.45*(1-(x/2.2)**2); g['straw'] += twist([(-2.3+4.6*i/20, -D/2-.25, sg(-2.3+4.6*i/20)) for i in range(21)], .13)
for x in (-1.4, -.5, .5, 1.4): g['shoji'] += shide20(x, -D/2-.33, sg(x)-.08, 1.1)
a_, b_ = wd[:len(wd)//2], wd[len(wd)//2:]; g['plank'] = []; part('Yashiro', 'plank', a_, 'YashiroPlankA'); part('Yashiro', 'plank', b_, 'YashiroPlankB'); build('Yashiro', g)
yx, yy = -34, 53; ya = math.degrees(math.atan2(-yy, -yx))+90; put('Yashiro', yx, yy, TOPZ-.35, ya, 0, 1.55); solid((yx, yy, TOPZ, ya), (0, 0, 5), (22, 18, 12), 'House')
# ---------------- 杉：太い幹と、雪を載せた枝
for k, (h, r) in enumerate(((23, .74), (20, .56), (26, 1.0))):
    n = 14; a = np.arange(n); g = np.random.default_rng(k+3); fl = np.clip(np.sin(a*2*math.pi/n*5+k), 0, 1)
    o = sweep('t', [ring(.10*math.sin(z*.2+k), .08*math.cos(z*.17), z, r*q, n, .05*g.normal(0, 1, n)+fl*f) for z, q, f in ((-1.6, 1.75, .8), (0, 1.38, .5), (.5, 1.14, .22), (1.6, 1., .05), (5, .88, 0), (10, .66, 0), (h, .16, 0))], M('sugi'), cap=False); uvs(o, lambda u, v, c, q: (u*max(2, round(6.28*r/1.3)), c.z/2.4)); cs = []
    for i in range(70): z = random.uniform(7.0+k*.6, h+.4); t = max(0, min(1, (z-7)/(h-7))); R_ = 3.9*(1-t)**.75+.6; a_ = i*2.4+random.gauss(0, .3); c = Vector((math.cos(a_), math.sin(a_), 0)); w = random.uniform(2.4, 3.4)*(1-.40*t); q_ = c.cross(Vector((0, 0, 1))); cs.append(((c.x*.12, c.y*.12, z+.5), (q_+Vector((0, 0, random.gauss(0, .35))))*w, c*R_+Vector((0, 0, -R_*random.uniform(.25, .85))), i % 4))
    part(f'YSugi{k}', 'sugi', [o]); part(f'YSugi{k}', 'yukieda', [cards(cs, 'yukieda')])
pts = []; n_ = 0
for x, y in ((-8.2, -140), (8.6, -138.5), (-8.0, -117.5), (8.0, -119), (-8.4, -98), (8.2, -96.5), (-8.8, -84), (8.6, -86)): pts.append((x, y)); put('YSugi2', x, y, land(x, y)-.05, random.uniform(0, 360), 0, 1.15); solid((x, y, land(x, y), 0), (0, 0, 2), (1.9, 1.9, 6), 'Stump')
while len(pts) < 150 and n_ < 30000:
    n_ += 1; X, Y = random.uniform(-42, 42), random.uniform(-171, -57); d = sd(X, Y)
    if d < 2.6 or d > 30 or random.random() < d/40 or any((X-p)**2+(Y-q)**2 < 9.5 for p, q in pts): continue
    pts.append((X, Y)); put(f'YSugi{random.choice((0, 1, 2, 0))}', X, Y, land(X, Y)-.05, random.uniform(0, 360), random.gauss(0, 1.2), random.uniform(.85, 1.2)); d < 3.4 and solid((X, Y, land(X, Y), 0), (0, 0, 2), (1.5, 1.5, 5), 'Stump')
n_ = 0
while n_ < 90:
    X, Y = random.uniform(-26, 26), random.uniform(-168, -56); d = sd(X, Y)
    if d < .9 or d > 12: continue
    n_ += 1; put('YukiIwa', X, Y, land(X, Y)+.05, random.uniform(0, 360), 0, random.uniform(.25, 1.1))
# ---------------- 雲海と、遠い峰
TT = 130; N_ = 34; ph = [random.uniform(0, 6) for _ in range(9)]
def kz(x, y): a, b = 2*math.pi*x/TT, 2*math.pi*y/TT; return 3.4*math.sin(a+ph[0])*math.sin(b+ph[1])+2.4*math.sin(2*a+b+ph[2])+2.6*(1-abs(math.sin(1.5*2*a/2+b+ph[3]))**1.5 if 0 else abs(math.sin(a+b+ph[3]))**.6)*1.4+1.5*abs(math.sin(2*a-b+ph[4]))**.7+.9*abs(math.sin(2*b+a+ph[5]))**.7
part('Kumo', 'kumo', [field('k', 'kumo', -TT/2, TT/2, -TT/2, TT/2, N_, N_, kz, 32.5)])
for i in range(-4, 5):
    for j in range(-2, 5):
        if (i, j) in ((0, 0), (0, -1), (0, -2)): continue
        put('Kumo', i*TT, j*TT, -4.5, 0)
def ym(x, y): u = x/110; r = abs(y)/60; return max(-20, 58*(1-r)*(1-u*u)*(.72+.20*math.sin(x*.045)+.07*math.sin(x*.13+1)+.03*math.sin(x*.4+y*.1))-14+1.5*math.sin(y*.3+x*.2))
part('Mine', 'yuki', [field('m', 'yuki', -110, 110, -60, 60, 60, 26, ym, 22)])
for x, y, a, s_ in ((-300, 470, 10, 1.3), (-90, 500, -4, .95), (260, 480, -12, 1.4), (-500, 220, 70, 1.5), (500, 200, -66, 1.3)): put('Mine', x, y, -12, a, 0, s_)
# ---------------- 床と、外へ出ない壁
for k in range(len(H)-1):
    (a, za), (b, zb) = H[k], H[k+1]
    if k == len(H)-2: b = 58.
    q = math.hypot(b-a, zb-za); t_ = math.atan2(zb-za, b-a); SOLID.append((0, round((a+b)/2, 2), round((za+zb)/2-1.0/math.cos(t_), 3), 0, round(math.degrees(t_), 3), 40 if a < -60 else 118, round(q+.05, 3), 2., 'Floor'))
PT.update(start=(0, -150), gate=(0, -56), enter=(0, -40), boss=(0, 12), top=(0, 0), sun=(0, 48.6), fires=(len(FI), 0))
for i, f in enumerate(FI): PT[f'fire{i+1}'] = f
VIEWS = dict(cam1=((3.5, -8.4, 23.9), (3.2, 5.9, 22.9), 13.5, (3, 1.5, 19.7)), cam2=((-10.5, 12.5, 23.9), (4, 11.5, 22.9), 13.5, (-.8, 12, 19.7)), a=((0, -148, 1.9), (0, -122, 7.2), 24, (1.4, -142, 0)), torii=((1.5, -118, 8), (0, -96, 12), 24, (1, -110, 7)), top=((0, -44, 25), (0, 20, 21.5), 18, (1.6, -36, 19.7)), rim=((-20, -20, 23), (20, 48, 24), 20, (-15, -10, 19.7)), sha=((-16, 20, 22), (-34, 53, 25), 24, (-19, 27, 19.7)), taiko=((24, 8, 21.6), (48, 21, 24), 22, (30, 11, 19.7)), over=((60, -75, 62), (0, 5, 14), 20, (0, 0, 19.7)), paw=((1.2, -138, 2.6), (0, -128, 2.6), 26, (3, -131, 1.6)))
