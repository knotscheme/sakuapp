"""前髪の毛先：正面の設計図（art/raw/yoko_head.jpg の px）から、房ごとに 根元の幅・向き・毛先 を写し取った表と、それを細い毛で描く所。
v=243 までは絵の形をそのまま使い、眉に重なる 243 から下を、この表で描く（眉の黒を髪と取り違えないため）"""
import numpy as np, cv2
V0, K, U0, U1, V1 = 241., 14, 105., 250., 266.
# (根元の左, 根元の右, 根元での傾き px/px, [毛先(u, v) …])
FUSA = [(100, 119, -.30, [(108, 266), (113, 265), (117.5, 263.5)]), (117, 129.3, -.28, [(119.5, 262), (122.5, 261), (124.6, 260), (127.5, 255.5)]),
        (134, 138.4, .02, [(136, 254.5), (138.1, 258)]), (149.8, 151.4, .22, [(153.3, 251)]),
        (155.3, 163.2, .22, [(158, 254.5), (160.5, 256), (163.6, 255.6)]), (163.6, 165.2, .25, [(167.9, 256.2)]),
        (167.4, 180.2, .24, [(171.8, 254.5), (174.4, 256.3), (177.8, 257)]), (178.6, 181, .2, [(182.2, 256.6)]),
        (183.6, 194.3, .26, [(189.4, 254.5), (192.2, 256), (195.7, 255.3)]), (192.3, 194.9, .1, [(197.4, 254.3)]), (197.4, 200, .1, [(199.3, 252), (201.4, 255.8)]),
        (211.4, 213.4, .5, [(218.6, 252.5)]), (214.3, 217, .48, [(221.8, 255.8)]), (216.5, 224.6, .42, [(224, 254), (227.3, 257.3), (229, 258)]),
        (226.4, 237, .32, [(232, 255.2), (234.5, 259), (236.6, 262.5)]), (236, 252, .15, [(239, 264), (243, 265), (248, 266)])]


def cover(im):
    """正面の絵の髪の濃さ（明るくて赤みのある所だけが肌）"""
    st = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1)); return 1-st(im.max(-1), 96, 146)*st(im[..., 2]-im[..., 0], 8, 24)


def layer(HEAD, seed=5, vj=243.):
    """→ (濃さ, 明るさのむら)。絵の K 倍、左上が (U0, V0-3)。根元は、絵の vj の高さで髪が見えている所からそのまま続ける"""
    from scipy.ndimage import map_coordinates as mc
    r = np.random.default_rng(seed); h, w = int((V1-V0+3)*K), int((U1-U0)*K); al, sh = np.zeros((h, w), np.float32), np.zeros((h, w), np.float32); t = np.linspace(0, 1, 40); us = np.arange(U0, U1, .05); row = lambda v: cover(np.stack([mc(HEAD[..., c].astype(float), [np.full(len(us), v), us], order=3) for c in range(3)], 1)); on = row(vj) > .5
    F_ = [(f[0], f[1], f[2], np.array(f[3])) for f in FUSA]; mid = np.array([(f[0]+f[1])/2 for f in F_]); sl_ = np.array([f[2] for f in F_]); tips = [(tu, tv, (f[0]+f[1])/2, f[2]) for f in F_ for tu, tv in f[3]]; tp = np.array([(a, b) for a, b, *_ in tips]); base = np.array([a-s_*(b-vj)*.8 for a, b, m, s_ in tips])
    e = np.diff(np.r_[0, on.astype(int), 0]); A_, B_ = us[np.flatnonzero(e == 1)], us[np.minimum(np.flatnonzero(e == -1), len(us)-1)]
    for a, b in zip(A_, B_):
        if b-a < .3: continue
        g = np.flatnonzero((base > a-1) & (base < b+1)); g = g if len(g) else [np.abs(base-(a+b)/2).argmin()]; c = np.clip(base[g], a, b); hw = max((b-a)/len(g)/2, .4)
        for x in r.permutation(np.linspace(a+.12, b-.12, max(6, int((b-a)*8)))):
            j = np.abs(c-x-r.normal(0, .3)).argmin(); tu, tv = tp[g[j]]; sl = np.interp(x, mid, sl_); q = (x-c[j])/hw; L = (tv-vj)*(1-.2*min(abs(q), 1.6)**1.4)*r.uniform(.9, 1.03); u1 = tu+q*.3+r.normal(0, .2)-(1-L/(tv-vj))*(tu-x)*.45
            P1 = np.array([x+sl*L*.45, vj+L*.45]); q_ = ((1-t)**2)[:, None]*[x, vj]+(2*t*(1-t))[:, None]*P1+(t**2)[:, None]*[u1, vj+L]; q_ = np.r_[[[x-sl*1.2, vj-1.2]], q_]; pt = np.round(np.c_[q_[:, 0]-U0, q_[:, 1]-V0+3]*K*8).astype(np.int32); g_ = float(r.normal(0, .1)-.08*abs(q))
            for i0, i1, m in ((0, 24, 4), (24, 34, 3), (34, 40, 2)): cv2.polylines(sh, [pt[i0:i1+1]], 0, g_, m, cv2.LINE_AA, 3); cv2.polylines(al, [pt[i0:i1+1]], 0, 1., m, cv2.LINE_AA, 3)
    return cv2.GaussianBlur(al, (0, 0), .8), cv2.GaussianBlur(sh, (0, 0), 1.2)
