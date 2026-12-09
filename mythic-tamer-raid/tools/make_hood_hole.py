"""着ぐるみのフード（rbx/assets/av/hat_k*.png）の顔の穴の型 → rbx/assets/av/hole_<名前>.png（穴の中だけ白）。
着ぐるみのとき、髪はこの型の中だけ出す（前髪だけ見える）。使い方: python3 -I tools/make_hood_hole.py kbear kcat ...
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage
for k in sys.argv[1:]:
    a = np.array(Image.open(f'rbx/assets/av/hat_{k}.png'))[..., 3] > 0
    filled = ndimage.binary_fill_holes(a)
    hole = filled & ~a
    if hole.sum() < 50:  # 下が開いているとき：あごの下を閉じてから
        b = a.copy()
        ys, xs = np.where(a)
        b[ys.max(), xs.min():xs.max() + 1] = True
        hole = ndimage.binary_fill_holes(b) & ~a
    head = np.array(Image.open('rbx/assets/av/head_0.png'))[..., 3] > 0
    hole &= ndimage.binary_erosion(head, iterations=1)  # 頭の外（ツインテールの先など）は出さない
    out = np.zeros((128, 128, 4), np.uint8)
    out[hole] = (255, 255, 255, 255)
    Image.fromarray(out).save(f'rbx/assets/av/hole_{k}.png')
    print(k, int(hole.sum()))
