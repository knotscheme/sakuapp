"""切り抜いた PNG のふちを きれいにする（暗い背景でも灰色のギザギザが出ないように）。
1) 半透明のふちを 少し内側へ削る（灰色のにじみを落とす）
2) ふちの色を、すぐ内側の不透明な色（ほぼ太い紫の線）で塗りなおす
3) なめらかなアンチエイリアスをかけなおす
使い方: python3 -I tools/defringe.py art/a.png art/b.png ...（上書き）"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd


def defringe(im: Image.Image, erode: int = 2) -> Image.Image:
    a = np.asarray(im.convert('RGBA')).astype(np.float32)
    rgb, al = a[..., :3], a[..., 3] / 255
    solid = al > 0.6
    # 小さなゴミを消す
    lab, n = nd.label(solid)
    if n:
        sz = nd.sum(solid, lab, range(1, n + 1))
        solid &= ~np.isin(lab, [i + 1 for i, v in enumerate(sz) if v < 60])
    core = nd.binary_erosion(solid, iterations=erode)
    # ふちの色：いちばん近い core の画素の色をコピー
    idx = nd.distance_transform_edt(~core, return_distances=False, return_indices=True)
    fill = rgb[idx[0], idx[1]]
    out_rgb = np.where(core[..., None], rgb, fill)
    # アルファ：core を少しふくらませて、なめらかに
    soft = nd.gaussian_filter(core.astype(np.float32), 0.9)
    alpha = np.clip((soft - 0.25) / 0.5, 0, 1)
    alpha = np.maximum(alpha, core.astype(np.float32))
    return Image.fromarray(np.dstack([out_rgb, alpha * 255]).astype(np.uint8), 'RGBA')


if __name__ == '__main__':
    for p in sys.argv[1:]:
        defringe(Image.open(p)).save(p)
        print('defringed', p)
