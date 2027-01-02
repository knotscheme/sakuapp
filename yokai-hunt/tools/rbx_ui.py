"""画面の文字（明朝・筆）と、墨の斬撃・火花・煙・ボタンの絵を計算で描く。
文字は Shippori Mincho と Yuji Syuku（どちらも SIL Open Font License 1.1）を絵に焼く。FONTS=書体の置き場 python tools/rbx_ui.py"""
import glob, os, re, sys, numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); O = f'{ROOT}/art/rbx/ui'; F = os.environ['FONTS']; os.makedirs(O, exist_ok=True); R = np.random.default_rng(11)
def save(n, rgb, a): cv2.imwrite(f'{O}/{n}.png', np.dstack([np.clip(rgb, 0, 1)[..., ::-1]*255, np.clip(a, 0, 1)*255]).astype(np.uint8))
def noise(h, w, fy, fx, o=4, seed=0):
    r = np.random.default_rng(seed); z = np.zeros((h, w), np.float32); k = 1.
    for i in range(o): z += k*cv2.resize(r.random((max(2, int(fy*2**i)), max(2, int(fx*2**i)))).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC); k *= .5
    z -= z.min(); return z/z.max()
st = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
white = lambda a: np.ones(a.shape+(3,))
# ---- 文字
src = ''.join(re.sub(r'--.*', '', open(p).read()) for p in glob.glob(f'{ROOT}/rbx/src/client/*.luau')+[f'{ROOT}/rbx/src/shared/Config.luau', f'{ROOT}/rbx/src/shared/Voice.luau', f'{ROOT}/rbx/src/shared/Yu.luau', f'{ROOT}/rbx/src/shared/Yokai.luau', f'{ROOT}/rbx/src/shared/Outfit.luau', f'{ROOT}/rbx/src/shared/Buff.luau', f'{ROOT}/rbx/src/shared/Ido.luau', f'{ROOT}/rbx/src/shared/Otomo.luau', f'{ROOT}/rbx/src/shared/Irai.luau', f'{ROOT}/rbx/src/shared/Trace.luau', f'{ROOT}/rbx/src/shared/Room.luau', f'{ROOT}/rbx/src/shared/Forge.luau', f'{ROOT}/rbx/src/shared/Stage.luau', f'{ROOT}/rbx/src/shared/Story.luau', f'{ROOT}/rbx/src/shared/Tale.luau', f'{ROOT}/rbx/src/shared/Letters.luau', f'{ROOT}/rbx/src/shared/ChartData.luau'])
kana = ''.join(chr(c) for c in [*range(0x3041, 0x3094), *range(0x30a1, 0x30f7), 0x30fc])
chars = sorted(set(c for c in src if ord(c) > 0x2000 and c not in '　\n')|set(kana)|set('、。「」『』…・！？（）【】〜“”×／')|set(map(chr, range(0x21, 0x7f))))
def lacks(font, cs):      # 書体に無い字は「☒」になる。その形と同じ字を探す
    ft = ImageFont.truetype(f'{F}/{font}', 40); pic = lambda c: bytes(ft.getmask(c)); no = pic(chr(0xFFFF)); return [c for c in cs if pic(c) == no]
OLD = open(f'{ROOT}/rbx/src/shared/Glyph.luau').read()
def keep(name, cs):      # 前に焼いた並びを保ち、新しい字だけを後ろへ足す（送り直す絵を減らす）
    t = re.search(r'\b'+name[-1]+r' = \{ cell.*?map = \{(.*?)\} \}(?:,| \})', OLD, re.S).group(1); q = [(int(a), int(c), int(b), re.sub(r'\\(.)', r'\1', k)) for k, a, b, c in re.findall(r'\["((?:\\.|[^"\\])+)"\] = \{ (\d+), (\d+), (\d+),', t)]; o = [k for *_, k in sorted(q)]
    n = [c for c in cs if c not in set(o)]; print(name, '前', len(o), '新しい字', len(n), ''.join(n)); return o+n
def bake(name, font, size, cell, cs):
    cs = keep(name, cs)
    assert not lacks(font, cs), f'書体に無い字: {lacks(font, cs)}'
    ft = ImageFont.truetype(f'{F}/{font}', size); n = 1024//cell; out = {}; pages = []
    for i, c in enumerate(cs):
        p, k = divmod(i, n*n)
        if p == len(pages): pages.append(Image.new('L', (1024, 1024)))
        y, x = divmod(k, n); adv = ft.getlength(c); ImageDraw.Draw(pages[p]).text((x*cell+(cell-adv)/2, y*cell+cell*.5), c, font=ft, fill=255, anchor='lm'); out[c] = (p, x*cell, y*cell, round(adv/size, 3))
    for p, im in enumerate(pages):
        a = np.asarray(im).astype(np.float32)/255; sh = np.clip(cv2.GaussianBlur(a, (0, 0), size/22)*1.5, 0, 1)*.62; al = a+(1-a)*sh
        save(f'{name}{p}', np.repeat((a/np.maximum(al, 1e-3))[..., None], 3, 2), al) # 白い字に、暗いにじみを一緒に焼く
        save(f'type_{dict(type_m="p", type_b="r", type_k="q")[name]}{p}', white(a), a) # 紙の上の字は、にじみ無し
    return out, len(pages)
body, nb = bake('type_m', 'shippori-mincho-japanese-700-normal.woff', 52, 64, chars)
big = sorted(set('鵺澪源次おたま松竹梅九つ火千年狐の嫁入り祓い了極秀良雛流餓え本降り三番風鬼の腕明千枚喰い尽くし骨雨薬忘れ遠い約束無銘白流し飢村骨時雨辻風約束鍛冶場身支度打つ作るえ鍛禍狩無双斬避跳見切水赤鬼霧竹森第一二三四五六七八九十章約束祓了影呑百夜断連切株の広場祓い了に呑まれた奥義満溜形代空地迷薪割餓唐傘鎌鼬ち話す次へ行く読む見る調べ名寄せ弥助拾置開選く0123456789'))
rd = lambda n: re.sub(r'--.*', '', open(f'{ROOT}/rbx/src/{n}.luau').read()); J = lambda t: set(c for c in t if ord(c) > 0x2000 and c not in '　')
for f_ in ('Main.client', 'Quest1', 'Quest2', 'Quest3', 'Quest4', 'After', 'Village', 'Gear', 'Hud', 'Meet', 'Option', 'Trade', 'Talk', 'Tome', 'Replay'): t_ = rd('client/'+f_); big += [c for m_ in re.findall(r'Hud\.(?:menu|title)\("([^"]*)"', t_)+re.findall(r'add\("[^"]*", "([^"]*)"', t_)+re.findall(r'nil, "([^"]{1,8})"', t_)+re.findall(r'font = "b"[^\n]*?:set\("([^"]*)"', t_) for c in m_]
big += [*rd('shared/Stage'), *''.join(re.findall(r'(?:name|part) = "([^"]*)"', rd('shared/Tale'))), *''.join(re.findall(r't = "([^"]*)"', rd('shared/Tale'))), *'物語手紙人物書き？', *''.join(re.findall(r'name = "([^"]*)"', rd('shared/Forge')+rd('shared/Yokai')+rd('shared/Config')+rd('shared/Ido'))), *'まだ、水の底思い出の品', *'依頼板今日の済を祓う', *''.join(re.findall(r'title = "([^"]*)"', rd('shared/Irai'))), '燈', *'親声取引']; big = sorted(set(c for c in big if c.isalnum() and ord(c) < 128) & set('0123456789') | J(big))
brush, nr = bake('type_b', 'yuji-syuku-japanese-400-normal.woff', 104, 128, big)
name_, nk = bake('type_k', 'yuji-syuku-japanese-400-normal.woff', 290, 340, sorted(J(''.join(re.findall(r'name = "([^"]*)"', rd('shared/Yokai'))))))      # 名乗りの大きな字
q = lambda c: {'"': '\\"', '\\': '\\\\'}.get(c, c)
tab = lambda d: '{ '+', '.join(f'["{q(c)}"] = {{ {p}, {x}, {y}, {a} }}' for c, (p, x, y, a) in d.items())+' }'
open(f'{ROOT}/rbx/src/shared/Glyph.luau', 'w').write(f'-- tools/rbx_ui.py が書く。文字 = 枚, x, y, 送り幅\nreturn {{ m = {{ cell = 64, size = 52, map = {tab(body)} }}, b = {{ cell = 128, size = 104, map = {tab(brush)} }}, k = {{ cell = 340, size = 290, map = {tab(name_)} }} }}\n'); print('明朝', len(chars), nb, '枚 筆', len(big), nr, '枚')
# ---- 斬撃：刃先側はくっきり、内側は筆のかすれ。手前が太く、走り終わりが細い
def crescent(seed, ink):
    h, w = 512, 1024; y, x = np.mgrid[0:h*2, 0:w*2].astype(np.float32)/2; cx, cy = w/2, h*1.16; dx, dy = (x-cx)/(w*.475), (y-cy)/(h*1.06); r = np.hypot(dx, dy); u = (np.arctan2(-dx, -dy)/(np.pi*.5)*-.5+.5); u = np.clip(u, 0, 1) # 0=左 1=右
    t = np.sin(np.pi*np.clip(u*1.04-.02, 0, 1))**.75*(.35+.65*st(0, .72, u)); W = (.21 if not ink else .30)*t; d = (1.0-r)/np.maximum(W, 1e-3) # 0=外の縁 1=内の縁
    s = cv2.remap(noise(256, 1024, 46, 3, 3, seed), (u*1023).astype(np.float32), (np.clip(d, 0, 1)*255).astype(np.float32), cv2.INTER_LINEAR)
    edge = st(-.03, .02, d)
    if ink: a = edge*st(1.0, .75, d)*st(.18, .45, s+.55*(1-np.clip(d, 0, 1))*st(.0, .3, u)*st(1., .55, u)); a *= t > .02
    else: a = edge*(np.exp(-np.clip(d, 0, 9)*13)*1.+.78*np.exp(-np.clip(d, 0, 9)*3.2)*st(.12, .85, s+.32)+.28*st(1, .2, d)*st(.45, .8, s))*st(0, .10, t)+np.exp(-np.abs(np.minimum(d, 0))*9*np.maximum(W, .02)*30/6)*(d < 0)*.35*st(0, .3, t)
    return cv2.resize(np.clip(a, 0, 1), (w, h), interpolation=cv2.INTER_AREA)
c, k = crescent(3, False), crescent(8, True); a = np.vstack([c, k]); save('fx_slash', white(a), a)
# ---- 当たりの閃き・衝撃の輪・墨しぶき・刃のきらめき
def polar(n): y, x = np.mgrid[0:n, 0:n].astype(np.float32); y, x = (y-n/2+.5)/(n/2), (x-n/2+.5)/(n/2); return np.hypot(x, y), np.arctan2(y, x), x, y
r, th, x, y = polar(512); b = np.zeros((512, 512), np.float32)
for i in range(46): t0 = R.uniform(-np.pi, np.pi); L = R.uniform(.35, .98)*(1 if i % 4 else 1.); w = R.uniform(.006, .022); d = np.abs(np.angle(np.exp(1j*(th-t0))))*r; b = np.maximum(b, np.exp(-(d/(w*np.clip(1-r/L, 0, 1)+1e-4))**2)*(r < L)*st(0, .12, r))
burst = np.clip(b*.95+np.exp(-(r/.16)**2)*1.2+.25*np.exp(-(r/.42)**2), 0, 1)*st(1, .9, r)
n1 = cv2.remap(noise(128, 512, 3, 18, 3, 5), (np.abs(th)/np.pi*511).astype(np.float32), (r*127).astype(np.float32), cv2.INTER_LINEAR); ring = (np.exp(-((r-.88)/.018)**2)+.55*np.clip(1-(.88-r)/.35, 0, 1)*(r < .88)*st(.35, .8, n1))*st(1, .96, r)
s = np.zeros((1024, 1024), np.float32)
for i in range(150): t0 = R.normal(-.3, .75) if i % 3 else R.uniform(-3.14, 3.14); q_ = min(.92, abs(R.normal(0, .42))); L = q_*512; p = (int(512+np.cos(t0)*L), int(512+np.sin(t0)*L)); z = max(2, R.gamma(1.4, 13)*(1.15-q_)); cv2.ellipse(s, p, (int(z*(1+2.2*q_)), int(z)), np.degrees(t0), 0, 360, 1, -1)
splat = cv2.resize(st(.35, .6, cv2.GaussianBlur(s, (0, 0), 5)+.16*(noise(1024, 1024, 40, 40, 3, 9)-.5)), (512, 512), interpolation=cv2.INTER_AREA)
glint = np.clip(np.exp(-np.abs(y)/.012*(1+np.abs(x)*3))*np.exp(-np.abs(x)*3.2)+.7*np.exp(-np.abs(x)/.010*(1+np.abs(y)*5))*np.exp(-np.abs(y)*6)+np.exp(-(r/.07)**2)+.3*np.exp(-(r/.22)**2), 0, 1)*st(1, .85, r)
a = np.vstack([np.hstack([burst, ring]), np.hstack([splat, glint])]); save('fx_hit', white(a), a)
# ---- 粒：火の粉の筋、竹の葉、墨の滴、もくもくと崩れる煙（16コマ）
y, x = np.mgrid[0:256, 0:64].astype(np.float32); v = y/255; a = np.exp(-((x-31.5)/(2+7*st(1, .1, v)*st(0, .1, v)))**2)*st(1, .1, v)*st(0, .06, v); a = np.clip(a*1.3, 0, 1); f = np.zeros((256, 256), np.float32); f[:, 96:160] = a; save('p_spark', white(f), f)
y, x = np.mgrid[0:256, 0:256].astype(np.float32); u = y/255; w = 24*np.clip(np.sin(np.pi*u**.7), 0, 1)**1.2+.3; c_ = 128+16*np.sin(u*2.4); f = st(1, -1, np.abs(x-c_)-w); save('p_leaf', np.dstack([.62+.1*(np.abs(x-c_) < 1.5), .66+0*x, .42+0*x]), f)
# 破れた紙片：四角いが、縁が裂け、折り目で明るさが変わる
y, x = np.mgrid[0:256, 0:256].astype(np.float32); e_ = noise(256, 256, 9, 9, 4, 61)-.5; q0 = (x-128)*.94+(y-128)*.34; q1 = (y-128)*.94-(x-128)*.34; d_ = np.maximum(np.abs(q0+18*e_)/74, np.abs(q1+30*e_)/104); f = st(1.0, .95, d_); g_ = .80+.20*(q1+q0*.35 > 6)-.10*np.exp(-((q1+q0*.35-6)/3)**2)+.12*(noise(256, 256, 30, 30, 3, 62)-.5); save('p_paper', np.dstack([g_, g_, g_]).clip(0, 1), f)
# 結果の判：縁の欠けた朱の四角
y, x = np.mgrid[0:256, 0:256].astype(np.float32); n_ = noise(256, 256, 12, 12, 4, 95)-.5; d_ = (np.abs((x-128)/106)**7+np.abs((y-128)/106)**7)**(1/7)+.09*n_; f = st(1.0, .97, d_)*(1-.8*st(.36, .46, noise(256, 256, 34, 34, 3, 96)*st(.55, 1., d_)))*(1-.4*st(.70, .78, noise(256, 256, 60, 60, 3, 97))); f *= 1-.9*st(.02, .0, np.abs(d_-.86)); g_ = np.clip(1-np.hypot(x-128, y-128)/124, 0, 1)**2.2; save('res', np.ones((256, 512, 3)), np.hstack([f.clip(0, 1), g_]))      # 右=柔らかい明かり
# 無双の画面演出：上=かすれた太い一筆 中=筆の光る縁 下=画面の縁で揺れる墨の炎（1024×340 ずつ）
def musou_sheet():
    out = np.zeros((1024, 1024, 4), np.float32); out[..., :3] = 1; W, H = 1024, 340; y, x = np.mgrid[0:H, 0:W].astype(np.float32); u = x/W; rs = np.random.default_rng(5)
    mid = H/2+16*np.sin(u*2.6+.3)-10*u; half = 118*np.clip(u/.05, 0, 1)**.45*(1-.42*np.clip((u-.45)/.55, 0, 1)**1.3)+1e-3; v = (y-mid)/half
    hair = np.convolve(rs.random(H*2), np.ones(3)/3, 'same'); hv = np.interp(((v+1.2)/2.4*H*1.1).ravel(), np.arange(H*2), hair).reshape(v.shape); long = noise(H, W, 60, 5, 4, 71)      # 穂先の毛筋は横に長い
    dry = np.clip((u-.30)/.70, 0, 1)**1.2*1.15+.25*np.clip(np.abs(v)-.55, 0, 1); rag = .10*(noise(H, W, 24, 30, 4, 72)-.5)+.16*(hv-.5)*(.3+u); body = st(1.02, .93, np.abs(v)+rag)*st(dry-.10, dry+.10, .62*hv+.55*long)*st(1.0, .955, u+.10*(hv-.5)); body[:, :3] = 0
    out[:H, :, 3] = body
    out[H:2*H, :, 3] = np.clip(np.exp(-((v+.86+rag)/.035)**2)*.95+np.exp(-((v+.70+rag)/.10)**2)*.35+st(.80, .92, hv)*st(1.0, .8, np.abs(v))*.5, 0, 1)*np.clip(u/.06, 0, 1)*st(1.0, .8, u)
    n = np.zeros((H, W), np.float32); q = y/H      # q=1 が画面の縁
    for i, (a, sx) in enumerate(((.5, 7), (.32, 15), (.18, 34))): n += a*noise(H, W, 3+3*i, sx*2, 3, 80+i)      # 炎の舌
    side = np.clip(np.minimum(u, 1-u)/.22, 0, 1)**.7; h = .12+.78*np.clip((n-.28)*2.0, 0, 1); f = st(1-h*side, 1-h*side*.55, q); out[2*H:3*H, :, 3] = f
    save('fx_musou', out[..., :3], out[..., 3].clip(0, 1))
musou_sheet()
fr = []; n0 = noise(256, 256, 4, 4, 5, 21); n2 = noise(256, 256, 7, 7, 4, 22); r2, t2, x2, y2 = polar(256)
for i in range(16):
    q_ = i/15; m = np.roll(n0, int(i*5), 0)*.65+np.roll(n2, -int(i*4), 1)*.35; d = r2/(.52+.42*q_**.6); a = st(1., .25, d+.75*(m-.5)*(1+q_*.6))*st(.18+.55*q_, .62+.38*q_, m+.45*(1-q_)); fr.append((np.clip(a, 0, 1)*st(1, .86, r2), .55+.45*np.clip(m*1.2-.25*y2, 0, 1)))
A = np.vstack([np.hstack([fr[j*4+i][0] for i in range(4)]) for j in range(4)]); B = np.vstack([np.hstack([fr[j*4+i][1] for i in range(4)]) for j in range(4)]); save('p_smoke', np.repeat(B[..., None], 3, 2), A)
# ---- 画面の部品：0,0 墨の丸 / 384,0 筆の輪 / 768,0 溜めの輪 / 0,400 墨の帯 / 0,600 体力の筆 / 0,720 細い筆
U = np.zeros((1024, 1024), np.float32); r, th, x, y = polar(376); tn = lambda f, s_, k=3: cv2.remap(noise(64, 1024, 2, f, k, s_), ((th/np.pi*.5+.5)*1023).astype(np.float32), np.clip(r*63, 0, 63).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
e = .90+.05*(cv2.GaussianBlur(noise(376, 376, 14, 14, 4, 31), (0, 0), 1)-.5)*2; U[4:380, 4:380] = st(e+.02, e-.05, r)*(.80+.2*noise(376, 376, 5, 5, 4, 32))
pr = (th/np.pi*.5+.5+.18) % 1; br = cv2.remap(noise(256, 1024, 40, 2, 3, 33), (pr*1023).astype(np.float32), np.clip((r-.80)/.16*255, 0, 255).astype(np.float32), cv2.INTER_LINEAR); wd = .062*(1-.62*pr)+.008; U[4:380, 388:764] = st(1, .75, np.abs(r-.885)/wd)*st(.12+.62*pr**2, .30+.62*pr**2, br+.15)*st(0, .015, pr)*st(1, .95, pr)
r, th, x, y = polar(248); U[4:252, 772:1020] = np.exp(-((r-.90)/.03)**2)+.4*np.exp(-((r-.90)/.09)**2)*(r < 1)
def stroke(w, h, seed, dry, mg=.06):
    y, x = np.mgrid[0:h, 0:w].astype(np.float32); u, v = x/w, y/h*2-1; e1, e2 = noise(8, w, 2, 26, 4, seed)[3], noise(8, w, 2, 26, 4, seed+1)[3]; b = noise(h, w, 26, 3, 3, seed+2); a = st(-.98+.22*e1, -.86+.22*e1, v)*st(.98-.22*e2, .86-.22*e2, v); lf, rt = mg*.5*(.4+b), 1-mg*(.3+1.6*b); return a*st(lf, lf+.012, u)*st(rt, rt-.02, u)*st(dry*u**2.5-.25, dry*u**2.5+.12, b)
U[400:592, :] = stroke(1024, 192, 41, .30, .10); U[604:700, :] = stroke(1024, 96, 51, .36, .03); U[712:760, :] = stroke(1024, 48, 61, .45, .04); save('ui', white(U), U)
