"""マイルーム：家具シート・壁かざり・マンションを切り抜く（マゼンタ背景）
assets/raw/home/furn1.jpg・furn2.jpg・wall_off.jpg・mansion.jpg → rbx/assets/home/<id>.png（家具は2倍の大きさで保存。ゲームでは半分で出す）
                                                                 assets/pixel/misc/mansion.png（街のマンション）
使い方: python3 -I tools/cut_home.py
"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage

OUT = 'rbx/assets/home'
os.makedirs(OUT, exist_ok=True)


def unmix(path):
    a = np.asarray(Image.open(path).convert('RGB')).astype(np.float32)
    h, w, _ = a.shape
    M = np.clip(np.mean([a[4, 4], a[4, w - 5], a[h - 5, 4], a[h - 5, w - 5]], axis=0), 1, 254)
    m = np.minimum(a[..., 0], a[..., 2]) - a[..., 1]
    al = np.clip((170 - m) / 120, 0, 1)
    fg = np.zeros_like(a)
    for c in range(3):
        fg[..., c] = np.where(al > 0.01, (a[..., c] - (1 - al) * M[c]) / np.maximum(al, 0.01), 0)
    px = np.dstack([np.clip(fg, 0, 255), al * 255]).astype(np.uint8)
    # ふちのバリ取り：半分より濃い所だけ残す（くっきり）。ふちの1画素と、色がにじんだ所は、内側のいちばん近い画素の色にする
    mask = al > 0.5
    core = ndimage.binary_erosion(mask, iterations=1) & (al > 0.92)
    if core.any():
        _, (iy, ix) = ndimage.distance_transform_edt(~core, return_indices=True)
        ring = mask & ~core
        px[ring, :3] = px[iy[ring], ix[ring], :3]
    px[..., 3] = np.where(mask, 255, 0)
    px[~mask] = 0
    return Image.fromarray(px, 'RGBA')


def items(path, n):
    """シートから大きいかたまりを n 個（上の段から左→右の順）"""
    im = unmix(path)
    a = np.asarray(im)[..., 3] > 60
    lab, k = ndimage.label(ndimage.binary_dilation(a, iterations=8))
    objs = ndimage.find_objects(lab)
    sizes = ndimage.sum(a, lab, range(1, k + 1))
    big = sorted(range(k), key=lambda i: -sizes[i])[:n]
    H = im.height
    pairs = sorted(((objs[i], i) for i in big), key=lambda p: (int((p[0][0].start + p[0][0].stop) / 2 > H / 2), p[0][1].start))
    out = []
    for s, i in pairs:
        sub = np.asarray(im)[s].copy()
        sub[lab[s] != i + 1] = 0
        c = Image.fromarray(sub, 'RGBA')
        out.append(c.crop(c.getbbox()))
    return out


# 名前と、ゲームでの幅（ワールドの px）。保存はその2倍
F1 = [('bed', 96), ('sofa', 80), ('chair', 26), ('table', 66), ('desk', 58), ('shelf', 48), ('wardrobe', 50), ('fire', 64)]
F2 = [('rug', 100), ('plant', 38), ('lamp', 24), ('tv', 48), ('stable', 30), ('partition', 58), ('petbed', 46), ('chest', 40)]
F3 = [('window', 54), ('poster', 36), ('clock', 32), ('painting', 52), ('lamp_off', 24), ('tv_off', 48), ('fire_off', 64)]
F4 = [('upiano', 62), ('tank', 56), ('mirror', 30), ('sunflower', 30), ('fridge', 36), ('pcdesk', 58), ('record', 44), ('fan', 24)]
W2 = [('wshelf', 50), ('rmirror', 32), ('wreath', 36), ('garland', 60), ('cuckoo', 30), ('photo', 36), ('window2', 56), ('cork', 50)]
F5 = [('armchair', 40), ('stool', 22), ('bench', 64), ('zabuton', 30), ('rtable', 50), ('kotatsu', 58), ('drawers', 46), (None, 0)]  # sbed は beds2（横向き）に作り直し
F6 = [(None, 0), ('hsofa', 60), ('bchair', 26), ('mtable', 34), ('vanity', 52), ('pwardrobe', 46), ('starlamp', 28), ('cloudrug', 84)]
F8 = [('csofa', 132), ('ctable', 22), ('sideboard', 64), ('blamp', 40), ('oakchair', 34), ('ishelf', 32), ('mbed', 96), ('olive', 34)]  # シンプル・シック
W3 = [('wart', 34), ('bmirror', 36), ('wclock', 30), ('oshelf', 52), ('awindow', 40), ('frames3', 56), ('ivy', 40), ('sconce', 32)]  # シック・壁
F9 = [('bsofa', 66), ('wtable', 60), ('rdtable', 46), ('canechair', 26), ('wwardrobe', 46), ('tvboard', 62), ('wbed', 92), ('ltable', 26)]  # シック2
F10 = [('lxsofa', 82), ('lxtable', 54), ('lxcabinet', 46), ('lxbed', 76), ('lxlamp', 26), ('lxchair', 48), ('lxvanity', 58), ('lxbook', 52)]  # プレミアム（ダイヤ）：月夜のラグジュアリー
F11 = [('cfsofa', 82), ('cftable', 54), ('cfshelf', 44), ('cfbed', 84), ('cflamp', 36), ('cfchair', 44), ('cfcounter', 62), ('cfplant', 38)]  # プレミアム（ダイヤ）：カフェモダン
F12 = [('ubsofa', 80), ('ubtable', 60), ('ubshelf', 42), ('ubbed', 104), ('ublamp', 40), ('ubchair', 74), ('ubtv', 70), ('ubplant', 30)]  # プレミアム（ダイヤ）：アーバンモダン
F13 = [('ubisland', 74), ('ubstool', 22), ('ubdesk', 68), ('ubpchair', 32), ('ubside', 72), ('ubflamp', 36), ('ubrug', 84), ('ubcart', 42)]  # プレミアム（ダイヤ）：アーバンモダン2
F14 = [('ubfridge', 38), (None, 0), (None, 0), (None, 0), ('ubrobo', 30), (None, 0), (None, 0), (None, 0)]  # アーバンの家電（ほかは作り直し待ち）
F15 = [('ubhumid', 24), ('ubpc', 74), ('ubmicro', 48), ('ubpure', 24), ('ubwash', 38), ('ubkettle', 52)]  # アーバンの家電2（今どきのデザイン）
F16 = [(None, 0), (None, 0), ('bath', 90), ('mimic', 40), ('maneki', 28), ('gacha', 30), ('tanuki', 34), ('armor', 32)]  # おもしろ家具
F17 = [('cauldron', 80), ('shellbath', 88)]  # お風呂2・3
F18 = [('toilet_off', 30), ('toilet', 30)]  # トイレ：ふたを閉じた絵（ふだん）と開けた絵（_off）
F19 = [('sbath', 88)]  # シンプルなお風呂
F20 = [('byobu', 60), ('shoji', 60), ('wscreen', 60), ('pscreen', 60)]  # ついたて
F21 = [('flscreen', 60), ('stscreen', 60), ('decoscreen', 60), ('seascreen', 60)]  # ついたて2
F22 = [('skeleton', 30), ('skeleton_off', 31)]  # 人体模型（立っている・くずれた）。土台の幅がそろう大きさ
F23 = [('gtsofa', 96), ('gtthrone', 46), ('gttable', 48), ('gtshelf', 52), ('gtwardrobe', 60), ('gtcandle', 31), ('gtorgan', 70), ('gtvanity', 66)]  # ゴシック
F24 = [('gtbed', 118), ('gtwindow', 44), ('gtportrait', 44), ('gtsconce', 40), ('gtclock', 52), ('gtwreath', 40)]  # ゴシックのベッド・壁かざり
F25 = [('gttv', 72), ('gtpc', 70), ('gtcafe', 74), ('gtdead', 40), ('gtlowshelf', 64), ('gtfire', 66), ('gtlamp', 30), ('gtrug', 84)]  # ゴシック2
F26 = [('gtcoffin', 96), ('gtcoffin_off', 99)]  # 棺おけ：ふたを閉じた絵（ふだん）と開いた絵（入っている間）。箱の大きさがそろう幅
B2 = [('sbed', 92), ('pbed', 100)]  # 横向きに作り直したベッド（寝られる）
F7 = [(None, 0), ('eggchair', 42), ('marble', 30), ('monstera', 42), ('arclamp', 42), (None, 0), (None, 0), (None, 0)]  # None＝ななめの絵なので使わない
for path, names in (('furn1', F1), ('furn2', F2), ('wall_off', F3), ('furn4', F4), ('wall2', W2), ('furn3', F5), ('furn5', F6), ('furn6', F7), ('furn7', F8), ('wall3', W3), ('furn8', F9), ('furn9', F10), ('furn10', F11), ('furn11', F12), ('beds2', B2), ('furn12', F13), ('furn13', F14), ('furn14', F15), ('furn15', F16), ('furn16', F17), ('furn17', F18), ('furn18', F19), ('furn19', F20), ('furn20', F21), ('furn21', F22), ('furn22', F23), ('furn23', F24), ('furn24', F25), ('furn25', F26)):
    got = items(f'assets/raw/home/{path}.jpg' if os.path.exists(f'assets/raw/home/{path}.jpg') else f'assets/raw/home/{path}.png', len(names))
    for (name, w), im in zip(names, got):
        if name is None:
            continue
        W = w * 2
        im = im.resize((W, max(1, round(im.height * W / im.width))), Image.LANCZOS)
        if name in ('fan', 'blamp', 'ubtable'):
            # 網のすきまから背景のマゼンタが見えているので、絵全体からマゼンタ分（min(R,B)-G）を抜く
            px = np.asarray(im).astype(np.int16)
            sp = np.clip(np.minimum(px[..., 0], px[..., 2]) - px[..., 1], 0, None)
            px[..., 0] -= sp
            px[..., 2] -= sp
            im = Image.fromarray(np.clip(px, 0, 255).astype(np.uint8), 'RGBA')
        if name.startswith('gt') and name not in ('gtwindow', 'gtportrait'):
            # ゴシック（黒くて細かい）：黒いふちにマゼンタがにじんで紫のバリになるので、マゼンタ分を抜く（ステンドグラスは本当に紫なのでぬかない）
            px = np.asarray(im).astype(np.int16)
            sp = np.clip(np.minimum(px[..., 0], px[..., 2]) - px[..., 1], 0, None)
            px[..., 2] -= sp
            px[..., 0] -= sp // 2
            # ふちの1画素で、マゼンタが強くにじんでいた所は消す
            al = px[..., 3] > 0
            edge = al & ~ndimage.binary_erosion(al)
            px[edge & (sp > 18)] = 0
            im = Image.fromarray(np.clip(px, 0, 255).astype(np.uint8), 'RGBA')
        if name in ('gtwindow', 'gtportrait'):
            # 中の色はそのまま。外のふちの、マゼンタがにじんだ画素だけ消す
            px = np.asarray(im).astype(np.int16)
            sp = np.clip(np.minimum(px[..., 0], px[..., 2]) - px[..., 1], 0, None)
            for _ in range(2):
                al = px[..., 3] > 0
                edge = al & ~ndimage.binary_erosion(al)
                px[edge & (sp > 12)] = 0
            im = Image.fromarray(np.clip(px, 0, 255).astype(np.uint8), 'RGBA')
        if name in ('bath', 'shellbath'):
            # 浴そうの上に浮いている泡の粒は、入った人の顔にかぶるのでぬく（泡はゲームの中で動かして出す）
            px = np.asarray(im).copy()
            lab, k = ndimage.label(px[..., 3] > 0)
            if k > 1:
                sz = ndimage.sum(px[..., 3] > 0, lab, range(1, k + 1))
                px[lab != 1 + int(np.argmax(sz))] = 0
            im = Image.fromarray(px, 'RGBA')
            im = im.crop(im.getbbox())
        im.save(f'{OUT}/{name}.png')
        print(name, im.size)
        if name == 'gtfire':
            # 消した暖炉（Home/gtfire_off）：火床の中の炎と光を消して、まわりの奥の壁（れんが）でうめる
            px = np.asarray(im).astype(np.int16).copy()
            h, w = px.shape[:2]
            r, g, b = px[..., 0], px[..., 1], px[..., 2]
            y0, y1, x0, x1 = int(h * 0.36), int(h * 0.80), int(w * 0.27), int(w * 0.73)
            box = np.zeros((h, w), bool)
            box[y0:y1, x0:x1] = True
            fire = box & (((b - g) > 10) | (np.minimum(np.minimum(r, g), b) > 120))
            fire = ndimage.binary_closing(ndimage.binary_dilation(fire, iterations=2), iterations=2) & box
            # 暗い火床の色（上は黒っぽく、下は少しあたたかいすす色）。少しざらつかせる
            ys, xs = np.where(fire)
            t = (ys - y0) / max(1, y1 - y0)
            rng = np.random.default_rng(1)
            nz = rng.integers(-3, 4, len(ys))
            px[ys, xs, 0] = (30 + t * 22 + nz).astype(np.int16)
            px[ys, xs, 1] = (26 + t * 14 + nz).astype(np.int16)
            px[ys, xs, 2] = (30 + t * 8 + nz).astype(np.int16)
            # 火床の中に残った青むらさきの光をぬく
            sub = px[y0:y1, x0:x1]
            sb = np.clip(sub[..., 2] - (sub[..., 0] + sub[..., 1]) // 2 - 4, 0, None)
            sub[..., 2] -= sb
            Image.fromarray(np.clip(px, 0, 255).astype(np.uint8), 'RGBA').save(f'{OUT}/gtfire_off.png')
            print('gtfire_off', im.size)

# 街のマンション（幅 380）
m = unmix('assets/raw/home/mansion.jpg')
m = m.crop(m.getbbox())
m = m.resize((380, round(m.height * 380 / m.width)), Image.LANCZOS)
os.makedirs('assets/pixel/misc', exist_ok=True)
m.save('assets/pixel/misc/mansion.png')
print('mansion', m.size)
