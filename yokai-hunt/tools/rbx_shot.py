"""sim.luau が書き出した部品の位置を、背景に重ねて絵にする。python tools/rbx_shot.py 部品.json 背景 出力"""
import json, os, sys
from PIL import Image
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); ids = json.load(open(f'{R}/tools/rbx_ids.json')); by = {f'rbxassetid://{v["id"]}': k for k, v in ids.items()}; OX = 46
bg = Image.open(sys.argv[2]).convert('RGBA'); K = bg.width/844; cache = {}
for d in json.load(open(sys.argv[1])):
    x, y, w, h = [v*K for v in d['b']]; x += OX*K; w, h = max(1, round(w)), max(1, round(h))
    if d['a'] <= .01: continue
    if d['kind'] == 'i':
        n = by[d['id']]; im = cache.setdefault(n, Image.open(f'{R}/art/rbx/{n}').convert('RGBA')); a, b, c, e = d['r']; t = im.crop((int(a), int(b), int(a+c), int(b+e))).resize((w, h), Image.LANCZOS)
        ch = t.split(); t = Image.merge('RGBA', [ch[i].point(lambda v, k=d['c'][i]: int(v*k)) for i in range(3)]+[ch[3].point(lambda v: int(v*d['a']))])
    else: t = Image.new('RGBA', (w, h), tuple(int(v*255) for v in d['c'])+(int(d['a']*255),))
    if d['rot']: q = t.rotate(-d['rot'], Image.BICUBIC, expand=True); x -= (q.width-w)/2; y -= (q.height-h)/2; t = q
    if d.get('clip'):
        a, b, c, e = [v*K for v in d['clip']]; a += OX*K; c += OX*K; m = Image.new('L', t.size, 0); m.paste(255, (max(0, round(a-x)), max(0, round(b-y)), max(0, round(c-x)), max(0, round(e-y)))); t.putalpha(Image.composite(t.getchannel('A'), Image.new('L', t.size, 0), m))
    L = Image.new('RGBA', bg.size); L.paste(t, (round(x), round(y))); bg = Image.alpha_composite(bg, L)
bg.convert('RGB').save(sys.argv[3])
