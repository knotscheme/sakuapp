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
# 露店の日除け（褪せた柿色と生成りの縞）と、売り物の色をまとめた一枚（4×4 のます）
cl = cv2.cvtColor(np.clip(raw('cloth'), 0, 255).astype(np.uint8), cv2.COLOR_BGR2GRAY)[..., None]/110.; bn = ((np.arange(S)*8//S) % 2 == 0)[None, :, None]; save('shima', np.clip(cl, .8, 1.15)*np.where(bn, np.array([52, 84, 148.]), np.array([146, 172, 186.]))*(1+.10*nz(30))[..., None], .92, 5)
WARE = dict(shiro=(196, 208, 212), nin=(40, 104, 206), ha=(52, 104, 66), kaki=(34, 92, 196), ai=(104, 66, 40), beni=(52, 50, 158), kami=(168, 194, 206), kawa=(96, 122, 140), urushi=(28, 30, 78), kome=(178, 202, 210), kin=(70, 138, 176), nasu=(66, 36, 48), kago=(74, 118, 150), miso=(48, 78, 116), mizu=(120, 124, 92), sumi=(34, 34, 36), sakura=(168, 160, 208))
at = np.zeros((S, S, 3)); q4 = S//4
for i, c in enumerate(WARE.values()): v, u = divmod(i, 4); at[v*q4:(v+1)*q4, u*q4:(u+1)*q4] = c
save('mono', at*(1+.10*nz(9)+.07*nz(1.6))[..., None], .8, 3)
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
# ---- 露店と、暮らしの道具
def ware(o, c, k=.5):      # 売り物の色を塗る。ますの中だけに収める
    o = o if isinstance(o, list) else [o]; i = list(WARE).index(c); u0, v0 = (i % 4)/4+.03, 1-(i//4+1)/4+.03
    for p in o:
        p.data.materials.clear(); p.data.materials.append(M('mono'))
        if not p.data.uv_layers: p.data.uv_layers.new()
        uvs(p, lambda u, v, q, n: (u0+.19*(.5+.5*math.sin(q.x*9*k+q.y*5*k)), v0+.19*(.5+.5*math.sin(q.z*9*k+q.y*4*k))))
    return o
def rod_(a, b, r0, r1, n=8, m='mono'):      # a から b への先細り
    a, b = np.array(a, float), np.array(b, float); d = (b-a)/np.linalg.norm(b-a); u = np.cross(d, [0, 0, 1] if abs(d[2]) < .9 else [1, 0, 0]); u /= np.linalg.norm(u); v = np.cross(d, u)
    return sweep('rd', [[tuple(p+q*(u*math.cos(t)+v*math.sin(t))) for t in np.arange(n)*2*math.pi/n] for p, q in ((a, r0*.7), (a+(b-a)*.08, r0), (a+(b-a)*.55, (r0+r1)/2*1.04), (b, r1))], M(m))
def pot(x, y, z, pr_, c, n=14): return ware(sweep('pt', [ring(x, y, z+h, q, n) for h, q in pr_], M('mono')), c)
def bask(x, y, z, r_, h=.14): return pot(x, y, z, [(0, r_*.8), (h*.6, r_*.96), (h, r_), (h, r_*.9), (h*.45, r_*.82)], 'kago')
def stall(name, goods, extra=(), glow=()):
    wd = [P_((x, y, 1.08+(.14 if y > 0 else 0)), (.08, .08, 2.16+(.28 if y > 0 else 0)), .008) for x in (-1.25, 1.25) for y in (-.5, .5)]+[P_((0, y, 2.11+(.3 if y > 0 else 0)), (2.75, .05, .05), 0, along=0) for y in (-.5, .5)]
    wd += [P_((0, -.05+i*.2-.3, .80), (2.5, .19, .045), .006, along=0) for i in range(4)]+[P_((0, -.42, .62), (2.46, .035, .30), .004, along=0), P_((0, .32, 1.42), (2.4, .26, .035), .004, along=0)]+[P_((x, -.42, .4), (.07, .06, .78), 0) for x in (-1.18, 0, 1.18)]+[P_((x, .2, .4), (.06, .06, .78), 0) for x in (-1.18, 1.18)]
    aw = []
    for sy, y0, z0, y1, z1 in ((1, .62, 2.56, -.95, 2.12),): V = [(-1.42+2.84*i/14, y0+(y1-y0)*j/6, z0+(z1-z0)*j/6-.05*math.sin(math.pi*j/6)-.02*math.sin(i*math.pi/3.5)**2) for j in range(7) for i in range(15)]; V += [(-1.42+2.84*i/14, y1-.02, z1-.20-.03*math.sin(i*1.9)) for i in range(15)]; F = [(j*15+i, j*15+i+1, (j+1)*15+i+1, (j+1)*15+i) for j in range(7) for i in range(14)]; o = mesh('aw', V, F+[f[::-1] for f in F], mat=M('shima')); o.data.uv_layers.new(); uvs(o, lambda u, v, q, n: (q.x/2.84+.5, q.y*.5)); aw.append(o)
    kit(name, plank=wd+list(extra), shima=aw, mono=goods, glow=list(glow))
gd = []      # 畑の物
for x, y in ((-.95, -.12), (-.42, -.12), (.12, -.12), (.64, -.12), (1.02, .16), (-.7, .32)): gd += bask(x, y, .825 if y < .3 else 1.44, .23)
for i in range(7): gd += ware(rod_((-1.08+i*.045, -.30+.02*(i % 2), .95+.05*(i % 3)), (-.98+i*.03, .02, 1.02+.03*(i % 3)), .034, .012), 'shiro')+ware(rod_((-1.08+i*.045, -.30, .95+.05*(i % 3)), (-1.12+i*.05, -.42, 1.04+.05*(i % 3)), .014, .03, 6), 'ha')
for i in range(9): a = i*.7; gd += ware(rod_((-.42+.12*math.cos(a), -.12+.12*math.sin(a), .94+.012*i), (-.42-.05*math.cos(a), -.12-.05*math.sin(a), .97+.012*i), .026, .006, 7), 'nin')
sph = lambda x, y, z, r_, c, sq=.88: ware(sweep('s', [ring(x, y, z+r_*sq*math.sin(t), r_*max(.05, math.cos(t)), 9) for t in np.linspace(-1.5, 1.5, 7)], M('mono')), c)
for i in range(10): a = i*2.4; q = .13*math.sqrt(i/10); gd += sph(.12+q*math.cos(a)*1.2, -.12+q*math.sin(a)*1.2, .99+.05*(i < 4)+.012*(i % 3), .055, 'kaki')
for i in range(6): a = i*1.1; gd += ware(rod_((.64+.1*math.cos(a), -.12+.1*math.sin(a), .95+.014*i), (.64-.09*math.cos(a), -.12-.09*math.sin(a), .97+.014*i), .038, .02, 8), 'nasu')
for i in range(9): gd += ware(rod_((1.02+(i-4)*.03, .02, .95+.02*(i % 3)), (1.0+(i-4)*.034, .34, 1.02+.02*(i % 3)), .014, .012, 6), 'shiro' if i % 2 else 'ha')
for i in range(5): a = i*1.26; gd += sph(-.7+.1*math.cos(a), .32+.1*math.sin(a), 1.60, .075, 'miso', .8)
stall('Yao', gd, [P_((.55, .32, 1.52), (.5, .22, .16), .01)])
gd = []; bmb = []      # 蒸し物と団子：積んだ蒸籠、釜、皿
for x, n_ in ((-.85, 3), (-.32, 4)):
    for i in range(n_): bmb += pot(x, -.05, .83+i*.115, [(0, .215), (.012, .225), (.10, .225), (.112, .215)], 'kago', 18)
    gd += pot(x, -.05, .83+n_*.115, [(0, .225), (.03, .20), (.055, .05), (.085, .035), (.09, .01)], 'kago', 18)
gd += pot(.35, -.02, .825, [(0, .17), (.08, .24), (.18, .25), (.27, .20), (.275, .23), (.29, .23), (.29, .19), (.24, .18)], 'sumi', 18)+pot(.35, -.02, 1.05, [(0, .17), (.015, .01)], 'miso', 14)
for k_ in range(2):
    gd += ware([box((.86+k_*.02, -.22+k_*.30, .84), (.44, .22, .02), 'plank', .004)], 'urushi')
    for i in range(5):
        x = .70+k_*.02+i*.08; gd += ware(rod_((x, -.36+k_*.30, .868), (x, -.08+k_*.30, .868), .005, .005, 5), 'kago')
        for j, c in enumerate(('shiro', 'shiro', 'shiro') if k_ else ('sakura', 'shiro', 'ha')): gd += sph(x, -.14+k_*.30-j*.062, .876, .032, c, 1.)
for i in range(5): gd += pot(-.9+i*.17, .32, 1.44, [(0, .03), (.01, .035), (.06, .062), (.075, .064), (.075, .056), (.03, .04)], 'ai' if i % 2 else 'kome', 12)
stall('Mushi', gd+bmb)
gd = []      # 子どもの喜ぶ物：風車、傘、紙風船
def pinw(x, y, z, r_, c, a0): 
    o = []
    for i in range(6):
        a = a0+i*math.pi/3; u, v = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a)); V = [(x, y-.004, z), (x+u[0]*r_, y-.004, z+u[1]*r_), (x+u[0]*r_*.62+v[0]*r_*.5, y-.05, z+u[1]*r_*.62+v[1]*r_*.5)]; o.append(mesh('pw', V, [(0, 1, 2), (2, 1, 0)], mat=M('mono'), smooth=False))
    return ware(o, c)+ware(rod_((x, y+.01, z), (x, y+.03, z-.52), .006, .006, 5), 'kago')
for i in range(9): gd += pinw(-1.02+i*.255, .22-.05*(i % 2), 1.92+.10*(i % 2), .105, ('beni', 'kami', 'ai', 'kin', 'sakura')[i % 5], i*.4)
for i in range(4):
    x = -.9+i*.30; gd += ware(sweep('ks', [ring(x, -.06, .84+z, q, 12) for z, q in ((0, .02), (.05, .035), (.5, .03), (.56, .012))], M('mono')), ('beni', 'ai', 'kaki', 'nasu')[i])
for i in range(6): gd += sph(.35+(i % 3)*.24, -.28+(i//3)*.26, .92, .09, ('kami', 'beni', 'sakura', 'kin', 'ai', 'kami')[i])
for i in range(4): gd += pot(-.8+i*.4, .32, 1.44, [(0, .05), (.03, .07), (.09, .06), (.11, .03), (.16, .045), (.20, .02)], ('beni', 'kin', 'kome', 'ai')[i], 10)      # こけし
stall('Omocha', gd)
gd = []      # 反物と糸
for i in range(8): gd += ware(rod_((-1.05+i*.17, -.36, .885), (-1.05+i*.17, .14, .885), .062, .062, 12), ('ai', 'beni', 'kin', 'nasu', 'kome', 'ha', 'sakura', 'miso')[i])
for i in range(5): gd += ware(rod_((-.97+i*.2, -.34, .995), (-.97+i*.2, .12, .995), .058, .058, 12), ('kome', 'ai', 'ha', 'beni', 'kin')[i])
for i in range(10): gd += pot(.48+(i % 4)*.17, -.3+(i//4)*.17, .825, [(0, .045), (.01, .05), (.012, .03), (.11, .03), (.112, .05), (.125, .045)], ('beni', 'ai', 'kin', 'shiro', 'ha')[i % 5], 9)
for i in range(3): V = [(-.9+i*.62+a*.25, .47+.03*math.sin(a*6+i), 2.42-b*.85) for b in np.linspace(0, 1, 6) for a in np.linspace(-1, 1, 7)]; F = [(j*7+k_, j*7+k_+1, j*7+k_+8, j*7+k_+7) for j in range(5) for k_ in range(6)]; gd += ware(mesh('tn', V, F+[f[::-1] for f in F], mat=M('mono')), ('ai', 'kaki', 'nasu')[i])
stall('Tanmono', gd)
# 綴の文机：敷いた板の上に、帳面・硯・筆・巻物
gd = ware([box((x, y, z), (.30, .21, .035), 'plank', .003, (0, 0, a)) for x, y, z, a in ((-.42, .02, .50, .1), (-.41, .02, .537, -.05), (-.43, .03, .574, .18), (-.42, .02, .611, .02))], 'kami')+ware([box((.05, -.03, .492), (.44, .30, .012), 'plank', 0, (0, 0, -.04))], 'kami')+ware([box((.42, -.02, .50), (.11, .17, .03), 'plank', .006)], 'sumi')+ware(rod_((.30, -.14, .50), (.34, .08, .505), .006, .010, 6), 'kago')+ware(rod_((.48, -.14, .53), (.50, .06, .54), .004, .012, 6), 'sumi')
for i in range(9): gd += ware(rod_((-1.0, -.25+(i % 5)*.10, .30+(i//5)*.09), (-.72, -.25+(i % 5)*.10, .30+(i//5)*.09), .042, .042, 9), ('kami', 'kin', 'kome')[i % 3])
kit('Fude', plank=[P_((0, i*.22-.55, .12), (2.4, .21, .06), .006, along=0) for i in range(6)]+[P_((x, y, .05), (.1, .1, .12), 0) for x in (-1.1, 1.1) for y in (-.5, .5)]+[P_((0, 0, .46), (1.25, .46, .045), .008, along=0)]+[P_((x, 0, .30), (.05, .42, .30), .004) for x in (-.55, .55)]+[P_((-.86, -.05, .22), (.46, .66, .10), .006)]+[P_((.95+a*.13, .28+b*.13, .48), (.025, .025, .68), 0) for a in (-1, 1) for b in (-1, 1)]+[P_((.95, .28, z), (.31, .31, .025), .003) for z in (.17, .42, .82)], mono=gd, glow=[box((.95, .28, .62), (.24, .24, .37), 'glow', 0)])
# 篝火：鉄の籠に薪
ir = [rod_((.30*math.cos(a), .30*math.sin(a), 0), (.05*math.cos(a+3.1), .05*math.sin(a+3.1), .98), .018, .016, 6, 'iron') for a in (.3, 2.4, 4.5)]+[rod_((.10*math.cos(a), .10*math.sin(a), .92), (.25*math.cos(a), .25*math.sin(a), 1.22), .012, .012, 5, 'iron') for a in np.arange(10)*math.pi/5]+[sweep('rg', [ring(0, 0, z+d, q+e, 16) for d, e in ((-.01, -.01), (0, .008), (.01, -.01))], M('iron'), cap=False) for z, q in ((.94, .11), (1.08, .185), (1.22, .25))]
[cube(o, .5) for o in ir if o.data.uv_layers or o.data.uv_layers.new()]; lg = [rod_((.17*math.cos(a), .17*math.sin(a), 1.02+.03*(i % 2)), (-.10*math.cos(a+.4), -.10*math.sin(a+.4), 1.30+.05*(i % 3)), .036, .030, 7, 'bark') for i, a in enumerate(np.arange(6)*1.05)]; [cube(o, .6) for o in lg if o.data.uv_layers or o.data.uv_layers.new()]
kit('Kagari', iron=ir, bark=lg, glow=[box((random.uniform(-.09, .09), random.uniform(-.09, .09), 1.05+random.uniform(0, .10)), (.10, .08, .07), 'glow', .02, (random.random(), 0, random.random()*3)) for _ in range(9)])
# のぼり・軒の干し物・荷車・物干し・鉢植え・的
def flag_(mt, z0=.75, z1=3.35, w=.52, n=14):
    V = [(.05+w*i/5, .05*math.sin(j*.75+i*.5)*(i/5), z1+(z0-z1)*j/n) for j in range(n+1) for i in range(6)]; F = [(j*6+i, j*6+i+1, (j+1)*6+i+1, (j+1)*6+i) for j in range(n) for i in range(5)]; o = mesh('fl', V, F+[f[::-1] for f in F], mat=M(mt)); o.data.uv_layers.new(); uvs(o, (lambda u, v, q, n_: (q.x/2.1+.02, q.z/2)) if mt == 'shima' else (lambda u, v, q, n_: (q.x/1.4, q.z/1.4))); return o
for nm, mt in (('NoboriA', 'indigo'), ('NoboriB', 'shima')): kit(nm, **{mt: [flag_(mt)], 'bamboo': [rod_((0, 0, -.1), (0, 0, 3.55), .026, .017, 7, 'bamboo'), rod_((-.04, 0, 3.38), (.62, 0, 3.38), .012, .010, 6, 'bamboo')]})
for o in [K[k] for k in ('NoboriABamboo', 'NoboriBBamboo')]: cube(o, 1.)
gd = []
for i in range(9):
    x = -1.6+i*.4; gd += ware(rod_((x, 0, 0), (x, 0, -.82), .005, .005, 4), 'kago')
    for j in range(6): gd += sph(x+random.uniform(-.012, .012), 0, -.12-j*.13, .045, 'kaki')
kit('Hoshi', mono=gd); gd = []
for i in range(12): x = -1.6+i*.29; gd += ware(rod_((x, 0, -.02), (x+random.uniform(-.02, .02), 0, -.52), .044, .012, 8), 'shiro')+ware(rod_((x, 0, -.02), (x, 0, .06), .02, .03, 6), 'ha')
kit('Daikon', mono=gd, bamboo=[rod_((-1.8, 0, .05), (1.8, 0, .05), .02, .018, 6, 'bamboo')]); cube(K['DaikonBamboo'], 1.)
whl = lambda x: [sweep('w', [ring(0, 0, d, q, 24) for d, q in ((-.035, .50), (.035, .50), (.035, .42), (-.035, .42), (-.035, .50))], M('plank'), cap=False)]
def wheel(x):
    o = []
    for i in range(16): a = i*math.pi/8; o.append(P_((x, .46*math.cos(a), .52+.46*math.sin(a)), (.07, .20, .09), .004, (a+math.pi/2, 0, 0), along=1))
    return o+[P_((x, .22*math.cos(a), .52+.22*math.sin(a)), (.035, .44, .045), 0, (a, 0, 0), along=1) for a in np.arange(8)*math.pi/4]+[P_((x, 0, .52), (.14, .13, .13), .01)]
kit('Kuruma', plank=wheel(-.62)+wheel(.62)+[P_((0, 0, .52), (1.3, .06, .06), 0, along=0)]+[P_((q, .35, .66), (.07, 3.3, .08), .006, along=1) for q in (-.42, .42)]+[P_((0, -1.0+i*.24, .72), (1.0, .22, .035), .004, along=0) for i in range(9)]+[P_((0, 1.95, .66), (.95, .07, .07), .006, along=0)]+[P_((0, -1.05, .34), (.06, .06, .66), 0)], thatch=[tw(0, y, z) for y, z in ((-.62, .99), (-.08, .99), (.46, .99), (-.35, 1.42), (.19, 1.42))])
def hung(x0, x1, z1, L_, c, w=.05): V = [(x0+(x1-x0)*i/6, w*math.sin(i*1.3+j*.5+x0)*(j/6), z1-L_*j/6) for j in range(7) for i in range(7)]; F = [(j*7+i, j*7+i+1, (j+1)*7+i+1, (j+1)*7+i) for j in range(6) for i in range(6)]; return ware(mesh('hg', V, F+[f[::-1] for f in F], mat=M('mono')), c)
kit('Monohoshi', bamboo=[rod_((x, q*.35, 0), (x, -q*.04, 2.05), .025, .02, 6, 'bamboo') for x in (-1.5, 1.5) for q in (-1, 1)]+[rod_((-1.75, 0, 1.98), (1.75, 0, 1.98), .022, .018, 7, 'bamboo')], mono=hung(-1.3, -.5, 1.98, 1.15, 'ai')+hung(-.38, .02, 1.98, .55, 'kome')+hung(.14, .54, 1.98, .62, 'sakura')+hung(.66, 1.36, 1.98, 1.05, 'kaki')); cube(K['MonohoshiBamboo'], 1.)
gd = []
for x, y, q, c in ((0, 0, .17, 'beni'), (.42, .1, .14, 'sakura'), (.2, -.3, .12, 'kin')):
    gd += pot(x, y, 0, [(0, q*.7), (q*1.1, q), (q*1.25, q*1.06), (q*1.25, q*.9), (q*1.0, q*.85)], 'miso' if c != 'kin' else 'ai', 12)+pot(x, y, q*1.0, [(0, q*.86), (.004, .01)], 'sumi', 10)
    for i in range(9): a, e = i*2.4, q*(.6+.55*random.random()); t = (x+e*math.cos(a), y+e*math.sin(a), q*1.2+.12+random.uniform(0, .16)); gd += ware(rod_((x, y, q), t, .008, .006, 4), 'ha')+ware([mesh('lf', [(t[0]+(.09*math.cos(b)*(.45 if j % 2 else 1)), t[1]+.05*math.sin(b*1.3), t[2]+.07*math.sin(b)) for j, b in enumerate(np.arange(6)*1.047)], [(0, 1, 2, 3, 4, 5), (5, 4, 3, 2, 1, 0)], mat=M('mono'), smooth=False)], 'ha')+([q_ for w in range(6) for q_ in sph(t[0]+.026*math.cos(w*2.4)*(w/6)**.5, t[1]+.026*math.sin(w*2.4)*(w/6)**.5, t[2]+.045-.011*w, .013, 'beni', .7)] if i % 3 == 1 else [])
kit('Hachi', mono=gd)
rr = lambda q0, q1, c, y: ware(sweep('mt', [[(q*math.cos(a), y, 1.25+q*math.sin(a)) for a in np.arange(28)*math.pi/14] for q in (q1, max(q0, .004))], M('mono'), cap=False), c)
kit('Mato', thatch=[(lambda o: (setattr(o, 'location', (0, .16, 1.25)), setattr(o, 'rotation_euler', (0, 0, math.pi/2)), o)[-1])(sweep('b', [[(q, r_*math.cos(a), r_*math.sin(a)) for a in np.arange(24)*math.pi/12] for q, r_ in ((-.13, .44), (-.11, .47), (.11, .47), (.13, .44))], M('thatch')))], plank=[P_((q*.42, .20, .75), (.08, .08, 1.6), .006, (0, -q*.12, 0)) for q in (-1, 1)]+[P_((0, .30, .62), (1.05, .06, .08), .004, along=0)],
    mono=rr(.33, .44, 'kami', .02)+rr(.22, .33, 'sumi', .02)+rr(.11, .22, 'kami', .02)+rr(0, .11, 'sumi', .02)+[o for x, z, a in ((.05, 1.31, .05), (-.12, 1.20, -.04), (.21, 1.42, .10)) for o in ware(rod_((x, .02, z), (x+a, -.62, z+.06), .006, .006, 5), 'kago')+ware([box((x+a*.93, -.56, z+.056), (.004, .14, .05), 'plank', 0), box((x+a*.93, -.56, z+.056), (.05, .14, .004), 'plank', 0)], 'kome')])
# 六郎太の槌（手に持たせる。握りが原点、頭は前=-y…画面側で合わせる）
kit('Hammer', plank=[P_((0, 0, .12), (.03, .035, .46), .004)], iron=[box((0, 0, .36), (.075, .20, .085), 'iron', .008, sc=.4)])
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'village_dev.py')).read()); exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'village_raid.py')).read()); raid_kits(); dev_kits()
new = [K[k] for k in K if k not in base]; print([(o.name, len(o.data.polygons)) for o in new]); assert tris(new) and max(tris([o]) for o in new) < 19900
bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in new]; bpy.ops.export_scene.gltf(filepath=f'{OUT}/village.glb', use_selection=True, export_image_format='NONE', export_animations=False)
import ura; ura.run(f'{OUT}/village.glb', ('indigo', 'shima', 'mono', 'torii'))      # 布の裏の面（無いと、反対側から消える）
BV = {o.name: (lambda c: ((c.max(0)+c.min(0))/2, c.max(0)-c.min(0)))(np.array([v.co for v in o.data.vertices])) for o in new}
# ---------------- 置き場所
L3, SOL, LIT = [], [], []; put = lambda n, x, y, z=0., yaw=0., tilt=0., s=1.: L3.append((n, round(x, 2), round(y, 2), round(z, 2), round(yaw % 360, 1), round(tilt, 1), round(s, 2)))
def solid(x, y, yaw, sx, sy, h): SOL.append((round(x, 2), round(y, 2), round(yaw % 360, 1), sx, sy, h))
def lamp(x, y, z, light=0, br=1., s=1.):
    put('Lamp', x, y, z, random.uniform(0, 360), random.gauss(0, 2), s); light and LIT.append((round(x, 2), round(y, 2), round(z-.4*s, 2), light, br))
def loc(x, y, yaw, a, b): c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw)); return x+a*c-b*s, y+a*s+b*c
def home(n, x, y, yaw, lit=True):
    put(n, x, y, -.02, yaw); W, D = (6.6, 4.8) if n == 'Minka' else (5.4, 4.4); solid(x, y, yaw, W+.2, D+.2, 5); a, b_ = loc(x, y, yaw, 1.25 if n == 'Minka' else -.1, -D/2-.52); lamp(a, b_, 2.42, 15 if lit else 0, 1.1)
for y in (-75, 75): put('PathG', 0, y, -.03)
put('SatoG', 0, 0, -.03)
for y in np.arange(-31, 26, 10): put('Street', 0, y, 0)
MON = (0, -25); put('Mon', *MON); hang = [(q*x, z) for q in (-1, 1) for x in np.linspace(3.5, 9.3, 7) for z in (3.36,)]+[(q*x, z) for q in (-1, 1) for x in np.linspace(4.3, 8.5, 4) for z in (2.41,)]+[(x, 3.2) for x in np.linspace(-1.95, 1.95, 9)]; assert len(hang) == 31, len(hang)
for i, (x, z) in enumerate(hang): lamp(x, MON[1]-.02, z, 0, 1, .92)
for x, z in ((-6.4, 2.7), (0, 3.1), (6.4, 2.7)): LIT.append((x, MON[1]+.9, z, 22, 1.8))
SMITH = (-8.4, -6.5, 90); put('Forge', *SMITH[:2], 0, SMITH[2]); FIRE = loc(*SMITH, -.9, 1.0); LIT.append((round(FIRE[0], 2), round(FIRE[1], 2), 1.3, 20, 2.4))
for a, b_, sx, sy, h in ((0, 2.2, 6.2, .3, 3), (-3, .95, .3, 2.6, 3), (-.9, 1.5, 1.8, 1.3, 2), (-2.35, 1, .8, 1.6, 1.2), (0, 0, .7, .7, 1), (1.9, -1.35, 1.2, .6, .8), (-3, -2.2, .3, .3, 3), (0, -2.2, .3, .3, 3), (3, -2.2, .3, .3, 3)): solid(*loc(*SMITH, a, b_), SMITH[2], sx, sy, h)
TEA = (8.6, -1.5, -90); home('Machi', *TEA); put('Tea', TEA[0], TEA[1], 0, TEA[2]); lamp(*loc(*TEA, -2.5, -2.75), 2.35, 0); lamp(*loc(*TEA, 2.5, -2.75), 2.35, 0)
for a, b_, sx, sy in ((1.4, -1.75, 1.7, .5), (-2.9, -2.95, 1.7, .5), (2.75, -2.3, .7, .4)): solid(*loc(*TEA, a, b_), TEA[2], sx, sy, .6)
for n, x, y, w in (('Minka', 9.0, -16.6, -86), ('Machi', -8.7, -15.6, 93), ('Minka', -9.0, 3.4, 88), ('Machi', 8.8, 6.8, -94), ('Minka', 9.2, 14.8, -90), ('Machi', -8.6, 11.8, 90), ('Minka', -9.4, 20.0, 84)): home(n, x, y, w)
for n, x, y, w in (('Minka', -17.6, -3.5, 92), ('Minka', 17.8, 10.5, -84), ('Minka', -17.4, 13.5, 95)): put(n, x, y, .2, w)      # 奥の家は霧の影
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
for x, y, w in ((-5.5, -13.6, 10), (5.0, 10.6, 0), (-5.6, 16.0, 80), (11.4, -21.4, 30)): put('Oke', x, y, 0, w); solid(x+.3, y+.2, 0, 1.2, 1.1, .8)
for x, y, w in ((6.0, 20.4, 20),): put('Tawara', x, y, 0, w); solid(x, y, w, 1., 1.6, 1.2)
for x, y, w in ((-5.3, -20.2, 85), (5.2, 3.0, 88)): put('Logs', x, y, 0, w, 0, .95); solid(x, y, w, 1.6, 1.5, 1.)
for x, y, w in ((6.5, 2.6, 90), (-6.5, 7.9, 90), (6.6, 19.4, 90), (-6.4, 24.5, 90), (6.5, 24.0, 90), (-5.2, 27.4, 60), (5.2, 27.4, -60)): put('Saku', x, y, 0, w); solid(x, y, w, 3.2, .3, 1.3)
# ---- 露店・篝火・のぼり。GROW は、章を終えるごとに増える物（番号は、終えた章の数）
FIRES, STEAM, GROW = [], [], {1: [], 2: [], 3: []}
class grow:      # この中で put / solid / lamp した物は、その章まで出ない
    def __init__(s, k): s.k = k
    def __enter__(s): s.a, s.b, s.c = len(L3), len(SOL), len(LIT)
    def __exit__(s, *_): GROW[s.k].append((L3[s.a:], SOL[s.b:], LIT[s.c:])); del L3[s.a:], SOL[s.b:], LIT[s.c:]
def shop(n, x, y, yaw):
    put(n, x, y, 0, yaw); solid(x, y, yaw, 2.6, 1.05, 1.3)
    for a in (-1.0, 1.0): X, Y = loc(x, y, yaw, a, -.98); lamp(X, Y, 2.12, 0, 1, .62)
    X, Y = loc(x, y, yaw, 0, -.7); LIT.append((round(X, 2), round(Y, 2), 1.75, 13, 1.5))
def kagari(x, y): put('Kagari', x, y, 0, random.uniform(0, 90)); solid(x, y, 0, .6, .6, 1.3); LIT.append((x, y, 1.75, 20, 1.5)); FIRES.append((x, y, 1.16))
def eaves(n, x, y, yaw, what, a): X, Y = loc(x, y, yaw, a, -(4.8 if n == 'Minka' else 4.4)/2-.62); put(what, X, Y, 2.34, yaw)
shop('Yao', 5.35, -6.75, -90); shop('Mushi', -5.35, 2.0, 90); STEAM += [(*[round(v, 2) for v in loc(-5.35, 2.0, 90, a, -.05)], z) for a, z in ((-.85, 1.28), (-.32, 1.4), (.35, 1.15))]
put('Fude', 4.95, -16.4, 0, -90); solid(4.95, -16.4, -90, 2.4, 1.2, .8); LIT.append((4.7, -15.5, .75, 10, 1.3))
put('Mato', -5.7, -13.0, 0, 58); solid(-5.7, -13.0, 58, 1.0, .5, 1.6)
for x, y in ((-4.5, -21.9), (6.0, -21.2), (-4.5, 10.3), (4.7, 18.3), (-3.9, 25.2)): kagari(x, y)
for n, x, y, w in (('A', -4.75, -9.5, 0), ('B', -4.8, 3.85, 0), ('A', 4.8, 9.0, 180)): put('Nobori'+n, x, y, 0, w)
eaves('Minka', -9.0, 3.4, 88, 'Hoshi', -.9); eaves('Minka', 9.2, 14.8, -90, 'Daikon', .9); eaves('Minka', -9.4, 20.0, 84, 'Hoshi', .8); eaves('Minka', 9.0, -16.6, -86, 'Daikon', 1.0)
put('Monohoshi', 6.9, 10.8, 0, 84); solid(6.9, 10.8, 84, 3.4, .5, 2); put('Kuruma', -5.6, 22.2, 0, 4); solid(-5.6, 22.2, 4, 1.4, 2.6, 1.4)
for x, y, w in ((6.3, 4.9, 0), (-6.1, 13.4, 60), (-6.2, -17.4, 20), (6.4, 16.4, 200)): put('Hachi', x, y, 0, w)
with grow(1): shop('Omocha', 5.35, 13.4, -90); put('NoboriB', -4.8, 14.6, 0, 0); put('Hachi', 3.0, 26.6, 0, 40)
shop('Tanmono', -5.35, 18.6, 90)      # 着せ替えの店。はじめから開いている
with grow(2): kagari(3.9, 25.2)
with grow(3): put('NoboriA', 4.8, -4.6, 0, 180); put('NoboriB', 4.8, 17.0, 0, 180); put('Hachi', 6.3, -14.0, 0, 90); put('Hachi', -3.0, 26.6, 0, 10); put('NoboriA', -4.8, 20.4, 0, 0); [lamp(x, 24.3, 3.0, 0, 1, .74) for x in (-1.2, -.6, 0, .6, 1.2)]
RAID = raid_place(); dev_place()
WALK = dict(clear=[(*PLZ, PR), (*DEV, DR), (-6.6, -6.5, 3.4), (5.2, -1.5, 1.8), (0, 30, 4.6), (-3.4, 7.6, 2.6), (3.4, -19.4, 2.2)], corr=[(DEV[0], DEV[1], -3, DEV[1], DLANE), (0, -23.6, 0, 28, 4.6), (4, PLZ[1], 13, PLZ[1], LANE-.25), (PLZ[0]+6, PLZ[1], PLZ[0]+8.6, PLZ[1], 1.9)])
pts = []; n_ = 0
while len(pts) < 250 and n_ < 30000:
    n_ += 1; x, y = random.uniform(-25, 25), random.uniform(-46, 44)
    if math.hypot(x-DEV[0], y-DEV[1]) < 5.2 or x < -10 and abs(y-DEV[1]) < 2.6: continue
    if x > 11 and (math.hypot(x-PLZ[0], y-PLZ[1]) < 10.2 or abs(y-PLZ[1]) < 3.4): continue
    if -24 < y < 24.5 and abs(x) < 12.4 or y <= -24 and (abs(x) < 2.8 or abs(y+25) < 1.4 and abs(x) < 11) or y >= 24.5 and math.hypot(x, y-30) < 6.2 or any(math.hypot(x-a, y-b) < 4.6 for n, a, b, *_ in L3 if n in ('Minka', 'Machi', 'Forge')) or any((x-p)**2+(y-q)**2 < 1.1 for p, q in pts): continue
    pts.append((x, y)); put(f'Bamboo{random.randrange(3)}', x, y, -.05, random.uniform(0, 360), random.gauss(0, 2.8), random.uniform(.8, 1.2))
for _ in range(26): x = random.choice((-1, 1))*random.uniform(5.6, 7.); y = random.uniform(-22, 23); any(math.hypot(x-a, y-b) < 3.2 for n, a, b, *_ in L3 if n in ('Minka', 'Machi', 'Forge', 'Saku')) or put('RockB', x, y, .02, random.uniform(0, 360), 0, random.uniform(.3, .7))
s0 = random.getstate(); random.seed(19); n_ = 0      # 祭り場を囲む竹。石段の両わきは空ける
while n_ < 46:
    a, d = random.uniform(-150, 150), random.uniform(10.4, 16.5); x, y = PLZ[0]+d*math.cos(math.radians(a)), PLZ[1]+d*math.sin(math.radians(a))
    if x < 13.5 or x > 28 and abs(y-PLZ[1]) < 3.6 or any(math.hypot(x-p, y-q) < 4.6 for n, p, q, *_ in L3 if n in ('Minka', 'Machi')) or any((x-p)**2+(y-q)**2 < .9 for p, q in pts): n_ += .1; continue
    pts.append((x, y)); n_ += 1; put(f'Bamboo{random.randrange(3)}', x, y, -.05, random.uniform(0, 360), random.gauss(0, 2.8), random.uniform(.8, 1.2))
random.setstate(s0)
ROPES = []      # 通りの上に渡した、提灯の綱（門の三十一とは別）
for y, x0 in ((-13.4, 5.3), (-4.6, 4.7), (4.6, 4.9), (13.4, 5.3), (21.6, 4.9)):
    r = []
    for i in range(9):
        u = i/8*2-1; x = u*x0; z = 3.15+.5*u*u; r.append((round(x, 2), y, round(z, 2)))
        if 0 < i < 8: lamp(x, y, z-.03, 0, 1, .74)
    ROPES.append(r); LIT.append((0, y, 2.5, 26, 1.7))
ROPES += RROPE
NPC = dict(tomori=(-2.2, -20.6, 0, -16), rokurota=(*[round(v, 2) for v in loc(*SMITH, .28, .66)], *[round(v, 2) for v in SMITH[:2]]), hatsu=(5.0, -.4, 0, .2), ibuki=(-3.6, -17.4, 0, -15.5), tsuzuri=(4.5, -14.75, 0, -16.6),
           chiyo=(3.7, -4.95, 0, -5.4), kotaro=(3.5, 12.4, 5.3, 13.4), gensai=(1.9, 22.4, 0, 19), zenimaru=(3.9, 4.5, 0, 3.6), sumi=(2.8, -22.2, 0, -19), shiro=(-4.6, 5.6, 0, 5.1), itono=(-3.5, 17.6, 0, 16.8), tanmonoya=(-4.05, 20.05, 0, 18.9), kaihatsu=(-15.7, -10.2, -11, -11.1), musume=(-1.5, 6.6, 0, 2))
q = lambda l: '{ '+', '.join('{ '+', '.join(map(str, r))+' }' for r in l)+' }'
open(f'{ROOT}/rbx/src/shared/Village.luau', 'w').write('-- tools/rbx_village.py が作る。部品, x, y(奥), z(高さ), 向き, 傾き, 大きさ（m・度）\nreturn { spawn = { 0, 3 }, gate = { 0, -23 }, board = { 3.5, -18.8 }, lamps = 31, forge = { %.2f, %.2f }, anvil = { %.2f, %.2f },\nclear = %s,\ncorr = %s,\n-- x, y, 向き, 幅, 奥行き, 高さ\nsolid = %s,\n-- x, y, z, 届く距離(stud), 明るさ\nlights = %s,\n-- 提灯の綱\nropes = { %s },\n-- 立つ所, 見ている所\nnpc = { %s },\nset = { %s },\nmesh = {\n' % (*FIRE, *SMITH[:2], q(WALK['clear']), q(WALK['corr']), q(SOL), q(LIT), ', '.join(q(r) for r in ROPES), ', '.join('%s = { %s }' % (k, ', '.join(map(str, v))) for k, v in NPC.items()), ', '.join('%s = { %s }' % (k, ', '.join(f'"{p}"' for p in v)) for k, v in G.items()))+''.join('%s = { %s },\n' % (o.name.split('__')[0], ', '.join([repr(o.name.split('__')[1]).replace(chr(39), chr(34))]+['%.4f' % z for z in (*BV[o.name][0], *BV[o.name][1])])) for o in new)+'}, list = {\n'+'\n'.join('{ "%s", %s },' % (l[0], ', '.join(map(str, l[1:]))) for l in L3)+'\n},\n-- 篝火の火、湯気、章を終えるごとに増える物\nfires = %s,\nsteam = %s,\ngrow = {\n%s\n},\n-- 祭り場：催しの間だけの飾りと、調べる所。slot は、次の催しで物を置ける空き\nraid = { x = %s, y = %s, gate = { %s, %s }, show = { %s, %s, 0.70 }, rack = { %s, %s, 1.05 }, shop = { %s, %s }, ema = { %s, %s, 138 }, slot = { %s }, list = { %s }, lights = %s } }\n' % (q(FIRES), q(STEAM), '\n'.join('{ list = { %s }, solid = %s, lights = %s },' % (', '.join('{ "%s", %s }' % (l[0], ', '.join(map(str, l[1:]))) for g in GROW[k] for l in g[0]), q([v for g in GROW[k] for v in g[1]]), q([v for g in GROW[k] for v in g[2]])) for k in sorted(GROW)), *PLZ, PLZ[0]+7.6, PLZ[1], round(PLZ[0]-.4, 2), PLZ[1]+7.4, round(PLZ[0]+.75, 2), round(PLZ[1]+7.05, 2), PLZ[0]-1.2, PLZ[1]-5.9, PLZ[0]-6.2, PLZ[1]-5.4, ', '.join('{ %s, %s }' % (round(PLZ[0]+4.4*math.cos(math.radians(a)), 2), round(PLZ[1]+4.4*math.sin(math.radians(a)), 2)) for a in (45, 135, 225, 315)), ', '.join('{ "%s", %s }' % (l[0], ', '.join(map(str, l[1:]))) for l in RAID[0]), q(RAID[2]))); print('置いた数', len(L3), '部品', sum(len(G.get(l[0], (1,))) for l in L3), '竹', len(pts), '灯り', len(LIT))
if DRAW:
    from mathutils import Matrix
    for o in list(K.values()): o.location = (0, 0, -100)
    pair = {'Torii': ('ToriiD',), **{f'Bamboo{k}': (f'Leaves{k}',) for k in range(3)}, 'Jizo': ('JizoB',), 'Logs': ('LogsT',)}
    gl = ([l for k in GROW for g in GROW[k] for l in g[0]] if os.environ.get('GROW') else [])+RAID[0]
    if os.environ.get('SHIAI'):      # 門の外の試合場（rbx/src/shared/Shiai.luau と同じ置き方）を足して見る
        SX, SY = -7.4, -37; c_ = lambda a, d: (SX+math.cos(math.radians(a))*d, SY+math.sin(math.radians(a))*d)
        def far_(x, y, a, b, c, d): u = max(0, min(1, ((x-a)*(c-a)+(y-b)*(d-b))/((c-a)**2+(d-b)**2))); return math.hypot(x-a-(c-a)*u, y-b-(d-b)*u)
        L3 = [l for l in L3 if not (l[0].startswith('Bamboo') and (math.hypot(l[1]-SX, l[2]-SY) < 9.4 or far_(l[1], l[2], 0, -23, 0, -34.6) < 2.4 or far_(l[1], l[2], 0, -34.6, SX, SY) < 2.4))]
        L3 += [('Kagari', *c_(a, 8.3), 0, a, 0, 1) for a in (48, 138, 222, 312)]+[('Saku', *c_(a, 8.5), 0, a+90, 0, 1) for a in (73, 95, 117, 159, 180, 201, 243, 265, 287)]+[('NoboriA', *c_(24, 8.4), 0, 0, 0, 1.12), ('NoboriB', *c_(336, 8.4), 0, 180, 0, 1.12)]
        L3 += [('Street', SX, SY, .002+i*.004, i*60+15, 0, 1.12) for i in range(3)]+[(f'Bamboo{i%3}', *c_(100+i*6.2+(i*7%5-2)*1.3, 10.1+i*7%5*.75), -.05, i*77%360, (i*7%5-2)*1.6, .92+i*7%5*.06) for i in range(26)]
        LIT += [(*c_(a, 8.3), 1.75, 24, 1.9) for a in (48, 138, 222, 312)]
        for i in range(36):
            if i not in (0, 18): bpy.ops.mesh.primitive_cylinder_add(radius=.085, depth=.98, location=(*c_(i*10, 6.12), .02), rotation=(math.pi/2, 0, math.radians(i*10))); m = bpy.data.materials.get('Tawara_') or bpy.data.materials.new('Tawara_'); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.21, .14, .055, 1); m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = 1; bpy.context.object.data.materials.append(m)
    for n, x, y, z, yw, t, s in L3+gl:
        if os.environ.get('EMPTY') and not os.environ.get('SHIAI') and (n.startswith('Nobori') or n.startswith('Bamboo') and abs(x) < 7 and y < -26): continue
        for k in (G.get(n) or (n, *pair.get(n, ()))): o = K[k].copy(); bpy.context.collection.objects.link(o); o.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(yw), 4, 'Z') @ Matrix.Rotation(math.radians(t), 4, 'X') @ Matrix.Scale(s, 4)
    v = os.environ.get('VIEW', 'a'); c, t, lens = dict(a=((1.2, 6.5, 2.6), (0, -20, 1.8), 24), b=((-1.5, -9.5, 2.2), (-8.6, -6.2, 1.2), 24), c=((1.0, 1.4, 2.2), (8.6, -2.0, 1.3), 24), d=((.6, 12, 2.4), (0, 32, 2.0), 24), e=((1.5, -14, 2.4), (-.6, -25, 2.6), 24)).get(v, ((0, 0, 2), (0, 9, 2), 24))
    if os.environ.get('CAM'): c, t, lens = json.loads(os.environ['CAM'])
    for n, (x, y, a, b_) in NPC.items():
        if os.environ.get('EMPTY') or not os.path.exists(f'{ROOT}/art/mesh/{n}.glb'): continue      # EMPTY=1: 誰もいない里
        a0 = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{ROOT}/art/mesh/{n}.glb')
        for o in set(bpy.data.objects)-a0:
            if o.parent is None: o.location = (x, y, 0); o.rotation_mode = 'XYZ'; o.rotation_euler = (0, 0, math.atan2(a-x, -(b_-y))); o.scale = [k*dict(tomori=1.56, rokurota=1.70, hatsu=1.44, ibuki=1.7, tsuzuri=1.74, chiyo=1.57, kotaro=1.16, gensai=1.64, zenimaru=1.55, sumi=1.66, shiro=.69, itono=1.56, tanmonoya=1.58, kaihatsu=1.78, musume=1.2)[n]/max(.01, 1) if o.dimensions.z < 1.2 else k for k in o.scale]
            if o.type == 'EMPTY' or o.name.startswith('Icosphere'): o.hide_render = True
    for x, y, z, r_, br in LIT:
        if math.hypot(x-c[0], y-c[1]) < 34: l = bpy.data.lights.new('p', 'POINT'); l.energy = br*r_*3.2; l.color = (1, .55, .25); l.shadow_soft_size = .3; o = bpy.data.objects.new('p', l); o.location = (x, y, z); bpy.context.collection.objects.link(o)
    light('AREA', (c[0]-8, c[1]+4, 26), (t[0], t[1], 0), 5200, (.70, .85, .95), 18); sc = bpy.context.scene; sc.cycles.transparent_max_bounces = 24
    cull(); render(f'{os.environ["WORK"]}/village_{v}.jpg', c, t, lens, (1024, 576) if os.environ.get('EMPTY') else (900, 510), int(os.environ.get("SPP", 10)), (.13, .16, .17))
