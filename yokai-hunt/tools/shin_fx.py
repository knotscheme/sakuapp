"""伝説の四振りのエフェクトの絵を、利用者の絵（art/raw/fx_*・og_*）から切り抜く。python tools/shin_fx.py [見本.jpg]
fx_ken_<刀>：斬撃。fx_bu_<刀>：2×2（左上=柱・波、右上=当たり、左下=地・輪、右下=無し）。fx_ma_<刀>：刃にまとう横の帯（左右がつながる）。fx_hi_<刀>：4×4、ゆらぐ炎の十六コマ。fx_hanabira：4×4 の花びら。fx_og_<刀>：奥義の大きな絵"""
import os, sys, numpy as np, cv2
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); RAW, O = R+'/art/raw/', R+'/art/rbx/ui/'
st = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1)); rd = lambda n: cv2.imread(RAW+n+'.jpg').astype(np.float32)/255
def noise(h, w, fy, fx, o=3, s=0):      # 縦横とも、端がつながる揺らぎ
    r = np.random.default_rng(s); z = np.zeros((h, w), np.float32)
    for i in range(o): a, b = int(fy*2**i), int(fx*2**i); g = np.tile(r.random((a, b)).astype(np.float32), (3, 3)); z += .5**i*cv2.resize(g, (w*3, h*3), interpolation=cv2.INTER_CUBIC)[h:2*h, w:2*w]
    return (z-z.min())/(z.max()-z.min())
def nuku(i, kage=0., lo=.035, iro=.42):      # 黒地から抜く。明るさがそのまま濃さ。kage: 岩や骨のような暗い物を、透けさせずに残す強さ
    m = i.max(2); a = st(lo, .62, m)**.8
    if kage:
        g = cv2.GaussianBlur(i, (0, 0), 1.2); gm = g.max(2); k = ((gm > kage) & ((gm-g.min(2))/gm < iro)).astype(np.uint8); k = cv2.morphologyEx(k, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)); n, lb, s, _ = cv2.connectedComponentsWithStats(k); k = np.isin(lb, 1+np.flatnonzero(s[1:, 4] > 60)).astype(np.float32)*(lb > 0); a = np.maximum(a, cv2.GaussianBlur(k, (0, 0), 1.1)*.97)
    c = i/np.maximum(a, .02)[..., None]; c = np.clip(c, 0, 1) if not kage else np.clip(i/np.maximum(a, .25)[..., None], 0, 1); return np.dstack([c, a])
def fuchi(p, w=.05):      # 絵の端で切れないように
    h, q = p.shape[:2]; y, x = np.linspace(0, 1, h)[:, None], np.linspace(0, 1, q)[None]; p = p.copy(); p[..., 3] *= st(0, w, x)*st(0, w, 1-x)*st(0, w, y)*st(0, w, 1-y); return p
def rs(p, w, h): q = p.copy(); q[..., :3] *= q[..., 3:]; q = cv2.resize(q, (w, h), interpolation=cv2.INTER_AREA if w < p.shape[1] else cv2.INTER_CUBIC); q[..., :3] /= np.maximum(q[..., 3:], 1e-3); return np.clip(q, 0, 1)
def save(n, p): cv2.imwrite(f'{O}{n}.png', (np.clip(p, 0, 1)*255).astype(np.uint8)); MADE.append(n)
MADE = []; KAGE = dict(naraku=.16)
def hako(p, n=512):      # 中身を真ん中へ寄せて、正方形に
    a = p[..., 3] > .12; y, x = np.flatnonzero(a.sum(1) > 2), np.flatnonzero(a.sum(0) > 2); y0, y1, x0, x1 = y[0], y[-1], x[0], x[-1]; z = int(max(y1-y0, x1-x0)*1.08)+4; o = np.zeros((z, z, 4), np.float32); h, w = y1-y0+1, x1-x0+1; oy, ox = (z-h)//2, (z-w)//2; o[oy:oy+h, ox:ox+w] = p[y0:y1+1, x0:x1+1]; return rs(fuchi(o, .03), n, n)
def obi(p, h=256, w=1024):      # 横の帯。左右をつなぐ
    a = p[..., 3]; y = np.flatnonzero((a > .15).sum(1) > 3); cy, hh = (y[0]+y[-1])//2, int((y[-1]-y[0])*.62)+6; p = np.pad(p, ((hh, hh), (0, 0), (0, 0)))[cy:cy+2*hh]; x = np.flatnonzero((p[..., 3] > .2).sum(0) > 3); d = (x[-1]-x[0])//9; p = p[:, x[0]+d:x[-1]-d]; q = p.copy(); q[..., :3] *= q[..., 3:]; f = p.shape[1]//5; k = np.linspace(0, 1, f)[None, :, None]; b = q[:, :-f].copy(); b[:, :f] = q[:, :f]*k+q[:, -f:]*(1-k); b[..., :3] /= np.maximum(b[..., 3:], 1e-3); b = rs(np.clip(b, 0, 1), w, h); t = np.linspace(0, 1, h)[:, None]; b[..., 3] *= st(0, .1, t)*st(0, .1, 1-t); return b
def hashi(p): p = p.copy(); x = np.linspace(0, 1, p.shape[1])[None]; p[..., 3] *= st(0, .34, x)*st(0, .34, 1-x); return p
def yuragi(p, n=16, base=.10, amp=.11, kie=.5, z=256):      # 一枚の炎を、下から上へ流れる歪みで動かす
    o = np.zeros((z*4, z*4, 4), np.float32); h, w = p.shape[:2]; y, x = np.mgrid[0:h, 0:w].astype(np.float32); N1, N2, N3 = noise(h, w, 3, 4, 3, 1), noise(h, w, 4, 5, 3, 2), noise(h, w, 5, 7, 3, 3); q = p.copy(); q[..., :3] *= q[..., 3:]
    for i in range(n):
        u = i/n; s = lambda N, v: np.roll(N, -int(u*v*h), 0); up = 1-y/h; k = (.25+up)*amp*w; g = st(-.02, .22, u)*(1-st(.72, 1.02, u)); r = .72+.34*st(0, .35, u); mx, my = x+(s(N1, 1)-.5)*2*k, (h-(h-y)/r)+(s(N2, 1)-.5)*2*k*.8; f = cv2.remap(q.astype(np.float32), mx.astype(np.float32), my.astype(np.float32), cv2.INTER_LINEAR, borderValue=(0,)*4); e = st(0, .25, s(N3, 2)+1.05-kie*up*1.2-1.5*(1-g)); f *= e[..., None]; f[..., :3] /= np.maximum(f[..., 3:], 1e-3); o[i//4*z:(i//4+1)*z, i % 4*z:(i % 4+1)*z] = rs(fuchi(np.clip(f, 0, 1), .04), z, z)
    return o
def ama(p):      # 涙雨：赤いもやと細い赤い筋を無くし、刃筋は雨の銀にする。花びらだけを赤く残す（血に見せない）
    c, a = p[..., :3].copy(), p[..., 3].copy(); mx, mn = c.max(2), c.min(2); aka = st(.25, .5, (mx-mn)/np.maximum(mx, 1e-3))*(c[..., 2] >= mx-1e-3); L = c@np.array([.114, .587, .299], np.float32); v = (c*a[..., None]).astype(np.float32); l = v[..., 1]
    k = np.maximum.reduce([cv2.morphologyEx(l, cv2.MORPH_TOPHAT, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (n, n))) for n in (9, 17)]); k = np.maximum(st(.17, .33, k), st(.42, .6, l)); k = cv2.GaussianBlur(k.astype(np.float32), (0, 0), .8)
    g = np.array([1., .965, .93], np.float32)*np.clip(.62+.5*mx, 0, 1)[..., None]; c = c*(1-k[..., None])+g*k[..., None]
    m = (a > .5).astype(np.uint8); m = cv2.morphologyEx(m, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))); n, lb, s, _ = cv2.connectedComponentsWithStats(m); m = np.isin(lb, 1+np.flatnonzero(s[1:, 4] > 60)).astype(np.uint8); hana = cv2.GaussianBlur(cv2.dilate(m, np.ones((3, 3))).astype(np.float32), (0, 0), 1.)
    a = a*(1-aka*(1-np.maximum(hana, k))); return np.dstack([c, a]).astype(np.float32)
def main():
    for b in ('kaminari', 'naraku', 'namidaame', 'ieji'):
        k = KAGE.get(b, 0.); q = nuku(rd(f'fx_{b}_ken'), k); save('fx_ken_'+b, rs(fuchi(ama(q) if b == 'namidaame' else q, .04), 1024, 576))
        if b == 'namidaame': continue
        i = rd(f'fx_{b}_buhin'); c = [nuku(i[y:y+384, x:x+512], 0 if (y, x) == (384, 512) else k, .035 if b != 'kaminari' else .34 if (y, x) == (0, 0) else .10) for y in (0, 384) for x in (0, 512)]; 
        if b == 'kaminari': c[0][:4, :, 3] = 0
        o = np.zeros((1024, 1024, 4), np.float32)
        for j in range(3): o[j//2*512:j//2*512+512, j % 2*512:j % 2*512+512] = hako(c[j])
        save('fx_bu_'+b, o); save('fx_ma_'+b, obi(c[3]))
        if b != 'kaminari': save('fx_hi_'+b, yuragi(hako(c[0]) if b == 'naraku' else hako(hashi(obi(c[3])[:, 300:640])), kie=.5))
    i = rd('fx_namidaame_buhin'); bg = np.median(i.reshape(-1, 3), 0); d = np.abs(i-bg).max(2); sat = i.max(2)-i.min(2); a = st(.10, .24, np.maximum(d, sat)); k = (a > .5).astype(np.uint8); k = cv2.morphologyEx(k, cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8)); a = np.maximum(a, cv2.erode(k, np.ones((5, 5))))*cv2.dilate(k, np.ones((3, 3))); a = cv2.erode(a.astype(np.float32), np.ones((3, 3))); c = np.clip((i-bg*(1-a[..., None]))/np.maximum(a, .3)[..., None], 0, 1); p = np.dstack([c, a]); o = np.zeros((1024, 1024, 4), np.float32); n, lb, s, ce = cv2.connectedComponentsWithStats((a > .4).astype(np.uint8)); L = sorted((int(ce[j][1]//256), int(ce[j][0]//256), j) for j in range(1, n) if s[j, 4] > 2000); assert len(L) == 16, len(L)
    for y, x, j in L: q = p.copy(); q[..., 3] *= cv2.dilate((lb == j).astype(np.uint8), np.ones((5, 5))); o[y*256:y*256+256, x*256:x*256+256] = hako(q, 256)
    save('fx_hanabira', o)
    for b in ('kaminari', 'naraku', 'namidaame', 'ieji'): 
        i = rd('og_'+b); p = nuku(i, .13 if b == 'naraku' else 0, iro=.9 if b == 'naraku' else .42)
        if b == 'kaminari':      # 雲は外へ溶かし、太鼓だけを、透けない丸で残す
            h, w = i.shape[:2]; y, x = np.mgrid[0:h, 0:w]; t = np.zeros((h, w))
            for j in range(8): t = np.maximum(t, st(84*h/1024, 79*h/1024, np.hypot(x-w*.5-np.sin(j*np.pi/4)*w*.326, y-h*.5-np.cos(j*np.pi/4)*h*.326)))
            p[..., 3] = np.maximum(np.maximum(p[..., 3], .75*st(1.02, .55, np.hypot(x/w-.5, y/h-.5)*2)), t); p[..., :3] = np.clip(i/np.maximum(p[..., 3:], .3)**.6, 0, 1)
        save('fx_og_'+b, fuchi(ama(p) if b == 'namidaame' else p, .05))
def chochin():      # 奥義の絵の、いちばん大きな提灯を一つだけ。まっすぐに立てる
    i = rd('og_ieji'); z = 2.9; X = cv2.getRotationMatrix2D((261, 423), -25, z); X[:, 2] += np.array([128*1.0, 192])-(261, 423); c = cv2.warpAffine(i, X, (256, 384), flags=cv2.INTER_CUBIC); y, x = np.mgrid[0:384, 0:256]; P = np.array([(23,330),(26,240),(45,168),(80,128),(135,102),(137,62),(152,44),(284,44),(303,66),(308,102),(350,130),(380,180),(388,270),(384,400),(366,455),(328,505),(286,540),(270,572),(215,596),(178,598),(128,582),(112,562),(112,538),(72,497),(38,448),(25,400)])*(384/640); M = np.zeros((1536, 1024), np.uint8); cv2.fillPoly(M, [np.array(P*4, np.int32)], 255); a = st(.35, .65, cv2.GaussianBlur(cv2.resize(cv2.GaussianBlur(M, (0, 0), 14), (256, 384), interpolation=cv2.INTER_AREA).astype(np.float32)/255, (0, 0), .6)); save('fx_chochin', np.dstack([np.clip(c, 0, 1), a]))
if __name__ == '__main__':
    main(); chochin()
    if len(sys.argv) > 1:
        T = []
        for n in MADE: p = cv2.imread(f'{O}{n}.png', -1).astype(np.float32); p = cv2.resize(p, (int(p.shape[1]*380/p.shape[0]) if p.shape[0] > 300 else 1140, 380 if p.shape[0] > 300 else 285)); T.append(p[..., :3]*(p[..., 3:]/255)+np.array([96, 88, 80.])*(1-p[..., 3:]/255))
        rows, r, w = [], [], 0
        for t in T:
            t = np.pad(t, ((0, 380-t.shape[0]), (0, 8), (0, 0)))
            if w+t.shape[1] > 2000: rows.append(r); r, w = [], 0
            r.append(t); w += t.shape[1]
        rows.append(r); cv2.imwrite(sys.argv[1], np.vstack([np.pad(np.hstack(r), ((0, 6), (0, 2010-sum(t.shape[1] for t in r)), (0, 0))) for r in rows]).astype(np.uint8))
