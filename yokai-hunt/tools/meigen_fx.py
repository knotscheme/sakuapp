"""刀「鳴弦」の筆跡 → art/rbx/ui/fx_sl_meigen.png（五本の弦が、節をつくって震える弧）と、fx_meigen.png（左上=音の輪、右上=ひとつの音符、左下=つながった音符、右下=震える弦の光）。python tools/meigen_fx.py [見本.jpg]"""
import sys, numpy as np, cv2
sys.argv, A_ = sys.argv[:1], sys.argv[1:]
import rbx_fx as R_
from rbx_fx import field, env, grain, st, sheet, noise, O, H, W, K
R_.y, R_.x = np.mgrid[0:H*K, 0:W*K].astype(np.float32)/K
bgr = lambda h: np.array([int(h[i:i+2], 16) for i in (4, 2, 0)], np.float32)
def fude():
    u, e = field(); t = env(u, .6); f = st(0, .07, t); L = np.zeros_like(u); D = np.zeros_like(u); sw = np.sin(u*np.pi*6); en = .25+.75*np.abs(np.sin(np.pi*np.clip(u, 0, 1)))
    for i in range(5):      # 弦：同じ節で交わり、腹でふくらむ。外の一本がいちばん太い
        d = e-.118*(.30+.70*t)-(i-2)*.047*sw*en*(.25+.75*t); w = .0062-.0006*i; L = np.maximum(L, np.exp(-(d/w)**2)*(1-.11*i)+np.exp(-np.abs(d)*85)*.34); D = np.maximum(D, np.exp(-(d/(w*2.6))**2))
    w_ = grain(u, e, 46, 4, 5); body = st(-.006, .006, e)*st((.235)*t+.01, (.16)*t, e); rim = np.exp(-np.clip(e, 0, 9)*60)*st(-.005, .003, e); fushi = np.exp(-(((u*6) % 1)/.012)**2)+np.exp(-(((u*6) % 1-1)/.012)**2); fushi = fushi*np.exp(-((e-.115*t)/.10)**2)*t
    glow = np.exp(-np.abs(np.minimum(e, 0))*20)*(e < 0)*.30*st(0, .3, t); dust = st(.82, .94, noise(H*K, W*K, 110, 220, 2, 6))*st(.20, .26, e)*st(.50, .30, e)*t
    sheet('fx_sl_meigen', np.maximum.reduce([rim*.95, L*t**.3, body*(.03+.20*w_*w_), fushi*.55, dust*.8, glow])*f, np.maximum.reduce([rim*.8, D*.62, body*.58, dust*.5])*f)
Y, X = np.mgrid[-1:1:512j, -1:1:512j].astype(np.float32); HI, MI, LO = bgr('f2fcff'), bgr('a6e2ff'), bgr('4f9fe0')
def nuru(a): a = np.clip(a, 0, 1); return np.where(a[..., None] > .5, MI+(HI-MI)*(a[..., None]*2-1), LO+(MI-LO)*a[..., None]*2)
def wa():      # 音の輪：間をあけて重なる、細い波
    r, a = np.hypot(X, Y), np.arctan2(Y, X); q = r+.012*np.sin(a*10)*st(.2, .8, r); A = sum(np.exp(-((q-c)/w)**2)*g for c, w, g in ((.86, .012, 1), (.80, .006, .5), (.66, .009, .7), (.48, .007, .45), (.32, .006, .25)))+np.exp(-((q-.84)/.06)**2)*.30; A = np.clip(A, 0, 1)*st(1, .93, r); return nuru(A), A
def tama(x, y, s, a=-.42, k=.70):      # 音符の玉までの深さ
    c, q = np.cos(a), np.sin(a); u, v = (X-x)*c+(Y-y)*q, -(X-x)*q+(Y-y)*c; return s*(1-np.hypot(u/s, v/(s*k)))
def onpu(two):
    d = np.full_like(X, -9.); bar = lambda x0, y0, x1, y1, w: (lambda t: w-np.hypot(X-x0-t*(x1-x0), Y-y0-t*(y1-y0)))(np.clip(((X-x0)*(x1-x0)+(Y-y0)*(y1-y0))/((x1-x0)**2+(y1-y0)**2), 0, 1))
    if two:
        for x, y in ((-.44, .50), (.34, .38)): d = np.maximum.reduce([d, tama(x, y, .20), bar(x+.165, y-.06, x+.165, y-.96, .020)])
        for o in (0, .15): d = np.maximum(d, bar(-.275, -.44+o, .505, -.56+o, .050))
    else:
        d = np.maximum.reduce([d, tama(-.16, .48, .22), bar(.03, .42, .03, -.62, .021)])
        for o in (0, .24):
            for t in np.linspace(0, 1, 90): x, y = .03+.40*np.sin(t*2.1)*t**.35*.95, -.62+o+.62*t; d = np.maximum(d, (.050*(1-t)**.7+.006)-np.hypot(X-x, Y-y))
    m = st(-.006, .010, d); rim = np.exp(-((d-.008)/.022)**2); body = m*(.38+.5*rim+.25*st(.3, -.6, Y)); G = np.exp(-np.clip(-d, 0, 9)*11)*.55*st(1, .86, np.maximum(np.abs(X), np.abs(Y))); return nuru(np.clip(body+rim*.5+G*.4*(1-m), 0, 1)), np.clip(np.maximum(m, G), 0, 1)
def gen():      # 震える弦の光。横いちめんに、節のある波
    A = np.zeros_like(X); w = np.clip(np.cos(X*np.pi/2), 0, 1)**.7
    for i in range(5): y = (.34-.14*i)*np.sin(X*np.pi*3)*w; A = np.maximum(A, np.exp(-((Y-y)/.011)**2)*(1-.1*i)+np.exp(-np.abs(Y-y)*22)*.32)
    A = A*st(1, .7, np.abs(X)); return nuru(A), A
if __name__ == '__main__':
    fude(); o = np.zeros((1024, 1024, 4), np.float32)
    for (c, a), (x0, y0) in ((wa(), (0, 0)), (onpu(False), (512, 0)), (onpu(True), (0, 512)), (gen(), (512, 512))): o[y0:y0+512, x0:x0+512] = np.dstack([c, a*255])
    cv2.imwrite(f'{O}/fx_meigen.png', np.clip(o, 0, 255).astype(np.uint8))
    if A_:
        im = [cv2.imread(f'{O}/{n}.png', -1).astype(np.float32) for n in ('fx_sl_meigen', 'fx_meigen')]; cv2.imwrite(A_[0], np.hstack([i[..., :3]*(i[..., 3:]/255)+np.array([52, 40, 34.])*(1-i[..., 3:]/255) for i in im]).astype(np.uint8))
