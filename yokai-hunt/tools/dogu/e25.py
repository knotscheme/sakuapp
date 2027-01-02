p='tools/nanashi_shape.py'; s=open(p).read()
def r(a,b,c=1):
    global s
    assert s.count(a)==c,(a,s.count(a)); s=s.replace(a,b)
r("def build_hair():\n","""def hairline(k):
    \"\"\"生え際の高さ（頭のてっぺんからの角度）。k: 正面0 → 後ろπ。真っすぐな縁にせず、細かく揺らす\"\"\"
    k = np.asarray(k, float); return np.interp(k, [0, .35, .7, 1.0, 1.2, 1.45, 1.62, 1.8, 2.1, 3.2], [1.0, 1.03, 1.18, 1.40, 1.56, 1.62, 1.50, 1.80, 2.02, 2.20])+.022*np.sin(k*23)+.014*np.sin(k*51+1)
def hair_depth(P):
    \"\"\"生え際からの深さ（正: 髪の中、負: 肌の側）\"\"\"
    d = (P-A([0, -15, 838.]))/A([49., 61.5, 65.5]); d = d/np.linalg.norm(d, axis=1, keepdims=True); return hairline(np.abs(np.arctan2(d[:, 0], -d[:, 1])))-np.arccos(np.clip(d[:, 2], -1, 1))
def side_x(y, z, off=1.):
    \"\"\"頭の横で、肌のいちばん外の x\"\"\"
    x = np.arange(62, 12, -.5); d = _sd.at(np.c_[x, np.full(len(x), y), np.full(len(x), z)]); i = np.flatnonzero(d < off); return x[i[0]] if len(i) else 12.


def build_hair():
""")
i=s.index("    hairline = lambda k:"); j=s.index("\n",i); s=s[:i]+s[j+1:]
# 地の髪は生え際より奥で止め、縁を毛束と肌の濃淡で隠す
r("np.linspace(0, hairline(k), 13)]","np.linspace(0, hairline(k)-.10, 13)]")
r("V = push(V, 2., 6); put('hair_cap'","e = np.tile(np.linspace(0, 1, 13), 41); D_ = _sd.at(V); sink = np.clip((e-.80)/.20, 0, 1)*np.clip(D_-.4, 0, 9); V = V-_sd.grad(V, 4.)*sink[:, None]; V = push(V, .5, 6); put('hair_cap'")
r("    for _ in range(16):      # はね毛","""        # もみあげ：耳の前の肌から生え、顎へ向かって細くなる
        def onskin(pts, lift):
            Q, px = [], None
            for n_, (y, z) in enumerate(pts): x = side_x(y, z, .8)+lift*min(1, n_/2); x = x if px is None else max(x, px-3.2); px = x; Q.append((sg*x, y, z))
            return Q
        for lay, nb, w in ((0, 7, 4.2), (1, 8, 2.6), (2, 8, 1.1)):
            for i in range(nb):
                t = (i+rg.uniform(.2, .8))/nb; y0 = -52+27*t; z0 = 868-6*t+rg.uniform(-3, 3); zb = (800-10*np.sin(t*np.pi)+16*(1-t))+rg.uniform(-5, 7)-(8 if lay == 2 else 0); y1 = -39+11*t+rg.uniform(-2, 2); f = np.array([0, .22, .5, .78, 1.])
                lock(onskin([(y0+(y1-y0)*a**.8+1.5*np.sin(a*3), z0+(zb-z0)*a) for a in f], .5+.9*lay), w*rg.uniform(.85, 1.15), .28, None, 'head', 9, .5, True, wave=.8, tip=.02, root=.25)
        # 耳の後ろから首すじへ落ちる毛
        for lay, nb, w in ((0, 6, 4.6), (1, 7, 2.6), (2, 7, 1.1)):
            for i in range(nb):
                t = (i+rg.uniform(.2, .8))/nb; y0 = 2+24*t; z0 = 852-rg.uniform(0, 6); zb = 776-10*np.sin(t*3)+rg.uniform(-7, 8); y1 = 1+20*t+rg.uniform(-3, 3); f = np.array([0, .25, .5, .78, 1.])
                Q = onskin([(y0+(y1-y0)*a, z0+(zb-z0)*a) for a in f], 1.2+1.1*lay); Q[-1] = (Q[-1][0]+sg*rg.uniform(0, 4), Q[-1][1]+rg.uniform(-3, 5), Q[-1][2]); lock(Q, w*rg.uniform(.85, 1.15), .3, None, 'head', 9, .55, True, wave=1., tip=.02, root=.3)
        for i in range(34):      # 生え際の産毛。太さも向きも揃えない
            b = sg*rg.uniform(.05, 1.35); q = hairline(abs(b))+rg.uniform(-.05, .035); p0 = shell_(b, q, 1.); p1 = shell_(b*(1.02+.10*rg.random()), q-rg.uniform(.10, .22), 1.); g = push(np.stack([p0, (p0+p1)/2, p1]), .5, 8); d = _sd.at(g); g = g-_sd.grad(g, 4.)*np.clip(d-A([.3, .9, 1.6]), 0, 9)[:, None]; lock(g, rg.uniform(.35, .75), .4, None, 'head', 4, .5, True, tip=.3, root=.05)
    for _ in range(16):      # はね毛""")
open(p,'w').write(s)
p='tools/nanashi_make.py'; s=open(p).read()
r("    k = np.clip((Z-868)/10, 0, 1); c = c*(1-.85*k[:, None])+A([34, 35, 37.])*.85*k[:, None]; return","""    # 生え際：毛の根元の濃淡が、肌へ向かって消えていく
    hd = M.hair_depth(pos); st = .5+.5*np.sin(Y*2.3+X*2.9+3*np.sin(Z*.21)); st2 = .5+.5*np.sin(X*5.1-Y*4.3+Z*.35); k = np.clip((hd+.05+.05*st)/.13, 0, 1)**1.2*(.80+.20*st2)*(Z > 770)
    sb_ = np.clip((Y+54)/8, 0, 1)*np.clip((-23-Y)/4, 0, 1)*np.clip((Z-797)/26, 0, 1)*np.clip((872-Z)/4, 0, 1)*(X > 20); k = np.maximum(k, sb_*(.50+.35*st*st2))
    c = c*(1-.88*k[:, None])+A([31, 32, 34.])*.88*k[:, None]; return""")
open(p,'w').write(s)
