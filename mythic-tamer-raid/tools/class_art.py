"""クラスの絵（立ち絵・アイコン・背景）を、紫の背景を抜いて使える形にする。
使い方: python3 -I tools/class_art.py 立ち絵… アイコンのシート 背景
出力: assets/class/class_<ID>.png（高さ360）・classicon_<ID>.png（64×64）・class_bg.png
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

def key(im):
    a = np.asarray(im.convert('RGB')).astype(np.int16)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    m = np.minimum(r, b) - g  # 紫っぽさ
    cand = m > 120
    lab, _ = ndimage.label(cand)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    bg = np.isin(lab, list(edge)) | (m > 170)  # 脚のすきまなど、囲まれた紫も抜く
    # ふちを1pxなめらかに
    soft = ndimage.binary_dilation(bg) & ~bg
    alpha = np.where(bg, 0, 255).astype(np.uint8)
    alpha[soft & (m > 60)] = 110
    out = np.dstack([a.clip(0, 255).astype(np.uint8), alpha])
    # 紫のにじみをとる（半透明のふちだけ）
    s = alpha < 255
    out[..., 0][s] = np.minimum(out[..., 0][s], out[..., 1][s] + 40)
    out[..., 2][s] = np.minimum(out[..., 2][s], out[..., 1][s] + 40)
    return Image.fromarray(out, 'RGBA')

IDS = ['BeastTamer', 'Guardian', 'Summoner', 'Alchemist', 'Hunter', 'Elementalist', 'TreasureHunter']
args = sys.argv[1:]
mode = args[0]
if mode == 'stand':  # stand ID ファイル
    im = key(Image.open(args[2]))
    im = im.crop(im.getbbox())
    H = 360
    im = im.resize((round(im.width * H / im.height), H), Image.LANCZOS)
    im.save(f'assets/class/class_{args[1]}.png', optimize=True)
    print(args[1], im.size)
elif mode == 'icons':  # icons ファイル（横4×縦2・左上から IDS の順）
    im = key(Image.open(args[1]))
    al = np.asarray(im)[..., 3] > 0
    lab, n = ndimage.label(al)
    objs = [s for s in ndimage.find_objects(lab) if (s[0].stop - s[0].start) > 80]
    objs.sort(key=lambda s: (round(s[0].start / 200), s[1].start))
    for i, s in enumerate(objs[:7]):
        c = im.crop((s[1].start, s[0].start, s[1].stop, s[0].stop)).resize((64, 64), Image.LANCZOS)
        c.save(f'assets/class/classicon_{IDS[i]}.png', optimize=True)
    print('icons', len(objs))
elif mode == 'bg':
    im = Image.open(args[1]).convert('RGB')
    im.save('assets/class/class_bg.png', optimize=True)
    print('bg', im.size)
