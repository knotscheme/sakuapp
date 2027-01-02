"""相関図。人物のつながりを、章ごとの小さな図（SVG）に描く。サイトの頁「相関図」（tools/site.py が呼ぶ）と、wiki の絵 wiki/img/soukan.jpg（tools/soukan_shot.js）の両方に使う。
関係は STORY.md・CAST.md・SHOWA.md（決まりだけ）と、公開した章の中身から。直す時は、下の BLOCK の言葉と位置だけを直す。単位は px、一つの図は幅 360。"""
import os, re, html
from PIL import Image
R = os.path.dirname(os.path.abspath(__file__))+'/../'
# 顔：（元の絵, 切り出す枠）。枠が無い物は、人の絵の全部（604 幅は左半分）
P = {k: (f'wiki/img/p_{k}.jpg', None) for k in 'tomori rokurota hatsu tsuzuri chiyo ibuki sumi kotaro gensai zenimaru itono ryonen otaki banto namie enkei sayo okinu shino nadakichi'.split()}
P |= {'nanashi': ('art/rbx/ui/hero_mumei.png', (0, 0, 156, 156)), 'oboro': ('wiki/img/p_kage.jpg', (85, 0, 225, 140)), 'yasuke': ('art/rbx/ui/book_oni.png', (0, 0, 156, 156)), 'yoko': ('art/raw/yoko_key.jpg', (800, 20, 1200, 420)), 'nue': ('art/raw/nue_sheet.jpg', (50, 75, 250, 275)),
      **{k: (f'art/raw/{k}_sheet.jpg', None) for k in ('mio', 'genji', 'otama', 'okami', 'haha')},
      'mamedanuki': ('art/raw/mamedanuki_sheet.jpg', None), 'nekomata': ('art/raw/nekomata_sheet.jpg', None), 'shiro': ('art/raw/shiro_sheet.jpg', None), 'tanmonoya': ('art/raw/tanmonoya_sheet.jpg', None), 'musume': ('art/raw/musume_sheet.jpg', None), 'kaihatsu': ('art/raw/kaihatsu_sheet.jpg', None)}
PET = dict(mamedanuki=(.02, .04, .27), nekomata=(.09, .30, .18), shiro=(.0, .06, .27))
Y = dict(enkei='大天狗', sayo='牛鬼', okinu='絡新婦', shino='骨女', nadakichi='海坊主') # 妖怪の姿を、横に小さく並べる人
# 顔の位置：（真ん中の横, 頭の上, あご, 余白の倍率）。切り出した枠を 156 とした時の数。全員の頭を、同じ大きさ・同じ高さ・真ん中にそろえる
H = dict(banto=(82, 17, 60), chiyo=(78, 18, 65), enkei=(80, 25, 65), genji=(82, 20, 68), gensai=(78, 22, 68), haha=(78, 17, 60), hatsu=(78, 19, 65), ibuki=(78, 18, 66), itono=(82, 18, 60), kaihatsu=(82, 17, 63), kotaro=(78, 18, 68), mio=(82, 18, 60), musume=(82, 17, 68), nadakichi=(82, 20, 62), namie=(82, 19, 62), okami=(82, 18, 60), okinu=(82, 18, 60), otaki=(82, 19, 60), otama=(82, 18, 64), rokurota=(78, 18, 65), ryonen=(93, 19, 58), sayo=(82, 28, 80), shino=(82, 15, 62), sumi=(78, 17, 65), tanmonoya=(82, 18, 62), tomori=(78, 21, 65), tsuzuri=(78, 18, 65), zenimaru=(78, 20, 68),
         yasuke=(124, 85, 193, 1.6), nanashi=(298, 115, 235, 1.5), oboro=(78, 10, 65), yoko=(67, 5, 140, 1.25), nekomata=(77, 18, 115, 1.35), mamedanuki=(97, 15, 80, 1.5), nue=(103, 40, 130, 1.4), shiro=(103, 45, 120, 1.4))
def pics(out):
    for k, (f, b) in P.items():
        im = Image.open(R+f).convert('RGBA'); w, h = im.size; im = Image.alpha_composite(Image.new('RGBA', im.size, '#3e4a45'), im).convert('RGB')
        if f.startswith('wiki') and not b: b = (0, 0, 300, 300)
        elif k in PET: x, y, s = PET[k]; b = (x*w, y*h, x*w+s*w, y*h+s*w)
        elif not b: s = h*.5; c = w*(.25 if k == 'haha' else .185); b = (c-s/2, 0, c+s/2, s)
        u = (b[2]-b[0])/156; cx, t, c, *m = H[k]; m = m[0] if m else 1.8; n = (c-t)*m*u; x = b[0]+cx*u-n/2; y = max(0, b[1]+(t-(c-t)*(m-1)*.42)*u); assert x >= 0 and x+n <= w+1, k
        im.crop((round(x), round(y), round(x)+round(n), round(y)+round(n))).resize((176, 176), 3).save(f'{out}/s_{k}.jpg', quality=84)
        if k in Y: im.crop((304, 0, 604, 300)).resize((88, 88), 3).save(f'{out}/s_{k}_y.jpg', quality=84)
# 線：k=血縁・夫婦 r=差し出した t=助け・つながり h=隠し事。人：（鍵, 名, 一言, x, y[, 絵]）。絵の無い人は、名の札だけ
A, B, C, D = (70, 48), (288, 48), (70, 226), (288, 226)
BLOCK = [
 ('c', '名無しをめぐる人々', 530, [('tomori', '燈', '灯ノ里の長', 62, 62), ('mio', '澪', '百年前に選ばれた', 180, 62), ('oboro', '朧（面の剣士）', '初代の禍狩。\n要石を砕いた', 298, 62), ('nanashi', '名無し', '今回、選ばれた本人', 180, 272), ('yoko', 'およう', '二人目の主人公。\n嘆きの声の主', 62, 440), ('chochin', '提灯の子', '', 180, 450), ('shiro', 'シロ', 'お供', 298, 440)],
  [('k', 'mio', 'oboro', '伴侶', 0, 0), ('r', 'tomori', 'nanashi', '名無しを選び、\n後で助けた', -16, 4), ('t', 'oboro', 'nanashi', '裏ノ里で、\n隣を照らす', 16, 8), ('t', 'yoko', 'nanashi', '湯治宿で\n出会う', -26, -4), ('t', 'chochin', 'nanashi', '自分の家\nの灯り', 0, 6), ('t', 'shiro', 'nanashi', '飼い犬。\n忘れなかった', 30, -4)]),
 ('c', 'およう編', 150, [('haha', 'おようの母', '', *A), ('yoko', 'およう', '昭和の学校の生徒', *B)], [('k', 'haha', 'yoko', '母と娘。母は、\n娘を忘れてしまった', 0, 0)]),
 ('c', '里の人と、名無し', 790, [('tsuzuri', '綴', '書記。妖怪が人だと\n知って黙っていた', 62, 62), ('chiyo', '千代', '薬師。名無しの\n傷を診ている', 298, 62), ('sumi', '澄', '門番。名無しの家の\n灯りを、知らずに灯す', 62, 216), ('kotaro', '小太郎', '里の子。名無しの家を\n知っている', 298, 216), ('gensai', '玄斎', '長老。もう一度、\n名隠しをしようとする', 62, 370), ('zenimaru', '銭丸', '行商人。正体は狸。\n湯治宿へ案内する', 298, 370), ('tanmonoya', '着物屋の女主人', '着せ替えを\n用意してくれる', 62, 524), ('kaihatsu', '開発者', '刀「結灯」をくれる', 298, 524), ('musume', '花の着物の女の子', '素材をくれる', 180, 678)], []),
 ('l', '第一章　赤鬼', 322, [('yoriai', '村の寄合', '', *A), ('yasuke', '弥助', '木こり。赤鬼', *B), ('mamedanuki', '豆狸', 'お供', *C), ('hatsu', 'ハツ', '茶屋の女主人。\n団子を一つ多く作る', *D)],
  [('r', 'yoriai', 'yasuke', '家族を養う約束で\n山へやった', 0, 0), ('k', 'yasuke', 'hatsu', '父と長女', 0, 0), ('t', 'mamedanuki', 'yasuke', '握り飯を\nもらった', 0, 0)]),
 ('l', '第二章　大天狗', 306, [('jushoku', '寺の住職', '', *A), ('enkei', '円慶', '僧。大天狗', *B), ('ryonen', '了念', '若い僧', *D)],
  [('r', 'jushoku', 'enkei', '一人だけ反対した\n円慶の名を消した', 0, 0), ('t', 'ryonen', 'enkei', '鐘に、名を彫って残した', -34, 0)]),
 ('l', '第三章　牛鬼', 306, [('otaki', 'おたき', '沼の村の世話役', *A), ('rokurota', '六郎太', '里の刀鍛冶', *B), ('nekomata', '猫又', 'お供', *C), ('sayo', '小夜', '牛鬼', *D)],
  [('h', 'otaki', 'rokurota', '娘を思い出さない\nように仕向けた', 0, 0), ('kr', 'rokurota', 'sayo', '父と娘。\n父が差し出した', 0, -2), ('t', 'nekomata', 'sayo', '余った飯を\nもらった', 0, 0)]),
 ('l', '第四章　絡新婦', 442, [('matsu', 'まつ', '祖母', 62, 34), ('hana', 'はな', '母', 180, 34), ('okinu', 'お絹', '姉。絡新婦', 70, 186), ('oito', 'お糸', '妹', 288, 186), ('itono', '糸乃', '里の繕い手', 288, 362)],
  [('k', 'matsu', 'hana', '', 0, 0), ('k', 'okinu', 'oito', '妹の代わりに、\n自分の名を書いた', 0, 0), ('k', 'oito', 'itono', '子孫', 0, 0)]),
 ('r', '第五章　骨女', 306, [('sobe', '宗兵衛', '', *A), ('shino', '志乃', '三味線弾き。骨女', *B), ('banto', '番頭', '名無しに\n前にも会っている', *D)],
  [('k', 'sobe', 'shino', '夫婦。迎えの約束を、\n霧で忘れた', 0, 0), ('h', 'banto', 'shino', '夫は来ないと、\n街の皆で隠した', -20, 0)]),
 ('r', '第七章　海坊主', 150, [('namie', '波江', '忘れ浜の長', *A), ('nadakichi', '灘吉', '灯台守。海坊主', *B)],
  [('r', 'namie', 'nadakichi', '村の全員のくじで\n選び、忘れずにいる', 0, 0)]),
 ('r', '第八章　鵺', 420, [('mio', '澪', '朧の伴侶', 62, 48), ('genji', '源次', '橋大工', 180, 48), ('otama', 'おたま', 'かくれんぼの子', 298, 48), ('nue', '鵺', '三人が混ざった姿', 180, 198), ('okami', '女将', '湯治宿の主', 180, 350)],
  [('t', 'mio', 'nue', '', 0, 0), ('t', 'genji', 'nue', '', 0, 0), ('t', 'otama', 'nue', '', 0, 0), ('h', 'okami', 'nue', '人でないと知って、泊めている', 0, 0)]),
 ('r', '第十章　九尾（構想）', 320, [('kitsunemen', '狐面の案内人', '', 74, 40), ('tamao', '玉緒', '', 288, 40)], [('t', 'kitsunemen', 'tamao', '仕えた', 0, 0)]),
 ('r', '第十一章　酒呑童子（構想）', 306, [('ibaraki', '茨木童子', '', *A), ('shuten', '酒呑童子', '', *B), ('ibuki', '伊吹', '狩り仲間', *C), ('tomori', '燈', '灯ノ里の長', *D)],
  [('t', 'ibaraki', 'shuten', '片腕', 0, 0), ('t', 'tomori', 'shuten', '幼なじみ', 0, 0), ('t', 'ibuki', 'shuten', '集落に\n残る', 0, 0)]),
]
SATO = {'tomori', 'rokurota', 'hatsu', 'itono', 'ibuki'}
NINE = [('yasuke', '弥助'), ('enkei', '円慶'), ('sayo', '小夜'), ('okinu', 'お絹'), ('shino', '志乃'), ('nadakichi', '灘吉'), ('mio', '澪'), ('genji', '源次'), ('otama', 'おたま'), ('nanashi', '名無し')]
e = html.escape
def rich(x, y, t, cls, lh, bg=False): # 何行かの字。bg: 線の上に置く時、紙の色で縁どる
    L = t.split('\n'); y0 = y-(len(L)-1)*lh/2 if bg else y; return f'<text class="{cls}" text-anchor="middle">'+''.join(f'<tspan x="{x:g}" y="{y0+i*lh:g}">{e(l)}</tspan>' for i, l in enumerate(L))+'</text>'
def block(b, link):
    col, title, H, N, E = b; at = {n[0]: n for n in N}; o = []; top = []
    size = lambda k: 46 if k == 'nanashi' else 32
    def half(k, dx, dy): # 人の枠から出る所まで
        w, h = (size(k)+4,)*2 if k in P else (len(at[k][1])*8+14, 19); s = min(w/abs(dx) if dx else 9e9, h/abs(dy) if dy else 9e9); return s
    if title.startswith('第四章'): o.append('<path class="k" d="M180 74V104M70 150V104H288V166"/>')
    if title.startswith('里の人'): o.append('<path class="t" d="M180 0V640M98 62H262M98 216H262M98 370H262M98 524H262"/>')
    if title.startswith('第十章'):
        o.append('<path class="t" d="M288 60V134H180V152"/>'); top.append(rich(180, 170, '九本の尾は、選ばれた九人の記憶。十人目が、名無し', 'lb', 16))
        for i, (k, n) in enumerate(NINE):
            x, y = 36+i % 5*72, 212+i//5*72
            top.append((f'<image href="img/s_{k}.jpg" x="{x-20}" y="{y-20}" width="40" height="40"/><rect class="fr{" me" if k == "nanashi" else ""}" x="{x-20}" y="{y-20}" width="40" height="40"/>' if k else f'<rect class="no" x="{x-20}" y="{y-20}" width="40" height="40"/>'+rich(x, y+5, n[0], 'nm', 0))+rich(x, y+35, n, 'sb', 0))
    for kind, a, c, t, dx, dy in E:
        (x0, y0), (x1, y1) = at[a][3:5], at[c][3:5]; X, Y_ = x1-x0, y1-y0; s, u = half(a, X, Y_), half(c, X, Y_)
        flat = abs(Y_) < 20; side = not flat and abs(X) > abs(Y_) # 横の線・横から顔の脇へ入る斜めの線
        if Y_ > 40 and a in P and not side: s = max(s, (size(a)+22+16*len(at[a][2].split('\n'))*bool(at[a][2]))/Y_) # 下へ出る線は、名の下から
        if Y_ < -40 and c in P and not side: u = max(u, (size(c)+22+16*len(at[c][2].split('\n'))*bool(at[c][2]))/-Y_)
        if Y_ < 0 and side: u = half(c, X, Y_)
        if Y_ < -40 and c not in P and not side: u = max(u, (40 if at[c][2] else 20)/-Y_)
        if Y_ > 40 and a not in P and not side: s = max(s, (40 if at[a][2] else 20)/Y_)
        q = (x0+X*s, y0+Y_*s, x1-X*u, y1-Y_*u); d = 'M%.0f %.0fL%.0f %.0f' % q
        o += [f'<path class="{k}" d="{d}"{" marker-end=" + chr(34) + "url(#ya)" + chr(34) if k == "r" else ""}{" transform=" + chr(34) + "translate(5)" + chr(34) if kind == "kr" and k == "r" else ""}/>' for k in kind]
        if t: # 横の線は、字を上と下に分ける。ほかは、字の下に紙の色を敷く
            mx, my, L = (q[0]+q[2])/2+dx, (q[1]+q[3])/2+dy, t.split('\n'); w, h = max(map(len, L))*13+6, len(L)*16+2; cl = 'lb'+(' rd' if 'r' in kind else '')
            top.append(rich(mx, my-9, t, cl, 28) if flat else f'<rect class="bg" x="{mx-w/2:g}" y="{my-h/2:g}" width="{w}" height="{h}"/>'+rich(mx, my+5, t, cl, 16, True))
    for k, n, s, x, y, *_ in N:
        z = size(k); g = ''
        if k in P:
            g = f'<image href="img/s_{k}.jpg" x="{x-z}" y="{y-z}" width="{2*z}" height="{2*z}"/><rect class="fr{" me" if k in ("nanashi", "yoko") else ""}" x="{x-z}" y="{y-z}" width="{2*z}" height="{2*z}"/>'
            yx = x-z-32 if x < 180 else x+z+2
            if k in Y: g += f'<image href="img/s_{k}_y.jpg" x="{yx}" y="{y+z-30}" width="30" height="30"/><rect class="fr" x="{yx}" y="{y+z-30}" width="30" height="30"/>'
            if k in SATO: g += f'<rect class="st" x="{x-z}" y="{y-z}" width="18" height="18"/>'+rich(x-z+9, y-z+13.5, '里', 'stt', 0)
            y2 = y+z+17
        else: w = len(n)*16+16; g = f'<rect class="no" x="{x-w/2}" y="{y-16}" width="{w}" height="32"/>'; y2 = y+6
        g += rich(x, y2, n, 'nm', 0)+(rich(x, y2+(17 if k in P else 26), s, 'sb', 15) if s else '')
        top.append(f'<a href="#{link[k]}">{g}</a>' if k in link else g)
    tx = '、'.join(f'{at[a][1]}と{at[c][1]}（{t}）'.replace('\n', '') for _, a, c, t, *_ in E if t)
    return f'<section class="so"><h2>{e(title)}</h2><svg viewBox="0 0 360 {H}" role="group" aria-label="{e(title+"。"+tx)}">{"".join(o)}{"".join(top)}</svg></section>'
CSS = """#soukan{max-width:1240px}#soukan .cols{display:grid;gap:28px 36px;max-width:440px;margin:auto}#soukan .col{display:grid;gap:28px;align-content:start}
.so h2{font-size:20px!important;margin:0 0 14px!important;padding-bottom:6px}.so svg{display:block;width:100%;height:auto;overflow:visible}.so a{text-decoration:none}
.so path{fill:none;stroke-width:1.5;stroke:#5f574b}.so .k{stroke:#211e1a;stroke-width:4}.so .r{stroke:#b3261a;stroke-width:2.5}.so .h{stroke-dasharray:5 5}
.so .fr{fill:none;stroke:#211e1a;stroke-width:1.5}.so .me{stroke:#b3261a;stroke-width:3}.so .no{fill:#dfd5c1;stroke:#5f574b}.so .st{fill:#211e1a}
.so text{font-family:"Zen Kaku Gothic New","Hiragino Sans",sans-serif;fill:#211e1a}.so .nm{font:700 16px "Shippori Mincho","Hiragino Mincho ProN",serif}.so .sb{font-size:12.5px;fill:#4a4339}.so .stt{font-size:12px;font-weight:700;fill:#ece5d6}
.so .lb{font-size:13px;font-weight:700;}.so .bg{fill:#ece5d6}.so .rd{fill:#a01f14}.so a:hover .nm{text-decoration:underline}
.key{display:flex;flex-wrap:wrap;gap:4px 22px;list-style:none;padding:0!important;max-width:none!important;font-size:15px}.key li{display:flex;align-items:center;gap:8px;margin:0!important}.key svg{width:44px;height:12px}.key b{background:var(--ink);color:var(--kami);font-size:12px;padding:0 5px}.key i{font:700 12px "Shippori Mincho",serif;background:#dfd5c1;border:1px solid #5f574b;padding:0 5px}
@media(min-width:1080px){#soukan .cols{max-width:none;grid-template-columns:repeat(3,minmax(0,1fr))}#soukan .c{order:1}#soukan .l{order:0}#soukan .r{order:2}}"""
def soukan(out, link):
    pics(out+'/img'); K = lambda c, t: f'<li><svg class="so" viewBox="0 0 44 12"><path class="{c}" d="M0 6H{36 if c == "r" else 44}"{" marker-end=" + chr(34) + "url(#ya)" + chr(34) if c == "r" else ""}/></svg>{t}</li>'
    key = '<svg width="0" height="0" style="position:absolute" aria-hidden="true"><marker id="ya" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="11" markerHeight="11" markerUnits="userSpaceOnUse" orient="auto"><path d="M0 0L10 5L0 10z" style="fill:#b3261a;stroke:none"/></marker></svg><ul class="key so">'+K('k', '家族・夫婦')+K('r', '差し出した')+K('t', '助け・つながり')+K('h', '隠していたこと')+'<li><b>里</b>灯ノ里に住む人</li><li><i>名</i>姿がまだ出ていない人</li></ul>'
    return key+'<div class="cols">'+''.join(f'<div class="col {c}">'+''.join(block(b, link) for b in BLOCK if b[0] == c)+'</div>' for c in 'clr')+'</div>'
