# クリスマス限定モンスター（assets/raw/mon_xmas.jpg）をドット絵にする
# 使い方：python3 -I tools/xmas_monsters.py
# - 下の英語の名前を切り落とし、1体ずつ切り分けて、それぞれのキャンバス（64×SPSZ）いっぱいに変換する
# - 光の輪郭に混ざったマゼンタ（背景）を、外側からたどって消す
import subprocess, sys
import numpy as np
from PIL import Image
SPSZ = {'xm_noel': 2, 'xm_reindeer': 1.9, 'xm_mimic': 1.2, 'xm_candle': 1, 'xm_tree': 1.6}
# 元の絵での左右の範囲（ノエルとトナカイは x=379 で分ける）
COLS = {'xm_noel': (20, 379), 'xm_reindeer': (379, 625), 'xm_mimic': (625, 860), 'xm_candle': (860, 1060), 'xm_tree': (1060, 1376)}
src = Image.open('assets/raw/mon_xmas.jpg').convert('RGB')
bg = src.getpixel((5, 5))
for k, (x0, x1) in COLS.items():
    a = np.array(src.crop((x0, 0, x1, 565)))
    pad = np.tile(np.array(bg, np.uint8), (a.shape[0], 30, 1))
    a = np.concatenate([pad, a, pad], 1)
    if k == 'xm_noel':
        a[:, -30 - 2:] = bg  # 切れ目に残ったトナカイのかけら
    if k == 'xm_reindeer':
        a[:, :30 + 3] = bg
    Image.fromarray(a).save(f'/tmp/xm_{k}.png')
    c = str(round(64 * SPSZ[k]))
    subprocess.run([sys.executable, '-I', 'tools/pixelize_monsters.py', f'/tmp/xm_{k}.png', '/tmp/xm_out', k, '--nodeco', '--canvas', c], check=True, capture_output=True)
    im = np.array(Image.open(f'/tmp/xm_out/{k}.png').convert('RGBA')).astype(int)
    R, G, B, A = im[..., 0], im[..., 1], im[..., 2], im[..., 3]
    pink = (A > 0) & (np.minimum(R, B) > 120) & (G < .78 * np.minimum(R, B)) & (np.abs(R - B) < .35 * np.maximum(R, B))
    if k in ('xm_noel', 'xm_reindeer', 'xm_candle'):
        im[pink, 3] = 0  # 角の間・炎のまわりなど、線に囲まれたマゼンタも消す（この3体は本物のピンク・紫を使っていない）
        A = im[..., 3]
    for _ in range(6):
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
