"""刀「迎え火」の筆跡 → art/rbx/ui/fx_sl_mukaebi.png（鞘の絵と同じ、流れて巻く炎）と、fx_mukae.png（渦の狐火・狐の面・赤い提灯・面の目の光）。python tools/mukae_fx.py [見本.jpg]"""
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
SIL = [(0, .985), (.10, .965), (.24, .90), (.44, .78), (.62, .62), (.70, .46), (.71, .33), (.74, .20), (.80, .07), (.80, .01), (.70, .015), (.52, .10), (.34, .235), (.16, .265), (0, .275)]
def men():      # 狐の面。大きく出すので、面の丸み・彫りの影・朱の線まで描く
    S = 4; n_ = 512*S; pt = lambda L: (np.array(L)*[.62*n_*.72, .84*n_]+[n_/2, .08*n_]).astype(np.int32); cv = lambda L: [np.array(L)]
    from scipy.interpolate import CubicSpline as CS
    q = np.array(SIL+[(-a, b) for a, b in SIL[-2:0:-1]]+SIL[:1]); D = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]; sm = CS(D, q, bc_type='periodic')(np.linspace(0, D[-1], 400)); fill = lambda L, c=255: (lambda m: (cv2.fillPoly(m, [pt(p) for p in L], c, cv2.LINE_AA), cv2.resize(m, (512, 512), interpolation=cv2.INTER_AREA).astype(np.float32)/255)[1])(np.zeros((n_, n_), np.uint8)); sp = lambda P, m=40: CS(np.linspace(0, 1, len(P)), np.array(P))(np.linspace(0, 1, m))
    M = fill([sm]); d = cv2.distanceTransform((M > .5).astype(np.uint8), cv2.DIST_L2, 5); sh = np.clip(d/54, 0, 1)**.6; two = lambda P: [np.array(P), np.array(P)*[-1, 1]]; br = lambda P, w: (lambda C: np.r_[C+np.c_[np.zeros(40), w*np.sin(np.linspace(0, np.pi, 40))**.8], (C-np.c_[np.zeros(40), w*np.sin(np.linspace(0, np.pi, 40))**.8])[::-1]])(sp(P))
    ear = fill(two([(.53, .21), (.60, .13), (.745, .055), (.72, .17), (.655, .30), (.56, .28)])); eye = fill(two(np.r_[sp([(.10, .585), (.26, .528), (.44, .488), (.61, .450)]), sp([(.61, .450), (.48, .528), (.30, .578), (.10, .585)])])); lid = fill(two(br([(.07, .595), (.26, .478), (.46, .430), (.66, .395)], .022))); low = fill(two(br([(.22, .640), (.38, .620), (.55, .555)], .010)))
    red = fill([np.array([(0, .24), (.050, .33), (.018, .43), (0, .475), (-.018, .43), (-.050, .33)])]+two([(.115, .30), (.165, .365), (.125, .425), (.09, .37)])+sum([two(br(P, .010)) for P in ([(.20, .735), (.36, .715), (.52, .66)], [(.19, .772), (.33, .760), (.45, .715)], [(.18, .808), (.28, .802), (.37, .768)])], [])); mouth = fill([br([(-.22, .868), (-.10, .893), (0, .875), (.10, .893), (.22, .868)], .006)]); nose = fill([np.array([(0, .845), (-.055, .812), (-.035, .796), (.035, .796), (.055, .812)])])
    bump = sh*70+34*np.exp(-((X/.13)**2+((Y-.36)/.34)**2))+22*np.exp(-(((np.abs(X)-.30)/.13)**2+((Y-.16)/.16)**2))+20*np.exp(-((X/.15)**2+((Y-.50)/.15)**2))-30*cv2.GaussianBlur(eye, (0, 0), 5)-10*cv2.GaussianBlur(lid+low+red, (0, 0), 2); gy, gx = np.gradient(cv2.GaussianBlur(bump, (0, 0), 1.6)); L = cv2.GaussianBlur(np.clip(.84-gx*.09-gy*.11, .34, 1.12).astype(np.float32), (0, 0), 2.2); n = noise(512, 512, 12, 12, 4, 9)
    c = bgr('f3ece0')*np.ones((512, 512, 1), np.float32)*(L*(.93+.1*n))[..., None]; ink = lambda c, m, h: c*(1-m[..., None])+bgr(h)*(m*np.clip(L, .5, 1.1))[..., None]; c = ink(c, ear, 'a02018'); c = ink(c, lid, 'b8241a'); c = ink(c, low, 'b8241a'); c = ink(c, red, 'bb261b'); c = ink(c, nose, '2a1412'); c = ink(c, mouth, '4a1a16'); c = ink(c, eye, '120808'); rim = np.exp(-(d/5)**2)*M; c = c*(1-.75*rim[..., None])+bgr('ff6a3a')*(rim*.35)[..., None]
    g = cv2.GaussianBlur(M, (0, 0), 15)*(1-M); c = c*M[..., None]+bgr('ff4424')*(1-M[..., None]); e = cv2.GaussianBlur(eye, (0, 0), 7)*1.5; v = np.clip(np.maximum(eye*(.70+.3*cv2.GaussianBlur(eye, (0, 0), 3)), e*.55), 0, 1); return (c, np.maximum(M, g*.55)), (heat(v), np.clip(np.maximum(eye, e*.8), 0, 1), )
def chochin(face):      # 赤い提灯：和紙の丸み・竹ひご・黒い口金・白い狐の紋・房
    ry, rx = .62, .47; cy = -.04; y_ = Y-cy; w = rx*np.clip(1-np.abs(y_/ry)**2.7, 0, 1)**.42; body = st(1.0, .97, np.abs(X)/np.maximum(w, 1e-3))*(np.abs(y_) < ry*.93); u = np.clip(X/np.maximum(w, 1e-3), -1, 1); ribs = np.abs(np.sin((y_/ry)*np.pi*6.5+.02)); n = noise(512, 512, 20, 5, 3, 6); lit = np.exp(-((X/.33)**2+((y_-.10)/.42)**2)); v = np.clip(.30+.46*lit+.10*(ribs-.5)-.20*np.abs(u)**4+.10*(n-.5), 0, 1)*(1-.42*np.exp(-(ribs/.13)**2)); c = heat(v)*body[..., None]; al = body.copy()
    f, m = face; s = 214; f, m = cv2.resize(f, (s, s), interpolation=cv2.INTER_AREA), cv2.resize(np.clip(m*1., 0, 1)*(m > .9), (s, s), interpolation=cv2.INTER_AREA); y0, x0 = 146, 256-s//2; q = c[y0:y0+s, x0:x0+s]; c[y0:y0+s, x0:x0+s] = q*(1-m[..., None]*.92)+np.minimum(f*np.array([.80, .92, 1.08]), 255)*m[..., None]*.92
    def box(a, b, h0, h1, col): m_ = (st(1, .96, np.abs(X)/a)*(Y > h0)*(Y < h1)).astype(np.float32); return m_, bgr(col)*(.55+.9*np.exp(-((X+a*.35)/(a*.4))**2))[..., None]
    for a, h0, h1, col in ((.27, -.70, -.585, '2a2024'), (.30, -.625, -.595, '6a4a2a'), (.27, .505, .62, '2a2024'), (.30, .515, .545, '6a4a2a'), (.022, -.97, -.69, '5a1a1a')): m_, k = box(a, 0, h0, h1, col); c = c*(1-m_[..., None])+k*m_[..., None]; al = np.maximum(al, m_)
    fr = .5+.5*np.sin(X*230); m_ = st(1, .9, np.abs(X)/(.045+.05*np.clip((Y-.62)/.3, 0, 1)))*(Y > .61)*(Y < .93); c = c*(1-m_[..., None])+bgr('c8262a')*(m_*(.55+.5*fr))[..., None]; al = np.maximum(al, m_); g = cv2.GaussianBlur(body, (0, 0), 26)*(1-al)*.55; c = c*al[..., None]+bgr('ff4a24')*(1-al[..., None]); return c, np.maximum(al, g)*st(1.0, .93, np.maximum(np.abs(X), np.abs(Y)))
if __name__ == '__main__':
    hono(); face, eye = men(); o = np.zeros((1024, 1024, 4), np.float32)
    for (c, a), (x0, y0) in ((uzu(), (0, 0)), (face, (512, 0)), (chochin(face), (0, 512)), (eye, (512, 512))): o[y0:y0+512, x0:x0+512] = np.dstack([c, a*255])
    cv2.imwrite(f'{O}/fx_mukae.png', np.clip(o, 0, 255).astype(np.uint8))
    if A_:
        im = [cv2.imread(f'{O}/{n}.png', -1).astype(np.float32) for n in ('fx_sl_mukaebi', 'fx_mukae')]; cv2.imwrite(A_[0], np.hstack([i[..., :3]*(i[..., 3:]/255)+np.array([46, 38, 34.])*(1-i[..., 3:]/255) for i in im]).astype(np.uint8))
