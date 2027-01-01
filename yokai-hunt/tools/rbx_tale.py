"""書き物「物語」の挿絵 art/rbx/ui/tale_<名前>.png（紙の上に筆で置いた絵。縁は筆のかすれで抜く）。python tools/rbx_tale.py [名前…]"""
import os, sys, cv2, numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); RAW = R+'/art/raw/'; W, H = 960, 768; st = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
def noise(h, w, fx, fy, o=4, seed=0):
    r = np.random.default_rng(seed); a = np.zeros((h, w), np.float32); k = 1.
    for i in range(o): a += k*cv2.resize(r.random((max(2, fy*2**i), max(2, fx*2**i))).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC); k *= .5
    a -= a.min(); return a/a.max()
def bg(n, cx=.5, cy=.5, z=1.):      # 5:4 に切り出す。z 倍に寄る
    im = cv2.imread(f'{RAW}{n}.jpg').astype(np.float32)/255; h, w = im.shape[:2]; ch = h/z; cw = ch*W/H; x0 = np.clip(cx*w-cw/2, 0, w-cw); y0 = np.clip(cy*h-ch/2, 0, h-ch); s = W/cw
    return np.clip(cv2.warpAffine(im, np.float32([[s, 0, -x0*s], [0, s, -y0*s]]), (W, H), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT), 0, 1)
class Pic(np.ndarray):
    def __bool__(self): return True
def new(n):      # 描き起こした絵 art/raw/tale_<名前>.jpg があれば、それを使う
    return bg('tale_'+n).view(Pic) if os.path.exists(f'{RAW}tale_{n}.jpg') else None
def mist(im, y0, y1, k, seed=1): n = noise(H, W, 5, 3, 4, seed); yy = np.arange(H)[:, None]/H; a = (k*st(y0, (y0+y1)/2, yy)*(1-.35*st((y0+y1)/2, y1, yy))*(.35+.9*n))[..., None].clip(0, 1); return im*(1-a)+np.float32((.70, .72, .70))*a
def sky(im, back, dim=1., tint=(1, 1, 1), low=1.):      # 撮った一枚の、何も無い空に、霧の景色を入れる
    c = np.median(im[int(H*.02):int(H*.10), int(W*.02):int(W*.12)].reshape(-1, 3), 0); m = (np.abs(im-c).max(2) < .035).astype(np.uint8); m[int(H*low):] = 0; m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((3, 3))); n, l = cv2.connectedComponents(m); k = [i for i in range(1, n) if (l == i).sum() > W*H*.002]
    a = cv2.GaussianBlur(np.isin(l, k).astype(np.float32), (0, 0), 1.2)[..., None]; q = cv2.GaussianBlur(np.asarray(back, np.float32), (0, 0), 2.2)*dim*np.float32(tint); return im*(1-a)+q*a
def paint(im, seed, warm=.0, soft=False):      # 筆で描いた絵にそろえる：面をならし、墨の線を起こし、色を枯らす
    u = (np.clip(im, 0, 1)*255).astype(np.uint8)
    for _ in range(2): u = cv2.bilateralFilter(u, 9, 34, 7)
    a = u.astype(np.float32)/255; g = cv2.cvtColor(a, cv2.COLOR_BGR2GRAY); d = cv2.GaussianBlur(g, (0, 0), 1.1)-.975*cv2.GaussianBlur(g, (0, 0), 2.6); ln = 1-np.clip((-d+.0015)*34, 0, 1)*.72
    g = g[..., None]; a = g+(a-g)*.62; lo, hi = (np.percentile(g, .6), np.percentile(g, 99.3)+.03) if soft else (np.percentile(g, 1.5), np.percentile(g, 99)); a = np.clip((a-lo)/(hi-lo), 0, 1)**.86; paper = np.float32((.745, .845, .895)); inkc = np.float32((.085, .075, .075)); g2 = a.mean(2, keepdims=True); col = a/np.maximum(g2, 1e-3)
    gr = noise(H, W, 260, 200, 2, seed)[..., None]; g2 = np.clip(g2+(gr-.5)*.10, 0, 1); out = (inkc+(paper-inkc)*g2)*np.clip(col, .55, 1.6)**.8*ln[..., None]; out = out*(1+(noise(H, W, 6, 5, 4, seed+3)[..., None]-.5)*.14)
    y, x = np.mgrid[0:H, 0:W].astype(np.float32); e = np.minimum(np.minimum(x, W-1-x)/W, np.minimum(y, H-1-y)/H*.8); n = noise(H, W, 9, 7, 5, seed+7); s = cv2.GaussianBlur(noise(H, W, 14, 240, 2, seed+9), (0, 0), .8); al = st(.0, .05, e-.075*n+.012*(s-.5)-.004); return np.clip(out, 0, 1), al
def tray(im, x, y, s):
    c = cv2.imread(RAW+'ch3_props.jpg').astype(np.float32)/255; h, w = c.shape[:2]; c = c[int(h*.52):int(h*.99), int(w*.03):int(w*.30)]; d = np.abs(c-c[:6, :6].mean((0, 1))).max(2); m = (d > .10).astype(np.uint8); m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((15, 15))); m = cv2.erode(m, np.ones((3, 3))).astype(np.float32)
    k = s*W/c.shape[1]; c = cv2.resize(c, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC); m = cv2.GaussianBlur(cv2.resize(m, (c.shape[1], c.shape[0])), (0, 0), 1.2); x0, y0 = int(x*W-c.shape[1]/2), int(y*H-c.shape[0]); a = np.zeros((H, W), np.float32); q = np.zeros((H, W, 3), np.float32); a[y0:y0+len(c), x0:x0+c.shape[1]] = m; q[y0:y0+len(c), x0:x0+c.shape[1]] = c*.62; return im*(1-a[..., None])+q*a[..., None]
def umi():      # 七章の四枚目：霧の沖に立つ海坊主の影。胸の角灯だけが、ともっている
    c = cv2.imread(RAW+'umibozu_sheet.jpg').astype(np.float32)/255; h, w = c.shape[:2]; c = c[int(h*.17):int(h*.84), int(w*.352):int(w*.667)]; d = np.abs(c-c[:6, :6].mean((0, 1))).max(2); m = cv2.morphologyEx((d > .14).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5)))
    n, l, z, _ = cv2.connectedComponentsWithStats(m); m = (l == 1+z[1:, 4].argmax()).astype(np.float32); m = cv2.erode(m, np.ones((3, 3))); k = H*.66/c.shape[0]; c = cv2.resize(c, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC); m = cv2.GaussianBlur(cv2.resize(m, (c.shape[1], c.shape[0])), (0, 0), 1.2)
    im = cv2.GaussianBlur(bg('key_ch7', .405, .40, 2.6), (0, 0), 3); x0, y0 = int(W*.52-c.shape[1]/2), int(H*.94-c.shape[0]); a = np.zeros((H, W), np.float32); q = np.zeros((H, W, 3), np.float32); a[y0:y0+len(c), x0:x0+c.shape[1]] = m; q[y0:y0+len(c), x0:x0+c.shape[1]] = c; q = q*.10+cv2.GaussianBlur(q, (0, 0), 5)*.10+np.float32((.20, .19, .17)); im = im*(1-a[..., None])+q*a[..., None]
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); cx, cy = x0+c.shape[1]*.385, y0+c.shape[0]*.55; r = np.hypot(xx-cx, (yy-cy)*.8)/H; im = im+(np.exp(-(r/.045)**2)*.75+np.exp(-(r/.20)**2)*.30)[..., None]*np.float32((.30, .62, 1.)); e = sum(np.exp(-((xx-ex)/w_)**2-((yy-ey)/6.)**2) for ex, ey, w_ in ((389, 314, 4.5), (433, 310, 7.5))); im = im+e[..., None]*np.float32((.72, .80, .82)); v = (st(.52, .70, yy/H)*(.86+.14*noise(H, W, 5, 3, 4, 11)))[..., None]; return im*(1-v)+np.float32((.66, .68, .66))*(1-.25*st(.75, 1., yy/H))[..., None]*v      # 肌や体つきが見えないよう、影だけにして、胸から下は霧に入れる
def nue():      # 八章の四枚目：湯に沈んだ座敷の奥に立つ、三人ぶんの影。目だけが、薄く光る
    c = cv2.imread(RAW+'nue_sheet.jpg').astype(np.float32)/255; h, w = c.shape[:2]; c = c[int(h*.18):int(h*.94), int(w*.30):int(w*.703)]; d = np.abs(c-c[:6, :6].mean((0, 1))).max(2); m = cv2.morphologyEx((d > .14).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5)))
    n, l, z, _ = cv2.connectedComponentsWithStats(m); k = 1+z[1:, 4].argmax(); x, y, w_, h_ = z[k][:4]; m = (l == k).astype(np.float32)[y:y+h_, x:x+w_]; c = c[y:y+h_, x:x+w_]; k = min(H*.50/h_, W*.60/w_); m = cv2.GaussianBlur(cv2.resize(m, None, fx=k, fy=k), (0, 0), 1.6); c = cv2.resize(c, (m.shape[1], m.shape[0]))
    im = np.array(bg('key_ch8_oku', .5, .5, 1.0)); x0, y0 = int(W*.5-c.shape[1]/2), int(H*.80-c.shape[0]); a = np.zeros((H, W), np.float32); q = np.zeros((H, W, 3), np.float32); a[y0:y0+len(c), x0:x0+c.shape[1]] = m*.94; q[y0:y0+len(c), x0:x0+c.shape[1]] = c; q = q*.42+np.float32((.095, .085, .075)); im = im*(1-a[..., None])+q*a[..., None]; return mist(im, .62, 1.05, .55, 13)
def kare(im, k): g = im.mean(2, keepdims=True); return g+(im-g)*k      # 色を枯らす。ほこりの足跡を、汚れの赤みに見せない
def dan():      # 二章の四枚目：屋上の月の下に立つ、段数え
    im = np.array(bg('y2_okujo', .52, .62, 1.18)); im = np.clip(im*np.float32((1.25, 1.2, 1.18)), 0, 1); q = cv2.imread(R+'/art/rbx/ui/book_dankazoe.png', -1).astype(np.float32)/255; y, x = np.nonzero(q[..., 3] > .05); q = q[y.min():y.max()+1, x.min():x.max()+1]; k = H*.52/q.shape[0]
    c, m = cv2.resize(q[..., :3]*q[..., 3:], None, fx=k, fy=k, interpolation=cv2.INTER_AREA), cv2.resize(q[..., 3], None, fx=k, fy=k, interpolation=cv2.INTER_AREA); h, w = m.shape; x0, y0 = int(W*.30-w/2), int(H*.90-h); yy, xx = np.mgrid[0:H, 0:W]
    sh = np.exp(-(((xx-x0-w*.5)/(w*.52))**2+((yy-y0-h*.97)/(h*.075))**2))*.62; im = im*(1-sh[..., None]); im[y0:y0+h, x0:x0+w] = im[y0:y0+h, x0:x0+w]*(1-m[..., None])+c*np.float32((.62, .52, .46)); return mist(im, .78, 1.1, .22, 15)
def kagi():      # 三章の三枚目：深さをちがえて、すり減った五つの鍵。真上から少し斜めに見る
    K, L = 1400, 900; im = np.full((L, K, 3), (.20, .165, .14), np.float32); n = noise(L, K, 40, 3, 4, 31)[..., None]; w = K/11; dep = {1: .24, 3: .43, 5: 1., 7: .62, 9: .81}
    for i in range(11):
        d = dep.get(i, 0.); x0, x1 = int(i*w)+5, int((i+1)*w)-5; y0, y1 = 150, int(800+d*26); base = np.float32((.70, .82, .88))*(1-.20*d); im[y0:y1, x0:x1] = base*(.86+.22*n[y0:y1, x0:x1]); im[y0:y1, x0:x0+5] *= .72; im[y1-16:y1, x0:x1] *= .62
        if d: yy, xx = np.mgrid[0:L, 0:K].astype(np.float32); e = ((xx-(x0+x1)/2)/(w*.40))**2+((yy-(y1-70-d*95))/(50+d*120))**2; m = np.exp(-e**2)*(.30+.55*d); im = np.where((xx[..., None] > x0) & (xx[..., None] < x1) & (yy[..., None] < y1), im*(1-m[..., None])+np.float32((.20, .27, .33))*m[..., None], im)
    for i in (1, 2, 4, 5, 6, 8, 9): x0, x1 = int(i*w-w*.30), int(i*w+w*.30); im[150:520, x0:x1] = np.float32((.055, .05, .05)); im[150:505, x0+8:x1-8] = np.float32((.13, .12, .12)); im[520:534, x0:x1] *= .55
    im[:150] = np.float32((.20, .165, .14))*(.7+.6*n[:150]); im[138:152] = np.float32((.24, .20, .18))      # 鍵の奥の布。赤いと、歯ぐきや血に見えるので灰色
    yy, xx = np.mgrid[0:L, 0:K].astype(np.float32); im *= (.52+.62*np.exp(-(((xx-K*.46)/(K*.40))**2+((yy-L*.62)/(L*.46))**2)))[..., None]
    im = kare(im, .55)
    return np.clip(cv2.warpPerspective(im, cv2.getPerspectiveTransform(np.float32([[0, 0], [K, 0], [K, L], [0, L]]), np.float32([[W*.13, H*.05], [W*.93, -H*.02], [W*1.10, H*.95], [-W*.08, H*1.04]])), (W, H), flags=cv2.INTER_AREA, borderMode=cv2.BORDER_REPLICATE), 0, 1)
def yonaki():      # 三章の四枚目：月明かりの音楽室で、唄を聞く夜鳴き
    im = np.array(mist(bg('key_y3_ongaku', .25, .62, 1.45), .9, 1.3, .2, 17)); x0 = None; im = cv2.GaussianBlur(im, (0, 0), 1.6)*.72; q = cv2.imread(R+'/art/rbx/ui/book_yopiano.png', -1).astype(np.float32)/255; y, x = np.nonzero(q[..., 3] > .05); q = q[y.min():y.max()+1, x.min():x.max()+1]; k = H*.74/q.shape[0]
    c, m = cv2.resize(q[..., :3]*q[..., 3:], None, fx=k, fy=k, interpolation=cv2.INTER_AREA), cv2.resize(q[..., 3], None, fx=k, fy=k, interpolation=cv2.INTER_AREA); h, w = m.shape; x0, y0 = int(np.clip(W*.655-w/2, 0, W-w)), int(H*.94-h); yy, xx = np.mgrid[0:H, 0:W]
    sh = np.exp(-(((xx-x0-w*.5)/(w*.50))**2+((yy-y0-h*.97)/(h*.08))**2))*.66; im = im*(1-sh[..., None]); im[y0:y0+h, x0:x0+w] = im[y0:y0+h, x0:x0+w]*(1-m[..., None])+kare(c, .45*st(.14, .40, c.mean(2, keepdims=True)))*np.float32((.96, .96, .94)); return np.clip(im, 0, 1)
P = dict(
 op1=lambda: mist(bg('temple_summit', .32, .5, 1.0), .5, 1., .5), op2=lambda: mist(bg('forest_key', .5, .5, 1.12), .35, .9, .45, 3), op3=lambda: (lambda q: q and mist(sky(q, bg('key_thumb', .08, .3, 1.7), .80, (1.10, 1.0, .92)), .72, 1.1, .14))(new('op3')) or mist(bg('ui_shrine', .28, .52, 1.05), .5, 1., .4),
 a1=lambda: mist(bg('forest_key', .0, .75, 1.5), .55, 1., .3, 5), a2=lambda: bg('house_inside', .52, .52, 1.12), a3=lambda: bg('key_thumb', .60, .5, 1.0), a4=lambda: new('a4') or bg('ui_room', .36, .5, 1.0),
 b1=lambda: bg('key_ch2', .55, .55, 1.0), b2=lambda: new('b2') or bg('temple_hall', .5, .5, 1.0), b3=lambda: bg('temple_pond', .38, .5, 1.0), b4=lambda: (lambda q: q and mist(sky(q, bg('temple_summit', .8, .0, 1.5), .95), .66, 1.1, .28, 8))(new('b4')) or mist(bg('temple_summit', .55, .5, 1.0), .7, 1.1, .4, 8),
 c1=lambda: bg('village_ch3', .62, .5, 1.0), c2=lambda: bg('kura_ch3', .55, .5, 1.0), c3=lambda: new('c3') or bg('well_ch3', .52, .5, 1.0), d1=lambda: new('d1'), d2=lambda: new('d2'), d3=lambda: new('d3'), d4=lambda: new('d4'), **{k: (lambda k=k: new(k)) for k in ('e1', 'e2', 'e3', 'e4', 'f2', 'f3')},
 f1=lambda: mist(sky(new('f1'), bg('temple_summit', .5, .3, 1.4), .22, (1.12, 1.0, .92), .46), .5, .75, .10, 4), f4=lambda: mist(sky(new('f4'), bg('key_thumb', .08, .3, 1.7), 1.0, (1.02, 1.0, .98)), .42, .75, .34, 6), c4=lambda: new('c4') or tray(tray(bg('ui_room', .34, .5, 1.0), .34, .93, .20), .60, .95, .20),
 g1=lambda: bg('key_ch7', .98, .62, 1.35), g2=lambda: bg('key_ch7', .36, 1.0, 1.5), g3=lambda: mist(bg('key_ch7', .24, .30, 1.9), .7, 1.1, .35, 7), g4=umi,
 h1=lambda: mist(bg('key_ch8', .5, .5, 1.0), .72, 1.1, .3, 9), h2=lambda: bg('key_ch8_yu', .22, .5, 1.25), h3=lambda: bg('key_ch8_kyaku', .5, .5, 1.0), h4=nue,
    i1=lambda: bg('key_y1_kyoshitsu', .52, .52, 1.12), i2=lambda: bg('key_y1_shashin', .27, .5, 1.42), i3=lambda: bg('key_y1_kodo', .5, .5, 1.0), i4=lambda: mist(bg('key_y1_hokora_ie', .25, .55, 1.42), .72, 1.1, .3, 12),
    j1=lambda: mist(kare(bg('y2_dan', .5, .5, 1.0), .55), .80, 1.15, .22, 14), j2=lambda: kare(bg('y2_kagami', .48, .50, 1.22), .8), j3=lambda: kare(bg('y2_fuda', .46, .46, 1.38), .9), j4=dan,
    k1=lambda: mist(bg('key_y3_ongaku', .75, .62, 1.42), .55, 1.0, .18, 16), k2=lambda: bg('key_y3_ongaku', .22, .50, 1.44), k3=kagi, k4=yonaki)
NEW = ('op3', 'a4', 'b2', 'b4', 'c3', 'c4', 'd1', 'd2', 'd3', 'd4', 'e1', 'e2', 'e3', 'e4', 'f1', 'f2', 'f3', 'f4')
if __name__ == '__main__':
    os.makedirs(R+'/art/rbx/ui', exist_ok=True)
    for i, n in enumerate(P):
        if sys.argv[1:] and n not in sys.argv[1:]: continue
        o, a = paint(P[n](), 20+i, soft=n in NEW and os.path.exists(f'{RAW}tale_{n}.jpg')); f = np.float32((.72, .83, .88)); o = o*(a[..., None] > .003)+f*(a[..., None] <= .003); cv2.imwrite(f'{R}/art/rbx/ui/tale_{n}.png', (np.dstack([o, a])*255+.5).astype(np.uint8)); print(n)
