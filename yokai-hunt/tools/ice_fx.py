"""刀「氷華」の斬撃の筆跡と、斬った所に咲く氷の椿、散る花びら → art/rbx/ui/fx_sl_hyoka.png, fx_hana.png, p_hanabira.png。椿の形と色は設計図 art/raw/hyoka_sword.jpg から"""
import sys, numpy as np, cv2
sys.argv, A_ = sys.argv[:1], sys.argv[1:]
import rbx_fx as R_
from rbx_fx import field, env, grain, st, sheet, noise, O, H, W, K
R_.y, R_.x = np.mgrid[0:H*K, 0:W*K].astype(np.float32)/K
def slash():      # 弧の内側へ、氷の羽が斜めに逆立つ。外の縁は薄い刃、割れ目が白く光る
    u, e = field(); t = env(u); r = np.random.default_rng(9); A, L = np.zeros_like(u), np.zeros_like(u)
    for i in range(46):
        c = .04+.92*(i+r.uniform(-.4, .4))/46; top = float(env(np.float32(c), .8)); big = i % 4 == 0; ln = (.05+(.34 if big else .17)*top)*r.uniform(.75, 1.15); s = e/ln; mid = c-(.10 if big else .055)*np.clip(s, 0, 1)*r.uniform(.7, 1.2)
        half = (.0135 if big else .0075)*np.where(s < .22, .55+2.05*np.clip(s, 0, 1), 1.28*(1-np.clip(s, 0, 1)))*(.5+.6*top); v = (u-mid)/np.maximum(half, 1e-5); f = st(1.08, .92, np.abs(v))*(e > -.002)*(s < 1); fc = np.where(v < 0, r.uniform(.30, .55), r.uniform(.62, .95))*(1-.35*np.clip(s, 0, 1))
        edge = np.exp(-((np.abs(v)-.9)/.14)**2)*.9+np.exp(-(v/.09)**2)*.8; A = np.maximum(A, f*.95); L = np.where(f > .5, np.maximum(L*.55, f*np.maximum(fc, edge)), L)
    n = grain(u, e, 26, 7, 4); crack = np.clip((np.abs(np.sin(n*21))-.93)*14, 0, 1)*st(.16, .02, e)*(e > 0); rim = np.exp(-np.clip(e, 0, 9)*46)*st(-.005, .003, e); body = st(-.004, .01, e)*st(.17*t+.01, .03, e)*.62; glow = cv2.GaussianBlur(L, (0, 0), 10)*.45
    sheet('fx_sl_hyoka', np.maximum.reduce([rim, L, glow, crack*.8, body*.5])*st(0, .10, t), np.maximum.reduce([A, body, rim])*st(0, .10, t))
def petal(n, seed, tip=1.):      # 一枚。上が先。根元は深い紅、先と縁は氷
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)/n; q = np.clip((.97-y)/.94, 0, 1); half = .44*np.where(q < .70, np.sin(np.pi*(.13+.62*q))**.8, np.sin(np.pi*(.13+.62*.70))**.8*np.clip(1-((q-.70)/.30)**1.7, 0, 1)**.8)*(1-.04*np.sin(q*19+seed)); v = (x-.5)/np.maximum(half, 1e-4)
    a = st(1.0, .95, np.abs(v))*(y < .97)*(y > .03); f1 = noise(n, n, 5, 30, 4, seed); fr = np.clip(st(.60, .98, q+.30*(f1-.5)+.16*v*v)*tip+st(.72, 1.02, np.abs(v)+.22*(f1-.5))*st(.25, .7, q)*.8*tip, 0, 1); vein = .5+.5*np.cos(v*17)
    red = np.stack([.13+.03*f1, .12+.05*f1, .72+.10*f1], -1)*(.55+.55*st(0, .75, q)[..., None])*(.84+.18*vein[..., None])*(1-.30*(v > 0)[..., None]*np.abs(v)[..., None]); ice = np.stack([1-.02*f1, .95-.08*f1, .84-.20*f1], -1)*(.80+.25*f1[..., None]); c = red*(1-fr[..., None])+ice*fr[..., None]
    c = c*(1-.35*np.exp(-(v/.06)**2)*(1-fr)*(q < .85))[..., None]; c = c+np.exp(-((np.abs(v)-.96)/.05)**2)[..., None]*.35*st(.1, .5, q)[..., None]; return np.dstack([np.clip(c, 0, 1), a]).astype(np.float32)
def hana(n=1024):
    o = np.zeros((n, n, 4), np.float32); c = n/2
    def lay(p, a, r0, r1, w, dim):
        m = p.shape[0]; ln = (r1-r0)*c; sx, sy = w*c/(m*.88), ln/(m*.94); M = np.array([[sx, 0, -m/2*sx], [0, sy, -m*.97*sy-r0*c]]); R = np.array([[np.cos(a), -np.sin(a)], [np.sin(a), np.cos(a)]]); T = R @ M; T[:, 2] += c
        q = cv2.warpAffine(p, T.astype(np.float32), (n, n), flags=cv2.INTER_AREA); al = q[..., 3:]; sh = cv2.GaussianBlur(al[..., 0], (0, 0), 14)[..., None]*.55*(1-al); o[..., :3] = o[..., :3]*(1-sh); o[..., :3] = o[..., :3]*(1-al)+q[..., :3]*dim*al; o[..., 3:] = np.maximum(o[..., 3:], al)
    for k, (m, r0, r1, w, ph, dim, tip) in enumerate(((8, .05, .97, .66, .2, .80, 1.), (7, .05, .76, .54, .55, .92, .9), (5, .04, .52, .42, .1, 1.04, .7))):
        for i in range(m): lay(petal(512, k*10+i, tip), 2*np.pi*i/m+ph, r0, r1*(1+.05*np.sin(i*2.7)), w, dim*(1-.10*np.sin(2*np.pi*i/m+ph)))
    cv2.circle(o_ := o[..., :3].copy(), (int(c), int(c)), int(c*.06), (.10, .30, .55), -1, cv2.LINE_AA); o[..., :3] = o_; cv2.circle(q_ := o[..., 3].copy(), (int(c), int(c)), int(c*.06), 1., -1, cv2.LINE_AA); o[..., 3] = q_
    for i in range(26):      # 金の蘂
        a = 2*np.pi*i/26; r = .155+.03*(i % 3); p, q = (int((c+np.cos(a)*c*.03)*16), int((c+np.sin(a)*c*.03)*16)), (int((c+np.cos(a)*c*r)*16), int((c+np.sin(a)*c*r)*16)); rgb, al = o[..., :3].copy(), o[..., 3].copy(); cv2.line(rgb, p, q, (.22, .52, .82), 6, cv2.LINE_AA, 4); cv2.circle(rgb, q, 13*16, (.14, .42, .72), -1, cv2.LINE_AA, 4); cv2.circle(rgb, (q[0]-48, q[1]-48), 7*16, (.55, .86, 1.), -1, cv2.LINE_AA, 4); o[..., :3] = rgb
    return cv2.resize(o, (512, 512), interpolation=cv2.INTER_AREA)
if __name__ == '__main__':
    slash(); h = hana(); pt = cv2.resize(petal(512, 3), (128, 128), interpolation=cv2.INTER_AREA); cv2.imwrite(f'{O}/fx_hana.png', (np.clip(h, 0, 1)*255).astype(np.uint8)); cv2.imwrite(f'{O}/p_hanabira.png', (np.clip(pt, 0, 1)*255).astype(np.uint8))
    if A_:
        i = cv2.resize(cv2.imread(f'{O}/fx_sl_hyoka.png', -1), (900, 900)).astype(np.float32)/255; g = lambda q: q[..., :3]*q[..., 3:]+np.array((.36, .30, .26))*(1-q[..., 3:]); b = np.zeros((900, 520, 3), np.float32)+np.array((.36, .30, .26), np.float32); b[:512, :512] = g(h); b[560:688, 60:188] = g(pt); cv2.imwrite(A_[0], (np.hstack([g(i), b])*255).clip(0, 255).astype(np.uint8))
