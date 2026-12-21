"""ゲームパスの アイコン（512×512）：ゲームの 絵を つかって 作る"""
from PIL import Image, ImageDraw, ImageFilter, ImageFont
import math
F = '/usr/share/fonts/opentype/inter/Inter-ExtraBold.otf'

def bg(top, bot):
    im = Image.new('RGBA', (512, 512))
    d = ImageDraw.Draw(im)
    for y in range(512):
        t = y / 511
        d.line([(0, y), (511, y)], fill=tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3)) + (255,))
    # アメコミの 集中線
    rays = Image.new('RGBA', (512, 512), (0, 0, 0, 0))
    rd = ImageDraw.Draw(rays)
    for k in range(24):
        a0 = k / 24 * math.tau
        a1 = a0 + math.tau / 48
        rd.polygon([(256, 230), (256 + 800 * math.cos(a0), 230 + 800 * math.sin(a0)), (256 + 800 * math.cos(a1), 230 + 800 * math.sin(a1))], fill=(255, 255, 255, 28))
    im.alpha_composite(rays)
    return im

def glow(sp, color, r):
    a = sp.split()[3].point(lambda v: 255 if v > 160 else 0).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(r))
    g = Image.new('RGBA', sp.size, color + (0,))
    g.putalpha(a.point(lambda v: min(255, v * 2)))
    return g

def place(im, sp, h, cy):
    sp = sp.crop(sp.getbbox())
    w = int(sp.width * h / sp.height)
    sp = sp.resize((w, h), Image.LANCZOS)
    im.alpha_composite(sp, ((512 - w) // 2, cy - h // 2))
    return sp

def text(im, s, size, y, fill):
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype(F, size)
    w = d.textlength(s, font=f)
    d.text(((512 - w) / 2, y), s, font=f, fill=fill, stroke_width=10, stroke_fill=(20, 10, 35))

# VIP：金の 王冠
im = bg((90, 40, 150), (250, 170, 30))
crown = Image.open('art/i_crown.png').convert('RGBA')
c = crown.crop(crown.getbbox())
c = c.resize((330, int(c.height * 330 / c.width)), Image.LANCZOS)
pad = Image.new('RGBA', (512, 512), (0, 0, 0, 0)); pad.alpha_composite(c, ((512 - c.width) // 2, 200 - c.height // 2))
im.alpha_composite(glow(pad, (255, 230, 120), 14))
im.alpha_composite(pad)
text(im, 'VIP', 150, 300, (255, 215, 60))
im.convert('RGB').save('art/store/pass_vip.png')

# オーラパック：ネオンと さくらの オーラを まとった キャラ
im = bg((20, 10, 60), (120, 30, 110))
ch = Image.open('art/ch_volt.png').convert('RGBA')
ch = ch.crop(ch.getbbox())
h = 360
ch = ch.resize((int(ch.width * h / ch.height), h), Image.LANCZOS)
pad = Image.new('RGBA', (512, 512), (0, 0, 0, 0)); pad.alpha_composite(ch, ((512 - ch.width) // 2, 20))
left = pad.crop((0, 0, 256, 512)); right = pad.crop((256, 0, 512, 512))
gl = Image.new('RGBA', (512, 512), (0, 0, 0, 0))
gl.alpha_composite(glow(pad, (80, 240, 255), 18))
pink = glow(pad, (255, 110, 200), 26)
gl.alpha_composite(pink)
im.alpha_composite(gl); im.alpha_composite(gl)
im.alpha_composite(pad)
text(im, 'AURA', 120, 360, (120, 245, 255))
im.convert('RGB').save('art/store/pass_aura.png')
print('ok')
