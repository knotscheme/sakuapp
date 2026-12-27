import re
p='tools/fox.py'; s=open(p).read()
def R(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:70]); s=s.replace(a,b)
def cutr(a,b,new):
    global s
    assert s.count(a)==1,(s.count(a),a); i=s.index(a); j=s.index(b,i); s=s[:i]+new+s[j:]
cutr("HEAD = [","FLEG = [","""# ---- 頭は、顔の拡大図から（u, v = 横顔の拡大図の px, 正面の拡大図は x 180 が中心）
UV = lambda u, v: (357.2+(u-452)*.4662, 326.2+(v-210)*.3985)
SKULL = [(350, 265), (353, 257), (362, 253), (376, 239), (398, 219), (404, 208), (401, 196), (403, 184), (411, 171), (425, 153), (440, 139), (460, 126), (480, 117), (500, 112), (535, 110), (570, 120), (600, 150), (612, 190), (608, 240), (590, 272), (562, 286), (530, 288), (500, 285), (475, 281), (450, 283), (430, 290), (410, 296), (392, 298), (378, 296), (366, 288), (356, 277)]
ROWS = ((115, ((440, 20), (470, 38), (500, 46), (540, 50), (600, 44))), (140, ((430, 24), (460, 44), (500, 62), (540, 72), (600, 64))), (165, ((418, 22), (440, 37), (470, 55), (510, 76), (545, 86), (605, 76))), (187, ((405, 23), (425, 30), (450, 47), (480, 66), (515, 88), (550, 97), (610, 86))),
        (209, ((400, 20), (425, 22), (440, 29), (455, 39), (480, 60), (510, 84), (545, 100), (615, 90))), (230, ((375, 17), (400, 21), (430, 25), (455, 38), (480, 55), (510, 78), (545, 98), (615, 88))), (250, ((352, 13), (370, 20), (400, 25), (430, 29), (455, 38), (480, 51), (510, 70), (540, 88), (610, 80))),
        (266, ((350, 14), (370, 22), (400, 27), (430, 30), (455, 36), (480, 45), (510, 60), (540, 76), (610, 72))), (285, ((358, 14), (380, 22), (400, 25), (430, 27), (455, 30), (480, 37), (510, 49), (540, 61), (600, 60))), (300, ((370, 14), (410, 18), (455, 23), (500, 32), (540, 46))))
HEAD = [UV(*q) for q in SKULL]
F2 = lambda v: np.interp(v, (47, 110, 140, 168, 193, 209, 222, 235, 265, 287, 297), (45, 108, 145, 174, 202, 218, 237, 252, 296, 314, 323))      # 横顔の高さ → 正面の絵の高さ（正面の絵は、少しうつむいている）


def skull(s):
    from scipy.interpolate import PchipInterpolator as PC, RegularGridInterpolator as RG
    X, Y, Z = [s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)]; ug, vg = np.arange(330, 640, 2.), np.arange(100, 312, 2.); w = PC([r[0] for r in ROWS], A([ndi.gaussian_filter1d(ip(ug, *r[1]), 4) for r in ROWS]), axis=0)(np.clip(vg, 115, 300))
    U, V = np.meshgrid(ug, vg); bl = lambda u, v, a, b: np.exp(-((U-u)/a)**2-((V-v)/b)**2); w = w-4.*bl(453, 212, 17, 8)+3.*bl(462, 193, 24, 7)+2.2*bl(453, 210, 8, 5.5)      # 眼窩, 眉の張り, 目玉
    m = poly(SKULL, k=1); D = ndi.gaussian_filter(ndi.distance_transform_edt(m), 1.2); O = ndi.distance_transform_edt(~m); cap = ip(np.arange(1024.), (360, 12), (420, 20), (480, 40), (560, 46)); t = np.clip(D/cap, 0, 1); e = np.sqrt(1-(1-t)**2)
    u, v = np.meshgrid((Y+332)/1.24+452, 210+(707-Z)/1.06, indexing='ij'); H = RG((vg, ug), w, bounds_error=False, fill_value=None)(np.stack([np.clip(v, 100, 310), np.clip(u, 330, 638)], -1))*1.02; c = lambda q: ndi.map_coordinates(q, [v, u], order=1, mode='nearest'); H = H*c(e); o = c(O)*1.1; gy, gz = np.gradient(ndi.gaussian_filter(H, 1.), s.h); g = np.minimum(np.sqrt(1+gy**2+gz**2), 3)
    dx = np.abs(X)[:, None, None]; return np.where(o[None] > .4, np.hypot(o[None], np.maximum(dx-5, 0)), (dx-H[None])/g[None]).astype(np.float32)


def ears(s):
    \"\"\"耳：正面の拡大図の輪郭。斜め外を向き、前は深くくぼむ\"\"\"
    X, Y, Z = [s.lo[i]+s.h*np.arange(s.n[i]) for i in range(3)]; P = [(80, 44), (77, 60), (75, 90), (78, 125), (84, 150), (94, 178), (120, 178), (140, 162), (152, 140), (154, 118), (140, 104), (120, 86), (100, 62), (86, 46)]; m = poly([(a, b) for a, b in P], k=2); D = ndi.gaussian_filter(ndi.distance_transform_edt(m)/2, 1.5); O = ndi.distance_transform_edt(~m)/2
    a, v = np.meshgrid(180-np.abs(X)/1.02, np.interp((706-Z)/1.03+215, (45, 178), (45, 178)), indexing='ij'); c = lambda q: ndi.map_coordinates(q, [v*2, a*2], order=1, mode='nearest'); d, o = c(D), c(O); th = ip(v, (44, 3), (80, 8), (120, 15), (170, 22))*np.sqrt(1-(1-np.clip(d/16, 0, 1))**2); yc = (-332+(524-452)*1.24)+ip(v, (44, 14), (170, 0))+(152-a)*.62-22      # 外の縁ほど、後ろ
    dy = Y[None, :, None]-yc[:, None]; f = np.where(o[:, None] > .4, np.hypot(o[:, None], np.maximum(np.abs(dy)-3, 0)), (np.abs(dy)-th[:, None])*.85); dig = np.clip((d-3.5)/9, 0, 1); dig = dig*dig*(3-2*dig)*ip(v, (50, .7), (90, 1.05), (140, 1.15), (165, .5)); f = np.maximum(f, np.where(d[:, None] > 3.5, (yc-th+dig*th*1.45)[:, None]-Y[None, :, None], -99)*.8); return f.astype(np.float32)


""")
R("LIP = ((312, 356), (320, 357), (326, 358.2), (331, 358.5), (338, 357), (345, 354), (352, 350), (356, 349), (372, 349))","LIP = ((312.5, 353), (319, 355.7), (326, 356.9), (333, 356.9), (342.3, 354.1), (351.6, 350.1), (356.3, 348.5), (361.9, 347.7), (372, 347.7))")
cutr("    hm = poly(HEAD) &","    ys = Y[None","    hd = skull(s)\n")
cutr("    hj = solid(","    pit = lambda","")
R("np.maximum(np.maximum(hj+1.2, zz-zl)","np.maximum(np.maximum(hd+.8, zz-zl)")
cutr("    E_ = poly(EAR)","    s.f = f.astype(np.float32); tuft","    er = ears(s); f = smin(f, er, 7)\n")
cutr("        for x, py, L, w, v in ((384","        for py in range(366","""        for u, v, L, w, d in ((548, 196, 40, 9, (.62, .72, .10)), (552, 210, 52, 10, (.80, .62, -.06)), (556, 222, 62, 11, (.92, .50, -.14)), (552, 235, 56, 10, (.80, .55, -.36)), (544, 248, 50, 10, (.62, .58, -.62)), (532, 260, 46, 9, (.42, .55, -.85)), (516, 270, 40, 8, (.30, .50, -.95)), (572, 214, 54, 10, (.60, .85, -.25)), (570, 236, 54, 10, (.45, .85, -.55))): x, py = UV(u, v); tf(g*4, x, py, (g, .0, 0), (g*d[0], d[1], d[2]), L, w, 14, .05)      # 頬の毛。横へ張り、先は後ろへ流れる
""")
R("bell=A([(*c, r) for c, r in bs]))","bell=A([(*c, r) for c, r in bs]), ear=er.astype(np.float16))")
# paint
R("    k1 = sm(","    k1 = sm(",1) if False else None
i=s.index("body, jaw = nm == 'Body'"); j=s.index("    # 毛筋",i)
s=s[:i]+"""body, jaw = nm == 'Body', nm == 'Jaw'; k1 = sm(.42, .75, -nor[:, 1])*sm(404, 392, px)*sm(466, 450, py)*(1-(px > 335)*(py < 362)*1.); col = Sd*(1-k1[:, None])+Fr*k1[:, None]
    # 頭：顔の拡大図。目と模様は正面の絵、鼻面の横と頬は横顔の絵
    u, v = (y+332)/1.24+452, 210+(707-z)/1.06; er = ndi.map_coordinates(Z['ear'].astype(np.float32), ((pos-lo)/h).T, order=1, mode='nearest'); ear = body*sm(5, 1, er)*sm(705, 730, z); pa = art('kitsune_parts'); ha = sm(588, 560, u)*np.where(u < 470, 1, sm(300, 278, v))*(body | jaw)
    def pick(P, holes, x0, x1, e=3):
        m = poly(P, k=1); q = pa.copy()
        for o in holes: q = cv2.inpaint(q, poly(o, k=1).astype(np.uint8), 4, cv2.INPAINT_TELEA)
        q = q.astype(np.float32); m = ndi.binary_erosion(m, iterations=e); i = ndi.distance_transform_edt(~m, return_distances=False, return_indices=True); q = q[tuple(i)]; q = cv2.resize(q, None, fx=G, fy=G, interpolation=cv2.INTER_CUBIC); return np.clip(q+.4*(q-cv2.GaussianBlur(q, (0, 0), 3.)), 0, 255)
    sd = smp(pick(SKULL, [[(478, 152), (484, 126), (500, 84), (520, 44), (556, 44), (574, 126), (572, 180), (548, 190), (520, 172), (498, 164)]], 0, 0), u, v)
    FP = [(180, 108), (150, 108), (120, 128), (100, 160), (84, 188), (72, 210), (66, 221), (80, 236), (90, 250), (108, 262), (128, 268), (146, 282), (152, 300), (162, 316), (180, 323)]; FP = FP+[(360-a, b) for a, b in FP[::-1]]; fu, fv = 180-x/1.02, F2(v); sk = [(84, 40), (70, 90), (78, 160), (112, 168), (142, 160), (156, 122), (148, 104)]
    ff = smp(pick(FP, [sk, [(360-a, b) for a, b in sk]], 0, 0, 2), fu, fv); fe = smp(pick([(80, 45), (77, 60), (76, 90), (79, 125), (86, 150), (100, 172), (128, 164), (146, 142), (152, 118), (138, 104), (118, 86), (100, 62)], [], 0, 0, 1), 180-np.abs(x)/1.02, (706-z)/1.03+215)
    kf = sm(74, 60, np.abs(x)/1.02)*sm(252, 238, v)*sm(505, 485, u)*sm(.12, .30, -nor[:, 1]); kf = np.maximum(kf, sm(.55, .80, -nor[:, 1])*sm(520, 490, u)); kf = np.where(jaw, sm(.5, .8, -nor[:, 1]), kf); hc = sd*(1-kf[:, None])+ff*kf[:, None]; col = col*(1-ha[:, None])+hc*ha[:, None]
    bk = A([[208, 216, 220.]])*(1-sm(800, 862, z)[:, None])+A([[52, 50, 52.]])*sm(800, 862, z)[:, None]; kk = sm(-.05, .25, -nor[:, 1])[:, None]; col = col*(1-ear[:, None])+(fe*kk+bk*(1-kk))*ear[:, None]
    ch = sm(300, 318, v)*sm(452, 425, px)*sm(470, 455, py)*(body*(1-ha))*.45; col = col*(1-ch[:, None])+A([[214, 222, 226.]])*ch[:, None]      # 胸の毛は、絵の陰を少し払う
"""+s[j:]
i=s.index("    lip = ip(px, *LIP); w = sm("); j=s.index("    ln = (body",i); s=s[:i]+"    lip = ip(px, *LIP)\n"+s[j:]
R("ln*.85); mo","ln*.55); mo")
s=s.replace("head = sm(410, 385, px)*sm(362, 346, py)","head = np.maximum(ha, ear)")
s=re.sub(r"ea = sm\(302.*?Sd = Sd\*\(1-ea\[:, None\]\)\+Se\*ea\[:, None\]","Sd = smp(view(side, 3), sx_, sy_)",s)
open(p,'w').write(s)
