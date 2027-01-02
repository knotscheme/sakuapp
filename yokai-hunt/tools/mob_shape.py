"""1章の小さな敵の形。部品ごとに彫る（腕・傘・鎌は胴と別の部品なので、動かしても胴が伸びない）。
単位は三面図を2倍にした画素。x=本人の左, y=奥, z=上。 python tools/mob_shape.py [名前] → $WORK/mob_<名前>_hi.npz と粘土の絵"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
A = np.array
# 三面図での中心。front: x+CX, side: y+SY, back: BX-x。H は1画素の長さ(m)
CFG = dict(katashiro=dict(CX=412, SY=235, BX=395, H=1.50/1028, tris=9000, rough=.85),
           gaki=dict(CX=376, SY=285, BX=393, H=1.18/995, tris=11000, rough=.72),
           karakasa=dict(CX=400, SY=252, BX=369, H=1.75/1022, tris=11000, rough=.7),
           kamaitachi=dict(CX=288, SY=500, BX=172, H=1.55/596, tris=15000, rough=.8))

from npc_shape import NPC, HANDS, build as npc_build
CFG.update(NPC)
from ch2_shape import CH2, build as ch2_build
CFG.update(CH2)
from ch3_shape import CH3, build as ch3_build
CFG.update(CH3)
from ch4_shape import CH4, build as ch4_build
CFG.update(CH4)
from ch5_shape import CH5, build as ch5_build
CFG.update(CH5); from ch6_shape import CH6, build as ch6_build; CFG.update(CH6); from ch7_shape import CH7, build as ch7_build; CFG.update(CH7); from airobo_rig import AIROBO; CFG.update(AIROBO); from musume_rig import MUSUME; CFG.update(MUSUME)
from dog import DOG, build as dog_build
CFG.update(DOG)
from fox import FOX, build as fox_build
CFG.update(FOX)
from lion import LION, build as lion_build
CFG.update(LION)
from otomo import OTOMO, build as otomo_build
CFG.update(OTOMO)


def sheet(n):
    d = np.load(f'{os.environ["WORK"]}/sheets/{dict(kama="bakedanuki").get(n, n)}.npz'); return {k: d[k] for k in d.files}


def sdf(m): return ndi.distance_transform_edt(m)-ndi.distance_transform_edt(~m)


def trim(s, n, d, views=('front',), tol=2.5, soft=0):
    """三面図の輪郭からはみ出した所を削る"""
    c = CFG[n]; g = d['ground']
    for v in views:
        m = ndi.binary_fill_holes(d['m_'+v]); m = ndi.gaussian_filter(m.astype(np.float32), soft) > .5 if soft else m
        if v == 'front': s.carve(sdf(m), lambda X, Y, Z: (0, X+c['CX'], g-Z), tol, 6.)
        if v == 'side': s.carve(sdf(m), lambda X, Y, Z: (1, Y+c['SY'], g-Z), tol, 6.)
    return s


def side(s, x):
    """x の符号の側だけに作る"""
    return x


def floor(s): s.f = np.maximum(s.f, (.7-s.lo[2]-s.h*np.arange(s.n[2]))[None, None, :].astype(np.float32)); return s


def tube(pts, w, t, up, n=8, m=26):
    """平たい刃や管：pts の折れ線を滑らかにし、幅 w・厚さ t の断面を並べる"""
    pts = A(pts, float); u = np.linspace(0, 1, len(pts)); q = np.linspace(0, 1, m); P = np.stack([pchip(u, pts[:, i])(q) for i in range(3)], 1); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]
    w, t = pchip(np.linspace(0, 1, len(w)), w)(q), pchip(np.linspace(0, 1, len(t)), t)(q); S = np.cross(T, A(up, float)); S /= np.linalg.norm(S, axis=1)[:, None]; U = np.cross(S, T); a = np.arange(n)*2*np.pi/n; V = (P[:, None]+U[:, None]*(np.cos(a)[None, :, None]*w[:, None, None])+S[:, None]*(np.sin(a)[None, :, None]*t[:, None, None])).reshape(-1, 3); F = []
    for i in range(m-1):
        for j in range(n): a_, b_ = i*n+j, i*n+(j+1) % n; F += [(a_, b_, b_+n), (a_, b_+n, a_+n)]
    k = len(V); V = np.r_[V, P[:1], P[-1:]]; F += [(k, (j+1) % n, j) for j in range(n)]+[(k+1, (m-1)*n+j, (m-1)*n+(j+1) % n) for j in range(n)]
    F = A(F, np.int32); return V, F if vol(V, F) > 0 else F[:, ::-1]


def vol(v, f): return np.einsum('ij,ij->i', v[f[:, 0]], np.cross(v[f[:, 1]], v[f[:, 2]])).sum()


def join(L):
    V, F, b = [], [], 0
    for v, f in L: V.append(v); F.append(f+b); b += len(v)
    return np.concatenate(V), np.concatenate(F).astype(np.int32)


def fingers(s, sg, palm, tips, r=(8, 7, 4), k=3):
    for a, b, c in tips: s.path([palm, a, b, c], (r[0]+3, r[0], r[1], r[2]), k)


# ---------- 形代：折り紙の体。手はなく、袖の中は空洞 ----------
def katashiro(d, h=2.5):
    n = 'katashiro'; out = []
    s = Field((-170, -125, -4), (170, 130, 1040), h); E, C, L = s.ell, s.cap, s.loft
    def disc(x, y, z):      # 顔：真ん中が前へ出た、薄い紙の円盤
        r = np.hypot(x, z-945); t = np.arctan2(z-945, x); R = 83*np.cos(np.pi/12)/np.cos((t+np.pi/12) % (np.pi/6)-np.pi/12); yy = -66+.20*r+1.6*np.cos(t*6)*np.minimum(r/40, 1); return np.maximum(np.abs(y-yy)-4.5, r-R)
    s._put(disc, (-88, -75, 858), (88, -35, 1032), 1.)
    E((0, -12, 945), (43, 38, 52), 6, mir=False); C((0, -8, 910), (0, 2, 850), 27, 33, 6)
    L([(0, -10, 604, 96, 84), (0, -10, 625, 103, 94), (0, -6, 700, 104, 90), (0, 2, 770, 112, 74), (0, 8, 815, 104, 54), (0, 5, 850, 58, 40), (0, 4, 868, 50, 33)], 8, p=2.8, fold=4, nf=7, seed=3)
    s.path([(62, -22, 868), (30, -60, 800), (-42, -96, 640)], (9, 12, 12), 5); s.path([(-60, -22, 868), (-28, -62, 800), (0, -80, 765)], (9, 11, 9), 5)
    L([(0, -10, 540, 97, 84), (0, -10, 606, 92, 80)], 4, p=2.6)                                  # 帯
    L([(0, -2, 438, 134, 98), (0, -8, 500, 118, 92), (0, -10, 560, 99, 85)], 3, p=2.6, jag=14, fold=6, nf=7, seed=5)      # 腰の重ね
    L([(0, 0, 285, 158, 114), (0, -2, 380, 143, 104), (0, -6, 480, 112, 90)], 3, p=2.6, jag=34, fold=9, nf=9, seed=6)
    L([(0, -40, 280, 105, 74), (0, -40, 400, 92, 62), (0, -30, 540, 80, 66)], 3, p=2.6, jag=36, fold=6, nf=6, seed=9)
    for sg in (1, -1): L([(sg*84, 5, 108, 77, 96), (sg*80, 2, 220, 72, 90), (sg*62, -4, 380, 62, 82), (sg*50, -6, 470, 55, 76)], 3, mir=False, p=2.6, jag=30, fold=11, nf=8, seed=11+sg)
    s.ell((84, 5, 96), (56, 72, 40), 6, sub=True)                                              # 裾の中は空洞
    C((62, 18, 150), (63, 18, 50), 25, 22, 5); s.path([(63, 14, 40), (76, -22, 26), (98, -62, 15), (104, -80, 11)], (27, 26, 19, 12), 9, mir=True); E((62, 28, 22), (22, 24, 24), 8)
    for q in range(5): z = 48+q*17; s.path([(63+25*np.cos(t), 18+27*np.sin(t), z+7*np.sin(t+q*2)) for t in np.linspace(0, 2*np.pi, 16)], 3, 2, mir=True)
    out.append(('Body', trim(floor(s), n, d, ('front', 'side')), .62))
    for nm, sg in (('ArmL', 1), ('ArmR', -1)):
        s = Field((min(sg*85, sg*290), -80, 340), (max(sg*85, sg*290), 100, 835), h); L = lambda *a, **k: s.loft(*a, mir=False, p=2.5, **k)
        L([(sg*134, 14, 742, 44, 62), (sg*124, 12, 790, 34, 52), (sg*106, 10, 826, 14, 34)], 4, jag=22, fold=4, nf=7, seed=2)                    # 肩の重ね
        L([(sg*158, 16, 655, 48, 54), (sg*142, 14, 740, 40, 52), (sg*122, 12, 806, 20, 36)], 4, jag=22, fold=5, nf=7, seed=4)
        L([(sg*208, 14, 388, 74, 50), (sg*206, 8, 505, 78, 56), (sg*172, 10, 610, 56, 50), (sg*156, 12, 690, 40, 44)], 4, jag=26, fold=6, nf=7, seed=6)
        s.ell((sg*212, 14, 420), (56, 40, 84), 5, R=rot('y', sg*-16), mir=False, sub=True)
        out.append((nm, trim(s, n, d), .19))
    return out


# ---------- 餓鬼 ----------
def gaki(d, h=2.5):
    n = 'gaki'; out = []
    s = Field((-150, -195, -4), (150, 135, 1005), h); E, C, L = s.ell, s.cap, s.loft
    E((0, -52, 893), (104, 114, 101), 10, mir=False); E((0, -90, 822), (84, 84, 70), 18, mir=False); E((0, -112, 768), (56, 62, 38), 16, mir=False)
    s.path([(0, -158, 880), (0, -172, 850), (0, -178, 822)], (10, 13, 17), 10); E((14, -168, 816), (13, 12, 10), 6)                          # 鼻
    s.path([(8, -158, 893), (40, -150, 900), (78, -118, 886)], (13, 15, 12), 10, mir=True); E((66, -112, 830), (22, 24, 14), 22)               # 眉・頬骨
    E((46, -160, 862), (31, 24, 21), 8, sub=True); E((46, -128, 860), (22, 20, 18), 4)
    s.path([(38, -146, 766), (18, -164, 783), (0, -168, 787), (-18, -164, 783), (-38, -146, 766)], 9, 6); s.path([(34, -140, 758), (0, -158, 752), (-34, -140, 758)], 9, 6)
    E((0, -168, 769), (32, 16, 9), 5, mir=False, sub=True)
    E((112, -24, 842), (13, 25, 34), 5, R=rot('z', -24)); E((120, -34, 844), (8, 15, 22), 4, R=rot('z', -24), sub=True); C((102, -34, 806), (106, -30, 830), 9, 10, 4)      # 耳
    C((0, -38, 800), (0, 14, 700), 50, 48, 14); s.path([(34, -76, 775), (12, -52, 712)], (9, 8), 8, mir=True)
    # 胴：浮いた肋と、膨れた腹
    L([(0, 18, 440, 112, 98), (0, 16, 520, 104, 92), (0, 20, 600, 100, 86), (0, 26, 680, 112, 76), (0, 28, 730, 74, 52)], 10); E((0, -44, 520), (92, 84, 82), 22, mir=False); E((0, -127, 480), (7, 7, 5), 4, mir=False, sub=True)
    for i in range(5): z = 668-i*21; s.path([(16, -46+i*3, z-16), (56, -48+i*3, z-6), (92, -18, z+6), (102, 30, z+14)], (4, 6, 6, 5), 5, mir=True)
    # 襤褸
    L([(0, 18, 652, 122, 104), (0, 18, 700, 134, 98), (0, 22, 735, 118, 82), (0, 34, 764, 78, 54)], 6, jag=60, fold=15, nf=6, seed=3); E((0, -6, 770), (62, 66, 44), 10, mir=False, sub=True); C((0, -40, 790), (0, 14, 700), 47, 46, 10)
    o_ = s.f.copy(); s.f[:] = 30.      # 肩から腹へ斜めに掛かる布：体を少し太らせた皮を、斜めに切り取る
    L([(0, 14, 440, 120, 106), (0, 8, 520, 113, 106), (0, 12, 600, 109, 96), (0, 20, 690, 121, 84)], 6, fold=9, nf=8, seed=8); E((0, -44, 520), (99, 92, 89), 22, mir=False)
    X_, Y_, Z_ = np.meshgrid(*[s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)], indexing='ij', sparse=True); e_ = np.where(Y_ < 20, np.maximum(np.minimum(np.hypot(X_+4, (Z_-520)*.8)-70, 0)*-1, (Z_-(566+.95*X_))*.72), (Z_-(700-.9*np.maximum(X_-10, 0)))*.7)+6*np.sin(X_*.13)+4*np.sin(X_*.31+Z_*.07); c_ = np.maximum(s.f, e_).astype(np.float32); q_ = np.maximum(4-np.abs(o_-c_), 0)/4; s.f = np.minimum(o_, c_)-q_*q_
    L([(0, 0, 212, 130, 98), (0, 2, 300, 134, 98), (0, 2, 380, 122, 98), (0, 0, 455, 114, 106)], 4, jag=92, fold=11, nf=9, seed=4); s.ell((0, 0, 235), (112, 80, 75), 5, mir=False, sub=True)
    for z in (430, 452): s.path([(118*np.cos(t), -2+110*np.sin(t), z+9*np.sin(t+z)) for t in np.linspace(0, 2*np.pi, 34)], 7, 3)
    for x, z in ((-66, 330), (-98, 356)): s.path([(-62, -112, 436), (x*.9, -108, 390), (x, -98, z)], (8, 7, 5), 4)
    # 脚
    s.path([(76, -4, 330), (86, -16, 236)], (34, 25), 8, mir=True); E((87, -28, 232), (22, 18, 24), 8); s.path([(86, -14, 230), (86, 12, 165), (84, 20, 95), (82, 20, 52)], (24, 25, 17, 16), 8, mir=True); E((86, 28, 158), (19, 18, 38), 10)
    E((80, 30, 22), (18, 22, 22), 8); s.path([(82, 14, 40), (94, -28, 26), (106, -66, 14)], (18, 21, 14), 9, mir=True)
    for i, x in enumerate((82, 98, 112, 125, 136)): s.path([(96+(i-1)*5, -40, 18), (x, -84+i*5, 10), (x+1, -98+i*8, 7)], (11, 9, 6 if i else 8), 4, mir=True)
    out.append(('Body', trim(floor(s), n, d, ('front', 'side'), 3.), .68))
    for nm, sg in (('ArmL', 1), ('ArmR', -1)):
        s = Field((min(sg*85, sg*310), -75, 285), (max(sg*85, sg*310), 85, 730), 2.); p = lambda q, r, k=6: s.path([(sg*a, b, c) for a, b, c in q], r, k)
        s.ell((sg*124, 28, 688), (27, 30, 34), 8, mir=False); p([(122, 28, 690), (148, 34, 625), (182, 42, 548)], (26, 21, 18), 8); s.ell((sg*146, 26, 636), (18, 21, 40), 10, R=rot('y', sg*-24), mir=False); s.ell((sg*188, 48, 545), (17, 19, 20), 6, mir=False)
        p([(184, 42, 548), (222, 18, 492), (252, -10, 432)], (18, 18, 12), 8); s.ell((sg*207, 30, 518), (17, 19, 34), 9, R=rot('y', sg*-36), mir=False)
        p([(252, -10, 434), (262, -24, 400), (264, -28, 384)], (14, 19, 19), 8)
        for i, (y, l) in enumerate(((-52, 3), (-37, 10), (-22, 8), (-8, 0))): p([(262, -24, 398), (274-i, y, 366), (280-i, y-3, 338-l), (270-i, y-5, 314-l)], (12, 9.5, 8, 5), 3)
        p([(254, -40, 402), (240, -54, 376), (234, -56, 350)], (12, 9, 6), 4); out.append((nm, trim(s, n, d), .13))
    s = Field((70, -20, 325), (215, 130, 465), 2.); c = A([140., 55, 395]); R = A([[.72, .58, -.38], [-.6, .79, .07], [.34, .18, .92]]); s.ell(c, (60, 60, 60), 1, mir=False); ax = A([.74, -.52, .42]); ax /= np.linalg.norm(ax)
    g = np.meshgrid(*[s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)], indexing='ij'); q = sum((g[i]-c[i])*ax[i] for i in range(3)); r = np.sqrt(sum((g[i]-c[i])**2 for i in range(3))); s.f = np.maximum(np.maximum(s.f, 52-r), q-14-5*np.sin(g[2]*.12)).astype(np.float32)
    out.append(('Bowl', s, .06)); return out


# ---------- 唐傘：傘は骨ごとに開く ----------
def karakasa(d, h=2.):
    n = 'karakasa'; out = []; g = np.random.default_rng(5)
    N, M_ = 96, 11; zs = np.r_[np.linspace(968, 402, M_)]; rr = pchip([402, 500, 600, 700, 800, 900, 968], [198, 168, 135, 108, 78, 46, 24]); cy = pchip([402, 600, 800, 968], [10, 2, 2, -8]); th = np.arange(N)*2*np.pi/N; V = []; jag = np.interp(np.arange(N), np.arange(0, N+1, 2), np.r_[g.uniform(-10, 16, N//2), 0]); rib = np.cos(th*24)
    for o in (0, 1):
        for i, z in enumerate(zs):
            u = i/(M_-1); R = rr(z)+rib*(1.5+4.5*u)-o*(5+2*u); zz = z+(jag*(u > .97)); V.append(np.stack([R*np.sin(th), cy(z)-R*np.cos(th), np.broadcast_to(zz, N)], 1))
    V = np.concatenate(V); F = []; q = lambda o, i, j: (o*M_+i)*N+j % N
    for i in range(M_-1):
        for j in range(N): a, b, c, e = q(0, i, j), q(0, i, j+1), q(0, i+1, j+1), q(0, i+1, j); F += [(a, c, b), (a, e, c)]; a, b, c, e = q(1, i, j), q(1, i, j+1), q(1, i+1, j+1), q(1, i+1, j); F += [(a, b, c), (a, c, e)]
    for j in range(N): a, b, c, e = q(0, M_-1, j), q(0, M_-1, j+1), q(1, M_-1, j+1), q(1, M_-1, j); F += [(a, c, b), (a, e, c)]; a, b, c, e = q(0, 0, j), q(0, 0, j+1), q(1, 0, j+1), q(1, 0, j); F += [(a, b, c), (a, c, e)]
    F = A(F, np.int32); F = F if vol(V, F) > 0 else F[:, ::-1]; out.append(('Shade', (V, F), None))
    sticks = [tube([(R_*np.sin(t), cy(z_)-R_*np.cos(t), z_) for z_, R_ in (((960, 26), (700, 109), (430, 192), (390, 204)) if .5 < t < 5.8 else ((640, 126), (570, 148), (430, 192), (390, 204)))], (4, 4.5, 5, 5), (4, 4, 4.5, 4.5), (np.cos(t), np.sin(t), 0), 5, 9) for t in np.arange(12)*2*np.pi/12+.13]; out.append(('Ribs', join(sticks), None))
    s = Field((-66, -80, 910), (66, 60, 1030), h); s.path([(0, -10, 930), (0, -12, 1012)], (20, 21), 3); s.ell((0, -12, 1008), (24, 24, 14), 3, mir=False); s.loft([(0, -8, 928, 53, 52), (0, -10, 960, 40, 40), (0, -12, 992, 22, 22)], 3, jag=30, fold=7, nf=8, seed=2)
    for z in (985, 993): s.path([(25*np.cos(t), -12+25*np.sin(t), z) for t in np.linspace(0, 2*np.pi, 18)], 4, 2)
    out.append(('Cap', s, .07))
    # 芯棒と、腕を縛り付けた横木
    s = Field((-125, -40, 480), (125, 50, 960), h); s.cap((0, 6, 492), (0, -6, 950), 12, 11, 2, mir=False); s.path([(-112, 8, 728), (0, 2, 722), (112, 8, 728)], 9, 3); s.ell((0, 3, 722), (20, 20, 18), 5, mir=False)
    for q_ in range(4): s.path([(19*np.cos(t), 3+19*np.sin(t), 712+q_*7+5*np.cos(t+q_)) for t in np.linspace(0, 2*np.pi, 16)], 3.4, 2)
    out.append(('Shaft', s, .06))
    # まぶた：破れた紙の奥の肉
    s = Field((-95, -145, 600), (95, -60, 830), h); s.ell((0, -84, 706), (72, 38, 60), 5, mir=False)
    for q_, r in ((0, 7), (1, 6)):
        w, u = 46+q_*13, 38+q_*13; s.path([(w*np.cos(t), -112+q_*10+.004*(w*np.cos(t))**2, 706+u*np.sin(t)) for t in np.linspace(0, 2*np.pi, 28)], r, 3)
    s.path([(-88, -86, 698), (-56, -106, 700)], (4, 10), 5); s.path([(88, -86, 698), (56, -106, 700)], (4, 10), 5); s.path([(0, -100, 660), (0, -112, 622)], (14, 5), 6); s.path([(0, -84, 760), (0, -72, 806)], (13, 5), 6)
    s.ell((0, -100, 706), (40, 40, 38), 3, mir=False, sub=True); out.append(('Lid', s, .11)); s = Field((-45, -140, 660), (45, -50, 752), h); s.ell((0, -92, 706), (37, 37, 37), 1, mir=False); out.append(('Eye', s, .035))
    # 一本足と高下駄
    s = Field((-55.3, -125.4, -4.3), (55, 65, 620), h); C = s.cap; C((0, 8, 505), (0, 8, 400), 12, 13, 2); s.path([(0, 10, 400), (-2, 12, 262), (0, 14, 130), (0, 16, 92)], (14, 15, 14, 17), 5); s.ell((0, 26, 76), (20, 22, 20), 8, mir=False); s.ell((14, 14, 108), (9, 10, 10), 6)
    s.path([(0, 12, 84), (0, -34, 76), (0, -68, 66)], (19, 21, 14), 8)
    for i, x in enumerate((20, 5, -8, -19, -28)): s.path([(x*.7, -54, 68), (x, -82+i*5, 65), (x, -94+i*7, 62)], (10, 9 if i else 11, 6 if i else 8), 3)
    s.path([(-23, 0, 68), (-19, -34, 88), (3, -70, 80), (19, -34, 89), (24, 0, 68)], 4.5, 3)
    box = lambda x0, x1, y0, y1, z0, z1: s._put(lambda x, y, z: np.maximum(np.maximum(np.abs(x-(x0+x1)/2)-(x1-x0)/2, np.abs(y-(y0+y1)/2)-(y1-y0)/2), np.abs(z-(z0+z1)/2)-(z1-z0)/2), (x0, y0, z0), (x1, y1, z1), 1.5)
    box(-43, 43, -109, 53, 37, 58); box(-39, 39, -69, -47, 0, 40); box(-39, 39, 5, 28, 0, 40); out.append(('Leg', floor(s), .22))
    for nm, sg in (('ArmL', 1), ('ArmR', -1)):      # 骨と皮の腕
        s = Field((min(sg*80, sg*325), -100, 285), (max(sg*80, sg*325), 65, 745), h); p = lambda q, r, k=4: s.path([(sg*a, b, c) for a, b, c in q], r, k)
        p([(98, 8, 728), (122, 12, 700), (156, 22, 652), (196, 38, 596)], (17, 14, 11, 14), 6); s.ell((sg*199, 40, 592), (19, 20, 18), 6, mir=False)
        p([(196, 34, 588), (228, 8, 528), (262, -28, 466)], (10, 8, 9)); p([(206, 44, 588), (242, 16, 528), (270, -20, 466)], (10, 7, 9)); s.ell((sg*267, -25, 458), (17, 18, 14), 5, mir=False)
        for c, r in (((152, 20, 656), 16), ((216, 26, 560), 20), ((258, -18, 484), 18)):
            for e in (-5, 4): s.path([(sg*(c[0]+r*np.cos(t)), c[1]+r*np.sin(t), c[2]+e+sg*0+7*np.cos(t)) for t in np.linspace(0, 2*np.pi, 14)], 3.4, 2)
        p([(268, -28, 452), (278, -44, 418)], (15, 17))
        for i, (y, l) in enumerate(((-76, 8), (-60, 0), (-43, 4), (-27, 16))): p([(274, -40, 428), (290, y+6, 390), (302, y, 352+l*.5), (292, y-3, 318+l), (280, y-4, 302+l)], (9, 8.5, 6.5, 5.5, 2.5), 2)
        p([(266, -50, 428), (254, -68, 396), (250, -70, 356)], (8, 7, 3), 2); out.append((nm, s, .15))
    return out


def fur(s, g, amp=1.8):
    q = g.normal(size=tuple(s.n//2+1)).astype(np.float32); q = ndi.gaussian_filter(q, (1.5, 5.5, 2.2)); q = q/q.std(); z = [np.arange(k)/2 for k in s.n]; Z = s.lo[2]+s.h*np.arange(s.n[2]); y = s.lo[1]+s.h*np.arange(s.n[1])
    sh = (np.arange(s.n[2])[None]*.16)      # 下へ行くほど後ろへ流す
    G = np.meshgrid(*z, indexing='ij', sparse=True); w = np.clip((Z-55)/60, 0, 1)[None, None]*np.clip((y+395)/90, .12, 1)[None, :, None]; o = ndi.map_coordinates(q, np.broadcast_arrays(G[0], G[1]+sh[None], G[2]), order=1, mode='wrap'); s.f = (s.f+amp*w*np.maximum(o, -1.4)).astype(np.float32)


# ---------- 鎌鼬 ----------
def kamaitachi(d, h=2.5):
    n = 'kamaitachi'; out = []; g = np.random.default_rng(3); y_ = lambda u: u-500
    s = Field((-165, -480, -4), (165, 640, 610), h); E, C = s.ell, s.cap
    # 頭
    E((0, y_(150), 520), (76, 74, 62), 12, mir=False); s.path([(0, y_(125), 505), (0, y_(80), 486), (0, y_(52), 478)], (54, 32, 17), 14); E((0, y_(42), 480), (13, 12, 11), 4, mir=False); s.path([(0, y_(120), 462), (0, y_(66), 455)], (30, 13), 8); E((26, y_(88), 474), (20, 26, 16), 8)
    E((34, y_(96), 507), (15, 18, 11), 7, sub=True); E((50, y_(190), 562), (27, 15, 34), 7, R=rot('z', 20)); E((52, y_(181), 564), (17, 10, 24), 4, R=rot('z', 20), sub=True)
    # 首・胴・腰
    s.path([(0, y_(178), 510), (0, y_(235), 462), (0, y_(300), 392)], (72, 84, 104), 24); E((0, y_(320), 366), (112, 104, 116), 26, mir=False); E((0, y_(262), 330), (74, 60, 78), 24, mir=False); E((0, y_(420), 350), (98, 110, 100), 30, mir=False); E((0, y_(530), 358), (94, 110, 104), 30, mir=False); E((0, y_(650), 356), (100, 100, 100), 30, mir=False); E((0, y_(735), 318), (92, 76, 98), 30, mir=False)
    # 前脚
    E((84, y_(340), 300), (40, 62, 86), 18); s.path([(86, y_(365), 262), (84, y_(376), 180), (82, y_(356), 96), (82, y_(348), 44)], (46, 35, 26, 25), 12, mir=True); E((84, y_(330), 24), (31, 42, 24), 9)
    for i, x in enumerate((58, 75, 92, 109)): s.path([(x*.9+8, y_(318), 24), (x, y_(290-(i in (1, 2))*10), 16), (x, y_(276-(i in (1, 2))*12), 7)], (15, 13, 5), 4, mir=True)
    # 後脚
    E((78, y_(706), 262), (48, 78, 96), 20); s.path([(86, y_(690), 210), (88, y_(738), 146), (88, y_(776), 106)], (58, 36, 20), 12, mir=True); s.path([(88, y_(776), 108), (88, y_(752), 40)], (21, 23), 8, mir=True); E((90, y_(735), 22), (30, 44, 22), 9)
    for i, x in enumerate((64, 81, 98, 115)): s.path([(x*.9+8, y_(724), 22), (x, y_(700-(i in (1, 2))*8), 14), (x, y_(688-(i in (1, 2))*10), 6)], (14, 12, 5), 4, mir=True)
    # 毛並み：後ろへ流れる細かな凹凸。輪郭のほつれは三面図から
    s.f -= 5; trim(s, n, d, ('front',), 5., 9); trim(s, n, d, ('side',), 1., 2.5); fur(s, g)
    # 尾
    T = [(770, 330), (812, 262), (838, 190), (868, 120), (925, 72), (1000, 52), (1086, 24)]; s.path([(0, y_(u), z) for u, z in T], (56, 44, 36, 36, 35, 32, 6), 4)
    for i in range(110): q = g.uniform(.1, .97)*(len(T)-1); k = min(int(q), len(T)-2); u, z = A(T[k])*(1-q+k)+A(T[k+1])*(q-k); D = A(T[k+1])-A(T[k]); D = D/np.hypot(*D); a = g.uniform(0, 6.28); r = np.interp(q, range(7), (50, 45, 37, 34, 32, 28, 4)); o = A([r*np.sin(a), 0, 0])+np.cos(a)*r*A([0, D[1], -D[0]]); b = A([0, y_(u), z])+o*.9; L = g.uniform(24, 46); s.path([b, b+A([0, *D])*L*.6+o*.14, b+A([0, *D])*L+o*.10], (9, 7, 1.5), 9)
    for q in (1.3, 1.65, 2.0, 2.35, 4.2, 4.55, 4.9):      # 赤い紐
        k = int(q); u, z = A(T[k])*(1-q+k)+A(T[k+1])*(q-k); D = A(T[k+1])-A(T[k]); D = D/np.hypot(*D); r = np.interp(q, range(7), (56, 49, 41, 38, 36, 33, 6))+1; s.path([(r*np.cos(t), y_(u)+D[1]*r*np.sin(t)+D[0]*9*np.cos(t), z-D[0]*r*np.sin(t)+D[1]*9*np.cos(t)) for t in np.linspace(0, 2*np.pi, 20)], 4.5, 2)
    s.f = np.maximum(s.f, (-s.lo[2]-s.h*np.arange(s.n[2]))[None, None, :].astype(np.float32)); out.append(('Body', s, .92))
    for nm, sg in (('SickleL', 1), ('SickleR', -1)):      # 前脚の付け根に縛られた錆びた鎌
        q = lambda L: [(sg*a, y_(b), c) for a, b, c in L]; f = Field((min(sg*85, sg*175), y_(290), 190), (max(sg*85, sg*175), y_(390), 285), h)
        f.path(q([(100, 330, 268), (128, 337, 228), (138, 342, 205)]), (20, 19, 13), 4)
        for e in range(4): a, b, c = A([106., 331, 256])*(1-e/3)+A([132., 340, 216])*e/3; f.path([(sg*(a+21*np.cos(t)), y_(b)+22*np.sin(t), c+14*np.cos(t)) for t in np.linspace(0, 2*np.pi, 16)], 4.5, 2)
        out.append((nm.replace('Sickle', 'Bind'), f, .03)); out.append((nm, tube(q([(132, 340, 218), (160, 362, 172), (188, 398, 120), (206, 446, 78), (216, 506, 56)]), (15, 19, 18, 13, 1.5), (5, 4.5, 4, 3, .8), (sg*-.35, .6, .72), 8, 26), None))
    return out


BUILD = dict(katashiro=katashiro, gaki=gaki, karakasa=karakasa, kamaitachi=kamaitachi)


def main(n):
    d = None if n in FOX or n in LION else sheet(n); P = otomo_build(n) if n in OTOMO else fox_build() if n in FOX else lion_build(n) if n in LION else dog_build(n, d) if n in DOG else npc_build(n, d) if n in NPC else ch2_build(n, d) if n in CH2 else ch3_build(n, d) if n in CH3 else ch4_build(n, d) if n in CH4 else ch5_build(n, d) if n in CH5 else ch6_build(n, d) if n in CH6 else ch7_build(n, d) if n in CH7 else BUILD[n](d); o = {}; L = []
    for nm, s, w in P:
        v, f = s if isinstance(s, tuple) else clean(*s.mesh(.5), 60 if n == "kitsune" or n in LION else 300); o['v_'+nm], o['f_'+nm], o['w_'+nm] = v, f, -1. if w is None else w; L.append((v, f))
    np.savez(f'{os.environ["WORK"]}/mob_{n}_hi.npz', names=[p[0] for p in P], **o, **({'hands': dict(a=HANDS[n])} if n in HANDS else {})); v, f = join(L); W = 1300 if n in LION else 1150 if n in ('kamaitachi', 'shiro', 'kitsune', 'nekomata') else 660; q = []
    for vw in ('front', 'left', 'back'): im, _ = clay(v-[0, 80*(n == 'kamaitachi'), 0], f, vw, None, 1., (1080 if n == 'oboro' else 760) if n in CH5 or n in CH6 else (1300 if n == 'isonade' else 760) if n in CH7 else W if vw == 'left' or n not in ('kamaitachi', 'shiro', 'kitsune', 'nekomata', *LION) else 700, 1060 if n != 'kamaitachi' else 640); q.append(im)
    cv2.imwrite(f'{os.environ["WORK"]}/clay_{n}.jpg', np.hstack(q)); return n, [(p[0], len(o['f_'+p[0]])) for p in P]


if __name__ == '__main__':
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor(4) as e:
        for r in e.map(main, sys.argv[1:] or list(BUILD)): print(*r)
