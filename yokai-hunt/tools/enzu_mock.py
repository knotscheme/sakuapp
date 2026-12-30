"""つながりの図の見本。python tools/enzu_mock.py 元の画面.png 出力1 出力2（FONTS=書体の置き場）"""
import sys, os, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
UI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/art/rbx/ui/'; F = os.environ['FONTS']; K = 2
fo = lambda s, b=0: ImageFont.truetype(F+('/yuji-syuku-japanese-400-normal.woff' if b else '/shippori-mincho-japanese-700-normal.woff'), int(s*K))
RED, INK, DARK, TAN, GOLD = (156, 40, 30), (52, 42, 36), (34, 26, 20), (232, 222, 196), (214, 172, 96); PX, PY, PW, PH = 657, 69, 1103, 786
CR = dict(book_oni=(140, 150, 200), hero_mumei=(300, 222, 250), book_umibozu=None, mem_sayo=(192, 180, 180))      # 肩から上：中心と一辺


def bust(n, d, rim, shade=False):
    a = Image.open(UI+n+'.png').convert('RGBA'); al = np.array(a.getchannel('A')) > 60; ys = np.flatnonzero(al.sum(1) > 6); top = ys[0]; q = CR.get(n)
    if q: cx, cy, s = q
    else: r = al[top+10:top+70]; xs = np.flatnonzero(r.any(0)); cx = 192 if n[:3] == 'mem' else (xs[0]+xs[-1])/2; s = 190 if n[:3] == 'mem' else 300; cy = top+s*.45
    D = d*K; c = a.crop((int(cx-s/2), int(cy-s/2), int(cx+s/2), int(cy+s/2))).resize((D, D), 3); bg = Image.new('RGBA', (D, D), (206, 190, 156, 255)); yy, xx = np.mgrid[:D, :D]/D; v = np.clip(1-((xx-.5)**2+(yy-.4)**2)*1.5, .55, 1)[..., None]; bg = Image.fromarray(np.dstack([(np.array(bg)[..., :3]*v).astype(np.uint8), np.full((D, D), 255, np.uint8)]))
    if shade: k = Image.new('RGBA', (D, D), (38, 32, 30, 255)); k.putalpha(c.getchannel('A')); c = k
    bg.alpha_composite(c); m = Image.new('L', (D, D), 0); ImageDraw.Draw(m).ellipse((4, 4, D-5, D-5), fill=255); o = Image.new('RGBA', (D+16, D+16)); o.paste(bg, (8, 8), m); g = ImageDraw.Draw(o); g.ellipse((8, 8, D+7, D+7), outline=rim, width=5*K//1); g.ellipse((8+7*K, 8+7*K, D+7-7*K, D+7-7*K), outline=(*TAN, 150), width=2); return o


def base(img):
    o = Image.open(img).convert('RGB').resize((2000*K, 924*K), 3); g = ImageDraw.Draw(o); p = Image.open(UI+'chart_paper.jpg').convert('RGB').resize((PW*K, PH*K), 3); o.paste(p, (PX*K, PY*K)); g.rectangle((PX*K, PY*K, (PX+PW)*K, (PY+PH)*K), outline=(92, 74, 50), width=4*K)
    bt = o.crop((250*K, 398*K, 600*K, 492*K)); hot = o.crop((250*K, 512*K, 600*K, 610*K)); cl = o.crop((250*K, 748*K, 600*K, 846*K)); g.rectangle((236*K, 505*K, 606*K, 846*K), fill=(6, 7, 9))
    def put(b, y, s, c, cov):
        b = b.copy(); h = ImageDraw.Draw(b); w, hh = b.size; h.rectangle((95*K, 20*K, 260*K, hh-22*K), fill=cov); h.text((w/2-5*K, hh/2-3*K), s, font=fo(37), fill=c, anchor='mm'); o.paste(b, (250*K, y*K))
    put(bt, 512, '人物', (232, 226, 212), (12, 11, 15)); put(hot, 628, 'つながり', GOLD, (74, 20, 16)); put(cl, 752, '閉じる', (232, 226, 212), (12, 11, 15)); return o


def dash(g, a, b, c, w, on=12, off=9):
    a, b = np.array(a, float), np.array(b, float); L = np.linalg.norm(b-a); d = (b-a)/L; t = 0
    while t < L: g.line([tuple(a+d*t), tuple(a+d*min(L, t+on*K))], fill=c, width=w); t += (on+off)*K


def draw(o, P, E, title, sub, groups=(), hide=()):
    g = ImageDraw.Draw(o); at = lambda k: ((PX+P[k][0])*K, (PY+P[k][1])*K); X = lambda x, y: ((PX+x)*K, (PY+y)*K)
    g.text(X(30, 22), title, font=fo(46, 1), fill=DARK); g.text(X(*sub[0]), sub[1], font=fo(21), fill=RED, anchor='lm')
    for x, y, s in groups: g.text(X(x, y), s, font=fo(20), fill=(120, 98, 68), anchor='mm')
    lab = []
    for a, b, kind, s, *q in E:
        if a in hide or b in hide: kind, s = 'q', None      # 出会うまで、関係は伏せる
        pa, pb = at(a), at(b); via = [((PX+x)*K, (PY+y)*K) for x, y in q[0]] if q and q[0] else []; pts = [pa, *via, pb]
        for u, v in zip(pts, pts[1:]):
            if kind == 'home': g.line([u, v], fill=RED, width=7*K)
            elif kind == 'tie': g.line([u, v], fill=INK, width=3*K)
            else: dash(g, u, v, (120, 98, 68), 4*K)
        if s: m = X(*q[1]) if len(q) > 1 else ((pa[0]+pb[0])/2, (pa[1]+pb[1])/2); lab.append((m, s, kind))
    for m, s, kind in lab:
        f = fo(20); w = max(g.textlength(t, font=f) for t in s.split('\n')); h = (13+13*len(s.split('\n')))*K; g.rounded_rectangle((m[0]-w/2-8*K, m[1]-h/2-2*K, m[0]+w/2+8*K, m[1]+h/2+2*K), 6*K, fill=(229, 214, 180), outline=RED if kind == 'home' else (150, 128, 94), width=2); g.multiline_text(m, s, font=f, fill=RED if kind == 'home' else DARK, anchor='mm', align='center', spacing=4*K)
    for k, (x, y, d, im, was, *r) in P.items():
        c = at(k); 
        if k in hide: g.ellipse((c[0]-d*K/2, c[1]-d*K/2, c[0]+d*K/2, c[1]+d*K/2), fill=(196, 180, 148), outline=(140, 120, 92), width=4*K); g.text(c, '？', font=fo(d*.55, 1), fill=(110, 92, 70), anchor='mm'); continue
        if im is None: g.ellipse((c[0]-d*K/2, c[1]-d*K/2, c[0]+d*K/2, c[1]+d*K/2), fill=(214, 198, 164), outline=INK, width=4*K); g.text(c, k[0], font=fo(d*.5, 1), fill=(92, 78, 62), anchor='mm')
        else: b = bust(im, d, RED if was else INK, bool(r)); o.paste(b, (int(c[0]-b.width/2), int(c[1]-b.height/2)), b)
        t = '？？？' if r else k; f = fo(30 if d > 130 else 24); w = g.textlength(t, font=f); ny = c[1]+d*K/2+17*K; g.rounded_rectangle((c[0]-w/2-7*K, ny-15*K, c[0]+w/2+7*K, ny+16*K), 5*K, fill=(229, 214, 180)); g.text((c[0], ny), t, font=f, fill=DARK, anchor='mm')
    g.line([X(568, 48), X(608, 48)], fill=RED, width=7*K); g.text(X(616, 48), '家族', font=fo(19), fill=DARK, anchor='lm'); g.line([X(680, 48), X(720, 48)], fill=INK, width=3*K); g.text(X(728, 48), '関わり', font=fo(19), fill=DARK, anchor='lm'); dash(g, X(806, 48), X(846, 48), (120, 98, 68), 4*K); g.text(X(854, 48), 'まだ謎', font=fo(19), fill=DARK, anchor='lm'); g.ellipse((*X(932, 36), *X(956, 60)), outline=RED, width=5*K); g.text(X(964, 48), '妖怪にされた', font=fo(19), fill=DARK, anchor='lm')
    return o.resize((2000, 924), 1)


src, o1, o2, o3 = sys.argv[1:5]; D = 98
P = {'名無し': (552, 400, 158, 'hero_mumei', 0), '燈': (462, 172, D, 'mem_tomori', 0), '綴': (642, 172, D, 'mem_tsuzuri', 0), '弥助': (84, 172, D, 'book_oni', 1), 'ハツ': (270, 172, D, 'mem_hatsu', 0), '円慶': (812, 172, D, 'mem_enkei', 1), '了念': (1032, 172, D, 'mem_ryonen', 0),
     '小夜': (84, 340, D, 'mem_sayo', 1), 'おたき': (84, 534, D, 'mem_otaki', 0), '六郎太': (270, 400, D, 'mem_rokurota', 0), 'お絹': (812, 400, D, 'mem_okinu', 1), '糸乃': (1032, 400, D, 'mem_itono', 0), '志乃': (84, 682, D, 'mem_shino', 1), '番頭': (270, 660, D, 'mem_banto', 0), '灘吉': (812, 660, D, 'book_umibozu', 1), '波江': (1032, 660, D, 'mem_namie', 0), '灯りを持つ手': (462, 660, D, 'hero_mumei', 0, 1), '面の剣士': (642, 660, D, 'hero_mumei', 0, 1)}
E = [('弥助', 'ハツ', 'home', '父と娘'), ('小夜', '六郎太', 'home', '娘と父'), ('おたき', '小夜', 'tie', '歌を消させた', None, (112, 453)), ('円慶', '了念', 'tie', '鐘に名を\n残した'), ('お絹', '糸乃', 'home', '妹の子孫'), ('志乃', '番頭', 'tie', '花街'), ('灘吉', '波江', 'tie', '名を覚え\nている'), ('名無し', '燈', 'tie', '祠で見つけた', None, (478, 280)), ('名無し', '綴', 'tie', '帳面の相談役', None, (636, 280)), ('名無し', '六郎太', 'tie', '刀を打つ', None, (400, 400)), ('名無し', '番頭', 'tie', '「お帰りなさいまし」', None, (392, 548)), ('名無し', '灯りを持つ手', 'q', None), ('名無し', '面の剣士', 'q', None), ('ハツ', '燈', 'tie', '灯ノ里'), ('名無し', 'お絹', 'tie', '名を帰した', None, (698, 400)), ('名無し', '円慶', 'tie', None), ('名無し', '灘吉', 'tie', None)]
draw(base(src), P, E, 'つながり', ((230, 50), '絵を押すと、近くで見る')).save(o1, quality=92)
draw(base(src), P, E, 'つながり', ((230, 50), '絵を押すと、近くで見る'), hide=('お絹', '糸乃', '志乃', '番頭', '灘吉', '波江', '灯りを持つ手')).save(o3, quality=92)
P = {'きわ': (230, 176, 92, None, 0), '弥助': (230, 372, 150, 'book_oni', 1), 'とよ': (500, 372, 108, None, 0), '松吉': (180, 640, 92, None, 0), 'ハツ': (365, 640, 132, 'mem_hatsu', 0), '竹': (550, 640, 92, None, 0)}
im = base(src); E = [('きわ', '弥助', 'home', '祖母'), ('弥助', 'とよ', 'home', '夫婦')]
E += [('弥助', k, 'home', None, [(365, 372), (365, 520), (x, 520)]) for k, x in (('松吉', 180), ('ハツ', 365), ('竹', 550))]
g = ImageDraw.Draw(im); g.rectangle(((PX+680)*K, (PY+100)*K, (PX+1070)*K, (PY+740)*K), outline=(150, 128, 94), width=3)
t = lambda y, s, z, c=DARK, b=0: g.text(((PX+706)*K, (PY+y)*K), s, font=fo(z, b), fill=c, spacing=16*K)
t(120, '弥助', 46, DARK, 1); t(186, '一章　霧竹の森の赤鬼', 23, RED); 
g.multiline_text(((PX+706)*K, (PY+240)*K), '木こり。家族を養うかわりに、\n一人、山へやられた。\n帰ると約束した家を、\n鬼になっても、待っていた。', font=fo(25), fill=DARK, spacing=17*K); t(470, 'つながり', 25, RED)
g.multiline_text(((PX+706)*K, (PY+516)*K), 'ハツ　　あの家の長女。\n　　　　いまは、里の茶屋の主人\n名無し　名を帳面に記し、\n　　　　人へ帰した', font=fo(23), fill=DARK, spacing=14*K)
draw(im, P, E, '木こりの家', ((280, 50), '押すと、全体へ戻る')).save(o2, quality=92)
