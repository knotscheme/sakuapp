"""木こりの家（art/rbx/house.glb と rbx/src/shared/House.luau）。中を歩ける。見本は art/raw/house_inside.jpg。
原点は家の真ん中の地面、戸口は手前（-y）。--look で絵にして確かめる（VIEW=out,in,hearth,post）。"""
import sys, os
LOOK = '--look' in sys.argv; sys.argv = [a for a in sys.argv if a != '--look']
from rbx_arena import *
import bmesh
random.seed(51); rng = np.random.default_rng(51); base = set(K)
save('straw', raw('tatami')*np.array([.80, .84, .88])*.86, .95, 6)
if not os.path.exists(f'{OUT}/plaster_color.jpg'): raise SystemExit('先に rbx_village.py')
m = bpy.data.materials.new('glow'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Emission Color'].default_value = (1, .42, .12, 1); b.inputs['Emission Strength'].default_value = 3; mats['glow'] = m
W, D, H, FL, Y0 = 10., 8., 3.0, .36, -1.2      # 間口・奥行き・軒の高さ・床の高さ・床の始まる所
P_ = lambda c, s, b=.01, rot=(0, 0, 0), along=2: box(c, s, 'plank', b, rot, 1.2, along)
g = {k: [] for k in ('plank', 'plaster', 'stone', 'thatch', 'straw', 'iron', 'hito', 'indigo', 'bark', 'glow', 'torii')}
wd = g['plank']
# 柱・梁・土台
for x in (-W/2, -2.5, 0, 2.5, W/2):
    wd.append(P_((x, D/2, H/2), (.2, .2, H+.1), .015)); wd.append(P_((x, D/2-.02, H/2), (.2, .2, H), .015))
for x in (-W/2, -2.9, -1.25, 1.25, 2.9, W/2): wd.append(P_((x, -D/2, H/2), (.2, .2, H+.1), .015))
for x in (-W/2, W/2): wd += [P_((x, y, H/2), (.2, .2, H+.1), .015) for y in (-1.2, 1.4)]
wd += [P_((0, y, H), (W+.9, .2, .24), .015, along=0) for y in (-D/2, D/2)]+[P_((0, Y0, H-.05), (W, .26, .32), .02, along=0)]
wd += [box((x, 0, H+.12), (.24, D+.9, .28), 'plank', .02) for x in (-W/2, -2.5, 0, 2.5, W/2)]
wd += [P_((0, y, 1.12), (W, .07, .1), 0, along=0) for y in (D/2-.12,)]+[box((x, 0, 1.12), (.07, D, .1), 'plank', 0) for x in (-W/2+.12, W/2-.12)]
g['stone'] += [box((0, D/2, .02), (W+.3, .36, .2), 'stone', .03)]+[box((x, 0, .02), (.36, D+.3, .2), 'stone', .03) for x in (-W/2, W/2)]+[box((s*(W/4+.62), -D/2, .02), (W/2-1.1, .36, .2), 'stone', .03) for s in (-1, 1)]
def boards(a, b, at, side, z0=.1, z1=H, gap=.03, w=.27):      # 板壁。ところどころ抜ける
    n = int((b-a)/w); out = []
    for i in range(n):
        c = a+(i+.5)*(b-a)/n; k = random.uniform(-.012, .012)
        if random.random() < gap: continue
        out.append(P_((at+k, c, (z0+z1)/2) if side else (c, at+k, (z0+z1)/2), ((.045, (b-a)/n*.965, z1-z0) if side else ((b-a)/n*.965, .045, z1-z0)), 0, (random.gauss(0, .004), 0, 0) if side else (0, random.gauss(0, .004), 0)))
    return out
wd += boards(-W/2, W/2, D/2, False)
for x in (-W/2, W/2): wd += boards(-D/2, D/2, x, True)
wd += boards(-W/2, -2.9, -D/2, False)+boards(2.9, W/2, -D/2, False)
for s in (-1, 1): wd += boards(min(s*1.25, s*2.9), max(s*1.25, s*2.9), -D/2, False, .1, 1.05)+[P_((s*2.08, -D/2, z), (1.65, .12, .1), 0, along=0) for z in (1.08, 2.42)]+boards(min(s*1.25, s*2.9), max(s*1.25, s*2.9), -D/2, False, 2.45, H)
# 障子窓：戸口の両脇。片方は破れている
for s in (-1, 1):
    for i in range(6): wd.append(P_((s*2.08+(i/5-.5)*1.5, -D/2, 1.75), (.03, .04, 1.3), 0))
    for j in range(5): wd.append(P_((s*2.08, -D/2, 1.13+j*.31), (1.5, .04, .03), 0, along=0))
    for i in range(5):
        for j in range(4):
            if s > 0 and (i, j) in ((1, 1), (2, 1), (2, 2), (4, 0)): continue
            g['hito'].append(None) if 0 else g['plaster'].append(box((s*2.08+(i-2)*.3, -D/2+.012, 1.285+j*.31), (.28, .006, .29), 'plaster', 0, sc=2.))
# 戸口：板戸は左へ寄せて開け放ち
wd += [P_((-2.05+i*.2, -D/2-.13, 1.12), (.19, .035, 2.05), 0) for i in range(5)]+[P_((-1.65, -D/2-.16, z), (1.0, .03, .1), 0, along=0) for z in (.4, 1.8)]+[P_((0, -D/2, 2.3), (2.5, .2, .2), .015, along=0)]+boards(-1.25, 1.25, -D/2, False, 2.4, H, 0)
g['stone'].append(box((0, -D/2-.45, .03), (1.7, .7, .16), 'stone', .04))
# 妻の壁
for x in (-W/2, W/2):
    o = mesh('gb', [(x-.03, -D/2, H), (x-.03, D/2, H), (x-.03, 0, 5.75), (x+.03, -D/2, H), (x+.03, D/2, H), (x+.03, 0, 5.75)], [(0, 2, 1), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], mat=M('plaster'), smooth=False); o.data.uv_layers.new(); cube(o, 1.4); g['plaster'].append(o)
# 板の間：厚い床板（横座の脇の一枚は、別の部品にして動かす）
n = 21; HX, HY, HS = 0., 1.1, .62; BOARD = (1.05, 3.0)
for i in range(n):
    x = -W/2+(i+.5)*W/n; w = W/n*.985; t = random.uniform(-.006, .006)
    segs = [(Y0, D/2)]
    if abs(x-HX) < HS+.08: segs = [(Y0, HY-HS-.1), (HY+HS+.1, D/2)]
    if abs(x-BOARD[0]) < W/n/2: BX = x; segs = [(Y0, BOARD[1]-.5), (BOARD[1]+.5, D/2)]
    for a, b in segs: wd.append(P_((x, (a+b)/2, FL-.03+t), (w, b-a, .06), .004, (random.gauss(0, .002), 0, 0), 2))
wd += [P_((0, Y0-.02, FL-.07), (W, .2, .2), .015, along=0), P_((0, Y0+.02, .16), (W, .05, .3), 0, along=0)]+[P_((-W/2+.6+i*(W-1.2)/6, Y0-.05, .12), (.13, .13, .3), 0) for i in range(7)]
g['stone'].append(box((-.1, Y0-.55, .06), (1.5, .55, .24), 'stone', .05))      # 沓脱ぎ石
K['Board'] = join([P_((BX, BOARD[1], FL-.028), (W/n*.985, 1.0, .06), .004)], 'Board__plank')
wd += [P_((BX, BOARD[1], FL-.25), (.5, 1.04, .02), 0)]+[P_((BX+s*.25, BOARD[1], FL-.15), (.02, 1.04, .2), 0) for s in (-1, 1)]
# 囲炉裏：炉縁・灰・熾火・自在鉤・鉄瓶
wd += [P_((HX, HY+s*(HS+.05), FL+.02), (HS*2+.3, .14, .12), .01, along=0) for s in (-1, 1)]+[box((HX+s*(HS+.05), HY, FL+.02), (.14, HS*2, .12), 'plank', .01) for s in (-1, 1)]
G_ = 14; ash = mesh('ash', [(HX+(i/G_-.5)*HS*2, HY+(j/G_-.5)*HS*2, FL-.09+.05*math.exp(-((i/G_-.5)**2+(j/G_-.5)**2)*18)+random.uniform(0, .014)) for j in range(G_+1) for i in range(G_+1)], [(j*(G_+1)+i, j*(G_+1)+i+1, (j+1)*(G_+1)+i+1, (j+1)*(G_+1)+i) for j in range(G_) for i in range(G_)], mat=M('plaster')); ash.data.uv_layers.new(); cube(ash, .8); g['plaster'].append(ash)
for i in range(6):
    a = i*1.05+.3; L_ = random.uniform(.28, .4); o = sweep('f', [[(q*L_-.08, r*.035, z*.035) for r, z in ((math.cos(t), math.sin(t)) for t in np.arange(8)*math.pi/4)] for q in (0, .5, 1)], M('bark')); uvs(o, lambda u, v, c, n: (u, c.x*2)); o.rotation_euler = (0, .12, a); o.location = (HX+.1*math.cos(a), HY+.1*math.sin(a), FL+.0); g['bark'].append(o)
g['glow'] += [box((HX+random.uniform(-.09, .09), HY+random.uniform(-.09, .09), FL-.015), (.07, .05, .035), 'glow', .01, (random.random(), 0, random.random()*3)) for _ in range(7)]
def lathe(prof, n, m, c=(0, 0, 0), sc=.5, wob=0): o = sweep('l', [[(c[0]+a, c[1]+b, c[2]+z) for a, b, _ in ring(0, 0, 0, r, n)] for z, r in prof], M(m)); cube(o, sc); return o
g['iron'] += [lathe(((0, .10), (.03, .15), (.10, .175), (.17, .15), (.20, .09), (.215, .09), (.225, .02), (.25, .025), (.262, .005)), 18, 'iron', (HX, HY, FL+.42)), sweep('sp', [[(HX+.16+u*.13, HY+.028*math.cos(t)*(1-u*.4), FL+.50+u*.12+.028*math.sin(t)*(1-u*.4)) for t in np.arange(8)*math.pi/4] for u in (0, .5, 1)], M('iron')), sweep('hd', [[(HX+(.17+.008*math.cos(t))*math.cos(a), HY+.008*math.sin(t), FL+.60+(.17+.008*math.cos(t))*math.sin(a)) for t in np.arange(6)*math.pi/3] for a in np.linspace(0, math.pi, 11)], M('iron'))]
for q in g['iron'][1:]: cube(q, .5)
wd += [P_((HX, HY, 2.45), (.05, .05, 2.9), .008), P_((HX, HY, FL+1.02), (.34, .06, .09), .015, (0, .25, 0), 0), P_((HX, HY, H+.1), (5.2, .14, .16), .01, along=0)]; g['iron'].append(sweep('j', [ring(HX, HY, z, .011, 6) for z in (FL+.76, FL+1.02)], M('iron'))); cube(g['iron'][-1], .5)
# 六つの席：藁の円座と、膳。持ち物は五人ぶん
SEAT = [(0, 2.75, 0), (-1.8, 1.75, 90), (-1.8, .5, 90), (1.8, 1.75, -90), (1.8, .5, -90), (0, -.62, 180)]; TRAY = []
for i, (x, y, a) in enumerate(SEAT):
    m = g['straw']; m.append(box((x, y, FL+.022), (.72, .62, .045), 'straw', .015, (0, 0, math.radians(a+random.uniform(-4, 4))), .7))
    d = math.radians(a); tx, ty = x+.66*math.sin(-d)*(1 if abs(a) == 90 else 1), y-.66*math.cos(d)
    if abs(a) == 90: tx, ty = x-math.copysign(.70, x), y
    TRAY.append((round(tx, 3), round(ty, 3)))
    wd += [P_((tx, ty, FL+.15), (.40, .34, .025), .004)]+[P_((tx+p*.19, ty, FL+.17), (.018, .34, .04), 0) for p in (-1, 1)]+[P_((tx, ty+p*.16, FL+.17), (.40, .018, .04), 0, along=0) for p in (-1, 1)]+[P_((tx+p*.16, ty, FL+.07), (.02, .30, .14), 0) for p in (-1, 1)]
    if i: wd += [lathe(((0, .035), (.015, .038), (.02, .055), (.06, .072), (.062, .066), (.03, .05), (.025, .0)), 16, 'plank', (tx-.09, ty+.02, FL+.165), .3)]
    wd += [lathe(((0, .03), (.012, .045), (.04, .055), (.042, .05), (.02, .035), (.018, .0)), 14, 'plank', (tx+.09, ty+.04, FL+.165), .3)]+[P_((tx, ty-.10, FL+.17+.006*k), (.2, .008, .007), 0, (0, 0, .03*k), 0) for k in (0, 1)]
# 持ち物：針箱 / 小さな草鞋 / 杖 / 畳んだ仕事着と手斧の鞘 / 木の馬
x, y, _ = SEAT[1]; wd += [P_((x-.1, y+.62, FL+.13), (.34, .24, .26), .008), P_((x-.1, y+.49, FL+.08), (.28, .02, .09), .004), P_((x-.1, y+.49, FL+.19), (.28, .02, .09), .004)]; g['indigo'].append(lathe(((0, .03), (.03, .05), (.06, .03)), 12, 'indigo', (x-.05, y+.62, FL+.26))); g['iron'] += [box((x-.1, y+.475, z), (.03, .01, .012), 'iron', 0) for z in (FL+.08, FL+.19)]
x, y, _ = SEAT[2]
for s in (-1, 1):
    pr = [(.045*math.sin(t)*(1+.15*math.cos(t)), .085*math.cos(t)) for t in np.arange(16)*math.pi/8]; o = sweep('w', [[(p*k, q*k, z) for p, q in pr] for z, k in ((0, .9), (.008, 1), (.02, .96))], M('straw')); cube(o, .3); o.location = (x-.1+s*.06, y-.55, FL+.002); o.rotation_euler = (0, 0, s*.12+1.4); g['straw'].append(o)
    th = sweep('t', [[(.03*math.cos(a)+.005*math.cos(t), .0+.05*math.sin(a)*.6, .02+.03*math.sin(a)+.005*math.sin(t)) for t in np.arange(6)*math.pi/3] for a in np.linspace(0, math.pi, 7)], M('torii')); cube(th, .3); th.location = (x-.1+s*.06, y-.55, FL); th.rotation_euler = (0, 0, s*.12+1.4); g['torii'].append(th)
x, y, _ = SEAT[3]; o = sweep('c', [ring(.012*math.sin(z*7), .01*math.cos(z*5), z, .016+.004*(z > 1.05), 9) for z in np.linspace(0, 1.12, 12)], M('bark')); cube(o, .5); o.rotation_euler = (math.radians(90), 0, .15); o.location = (x+.42, y+.75, FL+.03); g['bark'].append(o)
x, y, _ = SEAT[4]; g['indigo'] += [box((x+.12, y-.55, FL+.02+k*.035), (.42-.02*k, .32-.015*k, .035), 'indigo', .012, (0, 0, .1+.03*k), .6) for k in range(3)]
x, y, _ = SEAT[5]; q = [P_((x+.62, y+.02, FL+.14), (.20, .07, .08), .02), P_((x+.73, y+.02, FL+.21), (.05, .055, .13), .015, (0, .5, 0)), P_((x+.77, y+.02, FL+.26), (.09, .05, .05), .015, (0, .25, 0))]+[P_((x+.62+a*.07, y+.02+b*.022, FL+.055), (.022, .02, .11), .004) for a in (-1, 1) for b in (-1, 1)]; wd += q
# 欠けた椀（別の部品。原点は底）
nb = 20; prof = ((0, .036), (.014, .040), (.020, .056), (.045, .070), (.072, .077), (.073, .071), (.045, .062), (.028, .045), (.024, .0)); rg = []
for z, r in prof: rg.append([(r*math.cos(t), r*math.sin(t), z-(.030*max(0, 1-abs((t-1.2))/.42) if z > .04 else 0)) for t in np.arange(nb)*2*math.pi/nb])
o = sweep('bw', rg, M('plank'), cap=False); cube(o, .3); K['Bowl'] = join([o], 'Bowl__plank')
# 大黒柱：斧の打ち傷（左が深い）と、低い所の子どもの線
PX, PY = 2.6, Y0-.02; wd.append(P_((PX, PY, H/2), (.36, .36, H), .03)); cut = []
for z, a, s in ((1.62, .5, 1), (1.45, .42, .9), (1.30, .55, 1.05), (1.52, .36, .7), (1.18, .46, .8)):      # くさび形：左へ深く
    y = PY-.183; L_, h = .15*s, .042*s; v = [(-L_, 0, h), (-L_, 0, -h), (L_, 0, 0), (-L_*.8, .03, 0)]; m_ = mesh('n', [(PX+p*math.cos(a)-r*math.sin(a)*1, y-.004+q*0, z+p*math.sin(a)+r*math.cos(a)) for p, q, r in v[:3]], [(0, 1, 2), (2, 1, 0)], mat=M('rings'), smooth=False); m_.data.uv_layers.new(); uvs(m_, lambda u, v, c, n: (.3+c.x*.6, .4+c.z*.6)); cut.append(m_)
for z, w in ((.62, .16), (.74, .15), (.86, .17), (.97, .14)): cut.append(box((PX+.03, PY-.184, z), (w, .006, .009), 'rings', 0, (0, random.uniform(-.05, .05), 0)))
g['rings'] = cut
# 土間：竈・水甕・桶・薪・笠・縄・棚
g['plaster'] += [box((-4.1, -3.2, .32), (1.3, .8, .64), 'plaster', .08, sc=1.2)]; g['iron'] += [lathe(((0, .20), (.05, .26), (.07, .25), (.12, .10)), 18, 'iron', (-4.4+i*.62, -3.2, .60)) for i in range(2)]
g['plaster'].append(lathe(((0, .20), (.15, .30), (.45, .36), (.68, .30), (.74, .33), (.74, .27), (.60, .27)), 20, 'plaster', (-3.0, -3.45, 0), 1.0)); wd.append(lathe(((0, .30), (.025, .30)), 16, 'plank', (-3.0, -3.45, .745)))
for j in range(4):
    for i in range(5-j):
        z = .10+j*.165; x = 3.35+i*.19+j*.095; o = sweep('p', [[(x+a, y, z+b) for a, b, _ in ring(0, 0, 0, .088, 9)] for y in (-3.75, -3.0)], M('bark'), cap=False); uvs(o, lambda u, v, c, n: (u*1.2, c.y)); g['bark'].append(o); t = mesh('t', [(x, -3.0, z)]+[(x+a, -3.0, z+b) for a, b, _ in ring(0, 0, 0, .088, 9)]+[(x, -3.75, z)]+[(x+a, -3.75, z+b) for a, b, _ in ring(0, 0, 0, .088, 9)], [(0, i_+1, (i_+1) % 9+1) for i_ in range(9)]+[(10, (i_+1) % 9+11, i_+11) for i_ in range(9)], mat=M('rings')); t.data.uv_layers.new(); uvs(t, lambda u, v, c, n: ((c.x-x)/.2+.5, (c.z-z)/.2+.5)); g['rings'].append(t)
for x in (-3.4, -2.6): 
    o = sweep('rp', [[(x+(.16+.02*math.cos(t))*math.sin(a), D/2-.2+.02*math.sin(t), 1.75+(.27+.02*math.cos(t))*math.cos(a)) for t in np.arange(6)*math.pi/3] for a in np.linspace(0, 2*math.pi*2.95, 44)], M('straw')); cube(o, .3); g['straw'].append(o)
o = sweep('ks', [ring(W/2-.16, -2.2, 1.7, .001, 16)]+[[(W/2-.16-.18*(1-r/.3), -2.2+r*math.cos(t), 1.7+r*math.sin(t)) for t in np.arange(16)*math.pi/8] for r in (.1, .2, .3)], M('straw'), cap=False); cube(o, .5); g['straw'].append(o)
wd += [P_((4.2, 3.55, FL+.35), (1.1, .6, .7), .015), P_((4.2, 3.23, FL+.35), (1.0, .03, .28), .005)]+[P_((-4.0, 3.72, z), (1.6, .36, .04), 0, along=0) for z in (1.35, 1.8)]
wd += [lathe(((0, .06), (.06, .09), (.10, .10), (.10, .09), (.03, .06)), 14, 'plank', (-4.5+i*.3, 3.72, 1.37), .3) for i in range(3)]
# 破れた唐傘が二本、戸口の内に立て掛けてある
for i, x in enumerate((1.6, 1.95)):
    o = sweep('um', [ring(0, 0, z, r, 12) for z, r in ((0, .012), (.12, .014), (.14, .05), (.75, .075), (.80, .02), (.86, .015))], M('torii' if i else 'straw')); cube(o, .5); o.rotation_euler = (.24, 0, i*1.0); o.location = (x, -3.62, 0); g['torii' if i else 'straw'].append(o)
# 屋根
def roof(w, d, zt, ze, th, sag=.12, rag=.035, hip=.12):
    for s in (-1, 1):
        n, r = 26, 9; q0 = [(i/n*w-w/2, j/r) for j in range(r+1) for i in range(n+1)]; V = [(x*(1-hip*(1-t)), s*t*d/2, zt+(ze-zt)*t-sag*math.sin(t*math.pi)-(.35*max(0, -x-3.2)*t if s < 0 else 0)*.35+random.uniform(-rag, rag)-q*(.6+.4*t)) for q in (0, th) for x, t in q0]; m_ = (n+1)*(r+1); F = [(j*(n+1)+i, j*(n+1)+i+1, (j+1)*(n+1)+i+1, (j+1)*(n+1)+i) for j in range(r) for i in range(n)]; F += [tuple(q+m_ for q in f[::-1]) for f in F]
        e = [r*(n+1)+i for i in range(n+1)]; F += [(e[i], e[i+1], e[i+1]+m_, e[i]+m_) for i in range(n)]
        for c in (0, n): F += [(j*(n+1)+c, (j+1)*(n+1)+c, (j+1)*(n+1)+c+m_, j*(n+1)+c+m_) for j in range(r)]
        o = mesh('r', V, F, mat=M('thatch')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x*.5, c.y*.45+c.z*.3)); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); g['thatch'].append(o)
    o = sweep('rg', [[(-w/2*(1-hip)-.05+j*(w*(1-hip)+.1)/8, th*.9*math.cos(a), zt-.02+th*.62*math.sin(a)) for a in np.arange(8)*math.pi/4] for j in range(9)], M('thatch')); uvs(o, lambda u, v, c, q: (c.x*.5, c.z)); g['thatch'].append(o)
roof(W+2.0, D+2.4, 6.3, H-.05, .42)
wd += [box((x, s*2.35, 4.45), (.12, 5.9, .12), 'plank', 0, (-s*.575, 0, 0)) for x in np.linspace(-4.6, 4.6, 8) for s in (-1, 1)]
g['earth'] = [mesh('do', [(-W/2+.05, -D/2-.1, .012), (W/2-.05, -D/2-.1, .012), (W/2-.05, Y0+.05, .012), (-W/2+.05, Y0+.05, .012)], [(0, 1, 2, 3)], mat=M('earth'))]; g['earth'][0].data.uv_layers.new(); uvs(g['earth'][0], lambda u, v, c, n: (.5+c.y*.09, c.x*.16))
# 大きすぎる組は、二つに割る
fin = []
for m, ps in g.items():
    if not ps: continue
    nm = f'Hut{m.capitalize()}'; half = [ps] if m != 'plank' else [ps[::2], ps[1::2]]
    for i, h in enumerate(half): k = nm+('AB'[i] if len(half) > 1 else ''); K[k] = join(h, f'{k}__{m}'); fin.append(k)
new = [K[k] for k in K if k not in base]; print([(o.name, tris([o])) for o in new]); assert max(tris([o]) for o in new) < 19900
bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in new]; bpy.ops.export_scene.gltf(filepath=f'{OUT}/house.glb', use_selection=True, export_image_format='NONE', export_animations=False)
BH = {o.name: (lambda c: ((c.max(0)+c.min(0))/2, c.max(0)-c.min(0)))(np.array([v.co for v in o.data.vertices])) for o in new}
pt = lambda l: '{ '+', '.join('{ '+', '.join(str(round(v, 3)) for v in q)+' }' for q in l)+' }'
open(f'{ROOT}/rbx/src/shared/House.luau', 'w').write('-- tools/rbx_house.py が作る。木こりの家の部品と寸法（家の中の座標 m。戸口が -y）\nreturn { floor = %s, edge = %s, w = %s, d = %s, h = %s, hearth = { %s, %s },\nseat = %s,\ntray = %s,\nboard = { %.3f, %s }, post = { %s, %s },\nset = { %s },\nmesh = {\n' % (FL, Y0, W, D, H, HX, HY, pt(SEAT), pt(TRAY), BX, BOARD[1], PX, PY, ', '.join(f'"{k}"' for k in fin+['Board']))+''.join('%s = { %s },\n' % (o.name.split('__')[0], ', '.join([repr(o.name.split('__')[1]).replace(chr(39), chr(34))]+['%.4f' % q for q in (*BH[o.name][0], *BH[o.name][1])])) for o in new)+'} }\n')
if LOOK:
    for k, o in K.items():
        if k in base: o.location = (0, 0, -100)
    K['Bowl'].location = (-2.1, Y0+.35, FL); K['Ground'].location = (0, 0, 0)
    v = os.environ.get('VIEW', 'in'); c, t, lens, wl = dict(out=((5, -13, 2.4), (0, 0, 2.2), 26, .2), into=((.6, -3.6, 2.1), (-.2, 2.2, .7), 18, .02), hearth=((-1.6, -1.7, 2.3), (.2, 1.6, .4), 22, .02), post=((1.2, -3.4, 1.7), (2.7, -1.2, 1.0), 26, .02))[v]
    light('POINT', (HX, HY, FL+.35), (0, 0, 0), 60, (1, .5, .2), .2); light('AREA', (0, -6.5, 2.6), (0, 0, .6), 260, (.75, .88, .95), 3); light('POINT', (0, .5, 3.2), (0, 0, 0), 60, (.6, .75, .85), 1.)
    if v == 'out': light('AREA', (-6, -10, 18), (0, 0, 0), 5000, (.8, .92, .95), 14)
    render(f'{os.environ["WORK"]}/house_{v}.jpg', c, t, lens, (1000, 580), 24, (wl*.8, wl, wl))
