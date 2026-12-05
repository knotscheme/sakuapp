"""アイコンの切り抜きの汚れを直す（1回だけ使う手直し。もとの絵にかける：2回かけるとダイヤの上が削れすぎるので、やり直すときは git で元に戻してから）。
使い方: python3 -I tools/icon_clean.py
- gem：上にのっていた濃い紺のふた（3段）と、下の先にのびた黒いしっぽを消して、縁取りをつけ直す
- medal_1〜3：リボンのすきまの濃い紺（灰色・赤のつぶまじり）を抜いてすき間にし、縁取りをつけ直す
- lumina_face：下のはしに残ったピンク（背景のにじみ）を消して、縁取りをつけ直す"""
import numpy as np
from PIL import Image

D = 'rbx/assets/icon/'


def load(n):
    return np.array(Image.open(D + n + '.png').convert('RGBA')).astype(int)


def save(n, a):
    Image.fromarray(a.clip(0, 255).astype(np.uint8), 'RGBA').save(D + n + '.png')


def lum(a):
    return a[..., :3].sum(-1) / 3


def reoutline(a, col, body):
    """body（縁取り以外の中身）のまわり1ドットだけを縁取りにし、それ以外の縁取りは消す"""
    H, W = body.shape
    out = np.zeros_like(a)
    out[body] = a[body]
    for y in range(H):
        for x in range(W):
            if body[y, x]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                xx, yy = x + dx, y + dy
                if 0 <= xx < W and 0 <= yy < H and body[yy, xx]:
                    out[y, x] = col
                    break
    return out


# ダイヤ
a = load('gem')
col = (24, 26, 48, 255)
body = (a[..., 3] > 0) & (lum(a) > 0x40)
H = a.shape[0]
ys = np.nonzero(body.any(1))[0]
body[:ys.min() + 0] &= True
body[:4] = False  # ふた
# しっぽ：中身の幅が 1〜2 ドットになったら、そこから下は先っぽ 1 ドットだけ残す
for y in range(H):
    xs = np.nonzero(body[y])[0]
    if y > H * 0.7 and len(xs) <= 1:
        body[y:] = False
        break
save('gem', reoutline(a, col, body))

# メダル
for n in ('medal_1', 'medal_2', 'medal_3'):
    a = load(n)
    oc = np.array((33, 33, 33, 255))
    H, W = a.shape[:2]
    L = lum(a)
    for _ in range(2):
        for y in range(0, 12):
            for x in range(1, W - 1):
                if a[y, x, 3] == 0 or L[y, x] > 0x70:
                    continue
                nb = [L[yy, xx] for yy in (y - 1, y, y + 1) for xx in (x - 1, x, x + 1) if 0 <= yy < H and (yy, xx) != (y, x) and a[yy, xx, 3]]
                if sum(1 for v in nb if v < 0x25) >= 5:
                    a[y, x] = oc
                    L[y, x] = 0x21
    # リボンのあいだの濃い紺は抜いて（すき間にする）、縁取りをつけ直す
    body = (a[..., 3] > 0) & (L > 0x28)
    save(n, reoutline(a, (33, 22, 48, 255), body))

# ルミナの顔
a = load('lumina_face')
r, g, b = a[..., 0], a[..., 1], a[..., 2]
pink = (r > 0xd8) & (b > 0xd8) & (g < 0xd8)
body = (a[..., 3] > 0) & (lum(a) > 0x18) & ~pink
save('lumina_face', reoutline(a, (16, 0, 16, 255), body))
print('ok')
