"""九尾の尾と狐火の絵。尾は一枚の帯（描く時は左が根元、右が先。Beam の絵は縦が長さの向きなので、回して書き出す：上が根元）で、ゲームでは Beam に貼って曲げる → art/rbx/ui/fx_tail.png, fx_tailglow.png, fx_foxfire.png"""
import os, numpy as np, cv2
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); rng = np.random.default_rng(9); W, H = 1024, 512; ss = lambda x, a, b: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))


def half(u): return .5*(.12+.88*ss(u, .0, .50))*(1-ss(u, .42, .98)*.95)*.62      # 尾の太さ（片側）。根元は細く、中ほどでふくらみ、先は細く流れる
def bend(u): return .055*np.sin(u*np.pi*2.1+.4)*ss(u, .1, .5)+.16*ss(u, .70, 1.04)**1.3      # 芯の流れ。先は少し巻く


def locks():
    """毛束：何十本もの毛が、先で一つに寄って炎の舌になる。先の束から描き、根元の束を上に重ねる"""
    r = np.random.default_rng(5); K = 2; col, al = np.zeros((H*K, W*K, 3), np.float32), np.zeros((H*K, W*K), np.float32); L = []
    for u0 in np.linspace(.80, -.05, 74): L.append((u0+r.uniform(-.02, .02), r.uniform(-1, 1), r.uniform(.17, .34)))
    for u0, s0, ln in L:
        ln = ln*(1-.35*ss(u0, .55, .85)); out = s0*r.uniform(.9, 1.5)+r.uniform(-.25, .25); hk = r.uniform(-.05, .05)+np.sign(s0)*.02; wd = r.uniform(.30, .62)*(1-.4*abs(s0)); tone = r.uniform(.80, 1.06); n = 46; t = np.linspace(0, 1, 34); u = u0+ln*t; hf = half(np.clip(u, 0, 1)); h0 = half(np.clip(u0+ln*.35, 0, 1))
        for q in r.permutation(n):
            d = (q/(n-1)-.5)*2; e = r.uniform(.72, 1.0); tt = t*e; uu = u0+ln*tt+.012*r.random()
            v = bend(uu)+(s0*.62+(out-s0*.62)*tt**1.4)*np.minimum(hf, h0*1.1)+d*wd*h0*(1-tt**1.5)*(.35+.65*ss(tt, 0, .35))+hk*tt**2.4*1.4; w = r.uniform(2.2, 5.0)*K*(1-t)**.6*(.4+.6*ss(t, 0, .2))+.5
            b = np.clip(ss(u0+ln*.55, .28, .92)*.80+abs(out)*.10, 0, 1); shade = tone*(.42+.58*(1-abs(d)**1.6))*r.uniform(.80, 1.10); c0 = (1-b)*np.array([238, 214, 208.])+b*np.array([226, 200, 104.]); pts = np.stack([uu*W*.965+6, (v+.5)*H], 1)*K
            x0, y0 = np.maximum(pts.min(0).astype(int)-12, 0); x1, y1 = np.minimum(pts.max(0).astype(int)+12, [W*K, H*K])
            if x1-x0 < 3 or y1-y0 < 3: continue
            sub = np.zeros((y1-y0, x1-x0), np.uint8); lo, hi = pts-np.c_[np.zeros(34), w/2]-[x0, y0], pts+np.c_[np.zeros(34), w/2]-[x0, y0]; cv2.fillPoly(sub, [(np.r_[lo, hi[::-1]]*16).round().astype(np.int32)], 255, cv2.LINE_AA, 4)
            g = np.clip((np.arange(x0, x1)/K/W/.965-u0)/ln, 0, 1)[None]; a = sub.astype(np.float32)/255*(.55+.30*(1-g)); c = c0*shade*(.60+.40*ss(g, 0, .5))[..., None]; k = (ss(g, .45, 1)*(.35+.5*b))[..., None]; c = c*(1-k)+np.array([252, 250, 196.])*k      # 先ほど青白く光る
            co, ao = col[y0:y1, x0:x1], al[y0:y1, x0:x1]; co[:] = co*(1-a[..., None])+c*a[..., None]; ao[:] = ao*(1-a)+a
    return cv2.resize(col, (W, H), interpolation=cv2.INTER_AREA), cv2.resize(al, (W, H), interpolation=cv2.INTER_AREA)


def tail():
    C, A = locks(); C = C/np.maximum(A, 1e-3)[..., None]; u = np.linspace(0, 1, W)[None]; edge = np.minimum(np.arange(H), np.arange(H)[::-1])[:, None]
    soft = cv2.GaussianBlur(A.astype(np.float32), (0, 0), 7); A = A*np.clip(.30+.80*soft, 0, 1)*ss(u, 0, .06)*(1-ss(u, .97, 1))*np.clip(edge/10, 0, 1); A = A*(1-.22*ss(u, .55, 1))
    hl = cv2.GaussianBlur((A*np.ones_like(A)).astype(np.float32), (0, 0), 26)*.75+cv2.GaussianBlur(A.astype(np.float32), (0, 0), 9)*.35; yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); nz = sum(cv2.resize(rng.random((4*2**k, 5*2**k)).astype(np.float32), (W, H), interpolation=cv2.INTER_CUBIC)*.55**k for k in range(5)); nz = (nz-nz.min())/np.ptp(nz)
    nz = cv2.remap(nz.astype(np.float32), xx*.35+80*np.sin(yy/90), yy, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT); g = np.clip(hl*(.55+.7*nz), 0, 1)*ss(u, .02, .30)*np.clip(edge/40, 0, 1)*np.clip((W-1-np.arange(W))[None]/30, 0, 1); G = np.ones((H, W, 3))*np.array([240, 190, 70.])*(1-g[..., None]*.45)+np.array([250, 246, 190.])*g[..., None]*.45
    return np.dstack([np.clip(C, 0, 255), np.clip(A, 0, 1)*255]).astype(np.uint8), np.dstack([np.clip(G, 0, 255), np.clip(g, 0, 1)*255]).astype(np.uint8)


def foxfire(n=4, s=256):
    """狐火：芯が白く、青い炎が一筋立ちのぼる。4×4 コマで途切れずに揺れる"""
    out = np.zeros((n*s, n*s, 4), np.uint8); y, x = np.mgrid[0:s, 0:s]/(s-1.); X = (x-.5)*2; Y = (1-y)
    for k in range(n*n):
        t = 2*np.pi*k/(n*n); sway = lambda p: .16*np.sin(t+p*5.2)*p**1.4+.07*np.sin(2*t-p*9)*p; yy = np.clip((Y-.10)/.84, 0, 1); cx = sway(yy); wd = .40*np.sqrt(np.clip(np.sin(np.pi*np.clip(yy, 0, 1)**.62), 0, 1))*(1-.55*yy)*(1+.07*np.sin(2*t+yy*11)); d = np.abs(X-cx)/np.maximum(wd, 1e-3)
        lick = np.zeros_like(d)
        for j in range(3):      # 縁から離れる小さな舌
            ph = (k/(n*n)+j/3)%1; px, py = .27*np.sin(j*2.4+1)*(1-ph*.5), .28+.52*ph; q = np.hypot((X-px-cx*.5)/(.10*(1-ph)+.02), (Y-py)/(.16*(1-ph)+.03)); lick = np.maximum(lick, np.clip(1-q, 0, 1)*np.sin(np.pi*ph)*.8)
        d = np.maximum(d, 0)+9*np.clip(.13-Y, 0, 1)*0; f = np.clip(1.12-d, 0, 1)**.8*ss(Y+.10*(1-((X-cx)/.42)**2), .13, .24)*(1-ss(yy, .90, .99)); body = np.maximum(f, lick); core = np.exp(-((X-cx*.5)/.17)**2-((Y-.31)/.17)**2); halo = np.exp(-((X)/.52)**2*2-((Y-.40)/.40)**2*1.6)*.34*np.clip((1-np.maximum(np.abs(X), np.abs(2*y-1)))/.25, 0, 1)
        a = np.clip(np.maximum(body*(.95-.35*yy), halo)+core*.5, 0, 1); m = np.clip(core*1.2+body**2.4*.45, 0, 1)[..., None]; c = np.array([246, 172, 52.])*(1-m)+np.array([255, 252, 232.])*m; i, j = divmod(k, n); out[i*s:i*s+s, j*s:j*s+s] = np.dstack([c, a*255])
    return out


if __name__ == '__main__':
    a, b = tail(); U = f'{R}/art/rbx/ui'; cv2.imwrite(f'{U}/fx_tail.png', np.rot90(a, -1)); cv2.imwrite(f'{U}/fx_tailglow.png', np.rot90(b, -1)); f = foxfire(); cv2.imwrite(f'{U}/fx_foxfire.png', f)
