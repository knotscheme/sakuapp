# 技エフェクトの連番（assets/fx/fx_*.png）を小さくして試作（prototype/index.html）に埋め込む
# 使い方：python3 tools/fx_embed.py   → index.html の /*FXS*/ ～ /*FXS_END*/ を書きかえる。Roblox 用のコマ（rbx/assets/fxsheet）と Config/FxSheets.luau も作る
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
    # レイドキャラの技は画面いっぱいに大きく出すので、元の絵の細かさを残す（最大 256）
    f0 = min(256, s) if name.startswith('sec_rd_') else F
    fr = [im.crop((i * s, 0, i * s + s, s)).resize((f0, f0), Image.LANCZOS) for i in idx]
    a = np.max([np.array(f)[..., 3] for f in fr], axis=0) > 25
    ys = np.where(a.any(axis=1))[0]
    sheet = Image.new('RGBA', (f0 * len(fr), f0))
    for i, f in enumerate(fr): sheet.paste(f, (i * f0, 0))
    # Roblox 用：1コマずつ rbx/assets/fxsheet/<名前>_<番号>.png（rbx_pack.py が FxSheet グループのアトラスにまとめる）
    os.makedirs('rbx/assets/fxsheet', exist_ok=True)
    for i, f in enumerate(fr): f.save(f'rbx/assets/fxsheet/{name}_{i}.png')
    b = io.BytesIO(); sheet.save(b, 'WEBP', quality=88, method=6)
    out[name] = {'u': 'data:image/webp;base64,' + base64.b64encode(b.getvalue()).decode(), 'n': len(fr), 'b': round((ys.max() + 1) / f0, 3)}
    print(name, len(fr), len(b.getvalue()) // 1024, 'KB', out[name]['b'])
js = '/*FXS*/const FXS=' + json.dumps(out, separators=(',', ':')) + ';/*FXS_END*/'
P = 'prototype/index.html'; h = open(P).read()
if '/*FXS*/' in h:
    h = re.sub(r'/\*FXS\*/.*?/\*FXS_END\*/', lambda m: js, h, flags=re.S)
else:
    h = h.replace('function pxDiv(', js + '\nfunction pxDiv(', 1)
open(P, 'w').write(h)
# Roblox 用：コマ数と、足元にそろえる時のシートの下の位置
L = ['-- 自動生成（tools/fx_embed.py）。描きおこしの技エフェクト：[名前] = { n = コマ数, b = 絵の下の位置（0〜1）}', 'return {']
for k, v in out.items(): L.append(f'\t{k} = {{ n = {v["n"]}, b = {v["b"]} }},')
open('rbx/src/shared/Config/FxSheets.luau', 'w').write('\n'.join(L + ['}']) + '\n')
print('total', sum(len(v['u']) for v in out.values()) // 1024, 'KB')
