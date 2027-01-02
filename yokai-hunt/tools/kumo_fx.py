"""刀「雲居」の筆跡 → art/rbx/ui/fx_sl_kumoi.png（黒雲の弧に稲妻）と、三つの頭 → fx_nue.png（猿・虎の爪・蛇・無し。設計図の鍔・刃・柄頭から切り抜く）。python tools/kumo_fx.py [見本.jpg]"""
import sys, numpy as np, cv2
sys.argv, A_ = sys.argv[:1], sys.argv[1:]
import rbx_fx as R_
from rbx_fx import field, env, grain, st, sheet, noise, O, H, W, K
R_.y, R_.x = np.mgrid[0:H*K, 0:W*K].astype(np.float32)/K
def kumo():      # 外の縁は二筋に割れた刃。その内に黒雲が湧き、稲妻が雲の中を走る
    u, e = field(); t = env(u, .55); f = st(0, .08, t); sp = lambda a: np.exp(-np.abs(a)*70)
    rim = np.exp(-np.clip(e, 0, 9)*55)*st(-.005, .003, e); two = st(.55, .92, u); fork = sp(e-.085*two)*two*st(.99, .93, u)      # 先のほうで二股に
    r = np.random.default_rng(5); c = np.zeros_like(u); lit = np.zeros_like(u)
    for i in range(230):      # もくもくした雲。丸を奥から重ね、上の縁だけ明るく。隙間なく続ける
        q = .04+.92*(i*.618 % 1); T = float(env(np.float32(q), .6)); a = (.035+.235*(1-(i/230)))*T*r.uniform(.85, 1.1)*(.62+.38*np.sin(q*17+1)**2); z = r.uniform(.026, .062)*(.35+.65*T); s_ = np.abs(u-q)*2.6 < z*1.2; I = np.nonzero(s_ & (np.abs(e-a) < z*1.2))
        if not len(I[0]): continue
        dx, dy = (u[I]-q)*2.6/z, (e[I]-a)/z; d = np.hypot(dx, dy); m = st(1, .80, d); up = np.clip(.55-.55*dy-.25*dx, 0, 1); lit[I] = lit[I]*(1-m)+m*(.05+.42*up**2.2)*(1-.35*st(.5, 1, d)); c[I] = np.maximum(c[I], m)
    c *= (.80+.20*noise(H*K, W*K, 9, 18, 4, 3)); L = np.zeros((H*K, W*K), np.float32)
    def bolt(q0, q1, a0, w, seed, n=26):
        g = np.random.default_rng(seed); P = []
        for i in range(n+1): s = i/n; q = q0+(q1-q0)*s; a = a0+.05*np.sin(s*9+seed)+g.normal(0, .018); th = (q-.5)*np.pi; rr = 1-max(.012, a*float(env(np.float32(q), .5))); P.append((W*.5+np.sin(th)*rr*W*.475, H*1.16-np.cos(th)*rr*H*1.06))
        cv2.polylines(L, [np.int32(np.array(P)*K)], False, 1, w, cv2.LINE_AA); return P
    P = bolt(.07, .96, .11, 5, 1); bolt(.20, .80, .20, 3, 4); bolt(.45, .93, .06, 3, 7)
    for i in range(3, 25, 3): p = np.array(P[i]); d = np.array([r.uniform(-30, 46), r.uniform(20, 66)]); m = p+d*.5+r.normal(0, 7, 2); cv2.polylines(L, [np.int32(np.array([p, m, p+d])*K)], False, .8, 2, cv2.LINE_AA)
    halo = cv2.GaussianBlur(L, (0, 0), 9)*1.5; L = cv2.GaussianBlur(L, (0, 0), .9); lum = np.maximum.reduce([rim, fork*.9, L, halo*.55, lit*c]); A = np.maximum.reduce([rim*.8, fork, c*.94, L]); sheet('fx_sl_kumoi', lum*f, A*f)
def cut(i, box, seeds=((3, 3),)):      # 背景を抜いて、縁をなめらかに
    a = i[box[1]:box[3], box[0]:box[2]]; h, w = a.shape[:2]; m = np.zeros((h+2, w+2), np.uint8)
    for s in seeds: cv2.floodFill(cv2.GaussianBlur(a, (3, 3), 0), m, s, 0, (9,)*3, (9,)*3, 4 | (255 << 8) | cv2.FLOODFILL_FIXED_RANGE | cv2.FLOODFILL_MASK_ONLY)
    k = (m[1:-1, 1:-1] == 0).astype(np.uint8); n, lb, sz, _ = cv2.connectedComponentsWithStats(k); k = (lb == 1+int(np.argmax(sz[1:, 4]))).astype(np.float32); return a.astype(np.float32), k
def kubi():      # 頭は暗い鋼のままだと夜に沈むので、面の明るい所を稲妻の色で起こし、縁を光らせる
    i = cv2.imread(f'{O}/../../raw/kumoi_sword_parts.jpg'); o = np.zeros((1024, 1024, 4), np.float32); glow = np.array([255, 214, 150.])
    def put(cx, cy, a, k, size, eye):
        s = size/max(a.shape[:2]); sz = (int(a.shape[1]*s), int(a.shape[0]*s)); a, k = cv2.resize(a, sz, interpolation=cv2.INTER_CUBIC), np.clip(cv2.resize(k, sz, interpolation=cv2.INTER_CUBIC), 0, 1); k = st(.35, .75, cv2.GaussianBlur(k, (0, 0), 1.6)); P = np.zeros((512, 512, 3), np.float32); M = np.zeros((512, 512), np.float32); x0, y0 = 256-sz[0]//2, 256-sz[1]//2; P[y0:y0+sz[1], x0:x0+sz[0]] = a; M[y0:y0+sz[1], x0:x0+sz[0]] = k
        l = np.clip(P.max(-1)/255, 0, 1); l = np.clip((l-.10)/.72, 0, 1)**.85; edge = np.clip(cv2.GaussianBlur(M, (0, 0), 5)*(1-M)*2.2, 0, 1); inn = np.clip(1-cv2.GaussianBlur(M, (0, 0), 7), 0, 1)*M; c = (P*1.15+l[..., None]*np.array([215, 190, 160.])*.62)+inn[..., None]*glow*1.0
        for ex, ey, er in eye: yy, xx = np.mgrid[0:512, 0:512]; g = np.exp(-(((xx-ex)**2+(yy-ey)**2)/er**2)); c = c*(1-g[..., None])+np.array([70, 190, 255.])*g[..., None]*1.25
        far = np.clip(cv2.GaussianBlur(M, (0, 0), 16)*1.1, 0, 1)*(1-M)*.42; al = np.maximum(np.maximum(M, edge*.85), far); c = c*M[..., None]+glow*(1-M[..., None]); o[cy:cy+512, cx:cx+512] = np.dstack([np.clip(c, 0, 255), al*255])
    a, k = cut(i, (76, 22, 258, 260)); m_ = (np.abs(a-i[25, 79].astype(np.float32)).max(-1) < 16).astype(np.float32); q_ = np.zeros_like(m_); q_[136:168, 70:104] = 1; m_ = (cv2.GaussianBlur(m_, (0, 0), .8)*q_)[..., None]; a = a*(1-.8*m_); put(0, 0, a, k, 460, EYE['猿'])
    a, k = cut(i, (722, 48, 942, 206), ((3, 3), (60, 118), (216, 150))); k = k*st(178, 140, np.arange(k.shape[1])[None]+18*noise(k.shape[0], k.shape[1], 6, 2, 3, 2)); put(512, 512, a, k, 470, EYE['蛇'])
    yy, xx = np.mgrid[0:1024, 0:1024].astype(np.float32)/2; L, A = np.zeros((1024, 1024), np.float32), np.zeros((1024, 1024), np.float32); n = noise(1024, 1024, 7, 60, 4, 8)      # 虎：刃の縞と同じ橙の爪痕。先が鋭く、縁が裂ける
    for j, (x0, ln, w) in enumerate(((118, .82, 17), (206, 1., 25), (300, .96, 23), (388, .74, 15))):
        s = (yy-256)/(212*ln); c = x0+44*s-34*(s*s-.4)+7*np.sin(s*5+j); ww = w*np.clip(1-np.abs(s)**1.7, 0, 1)*(.75+.5*n)+1e-3; v = np.abs(xx-c)/ww; b = st(1, .72, v)*(np.abs(s) < 1); A = np.maximum(A, b); L = np.maximum(L, b*st(.95, .05, v))
    A, L = [cv2.resize(q, (512, 512), interpolation=cv2.INTER_AREA) for q in (A, L)]; g = np.clip(cv2.GaussianBlur(A, (0, 0), 9)*.8, 0, 1); c = np.array([18, 96, 255.])*(1-L[..., None])+np.array([170, 226, 255.])*L[..., None]; o[:512, 512:] = np.dstack([c, np.maximum(A, g*.6)*255])
    b = np.zeros((512, 512), np.float32); r = np.random.default_rng(12)      # 四つ目：雷の落ちた所。地に走る枝
    def eda(p, a, ln, w):
        while ln > 0 and w > .6: q = p+np.array([np.cos(a), np.sin(a)])*r.uniform(16, 30); cv2.line(b, tuple(np.int32(p)), tuple(np.int32(q)), 1., max(1, int(round(w))), cv2.LINE_AA); ln -= 26; a += r.normal(0, .42); w *= .87; p = q; (r.random() < .3) and eda(p, a+r.choice([-1, 1])*r.uniform(.5, 1), ln*.55, w*.7)
    for j in range(9): eda(np.array([256., 256.]), j*2*np.pi/9+r.normal(0, .15), r.uniform(150, 235), 7)
    yy, xx = np.mgrid[0:512, 0:512]-256.; core = np.exp(-(xx**2+yy**2)/38**2); h = cv2.GaussianBlur(b, (0, 0), 8)*1.6; b = cv2.GaussianBlur(b, (0, 0), .8); fade = st(252, 215, np.hypot(xx, yy)); al = np.clip(np.maximum.reduce([b, h*.6, core]), 0, 1)*fade; w_ = np.clip(np.maximum(b, core), 0, 1)[..., None]; o[512:, :512] = np.dstack([np.array([255, 176, 96.])*(1-w_)+np.array([255, 250, 236.])*w_, al*255]); cv2.imwrite(f'{O}/fx_nue.png', np.clip(o, 0, 255).astype(np.uint8))
EYE = {'猿': (), '蛇': ()}
if __name__ == '__main__':
    kumo(); kubi()
    if A_:
        im = [cv2.imread(f'{O}/{n}.png', -1).astype(np.float32) for n in ('fx_sl_kumoi', 'fx_nue')]; cv2.imwrite(A_[0], np.hstack([i[..., :3]*(i[..., 3:]/255)+np.array([46, 38, 34.])*(1-i[..., 3:]/255) for i in im]).astype(np.uint8))
