"""assets/pixel/map の絵を MAP_URI に、assets/pixel/item の絵を ITEM_URI に、prototype/index.html へ埋め込む（透明な余白を切り落とし、255色のパレット画像にして軽くする）。
使い方: python3 -I tools/embed_map.py
"""
import glob, os, io, base64, json
from PIL import Image
p = 'prototype/index.html'
s = open(p).read()
def pack(folder, trim):
  d = {}
  for f in sorted(glob.glob(f'assets/pixel/{folder}/*.png')):
    im = Image.open(f).convert('RGBA')
    if trim:
        im = im.crop(im.getbbox())
    im = im.quantize(colors=255, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
    b = io.BytesIO()
    im.save(b, 'PNG', optimize=True)
    d[os.path.basename(f)[:-4]] = 'data:image/png;base64,' + base64.b64encode(b.getvalue()).decode()
  return d


for name, folder, trim, store in [('MAP_URI', 'map', True, 'MAPP'), ('ITEM_URI', 'item', False, 'ITEMP'), ('OUTFIT_URI', 'outfit', False, 'OUTFITP'), ('MON_URI', 'mon', False, 'MONP')]:
    d = pack(folder, trim)
    a = s.index(f'const {name}=')
    b = s.index(f';const {store}={{}};', a)
    s = s[:a] + f'const {name}=' + json.dumps(d) + s[b:]
    print(name, len(d), 'sprites,', sum(len(v) for v in d.values()) // 1024, 'KB')
open(p, 'w').write(s)
