"""ストーリー用の横スクロールの地面を、ダンジョンの地面タイル（assets/pixel/ground）と置き物（assets/pixel/map）から作る。
- 横 P=3072・縦 1024（ワールドの y -512〜512）。左右のはしがつながるので、何回並べても継ぎ目が出ない
- まん中に左から右へゆるく波うつ道。台（o_plat）は置かない
- 置き物は、歩ける帯（y -170〜210）の上と下に多め、帯の中は小さいもの（草・花）だけ少し
- 出力：rbx/assets/story/<id>/<i>_<j>.png（256×256、i=0..11, j=0..3）と、会話の背景 rbx/assets/story/bg_<id>.png（192×160）

使い方: python3 -I tools/make_story_map.py
"""
import math, os, random
import numpy as np
from PIL import Image

P, H, T = 3072, 1024, 256
G, M, OUT = 'assets/pixel/ground', 'assets/pixel/map', 'rbx/assets/story'
# id → (置き物（大）, 置き物（小・帯の中にも）, 道のふちの色)
SETS = {
    'Grassland': (['g_oak', 'g_oak', 'g_stump', 'g_mossrock', 't_bush', 'g_sign'], ['g_grass', 't_flower', 'g_grass'], (214, 178, 128)),
    'Volcano': (['v_rock', 'v_lavarock', 'v_deadtree', 'v_crystal'], ['v_bones', 'v_rock'], (240, 140, 70)),
    'AbyssTemple': (['a_pillar', 'a_coral', 'a_seaweed', 'a_clam'], ['a_barnacle', 'a_seaweed'], (200, 220, 230)),
    'SkyRuins': (['s_column', 's_broken', 's_statue', 's_crystal'], ['s_rubble'], (235, 225, 190)),
    'DemonCitadel': (['d_pillar', 'd_brazier', 'd_gargoyle', 'd_crystal'], ['d_bricks'], (150, 60, 90)),
    'Xmas': (['x_tree', 'x_snowman', 'x_gifts', 'x_sign'], ['x_cane'], (235, 240, 255)),
}
ROAD_Y, ROAD_W = 532, 150  # 道のまん中の行（ワールド y=+20）と幅


def tiled(tex: Image.Image) -> Image.Image:
    out = Image.new('RGB', (P, H))
    for y in range(0, H, tex.height):
        for x in range(0, P, tex.width):
            out.paste(tex, (x, y))
    return out


def noise(seed: int, k: int) -> np.ndarray:
    """横にくり返せるなめらかな模様（0〜1）。k＝横の波の数"""
    rng = np.random.default_rng(seed)
    xs = np.arange(P)[None, :] / P * 2 * math.pi
    ys = np.arange(H)[:, None] / H * 2 * math.pi
    v = np.zeros((H, P))
    for _ in range(6):
        a, b = rng.integers(1, k + 1), rng.integers(1, 4)
        v += np.sin(a * xs + rng.random() * 6.3) * np.cos(b * ys + rng.random() * 6.3)
    return (v - v.min()) / (v.max() - v.min())


def road_center(x: float) -> float:
    t = x / P * 2 * math.pi
    return ROAD_Y + 38 * math.sin(t * 2) + 18 * math.sin(t * 3 + 1.3)


def build(did: str):
    big, small, edge = SETS[did]
    g = Image.open(f'{G}/{did}_g.png').convert('RGB')
    v = Image.open(f'{G}/{did}_v.png').convert('RGB')
    r = Image.open(f'{G}/{did}_r.png').convert('RGB')
    base = np.array(tiled(g))
    var = np.array(tiled(v))
    road = np.array(tiled(r))
    nz = noise(hash(did) % 1000, 4)
    img = np.where((nz > 0.62)[..., None], var, base)
    # 道（ふちは2pxの明るい線＋1pxの影）
    ys = np.arange(H)[:, None]
    cy = np.array([road_center(x) for x in range(P)])[None, :]
    half = ROAD_W / 2 + 10 * np.sin(np.arange(P)[None, :] / P * 2 * math.pi * 5)
    d = np.abs(ys - cy) - half
    img = np.where((d < 0)[..., None], road, img)
    edge_m = (d >= 0) & (d < 2)
    img[edge_m] = edge
    shade = (d >= 2) & (d < 3)
    img[shade] = (img[shade] * 0.75).astype(img.dtype)
    out = Image.fromarray(img.astype(np.uint8)).convert('RGBA')
    # 置き物
    rnd = random.Random(did)
    items = []
    for _ in range(420):
        x = rnd.uniform(0, P)
        y = rnd.uniform(40, H - 20)
        if abs(y - road_center(x)) < ROAD_W / 2 + 40:
            continue
        inband = 312 < y < 752  # 歩ける帯（少しゆとり）
        if inband:
            if rnd.random() < 0.75:
                continue
            name = rnd.choice(small)
        else:
            name = rnd.choice(big + small)
        if any((x - a) ** 2 + (y - b) ** 2 < 58 ** 2 for a, b, _ in items):
            continue
        items.append((x, y, name))
    items.sort(key=lambda t: t[1])
    for x, y, name in items:
        sp = Image.open(f'{M}/{name}.png').convert('RGBA')
        sp = sp.crop(sp.getbbox())
        k = 1.15 if name in big else 0.9
        sp = sp.resize((int(sp.width * k), int(sp.height * k)), Image.NEAREST)
        if rnd.random() < 0.5:
            sp = sp.transpose(Image.FLIP_LEFT_RIGHT)
        for dx in (-P, 0, P):  # 左右のはしでつながるように、はみ出した分を反対側にも描く
            px, py = int(x - sp.width / 2 + dx), int(y - sp.height)
            if px + sp.width > 0 and px < P:
                out.paste(sp, (px, py), sp)
    os.makedirs(f'{OUT}/{did}', exist_ok=True)
    for i in range(P // T):
        for j in range(H // T):
            out.crop((i * T, j * T, (i + 1) * T, (j + 1) * T)).save(f'{OUT}/{did}/{i}_{j}.png')
    # 会話の背景：道のあたりを縮めた小さな絵
    out.crop((600, 260, 600 + 768, 260 + 640)).resize((192, 160), Image.BOX).save(f'{OUT}/bg_{did}.png')
    out.resize((P // 4, H // 4), Image.BOX).save(f'/tmp/story_{did}.png')
    print(did, len(items), 'props')


if __name__ == '__main__':
    for did in SETS:
        build(did)
