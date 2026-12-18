# VIP札・VIPのアイコン・ラッキーのアイコン（assets/raw/vip_luck.jpg、マゼンタ背景）を切り抜く
#  → rbx/assets/icon/vip_badge.png（名前の横の札）・pass_vip.png・pass_luck.png、ストア用 store_icons/pass_vip.png・pass_luck.png
import numpy as np
from PIL import Image
src = np.array(Image.open('assets/raw/vip_luck.jpg').convert('RGB')).astype(float)
r, g, b = src[..., 0], src[..., 1], src[..., 2]
# マゼンタらしさ：赤と青が高く、緑が低い
mag = np.clip((np.minimum(r, b) - g - 60) / 120, 0, 1)
alpha = 1 - mag
# にじんだピンクを消す（半透明の部分は緑で色をもどす）
rgb = src.copy()
m = alpha < 0.999
k = np.clip(alpha, 0.05, 1)[..., None]
bgc = np.array([255, 0, 255.0])
rgb[m] = np.clip((src[m] - bgc * (1 - k[m])) / k[m], 0, 255)
a8 = (np.where(alpha < 0.12, 0, alpha) * 255).astype(np.uint8)
img = Image.fromarray(np.dstack([rgb.astype(np.uint8), a8]), 'RGBA')
# 列ごとの不透明で3つに分ける
cols = (np.array(img)[..., 3] > 40).sum(0)
xs = np.where(cols > 0)[0]
groups, start, prev = [], xs[0], xs[0]
for x in xs[1:]:
    if x - prev > 20:
        groups.append((start, prev + 1))
        start = x
    prev = x
groups.append((start, prev + 1))
assert len(groups) == 3, groups
parts = []
for x0, x1 in groups:
    p = img.crop((x0, 0, x1, img.height))
    parts.append(p.crop(p.getbbox()))
badge, crown, clover = parts
def fit(im, w, h):
    s = min(w / im.width, h / im.height)
    return im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)
fit(badge, 132, 60).save('rbx/assets/icon/vip_badge.png')
fit(crown, 96, 96).save('rbx/assets/icon/pass_vip.png')
fit(clover, 96, 96).save('rbx/assets/icon/pass_luck.png')
TOP, BOT = (40, 30, 89), (59, 39, 60)
def store(im, out):
    bg = Image.new('RGBA', (512, 512))
    for y in range(512):
        t = y / 511
        c = tuple(int(TOP[i] + (BOT[i] - TOP[i]) * t) for i in range(3)) + (255,)
        bg.paste(c, (0, y, 512, y + 1))
    sp = fit(im, 400, 400)
    bg.alpha_composite(sp, ((512 - sp.width) // 2, (512 - sp.height) // 2))
    bg.convert('RGB').save(out)
store(crown, 'store_icons/pass_vip.png')
store(clover, 'store_icons/pass_luck.png')
print([p.size for p in parts])
