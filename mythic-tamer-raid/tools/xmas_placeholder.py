# クリスマス限定モンスターの「仮の絵」（本番のイラストが届くまで）。似た既存モンスターの色を変えて使う
# 使い方：python3 -I tools/xmas_placeholder.py
import colorsys
import numpy as np
from PIL import Image
SPSZ = {'xm_noel': 2.0, 'xm_reindeer': 1.9, 'xm_mimic': 1.2, 'xm_candle': 1.0, 'xm_tree': 1.6, 'xm_lilith': 1.5, 'xm_nocturne': 1.5, 'xm_phoenix': 1.9}
SRC = {'xm_noel': ('ur_stella', 0), 'xm_reindeer': ('ur_frostia', .55), 'xm_mimic': ('imp_Dark', .9), 'xm_candle': ('ghost_Fire', .02), 'xm_tree': ('flower_Grass', .33), 'xm_lilith': ('fairy_Water', .55), 'xm_nocturne': ('imp_Fire', .97), 'xm_phoenix': ('griffin_Fire', .04)}
for k, (src, hue) in SRC.items():
    im = Image.open(f'assets/pixel/mon/{src}.png').convert('RGBA')
    a = np.array(im).astype(float) / 255
    if hue:
        for y in range(a.shape[0]):
            for x in range(a.shape[1]):
                if a[y, x, 3] > 0:
                    h, s, v = colorsys.rgb_to_hsv(*a[y, x, :3])
                    if s > .15:
                        a[y, x, :3] = colorsys.hsv_to_rgb(hue, min(1, s * 1.1), v)
    im = Image.fromarray((a * 255).astype(np.uint8), 'RGBA')
    bb = im.getbbox(); im = im.crop(bb)
    C = round(64 * SPSZ[k]); H = round(C * 54 / 64)
    sc = H / im.height
    im = im.resize((max(1, round(im.width * sc)), H), Image.NEAREST)
    out = Image.new('RGBA', (C, C)); out.paste(im, ((C - im.width) // 2, round(C * 60 / 64) - H), im)
    out.save(f'assets/pixel/mon/{k}.png'); print(k, out.size)
