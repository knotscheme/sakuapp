"""刀「夕鐘」の筆跡 → art/rbx/ui/fx_sl_yugane.png（夕焼けの縁と、墨で消された名、焼けた頁の切れ端）と、fx_yugane.png（上半分=夕焼けの校舎の影、左下=下校の鐘、右下=焼けた頁）。python tools/yugane_fx.py [見本.jpg]"""
import sys, numpy as np, cv2
sys.argv, A_ = sys.argv[:1], sys.argv[1:]
import rbx_fx as R_
from rbx_fx import field, env, grain, st, sheet, noise, O, H, W, K
R_.y, R_.x = np.mgrid[0:H*K, 0:W*K].astype(np.float32)/K
bgr = lambda h: np.array([int(h[i:i+2], 16) for i in (4, 2, 0)], np.float32)
def fude():
    u, e = field(); t = env(u, .6); f = st(0, .08, t); g = np.random.default_rng(4); px = lambda q, a: ((W*.5+np.sin((q-.5)*np.pi)*(1-a)*W*.475)*K, (H*1.16-np.cos((q-.5)*np.pi)*(1-a)*H*1.06)*K)
    rim = np.exp(-np.clip(e, 0, 9)*50)*st(-.005, .003, e); bell = sum(np.exp(-((e-a-.012*np.sin(u*30))/.0045)**2)*k for a, k in ((.052, .62), (.098, .42), (.150, .26)))*t      # 鐘の響き：縁に沿う三筋
    b = grain(u, e, 34, 3, 9); wash = st(.30*t+.03, .02, e)*st(0, .02, e)*st(.30, .72, b+.18*(1-e*3)); ink = np.zeros((H*K, W*K), np.float32); L = np.zeros_like(ink)
    for i in range(9):      # 消された名：字の跡へ、筆で横に引いた墨
        q = .13+.75*i/8; T = float(env(np.float32(q), .7)); a = .06+.13*T*g.random()
        for j in range(4): d = g.uniform(-.030, .030, 4); P = np.array([px(q+d[0], a+d[1]*1.3), px(q+d[2], a+.02+d[3]*1.6)]); cv2.polylines(ink, [P.astype(np.int32)], False, 1., int(5+7*T), cv2.LINE_AA)
        P = np.array([px(q-.055+.11*s, a+.012*np.sin(s*9+i)) for s in np.linspace(0, 1, 16)]); cv2.polylines(ink, [P.astype(np.int32)], False, 1., int(14+16*T), cv2.LINE_AA)
    dry = st(.22, .50, noise(H*K, W*K, 90, 12, 3, 7)); ink = cv2.GaussianBlur(ink, (0, 0), 1.3)*(.45+.55*dry); ie = np.clip(cv2.GaussianBlur(ink, (0, 0), 4)-ink*.9, 0, 1)*.55
    for i in range(15):      # 焼けた頁の切れ端が、内側へ散る。縁だけが赤く燃える
        q = .08+.86*((i*.618) % 1); T = float(env(np.float32(q), .7)); c = np.array(px(q, (.13+.22*g.random())*T)); z = (13+20*g.random())*K*(.4+.6*T); an = np.sort(g.uniform(0, 2*np.pi, 7)); P = c+np.c_[np.cos(an), np.sin(an)*.62]*z*g.uniform(.6, 1.1, (7, 1)); m = np.zeros_like(ink); cv2.fillPoly(m, [P.astype(np.int32)], 1., cv2.LINE_AA); o = np.zeros_like(ink); cv2.polylines(o, [P.astype(np.int32)], True, 1., 3*K//2, cv2.LINE_AA); ink = np.maximum(ink, m*.9); L = np.maximum(L*(1-m)+m*.40, o*.85)
    glow = np.exp(-np.abs(np.minimum(e, 0))*24)*(e < 0)*.3*st(0, .3, t); sheet('fx_sl_yugane', np.maximum.reduce([rim, bell, L, ie, wash*.30, glow])*f, np.maximum.reduce([rim*.85, ink, wash*.86, L])*f)
def sky(v): return np.dstack([np.interp(v, (0, .25, .5, .75, 1), c) for c in ((30, 26, 40, 104, 206), (14, 34, 104, 186, 242), (46, 168, 246, 255, 255))])
def kosha():      # 夕焼けを背にした、木の校舎の影。窓だけに夕日が残る
    h, w, S = 512, 1024, 2; m = np.zeros((h*S, w*S), np.uint8); win = np.zeros_like(m); r = lambda a, b, c, d, M=m, v=255: cv2.rectangle(M, (int(a*S), int(b*S)), (int(c*S)-1, int(d*S)-1), v, -1); p = lambda L, M=m, v=255: cv2.fillPoly(M, [(np.array(L)*S).astype(np.int32)], v, cv2.LINE_AA)
    r(92, 250, 932, 470); p([(70, 256), (112, 206), (912, 206), (954, 256)])                               # 二階の棟と屋根
    r(430, 150, 594, 470); p([(410, 158), (452, 108), (572, 108), (614, 158)]); r(478, 62, 546, 112); p([(466, 66), (512, 22), (558, 66)]); r(510, 4, 514, 30)      # 時計台
    for a in (150, 300, 724, 874): r(a-6, 190, a+6, 214)
    for a in list(range(116, 420, 38))+list(range(612, 916, 38)):
        for b in (276, 372): r(a, b, a+26, b+54, win); r(a+12, b, a+14, b+54, win, 0); r(a, b+18, a+26, b+20, win, 0); r(a, b+36, a+26, b+38, win, 0)
    for a in (446, 484, 522, 556): r(a, 190, a+24, 236, win); r(a+11, 190, a+13, 236, win, 0); r(a, 212, a+24, 214, win, 0)
    r(474, 372, 550, 470, win); [r(a, 372, a+3, 470, win, 0) for a in (497, 511, 525)]; r(474, 402, 550, 405, win, 0); cv2.circle(win, (512*S, 140*S), 15*S, 255, -1, cv2.LINE_AA); cv2.line(win, (512*S, 140*S), (512*S, 129*S), 0, 5, cv2.LINE_AA); cv2.line(win, (512*S, 140*S), (521*S, 146*S), 0, 6, cv2.LINE_AA)
    m, win = (cv2.resize(q, (w, h), interpolation=cv2.INTER_AREA).astype(np.float32)/255 for q in (m, win)); y, x = np.mgrid[0:h, 0:w].astype(np.float32); n = noise(h, w, 5, 3, 5, 3); d = np.hypot((x-512)/470, (y-330)/330); hz = np.clip(1-d, 0, 1); cl = st(.42, .72, n+.22*np.sin(y*.09+n*7))
    v = np.clip(hz*1.05+.18*cl*hz, 0, 1); c = sky(v); al = np.clip(st(0, .55, hz)*(.58+.36*cl), 0, 1)*st(512, 430, y); g = np.clip(cv2.GaussianBlur(1-m, (0, 0), 3)*m*1.8, 0, 1); body = bgr('170c12')*(1-.0*y)[..., None]+bgr('ff8a3a')*(g*.75)[..., None]+bgr('4a1a1a')*np.clip((y-300)/260, 0, 1)[..., None]*.35; wv = np.clip(.62+.38*np.sin(x*.021+y*.013)+.3*(n-.5), 0, 1); body = body*(1-win[..., None])+sky(.50+.42*wv)*win[..., None]; hm = cv2.GaussianBlur(win, (0, 0), 7)*.45; body = body+bgr('ff7a2a')*(hm*(1-win))[..., None]
    fade = st(474, 420, y+26*(noise(h, w, 3, 26, 3, 5)-.5)); m = m*fade; c = c*(1-m[..., None])+body*m[..., None]; return c, np.maximum(al*(1-m)*st(0, .10, x/w)*st(0, .10, 1-x/w)*st(0, .12, y/h), m)
yy, xx = np.mgrid[0:512, 0:512].astype(np.float32); X, Y = (xx-256)/256, (yy-256)/256
def kane():      # 下校の鐘：古い真鍮の、吊り鐘。響きの輪は、動きの側で描く
    yb = (Y+.62)/1.16; w = np.interp(yb, (0, .05, .14, .30, .55, .78, .92, 1.0), (.05, .20, .29, .325, .36, .43, .53, .565)); bd = st(1.0, .975, np.abs(X)/w)*(yb > 0)*(yb < 1); u = np.clip(X/w, -1, 1); n = noise(512, 512, 9, 9, 5, 8); sp = np.exp(-((u+.42)/.16)**2)*.95+np.exp(-((u-.66)/.10)**2)*.34; v = .20+.26*(1-u*u)+sp*.62+.20*(n-.5)
    for a, k in ((.150, .5), (.185, .4), (.74, .55), (.775, .42), (.955, .7)): z = (yb-a+.012*u*u)/.010; v = v+k*.5*np.exp(-(z+.8)**2)-k*.6*np.exp(-(z-.8)**2)
    v = np.clip(v, 0, 1)[..., None]; c = np.concatenate([np.interp(v, (0, .3, .6, .85, 1), q) for q in ((12, 22, 66, 150, 232), (16, 62, 148, 214, 248), (30, 108, 208, 246, 255))], -1); al = bd.copy(); mo = np.exp(-((X)**2/(.50**2)+((yb-1.0)/.045)**2)**3); c = c*(1-.0)+0; ell = st(1.02, .97, np.hypot(X/.565, (yb-1.0)/.055)); c = c*(1-ell[..., None])+bgr('2a160c')*(.6+.7*np.clip(-X+.2, 0, 1))[..., None]*ell[..., None]; al = np.maximum(al, ell)
    q = st(1.0, .92, np.hypot(X/.085, (yb-1.06)/.085)); c = c*(1-q[..., None])+bgr('8a5a26')*(.5+1.0*np.exp(-(((X+.03)/.03)**2+((yb-1.03)/.03)**2)))[..., None]*q[..., None]; al = np.maximum(al, q)
    rg = np.exp(-((np.hypot(X, Y+.735)-.105)/.030)**4); c = c*(1-rg[..., None])+bgr('9a6a2e')*(.7+.7*(X < 0))[..., None]*rg[..., None]; al = np.maximum(al, rg); g = cv2.GaussianBlur(al, (0, 0), 14)*(1-al)*.5; return np.clip(c*al[..., None]+bgr('ff9a3e')*(1-al[..., None]), 0, 255), np.maximum(al, g)
def pe_ji():      # 焼けた頁：罫の引かれた古い名簿。名は塗りつぶされ、縁が燃えている
    n, n2 = noise(512, 512, 6, 6, 5, 13), noise(512, 512, 40, 40, 3, 14); d = np.minimum.reduce([1-np.abs(X)/.74, 1-np.abs(Y)/.88])-.34*np.clip(n-.30, 0, 1)-.30*np.clip((X+Y)*.5+.10, 0, 1)*n; m = st(.0, .012, d); c = bgr('ead9b0')*(.80+.26*n[..., None]+.08*n2[..., None]); ln = (np.abs(((X*4.2+.5) % 1)-.5) > .475)*.45; c = c*(1-ln[..., None])+bgr('8a5a3a')*ln[..., None]; k = np.zeros((512, 512), np.float32); g = np.random.default_rng(3)
    for i in range(6):
        cx = int(256+(i-2.5)/4.2*256)
        for j in range(4): y0 = int(110+j*74+g.integers(-6, 6)); cv2.rectangle(k, (cx-15, y0), (cx+15, y0+54), 1., -1) if g.random() < .62 else [cv2.line(k, (cx+g.integers(-15, 0), y0+int(g.integers(4, 50))), (cx+g.integers(3, 16), y0+int(g.integers(4, 50))), .8, 3, cv2.LINE_AA) for _ in range(6)]
    k = cv2.GaussianBlur(k, (0, 0), 1.6)*(.72+.28*st(.25, .5, n2)); c = c*(1-k[..., None]*.92)+bgr('18121a')*k[..., None]*.92; by = st(.20, .02, d); c = c*(1-by[..., None]*.75)+bgr('6a3a18')*by[..., None]*.75; ch = st(.075, .015, d); c = c*(1-ch[..., None])+bgr('140c0a')*ch[..., None]; em = np.exp(-((d-.012)/.016)**2); c = c*(1-em[..., None])+bgr('ff8a34')*em[..., None]; g_ = cv2.GaussianBlur(m*em, (0, 0), 8)*(1-m)*.9; return np.clip(c*m[..., None]+bgr('ff6a24')*(1-m[..., None]), 0, 255), np.maximum(m, np.clip(g_, 0, 1))
if __name__ == '__main__':
    fude(); o = np.zeros((1024, 1024, 4), np.float32)
    for (c, a), (x0, y0) in ((kosha(), (0, 0)), (kane(), (0, 512)), (pe_ji(), (512, 512))): o[y0:y0+512, x0:x0+c.shape[1]] = np.dstack([c, a*255])
    cv2.imwrite(f'{O}/fx_yugane.png', np.clip(o, 0, 255).astype(np.uint8))
    if A_:
        im = [cv2.imread(f'{O}/{n}.png', -1).astype(np.float32) for n in ('fx_sl_yugane', 'fx_yugane')]; cv2.imwrite(A_[0], np.hstack([i[..., :3]*(i[..., 3:]/255)+np.array([46, 38, 34.])*(1-i[..., 3:]/255) for i in im]).astype(np.uint8))
