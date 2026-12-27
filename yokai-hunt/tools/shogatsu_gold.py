"""初春の獅子の金の刺繍。松・雲・日の出・波を、設定画で見える場所に線から描く。
ひとつずつ布の面に沿わせて置くので、横から見ても伸びない。長さの単位は設定画の px"""
import numpy as np, cv2
from scipy.spatial import cKDTree
import shogatsu_shape as M
from sculpt import normals
A = np.array; K = M.K; TAU = 2*np.pi


class Cloth:
    """部品ひとつ分の下絵。V,UV,F: 減らす前の形。w,h: 絵の大きさ"""
    def __init__(s, V, UV, F, w, h, wrap=False): s.k = 3; s.V, s.UV = V, UV; s.N = normals(V, F.astype(np.int32)); s.w, s.h, s.wrap = w, h, wrap; s.m = np.zeros((h*s.k, w*s.k), np.float32); s.T = cKDTree(V)
    def at(s, px, py, back=False):
        """設定画の点 → 布の上の点"""
        X = (M.BX-px if back else px-M.CX)*K; Z = (M.GY-py)*K; f = s.N[:, 1]*(1 if back else -1); return int(np.argmin((s.V[:, 0]-X)**2+(s.V[:, 2]-Z)**2+np.where(f > .12, 0, 1e6)))
    def set(s, i, rot=0., size=1.):
        p, n = s.V[i], s.N[i]; e1 = np.cross([0, 0, 1.], n); e1 /= np.linalg.norm(e1)+1e-9; e2 = np.cross(n, e1); j = A(s.T.query_ball_point(p, 24)); d = s.UV[j]-s.UV[i]; j = j[(np.abs(d).max(1) < .3) & (s.N[j] @ n > .3)]; Q = (s.V[j]-p) @ np.stack([e1, e2], 1); L = np.linalg.lstsq(Q, s.UV[j]-s.UV[i], rcond=None)[0]; c, q = np.cos(rot), np.sin(rot); s.R = A([[c, q], [-q, c]])*K*size @ L; s.o = s.UV[i]; return s
    def poly(s, P, v=1.):
        q = (np.asarray(P, float) @ s.R+s.o)
        for du in ((-1, 0, 1) if s.wrap else (0,)): cv2.fillPoly(s.m, [np.round((q+[du, 0])*[s.w*s.k, s.h*s.k]*16).astype(np.int32)], v, cv2.LINE_AA, 4)
    def line(s, P, w, v=1.):
        P = np.asarray(P, float); T = np.gradient(P, axis=0); N = np.stack([-T[:, 1], T[:, 0]], 1); N /= np.linalg.norm(N, axis=1, keepdims=True)+1e-9; w = np.broadcast_to(w, len(P)); s.poly(np.r_[P+N*w[:, None]/2, (P-N*w[:, None]/2)[::-1]], v)
    def dot(s, x, y, r, v=1.): t = np.linspace(0, TAU, 14); s.poly(np.stack([x+r*np.cos(t), y+r*np.sin(t)], 1), v)


def curve(P, n=40): return M.spline([(*p, 0) for p in P], n)[0][:, :2]
def pine(c, i, w, rg, flip=1, rot=0.):
    """松の枝葉。丸い房の連なりと、下に添う細い線"""
    c.set(i, rot); a, b = w/2, w*.25; t = np.linspace(0, np.pi, 90); n = 5 if w > 26 else 3; r = 1+.17*np.abs(np.sin(n*t))**.65-.05*np.cos(2*t); top = np.stack([a*.98*np.cos(t)*(1+.4*(r-1)), b*np.sin(t)*r+w*.02], 1)
    x = np.linspace(-a*.93, a*.93, 40); bot = np.stack([x, -w*.085*np.abs(np.sin((x/a*.5+.5)*np.pi*3))**.7*np.sign(1)-.01*w], 1); c.poly(np.r_[top, bot]); e = np.linspace(-1, 1, 40); u = np.stack([e*a*1.04, -w*.145-w*.05*np.cos(e*np.pi*2.1+.6*flip)+w*.05*e*flip], 1); c.line(u, .35+1.25*(1-e**2)**.5)
    for _ in range(int(w*1.5)):      # 針の点描
        q = rg.uniform(.12, np.pi-.12); d = rg.uniform(.15, .86); c.dot(a*.88*np.cos(q)*d, b*np.sin(q)*d+w*.02, rg.uniform(.22, .42), .35)
    for j in range(n-1): q = np.pi*(j+1)/n; l = np.linspace(.97, .80, 8)[:, None]; c.line(l*[a*.93*np.cos(q), b*np.sin(q)]+[0, w*.02], np.linspace(.75, .2, 8), .12)
def spiral(x, y, r, turn, d=1, a0=0., n=50): t = np.linspace(0, 1, n); a = a0+d*t*TAU*turn; q = r*(1-t)**.85; return np.stack([x+q*np.cos(a), y+q*np.sin(a)], 1)
def cloud(c, i, w, rg, flip=1, rot=0.):
    """渦の雲。尾は flip の側へ流れる"""
    c.set(i, rot); c.R = A([[1.12, 0], [0, .86]]) @ c.R; f = flip; k = w/48; t = np.linspace(0, TAU, 40)
    for x, y, r in ((-13, 1, 8), (-5, 7, 9), (5, 5, 8.5), (12, -1, 7), (-2, -2, 10), (-17, -5, 5), (6, -5, 6.5)): c.poly(np.stack([(x+r*np.cos(t))*k*f, (y+r*np.sin(t)*.92)*k], 1))
    tail = curve([(-19, -9), (-6, -10.5), (8, -10), (20, -8.5), (33, -13)]); wd = np.interp(np.linspace(0, 1, 40), [0, .3, .7, 1], [2.5, 6, 5, .3]); c.line(tail*k*[f, 1], wd*k); c.line(curve([(-4, -14), (8, -16), (20, -14), (30, -18.5)])*k*[f, 1], 1.7*k*np.sin(np.linspace(.15, 3.1, 40))**.7)
    for x, y, r, d, a0 in ((-12, 1, 5.6, 1, 2.6), (-3, 7, 6.2, -1, .3), (7, 2, 6.4, 1, 3.4), (-3, -4, 4.4, 1, 1.)): q = spiral(x, y, r, 1.55, d, a0)*k*[f, 1]; c.line(q, .95*k*np.linspace(1, .55, 50), .10)
    for x0, y0, x1, y1 in ((-20, -7.5, -2, -8.2), (0, -7.6, 15, -5.6)): c.line(curve([(x0, y0), ((x0+x1)/2, y0-1.2), (x1, y1)])*k*[f, 1], .8*k, .10)
def branch(c, i, P, w0=4.6, w1=1.3):
    c.set(i); q = curve(P); t = np.linspace(0, 1, 40); c.line(q, (w0+(w1-w0)*t)*(1+.18*np.sin(t*17))); c.line(q+[.5, 0], .45*(1-t)+.1, .25)
def wisp(c, i, w, flip=1):      # 裾の上の、線だけの雲
    c.set(i); k = w/28; f = A([flip, 1.])
    for P, a in (([(-14, -3), (-4, -4), (6, -3), (15, -4.5)], 1.1), ([(-10, -6), (0, -6.5), (9, -6)], .8), ([(-9, -1), (-7, 4), (-1, 6), (3, 3), (0, 0), (-3, 1.5)], .95), ([(0, 5), (6, 6), (9, 2), (6, 0)], .8)): c.line(curve(P)*k*f, a*np.sin(np.linspace(.2, 3., 40))**.5)
def sun(c, i, r=15.5):
    c.set(i); t = np.linspace(0, TAU, 60)
    for j in range(25):
        a = np.pi*(-.10+1.20*j/24); q = A([np.cos(a), np.sin(a)]); l = np.linspace(r+2.2, r+(13 if j % 2 else 9), 12)[:, None]; c.line(q*l, np.linspace(1.25, .25, 12))
    c.poly(np.stack([r*np.cos(t), r*np.sin(t)], 1)); q = np.stack([(r-1.3)*np.cos(t), (r-1.3)*np.sin(t)], 1); c.line(q, .5, .45)
def hill(c, i, w, h, n=4):      # 重なる波。奥から手前へ
    c.set(i); t = np.linspace(0, np.pi, 40); f = lambda q: np.stack([w/2*q*np.cos(t), h*(np.sin(t)**.8)*q-h*.35], 1); c.poly(np.r_[f(1.), [(-w/2, -h), (w/2, -h)]], 0.)
    for j in range(n): c.line(f(.97-.225*j), (1.5-.14*j)*(.55+.45*np.sin(t)))
def crest(c, i, k=1., flip=1):
    """巻き上がる波頭。爪のような飛沫が三つ"""
    c.set(i); f = A([flip, 1.])*k; t = np.linspace(0, 1, 60); P = curve([(-15, -14), (-15, -3), (-9, 6), (1, 9), (9, 5), (11, -2), (7, -6), (3, -4)], 60); wd = np.interp(t, [0, .35, .7, 1], [10, 8.5, 5, 1.2]); q = P; c.line(q*f, (wd+2.4)*k, 0.); c.line(q*f, wd*k)
    for P, w in (([(2, 10), (8, 13), (13, 11), (14, 7)], 3.2), ([(8, 8), (14, 8.5), (18, 5), (17, 1.5)], 2.9), ([(-5, 9), (-3, 14), (2, 15), (5, 12.5)], 2.6)): c.line(curve(P, 24)*f, w*np.linspace(1, .22, 24)*k)
    for o in (.55, -.2): N = np.stack([-np.gradient(q[:, 1]), np.gradient(q[:, 0])], 1); N /= np.linalg.norm(N, axis=1, keepdims=True); c.line((q+N*wd[:, None]*(o-.18)*.6)[4:46]*f, .75*k, .10)
    for x, y, r in ((22, 11, 1.3), (25, 5, .9), (20, 17, 1.), (2, 1, 1.4), (28, 13, .7)): c.dot(x*f[0], y*f[1], r*k)


def draw(key, c):
    rg = np.random.default_rng(7); a = c.at
    if key == 'torso_front':
        branch(c, a(283, 303), [(1, 17), (6, 8), (1, 0), (-1, -9), (-9, -20)], 2., 5.5); branch(c, a(283, 303), [(4, 6), (10, 3), (15, 0)], 2.2, 1.); branch(c, a(283, 303), [(1, -2), (-9, 1), (-17, 0)], 2.4, 1.)
        cloud(c, a(213, 257), 44, rg, 1); cloud(c, a(305, 256), 46, rg, -1); pine(c, a(278, 277), 38, rg); pine(c, a(256, 299), 35, rg, -1); pine(c, a(298, 299), 36, rg); cloud(c, a(228, 183), 24, rg, -1); cloud(c, a(308, 214), 38, rg, 1); pine(c, a(208, 214), 30, rg, -1); pine(c, a(214, 303), 32, rg)
    if key == 'torso_back':
        b = lambda x, y: a(x, y, True); branch(c, b(1110, 303), [(-2, 14), (3, 7), (0, 0), (-6, -7), (-8, -18)], 2., 5.5); branch(c, b(1110, 303), [(1, 2), (9, 2), (16, 0)], 2.2, 1.)
        cloud(c, b(1132, 258), 46, rg, -1); pine(c, b(1105, 281), 37, rg); pine(c, b(1085, 301), 34, rg, -1); pine(c, b(1131, 301), 36, rg); cloud(c, b(1044, 256), 46, rg, 1); cloud(c, b(1092, 214), 50, rg, -1); pine(c, b(1133, 211), 34, rg); pine(c, b(1046, 212), 34, rg, -1); pine(c, b(1046, 301), 34, rg)
    if key == 'sleeve':
        branch(c, a(160, 306), [(-3, 13), (3, 7), (3, 0), (9, -10)], 3.6, 1.6); branch(c, a(152, 345), [(-12, 21), (-9, 13), (0, 8), (3, -2), (12, -16)], 3., 5.); pine(c, a(176, 268), 30, rg); pine(c, a(153, 284), 38, rg, -1); pine(c, a(132, 308), 40, rg); pine(c, a(152, 330), 40, rg, -1); cloud(c, a(118, 342), 42, rg, 1); pine(c, a(178, 324), 28, rg); cloud(c, a(170, 236), 34, rg, -1); pine(c, a(170, 372), 24, rg)
        b = lambda x, y: a(x, y, True); branch(c, b(1194, 324), [(-6, 34), (-4, 18), (3, 6), (-2, -6), (-10, -22)], 3., 4.6); pine(c, b(1178, 280), 38, rg); pine(c, b(1204, 306), 40, rg, -1); pine(c, b(1182, 332), 38, rg); cloud(c, b(1222, 342), 42, rg, -1); pine(c, b(1166, 306), 26, rg); cloud(c, b(1176, 243), 34, rg, 1); pine(c, b(1192, 370), 30, rg); c.m[:int(c.m.shape[0]*0)] = 0
    if key == 'hakama':
        for bk in (False, True):
            b = (lambda x, y: a(M.BX-M.CX*0-(M.CX-x), y, True)) if bk else (lambda x, y: a(x, y)); side = -1 if not bk else 1
            sx = lambda x: x if not bk else 2*M.CX-x      # 後ろは左右が入れ替わる
            s_ = lambda x, y: a(x if not bk else M.BX+(M.CX-x), y, bk); wisp(c, s_(181, 464), 30, 1 if not bk else -1); sun(c, s_(189, 505)); crest(c, s_(173, 524), .95, 1 if not bk else -1); crest(c, s_(209, 527), 1.05, 1 if not bk else -1)
        z = c.V[:, 2]; k = (z > 200) & (z < 262); g = c.V[k]; ix = np.flatnonzero(k); cx, cy = g[:, 0].mean(), g[:, 1].mean(); an = np.arctan2(c.V[:, 1]-cy, c.V[:, 0]-cx)
        for row, (zz, n, w, h) in enumerate(((243, 11, 52, 19), (228, 11, 50, 18), (213, 11, 48, 17))):
            for j in range(n):
                t = -np.pi+TAU*(j+.5*(row % 2)+.12*np.sin(j*2.7+row))/n; d = np.abs((an-t+np.pi) % TAU-np.pi)*62; i = ix[np.argmin(d[ix]**2+(z[ix]-zz-3*np.sin(j*1.9+row))**2)]
                hill(c, i, w, h)
    k = c.k; m = cv2.resize(c.m, (c.w, c.h), interpolation=cv2.INTER_AREA); return np.clip(m, 0, 1)
