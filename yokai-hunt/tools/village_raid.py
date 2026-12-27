# 里の東の「祭り場」：催しの討伐へ出る大鳥居、もらえる装いの展示台、交換所、札場、太鼓。rbx_village.py の中で読む
# raid_kits() は部品、raid_place() は置き場所。催しの間だけ出る飾り（旗・門松・幕）は RAID に分ける
PLZ = (20.5, -10.6); PR = 8.4; LANE = 2.0
def raid_tex():
    a = cv2.imread(f'{OUT}/raidflag_src.png').astype(np.float32); save('raidflag', a, .92, 2.5)
def banner(k, w, h, z1, x0=.07, n=20):      # 旗布。k=0 絵、1 字。裏からも字が正しく読めるよう、裏は別の面にする
    out = []
    for s in (1, -1):
        V = [(x0+w*i/8, s*.004+.07*math.sin(j*.45+i*.55)*(i/8)+.03*math.sin(i*1.4)*(j/n), z1-h*j/n) for j in range(n+1) for i in range(9)]; F = [(j*9+i, j*9+i+1, (j+1)*9+i+1, (j+1)*9+i) for j in range(n) for i in range(8)]; 
        o = mesh('bn', V, [f[::-1] for f in F] if s < 0 else F, mat=M('raidflag')); o.data.uv_layers.new(); d = o.data.uv_layers.active.data
        for p in o.data.polygons:
            for li in p.loop_indices: vi = o.data.loops[li].vertex_index; i, j = vi % 9, vi//9; u = i/8 if s < 0 else 1-i/8; d[li].uv = ((k+.004+u*.992)/2, 1-j/n)
        out.append(o)
    return out
def rope(pts, r, m='thatch', tw=2.6, n=9):      # 三つ撚りの太い縄
    P = [np.array(p, float) for p in pts]; o = []
    for q in range(3):
        rg = []
        for i, p in enumerate(P):
            d = P[min(i+1, len(P)-1)]-P[max(i-1, 0)]; d /= np.linalg.norm(d); u = np.cross(d, (0, 1., 0)); u /= np.linalg.norm(u); v = np.cross(d, u); a = q*2.094+i*tw/3; c = p+r*.52*(u*math.cos(a)+v*math.sin(a)); rg.append([tuple(c+r*.56*(u*math.cos(t)+v*math.sin(t))) for t in np.arange(n)*2*math.pi/n])
        s = sweep('rp', rg, M(m)); cube(s, .5); o.append(s)
    return o
def shide_(x, y, z, s=1.):      # 紙垂：折れて下がる四枚
    o = []
    for i in range(4): o.append(box((x+s*(.045 if i % 2 else -.045), y-.01*i, z-s*(.09+.135*i)), (s*.13, .006, s*.15), 'plaster', 0, (0, .22, 0)))
    return ware(o, 'shiro')
def sag(x0, x1, z, d, n=22): return [(x0+(x1-x0)*i/n, 0, z-d*(1-(2*i/n-1)**2)) for i in range(n+1)]
RROPE = []
def raid_kits():
    raid_tex()
    for nm, k in (('HataE', 0), ('HataJ', 1)):
        kit(nm, raidflag=banner(k, 1.6, 3.2, 4.25), bamboo=[rod_((0, 0, -.1), (0, 0, 4.75), .04, .026, 9, 'bamboo'), rod_((-.08, 0, 4.29), (1.78, 0, 4.29), .02, .016, 7, 'bamboo')]); cube(K[nm+'Bamboo'], 1.)
    # 大鳥居：朱塗り。黒い笠木、額、太い注連縄
    g = lambda x: lathe(((-.05, .40), (.55, .40), (.56, .33), (5.1, .27)), 20, 'shu', 1.6, 1.6, 1.4)
    a, b_ = g(0), g(0); a.location, b_.location = (-2.5, 0, 0), (2.5, 0, 0); ft = [lathe(((-.05, .43), (.62, .43), (.64, .36)), 20, 'kurot', 1.6, 1.6, 1.) for _ in (0, 1)]; ft[0].location, ft[1].location = (-2.5, 0, 0), (2.5, 0, 0)
    ks = sweep('ks', [[(x, y*(1+.05*abs(x)/4), z+.05*(abs(x)/3.6)**3*4) for y, z in ((-.36, 5.42), (.36, 5.42), (.46, 5.82), (0, 5.95), (-.46, 5.82))] for x in np.linspace(-4.1, 4.1, 15)], M('kurot'), smooth=False); cube(ks, 1.2)
    sm = sweep('sm', [[(x, y, z+.05*(abs(x)/3.6)**3*4) for y, z in ((-.27, 5.02), (.27, 5.02), (.30, 5.44), (-.30, 5.44))] for x in np.linspace(-3.75, 3.75, 15)], M('shu'), smooth=False); cube(sm, 1.4)
    kit('Otorii', shu=[a, b_, sm, box((0, 0, 4.05), (6.7, .26, .42), 'shu', .02, sc=1.4, along=0)]+[box((q*3.0, 0, 4.05), (.10, .34, .52), 'shu', .01) for q in (-1, 1)], kurot=ft+[ks, box((0, -.06, 4.56), (.82, .34, .86), 'kurot', .03)], kin=[box((0, -.245, 4.56), (.58, .02, .64), 'kin', .005, sc=.8)])
    wd = [shide_(x, -.10, 3.86-.62*(1-(x/2.1)**2)-.06, 1.35) for x in (-1.5, -.75, 0, .75, 1.5)]
    tas = [sweep('ts', [ring(x, 0, z0+q, r_, 10) for q, r_ in ((0, .03), (-.06, .06), (-.38, .085), (-.42, .07))], M('thatch')) for x in (-1.12, -.38, .38, 1.12) for z0 in [3.86-.62*(1-(x/2.1)**2)-.10]]; [cube(o, .5) for o in tas]
    kit('Shime', thatch=rope(sag(-2.3, 2.3, 3.86, .62), .13)+tas, mono=[o for q in wd for o in q])
    # 石段：鳥居の奥、霧の中へ上る
    st = []
    for i in range(16): st += [box((x*1.52+random.uniform(-.02, .02), i*.42, .08+i*.16), (1.48, .50, .20), 'stone', .025, (0, 0, random.gauss(0, .004)), 1.3) for x in (-1, 0, 1)]
    st += [box((q*2.55, 3.15, 1.32), (.42, 7.4, .34), 'stone', .03, (math.atan2(.16, .42), 0, 0), 1.3) for q in (-1, 1)]; kit('Dan', stone=st)
    # 展示台：板の間に朱の高欄、金地に松の屏風、小屋根と紅白の幕
    pk = [P_((-2.35+(i+.5)*.235, 0, .52), (.23, 2.5, .07), .005, along=1) for i in range(20)]+[P_((0, q*1.24, .34), (4.8, .1, .34), .01, along=0) for q in (-1, 1)]+[P_((q*2.38, 0, .34), (.1, 2.5, .34), .01, along=1) for q in (-1, 1)]+[P_((0, -1.55, .26), (1.5, .36, .07), .01, along=0), P_((0, -1.55, .12), (1.4, .30, .22), .01, along=0)]
    pk += [P_((q*2.3, y, 1.95), (.17, .17, 3.0), .012) for q in (-1, 1) for y in (-1.12, 1.12)]+[P_((0, y, 3.38), (5.0, .15, .20), .01, along=0) for y in (-1.12, 1.12)]+[P_((q*2.3, 0, 3.38), (.15, 2.5, .2), .01, along=1) for q in (-1, 1)]
    pk += roof(5.7, 3.7, 4.55, 3.42, 'plank', .12, .05, .006, 0)
    by = []
    for i in range(6):      # 折れた屏風。絵は byobu の上半分
        x0, x1 = -1.68+i*.56, -1.12+i*.56; y0, y1 = (.92, .74) if i % 2 else (.74, .92); o = mesh('by', [(x0, y0, .58), (x1, y1, .58), (x1, y1, 2.38), (x0, y0, 2.38)], [(0, 1, 2, 3)], mat=M('byobu'), smooth=False); o.data.uv_layers.new(); d = o.data.uv_layers.active.data
        for li, (u, v) in zip(o.data.polygons[0].loop_indices, ((i/6, .505), ((i+1)/6, .505), ((i+1)/6, .995), (i/6, .995))): d[li].uv = (u, v)
        by.append(o); a_ = math.atan2(y1-y0, .56); pk.append(P_(((x0+x1)/2, (y0+y1)/2+.025, 1.48), (.585, .03, 1.84), 0, (0, 0, a_)))
    ko = [box((q*1.62, -1.17, z), (1.36, .07, .07), 'shu', .008, sc=.8, along=0) for q in (-1, 1) for z in (.80, 1.05)]+[box((q*x, -1.17, .82), (.09, .09, .56), 'shu', .01, sc=.8) for q in (-1, 1) for x in (.94, 2.24)]
    gi = [lathe(((0, .05), (.03, .065), (.08, .05), (.13, .012)), 12, 'kin', 1, 1, .4) for _ in range(4)]
    for o, x in zip(gi, (-2.24, -.94, .94, 2.24)): o.location = (x, -1.17, 1.10)
    # 刀掛け：黒漆。右手前
    kk = [box((1.15, -.35, .62), (1.25, .34, .07), 'kurot', .01, sc=.8)]+[box((1.15+q*.44, -.35, .92), (.06, .10, .58), 'kurot', .008, sc=.8) for q in (-1, 1)]+[box((1.15+q*.44, -.35-.09*s_, z), (.05, .035, .10), 'kurot', .005, sc=.8) for q in (-1, 1) for z in (.99, 1.21) for s_ in (-1, 1)]+[box((1.15+q*.44, -.35, z), (.05, .20, .05), 'kurot', .005, sc=.8) for q in (-1, 1) for z in (.93, 1.15)]
    kit('Kazari', plank=pk, shu=ko, kin=gi, byobu=by, kurot=kk+[lathe(((.55, .52), (.62, .52), (.63, .46), (.70, .46)), 28, 'kurot', 1, 1, .9)], stone=[box((q*2.3, y, .08), (.42, .42, .24), 'stone', .03) for q in (-1, 1) for y in (-1.12, 1.12)])
    K['KazariKurot'].data.vertices  # 丸い台は、人形の立つ所
    # 紅白の幕：軒から短く垂らし、中央を絞る
    mk = []
    for i in range(20): x0 = -2.25+i*.225; mk += hung(x0, x0+.225, 3.28, .30+.16*abs((i+.5)/10-1)**1.5, 'beni' if i % 2 else 'shiro', .02)
    for o in mk: o.location.y = -1.24
    kit('Maku', mono=mk)
    # 門松と鏡餅
    km = []
    for a_, h_ in ((90, 1.42), (215, 1.16), (325, .92)):
        x, y = .075*math.cos(math.radians(a_)), .075*math.sin(math.radians(a_)); c = sweep('km', [[(x+.068*math.cos(t), y+.068*math.sin(t), z+(-.10*math.sin(t) if z > .8 else 0)) for t in np.arange(12)*math.pi/6] for z in (.1, h_)], M('bamboo')); cube(c, .8); km.append(c)
    wr = [lathe(((0, .235), (.12, .25), (.42, .235), (.5, .22)), 18, 'thatch', 1, 1, .6)]+[(lambda o: (setattr(o, 'location', (0, 0, z)), o)[1])(lathe(((-.025, .24), (0, .268), (.025, .24)), 16, 'thatch', 1, 1, .3)) for z in (.12, .25, .38)]
    pn = []
    for i in range(22):
        a_ = i*2.4; r0 = .16; e = (.33+.12*random.random()); t = (e*math.cos(a_), e*math.sin(a_), .72+.30*random.random()); pn += ware(rod_((r0*math.cos(a_), r0*math.sin(a_), .46), t, .012, .007, 5), 'miso')
        for j in range(13): f_ = np.array(t)*(.60+.032*j)+np.array((r0*math.cos(a_), r0*math.sin(a_), .46))*(.40-.032*j); v = np.array((random.gauss(0, 1), random.gauss(0, 1), random.uniform(.2, 1.3))); v /= np.linalg.norm(v); pn += ware(rod_(tuple(f_), tuple(f_+v*.17), .008, .004, 3), 'ha')
    kit('Kado', bamboo=km, thatch=wr, mono=pn)
    sb = [P_((0, 0, .36), (.46, .46, .03), .004), P_((0, 0, .17), (.30, .30, .34), .006)]+[P_((q*.22, 0, .40), (.02, .46, .06), 0, along=1) for q in (-1, 1)]+[P_((0, q*.22, .40), (.46, .02, .06), 0, along=0) for q in (-1, 1)]
    mo = pot(0, 0, .375, [(0, .16), (.03, .185), (.075, .18), (.105, .13), (.115, .04)], 'shiro', 20)+pot(0, 0, .485, [(0, .11), (.025, .135), (.06, .13), (.085, .09), (.092, .03)], 'shiro', 20)+sph(0, 0, .625, .052, 'kaki', .9)+shide_(-.13, -.21, .40, .7)+shide_(.13, -.21, .40, .7); kit('Mochi', plank=sb, mono=mo)
    # 大太鼓：朱の胴、黒い鋲、台
    dr = [sweep('d', [[(r_*math.cos(t), y, 1.75+r_*math.sin(t)) for t in np.arange(28)*math.pi/14] for y, r_ in ((.72, .62), (.45, .72), (0, .77), (-.45, .72), (-.72, .62))], M('shu'), cap=False)]; [cube(o, 1.2) for o in dr]
    sk = [sweep('k', [[(r_*math.cos(t), y, 1.75+r_*math.sin(t)) for t in np.arange(28)*math.pi/14] for y, r_ in pf], M('mono')) for pf in (((-.75, .02), (-.745, .60), (-.73, .645), (-.60, .665)), ((.60, .665), (.73, .645), (.745, .60), (.75, .02)))]; fl = ware(sk, 'kawa')
    tk = [box((.688*math.cos(t), q*.62, 1.75+.688*math.sin(t)), (.045, .045, .045), 'iron', .008, (0, -t, 0), .5) for q in (-1, 1) for t in np.arange(24)*math.pi/12]
    bs = [box((q*.62, y, .62), (.12, .12, 1.28), 'shu', .01, (0, -q*.10, 0), 1.) for q in (-1, 1) for y in (-.45, .45)]+[box((0, y, z), (w_, .10, .12), 'shu', .01, sc=1., along=0) for y in (-.45, .45) for z, w_ in ((.32, 1.5), (.92, 1.3))]+[box((q*.68, 0, .32), (.10, 1.0, .10), 'shu', .01, sc=1., along=1) for q in (-1, 1)]+[box((q*.42, y, 1.14), (.34, .12, .12), 'shu', .01, (0, -q*.6, 0), 1.) for q in (-1, 1) for y in (-.45, .45)]
    kit('Taiko', shu=dr+bs, mono=fl, iron=tk)
    # 札場：大きな絵馬の形の板。催しの絵は、画面側が貼る
    kit('Ema', plank=[P_((q*1.35, 0, 1.35), (.16, .16, 2.7), .012) for q in (-1, 1)]+[P_((0, .02, 1.62), (2.5, .08, 1.42), .012, along=0)]+roof(3.5, 1.1, 3.05, 2.62, 'plank', .08, .02, .004, 0), stone=[box((q*1.35, 0, .05), (.4, .4, .22), 'stone', .03) for q in (-1, 1)])
    # 交換所：露店の骨に、紅白の日除け。棚に見本の台
    gd_ = []
    for i, x in enumerate((-.8, 0, .8)): gd_ += ware([box((x, -.12, .86), (.52, .40, .07), 'plank', .006)], 'urushi')+ware([box((x, -.12, .905), (.44, .32, .02), 'plank', .004)], 'beni')
    for i in range(12): gd_ += ware([box((-1.05+i*.19, .30, 1.52), (.11, .02, .17), 'plank', .003, (random.gauss(0, .05), 0, 0))], 'kome')+ware(rod_((-1.05+i*.19, .285, 1.63), (-1.05+i*.19, .285, 1.58), .012, .008, 5), 'beni')
    stall('Koukan', gd_); aw = K['KoukanShima']; aw.data.materials.clear(); aw.data.materials.append(M('mono')); d = aw.data.uv_layers.active.data; idx = {c: ((list(WARE).index(c) % 4)/4+.125, 1-(list(WARE).index(c)//4)/4-.125) for c in ('beni', 'shiro')}
    for p in aw.data.polygons:
        c = idx['beni' if int((p.center.x+1.42)/2.84*14+.001) % 2 else 'shiro']
        for li in p.loop_indices: d[li].uv = (c[0]+.05*math.sin(li), c[1]+.05*math.cos(li))
    nm = 'KoukanAwn'; aw.name = nm+'__mono'; K[nm] = aw; del K['KoukanShima']; G['Koukan'] = [k for k in G['Koukan'] if k != 'KoukanShima']+[nm]
    # 祭り場の石敷き（丸い）と、里の地面
    pv = []
    for r0, n_ in ((.9, 7), (1.8, 13), (2.7, 20), (3.6, 26)):
        for i in range(n_):
            a0, a1 = (i+.02+.5*(n_ % 2))/n_*2*math.pi, (i+.96+.5*(n_ % 2))/n_*2*math.pi; q0, q1 = r0-.86 if r0 > 1 else .12, r0-.03; z = .02+random.uniform(-.008, .012); V = [(q*math.cos(t), q*math.sin(t), h_) for h_ in (z, -.1) for q, t in ((q0, a0), (q1, a0), (q1, (a0+a1)/2), (q1, a1), (q0, a1), (q0, (a0+a1)/2))]; o = mesh('pv', V, [(0, 1, 2, 3, 4, 5)]+[(j, j+6, (j+1) % 6+6, (j+1) % 6) for j in range(6)], mat=M('stone'), smooth=False); o.data.uv_layers.new(); r2 = random.random(); uvs(o, lambda u, v, c, n: ((c.x+c.z)/1.3+r2, (c.y+c.z)/1.3+r2*3)); pv.append(o)
    kit('Ishi', stone=pv)
    gx, gy = 74, 90
    def gz(x, y):
        d = min(math.hypot(x-PLZ[0], y-PLZ[1])-PR, max(abs(y-PLZ[1])-LANE, 12-x, x-30) if x > 12 else 9, math.hypot(x-DEV[0], y-DEV[1])-DR-1.4 if x < -9 else 9, max(abs(y-DEV[1])-2.0, x+9) if -15 < x < -9 else 9, max(abs(y-DEV[1])-3.4, abs(x+19.8)-3.0) if x < -15 else 9); d = max(d, 0); k = 1-max(0, 1-d/3.5)**2*(3-2*max(0, 1-d/3.5)); hi = max(0, min(1, (abs(x)-14)/10)); w_ = .012*math.sin(x*1.7)*math.sin(y*2*math.pi/50*9)
        return w_+(.75+.4*math.sin(y*2*math.pi/50*2+x*.4)+.25*math.sin(y*2*math.pi/50*5-x*.7))*hi*k+max(0, (x-30)/12)*2.2*(1-abs(y)/50)*k
    v = [(-32+74*i/gx, -50+100*j/gy) for j in range(gy+1) for i in range(gx+1)]; o = mesh('g', [(x, y, gz(x, y)) for x, y in v], [(j*(gx+1)+i, j*(gx+1)+i+1, (j+1)*(gx+1)+i+1, (j+1)*(gx+1)+i) for j in range(gy) for i in range(gx)], mat=M('ground')); o.data.uv_layers.new(); uvs(o, lambda u, v, c, n: (c.x/2.7778, c.y/2.7778)); kit('SatoG', ground=[o])
def raid_place():
    X, Y = PLZ; s0 = random.getstate(); random.seed(7)
    put('Ishi', X, Y, 0, 0); put('Otorii', X+8.0, Y, 0, -90); put('Shime', X+8.0, Y, 0, -90); put('Dan', X+8.6, Y, 0, -90)
    for q in (-1, 1): solid(X+8.0, Y+q*2.5, 0, .8, .8, 6); put('Toro', X+6.6, Y+q*3.7, -.03, 20, 0, 1.1); solid(X+6.6, Y+q*3.7, 0, .7, .7, 2); LIT.append((X+6.6, round(Y+q*3.7, 2), 1.5, 12, 1.1))
    put('Kazari', X-.4, Y+7.4, 0, 0); solid(X-.4, Y+7.5, 0, 5.0, 2.7, 3.2); solid(X-.4, Y+5.85, 0, 1.5, .4, .4); LIT.append((X-.4, round(Y+6.3, 2), 2.7, 15, 1.2)); [lamp(X-.4+q*1.9, Y+6.0, 3.22, 0, 1, .74) for q in (-1, 1)]
    put('Koukan', X-1.2, Y-7.1, 0, 180); solid(X-1.2, Y-7.1, 180, 2.6, 1.05, 1.3); LIT.append((X-1.2, round(Y-6.4, 2), 1.75, 13, 1.5)); [lamp(X-1.2+q, Y-6.12, 2.12, 0, 1, .62) for q in (-1, 1)]
    put('Ema', X-6.2, Y-5.4, 0, 138); solid(X-6.2, Y-5.4, 138, 2.9, .4, 2.7); lamp(*loc(X-6.2, Y-5.4, 138, 0, -.62), 2.62, 13, 1.2, .74)
    for q in (-1, 1): put('Taiko', X+4.6, Y+q*6.4, 0, 90-q*52+90); solid(X+4.6, Y+q*6.4, 0, 1.5, 1.5, 2.4); kagari(X+1.9+q*.5, round(Y+q*5.6, 2)); kagari(X-5.3+(q < 0)*2.0, round(Y+q*(5.3+(q < 0)*.9), 2))
    for x in np.arange(3.6, 12.4, .8):      # 小路の敷石
        for q in (-.45, .42): i = random.randrange(3); random.random() > .12 and put(f'Slab{i}', x+random.uniform(-.05, .05), Y+q+random.uniform(-.06, .06), -.05+random.uniform(-.015, .015), 90+random.gauss(0, 6), random.gauss(0, 1))
    for q in (-1, 1): put('Saku', 10.2, Y+q*2.35, 0, 0, 0, 1.); solid(10.2, Y+q*2.35, 0, 3.2, .3, 1.3)
    LIT.append((9.5, Y, 2.6, 16, 1.2)); LIT.append((X, Y, 4.2, 30, 1.1))
    for x, z0, n in ((6.6, 3.0, 6), (12.6, 3.0, 6)):      # 小路の口に渡した提灯の綱
        g = [(x, round(Y+(2.3 if x < 8 else 2.9)*(i/n*2-1), 2), round(z0+.35*(i/n*2-1)**2, 2)) for i in range(n+1)]; RROPE.append(g); [lamp(*p[:2], p[2]-.03, 0, 1, .74) for p in g[1:-1]]
    a = len(L3), len(SOL), len(LIT)      # ---- ここから、催しの間だけの飾り
    put('HataJ', 6.15, Y+2.45, 0, 180, 0, .92); put('HataE', 6.15, Y-2.45, 0, 180, 0, .98)      # 通りから見える二本
    put('HataJ', X+7.6, Y+3.4, 0, 90, 0, 1.12); put('HataE', X+7.6, Y-5.2, 0, 90, 0, 1.12); put('HataE', X-5.6, Y+7.0, 0, 0, 0, 1.); put('HataJ', X+3.0, Y+7.9, 0, 0, 0, 1.)
    put('Maku', X-.4, Y+7.4, 0, 0); put('Mochi', X-2.1, Y+6.75, .56, 0, 0, 1.); [put('Kado', X-.4+q*1.55, Y+5.75, 0, q*40, 0, 1.) for q in (-1, 1)]; [put('Kado', x, Y+q*2.35, 0, q*70, 0, 1.15) for x in (12.7,) for q in (-1, 1)]
    r = (L3[a[0]:], SOL[a[1]:], LIT[a[2]:]); del L3[a[0]:], SOL[a[1]:], LIT[a[2]:]; random.setstate(s0); return r
