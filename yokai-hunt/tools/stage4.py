# 四章　蚕の谷。桑畑 → 谷に渡した大きな巣 → 糸の家の庭。家の中（繭の蔵・機織りの間）と屋根裏は、離れた所に作って暗転でつなぐ
H = [(-200, 1.6), (-146, 1.6), (-128, 0), (200, 0)]
WEB, YARD, KURA, LOOM, ATTIC = (0, -104, 14.5), (0, -78, 9.0), (0, 40), (0, 82), (0, 150)
CLEAR = [(0, -166, 4.6), (0, -142, 9.4), (0, -122.5, 5.4), WEB, YARD, (0, 40, 12.4), (0, 30, 8.5), (0, 50, 8.5), (-3.2, 82, 5.6), (3.2, 82, 5.6), (0, 150, 16.0)]
CORR = [(0, -170, 0, -142, 2.2), (0, -142, 0, -119, 2.6), (0, -92, 0, -70, 3.0), (0, 24, 0, 56, 5.0), (0, 76, 0, 89, 4.0)]
GO = lambda x, y: (min(math.hypot(x, (y+142)/1.0)-13.5, math.hypot(x, y+78)-12.0))
def rim_s(x): return -118.6+.9*math.sin(x*.31+1)+.6*math.sin(x*.83)+.022*x*x*(1 if abs(x) < 24 else 0)+(12.7 if abs(x) >= 24 else 0)      # 手前の崖のふち
def rim_n(x): return -90.6-.8*math.sin(x*.27)-.5*math.sin(x*.9+2)-.012*x*x*(1 if abs(x) < 24 else 0)-(6.9 if abs(x) >= 24 else 0)
def land(x, y):
    d = sd(x, y); z = hy(y)+.03*wob(x*2, y*2)*sm((d+1)/2); g = min(y-rim_s(x), rim_n(x)-y)      # g > 0：谷
    if g > 0: return -31*sm(g/.6)**.7-1.5*wob(x*.4, y*.4)*sm(g/4)
    h_ = 13*sm((d-15)/38)*(.75+.25*math.sin(x*.12)*math.sin(y*.1)); q = h_/1.7; h_ = 1.7*(math.floor(q)+sm(((q % 1)-.72)/.28)); return z+(.5+.3*wob(x*.3, y*.3))*sm((d-1.2)/5)+h_      # 遠くの山は、桑の段々畑
def mk(n, f, *a):
    if need(n): save(n, *f(), *a) if False else (lambda q: save(n, q[0], q[1], q[2], *(q[3:])))(f())
g4 = np.random.default_rng(44)
def t_mayu():      # びっしり並んだ繭
    im = np.zeros((S, S, 3), np.float32)+A4([58, 84, 104]); z = np.zeros((S, S), np.float32)
    for i in range(760):
        c = g4.uniform(0, S, 2); a = g4.uniform(0, 180); L_, w = g4.uniform(40, 50), g4.uniform(23, 28); v = g4.uniform(.82, 1.08)*(.55+.45*i/760); col = A4([172, 208, 220] if g4.random() < .25 else [202, 218, 222])*v
        for ox in (-S, 0, S):
            for oy in (-S, 0, S):
                p = (int(c[0]+ox), int(c[1]+oy))
                if not (-60 < p[0] < S+60 and -60 < p[1] < S+60): continue
                cv2.ellipse(im, (p[0]+4, p[1]+6), (int(L_), int(w)), a, 0, 360, tuple(map(float, A4([40, 58, 74]))), -1, cv2.LINE_AA)
                for k in (1., .8, .55, .3): cv2.ellipse(im, (int(p[0]-5*(1-k)*2), int(p[1]-7*(1-k)*2)), (int(L_*k), int(w*k)), a, 0, 360, tuple(map(float, col*(.70+.36*(1-k)))), -1, cv2.LINE_AA)
    n_ = cv2.GaussianBlur(g4.normal(0, 1, (S, S)).astype(np.float32), (0, 0), 1.2); return im*(1+.035*n_/n_.std())[..., None]*.92, .95, 6
def t_web():      # 垂れた蜘蛛の巣の幕。2×2。上のふちから、薄い膜と長い糸が垂れる（板の付け根が絵の下になるので、最後に上下を返す）
    Q = S; im = np.zeros((Q*2, Q*2, 3), np.float32)+A4([160, 176, 182]); al = np.zeros((Q*2, Q*2), np.float32); X, Y = np.meshgrid(np.arange(Q)/Q, np.arange(Q)/Q); X, Y = X.astype(np.float32), Y.astype(np.float32)
    nz = lambda sx, sy: (lambda n: n/n.std())(cv2.GaussianBlur(g4.normal(0, 1, (Q, Q)).astype(np.float32), (0, 0), sx, sigmaY=sy))
    for q in range(4):
        ox, oy = (q % 2)*Q, (q//2)*Q; low = .34+.30*np.abs(np.sin(X*math.pi*(1.6+q*.7)+q*1.3))+.10*np.sin(X*17+q*2); wx = X+.05*np.sin(Y*5+q)*Y      # 膜の下のふち
        fil = np.abs(nz(1.3, 46))*.55+np.abs(nz(2.2, 90))*.35; m = (1-np.clip((Y-low*.55)/(low*.75), 0, 1))*(.52+.30*nz(26, 60)); a = np.clip((fil*.62+m*.98-.74)*2.2, 0, 1)*np.clip(1-(Y-low)/.10, 0, 1); a = cv2.remap(a, (wx*Q).astype(np.float32), (Y*Q).astype(np.float32), cv2.INTER_LINEAR)
        for i in range(46):      # 長い糸
            x = g4.uniform(.04, .96); L_ = g4.uniform(.35, .97); w_ = g4.normal(0, .05); pts = [(int(Q*(x+w_*t*t+.006*math.sin(t*9+i))), int(Q*t*L_)) for t in np.linspace(0, 1, 22)]; cv2.polylines(a, [np.array(pts, np.int32)], False, 1., 1 if i % 5 else 3, cv2.LINE_AA)
        for i in range(17):      # 斜めに渡る、たるんだ糸
            x0, x1 = sorted(g4.uniform(.03, .97, 2)); y0, y1 = g4.uniform(.0, .5, 2); sg = g4.uniform(.04, .16); cv2.polylines(a, [np.array([(int(Q*(x0+(x1-x0)*t)), int(Q*(y0+(y1-y0)*t+sg*4*t*(1-t)))) for t in np.linspace(0, 1, 18)], np.int32)], False, 1., 1 if i % 4 else 2, cv2.LINE_AA)
        a[:, :6] = a[:, -6:] = 0; a[-6:] = 0; al[oy:oy+Q, ox:ox+Q] = a[::-1]
    n_ = cv2.GaussianBlur(g4.normal(0, 1, (Q*2, Q*2)).astype(np.float32), (0, 0), 7); im *= (1+.13*n_/n_.std())[..., None]; return cv2.resize(im, (S, S), interpolation=cv2.INTER_AREA), .95, 2, np.clip(cv2.resize(al, (S, S), interpolation=cv2.INTER_AREA)*1.35, 0, 1)*255
def t_tan():      # 反物の柄：左上 麻の葉、右上 鱗、左下 鶴、右下 織りかけの生成り
    Q = S//2; sc = 2; q2 = Q*sc; out = np.zeros((S, S, 3), np.float32); ind, wh = A4([92, 62, 34]), A4([196, 208, 210])
    a = np.zeros((q2, q2), np.float32); R = q2/4/math.sqrt(3)*2; hh = q2/4
    for iy in range(-1, 6):
        for ix in range(-1, 6):
            cx, cy = (ix+(iy % 2)*.5)*q2/4, iy*q2/4*.866*1.1547
            for k in range(6):
                t = math.radians(60*k+30); t2 = math.radians(60*k+90); c = (cx, cy); p = (cx+R/2*math.cos(t)*1.1547*.866*2/1.732*1.0, cy+R/2*math.sin(t)*2/1.732); p2 = (cx+R/2*math.cos(t2)*2/1.732, cy+R/2*math.sin(t2)*2/1.732); m = ((c[0]+p[0]+p2[0])/3, (c[1]+p[1]+p2[1])/3)
                for u, v in ((c, p), (p, p2), (c, m), (p, m), (p2, m)): cv2.line(a, tuple(map(int, u)), tuple(map(int, v)), 1., 5, cv2.LINE_AA)
    b = np.zeros((q2, q2), np.float32); n_ = 6; w = q2/n_
    for iy in range(n_):
        for ix in range(n_): cv2.fillPoly(b, [np.array([(ix*w, (iy+1)*w-3), ((ix+1)*w, (iy+1)*w-3), ((ix+.5)*w, iy*w+5)], np.int32)], 1., cv2.LINE_AA)
    t = cv2.resize(cv2.imread(f'{RAW}/tex_tsuru.jpg'), (Q, Q), interpolation=cv2.INTER_AREA).astype(np.float32)
    ln = cv2.GaussianBlur(g4.normal(0, 1, (Q, Q)).astype(np.float32), (0, 0), .7, sigmaY=9); ln2 = cv2.GaussianBlur(g4.normal(0, 1, (Q, Q)).astype(np.float32), (0, 0), 9, sigmaY=.7); lin = (1+.12*(ln/ln.std()+ln2/ln2.std()))[..., None]
    for (y, x), m in (((0, 0), a), ((0, Q), b)): m = cv2.resize(m, (Q, Q), interpolation=cv2.INTER_AREA)[..., None]; out[y:y+Q, x:x+Q] = (ind*(1-m)+wh*m)*lin
    out[Q:, :Q] = t*.96; out[Q:, Q:] = A4([150, 180, 194])*lin; return out*.92, .95, 2
A4 = lambda q: np.array(q, np.float32)
def leaf4(q, al, c, ang, L_, col):      # 桑の葉：ハート形で、ふちがぎざぎざ。葉脈つき
    a = np.linspace(0, 1, 26); w = np.sin(np.pi*a**.62)*.40*(1+.09*np.abs(((a*13) % 1)-.5)*2)+.0; w[0] = .0; x = a-.12*(np.abs(np.linspace(0, 0, 26))); ca, sa = math.cos(ang), math.sin(ang)
    P = [(x[i]-(.10*math.sin(min(1, a[i]/.12)*math.pi) if a[i] < .12 else 0), w[i]) for i in range(26)]+[(x[i]-(.10*math.sin(min(1, a[i]/.12)*math.pi) if a[i] < .12 else 0), -w[i]) for i in range(25, -1, -1)]
    R = lambda u, v: (int(c[0]+(u*ca-v*sa)*L_), int(c[1]+(u*sa+v*ca)*L_)); pl = np.array([R(u, v) for u, v in P], np.int32); cv2.fillPoly(q, [pl], tuple(map(float, col)), cv2.LINE_AA)
    if al is not None: cv2.fillPoly(al, [pl], 1., cv2.LINE_AA)
    half = np.array([R(u, v) for u, v in P[:26]], np.int32); cv2.fillPoly(q, [half], tuple(map(float, col*.86)), cv2.LINE_AA); dk = tuple(map(float, col*1.28)); th_ = max(1, int(L_/70)); cv2.line(q, R(-.16, 0), R(.95, 0), dk, th_+1, cv2.LINE_AA)
    if al is not None: cv2.line(al, R(-.22, 0), R(.2, 0), 1., th_+2, cv2.LINE_AA)
    for k in range(1, 6):
        for s_ in (-1, 1): cv2.line(q, R(.10+k*.12, 0), R(.24+k*.13, s_*.30*math.sin(math.pi*(.2+k*.13)**.7)), dk, th_, cv2.LINE_AA)
    for _ in range(3): u, v = g4.uniform(.2, .8), g4.uniform(-.2, .2); cv2.circle(q, R(u, v), int(L_*g4.uniform(.02, .05)), tuple(map(float, col*.55)), -1, cv2.LINE_AA)
OC = lambda: A4([(58, 108, 124), (50, 88, 110), (62, 104, 102), (46, 72, 90), (74, 118, 126)][g4.integers(5)])*g4.uniform(.8, 1.12)
def t_kuwaba():      # 3×2：下は葉のついた小枝（番号 0〜2）、上は一枚ずつ（3〜5）
    W2, H2 = 1536, 1024; q = np.zeros((H2, W2, 3), np.float32)+A4([44, 96, 116]); al = np.zeros((H2, W2), np.float32)
    for i in range(6):
        ox, oy = (i % 3)*512, (i//3)*512; sub, sa_ = q[oy:oy+512, ox:ox+512].copy(), np.zeros((512, 512), np.float32)
        if i >= 3:
            px, py = 256, 500; pts = [(px, py)]
            for k in range(9): px += g4.normal(0, 14); py -= 48; pts.append((px, py))
            cv2.polylines(sub, [np.array(pts, np.int32)], False, (34., 52., 66.), 9, cv2.LINE_AA); cv2.polylines(sa_, [np.array(pts, np.int32)], False, 1., 9, cv2.LINE_AA)
            for k in range(1, 9):
                if g4.random() < .92: leaf4(sub, sa_, (pts[k][0], pts[k][1]), -math.pi/2+(1 if k % 2 else -1)*g4.uniform(.6, 1.3), g4.uniform(130, 190)*(1-.03*k), OC())
        else: leaf4(sub, sa_, (90, 256), g4.uniform(-.1, .1), 370, OC())
        sub[[0, -1]] = sub[1]; q[oy:oy+512, ox:ox+512] = sub; sa_[:6] = sa_[-3:] = 0; sa_[:, :3] = sa_[:, -3:] = 0; al[oy:oy+512, ox:ox+512] = sa_
    return cv2.resize(q, (S, S), interpolation=cv2.INTER_AREA), .95, 2, cv2.resize(al, (S, S), interpolation=cv2.INTER_AREA)*255
def t_hata():      # 桑畑の土：乾いた土に、黄ばんだ葉が散る
    q = sat(tile(cv2.imread(f'{RAW}/tex_doro.jpg')), .7)*.72+14
    for _ in range(64):
        c = g4.uniform(0, S, 2); a = g4.uniform(0, 6.283); L_ = g4.uniform(42, 74); col = OC()*g4.uniform(.5, .92)
        for ox in (-S, 0, S):
            for oy in (-S, 0, S):
                if -90 < c[0]+ox < S+90 and -90 < c[1]+oy < S+90: st = g4.bit_generator.state; leaf4(q, None, (c[0]+ox+4, c[1]+oy+5), a, L_, A4([18, 22, 26])); g4.bit_generator.state = st; leaf4(q, None, (c[0]+ox, c[1]+oy), a, L_, col)
    return q, .97, 7
T = lambda n: tile(cv2.imread(f'{RAW}/tex_{n}.jpg'))
mk('kuwaba', t_kuwaba); mk('hata', t_hata); mk('mayu', t_mayu); mk('web', t_web); mk('yuka', lambda: ((lambda q: q*.80+(q.mean(2, keepdims=True)*A4([.80, .95, 1.12]))*.02)(sat(T('ita'), .42)*A4([.88, .97, 1.06])), .95, 6)); mk('tan', t_tan); mk('ito', lambda: (T('ito')*.80, .95, 4)); mk('straw', lambda: (T('straw'), .95, 7)) if os.path.exists(f'{RAW}/tex_straw.jpg') else None; mk('doma', lambda: (sat(T('doro'), .8)*.62+18, .97, 8))
ground('Land0', -60, 60, -204, -116, 'hata', 1.10, 3.4); ground('Land1', -62, 62, -95, -30, 'hata', 1.05, 3.4)
# 崖：ふちに沿って岩を積む
rock2('Boulder', (1.2, 1.0, .8), 12, 'iwa', 3); rock2('Slab', (1.3, .9, .22), 8, 'iwa', 3, sc=1.6); rock2('Tana4', (2.2, 1.1, .55), 21, 'iwa', 3, .06, 2.2)
def cliff(name, fn, s_, x0, x1):      # ふちから谷底へ落ちる岩壁。縦の割れ目と、横の段
    nx, nz = int((x1-x0)/.62), 26; V, F = [], []; r1 = lambda q: math.sin(q*1.7)+.6*math.sin(q*3.9+1)+.4*math.sin(q*8.3+2)
    for j in range(nz+1):
        t = j/nz; z = .06-30*t**1.25
        for i in range(nx+1):
            x = x0+(x1-x0)*i/nx; b = x*.55+.5*math.sin(x*.21+s_); cut = abs((b % 1)-.5)*2; led = ((z*.42+.7*math.sin(x*.13)+.25*r1(x*.35)) % 1); o_ = min(1, t*9)*(1.25*(1-cut**3)+.95*led+.42*r1(x*.9+math.floor(z*.42)*2.3)*.6+.18*r1(z*1.6+x*.6))+t*7.5
            V.append((x, fn(x)-s_*.35+s_*o_, z+(hy(fn(x)) if j == 0 else 0)+.10*r1(x*1.1+z)*min(1, t*20)))
    for j in range(nz):
        for i in range(nx): f = (j*(nx+1)+i, (j+1)*(nx+1)+i, (j+1)*(nx+1)+i+1, j*(nx+1)+i+1); F.append(f if s_ < 0 else f[::-1])
    o = mesh('c', V, F, mat=M('iwa'), smooth=False) if 'smooth' in mesh.__code__.co_varnames else mesh('c', V, F, mat=M('iwa')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, n: (c.x/3.0, c.z/3.0)); part(name, 'iwa', [o], name); L.append((name, 0, 0, 0, 0, 0, 1))
for nm, fn, s_ in (('GakeS', rim_s, 1), ('GakeN', rim_n, -1)): cliff(nm+'A', fn, s_, -40, 0); cliff(nm+'B', fn, s_, 0, 40)
for fn, s_ in ((rim_s, 1), (rim_n, -1)):
    for i in range(46): x = random.uniform(-32, 32); z = -random.uniform(2.5, 14); put('Tana4', x, fn(x)+s_*(1.4+.25*-z), z, random.uniform(-25, 25), random.gauss(0, 7), random.uniform(.5, 1.25))
for x, y, a, s_ in ((-4.6, -119.4, 20, 1.3), (5.0, -119.0, -30, 1.2), (-7.4, -119.6, 80, 1.5), (8.4, -118.6, 10, 1.3), (-4.8, -91.0, 60, 1.3), (5.6, -90.6, 200, 1.4), (0, -119.6, 90, 1.1), (.4, -90.4, 0, 1.2)): put('Slab', x, y, -.06, a, 0, s_)
# 桑の木：切り詰められた太い幹と、曲がった枝。黄ばんだ葉が少し残る
def kuwa(n, seed, h_):
    g = random.Random(seed); ps = []; tip = []
    def limb(p, d, L_, r, lv):
        q = [Vector(p)]; v = Vector(d).normalized(); k = 7
        for i in range(k): v = (v+Vector((g.gauss(0, .20), g.gauss(0, .20), g.gauss(.05, .13)))).normalized(); q.append(q[-1]+v*L_/k)
        rr = [r*(1-.72*(i/k)**.8) for i in range(k+1)]; ps.append(tube(q, rr, 'bark', 11 if lv == 0 else 8 if lv == 1 else 5, 1.0))
        if lv >= 1: tip.extend((q[i], v) for i in range(3, k+1))
        if lv < 3:
            for j in range((5, 4, 3)[lv]):
                t = g.uniform(.45, 1.) if lv else (.7+.3*j/4); i = min(k-1, int(t*k)); a = g.uniform(0, 6.283) if lv else j*1.35+g.uniform(-.3, .3); w = (v*.35+Vector((math.cos(a), math.sin(a), g.uniform(.15, .8)))).normalized(); limb(q[i].lerp(q[i+1], t*k-i), w, L_*g.uniform(.55, .85)*(1 if lv else .95), rr[i]*(.62 if lv == 0 else .55), lv+1)
    limb((0, 0, -.3), (g.uniform(-.2, .2), g.uniform(-.2, .2), 1), h_, .30, 0); ps.append(lathe(((-.4, .62), (-.05, .46), (.25, .36), (.6, .30)), 13, 'bark', 1.))
    for a in np.arange(6)*1.05+g.random(): ps.append(tube([(0, 0, .22), (.42*math.cos(a), .42*math.sin(a), .04), (.95*math.cos(a+.2), .95*math.sin(a+.2), -.16)], [.17, .12, .04], 'bark', 7, .8))
    part(n, 'bark', ps); cs = []
    for p, v in tip:
        if g.random() < .17: a = g.uniform(0, 6.283); cs.append((tuple(p), Vector((math.cos(a), math.sin(a), g.uniform(-.3, .2)))*g.uniform(.34, .55), Vector((g.gauss(0, .1), g.gauss(0, .1), -g.uniform(.34, .55)))*1.0, g.randrange(3)))
    part(n, 'kuwaba', [cards(cs, 'kuwaba', 3, 2)])
kuwa('Kuwa', 3, 2.1); kuwa('KuwaB', 9, 1.7); kuwa('KuwaC', 14, 2.6)
n_ = 0
for iy in range(17):      # 畑の列：細い道の両わきに、うねをそろえて植わっている
    y = -186+iy*4.1
    for ix in range(-7, 8):
        x = ix*4.4+(2.2 if iy % 2 else 0)+random.gauss(0, .3); yy = y+random.gauss(0, .3); d = sd(x, yy)
        if d < 1.1 or yy > rim_s(x)-3.2 or d > 27: continue
        put(random.choice(('Kuwa', 'KuwaB', 'KuwaC')), x, yy, None, random.uniform(0, 360), random.gauss(0, 3), random.uniform(.82, 1.22)); n_ += 1
        if d < 6: SOLID.append((round(x, 2), round(yy, 2), round(land(x, yy)+1, 2), 0, 0, .7, .7, 2.4, 'Block'))
for _ in range(34):
    x = random.uniform(-34, 34); y = random.uniform(-86, -40)
    if sd(x, y) > 1.5 and math.hypot(x, (y+58)*.8) > 15: put(random.choice(('KuwaC', 'Kuwa')), x, y, None, random.uniform(0, 360), random.gauss(0, 4), random.uniform(1., 1.5))
# 札のかかった桑（家族の木）と、道ばたの籠
g = G_('plank'); g['plank'] += [P_((0, 0, 0), (.20, .025, .42), .004), tube([(-.05, 0, .20), (0, .02, .34), (.05, 0, .20)], .006, 'plank', 5, .3)]; build('Fuda4', g)
def basket(at, r_, h_, m='straw'): return [lathe(((at[2], r_*.72), (at[2]+.02, r_*.80), (at[2]+h_*.6, r_*.98), (at[2]+h_, r_), (at[2]+h_+.03, r_*1.03), (at[2]+h_, r_*.94), (at[2]+.05, r_*.72), (at[2]+.05, .01)), 22, m, .5, at[:2], False)]
def zaru(at, r_, seed, n=26, tilt=(0, 0)):      # 蚕の籠と、中の繭
    x, y, z = at; a_ = lathe(((0, .01), (.0, r_*.80), (.05, r_*.97), (.10, r_), (.115, r_*1.02), (.105, r_*.95), (.05, r_*.88), (.022, r_*.72), (.022, .01)), 24, 'straw', .55, sm=False); g = random.Random(seed); ma = []
    for i in range(n): q = r_*.74*math.sqrt(g.random()); t = g.uniform(0, 6.283); ma.append(mayu((q*math.cos(t), q*math.sin(t), .055+.045*(1-q/r_)*g.random()*2), g.uniform(0, 3.1), g.uniform(.85, 1.1)))
    for o in [a_]+ma: o.data.transform(Matrix.Translation((x, y, z)) @ Matrix.Rotation(tilt[0], 4, 'X') @ Matrix.Rotation(tilt[1], 4, 'Y') @ o.matrix_world); o.matrix_world = Matrix()
    return [a_], ma
def mayu(p, a, k=1.): o = lathe(((-.036, .004), (-.031, .013), (-.018, .0205), (0, .0195), (.018, .0205), (.031, .013), (.036, .004)), 9, 'ito', .12); o.rotation_euler = (math.pi/2, 0, a); o.location = p; o.scale = (k*1.35,)*3; bpy.context.view_layer.update(); return o
g = G_('straw', 'kuwaba'); g['straw'] += basket((0, 0, 0), .34, .40)+[tube([(-.33, 0, .38), (-.2, 0, .68), (.2, 0, .68), (.33, 0, .38)], .014, 'straw', 6, .3)]; g['kuwaba'].append(cards([((random.gauss(0, .10), random.gauss(0, .10), .34+i*.012), Vector((math.cos(i), math.sin(i), .1))*.30, Vector((-math.sin(i), math.cos(i), .25))*.28, 3+i % 3) for i in range(13)], 'kuwaba', 3, 2)); build('Kago', g)
for x, y, a in ((2.7, -160.5, 20), (-3.0, -153, 70), (6.8, -139.6, 10), (-3.6, -124.0, 0)): put('Kago', x, y, hy(y)-.02, a); SOLID.append((x, y, hy(y)+.3, 0, 0, .7, .7, .7, 'Block'))
FAM = (('soba', -7.0, -146.6), ('haha', 7.6, -145.4), ('kinu', -8.3, -138.6))
for k, x, y in FAM: put('KuwaC', x*1.10, y, hy(y)-.05, 40, 0, 1.12); SOLID.append((round(x*1.10, 2), y, hy(y)+1, 0, 0, .8, .8, 2.4, 'Block')); s_ = -1 if x > 0 else 1; put('Fuda4', x*1.10+s_*.46, y-.12, hy(y)+1.32, -90*s_, 4); PT[k] = (x*1.10+s_*1.5, y)
# 谷に張られた巣。縦糸（放射）は太い縄、横糸（渦）は粘る細い糸。落ち葉は横糸にだけ付く
WC = (0, -104.4); RW = 17.; SPOKE = [-128, -104, -73, -47, -14, 18, 47, 71, 101, 130, 162, 196]; CUT = {-104: .34, 71: .55, -73: .60, 101: .72}      # 途中で切れた縦糸

def reach(a, inner=0.):      # 中心から崖のふちまでの長さ
    c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a)); r_ = 2.
    while r_ < 34 and min(WC[1]+s_*r_-rim_s(WC[0]+c*r_), rim_n(WC[0]+c*r_)-WC[1]-s_*r_) > -1.1: r_ += .1
    return r_
SP = [(a, reach(a)) for a in SPOKE]; zw = lambda r_, R_: -.42*math.sin(math.pi*min(1, r_/R_))*0-.10*math.sin(math.pi*min(1, r_/R_))
def rope(P, r_, m='ito', tw=2.6, n=3, sc=.5):      # 三つ縒りの縄
    o = []; P = [Vector(p) for p in P]
    for k in range(n):
        q = []; d0 = 0
        for i, p in enumerate(P): d = (P[min(i+1, len(P)-1)]-P[max(i-1, 0)]).normalized(); a = d.cross(Vector((0, 0, 1))).normalized(); b = d.cross(a); d0 += (P[i]-P[i-1]).length if i else 0; t = d0*tw+k*2*math.pi/n; q.append(p+(a*math.cos(t)+b*math.sin(t))*r_*.62)
        o.append(tube(q, r_*.62, m, 5, sc))
    return o
for h_ in (0, 1):
    ps = []
    for a, R_ in SP[h_::2]:
        c, s_ = math.cos(math.radians(a)), math.sin(math.radians(a)); R0 = R_*CUT.get(a, 1.); n_ = int(R0/.55)
        P = [(WC[0]+c*r_, WC[1]+s_*r_, -.10+zw(r_, R_)-(1.6*max(0, (r_-R0+2.2)/2.2)**2 if a in CUT else 0)) for r_ in np.linspace(0, R0, n_)]
        if a not in CUT: P[-1] = (P[-1][0], P[-1][1], hy(P[-1][1])+.02); x, y, z = P[-1]; ps += [tube([P[-2], (x+c*.5-s_*q*.5, y+s_*.5+c*q*.5, hy(y)+.02), (x+c*1.5-s_*q*1.1, y+s_*1.5+c*q*1.1, hy(y)-.12)], [.07, .05, .025], 'ito', 5, .5) for q in (-1, -.35, .35, 1)]
        else:      # 切れた残り：崖の側に垂れている
            ps += [tube([P[-1], (P[-1][0]+q*.2, P[-1][1], P[-1][2]-.8), (P[-1][0]+q*.35, P[-1][1]+.1, P[-1][2]-1.9)], [.05, .03, .01], 'ito', 5, .5) for q in (-1, 0, 1)]; x, y = WC[0]+c*R_, WC[1]+s_*R_; ps += [tube([(x+c*.8, y+s_*.8, hy(y)+.03), (x-c*.6, y-s_*.6, hy(y)-.10), (x-c*1.3, y-s_*1.3, -2.0), (x-c*1.4, y-s_*1.4, -4.6)], [.12, .12, .10, .03], 'ito', 7, .5)]
        ps += rope(P, .15)
    part('Web4', 'ito', ps, f'Web4{"AB"[h_]}')
def ringpt(r_, a): return (WC[0]+r_*math.cos(math.radians(a)), WC[1]+r_*math.sin(math.radians(a)))
ps = []; leafs = []; rr = [1.0, 1.45, 1.9]+list(np.arange(2.9, 15.6, 1.02)); full = sorted(SPOKE)
for r_ in rr:
    for i, a in enumerate(full):
        b = full[(i+1) % len(full)]+(360 if i == len(full)-1 else 0); Ra = dict(SP)[a]*CUT.get(a, 1); Rb = dict(SP)[full[(i+1) % len(full)]]*CUT.get(full[(i+1) % len(full)], 1)
        if r_ > Ra or r_ > Rb or (r_ > 6 and random.random() < .13): continue
        p, q = Vector((*ringpt(r_, a), -.05)), Vector((*ringpt(r_*random.uniform(.985, 1.015), b), -.05)); m_ = (p+q)/2; mid = Vector((WC[0]+(m_.x-WC[0])*.93, WC[1]+(m_.y-WC[1])*.93, -.10-.02*r_)); P = [p.lerp(mid, t)*(1-t)+mid.lerp(q, t)*t for t in np.linspace(0, 1, 7)]; ps.append(tube(P, .024 if r_ > 2.5 else .034, 'ito', 4, .5, False))
        if r_ > 2.5:
            for t in (random.uniform(.12, .34), random.uniform(.4, .6), random.uniform(.66, .9)):
                if random.random() < .52: c_ = p.lerp(mid, t)*(1-t)+mid.lerp(q, t)*t; an = random.uniform(0, 6.283); leafs.append((tuple(c_+Vector((0, 0, .035))), Vector((math.cos(an), math.sin(an), random.uniform(-.25, .25)))*.36, Vector((-math.sin(an), math.cos(an), random.uniform(-.2, .3)))*.36, 3+random.randrange(3)))
part('Web4', 'ito', ps, 'Web4R'); part('Web4', 'kuwaba', [cards(leafs, 'kuwaba', 3, 2)], 'Web4L'); part('Web4', 'ito', [tube([ringpt(r_, a)+(-.05,) for a in np.linspace(0, 360, 25)], .035, 'ito', 4, .5, False) for r_ in (.25, .5, .75)], 'Web4H'); L.append(('Web4', 0, 0, 0, 0, 0, 1))
for i, a in enumerate(SPOKE): R_ = dict(SP)[a]; PT[f'spoke{i+1}'] = (*[round(q, 2) for q in ringpt(R_, a)], 0 if a in CUT else 1)
PT['web'] = (*WC, 1.5); PT['webin'] = (0, -122.4); PT['webout'] = (0, -87.6)
CORR += [(-13, -121.6, 14, -121.6, 2.4), (-12, -87.4, 13.5, -87.4, 2.4)]
for i in (1, 4, 7, 10): x_, y_ = PT[f'spoke{i}'][:2]; l_ = float(np.hypot(x_-WC[0], y_-WC[1])); CORR.append((WC[0], WC[1], round(x_+(x_-WC[0])/l_*1.6, 2), round(y_+(y_-WC[1])/l_*1.6, 2), 1.7))      # 縦糸の端と、岸をつなぐ
# 糸の家（外）：大きな茅葺き。屋根裏に、明かり取りの窓が三段
def thatch4(W, D, z0, z1, RL, skin='kaya'):
    t, b, pt = roof(W, D, z0, z1, RL, skin, .7, .05, 1.02, 2.4, 24, 9, skin); g_ = t+b
    for o in g_:
        for v in o.data.vertices: v.co.z += .06*math.sin(v.co.x*1.7+v.co.y*1.3)*(1 if v.co.z < z1-.1 else .2)
    g_.append(tube([(-RL/2-.5, 0, z1+.12), (0, 0, z1), (RL/2+.5, 0, z1+.12)], .46, skin, 10, 1.6)); return g_, [tube([(x, q*.85, z1-.62), (x, 0, z1+.72)], .065, 'plank', 6) for x in np.linspace(-RL/2, RL/2, 9) for q in (-1, 1)]+[tube([(-RL/2-.4, q*.6, z1-.10), (RL/2+.4, q*.6, z1-.10)], .055, 'plank', 6) for q in (-1, 1)]
W, D, HH = 19.0, 11.0, 3.3; g = G_('plank', 'plaster', 'shoji', 'koke', 'glow'); t, w = thatch4(W+3.4, D+3.6, 2.95, 10.6, 9.5); g['kaya'] = t; g['plank'] += w
for i in range(9): x = -W/2+i*W/8; g['plank'] += [P_((x, q*D/2, HH/2), (.24, .24, HH), .015) for q in (-1, 1)]
for q in (-1, 1): g['plank'] += [P_((0, q*D/2, HH-.1), (W+.3, .22, .26), 0, along=0), P_((0, q*D/2, 2.15), (W, .16, .16), 0, along=0), P_((q*W/2, 0, HH-.1), (.22, D, .26))]; g['plank'] += boards(-D/2, D/2, q*W/2, True, 0, 1.5, .05, .3, 'plank'); g['plaster'].append(box((q*W/2, 0, 2.35), (.10, D, 1.8), 'plaster', 0, sc=2.4))
for i in range(8):
    x0, x1 = -W/2+i*W/8, -W/2+(i+1)*W/8; c_ = (x0+x1)/2
    if i in (3, 4): continue
    if i in (1, 6): g['shoji'].append(box((c_, -D/2+.05, 1.15), (W/8-.2, .02, 1.9), 'shoji', 0, sc=1.2)); g['plank'] += [P_((x0+.12+k*(W/8-.24)/5, -D/2, 1.15), (.035, .05, 1.95)) for k in range(6)]+[P_((c_, -D/2, .25+k*.36), (W/8-.2, .05, .032), 0, along=0) for k in range(6)]
    else: g['plank'] += boards(x0+.1, x1-.1, -D/2, False, 0, 2.1, .06, .28, 'plank')
    g['plaster'].append(box((c_, -D/2, 2.65), (W/8, .08, .9), 'plaster', 0, sc=2.4))
g['plaster'] += [box((0, D/2, 1.6), (W, .1, 3.2), 'plaster', 0, sc=2.4), box((0, -D/2, 2.75), (W/4, .08, .8), 'plaster', 0, sc=2.4)]
for q in (-1, 1): g['plank'] += boards(-1.15 if q < 0 else 0, 0 if q < 0 else 1.15, -D/2-.10, False, .05, 2.15, 0, .24, 'plank') if q < 0 else boards(1.25, 2.35, -D/2-.16, False, .05, 2.15, 0, .24, 'plank')      # 片方が開いた大戸
g['plank'].append(box((.65, -D/2+.3, 1.1), (1.3, .06, 2.2), 'plank', 0)); g['plank'] += [box((-5.6, -D/2-.75, .46), (7.2, 1.3, .07), 'plank', .01, sc=1.5), box((5.9, -D/2-.75, .46), (6.6, 1.3, .07), 'plank', .01, sc=1.5)]; g['plank'] += [P_((x, -D/2-1.3, .22), (.14, .14, .46)) for x in (-9, -6.6, -4.2, -2.1, 2.7, 5, 7.2, 9.1)]
for x, y in ((-1.6, -7.4), (.2, -7.0), (1.7, -7.5)): g['koke'].append(box((x, y, .02), (1.1, .8, .14), 'koke', .05, (0, 0, x), 1.2))
build('Ie', {k: v for k, v in g.items() if v}); put('Ie', 0, -61.5, 0); solid((0, -61.5, 0, 0), (0, 0, 2), (W+.5, D+.4, 5), 'House'); PT['door'] = (.7, -68.9); LIGHT += [(1.0, -66.4, 1.6, 12, 1.2), (0, -80, 6, 40, .5, 1)]
g = G_('plank', 'shoji', 'iron'); g['plank'] += [P_((x, y, .55), (.04, .04, 1.1), .004) for x in (-.16, .16) for y in (-.16, .16)]+[box((0, 0, .05), (.46, .46, .06), 'plank', .01), box((0, 0, 1.0), (.36, .36, .03), 'plank', .004), tube([(-.16, 0, 1.08), (-.14, 0, 1.34), (.14, 0, 1.34), (.16, 0, 1.08)], .016, 'plank', 6)]; g['shoji'] += [box((x*.155, y*.155, .66), (.30 if y else .006, .30 if x else .006, .60), 'shoji', 0, sc=.8) for x, y in ((1, 0), (-1, 0), (0, 1), (0, -1))]; g['iron'].append(lathe(((1.02, .02), (1.03, .09), (1.07, .12), (1.06, .10), (1.04, .02)), 14, 'iron', .4)); build('Andon', g)
# 庭：糸車、干した糸の竿、籠
def itoguruma():
    g = G_('plank', 'ito'); R_ = .48; g['plank'] += [tube([(.0+R_*math.cos(t), y, .78+R_*math.sin(t)) for t in np.linspace(0, 2*math.pi, 29)], .020, 'plank', 6, .6, False) for y in (-.07, .07)]+[tube([(0, y, .78), (R_*math.cos(a), y, .78+R_*math.sin(a))], .013, 'plank', 5) for y in (-.07, .07) for a in np.arange(10)*.6283]+[tube([(0, -.17, .78), (0, .17, .78)], .035, 'plank', 9), tube([(0, -.17, .78), (.0, -.22, .78), (.16, -.24, .74), (.16, -.33, .74)], .016, 'plank', 6)]
    g['plank'] += [P_((0, y, .42), (.075, .06, .84), .006) for y in (-.14, .14)]+[P_((.42, 0, .05), (1.5, .13, .10), .01, along=0), P_((0, 0, .05), (.13, .62, .10), .01), P_((1.12, 0, .05), (.12, .46, .10), .01)]+[P_((1.12, y, .26), (.06, .05, .38), .005) for y in (-.11, .11)]; g['ito'] += [lathe(((-.09, .02), (-.08, .055), (0, .066), (.08, .055), (.09, .02)), 12, 'ito', .4)]; o = g['ito'][0]; o.rotation_euler = (math.pi/2, 0, 0); o.location = (1.12, 0, .40); g['ito'].append(tube([(.06, .0, 1.26), (1.12, 0, .46)], .005, 'ito', 4, .4)); return g
build('Kuruma', itoguruma())
g = G_('plank', 'ito'); g['plank'] += [tube([(x, y, 0), (x+(-y)*.2, 0, 1.75)], .035, 'plank', 6) for x in (-1.5, 1.5) for y in (-.35, .35)]+[tube([(-1.8, 0, 1.66), (1.8, 0, 1.66)], .035, 'plank', 7)]
for i in range(7):
    x = -1.35+i*.45; P = [(x+.07*math.sin(t)*(1), .05*math.cos(t*1)+.0, 1.20+.46*math.cos(t)) for t in np.linspace(0, 6.283, 15)]; g['ito'].append(tube(P, .055, 'ito', 6, .4, False))
build('Hosu', g)
for n_, x, y, a in (('Kuruma', -4.6, -70.0, 30), ('Hosu', 6.6, -73.6, 80), ('Hosu', -7.2, -75.6, 100), ('Kago', 3.6, -70.6, 0), ('Kago', 4.2, -71.1, 60), ('Andon', 2.9, -68.4, 0)): put(n_, x, y, 0, a); solid((x, y, 0, a), (0, 0, .6), ((3.6, .8, 1.4) if n_ == 'Hosu' else (1.7, .7, 1.2) if n_ == 'Kuruma' else (.6, .6, 1.)))
LIGHT.append((2.9, -68.4, .9, 10, 1.1))
# 部屋の壁（中から見る）：柱・貫・腰板・漆喰
def walls(W, D, HH, step, dado=1.1, skip=()):
    g = G_('plank', 'plaster', 'yuka')
    for side, (a, ln, off) in {'W': (True, D, -W/2), 'E': (True, D, W/2), 'S': (False, W, -D/2), 'N': (False, W, D/2)}.items():
        n = max(2, round(ln/step)); n -= (not a) and n % 2 == 0
        for i in range(n+1): c = -ln/2+ln*i/n; g['plank'].append(P_((off, c, HH/2) if a else (c, off, HH/2), (.26, .26, HH), .02))
        for i in range(n):
            c = -ln/2+ln*(i+.5)/n
            if (side, i) in skip: continue
            g['plank'] += boards(c-ln/n/2+.13, c+ln/n/2-.13, off, a, 0, dado, .03, .26, 'plank'); g['plaster'].append(box((off, c, (HH+dado)/2) if a else (c, off, (HH+dado)/2), (.08, ln/n, HH-dado) if a else (ln/n, .08, HH-dado), 'plaster', 0, sc=2.4))
        for z in (dado, HH*.62, HH-.12): g['plank'].append(P_((off, 0, z) if a else (0, off, z), ((.17, ln, .15) if a else (ln, .17, .15)), 0, along=2 if a else 0))
    return g
def log(p, q, r_, sag=.0, m='plank'): p, q = Vector(p), Vector(q); return tube([p.lerp(q, t)-Vector((0, 0, sag*4*t*(1-t))) for t in np.linspace(0, 1, 7)], [r_*(1+.10*math.sin(i*2.1+p.x+p.y)) for i in range(7)], m, 10, 1.4)
def drape(cs, p, q, h_, k=None, push=(0, 0)):      # 梁から垂れる、破れた巣の幕
    p, q = Vector(p), Vector(q); m = (p+q)/2; cs.append((tuple(m), q-p, Vector((push[0], push[1], -h_)), random.randrange(4) if k is None else k))
WEBS = lambda n, cs: part(n, 'web', [cards(cs, 'web', 2, 2)])
# 繭の蔵：高い小屋組、壁ぎわの蚕棚、割れた土間
W, D, HH = 26.6, 34.0, 6.2; cx, cy = KURA; g = walls(W, D, HH, 4.25, 1.2, {('N', 2), ('S', 2)}); g['plaster'] += [box((0, q*D/2, 4.4), (W/5, .08, 3.6), 'plaster', 0, sc=2.4) for q in (-1, 1)]
for q in (-1, 1): g['plank'] += boards(-W/10+.1, W/10-.1, q*(D/2-.02), False, 0, 2.6, 0, .30, 'plank'); g['plank'].append(P_((0, q*(D/2-.1), 2.66), (W/5, .2, .2), 0, along=0))
build('KuraIn', g); put('KuraIn', cx, cy, 0)
g = []; yy = [-12.75, -4.25, 4.25, 12.75]
for y in yy:
    g += [P_((q*7.4, y, HH/2+.4), (.46, .46, HH+.8), .03) for q in (-1, 1)]+[log((-W/2, y, HH-.15), (W/2, y, HH-.05), .27, -.12)]+[log((q*W/2, y, HH), (0, y, HH+5.0), .19) for q in (-1, 1)]+[P_((0, y, HH+2.3), (.28, .28, 4.7), .02), log((-6.2, y, HH+2.5), (6.2, y, HH+2.5), .17)]
g += [log((q*7.4, -D/2, HH+.75), (q*7.4, D/2, HH+.75), .23) for q in (-1, 1)]+[log((0, -D/2, HH+4.9), (0, D/2, HH+4.9), .22)]+[log((q*7.4, y, HH-1.7), (q*5.7, y, HH-.2), .10) for q in (-1, 1) for y in yy]; part('KuraBeam', 'plank', g); put('KuraBeam', cx, cy, 0)
sl = math.atan2(5.0, W/2); LL = math.hypot(5.0, W/2)+.8; part('KuraRoof', 'plank', [box((q*W/4, 0, HH+2.72), (LL, D+.6, .06), 'plank', 0, (0, q*sl, 0), 1.6) for q in (-1, 1)]+[P_((q*W/4, y, HH+2.60), (LL, .10, .12), 0, (0, q*sl, 0), 0) for q in (-1, 1) for y in np.arange(-D/2+.6, D/2, 1.05)]+[box((0, q*(D/2+.05), HH+2.4), (W, .05, 5.2), 'plank', 0, sc=1.6) for q in (-1, 1)]); put('KuraRoof', cx, cy, 0)
crack = lambda x, y: min(abs(math.sin(x*.9+1.7*math.sin(y*.55))+.6*math.sin(y*1.3+x*.4)), abs(math.sin(y*.8+1.3*math.sin(x*.6+2))+.5*math.sin(x*1.1-y*.3)))
def doma(x, y): r_ = math.hypot(x-cx, y-cy); k = sm((12.0-r_)/8); return -.16*k*max(0, 1-crack(x, y)*5)+.05*k*wob(x*4, y*4)*.5
ground('LandKura', cx-W/2, cx+W/2, cy-D/2, cy+D/2, 'doma', .42, 2.6, doma)
def rack(ln, n_=5):      # 五段の棚。奥の籠は、繭を面で描いた軽い物
    g = G_('plank', 'straw', 'mayu')
    for i in range(3): x = -ln/2+ln*i/2; g['plank'] += [P_((x, y, 1.45), (.09, .09, 2.9), .006) for y in (-.42, .42)]
    for k in range(n_):
        z = .38+k*.56; g['plank'] += [P_((0, y, z), (ln, .06, .06), 0, along=0) for y in (-.42, .42)]+[P_((x, 0, z+.035), (.05, .84, .02)) for x in np.linspace(-ln/2+.2, ln/2-.2, 7)]
        for j in range(3):
            if random.random() < .10: continue
            x = -ln/2+ln*(j+.5)/3+random.gauss(0, .05); r_ = .47; o = [lathe(((z+.05, r_*.8), (z+.10, r_*.97), (z+.16, r_*1.02), (z+.145, r_*.95), (z+.11, r_*.90)), 14, 'straw', .5, (x, random.gauss(0, .03)), False)]; g['straw'] += o; m_ = lathe(((z+.115, r_*.92), (z+.155, r_*.70), (z+.18, r_*.35), (z+.185, .01)), 14, 'mayu', .62, (x, 0)); uvs(m_, lambda u, v, c, q: (c.x/.62, c.y/.62)); g['mayu'].append(m_)
    return g
build('Tana', rack(3.9)); build('TanaB', rack(3.9))
def put_rack(x, y, a, tl=0): put(random.choice(('Tana', 'TanaB')), x, y, 0, a, tl); solid((x, y, 0, a), (0, 0, 1.4), (4.0, 1.0, 2.9))
for i in range(8): y = cy-D/2+2.1+i*4.25; [put_rack(cx+q*(W/2-.75), y, -90*q+180) for q in (-1, 1)]
for i in (0, 1, 4, 5): x = cx-W/2+2.1+i*4.45+(0 if i < 3 else 0); (put_rack(x, cy+D/2-.8, 0), put_rack(x, cy-D/2+.8, 180))
def rich(n_, seed, r_=.55, tl=(0, 0), sp=0):
    a_, m_ = zaru((0, 0, .02), r_, seed, 26, tl); g_ = random.Random(seed+5)
    for _ in range(sp): t = g_.uniform(-.9, .9)-1.57; q = r_+g_.uniform(.02, .75); m_.append(mayu((q*math.cos(t), q*math.sin(t), .05), g_.uniform(0, 3), 1.))
    part(n_, 'straw', a_, n_+'S'); part(n_, 'ito', m_, n_+'M')
rich('Zaru', 1); rich('ZaruB', 7, .62, (.95, 0), 16)
for x, y, a, n_ in ((-6.6, 28, 0, 'Zaru'), (-9.8, 33.6, 90, 'ZaruB'), (9.9, 30.4, -90, 'ZaruB'), (8.8, 47, 0, 'Zaru'), (-9.9, 46.8, 90, 'ZaruB'), (6.3, 26.6, 30, 'Zaru'), (-6.2, 53.4, 30, 'Zaru'), (10.0, 53, -90, 'ZaruB')): put(n_, x, y, .02, a)
for q in (-1, 1): [solid((q*7.4+cx, cy+y, 0, 0), (0, 0, 2), (.6, .6, 4)) for y in yy]
cs = []
for y in yy:
    for a, b in ((-13, -7.5), (-7.3, -2.4), (2.2, 7.3), (7.5, 13)):
        if random.random() < .8: drape(cs, (a, y+.05, HH-.25), (b, y-.05, HH-.25), random.uniform(1.6, 2.9))
    drape(cs, (-5.5, y, HH+2.4), (.5, y, HH+2.4), 2.2); drape(cs, (0, y, HH+2.4), (5.8, y, HH+2.4), 2.6)
for q in (-1, 1): [drape(cs, (q*7.4, a, HH+.6), (q*7.4, a+4.6, HH+.6), random.uniform(1.8, 3.0)) for a in (-11.6, -7.6, -3.2, 1.6, 6.0, 9.2)]
WEBS('KuraWeb', cs); put('KuraWeb', cx, cy, 0)
def yuka(name, cx, cy, W, D, turn=False):      # 板の間。古い床板のわずかなうねり
    ground(name, cx-W/2, cx+W/2, cy-D/2, cy+D/2, 'yuka', .5, 2.0, lambda x, y: .012*wob(x*3, y*3))
def room(cx, cy, W, D, HH, ins=.0):
    solid((cx, cy, 0, 0), (0, 0, -1), (W+2, D+2, 2), 'Floor'); [solid((cx, cy, 0, 0), (q*(W/2+.1), 0, HH/2), (.5, D, HH), 'House') for q in (-1, 1)]; [solid((cx, cy, 0, 0), (0, q*(D/2+.1), HH/2), (W, .5, HH), 'House') for q in (-1, 1)]
room(cx, cy, W, D, HH)
LIGHT += [(cx-11.6, cy-8, 5.0, 30, 1.3, 1), (cx-11.6, cy+6, 5.0, 30, 1.3, 1), (cx+11.6, cy, 5.0, 30, 1.0, 1), (cx, cy+4, 5.6, 34, .9, 1), (cx+2.4, cy-14.6, 1.0, 12, 1.1)]; put('Andon', cx+2.4, cy-15.2, 0, 10)
PT.update(kuraIn=(cx, cy-14.2), kuraOut=(cx, cy+15.2), kura=(cx, cy))
# 機織りの間：高機が三台、杼を掛ける釘、天井を渡る長い反物、文机
def loom(empty=False):
    g = G_('plank', 'ito', 'tan'); w = .62; Pz = lambda c, s_, al=2: g['plank'].append(P_(c, s_, .008, along=al, sc=.9))
    for q in (-1, 1):
        for y, h_ in ((-.95, .86), (-.25, 1.02), (.55, 1.86), (.95, 1.02)): Pz((q*w, y, h_/2), (.10, .10, h_))
        for z, a, b in ((.14, -.95, .95), (.62, -.95, .95), (.98, -.25, .95), (1.80, -.30, .62)): Pz((q*w, (a+b)/2, z), (.075, b-a+.16, .085), 2)
        Pz((q*w, -.28, 1.42), (.08, .08, .86)); g['plank'].append(tube([(q*w, .20, 1.80), (q*w, .52, 1.42)], .028, 'plank', 5))
    for y, z, s_ in ((-.95, .80, .085), (-.95, .14, .08), (.95, .14, .08), (.95, .98, .085), (.55, 1.82, .085), (-.28, 1.82, .085), (.55, .62, .07)): Pz((0, y, z), (2*w+.24, s_, s_), 0)
    g['plank'] += [tube([(-w-.12, -.78, .84), (w+.12, -.78, .84)], .062, 'plank', 10), tube([(-w-.12, .98, 1.08), (w+.12, .98, 1.08)], .085, 'plank', 10), box((0, -1.42, .44), (1.02, .30, .05), 'plank', .008, along=0)]+[P_((q*.42, -1.42, .21), (.05, .26, .42), .004) for q in (-1, 1)]
    for y, z in ((-.18, 1.12), (.02, 1.14), (.16, 1.14)): g['plank'] += [tube([(-w+.10, y, z), (w-.10, y, z)], .014, 'plank', 5), tube([(-w+.10, y, z-.30), (w-.10, y, z-.30)], .014, 'plank', 5)]+[tube([(q*.3, y, z), (q*.3, y, 1.82)], .006, 'plank', 4) for q in (-1, 1)]
    g['plank'] += [box((0, -.42, 1.02), (1.06, .05, .09), 'plank', .006, along=0), box((0, -.42, .84), (1.06, .05, .07), 'plank', .006, along=0)]+[tube([(q*.52, -.42, 1.02), (q*.52, -.38, 1.80)], .018, 'plank', 5) for q in (-1, 1)]
    for i in range(25): x = -.46+i*.92/24; g['ito'].append(tube([(x, .98, 1.16), (x, .10, 1.0+(i % 2)*.03), (x, -.42, .925)], .0042, 'ito', 3, .4, False))
    for i in range(7): x = -.45+i*.15; g['ito'].append(tube([(x, .55, 1.80), (x*1.05+random.gauss(0, .05), .50, 2.7), (x*1.3+random.gauss(0, .15), .4+random.gauss(0, .2), 3.6)], .004, 'ito', 3, .4, False))
    return g
def sheet_(P, w, q, m='tan', rep=1.0, n=1, ax=(1, 0, 0)):      # 布：P に沿った帯。q: 柄（0 麻の葉 1 鱗 2 鶴 3 生成り）
    ax = Vector(ax)*w/2; V, F, U = [], [], []; d = 0
    for i, p in enumerate(P): p = Vector(p); d += (p-Vector(P[i-1])).length if i else 0; V += [tuple(p-ax), tuple(p+ax)]; U.append(d)
    ox, oy = (q % 2)*.5, .5-(q//2)*.5; lf, lu = [], []; k = w
    for i in range(len(P)-1):
        t0 = (U[i]/k) % 1; t1 = t0+(U[i+1]-U[i])/k; t1 = min(t1, 1.); f = (2*i, 2*i+1, 2*i+3, 2*i+2); uv = [(ox+.006, oy+.006+t0*.488), (ox+.494, oy+.006+t0*.488), (ox+.494, oy+.006+t1*.488), (ox+.006, oy+.006+t1*.488)]; lf.append(f); lu.append(uv)
    nv = len(V); V = V+[(v[0], v[1]+.002, v[2]-.002) for v in V]; lf += [tuple(nv+k_ for k_ in f[::-1]) for f in lf]; lu += [uv[::-1] for uv in lu]
    me = bpy.data.meshes.new('s'); me.from_pydata(V, [], lf); ul = me.uv_layers.new(); ul.data.foreach_set('uv', np.array(lu, np.float32).ravel()); me.materials.append(M(m)); o = bpy.data.objects.new('s', me); bpy.context.collection.objects.link(o); return o
fall = lambda y0=-.80, z0=.905: [(0, -.40, .925), (0, -.60, .915), (0, y0, z0), (0, y0-.07, z0-.06), (0, y0-.085, z0-.16), (0, y0-.09, z0-.28), (0, y0-.10, z0-.42), (0, y0-.09, z0-.56), (0, y0-.13, z0-.68)]
for k, n_ in enumerate(('LoomA', 'LoomB', 'LoomC')): g = loom(); g['tan'] += [sheet_(fall(), .86, k if k < 2 else 3)] if k < 2 else [sheet_([(0, -.40, .925), (0, -.60, .915), (0, -.80, .905), (0, -.85, .86)], .86, 3)]; build(n_, g)
part('CraneCloth', 'tan', [sheet_(fall(), .87, 2)], 'CraneClothTan')      # 鶴の織り手の機に、現れる布
W, D, HH = 15.0, 14.6, 3.6; cx, cy = LOOM; g = walls(W, D, HH, 2.92, 1.0, {('E', 1), ('E', 2), ('E', 3), ('S', 2)}); g['shoji'] = []
for i in (1, 2, 3):      # 破れた障子から、外の白い光
    c = -D/2+D*(i+.5)/5; g['plank'] += boards(c-1.33, c+1.33, W/2, True, 0, .55, 0, .26, 'plank'); g['plank'] += [P_((W/2, c, .58), (.14, 2.7, .10)), P_((W/2, c, 2.6), (.16, 2.7, .12))]+[P_((W/2-.02, c-1.3+k*.26, 1.6), (.045, .03, 2.0)) for k in range(11)]+[P_((W/2-.02, c, .62+k*.24), (.045, 2.66, .028)) for k in range(9)]; g['plaster'].append(box((W/2, c, 3.1), (.08, 2.9, .95), 'plaster', 0, sc=2.4))
    for a in range(10):
        for b in range(8):
            if random.random() < .72: g['shoji'].append(box((W/2+.01, c-1.17+a*.26, .74+b*.24), (.006, .25, .23), 'shoji', 0, sc=1.1))
g['plank'] += [P_((q*1.2, -D/2, 1.1), (.18, .2, 2.2)) for q in (-1, 1)]+[P_((0, -D/2, 2.24), (2.6, .2, .18), 0, along=0)]; g['plaster'].append(box((0, -D/2, 2.95), (2.92, .08, 1.3), 'plaster', 0, sc=2.4)); g['plank'] += boards(-1.1, 1.1, -D/2+.03, False, 0, 2.15, 0, .27, 'plank')
build('LoomIn', {k: v for k, v in g.items() if v}); put('LoomIn', cx, cy, 0)
g = [log((-W/2, y, HH-.05), (W/2, y, HH), .20, -.08) for y in (-4.4, 0, 4.4)]+[log((x, -D/2, HH+.3), (x, D/2, HH+.3), .14) for x in (-4, 0, 4)]+[P_((q*W/4, y, HH+1.5), (math.hypot(W/2, 2.6), .09, .11), 0, (0, q*math.atan2(2.6, W/2), 0), 0) for q in (-1, 1) for y in np.arange(-D/2+.3, D/2, .85)]+[box((q*W/4, 0, HH+1.62), (math.hypot(W/2, 2.6)+.4, D+.3, .05), 'plank', 0, (0, q*math.atan2(2.6, W/2), 0), 1.6) for q in (-1, 1)]+[box((0, q*(D/2+.05), HH+1.3), (W, .05, 2.8), 'plank', 0) for q in (-1, 1)]
g += [P_((-W/2+.16, y, 1.75), (.05, 1.9, .10), .006) for y in (.8,)]+[tube([(-W/2+.18, y, 1.75), (-W/2+.36, y, 1.80)], .018, 'plank', 6) for y in (.1, .8, 1.5)]
g += [box((3.0, 1.2, .42), (1.7, .72, .05), 'plank', .012, along=0)]+[P_((3.0+a*.74, 1.2+b*.28, .2), (.08, .08, .40), .006) for a in (-1, 1) for b in (-1, 1)]+[box((3.0, 1.2, .14), (1.5, .05, .06), 'plank', 0, along=0)]; g += [box((q*(W/2+.02), 0, HH+.22), (.10, D, .6), 'plank', 0, sc=1.6) for q in (-1, 1)]; part('LoomBeam', 'plank', g); put('LoomBeam', cx, cy, 0)
g = [P_((6.3, 6.0, 1.7), (.09, .09, 3.6), .01, (.22, 0, 0)), P_((7.0, 6.0, 1.7), (.09, .09, 3.6), .01, (.22, 0, 0))]+[tube([(6.3, 6.36-i*.082, .3+i*.36), (7.0, 6.36-i*.082, .3+i*.36)], .035, 'plank', 6) for i in range(10)]+[P_((6.65, 6.2, 3.55), (1.3, 1.3, .10), .01)]; part('Hashigo', 'plank', g); put('Hashigo', cx, cy, 0); PT['ladder'] = (cx+6.2, cy+5.0)
part('Nega', 'sutra', [box((0, 0, .008), (.62, .30, .010), 'sutra', 0, (0, 0, 0), .7), tube([(-.33, -.15, .03), (-.33, .15, .03)], .026, 'sutra', 9, .5), tube([(.33, -.15, .03), (.33, .15, .03)], .022, 'sutra', 9, .5)]); put('Nega', cx+2.9, cy+1.15, .445, 6); put('Andon', cx+4.35, cy+1.7, 0, 20); PT.update(desk=(cx+3.0, cy+.35), andon=(cx+4.35, cy+1.7))
for k, (n_, y) in enumerate((('LoomA', 4.4), ('LoomB', .9), ('LoomC', -2.7))): put(n_, cx-4.3, cy+y, 0, 90); solid((cx-4.3, cy+y, 0, 90), (0, -.2, .8), (1.5, 2.7, 1.7)); PT[f'loom{k+1}'] = (cx-4.3+1.95, cy+y)
PT['cloth'] = (cx+.2, cy+3.4); PT['crane'] = (cx-4.3, cy-2.7, 0, 90)
ps = []      # 天井を渡る反物：麻の葉、鱗、鶴、麻の葉、鱗、鶴、麻の葉、鱗、そして切れ端
X = np.linspace(-6.9, 6.3, 9*12+1); zc = lambda x: 2.98-.16*abs(math.sin((x+6.9)/3.3*math.pi))-.02*math.sin(x*3); 
for i in range(9):
    P = [(x, 0, zc(x)) for x in X[i*12:i*12+13]]; q = (0, 1, 2)[i % 3] if i < 8 else 3
    if i == 8: P = P[:5]+[(P[4][0]+.10, 0, P[4][2]-.35), (P[4][0]+.13, .02, P[4][2]-.75)]
    o = sheet_(P, .95, q, ax=(0, .72, -.69)); ps.append(o)
part('Tanmono4', 'tan', ps, 'Tanmono4Tan'); put('Tanmono4', cx, cy+3.6, 0)
# 杼：三つの柄を彫った物
def hi():
    n = 15; R = [];
    for j in range(n): u = j/(n-1)*2-1; w = .043*(1-abs(u)**2.6)+.004; h_ = .030*(1-abs(u)**3)+.004; R.append([(u*.19, -w, 0), (u*.19, -w*.8, h_), (u*.19, -w*.52, h_), (u*.19, -w*.45, h_*(.35 if abs(u) < .62 else 1)), (u*.19, w*.45, h_*(.35 if abs(u) < .62 else 1)), (u*.19, w*.52, h_), (u*.19, w*.8, h_), (u*.19, w, 0), (u*.19, w*.6, -h_*.8), (u*.19, -w*.6, -h_*.8)])
    o = fix(sweep('h', R, M('torii'), smooth=False)); cube(o, .7); return o
part('Hi', 'torii', [hi()], 'HiTorii'); part('Hi', 'ito', [tube([(-.08, 0, .018), (.08, 0, .018)], .014, 'ito', 7, .3)], 'HiIto')
for i, y in enumerate((1.5, .8)): L.append(('Hi', round(cx-W/2+.30, 2), cy+y, 1.82, 0, 90, 1.3))
PT['peg'] = (cx-W/2+1.2, cy+.8); PT['peg3'] = (cx-W/2+.30, cy+.1, 1.82)
PT.update(hi1=(cx+5.9, cy-5.6, .47), hi2=(KURA[0]+8.8, 47, .20), hi3=(cx-6.2, cy-6.2, .30))      # 亀甲（棚）・鶴（蔵の籠）・波（床の籠）
put('Kago', cx-6.2, cy-6.2, 0, 0, 0, .8); part('Dai', 'plank', [box((0, 0, .42), (1.1, .5, .05), 'plank', .01, along=0)]+[P_((a*.46, b*.18, .2), (.06, .06, .4), .004) for a in (-1, 1) for b in (-1, 1)]); put('Dai', cx+5.9, cy-5.6, 0, 0)
cs = []; [drape(cs, (a, y, HH-.2), (a+4.2, y, HH-.2), random.uniform(.8, 1.4)) for y in (-4.4, 4.4) for a in (-7.4, 3.2)]; drape(cs, (-7.3, -7, 3.5), (-3.6, -7.2, 3.5), 1.8); drape(cs, (-7.3, -7.0, 3.4), (-7.3, -3.4, 3.4), 1.5); drape(cs, (7.3, 3.6, 3.4), (7.3, 7.2, 3.4), 1.6); WEBS('LoomWeb', cs); put('LoomWeb', cx, cy, 0)
yuka('LandLoom', cx, cy, W, D); room(cx, cy, W, D, HH); solid((cx, cy, 0, 0), (3., 1.2, .3), (1.8, .8, .5)); solid((cx, cy, 0, 0), (6.6, 6.2, 1.5), (1.3, 1.2, 3))
LIGHT += [(cx+6.2, cy-2.9, 1.7, 20, 1.5, 1), (cx+6.2, cy+2.4, 1.7, 20, 1.5, 1), (cx-2, cy-5, 2.6, 18, .7, 1)]; PT.update(loomIn=(cx, cy-5.9), loomHome=(cx, cy))
# 屋根裏：茅の裏が見える大きな小屋組。破れた屋根から光が落ち、奥に割れた大きな繭
W, D = 33.6, 38.0; cx, cy = ATTIC; Z0, Z1 = 2.4, 13.6; sl = math.atan2(Z1-Z0, W/2); LL = math.hypot(Z1-Z0, W/2); g = G_('plank', 'yuka', 'straw')
for y in np.linspace(-D/2, D/2, 6):
    for q in (-1, 1): g['plank'] += [log((q*W/2, y, .3), (0, y, Z1), .24), P_((q*10.6, y, 3.1), (.42, .42, 6.2), .03)]; g['straw'].append(lathe([(z+dz, .31+.02*(i % 2)) for z in (5.4,) for i, dz in enumerate(np.linspace(0, .5, 9))], 10, 'straw', .4, (q*10.6, y)))
    g['plank'] += [log((-11.6, y, 5.9), (11.6, y, 5.9), .26, -.15), log((-5.6, y, 9.6), (5.6, y, 9.6), .19), P_((0, y, 9.8), (.26, .26, 7.4), .02)]+[log((q*10.6, y, 4.2), (q*7.4, y, 5.8), .12) for q in (-1, 1)]
g['plank'] += [log((q*10.6, -D/2, 6.3), (q*10.6, D/2, 6.3), .22) for q in (-1, 1)]+[log((0, -D/2, Z1-.2), (0, D/2, Z1-.2), .22)]+[log((q*W/2*(1-t), -D/2, .3+(Z1-.3)*t+.1), (q*W/2*(1-t), D/2, .3+(Z1-.3)*t+.1), .085) for q in (-1, 1) for t in (.16, .32, .5, .66, .82)]
build('Attic', {k: v for k, v in g.items() if v}); put('Attic', cx, cy, 0)
hole = lambda q, y, t: q > 0 and math.hypot((y-3.0)/3.6, (t-.62)/.14)+.12*math.sin(y*3)+.12*math.sin(t*40) < 1      # 屋根の穴
ps = []; n, k_ = 40, 26
for q in (-1, 1):
    V = [(q*(W/2+.3)*(1-j/k_)+random.gauss(0, .03), -D/2-.2+(D+.4)*i/n, .35+(Z1+.05)*(j/k_)+random.gauss(0, .04)) for j in range(k_+1) for i in range(n+1)]; F = []
    for j in range(k_):
        for i in range(n):
            if hole(q, -D/2+D*(i+.5)/n, (j+.5)/k_): continue
            f = (j*(n+1)+i, j*(n+1)+i+1, (j+1)*(n+1)+i+1, (j+1)*(n+1)+i); F.append(f if q < 0 else f[::-1])
    o = mesh('r', V, F, mat=M('kaya')); o.data.uv_layers.new(); e = o.data.uv_layers.active.data
    for p in o.data.polygons:
        for li in p.loop_indices: v = o.data.loops[li].vertex_index; e[li].uv = (V[v][1]/2.4, (v//(n+1))/k_*LL/2.4)
    ps.append(o)
part('AtticRoof', 'kaya', ps+[tube([(W/2*(1-.62)+random.gauss(0, 1.3), 3+random.uniform(-3.4, 3.4), .35+Z1*.62+random.uniform(.6, 1.6)), (W/2*(1-.62)+random.gauss(0, 1.0), 3+random.uniform(-3, 3), .35+Z1*.62-random.uniform(.2, 1.2))], .03, 'kaya', 4) for _ in range(26)]); put('AtticRoof', cx, cy, 0)
g = G_('yuka', 'plaster', 'plank'); n_ = 28
for q in (-1, 1): g['plank'] += [box((-W/2+(i+.5)*W/n_, q*D/2, (.3+(Z1-.3)*(1-abs(-W/2+(i+.5)*W/n_)/(W/2)))/2), (W/n_*.97, .06, .3+(Z1-.3)*(1-abs(-W/2+(i+.5)*W/n_)/(W/2))), 'plank', 0, sc=1.6) for i in range(n_)]
build('AtticF', {k: v for k, v in g.items() if v}); put('AtticF', cx, cy, 0)
yuka('LandAttic', cx, cy, W+1, D)
part('AtticEave', 'plank', [box((q*(W/2-.12), -D/2+(i+.5)*D/14, .34), (.10, D/14*.98, .9), 'plank', 0, (0, 0, random.gauss(0, .01)), 1.6) for q in (-1, 1) for i in range(14)]); put('AtticEave', cx, cy, 0)
# 割れた繭（人が一人、入れるほどの）
def cocoon():
    V, F = [], []; n, m = 66, 40; g = np.random.default_rng(3); th = lambda a: a
    for sh in (0, 1):
        for j in range(m+1):
            u = -1+2*j/m; r_ = math.sqrt(max(0, 1-u*u))**.86*(1.05 if sh == 0 else .93)*(1-.10*math.exp(-(u/.25)**2))
            for i in range(n): a = i/n*6.2832; V.append((u*1.95*(1 if sh == 0 else .95), r_*math.cos(a)*(1+.02*math.sin(a*7+u*9)), .92+r_*.95*math.sin(a)*(1+.02*math.sin(a*5-u*7))))
    def gone(i, j): a = (i+.5)/n*360; u = -1+2*(j+.5)/m; return math.hypot((a-138)/46, (u-.12)/.50)+.10*math.sin(a*.21)+.09*math.sin(u*17+a*.1)+.10*math.sin(a*1.9+u*41) < 1
    for sh in (0, 1):
        for j in range(m):
            for i in range(n):
                if gone(i, j): continue
                b = sh*(m+1)*n; f = (b+j*n+i, b+j*n+(i+1) % n, b+(j+1)*n+(i+1) % n, b+(j+1)*n+i); F.append(f if sh else f[::-1])
    E = {}      # 裂け目のふちを、階段にならないよう、なめらかに均す
    for f in F:
        for a, b in zip(f, f[1:]+f[:1]): k = (min(a, b), max(a, b)); E[k] = E.get(k, 0)+1
    N = {}
    for (a, b), c in E.items():
        if c == 1: N.setdefault(a, []).append(b); N.setdefault(b, []).append(a)
    V = [Vector(v) for v in V]
    for _ in range(7):
        P = [v.copy() for v in V]
        for a, l in N.items(): V[a] = P[a]*.35+sum((P[b] for b in l), Vector())/len(l)*.65
    o = mesh('c', V, F, mat=M('ito')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x/1.3+.3*c.z, math.atan2(c.y, c.z-.92)/2.1)); ps = [o]
    for _ in range(26): a = g.uniform(0, 6.283); u = g.uniform(-1, 1); p = Vector((u*1.9, .9*math.cos(a), max(.1, .92+.8*math.sin(a)))); d = Vector((g.normal(0, 1.5), math.cos(a)*g.uniform(1, 2.2), 0)); ps.append(tube([p, p+d*.5+Vector((0, 0, -.1-p.z*.5)), Vector((p.x+d.x, p.y+d.y, .02))], [.03, .018, .01], 'ito', 4, .5))
    return ps
part('Cocoon', 'ito', cocoon(), 'CocoonIto'); put('Cocoon', cx+.6, cy+14.8, 0, 18, 0, 1.45); solid((cx+.6, cy+14.8, 0, 18), (0, 0, .9), (5.2, 2.7, 2.2))
# 吊られた木の人形（小さな飾り）
def doll(seed):
    g = G_('plank', 'ito'); r = random.Random(seed); Pt = lambda a, b, r0, r1: g['plank'].append(tube([a, b], [r0, r1], 'plank', 7, .5)); sw = lambda: r.gauss(0, .035)
    g['plank'] += [lathe(((.40, .012), (.42, .045), (.47, .056), (.52, .045), (.545, .012)), 9, 'plank', .5), lathe(((.12, .05), (.16, .062), (.27, .058), (.36, .072), (.385, .03)), 9, 'plank', .5), lathe(((.38, .02), (.41, .02)), 7, 'plank', .5)]
    for q in (-1, 1): a = (q*.085, 0, .35); b = (q*.11+sw(), sw(), .22); c = (q*.115+sw(), -.03+sw(), .09); Pt(a, b, .020, .017); Pt(b, c, .016, .013); h_ = (q*.035, 0, .13); k = (q*.045+sw(), -.02+sw(), -.03); f = (q*.045+sw(), sw(), -.18); Pt(h_, k, .026, .021); Pt(k, f, .019, .015); g['plank'].append(box((f[0], f[1]-.02, f[2]-.012), (.03, .075, .024), 'plank', .004)); g['ito'].append(tube([c, (q*.05, 0, 1.2)], .004, 'ito', 3, .3))
    g['ito'].append(tube([(0, 0, .54), (0, 0, 3.0)], .005, 'ito', 3, .3)); return g
for i in range(3): build(f'Deku{"ABC"[i]}', doll(i+3))
for i in range(30):
    y = random.choice(np.linspace(-D/2, D/2, 6)[1:-1]); x = random.uniform(-9.5, 9.5); z = random.uniform(3.4, 4.4)
    if math.hypot(x, y) > 5: put(f'Deku{"ABC"[i % 3]}', cx+x, cy+y+random.gauss(0, .1), z-.0, random.uniform(0, 360), 0, random.uniform(1., 1.5))
cs = []
for y in np.linspace(-D/2, D/2, 6):
    for a, b in ((-15.0, -10.7), (-10.4, -5.6), (5.4, 10.4), (10.7, 15.0)): drape(cs, (a, y, 5.8 if abs(a) < 11 and abs(b) < 11 else 4.6), (b, y, 5.8 if abs(a) < 11 and abs(b) < 11 else 4.6), random.uniform(2.0, 3.6), push=(random.gauss(0, .3), random.gauss(0, .5)))
    drape(cs, (-5, y, 9.5), (0, y, 9.5), 2.6); drape(cs, (0, y, 9.5), (5, y, 9.5), 2.6)
for q in (-1, 1):
    for a in (-18, -13.4, -9.4, -4.6, .4, 5.0, 9.4, 13.8): drape(cs, (q*10.6, a, 6.2), (q*10.6, a+4.4, 6.2), random.uniform(3.0, 5.2), push=(q*random.uniform(.3, 1.4), 0))
for a, b in ((-9, -4), (-4.4, 1), (2, 7), (6, 11)): drape(cs, (a, D/2-1.6, 5.6), (b, D/2-1.5, 5.6), 4.4)
WEBS('AtticWeb', cs); put('AtticWeb', cx, cy, 0)
for q in (-1, 1): [solid((cx+q*10.6, cy+y, 0, 0), (0, 0, 2), (.6, .6, 4)) for y in np.linspace(-D/2, D/2, 6)]
put('LoomC', cx-7.6, cy+14.6, 0, 150); solid((cx-7.6, cy+14.6, 0, 150), (0, 0, .8), (1.5, 2.4, 1.7)); put('CraneCloth', cx-7.6, cy+14.6, 0, 150)
for x, y, a, n_ in ((-12.6, -6, 0, 'Zaru'), (12.4, 5, 60, 'ZaruB'), (-12.8, 8, -60, 'ZaruB'), (8.4, 15.6, 0, 'Zaru')): put(n_, cx+x, cy+y, .02, a)
solid((cx, cy, 0, 0), (0, 0, -1), (W+2, D+2, 2), 'Floor'); [solid((cx, cy, 0, 0), (0, q*(D/2+.1), 6), (W, .5, 12), 'House') for q in (-1, 1)]; [solid((cx, cy, 0, 0), (q*(W/2-.9), 0, 1.5), (.5, D, 4), 'House') for q in (-1, 1)]
LIGHT += [(cx+5.4, cy+3, 7.6, 46, 2.4, 1), (cx+3.6, cy+3, 2.4, 24, 1.2, 1), (cx-9, cy-9, 4, 26, .7, 1), (cx+9, cy-10, 4, 26, .7, 1), (cx-7, cy+13, 3.4, 24, .8, 1)]; PT.update(attic=(cx, cy), atticIn=(cx, cy-13.4), sew=(cx-6.4, cy+12.6))
# 外の床：崖の下へは落とさない（道の外は Stage.keep が戻す）
for k in range(len(H)-1):
    (a, za), (b, zb_) = H[k], H[k+1]; b = min(b, 0); a = max(a, -198)
    if b <= a: continue
    q = math.hypot(b-a, zb_-za); SOLID.append((0, round((a+b)/2, 2), round((za+zb_)/2-1.0/math.cos(math.atan2(zb_-za, b-a)), 3), 0, round(math.degrees(math.atan2(zb_-za, b-a)), 3), 60, round(q+.05, 3), 2., 'Floor'))
for x, y, a in ((3.2, -164, 200), (-3.0, -127.0, 20)): put('Jizo', x, y, hy(y), a); solid((x, y, hy(y), a), (0, 0, .6), (.6, .6, 1.2))
PT['jizo'] = (3.2, -164); PT['start'] = (0, -166)
for _ in range(90):
    X, Y = random.uniform(-32, 32), random.choice((random.uniform(-186, -121), random.uniform(-88, -44))); d = sd(X, Y)
    if d > .7 and not (abs(X) < 11 and -69 < Y < -54): put(random.choice(('Boulder', 'Slab')), X, Y, land(X, Y)-.08, random.uniform(0, 360), random.gauss(0, 6), random.uniform(.4, 1.0))
cs = [((random.gauss(0, .30), random.gauss(0, .30), -.08), Vector((math.cos(a), math.sin(a), 0))*.5, Vector((random.gauss(0, .1), random.gauss(0, .1), random.uniform(.45, .8))), random.randrange(4)) for a in np.arange(7)*.9]; part('Kusa', 'ashi', [cards(cs, 'ashi', 4, 1)])
n_ = 0
while n_ < 330:
    X, Y = random.uniform(-30, 30), random.choice((random.uniform(-186, -118), random.uniform(-92, -48))); d = sd(X, Y)
    if d < .3 or d > 16 or random.random() < d/18 or (abs(X) < 11.4 and -70 < Y < -54) or min(Y-rim_s(X), rim_n(X)-Y) > -.4: continue
    n_ += 1; put('Kusa', X, Y, land(X, Y)-.03, random.uniform(0, 360), random.gauss(0, 5), random.uniform(.7, 1.5))
part('Ochiba4', 'kuwaba', [cards([((random.uniform(-1.3, 1.3), random.uniform(-1.3, 1.3), .02+.02*random.random()), Vector((math.cos(a), math.sin(a), random.uniform(-.1, .1)))*.26, Vector((-math.sin(a), math.cos(a), random.uniform(0, .25)))*.26, 3+random.randrange(3)) for a in np.random.default_rng(2).uniform(0, 6.283, 26)], 'kuwaba', 3, 2)])
for _ in range(120):
    X, Y = random.uniform(-16, 16), random.choice((random.uniform(-172, -122), random.uniform(-88, -68)))
    if sd(X, Y) < 4: put('Ochiba4', X, Y, land(X, Y)+.01, random.uniform(0, 360), 0, random.uniform(.8, 1.4))
VIEWS = dict(a=((2.6, -171, 3.7), (-1.0, -146, 2.6), 22, (.2, -163, 1.6)), field=((5, -150, 3.4), (-6, -138, 1.2), 22, (0, -145, 1.5)), web=((3.2, -126.4, 2.6), (-1, -104, -.6), 22, (1, -121.4, 0)), webside=((-15, -121, 3.2), (3, -100, -1.2), 22, (-8.6, -118, 0)), house=((3.4, -92, 2.4), (-.6, -66, 3.4), 20, (.4, -86, 0)), yard=((-6, -76, 1.8), (1.4, -67, 1.4), 22, (-.6, -71.4, 0)),
             kura=((3.6, 24.8, 2.6), (-1.6, 46, 2.0), 20, (.6, 29, 0)), kura2=((-9.6, 41, 1.6), (-12.6, 47, 1.2), 24, (-10.8, 44, 0)), loom=((5.6, 76.0, 2.0), (-3.6, 85.0, 1.4), 20, (1.6, 79.4, 0)), desk=((1.4, 81.2, 1.5), (3.4, 83.6, .5), 24, (0, 0, -300)), peg=((-4.4, 79.6, 1.9), (-7.4, 83.6, 1.5), 22, (-6.2, 82.6, 0)), attic=((3, 134.6, 2.4), (-1.0, 156, 3.4), 18, (.6, 139, 0)), attic2=((-4, 158, 2.0), (1.4, 165.4, .8), 22, (-2.4, 160.6, 0)))
