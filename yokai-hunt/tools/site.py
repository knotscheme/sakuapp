"""自前の攻略サイト。wiki/*.txt（攻略wikiと同じ原稿）から一枚のページを組み立てる。  python tools/site.py 出力先
答えと物語（ネタバレ）は、押すまで隠す。原稿を直したら、もう一度流し、tools/site_check.js で全部のボタンを試す。"""
import subprocess, sys, os, re, html, shutil, glob, json; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import site_soukan
from PIL import Image
R = os.path.dirname(os.path.abspath(__file__))+'/../'; OUT = sys.argv[1]; os.makedirs(OUT+'/img', exist_ok=True)
CH = [os.path.basename(f)[:-4] for f in glob.glob(R+'wiki/第*章*.txt')]; KAN = '一二三四五六七八九十'
num = lambda t: (lambda k: KAN.index(k)+1 if len(k) == 1 else 10+KAN.index(k[1])+1)(re.match('第(.+?)章', t)[1])
CH.sort(key=num)
ID = {'はじめに': 'start', '一日にやること': 'daily', '次の更新': 'next', '里の人々': 'people', '里でできること': 'village', 'お供一覧': 'pets', '着せ替え': 'outfits', '正月の討伐　大獅子': 'raid', '刀一覧': 'swords', '奥義一覧': 'ougi', 'お守り一覧': 'charms',
      '素材一覧': 'materials', '妖怪一覧': 'yokai', '登場人物': 'cast', '相関図': 'soukan', '手紙一覧': 'letters', '世界と真相': 'truth', 'FrontPage': 'top', **{c: f'ch{num(c)}' for c in CH}}
FIRST = {'刀一覧': 'katana.jpg', '妖怪一覧': 'yokai.jpg', '正月の討伐　大獅子': 'raid.jpg', **{c: f'ch{num(c)}.jpg' for c in CH}} # 原稿で「画像を入れる」ボタンになっている所の絵
STATE = lambda n: '' if n <= 7 else '構想'
ALT = dict(mv='動く様子', map='絵図', play='ゲームの画面', ch='章の絵', p='人物の絵', sw='刀と鞘')
used = set(); mov = []
MOV = lambda n: 'og_kyubi' if n == 'mv_kyubi.webp' else n[:-5].replace('mv_ogs_', 'og_') if n.startswith('mv_ogs_') else None # wiki では webp、サイトでは mp4 で見せる物
def pic(n, cls=''):
    if MOV(n): return f'<video src="mov/{MOV(n)}.mp4" poster="mov/{MOV(n)}.jpg" width="960" height="540" muted loop playsinline preload="none" aria-label="動く様子"></video>' if not mov.append(MOV(n)) else ''
    used.add(n); w, h = Image.open(R+'wiki/img/'+n).size; return f'<img {cls} src="img/{n}" width="{w}" height="{h}" loading="lazy" alt="{ALT.get(re.match("[a-z]+", n)[0], "画像")}">'
def inline(t):
    t = html.escape(t, quote=False).replace('&amp;br;', '<br>')
    t = re.sub(r"''(.+?)''", r'<b>\1</b>', t)
    t = re.sub(r'&amp;color\(red\)\{(.*?)\};', r'<button class="ans" aria-expanded="false"><i>答えを見る</i><span hidden>\1</span></button>', t)
    def ln(m):
        a, _, b = m[1].partition('&gt;'); b = b or a
        return f'<a href="{b}" rel="noopener">{a}</a>' if b.startswith('http') else f'<a href="#{ID[b]}">{a}</a>'
    return re.sub(r'\[\[(.+?)\]\]', ln, t)
def table(rows):
    head = [r for r in rows if r.endswith('|h')]; body = [r for r in rows if not re.search(r'\|[hc]$', r)]; cut = lambda r: re.sub(r'\|h?$', '', r)[1:].split('|')
    n = max(len(cut(r)) for r in rows); num_ = head and n >= 6
    cell = lambda c, k='td': f'<{"th" if c[:1] == "~" else k}>{inline(c.lstrip("~"))}</{"th" if c[:1] == "~" else k}>'
    return f'<div class="scroll"><table class="{"stack" if head and n >= 4 and not num_ else ""}{" kv" if not head else ""}{" num" if num_ else ""}">' + (f'<thead><tr>{"".join(cell(c, "th") for c in cut(head[0]))}</tr></thead>' if head else '') + '<tbody>' + ''.join('<tr>'+''.join(cell(c) for c in cut(r))+'</tr>' for r in body) + '</tbody></table></div>'
def page(name):
    L = open(R+f'wiki/{name}.txt').read().split('\n'); o, toc, sub, i, sec, spoil = [], [], [], 0, False, False; title = name
    def close():
        nonlocal sec, spoil
        if sec: o.append('</div></details></section>' if spoil else '</section>')
        sec = spoil = False
    while i < len(L):
        l = L[i].strip(); i += 1
        if not l: continue
        if l == '#contents': o.append('<!--toc-->'); continue
        m = re.match(r'(\*{1,3})(.+)', l)
        if m and len(m[1]) == 1: title = m[2]; continue
        if m and len(m[1]) == 2:
            close(); sec = True; spoil = 'ネタバレ' in m[2] and 'もっと' not in m[2]; k = f'{ID[name]}-{len(toc)+1}'; toc.append((k, m[2])); o.append(f'<section id="{k}" class="{"who" if name == "登場人物" else ""}"><h2>{inline(m[2])}</h2>'+('<details><summary>物語の内容を読む</summary><div>' if spoil else '')); continue
        if m: sub.append(m[2]); o.append(f'<h3 id="{ID[name]}-i{len(sub)}">{inline(m[2])}</h3>'); continue
        m = re.match(r'&attachref\(([^,)]*)[^;]*;$', l)
        if m:
            f = m[1] or FIRST.get(name)
            if f == 'soukan.jpg': o.append(SOU); continue # サイトでは、絵でなく、押せる図にする
            if f: o.append('<figure>'+pic(f)+'</figure>')
            continue
        if l[0] in '-+':
            t = 'ul' if l[0] == '-' else 'ol'; k = [l]
            while i < len(L) and L[i][:1] == l[0]: k.append(L[i]); i += 1
            o.append(f'<{t}>'+''.join(f'<li>{inline(x[1:].strip())}</li>' for x in k)+f'</{t}>'); continue
        if l[0] == '|':
            k = [l]
            while i < len(L) and L[i][:1] == '|': k.append(L[i].strip()); i += 1
            if sub and '名寄せ' in sub[-1] and k[0][:2] == '|~' and not k[0].endswith('h'): k = [x if 'color(red)' in x else re.sub(r'^(\|~[^|]+\|)(.+)\|$', r'\1&color(red){\2};|', x) for x in k] # 名寄せの答えも、押すまで隠す
            o.append(table(k)); continue
        o.append(f'<p>{inline(l)}</p>')
    close(); b = ''.join(o)
    if name == '刀一覧': # 能力の表の名から、その刀の絵へ飛べるように
        for j, t in enumerate(sub, 1): b = b.replace(f'<tr><td>{t}</td>', f'<tr><td><a href="#swords-i{j}">{t}</a></td>', 1)
        n = iter(range(1, 99)); b = re.sub('href="#ougi"', lambda m: f'href="#ougi-{next(n)}"', b) # 奥義の名から、その動く絵へ
    nav = '<nav class="toc" aria-label="このページの見出し">'+''.join(f'<a href="#{k}">{html.escape(re.sub("（.*", "", t))}</a>' for k, t in toc)+'</nav>' if len(toc) > 2 else ''
    b = b.replace('<!--toc-->', nav, 1).replace('<!--toc-->', ''); t = re.sub('【.+?】', '', title); st = re.search('【(.+?)】', title); m = re.match('(第.+?章)　(.+?)(（.+)?$', t)
    return f'<article id="{ID[name]}" data-t="{html.escape(name)}" hidden><h1>'+(f'<small>{m[1]}</small>{m[2]}<em>{(m[3] or "").strip("（）")}</em>' if m else html.escape(t))+(f'<mark>{st[1]}</mark>' if st else '')+f'</h1>{b}</article>'
GROUP = [('まず読む', ['はじめに', '一日にやること', '次の更新']), ('章の攻略', CH), ('里と仲間', ['里の人々', '里でできること', 'お供一覧', '着せ替え']), ('催し', ['正月の討伐　大獅子']), ('一覧', ['刀一覧', '奥義一覧', 'お守り一覧', '素材一覧', '妖怪一覧']), ('物語（ネタバレ）', ['相関図', '登場人物', '手紙一覧', '世界と真相'])]
KEY = ['forest_key']+[f'key_ch{i}' for i in range(2, 8)]
def raw(src, n, w): im = Image.open(R+src).convert('RGB'); im = im.resize((w, round(w*im.height/im.width)), 3) if im.width > w else im; im.save(f'{OUT}/img/{n}', quality=84, optimize=True, progressive=True)
raw('art/raw/key_thumb.jpg', 'hero.jpg', 1920)
for i, k in enumerate(KEY): raw(f'art/raw/{k}.jpg', f'key{i+1}.jpg', 900)
link = lambda n, t=None: f'<a href="#{ID[n]}">{html.escape(t or n)}</a>'
menu = ''.join(f'<h2>{g}</h2><ul>'+''.join(f'<li>{link(n)}</li>' for n in l)+'</ul>' for g, l in GROUP)
cards = ''.join(f'<a href="#ch{i}"><img src="img/key{i}.jpg" alt="" loading="lazy"><span><small>第{n[1:n.index("章")]}章</small>{n.split("　")[1]}</span>'+(f'<mark>{STATE(i)}</mark>' if STATE(i) else '')+'</a>' for i, n in enumerate(CH, 1) if i <= 7)
later = ''.join(f'<li><a href="#ch{i}"><small>第{n[1:n.index("章")]}章</small>{n.split("　")[1]}</a></li>' for i, n in enumerate(CH, 1) if i > 7)
PEO = 'tomori rokurota hatsu tsuzuri chiyo ibuki sumi kotaro gensai zenimaru itono'.split(); PN = '燈 六郎太 ハツ 綴 千代 伊吹 澄 小太郎 玄斎 銭丸 糸乃'.split()
people = ''.join(f'<li>{pic(f"p_{p}.jpg")}<span>{n}</span></li>' for p, n in zip(PEO, PN))
CAST = {re.sub('（.*', '', l[2:].strip()): f'cast-{i}' for i, l in enumerate([l for l in open(R+'wiki/登場人物.txt') if l.startswith('**')], 1)} # 相関図の人から、紹介へ飛ぶ先
link_ = {n[0]: CAST[k] for b in site_soukan.BLOCK for n in b[3] for k in (n[1].replace('朧（面の剣士）', '面の剣士'),) if k in CAST}
SOU = site_soukan.soukan(OUT, link_)
arts = ''.join(page(n) for _, l in GROUP for n in l)
T = open(R+'tools/site_page.html').read()
for k, v in dict(MENU=menu, CARDS=cards, LATER=later, HERO=open(R+'tools/site_hero.js').read(), PEOPLE=people, ARTS=arts, SOUCSS=site_soukan.CSS).items(): T = T.replace('{{'+k+'}}', v)
used |= {'mv_shishi.webp', 'mv_nekomata.webp', 'play_irai.jpg', 'isho.jpg', 'sw_muen.jpg', 'sw_kaeribi.jpg', 'sw_yuibi.jpg', 'mv_look_uragoromo.webp', 'mv_mamedanuki.webp'}
for n in used: shutil.copy(R+'wiki/img/'+n, OUT+'/img/'+n)
for n in ('hero.webp', 'hero_k.png'): shutil.copy(R+'art/site/'+n, OUT+'/img/'+n)
os.makedirs(OUT+'/mov', exist_ok=True)
for n in set(mov):
    shutil.copy(R+f'wiki/mov/{n}.mp4', OUT+f'/mov/{n}.mp4'); at = '6' if n == 'og_kyubi' else str(round(.62*float(subprocess.check_output(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', R+f'wiki/mov/{n}.mp4'])), 2))
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-ss', at, '-i', R+f'wiki/mov/{n}.mp4', '-frames:v', '1', '-q:v', '5', OUT+f'/mov/{n}.jpg'], check=True) # 動く前と、動かせない時に見せる絵
open(OUT+'/index.html', 'w').write(T); print('頁', len(ID), '画像', len(os.listdir(OUT+'/img')), 'HTML', len(T.encode())//1024, 'KB', '全部', sum(os.path.getsize(f) for f in glob.glob(OUT+'/**/*.*', recursive=True))//1024, 'KB')
