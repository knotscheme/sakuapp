"""sim.luau が書き出した部品の位置を、背景に重ねて絵にする。python tools/rbx_shot.py 部品.json 背景 出力"""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); ids = json.load(open(f'{R}/tools/rbx_ids.json')); by = {f'rbxassetid://{v["id"]}': k for k, v in ids.items()}; OX = 46
for f in os.listdir(f'{R}/art/rbx/ui'): by.setdefault(f'rbxassetid://@{f.rsplit(".", 1)[0]}', f'ui/{f}')      # まだ上げていない絵（STUB=1）
bg = Image.open(sys.argv[2]).convert('RGBA'); K = bg.width/844; cache = {}
for d in json.load(open(sys.argv[1])):
    x, y, w, h = [v*K for v in d['b']]; x += OX*K; w, h = max(1, round(w)), max(1, round(h))
    if d['a'] <= .01: continue
    if d['kind'] == 't': t = Image.new('RGBA', (w, h)); mid = d.get('al', '').endswith('Center'); ImageDraw.Draw(t).text((w/2 if mid else 0, 0), d['text'], anchor='ma' if mid else 'la', font=ImageFont.truetype(os.environ.get('JFONT', '/usr/share/fonts/opentype/ipafont-gothic/ipagp.ttf'), round(d['size']*K*.8)), fill=tuple(int(v*255) for v in d['c'])+(255,))
    elif d['kind'] == 'i' and d['id'] not in by: t = Image.new('RGBA', (w, h)); ImageDraw.Draw(t).ellipse((0, 0, w-1, h-1), fill=tuple(int(v*150) for v in d['c'])+(255,))
    elif d['kind'] == 'i':
        n = by[d['id']]; im = cache.setdefault(n, Image.open(f'{R}/art/rbx/{n}').convert('RGBA')); a, b, c, e = d['r'] if d['r'][2] else (0, 0, *im.size)
        if d.get('fit', '').endswith('Fit'): f = min(w/c, h/e); x += (w-c*f)/2; y += (h-e*f)/2; w, h = max(1, round(c*f)), max(1, round(e*f))
        if d.get('fit', '').endswith('Crop'): f = max(w/c, h/e); a += (c-w/f)/2; b += (e-h/f)/2; c, e = w/f, h/f
        if d.get('tile') and 'fog' in n: im = Image.fromarray(np.tile(np.asarray(im), (1, 2, 1))); c, e = im.size
        t = im.crop((int(min(a, a+c)), int(b), int(max(a, a+c)), int(b+e))).transpose(Image.FLIP_LEFT_RIGHT if c < 0 else Image.ROTATE_180).rotate(0 if c < 0 else 180).resize((w, h), Image.LANCZOS)
        ch = t.split(); t = Image.merge('RGBA', [ch[i].point(lambda v, k=d['c'][i]: int(v*k)) for i in range(3)]+[ch[3].point(lambda v: int(v*d['a']))])
    else: t = Image.new('RGBA', (w, h), tuple(int(v*255) for v in d['c'])+(int(d['a']*255),))
    if d.get('g'):      # 色と透け具合の移り変わり
        g = d['g']; v = np.linspace(0, 1, h if g['rot'] == 90 else w); A = np.ones((h, w, 4))*[*d['c'], d['a']]; sh = (lambda q: q[:, None]) if g['rot'] == 90 else (lambda q: q[None])
        if g['c']: K_ = np.array(g['c']); A[..., :3] *= np.stack([sh(np.interp(v, K_[:, 0], K_[:, i])) for i in (1, 2, 3)], -1)
        if g['a']: K_ = np.array(g['a']); A[..., 3] *= 1-sh(np.interp(v, K_[:, 0], K_[:, 1]))
        t = Image.fromarray((A*255).astype(np.uint8), 'RGBA')
    if d.get('cn'): m = Image.new('L', (w*4, h*4), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, w*4-1, h*4-1), min(d['cn']*K, min(w, h)/2)*4, fill=255); from PIL import ImageChops; t.putalpha(ImageChops.multiply(t.getchannel('A'), m.resize((w, h), Image.LANCZOS)))
    if d['rot']: q = t.rotate(-d['rot'], Image.BICUBIC, expand=True); x -= (q.width-w)/2; y -= (q.height-h)/2; t = q
    if d.get('clip'):
        a, b, c, e = [v*K for v in d['clip']]; a += OX*K; c += OX*K; m = Image.new('L', t.size, 0); m.paste(255, (max(0, round(a-x)), max(0, round(b-y)), max(0, round(c-x)), max(0, round(e-y)))); t.putalpha(Image.composite(t.getchannel('A'), Image.new('L', t.size, 0), m))
    L = Image.new('RGBA', bg.size); L.paste(t, (round(x), round(y))); bg = Image.alpha_composite(bg, L)
bg.convert('RGB').save(sys.argv[3])
