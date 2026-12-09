"""マゼンタ背景の髪型シート（グレーの髪、2段×5）を、素体の頭に重ねる髪レイヤー（128px）にする。
使い方: python3 -I tools/pixelize_hair2.py シート 出力フォルダ 番号の始まり [番号:縮小率の倍率,上下px ...]
- 髪の塊ごとに、頭頂部の幅（てっぺんの丸みが十分ひろがった高さでの幅）が素体の頭（49px）になる縮小率にする
- 頭頂部の中心とてっぺん（アホ毛・リボン・おだんごは除く）を素体の頭に合わせ、右向きにそろえるため左右反転
- グレーのまま（ゲーム内で髪色に染める）
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

src, out, start = sys.argv[1], sys.argv[2].rstrip('/'), int(sys.argv[3])
ADJ = {}
for a in sys.argv[4:]:
    k, v = a.split(':')
    s_, dy = v.split(',')
    ADJ[int(k)] = (float(s_), int(dy))
O = (12, 28)
HEAD_CX, HEAD_TOP, CAP_W = 49 + O[0], 3 + O[1], 49
im = np.array(Image.open(src).convert('RGB')).astype(int)
R, G, B = im[..., 0], im[..., 1], im[..., 2]
mag = (G < .55 * np.minimum(R, B)) & (np.minimum(R, B) > 60)
fg = ndimage.binary_opening(~mag, iterations=1)
L = im.sum(2)
lab, n = ndimage.label(fg)
sz = ndimage.sum(fg, lab, range(1, n + 1))
big = [i + 1 for i in np.argsort(sz)[::-1][:10]]
objs = []
for k in big:
    m = lab == k
    # 近くの小さな塊（アホ毛の先・ひもなど）も同じ髪
    near = ndimage.binary_dilation(m, iterations=6)
    ids = set(np.unique(lab[near & fg])) - {0}
    ids = {i for i in ids if i == k or sz[i - 1] < 2000}
    m = np.isin(lab, list(ids))
    # 毛束のあいだの小さなすき間（シートでは背景が見えている）は髪で埋める。顔の穴のような大きな開口部はそのまま
    holes, nh = ndimage.label(ndimage.binary_fill_holes(m) & ~m)
    filled = np.zeros_like(m)
    for hidx, hs in enumerate(ndimage.find_objects(holes)):
        hm = holes[hs] == hidx + 1
        if hm.sum() < 2500:
            m[hs] |= hm
            filled[hs] |= hm
    # シートで髪の中に耳の形が線で描いてある所は切り抜く（線は残す）：EARLOBE="x,y x,y x,y .../..."（シートの座標の多角形）
    for poly in __import__('os').environ.get('EARLOBE', '').split('/'):
        pts = [tuple(map(int, q.split(','))) for q in poly.split()]
        if len(pts) >= 3 and m[pts[0][1], pts[0][0]]:
            from PIL import ImageDraw
            pm = Image.new('L', (m.shape[1], m.shape[0]))
            ImageDraw.Draw(pm).polygon(pts, fill=1)
            m &= ~(np.array(pm).astype(bool) & (L // 3 >= 80))
    ys, xs = np.where(m)
    objs.append((m, ys.min(), xs.min(), filled))
H = im.shape[0]
objs.sort(key=lambda o: (o[1] > H * .45, o[2]))
for idx, (m, _, _, filled) in enumerate(objs):
    num = start + idx
    sl = ndimage.find_objects(m.astype(int))[0]
    y0, x0 = sl[0].start, sl[1].start
    h, w = sl[0].stop - y0, sl[1].stop - x0
    widths = np.array([m[y].sum() for y in range(y0, y0 + h)])
    rows = [np.where(m[y])[0] for y in range(y0, y0 + h)]
    span = np.array([(r.max() - r.min() + 1) if len(r) else 0 for r in rows])
    top = y0 + int(np.argmax(span > span.max() * .45))  # てっぺん（細いアホ毛・リボンの上は飛ばす）
    capy = top + int(span.max() * .32)  # 頭頂部の幅を測る高さ
    r = np.where(m[capy])[0]
    capw, cx = r.max() - r.min() + 1, (r.max() + r.min()) / 2
    k_s, k_dy = ADJ.get(num, (1.0, 0))
    scale = capw / CAP_W / k_s
    ph, pw = int(h / scale) + 1, int(w / scale) + 1
    patch = np.zeros((ph, pw, 4), np.uint8)
    hole = np.zeros((ph, pw), bool)
    for yy in range(ph):
        for xx in range(pw):
            ya, yb = int(y0 + yy * scale), int(y0 + (yy + 1) * scale)
            xa, xb = int(x0 + xx * scale), int(x0 + (xx + 1) * scale)
            mm = m[ya:yb, xa:xb]
            if mm.size == 0 or mm.mean() < .45:
                continue
            hole[yy, xx] = filled[ya:yb, xa:xb].mean() > .5
            v = np.minimum(L[ya:yb, xa:xb][mm] / 3, 245)
            g = np.percentile(v, 35) if mm.mean() < .8 else np.median(v)
            patch[yy, xx] = (g, g, g, 255)
    patch = patch[:, ::-1]
    hole = hole[:, ::-1]
    ox = round(HEAD_CX - (pw - 1 - (cx - x0) / scale))
    oy = round(HEAD_TOP - (top - y0) / scale) + k_dy
    canvas = np.zeros((128, 128, 4), np.uint8)
    holeC = np.zeros((128, 128), bool)
    for yy in range(ph):
        for xx in range(pw):
            Y, X = oy + yy, ox + xx
            if 0 <= Y < 128 and 0 <= X < 128 and patch[yy, xx, 3]:
                canvas[Y, X] = patch[yy, xx]
                holeC[Y, X] = hole[yy, xx]
    # 耳（頭の左＝後ろ側、x≦45・y57〜69）の上の髪は消す：今までの髪型と同じく耳を見せる（髪の筋が耳を横切らないように）
    EARS = [int(v) for v in __import__('os').environ.get('EARS', '').split(',') if v]  # 耳を出す髪型（短い髪）
    EARFILL = [int(v) for v in __import__('os').environ.get('EARFILL', '').split(',') if v]  # 耳を髪でうめる髪型（ふつうはシートのまま）
    ear = (np.array(Image.open('rbx/assets/av/head_0.png'))[..., 3] > 0)
    ear[:57] = False
    ear[70:] = False
    ear[:, 46:] = False
    ear_zone = ndimage.binary_dilation(ear, iterations=3)
    # シートで耳の形にあいている所（髪の中の背景のすき間で、耳の位置にかかるもの）は埋めずに切り抜く
    hl, hn = ndimage.label(holeC)
    for i in range(1, hn + 1):
        hm = hl == i
        if (hm & ear_zone).sum() >= 3:
            canvas[hm] = 0
            print(num, 'ear pocket', int(hm.sum()))
    if num in EARS:
        canvas[ear] = 0
    elif num in EARFILL:
        # 耳を出さない髪型：耳の上を、となりの髪の色でうめて髪でかくす（筋が耳を横切って見えないように）
        al0 = (canvas[..., 3] > 0) & ~ear & (canvas[..., 0] >= 70)  # 線（暗い色）はうつさない
        if al0.any():
            _, (iy, ix) = ndimage.distance_transform_edt(~al0, return_indices=True)
            canvas[ear] = canvas[iy[ear], ix[ear]]
            canvas[ear, 3] = 255
            al1 = canvas[..., 3] > 0
            edge = ear & ~ndimage.binary_erosion(al1, border_value=0)
            canvas[edge, :3] = 50
    # 消したあとに残った小さな切れはしは捨てる
    al = canvas[..., 3] > 0
    cl, cn = ndimage.label(al, structure=np.ones((3, 3), int))
    for i in range(1, cn + 1):
        if (cl == i).sum() < 12:
            canvas[cl == i] = 0
    # 首の後ろの髪（体の前に重なって見える）を消す：CUT="番号:y0,y1,x0,x1/..."
    for c in __import__('os').environ.get('CUT', '').split('/'):
        if c.startswith(f'{num}:'):
            a0, a1, b0, b1 = map(int, c.split(':')[1].split(','))
            canvas[a0:a1, b0:b1] = 0
    Image.fromarray(canvas).save(f'{out}/hair_{num:02d}.png')
    print(num, 'scale', round(scale, 2), 'capw', capw)
