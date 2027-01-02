"""七章の妖怪の骨組みと重み。mob_rig.py から使う。"""
import numpy as np
A = np.array; st = lambda x: (lambda t: t*t*(3-2*t))(np.clip(x, 0, 1)); LR = (('L', 1), ('R', -1)); RIG7 = ('umibozu', 'isonade', 'funayurei', 'bakegani')
import ch8_rig; RIG7 += ch8_rig.RIG8      # 八章も、同じ口から入る
TAIL = (('Tail1', 120, 205), ('Tail2', 215, 192), ('Tail3', 310, 178), ('Tail4', 405, 162), ('Tail5', 470, 160))


EDGES = None


def isle(V):
    """つながった一かけごとの中心。藻・貝・針を、途中で裂かずに一つの骨の組へ付ける"""
    if EDGES is None or len(EDGES) == 0: return V
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    i = connected_components(coo_matrix((np.ones(len(EDGES)), EDGES.T), shape=(len(V),)*2))[1]; c = np.bincount(i); return np.stack([np.bincount(i, V[:, k])/c for k in range(3)], 1)[i]


def skel(n, B, LIMB, SOFT):
    if n in ch8_rig.RIG8: return ch8_rig.skel(n, B, LIMB, SOFT)
    def lr(a, par, p):
        for k, s in LR: B[a+k] = (par+k if par+k in B else par, (s*p[0], p[1], p[2]))
    if n == 'umibozu':      # 足は無い。腰から下は潮に溶け、水ぎわだけが地に残る
        B.update(Hips=('Root', (0, 0, 200)), Spine=('Hips', (0, 0, 300)), Chest=('Spine', (0, 0, 420)), Neck=('Chest', (0, -30, 575)), Head=('Neck', (0, -100, 600)), Lantern=('Chest', (0, -146, 442)))
        for a, b, p in zip(('UpperArm', 'Forearm', 'Hand', 'Fingers'), ('Chest', 'UpperArm', 'Forearm', 'Hand'), ((176, 4, 520), (230, 10, 382), (270, -42, 188), (276, -72, 122))): lr(a, b, p)
        for s, g in LR: LIMB['h'+s] = ('UpperArm'+s, 'Forearm'+s, 'Hand'+s, 'Elbow'+s, (g*.75, .6, -.2), None)
        SOFT['Lantern'] = ((0, -160, 330), 60, 5, .75, 28)
        for k, q, t in (('F', (0, -108, 214), (0, -118, 110)), ('B', (0, 108, 214), (0, 118, 110))): B['Weed'+k] = ('Hips', q); SOFT['Weed'+k] = (t, 42, 5, .6, 22)
        for s, g in LR:
            for k, b, q, t in (('Weed', 'Hips', (142, 0, 214), (152, 0, 110)), ('WeedU', 'UpperArm'+s, (192, 8, 556), (206, 8, 470)), ('WeedW', 'Forearm'+s, (262, -8, 340), (268, -8, 250))): B[k+s] = (b, (g*q[0], *q[1:])); SOFT[k+s] = ((g*t[0], *t[1:]), 42, 5, .6, 30)
    if n == 'isonade':      # 前足二本で歩き、尾は宙に持ち上げて振る
        B.update(Hips=('Root', (0, 20, 212)), Chest=('Hips', (0, -50, 214)), Head=('Chest', (0, -190, 222)), Jaw=('Head', (0, -200, 184)))
        for i, (k, y, z) in enumerate(TAIL): B[k] = ('Hips' if i == 0 else TAIL[i-1][0], (0, y, z))
        for a, b, p in zip(('Thigh', 'Shin', 'Foot'), ('Chest', 'Thigh', 'Shin'), ((104, -66, 196), (168, -18, 138), (172, -92, 48))): lr(a, b, p)
        for s, g in LR: LIMB['f'+s] = ('Thigh'+s, 'Shin'+s, 'Foot'+s, 'Knee'+s, (0, 1, 0), [(0, -100, -48), (0, 30, -48)])
        B['Net'] = ('Tail2', (0, 330, 146)); SOFT['Net'] = ((0, 330, 70), 70, 5, .85, 50)
    if n == 'funayurei':
        B.update(Hips=('Root', (0, 4, 420)), Spine=('Hips', (0, 0, 490)), Chest=('Spine', (0, 2, 580)), Neck=('Chest', (0, -4, 700)), Head=('Neck', (0, -24, 735)))
        for k, q in (('L', ((106, 6, 640), (160, 10, 470), (186, 12, 338), (190, -10, 286))), ('R', ((-106, 6, 640), (-164, -28, 470), (-192, -112, 344), (-194, -130, 322)))):
            for a, b, p in zip(('UpperArm', 'Forearm', 'Hand', 'Fingers'), ('Chest', 'UpperArm'+k, 'Forearm'+k, 'Hand'+k), q): B[a+k] = (b, p)
            g = 1 if k == 'L' else -1; LIMB['h'+k] = ('UpperArm'+k, 'Forearm'+k, 'Hand'+k, 'Elbow'+k, (g*.6, .6, -.5), None)
        B.update(HemF=('Hips', (0, -50, 350)), HemB=('Hips', (0, 60, 350)), Weed=('Hips', (0, 6, 230)), MinoB=('Chest', (0, 70, 640))); SOFT.update(HemF=((0, -60, 170), 60, 7, .5, 34), HemB=((0, 90, 170), 50, 6, .5, 38), Weed=((0, 16, 70), 45, 5, .6, 50), MinoB=((0, 130, 470), 70, 7, .5, 26))
    if n == 'bakegani':
        from ch7_shape import KLEG
        B.update(Hips=('Root', (0, 0, 300)), StalkL=('Hips', (58, -168, 380)), StalkR=('Hips', (-58, -168, 380)))
        for i, (c, k, j, t) in enumerate(KLEG):
            for s, g in LR:
                m = lambda p: (g*p[0], p[1], p[2]); a = str(i+1)+s; B['Coxa'+a] = ('Hips', m(c)); B['Leg'+a] = ('Coxa'+a, m(k)); B['Tip'+a] = ('Leg'+a, m(j)); d = A(m(t))-A(m(j)); LIMB['f'+a] = ('Coxa'+a, 'Leg'+a, 'Tip'+a, 'Knee'+a, (g*.35, .25*np.sign(k[1]+20), 1.), [tuple(d)])
        for k, g, q in (('L', 1, ((92, -138, 262), (152, -188, 268), (150, -214, 236), (110, -256, 104))), ('R', -1, ((92, -138, 262), (134, -184, 256), (140, -206, 226), (94, -238, 130)))):
            for a, b, p in zip(('Arm', 'Wrist', 'Hand', 'Pinch'), ('Hips', 'Arm'+k, 'Wrist'+k, 'Hand'+k), q): B[a+k] = (b, (g*p[0], p[1], p[2]))


def weights(n, part, V, B, chain, segd):
    if n in ch8_rig.RIG8: return ch8_rig.weights(n, part, V, B, chain, segd)
    V0 = V
    if part in ('Barn', 'Hole', 'Weed', 'Hooks') and n != 'funayurei': V = isle(V)
    if n == 'umibozu' and part == 'Weed': key = np.unique(np.round(V, 2), axis=0, return_inverse=True)[1].ravel(); r_ = np.lexsort((-V0[:, 2], key)); top = r_[np.unique(key[r_], return_index=True)[1]]; V = V0[top][key]      # 垂れた先ではなく、根元の付いた所で骨を決める
    x, y, z = V.T; W = {}; one = np.ones(len(V)); s = part[-1]; J = lambda k: B[k][1]
    def add(D, m=1.):
        for k, v in D.items(): W[k] = W.get(k, 0)+v*m
    def down(q, lf):
        for b, a, e in q: k = st((z-a)/(e-a)); W[b] = W.get(b, 0)+lf*k; lf = lf*(1-k)
        return lf
    if n == 'umibozu':
        def body(m): lf = m*1.; k = 1-st((z-55)/85); add({'Root': lf*k}); add({'Hips': down([('Chest', 350, 470), ('Spine', 235, 345)], lf*(1-k))})
        def arm(k, m):      # 肩は胸と溶け合わせる
            a = J('UpperArm'+k); d = (V-a) @ (lambda v: v/np.linalg.norm(v))(A([.62*(1 if k == 'L' else -1), 0, -.78])); r = st((d+78)/120)*m; add(chain(V, None, [('UpperArm'+k, 'Elbow'+k), ('Forearm'+k, None), ('Hand'+k, None), ('Fingers'+k, None)], B, (58, 34, 24)), r); add({'Chest': m-r})
        if part[:3] in ('Arm', 'Web'): arm(s, one)
        elif part in ('Body', 'Net', 'Chain', 'Rope', 'Skirt'): body(one)
        elif part in ('Barn', 'Hole', 'Weed'):
            ax = np.abs(x); on = np.zeros(len(V))
            d = segd(np.c_[ax, y, z], [(170, 4, 520), (230, 10, 382), (270, -42, 188)]); on = ((ax > 172) & (d < 105) & ~((z < 262) & (ax < 200)))*1.; [arm(k, on*(x*g > 0)) for k, g in LR]; body(1-on)
            if part == 'Weed':      # 根元は体に付き、先へ行くほど遅れて揺れる
                u = np.clip((V[:, 2]-V0[:, 2]-6)/80, 0, 1)**1.25*.95
                hp = (z < 240)*(1-on); u = u*(hp+(1-hp)*sum((W[b] for b in W if b[:-1] in ('UpperArm', 'Elbow', 'Forearm', 'Hand', 'Fingers')), np.zeros(len(V))))      # 胸に付いた葉は、腕に引かれない
                for b in list(W): W[b] = W[b]*(1-u)
                th = np.abs(np.arctan2(np.abs(x), np.abs(y)*1.2)); f = st((th-.5)/.6); add({'WeedF': u*hp*(1-f)*(y < 0), 'WeedB': u*hp*(1-f)*(y >= 0)}); up = st((z-400)/60)*(1-hp)
                for k, g in LR: a_ = (x*g > 0)*1.; add({'Weed'+k: u*hp*f*a_, 'WeedU'+k: u*up*a_, 'WeedW'+k: u*(1-hp-up)*a_})
        elif part in ('Head', 'Eye', 'Lid'): h = st((-y-20+.25*(z-560))/60) if part == 'Head' else one; W['Head'] = h; W['Neck'] = 1-h
        elif part in ('Lantern', 'Glass'): W['Lantern'] = one
        elif part in ('Water', 'Foam'): W['Root'] = one
        elif part == 'Float': k = (z > 400)*1.; W['Chest'] = k; W['Hips'] = 1-k
        else: W['Hips'] = one      # 板
    if n == 'isonade':
        def body(m):
            hd = st((-128-y)/78); lf = m*(1-hd); add({'Head': m*hd})
            for k, v in chain(V, None, [('Hips', None)]+[(q[0], None) for q in TAIL], B, (62, 46, 46, 44, 34)).items(): W[k] = W.get(k, 0)+lf*v
            c = st((10-y)/90); h = W.get('Hips', 0); W['Chest'] = W.get('Chest', 0)+h*c; W['Hips'] = h*(1-c)
        if part[:3] == 'Arm':
            a = J('Thigh'+s); g = 1 if s == 'L' else -1; r = st(((V-a) @ (A([g*.72, .35, -.6]))+58)/84); add(chain(V, None, [('Thigh'+s, 'Knee'+s), ('Shin'+s, None), ('Foot'+s, None)], B, (36, 22)), r); W['Chest'] = 1-r
        elif part in ('Jaw', 'TeethD', 'Tongue'): k = st((-150-y)/40) if part == 'Jaw' else st((-178-y)/30) if part == 'Tongue' else one; W['Jaw'] = k; W['Head'] = 1-k
        elif part in ('TeethU', 'Eye'): W['Head'] = one
        else:
            body(one)
            if part == 'Rope': k = st((142-z)/34)*((y > 200) & (y < 420)); [W.__setitem__(b, W[b]*(1-k)) for b in list(W)]; W['Net'] = k*1.      # 垂れた網
    if n == 'funayurei':
        g = 1 if s == 'L' else -1
        def hem(m): k = st((345-z)/150)*.9; f = st((40-y)/80); add({'HemF': m*k*f, 'HemB': m*k*(1-f), 'Hips': m*(1-k)})
        if part in ('Hat', 'HatRope', 'Hood', 'Void'): k = st((z-690)/40) if part == 'Hood' else one; W['Head'] = k; W['Chest'] = 1-k
        elif part[:3] == 'Arm': add(chain(V, None, [('UpperArm'+s, 'Elbow'+s), ('Forearm'+s, None), ('Hand'+s, None), ('Fingers'+s, None)], B, (30, 13, 10)))
        elif part[:6] == 'Sleeve': add(chain(V, None, [('UpperArm'+s, 'Elbow'+s), ('Forearm'+s, None)], B, (58,))); k = st((118-g*x)/50)*st((z-560)/80)*.85; [W.__setitem__(b, W[b]*(1-k)) for b in list(W)]; add({'Chest': k})
        elif part == 'Ladle': W['HandR'] = one
        elif part == 'Obi': W['Hips'] = one
        elif part == 'Skirt': hem(one)
        elif part == 'Weed': W['Weed'] = one
        elif part == 'Mino': u = st((np.abs(x)-88)/60)*st((700-z)/60)*.5*(y < 90); b = st((y-60)/50)*st((660-z)/110)*(1-u); W['UpperArmL'] = u*(x > 0); W['UpperArmR'] = u*(x < 0); W['MinoB'] = b; W['Chest'] = 1-u-b
        elif part == 'Rope':
            h = ((x < -150) & (y < -90) & (z > 150) & (z < 420))*1.; c = ((z > 520) & (h < 1))*1.; hd = st((z-692)/24)*c; W['HandR'] = h; W['Head'] = hd; W['Chest'] = c-hd; hem((1-h)*(1-c))
        else: W['Hips'] = down([('Chest', 510, 620), ('Spine', 440, 520)], one.copy())
    if n == 'bakegani':
        if part[:3] == 'Leg': a = part[3]+s; add(chain(V, None, [('Coxa'+a, 'Knee'+a), ('Leg'+a, None), ('Tip'+a, None)], B, (13, 9)))
        elif part[:4] == 'Claw': add(chain(V, None, [('Arm'+s, None), ('Wrist'+s, None), ('Hand'+s, None)], B, (14, 11)))
        elif part[:5] == 'Pinch': W['Pinch'+s] = one
        elif part in ('Stalk', 'Eye'): k = st((z-372)/16) if part == 'Stalk' else one; W['StalkL'] = k*(x > 0); W['StalkR'] = k*(x < 0); W['Hips'] = 1-k
        elif part in ('Barn', 'Hole'):
            on = (z < 275) & (np.abs(x) > 190); d = A([segd(np.c_[np.abs(x), y, z], [J(f'Leg{i}L'), J(f'Tip{i}L')]) for i in range(1, 5)]).argmin(0)
            for i in range(4):
                for k, g in LR: W[f'Leg{i+1}{k}'] = (on & (d == i) & (x*g > 0))*1.
            W['Hips'] = 1.-on
        else: W['Hips'] = one
    return W
