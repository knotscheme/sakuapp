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


KUMI = ('idle,walk,brisk,run,guard,dodge,hurt', 'draw,sheathe,slash,heavy,parry', 'down,fallen,lift,jump,bound,climb,mantle,cling')      # 三つに分けて同時に解ける。残り（刀ごとの型）は名前を渡す
if __name__ == '__main__':
    """python tools/yoko_ugoki.py [0|1|2|名前の先頭,…]。前に解いた物に足して書く"""
    import fcntl; a = sys.argv[1] if len(sys.argv) > 1 else ''; os.environ['STY'] = KUMI[int(a)] if a.isdigit() else a or 'none'; o = motion.ALL['hero'](); [hiza_mae(o[n][0], .85) for n in ('climb', 'mantle', 'cling') if n in o]; [hikaeme(S, lp, n in ('climb', 'cling')) for n, (S, lp, _) in o.items()]; f = os.environ['WORK']+'/yoko_ugoki.pkl'
    with open(f+'.lock', 'w') as l: fcntl.flock(l, fcntl.LOCK_EX); d = pickle.load(open(f, 'rb')) if os.path.exists(f) else {}; d.update(o); pickle.dump(d, open(f, 'wb')); print(len(d), list(o))
