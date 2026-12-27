"""開発者の動き。体は主人公の動きのまま、左腕でパソコンをクラッチバッグのように抱える（kaihatsu_<元の名>）。
構えと技（pc_guard, pc_1〜）は、左の前腕に開いて載せ、右手で打つ。場所はすべて、休みの姿勢の座標で書き、胸の動きに乗せる。
python tools/pc_motion.py → $WORK/pc.pkl"""
import copy, json, os, pickle, sys
from motion import *
import body_base as B, pc_hand as HD
U = 905/1.70; HJ = B.rig()[5].J; R = Rig('hero'); J = R.j; WORK = os.environ['WORK']
F0 = nz(A(HJ['Middle'][0])-J['HandL']); N0 = A([-1., 0, 0]); N0 = nz(N0-F0*(N0 @ F0)); H0 = np.stack([F0, N0, np.cross(F0, N0)], 1); MX = np.diag([-1., 1, 1])


def hand(k, f, n):
    """手の向き。f: 指の向き, n: 手のひらの向き"""
    f, n = nz(A(f, float)), A(n, float); n = nz(n-f*(n @ f)); H = np.stack([f, n, np.cross(f, n)], 1)
    if k == 'L': return H @ H0.T
    Q = MX @ H0; Q = np.stack([Q[:, 0], Q[:, 1], np.cross(Q[:, 0], Q[:, 1])], 1); return H @ Q.T


GP = json.load(open(HD.FILE)) if os.path.exists(HD.FILE) else HD.solve(); PH = GP['h']; HL, HB = .0058*U, .0125*U; PTS = {k: HD.pts(GP[k]) for k in ('plate', 'hook', 'type')}


def world(k, W, Dh, g): return A(W)+(PTS[g] if k == 'L' else PTS[g]*[-1, 1, 1]) @ A(Dh).T      # 手の表面の点


def sink(X, O, M_, op=0.):
    """パソコンの中へ入った深さ。(本体, ふた)"""
    p = (X-O) @ M_; a = np.radians(op); r = A([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]]); l = p @ r; o = []
    for v, lo, hi in ((p, -HB, 0.), (l, 0., HL)): e = np.minimum.reduce([v[:, 0], .222*U-v[:, 0], .1625*U-np.abs(v[:, 2]), v[:, 1]-lo, hi-v[:, 1]]); o.append(float(max(e.max(), 0)))
    return o


def basis(q, follow=1.):
    """休みの座標 → 世界。follow<1: 胸の傾きを少しだけ受ける"""
    P = A(q['hip'], float)+q['Rh'] @ (J['Spine']-J['Hips']); P = P+q['Rs'] @ (J['Chest']-J['Spine']); C = q['Rc'] if follow >= 1 else rod(follow, q['Rc']); return P, C


def frames(P, C, O, x, y, op, k=1.):
    """パソコン。O: ちょうつがいの真ん中, x: 手前の縁の向き, y: 上, op: 開き（度）"""
    x = nz(A(x, float)); y = A(y, float); y = nz(y-x*(x @ y)); M_ = np.stack([x, y, np.cross(x, y)], 1); W = P+C @ (A(O, float)-J['Chest']); B_ = C @ M_; a = np.radians(op); r = A([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]]); return (W, B_), (W, B_ @ r)


# 抱える：左わきに、横長に。前の下の角を、手のひらで包む
T_ = np.radians(16); DZ, DX = A([-.12, -np.cos(T_), np.sin(T_)]), A([.0, -np.sin(T_), -np.cos(T_)]); CEN = A([122., -44, 580]); DY = nz(np.cross(DZ, DX)); DZ = nz(np.cross(DX, DY)); PHI = np.radians(24)
def clutch():
    """手のひらをふたの面に付け、指を下の縁に掛ける"""
    f = DX*np.cos(PHI)+DZ*np.sin(PHI); D = hand('L', f, -DY); X = PTS['hook'] @ D.T; n = -(X @ DY); k = (n > PH-.2) & (n < PH+HL+HB); e = (X[k] @ DX)[(X[k] @ DX) > 8].min(); O = CEN-DX*59; W = O+DY*(HL+PH)+DX*(.222*U-e-.4)+DZ*46; return O, W, f
CLO, CLW, CLF = clutch()


def carry_pc(q, t=0., sway=0.):
    """抱えた姿。走る時は、腕ごとわきへ締める"""
    P, C = basis(q); d = A([0, sway*.5, sway]); q['pc'], q['lid'] = frames(P, C, CLO+d, DX, DY, 0); q['ovL'] = (P+C @ (CLW+d-J['Chest']), C @ hand('L', CLF, -DY), C @ A([.75, 1, .1]), 1.); q.update(lw=1., two=0., hold=0., pin=1., u=0., rdy=0.); q.pop('sw', None); return q


def wear(S, lp, v, amp=2.):
    S = copy.deepcopy(S); n = len(S)
    for i, q in enumerate(S): carry_pc(q, sway=amp*np.sin(4*np.pi*i/n) if lp else 0)
    return S, lp, v


# 開いて構える。x は体の方、y は上
DECK = dict(O=(20, -243, 612), x=(0, 1, .10), y=(0, -.10, 1), op=112.)
def pose(q, O, x, y, op, wL, wR, fL=(-.45, -.88, .05), nL=(0, 0, 1), eL=(.7, .3, -1.), fR=(.22, -.95, -.22), nR=(.1, -.1, -1), eR=(-.9, .35, -.55), curl=1., hold=1., mL=1., mR=1., follow=.7):
    P, C = basis(q, follow); g = lambda w: P+C @ (A(w, float)-J['Chest']); q['pc'], q['lid'] = frames(P, C, O, x, y, op); Bm = q['pc'][1]; up = Bm[:, 1]; DL = C @ hand('L', fL, nL); DL = turnto(DL @ N0, up) @ DL; wl = g(wL); wl = wl+up*((q['pc'][0]-wl) @ up-HB-PH-.2); DR = C @ hand('R', fR, nR); wr = g(wR)
    for _ in range(3):      # 右手は、面に触れる所で止める
        X = world('R', wr, DR, 'type'); p = (X-q['pc'][0]) @ Bm; k = (p[:, 0] > -3) & (p[:, 0] < .222*U) & (np.abs(p[:, 2]) < .1625*U); wr = wr+up*max(0., -float(p[k, 1].min(initial=0))) if k.any() else wr
    q['ovL'] = (wl, DL, C @ A(eL, float), mL); q['ovR'] = (wr, DR, C @ A(eR, float), mR); q.update(lw=0., two=curl, hold=hold, pin=1., u=0., rdy=0.); q.pop('sw', None); return q


WL, WR = A([50., -94, 588]), A([-20., -118, 638])
KEYS = [(0, 0), (-10, -8), (12, -14), (-4, -18), (18, -4), (-16, -12), (6, -20), (-8, -2)]      # 打つ場所のずれ
def typing(t, rate=9., amp=5.):
    """指先が順に落ちる。手首は小さく跳ね、場所を少しずつ変える"""
    k = t*rate; i = int(k) % len(KEYS); a, b = A(KEYS[i], float), A(KEYS[(i+1) % len(KEYS)], float); s = k-int(k); p = a+(b-a)*(s*s*(3-2*s)); return A([p[0]*.8, p[1]*.6, amp*np.sin(np.pi*s)-1.5])


def stand(A_, sec, start=0):
    S0 = A_['idle'][0]; n = int(round(sec*FPS)); return [copy.deepcopy(S0[(start+i) % len(S0)]) for i in range(n+1)]


kf = lambda t, K: PchipInterpolator([k for k, _ in K], A([v for _, v in K], float))(np.clip(t, K[0][0], K[-1][0]))


def upright(S, lean=0.):
    """刀の構えの半身を、パソコンを見る立ち姿へ。腰の向きは少しだけ残す"""
    for q in S:
        y = M.yaw_of(q['Rc'] @ -Y); f = M.rz(-.75*y); q['Rs'], q['Rc'] = f @ q['Rs'], f @ q['Rc']; q['Rn'] = q['Rc'] @ eul((8, 0, 0)); q['Rk'] = M.rz(M.yaw_of(q['Rc'] @ -Y)*.4) @ eul((13+lean, 0, 0))
    return S


def guard(A_):
    S = upright(stand(A_, 5)[:150]); n = len(S)
    for i, q in enumerate(S): t = i/FPS; b = 1.2*np.sin(2*np.pi*i/n*2); busy = ss_(np.sin(2*np.pi*t/2.)); pose(q, A(DECK['O'])+[0, 0, b], DECK['x'], DECK['y'], DECK['op'], WL+[0, 0, b], WR+[0, 0, b]+typing(t, 8, 4)*busy+A([0, 0, 5])*(1-busy))
    return S, True, 0.
ss_ = lambda x: float(np.clip(x*1.6+.5, 0, 1))


def attack(A_, k):
    """1: 素早く打って Enter / 2: 画面を横へなで払う / 3: 両手で突き出し、画面を敵へ向ける"""
    T = {1: .80, 2: .85, 3: 1.25}[k]; hit = {1: .34, 2: .36, 3: .52}[k]; S = upright(stand(A_, T)); O, x, y, op = A(DECK['O'], float), A(DECK['x'], float), A(DECK['y'], float), DECK['op']
    for i, q in enumerate(S):
        t = i/FPS
        if k == 1:
            up = float(kf(t, [(0, 0), (hit-.18, 0), (hit-.07, 92), (hit, -5), (hit+.12, -3), (T, 0)])); d = typing(t, 15, 5)*(1 if t < hit-.18 else 0); push = float(kf(t, [(0, 0), (hit-.07, -6), (hit, 10), (hit+.15, 7), (T, 0)])); dip = float(kf(t, [(0, 0), (hit-.05, 0), (hit+.03, -9), (hit+.18, -2), (T, 0)])); g = float(kf(t, [(0, 0), (hit-.08, -.7), (hit+.03, 1), (hit+.16, .6), (T, 0)])); body(q, push, (13*g, 0, -9*g), 20*max(g, 0), 34*max(g, 0), 0); pose(q, O+[0, 0, dip], x, y, op, WL+[0, 0, dip], WR+d+[-6 if t > hit-.18 else 0, -8, up+dip*.5], fR=(.2, -.95, -.22+up*.006))
        if k == 2:
            u = float(kf(t, [(0, 0), (hit-.14, 0), (hit+.10, 1), (hit+.24, 1), (T, 0)])); a = kf(t, [(0, (0, 0, 0)), (hit-.14, (62, -10, 26)), (hit, (8, -34, 20)), (hit+.11, (-116, -40, 40)), (hit+.24, (-122, -26, 34)), (T, (0, 0, 0))]); w = float(kf(t, [(0, 0), (hit-.14, 9), (hit+.11, -20), (hit+.24, -18), (T, 0)])); body(q, 8*u, (7*u, 0, w*1.9), 16*u, 26*u, 0); pose(q, O, x, y, op, WL, WR+a, fR=(.2-.9*u, -.95+.2*u, -.1), nR=(.1-.7*np.sin(np.pi*u), -.2, -1+.3*u))
        if k == 3:      # 左の手のひらの上で、くるりと回して画面を敵へ向け、突き出す。右手は横へ開く
            r = float(kf(t, [(0, 0), (hit-.26, 0), (hit, 1), (hit+.30, 1), (T-.10, 0), (T, 0)])); p = float(kf(t, [(0, 0), (hit-.18, -22), (hit, 48), (hit+.10, 42), (hit+.30, 40), (T, 0)])); h = float(kf(t, [(0, 0), (hit-.18, 8), (hit, 30), (hit+.30, 26), (T, 0)]))
            sp = float(kf(t, [(0, 0), (hit-.20, 0), (hit, 1), (hit+.34, 1), (T, 0)])); ph = np.clip((t-hit+.20)/.20, 0, 1); body(q, p*.42, (p*.24, 0, -14*r), 24*sp, 62*sp, 16*np.sin(np.pi*ph)); a = -np.pi*r; c, s_ = np.cos(a), np.sin(a); Rz = A([[c, -s_, 0], [s_, c, 0], [0, 0, 1]]); x2 = Rz @ nz(x); y2 = Rz @ nz(y); m2 = O+nz(x)*59+[0, -p, h]; O2 = m2-x2*59; fw = A([-.45, -.88, .05])
            R_ = kf(t, [(0, tuple(WR)), (hit-.24, (-122, -112, 668)), (hit, (-150, -168, 676)), (hit+.30, (-146, -160, 670)), (T-.14, (-120, -118, 664)), (T, tuple(WR))]); o_ = float(kf(t, [(0, 0), (hit-.24, .6), (hit, 1), (hit+.30, 1), (T-.14, .5), (T, 0)]))
            pose(q, O2, x2, y2, op, WL+[0, -p, h], R_, fL=fw, fR=(.22-.75*o_, -.95+.2*o_, -.22+.3*o_), nR=(.1+.5*o_, -.1-.2*o_, -1+.2*o_), hold=1-.8*o_)
    return S, False, 0.


def body(q, fwd, rot, low=0., step=0., lift=0.):
    """腰から上を、前後の移動とひねりへ預ける。足は床に残る"""
    q['hip'] = A(q['hip'], float)+[0, -fwd-step*.45, -abs(fwd)*.10-low]; q['fL'] = A(q['fL'], float)+[0, -step, lift]; q['fR'] = A(q['fR'], float)+[0, step*.25, 0]; e = eul(rot); h = eul((rot[0]*.4, 0, rot[2]*.45)); q['Rh'] = h @ q['Rh']; q['Rs'] = eul(tuple(.7*a for a in rot)) @ q['Rs']; q['Rc'] = e @ q['Rc']; q['Rn'] = eul((rot[0]*.6, 0, rot[2]*.7)) @ q['Rn']; q['Rk'] = eul((rot[0]*.2, 0, rot[2]*.4)) @ q['Rk']


def all_clips(A_):
    o = {'kaihatsu_'+n: wear(*A_[n]) for n in ('idle', 'walk', 'brisk', 'run', 'dodge', 'hurt', 'down', 'fallen', 'jump', 'boundR', 'boundL')}; o['pc_guard'] = guard(A_)
    for k in (1, 2, 3): o[f'pc_{k}'] = attack(A_, k)
    return o


def check(o):
    """手がパソコンへ入った深さの、いちばん大きい所（mm）"""
    for n, (S, *_) in o.items():
        w = dict(L=[0, 0], R=[0, 0])
        for q in S:
            G = json.load(open(f'{B.ROOT}/art/base/grips.json')); D, P = R.solve(q); op = np.degrees(np.arctan2(*( (q['pc'][1].T @ q['lid'][1])[[1, 0], 0])))
            for k in 'LR':
                g = ('hook' if q['lw'] > .5 else 'plate') if k == 'L' else 'type'; v = sink(world(k, P['Hand'+k], D['Hand'+k], g), *q['pc'], op); w[k] = np.maximum(w[k], v)
        print(f'{n:16}', {k: [round(float(a)/U*1000, 1) for a in v] for k, v in w.items()})


if __name__ == '__main__':
    A_ = pickle.load(open(f'{WORK}/hero_all.pkl', 'rb')); o = all_clips(A_); pickle.dump(o, open(f'{WORK}/pc.pkl', 'wb')); check(o)
