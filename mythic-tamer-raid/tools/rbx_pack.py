"""ドット絵の PNG を、ロブロックスのコード（ModuleScript）に埋め込める形にまとめるスクリプト。
ロブロックスでは、絵をアップロードしなくても EditableImage に画素を書けば表示できる。テスト段階ではこれを使う。

形式：1枚ごとに { w=幅, h=高さ, p=色の表（base64・RGBA×色数。0番は透明）, d=画素（base64・[個数-1, 色番号] の繰り返し）}
使い方: python3 -I tools/rbx_pack.py   （mythic-tamer-raid フォルダで実行）
出力: rbx/src/shared/Sprites/*.luau
"""
import base64, glob, os
from PIL import Image

OUT = 'rbx/src/shared/Sprites'
os.makedirs(OUT, exist_ok=True)


def enc(im):
    im = im.convert('RGBA')
    w, h = im.size
    px = list(im.get_flattened_data()) if hasattr(im, 'get_flattened_data') else list(im.getdata())
    # 色が255を超えたら減らす（透明はそのまま）
    cols = {c for c in px if c[3] > 0}
    if len(cols) > 255:
        q = im.convert('RGB').quantize(colors=255, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert('RGB')
        qp = list(q.get_flattened_data()) if hasattr(q, 'get_flattened_data') else list(q.getdata())
        px = [(qp[i][0], qp[i][1], qp[i][2], 255) if px[i][3] > 0 else (0, 0, 0, 0) for i in range(len(px))]
    pal = [(0, 0, 0, 0)]
    idx = {}
    data = bytearray()
    run, cur = 0, None
    for c in px:
        if c[3] == 0:
            k = 0
        else:
            c = (c[0], c[1], c[2], 255)
            if c not in idx:
                idx[c] = len(pal)
                pal.append(c)
            k = idx[c]
        if k == cur and run < 256:
            run += 1
        else:
            if cur is not None:
                data += bytes([run - 1, cur])
            cur, run = k, 1
    data += bytes([run - 1, cur])
    pb = bytes(v for c in pal for v in c)
    return w, h, base64.b64encode(pb).decode(), base64.b64encode(bytes(data)).decode()


def module(group, items):
    """1枚＝1つの ModuleScript（Sprites/グループ/名前）。使う時に読み込むので、街にいる間にダンジョンの絵を読まずにすむ"""
    d_ = f'{OUT}/{group}'
    os.makedirs(d_, exist_ok=True)
    for f in glob.glob(d_ + '/*.luau'):
        os.remove(f)
    tot = 0
    for name, im in items:
        w, h, p, d = enc(im)
        s = f'-- 自動生成（tools/rbx_pack.py）。手で直さない\nreturn {{ w = {w}, h = {h}, p = "{p}", d = "{d}" }}\n'
        open(f'{d_}/{name}.luau', 'w').write(s)
        tot += len(s)
    print(group, len(items), 'images', tot // 1024, 'KB')


# 街：1280×720 を 640×360 の4枚に
town = Image.open('rbx/assets/town.png')
module('Town', [(f'town_{i}_{j}', town.crop((i * 640, j * 360, i * 640 + 640, j * 360 + 360))) for j in range(2) for i in range(2)])
# 草原ダンジョン：256×256 の区画（x=-3..2, y=-2..1）
module('ArenaGrassland', [('a' + os.path.basename(f)[6:-4].replace('-', 'm'), Image.open(f)) for f in sorted(glob.glob('rbx/assets/arena/arena_*.png'))])
# 主人公・たまご
eggs = Image.open('assets/pixel/item/eggs.png')
names = ['white', 'silver', 'gold', 'red', 'pink', 'rainbow']
module('Misc', [('avatar', Image.open('rbx/assets/avatar.png'))] + [(f'egg_{n}', eggs.crop((i * 56, 0, i * 56 + 56, 64))) for i, n in enumerate(names)])
# モンスター
module('Mon', [(os.path.basename(f)[:-4], Image.open(f)) for f in sorted(glob.glob('assets/pixel/mon/*.png'))] + [(os.path.basename(f)[5:-4], Image.open(f)) for f in sorted(glob.glob('rbx/assets/boss_*.png'))])

# モンスターの設定（名前・属性・レア度・攻撃力）：rbx/assets/mon.json（試作の MON・DUN を書き出したもの）から
import json
J = json.load(open('rbx/assets/mon.json'))
def lua(v):
    if isinstance(v, bool): return 'true' if v else 'false'
    if isinstance(v, (int, float)): return repr(v)
    if isinstance(v, str): return '"' + v.replace('"', '\\"') + '"'
    if isinstance(v, list): return '{ ' + ', '.join(lua(x) for x in v) + ' }'
    if isinstance(v, dict): return '{ ' + ', '.join(f'{k} = {lua(x)}' for k, x in v.items()) + ' }'
L = ['-- 自動生成（tools/rbx_pack.py）。試作の MON から', 'return {']
for k, m in J['MON'].items():
    keep = {x: m[x] for x in ('n', 'el', 'r', 'sp', 'atk', 'no', 'boss', 'ur') if x in m}
    L.append(f'\t["{k}"] = {lua(keep)},')
L.append('}')
os.makedirs('rbx/src/shared/Config', exist_ok=True)
open('rbx/src/shared/Config/Monsters.luau', 'w').write('\n'.join(L) + '\n')
D = ['-- 自動生成（tools/rbx_pack.py）。試作の DUN から', 'return {']
for d in J['DUN']:
    D.append('\t' + lua(d) + ',')
D.append('}')
open('rbx/src/shared/Config/Dungeons.luau', 'w').write('\n'.join(D) + '\n')
print('config ok')
