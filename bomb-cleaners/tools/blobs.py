"""マゼンタ背景のシートから、絵のかたまり（blob）を見つけて、行ごとに並べて表示する（調べる用）"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

def mask_of(im):
    a = np.asarray(im.convert('RGB')).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    mag = (r > 150) & (b > 150) & (g < 120) & (abs(r - b) < 90)
    return ~mag

def blobs(path, minarea=300, close=6):
    im = Image.open(path)
    m = mask_of(im)
    m = ndimage.binary_closing(m, iterations=close)
    lab, n = ndimage.label(m)
    objs = ndimage.find_objects(lab)
    out = []
    for i, sl in enumerate(objs):
        area = (lab[sl] == i + 1).sum()
        if area >= minarea:
            out.append((sl[1].start, sl[0].start, sl[1].stop, sl[0].stop, area))
    out.sort(key=lambda b: (b[1] // 60, b[0]))
    return out

if __name__ == '__main__':
    for p in sys.argv[1:]:
        bl = blobs(p)
        print(p, len(bl))
        for b in bl:
            print('  ', b)
