"""討伐の旗と絵馬の質感 raidflag（2×2 のうち、上の左＝獅子の絵の旗、上の右＝字の旗…縦長二枚＋下は使わない）。
左半分＝絵の旗（1:2）、右半分＝字の旗（1:2）。催しごとに作り替える。 FONTS=字の置き場 python tools/raid_flag.py"""
import os, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); W, H = 1024, 2048; rng = np.random.default_rng(3)
F = lambda s: ImageFont.truetype(os.environ['FONTS']+'/yuji-syuku-japanese-400-normal.woff', s)
def nz(s, w=W, h=H):
    a = np.asarray(Image.fromarray((rng.random((max(2, h//s), max(2, w//s)))*255).astype(np.uint8)).resize((w, h), Image.BICUBIC), np.float32)/255; return a
def cloth(c):      # 布の織り目と、色むら
    y, x = np.mgrid[0:H, 0:W]; k = 1+.10*(nz(90)-.5)+.12*(nz(14)-.5)+.05*np.sin(x*2.1)*np.sin(y*2.1); return np.clip(np.array(c, np.float32)[None, None]*k[..., None], 0, 255)
def brush(d_, s, x, y, size, col, step):      # 縦書き。にじんだ縁とかすれ
    m = Image.new('L', (W, H), 0); d = ImageDraw.Draw(m)
    for i, ch in enumerate(s): d.text((x, y+i*step), ch, font=F(size), fill=255, anchor='mm', stroke_width=size//46, stroke_fill=255)
    a = np.asarray(m.filter(ImageFilter.GaussianBlur(3)), np.float32)/255; a = np.clip((a-.38+.22*(nz(10)-.5))*6, 0, 1); a *= np.clip(1.25-.9*(nz(5)*nz(60) > .52), .35, 1); return d_*(1-a[..., None])+np.array(col, np.float32)*a[..., None]
def edge(im, c, w=46):      # 縁の太い筋と細い筋
    for a, b in ((0, w), (w+16, w+24)):
        m = np.zeros((H, W), bool); m[a:H-a, a:W-a] = True; m[b:H-b, b:W-b] = False; k = .85+.3*nz(20)[m][:, None]; im[m] = np.array(c, np.float32)*k
    return im
# 絵の旗：生成りの布に、獅子の絵。下に朱の帯と名
im = cloth((206, 192, 164)); p = Image.open(f'{R}/art/raw/shishi_front.jpg').convert('RGB'); pw = W-96; ph = pw*4//3; p = np.asarray(p.resize((pw, ph), Image.LANCZOS), np.float32); y0 = 170
yy, xx = np.mgrid[0:ph, 0:pw]; e = np.minimum(np.minimum(xx, pw-xx), np.minimum(yy, ph-yy)); a = np.clip((e+60*(nz(60, pw, ph)-.5)+30*(nz(9, pw, ph)-.5))/34, 0, 1)[..., None]
w = im[y0:y0+ph, 48:48+pw]; w[:] = w*(1-a)+p*1.04*a*(w/np.array((206, 192, 164)))**.7
b = cloth((150, 34, 26)); yb = y0+ph+10; q = np.clip((np.mgrid[0:H, 0:W][0]-yb+26*(nz(40)-.5))/10, 0, 1)[..., None]; im = im*(1-q)+b*q
m = Image.new('L', (W, H), 0); d = ImageDraw.Draw(m); [d.text((W/2+(i-1)*285, (yb+H)/2-14), ch, font=F(270), fill=255, anchor='mm', stroke_width=5, stroke_fill=255) for i, ch in enumerate('大獅子')]
a = np.asarray(m.filter(ImageFilter.GaussianBlur(2)), np.float32)/255; a = np.clip((a-.36+.2*(nz(8)-.5))*6, 0, 1)[..., None]; im = im*(1-a)+np.array((232, 206, 138.))*a
A = edge(im, (34, 26, 24))
# 字の旗：朱の布に「正月討伐」。上に獅子の面
im = cloth((146, 32, 26)); s = np.asarray(Image.open(f'{R}/art/raw/shishi_parts.jpg').convert('RGB').crop((20, 40, 386, 380)), np.float32); g = np.abs(s-np.median(s[:20, :60], (0, 1))).max(2); from scipy import ndimage as nd
k = nd.binary_fill_holes(g > 26); lb, n = nd.label(k); k = lb == 1+np.argmax(nd.sum(k, lb, range(1, n+1))); s = np.dstack([s, nd.gaussian_filter(k.astype(np.float32), .8)*255]); f = Image.fromarray(np.clip(s, 0, 255).astype(np.uint8)).resize((760, 706), Image.LANCZOS)
c = Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)); d = ImageDraw.Draw(c); d.ellipse((W/2-370, 96, W/2+370, 836), fill=(222, 206, 172)); im = np.asarray(c, np.float32)*(1+.10*(nz(30)-.5))[..., None]; c = Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)); c.paste(f, (W//2-380, 118), f); im = np.asarray(c, np.float32).copy()
im = brush(im, '正月', W/2+185, 1070, 330, (240, 226, 196), 400); im = brush(im, '討伐', W/2-185, 1290, 330, (240, 226, 196), 400)
B = edge(im, (214, 172, 92))
o = np.concatenate([A, B], 1); y, x = np.mgrid[0:H, 0:W*2]; o *= (1+.07*np.sin(x/W*22+np.sin(y/400.)*1.4))[..., None]      # 風のひだの陰
Image.fromarray(np.clip(o*.92, 0, 255).astype(np.uint8)).resize((1024, 1024), Image.LANCZOS).save(f'{R}/art/rbx/raidflag_src.png')
# ---- 札場の絵馬・装いの掛け軸・刀の額（画面側が SurfaceGui で貼る。art/rbx/ui へ）
def resize(p, box, size): return Image.open(f'{R}/art/raw/{p}').convert('RGB').crop(box).resize(size, Image.LANCZOS)
def soft(w, h, m=26, k=1.):
    yy, xx = np.mgrid[0:h, 0:w]; e = np.minimum(np.minimum(xx, w-xx), np.minimum(yy, h-yy)); return np.clip((e+30*k*(nz(24, w, h)-.5)-4)/m, 0, 1)[..., None]
def write(c, s, x, y, size, col, step, w=2): d = ImageDraw.Draw(c); [d.text((x+(size*.62 if ch in '、。' else 0), y+i*step-(size*.62 if ch in '、。' else 0)), ch, font=F(size), fill=col, anchor='mm', stroke_width=w, stroke_fill=col) for i, ch in enumerate(s)]
w, h = 1024, 580; g = np.asarray(Image.open(f'{R}/art/rbx/plank_color.jpg').convert('RGB').resize((w, w)).crop((0, 0, w, h)), np.float32); bs = np.array((196, 168, 122.))*(.55+.45*g/g.mean()).clip(.5, 1.35); a = soft(560, h, 60, 2.); p = np.asarray(resize('shishi_front.jpg', (0, 60, 864, 955), (560, h)), np.float32); bs[:, :560] = bs[:, :560]*(1-a)+p*a
c = Image.fromarray(np.clip(bs, 0, 255).astype(np.uint8)); sm_ = (44, 28, 20); rd = (140, 26, 20)
write(c, '正月の討伐', 930, 84, 92, rd, 100, 3); write(c, '大獅子、鐘なし山に降りる', 818, 56, 42, sm_, 43, 1); write(c, '十二月二十七日から', 732, 74, 42, sm_, 48, 1); write(c, '一月十一日まで', 664, 74, 42, sm_, 48, 1); write(c, '一人から八人', 596, 280, 38, rd, 46, 1); c.save(f'{R}/art/rbx/ui/raid_ema.png')
w, h = 640, 1024; k = np.zeros((h, w, 3), np.float32)+np.array((38, 52, 44.)); y, x = np.mgrid[0:h, 0:w]; k *= (1+.16*np.sin(x*.19)*np.sin(y*.19)+.10*(nz(7, w, h)-.5))[..., None]; k[:, 34:44] = k[:, -44:-34] = (150, 118, 62); p = np.asarray(resize('look_shogatsu.jpg', (40, 20, 728, 1010), (520, 748)), np.float32); k[150:898, 60:580] = p; k[132:150, 60:580] = k[898:916, 60:580] = (160, 126, 66); k[:22] = k[-26:] = (46, 26, 18); Image.fromarray(np.clip(k, 0, 255).astype(np.uint8)).save(f'{R}/art/rbx/ui/raid_set.png')
w, h = 1024, 440; k = np.zeros((h, w, 3), np.float32)+np.array((30, 20, 16.)); k[14:-14, 14:-14] = (164, 128, 68); k[24:-24, 24:-24] = np.asarray(resize('hatsuhi_sword.jpg', (20, 190, 1324, 710), (976, 392)), np.float32)*1.15; Image.fromarray(np.clip(k, 0, 255).astype(np.uint8)).save(f'{R}/art/rbx/ui/raid_sword.png')
# ---- 展示台の横の「もらい方」：三つの手順と、集める品・要る刀の絵
HY = (30, 85, 1310, 372)
def cut(im, lo=14, hi=34):      # 無地の暗い背景から、品だけを抜く
    a = np.asarray(im.convert('RGB'), np.float32); bg = np.median(np.concatenate([a[:6].reshape(-1, 3), a[-6:].reshape(-1, 3)]), 0); g = np.abs(a-bg).max(2); m = nd.binary_fill_holes(nd.binary_closing(g > (lo+hi)/2, iterations=3)); lb, n = nd.label(m)
    if n > 1: s_ = nd.sum(m, lb, range(1, n+1)); m = np.isin(lb, 1+np.where(s_ > .02*s_.max())[0])
    q = nd.gaussian_filter(nd.binary_erosion(m, iterations=1).astype(np.float32), 1.)*255; o = Image.fromarray(np.dstack([a, q]).astype(np.uint8)); return o.crop(Image.fromarray((q > 40).astype(np.uint8)*255).getbbox())
w, h = 1024, 860; g = np.asarray(Image.open(f'{R}/art/rbx/plank_color.jpg').convert('RGB').resize((w, w)).crop((0, 0, w, h)), np.float32); k = np.array((204, 182, 142.))*(.62+.38*g/g.mean()).clip(.6, 1.3); k[:16] = k[-16:] = (46, 26, 18); k[:, :16] = k[:, -16:] = (46, 26, 18)
c = Image.fromarray(np.clip(k, 0, 255).astype(np.uint8)); d = ImageDraw.Draw(c); T_ = lambda s, x, y, z, col=sm_, a_='lm', sw=1: d.text((x, y), s, font=F(z), fill=col, anchor=a_, stroke_width=sw, stroke_fill=col)
T_('この装いと刀の、もらい方', w/2, 74, 66, rd, 'mm', 2); d.line((70, 126, w-70, 126), fill=rd, width=4)
def paste(im, x, y, bw, bh, ang=0):
    if ang: im = im.rotate(ang, Image.BICUBIC, expand=True)
    f = min(bw/im.width, bh/im.height); im = im.resize((int(im.width*f), int(im.height*f)), Image.LANCZOS); c.paste(im, (int(x-im.width/2), int(y-im.height/2)), im)
for i, y0 in enumerate((172, 404, 690)): d.ellipse((58, y0-34, 126, y0+34), fill=rd); T_('一二三'[i], 92, y0-2, 48, (240, 228, 200), 'mm')
T_('大獅子を倒して、品を集める', 150, 172, 46)
it = Image.open(f'{R}/art/raw/ui_items_raid.jpg').convert('RGB'); iw, ih = it.width//3, it.height//2
for i, s_ in enumerate(('獅子の金歯　四十', '唐草の布　六十', '初日の欠片　二十')): paste(cut(it.crop((i*iw+8, 8, (i+1)*iw-8, ih-8))), 250+i*270, 274, 150, 116); T_(s_, 250+i*270, 350, 30, sm_, 'mm', 0)
T_('二本の刀を、＋5まで鍛える', 150, 404, 46)
for x, f_, s_ in ((290, 'yaku', '約束　＋5'), (734, 'hyoka', '氷華　＋5')):
    im = Image.open(f'{R}/art/rbx/ui/sword_yakusoku.png').convert('RGBA') if f_ == 'yaku' else cut(Image.open(f'{R}/art/raw/hyoka_sword.jpg').crop(HY))
    im = im.crop(im.getchannel('A').point(lambda v: 255*(v > 40)).getbbox())
    if f_ == 'yaku': paste(im, x, 520, 400, 150)
    else:      # 鞘は設計図の下段から、花を除いて鞘だけを抜く
        raw = Image.open(f'{R}/art/raw/hyoka_sword.jpg').convert('RGB'); pm = Image.new('L', raw.size, 0); ImageDraw.Draw(pm).polygon([(463, 524), (490, 524), (492, 535), (900, 528), (1150, 480), (1240, 425), (1310, 425), (1310, 600), (1170, 580), (1000, 614), (492, 608), (486, 601), (463, 601)], fill=255)
        z = cut(Image.composite(raw, Image.new('RGB', raw.size, (54, 58, 61)), pm).crop((440, 400, 1330, 640))); k_ = 400/im.width; paste(im, x, 486, 400, 90); paste(z, x+58, 570, int(z.width*k_), 100)
    T_(s_, x, 626, 38, rd, 'mm')
T_('向かいの交換所で、替える', 150, 690, 46); T_('討伐は　十二月二十七日 から 一月十一日 まで', w/2, 766, 36, sm_, 'mm', 0); T_('第一章を終えると、討伐へ出られる', w/2, 812, 36, rd, 'mm', 1); c.save(f'{R}/art/rbx/ui/raid_need.png')
