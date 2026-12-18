"""着ぐるみのフード（assets/raw/outfit_kigurumi.jpg：5体×1段・マゼンタ背景）を、素体の頭をすっぽり覆う頭のレイヤーにする。
顔の穴（肌の色）は透明にして、下の素体の顔（目・口）が見えるようにする。体は make_outfits2.py の body で別に切る。
使い方: python3 -I tools/make_hood.py シート 出力フォルダ 肌の色を取るシート 名前×5
"""
import sys, os
import numpy as np
from PIL import Image
from scipy import ndimage

src, out, skinsrc = sys.argv[1], sys.argv[2].rstrip('/'), sys.argv[3]
names = sys.argv[4:]
im = np.array(Image.open(src).convert('RGB')).astype(int)
H, W, _ = im.shape
R_, G_, B_ = im[..., 0], im[..., 1], im[..., 2]
fg = ndimage.binary_opening(~((G_ < .5 * np.minimum(R_, B_)) & (np.minimum(R_, B_) > 60)), iterations=1)
# 肌の色（マネキンの頭が見えているシートの上の方）
sim = np.array(Image.open(skinsrc).convert('RGB')).astype(int)
sR, sG, sB = sim[..., 0], sim[..., 1], sim[..., 2]
sfg = ~((sG < .5 * np.minimum(sR, sB)) & (np.minimum(sR, sB) > 60))
top = np.where(sfg)[0].min()
hb = sfg.copy()
hb[top + int((sim.shape[0] - top) * 0.22):] = False
hp = sim[hb]
hp = hp[hp.sum(1) > 450]
keys, cnt = np.unique(hp // 6, axis=0, return_counts=True)
PAL = keys[cnt > max(30, cnt.max() * 0.01)] * 6 + 3


def is_skin(rgb):
    return np.abs(rgb[..., None, :] - PAL[None, None, :, :]).sum(-1).min(-1) < 26


# 素体の頭（耳込みの肌）
base = np.array(Image.open('assets/pixel/base_full.png'))
ba = base[..., 3] > 0
r, g, b = [base[..., i].astype(int) for i in range(3)]
bsk = (r > 185) & (g > .68 * r) & (g < .93 * r) & (b > .55 * r) & (b < .86 * r) & (r - b > 30) & ba
bsk[76:] = False
hy, hx = np.where(bsk)
BHX0, BHX1, BHY0, BHY1 = hx.min(), hx.max() + 1, hy.min(), hy.max() + 1
BCX, BCY = (BHX0 + BHX1) / 2, (BHY0 + BHY1) / 2
EXT = int(os.environ.get('EXT', '8'))  # あごの下に何px（128px基準）のばすか
os.makedirs(out, exist_ok=True)
n = len(names)
for k, name in enumerate(names):
    x0, x1 = int(W * k / n), int(W * (k + 1) / n)
    m = np.zeros_like(fg)
    m[:, x0:x1] = fg[:, x0:x1]
    lab, nn = ndimage.label(m)
    sz = ndimage.sum(m, lab, range(1, nn + 1))
    m = lab == (np.argmax(sz) + 1)
    ys, xs = np.where(m)
    # 顔の穴：体の上半分の、いちばん大きな肌の塊
    sk = is_skin(im) & m
    sk[(ys.min() + ys.max()) // 2:] = False
    hl, hn = ndimage.label(sk)
    hs = ndimage.sum(sk, hl, range(1, hn + 1))
    hole = hl == (np.argmax(hs) + 1)
    hy_, hx_ = np.where(hole)
    hcx, hcy = (hx_.min() + hx_.max() + 1) / 2, (hy_.min() + hy_.max() + 1) / 2
    holeW = hx_.max() + 1 - hx_.min()
    # 顔の穴の幅を、素体の頭の幅の 78% に合わせる（フードが頭をすっぽり覆う）
    sc = holeW / ((BHX1 - BHX0) * 0.78)
    # SCALES="kbear:4.55,..."：体（make_outfits2.py の SCALE）と同じ縮小率にして、元の絵の頭と体のつり合いのままにする
    for kv in os.environ.get('SCALES', '').split(','):
        if kv.startswith(name + ':'):
            sc = float(kv.split(':')[1])
    chin = hy_.max() + int(EXT * sc)  # 穴の下＋首から肩まで（下は着ぐるみの体の形で切る）
    canvas = np.zeros((128, 128, 4), np.uint8)
    for y in range(128):
        for x in range(128):
            sx0 = hcx + (BCX - x - 1) * sc  # 右向きにそろえる（左右反転）
            sy0 = hcy + (y - BCY) * sc
            xa, xb, ya, yb = int(sx0), int(sx0 + sc), int(sy0), int(sy0 + sc)
            if xa < 0 or ya < 0 or xb > W or yb > H or ya > chin:
                continue
            mm = m[ya:yb, xa:xb]
            if mm.mean() < .5:
                continue
            blk = im[ya:yb, xa:xb][mm]
            q = (blk // 24) * 24 + 12
            kk, cc = np.unique(q, axis=0, return_counts=True)
            mode = kk[cc.argmax()]
            canvas[y, x, :3] = blk[np.abs(q - mode).sum(1) == 0].mean(0)
            canvas[y, x, 3] = 255
    a = canvas[..., 3] > 0
    # 顔の穴は透明に（穴に入る肌だけ。フードの外の肌っぽい色は残す）
    sk2 = is_skin(canvas[..., :3].astype(int)) & a
    lab2, n2 = ndimage.label(sk2)
    hole2 = np.zeros_like(a)
    if n2:
        cl = lab2[int(BCY), int(BCX)]
        if cl:
            hole2 = lab2 == cl
    # 穴のふちのギザギザをならす（穴を閉じて丸め、ふちに残った肌っぽい中間色も穴にする）
    hole2 = ndimage.binary_fill_holes(ndimage.binary_opening(ndimage.binary_closing(hole2, iterations=2), iterations=1))
    rgb = canvas[..., :3].astype(int)
    lum = rgb.sum(-1)
    for _ in range(2):
        ring = ndimage.binary_dilation(hole2) & ~hole2 & a
        near = np.abs(rgb[..., None, :] - PAL[None, None, :, :]).sum(-1).min(-1) < 70
        hole2 |= ring & near
    hole2 = ndimage.binary_opening(ndimage.binary_closing(hole2, iterations=1), iterations=1)
    # 穴は素体の顔（頭の形）の内側だけ。はみ出した所（あごの下など）はとなりのフードの色でうめる＝二重あごに見えない
    headA = np.array(Image.open('rbx/assets/av/head_0.png'))[..., 3] > 0
    out_ = hole2 & ~headA
    keep = a & ~hole2
    if out_.any() and keep.any():
        _, (iy, ix) = ndimage.distance_transform_edt(~keep, return_indices=True)
        canvas[out_] = canvas[iy[out_], ix[out_]]
    hole2 &= headA
    canvas[hole2] = 0
    a = canvas[..., 3] > 0
    # 穴のふちに1pxの濃い線（ほかの線と同じ、元の色を暗くした色）
    # 顔のふちには素体の線があるので、線は顔の内側に接する所（おでこ側）だけ
    edge = ndimage.binary_dilation(hole2 & ndimage.binary_erosion(headA, iterations=2)) & a
    canvas[edge, :3] = (canvas[edge, :3].astype(int) * 0.45).astype(np.uint8)
    # 首から下は、着ぐるみの体（立ち姿）の形の内側だけ残す＝フードが体につながって首が切れて見えない
    bp = os.environ.get('BODY', 'rbx/assets/av/body_0_{n}.png').format(n=name)
    if os.path.exists(bp):
        ba2 = ndimage.binary_erosion(np.array(Image.open(bp))[..., 3] > 0, iterations=1)
        cut = np.zeros_like(ba2)
        cut[BHY1 - 2:] = True
        canvas[cut & ~ba2] = 0
    # あごの下（素体のあごの線のすぐ下〜CHINpx）は線のないフードの布でおおう：フードの線・体のえりの線が
    # あごの線とならんで二重あごに見えないように
    if os.path.exists(bp):
        bodyA = np.array(Image.open(bp))[..., 3] > 0
        al = canvas[..., 3] > 0
        rgb = canvas[..., :3].astype(int)
        cloth = al & (rgb.sum(-1) >= 250) & ~ndimage.binary_dilation(headA)
        reg = np.zeros_like(al)
        CH = int(os.environ.get('CHIN', '5'))
        for x in range(128):
            col = np.where(headA[:, x])[0]
            if len(col) and col.max() >= BHY1 - 6:
                y0 = col.max() + 1
                reg[y0:y0 + CH, x] = True
        reg &= (al | bodyA)
        if cloth.any() and reg.any():
            _, (iy, ix) = ndimage.distance_transform_edt(~cloth, return_indices=True)
            canvas[reg] = canvas[iy[reg], ix[reg]]
            canvas[reg, 3] = 255
    # 外側のふちも1pxの濃い線に（JPEGのマゼンタのにじみでざらざらしないように）。体と重なる首から下は線なし
    a = canvas[..., 3] > 0
    oe = a & ~ndimage.binary_erosion(a, border_value=0)
    oe[BHY1 - 2:] = False
    oe &= (canvas[..., :3].astype(int).sum(-1) > 150)
    canvas[oe, :3] = (canvas[oe, :3].astype(int) * 0.45).astype(np.uint8)
    Image.fromarray(canvas).save(f'{out}/{name}.png')
    print(name, 'scale', round(sc, 2))
