"""服・帽子・マントのシート（素体と同じポーズのマネキン7体：上段＝服4種、下段＝帽子2種とマント）を、
素体（assets/pixel/base_full.png）にぴったり重なる服レイヤーに変換するスクリプト。

使い方: python3 -I tools/make_outfits.py assets/raw/outfit_sheet.jpg assets/pixel/outfit
- マゼンタ背景を抜き、7体を見つける（上段→下段、左→右の順）
- 大きさ：素体と同じ高さ（頭のてっぺん〜足裏 84px）になる縮小率（帽子で頭が隠れる体があるので、頭の見える体の中央値を全員に使う）
- 位置：足裏を素体の足裏に、頭（耳込みの肌の範囲）の中心を素体の頭の中心に合わせ、右向きにそろえるため左右反転
- 肌の色の画素（と、下段では下着の画素）を消して、服だけを残す。服に接する輪郭線は残す
- 出力は 128×128（素体と同じ、96px基準の座標を (12,28) ずらした位置）
"""
import sys, os
import numpy as np
from PIL import Image
from scipy import ndimage

src, out = sys.argv[1], sys.argv[2].rstrip('/')
os.makedirs(out, exist_ok=True)
NAMES = ['apprentice', 'knight', 'wizard', 'hoodie', 'feather', 'crown', 'hero']
im = np.array(Image.open(src).convert('RGB')).astype(int)
H, W, _ = im.shape
bgc = np.median(im[:10, :10].reshape(-1, 3), 0)
R_, G_, B_ = im[..., 0], im[..., 1], im[..., 2]
magenta = (G_ < .45 * np.minimum(R_, B_)) & (np.abs(R_ - B_) < .3 * np.maximum(R_, B_)) & (np.minimum(R_, B_) > 60)
fg = (np.abs(im - bgc).sum(2) > 90) & ~magenta
lab, n = ndimage.label(ndimage.binary_closing(fg, iterations=2))
sz = ndimage.sum(fg, lab, range(1, n + 1))
big = sorted(np.argsort(-sz)[:7] + 1, key=lambda i: ndimage.find_objects((lab == i).astype(int))[0][1].start)
sls = {i: ndimage.find_objects((lab == i).astype(int))[0] for i in big}
rows = sorted(big, key=lambda i: (sls[i][0].stop > H * .6, sls[i][1].start))  # 上段→下段、左→右


def skin_of(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    return (r > 185) & (g > .68 * r) & (g < .93 * r) & (b > .55 * r) & (b < .86 * r) & (r - b > 30)


# 素体の頭（耳込みの肌）の中心と、足裏
base = np.array(Image.open('assets/pixel/base_full.png'))
ba = base[..., 3] > 0
bys, bxs = np.where(ba)
BASE_FOOT = bys.max() + 1  # 足裏（最下段の下端）
bh = skin_of(base[..., :3].astype(int)) & ba
bh[76:] = False
_, bhx = np.where(bh)
BASE_HCX = (bhx.min() + bhx.max() + 1) / 2
BASE_H = BASE_FOOT - bys.min()
HEAD_BOTTOM = np.where(bh)[0].max()  # 素体のあごの下端（128キャンバスのy）

info = []
for i in rows:
    sl = sls[i]
    m = lab == i
    sk = skin_of(im) & m
    # 頭＝体の上半分にある、いちばん大きい肌の塊
    up = sk.copy()
    up[(sl[0].start + sl[0].stop) // 2:] = False
    hl, hn = ndimage.label(up)
    hs = ndimage.sum(up, hl, range(1, hn + 1))
    head = hl == (np.argmax(hs) + 1)
    hy, hx = np.where(head)
    info.append(dict(i=i, m=m, top=hy.min(), hcx=(hx.min() + hx.max() + 1) / 2, foot=sl[0].stop))
# 縮小率：頭のてっぺんが見える体（帽子・王冠以外）の、てっぺん〜足裏の高さから
sc = np.median([(d['foot'] - d['top']) / (BASE_H - 2) for k, d in enumerate(info) if NAMES[k] not in ('feather', 'crown')])
print('scale', round(sc, 3))

for name, d in zip(NAMES, info):
    canvas = np.zeros((128, 128, 4), np.uint8)
    for y in range(128):
        for x in range(128):
            # 右向き（左右反転）にした出力 (x,y) → 元の絵の範囲
            sx0 = d['hcx'] + (BASE_HCX - x - 1) * sc
            sy0 = d['foot'] - (BASE_FOOT - y) * sc
            xa, xb, ya, yb = int(sx0), int(sx0 + sc), int(sy0), int(sy0 + sc)
            if xa < 0 or ya < 0 or xb > W or yb > H:
                continue
            mm = d['m'][ya:yb, xa:xb]
            if mm.mean() < .5:
                continue
            blk = im[ya:yb, xa:xb][mm]
            q = (blk // 24) * 24 + 12
            keys, cnt = np.unique(q, axis=0, return_counts=True)
            mode = keys[cnt.argmax()]
            canvas[y, x, :3] = blk[np.abs(q - mode).sum(1) == 0].mean(0)
            canvas[y, x, 3] = 255
    a = canvas[..., 3] > 0
    rgb = canvas[..., :3].astype(int)
    lum = rgb.sum(2)
    body = skin_of(rgb)
    if name in ('feather', 'crown', 'hero'):  # 下段は下着も消す（クリーム色）
        r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
        body |= (r > 190) & (g > 180) & (b > 140) & (r - b < 70) & (np.abs(r - g) < 30)
    sat = rgb.max(2) - rgb.min(2)
    dark = (lum < 200) & (sat < 28)  # 輪郭線（色みのない暗い色）
    if name not in ('feather', 'crown', 'hero'):  # 服は、肌の縁の茶色い線も輪郭線扱い（紺のズボンなど青みのある暗い色は服）
        dark |= (lum < 200) & (rgb[..., 0] > rgb[..., 2])
    cloth = a & ~body & ~dark
    if name == 'hero':  # マントは赤と金だけ（下着の線などを拾わない）
        r, g, b_ = rgb[..., 0], rgb[..., 1], rgb[..., 2]
        cloth &= ((r > 1.5 * g) & (r > 1.5 * b_)) | ((r > 170) & (g > 120) & (b_ < 110))
    # 頭のあたり（耳の縁のにじみ）は、帽子以外では服にしない。帽子は頭のあたりだけ
    if name in ('feather', 'crown'):
        cloth[HEAD_BOTTOM - 4:] = False
        if name == 'crown':  # 王冠は頭のてっぺん近くだけ（頭の輪郭線を拾わない）
            cloth[bys.min() + 8:] = False
    else:
        cloth[:HEAD_BOTTOM - 2] = False
    # 小さすぎる服の粒（肌の縁のにじみ）は捨てる
    cl, cn = ndimage.label(cloth)
    for k in range(1, cn + 1):
        if (cl == k).sum() < 4:
            cloth[cl == k] = False
    keep = cloth | (a & dark & ndimage.binary_dilation(cloth, structure=np.ones((3, 3), bool)))
    if name in ('feather', 'crown'):  # 帽子は、いちばん大きい塊だけ（耳の縁の粒を捨てる）
        keep[HEAD_BOTTOM - 4:] = False
        kl, kn = ndimage.label(keep, structure=np.ones((3, 3), int))
        keep = kl == (np.argmax(ndimage.sum(keep, kl, range(1, kn + 1))) + 1)
    canvas[~keep] = 0
    if name == 'crown':  # 絵では後頭部寄りに載っていたので、頭のてっぺんの中央へ寄せる
        canvas = np.roll(canvas, 6, axis=1)
    Image.fromarray(canvas).save(f'{out}/{name}.png')
    print(name, int(keep.sum()), 'px')
