p='tools/fox.py'; s=open(p).read()
def R(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:70]); s=s.replace(a,b)
R("dog.FPATH, dog.HPATH = FPATH, HPATH; W = dog.weights('Body', V, {**B, 'Tail2': B['Tail1']}, chain); t = W.pop('Tail2')+W.pop('Tail1'); W['Hips'] = W.get('Hips', 0)+t; W['Neck'] = W.get('Neck', 0)+W.pop('Head')\n","""W, lf = {}, one.copy()
    for s, g in LR:      # 腿と上腕は、肉を丸ごと骨に付ける（半分だけ付けると、脚を振った時に伸びて薄くなる）
        for C_, r_, on, near, far, back in (([('FUpper'+s, 'FElbow'+s), ('FLower'+s, None), ('FPaw'+s, None)], (34, 16), (46, 58), 62, 112, 1.), ([('HUpper'+s, 'HKnee'+s), ('HLower'+s, None), ('HMeta'+s, None), ('HPaw'+s, None)], (50, 26, 16), (62, 58), 78, 150, .45)):
            a, b = A(B[C_[0][0]][1], float), A(B[C_[1][0]][1], float); L = np.linalg.norm((b-a)[1:]); ax = (b-a)[1:]/L; t = (V[:, 1:]-a[1:]) @ ax; c = np.clip(t, 0, L); e = V[:, 1:]-a[1:]-c[:, None]*ax; d = np.hypot(e[:, 0]*np.where(e[:, 0] > 0, back, 1.), e[:, 1]*(t > L)); hind = C_[0][0][0] == 'H'
            m = st((t+on[0])/(on[0]+on[1]))*st((far-d)/(far-near))*st((g*x-(4 if hind else 0))/30); m = np.where((z < 285) & (g*x > 0) & ((y < 40) == (not hind)), 1, m); m = np.minimum(m, lf)
            for k_, v in chain(V, None, C_, B, r_).items(): W[k_] = W.get(k_, 0)+v*m
            lf = lf-m
    for b, q in (('Neck', st((-190-y+(z-540)*.75)/110)), ('Chest', st((-10-y)/150)), ('Spine', st((160-y)/150))): W[b] = W.get(b, 0)+lf*q; lf = lf*(1-q)
    W['Hips'] = W.get('Hips', 0)+lf
""")
R("if q: b = smin(np.maximum(b, cut), w, 5)","if q: b = smin(np.maximum(b, cut), w, 12)"); R("else: a = smin(np.maximum(a, cut), w, 5)","else: a = smin(np.maximum(a, cut), w, 12)")
R("(560, 8.4), (574, 9), (592, 9)), lambda","(560, 9), (574, 10), (592, 10)), lambda"); R("(560, 8.4), (574, 9), (590, 9)), lambda","(560, 9), (574, 10), (590, 10)), lambda")
R("E(g*X0, 431, 585, 10.5, 12, 11)","E(g*X0, 430, 586, 10.5, 13, 10)")
R("r.uniform(32, 46), r.uniform(6, 9), 14, .05)      # 首すじ","r.uniform(32, 46)*(1-.6*st((i-15)/5)), r.uniform(6, 9)*(1-.4*st((i-15)/5)), 14, .05)      # 首すじ")
R("'move': (0, 0, -62+30*up+10*c)","'move': (0, 0, -34+26*up+4*c)")
R("(40 if f else -38)","(40 if f else -14)"); R("step(p+o, 640, .22, 104 if f else 92","step(p+o, 590, .22, 104 if f else 84"); R("640/.22/.40","590/.22/.40")
open(p,'w').write(s)
