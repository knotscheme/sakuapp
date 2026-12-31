"""黒猫の頭巾（およう）。単位は 2.576 倍 px（v は設計図の絵の中の高さ+1700）。python tools/kz_nekozukin.py [--look 出力.jpg]"""
from kz_dai import *
Z = 2.576; fr, sd, bk = [zu('nekozukin', x0, 120, x1, 460, Z) for x0, x1 in ((20, 262), (294, 505), (520, 752))]; CX = 328.; SC = 985.-(294-20)*Z; O = 1700.; aka = lambda a: (a[..., 2].astype(int)-a[..., 1] > 34)
def ok(a, n=9): m = cv2.morphologyEx(chigau(a, 60).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((25, 25), np.uint8)); m = cv2.erode(m, np.ones((n, n), np.uint8)); m[cv2.dilate(aka(a).astype(np.uint8), np.ones((13, 13), np.uint8)) > 0] = 0; return m
mf, ms, mb = ok(fr), ok(sd), ok(bk); x = np.where(chigau(bk, 60).any(0))[0]; BC = (x[0]+x[-1])/2; print('後ろ', BC)
Y = np.array((1808, 1812, 1824, 1845, 1880, 1920, 1960, 2010, 2060, 2110, 2160, 2205, 2240, 2262, 2288, 2315, 2345, 2380, 2420, 2470, 2530.)); I = lambda *p: np.interp(Y, *zip(*p))
W = I((1808, 0), (1812, 38), (1824, 74), (1845, 104), (1880, 135), (1920, 162), (1960, 184), (2010, 203), (2060, 212), (2110, 212), (2160, 202), (2205, 182), (2240, 160), (2262, 152), (2288, 168), (2315, 206), (2345, 252), (2380, 285), (2420, 300), (2470, 312), (2530, 320))
DF = I((1808, 0), (1812, 50), (1824, 104), (1845, 160), (1880, 215), (1920, 262), (1960, 262), (2010, 243), (2060, 222), (2110, 198), (2160, 178), (2205, 170), (2262, 160), (2315, 166), (2400, 186), (2530, 212)); DB = I((1808, 0), (1812, 45), (1824, 80), (1845, 110), (1880, 138), (1930, 160), (2010, 177), (2100, 170), (2180, 150), (2240, 126), (2270, 130), (2330, 155), (2400, 185), (2500, 210), (2530, 216))
from scipy.interpolate import PchipInterpolator as PI
s = np.r_[0, np.cumsum(np.hypot(np.diff(Y), np.diff(W)))]; s /= s[-1]; fW, fF, fB, fY = [PI(s, q) for q in (W, DF, DB, Y)]
def suso(a): return np.interp(np.abs(a), (0, .5, 1.1, 1.6, 2.2, 2.7, math.pi), (2516, 2500, 2420, 2372, 2420, 2478, 2505))      # 裾の高さは、向きで変わる
tn = np.interp(2262, Y, s)
def P(a, t):
    e = np.interp(suso(a), Y, s); t = np.where(t > tn, tn+(t-tn)*(e-tn)/(1-tn), t); w, y = fW(t), fY(t); c = np.cos(a); d = np.where(c > 0, fF(t), fB(t)); q = np.where(c > 0, np.interp(y, (1830, 1930, 2200, 2300), (1., .66, .72, .95)), 1.); z = np.abs(np.sin(a))**q*np.sign(np.sin(a)); f = np.clip((y-2300)/200, 0, 1); return np.c_[w*z*(1+.03*f*np.cos(a*9)), y, d*np.sign(c)*np.abs(c)**q*(1+.03*f*np.cos(a*9))]
T = np.zeros((1024, 1024, 3), np.uint8)+np.uint8([26, 28, 30])
T[0:640] = yaku(P, 1024, 640, [(fr, mf, lambda X: np.c_[CX+X[:, 0], X[:, 1]-O], lambda n: n[:, 2]), (sd, ms, lambda X: np.c_[SC-X[:, 2], X[:, 1]-O], lambda n: np.abs(n[:, 0])*.9), (bk, mb, lambda X: np.c_[BC-X[:, 0], X[:, 1]-O], lambda n: -n[:, 2])], 6)
eL = nobasu(fr, cv2.erode(chigau(fr, 30).astype(np.uint8), np.ones((5, 5), np.uint8)), 30); T[660:890, 0:180] = eL[50:280, 98:278]; T[660:716, 200:256] = himo(56, 56, (52, 48, 150)); b = fr[2332-1700:2392-1700, 300:358]; T[660:716, 270:326] = cv2.resize(b, (56, 56)); q = T[660:716, 270:326]; q[np.hypot(*(np.mgrid[:56, :56]-28)) > 25] = (50, 110, 150)
T[660:760, 340:440] = kinoji(100, 100, (24, 25, 27), .15); T[660:760, 460:560] = kinoji(100, 100, (44, 46, 48), .1)
HO = [(0, 1924), (28, 1932), (62, 1953), (96, 1990), (124, 2035), (142, 2080), (149, 2110), (143, 2150), (125, 2188), (96, 2222), (58, 2250), (20, 2266), (0, 2270)]; h = curve(HO, 18); h = np.r_[h, (h[1:-1]*(-1, 1))[::-1]]; ht = np.interp(h[:, 1], Y, s); q = np.interp(h[:, 1], (1830, 1930, 2200, 2300), (1., .66, .72, .95)); hs = np.clip(np.abs(h[:, 0])/fW(ht), 0, .995); ha = np.arcsin(hs**(1/q))*np.sign(h[:, 0]); M = Kumi()
kara(M, P, [np.c_[ha, ht]], 54, 40, (0, 2, 1024, 638), (510, 710), 9, (390, 710), kiri=(.12, tn+.035))
E = curve([(-78, 1846), (-110, 1822), (-160, 1788), (-206, 1762), (-215, 1790), (-214, 1850), (-206, 1910), (-186, 1966), (-150, 1950), (-112, 1905), (-84, 1868)], 40, True); pl = np.linalg.solve(np.array([(-206, 1762, 1), (-85, 1850, 1), (-190, 1955, 1.)]), np.array((58, 112, 28.)))
for q in (1, -1):
    fd = lambda v, e: np.c_[-np.abs(v[:, 0]), v[:, 1], np.ones(len(v))]@pl-12*np.clip((e-9)/12, 0, 1); bd = lambda v, e: np.c_[-np.abs(v[:, 0]), v[:, 1], np.ones(len(v))]@pl-7-np.clip((v[:, 1]-1755)/150, 0, 1)*46*np.clip(e/22, 0, 1)-6*np.minimum(e/8, 1); L = E*(q, 1); ita(M, L, 13, fd, bd, lambda v: np.c_[np.clip(-np.abs(v[:, 0])+CX-98, 2, 178), v[:, 1]-O-50+660], lambda v: np.c_[480+np.abs(v[:, 0])*.2, 670+(v[:, 1]-1760)*.4], (500, 700))
RB, z0 = (200, 660, 256, 716), 178
for q in (1, -1):
    ro = lambda L, n, r=7.: M.tube(curve([(q*u, v, d) for u, v, d in L], n), r, RB, 7, 26); ro([(8, 2292, z0+4), (44, 2284, z0+2), (84, 2268, z0-18)], 8); M.tama((q*84, 2266, z0-22), 9, (228, 688), 24, 8, 5); ro([(4, 2296, z0+8), (52, 2314, z0+20), (102, 2342, z0+14), (116, 2366, z0+10), (94, 2378, z0+14), (54, 2352, z0+22), (4, 2300, z0+10)], 26); ro([(6, 2300, z0+8), (34, 2350, z0+18), (56, 2410, z0+22), (68, 2458, z0+24)], 14)
    M.tube([(q*68, 2456, z0+24), (q*69, 2466, z0+24), (q*70, 2488, z0+25), (q*71, 2506, z0+25)], (8, 11, 13, 15), RB, 9, 60)
M.tama((0, 2296, z0+12), 14, (228, 688), 24, 12, 7); M.tama((0, 2362, z0+30), 30, (298, 688), 27)
if __name__ == '__main__':
    o = M.make('nekozukin', T, .30/424, o0=(0, 2060, 0), sharp=55)
    if '--look' in sys.argv: out = sys.argv[sys.argv.index('--look')+1]; b = look(o, f'{R}/art/rbx/kz_nekozukin_color.jpg', out[:-4], res=(400, 500)); r = cv2.imread(f'{R}/art/ref/kazari/nekozukin.jpg')[120:460]; r = cv2.resize(r, (b.shape[1], int(r.shape[0]*b.shape[1]/r.shape[1]))); cv2.imwrite(out, np.vstack([r, b]))
