"""服に 貼る もよう：ハチの巣・色ガラスの 板・すそ・光輪・星の スカート（tex/ に 書き出す）
python3 tileart.py"""
import math, os, random
from PIL import Image, ImageDraw, ImageFilter
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'tex'); hx = lambda h: tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)); mix = lambda a, b, t: tuple(int(p + (q - p) * t) for p, q in zip(a, b))
SS = 2


def save(im, n, w, h): im.resize((w, h), Image.LANCZOS).save(f'{D}/{n}.png', optimize=True)


def hexa(n, bg, bg2, ln, w=5, cells=4):
    """くりかえせる 六角形：1まいに よこ cells 列"""
    W = 512 * SS; r = W / cells / 1.5; h = math.sqrt(3) * r; rows = round(W / h); h = W / rows; im = Image.new('RGB', (W, W), hx(bg)); d = ImageDraw.Draw(im); rnd = random.Random(4)
    for c in range(-1, cells + 2):
        for q in range(-1, rows + 2):
            x, y = c * 1.5 * r, (q + (.5 if c % 2 else 0)) * h; P = [(x + r * math.cos(math.radians(60 * i)), y + h / 2 * (0 if i % 3 == 0 else 1 if i < 3 else -1)) for i in range(6)]; k = random.Random((c % cells) * 31 + q % rows * 7).random(); d.polygon(P, fill=mix(hx(bg), hx(bg2), k)); d.line(P + P[:1], fill=hx(ln), width=w * SS)
    save(im, n, 512, 512)


COL = dict(b=('2f6fd8', '8fd0ff'), c=('27a9d6', 'b6f4ff'), g=('1f9e63', '9df0bc'), y=('e0a020', 'ffe89a'), r=('c62a2e', 'ff9a84'))


def cell(im, P, k, seed):
    """色ガラス 1まい：明るい むら"""
    a, b = map(hx, COL[k]); m = Image.new('L', im.size, 0); ImageDraw.Draw(m).polygon(P, fill=255); rnd = random.Random(seed); bb = m.getbbox()
    if not bb: return
    x0, y0, x1, y1 = bb
    t = Image.new('RGB', im.size, mix(a, b, .28)); d = ImageDraw.Draw(t)
    for _ in range(3): q = [(rnd.uniform(x0, x1), rnd.uniform(y0, y1)) for _ in range(3)]; d.polygon(q, fill=mix(a, b, rnd.random() * .9))
    im.paste(t.filter(ImageFilter.GaussianBlur(1.5 * SS)), (0, 0), m)


def glass(n, W, H, cells, lead=5, edge='c9a04a', ew=12, bg='1a2030', rim=True):
    im = Image.new('RGB', (W * SS, H * SS), hx(bg)); L = [([(x * W * SS, y * H * SS) for x, y in P], k) for P, k in cells]
    for i, (P, k) in enumerate(L): cell(im, P, k, i)
    d = ImageDraw.Draw(im)
    for P, k in L: d.line(P + P[:2], fill=hx('1c2233'), width=lead * SS, joint='curve')
    if rim:
        for y in ((ew / 2) * SS, (H - ew / 2) * SS): d.line([(0, y), (W * SS, y)], fill=hx(edge), width=ew * SS); d.line([(0, y - ew * .2 * SS), (W * SS, y - ew * .2 * SS)], fill=hx('ffe9a8'), width=max(1, int(ew * .25)) * SS)
    save(im, n, W, H)


def lattice(nx, ny, seq):
    """ひしがた ＋ すきまの 三角"""
    C = []; k = 0
    for j in range(ny):
        for i in range(nx + 1):
            x, y, a, b = (i + (.5 if j % 2 else 0)) / nx, (j + .5) / ny * 1.0, .5 / nx, 1 / ny; C.append(([(x - a, y), (x, y - b), (x + a, y), (x, y + b)], seq[(i * 2 + j * 3) % len(seq)]))
    return C


def stars(n):
    """スカート：上が 濃い 紺、すそに 銀の 星と 2本の 線"""
    W, H = 512 * SS, 256 * SS; im = Image.new('RGB', (W, H)); d = ImageDraw.Draw(im)
    for y in range(H): d.line([(0, y), (W, y)], fill=mix(hx('1b1c38'), hx('39478f'), (y / H) ** 1.3))
    def st(x, y, r, c):
        P = [(x + math.sin(math.pi * i / 5) * r * (1 if i % 2 == 0 else .46), y - math.cos(math.pi * i / 5) * r * (1 if i % 2 == 0 else .46)) for i in range(10)]
        for q in (-W, 0, W): d.polygon([(a + q, b) for a, b in P], fill=c)
    rnd = random.Random(5)
    for _ in range(110): x, y = rnd.random() * W, H * (.2 + .6 * rnd.random()); r = SS * rnd.choice((1, 1, 1.6)); d.ellipse([x - r, y - r, x + r, y + r], fill=hx('c8d4f8'))
    for i in range(4): st((i + .5) * W / 4, H * .64, 30 * SS, hx('e6ecfa')); st((i + 1) * W / 4, H * .42, 14 * SS, hx('aebbe8'))
    for y, w in ((.86, 8), (.94, 4)): d.line([(0, H * y), (W, H * y)], fill=hx('dfe5f2'), width=w * SS)
    save(im, n, 512, 256)


def glit(n, a, b):
    """きらきらの りぼん"""
    W = 256 * SS; im = Image.new('RGB', (W, W)); d = ImageDraw.Draw(im); rnd = random.Random(8)
    for y in range(W): d.line([(0, y), (W, y)], fill=mix(hx(a), hx(b), y / W))
    for _ in range(420): x, y = rnd.random() * W, rnd.random() * W; r = SS * rnd.choice((.7, .7, 1.1, 1.8)); d.ellipse([x - r, y - r, x + r, y + r], fill=rnd.choice((hx('ffffff'), hx('ffffff'), hx('8f9cc8'))))
    save(im, n, 256, 256)


if __name__ == '__main__':
    hexa('hex', '17161a', '26242a', 'c8922c', 7, 4); hexa('hexa', 'b0660c', 'ffc648', '7a4408', 8, 2)
    glass('hem', 512, 128, lattice(4, 1, 'bgcby') + [([(i / 4 - .06, 0), (i / 4 + .06, 0), (i / 4, .2)], 'r') for i in range(1, 4)], ew=14)
    glass('panel', 256, 256, lattice(3, 4, 'gybcrg'), rim=False, lead=6)
    glass('cool', 256, 256, lattice(2, 3, 'bcgbgc'), rim=False, lead=6)
    glass('warm', 256, 256, lattice(2, 3, 'yrygyb'), rim=False, lead=6)
    glass('halo', 1024, 64, [([(i / 32, .1), ((i + 1) / 32, .1), ((i + 1) / 32, .9), (i / 32, .9)], 'bcgyrgcy'[i % 8]) for i in range(32)], ew=9, edge='b9c2d0', lead=5)
    stars('skirt'); glit('glit', 'f4f7ff', 'a9b6d8')
