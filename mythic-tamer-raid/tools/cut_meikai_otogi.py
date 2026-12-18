"""冥界祭・おとぎの国のガチャの絵を切り抜く
キャラ（マゼンタ背景）→ assets/pixel/mon/<id>.png（目玉 128、ほか 112 の正方形。ドット絵なのでふちはくっきり）
奥義（黒背景 4×2）→ assets/fx/fx_sec_<k>_ult.png（正方形のコマを横にならべる。明るさ＝透明度）
技（黒背景 4×2、1マス1つの絵）→ 2つの絵を 4コマずつ ふくらませて fx_sec_<k>_waza.png（8コマ）
使い方: python3 -I tools/cut_meikai_otogi.py → python3 -I tools/fx_embed.py
"""
import numpy as np
from PIL import Image
from scipy import ndimage


def key(path):
    a = np.asarray(Image.open(path).convert('RGB')).astype(np.float32)
    m = np.minimum(a[..., 0], a[..., 2]) - a[..., 1]
    al = np.clip((150 - m) / 100, 0, 1)
    # マゼンタがまざったふちは、マゼンタを引いて色をもどす
    M = np.array([255, 0, 255], np.float32)
    fg = np.zeros_like(a)
    for c in range(3):
        fg[..., c] = np.where(al > 0.01, (a[..., c] - (1 - al) * M[c]) / np.maximum(al, 0.01), 0)
    out = np.dstack([np.clip(fg, 0, 255), np.where(al > 0.45, 255, 0)]).astype(np.uint8)
    return out


def square(px, size):
    im = Image.fromarray(px, 'RGBA')
    im = im.crop(im.getbbox())
    s = max(im.width, im.height)
    can = Image.new('RGBA', (s, s))
    can.alpha_composite(im, ((s - im.width) // 2, s - im.height))  # 足もとをそろえる
    can = can.resize((size, size), Image.LANCZOS)
    a = np.asarray(can).copy()
    a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
    return Image.fromarray(a, 'RGBA')


def single(path, out, size):
    square(key(path), size).save(f'assets/pixel/mon/{out}.png')
    print(out)


def three(path, outs, size):
    px = key(path)
    lab, n = ndimage.label(ndimage.binary_dilation(px[..., 3] > 0, iterations=6))
    sz = ndimage.sum(np.ones(lab.shape), lab, range(1, n + 1))
    big = sorted(range(1, n + 1), key=lambda i: -sz[i - 1])[:3]
    sl = sorted([(ndimage.find_objects((lab == i).astype(int))[0], i) for i in big], key=lambda t: t[0][1].start)
    for (s, i), o in zip(sl, outs):
        p = px.copy()
        p[lab != i] = 0
        square(p[s], size).save(f'assets/pixel/mon/{o}.png')
        print(o)


def glow(path):
    a = np.asarray(Image.open(path).convert('RGB')).astype(np.float32)
    al = np.clip((a.max(axis=2) - 14) / 150, 0, 1)
    rgb = np.clip(a / np.maximum(al[..., None], 0.05), 0, 255)
    px = np.dstack([rgb, al * 255]).astype(np.uint8)
    px[px[..., 3] < 8] = 0
    return px


def cells(path):
    px = glow(path)
    h, w = px.shape[:2]
    cw, ch = w / 4, h / 2
    out = []
    for r in range(2):
        for c in range(4):
            out.append(px[round(r * ch) + 3:round((r + 1) * ch) - 3, round(c * cw) + 3:round((c + 1) * cw) - 3])
    return out


def sqcell(px, s, ground=False):
    im = Image.fromarray(px, 'RGBA')
    can = Image.new('RGBA', (max(im.size), max(im.size)))
    can.alpha_composite(im, ((can.width - im.width) // 2, (can.height - im.height) if ground else (can.height - im.height) // 2))
    return can.resize((s, s), Image.LANCZOS)


def ult(path, k):
    fr = [sqcell(c, 256, True) for c in cells(path)]
    sheet = Image.new('RGBA', (256 * 8, 256))
    for i, f in enumerate(fr):
        sheet.alpha_composite(f, (i * 256, 0))
    sheet.save(f'assets/fx/fx_sec_{k}_ult.png')
    print('ult', k)


def waza(cs, a, b, k):
    # 1つめの絵：小さく出てふくらむ（4コマ）→ 2つめの絵：ふくらんで消える（4コマ）
    fr = []
    for idx, ks, ts in ((a, (0.45, 0.7, 0.9, 1.0), (1, 1, 1, 1)), (b, (0.7, 0.95, 1.1, 1.2), (1, 1, 0.6, 0.25))):
        base = sqcell(cs[idx], 256)
        for kk, tt in zip(ks, ts):
            s = round(256 * kk)
            f = base.resize((s, s), Image.LANCZOS)
            can = Image.new('RGBA', (256, 256))
            if s <= 256:
                can.alpha_composite(f, ((256 - s) // 2, (256 - s) // 2))
            else:
                o = (s - 256) // 2
                can = f.crop((o, o, o + 256, o + 256))
            arr = np.asarray(can).copy()
            arr[..., 3] = (arr[..., 3] * tt).astype(np.uint8)
            fr.append(Image.fromarray(arr, 'RGBA'))
    sheet = Image.new('RGBA', (256 * 8, 256))
    for i, f in enumerate(fr):
        sheet.alpha_composite(f, (i * 256, 0))
    sheet.save(f'assets/fx/fx_sec_{k}_waza.png')
    print('waza', k)


import sys as _s
if not ({'tickets', 'extra', 'pix', 'norm', 'hd'} & set(_s.argv)):
  single('assets/raw/meikai/hades.jpg', 'mk_hades', 128)
  single('assets/raw/meikai/cerberus.jpg', 'mk_cerberus', 128)
  three('assets/raw/meikai/subs.jpg', ['mk_reaper', 'mk_skull', 'mk_charon'], 112)
  single('assets/raw/otogi/alice.jpg', 'og_alice', 128)
  single('assets/raw/otogi/cinderella.jpg', 'og_cinderella', 128)
  three('assets/raw/otogi/subs.jpg', ['og_rabbit', 'og_cheshire', 'og_pumpkin'], 112)
  ult('assets/raw/meikai/fx_hades_ult.jpg', 'hades')
  ult('assets/raw/meikai/fx_cerb_ult.jpg', 'cerb')
  ult('assets/raw/otogi/fx_alice_ult.jpg', 'alice')
  ult('assets/raw/otogi/fx_cind_ult.jpg', 'cind')
  cs = cells('assets/raw/meikai/fx_waza_all.jpg')
  waza(cs, 0, 1, 'hades')   # 鎌の斬撃 → ドクロ
  waza(cs, 2, 3, 'cerb')    # 炎のキバ → 鎖
  waza(cs, 4, 5, 'alice')   # トランプ → ティーカップ
  waza(cs, 6, 7, 'cind')    # ガラスの靴 → 星の杖


# チケット（assets/raw/meikai/tickets.jpg：左＝冥界、右＝おとぎ）→ rbx/assets/icon/ticket_meikai・ticket_otogi（48×48。まわりの小さな光は入れない）
def tickets():
    px = key('assets/raw/meikai/tickets.jpg')
    lab, n = ndimage.label(ndimage.binary_dilation(px[..., 3] > 0, iterations=3))
    sz = ndimage.sum(np.ones(lab.shape), lab, range(1, n + 1))
    big = sorted(range(1, n + 1), key=lambda i: -sz[i - 1])[:2]
    sl = sorted([(ndimage.find_objects((lab == i).astype(int))[0], i) for i in big], key=lambda t: t[0][1].start)
    for (s, i), o in zip(sl, ('ticket_meikai', 'ticket_otogi')):
        p = px.copy()
        p[lab != i] = 0
        im = Image.fromarray(p[s], 'RGBA')
        k = 42 / max(im.size)
        im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
        a = np.asarray(im).copy()
        a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
        can = Image.new('RGBA', (48, 48))
        can.alpha_composite(Image.fromarray(a, 'RGBA'), ((48 - im.width) // 2, (48 - im.height) // 2))
        can.save(f'rbx/assets/icon/{o}.png')
        print(o)


if __name__ == '__main__':
    import sys
    if 'tickets' in sys.argv:
        tickets()


# 背景・空の演出・チェシャ描き直し（python3 -I tools/cut_meikai_otogi.py extra）
def extra():
    for src, dst in (('assets/raw/meikai/bg.png', 'gacha_meikai_bg'), ('assets/raw/otogi/bg.jpg', 'gacha_otogi_bg')):
        im = Image.open(src).convert('RGB')
        im.resize((1024, round(im.height * 1024 / im.width)), Image.LANCZOS).save(f'assets/class/{dst}.png')
        print(dst)
    # 空：上＝赤い月（光のふちごと）、中＝コウモリ3匹、下＝かぼちゃの馬車（左の1台）
    px = key('assets/raw/meikai/sky.jpg')
    a = np.asarray(Image.open('assets/raw/meikai/sky.jpg').convert('RGB')).astype(np.float32)
    H = px.shape[0]
    # 月：半透明のふちを残す
    m = np.minimum(a[..., 0], a[..., 2]) - a[..., 1]
    top = slice(0, int(H * 0.37))
    al = np.clip((200 - m[top]) / 160, 0, 1)
    M = np.array([255, 0, 255], np.float32)
    fg = np.stack([np.clip((a[top][..., c] - (1 - al) * M[c]) / np.maximum(al, 0.05), 0, 255) for c in range(3)], -1)
    moon = np.dstack([fg, al * 255]).astype(np.uint8)
    moon[al < 0.04] = 0
    im = Image.fromarray(moon, 'RGBA')
    im = im.crop(im.getbbox())
    s = max(im.size)
    can = Image.new('RGBA', (s, s))
    can.alpha_composite(im, ((s - im.width) // 2, (s - im.height) // 2))
    can.resize((200, 200), Image.LANCZOS).save('rbx/assets/fx/gsky_bmoon.png')
    print('bmoon')
    def comps(rows, n, dil):
        p = px.copy()
        p[:rows.start] = 0
        p[rows.stop:] = 0
        lab, k = ndimage.label(ndimage.binary_dilation(p[..., 3] > 0, iterations=dil))
        sz = ndimage.sum(np.ones(lab.shape), lab, range(1, k + 1))
        big = sorted(range(1, k + 1), key=lambda i: -sz[i - 1])[:n]
        out = []
        for i in sorted(big, key=lambda i: ndimage.find_objects((lab == i).astype(int))[0][1].start):
            q = p.copy()
            q[lab != i] = 0
            sl = ndimage.find_objects((lab == i).astype(int))[0]
            out.append(Image.fromarray(q[sl], 'RGBA'))
        return out
    for j, im in enumerate(comps(slice(int(H * 0.37), int(H * 0.66)), 3, 4), 1):
        s = max(im.size)
        can = Image.new('RGBA', (s, s))
        can.alpha_composite(im, ((s - im.width) // 2, (s - im.height) // 2))
        can.resize((96, 96), Image.LANCZOS).save(f'rbx/assets/fx/gsky_bat{j}.png')
        print('bat', j)
    # 馬車：キラキラのしっぽは別にするので、車体だけ（右のキラキラは小さい点なので dil を小さく）
    im = comps(slice(int(H * 0.66), H), 2, 2)[0]
    im = im.resize((260, round(im.height * 260 / im.width)), Image.LANCZOS)
    arr = np.asarray(im).copy()
    arr[..., 3] = np.where(arr[..., 3] > 110, 255, 0)
    Image.fromarray(arr, 'RGBA').save('rbx/assets/fx/gsky_pump1.png')
    print('pump', im.size)
    single('assets/raw/otogi/cheshire2.jpg', 'og_cheshire', 112)


if 'extra' in _s.argv:
    extra()


# ドット感を強める（96マスに縮めて色数をへらし、ふちを濃く → 128 に拡大）。描き直したアリス・ケルベロス
# python3 -I tools/cut_meikai_otogi.py pix
from PIL import ImageEnhance
def pix(path, grid=80, out=128, ncol=48, pink=False, sat=1.25):
    px = key(path)
    if pink:
        a = px[..., :3].astype(int)
        pk = (a[..., 2] > a[..., 1] + 20) & (a[..., 0] > 170) & (px[..., 3] > 0)
        px[pk, :3] = [255, 214, 120]  # 時計の魔法陣（マゼンタがにじんだピンク）を金に
    lab, n = ndimage.label(ndimage.binary_dilation(px[..., 3] > 0, iterations=3))
    sz = ndimage.sum(np.ones(lab.shape), lab, range(1, n + 1))
    px[~np.isin(lab, [i + 1 for i in range(n) if sz[i] > 3000])] = 0
    im = Image.fromarray(px, 'RGBA'); im = im.crop(im.getbbox())
    s = max(im.size); can = Image.new('RGBA', (s, s)); can.alpha_composite(im, ((s - im.width) // 2, s - im.height))
    sm = can.resize((grid, grid), Image.LANCZOS)
    a = np.asarray(sm).copy(); al = a[..., 3] > 128
    al = ndimage.binary_opening(al, iterations=1) | (ndimage.binary_erosion(al) )
    lab, n = ndimage.label(al)
    sz = ndimage.sum(np.ones(lab.shape), lab, range(1, n + 1))
    al = np.isin(lab, [i + 1 for i in range(n) if sz[i] >= 6])
    rgb = Image.fromarray(a[..., :3])
    rgb = ImageEnhance.Color(rgb).enhance(sat); rgb = ImageEnhance.Contrast(rgb).enhance(1.1)
    rgb = rgb.quantize(ncol, method=Image.MEDIANCUT, dither=Image.NONE).convert('RGB')
    a = np.dstack([np.asarray(rgb), np.where(al, 255, 0)]).astype(np.uint8)
    edge = al & ~ndimage.binary_erosion(al)
    a[edge, :3] = (a[edge, :3] * 0.4).astype(np.uint8)
    a[~al] = 0
    return Image.fromarray(a, 'RGBA').resize((out, out), Image.NEAREST)


if 'pix' in _s.argv:
    pix('assets/raw/otogi/alice2.jpg', grid=128, ncol=96, pink=True, sat=1.1).save('assets/pixel/mon/og_alice.png')
    pix('assets/raw/meikai/cerberus2.jpg', grid=128, ncol=96, sat=1.05).save('assets/pixel/mon/mk_cerberus.png')
    pix('assets/raw/meikai/hades2.jpg', grid=128, ncol=96, sat=1.05).save('assets/pixel/mon/mk_hades.png')
    print('pix ok')


# 大きさとドットの細かさを神竜祭・ミッドナイトにそろえる（中身の長い辺：目玉 104、ほか 92。128 の枠に足もとをそろえて置く）
# python3 -I tools/cut_meikai_otogi.py norm
def content(path, pink=False, idx=None, holes=0):
    px = key(path)
    if holes:
        # 胸の宝石などマゼンタに近い色が背景として抜けた小さな穴：まわりに囲まれた穴は、元の色を紫にして埋めもどす
        al = px[..., 3] > 0
        hole = ndimage.binary_fill_holes(al) & ~al
        lab, n = ndimage.label(hole)
        sz = ndimage.sum(np.ones(lab.shape), lab, range(1, n + 1))
        small = np.isin(lab, [i + 1 for i in range(n) if sz[i] <= holes])
        src = np.asarray(Image.open(path).convert('RGB')).astype(np.float32)
        col = np.dstack([src[..., 0] * 0.72, src[..., 1] * 0.3 + 18, src[..., 2] * 0.88])
        px[small, :3] = np.clip(col[small], 0, 255).astype(np.uint8)
        px[small, 3] = 255
    if pink:
        a = px[..., :3].astype(int)
        pk = (a[..., 2] > a[..., 1] + 20) & (a[..., 0] > 170) & (px[..., 3] > 0)
        px[pk, :3] = [255, 214, 120]
    lab, n = ndimage.label(ndimage.binary_dilation(px[..., 3] > 0, iterations=4))
    sz = ndimage.sum(np.ones(lab.shape), lab, range(1, n + 1))
    if idx is not None:  # 3体の絵から i 番目（左から）
        big = sorted(range(1, n + 1), key=lambda i: -sz[i - 1])[:3]
        big = sorted(big, key=lambda i: ndimage.find_objects((lab == i).astype(int))[0][1].start)
        px[lab != big[idx]] = 0
    else:
        px[~np.isin(lab, [i + 1 for i in range(n) if sz[i] > 3000])] = 0
    im = Image.fromarray(px, 'RGBA')
    return im.crop(im.getbbox())
def make(im, canvas=128, cmax=100, step=2, ncol=48):
    # 中身の長い辺を cmax に。step 倍のドット（cmax/step のマスで描いて拡大）
    w, h = im.size; k = (cmax / step) / max(w, h)
    sm = im.resize((max(1, round(w * k)), max(1, round(h * k))), Image.LANCZOS)
    a = np.asarray(sm).copy(); al = a[..., 3] > 110
    lab, n = ndimage.label(al); sz = ndimage.sum(np.ones(lab.shape), lab, range(1, n + 1))
    al = np.isin(lab, [i + 1 for i in range(n) if sz[i] >= 3])
    rgb = Image.fromarray(a[..., :3]).quantize(ncol, method=Image.MEDIANCUT, dither=Image.NONE).convert('RGB')
    a = np.dstack([np.asarray(rgb), np.where(al, 255, 0)]).astype(np.uint8); a[~al] = 0
    edge = al & ~ndimage.binary_erosion(al)
    a[edge, :3] = (a[edge, :3] * 0.45).astype(np.uint8)
    sp = Image.fromarray(a, 'RGBA'); sp = sp.resize((sp.width * step, sp.height * step), Image.NEAREST)
    can = Image.new('RGBA', (canvas, canvas)); can.alpha_composite(sp, ((canvas - sp.width) // 2, canvas - sp.height))
    return can


if 'norm' in _s.argv:
    for path, out, cm, kw in (
        ('assets/raw/otogi/alice2.jpg', 'og_alice', 104, {'pink': True}),
        ('assets/raw/otogi/cinderella.jpg', 'og_cinderella', 86, {}),
        ('assets/raw/meikai/hades2.jpg', 'mk_hades', 104, {'holes': 6000}),
        ('assets/raw/meikai/cerberus2.jpg', 'mk_cerberus', 112, {}),
        ('assets/raw/otogi/cheshire2.jpg', 'og_cheshire', 92, {}),
        ('assets/raw/otogi/subs.jpg', 'og_rabbit', 92, {'idx': 0}),
        ('assets/raw/otogi/subs.jpg', 'og_pumpkin', 96, {'idx': 2}),
        ('assets/raw/meikai/subs.jpg', 'mk_reaper', 92, {'idx': 0}),
        ('assets/raw/meikai/subs.jpg', 'mk_skull', 92, {'idx': 1}),
        ('assets/raw/meikai/subs.jpg', 'mk_charon', 96, {'idx': 2}),
    ):
        make(content(path, **kw), cmax=cm, step=1).save(f'assets/pixel/mon/{out}.png')
        print('norm', out)


# 大きく出すとき用（ガチャの目玉の絵など）：256 の枠で同じ作り方（MonHD）
# python3 -I tools/cut_meikai_otogi.py hd
if 'hd' in _s.argv:
    for path, out, cm, kw in (
        ('assets/raw/otogi/alice2.jpg', 'og_alice', 208, {'pink': True}),
        ('assets/raw/otogi/cinderella.jpg', 'og_cinderella', 208, {}),
        ('assets/raw/meikai/hades2.jpg', 'mk_hades', 208, {'holes': 6000}),
        ('assets/raw/meikai/cerberus2.jpg', 'mk_cerberus', 224, {}),
        ('assets/raw/otogi/cheshire2.jpg', 'og_cheshire', 184, {}),
        ('assets/raw/otogi/subs.jpg', 'og_rabbit', 184, {'idx': 0}),
        ('assets/raw/otogi/subs.jpg', 'og_pumpkin', 192, {'idx': 2}),
        ('assets/raw/meikai/subs.jpg', 'mk_reaper', 184, {'idx': 0}),
        ('assets/raw/meikai/subs.jpg', 'mk_skull', 184, {'idx': 1}),
        ('assets/raw/meikai/subs.jpg', 'mk_charon', 192, {'idx': 2}),
        ('assets/raw/mon_sr_volkaiser.jpg', 'sr_volkaiser', 212, {}),
    ):
        make(content(path, **kw), canvas=256, cmax=cm, step=1, ncol=64).save(f'assets/pixel/monhd/{out}.png')
        print('hd', out)
