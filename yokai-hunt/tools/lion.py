"""大獅子（正月の催しの討伐）。ユーザーの三面図 art/raw/shishi_sheet.jpg・部品 shishi_parts.jpg・完成画 shishi_front.jpg から起こす。
体（布・脚・尾・注連縄）は shishi、面と鬣は shishihead。絵が二枚になるので、mob_rig で一つに合わせる（shishihead は M_Extra）。
単位は三面図の px（2.6 倍に拡大した物）。右=+x は本人の左、前=-y、上=z。側面図の x は y+560"""
import os
import numpy as np
from scipy import ndimage as ndi
from scipy.interpolate import PchipInterpolator as PC
from scipy.spatial import cKDTree
import dog
from fox import sweep, join
A = np.array; st = dog.st; LR = (('L', 1), ('R', -1)); H = .002
LION = {k: dict(CX=427, SY=560, BX=352, H=H, tex=2048, tris=t, rough=.9) for k, t in (('shishi', 15000), ('shishihead', 12500))}
nz = lambda v: v/(np.linalg.norm(v, axis=-1, keepdims=True)+1e-9)
FF, HF = (152, -120), (150, 372)      # 足の付く所（x, y）


def flip(m): v, f = m; return v*[-1, 1, 1], f[:, ::-1]


def spline(P, n):
    P = A(P, float); u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P[:, :3], axis=0), axis=1))]; return PC(u/u[-1], P)(np.linspace(0, 1, n))


def val(s, p): return ndi.map_coordinates(s.f, ((A(p, float)-s.lo)/s.h).T, order=1, mode='nearest')


def grad(s, p, e=4.): p = np.atleast_2d(A(p, float)); return nz(np.stack([val(s, p+np.eye(3)[i]*e)-val(s, p-np.eye(3)[i]*e) for i in range(3)], 1))


# ================================================================ 体
OUT = A([(200, -318, 560, 298), (250, -322, 548, 296), (300, -326, 522, 288), (350, -326, 502, 274), (400, -324, 486, 258), (450, -314, 476, 248), (500, -296, 466, 241), (560, -258, 450, 228), (600, -226, 434, 212), (640, -180, 404, 184), (672, -134, 340, 146), (692, -90, 268, 98), (704, -40, 200, 46), (708, 20, 150, 6)], float)      # 高さ, 前, 後ろ, 半幅


def ring_at(z, th):
    y0, y1, w = (PC(OUT[:, 0], OUT[:, i])(z) for i in (1, 2, 3)); c, s = np.cos(th), np.sin(th); p = 2/2.5; return np.stack([w*np.sign(s)*np.abs(s)**p, (y0+y1)/2-(y1-y0)/2*np.sign(c)*np.abs(c)**p, z], -1)      # th=0 が前、90°が本人の左


def cloth(nt=128, nr=23):
    """大きな布を一枚、背からかけた形。裾へ行くほど襞が深く、縁はちぎれている"""
    r = np.random.default_rng(7); q = np.linspace(0, 2*np.pi, 2000); P = ring_at(np.full(2000, 380.), q); u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; th = np.interp(np.linspace(0, u[-1], nt+1)[:-1], u, q); L = u[-1]; s = np.linspace(0, 1, nt+1)[:-1]
    fr = np.exp(-((np.minimum(s, 1-s))/.045)**2); y = ring_at(np.full(nt, 300.), th)[:, 1]; x = ring_at(np.full(nt, 300.), th)[:, 0]
    hem = 262-62*fr+34*np.exp(-((y-FF[1])/85)**2)*(np.abs(x) > 200)-34*np.exp(-((y-120)/95)**2)*(np.abs(x) > 200)+22*np.exp(-((y-FF[1]-20)/60)**2)*(np.abs(x) < 220)*(y < -200)
    j = r.random(nt); hem = hem+22*np.sin(np.arange(nt)*np.pi)+np.where(j > .82, -34, np.where(j < .22, 26, 0))+r.uniform(-9, 9, nt)      # ちぎれ
    ph = r.uniform(0, 6.28, 6); fold = lambda z: st((640-z)/360)*(15*np.sin(2*np.pi*17*s+ph[0]+.6*np.sin(z*.012))+8*np.sin(2*np.pi*29*s+ph[1]-z*.006)+7*np.sin(2*np.pi*9*s+ph[2]+z*.01))+st((700-z)/120)*4*np.sin(2*np.pi*11*s+z*.03+ph[3])
    V = []; f = np.linspace(0, 1, nr)**.92
    for t in f:
        z = hem+(707-hem)*t; p = ring_at(z, th); c = ring_at(z, th+.02)-ring_at(z, th-.02); n = nz(np.stack([-c[:, 1], c[:, 0], 0*z], 1)); n *= np.sign((n*(p-[0, 90, 0])).sum(1))[:, None]; V.append(p+n*fold(z)[:, None])
    V = A(V); O = V.reshape(-1, 3); g = lambda i, j_: i*nt+j_ % nt; F = [t for i in range(nr-1) for j_ in range(nt) for t in ((g(i, j_), g(i, j_+1), g(i+1, j_+1)), (g(i, j_), g(i+1, j_+1), g(i+1, j_)))]; F = A(F)
    from sculpt import normals
    N = normals(O, F); F = F[:, ::-1] if (N[nt*7:nt*8]*(O[nt*7:nt*8]-[0, 90, 400])*[1, 1, 0]).sum() < 0 else F; N = normals(O, F); m = 9; I = (O-N*np.repeat(np.minimum(5+4.*np.arange(len(O)//nt+1), 17), nt)[:len(O), None])[:nt*m]; I[:nt] = O[:nt]; Fi = F[(F < nt*m).all(1)][:, ::-1]
    # 腹：裏地の上の縁から真ん中へ閉じる。下から見上げても、向こうが透けない
    R0 = I[-nt:]; Q = []; b = nt*m; mid = A([0, 90, R0[:, 2].mean()-26.])
    for k, w in enumerate((.18, .42, .70)): Q.append(R0*(1-w)+mid*w+[0, 0, -12*np.sin(np.pi*w)])
    I = np.r_[I, np.concatenate(Q), [mid]]; e = len(I)-1; up = Fi[-1]; T = []
    for k in range(3):
        for j_ in range(nt): a0, a1 = b+(k-1)*nt+j_, b+(k-1)*nt+(j_+1) % nt; c0, c1 = a0+nt, a1+nt; T += [(a0, a1, c1), (a0, c1, c0)]
    for j_ in range(nt): T.append((b+2*nt+j_, b+2*nt+(j_+1) % nt, e))
    T = A(T); nz_ = np.cross(I[T[:, 1]]-I[T[:, 0]], I[T[:, 2]]-I[T[:, 0]])[:, 2].sum(); T = T[:, ::-1] if nz_ > 0 else T; Fi = np.r_[Fi, T]      # 下を向く
    dip = np.concatenate([fold(hem+(707-hem)*t) for t in f]); return (O, F), (I, Fi), N, dip


def leg(hind):
    from sculpt import Field
    from mob_shape import clean
    s = Field((40, -30+(150 if hind else -330), 100 if 0 else 70), (275, 560 if hind else 60, 470), 4.)
    if hind: P = [(132, 282, 420, 44), (143, 300, 350, 66), (151, 350, 262, 66), (152, 398, 190, 56), (152, 400, 130, 50), (152, 392, 86, 47)]
    else: P = [(132, -105, 430, 46), (145, -112, 360, 66), (152, -116, 270, 66), (153, -114, 190, 60), (153, -112, 130, 54), (153, -114, 86, 50)]
    P = spline(P, 14)
    for a, b in zip(P[:-1], P[1:]): s.cap(a[:3], b[:3], a[3], b[3], 10, mir=False)
    f = s.mesh(.8); r = np.random.default_rng(3+hind); T = []
    for i, z in enumerate((292, 262, 232, 202, 174, 148, 124)):      # 毛の房。下へ流れて、足の甲にかぶさる
        q = A([np.interp(z, P[::-1, 2], P[::-1, k]) for k in (0, 1, 3)])
        for a in np.arange(11)*2*np.pi/11+i*.29+r.uniform(-.12, .12, 11):
            d = A([np.cos(a), np.sin(a), 0]); L = r.uniform(58, 86)*(1.12 if d[1] > .3 else 1); o = A([q[0], q[1], z])+d*(q[2]-9); T.append(sweep([o+[0, 0, 22], o+d*13-[0, 0, L*.34], o+d*20-[0, 0, L*.72], o+d*(23+r.uniform(-8, 14))-[r.uniform(-7, 7), 0, L]], [10, 17, 10, .8], 3))
    return f, join(T)


def paw(hind):
    from sculpt import Field
    x0, y0 = (152, 392) if hind else (153, -114); s = Field((x0-120, y0-190, -4), (x0+120, y0+90, 130), 3.); k = .92 if hind else 1.; G = []
    s.ell((x0, y0-22, 46), (72*k, 78*k, 44), 12, mir=False); s.cap((x0, y0-6, 92), (x0, y0-40, 60), 48*k, 56*k, 16, mir=False)
    for i, o in enumerate((-66, -24, 22, 64)):      # 四本の指。節で一度盛り上がり、爪へ下りる
        c = (1-abs(i-1.5)*.1)*k; q = [(x0+o*.62*k, y0-42, 66), (x0+o*.88*k, y0-84*c, 58), (x0+o*k, y0-118*c, 34), (x0+o*1.05*k, y0-140*c, 23)]
        for a, b, ra, rb in zip(q[:-1], q[1:], (27, 28, 25), (28, 25, 18)): s.cap(a, b, ra*k, rb*k, 7, mir=False)
        t = A(q[-1]); G.append(sweep([t+A(v) for v in ((0, 14, 5), (0, -6, 6), (o*.02, -26, 1), (o*.04, -44, -12), (o*.05, -52, -22))], [14, 15, 12, 6.5, .8], 9))
    s.cap((x0-62*k, y0-30, 66), (x0-86*k, y0-62, 52), 20*k, 16*k, 8, mir=False); t = A([x0-88*k, y0-66, 50.]); G.append(sweep([t+[5, 9, 3], t+[-2, -8, 0], t+[-7, -24, -12], t+[-9, -33, -24]], [10, 10, 6, .8], 8))
    s.f = np.maximum(s.f, (1.-s.lo[2]-s.h*np.arange(s.n[2]))[None, None, :].astype(np.float32)); return s.mesh(.7), join(G)


ROPE = [(0, -356, 448), (62, -350, 462), (116, -316, 504), (158, -246, 560), (176, -168, 610), (150, -104, 662), (84, -66, 704), (0, -52, 722)]
BELL = [((0, -372, 372), 38), ((96, -346, 402), 31), ((-96, -346, 402), 31)]


def rope_curve(n=161): P = A(ROPE, float); return spline(np.r_[P, (P*[-1, 1, 1])[-2::-1]], n)


def collar():
    C = rope_curve(); T = nz(np.gradient(C, axis=0)); ax = A([0, -200, 580.]); out = nz(np.cross(T, C-ax)); u = np.cross(out, T); L = []
    for k in range(3): a = np.linspace(0, 1, len(C))*2*np.pi*20/3+k*2*np.pi/3; L.append(sweep((C+(out*np.cos(a)[:, None]+u*np.sin(a)[:, None])*15)[::3], 19, 7))
    B = []
    for c, r in BELL:
        c = A(c, float); q = np.linspace(-1, 1, 11); B.append(sweep([c+[0, .001*i, r*v] for i, v in enumerate(q)], [r*max(.05, np.sqrt(1-v*v)) for v in q], 16)); B.append(sweep([c+[0, 0, r*v] for v in (-.10, -.07, .07, .10)], [r*.97, r*1.1, r*1.1, r*.97], 16)); a = np.linspace(0, 2*np.pi, 11); B.append(sweep([c+[0, 11*np.sin(t), r*1.18+11*np.cos(t)] for t in a], 4.5, 5))
    return join(L), join(B)


TAILB = [(0, 420, 592, 60), (0, 470, 588, 56), (0, 512, 600, 52), (0, 536, 628, 46)]
TAIL = ([(0, 505, 590, 48), (0, 516, 640, 66), (0, 494, 706, 62), (0, 474, 768, 46), (0, 486, 826, 34), (0, 500, 872, 17), (0, 488, 916, 2)], [(0, 530, 640, 50), (0, 550, 700, 38), (0, 540, 750, 22), (0, 556, 796, 2)], [(0, 480, 690, 50), (0, 438, 736, 30), (0, 420, 772, 15), (0, 396, 800, 2)],
        [(0, 540, 610, 40), (0, 570, 646, 24), (0, 584, 690, 2)], [(0, 470, 760, 40), (0, 444, 810, 22), (0, 452, 850, 2)], *[[(g*20, 505, 630, 48), (g*50, 500, 690, 34), (g*72, 505, 736, 17), (g*96, 500, 760, 2)] for g in (1, -1)], *[[(g*18, 490, 720, 44), (g*46, 486, 790, 22), (g*52, 498, 842, 2)] for g in (1, -1)])


def body():
    from sculpt import Field
    o = []; (cl, li, N, dip) = cloth(); o += [('Cloth', cl, None), ('Lining', li, None)]; np.savez(f'{os.environ["WORK"]}/lion_cloth.npz', V=cl[0], F=cl[1], N=N, dip=dip)
    for h, k in ((0, 'F'), (1, 'H')):
        f, t = leg(h); p, c = paw(h)
        for m, w, q in ((f, .035, 'Leg'), (t, None, 'Fur'), (p, .10 if not h else .08, 'Paw'), (c, None, 'Claw')): o += [(q+k+'L', m, w), (q+k+'R', flip(m), w)]
    r, b = collar(); o += [('Rope', r, None), ('Bells', b, None)]
    P = spline([(0, -262, 668, 128), (0, -200, 640, 142), (0, -120, 600, 160), (0, -40, 560, 170)], 9); o.append(('Neck', sweep(P[:, :3], P[:, 3], 26), None))
    s = Field((-140, 370, 540), (140, 620, 930), 4.); [s.cap(a[:3], b[:3], a[3], b[3], 6, mir=False) for a, b in zip(TAILB[:-1], TAILB[1:])]; v, f = s.mesh(.6); o.append(('TailBase', (v*[.8, 1, 1], f), .025))
    s = Field((-140, 370, 520), (140, 620, 930), 3.5)
    for q in TAIL:
        q = spline(q, 12); [s.cap(a[:3], b[:3], a[3], b[3], 2.5, mir=False) for a, b in zip(q[:-1], q[1:])]
    v, f = s.mesh(.4); o.append(('Tail', (v*[.82, 1, 1], f), .11)); return o


# ================================================================ 面と鬣
HINGE = (0, -262, 632)      # 顎の軸
LIPU = [(0, -508, 660), (36, -504, 654), (58, -487, 660), (80, -456, 678), (102, -414, 692), (124, -364, 692), (142, -322, 674), (152, -292, 642)]      # 上唇の縁：牙の上でめくれる
LIPD = [(0, -494, 549), (40, -489, 546), (72, -466, 542), (98, -428, 552), (122, -376, 574), (142, -326, 604), (152, -288, 645)]
EYE = ((80, -400, 732), 37)
def almond(u, w):      # 目の開き（内が負）。上は眉に押されてまっすぐ、外へ吊り上がる
    c, s_ = np.cos(np.radians(19)), np.sin(np.radians(19)); a, b = u*c+w*s_, w*c-u*s_; q = np.clip(1-(a/np.where(a > 0, 54, 41))**2, -1, 1); return np.maximum(b-(15*q-1), (-29*q+1)-b)


def mask():
    """面：赤い漆の彫り物。眉間に寄せた皺、吊り上がった目、張り出した鼻、牙の上でめくれた唇"""
    from sculpt import Field
    s = Field((-215, -560, 560), (215, -215, 890), 2.4); Z = [(622, -462, 148), (650, -470, 157), (690, -462, 160), (725, -424, 134), (760, -420, 134), (795, -420, 132), (822, -414, 118), (845, -404, 92), (860, -372, 54)]
    s.loft([(0, (y-226)/2-6, z, w, (-226-y)/2) for z, y, w in Z], 6, mir=False, p=2.05)
    s.ell((0, -428, 668), (104, 84, 34), 16)      # 鼻づらの張り
    s.ell((0, -330, 600), (128, 160, 74), 10, sub=True); s.cap((0, -340, 575), (0, -600, 560), 118, 112, 8, sub=True)      # 口の中
    P = spline(LIPU, 34); s.path(P, 15, 7, mir=True)
    X, Y, Q = [s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)]; PP = P[np.argsort(P[:, 1])]; s.f = np.maximum(s.f, (np.interp(Y, PP[:, 1], PP[:, 2])[None, :, None]-9-Q[None, None, :]).astype(np.float32)); s.path(P, np.interp(np.arange(34), [0, 8, 20, 33], [13, 12, 14, 12]), 5, mir=True)
    # 鼻：付け根が深くへこみ、玉と小鼻が前へ張る
    s.cap((0, -432, 748), (0, -474, 712), 20, 26, 12); s.ell((0, -497, 698), (34, 32, 30), 7); s.ell((48, -476, 693), (32, 36, 27), 6); s.path(spline([(20, -508, 672), (44, -508, 666), (68, -486, 676), (74, -462, 692)], 9), 7, 6, mir=True)
    s.path([(28, -522, 680), (38, -520, 683), (48, -512, 686)], [6, 9, 6], 4, mir=False) if 0 else None
    for g in (1, -1): s.path([(g*26, -524, 676), (g*37, -520, 681), (g*49, -508, 682)], [5, 9, 6], 4); s._put(lambda x, y, z, g=g: np.sqrt((x-g*38)**2+((y+516)*.8)**2+((z-680)*1.35)**2)-14, (g*38-14, -536, 668), (g*38+14, -498, 692), 5, True)
    # 頬：小鼻から目の下を通って張り出す帯と、口の端の大きな玉
    s.path(spline([(72, -466, 694), (92, -444, 686), (112, -412, 692), (134, -366, 706), (148, -322, 704)], 16), np.interp(np.arange(16), [0, 5, 11, 15], [12, 14, 23, 18]), 9, mir=True); s.ell((144, -330, 696), (30, 48, 34), 12)
    # 目の上の肉：眉の台。内へ下がって、目にかぶさる
    s.path(spline([(20, -432, 756), (44, -430, 762), (70, -412, 772), (96, -384, 782), (118, -346, 792)], 13), np.interp(np.arange(13), [0, 4, 12], [15, 19, 14]), 9, mir=True)
    s.ell((17, -434, 782), (15, 20, 26), 7); s._put(lambda x, y, z: np.sqrt((x/1.)**2+((y+458)/1.6)**2+(np.maximum(np.abs(z-776)-20, 0))**2)-5, (-6, -470, 748), (6, -446, 802), 5, True)
    for z, w, y in ((748, 27, -444), (737, 24, -460)): s.path(spline([(0, y-14, z), (w*.6, y-9, z-2), (w, y+3, z-9)], 7), 5.5, 5, mir=True)      # 鼻の付け根の皺
    c, r = EYE; s.ell((c[0]+7, c[1]-10, c[2]-2), (r+12, r, r-3), 7, sub=True)
    for g in (1, -1):      # まぶた：目の玉を包む皮に、吊り目の形の口を開ける
        def lid(x, y, z, g=g): d = np.sqrt((x-g*c[0])**2+(y-c[1])**2+(z-c[2])**2); return np.maximum(np.maximum(d-r-7.5, r-3-d), np.maximum(-almond(g*x-c[0], z-c[2])*1., np.maximum(y-c[1]-18, (g*x-c[0]-20)*.8)))
        s._put(lid, (g*c[0]-r-8, c[1]-r-8, c[2]-r-8), (g*c[0]+r+8, c[1]+20, c[2]+r+8), 4)
    for P_, dz, o in ((spline([(p[0]*1.02+(5 if i > 1 else 0), p[1]-6, p[2]+23) for i, p in enumerate(LIPU[2:])], 24), 0, 1),):
        for a, b in zip(P_[:-1], P_[1:]): s.cap(a, b, 4.5, 4.5, 6, sub=True)
    s.path(spline([(50, -458, 700), (76, -450, 693), (102, -426, 702), (121, -392, 720)], 11), 4.5, 5, mir=True)      # 目の下のたるみ
    s.path(spline([(118, -384, 744), (130, -352, 742), (138, -320, 734)], 7), 5.5, 7, mir=True); s.path(spline([(122, -378, 760), (134, -346, 764), (140, -316, 762)], 7), 5, 7, mir=True)      # 目尻の皺
    for i, (z, w, d) in enumerate(((806, 50, 16), (824, 58, 16), (841, 50, 13))):      # 額の皺：中央で下がる
        s.path(spline([(0, -436+i*11, z-d*.6), (26, -433+i*11, z-d*.1), (w, -414+i*12, z+d*.35)], 9), 8, 8, mir=True)
    return s


def jaw():
    from sculpt import Field
    s = Field((-190, -540, 470), (190, -225, 690), 2.4); Z = [(510, -462, 62, -400), (524, -478, 88, -350), (545, -484, 106, -300), (570, -476, 122, -262), (600, -452, 138, -244), (640, -390, 148, -236)]
    s.loft([(0, (y+b)/2, z, w, (b-y)/2) for z, y, w, b in Z], 6, mir=False, p=2.3)
    X, Y, Q = [s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)]; P = spline(LIPD, 60); o = np.argsort(P[:, 1]); s.f = np.maximum(s.f, (Q[None, None, :]-np.interp(Y, P[o, 1], P[o, 2])[None, :, None]-2).astype(np.float32))      # 上の縁
    s.ell((0, -352, 606), (114, 140, 60), 8, sub=True); s.cap((0, -340, 640), (0, -250, 640), 118, 124, 6, sub=True)
    s.path(P, np.interp(np.arange(60), [0, 24, 59], [14, 12, 12]), 6, mir=True); s.path(spline([(0, -496, 526), (34, -492, 531), (62, -474, 526), (92, -438, 534), (120, -384, 556), (138, -328, 588)], 24), 11, 7, mir=True); s.ell((0, -478, 514), (52, 27, 14), 9)
    P_ = spline([(0, -512, 541), (40, -506, 541), (74, -480, 536), (104, -434, 545), (134, -376, 566), (155, -326, 594)], 24)
    for a, b in zip(P_[:-1], P_[1:]): s.cap(a, b, 4.5, 4.5, 6, sub=True)
    s.path(spline([(112, -402, 536), (132, -350, 562), (142, -300, 596)], 9), 8, 9, mir=True); return s


def blob(c, r, up=1., n=9, m=6, yaw=0., tip=0.):
    """角の丸い四角い歯"""
    a = np.arange(n)*2*np.pi/n+np.pi/n; V = []; e = lambda v: np.sign(v)*np.abs(v)**.55; t = np.linspace(-np.pi/2, np.pi/2, m); cy, sy = np.cos(yaw), np.sin(yaw)
    for q in t: k = max(np.cos(q), .02)**.4; V += [(r[0]*e(np.cos(b))*k, r[1]*e(np.sin(b))*k, r[2]*np.sin(q)*up) for b in a]
    V = A(V); V = np.c_[V[:, 0]*cy-V[:, 1]*sy, V[:, 0]*sy+V[:, 1]*cy, V[:, 2]]+A(c, float); F = [(i*n+j, i*n+(j+1) % n, (i+1)*n+(j+1) % n) for i in range(m-1) for j in range(n)]+[(i*n+j, (i+1)*n+(j+1) % n, (i+1)*n+j) for i in range(m-1) for j in range(n)]+[(0, j+1, j) for j in range(1, n-1)]+[((m-1)*n, (m-1)*n+j, (m-1)*n+j+1) for j in range(1, n-1)]
    return V, A(F) if up > 0 else A(F)[:, ::-1]


def teeth():
    U, D = [], []
    for g in (1, -1):
        C = spline([(0, -488, 0), (44, -482, 0), (74, -460, 0), (98, -422, 0), (118, -374, 0), (134, -324, 0), (140, -296, 0)], 200); u = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]
        zU = lambda y: np.interp(y, [p[1] for p in LIPU], [p[2] for p in LIPU]); zD = lambda y: np.interp(y, [p[1] for p in LIPD], [p[2] for p in LIPD])
        for d, L in ((U, ((15, 15, 19), (46, 14.5, 18), (118, 8.5, 17), (137, 9.5, 17), (157, 10, 16), (177, 9.5, 15), (196, 8, 13))), (D, ((12, 11.5, 18), (36, 11, 17), (98, 8, 13), (117, 9, 14), (137, 9.5, 14), (157, 9, 13), (177, 8, 11)))):
            for a, w, h in L:
                p = A([np.interp(a, u, C[:, i]) for i in (0, 1)]); q = A([np.interp(a+2, u, C[:, i]) for i in (0, 1)])-p; k = 1 if d is U else .955; d.append(blob((g*p[0]*k, p[1]*k-(14 if d is D else 0)*0, zU(p[1])-10-h*1.0 if d is U else zD(p[1])+9+h*.98), (w, 9.5, h*.78), 1., 8, 5, np.arctan2(q[1], g*q[0]) if g > 0 else np.arctan2(-q[1], -q[0]*-1) if 0 else np.arctan2(q[1]*g, q[0])))
        for d, x, y, z0, L, r, s_ in ((U, 86, -455, 674, 92, 17, -1), (D, 63, -474, 545, 74, 15.5, 1)):      # 牙
            d.append(sweep([(g*x, y, z0), (g*(x+3), y-6, z0+s_*L*.35), (g*(x+2), y-8, z0+s_*L*.7), (g*(x-3), y-4, z0+s_*L)], [r, r*.96, r*.62, .8], 10))
    return join(U), join(D)


def spiral(c, n, r0, r1, turns, a0, rt, m, sg):
    """渦巻きの眉。面に沿って巻く管"""
    n = nz(A(n, float)); e = nz(np.cross([0, 0, 1.], n)); w = np.cross(n, e); t = np.linspace(0, 1, m); r = r0+(r1-r0)*t; a = a0+sg*turns*2*np.pi*t; return sweep(A(c)+(e*(r*np.cos(a))[:, None]+w*(r*np.sin(a))[:, None])+n*(np.linspace(0, 9, m))[:, None], np.linspace(rt, rt*.8, m), 6)


def brows(on, m):
    """金の渦眉。太い雲の帯に、大きさの違う渦が四つ。目の上端にかぶさる"""
    from sculpt import Field
    s = Field((10, -520, 715), (165, -290, 845), 1.5); SP = ((43, 764, 23, 1), (77, 784, 21.5, 1), (108, 796, 20.5, 1), (127, 806, 18, 1)); C, N = [], []
    for x, z, R, _ in SP: p = on(x, z, 0); n = nz(grad(m, p+[0, 5, 0], 9.)[0]*[1, 1, .3]+[0, -.35, -.12]); C.append(p+n*10); N.append(n)
    B = spline([on(27, 751, 3), on(48, 748, 6), on(74, 763, 6), on(100, 777, 5), on(121, 787, 4), on(127, 802, 2)], 26); s.path(B, np.interp(np.arange(26), [0, 6, 18, 25], [7, 13, 13, 8]), 6)
    B2 = B+[0, -7, -5]; s.path(B2[2:-3], 5, 3)
    for (x, z, R, sg), c, n in zip(SP, C, N):
        e = nz(np.cross([0, 0, 1.], n)); w = np.cross(n, e); s.ell(c-n*3, (R, R, 12), 6, R=np.stack([e, w, n], 1), mir=False); t = np.linspace(0, 1, 40); a = np.radians(250)-t*2*np.pi*1.7; r = (R*.86)*(1-t)**.85+1.5; s.path(c+(e*(r*np.cos(a))[:, None]+w*(r*np.sin(a))[:, None])+n*(3+8*t)[:, None], np.interp(t, [0, 1], [R*.22, R*.17]), 1.2)
    np.savez(f'{os.environ["WORK"]}/lion_b.npz', f=s.f, lo=s.lo, h=s.h); v, f = s.mesh(.35); return join([(v, f), flip((v, f))])


def deco(s):
    """眼・眉・角・耳・鋲"""
    E_, B, C = [], [], []; c, r = EYE
    def on(x, z, off): p = A([(x, y, z) for y in np.arange(-560, -300, 2.)]); f = val(s, p); i = np.flatnonzero(f < 0); return p[i[0]]+[0, -off, 0] if len(i) else p[-1]
    for g in (1, -1):
        q = np.linspace(-1, 1, 11); E_.append(sweep([A([g*c[0], c[1]+r*v, c[2]]) for v in q], [r*max(.04, np.sqrt(1-v*v)) for v in q], 18))
        q = [(0, 24), (.12, 24), (.16, 19), (.34, 19), (.38, 14), (.42, 13), (.46, 9), (.62, 8), (.68, 1)]; C.append(sweep([(g*(146+a*40), -262, 632+.001*a) for a, _ in q], [b for _, b in q], 20))
    h = spline([(0, -384, 838, 33), (0, -396, 868, 30), (0, -412, 900, 23), (0, -426, 935, 14), (0, -434, 966, 5), (0, -436, 976, .8)], 16); C.append(sweep(h[:, :3], h[:, 3]*(1+.03*np.sin(np.arange(16)*2.1)), 16))
    return join(E_), brows(on, s), join(C)


EARB = (124, -276, 818)


EARC = [(116, -286, 806), (158, -300, 842), (200, -280, 848), (236, -238, 824), (264, -190, 812)]


def ear():
    """前へ伏せた、舟形の耳。外は黒、内は赤"""
    m = 15; n = 9; t = np.linspace(0, 1, m); C = spline(EARC, m); w = np.interp(t, (0, .2, .45, .7, .9, 1), (20, 34, 35, 24, 10, 1)); V = []
    for k in (0, 5.):      # 外と内
        for i in range(m):
            a = np.linspace(-1, 1, n); V += [(C[i, 0]+w[i]*b*.25, C[i, 1]+w[i]*b*(.95), C[i, 2]+w[i]*(.62-1.05*b*b)-k*min(1, w[i]/12)) for b in a]
    V = A(V); g = lambda k, i, j: (k*m+i)*n+j; F = []
    for i in range(m-1):
        for j in range(n-1): F += [(g(0, i, j), g(0, i+1, j), g(0, i+1, j+1)), (g(0, i, j), g(0, i+1, j+1), g(0, i, j+1)), (g(1, i, j), g(1, i+1, j+1), g(1, i+1, j)), (g(1, i, j), g(1, i, j+1), g(1, i+1, j+1))]
        F += [(g(0, i, 0), g(1, i, 0), g(1, i+1, 0)), (g(0, i, 0), g(1, i+1, 0), g(0, i+1, 0)), (g(0, i, n-1), g(1, i+1, n-1), g(1, i, n-1)), (g(0, i, n-1), g(0, i+1, n-1), g(1, i+1, n-1))]
    return V, A(F)


def hair_field(big=True):
    from sculpt import Field
    s = Field((-330, -460, 330), (330, 330, 990), 6.); s.ell((0, -262, 752), (168, 118, 132), 20, mir=False); s.ell((0, -190, 740), (176, 130, 138), 24, mir=False); s.cap((0, -150, 720), (0, -50, 672), 142, 88, 30, mir=False); s.cap((158, -222, 720), (180, -196, 632), 46, 30, 24)
    return s


KK = []      # 房ごとの揺れやすさ
def mane():
    """縄のように撚った鬣。頭の後ろの塊に沿って流れ、裾で跳ねる。一房ずつ、重さで垂らして置く"""
    from sculpt import Field
    KK.clear(); s = hair_field(); b = Field((-330, -460, 330), (330, 330, 990), 6.); b.f = s.f.copy()
    for z in range(330, 720, 24): y0, y1, w = (float(PC(OUT[:, 0], OUT[:, i])(min(z, 700))) for i in (1, 2, 3)); b.ell((0, (y0+y1)/2, z), (w*1.02, (y1-y0)/2*1.02, 34), 12, mir=False)
    r = np.random.default_rng(11); L = []; P0 = []
    for i in range(27): a = np.radians(-104+208*i/26); P0.append((168*np.sin(a), -338+26*abs(np.sin(a)), 742+124*np.cos(a), 0))      # 生え際
    for k, (m, y, w) in enumerate(((23, -285, 100), (21, -225, 96), (17, -160, 88)), 1):
        for i in range(m): a = np.radians(-w+2*w*(i+.5*(k % 2))/(m-1)+r.uniform(-3, 3)); P0.append((160*np.sin(a), y, 742+140*np.cos(a), k))
    for g in (1, -1):
        for i in range(9): P0.append((g*(166+4*(i % 2)), -318+19*i, 690-20*(i % 3)-3*i, 4))      # 横に垂れる房
    for m, y, R, w in ((15, -112, 142, 112), (13, -72, 118, 125), (9, -40, 80, 140), (4, -22, 36, 150), (13, -150, 146, 100), (11, -92, 104, 118)):      # 後頭部。地肌が見えないように、丸みに沿って重ねる
        for i in range(m): a = np.radians(-w+2*w*(i+r.uniform(.3, .7))/m); P0.append((R*1.04*np.sin(a), y, 735+R*.92*np.cos(a), 5))
    for x, y, z, k in P0:
        p = A([x, y, z], float); n = grad(b, p)[0]; p = p-n*(val(b, [p])[0]+4); side = np.clip(x/170, -1, 1); d = nz(A([side*.5+r.normal(0, .10), .75-.45*abs(side)+r.uniform(-.1, .2), .30-abs(side)*.75])); ln = (r.uniform(300, 410)*(1.12 if k == 3 else 1) if k < 4 else r.uniform(200, 290) if k == 4 else r.uniform(190, 270))*(1-.22*abs(side)); m = 30; h = ln/m; Q = [p-d*8, p.copy()]; lay = r.uniform(3, 20)+(3-min(k, 3))*3
        for j in range(m):
            t = j/m; d = nz(d+A([side*.03, .05-.045*abs(side), -.10-.06*t])+r.normal(0, .03, 3)); p = p+d*h; v = val(b, [p])[0]; n = grad(b, p)[0]; lift_ = lay*min(1, j/5)+4
            if v < lift_: p = p+n*(lift_-v); d = nz(d-n*min(0, d@n))
            elif v > lift_+10: p = p-n*min(5, (v-lift_)*.25)*(t < .7)
            if t > .78: d = nz(d+A([side*.20, .10, .20]))      # 毛先が跳ねる
            Q.append(p.copy())
        Q = ndi.gaussian_filter1d(A(Q), 1.1, axis=0, mode='nearest'); q = spline(Q, 10)
        if np.min(np.linalg.norm(spline(Q, 40)[:, None]-(spline(EARC, 12)[3:]*[np.sign(x) or 1, 1, 1])[None], axis=2)) < 22: continue      # 耳にかぶる房は置かない
        L.append((q, np.interp(np.linspace(0, 1, 10), (0, .1, .7, .93, 1), (9, 11.5, 10, 7, 2.))*r.uniform(.88, 1.12)*(1.22 if k == 5 else 1))); KK.append(.30 if k == 5 else .62 if k == 3 else 1.)      # 後ろ頭の房は、鬣が舞っても頭に沿って残る
    return s, L


def shide(L):
    """紙垂：白い菱が、互い違いに下がる"""
    V, F = [], []
    ends = []
    for g in (1, -1):
        for x, y, z, n, ax in ((188, -286, 742, 5, (.98, -.2)), (214, -222, 726, 5, (1, 0)), (226, -150, 742, 4, (.95, .3))): ends.append((g*x, y, z, n, (g*ax[0], ax[1])))
    for x, y, z, n, ax in ends:
        o = nz(A([ax[0], ax[1], 0.])); e = np.cross([0, 0, 1.], o); p = A([x, y, z], float)+o*22; b0 = len(V)
        for i in range(n):
            s_ = 15+2.6*i; c = p+e*(8 if i % 2 else -8)+o*(9*i)-[0, 0, 0]; b = len(V)
            for t in (0, 2.6): V += [c+e*s_*x_+o*(t+u_)+[0, 0, s_*z_] for x_, z_, u_ in ((-.35, .95, 0), (1.05, .45, 0), (.35, -.95, 3), (-1.05, -.45, 3))]
            for f in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)): F += [(b+f[0], b+f[1], b+f[2]), (b+f[0], b+f[2], b+f[3])]
            p = p-[0, 0, s_*1.5]
    n_ = [e[3] for e in ends]; return A(V), A(F), np.r_[tuple(np.full(8*k, i) for i, k in enumerate(n_))], np.r_[tuple(np.repeat((np.arange(k)+.5)/k, 8) for k in n_)], A([[e[0], e[1]] for e in ends])


def slim(s): s.f = s.f+15.; return s.mesh(.8)      # 下地は房より奥へ
def head():
    M, J = mask(), jaw(); np.savez(f'{os.environ["WORK"]}/lion_f.npz', M=M.f, Ml=M.lo, J=J.f, Jl=J.lo, h=M.h); U, D = teeth(); E_, B, C = deco(M); e = ear(); s, L = mane(); q = np.linspace(-1, 1, 9)
    np.savez(f'{os.environ["WORK"]}/lion_mane.npz', P=A([spline(np.c_[p], 60) for p, _ in L])); sw = [sweep(p, w, 5) for p, w in L]; sh = shide(L); mt = [cKDTree(p).query(v)[1]/(len(p)-1.) for (p, _), (v, _) in zip(L, sw)]
    np.savez(f'{os.environ["WORK"]}/lion_mw.npz', V=np.concatenate([v for v, _ in sw]), t=np.concatenate([t_*k_ for t_, k_ in zip(mt, KK)]), x=np.concatenate([np.full(len(t_), p[0, 0]) for t_, (p, _) in zip(mt, L)]), SV=sh[0], St=.12+.62*sh[3], Sx=np.sign(sh[4][sh[2], 0])*200)
    th = sweep([(0, -292+v*66, 618+v*16) for v in q], [141*max(.06, np.sqrt(1-v*v)) for v in q], 16)
    th = (A(th[0])*[1, 1, .86]+[0, 0, 74], th[1]); look = [nz(A([-.16*g, -1, -.02])) for g in (1, -1)]; pu = lambda R, t: join([sweep([A([g*EYE[0][0], *EYE[0][1:]])+n*(EYE[1]+v*t) for v in np.linspace(-1, 1, 5)], [R*max(.06, np.sqrt(1-v*v*.98)) for v in np.linspace(-1, 1, 5)], 20) for g, n in zip((1, -1), look)])
    fl = sweep([(0, -318+v*150, 0) for v in q], [112*max(.06, np.sqrt(1-v*v)) for v in q], 14); fl = (A(fl[0])*[1, 1, .09]+[0, 0, 556], fl[1])
    return [('Pupil', pu(9.5, 3.4), None), ('Iris', pu(15., 1.8), None), ('Mask', M.mesh(.55), .44), ('Jaw', J.mesh(.55), .22), ('TeethU', U, None), ('TeethD', D, None), ('Eyes', E_, None), ('Brows', B, .20), ('Horn', C, None), ('EarL', e, None), ('EarR', flip(e), None), ('Floor', fl, None), ('Throat', th, None), ('Scalp', slim(s), .06), ('Mane', join(sw), None), ('Shide', sh[:2], None)]


def edge(q, a, b): return np.clip((q-a)/(b-a), 0, 1)


def noise(p, f, seed=0):
    """なめらかなむら（0..1）"""
    r = np.random.default_rng(seed); g = r.random((24, 24, 24)).astype(np.float32); return ndi.map_coordinates(g, (p*f+100).T, order=1, mode='grid-wrap')


def paint(nm, pos, nor):
    """絵の具：漆は窪みに墨、角に擦れ。ひびと剥げ。布は唐草ならぬ渦車。毛と縄は、撚りと流れを一本ずつ"""
    W = os.environ['WORK']; c = np.zeros((len(pos), 3), np.float32); is_ = lambda *a: np.isin(nm, a); like = lambda q: np.char.startswith(nm, q); A3 = lambda *q: A(q, np.float32); mix = lambda a, b, t: a*(1-t[:, None])+b*t[:, None]; fine = noise(pos, .11, 1)*.5+noise(pos, .31, 2)*.3+noise(pos, .05, 3)*.2
    def gold(k, lo=1.):
        p, n = pos[k], nor[k]; t = noise(p, .09, 5); u = .62+.38*np.clip(n[:, 2]*.6-n[:, 1]*.5+.25, 0, 1); q = mix(A3(34, 100, 160), A3(92, 180, 222), np.clip(u*1.1-.25+.35*(t-.5), 0, 1)); w = edge(noise(p, .16, 6)*.6+noise(p, .42, 7)*.4, .66, .80); c[k] = mix(q, A3(30, 78, 122), w*.6)*lo
    def rope(k, P, r, tw, a, b):      # P: (房, 点, 3)。撚りの筋
        m = P.shape[1]; Q = P.reshape(-1, 3); T = nz(np.gradient(P, axis=1)).reshape(-1, 3); ln = np.r_[tuple(np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))] for q in P)]; d, i = cKDTree(Q).query(pos[k], workers=1); v = pos[k]-Q[i]; t = T[i]; s = ln[i]+(v*t).sum(1); e = nz(np.cross(t, A([.13, .31, .94]))); f = np.cross(t, e); an = np.arctan2((v*f).sum(1), (v*e).sum(1)); g = np.sin(an*2-s*tw); h = np.sin(an*11-s*tw*5.5); id_ = np.random.default_rng(4).uniform(.82, 1.1, len(P))[i//m]
        c[k] = (mix(a, b, edge(g, -.95, .1))*(1+.10*h)[:, None])*id_[:, None]*(.86+.28*fine[k])[:, None]*(.80+.25*edge(s, 0, 60))[:, None]; return s, d
    if like('Paw').any():
        z = np.load(f'{W}/lion_cloth.npz'); V, N = z['V'], z['N']; r = np.random.default_rng(5); cand = r.permutation(len(V)); cand = cand[(V[cand, 2] < 712)]; C = []
        for i in cand:      # 渦車の紋を、布の上へほぼ等しい間で置く
            if not C or np.min(np.linalg.norm(V[C]-V[i], axis=1)) > 112: C.append(i)
        k = is_('Cloth'); p = pos[k]; d, i = cKDTree(V[C]).query(p, workers=1); i = A(C)[i]; n = N[i]; v = p-V[i]; e = nz(np.cross([0, 0, 1.], n)+1e-6); f = np.cross(n, e); x, y = (v*e).sum(1), (v*f).sum(1); R = np.hypot(x, y); a = np.arctan2(y, x)
        sp = np.cos(9*(a+R*.020-.25)); m = edge(sp, .30, .50)*edge(R, 10, 13)*edge(41+2.5*np.sin(a*5+i), R*0, R*0+1) if 0 else edge(sp, .28-.22*np.clip((R-20)/20, 0, 1), .52-.22*np.clip((R-20)/20, 0, 1))*edge(R, 9, 13)*edge(-R, -40, -36)
        we = .5+.5*np.sin(p[:, 2]*1.25)*np.sin((p[:, 0]+p[:, 1])*1.25); q = mix(A3(44, 62, 38), A3(70, 94, 58), np.clip(.30+.9*(fine[k]-.35)+.25*nor[k, 2], 0, 1))*(.93+.10*we)[:, None]; wear = noise(p, .07, 9); q = mix(q, A3(166, 190, 184)*(.84+.2*we)[:, None], m*np.clip(1.25-1.1*edge(wear, .55, .8), 0, 1)*.92)
        lo = edge(-p[:, 2], -372, -232)*edge(noise(p, .035, 12)*.55+fine[k]*.45, .36, .62); q = mix(q, A3(62, 92, 112)*(.7+.6*fine[k])[:, None], lo*.62); dd, ii = cKDTree(V).query(p, k=4, workers=1); w_ = 1/(dd+2); fo = (z['dip'][ii]*w_).sum(1)/w_.sum(1); q = q*np.clip(.92+fo*.017, .55, 1.14)[:, None]; c[k] = q      # 裾の泥と日焼け
        c[is_('Lining')] = A3(40, 54, 34)*(.75+.5*fine[is_('Lining')])[:, None]; k = is_('Neck'); c[k] = A3(38, 56, 32)*(.75+.5*fine[k])[:, None]
        for q in ('Leg', 'Fur'):
            k = like(q); p = pos[k]; s_ = np.sin(np.arctan2(p[:, 1]-np.where(p[:, 1] > 150, 385, -114), np.abs(p[:, 0])-152)*26+p[:, 2]*.045+4*noise(p, .04, 14)); b = np.clip(.42+.30*s_+.8*(fine[k]-.5)-.15*(p[:, 1] > np.where(p[:, 1] > 150, 420, -80)), 0, 1); c[k] = mix(A3(92, 116, 134), A3(196, 212, 220), b)*(.66+.34*edge(p[:, 2], 330, 190))[:, None]
        k = like('Paw'); p, n = pos[k], nor[k]; gx = np.where(p[:, 1] > 150, .92, 1.); u = (np.abs(p[:, 0])-152.5)/gx; gr = np.min([np.abs(u-o) for o in (-44, -1, 42)], 0); fr = edge(-(p[:, 1]-np.where(p[:, 1] > 150, 392, -114)), 52, 74); cr = np.exp(-(gr/5.)**2)*fr; vs = edge(np.abs(noise(p, .06, 15)-.5), .035, .008); q = mix(A3(26, 26, 116), A3(50, 64, 178), np.clip(.35+.5*n[:, 2]+.7*(fine[k]-.5), 0, 1)); q = mix(q, A3(24, 18, 58), np.clip(cr*.8+vs*.35+edge(-p[:, 2], -16, -2)*.6, 0, .9)); c[k] = q
        for i in range(3): m = like('Paw') & (np.abs(pos[:, 2]-(58-13*i)) < 2.2) & (nor[:, 2] > .2) & (np.abs(np.abs(u_ := (np.abs(pos[:, 0])-152.5))) < 80); c[m] *= .72
        gold(like('Claw')); k = like('Claw'); c[k] *= (.72+.28*edge(-pos[k, 1], np.where(pos[k, 1] > 150, -270, 236), np.where(pos[k, 1] > 150, -240, 268)))[:, None]
        k = is_('Rope'); C = rope_curve(); T = nz(np.gradient(C, axis=0)); d, i = cKDTree(C).query(pos[k], workers=1); v = pos[k]-C[i]; e = nz(np.cross(T[i], A([.1, .2, .97]))); f = np.cross(T[i], e); a = np.arctan2((v*f).sum(1), (v*e).sum(1)); st_ = np.sin(a*3+i*.62+3*noise(pos[k], .12, 16)); q = np.linalg.norm(v, axis=1); c[k] = mix(A3(70, 112, 142), A3(126, 176, 204), np.clip(.5+.35*st_+.7*(fine[k]-.5), 0, 1))*(.42+.58*edge(q, 19, 29))[:, None]
        k = is_('Bells'); gold(k); p = pos[k]; q = A([b for b, _ in BELL], float); d, i = cKDTree(q).query(p, workers=1); v = p-q[i]; rr = A([b for _, b in BELL])[i]; slit = (np.abs(v[:, 0]) < rr*.10) & (v[:, 2] < -rr*.12) & (v[:, 1] < 0) | (np.hypot(v[:, 0], v[:, 2]+rr*.30) < rr*.2) & (v[:, 1] < 0); q = c[k]; q[slit] = (14, 20, 30); q *= (1-.35*np.exp(-((v[:, 2]/rr-.16)/.05)**2)-.35*np.exp(-((v[:, 2]/rr+.16)/.05)**2))[:, None]; c[k] = q
        k = is_('TailBase'); c[k] = A3(54, 74, 46)*(.7+.6*fine[k])[:, None]; k = is_('Tail'); p = pos[k]; s_ = np.sin((p[:, 1]*.35+np.abs(p[:, 0])*.5)*.62+p[:, 2]*.05+7*noise(p, .018, 18)); b = np.clip(.62+.28*s_+.5*(fine[k]-.5), 0, 1)*edge(p[:, 2], 520, 690)*.45+np.clip(.62+.28*s_, 0, 1)*.55; c[k] = mix(A3(134, 150, 160), A3(226, 234, 238), b); return c
    z = np.load(f'{W}/lion_f.npz')
    for q, F_, lo in (('Mask', z['M'], z['Ml']), ('Jaw', z['J'], z['Jl'])):
        k = is_(q); p, n = pos[k], nor[k]; g = ((p-lo)/z['h']).T; cv = [ndi.map_coordinates(ndi.gaussian_laplace(F_, s_)*s_*s_, g, order=1, mode='nearest') for s_ in (2., 5.)]; dip = np.clip(-cv[0]*1.3-.12, 0, 1); wide = np.clip(-cv[1]*.45, 0, 1); hi = np.clip(cv[0]*.9-.35, 0, 1)
        t = np.clip(.38+.35*n[:, 2]-.18*n[:, 1]+.55*(fine[k]-.5), 0, 1); b = mix(A3(20, 18, 98), A3(32, 38, 160), t); b = mix(b, A3(84, 112, 216), hi*.5*np.clip(.4+n[:, 2]-.5*n[:, 1], 0, 1)); b = mix(b, A3(20, 12, 52), np.clip(.95*dip+.55*wide, 0, .92))
        r = np.random.default_rng(21); G = r.uniform((-200, -560, 480), (200, -200, 890), (300, 3)); w = p+14*np.stack([noise(p, .05, 30+i)-.5 for i in range(3)], 1); d, _ = cKDTree(G).query(w, k=2, workers=1); ed = d[:, 1]-d[:, 0]; zone = edge(noise(p, .013, 25), .50, .60); crk = edge(-ed, -2.6, -1.)*zone; chip = zone*edge(noise(p, .045, 26)*.7+noise(p, .15, 27)*.3, .66, .69); b = mix(b, A3(18, 14, 26), np.clip(crk*.9, 0, 1)); b = mix(b, A3(30, 30, 36)*(.8+.4*fine[k])[:, None], chip); rim = zone*edge(noise(p, .045, 26)*.7+noise(p, .15, 27)*.3, .635, .66)*(1-chip); b = mix(b, A3(96, 118, 204), rim*.5)
        U = A(LIPU if q == 'Mask' else LIPD, float); lz = np.interp(p[:, 1], U[:, 1], U[:, 2]); nd = lambda o, w_: (lambda v: -(n*v).sum(1)/(np.linalg.norm(v, axis=1)+1e-6))((p-A(o))*w_); ins = edge(nd([0, -345, 600], [1, 1, .6]), -.02, .22) if q == 'Mask' else edge(nd([0, -352, 560], [1, 1, .7]), -.02, .22)*edge(p[:, 2], 540, 552); ins = ins*edge(-np.abs(p[:, 0]), -148, -140); c[k] = mix(b, A3(18, 14, 34)*(.7+.6*fine[k])[:, None], ins)
        if q == 'Mask': m = np.hypot((np.abs(p[:, 0])-36)/14, (p[:, 2]-680)/8) < 1; m &= p[:, 1] < -492; q_ = c[k]; q_[m] = q_[m]*.45; c[k] = q_
    c[is_('Pupil')] = A3(8, 8, 10); k = is_('Iris'); c[k] = A3(22, 62, 98)*(.75+.5*fine[k])[:, None]
    k = is_('Eyes'); g = np.where(pos[k, 0] > 0, 1, -1); q, r = EYE; v = pos[k]-np.stack([g*q[0], 0*g+q[1], 0*g+q[2]], 1); look = nz(np.stack([-.16*g, 0*g-1., 0*g-.02], 1)); an = np.degrees(np.arccos(np.clip((nz(v)*look).sum(1), -1, 1))); b = mix(A3(120, 206, 238), A3(40, 112, 170), edge(an, 30, 78)); b = mix(b, A3(30, 74, 116), edge(-an, -36, -24)*.6); b = np.where((np.hypot(an-7, 0) < 0)[:, None], 255, b); c[k] = b
    k = is_('TeethU', 'TeethD'); gold(k); up = is_('TeethU')[k]; p = pos[k]; zl = lambda L: np.interp(p[:, 1], [q_[1] for q_ in L], [q_[2] for q_ in L]); root = np.where(up, edge(p[:, 2]-zl(LIPU), -30, -12), edge(zl(LIPD)-p[:, 2], -30, -12)); c[k] *= (1-.62*root)[:, None]; gold(is_('Brows'), 1.1); k = is_('Brows'); y = np.load(f'{W}/lion_b.npz'); g = ((np.abs(pos[k])*[1, 0, 0]+pos[k]*[0, 1, 1]-y['lo'])/y['h']).T; d_ = ndi.map_coordinates(ndi.gaussian_laplace(y['f'], 1.6)*2.56, g, order=1, mode='nearest'); c[k] = mix(c[k], A3(12, 26, 46), np.clip(-d_*1.5-.1, 0, .88)); c[k] = mix(c[k], A3(150, 214, 242), np.clip(d_*.8-.35, 0, .55)); gold(is_('Horn')); k = is_('Horn') & (np.abs(pos[:, 0]) < 60); c[k] *= (.80+.25*edge(pos[k, 2], 850, 950))[:, None]
    k = is_('Horn') & (np.abs(pos[:, 0]) > 100); c[k] *= (1-.55*np.exp(-((np.hypot(pos[k, 1]+262, pos[k, 2]-632)-16.5)/2.2)**2)-.4*np.exp(-((np.hypot(pos[k, 1]+262, pos[k, 2]-632)-11)/1.6)**2))[:, None]
    k = is_('EarL', 'EarR'); p, n = pos[k], nor[k]; inn = n[:, 2] < -.05; q = mix(A3(26, 26, 30), A3(92, 96, 104), np.clip(edge(n[:, 2], .72, 1.)*.5+.8*(fine[k]-.5), 0, 1)); c[k] = np.where(inn[:, None], mix(A3(28, 24, 100), A3(56, 54, 166), np.clip(fine[k]*1.4-.2, 0, 1)), q)
    c[is_('Throat', 'Floor')] = A3(12, 10, 16); z = np.load(f'{W}/lion_mane.npz')['P']; rope(is_('Mane'), z, 11, .16, A3(96, 118, 132), A3(150, 172, 184)); k = is_('Scalp'); p = pos[k]; c[k] = A3(34, 42, 49)*(.80+.30*np.clip(.5+.5*noise(p*[1, .25, .5], .06, 41), 0, 1)+.15*fine[k])[:, None]
    k = is_('Shide'); c[k] = A3(222, 230, 232)*(.86+.18*fine[k])[:, None]; return c


ROUGH = dict(Pupil=.12, Iris=.2, Mask=.38, Jaw=.38, TeethU=.36, TeethD=.36, Brows=.36, Horn=.36, Eyes=.16, Bells=.34, ClawFL=.4, ClawFR=.4, ClawHL=.4, ClawHR=.4, PawFL=.55, PawFR=.55, PawHL=.55, PawHR=.55, EarL=.45, EarR=.45)


def out(P):
    """閉じた形が外を向くように揃える"""
    for i, (n, m, w) in enumerate(P):
        v, f = m
        if n in ('Cloth', 'Lining'): continue
        import scipy.sparse as sp
        from scipy.sparse.csgraph import connected_components as cc
        k, l = cc(sp.coo_matrix((np.ones(len(f)*2), (np.r_[f[:, 0], f[:, 1]], np.r_[f[:, 1], f[:, 2]])), shape=(len(v),)*2), directed=False); vv = np.einsum('ij,ij->i', v[f[:, 0]], np.cross(v[f[:, 1]], v[f[:, 2]])); s = np.bincount(l[f[:, 0]], vv, minlength=k); f = f.copy(); b = s[l[f[:, 0]]] < 0; f[b] = f[b][:, ::-1]; P[i] = (n, (v, f), w)
    return P


def build(n): return out(body() if n == 'shishi' else head())


# ================================================================ 骨と重み
BASE = (0, 110, 560)
MB = dict(T=((0, -230, 884), (0, -60, 850), (0, 80, 750)), BL=((96, -190, 846), (130, -50, 770), (150, 70, 650)), BR=((-96, -190, 846), (-130, -50, 770), (-150, 70, 650)), SL=((168, -258, 740), (206, -190, 590), (214, -160, 430)), SR=((-168, -258, 740), (-206, -190, 590), (-214, -160, 430)))
SK = dict(F=('Chest', (0, -318, 420), (0, -330, 215)), FL=('Chest', (248, -150, 420), (292, -160, 262)), FR=('Chest', (-248, -150, 420), (-292, -160, 262)), ML=('Spine', (254, 110, 420), (296, 110, 240)), MR=('Spine', (-254, 110, 420), (-296, 110, 240)), HL=('Rump', (238, 350, 420), (285, 380, 262)), HR=('Rump', (-238, 350, 420), (-285, 380, 262)), B=('Rump', (0, 478, 420), (0, 552, 262)))


def skel(B, LIMB, SOFT):
    B.update(Hips=('Root', BASE), Rump=('Hips', (0, 260, 575)), Spine=('Hips', (0, 20, 575)), Chest=('Spine', (0, -80, 575)), Neck=('Chest', (0, -170, 610)), Head=('Neck', (0, -250, 660)), Jaw=('Head', HINGE), Tail1=('Rump', (0, 430, 592)), Tail2=('Tail1', (0, 522, 640)), Tail3=('Tail2', (0, 486, 760)))
    for s, g in LR:
        B['Ear'+s] = ('Head', (g*EARB[0], *EARB[1:]))
        for a, p, q in (('FUpper', 'Chest', (136, -92, 500)), ('FLower', 'FUpper', (148, -42, 292)), ('FPaw', 'FLower', (153, -114, 90)), ('HUpper', 'Rump', (136, 306, 510)), ('HLower', 'HUpper', (148, 262, 338)), ('HMeta', 'HLower', (152, 404, 178)), ('HPaw', 'HMeta', (152, 392, 84))): B[a+s] = (p+s if p+'L' in B else p, (g*q[0], q[1], q[2]))
        LIMB['f'+s] = ('FUpper'+s, 'FLower'+s, 'FPaw'+s, 'FElbow'+s, (0, 1, 0), [(0, -165, -88), (0, 42, -88)]); LIMB['b'+s] = ('HUpper'+s, 'HLower'+s, 'HMeta'+s, 'HKnee'+s, (0, -1, 0), [(0, -165, -176), (0, 34, -176)])
    SOFT.update(Tail2=((0, 486, 760), 34, 4., .12, 34), Tail3=((0, 488, 916), 26, 3.4, .10, 46))
    for k, (a, b, c) in MB.items(): B['M'+k+'1'] = ('Head', a); B['M'+k+'2'] = ('M'+k+'1', b); SOFT['M'+k+'1'] = (b, 34, 7.4, .30, 40 if k[0] != 'S' else 56); SOFT['M'+k+'2'] = (c, 24, 5.6, .40, 44 if k[0] != 'S' else 54)
    for k, (p, a, b) in SK.items(): B['K'+k] = (p, a); SOFT['K'+k] = (b, 26, 4.4, .45, 30)
    for k, ((c, r), q) in zip('CLR', zip(BELL, (0, 1, -1))): B['B'+k] = ('Neck', (c[0], c[1]+6, c[2]+r*1.35)); SOFT['B'+k] = (c, 60, 3.2, .55, 42)


def limb(V, B, chain, s, hind):
    return chain(V, None, [('HUpper'+s, 'HKnee'+s), ('HLower'+s, None), ('HMeta'+s, None), ('HPaw'+s, None)], B, (52, 30, 18)) if hind else chain(V, None, [('FUpper'+s, 'FElbow'+s), ('FLower'+s, None), ('FPaw'+s, None)], B, (54, 26))


def weights(part, V, B, chain):
    one = np.ones(len(V)); x, y, z = V.T; W = {}
    def add(D, m=1.):
        for k, v in D.items(): W[k] = W.get(k, 0)+v*m
    if part[:3] in ('Leg', 'Fur'):      # 布に隠れた付け根は胴と一緒に動く。脚を大きく振っても、布の外へ出ない
        h = part[3] == 'H'; W = limb(V, B, chain, part[-1], h); k = st((z-(385 if h else 350))/90)*.92; u = ('H' if h else 'F')+'Upper'+part[-1]; W[u] = W[u]*(1-k); W['Rump' if h else 'Chest'] = W.get('Rump' if h else 'Chest', 0)+k*(1-sum(W[q] for q in W if q != u)*0)*np.maximum(0, 1-sum(W.values())); return W
    if part[:3] == 'Paw' or part[:4] == 'Claw': h = part[-2] == 'H'; return {('HPaw' if h else 'FPaw')+part[-1]: one}
    if part == 'Bells': d = A([np.linalg.norm(V-A(c), axis=1)/r for c, r in BELL]).argmin(0); return {'B'+k: (d == i)*1. for i, k in enumerate('CLR')}
    if part == 'Rope': k = .30+.55*st((-y-120)/200); return {'Neck': k, 'Chest': 1-k}
    if part == 'Neck': h = st((-160-y)/90); n = st((-60-y)/90)*(1-h); return {'Head': h, 'Neck': n, 'Chest': 1-h-n}
    if part == 'TailBase': t = st((y-500)/46)*.6; r = 1-st((y-405)/50); return {'Tail2': t, 'Tail1': (1-t)*(1-r), 'Rump': (1-t)*r}
    if part == 'Tail': u = st((z-640)/170); t = st((z-575)/70)*(1-u); return {'Tail3': u, 'Tail2': t, 'Tail1': 1-u-t}
    if part in ('Cloth', 'Lining'):
        if part == 'Lining': q = np.load(f'{os.environ["WORK"]}/lion_cloth.npz')['V']; d_, i_ = cKDTree(q).query(V); V = np.where((d_ < 22)[:, None], q[i_], V); x, y, z = V.T
        lo = st((470-z)/230); r = st((y-130)/150); c = st((60-y)/130)*(1-r); s_ = 1-r-c; nk = st((-150-y)/120)*st((z-520)/70)*.45; core = {'Rump': r*(1-nk), 'Chest': c*(1-nk), 'Spine': s_*(1-nk), 'Neck': nk}
        P = A([(a[0], a[1]) for _, a, _ in SK.values()]); d = np.linalg.norm((V[:, None, :2]-P)*[.8, 1], axis=2); w = 1/(d+18)**3; w /= w.sum(1, keepdims=True); add(core, 1-lo)
        for i, k in enumerate(SK): W['K'+k] = lo*w[:, i]
        for s, g in LR:      # 脚が前へ出ると、裾も押される
            for a, fy, m in (('F', -130, 165), ('H', 365, 165)): k = np.exp(-((y-fy)/m)**2)*st((g*x-10)/130)*st((530-z)/230)*.74; W = {q: v*(1-k) for q, v in W.items()}; W[a+'Upper'+s] = k
        k = st((190-np.abs(x))/120)*st((-200-y)/80)*st((z-320)/130)*.55; W = {q: v*(1-k) for q, v in W.items()}; W['Jaw'] = k      # 開いた顎に、胸の布が押される
        return W
    if part in ('Jaw', 'TeethD', 'Floor'): return {'Jaw': one}
    if part == 'Throat': k = st((612-z)/40)*st((-y-240)/70)*.9; return {'Jaw': k, 'Head': 1-k}
    if part in ('EarL', 'EarR'): return {part: one}
    if part in ('Mane', 'Shide', 'Scalp'):
        z_ = np.load(f'{os.environ["WORK"]}/lion_mw.npz')
        if part == 'Scalp': u, t = x/170, 0
        else: q = 'S' if part == 'Shide' else ''; d, i = cKDTree(z_[q+'V']).query(V, workers=1); assert np.percentile(d, 99) < 3, d.max(); u, t = z_[q+'x'][i]/170, z_[q+'t'][i]
        sd = st((np.abs(u)-.74)/.22); t0 = st((.42-np.abs(u))/.36)*(1-sd); bk = 1-sd-t0
        if part == 'Scalp': t = st((y+130)/160)*.4
        a, b = np.clip((t-.02)/.46, 0, 1), st((t-.34)/.62)
        for k, g in (('T', t0), ('BL', bk*(u > 0)), ('BR', bk*(u <= 0)), ('SL', sd*(u > 0)), ('SR', sd*(u <= 0))): W['M'+k+'1'] = g*a*(1-b); W['M'+k+'2'] = g*a*b
        W['Head'] = 1-a; return W
    return {'Head': one}


def extra():
    """面と鬣：別の絵を使う部品。[(名, 頂点, 面, 絵の座標, 重み)]（頂点は面の角ごと）"""
    from mob_rig import skel as sk, chain
    d = np.load(f'{os.environ["WORK"]}/shishihead_x.npz'); B = sk('shishi')[0]; o = []; nm = d['names'][d['I'].round().astype(int)]
    for q, L in (('Face', ('Mask', 'Jaw', 'TeethU', 'TeethD', 'Eyes', 'Pupil', 'Iris', 'Brows', 'Horn', 'Floor')), ('Hair', ('EarL', 'EarR', 'Throat', 'Scalp', 'Mane', 'Shide'))):
        m = np.isin(nm, L); k = np.cumsum(m)-1; V = d['P'][m].astype(float); n_ = nm[m]; W = {}
        for p in L:
            j = np.flatnonzero(n_ == p)
            for b, w in weights(p, V[j], B, chain).items(): W.setdefault(b, np.zeros(len(V)))[j] = w
        f = d['F']; f = k[f[m[f[:, 0]]]]; o.append((q, V, f.astype(np.int32), d['U'][m].astype(float), W))
    return o


# ================================================================ 動き
def motion(step, sin):
    """獅子舞の身のこなし：重い体を、四本の足で受ける。首と背が先に動き、鬣と布が遅れて付いてくる"""
    from anim import eul
    pi2 = 2*np.pi; E = lambda t, a, b: st((t-a)/(b-a)); ho = lambda t, a, b, c, d: E(t, a, b)*(1-E(t, c, d)); FWD = A([0, -1., 0])
    def piv(a, j, yaw=0.): r = A(j, float)-A(BASE); return r-eul((a, 0, 0)) @ r      # 体を a 度かたむけても、付け根 j がその場に残るずらし
    HJ, FJ = (0, 306, 510), (0, -92, 500); clack = lambda t, a, n, w=.15: sum(ho(t, a+i*w, a+i*w+w*.45, a+i*w+w*.55, a+i*w+w*.9) for i in range(n))      # 歯を打ち鳴らす
    def ears(q, a, d=0.): q['EarL'] = (a, 10*d, 8*d); q['EarR'] = (a, -10*d, -8*d); return q
    S0 = dict(fL=(6, -14, 0, 0), fR=(-6, 26, 0, 0), bL=(4, 20, 0, 0), bR=(-4, -26, 0, 0))
    def still(t):
        """全部の骨を、休みの値で"""
        return dict(move=A([0, 0, 0.]), Hips=A([0, 0, 0.]), Rump=A([0, 0, 0.]), Spine=A([0, 0, 0.]), Chest=A([0, 0, 0.]), Neck=A([0, 0, 0.]), Head=A([0, 0, 0.]), Jaw=A([0, 0, 0.]), EarL=A([0, 0, 0.]), EarR=A([0, 0, 0.]), Tail1=A([0, 0, 0.]), **{k: A(v, float) for k, v in S0.items()})
    def clip(L, fn):
        fr = []
        for i in range(round(L*30)+1): q = still(0); q = {**q, **{k: A(v, float) for k, v in fn(i/30, q).items()}}; J_ = q['Jaw'][0]; q['Jaw'] = A([J_ if J_ < 30 else 30+12*np.tanh((J_-30)/16), 0, 0]); fr.append(q)      # 開きすぎると、顎が胸の布へ入る
        return (L, {k: [(i/30, f[k]) for i, f in enumerate(fr)] for k in fr[0]})
    def idle(p):      # 息をし、首をかしげ、歯を鳴らす。獅子舞の、あの間
        t = p*5.6; br = sin(2*p); sw = sin(p); k = ho(t, 1.0, 1.35, 2.5, 2.9); m = ho(t, 3.5, 3.85, 4.7, 5.1); c = clack(t, 1.5, 3, .17)+clack(t, 4.0, 2, .17); q = still(0)
        q.update(move=(10*sw, 0, -4+5*br), Hips=(.6*br, .9*sw, 0), Rump=(0, 0, 1.5*sw), Spine=(.5*br, 0, 0), Chest=(-1.2*br, 1.2*sin(p, .1), 2*sw), Neck=(3+1.5*br-3*k, 6*k-6*m, 5*sin(p, .1)), Head=(-3-1.2*br+3*k, 20*k-22*m, 6*k-8*m), Jaw=(-2+1.5*br+13*c, 0, 0), Tail1=(2*br, 0, 8*sin(p, .1))); return ears(q, 6*sin(2*p, .2)-14*k, .6*sw)
    def walk(p):      # 重い足を一つずつ。肩が沈み、首が左右へ振れる
        q = still(0)
        for k, o in dict(bL=0., fL=-.24, bR=-.5, fR=-.74).items(): y, z, a = step(p+o, 350, .64, 84 if k[0] == 'f' else 66, (-8, 16, 16)); q[k] = ((5 if k[1] == 'L' else -5), y+6, z, a)
        q.update(move=(16*sin(p, .10), 0, -12+7*sin(2*p, .12)), Hips=(1.2*sin(2*p, .2), 2.2*sin(p, .1), 0), Rump=(0, 2*sin(p, .1), 5*sin(p, .02)), Spine=(0, 0, -2*sin(p)), Chest=(1.5*sin(2*p, .4), -2.5*sin(p, .35), -5*sin(p, .30)), Neck=(6+2.5*sin(2*p, .3), 0, 7*sin(p, .28)), Head=(-6-2*sin(2*p, .25), 7*sin(p, .22), 7*sin(p, .25)), Jaw=(3+5*sin(2*p, .1), 0, 0), Tail1=(3*sin(2*p), 0, 14*sin(p, .1))); return ears(q, 7*sin(2*p, .1), .3)
    def run(p):      # 弾む駆け足。後ろ足で蹴って伸び、前足で受けて縮む
        q = still(0); c = np.cos(pi2*(p-.70)); up = .5+.5*np.cos(2*pi2*(p-.20))
        for k, o in dict(bL=0., bR=-.10, fL=-.42, fR=-.54).items(): f = k[0] == 'f'; y, z, a = step(p+o, 300, .30, 130 if f else 90, (-12, 26, 34)); q[k] = ((8 if k[1] == 'L' else -8), y+(-16 if f else 16), z, a)
        q.update(move=(0, 0, -30+44*up), Hips=(-7*c-1, 0, 2.5*sin(p)), Rump=(-9*c, 0, 0), Spine=(5*c, 0, 0), Chest=(8*c+2, 0, -2.5*sin(p)), Neck=(8-8*c, 0, 0), Head=(-9-3*c, 6*sin(p), 0), Jaw=(12+9*c, 0, 0), Tail1=(18*np.cos(pi2*(p-.85)), 0, 0)); return ears(q, 22+8*c, .6)
    def bite(t, q):      # 首を引いて溜め、踏み込んで食らいつき、二度噛む。当たり .98
        pull = ho(t, .05, .62, .72, .98); go = ho(t, .76, .98, 1.45, 2.05); op = ho(t, .30, .80, .93, 1.00); g2 = ho(t, 1.12, 1.24, 1.26, 1.34); sh = np.sin(pi2*(t-1.0)/.42)*ho(t, 1.0, 1.1, 1.5, 1.8); stp = ho(t, .70, .82, .84, .97); bk = ho(t, 1.5, 1.7, 1.75, 1.98)
        a = -4*pull+20*go; v = piv(a, HJ); q.update(move=v+[14*sh, 90*pull-150*go, -30*pull-60*go], Hips=(a, 0, 0), Rump=(4*pull-8*go, 0, 0), Chest=(-7*pull+9*go, 0, 5*sh), Neck=(-22*pull+20*go, 8*pull, 9*sh), Head=(18*pull-30*go-8*op+6*sh, 14*pull*1.0+16*sh, 0), Jaw=(-4+46*op+30*g2, 0, 0), Tail1=(-12*pull+18*go, 0, 8*sh)); q['fL'] = (6+34*go, -14-230*go, 120*stp+70*bk, 0); q['fR'] = (-6-34*go, 26-120*go, 50*bk, 0); q['bL'] = (4, 20-50*go, 40*bk, 0); return ears(q, 22*(pull+go), .6)
    def claw(t, q):      # 後ろ足に乗って半身を起こし、右の前足で薙ぐ。当たり 1.02
        up = ho(t, .05, .70, .84, 1.06); cut = E(t, .84, 1.06); lo = cut*(1-E(t, 1.5, 2.1)); a = -20*up+5*lo; v = piv(a, HJ); sg = ho(t, .3, .78, .86, .96); q.update(move=v+[60*up-60*lo, -30*up-40*lo, -26*lo], Hips=(a, 0, 10*up-14*lo), Spine=(-4*up, 0, 4*up-5*lo), Chest=(-6*up+5*lo, 7*up-8*lo, 14*up-20*lo), Neck=(8*up+8*lo, -6*up, 4*up-12*lo), Head=(2*up-10*lo, -14*up+14*lo, -10*up+4*lo), Jaw=(18*up+24*ho(t, .8, 1., 1.3, 1.7), 0, 0), Tail1=(-10*up, 0, -20*up+26*lo))
        q['fR'] = (-6-170*sg+250*lo, 26-120*up-210*lo, 330*up+60*sg+26*lo*(1-E(t, 1.06, 1.16)), 34*up); q['fL'] = (6+20*up, -14-30*up, 0, 0); q['bL'] = (4+14*up, 20, 0, 0); q['bR'] = (-4-14*up, -26, 0, 0); return ears(q, 24*(up+lo), .5)
    def stomp(t, q):      # 大きく立ち上がり、両の前足を叩きつける。当たり 1.42
        up = ho(t, .10, .92, 1.16, 1.42); dn = ho(t, 1.18, 1.42, 1.9, 2.6); k = max(t-1.42, 0); o = np.exp(-6*k)*np.sin(17*k)*(k > 0); a = -40*up+7*dn+3*o; v = piv(a, HJ); q.update(move=v+[0, 40*up-90*dn, -10*up-58*dn-20*o], Hips=(a, 0, 0), Spine=(-7*up+4*dn, 0, 0), Chest=(-9*up+6*dn, 0, 3*np.sin(9*t)*up), Neck=(20*up+16*dn+8*o, 0, 0), Head=(4*up-22*dn-9*o, 8*np.sin(5*t)*up, 0), Jaw=(28*up+26*ho(t, 1.3, 1.42, 1.7, 2.1), 0, 0), Tail1=(-26*up+30*dn+10*o, 0, 0))
        for s, g in LR: x, y = S0['f'+s][:2]; r = ho(t, .5 if g > 0 else .58, 1.0, 1.18, 1.40); q['f'+s] = (x+g*30*r, y-160*up-70*dn, 480*up+60*r, 40*up)
        q['bL'] = (20, 10, 0, 0); q['bR'] = (-20, 10, 0, 0); return ears(q, 26*(up+dn), .6)
    def whirl(t, q):      # 連獅子：足を踏ん張り、鬣を三度、大きく回して振り上げる。当たり 1.35 / 1.95 / 2.55、締め 3.25
        in_ = E(t, .1, .75)*(1-E(t, 3.5, 4.2)); T_ = 1.05-.0; w = ho(t, .75, 1.15, 2.85, 3.15); ph = pi2*(max(t-.85, 0)/.62); c, s = np.cos(ph)*w, np.sin(ph)*w; fl = ho(t, 2.95, 3.25, 3.5, 4.1); d = ho(t, .1, .8, 2.9, 3.2)
        q.update(move=(26*s, 30*in_, -46*in_+16*c+26*fl), Hips=(4*in_-3*fl, 3*s, 0), Rump=(-3*in_, 0, 5*s), Spine=(3*c, 2*s, 0), Chest=(8*d+7*c-9*fl, 9*s, 7*s), Neck=(18*d+13*c-26*fl, 14*s, 20*s), Head=(12*d+18*c-24*fl, 24*s, 16*s), Jaw=(1*in_+32*fl, 0, 0), Tail1=(12*c-14*fl, 0, 22*s)); q['fL'] = (40*in_, -14-60*in_, 0, 0); q['fR'] = (-40*in_-6, 26-90*in_, 0, 0); q['bL'] = (28*in_, 20+20*in_, 0, 0); q['bR'] = (-28*in_, -26+40*in_, 0, 0); return ears(q, 20*in_+10*c, .5)
    def ram(t, q):      # 前足で地を掻き、低く構えて突進する。1.25〜2.35 に走る
        g = E(t, 1.10, 1.42)*.10*0; run_ = ho(t, 1.12, 1.32, 2.25, 2.55); low = ho(t, .1, .6, 2.4, 3.1); u = np.clip((t-1.2)/1.15, 0, 1); D = 1350*(.72*u+.28*st(u)); ph = (t-1.2)/.46; f = lambda o: (ph+o) % 1; br = ho(t, 2.35, 2.55, 2.75, 3.2); bob = np.cos(pi2*2*(ph-.2))*run_
        q.update(move=(0, 70*low*(1-run_)-D, -84*low+16*bob+0*br), Hips=(8*low-5*np.cos(pi2*(ph-.7))*run_-7*br, 0, 0), Chest=(7*low+6*np.cos(pi2*(ph-.7))*run_, 0, 0), Neck=(15*low-10*br, 0, 0), Head=(-3*low+1*run_, 5*np.sin(pi2*ph)*run_, 0), Jaw=(9*low+11*run_, 0, 0), Tail1=(16*np.cos(pi2*ph)*run_-10*low, 0, 0)); scr = [ho(t, a, a+.14, a+.16, a+.34) for a in (.30, .72)]; dr = sum(ho(t, a+.1, a+.2, a+.26, a+.42) for a in (.30, .72))
        for k, o in dict(bL=0., bR=-.10, fL=-.42, fR=-.54).items():
            x, y, _, _ = S0[k]; p = f(o); y1, z1, a1 = step(p, 380, .32, 120 if k[0] == 'f' else 84, (-12, 26, 34)); q[k] = (x, (y*(1-run_)+y1*run_)-D+(0 if k != 'fR' else -90*sum(scr)+110*dr*(1-run_)), z1*run_+(150*sum(scr) if k == 'fR' else 0), a1*run_)
        return ears(q, 26*low, .6)
    def spin(t, q):      # その場で跳ね回り、体と尾で周りを薙ぎ払う。当たり .8〜1.5
        a = 360*st(np.clip((t-.62)/.98, 0, 1))-34*ho(t, .05, .52, .60, .86); w = ho(t, .55, .75, 1.35, 1.7); hop = np.abs(np.sin(pi2*(t-.62)/.98))*w; low = ho(t, .05, .5, .58, .8)+ho(t, 1.5, 1.68, 1.75, 2.3); o_ = eul((0, 0, a)) @ A(BASE)-A(BASE); q.update(yaw=(a,), move=(o_[0], o_[1], -40*low+52*hop), Hips=(3*low, -6*w, a), Rump=(0, 0, -7*w+6*low), Chest=(4*low, -4*w, 14*w-10*low), Neck=(6*low, 0, 16*w-10*low), Head=(-4*low, -16*w, 12*w), Jaw=(6+24*w, 0, 0), Tail1=(-14*w, 0, -34*w+24*low))
        for k, o in dict(fL=0, bR=.25, bL=.5, fR=.75).items(): x, y, _, _ = S0[k]; q[k] = (x*1.3, y*.8, 76*w*max(np.sin(pi2*((t-.62)/.49+o)), 0), 0)
        return ears(q, 20*w, .6)
    def leap(t, q):      # 深く沈み、山のように跳んで、上から潰す。1.0 に離れ、2.0 に着く
        co = ho(t, .1, .78, .84, 1.04); u = np.clip((t-1.0)/1.0, 0, 1); air = (t > 1.0)*(t < 2.0)*1.; h = 4*u*(1-u)*760; D = 1000*u; la = ho(t, 1.98, 2.12, 2.5, 3.1); k = max(t-2.0, 0); o = np.exp(-6*k)*np.sin(16*k)*(k > 0); tuck = np.sin(np.pi*u); a = -24*E(t, .86, 1.10)*(1-E(t, 1.25, 1.75))+20*ho(t, 1.5, 1.85, 1.97, 2.12)
        q.update(move=(0, 50*co-D, -96*co+h-100*la-20*o), Hips=(5*co+a, 0, 0), Rump=(8*co-8*tuck+5*la, 0, 0), Chest=(8*co+6*la-4*tuck, 0, 0), Neck=(8*co+12*tuck+10*la, 0, 0), Head=(-10*co-14*tuck-14*la-8*o, 0, 0), Jaw=(4*co+40*tuck+20*la, 0, 0), Tail1=(20*co-26*tuck+34*la*np.cos(8*k), 0, 0))
        for n, (x, y, _, _) in S0.items(): f = n[0] == 'f'; g = 1 if n[1] == 'L' else -1; late = np.clip((t-(.94 if f else 1.04))/.96, 0, 1); q[n] = (x+g*(26*tuck+24*la), y-D*(1. if air else (0 if t <= 1 else 1))+(-70 if f else 60)*tuck*(1-u)+(-60 if f else -40)*la, (h+(90 if f else 60)*tuck)*air, (20 if f else 30)*tuck)
        return ears(q, 26*(co+tuck+la)*.7, .6)
    def breath(t, q):      # 溜め光線：四つ足を踏ん張り、首を引いて喉の奥に光を集め（.2〜2.1）、低く構えた口から吐き出して、左から右へ薙ぐ（2.3〜4.3）
        ch = ho(t, .15, 1.5, 2.02, 2.24); go = ho(t, 2.06, 2.28, 4.35, 5.0); bk = np.exp(-7*max(t-2.26, 0))*np.sin(20*max(t-2.26, 0))*(t > 2.26); sw = np.interp(t, (0, .7, 1.7, 2.3, 2.45, 4.2, 4.35, 4.9, 5.6), (0, 6, 19, 19, 18.5, -18.5, -19, -4, 0)); tr = (ch**2*.9+go)*np.sin(pi2*10*t); lo = max(ch*.75, go); an = ho(t, .3, .5, .62, .8)
        q.update(move=(-1.2*sw*go, 95*ch-70*go+46*bk, -58*lo-26*go-10*ch+2.4*tr), Hips=(-3*ch+5*go, 0, .25*sw), Rump=(5*ch-3*go, 0, -.1*sw), Chest=(-5*ch+6*go-3*bk+.4*tr, 0, .40*sw), Neck=(-14*ch+9*go-5*bk+.8*tr, 0, .50*sw), Head=(15*ch-10*go-4*bk+tr, .15*sw, .45*sw), Jaw=(13*ch+36*go+1.8*tr, 0, 0), Tail1=(-22*ch+22*go, 0, -.6*sw+4*tr))
        for k, x, y in (('fL', 44, -40), ('fR', -44, -30), ('bL', 26, 46), ('bR', -26, 40)): x0, y0, _, _ = S0[k]; st_ = ho(t, *((.12, .26, .28, .44) if k in ('fL', 'bR') else (.42, .56, .58, .74))); u = E(t, *((.14, .42) if k in ('fL', 'bR') else (.44, .72)))*(1-E(t, 4.8, 5.4)); q[k] = (x0+x*u, y0+y*u, 60*st_, 0)
        return ears(q, 24*ch+30*go+2*tr, .6)
    def roar(t, q):      # 頭を低く回し込み、天を仰いで吠える
        pull = ho(t, .05, .7, .8, 1.1); go = ho(t, .85, 1.15, 2.6, 3.3); env = ho(t, 1.05, 1.25, 2.3, 2.7); tr = env*np.sin(pi2*8.5*t); sw = env*np.sin(pi2*(t-1.1)/1.3); q.update(move=(10*sw, 60*pull-20*go, -44*pull+16*go+2*tr), Hips=(5*pull-7*go, 0, 0), Chest=(8*pull-9*go+.5*tr, 0, 3*sw), Neck=(18*pull-18*go+tr, 0, 8*sw), Head=(8*pull-16*go+1.4*tr, 12*pull+9*sw, 6*sw), Jaw=(-4*pull+46*ho(t, .9, 1.12, 2.35, 2.8)+2*tr, 0, 0), Tail1=(18*pull-20*go, 0, 10*sw)); q['fL'] = (6+20*go, -14-60*go, 90*ho(t, .8, .92, .95, 1.1), 0); return ears(q, 10*pull+22*go+2*tr, .5)
    def hit(t, q): a = ho(t, 0, .10, .16, .5); b = ho(t, .22, .42, .5, 1.0); q.update(move=(16*a, 70*a+16*b, 10*a-30*b), Hips=(-7*a+4*b, 3*a, 0), Chest=(-6*a+4*b, 0, 6*a), Neck=(-14*a+8*b, 8*a, 10*a-5*b), Head=(-12*a+8*b, 20*a-10*b, 8*a), Jaw=(28*a, 0, 0), Tail1=(20*a, 0, 0)); return ears(q, 30*a, 1)
    def kneel(t, q):      # 脚を斬られて崩れ、顎から地に落ちる。長くもがいて、ようやく起き上がる（顔へ刃が届く、ただ一つの隙）
        f = E(t, .15, .85)*(1-E(t, 5.4, 6.3)); im = np.exp(-6*max(t-.85, 0))*np.sin(15*max(t-.85, 0))*(t > .85); br = f*np.sin(pi2*t/1.1); w = ho(t, 2.6, 2.9, 3.5, 3.9)+ho(t, 4.5, 4.8, 5.2, 5.5); tr = w*np.sin(pi2*t*2.3)
        a = 25*f+2*im-3*w; v = piv(a, HJ); q.update(move=v+[0, -36*f, -72*f+4*br+7*w], Hips=(a, 0, 0), Rump=(-9*f+2*tr, 0, 0), Chest=(9*f+br, 0, 2.5*tr), Neck=(16*f+5*im+1.5*br, 5*f+4*tr, 0), Head=(-36*f-6*im, 10*f*(1-w)+2*br+5*tr, 9*f*(1-.7*w)+3*tr), Jaw=(9*f+6*br+20*ho(t, .05, .2, .3, .7)+8*w, 0, 0), Tail1=(16*f, 0, 10*tr))
        q['fL'] = (56*f+6, -14-210*f, 0, 0); q['fR'] = (-56*f-6, 26-150*f, 0, 0); return ears(q, 26*f, 1.)
    def bow(t, q):      # 厄が落ちて、鎮まる。首を三度振り、膝を折り、深く頭を垂れて、眠る
        sh = np.sin(pi2*(t-.3)/.7)*ho(t, .3, .6, 1.7, 2.2); r = E(t, 2.0, 3.1); d = E(t, 2.5, 3.7); c = clack(t, 1.0, 2, .22); br = np.sin(pi2*t/2.2)*d; a = 13*r; v = piv(0, HJ); q.update(move=(10*sh, -40*r, -20*np.abs(sh)-168*r+3*br), Hips=(3*d, 3*sh, 0), Chest=(5*d, 3*sh, 7*sh), Neck=(24*d, 6*sh, 14*sh), Head=(-18*d+3*d, 18*sh, 10*sh), Jaw=(-5+20*c, 0, 0), Tail1=(20*d, 0, 14*sh)); q['fL'] = (44*r+6, -14-130*r, 0, 0); q['fR'] = (-44*r-6, 26-170*r, 0, 0); q['bL'] = (50*r, 20-60*r, 0, 0); q['bR'] = (-50*r, -26-16*r, 0, 0); return ears(q, 24*d, .8)
    C = dict(idle=(5.6, idle, 0), walk=(1.6, walk, 350/.64/1.6), run=(.78, run, 300/.30/.78))
    for k, L, f in (('bite', 2.1, bite), ('claw', 2.2, claw), ('stomp', 2.7, stomp), ('whirl', 4.3, whirl), ('ram', 3.3, ram), ('spin', 2.4, spin), ('leap', 3.2, leap), ('breath', 5.6, breath), ('roar', 3.4, roar), ('hit', 1.1, hit), ('kneel', 6.5, kneel), ('die', 6.0, bow)): C[k] = clip(L, f)
    return {'move': (0, 0, -10)}, C
