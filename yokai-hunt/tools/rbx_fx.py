"""新しい四振りの、斬撃の筆跡と散り物を計算で描く。上半分=光 下半分=墨。python tools/rbx_fx.py [見本.jpg]
濡羽=逆立つ羽 山颪=七枚の扇骨 水鏡=砕ける波 夜泣き=四筋の鉤爪"""
import os, sys, numpy as np, cv2
O = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/art/rbx/ui'
def save(n, a, g=None): g = np.ones_like(a) if g is None else g; cv2.imwrite(f'{O}/{n}.png', (np.dstack([np.clip(g, 0, 1)]*3+[np.clip(a, 0, 1)])*255).astype(np.uint8))
def noise(h, w, fy, fx, o=4, seed=0):
    r = np.random.default_rng(seed); z = np.zeros((h, w), np.float32); k = 1.
    for i in range(o): z += k*cv2.resize(r.random((max(2, int(fy*2**i)), max(2, int(fx*2**i)))).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC); k *= .5
    z -= z.min(); return z/z.max()
st = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
H, W, K = 512, 1024, 2
y, x = np.mgrid[0:H*K, 0:W*K].astype(np.float32)/K
def field(cy=1.16, ry=1.06, rx=.475, cx=.5):      # u: 弧に沿って 0→1、e: 外の縁から内へ（外径=1）
    dx, dy = (x-W*cx)/(W*rx), (y-H*cy)/(H*ry); r = np.hypot(dx, dy); return np.clip(np.arctan2(-dx, -dy)/(np.pi*.5)*-.5+.5, 0, 1), 1-r
def grain(u, e, fy, fx, seed): return cv2.remap(noise(256, 1024, fy, fx, 3, seed), (u*1023).astype(np.float32), (np.clip(e/.5, 0, 1)*255).astype(np.float32), cv2.INTER_LINEAR)
env = lambda u, p=.75: np.clip(np.sin(np.pi*np.clip(u*1.04-.02, 0, 1)), 0, 1)**p
down = lambda a: cv2.resize(np.clip(a, 0, 1).astype(np.float32), (W, H), interpolation=cv2.INTER_AREA)
FADE = st(0, .07, y/H)*st(0, .05, x/W)*st(0, .05, 1-x/W)*st(0, .16, 1-y/H)      # 絵の端で切れないように
def sheet(n, l, k): save(n, np.vstack([down(l*FADE), down(k*FADE)]))

# 濡羽：弧の内側へ、羽が一枚ずつ逆立つ
u, e = field(); t = env(u); N = 13
def quills(wide, seed):
    A, L = np.zeros_like(u), np.zeros_like(u); r = np.random.default_rng(seed)
    for i in range(N):
        c = (i+.4)/N; top = float(env(np.float32(c), .8)); ln = (.13+.27*top)*r.uniform(.86, 1.12); s = np.clip(e/ln, 0, 1); mid = c-.085*s**1.35; half = (.030+.012*top)*wide*np.clip(np.sin(np.pi*np.clip(.16+.84*s, 0, 1)), 0, 1)**.75*(.5+.5*top)
        v = (u-mid)/np.maximum(half, 1e-4); f = st(1.0, .88, np.abs(v)+.16*st(.62, .70, np.sin(s*17+i*2.1)*np.sin(s*7+i))*st(.4, 1, np.abs(v)))*(e > -.004)*st(1, .97, s)
        barb = .5+.5*np.sin((s*150+np.abs(v)*24)); A = np.maximum(A, f*(.90+.10*barb)); L = np.maximum(L, f*(np.exp(-(v/.10)**2)*.95*(1-.6*s)+.34*st(.55, .98, v)*(.6+.4*barb)+.10*(1-s)))
    return A, L
A, L = quills(1.25, 3); rim = np.exp(-np.clip(e, 0, 9)*62)*st(-.006, .004, e)*st(0, .12, t); glow = np.exp(-np.abs(np.minimum(e, 0))*26)*(e < 0)*.28*st(0, .4, t)
sheet('fx_sl_nureba', np.maximum(rim, L)*st(0, .1, t)+glow, np.maximum(A, st(-.004, .003, e)*st(.05*t+.012, .03*t+.006, e)))

# 山颪：七枚の扇骨が、同じ軸で一度に薙ぐ。骨ごとに長さが違い、隙間を風が抜ける
L = np.zeros_like(u); A = np.zeros_like(u)
for i in range(7):
    a0, a1 = .02+.030*i, .985-.055*i; q = np.clip((u-a0)/(a1-a0), 0, 1); w = (.030, .046, .026, .052, .030, .040, .022)[i]*np.clip(np.sin(np.pi*q), 0, 1)**.7*(.25+.95*st(0, .75, q)); c = .012+(0, .058, .128, .176, .262, .318, .400)[i]*st(-.25, .85, q)**1.3+.010*np.sin(q*5+i*2)*(i > 0); v = (e-c)/np.maximum(w, 1e-4); g = grain(u, e, 60, 4, 20+i)
    b = st(-.05, .06, v)*st(1.0, .80, v+.35*(g-.5)); A = np.maximum(A, b*st(.16, .42, g+.45*(1-q)+.12)*(w > .002)); L = np.maximum(L, (np.exp(-np.abs(v-.04)*9)*(1-.07*i)+.32*b*st(.45, .8, g))*(w > .002))
g = grain(u, e, 40, 2, 40); wind = st(.60, .84, g)*st(.66*st(0, .8, u)+.02, .30*st(0, .8, u), e)*st(.0, .05, e)*t*.5; glow = np.exp(-np.abs(np.minimum(e, 0))*22)*(e < 0)*.3*st(0, .3, t)
sheet('fx_sl_yamaoroshi', np.maximum(L, wind)+glow, np.maximum(A, wind*.7))

# 水鏡：外へ砕ける波。面には光の網、縁に泡と飛沫
r = np.random.default_rng(9); crest = .028*(grain(u, e*0, 3, 26, 50)-.35)*st(.15, .8, u); E = e+crest*t; wd = .30*t*(.35+.65*st(0, .7, u)); d = E/np.maximum(wd, 1e-3)
n1 = grain(u+.05*np.sin(e*22), e, 12, 11, 51); n2 = grain(u*.96, e, 20, 7, 52); net = np.maximum(np.exp(-np.abs(n1-.5)*42), .7*np.exp(-np.abs(n2-.46)*46))*st(.25, .6, grain(u, e, 5, 9, 55)+.15); body = st(-.03, .02, d)*st(1.0, .55, d+.35*(grain(u, e, 9, 14, 53)-.5)); foam = np.exp(-np.clip(d, 0, 9)*11)*st(-.04, .01, d)*(.65+.5*grain(u, e, 40, 90, 54))
drop = np.zeros((H*K, W*K), np.float32)
for _ in range(230):
    q = r.beta(2.6, 1.5); rr = 1+abs(r.normal(0, .045))*np.sin(np.pi*q)+(-.02 if r.random() < .3 else .012); th = (q-.5)*np.pi; px, py = W*.5+np.sin(th)*rr*W*.475, H*1.16-np.cos(th)*rr*H*1.06; z = max(.8, r.gamma(1.5, 1.25))*(1.5-(rr-1)*7 if rr > 1 else 1)
    if z > .5: cv2.ellipse(drop, (int(px*K), int(py*K)), (int(max(1, z*K*r.uniform(1, 2.1))), int(max(1, z*K))), float(np.degrees(th)), 0, 360, 1, -1, cv2.LINE_AA)
sheet('fx_sl_mizukagami', np.maximum.reduce([foam, body*(net*.80+.12), drop*.95])*st(0, .06, t), np.maximum(body*(.70+.25*net), drop*.35)*st(0, .06, t))

# 夜泣き：四筋の鉤爪。間を空けて裂け、棘と糸を引く
L = np.zeros_like(u); A = np.zeros_like(u); r = np.random.default_rng(4)
for i, (c0, a0, a1, w0) in enumerate(((.012, .13, .90, .036), (.100, .00, .99, .072), (.222, .06, .95, .058), (.318, .22, .80, .030))):
    q = np.clip((u-a0)/(a1-a0), 0, 1); jag = .012*(grain(u, e*0, 3, 60, 60+i)-.5); w = w0*np.clip(np.sin(np.pi*np.clip(q, 0, 1)**1.5), 0, 1)**1.1; v = (e-c0*(1.12-.42*q**2)-.012+jag*st(.05, .3, q))/np.maximum(w, 1e-4); b = st(-.52, -.40, v)*st(.52, .36, v)*(w > .0015)
    A = np.maximum(A, b); L = np.maximum(L, (np.exp(-np.abs(v+.40)*13)+.55*np.exp(-np.abs(v-.30)*9)*st(.3, .7, grain(u, e, 5, 40, 70+i)))*(w > .0015))
    for _ in range(9):      # 逆棘
        c = a0+(a1-a0)*r.uniform(.22, .9); s = (e-c0*(1.12-.42*u**2)-w0*.3)/r.uniform(.028, .062); m = c+.018*np.clip(s, 0, 1); f = st(1, .5, np.abs(u-m)/np.maximum(.0062*(1-s), 1e-4))*(s > 0)*(s < 1); A = np.maximum(A, f); L = np.maximum(L, f*.45)
    for _ in range(3): c = a0+(a1-a0)*r.uniform(.3, .85); f = np.exp(-((u-c-.004*np.sin(e*60))/.0011)**2)*(e > c0)*(e < c0+r.uniform(.12, .30)); L = np.maximum(L, f*.6)
sheet('fx_sl_yonaki', L, A)

# 九尾：弧から九つの尾が流れ、先は狐火になってほどける
L = np.zeros_like(u); A = np.zeros_like(u); r = np.random.default_rng(12); fl = grain(u, e, 5, 16, 80)
for i in range(9):
    a0 = .10+.100*i; ln = .20+.30*np.sin(np.pi*(i+.9)/10)**.7*r.uniform(.92, 1.08); q = np.clip((e+.004)/ln, 0, 1.03); mid = a0-.175*q**1.2+.022*np.sin(q*4.6+i*1.9)*q; w = .062*np.clip(np.sin(np.pi*np.clip(q**.8*.82+.16, 0, 1)), 0, 1)**.9*(1-.25*q)+1e-4
    v = (u-mid+.010*(fl-.5)*q)/w; ph = r.uniform(0, 6, 5); hair = sum(np.exp(-((v-(-.78+.39*j)*(1-.55*q)-.10*np.sin(q*5+ph[j]))/(.050+.05*q))**2)*(.95-.12*abs(j-2)) for j in range(5))      # 毛の筋は、根元から先まで流れる五本
    tip = st(1.0, .80, q+.16*np.abs(v)); b = st(1.0, .55, np.abs(v))*(e > -.004)*tip; A = np.maximum(A, b*(.80-.25*q)); L = np.maximum(L, b*(.26*(1-.3*q)+.62*np.clip(hair, 0, 1)*st(0, .12, q)+.55*st(.50, .95, q)*(1-np.abs(v))))
glow = cv2.GaussianBlur(L, (0, 0), 14)*.55; rim = np.exp(-np.clip(e, 0, 9)*46)*st(-.006, .004, e)*st(0, .12, t); L = np.maximum(L, glow*st(-.02, .02, e))
sheet('fx_sl_kyubi', np.maximum(rim, L*st(0, .10, t)), np.maximum(A, rim)*st(0, .10, t))

# 機織：張りつめた糸が何本も並んで走り、内側に巣の目が渡る
L = np.zeros_like(u); A = np.zeros_like(u); r = np.random.default_rng(21)
for i in range(15):
    a0, a1 = r.uniform(0, .16), r.uniform(.84, 1.); q = np.clip((u-a0)/(a1-a0), 0, 1); c = (.004+.024*i)*(np.clip(np.sin(np.pi*q), 0, 1)**.55*.75+.25)+.004*np.sin(q*9+i); on = (u > a0)*(u < a1)*np.clip(np.sin(np.pi*q), 0, 1)**.5; f = np.exp(-((e-c)/(.0052 if i % 5 == 0 else .0026))**2)*on; L = np.maximum(L, f*(1. if i % 5 == 0 else .72)); A = np.maximum(A, f)
for i in range(22):      # 渡る糸。弓なりに垂れる
    a0 = .07+.041*i+r.uniform(-.008, .008); q = np.clip(e/.35, 0, 1); d = u-a0-.009*np.abs(np.sin(q*np.pi*5))-.055*q; f = np.exp(-(d/.0016)**2)*(e > 0)*(e < .35*t**.8); L = np.maximum(L, f*.62*(1-.5*q)); A = np.maximum(A, f*.8)
body = st(-.004, .02, e)*st(.36*t**.7+.02, .10, e)*(.20+.30*grain(u, e, 60, 5, 90)); rim = np.exp(-np.clip(e, 0, 9)*60)*st(-.006, .004, e); glow = cv2.GaussianBlur(L, (0, 0), 9)*.6
sheet('fx_sl_hataori', np.maximum.reduce([rim, L, glow])*st(0, .10, t), np.maximum.reduce([A, body, rim])*st(0, .10, t))

# 羽：一枚。軸と羽枝、少しの裂け
n = 512; y, x = np.mgrid[0:n, 0:n].astype(np.float32)/n; q = np.clip((y-.05)/.90, 0, 1); cx = .5+.09*np.sin(q*2.5)-.04; half = np.where(x < cx, .115, .165)*st(0, .42, q)**.55*st(.87, .60, q)**.8*(y > .05); v = np.abs(x-cx)/np.maximum(half, 1e-4)
s = np.sin((q*1.0+np.abs(x-cx)*1.5)*150); rag = np.zeros_like(q)
for c, k in ((.30, 1), (.52, -1), (.63, 1)): rag = np.maximum(rag, st(.016, .004, np.abs(q-c+np.abs(x-cx)*.8))*((x-cx)*k > .02))
vane = st(1.0, .93, v+.03*s)*(1-rag)*(y > .055); shaft = st(.010*(1.1-q*.5), .006*(1.1-q*.5), np.abs(x-cx))*(q > .02)*(q < .995); g = .26+.16*(s*.5+.5)+.20*st(.5, 1, v)+.45*np.exp(-((np.abs(x-cx)-.05)/.02)**2)*(x > cx); g = np.maximum(g, shaft*.9)
save('p_feather', cv2.resize(np.maximum(vane, shaft), (256, 256), interpolation=cv2.INTER_AREA), cv2.resize(g, (256, 256), interpolation=cv2.INTER_AREA))

# 鴉：羽ばたきの16コマ。斜め前から見た黒い影
def crow(p, n=256, z=4):
    a = np.zeros((n*z, n*z), np.float32); c = n*z; P = lambda *q: np.array([[(.5+X)*c, (.5-Y)*c] for X, Y in q], np.float32)
    def curve(q, m=14): q = P(*q); o = []; [o.append(.5*((2*q[i])+(-q[i-1]+q[i+1])*t+(2*q[i-1]-5*q[i]+4*q[i+1]-q[(i+2) % len(q)])*t*t+(-q[i-1]+3*q[i]-3*q[i+1]+q[(i+2) % len(q)])*t**3)) for i in range(-1, len(q)-1) for t in np.linspace(0, 1, m, endpoint=False)]; return np.array(o)
    fill = lambda q: cv2.fillPoly(a, [np.round(q*16).astype(np.int32)], 1, cv2.LINE_AA, 4)
    f = np.sin(2*np.pi*p); fold = .5-.5*np.cos(2*np.pi*(p-.55)); by = -.025*f
    fill(curve([(.205, .055+by), (.15, .085+by), (.06, .06+by), (-.07, .035+by), (-.13, .0+by), (-.05, -.045+by), (.07, -.035+by), (.15, .012+by)])); fill(P((.19, .082+by), (.275, .042+by), (.19, .036+by)))      # 胴・頭・嘴
    for k in range(-2, 3): fill(P((-.09, .020+by), (-.26-.012*(2-abs(k)), -.030+by+k*.024), (-.255, -.042+by+k*.024), (-.09, -.012+by)))      # 尾
    for sd, sc in ((1, 1.), (-1, .80)):      # 手前と奥の翼
        r0 = np.array([.045 if sd > 0 else .075, .035+by]); a1 = (.95*f+.18)*(1 if sd > 0 else .92)+(0 if sd > 0 else .22); a2 = a1-.75*fold*1.1-.12; l1, l2 = .225*sc, .30*sc*(1-.26*fold); dr = lambda t: np.array([-.34*np.cos(t)*(1 if sd > 0 else -.55), np.sin(t)]); el = r0+dr(a1)*l1; tp = el+dr(a2)*l2
        ch = np.array([-.125*sc, -.02]); fill(curve([tuple(r0+[.035, .0]), tuple(el+[.022, .012]), tuple(tp), tuple(el+ch*.95), tuple(r0+ch*.9)]))
        for j in range(6): b = el+(tp-el)*(.25+.15*j); o = dr(a2-.10+.09*j)*.105*sc*(.55+.12*j)+ch*(1.15-.17*j); nrm = np.array([-o[1], o[0]]); nrm = nrm/np.hypot(*nrm)*.010*sc; fill(P(tuple(b+nrm), tuple(b+o*1.0), tuple(b-nrm)))
    return cv2.resize(a, (n, n), interpolation=cv2.INTER_AREA)
F = [crow(i/16) for i in range(16)]; save('fx_crow', np.vstack([np.hstack(F[j*4:j*4+4]) for j in range(4)]))
if len(sys.argv) > 1:
    t = []
    for k in ('fx_sl_nureba', 'fx_sl_yamaoroshi', 'fx_sl_mizukagami', 'fx_sl_yonaki', 'fx_sl_hataori', 'fx_sl_kyubi', 'fx_crow', 'p_feather'): i = cv2.imread(f'{O}/{k}.png', -1).astype(np.float32); i = cv2.resize(i, (640, 640), interpolation=cv2.INTER_AREA); a = i[..., 3:]/255; t.append((i[..., :3]*a*(0 if k == 'fx_crow' else 1)+np.array([110., 96, 84])*(1-a)).astype(np.uint8))
    cv2.imwrite(sys.argv[1], np.vstack([np.hstack(t[:3]), np.hstack(t[3:6])]))
