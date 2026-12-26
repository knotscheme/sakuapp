"""シロ（里の犬）。形・骨・重み・動き。形はユーザーの三面図の寸法から。単位は mob_shape.py と同じ（y=0 は横の絵の 520）"""
import numpy as np
A = np.array; st = lambda x: (lambda t: t*t*(3-2*t))(np.clip(x, 0, 1)); LR = (('L', 1), ('R', -1))
DOG = dict(shiro=dict(CX=369, SY=520, BX=215, H=.50/600, tex=2048, tris=19000, rough=.95))


FPATH = [(86, -148, 400), (85, -134, 320), (82, -122, 235), (82, -128, 150), (82, -132, 40)]; HPATH = [(88, 214, 410), (100, 204, 312), (108, 252, 226), (112, 310, 166), (112, 318, 40)]


def curve(P, n=10):
    """点を通る、なめらかな線（Catmull-Rom）。列は x y z 太さ"""
    P = A(P, float); Q = np.vstack([2*P[0]-P[1], P, 2*P[-1]-P[-2]]); o = []
    for i in range(1, len(Q)-2):
        for t in np.arange(n)/n: o.append(.5*(2*Q[i]+(Q[i+1]-Q[i-1])*t+(2*Q[i-1]-5*Q[i]+4*Q[i+1]-Q[i+2])*t*t+(3*Q[i]-Q[i-1]-3*Q[i+1]+Q[i+2])*t**3))
    return A(o+[P[-1]])


def field():
    from sculpt import Field
    from mob_shape import ndi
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
    return F_


def tufts(s):
    """流れ v に沿った、先の細い毛の房"""
    def tuft(p, v, L, w, k=9, lift=.25, bend=(0, 0, -.35)):
        p, v = A(p, float), A(v, float)/np.linalg.norm(v); e = 1.
        g_ = A([s.at([p+A(z)*3])[0]-s.at([p-A(z)*3])[0] for z in np.eye(3)]); g_ /= np.linalg.norm(g_)+1e-6; v = v-g_*(v @ g_); v /= np.linalg.norm(v)+1e-6; u = v+g_*lift; s.tube([(*(p-g_*w*.55-v*L*.25), w*.8), (*(p-g_*w*.30+u*L*.35), w), (*(p-g_*w*.2+u*L*.75+A(bend)*L*.12), w*.55), (*(p+u*L+A(bend)*L*.3), 1.5)], k, 4, mir=False)
    return tuft


def build(n, d):
    """胴・首・頭・足・尾を、一つのつながった形として彫る（継ぎ目を作らない）。目と首紐だけ別"""
    from sculpt import Field, rot
    from mob_shape import ndi
    import os
    F_ = field()
    r = np.random.default_rng(4); s = F_((-196, -492, -4), (196, 376, 850), 2.9); E, T = s.ell, s.tube; o = []
    # 胴：深い胸、上がった腹、平らな背
    E((0, -150, 445), (104, 140, 152), 30, mir=False); E((0, -20, 452), (98, 170, 122), 60, mir=False); E((0, 130, 470), (92, 150, 104), 60, mir=False); E((0, 222, 462), (98, 92, 112), 60, mir=False); E((0, -232, 440), (78, 74, 92), 50, mir=False)
    T([(0, -150, 520, 84), (0, -205, 575, 90), (0, -248, 640, 90)], 50, mir=False); T([(0, -290, 455, 56), (0, -300, 520, 58), (0, -300, 580, 52)], 46, mir=False)      # 首と、のど
    # 足
    T([(62, -140, 470, 62), (80, -148, 380, 58), (84, -140, 300, 42), (84, -126, 230, 33), (84, -124, 150, 27), (84, -130, 70, 25), (84, -142, 32, 28)], 34)
    T([(58, 200, 460, 80), (82, 194, 390, 78), (94, 190, 310, 57), (104, 238, 238, 35), (110, 302, 178, 25), (112, 322, 150, 23), (112, 322, 80, 21), (112, 312, 34, 25)], 34)
    for q in (1, -1):
        for x, y, w in ((84, -166, 1.), (112, 288, .92)):
            s.ell((q*x, y, 24), (34*w, 40*w, 24), 14, mir=False)
            for k in (-1.5, -.5, .5, 1.5): s.ell((q*(x+k*16*w), y-30+abs(k)*8, 19), (10.5*w, 21, 17), 4, mir=False); s.ell((q*(x+k*16.5*w), y-52+abs(k)*8, 10), (3.6, 8, 4.6), 1.5, mir=False)
    # 頭：広い額と頬、短めの鼻面
    E((0, -288, 690), (92, 84, 80), 30, mir=False); E((50, -272, 640), (62, 66, 60), 34); T([(0, -330, 650, 56), (0, -380, 632, 44), (0, -424, 621, 31)], 26, mir=False); T([(17, -372, 612, 30), (15, -415, 606, 26)], 12); T([(0, -350, 590, 26), (0, -405, 584, 19)], 12, mir=False)
    T([(30, -352, 712, 14), (56, -330, 712, 14)], 20)      # 眉の張り
    for q in (1, -1):
        s.tube([(q*64, -260, 730, 44), (q*78, -262, 768, 34), (q*89, -264, 802, 18), (q*95, -266, 824, 5)], 20, mir=False); s.tube([(q*74, -300, 756, 12), (q*82, -297, 776, 17), (q*90, -288, 800, 10), (q*94, -280, 815, 2)], 6, mir=False, sub=True)
    # 尾：太い毛の輪。根元から上がり、背の左へ巻いて下りる
    TA = [(0, 262, 500, 34), (-4, 300, 552, 46), (-14, 300, 620, 56), (-32, 246, 662, 58), (-52, 178, 640, 57), (-66, 152, 580, 47), (-74, 176, 528, 32), (-78, 208, 492, 10)]; T(TA, 14, mir=False)
    # 毛の束：輪郭に出る所だけ、流れに沿った先の細い房
    tuft = tufts(s)
    C = curve(TA, 14); jobs = []
    for i in range(10, len(C)-10, 3):
        t = C[min(i+1, len(C)-1), :3]-C[i-1, :3]; t /= np.linalg.norm(t); a1 = np.cross(t, (1, 0, 0)); a1 /= np.linalg.norm(a1); a2 = np.cross(t, a1); cen = C[10:-10, :3].mean(0)
        for j in range(7):
            a = j*.8976+i*.37; dr = a1*np.cos(a)+a2*np.sin(a); out = max(0, dr @ (C[i, :3]-cen)/60); jobs.append((C[i, :3]+dr*C[i, 3]*.98, t, r.uniform(28, 40)*(.8+.35*out), r.uniform(8, 11), .07+.17*out))
    for p, v, L, w, l in jobs: tuft(p, v, L, w, 10, l, (0, 0, 0))
    for z0, rad, m in ((585, 0, 15), (545, 0, 16), (505, 0, 17)):      # 首まわりの厚い毛
        for i in range(m):
            a = (i+.5*(z0 == 545))/m*6.283; c = A([0, -232-(585-z0)*.35, z0+(-46*np.cos(a))]); dr = A([np.sin(a), -np.cos(a), 0]); q = s.shoot(c, dr); tuft(q, (dr[0]*.1, .35, -.95), r.uniform(40, 62), r.uniform(9, 13), 17, .07)
    for q in (1, -1):
        for z, y in ((610, -262), (640, -248), (672, -246)): p = s.shoot((0, y, z), (q, .12, 0)); tuft(p, (0, .8, -.6), r.uniform(30, 40), 11, 15, .10)      # 頬
        for i in range(18): z = 430-i*9; p = s.shoot((q*84, 190, z), (q*(-.35+.42*(i % 3)), 1, 0)); tuft(p, (0, .35, -1), r.uniform(20, 32), 8, 18, .02)      # ももの後ろ
        for i in range(5): z = 330-i*38; p = s.shoot((q*84, -130, z), (q*.1, 1, 0)); tuft(p, (0, .3, -1), 26, 7, 9, .10)      # 前足の後ろ
        for i in range(7): y = -90+i*28; p = s.shoot((q*34, y, 420), (q*.25, 0, -1)); tuft(p, (0, .9, -.35), r.uniform(26, 36), 8, 14, .09)      # 腹
    for i in range(14): p = s.shoot((0, -190, 440-i*8), ((-.55, 0, .55, -.28, .28)[i % 5], -1, -.1)); tuft(p, (0, .3, -1), r.uniform(32, 46), 9, 15, .08)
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
    WH, CR, TAN, SH, INK = [A(q, float) for q in ((216, 232, 241), (188, 211, 226), (138, 176, 203), (122, 142, 158), (58, 74, 90))]; base = mix(np.zeros_like(pos)+WH, CR, np.clip(.45+.28*b+.22*e, 0, 1))
    cs = lambda *q: np.exp(-(((pos-A(q[:3]))/A(q[3:]))**2).sum(1)); ax = np.abs(x); P_ = np.c_[ax, y, z]; cp = lambda *q: np.exp(-(((P_-A(q[:3]))/A(q[3:]))**2).sum(1))
    tan = .50*cp(110, -30, 430, 60, 90, 60)+.55*cp(100, 210, 330, 60, 60, 100)+.55*cp(90, -90, 200, 50, 60, 100)+.45*cs(0, -200, 690, 90, 50, 60)+.40*cs(0, 60, 590, 90, 200, 30)+.40*cp(20, -385, 662, 34, 40, 22)+.5*cp(112, 320, 110, 40, 50, 70)+.7*np.clip(1-dd/np.maximum(C[ii, 3], 1), 0, 1)*0
    ti = tail*np.clip(((C[ii, :3]-pos)*(C[10:-10, :3].mean(0)-C[ii, :3])).sum(1)*-1/np.maximum(np.linalg.norm(C[ii, :3]-pos, axis=1)*np.linalg.norm(C[10:-10, :3].mean(0)-C[ii, :3], axis=1), 1), 0, 1); tan += .75*ti; tan = np.clip(tan*(1+.45*e+.30*b), 0, .85)
    ear = sm(738, 775, z)*sm(48, 66, ax); bk = np.clip(nor[:, 1]*2+.4, 0, 1); col = mix(base, TAN, np.clip(tan+ear*bk*.75, 0, .9)); col = mix(col, SH, np.clip(shade*.95, 0, .8)); col *= (1+.040*a+.030*b)[:, None]
    ink = np.clip((-a-1.25)/.9, 0, 1)*np.clip(.16+.42*neck+.38*tan+.5*shade+.35*tail, 0, .75)*np.clip(.6-.5*b, .1, 1)*(1-.75*head); col = mix(col, INK, ink*.55*(1-.45*leg))
    E_ = A([np.interp(z, (740, 756, 776, 800, 815), v) for v in ((70, 74, 82, 90, 94), (-300, -300, -297, -288, -280), (4, 12, 17, 10, 2))]); hol = sm(742, 756, z)*np.clip((E_[2]+5-np.hypot(ax-E_[0], y-E_[1]))/4, 0, 1); col = mix(col, A([[92, 104, 142.]]), hol*.85); col = mix(col, A([[60, 66, 92.]]), hol*np.clip((.75-ao)/.4, 0, 1)*.7)
    ey, gz = Z['eye'], Z['gaze']
    for p, g in zip(ey, gz):      # 目のまわり：細い墨の縁と、目頭・目尻
        q = pos-p; s_ = np.sign(p[0]); u = (q @ np.cross(g, [0, 0, 1.]))*-s_; v = q[:, 2]-.10*u*0; near = (np.linalg.norm(q, axis=1) < 46) & (nm != 'Eyes'); d = np.hypot(u/20, (v-.0)/11); rim = np.clip((1.18-d)/.22, 0, 1)*near; soft = np.exp(-((np.hypot(u/30, (v+2)/21))**2)*1.3)*near; col = mix(col, A([[110, 138, 158.]]), soft*.42); col = mix(col, A([[26, 32, 42.]]), rim)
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
        m = np.flatnonzero(k & (np.sign(x) == np.sign(p[0]))); q = pos[m]-(p-g*7.5); q /= np.linalg.norm(q, axis=1)[:, None]; g2 = g*[.72, 1, 1]; g2 = g2/np.linalg.norm(g2); an = np.degrees(np.arccos(np.clip(q @ g2, -1, 1))); c_ = mix(np.zeros((len(m), 3))+[24, 38, 62], A([[10, 10, 14.]]), np.clip((21-an)/4, 0, 1)); c_ = mix(c_, A([[16, 20, 30.]]), np.clip((an-39)/8, 0, 1)); c_ += np.clip(-q[:, 2]*1.2, 0, 1)[:, None]*A([14, 24, 36])*(an > 22)[:, None]*(an < 42)[:, None]
        hl = g2+A([-.16, 0, .30]); hl /= np.linalg.norm(hl); c_ = mix(c_, A([[236, 240, 240.]]), np.clip((9.5-np.degrees(np.arccos(np.clip(q @ hl, -1, 1))))/3, 0, 1)); col[m] = c_
    k = nm == 'Collar'; t = np.arctan2(x, -(y+224)); s_ = .5+.5*np.cos(t*17+np.where(nor[:, 2] > 0, .8, 0)+z*.12); fr = ndi.map_coordinates(vol, (pos/2.2).T % 127, order=1, mode='wrap'); red = A([66, 66, 124])*(.60+.45*s_+.07*fr)[:, None]; bp = pos-(k0+[0, -8, -42]); be = np.linalg.norm(bp/[23.5, 22.5, 23.5], axis=1) < 1.03; br = A([66, 118, 146])*(.62+.5*np.clip(nor[:, 2]*.6+.4, 0, 1)+.05*fr-.40*(np.abs(bp[:, 2]) < 2.6)-.6*(np.hypot(bp[:, 0]/13, (bp[:, 2]+7)/4.5) < 1)*(bp[:, 1] < 0))[:, None]
    return np.where(k[:, None], np.where(be[:, None], br, red), col)


def skel(B, LIMB, SOFT):
    for k, p, q in (('Hips', 'Root', (0, 215, 480)), ('Spine', 'Hips', (0, 60, 490)), ('Chest', 'Spine', (0, -105, 490)), ('Neck', 'Chest', (0, -205, 545)), ('Head', 'Neck', (0, -258, 640)), ('Tail1', 'Hips', (0, 285, 510)), ('Tail2', 'Tail1', (-14, 292, 630))): B[k] = (p, q)
    for s, g in LR:
        for k, p, q in (('FUpper', 'Chest', (84, -145, 400)), ('FLower', 'FUpper'+s, (82, -108, 262)), ('FPaw', 'FLower'+s, (82, -132, 70)), ('HUpper', 'Hips', (98, 214, 400)), ('HLower', 'HUpper'+s, (106, 190, 285)), ('HMeta', 'HLower'+s, (112, 314, 166)), ('HPaw', 'HMeta'+s, (112, 314, 48))): B[k+s] = (p, (g*q[0], q[1], q[2]))
        LIMB['f'+s] = ('FUpper'+s, 'FLower'+s, 'FPaw'+s, 'FElbow'+s, (0, 1, 0), [(0, -78, -70), (0, 24, -70)]); LIMB['b'+s] = ('HUpper'+s, 'HLower'+s, 'HMeta'+s, 'HKnee'+s, (0, -1, 0), [(0, -62, -166), (0, 22, -166)])


def weights(part, V, B, chain):
    x, y, z = V.T; W = {}; one = np.ones(len(V))
    if part == 'Collar': W['Neck'] = one; return W
    if part == 'Eyes': W['Head'] = one; return W
    def dist(P_, q):
        P_ = [(q*a, b, c) for a, b, c in P_]; o = None
        for a, b in zip(P_[:-1], P_[1:]): a, b = A(a, float), A(b, float); d = b-a; t = np.clip((V-a) @ d/(d@d), 0, 1); e = np.linalg.norm(V-a-t[:, None]*d, axis=1); o = e if o is None else np.minimum(o, e)
        return o
    lf = one.copy()
    for s, q in LR:
        for P_, C_, r_, top, up, R0 in ((FPATH, [('FUpper'+s, 'FElbow'+s), ('FLower'+s, None), ('FPaw'+s, None)], (36, 14), 400, 'Chest', 66), (HPATH, [('HUpper'+s, 'HKnee'+s), ('HLower'+s, None), ('HMeta'+s, None), ('HPaw'+s, None)], (42, 22, 14), 420, 'Hips', 88)):
            m = st((top-z)/130)*st((R0+34-dist(P_, q))/40)*st((q*x+6)/34); m = np.where((z < 285) & (q*x > 0) & ((y < 40) == (up == 'Chest')), 1, m); m = np.minimum(m, lf)
            for k, v in chain(V, None, C_, B, r_).items(): W[k] = W.get(k, 0)+v*m
            lf = lf-m
    tl = st((z-545+np.clip(y-240, -200, 0)*.0)/50)*st((y-90)/30); t2 = st((z-570)/90); t2 = np.maximum(t2, st((235-y)/40)); W['Tail2'] = lf*tl*t2; W['Tail1'] = lf*tl*(1-t2); lf = lf*(1-tl)
    h = st((z-575-np.clip(y+262, -90, 90)*.75)/75); hd = lf*h*(y < 0); W['Head'] = hd; lf = lf-hd
    for b, s in (('Neck', st((-190-y+(z-540)*.75)/110)), ('Chest', st((-10-y)/150)), ('Spine', st((160-y)/150))): W[b] = W.get(b, 0)+lf*s; lf = lf*(1-s)
    W['Hips'] = W.get('Hips', 0)+lf
    return W


def motion(step, sin):
    """立つ・歩く・小走り・座る・人を見上げて尾を振る"""
    wag = lambda p, k, a: {'Tail1': (0, 0, .5*a*sin(k*p)), 'Tail2': (0, 6*sin(k*p, .1), a*sin(k*p, -.08))}
    def idle(p):
        lk = st((p-.30)/.05)*(1-st((p-.52)/.06)); l2 = st((p-.66)/.05)*(1-st((p-.86)/.06)); br = sin(3*p)
        return {'move': (3*sin(p, .1), 0, 1.5*br), 'Spine': (.6*br, 0, 0), 'Chest': (-.8*br, 0, 1.5*sin(p)), 'Neck': (-3*lk+5*l2, 0, 12*lk-10*l2), 'Head': (3*lk+6*l2+.8*br, 7*l2, 16*lk-12*l2), **wag(p, 4, 7+9*lk)}
    def gait(S, duty, up, off, sw):
        def f(p):
            q = {}
            for k, o in off.items(): y, z, a = step(p+o, S, duty, up*(1 if k[0] == 'f' else .8), (-4, 26, 42 if k[0] == 'f' else 20)); q[k] = ((-16 if k[1] == 'L' else 16), y-6, z, a)
            q.update({'move': (6*sw*sin(p, .1), 0, -6+6*sw*sin(2*p, .1)), 'Hips': (1.6*sin(2*p), 3*sw*sin(p, .1), 4*sw*sin(p, .2)), 'Spine': (0, 0, -4*sw*sin(p, .2)), 'Chest': (1.6*sin(2*p, .3), -3*sw*sin(p, .3), -3*sw*sin(p, .3)), 'Neck': (6+3*sin(2*p, .2), 0, 3*sin(p, .3)), 'Head': (-4-3*sin(2*p, .12), 0, 2*sin(p, .3)), **wag(p, 1, 9)}); return q
        return f
    def sit(p):
        br = sin(3*p); lk = st((p-.35)/.06)*(1-st((p-.62)/.07)); return {'move': (0, 26, -216+1.2*br), 'Hips': (-37, 0, 0), 'Spine': (4+.6*br, 0, 0), 'Chest': (5-.8*br, 0, 0), 'Neck': (12-4*lk, 0, 10*lk), 'Head': (15, 9*lk, 13*lk), 'fL': (-10, 66, 0, 0), 'fR': (10, 66, 0, 0), 'bL': (26, -76, -122, -84), 'bR': (-26, -76, -122, -84), 'Tail1': (26, 0, 5*sin(5*p)), 'Tail2': (0, 5*sin(5*p, .1), 13*sin(5*p, -.08))}
    def talk(p):
        t = st((p-.12)/.1)*(1-st((p-.55)/.12)); q = idle(p*0); q.update({'move': (4*sin(3*p), 0, 0), 'Neck': (-9, 0, 0), 'Head': (-8, 20*t, 5*t), 'Hips': (0, 0, 2.5*sin(6*p)), **wag(p, 6, 24)}); return q
    return {'move': (0, 0, -4)}, dict(idle=(5., idle, 0), walk=(.92, gait(270, .62, 46, dict(bL=0., fL=.24, bR=.5, fR=.74), 1.), 270/.62/.92), run=(.5, gait(330, .44, 74, dict(bL=0., fR=.03, bR=.5, fL=.53), .8), 330/.44/.5), sit=(5., sit, 0), talk=(3.2, talk, 0))
