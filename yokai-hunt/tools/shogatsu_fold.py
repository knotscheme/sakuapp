"""「初春の獅子」の布のひだ。服ごとに折れ目の線を置き、線からの距離で高さ（u）を出す。形・影・凹凸の三つで同じ物を使う"""
import numpy as np
A = np.array


def lines(name):
    """[(点の列, 幅, 高さ, 型)]。型 0: 根元が深く先で消える 1: 中ほどが高い 2: 袴の折り目"""
    r = np.random.default_rng(abs(sum(map(ord, name)))*7+1); L = []; J = lambda a: r.uniform(-a, a)
    def arc(p, q, b): t = np.linspace(0, 1, 9)[:, None]; p, q = A(p, float), A(q, float); d = q-p; return p+d*t+A([-d[1], d[0]])*b*np.sin(t*np.pi)
    if name.startswith('torso'):
        for i, x in enumerate(np.linspace(-84, 84, 15)):      # 帯の上にたまる布
            x += J(4); L.append((arc((x, 536), (x*(1.0+J(.12))+J(12), 536+r.uniform(34, 62)+38*(i % 3 == 0)), J(.10)), r.uniform(6, 9.5), r.uniform(3.6, 5.8), 0))
        for s in (-1, 1):      # 脇から胸へ引かれる布
            for q, w, h in (((42, 662), 8, 4.2), ((26, 624), 10, 5.4), ((34, 588), 10, 5.6), ((60, 562), 8, 4.8)): L.append((arc((s*102, 652+J(5)), (s*(q[0]+J(6)), q[1]+J(6)), s*(.12+J(.05))), w, h, 0))
            L.append((arc((s*80, 738), (s*44, 616), s*.10), 11, 4.0, 1)); L.append((arc((s*58, 742), (s*24, 650), -s*.08), 9, 3.0, 1))
        if name.endswith('back'): L += [(arc((-16, 726), (-30, 575),   .06), 10, 4.2, 1), (arc((14, 724), (26, 580), -.07), 10, 4.2, 1), (arc((-60, 700), (30, 640), -.1), 8, 1.8, 1)]
    if name == 'sleeve':      # x: まわり、y: 肩から袖口（u）
        for b in (0, 1):
            for i, (f0, f1) in enumerate(((.34, .12), (.44, .30), (.54, .47), (.62, .64), (.74, .82), (.86, .93))):
                f0, f1 = (f0, f1) if not b else (1-f0, 1-f1); L.append((arc(((b+f0+J(.03))*120, r.uniform(30, 90)), ((b+f1+J(.03))*120, r.uniform(330, 372)), J(.035)), r.uniform(7, 10), r.uniform(3.4, 5.2), 3))
            for y, a in ((118, 16), (142, -20), (168, 22), (196, -14)): L.append((arc(((b+.24+J(.05))*120, y+a), ((b+.80+J(.05))*120, y-a), .12+J(.06)), 6, 2.4, 1))      # 肘の横じわ
    if name == 'hakama':
        for b in (0, 1):
            for f in (.12, .30, .48, .67, .85): L.append((arc(((b+f)*150, 512), ((b+f+(f-.5)*.05)*150, 216), J(.012)), 7, 7.0, 2))
            for f in np.linspace(.05, .95, 13): f += J(.02); L.append((arc(((b+f)*150, 204), ((b+f+J(.03))*150, r.uniform(236, 276)), J(.1)), r.uniform(4, 6), r.uniform(2.4, 3.8), 0))      # 裾の絞り
            for f0, z0, f1, z1 in ((.2, 470, .42, 330), (.75, 450, .58, 300), (.38, 380, .22, 262), (.9, 360, .72, 250)): L.append((arc(((b+f0)*150, z0), ((b+f1)*150, z1), .08), 9, 3.6, 1))
    return L


def coords(name, pos, ex):
    if name == 'sleeve': f = ex[:, 0]; b = ex[:, 2] > .5; return np.c_[np.where(b, 2-f, f)*120, ex[:, 1]*375]
    if name == 'hakama': f = ex[:, 0]; b = ex[:, 2] > .5; return np.c_[np.where(b, 2-f, f)*150, ex[:, 1]]
    return pos[:, [0, 2]]


def height(name, pos, ex=None):
    q = coords(name, pos, ex); H = np.zeros(len(q))
    for P, w, a, k in lines(name):
        lo, hi = P.min(0)-w*4, P.max(0)+w*4; m = np.flatnonzero(((q > lo) & (q < hi)).all(1))
        if not len(m): continue
        p = q[m]; best = np.full(len(m), 1e9); T = np.zeros(len(m)); D = np.zeros(len(m)); n = len(P)-1
        for i in range(n):
            e = P[i+1]-P[i]; l2 = e @ e; t = np.clip((p-P[i]) @ e/l2, 0, 1); v = p-P[i]-e*t[:, None]; d = np.hypot(*v.T); b = d < best; best[b] = d[b]; T[b] = (i+t[b])/n; D[b] = (np.sign(e[0]*v[:, 1]-e[1]*v[:, 0])*d)[b]
        if k == 2:      # 折り目：鋭い谷と、片側へ倒れた山
            en = np.clip(1.15-.75*T, .3, 1)*np.clip((1-T)/.08, 0, 1); H[m] += a*en*(-.95*np.exp(-(D/2.4)**2)+.75*np.exp(-((D-6.5)/5.)**2)); continue
        en = (1-T)**.75*np.clip(T/.06+.35, 0, 1) if k == 0 else np.sin(np.pi*T)**.6 if k == 1 else np.clip(T/.3, 0, 1)**.8*np.clip((1-T)/.05+.55, 0, 1); W = w*(.65+.8*T if k != 1 else 1.); g = np.exp(-(D/np.where(D > 0, W*1.25, W*.55))**2)-.62*np.exp(-((D+W*1.05)/(W*.55))**2)
        H[m] += a*en*g
    if name.startswith('torso'): z = pos[:, 2]; H *= np.clip((z-528)/8, 0, 1)*np.clip((752-z)/40, 0, 1)
    if name == 'sleeve': H *= np.clip(ex[:, 1]/.12, 0, 1)
    if name == 'hakama': H *= np.clip((512-pos[:, 2])/6, .3, 1)
    return H
