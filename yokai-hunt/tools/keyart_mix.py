"""宣材の仕上げ：色と粒子をそろえ、題字を入れる。FONTS=書体の置き場 python tools/keyart_mix.py → art/promo/"""
import os, numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); rg = np.random.default_rng(4); F = os.environ['FONTS']
st = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1)); G = lambda x, s: cv2.GaussianBlur(x, (0, 0), s)
def load(n, w, h): a = cv2.resize(cv2.imread(f'{R}/art/raw/{n}.jpg'), (w, h), interpolation=cv2.INTER_LANCZOS4)[..., ::-1].astype(np.float32)/255; return np.clip(a+(a-G(a, 1.6))*.45, 0, 1)
def grade(a, sat, vig, con):
    h, w = a.shape[:2]; y, x = np.mgrid[0:h, 0:w].astype(np.float32); l = (a @ np.array([.3, .59, .11], np.float32))[..., None]; a = l+(a-l)*sat; a = a*np.array([.985, 1., .985])
    a = np.clip((a-.32)*con+.32, 0, 1); a *= 1-vig*np.clip(np.hypot((x-w/2)/(w*.6), (y-h/2)/(h*.6))[..., None]-.4, 0, 1)
    n = G(rg.normal(0, 1, (h, w)).astype(np.float32), .8); return np.clip(a+(n/n.std())[..., None]*.018, 0, 1)
def save(a, n): Image.fromarray((a*255+.5).astype(np.uint8)).save(f'{R}/art/promo/{n}', quality=95)
save(grade(load('key_icon', 1024, 1024), .62, .45, 1.12)[::1, ::1], 'icon_1024.png'); Image.open(f'{R}/art/promo/icon_1024.png').resize((512, 512), Image.LANCZOS).save(f'{R}/art/promo/icon_512.png')
W, H = 1920, 1080; a = load('key_thumb', W, H); y, x = np.mgrid[0:H, 0:W].astype(np.float32)
m = np.exp(-(((x-990)/150)**2+((y-480)/270)**2)**1.5)[..., None]*.26; a = a*(1-m)+G(a, 60)*1.10*m          # 鬼を、霧の奥へ沈める
a = grade(a**.84, .60, .48, 1.12); L = Image.new('L', (W, H), 0); D = ImageDraw.Draw(L)
f = ImageFont.truetype(f'{F}/yuji-syuku-japanese-400-normal.woff', 168)
for i, c in enumerate('禍狩'): D.text((478, 390+i*182), c, font=f, fill=255, anchor='mm')
m = np.asarray(L).astype(np.float32)/255; n = sum(cv2.resize(rg.random((60*k, 100*k)).astype(np.float32), (W, H), interpolation=cv2.INTER_CUBIC)/k for k in (1, 2, 4))/1.75
sh = np.clip(G(m, 26)*1.1, 0, .6)[..., None]; a = a*(1-sh); t = (G(m, .7)*np.clip((n-.1)*4, .72, 1)*.93)[..., None]; a = a*(1-t)+np.array([.86, .85, .81])*t
save(np.clip(a, 0, 1), 'thumbnail_1920x1080.jpg')
