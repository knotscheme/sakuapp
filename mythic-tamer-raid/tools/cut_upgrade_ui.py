"""アップグレード（六角形のツリー）の絵を切り出す。
assets/raw/up_hex.jpg（マゼンタ背景・六角形7色）→ rbx/assets/icon/hex_{red,gold,green,blue,purple,orange,lock}.png
assets/raw/up_icons.jpg（マゼンタ背景・アイコン8つ）・up_icons2.jpg（体力・防御）→ rbx/assets/icon/up_{battle,start,atk,idle,mon,box,egg,lock}.png
assets/raw/up_rays.jpg（黒背景・放射の光）→ rbx/assets/fx/up_rays.png（黒を透明に。色はゲームの中でのせる）
使い方: python3 -I tools/cut_upgrade_ui.py
"""
import numpy as np
from PIL import Image


def magenta_cut(path, names, size, out):
    im = np.array(Image.open(path).convert('RGB')).astype(float)
    r, g, b = im[..., 0], im[..., 1], im[..., 2]
    bg = (r > 170) & (b > 170) & (g < 120)
    fg = ~bg
    cols = fg.sum(axis=0) > 0
    # 左から、絵のある列のかたまりを数える（きらきらの小さな切れ目はつなぐ）
    runs, x, W = [], 0, len(cols)
    while x < W:
        if cols[x]:
            s = x
            while x < W and cols[x]:
                x += 1
            runs.append([s, x])
        else:
            x += 1
    merged = []
    for s, e in runs:
        if merged and s - merged[-1][1] < 14:
            merged[-1][1] = e
        else:
            merged.append([s, e])
    merged = [m for m in merged if m[1] - m[0] > 20]
    assert len(merged) == len(names), (path, len(merged))
    for (s, e), n in zip(merged, names):
        sub = fg[:, s:e]
        ys = np.where(sub.any(axis=1))[0]
        y0, y1 = ys.min(), ys.max() + 1
        c = im[y0:y1, s:e]
        a = np.where(bg[y0:y1, s:e], 0, 255)
        # マゼンタのにじみ：赤と青が強く緑が弱い色は少し透明に
        # 背景のすぐとなり（2px）だけ。紫の絵の中まで消さないように
        near = bg[y0:y1, s:e].copy()
        for _ in range(2):
            near = near | np.roll(near, 1, 0) | np.roll(near, -1, 0) | np.roll(near, 1, 1) | np.roll(near, -1, 1)
        mg = np.clip((np.minimum(c[..., 0], c[..., 2]) - c[..., 1] - 60) / 80, 0, 1) * near
        a = a * (1 - mg)
        o = Image.fromarray(np.dstack([c, a]).astype(np.uint8), 'RGBA')
        k = size / max(o.size)
        o = o.resize((round(o.width * k), round(o.height * k)), Image.LANCZOS)
        o.save(out % n)
        print(n, o.size)


magenta_cut('assets/raw/up_hex.jpg', ['red', 'gold', 'green', 'blue', 'purple', 'orange', 'lock'], 128, 'rbx/assets/icon/hex_%s.png')
magenta_cut('assets/raw/up_icons2.jpg', ['hp', 'def'], 96, 'rbx/assets/icon/up_%s.png')  # 体力・防御
magenta_cut('assets/raw/up_icons3.jpg', ['crit', 'ougi', 'dlen', 'dreg', 'adv'], 96, 'rbx/assets/icon/up_%s.png')  # 会心・奥義・ダッシュ持久・回復・冒険
magenta_cut('assets/raw/up_icons4.jpg', ['bcoin', 'mexp', 'edrop', 'hspd', 'dspd'], 96, 'rbx/assets/icon/up_%s.png')  # バトルコイン・経験値・ドロップ率・孵化スピード・ダッシュスピード
magenta_cut('assets/raw/up_icons.jpg', ['battle', 'start', 'atk', 'idle', 'mon', 'box', 'egg', 'lock'], 96, 'rbx/assets/icon/up_%s.png')
im = np.array(Image.open('assets/raw/up_rays.jpg').convert('L')).astype(float)
a = np.clip((im - 18) / (255 - 18), 0, 1) * 255
o = Image.fromarray(np.dstack([np.full_like(im, 255)] * 3 + [a]).astype(np.uint8), 'RGBA').resize((512, 512), Image.LANCZOS)
o.save('rbx/assets/fx/up_rays.png')
print('rays ok')
