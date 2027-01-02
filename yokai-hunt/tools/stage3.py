# 三章　沈み沼の廃村。奥へ行くほど低く、水門を動かすたびに先が水から出る。井戸の底と蔵の二階は、離れた所に作って暗転でつなぐ
H = [(-200, 0), (-107, 0), (-99, -1.2), (-38, -1.2), (-29.4, -2.6), (200, -2.6)]; WATER = {'high': -.32, 'mid': -1.5, 'low': -2.86}[os.environ.get('LEVEL', 'high')]
SLU, BOATP, YARD, WELL, PIT = (0, -118, 8.5), (0, -83, 12.8), (0, -50, 11.), (0, -15, 9.5), (0, 110, 15.2); KURA = (-70, -118)
CLEAR = [(0, -156, 4.5), SLU, BOATP, YARD, WELL, PIT, (-9.5, -95.2, 3.0), (12.4, -51, 3.2), (-13.0, -50, 3.6)]
CORR = [(0, -162, 0, -118, 2.1), (0, -118, 0, -83, 2.3), (0, -83, 0, -50, 2.2), (0, -50, 0, -15, 2.3), (0, -118, 9.6, -115.5, 1.5), (0, -93, -9.5, -95.2, 1.8), (0, -50, 12, -51, 1.8), (0, -50, -13, -50, 2.8), (-73.4, -118, -66.6, -118, 2.7)]
def land(x, y):
    d = sd(x, y); z = hy(y)+.025*wob(x*3, y*3); dn = -1.9*sm((d-.5)/2.6); far = 9*sm((d-26)/24)*(.6+.4*math.sin(x*.13)*math.sin(y*.11)); return z+dn+(.35*wob(x*.8, y*.8))*sm((d-1)/5)+far
for i, (a, b, m) in enumerate(((-196, -100, 'doro'), (-100, -34, 'doro'), (-34, 21, 'doro'))): ground(f'Land{i}', -58, 58, a, b, m, 1.12, 2.6)
# 田んぼのあぜ・石の縁：道の端に並べる
rock2('Edge', (.52, .36, .26), 3, 'iwa', 3, sc=1.4); rock2('EdgeB', (.36, .30, .20), 9, 'iwa', 3, sc=1.4); rock2('Boulder', (1.2, 1.0, .8), 12, 'iwa', 3)
kd = lambda y: abs(y) < 1e9
def rim(step=.86):
    for a, b, c, e, h in CORR[:-1]:
        L_ = math.hypot(c-a, e-b); n = int(L_/step); ux, uy = (c-a)/L_, (e-b)/L_
        for i in range(n):
            for s_ in (-1, 1):
                t = (i+random.random()*.5)*step; x, y = a+ux*t-uy*s_*(h+.28), b+uy*t+ux*s_*(h+.28)
                if sd(x, y) > .12 and random.random() < .82: put(random.choice(('Edge', 'EdgeB')), x+random.gauss(0, .06), y+random.gauss(0, .06), hy(y)-.05+random.uniform(-.06, .05), math.degrees(math.atan2(uy, ux))+random.gauss(0, 14), random.gauss(0, 5), random.uniform(.8, 1.25))
rim()
for cx, cy, r_ in CLEAR:
    if (cx, cy) == PIT[:2]: continue
    n = int(6.28*r_/.9)
    for i in range(n):
        a = i*6.283/n; x, y = cx+(r_+.3)*math.cos(a), cy+(r_+.3)*math.sin(a)
        if sd(x, y) > .15 and random.random() < .7: put(random.choice(('Edge', 'EdgeB')), x, y, hy(y)-.06+random.uniform(-.05, .05), math.degrees(a)+90+random.gauss(0, 14), random.gauss(0, 5), random.uniform(.8, 1.3))
# 板の橋：桟橋と渡り板
def planks(n, w, ln, broken=.04):
    g = G_('ita', 'plank'); k = int(ln/.27)
    for i in range(k):
        if random.random() < broken: continue
        g['ita'].append(box((random.gauss(0, .03), -ln/2+(i+.5)*.27, 0), (w+random.uniform(-.12, .08), .25, .055), 'ita', 0, (random.gauss(0, .015), random.gauss(0, .012), random.gauss(0, .02)), 1.5))
    for q in (-1, 1):
        g['plank'].append(P_((q*(w/2-.22), 0, -.10), (.12, ln, .14)))
        for j in range(int(ln/1.8)+1): g['plank'].append(tube([(q*(w/2+.02), -ln/2+.1+j*1.8, -2.2), (q*(w/2+.02), -ln/2+.1+j*1.8, random.uniform(.12, .5))], .075, 'plank', 8))
    build(n, g)
planks('Pier', 1.9, 5.4); planks('Walk', 3.6, 5.4)
put('Pier', 9.3, -115.6, .06, -76); put('Pier', 6.0, -116.4, .05, -76)
for y in (-157.5, -152.1, -146.7): put('Walk', 0, y, .05, random.gauss(0, 1))
for y in (-140, -131): put('Walk', 0, y, .05, random.gauss(0, 2))
# 水門（高い所の大きい水門と、内側の小さい水門）
g = G_('plank', 'ita', 'iron', 'koke')
for q in (-1, 1): g['plank'] += [P_((q*2.3, 0, 1.2), (.46, .46, 5.6), .04), P_((q*2.3, .9, .6), (.26, .26, 3.6), .02, (.5, 0, 0))]; g['koke'].append(box((q*3.5, 0, -.9), (2.2, 1.7, 2.4), 'koke', .08, sc=1.9))
g['plank'] += [P_((0, 0, 3.85), (6.2, .40, .46), .04, along=0), P_((0, 0, 3.0), (5.0, .26, .30), .02, along=0), P_((0, 0, .95), (5.0, .20, .24), .02, along=0)]; g['ita'] += [box((-1.85+i*.41, -.06, .1), (.40, .09, 2.6), 'ita', 0, (0, random.gauss(0, .006), 0), 1.5) for i in range(10)]
g['iron'] += [tube([(q*.9, -.05, 3.7), (q*.9, -.05, 1.35)], .035, 'iron', 6, .3) for q in (-1, 1)]+[tube([(-1.5, 0, 3.42), (1.5, 0, 3.42)], .10, 'iron', 10, .5)]
build('Sluice3', g); put('Sluice3', -10.6, -118, -.1, 90); solid((-10.6, -118, 0, 90), (0, 0, 1.5), (6.4, 1.6, 4))
def wheel(n, R_, m='plank'):
    ps = [tube([(R_*math.cos(t), 0, R_*math.sin(t)) for t in np.linspace(0, 2*math.pi, 33)], .055, m, 8, .8, False), tube([(0, -.12, 0), (0, .14, 0)], .12, m, 12)]
    for i in range(8): a = i*math.pi/4; ps.append(tube([(0, 0, 0), (R_*math.cos(a), 0, R_*math.sin(a))], .035, m, 6))
    part(n, m, ps)
wheel('Wheel', .62); g = G_('plank', 'iron', 'koke'); g['plank'] += [P_((q*.42, .2, .75), (.16, .22, 1.7), .02) for q in (-1, 1)]+[P_((0, .2, 1.55), (1.3, .24, .18), .02, along=0)]; g['iron'] += [box((0, .16, 1.15), (.46, .16, .46), 'iron', .03), tube([(0, .1, 1.15), (0, -.25, 1.15)], .055, 'iron', 9)]; g['koke'].append(box((0, .2, .02), (1.3, .8, .3), 'koke', .05)); build('Stand', g)
for i, (x, y, a) in enumerate(((-7.0, -118, 90), (5.6, -41.4, 35))): put('Stand', x, y, hy(y), a); dx, dy = rot2(0, -.30, a); PT[f'wheel{i+1}'] = (x+dx*3.4, y+dy*3.4); PT[f'hub{i+1}'] = (x+dx, y+dy, hy(y)+1.15, a); solid((x, y, hy(y), a), (0, .1, .9), (1.3, .7, 1.8))
# 取っ手（蔵で拾う）
part('Crank', 'iron', [box((0, 0, 0), (.16, .05, .20), 'iron', .01), tube([(0, 0, 0), (0, -.14, 0)], .03, 'iron', 8), tube([(0, -.14, 0), (.02, -.16, .15), (.02, -.16, .30)], .022, 'iron', 8), tube([(.02, -.16, .30), (.02, -.30, .30)], .028, 'iron', 8)])
# 舟
def boat():
    n = 17; ps = []; hull = []
    for j in range(n):
        u = j/(n-1)*2-1; w = .62*(1-abs(u)**2.6)+.10; z0 = -.02+.34*abs(u)**2.4; h_ = .42+.22*u*u; y = u*2.3; hull.append([(-w, y, z0+h_), (-w*.80, y, z0+.10), (-w*.45, y, z0), (w*.45, y, z0), (w*.80, y, z0+.10), (w, y, z0+h_), (w-.05, y, z0+h_), (w*.80-.05, y, z0+.13), (w*.42, y, z0+.05), (-w*.42, y, z0+.05), (-w*.80+.05, y, z0+.13), (-w+.05, y, z0+h_)])
    o = fix(sweep('b', hull, M('ita'), smooth=False)); cube(o, 1.4); ps.append(o); ps += [box((0, y_, .33), (1.05, .24, .04), 'ita', 0, sc=1.4) for y_ in (-1.1, 0, 1.1)]; ps.append(tube([(.3, -1.9, .62), (.12, .5, .52), (.02, 1.9, .5)], .022, 'ita', 7)); part('Boat', 'ita', ps)
boat(); PT['boat'] = (9.4, -115.6); PT['moor'] = (12.6, -115.6, WATER)
# 民家：かやぶき。屋根まで沈んだ家
g = G_('kaya', 'plank', 'ita', 'plaster')
def thatch(W, D, z0, z1, RL, skin='kaya'):      # 厚い軒と、棟の押さえ木
    t, b, pt = roof(W, D, z0, z1, RL, skin, .55, .05, 1.05, 2.4, 20, 7, skin); g_ = t+b
    for o in g_:
        for v in o.data.vertices: v.co.z += .05*math.sin(v.co.x*2.1+v.co.y)*(1 if v.co.z < z1-.1 else .2)
    g_.append(tube([(-RL/2-.3, 0, z1+.08), (0, 0, z1+.02), (RL/2+.3, 0, z1+.08)], .34, skin, 9, 1.6)); w_ = [tube([(x, -.62, z1-.42), (x, 0, z1+.55), ], .05, 'plank', 6) for x in np.linspace(-RL/2, RL/2, 7)]+[tube([(x, .62, z1-.42), (x, 0, z1+.55)], .05, 'plank', 6) for x in np.linspace(-RL/2, RL/2, 7)]+[tube([(-RL/2-.3, q*.44, z1-.05), (RL/2+.3, q*.44, z1-.05)], .045, 'plank', 6) for q in (-1, 1)]; return g_, w_
t, w = thatch(9.6, 7.6, 2.3, 6.4, 5.0); g['kaya'] += t; g['plank'] += w
for x in (-3.6, -1.2, 1.2, 3.6): g['plank'] += [P_((x, y, 1.1), (.18, .18, 3.0)) for y in (-2.7, 2.7)]
for y in (-2.7, 2.7): g['ita'] += boards(-3.6, -1.2, y, False, -.2, 2.3, .08, .3, 'ita')+boards(1.2, 3.6, y, False, -.2, 2.3, .08, .3, 'ita'); g['plank'].append(P_((0, y, 2.35), (7.6, .18, .2), 0, along=0))
for x in (-3.6, 3.6): g['ita'] += boards(-2.7, 2.7, x, True, -.2, 2.3, .06, .3, 'ita')
g['plaster'].append(box((0, 2.4, 1.1), (2.3, .06, 2.4), 'plaster', 0, sc=2)); build('Minka', g)
g = G_('plank', 'ita'); g['ita'] += [box((random.gauss(0, .9), random.gauss(0, 1.1), .12+.05*i), (.26, random.uniform(1.4, 2.6), .05), 'ita', 0, (random.gauss(0, .12), random.gauss(0, .14), random.uniform(0, 3)), 1.5) for i in range(9)]; g['plank'] += [tube([(-1.4, -.6, .1), (1.5, .7, .55)], .09, 'plank', 8), tube([(-.4, 1.6, .15), (.7, -1.5, .35)], .08, 'plank', 8)]; build('Wreck', g)
hs = [(-17, -128, -1.6, 20), (18, -133, -1.4, -15), (-20, -103, -2.9, 70), (19, -101, -3.0, -80), (25, -118, -2.3, 95), (-25, -86, -3.3, 80), (22, -82, -3.0, -95), (-24, -66, -3.4, 60), (24, -64, -3.3, -70), (-27, -38, -3.7, 100), (25, -34, -4.0, -120), (-21, -20, -4.2, 70), (21, -14, -4.3, -80), (-34, -112, -2.6, 40), (36, -90, -3.6, 10), (-38, -56, -3.8, 130), (37, -48, -4.0, 60), (-10, 7, -4.4, 10), (14, 9, -4.5, -20)]
for x, y, z, a in hs: put('Minka', x, y, z+.0, a, random.gauss(0, 3.0), random.uniform(.92, 1.1))
# 庄屋の蔵（外）：白壁が水に沈む。二階の窓が開いている
g = G_('plaster', 'kawara', 'plank'); g['plaster'] += [box((0, 0, 1.4), (6.2, 5.0, 6.6), 'plaster', .03, sc=2.4)]; g['plank'] += [box((-3.13, 0, 3.0), (.06, 1.3, 1.3), 'plank', 0), box((-3.35, -.95, 3.0), (.06, .66, 1.35), 'plank', .01, (0, 0, .7)), box((-3.35, .95, 3.0), (.06, .66, 1.35), 'plank', .01, (0, 0, -.7)), P_((0, 0, .75), (6.35, 5.15, .14), .01, along=0)]; t, b, pt = roof(7.6, 6.4, 4.7, 7.0, 5.0, up=.15); g['kawara'] += t; g['plank'] += b; ridges(g['kawara'], 7.6, 6.4, 4.7, 7.0, 5.0, pt); build('Kura', g); put('Kura', 21, -114.6, -1.6, 0, 1.4)
# 蔵の二階（中）
W, D, HH = 9.0, 7.0, 2.7; g = G_('plank', 'plaster', 'ita', 'straw', 'sutra', 'glow', 'iron')
g['ita'] += [box((-W/2+(i+.5)*.45, 0, -.03), (.44, D, .06), 'ita', 0, (0, 0, 0), 1.5) if not (-1.0 < -W/2+(i+.5)*.45 < 1.6) else box((-W/2+(i+.5)*.45, -.9, -.03), (.44, D-1.8, .06), 'ita', 0, sc=1.5) for i in range(20)]
for q in (-1, 1): g['plaster'] += [box((q*W/2, 0, HH/2), (.10, D, HH), 'plaster', 0, sc=2.4)] if q < 0 else [box((q*W/2, s_*(D/4+.35), HH/2), (.10, D/2-.7, HH), 'plaster', 0, sc=2.4) for s_ in (-1, 1)]+[box((W/2, 0, .45), (.10, 1.4, .9), 'plaster', 0, sc=2.4), box((W/2, 0, 2.35), (.10, 1.4, .7), 'plaster', 0, sc=2.4)]; g['plaster'].append(box((0, q*D/2, HH/2), (W, .10, HH), 'plaster', 0, sc=2.4))
for x in (-W/2, -W/6, W/6, W/2): g['plank'] += [P_((x, q*(D/2-.06), HH/2), (.20, .20, HH)) for q in (-1, 1)]+[tube([(x, -D/2, HH), (x, -D/4, HH+.42), (x, D/4, HH+.42), (x, D/2, HH)], .15, 'plank', 9, 1.2)]
for y in (-D/2, D/2): g['plank'] += [P_((0, y*.98, HH-.05), (W, .2, .22), 0, along=0), P_((0, y*.98, 1.25), (W, .10, .12), 0, along=0)]
g['plank'] += [P_((0, 0, HH+1.75), (W, .24, .28), 0, along=0)]+[P_((x, q*(D/4), HH+1.0), (.10, D/2+.7, .10), 0, (q*-math.atan2(1.75, D/2), 0, 0)) for x in np.arange(-W/2+.3, W/2, .62) for q in (-1, 1)]+[box((0, q*D/4, HH+1.09), (W, D/2+.9, .05), 'plank', 0, (q*-math.atan2(1.75, D/2), 0, 0), 1.6) for q in (-1, 1)]+[box((q*(W/2+.02), 0, HH+.8), (.05, D, 1.9), 'plank', 0) for q in (-1, 1)]
hx, hy_ = .3, 2.6; g['plank'] += [P_((hx+q*1.35, hy_, .42), (.07, .07, .9)) for q in (-1, 1)]+[P_((hx-1.35+.27*i, 1.75, .40), (.05, .05, .78)) for i in range(11)]+[P_((hx, 1.75, .82), (2.8, .08, .08), 0, along=0), P_((hx+.6, 2.7, -.6), (.5, .07, 2.2), 0, (-.6, 0, 0))]
g['plank'] += [box((3.0, .2, .36), (.62, 1.25, .05), 'plank', .01)]+[P_((3.0+a*.25, .2+b*.55, .17), (.05, .05, .34)) for a in (-1, 1) for b in (-1, 1)]+[box((-3.6, -2.6, .34), (1.2, .7, .66), 'plank', .03, along=0), box((-2.2, -2.9, .30), (1.0, .6, .58), 'plank', .03, (0, 0, .1), along=0)]
g['sutra'] += [box((3.0, .05, .395), (.40, .62, .012), 'sutra', 0, (0, 0, .08), .8), box((3.0, .62, .41), (.24, .32, .05), 'sutra', .004, (0, 0, -.1), .6)]
def bale(x, y, z, a, k=1.): o = lathe(((-.42, .02), (-.41, .20), (-.36, .27), (0, .30), (.36, .27), (.41, .20), (.42, .02)), 14, 'straw', .7); o.rotation_euler = (math.pi/2, 0, a); o.location = (x, y, z); o.scale = (k, k, k); return o
for x, y, z, a in ((-3.7, 2.7, .3, 1.5), (-3.7, 2.0, .3, 1.5), (-3.7, 2.35, .82, 1.5), (-2.7, 2.8, .3, 1.4), (3.7, -2.7, .3, 1.6), (3.7, -2.0, .3, 1.5), (3.65, -2.35, .82, 1.6)): g['straw'].append(bale(x, y, z, a))
g['iron'] += [tube([(x, y, HH+.35), (x, y, HH-.5), (x+.08, y, HH-.62), (x+.14, y, HH-.5)], .012, 'iron', 5, .3) for x, y in ((-1.5, -.6), (1.5, .9))]; g['glow'].append(lathe(((.42, .012), (.45, .02), (.50, .003)), 8, 'glow', .5, (3.12, .95))); build('Loft', g); put('Loft', *KURA, 0); base = (*KURA, 0, 0)
PT.update(loft=(KURA[0]+2.6, KURA[1]-1.2), form=(KURA[0]+2.3, KURA[1]), crank=(KURA[0]-2.5, KURA[1]-1.9, .66), window=(KURA[0]+3.2, KURA[1]-.0))
solid(base, (0, 0, -1), (W, D, 2), 'Floor'); [solid(base, (q*W/2, 0, 1.5), (.3, D, 3.4), 'House') for q in (-1, 1)]; [solid(base, (0, q*D/2, 1.5), (W, .3, 3.4), 'House') for q in (-1, 1)]; solid(base, (.3, 2.6, .5), (2.9, 1.9, 1.1)); solid(base, (3.0, .3, .2), (.7, 1.4, .45)); solid(base, (-3.4, 2.4, .5), (1.9, 1.5, 1.)); solid(base, (3.7, -2.4, .5), (1., 1.5, 1.)); solid(base, (-3.0, -2.7, .3), (2.6, .8, .65))
LIGHT += [(KURA[0]+4.1, KURA[1], 1.9, 16, 1.5, 1), (KURA[0]+3.1, KURA[1]+.95, .9, 9, 1.0)]
# 柳
g = np.random.default_rng(4); o = [tube([(0, 0, -.4), (.10, .05, .6), (.22, -.05, 1.6), (.05, .1, 2.7), (.18, .05, 3.6)], [.62, .42, .36, .32, .28], 'bark', 14, 1.2)]; tip = []
for i in range(13):
    a = i*2.4; r_ = random.uniform(1.6, 3.3); zt = random.uniform(5.2, 7.0)-(r_-1.6)*.5; d = Vector((math.cos(a), math.sin(a), 0)); p = [Vector((.15, .05, 3.2)), d*.30*r_+Vector((0, 0, 4.4)), d*r_*.72+Vector((0, 0, zt)), d*r_*1.08+Vector((0, 0, zt-.25)), d*r_*1.38+Vector((0, 0, zt-1.1))]; o.append(tube(p, [.18, .12, .07, .045, .02], 'bark', 7, .9))
    for u in np.linspace(.35, 1, 9): k = u*3.999; j = int(k); tip.append(p[j].lerp(p[j+1], k-j))
cs = []
for t in tip:
    for _ in range(2): a = random.uniform(0, 6.283); c = t+Vector((random.gauss(0, .22), random.gauss(0, .22), random.uniform(.0, .22))); L_ = max(1.2, min(c.z-.35, random.uniform(2.4, 4.8))); w = random.uniform(.9, 1.4); cs.append((tuple(c), Vector((math.cos(a), math.sin(a), 0))*w, Vector((random.gauss(0, .15), random.gauss(0, .15), -L_)), random.randrange(4)))
part('Willow', 'bark', o); part('Willow', 'yanagi', [cards(cs, 'yanagi', 4, 1)]); put('Willow', -12.4, -97.4, -1.9, 30, 0, 1.15)
for x, y, z, s_ in ((15, -141, -1.4, 1.), (-14, -76, -2.9, .95), (16.5, -38, -3.2, 1.05), (-16, -30, -3.6, 1.)): put('Willow', x, y, z, random.uniform(0, 360), 0, s_)
# 風鈴の鐘（子守唄の鈴）と、掛ける柱
part('Suzu', 'bronze', [lathe(((0, .105), (.015, .112), (.05, .098), (.14, .085), (.20, .07), (.235, .035), (.24, .01)), 18, 'bronze', .6), tube([(-.03, 0, .235), (0, 0, .29), (.03, 0, .235)], .010, 'bronze', 6, .3), tube([(0, 0, .16), (0, 0, -.05)], .006, 'bronze', 5, .3)]); part('Suzu', 'shoji', [box((0, 0, -.17), (.075, .004, .25), 'shoji', 0, (0, 0, .2), .5), tube([(0, 0, .29), (0, 0, .52)], .006, 'shoji', 5, .3)])
g = G_('plank'); g['plank'] += [P_((0, 0, 1.0), (.13, .13, 2.5), .015), P_((.30, 0, 2.08), (.78, .09, .10), .01, along=0), tube([(.04, 0, 1.62), (.42, 0, 2.02)], .03, 'plank', 6)]; build('Post3', g)
BELLS = dict(yanagi=(-8.6, -96.4, 0), hashi=(3.2, -70.6, 0), yashiro=(11.0, -53.6, 0), ido=(2.9, -17.6, 200), suisha=(-3.3, -60.6, 180))
for k, (x, y, a) in BELLS.items(): put('Post3', x, y, hy(y), a); dx, dy = rot2(.55, 0, a); PT['suzu_'+k] = (x+dx, y+dy, hy(y)+1.52); solid((x, y, hy(y), a), (0, 0, 1), (.3, .3, 2))
# 橋と、水車小屋
g = G_('ita', 'plank', 'koke')
for i in range(26): y = -3.5+i*.28; g['ita'].append(box((random.gauss(0, .02), y, .10*(1-(y/3.5)**2)), (3.7, .26, .07), 'ita', 0, (-.05*y/3.5, random.gauss(0, .008), 0), 1.5))
for q in (-1, 1): g['plank'] += [tube([(q*1.72, y, .10*(1-(y/3.5)**2)-.12) for y in np.linspace(-3.6, 3.6, 9)], .11, 'plank', 8), tube([(q*1.78, y, .10*(1-(y/3.5)**2)+.86) for y in np.linspace(-3.6, 3.6, 9)], .055, 'plank', 8)]+[tube([(q*1.78, y, -2.0), (q*1.78, y, .10*(1-(y/3.5)**2)+.92)], .07, 'plank', 8) for y in (-3.5, -1.75, 0, 1.75, 3.5)]
build('Bridge', g); put('Bridge', 0, -66.5, -1.16); 
R_ = 2.5; ps = [tube([(R_*math.cos(t), s_*.45, R_*math.sin(t)) for t in np.linspace(0, 2*math.pi, 25)], .08, 'ita', 6, 1., False) for s_ in (-1, 1)]+[tube([(0, -.9, 0), (0, 1.3, 0)], .16, 'ita', 10)]
for i in range(8): a = i*math.pi/4; ps += [tube([(0, s_*.45, 0), (R_*math.cos(a), s_*.45, R_*math.sin(a))], .055, 'ita', 6) for s_ in (-1, 1)]
for i in range(16): a = i*math.pi/8; ps.append(box(((R_+.12)*math.cos(a), 0, (R_+.12)*math.sin(a)), (.62, .92, .05), 'ita', 0, (0, -a, 0), 1.4))
part('Suisha', 'ita', ps); put('Suisha', -7.6, -63.8, -1.5, 90, 8); put('Minka', -12.8, -62.0, -2.9, 90, 2, .72)
# 舟小屋：水辺に開いた、壁のない小屋。中に舟が二艘
g = G_('plank', 'kaya', 'ita', 'straw')
for x in (-3.4, 0, 3.4):
    for y in (-2.6, 2.6): g['plank'].append(tube([(x, y, -1.4), (x+random.gauss(0, .05), y, 2.6)], .13, 'plank', 9))
g['plank'] += [P_((0, y, 2.55), (7.6, .2, .22), 0, along=0) for y in (-2.6, 2.6)]+[P_((x, 0, 2.65), (.2, 6, .22)) for x in (-3.4, 0, 3.4)]; t, w = thatch(9.0, 7.6, 2.5, 5.2, 5.4); g['kaya'] += t; g['plank'] += w; g['ita'] += boards(-2.6, 2.6, -3.4, True, -.6, 2.3, .10, .3, 'ita')
for i in range(7):      # 吊るした網
    x = -2.4+i*.8; g['straw'].append(tube([(x, 2.5, 2.4), (x+.1, 2.45, 1.4), (x-.05, 2.4, .5)], .012, 'straw', 4, .3))
for j in range(5): g['straw'].append(tube([(-2.5, 2.5, 2.2-.38*j), (0, 2.42, 2.05-.38*j), (2.5, 2.5, 2.2-.38*j)], .012, 'straw', 4, .3))
build('Boathouse', g); put('Boathouse', -17.6, -83, -1.5, 0); put('Boat', -17.6, -84.0, -1.35, 80); put('Boat', 10.4, -91.6, -1.3, 34, 14)
# 鍛冶場跡：屋根の落ちた作業場。火床とふいご、金床
g = G_('plank', 'koke', 'iron', 'ita', 'kaya')
for x, y, h_ in ((-3.4, -3, 2.6), (3.0, -3, 1.2), (-3.4, 3, 2.7), (3.2, 3, 2.5), (0, 3, 2.7)): g['plank'].append(P_((x, y, h_/2), (.2, .2, h_), .015, (0, random.gauss(0, .03), 0)))
g['ita'] += boards(-3.4, 3.2, 3.0, False, -.1, 2.3, .16, .3, 'ita')+boards(-3, 3, -3.4, True, -.1, 2.2, .2, .3, 'ita'); g['plank'] += [tube([(-3.4, 3, 2.7), (3.2, 3, 2.5)], .12, 'plank', 8), tube([(-3.4, 3, 2.7), (-.4, -2.6, .3)], .11, 'plank', 8), tube([(3.2, 3, 2.5), (1.8, .4, .3)], .10, 'plank', 8)]
for i in range(15): a = i*math.pi*2/15; g['koke'] += [box((-1.8+.72*math.cos(a), 1.4+.58*math.sin(a), .17+.26*j), (.32, .26, .27), 'koke', .05, (0, 0, a+.1*j), 1.) for j in range(3) if not (abs(math.cos(a)) < .5 and math.sin(a) < 0 and j < 2)]
g['ita'] += [box((-.35, 1.55, .36), (1.1, .52, .58), 'ita', .02, sc=1.5)]; g['iron'] += [tube([(.2, 1.55, .5), (.62, 1.55, .5)], .03, 'iron', 7), box((.4, -.5, .55), (.72, .34, .26), 'iron', .04), box((.8, -.5, .60), (.26, .2, .14), 'iron', .03)]; g['koke'].append(box((.4, -.5, .2), (.6, .55, .45), 'koke', .07))
build('Smithy3', g); put('Smithy3', -16.6, -50, -1.2, 90); base = (-16.6, -50, -1.2, 90); solid(base, (0, 3.0, 1.2), (6.8, .3, 2.6), 'House'); solid(base, (-1.8, 1.4, .4), (1.7, 1.4, .9)); solid(base, (-.35, 1.55, .3), (1.1, .6, .7)); solid(base, (.4, -.5, .4), (.9, .6, .8)); solid(base, (-3.4, 0, 1.2), (.3, 6, 2.6), 'House')
ax, ay = rot2(.4, -1.35, 90); PT['anvil'] = (-16.6+ax, -50+ay); ax, ay = rot2(-1.6, .1, 90); PT['forge'] = (-16.6+ax, -50+ay)
# 社：小さな祠と鳥居
g = G_('plank', 'kaya', 'koke', 'torii', 'hito'); g['koke'] += [box((0, 0, .15), (2.0, 1.8, .5), 'koke', .05), box((0, -1.1, .02), (1.2, .5, .26), 'koke', .04)]; g['plank'] += [P_((x*.62, y*.5, 1.05), (.13, .13, 1.4), .01) for x in (-1, 1) for y in (-1, 1)]+[box((0, .46, 1.05), (1.2, .05, 1.3), 'plank', 0), box((0, 0, .45), (1.5, 1.3, .08), 'plank', .01)]+[box((x*.62, 0, 1.05), (.05, .95, 1.3), 'plank', 0) for x in (-1, 1)]+[box((q*.29, -.48, 1.0), (.54, .04, 1.15), 'plank', .005, (0, 0, .5*q if q > 0 else 0)) for q in (-1, 1)]; t, b, pt = roof(2.7, 2.5, 1.72, 2.7, 1.5, 'kaya', .22, .10, 1.2, 1.6, 10, 4, 'kaya'); g['kaya'] += t+b; g['plank'] += [box((0, 0, 2.76), (1.9, .22, .16), 'plank', .02, along=0)]; build('Hokora', {k: v for k, v in g.items() if v}); put('Hokora', 14.6, -50.6, -1.2, 90); put('Torii', 9.6, -51.0, -1.3, 90, 2, .74); solid((14.6, -50.6, -1.2, 90), (0, 0, 1), (2, 1.9, 2.4)); solid((9.6, -51.0, -1.2, 90), (1.2, 0, 1), (.4, .4, 2)); solid((9.6, -51.0, -1.2, 90), (-1.2, 0, 1), (.4, .4, 2)); PT['shrine'] = (12.8, -50.6)
# 井戸
g = G_('ido', 'plank', 'straw'); ps = []
for z0, z1, r0, r1 in ((-.2, .85, 1.5, 1.45),): o = lathe(((z0, r0+.05), (z1, r1), (z1+.03, r1-.05), (z1+.03, r1-.38), (z1-.02, r1-.42), (-2.6, r1-.46)), 28, 'ido', 1.9, sm=False); g['ido'].append(o)
g['plank'] += [P_((q*1.62, 0, 1.4), (.17, .17, 3.1), .015) for q in (-1, 1)]+[P_((0, 0, 2.85), (3.9, .17, .19), .015, along=0)]; g['straw'].append(tube([(.05, 0, 2.8), (.05, .02, -2.4)], .03, 'straw', 6, .3)); g['plank'].append(lathe(((2.55, .02), (2.56, .17), (2.68, .17), (2.69, .02)), 14, 'plank', .8)); part('Well', 'iron', [lathe(((-1.9, 1.05), (-1.88, .02)), 20, 'iron', 9.)], 'WellDark'); build('Well', g); put('Well', 0, -13.2, -2.6, 0); solid((0, -13.2, -2.6, 0), (0, 0, .4), (2.8, 2.8, .95)); PT['well'] = (0, -15.6)
ps = []
for i in range(16): a = random.uniform(0, 6.283); b_ = a+random.uniform(1.6, 3.6); z1, z2 = random.uniform(.86, .95), random.uniform(.86, .95); p, q = Vector((1.25*math.cos(a), 1.25*math.sin(a), z1)), Vector((1.25*math.cos(b_), 1.25*math.sin(b_), z2)); ps.append(tube([p, (p+q)/2-Vector((0, 0, .12)), q], .012, 'shoji', 4, .5))
part('WellWeb', 'shoji', ps, 'WellWeb'); PT['web'] = (0, -13.2, -2.6)
# 葦・くい・膳・石・紙
for n_, s_ in (('Reed', 1.), ('ReedB', .7)): cs = [((random.gauss(0, .32), random.gauss(0, .32), -.1), Vector((math.cos(a), math.sin(a), 0))*.62*s_, Vector((random.gauss(0, .12), random.gauss(0, .12), random.uniform(1.4, 2.1)*s_)), random.randrange(4)) for a in np.arange(7)*.9]; part(n_, 'ashi', [cards(cs, 'ashi', 4, 1)])
part('Kui', 'plank', [tube([(0, 0, -1.6), (.04, .02, .2), (.06, 0, .95)], [.09, .085, .07], 'plank', 8)])
g = G_('torii', 'zabu', 'plank'); g['torii'] += [box((0, 0, .24), (.46, .40, .03), 'torii', .006, sc=.8)]+[box((0, q*.195, .262), (.46, .015, .035), 'torii', 0, sc=.8) for q in (-1, 1)]+[box((q*.225, 0, .262), (.015, .40, .035), 'torii', 0, sc=.8) for q in (-1, 1)]+[box((a*.19, b*.16, .115), (.035, .035, .23), 'torii', .004, sc=.8) for a in (-1, 1) for b in (-1, 1)]
for x, y in ((-.10, -.06), (.11, -.06)): g['torii'].append(lathe(((.255, .03), (.262, .034), (.285, .058), (.325, .068), (.323, .062), (.285, .050), (.275, .01)), 14, 'torii', .5, (x, y)))
g['plank'] += [tube([(-.16, .11, .262), (.16, .13, .262)], .005, 'plank', 5), tube([(-.16, .125, .262), (.16, .145, .262)], .005, 'plank', 5)]; build('Zen', {k: v for k, v in g.items() if v})
# 井戸の底：石積みの筒、上に小さな空。くもの糸、鈴、膳
cx, cy, cr = PIT; zb = -2.6; n = 56; Hs = [(-.3, 16.6), (2.4, 16.4), (5.5, 16.3), (9, 16.0), (12.5, 14.6), (15.5, 11.6), (17.6, 7.6), (18.4, 3.6)]; g = G_('ido', 'iron')
rs = [[tuple(q) for q in ring(0, 0, z, r_, n, .010*rng.normal(0, 1, n)*(1 if 0 < i < 7 else 0))] for i, (z, r_) in enumerate(Hs)]; o = sweep('w', rs, M('ido'), cap=False, smooth=False); ln = np.r_[0, np.cumsum([math.hypot(Hs[i+1][0]-Hs[i][0], Hs[i+1][1]-Hs[i][1]) for i in range(7)])]; o.data.flip_normals(); uvs(o, lambda u, v, c, q: (u*40, float(np.interp(v, np.linspace(0, 1, 8), ln))/2.6)); part('Pit', 'ido', [o])
V = [(0, 0, 0)]+[(16.8*i/9*math.cos(a), 16.8*i/9*math.sin(a), .02*wob(i*3, a*4)) for i in range(1, 10) for a in np.arange(40)*2*math.pi/40]; F = [(0, 1+k, 1+(k+1) % 40) for k in range(40)]+[(1+(i-1)*40+k, 1+i*40+k, 1+i*40+(k+1) % 40, 1+(i-1)*40+(k+1) % 40) for i in range(1, 9) for k in range(40)]; o = mesh('f', V, F, mat=M('ido')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, q: (c.x/2.6, c.y/2.6)); part('PitF', 'ido', [o], 'PitFloor')
put('Pit', cx, cy, zb); L.append(('PitFloor', cx, cy, zb, 0, 0, 1))
for i in range(8): a = i*math.pi/4+.39; x, y = cx+16.1*math.cos(a), cy+16.1*math.sin(a); L.append(('Rib', round(x, 2), round(y, 2), zb, round(math.degrees(a)-90, 1), 0, 1))
part('Rib', 'ido', [box((0, .1, 5.2), (1.5, 1.2, 10.8), 'ido', .06, sc=2.6), box((0, -.05, .4), (1.8, 1.4, .9), 'ido', .06, sc=2.6)])
def web(n_, spans):
    ps = []
    for (p, q, sg) in spans:
        p, q = Vector(p), Vector(q); m_ = [p.lerp(q, t)-Vector((0, 0, sg*4*t*(1-t))) for t in np.linspace(0, 1, 13)]; ps.append(tube(m_, .035, 'shoji', 5, .6))
        for k in range(2, 11): L_ = random.uniform(.2, 1.3); ps.append(tube([m_[k], m_[k]+Vector((random.gauss(0, .1), random.gauss(0, .1), -L_*.6)), m_[k]+Vector((random.gauss(0, .16), random.gauss(0, .16), -L_))], [.02, .010, .004], 'shoji', 4, .5))
        for k in (3, 7): e = m_[k]+Vector((random.uniform(-3, 3), random.uniform(-3, 3), random.uniform(1.2, 3))); ps.append(tube([m_[k], e], .014, 'shoji', 4, .5))
    part(n_, 'shoji', ps)
at = lambda a, z, r_=15.7: (r_*math.cos(math.radians(a)), r_*math.sin(math.radians(a)), z)
web('Web', [(at(10, 9), at(150, 11), 2.2), (at(60, 12), at(205, 7.5), 1.8), (at(100, 8), at(-30, 11.5), 2.4), (at(170, 9.5), at(310, 9), 2.0), (at(230, 12), at(20, 8), 2.6)]); put('Web', cx, cy, zb)
web('WebLow', [(at(78, 6.5), at(112, 4.8), .5), (at(70, 4), at(98, 7), .5), (at(150, 6), at(176, 3.6), .5), (at(8, 6.4), at(34, 4), .5), (at(200, 5), at(224, 7), .5), (at(318, 6), at(344, 4), .5)]); put('WebLow', cx, cy, zb)
g = G_('iron'); g['iron'] += [box((0, 0, 0), (.16, .10, .5), 'iron', .01), tube([(0, -.02, .16), (0, -.45, .26), (0, -.85, .20)], .03, 'iron', 7), tube([(0, -.02, -.16), (0, -.5, .22)], .02, 'iron', 6)]; build('Hook', g)
for i, k in enumerate(('yanagi', 'hashi', 'ido', 'yashiro')): a = math.radians((150, 30, 210, 330)[i]); x, y = cx+15.6*math.cos(a), cy+15.6*math.sin(a); put('Hook', x, y, zb+2.5, math.degrees(a)-90); PT['pit_'+k] = (cx+14.8*math.cos(a), cy+14.8*math.sin(a), zb+2.2)
for a, r_ in ((95, 12), (82, 12.4), (190, 12.5), (355, 12.2), (270, 13.2), (260, 12.8), (130, 13), (45, 12.7)): x, y = cx+r_*math.cos(math.radians(a)), cy+r_*math.sin(math.radians(a)); put('Zen', x, y, zb, random.uniform(0, 360), 0, 1.25)
LIGHT += [(cx, cy, 13.0, 60, 2.2, 1), (cx, cy+9, 3.2, 26, 1.0, 1), (cx-9, cy-6, 3.2, 24, .8, 1), (cx+9, cy-6, 3.2, 24, .8, 1)]; PT['pit'] = (cx, cy-9.5); PT['pitHome'] = (cx, cy+7)
solid((cx, cy, zb, 0), (0, 0, -1), (36, 36, 2), 'Floor')
for i in range(20): a = i*18; x, y = cx+17.0*math.cos(math.radians(a)), cy+17.0*math.sin(math.radians(a)); SOLID.append((round(x, 2), round(y, 2), zb+4, a+90, 0, 5.6, 1.4, 9, 'House'))
# 草・岩・沈んだ物
n_ = 0
while n_ < 520:
    X, Y = random.uniform(-30, 30), random.uniform(-168, 8); d = sd(X, Y)
    if d < .6 or d > 14 or random.random() < d/15 or math.hypot(X+17.6, Y+83) < 6 or math.hypot(X+16.6, Y+50) < 5 or math.hypot(X-14.6, Y+50.6) < 2.6 or math.hypot(X-11, Y+115.6) < 4 or math.hypot(X+10.6, Y+118) < 4: continue
    n_ += 1; k = n_ % 13; put('Boulder' if k == 0 else 'Kui' if k in (1, 2) else random.choice(('Reed', 'Reed', 'ReedB')), X, Y, land(X, Y)-.05+(.5 if k in (1, 2) else 0), random.uniform(0, 360), random.gauss(0, 4), random.uniform(.8, 1.4) if k else random.uniform(.5, 1.1))
for x, y, a in ((13, -128, 20), (-14, -109, 100), (13.6, -78, 60), (-15.5, -70.5, 10), (13.5, -44, 140), (-12.6, -38, 60), (12.2, -22, 10), (-11.8, -9, 70), (8.8, -100.8, 30)): put('Wreck', x, y, land(x, y)+.5, a, random.gauss(0, 6), random.uniform(.9, 1.4))
for _ in range(26):
    X, Y = random.uniform(-14, 14), random.uniform(-160, -5); d = sd(X, Y)
    if d < -.4: put('Paper3', X, Y, hy(Y)+.02, random.uniform(0, 360), 0, 1.)
part('Paper3', 'sutra', [box((random.uniform(-.6, .6), random.uniform(-.6, .6), .02+.01*i), (.21, .30, .004), 'sutra', 0, (random.gauss(0, .08), random.gauss(0, .08), random.uniform(0, 6)), .6) for i in range(2)])
for X, Y, a in ((3.0, -144, 200), (-3.0, -103.4, 30), (3.2, -36.6, 210)): put('Jizo', X, Y, hy(Y), a); solid((X, Y, hy(Y), a), (0, 0, .6), (.6, .6, 1.2))
PT['jizo'] = (3.0, -144)
for x, y, a in ((-4.6, -107.4, 10), (4.4, -108, -20), (4.6, -39.6, 0), (-4.4, -29.4, 10)): put('Toro', x, y, hy(y)-.05, a, random.gauss(0, 3)); solid((x, y, hy(y), 0), (0, 0, 1), (.6, .6, 2))
for k in range(len(H)-1):
    (a, za), (b, zb_) = H[k], H[k+1]; b = min(b, 22); a = max(a, -198); q = math.hypot(b-a, zb_-za); SOLID.append((0, round((a+b)/2, 2), round((za+zb_)/2-1.0/math.cos(math.atan2(zb_-za, b-a)), 3), 0, round(math.degrees(math.atan2(zb_-za, b-a)), 3), 60, round(q+.05, 3), 2., 'Floor'))
VIEWS = dict(a=((3, -133, 3.4), (-3, -114, .6), 22, (.4, -126, 0)), boat=((-1, -122, 3.0), (14, -114.5, 1.2), 22, (4.6, -118, 0)), loft=((-66.4, -120.6, 1.9), (-71.5, -116.4, .9), 17, (-68.6, -118.4, 0)), loft2=((-73.6, -119.5, 2.0), (-66.6, -117.6, 1.0), 17, (-70.4, -118.6, 0)), yard=((4, -100, 1.6), (-5, -82, .2), 22, (0, -92, -1.2)), bridge=((3.5, -76, 1.2), (-3, -62, -.2), 22, (0, -72, -1.2)), forge=((-6, -56, 1.4), (-17, -49, -.2), 22, (-10.5, -52, -1.2)), shrine=((4, -58, 1.4), (14, -50, -.2), 22, (7.5, -53, -1.2)), well=((3, -28, .2), (-.5, -13, -1.8), 22, (.8, -21, -2.6)), pit=((2, 97.5, .6), (0, 114, .9), 17, (.4, 103, -2.6)), up=((0, 98, -1), (0, 112, 9), 16, (.4, 103, -2.6)), wil=((2, -86, 1.6), (-12, -97, 1.2), 22, (-3, -90, -1.2)))
