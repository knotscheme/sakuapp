"""だるまの被り物（およう）。口の穴から顔が見える。単位は 2.576 倍 px。python tools/kz_daruma.py [--look 出力.jpg]"""
from kz_dai import *
Z = 2.576; fr = zu('daruma', 20, 80, 265, 420, Z); sd = zu('daruma', 280, 80, 510, 420, Z); bk = zu('daruma', 520, 80, 770, 420, Z); SX = (280-20)*Z; CX, SC = 327., 980.-SX; OK = lambda a: cv2.erode((a.max(2).astype(int)-a.min(2) > 55).astype(np.uint8), np.ones((3, 3), np.uint8))
def sil(a): m = cv2.morphologyEx((a.max(2).astype(int)-a.min(2) > 45).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((41, 41), np.uint8)); n, l, s, c = cv2.connectedComponentsWithStats(m); i = max(range(1, n), key=lambda i: s[i][4]); m = np.zeros(l.shape, np.uint8); c = max(cv2.findContours((l == i).astype(np.uint8), 0, 2)[0], key=len); cv2.fillPoly(m, [cv2.convexHull(c)], 1); return cv2.erode(m, np.ones((9, 9), np.uint8)), s[i]
mf, sf = sil(fr); ms, ss = sil(sd); mb, sb = sil(bk); BC = sb[0]+sb[2]/2; print(sf, ss, sb)
HY, HX = (320-250)/1, 0; cv2.ellipse(mf, (326, 710), (119, 91), 0, 0, 360, 0, -1)
V0, V1 = 247., 838.; PY = np.array((247, 252, 262, 280, 310, 350, 400, 460, 530, 600, 660, 710, 750, 780, 799, 803, 836, 838)); PR = np.array((0, 52, 95, 142, 192, 232, 258, 271, 274, 269, 257, 240, 210, 177, 147, 143, 146, 130.))
ty = np.linspace(0, 1, 200); s = np.r_[0, np.cumsum(np.hypot(np.diff(PY), np.diff(PR)))]; s /= s[-1]; YT, RT = (lambda t: np.interp(t, s, PY)), (lambda t: np.interp(t, s, PR))
MV, MD = (247, 262, 285, 305, 322, 345, 362, 430, 480, 515, 535, 560, 585, 605, 640, 700, 770, 799, 838), (0, 98, 172, 214, 234, 226, 223, 238, 255, 258, 258, 256, 262, 280, 272, 254, 226, 150, 146)
def P(a, t):
    v, r = YT(t), RT(t); u, d = r*np.sin(a), r*np.cos(a); mae = np.interp(v, MV, MD)*(1-np.abs(np.sin(a))**1.85); k = np.clip((v-250)/50, 0, 1)*np.clip((806-v)/36, 0, 1); d = np.where(np.cos(a) > 0, d*(1-k)+mae*k, d)
    face = 1/(1+np.exp(((np.abs(u)/205)**3.2+(np.abs(v-476)/124)**3.2-1)*9))*(np.cos(a) > 0); d = d-11*face
    hn = np.exp(-(u/60)**2-((v-517)/24)**2)*12+np.exp(-(u/19)**2-((v-470)/45)**2)*13+np.exp(-((np.abs(u)-90)/38)**2-((v-460)/36)**2)*9; d = d+hn*(np.cos(a) > 0); return np.c_[u, v, d]
T = np.zeros((1024, 1024, 3), np.uint8)+np.uint8([30, 34, 40])
T[0:640] = yaku(P, 1024, 640, [(fr, mf, lambda X: np.c_[CX+X[:, 0], X[:, 1]], lambda n: 0), (sd, ms, lambda X: np.c_[SC-X[:, 2], X[:, 1]], lambda n: 1), (bk, mb, lambda X: np.c_[BC-X[:, 0], X[:, 1]], lambda n: 2)], 1, lambda i, a: (lambda s: [1-s((abs(a)-.90)/.12), s((abs(a)-.90)/.12)*(1-s((abs(a)-2.1)/.3)), s((abs(a)-2.1)/.3)][i])(lambda x: np.clip(x, 0, 1)**2*(3-2*np.clip(x, 0, 1))))
T[660:760, :100] = kinoji(100, 100, (38, 52, 66), .2); T[660:760, 120:220] = kinoji(100, 100, (96, 128, 150), .1)
g = np.linspace(0, 2*math.pi, 33)[:-1]; hu, hv = 104*np.cos(g), 710+77*np.sin(g); ht = np.interp(hv, YT(ty*1.), ty) if 0 else np.interp(hv, PY, s); ha = np.arcsin(np.clip(hu/RT(ht), -1, 1)); M = Kumi(); kara(M, P, [np.c_[ha, ht]], 52, 34, (0, 2, 1024, 638), (170, 710), 13, (50, 710))
if __name__ == '__main__':
    o = M.make('daruma', T, .40/548, o0=(0, 560, 0))
    if '--look' in sys.argv: out = sys.argv[sys.argv.index('--look')+1]; b = look(o, f'{R}/art/rbx/kz_daruma_color.jpg', out[:-4], res=(400, 420)); r = cv2.imread(f'{R}/art/ref/kazari/daruma.jpg')[150:430]; r = cv2.resize(r, (b.shape[1], int(r.shape[0]*b.shape[1]/r.shape[1]))); cv2.imwrite(out, np.vstack([r, b]))
