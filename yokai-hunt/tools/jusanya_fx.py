"""刀「十三夜」の筆跡 → art/rbx/ui/fx_sl_jusanya.png（月の縁と、十三の段に欠けた弧）と、fx_jusanya.png（左上=十三夜の月、右上=月の輪、下=光る床板の欠片）。python tools/jusanya_fx.py [見本.jpg]"""
import sys, numpy as np, cv2
sys.argv, A_ = sys.argv[:1], sys.argv[1:]
import rbx_fx as R_
from rbx_fx import field, env, grain, st, sheet, noise, O, H, W, K
R_.y, R_.x = np.mgrid[0:H*K, 0:W*K].astype(np.float32)/K
bgr = lambda h: np.array([int(h[i:i+2], 16) for i in (4, 2, 0)], np.float32)
def fude():
    u, e = field(); t = env(u, .55); f = st(0, .08, t); q = np.clip((u-.05)/.90, 0, .9999)*13; k = np.floor(q); v = q-k      # v: 一段の中の位置
    deep = (.10+.17*np.sin(np.pi*(k+.5)/13)**.8)*(1-.34*v); gap = st(.045, .10, v)*st(1.0, .955, v); body = st(-.004, .004, e)*st(deep+.004, deep-.006, e)*gap
    w = grain(u, e, 60, 5, 5); edge = np.exp(-((e-deep)/.006)**2)*gap; rim = np.exp(-np.clip(e, 0, 9)*46)*st(-.005, .003, e); li = np.exp(-(np.minimum(np.abs(v), np.abs(1-v))/.05)**2)*st(-.004, .004, e)*st(deep+.10, deep*.3, e)      # 段のすき間から、月の光がもれる
    fine = sum(np.exp(-((e-a)/.0035)**2)*c for a, c in ((.045, .5), (.082, .3)))*t; dust = st(.80, .93, noise(H*K, W*K, 110, 220, 2, 8))*st(.02, .10, e)*st(.50, .24, e)*t
    glow = np.exp(-np.abs(np.minimum(e, 0))*24)*(e < 0)*.32*st(0, .3, t)
    sheet('fx_sl_jusanya', np.maximum.reduce([rim, fine, li*.95, edge*.95, body*(.02+.26*w*w+.20*np.exp(-np.clip(e, 0, 9)*26)), dust*.9, glow])*f, np.maximum.reduce([rim*.85, body*.74, li*.7, edge*.8, dust*.6])*f)
Y, X = np.mgrid[-1:1:512j, -1:1:512j].astype(np.float32)
def tsuki():      # 十三夜の月：満月に少し足りない。右の下が、わずかに欠ける
    r = np.hypot(X, Y)/.70; c = np.hypot(X+.16, Y+.12)/.845; m = st(1.006, .992, r)*st(1.02, .985, c); n, n2 = noise(512, 512, 4, 4, 5, 21), noise(512, 512, 26, 26, 4, 5); sea = st(.50, .66, n)*st(1.0, .7, r)
    col = bgr('fff6d8')*(1-.20*n2[..., None]); col = col*(1-sea[..., None]*.42)+bgr('b99a5c')*sea[..., None]*.42; col = col*(1-.30*st(.5, 1, c)[..., None])+bgr('d8a24a')*.30*st(.5, 1, c)[..., None]
    h = np.exp(-np.clip(np.maximum(r, c*.985)-1, 0, 9)*9.5)*.62*st(1.0, .86, np.hypot(X, Y)); return np.clip(col*m[..., None]+bgr('ffdf96')*(1-m[..., None]), 0, 255), np.maximum(m*.98, h)
def wa():      # 月の輪：十三に切れた、薄い光の輪
    r, a = np.hypot(X, Y), (np.arctan2(X, -Y)/(2*np.pi)) % 1; v = (a*13) % 1; g = st(.03, .07, v)*st(1, .95, v); line = np.exp(-((r-.80)/.016)**2)*(.55+.45*g)+np.exp(-((r-.72)/.05)**2)*.55*g+np.exp(-((r-.62)/.007)**2)*.6+np.exp(-((r-.80)/.07)**2)*.28; A = np.clip(line, 0, 1)*st(1, .93, r)
    return bgr('ffe9b4')*(1-A[..., None]*.0)+(bgr('fffdf2')-bgr('ffe9b4'))*st(.5, 1, A)[..., None], A
def ita(sd):      # 床板の欠片。折れ口が月の色に光る
    Y, X = np.mgrid[-1:1:512j, -1:1:512j].astype(np.float32); g = np.random.default_rng(sd); js = np.interp(np.arange(512), np.linspace(0, 511, 15), g.uniform(-.13, .13, 15)).astype(np.float32); d = np.minimum.reduce([.74+js[:, None]-X, .74-js[::-1, None]+X, .30+.02*np.sin(X*9+sd)-np.abs(Y)]); m = st(0, .012, d)
    w = noise(512, 512, 70, 3, 4, sd); ln = st(.60, .70, noise(512, 512, 34, 2, 3, sd+1)); c = bgr('7a5a3c')*(.55+.75*w[..., None]); c = c*(1-ln[..., None]*.55); ed = np.exp(-np.clip(np.minimum(.74+js[:, None]-X, .74-js[::-1, None]+X), 0, 9)*16)*m; rim = np.exp(-((d-.010)/.012)**2)*.7; L = np.clip(ed+rim, 0, 1)[..., None]; c = c*(1-L)+bgr('ffe7a6')*L
    G = cv2.GaussianBlur((m*L[..., 0]).astype(np.float32), (0, 0), 12)*(1-m)*1.1; return np.clip(c*m[..., None]+bgr('ffd98a')*(1-m[..., None]), 0, 255), np.clip(np.maximum(m, G), 0, 1)
if __name__ == '__main__':
    fude(); o = np.zeros((1024, 1024, 4), np.float32)
    for (c, a), (x0, y0) in ((tsuki(), (0, 0)), (wa(), (512, 0)), (ita(2), (0, 512)), (ita(7), (512, 512))): o[y0:y0+512, x0:x0+512] = np.dstack([c, a*255])
    cv2.imwrite(f'{O}/fx_jusanya.png', np.clip(o, 0, 255).astype(np.uint8))
    if A_:
        im = [cv2.imread(f'{O}/{n}.png', -1).astype(np.float32) for n in ('fx_sl_jusanya', 'fx_jusanya')]; cv2.imwrite(A_[0], np.hstack([i[..., :3]*(i[..., 3:]/255)+np.array([52, 40, 34.])*(1-i[..., 3:]/255) for i in im]).astype(np.uint8))
