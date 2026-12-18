# ストア用の絵（assets/raw/<名前>.jpg、マゼンタ背景）を切り抜いて、
#  ストア用 store_icons/<名前>.png（512×512・紫のグラデーション）と、ゲーム内のアイコン rbx/assets/icon/<名前>.png（96×96）を作る
import numpy as np
from PIL import Image
TOP, BOT = (40, 30, 89), (59, 39, 60)
def cut(path):
    src = np.array(Image.open(path).convert('RGB')).astype(float)
    r, g, b = src[..., 0], src[..., 1], src[..., 2]
    mag = np.clip((np.minimum(r, b) - g - 60) / 120, 0, 1)
    alpha = 1 - mag
    rgb = src.copy()
    m = alpha < 0.999
    k = np.clip(alpha, 0.05, 1)[..., None]
    rgb[m] = np.clip((src[m] - np.array([255, 0, 255.0]) * (1 - k[m])) / k[m], 0, 255)
    a8 = (np.where(alpha < 0.12, 0, alpha) * 255).astype(np.uint8)
    im = Image.fromarray(np.dstack([rgb.astype(np.uint8), a8]), 'RGBA')
    return im.crop(im.getbbox())
def fit(im, w, h):
    s = min(w / im.width, h / im.height)
    return im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)
def make(name):
    sp = cut('assets/raw/%s.jpg' % name)
    bg = Image.new('RGBA', (512, 512))
    for y in range(512):
        t = y / 511
        bg.paste(tuple(int(TOP[i] + (BOT[i] - TOP[i]) * t) for i in range(3)) + (255,), (0, y, 512, y + 1))
    s = fit(sp, 420, 420)
    bg.alpha_composite(s, ((512 - s.width) // 2, (512 - s.height) // 2))
    bg.convert('RGB').save('store_icons/%s.png' % name)
    fit(sp, 96, 96).save('rbx/assets/icon/%s.png' % name)
if __name__ == "__main__":
  for n in ['pack_starter', 'pass_hatch', 'pass_luck', 'pack_xmas26']:
    make(n)
