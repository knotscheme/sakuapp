"""素材シート（マゼンタ背景）から絵を切り出し、透過してアトラス（1024×1024 以内）にまとめる。
出力: rbx/atlas/<group>_<n>.png と rbx/atlas/manifest.json
使い方: python3 -I tools/build_sprites.py   （bomb-cleaners フォルダで。そのあと tools/rbx_upload.py → tools/gen_sprites.py）
"""
import hashlib, json, os
import numpy as np
from PIL import Image
from scipy import ndimage as nd

RAW = 'assets/raw'
ATL = 'rbx/atlas'
os.makedirs(ATL, exist_ok=True)
PAGE = 1024


def load(path):
    return np.asarray(Image.open(f'{RAW}/{path}').convert('RGB')).astype(np.int16)


SOFT = [False]  # ピンクの絵（はなちん）：マゼンタに近い色だけ抜いて、色はそのまま


def key(a):
    """マゼンタを透明に。ふちのマゼンタ混じりは色を抜く"""
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    if SOFT[0] == 'unmix':
        return key_unmix2(a)
    if SOFT[0]:
        bg = SOFT[0] if isinstance(SOFT[0], tuple) else (255, 0, 255)  # 背景の色（ピンク寄りの絵もある）
        d = np.sqrt((bg[0] - r).astype(np.float32) ** 2 + (g - bg[1]).astype(np.float32) ** 2 + (bg[2] - b).astype(np.float32) ** 2)
        alpha = np.clip((d - 34) * 255 / 40, 0, 255)
        return np.dstack([np.clip(a, 0, 255), alpha]).astype(np.uint8)
    m = np.minimum(r, b) - g  # マゼンタらしさ
    alpha = np.clip((150 - m) * 255 // 60, 0, 255)
    alpha = np.where(m < 90, 255, alpha)
    out = a.copy()
    edge = (m > 30) & (alpha > 0)
    cap = g + 30
    out[..., 0] = np.where(edge, np.minimum(r, np.maximum(cap, g)), r)
    out[..., 2] = np.where(edge, np.minimum(b, np.maximum(cap, g)), b)
    return np.dstack([np.clip(out, 0, 255), alpha]).astype(np.uint8)


def key_unmix(a):
    """マゼンタを強めに抜き、半とうめいのところはマゼンタの色を取りのぞく"""
    a = a.astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    m = np.minimum(r, b) - g
    al = np.clip((175 - m) / 70, 0, 1)
    bg = np.array([255, 0, 255], np.float32)
    fg = np.clip((a - (1 - al[..., None]) * bg) / np.maximum(al, 1e-3)[..., None], 0, 255)
    pink = m > 40
    fg[..., 0] = np.where(pink, np.minimum(fg[..., 0], g + 60), fg[..., 0])
    fg[..., 2] = np.where(pink, np.minimum(fg[..., 2], g + 100), fg[..., 2])
    return np.dstack([fg, al * 255]).astype(np.uint8)


def key_unmix2(a):
    """マゼンタ背景をきれいに抜く：半とうめいのふちからマゼンタの色を取りのぞき、ピンクのふちを残さない"""
    a = a.astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    m = np.minimum(r, b) - g
    al = np.clip((200 - m) / 80, 0, 1)
    bg = np.array([255, 0, 255], np.float32)
    fg = np.clip((a - (1 - al[..., None]) * bg) / np.maximum(al, 0.05)[..., None], 0, 255)
    part = al < 0.999
    fg[..., 0] = np.where(part, np.minimum(fg[..., 0], fg[..., 1] + 70), fg[..., 0])
    fg[..., 2] = np.where(part, np.minimum(fg[..., 2], fg[..., 1] + 90), fg[..., 2])
    al = np.where(al < 0.12, 0, al)
    return np.dstack([fg, al * 255]).astype(np.uint8)


def tight(rgba):
    ys, xs = np.nonzero(rgba[..., 3] > 8)
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


SPR = {}  # name -> (Image, ax, ay)  ax, ay は絵の中の基準点（0〜1）


def add(name, img, ax=0.5, ay=0.5):
    SPR[name] = (img, ax, ay)


def cut(arr, box, scale, name, ax=0.5, ay=0.5, flip=False):
    x0, y0, x1, y1 = box
    sub = key(arr[y0:y1, x0:x1])
    tx0, ty0, tx1, ty1 = tight(sub)
    sub = sub[ty0:ty1, tx0:tx1]
    im = Image.fromarray(sub, 'RGBA')
    w, h = max(1, round(im.width * scale)), max(1, round(im.height * scale))
    im = im.resize((w, h), Image.LANCZOS)
    if flip:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    add(name, im, ax, ay)
    return im


# ---- キャラ（5段×6コマ。3段目は右向き。左向きは反転して作る）
ROWS = [(0, 190), (190, 375), (375, 560), (560, 748), (748, 928)]
ROWNAMES = [
    ['f_idle1', 'f_idle2', 'f_walk1', 'f_walk2', 'f_walk3', 'f_walk4'],
    ['b_idle1', 'b_idle2', 'b_walk1', 'b_walk2', 'b_walk3', 'b_walk4'],
    ['r_idle1', 'r_idle2', 'r_walk1', 'r_walk2', 'r_walk3', 'r_walk4'],
    ['faint1', 'faint2', 'faint3', 'win1', 'win2'],
    ['f_put1', 'f_put2', 'b_put1', 'b_put2', 'r_put1', 'r_put2'],
]
CH_SCALE = 0.62
PITCH = 1113 / 6
SKINS = ['minatokimono', 'chloegoth', 'rinchina', 'serenathief']  # スキン（フォルダ名＝絵の名前の頭）
CH_ROWS = {'surao': [(0, 186), (186, 369), (369, 542), (542, 706), (706, 864)], 'sanen': [(0, 188), (188, 372), (372, 557), (557, 744), (744, 928)]}  # 絵ごとに段の高さがちがうもの
for ch in ['minato', 'chloe', 'rin', 'serena', 'hanachan', 'surao', 'sanen', 'nqserena', 'kaito'] + SKINS:
    a = load(f'{ch}/pixel_sheet.png')
    SOFT[0] = (255, 0, 182) if ch == 'sanen' else ch in ('hanachan', 'nqserena')
    PITCH = a.shape[1] / 6
    mask = (np.minimum(a[..., 0], a[..., 2]) - a[..., 1]) < 90
    if SOFT[0]:
        mask = key(a)[..., 3] > 128
    for ri, (y0, y1) in enumerate(CH_ROWS.get(ch, ROWS)):
        lab, n = nd.label(nd.binary_dilation(mask[y0:y1], iterations=10))
        objs = []
        for i, s in enumerate(nd.find_objects(lab)):
            if (lab[s] == i + 1).sum() > 800:
                objs.append((s, i + 1))
        objs.sort(key=lambda o: o[0][1].start)
        assert len(objs) == len(ROWNAMES[ri]), (ch, ri, len(objs))
        for nm, (s, li) in zip(ROWNAMES[ri], objs):
            reg = (lab[s] == li) & mask[y0:y1][s]  # 元の画素だけ（そのかたまりの番号で選ぶ）
            ys, xs = np.nonzero(reg)
            bx0, by0 = s[1].start + xs.min(), y0 + s[0].start + ys.min()
            bx1, by1 = s[1].start + xs.max() + 1, y0 + s[0].start + ys.max() + 1
            col = int(((bx0 + bx1) / 2) // PITCH)
            cx = (col + 0.5) * PITCH
            sub = key(a[by0:by1, bx0:bx1])
            sub[..., 3] = np.where(reg[ys.min():ys.max() + 1, xs.min():xs.max() + 1], sub[..., 3], 0)
            im = Image.fromarray(sub, 'RGBA')
            im = im.resize((max(1, round(im.width * CH_SCALE)), max(1, round(im.height * CH_SCALE))), Image.LANCZOS)
            ax = (cx - bx0) / (bx1 - bx0)
            add(f'{ch}_{nm}', im, ax, 1.0)
            if nm == 'f_idle1':
                # 顔アイコン（HUD のリングの中に入れる）：上の方を正方形で
                fs = key(a[by0:by1, bx0:bx1])
                fs[..., 3] = np.where(reg[ys.min():ys.max() + 1, xs.min():xs.max() + 1], fs[..., 3], 0)
                fw = bx1 - bx0
                side = int(fw * 0.78)
                fx = int(cx - bx0 - side / 2)
                face = Image.fromarray(fs, 'RGBA').crop((fx, 4, fx + side, 4 + side)).resize((96, 96), Image.LANCZOS)
                add(f'face_{ch}', face)
            if nm.startswith('r_'):
                add(f'{ch}_l_{nm[2:]}', im.transpose(Image.FLIP_LEFT_RIGHT), 1 - ax, 1.0)
SOFT[0] = False

# ---- 第1章の敵（3段×6コマ：正面・後ろ・横・歩き2・気絶）。足りないコマは ALIAS で同じ絵を指す
ALIAS = {}
EN_SCALE = 0.46
ENEMY_SHEETS = [('enemy/ch1_pixel.jpg', ['thug', 'guard', 'broker']), ('enemy/ch2_pixel.png', ['punk', 'collector', 'promoter']), ('enemy/ch3_pixel.png', ['dockman', 'courier', 'harborboss']), ('enemy/ch4_pixel.png', ['bellhop', 'concierge', 'madam']), ('enemy/ch5_pixel.png', ['researcher', 'secchief', 'director']), ('enemy/ch6_pixel.png', ['footman', 'keykeeper', 'patriarch']), ('enemy/ch7_pixel.png', ['crew', 'rightarm', 'lastboss'])]
ENEMY_IDS = [k for _, ks in ENEMY_SHEETS for k in ks]
for en_path, en_ids in ENEMY_SHEETS:
  en = load(en_path)
  emask = (np.minimum(en[..., 0], en[..., 2]) - en[..., 1]) < 90
  for ri, (ek, y0, y1) in enumerate([(en_ids[0], 0, 288), (en_ids[1], 288, 576), (en_ids[2], 576, 864)]):
      lab, n = nd.label(nd.binary_dilation(emask[y0:y1], iterations=12))
      # 6列に分ける（気絶の星などが本体と離れていても、同じ列のかたまりは1つにまとめる）
      cols = [[] for _ in range(6)]
      for i, s_ in enumerate(nd.find_objects(lab)):
          if s_ is not None and (lab[s_] == i + 1).sum() > 300 and s_[1].stop - s_[1].start > 40 and s_[0].stop - s_[0].start > 30:
              cols[min(5, int((s_[1].start + s_[1].stop) / 2 // 192))].append(i + 1)
      assert all(cols), (ek, [len(c) for c in cols])
      for ci, nm in enumerate(['front', 'back', 'side', 'walk1', 'walk2', 'faint']):
          full = np.isin(lab, cols[ci])
          sl = nd.find_objects(full.astype(int))[0]
          reg = full[sl] & emask[y0:y1][sl]
          ys, xs = np.nonzero(reg)
          bx0, by0 = sl[1].start + xs.min(), y0 + sl[0].start + ys.min()
          bx1, by1 = sl[1].start + xs.max() + 1, y0 + sl[0].start + ys.max() + 1
          sub = key(en[by0:by1, bx0:bx1])
          sub[..., 3] = np.where(reg[ys.min():ys.max() + 1, xs.min():xs.max() + 1], sub[..., 3], 0)
          im = Image.fromarray(sub, 'RGBA')
          im = im.resize((max(1, round(im.width * EN_SCALE)), max(1, round(im.height * EN_SCALE))), Image.LANCZOS)
          cx = (ci + 0.5) * 192
          ax = min(1, max(0, (cx - bx0) / (bx1 - bx0))) if nm != 'faint' else 0.5
          add(f'{ek}_{nm}', im, ax, 1.0)
          if nm in ('side', 'walk1', 'walk2'):
              add(f'{ek}_l{nm}', im.transpose(Image.FLIP_LEFT_RIGHT), 1 - ax, 1.0)
          if nm == 'front':
              fs = sub
              fw = bx1 - bx0
              side = int(fw * 0.8)
              fx = int((fw - side) / 2)
              add(f'face_{ek}', Image.fromarray(fs, 'RGBA').crop((fx, 2, fx + side, 2 + side)).resize((96, 96), Image.LANCZOS))
      E = ek + '_'
      for d, base in [('f_', 'front'), ('b_', 'back')]:
          for k in ['idle1', 'idle2', 'walk1', 'walk2', 'walk3', 'walk4', 'put1', 'put2']:
              ALIAS[E + d + k] = E + base
      for d, side, w1, w2 in [('r_', 'side', 'walk1', 'walk2'), ('l_', 'lside', 'lwalk1', 'lwalk2')]:
          for k, v in [('idle1', side), ('idle2', side), ('walk1', w1), ('walk2', side), ('walk3', w2), ('walk4', side), ('put1', side), ('put2', side)]:
              ALIAS[E + d + k] = E + v
      for k in ['faint1', 'faint2', 'faint3']:
          ALIAS[E + k] = E + 'faint'
      for k in ['win1', 'win2']:
          ALIAS[E + k] = E + 'front'

# ---- 会話の立ち絵（ミナト6表情・敵3人×3表情）
FACES = [('normal', 'full_normal'), ('smile', 'full_smug'), ('serious', 'full_serious'), ('panic', 'full_panic'), ('jitome', 'full_jitome'), ('down', 'full_downcast')]
for who in ['minato', 'chloe', 'rin', 'serena']:
    for ex, fn in FACES:
        fp = f'{who}/{fn}.jpg' if os.path.exists(os.path.join(RAW, who, fn + '.jpg')) else f'{who}/{fn}.png'
        a = load(fp)
        k = key(a)
        x0, y0, x1, y1 = tight(k)
        # 会話は上半身アップ（頭から腰あたりまで）。敵の胸から上の立ち絵と大きさをそろえる
        bust = k[y0:y0 + int((y1 - y0) * 0.5)]
        cx0, cy0, cx1, cy1 = tight(bust)
        im = Image.fromarray(bust[cy0:cy1, cx0:cx1], 'RGBA')
        sc = 500 / im.height
        add(f'por_{who}_{ex}', im.resize((round(im.width * sc), 500), Image.LANCZOS), 0.5, 1.0)
for ep_path, ep_ids in [('enemy/ch1_portraits.jpg', ['thug', 'guard', 'broker']), ('enemy/ch2_portraits.png', ['punk', 'collector', 'promoter']), ('enemy/ch3_portraits.png', ['dockman', 'courier', 'harborboss']), ('enemy/ch4_portraits.png', ['bellhop', 'concierge', 'madam']), ('enemy/ch5_portraits.png', ['researcher', 'secchief', 'director']), ('enemy/ch6_portraits.png', ['footman', 'keykeeper', 'patriarch']), ('enemy/ch7_portraits.png', ['crew', 'rightarm', 'lastboss'])]:
  ep = load(ep_path).copy()
  # 画像のふちに白い線が入っていることがあるので、ふち4pxをマゼンタでぬる
  for sl in (np.s_[:4], np.s_[-4:], np.s_[:, :4], np.s_[:, -4:]):
      ep[sl] = (255, 0, 255)
  for ri, (ek, y0, y1) in enumerate([(ep_ids[0], 0, 384), (ep_ids[1], 384, 768), (ep_ids[2], 768, 1152)]):
      for ci, ex in enumerate(['normal', 'smirk', 'faint']):
          k = key(ep[y0:y1, ci * 288:(ci + 1) * 288])
          x0, yy0, x1, yy1 = tight(k)
          im = Image.fromarray(k[yy0:yy1, x0:x1], 'RGBA')
          sc = 300 / im.height
          add(f'por_{ek}_{ex}', im.resize((round(im.width * sc), 300), Image.LANCZOS), 0.5, 1.0)

# ---- 盤面・アイテム
st = load('battle/stage_items.jpg')
S = 0.6
for nm, box, ay in [
    ('floorA', (72, 72, 216, 216), 0.5), ('floorB', (270, 72, 414, 216), 0.5),
    ('hardTall', (466, 46, 538, 216), 1.0), ('hardLow', (596, 80, 703, 216), 1.0),
    ('box', (767, 75, 877, 212), 1.0), ('boxBroken', (933, 84, 1083, 223), 1.0),
    ('bomb1', (217, 295, 303, 383), 1.0), ('bomb2', (426, 282, 522, 383), 1.0), ('bomb3', (635, 256, 754, 383), 1.0), ('bombRed', (851, 257, 969, 383), 1.0),
    ('blastC', (288, 423, 432, 568), 0.5), ('blastM', (504, 468, 648, 523), 0.5), ('blastE', (720, 455, 864, 536), 0.5),
    ('soul1', (114, 602, 182, 694), 1.0), ('soul2', (324, 597, 400, 686), 1.0),
    ('fire', (541, 610, 610, 694), 1.0), ('speed', (748, 616, 838, 694), 1.0), ('bombup', (970, 600, 1052, 683), 1.0),
    ('diamond', (315, 752, 406, 821), 0.5), ('gold', (524, 749, 628, 818), 0.5), ('coin', (756, 746, 829, 818), 0.5),
]:
    cut(st, box, 1.0 if nm.startswith('floor') else S, nm, 0.5, ay)
ex = load('battle/ch1_extra.jpg')
for nm, box, ay in [
    ('neonbox', (242, 87, 366, 228), 1.0), ('dumpster', (504, 92, 648, 228), 1.0), ('cardboard', (778, 90, 907, 228), 1.0),
    ('dawnwall', (53, 360, 176, 503), 1.0), ('shadow1', (264, 397, 427, 490), 0.5), ('shadow2', (480, 383, 671, 504), 0.5),
    ('ringRed', (720, 388, 891, 495), 0.5), ('ringBlue', (952, 388, 1122, 495), 0.5),
    ('stars1', (185, 630, 370, 745), 0.5), ('stars2', (495, 635, 675, 750), 0.5), ('starburst', (750, 577, 979, 806), 0.5),
]:
    cut(ex, box, S, nm, 0.5, ay)
# ボムの着せかえ（6段×4コマ：小・中・大・赤）と、色を変えた爆風
BOMB_SKINS = ['gold', 'panda', 'ice', 'cyber', 'sakura', 'melon']
BLAST_PAL = {  # 外・中・芯
    'gold': ((200, 140, 20), (255, 215, 60), (255, 250, 220)),
    'panda': ((40, 40, 48), (150, 150, 160), (250, 250, 250)),
    'ice': ((40, 110, 230), (120, 220, 255), (235, 250, 255)),
    'cyber': ((140, 50, 220), (40, 230, 255), (230, 255, 255)),
    'sakura': ((235, 90, 150), (255, 170, 205), (255, 240, 245)),
    'melon': ((40, 150, 60), (240, 70, 80), (255, 210, 210)),
}
bsk = load('battle/bomb_skins.png')
_cw, _ch = bsk.shape[1] / 4, bsk.shape[0] / 6
for ri, bid in enumerate(BOMB_SKINS):
    # 中くらいのコマの幅を、いつものボム（bomb2）とそろえる
    _b2 = key(bsk[int(ri * _ch) + 4:int((ri + 1) * _ch) - 4, int(_cw) + 4:int(2 * _cw) - 4])
    _x0, _y0, _x1, _y1 = tight(_b2)
    _sc = (522 - 426) * S / (_x1 - _x0)
    for ci, fr in enumerate(['1', '2', '3', 'Red']):
        cut(bsk, (int(ci * _cw) + 4, int(ri * _ch) + 4, int((ci + 1) * _cw) - 4, int((ri + 1) * _ch) - 4), _sc, f'bomb_{bid}{fr}', 0.5, 1.0)
    o, m, c = [np.array(v, np.float32) for v in BLAST_PAL[bid]]
    for bn in ['blastC', 'blastM', 'blastE']:
        bim, bax, bay = SPR[bn]
        ba = np.array(bim.convert('RGBA')).astype(np.float32)
        tt = np.clip((ba[..., 1] - 100) / 125, 0, 1)[..., None]
        lo = o + (m - o) * np.clip(tt / 0.55, 0, 1)
        hi = m + (c - m) * np.clip((tt - 0.55) / 0.45, 0, 1)
        ba[..., :3] = np.where(tt < 0.55, lo, hi)
        SPR[f'{bn}_{bid}'] = (Image.fromarray(np.clip(ba, 0, 255).astype(np.uint8), 'RGBA'), bax, bay)
# 爆発で飛び散る粒（ボムごと。左から BOMB_SKINS の順）
_pt = load('battle/bomb_particles.png')
_pk = key(_pt)
_col = (_pk[..., 3] > 8).any(axis=0)
_xs, _x = [], 0
while _x < len(_col):
    if _col[_x]:
        _s0 = _x
        while _x < len(_col) and _col[_x]:
            _x += 1
        if _x - _s0 > 8:
            _xs.append((_s0, _x))
    _x += 1
assert len(_xs) == 6, _xs
for bid, (_a0, _a1) in zip(BOMB_SKINS, _xs):
    cut(_pt, (_a0, 0, _a1, _pt.shape[0]), 0.5, f'pt_{bid}', 0.5, 0.5)
# コード限定のボム（横1列に4つ：小・中・大・赤）と、その色の爆風
def code_bomb(bid, path, soft, cols, pt):
    SOFT[0] = soft
    _hb = load(path)
    _hk = key(_hb)
    _hc = (_hk[..., 3] > 8).any(axis=0)
    _hx, _x = [], 0
    while _x < len(_hc):
        if _hc[_x]:
            _s0, _gap = _x, 0
            while _x < len(_hc) and _gap < 30:
                _gap = 0 if _hc[_x] else _gap + 1
                _x += 1
            if _x - _s0 > 60:
                _hx.append((_s0, _x - _gap))
        _x += 1
    assert len(_hx) == 4, (bid, _hx)
    _m0, _m1 = _hx[1]
    _hb2 = key(_hb[:, _m0:_m1])
    _x0, _y0, _x1, _y1 = tight(_hb2)
    _hsc = (522 - 426) * S / (_x1 - _x0) * 0.82  # 導火線の火花ぶん幅が広いので少し小さく
    for (_a0, _a1), fr in zip(_hx, ['1', '2', '3', 'Red']):
        cut(_hb, (_a0, 0, _a1, _hb.shape[0]), _hsc, f'bomb_{bid}{fr}', 0.5, 1.0)
    o, m, c = [np.array(v, np.float32) for v in cols]
    for bn in ['blastC', 'blastM', 'blastE']:
        bim, bax, bay = SPR[bn]
        ba = np.array(bim.convert('RGBA')).astype(np.float32)
        tt = np.clip((ba[..., 1] - 100) / 125, 0, 1)[..., None]
        lo = o + (m - o) * np.clip(tt / 0.55, 0, 1)
        hi = m + (c - m) * np.clip((tt - 0.55) / 0.45, 0, 1)
        ba[..., :3] = np.where(tt < 0.55, lo, hi)
        SPR[f'{bn}_{bid}'] = (Image.fromarray(np.clip(ba, 0, 255).astype(np.uint8), 'RGBA'), bax, bay)
    SOFT[0] = False
    SPR[f'pt_{bid}'] = SPR[pt]
code_bomb('hana', 'battle/bomb_hana.png', True, ((215, 60, 130), (255, 140, 195), (255, 238, 246)), 'pt_sakura')
code_bomb('soccer', 'battle/bomb_soccer.png', False, ((30, 140, 60), (140, 225, 130), (250, 255, 245)), 'pt_panda')
code_bomb('parcel', 'battle/bomb_parcel.png', False, ((20, 110, 120), (70, 200, 200), (235, 255, 252)), 'pt_cyber')
code_bomb('crown', 'battle/bomb_crown.png', False, ((120, 50, 170), (210, 160, 60), (255, 240, 200)), 'pt_gold')
code_bomb('mirror', 'battle/bomb_mirror.png', False, ((120, 130, 160), (200, 210, 235), (255, 255, 255)), 'pt_ice')
# 自分の足元の輪（赤い輪を明るい金色にぬりかえる）
_rr, _rax, _ray = SPR['ringRed']
_a = np.array(_rr.convert('RGBA')).astype(np.float32)
_l = (_a[..., :3].max(axis=2) / 255.0)[..., None]
_a[..., :3] = np.clip(np.array([255, 215, 40]) * (0.55 + 0.6 * _l), 0, 255)
SPR['ringYellow'] = (Image.fromarray(_a.astype(np.uint8), 'RGBA'), _rax, _ray)

# 第2章（地下ゲームセンター）：箱3種・こわれない壁（筐体）
ex2 = load('battle/ch2_extra.png')
for nm, box, sc in [('toybox', (124, 100, 321, 349), 0.42), ('partsbox', (462, 110, 696, 352), 0.4), ('crtstack', (848, 91, 1020, 364), 0.42), ('arcade', (138, 460, 320, 781), 0.42)]:
    cut(ex2, box, sc, nm, 0.5, 1.0)
# 第3章（港の倉庫街）：箱3種・こわれない壁（コンテナ）
ex3 = load('battle/ch3_extra.png')
for nm, box, sc in [('cargocrate', (150, 139, 345, 362), 0.42), ('barrels', (467, 150, 685, 360), 0.4), ('sacks', (801, 154, 1008, 360), 0.42), ('container', (144, 473, 351, 737), 0.42)]:
    cut(ex3, box, sc, nm, 0.5, 1.0)
# 第4章（高級ホテル）：箱3種・こわれない壁（大理石の柱）
ex4 = load('battle/ch4_extra.png')
for nm, box, sc in [('luggage', (124, 87, 321, 369), 0.42), ('gifts', (456, 138, 696, 369), 0.4), ('flowers', (825, 96, 1038, 368), 0.42), ('pillar', (144, 510, 300, 777), 0.42)]:
    cut(ex4, box, sc, nm, 0.5, 1.0)
# 第5章（サーバー施設）：箱3種・こわれない壁（サーバーラック）
ex5 = load('battle/ch5_extra.png')
for nm, box, sc in [('pctower', (156, 106, 366, 350), 0.42), ('cablecart', (464, 142, 688, 354), 0.4), ('partsboxes', (781, 144, 1008, 353), 0.42), ('rack', (170, 458, 349, 778), 0.42)]:
    cut(ex5, box, sc, nm, 0.5, 1.0)
# 第6章（旧財閥の洋館）：箱3種・こわれない壁（本棚）
ex6 = load('battle/ch6_extra.png')
for nm, box, sc in [('trunk', (202, 133, 394, 284), 0.42), ('books', (493, 87, 660, 288), 0.42), ('frames', (760, 102, 956, 288), 0.42), ('bookcase', (81, 432, 350, 777), 0.4)]:
    cut(ex6, box, sc, nm, 0.5, 1.0)
# 第7章（湾岸ブリッジ・ヘリポート）：箱3種・こわれない壁（コンクリートの柵）
ex7 = load('battle/ch7_extra.png')
for nm, box, sc in [('tarpcrate', (150, 147, 368, 366), 0.42), ('cones', (461, 150, 691, 362), 0.4), ('cases', (790, 152, 1002, 360), 0.42), ('barrier', (144, 539, 374, 688), 0.42)]:
    cut(ex7, box, sc, nm, 0.5, 1.0)

# ---- HUD
hu = load('ui/battle_hud.jpg')
H = 0.75
for nm, box in [
    ('faceRed', (57, 26, 195, 165)), ('faceBlue', (220, 26, 359, 165)), ('faceGray', (384, 26, 522, 165)), ('ringSmall', (549, 46, 650, 147)),
    ('heart', (68, 190, 172, 280)), ('heartEmpty', (198, 190, 301, 280)), ('heartBroken', (327, 180, 444, 290)),
    ('gaugeFrame', (60, 303, 347, 367)), ('gaugeFill', (381, 316, 646, 353)), ('gaugeFull', (671, 286, 983, 383)), ('starBadge', (1002, 294, 1085, 377)),
    ('timer', (66, 382, 267, 492)), ('timerWarn', (298, 382, 499, 492)), ('koPlate', (530, 394, 703, 492)), ('coinPlate', (733, 421, 900, 487)),
    ('cdEmpty', (67, 514, 179, 626)), ('cdPartial', (207, 514, 319, 626)), ('cdGlow', (344, 506, 470, 634)), ('soulArrow', (486, 528, 553, 592)),
    ('btnBomb', (274, 644, 387, 758)), ('btnBombOn', (421, 644, 533, 758)), ('btnSp', (567, 644, 680, 758)), ('btnSpOn', (714, 644, 827, 758)), ('btnSpFull', (850, 636, 978, 759)),
    ('btnPause', (279, 772, 345, 839)), ('btnChat', (368, 772, 434, 839)), ('btnMute', (457, 772, 523, 839)),
]:
    cut(hu, box, H, nm)


# ---- ダッシュボードのアイコン
da = load('ui/dashboard_icons.jpg')
for nm, box in [
    ('dHome', (66, 100, 200, 227)), ('dTeam', (240, 110, 378, 218)), ('dStory', (421, 104, 553, 226)), ('dBattle', (599, 103, 729, 227)),
    ('dHideout', (775, 102, 909, 227)), ('dMenu', (959, 110, 1079, 217)),
    ('dMission', (84, 294, 182, 423)), ('dNews', (239, 298, 380, 418)), ('dGift', (429, 295, 546, 422)), ('dGear', (602, 295, 727, 424)),
    ('dShop', (775, 302, 908, 416)), ('dCamera', (949, 308, 1090, 409)),
    ('dCoin', (118, 491, 234, 612)), ('dRank', (304, 484, 461, 618)), ('dDot', (531, 506, 621, 596)), ('dFlame', (728, 488, 819, 615)), ('dPlus', (920, 490, 1034, 612)),
    ('dBanner', (70, 683, 345, 766)), ('dPlate', (375, 686, 643, 762)), ('dBtn', (682, 683, 862, 766)), ('dBtnOn', (898, 678, 1086, 770)),
]:
    cut(da, box, 0.6, nm)

# ---- チーム画面
tm = load('ui/team_slots.png')
cut(tm, (46, 268, 651, 488), 0.6, 'tmSlotRed')
cut(tm, (693, 268, 1298, 488), 0.6, 'tmSlotBlue')
cut(load('ui/team_vs.png'), (68, 164, 956, 860), 0.3, 'tmVs')
rc = load('ui/ready_check.png')
cut(rc, (172, 123, 631, 580), 0.2, 'tmOk')
cut(rc, (777, 123, 1236, 580), 0.2, 'tmNo')

# ---- ホームの小さいボタン（紫・金）
ht = load('ui/home_tiles.png')
cut(ht, (64, 261, 551, 603), 0.45, 'dTile')
cut(ht, (601, 261, 1088, 603), 0.45, 'dTileGold')

# ---- ストーリーのステージカード（窓の部分はマゼンタ＝透明。うしろに章の絵を置く）
sp_ = load('ui/stage_parts.png')
cut(sp_, (40, 139, 368, 618), 0.6, 'stCard')
cut(sp_, (384, 139, 713, 618), 0.6, 'stCardBoss')
cut(sp_, (747, 192, 1028, 564), 0.35, 'stLock')
cut(sp_, (1052, 252, 1304, 504), 0.3, 'stBoss')

# ---- 結果画面（リボン・星・光・パネル）
rp = load('ui/result_parts.png')
cut(rp, (56, 76, 562, 255), 0.6, 'resRibbon')
cut(rp, (590, 76, 1096, 255), 0.6, 'resRibbonGray')
cut(rp, (114, 288, 378, 544), 0.4, 'resStar')
cut(rp, (444, 289, 708, 544), 0.4, 'resStarEmpty')
# 光はマゼンタの上にぼかしてあるので、緑の量を不透明度にしてマゼンタを抜く
_bz = rp[270:570, 752:1060].astype(np.float32)
_mg = np.array([255.0, 0.0, 255.0])
_al = np.clip(_bz[..., 1] / 235.0, 0, 1)
_col = (_bz - (1 - _al[..., None]) * _mg) / np.maximum(_al[..., None], 0.05)
_col = np.clip(_col, 0, 255)
_bimg = np.dstack([_col, _al * 255]).astype(np.uint8)
_bi = Image.fromarray(_bimg, 'RGBA')
add('resBurst', _bi.resize((round(_bi.width * 0.8), round(_bi.height * 0.8)), Image.LANCZOS))
cut(rp, (330, 577, 822, 808), 0.8, 'resPanel')

# ---- キャラ専用奥義のエフェクト（横1列に4つ。すき間で分ける）
def split_row(path):
    k = key(load(path))
    col = (k[..., 3] > 8).any(axis=0)
    parts, x = [], 0
    W_ = len(col)
    while x < W_:
        if col[x]:
            x0 = x
            gap = 0
            while x < W_ and gap < 40:
                gap = 0 if col[x] else gap + 1
                x += 1
            parts.append((x0, x - gap))
        else:
            x += 1
    out = []
    for x0, x1 in parts:
        sub = k[:, x0:x1]
        tx0, ty0, tx1, ty1 = tight(sub)
        out.append(Image.fromarray(sub[ty0:ty1, tx0:tx1], 'RGBA'))
    return out
for ch, names in [('minato', ['oMiStar', 'oMiTrail', 'oMiBoom', 'oMiSpark']),
                  ('chloe', ['oChBeam', 'oChEnd', 'oChCross', 'oChCircle']),
                  ('rin', ['oRiBomb1', 'oRiBomb2', 'oRiBoom', 'oRiMark']),
                  ('serena', ['oSeCircle', 'oSePillar', 'oSeBox', 'oSeSpark']),
                  ('hanachan', ['oHaRun1', 'oHaRun2', 'oHaPaw', 'oHaClaw']),
                  ('surao', ['oSuFire', 'oSuShot', 'oSuBoom', 'oSuSpark']),
                  ('sanen', ['oSaRun1', 'oSaRun2', 'oSaPaw', 'oSaClaw']),
                  ('nqserena', ['oNqCrown', 'oNqMark', 'oNqBurst', 'oNqMoon']),
                  ('kaito', ['oKaBike1', 'oKaBike2', 'oKaBox', 'oKaTrail'])]:
    SOFT[0] = (255, 1, 187) if ch == 'sanen' else ch in ('hanachan', 'nqserena')
    ims = split_row(f'battle/ougi_{ch}.png')
    SOFT[0] = False
    assert len(ims) == 4, (ch, len(ims))
    for nm, im in zip(names, ims):
        sc = 0.8 if nm == 'oSeCircle' else 0.6
        add(nm, im.resize((max(1, round(im.width * sc)), max(1, round(im.height * sc))), Image.LANCZOS), 0.5, 1.0 if nm in ('oRiBomb1', 'oRiBomb2', 'oSeBox') else 0.5)
        if nm in ('oHaRun1', 'oHaRun2', 'oSuShot', 'oSaRun1', 'oSaRun2', 'oKaBike1', 'oKaBike2', 'oKaTrail'):  # 左向き
            SPR[nm + 'L'] = (SPR[nm][0].transpose(Image.FLIP_LEFT_RIGHT), 0.5, 0.5)

# 追加アイテム（手ぶくろ・キック・スター）
_ims = split_row('battle/items_new.png')
assert len(_ims) == 3, len(_ims)
for nm, im in zip(['itGlove', 'itKick', 'itStar'], _ims):
    _h = 52
    add(nm, im.resize((max(1, round(im.width * _h / im.height)), _h), Image.LANCZOS), 0.5, 1.0)

# 文字スタンプ（2列×4段。左上から右へ：ナイス・ありがとう・ごめん・いくよ・たすけて・おつかれさま・ドンマイ・やったー）
SOFT[0] = True
_st = key(load('battle/stamps.png'))
SOFT[0] = False
_sh, _sw = _st.shape[0] / 4, _st.shape[1] / 2
for _i in range(8):
    _r, _c = _i // 2, _i % 2
    _sub = _st[int(_r * _sh):int((_r + 1) * _sh), int(_c * _sw):int((_c + 1) * _sw)]
    _x0, _y0, _x1, _y1 = tight(_sub)
    _im = Image.fromarray(_sub[_y0:_y1, _x0:_x1], 'RGBA')
    _h = 84
    add(f'stamp{_i + 1}', _im.resize((max(1, round(_im.width * _h / _im.height)), _h), Image.LANCZOS), 0.5, 0.5)

# 強化ボード：共通（4×4）とキャラ用（4×3）のアイコン
def grid_cut(path, cols, rows, names, h):
    g = key(load(path))
    gh, gw = g.shape[0] / rows, g.shape[1] / cols
    for i, nm in enumerate(names):
        if not nm:
            continue
        r, c = i // cols, i % cols
        sub = g[int(r * gh):int((r + 1) * gh), int(c * gw):int((c + 1) * gw)]
        x0, y0, x1, y1 = tight(sub)
        im = Image.fromarray(sub[y0:y1, x0:x1], 'RGBA')
        hh = h(nm) if callable(h) else h
        add(nm, im.resize((max(1, round(im.width * hh / im.height)), hh), Image.LANCZOS), 0.5, 0.5)
SOFT[0] = True
grid_cut('board/icons_common.png', 4, 4, ['bdLock', 'bdCan', 'bdOwn', 'bdBig', 'biSpd', 'biFuse', 'biGauge', 'biItem', 'biInv', 'biBlast', 'biBomb', 'biHp', 'biGstart', 'bdPad', 'bdSpark', 'bdLine'],
         lambda n: 96 if n in ('bdLock', 'bdCan', 'bdOwn', 'bdBig') else (16 if n == 'bdLine' else 60))
grid_cut('board/icons_char.png', 4, 3, ['bcDash', 'bcRespawn', 'bcPierce', 'bcBlastL', 'bcQuick', 'bcTimer', 'bcFlower', 'bcGift', 'bcFire', 'bcGoal', 'bcPaw', 'bcEars'], 60)
grid_cut('board/icons_serena.png', 2, 2, ['bcClover', 'bcFinale', 'bcShield', 'bcLucky'], 60)
SOFT[0] = 'unmix'  # むらさきのバラ・盾が灰色にならないように
grid_cut('board/icons_nq_kaito.png', 4, 2, ['bcNqCrown', 'bcNqMoon', 'bcNqGuard', 'bcNqRose', 'bcKaWheel', 'bcKaBox', 'bcKaShoe', 'bcKaScarf'], 60)
# 広場の置き物（12こ）
grid_cut('plaza/props.png', 4, 3, ['pzFountain', 'pzBench', 'pzTree', 'pzLamp', 'pzTarget', 'pzSign', 'pzFlower', 'pzFence', 'pzGate', 'pzStage', 'pzCrate', 'pzBin'], 150)
for _n in ['pzFountain', 'pzBench', 'pzTree', 'pzLamp', 'pzTarget', 'pzSign', 'pzFlower', 'pzFence', 'pzGate', 'pzStage', 'pzCrate', 'pzBin']:
    SPR[_n] = (SPR[_n][0], 0.5, 0.97)  # 足もとを基準にする
def _menu_icons():
    """下のメニューのアイコン：中のすき間は白でうめ（透けないように）、同じ大きさの箱に下そろえで入れる"""
    from scipy import ndimage
    g = key_unmix2(np.array(Image.open(f'{RAW}/ui/menu_icons.png').convert('RGB')))
    H, W = g.shape[:2]
    BW, BH = 96, 80
    for i, nm in enumerate(['mHome', 'mChar', 'mStory', 'mBattle', 'mGacha', 'mShop', 'mHideout']):
        r, c = i // 4, i % 4
        sub = g[r * H // 2:(r + 1) * H // 2, c * W // 4:(c + 1) * W // 4]
        x0, y0, x1, y1 = tight(sub)
        sub = sub[y0:y1, x0:x1].astype(np.float32)
        solid = ndimage.binary_closing(sub[..., 3] > 100, iterations=3)
        inside = ndimage.binary_fill_holes(solid)
        if nm == 'mShop':  # カゴの持ち手の中はうめない（上のほうの穴は抜いたまま）
            holes, nh = ndimage.label(inside & ~solid)
            for k in range(1, nh + 1):
                ys = np.nonzero(holes == k)[0]
                if ys.mean() < sub.shape[0] * 0.4:
                    inside[holes == k] = False
        a = sub[..., 3:4] / 255
        rgb = sub[..., :3] * a + 255 * (1 - a)  # すき間は白
        rgb = np.repeat(rgb.min(axis=2, keepdims=True), 3, axis=2)  # 白黒だけにする（ピンクのふちを消す）
        al = np.maximum(sub[..., 3], inside * 255)
        im = Image.fromarray(np.dstack([rgb, al]).astype(np.uint8), 'RGBA')
        im.thumbnail((BW, BH), Image.LANCZOS)
        box = Image.new('RGBA', (BW, BH), (0, 0, 0, 0))
        box.alpha_composite(im, ((BW - im.width) // 2, BH - im.height))
        add(nm, box, 0.5, 0.5)
_menu_icons()

def _plaza_icon():
    """下のメニューの「広場」：噴水の形をこい灰色に、水だけ白くする（ほかのアイコンと同じ箱）"""
    im = SPR['pzFountain'][0]
    a = np.array(im).astype(np.float32)
    water = (a[..., 2] > a[..., 0] + 25) & (a[..., 3] > 100)
    out = np.zeros_like(a)
    out[..., :3] = 42
    out[..., 3] = a[..., 3]
    out[water, :3] = 255
    g = Image.fromarray(out.astype(np.uint8), 'RGBA')
    g.thumbnail((96, 80), Image.LANCZOS)
    box = Image.new('RGBA', (96, 80), (0, 0, 0, 0))
    box.alpha_composite(g, ((96 - g.width) // 2, 80 - g.height))
    add('mPlaza', box, 0.5, 0.5)
_plaza_icon()

def _glyphs():
    """右上の小さなボタンの記号（設定の歯車・音あり・音なし）。こい灰色で描く"""
    import math as _m
    from PIL import ImageDraw
    C = (42, 42, 42, 255)
    N = 256
    def gear():
        im = Image.new('RGBA', (N, N), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
        cx = cy = N / 2
        for k in range(8):
            a = k * _m.pi / 4
            pts = []
            for da, r in ((-0.2, 70), (-0.13, 108), (0.13, 108), (0.2, 70)):
                pts.append((cx + r * _m.cos(a + da), cy + r * _m.sin(a + da)))
            d.polygon(pts, fill=C)
        d.ellipse((cx - 84, cy - 84, cx + 84, cy + 84), fill=C)
        d.ellipse((cx - 36, cy - 36, cx + 36, cy + 36), fill=(0, 0, 0, 0))
        return im
    def speaker(off):
        im = Image.new('RGBA', (N, N), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
        d.polygon([(40, 96), (84, 96), (136, 50), (136, 206), (84, 160), (40, 160)], fill=C)
        if off:
            d.line([(160, 92), (224, 164)], fill=C, width=22)
            d.line([(224, 92), (160, 164)], fill=C, width=22)
        else:
            d.arc((112, 78, 192, 178), -50, 50, fill=C, width=18)
            d.arc((112, 40, 236, 216), -50, 50, fill=C, width=18)
        return im
    for nm, im in (('gGear', gear()), ('gSnd', speaker(False)), ('gSndOff', speaker(True))):
        add(nm, im.resize((72, 72), Image.LANCZOS), 0.5, 0.5)
_glyphs()
SOFT[0] = False
SOFT[0] = False

# ガチャの演出：マシン（4）・カプセル（4色×閉じ/ひび/開き）・エフェクト（2×4）・結果のわく（4）
SOFT[0] = 'unmix'  # むらさきが多いので、マゼンタの色だけをきれいに抜く
grid_cut('gacha/machine.png', 4, 1, ['gmM1', 'gmM2', 'gmM3', 'gmMR'], 220)
grid_cut('gacha/capsules.png', 4, 3, ['gcC1', 'gcC2', 'gcC3', 'gcC4', 'gcK1', 'gcK2', 'gcK3', 'gcK4', 'gcO1', 'gcO2', 'gcO3', 'gcO4'], 110)
grid_cut('gacha/fx.png', 4, 2, ['gfSpark', 'gfRing', 'gfConf', 'gfShoot', 'gfRays', 'gfPetal', 'gfCrown', 'gfBurst'], 110)
grid_cut('gacha/frames.png', 4, 1, ['gfr1', 'gfr2', 'gfr3', 'gfr4'], 170)
grid_cut('gacha/owl.png', 6, 1, ['gOwl1', 'gOwl2', 'gOwl3', 'gOwl4', 'gOwl5', 'gOwl6'], 130)
grid_cut('gacha/rainbow.png', 3, 1, ['gcC5', 'gcK5', 'gcO5'], 130)
grid_cut('gacha/ui_bars.png', 3, 1, ['gBar1', 'gBar2', 'gBar3'], 56)
grid_cut('gacha/ui_buttons.png', 2, 2, ['gBtnT1', 'gBtnT10', 'gBtnD1', 'gBtnD10'], 80)
grid_cut('gacha/ui_icons.png', 4, 1, ['icTicket', 'icDia', 'icMedal', 'icMedalBag'], 64)
grid_cut('gacha/ui_banner.png', 1, 1, ['gBanner'], 380)
for _nm, _im in zip(['gPanel', 'gRib'], split_row('gacha/ui_panel.png')):
    _h = 400 if _nm == 'gPanel' else 90
    add(_nm, _im.resize((max(1, round(_im.width * _h / _im.height)), _h), Image.LANCZOS), 0.5, 0.5)
SOFT[0] = False

# ガチャ演出の大きい文字（太いゴシック。白い字に紺のふち。ゲームの中で色をつける）
import re as _re
from PIL import ImageDraw, ImageFont
_FONT = ImageFont.truetype('assets/fonts/NotoSansJP-Black.ttf', 120)
_cfg = open('rbx/src/config/init.luau', encoding='utf-8').read()
_gp = _cfg[_cfg.index('POOL = {'):_cfg.index('SOON_TO')]
_names = _re.findall(r'name = "([^"]+)"', _gp)
_kinds = {n: k for k, n in _re.findall(r'kind = "(\w+)"[^}]*name = "([^"]+)"', _gp)}
_SAY = ['！？', '！！！', '王冠マシン！', 'お届けものです！', '……', '確定！'] + [n + '！' for n in _names] + [n + ' が仲間に！' for n, k in _kinds.items() if k == 'char']
_saymap = {}
for _i, _t in enumerate(_SAY):
    _bb = _FONT.getbbox(_t, stroke_width=14)
    _im = Image.new('RGBA', (_bb[2] - _bb[0] + 8, _bb[3] - _bb[1] + 8), (0, 0, 0, 0))
    _d = ImageDraw.Draw(_im)
    _d.text((4 - _bb[0], 4 - _bb[1]), _t, font=_FONT, fill=(255, 255, 255, 255), stroke_width=14, stroke_fill=(24, 20, 48, 255))
    _nm = f'sayT{_i + 1}'
    add(_nm, _im.resize((round(_im.width * 0.6), round(_im.height * 0.6)), Image.LANCZOS), 0.5, 0.5)
    _saymap[_t] = _nm
open('rbx/src/shared/SayText.luau', 'w', encoding='utf-8').write('-- 自動生成（tools/build_sprites.py）。ガチャ演出の大きい文字 → 文字の絵の名前\nreturn {\n' + ''.join(f'\t["{k}"] = "{v}",\n' for k, v in _saymap.items()) + '}\n')

# ---- 詰める（高い順に棚に並べる）
def group_of(name):
    if name.startswith('por_'):
        return 'por'
    for ch in ['minato', 'chloe', 'rin', 'serena', 'hanachan', 'surao', 'sanen', 'nqserena', 'kaito'] + SKINS + ENEMY_IDS:
        if name.startswith(ch + '_'):
            return 'ch'
    return 'ui' if name in HUDNAMES else 'st'


HUDNAMES = set()
for nm in list(SPR):
    pass
HUDNAMES = {n for n in SPR if n.startswith('tm') or (n[0] == 'd' and n[1].isupper()) or n[:3] in ('fac', 'fa_', 'rin', 'hea', 'gau', 'sta', 'tim', 'koP', 'coi', 'cdE', 'cdP', 'cdG', 'sou', 'btn') and n not in ('ringRed', 'ringBlue', 'ringYellow', 'soul1', 'soul2', 'coin', 'stars1', 'stars2', 'starburst')}

manifest, rects = {}, {}
for g in ['ch', 'st', 'ui', 'por']:
    items = sorted([n for n in SPR if group_of(n) == g], key=lambda n: -SPR[n][0].height)
    pages = []
    cur = None
    for n in items:
        im = SPR[n][0]
        w, h = im.width + 2, im.height + 2
        placed = False
        for pg in pages:
            if pg['x'] + w > PAGE:
                pg['x'], pg['y'], pg['rh'] = 0, pg['y'] + pg['rh'], 0
            if pg['y'] + h <= PAGE:
                pg['img'].paste(im, (pg['x'] + 1, pg['y'] + 1))
                rects[n] = [f"{g}_{pg['i']}", pg['x'] + 1, pg['y'] + 1, im.width, im.height, round(SPR[n][1], 3), round(SPR[n][2], 3)]
                pg['x'] += w
                pg['rh'] = max(pg['rh'], h)
                placed = True
                break
        if not placed:
            pg = {'i': len(pages), 'img': Image.new('RGBA', (PAGE, PAGE)), 'x': 0, 'y': 0, 'rh': 0}
            pages.append(pg)
            pg['img'].paste(im, (1, 1))
            rects[n] = [f"{g}_{pg['i']}", 1, 1, im.width, im.height, round(SPR[n][1], 3), round(SPR[n][2], 3)]
            pg['x'], pg['rh'] = w, h
    files = []
    for pg in pages:
        fn = f"{g}_{pg['i']}.png"
        # 使った高さまで切る
        used = pg['y'] + pg['rh']
        img = pg['img'].crop((0, 0, PAGE, max(used, 1)))
        img.save(f'{ATL}/{fn}', optimize=True)
        files.append({'file': fn, 'sha': hashlib.sha1(open(f'{ATL}/{fn}', 'rb').read()).hexdigest()})
    manifest[g] = {'files': files}
# 床：2×2 の市松模様（Texture で敷きつめる）
fa = Image.open(f'{RAW}/battle/stage_items.jpg').convert('RGB')
A = fa.crop((72, 72, 216, 216)).resize((128, 128), Image.LANCZOS)
Bt = fa.crop((270, 72, 414, 216)).resize((128, 128), Image.LANCZOS)
fl = Image.new('RGB', (256, 256))
fl.paste(A, (0, 0)); fl.paste(A, (128, 128)); fl.paste(Bt, (128, 0)); fl.paste(Bt, (0, 128))
fl.save(f'{ATL}/floor.png', optimize=True)
manifest['floor'] = {'files': [{'file': 'floor.png', 'sha': hashlib.sha1(open(f'{ATL}/floor.png', 'rb').read()).hexdigest()}]}
for fname, src, ba, bb in [('floor2', 'battle/ch2_extra.png', (446, 516, 706, 773), (800, 516, 1062, 774)), ('floor3', 'battle/ch3_extra.png', (469, 512, 683, 712), (805, 512, 1000, 712)), ('floor4', 'battle/ch4_extra.png', (446, 512, 707, 774), (800, 513, 1062, 774)), ('floor5', 'battle/ch5_extra.png', (465, 551, 687, 774), (782, 552, 1004, 774)), ('floor6', 'battle/ch6_extra.png', (436, 508, 716, 774), (796, 508, 1076, 774)), ('floor7', 'battle/ch7_extra.png', (465, 494, 687, 716), (782, 494, 1004, 716))]:
    fb = Image.open(f'{RAW}/{src}').convert('RGB')
    A = fb.crop(ba).resize((128, 128), Image.LANCZOS)
    Bt = fb.crop(bb).resize((128, 128), Image.LANCZOS)
    fl = Image.new('RGB', (256, 256))
    fl.paste(A, (0, 0)); fl.paste(A, (128, 128)); fl.paste(Bt, (128, 0)); fl.paste(Bt, (0, 128))
    fl.save(f'{ATL}/{fname}.png', optimize=True)
    manifest[fname] = {'files': [{'file': f'{fname}.png', 'sha': hashlib.sha1(open(f'{ATL}/{fname}.png', 'rb').read()).hexdigest()}]}
# 1枚ものの絵：ホームの背景、キャラのアクションイラスト（透過して長辺1024以下）
def single(fn, im):
    im.thumbnail((1024, 1024), Image.LANCZOS)
    im.save(f'{ATL}/{fn}', optimize=True)
    return {'file': fn, 'sha': hashlib.sha1(open(f'{ATL}/{fn}', 'rb').read()).hexdigest()}
big = [single('home_bg.png', Image.open(f'{RAW}/bg/home_yellow.png').convert('RGB'))]
big.append(single('sky_navy.png', Image.new('RGB', (64, 64), (20, 22, 45))))  # 空（起動時に青空が見えないように）
big.append(single('bd_bg.png', Image.open(f'{RAW}/board/bg.png').convert('RGB')))
big.append(single('bg_ch1_night.png', Image.open(f'{RAW}/bg/ch1_alley_night.jpg').convert('RGB')))
big.append(single('bg_ch1_dawn.png', Image.open(f'{RAW}/bg/ch1_alley_dawn.jpg').convert('RGB')))
big.append(single('bg_ch2_night.png', Image.open(f'{RAW}/bg/ch2_arcade_night.png').convert('RGB')))
big.append(single('bg_ch2_after.png', Image.open(f'{RAW}/bg/ch2_arcade_after.png').convert('RGB')))
big.append(single('bg_ch3_night.png', Image.open(f'{RAW}/bg/ch3_harbor_night.png').convert('RGB')))
big.append(single('bg_ch3_after.png', Image.open(f'{RAW}/bg/ch3_harbor_after.png').convert('RGB')))
big.append(single('bg_ch4_night.png', Image.open(f'{RAW}/bg/ch4_hotel_night.png').convert('RGB')))
big.append(single('bg_ch4_after.png', Image.open(f'{RAW}/bg/ch4_hotel_after.png').convert('RGB')))
big.append(single('bg_ch5_night.png', Image.open(f'{RAW}/bg/ch5_server_night.png').convert('RGB')))
big.append(single('bg_ch5_after.png', Image.open(f'{RAW}/bg/ch5_server_after.png').convert('RGB')))
big.append(single('bg_ch6_night.png', Image.open(f'{RAW}/bg/ch6_mansion_night.png').convert('RGB')))
big.append(single('bg_ch6_after.png', Image.open(f'{RAW}/bg/ch6_mansion_after.png').convert('RGB')))
big.append(single('bg_ch7_night.png', Image.open(f'{RAW}/bg/ch7_bridge_night.png').convert('RGB')))
big.append(single('bg_ch7_after.png', Image.open(f'{RAW}/bg/ch7_bridge_after.png').convert('RGB')))
for nm in ['load_start', 'load_vs', 'load_story', 'load_raid']:
    big.append(single(f'{nm}.png', Image.open(f'{RAW}/bg/{nm}.png').convert('RGB')))
for ch in ['minato', 'chloe', 'rin', 'serena', 'hanachan', 'surao', 'sanen', 'nqserena', 'kaito'] + SKINS:
    ac = load(f'{ch}/action.jpg' if os.path.exists(os.path.join(RAW, ch, 'action.jpg')) else f'{ch}/action.png')
    SOFT[0] = ch in ('hanachan', 'sanen', 'nqserena')
    if ch in SKINS or ch in ('hanachan', 'surao', 'sanen', 'nqserena'):  # ふちに線が入っていることがあるので、ふち4pxをマゼンタでぬる
        ac = ac.copy()
        for sl in (np.s_[:4], np.s_[-4:], np.s_[:, :4], np.s_[:, -4:]):
            ac[sl] = (255, 0, 255)
    k = key(ac)
    x0, y0, x1, y1 = tight(k)
    if ch == 'nqserena':  # 光のもやがピンクに残るので、マゼンタを色ごと抜く（切りぬく範囲は今までと同じ）
        k = key_unmix(ac)
    big.append(single(f'act_{ch}.png', Image.fromarray(k[y0:y1, x0:x1], 'RGBA')))
    SOFT[0] = False
big.append(single('g_bg.png', Image.open(f'{RAW}/gacha/bg.png').convert('RGB')))
big.append(single('g_bg_jp.png', Image.open(f'{RAW}/gacha/bg_jp.png').convert('RGB')))
SOFT[0] = 'unmix'
_sk = key(load('gacha/silhouette.png'))
SOFT[0] = False
_x0, _y0, _x1, _y1 = tight(_sk)
big.append(single('g_sil.png', Image.fromarray(_sk[_y0:_y1, _x0:_x1], 'RGBA')))
# 演出の光：なめらかな放射の光（大きくしても荒れないように、絵ではなく計算で作る）
from PIL import ImageFilter
_N = 1024
_yy, _xx = np.mgrid[0:_N, 0:_N].astype(np.float32) - _N / 2
_rr = np.sqrt(_xx ** 2 + _yy ** 2) / (_N / 2)
_th = np.arctan2(_yy, _xx)
_beam = (0.5 + 0.5 * np.cos(_th * 16)) ** 6 * 0.85 + (0.5 + 0.5 * np.cos(_th * 16 + np.pi)) ** 10 * 0.35
_fall = np.clip(1 - _rr, 0, 1) ** 1.3
_core = np.exp(-(_rr / 0.22) ** 2)
_a = np.clip(_beam * _fall + _core * 0.9, 0, 1)
_rays = np.dstack([np.full_like(_a, 255), np.full_like(_a, 255), np.full_like(_a, 255), _a * 255]).astype(np.uint8)
big.append(single('g_rays.png', Image.fromarray(_rays, 'RGBA').filter(ImageFilter.GaussianBlur(2))))
# キャラカードの丸いアイコンボタン（着がえ・強化ボード）
def _round_btn(draw_icon):
    N = 256
    im = Image.new('RGBA', (N, N), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse((6, 6, N - 6, N - 6), fill=(120, 80, 20, 255))
    d.ellipse((16, 16, N - 16, N - 16), fill=(255, 205, 70, 255))
    d.ellipse((28, 28, N - 28, N - 28), fill=(44, 34, 92, 255))
    d.ellipse((28, 28, N - 28, N // 2 + 10), fill=(66, 52, 128, 255))
    d.ellipse((28, 28, N - 28, N - 28), outline=(24, 16, 56, 255), width=6)
    draw_icon(d, N)
    return im.filter(ImageFilter.SMOOTH)
def _ic_shirt(d, N):
    pts = [(78, 82), (108, 70), (128, 86), (148, 70), (178, 82), (204, 118), (178, 134), (168, 122), (168, 190), (88, 190), (88, 122), (78, 134), (52, 118)]
    d.polygon(pts, fill=(255, 255, 255, 255), outline=(24, 16, 56, 255))
    d.line(pts + [pts[0]], fill=(24, 16, 56, 255), width=7, joint='curve')
    d.line([(108, 70), (128, 96), (148, 70)], fill=(24, 16, 56, 255), width=6, joint='curve')
def _ic_board(d, N):
    nodes = [(128, 74), (80, 128), (176, 128), (128, 182)]
    for a, b in [(0, 1), (0, 2), (1, 3), (2, 3), (0, 3)]:
        d.line([nodes[a], nodes[b]], fill=(255, 225, 120, 255), width=12)
    for i, (x, y) in enumerate(nodes):
        r = 26 if i == 0 else 20
        d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 255, 255, 255) if i else (255, 205, 70, 255), outline=(24, 16, 56, 255), width=6)
def _ic_from(half):
    _src = Image.open(f'{RAW}/ui/icons_card.png').convert('RGB')
    _w = _src.width // 2
    g = Image.fromarray(key_unmix2(np.array(_src.crop((half * _w, 0, half * _w + _w, _src.height)))), 'RGBA')
    g = g.crop(tight(np.array(g)))
    N = 256
    im = Image.new('RGBA', (N, N), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse((4, 4, N - 4, N - 4), fill=(110, 70, 20, 255))
    d.ellipse((12, 12, N - 12, N - 12), fill=(255, 205, 70, 255))
    d.ellipse((24, 24, N - 24, N - 24), fill=(28, 20, 60, 255))
    d.ellipse((31, 31, N - 31, N - 31), fill=(100, 82, 172, 255))  # 中は少し明るく（紺のふちどりが見えるように）
    d.ellipse((52, 40, N - 52, 120), fill=(126, 108, 198, 255))
    im = im.filter(ImageFilter.SMOOTH)
    g.thumbnail((150, 150), Image.LANCZOS)
    im.alpha_composite(g, ((256 - g.width) // 2, (256 - g.height) // 2 + 2))
    return im
big.append(single('btnSkin.png', _ic_from(0)))
big.append(single('btnBoard.png', _ic_from(1)))
# 下のメニューのタブ板（ななめの板・黒ふち・下半分に網点）
def _tab_plate(fill, dot, hi):
    W, H, SL, P = 300, 132, 24, 10
    im = Image.new('RGBA', (W + P * 2 + 8, H + P * 2 + 8), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    poly = lambda ox, oy: [(P + SL + ox, P + oy), (P + W + ox, P + oy), (P + W - SL + ox, P + H + oy), (P + ox, P + H + oy)]
    d.polygon(poly(7, 7), fill=(0, 0, 0, 255))
    d.polygon(poly(0, 0), fill=fill)
    m = Image.new('L', im.size, 0)
    ImageDraw.Draw(m).polygon(poly(0, 0), fill=255)
    dots = Image.new('RGBA', im.size, (0, 0, 0, 0))
    dd = ImageDraw.Draw(dots)
    for y in range(P + H // 2, P + H, 9):
        r = 1 + 3 * (y - P - H // 2) / (H / 2)
        for x in range(P, P + W, 9):
            xo = x + (4 if (y // 9) % 2 else 0)
            dd.ellipse((xo - r, y - r, xo + r, y + r), fill=dot)
    im.paste(dots, (0, 0), Image.composite(dots, Image.new('RGBA', im.size, (0, 0, 0, 0)), m).split()[3])
    if hi:
        d.line([(P + SL + 10, P + 9), (P + W - 6, P + 9)], fill=(255, 255, 255, 255), width=5)
    d.line(poly(0, 0) + [poly(0, 0)[0]], fill=(0, 0, 0, 255), width=8, joint='curve')
    return im
big.append(single('tabPlate.png', _tab_plate((246, 241, 228, 255), (222, 214, 196, 255), False)))
big.append(single('tabPlateOn.png', _tab_plate((255, 212, 30, 255), (240, 170, 20, 255), True)))
# ホームの大きなボタンの絵（ボタンの形に合わせて切りぬく）
def _hb(fn, ratio, cy):
    im = Image.open(f'{RAW}/home/{fn}.png').convert('RGB')
    w, h = im.size
    if w / h > ratio:
        nw = round(h * ratio)
        return im.crop(((w - nw) // 2, 0, (w - nw) // 2 + nw, h))
    nh = round(w / ratio)
    y0 = max(0, min(h - nh, round(h * cy - nh / 2)))
    return im.crop((0, y0, w, y0 + nh))
big.append(single('hb_battle.png', _hb('battle', 2.9, 0.4)))
big.append(single('hb_story.png', _hb('story', 1.55, 0.5)))
big.append(single('hb_raid.png', _hb('raid', 1.55, 0.5)))
big.append(single('pz_floor.png', Image.open(f'{RAW}/plaza/floor.png').convert('RGB').resize((512, 512), Image.LANCZOS)))  # 広場の床
# 大当たり確定のシルエット：立ち絵の形を夜の色でぬりつぶし、金のふちどりと後光をつける
_act = Image.open(f'{ATL}/act_nqserena.png').convert('RGBA')
_al = _act.split()[3].point(lambda v: 255 if v > 90 else 0)
_pad = 60
_W2, _H2 = _act.width + _pad * 2, _act.height + _pad * 2
_mask = Image.new('L', (_W2, _H2), 0)
_mask.paste(_al, (_pad, _pad))
_mask = _mask.filter(ImageFilter.MinFilter(9)).filter(ImageFilter.MaxFilter(9))  # 小さいキラキラは消して、体の形だけにする
_rim = _mask.filter(ImageFilter.MaxFilter(9))
_glow = _mask.filter(ImageFilter.MaxFilter(15)).filter(ImageFilter.GaussianBlur(18))
_sil = Image.new('RGBA', (_W2, _H2), (0, 0, 0, 0))
_sil.paste(Image.new('RGBA', (_W2, _H2), (255, 200, 80, 255)), (0, 0), _glow)
_sil.paste(Image.new('RGBA', (_W2, _H2), (255, 225, 120, 255)), (0, 0), _rim)
_sil.paste(Image.new('RGBA', (_W2, _H2), (28, 14, 48, 255)), (0, 0), _mask)
big.append(single('g_sil2.png', _sil))

# ピックアップの絵：満月の背景＋立ち絵を組み合わせる（絵を新しく作らない）
def _fit_h(im, h):
    return im.resize((max(1, round(im.width * h / im.height)), h), Image.LANCZOS)
def _shade(im, k):
    a = np.array(im).astype(np.float32)
    a[..., :3] *= k
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA')
_bgk = Image.open(f'{RAW}/gacha/bg_jp.png').convert('RGBA').resize((1344, 756), Image.LANCZOS).crop((168, 0, 1176, 756))  # 4:3（ガチャ画面のわくに合わせる）
_nq = Image.open(f'{ATL}/act_nqserena.png').convert('RGBA')
_ka = Image.open(f'{ATL}/act_kaito.png').convert('RGBA')
_kv = _bgk.copy()
_k2 = _fit_h(_ka, 600)
_kv.alpha_composite(_shade(_k2, 0.92), (1008 - _k2.width + 10, 20))
_n2 = _fit_h(_nq, 560)
_kv.alpha_composite(_n2, (-10, 60))
for _i, (_cx, _cy, _cs) in enumerate([(560, 540, 60), (630, 500, 46), (965, 90, 40), (50, 60, 44)]):
    _c = SPR[['gcC3', 'gcC4', 'gcC3', 'gcC4'][_i]][0]
    _kv.alpha_composite(_fit_h(_c, _cs), (_cx - _cs // 2, _cy - _cs // 2))
big.append(single('g_kv.png', _kv.convert('RGB')))
# ステップアップの絵：5つのカプセルが階段のように上がっていき、右にクイーンセレナ
_st = _shade(_bgk, 0.8)
for _i in range(5):
    _c = SPR[['gcC1', 'gcC2', 'gcC3', 'gcC4', 'gcC5'][_i]][0]
    _cs = 76 + _i * 12
    _x, _y = 30 + _i * 95, 560 - _i * 100
    _st.alpha_composite(_fit_h(_c, _cs), (_x, _y - _cs))
_n3 = _fit_h(_nq, 520)
_st.alpha_composite(_n3, (1008 - _n3.width + 30, 60))
big.append(single('g_kv_step.png', _st.convert('RGB')))
manifest['big'] = {'files': big}
json.dump(manifest, open(f'{ATL}/manifest.json', 'w'), indent=1)
for a_, t_ in ALIAS.items():
    rects[a_] = rects[t_]
json.dump(rects, open(f'{ATL}/rects.json', 'w'), indent=0)
print({g: len(m['files']) for g, m in manifest.items()}, len(rects), 'sprites')
