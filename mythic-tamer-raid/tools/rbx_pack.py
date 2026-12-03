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


def enc(im, semi=False):
    im = im.convert('RGBA')
    w, h = im.size
    px = list(im.get_flattened_data()) if hasattr(im, 'get_flattened_data') else list(im.getdata())
    # 色が255を超えたら減らす（透明はそのまま）
    cols = {c for c in px if c[3] > 0}
    if len(cols) > 255:
        if semi and any(c[3] < 250 for c in cols):
            # 半透明がある絵（ガラスなど）は透明度ごと減色する
            q = im.quantize(colors=255, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).convert('RGBA')
            qp = list(q.get_flattened_data()) if hasattr(q, 'get_flattened_data') else list(q.getdata())
            px = [qp[i] if px[i][3] > 0 else (0, 0, 0, 0) for i in range(len(px))]
        else:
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
            # 半透明はそのまま残す（孵化器のガラスなど）
            c = (c[0], c[1], c[2], c[3] if semi and c[3] < 250 else 255)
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
    assert len(pal) <= 256, len(pal)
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
        w, h, p, d = enc(im, group in ('Icon', 'Fx'))
        s = f'-- 自動生成（tools/rbx_pack.py）。手で直さない\nreturn {{ w = {w}, h = {h}, p = "{p}", d = "{d}" }}\n'
        open(f'{d_}/{name}.luau', 'w').write(s)
        tot += len(s)
    print(group, len(items), 'images', tot // 1024, 'KB')


# 街：1280×720 を 640×360 の4枚に
town = Image.open('rbx/assets/town.png')
module('Town', [(f'town_{i}_{j}', town.crop((i * 640, j * 360, i * 640 + 640, j * 360 + 360))) for j in range(2) for i in range(2)])
# ダンジョンの地面：256×256 の区画（x=-3..2, y=-2..1）。ダンジョンごとに1グループ（Arena<id>）
for dd in sorted(glob.glob('rbx/assets/arena/*/')):
    did = os.path.basename(dd.rstrip('/'))
    module('Arena' + did, [('a' + os.path.basename(f)[:-4].replace('-', 'm'), Image.open(f)) for f in sorted(glob.glob(dd + '*.png'))])
# 着せかえのパーツ（128×128。マント→体→本→頭→顔→髪→帽子の順に重ねる）
module('Av', [(os.path.basename(f)[:-4], Image.open(f)) for f in sorted(glob.glob('rbx/assets/av/*.png'))])
# アイコン（餌・魔導書・宝箱）
module('Icon', [(os.path.basename(f)[:-4], Image.open(f)) for f in sorted(glob.glob('rbx/assets/icon/*.png'))])
# バトルの演出（ダメージの数字・星・弾・粒・閃光。tools/export_fx.js で試作から書き出す）
module('Fx', [(os.path.basename(f)[:-4], Image.open(f)) for f in sorted(glob.glob('rbx/assets/fx/*.png'))])
# 主人公・たまご
eggs = Image.open('assets/pixel/item/eggs.png')
names = ['white', 'silver', 'gold', 'red', 'pink', 'rainbow']
_sign = Image.open('assets/pixel/map/g_sign.png').convert('RGBA')
module('Misc', [(f'egg_{n}', eggs.crop((i * 56, 0, i * 56 + 56, 64))) for i, n in enumerate(names)] + [('sign', _sign.crop(_sign.getbbox()))])  # sign：街の看板（42×46）
# モンスター
module('Mon', [(os.path.basename(f)[:-4], Image.open(f)) for f in sorted(glob.glob('assets/pixel/mon/*.png'))] + [(os.path.basename(f)[5:-4], Image.open(f)) for f in sorted(glob.glob('rbx/assets/boss_*.png'))])

# ゲームの数値：rbx/assets/data.json（試作の MON・MSK・CL・BOOKS などを書き出したもの）から
import json, re
J = json.load(open('rbx/assets/data.json'))
CHESTS = json.load(open('rbx/assets/chests.json'))
IDENT = re.compile(r'^[A-Za-z_][A-Za-z0-9_]*$')
KW = {'and', 'break', 'do', 'else', 'elseif', 'end', 'false', 'for', 'function', 'if', 'in', 'local', 'nil', 'not', 'or', 'repeat', 'return', 'then', 'true', 'until', 'while', 'continue', 'type'}
def lua(v, ind=1):
    if v is None: return 'nil'
    if isinstance(v, bool): return 'true' if v else 'false'
    if isinstance(v, (int, float)): return repr(v)
    if isinstance(v, str): return '"' + v.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n') + '"'
    if isinstance(v, list): return '{ ' + ', '.join(lua(x, ind) for x in v) + ' }'
    if isinstance(v, dict):
        def key(k): return k if IDENT.match(k) and k not in KW else '[' + lua(k) + ']'
        return '{ ' + ', '.join(f'{key(k)} = {lua(x, ind)}' for k, x in v.items()) + ' }'
def table_module(path, head, d):
    L = [f'-- 自動生成（tools/rbx_pack.py）。{head}', 'return {']
    for k, v in d.items():
        kk = k if IDENT.match(k) and k not in KW else '[' + lua(k) + ']'
        L.append(f'\t{kk} = {lua(v)},')
    L.append('}')
    open(path, 'w').write('\n'.join(L) + '\n')
os.makedirs('rbx/src/shared/Config', exist_ok=True)
MON = {k: {x: m[x] for x in ('n', 'el', 'r', 'sp', 'atk', 'no', 'boss', 'ur', 'fusion') if x in m} for k, m in J['MON'].items()}
table_module('rbx/src/shared/Config/Monsters.luau', '試作の MON から', MON)
table_module('rbx/src/shared/Config/Skills.luau', '試作の MSK から（sk＝スキル、p＝効果、wz＝技、ou＝奥義）', J['MSK'])
D = ['-- 自動生成（tools/rbx_pack.py）。試作の DUN から（chests＝宝箱の位置）', 'return {']
for d in J['DUN']:
    d = dict(d); d['chests'] = CHESTS.get(d['id'], [])
    D.append('\t' + lua(d) + ',')
D.append('}')
open('rbx/src/shared/Config/Dungeons.luau', 'w').write('\n'.join(D) + '\n')
G = {k: J[k] for k in ('CL', 'SPELL', 'BOOKS', 'BAITS', 'OUTFITS', 'HATS', 'CAPES', 'HAIRS', 'FACES', 'SKINS', 'HAIRC', 'EYEC', 'TINTC', 'RAR', 'EL', 'BEAT', 'RECIPE', 'WAVEN', 'FAC')}
for v in G['BAITS'].values(): v.pop('ic', None)
G['FAC'] = [{k: f[k] for k in ('id', 'n', 'r')} for f in G['FAC']]
table_module('rbx/src/shared/Config/Game.luau', '試作のクラス・魔導書・餌・着せかえ・レア度・属性・融合レシピなど', G)
print('config ok')
