"""ロード画面の素材：三つの場面、霧、題字と助言。FONTS=書体の置き場 python tools/rbx_load.py
→ art/rbx/ui/load_*.{jpg,png} と rbx/src/first/Haze.luau（絵が届く前に出す、霧でぼけた同じ場面。通信なしで出せる）"""
import os, numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); O = f'{R}/art/rbx/ui'; F = os.environ['FONTS']; rg = np.random.default_rng(5); G = lambda x, s: cv2.GaussianBlur(x, (0, 0), s)
W, H = 1024, 576; y, x = np.mgrid[0:H, 0:W].astype(np.float32)
def grade(a, sat, vig, con, gain):
    l = (a @ np.array([.3, .59, .11], np.float32))[..., None]; a = l+(a-l)*sat; a = np.clip((a-.30)*con+.30, 0, 1)*gain*(1-vig*np.clip(np.hypot((x-W/2)/(W*.6), (y-H/2)/(H*.62))[..., None]-.35, 0, 1)); n = G(rg.normal(0, 1, (H, W)).astype(np.float32), .7); return np.clip(a+(n/n.std())[..., None]*.014, 0, 1)
def load(n): a = cv2.resize(cv2.imread(f'{R}/art/raw/{n}.jpg'), (W, H), interpolation=cv2.INTER_AREA)[..., ::-1].astype(np.float32)/255; return np.clip(a+(a-G(a, 1.2))*.35, 0, 1)
def third():      # 後から足した場面と、三枚目の題字・助言（四章・五章・催しの討伐）。ほかの絵は書き換えない。python tools/rbx_load.py more
    q0 = f'{R}/rbx/src/first/Haze.luau'; hz = [l for l in open(q0).read().split('\n') if not l.startswith(('\tsando', '\thana', '\tura', '\thama'))]
    a = grade(load('raid_sando')**.96, .74, .5, 1.10, .98); st = rg.bit_generator.state
    for nm, a in (('sando', a), ('hana', grade(load('key_ch5')**1.04, .80, .5, 1.12, .92)), ('ura', grade(load('key_ch6')**1.0, .78, .5, 1.12, .95)), ('hama', grade(load('key_ch7')**1.10, .78, .55, 1.12, .86))):
        cv2.imwrite(f'{O}/load_{nm}.jpg', (a[..., ::-1]*255+.5).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 90]); q = cv2.resize(G(a, 11), (20, 64), interpolation=cv2.INTER_AREA)
        i = next(k for k, l in enumerate(hz) if l.startswith('}')); hz.insert(i, '\t%s = "%s",' % (nm, ''.join('%02x%02x%02x' % tuple(int(v*255) for v in p) for p in q.reshape(-1, 3)))); open(q0, 'w').write('\n'.join(hz))
    rg.bit_generator.state = st; B = lambda s: ImageFont.truetype(f'{F}/yuji-syuku-japanese-400-normal.woff', s); M = lambda s: ImageFont.truetype(f'{F}/shippori-mincho-japanese-700-normal.woff', s); D0 = Image.new('L', (1024, 1024), 0); D = ImageDraw.Draw(D0)
    for w, px, top, gap, size in (('糸の家', 130, 84, 142, 132), ('知らぬが花', 330, 56, 88, 104), ('正月の討伐', 530, 56, 88, 104)):
        for i, c in enumerate(w): D.text((px, top+i*gap), c, font=B(size), fill=255, anchor='mm')
    n = sum(cv2.resize(rg.random((40*k, 40*k)).astype(np.float32), (1024, 1024), interpolation=cv2.INTER_CUBIC)/k for k in (1, 2, 4))/1.75; m0 = np.asarray(D0).astype(np.float32)/255*np.clip((n-.08)*4, .8, 1); D1 = Image.new('L', (1024, 1024), 0); D = ImageDraw.Draw(D1)
    for k, w in enumerate(('四章', '五章')):
        for i, c in enumerate(w): D.text((700+k*130, 60+i*62), c, font=M(50), fill=235, anchor='mm')
    tips = ('糸の無い影が、本物。', '倒れた人形は、もう一度斬れ。', '土が盛り上がったら、その場を離れろ。', '織り目の並びは、三つでひと回り。', '見えない相手は、雪の足跡を追え。', '車輪が燃えたら、道を空けろ。', '茶は、待たせた客から。', '鏡は、嘘を一つだけつく。', '見上げる獣は、前脚と顔を斬れ。', '口に光が集まったら、横へ走れ。', '歯を打ち鳴らしたら、噛みつきが来る。')
    f = M(36); [D.text((512, 492+i*48), t, font=f, fill=245, anchor='mm') for i, t in enumerate(tips)]; assert max(f.getlength(t) for t in tips) < 760
    m1 = np.asarray(D1).astype(np.float32)/255; c = np.clip(m0+m1, 0, 1); sh = np.clip(G(m0, 16)*.75+G(m1, 5)*1.3+G(m1, 1.6)*.6, 0, .85); a = c+sh*(1-c); rgb = np.where(a > 0, c/np.maximum(a, 1e-4), 0)[..., None]*np.array([232, 227, 215])
    Image.fromarray(np.dstack([rgb, a*255]).clip(0, 255).astype(np.uint8)).save(f'{O}/load_text3.png')
    # 四枚目：六章から
    D0 = Image.new('L', (1024, 1024), 0); D = ImageDraw.Draw(D0); D1 = Image.new('L', (1024, 1024), 0); E = ImageDraw.Draw(D1)
    for i, c in enumerate('裏ノ里'): D.text((130, 84+i*142), c, font=B(132), fill=255, anchor='mm')
    for i, c in enumerate('覚えていた村'): D.text((330, 48+i*72), c, font=B(86), fill=255, anchor='mm')
    for k, w in enumerate(('六章', '七章')):
        for i, c in enumerate(w): E.text((610+k*130, 60+i*62), c, font=M(50), fill=235, anchor='mm')
    tips = ('灯りが消えたら、動くな。', '墨の椀には、口を付けるな。', '左右の座敷を、見比べろ。', '書けない名は、書かなくていい。', 'フジツボの下端が出るまで、渡るな。', '読めない字は、水に映せ。', '柄杓を見たら、横へ離れろ。', '灯りの当たる間に、斬り込め。')
    [E.text((512, 492+i*48), t, font=f, fill=245, anchor='mm') for i, t in enumerate(tips)]; assert max(f.getlength(t) for t in tips) < 760
    m0 = np.asarray(D0).astype(np.float32)/255*np.clip((n-.08)*4, .8, 1); m1 = np.asarray(D1).astype(np.float32)/255; c = np.clip(m0+m1, 0, 1); sh = np.clip(G(m0, 16)*.75+G(m1, 5)*1.3+G(m1, 1.6)*.6, 0, .85); a = c+sh*(1-c); rgb = np.where(a > 0, c/np.maximum(a, 1e-4), 0)[..., None]*np.array([232, 227, 215])
    Image.fromarray(np.dstack([rgb, a*255]).clip(0, 255).astype(np.uint8)).save(f'{O}/load_text4.png')
def fourth():      # 五枚目：八章と、陽子編の一章。FONTS=… python tools/rbx_load.py yu（ほかの絵は書き換えない）
    q0 = f'{R}/rbx/src/first/Haze.luau'; hz = [l for l in open(q0).read().split('\n') if not l.startswith('\tyu')]; rg = np.random.default_rng(8); a = grade(load('key_ch8')**1.0, .78, .5, 1.12, .95)
    cv2.imwrite(f'{O}/load_yu.jpg', (a[..., ::-1]*255+.5).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 90]); q = cv2.resize(G(a, 11), (20, 64), interpolation=cv2.INTER_AREA)
    i = next(k for k, l in enumerate(hz) if l.startswith('}')); hz.insert(i, '\tyu = "%s",' % ''.join('%02x%02x%02x' % tuple(int(v*255) for v in p) for p in q.reshape(-1, 3))); open(q0, 'w').write('\n'.join(hz))
    B = lambda s: ImageFont.truetype(f'{F}/yuji-syuku-japanese-400-normal.woff', s); M = lambda s: ImageFont.truetype(f'{F}/shippori-mincho-japanese-700-normal.woff', s); D0 = Image.new('L', (1024, 1024), 0); D = ImageDraw.Draw(D0); D1 = Image.new('L', (1024, 1024), 0); E = ImageDraw.Draw(D1)
    for px, w, g, z in ((130, '席のない教室', 72, 86), (330, '湯けむりの客', 72, 86)):
        for i, c in enumerate(w): D.text((px, 48+i*g), c, font=B(z), fill=255, anchor='mm')
    for k, w in enumerate(('一章', '八章')):
        for i, c in enumerate(w): E.text((610+k*130, 60+i*62), c, font=M(50), fill=235, anchor='mm')
    tips = ('日に焼けていない床が、席の跡。', '人の数と、影の数を、くらべろ。', '土曜の授業は、四時間目まで。', '自分の名には、返事をするな。', '灯が倒れたら、その反対へ。', '曇った鏡にだけ、出る字がある。', '湯気の出ない茶釜を、斬れ。', '湯が光ったら、畳の上へ。')
    f = M(36); [E.text((512, 492+i*48), t, font=f, fill=245, anchor='mm') for i, t in enumerate(tips)]; assert max(f.getlength(t) for t in tips) < 760
    n = sum(cv2.resize(rg.random((40*k, 40*k)).astype(np.float32), (1024, 1024), interpolation=cv2.INTER_CUBIC)/k for k in (1, 2, 4))/1.75
    m0 = np.asarray(D0).astype(np.float32)/255*np.clip((n-.08)*4, .8, 1); m1 = np.asarray(D1).astype(np.float32)/255; c = np.clip(m0+m1, 0, 1); sh = np.clip(G(m0, 16)*.75+G(m1, 5)*1.3+G(m1, 1.6)*.6, 0, .85); a = c+sh*(1-c); rgb = np.where(a > 0, c/np.maximum(a, 1e-4), 0)[..., None]*np.array([232, 227, 215])
    Image.fromarray(np.dstack([rgb, a*255]).clip(0, 255).astype(np.uint8)).save(f'{O}/load_text5.png')
def fifth():      # 陽子編一章：校舎の外（字は五枚目の「席のない教室」）。python tools/rbx_load.py y1
    s = cv2.imread(f'{R}/art/raw/key_y1_soto.jpg')[128:128+280, 2:2+498]; a = cv2.resize(cv2.bilateralFilter(s, 5, 14, 3), (W, H), interpolation=cv2.INTER_LANCZOS4)[..., ::-1].astype(np.float32)/255; a = np.clip(a+(a-G(a, 1.6))*.6, 0, 1)
    a = grade(a**.92, .72, .5, 1.12, 1.); a = np.clip(a+G(np.random.default_rng(21).normal(0, .022, a.shape[:2]).astype(np.float32), .7)[..., None], 0, 1)
    cv2.imwrite(f'{O}/load_y1.jpg', (a[..., ::-1]*255+.5).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 90]); q = cv2.resize(G(a, 11), (20, 64), interpolation=cv2.INTER_AREA); q0 = f'{R}/rbx/src/first/Haze.luau'; hz = [l for l in open(q0).read().split('\n') if not l.startswith('\ty1')]
    i = next(k for k, l in enumerate(hz) if l.startswith('}')); hz.insert(i, '\ty1 = "%s",' % ''.join('%02x%02x%02x' % tuple(int(v*255) for v in p) for p in q.reshape(-1, 3))); open(q0, 'w').write('\n'.join(hz))
import sys
if sys.argv[1:] == ['y1']: fifth(); sys.exit()
if sys.argv[1:] == ['yu']: fourth(); sys.exit()
if sys.argv[1:] == ['more']: third(); sys.exit()
t = load('key_thumb'); m = np.exp(-(((x-528)/80)**2+((y-256)/144)**2)**1.5)[..., None]*.22; t = t*(1-m)+G(t, 32)*1.08*m
S = dict(oni=grade(t**.86, .62, .5, 1.12, 1.0), torii=grade(load('forest_key'), .66, .62, 1.14, .84), shrine=grade(load('ui_shrine')**.88, .72, .4, 1.08, 1.05),
    stair=grade(load('key_ch2')**.94, .72, .55, 1.12, .96), marsh=grade(load('key_ch3')**1.12, .60, .55, 1.12, .82), silk=grade(load("key_ch4"), .62, .55, 1.12, .90)); L = []
for n, a in S.items():
    cv2.imwrite(f'{O}/load_{n}.jpg', (a[..., ::-1]*255+.5).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 90]); q = cv2.resize(G(a, 11), (20, 64), interpolation=cv2.INTER_AREA); L.append('\t%s = "%s",' % (n, ''.join('%02x%02x%02x' % tuple(int(v*255) for v in p) for p in q.reshape(-1, 3))))
open(f'{R}/rbx/src/first/Haze.luau', 'w').write('-- tools/rbx_load.py が書く。横20・縦64の色\nreturn {\n'+'\n'.join(L)+'\n} :: { [string]: string }\n')
# 横につながる霧
fx = sum(np.real(np.fft.ifft2(np.fft.fft2(rg.normal(0, 1, (512, 1024)))*np.exp(-((np.fft.fftfreq(512)[:, None]*512/(k*1.5))**2+(np.fft.fftfreq(1024)[None]*1024/k)**2)))) * 1/np.sqrt(k)/k**.5 for k in (2.2, 4, 7)); fx = (fx-fx.mean())/fx.std(); al = 1/(1+np.exp(-1.5*(fx-.3)))*np.sin(np.linspace(0, np.pi, 512))[:, None]**.8
Image.fromarray(np.dstack([np.full((512, 1024, 3), 255, np.uint8), (al*255).astype(np.uint8)])).save(f'{O}/load_fog.png')
# 文字の一枚
D0 = Image.new('L', (1024, 1024), 0); D = ImageDraw.Draw(D0); B = lambda s: ImageFont.truetype(f'{F}/yuji-syuku-japanese-400-normal.woff', s); M = lambda s: ImageFont.truetype(f'{F}/shippori-mincho-japanese-700-normal.woff', s)
for i, c in enumerate('禍狩'): D.text((130, 130+i*225), c, font=B(216), fill=255, anchor='mm')
for i, c in enumerate('約束'): D.text((360, 130+i*225), c, font=B(196), fill=255, anchor='mm')
for i, c in enumerate('灯ノ里'): D.text((570, 95+i*150), c, font=B(150), fill=255, anchor='mm')
m0 = np.asarray(D0).astype(np.float32)/255; n = sum(cv2.resize(rg.random((40*k, 40*k)).astype(np.float32), (1024, 1024), interpolation=cv2.INTER_CUBIC)/k for k in (1, 2, 4))/1.75; m0 *= np.clip((n-.08)*4, .8, 1)
D1 = Image.new('L', (1024, 1024), 0); D = ImageDraw.Draw(D1)
for i, c in enumerate('一章'): D.text((730, 60+i*62), c, font=M(50), fill=235, anchor='mm')
TIPS = ('金棒が当たる寸前に、見切る。', '突進は、大きな切り株に誘え。', '横振りは懐へ、叩きつけは横へ。', '竹筒の水で、傷を癒やせ。', '膝をついた鬼に、最後の一太刀を。', '持ち帰った素材は、鍛冶場の六郎太へ。', '名を呼ばれても、振り向くな。', '同じ道に見えたら、杭を見ろ。')
f = M(36); [D.text((512, 492+i*48), s, font=f, fill=245, anchor='mm') for i, s in enumerate(TIPS)]; assert max(f.getlength(s) for s in TIPS) < 760, max(f.getlength(s) for s in TIPS)
print([round(f.getlength(s)) for s in TIPS])
f = M(19); CR = ('声　VOICEVOX:東北イタコ　VOICEVOX:玄野武宏　VOICEVOX:雀松朱司', 'VOICEVOX:麒ヶ島宗麟　VOICEVOX:白上虎太郎　VOICEVOX:九州そら　VOICEVOX:東北きりたん', 'VOICEVOX:四国めたん　VOICEVOX:東北ずん子　VOICEVOX:冥鳴ひまり'); assert max(f.getlength(s) for s in CR) < 930; [D.text((512, 861+i*29), s, font=f, fill=235, anchor='mm') for i, s in enumerate(CR)]
m1 = np.asarray(D1).astype(np.float32)/255
b = cv2.imread(f'{O}/sheet.png', -1) if os.path.exists(f'{O}/sheet.png') else None
u = np.arange(1024)/1023; ed = 9*np.clip(np.minimum(u*30, (1-u)*9), 0, 1); nz = cv2.resize(rg.normal(0, 1, (1, 90)).astype(np.float32), (1024, 1), interpolation=cv2.INTER_CUBIC)[0]; st = np.zeros((1024, 1024), np.float32); yy = np.arange(1024)[:, None]; dry = cv2.resize(rg.random((14, 22)).astype(np.float32), (1024, 28), interpolation=cv2.INTER_LINEAR)
st[936:964] = np.clip(ed[None]+nz[None]*1.4-np.abs(yy[936:964]-950), 0, 1)*np.clip((dry-.32*u[None]**2)*6, .25, 1)
c = np.clip(m0+m1+st, 0, 1); sh = np.clip(G(m0, 16)*.75+G(m1, 5)*1.3+G(m1, 1.6)*.6, 0, .85); a = c+sh*(1-c); rgb = np.where(a > 0, c/np.maximum(a, 1e-4), 0)[..., None]*np.array([232, 227, 215])
Image.fromarray(np.dstack([rgb, a*255]).clip(0, 255).astype(np.uint8)).save(f'{O}/load_text.png')

# 二章・三章の題字と助言（助言は四行ずつ）
D0 = Image.new('L', (1024, 1024), 0); D = ImageDraw.Draw(D0)
for i, c in enumerate('異議なし'): D.text((130, 68+i*108), c, font=B(128), fill=255, anchor='mm')
for i, c in enumerate('二人分の膳'): D.text((360, 56+i*88), c, font=B(104), fill=255, anchor='mm')
m0 = np.asarray(D0).astype(np.float32)/255*np.clip((n-.08)*4, .8, 1); D1 = Image.new('L', (1024, 1024), 0); D = ImageDraw.Draw(D1)
for k, w in enumerate(('二章', '三章')):
    for i, c in enumerate(w): D.text((610+k*130, 60+i*62), c, font=M(50), fill=235, anchor='mm')
TIPS = ('翼が広がったら、横へ走れ。', '宙にいる間は、板木を鳴らせ。', '木魚は、鳴る前に斬れ。', '字の癖は、嘘をつけない。', '皿の水がこぼれれば、河童は弱る。', '壁の上の敵は、鈴の音で落とせ。', '泥の手には、立ち止まるな。', '子どもの唄を、よく聞いておけ。')
f = M(36); [D.text((512, 492+i*48), s, font=f, fill=245, anchor='mm') for i, s in enumerate(TIPS)]; assert max(f.getlength(s) for s in TIPS) < 760
m1 = np.asarray(D1).astype(np.float32)/255; c = np.clip(m0+m1, 0, 1); sh = np.clip(G(m0, 16)*.75+G(m1, 5)*1.3+G(m1, 1.6)*.6, 0, .85); a = c+sh*(1-c); rgb = np.where(a > 0, c/np.maximum(a, 1e-4), 0)[..., None]*np.array([232, 227, 215])
Image.fromarray(np.dstack([rgb, a*255]).clip(0, 255).astype(np.uint8)).save(f'{O}/load_text2.png')
third()
