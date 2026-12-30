"""地図。ゲームの座標（rbx/tests/maps.luau が書き出す json）から、和紙に墨の絵図を描く。
  python3 tools/wiki_map.py <maps.json> <Shippori Mincho 700 font> [章 …]  → wiki/img/map_*.jpg（攻略wiki用。題・番号・凡例つき）
  python3 tools/wiki_map.py <maps.json> <font> game → art/rbx/ui/chart_<章>_<段>.png と rbx/src/shared/ChartData.luau（ゲームの中の地図。名と印は、着いてから画面で出す）
離れた場所にある部屋（蔵の中・井戸の底など）は、sect で一枚の紙の上に寄せて並べる。"""
import sys, json, math, os, random, numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter, zoom
D = json.load(open(sys.argv[1])); FONT = sys.argv[2]; ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); OUT = ROOT+'/wiki/img/'
PAPER = (226, 209, 176.); K = 2; INK, RED, SUB = (38, 31, 27), (168, 40, 26), (96, 80, 66); WIDE = 95.; CELL = 5.      # 紙の幅（m）、モヤの一升（m）
F = lambda s: ImageFont.truetype(FONT, int(s*K))
def noise(h, w, s, r): n = gaussian_filter(r.standard_normal((h//s+3, w//s+3)), 1); n = zoom(n, s, order=1)[:h, :w]; return n/n.std()
# sect: 元の場所の枠 (x0, x1, y0, y1) と、紙の上でずらす量 (dx, dy)。最後は必ず、外（ずれ無し）。三つ目があれば 部屋として四角く描く
# pins: (番号, x, y, 名, 名を置く所のずらし)／dots: 調べる物／kiku: 家などの種類 → 描き方
OUTDOOR = (-90, 90, -400, 400)
M = {
 1: dict(src='Path', more='Arena', title='第一章　約束', sub='霧竹の森', cx=-8, top=20, end=-168, sect=[(OUTDOOR, (0, 0))], boss=(0, 0, 16, '赤鬼'), trees=dict(Bamboo='take'), torii=[(0, -160), (0, -15.5)], start=(0, -164.5),
    kit=dict(), house=[(-34, -62, 7.6, 6.2)],
    pins=[(0, -131, '木こりたちの跡', 13, -2), (0, -104, '迷い竹', 12, -4), (-5, -56, '薪割り場', -16, 10), (-34, -62, '木こりの家', -4, -10.5), (5.5, -64, '唐傘と、三本の斧', 10, -5), (12, -43.5, '鎌鼬', 11, -3.5), (9, -37.5, '名寄せ', 11, 3.5)],
    dots=[(-4.6, -127.2), (4.4, -130.4), (3.6, -123.6)], jizo=[(-7.2, -109.6), (1.6, -137.2), (5.4, -35.2)], dash=[((-11.8, -94.8), (-3, -82)), ((0, -89), (0, -81)), ((11.8, -94.8), (3, -82))], dashname='三回正しく選ぶと進める'),
 2: dict(src='Stage2', title='第二章　異議なし', sub='鐘なし山', cx=-4, top=32, end=-174, sect=[((-37, -19.5, -54, -34), (0, 0), 1), (OUTDOOR, (0, 0))], boss=(0, 12, 16, '大天狗'), trees=dict(Sugi='sugi'), start=(0, -168), steps=[(0, -138, -122), (0, -108.8, -105), (0, -76, -62.8), (0, -26, -8.4)],
    kit=dict(Gate='roof', Bellhouse='roof', BoulderA='iwa', BoulderB='iwa', Wall='wall'), pond=[(20.5, -41, 8, 6.5)],
    pins=[(0, -92, '大きな足跡', 18, 4), (-30, -47, '十二人の筆', -4, -12), (1, -40, '木魚の群れ', -9, 13), (9.5, -54.5, '戻らない鐘', 16, -6), (-24.5, -41, '十三枚目の座布団', -4, 14), (-4, -50, '名寄せ', -8, -10)], dots=[(13, -34.2), (12, -42.6), (-11, 5), (11.4, 6.2)], jizo=[(3.2, -127.6)]),
 3: dict(src='Stage3', title='第三章　二人分の膳', sub='沈み沼', cx=2, top=32, end=-166, sect=[((-78, -62, -125, -111), (97, 3.4), 1), ((-17, 17, 93, 127), (0, -95.6)), (OUTDOOR[:3]+(60,), (0, 0))], boss=(0, 110, 15.2, '牛鬼'), trees=dict(Reed='ashi', Willow='yanagi'), water=1, start=(0, -159),
    kit=dict(Minka='roof', Boathouse='roof', Smithy3='roof', Hokora='roof', Pier='ita', Walk='ita', Bridge='ita', Sluice3='wall', Boulder='iwa', Boat='boat'), hole=(0, -13.2, 2.2),
    pins=[(0, -122, '沈んだ村と、三つの水位', -17, -9), (-3, -83, '舟小屋と、田の跡', 21, 5), (-13, -50, '鍛冶場の跡', -9, -10.5), (2, -46, '子守唄の鈴', 21, 8), (0, -22, '名寄せ', 14, 3)], dots=[(-6, -118), (6.2, -42.2), (3.8, -70.6), (2.4, -17.8), (-3.9, -60.6), (-8.1, -96.4), (11.6, -53.6)], jizo=[(3, -144)], dash=[((9.6, -115.6), (-72, -117))], dashname='舟で渡る'),
 4: dict(src='Stage4', title='第四章　糸の家', sub='蚕の谷', cx=0, top=32, end=-174, sect=[((-14, 14, 22.5, 57.5), (0, -92), 1), ((-8, 8, 74.2, 89.8), (0, -106), 1), ((-17.4, 17.4, 132, 168), (0, -145), 1), (OUTDOOR[:3]+(-50,), (0, 0))], boss=(0, 152, 0, '絡新婦'), trees=dict(Kuwa='kuwa'), start=(0, -167), web=1,
    kit=dict(Ie='roof', Tana4='iwa', Boulder='iwa'),
    pins=[(0, -142, '桑の木の、三枚の札', 23, 5), (0, -104.4, '谷に張られた糸', 24, 13), (0, 36, '繭の蔵', 22, 2), (-4.6, 83, '途切れた反物', -20, 3), (3, 84.6, '二枚重ねの名', 21, 3), (2, 78, '名寄せ', 20, -4)], dots=[(6.9, -145.4), (-7.6, -138.6), (-6.2, -146.6), (6.2, 87)], jizo=[(3.2, -164)]),
 5: dict(src='Stage5', title='第五章　知らぬが花', sub='灯籠の花街', cx=0, top=24, end=-208, sect=[((-12.5, 12.5, -89, -43), (0, -36), 1), ((-5, 5, -18.7, -9.2), (0, -58.3), 1), ((-4.9, 4.9, 13.8, 42.2), (0, -79.3), 1), ((-22, 22, 82, 126), (0, -117.1), 2), (OUTDOOR[:3]+(-100,), (0, 0))], boss=(0, 104, 0, '骨女'), trees={}, start=(0, -201),
    kit=dict(MiseA='roof', MiseB='roof', MiseC='roof', Ageya='roof', Daimon='roof', ByobuA='wall', ByobuB='wall'), hana=(0, 116),
    pins=[(0, -168, '消えた提灯', 22, 4), (0, -70, '揚屋の大広間', 23, 0), (0, -13.4, '五人の客', 16, 0), (0, 28, '雪の映る鏡', 17, 0), (-8, 90, '名寄せ', -24, -3), (4, 112, '椿の下の人', 27, 3)], dots=[(-7, -62.6), (-1.6, 17.6), (1.6, 17.6), (-1.6, 22.6), (1.6, 22.6), (-1.6, 27.8), (1.6, 27.8), (-1.6, 33.2), (1.6, 33.2)], jizo=[]),
 6: dict(src='Stage6', title='第六章　裏ノ里', sub='名の無い里', cx=0, top=-2, end=-242, sect=[((-5.6, 5.6, -136.6, -105), (0, -36), 1), ((-6.8, 6.8, -72.6, -59.4), (0, -66.3), 1), ((-1.75, 1.75, -38.3, 17.3), (0, -85.4), 1), ((-9.8, 9.8, 17.3, 36.8), (0, -85.4), 1), ((-24, 24, 88, 136), (0, -135.6)), (OUTDOOR[:3]+(-150,), (0, 0))], boss=(0, 110, 16.4, 'がしゃどくろ'), trees=dict(Bamboo='take'), start=(0, -234),
    kit=dict(Minka='roof', Machi='roof', Forge='roof', Tea='roof', Ie6='roof', Mon='wall'),
    pins=[(0, -212, '声の無い里', 20, 6), (0, -124, '六人の膳', 17, 0), (0, -67, '同じ座敷', 18, 0), (0, -10, '手の廊下', 15, 0), (0, 24, '家主', 19, 0), (0, 95, '名寄せ', 24, -4)], dots=[(-3, -205.4), (1.7, 98.4)], jizo=[]),
 7: dict(src='Stage7', title='第七章　覚えていた村', sub='忘れ浜', cx=0, top=67, end=-217, sect=[((-4.5, 4.5, 167.5, 176.5), (-29, -183), 1), (OUTDOOR[:3]+(140,), (0, 0))], boss=(0, 44, 18, '海坊主'), trees=dict(Matsu='kuwa', Reed='ashi'), water=(-160, 999), start=(0, -208),
    kit=dict(Ie='roof', IeB='roof', Todai='roof', Fune='boat', FuneB='boat', Boulder='iwa', Iso='iwa', Saku='wall'),
    pins=[(0, -181, '無言の漁村', 19, 4), (0, -130, '潮の道', 13, 0), (0, -98, '干潟の磯撫で', 25, 5), (0, -62, '船の墓場', -22, 0), (-8, -17, '返事のない灯', -10, 14), (0.2, 169.6, '名寄せ', 0, -9)], dots=[(3.6, -178), (2.4, -151.6), (8.4, -57.2), (-1.75, 171.9), (0.2, 171.4)], jizo=[], dash=[((-8.3, -17.2), (4.5, 169))], dashname='灯台を上がる'),
 8: dict(src='Stage8', title='第八章　湯けむりの客', sub='霧の湯治宿', cx=0, top=-26, end=-214, sect=[((-7, 7, -178, -164), (0, 0), 1), ((-13, 13, -153, -127), (0, -8)), ((-7.5, 7.5, -108.5, -87), (0, -24), 1), ((-6.9, 6.9, -75, -66.8), (0, -32.5), 1), ((-6.5, 6.5, -44.5, -31.5), (0, -51), 1), ((-2.8, 2.8, -18.1, -11.9), (0, -60.6), 1), ((-11.5, 11.5, 25, 61), (0, -93.6), 1), (OUTDOOR[:3]+(-160,), (0, 0))], boss=(0, 43, 0, '鵺'), start=(0, -206.6), water=(-204, -193), trees=dict(Matsu='kuwa'),
    kit=dict(), steps=[(0, -204, -193.2)], yu=[(0, -90.1, 10.5, 5.3), (0, 43, 22.6, 35.6)],
    pins=[(0, -172, '帳場', 14, 0), (0, -140, '同じ廊下', 20, 4), (0, -97, '湯気の宿帳', 18, 0), (0, -71, '三つの客間', 17, 0), (0, -38, '二人の綴', 15, 0), (0, -15, '名札の無い部屋', 14, 0)], dots=[(3.3, -174.2), (-5.6, -104.4), (-4.6, -70.8), (0.2, -70.8), (5.4, -70.8)], jizo=[]),      # 八章から先は、ゲームの中の地図だけ（wiki には描かない）
}
def lay(m, x, y):      # ゲームの座標 → 紙の座標（m）
    for q in m['sect']:
        (a, b, c, d), (u, v) = q[:2]
        if a <= x <= b and c <= y <= d: return x+u, y+v
    return x+m['sect'][-1][1][0], y+m['sect'][-1][1][1]
def ways(m):
    """歩ける所：丸・帯（外）と、四角（部屋）。紙の座標で返す"""
    P = D[m['src']]; C, L, R = [], [], []; room = lambda x, y: next((q for q in m['sect'] if q[0][0] <= x <= q[0][1] and q[0][2] <= y <= q[0][3]), (0, 0))
    for x, y, r in P['clear']:
        if len(room(x, y)) < 3: C.append((*lay(m, x, y), r))
    for a, b, c, e, r in P['corr']:
        if len(room((a+c)/2, (b+e)/2)) < 3: u, v = lay(m, (a+c)/2, (b+e)/2); u -= (a+c)/2; v -= (b+e)/2; L.append((a+u, b+v, c+u, e+v, r))
    for q in m['sect']:
        if len(q) > 2: (a, b, c, d), (u, v) = q[:2]; R.append((a+u, b+u, c+v, d+v, q[2]))
    b = m['boss']
    if b[2]: C.append((*lay(m, b[0], b[1]), b[2]))
    return C, L, R
def edge(W, X, Y):
    C, L, R = W; d = np.full(np.shape(X), 1e9); e = d.copy()
    for x, y, r in C: d = np.minimum(d, np.hypot(X-x, Y-y)-r)
    for a, b, c, f, r in L:
        u, v = c-a, f-b; t = np.clip(((X-a)*u+(Y-b)*v)/(u*u+v*v), 0, 1); d = np.minimum(d, np.hypot(X-a-u*t, Y-b-v*t)-r)
    for a, b, c, f, _ in R: q = np.maximum(np.abs(X-(a+b)/2)-(b-a)/2, np.abs(Y-(c+f)/2)-(f-c)/2); e = np.minimum(e, q)
    return d, e
def make(n, game=False):
    global K; K = 3 if game else 2      # game: 倍の大きさで描いて、縮める
    """game=True: 題・番号・名・凡例の無い絵。返す物：絵（RGBA でなく RGB）, 紙の座標 → 画素, 画素/m"""
    m = M[n]; P = D[m['src']]; W0 = ways(m); r = np.random.default_rng(7); s = (2048/WIDE if game else 800/WIDE*K); W = 2048 if game else 800*K; pad = 0 if game else 150*K; y1 = m['top']; H = round((y1-m['end'])*s)+pad+(0 if game else 100*K); x0 = m['cx']-WIDE/2
    pv = lambda x, y: ((x-x0)*s, pad+(y1-y)*s); px = lambda x, y: pv(*lay(m, x, y))
    Yp, Xp = np.mgrid[0:H, 0:W]; X, Y = Xp/s+x0, y1-(Yp-pad)/s
    pap = np.array(PAPER)+noise(H, W, 90, r)[..., None]*5+noise(H, W, 14, r)[..., None]*2.2+r.standard_normal((H, W, 1))*3
    e = np.minimum(np.minimum(Xp, W-Xp), np.minimum(Yp, H-Yp))/K
    if not game: pap *= (1-.30*np.exp(-e/34))[..., None]
    d, q = edge(W0, X, Y); d = d+noise(H, W, int(9*K), r)*.16; q = q+noise(H, W, int(4*K), r)*.03; o = np.minimum(d, q); far = np.clip(1-(o-3)/9, 0, 1); near = np.clip(1-(o-9)/5, 0, 1) if game else np.ones_like(o); wob = .75+.25*np.clip(noise(H, W, 30, r), -1, 1)
    out = (.13*near+.30*far*wob+.42*np.exp(-np.clip(o, 0, 99)/.55)); ink = np.array(INK, float); ground = pap.copy()
    if m.get('water'): k = np.clip((o-.2)/1.5, 0, 1)*np.clip(1-(o-15)/12, 0, 1)*np.clip(((m['water'] if isinstance(m['water'], tuple) else (0, 8))[1]-Y)/6, 0, 1)*(np.clip((Y-m['water'][0])/8, 0, 1) if isinstance(m['water'], tuple) else 1)*near; rip = np.clip(np.sin(Y*2.3+noise(H, W, 40, r)*2.2)*1.5-.75, 0, 1); ground = ground*(1-(k*.34)[..., None])+np.array([96, 116, 116.])*(k*.34)[..., None]-(rip*k*15)[..., None]; out *= 1-.42*k
    if m.get('web'): k = np.clip(1-np.abs(Y+104.4)/12.8, 0, 1)**.5*np.clip(o/1., 0, 1)*near; out = np.maximum(out, k*.86)
    a = np.where(o > 0, out, .05*np.exp(np.clip(o, -9, 0)/1.2)); a = a*(1 if game else np.clip(e/30, 0, 1)); im = ground*(1-a[..., None])+ink*a[..., None]
    im = Image.fromarray(np.clip(im, 0, 255).astype('uint8')); g = ImageDraw.Draw(im, 'RGBA')
    # 部屋：板と畳の目、太い壁
    for a_, b_, c_, d_, kind in W0[2]:
        (l, t), (rr, b) = pv(a_, d_), pv(b_, c_)
        if kind == 1:
            g.rectangle((l, t, rr, b), fill=(150, 110, 62, 46)); w = 1.82*s; w = (rr-l)/max(1, round((rr-l)/w)); u = l; i = 0
            while u < rr-1:
                g.line((u, t, u, b), fill=(*INK, 70), width=K); v = t+(w*1.9 if i % 2 else w*.95)
                while v < b: g.line((u, v, min(rr, u+w), v), fill=(*INK, 70), width=K); v += w*1.9
                u += w; i += 1
        g.rectangle((l, t, rr, b), outline=(*INK, 235), width=int(2.6*K))
    for x, y, w, h in m.get('yu', []):      # 湯：波の筋と、浮いた畳
        (l, t), (rr, b) = px(x-w/2, y+h/2), px(x+w/2, y-h/2); g.rectangle((l, t, rr, b), fill=(108, 126, 120, 205), outline=(*INK, 200), width=int(1.4*K)); z = random.Random(int(h*10))
        for _ in range(int(w*h/3.2)): u, v, q = z.uniform(l+3*K, rr-2*s), z.uniform(t+3*K, b-3*K), z.uniform(.7, 1.7)*s; g.line([(u+q*i/6, v+math.sin(i*1.05)*.10*s) for i in range(7)], fill=(*INK, 70), width=K)
        for a_, b_, c_, d_ in (P.get('shima') or []) if h > 30 else []: (l, t), (rr, b) = px(a_-c_/2, b_+d_/2), px(a_+c_/2, b_-d_/2); l, rr = max(l, px(x-w/2, 0)[0]), min(rr, px(x+w/2, 0)[0]); g.rectangle((l, t, rr, b), fill=(182, 158, 112, 255), outline=(*INK, 220), width=int(1.4*K)); g.line(((l+rr)/2, t, (l+rr)/2, b) if c_ > d_ else (l, (t+b)/2, rr, (t+b)/2), fill=(*INK, 90), width=K)
    items = [(t[0], *lay(m, t[1], t[2]), t[4], t[6] if len(t) > 6 else 1) for t in P['list']+(D[m['more']]['list'] if m.get('more') else []) if isinstance(t, list) and isinstance(t[0], str)]
    # 石段
    for x, a_, b_ in m.get('steps', []):
        for y in np.arange(a_, b_, .75): u, w = pv(x, y); g.line((u-2*s, w, u+2*s, w), fill=(*INK, 120), width=int(1.3*K))
    for x, y, a_, b_ in m.get('pond', []): u, w = pv(x, y); g.ellipse((u-a_*s, w-b_*s, u+a_*s, w+b_*s), fill=(84, 106, 108, 150), outline=(*INK, 200), width=2*K); [g.arc((u-a_*s*k, w-b_*s*k, u+a_*s*k, w+b_*s*k), 200, 330, fill=(*INK, 90), width=K) for k in (.75, .5, .28)]
    # 家や岩：置いてある向きのまま
    def quad(k, x, y, yaw, sc, grow=0):
        b = P['set'].get(k) or D['Village']['set'].get(k)
        if not b: return None
        q = [min(v[1]-v[4]/2 for v in b), max(v[1]+v[4]/2 for v in b), min(v[2]-v[5]/2 for v in b), max(v[2]+v[5]/2 for v in b)]; c, z = math.cos(math.radians(yaw)), math.sin(math.radians(yaw)); q = [q[0]-grow, q[1]+grow, q[2]-grow, q[3]+grow]
        return [pv(x+(u*c-v*z)*sc, y+(u*z+v*c)*sc) for u, v in ((q[0], q[2]), (q[1], q[2]), (q[1], q[3]), (q[0], q[3]))]
    mix = lambda p, q, t: (p[0]+(q[0]-p[0])*t, p[1]+(q[1]-p[1])*t)
    for k, x, y, yaw, sc in items:
        how = m['kit'].get(k)
        if not how or not (x0+1 < x < x0+WIDE-1): continue
        q = quad(k, x, y, yaw, sc)
        if game and min(edge(W0, x, y)) > 9: continue      # ゲームの地図では、道から離れた物は描かない（モヤの外に見えてしまう）
        if not q or how == 'roof' and any(a+u-3 < x < b+u+3 and c_+v-4 < y < d_+v+4 for (a, b, c_, d_), (u, v) in (t[:2] for t in m['sect'] if t[1] != (0, 0))): continue      # 寄せた部屋に重なる、外の家は描かない
        if how == 'roof':
            if math.dist(q[0], q[1]) < math.dist(q[1], q[2]): q = q[1:]+q[:1]
            g.polygon(q, fill=(122, 98, 70, 255)); [g.line((*mix(q[0], q[1], t), *mix(q[3], q[2], t)), fill=(*INK, 80), width=K) for t in np.arange(.05, 1, .07)]
            g.polygon([q[0], q[1], mix(q[1], q[2], .5), mix(q[0], q[3], .5)], fill=(30, 24, 20, 60)); g.line((*mix(q[0], q[3], .5), *mix(q[1], q[2], .5)), fill=INK, width=int(3.2*K)); g.line(q+[q[0]], fill=INK, width=int(1.8*K))
        elif how == 'ita': g.polygon(q, fill=(176, 146, 104, 255)); L = max(2, int(math.dist(q[1], q[2])/(5*K))); [g.line((*mix(q[0], q[3], i/L), *mix(q[1], q[2], i/L)), fill=(*INK, 110), width=K) for i in range(1, L)]; g.line(q+[q[0]], fill=(*INK, 220), width=int(1.4*K))
        elif how == 'wall': g.polygon(q, fill=(70, 56, 46, 255)); g.line(q+[q[0]], fill=INK, width=K)
        elif how == 'boat': c = ((q[0][0]+q[2][0])/2, (q[0][1]+q[2][1])/2); A = mix(q[0], q[1], .5); B = mix(q[3], q[2], .5); g.polygon([A, mix(q[1], q[2], .35), mix(q[1], q[2], .65), B, mix(q[0], q[3], .65), mix(q[0], q[3], .35)], fill=(120, 88, 56), outline=INK)
        elif how == 'iwa':
            c = ((q[0][0]+q[2][0])/2, (q[0][1]+q[2][1])/2); R_ = max(3*K, math.dist(q[0], q[2])*.36); pts = [(c[0]+math.cos(t)*R_*z, c[1]+math.sin(t)*R_*.8*z) for t, z in zip(np.arange(7)*.9, r.uniform(.8, 1.15, 7))]
            g.polygon(pts, fill=(150, 138, 120, 255)); g.line(pts+[pts[0]], fill=(*INK, 220), width=int(1.5*K)); g.line((pts[1], c, pts[3]), fill=(*INK, 110), width=K)
    for x, y, w, h in m.get('house', []):
        a_, b_ = px(x-w/2, y+h/2), px(x+w/2, y-h/2); g.rectangle((*a_, *b_), fill=(122, 98, 70, 255), outline=INK, width=2*K); c = (a_[1]+b_[1])/2; [g.line((t, a_[1], t, b_[1]), fill=(*INK, 90), width=K) for t in np.arange(a_[0], b_[0], 6*K)]; g.line((a_[0], c, b_[0], c), fill=INK, width=4*K)
    if m.get('web'):      # 中心から伸びる糸と、渦の糸
        S_ = [px(*D[m['src']]['pt'][f'spoke{i}'][:2]) for i in range(1, 13)]; c = px(0, -104.4)
        for t in S_: g.line((*c, *t), fill=(240, 236, 224, 235), width=int(2.2*K))
        S_ = sorted(S_, key=lambda t: math.atan2(t[1]-c[1], t[0]-c[0]))
        for k in (.2, .36, .52, .68, .84): g.line([mix(c, t, k) for t in S_+S_[:1]], fill=(240, 236, 224, 130), width=K)
    if m.get('hole'): u, w = pv(*m['hole'][:2]); R_ = m['hole'][2]*s; g.ellipse((u-R_, w-R_, u+R_, w+R_), fill=(24, 20, 20), outline=(150, 138, 120), width=3*K)
    if m.get('hana'):      # 雪の庭の、椿
        u, w = px(*m['hana']); [g.ellipse((u+x-7*K, w+y-6*K, u+x+7*K, w+y+6*K), fill=(66, 74, 56, 255), outline=INK) for x, y in r.normal(0, 9*K, (16, 2))]; [g.ellipse((u+x-3*K, w+y-3*K, u+x+3*K, w+y+3*K), fill=RED) for x, y in r.normal(0, 10*K, (13, 2))]
    # 木立
    T = [(m['trees'][z], x, y) for k, x, y, _, sc in items for z in m['trees'] if k.startswith(z) and x0+1 < x < x0+WIDE-1 and m['end']+1 < y < y1-1]; E = np.minimum(*edge(W0, np.array([t[1] for t in T]+[0.]), np.array([t[2] for t in T]+[999.])))
    for (k, x, y), v in sorted(zip(T, E), key=lambda t: -t[0][2]):
        if v < .5 or v > (9 if game else 30): continue
        u, w = pv(x, y); al = int(165*max(.35, 1-v/24)); c = (*INK, al)
        if k == 'take':
            h = r.uniform(11, 17)*K; l = r.uniform(-2, 2)*K; g.line((u, w, u+l, w-h), fill=c, width=int(1.3*K))
            for _ in range(4): t = r.uniform(.45, 1); b, y_ = u+l*t, w-h*t; z = r.choice([-1, 1])*r.uniform(4, 7)*K; g.polygon((b, y_, b+z*.5, y_-1.2*K, b+z, y_+3*K, b+z*.45, y_+1.4*K), fill=c)
        elif k == 'sugi':
            h = r.uniform(19, 28)*K; g.line((u, w, u, w-h), fill=c, width=int(1.6*K))
            for i in range(5): t = .25+i*.17; z = (1.12-t)*10*K; [g.polygon((u, w-h*t-3*K, u+j*z, w-h*t+3*K, u+j*z*.5, w-h*t+1*K, u, w-h*t+2*K), fill=c) for j in (-1, 1)]
        elif k == 'ashi': [g.line((u+i*2*K, w, u+i*2*K+r.uniform(-3, 3)*K, w-r.uniform(6, 11)*K), fill=c, width=K) for i in range(-1, 2)]
        elif k == 'yanagi':
            g.line((u, w, u+2*K, w-16*K), fill=INK, width=3*K)
            for i in np.linspace(-13, 13, 13): g.line([(u+2*K, w-18*K), (u+i*.8*K, w-(24-abs(i)*.5)*K), (u+i*1.1*K, w-(6+r.uniform(0, 6))*K)], fill=(58, 66, 48, 220), width=int(1.3*K))
        elif k == 'kuwa': g.line((u, w, u+K, w-9*K), fill=(*INK, 220), width=2*K); [g.ellipse((u+i-3.4*K, w-11*K+j-2.6*K, u+i+3.4*K, w-11*K+j+2.6*K), fill=(74, 82, 56, 190)) for i, j in r.normal(0, 4*K, (7, 2))]
    for a_, b_ in m.get('dash', []):
        p, q_ = px(*a_), px(*b_); L = math.dist(p, q_); k = 0; f = lambda t: mix(p, q_, t/L)
        while k < L: g.line((*f(k), *f(min(L, k+7*K))), fill=(*INK, 200), width=2*K); k += 13*K
    for x, y in m.get('torii', []):
        u, w = px(x, y); z = K; [g.line((u+i*14*z, w, u+i*12*z, w-24*z), fill=RED, width=4*z) for i in (-1, 1)]; g.line((u-16*z, w-17*z, u+16*z, w-17*z), fill=RED, width=3*z); g.polygon((u-21*z, w-29*z, u+21*z, w-29*z, u+18*z, w-23*z, u-18*z, w-23*z), fill=RED)
    def jizo(u, w): g.ellipse((u-4*K, w-15*K, u+4*K, w-7*K), fill=INK); g.rounded_rectangle((u-5*K, w-8*K, u+5*K, w+3*K), 3*K, fill=INK); g.polygon((u-5*K, w-7*K, u+5*K, w-7*K, u, w), fill=RED)
    def dot(u, w): g.polygon((u, w-6*K, u+6*K, w, u, w+6*K, u-6*K, w), fill=(196, 140, 40), outline=INK)
    for t in m['jizo']: jizo(*px(*t))
    for t in m['dots']: dot(*px(*t))
    if game: return im.resize((1024, H//2), Image.LANCZOS), W0, x0, y1
    def tag(u, w, t, z=19, c=INK): b = g.textbbox((u, w), t, font=F(z), anchor='mm'); g.rounded_rectangle((b[0]-7*K, b[1]-5*K, b[2]+7*K, b[3]+6*K), 3*K, fill=(238, 225, 196, 238)); g.text((u, w), t, font=F(z), fill=c, anchor='mm')
    x, y, R_, t = m['boss']; u, w = px(x, y); z = 30 if len(t) < 3 else 23 if len(t) < 4 else 19; Q = 41*K if len(t) < 4 else 62*K; g.ellipse((u-Q, w-min(Q, 46*K), u+Q, w+min(Q, 46*K)), fill=RED); g.text((u, w), t, font=F(z), fill=(244, 232, 206), anchor='mm'); tag(u, w+64*K, 'ボス', 18, RED)
    for x, y, t, dx, dy in m['pins']:
        u, w = px(x, y); a_, b_ = u+dx*s, w-dy*s; wd = g.textlength(t, font=F(19)); a_ = min(max(a_, wd/2+24*K), W-wd/2-24*K); g.line((u, w, a_, b_), fill=(*INK, 210), width=int(1.6*K)); tag(a_, b_, t)
    for i, (x, y, *_) in enumerate(m['pins'], 1): u, w = px(x, y); g.ellipse((u-14*K, w-14*K, u+14*K, w+14*K), fill=RED, outline=(244, 232, 206), width=2*K); g.text((u, w), str(i), font=F(18), fill=(250, 240, 218), anchor='mm')
    u, w = px(*m['start']); tag(u, w+14*K, '入口', 19, RED)
    g.text((36*K, 34*K), m['title'], font=F(40), fill=INK); g.text((38*K, 90*K), m['sub']+'　絵図', font=F(19), fill=SUB); y = H-46*K; u = 60*K
    def leg(t, f, w=0): nonlocal u; f(u, y); g.text((u+16*K+w, y), t, font=F(17), fill=INK, anchor='lm'); u += g.textlength(t, font=F(17))+70*K+w
    if m['jizo']: leg('地蔵（傷と水が戻る）', lambda u, y: jizo(u, y+4*K))
    leg('調べる物', dot)
    if m.get('dash'): leg(m['dashname'], lambda u, y: [g.line((u+13*K*k, y, u+(13*k+8)*K, y), fill=INK, width=2*K) for k in range(3)], 30*K)
    im = im.resize((W//K, H//K), Image.LANCZOS); im.save(f'{OUT}map_ch{n}.jpg', quality=88); print(n, im.size)
def smoke(r, n=256):      # 墨のような煙の一かたまり
    Y, X = np.mgrid[-1:1:n*1j, -1:1:n*1j]; w = [noise(n, n, 40, r)*.10+noise(n, n, 18, r)*.05 for _ in 'xy']; d = np.hypot(X+w[0], Y+w[1]); return np.clip((1-d/.86)*2.1, 0, 1)**1.25*(1+.10*noise(n, n, 12, r))*np.clip((1-np.hypot(X, Y))*6, 0, 1)
def game(only=()):      # only: 絵を書く章（空なら全部）。番号の並びは、いつも全部の章を書く
    A = ROOT+'/art/rbx/ui/'; r = np.random.default_rng(3); T = '--!strict\n-- 地図の下書き（tools/wiki_map.py game が書き出す。手で直さない）。長さは m、左上が 0。\n-- sect: { ゲームの座標の枠 x0, x1, y0, y1, 紙の上でのずれ dx, dy }／mask: モヤの一升ごとに、どの枠の内か（0 は、モヤの無い所）\nreturn { wide = %g, cell = %g, tile = 1024, list = {\n' % (WIDE, CELL)
    old = open(ROOT+'/rbx/src/shared/ChartData.luau').read(); had = {int(s[2:s.index(']')]): s for s in old[old.index('list = {\n')+9:old.rindex('} }')].replace('\n\t[', '\n\0\t[').split('\0')}
    for n, m in M.items():
        if only and n not in only and n in had: T += had[n]; continue      # 頼まれた章だけ描く。ほかの章は、前の並びのまま
        im, W0, x0, y1 = make(n, True); W, H = im.size; a = np.asarray(im).astype(float); Yp, Xp = np.mgrid[0:H, 0:W]; e = np.minimum(np.minimum(Xp, W-1-Xp), np.minimum(Yp, H-1-Yp)); al = np.clip(e/60, 0, 1)*255; k = math.ceil(H/1024)
        full = np.zeros((k*1024, 1024, 4), np.uint8); full[..., :3] = [int(v) for v in PAPER]; full[:H] = np.dstack([a, al]).astype(np.uint8)
        if only and n not in only: k0 = 0
        else: k0 = k
        for i in range(k0): Image.fromarray(full[i*1024:(i+1)*1024]).save(f'{A}chart_{n}_{i+1}.png', optimize=True)
        high = y1-m['end']; cols, rows = math.ceil(WIDE/CELL), math.ceil(high/CELL); mask = []
        boxes = [(q[0][0]+q[1][0], q[0][1]+q[1][0], q[0][2]+q[1][1], q[0][3]+q[1][1]) for q in m['sect']]
        for j in range(rows):
            l = ''
            for i in range(cols):
                x, y = x0+(i+.5)*CELL, y1-(j+.5)*CELL
                if min(edge(W0, x, y)) > 12.5: l += '0'; continue
                d = [math.hypot(max(b[0]-x, 0, x-b[1]), max(b[2]-y, 0, y-b[3])) for b in boxes[:-1]]      # 近い部屋の物。どれからも遠ければ、外
                out = ([max(math.hypot(x-c[0], y-c[1])-c[2], 0) for c in W0[0]]+[max(math.hypot(x-(a_+(c-a_)*t), y-(b+(f-b)*t))-rr, 0) for a_, b, c, f, rr in W0[1] for t in np.linspace(0, 1, 9)]) if boxes else [99]
                p = min(out) if out else 99; z = min(d) if d else 99; l += str(d.index(z)+1 if z <= p or p > 90 else len(boxes))
            mask.append(l)
        pt = lambda x, y: (lambda u, v: (round(u-x0, 1), round(y1-v, 1)))(*lay(m, x, y)); b = m['boss']; big = lambda v: max(-9999, min(9999, v))
        T += f'\t[{n}] = {{ head = "{m["title"].split("　")[0]}", name = "{m["title"].split("　")[1]}", place = "{m["sub"]}", high = {high:g}, tiles = {k}, x0 = {x0:g}, y1 = {y1:g}, cols = {cols}, rows = {rows},\n\t\tsect = {{ '+', '.join('{ %g, %g, %g, %g, %g, %g }' % (*q[0], *q[1]) for q in m['sect'])+' },\n\t\tboss = { %g, %g, "%s" }, start = { %g, %g },\n\t\tpins = { ' % (*pt(b[0], b[1]), b[3], *pt(*m['start']))+', '.join('{ %g, %g, "%s", %g, %g }' % (*pt(x, y), t, dx, -dy) for x, y, t, dx, dy in m['pins'])+' },\n\t\tmask = { "'+'", "'.join(mask)+'" } },\n'; print(n, im.size, k, cols, rows)
    open(ROOT+'/rbx/src/shared/ChartData.luau', 'w').write(T+'} }\n')
    if only: return
    # 煙三つ・灯りの丸／札の絵・自分の矢印・仲間の丸
    o = np.zeros((512, 1024, 4)); o[..., :3] = 255
    for i in range(3): o[:256, i*256:i*256+256, 3] = np.clip(smoke(r), 0, 1)*255
    Y, X = np.mgrid[-1:1:256j, -1:1:256j]; o[:256, 768:, 3] = np.clip(1-np.hypot(X, Y), 0, 1)**1.7*255; im = Image.fromarray(o.astype(np.uint8)); Q = 8
    t = Image.new('RGBA', (128*Q, 128*Q), (232, 226, 212, 0)); g = ImageDraw.Draw(t); z = lambda l: [(x*Q, y*Q) for x, y in l]; c = (232, 226, 212, 255); d_ = (190, 180, 160, 255)
    f = [((14, 34), (44, 22), (44, 94), (14, 106)), ((47, 22), (81, 34), (81, 106), (47, 94)), ((84, 34), (114, 22), (114, 94), (84, 106))]; [g.polygon(z(p), fill=c if i != 1 else d_) for i, p in enumerate(f)]      # 折り畳んだ紙
    g.line(z([(24, 88), (38, 66), (58, 74), (72, 52), (92, 58)]), fill=(120, 40, 28, 255), width=5*Q, joint='curve'); g.ellipse(z([(88, 40), (106, 58)])[0]+z([(88, 40), (106, 58)])[1], fill=(168, 40, 26, 255)); im.paste(t.resize((128, 128), Image.LANCZOS), (0, 256))
    t = Image.new('RGBA', (128*Q, 128*Q), (0, 0, 0, 0)); g = ImageDraw.Draw(t); g.polygon(z([(64, 8), (108, 114), (64, 90), (20, 114)]), fill=(30, 20, 12, 255)); g.polygon(z([(64, 24), (97, 102), (64, 82), (31, 102)]), fill=(226, 176, 84, 255)); g.polygon(z([(64, 24), (64, 82), (31, 102)]), fill=(250, 214, 134, 255)); im.paste(t.resize((128, 128), Image.LANCZOS), (128, 256))
    t = Image.new('RGBA', (128*Q, 128*Q), (0, 0, 0, 0)); g = ImageDraw.Draw(t); g.ellipse((8*Q, 8*Q, 120*Q, 120*Q), fill=(24, 18, 14, 255)); g.ellipse((20*Q, 20*Q, 108*Q, 108*Q), fill=(255, 255, 255, 255)); im.paste(t.resize((128, 128), Image.LANCZOS), (256, 256)); im.save(A+'chart_set.png')
    # 画面いっぱいの和紙
    H, W = 576, 1024; r = np.random.default_rng(9); Y, X = np.mgrid[0:H, 0:W]; p = np.array(PAPER)+noise(H, W, 90, r)[..., None]*5+noise(H, W, 14, r)[..., None]*2.2+r.standard_normal((H, W, 1))*3; e = np.minimum(np.minimum(X, W-X), np.minimum(Y, H-Y)); p = p*(1-.34*np.exp(-e/46))[..., None]; Image.fromarray(np.clip(p, 0, 255).astype(np.uint8)).save(A+'chart_paper.jpg', quality=90)
if __name__ == '__main__':
    if 'game' in sys.argv: game([int(a) for a in sys.argv[3:] if a.isdigit()]); sys.exit()
    for n in [int(a) for a in sys.argv[3:] if a.isdigit()] or ([] if 'game' in sys.argv else [1, 2, 3, 4, 5]): make(n)
