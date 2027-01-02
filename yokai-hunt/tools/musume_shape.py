"""花の着物の女の子（七つくらい、120cm）。寸法はすべて設定画 art/raw/musume_sheet.jpg（全身）と musume_naname.jpg（頭）から。
単位：全身の絵の 1px = 1.5。x=本人の左, y=奥, z=上"""
import numpy as np
from scipy.interpolate import PchipInterpolator as PC
from scipy.ndimage import gaussian_filter1d as g1, gaussian_filter as gf
A = np.array; K = 1.5; CX, SX, BX, GY = 260., 676., 1081., 727.; Q = .67; HX, HS, HB = 190., 694., 1160.
Z = lambda v: (GY-A(v, float))*K; X = lambda u: (A(u, float)-CX)*K; Y = lambda u: (A(u, float)-SX)*K      # 全身の絵の px → 体
HZ = lambda v: 1027.5-(A(v, float)-172)*Q; HY = lambda u: (A(u, float)-HS)*Q-85      # 頭の絵の px → 体
ss = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((A(x, float)-a)/(b-a), 0, 1)); nz = lambda v: v/(np.linalg.norm(v, axis=-1, keepdims=True)+1e-9)
OUT = []


def tab(v, T): T = A(T, float); return [PC(T[:, 0], T[:, i])(np.clip(v, T[0, 0], T[-1, 0])) for i in range(1, T.shape[1])]


def grid(P, close=False, flip=False, keep=None):
    """P[i, j] の網。u は i, v は j"""
    n, m = P.shape[:2]; i, j = np.meshgrid(np.arange(n-1), np.arange(m-1), indexing='ij'); k = i*m+j
    if keep is not None: k = k[keep]
    k = k.ravel(); F = np.r_[np.stack([k, k+m, k+m+1], 1), np.stack([k, k+m+1, k+1], 1)]; U = np.stack(np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m), indexing='ij'), -1).reshape(-1, 2)
    return P.reshape(-1, 3), (F[:, ::-1] if flip else F), U


def outward(V, F, c=None):
    """面の向きを、中心 c（または体の軸）から外へそろえる"""
    n = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]); m = V[F].mean(1); c = np.c_[m[:, 0]*0, m[:, 1]*0, m[:, 2]] if c is None else (np.broadcast_to(A(c, float), m.shape) if A(c).ndim == 1 else c); return F if (n*(m-c)).sum() > 0 else F[:, ::-1]


def put(name, V, F, U, wh, mat='cloth', bone=None, tex='body', mir=False, **o):
    OUT.append(dict(name=name, V=A(V, float), F=A(F, int), U=A(U, float), wh=wh, mat=mat, bone=bone or name, tex=tex, **o))
    if mir: V = A(V, float)*[-1, 1, 1]; n = name[:-1]+'R'; OUT.append(dict(name=n, V=V, F=A(F, int)[:, ::-1], U=A(U, float), wh=wh, mat=mat, bone=(bone[:-1]+'R' if bone and bone[-1] == 'L' else bone) or n, tex=tex, **o))


def ring(a, w, c, d, e):
    """a: 0=正面, 90°=本人の左。横の半幅 w、前後の中心 c と半幅 d、角ばり e"""
    s, k = np.sin(a), np.cos(a); return np.stack([w*np.sign(s)*np.abs(s)**(2/e), c-d*np.sign(k)*np.abs(k)**(2/e)], -1)


def tube(P, r, n=8, cap=True):
    P = A(P, float); r = np.broadcast_to(A(r, float), len(P)); T = nz(np.gradient(P, axis=0)); a = nz(np.cross(T[0], [.13, .21, 1.])); o = []
    for p, t, q in zip(P, T, r): a = nz(a-t*(a@t)); b = np.cross(t, a); g = np.linspace(0, 2*np.pi, n+1); o.append(p+q*(np.cos(g)[:, None]*a+np.sin(g)[:, None]*b))
    o = [o[0]*0+P[0]]*cap+o+[o[-1]*0+P[-1]]*cap; V, F, U = grid(A(o)); m = np.repeat(np.r_[P[:1]][:len(P[:1])*cap].tolist()+P.tolist()+(P[-1:].tolist() if cap else []), n+1, 0); f = V[F].mean(1); c = m[F].mean(1); nn = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]); return V, (F if (nn*(f-c)).sum() > 0 else F[:, ::-1]), U


def spline(P, n):
    from scipy.interpolate import CubicSpline as CS
    P = A(P, float); t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; return CS(t, P)(np.linspace(0, t[-1], n))


# ── 頭：高さごとの断面。正面の輪郭・横顔・斜めの輪郭が、絵と同じになるように ──
#   絵の高さ, 顔の半幅px, 横顔の線px（鼻・口の出っ張りを除いた面）, 後ろpx, 角ばり
FT = [(196, 30, 770, 868, 2.), (206, 52, 744, 900, 2.), (222, 72, 724, 924, 2.05), (250, 85, 709, 938, 2.1), (280, 88, 704, 940, 2.15), (310, 88.5, 704.5, 936, 2.2), (330, 89, 708, 930, 2.25), (345, 89, 709.5, 922, 2.3), (360, 89, 709, 914, 2.35), (380, 87.5, 708, 904, 2.35), (400, 84, 707.5, 894, 2.35), (415, 78, 711.5, 886, 2.3), (428, 70, 715, 880, 2.25), (438, 62.5, 718, 877, 2.2), (446, 54, 721, 874, 2.15), (452, 47, 725.5, 872, 2.1), (456.5, 41, 731, 871, 2.05), (459.3, 36.5, 740, 870, 2.), (460.6, 34.5, 752, 870, 2.), (462, 33.5, 764, 870, 2.), (466, 33.5, 774, 871, 2.), (474, 35, 779, 874, 2.), (490, 39, 778, 878, 2.), (508, 43, 772, 882, 2.)]
NOSE = [(332, 0), (342, 1.8), (350, 4.2), (358, 7.6), (366, 11.4), (373, 13.8), (379, 12.6), (384, 8.6), (388, 4.2), (392, 1.6), (398, 0)]      # 横顔での、鼻すじの高さ px


_v = np.linspace(190, 512, 323); FS_ = np.c_[_v, np.stack([g1(PC(A(FT)[:, 0], A(FT)[:, i])(np.clip(_v, 196, 508)), 3.5) for i in range(1, 5)], 1)]


def head_pt(a, v):
    """a: 正面 0 からの角度, v: 絵の高さ → 点"""
    w, f, b, e = [np.interp(v, _v, FS_[:, i]) for i in range(1, 5)]; w = w*Q; f, b = HY(f), HY(b); c = (f*.56+b*.44); s, k = np.sin(a), np.cos(a); d = np.where(k > 0, c-f, b-c)
    e = e+.0; x = w*np.sign(s)*np.abs(s)**(2/e); y = c-d*np.sign(k)*np.abs(k)**(2/e); z = HZ(v); y = y+0*x; ax = np.abs(x); fr = (k > 0)
    g = lambda u, t, su, sv: np.exp(-(((ax-u*Q)/(su*Q))**2+((v-t)/sv)**2))
    n = tab(v, NOSE)[0]*Q; y = y-fr*n*np.exp(-(ax/((9.+4*ss(v, 352, 374))*Q))**2.2)      # 鼻すじ
    y = y-fr*(g(15.5, 378, 7., 7.2)*4.6*Q+g(0, 375, 11, 8)*1.5*Q)      # 小鼻と、鼻の頭
    y = y+fr*(g(0, 387.5, 16, 3.5)*2.5*Q)      # 鼻の下のくぼみ
    y = y-fr*(g(50, 364, 27, 19)*5.5*Q-g(38, 396, 9, 16)*1.2*Q)      # 笑った頬のふくらみと、その下の溝
    y = y+fr*(g(47, 341, 22, 9)*3.*Q-g(47, 330, 24, 8)*1.6*Q)      # まぶたの下のくぼみ
    arch = lambda u: 26*np.clip(1-(ax/(38.*Q))**2, 0, 1)      # 開いた口：上は浅い弧、下は深い弧
    up, lo = 404-1.5*np.clip(1-(ax/(12*Q))**2, 0, 1), 403+arch(0); inn = ss(v, up-.8, up+1.6)*(1-ss(v, lo-1.6, lo+.8))*(ax < 38*Q); y = y+fr*inn*(3.6*Q+1.8*Q*np.clip((v-415)/10, 0, 1))
    y = y-fr*(np.exp(-((v-(up-3.4))/2.8)**2)+1.25*np.exp(-((v-(lo+3.6))/3.8)**2))*np.clip(1-(ax/(37*Q))**2, 0, 1)*2.6*Q      # 唇
    y = y-fr*g(0, 446, 17, 7)*2.*Q; return np.stack([x, y, np.broadcast_to(z, x.shape)], -1)


def head():
    a = np.r_[np.linspace(-np.pi, -1.75, 5)[:-1], np.linspace(-1.75, -.62, 11)[:-1], np.linspace(-.62, .62, 37), np.linspace(.62, 1.75, 11)[1:], np.linspace(1.75, np.pi, 5)[1:]]
    v = np.r_[np.linspace(236, 320, 7)[:-1], np.linspace(320, 398, 24)[:-1], np.linspace(398, 434, 20)[:-1], np.linspace(434, 508, 16)]; AA, VV = np.meshgrid(a, v, indexing='ij'); P = head_pt(AA, VV); P[-1] = P[0]; V, F, U = grid(P); put('Head', V, outward(V, F, [0, 0, 920]), U, (900, 900), 'skin', 'Head', av=np.stack([AA, VV], -1).reshape(-1, 2))
    # 耳：髪の間からのぞく下の方だけが見える
    t, s = np.meshgrid(np.linspace(0, 2*np.pi, 17), np.linspace(0, 1, 7), indexing='ij'); r = np.sin(s*np.pi/2); q = 1-.35*np.exp(-((r-.55)/.18)**2); P = np.stack([59+6.5*np.cos(s*np.pi/2)*q+2.5*np.cos(t)*r*0, 21+13*np.cos(t)*r+.0*s, 896+22*np.sin(t)*r*(1-.12*np.cos(t))], -1); P[..., 0] += .16*(P[..., 1]-12)*(P[..., 1] > 12)
    V, F, U = grid(P); put('EarL', V, outward(V, F, [40, 21, 896]), U, (80, 60), 'skin', 'Head', mir=True)


# ── 髪 ──
HT = [(171.5, 6, 832, 846), (173.5, 20, 812, 866), (177, 33, 797, 881), (184, 50, 768, 899), (194, 68, 744, 915), (206, 82, 725, 928), (220, 93, 712, 938), (240, 103, 702, 948), (262, 112, 696.5, 955), (284, 117, 694, 958), (300, 119.5, 694.5, 959), (340, 123, 696, 960), (380, 126, 700, 962), (420, 129, 705, 965), (460, 134, 710, 971), (500, 139, 712, 978), (540, 140, 714, 981), (580, 134, 716, 976), (604, 122, 718, 966)]
EDGE = [(284, 82, 742), (300, 85, 752), (312, 89, 761), (325, 92, 768), (340, 95, 772), (380, 97, 781), (415, 97, 787), (440, 95, 787), (460, 90, 778), (480, 82, 766), (500, 74, 756), (530, 74, 748), (560, 80, 744), (590, 88, 742), (604, 92, 742)]      # 顔のわきの髪の、前の縁（正面の絵の横 px, 横の絵の px）
SHOULDER = 1.85      # この角度より後ろの髪は背中へ、前の髪は胸へ落ちる
NA, NE = 73, 0


def hair_grid():
    """列は後ろ中央から前中央まで（本人の左半分）。行は絵の高さ"""
    v = np.r_[A([171.5, 173, 176, 181]), np.linspace(188, 300, 15), np.linspace(310, 604, 34)]; b = np.linspace(0, 1, 34)      # b: 後ろ 0 → 顔のわき 1
    w, f, bk = tab(v, HT); eu, es = tab(v, EDGE); c = 826.; P = np.zeros((len(v), 34+13, 3))
    for i, vv in enumerate(v):
        d_b, d_f, W = bk[i]-c, c-f[i], w[i]; ang = np.linspace(np.pi, 0, 400); s, k = np.sin(ang), np.cos(ang); e = 2.15; x = W*np.abs(s)**(2/e); u = c-np.where(k > 0, d_f, d_b)*np.sign(k)*np.abs(k)**(2/e)
        if vv > 170:      # 縁の点の所で打ち切る
            j = np.argmin((x-min(eu[i], W*.985))**2+(u-es[i])**2+(k < 0)*0+1e5*((ang > 2.4))); lim = j if vv >= 284 else np.argmin(np.abs(ang-np.interp(vv, [171, 284], [1.12, ang[np.argmin((np.interp(284, v, w)*np.abs(s)**(2/e)-82)**2+(c-(c-np.interp(284, v, f))*np.abs(k)**(2/e)-742)**2+1e5*(ang > 1.5))]])))
        cu = np.stack([x[:lim+1], u[:lim+1]], 1)
        if vv >= 284: t = ss(np.linspace(0, 1, lim+1), .62, 1)[:, None]; cu = cu+(A([eu[i], es[i]])-cu[-1])*t
        L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(cu, axis=0), axis=1))]; q = b*L[-1]; P[i, :34, 0] = np.interp(q, L, cu[:, 0])*Q; P[i, :34, 1] = HY(np.interp(q, L, cu[:, 1]))
        if vv <= 305: g = np.stack([x[lim:], u[lim:]], 1); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(g, axis=0), axis=1))]; q = np.linspace(0, L[-1], 14); P[i, 33:, 0] = np.interp(q, L, g[:, 0])*Q; P[i, 33:, 1] = HY(np.interp(q, L, g[:, 1]))
        else: P[i, 34:] = P[i, 33]
        P[i, :, 2] = HZ(vv)
    r = np.flatnonzero(v > 305)[0]; Q1 = gf(P[:r, :, :2], (1.5, .8, 0)); Q2 = gf(P[:, :34, :2], (1.5, .8, 0)); P[r:, :34, :2] = Q2[r:]; j = r; P[:r, :, :2] = Q1; h_ = ss(np.arange(r), r-5, r)[:, None, None]; P[:r, :34, :2] = Q1[:, :34]*(1-h_)+Q2[:r]*h_; P[:, 0, 0] = 0; P[:, -1, 0] = 0; P[0] = [0, P[0, :, 1].mean(), P[0, :, 2].max()+.3]; return v, P


def tfront(x, z): w, c, d, e = tab(z, TT); return c-d*np.clip(1-(np.abs(x)/w).clip(0, .999)**e, 0, 1)**(1/e)
def tback(x, z): w, c, d, e = tab(z, TT); return c+d*np.clip(1-(np.abs(x)/w).clip(0, .999)**e, 0, 1)**(1/e)


def hair():
    v, P = hair_grid(); n = len(v); rng = np.random.default_rng(5); b = np.arange(47)/33.
    lock = np.interp(np.arange(47)*1., np.arange(47), sum(a*np.sin(np.arange(47)*f+p) for a, f, p in ((1., .9, 0), (.8, 1.7, 1.3), (.6, 2.9, 2.1))))      # 毛束のゆるい起伏
    N = nz(np.stack([P[..., 0], P[..., 1]-HY(826), P[..., 2]*0], -1)); P = P+N*(lock[None]*.9*ss(v, 215, 330)[:, None])[..., None]
    z = P[..., 2]; sh = np.interp(np.abs(P[..., 0]), [40, 60, 120, 140], [834, 824, 798, 780])      # 肩の線より下は、体の外へ
    under = z < sh+6; fr = np.arange(47)[None] >= 24; yf, yb = tfront(P[..., 0], np.minimum(z, 824))-7, tback(P[..., 0], np.minimum(z, 824))+8; k = ss(sh+6-z, 0, 26); P[..., 1] = np.where(fr, np.where(P[..., 1] > yf, P[..., 1]*(1-k)+yf*k, P[..., 1]), np.where(P[..., 1] < yb, P[..., 1]*(1-k)+yb*k, P[..., 1])); P[..., 1] = np.where(fr, gf(P[..., 1], (1.2, 0)), gf(P[..., 1], (1.2, 0)))
    keep = np.ones((n-1, 46), bool); keep[np.ix_(v[1:] > 305, np.arange(46) >= 33)] = 0; keep[:, 23] &= HZ(v[1:]) > 806      # 顔の窓、肩で前後に分かれる所
    keep &= ~((v[1:, None] > 586) & (np.arange(46)[None] >= 24)); tx = np.minimum(np.arange(47)/33, 1.42)
    for sg, nm in ((1, 'HairL'), (-1, 'HairR')):
        V, F, U = grid(P*[sg, 1, 1], keep=keep); F = outward(V, F, [0, 5, 930]); put(nm, V, F, U, (0, 0), 'hair', 'Hair', 'extra', av=np.stack([np.repeat(v[:, None], 47, 1), np.repeat(np.arange(47)[None], n, 0)], -1).reshape(-1, 2), side=sg)
    R = P[::2, :34:3].copy(); C_ = A([0, 8, 0]); R[..., :2] = C_[:2]+(R[..., :2]-C_[:2])*.965; k = (v[::2] > 290)      # 髪の裏側：首すじの向こうに、後ろの髪が見える
    for sg in (1, -1): V, F, U = grid(R[k]*[sg, 1, 1]); F = outward(V, F, [0, 5, 930])[:, ::-1]; put('HairIn'+('L' if sg > 0 else 'R'), V, F, U, (0, 0), 'hair', 'Hair', 'extra', av=np.stack([np.repeat(v[::2][k][:, None], 12, 1), np.repeat(np.arange(0, 34, 3)[None], k.sum(), 0)], -1).reshape(-1, 2), side=sg, inn=True)
    # 顔のわきと、前髪の裏を閉じる帯（髪の内側へ回り込む）
    i0 = np.flatnonzero(v >= 296)[0]; E = P[i0:, 33].copy(); k = v[i0:]; I1 = E+np.stack([-5-4*ss(k, 300, 340)*(1-ss(k, 430, 470)), 7+0*k, 0*k], 1); I2 = E+np.stack([-2-3*ss(k, 300, 340)*(1-ss(k, 430, 470)), 26+0*k, 0*k], 1); G = np.stack([E, (E+I1)/2+[-1, -1.5, 0], I1, I2], 0); m = k <= 586
    for sg in (1, -1): V, F, U = grid(G[:, m]*[sg, 1, 1]); n_ = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]); F = F if (n_*[-sg, -.4, 0]).sum() > 0 else F[:, ::-1]; put('Tuck'+('L' if sg > 0 else 'R'), V, F, U, (0, 0), 'hair', 'Hair', 'extra', av=np.stack([np.tile(k[m], 4), np.repeat([33., 34, 35, 38], m.sum())], 1), side=sg, tuck=True)


# ── 胴・帯・裾 ──   高さ（全身の絵の px）で書き、z の順へ直す
TT = sorted([(float(Z(v)), w*K, (float(Y(f))+float(Y(b)))/2, (float(Y(b))-float(Y(f)))/2, e) for v, w, f, b, e in ((386, 71, 606, 740, 2.5), (360, 70, 608, 737, 2.5), (285, 69, 611, 733, 2.5), (268, 70, 612, 733, 2.5), (250, 72, 614, 734, 2.5), (232, 75, 620, 734, 2.5), (216, 78, 631, 733, 2.5), (205, 80, 641, 730, 2.45), (197, 79, 649, 726, 2.4), (191, 70, 655, 722, 2.3), (185, 54, 660, 718, 2.2), (179, 40, 664, 714, 2.1), (174, 33, 667, 711, 2.), (169, 30, 669, 709, 2.))])
TS = sorted([(float(Z(v)), w*K, (float(Y(f))+float(Y(b)))/2, (float(Y(b))-float(Y(f)))/2, e) for v, w, f, b, e in ((668, 86.5, 601.5, 746.5, 2.9), (640, 86, 602, 746, 2.9), (580, 84.5, 604, 744, 2.8), (520, 83, 605, 742, 2.7), (460, 81.5, 606, 741, 2.6), (420, 79, 607, 740, 2.5), (392, 74.5, 607, 740, 2.5), (380, 71, 608, 739, 2.5))])


def body(T, z, n, fold=None):
    a = np.linspace(-np.pi, np.pi, n); w, c, d, e = tab(z, T); P = np.stack([np.c_[ring(a, w[i], c[i], d[i], e[i]), np.full(n, z[i])] for i in range(len(z))], 1)
    if fold is not None: N = nz(P*[1, 1, 0]-[0, c.mean(), 0]); P = P+N*fold(a[:, None], z[None])[..., None]
    P[-1] = P[0]; return P


def clothes():
    z = np.r_[np.linspace(Z(386), Z(200), 18), np.linspace(Z(197), Z(170), 8)]; f = lambda a, z: 1.8*ss(z, 700, 560)*np.sin(a*7)+1.6*np.exp(-((np.abs(np.sin(a))-.8)/.16)**2)*ss(z, 690, 720)*(1-ss(z, 780, 800))*np.sin(z*.09+np.abs(a)*7)
    P = body(TT, z, 57, f); V, F, U = grid(P); put('Torso', V, outward(V, F), U, (760, 420), 'cloth', 'Torso')
    z = np.r_[np.linspace(Z(667), Z(385), 24)]; f = lambda a, z: (1.6+1.8*ss(z, 300, 90))*np.sin(a*5+.6*np.sin(a*2))*ss(z, 520, 420)+3.2*ss(z, 500, 470)*(ss(-a, .72, .74)-ss(-a, .74, 1.5))
    P = body(TS, z, 73, f); dip = 12*np.abs(np.cos(np.linspace(-np.pi, np.pi, 73)))**1.4; P[..., 2] -= (dip[:, None]*ss(z, 300, 100)[None]*ss(np.cos(np.linspace(-np.pi, np.pi, 73)), -.0, .5)[:, None]+dip[:, None]*.8*ss(z, 300, 100)[None]*ss(-np.cos(np.linspace(-np.pi, np.pi, 73)), -.0, .5)[:, None])
    V, F, U = grid(P); put('Skirt', V, outward(V, F), U, (1000, 620), 'cloth', 'Skirt')
    R = P[:, 0]; c = A([0, float(P[:, 0, 1].mean()), 0]); L = np.stack([R, (R-c)*[.965, .965, 1]+c+[0, 0, 1], (R-c)*[.93, .93, 1]+c+[0, 0, 60], (R-c)*[.55, .55, 1]+c+[0, 0, 110], (R-c)*[.02, .02, 1]+c+[0, 0, 114]], 1); V, F, U = grid(L); put('SkirtIn', V, outward(V, F, [0, 0, 400]), U, (120, 40), 'lining', 'Skirt')
    # 帯：上下の縁に厚み
    q = A([[553, -2], [555, 5], [560, 6.5], [610, 7.5], [657, 6.5], [662, 5], [664, -2]], float); a = np.linspace(-np.pi, np.pi, 73); w, c, d, e = tab(np.clip(q[:, 0], 560, 660), TT); P = np.stack([np.c_[ring(a, w[i]+q[i, 1], c[i], d[i]+q[i, 1], e[i]), np.full(73, q[i, 0])] for i in range(7)], 1); P[-1] = P[0]; V, F, U = grid(P); put('Obi', V, outward(V, F), U, (760, 170), 'obi', 'Torso')
    t = np.linspace(0, 1, 9); a = np.linspace(-np.pi, np.pi, 73); P = []      # 帯揚げ：ふっくらした布。前の真ん中でねじれる
    for s in t: z_ = 662+30*s; w, c, d, e = [float(k) for k in tab(z_, TT)]; o = 1+8.5*np.sin(np.pi*s)**.6; tw = 2.2*np.sin(np.pi*s)*np.cos(a*0+s*5+a*9)*np.exp(-(a/.7)**2); r = ring(a, w+o, c, d+o, e); r[:, 1] -= tw; P.append(np.c_[r, np.full(73, z_)-3.*np.exp(-(a/.14)**2)*np.sin(np.pi*s)])
    P = np.stack(P, 1); P[-1] = P[0]; V, F, U = grid(P); put('Obiage', V, outward(V, F), U, (760, 60), 'obiage', 'Torso')
    a = np.linspace(-np.pi, np.pi, 65); w, c, d, e = [float(k) for k in tab(608., TT)]; r = ring(a, w+12, c, d+12, e); C = np.c_[r, np.full(65, 608.)]; P = np.stack([C+np.c_[nz(r-[0, c])*np.cos(g)*4.2, np.full(65, np.sin(g)*6)] for g in np.linspace(0, 2*np.pi, 8)], 1); V, F, U = grid(P); put('Himo', V, outward(V, F, np.repeat(C[:, None], 8, 1).reshape(-1, 3)[F].mean(1)), U, (760, 30), 'himo', 'Torso')


def on(q, o=4., s=-1):
    """全身の正面の絵の点 → 胴の前の面から o だけ浮いた点"""
    x, z = X(q[0]), Z(q[1]); zz = min(float(z), 838.); return [float(x), float(tfront(x, zz) if s < 0 else tback(x, zz))-o*(-s), float(z)]


def band(name, pts, w, mat, o=4., n=40, wh=(60, 400), th=3.):
    """体に沿う襟。pts: 中心線, w: 幅"""
    C = spline(pts, n); T = nz(np.gradient(C, axis=0)); ax = np.stack([C[:, 0]*0, C[:, 1]*0+4, C[:, 2]], 1); N = C-ax; N[:, 2] = 0; N = nz(N); N = nz(N-T*(N*T).sum(1, keepdims=True)); S = nz(np.cross(T, N)); w = np.broadcast_to(A(w, float), n) if np.ndim(w) == 0 else np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(w)), w)
    pr = A([[-.5, -th], [-.5, 0], [-.38, 1.4], [0, 1.9], [.38, 1.4], [.5, 0], [.5, -th]]); P = np.stack([C+S*(w*a)[:, None]+N*b for a, b in pr], 1); V, F, U = grid(P, flip=False); cc = np.repeat((C-N*3)[:, None], 7, 1).reshape(-1, 3)[F].mean(1); put(name, V, outward(V, F, cc), U, wh, mat, 'Torso')


def collars():
    nk = lambda s: [[s*27*0, 58, 838], [s*24, 50, 842], [s*42, 26, 838], [s*47, 2, 829]]
    # 白い半襟、右前の襟、その上に左の襟
    for s, nm in ((1, 'UchiL'), (-1, 'UchiR')): band(nm, [[0, 50, 846], [s*22, 43, 850], [s*35, 22, 846], [s*37, -2, 836]]+[on((CX+s*x, y), 3.4) for x, y in ((20, 180), (12, 190), (1, 199), (-8, 207))], 15, 'uchi', wh=(30, 300))
    L = [on((CX+x, y), o) for x, y, o in ((27, 176, 4), (20, 191, 5.5), (8, 210, 6.5), (-8, 234, 6.5), (-24, 262, 6), (-28, 272, 4))]; R = [on((CX+x, y), o) for x, y, o in ((-27, 176, 4), (-20, 191, 4.5), (-10, 206, 4.), (-3, 215, 3.), (1, 221, 2.))]
    band('EriR', nk(-1)+R, [18, 19, 20, 21, 21], 'eri', wh=(60, 420)); band('EriL', nk(1)+L, [18, 19, 20, 22, 22], 'eri', wh=(60, 460))


# ── 袖：高さごとの断面。正面の絵の外と内、横の絵の前と後ろ ──
SL = [(196, 176, 186, 664, 718), (201, 172, 187, 657, 722), (212, 168, 188, 653, 727), (230, 158, 188, 649, 730), (255, 145.5, 188, 644.5, 731), (280, 131, 188, 640, 730), (310, 112, 187, 635, 728), (335, 97, 186, 630, 728), (352, 87, 185, 627, 729), (362, 83, 184.5, 626, 731), (372, 97, 184, 627, 734), (384, 112, 184, 632, 738), (396, 126, 184, 652, 744), (408, 133, 184, 676, 749), (425, 141, 184, 686, 756), (450, 142.5, 184, 687, 763), (470, 141.5, 183, 687, 745), (485, 142.5, 181.5, 689, 728), (495, 146, 177, 693, 716), (501, 156, 168, 700, 707)]


def sleeves():
    v = np.r_[196, 198.5, np.linspace(201, 352, 13), np.linspace(358, 408, 11), np.linspace(415, 501, 10)]; o, i, f, b = tab(v, SL); a = np.linspace(-np.pi, np.pi, 33); P = []
    for k, vv in enumerate(v):
        x0, x1 = float(CX-o[k])*K, float(CX-i[k])*K; y0, y1 = float(Y(f[k])), float(Y(b[k])); e = 2.35; r = ring(a, (x0-x1)/2, (y0+y1)/2, (y1-y0)/2, e); r[:, 0] += (x0+x1)/2
        w = 2.6*ss(vv, 215, 250)*np.sin(a*5+vv*.018)*(1-ss(vv, 470, 495)); r += nz(r-r.mean(0))*w[:, None]; P.append(np.c_[r, np.full(33, float(Z(vv)))])
    P = np.stack(P, 1); P[-1] = P[0]; c = P.mean(0, keepdims=True).repeat(33, 0).reshape(-1, 3); V, F, U = grid(P); F = outward(V, F, c[F].mean(1)); top = P[:, 0].mean(0); put('SleeveL', V, F, U, (620, 560), 'cloth', 'SleeveL', mir=True, vv=np.repeat(v[None], 33, 0).ravel())


def bow():
    """帯の結び：両の羽根、その下の垂れ、真ん中の結び目"""
    y0 = float(tback(0, 610.))+4; bx = lambda u: (u-BX-2)*K      # 背中の絵の右 = 本人の右。左右対称に作る
    def leaf(name, S, th, seg=15, fold=0.):
        """S: [(横, 上の高さ, 下の高さ, 奥行き)] を外へ向かって並べた、ふくらんだ布の輪"""
        S = A(S, float); t = np.linspace(0, 1, 15); q = np.stack([PC(np.linspace(0, 1, len(S)), S[:, i])(t) for i in range(4)], 1); a = np.linspace(-np.pi, np.pi, seg*2+1); P = []
        for k, (x, u, d, y) in enumerate(q):
            h, m = (u-d)/2, (u+d)/2; T = np.interp(t[k], np.linspace(0, 1, len(th)), th); r = np.stack([np.full(len(a), x), y+T*np.cos(a)*(1+fold*np.cos(3*a)*t[k]), m+h*np.sin(a)], 1); r[:, 1] += fold*7*np.sin(np.sin(a)*4.2+t[k]*1.5)*np.sin(np.pi*min(t[k]*1.2, 1))*(np.cos(a) > 0); P.append(r)
        P.append(np.repeat(P[-1].mean(0, keepdims=True), len(a), 0)+[1.5, 0, 0]); P = np.stack(P, 0).transpose(1, 0, 2); V, F, U = grid(P); c = P.mean(0, keepdims=True).repeat(len(a), 0).reshape(-1, 3); put(name, V, outward(V, F, c[F].mean(1)), U, (240, 260), 'bow', 'Bow', mir=True)
    y = y0; leaf('TareL', [(12, 612, 585, y+14), (34, 622, 556, y+22), (60, 624, 540, y+26), (82, 614, 548, y+22), (104, 606, 570, y+16), (118, 600, 590, y+12)], [10, 15, 15, 12, 9, 5], fold=.12)
    leaf('HaneL', [(14, 672, 628, y+34), (30, 682, 618, y+42), (52, 697, 604, y+46), (78, 709, 596, y+42), (100, 712, 596, y+34), (112, 706, 604, y+28), (115, 690, 620, y+26)], [13, 22, 27, 26, 20, 12, 5], fold=.10)
    a = np.linspace(-np.pi, np.pi, 25); t = np.linspace(-1, 1, 11); P = np.stack([np.c_[ring(a, 28*(1-.10*(1-s*s)), y+38, 24, 2.8), np.full(25, 650+34*s)] for s in t], 1); P = np.concatenate([P[:, :1]*[0, 0, 1]+[0, y+38, 0], P, P[:, -1:]*[0, 0, 1]+[0, y+38, 0]], 1); V, F, U = grid(P); put('Knot', V, outward(V, F, [0, y+38, 650]), U, (150, 160), 'bow', 'Bow')


# ── 足もと ──
def feet():
    c = 57.; a = np.linspace(-np.pi, np.pi, 33); y0, y1 = float(Y(624)), float(Y(723)); m, h = (y0+y1)/2, (y1-y0)/2
    sole = lambda k: np.stack([c+34.5*k*np.sin(a)*(1+.10*np.cos(a)), m-h*k*np.sign(np.cos(a))*np.abs(np.cos(a))**.92], 1)
    P = np.stack([np.c_[sole(k), np.full(33, z)] for k, z in ((.02, 0), (.93, 0), (.985, 2), (1., 6), (1., 19), (.985, 22.5), (.95, 24), (.02, 24))], 1); V, F, U = grid(P); put('ZoriL', V, outward(V, F, [c, m, 12]), U, (260, 90), 'zori', 'FootL', mir=True)
    # 足袋：かかとからつま先へ、断面を並べる。上はすねへ
    S = [(36+30, 24, 10, 5), (62, 25, 20, 22), (52, 24, 26, 60), (38, 24, 27, 70), (16, 24, 27.5, 58), (-10, 24, 28.5, 47), (-36, 24, 29.5, 38), (-54, 24, 27, 31), (-66, 24, 21, 24), (-73, 24, 11, 14)]; P = []; b = np.linspace(0, 2*np.pi, 25)
    for y, z0, w, H in S: P.append(np.stack([c+(3 if y < -20 else 0)*(-1)+w*np.sin(b)*np.where(np.cos(b) < -.2, .92, 1), np.full(25, float(y)), z0+H*np.clip(.5-.62*np.cos(b), 0, 1)], 1))
    P = np.stack([P[0]*0+P[0].mean(0)]+P+[P[-1]*0+P[-1].mean(0)], 0); V, F, U = grid(P); put('TabiL', V, outward(V, F, [c, 0, 44]), U, (200, 240), 'tabi', 'FootL', mir=True)
    P = np.stack([np.c_[c+w*np.sin(b), y+d*np.cos(b), np.full(25, z)] for z, w, y, d in ((52, 24, 34, 27), (70, 23.5, 36, 25), (90, 25, 36, 25), (120, 28, 34, 28), (170, 32, 28, 32), (230, 34, 20, 34))], 1); V, F, U = grid(P); put('ShinL', V, outward(V, F, [c, 34, 100]), U, (160, 130), 'tabi', 'ShinL', mir=True)
    for i, s in enumerate((-1, 1)):      # 鼻緒
        q = spline([(c-3, -50, 60), (c-3+s*10, -36, 64), (c+s*25, -8, 58), (c+s*33, 16, 36), (c+s*33, 26, 23)], 13); V, F, U = tube(q, np.interp(np.linspace(0, 1, 13), [0, .3, 1], [5.5, 6.8, 5.5]), 8); put(f'Hanao{i}L', V, F, U, (40, 120), 'hanao', 'FootL', mir=True)
    V, F, U = tube([(c-3, -52, 24), (c-3, -52, 44), (c-3, -50, 61)], 4., 6); put('Mae1L', V, F, U, (20, 30), 'hanao', 'FootL', mir=True)


HANDP = (((104, 14, 770), (172, 8, 640), (229, -30, 512)), (247, -40, 455), .30)      # 肩・肘・手首, 手の中心, 傾き


def hands():
    import nhand
    nhand.SIZE['musume'] = .80; w, h, sl = HANDP
    for k, (V, F), _ in nhand.hands('musume', w, h, sl, 1.): u, F_, U = unwrap(V, F); put(k, V[u], F_, U, (300, 300), 'hand', k)


def unwrap(V, F):
    """手は二方向から見た絵で分けて貼る"""
    n = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]); c = V.mean(0); M = np.linalg.svd(V-c, full_matrices=False)[2]; q = (V-c) @ M.T; s = (n @ M[2]) > 0; lo, hi = q.min(0), q.max(0); idx = np.r_[F[s], F[~s]+len(V)]; u, inv = np.unique(idx, return_inverse=True); p = (q[u % len(V)][:, :2]-lo[:2])/(hi[:2]-lo[:2]); p[:, 1] = p[:, 1]*.48+np.where(u >= len(V), .52, 0.); return u % len(V), inv.reshape(-1, 3), p


# ── 飾り：絵から切り抜き、ふくらみを付けて置く ──
def relief(name, img, box, place, bone, puff, n=(26, 40)):
    """box: 絵の範囲 px。place(u, v, h) → 体の点（u, v は絵の px, h は浮き）"""
    x0, y0, x1, y1 = box; u, v = np.meshgrid(np.linspace(x0, x1, n[0]), np.linspace(y0, y1, n[1]), indexing='ij'); OUT.append(dict(name=name, grid=(u, v), img=img, box=box, place=place, puff=puff, bone=bone, tex='extra', mat='relief', wh=(int((x1-x0)*3), int((y1-y0)*3))))


def ornaments():
    def side0(u, v, h): y, z = HY(u), HZ(v); w, f, b = tab(v, HT); s = np.clip(1-(np.abs(np.where(u < 826, (826-u)/(826-f), (u-826)/(b-826))))**2.15, 0, 1)**(1/2.15); x = np.maximum(w*s*Q, 0); return np.stack([x+8+h, y, z], -1)
    c0 = side0(A([852.]), A([250.]), 0)[0]; cw = side0(A([852.]), A([330.]), 0)[0]; ph = np.radians(38)
    def side(u, v, h): d = (u-852)*Q; return np.stack([c0[0]-3+d*np.sin(ph)*.8+h*np.cos(ph)-(v-250)*.06, c0[1]+d*np.cos(ph)-h*np.sin(ph), HZ(v)], -1)
    def hang(u, v, h): d = (u-852)*Q; k = ss(v, 280, 330); return np.stack([(c0[0]-1)*(1-k)+(cw[0]+5)*k+d*np.sin(ph)*.7+h*np.cos(ph), c0[1]+d*np.cos(ph)-h*np.sin(ph), HZ(v)], -1)
    def hang0(u, v, h): p = side(u, np.minimum(v, 300), h); w = tab(v, HT)[0]; p[..., 0] = np.maximum(p[..., 0], w*Q+7+h)+3*ss(v, 290, 330); p[..., 2] = HZ(v); return p
    relief('Kanzashi', 'musume_naname', (810, 210, 910, 290), side, 'Head', 7.); relief('Fusa', 'musume_naname', (840, 280, 900, 410), hang, 'Fusa', 4., (16, 34))
    def ob(u, v, h): x, z = X(u), Z(v); w, c, d, e = tab(np.full(np.shape(z), 608.), TT); w, d = w+10, d+10; return np.stack([x, c-d*np.clip(1-(np.abs(x)/w)**e, 0, 1)**(1/e)-6-h, z], -1)
    relief('Hana', 'musume_sheet', (244, 304, 274, 336), ob, 'Torso', 3., (16, 16)); relief('Musubi', 'musume_sheet', (282, 298, 320, 350), ob, 'Torso', 3., (18, 24))


def everything():
    OUT.clear(); head(); hair(); clothes(); collars(); sleeves(); bow(); feet(); hands(); ornaments(); return OUT
