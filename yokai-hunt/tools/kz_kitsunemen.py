"""白狐の面（おようのお面。屋台にも並べる）。前の絵の輪郭と目の穴、横の絵の奥行きから作る。python tools/kz_kitsunemen.py [--look 出力.jpg]"""
from kz_dai import *
im = zu('kitsunemen', 20, 130, 510, 460); bk = zu('kitsunemen', 505, 130, 765, 460); CX = 338.; rng = np.random.default_rng(3)
# 右半分の輪郭（u, v）。左右は同じにする
HAN = [(0, 151), (30, 151), (52, 153), (70, 143), (88, 118), (108, 84), (128, 57), (146, 43), (161, 39), (178, 47), (191, 74), (203, 118), (212, 170), (221, 235), (228, 310), (231, 390), (229, 450), (221, 512), (205, 568), (180, 622), (148, 672), (108, 716), (66, 742), (30, 752), (0, 754)]
h = curve(HAN, 58); h[0, 0] = h[-1, 0] = 0; RIN = np.r_[h, (h[1:-1]*(-1, 1))[::-1]]
# 目の穴：前の絵の、白く抜けた所
g = im[330:500, int(CX):int(CX)+230].astype(int); k = (g.min(2) > 236).astype(np.uint8); n, lb, st, ct = cv2.connectedComponentsWithStats(k); j = max((i for i in range(1, n) if 40 < ct[i][0] < 190 and st[i][0] > 0), key=lambda i: st[i][4]); c = max(cv2.findContours((lb == j).astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], key=len)[:, 0].astype(float); c = c+(int(CX)-CX, 330); print('目', st[j], len(c))
z = c[:, 0]+1j*c[:, 1]; f = np.fft.fft(z); f[12:-12] = 0; z = np.fft.ifft(f); s = np.r_[0, np.cumsum(abs(np.diff(z)))]; q = np.linspace(0, s[-1], 27)[:-1]; ME = np.c_[np.interp(q, s, z.real), np.interp(q, s, z.imag)]
# 奥行きの目印（|u|, v, d）。横の絵で、同じ点を読んだ物
MID = [(151, 150), (175, 178), (200, 202), (250, 236), (300, 261), (350, 274), (400, 279), (440, 283), (470, 291), (500, 311), (530, 342), (558, 366), (585, 378), (608, 372), (635, 356), (660, 347), (690, 338), (715, 306), (735, 240), (752, 135)]
TEN = [(198, 330, 100), (52, 488, 252), (151, 605, 145), (30, 606, 352), (208, 440, 83), (104, 530, 213), (208, 503, 74), (129, 550, 192), (66, 382, 239), (163, 310, 146), (103, 578, 236), (62, 610, 318), (110, 200, 158), (100, 250, 192), (150, 250, 140), (120, 440, 200), (80, 660, 290), (110, 690, 200), (60, 720, 245), (110, 645, 238), (175, 560, 118),
       (96, 178, 128), (110, 150, 98), (140, 100, 82), (160, 60, 72), (168, 85, 78), (185, 150, 74), (198, 235, 72), (150, 190, 98), (130, 145, 96)]
RIM = lambda v: np.interp(v, (38, 100, 160, 300, 500, 600, 650, 700, 740, 756), (58, 45, 28, 6, 4, 15, 32, 62, 96, 112))
P = [(0, v, d) for v, d in MID]; P += [(q*u, v, d) for u, v, d in TEN for q in (1, -1)]; P += [(u, v, RIM(v)+(0 if abs(u) > 60 or v > 600 else 118)) for u, v in RIN[::2] if abs(u) > 1]; P = np.array(P); D = tps(P[:, :2], P[:, 2], .02)
gx = [(x+(y//13 % 2)*6.5, y) for y in range(40, 756, 13) for x in range(-234, 235, 13)]; L = np.float32(RIN).reshape(-1, 1, 2); EY = [ME, (ME*(-1, 1))[::-1]]
inn = [p for p in gx if cv2.pointPolygonTest(L, tuple(map(float, p)), True) > 7 and all(cv2.pointPolygonTest(np.float32(e).reshape(-1, 1, 2), tuple(map(float, p)), True) < -7 for e in EY)]
ring = [tuple(m+(p-m)*1.10) for e in EY for m in [e.mean(0)] for p in e]      # 目の縁の内がわ
v, F = cdt([RIN]+EY, inn+ring); d = D(v); aka = lambda a: (a[..., 2].astype(int)-a[..., 1] > 60)
ak = cv2.GaussianBlur(aka(im).astype(np.float32), (0, 0), 7); d = d-13*np.array([ak[int(np.clip(y, 0, 857)), int(np.clip(x+CX, 0, 1273))] for x, y in v])*(v[:, 1] < 262)      # 耳の中は、少しくぼむ
T = np.zeros((1024, 1024, 3), np.uint8)+np.uint8([214, 222, 226]); y0 = 30
def nuru(a, cx, x):      # 前と後ろの絵。紐の結び目が縁に掛かる所は、面の色で埋める
    a = a[y0:y0+740].copy(); q = np.zeros(a.shape[:2], np.uint8); cv2.fillPoly(q, [np.int32(RIN+(cx, -y0))], 1); q = cv2.erode(q, np.ones((13, 13), np.uint8)); yy, xx = np.mgrid[:q.shape[0], :q.shape[1]]; r = cv2.dilate((aka(a) & (abs(xx-cx) > 196) & (yy+y0 > 366) & (yy+y0 < 432)).astype(np.uint8), np.ones((9, 9), np.uint8)); q[r > 0] = 0
    for e in EY: cv2.fillPoly(q, [np.int32(e+(cx, -y0))], 0)
    b = nobasu(a, q); w = b[:, int(cx)-236:int(cx)+236]; T[:740, x:x+472] = w
nuru(im, CX, 4); cb = 0.
s_ = (np.abs(bk.astype(int)-218).max(2) > 14); yy = np.arange(120, 330); cb = np.mean([(lambda q: (q[0]+q[-1])/2)(np.where(s_[y] & ~aka(bk[y][None])[0])[0]) for y in range(200, 340, 5)]); print('後ろの真ん中', cb); nuru(bk, cb, 484)
RB, BL = (964, 10, 1020, 66), (992, 100); r = im[556:612, 74:92]; T[10:66, 964:1020] = himo(56, 56); T[72:128, 964:1020] = cv2.resize(im[498:560, 578:639], (56, 56), interpolation=cv2.INTER_AREA); T[140:200, 964:1020] = cv2.resize(im[692:738, 60:82], (56, 60), interpolation=cv2.INTER_CUBIC); T[140:200, 964:1020][~aka(T[140:200, 964:1020])] = (38, 34, 150)
q = T[72:128, 964:1020]; q[np.hypot(*(np.mgrid[:56, :56]-28)) > 25] = (50, 104, 140)
M = Kumi(); G = np.stack([(D(v+(1., 0))-D(v-(1., 0)))/2, (D(v+(0, 1.))-D(v-(0, 1.)))/2], 1); nn = np.c_[-G, np.ones(len(v))]; nn /= np.linalg.norm(nn, axis=1)[:, None]; TH = 11.; f3 = np.c_[v, d]; b3 = f3-nn*TH; mimi = np.clip((175-v[:, 1])/60, 0, 1)*np.clip((abs(v[:, 0])-70)/40, 0, 1); b3[:, 2] -= 34*mimi; edge = set()
M.add(f3, F, np.c_[v[:, 0]+236+4, v[:, 1]-y0], False); M.add(b3, F, np.c_[-v[:, 0]+236+484, v[:, 1]-y0], True)
cnt = {}
for q in F:
    for i in range(3): e = (q[i], q[(i+1) % 3]); cnt[e] = 1
B = [e for e in cnt if (e[1], e[0]) not in cnt]; W = [p for e in B for p in (f3[e[0]], f3[e[1]], b3[e[1]], b3[e[0]])]; TT = [t for e in B for t in [(v[e[0]][0]*.95+240, v[e[0]][1]-y0), (v[e[1]][0]*.95+240, v[e[1]][1]-y0)]*1+[(v[e[1]][0]*.95+240, v[e[1]][1]-y0), (v[e[0]][0]*.95+240, v[e[0]][1]-y0)]]; M.add(W, [(i*4, i*4+3, i*4+2, i*4+1) for i in range(len(B))], TT)
# 紐・鈴・房（右の側を作って、左へ写す）
for q in (1, -1):
    p = lambda L: [(q*u, y, z) for u, y, z in L]; a = (231, 396, 12); M.tama((q*233, 397, 14), 13, (992, 38), 24, 10, 6)
    M.tube(curve(p([a, (262, 380, 26), (296, 398, 30), (318, 440, 26), (314, 474, 20), (292, 476, 16), (262, 446, 14), a]), 26), 6.2, RB)
    for L, fz in (([a, (238, 470, 20), (238, 560, 24), (232, 640, 26), (229, 706, 26)], 0), ([(233, 400, 16), (254, 470, 30), (262, 560, 32), (263, 610, 32), (264, 664, 32)], 1)):
        M.tube(curve(p(L), 16), 6.4, RB); x, y, z = L[-1]; M.tama((q*x, y+4, z), 11, (992, 38), 24, 10, 6); M.tube(p([(x, y+8, z), (x, y+18, z), (x, y+44, z), (x+1, y+66, z)]), (7, 11, 15, 17), (964, 140, 1020, 200), 10, 60)
    M.tama((q*271, 528, 34), 29, BL, 27)
if __name__ == '__main__':
    o = M.make('kitsunemen', T, .215/604, o0=(0, 440, 0))
    if '--look' in sys.argv:
        out = sys.argv[sys.argv.index('--look')+1]; b = look(o, f'{R}/art/rbx/kz_kitsunemen_color.jpg', out[:-4]); r = cv2.imread(f'{R}/art/ref/kazari/kitsunemen.jpg')[128:456]; r = cv2.resize(r, (b.shape[1], int(r.shape[0]*b.shape[1]/r.shape[1]))); cv2.imwrite(out, np.vstack([r, b]))
