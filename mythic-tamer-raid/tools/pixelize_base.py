"""素体シート（全身＋パーツ分割の画像）を96pxドット絵に変換するスクリプト。

使い方: python3 tools/pixelize_base.py assets/raw/base_body_sheet.jpg assets/pixel/
- 白背景を透明にし、最も大きい塊を「全身」、それ以外の大きめの塊を「パーツ」とみなす
- 全身の高さが TARGET_H になるよう、ブロックごとの最頻色で縮小（JPEGのにじみを除く）
- 少ない色数に減色し、右向きにそろえるため左右反転
- 各パーツを全身の中の位置に合わせ（テンプレートマッチ）、96×96の同じキャンバス上の位置に置いて書き出す
"""
import sys, json
import numpy as np
from PIL import Image
from scipy import ndimage

CANVAS, TARGET_H, FOOT_Y, CX = 128, 84, 90, 48
O = (12, 28)  # 96px基準の座標を128キャンバスのどこに置くか（髪の上・横のはみ出し用の余白）
src, out = sys.argv[1], sys.argv[2].rstrip('/')
im = np.array(Image.open(src).convert('RGB')).astype(int)
H, W, _ = im.shape
fg = im.sum(2) < 720  # 白以外
lab, n = ndimage.label(ndimage.binary_fill_holes(ndimage.binary_closing(fg, iterations=2)))
objs = [(i + 1, sl) for i, sl in enumerate(ndimage.find_objects(lab))]
objs = [(i, sl) for i, sl in objs if (sl[0].stop - sl[0].start) * (sl[1].stop - sl[1].start) > 3000]
objs.sort(key=lambda o: -(o[1][0].stop - o[1][0].start) * (o[1][1].stop - o[1][1].start))
full_i, full_sl = objs[0]
scale = (full_sl[0].stop - full_sl[0].start) / TARGET_H


def shrink(i, sl):
    """塊を scale 分の1に縮小（各ブロックの最頻色）。背景は透明。"""
    y0, y1, x0, x1 = sl[0].start, sl[0].stop, sl[1].start, sl[1].stop
    h, w = round((y1 - y0) / scale), round((x1 - x0) / scale)
    rgba = np.zeros((h, w, 4), np.uint8)
    for y in range(h):
        for x in range(w):
            ya, yb = int(y0 + y * scale), int(y0 + (y + 1) * scale)
            xa, xb = int(x0 + x * scale), int(x0 + (x + 1) * scale)
            blk = im[ya:yb, xa:xb].reshape(-1, 3)
            m = (lab[ya:yb, xa:xb] == i).reshape(-1)
            if m.mean() < .5:
                continue
            if (blk[m].sum(1) > 735).mean() > .45:  # 腕と胴・脚の間のすき間など、塊の内側の真っ白は背景（下着の明るい部分は残す）
                continue
            q = (blk[m] // 24) * 24 + 12
            keys, cnt = np.unique(q, axis=0, return_counts=True)
            mode = keys[cnt.argmax()]
            near = blk[m][np.abs(q - mode).sum(1) == 0]
            rgba[y, x, :3] = near.mean(0)
            rgba[y, x, 3] = 255
    return rgba


def quantize(imgs, k=14):
    """全画像まとめて k 色に減色（簡易 k-means）。"""
    px = np.concatenate([a[a[..., 3] > 0][:, :3] for a in imgs]).astype(float)
    rng = np.random.default_rng(0)
    cen = px[rng.choice(len(px), k, replace=False)]
    for _ in range(20):
        d = ((px[:, None] - cen[None]) ** 2).sum(2)
        a = d.argmin(1)
        cen = np.array([px[a == j].mean(0) if (a == j).any() else cen[j] for j in range(k)])
    res = []
    for img in imgs:
        o = img.copy()
        m = o[..., 3] > 0
        v = o[m][:, :3].astype(float)
        o[m, :3] = cen[((v[:, None] - cen[None]) ** 2).sum(2).argmin(1)].round()
        res.append(o)
    return res, cen


full = shrink(full_i, full_sl)
parts = [(i, sl, shrink(i, sl)) for i, sl in objs[1:]]
allq, pal = quantize([full] + [p[2] for p in parts])
full, parts = allq[0], [(p[0], p[1], q) for p, q in zip(parts, allq[1:])]

# 右向きにそろえる（元絵は耳が右＝左向き）
full = full[:, ::-1]
parts = [(i, sl, q[:, ::-1]) for i, sl, q in parts]

# 全身を128キャンバスへ（96px基準の座標＋O）：足裏を FOOT_Y、中心を CX に
fh, fw = full.shape[:2]
ox, oy = CX - fw // 2 + O[0], FOOT_Y - fh + O[1]
canvas = np.zeros((CANVAS, CANVAS, 4), np.uint8)
canvas[oy:oy + fh, ox:ox + fw] = full
Image.fromarray(canvas).save(f'{out}/base_full.png')

print('base', {'canvas': CANVAS, 'origin': O, 'box': [ox, oy, fw, fh]})
