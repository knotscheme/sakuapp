"""UI 用の小さなドット絵アイコンを描く（絵文字の代わり）。
使い方: python3 -I tools/ui_icons.py  → rbx/assets/icon/<name>.png（32×32）
しくみ：図形を 8 倍の大きさで描いてから 32×32 のドットに落とし、
上の縁を明るく・下の縁を暗く、まわりに 1 ドットの濃い縁取りをつける（ほかのアイコンと同じ絵柄）。"""
import os
from PIL import Image, ImageDraw

N, K = 32, 8
S = N * K
OUT = 'rbx/assets/icon'
LINE = (24, 16, 30, 255)


def hexc(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def mix(c, t, k):
    return tuple(round(c[i] + (t[i] - c[i]) * k) for i in range(3)) + (255,)


class Icon:
    def __init__(self):
        self.layers = []  # (mask 32×32, color, shade)

    def layer(self, col, draw, shade=True):
        m = Image.new('L', (S, S), 0)
        draw(ImageDraw.Draw(m))
        m = m.resize((N, N), Image.BOX).point(lambda v: 255 if v >= 110 else 0)
        self.layers.append((m, hexc(col), shade))

    def render(self, name):
        im = Image.new('RGBA', (N, N), (0, 0, 0, 0))
        own = [[-1] * N for _ in range(N)]
        for li, (m, col, sh) in enumerate(self.layers):
            px = m.load()
            for y in range(N):
                for x in range(N):
                    if px[x, y]:
                        own[y][x] = li
        for y in range(N):
            for x in range(N):
                li = own[y][x]
                if li < 0:
                    continue
                _, col, sh = self.layers[li]
                c = col
                if sh:
                    up = own[y - 1][x] if y > 0 else -1
                    dn = own[y + 1][x] if y < N - 1 else -1
                    lf = own[y][x - 1] if x > 0 else -1
                    rt = own[y][x + 1] if x < N - 1 else -1
                    if up != li or lf != li:
                        c = mix(col, (255, 255, 255), 0.38)
                    elif dn != li or rt != li:
                        c = mix(col, (0, 0, 0), 0.32)
                im.putpixel((x, y), c)
        # 縁取り（透明で、となりに色があるところ）
        out = im.copy()
        a = im.load()
        for y in range(N):
            for x in range(N):
                if a[x, y][3]:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    xx, yy = x + dx, y + dy
                    if 0 <= xx < N and 0 <= yy < N and a[xx, yy][3]:
                        out.putpixel((x, y), LINE)
                        break
        out.save(os.path.join(OUT, name + '.png'))


def P(*pts):
    return [(x * K, y * K) for x, y in pts]


def R(x0, y0, x1, y1):
    return [x0 * K, y0 * K, x1 * K, y1 * K]


# 鍵
i = Icon()
i.layer('#b8c0d0', lambda d: d.arc(R(9, 3, 23, 19), 180, 360, fill=255, width=3 * K) or d.rectangle(R(9, 10, 12, 16), fill=255) or d.rectangle(R(20, 10, 23, 16), fill=255))
i.layer('#f2b632', lambda d: d.rounded_rectangle(R(6, 14, 26, 29), radius=2 * K, fill=255))
i.layer('#5a3a12', lambda d: d.ellipse(R(14, 18, 18, 22), fill=255) or d.rectangle(R(15, 21, 17, 25), fill=255), shade=False)
i.render('lock')

# チェック
i = Icon()
i.layer('#52d273', lambda d: d.line(P((5, 17), (12, 24), (27, 7)), fill=255, width=6 * K, joint='curve'))
i.render('check')

# 音符
i = Icon()
i.layer('#ffd84a', lambda d: d.ellipse(R(4, 20, 13, 28), fill=255) or d.ellipse(R(17, 17, 26, 25), fill=255) or d.rectangle(R(10, 6, 13, 24), fill=255) or d.rectangle(R(23, 3, 26, 21), fill=255) or d.polygon(P((10, 6), (26, 2), (26, 8), (10, 12)), fill=255))
i.render('note')

# しずく
i = Icon()
i.layer('#4fb8ff', lambda d: d.ellipse(R(6, 12, 26, 30), fill=255) or d.polygon(P((16, 1), (7.5, 18), (24.5, 18)), fill=255))
i.layer('#d8f4ff', lambda d: d.ellipse(R(10, 17, 14, 23), fill=255), shade=False)
i.render('drop')


# メダル（金・銀・銅）
def medal(name, col, rib):
    i = Icon()
    i.layer(rib, lambda d: d.polygon(P((8, 1), (14, 1), (18, 12), (12, 12)), fill=255) or d.polygon(P((24, 1), (18, 1), (14, 12), (20, 12)), fill=255))
    i.layer(col, lambda d: d.ellipse(R(5, 10, 27, 31), fill=255))
    i.layer('#%02x%02x%02x' % mix(hexc(col), (255, 255, 255), 0.45)[:3], lambda d: d.polygon(P((16, 14), (18, 19), (23, 19.5), (19, 23), (20.5, 28), (16, 25), (11.5, 28), (13, 23), (9, 19.5), (14, 19)), fill=255), shade=False)
    i.render(name)


medal('medal_1', '#f2b632', '#e2484f')
medal('medal_2', '#c3cbd8', '#4f7fe2')
medal('medal_3', '#d0864a', '#3fae6a')

# もみの木
i = Icon()
i.layer('#7a4a24', lambda d: d.rectangle(R(13, 25, 19, 30), fill=255))
i.layer('#2f9e55', lambda d: d.polygon(P((16, 3), (7, 14), (25, 14)), fill=255) or d.polygon(P((16, 8), (5, 21), (27, 21)), fill=255) or d.polygon(P((16, 13), (3, 27), (29, 27)), fill=255))
i.layer('#ffd84a', lambda d: d.polygon(P((16, 0), (17.5, 3), (16, 5), (14.5, 3)), fill=255), shade=False)
i.layer('#e2484f', lambda d: d.ellipse(R(10, 16, 13, 19), fill=255) or d.ellipse(R(19, 21, 22, 24), fill=255) or d.ellipse(R(14, 9, 17, 12), fill=255), shade=False)
i.render('tree')

# 指さし（上向き。下向きは回して使う）：人さし指は左寄せ、右に折った指のすじ
i = Icon()
i.layer('#ffd2a8', lambda d: d.rounded_rectangle(R(8, 1, 14, 18), radius=3 * K, fill=255) or d.rounded_rectangle(R(8, 13, 27, 28), radius=4 * K, fill=255) or d.polygon(P((8, 16), (3, 20), (5, 24), (10, 22)), fill=255))
i.layer('#d89468', lambda d: [d.line(P((14, y), (25, y)), fill=255, width=K) for y in (17, 21, 25)], shade=False)
i.layer('#4f7fe2', lambda d: d.rectangle(R(10, 27, 25, 31), fill=255))
i.render('hand')

# トロフィー
i = Icon()
i.layer('#f2b632', lambda d: d.arc(R(1, 5, 12, 17), 90, 270, fill=255, width=2 * K) or d.arc(R(20, 5, 31, 17), 270, 90, fill=255, width=2 * K) or d.pieslice(R(6, -6, 26, 20), 0, 180, fill=255) or d.rectangle(R(6, 3, 26, 7), fill=255) or d.rectangle(R(14, 19, 18, 25), fill=255))
i.layer('#8a5a2a', lambda d: d.rectangle(R(9, 25, 23, 30), fill=255))
i.layer('#fff1a8', lambda d: d.rectangle(R(10, 6, 12, 12), fill=255), shade=False)
i.render('trophy')

# ふきだし
i = Icon()
i.layer('#f4f6ff', lambda d: d.rounded_rectangle(R(2, 4, 30, 23), radius=6 * K, fill=255) or d.polygon(P((8, 21), (7, 29), (15, 22)), fill=255))
i.layer('#4a5470', lambda d: [d.rectangle(R(x, 12, x + 4, 16), fill=255) for x in (7, 14, 21)], shade=False)
i.render('talk')

# とびら
i = Icon()
i.layer('#8a5a2a', lambda d: d.rounded_rectangle(R(6, 2, 26, 31), radius=8 * K, fill=255))
i.layer('#b87a3e', lambda d: d.rounded_rectangle(R(9, 5, 23, 31), radius=6 * K, fill=255))
i.layer('#ffd84a', lambda d: d.ellipse(R(18, 16, 21, 19), fill=255), shade=False)
i.render('door')

# 噴水：上の皿から水が左右にこぼれ、下の池に落ちる
i = Icon()
i.layer('#9fe2ff', lambda d: d.rectangle(R(14, 0, 18, 9), fill=255) or d.arc(R(3, 6, 15, 30), 180, 270, fill=255, width=2 * K) or d.arc(R(17, 6, 29, 30), 270, 360, fill=255, width=2 * K))
i.layer('#c3cbd8', lambda d: d.polygon(P((8, 9), (24, 9), (20, 13), (12, 13)), fill=255) or d.rectangle(R(14, 13, 18, 22), fill=255) or d.rounded_rectangle(R(1, 21, 31, 30), radius=2 * K, fill=255))
i.layer('#4fb8ff', lambda d: d.rectangle(R(4, 22, 28, 25), fill=255), shade=False)
i.layer('#e8f8ff', lambda d: d.rectangle(R(7, 22, 10, 23), fill=255) or d.rectangle(R(20, 23, 24, 24), fill=255), shade=False)
i.render('fountain')
print('ok')
