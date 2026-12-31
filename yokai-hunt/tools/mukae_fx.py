"""刀「迎え火」の筆跡 → art/rbx/ui/fx_sl_mukaebi.png（鞘の絵と同じ、流れて巻く炎）と、fx_mukae.png（渦の狐火・狐の面・赤い提灯・面の目の光。面と提灯は art/raw/mukaebi_men.jpg, mukaebi_chochin.jpg から切り抜く）。python tools/mukae_fx.py [見本.jpg]"""
import sys, numpy as np, cv2
sys.argv, A_ = sys.argv[:1], sys.argv[1:]
import rbx_fx as R_
from rbx_fx import field, env, st, sheet, noise, O, H, W, K
R_.y, R_.x = np.mgrid[0:H*K, 0:W*K].astype(np.float32)/K
def tongue(P, w, n=60):      # 点を通る、筆の一筋。w(q): 太さ → 塗り、芯
    from scipy.interpolate import CubicSpline as CS
    P = np.array(P, float); q = np.linspace(0, 1, n); C = CS(np.linspace(0, 1, len(P)), P)(q); d = np.gradient(C, axis=0); d /= np.linalg.norm(d, axis=1)[:, None]+1e-9; N = np.c_[-d[:, 1], d[:, 0]]; ww = np.array([w(a) for a in q])[:, None]
    return np.r_[C+N*ww, (C-N*ww*.8)[::-1]], C
def hono():
    u, e = field(); t = env(u, .6); g = np.random.default_rng(11); f = st(0, .07, t)
    px = lambda q, a: ((W*.5+np.sin((q-.5)*np.pi)*(1-a)*W*.475)*K, (H*1.16-np.cos((q-.5)*np.pi)*(1-a)*H*1.06)*K)
    L, A = np.zeros((H*K, W*K), np.float32), np.zeros((H*K, W*K), np.float32); L3 = []
    for i in range(38):      # 外の縁から剥がれ、後ろ（u の小さい方）へなびく炎の舌。根元で太り、先は針のように細い
        q = .09+.88*((i*.618) % 1); T = float(env(np.float32(q), .7)); ln = (.12+.26*g.random()**1.1)*(.35+.65*T); dn = (.06+.22*g.random())*T; curl = g.random() < .22; s_ = g.uniform(-.025, .025)
        P = [(q+.02, -.002), (q-ln*.22, dn*.16), (q-ln*.50, dn*(.62+s_*6)), (q-ln*.78, dn*(.70 if curl else .72))]+([(q-ln*.98, dn*.92), (q-ln*.92, dn*1.16), (q-ln*.80, dn*1.08)] if curl else [(q-ln*1.02, dn*(1.02+s_*4)), (q-ln*1.20, dn*1.0)])
        w = (15+22*g.random())*K*(.30+.70*T)*.60; pg, C = tongue([px(a, b) for a, b in P], lambda s: w*(st(0, .26, s)*(1-st(.22, 1.02, s))**.85)+.3); L3.append((g.random(), pg, C, w))
    for z, pg, C, w in sorted(L3, key=lambda a: a[0]):
        m = np.zeros_like(A); cv2.fillPoly(m, [pg.astype(np.int32)], 1., cv2.LINE_AA); d = cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 5); inn = np.clip(d/(w*.55), 0, 1); edge = np.exp(-((d-2.5)/2.6)**2)*(d > 0)      # 縁は明るく、腹は暗い。鞘の絵と同じ描き方
        L = L*(1-m)+m*(.14+.30*z+.16*inn); L = np.maximum(L, edge*(.50+.45*z)); A = np.maximum(A, m)
    rim = np.exp(-np.clip(e, 0, 9)*42)*st(-.005, .003, e); hot = np.exp(-((e-.018)/.022)**2)*t; glow = cv2.GaussianBlur(A, (0, 0), 16)*.30; L, A = cv2.GaussianBlur(L, (0, 0), 1.1), cv2.GaussianBlur(A, (0, 0), 1.); n = noise(H*K, W*K, 10, 20, 4, 2)
    sheet('fx_sl_mukaebi', np.maximum.reduce([rim, hot*.9, L*(.8+.3*n), glow])*f, np.maximum.reduce([rim*.85, A*.95, hot])*f)
yy, xx = np.mgrid[0:512, 0:512].astype(np.float32); X, Y = (xx-256)/256, (yy-256)/256
bgr = lambda h: np.array([int(h[i:i+2], 16) for i in (4, 2, 0)], np.float32)
def heat(v): return np.dstack([np.interp(v, (0, .30, .55, .80, 1), c) for c in ((14, 20, 30, 110, 226), (6, 24, 84, 196, 248), (90, 214, 255, 255, 255))])      # 闇の赤 → 朱 → 橙 → 白
def uzu():      # 渦の狐火：三本の腕が巻き、先が炎になって離れる
    r, a = np.hypot(X, Y)+1e-5, np.arctan2(Y, X); n = noise(512, 512, 8, 8, 4, 4)-.5; v = np.zeros_like(X)
    for k, (w, amp) in enumerate(((1.45, 1.), (1.20, .90), (1.05, .82))):
        ph = a-1.75*np.log(r+.05)-k*2.094-.75*n; d = np.abs((ph+np.pi) % (2*np.pi)-np.pi); lim = (.94, .84, .76)[k]; v = np.maximum(v, amp*st(1., .15, d/(w*(1.15-r/lim*.75)+1e-3)*1.0)*st(lim, lim-.30, r+.20*n))
    core = np.exp(-(r/.20)**2); body = np.exp(-(r/.52)**2)*.40; v = np.clip(np.maximum(v*(.40+.52*np.exp(-r*1.7)+.50*n), core), 0, 1); al = np.clip(np.maximum.reduce([st(.10, .42, v), body, core]), 0, 1)*st(.98, .82, r); return heat(np.maximum(v, body*.9)), al
RAW = O+'/../../raw/'
def kiri(n, box, lo, hi, z=490, tasu=None):      # 黒い背景から切り抜く。外とつながった黒だけを抜き、目の穴や口の中は残す
    i = cv2.imread(RAW+n); v = cv2.GaussianBlur(i.max(-1), (0, 0), 1.2); m = (v > lo).astype(np.uint8); m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)); f = np.pad(m, 1); q = np.zeros((f.shape[0]+2, f.shape[1]+2), np.uint8); cv2.floodFill(f, q, (0, 0), 2); m = (f[1:-1, 1:-1] != 2).astype(np.uint8); c, l, k, _ = cv2.connectedComponentsWithStats(m); m = np.isin(l, [j for j in range(1, c) if k[j, 4] > 400]).astype(np.uint8); tasu and tasu(m)
    m = cv2.erode(m, np.ones((3, 3), np.uint8)).astype(np.float32); x0, y0, x1, y1 = box; i, m = i[y0:y1, x0:x1].astype(np.float32), m[y0:y1, x0:x1]; s = z/max(i.shape[:2]); t = (round(i.shape[1]*s), round(i.shape[0]*s)); i, m = (cv2.resize(q, t, interpolation=cv2.INTER_AREA) for q in (i, m)); P, M = np.zeros((512, 512, 3), np.float32), np.zeros((512, 512), np.float32); oy, ox = (512-t[1])//2, (512-t[0])//2; P[oy:oy+t[1], ox:ox+t[0]] = i; M[oy:oy+t[1], ox:ox+t[0]] = m; return P, M
def men():      # 狐の面（利用者の絵）と、その目の穴にともる火
    P, M = kiri('mukaebi_men.jpg', (176, 50, 848, 972), 22, 40); ys, xs = np.mgrid[0:512, 0:512]; k = (cv2.GaussianBlur(P.max(-1), (0, 0), .8) < 26)*(M > .9); n, l, a, c = cv2.connectedComponentsWithStats(k.astype(np.uint8)); eye = np.isin(l, [j for j in range(1, n) if a[j, 4] > 250 and 200 < c[j, 1] < 330]).astype(np.float32); print('目', [(a[j].tolist()) for j in range(1, n) if a[j, 4] > 250])
    c = np.clip(P*1.28+6, 0, 255); g = cv2.GaussianBlur(M, (0, 0), 8)*(1-M)*.8; c = c*M[..., None]+bgr('ff4424')*(1-M[..., None])
    eye = cv2.GaussianBlur(eye, (0, 0), .8); d = cv2.distanceTransform((eye > .5).astype(np.uint8), cv2.DIST_L2, 5); v = np.clip(.52+d/13, 0, 1)*eye; e = cv2.GaussianBlur(eye, (0, 0), 9)*1.5; tail = np.zeros_like(eye)
    v = np.clip(np.maximum(v, e*.42), 0, 1); return (c, np.maximum(M, g*.6)), (heat(v), np.clip(np.maximum(eye, e*.75), 0, 1))
def chochin():      # 赤い提灯（利用者の絵）。まわりの光は、切り抜きの外へ描き直す
    def kuro(m):      # 背景と同じ黒の、口金・持ち手・紐は、形で拾う
        for q in ([(420, 142), (450, 134), (576, 134), (606, 142), (604, 190), (422, 190)], [(428, 748), (598, 748), (598, 786), (575, 794), (450, 794), (428, 786)]): cv2.fillPoly(m, [np.array(q)], 1)
        cv2.polylines(m, [np.array([(421, 166), (420, 130), (430, 100), (452, 82), (484, 74), (500, 58), (524, 58), (540, 74), (572, 82), (594, 100), (604, 130), (604, 166)])], False, 1, 10); cv2.rectangle(m, (503, 0), (521, 66), 1, -1); cv2.rectangle(m, (502, 792), (521, 812), 1, -1)
    P, M = kiri('mukaebi_chochin.jpg', (280, 0, 744, 1000), 62, 70, 500, kuro); g = cv2.GaussianBlur(M, (0, 0), 20)*(1-M)*.62; c = np.clip(P*1.22+4, 0, 255); return c*M[..., None]+bgr('ff4a24')*(1-M[..., None]), np.maximum(M, g*st(1.0, .90, np.maximum(np.abs(X), np.abs(Y))))
if __name__ == '__main__':
    hono(); face, eye = men(); o = np.zeros((1024, 1024, 4), np.float32)
    for (c, a), (x0, y0) in ((uzu(), (0, 0)), (face, (512, 0)), (chochin(), (0, 512)), (eye, (512, 512))): o[y0:y0+512, x0:x0+512] = np.dstack([c, a*255])
    cv2.imwrite(f'{O}/fx_mukae.png', np.clip(o, 0, 255).astype(np.uint8))
    if A_:
        im = [cv2.imread(f'{O}/{n}.png', -1).astype(np.float32) for n in ('fx_sl_mukaebi', 'fx_mukae')]; cv2.imwrite(A_[0], np.hstack([i[..., :3]*(i[..., 3:]/255)+np.array([46, 38, 34.])*(1-i[..., 3:]/255) for i in im]).astype(np.uint8))
