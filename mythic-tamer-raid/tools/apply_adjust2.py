"""髪11〜20（pixelize_hair2.py で作った画像）に、エディタの調整（assets/adjust.json の x・y・s と描き込み）を反映して assets/pixel/final に書く。
調整前の画像は assets/pixel/hair_XX.png（エディタの元画像）。描き込みがあれば assets/edits/hair_XX.png をそのまま使う。
エディタと同じ見え方：基準点 A を中心に s 倍し (x, y) ずらす。最近傍で拡大縮小（エディタの canvas 表示と同じ）。
使い方: python3 -I tools/apply_adjust2.py
"""
import json, os
import numpy as np
from PIL import Image
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
adj = json.load(open(os.path.join(root, 'assets', 'adjust.json'), encoding='utf-8'))
AX, AY = adj['anchor']
for t in ('hair', 'face'):
    for o in adj[t]:
        n = o['id']
        if n < 11:
            continue
        k = f'{t}_{n:02d}'
        ep = adj.get('edits', {}).get(k)
        src = np.array(Image.open(os.path.join(root, ep if ep else f'assets/pixel/{k}.png')).convert('RGBA'))
        s, dx, dy = o['s'], o['x'], o['y']
        ox, oy = AX + dx - AX * s, AY + dy - AY * s
        xs = np.floor((np.arange(128) + .5 - ox) / s).astype(int)
        ys = np.floor((np.arange(128) + .5 - oy) / s).astype(int)
        out = np.zeros_like(src)
        okx, oky = (xs >= 0) & (xs < 128), (ys >= 0) & (ys < 128)
        out[np.ix_(oky, okx)] = src[np.ix_(ys[oky], xs[okx])]
        Image.fromarray(out).save(os.path.join(root, 'assets', 'pixel', 'final', k + '.png'))
        print(k, o['x'], o['y'], o['s'], 'edit' if ep else '')
