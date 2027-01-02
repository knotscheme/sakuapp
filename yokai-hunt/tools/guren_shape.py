"""着せ替え「紅蓮」。体と髪と顔布はナナシの素体、着る物は設定画（guren_front / _sideback / _head / _parts）の寸法で作る。
x=本人の左, y=奥, z=上。正面の絵の (px, py) は ((px-384)*K, (972-py)*K)"""
import os
import numpy as np
import kyubi_shape as KS, nanashi_shape as NS, uragoromo_shape as UR
from kyubi_shape import A, nz, ss, grid, out, spline, tube, lathe, put, band, PARTS
from uragoromo_shape import add, face, outc, ring_at, oat, ragged, saw, tear
K = 1.024; CX, GY = 384., 972.
UR.XE[:] = [(520, 58), (560, 63), (600, 62), (640, 58), (688, 52), (720, 47), (745, 44), (770, 43)]; xe = UR.xe
UR.SLV['G'] = ([(0, 60, 4, 751), (.3, 104, 6, 742), (.55, 133, 9, 706), (.8, 156, 15, 636), (1., 173, 21, 566)], [(0, 80, 6, 642), (.3, 89, 8, 630), (.55, 94, 11, 602), (.8, 97, 17, 566), (1., 98, 22, 540)], [30, 43, 48, 50, 48], [33, 46, 50, 51, 48])
UR.STR.clear(); UR.STR.update(B=((47, 98), (57, 101), .30, 4), C=((97, 139), (104, 141), .34, 12), D=((138, 180), (142, 177), .34, -8))


# ---------------------------------------------------------------- 板・縄の道具
def plate(name, O, D, th, mat, wh, w, UV=None, **o):
    """O[横, 縦]: 表の網, D: 外向き。裏と縁は一枚の黒鉄。O の UV は横0〜1・縦0〜1"""
    D = nz(np.broadcast_to(D, O.shape)); V, F, U = grid(O); d = D.reshape(-1, 3); f = lambda V, F: F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*d[F].mean(1)).sum() > 0 else F[:, ::-1]; F = f(V, F); put(name, V, F, U if UV is None else UV.reshape(-1, 2), wh, mat=mat, tex='extra', w=w, **o); I = O-D*th; q = {k: v for k, v in o.items() if k == 'mir'}
    V, _, U = grid(I); put('ita_u', V, F[:, ::-1], U, (60, 60), mat='tetsu_u', tex='extra', w=w, share='tetsu_u', **q); r = lambda G: np.concatenate([G[:, 0], G[-1, 1:], G[::-1, -1][1:], G[0, ::-1][1:]]); a, b = r(O), r(I); V, F, U = grid(np.stack([a, b], 1)); put('ita_e', V, outc(V, F, np.tile(((O+I)/2).mean((0, 1)), (len(V), 1))), U, (300, 10), mat='tetsu_h', tex='extra', w=w, share='tetsu_h', **q)
def twist(name, P, r, w, n=None, m=15, mat='nawa', pitch=5.6, **o):
    """三つ撚りの縄。r は太さ（数か、端から端への並び）"""
    r0 = np.max(r); L = spline(P, 60)[1]; n = n or max(8, int(L/(r0*.62))); C, L = spline(P, n); T = nz(np.gradient(C, axis=0)); N = np.zeros_like(C); v = A([0, 0, 1.]) if abs(T[0, 2]) < .8 else A([0, 1., 0]); N[0] = nz(np.cross(T[0], v))
    for i in range(1, n): N[i] = nz(N[i-1]-T[i]*(N[i-1] @ T[i]))
    B = np.cross(T, N); s = np.linspace(0, L, n); t = np.linspace(0, 2*np.pi, m+1); q0 = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, np.size(r)), np.atleast_1d(r)); R = np.zeros((m+1, n, 3))
    for i, a in enumerate(t): ph = a+s*2*np.pi/(pitch*r0); q = q0*(.70+.32*np.abs(np.sin(1.5*a))**.7); R[i] = C+q[:, None]*(np.cos(ph)[:, None]*N+np.sin(ph)[:, None]*B)
    V, F, U = grid(R); cc = V[F].mean(1)-C[F % n].mean(1); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*cc).sum() > 0 else F[:, ::-1]
    for e, o_ in ((0, -1), (n-1, 1)): c = len(V); V = np.r_[V, (C[e]+T[e]*o_*q0[e]*.4)[None]]; U = np.r_[U, [[.17, .5]]]; i = np.arange(m); q = np.stack([np.full(m, c), i*n+e, (i+1)*n+e], 1); F = np.r_[F, q if (np.cross(V[q[0, 1]]-V[q[0, 0]], V[q[0, 2]]-V[q[0, 0]]) @ T[e])*o_ > 0 else q[:, ::-1]]
    add(name, V, F, U, (160, 200), mat, w, share=mat, rep=L/(r0*7), **o); return C
def fusa(c, up, w, k): V, F, U = lathe(A([(.1, 9), (6.6, 8), (7.8, 4), (6.6, 0), (7.8, -3), (6.6, -6), (8.6, -13), (11, -23), (13., -33), (14.6, -41), (12., -38), (.1, -30)])*k, 24, c, up, .10, 8); g = np.random.default_rng(int(abs(c[0]*7)) % 97); j = U[:, 1] > .74; a_ = np.round(U[:, 0]*24).astype(int) % 24; V[j] -= nz(A(up, float))*(g.uniform(-5, 7, 24)*k)[a_[j]][:, None]*(U[j, 1] < .97)[:, None]; add('fusa', V, F, U, (160, 200), 'fusa', w, share='fusa')


# ---------------------------------------------------------------- 腰から下の裂け布。横と後ろだけ。前は袴が見える
SPN = {}
def hem(t, seed):
    """焼け裂けた裾：大きな切れ込みと、その間のとがった先"""
    h = np.random.default_rng(seed+31); n = h.integers(2, 4); x = (np.arange(n)+.5+h.uniform(-.2, .2, n))/n; y = np.zeros(len(t))
    for c in x: w = h.uniform(.11, .19); y -= h.uniform(.10, .22)*np.clip(1-np.abs(t-c)/w, 0, 1)**.9
    return y-.045*np.abs(((t*n*2.3+h.random()) % 1)-.5)*2+.02+.05*(t-.5)*h.uniform(-1, 1)
def strip(k, sg, n=27, m=26):
    (a0, a1), (b0, b1), v0, dl = UR.STR[k]; seed = ord(k)+(9 if sg < 0 else 0); t = np.linspace(0, 1, n); v = np.linspace(0, 1, m); g = ss(v, v0-.12, 1.)**.8; lo, hi = np.interp(g, [0, 1], [a0, b0]), np.interp(g, [0, 1], [a1, b1]); L = LEN[k]+(.05*sg if k == 'C' else 0)+hem(t, seed); P = np.zeros((n, m, 3))
    for i in range(n): vv = v*np.interp(v, [0, .5, 1], [1, 1, L[i]]); P[i] = ring_at(np.radians(lo+(hi-lo)*t[i]), vv)
    d = nz(P*[1, 1, 0]+[0, 4, 0]); u = t[:, None]; f = 7*np.sin(u*2*np.pi*1.6+seed)*ss(v, .12, .8)[None]*(.5+.5*v[None])+1.4*np.sin(u*2*np.pi*3.3+seed*2+v[None]*2)*ss(v, .1, .5)[None]+6*np.sin(u*np.pi)*ss(v, .3, 1.)[None]+dict(B=16, C=44, D=14)[k]*ss(v, .30, 1.)[None]**1.3+9*ss(v, .72, 1.)[None]*np.sin(u*5+seed); P = P+d*f[..., None]; return P*[sg, 1, 1], d*[sg, 1, 1]
LEN = dict(B=.86, C=.88, D=.90)
def build_skirt():
    for k in 'BCD':
        for sg, q in ((1, 'L'), (-1, 'R')):
            P, d = strip(k, sg); v = np.linspace(0, 1, P.shape[1])[None, :, None]; P = P+[0, 1, 0]*(ss(v, .35, 1.)*(16 if k != 'B' else 26)); w = f'suso{k}{q}'; SPN[k+q] = (P, d); V, F, U = grid(P); D = d.reshape(-1, 3); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*D[F].mean(1)).sum() > 0 else F[:, ::-1]
            put(w, V, F, U, (250, 620), mat='suso', w=w); Q = P-d*2.; V, F2, U = grid(Q); put(w+'_in', V, F[:, ::-1], U, (140, 300), mat='suso_u', w=w, tex='extra', share='suso_u')
            for nm, L, M, mt in (('_e', P[:, -1], Q[:, -1], 'suso_h'), ('_f', P[0], Q[0], 'darkhem'), ('_g', P[-1], Q[-1], 'darkhem')): V, F, U = grid(np.stack([L, M], 1)); put(w+nm, V, outc(V, F, np.tile(P.mean((0, 1)), (len(V), 1))), U, (300, 12), mat=mt, w=w)


# ---------------------------------------------------------------- 帯・腰の縄・草摺
VZ = lambda z: (UR.WZ-z)/(UR.WZ-UR.HZ)
def skin_at(a, z, o):
    """裾の面の外側 o の点。a: 前から左回り（度）"""
    P = ring_at(np.radians(np.asarray(a, float)), VZ(np.minimum(z, 494.))); d = nz((P+[0, 4, 0])*[1, 1, 0]); P = P+d*np.asarray(o, float)[..., None]; P[..., 2] = z; return P, d
def kusa(k, a0, a1, tops, drop, w, mir=False, n=13, sq=0.):
    """三段の板。上へ重なる板ほど内。tops: 段の上の高さ, drop(t): 外へ行くほど下がる量"""
    t = np.linspace(0, 1, n); Aa = a0+(a1-a0)*t
    P = np.stack([skin_at(a0+4+(a1-a0-8)*t, np.full(n, z)-drop(t)*(j/3), 4.5+1.3*np.abs(np.sin(t*np.pi*8)))[0] for j, z in enumerate((499, 492, 484, tops[0]-6))], 1); d = skin_at(Aa, np.full(n, 480.), 0)[1][:, None]; n2 = 49; tt = np.linspace(0, 1, n2); P = np.stack([skin_at(a0+4+(a1-a0-8)*tt, np.full(n2, z)-drop(tt)*(j/3), 4.2+1.6*np.abs(np.sin(tt*np.pi*13))**.7)[0] for j, z in enumerate((500, 493, 485, tops[0]-6))], 1); V, F, U = grid(P); D = np.repeat(skin_at(a0+(a1-a0)*tt, np.full(n2, 480.), 0)[1], 4, 0); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*D[F].mean(1)).sum() > 0 else F[:, ::-1]; put('yurugi', V, F, U, (520, 60), mat='yurugi', tex='extra', w=w, share='yurugi', mir=mir)
    for j in range(3):
        z0, z1 = tops[j], tops[j+1]-(7 if j < 2 else 0); s = np.linspace(0, 1, 6); th = (a0+a1)/2+(Aa-(a0+a1)/2)*(1-sq*j); corner = 5.*np.clip((np.abs(t-.5)*2-.86)/.14, 0, 1)**2; G = np.zeros((n, 6, 3)); D = np.zeros_like(G)
        for i in range(6): z = z0+(z1-z0)*s[i]-drop(t)+(corner if i == 5 else -corner*.7 if i == 0 else 0)-(3.5*np.sin(t*np.pi) if i > 3 and j == 2 else 0); o = 7.5+4.6*j+4.4*s[i]+1.6*np.exp(-((s[i]-1)/.1)**2)-(1-(2*t-1)**2)*0; G[:, i], D[:, i] = skin_at(th, z, np.full(n, o))
        plate(f'kusa{k}{j}', G, D, 4.2, f'kusa{k}{j}', (420, 200) if k in 'FB' else (330, 200), w, mir=mir)
def build_obi():
    UR_put = len(PARTS); n, m = 65, 15; t = np.linspace(0, 2*np.pi, n); z = np.linspace(490, 549, m); TT, Z = np.meshgrid(t, z, indexing='ij'); v = (Z-490)/59; r = 2.4*np.abs(np.sin(v*np.pi*4+.4*np.sin(2*TT)+.6*np.sin(TT+1)))**.6*np.clip(np.minimum(v, 1-v)*9, 0, 1)+.8*np.sin(3*TT+v*6)
    c, s = np.cos(TT), np.sin(TT); q = (np.abs(c)**2.3+np.abs(s)**2.3)**(-1/2.3); P = np.stack([s*q*(91+r), np.where(c > 0, -(79+r)*c*q, -(58+r)*c*q), Z], -1); V, F, U = grid(P); put('obi', V, out(V, F), U, (900, 150), mat='kuro', w='hips')
    for j in (0, m-1): R = np.stack([P[:, j], P[:, j]*[.93, .93, 1], P[:, j]*[.78, .78, 1]+[0, 0, 4 if j == 0 else -4]], 1); V, F, U = grid(R); put(f'obi_e{j}', V, face(V, F, (0, 0, 1 if j else -1)), U, (300, 14), mat='darkhem', w='hips')
    # 二重の縄。前の結び目へ集まり、後ろは大注連縄の結び目の下へ入る
    a = np.linspace(0, 2*np.pi, 34); hf = np.exp(-(np.minimum(a, 2*np.pi-a)/.30)**2)
    twist('nawa', [oat(x, 8.5, float(533-7*h)) for x, h in zip(a, hf)], 7.4, 'hips'); twist('nawa', [oat(x, 8.5, float(517+3*h)) for x, h in zip(a, hf)], 7.4, 'hips')
    y0 = float(oat(0, 0)[1])-13
    for P, r in (([(-9, 3, -14), (-14, -5, -2), (-10, -7, 9), (0, -3, 15), (6, 5, 12)], 8.), ([(-4, 4, 13), (5, -6, 10), (11, -8, -2), (7, -3, -13), (0, 5, -14)], 8.), ([(-13, 0, 8), (-3, -9, 3), (6, -10, -7), (10, -2, -13)], 7.4)): twist('nawa_k', [(x, y0+y, 524+z) for x, y, z in P], r, 'hips', n=13)
    fr = lambda x, z, o: tuple(skin_at(np.degrees(np.arcsin(np.clip(x/(np.interp(z, [400, 494], [112, 91])), -1, 1))), float(z), o)[0])
    for sg, w, l in ((1, 'sageL', 432), (-1, 'sageR', 434)): C = twist('nawa', [(sg*5, y0+2, 517), (sg*15, y0-3, 512), fr(sg*24, 494, 26), fr(sg*30, 470, 28), fr(sg*32, l, 29)], 6.8, w); fusa(C[-1], C[-3]-C[-1], w, .92)
    # 左の脇に下がる細い縄の輪と一筋
    f2 = lambda a, z, o: tuple(skin_at(a, float(z), o)[0])
    twist('hoso', [f2(33, 513, 14), f2(34, 492, 15), f2(38, 474, 16), f2(45, 465, 16), f2(52, 472, 16), f2(55, 492, 15), f2(56, 512, 14)], 2.9, 'sageL', m=9, mat='hoso'); twist('hoso', [f2(36, 513, 16), f2(38, 494, 17), f2(41, 482, 18), f2(46, 477, 18), f2(50, 484, 17), f2(52, 498, 16), f2(53, 513, 15)], 2.6, 'sageL', m=9, mat='hoso')
    C = twist('hoso', [f2(31, 514, 15), f2(32, 494, 16), f2(32, 450, 20), f2(32, 408, 24)], 2.6, 'sageL', m=9, mat='hoso'); fusa(C[-1], C[-3]-C[-1], 'sageL', .42)
    kusa('F', -28, 28, (483, 442, 401, 357), lambda t: 0*t, 'kusaF', sq=.11); kusa('B', 180-33, 180+33, (483, 442, 401, 357), lambda t: 0*t, 'kusaB', sq=.085); kusa('S', 41, 107, (481, 442, 402, 361), lambda t: 7*np.sin(t*np.pi)*1., 'kusaS', mir=True)
def bow():
    """背中の大注連縄：二つの輪、二本の端、紙垂"""
    for sg, q in ((1, 'L'), (-1, 'R')):
        m = lambda L: [(x*sg, y, z) for x, y, z in L]
        twist('oonawa', m([(4, 92, 541), (30, 98, 556), (66, 112, 580), (112, 132, 610), (156, 148, 627), (190, 158, 616), (205, 161, 585), (198, 157, 550), (170, 144, 528), (128, 126, 520), (80, 108, 523), (38, 97, 530), (4, 92, 533)]), 14.6, 'nawa'+q); C = twist('oonawa', m([(6, 94, 528), (34, 110, 512), (70, 120, 482), (112, 126, 446), (150, 128, 414)]), [14.4, 14.4, 14.2, 13.6], 'tare'+q); fusa(C[-1], C[-3]-C[-1], 'tare'+q, 1.72)
        # 紙垂：四枚の折れ紙。端の縄の途中から下がる
        o = A([80*sg, 130, 474.]); e = nz(A([.88*sg, .06, .48])); dn = nz(A([.20*sg, .0, -1.])); L = [A([[o+[-3, 0, 14], o+[3, 0, 14]], [o+[-3, 0, -6], o+[3, 0, -6]]])]
        for i in range(4): c = o+A([sg*(6 if i % 2 else -6), 1.6*(i % 2), -12-22.5*i]); L.append(A([[c-e*17-dn*12.5, c+e*17-dn*12.5], [c-e*17+dn*12.5, c+e*17+dn*12.5]]))
        for Q in L:
            G = np.stack([Q[0, 0]+(Q[0, 1]-Q[0, 0])*u+((Q[1, 0]-Q[0, 0])*np.linspace(0, 1, 3)[:, None]) for u in np.linspace(0, 1, 3)]); V, F, U = grid(G); F = face(V, F, (0, 1, 0)); put('shide', V, F, U, (90, 90), mat='kami', tex='extra', w='shide'+q, share='kami'); put('shide', V-[0, .9, 0], F[:, ::-1], U, (90, 90), mat='kami', tex='extra', w='shide'+q, share='kami')
    for P, r in (([(-15, 2, -30), (-22, 14, -14), (-22, 19, 4), (-15, 13, 22), (-6, 0, 32)], 13.2), ([(4, 2, 32), (3, 17, 20), (4, 22, 0), (3, 16, -20), (0, 2, -32)], 13.6), ([(20, 0, 30), (24, 13, 16), (23, 18, -2), (17, 13, -20), (8, 0, -30)], 13.2)): twist('oonawa_k', [(x, 86+y, 531+z) for x, y, z in P], r, 'hips', n=15)


# ---------------------------------------------------------------- 籠手：三枚はぎの黒鉄と、手の甲の板
FA, FB = A([137, 36, 560.]), A([149.5, 29.6, 428.])
def arm_at(t, s, r):
    """t: 外（本人の左）を0とした角, s: 肘0→手首1"""
    ax = nz(FB-FA); e = nz(A([1, -.62, 0])-ax*(A([1, -.62, 0]) @ ax)); f = np.cross(ax, e); C = FA+(FB-FA)*np.asarray(s, float)[..., None]; d = np.cos(t)[..., None]*e+np.sin(t)[..., None]*f; return C+d*np.asarray(r, float)[..., None], d
RAD = lambda s: np.interp(s, [-.1, 0, .2, .5, .8, 1, 1.2], [29, 28.5, 28, 25.5, 22.2, 21.4, 23])
def build_kote():
    zs = np.linspace(0, 1, 24); R = NS.limb(A([134, 38, 578.]), A([148.6, 29.6, 441.]), zs, 24, lambda t, j: 2.6+1.6*(((j/3.4+t/(2*np.pi)*1.) % 1)-.4)+.5*np.sin(t*3+j), tilt=3); V, F, U = grid(R); put('ude', V, out(V, F), U, (260, 300), mat='maki', w='fore', mir=True)
    for j, k in ((0, 1), (-1, -1)): e = R[:, j]; c = e[:-1].mean(0); Q = np.stack([e, e+(c-e)*.10, e+(c-e)*.40-[0, 0, k*7]], 1); V, F, U = grid(Q); put(f'ude_e{k}', V, face(V, F, (0, 0, k)), U, (160, 12), mat='darkhem', w='fore', mir=True)
    TW = np.radians(98)
    for nm, a, b, o, top in (('c', -.40, .40, 3.4, lambda u: -.075-.035*np.cos(u*np.pi/2)), ('l', -1, -.34, 0., lambda u: .03-.045*np.cos((u-.15)*np.pi/2)), ('r', .34, 1, 0., lambda u: .03-.045*np.cos((u+.15)*np.pi/2))):
        n, m = 9, 15; u = np.linspace(-1, 1, n); t = (a+(b-a)*(u+1)/2); s = np.linspace(0, 1, m); s0 = top(u); s1 = .90+(.035*np.cos(u*np.pi/2)); Sg = s0[:, None]+(s1-s0)[:, None]*s[None]; Tg = np.broadcast_to(t[:, None], Sg.shape); edge = np.maximum(np.exp(-(((1-np.abs(u))/.18)**2))[:, None], np.maximum(np.exp(-(s/.03)**2), np.exp(-((1-s)/.03)**2))[None]); O, D = arm_at(Tg*TW, Sg, RAD(Sg)+4.6+o+1.5*edge+3.5*np.exp(-((Sg+.1)/.10)**2)); plate('kote_'+nm, O, D, 3., 'kote', (420, 640), 'fore', UV=np.stack([(Tg+1)/2, (Sg+.12)/1.06], -1), share='kote', mir=True)
    for s, w_ in ((.165, .050), (.70, .044)):      # 革帯
        t = np.linspace(-np.pi, np.pi, 41); f = np.abs(t)/TW; o = 4.6+3.4*ss(-f, -.46, -.34)-5.2*ss(f, .95, 1.15); P = np.stack([arm_at(t, np.full(41, s+dv), RAD(s)+o+oo)[0] for dv, oo in ((-w_, .6), (-w_*.9, 2.2), (0, 2.7), (w_*.9, 2.2), (w_, .6))], 1); V, F, U = grid(P); put('kawa', V, out(V, F), U, (420, 40), mat='kawa', tex='extra', w='fore', share='kawa', mir=True)
    n, m = 11, 9; u = np.linspace(-1, 1, n); s = np.linspace(0, 1, m); Sg = (.955+.0*u)[:, None]+(.31+.03*np.cos(u*np.pi/2))[:, None]*s[None]; W_ = (.60+.10*s-.10*(s > .95))[None]; Tg = u[:, None]*W_; O, D = arm_at(Tg*TW, Sg, 25.5+3.2*ss(Sg, 1., 1.25)+1.2*np.maximum(np.exp(-((1-np.abs(u))/.15)**2)[:, None], np.exp(-((1-s)/.07)**2)[None])); plate('tekkou', O, D, 2.6, 'tekkou', (300, 200), 'te', mir=True)


# ---------------------------------------------------------------- 肩：鬼面と、背の板、下の鋲打ちの板
def build_kata():
    import guren_mask as GM
    for n, V, F, U, mat, dec in GM.build():
        for sg, q in ((1, 'L'), (-1, 'R')):
            W = GM.place(V, sg); fr = GM.frame(sg); f = F if np.linalg.det(fr) > 0 else F[:, ::-1]; o = dict(smart=True, share=f'g_{n}{q}{len(PARTS)}') if dec else dict(share='g_'+n+('' if n != 'men' else q)); put('g_'+n, W, f, U, {'men': (760, 760), 'mimi': (180, 180), 'tsuno': (110, 220), 'tsuno_w': (120, 24), 'me': (120, 90), 'ha': (40, 64)}.get(n, (32, 32)), mat='g_'+mat, tex='extra', w='kata'+q, **(dict(dec=dec) if dec else {}), **o)
    c0 = A([92, 2, 752.]); ax = nz(A([.25, 0, -1.])); n_ = A([-ax[2], 0, ax[0]])
    def pt(s, t, o, R=(44., 46.)): ph = A(t)*np.radians(72); o = A(o, float); return c0+ax*(A(s, float)[..., None])+n_*((34-R[1]*(1-np.cos(ph))+o*np.cos(ph))[..., None])+A([0, 1., 0])*(((R[0]+o)*np.sin(ph))[..., None]), n_*np.cos(ph)[..., None]+A([0, 1., 0])*np.sin(ph)[..., None]
    n = 15; u = np.linspace(-1, 1, n)
    for nm, s0, s1, w0, w1, o0, o1, wh in (('sode_u', -14, 112, .90, .92, 0, 10, (300, 260)), ('sode', 106, 151, .86, .92, 22, 27, (420, 170))):
        s = np.linspace(0, 1, 9); c_ = 9*np.clip((np.abs(u)-.75)/.25, 0, 1)**2 if nm == 'sode_u' else 3*np.clip((np.abs(u)-.88)/.12, 0, 1); Sg = (s0+c_)[:, None]+(s1-s0-c_-c_*(nm == 'sode'))[:, None]*s[None]; Tg = u[:, None]*(w0+(w1-w0)*s)[None]; edge = np.maximum(np.exp(-((1-np.abs(u))/.10)**2)[:, None], np.maximum(np.exp(-(s/.06)**2), np.exp(-((1-s)/.06)**2))[None]); O, D = pt(Sg, Tg, o0+(o1-o0)*s[None]+1.4*edge); plate(nm, O, D, 4., nm, wh, 'kata', mir=True)
    for t in (-.62, .62): P = [pt(116., t, 27.)[0], pt(102., t*1.04, 26.)[0], pt(88., t*1.04, 14.)[0]]; V, F, U, L = tube(spline(P, 6)[0], 2.6, 7); add('kawa_h', V, F, U, (24, 60), 'kawa2', 'kata', share='kawa2', rep=.5, mir=True)


def build_tasuki():
    """設定画の背中では交わらない。左右それぞれ、肩から脇の下を回る輪"""
    NS.build_tasuki(); PARTS[:] = [p for p in PARTS if not p['name'].startswith('tasuki')]; [p['V'].__iadd__([1., -8.5, 0]) for p in PARTS if p['w'] == 'bow']; S_ = NS.tsurf; tr = NS.surf(); tb = NS.surf(('torso',)); back = lambda x, z: (x, float(S_(x, z, 1)), z); fr = lambda x, z: (x, float(S_(x, z, -1)), z)
    for sg in (1, -1):
        P = [((sg*70, -8, 748), (sg*.5, -.45, .8)), (fr(sg*77, 730), (sg*.2, -.9, .4)), (fr(sg*82, 704), (sg*.3, -1, .1)), ((sg*88, -56, 672), (sg*.35, -1, 0)), ((sg*92, -42, 640), (sg*.35, -1, 0)), ((sg*92, -22, 622), (sg*1., -.5, 0)), ((sg*92, 6, 616), (sg*1., 0, 0)), ((sg*89, 34, 626), (sg*.8, .7, 0)), (back(sg*82, 656), (sg*.3, 1, 0)), (back(sg*78, 692), (sg*.1, 1, 0)), (back(sg*75, 724), (sg*.1, .9, .3)), ((sg*72, 14, 748), (sg*.4, .3, 1)), ((sg*70, -8, 748), (sg*.5, -.45, .8))]
        NS.strap('tasuki'+('L' if sg > 0 else 'R'), [q[0] for q in P], [q[1] for q in P], 14.5, tr, (70, 700), tb, off=5.)
def wild():
    """髪：襟の下まで届き、先が外へはねる。左へ流れる毛束"""
    n0 = len(PARTS); KS.build_hair(); g = np.random.default_rng(8)
    def clear(V): k = (V[:, 1] > 2) & (V[:, 2] < 764); y = NS.tsurf(np.clip(V[k, 0], -88, 88), np.minimum(V[k, 2], 742), 1)+11; V[k, 1] = np.maximum(V[k, 1], y+.35*np.maximum(V[k, 1]-y, 0)*0); return V
    for p in PARTS[n0:]:
        if p['w'] != 'loose' or p['name'] != 'lock': continue
        V = p['V']; k = ss(-V[:, 2], -820, -744); d = nz((V-A([0, -30, 0]))*[1, 1, 0]); V[:, 2] -= 30*k**1.5*g.uniform(.6, 1.35)*np.clip(d[:, 1]+.75, .25, 1); V += d*(k**2*g.uniform(4, 20))[:, None]; p['V'] = clear(V)
    L = []
    for i in range(46):      # はねる細い束
        sg = 1 if i % 5 < 3 else -1; b = sg*g.uniform(1.35, 2.75); z0 = g.uniform(786, 836); e = A([np.sin(b), -np.cos(b), 0]); c = A([0, -26, 0]); r0 = 53.; far = (g.uniform(18, 56) if sg > 0 else g.uniform(12, 34))*(1 if abs(b) < 2.3 else .6); ze = z0-g.uniform(34, 62); s_ = np.cross([0, 0, 1.], e); P = [c+e*r0+[0, 0, z0+14], c+e*(r0+2)+[0, 0, z0-6], c+e*(r0+far*.35)+[0, 0, z0-(z0-ze)*.55], c+e*(r0+far*.75)+s_*g.uniform(-5, 5)+[0, 0, ze+6], c+e*(r0+far)+s_*g.uniform(-9, 9)+[0, 0, ze+g.uniform(0, 14)]]; L.append((P, g.uniform(1.8, 6.)))
    for P, w in L:
        m = 13; C, _ = spline(P, m); q = np.linspace(0, 1, m); T = nz(np.gradient(C, axis=0)); o = nz((C-A([0, -26, 0]))*[1, 1, 0]); S_ = nz(np.cross(T, o)); N = np.cross(S_, T); ww = w*np.interp(q, [0, .15, .5, 1], [.3, 1, .8, .03]); R = np.stack([C-S_*ww[:, None], C+N*(ww*.45)[:, None], C+S_*ww[:, None], C-N*(ww*.4)[:, None], C-S_*ww[:, None]]); V, F, U = grid(R); F = out(V, F) if 0 else (F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*(V[F].mean(1)-C[F % m].mean(1))).sum() > 0 else F[:, ::-1]); put('lock', clear(V), F, np.c_[g.integers(0, 4)/4+.01+U[:, 0]*.23, U[:, 1]], (256, 256), mat='hair', w='loose', share='hair')


# ---------------------------------------------------------------- 頭：細縄の鉢巻と、二本の角
def build_head():
    zc = lambda y: 861.+2*(y+88)/124; q, t = KS.ringpath(1.8); C = np.c_[q, zc(q[:, 1])-1]; twist('hachi', [tuple(p) for p in C[::3]], 3.1, 'head', m=12, mat='hoso', n=150)
    KY = float(KS.ringpath(7.)[0][0, 1]); KZ = float(zc(KY)); p = lambda L: [(x, KY+y, KZ+z) for x, y, z in L]
    for P in ([(-5, 0, 3), (-3, 4, -3), (3, 4, -4), (6, 0, 2)], [(-4, 2, -4), (0, 6, 1), (4, 3, 5)]): twist('hachi_k', p(P), 3.6, 'head', m=9, mat='hoso', n=8)
    for sg in (1, -1): m = lambda L: p([(x*sg, y, z) for x, y, z in L]); twist('hachi_w', m([(1, 3, 0), (9, 7, 4), (17, 8, -3), (18, 7, -15), (11, 6, -18), (4, 4, -9), (0, 3, -2)]), 2.3, 'hair', m=9, mat='hoso'); C = twist('hachi_t', m([(1, 3, -2), (6, 7, -16), (9, 8, -34), (11, 8, -47)]), 2.4, 'hair', m=9, mat='hoso'); fusa(C[-1], C[-3]-C[-1], 'hair', .34)
    for sg in (1, -1):
        C, L = spline([(19*sg, -44, 872), (31*sg, -62, 881), (44*sg, -75, 892), (54.5*sg, -84, 907), (58*sg, -89, 924), (55*sg, -92, 941), (52*sg, -94, 953), (52.5*sg, -97, 966)], 30); s = np.linspace(0, 1, 30); r = np.interp(s, [0, .12, .3, .5, .7, .88, 1], [15, 14.8, 12.6, 9.6, 6.6, 3.6, .3])*(1+.045*np.sin(s*46)*(s < .55)); V, F, U, L = tube(C, r, 16); put('tsuno', V, F, U, (260, 420), mat='tsuno', tex='extra', w='head', share='tsuno')


def arms():
    k = np.load(os.environ['WORK']+'/common.npz'); T = 2048; V, F, N = k['skV'].copy(), k['skF'], k['skN']; r = k['r_skin']
    for q, sg in (('L', 1), ('R', -1)): f = F[(V[F][..., 0].min(1)*sg > 78 if sg > 0 else V[F][..., 0].max(1) < -78) & (V[F][..., 2].max(1) < 655)]; f = f[~((V[f][..., 2].min(1) > 456) & (V[f][..., 2].max(1) < 552))]; u, inv = np.unique(f, return_inverse=True); uv = (k['skuv'][u]*T-r[:2]-.5)/(r[2:]-1); PARTS.append(dict(name='ude_s'+q, V=V[u], F=inv.reshape(f.shape).astype(int), UV=uv, wh=tuple(int(v) for v in r[2:]), mat='copy', tex='extra', w='body', N0=N[u], bi=k['bi'][u], share='n_skin', src=tuple(int(v) for v in r)))


def everything():
    PARTS.clear(); V, F, (n, m) = NS.hakama(); P = V.reshape(n, m, 3); P = np.concatenate([P, P[:1]], 0); V, F, U = grid(P); F = out(V, F); k = V[:, 2] > 330; V[k] = NS.push(V[k], 2.2); V[:, 0] = np.maximum(V[:, 0], 0); put('hakama', V, F, NS.arc(P), (900, 700), w='hakama', mat='hakama', mir=True)
    e = P[:, -1]; c = e[:-1].mean(0); V, F, U = grid(np.stack([e, e+(c-e)*.10-[0, 0, 1], e+(c-e)*.25+[0, 0, 5]], 1)); put('hakama_e', V, face(V, F, (0, 0, -1)), U, (300, 14), mat='darkhem', w='hakama', mir=True)
    NS.build_torso(); PARTS[:] = [p for p in PARTS if p['name'] != 'torso_back']; [p.update(mat='kinari', F=p['F'][np.abs(p['V'][p['F']][..., 0]).min(1) < xe(p['V'][p['F']][..., 2].mean(1))+6]) for p in PARTS if p['name'] == 'torso_front']; NS.build_collar()
    for p in PARTS:
        if p['name'] in ('eri_L', 'eri_R'): p['mat'] = 'kinari'
        if p['name'] in ('eri_L_u', 'eri_R_u'): p['mat'] = 'kinari_u'
        if p['name'] in ('uchi_L', 'uchi_R'): p['mat'] = 'hai'
    UR.build_haori(); ragged('sleeve', 'G', 1, 0., lambda t: saw(t, 4, 25, .13, .45)-.02+.03*np.cos(t*2*np.pi), 'kuro', 'kurou', 4); ragged('sleeve_R', 'G', -1, 0., lambda t: saw(t, 9, 23, .13, .45)-.02+.03*np.cos(t*2*np.pi), 'kuro', 'kurou', 7); build_tasuki(); [p.update(mat='enji') for p in PARTS if p['mat'] == 'red']; build_skirt(); build_obi(); bow()
    NS.wraps(); PARTS[:] = [p for p in PARTS if p['w'] != 'fore']; build_kote()
    for p in KS.borrow(lambda N: N.build_feet): PARTS.append(p)
    KS.common()
    for p in PARTS:
        if p['name'] == 'skin': p['F'] = p['F'][~(np.abs(p['V'][p['F']][..., 0]).min(1) > 78)]
    arms()
    b = np.linspace(-2.02, 2.02, 27)+np.pi; zz = np.linspace(858, 752, 12); H = np.stack([np.stack([(47+3*ss(-zz, -800, -755))*np.sin(b_)*np.ones(12), -26-(54+8*ss(-zz, -800, -755))*np.cos(b_)*(1-.10*ss(-zz, -800, -755)), zz], 1) for b_ in b]); V, F, U = grid(H); c = A([0, -26, 0]); F = F if (np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]])*(V[F].mean(1)-c)*[1, 1, 0]).sum() < 0 else F[:, ::-1]; add('ura_k', V, F, U, (128, 128), 'hair', 'loose', share='hair')
    build_head(); wild(); build_kata(); return PARTS
