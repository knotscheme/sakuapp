"""攻略wikiに載せる画像 wiki/img/*.jpg。図鑑・刀の絵（ゲームの3Dモデル）と章の絵から組む: python tools/wiki_img.py <Shippori Mincho 700 のフォント>"""
import sys, os
from PIL import Image, ImageDraw, ImageFont, ImageFilter
R = os.path.dirname(__file__) + '/../'; U = R + 'art/rbx/ui/'; O = R + 'wiki/img/'; W = 800
F = lambda s: ImageFont.truetype(sys.argv[1], s)
def save(im, n): im.convert('RGB').save(O + n + '.jpg', quality=84, optimize=True, progressive=True); print(n, im.size, os.path.getsize(O + n + '.jpg')//1024, 'KB')
def scene(f, n): im = Image.open(R + f).convert('RGB'); save(im.resize((W, round(W*im.height/im.width)), 3), n)
def ground(w, h): # 奥が少し明るい、墨色の地
    g = Image.new('RGB', (w, h), (22, 28, 27)); d = Image.new('L', (w, h), 0); ImageDraw.Draw(d).ellipse((w*.08, h*.05, w*.92, h*.95), fill=120)
    return Image.composite(Image.new('RGB', (w, h), (66, 78, 74)), g, d.filter(ImageFilter.GaussianBlur(min(w, h)//5)))
def cell(im, f, x, y, w, h, name, size=22):
    p = Image.open(U + f + '.png').convert('RGBA'); p = p.crop(p.getchannel('A').point(lambda v: 255*(v > 12)).getbbox()); k = min((w - 16)/p.width, (h - size*1.7 - 14)/p.height)
    p = p.resize((round(p.width*k), round(p.height*k)), 3); b = y + h - round(size*1.7)
    im.paste(p, (x + (w - p.width)//2, y + 8 + (b - y - 14 - p.height)//(2 if 'sword' in f else 1)), p)
    ImageDraw.Draw(im).text((x + w/2, b + size*.75), name, font=F(size), fill=(240, 234, 218), anchor='mm')
def sheet(n, l, cols, h, pre, size=22):
    rows = -(-len(l)//cols); im = ground(W, rows*h)
    for i, (f, t) in enumerate(l):
        r = i//cols; c = min(cols, len(l) - r*cols); w = W//cols; cell(im, pre + f, (W - c*w)//2 + i % cols*w, r*h, w, h, t, size)
    save(im, n)
scene('art/promo/thumbnail_1920x1080.jpg', 'top')
for i, f in enumerate(['forest_key', 'key_ch2', 'key_ch3', 'key_ch4', 'key_ch5']): scene(f'art/raw/{f}.jpg', f'ch{i+1}')
Y = [[('katashiro', '形代'), ('gaki', '餓鬼'), ('karakasa', '唐傘'), ('kamaitachi', '鎌鼬'), ('oni', '赤鬼')], [('mokugyo', '木魚'), ('karasu', '烏天狗'), ('datara', '一本だたら'), ('tengu', '大天狗')],
     [('kappa', '河童'), ('dorotabo', '泥田坊'), ('gama', '大蝦蟇'), ('ushioni', '牛鬼')], [('momen', '一反木綿'), ('ningyo', '糸繰り人形'), ('tsuchigumo', '土蜘蛛'), ('jorogumo', '絡新婦')],
     [('chochin', '提灯お化け'), ('shamisen', '三味長老'), ('oboro', '朧車'), ('honeonna', '骨女')]]
for i, l in enumerate(Y): sheet(f'yokai{i+1}', l, len(l), 300, 'book_')
S = 'mumei無銘 shiranagashi白流し uemura飢村 honeshigure骨時雨 tsujikaze辻風 yakusoku約束 nureba濡羽 yamaoroshi山颪 mizukagami水鏡 yonaki夜泣き hataori機織 yatsuka八握 hyoka氷華 wadachi轍 yuibi結灯 kyubi九つ火 hatsuhi初日'.split()
import re
sheet('katana', [re.match('([a-z]+)(.+)', s).groups() for s in S], 3, 160, 'sword_', 20)
im = ground(W, 520); cell(im, 'book_shishi', 0, 0, 480, 520, '大獅子', 26)
p = Image.open(U + 'raid_set.png').convert('RGB'); p = p.resize((round(p.width*480/p.height), 480), 3); im.paste(p, (485, 20)); save(im, 'raid')
def stack(n, l): # 一ページに一枚で済むように、縦につなぐ
    p = [Image.open(O + k + '.jpg') for k in l]; im = Image.new('RGB', (W, sum(k.height for k in p))); y = 0
    for k in p: im.paste(k, (0, y)); y += k.height
    save(im, n)
stack('yokai', [f'yokai{i}' for i in range(1, 6)])
for i in range(1, 6): stack(f'ch{i}', [f'ch{i}', f'yokai{i}'])
for i in range(1, 6): os.remove(O + f'yokai{i}.jpg')
