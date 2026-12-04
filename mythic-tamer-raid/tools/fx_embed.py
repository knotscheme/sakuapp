# 技エフェクトの連番（assets/fx/fx_*.png）を小さくして試作（prototype/index.html）に埋め込む
# 使い方：python3 tools/fx_embed.py   → index.html の /*FXS*/ ～ /*FXS_END*/ を書きかえる
import glob, os, io, base64, json, re
import numpy as np
from PIL import Image
F = 112  # 1コマの大きさ（ドット感を残すため小さめ。表示は pixelated で拡大）
DROP = {'fx_hit_fire': [4]}  # ほぼ同じコマは抜く（流れをなめらかに）
out = {}
for p in sorted(glob.glob('assets/fx/fx_*.png')):
    name = os.path.basename(p)[3:-4]
    im = Image.open(p).convert('RGBA'); s = im.height; n = im.width // s
    idx = [i for i in range(n) if i not in DROP.get('fx_' + name, [])]
    fr = [im.crop((i * s, 0, i * s + s, s)).resize((F, F), Image.LANCZOS) for i in idx]
    a = np.max([np.array(f)[..., 3] for f in fr], axis=0) > 25
    ys = np.where(a.any(axis=1))[0]
    sheet = Image.new('RGBA', (F * len(fr), F))
    for i, f in enumerate(fr): sheet.paste(f, (i * F, 0))
    b = io.BytesIO(); sheet.save(b, 'WEBP', quality=88, method=6)
    out[name] = {'u': 'data:image/webp;base64,' + base64.b64encode(b.getvalue()).decode(), 'n': len(fr), 'b': round((ys.max() + 1) / F, 3)}
    print(name, len(fr), len(b.getvalue()) // 1024, 'KB', out[name]['b'])
js = '/*FXS*/const FXS=' + json.dumps(out, separators=(',', ':')) + ';/*FXS_END*/'
P = 'prototype/index.html'; h = open(P).read()
if '/*FXS*/' in h:
    h = re.sub(r'/\*FXS\*/.*?/\*FXS_END\*/', lambda m: js, h, flags=re.S)
else:
    h = h.replace('function pxDiv(', js + '\nfunction pxDiv(', 1)
open(P, 'w').write(h)
print('total', sum(len(v['u']) for v in out.values()) // 1024, 'KB')
