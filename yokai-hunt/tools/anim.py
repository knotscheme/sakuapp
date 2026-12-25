"""動きの定義と計算。姿勢は、腰・胸・頭の傾き、足の位置、武器の位置と向きで書く。
座標は px（前=-y, 上=z, 本人の左=+x）。角度は度：x=前かがみ(+), y=横倒し, z=左を向く(+)。"""
import os, sys, json, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from skeleton import SK
from scipy.interpolate import PchipInterpolator
A = np.array; nz = lambda v: v/(np.linalg.norm(v)+1e-9)


def eul(r):
    x, y, z = np.radians(r); cx, sx, cy, sy, cz, sz = np.cos(x), np.sin(x), np.cos(y), np.sin(y), np.cos(z), np.sin(z)
    return A([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]) @ A([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ A([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])


def frame(d, n):
    d = nz(d); n = nz(n-d*(n@d)); return np.stack([d, n, np.cross(d, n)], 1)


def ik(S, W, l1, l2, pole):
    v = W-S; L = np.linalg.norm(v); m = (l1+l2)*.995
    if L > m: v = v*m/L; L = m
    L = max(L, abs(l1-l2)+2); d = nz(v); a = (l1*l1-l2*l2+L*L)/(2*L); h = np.sqrt(max(l1*l1-a*a, 0)); p = nz(pole-d*(pole@d)); return S+d*a+p*h, S+d*L


class Rig:
    def __init__(s, who):
        s.who = who; s.B = SK[who]['bones']; s.names = list(s.B); s.par = {n: b[0] for n, b in s.B.items()}; s.j = {n: A(b[1], float) for n, b in s.B.items()}
        s.side = -1 if who == 'hero' else 1       # 武器を持つ手
        s.grip = (50, 15) if who == 'hero' else (84, 26); s.gap = 62 if who == 'hero' else 95; s.len = {}
        for k in 'LR':
            for a, b, c in (('UpperArm', 'Forearm', 'Hand'), ('Thigh', 'Shin', 'Foot')): s.len[a+k] = (np.linalg.norm(s.j[b+k]-s.j[a+k]), np.linalg.norm(s.j[c+k]-s.j[b+k]))

    def solve(s, p):
        """姿勢 → 骨ごとの (回転の差分, 関節位置)"""
        j, D, P = s.j, {}, {}
        P['Root'], D['Root'] = np.zeros(3), np.eye(3); P['Hips'] = j['Hips']+A(p['hip']); D['Hips'] = eul(p['hipr'])
        at = lambda n: P[s.par[n]]+D[s.par[n]] @ (j[n]-j[s.par[n]])
        c, h = A(p['chest'], float), A(p['head'], float)
        P['Spine'] = at('Spine'); D['Spine'] = D['Hips'] @ eul(c*.45); P['Chest'] = at('Chest'); D['Chest'] = D['Hips'] @ eul(c)
        P['Neck'] = at('Neck'); D['Neck'] = D['Chest'] @ eul(h*.45); P['Head'] = at('Head'); D['Head'] = D['Chest'] @ eul(h)
        for k, sg in (('L', 1), ('R', -1)):
            f = p['foot'+k]; T, S, F = 'Thigh'+k, 'Shin'+k, 'Foot'+k; P[T] = at(T); yaw = eul((0, 0, f[3])); pole = yaw @ A([sg*.22, -1, 0]) + D['Hips'] @ A([0, -.4, 0])
            f = list(f); f[2] = max(f[2], 12-(eul((f[4], 0, f[3])) @ (A(s.B[F][2])-j[F]))[2])      # つま先を地面より上に
            K, W = ik(P[T], A(f[:3], float), *s.len[T], pole); P[S], P[F] = K, W
            for b, a0, a1, x0, x1 in ((T, j[T], j[S], P[T], K), (S, j[S], j[F], K, W)):
                n0 = np.cross(j[S]-j[T], j[F]-j[S]); n1 = np.cross(K-P[T], W-K); n1 = n1 if np.linalg.norm(n1) > 1 else np.cross(pole, W-K); D[b] = frame(x1-x0, n1) @ frame(a1-a0, n0).T
            D[F] = eul((f[4], 0, f[3]))
        G, d = A(p['grip'], float), nz(A(p['dir'], float)); s.G, s.d = G, d; two = float(p['two']); al, pn = s.grip
        if two > 0:      # 両手とも届く所まで柄を引き寄せる
            sh = {k: P['Chest']+D['Chest'] @ (j['UpperArm'+k]-j['Chest']) for k in 'LR'}; mk = 'L' if s.side > 0 else 'R'
            for _ in range(40):
                mv = np.zeros(3)
                for k in 'LR':
                    g = G if k == mk else G-d*s.gap; v = sh[k]-g; L = np.linalg.norm(v); lim = sum(s.len['UpperArm'+k])*.97+al*.35
                    if L > lim: mv = mv+v/L*(L-lim)*(1 if k == mk else two)
                if np.linalg.norm(mv) < .3: break
                G = G+mv*.6
            s.G = G
        for k, sg in sorted((('L', 1), ('R', -1)), key=lambda q: q[1] != s.side):      # 武器を持つ手を先に決める
            U, Fo, H = 'UpperArm'+k, 'Forearm'+k, 'Hand'+k; P[U] = at(U); main = sg == s.side; w = 1. if main else two
            g = G if main else G-d*s.gap; free = A(p['free'], float); pole = D['Chest'] @ A([sg*p['elbow'], .55, -.75]); hv = nz(g-P[U]); W = g-hv*al; Dh = None
            hv = nz(hv-d*(hv@d)) if np.linalg.norm(hv-d*(hv@d)) > .15 else nz(D['Chest'] @ A([0, -1., 0])-d*((D['Chest'] @ A([0, -1., 0]))@d))
            for t in range(14):
                Dh = frame(d, hv) @ frame(A([0., -1, 0]), A([0., 0, -1])).T; W = g-hv*al-Dh @ A([-sg*pn, 0, 0]); E, W1 = ik(P[U], W*w+free*(1-w), *s.len[U], pole)
                if t < 13: q = nz(W1-E); q = q-d*(q@d); hv = nz(hv*.6+q*.4); hv = nz(hv-d*(hv@d))
            P[Fo], P[H] = E, W1
            if main: G = W1+Dh @ A([-sg*pn, 0, -al]); s.G = G      # 届かない時は実際の位置を握りの基準にする
            n0 = np.cross(j[Fo]-j[U], j[H]-j[Fo]); n1 = np.cross(E-P[U], W1-E); n1 = n1 if np.linalg.norm(n1) > 1 else np.cross(pole, W1-E)
            for b, a0, a1, x0, x1 in ((U, j[U], j[Fo], P[U], E), (Fo, j[Fo], j[H], E, W1)): D[b] = frame(x1-x0, n1) @ frame(a1-a0, n0).T
            Df = D[Fo] @ eul(p['wrist']); D[H] = Dh if w > .99 else Df if w < .01 else frame(*(lambda M: (M[:, 0], M[:, 1]))(Dh*w+Df*(1-w)))
            cu = (p['curl'] if main else p['curl2']*(1-w)+p['curl']*w)*sg; F = 'Fingers'+k; P[F] = at(F); D[F] = D[H] @ eul((0, cu, 0))
        if s.who == 'hero':
            P['Cloth'] = at('Cloth'); D['Cloth'] = D['Head'] @ eul((p['cloth'], 0, 0)); P['Cloth2'] = at('Cloth2'); D['Cloth2'] = D['Cloth'] @ eul((p['cloth']*.35, 0, 0)); P['Hair'] = at('Hair'); D['Hair'] = D['Head'] @ eul((p['hair'], 0, 0))
        return D, P


BASE = {
 'hero': dict(hip=(0, 0, -20), hipr=(4, 0, -12), chest=(5, 0, -6), head=(-4, 0, 16), footL=(64, 70, 66, 28, 10), footR=(-54, -58, 60, -4, 0), grip=(-4, -132, 560), dir=(.04, -.72, .66), two=1, free=(150, -30, 440), elbow=.55, wrist=(0, 0, 0), curl=78, curl2=22, cloth=0, hair=0),
 'oni': dict(hip=(0, 0, -26), hipr=(6, 0, 4), chest=(8, 0, 6), head=(-10, 0, -8), footL=(104, 34, 58, 16, 0), footR=(-100, -34, 58, -12, 0), grip=(196, -20, 372), dir=(.22, .72, -.60), two=0, free=(-196, -46, 436), elbow=.7, wrist=(0, 0, 0), curl=70, curl2=26, cloth=0, hair=0)}
LOW = dict(hip=(0, 0, -12), hipr=(3, 0, 0), chest=(4, 0, 0), head=(-2, 0, 0), footL=(74, 14, 60, 10, 0), footR=(-74, -14, 60, -10, 0), grip=(-166, 4, 408), dir=(-.22, .62, -.66), two=0, free=(158, -8, 446))


def keys(who, K, fps=30, loop=False, base=None):
    """K: [(秒, 変える値だけ)]。書かない値は前のまま"""
    cur = dict(BASE[who], **(base or {})); T, S = [], []
    for t, c in K: cur = dict(cur, **c); T.append(t); S.append(cur)
    n = int(round(T[-1]*fps)); ts = np.arange(n if loop else n+1)/fps; out = [dict() for _ in ts]
    for k in cur:
        a = A([np.atleast_1d(A(s[k], float)) for s in S]); v = PchipInterpolator(T, a, axis=0)(ts) if len(T) > 1 else np.repeat(a, len(ts), 0)
        for i, o in enumerate(out): o[k] = v[i] if len(v[i]) > 1 else float(v[i][0])
    return out


def gait(who, sec, A0, lift, bob, lean, yaw, arm, st=.6, base=None, fps=30, x=60, crouch=-20):
    n = int(round(sec*fps)); out = []; b = dict(BASE[who], **(base or {})); az = 60 if who == 'hero' else 58
    for i in range(n):
        ph = i/n; p = dict(b)
        for k, sg, o in (('L', 1, 0), ('R', -1, .5)):
            q = (ph+o) % 1
            if q < st: u = q/st; y = -A0+2*A0*u; r = max(0, (u-.62)/.38); pi = 34*r*r-10*max(0, 1-u*6); z = az+lift*.30*r*r
            else: u = (q-st)/(1-st); e = u*u*(3-2*u); y = A0-2*A0*e; pi = 34*(1-u)**2-10*u*u; z = az+lift*np.sin(np.pi*u**.85)+lift*.30*(1-u)**2
            p['foot'+k] = (sg*x, y, z, sg*7, pi)
        w = 2*np.pi*ph; s1 = np.cos(w); p['hip'] = (6*np.sin(w)*-1, 0, crouch-bob*np.cos(2*w+.5)); p['hipr'] = (lean*.45, 3*np.sin(w), yaw*s1); p['chest'] = (lean*.55, -2*np.sin(w), -1.9*yaw*s1); p['head'] = (-lean*.75, 0, yaw*.9*s1)
        f = A(b['free'], float); p['free'] = (f[0], f[1]+arm*s1, f[2]+abs(arm)*.35*max(0, -s1)); g = A(b['grip'], float); p['grip'] = (g[0], g[1]-arm*.35*s1, g[2]+4*np.sin(2*w)); p['cloth'] = (6 if arm < 90 else 16)+5*np.sin(2*w); p['hair'] = (12 if arm < 90 else 38)+9*np.sin(2*w+1); out.append(p)
    return out


def breathe(who, sec, amp, base=None, fps=30):
    n = int(sec*fps); out = []; b = dict(BASE[who], **(base or {}))
    for i in range(n):
        w = 2*np.pi*i/n; s, p = np.sin(w), dict(b); p['hip'] = tuple(A(b['hip'])+[0, 0, amp*.35*s]); p['chest'] = tuple(A(b['chest'], float)-[amp*.32*np.sin(w-.4), 0, 0]); p['head'] = tuple(A(b['head'], float)+[amp*.25*np.sin(w-.9), 0, amp*.25*np.sin(w*1+.5)])
        p['grip'] = tuple(A(b['grip'], float)+[0, 0, amp*.55*np.sin(w-.5)]); p['free'] = tuple(A(b['free'], float)+[0, 0, amp*.6*np.sin(w-.5)]); p['cloth'] = 2.5*np.sin(w*2); p['hair'] = 2*np.sin(w-1); out.append(p)
    return out


def hero():
    st = {}; R = 'hero'; k = keys
    st['idle'] = breathe(R, 3.2, 5, LOW), 1; st['guard'] = breathe(R, 2.4, 6), 1
    st['walk'] = gait(R, 1.0, 62, 26, 5, 6, 7, 42, base=LOW, x=50, crouch=-10), 1
    st['run'] = gait(R, .60, 128, 92, 13, 24, 11, 95, st=.36, base=dict(LOW, grip=(-168, 70, 470), dir=(-.25, .80, -.30), free=(140, -40, 520)), x=36, crouch=-22), 1
    g = {}
    st['slash1'] = k(R, [(0, g), (.14, dict(grip=(-66, -30, 790), dir=(-.25, .72, .62), chest=(-4, 0, -34), hip=(0, 14, -14), head=(0, 0, 40))), (.20, dict(grip=(-52, -82, 790), dir=(-.18, .05, 1), chest=(4, 0, -16), footR=(-46, -110, 74, -2, -8))), (.26, dict(grip=(6, -172, 660), dir=(.05, -1, .12), chest=(14, 0, 8), hip=(0, -34, -34), footR=(-44, -132, 60, 0, 0), cloth=-16)), (.33, dict(grip=(84, -110, 480), dir=(.66, -.40, -.62), chest=(20, 0, 34), head=(-8, 0, -26), hip=(0, -46, -44), cloth=12, hair=24)), (.52, dict(chest=(18, 0, 36), cloth=0, hair=4))]), 0
    e1 = dict(grip=(84, -110, 480), dir=(.66, -.40, -.62), chest=(18, 0, 36), head=(-8, 0, -26), hip=(0, -46, -44), footR=(-44, -132, 60, 0, 0))
    st['slash2'] = k(R, [(0, e1), (.10, dict(grip=(98, -72, 470), dir=(.80, .15, -.58), chest=(16, 0, 46), hip=(0, -50, -54))), (.19, dict(grip=(18, -186, 590), dir=(.02, -1, -.05), chest=(6, 0, 4), hip=(0, -66, -34), footL=(60, 4, 76, 14, 14), cloth=-14)), (.27, dict(grip=(-104, -84, 742), dir=(-.62, -.10, .80), chest=(-6, 0, -34), head=(0, 0, 32), hip=(0, -72, -20), footL=(58, -12, 60, 16, 0), hair=20)), (.46, dict(chest=(-4, 0, -38), cloth=0, hair=2))]), 0
    e2 = dict(grip=(-104, -84, 742), dir=(-.62, -.10, .80), chest=(-4, 0, -38), head=(0, 0, 32), hip=(0, -72, -20), footL=(58, -12, 60, 16, 0), footR=(-44, -132, 60, 0, 0))
    st['slash3'] = k(R, [(0, e2), (.18, dict(grip=(-4, -34, 866), dir=(0, .86, .50), chest=(-15, 0, -4), head=(8, 0, 6), hip=(0, -50, 6), footR=(-46, -160, 96, 0, -12))), (.26, dict(grip=(0, -120, 850), dir=(0, -.1, 1), chest=(-4, 0, 0), hip=(0, -84, -6))), (.33, dict(grip=(0, -196, 620), dir=(0, -1, -.02), chest=(20, 0, 2), hip=(0, -112, -52), footR=(-46, -206, 60, 0, 0), cloth=-24)), (.39, dict(grip=(2, -160, 486), dir=(0, -.80, -.55), chest=(32, 0, 2), head=(-22, 0, 0), hip=(0, -116, -84), cloth=14, hair=30)), (.80, dict(chest=(30, 0, 2), cloth=0, hair=4))]), 0
    st['heavy'] = k(R, [(0, g), (.30, dict(grip=(112, 6, 520), dir=(.30, .95, -.02), chest=(16, 0, 44), head=(-10, 0, -36), hip=(0, 26, -66), hipr=(6, 0, 6), footR=(-54, -80, 60, 0, 0))), (.62, dict(grip=(114, 14, 516), hip=(0, 28, -72))), (.70, dict(grip=(30, -168, 590), dir=(.35, -.94, 0), chest=(14, 0, 10), hip=(0, -62, -60), footR=(-50, -190, 60, -4, 0), cloth=-24)), (.77, dict(two=0, grip=(-150, -160, 640), dir=(-.86, -.48, .10), chest=(8, 0, -42), head=(-4, 0, 38), free=(170, 40, 520), hair=34)), (.84, dict(grip=(-222, -20, 660), dir=(-.80, .58, .14), chest=(6, 0, -54), cloth=12)), (1.25, dict(chest=(6, 0, -50), cloth=0, hair=4))]), 0
    st['parry'] = k(R, [(0, g), (.06, dict(grip=(-66, -118, 700), dir=(.86, -.20, .42), chest=(-2, 0, -14), hip=(0, 6, -26))), (.13, dict(grip=(-58, -150, 712), dir=(.88, -.30, .34), chest=(4, 0, -4), hip=(0, -8, -34), cloth=-10)), (.20, dict(grip=(-70, -96, 690), dir=(.84, .10, .50), chest=(-9, 0, -16), hip=(0, 26, -30), cloth=14, hair=-12)), (.45, dict(grip=(-60, -112, 690), dir=(.80, -.05, .58), chest=(-3, 0, -14), cloth=0, hair=0))]), 0
    st['dodge'] = k(R, [(0, LOW), (.08, dict(hip=(0, -10, -92), chest=(30, 0, 0), head=(-28, 0, 0), footR=(-60, -120, 66, 0, 0), footL=(60, 110, 84, 10, 40), grip=(-176, 90, 420), dir=(-.3, .9, -.05), free=(150, -90, 460), cloth=22)), (.24, dict(hip=(0, -30, -122), chest=(38, 0, 0), footR=(-60, -150, 60, 0, 0), footL=(60, 150, 92, 10, 58), cloth=34, hair=44)), (.46, dict(LOW, cloth=0, hair=0))]), 0
    st['hurt'] = k(R, [(0, g), (.07, dict(hip=(0, 34, -30), chest=(-22, 6, 16), head=(18, 0, -10), grip=(-40, -90, 610), dir=(-.35, -.3, .88), footL=(66, 104, 64, 26, 6), cloth=-34, hair=-14)), (.22, dict(hip=(0, 40, -48), chest=(20, 4, 8), head=(-6, 0, 0), cloth=16)), (.55, dict(BASE[R]))]), 0
    st['lift_cloth'] = k(R, [(0, LOW), (.35, dict(free=(66, -128, 700), elbow=.9, curl2=50, head=(6, 0, 6))), (.55, dict(free=(58, -150, 706), curl2=70, cloth=-10)), (.95, dict(free=(66, -168, 838), cloth=-86, head=(-6, 0, 4))), (1.6, dict(cloth=-90, head=(-8, 0, -10))), (2.2, dict(cloth=-88, head=(-6, 0, 12))), (2.6, dict(free=(58, -150, 720), cloth=-14, head=(0, 0, 0))), (3.0, dict(LOW, cloth=0, curl2=22, elbow=.55))]), 0
    return st


def oni():
    st = {}; R = 'oni'; k = keys; g = {}
    st['idle'] = breathe(R, 4.0, 13), 1
    st['walk'] = gait(R, 1.7, 88, 40, 12, 12, 10, 48, base=dict(footL=(100, 0, 58, 10, 0)), x=86, crouch=-22), 1
    st['sweep'] = k(R, [(0, g), (.55, dict(grip=(236, 96, 560), dir=(.62, .78, .06), chest=(6, 0, 50), hipr=(6, 0, 16), hip=(26, 26, -44), head=(-8, 0, -44), footL=(112, 70, 58, 30, 0), free=(-150, -150, 520))), (.85, dict(grip=(238, 104, 566), chest=(6, 0, 54))), (.97, dict(grip=(150, -200, 520), dir=(.55, -.84, -.12), chest=(16, 0, 18), hip=(8, -40, -58), footR=(-104, -110, 58, -8, 0))), (1.05, dict(grip=(-30, -250, 490), dir=(-.35, -.93, -.14), chest=(18, 0, -18), hipr=(8, 0, -14), free=(-210, 40, 500))), (1.14, dict(grip=(-128, -186, 480), dir=(-.93, -.34, -.06), chest=(18, 0, -44), head=(-10, 0, 40), hip=(-14, -56, -62))), (1.55, dict(chest=(18, 0, -48))), (2.2, BASE[R])]), 0
    st['slam'] = k(R, [(0, g), (.60, dict(grip=(120, -20, 940), dir=(.05, .74, .66), chest=(-20, 0, 6), head=(14, 0, 0), hip=(0, 34, -8), footR=(-104, -70, 84, -8, -8), two=.0, free=(-120, -170, 640))), (.92, dict(grip=(118, -10, 948), chest=(-24, 0, 6))), (1.02, dict(grip=(96, -210, 800), dir=(0, -.55, .83), chest=(10, 0, 0), hip=(0, -40, -40), footR=(-104, -140, 58, -6, 0))), (1.09, dict(grip=(70, -272, 440), dir=(-.04, -.97, -.24), chest=(38, 0, -8), head=(-26, 0, 0), hip=(0, -78, -112), free=(-190, 60, 460))), (1.14, dict(grip=(66, -250, 352), dir=(-.04, -.91, -.40), chest=(46, 0, -8), hip=(0, -82, -132))), (1.75, dict(chest=(44, 0, -8))), (2.5, BASE[R])]), 0
    st['roar'] = k(R, [(0, g), (.45, dict(hip=(0, 0, -70), chest=(34, 0, 0), head=(10, 0, 0), free=(-150, -90, 420))), (.80, dict(hip=(0, -8, -16), chest=(-22, 0, 0), head=(-30, 0, 0), free=(-300, 10, 640), curl2=5, grip=(280, 20, 560), dir=(.55, .45, -.55))), (1.0, dict(chest=(-24, 0, 4), head=(-32, 0, 8))), (1.2, dict(chest=(-23, 0, -4), head=(-30, 0, -8))), (1.4, dict(chest=(-24, 0, 4), head=(-32, 0, 7))), (1.6, dict(chest=(-22, 0, -3), head=(-28, 0, -5))), (2.4, dict(BASE[R], curl2=26))]), 0
    st['stagger'] = k(R, [(0, g), (.10, dict(chest=(-20, 8, -26), head=(20, 0, 20), hip=(-14, 40, -40), free=(-240, 40, 560), footR=(-116, 40, 64, -20, 6))), (.40, dict(chest=(24, 4, -10), head=(10, 0, 0), hip=(-10, 50, -78))), (1.0, BASE[R])]), 0
    kn = dict(hip=(0, 20, -238), hipr=(8, 0, 0), chest=(26, 0, 6), head=(20, 0, 0), footL=(112, -120, 58, 10, 0), footR=(-98, 214, 84, -6, 62), free=(-150, -110, 330), grip=(214, -60, 330), dir=(.35, .72, -.55))
    st['kneel'] = k(R, [(0, g), (.18, dict(chest=(-14, 6, -16), hip=(0, 30, -60), head=(16, 0, 0), footR=(-104, 90, 70, -8, 20))), (.55, kn), (.75, dict(chest=(36, 0, 6), hip=(0, 14, -250))), (1.3, dict(chest=(28, 0, 6), hip=(0, 18, -240))), (2.1, dict(chest=(34, 0, 6), hip=(0, 16, -246))), (2.6, dict(chest=(12, 0, 0), hip=(0, -10, -120), footR=(-100, 60, 60, -8, 20))), (3.1, BASE[R])]), 0
    st['release'] = k(R, [(0, kn), (.8, dict(footL=(100, 196, 84, 6, 62), footR=(-98, 214, 84, -6, 62), hip=(0, 0, -196), chest=(10, 0, 0), head=(6, 0, 0), grip=(236, -20, 330), dir=(.7, -.55, -.35))), (1.8, dict(chest=(-6, 0, 0), head=(-26, 0, 0), free=(-176, -40, 330))), (3.0, dict(chest=(-4, 0, 0), head=(-22, 0, 6))), (4.0, dict(chest=(24, 0, 0), head=(26, 0, 0), free=(-60, -150, 400), curl2=40)), (4.8, dict(chest=(26, 0, 0), head=(28, 0, 0)))]), 0
    return st


ALL = {'hero': hero, 'oni': oni}
