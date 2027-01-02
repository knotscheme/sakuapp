"""七章の妖怪の形：海坊主・磯撫で・船幽霊・化け蟹。ch6_shape.py と同じ単位と作り方（x=本人の左, y=奥, z=上。三面図の画素）。
化け蟹の大きいハサミは本人の左（正面の絵で右、横の絵で手前、後ろの絵で左）。背は横の絵に合わせ、顔に見えない甲羅にする。"""
from sculpt import *
from scipy.spatial import cKDTree
from ch3_shape import rough
from ch4_shape import un
from ch5_shape import P_, grid, box, bar
import os
A = np.array
# 海坊主は半分の大きさで作り、ゲームの中で二倍にする（動きの記録が 8m までしか持てない）
CH7 = dict(umibozu=dict(CX=360, SY=325, BX=333, H=5.75/720, tris=17500, rough=.5, tex=2048),
           isonade=dict(CX=290, SY=400, BX=247, H=7./1005, tris=17500, rough=.55, tex=2048),
           funayurei=dict(CX=383, SY=365, BX=307, H=1.95/905, tris=13500, rough=.85, tex=2048),
           bakegani=dict(CX=350, SY=330, BX=335, H=1.85/503, tris=15500, rough=.6, tex=2048))
zcut = lambda s, z=.7: (setattr(s, 'f', np.maximum(s.f, (z-s.lo[2]-s.h*np.arange(s.n[2]))[None, None, :].astype(np.float32))), s)[1]


def pipe(P, r, n=6, m=None, up=None):
    """丸い縄・枝・針金。r は一つか、点ごとの太さ"""
    from mob_shape import tube
    if up is None: q = A(P, float); up = tuple(np.linalg.svd(q-q.mean(0))[2][-1]+A([.013, .029, .021]))      # 道筋の面に垂直な向き。縄がつぶれない
    P = [tuple(map(float, p)) for p in P]; r = (r, r) if np.isscalar(r) else tuple(r); return tube(P, r, r, up, n, m or 4*len(P))


def along(s, sec, p=2.2, k=6):
    """y に沿った胴。sec: (y, 中心 z, 半幅, 上の高さ, 下の深さ)"""
    q = A(sec, float); q = q[np.argsort(q[:, 0])]; I = [pchip(q[:, 0], q[:, i]) for i in range(1, 5)]
    def fn(x, y, z):
        t = np.clip(y, q[0, 0], q[-1, 0]); c, w, u, d = [i(t) for i in I]; dz = z-c; h = np.where(dz > 0, u, d); e = (np.abs(x/w)**p+np.abs(dz/h)**p)**(1/p); return np.maximum((e-1)*np.minimum(w, h), np.maximum(q[0, 0]-y, y-q[-1, 0]))
    m = q[:, 2].max(); s._put(fn, (-m, q[0, 0], (q[:, 1]-q[:, 4]).min()), (m, q[-1, 0], (q[:, 1]+q[:, 3]).max()), k)


def blade(s, poly, t0, t1, root, ax=0, at=0., k=6):
    """ひれ：横から見た輪郭 poly（(y, z) の並び）を、根元 root から離れるほど薄くする。ax=0 は x 方向に厚み"""
    q = A(poly, float); lo = q.min(0)-6; n = np.ceil((q.max(0)-lo+6)/1.).astype(int); m = np.zeros((n[1], n[0]), np.uint8); cv2.fillPoly(m, [np.round(q-lo).astype(np.int32)], 1); sd = ndi.distance_transform_edt(m)-ndi.distance_transform_edt(1-m); R = A(root, float); L = np.linalg.norm(q-R, axis=1).max()
    def fn(x, y, z):
        g = np.broadcast_arrays(y-lo[0], z-lo[1]); d = -ndi.map_coordinates(sd, [g[1], g[0]], order=1, mode='nearest'); r = np.clip(np.hypot(y-R[0], z-R[1])/L, 0, 1); return np.maximum(d, (np.abs(x-at)-(t0+(t1-t0)*r))*.9)
    s._put(fn, (at-t0, *q.min(0)), (at+t0, *q.max(0)), k)


HOLES = []      # フジツボの口。黒く塗るため、別の部品にする


def barnacles(V, F, pick, n, r, seed=0, gap=1.5, K=8, size=None, mouth=.46):
    """フジツボ：面の上に、真ん中のへこんだ小さな山を並べる。pick(点, 向き) → 置いて良い所"""
    g = np.random.default_rng(seed); N = normals(V, F); i = np.flatnonzero(pick(V, N)); g.shuffle(i); C, R, o = [], [], []
    for j in i:
        q = r*g.uniform(.45, 1.)**1.4 if size is None else size[j]*g.uniform(.72, 1.15)
        if C and (np.linalg.norm(A(C)-V[j], axis=1) < (A(R)+q)*gap*.72).any(): continue
        C.append(V[j]); R.append(q); w = un(N[j]); u = un(np.cross(w, [.3, .5, .81])); v = np.cross(w, u); a = np.arange(K)*2*np.pi/K+g.uniform(0, 1); c = np.cos(a)[:, None]*u+np.sin(a)[:, None]*v; b = V[j]-w*q*.2; h = q*g.uniform(.75, 1.); k = np.arange(K); e = (k+1) % K; rg = (1+.10*(-1.)**k)[:, None]
        P = np.concatenate([b+c*q*1.05*rg, b+c*q*.84*rg+w*(h*.62+q*.2), b+c*q*mouth+w*(h+q*.2)]); o.append((P, A([t for l in (0, K) for t in np.concatenate([np.stack([l+k, l+e, l+K+e], 1), np.stack([l+k, l+K+e, l+K+k], 1)])], np.int32)))
        HOLES.append((np.concatenate([b+c*q*mouth+w*(h+q*.2), (b+w*h*.35)[None]]), np.stack([k, e, k*0+K], 1).astype(np.int32)))
        if len(C) >= n: break
    from mob_shape import join; return join(o)


def hook(c, d, up, s=1., r=3.2):
    """釣り針：c 根元、d 伸びる向き、up 曲がる側。軸・大きな曲がり・返し"""
    c, d = A(c, float), un(A(d, float)); u = A(up, float); u = un(u-d*(u@d)); a = np.linspace(np.pi, -.35, 9); R = 13*s; L = 36*s; o = c+d*L+u*R
    P = [c-d*8, c+d*L*.5]+[o+u*np.cos(t)*R+d*np.sin(t)*R for t in a]; e = P[-1]; T = un(P[-1]-P[-2]); P += [e+T*9*s]; w = [r*s*.9]*3+[r*s]*5+[r*s*.9, r*s*.75, r*s*.55, r*s*.1]; b = P[-1]-T*3*s
    return [pipe(P, w, 5, 17, np.cross(d, u)), pipe([b, b-T*9*s-u*7*s], (r*s*.7, .2), 4, 3, np.cross(d, u)), pipe([c-d*8+u*5*np.cos(t)*s-d*(5*np.sin(t)+4)*s for t in np.linspace(0, 6.28, 7)], r*s*.6, 3, 7, np.cross(d, u))]


# ---------- 磯撫で ----------
ISO = [(20, 238, 6, 5, 5), (30, 238, 24, 9, 11), (50, 238, 40, 19, 26), (75, 238, 52, 29, 32), (110, 238, 68, 37, 38), (150, 232, 86, 58, 62), (200, 222, 104, 84, 82), (260, 220, 119, 106, 98), (320, 220, 127, 117, 108), (380, 218, 127, 122, 114), (450, 213, 120, 112, 108), (520, 208, 102, 96, 94), (590, 199, 80, 70, 68), (660, 188, 60, 48, 48), (720, 178, 45, 38, 38), (780, 165, 33, 27, 27), (830, 160, 26, 23, 23), (870, 160, 19, 24, 24), (895, 160, 11, 24, 24)]
JOINT = dict(sh=(104, -66, 196), el=(168, -18, 138), wr=(172, -92, 48))


def isonade(d, trim, h=2.7):
    from mob_shape import join
    out = []; g = np.random.default_rng(3); y_ = lambda q: q-400.; s = Field((-150, -392, 60), (150, 640, 430), h)
    along(s, [(y_(a), *b) for a, *b in ISO], 2.15); blade(s, [(y_(a), b) for a, b in ((335, 325), (372, 362), (405, 392), (440, 410), (465, 420), (459, 385), (461, 362), (470, 342), (486, 318), (440, 290))], 15, 2.2, (y_(400), 310), k=14)      # 背びれ
    blade(s, [(y_(a), b) for a, b in ((684, 215), (715, 230), (742, 235), (736, 214), (752, 200), (720, 190))], 8, 2, (y_(705), 205), k=8); blade(s, [(y_(a), b) for a, b in ((680, 150), (708, 118), (750, 98), (744, 118), (752, 142))], 8, 2, (y_(700), 150), k=8)
    blade(s, [(y_(a), b) for a, b in ((820, 178), (860, 192), (900, 222), (935, 252), (975, 280), (1016, 292), (1004, 268), (992, 262), (988, 240), (968, 236), (962, 216), (945, 206), (938, 186), (924, 170), (912, 146), (918, 122), (912, 106), (926, 92), (932, 74), (950, 50), (920, 56), (890, 80), (866, 110), (842, 134), (820, 144))], 19, 2.4, (y_(850), 160), k=10)      # 尾びれ
    for sg in (1, -1):      # 腹びれ
        P = [(sg*a, y_(b), c) for a, b, c in ((70, 545, 128), (104, 580, 106), (120, 604, 92))]; s.path(P, (20, 12, 2.5), 10); s.path([(sg*66, y_(570), 130), (sg*100, y_(592), 110), (sg*119, y_(606), 93)], (14, 9, 2.5), 8)
        s.path([(sg*46, y_(56), 226), (sg*58, y_(76), 218), (sg*74, y_(110), 214), (sg*84, y_(145), 206)], (5, 6, 6, 4), 12); s.ell((sg*62, y_(87), 247), (8, 12, 8), 6, mir=False, sub=True); s.ell((sg*30, y_(38), 230), (6, 9, 5), 3, mir=False, sub=True)      # 上唇・目のくぼみ・眉・鼻
        for i in range(5): q = y_(212+i*16); w = 104+i*4.2; s.path([(sg*(w-4), q+4, 256), (sg*(w+4), q, 232), (sg*(w+3), q+3, 205), (sg*(w-6), q+12, 178)], 3.2, 2, ) if 0 else [s.cap(a, b, 3.4, 3.4, 2.5, mir=False, sub=True) for a, b in zip([(sg*(w-1), q-2, 262), (sg*(w+6), q-3, 236), (sg*(w+5), q+1, 208)], [(sg*(w+6), q-3, 236), (sg*(w+5), q+1, 208), (sg*(w-4), q+12, 180)])]      # 鰓
    def mouth(x, y, z):      # 口：上顎の下を、奥まで切り欠く
        t = np.clip((y-y_(52))/(y_(180)-y_(52)), 0, 1); return np.maximum(np.maximum(z-(209-20*t**3+.0016*x*x), (150-z)*1.), np.maximum(y-y_(166), np.abs(x)-(200-128*np.clip((y-y_(118))/44, 0, 1)**.8)))
    s._put(mouth, (-100, y_(20), 150), (100, y_(182), 212), 4, True); s.ell((0, y_(150), 196), (62, 46, 26), 6, mir=False, sub=True); out.append(('Body', rough(s, ((40, 1.4), (18, 1.)), 1), .50))
    s = Field((-110, y_(40), 90), (110, y_(235), 225), 2.3)      # 下顎
    along(s, [(y_(66), 183, 24, 8, 10), (y_(78), 180, 41, 13, 17), (y_(110), 176, 62, 17, 26), (y_(150), 172, 79, 24, 34), (y_(178), 171, 91, 37, 41), (y_(204), 170, 98, 40, 46), (y_(230), 172, 97, 26, 40)], 2.2); s.ell((0, y_(134), 204), (56, 64, 18), 5, mir=False, sub=True); out.append(('Jaw', s, .06)); s = Field((-60, y_(78), 170), (60, y_(202), 216), 2.2); s.ell((0, y_(140), 180), (36, 44, 9), 4, mir=False); s.ell((0, y_(140), 196), (54, 58, 17), 4, mir=False); out.append(('Tongue', s, .012))
    o = []; arc = lambda a, w, l, y0: (w*np.sin(a), y0-l*np.cos(a))      # 歯
    for a in np.linspace(-1.3, 1.3, 13): x, y = arc(a, 70, 104, y_(168)); q = 1.05-.28*abs(a)+.2*g.uniform(-1, 1); o.append(pipe([(x, y, 215), (x*.95, y+3, 208-13*q)], (8.2*q, .3), 5, 3, (0, 1, 0)))
    out.append(('TeethU', join(o), None)); o = []
    for a in np.linspace(-1.2, 1.2, 11): x, y = arc(a, 62, 80, y_(158)); q = 1.-.28*abs(a)+.2*g.uniform(-1, 1); o.append(pipe([(x, y, 185), (x*.95, y+3, 192+11*q)], (7.4*q, .3), 5, 3, (0, 1, 0)))
    out.append(('TeethD', join(o), None)); s = Field((-75, y_(66), 230), (75, y_(106), 264), 1.6); s.ell((56, y_(87), 247), (8, 9.5, 8), 1); out.append(('Eye', s, .01))
    for sg, k in ((1, 'L'), (-1, 'R')):      # 前足
        p = P_(sg); a, e, w = [p(*JOINT[q]) for q in ('sh', 'el', 'wr')]; s = Field((min(sg*20, sg*265), -225, -2), (max(sg*20, sg*265), 60, 285), 2.4); s.ell(p(92, -66, 200), (52, 62, 58), 10, mir=False); s.path([a, p(142, -44, 170), e], (50, 45, 38), 14); s.path([e, p(176, -52, 92), w], (39, 37, 31), 10); s.ell(p(174, -94, 30), (35, 38, 25), 12, mir=False); s.path([p(172, 4, 142), p(182, 26, 146)], (18, 3), 10)
        for i, (x0, x1, y1) in enumerate(((150, 112, -156), (164, 150, -188), (180, 190, -194), (194, 230, -178), (202, 258, -142))): s.path([p(x0, -104, 30), p((x0+x1)/2, (y1-104)/2+4, 27), p(x1, y1, 13)], (18, 13.5, 11.5), 4); s.path([p(x1, y1+2, 14), p(x1+(x1-180)*.10, y1-16, 13), p(x1+(x1-180)*.18, y1-30, 2)], (9.5, 6.5, 1.), 2)
        for q in range(4): s.path([p(176+30*np.cos(t), -72+q*-4+30*np.sin(t), 74-q*11+3*np.sin(t*2)) for t in np.linspace(0, 6.28, 16)], 4, 6)
        out.append(('Arm'+k, zcut(rough(s, ((26, 1.6),), 5+sg)), .135))
    # 尾の釣り針・縄・網。針は、遠くからも見えるよう、絵より大きく
    I = {i: pchip([q[0] for q in ISO], [q[i] for q in ISO]) for i in range(1, 5)}
    v, f = clean(*[q for q in out if q[0] == 'Body'][0][1].mesh(.5), 300)
    def skin(u, t, off=0.):
        w, c = I[2](u), I[1](u); h_ = np.where(np.sin(t) > 0, I[3](u), I[4](u)); e = A([np.cos(t), 0, np.sin(t)]); r = 1/np.hypot(np.cos(t)/w, np.sin(t)/h_); q = v-A([0, y_(u), c]); a = q @ e; k = (np.linalg.norm(q-a[:, None]*e, axis=1) < 6) & (a > 0) & (a < r+15); return A([0, y_(u), c])+e*((a[k].max() if k.any() else r)+off)
    o = []; hk = ((568, 1.45, 1.7), (612, .75, 1.75), (640, 2.45, 1.8), (668, 1.7, 1.95), (706, .55, 1.6), (716, 2.7, 1.7), (752, 1.35, 1.9), (786, 2.2, 1.6), (800, .9, 1.9), (838, 1.75, 1.9), (640, -.35, 1.5), (690, 3.5, 1.5), (770, -.4, 1.5), (822, 3.6, 1.4))
    for u, t, q in hk: q *= .78; c = skin(u, t, -3); n_ = un(A([np.cos(t), 0, np.sin(t)])); o += hook(c, n_+A([0, .55, 0]), (0, -1, .15), q, 3.7)
    for u, z, sg in ((912, 236, 1), (946, 262, -1), (978, 283, 1), (896, 82, -1), (926, 62, 1)): o += hook((sg*4, y_(u), z), (sg*.95, .35, .35 if z > 150 else -.35), (0, -.6, .8), 1.2, 3.6)
    dn = [(655, -1.2, 58, 1.7), (690, -1.8, 40, 1.4), (812, -1.4, 34, 1.8), (742, -1.3, 62, 1.6)]
    for u, t, l, q in dn: c = skin(u, t); o += hook(c-A([0, 0, l]), (0, 0, -1), (0, -1, 0), q*.9, 3.7)
    out.append(('Hooks', join(o), None)); o = []
    for u, l_, n_, sw in ((604, 60, 1, .0), (628, -52, 1, 1.), (650, 44, 1, .4), (676, 14, 2, .2), (700, -20, 1, .7), (788, 8, 2, 0), (822, 6, 2, .5)):
        T = np.linspace(-1.75, 2*np.pi*n_-1.35, 27*n_); o.append(pipe([skin(u+l_*np.sin(t+sw*3)*.5+t*2, t, 4.6) for t in T], 5.4, 5, 25*n_, (0, 1, .03)))
    for u, t, l, q in dn: c = skin(u, t); o.append(pipe([c, c-A([3, 2, l*.5]), c-A([0, 0, l-10])], 2.6, 4, 5))
    def drape(a, b, sag, r=2.4): a, b = A(a, float), A(b, float); return pipe([a+(b-a)*t-A([0, 0, 4*sag*t*(1-t)]) for t in np.linspace(0, 1, 5)], r, 3, 5 if r < 2 else 12)
    top = [skin(u, -1.45+.25*np.sin(u)) for u in np.linspace(664, 800, 9)]; low = [A([12*np.sin(i*1.3), y_(690+i*19), 62+24*abs(i-4)/4+4*np.sin(i*2)]) for i in range(9)]; R_ = [[a+(b-a)*t+A([3*np.sin(i*2+t*7), 0, 0]) for i, (a, b) in enumerate(zip(top, low))] for t in np.linspace(0, 1, 5)]
    for j in range(4):
        for i in range(8): o += [drape(R_[j][i], R_[j+1][i+1], 2, 1.5), drape(R_[j][i+1], R_[j+1][i], 2, 1.5)]
    o.append(drape(top[0], top[-1], 78, 3.4)); [o.append(pipe([low[i], low[i]+A([g.uniform(-8, 8), 14, -24]), low[i]+A([g.uniform(-12, 12), 34, -44])], (3, 2, .6), 4, 5)) for i in range(2, 8)]
    for i in range(16): c = skin(g.uniform(605, 830), g.uniform(-2.4, -.7)); o.append(pipe([c, c+A([g.uniform(-4, 4), 3, -g.uniform(14, 24)]), c+A([0, 8, -g.uniform(28, 46)])], (3.6, 2.6, .5), 3, 4))
    out.append(('Rope', join(o), None))
    yy = lambda V: V[:, 1]+400; out.append(('Barn', barnacles(v, f, lambda V, N: (N[:, 2] > .35) & ((np.hypot((yy(V)-320)/95, (np.abs(V[:, 0])-62)/52) < 1) | (np.hypot((yy(V)-525)/52, (np.abs(V[:, 0])-45)/36) < 1)) & (V[:, 2] < 345), 92, 9., 4), None)); return out


# ---------- 海坊主 ----------
LANT = A([0., -160, 330])      # 胸の灯籠の中心
EYE = (38.5, 0, 613, 15.)      # 目（設計図の正面から測った。間隔は頭の幅の 0.51、玉は 0.16、まぶたの輪は 0.23）：横・（奥は顔の面から決まる）・高さ・玉の半径


even_ = lambda P: A(P, float)


def onskin(V, N_, P, off=3.):
    """縄を、体の表に沿わせる：点を (0, 10, 同じ高さ) から外へ押し出し、一番外の面に乗せる"""
    P = A(P, float); u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; q = pchip(u, P)(np.linspace(0, u[-1], max(8, int(u[-1]/14)))); o = []
    for p in q: c = A([p[0]*.35, 10, p[2]]); e = un(p-c); w = V-c; t = w @ e; r = np.linalg.norm(w-t[:, None]*e, axis=1); k = (t > 0) & (r < 7); o.append(c+e*((t[k].max() if k.any() else np.linalg.norm(p-c))+off))
    o = A(o); q = ndi.gaussian_filter1d(np.r_[2*o[0]-o[4:0:-1], o, 2*o[-1]-o[-2:-6:-1]], 1.1, axis=0)[4:-4]      # 両端は動かさない（ほかの縄と合わさる所に、隙間を作らない）
    return np.r_[[q[0]-un(q[1]-q[0])*4], q[1:-1], [q[-1]+un(q[-1]-q[-2])*4]]


def umibozu(d, trim, h=3.):
    from mob_shape import join, tube
    from umi_parts import outer, blade, ball, lids, hug, Tiled, rope, coil, plank, net, shells, web
    WEB = []; out = []; g = np.random.default_rng(7); s = Field((-215, -170, 30), (215, 165, 690), h); E, C = s.ell, s.path
    s.loft([(0, 0, 200, 132, 104), (0, 0, 260, 134, 106), (0, 0, 320, 145, 108), (0, -4, 390, 152, 112), (0, -6, 450, 157, 114), (0, -2, 510, 160, 112), (0, 8, 560, 150, 104), (0, 16, 600, 108, 84), (0, 18, 632, 60, 56)], 20, mir=False, p=2.25)
    E((0, 40, 575), (120, 74, 76), 34, mir=False); E((72, 22, 588), (80, 66, 52), 30); E((130, 12, 560), (70, 70, 54), 30); C([(0, -20, 600), (0, -80, 585), (0, -120, 580)], (84, 74, 60), 30)      # 盛り上がった背と、首へ続く肩
    E((56, -62, 474), (98, 39, 60), 46); E((58, 84, 470), (76, 36, 96), 26); C([(0, 124, 590), (0, 128, 480), (0, 112, 360), (0, 100, 260)], (12, 11, 11, 11), 12)      # 胸・背の筋・背骨
    for i in range(9): E((0, 118-abs(i-2)*3+(i > 4)*-(i-4)*3, 600-i*36), (11, 12, 11), 10, mir=False)
    E((0, -92, 270), (86, 26, 62), 26, mir=False); [E((36, -100, z), (32, 14, 18), 14) for z in (352, 312, 272)]; E((102, -60, 360), (36, 50, 60), 24)
    C([(0, 0, 590), (0, -50, 588), (0, -88, 590)], (76, 70, 62), 26); out.append(('Body', rough(s, ((60, 3.2), (24, .7)), 1), .30))
    s = Field((-100, -260, 490), (100, -20, 735), 2.2); E, C = s.ell, s.path      # 頭：口も鼻も無い、濡れた岩のような丸い頭
    E((0, -145, 640), (76, 82, 79), 6, mir=False); E((0, -156, 588), (62, 72, 62), 34, mir=False); E((0, -164, 546), (42, 52, 36), 30, mir=False); E((0, -170, 584), (62, 48, 58), 44, mir=False)
    sf = lambda x: -245+.25*np.argmax(ndi.map_coordinates(s.f, A([((x-s.lo[0])/s.h, (y-s.lo[1])/s.h, (EYE[2]-s.lo[2])/s.h) for y in np.arange(-245, -180, .25)]).T, order=1) < 0)
    E((40, sf(40)-24, 612), (31, 24, 24), 27, sub=True); E((41, sf(40)-21, 632), (30, 22.5, 26), 34, sub=True); E((0, sf(0)-23, 616), (26, 24.5, 38), 36, mir=False, sub=True)      # 眉も鼻も頬も無い。目のまわりが、浅く広くくぼむだけ
    q_ = A([((EYE[0]-s.lo[0])/s.h, (y-s.lo[1])/s.h, (EYE[2]-s.lo[2])/s.h) for y in np.arange(-245, -180, .25)]).T; f_ = ndi.map_coordinates(s.f, q_, order=1); ys = -245+.25*np.argmax(f_ < 0); c_ = A([EYE[0], ys+EYE[3]-1.2, EYE[2]]); R_ = EYE[3]; e = un(A([.20, -.97, -.05])); u_ = un(np.cross([0, 0, 1.], e)); w_ = np.cross(e, u_)      # 玉の中心・向き
    HS = outer([(s, clean(*s.mesh(.5), 300))]); E((EYE[0], ys, EYE[2]), (R_+3, 18, R_+3), 2, sub=True); E(tuple(c_), (R_+3.2,)*3, 2, sub=True)      # 玉が収まる穴。縁は、まぶたの部品が隠す
    out.append(('Head', s, .30)); out.append(('Eye', join([ball(c_*[g_, 1, 1], R_, 28, 20, e*[g_, 1, 1]) for g_ in (1, -1)]), None)); out.append(('Lid', lids(HS, c_, R_, e, u_, w_), None))
    for sg, k in ((1, 'L'), (-1, 'R')):
        p = P_(sg); s = Field((min(sg*90, sg*325), -160, 2), (max(sg*90, sg*325), 130, 645), 2.8); E, C = s.ell, s.path
        E(p(176, 4, 524), (68, 78, 70), 20, mir=False); E(p(120, 8, 556), (56, 60, 46), 34, mir=False); C([p(176, 4, 520), p(210, 10, 450), p(226, 12, 392)], (66, 62, 48), 20); E(p(206, -24, 452), (36, 34, 62), 18, mir=False); E(p(222, 46, 440), (34, 34, 64), 18, mir=False); E(p(230, 30, 372), (42, 42, 34), 16, mir=False)
        C([p(230, 10, 380), p(250, -6, 310), p(266, -30, 235), p(270, -40, 192)], (46, 52, 41, 34), 14); E(p(262, 14, 318), (36, 38, 54), 16, mir=False); C([p(262, -52, 300), p(272, -62, 236), p(272, -62, 196)], (12, 9, 8), 10)
        E(p(268, -48, 158), (40, 34, 46), 14, mir=False)
        for i, (x0, x1, y0, y1, z1) in enumerate(((246, 232, -78, -112, 42), (268, 262, -72, -112, 32), (290, 292, -58, -92, 36), (306, 312, -36, -58, 54))):      # 太い指。間に水かき
            b, e = p(x0, y0*.8, 138), p(x1, y1, z1); m = tuple((A(b)+A(e))/2+A([0, -9, 4])); C([b, m, e], (16, 12.5, 9.5), 3); E(m, (14.5, 14.5, 12), 3, mir=False); C([e, tuple(A(e)+A([0, 9, -13]))], (9, 4.), 2); C([p(x0*.5+266*.5, -58, 156), b], (18, 17), 8)
        for (a, b) in (((242, -74, 118), (264, -76, 116)), ((264, -74, 116), (288, -64, 118)), ((288, -60, 118), (304, -42, 122))): s.path([p(*a), p(*b)], (6, 6), 8)
        C([p(244, -52, 172), p(208, -78, 138), p(189, -92, 104)], (20, 15.5, 11), 7); C([p(189, -92, 104), p(190, -97, 86)], (10.5, 4), 3); WEB.append(('Web'+k, web([p(248, -56, 172), p(226, -68, 148), p(208, -80, 128), p(195, -92, 106), p(192, -95, 96)], [p(256, -58, 158), p(246, -64, 132), p(241, -78, 106), p(238, -92, 84), p(235, -100, 66)], .16), None)); out.append(('Arm'+k, rough(s, ((54, 2.8), (22, .7)), 3+sg), .17))
    s = Field((-215, -180, 28), (215, 180, 262), 3.2)      # 腰から下：海藻と網の、裂けた裾。水へ溶ける
    s.loft([(0, 0, 32, 160, 126), (0, 0, 70, 157, 124), (0, 0, 120, 152, 120), (0, 0, 180, 147, 114), (0, 0, 240, 142, 110)], 8, mir=False, fold=15, nf=17, seed=4); out.append(('Skirt', rough(s, ((40, 4.), (16, 2.)), 9), .085))
    M_ = 96; a = np.linspace(0, 2*np.pi, M_, endpoint=False); V, F = [], []; w_ = np.convolve(np.r_[g.normal(size=M_)], np.ones(5)/2.2, 'same'); sp = np.clip(np.sin(a*13+1.7*np.sin(a*5)), 0, 1)**2*(.55+.45*np.sin(a*7+1))      # 水：縁が立ち、薄く広がる
    for i, (r, z, u, v) in enumerate(((.90, 40, 34, 0), (.99, 27, 32, .03), (1.07, 12, 15, .05), (1.20, 6.5, 6, .05), (1.36, 3.6, 3, .06), (1.56, .6, 0, .10))): r = r*(1+v*w_+.02*np.sin(a*9+i)); V.append(np.stack([np.cos(a)*170*r, np.sin(a)*138*r, z+u*sp+(1.4*np.sin(a*17+i*2) if i in (3, 4) else 0)], 1))
    for i in range(5):
        for j in range(M_): p, q = i*M_+j, i*M_+(j+1) % M_; F += [(p, p+M_, q+M_), (p, q+M_, q)]
    wat = [(np.concatenate(V), A(F, np.int32))]; R_ = lambda z: np.interp(z, (0, 32, 70, 120, 180, 240), (1.12, 1.045, 1.02, .985, .95, .92))
    for i in range(94):      # 体から流れ落ちる細い筋。下で広がって、水面へ溶ける
        t = i/94*2*np.pi+g.uniform(-.04, .04); z0 = g.choice((78, 104, 128, 150, 172), p=(.24, .26, .24, .16, .1))+g.uniform(-9, 9); wd = g.uniform(1.5, 4.6); dt = g.uniform(-.07, .07); fl = g.uniform(.03, .16); P = []
        for u in (0, .22, .45, .68, .86, 1.): z = z0*(1-u)+3*u; r = R_(z)+.02+fl*u**4; q = t+dt*np.sin(u*4+i); P.append((157*np.cos(q)*r, 124*np.sin(q)*r, z))
        wat.append(tube(P, (.6, wd*.6, wd*.8, wd, wd*1.7, wd*3.4), (.4, 1.4, 1.9, 2.3, 2.6, 1.2), (np.cos(t), np.sin(t), .1), 4, 7))
    out.append(('Water', join(wat), None)); fo = []      # 足元の白いしぶきの粒
    for i in range(170): t, r, z_ = g.uniform(0, 6.283), 1.06+.34*g.random()**1.4, 8+40*g.random()**1.7; a_ = g.uniform(.5, 1.35); fo.append((A([168*np.cos(t)*r, 136*np.sin(t)*r, z_])+a_*A([(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1.3), (0, 0, -1.3)]), A([(0, 2, 4), (2, 1, 4), (1, 3, 4), (3, 0, 4), (2, 0, 5), (1, 2, 5), (3, 1, 5), (0, 3, 5)], np.int32)))
    out.append(('Foam', join(fo), None))
    B = [clean(*q[1].mesh(.5), 300) for q in out if q[0] in ('Body', 'ArmL', 'ArmR', 'Skirt', 'Head')]; V = np.concatenate([b[0] for b in B]); TV = np.concatenate([B[0][0], *[b[0][np.abs(b[0][:, 0]) < 185] for b in B[2:]]]); o = []
    SK = outer([(q[1], (b[0], b[1])) for q, b in zip([q for q in out if q[0] in ('Body', 'ArmL', 'ArmR', 'Skirt', 'Head')], B)][:1]+[(q[1], (b[0], b[1])) for q, b in zip([q for q in out if q[0] in ('Body', 'ArmL', 'ArmR', 'Skirt', 'Head')], B)][2:]); k_ = np.abs(SK[0][:, 0]) < 185; SK = (SK[0][k_], SK[1][k_], cKDTree(SK[0][k_])); T = Tiled(); ph = g.uniform(0, 6.28, 4)
    kind = lambda p: np.where(p[:, 2] < 92, 2, np.where(np.sin(p[:, 0]*.031+ph[0]+1.3*np.sin(p[:, 2]*.027+ph[1]))+np.sin(p[:, 1]*.036+ph[2]) > .95, 1, 0))      # 乾いた・藻の付いた・濡れた
    def rp(P, r=6., off=None):
        q = onskin(TV, None, P, 3)
        if tuple(P[0]) == tuple(P[-1]): q[0] = q[-1] = (q[1]+q[-2])/2      # 輪は、継ぎ目に角を作らない
        rope(T, hug(SK, q, r*.62 if off is None else off), r, 7, var=kind)
    kn = (0, -146, 446)      # 首に掛けた縄。胸の結び目で灯籠を吊る
    N_ = [(38, -20, 664), (68, -34, 648), (84, -64, 612), (78, -104, 560), (43, -126, 490), (5, -138, 450)]; rp([(-x, y, z) for x, y, z in N_[::-1]]+[(0, -16, 668)]+N_, 6.4)      # 頭のすぐ後ろ、首のくぼみを通す
    rp([(6, -138, 440), (56, -126, 480), (106, -96, 540), (128, -40, 600), (134, 40, 600), (90, 100, 540), (0, 122, 430), (-100, 90, 360), (-142, 0, 336), (-110, -90, 344), (-50, -112, 372), (-14, -134, 408), (2, -142, 436)], 6.4); rp([(-128, 40, 612), (-132, -50, 600), (-92, -110, 520), (-30, -134, 440), (50, -130, 392), (120, -80, 350), (146, 0, 338), (110, 90, 372), (0, 122, 460), (-90, 96, 560), (-128, 40, 612)], 6.4, 6.)
    for z, a_ in ((262, .10), (246, -.06), (230, .05)): rp([(152*np.cos(t), 112*np.sin(t), z+a_*150*np.cos(t)+5*np.sin(t*3)) for t in np.linspace(0, 2*np.pi, 26)], 7.6, 5.5)
    rp([(-96, -104, 226), (-20, -124, 170), (60, -122, 196), (120, -90, 226)], 6.4, 8); rp([(60, -118, 240), (84, -132, 128), (118, -112, 110), (146, -60, 210)], 6, 9); rp([(40, -124, 240), (70, -146, 110), (120, -158, 26)], 6, 9); rp([(72, 108, 236), (20, 134, 120), (-60, 126, 160), (-110, 84, 234)], 6, 8); rp([(-116, 80, 230), (-122, 110, 110), (-150, 120, 26)], 6, 8)
    for sg in (1, -1): rope(T, [(sg*146, -30, 236), (sg*160, -44, 160), (sg*172, -50, 90), (sg*206, -58, 40)], 6, 7, var=kind)
    wh = lambda *q: rope(T, coil(*q[0], **q[1]), q[2], 7, 2, var=lambda p: np.zeros(len(p), int))      # 結び目：堅く巻いた三巻きと、斜めの押さえ
    wh((kn, (.10, 0, 1.), 9.5, 2.0), dict(lead=11., sq=1.), 5.6); wh((A(kn)+[0, -2, 1], (1., .1, .22), 11., 1.), dict(sq=1.05), 5.4); rope(T, even_(((9, -153, 440), (15, -156, 424), (13, -154, 406), (17, -150, 392))), 4.4, 6, 2, ends=.9); rope(T, even_(((-8, -153, 440), (-17, -155, 428), (-19, -153, 414))), 4.4, 6, 2, ends=.9)
    for x in (48, 62): w_ = onskin(TV, None, [(x, -120, 246), (x+.1, -120, 246)], 7)[0]; wh((w_, (1., .25, .12), 13., 1.), dict(sq=1.55), 6)      # 腰の縄を束ねる巻き
    x_ = onskin(TV, None, [(-128, -50, 598), (-128.1, -50, 598)], 6)[0]; wh((x_, (.35, .55, .75), 9., 2.), dict(lead=11.), 5.4)      # 肩の結び目
    out.append(('Rope', T.mesh(), None)); o = []; ROPE = np.concatenate(T.C)
    L = LANT      # 灯籠：錆びた鉄の籠
    from ch5_shape import ring
    prof = lambda P: tube([tuple(L+A([0, 0, z])) for z, _ in P], [r for _, r in P], [r for _, r in P], (0, 1, 0), 20, 3*len(P))
    out_ = [prof(((-88, 40), (-82, 47), (-74, 47), (-70, 42))), prof(((38, 43), (41, 51), (46, 51), (50, 47), (62, 30), (64, 25), (81, 25), (83, 30), (86, 30), (93, 15), (99, 5)))]
    for z in (-38, 0): out_.append(ring(tuple(L+A([0, 0, z])), 46, 2.4, 2, 18, 4))
    for t in np.linspace(0, 2*np.pi, 8, endpoint=False): e = A([np.cos(t), np.sin(t), 0]); out_.append(pipe([L+e*46+A([0, 0, -74]), L+e*46+A([0, 0, 42])], 2.8, 4, 3))
    out_.append(pipe([L+A([17*np.sin(t), 0, 112-17*np.cos(t)]) for t in np.linspace(0, 6.28, 14)], 2.6, 4, 16)); out.append(('Lantern', join(out_), None)); out.append(('Glass', prof(((-72, 34), (-40, 37), (0, 37), (40, 34))), None))
    def ball(c, r): u, f = [], []; n, m = 10, 7; [u.append(A(c)+r*A([np.sin(b)*np.cos(a), np.sin(b)*np.sin(a), np.cos(b)])) for b in np.linspace(0, np.pi, m) for a in np.arange(n)*2*np.pi/n]; [f.extend([(i*n+j, (i+1)*n+j, (i+1)*n+(j+1) % n), (i*n+j, (i+1)*n+(j+1) % n, i*n+(j+1) % n)]) for i in range(m-1) for j in range(n)]; return A(u), A(f, np.int32)
    FL = (((92, -128, 464), 19), ((-156, -40, 182), 20), ((-68, 134, 182), 19), ((160, 40, 184), 19)); out.append(('Float', join([ball(*q) for q in FL]), None)); o = []
    for c, r in FL:
        for ax in (0, 1, 2): o.append(ring(c, r+1.2, 1.9, ax, 14, 3))
        o.append(pipe([A(c)+[0, 0, r], A(c)+[0, 4, r+22]], 2.2, 4, 3))
    ray = lambda q: onskin(TV, None, [q, q+A([.1, 0, 0])], 3.)[0]      # 網
    o += net(SK, ray, ((40, -122, 392), (146, -40, 344), (138, -44, 262), (78, -104, 250)), 17, 13, g); o += net(SK, ray, ((132, 60, 350), (-60, 118, 520), (-104, 84, 420), (92, 94, 268)), 17, 11, g, sag=4.); o += net(SK, ray, ((-88, -108, 508), (-36, -128, 446), (-34, -120, 398), (-72, -112, 416)), 9, 9, g, r=.95, fray=(12, 44))
    out.append(('Net', join(o), None)); o = []
    for i, q in enumerate(onskin(TV, None, [(-94, -104, 560), (-92, -120, 450), (-88, -110, 340), (-86, -108, 232)], 5)): o += [ring(tuple(q+A([0, 0, 3.5-e*7.])), 6.4, 2., (i*2+e) % 2, 7, 3) for e in (0, 1)]
    out.append(('Chain', join(o), None)); o = []
    TP = Tiled()
    for a_, b_, w in (((-128, -112, 122), (-8, -136, 178), 17), ((-98, -120, 188), (-14, -138, 108), 15), ((74, -124, 200), (150, -76, 262), 17)): a_, b_ = A(a_, float), A(b_, float); q_ = un((a_+b_)*[1, 1, 0]); plank(TP, a_+q_*4, b_+q_*4, w, 5.6, q_, g)
    out.append(('Plank', TP.mesh(), None)); o = []; np.savez(f'{os.environ["WORK"]}/umi_tile.npz', Rope=T.tile()[0], RopeK=T.tile()[1], Plank=TP.tile()[0], PlankK=TP.tile()[1])
    N = np.concatenate([normals(*b) for b in B]); r1 = np.random.default_rng(12)
    tr = cKDTree(V)
    def off(p, m=3.):      # 体にめり込む所は、表へ押し出す
        dd, j = tr.query(p, 4)
        if dd[0] > 16: return p
        n_ = un(N[j].mean(0)); h = (p-V[j].mean(0))@n_; return p+n_*max(0, m-h)
    def weed(k, n, l0, l1, w0=5., fl=0.):      # 房にして垂らす。長い葉は波打つ
        i = np.flatnonzero(k); c0 = V[r1.choice(i, max(3, n//6))]; d_, _ = cKDTree(c0).query(V[i]); i = i[d_ < 20]; i = r1.choice(i, n, replace=len(i) < n)
        for j in i:
            w = w0*r1.choice((.42, .62, .85, 1.25), p=(.3, .32, .26, .12)); c, e = V[j], N[j]; l = l0+(l1-l0)*r1.random()**1.5; q = un(e*[1, 1, 0]+[1e-3, 0, 0]); sd = un(np.cross(q, [0, 0, 1.])); ph, am = r1.uniform(0, 6.28), r1.uniform(.6, 2.6); P = [c-e*2]
            for u in (.12, .3, .5, .72, 1.): P.append(off(c+q*(5*min(1, u*5)+1.5*u+fl*(9+.20*l*u))-A([0, 0, l*u**1.25])+sd*am*(.4+1.5*u)*np.sin(ph+u*4)))
            tw = r1.uniform(-1., 1.)*min(1, l/50); w = min(w, l*.10); o.append(blade(P, w*.62, q, tw))
            if r1.random() < .55:      # 枝分かれした小葉。親の葉と一枚の面でつなぎ、一緒に揺らす
                u, sg = r1.uniform(.2, .55), r1.choice((-1, 1)); b_ = P[1]*(1-u)+P[3]*u; a_ = o.pop(); b2 = blade([b_, b_+sd*sg*w*.8-A([0, 0, l*.12])+q*1.0, b_+sd*sg*w*1.3-A([0, 0, l*.28])+q*1., b_+sd*sg*w*1.2-A([0, 0, l*.46])+q*.6], w*.42, q, -tw, 4); m_ = len(a_[0]); o.append((np.concatenate([a_[0], b2[0]]), np.concatenate([a_[1], b2[1]+m_, [[8, m_, m_+1]]])))
    X, Y, Z = V.T; ax_ = np.abs(X); nr = cKDTree(ROPE).query(V)[0]      # 藻は少なく、縄の掛かった肩と、縄のまわりへ
    [weed((Z > 500) & (ax_ > 84) & (ax_ < 200) & (N[:, 2] > .05) & (nr < 24) & ((Y < 12) if q else (Y >= 12)), 84 if q else 34, 22, 100, 3.7, .30) for q in (1, 0)]; weed((Z > 545) & (ax_ > 150) & (ax_ < 212) & (N[:, 2] > .3), 24, 16, 62, 4.2); weed((Z > 330) & (Z < 520) & (ax_ < 150) & (nr < 13), 44, 18, 86, 3.); weed((ax_ > 240) & (Z > 250) & (Z < 400) & (N[:, 2] < .4) & (Y > -20), 52, 26, 92, 3.1); weed((ax_ > 185) & (ax_ < 252) & (Z > 240) & (Z < 340) & (N[:, 2] < .1), 44, 24, 88, 3.1); weed((Z > 186) & (Z < 236) & (ax_ < 160) & (np.hypot(X/150, Y/115) > .88), 62, 34, 118, 5.6, .5)
    out.append(('Weed', join(o), None)); BV, BF = join([B[i] for i in (0, 2, 3)]); BN = normals(BV, BF); ax_ = np.abs(BV[:, 0]); y_, z_ = BV[:, 1], BV[:, 2]      # フジツボ：小さい粒を、肩と腕に群れで固める
    r1.bit_generator.state = {'bit_generator': 'PCG64', 'state': {'state': 275690409076647415426718114950701737472, 'inc': 141594020766391051164819261345714058667}, 'has_uint32': 1, 'uinteger': 736321884}      # 利用者が決めた並び。藻を直しても、貝は動かさない
    ok = ((z_ > 470) & (ax_ > 140) & (BN[:, 2] > -.3) | (ax_ > 236) & (z_ > 235) & (z_ < 480) & (BN[:, 0]*np.sign(BV[:, 0]) > .1) | (y_ > 70) & (z_ > 400) & (ax_ > 60)) & ~((ax_ < 150) & (y_ < -40)); i = np.flatnonzero(ok); c0 = [i[np.argmax(ax_[i])]]
    for _ in range(17): d_ = cKDTree(BV[c0]).query(BV[i])[0]; k_ = i[(d_ > 58)]; c0.append(r1.choice(k_)) if len(k_) else None
    it = []; tb = cKDTree(BV)      # 群れごとに、大きい一つ二つ・中くらい・こぼれた小粒
    for q, c in enumerate(c0):
        for rad, lo_, hi_, n_ in ((14, 9.5, 14.5, 1 if q % 3 else 2), (26, 4.8, 8.4, int(r1.integers(3, 6))), (44, 2.4, 4.2, int(r1.integers(3, 7)))): k_ = [j for j in tb.query_ball_point(BV[c], rad) if ok[j]]; it += [(int(j), r1.uniform(lo_, hi_)) for j in r1.choice(k_, n_*(3 if rad > 20 else 1))][:n_*2] if k_ else []
    it.sort(key=lambda q: -q[1]); out.append(('Barn', join(shells(BV, BN, it, HOLES, r1)), None)); return out+WEB


# ---------- 船幽霊 ----------
HIT = lambda x, y: 790-.13*(y+30)      # 笠の縁の傾き


def funayurei(d, trim, h=2.3):
    from mob_shape import join, tube
    out = []; g = np.random.default_rng(4); N, M_ = 72, 9; th = np.arange(N)*2*np.pi/N; V = []; hole = {}      # 笠：下から覗ける、薄い円錐
    for o_ in (0, 1):
        for i in range(M_):
            u = i/(M_-1); R = 6+190*u**.93; R = R*(1+(.012*np.sin(th*24)+(u > .95)*g.uniform(-.05, .035, N)))-o_*4; z = 916-(916-790)*u**1.12-o_*(6+2*u)-(u > .95)*g.uniform(0, 9, N); V.append(np.stack([R*np.sin(th), -30-R*np.cos(th), z+.13*R*np.cos(th)], 1))
    V = np.concatenate(V); F = []; q = lambda o, i, j: (o*M_+i)*N+j % N
    gone = {(i, j) for c, w, i0 in ((9, 2, 6), (17, 1, 5), (52, 3, 6), (61, 1, 6), (35, 2, 6), (26, 1, 6), (3, 1, 6), (68, 1, 6)) for j in range(c, c+w) for i in range(i0, M_-2)}      # 破れ
    for j in range(N):
        for i in range(M_-1):
            if (i, j) in gone: continue
            a, b, c, e = q(0, i, j), q(0, i, j+1), q(0, i+1, j+1), q(0, i+1, j); F += [(a, c, b), (a, e, c)]; a, b, c, e = q(1, i, j), q(1, i, j+1), q(1, i+1, j+1), q(1, i+1, j); F += [(a, b, c), (a, c, e)]
        a, b, c, e = q(0, M_-1, j), q(0, M_-1, j+1), q(1, M_-1, j+1), q(1, M_-1, j); F += [(a, c, b), (a, e, c)]
    F = A(F, np.int32); from mob_shape import vol; F = F if vol(V, F) > 0 else F[:, ::-1]; out.append(('Hat', (V, F), None)); o = []
    for u in (.18, .34, .5, .66, .82, .99): R = 6+190*u**.93+1.5; z = 916-126*u**1.12; o.append(pipe([(R*np.sin(t), -30-R*np.cos(t), z+.13*R*np.cos(t)-1+1.5*np.sin(t*5+u*9)) for t in np.linspace(0, 2*np.pi, 34)], 1.5 if u < .9 else 3., 4, 40))
    for i in range(34): t = g.uniform(0, 6.28); R = g.uniform(178, 198); l = g.uniform(16, 60)*(1+(i % 7 == 0)); c = A([R*np.sin(t), -30-R*np.cos(t), 784+.13*R*np.cos(t)]); o.append(pipe([c, c+A([g.uniform(-3, 3), 0, -l*.5]), c+A([g.uniform(-6, 6), g.uniform(-4, 4), -l])], (3.4, 2.4, .5), 3, 4))
    for i in range(70): t = g.uniform(0, 6.28); R = 190+g.uniform(-14, 2); a_ = t+g.uniform(-.05, .05); z_ = lambda r_, t_: 916-126*((r_-6)/190)**1.2+.13*r_*np.cos(t_)-2; r2 = R+g.uniform(10, 26); o.append(pipe([(R*np.sin(t), -30-R*np.cos(t), z_(R, t)), (r2*np.sin(a_), -30-r2*np.cos(a_), z_(r2, a_)+g.uniform(-6, 5))], (2.2, .4), 3, 2))      # ほつれた藁
    out.append(('HatRope', join(o), None))
    s = Field((-80, -120, 660), (80, 70, 850), 2.); s.ell((0, -34, 778), (56, 58, 62), 6, mir=False); s.loft([(0, -18, 672, 60, 52), (0, -24, 710, 48, 46), (0, -30, 750, 50, 52)], 16, mir=False); s.ell((0, -84, 762), (40, 52, 58), 6, mir=False, sub=True); s.ell((0, -78, 716), (24, 40, 24), 10, mir=False, sub=True)
    X, Y, Z = grid(s); s.f = s.f-1.6*np.sin(np.arctan2(X, -(Y+20))*17+Z*.02)*(np.abs(s.f) < 8); out.append(('Hood', s, .07)); s = Field((-46, -78, 704), (46, -10, 822), 2.4); s.ell((0, -44, 762), (40, 26, 56), 4, mir=False); out.append(('Void', s, .012))
    s = Field((-150, -120, 400), (150, 120, 740), h)      # 着物の胴
    s.loft([(0, 4, 405, 98, 80), (0, 2, 440, 96, 78), (0, -2, 490, 106, 84), (0, -4, 560, 110, 84), (0, 0, 620, 112, 80), (0, 4, 665, 100, 66), (0, 8, 700, 64, 48), (0, 10, 726, 50, 42)], 8, mir=False, p=2.3, fold=6, nf=9, seed=2); s.path([(60, 30, 722), (56, -34, 704), (34, -72, 650), (-4, -90, 580), (-46, -90, 500)], 9, 6); s.path([(-60, 30, 722), (-56, -34, 704), (-34, -72, 650), (-6, -88, 596)], 9, 6)
    s.ell((0, -8, 735), (38, 34, 40), 5, mir=False, sub=True); out.append(('Robe', rough(s, ((46, 2.), (20, 1.2)), 2), .13)); o = []
    for i, z in enumerate((455, 443, 431, 420)): o.append(pipe([(102*np.cos(a), 3+84*np.sin(a), z+3*np.sin(3*a+i)) for a in np.linspace(0, 2*np.pi, 30)], 7.5, 6, 34))
    o.append(pipe([(44, -88, 446), (56, -98, 440), (66, -88, 448), (56, -84, 430), (44, -88, 446)], 7, 6, 14)); o.append(pipe([(46, -92, 440), (42, -100, 390), (46, -98, 330), (44, -94, 304)], (6.5, 6, 6.5, 2.5), 6, 9)); o.append(pipe([(62, -90, 440), (74, -96, 400), (76, -92, 340)], (6.5, 6, 2.5), 6, 8)); out.append(('Obi', join(o), None))
    s = Field((-172, -140, 118), (172, 172, 430), h); s.loft([(0, 14, 122, 150, 116), (0, 12, 200, 138, 106), (0, 8, 280, 126, 96), (0, 4, 360, 108, 84), (0, 2, 426, 94, 76)], 5, mir=False, jag=104, fold=13, nf=9, seed=15); i_ = Field(s.lo, s.lo+s.h*(s.n-1), h); i_.loft([(0, 14, 110, 143, 109), (0, 12, 200, 131, 99), (0, 8, 280, 119, 89), (0, 4, 340, 90, 70)], 4, mir=False, fold=13, nf=9, seed=15)
    m = tuple(slice(0, min(a, b)) for a, b in zip(s.f.shape, i_.f.shape)); s.f[m] = np.maximum(s.f[m], -i_.f[m]); out.append(('Skirt', s, .19))
    HB = {}
    for sg, k in ((1, 'L'), (-1, 'R')):      # 右の前腕は前へ出て、柄杓を持つ
        p = P_(sg); fy = -52 if sg < 0 else 4; s = Field((min(sg*70, sg*232), -150, 360), (max(sg*70, sg*232), 100, 700), h); s.ell(p(104, 6, 640), (44, 54, 44), 12, mir=False); L_ = [(sg*116, 6, 660, 34, 48), (sg*130, 6, 600, 44, 56), (sg*150, 4+fy*.25, 520, 50, 58), (sg*166, 4+fy*.5, 440, 53, 56), (sg*171, 4+fy*.6, 398, 54, 54)]
        s.loft(L_, 8, mir=False, p=2.3, jag=30, fold=9, nf=7, seed=11+sg); i_ = Field(s.lo, s.lo+s.h*(s.n-1), h); i_.loft([(a, b, c-(j == 4)*12, e-7, f-7) for j, (a, b, c, e, f) in enumerate(L_) if j > 1], 4, mir=False, p=2.3); m = tuple(slice(0, min(a, b)) for a, b in zip(s.f.shape, i_.f.shape)); s.f[m] = np.maximum(s.f[m], -i_.f[m]); out.append(('Sleeve'+k, s, .085))
        W = A([186, 12, 338]) if sg > 0 else A([192, -112, 344]); El = A([160, 10, 470]) if sg > 0 else A([164, -28, 470]); s = Field((min(sg*120, sg*245), -200, 220), (max(sg*120, sg*245), 70, 490), 1.8); s.path([p(*El), p(*(El*.5+W*.5)), p(*W)], (22, 23, 17), 8); X, Y, Z = grid(s)
        for i in range(9): c = 330+i*17; a, b = g.uniform(-.4, .4), g.uniform(-.2, .2); s.f = s.f-1.7*np.exp(-np.maximum(np.abs(Z-c+a*(X-sg*170)+b*Y)-5, 0)**2/4)*(np.abs(s.f) < 7)
        from ch6_shape import flesh
        if sg > 0: flesh(s, p(*W), [(p(170, -8, 306), p(158, -20, 262), p(-4, -4, 0)), (p(180, -14, 290), p(172, -24, 236), p(4, -8, 0)), (p(190, -10, 286), p(184, -18, 230), p(6, -6, 0)), (p(199, 0, 288), p(196, -6, 236), p(6, -2, 0)), (p(204, 12, 294), p(206, 10, 250), p(5, 2, 0))], 14, 7.6, p(190, 4, 306))
        else:
            H0, H1 = A([-158., -92, 372]), A([-236., -196, 200]); ax = un(H1-H0); c = H0+(H1-H0)*.40; HB['ax'] = (H0, H1); q1 = un(np.cross(ax, [0, 0, 1.])); q2 = np.cross(q1, ax); s.path([p(*W), tuple(c+q2*18-ax*4)], (17, 17), 8); s.ell(tuple(c+q2*14), (19, 19, 19), 8, mir=False)
            for i in range(4): b = c+ax*(i*12-16); s.path([tuple(b+q2*16+q1*4), tuple(b+q1*17+q2*4), tuple(b+q1*11-q2*13), tuple(b-q1*5-q2*14)], (8.4, 7.8, 7, 5.5), 3)
            s.path([tuple(c+q2*16-ax*18-q1*6), tuple(c-q1*17-ax*10), tuple(c-q1*9-q2*14+ax*4)], (8.4, 7.4, 5), 3)
        out.append(('Arm'+k, s, .09))
    H0, H1 = HB['ax']; ax = un(H1-H0); o = [pipe([H0, H0*.5+H1*.5, H1+ax*8], (9.5, 9, 9), 8, 9)]; bc = A([-258., -246, 140]); nb = un(A([.12, -.66, .74])); u = un(np.cross(nb, [1., 0, 0])); w = np.cross(nb, u); t = np.linspace(0, 2*np.pi, 28, endpoint=False); C_ = np.cos(t)[:, None]*u+np.sin(t)[:, None]*w      # 底の無い柄杓
    P = [bc+C_*r+nb*z for r, z in ((56, -34), (62, -8), (62, 34), (51, 34), (50, -8), (44, -34))]; f = [(i*28+j, i*28+(j+1) % 28, ((i+1) % 6)*28+(j+1) % 28) for i in range(6) for j in range(28)]+[(i*28+j, ((i+1) % 6)*28+(j+1) % 28, ((i+1) % 6)*28+j) for i in range(6) for j in range(28)]; P, f = np.concatenate(P), A(f, np.int32); o.append((P, f if vol(P, f) > 0 else f[:, ::-1])); out.append(('Ladle', join(o), None))
    o = [pipe([H1+(q1_*np.cos(a)+q2_*np.sin(a))*11+ax*(i*5-14) for a in np.linspace(0, 6.28, 10)], 3, 4, 10) for i in range(5) for q1_, q2_ in ((un(np.cross(ax, [0, 0, 1.])), np.cross(un(np.cross(ax, [0, 0, 1.])), ax)),)]
    for a_, b_, sag in (((-104, -60, 210), (-10, -84, 200), 70), ((-60, -70, 190), (96, -70, 200), 110), ((40, -80, 200), (116, -20, 206), 60), ((-116, 20, 200), (-20, 96, 200), 66), ((-40, 90, 196), (100, 70, 200), 104), ((60, 90, 200), (120, 10, 200), 56)): a_, b_ = A(a_, float), A(b_, float); o.append(pipe([a_+(b_-a_)*t-A([0, 0, 4*sag*t*(1-t)]) for t in np.linspace(0, 1, 9)], 5, 5, 16))
    for sg in (1, -1): o.append(pipe([(sg*60, -52, 700), (sg*44, -86, 655), (sg*10, -98, 640), (0, -100, 636)], 3.6, 5, 10)); o.append(pipe([(sg*46, -40, 770), (sg*40, -72, 730), (sg*8, -84, 706), (sg*12, -88, 684)], 2.6, 4, 9))
    out.append(('Rope', join(o), None)); o = []
    for i in range(17):      # 縄の先の海藻。波打つ房が、後ろへ流れる
        t = g.uniform(0, 6.28); r = g.uniform(.55, .95); c0 = A([112*r*np.sin(t), 8-82*r*np.cos(t), g.uniform(130, 196)]); L0 = g.uniform(80, 170)
        for _ in range(4):
            c = c0+g.normal(size=3)*[6, 6, 5]; l = min(L0*g.uniform(.6, 1.), c[2]-10); ph = g.uniform(0, 6.28); P = [c+A([7*np.sin(ph+u*5)*u**.5, 26*u*u+5*np.cos(ph+u*4)*u, -l*u]) for u in np.linspace(0, 1, 6)]; a_ = g.uniform(0, 3.14); u_ = (np.cos(a_), np.sin(a_), .05); o.append(tube([tuple(p) for p in P], (2.2, 4.2, 3., 4.6, 2.6, .5), (1.3, 1.6, 1.3, 1.5, 1.1, .4), u_, 4, 9))
    out.append(('Weed', join(o), None)); o = []      # 蓑：肩から流れる藁の束。前は開き、背は長い
    for lay, (n_, z0, r0, l0) in enumerate(((72, 706, 1.0, 1.0), (62, 700, .98, .74), (48, 712, .88, .46))):
        for i in range(n_):
            t = .46+(2*np.pi-.92)*(i+g.uniform(-.4, .4))/(n_-1); bk = np.clip(-np.cos(t), 0, 1); sd = abs(np.sin(t)); e = A([np.sin(t), -np.cos(t), 0]); c = A([54*np.sin(t), 12-44*np.cos(t), z0+g.uniform(-4, 4)]); ro = 88+62*sd+20*bk; l = l0*(78+34*sd+168*bk**2.2)*g.uniform(.8, 1.2); mid = c*[1, 1, 0]+e*(ro-54)*r0+A([0, 0, z0-46+lay*5]); w = 8+3*bk; fl = (44*sd+10)*l0*g.uniform(.5, 1.35)
            o.append(tube([tuple(c), tuple(c*.45+mid*.55+A([0, 0, 16])), tuple(mid), tuple(mid+e*fl*.7+A([g.uniform(-5, 5), 0, -l*.55])), tuple(mid+e*fl+A([g.uniform(-12, 12), 0, -l]))], (w*.8, w, w*1.05, w*.8, .8), (3.4, 3.6, 3, 2, .5), (-e[1], e[0], .01), 4, 7))
    out.append(('Mino', join(o), None)); return out


# ---------- 化け蟹 ----------
KLEG = (((120, -84, 258), (196, -112, 290), (216, -146, 122), (206, -162, 3)), ((132, -14, 262), (244, -8, 298), (288, -4, 124), (284, -8, 3)), ((128, 62, 262), (236, 106, 296), (292, 150, 124), (286, 156, 3)), ((104, 118, 262), (196, 206, 286), (226, 262, 118), (220, 280, 4)))


def shellz(y): return 395-96*(lambda t: t*t*(3-2*t))(np.clip((y+30)/215, 0, 1))      # 甲羅の縁の高さ：前は高く、背は低い


def bakegani(d, trim, h=2.6):
    from mob_shape import join, tube
    out = []; g = np.random.default_rng(6); s = Field((-262, -212, 215), (262, 210, 520), h)
    def shell(x, y, z):
        t = np.arctan2(y/190, x/206); ct = np.abs(np.cos(t)); zr = shellz(y); sp_ = 17*np.maximum(0, np.cos(t*22))**5*(1-.4*(y > 60))+27*np.exp(-((np.abs(np.abs(t)-np.where(np.abs(t) > np.pi/2, np.pi, 0)))/.13)**2)
        r = (np.abs(x/206)**2.15+np.abs((y-0)/190)**2.15)**(1/2.15); R = 1+sp_/200*np.exp(-((z-zr)/16)**2); dz = z-zr; up = 500-zr; up = np.where(y < 0, up-14*np.clip(-y/190, 0, 1)**2, up); e = np.where(dz > 0, ((r/R)**1.72+np.clip(dz/up, 0, 9)**1.68)**.6, (r/R)*1.+np.clip(-dz/np.where(y > 100, 150, 285), 0, 9)); return np.maximum((e-1)*96, 250-z).astype(np.float32)
    s._put(shell, (-262, -205, 230), (262, 205, 510), 4); X, Y, Z = grid(s)
    for x, y, z, r in ((72, -46, 497, 13), (-72, -46, 497, 13), (150, -70, 462, 10), (-150, -70, 462, 10), (40, 60, 498, 9), (-52, 96, 486, 10), (118, 70, 470, 11), (-128, 40, 476, 11), (178, 10, 440, 9), (-176, -20, 440, 9), (90, 140, 424, 10), (-70, 156, 414, 10), (10, 150, 440, 9)): s.path([(x*.92, y*.92, z-26), (x, y, z+3)], (r, 2.4), 12)      # 甲羅のとげ。左右そろえない（顔に見せない）
    s.ell((0, 0, 275), (138, 142, 52), 24, mir=False); out.append(('Shell', rough(s, ((60, 1.5), (26, .8)), 3), .28))
    s = Field((-100, -232, 238), (100, -120, 400), 2.); s.ell((0, -146, 330), (72, 38, 60), 12, mir=False); s.ell((20, -172, 308), (19, 18, 44), 4); s.path([(24, -182, 340), (20, -190, 306), (12, -182, 272)], (9, 10, 6), 4, mir=True); s.path([(50, -164, 336), (46, -174, 300), (30, -174, 268)], (9, 9, 5), 6, mir=True); s.path([(20, -174, 356), (54, -168, 372), (86, -150, 384)], (7, 9, 8), 8, mir=True); s.path([(0, -174, 380), (0, -182, 352)], (10, 6), 8)      # 口元
    out.append(('Mouth', s, .055)); s = Field((-96, -240, 368), (96, -150, 440), 1.7); s.path([(58, -168, 380), (66, -194, 396), (70, -208, 408)], (12, 10, 11), 5, mir=True); out.append(('Stalk', s, .02)); s = Field((-90, -236, 396), (90, -190, 440), 1.7); s.ell((70, -212, 418), (11, 12, 16), 1); out.append(('Eye', s, .012)); o = []
    for sg in (1, -1):
        for e, l in ((0, 1), (12, .8)): o.append(pipe([(sg*(34+e), -196, 376-e), (sg*(46+e*1.5), -236, 392-e*1.6), (sg*(56+e*2), -262*l-14, 372-e*2), (sg*(60+e*2), -282*l-10, 344-e*2)], (4.4, 3.6, 2.6, .5), 5, 11))
    out.append(('Feeler', join(o), None))
    for i, L in enumerate(KLEG):
        for sg, k in ((1, 'L'), (-1, 'R')):
            q = A(L, float)*[sg, 1, 1]; s = Field(q.min(0)-34, q.max(0)+34, 2.3); s.lo[2] = -2; m = lambda a, b, f: a+(b-a)*f; c_, k_, j_, t_ = q; u3 = A([0, 0, 1.]); T = lambda P, r, kk=5: s.path([tuple(v) for v in P], r, kk)
            T([c_, m(c_, k_, .3), m(c_, k_, .52)], (27, 25, 21)); T([m(c_, k_, .55), m(c_, k_, .8)+u3*2, k_], (24, 22, 21)); s.ell(tuple(k_), (21, 21, 20), 5, mir=False); T([m(k_, j_, .05), m(k_, j_, .32), m(k_, j_, .50)], (20, 19.5, 16)); T([m(k_, j_, .53), m(k_, j_, .8), m(k_, j_, .97)], (19.5, 18, 15)); s.ell(tuple(j_), (15.5, 15.5, 15), 4, mir=False); T([m(j_, t_, .05), m(j_, t_, .36)+[sg*6, 0, 0], m(j_, t_, .66)+[sg*9, 0, 0]], (15.5, 14, 12)); T([m(j_, t_, .68)+[sg*9, 0, 0], m(j_, t_, .85)+[sg*9, 0, 0], t_], (9.5, 6.5, .8))
            for a, b, f, w in ((c_, k_, .50, 24), (k_, j_, .05, 23), (k_, j_, .50, 20.5), (k_, j_, .955, 18), (j_, t_, .07, 16.5)):      # 節の輪
                v = m(a, b, f); ax = un(b-a); u = un(np.cross(ax, [.1, 1., .1])); w_ = np.cross(ax, u); T([v+(u*np.cos(e)+w_*np.sin(e))*(w-1.6) for e in np.linspace(0, 6.3, 16)], 4.2, 2.5)
            for a, b, f, w in ((c_, k_, .75, 9), (k_, j_, .0, 12), (k_, j_, .2, 9), (k_, j_, .42, 9), (k_, j_, .62, 9), (k_, j_, .85, 8), (j_, t_, .18, 8), (j_, t_, .38, 7), (j_, t_, .56, 6)): v = m(a, b, f); r = 19 if a is not j_ else 14-6*f; n_ = un(A([sg*.9, .3*np.sign(k_[1]), .8 if a is c_ or f == 0 else .15])); T([v+n_*r*.6, v+n_*(r+w)], (6.5, 1.2), 3)
            out.append((f'Leg{i+1}{k}', zcut(rough(s, ((18, 1.3),), i*2+(sg > 0))), .041))
    # ハサミ。本人の左だけが大きい
    def claw(k, P, big):
        a, e, w, c, r, t0, t1, b0, b1 = [A(q, float) for q in P]; s = Field(np.min([a, e, w, c, t0, t1], 0)-72, np.max([a, e, w, c, t0, t1], 0)+72, 2.2 if big else 1.9); f = 1. if big else .62; T = lambda Q, rr, kk=6: s.path([tuple(v) for v in Q], rr, kk)
        T([a, a*.4+e*.6], (30*f+4, 27*f+4)); s.ell(tuple(e), (34*f, 34*f, 32*f), 7, mir=False); T([e, w], (33*f, 26*f)); T([w+(c-w)*.25, w+(c-w)*.32], (33*f, 33*f), 3)
        s.ell(tuple(c), tuple(r), 12, mir=False); o_ = A([12*f*np.sign(c[0]), 0, 0]); T([b0, b0*.5+t0*.5+o_, b0*.2+t0*.8+o_*.7, t0], (34*f, 23*f, 12*f, 1.2), 9)
        for i in range(5): q = b0+(t0-b0)*(.35+i*.13); s.ell(tuple(q+un(b1-b0)*11*f*(1-i*.16)), (7*f, 8*f, 7*f), 5, mir=False)
        for i in range(9): a_ = i*.7; v = c+A([np.cos(a_)*r[0]*.86, -r[1]*.3, np.sin(a_)*r[2]*.8]); n_ = un(v-c); T([v-n_*4, v+n_*11*f], (8*f, 1.5), 4)
        out.append(('Claw'+k, rough(s, ((40, 2.6*f), (18, 1.6*f)), int(big)), .125 if big else .062)); s = Field(np.min([b1, t1], 0)-30, np.max([b1, t1], 0)+30, 1.9); T([b1, b1*.62+t1*.38+A([-13*f*np.sign(c[0]), -2, 0]), b1*.25+t1*.75+A([-12*f*np.sign(c[0]), -2, 0]), t1], (21*f, 17*f, 9.5*f, 1.), 5); s.ell(tuple(b1), (24*f,)*3, 6, mir=False); [s.ell(tuple(b1+(t1-b1)*(.45+i*.15)+un(b0-b1)*8*f*(1-i*.2)), (6*f, 7*f, 6*f), 4, mir=False) for i in range(3)]; out.append(('Pinch'+k, s, .03 if big else .018))
    claw('L', ((92, -138, 262), (152, -188, 268), (150, -214, 236), (134, -250, 158), (62, 50, 74), (46, -262, 30), (18, -276, 46), (110, -258, 100), (60, -268, 138)), True)
    claw('R', ((-92, -138, 262), (-134, -184, 256), (-140, -206, 226), (-116, -232, 170), (36, 32, 48), (-54, -244, 68), (-38, -250, 80), (-96, -238, 128), (-74, -246, 136)), False)
    SV, SF = clean(*[q for q in out if q[0] == 'Shell'][0][1].mesh(.5), 300)
    def wrap_(P, off=3.):      # 甲羅に掛けた縄
        o = []
        for p in P: c = A([p[0]*.3, p[1]*.3, 380.]); e = un(A(p, float)-c); w = SV-c; t = w @ e; r = np.linalg.norm(w-t[:, None]*e, axis=1); o.append(c+e*(t[(r < 7) & (t > 0)].max()+off))
        o = A(o); return ndi.gaussian_filter1d(np.r_[2*o[0]-o[4:0:-1], o, 2*o[-1]-o[-2:-6:-1]], .8, axis=0)[4:-4] if len(o) > 5 else ndi.gaussian_filter1d(o, .8, axis=0, mode='nearest')
    o = []
    for x0, sk in ((122, 26), (-128, -14)): o.append(pipe(wrap_([(x0*(.72+.28*abs(np.cos(t)))+sk*np.sin(t), -190*np.cos(t)*1., 380+150*np.sin(t)) for t in np.linspace(-1.1, np.pi+1.1, 42)]), 5.4, 6, 66))
    o.append(pipe(wrap_([(-128+i*26.4, -80+20*np.sin(i), 520) for i in range(11)]), 5.4, 6, 30)); out.append(('Rope', join(o), None))
    o = [barnacles(SV, SF, lambda V, N: (N[:, 2] > .1) & (np.sin(V[:, 0]*.031+1.1)*np.sin(V[:, 1]*.037+V[:, 2]*.03+.4) > .42), 46, 11, 3)]
    for i, (x, y) in enumerate(((168, 40), (184, -30), (150, 96), (-160, 60), (-176, -50), (60, 150), (-96, 150), (-20, 168))):      # 帆立・巻き貝・割れた茶碗
        p = wrap_([(x, y, 520), (x, y, 520)], -2)[0]; n_ = un(p-A([0, 0, 330.])); u = un(np.cross(n_, [.2, .9, .1])); v = np.cross(n_, u); R = 24 if i % 2 else 20
        if i % 3 == 2: o.append(barnacles(A([p, p+u*.1, p+v*.1])-n_*4, A([[0, 1, 2]], np.int32), lambda V, N: np.ones(3, bool), 1, 34, i)); continue
        if False: a = np.linspace(0, 2*np.pi, 11)[:-1]; P = np.concatenate([p+n_*z+(np.cos(a)[:, None]*u+np.sin(a)[:, None]*v)*r+(n_*1.)[None]*((np.sin(a*3+i)*7) if j in (2, 3) else a*0)[:, None] for j, (z, r) in enumerate(((-3, 9), (5, 16), (19, 23), (18, 20), (6, 13)))]); f = [(j*10+q, j*10+(q+1) % 10, (j+1)*10+(q+1) % 10) for j in range(4) for q in range(10)]+[(j*10+q, (j+1)*10+(q+1) % 10, (j+1)*10+q) for j in range(4) for q in range(10)]; o.append((P, A(f, np.int32))); continue
        a = np.linspace(-1.35, 1.35, 13); P = [p-n_*3-u*R*.55]+[p+n_*(4+(3.5 if q % 2 else 0))+(u*np.cos(b)+v*np.sin(b))*R*.55-u*R*.3 for q, b in enumerate(a)]+[p+n_*(1+2.*(q % 2))+(u*np.cos(b)+v*np.sin(b))*R*(1.+.04*(q % 2))-u*R*.3 for q, b in enumerate(a)]; f = [(0, 1+q, 2+q) for q in range(12)]+[(1+q, 14+q, 15+q) for q in range(12)]+[(1+q, 15+q, 2+q) for q in range(12)]; o.append((A(P), A(f, np.int32)))
    for i, L in enumerate(KLEG):
        for sg in (1, -1):
            a, b = A(L[1], float)*[sg, 1, 1], A(L[2], float)*[sg, 1, 1]
            for f_ in (.35, .7): c = a+(b-a)*f_; n_ = A([sg*.9, -.3 if i < 2 else .3, 0]); o.append(barnacles(c+n_*19+A([[0, 0, 0], [0, 9, 0], [0, 0, 9]]), A([[0, 1, 2]] if sg > 0 else [[0, 1, 2]], np.int32), lambda V, N: np.ones(3, bool), 1, 8, i))
    out.append(('Barn', join(o), None)); return out


BUILD7 = dict(isonade=isonade, umibozu=umibozu, funayurei=funayurei, bakegani=bakegani)
def _hachi():      # 八章の妖怪も、同じ道具で作る
    from ch8_shape import CH8, BUILD8; CH7.update(CH8); BUILD7.update(BUILD8)
if __name__ != '__main__': _hachi()


def build(n, d):
    from mob_shape import trim
    from mob_shape import join
    HOLES.clear(); out = BUILD7[n](d, trim); return out+([('Hole', join(HOLES), None)] if HOLES else [])
