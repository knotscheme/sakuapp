"""assets/pixel/map の絵を prototype/index.html の MAP_URI に埋め込む（透明な余白を切り落とし、255色のパレット画像にして軽くする）。
使い方: python3 -I tools/embed_map.py
"""
import glob, os, io, base64, json
from PIL import Image
p = 'prototype/index.html'
s = open(p).read()
d = {}
for f in sorted(glob.glob('assets/pixel/map/*.png')):
    im = Image.open(f).convert('RGBA')
    im = im.crop(im.getbbox()).quantize(colors=255, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
    b = io.BytesIO()
    im.save(b, 'PNG', optimize=True)
    d[os.path.basename(f)[:-4]] = 'data:image/png;base64,' + base64.b64encode(b.getvalue()).decode()
a = s.index('const MAP_URI=')
b = s.index(';const MAPP={};', a)
s = s[:a] + 'const MAP_URI=' + json.dumps(d) + s[b:]
open(p, 'w').write(s)
print(len(d), 'sprites,', sum(len(v) for v in d.values()) // 1024, 'KB')
