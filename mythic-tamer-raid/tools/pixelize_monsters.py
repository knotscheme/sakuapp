"""モンスターシート（同じ種族の5体を横一列）を、64×64のドット絵に変換するスクリプト。

使い方: python3 tools/pixelize_monsters.py シート画像 出力フォルダ ID1 ID2 ID3 ID4 ID5
例:     python3 tools/pixelize_monsters.py assets/raw/mon_slime.jpg assets/pixel/mon slime_Fire slime_Water slime_Grass slime_Light slime_Dark
- 背景（白・マゼンタ・真緑のどれでも）を透明にする。輪郭線の内側の白（目のハイライト等）は残す
- 体から離れた飾り（きらめき等）は、いちばん近い個体に含める
- 5体を同じ縮小率にそろえる（いちばん大きい個体が高さ54pxに収まる）。中心 x=32、足元 y=60 に置く
"""
import sys, os
import numpy as np
from PIL import Image
from scipy import ndimage

# --canvas N ：出力の大きさ（既定 64）。置き物・建物は大きめにする。高さは N×54/64、幅は N×60/64 に収まる
CV = int(sys.argv[sys.argv.index('--canvas') + 1]) if '--canvas' in sys.argv else 64
argv = list(sys.argv[1:])
if '--canvas' in argv:
    del argv[argv.index('--canvas') + 1]
args = [a for a in argv if not a.startswith('--')]
NODECO = '--nodeco' in sys.argv  # 体から離れた飾り（エンブレム）を捨てる
src, out, ids = args[0], args[1].rstrip('/'), args[2:]
os.makedirs(out, exist_ok=True)
im = np.array(Image.open(src).convert('RGB')).astype(int)
H, W, _ = im.shape
corner = np.median(np.concatenate([im[:8, :8].reshape(-1, 3), im[:8, -8:].reshape(-1, 3), im[-8:, :8].reshape(-1, 3), im[-8:, -8:].reshape(-1, 3)]), 0)
bgdist = np.abs(im - corner).sum(2)
CHROMA = corner.max() - corner.min() > 100  # マゼンタ・緑などの色背景（白背景ではない）
fg = bgdist > 45
if CHROMA and corner[1] < 100 and corner[0] > 150 and corner[2] > 150:
    # マゼンタ背景：輪郭線とマゼンタが混ざった画素（緑がほぼ0で赤≒青）は背景として扱う。
    # 紫の体（緑が少し入る）は残る
    R_, G_, B_ = im[..., 0], im[..., 1], im[..., 2]
    # --shadow ：置き物の下に描かれた紫っぽい影（緑が少しある暗いマゼンタ）も背景として扱う
    CONTAM = (G_ < (.42 if '--shadow' in sys.argv else .22) * np.minimum(R_, B_)) & (np.abs(R_ - B_) < .25 * np.maximum(R_, B_)) & (np.maximum(R_, B_) > 40)
else:
    CONTAM = np.zeros((H, W), bool)
fg &= ~CONTAM
lab, n = ndimage.label(ndimage.binary_closing(fg, iterations=1))
objs = ndimage.find_objects(lab)
sizes = ndimage.sum(np.ones_like(lab), lab, range(1, n + 1))
big = [i for i in range(n) if sizes[i] > 1500]
big.sort(key=lambda i: objs[i][1].start)
assert len(big) >= len(ids), f'found {len(big)} bodies'
big = sorted(sorted(big, key=lambda i: -sizes[i])[:len(ids)], key=lambda i: objs[i][1].start)
centers = [(objs[i][1].start + objs[i][1].stop) / 2 for i in big]
masks = [np.zeros((H, W), bool) for _ in ids]
for i in range(n):
    if sizes[i] < 30 or (NODECO and i not in big):
        continue
    cx = (objs[i][1].start + objs[i][1].stop) / 2
    k = int(np.argmin([abs(cx - c) for c in centers]))
    masks[k] |= lab == i + 1
# 輪郭線の内側を埋めるのは「体の本体」だけ。飾り（炎・芽など）と耳で囲まれたすき間は背景のまま抜く
L = im.sum(2)
scale_guess = max((objs[i][0].stop - objs[i][0].start) for i in big) / (54 * CV / 64)
lab0, n0 = ndimage.label(fg)
sz0 = ndimage.sum(np.ones_like(lab0), lab0, range(1, n0 + 1))
filled = []
for m in masks:
    ids0 = np.unique(lab0[m & (lab0 > 0)])
    main = max(ids0, key=lambda i: sz0[i - 1])
    core = lab0 == main
    body = ndimage.binary_fill_holes(core)
    # 囲まれたすき間のうち、背景色で中くらいの大きさのもの（耳と飾りの間など）は背景として抜く
    # ※小さい白＝目のハイライト、とても大きい白＝白い体 は埋めたまま
    # ※上の方（高さの上40%）のすき間だけが対象。白い体のモンスターは体の白と区別できないので行わない
    bys = np.where(body.any(1))[0]
    top_lim = bys.min() + (bys.max() - bys.min()) * .4
    whiteish = (bgdist[body] < 30).mean() > .25
    depth = ndimage.distance_transform_edt(ndimage.binary_fill_holes(m | body))
    gh, ng = ndimage.label(body & ~core)
    for gi, gs in enumerate(ndimage.find_objects(gh)):
        gm = gh[gs] == gi + 1
        area = gm.sum()
        cy = gs[0].start + np.where(gm)[0].mean()
        bgl = (bgdist[gs][gm] < 90) | CONTAM[gs][gm]
        deep_gap = depth[gs][gm].min() > scale_guess * 9  # 体の奥（胸の宝石など）は背景ではない
        if (CHROMA and ((bgl.mean() > .35 and not deep_gap) or (bgdist[gs][gm] < 50).mean() > .5)) or (not whiteish and cy < top_lim and 120 < area < 6000 and (bgdist[gs][gm] < 30).mean() > .85):
            body[gs] &= ~gm
    rest = m & ~body
    # 飾りの中の小さな穴（ハイライト等）だけは埋める
    holes, nh = ndimage.label(ndimage.binary_fill_holes(rest) & ~rest)
    small = np.zeros_like(rest)
    for hi_, hs in enumerate(ndimage.find_objects(holes)):
        hm = holes[hs] == hi_ + 1
        if hm.sum() < 150:
            small[hs] |= hm
    f_ = body | rest | small
    if CHROMA:  # 背景色の画素（細いすき間に残ったもの）は、どこにあっても体に含めない
        f_ &= ~((((bgdist < 90) | CONTAM) & (depth <= scale_guess * 9)) | (bgdist < 50))
    filled.append(f_)
masks = filled
boxes = [ndimage.find_objects(m.astype(int))[0] for m in masks]
TARGET = 54 * CV / 64
scale = max((b[0].stop - b[0].start) for b in boxes) / TARGET
scale = max(scale, max((b[1].stop - b[1].start) for b in boxes) / (60 * CV / 64))
L = im.sum(2)
OUT_RGB = np.array([26, 18, 34])  # 統一する輪郭線の色（ほぼ黒の紫寄り）


def rgb2hue(a):
    a = np.asarray(a, float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    mx, mn = np.max(a, -1), np.min(a, -1)
    d = np.where(mx - mn == 0, 1, mx - mn)
    h = np.where(mx == r, (g - b) / d % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    return np.where(mx - mn == 0, 0, h)


def safe_kill(m, kill):
    """kill を外しても体がちぎれないようにする（ちぎれる所に接する画素は残す）。細い脚やしっぽを守る"""
    st8 = np.ones((3, 3), int)
    n0 = ndimage.label(m, structure=st8)[1]
    for _ in range(4):
        lb2, n2 = ndimage.label(m & ~kill, structure=st8)
        if n2 <= n0 or not kill.any():
            break
        sz2 = ndimage.sum(np.ones_like(lb2), lb2, range(1, n2 + 1))
        # ちぎれる部分のうち、4画素以上ある（意味のある脚・しっぽ）ものだけ守る。ゴミの粒は守らない
        keep_parts = np.isin(lb2, np.where((sz2 < sz2.max()) & (sz2 >= 4))[0] + 1)
        if not keep_parts.any():
            break
        kill = kill & ~ndimage.binary_dilation(keep_parts, structure=st8.astype(bool))
    return kill


def unify_outline(c, blend=None, bgfrac=None):
    """外周の線を取り除いてから、全モンスター共通の1px輪郭線を引き直す（線の太さ・色のばらつきをなくす）。"""
    c = c.copy()
    if CHROMA:  # 外側に接している、背景と同じ色合いの画素（にじみの残り）を外す
        bh = rgb2hue(corner)
        for _ in range(3):
            m = c[..., 3] > 0
            ring = m & ~ndimage.binary_erosion(m)
            rgb = c[..., :3].astype(float)
            mx, mn = rgb.max(2), rgb.min(2)
            sat = (mx - mn) / np.maximum(mx, 1)
            hue = rgb2hue(rgb)
            close = (np.abs((hue - bh + 180) % 360 - 180) < 28) & (sat > .3) & (mx > 60)
            kill = ring & close & (blend if blend is not None else True)
            if not kill.any():
                break
            c[safe_kill(c[..., 3] > 0, kill)] = 0
    if CHROMA and CONTAM.any():  # 外周で、すぐ内側の画素よりマゼンタ寄りの画素（にじみ）を外す
        for _ in range(3):
            m = c[..., 3] > 0
            ring = m & ~ndimage.binary_erosion(m)
            inner = m & ~ring
            if not inner.any():
                break
            rgb = c[..., :3].astype(int)
            ex = np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1]
            ix = ndimage.distance_transform_edt(~inner, return_distances=False, return_indices=True)
            gr = rgb[..., 1] < .65 * np.minimum(rgb[..., 0], rgb[..., 2])  # 緑が少ない＝マゼンタ寄り（ピンクの舌などは残す）
            kill = ring & gr & (ex > 35) & (ex > ex[ix[0], ix[1]] + 30)
            if not kill.any():
                break
            c[safe_kill(c[..., 3] > 0, kill)] = 0
    def ring_info(c):
        m = c[..., 3] > 0
        ring = m & ~ndimage.binary_erosion(m)
        rgb = c[..., :3].astype(int)
        lum = rgb.sum(2)
        ex = np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1]
        inner = ndimage.binary_erosion(m, iterations=2)  # 2px内側＝線ではなく体の色
        if not inner.any():
            inner = ndimage.binary_erosion(m)
        if inner.any():
            ix = ndimage.distance_transform_edt(~inner, return_distances=False, return_indices=True)
            iex = ex[ix[0], ix[1]]
        else:
            iex = ex
        # 比べる明るさは「すぐ隣の内側の画素」。細い舌やしっぽは内側の画素がないので削られない
        ilum = ndimage.maximum_filter(np.where(m & ~ring, lum, 0), size=3)
        return ring, lum, ex, ilum, iex

    for _ in range(2):  # 元の線（外周の暗い画素）を最大2pxまで外す
        ring, lum, ex, ilum, iex = ring_info(c)
        dark = ring & ((lum < 120) | ((lum < 230) & (lum < ilum * .8)) | ((lum < 400) & (lum < ilum * .65)))
        if dark.sum() < ring.sum() * .25:
            break
        c[safe_kill(c[..., 3] > 0, dark)] = 0
    # 仕上げ：外周に残った、体の色より暗い画素・マゼンタ寄りの画素（線やにじみの残り）を外す
    for _ in range(2):
        ring, lum, ex, ilum, iex = ring_info(c)
        m = c[..., 3] > 0  # 太い部分の縁だけが対象（細い耳・しっぽは削らない）
        thick = ndimage.binary_dilation(ndimage.binary_erosion(m, iterations=2), iterations=3)
        kill = ring & thick & (((lum < 400) & (lum < ilum * .65)) | (CHROMA and CONTAM.any()) & (ex > 22) & (ex > iex + 20) & (c[..., 1].astype(int) < .65 * np.minimum(c[..., 0], c[..., 2]).astype(int)))
        if not kill.any():
            break
        c[safe_kill(c[..., 3] > 0, kill)] = 0
    # 輪郭の外に飛び出した、体より暗い小さなとげ（元の線の残り）を外す。体と同じ暗さの脚先などは残す
    m = c[..., 3] > 0
    lum = c[..., :3].astype(int).sum(2)
    core_ = ndimage.binary_opening(m, structure=np.ones((3, 3), bool))
    tl, tn = ndimage.label(m & ~core_, structure=np.ones((3, 3), int))
    for ti in range(1, tn + 1):
        tm = tl == ti
        if tm.sum() > 4:
            continue
        nb_ = ndimage.binary_dilation(tm, structure=np.ones((3, 3), bool)) & core_
        if nb_.any() and lum[tm].mean() < 330 and lum[tm].mean() < lum[nb_].mean() * .6:
            m2 = (c[..., 3] > 0) & ~tm
            st8 = np.ones((3, 3), int)
            if ndimage.label(m2, structure=st8)[1] <= ndimage.label(c[..., 3] > 0, structure=st8)[1]:
                c[tm] = 0  # 外しても体がちぎれないときだけ
    m = c[..., 3] > 0
    # まわりに何もない孤立した1画素だけ取り除く（細い茎などは残す）
    nb = ndimage.convolve(m.astype(int), np.ones((3, 3), int), mode='constant') - m
    m &= nb > 0
    # 体から離れて浮いている小さな粒（きらめき等の残り）も取り除く
    lb, nl = ndimage.label(m, structure=np.ones((3, 3), int))
    if nl > 1:
        sz = ndimage.sum(m, lb, range(1, nl + 1))
        for li in range(nl):
            if sz[li] < 12 and sz[li] < sz.max():
                m[lb == li + 1] = False
    c[~m] = 0
    # 体の内側にできた、ごく小さなすき間（角と頭の間など）は線の色で埋める。ぽつんと穴が開いて見えないように
    edge = ndimage.binary_dilation(m) & ~m  # 上下左右＋斜めの外側1px
    hl, nh = ndimage.label(ndimage.binary_fill_holes(m | edge) & ~(m | edge))
    for hi_ in range(1, nh + 1):
        hm = hl == hi_
        # 元の絵でも背景だった所（足の指の間・輪の内側など）は埋めない
        if hm.sum() <= 10 and (bgfrac is None or bgfrac[hm].mean() < .6):
            edge |= hm
    idx = ndimage.distance_transform_edt(~m, return_distances=False, return_indices=True)
    near = c[idx[0], idx[1], :3].astype(float)
    col = (OUT_RGB * .8 + near * .2).round().astype(np.uint8)
    c[edge, :3] = col[edge]
    c[edge, 3] = 255
    return c


for k, (mid, m, b) in enumerate(zip(ids, masks, boxes)):
    y0, x0, h, w = b[0].start, b[1].start, b[0].stop - b[0].start, b[1].stop - b[1].start
    ph, pw = int(h / scale) + 1, int(w / scale) + 1
    patch = np.zeros((ph, pw, 4), np.uint8)
    dep = ndimage.distance_transform_edt(ndimage.binary_fill_holes(m))
    # 細い部分（しっぽ・脚・角など、縮小すると消えてしまう線）
    r_ = max(1, int(round(scale * .6)))
    thin = m & ~ndimage.binary_opening(m, structure=np.ones((2 * r_ + 1, 2 * r_ + 1), bool))
    blend = np.zeros((ph, pw), bool)  # 背景と混ざった縁のブロック
    pbg = np.ones((ph, pw))  # 元の絵で背景だった割合
    for yy in range(ph):
        for xx in range(pw):
            ya, yb = int(y0 + yy * scale), int(y0 + (yy + 1) * scale)
            xa, xb = int(x0 + xx * scale), int(x0 + (xx + 1) * scale)
            mm = m[ya:yb, xa:xb]
            if mm.size == 0:
                continue
            pbg[yy, xx] = 1 - mm.mean()
            if mm.mean() < .45 and not (mm.mean() >= .15 and thin[ya:yb, xa:xb].sum() >= scale * .8):
                continue
            c = im[ya:yb, xa:xb][mm]
            if CHROMA:  # 背景色に近い画素（にじみ）は使わない
                keep = np.abs(c - corner).sum(1) > 110
                if dep[ya:yb, xa:xb].min() > scale * 9:  # 体の奥の紫の光はそのまま使う
                    keep = np.abs(c - corner).sum(1) > 50
                if keep.mean() < .4:
                    continue
                c = c[keep]
            if mm.mean() < .8:  # 縁は暗い側を採って輪郭線を残す
                c = c[c.sum(1).argsort()[: max(1, len(c) // 3)]]
            col = np.median(c, 0)
            blend[yy, xx] = mm.mean() < .8 or (CHROMA and keep.mean() < .8)
            if CHROMA and mm.mean() < .8:  # 縁に混ざった背景色を抜く（マゼンタ背景なら赤と青を緑に寄せる）
                lo = col.min()
                for ch in range(3):
                    if corner[ch] > 128 and col[ch] > lo + 25:
                        col[ch] = lo + (col[ch] - lo) * .35
            patch[yy, xx, :3] = col
            patch[yy, xx, 3] = 255
    canvas = np.zeros((CV, CV, 4), np.uint8)
    cblend = np.zeros((CV, CV), bool)
    ox, oy = CV // 2 - pw // 2, CV - 4 - ph
    cbg = np.ones((CV, CV))
    for yy in range(ph):
        for xx in range(pw):
            if 0 <= oy + yy < CV and 0 <= ox + xx < CV:
                cbg[oy + yy, ox + xx] = pbg[yy, xx]
    for yy in range(ph):
        for xx in range(pw):
            Y, X = oy + yy, ox + xx
            if 0 <= Y < CV and 0 <= X < CV and patch[yy, xx, 3]:
                canvas[Y, X] = patch[yy, xx]
                cblend[Y, X] = blend[yy, xx]
    if CHROMA:  # 64pxにしてから残ったマゼンタ混じりの画素は、まわりの色で塗りなおす
        rgb = canvas[..., :3].astype(int)
        R_, G_, B_ = rgb[..., 0], rgb[..., 1], rgb[..., 2]
        bad = (canvas[..., 3] > 0) & (G_ < .3 * np.minimum(R_, B_)) & (np.abs(R_ - B_) < .3 * np.maximum(R_, B_)) & (np.maximum(R_, B_) > 40)
        # 外側の近くだけ（体の奥の紫の光は残す）。奥でも、ほぼ純粋なマゼンタは直す
        bad &= ndimage.binary_dilation(canvas[..., 3] == 0, iterations=2) | (G_ < .2 * np.minimum(R_, B_))
        if CONTAM.any() and bad.any():
            good = (canvas[..., 3] > 0) & ~bad
            idx = ndimage.distance_transform_edt(~good, return_distances=False, return_indices=True)
            canvas[bad] = canvas[idx[0], idx[1]][bad]
    if CHROMA and CONTAM.any():
        # マゼンタ寄りの色が数画素だけぽつんとある＝背景の残り（紫の体・紫の光が多いモンスターは対象外）
        rgb = canvas[..., :3].astype(int)
        R_, G_, B_ = rgb[..., 0], rgb[..., 1], rgb[..., 2]
        cand = (canvas[..., 3] > 0) & (np.minimum(R_, B_) - G_ > 50) & (G_ < .45 * np.minimum(R_, B_)) & (np.abs(R_ - B_) < .3 * np.maximum(R_, B_))
        if 0 < cand.sum() <= 4:
            good = (canvas[..., 3] > 0) & ~cand
            idx = ndimage.distance_transform_edt(~good, return_distances=False, return_indices=True)
            canvas[cand] = canvas[idx[0], idx[1]][cand]
    canvas = unify_outline(canvas, cblend, cbg)
    Image.fromarray(canvas).save(f'{out}/{mid}.png')
print('scale', round(scale, 2), 'saved', ids)
