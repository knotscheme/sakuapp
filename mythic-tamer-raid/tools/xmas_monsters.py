# クリスマス限定モンスター（assets/raw/mon_xmas.jpg）をドット絵にする
# 使い方：python3 -I tools/xmas_monsters.py
# - 下の英語の名前を切り落とし、1体ずつ切り分けて、それぞれのキャンバス（64×SPSZ）いっぱいに変換する
# - 光の輪郭に混ざったマゼンタ（背景）を、外側からたどって消す
import subprocess, sys
import numpy as np
from PIL import Image
SPSZ = {'xm_noel': 2, 'xm_reindeer': 1.9, 'xm_mimic': 1.2, 'xm_candle': 1, 'xm_tree': 1.6, 'xm_lilith': 1.5, 'xm_nocturne': 1.5, 'xm_phoenix': 1.9}
# 元の絵での左右の範囲（ノエルとトナカイは x=379 で分ける）。シークレット3体は mon_xmas_secret.jpg
COLS = {'xm_noel': (20, 379), 'xm_reindeer': (379, 625), 'xm_mimic': (625, 860), 'xm_candle': (860, 1060), 'xm_tree': (1060, 1376),
        'xm_lilith': (30, 470), 'xm_nocturne': (480, 870), 'xm_phoenix': (870, 1350)}
HALO = ('xm_lilith', 'xm_nocturne', 'xm_phoenix')  # まわりに明るい光の輪があるもの
for k, (x0, x1) in COLS.items():
    src = Image.open('assets/raw/mon_xmas_secret.jpg' if k in HALO else 'assets/raw/mon_xmas.jpg').convert('RGB')
    bg = src.getpixel((5, 5))
    a = np.array(src.crop((x0, 0, x1, 565 if k not in HALO else src.height)))
    pad = np.tile(np.array(bg, np.uint8), (a.shape[0], 30, 1))
    a = np.concatenate([pad, a, pad], 1)
    if k == 'xm_noel':
        a[:, -30 - 2:] = bg  # 切れ目に残ったトナカイのかけら
    if k == 'xm_reindeer':
        a[:, :30 + 3] = bg
    if k in HALO:
        # 光の輪は、外から「光らしい色」だけをたどって背景にする（体の色にぶつかったら止まる）
        from scipy import ndimage
        f = a.astype(float)
        R, G, B = f[..., 0], f[..., 1], f[..., 2]
        mx, mn = f.max(2), f.min(2)
        lum = f @ np.array([.299, .587, .114])
        sat = (mx - mn) / np.maximum(mx, 1)
        if k == 'xm_nocturne':
            ok = lum >= 105  # 黒い体と濃い線で囲まれているので、線までぜんぶ
        elif k == 'xm_lilith':
            ok = (R >= B - 8) & (sat > .1) & (lum >= 105)  # 体は青・白・銀。ピンク・桃色・黄色の光をたどる
        else:
            ok = ((B > G + 10) | ((lum > 180) & (sat < .5))) & (lum >= 105)  # 体は赤・橙・黄。ピンクと白っぽい光をたどる
        lab, _ = ndimage.label(ok)
        edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
        if k == 'xm_nocturne':
            lab, _ = ndimage.label(~ndimage.binary_dilation(lum < 105, iterations=3))
            edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
        out = np.isin(lab, list(edge))
        if k == 'xm_nocturne':
            out |= ndimage.binary_dilation(out, iterations=3) & (lum >= 105)
        a[out] = bg
    Image.fromarray(a).save(f'/tmp/xm_{k}.png')
    c = str(round(64 * SPSZ[k]))
    subprocess.run([sys.executable, '-I', 'tools/pixelize_monsters.py', f'/tmp/xm_{k}.png', '/tmp/xm_out', k, '--nodeco', '--canvas', c], check=True, capture_output=True)
    im = np.array(Image.open(f'/tmp/xm_out/{k}.png').convert('RGBA')).astype(int)
    R, G, B, A = im[..., 0], im[..., 1], im[..., 2], im[..., 3]
    pink = (A > 0) & (np.minimum(R, B) > 120) & (G < .78 * np.minimum(R, B)) & (np.abs(R - B) < .35 * np.maximum(R, B))
    if k in ('xm_noel', 'xm_reindeer', 'xm_candle'):
        im[pink, 3] = 0  # 角の間・炎のまわりなど、線に囲まれたマゼンタも消す（この3体は本物のピンク・紫を使っていない）
        A = im[..., 3]
    if k in HALO:
        # 外側から、背景に近い明るいピンク（光の輪）を消していく
        halo = (A > 0) & (np.minimum(R, B) > 150) & (G < .93 * np.minimum(R, B)) & (np.abs(R - B) < .3 * np.maximum(R, B))
        pink = pink | halo
    for _ in range(12 if k in HALO else 6):
        out = A == 0
        nb = np.zeros_like(out)
        nb[1:] |= out[:-1]; nb[:-1] |= out[1:]; nb[:, 1:] |= out[:, :-1]; nb[:, :-1] |= out[:, 1:]
        kill = pink & nb
        if not kill.any():
            break
        im[kill, 3] = 0
        A = im[..., 3]
    Image.fromarray(im.astype(np.uint8), 'RGBA').save(f'assets/pixel/mon/{k}.png')
    print(k, im.shape[1])
