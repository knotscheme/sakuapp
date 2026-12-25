"""宣材の仕上げ：背景・霧・光・題字を重ねる。FONTS=書体の置き場 python tools/keyart_mix.py icon|thumb 絵.png 出力.jpg"""
import os, sys, numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); what, src, out = sys.argv[1:4]; rg = np.random.default_rng(4)
def noise(h, w, fy, fx, o=5):
    z = np.zeros((h, w), np.float32); k = 1.
    for i in range(o): z += k*cv2.resize(rg.random((max(2, int(fy*2**i)), max(2, int(fx*2**i)))).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC); k *= .5
    z -= z.min(); return (z/z.max())[..., None]
st = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1)); G = lambda x, s: cv2.GaussianBlur(x, (0, 0), s)
f = np.asarray(Image.open(src)).astype(np.float32)/255; H, W = f.shape[:2]; k = W/1920 if what == 'thumb' else W/1024; fg, al = f[..., :3], f[..., 3:]
bg = cv2.imread(f'{R}/art/raw/ui_shrine.jpg')[..., ::-1].astype(np.float32)/255
if what == 'icon': bg = bg[60:500, 560:1000]
bg = cv2.resize(bg, (W, H), interpolation=cv2.INTER_CUBIC); bg = G(bg, 3*k if what == 'thumb' else 7*k)*(1.15 if what == 'thumb' else 1.3)
y, x = np.mgrid[0:H, 0:W].astype(np.float32); cx, cy, r = (W*.50, H*.33, W*.36) if what == 'icon' else (W*.665, H*.36, W*.20)
d = np.hypot(x-cx, y-cy)/r; n = noise(H, W, 4, 6); moon = st(1.01, .985, d)[..., None]*(.72+.28*noise(H, W, 7, 7)); red = np.array([.72, .085, .04], np.float32)
im = bg*np.array([.62, .72, .74])+(np.exp(-np.maximum(d-1, 0)*2.2)[..., None]*.20*red)*(d[..., None] > 1); im = im*(1-moon)+red*moon*.80       # 赤い月
fog = np.array([.42, .47, .48], np.float32); a = np.clip((n-.42)*1.9, 0, 1)*st(.25, 1., y/H)[..., None]*.55; im = im*(1-a)+fog*a
im = im*(1-al)+fg*al*1.08
a = np.clip((noise(H, W, 3, 7)-.45)*2.1, 0, 1)*st(.66, 1.03, y/H)[..., None]*.85; im = im*(1-a)+fog*.55*a          # 手前の霧
im *= 1-.62*np.clip(np.hypot((x-W/2)/(W*.62), (y-H/2)/(H*.66))[..., None]-.45, 0, 1)
for i in range(90 if what == 'icon' else 150):       # 火の粉
    px, py, z = rg.uniform(0, W), rg.uniform(0, H), rg.uniform(.6, 2.6)*k*(1.5 if what == 'icon' else 1); t = rg.uniform(0, 3.14); L = z*rg.uniform(1, 5); c = (1.0, rg.uniform(.35, .6), .15); cv2.line(im, (int(px), int(py)), (int(px+np.cos(t)*L), int(py+np.sin(t)*L)), c, max(1, int(z)), cv2.LINE_AA)
gl = G(np.maximum(im-.55, 0), 14*k); im = np.clip(im+gl*.55, 0, 1); im = np.clip((im-.5)*1.12+.5+.01, 0, 1)
im = Image.fromarray((im*255).astype(np.uint8))
if what == 'thumb':
    F = os.environ['FONTS']; ft = ImageFont.truetype(f'{F}/yuji-syuku-japanese-400-normal.woff', int(300*k)); fs = ImageFont.truetype(f'{F}/shippori-mincho-japanese-700-normal.woff', int(40*k)); L = Image.new('L', im.size, 0); D = ImageDraw.Draw(L)
    for i, c in enumerate('禍狩'): D.text((int(178*k), int((205+i*285)*k)), c, font=ft, fill=255, anchor='mm')
    m = np.asarray(L).astype(np.float32)/255; sh = np.clip(G(m, 16*k)*1.7, 0, .85)[..., None]; dry = np.clip((noise(H, W, 90, 60, 4)-.27)*7, .35, 1); a = np.asarray(im).astype(np.float32)/255; a = a*(1-sh)+np.array([.02, .015, .015])*sh; g = np.array([.93, .90, .84]); t = (m[..., None]*dry); a = a*(1-t)+g*t
    im = Image.fromarray((np.clip(a, 0, 1)*255).astype(np.uint8)); D = ImageDraw.Draw(im); w = 0
    for c in 'MAGAGARI': D.text((int(66*k)+w, int(655*k)), c, font=fs, fill=(196, 52, 34)); w += int(fs.getlength(c)+6*k)
im.save(out, quality=94)
