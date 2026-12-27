"""刀「轍」「八握」の筆跡と、火の車輪・轍・地割れ → art/rbx/ui/fx_sl_wadachi.png, fx_sl_yatsuka.png, fx_wa.png, fx_rut.png, fx_ware.png"""
import sys, math, os, numpy as np, cv2
sys.argv, A_ = sys.argv[:1], sys.argv[1:]
import rbx_fx as R_
from rbx_fx import field, env, grain, st, sheet, noise, O, H, W, K
R_.y, R_.x = np.mgrid[0:H*K, 0:W*K].astype(np.float32)/K
def rgba(n, c, a): cv2.imwrite(f'{O}/{n}.png', (np.dstack([c[..., ::-1], a]).clip(0, 1)*255+.5).astype(np.uint8))
def wadachi():      # 車輪の弧。外の縁は二重の輪、内へ折れた輻が並び、先が燃えて消える
    u, e = field(); t = env(u); r = np.random.default_rng(5); n = grain(u, e, 26, 40, 6); L, A = np.zeros_like(u), np.zeros_like(u)
    rim = np.exp(-np.clip(e, 0, 9)*58)*st(-.005, .003, e); w = .050*t; fel = st(.004, .010, e)*st(w+.012, w+.006, e); inn = np.exp(-((e-w-.010)/.0045)**2)*t**.5
    A = np.maximum(fel*.95, inn); L = np.maximum.reduce([rim, inn*.85, fel*(.10+.75*st(.62, .80, n))])
    for i in range(15):
        c = .06+.88*(i+.5)/15+r.uniform(-.008, .008); tq = float(env(np.float32(c))); ln = (.10+.22*tq)*r.uniform(.55, 1.12); s = (e-.05*tq)/ln; hw = .0062*(1-.35*np.clip(s, 0, 1))*(.6+.5*tq); v = (u-c-.012*np.clip(s, 0, 1))/hw; j = .10*(grain(u, e, 40, 90, 20+i)-.5)
        b = st(1.05, .75, np.abs(v))*(s > 0)*st(1.02, .92, s+j); hot = st(.35, 1.0, s)*(.6+.6*n); A = np.maximum(A, b*.95); L = np.maximum(L, b*(.14+.30*np.exp(-((v+.7)/.35)**2)+hot*.9)); q = np.hypot((u-c-.012)*1.55, (e-.05*tq-ln))/.030; L = np.maximum(L, np.exp(-q**1.5)*.55*tq)
    fire = st(.55, .82, grain(u+.03*np.sin(e*30), e, 9, 16, 9))*st(0, .10, e)*st(.42*t, .10, e)*t*.45; fire = fire*1.7; f = st(0, .10, t); sheet('fx_sl_wadachi', np.maximum(L, fire)*f, np.maximum(A, fire*.6)*f)
def yatsuka():      # 割れた岩の弧。荒い鉄の面に、琥珀のひびが走り、内の縁から欠けが飛ぶ
    u, e = field(); t = env(u, .6); r = np.random.default_rng(12); P = [(r.uniform(0, 1), r.uniform(-.02, .40)) for _ in range(120)]; D = np.full((2,)+u.shape, 9., np.float32); I = np.zeros(u.shape, np.int16)
    for i, (a, b) in enumerate(P): d = np.hypot((u-a)*1.55, e-b); m = d < D[0]; D[1] = np.where(m, D[0], np.minimum(D[1], d)); D[0] = np.where(m, d, D[0]); I[m] = i
    k = D[1]-D[0]; sh = np.array([r.uniform(.05, .34) for _ in P], np.float32)[I]; far = np.array([b for _, b in P], np.float32)[I]; keep = far < (.20+.10*r.random(len(P)).astype(np.float32)[I])*t+.005; gap = .004+.05*np.clip(far-.05, 0, 1); body = keep*st(gap, gap+.004, k)*st(-.003, .004, e); vein = np.exp(-np.clip(k-gap*.4, 0, 9)/.006)*keep*(e > 0)*st(.02, .10, e)*st(.42*t, .20*t, e)
    rim = np.exp(-np.clip(e, 0, 9)*46)*st(-.004, .003, e); n = grain(u, e, 40, 60, 3); f = st(0, .12, t); sheet('fx_sl_yatsuka', np.maximum.reduce([rim, vein*.95, body*sh*(.5+n), cv2.GaussianBlur(vein, (0, 0), 8)*.5])*f, np.maximum(body, vein*.8)*f)
def rut():      # 二筋の轍：焦げた溝の縁に、熾火が残る。縦=進む向き
    h, w = 1024, 512; y, x = np.mgrid[0:h, 0:w].astype(np.float32); a = np.zeros((h, w), np.float32); g = np.zeros_like(a); n, m = noise(h, w, 24, 12, 4, 1), noise(h, w, 60, 40, 3, 2); fade = st(0, .16, y/h)*st(1, .84, y/h)
    for c, s in ((.24, 3), (.76, 4)):
        v = (x/w-c-.012*(noise(h, 8, 7, 2, 3, s)[:, :1]-.5)*2)/.105; j = .30*(n-.5); a = np.maximum(a, st(1.05, .70, np.abs(v)+j)); ed = np.exp(-((np.abs(v)-.78+j*.7)/.13)**2); g = np.maximum(g, ed*st(.42, .72, m)*1.2+np.exp(-(np.abs(v)/.5)**2)*st(.66, .80, n)*.9)
        for i in range(26): yy = (i+.5)/26*h; g = np.maximum(g, np.exp(-((y-yy-6*np.sin(x*.1+i))/3.2)**2)*st(.8, .6, np.abs(v))*.35*(i % 3 > 0))      # 車輪の継ぎ目の跡
    g = np.clip(g, 0, 1); hz = cv2.GaussianBlur(g, (0, 0), 14)*.7; al = np.clip(a*.86+hz*.7, 0, 1)*fade; c = np.array((.05, .035, .03))*(1-g[..., None])+np.array((1, .40, .10))*np.maximum(g, hz)[..., None]+np.array((.2, .5, .4))*(g**4)[..., None]; rgba('fx_rut', c, al)
def ware():      # 地割れ：真ん中から走る黒い裂け目の底に、琥珀の光
    n = 1024; r = np.random.default_rng(21); d = np.zeros((n, n), np.float32); l = np.zeros_like(d)
    def go(p, a, w, ln, dep=0):
        p = np.array(p, float); L_ = 0
        while L_ < ln and w > .8:
            s = r.uniform(16, 38); a += r.normal(0, .34); q = p+s*np.array((math.cos(a), math.sin(a))); k = 1-L_/ln; cv2.line(d, tuple((p*16).astype(int).tolist()), tuple((q*16).astype(int).tolist()), 1., max(1, int(w*2.3*k+2)), cv2.LINE_AA, 4); cv2.line(l, tuple((p*16).astype(int).tolist()), tuple((q*16).astype(int).tolist()), .35+.65*k, max(1, int(w*.95*k+1)), cv2.LINE_AA, 4); p = q; L_ += s
            if dep < 2 and r.random() < .26: go(p, a+r.choice((-1, 1))*r.uniform(.5, 1.1), w*k*.55, (ln-L_)*.6, dep+1)
    for i in range(8): go((n/2, n/2), i*math.pi/4+r.uniform(-.2, .2), 15, 430)
    y, x = np.mgrid[0:n, 0:n]; f = st(1.0, .72, np.hypot(x-n/2, y-n/2)/(n/2)); hz = cv2.GaussianBlur(l, (0, 0), 16); core = cv2.GaussianBlur(l, (0, 0), 1.2); al = np.clip(d*.92+hz*.75, 0, 1)*f; c = np.array((.035, .03, .025))*(1-core[..., None])+np.array((1, .56, .13))*np.maximum(core, hz*1.1)[..., None]+np.array((.0, .32, .45))*(core**3)[..., None]; rgba('fx_ware', cv2.resize(c, (512, 512), interpolation=cv2.INTER_AREA), cv2.resize(al, (512, 512), interpolation=cv2.INTER_AREA))
def wheel():      # 燃える車輪。牛車の車輪（設計図の鍔と同じ：黒漆の輪・十二の輻・山形の金具）を、火が巻く
    n = 1024; y, x = np.mgrid[0:n, 0:n].astype(np.float32); X, Y = (x-n/2)/(n/2), (y-n/2)/(n/2); r_, th = np.hypot(X, Y), np.arctan2(Y, X); g = noise(n, n, 10, 10, 5, 3); gn = noise(256, 2048, 40, 60, 3, 4)[:, :1024]; gr = cv2.remap(np.hstack([gn, gn[:, ::-1]]), ((th/(2*np.pi)+.5)*2047).astype(np.float32), (np.clip(r_, 0, 1)*255).astype(np.float32), cv2.INTER_LINEAR)
    R0, R1 = .66, .50; A = np.zeros((n, n), np.float32); C_ = np.zeros((n, n, 3), np.float32); hot = np.zeros((n, n), np.float32)
    def put(m, c): C_[:] = C_*(1-m[..., None])+c*m[..., None]; A[:] = np.maximum(A, m)
    px = 2.2/n; box = lambda d, w: st(w+px, w-px, np.abs(d))
    for i in range(12):
        a = i*math.pi/6+.13; s = X*math.cos(a)+Y*math.sin(a); v = -X*math.sin(a)+Y*math.cos(a); m = box(v, .026-.006*s)*(s > .08)*(s < R1+.02); put(m, (np.array((.30, .155, .09))*(.55+.9*gr[..., None]))*(1-.55*st(-.02, .024, v))[..., None]); hot = np.maximum(hot, m*st(.22, .52, s)*st(.42, .60, g))
    m = st(R1-px, R1+px, r_)*st(R0+px, R0-px, r_); k = (r_-R1)/(R0-R1); put(m, np.array((.075, .062, .060))*(.6+.8*gr[..., None])+np.array((.30, .22, .17))*np.exp(-((k-.12)/.07)**2)[..., None]*.7+np.array((.30, .22, .17))*np.exp(-((k-.92)/.05)**2)[..., None]); hot = np.maximum(hot, m*np.exp(-np.abs(np.sin(g*13))*9)*st(.40, .62, gr)*1.1)
    for i in range(6):
        a = i*math.pi/3-.13; dd = np.angle(np.exp(1j*(th-a))); w = .16-.035*np.abs(np.cos((k-.5)*np.pi*2)); m = st(R1-.012-px, R1-.012+px, r_)*st(R0+.010+px, R0+.010-px, r_)*box(dd, w); put(m, np.array((.62, .43, .17))*(.50+.75*g[..., None])*(1.15-.5*st(.0, 1.0, np.abs(k-.35)))[..., None])
        for o in (-.09, 0, .09): put(st(.013+px, .013-px, np.hypot(X-.58*math.cos(a+o), Y-.58*math.sin(a+o))), np.array((.85, .64, .30)))
    put(st(.135+px, .135-px, r_), np.array((.52, .36, .15))*(.5+.9*g[..., None])*(1.2-3.2*np.abs(r_-.10))[..., None]); put(st(.062+px, .062-px, r_), np.array((.05, .04, .04))+0*g[..., None])
    hot = np.clip(hot, 0, 1); C_ = C_*(1-hot[..., None])+np.array((1., .42, .10))*hot[..., None]+np.array((.0, .35, .30))*(hot**3)[..., None]
    # 火：輪の外へ、回る向きに尾を引く舌
    F = np.zeros((n, n), np.float32); q = (r_-R0*.93)/(1.0-R0*.93); sw = th+np.clip(q, -.3, 1)*.62
    for k_, (fr, am, sd) in enumerate(((9, .9, 1), (16, .62, 2), (27, .42, 3))): z = noise(8, 2048, 1, fr, 2, sd)[4]; z = np.r_[z[:1024], z[:1024][::-1]]; l_ = np.interp(((sw/(2*np.pi)) % 1)*2047, np.arange(2048), z); ht = am*(.10+.90*st(.15, .90, l_)); F = np.maximum(F, st(ht, ht*.25, np.clip(q, 0, 9))*(q > -.25)*st(-.25, .05, q)*(.55+.45*st(.3, .7, gr)))
    F *= st(1.0, .90, r_); inner = np.exp(-((r_-R1)/.05)**2)*st(.35, .7, gr)*.55; F = np.maximum(F, inner*(r_ < R1+.02)); gl = np.exp(-np.clip(np.abs(r_-R0)/.20, 0, 9)**1.3)*.32*st(1, .86, r_)
    f = np.clip(F, 0, 1); fc = np.array((.80, .13, .03))*(1-f[..., None])+np.array((1., .62, .20))*f[..., None]+np.array((0., .3, .45))*(f**4)[..., None]; al = np.clip(np.maximum(f**.8, gl), 0, 1); c = C_*A[..., None]*(1-al[..., None]*.75)+fc*np.maximum(al-A*.25, 0)[..., None]; a = np.clip(1-(1-A)*(1-al), 0, 1); rgba('fx_wa', c/np.maximum(a, 1e-3)[..., None], a)
def moon():      # 朧月：薄雲に滲む、低い大きな月
    n = 768; y, x = np.mgrid[0:n, 0:n].astype(np.float32); X, Y = (x-n/2)/(n/2), (y-n/2)/(n/2); r_ = np.hypot(X, Y); r = np.random.default_rng(31)
    sm = lambda sx, sy: (lambda q: (q-q.mean())/q.std())(cv2.GaussianBlur(r.normal(0, 1, (n+400, n+400)).astype(np.float32), (0, 0), sigmaX=sx, sigmaY=sy)[200:-200, 200:-200])
    d = 1/(1+np.exp((r_-.38)*52)); sea = np.clip(sm(38, 32)*.5+sm(16, 14)*.22+.1, 0, 1); veil = 1/(1+np.exp(-(sm(120, 15)*.7+sm(46, 7)*.38-.35)*2.4)); hz = np.exp(-np.clip(r_-.34, 0, 9)*4.6)*np.clip((1-r_)*3.2, 0, 1); ring = np.exp(-((r_-.62)/.075)**2)*.13
    lum = d*(1-.24*sea)*(1-.50*veil); al = np.clip(np.maximum(d*(1-.38*veil), (hz*.62+ring)*(.72+.42*veil)), 0, 1); w = np.clip(d*(1-.3*veil), 0, 1)[..., None]
    c = np.array((1., .95, .86))*lum[..., None]*1.05*w+(np.array((.80, .70, .72))*(hz**.8)[..., None]*.75+np.array((.36, .32, .52))*(1-hz)[..., None]*.8)*(1-w)+np.array((.55, .47, .50))*(veil*d)[..., None]*.35; rgba('fx_tsuki', c, al)
if __name__ == '__main__':
    for f in (moon, wadachi, yatsuka, rut, ware, wheel):
        if not A_[1:] or f.__name__ in A_[1:]: f()
    if A_:
        bg = np.array((.16, .12, .10)); g = lambda n, s, z: (lambda q: cv2.resize((q[..., :3]*q[..., 3:]*np.array(s)+bg*(1-q[..., 3:])).astype(np.float32), z))(cv2.imread(f'{O}/{n}.png', -1).astype(np.float32)/255)
        cv2.imwrite(A_[0], (np.hstack([np.vstack([g('fx_sl_wadachi', (.45, .62, 1.), (800, 800)), g('fx_sl_yatsuka', (.35, .75, 1.), (800, 800))]), np.vstack([g('fx_wa', (1, 1, 1), (800, 800)), np.hstack([g('fx_rut', (1, 1, 1), (300, 800)), np.vstack([g('fx_ware', (1, 1, 1), (500, 500)), np.full((300, 500, 3), bg, np.float32)])])])]).clip(0, 1)*255).astype(np.uint8))
