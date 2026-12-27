import os
p='tools/kaihatsu_head.py'; s=open(p).read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a[:50]); s=s.replace(a,b)
r("X[:, 0] *= 1+.015*j; return X\n","X[:, 0] *= 1+.015*j; return deep(X)\n")
r("def head():",'''# 奥行きの目印：（正面の絵の中心からの横の幅 px, 高さ py, 横の絵の px）。正面で見える点が、横顔のどこにあるか
DEEP = A([(84, 608, 831), (45, 604, 800), (57, 525, 817), (90, 560, 838), (138, 435, 868), (46, 437, 815), (92, 412, 826), (92, 446, 828), (148, 367, 867), (62, 362, 800), (110, 480, 846), (150, 500, 893), (178, 500, 946), (110, 575, 850), (150, 590, 902), (178, 590, 962), (60, 660, 812), (110, 665, 856), (150, 665, 925), (70, 715, 832), (115, 705, 880), (60, 290, 806), (120, 290, 846), (165, 330, 918), (184, 430, 958), (60, 220, 822), (120, 225, 870)], float)
EDGE = A([(0, 60), (380, 42.5), (430, 42), (490, 41.6), (560, 41.2), (588, 40.6), (620, 39), (648, 37), (680, 33.2), (698, 30), (720, 23.5), (740, 14)], float)


def front(X, x, z):
    """正面から見た、その場所の一番手前の y"""
    m = (np.hypot(np.abs(X[:, 0])-x, (X[:, 2]-z)) < 2.6) & (X[:, 1] < 0); return np.percentile(X[m, 1], 15) if m.sum() > 3 else np.nan


def deep(X):
    X = X.copy(); K = [(d[0]*Q, float(fz(d[1])), float(fy(d[2]))) for d in DEEP]; K = [(x, z, y-front(X, x, z)) for x, z, y in K]; K += [(0, float(fz(v)), 0) for v in (130, 200, 260, 330, 380, 430, 470, 512, 546, 586, 603, 624, 650, 690, 722, 745)]; K += [(x, float(fz(v)), 0) for x in (48, 60) for v in (150, 300, 450, 600, 740)]
    print('奥行きのずれ(u)', [round(float(k[2]), 1) for k in K[:27]]); K = A([k for k in K if np.isfinite(k[2])]); M = K[K[:, 0] > 0]*[-1, 1, 1]; K = np.r_[K, M]; f = RBF(K[:, :2], K[:, 2], kernel='thin_plate_spline', smoothing=1.5)
    d = np.clip(f(np.stack([X[:, 0], np.clip(X[:, 2], 742, 885)], 1)), -8, 24); w = (1-ss(X[:, 1], -52, -20))*ss(X[:, 2], 738, 750)*(1-ss(X[:, 2], 868, 890)); X[:, 1] += d*w
    v = 428-(X[:, 2]-814)/Q; e = np.interp(v, EDGE[:, 0], EDGE[:, 1]); a = np.abs(X[:, 0]); lo = ss(v, 560, 640); w = (1-lo)*(1-ss(X[:, 1], -50, -42))+lo*(1-ss(X[:, 1], -34, -20)); w *= ss(v, 440, 520)*(1-ss(v, 742, 760)); b = e*.72; o = a > b; t = np.where(o, b+(e-b)*np.tanh((a-b)/(e-b+1e-6)), a); X[:, 0] += np.sign(X[:, 0])*(t-a)*w; return X


def head():''')
r("np.ones((13, 13) if k == 'f' else (17, 17)))).astype(bool); bad[:, :x0]","np.ones((13, 13) if k == 'f' else (17, 17)))).astype(bool); bad[:, :x0]") if 0 else None
i=s.index("np.ones((13, 13)"); s=s[:i]+"np.ones((27, 27)"+s[i+16:]
r("((143, 172), (482, 511))","((160, 200), (454, 494))")
open(p,'w').write(s)
