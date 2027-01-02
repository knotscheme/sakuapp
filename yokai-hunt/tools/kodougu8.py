# 八章の小道具8つ（鉄瓶・布を掛けた鏡・湯桶・白紙の宿帳・部屋札・飴の壺・櫛と鋏・守り袋）。見本は art/raw/ch8_kodougu.jpg。stage8.py の中で読む。色は ko8（tools/ko8.py）
def ce(o, i, f=None, s=.3):      # ko8 の i 番の升だけに貼る
    w = lambda t: abs((t % 2)-1)*.94+.03; f = f or (lambda u, v, c, n: ((c.y if abs(n.x) > .6 else c.x)/s+.5, (c.z if abs(n.z) < .6 else c.y)/s+.5))
    if not o.data.uv_layers.active: o.data.uv_layers.new()
    P_ = [v.co for v in o.data.vertices]; mid = Vector([(max(p[k] for p in P_)+min(p[k] for p in P_))/2 for k in range(3)])      # 物の真ん中から測る。折り返しが面の途中に来ると、絵が筋に伸びる
    def q(u, v, c, n): a, b = f(u, v, c-mid, n); return ((i % 4+w(a))/4, 1-(i//4+1-w(b))/4)
    uvs(o, q); return o
def me8(V, F, i, f=None, s=.3, sm=False, at=(0, 0, 0), yaw=0., rot=None):
    o = mesh('k8', [tuple(v) for v in V], F, mat=M('ko8'), smooth=sm); ce(o, i, f, s); o.location = at; o.rotation_euler = rot or (0, 0, yaw); bpy.context.view_layer.update(); return o
def ita8(P, h, i, s=.3, **k): n = len(P); return me8([(*p, 0) for p in P]+[(*p, h) for p in P], [tuple(range(n))[::-1], tuple(range(n, 2*n))]+[(a, (a+1) % n, n+(a+1) % n, n+a) for a in range(n)], i, None, s, **k)      # 板：上から見た輪郭に厚みを付ける（輪郭は左回り）
def nawa(g, P, r, n=2, tw=26., m='straw', k=4):      # 撚った縄
    P = [Vector(p) for p in P]; L_ = 0; Q = [[] for _ in range(n)]
    for i, p in enumerate(P):
        d = (P[min(i+1, len(P)-1)]-P[max(i-1, 0)]).normalized(); a = d.cross(Vector((0, 0, 1)) if abs(d.z) < .9 else Vector((0, 1, 0))).normalized(); b = d.cross(a); L_ += (p-P[i-1]).length if i else 0
        for j in range(n): t = L_*tw/r*.03+j*6.283/n; Q[j].append(tuple(p+a*r*.55*math.cos(t)+b*r*.55*math.sin(t)))
    g[m] += [tube(q, r*.62, m, k, .3) for q in Q]
def tetsubin(g, x, y, z, s=1., yaw=0.):
    R_ = lambda p: (x+s*(p[0]*math.cos(yaw)-p[1]*math.sin(yaw)), y+s*(p[0]*math.sin(yaw)+p[1]*math.cos(yaw)), z+s*p[2]); pr = [(0, .10), (.012, .125), (.045, .172), (.062, .183), (.066, .189), (.072, .184), (.105, .182), (.145, .168), (.172, .135), (.180, .116), (.181, .110), (.187, .112), (.193, .108), (.207, .070), (.214, .030), (.217, .014), (.226, .012), (.232, .021), (.243, .023), (.252, .015), (.255, .001)]
    g['ko8'].append(ce(lathe([(z+a*s, b*s) for a, b in pr], 24, 'ko8', 9., (x, y)), 3, lambda u, v, c, n: (u*4, c.z/s/.27+.5)))
    T = lambda P, r, k=8: g['ko8'].append(ce(tube([R_(p) for p in P], [q*s for q in r] if hasattr(r, '__len__') else r*s, 'ko8', k), 3, lambda u, v, c, n: (c.x*2+c.y*2+.5, c.z*2+.5)))
    T([(-.15, 0, .100), (-.195, 0, .118), (-.222, 0, .150), (-.238, 0, .186), (-.262, 0, .200)], (.036, .030, .022, .016, .015)); T([(.150*math.cos(t)*(1.02 if abs(math.cos(t)) > .7 else 1), 0, .185+.205*math.sin(t)**.72) for t in np.linspace(.02, 3.12, 17)], .0095, 6)
    for q in (-1, 1): T([(q*.146, 0, .150), (q*.153, 0, .195)], .014, 6); T([(q*.153, -.016, .188), (q*.153, .016, .188)], .007, 6)
def oke8(g, s=1.):      # 湯桶：十四枚の側板、撚った竹のたが、二つの耳
    n = 16; r = random.Random(12); rt, rb, h, th = .185, .158, .25, .018
    for i in range(n):
        a0, a1 = [6.2832*(i+q)/n for q in (.012, .988)]; ear = i in (0, n//2); H_ = h+(.105 if ear else r.uniform(-.003, .003)); w = r.uniform(-.0015, .0015); P = []
        for z_ in (0, H_):
            R0 = rb+(rt-rb)*z_/h+w; k_ = .16 if ear and z_ else 0; P += [(q*math.cos(a), q*math.sin(a), z_) for q, a in ((R0, a0+(a1-a0)*k_), (R0, a1-(a1-a0)*k_), (R0-th, a1-(a1-a0)*k_), (R0-th, a0+(a1-a0)*k_))]
        o = me8([(a*s, b*s, c*s) for a, b, c in P], [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], 14, lambda u, v, c, q, i=i, a=(a0+a1)/2: (c.z/s/.42+.5, .12+.76*(i*.37 % 1)+(c.y*math.cos(a)-c.x*math.sin(a))/s*1.4)); g['ko8'].append(o)
        if ear: a = (a0+a1)/2; [g['yami'].append(tube([(R1*s*math.cos(a), R1*s*math.sin(a), (h+.06)*s), ((R1+.001)*s*math.cos(a), (R1+.001)*s*math.sin(a), (h+.06)*s)], .013*s, 'yami', 10)) for R1 in (rt+.0068, rt-.0125)]
    g['ko8'].append(ce(lathe([(.03*s, (rb-.012)*s), (.032*s, .001)], n, 'ko8', .3), 14))
    for z_ in (.045, .175): R0 = rb+(rt-rb)*z_/h+.007; nawa(g, [(R0*s*math.cos(t), R0*s*math.sin(t), z_*s) for t in np.linspace(0, 6.2832, 41)], .0125*s, 2, 14.)
def yadocho(g, x, y, z, yaw=0., s=1.):      # 開いた宿帳。右の頁は端が破れている。両方とも白紙
    r = random.Random(8); T = lambda p: (x+s*(p[0]*math.cos(yaw)-p[1]*math.sin(yaw)), y+s*(p[0]*math.sin(yaw)+p[1]*math.cos(yaw)), z+s*p[2]); nx, ny, H_ = 9, 11, .27
    g['ko8'].append(me8([T(p) for p in ((-.222, -.147, 0), (.222, -.147, 0), (.222, .147, 0), (-.222, .147, 0), (-.222, -.147, .008), (.222, -.147, .008), (.222, .147, .008), (-.222, .147, .008))], [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], 15))
    for q in (-1, 1):
        for ly in range(2 if q > 0 else 1):      # 右は、破れた頁の下に、もう一枚
            tear = [(.018*math.exp(-((j-6.5)/1.6)**2)+.012*r.random()+(.010 if j > 8 else 0)) if q > 0 and ly else 0 for j in range(ny+1)]; zt = lambda u: .010+.030*(1-(1-min(u*4, 1))**2)*(1-.42*u**2)+.0025*ly; V, F = [], []
            for j in range(ny+1):
                for i in range(nx+1): u = i/nx; V.append(T((q*(.004+u*(.208-tear[j])), -H_/2+H_*j/ny, zt(u)+(.0022*r.random()*u if ly else 0))))
            F = [(j*(nx+1)+i, j*(nx+1)+i+1, (j+1)*(nx+1)+i+1, (j+1)*(nx+1)+i)[::q] for j in range(ny) for i in range(nx)]; ii = {k: ((k % (nx+1))/nx, (k//(nx+1))/ny) for k in range(len(V))}; o = mesh('pg', V, F, mat=M('ko8'), smooth=True); o.data.uv_layers.new(); d = o.data.uv_layers.active.data
            for p in o.data.polygons:
                for li in p.loop_indices: a, b = ii[o.data.loops[li].vertex_index]; c_ = 4+(q > 0); d[li].uv = ((c_ % 4+.02+.96*(a if q > 0 else 1-a))/4, 1-(c_//4+1-(.02+.96*b))/4)
            g['ko8'].append(o)
        zt = lambda u: .010+.030*(1-(1-min(u*4, 1))**2)*(1-.42*u**2); E_ = [(q*(.004+u*.208), v) for u, v in [(i/nx, -H_/2) for i in range(nx+1)]+[(1, H_/2)]+[(i/nx, H_/2) for i in range(nx)][::-1]]; n = len(E_); V = [T((a, b, .008)) for a, b in E_]+[T((a, b, zt((abs(a)-.004)/.208))) for a, b in E_]; g['ko8'].append(me8(V, [(i, (i+1) % n, n+(i+1) % n, n+i)[::q] for i in range(n-1)], 6, lambda u, v, c, q_: (c.x*2+.5, c.z*20+.5)))      # 紙の束の横
    for v in (-.10, -.035, .035, .10): g['straw'].append(tube([T((-.013, v, .029)), T((0, v+.003, .014)), T((.013, v, .029))], .0016*s, 'straw', 4))
def fuda(g, x, y, z, yaw, r, s=1.):      # 部屋札：角の丸い白木、麻の輪、S の鉤。z は鉤の付け根
    a = r.gauss(0, .05); w, h_, c = .055, .195, .014; P = [(-w+c, 0), (w-c, 0), (w, c), (w, h_-c), (w-c, h_), (-w+c, h_), (-w, h_-c), (-w, c)]; T = lambda u, v, d: (x+d*math.cos(yaw)-(u*math.cos(a)-v*math.sin(a))*math.sin(yaw), y+d*math.sin(yaw)+(u*math.cos(a)-v*math.sin(a))*math.cos(yaw), z+(v*math.cos(a)+u*math.sin(a))); n = 8; g['ko8'].append(me8([T(p, q-.285, d) for d in (.004, .024) for p, q in P], [tuple(range(n)), tuple(range(n, 2*n))[::-1]]+[(n+i, n+(i+1) % n, (i+1) % n, i) for i in range(n)], 14, lambda u, v, c_, q, k=r.random()*3: (c_.z*4+.5, .2+k*.2+c_.y*3.2)))
    g['yami'].append(tube([T(0, -.112, .0255), T(0, -.112, .0245)], .008, 'yami', 8)); nawa(g, [T(0, -.112, .026), T(.012, -.075, .028), T(.004, -.045, .026), T(-.010, -.072, .022), T(0, -.112, .018)], .0045, 2, 3.)
    g['iron'].append(tube([T(0, 0, -.012), T(0, .004, .012), T(0, -.014, .030), T(0, -.034, .034), T(0, -.046, .024), T(0, -.040, .012)], .0045, 'iron', 5))
def ame(g, x, y, z, s=1.):      # 飴の壺。硝子の胴だけは画面側（Quest8）の部品。ここは、底と口の輪・飴・木の蓋
    r = random.Random(6); g['ko8'] += [ce(lathe([(z+a*s, b*s) for a, b in ((.222, .062), (.226, .070), (.262, .070), (.268, .092), (.285, .094), (.302, .078), (.312, .040), (.318, .020), (.330, .026), (.342, .028), (.354, .018), (.357, .001))], 20, 'ko8', .3, (x, y)), 7, lambda u, v, c, n: (c.x*3+.5, c.y*1.2+c.z*.9+.46))]; P = []
    for _ in range(4000):
        a, q = r.uniform(0, 6.283), .070*math.sqrt(r.random()); p = (q*math.cos(a), q*math.sin(a), .024+.092*r.random()**1.1)
        if all(math.dist(p, o) > .0305 for o in P): P.append(p)
    for i, p in enumerate(P): R_ = .0172; V = [(p[0]+R_*math.cos(v)*math.cos(u), p[1]+R_*math.cos(v)*math.sin(u), p[2]+R_*math.sin(v)) for v in (-1.57, -.75, 0, .75, 1.57) for u in np.linspace(0, 6.283, 9)[:-1]]; g['ko8'].append(me8([(x+a*s, y+b*s, z+c*s) for a, b, c in V], [(j*8+k, j*8+(k+1) % 8, (j+1)*8+(k+1) % 8, (j+1)*8+k) for j in range(4) for k in range(8)], 8+r.randrange(6), lambda u, v, c, n: (c.x*20+.5, c.z*20+.5), sm=True))
def kushi(g, x, y, z, yaw=0., s=1.):      # 櫛：弓なりの背と、細い歯
    n = 14; up = [(.085*math.cos(t), .046*math.sin(t)+.004) for t in np.linspace(.0, 3.1416, n)]; lo = [(-.070+.140*i/8, .012+.016*math.sin(3.1416*i/8)) for i in range(9)]; P = up+[(-.085, -.032), (-.076, -.032)]+lo+[(.076, -.032), (.085, -.032)]; c, q = math.cos(yaw), math.sin(yaw); T = lambda a, b, h: (x+s*(a*c-b*q), y+s*(a*q+b*c), z+h*s); m = len(P); o = [T(a, b, 0) for a, b in P]+[T(a, b, .008) for a, b in P]
    F = [(i, i+1, m-1-(i*(m-n-1)//(n-1))) for i in range(0)]      # 面は、背と歯の元を帯で結ぶ
    U = np.linspace(-.085, .085, 25); f1 = lambda a: .046*math.sqrt(max(0, 1-(a/.085)**2))+.004; f0 = lambda a: .012+.016*math.sin(3.1416*(min(max(a, -.07), .07)+.07)/.14) if abs(a) < .0745 else -.032; V = []
    for a in U: V += [T(a, f0(a), 0), T(a, f1(a), 0), T(a, f1(a), .008), T(a, f0(a), .008)]
    F = [(4*i+j, 4*i+(j+1) % 4, 4*(i+1)+(j+1) % 4, 4*(i+1)+j) for i in range(24) for j in range(4)]+[(3, 2, 1, 0), (96, 97, 98, 99)]; fu = lambda u, v, c_, n_: (c_.y*4+.5, c_.x*4+.5); g['ko8'].append(me8(V, F, 7, fu))
    for i in range(23): a = -.066+.132*i/22; V = [T(a+p, b, h) for h in (.001, .007) for p, b in ((-.0017, f0(a)+.003), (-.0008, -.032), (.0008, -.032), (.0017, f0(a)+.003))]; g['ko8'].append(me8(V, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], 7, fu))
def hasami(g, x, y, z, yaw=0., s=1.):      # 左手用の、支点のある鋏：刃は少し開く
    for k in (-1, 1):
        a = yaw+k*.13; T = lambda p, h, k=k, a=a: (x+s*(p[0]*k*math.cos(a)-p[1]*math.sin(a)), y+s*(p[0]*k*math.sin(a)+p[1]*math.cos(a)), z+s*(h+(.004 if k > 0 else 0))); P = [(-.006, -.014), (.007, -.014), (.012, .012), (.009, .060), (.0, .112), (-.005, .060)]; n = 6; F = [tuple(range(n)), tuple(range(n, 2*n))[::-1]]+[(i, n+i, n+(i+1) % n, (i+1) % n) for i in range(n)]
        g['ko8'].append(me8([T(p, h) for h in (.007, .003) for p in P], F, 3, lambda u, v, c, n_: (c.x*4+.5, c.y*4+.5))); q = -k*0+1
        g['ko8'].append(ce(tube([T((.004+.034*math.sin(t)+.020*(1-math.cos(t))/2*1, -.014-.047*(1-math.cos(t))-.004), .005) for t in np.linspace(0, 5.9, 16)], .0048*s, 'ko8', 6), 3))
    g['ko8'].append(ce(lathe([(z+.002*s, .006*s), (z+.013*s, .006*s), (z+.015*s, .001)], 8, 'ko8', .3, (x, y)), 2))
def kagami(g, x, y, z, s=1., yaw=0.):      # 布を掛けた丸鏡。前は -y
    c0, s0 = math.cos(yaw), math.sin(yaw); T = lambda a, b, h: (x+s*(a*c0-b*s0), y+s*(a*s0+b*c0), z+s*h); q8 = lambda c, z_, m='taku6', al=0, b=.006: g[m].append(bx(T(*c), tuple(v*s for v in z_), m, b, (0, 0, yaw), 1., al)); zc, R_ = .435, .165
    q8((0, 0, .066), (.36, .20, .032)); q8((0, 0, .044), (.33, .175, .018)); [q8((a*.145, b*.075, .018), (.07, .045, .036)) for a in (-1, 1) for b in (-1, 1)]; q8((0, .012, .17), (.055, .04, .20), al=2); [q8((a*.040, .012, h_), (w, .034, .05), al=0) for a in (-1, 1) for h_, w in ((.105, .06), (.225, .045))]
    ho = [T((R_+.022)*math.cos(t), .012, zc+(R_+.022)*math.sin(t)) for t in np.linspace(3.02, 6.40, 20)]; g['taku6'].append(tube(ho, [.010*s]+[.016*s]*18+[.010*s], 'taku6', 6)); [g['taku6'].append(tube([T(a*(R_+.020), .012, zc+.02), T(a*(R_+.034), .012, zc+.045)], .013*s, 'taku6', 7)) for a in (-1, 1)]
    n = 36; rr = [(-.012, 0.001), (-.012, R_-.020), (-.020, R_-.015), (-.020, R_-.006), (-.014, R_), (.012, R_), (.012, .001)]; V = [T(q*math.cos(6.2832*i/n), b, zc+q*math.sin(6.2832*i/n)) for b, q in rr for i in range(n)]; g['ko8'].append(me8(V, [(j*n+i, j*n+(i+1) % n, (j+1)*n+(i+1) % n, (j+1)*n+i)[::-1] for j in range(len(rr)-1) for i in range(n)], 2, lambda u, v, c, q: (c.x*c0/s*2.6+.5, c.z/s*2.6+.5)))
    nu, nv = 22, 34; V = []; r = random.Random(5); jag = [r.uniform(-.018, .02)+.03*math.sin(i*.8) for i in range(nu+1)]; ja2 = [r.uniform(-.02, .02) for _ in range(nu+1)]      # 布：右の半分へ掛かり、縁から前と後ろへ垂れる
    for j in range(nv+1):
        for i in range(nu+1):
            u = i/nu; a = .005+u*.215; top = zc+(math.sqrt(max(0, (R_+.012)**2-min(a, R_+.004)**2)) if a < R_+.004 else .055)-(.9*(max(0, a-R_)))*1.; f_, ln = (-1, .30+.10*u+jag[i]) if j < nv/2 else (1, .20+.12*u+ja2[i]); t = abs(j-nv/2)/(nv/2); a2 = a-.05*(1-u)**2*t*0+.022*math.sin(t*2.2)*u; fold = .011*math.sin(u*21+t*1.6)*min(1, t*2.2)+.006*math.sin(u*47+2)*t; b = f_*(.034*min(1, t*14)**.5+.010*t)+fold; V.append(T(a2+(.05*(1-u)*t if u < .3 and f_ < 0 else 0), b, max(top+.011-ln*t, .12)))
    F = [(j*(nu+1)+i, (j+1)*(nu+1)+i, (j+1)*(nu+1)+i+1, j*(nu+1)+i+1)[::-1] for j in range(nv) for i in range(nu)]; o = me8(V, F, 0, None, .5, sm=True); g['ko8'].append(o); g['ko8'].append(me8(V, [f_[::-1] for f_ in F], 0, None, .5, sm=True)); [setattr(v, 'co', v.co+v.normal*.0025) for v in g['ko8'][-1].data.vertices]
def mamori(g, x, y, z, s=1., yaw=0.):      # 藍の守り袋。口を麻紐で結ぶ。立てて置く
    n = 26; pr = [(0, .030, .010), (.004, .044, .017), (.02, .050, .023), (.05, .046, .023), (.075, .034, .018), (.090, .019, .012), (.096, .016, .011), (.103, .021, .013), (.116, .034, .017), (.122, .033, .013), (.112, .020, .008), (.100, .006, .004)]; c0, s0 = math.cos(yaw), math.sin(yaw); T = lambda a, b, h: (x+s*(a*c0-b*s0), y+s*(a*s0+b*c0), z+s*h); V = []
    for h, w, d in pr:
        for i in range(n): t = 6.2832*i/n; k = 1+(.10*math.sin(t*9) if h > .07 else .03*math.sin(t*5+h*60)); sq = lambda v: math.copysign(abs(v)**.75, v); V.append(T(w*k*sq(math.cos(t)), d*k*sq(math.sin(t)), h+(.003*math.sin(t*7) if h > .11 else 0)))
    g['ko8'].append(me8(V, [(j*n+i, j*n+(i+1) % n, (j+1)*n+(i+1) % n, (j+1)*n+i) for j in range(len(pr)-1) for i in range(n)]+[tuple(range(n))[::-1]], 1, None, .16, sm=True)); nawa(g, [T(.0195*math.cos(t), .0150*math.sin(t), .096) for t in np.linspace(0, 6.283, 17)], .0032*s, 2, 3.)
    for q in (-1, 1): nawa(g, [T(0, -.017, .096), T(q*.016, -.021, .108), T(q*.034, -.020, .106), T(q*.036, -.021, .094), T(q*.018, -.021, .091), T(0, -.017, .096)], .003*s, 2, 3.); nawa(g, [T(0, -.017, .096), T(q*.018, -.024, .082), T(q*.034, -.026, .064), T(q*.044, -.022, .044)], .003*s, 2, 3.); g['straw'].append(tube([T(q*.044, -.022, .046), T(q*.0455, -.022, .036)], (.0048*s, .0062*s), 'straw', 6))
KEYS6 = (*KEYS6, 'ko8')
