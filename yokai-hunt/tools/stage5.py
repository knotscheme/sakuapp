# 五章　灯籠の花街。大門 → 大通り → 揚屋。揚屋の中（大広間・座敷・鏡の間）と雪の中庭は、離れた所に作って暗転でつなぐ
H = [(-240, 0), (200, 0)]
ST, HALL, ROOM, MIRR, GARD = (-206, -130), (0, -66), (0, -14), (0, 28), (0, 104)
CLEAR = [(0, -174, 6.6), (0, -146, 6.8), (0, -66, 7.4), (0, -80, 7.4), (0, -52, 7.4), (0, -14, 4.2), (0, 104, 15.6), (6, 104, 12), (-6, 104, 12)]
CORR = [(0, -201, 0, -131, 5.4), (0, -87, 0, -45, 7.0), (0, -17, 0, -11, 3.8), (0, 15.5, 0, 40, 3.6), (0, 85, 0, 104, 3)]
land = lambda x, y: 0.
def mk(n, f):
    if need(n): save(n, *f())
g5 = np.random.default_rng(55); A5 = lambda *q: np.array(q, np.float32); nz5 = lambda s, n=S: (lambda a: a/a.std())(cv2.GaussianBlur(np.pad(g5.normal(0, 1, (n, n)).astype(np.float32), 200, mode='wrap'), (0, 0), s)[200:-200, 200:-200])[..., None]
raw5 = lambda n: cv2.imread(f'{RAW}/{n}.jpg').astype(np.float32)
def t_tatami5():      # 二畳で一枚。濃い緑の縁つき
    im = cv2.imread(f'{OUT}/tatamiw_color.jpg').astype(np.float32); im = cv2.resize(im, (S, S))*A5(.80, .92, .98)*(1+.05*nz5(60)); h_ = S//2; w = 17
    im[h_:] = np.clip(im[h_:]*.95, 0, 255)
    for y in (0, h_-w, h_, S-w): im[y:y+w] = A5(38, 46, 34)*(1+.10*nz5(2)[y:y+w])
    im[:, :3] *= .5; im[:, -3:] *= .5; return im, .95, 4
def t_goten():      # 格天井：金地に、丸い花の紋。2×2
    q = S//2; k = np.zeros((S, S, 3), np.float32); kn = cv2.resize(raw5('tex_kin'), (q, q)); u, v = np.meshgrid(np.linspace(-1, 1, q), np.linspace(-1, 1, q)); r = np.hypot(u, v); a = np.arctan2(v, u)
    for i in range(4):
        n = (5, 6, 8, 5)[i]; pt = .30+.13*np.abs(np.cos(a*n/2)); fl = (r < pt)*1.; ed = np.exp(-((r-pt)/.018)**2); rg = np.exp(-((r-.62)/.022)**2)+np.exp(-((r-.70)/.012)**2); lf = np.clip(1-np.abs(r-.53)/.07, 0, 1)*(np.cos(a*n*2) > .1); co = np.clip(1-np.abs(np.abs(u)+np.abs(v)-1.62)/.05, 0, 1); d = np.clip(fl*.45+ed+rg+lf*.7+co+np.exp(-((r-.10)/.03)**2), 0, 1)[..., None]
        c = kn*A5(.62, .66, .70)*(1-d*.72)+A5(26, 38, 52)*d*.72; c *= np.clip(1.12-.35*np.maximum(np.abs(u), np.abs(v))**4, 0, 2)[..., None]; k[(i//2)*q:(i//2+1)*q, (i % 2)*q:(i % 2+1)*q] = c
    return k*(1+.07*nz5(30))*.86, .7, 4
def unw(im, P, w, h): return cv2.warpPerspective(im, cv2.getPerspectiveTransform(np.float32(P), np.float32([(0, 0), (w, 0), (w, h), (0, h)])), (w, h), flags=cv2.INTER_CUBIC)
def t_byobu():      # 六曲の屏風：部品の絵の松を、一扇ずつ正面へ起こす。下半分は、大広間の絵の鶴
    a = raw5('ch5_props'); X = (677, 727, 768, 814, 862, 907, 953); T_ = (62, 71, 58, 71, 58, 71, 62); B_ = (262, 253, 267, 253, 267, 253, 268); w = S//6; o = [unw(a, [(X[i]+1.5, T_[i]+5), (X[i+1]-1.5, T_[i+1]+5), (X[i+1]-1.5, B_[i+1]-6), (X[i]+1.5, B_[i]-6)], w+1, S//2) for i in range(6)]; up = np.hstack(o)[:, :S]
    up = cv2.copyMakeBorder(up, 0, 0, 0, S-up.shape[1], cv2.BORDER_REPLICATE); up = up+(up-cv2.GaussianBlur(up, (0, 0), 3))*.9; kn = cv2.resize(raw5('tex_kin'), (S, S//2)); b = raw5('ch5_hall'); lo = kn*A5(.62, .74, .84)
    for x0, P_5, fl, ww in ((0, [(236, 312), (318, 320), (318, 488), (236, 506)], 0, 2*w), (2*w, [(4, 284), (116, 300), (116, 552), (4, 578)], 0, 2*w), (4*w, [(236, 312), (318, 320), (318, 488), (236, 506)], 1, 2*w)):
        cr = unw(b, P_5, ww, S//2); cr = cr[:, ::-1] if fl else cr; lo[:, x0:x0+ww] = cr*A5(1.0, 1.02, 1.04)
    for i in range(1, 6): lo[:, i*w-2:i*w+2] *= .55; up[:, i*w-2:i*w+2] *= .6
    im = np.vstack([up*A5(.80, .86, .88), lo]); return im*(1+.03*nz5(3)), .62, 2
def t_wadachi():      # 畳を裂いた轍。二筋、奥から手前へ
    a = np.zeros((S, S), np.float32); c = np.zeros((S, S, 3), np.float32)+A5(28, 38, 48)
    for bx in (.30, .68):
        for k in range(1500):
            t = g5.uniform(0, 1)**1.1; w = .055*(1-.5*t)*(1 if g5.random() < .8 else 1.9); x = (bx+.05*math.sin(t*5+bx*9)+g5.normal(0, w))*S; y = t*S*.97; L_ = g5.uniform(14, 70)*(1-.5*t); an = g5.normal(math.pi/2, .32); p = (int(x), int(y)); e = (int(x+math.cos(an)*L_), int(y+math.sin(an)*L_)); v = g5.uniform(.4, 1.9)
            if g5.random() < max(0, (t-.55)*1.7): continue
            cv2.line(a, p, e, float(g5.uniform(.5, 1)), int(g5.integers(2, 6)), cv2.LINE_AA); cv2.line(c, p, e, tuple(map(float, A5(34, 48, 62)*v)), int(g5.integers(1, 4)), cv2.LINE_AA)
    a[:4] = a[-4:] = 0; a[:, :4] = a[:, -4:] = 0; return c, .97, 6, np.clip(a, 0, 1)*255
def t_tsubaki():      # 椿の枝先。2×2。照りのある葉、赤い花、葉に載る雪
    im = np.zeros((S*2, S*2, 3), np.float32)+A5(32, 48, 34); al = np.zeros((S*2, S*2), np.float32)
    def leaf(c, an, L_, col, snow):
        t = np.linspace(0, 1, 16); w = np.sin(np.pi*t**.8)*.24; ca, sa = math.cos(an), math.sin(an); R = lambda u, v: (int(c[0]+(u*ca-v*sa)*L_), int(c[1]+(u*sa+v*ca)*L_)); P = np.array([R(a, b) for a, b in zip(t, w)]+[R(a, -b) for a, b in zip(t[::-1], w[::-1])], np.int32)
        cv2.fillPoly(im, [P], tuple(map(float, col)), cv2.LINE_AA); cv2.fillPoly(al, [P], 1., cv2.LINE_AA); cv2.fillPoly(im, [np.array([R(a, b) for a, b in zip(t, w)]+[R(1, 0), R(0, 0)], np.int32)], tuple(map(float, col*1.28)), cv2.LINE_AA); cv2.line(im, R(.02, 0), R(.96, 0), tuple(map(float, col*1.7)), 3, cv2.LINE_AA)
        if snow: cv2.fillPoly(im, [np.array([R(a, b*.86*(1 if i % 2 else .62)) for i, (a, b) in enumerate(zip(t[2:14], w[2:14]))]+[R(a, -b*.5) for a, b in zip(t[13:1:-1], w[13:1:-1])], np.int32)], (226., 218., 208.), cv2.LINE_AA)
    def flower(c, r):
        for i in range(6): a_ = i*1.047+g5.uniform(0, .2); p = (int(c[0]+r*.50*math.cos(a_)), int(c[1]+r*.50*math.sin(a_))); cv2.circle(im, p, int(r*.60), tuple(map(float, A5(40, 30, 150)*g5.uniform(.8, 1.0))), -1, cv2.LINE_AA); cv2.circle(al, p, int(r*.60), 1., -1, cv2.LINE_AA); cv2.ellipse(im, p, (int(r*.44), int(r*.30)), math.degrees(a_)+90, 0, 360, tuple(map(float, A5(66, 52, 204)*g5.uniform(.86, 1.05))), -1, cv2.LINE_AA)
        cv2.circle(im, tuple(map(int, c)), int(r*.36), (44., 34., 140.), -1, cv2.LINE_AA)
        for i in range(26): a_ = i*.2417; d = r*.27*g5.uniform(.75, 1.05); e = (int(c[0]+d*math.cos(a_)), int(c[1]+d*math.sin(a_))); cv2.line(im, tuple(map(int, c)), e, (150., 206., 226.), 3, cv2.LINE_AA); cv2.circle(im, e, max(3, int(r*.05)), (70., 196., 244.), -1, cv2.LINE_AA)
    for q in range(4):
        ox, oy = (q % 2)*S, (q//2)*S; C = [(ox+S/2+np.clip(g5.normal(0, S*.18), -S*.28, S*.28), oy+S*g5.uniform(.20, .78)) for _ in range(18)]
        for c in C:
            cv2.line(im, (ox+S//2, oy+S-12), tuple(map(int, c)), (44., 60., 80.), 9, cv2.LINE_AA); cv2.line(al, (ox+S//2, oy+S-12), tuple(map(int, c)), 1., 9, cv2.LINE_AA)
        for _ in range(170): c = C[g5.integers(18)]; an = g5.uniform(0, 6.283); d = g5.uniform(0, 70); p = (np.clip(c[0]+d*math.cos(an), ox+190, ox+S-190), np.clip(c[1]+d*math.sin(an), oy+190, oy+S-190)); leaf(p, an+g5.normal(0, .5), g5.uniform(110, 176), A5(40, 66, 38)*g5.uniform(.6, 1.35), g5.random() < .30)
        for _ in range((3, 2, 4, 1)[q]): flower((ox+g5.uniform(260, S-260), oy+g5.uniform(260, S-260)), g5.uniform(66, 88))
    return cv2.resize(im, (S, S), interpolation=cv2.INTER_AREA), .75, 3, cv2.resize(al, (S, S), interpolation=cv2.INTER_AREA)*255
def t_kagami():      # 鏡に映る物。左：部屋の赤い打掛と灯り。右：雪の庭
    a = raw5('ch5_mirror'); b = raw5('ch5_garden'); l = cv2.resize(a[210:560, 190:490][:, ::-1], (S//2, S)); l = cv2.GaussianBlur(l, (0, 0), 3)*A5(.50, .46, .48); r = cv2.resize(b[215:560, 690:1000], (S//2, S)); r = cv2.GaussianBlur(r, (0, 0), 1.2); gy = r.mean(2, keepdims=True); r = (gy*.55+r*.45)*A5(1.7, 1.36, 1.12)+A5(44, 26, 14)
    for _ in range(420): x, y = g5.integers(0, S//2), g5.integers(0, S); cv2.circle(r, (int(x), int(y)), int(g5.integers(1, 5)), (250., 244., 236.), -1, cv2.LINE_AA)
    im = np.hstack([l, r]); X = np.linspace(-1, 1, S)[None, :, None]; return im+18*np.clip(1-np.abs(X+np.linspace(-.8, .8, S)[:, None, None])*3, 0, 1), .35, .5
def t_kage():      # 障子に映る、座った客の影。4人。頭・肩・膝の形と、手の様子がちがう
    al = np.zeros((S, S*2), np.float32)
    for i in range(4):
        o = i*S//2; cx = o+S//4; m = np.zeros((S, S*2), np.float32); E = lambda x, y, a, b, t=0: cv2.ellipse(m, (int(cx+x), int(y)), (int(a), int(b)), t, 0, 360, 1., -1, cv2.LINE_AA)
        P = lambda *q: cv2.fillPoly(m, [np.array([(int(cx+x), int(y)) for x, y in q], np.int32)], 1., cv2.LINE_AA); E(0, 426, 34, 84)
        P((-17, 480), (17, 480), (22, 545), (62, 568), (84, 610), (98, 740), (104, 850), (138, 930), (146, 1023), (-146, 1023), (-138, 930), (-104, 850), (-98, 740), (-84, 610), (-62, 568), (-22, 545)); E(0, 975, 148, 62)
        if i == 0: E(3, 326, 11, 30); E(0, 392, 37, 58)                                              # 髷
        if i == 1: E(0, 356, 44, 46); E(-32, 424, 15, 46); E(32, 424, 15, 46); P((-66, 346), (66, 330), (67, 340), (-65, 360))      # 結い髪と簪
        if i == 2: E(0, 400, 38, 62); P((58, 590), (108, 700), (122, 690), (104, 540), (88, 530), (84, 600)); E(94, 510, 17, 20)      # 盃を上げる手
        if i == 3: E(3, 398, 40, 62); P((-66, 610), (-112, 720), (-100, 770), (-56, 720)); E(-112, 690, 26, 78, 14)     # 扇
        al = np.maximum(al, m)
    al = cv2.GaussianBlur(al, (0, 0), 7); al[:3] = 0; return np.zeros((S, S, 3), np.float32)+A5(30, 40, 56), .95, 0, cv2.resize(al, (S, S), interpolation=cv2.INTER_AREA)*250
def t_yuki():      # 踏まれていない雪
    a = tile(raw5('tex_yuki')); return a*A5(.84, .80, .76), .97, 5
mk('ishi', lambda: (tile(raw5('tex_ishidatami'))*A5(.62, .66, .74), .93, 9)); mk('shu', lambda: (tile(raw5('tex_shu'))*A5(.66, .62, .74), .72, 3)); mk('yuki', t_yuki); mk('yami', lambda: (np.zeros((S, S, 3), np.float32)+A5(8, 6, 6)+nz5(6), 1., 0)); mk('kin', lambda: (tile(raw5('tex_kin'))*A5(.62, .70, .74), .6, 3)); mk('kurot', lambda: (tile(raw5('tex_yuka'))*A5(.36, .36, .40), .42, 3)); mk('akatsuchi', lambda: (sat(T('plaster') if os.path.exists(f'{RAW}/tex_plaster.jpg') else tile(raw5('tex_fusuma')), .3)*A5(.25, .33, .80), .95, 3))
for n_, f_ in (('tatami5', t_tatami5), ('goten', t_goten), ('byobu', t_byobu), ('wadachi', t_wadachi), ('tsubaki', t_tsubaki), ('kagami', t_kagami), ('kage', t_kage)): mk(n_, f_)
if os.environ.get('TEXONLY'): raise SystemExit
for n_, c_, e_ in (('glowr', (1, .13, .04, 1), 2.2), ('glow', (1, .55, .24, 1), 1.7)):
    m = bpy.data.materials.new(n_); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Emission Color'].default_value = c_; b.inputs['Emission Strength'].default_value = e_; b.inputs['Base Color'].default_value = c_; mats[n_] = m
# ---------------- 部品の道具
bx = lambda c, s_, m='shu', b=0, rot=(0, 0, 0), sc=1.4, al=2: box(c, s_, m, b, rot, sc, al)
GG = lambda: {k: [] for k in ('shu', 'plank', 'plaster', 'shoji', 'kawara', 'glow', 'glowr', 'kin', 'stone', 'yuki', 'iron')}
bl = lambda n, g: build(n, {k: v for k, v in g.items() if v})
def lamp5(g, x, y, z, s=1., red=True):      # 提灯：骨のある丸い紙、黒い口輪、釣り手
    pr = [(-.60, .10), (-.55, .19), (-.44, .255), (-.30, .272), (-.16, .255), (-.05, .19), (0, .10)]; g['glowr' if red else 'glow'].append(lathe([(z+a*s, r*s) for a, r in pr], 12, 'glowr' if red else 'glow', 1., (x, y)))
    g['plank'] += [lathe([(z+a*s, r*s), (z+b*s, r*s)], 10, 'plank', .6, (x, y), False) for a, b, r in ((-.655, -.59, .115), (-.01, .055, .115))]+[bx((x, y, z+.13*s), (.012, .012, .18*s), 'plank')]
    g['plank'] += [lathe([(z+a*s, .001+R_*s), (z+(a+.012)*s, .006+R_*s)], 12, 'plank', .8, (x, y), False) for a, R_ in ((-.50, .232), (-.37, .270), (-.23, .270), (-.10, .230))] if s > .9 else []
def row(g, x0, x1, y, z, step=.92, s=1., yel=4, seed=0):
    n = max(1, round((x1-x0)/step)); [lamp5(g, x0+(x1-x0)*(i+.5)/n, y, z, s, (i+seed) % yel != yel-1) for i in range(n)]; g['plank'].append(tube([(x0, y, z+.22*s), (x1, y, z+.22*s)], .012, 'plank', 4))
def grid(g, c, w, h, nx, ny, t=.032, m='plank', dep=.045, side=False, fr=.07):      # 桟の組
    x, y, z = c; at = (lambda u, v: (x, y+u, v)) if side else (lambda u, v: (x+u, y, v)); sz = (lambda a, b: (dep, a, b)) if side else (lambda a, b: (a, dep, b))
    g[m] += [bx(at(-w/2+w*i/nx, z), sz(t if 0 < i < nx else fr, h), m) for i in range(nx+1)]+[bx(at(0, z-h/2+h*j/ny), sz(w, t*.8 if 0 < j < ny else fr), m) for j in range(ny+1)]
def pent(g, W, y0, y1, z0, z1, m='kawara', snow=False, ribs=True):      # 片流れの瓦屋根。y0 が軒先
    d = math.hypot(y1-y0, z1-z0); a = math.atan2(z1-z0, y1-y0); c = (0, (y0+y1)/2, (z0+z1)/2); g[m].append(bx(c, (W, d, .11), m, 0, (a, 0, 0), 2.4)); g['shu'].append(bx((0, c[1], c[2]-.10), (W, d-.1, .05), 'shu', 0, (a, 0, 0)))
    if ribs:
        n = round(W/.36)
        for i in range(n): x = -W/2+W*(i+.5)/n; g[m].append(tube([(x, y0-.02, z0+.07), (x, y1, z1+.07)], .062, m, 5, 1.2))
        g[m].append(tube([(-W/2, y0, z0-.01), (W/2, y0, z0-.01)], .075, m, 6, 1.2))
    if snow:
        n = 40; V, F = [], []; f = lambda i, t: t*(1-.10)+(.04+.05*math.sin(i*.9)+.03*math.sin(i*2.3) if t == 0 else 0)
        for j in range(6):
            for i in range(n+1): t = j/5; q = max(.0, f(i, t)); h_ = .19*math.sin(min(1, t*3+.12)*math.pi/2)*(1 if j < 5 else .7)+.02*math.sin(i*1.3+j); V.append((-W/2+W*i/n, y0+(y1-y0)*q, z0+(z1-z0)*q+.05+h_*(1 if j else .2)))
        F = [(j*(n+1)+i, j*(n+1)+i+1, (j+1)*(n+1)+i+1, (j+1)*(n+1)+i) for j in range(5) for i in range(n)]; o = mesh('y', V, F, mat=M('yuki')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x/2.6, c.y/2.6)); g['yuki'].append(o)
    n = round(W/.62); g['shu'] += [bx((-W/2+W*(i+.5)/n, c[1]+.02, c[2]-.17), (.085, d-.12, .10), 'shu', 0, (a, 0, 0)) for i in range(n)]
def rail(g, x0, x1, y, z, h_=.86, m='shu', step=1.0, side=False, snow=False):      # 高欄
    ln = x1-x0; c = (x0+x1)/2; at = (lambda u, v: (y, u, v)) if side else (lambda u, v: (u, y, v)); sz = (lambda a, b, d_: (d_, a, b)) if side else (lambda a, b, d_: (a, d_, b)); n = max(1, round(ln/step))
    g[m] += [bx(at(c, z+q), sz(ln, t, w_), m, 0, al=2) for q, t, w_ in ((h_, .085, .10), (h_*.62, .06, .07), (.12, .075, .08))]+[bx(at(x0+ln*i/n, z+h_/2), sz(.085, h_, .085), m) for i in range(n+1)]+[bx(at(x0+ln*(i+.5)/n, z+h_*.36), sz(.045, h_*.5, .045), m) for i in range(n)]
    if snow: g['yuki'].append(bx(at(c, z+h_+.07), sz(ln, .06, .11), 'yuki', .02))
# ---------------- 妓楼ではなく、宴の店。間口 11、二階建て。前は -y
W, H1, H2 = 11.0, 3.35, 6.75
def lit(g, x, z, w, h, nx, ny, y=0., wall=True): g['glow'].append(bx((x, y+.05, z), (w, .02, h), 'glow')); grid(g, (x, y, z), w, h, nx, ny)
def koshi(g, x, w, red=True):      # 張り出した赤い格子
    d = .62; n = round(w/.125); g['shu'] += [bx((x, -d, z), (w+.14, .13, .15), 'shu') for z in (.62, 1.62, 2.62)]+[bx((x-w/2+w*i/n, -d, 1.62), (.052, .06, 2.0), 'shu') for i in range(n+1)]+[bx((x+q*(w/2+.02), -d, 1.36), (.16, .16, 2.72), 'shu', .01) for q in (-1, 1)]+[bx((x+q*w/2, -d/2, 1.62+k*.5), (.06, d, .06), 'shu') for q in (-1, 1) for k in (-2, -1, 0, 1, 2)]; g['shu'] += [bx((x, -d/2, 2.70), (w+.1, d, .06), 'shu'), bx((x, -d/2, .54), (w+.1, d, .06), 'shu')]
    lit(g, x, 1.62, w-.1, 1.95, max(3, round(w/.42)), 5, -.02)
def maru(g, x, z, r):      # 丸窓
    o = lathe([(-.02, r), (.02, r), (.02, .01)], 26, 'glow', 1., (0, 0), False); o.rotation_euler = (math.pi/2, 0, 0); o.location = (x, -.10, z); bpy.context.view_layer.update(); g['glow'].append(o); g['shu'].append(tube([(x+r*math.cos(t), -.11, z+r*math.sin(t)) for t in np.linspace(0, 6.2832, 25)], .05, 'shu', 6, .8, False))
    for k in range(-3, 4): q = k*r/3.6; h_ = math.sqrt(max(0, r*r-q*q)); g['shu'].append(bx((x+q, -.12, z), (.035, .03, 2*h_), 'shu'))
def misc(n, bays, seed):
    random.seed(seed); g = GG(); B = W/4
    g['plank'] += [bx((-W/2+i*B, 0, H1/2), (.22, .22, H1), 'plank', .012) for i in range(5)]+[bx((0, 0, H1-.12), (W, .20, .26), 'plank'), bx((0, 0, .16), (W, .24, .32), 'plank'), bx((0, 0, 2.74), (W, .16, .14), 'plank')]; g['plaster'].append(bx((0, .06, 3.0), (W, .06, .5), 'plaster', sc=2.4))
    for i, t in enumerate(bays):
        x = -W/2+(i+.5)*B; w = B-.24
        if t == 'k': koshi(g, x, w)
        elif t == 's': lit(g, x, 1.72, w, 1.96, 7, 6); g['plank'] += boards(x-w/2, x+w/2, .02, False, .30, .74, 0, .26, 'plank')
        elif t == 'm': g['plaster'].append(bx((x, .05, 1.95), (w, .07, 1.55), 'plaster', sc=2.4)); g['plank'] += boards(x-w/2, x+w/2, .0, False, .30, 1.16, 0, .26, 'plank'); maru(g, x, 1.98, .56)
        elif t == 'd': g['plank'] += [bx((x, .60, 1.4), (w, .06, 2.8), 'plank')]+[bx((x+q*w/2, .3, 1.4), (.06, .6, 2.8), 'plank') for q in (-1, 1)]; g['shu'] += [bx((x-w/2+w*(k+.5)/4, -.10, 2.24+.02*(k % 2)), (w/4-.03, .025, .92), 'shu', 0, (random.gauss(0, .03), 0, 0)) for k in range(4)]; g['stone'].append(bx((x, -.62, .10), (w-.2, .7, .20), 'stone', .03))
    pent(g, W+.02, -1.75, .1, H1-.02, H1+.74); g['shu'] += [bx((-W/2+.12+i*(W-.24)/2, -1.48, 1.64), (.17, .17, 3.28), 'shu', .015) for i in (0, 2)]+[bx((0, -1.48, 3.16), (W, .13, .18), 'shu', al=0)]; g['stone'] += [bx((-W/2+.12+i*(W-.24)/2, -1.48, .07), (.34, .34, .14), 'stone', .03) for i in (0, 2)]; row(g, -W/2+.3, W/2-.3, -1.62, 2.88, 1.02, .92, 5, seed)
    z = H1+.80; g['plank'].append(bx((0, -.42, z), (W, 1.1, .12), 'plank')); rail(g, -W/2+.05, W/2-.05, -.90, z+.05); g['shu'] += [bx((-W/2+.12+i*(W-.24)/3, -.90, (z+H2+.2)/2), (.15, .15, H2+.2-z), 'shu', .012) for i in range(4)]+[bx((0, -.90, H2+.12), (W, .16, .20), 'shu', al=0)]; g['plank'] += [bx((-W/2+i*B, .30, (z+H2)/2), (.20, .20, H2-z+.3), 'plank') for i in range(5)]+[bx((0, .30, H2-.02), (W, .18, .24), 'plank'), bx((0, .30, z+2.12), (W, .12, .10), 'plank')]
    for i in range(4):
        x = -W/2+(i+.5)*B; w = B-.22
        if (i*3+seed) % 5 == 0: g['plaster'].append(bx((x, .36, z+1.1), (w, .06, 2.0), 'plaster', sc=2.4)); g['plank'] += boards(x-w/2, x+w/2, .32, False, z+.05, z+.8, 0, .26, 'plank')
        else: lit(g, x, z+1.14, w, 1.90, 8, 6, .30)
    g['plaster'].append(bx((0, .36, H2-.22), (W, .06, .52), 'plaster', sc=2.4)); pent(g, W+.02, -2.15, 1.9, H2+.12, H2+1.95); g['kawara'] += [bx((0, 2.0, H2+2.10), (W+.02, .34, .40), 'kawara', .04, sc=2.4), bx((0, 2.0, H2+2.36), (W+.02, .22, .12), 'kawara', .03, sc=2.4)]; row(g, -W/2+.35, W/2-.35, -1.75, H2-.12, 1.28, .92, 4, seed+1)
    g['plank'] += [bx((q*(W/2-.03), 1.2, 3.4), (.06, 2.4, 6.8), 'plank') for q in (-1, 1)]; bl(n, g)
misc('MiseA', 'ksmk', 1); misc('MiseB', 'sdkk', 2); misc('MiseC', 'kkds', 3)
for i in range(6):
    y = -199+i*11.02+5.5-2.5; put('Mise'+'ABCACB'[i], -7.6, y, 0, 90); put('Mise'+'CABBAC'[i], 7.6, y, 0, -90)
for q in (-1, 1): solid((q*8.8, -168.6, 0, 0), (0, 0, 4), (2.6, 74, 9), 'House'); LIGHT += [(q*5.7, y, 2.7, 17, 1.15, 2) for y in (-193, -181, -169, -157, -145, -134)]
g = GG()      # 石畳と、両脇の一段高い歩き
ground('LandSt', -5.4, 5.4, -208, -125, 'ishi', .9, 3.0, lambda x, y: .018*wob(x*3, y*3)); g['stone'] += [bx((q*5.52, -204+i*2.0+1, .05), (.30, 1.97, .20), 'stone', .025, sc=1.2) for q in (-1, 1) for i in range(38)]; bl('Fuchi', g); put('Fuchi', 0, 0, 0)
ground('LandWk', -9.4, 9.4, -208, -128, 'stone', 1.6, 2.4, lambda x, y: .09 if abs(x) > 5.4 else -.30)
g = GG()      # 通りを渡る提灯
P = [(x, 0, 7.5-.95*(1-(x/6.6)**2)) for x in np.linspace(-6.6, 6.6, 15)]; g['plank'].append(tube(P, .014, 'plank', 4))
for i in range(1, 14, 1): i % 2 and lamp5(g, P[i][0], 0, P[i][2]-.18, .92, i % 6 != 1)
bl('Watari', g); [put('Watari', 0, y, z) for y, z in ((-190, .5), (-179, .0), (-166, .6), (-155, 0), (-141, .3), (-134.5, -.3))]
# 大門（背中側。もう開かない）
g = GG(); g['shu'] += [bx((q*3.6, 0, 3.0), (.62, .62, 6.0), 'shu', .04) for q in (-1, 1)]+[bx((0, 0, 5.4), (10.6, .5, .55), 'shu', .02, al=0), bx((0, 0, 4.5), (9.4, .34, .40), 'shu', .02, al=0)]; g['iron'] += [bx((q*3.6, 0, .35), (.72, .72, .7), 'iron', .03) for q in (-1, 1)]; g['plank'] += boards(-3.3, 3.3, .1, False, .05, 4.3, 0, .42, 'plank')+[bx((0, -.02+.02, z), (6.6, .12, .20), 'plank') for z in (.7, 2.2, 3.7)]; g['iron'] += [lathe(((0, .07), (.05, .05), (.07, .01)), 8, 'iron', .4, (0, 0)) for _ in range(0)]
g['plank'] += [x_ for q in (-1, 1) for x_ in boards(3.9*q if q > 0 else -9.4, 9.4 if q > 0 else -3.9, .1, False, 0, 4.4, 0, .36, 'plank')]; t, b_, pt = roof(12.6, 4.6, 6.0, 8.2, 8.6, 'kawara', .16, .5); g['kawara'] += t; g['plank'] += b_; ridges(g['kawara'], 12.6, 4.6, 6.0, 8.2, 8.6, pt); [lamp5(g, q*2.0, .55, 4.1, 1.7) for q in (-1, 1)]; bl('Daimon', g); put('Daimon', 0, -204, 0); solid((0, -204, 0, 0), (0, 0, 4), (20, 1.0, 9), 'House'); LIGHT.append((0, -202, 3.2, 16, 1.2, 2))
# 揚屋（外）：通りの突き当たり
g = GG(); W2 = 19.0; g['plank'] += [bx((x, 0, 2.2), (.42, .42, 4.4), 'plank', .02) for x in (-9.3, -6.2, -3.1, 3.1, 6.2, 9.3)]+[bx((0, 0, 4.3), (W2, .4, .4), 'plank'), bx((0, -.05, 3.7), (6.4, .3, .3), 'plank')]
for q in (-1, 1):
    for i in (0, 1): x = q*(4.65+i*3.1); g['plaster'].append(bx((x, .1, 2.95), (2.7, .08, 2.2), 'plaster', sc=2.4)); g['plank'] += boards(x-1.34, x+1.34, .02, False, .05, 1.9, 0, .30, 'plank')
    g['plank'] += [bx((q*2.95, .9, 1.8), (.14, 1.9, 3.5), 'plank', .01)]+[bx((q*2.86, .9, z), (.05, 1.8, .16), 'plank') for z in (.6, 1.8, 3.0)]; g['kin'] += [bx((q*3.1, -.02, z), (.46, .47, .22), 'kin', .01) for z in (.3, 3.4)]; lamp5(g, q*4.1, -1.1, 3.75, 1.9)
g['yami'] = [bx((0, 1.5, 1.85), (5.8, .05, 3.7), 'yami')]; pent(g, W2+1.2, -2.0, .1, 4.3, 5.2); rail(g, -W2/2, W2/2, -.95, 5.35, .95); g['plank'].append(bx((0, -.4, 5.28), (W2, 1.2, .12), 'plank'))
for i in range(6): x = -W2/2+W2*(i+.5)/6; lit(g, x, 6.55, W2/6-.35, 1.9, 8, 6, .3)
g['plank'] += [bx((-W2/2+W2*i/6, .3, 6.6), (.26, .26, 2.8), 'plank') for i in range(7)]+[bx((0, .3, 7.9), (W2, .25, .5), 'plank')]; g['shu'] += [bx((-W2/2+W2*i/6, -.95, 6.7), (.18, .18, 2.8), 'shu') for i in range(7)]; row(g, -8.8, 8.8, -1.8, 7.75, 1.1, 1.0, 5); row(g, 3.0, 9.0, -1.72, 4.0, 1.0, .9, 9); row(g, -9.0, -4.2, -1.72, 4.0, .98, .9, 9)
t, b_, pt = roof(W2+4.6, 11.5, 8.1, 12.6, 13.0, 'kawara', .18, .8, 1.5); 
for o in t+b_: o.location.y += 3.6
bpy.context.view_layer.update(); g['kawara'] += t; g['plank'] += b_; h_ = []; ridges(h_, W2+4.6, 11.5, 8.1, 12.6, 13.0, pt)
for o in h_: o.location.y += 3.6
bpy.context.view_layer.update(); g['kawara'] += h_; bl('Ageya', g); put('Ageya', 0, -127, 0); [solid((0, -127, 0, 0), (q*6.6, .6, 4), (7.4, 2.4, 8), 'House') for q in (-1, 1)]; LIGHT += [(q*4.1, -129, 3.0, 18, 1.4, 2) for q in (-1, 1)]; PT.update(start=(0, -199), door=(0, -128.6), fall=(-1.5, -163), hook=(3.55, -129.4), hookz=(3.05, -128.6, 3.35), h1=(-5.0, -188), h2=(5.0, -156))
solid((0, -168, 0, 0), (0, 0, -1), (24, 84, 2), 'Floor')
# 落ちた提灯：白く褪せて、破れ、灯が無い。縄は奥の揚屋へ
def ochi():
    g = GG(); r = random.Random(4); pr = [(-.36, .13), (-.30, .23), (-.16, .295), (0, .315), (.16, .295), (.30, .23), (.36, .13)]; o = lathe(pr, 20, 'shoji', .9); q = o.data
    for v in q.vertices:
        a = math.atan2(v.co.y, v.co.x)
        if 1.0 < a < 1.9 and abs(v.co.z) < .2: v.co.x *= .70; v.co.y *= .70      # へこみ
    g['shoji'].append(o); g['plank'] += [lathe([(z, r_+.002), (z+.012, r_+.008)], 18, 'plank', .8, sm=False) for z, r_ in ((-.24, .262), (-.10, .305), (.04, .312), (.18, .285))]+[lathe([(a, .145), (b, .145), (b, .10), (a, .10)], 14, 'plank', .5, sm=False) for a, b in ((-.42, -.34), (.34, .42))]
    for k in g:
        for o in g[k]: o.rotation_euler = (math.pi/2-.12, 0, .9); o.location = (0, 0, .315)
    bpy.context.view_layer.update(); return g
bl('Ochi', ochi()); put('Ochi', -1.5, -163, 0)
P = [(-1.2, -162.7, .10), (-.5, -161.6, .03), (.9, -160.0, .03), (1.2, -156.8, .03), (-.4, -152.5, .03), (-1.0, -148.0, .03), (.7, -143.4, .03), (2.2, -139.2, .03), (2.5, -134.8, .03), (3.0, -131, .03), (3.45, -129.2, .05), (3.5, -128.9, 1.6), (3.05, -128.7, 3.4)]
def sm3(P, k=6):
    o = []
    for i in range(len(P)-1):
        p0, p1, p2, p3 = (np.array(P[max(0, min(len(P)-1, i+j))], float) for j in (-1, 0, 1, 2))
        for t in np.linspace(0, 1, k, endpoint=False): o.append(tuple(.5*(2*p1+(p2-p0)*t+(2*p0-5*p1+4*p2-p3)*t*t+(3*p1-p0-3*p2+p3)*t**3)))
    return o+[P[-1]]
part('Nawa5', 'straw', [tube(sm3(P), .030, 'straw', 6, .35)], 'Nawa5Straw'); put('Nawa5', 0, 0, 0)
exec(open(f'{ROOT}/tools/stage5b.py').read())
