import re
p='tools/dog.py'; s=open(p).read()
a=s.index('def build(n, d):'); b=s.index('def skel(B, LIMB, SOFT):')
new='''def curve(P, n=10):
    """点を通る、なめらかな線（Catmull-Rom）。列は x y z 太さ"""
    P = A(P, float); Q = np.vstack([2*P[0]-P[1], P, 2*P[-1]-P[-2]]); o = []
    for i in range(1, len(Q)-2):
        for t in np.arange(n)/n: o.append(.5*(2*Q[i]+(Q[i+1]-Q[i-1])*t+(2*Q[i-1]-5*Q[i]+4*Q[i+1]-Q[i+2])*t*t+(3*Q[i]-Q[i-1]-3*Q[i+1]+Q[i+2])*t**3))
    return A(o+[P[-1]])


def build(n, d):
    """胴・首・頭・足・尾を、一つのつながった形として彫る（継ぎ目を作らない）。目と首紐だけ別"""
    from sculpt import Field, rot
    from mob_shape import ndi
    import os
    class F_(Field):      # 遠い所も正しい距離で始める。大きく溶け合わせても、段ができない
        def __init__(s, *a): super().__init__(*a); s.f[:] = 1e3
        def tube(s, P, k, n=8, mir=True, sub=False):
            Q = curve(P, n); h = F_.__new__(F_); h.lo, h.h, h.n = s.lo, s.h, s.n; m = 2.2*k+34
            for g in ((1, -1) if mir else (1,)):
                q = Q*[g, 1, 1, 1]; lo, hi = (q[:, :3]-q[:, 3:]).min(0)-m, (q[:, :3]+q[:, 3:]).max(0)+m; i = np.maximum(0, np.floor((lo-s.lo)/s.h).astype(int)); j = np.minimum(s.n, np.ceil((hi-s.lo)/s.h).astype(int)+1)
                X, Y, Z = np.meshgrid(*[(s.lo[e]+s.h*np.arange(i[e], j[e])).astype(np.float32) for e in range(3)], indexing='ij', sparse=True); D = None
                for u, v in zip(q[:-1], q[1:]):
                    w = v[:3]-u[:3]; L = w @ w+1e-6; t = np.clip(((X-u[0])*w[0]+(Y-u[1])*w[1]+(Z-u[2])*w[2])/L, 0, 1); e = np.sqrt((X-u[0]-t*w[0])**2+(Y-u[1]-t*w[1])**2+(Z-u[2]-t*w[2])**2)-(u[3]+(v[3]-u[3])*t); D = e if D is None else np.minimum(D, e)
                sl = tuple(slice(e, r) for e, r in zip(i, j)); o = s.f[sl]; D = D.astype(np.float32)
                if sub: D = -D; r = np.maximum(k-np.abs(o-D), 0)/k; s.f[sl] = np.maximum(o, D)+r*r*k/4
                else: r = np.maximum(k-np.abs(o-D), 0)/k; s.f[sl] = np.minimum(o, D)-r*r*k/4
        def _put(s, fn, lo, hi, k, sub=False): Field._put(s, fn, A(lo)-1.3*k-26, A(hi)+1.3*k+26, k, sub)
        def at(s, p): return ndi.map_coordinates(s.f, ((A(p, float)-s.lo)/s.h).T, order=1, mode='nearest')
        def shoot(s, p, v):      # p から v の向きへ進み、表面に当たる点
            v = A(v, float)/np.linalg.norm(v); t = np.arange(0, 260, .5); q = A(p, float)+t[:, None]*v; f = s.at(q); i = np.flatnonzero(f > 0); return q[i[0]] if len(i) else q[-1]
    r = np.random.default_rng(4); s = F_((-196, -492, -4), (196, 376, 850), 2.9); E, T = s.ell, s.tube; o = []
    # 胴：深い胸、上がった腹、平らな背
    E((0, -150, 445), (104, 140, 152), 30, mir=False); E((0, -20, 452), (98, 170, 122), 60, mir=False); E((0, 130, 470), (92, 150, 104), 60, mir=False); E((0, 222, 462), (98, 92, 112), 60, mir=False); E((0, -232, 440), (78, 74, 92), 50, mir=False)
    T([(0, -150, 520, 84), (0, -205, 575, 90), (0, -248, 640, 90)], 50, mir=False); T([(0, -290, 455, 56), (0, -300, 520, 58), (0, -300, 580, 52)], 46, mir=False)      # 首と、のど
    # 足
    T([(62, -140, 470, 62), (80, -148, 380, 58), (84, -140, 300, 46), (84, -124, 230, 38), (84, -124, 150, 32), (84, -130, 70, 29), (84, -140, 32, 30)], 34)
    T([(60, 200, 460, 80), (86, 196, 390, 82), (96, 196, 310, 62), (104, 238, 240, 41), (110, 300, 180, 30), (112, 322, 150, 27), (112, 322, 80, 25), (112, 314, 34, 27)], 34)
    for q in (1, -1):
        for x, y, w in ((84, -166, 1.), (112, 288, .92)):
            s.ell((q*x, y, 24), (34*w, 40*w, 24), 14, mir=False)
            for k in (-1.5, -.5, .5, 1.5): s.ell((q*(x+k*16*w), y-30+abs(k)*8, 19), (10.5*w, 21, 17), 4, mir=False); s.ell((q*(x+k*16.5*w), y-52+abs(k)*8, 10), (3.6, 8, 4.6), 1.5, mir=False)
    # 頭：広い額と頬、短めの鼻面
    E((0, -288, 690), (92, 84, 80), 30, mir=False); E((50, -272, 640), (52, 62, 60), 34); T([(0, -330, 650, 56), (0, -380, 632, 44), (0, -424, 621, 31)], 26, mir=False); T([(17, -372, 612, 30), (15, -415, 606, 26)], 12); T([(0, -350, 590, 26), (0, -405, 584, 19)], 12, mir=False)
    T([(30, -352, 712, 14), (56, -330, 712, 14)], 20)      # 眉の張り
    for q in (1, -1):
        s.tube([(q*62, -258, 730, 40), (q*78, -258, 772, 29), (q*90, -260, 806, 14), (q*96, -262, 826, 4)], 16, mir=False); s.tube([(q*64, -310, 738, 22), (q*80, -300, 772, 18), (q*90, -286, 802, 8), (q*94, -278, 814, 2)], 8, mir=False, sub=True)
    # 尾：太い毛の輪。根元から上がり、背の左へ巻いて下りる
    TA = [(0, 262, 500, 34), (-4, 300, 552, 46), (-14, 300, 620, 56), (-32, 246, 662, 58), (-52, 178, 640, 57), (-66, 152, 580, 47), (-74, 176, 528, 32), (-78, 208, 492, 10)]; T(TA, 14, mir=False)
    # 毛の束：輪郭に出る所だけ、流れに沿った先の細い房
    def tuft(p, v, L, w, k=9, lift=.25, bend=(0, 0, -.35)):
        p, v = A(p, float), A(v, float)/np.linalg.norm(v); e = 1.
        g_ = A([s.at([p+A(z)*3])[0]-s.at([p-A(z)*3])[0] for z in np.eye(3)]); g_ /= np.linalg.norm(g_)+1e-6; v = v-g_*(v @ g_); v /= np.linalg.norm(v)+1e-6; u = v+g_*lift; s.tube([(*(p-g_*w*.55-v*L*.25), w*.8), (*(p-g_*w*.30+u*L*.35), w), (*(p-g_*w*.2+u*L*.75+A(bend)*L*.12), w*.55), (*(p+u*L+A(bend)*L*.3), 1.5)], k, 4, mir=False)
    C = curve(TA, 14); jobs = []
    for i in range(10, len(C)-10, 3):
        t = C[min(i+1, len(C)-1), :3]-C[i-1, :3]; t /= np.linalg.norm(t); a1 = np.cross(t, (1, 0, 0)); a1 /= np.linalg.norm(a1); a2 = np.cross(t, a1); cen = C[10:-10, :3].mean(0)
        for j in range(5):
            a = j*1.2566+i*.37; dr = a1*np.cos(a)+a2*np.sin(a); out = max(0, dr @ (C[i, :3]-cen)/60); jobs.append((C[i, :3]+dr*C[i, 3]*.98, t, r.uniform(30, 44)*(.7+.5*out), r.uniform(10, 14), .16+.30*out))
    for p, v, L, w, l in jobs: tuft(p, v, L, w, 8, l, (0, 0, 0))
    for z0, rad, m in ((585, 0, 11), (545, 0, 12), (500, 0, 12)):      # 首まわりの厚い毛
        for i in range(m):
            a = (i+.5*(z0 == 545))/m*6.283; c = A([0, -232-(585-z0)*.35, z0+(-46*np.cos(a))]); dr = A([np.sin(a), -np.cos(a), 0]); q = s.shoot(c, dr); tuft(q, (dr[0]*.1, .35, -.95), r.uniform(44, 62), r.uniform(12, 16), 12, .13)
    for q in (1, -1):
        for z, y in ((610, -262), (640, -248), (672, -246)): p = s.shoot((0, y, z), (q, .12, 0)); tuft(p, (0, .8, -.6), r.uniform(34, 44), 13, 11, .16)      # 頬
        for i in range(6): z = 420-i*30; p = s.shoot((q*84, 190+i*4, z), (q*.25, 1, 0)); tuft(p, (0, .35, -1), r.uniform(38, 50), 13, 10, .22)      # ももの後ろ
        for i in range(5): z = 330-i*38; p = s.shoot((q*84, -130, z), (q*.1, 1, 0)); tuft(p, (0, .3, -1), 26, 8, 7, .16)      # 前足の後ろ
        for i in range(7): y = -90+i*28; p = s.shoot((q*34, y, 420), (q*.25, 0, -1)); tuft(p, (0, .9, -.35), r.uniform(26, 36), 10, 10, .14)      # 腹
    for i in range(5): p = s.shoot((0, -200, 420-i*22), (r.uniform(-.3, .3), -1, -.1)); tuft(p, (0, .3, -1), 40, 13, 11, .16)
    # 顔の細かい所
    T([(0, -446, 628, 17), (0, -452, 620, 15)], 5, mir=False); E((10, -466, 620), (5, 6, 4), 3, sub=True); ey = []
    for q in (1, -1): p = s.shoot((q*41, -270, 682), (q*.10, -1, 0)); g_ = A([q*.50, -.86, .0]); ey.append((p, g_)); s.ell(p-g_*1, (17, 13, 12), 7, mir=False, sub=True)
    mo = [s.shoot((0, y, z), (1, 0, 0)) for y, z in ((-438, 590), (-420, 586), (-400, 584), (-380, 585), (-362, 590), (-350, 596))]; mo = [A([0, s.shoot((0, -400, 592), (0, -1, 0))[1], 592])]+[A([12, s.shoot((12, -400, 589), (0, -1, 0))[1], 589])]+mo[1:]
    T([(*q, 3.2) for q in mo], 3, 4, sub=True)
    s.f = np.maximum(s.f, (.7-s.lo[2]-s.h*np.arange(s.n[2]))[None, None, :].astype(np.float32)); o.append(('Body', s, .87))
    e = F_((-90, -420, 640), (90, -280, 724), 1.4)
    for p, g_ in ey: e.ell(p-g_*7.5, (14.5, 14.5, 14.5), 1, mir=False)
    o.append(('Eyes', e, .03)); np.savez(f'{os.environ["WORK"]}/dog_pts.npz', eye=A([p for p, _ in ey]), gaze=A([g_ for _, g_ in ey]), mouth=A(mo), f=s.f.astype(np.float16), lo=s.lo, h=s.h, tail=C)
    # 二つ縒りの組み紐：首の太さを測って沿わせる
    c = F_((-170, -420, 390), (170, -60, 690), 2.); R0 = A([0, -224, 556.]); ax = A([0, -.86, -.50]); ax /= np.linalg.norm(ax); ps = []
    for t in np.linspace(0, 6.283, 73): v = A([np.sin(t), 0, 0])+ax*np.cos(t); q = s.shoot(R0, v); ps.append(np.linalg.norm(q-R0))
    ps = ndi.gaussian_filter1d(A(ps[:-1]), 3, mode='wrap'); ps = np.r_[ps, ps[0]]
    for k in (0, 1): c.tube([(*(R0+(A([np.sin(t), 0, 0])+ax*np.cos(t))*(w+3+4*np.cos(t*17+k*np.pi))+A([0, -.50, .86])*4.5*np.sin(t*17+k*np.pi)), 7.5) for t, w in zip(np.linspace(0, 6.283, 73), ps)], 2, 2, mir=False)
    k0 = R0+ax*(ps[0]+8); c.ell(k0, (17, 13, 15), 4, mir=False); c.ell(k0+[0, -8, -42], (22, 21, 22), 2, mir=False); c.ell(k0+[0, -29, -48], (12, 6, 3), 2, mir=False, sub=True); c.tube([(*(k0+[8, -2, -4]), 9), (*(k0+[30, -4, -26]), 9), (*(k0+[44, 2, -62]), 6)], 3, 6); o.append(('Collar', c, .10)); np.save(f'{os.environ["WORK"]}/dog_knot.npy', k0)
    return o


def paint(nm, pos, nor):
    """毛並みを、流れに沿って一から描く。色はユーザーの三面図から（生成り、淡い茶、墨の細い線）"""
    from scipy import ndimage as ndi
    import os
    Z = np.load(f'{os.environ["WORK"]}/dog_pts.npz'); k0 = np.load(f'{os.environ["WORK"]}/dog_knot.npy'); x, y, z = pos.T; f = Z['f'].astype(np.float32); lo, h = Z['lo'], float(Z['h']); r = np.random.default_rng(3)
    vol = ndi.gaussian_filter(r.standard_normal((128,)*3).astype(np.float32), .8, mode='wrap'); vol /= vol.std(); sm = lambda a, b, v: st((v-a)/(b-a))
    head = sm(-205, -255, y)*sm(560, 610, z); neck = (1-head)*sm(-90, -210, y)*sm(380, 470, z); leg = sm(330, 250, z); C = Z['tail']; from scipy.spatial import cKDTree; dd, ii = cKDTree(C[:, :3]).query(pos); tail = sm(545, 585, z)*sm(100, 140, y); tg = np.gradient(C[:, :3], axis=0); tg /= np.linalg.norm(tg, axis=1)[:, None]
    fl = np.zeros_like(pos)+[0, .92, -.38]; mix = lambda a, b, w: a*(1-w[:, None])+b*w[:, None]; away = pos-A([0, -440, 640]); away /= np.linalg.norm(away, axis=1)[:, None]+1e-6
    fl = mix(fl, A([[0, .40, -.92]]), neck); fl = mix(fl, A([[0, .22, -.98]]), leg); fl = mix(fl, away, head); fl = mix(fl, tg[ii]+.35*(pos-C[ii, :3])/60, tail); fl -= nor*(fl*nor).sum(1)[:, None]; fl /= np.linalg.norm(fl, axis=1)[:, None]+1e-6
    wv = .28*np.sin(pos @ A([.031, .043, .021])*1.7)[:, None]*np.cross(nor, fl); fl = fl+wv
    def lic(p, L, m=11): return sum(ndi.map_coordinates(vol, ((pos+fl*t)/p).T % 127, order=1, mode='wrap') for t in np.linspace(-L/2, L/2, m))/m**.5
    a, b, e = lic(2.1, 26), lic(5.5, 52), lic(17, 60); a, b, e = [q/q.std() for q in (a, b, e)]
    ao = np.zeros(len(pos))
    for t, w in ((7, .30), (18, .35), (44, .35)): ao += w*np.clip(ndi.map_coordinates(f, ((pos+nor*t-lo)/h).T, order=1, mode='nearest')/t, 0, 1)
    under = np.clip(-nor[:, 2], 0, 1)*sm(420, 340, z)*(z > 60); inner = np.clip(-nor[:, 0]*np.sign(x), 0, 1)*sm(380, 300, z); shade = np.clip(1.15*(1-ao)+.55*under+.40*inner, 0, 1)
    WH, CR, TAN, SH, INK = [A(q, float) for q in ((226, 238, 244), (198, 217, 229), (146, 182, 206), (122, 142, 158), (58, 74, 90))]; base = mix(np.zeros_like(pos)+WH, CR, np.clip(.45+.28*b+.22*e, 0, 1))
    cs = lambda *q: np.exp(-(((pos-A(q[:3]))/A(q[3:]))**2).sum(1)); ax = np.abs(x); P_ = np.c_[ax, y, z]; cp = lambda *q: np.exp(-(((P_-A(q[:3]))/A(q[3:]))**2).sum(1))
    tan = .50*cp(110, -30, 430, 60, 90, 60)+.55*cp(100, 210, 330, 60, 60, 100)+.55*cp(90, -90, 200, 50, 60, 100)+.45*cs(0, -200, 690, 90, 50, 60)+.40*cs(0, 60, 590, 90, 200, 30)+.40*cp(20, -385, 662, 34, 40, 22)+.5*cp(112, 320, 110, 40, 50, 70)+.7*np.clip(1-dd/np.maximum(C[ii, 3], 1), 0, 1)*0
    ti = tail*np.clip(((C[ii, :3]-pos)*(C[10:-10, :3].mean(0)-C[ii, :3])).sum(1)*-1/np.maximum(np.linalg.norm(C[ii, :3]-pos, axis=1)*np.linalg.norm(C[10:-10, :3].mean(0)-C[ii, :3], axis=1), 1), 0, 1); tan += .75*ti; tan = np.clip(tan*(1+.45*e+.30*b), 0, .85)
    ear = sm(738, 775, z)*sm(48, 66, ax); bk = np.clip(nor[:, 1]*2+.4, 0, 1); col = mix(base, TAN, np.clip(tan+ear*bk*.45, 0, .9)); col = mix(col, SH, np.clip(shade*.95, 0, .8)); col *= (1+.040*a+.030*b)[:, None]
    ink = np.clip((-a-1.25)/.9, 0, 1)*np.clip(.16+.42*neck+.38*tan+.5*shade+.35*tail, 0, .75)*np.clip(.6-.5*b, .1, 1)*(1-.75*head); col = mix(col, INK, ink*.62)
    hol = sm(738, 760, z)*(ax > 52)*np.clip((.12-ao+.62)/.4, 0, 1)*np.clip(-nor[:, 1]*1.4+.5, 0, 1)*(y < -262); col = mix(col, A([[92, 104, 142.]]), hol*.85); col = mix(col, A([[60, 66, 92.]]), hol*np.clip((.42-ao)/.3, 0, 1)*.8)
    ey, gz = Z['eye'], Z['gaze']
    for p, g in zip(ey, gz):      # 目のまわり：細い墨の縁と、目頭・目尻
        q = pos-p; s_ = np.sign(p[0]); u = (q @ np.cross(g, [0, 0, 1.]))*-s_; v = q[:, 2]-.10*u*0; near = (np.linalg.norm(q, axis=1) < 46) & (nm != 'Eyes'); d = np.hypot(u/21, v/12.5); rim = np.clip((1.18-d)/.22, 0, 1)*near; soft = np.exp(-((np.hypot(u/30, (v+2)/21))**2)*1.3)*near; col = mix(col, A([[110, 138, 158.]]), soft*.42); col = mix(col, A([[26, 32, 42.]]), rim)
    mu = Z['mouth']; mm = curve(np.c_[mu, np.ones(len(mu))], 12)[:, :3]; dm = cKDTree(mm).query(np.c_[ax, y, z])[0]; b_ = nm == 'Body'; col = mix(col, A([[40, 46, 60.]]), np.clip((5.2-dm)/2.4, 0, 1)*b_)
    ln = np.clip((3.-ax)/1.6, 0, 1)*(y < -440)*(z < 612)*(z > 590)*b_; col = mix(col, A([[44, 50, 64.]]), ln)
    ns = np.clip((22.5-np.hypot(np.hypot(ax*.92, (z-624)*1.12), (y+456)*.8))/3, 0, 1)*(y < -432)*(z > 604)*b_; nose = A([[62, 66, 92.]])*(.72+.55*np.clip(nor[:, 2], 0, 1)+.05*a)[:, None]; col = mix(col, nose, ns); nh = np.exp(-((ax-10)/5.5)**2-((z-620)/4.6)**2)*(y < -444)*b_; col = mix(col, A([[18, 18, 26.]]), np.clip(nh*1.3, 0, 1))
    for i in range(9): q = A([26+(i % 3)*4, -418+(i % 3)*13+(i//3)*3, 612-(i//3)*8]); col = mix(col, A([[90, 104, 122.]]), np.clip((3.-np.linalg.norm(np.c_[ax, y, z]-q, axis=1)*[1, .5][0]*.45)/2, 0, 1)*.0+np.exp(-((y-q[1])/1.6)**2-((z-q[2])/1.6)**2)*(ax > 14)*(y < -375)*b_*.7)
    low = sm(26, 8, z)*(np.minimum(np.abs(y+166), np.abs(y-288)) < 90); cl = (((y > -240) & (y < -203)) | ((y > 214) & (y < 247)))*(z < 17)*(nor[:, 1] < .2)*.0; col = mix(col, A([[118, 140, 156.]]), low*.35+cl)
    for px, py, w in ((84, -166, 1.), (112, 288, .92)):      # 指の間と爪
        for k in (-1, 0, 1): col = mix(col, A([[84, 100, 116.]]), np.exp(-((ax-px-k*16*w)/2.2)**2)*(y < py-26)*(y > py-60)*(z < 36)*.75)
        for k in (-1.5, -.5, .5, 1.5): col = mix(col, A([[46, 52, 62.]]), np.clip((9-np.linalg.norm(np.c_[ax, y, z]-A([px+k*16.5*w, py-55+abs(k)*8, 9]), axis=1))/3, 0, 1)*.85)
    k = nm == 'Eyes'
    for p, g in zip(ey, gz):
        m = np.flatnonzero(k & (np.sign(x) == np.sign(p[0]))); q = pos[m]-(p-g*7.5); q /= np.linalg.norm(q, axis=1)[:, None]; g2 = g*[.72, 1, 1]; g2 = g2/np.linalg.norm(g2); an = np.degrees(np.arccos(np.clip(q @ g2, -1, 1))); c_ = mix(np.zeros((len(m), 3))+[34, 56, 92], A([[14, 14, 18.]]), np.clip((21-an)/4, 0, 1)); c_ = mix(c_, A([[16, 20, 30.]]), np.clip((an-39)/8, 0, 1)); c_ += np.clip(-q[:, 2]*1.2, 0, 1)[:, None]*A([22, 34, 48])*(an > 22)[:, None]*(an < 42)[:, None]
        hl = g2+A([-.16, 0, .30]); hl /= np.linalg.norm(hl); c_ = mix(c_, A([[236, 240, 240.]]), np.clip((9.5-np.degrees(np.arccos(np.clip(q @ hl, -1, 1))))/3, 0, 1)); col[m] = c_
    k = nm == 'Collar'; t = np.arctan2(x, -(y+224)); s_ = .5+.5*np.cos(t*17+np.where(nor[:, 2] > 0, .8, 0)+z*.12); fr = ndi.map_coordinates(vol, (pos/2.2).T % 127, order=1, mode='wrap'); red = A([66, 66, 124])*(.60+.45*s_+.07*fr)[:, None]; bp = pos-(k0+[0, -8, -42]); be = np.linalg.norm(bp/[23.5, 22.5, 23.5], axis=1) < 1.03; br = A([66, 118, 146])*(.62+.5*np.clip(nor[:, 2]*.6+.4, 0, 1)+.05*fr-.40*(np.abs(bp[:, 2]) < 2.6)-.6*(np.hypot(bp[:, 0]/13, (bp[:, 2]+7)/4.5) < 1)*(bp[:, 1] < 0))[:, None]
    return np.where(k[:, None], np.where(be[:, None], br, red), col)


'''
s=s[:a]+new+s[b:]
s=s.replace("tris=17000","tex=2048, tris=19000")
s=s.replace("    if part == 'Collar': W['Neck'] = one; return W\n","    if part == 'Collar': W['Neck'] = one; return W\n    if part == 'Eyes': W['Head'] = one; return W\n")
open(p,'w').write(s)
p='tools/make_mob.py'; s=open(p).read()
import re as R
L=s.split('\n'); out=[]
for l in L:
    if "from dog import clean" in l or "from dog import tint" in l: continue
    if l.startswith('SHIRO ='): continue
    if l.startswith("if n == 'shiro': col = SHIRO"): l="if n == 'shiro': from dog import paint as dog_paint; col = dog_paint(nmz_, pos, nor); good = np.ones(len(pos), bool)"
    out.append(l)
open(p,'w').write('\n'.join(out))
