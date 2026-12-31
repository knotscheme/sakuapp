"""陽子の重み：服・手・脚・首を骨へ預ける → $WORK/yoko_rig.npz (W, names)。髪は yoko_kami、スカートとスカーフは yoko_nuno の揺れる骨。
重みは「場所」だけで決める（部品ごとに決めない）。重なっている部品どうしが、曲げた時に離れて穴になるのを防ぐため"""
import os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import yoko_sk as Y; Y.shiage()
import body_base as B
from yoko_atama import TE
from yoko_nuno import Nuno
A = np.array; N = B.NAMES; I = {n: i for i, n in enumerate(N)}; J = B.J; nz = B.nz
ss = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1)); WORK = os.environ['WORK']; FUKU = os.environ.get('FUKU', 'final')      # FUKU=kitsune などで、着せ替えの姿に付ける
MIR = A([I[n[:-1]+dict(L='R', R='L')[n[-1]]] if n[-1] in 'LR' and n[:-1]+dict(L='R', R='L')[n[-1]] in I else I[n] for n in N])      # 左右を入れ替えた番号


def limit(W, k=4): W = W.copy(); W[W < np.sort(W, 1)[:, -k][:, None]] = 0; W[W < .01] = 0; return W/W.sum(1, keepdims=True)


def arm(P, W):
    """腕（左。P は左へ写した点）：肩→肘→手首。肘は幅 60 の間で半分ずつ曲げる"""
    u, e, w = J['UpperArmL'], J['ForearmL'], J['HandL']; at = lambda a, b: (P-a) @ (b-a)/((b-a) @ (b-a)); d1, d2 = nz(e-u), nz(w-e)
    te = ss((P-e) @ nz(d1+d2), -32, 32); tw = ss((P-w) @ d2, -20, 8); ts = ss((P-u) @ nz(d1+A([.75, 0, .1])), -36, 34)      # 肩は、胸から上腕へ幅 70 で渡す
    a = at(u, e); U = np.stack([np.interp(a, [.05, .5], [1, 0]), np.interp(a, [.05, .5, .95], [0, 1, 0]), np.interp(a, [.5, .95], [0, 1])], 1); b = at(e, w); Fo = np.stack([np.interp(b, [.05, .33, .66, .95], np.eye(4)[i]) for i in range(4)], 1)
    o = np.zeros((len(P), len(N))); ix = [I[n+'L'] for n in ('UTwA', 'UTwB', 'UpperArm')]; iy = [I[n+'L'] for n in ('Forearm', 'FTwA', 'FTwB', 'FTwist')]
    o[:, ix] = U*np.clip(1-2*te, 0, 1)[:, None]; o[:, I['ElbowL']] = 1-np.abs(1-2*te); o[:, iy] = Fo*np.clip(2*te-1, 0, 1)[:, None]
    f = np.clip(1-2*tw, 0, 1)[:, None]; o[:, ix+iy+[I['ElbowL']]] *= f; o[:, I['WristL']] = 1-np.abs(1-2*tw); o[:, I['HandL']] = np.clip(2*tw-1, 0, 1)
    o *= np.clip(2*ts-1, 0, 1)[:, None]; o[:, I['ShL']] = 1-np.abs(1-2*ts); o[:, I['Chest']] = np.clip(1-2*ts, 0, 1); return o


def trunk(P):
    """胴と首：腰→背→胸→首→頭"""
    x, y, z = P.T; o = np.zeros((len(P), len(N))); a, b = ss(z, 528, 580), ss(z, 590, 668); r = np.hypot(x/46, (y-20)/50)
    n = ss(z+.25*(y-20), 700, 752)*(1-ss(r, 1.05, 1.45)); h = ss(z-(765+(y+45)*.39), -34, 6)*(z > 735)
    o[:, I['Hips']] = 1-a; o[:, I['Spine']] = a*(1-b); o[:, I['Chest']] = a*b*(1-n); o[:, I['Neck']] = a*b*n; o[:] *= (1-h)[:, None]; o[:, I['Head']] = h; return o


def upper(P, do=False, eri=False):
    """服の上半身：胴と腕を、わきの下の境で分ける。わきより上は肩の渡しだけ、下は胴と袖が別々に動く"""
    sg = np.where(P[:, 0] < 0, -1., 1.); Q = P*np.c_[sg, sg*0+1, sg*0+1]; a, t = arm(Q, None), trunk(P); u, e = J['UpperArmL'], J['ForearmL']; d = nz(e-u); s = np.clip((Q-u) @ d, -60, 260); off = np.linalg.norm(Q-u-s[:, None]*d, axis=1)      # 腕の芯からの離れ
    side = (Q-u) @ nz(np.cross(d, [0, 1., 0])); inn = side if nz(np.cross(d, [0, 1., 0]))[0] < 0 else -side      # 芯より胴の側
    k = 1-ss(inn-np.interp(s, [0, 40, 90], [32, 30, 33]), -5, 9)*np.maximum(ss(s, 6, 34), ss(inn, 30, 46))
    if do: k = k*ss(P[:, 2], 684, 726)      # 胴の布は、肩の上だけ腕に付く。わきの下まで付けると、腕を上げた時に胸の横がふくらむ
    if eri: k = k*(1-.9*ss(P[:, 1], -4, 26))      # 襟の背の側は、背中に乗せたまま（腕に付けると、角が外へ反る）
    c = a[:, I['Chest']].copy(); a[:, I['Chest']] = 0; o = a*k[:, None]; o += t*(c*k+(1-k))[:, None]
    m = sg < 0; o[m] = o[m][:, MIR]; return o


def leg(P, q, tabi=False):
    """脚：腰→もも→膝→すね→足首。膝は 80 の間で曲げる"""
    sg = 1 if q == 'L' else -1; t_, k_, f_ = J['Thigh'+q], J['Shin'+q], J['Foot'+q]; o = np.zeros((len(P), len(N))); kn = ss((P-k_-[0, 4, 0]) @ nz(nz(k_-t_)+nz(f_-k_)), -40, 40); hp = ss(P[:, 2], 408, 470); an = ss(-P[:, 2]+(P[:, 1]-f_[1])*.35, -84, -44)
    if tabi: an = ss(-P[:, 2]+np.clip(f_[1]-P[:, 1], 0, None)*.5, -104, -56)      # 足袋：かかと・甲・つま先は足に固く付け、足首の上だけで曲げる（つま先がすねに付くと、草履へ沈む）
    o[:, I['Thigh'+q]] = np.clip(1-2*kn, 0, 1); o[:, I['Knee'+q]] = 1-np.abs(1-2*kn); o[:, I['Shin'+q]] = np.clip(2*kn-1, 0, 1); o *= (1-an)[:, None]; o[:, I['Foot'+q]] = an; o *= (1-np.clip(hp*1.2, 0, 1))[:, None]; o[:, I['Hip'+q]] = np.clip(hp*1.2, 0, 1); return o


def hand5():
    """指の関節。手は手首から TE 倍なので、関節も同じだけ手首へ寄せる"""
    R = B.rig(); H = R[5]; c = J['HandL']; H.J = {n: [c+(A(p)-c)*TE for p in P] for n, P in H.J.items()}; return R[4], H


def build():
    k = np.load(f'{WORK}/yoko_{FUKU}.npz'); V = k['V'].astype(float); F = k['F']; nm = k['names'].astype(str)[k['part']]; w = k['w'].astype(str)[k['part']]; BW, _ = hand5(); nu = Nuno(V, nm); import yoko_kami as K
    ka = K.Kami(f'{WORK}/yoko_{FUKU}.npz'); names = N+[b for b in nu.names]+[b for b in ka.hair]; W = np.zeros((len(V), len(N)))
    up = np.isin(w, ('torso', 'sleeve', 'collar', 'tie')); W[up] = upper(V[up]); m = np.isin(w, ('torso', 'tie')); assert m.any(); W[m] = upper(V[m], True); m = w == 'collar'; W[m] = upper(V[m], eri=True)      # 名札も、下の胴と同じ重み（別にすると胴へ埋まる）
    for q in 'LR':
        m = nm == 'leg_'+q; W[m] = leg(V[m], q); s = 1 if q == 'L' else -1; m = (w == 'foot') & (V[:, 0]*s > 0); W[m] = np.eye(len(N))[I['Foot'+q]]
        m = nm == 'hand_'+q; X = BW[k['bi'][m]]; h = [I[f+'L'] for f in B.FING+['Hand']]; Z = np.zeros_like(X); Z[:, h] = X[:, h]; Z[Z.sum(1) < .05, I['HandL']] = 1; Z /= Z.sum(1, keepdims=True); P = V[m]*[s, 1, 1]; t = ss((P-J['HandL']) @ nz(J['HandL']-J['ForearmL']), -20, 8)
        a = arm(P, None); a = np.where((t < 1)[:, None], a, 0); a[:, I['HandL']] = 0; a[t >= 1] = 0; r = 1-a.sum(1); Z = Z*r[:, None]+a; W[m] = Z if q == 'L' else Z[:, MIR]
    W = np.hstack([W, np.zeros((len(V), len(names)-len(N)))]); nu.weights(V, nm, W, names, w)
    if FUKU == 'kitsune':      # 面は、右前の布と腰に固く付ける。足袋は足首で曲がる
        m = A([a[:3] == 'men' or a[:4] == 'mimi' for a in nm]); W[m] = 0; W[m, I['Hips']] = .3; W[m, names.index('Suso14_0')] = .7
        for q in 'LR': m = (w == 'foot') & A([x[-2:] == '_'+q for x in nm]); W[m] = 0; W[m, I['Foot'+q]] = 1; m = nm == 'tabi_'+q; W[m] = 0; W[m, :len(N)] = leg(V[m], q, True)
    m = np.isin(w, ('head', 'hair', 'himo', 'wa', 'sage_a', 'sage_b', 'suzu', 'neck')); hw = ka.W.T; W[m] = 0; W[np.ix_(m, [names.index(b) for b in ka.bone])] = hw[m]      # 首から上は、髪の仕掛けと同じ重み
    W = limit(W); return W, names


if __name__ == '__main__':
    W, names = build(); np.savez_compressed(WORK+('/yoko_rig.npz' if FUKU == 'final' else f'/yoko_{FUKU}_rig.npz'), W=W.astype(np.float32), names=names); print('点', len(W), '骨', len(names), '一点の骨の数', (W > 0).sum(1).max(), '重みの無い点', int((W.sum(1) < .99).sum()))
