"""灯ノ里の部品 art/rbx/village.glb と、置き場所 rbx/src/shared/Village.luau。広場と道の部品・質感をそのまま使う。
奥（社）= +y、門（狩りへの出口）= -y。--look で絵にする（VIEW=a,b,c,d）。"""
import json
import sys, os
DRAW = '--look' in sys.argv; sys.argv = [a for a in sys.argv if a != '--look']
from rbx_path import *
import bmesh
random.seed(33); rng = np.random.default_rng(33); base = set(K)
# 質感：荒壁・藍の布・鉄
pl = nz(60)*.5+nz(7)*.35+nz(1.2)*.25; ck = np.clip(1-np.abs(nz(22)+.4*nz(8))*16, 0, 1)*(nz(40) > .3); st = np.clip(nz(1.1, 9)-2.2, 0, 1); save('plaster', (np.array([104, 128, 146])*(1+.12*pl)[..., None])*(1-.45*ck)[..., None]+st[..., None]*np.array([40, 60, 70]), .9, 6)
gr = raw('ground'); ea = cv2.GaussianBlur(np.pad(gr.astype(np.float32), ((64, 64), (64, 64), (0, 0)), mode='wrap'), (0, 0), 9)[64:-64, 64:-64]*.55+gr*.20; ea = ea*(1+.10*nz(24)+.07*nz(2.2))[..., None]*np.array([.88, .98, 1.06])
yy = np.arange(S)/S*2*math.pi; ex = np.abs(np.arange(S)/S-.5)*2; wv = lambda k: sum(np.sin(yy*n+k*n)/n for n in (2, 3, 5, 7))*.05; al = np.where(np.arange(S)[None] < S/2, 1, 0); lim = .80+np.where(al, wv(1.)[:, None], wv(4.)[:, None]); al = np.clip((lim-ex[None]+nz(5)*.05)/.13, 0, 1)*255; save('earth', ea, .97, 6, cv2.GaussianBlur(al.astype(np.float32), (0, 0), 1.5))      # 踏み固めた土。両端は落ち葉に溶ける
save('indigo', cv2.cvtColor(cv2.cvtColor(np.clip(raw('cloth'), 0, 255).astype(np.uint8), cv2.COLOR_BGR2GRAY), cv2.COLOR_GRAY2BGR)*np.array([.62, .42, .30])*.8, .92, 5)
save('iron', np.array([62, 60, 60])*(1+.22*nz(3)+.15*nz(30))[..., None]+np.clip(nz(16)-1.1, 0, 1)[..., None]*np.array([10, 40, 70]), .55, 5)
m = bpy.data.materials.new('glow'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Emission Color'].default_value = (1, .42, .12, 1); b.inputs['Emission Strength'].default_value = 2.2; b.inputs['Base Color'].default_value = (.8, .4, .2, 1); mats['glow'] = m
G = {}      # まとめて置く部品の組
def kit(name, **parts):
    G[name] = []
    for mt, ps in parts.items():
        if ps: k = f'{name}{mt.capitalize()}'; K[k] = join(ps, f'{k}__{mt}'); G[name].append(k)
P_ = lambda c, s, b=.01, rot=(0, 0, 0), along=2: box(c, s, 'plank', b, rot, 1.2, along)
def roof(w, d, zt, ze, mt, th=.3, sag=.09, rag=.03, hip=.14):
    """切妻（hip で妻を少し寄せる）。棟は x 方向"""
    out = []
    for s in (-1, 1):
        n, r = 18, 7; g = [(i/n*w-w/2, j/r) for j in range(r+1) for i in range(n+1)]; V = [(x*(1-hip*(1-t)), s*t*d/2, zt+(ze-zt)*t-sag*math.sin(t*math.pi)+random.uniform(-rag, rag)-q*(.6+.4*t)) for q in (0, th) for x, t in g]; m_ = (n+1)*(r+1); F = [(j*(n+1)+i, j*(n+1)+i+1, (j+1)*(n+1)+i+1, (j+1)*(n+1)+i) for j in range(r) for i in range(n)]; F += [tuple(q+m_ for q in f[::-1]) for f in F]
        e = [r*(n+1)+i for i in range(n+1)]; F += [(e[i], e[i+1], e[i+1]+m_, e[i]+m_) for i in range(n)]
        for c in (0, n): F += [(j*(n+1)+c, (j+1)*(n+1)+c, (j+1)*(n+1)+c+m_, j*(n+1)+c+m_) for j in range(r)]
        o = mesh('r', V, F, mat=M(mt)); o.data.uv_layers.new(); k = (.5, .45) if mt == 'thatch' else (.8, .8); uvs(o, (lambda u, v, c, q: (c.x*k[0], c.y*k[1]+c.z*.3)) if mt == 'thatch' else (lambda u, v, c, q: (c.y*.8+c.z*.3, c.x*.8))); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); out.append(o)
    o = sweep('rg', [[(-w/2*(1-hip)-.05+j*(w*(1-hip)+.1)/8, th*.9*math.cos(a), zt-.02+th*.62*math.sin(a)) for a in np.arange(8)*math.pi/4] for j in range(9)], M(mt)); uvs(o, lambda u, v, c, q: (c.x*.5, c.z)); return out+[o]
def gable(w, x, d, z0, zt, mt='plaster'):      # 妻の三角の壁
    o = mesh('gb', [(x-.04, -d/2, z0), (x-.04, d/2, z0), (x-.04, 0, zt), (x+.04, -d/2, z0), (x+.04, d/2, z0), (x+.04, 0, zt)], [(0, 2, 1), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], mat=M(mt), smooth=False); o.data.uv_layers.new(); cube(o, 1.4); return o
def window(x, y, z, w, h, wood, glow, nx=5, nz_=3, out=-1):      # 障子の灯りと格子
    glow.append(box((x, y+.02*-out, z), (w, .02, h), 'glow', 0)); wood += [P_((x+(i/nx-.5)*w, y+out*.02, z), (.025 if 0 < i < nx else .07, .03 if 0 < i < nx else .07, h+.07), 0) for i in range(nx+1)]+[P_((x, y+out*.02, z+(j/nz_-.5)*h), (w+.07, .026 if 0 < j < nz_ else .07, .022 if 0 < j < nz_ else .07), 0, along=0) for j in range(nz_+1)]
def house(name, W, D, H, zt, mt, over, windows, door, th, stones=False):
    wood, wall, glow, stone = [], [], [], []; fy = -D/2
    stone += [box((0, y, .10), (W+.3, .34, .26), 'stone', .03, sc=1.2) for y in (-D/2, D/2)]+[box((x, 0, .10), (.34, D+.3, .26), 'stone', .03, sc=1.2) for x in (-W/2, W/2)]; n = max(2, round(W/1.6))
    wood += [P_((-W/2+i*W/n, y, H/2+.1), (.17, .17, H), .012) for i in range(n+1) for y in (-D/2, D/2)]+[P_((x, 0, H/2+.1), (.16, .16, H), .012) for x in (-W/2, W/2)]
    wood += [P_((0, y, z), (W+.5, .13, .15), .01, along=0) for y in (-D/2, D/2) for z in (H, 1.02)]+[P_((x, 0, z), (.13, D+.4, .15), .01) for x in (-W/2, W/2) for z in (H, 1.02)]
    def boards(x0, x1, y, side=False, z1=1.0):
        k = max(1, int((x1-x0)/.23)); return [P_(((y, x0+(i+.5)*(x1-x0)/k) if side else (x0+(i+.5)*(x1-x0)/k, y))+((z1+.2)/2,), ((.04, (x1-x0)/k*.95) if side else ((x1-x0)/k*.95, .04))+(z1-.16,), 0, (0, 0, 0)) for i in range(k)]
    for x in (-W/2, W/2): wood += boards(-D/2, D/2, x, True); wall += [box((x, 0, (H+1)/2), (.08, D-.1, H-1.05), 'plaster', 0, sc=1.4), gable(W, x, D*.94, H, zt-th*1.3)]
    wood += boards(-W/2, W/2, D/2); wall.append(box((0, D/2, (H+1)/2), (W-.1, .08, H-1.05), 'plaster', 0, sc=1.4))
    d0, d1 = door; edges = sorted([-W/2, d0, d1, W/2]); wood += [P_((x, fy, H/2), (.13, .15, H-.1), .01) for x in (d0, d1)]+[P_(((d0+d1)/2, fy, 2.02), (d1-d0+.2, .15, .12), .01, along=0)]
    for a, c in ((-W/2, d0), (d1, W/2)):
        if c-a < .3: continue
        wood += boards(a, c, fy); ws = [w for w in windows if a <= w[0] <= c]; cur = a
        for x, w, h in ws: wall += [box(((cur+x-w/2)/2, fy, (H+1)/2), (max(.02, x-w/2-cur), .08, H-1.05), 'plaster', 0, sc=1.4)]; cur = x+w/2; window(x, fy-.03, 1.12+h/2, w, h, wood, glow); z = 1.12+h; H-z > .15 and wall.append(box((x, fy, (z+H)/2), (w, .08, H-z), 'plaster', 0, sc=1.4))
        wall.append(box(((cur+c)/2, fy, (H+1)/2), (max(.02, c-cur), .08, H-1.05), 'plaster', 0, sc=1.4))
    wall.append(box(((d0+d1)/2, fy, (2.06+H)/2), (d1-d0, .08, H-2.06), 'plaster', 0, sc=1.4))
    w = (d1-d0)/2      # 引き戸：片方が少し開き、中の灯りが漏れる
    for q, y in ((0, fy+.02), (1, fy+.07)): cx = d0+w*(q+.5)+(-.22 if q else 0); wood += [P_((cx+(i/6-.5)*w, y, 1.12), (.05 if i in (0, 6) else .022, .035, 1.75), 0) for i in range(7)]+[P_((cx, y, z), (w, .04, .08), 0, along=0) for z in (.26, .92, 1.98)]+[P_((cx, y+.01, .58), (w-.04, .02, .62), 0)]
    glow.append(box(((d0+d1)/2, fy+.16, 1.46), (d1-d0-.05, .02, 1.02), 'glow', 0)); wood += [P_((0, fy-.42, .34), (W*.98, .8, .06), .01, along=0)]+[P_((-W/2+.2+i*(W-.4)/3, fy-.74, .17), (.1, .1, .32), 0) for i in range(4)]
    rf = roof(W+over*2, D+over*2+.3, zt, H+.05, mt, th, *((.03, .012, 0) if stones else (.10, .035, .14)))
    if stones:      # 板葺きの石置き屋根
        for s in (-1, 1):
            for t in (.35, .68, .93): z = zt+(H+.05-zt)*t; wood.append(P_((0, s*t*(D/2+over+.15), z+.04), (W+over*2, .06, .05), 0, along=0)); stone += [box((-W/2+random.uniform(-.1, .1)+i*W/5, s*t*(D/2+over+.15)-s*.10, z+.14), (random.uniform(.2, .3), random.uniform(.18, .26), random.uniform(.12, .18)), 'stone', .04, (0, 0, random.uniform(0, 3)), .6) for i in range(6)]
    kit(name, **{'plank': wood+(rf if mt == 'plank' else []), 'plaster': wall, 'glow': glow, 'stone': stone, 'thatch': rf if mt == 'thatch' else []})
house('Minka', 6.6, 4.8, 2.5, 5.5, 'thatch', .75, [(-2.2, 1.3, .8), (2.3, 1.1, .8)], (-.75, .95), .38); house('Machi', 5.4, 4.4, 2.6, 3.9, 'plank', .6, [(1.35, 1.9, .95)], (-2.0, -.4), .10, True)
# 提灯：和紙の灯りに竹の輪。吊り元が原点
pr = [(-.62, .09), (-.58, .135), (-.50, .165), (-.40, .178), (-.30, .165), (-.22, .135), (-.18, .09)]; at_ = lambda z, k=1.: float(np.interp(z, [p[0] for p in pr], [p[1] for p in pr]))*k
bd = sweep('lb', [ring(0, 0, z, r, 16) for z, r in pr], M('glow')); rb_ = [sweep('r', [ring(0, 0, z+d, at_(z)*q, 14) for d, q in ((-.007, 1.), (0, 1.055), (.007, 1.))], M('plank'), cap=False) for z in np.linspace(-.57, -.23, 7)]; kit('Lamp', glow=[bd], plank=rb_+[sweep('c', [ring(0, 0, z, r, 14) for z, r in q], M('plank')) for q in (((-.665, .10), (-.61, .105)), ((-.185, .105), (-.13, .10)))]+[P_((0, 0, -.065), (.012, .012, .14), 0)])
# 里の門：太い柱に小屋根。左右に提灯の掛け竿（全部で三十一）
wd = [P_((q*2.6, 0, 2.1), (.42, .42, 4.3), .03) for q in (-1, 1)]+[P_((q*2.6, 1.3, 1.6), (.24, .24, 3.2), .02) for q in (-1, 1)]+[P_((q*2.6, .65, z), (.16, 1.5, .18), .01) for q in (-1, 1) for z in (1., 2.8)]+[P_((0, 0, 3.35), (6.6, .26, .36), .02, along=0), P_((0, 0, 4.1), (6.9, .3, .4), .02, along=0), P_((0, -.05, 3.72), (1.5, .08, .52), .01, along=0)]
for q in (-1, 1):      # 開いた扉
    wd += [P_((q*2.32, .3+(i+.5)*.26, 1.55), (.06, .25, 2.9), 0) for i in range(8)]+[P_((q*2.27, 1.33, z), (.05, 2.1, .16), 0) for z in (.6, 1.6, 2.6)]
    wd += [P_((q*x, 0, 1.75), (.18, .18, 3.5), .015) for x in (6.2, 9.8)]+[P_((q*6.3, 0, z), (7.4, .11, .13), .01, along=0) for z in (3.4, 2.45)]
    wd += [P_((q*(3.0+i*.27), .12+random.uniform(-.02, .02), .95+random.uniform(-.06, .06)), (.24, .07, 2.0), 0, (0, random.gauss(0, .012), 0)) for i in range(30)]+[P_((q*7.0, .2, z), (8.2, .08, .12), 0, along=0) for z in (.5, 1.5)]
kit('Mon', plank=wd+roof(7.6, 2.5, 5.05, 4.35, 'plank', .10, .02, .01, 0)+[P_((x, 0, 4.42), (.14, 1.9, .16), .01) for x in (-2.6, 0, 2.6)], stone=[box((q*2.6, 0, .05), (.75, .75, .3), 'stone', .05) for q in (-1, 1)])
# 鍛冶場：吹き放ちの小屋に、火床・ふいご・金床・水槽
wd = [P_((x, y, 1.45), (.2, .2, 2.9), .015) for x in (-3, 0, 3) for y in (-2.2, 2.2)]+[P_((0, y, 2.85), (6.7, .16, .2), .01, along=0) for y in (-2.2, 2.2)]+[P_((x, 0, 2.95), (.16, 5., .2), .01) for x in (-3, 0, 3)]
wd += [P_((-3+(i+.5)*6/25, 2.2, 1.35), (.23, .05, 2.6), 0, (0, random.gauss(0, .008), 0)) for i in range(25)]+[P_((-3, -.3+(i+.5)*2.5/11, 1.35), (.05, .22, 2.6), 0) for i in range(11)]+[P_((-2.35, 1.0, .5), (.62, 1.5, .75), .02), P_((-2.35, .15, .5), (.06, .3, .06), 0), P_((2.3, 1.95, 1.3), (1.5, .06, .1), 0, along=0), P_((2.3, 1.95, 1.75), (1.5, .06, .1), 0, along=0)]+[P_((1.9, -1.35, .3), (1.1, .5, .06), 0, along=0)]+[P_((1.9, -1.35+q*.25, .42), (1.1, .05, .34), 0, along=0) for q in (-1, 1)]+[P_((1.9+q*.55, -1.35, .42), (.05, .5, .34), 0) for q in (-1, 1)]
fo = [box((-.9, 1.35, .42), (1.7, 1.15, .84), 'plaster', .05, sc=1.2), box((-.9, 1.85, 1.6), (1.5, .3, 1.6), 'plaster', .06, sc=1.2), box((-.9, 1.55, 2.6), (1.1, .8, .6), 'plaster', .08, sc=1.2)]
ir = [box((0, 0, .64), (.24, .52, .2), 'iron', .02, sc=.6), box((0, .04, .5), (.14, .28, .12), 'iron', .01, sc=.6)]+[box((1.75+i*.28, 1.88, 1.52), (.035, .02, 1.0), 'iron', .004, (0, .04*(i-2), 0), .6) for i in range(5)]+[box((.75, .9, .1), (.05, .05, .9), 'iron', .01, (1.2, 0, .4), .6)]
an = sweep('an', [ring(0, 0, z, r, 16) for z, r in ((0, .34), (.1, .30), (.46, .29))], M('bark'))
kit('Forge', plank=wd+roof(7.4, 6., 4.15, 2.95, 'plank', .10, .03, .012, 0), plaster=fo, iron=ir, bark=[an], glow=[box((-.9, 1.25, .86), (.75, .5, .08), 'glow', .03, (0, 0, .1))]+[box((-.9+random.uniform(-.3, .3), 1.25+random.uniform(-.2, .2), .91), (.12, .1, .08), 'glow', .02, (random.random(), 0, random.random()*3)) for _ in range(9)], stone=[box((x, y, .02), (.5, .5, .2), 'stone', .04) for x in (-3, 0, 3) for y in (-2.2, 2.2)])
# 茶屋の前：のれん・縁台・傘・看板。高札・井戸・小さな社・桶・俵・柵
def cloth(x0, x1, z0, z1, y, mt, cuts=3, wave=.05):
    out = []
    for c in range(cuts):
        a, b_ = x0+(x1-x0)*c/cuts+.015, x0+(x1-x0)*(c+1)/cuts-.015; V = [(a+(b_-a)*i/5, y+wave*(j/6)**1.3*math.sin(i*1.2+c*2+j*.4), z1+(z0-z1)*j/6) for j in range(7) for i in range(6)]; F = [(j*6+i, j*6+i+1, (j+1)*6+i+1, (j+1)*6+i) for j in range(6) for i in range(5)]; o = mesh('c', V, F+[f[::-1] for f in F], mat=M(mt)); o.data.uv_layers.new(); uvs(o, lambda u, v, q, n: (q.x/1.4, q.z/1.4)); out.append(o)
    return out
be = lambda x, y: [P_((x, y, .42), (1.7, .5, .05), .01, along=0)]+[P_((x+a*.72, y+c*.18, .2), (.07, .07, .42), 0) for a in (-1, 1) for c in (-1, 1)]
rd = lambda x, y: box((x, y, .455), (1.3, .54, .03), 'torii', .01, sc=1.); um = [mesh('um', [(0, 0, 2.75)]+[(1.35*math.cos(a), 1.35*math.sin(a), 2.18) for a in np.arange(16)*math.pi/8], [(0, i+1, (i+1) % 16+1) for i in range(16)]+[((i+1) % 16+1, i+1, 0) for i in range(16)], mat=M('torii'), smooth=False)]; um[0].data.uv_layers.new(); cube(um[0], 1.6); um[0].location = (-3.1, -3.3, -.1)
kit('Tea', indigo=cloth(-2.15, -.25, 1.5, 2.12, -2.36, 'indigo'), torii=[rd(1.4, -1.75), rd(-2.9, -2.95)]+um, plank=be(1.4, -1.75)+be(-2.9, -2.95)+[P_((-1.2, -2.36, 2.14), (2.2, .04, .04), 0, along=0), P_((-3.1, -3.3, 1.35), (.05, .05, 2.7), 0), P_((2.75, -2.3, .75), (.55, .08, 1.3), .01), P_((2.75, -2.3, .1), (.7, .4, .12), 0)])
kit('Board', plank=[P_((x, 0, 1.2), (.13, .13, 2.4), .01) for x in (-1.1, 1.1)]+[P_((0, .02, 1.35), (2.2, .06, 1.15), .01, along=0)]+roof(2.9, .9, 2.65, 2.4, 'plank', .05, .0, .004, 0), hito=[], plaster=[box((x, -.03, z), (w, .012, h), 'plaster', 0, (0, r, 0), 3) for x, z, w, h, r in ((-.72, 1.45, .42, .6, .02), (-.2, 1.38, .46, .66, -.03), (.33, 1.5, .4, .52, .04), (.8, 1.3, .36, .5, -.02))])
wl = [box((.62*math.cos(a), .62*math.sin(a), z), (.2, .36, .24), 'stone', .03, (0, 0, a), .8) for z in (.1, .34, .58) for a in np.arange(12)*math.pi/6+(z > .3)*.26]; kit('Well', stone=wl, plank=[P_((x, 0, 1.15), (.12, .12, 2.3), .01) for x in (-.95, .95)]+[P_((0, 0, 2.0), (2.1, .09, .09), 0, along=0)]+roof(2.6, 1.7, 2.75, 2.28, 'plank', .05, .0, .006, 0)+[P_((0, 0, 1.42), (.02, .02, 1.1), 0), sweep('b', [ring(0, 0, z, r, 12) for z, r in ((.62, .14), (.9, .17))], M('plank'))])
kit('Hokora', stone=[box((0, 0, .25), (1.9, 1.7, .5), 'stone', .04), box((0, -1.05, .12), (1.2, .45, .24), 'stone', .03)], plank=[P_((x, y, 1.2), (.12, .12, 1.4), .01) for x in (-.6, .6) for y in (-.5, .5)]+[P_((0, .5, 1.2), (1.2, .05, 1.35), 0), P_((-.6, 0, 1.2), (.05, 1., 1.35), 0), P_((.6, 0, 1.2), (.05, 1., 1.35), 0)]+[P_((-.5+i*.125, -.5, 1.2), (.04, .04, 1.3), 0) for i in range(9)]+roof(2.3, 2.1, 2.75, 1.95, 'plank', .08, .06, .004, 0), torii=[box((0, -.62, 1.92), (1.5, .08, .1), 'torii', .01)])
brl = lambda x, y, s=1.: sweep('b', [ring(x, y, z*s, r*s, 14) for z, r in ((0, .26), (.35, .31), (.7, .28))], M('plank')); kit('Oke', plank=[brl(0, 0), brl(.66, .12, .9), brl(.3, .55, 1.05)])
tw = lambda x, y, z: (lambda o: (setattr(o, 'location', (x, y, z)), o)[1])(sweep('t', [[(q, r*math.cos(a), r*math.sin(a)) for a in np.arange(12)*math.pi/6] for q, r in ((-.42, .20), (-.36, .25), (-.12, .25), (-.1, .235), (-.08, .25), (.1, .25), (.12, .235), (.14, .25), (.36, .25), (.42, .20))], M('thatch'))); kit('Tawara', thatch=[tw(0, y, .25) for y in (-.5, 0, .5)]+[tw(0, y, .68) for y in (-.25, .25)]+[tw(0, 0, 1.1)])
kit('Saku', bamboo=[sweep('s', [ring(-1.5+i*.19, random.uniform(-.02, .02), z, .036, 7) for z in (-.1, 1.25+random.uniform(-.06, .06))], M('bamboo')) for i in range(17)], plank=[P_((0, .05, z), (3.2, .05, .06), 0, along=0) for z in (.35, .95)])
st_ = [mesh('s', [(x, y, .015) for y in np.linspace(-5, 5, 11) for x in np.linspace(-3.4, 3.4, 7)], [(j*7+i, j*7+i+1, j*7+i+8, j*7+i+7) for j in range(10) for i in range(6)], mat=M('earth'))]; st_[0].data.uv_layers.new(); uvs(st_[0], lambda u, v, c, n: (c.x/6.8+.5, c.y/10)); kit('Street', earth=st_)
# 六郎太の槌（手に持たせる。握りが原点、頭は前=-y…画面側で合わせる）
kit('Hammer', plank=[P_((0, 0, .12), (.03, .035, .46), .004)], iron=[box((0, 0, .36), (.075, .20, .085), 'iron', .008, sc=.4)])
new = [K[k] for k in K if k not in base]; print([(o.name, len(o.data.polygons)) for o in new]); assert tris(new) and max(tris([o]) for o in new) < 19900
bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in new]; bpy.ops.export_scene.gltf(filepath=f'{OUT}/village.glb', use_selection=True, export_image_format='NONE', export_animations=False)
BV = {o.name: (lambda c: ((c.max(0)+c.min(0))/2, c.max(0)-c.min(0)))(np.array([v.co for v in o.data.vertices])) for o in new}
# ---------------- 置き場所
L3, SOL, LIT = [], [], []; put = lambda n, x, y, z=0., yaw=0., tilt=0., s=1.: L3.append((n, round(x, 2), round(y, 2), round(z, 2), round(yaw % 360, 1), round(tilt, 1), round(s, 2)))
def solid(x, y, yaw, sx, sy, h): SOL.append((round(x, 2), round(y, 2), round(yaw % 360, 1), sx, sy, h))
def lamp(x, y, z, light=0, br=1., s=1.):
    put('Lamp', x, y, z, random.uniform(0, 360), random.gauss(0, 2), s); light and LIT.append((round(x, 2), round(y, 2), round(z-.4*s, 2), light, br))
def loc(x, y, yaw, a, b): c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw)); return x+a*c-b*s, y+a*s+b*c
def home(n, x, y, yaw, lit=True):
    put(n, x, y, -.02, yaw); W, D = (6.6, 4.8) if n == 'Minka' else (5.4, 4.4); solid(x, y, yaw, W+.2, D+.2, 5); a, b_ = loc(x, y, yaw, 1.25 if n == 'Minka' else -.1, -D/2-.52); lamp(a, b_, 2.42, 15 if lit else 0, 1.1)
for y in (-75, -25, 25, 75): put('PathG', 0, y, -.03)
for y in np.arange(-31, 26, 10): put('Street', 0, y, 0)
MON = (0, -25); put('Mon', *MON); hang = [(q*x, z) for q in (-1, 1) for x in np.linspace(3.5, 9.3, 7) for z in (3.36,)]+[(q*x, z) for q in (-1, 1) for x in np.linspace(4.3, 8.5, 4) for z in (2.41,)]+[(x, 3.2) for x in np.linspace(-1.95, 1.95, 9)]; assert len(hang) == 31, len(hang)
for i, (x, z) in enumerate(hang): lamp(x, MON[1]-.02, z, 0, 1, .92)
for x, z in ((-6.4, 2.7), (0, 3.1), (6.4, 2.7)): LIT.append((x, MON[1]+.9, z, 22, 1.8))
SMITH = (-8.4, -6.5, 90); put('Forge', *SMITH[:2], 0, SMITH[2]); FIRE = loc(*SMITH, -.9, 1.0); LIT.append((round(FIRE[0], 2), round(FIRE[1], 2), 1.3, 20, 2.4))
for a, b_, sx, sy, h in ((0, 2.2, 6.2, .3, 3), (-3, .95, .3, 2.6, 3), (-.9, 1.5, 1.8, 1.3, 2), (-2.35, 1, .8, 1.6, 1.2), (0, 0, .7, .7, 1), (1.9, -1.35, 1.2, .6, .8), (-3, -2.2, .3, .3, 3), (0, -2.2, .3, .3, 3), (3, -2.2, .3, .3, 3)): solid(*loc(*SMITH, a, b_), SMITH[2], sx, sy, h)
TEA = (8.6, -1.5, -90); home('Machi', *TEA); put('Tea', TEA[0], TEA[1], 0, TEA[2]); lamp(*loc(*TEA, -2.5, -2.75), 2.35, 0); lamp(*loc(*TEA, 2.5, -2.75), 2.35, 0)
for a, b_, sx, sy in ((1.4, -1.75, 1.7, .5), (-2.9, -2.95, 1.7, .5), (2.75, -2.3, .7, .4)): solid(*loc(*TEA, a, b_), TEA[2], sx, sy, .6)
for n, x, y, w in (('Minka', 9.0, -16.6, -86), ('Machi', -8.7, -15.6, 93), ('Minka', -9.0, 3.4, 88), ('Machi', 8.8, 6.8, -94), ('Minka', 9.2, 14.8, -90), ('Machi', -8.6, 11.8, 90), ('Minka', -9.4, 20.0, 84)): home(n, x, y, w)
for n, x, y, w in (('Minka', 17.2, -10, -90), ('Minka', -17.6, -3.5, 92), ('Minka', 17.8, 10.5, -84), ('Minka', -17.4, 13.5, 95)): put(n, x, y, .2, w)      # 奥の家は霧の影
put('Board', 4.0, -19.4, 0, -52); solid(4.0, -19.4, -52, 2.4, .4, 2.4); put('Well', -3.9, 7.6, 0, 12); solid(-3.9, 7.6, 12, 1.7, 1.5, 1.2)
put('Torii', 0, 25.5, 0, 0, .6, 1.05); [solid(q*1.7, 25.5, 0, .5, .5, 4) for q in (-1, 1)]; put('Hokora', 0, 33.5, 0, 0, 0, 1.25); solid(0, 33.5, 0, 2.6, 2.4, 3)
for y in (27.8, 31.0):
    for q in (-1, 1): put('Toro', q*2.1, y, -.03, random.uniform(0, 60), random.gauss(0, 2), .95); solid(q*2.1, y, 0, .6, .6, 2); LIT.append((q*2.1, y, 1.27, 11, 1.))
put('Jizo', 3.0, 23.6, -.02, -30); put('Jizo', 3.6, 24.1, -.02, -34, 0, .85)
y = -23.4
while y < 33:      # 通りの真ん中に、すり減った敷石
    x = -.8
    while x < .7: i = random.randrange(3); w = (.62, .85, .74)[i]; random.random() > (.10 if y > 24 else .24) and put(f'Slab{i}', x+w/2, y+random.uniform(-.06, .06), -.05+random.uniform(-.02, .015), random.gauss(0, 5), random.gauss(0, 1)); x += w+.05
    y += .8
for x, y, w in ((-5.2, -11.4, 10), (5.0, 10.6, 0), (-5.6, 16.0, 80), (11.4, -21.4, 30)): put('Oke', x, y, 0, w); solid(x+.3, y+.2, 0, 1.2, 1.1, .8)
for x, y, w in ((-5.0, -1.2, 80), (5.6, -12.0, 95), (6.0, 20.4, 20)): put('Tawara', x, y, 0, w); solid(x, y, w, 1., 1.6, 1.2)
for x, y, w in ((-5.3, -20.2, 85), (5.2, 3.0, 88)): put('Logs', x, y, 0, w, 0, .95); solid(x, y, w, 1.6, 1.5, 1.)
for x, y, w in ((-6.4, -11.2, 90), (6.4, -8.0, 90), (6.5, 2.6, 90), (-6.5, 7.9, 90), (6.6, 19.4, 90), (-6.4, 24.5, 90), (6.5, 24.0, 90), (-5.2, 27.4, 60), (5.2, 27.4, -60)): put('Saku', x, y, 0, w); solid(x, y, w, 3.2, .3, 1.3)
WALK = dict(clear=[(-6.6, -6.5, 3.4), (5.2, -1.5, 1.8), (0, 30, 4.6), (-3.4, 7.6, 2.6), (3.4, -19.4, 2.2)], corr=[(0, -23.6, 0, 28, 4.6)])
pts = []; n_ = 0
while len(pts) < 250 and n_ < 30000:
    n_ += 1; x, y = random.uniform(-25, 25), random.uniform(-46, 44)
    if -24 < y < 24.5 and abs(x) < 12.4 or y <= -24 and (abs(x) < 2.8 or abs(y+25) < 1.4 and abs(x) < 11) or y >= 24.5 and math.hypot(x, y-30) < 6.2 or any(math.hypot(x-a, y-b) < 4.6 for n, a, b, *_ in L3 if n in ('Minka', 'Machi', 'Forge')) or any((x-p)**2+(y-q)**2 < 1.1 for p, q in pts): continue
    pts.append((x, y)); put(f'Bamboo{random.randrange(3)}', x, y, -.05, random.uniform(0, 360), random.gauss(0, 2.8), random.uniform(.8, 1.2))
for _ in range(26): x = random.choice((-1, 1))*random.uniform(5.6, 7.); y = random.uniform(-22, 23); any(math.hypot(x-a, y-b) < 3.2 for n, a, b, *_ in L3 if n in ('Minka', 'Machi', 'Forge', 'Saku')) or put('RockB', x, y, .02, random.uniform(0, 360), 0, random.uniform(.3, .7))
ROPES = []      # 通りの上に渡した、提灯の綱（門の三十一とは別）
for y, x0 in ((-13.4, 5.3), (-4.6, 4.7), (4.6, 4.9), (13.4, 5.3), (21.6, 4.9)):
    r = []
    for i in range(9):
        u = i/8*2-1; x = u*x0; z = 3.15+.5*u*u; r.append((round(x, 2), y, round(z, 2)))
        if 0 < i < 8: lamp(x, y, z-.03, 0, 1, .74)
    ROPES.append(r); LIT.append((0, y, 2.5, 26, 1.7))
NPC = dict(tomori=(-2.2, -20.6, 0, -16), rokurota=(*[round(v, 2) for v in loc(*SMITH, .28, .66)], *[round(v, 2) for v in SMITH[:2]]), hatsu=(5.0, -.4, 0, .2))
q = lambda l: '{ '+', '.join('{ '+', '.join(map(str, r))+' }' for r in l)+' }'
open(f'{ROOT}/rbx/src/shared/Village.luau', 'w').write('-- tools/rbx_village.py が作る。部品, x, y(奥), z(高さ), 向き, 傾き, 大きさ（m・度）\nreturn { spawn = { 0, 3 }, gate = { 0, -23 }, board = { 3.5, -18.8 }, lamps = 31, forge = { %.2f, %.2f }, anvil = { %.2f, %.2f },\nclear = %s,\ncorr = %s,\n-- x, y, 向き, 幅, 奥行き, 高さ\nsolid = %s,\n-- x, y, z, 届く距離(stud), 明るさ\nlights = %s,\n-- 提灯の綱\nropes = { %s },\n-- 立つ所, 見ている所\nnpc = { %s },\nset = { %s },\nmesh = {\n' % (*FIRE, *SMITH[:2], q(WALK['clear']), q(WALK['corr']), q(SOL), q(LIT), ', '.join(q(r) for r in ROPES), ', '.join('%s = { %s }' % (k, ', '.join(map(str, v))) for k, v in NPC.items()), ', '.join('%s = { %s }' % (k, ', '.join(f'"{p}"' for p in v)) for k, v in G.items()))+''.join('%s = { %s },\n' % (o.name.split('__')[0], ', '.join([repr(o.name.split('__')[1]).replace(chr(39), chr(34))]+['%.4f' % z for z in (*BV[o.name][0], *BV[o.name][1])])) for o in new)+'}, list = {\n'+'\n'.join('{ "%s", %s },' % (l[0], ', '.join(map(str, l[1:]))) for l in L3)+'\n} }\n'); print('置いた数', len(L3), '部品', sum(len(G.get(l[0], (1,))) for l in L3), '竹', len(pts), '灯り', len(LIT))
if DRAW:
    from mathutils import Matrix
    for o in list(K.values()): o.location = (0, 0, -100)
    pair = {'Torii': ('ToriiD',), **{f'Bamboo{k}': (f'Leaves{k}',) for k in range(3)}, 'Jizo': ('JizoB',), 'Logs': ('LogsT',)}
    for n, x, y, z, yw, t, s in L3:
        for k in (G.get(n) or (n, *pair.get(n, ()))): o = K[k].copy(); bpy.context.collection.objects.link(o); o.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(yw), 4, 'Z') @ Matrix.Rotation(math.radians(t), 4, 'X') @ Matrix.Scale(s, 4)
    v = os.environ.get('VIEW', 'a'); c, t, lens = dict(a=((1.2, 6.5, 2.6), (0, -20, 1.8), 24), b=((-1.5, -9.5, 2.2), (-8.6, -6.2, 1.2), 24), c=((1.0, 1.4, 2.2), (8.6, -2.0, 1.3), 24), d=((.6, 12, 2.4), (0, 32, 2.0), 24), e=((1.5, -14, 2.4), (-.6, -25, 2.6), 24)).get(v, ((0, 0, 2), (0, 9, 2), 24))
    if os.environ.get('CAM'): c, t, lens = json.loads(os.environ['CAM'])
    for n, (x, y, a, b_) in NPC.items():
        a0 = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{ROOT}/art/mesh/{n}.glb')
        for o in set(bpy.data.objects)-a0:
            if o.parent is None: o.location = (x, y, 0); o.rotation_mode = 'XYZ'; o.rotation_euler = (0, 0, math.atan2(a-x, -(b_-y))); o.scale = [k*dict(tomori=1.56, rokurota=1.70, hatsu=1.44)[n]/max(.01, 1) if o.dimensions.z < 1.2 else k for k in o.scale]
            if o.type == 'EMPTY' or o.name.startswith('Icosphere'): o.hide_render = True
    for x, y, z, r_, br in LIT:
        if math.hypot(x-c[0], y-c[1]) < 34: l = bpy.data.lights.new('p', 'POINT'); l.energy = br*r_*3.2; l.color = (1, .55, .25); l.shadow_soft_size = .3; o = bpy.data.objects.new('p', l); o.location = (x, y, z); bpy.context.collection.objects.link(o)
    light('AREA', (c[0]-8, c[1]+4, 26), (t[0], t[1], 0), 5200, (.70, .85, .95), 18); sc = bpy.context.scene; sc.cycles.transparent_max_bounces = 24
    render(f'{os.environ["WORK"]}/village_{v}.jpg', c, t, lens, (900, 510), 10, (.13, .16, .17))
