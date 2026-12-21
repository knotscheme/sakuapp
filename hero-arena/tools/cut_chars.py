"""キャラ絵（灰色背景 1枚絵）を 切りぬいて art/ch_<name>.png（1024 正方形）にする。
使い方（hero-arena フォルダで）: python3 -I tools/cut_chars.py [name ...]
キャラごとの こつ（RECIPE）は 下に まとめてある。"""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cut_sheet import cut_array

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'art')
# raw: 元絵 / holes: 囲まれた 背景の 自動ぬき / greys: 灰色の スピード線けし / enclosed: 背景色の すきまを ぬく しきい値
RECIPE = {
    'galaxy': dict(raw='gacha_galaxy2', holes=False),
    'shadow': dict(raw='gacha_shadow2', holes=False, greys=True),
    'flame': dict(raw='char_flame2', holes=True, enclosed=14),
    'magnet': dict(raw='char_magnet', holes=True),
    'rock': dict(raw='char_rock', holes=True),
    'ice': dict(raw='char_ice', holes=True),
    'beast': dict(raw='char_beast', holes=True, enclosed=14),
    'wind': dict(raw='char_wind', holes=True, enclosed=16),
    'slime': dict(raw='char_slime2', holes=True, enclosed=12),
    'plant': dict(raw='char_plant', holes=True, enclosed=16),
    'volt': dict(raw='char_volt', holes=False, enclosed=9),
}


def border_fade(a, width=56):
    """元絵の はしで 切れた ところを なめらかに うすく する"""
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    dist = np.minimum(np.minimum(yy, h - 1 - yy), np.minimum(xx, w - 1 - xx)).astype(np.float32)
    return np.clip(dist / width, 0, 1)


def cut(name):
    r = RECIPE[name]
    raw = np.array(Image.open(os.path.join(ROOT, 'raw', r['raw'] + '.png')).convert('RGB'))
    bgc = np.median(np.concatenate([raw[:20].reshape(-1, 3), raw[-20:].reshape(-1, 3)]), 0)
    # 元絵の 座標の まま アルファを つくるため、まわりに 背景色を たして から 切りぬく
    pad = 40
    big = np.empty((raw.shape[0] + pad * 2, raw.shape[1] + pad * 2, 3), np.uint8)
    big[:] = bgc.astype(np.uint8)
    big[pad:-pad, pad:-pad] = raw
    fade = np.zeros(big.shape[:2], np.float32)
    fade[pad:-pad, pad:-pad] = border_fade(raw)
    im = cut_array(big, square=False, holes=r.get('holes', True))
    arr = np.array(im).astype(np.float32)
    # cut_array が 切りとった 位置を さがす（アルファの 外わくで 合わせる）
    full = np.zeros(big.shape[:2], np.float32)
    ys, xs = np.where(arr[..., 3] > 0)
    # 切りとりは 6px の よゆう つき → 元の 位置 = bbox(alpha>0.1) - 6
    full_alpha = arr[..., 3]
    h, w = full_alpha.shape
    # 背景以外の 画素から bbox を もとめ直す
    d0 = np.sqrt(((big.astype(np.float32) - bgc) ** 2).sum(2))
    yb, xb = np.where(d0 > 22)
    x0, y0 = max(xb.min() - 6, 0), max(yb.min() - 6, 0)
    f = fade[y0:y0 + h, x0:x0 + w]
    if f.shape == full_alpha.shape:
        arr[..., 3] *= f
    rgb, a = arr[..., :3], arr[..., 3]
    if r.get('greys'):
        R, G, B = rgb[..., 0], rgb[..., 1], rgb[..., 2]
        lum = rgb.mean(2)
        neutral = (np.abs(B - G) < 10) & (np.abs(R - G) < 10) & (np.abs(R - B) < 12)
        a *= 1 - np.clip((lum - 110) / 60, 0, 1) * neutral
    th = r.get('enclosed')
    if th:
        d = np.sqrt(((rgb - bgc) ** 2).sum(2))
        hole = (d < th) & (a > 0)
        lab, n = nd.label(hole)
        if n:
            sz = nd.sum(hole, lab, range(1, n + 1))
            kill = np.isin(lab, [i + 1 for i, v in enumerate(sz) if v > 25])
            edge = nd.binary_dilation(kill, iterations=2) & (d < th + 14)
            a[kill] = 0
            a[edge & ~kill] *= 0.3
    keep = a > 20
    lab, n = nd.label(keep)
    if n:
        sz = nd.sum(keep, lab, range(1, n + 1))
        a[np.isin(lab, [i + 1 for i, v in enumerate(sz) if v < 120])] = 0
    arr[..., 3] = a
    im = Image.fromarray(arr.clip(0, 255).astype(np.uint8), 'RGBA')
    ys, xs = np.where(a > 10)
    im = im.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    w, h = im.size
    side = int(max(w, h) * 1.04)
    sq = Image.new('RGBA', (side, side), (0, 0, 0, 0))
    sq.paste(im, ((side - w) // 2, (side - h) // 2))
    sq.resize((1024, 1024), Image.LANCZOS).save(os.path.join(ROOT, f'ch_{name}.png'))
    print('cut', name)


if __name__ == '__main__':
    for n in sys.argv[1:] or RECIPE:
        cut(n)
