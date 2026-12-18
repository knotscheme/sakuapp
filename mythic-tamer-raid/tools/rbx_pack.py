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

# アトラス：rbx/atlas/<グループ>_<番号>.png。アップロード済みの番号は rbx/atlas/ids.json（ファイル名 → {sha, id}）
import hashlib, json as _json
ATL = 'rbx/atlas'
os.makedirs(ATL, exist_ok=True)
IDS = _json.load(open(f'{ATL}/ids.json')) if os.path.exists(f'{ATL}/ids.json') else {}
UPLOADED_GROUPS = set(IDS.get('_groups', []))  # 前回すべてアップロード済みだったグループ（下で確かめなおす）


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


ALL = {}  # グループ → [(名前, 絵)]。最後にアトラス（1024×1024 までの大きな1枚）にまとめる


def module(group, items):
    """1枚＝1つの ModuleScript（Sprites/グループ/名前）。使う時に読み込むので、街にいる間にダンジョンの絵を読まずにすむ
    アトラスが Roblox にアップロード済みのグループは、埋め込みを作らない（公開データを小さくするため）"""
    items = [(n, im.convert('RGBA')) for n, im in items]
    if group not in ('Icon', 'Fx', 'FxSheet', 'Class', 'ClassBg', 'Raid', 'RaidBg', 'Prologue') and not group.startswith('Loading'):
        # 半透明を使わない絵は、少しでも色があれば不透明にそろえる（埋め込みと同じ）
        # glow（やわらかい光の丸）だけは半透明のまま（不透明にするとただの丸になる）
        items = [(n, im if (group, n) == ('Misc', 'glow') else Image.merge('RGBA', (*im.split()[:3], im.split()[3].point(lambda a: 255 if a > 0 else 0)))) for n, im in items]
    ALL[group] = items
    d_ = f'{OUT}/{group}'
    for f in glob.glob(d_ + '/*.luau'):
        os.remove(f)
    if os.path.isdir(d_) and not os.listdir(d_):
        os.rmdir(d_)
    if group in UPLOADED_GROUPS or group.startswith('Loading'):
        return
    os.makedirs(d_, exist_ok=True)
    tot = 0
    for name, im in items:
        w, h, p, d = enc(im, group in ('Icon', 'Fx', 'FxSheet', 'Class', 'Raid', 'Prologue'))
        s = f'-- 自動生成（tools/rbx_pack.py）。手で直さない\nreturn {{ w = {w}, h = {h}, p = "{p}", d = "{d}" }}\n'
        open(f'{d_}/{name}.luau', 'w').write(s)
        tot += len(s)
    print(group, len(items), 'images', tot // 1024, 'KB')


# 街：1280×720 を 640×360 の4枚に
town = Image.open('rbx/assets/town.png')
# 街は 2560×1080（左の 640 が訓練場、右の 640 がレイドの門、下の 360 がストーリーの門。ゲームの座標では x=-640〜1920, y=0〜1080）
module('Town', [(f'town_{i}_{j}', town.crop((i * 640, j * 360, i * 640 + 640, j * 360 + 360))) for j in range(town.height // 360) for i in range(town.width // 640)])
# ダンジョンの地面：256×256 の区画（x=-3..2, y=-2..1）。ダンジョンごとに1グループ（Arena<id>）
for dd in sorted(glob.glob('rbx/assets/arena/*/')):
    did = os.path.basename(dd.rstrip('/'))
    module('Arena' + did, [('a' + os.path.basename(f)[:-4].replace('-', 'm'), Image.open(f)) for f in sorted(glob.glob(dd + '*.png'))])
# ダンジョン入口のカードの背景：地面のまん中あたりを縮めた小さな絵（DunBg/<id>、192×160）
_dun = []
for dd in sorted(glob.glob('rbx/assets/arena/*/')):
    did = os.path.basename(dd.rstrip('/'))
    _m = Image.new('RGBA', (6 * 256, 4 * 256))
    for f in glob.glob(dd + '*.png'):
        x, y = map(int, os.path.basename(f)[:-4].split('_'))
        _m.paste(Image.open(f).convert('RGBA'), ((x + 3) * 256, (y + 2) * 256))
    _cx, _cy = 3 * 256, 2 * 256
    _dun.append((did, _m.crop((_cx - 384, _cy - 320, _cx + 384, _cy + 320)).resize((192, 160), Image.BOX)))
module('DunBg', _dun)
# ストーリーの横スクロールの地面（tools/make_story_map.py。256×256 を 横12×縦4。Story<id>/s<i>_<j>）と、会話の背景（StoryBg/<id>）
for dd in sorted(glob.glob('rbx/assets/story/*/')):
    did = os.path.basename(dd.rstrip('/'))
    module('Story' + did, [('s' + os.path.basename(f)[:-4], Image.open(f)) for f in sorted(glob.glob(dd + '*.png'))])
module('StoryBg', [(os.path.basename(f)[3:-4], Image.open(f)) for f in sorted(glob.glob('rbx/assets/story/bg_*.png'))])
# 着せかえのパーツ（128×128。マント→体→本→頭→顔→髪→帽子の順に重ねる）
module('Av', [(os.path.basename(f)[:-4], Image.open(f)) for f in sorted(glob.glob('rbx/assets/av/*.png'))])
# アイコン（餌・魔導書・宝箱）
module('Icon', [(os.path.basename(f)[:-4], Image.open(f)) for f in sorted(glob.glob('rbx/assets/icon/*.png'))])
# スタンプ8種（tools/stamp_cut.py）
module('Stamp', [(os.path.basename(f)[:-4], Image.open(f)) for f in sorted(glob.glob('rbx/assets/stamp/*.png'))])
# ストーリーのバフのカードの絵（192×192。背景まで描いた正方形）
module('Card', [(os.path.basename(f)[:-4], Image.open(f)) for f in sorted(glob.glob('rbx/assets/card/*.png'))])
# バトルの演出（ダメージの数字・星・弾・粒・閃光。tools/export_fx.js で試作から書き出す）
module('Fx', [(os.path.basename(f)[:-4], Image.open(f)) for f in sorted(glob.glob('rbx/assets/fx/*.png'))])
# 描きおこしの技エフェクト（1コマ 112×112。tools/fx_embed.py が書き出す）。半透明をそのまま使う
module('FxSheet', [(os.path.basename(f)[:-4], Image.open(f)) for f in sorted(glob.glob('rbx/assets/fxsheet/*.png'))])
# 主人公・たまご
eggs = Image.open('assets/pixel/item/eggs.png')
names = ['white', 'silver', 'gold', 'red', 'pink', 'rainbow']
_sign = Image.open('assets/pixel/map/g_sign.png').convert('RGBA')
# glow：モンスターのレア度のオーラ（白いやわらかい丸。ImageColor3 で色をつける）
import numpy as _np
_yy, _xx = _np.mgrid[0:64, 0:64]
_r = _np.sqrt((_xx - 31.5) ** 2 + (_yy - 31.5) ** 2) / 32
_ga = _np.zeros((64, 64, 4), 'uint8'); _ga[..., :3] = 255; _ga[..., 3] = (_np.clip(1 - _r, 0, 1) ** 1.8 * 255).astype('uint8')
_glow = Image.fromarray(_ga, 'RGBA')
module('Misc', [(f'egg_{n}', eggs.crop((i * 56, 0, i * 56 + 56, 64))) for i, n in enumerate(names)] + [('sign', _sign.crop(_sign.getbbox())), ('glow', _glow), ('rankboard', Image.open('assets/pixel/misc/rankboard.png').convert('RGBA'))] + [(f'dummy_{i}', Image.open(f'assets/pixel/misc/dummy_{i}.png').convert('RGBA')) for i in (1, 2, 3)] + [('raidgate', Image.open('assets/pixel/raid/gate.png').convert('RGBA')), ('storygate', Image.open('assets/pixel/misc/storygate.png').convert('RGBA')), ('gachaboard', Image.open('assets/pixel/misc/gachaboard.png').convert('RGBA')), ('photopanel', Image.open('assets/pixel/misc/photopanel.png').convert('RGBA')), ('snowball', Image.open('assets/pixel/misc/snowball.png').convert('RGBA')), ('mansion', Image.open('assets/pixel/misc/mansion.png').convert('RGBA'))])  # dummy：訓練場のダミー（tools/dummy_cut.py）  # sign：街の看板（42×46）／rankboard：ランキングボード
# 館のラウンジ（tools/cut_lounge.py）：背景 2560×756 を 640×378 の8枚に、家具・エレベーター・受付の机
_lb = Image.open('assets/pixel/lounge/bg.png').convert('RGBA')
module('Lounge', [(f'bg_{i}_{j}', _lb.crop((i * 640, j * 378, i * 640 + 640, j * 378 + 378))) for j in range(2) for i in range(4)] + [(k, Image.open(f'assets/pixel/lounge/{k}.png').convert('RGBA')) for k in ('piano', 'aquarium', 'vending', 'sofa', 'armchair', 'table', 'fire', 'elev_c', 'elev_o', 'desk', 'can_milk', 'can_cocoa', 'can_melon', 'can_gold', 'can_orange', 'can_grape', 'can_lemon', 'can_matcha', 'can_ramune', 'can_rainbow', 'chand', 'chand_off', 'carpet', 'rope', 'sign', 'win_day', 'win_night', 'crane_a', 'crane_b', 'claw_o', 'claw_c', 'claw_top', 'crane_bg', 'chute', 'photo', 'camera', 'cafe', 'stool', 'latte', 'cake', 'vase', 'dstatue', 'palm', 'champ', 'gclock', 'bust', 'fount_a', 'fount_b', 'note1', 'note2', 'note4', 'clef', 'spark', 'dot', 'heart', 'star')])
# マイルームの家具（絵は表示の2倍。tools/cut_home.py）と壁紙・床のタイル（tools/home_tiles.py）
module('Home', [(os.path.basename(f)[:-4], Image.open(f).convert('RGBA')) for f in sorted(glob.glob('rbx/assets/home/*.png'))])
# クラスの絵（assets/class。tools/class_art.py で紫を抜いたもの）：立ち絵 art_<ID>・アイコン icon_<ID>、背景は別グループ
module('Class', [('art_' + os.path.basename(f)[6:-4], Image.open(f)) for f in sorted(glob.glob('assets/class/class_*.png')) if not f.endswith('_bg.png')] + [('icon_' + os.path.basename(f)[10:-4], Image.open(f)) for f in sorted(glob.glob('assets/class/classicon_*.png'))])
_cbg = Image.open('assets/class/class_bg.png').convert('RGBA')
module('ClassBg', [('bg', _cbg.resize((1024, round(_cbg.height * 1024 / _cbg.width)), Image.LANCZOS))])
# ガチャの背景（tools/xmas_items.py が作る。横1024）
module('GachaBg', [('bg', Image.open('assets/class/gacha_xmas_bg.png').convert('RGBA')), ('shinryu', Image.open('assets/class/gacha_shinryu_bg.png').convert('RGBA')), ('shop', Image.open('assets/class/shop_bg.png').convert('RGBA')), ('girl', Image.open('assets/class/shop_girl.png').convert('RGBA')), ('hana', Image.open('assets/class/hana_big.png').convert('RGBA')), ('ev_rain', Image.open('assets/class/ev_rain.png').convert('RGBA')), ('night', Image.open('assets/class/gacha_night_bg.png').convert('RGBA')), ('day', Image.open('assets/class/gacha_day_bg.png').convert('RGBA')), ('meikai', Image.open('assets/class/gacha_meikai_bg.png').convert('RGBA')), ('otogi', Image.open('assets/class/gacha_otogi_bg.png').convert('RGBA')), ('sunset', Image.open('assets/class/gacha_sunset_bg.png').convert('RGBA')), ('eye_c', Image.open('assets/class/gacha_eye_c.png').convert('RGBA')), ('eye_o', Image.open('assets/class/gacha_eye_o.png').convert('RGBA'))])  # shop・girl：ショップの背景と店員（tools/shop_art_cut.py）
# ロード画面（ReplicatedFirst から rbxassetid で直接出す）：ロゴ・7クラスの立ち絵（高さ300）と背景
_logo = Image.open('assets/class/logo.png').convert('RGBA')
_arts = []
for f in sorted(glob.glob('assets/class/class_*.png')):
    if f.endswith('_bg.png'):
        continue
    im = Image.open(f).convert('RGBA')
    _arts.append(('art_' + os.path.basename(f)[6:-4], im.resize((round(im.width * 300 / im.height), 300), Image.LANCZOS)))
module('Loading', [('logo', _logo.resize((640, round(_logo.height * 640 / _logo.width)), Image.LANCZOS))] + _arts)
_lbg = Image.open('assets/class/loading_bg.png').convert('RGBA')
module('LoadingBg', [('bg', _lbg.resize((1024, round(_lbg.height * 1024 / _lbg.width)), Image.LANCZOS))])
# 部屋へ移動中の画面の背景（館の廊下。assets/raw/home/hall_loading.jpg）
_hall = Image.open('assets/raw/home/hall_loading.jpg').convert('RGBA')
module('HallBg', [('bg', _hall.resize((1024, round(_hall.height * 1024 / _hall.width)), Image.LANCZOS))])
# ロード画面のポスター（tools/poster で作った 1920×1080 を 960×540 の4枚に分ける。左上・右上・左下・右下）
_pst = Image.open('assets/class/poster.png').convert('RGBA')
module('LoadingPoster', [(f'p{i}', _pst.crop(((i % 2) * 960, (i // 2) * 540, (i % 2) * 960 + 960, (i // 2) * 540 + 540))) for i in range(4)])
# モンスター
# レイド：曜日ごとの超大型ボス（上半身・幅500）と、レイドの戦場の背景（tools/raid_cut.py）
module('Raid', [(k, Image.open(f'assets/pixel/raid/{k}.png').convert('RGBA')) for k in ('sun', 'moon', 'lava', 'sea', 'tree', 'gold', 'pre_volk', 'pre_hades', 'pre_alice', 'pre_cerb', 'pre_cind')])
# プロローグ（tools/cut_prologue.py）：霧の城の背景・黒い霧の主（ふつう・呪い）・始原の魔導書（ふつう・ひび割れ）・記憶のかけら
module('Prologue', [(k, Image.open(f'assets/pixel/prologue/{k}.png').convert('RGBA')) for k in ('castle', 'boss', 'boss2', 'book', 'book_crack', 'shard', 'mem1', 'mem2', 'mem3', 'mem4', 'mem5', 'mem6', 'mem7')])
module('RaidBg', [('bg', Image.open('assets/pixel/raid/bg.png').convert('RGBA')), ('fg', Image.open('assets/pixel/raid/fg.png').convert('RGBA'))])
module('Mon', [(os.path.basename(f)[:-4], Image.open(f)) for f in sorted(glob.glob('assets/pixel/mon/*.png'))] + [(os.path.basename(f)[5:-4], Image.open(f)) for f in sorted(glob.glob('rbx/assets/boss_*.png'))])
# 大きく出すとき用のモンスター（キャンバス128。tools/make_monsters_hd.py）
module('MonHD', [(os.path.basename(f)[:-4], Image.open(f)) for f in sorted(glob.glob('assets/pixel/monhd/*.png'))])
# 色違い：色相を150度ずらした絵を前もって作っておく（EditableImage が使えない端末でも同じ色に出す）
def _shiny(im):
    import colorsys
    im = im.convert('RGBA')
    px = im.load()
    memo = {}
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a_ = px[x, y]
            if a_ == 0:
                continue
            k = (r, g, b)
            if k not in memo:
                h, s_, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
                r2, g2, b2 = colorsys.hsv_to_rgb((h + 150 / 360) % 1, min(1, s_ * 1.1), v)
                memo[k] = (int(r2 * 255 + 0.5), int(g2 * 255 + 0.5), int(b2 * 255 + 0.5))
            px[x, y] = (*memo[k], a_)
    return im
module('MonS', [(n, _shiny(im)) for n, im in ALL['Mon']])


# レア度のオーラ（tools/aura_sheet.py。1コマ 120×102・8コマのループ）
module('Aura', [(os.path.basename(f)[:-4], Image.open(f)) for f in sorted(glob.glob('rbx/assets/aura/*.png'))])
# ボスの前の警告アニメ（tools/warn_cut.py）
module('Warn', [(n, Image.open(f'assets/pixel/warn/{n}.png')) for n in ('band', 'mark', 'skull', 'warning', 'danger')])

# ---- アトラスを作る（グループごと。棚づめ）
def pack(items, M=1024, gap=0):
    # gap：絵どうしのすき間（なめらかに拡大・回転する絵で、となりの絵のはしがにじんで線に見えないように）
    order = sorted(range(len(items)), key=lambda i: (-items[i][1].size[1], -items[i][1].size[0]))
    sheets, place = [], {}
    cur = None
    for i in order:
        w0, h0 = items[i][1].size
        g_ = gap if w0 + gap <= M and h0 + gap <= M else 0  # 大きさいっぱいの絵はすき間なし
        w, h = w0 + g_, h0 + g_
        assert w <= M and h <= M
        if cur is None or (cur['x'] + w > M and cur['y'] + cur['sh'] + h > M) or (cur['x'] + w <= M and cur['y'] + h > M):
            cur = {'x': 0, 'y': 0, 'sh': 0, 'n': len(sheets), 'W': 0, 'H': 0}
            sheets.append(cur)
        if cur['x'] + w > M:
            cur['x'], cur['y'], cur['sh'] = 0, cur['y'] + cur['sh'], 0
            if cur['y'] + h > M:
                cur = {'x': 0, 'y': 0, 'sh': 0, 'n': len(sheets), 'W': 0, 'H': 0}
                sheets.append(cur)
        place[i] = (cur['n'], cur['x'], cur['y'], w0, h0)
        cur['x'] += w
        cur['sh'] = max(cur['sh'], h)
        cur['W'] = max(cur['W'], cur['x'])
        cur['H'] = max(cur['H'], cur['y'] + h)
    return sheets, place


for f in glob.glob(f'{ATL}/*.png'):
    os.remove(f)
MAN = {}
allUp = set()
for g, items in ALL.items():
    sheets, place = pack(items, gap=4 if g in ('Fx', 'Icon') else 0)
    imgs = [Image.new('RGBA', (sh['W'], sh['H']), (0, 0, 0, 0)) for sh in sheets]
    for i, (n, im) in enumerate(items):
        k, x, y, w, h = place[i]
        imgs[k].paste(im, (x, y))
    files = []
    ok = True
    for k, im in enumerate(imgs):
        fn = f'{g}_{k}.png'
        im.save(f'{ATL}/{fn}', optimize=True)
        sha = hashlib.sha1(im.tobytes() + bytes(str(im.size), 'ascii')).hexdigest()
        files.append({'file': fn, 'sha': sha})
        e = IDS.get(fn)
        if not (e and e.get('sha') == sha and e.get('id')):
            ok = False
    MAN[g] = {'files': files, 'items': {n: place[i] for i, (n, _) in enumerate(items)}}
    if ok:
        allUp.add(g)
_json.dump(MAN, open(f'{ATL}/manifest.json', 'w'), ensure_ascii=False)
if allUp != UPLOADED_GROUPS:
    IDS['_groups'] = sorted(allUp)
    _json.dump(IDS, open(f'{ATL}/ids.json', 'w'), ensure_ascii=False, indent=1)
    print('アップロード済みのグループが変わったので、もう一度実行してください:', sorted(allUp))
# Sprites/Atlas：アップロード済みのグループだけ（画像の番号と、1枚ごとの位置）
L = ['-- 自動生成（tools/rbx_pack.py）。手で直さない', '-- アップロード済みのアトラス：ids[グループ] = { 画像の番号… }、at[グループ][名前] = { 何枚目, x, y, 幅, 高さ }', 'return {', '\tids = {']
for g in sorted(UPLOADED_GROUPS & allUp):
    L.append(f'\t\t{g} = {{ ' + ', '.join(str(IDS[f["file"]]['id']) for f in MAN[g]['files']) + ' },')
L += ['\t},', '\tat = {']
for g in sorted(UPLOADED_GROUPS & allUp):
    L.append(f'\t\t{g} = {{')
    for n, (k, x, y, w, h) in MAN[g]['items'].items():
        L.append(f'\t\t\t["{n}"] = {{ {k + 1}, {x}, {y}, {w}, {h} }},')
    L.append('\t\t},')
L += ['\t},', '}']
open(f'{OUT}/Atlas.luau', 'w').write('\n'.join(L) + '\n')
# ロード画面用（ReplicatedFirst/LoadArt）：画像の番号と位置
os.makedirs('rbx/src/first', exist_ok=True)
L = ['-- 自動生成（tools/rbx_pack.py）。ロード画面の絵：[名前] = { 画像の番号, x, y, 幅, 高さ }', 'return {']
for g in ('Loading', 'LoadingBg', 'LoadingPoster'):
    for n, (k, x, y, w, h) in MAN[g]['items'].items():
        e = IDS.get(MAN[g]['files'][k]['file'])
        L.append(f'\t["{n}"] = {{ {e["id"] if e and e.get("sha") == MAN[g]["files"][k]["sha"] else 0}, {x}, {y}, {w}, {h} }},')
L.append('}')
open('rbx/src/first/LoadArt.luau', 'w').write('\n'.join(L) + '\n')
print('atlas:', sum(len(m['files']) for m in MAN.values()), 'sheets', '／アップロード済み', sorted(UPLOADED_GROUPS & allUp))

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
MON = {k: {x: m[x] for x in ('n', 'el', 'r', 'sp', 'atk', 'no', 'boss', 'ur', 'fusion', 'xm', 'sec', 'foe', 'rd') if x in m} for k, m in J['MON'].items()}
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
