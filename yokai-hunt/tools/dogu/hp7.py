import re
p='tools/fox.py'; s=open(p).read()
def R(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:70]); s=s.replace(a,b)
def cutr(a,b,new):
    global s
    assert s.count(a)==1,(s.count(a),a); i=s.index(a); j=s.index(b,i); s=s[:i]+new+s[j:]
# 鼻先の長さ
R("UV = lambda u, v: (357.2+(u-452)*.4662,","MZ = 1.08; UK = lambda y: (y+332)/np.where(y < -332, MZ, 1.24)+452      # 横顔の px ← 前後の位置。鼻先は三面図の長さに合わせる\nUV = lambda u, v: (357.2+(u-452)*(MZ/K if u < 452 else .4662),")
R("np.meshgrid((Y+332)/1.24+452, 210","np.meshgrid(UK(Y), 210"); R("u, v = (y+332)/1.24+452, 210","u, v = UK(y), 210")
R("LIP = ((312.5, 353), (319, 355.7), (326, 356.9), (333, 356.9), (342.3, 354.1), (351.6, 350.1), (356.3, 348.5), (361.9, 347.7), (372, 347.7))","LIP = ((315, 353), (318.2, 353.2), (323.9, 355.7), (330, 356.9), (336.1, 356.9), (344.2, 354.1), (352.3, 350.1), (356.4, 348.5), (361.9, 347.7), (372, 347.7))")
for a,b in (("U3(324, 353.5,","U3(328, 354,"),("U3(323.7, 356.5,","U3(327.7, 357,"),("U3(324.5, 359.2,","U3(328.5, 359.4,"),("U3(323, 355.6,","U3(327, 355.8,"),("U3(323.1, 357.6,","U3(327.1, 357.7,"),("x = 328+i*5.2","x = 332+i*4.6")): R(a,b)
# 尾：三面図の形（三日月）に、拡大図の毛と炎の絵を沿わせる
cutr("ANG = [","def tail_mesh():","""ANG = [np.radians(q) for q in (0, 29, -29, 53, -53, 87, -87, 115, -115)]; BOX = (60, 412, 676, 724); TA = [(66, 560), (130, 555), (200, 560), (270, 580), (340, 605), (410, 612), (470, 595), (520, 555), (565, 515), (610, 470), (662, 425)]
BACK = [np.radians(q) for q in (27, 35, 35, 41, 41, 44, 44, 44, 44)]; TLEN = 575.
PROF = ((0, 15), (.06, 20), (.16, 31), (.30, 45), (.44, 54), (.56, 55), (.68, 47), (.80, 33), (.90, 19), (.97, 7), (1, 1))      # 太さ（半幅）


def path(i, n=121):
    \"\"\"i 番目の尾の芯：付け根では外へ垂れ、先ほど上へ反る。点, 向き, 反る向き, 厚みの向き\"\"\"
    t = np.linspace(0, 1, n); a = ANG[i]; g = np.sign(a) if i else 1.; o = np.radians(np.where(i == 0, 13*np.sin(2*np.pi*t*.95), 17-52*t**1.35)); th = a+g*o; b = BACK[i]*(1.12-.35*t); e = np.c_[np.sin(th), 0*t, np.cos(th)]; T = e*np.cos(b)[:, None]+np.outer(np.sin(b), [0, 1., 0]); P = np.array([0, 222, 492.])+np.vstack([[0, 0, 0], np.cumsum((T[1:]+T[:-1])/2, 0)*TLEN/(n-1)]); N = np.c_[-np.cos(th), 0*t, np.sin(th)]*(g if i else 1.); N = N-T*(N*T).sum(1)[:, None]; N /= np.linalg.norm(N, axis=1)[:, None]; return P, T, N, np.cross(T, N)


""")
cutr("def tails():","def tail_paint(","""def extra():
    \"\"\"九本の尾。絵は一枚を共に使う\"\"\"
    m, k = 48, 14; o = []; r = np.random.default_rng(8)
    for i in range(9):
        P, T, N, B = path(i); t = np.linspace(0, 1, m+1); at = lambda q: np.stack([np.interp(t, np.linspace(0, 1, len(q)), q[:, c]) for c in range(3)], 1); P, N, B = at(P), at(N), at(B); w = np.interp(t, [a for a, _ in PROF], [b for _, b in PROF]); w = ndi.gaussian_filter1d(w, 1.2, mode='nearest'); w[-1] = .6; V, U = [], []
        ph = r.uniform(0, 1, k)
        for j in range(m+1):
            for q in range(k+1):
                f = 2*np.pi*q/k; c, z = np.cos(f), np.sin(f); u = t[j]; saw = (u*8.5+ph[q % k]*.8) % 1; h = w[j]*(1+(.15*saw**1.5-.03)*st(u/.15)*(1-st((u-.86)/.12)))*(1+.10*(c < 0)*np.sin(np.pi*u)); V.append(P[j]+N[j]*c*h+B[j]*z*h*.74); U.append((.004+.992*u, .5+.485*c))
        F = [q for j in range(m) for a in range(k) for q in ((j*(k+1)+a, j*(k+1)+a+1, (j+1)*(k+1)+a+1), (j*(k+1)+a, (j+1)*(k+1)+a+1, (j+1)*(k+1)+a))]; V, U, F = A(V), A(U), A(F); u = np.repeat(t, k+1); a, b, c = st((u-.02)/.18), st((u-.26)/.24), st((u-.52)/.26)
        if np.einsum('ij,ij->i', V[F[:, 0]]-V.mean(0), np.cross(V[F[:, 1]]-V.mean(0), V[F[:, 2]]-V.mean(0))).sum() < 0: F = F[:, ::-1]
        o.append((f'Tail{i}', V, F, U, {'Tail1': 1-a, f'Q{i}a': a*(1-b), f'Q{i}b': a*b*(1-c), f'Q{i}c': a*b*c}))
    return o


""")
cutr("    m, a = tail_mesh(); im = art('kitsune_parts')[BOX","    g = cv2.GaussianBlur(im.mean(2)","""    m, a = tail_mesh(); x0, y0, x1, y1 = BOX; im = art('kitsune_parts')[y0:y1, x0:x1].astype(np.float32); e = ndi.binary_erosion(m, iterations=3); i = ndi.distance_transform_edt(~e, return_distances=False, return_indices=True); im = im[tuple(i)]
    C = dog.curve([(*p, 0, 1) for p in TA], 24)[:, :2]; C = ndi.gaussian_filter1d(C, 8, axis=0, mode='nearest'); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; t = np.linspace(0, d[-1], 1024); C = np.c_[np.interp(t, d, C[:, 0]), np.interp(t, d, C[:, 1])]; T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; N = np.c_[T[:, 1], -T[:, 0]]      # N：絵の上（反る側）
    q = np.arange(0, 110, .5); W = []
    for g in (1, -1): v = ndi.map_coordinates(m.astype(np.float32), [C[:, 1, None]+g*N[:, 1, None]*q-y0, C[:, 0, None]+g*N[:, 0, None]*q-x0], order=1) > .5; W.append(ndi.gaussian_filter1d(np.maximum(v.sum(1)*.5*.93, 6), 30))
    v = np.linspace(1, -1, 512)[:, None]; r = np.where(v > 0, v*W[0], v*W[1]); im = np.stack([ndi.map_coordinates(im[..., c], [C[:, 1]+N[:, 1]*r-y0, C[:, 0]+N[:, 0]*r-x0], order=1, mode='nearest') for c in range(3)], 2); im = np.clip(im+.5*(im-cv2.GaussianBlur(im, (0, 0), 3)), 0, 255)
    u = np.linspace(0, 1, 1024)[None, :, None]; f = st((u-.60)/.16)*.62; ice = A([246, 222, 158.])+(A([255, 246, 214.])-A([246, 222, 158.]))*np.exp(-(v[..., None]/.45)**2); im = im*(1-f)+ice*f; w = (1-st((u-.52)/.12))*.35; im = im*(1-w)+A([224, 232, 236.])*w      # 先は澄んだ狐火の色へ
""")
R("tuple(bend(i, A([(c[0]-70)*k]), A([-(c[1]-560)*k]), A([0.]))[0])","tuple(path(i)[0][int(u*120)])")
i=s.index("    def idle(p):"); j=s.index("    def run(p):",i)
s=s[:i]+"""    def idle(p):      # 三面図の立ち姿。頭だけ、少し低くしてにらむ
        br = sin(2*p); return {'move': (0, 0, 2*br), 'Spine': (.8*br, 0, 0), 'Chest': (-1.*br, 0, 1.5*sin(p)), 'Neck': (-2+1.5*br, 0, 5*sin(p, .2)), 'Head': (7-br, 3*sin(p, .1), 5*sin(p, .3)), 'Jaw': (0, 0, 0), 'Tail1': (0, 0, 3*sin(p)), **fan(p, 1, 4.2, 0)}
"""+s[j:]
open(p,'w').write(s)
