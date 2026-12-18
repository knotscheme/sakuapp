"""顔パーツシート（頭＋顔セット10種）から、96px素体の頭に重ねる顔レイヤーを作るスクリプト。

使い方: python3 tools/pixelize_faces.py assets/raw/face_sheet.jpg assets/pixel/
- 各セットの「目・眉・鼻・口・ほお」を肌色の背景から切り抜く（目のハイライトの白は残す）
- 見本の頭（目の位置に白い丸）から、目と頭の大きさの比を求めて縮小率を決める
- 右向きにそろえるため左右反転し、96×96キャンバスの目の位置（素体の頭に合わせた座標）へ置く
"""
import sys, json, os
import numpy as np
from PIL import Image
from scipy import ndimage

src, out = sys.argv[1], sys.argv[2].rstrip('/')
im = np.array(Image.open(src).convert('RGB')).astype(int)
SKIN = np.array([247, 224, 203])
# セルの範囲（シートの配置：2列×5段）
COLS = [(728, 938), (1048, 1272)]
ROWS = [(55, 185), (185, 322), (322, 452), (452, 590), (590, 742)]
# 見本の頭：幅369px（耳込み）、目の間隔143px → 素体の頭（幅46px）では目の間隔18px
SCALE = 143 / 17.9
O = (12, 28)  # 96px基準の座標を128キャンバスのどこに置くか
EYE_MID = (51.8 + O[0], 35.0 + O[1])  # 両目の中点（96px基準で (51.8, 35)。右向きにした後）

dist = np.abs(im - SKIN).sum(2)
lum = im.sum(2)
n = 0
_adj = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'adjust.json')
ADJ = json.load(open(_adj)) if os.path.exists(_adj) else None
os.makedirs(f'{out}/final', exist_ok=True)
for r0, r1 in ROWS:
    for c0, c1 in COLS:
        n += 1
        # 端に接した目が「背景」と判定されないよう、まわりを肌色で10px埋めてから処理する
        P = 10
        rgb = np.pad(im[r0:r1, c0:c1], ((P, P), (P, P), (0, 0)), constant_values=0)
        rgb[:P], rgb[-P:], rgb[:, :P], rgb[:, -P:] = SKIN, SKIN, SKIN, SKIN
        d = np.abs(rgb - SKIN).sum(2)
        L = rgb.sum(2)
        inside = ndimage.binary_erosion(ndimage.binary_fill_holes(d < 70), iterations=3)
        dark = (d > 55) & (L < 735) & inside
        region = ndimage.binary_fill_holes(ndimage.binary_closing(dark, iterations=2))
        blush = inside & (d > 22) & ((rgb[..., 0] - rgb[..., 2]) > 70) & (L < 720)
        feat = (region | blush) & inside
        # 両目の中心：上65%の暗い画素を左右に分けた重心
        h, w = feat.shape
        ys, xs = np.where(dark[: int(h * .65)])
        left = xs < w / 2
        ex = (xs[left].mean() + xs[~left].mean()) / 2
        ey = ys.mean()
        def shrink(sc):
            # 縮小（ブロック内の特徴画素が35%以上ならその平均色）→ 右向きに反転
            pw, ph = int(w / sc) + 1, int(h / sc) + 1
            patch = np.zeros((ph, pw, 4), np.uint8)
            for py in range(ph):
                for px_ in range(pw):
                    ya, yb = int(py * sc), int((py + 1) * sc)
                    xa, xb = int(px_ * sc), int((px_ + 1) * sc)
                    m = feat[ya:yb, xa:xb]
                    if m.size == 0 or m.mean() < .35:
                        continue
                    c = rgb[ya:yb, xa:xb][m]
                    darkest = c[c.sum(1).argsort()[: max(1, len(c) // 2)]] if m.mean() < .7 else c
                    patch[py, px_, :3] = darkest.mean(0)
                    patch[py, px_, 3] = 255
            return patch[:, ::-1], pw - 1 - ex / sc, ey / sc

        def put(patch, cxy):
            canvas = np.zeros((128, 128, 4), np.uint8)
            ph, pw = patch.shape[:2]
            ox, oy = round(cxy[0]), round(cxy[1])
            for py in range(ph):
                for px_ in range(pw):
                    Y, X = oy + py, ox + px_
                    if 0 <= Y < 128 and 0 <= X < 128 and patch[py, px_, 3]:
                        canvas[Y, X] = patch[py, px_]
            return canvas

        patch, mx, my = shrink(SCALE)
        canvas = put(patch, (EYE_MID[0] - mx, EYE_MID[1] - my))
        Image.fromarray(canvas).save(f'{out}/face_{n:02d}.png')  # エディタ用（調整前）
        # エディタで調整した値を反映（両目の中点を A+(E-A)*s+d へ、縮小率は s 分の1）
        a = next((o for o in (ADJ or {}).get('face', []) if o['id'] == n), None)
        if a and (a['x'] or a['y'] or a['s'] != 1):
            A = ADJ['anchor']
            ex2, ey2 = A[0] + (EYE_MID[0] - A[0]) * a['s'] + a['x'], A[1] + (EYE_MID[1] - A[1]) * a['s'] + a['y']
            patch, mx, my = shrink(SCALE / a['s'])
            canvas = put(patch, (ex2 - mx, ey2 - my))
        Image.fromarray(canvas).save(f'{out}/final/face_{n:02d}.png')
print('faces', n)
