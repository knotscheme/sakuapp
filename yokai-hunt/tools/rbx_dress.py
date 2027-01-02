"""着物を見る座敷（art/rbx/dress.glb と rbx/src/shared/Dress.luau）。反物屋の奥の間。原点は人の立つ所の床、手前（-y）から見る。--look で絵にする。
柄は、ユーザーの生地の絵（tex_uchikake, tex_kin, tex_tatami）と、四章の反物の柄を使う。"""
import sys, os
LOOK = '--look' in sys.argv; sys.argv = [a for a in sys.argv if a != '--look']
from rbx_arena import *
random.seed(41); rng = np.random.default_rng(41); base = set(K); g = {k: [] for k in ('plank', 'plaster', 'glow', 'tatamiw', 'uchi', 'kinp', 'tan', 'mono', 'indigo', 'bronze')}
# ---- 質感
q = raw('tatami'); lo = np.stack([cv2.GaussianBlur(np.pad(q[..., c], 128, mode='wrap'), (0, 0), 34)[128:-128, 128:-128] for c in range(3)], 2); t = q/np.maximum(lo, 20); t = 1+(t-1)*.55*(np.clip(t, .72, 1.2) == t); save('tatamiw', t*np.array([96, 146, 158.])*(1+.03*nz(40))[..., None], .9, 4)      # 染みを取り、替えたての色へ
save('uchi', raw('uchikake')*np.array([.86, .84, .80]), .8, 4)
# 屏風：金箔の地に、霞と月、墨の竹
# 灯り
m = bpy.data.materials.new('glow'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Emission Color'].default_value = (1, .42, .12, 1); b.inputs['Emission Strength'].default_value = 2.2; b.inputs['Base Color'].default_value = (.8, .4, .2, 1); mats['glow'] = m
W_, H_ = 2048, 1024; kn = np.tile(cv2.resize(cv2.imread(f'{RAW}/tex_kin.jpg'), (1024, 1024)).astype(np.float32), (1, 2, 1))*np.array([.80, .92, 1.02]); yy, xx = np.mgrid[0:H_, 0:W_].astype(np.float32)
ms = np.zeros((H_, W_), np.float32)
for cx, cy, a, b in ((300, 250, 420, 46), (620, 330, 380, 40), (1500, 200, 460, 50), (1820, 300, 340, 38), (980, 700, 560, 52), (240, 800, 380, 48), (1700, 780, 420, 46)): ms = np.maximum(ms, (np.maximum(np.abs(xx-cx)-a, 0)**2+(yy-cy)**2 < b*b*(1-.25*np.sin(xx/90))**2).astype(np.float32))
ms = cv2.GaussianBlur(ms, (0, 0), 5)[..., None]; kn = kn*(1-ms*.5)+np.array([120, 178, 206.])*ms*.5
mo = cv2.GaussianBlur((np.hypot(xx-1480, yy-330) < 150).astype(np.float32), (0, 0), 1.5)[..., None]; kn = kn*(1-mo*.85)+np.array([176, 184, 186.])*(1+.05*rng.normal(0, 1, (H_//8, W_//8)).astype(np.float32).repeat(8, 0).repeat(8, 1)[..., None])*mo*.85
ink = np.zeros((H_, W_), np.float32)
def leaf(x, y, a, l, w, d):
    t_ = np.linspace(0, 1, 14); h = w*np.sin(np.pi*t_**.7)*(1-t_*.2); bend = .22*l*t_**2; cx, cy = x+np.cos(a)*l*t_, y+np.sin(a)*l*t_+bend; nx, ny = -np.sin(a), np.cos(a); P = np.r_[np.c_[cx+nx*h, cy+ny*h], np.c_[cx-nx*h, cy-ny*h][::-1]]; m = np.zeros((H_, W_), np.uint8); cv2.fillPoly(m, [np.round(P*8).astype(np.int32)], 255, cv2.LINE_AA, 3); ink[:] = np.maximum(ink, m/255.*d)
for x0, sw, w, d, top in ((150, 60, 15, .85, 0), (300, -30, 10, .5, 60), (430, 40, 13, .75, 0), (1700, -60, 14, .8, 0), (1880, 20, 11, .55, 0), (1965, -40, 15, .85, 0)):
    y = H_+10
    while y > top-60:      # 節ごとに途切れる竿
        l = random.uniform(120, 170); f = lambda v: x0+sw*max(0, 1-v/H_)**1.5; a, b = (f(y), y), (f(y-l+9), y-l+9); m = np.zeros((H_, W_), np.uint8); cv2.line(m, (int(a[0]*8), int(a[1]*8)), (int(b[0]*8), int(b[1]*8)), 255, int(w*1.9), cv2.LINE_AA, 3); dry = np.clip(1.05-.5*np.abs((xx-f(y-l/2))/w), .35, 1); ink[:] = np.maximum(ink, m/255.*d*dry); y -= l
        if y < H_*.72:
            for _ in range(3):
                bx, by, s_ = f(y)+random.uniform(-70, 70), y+random.uniform(-50, 50), random.choice((-1, 1))
                for k in range(random.randint(3, 5)): leaf(bx, by, math.pi/2+s_*random.uniform(.15, 1.15), random.uniform(70, 125), random.uniform(6, 10), d*random.uniform(.6, 1.1))
ink = np.clip(ink, 0, .92)[..., None]; kn = kn*(1-ink)+np.array([34, 38, 38.])*ink; save('kinp', cv2.resize(kn, (1024, 1024), interpolation=cv2.INTER_AREA), .62, 3)
WARE = 'shiro nin ha kaki ai beni kami urushi kome kin nasu kago miso sakura'.split(); src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'rbx_village.py')).read(); import re; WARE = re.findall(r'(\w+)=\(', src[src.index('WARE = dict('):].split('\n')[0])
def ware(o, c, k=.5):
    i = WARE.index(c); u0, v0 = (i % 4)/4+.03, 1-(i//4+1)/4+.03; o.data.materials.clear(); o.data.materials.append(M('mono')); o.data.uv_layers or o.data.uv_layers.new(); uvs(o, lambda u, v, q, n: (u0+.19*(.5+.5*math.sin(q.x*9*k+q.y*5*k)), v0+.19*(.5+.5*math.sin(q.z*9*k+q.y*4*k)))); g['mono'].append(o)
P = lambda c, s, b=.006, rot=(0, 0, 0), along=2: g['plank'].append(box(c, s, 'plank', b, rot, 1.1, along))
def rod(a, b, r, m='plank', n=8):
    a, b = np.array(a, float), np.array(b, float); d = (b-a)/np.linalg.norm(b-a); u = np.cross(d, [0, 0, 1] if abs(d[2]) < .9 else [1, 0, 0]); u /= np.linalg.norm(u); v = np.cross(d, u); o = sweep('r', [[tuple(p+(u*math.cos(w)+v*math.sin(w))*r) for w in np.arange(n)*2*math.pi/n] for p in (a, b)], M(m)); cube(o, .8); return o
def cloth(f, nu, nv, m, uv):      # f(u,v)->点。裏表のある布
    V = [f(i/nu, j/nv) for j in range(nv+1) for i in range(nu+1)]; F = [(j*(nu+1)+i, j*(nu+1)+i+1, (j+1)*(nu+1)+i+1, (j+1)*(nu+1)+i) for j in range(nv) for i in range(nu)]; n_ = len(V); V2 = V+[(a, b+.004, c) for a, b, c in V]; o = mesh('c', V2, F+[tuple(n_+k for k in q_[::-1]) for q_ in F], mat=M(m)); o.data.uv_layers.new(); d = o.data.uv_layers.active.data
    for p in o.data.polygons:
        for li in p.loop_indices: k = o.data.loops[li].vertex_index % n_; d[li].uv = uv((k % (nu+1))/nu, (k//(nu+1))/nv)
    return o
X, Y0, Y1, H = 4.1, -5.2, 3.1, 2.95
# ---- 畳：互い違いに敷き、藍の縁
P((0, (Y0+Y1)/2, -.10), (2*X+.2, Y1-Y0+.2, .1), 0, along=0)
def mat_(x, y, w, h): g['tatamiw'].append(box((x, y, -.02), (w-.012, h-.012, .05), 'tatamiw', .004, sc=1.0)); [g['indigo'].append(box((x+(q*(w/2-.022) if w < h else 0), y+(q*(h/2-.022) if h < w else 0), .0062), ((.036, h-.012) if w < h else (w-.012, .036))+(.003,), 'indigo', 0, sc=.6)) for q in (-1, 1)]
u_ = .912
for i in range(3):
    for j in range(3):
        x, y = -X+u_*1.5+i*u_*3, Y1-u_*1.5-j*u_*3
        if (i+j) % 2: mat_(x, y+u_, u_*3*.998, u_); mat_(x-u_*.75, y-u_*.5, u_*1.5, u_*2); mat_(x+u_*.75, y-u_*.5, u_*1.5, u_*2)
        else: mat_(x+u_, y, u_, u_*3*.998); mat_(x-u_*.5, y+u_*.75, u_*2, u_*1.5); mat_(x-u_*.5, y-u_*.75, u_*2, u_*1.5)
# 緋毛氈
ware(box((0, .15, .012), (2.5, 2.7, .012), 'plank', .004), 'beni', .03); [ware(box((0, .15+q*1.29, .0195), (2.5, .05, .004), 'plank', 0), 'kin') for q in (-1, 1)]; [ware(box((q*1.19, .15, .0195), (.05, 2.7, .004), 'plank', 0), 'kin') for q in (-1, 1)]
# ---- 壁：柱・長押・荒壁。上は格子の欄間、灯りが透ける
g['plaster'] += [box((0, Y1+.05, 1.1), (2*X, .06, 2.3), 'plaster', 0, sc=1.5)]+[box((0, Y0-.05, 1.45), (2*X, .06, 3.), 'plaster', 0, sc=1.5)]+[box((q*(X+.05), (Y0+Y1)/2, 2.58), (.06, Y1-Y0, .8), 'plaster', 0, sc=1.5) for q in (-1, 1)]
for x in (-X, -X/2, 0, X/2, X): P((x, Y1, H/2), (.13, .13, H), .012)
for y in (Y1, Y1-2.1, Y1-4.2, Y1-6.3, Y0): [P((q*X, y, H/2), (.13, .13, H), .012) for q in (-1, 1)]
for z, s in ((2.22, .11), (2.86, .13), (.05, .10)): P((0, Y1-.02, z), (2*X, .10, s), .008, along=0); [P((q*X, (Y0+Y1)/2, z), (.10, Y1-Y0, s), .008) for q in (-1, 1)]
g['glow'].append(box((0, Y1+.07, 2.54), (2*X-.1, .02, .54), 'glow', 0)); [P((-X+.08+i*(2*X-.16)/58, Y1+.02, 2.54), (.022, .03, .56), 0) for i in range(59)]; P((0, Y1+.015, 2.54), (2*X, .022, .022), 0, along=0)
# 左右の障子：行灯の灯りを透かす
for q in (-1, 1):
    for k in range(3):
        cy = Y1-1.05-2.1*k
        for e in (-1, 1):
            y = cy+e*.50; xx_ = q*(X+(.02 if e > 0 else -.02)); w = 1.0
            g['glow'].append(box((xx_+q*.02, y, 1.36), (.008, w-.08, 1.55), 'glow', 0)); P((xx_, y, .34), (.02, w-.06, .46), 0, along=1)
            for dy in (-w/2+.03, w/2-.03): P((xx_, y+dy, 1.12), (.036, .055, 2.08), .004)
            for z, h in ((.12, .07), (.58, .06), (2.13, .06)): P((xx_, y, z), (.036, w, h), .004, along=1)
            for i in range(1, 4): P((xx_-q*.006, y-w/2+w*i/4, 1.35), (.016, .014, 1.55), 0)
            for i in range(1, 7): P((xx_-q*.006, y, .60+1.52*i/7), (.016, w-.06, .013), 0, along=1)
# 天井：竿縁
[P((-X+(i+.5)*2*X/14, (Y0+Y1)/2, H+.03), (2*X/14-.01, Y1-Y0, .03), 0) for i in range(14)]; [P((0, Y1-.3-i*.92, H-.03), (2*X, .05, .06), .004, along=0) for i in range(9)]
# ---- 六曲の金屏風
pw = .64; ph = 1.72; a0 = .42; x = -pw*3*math.cos(a0)
for i in range(6):
    s = 1 if i % 2 else -1; dx, dy = math.cos(a0)*pw, s*math.sin(a0)*pw*.62; cx, cy = x+dx/2, 2.36+(0 if i % 2 == 0 else 0)+(-1 if s < 0 else 1)*0; ya, yb = (2.36+.12, 2.36-.12) if i % 2 == 0 else (2.36-.12, 2.36+.12); an = math.atan2(yb-ya, dx); L = math.hypot(yb-ya, dx); xm, ym = x+dx/2, 2.36
    o = box((xm, ym, .10+ph/2), (L-.05, .012, ph-.07), 'kinp', 0, (0, 0, an)); uvs(o, lambda u, v, c, n, i=i: ((i+.5+c.x/L)/6, .5+c.z/ph)); g['kinp'].append(o)
    for d in (-1, 1): ware(box((xm+d*(L/2-.014)*math.cos(an), ym+d*(L/2-.014)*math.sin(an), .10+ph/2), (.028, .030, ph), 'plank', .003, (0, 0, an)), 'urushi')
    for z in (.115, .10+ph-.015): ware(box((xm, ym, z), (L, .030, .032), 'plank', .003, (0, 0, an)), 'urushi')
    for d in (-1, 1):
        for z in (.14, .06+ph): g['bronze'].append(box((xm+d*(L/2-.02)*math.cos(an)+.017*math.sin(an), ym+d*(L/2-.02)*math.sin(an)-.017*math.cos(an), z), (.05, .006, .06), 'bronze', .002, (0, 0, an), .5))
    x += dx
# ---- 衣桁に掛けた打掛（背を見せて広げる）
def iko(cx, cy, yaw, m, uvk):
    k0 = {k: len(v) for k, v in g.items()}
    for q in (-1, 1): ware(box((q*.98, 0, .86), (.05, .05, 1.72), 'plank', .008), 'urushi'); ware(box((q*.98, 0, .04), (.09, .48, .07), 'plank', .012), 'urushi')
    for z, w in ((1.72, 2.26), (.95, 1.92), (.28, 1.92)): ware(box((0, 0, z), (w, .045, .05), 'plank', .008), 'urushi')
    for q in (-1, 1): g['bronze'].append(box((q*1.13, 0, 1.72), (.05, .056, .06), 'bronze', .004, sc=.5))
    top = 1.755; fold = lambda a, z: .030*math.sin(a*9)*(top-z)+.011*math.sin(a*23+1)*(top-z)
    BW = lambda v: .92+.42*v**1.6      # 裾へ向けて広がる身頃
    by_ = lambda u, v: -.045-.05*v+fold(u, top-1.60*v)
    g[m].append(cloth(lambda u, v: ((u-.5)*BW(v), by_(u, v), top-.035*abs(2*u-1)**2-1.60*v-.05*math.cos((u-.5)*math.pi)*v), 28, 20, m, lambda u, v: ((u-.5)*BW(v)*uvk, -v*1.60*uvk)))
    for q in (-1, 1):      # 袂：身頃とは離れ、丸く下がる
        sl = lambda u, v, q=q: (q*(.46+u*.46+.035*v), -.075+.018*math.sin(u*7+v*3)*v-.02*v, top-.035-.035*u-(.98-.10*max(0, u-.75)**2*16*.6-.10*max(0, .2-u)**2*25*.6)*v)
        g[m].append(cloth(sl, 12, 14, m, lambda u, v, q=q: (q*(.46+u*.46)*uvk+.3, -v*uvk+.2)))
        for v in (1.,): e = [sl(k/12, v) for k in range(13)]; ware(sweep('h', [[(x_, y_+.012*math.cos(w), z_+.012*math.sin(w)) for w in np.arange(6)*math.pi/3] for x_, y_, z_ in e], M('plank')), 'kin')
        e = [sl(1., k/14) for k in range(15)]; ware(sweep('h', [[(x_+.010*math.cos(w), y_+.010*math.sin(w), z_) for w in np.arange(6)*math.pi/3] for x_, y_, z_ in e], M('plank')), 'kin')
        ware(sweep('n', [[(q*(.035+.075*k/6)+.026*math.cos(w), -.062-.004*k+.018*math.sin(w), top+.035-.055*(k/6)**1.6) for w in np.arange(6)*math.pi/3] for k in range(7)], M('plank')), 'kome')      # 半襟
    e = [((u-.5)*BW(1), by_(u, 1)-.004, top-.035*abs(2*u-1)**2-1.60-.05*math.cos((u-.5)*math.pi)) for u in np.linspace(0, 1, 29)]; ware(sweep('f', [[(x_, y_+.026*math.cos(w), z_+.034*math.sin(w)) for w in np.arange(8)*math.pi/4] for x_, y_, z_ in e], M('plank')), 'kin')      # 裾の綿
    c, s = math.cos(yaw), math.sin(yaw); from mathutils import Matrix
    for k, v in g.items():
        for o in v[k0[k]:]: bpy.context.view_layer.update(); o.matrix_world = Matrix.Translation((cx, cy, 0)) @ Matrix.Rotation(yaw, 4, 'Z') @ o.matrix_world
iko(-2.86, 2.0, .34, 'uchi', 1.5)
# ---- 反物の棚
sx, sy, sw, sh = 2.98, 2.72, 1.98, 1.96
P((sx, sy+.24, sh/2+.06), (sw, .02, sh), 0); [P((sx+q*sw/2, sy, sh/2+.04), (.05, .52, sh+.08), .006) for q in (-1, 1)]
for i in range(6): P((sx, sy, .07+i*sh/5.05), (sw, .50, .032), .004, along=0)
for i in range(1, 4): P((sx-sw/2+i*sw/4, sy+.01, sh/2+.06), (.028, .48, sh-.04), .003)
CO = ('ai', 'beni', 'nasu', 'kome', 'kin', 'ha', 'sakura', 'kaki', 'kami', 'miso'); n_ = 0
for r in range(5):
    for c in range(4):
        x0 = sx-sw/2+(c+.5)*sw/4; z0 = .07+r*sh/5.05+.018
        for (dx, dz) in ((-.15, .058), (0, .058), (.15, .058), (-.075, .172), (.075, .172), (0, .285)):
            if random.random() < .12 and dz > .1: continue
            y_ = sy-.24+random.uniform(0, .05); a, b = (x0+dx, y_, z0+dz), (x0+dx, sy+.2, z0+dz); n_ += 1
            if random.random() < .5: o = rod(a, b, .056, 'tan', 12); k = random.randrange(3); ox, oy = (k % 2)*.5, .5-(k//2)*.5; uvs(o, lambda u, v, q, n: (ox+.02+.45*((q.x-x0-dx)/.112+.5), oy+.02+.45*(((q.z-z0-dz)/.112+.5) if abs(n.y) > .5 else ((q.y-y_)*2 % 1)))); g['tan'].append(o)
            else: ware(rod(a, b, .056, 'plank', 12), CO[n_*3 % 10], .4)
            ware(rod((x0+dx, y_-.006, z0+dz), (x0+dx, y_+.01, z0+dz), .016, 'plank', 8), 'kome')
# ---- 畳に広げた反物（右手前）と、巻いた物
for k, (cx, cy, an, L) in enumerate(((2.35, .35, -.35, 1.7), (2.95, .15, -.12, 1.4))):
    c, s = math.cos(an), math.sin(an); ox, oy = (k % 2)*.5, .5-(k//2)*.5; f = lambda u, v: (cx+((u-.5)*.38)*c-(v-.5)*L*s, cy+((u-.5)*.38)*s+(v-.5)*L*c, .010+.006*math.sin(v*14+u*2)+.004); g['tan'].append(cloth(f, 4, 26, 'tan', lambda u, v: (ox+.01+.48*u, oy+.01+.48*abs(((v*L/.38) % 2)-1))))
    e = np.array(f(.5, 1)); o = rod((e[0]-.2*c, e[1]-.2*s, .066), (e[0]+.2*c, e[1]+.2*s, .066), .062, 'tan', 14); uvs(o, lambda u, v, q, n: (ox+.02+.45*u, oy+.02+.45*v)); g['tan'].append(o)
for i, (x, y, a) in enumerate(((3.35, -.75, .2), (3.30, -.90, .26), (3.33, -.82, .22))): c, s = math.cos(a), math.sin(a); z = .058 if i < 2 else .162; ware(rod((x-.19*c, y-.19*s, z), (x+.19*c, y+.19*s, z), .056, 'plank', 12), ('nasu', 'ha', 'kin')[i], .4)
# ---- 帳場：文机・帳面・算盤（左手前）
bx, by = -3.0, -.35; P((bx, by, .30), (.98, .42, .035), .008, along=0); [P((bx+q*.42, by, .15), (.04, .36, .28), .005) for q in (-1, 1)]; ware(box((bx-.2, by, .333), (.26, .19, .028), 'plank', .003, (0, 0, .1)), 'kami'); ware(box((bx-.2, by, .351), (.24, .17, .006), 'plank', 0, (0, 0, .1)), 'ai')
P((bx+.2, by-.02, .336), (.36, .13, .020), .003, (0, 0, -.12), 0); [ware(rod((bx+.05+i*.027, by-.04+.0-(i*.003), .350), (bx+.05+i*.027, by-.028-(i*.003), .350), .009, 'plank', 6), 'miso') for i in range(12)]
ware(box((bx, by-.62, .05), (.55, .52, .09), 'plank', .03), 'nasu')
# ---- 行灯
def andon(x, y):
    g['glow'].append(box((x, y, .60), (.23, .23, .50), 'glow', 0)); [ware(box((x+a*.13, y+b*.13, .46), (.022, .022, .92), 'plank', .002), 'urushi') for a in (-1, 1) for b in (-1, 1)]
    for z in (.33, .87): [ware(box((x+(0 if k else q*.13), y+(q*.13 if k else 0), z), ((.27, .022) if k else (.022, .27))+(.022,), 'plank', 0), 'urushi') for k in (0, 1) for q in (-1, 1)]
    ware(box((x, y, .03), (.36, .36, .05), 'plank', .01), 'urushi'); [P((x+(i-1)*.077, y-.118, .60), (.007, .007, .50), 0) for i in range(3)]; [P((x, y-.118, .42+.12*i), (.23, .007, .007), 0, along=0) for i in range(4)]
AND = [(-1.95, 1.75), (1.92, 1.95), (-3.6, .75)]; [andon(*p) for p in AND]
# 裁縫箱と鋏、花
P((3.05, 1.35, .13), (.34, .26, .24), .008); [g['bronze'].append(box((3.05, 1.215, z), (.05, .012, .016), 'bronze', .002, sc=.5)) for z in (.08, .18)]; ware(sweep('s', [ring(3.05, 1.35, z, r, 10) for z, r in ((.25, .05), (.28, .06), (.31, .04), (.32, .01))], M('plank')), 'beni')
new = []
for m, ps in g.items():
    if m == 'plank': half = len(ps)//2; parts = [('A', ps[:half]), ('B', ps[half:])]
    else: parts = [('', ps)]
    for s_, p_ in parts: o = join(p_, f'Dre{m.capitalize()}{s_}__{m}'); new.append(o)
print([(o.name, tris([o])) for o in new]); assert max(tris([o]) for o in new) < 19900
bpy.ops.object.select_all(action='DESELECT'); [(o.select_set(True), setattr(o.data, 'name', o.name)) for o in new]; bpy.ops.export_scene.gltf(filepath=f'{OUT}/dress.glb', use_selection=True, export_image_format='NONE', export_animations=False)
BH = {o.name: (lambda c: ((c.max(0)+c.min(0))/2, c.max(0)-c.min(0)))(np.array([v.co for v in o.data.vertices])) for o in new}
open(f'{ROOT}/rbx/src/shared/Dress.luau', 'w').write('-- tools/rbx_dress.py が作る。着物を見る座敷。原点は人の立つ所\nreturn { mesh = {\n'+''.join(f'{n.split("__")[0]} = {{ "{n.split("__")[1]}", '+', '.join(f'{v:.4f}' for v in (*c, *s))+' },\n' for n, (c, s) in BH.items())+'}, at = { 0, 130, 0 }, set = { Dress = { '+', '.join('"'+n.split('__')[0]+'"' for n in BH)+' } }, andon = { '+', '.join('{ %.2f, %.2f, .62 }' % p for p in AND)+' } }\n')
if LOOK:
    for k, o in K.items(): o.location = (0, 0, -100)
    m_ = M('mono'); from mathutils import Matrix
    a0 = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{ROOT}/art/mesh/'+os.environ.get('WHO', 'itono')+'.glb')
    for o in set(bpy.data.objects)-a0:
        if o.parent is None: o.rotation_mode = 'XYZ'; o.scale = [k*1.7/max(.01, 1) for k in o.scale] if o.dimensions.z < 1.2 else o.scale
        if o.type == 'EMPTY' or o.name.startswith('Icosphere'): o.hide_render = True
    b = bpy.data.materials.get('glow')
    if b: [setattr(n.inputs['Emission Strength'], 'default_value', 1.6) for n in b.node_tree.nodes if n.type == 'BSDF_PRINCIPLED']
    pt = lambda p, e, c, r=.1: (lambda l: (setattr(l, 'energy', e), setattr(l, 'color', c), setattr(l, 'shadow_soft_size', r), (lambda o: (setattr(o, 'location', p), bpy.context.collection.objects.link(o)))(bpy.data.objects.new('p', l))))(bpy.data.lights.new('p', 'POINT'))
    [pt((x, y-.25, .75), 26, (1, .62, .32)) for x, y in AND]; pt((-1.6, -2.6, 2.5), 90, (1, .84, .66), .3); pt((1.9, -2., 2.3), 60, (1, .70, .45), .3)
    render(f'{WORK}/dress.jpg' if 'WORK' in globals() else os.environ['WORK']+'/dress.jpg', (-.35, -4.1, 1.15), (0, 0, .93), 25.6, (1170, 540), 24, (.10, .09, .085))
