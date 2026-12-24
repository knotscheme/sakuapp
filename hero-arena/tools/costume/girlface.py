"""女の子の 顔の 絵を えがく（正面から うつして 顔に やきこむ）。横 x -.55〜.55、たて y 1.0〜2.3"""
from PIL import Image, ImageDraw, ImageFilter, ImageChops
import math
W, H = 1760, 2080; X = lambda x: (x + .55) / 1.1 * W; Y = lambda y: (2.3 - y) / 1.3 * H
hx = lambda h: tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
mix = lambda a, b, t: tuple(int(p + (q - p) * max(0, min(1, t))) for p, q in zip(a, b))


def curve(P, m=14):
    Q = []
    for i in range(len(P) - 1):
        a, b, c, d = P[max(0, i - 1)], P[i], P[i + 1], P[min(len(P) - 1, i + 2)]
        for j in range(m): t = j / m; Q.append(tuple(.5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * t ** 3) for k in (0, 1)))
    return Q + [P[-1]]


def draw(path, o):
    skin, sh, line = hx(o.get('skin', 'ffdfc8')), hx(o.get('shade', 'f2ad90')), hx(o['line']); im = Image.new('RGB', (W, H), skin)
    def layer(fn, blur=0, a=255):
        nonlocal im
        m = Image.new('L', (W, H), 0); col = fn(ImageDraw.Draw(m)); m = m.filter(ImageFilter.GaussianBlur(blur)) if blur else m; m = m.point(lambda v: v * a // 255); im = Image.composite(col if isinstance(col, Image.Image) else Image.new('RGB', (W, H), col), im, m)
    pt = lambda P: [(X(x), Y(y)) for x, y in P]
    def poly(P, col, blur=1.2, a=255): layer(lambda d: (d.polygon(pt(P), fill=255), col)[1], blur, a)
    def stroke(P, w, col, blur=1.2, a=255):   # w … 太さの ならび
        Q = curve(P); n = len(Q) - 1; A, B = [], []
        for i, (x, y) in enumerate(Q):
            x0, y0 = Q[max(0, i - 1)]; x1, y1 = Q[min(n, i + 1)]; l = math.hypot(x1 - x0, y1 - y0) or 1; t = i / n * (len(w) - 1); j = min(len(w) - 2, int(t)); r = w[j] + (w[j + 1] - w[j]) * (t - j); A.append((x - (y1 - y0) / l * r, y + (x1 - x0) / l * r)); B.append((x + (y1 - y0) / l * r, y - (x1 - x0) / l * r))
        poly(A + B[::-1], col, blur, a)
    ell = lambda cx, cy, rx, ry, n=60: [(cx + rx * math.cos(i / n * math.tau), cy + ry * math.sin(i / n * math.tau)) for i in range(n)]
    # おでこの 髪の かげ・あごの かげ
    poly([(-.6, 2.4), (.6, 2.4), (.6, 1.78), (.3, 1.86), (0, 1.84), (-.3, 1.86), (-.6, 1.78)], sh, 40, 130); poly([(-.55, 1.0), (.55, 1.0), (.55, 1.08), (.0, 1.1), (-.55, 1.08)], sh, 24, 80)
    for s in (1, -1):
        poly(ell(s * .33, 1.335, .13, .06), hx(o.get('blush', 'ff8f8f')), 34, 175)
        for k in (-1, 0, 1): stroke([(s * .315 + k * .035 - .012, 1.32), (s * .315 + k * .035 + .012, 1.355)], [.002, .004, .002], hx(o.get('bl2', 'ff7d80')), 1.5, 150)
        c, y0 = s * .275, 1.5; E = lambda P: [(c + s * a * 1.02, y0 + b * .86) for a, b in P]
        if o.get('wink') == s:
            stroke(E([(-.13, -.05), (-.06, .02), (.03, .03), (.11, -.02), (.17, -.09)]), [.004, .015, .018, .017, .004], line); stroke(E([(.13, -.03), (.2, -.04)]), [.01, .001], line); stroke(E([(.1, .0), (.17, .02)]), [.01, .001], line)
        else:
            up = curve(E([(-.128, .045), (-.085, .135), (0, .172), (.085, .15), (.142, .06)])); lo = curve(E([(.142, .06), (.128, -.075), (.055, -.15), (-.045, -.152), (-.11, -.08), (-.128, .045)])); white = up + lo
            poly(white, hx('fffdfb')); mk = Image.new('L', (W, H), 0); ImageDraw.Draw(mk).polygon(pt(white), fill=255)
            def iris(P, col, blur=1.2, a=255):
                nonlocal im
                b = im.copy(); poly(P, col, blur, a); im = Image.composite(im, b, mk)
            ix, iy, rx, ry = c + s * .004, y0 + .006, .116, .136; i0, i1, i2 = hx(o['i0']), hx(o['i1']), hx(o['i2'])
            iris(ell(ix, iy, rx, ry), mix(i0, line, .55))
            for k in range(28): t = k / 27; iris([p for p in ell(ix, iy, rx * .92, ry * .93, 90) if p[1] < iy + ry * (.95 - 1.7 * t)], mix(i0, i1, t * 1.25), 3)
            iris(ell(ix, iy - ry * .5, rx * .66, ry * .34), i2, 12, 235); iris(ell(ix, iy + .005, rx * .42, ry * .44), mix(i0, line, .75), 3); iris([(ix - .2, iy + .3), (ix + .2, iy + .3), (ix + .2, y0 + .1), (ix, y0 + .125), (ix - .2, y0 + .1)], mix(line, i0, .3), 12, 170)
            iris(ell(ix + .042, iy + .068, .034, .044), (255, 255, 255), 1.5); iris(ell(ix - .045, iy - .07, .02, .024), (255, 255, 255), 1.5); iris(ell(ix + .05, iy - .045, .01, .012), (255, 255, 255), 1.5)
            stroke(E([(-.138, .03), (-.09, .138), (0, .18), (.09, .158), (.15, .065), (.205, .045)]), [.004, .014, .019, .021, .019, .001], line)
            for a, b, q, r in ((.115, .125, .19, .165), (.145, .085, .222, .1), (.07, .165, .125, .222)): stroke(E([(a, b), ((a + q) / 2 + .008, (b + r) / 2 - .006), (q, r)]), [.012, .007, .001], line)
            stroke(E([(-.085, .205), (0, .232), (.085, .212), (.14, .15)]), [.001, .004, .004, .001], mix(line, sh, .45), 1.5); stroke(E([(-.05, -.158), (.04, -.16), (.115, -.1), (.14, -.01)]), [.001, .005, .008, .003], line, 1.5, 220)
        stroke([(c - s * .1, y0 + .235), (c + s * .0, y0 + .262), (c + s * .13, y0 + .235)], [.004, .011, .002], hx(o['brow']))
    stroke([(-.008, 1.388), (.0, 1.382), (.008, 1.388)], [.001, .003, .001], hx('e08f7c'), 2, 160)
    def m(P, q=.72, y=1.31): return [(x * q, y + (v - 1.28) * q) for x, v in P]
    if o.get('mouth') == 'open':
        poly(curve(m([(-.095, 1.29), (-.045, 1.277), (0, 1.28), (.045, 1.277), (.095, 1.29)])) + curve(m([(.095, 1.29), (.065, 1.215), (0, 1.185), (-.065, 1.215), (-.095, 1.29)])), hx('a8323e')); poly(m(ell(0, 1.207, .045, .022)), hx('ff8f8c'), 3); stroke(m([(-.108, 1.298), (-.045, 1.277), (0, 1.28), (.045, 1.277), (.108, 1.298)]), [.002, .004, .004, .004, .002], line)
    else: stroke(m([(-.058, 1.29), (-.025, 1.273), (0, 1.278), (.025, 1.273), (.058, 1.29)], .8), [.001, .004, .003, .004, .001], hx(o.get('lip', 'b0485a'))); poly(m(ell(0, 1.243, .03, .008)), hx(o.get('lip2', 'f4a596')), 5, 200 if 'lip2' in o else 150)
    if o.get('glass'):   # 鏡の はだ：ななめの うつりこみ（目より 上と ほお だけ）
        for x0, w_, a_ in ((-.62, .13, 150), (-.42, .04, 110), (.2, .09, 90)): poly([(x0, 1.0), (x0 + w_, 1.0), (x0 + w_ + .62, 2.3), (x0 + .62, 2.3)], hx(o['glass']), 7, 0 if False else a_ // 2)
    im.resize((W // 2, H // 2), Image.LANCZOS).save(path)


FACES = {
    'melody': dict(line='4a2418', i0='a8560a', i1='ffc83c', i2='fff2a0', brow='c07434', mouth='open'),
    'melody2': dict(line='2a1a20', i0='8c2a0a', i1='ff8a2a', i2='ffe08a', brow='3a2a30', mouth='open'),
    'mirror': dict(skin='e4ecf7', shade='a9bcdc', line='27324e', i0='2f86c8', i1='86e4ff', i2='f4ffff', brow='8ea6cc', blush='e9b4d4', bl2='d890bc', lip='8c5a86', lip2='e2a4c4', glass='ffffff'),
    'mirror2': dict(skin='3a3a4c', shade='1c1c28', line='0a0a10', i0='c87a10', i1='ffd23c', i2='fff6b0', brow='e0ac44', blush='7a4a78', bl2='a8648c', lip='e8b445', lip2='c08a34', glass='8c8cc0'),
    'papillon': dict(line='3a2a52', i0='4a2f9c', i1='a184f4', i2='e0d2ff', brow='8c88c8'),
    'papillon2': dict(line='4a3f66', i0='6a3fb4', i1='c08cff', i2='f2dcff', brow='c4bcd8'),
}
if __name__ == '__main__':
    import sys
    for k, v in FACES.items(): draw(f'{sys.argv[1]}/{k}.png', v)
