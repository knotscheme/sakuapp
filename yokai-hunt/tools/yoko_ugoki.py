"""主人公の全部の動きを、陽子の骨（yoko_sk）で解き直す → $WORK/yoko_ugoki.pkl {名前: (コマの並び, 繰り返しか, 速さ)}
刀の握り・足の着く所は動きの側にあるので、骨の長さが違っても、手は柄を離れず、足は滑らない"""
import os, pickle, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import yoko_sk; yoko_sk.shiage()
import motion
from body_base import axang
A = np.array; nz = lambda v: v/(np.linalg.norm(v)+1e-9); MOMO = 64.      # 足が浮いている時の、ももの上がりの限り（度）


def hiza_mae(S, w):
    """膝を外へ割らず、前へ寄せる（登る・よじ登る・張り付く）"""
    for q in S:
        for k, sg in (('L', 1), ('R', -1)): q['k'+k] = nz(nz(A(q['k'+k], float))*(1-w)+q['Rh'] @ A([sg*.18, -1., .1])*w)


def hikaeme(S, lp, kabe=False):
    """長いスカートに合わせて、膝を高く上げ過ぎないようにする。地に着いた足は動かさない"""
    from scipy.ndimage import gaussian_filter1d as gs, maximum_filter1d as mx
    from anim import Rig
    R = Rig('hero'); o = {k: [] for k in 'LR'}; m = 'wrap' if lp else 'nearest'
    for q in S:
        D, P = R.solve(q)
        for k in 'LR': d = nz(P['Shin'+k]-P['Thigh'+k]); a = np.degrees(np.arccos(np.clip(-d[2], -1, 1))); f = P['Foot'+k][2]-R.j['Foot'+k][2]; o[k].append((max(a-MOMO, 0)*(1. if kabe else np.clip((f-8)/40, 0, 1)), *P['Thigh'+k], *np.cross(d, [0, 0, -1.])))
    for k in 'LR':
        a = A(o[k]); e = a[:, 0]; e = np.maximum(gs(mx(e, 5, mode=m), 1.6, mode=m), 0) if e.max() > .5 else e*0
        for i, q in enumerate(S):
            if e[i] < .3: continue
            M = axang(nz(a[i, 4:]), e[i]); h = a[i, 1:4]; q['f'+k] = h+M @ (A(q['f'+k], float)-h); q['F'+k] = axang(nz(a[i, 4:]), e[i]*.6) @ q['F'+k]; q['k'+k] = M @ q['k'+k]


def aruki(o):
    """陽子の歩き（利用者：名無しのままだと男らしい）。足は一本の線の近くへ、膝は寄せて、歩幅は小さく足取りは軽く。腕は体のそばで小さく振る"""
    G = motion.GAIT
    G['aruki'] = dict(hip=(18, 15, 8, 0, -8, -14, -7, 8, 18, 22, 19), knee=(3, 11, 9, 4, 4, 13, 38, 62, 57, 24, 4), ank=(1, -5, 2, 4, 7, 3, -15, -3, 5, 5, 1), st=.61, lift=0)
    G['haya'] = dict(hip=(24, 20, 11, 0, -12, -19, -11, 9, 24, 30, 26), knee=(4, 15, 13, 5, 5, 16, 44, 66, 57, 21, 4), ank=(2, -5, 3, 6, 9, 0, -19, -7, 1, 3, 2), st=.56, lift=0)
    G['kake'] = dict(hip=(34, 28, 11, -11, -26, -26, -5, 28, 50, 52, 43), knee=(17, 36, 38, 24, 18, 52, 95, 108, 88, 46, 20), ank=(5, 14, 21, 6, -22, -24, -14, -2, 4, 6, 5), st=.33, lift=1)
    B = motion.Body('hero')
    for n, k, a in (('walk', 'aruki', (.98, 1., 1, 7, 6, 7, 11, (15, 13, 12), 0, .75, (.30, .17))), ('brisk', 'haya', (.76, 1., 4, 8, 6, 6, 9, (22, 24, 20), 0, .8, (.29, .17))), ('run', 'kake', (.5334, 1., 13, 11, 5, 4, 9, (30, 80, 20), 4, 1.1, (.34, .24)))):
        if n not in o: continue
        S, v = motion.gait(B, k, *a)
        for i, q in enumerate(S):
            w = 2*np.pi*i/len(S)
            for h, sg in (('L', 1), ('R', -1)):
                q['F'+h] = axang(A([0, 0, 1.]), -sg*3.) @ q['F'+h]; q['k'+h] = nz(A([-sg*.06, -1, .1])); f = -sg*np.cos(w-.12); a_ = nz(q['a'+h])      # つま先はまっすぐ、膝は少し内へ
                if n == 'run': q['u'+h] = nz(q['u'+h]+A([0, .22, 0])); q['a'+h] = nz(a_+A([-sg*(.30+.12*f), .10, .16*f])); continue      # ひじを曲げ、手は胸の前から腰の横まで小さく
                q['a'+h] = nz(a_+A([sg*(.10 if f < 0 else .10-.16*f), 0, 0]))
        motion.sheathed(B, S, 0.)
        if n == 'run': [q.update(curl2=52.) for q in S]      # 走る時は、手を軽く丸める
        o[n] = S, True, v


KUMI = ('idle,walk,brisk,run,guard,dodge,hurt', 'draw,sheathe,slash,heavy,parry', 'down,fallen,lift,jump,bound,climb,mantle,cling')      # 三つに分けて同時に解ける。残り（刀ごとの型）は名前を渡す
if __name__ == '__main__':
    """python tools/yoko_ugoki.py [0|1|2|名前の先頭,…]。前に解いた物に足して書く"""
    import fcntl; a = sys.argv[1] if len(sys.argv) > 1 else ''; os.environ['STY'] = KUMI[int(a)] if a.isdigit() else a or 'none'; o = motion.ALL['hero'](); aruki(o); [hiza_mae(o[n][0], .85) for n in ('climb', 'mantle', 'cling') if n in o]; [hikaeme(S, lp, n in ('climb', 'cling')) for n, (S, lp, _) in o.items()]; f = os.environ['WORK']+'/yoko_ugoki.pkl'
    with open(f+'.lock', 'w') as l: fcntl.flock(l, fcntl.LOCK_EX); d = pickle.load(open(f, 'rb')) if os.path.exists(f) else {}; d.update(o); pickle.dump(d, open(f, 'wb')); print(len(d), list(o))
