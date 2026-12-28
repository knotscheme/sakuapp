"""依頼板の絵。板と紙はもらった絵（art/raw/irai_board・irai_paper）、妖怪は図鑑の絵から墨絵に起こす。FONTS=書体の置き場 python tools/rbx_irai.py
→ ui/bg_irai.jpg、irai_kami1〜3.png（紙・影・釘）、irai_sumi1〜5.png（墨絵 512×340 が 2×3）、irai_in.png（朱印）"""
import os, re, cv2, numpy as np
from PIL import Image, ImageDraw, ImageFont
R_ = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); O = f'{R_}/art/rbx/ui'; F = os.environ['FONTS']; st = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
def noise(h, w, cell, seed, o=4):
    r = np.random.default_rng(seed); z = np.zeros((h, w), np.float32); k = 1.
    for i in range(o): z += k*cv2.resize(r.random((max(2, int(h/cell*2**i)+1), max(2, int(w/cell*2**i)+1))).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC); k *= .5
    return (z-z.min())/(z.max()-z.min())
blur = lambda a, s: cv2.GaussianBlur(a, (0, 0), s)
# ---- 板
Image.open(f'{R_}/art/raw/irai_board.jpg').convert('RGB').resize((1024, 576), Image.LANCZOS).save(f'{O}/bg_irai.jpg', quality=93)
# ---- 紙：地の灰色から切り抜き、影と釘を付ける
P = np.asarray(Image.open(f'{R_}/art/raw/irai_paper.jpg').convert('RGB')).astype(np.float32); PAD = 26; BOX = []
def nail(im, x, y, s, seed):       # 鉄の丸釘：下に短い影、左上に照り
    h, w = im.shape[:2]; yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); r = np.hypot(xx-x, yy-y)*(1+.10*np.sin(3*np.arctan2(yy-y, xx-x)+seed))
    sh = np.exp(-(((xx-x-4)/(s*1.15))**2+((yy-y-7)/(s*1.35))**2)*1.1)*.62; a = np.clip(s+.6-r, 0, 1); lit = np.clip(.30-.45*((xx-x)+(yy-y))/s/1.6, 0, 1)+.5*np.exp(-((xx-x+s*.35)**2+(yy-y+s*.4)**2)/(s*.3)**2)
    c = np.stack([44+92*lit, 38+80*lit, 36+72*lit], -1)*(.75+.5*noise(h, w, 5, seed))[..., None]
    rust = np.exp(-((r-s*1.2)/(s*.8))**2)*.35; im[..., :3] = im[..., :3]*(1-rust[..., None])+np.array([92, 50, 26])*rust[..., None]
    im[..., :3] *= (1-sh*im[..., 3]/255)[..., None]; im[..., :3] = im[..., :3]*(1-a[..., None])+c*a[..., None]; im[..., 3] = np.maximum(im[..., 3], a*255)
for i, (x0, x1) in enumerate(((20, 446), (446, 898), (898, 1330))):
    p = P[40:716, x0:x1]; bg = np.median(p[:12].reshape(-1, 3), 0); sat = p.max(2)-p.min(2); d = np.maximum(p.mean(2)-bg.mean(), (sat-6)*1.6); m = (d > 17).astype(np.uint8)
    n, lab, stt, _ = cv2.connectedComponentsWithStats(m, connectivity=4); m = (lab == 1+np.argmax(stt[1:, 4])).astype(np.uint8); ff = np.pad(1-m, 1, constant_values=1); _, l2 = cv2.connectedComponents(ff, connectivity=4); m = (l2[1:-1, 1:-1] != l2[0, 0]).astype(np.float32)
    a = st(.35, .8, blur(m, .9)); core = cv2.erode(m, np.ones((5, 5))); q = p.copy(); q = np.where((core > 0)[..., None], p, (np.stack([blur(p[..., c]*core, 2) for c in range(3)], -1)+.02*np.median(p[core > 0], 0))/(blur(core, 2)+.02)[..., None]*.86)
    ys, xs = np.where(m > 0); ya, yb, xa, xb = ys.min(), ys.max()+1, xs.min(), xs.max()+1; q, a = q[ya:yb, xa:xb], a[ya:yb, xa:xb]; h, w = a.shape
    A = np.pad(a, PAD); C = np.pad(q, ((PAD, PAD), (PAD, PAD), (0, 0))); sh = np.maximum(blur(np.roll(A, (12, 7), (0, 1)), 9)*.72, blur(np.roll(A, (5, 3), (0, 1)), 3)*.6)
    al = A+(1-A)*sh; im = np.dstack([C*(A/np.maximum(al, 1e-3))[..., None], al*255]).astype(np.float32); k = 1.18-.06*(i == 2); im[..., :3] *= [.94*k/1.06, .93*k/1.06, .92*k/1.06]
    for nx, ny in (((.5, .035),), ((.09, .04), (.91, .045)), ((.80, .04),))[i]: nail(im, PAD+nx*w, PAD+ny*h, 9.5, int(i*3+nx*7))
    Image.fromarray(np.clip(im, 0, 255).astype(np.uint8), 'RGBA').save(f'{O}/irai_kami{i+1}.png'); BOX.append((w, h, im.shape[1], im.shape[0]))
print('紙（中身・全体）', BOX)
# ---- 墨絵
CW, CH = 512, 340
def sumi(im, crop=None, seed=1, zoom=.95, turn=0, wash=1., line=1.):
    im = im.convert('RGBA'); im = im.crop(im.getchannel('A').point(lambda v: 255*(v > 40)).getbbox())
    if turn: im = im.rotate(turn, Image.BICUBIC, expand=True); im = im.crop(im.getbbox())
    w, h = im.size; c = crop or (0, 0, 1, min(1, w*.92/h) if h > w*1.12 else 1); im = im.crop((int(c[0]*w), int(c[1]*h), int(c[2]*w), int(c[3]*h))); cut = c[3] < .995
    w, h = im.size; k = min(CW*zoom/w, CH*(.97 if cut else .93)/h); im = im.resize((max(1, int(w*k)), max(1, int(h*k))), Image.LANCZOS); T = Image.new('RGBA', (CW, CH)); T.paste(im, ((CW-im.width)//2, CH-im.height if cut else (CH-im.height)//2)); T = np.asarray(T).astype(np.float32)/255
    # 筆のゆらぎ
    yy, xx = np.mgrid[0:CH, 0:CW].astype(np.float32); T = cv2.remap(T, xx+(noise(CH, CW, 34, seed)-.5)*7, yy+(noise(CH, CW, 30, seed+1)-.5)*7, cv2.INTER_LINEAR); a = T[..., 3]; g = (T[..., :3]@np.array([.36, .52, .12], np.float32))
    s = a > .5; lo, hi = np.percentile(g[s], (3, 97)); g = np.clip((g-lo)/(hi-lo+1e-3), 0, 1); w_ = blur(a, 22)+1e-3; loc = blur(g*a, 22)/w_; g = np.clip(.5+(g-loc)*1.25+(loc-.5)*.62, 0, 1); g = np.where(a > .02, g, 1)
    e = blur(g*a+(1-a), 1.0)-1.0*blur(g*a+(1-a), 2.6); ln = st(.012, .085, -e)*a                       # 中の線
    tone = .92*st(.40, .10, g)+.40*st(.72, .36, g)+.13; tone = np.clip(blur(tone, 1.3), 0, 1)*a; n1 = noise(CH, CW, 70, seed+2); dry = st(.30, .52, noise(CH, CW, 7, seed+3, 2)*.55+n1*.45+tone*.42)       # 濃淡と、かすれ
    tone = tone*(.62+.38*dry)*(.82+.36*n1); edge = np.clip(blur(a, 1.6+0)-blur(a, 6), 0, 1); thick = .7+1.3*noise(CH, CW, 60, seed+4); rim = st(.25, .75, np.clip(cv2.morphologyEx(a, cv2.MORPH_GRADIENT, np.ones((5, 5))), 0, 1)*thick)*.95
    ink = 1-(1-tone*.95*wash)*(1-ln*.85*line)*(1-rim)
    halo = blur(a, 16)*st(.42, .72, noise(CH, CW, 90, seed+5))*.20*(1-a)                                  # うしろの薄墨
    r = np.random.default_rng(seed+6); sp = np.zeros((CH*2, CW*2), np.float32); ys, xs = np.where(rim > .5)
    for _ in range(26): j = r.integers(len(ys)); q = r.normal(0, 26, 2); cv2.circle(sp, (int((xs[j]+q[0])*2), int((ys[j]+q[1])*2)), int(max(1, r.exponential(2.2))), float(r.uniform(.35, .9)), -1, cv2.LINE_AA)
    ink = np.maximum(np.maximum(ink, halo), cv2.resize(sp, (CW, CH), interpolation=cv2.INTER_AREA))
    if cut: ink *= st(1.0, .70, (yy/CH)+(noise(CH, CW, 26, seed+7)-.5)*.30*st(.6, .8, yy/CH))                 # 下は筆を抜く
    m = np.minimum.reduce([xx, yy, CW-1-xx]); ink *= st(0, 7, m); return np.clip(ink, 0, 1)
ui = lambda n: Image.open(f'{O}/{n}.png'); src = open(f'{R_}/rbx/src/shared/Irai.luau').read(); keys = re.findall(r'k = "(#?[a-z]+)"', src)
CROP = dict(kamaitachi=(0, 0, 1, 1), gama=(0, 0, 1, 1), oboro=(0, 0, 1, 1), mokugyo=(0, 0, 1, .80), chochin=(0, 0, 1, 1), katashiro=(0, 0, 1, .62), oni=(0, 0, .80, .56), datara=(0, 0, 1, .52), tengu=(0, 0, 1, .55), karakasa=(0, 0, 1, .72), ningyo=(0, 0, 1, .52), honeonna=(0, 0, 1, .56), gashadokuro=(0, 0, 1, .60), shamisen=(0, 0, 1, .66), nunobito=(0, 0, 1, .50), teshoji=(0, 0, 1, .74), jorogumo=(0, 0, 1, .86), yanushi=(0, 0, 1, .74), momen=(0, 0, 1, .82), dorotabo=(0, 0, 1, .66), karasu=(0, 0, 1, .60), kappa=(0, 0, 1, .60), gaki=(0, 0, 1, .74))
def blade(turn, n, both=False):
    s = ui(n); s = s if both else s.crop((0, 0, s.width, int(s.height*.45))); return s
def arc(seed):                   # 奥義：円を描く一筆
    yy, xx = np.mgrid[0:CH, 0:CW].astype(np.float32); xx = xx+(noise(CH, CW, 60, 31)-.5)*22; yy = yy+(noise(CH, CW, 60, 32)-.5)*18+(noise(CH, CW, 9, 33)-.5)*5; dx, dy = (xx-262)/196, (yy-172)/138; r = np.hypot(dx, dy); th = (np.arctan2(dy, dx)/np.pi/2+.62) % 1; w = .17*np.maximum(np.sin(np.pi*np.clip(th*1.05, 0, 1)), 0)**.5*(1.1-.75*th)+.015
    hair = cv2.remap(noise(128, 1024, 10, seed, 2), (th*1023).astype(np.float32), (np.clip((r-1)/w*.5+.5, 0, 1)*127).astype(np.float32), cv2.INTER_LINEAR); return st(1, .82, np.abs(r-1)/w)*st(-.02, .03, th)*st(1, .95, th)*np.clip(1.15-st(.25, 1, th)*1.7*(1-hair), 0, 1)*.93
def kimono(a):      # 女郎蜘蛛：胸から腹へ黒い着物を着せ、帯を締める。腹の下に垂れた線は消す（脚は残す）
    Q = 2.148; Z = 4; pt = lambda L: (np.array(L, np.float32)/Q*Z).astype(np.int32)
    def fill(*L): m = np.zeros((CH*Z, CW*Z), np.uint8); [cv2.fillPoly(m, [pt(q)], 255) for q in L]; return cv2.resize(m, (CW, CH), interpolation=cv2.INTER_AREA).astype(np.float32)/255
    def hair(w, *L): m = np.zeros((CH*Z, CW*Z), np.uint8); [cv2.polylines(m, [pt(q)], False, 255, int(w*Z), cv2.LINE_AA) for q in L]; return cv2.resize(m, (CW, CH), interpolation=cv2.INTER_AREA).astype(np.float32)/255
    n = noise(CH, CW, 9, 71, 3)
    yy, xx = np.mgrid[0:CH, 0:CW].astype(np.float32); wx, wy = (noise(CH, CW, 46, 72, 2)-.5)*15, (noise(CH, CW, 40, 73, 2)-.5)*13; fude = lambda m: cv2.remap(m, xx+wx, yy+wy, cv2.INTER_LINEAR)*st(.10, .42, noise(CH, CW, 24, 74, 3))      # 線は、筆のゆれと、かすれ
    a = np.maximum(a, blur(fill([(626, 290), (700, 300), (800, 380), (806, 470), (700, 500), (620, 490)], [(486, 474), (560, 482), (590, 520), (540, 540), (490, 520)]), 3)*(.66+.16*n))
    robe = fill([(496, 200), (560, 204), (650, 204), (700, 214), (770, 236), (820, 262), (822, 292), (786, 330), (752, 352), (728, 330), (700, 300), (652, 290), (640, 350), (626, 430), (640, 472), (560, 486), (488, 470), (516, 420), (512, 340), (512, 268)])
    a = np.maximum(a, robe*(.90+.08*n))
    fold = hair(1.0, [(700, 232), (712, 262), (728, 300)], [(752, 246), (760, 282), (764, 330)], [(536, 330), (532, 370), (536, 404)], [(612, 320), (604, 360), (606, 400)], [(660, 222), (672, 252), (676, 276)])
    eri = hair(2.1, [(520, 212), (548, 262), (584, 318)], [(632, 208), (604, 262), (560, 330)], [(508, 222), (538, 276), (572, 330)])
    obi = hair(1.9, [(514, 408), (566, 418), (630, 408)], [(500, 456), (560, 470), (634, 458)]); knot = hair(1.0, [(512, 432), (566, 444), (630, 432)])
    a = a*(1-fude(fold)*.50)*(1-fude(eri)*.86)*(1-fude(obi)*.84)*(1-fude(knot)*.5)
    a = a*(1-blur(fill([(530, 556), (640, 604), (752, 590), (752, 733), (530, 733)], [(794, 560), (812, 560), (812, 700), (794, 700)]), 1.6))
    return np.clip(a, 0, 1)
out = []
for i, k in enumerate(keys):
    if k == '#parry': h_ = ui('hero_mumei'); a = sumi(h_, (.0, .13, .60, .50), 90, 1.0); yy, xx = np.mgrid[0:CH, 0:CW].astype(np.float32); f_ = noise(CH, CW, 40, 95)-.5; a *= st(425, 335, xx+f_*70)*np.maximum(st(20, 100, yy-.30*np.maximum(xx-300, 0)+f_*80), st(265, 235, xx))       # 柄を握る手と、刃（顔の下から）
    elif k == '#clean': a = sumi(blade(0, 'sword_mumei', True), None, 91, .98, 14, 1.1)
    elif k == '#ougi': a = np.maximum(arc(92), sumi(blade(0, 'sword_mumei'), None, 93, .99, 33, 1.15))
    else: a = sumi(ui('book_'+k), CROP.get(k), i*11+5); a = kimono(a) if k == 'jorogumo' else a
    out.append(a)
for p in range(0, len(out), 6):
    A = np.zeros((1024, 1024), np.float32)
    for j, a in enumerate(out[p:p+6]): y, x = divmod(j, 2); A[y*CH:y*CH+CH, x*CW:x*CW+CW] = a
    Image.fromarray(np.dstack([np.full_like(A, 27), np.full_like(A, 23), np.full_like(A, 22), A*255]).astype(np.uint8), 'RGBA').save(f'{O}/irai_sumi{p//6+1}.png')
# ---- 朱印：済（256）と、名（128×256 が 6×2）
W = Image.new('L', (1024, 512)); D = ImageDraw.Draw(W); f1 = lambda s: ImageFont.truetype(f'{F}/yuji-syuku-japanese-400-normal.woff', s); f2 = lambda s: ImageFont.truetype(f'{F}/shippori-mincho-japanese-700-normal.woff', s)
D.ellipse((10, 10, 246, 246), outline=255, width=13); D.ellipse((30, 30, 226, 226), outline=255, width=4); D.text((128, 126), '済', font=f1(142), fill=255, anchor='mm', stroke_width=3)
who = list(dict.fromkeys(re.findall(r'who = "([^"]+)"', src))); pos = {}
for i, n in enumerate(who):
    x, y = 256+i % 6*128, i//6*256; h = 26+76*len(n); D.rounded_rectangle((x+16, y+6, x+112, y+6+h), 13, fill=255); D.rounded_rectangle((x+23, y+13, x+105, y-1+h), 8, outline=0, width=3); pos[n] = i
    for j, c in enumerate(n): D.text((x+64, y+6+13+38+76*j), c, font=f2(68 if len(n) > 1 else 78), fill=0, anchor='mm', stroke_width=1)
a = np.asarray(W).astype(np.float32)/255; h, w = a.shape; yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); a = cv2.remap(a, xx+(noise(h, w, 14, 7, 2)-.5)*5, yy+(noise(h, w, 14, 8, 2)-.5)*5, cv2.INTER_LINEAR); a = st(.3, .7, blur(a, 1.3)); worn = noise(h, w, 9, 9, 3)*.6+noise(h, w, 80, 10, 2)*.4
a *= .30+.70*st(.27, .40, worn); a *= .86+.14*noise(h, w, 40, 11); Image.fromarray(np.dstack([np.full_like(a, 168), np.full_like(a, 34), np.full_like(a, 24), a*255]).astype(np.uint8), 'RGBA').save(f'{O}/irai_in.png'); print('印', pos); print('墨絵', {k: i for i, k in enumerate(keys)})
