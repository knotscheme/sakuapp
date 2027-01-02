"""陽子の骨：主人公の骨組みを、設計図の体格（肩幅・腕・脚の幅）に直した物。
これを先に読むと、body_base・anim・motion がすべて陽子の骨で計算する（刀を両手で握る位置も、この体格で解き直される）。
全身の設計図の 1px = K、顔の設計図の 1px = Q。x=本人の左, y=奥, z=上。ゲームでは全体を 0.94 倍（身長 1.60 m）"""
import numpy as np, skeleton as S
A = np.array; K = 905/679; Q = K*.453; GY = 719.; CXF, CXS, CXB = 337., 672., 1016.; HF, HS_, HB = 179.5, 818.5, 1160.
Z = lambda v: (GY-A(v, float))*K; X = lambda u: (A(u, float)-CXF)*K; Y = lambda u: (A(u, float)-CXS)*K      # 全身の絵 → 体
HZ = lambda v: 905-(A(v, float)-137)*Q; HX = lambda u: (A(u, float)-HF)*Q; HY = lambda u: (A(u, float)-HS_)*Q      # 顔の絵 → 体
B0 = {n: (b[0], A(b[1], float), A(b[2], float)) for n, b in S.SK['hero']['bones'].items()}
# 膝は、股と足首を結ぶ線より必ず前に置く（後ろにあると、曲げの面が裏返り、脚が180度ねじれて足首が絞られる）
P = dict(UpperArm=(69.5, 9, 703), Forearm=(132.5, 13, 586), Hand=(200.5, 3, 471), Thigh=(44, 10, 455), Shin=(38, 12, 262), Foot=(32, 22, 60))
KUBI, ATAMA = (0., 34., 702.), (0., 14., 772.)      # 首・頭の回る所（yoko_kami・Nagares と同じ）


def seg(p, a0, b0, a1, b1):
    """元の骨 a0→b0 の上の点を、新しい骨 a1→b1 の上へ写す"""
    from anim import turnto, nz
    return a1+turnto(nz(b0-a0), nz(b1-a1)) @ (p-a0)*np.linalg.norm(b1-a1)/np.linalg.norm(b0-a0)


KATA, MIJIKA = A([7., 0, 4]), .05      # 仕上げ：肩を外へ・上へ（設計図より片側10狭かった）、腕を短く（肩が狭い分、長く見えていた）
def kata(p, sode=True):
    """仕上げの肩と腕（左の点の並び）。胴と襟（sode=False）は、肩の外側の上だけ広げる"""
    p = A(p, float).reshape(-1, 3); f = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1)); w = f(p[:, 0], 46, 82)
    if not sode: return p+(w*f(p[:, 2], 640, 712))[:, None]*KATA
    U, H = A(P0['UpperArm'], float), A(P0['Hand'], float); L = np.linalg.norm(H-U); d = (H-U)/L; t = (p-U) @ d; return p+np.maximum(w, f(t, 0, 40))[:, None]*KATA-(MIJIKA*np.clip(t, 0, L))[:, None]*d
P0 = dict(P)


def build():
    o = {}; W = {'UpperArm': ('UpperArm', 'Forearm'), 'UTwA': ('UpperArm', 'Forearm'), 'UTwB': ('UpperArm', 'Forearm'), 'Forearm': ('Forearm', 'Hand'), 'Elbow': ('Forearm', 'Hand'), 'FTwA': ('Forearm', 'Hand'), 'FTwB': ('Forearm', 'Hand'), 'FTwist': ('Forearm', 'Hand'), 'Thigh': ('Thigh', 'Shin'), 'Shin': ('Shin', 'Foot')}
    for n, (p, a, b) in B0.items():
        q, m = n[-1], n[:-1]
        if n in ('Neck', 'Head'): o[n] = (p, *((KUBI, ATAMA) if n == 'Neck' else (ATAMA, (0., 14., 893.)))); continue
        if q not in 'LR' or n in ('Hair',): o[n] = (p, tuple(a), tuple(b)); continue
        M = A([1. if q == 'L' else -1., 1, 1]); T = {k: A(v, float)*M for k, v in P.items()}; J = lambda k: B0[k+q][1]
        if m in W: u, v = W[m]; f = lambda x: seg(x, J(u), J(v), T[u], T[v])
        elif m in ('Hand', 'Fingers', 'Fingers2', 'Thumb'): f = lambda x: T['Hand']+(seg(x, J('Forearm'), J('Hand'), T['Forearm'], T['Hand'])-seg(J('Hand'), J('Forearm'), J('Hand'), T['Forearm'], T['Hand']))
        elif m == 'Foot': f = lambda x: x-J('Foot')+T['Foot']
        else: f = lambda x: x
        o[n] = (p, tuple(f(a)), tuple(f(b)))
    return o


S.SK['hero'] = {**S.SK['hero'], 'bones': build()}
TE = .88      # 手の大きさ（yoko_atama が、手首から先をこの倍にする）
import hand as _H
_D = _H.dims
def _dims(who): d = _D(who); return {**d, 'wrist': d['wrist']*TE+A([-.9, 0, 0])} if who == 'hero' else d      # 柄の中心から手首まで：手が小さい分だけ近い。手のひらは柄に触れる
if _H.dims.__name__ != '_dims': _H.dims = _dims
if 'hand' in S.SK['hero']: S.SK['hero']['hand'] = (*_H.rest('hero', S.SK['hero']['bones']), _H.dims('hero'))


def shiage():
    """骨を、仕上げ（肩と腕を直した後）の場所へ。動かす側（yoko_rig・yoko_poze・yoko_ugoki）は、body_base を読む前に呼ぶ。形を作る側は呼ばない"""
    for n in ('Forearm', 'Hand'): P[n] = tuple(kata(P0[n])[0])
    P['UpperArm'] = tuple(A(P0['UpperArm'], float)+KATA*.9); S.SK['hero']['bones'] = build(); S.SK['hero']['hand'] = (*_H.rest('hero', S.SK['hero']['bones']), _H.dims('hero'))
