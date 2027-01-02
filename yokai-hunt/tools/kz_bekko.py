"""べっ甲の三日月のかんざし（およう）。三日月の板、二本の足、五本の銀の鎖と雫。単位は設計図の 1.6 倍 px。python tools/kz_bekko.py [--look 出力.jpg]"""
from kz_dai import *
Z = 1.6; im = zu('bekko', 20, 30, 300, 530, Z); h, w = im.shape[:2]; yy, xx = np.mgrid[:h, :w]; sat = im.max(2).astype(int)-im.min(2); m = cv2.morphologyEx((sat > 40).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))
tsuki = m.copy(); tsuki[354:] = 0; q = np.hypot(xx-248, yy-218) > 135; tsuki[(yy > 300) & q] = 0; n, l, s, c = cv2.connectedComponentsWithStats(tsuki); tsuki = l == max(range(1, n), key=lambda i: s[i][4]); L = rinkaku(tsuki, 130, 21); print(L.min(0), L.max(0))
T = np.zeros((1024, 1024, 3), np.uint8)+np.uint8([20, 50, 90]); T[:h, :w] = nobasu(im, cv2.erode(m, np.ones((5, 5), np.uint8)), 40); T[0:100, 460:560] = kinoji(100, 100, (176, 178, 180), .25); bk = zu('bekko', 530, 30, 720, 300, Z); mb = (bk.max(2).astype(int)-bk.min(2)) > 40; T[:432, 600:600+304] = nobasu(bk, cv2.erode(mb.astype(np.uint8), np.ones((5, 5), np.uint8)), 60)
M = Kumi(); FT = lambda v: v; BT = lambda v: np.c_[600+296-(v[:, 0]-116), v[:, 1]]; bend = lambda v: 20-((v[:, 0]-250)/95)**2*7-((v[:, 1]-220)/140)**2*4      # 髪に沿う、ゆるい反り
ita(M, L, 13, lambda v, e: bend(v)+9*np.sqrt(np.clip(e/14+.06, 0, 1)*(2-np.clip(e/14+.06, 0, 1))), lambda v, e: bend(v)-9*np.sqrt(np.clip(e/14+.06, 0, 1)*(2-np.clip(e/14+.06, 0, 1))), FT, BT)
for x0, x1, y1 in ((216, 224, 764), (282, 273, 764)):      # 足：下へ細く、後ろへそらす
    n = 14; V, TT = [], []; ys = np.linspace(322, y1, n)
    for y in ys:
        t = (y-322)/(y1-322); x = x0+(x1-x0)*t; r = 12.5*(1-t)+5*t; r *= 1 if t < .97 else .4; z = 12-62*t**1.25
        for i in range(9): a = i/8*2*math.pi; V.append((x+r*math.sin(a), y, z+r*.7*math.cos(a))); TT.append((x+(r-2.5)*math.sin(a), min(y, 758)))
    M.add(V, [(j*9+i, (j+1)*9+i, (j+1)*9+i+1, j*9+i+1) for j in range(n-1) for i in range(8)]+[tuple((n-1)*9+i for i in range(8))], TT)
GB = (462, 5, 556, 95)
for x, y0, y1 in ((160, 306, 500), (200, 340, 524), (250, 342, 538), (298, 334, 522), (339, 306, 498)):      # 鎖：輪をたがい違いに
    z = 30; k = np.arange(y0, y1, 11.5)
    M.tube(np.array([(x+7*math.cos(a), y0-6+8*math.sin(a), 20+0*a+10*math.cos(a*1)) for a in np.linspace(0, 2*math.pi, 10)]), 1.5, GB, 4, cap=False)
    for i, y in enumerate(k):
        a = np.linspace(0, 2*math.pi, 8); q = np.c_[4*np.cos(a), 7.6*np.sin(a), 0*a]; q = q if i % 2 else q[:, [2, 1, 0]]; M.tube(q+(x, y+6, z), 1.7, GB, 4, cap=False)
    L2 = curve([(0, -20), (9, -4), (11, 8), (6, 18), (1.5, 14), (0, 19), (-1.5, 14), (-6, 18), (-11, 8), (-9, -4)], 24, True)+(x, y1+20); ita(M, L2, 5, lambda v, e, z=z, x=x: z+2-4*np.exp(-((v[:, 0]-x)/6)**2)+1.5*np.minimum(e, 2), lambda v, e, z=z: z-3+0*e, lambda v, x=x, y=y1: np.c_[510+(v[:, 0]-x)*3.5, 50-(v[:, 1]-y-20)*2], lambda v: np.tile((510., 30.), (len(v), 1)))
if __name__ == '__main__':
    o = M.make('bekko', T, .185/690, o0=(250, 330, 0), sharp=60)
    if '--look' in sys.argv: out = sys.argv[sys.argv.index('--look')+1]; b = look(o, f'{R}/art/rbx/kz_bekko_color.jpg', out[:-4], res=(300, 560)); r = cv2.imread(f'{R}/art/ref/kazari/bekko.jpg')[60:530]; r = cv2.resize(r, (b.shape[1], int(r.shape[0]*b.shape[1]/r.shape[1]))); cv2.imwrite(out, np.vstack([r, b]))
