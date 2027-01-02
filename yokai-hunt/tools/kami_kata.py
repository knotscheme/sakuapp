"""四柱の形。三面図の点で置く（kami_make.py の道具）。python tools/kami_kata.py 刀…"""
import os, sys, numpy as np
from kami_make import *
def te(s, name, el, fi, back=(0, 1, 0), z=1., k=None):      # 握りこぶし
    d = nz(A(*fi)-A(*el)); f = A(*fi)
    with s.f(name, 1.3, k=k) as q:
        q.ell(tuple(f), (8.5*z, 8.5*z, 8.5*z), mir=False); q.cap(tuple(f-d*13*z), tuple(f), 6*z, 7.5*z, mir=False)
        a = nz(np.cross(d, (0, 1, 0)))
        for i in range(4): p = f+d*(4*z)+a*(i-1.5)*4.3*z; q.cap(tuple(p+A(0, -5, 0)*z), tuple(p+A(0, 5, 0)*z), 2.9*z, 2.9*z, 2, mir=False)
def kaminari():
    s = Zu('kaminari', 220, 497, 813)
    with s.f('Body', 1.6) as q:      # 黒鉄の胴鎧
        q.loft([(0, 2, 374, 20, 18), (0, 2, 366, 27, 21), (0, 2, 356, 42, 25), (0, 0, 340, 50, 30), (0, -4, 320, 52, 34), (0, -6, 300, 49, 34), (0, -7, 280, 46, 31), (0, -8, 262, 45, 30), (0, -8, 250, 48, 32), (0, -8, 243, 46, 31)], 4, mir=False)
        q.cap((36, 8, 362), (40, 10, 376), 6, 2, 2, sq=1.3)      # 襟と、首を守る立ち板
        # 胸の鬼面：額・眉・頬・鼻・口・牙
        q.ell((0, -30, 326), (33, 13, 30), 5, mir=False); q.path(smo([(3, -45, 326), (13, -44, 331), (25, -38, 338)], 4), np.linspace(5, 3.4, 9), 2, mir=True); q.ell((22, -37, 313), (11, 8, 10), 4); q.cap((0, -42, 328), (0, -48, 314), 4, 6.5, 3, mir=False); q.ell((6, -46, 312), (5, 5, 4), 2)
        q.ell((0, -40, 300), (20, 9, 10), 4, mir=False); q.ell((0, -50, 300), (13, 8, 5), 2, mir=False, sub=True); q.cap((14, -47, 298), (17, -50, 308), 2.4, .7, 1); q.ell((0, -40, 288), (15, 8, 6), 3, mir=False)
        for z in (278, 266): q.ell((10, -35, z), (10, 5, 7), 4)
        q.path([(np.cos(t)*48, -8+np.sin(t)*33, 241+np.sin(t*3)) for t in np.linspace(0, 6.283, 25)], 4.6, 2); q.ell((0, -42, 241), (14, 8, 13), 2, mir=False); q.ell((0, -47, 238), (6, 5, 6), 2, mir=False)      # 帯と、獅子の留め金
        q.loft([(0, -4, 160, 72, 54), (0, -5, 176, 76, 57), (0, -6, 200, 67, 50), (0, -7, 222, 56, 41), (0, -8, 240, 46, 31)], 3, mir=False, fold=4, nf=8, jag=16, seed=6)      # 草摺。焼け焦げて、雲に溶ける
    with s.f('Kumo', 2.3) as q:      # 雲：渦を巻く瘤の集まり
        rg = np.random.default_rng(4)
        for z, r, n, w in ((168, 62, 9, 21), (145, 72, 11, 24), (118, 64, 9, 23), (96, 44, 7, 20), (76, 27, 5, 16)):
            for i in range(n):
                a = i/n*6.28+rg.uniform(0, .5); c = A(np.cos(a)*r, 6+np.sin(a)*r*.86, z+rg.uniform(-7, 7)); e = w*rg.uniform(.8, 1.15); q.ell(tuple(c), (e, e, e*.82), 6, mir=False)
        q.loft([(0, 4, 60, 22, 20), (0, 4, 100, 48, 42), (0, 2, 160, 66, 52)], 8, mir=False)
        q.path(smo([(-4, 4, 80), (-10, 6, 58), (2, 4, 44), (14, 2, 34), (4, 0, 22), (-6, 0, 18)]), np.linspace(20, 3, 31), 5)
        for x, y, z, a in ((84, 0, 112, 1), (-86, 4, 118, -1), (60, 50, 104, 1), (-56, 56, 100, -1), (34, -40, 78, 1), (-40, -34, 74, -1)): q.path(smo([(x*.7, y*.7, z+8), (x, y, z-4), (x+10*a, y, z-20), (x+2*a, y, z-30)]), np.linspace(13, 2, 19), 4)
    s.kaku = {'Head': -4}
    with s.f('Head', .8, .4) as q:      # 顔。高さと奥行きは、正面図と横の図の目・鼻・口に合わせる
        q.ell((0, -6, 404), (20.5, 27, 24), 4, mir=False); q.ell((0, -14, 384), (19, 20, 20), 5, mir=False); q.cap((0, 2, 362), (0, 0, 388), 15, 16, 5, mir=False); q.cap((0, 4, 355), (0, 3, 368), 22, 15, 5, mir=False)
        q.ell((0, -32, 404), (9, 4, 7), 4, mir=False); q.path([(3, -35.5, 401.5), (10, -33, 404), (17, -23, 407.5)], [3.0, 2.8, 1.8], 4, mir=True)      # 額のしわと、怒った眉
        q.ell((11, -27.6, 396.8), (6.4, 5.2, 3.4), 3); q.ell((15, -22, 387), (6, 8, 6), 4)      # 目と頬
        q.cap((0, -33, 399), (0, -39, 390), 2.8, 3.8, 2, mir=False); q.ell((4.6, -35, 388.5), (3.4, 4, 2.9), 1.5)      # 鼻
        q.ell((0, -28, 381), (12.5, 8, 4), 2.5, mir=False); q.ell((0, -24, 367.5), (11, 9, 5), 3, mir=False); q.ell((0, -33, 374), (12.4, 14, 5.2), 1.5, mir=False, sub=True)      # 上あご・下あご・開いた口
        q.ell((8.3, -31.5, 377), (1.5, 1.6, 3.4), .6); q.ell((8, -30, 370.5), (1.4, 1.5, 3), .6); q.ell((0, -30.5, 378.6), (8, 1.8, 1.6), .6, mir=False); q.ell((0, -29, 369.4), (7.5, 1.8, 1.6), .6, mir=False)      # 牙と歯
        q.ell((22.5, 0, 392), (3, 6, 10), 2); q.cap((23.5, 3, 398), (25.5, 7, 408), 2.6, .8, 2)      # 耳
    rinkaku(s, 'Head', 359, 416, (370, 379))
    rw = [np.nonzero(s.m[y, s.cs-60:s.cs])[0] for y in range(G)]; rw = np.array([r[0]-60 if len(r) else -60 for r in rw], float); s.hashi = lambda z: np.interp(G-z, np.arange(G), rw)+2.2      # 横の図の輪郭の線より内側だけを使う
    s.kao = (2, 776, 104, 244, 354, 414, -4, [(6.5, 395.5, -33), (10.5, 396.5, -29), (14, 397.5, -24.5), (16.5, 397.5, -21.5), (11.6, 376, -20), (6, 387.5, -35), (10, 403, -34), (18, 408, -25), (16, 377, -14), (19, 380, -10), (19.5, 397, -17)])      # 目頭・目・目尻・口角・小鼻・眉
    with s.f('Head', 1.2, .5) as q:      # 髪の土台
        q.ell((0, -3, 418), (22.5, 32, 17), 4, mir=False); q.ell((0, 12, 402), (20, 17, 24), 5, mir=False); q.ell((0, -36, 406), (19, 24, 15), 3, mir=False, sub=True)
    for i, x in enumerate((-13, -9, -4.5, 0, 4.5, 9, 13)):      # 額ぎわから、立って後ろへ流れる髪
        b = A(x, -33+abs(x)*.55, 417.5-abs(x)*.05); L = 24+6*((i*3) % 4)/3; P = smo([b+A(0, 9, -2), b+A(x*.1, -3, 6), b+A(x*.2, 0, L*.62), b+A(x*.15, 9, L*1.05), b+A(x*.05, 20, L*1.3)], 4); s.tube('Head', P, np.interp(np.linspace(0, 1, len(P)), [0, .3, .6, .85, 1], [4.5, 6, 5, 2.4, .25]), 8, .55, A(0, -1, .2))
    rg = np.random.default_rng(5)
    for h, n, L0, L1 in ((0, 20, 17, 25), (1, 17, 26, 35), (2, 12, 32, 42), (3, 7, 34, 44)):      # 炎のように、後ろへ流れて逆巻く白い髪
        for i in range(n):
            a = (i+.5*(h % 2))/n*6.283+rg.uniform(-.1, .1); cx, fr = np.cos(a), -np.sin(a); R = (21, 17, 11, 4)[h]; b = A(cx*R, 2-fr*R*1.2, (408, 419, 427, 431)[h]+(5 if fr > .3 and h == 0 else 0)-(8 if fr < -.5 and h == 0 else 0))
            if h == 0 and fr > .62: continue      # 額は出す
            L = rg.uniform(L0, L1); o = A(cx*(.75-.12*h), .30-fr*.42, .9); o = nz(o); sw = rg.uniform(-.28, .28); sd = A(-np.sin(a), np.cos(a)*.5, 0)*sw
            P = smo([b-o*5, b+o*L*.28+A(cx*3, -fr*3, 0), b+o*L*.62+A(cx*3, 3, 1)+sd*L*.5, b+o*L*.9+A(cx*-1, 8, 3)+sd*L*.2, b+o*L*1.12+A(cx*-3, 15, 5)-sd*L*.3], 4); s.tube('Head', P, np.interp(np.linspace(0, 1, len(P)), [0, .25, .5, .8, 1], [6, 8.2, 7, 3.4, .25])*rg.uniform(.85, 1.1), 8, .5, A(cx, -fr, .15))
    def ude(n, sh, el, fi, ra, st, rb=None):
        for sg in (1, -1):
            m = A(sg, 1, 1); nm = f'{n}{"LR"[sg < 0]}'; S, E, F_ = A(*sh)*m, A(*el)*m, A(*fi)*m; a, b, c = ra; d1, d2 = E-S, F_-E
            with s.f(nm, 1.5) as q:
                q.ell(tuple(S), (a*1.16, a*1.1, a*1.16), 8, mir=False); q.cap(tuple(S), tuple(E), a*.92, b, 7, mir=False); q.ell(tuple(S+d1*.48+A(0, -3, 3)), (a*1.0, a*.95, a*1.0), 7, mir=False); q.ell(tuple(E), (b*1.0,)*3, 6, mir=False)
                q.cap(tuple(E), tuple(F_), b*.96, c, 7, mir=False); q.ell(tuple(E+d2*.3), (b*1.16,)*3, 8, mir=False)
                q.cap(tuple(E+d2*.10), tuple(E+d2*.84), b*1.20, c*1.32, 1.5, mir=False)      # 籠手
                if n == 'UdeA':      # 雲の肩当てと、重ねた板
                    q.ell(tuple(A(66, 0, 348)*m), (26, 27, 23), 4, mir=False)
                    for i, (x, z, r) in enumerate(((74, 332, 24), (79, 321, 22.5), (83, 310, 21))): q.cap(tuple(A(x, -1, z)*m), tuple(A(x+3, -1, z-7)*m), r-1, r+1.5, 1.2, mir=False)
            te(s, nm, E, F_, z=1.12); P, Q = A(*st[0])*m, A(*st[1])*m; s.tube(nm, [P, P+(Q-P)*.5, Q], [3.2, 3.6, 4.0], 8, k='-ki'); q_ = nz(Q-P); s.tube(nm, [Q-q_*2, Q+q_*2, Q+q_*6, Q+q_*9.5], [4., 6.4, 6.2, 2.5], 8, k='-ki')
    ude('UdeA', (60, 2, 336), (88, -2, 282), (112, -22, 220), (19, 14, 9), ((86, -14, 229), (176, -46, 192)))
    ude('UdeB', (62, 16, 322), (112, 20, 309), (163, 4, 303), (15, 13, 9), ((150, 2, 276), (184, 4, 366)))
    ude('UdeC', (62, 22, 350), (118, 24, 368), (147, 10, 412), (15, 13, 9), ((162, 8, 393), (112, 10, 474)))
    # 雷太鼓の輪
    c = A(0, 78, 412); s.ring('Wa', c, (0, 1, 0), 88, 3.6, 3.6, 56, k=None)
    for i in range(8): t = np.pi/2+i/8*6.283; s.drum('Wa', c+A(np.cos(t)*88, 0, np.sin(t)*88), (0, 1, 0), 19.5, 11, 20, k=None)
    # 羽衣
    for sg in (1, -1):
        P = smo([(0, 34, 432), (sg*36, 20, 424), (sg*58, 2, 400), (sg*50, -26, 372), (sg*50, -42, 334), (sg*60, -42, 280), (sg*72, -44, 232), (sg*96, -20, 196), (sg*118, -8, 168), (sg*132, 0, 130)], 5); s.tube('Nuno', P, np.interp(np.linspace(0, 1, len(P)), [0, .3, .7, .88, 1], [7, 8, 9, 13, 1.5]), 6, .16, (sg*.5, -1, .2), k='-')
    def jiji(n, c): return 'shiro' if n == 'Head' and c[2] > 398 else 'kinu' if n == 'Nuno' else 'ki' if n == 'Wa' else (150, 405, 290, 440) if n == 'Kumo' else 'tetsu'
    return s, dict(Body=14000, Kumo=12000, Head=20000, Nuno=3000, Wa=9000, **{f'Ude{a}{b}': 5500 if a == 'A' else 3400 for a in 'ABC' for b in 'LR'}), jiji
def naraku():
    s = Zu('naraku', 205, 520, 825); rg = np.random.default_rng(3); s.kaku = {'Head': (-16, 46, 112, 426)}; s.kura = {'Head': (135, 150, 'st')}
    def iwa(q, c, r, n=5, k=3, sp=.55):      # 割れた岩：角ばった塊の集まり
        for i in range(n): d = rg.normal(size=3); d = nz(d)*np.array(r)*sp*rg.uniform(.2, 1); q.ell(tuple(A(*c)+d), tuple(np.array(r)*rg.uniform(.55, .85, 3)), k, R=sc.rot('z', rg.uniform(0, 90))@sc.rot('x', rg.uniform(-40, 40)), mir=False)
    with s.f('Dodai', 2.6) as q:      # 腰から下の、岩の裳
        q.loft([(0, 0, 8, 100, 88), (0, 0, 40, 88, 78), (0, -4, 90, 78, 62), (0, -6, 140, 66, 48), (0, -6, 180, 56, 42), (0, -6, 212, 50, 38), (0, -6, 222, 40, 30)], 5, mir=False, fold=9, nf=13, p=2.2)
        for i in range(34):
            a = i/34*6.28+rg.uniform(-.1, .1); z = rg.choice([14, 30, 52, 84, 118]); r = np.interp(z, [10, 60, 130], [1.06, .92, .72]); c = A(np.cos(a)*100*r, np.sin(a)*86*r, z); w = rg.uniform(13, 20); q.cap(tuple(c-A(0, 0, w)), tuple(c+A(-np.cos(a)*8, -np.sin(a)*8, w*rg.uniform(1, 1.9))), w, w*.35, 2, mir=False)
    with s.f('Body', 2.) as q:      # 肩の岩・首・背骨・肋骨。胴は空ろ
        q.cap((0, 6, 372), (0, -4, 396), 22, 17, mir=False); q.cap((18, 12, 372), (78, 4, 350), 20, 22, 9, sq=.95); q.ell((88, 0, 338), (28, 27, 30), 6); q.ell((52, 24, 335), (28, 20, 36), 6); q.ell((44, -14, 348), (22, 12, 12), 5)
        for i in range(10): a = A(rg.uniform(40, 104), rg.uniform(-18, 22), rg.uniform(345, 368)); q.ell(tuple(a), (14, 12, 11), 2, R=sc.rot('y', rg.uniform(-40, 40)))
        for z in np.arange(215, 372, 11.5): q.ell((0, 34, z), (9, 8, 6.5), 2, mir=False); q.cap((0, 36, z), (0, 48, z-3), 4, 2.2, 2, mir=False); q.cap((6, 36, z), (15, 40, z+2), 3, 1.6, 2)
        for i, z in enumerate((346, 330, 314, 298, 282, 268)): w = (46, 50, 52, 50, 44, 36)[i]; q.path([(x*sg_, y, z_) for x, y, z_ in [(w*np.sin(t), -2-36*np.cos(t), z-16*(1-np.cos(t))*.5+4) for t in np.linspace(.18, 2.9, 16)] for sg_ in (1,)], 3.9, 2, mir=True)
        q.cap((0, -38, 352), (0, -36, 318), 6, 4, 3, mir=False); q.path([(4, -34, 356), (30, -32, 362), (62, -14, 364)], 5, 3, mir=True)
    with s.f('Hono', 2.) as q: q.loft([(0, -8, 218, 24, 18), (0, -8, 236, 24, 18), (0, -6, 262, 15, 13), (0, -2, 286, 6, 6), (0, 0, 300, 2, 2)], 4, mir=False, fold=3, nf=5)      # 胴の青い炎
    with s.f('Head', 1.5) as q:
        q.loft([(0, -18, 384, 12, 17), (0, -20, 396, 19, 24), (0, -19, 414, 25, 28), (0, -14, 436, 26, 30), (0, -8, 452, 21, 25), (0, -4, 464, 11, 14), (0, -4, 468, 5, 6)], 4, mir=False, p=1.6); q.ell((13, -28, 424), (12, 15, 20), 3, R=sc.rot('z', 24)); q.cap((0, -12, 385), (0, 0, 372), 16, 20, mir=False)
    for sg in (1, -1):      # 大きな岩の腕
        n = 'UdeL' if sg > 0 else 'UdeR'; m = A(sg, 1, 1)
        with s.f(n, 2.) as q:
            q.ell(tuple(A(98, -2, 330)*m), (25, 26, 27), 6, mir=False); q.cap(tuple(A(104, 0, 322)*m), tuple(A(122, 2, 262)*m), 22, 20, 6, mir=False); q.cap(tuple(A(124, 2, 255)*m), tuple(A(140, -4, 178)*m), 25, 31, 6, sq=.95, mir=False); q.cap(tuple(A(140, -4, 178)*m), tuple(A(134, -6, 120)*m), 31, 23, 5, sq=.95, mir=False)
            for a, b, r in (((126, 8, 250), (118, 24, 276), 13), ((150, 2, 245), (160, 8, 268), 12), ((112, -12, 196), (108, -18, 236), 14), ((164, -4, 190), (168, 0, 225), 12), ((140, -28, 170), (136, -28, 220), 13), ((142, 22, 160), (138, 24, 215), 14)): q.cap(tuple(A(*a)*m), tuple(A(*b)*m), r, r*.35, 2, mir=False)
            q.ell(tuple(A(133, -8, 88)*m), (26, 20, 24), 6, mir=False)
            for i, (x, L) in enumerate(((112, 50), (124, 60), (137, 62), (149, 52))): P = [A(x, -14, 78)*m, A(x-1, -20, 78-L*.45)*m, A(x-3, -14, 78-L*.8)*m, A(x-4, -6, 78-L)*m]; q.path(P, [8.5, 8, 7, 5], 2)
            q.path([A(112, -14, 92)*m, A(98, -24, 70)*m, A(98, -24, 46)*m], [9, 8, 5], 2)
    with s.f('Gasho', 1.5) as q:      # 合わせた手
        q.ell((56, -16, 308), (20, 18, 20), 5); q.cap((58, -18, 308), (74, -34, 262), 15, 14, 5); q.cap((74, -34, 262), (20, -76, 284), 14, 9.5, 5); q.ell((52, -50, 270), (15, 14, 13), 5)
        q.cap((12, -80, 286), (5, -84, 318), 7, 6.5, 4, sq=1.5); [q.cap((4.5, -94+i*7, 312), (3.6, -95+i*7, 352-abs(i-1.3)*5), 3.9, 2.8, 1.5) for i in range(4)]; q.cap((9, -70, 300), (8, -68, 322), 4, 3, 2)
    for i, (x0, z0, x1, z1, dy) in enumerate(((8, 386, 16, 468, 0), (16, 384, 36, 510, 0), (24, 380, 66, 522, 4), (30, 374, 98, 505, 8), (34, 366, 122, 478, 12), (38, 356, 139, 436, 16), (40, 346, 146, 396, 20), (42, 336, 146, 356, 22), (40, 326, 128, 330, 20))):      # 後光の骨
        for sg in (1, -1):
            a, b = A(x0*sg, 46, z0-22), A(x1*sg, 84-dy*.5, z1); d = b-a; o = nz(A(d[2]*sg, 0, -d[0]*sg))*np.linalg.norm(d)*-.10; P = smo([a, a+d*.35+o*.7, a+d*.7+o, b], 6); t = np.linspace(0, 1, len(P)); r = np.interp(t, [0, .06, .2, .46, .5, .54, .8, 1], [6, 6.5, 4.6, 4.2, 5.6, 4.4, 3.6, .5]); s.tube('Hone', P, r, 8)
    def nawa(P, r=5.5):      # 注連縄：三本をよる
        P = smo(P, 8); d = nz(np.gradient(P, axis=0)); t = np.arange(len(P))
        for j in range(3): a = nz(np.cross(d, (0, .3, 1))); b = np.cross(a, d); u = t*.62+j*2.094; s.tube('Nawa', P+(a*np.cos(u)[:, None]+b*np.sin(u)[:, None])*r*.5, r*.62, 6)
    nawa([(np.cos(a)*62, -6+np.sin(a)*50, 196+np.sin(a+2.2)*6) for a in np.linspace(0, 6.283, 17)]); nawa([(np.cos(a)*66, -6+np.sin(a)*52, 172-np.cos(a-.3)*9) for a in np.linspace(0, 6.283, 17)], 5)
    nawa([(-62, 10, 384), (-52, -24, 366), (-22, -42, 346), (0, -47, 341), (22, -42, 346), (52, -24, 366), (62, 10, 384)]); nawa([(62, 10, 384), (30, 34, 384), (0, 40, 380), (-30, 34, 384), (-62, 10, 384)])
    for x, z, y in ((-20, 178, -62), (24, 176, -62), (-42, 352, -42), (46, 352, -42)):      # 紙垂
        for j in range(4): w = 7; c = A(x+(j % 2)*5*(1 if x > 0 else -1), y-j*.8, z-j*11.5); V = [c+A(a*w*.8, b, e*7) for b in (-.5, .5) for a, e in ((-1, 1), (1, .6), (1, -1), (-1, -.6))]; s.add('Shide', V, [[0, 1, 2], [0, 2, 3], [4, 6, 5], [4, 7, 6], [0, 4, 5], [0, 5, 1], [1, 5, 6], [1, 6, 2], [2, 6, 7], [2, 7, 3], [3, 7, 4], [3, 4, 0]], '-')
    def jiji(n, c): return 'hone' if n == 'Hone' else (813, 92, 837, 116) if n == 'Head' else 'shiro' if n == 'Shide' else 'wara' if n == 'Nawa' else (186, 268, 216, 318) if n == 'Hono' else (790, 400, 870, 500) if c[2] < 200 else 'iwa'
    return s, dict(Dodai=11000, Body=14000, Hono=1500, Head=3500, UdeL=7000, UdeR=7000, Gasho=7000, Hone=9000, Nawa=14000), jiji
def namidaame():
    s = Zu('namidaame', 205, 487, 830); im = s.im; s.kaku = {'Head': (-8, 100, 181, 0)}; s.kura = {'Kami': (118, 90), 'Body': (185, 40), 'SodeL': (150, 60, 'st'), 'SodeR': (150, 60, 'st')}
    with s.f('Head', 1.1) as q:
        q.ell((0, -12, 417), (17, 19, 23), 5, mir=False); q.ell((0, -17, 405), (12, 13, 15), 5, mir=False); q.cap((0, -28, 398), (0, -27, 395), 4, 3, 4, mir=False); q.ell((0, -31, 411), (2.6, 4, 6), 3, mir=False); q.cap((0, -4, 398), (0, -2, 366), 8.5, 10, mir=False); q.ell((0, -31.5, 403), (4, 2, 2), 2, mir=False)
    with s.f('Kami', 1.6) as q:      # 髪：頭を包み、背へ流れる
        q.ell((0, -3, 424), (21.5, 22, 27), 5, mir=False); q.ell((0, -36, 405), (13.5, 16, 24), 3, mir=False, sub=True); q.loft([(0, 20, 280, 20, 7), (0, 22, 310, 30, 10), (0, 20, 350, 33, 13), (0, 12, 390, 27, 17), (0, 4, 420, 21, 20)], 6, mir=False, fold=3, nf=15)
        for a, b, c in (((17, -14, 425), (22, -18, 385), (34, -18, 340)), ((19, -8, 420), (32, -10, 380), (46, -10, 330)), ((18, 0, 410), (40, 6, 365), (72, 10, 325))): q.path(smo([a, b, c, (c[0]+8, c[1]+4, c[2]-36)]), np.linspace(7, 1.2, 19), 3, mir=True)
    rg = np.random.default_rng(1)
    for i in range(16): sg = 1 if i % 2 else -1; a = A(sg*rg.uniform(10, 24), rg.uniform(4, 20), rg.uniform(340, 400)); s.tube('Kami', k='-', P=smo([a, a+A(sg*rg.uniform(14, 30), 8, -34), a+A(sg*rg.uniform(30, 54), 14, -70), a+A(sg*rg.uniform(44, 86), 16, rg.uniform(-118, -84))], 5), r=np.linspace(3.4, .4, 16), n=5)
    with s.f('Body', 1.8) as q:
        q.loft([(0, 0, 376, 12, 11), (0, 0, 368, 26, 14), (0, 0, 356, 41, 18), (0, -3, 335, 38, 21), (0, -4, 312, 32, 20), (0, -4, 296, 31, 20), (0, -3, 276, 36, 24), (0, 2, 240, 46, 33), (4, 12, 190, 60, 46), (8, 26, 145, 76, 60), (10, 36, 112, 88, 70), (10, 40, 90, 90, 72)], 5, mir=False, fold=8, nf=15, jag=34, seed=3)
        q.cap((0, -22, 318), (0, -23, 300), 7, 7, 3, mir=False)
    for i in range(70):      # 裾は、雨の糸になってほどける
        a = i/70*6.283+rg.uniform(-.1, .1); r = rg.uniform(.45, 1); c = A(10+np.cos(a)*86*r, 38+np.sin(a)*66*r, rg.uniform(88, 120)); u = A(np.cos(a)*14+8, np.sin(a)*12+12, 0); L = rg.uniform(50, 92); P = smo([c, c+u*.5+A(0, 0, -L*.4), c+u*1.3+A(rg.uniform(-9, 9), 0, -L*.75), c+u*2+A(rg.uniform(-16, 16), 0, -L)], 4); s.tube('Ito', P, np.linspace(rg.uniform(1.4, 3.2), .3, len(P)), 5, .6, k='-')
    with s.f('Gasho', 1.3) as q:      # 合わせた手
        q.cap((38, -2, 346), (47, -16, 310), 12, 13, 5); q.cap((47, -16, 310), (24, -36, 322), 13, 10, 5); q.cap((26, -36, 321), (8, -46, 336), 6, 4.6, 3); q.cap((7, -46, 338), (4, -48, 352), 4.6, 4.2, 3, sq=1.4); [q.cap((2.7, -53+i*3.4, 350), (2.2, -53+i*3.4, 371-abs(i-1.3)*2.4), 2., 1.3, 1) for i in range(4)]
    for sg in (1, -1):      # 広げた手と、長い袖
        n = 'SodeL' if sg > 0 else 'SodeR'; m = A(sg, 1, 1)
        with s.f(n, 1.5) as q:
            q.cap(tuple(A(40, 6, 346)*m), tuple(A(62, 6, 302)*m), 14, 14, 6, mir=False); q.cap(tuple(A(62, 6, 302)*m), tuple(A(86, 0, 282)*m), 14, 13, 6, mir=False); q.cap(tuple(A(84, 0, 282)*m), tuple(A(106, -6, 268)*m), 6, 4.6, 3, mir=False); q.ell(tuple(A(110, -7, 266)*m), (8, 5, 5), 3, mir=False)
            for i in range(4): q.cap(tuple(A(112, -10+i*3, 265)*m), tuple(A(124-abs(i-1.5)*2, -13+i*4.5, 259+i*1.2)*m), 2.1, 1.1, 1, mir=False)
            q.cap(tuple(A(106, -10, 268)*m), tuple(A(112, -15, 274)*m), 2.2, 1.3, 1, mir=False)
            q.path([A(74, 4, 288)*m, A(82, 8, 250)*m, A(90, 14, 205)*m, A(96, 18, 168)*m, A(99, 19, 150)*m], [13, 15, 16, 14, 7], 8); q.path([A(58, 6, 296)*m, A(64, 10, 250)*m, A(74, 16, 210)*m, A(88, 20, 165)*m], [12, 11, 11, 9], 8)
    for nm, pl, dz in (('HaneA', [(752, 150), (700, 130), (668, 60), (672, 30), (700, 30), (745, 60), (790, 100), (806, 152), (800, 190), (770, 186)], 30), ('HaneB', [(655, 130), (700, 138), (742, 150), (775, 185), (812, 196), (812, 232), (776, 226), (720, 212), (660, 170)], 26), ('HaneC', [(680, 262), (676, 240), (700, 224), (742, 208), (788, 206), (812, 206), (816, 232), (790, 236), (760, 252), (700, 270)], 20)):      # 六枚の翼：背の図の輪郭のまま
        t = Zu('namidaame', 205, 487, 830); t.board('w', [(1660-x, y) for x, y in pl], 'b', lambda x, z: 18+dz*.5+(abs(x)/150)**1.5*34, 1.5, 4.5) if 0 else t.board('w', pl, 'b', lambda x, z: 18+dz*.5+(abs(x)/150)**1.5*34, 1.7, 4.5); V, F, k = t.P['w'][0]
        L, R_ = (V, F), (V*[-1, 1, 1], F[:, ::-1]); s.add(nm+('L' if V[:, 0].mean() > 0 else 'R'), *L, 'b', True); s.P.setdefault(nm+('R' if V[:, 0].mean() > 0 else 'L'), []).append((R_[0], R_[1], 'B'))
    V, F, n = [], [], 60      # 三日月の輪
    for i in range(n+1):
        a = np.radians(-128+256*i/n)-np.pi/2; w = 10.5*np.cos((i/n-.5)*np.pi)**.8+.3; c = A(0, 30, 440); d = A(np.cos(a), 0, np.sin(a)); V += [c+d*(52+b)+A(0, t, 0) for b, t in ((0, -1.6), (-w, -1.1), (-w, 1.1), (0, 1.6))]
    for i in range(n):
        for j in range(4): a, b = i*4+j, i*4+(j+1) % 4; F += [[a, b, b+4], [a, b+4, a+4]]
    s.add('Tsuki', V, F, '-')
    for sg in (1, -1): P = smo([(0, 44, 300), (sg*36, 36, 308), (sg*58, 10, 346), (sg*60, -6, 372), (sg*68, -16, 350), (sg*50, -24, 322), (sg*66, -28, 290), (sg*98, -20, 250), (sg*124, -8, 214), (sg*136, 2, 180), (sg*142, 6, 128)], 5); s.tube('Nuno', P, np.interp(np.linspace(0, 1, len(P)), [0, .3, .7, .92, 1], [9, 9, 10, 13, 4]), 6, .12, (sg*.5, -1, .2), k='-')
    def jiji(n, c): return 'kuro' if n == 'Kami' or n.startswith('Hane') else 'shiro' if n in ('Head', 'Gasho') else 'gin' if n == 'Tsuki' else 'kinu' if n == 'Nuno' else 'ito' if n == 'Ito' else 'kuro' if c[2] > 200 else 'beni'
    return s, dict(Head=3500, Kami=12000, Body=14000, Ito=6000, Gasho=6000, SodeL=5000, SodeR=5000, Nuno=3000), jiji
def ieji():
    s = Zu('ieji', 197, 502, 830); rg = np.random.default_rng(6); s.kura = {'Head': (165, 45), 'Body': (205, 40), 'Wa': (190, 45)}; s.ura = ('Wa',)
    def rokkaku(name, c, r, z0, z1, n=6, prof=None, rot=np.pi/6, k=None):      # 六角の灯籠：胴・笠・台
        V, F = [], []
        for z, q in prof: V += [A(c[0]+np.cos(rot+j/n*6.283)*r*q, c[1]+np.sin(rot+j/n*6.283)*r*q, z) for j in range(n)]
        m = len(prof)
        for i in range(m-1):
            for j in range(n): a, b = i*n+j, i*n+(j+1) % n; F += [[a, b, b+n], [a, b+n, a+n]]
        V += [A(c[0], c[1], prof[0][0]), A(c[0], c[1], prof[-1][0])]; e = len(V); F += [[e-2, (j+1) % n, j] for j in range(n)]+[[e-1, (m-1)*n+j, (m-1)*n+(j+1) % n] for j in range(n)]; V2, F2 = np.array(V)[np.array(F).ravel()], np.arange(len(F)*3).reshape(-1, 3); s.add(name, V2, F2, k)
    def toro(name, c, r, zs, k=None):      # 灯籠ひとつ。zs: 台の下, 胴の下, 胴の上, 笠の端, 笠の頂
        a, b, d, e, f = zs; rokkaku(name, c, r, a, b, prof=[(a, .98), (a+(b-a)*.5, 1.0), (b, .86)], k=k); rokkaku(name, c, r, b, d, prof=[(b, .82), (d, .88)], k=k); rokkaku(name, c, r, d, f, prof=[(d, .9), (e, 1.24), (e+(f-e)*.22, 1.06), (e+(f-e)*.55, .62), (f, .2)], k=k)
        for j in range(6): t = np.pi/6+j/6*6.283; u = A(np.cos(t), np.sin(t), 0); s.tube(name, [A(c[0], c[1], a)+u*r*.95, A(c[0], c[1], d)+u*r*.92, A(c[0], c[1], e)+u*r*1.2, A(c[0], c[1], e+(f-e)*.3)+u*r*1.16], r*.07, 5); s.tube(name, smo([A(c[0], c[1], e)+u*r*1.1, A(c[0], c[1], e+1)+u*r*1.34, A(c[0], c[1], e+(f-e)*.32)+u*r*1.48], 4), np.linspace(r*.08, r*.03, 9), 5)
    c = (0, -4); toro('Head', c, 35, (388, 399, 438, 441, 468)); s.ring('Head', A(0, -4, 474), (0, 1, 0), 7, 1.7, 1.7, 20)
    with s.f('Head', 1.6) as q:      # 牛の角
        q.path(smo([(22, -4, 450), (46, -6, 445), (64, -6, 452), (74, -4, 472), (72, -2, 496), (64, 0, 518)]), np.interp(np.linspace(0, 1, 31), [0, .25, .6, 1], [12, 11.5, 8, 1]), 3, mir=True)
    with s.f('Body', 2.) as q:
        q.loft([(0, 2, 392, 12, 12), (0, 2, 380, 20, 18), (0, 2, 366, 44, 24), (0, 2, 350, 60, 30), (0, 0, 320, 56, 33), (0, -2, 290, 50, 33), (0, -2, 270, 50, 33), (0, 2, 240, 58, 40), (2, 8, 190, 70, 52), (2, 16, 140, 82, 64), (2, 24, 100, 92, 76), (2, 28, 72, 97, 82)], 5, mir=False, fold=8, nf=11, jag=10, seed=5)
    for i in range(60):      # 裾の下は、燃え残る闇がほどけて消える
        a = i/60*6.283; r = rg.uniform(.3, 1); c_ = A(2+np.cos(a)*84*r, 22+np.sin(a)*68*r, rg.uniform(72, 100)); u = A(np.cos(a)*10, np.sin(a)*10+6, 0); L = rg.uniform(34, 74); s.tube('Kage', smo([c_, c_+u*.6+A(0, 0, -L*.4), c_+u+A(rg.uniform(-8, 8), 0, -L*.75), c_+u*1.6+A(rg.uniform(-10, 10), 0, -L)], 3), np.linspace(rg.uniform(6, 12), .4, 10), 6, .7, k='-')
    for i in range(420):      # 藁の蓑
        a = rg.uniform(0, 6.283); bk = max(0, np.sin(a)); z = rg.uniform(330, 378); r = np.interp(z, [330, 378], [1, .42]); b = A(np.cos(a)*64*r, 4+np.sin(a)*36*r, z); L = rg.uniform(26, 40)*(1+1.9*bk*(abs(np.cos(a)) < .8)); u = nz(A(np.cos(a)*.62, np.sin(a)*.42-(.1 if bk == 0 else 0), -1.)); P = [b, b+u*L*.5+A(np.cos(a), np.sin(a), 0)*3, b+u*L+A(rg.uniform(-3, 3), np.sin(a)*1, 0)]; s.tube('Mino', smo(P, 2), np.linspace(rg.uniform(2.6, 4), .5, 5), 4, .55, A(np.cos(a), np.sin(a), .2), False, k='-')
    def yubi(q, c, d, up, m, z=1., curl=0.):      # 鉄の手
        d, up = nz(A(*d)), A(*up); w = nz(np.cross(d, up)); q.ell(tuple(c*m), (7*z, 6*z, 6*z), 3, mir=False)
        for i in range(4): p = c+d*5*z+w*(i-1.5)*3.3*z; e = p+d*8*z-up*curl*3; f = e+d*7*z*(1-curl*.6)-up*curl*7; q.path([p*m, e*m, f*m], [1.9*z, 1.6*z, .9*z], 1)
        p = c+w*5*z; q.path([p*m, (p+w*4*z+d*4*z)*m, (p+w*5*z+d*9*z)*m], [2*z, 1.7*z, 1*z], 1)
    for sg in (1, -1):
        n = 'SodeL' if sg > 0 else 'SodeR'; m = A(sg, 1, 1)
        with s.f(n, 1.7) as q:      # 広げた腕と袖
            q.cap(tuple(A(52, 6, 346)*m), tuple(A(74, 4, 306)*m), 19, 18, 6, mir=False); q.cap(tuple(A(74, 4, 306)*m), tuple(A(102, 0, 276)*m), 17, 15, 6, mir=False); q.path([A(84, 4, 290)*m, A(94, 8, 240)*m, A(102, 12, 190)*m, A(104, 13, 170)*m], [15, 18, 17, 10], 8); q.path([A(66, 6, 290)*m, A(78, 10, 235)*m, A(92, 14, 185)*m], [14, 14, 12], 8)
        with s.f(n, 1.2) as q: q.path([A(98, 0, 280)*m, A(116, -4, 268)*m, A(134, -8, 262)*m], [6.5, 5, 4], 2); yubi(q, A(139, -9, 260), (1, -.25, -.45), (0, 0, 1), m)
    with s.f('Mochi', 1.5) as q:      # 灯籠を掲げる二本の腕
        q.cap((-50, 0, 340), (-56, -20, 300), 17, 17, 6, mir=False); q.cap((-56, -20, 300), (-40, -42, 305), 17, 14, 6, mir=False); q.path([(-50, -24, 296), (-52, -26, 262), (-48, -28, 236)], [14, 14, 8], 7)
        q.cap((50, 0, 335), (62, -18, 285), 17, 17, 6, mir=False); q.cap((62, -18, 285), (48, -44, 262), 17, 14, 6, mir=False); q.path([(58, -24, 268), (62, -24, 226), (60, -24, 196)], [15, 16, 9], 7)
    with s.f('Mochi', 1.1) as q:
        q.path([(-42, -42, 306), (-22, -66, 318), (-6, -80, 328)], [6, 5, 4.4], 2); yubi(q, A(-2, -84, 329), (.55, -.5, -.3), (.2, 0, 1), A(1, 1, 1), .95, .9); q.path([(48, -44, 262), (30, -66, 246), (14, -78, 236)], [6, 5, 4.4], 2); yubi(q, A(8, -82, 233), (-.9, -.3, -.1), (0, 0, 1), A(1, 1, 1), .95, .2)
    toro('Akari', (4, -84), 27, (236, 244, 284, 286, 304)); s.ring('Akari', A(4, -84, 310), (0, 1, 0), 7, 1.5, 1.5, 18)
    c = A(-1, 76, 390); s.ring('Wa', c, (0, 1, 0), 106, 10, 8, 64); s.ring('Wa', c, (0, 1, 0), 95, 2, 9.5, 64); s.ring('Wa', c, (0, 1, 0), 116.5, 2, 9.5, 64); s.drum('Wa', c, (0, 1, 0), 24, 9, 24); s.drum('Wa', c, (0, 1, 0), 11, 15, 18)
    for i in range(12): t = i/12*6.283; u = A(np.cos(t), 0, np.sin(t)); s.tube('Wa', [c+u*18, c+u*60, c+u*98], [4.6, 3.8, 4.6], 8); s.drum('Wa', c+u*106, (0, 1, 0), 7.5, 10, 10)
    for i in range(11): t = np.pi*(.97+1.06*i/10)+.0; p = c+A(np.cos(t)*119, 0, np.sin(t)*119); s.tube('Cho', [p, p-A(0, 0, 7)], .9, 4, k='-'); s.drum('Cho', p-A(0, 0, 22), (0, 0, 1), 10, 14, 14, k='-', prof=((-1, .5), (-.88, .62), (-.6, .92), (0, 1.02), (.6, .92), (.88, .62), (1, .5)))
    def jiji(n, c): return 'wara' if n == 'Mino' else 'hi' if n == 'Cho' else 'ki' if n == 'Wa' else 'sumi' if n == 'Kage' else 'tetsu' if n in ('Head', 'Akari') or n.startswith('Sode') and abs(c[0]) > 118 else 'mura'
    return s, dict(Head=6000, Body=10000, Kage=3000, Mino=16000, SodeL=4500, SodeR=4500, Mochi=8000, Akari=3000, Wa=9000, Cho=5000), jiji
KATA = {k: v for k, v in list(globals().items()) if k in ('kaminari', 'naraku', 'namidaame', 'ieji')}
if __name__ == '__main__':
    for n in sys.argv[1:]:
        s, b, j = KATA[n](); o = nuru(s, b, j); miru(s, o, os.environ.get('OUT', '/tmp')+f'/kami_{n}.jpg'); dasu(s, o)
