"""攻略wikiの画像（里の人・着せ替え・依頼板・井戸・お供）。python tools/wiki_img2.py 明朝 画面の画像の置き場（ui_wir ui_wid ui_wtm .png）"""
import sys, os
from PIL import Image, ImageDraw, ImageFont
R = os.path.dirname(os.path.abspath(__file__))+'/../'; O = R+'wiki/img/'; F = lambda s: ImageFont.truetype(sys.argv[1], s)
def save(im, n): im.convert('RGB').save(O+n+'.jpg', quality=85, optimize=True, progressive=True); print(n, im.size, os.path.getsize(O+n+'.jpg')//1024, 'KB')
def name(d, x, y, t, s=24): d.text((x, y), t, (240, 234, 218), F(s), anchor='mm')
P = [('tomori', '燈'), ('rokurota', '六郎太'), ('hatsu', 'ハツ'), ('tsuzuri', '綴'), ('chiyo', '千代'), ('ibuki', '伊吹'), ('sumi', '澄'), ('kotaro', '小太郎'), ('gensai', '玄斎'), ('zenimaru', '銭丸'), ('itono', '糸乃'), ('tanmonoya', '着物屋の女主人')]
def people(n, l, cols, w=200, h=390): # 三面図の、正面の一人だけを切り出す
    im = Image.new('RGB', (w*cols, -(-len(l)//cols)*(h+44)), (22, 28, 27)); d = ImageDraw.Draw(im)
    for i, (f, t) in enumerate(l):
        s = Image.open(R+f'art/raw/{f}_sheet.jpg').convert('RGB'); a = s.crop((round(s.width*.045), 0, round(s.width*.325), s.height)); k = w/a.width*1.02; a = a.resize((round(a.width*k), round(a.height*k)), 3)
        x, y = i % cols*w, i//cols*(h+44); im.paste(a.crop((0, 0, w-6, min(h, a.height))), (x+3, y+3)); d.rectangle((x+w-3, y, x+w+3, y+h+3), fill=(22, 28, 27)); name(d, x+w/2, y+h+23, t)
    save(im, n)
people('hito', P, 4)
def looks(n, l, w=400, h=450):
    im = Image.new('RGB', (w*2, -(-len(l)//2)*(h+44)), (22, 28, 27)); d = ImageDraw.Draw(im)
    for i, (f, t) in enumerate(l):
        a = Image.open(R+f'art/rbx/ui/{f}.png').convert('RGBA'); a = a.resize((w, h), 3); x, y = i % 2*w, i//2*(h+44); d.rectangle((x+3, y+3, x+w-3, y+h), fill=(58, 68, 64)); im.paste(a, (x, y), a); name(d, x+w/2, y+h+23, t)
    save(im, n)
looks('isho', [('hero_kyubi_kyubi', '九尾'), ('hero_guren_guren', '紅蓮'), ('hero_hatsuhi_shogatsu', '初春の獅子'), ('hero_shirasawari_uragoromo', '裏衣')])
for a, b in (('raid_set', 'raid_set'), ('raid_sword', 'raid_sword')):
    im = Image.open(R+f'art/rbx/ui/{a}.png').convert('RGB'); im.thumbnail((800, 640), 3); save(im, b)
for a, b in (('ui_wir', 'play_irai'), ('ui_wid', 'play_ido'), ('ui_wtm', 'play_otomo')):
    im = Image.open(f'{sys.argv[2]}/{a}.png').convert('RGB'); im.thumbnail((800, 640), 3); save(im, b)
# 登場人物：一人に一枚。妖怪になった人は、人の姿と妖怪の姿を並べる。正体の分からない者は影
U = R+'art/rbx/ui/'; N = 300
def bust(f): s = Image.open(R+f'art/raw/{f}_sheet.jpg').convert('RGB'); k = s.height*.5; c = s.width*.185; return s.crop((round(c-k/2), 0, round(c+k/2), round(k))).resize((N, N), 3)
def book(f, dark=False):
    p = Image.open(U+f'book_{f}.png').convert('RGBA'); p = p.crop(p.getchannel('A').point(lambda v: 255*(v > 12)).getbbox()); p.thumbnail((N-16, N-16), 3)
    im = Image.new('RGB', (N, N), (62, 74, 70)); im.paste(Image.new('RGB', p.size, (12, 14, 14)) if dark else p.convert('RGB'), ((N-p.width)//2, N-p.height-6), p.getchannel('A')); return im
W_ = dict(nanashi=[('b', 'hero')], yasuke=[('b', 'oni')], enkei=[('s', 'enkei'), ('b', 'tengu')], sayo=[('s', 'sayo'), ('b', 'ushioni')], okinu=[('s', 'okinu'), ('b', 'jorogumo')], shino=[('s', 'shino'), ('b', 'honeonna')], kage=[('d', 'hero')], nadakichi=[('s', 'nadakichi'), ('b', 'umibozu')], namie=[('s', 'namie')])
for n in 'tomori rokurota hatsu tsuzuri chiyo ibuki sumi kotaro gensai zenimaru itono ryonen otaki banto'.split(): W_[n] = [('s', n)]
for n, l in W_.items():
    im = Image.new('RGB', (N*len(l)+4*(len(l)-1), N), (22, 28, 27))
    for i, (k, f) in enumerate(l): im.paste(bust(f) if k == 's' else book(f, k == 'd'), (i*(N+4), 0))
    save(im, 'p_'+n)
# 刀：一本に一枚（抜いた刀と鞘）。名は頁の見出しに書くので、絵には入れない
def sword(k):
    p = Image.open(U+f'sword_{k}.png').convert('RGBA'); p = p.crop(p.getchannel('A').point(lambda v: 255*(v > 12)).getbbox()); s = min(744/p.width, 264/p.height); p = p.resize((round(p.width*s), round(p.height*s)), 3)
    im = Image.new('RGB', (800, 320), (74, 86, 82)); im.paste(p, ((800-p.width)//2, (320-p.height)//2), p); save(im, 'sw_'+k)
for k in 'mumei shiranagashi uemura honeshigure tsujikaze yakusoku nureba yamaoroshi mizukagami yonaki hataori yatsuka hyoka wadachi shirasawari muen kaeribi yuibi kyubi guren hatsuhi'.split(): sword(k)
# これから作る着せ替え（完成画だけがある物）
im = Image.new('RGB', (804, 580), (22, 28, 27)); d = ImageDraw.Draw(im)
for i, (k, t) in enumerate((('ryujin', '龍神'), ('gessho', '月蝕'))): im.paste(Image.open(R+f'art/raw/look_{k}.jpg').convert('RGB').resize((400, 533), 3), (i*404, 0)); name(d, i*404+200, 556, t)
save(im, 'isho_next')
