"""刀「紅蓮の刀」の筆跡と傷 → art/rbx/ui/fx_sl_guren.png（太刀の弧）, fx_hibi.png（地を走る溶岩のひび）, fx_kizu.png（溶けた斬り傷）, fx_tsume.png（鬼の爪あと）"""
import sys, math, numpy as np, cv2
sys.argv, A_ = sys.argv[:1], sys.argv[1:]
import rbx_fx as R_
from rbx_fx import field, env, grain, st, sheet, noise, O, H, W, K
from honoo_fx import pal
R_.y, R_.x = np.mgrid[0:H*K, 0:W*K].astype(np.float32)/K
def save(n, c, a): cv2.imwrite(f'{O}/{n}.png', np.dstack([c, np.clip(a, 0, 1)*255]).clip(0, 255).astype(np.uint8))
def cells(X, Y, n, seed, jit=.05):      # 割れた岩の継ぎ目までの近さ
    r = np.random.default_rng(seed); P = r.uniform([X.min(), Y.min()], [X.max(), Y.max()], (n, 2)); h, w = X.shape; dx, dy = (noise(h, w, 9, 9*w/h, 3, seed+1)-.5)*jit*4, (noise(h, w, 9, 9*w/h, 3, seed+2)-.5)*jit*4; d1 = np.full(X.shape, 9., np.float32); d2 = d1.copy()
    for a, b in P: d = np.hypot(X+dx-a, Y+dy-b); m = d < d1; d2 = np.where(m, d1, np.minimum(d2, d)); d1 = np.where(m, d, d1)
    return d2-d1
def sl():      # 外の縁は白く灼け、身は割れた溶岩、内側は炎の舌になって後ろへ流れる
    u, e = field(); t = env(u, .72); q = st(.0, .85, u); wd = .150*t*(.35+.65*q); g = grain(u, e, 5, 34, 3); g2 = grain(u, e, 10, 70, 4)
    c = cells(u*3.6, e*3.0, 420, 5, .03); crack = np.exp(-(c/.018)**2)+.35*np.exp(-(c/.060)**2); body = st(-.003, .004, e)*st(wd, wd*.86, e)
    rim = np.exp(-np.clip(e, 0, 9)*48)*st(-.005, .003, e); L, A = np.maximum(rim, body*(crack*.92+.05)), body*(.94-.5*np.clip(crack, 0, 1))
    F = np.zeros_like(u); r = np.random.default_rng(12)      # 炎の舌：根元は身の内側、先は弧の後ろへなびいて尖る
    for i in range(46):
        c0 = .06+.90*(i+r.uniform(-.3, .3))/46; T = float(env(np.float32(c0), .8)); ln = (.10+.30*r.random()**1.4)*T*(.45+.55*c0); w0 = r.uniform(.010, .020)*(.5+.5*T); b = float(np.interp(c0, [0, 1], [0, 1])); b0 = .150*T*(.35+.65*float(st(0, .85, np.float32(c0))))*.80
        s = np.clip((e-b0)/max(ln, 1e-3), 0, 1); mid = c0-.10*s**1.5*(.5+ln*2)+.012*np.sin(s*9+i)*s; half = w0*np.clip((1-s)**.8*(1+1.1*s), 0, 9); v = np.abs(u-mid)/np.maximum(half, 1e-4); F = np.maximum(F, st(1.0, .25, v)*(e > b0-.006)*(1-s)**.45)
    F *= .55+.45*st(.25, .6, g2); veil = st(.42, .8, g)*st(wd*.7, wd, e)*st(wd*2.5, wd*1.1, e)*.30*t
    f = st(0, .10, t); sheet('fx_sl_guren', np.maximum.reduce([L, F*.86, veil])*f, np.maximum(A, F*.12)*f)
def hibi(w=512, h=1024):      # 上が先。細長く割れた地面。黒く焦げた岩の板のあいだを、溶岩が流れる
    y, x = np.mgrid[0:h, 0:w].astype(np.float32); X, Y = (x/w-.5)*2, 1-y/h; mid = .16*np.sin(Y*5.2+.6)*Y+.05*np.sin(Y*13); n1 = noise(h, w, 24, 12, 4, 4); half = .60*np.clip(np.sin(np.pi*np.clip(Y*.93+.05, 0, 1)**.62), 0, 1)**.8*(1.25-.65*Y); a = np.abs(X-mid)/np.maximum(half*(.72+.56*n1), .02)
    c = cells(X, Y*2.*1.9, 74, 6, .05); c2 = cells(X, Y*2.*1.9, 330, 9, .03); q = np.clip(1-a, 0, 1); wd = .012+.060*q**1.3; lava = np.clip(1.12-(c/wd)**1.5, 0, 1)*st(0, .22, q); fine = np.clip(1-c2/(.010+.012*q), 0, 1)*st(.12, .5, q)*.55; hz = np.clip(cv2.GaussianBlur(lava, (0, 0), 11)*1.25, 0, 1)
    heat = np.clip(np.maximum(lava**1.5*(.50+.50*q+.25*(n1-.5)), fine*.5), 0, 1); k = np.clip(np.maximum(lava*1.4, fine)+hz*.34*(1-lava), 0, 1)[..., None]; plate = np.array((17, 16, 22.))*(.7+.9*noise(h, w, 60, 30, 4, 8))[..., None]*(.55+.6*np.clip(c/.10, 0, 1))[..., None]; al = st(1.0, .70, a)*.96; soot = np.clip(np.exp(-np.maximum(a-.85, 0)*3.4), 0, 1)*.62*(.5+.7*n1); ed = st(0, .05, x/w)*st(0, .05, 1-x/w)*st(0, .03, y/h)*st(0, .03, 1-y/h); save('fx_hibi', plate*(1-k)+pal(.16+heat*.66)*k, np.maximum(al, soot)*ed)
def gash(w, h, P, wd, seed, bow=.0):      # 溶けた裂け傷：芯は白く、縁は黒く焦げてめくれる。溶けた滴が垂れる
    y, x = np.mgrid[0:h, 0:w].astype(np.float32); (x0, y0), (x1, y1) = P; d = np.array((x1-x0, y1-y0), float); ln = np.hypot(*d); d /= ln; s = ((x-x0)*d[0]+(y-y0)*d[1])/ln; v = -(x-x0)*d[1]+(y-y0)*d[0]-bow*ln*np.sin(np.pi*np.clip(s, 0, 1)); jag = (noise(h, w, 26, 26, 4, seed)-.5); q = np.clip(s, 0, 1); W_ = wd*np.clip(np.sin(np.pi*q**.8), 0, 1)**.9*(1+.9*jag); on = (s > 0)*(s < 1); a = np.abs(v+wd*.5*jag)/np.maximum(W_, .01)
    return st(1.0, .72, a)*on, np.exp(-np.maximum(a-1, 0)*1.6)*on*np.clip(np.sin(np.pi*q), 0, 1)**.5, st(1.0, .10, a)*on
def comp(L, h, w, seed):
    m = np.maximum.reduce([l[0] for l in L]); z = np.maximum.reduce([l[1] for l in L]); c = np.maximum.reduce([l[2] for l in L]); n1 = noise(h, w, 40, 40, 4, seed); heat = np.clip(c**.75*.95*(.75+.4*n1), 0, 1); char = np.array((14, 13, 20.))*(1+1.2*n1[..., None]); k = np.clip(m*1.1, 0, 1)[..., None]; g = (z*(1-m))[..., None]; col = (char*(1-k)+pal(.24+heat**1.7*.64)*k); rim = np.clip(z*2.2-.9, 0, 1)*(1-m); return col+pal(np.full(z.shape, .34))*g*.55*(1-rim[..., None]), np.maximum.reduce([m, rim*.86, z*.42])
def kizu(s=512):
    L = [gash(s, s, ((40, 300), (472, 214)), 32, 3, -.06)]; r = np.random.default_rng(5)
    for a, b, ln in ((150, 276, 100), (232, 262, 158), (300, 250, 96), (356, 236, 122)):      # 垂れる滴
        y, x = np.mgrid[0:s, 0:s].astype(np.float32); q = np.clip((y-b)/ln, 0, 1); wv = 7.5*(1-.55*q)+5.5*np.exp(-((q-.92)/.10)**2); v = np.abs(x-a-3*np.sin(q*5+a))/wv; wv = wv*np.sqrt(np.clip((b+ln+7-y)/9, 0, 1))+.01; v = np.abs(x-a-3*np.sin(q*5+a))/wv; on = (y > b-22)*(y < b+ln+7); L.append((st(1, .7, v)*on, np.exp(-np.maximum(v-1, 0)*1.3)*on*(1-q)**.2, st(1, .1, v)*on*.80))
    c, a = comp(L, s, s, 8); y, x = np.mgrid[0:s, 0:s]/(s-1.); save('fx_kizu', c, a*st(0, .04, np.minimum.reduce([x, y, 1-x, 1-y])))
def tsume(s=512):      # 四本の爪が、斜めに裂いた跡。親指の側は短い
    L = [gash(s, s, ((x0, y0), (x1, y1)), w, 20+i, .10) for i, (x0, y0, x1, y1, w) in enumerate(((176, 24, 58, 356, 19), (282, 14, 134, 470, 27), (382, 40, 236, 488, 25), (468, 96, 346, 442, 17)))]; c, a = comp(L, s, s, 9); y, x = np.mgrid[0:s, 0:s]/(s-1.); save('fx_tsume', c, a*st(0, .025, np.minimum.reduce([x, y, 1-x, 1-y])))
if __name__ == '__main__':
    for f in (sl, hibi, kizu, tsume): f()
    if A_:
        bg = np.array((60, 54, 50.)); g = lambda n: cv2.imread(f'{O}/{n}.png', -1).astype(np.float32); f = lambda q, z: cv2.resize(q[..., :3]*q[..., 3:]/255+bg*(1-q[..., 3:]/255), z); a = g('fx_sl_guren')/255; l, k = a[:512, :, 3:], a[512:, :, 3:]; b = bg/255; b = b*(1-k*.88)+np.array((8, 6, 14))/255*k*.88; b = b*(1-l*.75)+np.array((.13, .42, 1.))*l*.75; b = b+np.array((.55, .88, 1.))*l**2*.55
        cv2.imwrite(A_[0], np.vstack([(b.clip(0, 1)*255), np.hstack([f(g('fx_kizu'), (384, 384)), f(g('fx_tsume'), (384, 384)), f(g('fx_hibi'), (256, 384))])]).clip(0, 255).astype(np.uint8))
