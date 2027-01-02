"""紅蓮の絵：裂けて燃え上がる炎（4×4 コマで途切れない）と、焼けた足跡（左右） → art/rbx/ui/fx_honoo.png, fx_ato.png"""
import os, cv2, numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); A = np.array; rng = np.random.default_rng(8)
ss = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
def loop(n, seed, s=512):
    """上下左右がつながる雑音"""
    r = np.random.default_rng(seed); g = r.random((n, n)).astype(np.float32); g = np.tile(g, (3, 3)); g = cv2.resize(g, (s*3, s*3), interpolation=cv2.INTER_CUBIC); return g[s:2*s, s:2*s]
def look(t, u, v): s = t.shape[0]; return cv2.remap(t, ((u % 1)*s).astype(np.float32), ((v % 1)*s).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_WRAP)
def pal(h):
    """熱 0〜1 → 暗い赤・橙・黄・白（BGR）"""
    K = A([[0, 0, 40], [8, 22, 150], [14, 74, 240], [48, 158, 255], [150, 226, 255], [232, 250, 255.]]); x = np.clip(h, 0, 1)*5; i = np.minimum(x.astype(int), 4); f = (x-i)[..., None]; return K[i]*(1-f)+K[i+1]*f
def honoo(n=4, s=256):
    a, b, c = loop(5, 1), loop(9, 2), loop(18, 3); out = np.zeros((n*s, n*s, 4), np.uint8); y, x = np.mgrid[0:s, 0:s]/(s-1.); X, Y = (x-.5)*2, 1-y
    for k in range(n*n):
        t = k/(n*n); wx = ((look(b, x*.9, y*.55+t)-.5)*.42+(look(c, x, y*.5+t)-.5)*.16)*ss(Y, .10, .9); f = np.full((s, s), -1., np.float32)
        for cx, wd, ht, sp, ph in ((-.05, .22, .96, 1, .0), (-.38, .20, .66, 1, .37), (.36, .19, .80, 1, .68), (-.66, .15, .50, 2, .15), (.66, .14, .42, 2, .52), (.17, .15, .62, 2, .81), (-.20, .13, .80, 2, .30)):      # 尖った舌を束ねる。それぞれ伸び縮みする
            g = ht*(.80+.20*np.sin(2*np.pi*(t*sp+ph))); v = np.clip((Y-.03)/g, 0, 1); w = wd*(1.05*(1-v)**.75*(.55+.9*v**.5)); q = 1-np.abs(X+wx-cx*(1-.18*v)-.10*np.sin(2*np.pi*(t*sp+ph)-v*4)*v)/(w+.004); f = np.maximum(f, np.clip(q, -1, 1)*(1-ss(v, .86, 1.)))
        N = look(c, (x+wx)*.9, y*.45+t)*.6+look(b, x+wx, y*.4+t*2)*.4; body = f-(1-N)*.42*(.35+Y); al = ss(body, -.02, .34)*(1-ss(np.hypot(X/.95, (Y-.42)/.62), .80, 1.0)*.0)*ss(Y, .06, .46)**1.3; h = np.clip(ss(body, .02, 1.0)*(.92-.62*Y)*(.55+.45*ss(Y, .05, .40)), 0, 1); i, j = divmod(k, n); edge = ss(np.minimum.reduce([x, y, 1-x, 1-y]), .0, .04)
        out[i*s:i*s+s, j*s:j*s+s] = np.dstack([pal(.26+h*.62), al*edge*255]).clip(0, 255)
    return out
def ato(s=512):
    out = np.zeros((s, s*2, 4), np.float32); y, x = np.mgrid[0:s, 0:s]/(s-1.); Y = (y-.5)/.40
    for q, sg in enumerate((1, -1)):
        X = (x-.5)/.5*sg; mid = .06*np.sin(Y*1.7)*1.; w = .27+.075*np.sin((Y+.9)*-1.9)-.02*Y; ed = loop(14, 5+q)[:s, :s]*.030-.015; d = np.hypot(np.maximum(np.abs(Y)-.62, 0)/.38, (X-mid)/(w+ed)); m = 1-ss(d, .90, 1.0); glow = np.exp(-np.maximum(d-.95, 0)*7)*.75
        P = rng.uniform([.28, .04], [.72, .96], (30, 2)); D = np.sort(np.hypot(x[..., None]-P[:, 0]+(loop(20, 9)-.5)[..., None]*.05, y[..., None]-P[:, 1]+(loop(20, 11)-.5)[..., None]*.05), axis=2); e = D[..., 1]-D[..., 0]; cr = np.exp(-(e/.006)**2)*.9+.34*np.exp(-(e/.022)**2)
        rim = np.exp(-((d-.96)/.05)**2); h = np.clip(np.maximum(cr*m, rim*.45), 0, 1.1)*(.45+.65*loop(6, 13+q)); char = A([14, 13, 20.])+loop(40, 15)[..., None]*16; c = char*(1-np.clip(h*1.6, 0, 1)[..., None])+pal(h*.80+.10)*np.clip(h*1.6, 0, 1)[..., None]; c = c*m[..., None]+pal(.30+0*h)*(1-m[..., None]); al = np.maximum(m*.94, glow*(1-m)*.62); edge = np.minimum.reduce([x, y, 1-x, 1-y]); al = al*ss(edge, 0, .05)
        out[:, q*s:q*s+s] = np.dstack([c, al*255])
    return out.clip(0, 255).astype(np.uint8)
if __name__ == '__main__':
    U = f'{R}/art/rbx/ui'; cv2.imwrite(f'{U}/fx_honoo.png', honoo()); cv2.imwrite(f'{U}/fx_ato.png', ato())
