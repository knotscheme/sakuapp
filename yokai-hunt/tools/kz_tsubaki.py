"""椿の髪飾り（およう）。花は五枚ずつ二重、葉三枚、白い小花、紐・鈴・房。単位は設計図の 1.6 倍 px。python tools/kz_tsubaki.py [--look 出力.jpg]"""
from kz_dai import *
Z = 1.6; im = zu('tsubaki', 20, 30, 340, 530, Z); h, w = im.shape[:2]; CX, CY = 205., 298.; b_, g_, r_ = [im[..., i].astype(int) for i in range(3)]
yy, xx = np.mgrid[:h, :w]; hsv = cv2.cvtColor(im, cv2.COLOR_BGR2HSV); mido = (g_-r_ > 8) & (yy < 440); op = lambda m, k: cv2.morphologyEx(cv2.morphologyEx(m.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((k, k), np.uint8)), cv2.MORPH_OPEN, np.ones((k, k), np.uint8))
def big(m, at=None): n, l, s, c = cv2.connectedComponentsWithStats(m.astype(np.uint8)); return l == (max(range(1, n), key=lambda i: s[i][4]) if at is None else l[at[1], at[0]])
ang = np.arctan2(CY-yy, xx-CX); rr = np.hypot(xx-CX, yy-CY)
hana = big(op(((r_-g_ > 60) & (rr < 124) & (yy < 412)) | (rr < 60), 9)); siro = (np.hypot((xx-351)/56, (yy-378)/64) < 1) & (np.abs(im.astype(int)-218).max(2) > 9) & ~mido & (r_-g_ < 75); siro = big(op(siro, 9)); T = np.zeros((1024, 1024, 3), np.uint8)+np.uint8([40, 40, 150])
ALL = hana | siro | op(mido, 5).astype(bool); ho = lambda m, k=5: cv2.erode(m.astype(np.uint8), np.ones((k, k), np.uint8)); q = nobasu(im, ho(hana)|ho(siro, 7), 30); T[:h, :w] = q; lq = nobasu(im, ho(op(mido, 5), 7), 60); T[720:1010, 540:900] = lq[145:435, 58:418]      # 前の絵、そのままの場所に
im2 = zu('tsubaki', 500, 30, 760, 530, Z); T[:460, 540:540+416] = nobasu(im2, np.abs(im2.astype(int)-218).max(2) > 16, 40)[:460]
X = 960; T[0:64, X:X+60] = himo(60, 64); T[70:126, X:X+56] = cv2.resize(im[516:558, 254:292], (56, 56), interpolation=cv2.INTER_CUBIC); k = T[70:126, X:X+56]; k[np.hypot(*(np.mgrid[:56, :56]-28)) > 24] = (50, 104, 140)
fu = im[600:688, 186:226]; T[540:716, 540:620] = cv2.resize(nobasu(fu, fu[..., 2].astype(int)-fu[..., 1] > 60, 30), (80, 176), interpolation=cv2.INTER_CUBIC); T[540:560, 640:660] = (70, 146, 196)
FT = lambda v: v; M = Kumi(); BT = lambda v: np.c_[np.clip(540+416-(v[:, 0]*1.0+18), 542, 954), v[:, 1]]
# 花：外の五枚は低く、内の五枚は高い。どの花びらも、縁が立って真ん中がくぼむ
L = rinkaku(hana, 90); C = np.array((CX, CY))
def hd(v, e):
    p = v-C; r = np.hypot(*p.T); a = np.arctan2(-p[:, 1], p[:, 0]); so = np.cos((a-math.pi/2)*5); ui = np.cos((a-math.radians(54))*5); ro = np.clip((r-62)/50, 0, 1); oz = 34+26*np.sin(ro*math.pi*.85)*(.72+.28*so)-14*np.clip(-so, 0, 1)**2*ro-20*np.exp(-e/7)
    R1 = 72+7*ui; q = np.clip(r/R1, 0, 1); iz = 62+38*np.sin(np.clip(q, 0, 1)**1.5*math.pi*.80)*(.8+.2*ui)-12*np.clip(-ui, 0, 1)**2*q; s = np.clip((R1-r)/9+.5, 0, 1); s = s*s*(3-2*s); return oz*(1-s)+iz*s
ita(M, L, 10, hd, lambda v, e: 6+8*np.exp(-e/14), FT, BT)
for i in range(17):      # 金のしべ
    a = i*2*math.pi/17; s = 1 if i % 2 else .82; p = [(CX+q*s*math.cos(a), CY-q*s*math.sin(a), z) for q, z in ((6, 64), (20, 84), (33, 97))]; M.tube(p, 1.3, (640, 540, 660, 560), 4); M.tama(p[-1], 3.4, (X+28, 98), 18, 6, 4)
M.tama((CX, CY, 76), 11, (X+28, 98), 20, 9, 6)
# 葉：塗りの色ごとに切り、葉脈で折る
le = op(mido, 5); n, lb, st, ct = cv2.connectedComponentsWithStats(le); LE = [i for i in range(1, n) if st[i][4] > 1500]; print('葉', [st[i].tolist() for i in LE])
for i in LE:
    m = lb == i; l = rinkaku(m, 52, 11); c = l.mean(0); dr = (c-C)/np.linalg.norm(c-C); l = np.array([p-(dr*26 if np.dot(p-c, dr) < -8 else 0) for p in l])
    fz = lambda v, e, c=c, dr=dr: 14+np.minimum(e, 22)*.55-np.clip((v-C)@dr-120, 0, 90)*.18; LT = lambda v: v+(482, 575); ita(M, l, 12, fz, lambda v, e, f=fz: f(v, e)-5, LT, LT)
# 白い小花
SC = np.array((343., 379.)); l = rinkaku(siro, 50); ang_ = lambda v: np.arctan2(-(v-SC)[:, 1], (v-SC)[:, 0]); sf = lambda v, e: 30+20*np.sin(np.clip(np.hypot(*(v-SC).T)/56, 0, 1)*math.pi*.8)*(.8+.2*np.cos((ang_(v)-1.2)*5))-9*np.exp(-e/5); ita(M, l, 8, sf, lambda v, e: 22+0*e, FT, lambda v: np.tile((374., 352.), (len(v), 1)))
M.tama((SC[0], SC[1], 36), 7, (X+28, 98), 20, 8, 5)
for i in range(10): a = i*.628; M.tube([(SC[0]+q*math.cos(a), SC[1]+q*math.sin(a), z) for q, z in ((4, 36), (12, 43), (20, 48))], 1.1, (640, 540, 660, 560), 4)
# 紐・鈴・房
RB = (X, 0, X+60, 64); ro = lambda P, n=22, r=6.4: M.tube(curve(P, n), r, RB, 7, 24)
ro([(212, 396, 14), (170, 424, 24), (143, 466, 28), (150, 494, 28), (180, 494, 24), (204, 450, 18), (214, 396, 12)], 28); ro([(262, 396, 14), (300, 424, 24), (326, 462, 28), (318, 490, 28), (292, 488, 24), (270, 440, 18), (256, 396, 12)], 28); ro([(217, 394, 16), (213, 460, 24), (207, 530, 26), (205, 574, 26)], 14); ro([(246, 394, 14), (252, 460, 18), (262, 512, 18), (265, 556, 18)], 14)
for x, y, z, k in ((205, 574, 26, 1.), (265, 548, 18, .9)):
    pr = [(0, 7), (8, 13), (18, 13.5), (24, 11.5), (30, 13), (60, 19), (100, 24), (114, 25)]; n = 14; V = []; TT = []
    for t, r in pr:
        for i in range(n+1): a = i/n*2*math.pi; V.append((x+k*r*math.sin(a), y+k*t, z+k*r*math.cos(a))); TT.append((580+38*math.sin(a)*.96, 542+172*t/114))
    m = len(pr); M.add(V, [(j*(n+1)+i, (j+1)*(n+1)+i, (j+1)*(n+1)+i+1, j*(n+1)+i+1) for j in range(m-1) for i in range(n)]+[tuple((m-1)*(n+1)+i for i in range(n))], TT)
for x, y, z in ((235, 540, 34), (274, 535, 34)): M.tama((x, y, z), 18, (X+28, 98), 26, 14, 9)
# 裏の留め具
for y in (300, 312): M.tube([(150, y, -4), (205, y, -10), (262, y, -4)], 4, (640, 540, 660, 560), 5)
if __name__ == '__main__':
    o = M.make('tsubaki', T, .13/355, o0=(CX, CY, 0), sharp=60)
    if '--look' in sys.argv: out = sys.argv[sys.argv.index('--look')+1]; b = look(o, f'{R}/art/rbx/kz_tsubaki_color.jpg', out[:-4], res=(400, 560)); r = cv2.imread(f'{R}/art/ref/kazari/tsubaki.jpg')[110:480]; r = cv2.resize(r, (b.shape[1], int(r.shape[0]*b.shape[1]/r.shape[1]))); cv2.imwrite(out, np.vstack([r, b]))
