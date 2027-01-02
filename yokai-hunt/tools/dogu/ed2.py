import os
p='tools/kaihatsu_head.py'; s=open(p).read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a[:50]); s=s.replace(a,b)
i=s.index("def front(X, x, z):"); j=s.index("def deep(X):")
s=s[:i]+'''def front(X, T, x, z):
    """正面から見た、その場所の一番手前の面の y（面に真っすぐ当てて測る）"""
    a, b, c = [X[T[:, i]] for i in range(3)]; d = (b[:, 0]-a[:, 0])*(c[:, 2]-a[:, 2])-(c[:, 0]-a[:, 0])*(b[:, 2]-a[:, 2]); d = np.where(np.abs(d) < 1e-6, 1e-6, d); u = ((x-a[:, 0])*(c[:, 2]-a[:, 2])-(c[:, 0]-a[:, 0])*(z-a[:, 2]))/d; v = ((b[:, 0]-a[:, 0])*(z-a[:, 2])-(x-a[:, 0])*(b[:, 2]-a[:, 2]))/d
    m = (u >= -1e-6) & (v >= -1e-6) & (u+v <= 1+1e-6); return float((a[:, 1]+u*(b[:, 1]-a[:, 1])+v*(c[:, 1]-a[:, 1]))[m].min()) if m.any() else np.nan


def tris(X): F = B.load()[1]; F = F[(X[F][:, :, 2].min(1) > 735) & (np.abs(X[F][:, :, 0]).max(1) < 80)]; return np.r_[F[:, [0, 1, 2]], F[:, [0, 2, 3]]]


'''+s[j:]
i=s.index("    X = X.copy(); K = [(d[0]*Q"); j=s.index("    v = 428-(X[:, 2]-814)/Q; e = np.interp(v, EDGE")
s=s[:i]+'''    X = X.copy(); T = tris(X); G = [(d[0]*Q, float(fz(d[1])), float(fy(d[2]))) for d in DEEP]
    for it in range(3):      # 一度では合いきらないので、当てては寄せる
        K = [(x, z, y-(front(X, T, x, z)+front(X, T, -x, z))/2) for x, z, y in G]; print('奥行きのずれ(u)', [round(k[2], 1) for k in K]); K += [(0, float(fz(v)), 0) for v in (130, 200, 260, 330, 380, 430, 470, 512, 546, 586, 603, 624, 650, 690, 722, 745)]; K += [(x, float(fz(v)), 0) for x in (48, 60) for v in (150, 300, 450, 600, 740)]
        K = A([k for k in K if np.isfinite(k[2])]); K = np.r_[K, K[K[:, 0] > 0]*[-1, 1, 1]]; f = RBF(K[:, :2], K[:, 2], kernel='linear', smoothing=.4)
        d = np.clip(f(np.stack([X[:, 0], np.clip(X[:, 2], 742, 885)], 1)), -6, 24); w = (1-ss(X[:, 1], -52, -20))*ss(X[:, 2], 738, 750)*(1-ss(X[:, 2], 868, 890)); X[:, 1] += d*w
'''+s[j:]
# 目の玉：目頭・まぶた・目尻に沿わせる
i=s.index("        cx, cz = float(fx(px)), float(fz(430));"); j=s.index("        P[..., 1] += .10*np.clip"); 
s=s[:i]+'''        cx, cz = float(fx(px)), float(fz(430)); g = np.sign(cx); a, b = np.meshgrid(np.linspace(-1, 1, 11), np.linspace(-1, 1, 7)); q = [front(X, T, cx+g*e, cz) for e in (-10.8, 10.8)]; l = np.mean([front(X, T, cx, cz+e) for e in (4.2, -4.2)]); t = (a*g+1)/2; m = (q[0]+q[1])/2-l; P = np.stack([cx+a*11.4, q[0]*(1-t)+q[1]*t-(m-.9)*(1-a*a)+.9*a*a+1.2*b*b, cz+b*5.2], 2)
'''+s[j:]
j=s.index("        P[..., 1] += .10*np.clip"); k=s.index("i = np.arange(66).reshape(6, 11);"); s=s[:j]+"        "+s[k:]
r("    o = []\n    for px in (238., 416.):","    o = []; T = tris(X)\n    for px in (238., 416.):")
# 髪：正面を向く所は正面の絵。細い前髪も拾う
r("f = 1-ss(a, 44, 58);","f = 1-ss(a, 56, 68);"); r("f*(1-ss(a, 47, 57))","f*(1-ss(a, 57, 68))"); r("ss(a, 34, 44))","ss(a, 48, 58))")
r("m = ndi.binary_fill_holes(m) if k != 'f' else m;","m = ndi.binary_fill_holes(m) if k != 'f' else m; z_ = np.zeros_like(lum[:, x0:x1], bool); z_[190:330, 180:500] = 1; m = m | (z_ & (lum[:, x0:x1] < 128)) if k == 'f' else m;")
r("cv2.morphologyEx(m.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((7, 7)))","cv2.morphologyEx(m.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((3, 3) if k == 'f' else (7, 7)))")
r("            if k == 's': bg[330:480","            if k == 'f': hair[180:335, 135:515] |= L[180:335, 135:515] < 150\n            if k == 's': bg[330:480")
open(p,'w').write(s)
q=os.environ['S']+'/kh5.py'; s=open(q).read(); r("|(a[:,2]>835))","|(a[:,2]>835))*(a[:,2]>778)"); open(q,'w').write(s)
