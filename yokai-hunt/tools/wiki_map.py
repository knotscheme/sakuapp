"""攻略wikiの地図。ゲームの座標（rbx/tests/maps.luau が書き出す json）から、和紙に墨の絵図を描く。
  python3 tools/wiki_map.py <maps.json> <Shippori Mincho 700 font> [章 …]  → wiki/img/map_*.jpg"""
import sys, json, math, os, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy.ndimage import gaussian_filter, zoom
D = json.load(open(sys.argv[1])); FONT = sys.argv[2]; OUT = os.path.dirname(os.path.abspath(__file__)) + '/../wiki/img/'
K = 2; INK, RED, SUB = (38, 31, 27), (168, 40, 26), (96, 80, 66)
F = lambda s: ImageFont.truetype(FONT, int(s * K))
def noise(h, w, s, r): n = gaussian_filter(r.standard_normal((h // s + 3, w // s + 3)), 1); n = zoom(n, s, order=1)[:h, :w]; return n / n.std()
def edge(P, X, Y):
    d = np.full(X.shape, 1e9)
    for x, y, r in P['clear']: d = np.minimum(d, np.hypot(X - x, Y - y) - r)
    for a, b, c, e, r in P['corr']:
        u, v = c - a, e - b; t = np.clip(((X - a) * u + (Y - b) * v) / (u * u + v * v), 0, 1); d = np.minimum(d, np.hypot(X - a - u * t, Y - b - v * t) - r)
    return d
M = {}
M['ch1'] = dict(src='Path', more='Arena', title='第一章　約束', sub='霧竹の森　絵図', box=(-42, 26, -168, 20), scale=8.4, off=20,
    boss=(0, 0, 16, '赤鬼'), trees=('Bamboo', 'take'), house=[(-34, -62, 7.6, 6.2)], torii=[(0, -160), (0, -15.5)],
    pins=[(1, 0, -131, '木こりたちの跡', 13, -133), (2, 0, -104, '迷い竹（三つの分かれ道）', 11.5, -109), (3, -5, -56, '薪割り場', -21, -45.5), (4, -34, -62, '木こりの家', -38, -72.5), (5, 5.5, -64, '唐傘と、三本の斧', 15, -69), (6, 12, -43.5, '鎌鼬', 22.6, -47), (7, 9, -37.5, '名寄せ', 20.4, -34)],
    dots=[(-4.6, -127.2), (4.4, -130.4), (3.6, -123.6)], jizo=[(-7.2, -109.6), (1.6, -137.2), (5.4, -35.2)], start=(0, -164.5),
    dash=[((-11.8, -94.8), (-3, -82)), ((0, -89), (0, -81)), ((11.8, -94.8), (3, -82))])
def make(n, game=False): # game=True: 題と凡例の無い、ゲームの中で使う絵（2倍の大きさと、座標の合わせ方を返す）
    m = M[n]; P = D[m['src']]; r = np.random.default_rng(7); x0, x1, y0, y1 = m['box']; s = m['scale'] * K
    W, top = 800 * K, 150 * K; H = int((y1 - y0) * s) + top + 120 * K; ox = W / 2 - (x0 + x1) / 2 * s
    px = lambda x, y: (ox + x * s, top + (y1 - y) * s)
    Yp, Xp = np.mgrid[0:H, 0:W]; X, Y = (Xp - ox) / s, y1 - (Yp - top) / s
    # 和紙
    pap = np.array([226, 209, 176.]) + noise(H, W, 90, r)[..., None] * 5 + noise(H, W, 14, r)[..., None] * 2.2 + r.standard_normal((H, W, 1)) * 3
    e = np.minimum(np.minimum(Xp, W - Xp), np.minimum(Yp, H - Yp)) / K; pap *= (1 - .30 * np.exp(-e / 34))[..., None]
    # 地の墨：道の外は薄墨、縁は濃く、道は紙の色
    q = dict(P); q['clear'] = P['clear'] + ([list(m['boss'][:3])] if m.get('boss') else [])
    d = edge(q, X, Y) + noise(H, W, 9 * K, r) * .16; far = np.clip(1 - (d - 3) / 9, 0, 1)
    a = np.where(d > 0, .13 + .30 * far * (.75 + .25 * np.clip(noise(H, W, 30, r), -1, 1)) + .42 * np.exp(-d / .55), .05 * np.exp(d / 1.2))
    a *= np.clip(e / 30, 0, 1); im = pap * (1 - a[..., None]) + np.array(INK) * a[..., None]
    im = Image.fromarray(np.clip(im, 0, 255).astype('uint8')); g = ImageDraw.Draw(im, 'RGBA')
    # 木立
    T = [(t[1], t[2]) for t in P['list'] + (D[m['more']]['list'] if m.get('more') else []) if isinstance(t, list) and t[0].startswith(m['trees'][0])]
    T = [t for t in T if x0 + 1 < t[0] < x1 - 1 and y0 + 1 < t[1] < y1 - 1]; E = edge(q, np.array([t[0] for t in T]), np.array([t[1] for t in T]))
    for (x, y), v in sorted(zip(T, E), key=lambda t: -t[0][1]):
        if v < .5: continue
        u, w = px(x, y); al = int(150 * max(.35, 1 - v / 22)); h = r.uniform(11, 17) * K; l = r.uniform(-2, 2) * K # 竹：節のある幹と、笹の葉
        g.line((u, w, u + l, w - h), fill=(*INK, al), width=int(1.3 * K))
        for _ in range(4):
            t = r.uniform(.45, 1); b, c = u + l * t, w - h * t; z = r.choice([-1, 1]) * r.uniform(4, 7) * K; g.polygon((b, c, b + z * .5, c - 1.2 * K, b + z, c + 3 * K, b + z * .45, c + 1.4 * K), fill=(*INK, al))
    for (a_, b_) in m.get('dash', []): # 抜けた先
        p, q_ = px(*a_), px(*b_); L = math.dist(p, q_); k = 0
        while k < L: f = lambda t: (p[0] + (q_[0] - p[0]) * t / L, p[1] + (q_[1] - p[1]) * t / L); g.line((*f(k), *f(min(L, k + 7 * K))), fill=(*INK, 190), width=2 * K); k += 13 * K
    for x, y, w, h in m.get('house', []):
        a_, b_ = px(x - w / 2, y + h / 2), px(x + w / 2, y - h / 2); g.rectangle((*a_, *b_), fill=(120, 92, 62, 255), outline=INK, width=2 * K); c = (a_[1] + b_[1]) / 2
        for t in np.arange(a_[0], b_[0], 6 * K): g.line((t, a_[1], t, b_[1]), fill=(*INK, 90), width=K)
        g.line((a_[0], c, b_[0], c), fill=INK, width=4 * K)
    def torii(x, y, z=1.):
        u, w = px(x, y); z *= K
        for l in ((-14, 0, -12, -24), (14, 0, 12, -24)): g.line((u + l[0] * z, w + l[1] * z, u + l[2] * z, w + l[3] * z), fill=RED, width=int(4 * z))
        g.line((u - 16 * z, w - 17 * z, u + 16 * z, w - 17 * z), fill=RED, width=int(3 * z)); g.polygon((u - 21 * z, w - 29 * z, u + 21 * z, w - 29 * z, u + 18 * z, w - 23 * z, u - 18 * z, w - 23 * z), fill=RED)
    for t in m.get('torii', []): torii(*t)
    def jizo(u, w): g.ellipse((u - 4 * K, w - 15 * K, u + 4 * K, w - 7 * K), fill=INK); g.rounded_rectangle((u - 5 * K, w - 8 * K, u + 5 * K, w + 3 * K), 3 * K, fill=INK); g.polygon((u - 5 * K, w - 7 * K, u + 5 * K, w - 7 * K, u, w), fill=RED)
    def dot(u, w): g.polygon((u, w - 6 * K, u + 6 * K, w, u, w + 6 * K, u - 6 * K, w), fill=(196, 140, 40), outline=INK)
    for t in m.get('jizo', []): jizo(*px(*t))
    for t in m.get('dots', []): dot(*px(*t))
    def tag(u, w, t, z=19, c=INK, an='mm', bg=(236, 222, 192, 235)):
        b = g.textbbox((u, w), t, font=F(z), anchor=an); g.rounded_rectangle((b[0] - 7 * K, b[1] - 5 * K, b[2] + 7 * K, b[3] + 6 * K), 3 * K, fill=bg); g.text((u, w), t, font=F(z), fill=c, anchor=an)
    if m.get('boss'):
        x, y, R, t = m['boss']; u, w = px(x, y); g.ellipse((u - 40 * K, w - 40 * K, u + 40 * K, w + 40 * K), fill=RED); g.text((u, w), t, font=F(30), fill=(244, 232, 206), anchor='mm'); tag(u, w + 60 * K, 'ボス', 18, RED)
    for i, x, y, t, lx, ly in [] if game else m['pins']:
        u, w = px(x, y); a_, b_ = px(lx, ly); wd = g.textlength(t, font=F(19)); a_ = min(max(a_, wd / 2 + 24 * K), W - wd / 2 - 24 * K); g.line((u, w, a_, b_), fill=(*INK, 200), width=int(1.6 * K)); tag(a_, b_, t)
    for i, x, y, *_ in [] if game else m['pins']:
        u, w = px(x, y); g.ellipse((u - 14 * K, w - 14 * K, u + 14 * K, w + 14 * K), fill=RED, outline=(244, 232, 206), width=2 * K); g.text((u, w), str(i), font=F(18), fill=(250, 240, 218), anchor='mm')
    u, w = px(*m['start']); game or tag(u, w + 14 * K, '入口', 19, RED)
    if game: return im, px, s
    g.text((36 * K, 34 * K), m['title'], font=F(40), fill=INK); g.text((38 * K, 90 * K), m['sub'], font=F(19), fill=SUB)
    y = H - 46 * K; torii_x = 60 * K; jizo(torii_x, y + 4 * K); g.text((torii_x + 14 * K, y), '地蔵（傷と水が戻る）', font=F(17), fill=INK, anchor='lm'); dot(330 * K, y); g.text((345 * K, y), '調べる物', font=F(17), fill=INK, anchor='lm')
    for k in range(3): g.line(((470 + 13 * k) * K, y, (478 + 13 * k) * K, y), fill=(*INK, 190), width=2 * K)
    g.text((514 * K, y), '三回正しく選ぶと進める', font=F(17), fill=INK, anchor='lm')
    im = im.resize((W // K, H // K), Image.LANCZOS); im.save(f'{OUT}map_{n}.jpg', quality=88); print(n, im.size)
if __name__ == '__main__':
    for n in sys.argv[3:] or M: make(n)
