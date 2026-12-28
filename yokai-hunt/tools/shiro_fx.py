"""刀「無縁」「白障」の筆跡と、障子・影の手 → art/rbx/ui/fx_sl_muen.png, fx_sl_shirasawari.png, fx_shoji.png, fx_te.png
影の手は、体の雛形の左手を開いて、輪郭だけを黒く塗ったもの（肌の絵は使わない）"""
import sys, math, os, numpy as np, cv2
sys.argv, A_ = sys.argv[:1], sys.argv[1:]
import rbx_fx as R_
from rbx_fx import field, env, grain, st, sheet, noise, O, H, W, K
R_.y, R_.x = np.mgrid[0:H*K, 0:W*K].astype(np.float32)/K
def rgba(n, c, a): cv2.imwrite(f'{O}/{n}.png', (np.dstack([c[..., ::-1], a]).clip(0, 1)*255+.5).astype(np.uint8))
def muen():      # 背骨の弧。外の縁は刃、内側に背骨が並び、棘突起が内へ立つ。継ぎ目から鬼火が漏れる
    u, e = field(); t = env(u, .7); n = grain(u, e, 30, 60, 3); L, A = np.zeros_like(u), np.zeros_like(u); N = 17
    rim = np.exp(-np.clip(e, 0, 9)*54)*st(-.005, .003, e); steel = st(-.003, .004, e)*st(.085*t+.004, .075*t, e); L = np.maximum(rim, steel*(.10+.30*st(.5, .8, n))); A = np.maximum(A, steel)
    for i in range(N):
        c = .05+.90*(i+.5)/N; q = float(env(np.float32(c), .7))+1e-3; hw = .45*.90/N; v = (u-c)/hw; b0, b1 = .088*q, .165*q; k = np.clip((e-b0)/max(b1-b0, 1e-4), 0, 1); w = .92-.34*np.clip(np.sin(np.pi*k), 0, 1)**1.2      # 胴：上下が張り、中がくびれる
        body = st(w+.08, w-.02, np.abs(v))*st(b0-.004, b0+.004, e)*st(b1+.004, b1-.004, e); s = np.clip((e-b1)/(.135*q+.001), 0, 1); vv = v+.9*s*s; sp = st(.46*(1-.45*s)+.08, .46*(1-.45*s)-.04, np.abs(vv))*(e > b1-.004)*st(1., .9, s)
        m = np.maximum(body, sp); shade = .30+.55*np.exp(-((v+.35)/.42)**2)*(.6+.6*n)+.25*np.exp(-((k-.08)/.12)**2)*body; A = np.maximum(A, m); L = np.maximum(L, m*shade*.80)
        g = np.exp(-(np.hypot((u-c-hw)*2.2, (e-(b0+b1)/2)*.8)/.030)**1.4)*q; L = np.maximum(L, g*.95); A = np.maximum(A, g*.4)
    wisp = st(.60, .86, grain(u+.05*np.sin(e*22), e, 7, 18, 9))*st(.12*t, .24*t, e)*st(.52*t, .28*t, e)*.5; f = st(0, .10, t); sheet('fx_sl_muen', np.maximum(L, wisp)*f, np.maximum(A, wisp*.4)*f)
def shira():      # 障子の弧。格子の桟が弧に沿って走り、内の縁は破れた紙。桟の間から灯りが射す
    u, e = field(); t = env(u, .6); n = grain(u, e, 30, 50, 5); r = np.random.default_rng(4); d = .20*t; tear = .045*t*(noise(8, 2048, 1, 34, 3, 7)[4][(u*2047).astype(int)]-.5)*2+.03*t*(noise(8, 2048, 1, 9, 2, 8)[4][(u*2047).astype(int)]-.5)*2
    pap = st(-.002, .003, e)*st(d+tear+.004, d+tear-.004, e); rim = np.exp(-np.clip(e, 0, 9)*52)*st(-.005, .003, e); grid = np.zeros_like(u); xs = []; c = .03
    for i, g in enumerate((.018, .018, .018, .070, .022, .070, .022, .018, .018, .080, .024, .080, .018, .018, .024, .075, .018, .018, .018, .06, .02, .06, .02)): c += g; xs.append(c)
    for c in xs: grid = np.maximum(grid, st(.0030, .0018, np.abs(u-c)))
    for k in (.0, .30, .62): grid = np.maximum(grid, st(.0062, .0038, np.abs(e-k*d-.012*t)))
    grid *= st(-.002, .002, e)*st(d*1.12+tear, d*1.12+tear-.006, e); light = pap*(.42+.42*np.exp(-((e/np.maximum(d, 1e-3)-.4)/.5)**2))*(.8+.35*n); f = st(0, .10, t); L = np.maximum(light*(1-grid*.96), rim); A = np.maximum(pap*.42, grid)
    glow = np.exp(-np.clip(e-d-tear, 0, 9)*16)*(e > d+tear)*.30*t; sheet('fx_sl_shirasawari', np.maximum(L, glow)*f, np.maximum(A, rim*.6)*f)
def shoji():      # 破れ障子一枚。設計図の刀身と同じ、黒鉄の細い桟と、灯りの透ける紙。幅 512 高さ 1024
    w, h = 512, 1024; y, x = np.mgrid[0:h, 0:w].astype(np.float32); n, f = noise(h, w, 10, 5, 5, 1), noise(h, w, 90, 45, 3, 2); fib = noise(h, w, 14, 120, 3, 3)
    lit = np.exp(-(((x-w*.5)/(w*.46))**2+((y-h*.46)/(h*.40))**2)); P = np.array((1., .70, .36))*(.42+.72*lit)[..., None]*(.80+.26*n+.10*fib)[..., None]+np.array((.0, .16, .22))*(lit**2)[..., None]; P *= (1-.35*st(.62, .80, n)*(1-lit*.6))[..., None]
    al = np.full((h, w), .96, np.float32); r = np.random.default_rng(6)
    for cx, cy, rr in ((388, 176, 40), (300, 720, 34), (206, 486, 15), (124, 890, 30)):      # 破れ：不揃いに裂け、縁がめくれて明るい
        m = np.zeros((h, w), np.uint8); q = [(cx+rr*k*math.cos(a), cy+rr*k*1.25*math.sin(a)) for a, k in ((2*math.pi*i/11+r.normal(0, .16), r.choice((.55, .72, .95, 1.25))*r.uniform(.85, 1.15)) for i in range(11))]; cv2.fillPoly(m, [(np.array(q)*16).astype(np.int32)], 255, cv2.LINE_AA, 4); m = m.astype(np.float32)/255; ed = np.clip(cv2.GaussianBlur(m, (0, 0), 5)*2, 0, 1)*(1-m)
        P = P*(1+.55*ed[..., None])*(1-m[..., None]); al = al*(1-m*.80); cv2.polylines(P, [np.array([(cx+rr*.6, cy), (cx+rr*1.5, cy+rr*.9), (cx+rr*1.7, cy+rr*2.0)], np.int32)], False, (.34, .20, .09), 2, cv2.LINE_AA)
    G = np.zeros((h, w), np.float32); bar = lambda q, c, b: st(b+1, b-1, np.abs(q-c)); inside = (x > 28)*(x < w-28)*(y > 28)*(y < h-28)
    for c, on in ((92, 0), (150, 1), (256, 1), (362, 1), (420, 0)): G = np.maximum(G, bar(x, c, 4.2)*inside*(1 if on else (y < 250)+(y > 780)))
    for c in (84, 140, 196, 250, 420, 470, 640, 780, 834, 890, 946): G = np.maximum(G, bar(y, c, 4.2)*inside)
    sh = cv2.GaussianBlur(G, (0, 0), 5); P = P*(1-.45*sh[..., None]); fr = 1-st(20, 24, x)*st(20, 24, w-1-x)*st(20, 24, y)*st(20, 24, h-1-y); G = np.maximum(G, fr); D = np.array((.050, .046, .050))*(.7+1.1*f+.4*n)[..., None]+np.array((.16, .10, .05))*(lit*np.exp(-np.abs(sh-.45)*9))[..., None]*(1-fr)[..., None]
    c = P*(1-G[..., None])+D*G[..., None]; rgba('fx_shoji', c, np.maximum(al, G))
def te():      # 影の手：四つ。腕の付け根は闇に溶ける。指先が上。1 マス 512
    import body_base as B
    V, F, uv, UV, Wt, H5 = B.rig(); sk = B.Skin(V, Wt, H5, None); ids = [i for i, n in enumerate(B.NAMES) if n.endswith('L') and n[:-1].rstrip('123') in ('Hand', 'Thumb', 'Index', 'Middle', 'Ring', 'Pinky', 'Wrist')]; fo = [i for i, n in enumerate(B.NAMES) if n in ('ForearmL', 'FTwistL')]; keep = Wt[:, [i for i, n in enumerate(B.NAMES) if n.endswith('L') and any(k in n for k in ('Hand', 'Thumb', 'Index', 'Middle', 'Ring', 'Pinky', 'Wrist', 'Forearm', 'FTwist'))]].sum(1) > .5
    pose = [dict(Thumb=(-34, 4, 4, 2, 0), Index=(9, 2, 6, 4), Middle=(2, -2, 5, 3), Ring=(-6, 3, 7, 5), Pinky=(-15, 6, 9, 6)), dict(Thumb=(-32, 6, 12, 10, 0), Index=(13, 6, 14, 10), Middle=(4, 9, 20, 14), Ring=(-7, 8, 16, 12), Pinky=(-19, 6, 14, 10))      # 中指だけが立って見える形にしない
       ,
        dict(Thumb=(-42, 0, 2, 0, 0), Index=(14, -4, 2, 2), Middle=(4, -6, 2, 2), Ring=(-9, -2, 2, 2), Pinky=(-22, 2, 4, 2)), dict(Thumb=(-28, 8, 24, 20, 0), Index=(11, 22, 50, 34), Middle=(2, 12, 44, 34), Ring=(-8, 20, 50, 34), Pinky=(-19, 8, 30, 24))]
    out = np.zeros((1024, 1024), np.float32); d = B.nz(H5.J['Middle'][0]-B.J['HandL']); up = B.nz(H5.up['Middle']-d*(H5.up['Middle']@d)); sd = np.cross(d, up)
    for k, g in enumerate(pose):
        D = {n: np.eye(3) for n in B.NAMES}; P = {n: np.array(sk.rest(n), float) for n in B.NAMES}; long_ = 1.34; sk.fingers(D, P, 'L', g); X = sk.skin(D, P); q = X-B.J['HandL']; a, b = q@d, q@sd; f0 = float(H5.J['Middle'][0]@d-B.J['HandL']@d); a = np.where(a > f0, f0+(a-f0)*long_, a); ang = math.radians((-9, 12, 4, -15)[k]); a, b = a*math.cos(ang)-b*math.sin(ang), a*math.sin(ang)+b*math.cos(ang)
        s = 1900/float(a[keep].max()+95); im = np.zeros((2048, 2048), np.uint8); p = np.c_[1024+(b if k % 2 else -b)*s, 2048-(a+95)*s]
        for t in F:
            t = [v for v in t if v >= 0]
            if keep[t].all(): cv2.fillPoly(im, [(p[t]*16).astype(np.int32)], 255, cv2.LINE_8, 4)
        im = cv2.morphologyEx(im, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)); m = cv2.resize(im, (512, 512), interpolation=cv2.INTER_AREA).astype(np.float32)/255; y, x = np.mgrid[0:512, 0:512]/511.; m = np.maximum(cv2.GaussianBlur(m, (0, 0), 1.6)*.92, cv2.GaussianBlur(m, (0, 0), 9)*.45)*st(1.0, .66, y)*st(0, .02, y)*st(0, .03, x)*st(0, .03, 1-x); out[k//2*512:k//2*512+512, k % 2*512:k % 2*512+512] = m
    rgba('fx_te', np.zeros((1024, 1024, 3))+np.array((.045, .030, .028)), out)
if __name__ == '__main__':
    for f in (muen, shira, shoji, te):
        if not A_[1:] or f.__name__ in A_[1:]: f()
    if A_:
        bg = np.array((.16, .12, .10)); g = lambda n, s, z, bg=bg: (lambda q: cv2.resize((q[..., :3]*q[..., 3:]*np.array(s)+bg*(1-q[..., 3:])).astype(np.float32), z))(cv2.imread(f'{O}/{n}.png', -1).astype(np.float32)/255)
        cv2.imwrite(A_[0], (np.hstack([g('fx_sl_muen', (.95, .95, .45), (700, 800)), g('fx_sl_shirasawari', (.45, .78, 1.), (700, 800)), g('fx_shoji', (1, 1, 1), (400, 800)), g('fx_te', (1, 1, 1), (800, 800), np.array((.4, .65, .9)))]).clip(0, 1)*255).astype(np.uint8))
