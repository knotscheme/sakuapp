"""陽子の骨：主人公の骨組みを、設計図の体格（肩幅・腕・脚の幅）に直した物。
これを先に読むと、body_base・anim・motion がすべて陽子の骨で計算する（刀を両手で握る位置も、この体格で解き直される）。
全身の設計図の 1px = K、顔の設計図の 1px = Q。x=本人の左, y=奥, z=上。ゲームでは全体を 0.94 倍（身長 1.60 m）"""
import numpy as np, skeleton as S
A = np.array; K = 905/679; Q = K*.453; GY = 719.; CXF, CXS, CXB = 337., 672., 1016.; HF, HS_, HB = 179.5, 818.5, 1160.
Z = lambda v: (GY-A(v, float))*K; X = lambda u: (A(u, float)-CXF)*K; Y = lambda u: (A(u, float)-CXS)*K      # 全身の絵 → 体
HZ = lambda v: 905-(A(v, float)-137)*Q; HX = lambda u: (A(u, float)-HF)*Q; HY = lambda u: (A(u, float)-HS_)*Q      # 顔の絵 → 体
B0 = {n: (b[0], A(b[1], float), A(b[2], float)) for n, b in S.SK['hero']['bones'].items()}
P = dict(UpperArm=(69.5, 9, 703), Forearm=(132.5, 13, 586), Hand=(200.5, 3, 471), Thigh=(44, 1, 455), Shin=(38, 14, 262), Foot=(32, 22, 60))


def seg(p, a0, b0, a1, b1):
    """元の骨 a0→b0 の上の点を、新しい骨 a1→b1 の上へ写す"""
    from anim import turnto, nz
    return a1+turnto(nz(b0-a0), nz(b1-a1)) @ (p-a0)*np.linalg.norm(b1-a1)/np.linalg.norm(b0-a0)


def build():
    o = {}; W = {'UpperArm': ('UpperArm', 'Forearm'), 'UTwA': ('UpperArm', 'Forearm'), 'UTwB': ('UpperArm', 'Forearm'), 'Forearm': ('Forearm', 'Hand'), 'Elbow': ('Forearm', 'Hand'), 'FTwA': ('Forearm', 'Hand'), 'FTwB': ('Forearm', 'Hand'), 'FTwist': ('Forearm', 'Hand'), 'Thigh': ('Thigh', 'Shin'), 'Shin': ('Shin', 'Foot')}
    for n, (p, a, b) in B0.items():
        q, m = n[-1], n[:-1]
        if q not in 'LR' or n in ('Hair',): o[n] = (p, tuple(a), tuple(b)); continue
        M = A([1. if q == 'L' else -1., 1, 1]); T = {k: A(v, float)*M for k, v in P.items()}; J = lambda k: B0[k+q][1]
        if m in W: u, v = W[m]; f = lambda x: seg(x, J(u), J(v), T[u], T[v])
        elif m in ('Hand', 'Fingers', 'Fingers2', 'Thumb'): f = lambda x: T['Hand']+(seg(x, J('Forearm'), J('Hand'), T['Forearm'], T['Hand'])-seg(J('Hand'), J('Forearm'), J('Hand'), T['Forearm'], T['Hand']))
        elif m == 'Foot': f = lambda x: x-J('Foot')+T['Foot']
        else: f = lambda x: x
        o[n] = (p, tuple(f(a)), tuple(f(b)))
    return o


S.SK['hero'] = {**S.SK['hero'], 'bones': build()}
if 'hand' in S.SK['hero']: import hand as _H; S.SK['hero']['hand'] = (*_H.rest('hero', S.SK['hero']['bones']), _H.dims('hero'))
