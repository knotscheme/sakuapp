"""服・帽子・背中の小物のシート（素体と同じポーズのマネキン8体：2段×4体）を、
素体（assets/pixel/base_full.png）にぴったり重なるレイヤーに変換するスクリプト（H-2・H-3 用）。

使い方: python3 -I tools/make_outfits2.py シート画像 出力フォルダ 名前:種類 ×8
  種類 = body（服）／hat（頭の上）／back（背中：マント・羽・しっぽ。体の後ろに描く）
例: python3 -I tools/make_outfits2.py assets/raw/outfit_sheet2.jpg assets/pixel/outfit fighter:body sailor:body ...

make_outfits.py（H-1用）との違い：
- 黒い帽子・暗い灰色の角や羽・忍者服など「暗くて色みのない服」があるので、暗い色をまとめて輪郭線扱いにはしない。
  代わりに、素体の輪郭線の位置（±1px）にある暗い画素だけを「マネキンの線」として消す
- 体の判定は、絵を4列×2段のマスに分けて、マスの中の前景をその体のものにする（羽やしっぽの先が離れていても拾える）
"""
import sys, os
import numpy as np
from PIL import Image
from scipy import ndimage

SHIFT_UP = {'horns': 4}
BACK_ONLY = {'fox'}
src, out = sys.argv[1], sys.argv[2].rstrip('/')
items = [a.split(':') for a in sys.argv[3:]]
COLS, ROWS = map(int, os.environ.get('GRID', '4x2').split('x'))  # GRID=5x1 なら5体×1段のシート
assert len(items) == COLS * ROWS, f'names x{COLS * ROWS}'
os.makedirs(out, exist_ok=True)
im = np.array(Image.open(src).convert('RGB')).astype(int)
H, W, _ = im.shape
R_, G_, B_ = im[..., 0], im[..., 1], im[..., 2]
magenta = (G_ < .5 * np.minimum(R_, B_)) & (np.minimum(R_, B_) > 60)
fg = ndimage.binary_opening(~magenta, iterations=1)


def skin_of(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    return (r > 185) & (g > .68 * r) & (g < .93 * r) & (b > .55 * r) & (b < .86 * r) & (r - b > 30)


# SKINTIGHT=1：肌＝マネキンの頭（シートの上の方の明るい画素）にある色だけ（ベージュ・ピンクの服を肌とまちがえないように）
SKINPAL = None
if os.environ.get('SKINTIGHT'):
    # SKINFROM=別のシート：着ぐるみは頭がフードなので、マネキンの頭が見えているシートから肌の色を取る
    sim = np.array(Image.open(os.environ.get('SKINFROM', src)).convert('RGB')).astype(int)
    sR, sG, sB = sim[..., 0], sim[..., 1], sim[..., 2]
    sfg = ~((sG < .5 * np.minimum(sR, sB)) & (np.minimum(sR, sB) > 60))
    ys_, xs_ = np.where(sfg)
    top = ys_.min()
    hb = sfg.copy()
    hb[top + int((sim.shape[0] - top) * 0.22):] = False  # 頭の上の方
    hp = sim[hb]
    hp = hp[hp.sum(1) > 450]
    q = hp // 6
    keys, cnt = np.unique(q, axis=0, return_counts=True)
    SKINPAL = keys[cnt > max(30, cnt.max() * 0.01)] * 6 + 3
    print('skin colors', len(SKINPAL))
    _skin_loose = skin_of

    def skin_of(rgb):
        d = np.abs(rgb[..., None, :] - SKINPAL[None, None, :, :]).sum(-1).min(-1)
        return (d < 22) & _skin_loose(rgb)


def under_of(rgb):  # マネキンの下着（クリーム色）
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    return (r > 190) & (g > 180) & (b > 140) & (r - b < 70) & (r - b > 8) & (np.abs(r - g) < 30)


base = np.array(Image.open('assets/pixel/base_full.png'))
ba = base[..., 3] > 0
bys, bxs = np.where(ba)
BASE_FOOT = bys.max() + 1
bh = skin_of(base[..., :3].astype(int)) & ba
bh[76:] = False
_, bhx = np.where(bh)
BASE_HCX = (bhx.min() + bhx.max() + 1) / 2
BASE_H = BASE_FOOT - bys.min()
HEAD_BOTTOM = np.where(bh)[0].max()
bl = ba & (base[..., :3].astype(int).sum(2) < 250)  # 素体の輪郭線
BOUT = ndimage.binary_dilation(bl, structure=np.ones((3, 3), bool))

# 4列×2段のマス：体の中心の列・段で区切る
colprof = fg.mean(0)
rowprof = fg.mean(1)
info = []
for k in range(COLS * ROWS):
    r_, c_ = divmod(k, COLS)
    x0, x1 = int(W * c_ / COLS), int(W * (c_ + 1) / COLS)
    y0, y1 = int(H * r_ / ROWS), int(H * (r_ + 1) / ROWS)
    m = np.zeros_like(fg)
    m[y0:y1, x0:x1] = fg[y0:y1, x0:x1]
    # マスの中のいちばん大きな塊＝体。体に近い（離れて12px以内の）塊もその体のもの
    lab, n = ndimage.label(m)
    sz = ndimage.sum(m, lab, range(1, n + 1))
    main = lab == (np.argmax(sz) + 1)
    near = ndimage.binary_dilation(main, iterations=12)
    keep_ids = set(np.unique(lab[near & m])) - {0}
    m = np.isin(lab, list(keep_ids))
    sk = skin_of(im) & m
    ys, xs = np.where(main)
    up = sk.copy()
    up[(ys.min() + ys.max()) // 2:] = False
    hl, hn = ndimage.label(up)
    hs = ndimage.sum(up, hl, range(1, hn + 1))
    head = hl == (np.argmax(hs) + 1)
    hy, hx = np.where(head)
    # 足裏：体の塊の、体の中心付近の列での最下端（しっぽ等が下に垂れても足を拾う）
    cx = (hx.min() + hx.max()) // 2
    band = main[:, max(0, cx - 60):cx + 60]
    foot = np.where(band.any(1))[0].max() + 1
    info.append(dict(m=m, top=hy.min(), hcx=(hx.min() + hx.max() + 1) / 2, foot=foot))
sc = np.median([(d['foot'] - d['top']) / (BASE_H - 2) for d, (nm, kd) in zip(info, items) if kd != 'hat'])
if os.environ.get('SCALE'):  # 着ぐるみ：フードで頭のてっぺんが見えないので、同じ大きさのシートの縮小率を使う
    sc = float(os.environ['SCALE'])
print('scale', round(sc, 3))

# MAG="angel:1.5,bat:1.5"：背中の小物を、肩のあたり（体の中心・高さ MAGY）を中心に大きく描く（元の絵から細かく描き直す）
MAG = {k: float(v) for k, v in (t.split(':') for t in os.environ.get('MAG', '').split(',') if t)}
MAGY = float(os.environ.get('MAGY', '80'))
for (name, kind), d in zip(items, info):
    canvas = np.zeros((128, 128, 4), np.uint8)
    mg = MAG.get(name, 1.0)
    sci = sc / mg
    for y in range(128):
        for x in range(128):
            xv, yv = BASE_HCX + (x - BASE_HCX) / mg, MAGY + (y - MAGY) / mg
            sx0 = d['hcx'] + (BASE_HCX - xv - 1 / mg) * sc
            sy0 = d['foot'] - (BASE_FOOT - yv) * sc
            xa, xb, ya, yb = int(sx0), int(sx0 + sci), int(sy0), int(sy0 + sci)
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
    sat = rgb.max(2) - rgb.min(2)
    body = skin_of(rgb) | under_of(rgb)
    if kind == 'body':  # 服の下に下着は見えないので、服のクリーム色（巫女の白など）は消さない
        body = skin_of(rgb)
    dark = (lum < 170) & (sat < 40)
    if kind == 'body' and os.environ.get('FULL'):
        # FULL=1：絵の体を首から下まるごと使う（素体の腕・脚は描かない。絵の腕の太さ・位置が素体とちがう服用）
        # 服＝<名前>.png、肌＝<名前>_skin.png（ゲームで肌の色に染める）。足もとの数行は靴なので肌にしない
        al = a.copy()
        al[:HEAD_BOTTOM - 2] = False
        ll, ln = ndimage.label(al, structure=np.ones((3, 3), int))
        if ln:
            szs = ndimage.sum(al, ll, range(1, ln + 1))
            al = np.isin(ll, [i + 1 for i, s_ in enumerate(szs) if s_ >= 8])
        sk = al & skin_of(rgb) & ~dark
        # 手のハイライトなど、肌に接している明るい暖色も肌に（2回ひろげる）
        r_, g_, b_ = rgb[..., 0], rgb[..., 1], rgb[..., 2]
        warm = al & ~dark & (r_ > 170) & (g_ < .93 * r_) & (g_ > .62 * r_) & (g_ >= b_ - 6) & (r_ - b_ > 28) & (r_ - b_ < 110)
        for _ in range(2):
            sk |= warm & ndimage.binary_dilation(sk, structure=np.ones((3, 3), bool))
        sk[BASE_FOOT - 5:] = False
        # 肌に近い色の服（ジャンパースカートなど）：SKINCUT="名前:y0,y1,x0,x1/..." の四角は肌にしない
        for cut in os.environ.get('SKINCUT', '').split('/'):
            if cut.startswith(name + ':'):
                y0_, y1_, x0_, x1_ = map(int, cut.split(':')[1].split(','))
                sk[y0_:y1_, x0_:x1_] = False
        # 着ぐるみ：肌は首だけ（おなか・ボタンなどの肌色は服）
        if os.environ.get('NOSKINBELOW'):
            sk[int(os.environ['NOSKINBELOW']):] = False
        cv2 = canvas.copy()
        cv2[~sk] = 0
        Image.fromarray(cv2).save(f'{out}/{name}_skin.png')
        canvas[~(al & ~sk)] = 0
        Image.fromarray(canvas).save(f'{out}/{name}.png')
        print(name, 'full', int((al & ~sk).sum()), 'cloth', int(sk.sum()), 'skin')
        continue
    skin = skin_of(rgb) | under_of(rgb) if kind != 'body' else skin_of(rgb)
    # 小物・服の「色のある」画素（暗くなく、肌でも下着でもない）
    col = a & ~body & ~dark
    cl, cn = ndimage.label(col)
    for k in range(1, cn + 1):
        if (cl == k).sum() < 4:
            col[cl == k] = False
    # マネキンの線：肌に接していて、色のある服には接していない暗い画素（素体の線は素体の絵の側にある）
    S3 = np.ones((3, 3), bool)
    mline = dark & ndimage.binary_dilation(skin, structure=S3) & ~ndimage.binary_dilation(col, structure=S3)
    item = (col | dark) & a & ~mline
    if kind == 'hat':
        item[HEAD_BOTTOM - 4:] = False
    elif kind == 'hood':  # 着ぐるみのフード：あごの下まで（体の部分は body で別に切る）
        item[HEAD_BOTTOM + 1:] = False
    elif kind == 'body':
        item[:HEAD_BOTTOM - 2] = False
    else:  # back：体の後ろに描くので、素体の外に出る部分だけ使う（体の中の線や下着を拾わない）
        item &= ~ndimage.binary_dilation(ba, iterations=1)
        item[:HEAD_BOTTOM - 6] = False
    # 小さな粒（線のきれはし）は捨てる
    il, inn = ndimage.label(item, structure=np.ones((3, 3), int))
    keep = item.copy()
    for k in range(1, inn + 1):
        blob = il == k
        if blob.sum() < (8 if kind == 'body' else 10):
            keep[blob] = False
    if kind == 'back':  # 1px幅の線（マントの縁のきれはし）を消す：2×2で開いて残った所と、そのすぐ隣だけ残す
        core = ndimage.binary_opening(keep, structure=np.ones((2, 2), bool))
        keep &= ndimage.binary_dilation(core, structure=S3)
        kl, kn = ndimage.label(keep, structure=np.ones((3, 3), int))
        for k in range(1, kn + 1):
            if (kl == k).sum() < 10:
                keep[kl == k] = False
    if kind == 'hat':
        kl, kn = ndimage.label(keep, structure=np.ones((3, 3), int))
        if kn:
            szs = ndimage.sum(keep, kl, range(1, kn + 1))
            keep = np.isin(kl, [i + 1 for i, s in enumerate(szs) if s >= max(6, szs.max() * .15)])
    if name in BACK_ONLY:  # しっぽ：絵では脚の後ろを回って前側にも先が出ていたが、2本に見えるので背中側（左）だけ残す
        kl, kn = ndimage.label(keep, structure=np.ones((3, 3), int))
        for k in range(1, kn + 1):
            if np.where(kl == k)[1].mean() > BASE_HCX:
                keep[kl == k] = False
    if mg != 1:  # 大きく描くと体の下の方（脚・手のまわり）のマネキンのきれはしが出るので、小さな塊は捨てる
        kl, kn = ndimage.label(keep, structure=np.ones((3, 3), int))
        for k in range(1, kn + 1):
            if (kl == k).sum() < 40 or np.where(kl == k)[0].min() > MAGY + 20:  # 足もとの塊も捨てる
                keep[kl == k] = False
    canvas[~keep] = 0
    if name in SHIFT_UP:  # 絵では低めに載っていた帽子を、頭のてっぺん寄りへ
        canvas = np.roll(canvas, -SHIFT_UP[name], axis=0)
    Image.fromarray(canvas).save(f'{out}/{name}.png')
    print(name, kind, int(keep.sum()), 'px')
