"""部屋と合いの手の御札。破れた古紙に、墨の筆文字と小さな朱印だけ → art/rbx/ui/fuda.png（1024×512、一つ 168×248、六枚で折り返す）"""
import os, numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); FT = os.environ['FONTS']+'/yuji-syuku-japanese-400-normal.woff'; Q = 3; W, H = 168, 248
WORDS = ['準備よし', 'いくよ', '待って', 'よろしく', 'こっちだよ', 'いくぞ', '助けて', 'ありがとう', 'すまない', '見事', '', '']      # 終わりの二枚は字なし。ほかの言語の言葉を、画面の側で載せる
SM = set('ょっゃゅ')
tex = cv2.imread(f'{R}/art/raw/tex_sutra.jpg'); base = cv2.cvtColor(cv2.imread(f'{R}/art/raw/tex_shoji.jpg'), cv2.COLOR_BGR2GRAY).astype(np.float32); base = cv2.GaussianBlur(base, (0, 0), 1)
def noise(g, h, w, ks): return sum(cv2.resize(g.random((max(2, int(k*h/w)), k)).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC)*q for k, q in ks)
def st(a, b, x): t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)
out = np.zeros((512, 1024, 4), np.uint8)
for i, word in enumerate(WORDS):
    g = np.random.default_rng(40+i); h, w = H*Q, W*Q; y, x = np.mgrid[0:h, 0:w].astype(np.float32); rot = np.radians(g.uniform(-1.6, 1.6)); cx, cy = x-w/2, y-h/2; u, v = cx*np.cos(rot)+cy*np.sin(rot), -cx*np.sin(rot)+cy*np.cos(rot)
    rough = noise(g, h, w, ((9, .5), (26, .3), (70, .2)))-.5; pw, ph = 52*Q, 114*Q; tear = noise(g, h, w, ((5, .6), (17, .25), (48, .15)))-.5
    d = np.maximum(np.abs(u)-pw+rough*5*Q, np.maximum(-v-ph+rough*3*Q, v-ph+6*Q+tear*22*Q)); al = np.clip(.5-d/Q, 0, 1)      # 上はまっすぐ、下は破れ
    oy, ox = g.integers(0, 300, 2); f = cv2.resize(base[oy:oy+300, ox:ox+200], (w, h)); f = (f-f.mean())/max(1, f.std()); blot = st(.52, .74, noise(g, h, w, ((4, .5), (10, .3), (34, .2)))); ed = np.exp(-(np.clip(-d, 0, 999)/(9*Q))**1.2)
    lum = .74+.035*f-.16*blot-.30*ed-.06*st(0, 1, v/ph); fold = np.exp(-((v+10*Q+rough*4*Q)/(1.1*Q))**2)*.13; lum -= fold; rgb = np.stack([lum*1.0, lum*.925, lum*.775], -1)*np.array([1, 1-.03*1, 1])
    # 墨の字（縦書き）。かすれと、にじみ
    n = max(1, len(word)); L = Image.new('L', (w, h)); dr = ImageDraw.Draw(L); size = min(76*Q, int(188*Q/n*1.10)); ft = ImageFont.truetype(FT, size); step = size*.90 if n > 3 else size*1.02; top = h/2-10*Q-(n-1)*step/2
    for j, c in enumerate(word): dr.text((w/2+(size*.09 if c in SM else 0)+g.normal(0, .8*Q), top+j*step+(-size*.05 if c in SM else 0)), c, font=ft, fill=255, anchor='mm', stroke_width=int(.7*Q), stroke_fill=255)
    m = np.asarray(L.rotate(-np.degrees(rot), Image.BICUBIC)).astype(np.float32)/255; warp = noise(g, h, w, ((60, .6), (140, .4)))-.5; m = cv2.remap(m, x+warp*2.4*Q, y+np.roll(warp, 77, 0)*2.4*Q, cv2.INTER_LINEAR); dry = st(.60, .80, noise(g, h, w, ((14, .3), (90, .4), (200, .3)))+.05*f); m = np.clip(m*(1-.5*dry), 0, 1); bleed = cv2.GaussianBlur(m, (0, 0), 2.4*Q)*.20
    k = np.maximum(m*.95, bleed)[..., None]; rgb = rgb*(1-k)+np.array([.075, .066, .066])*k
    # 小さな朱印（角の欠けた四角に、一の字だけの印）
    s = 15*Q; sx, sy = w/2+pw*.52, h/2+ph*.70; e = np.maximum(np.abs(x-sx), np.abs(y-sy))-s/2+rough*2.4*Q; seal = np.clip(.5-e/Q, 0, 1); hole = np.clip(.5-(np.abs(np.maximum(np.abs(x-sx), np.abs(y-sy))-s*.29)-.55*Q)/Q, 0, 1)*.8+np.clip(.5-(np.abs(x-sx)-.6*Q)/Q, 0, 1)*(np.abs(y-sy) < s*.29)*.8; seal = seal*(1-np.clip(hole, 0, 1))*(.62+.2*np.clip(f, -1, 1)); rgb = rgb*(1-seal[..., None])+np.array([.50, .13, .09])*seal[..., None]
    sh = cv2.GaussianBlur(np.roll(al, (3*Q, 2*Q), (0, 1)), (0, 0), 4*Q)*.55; A = al+(1-al)*sh; c = rgb*(al/np.maximum(A, 1e-3))[..., None]; o = cv2.resize(np.dstack([c, A]).clip(0, 1), (W, H), interpolation=cv2.INTER_AREA); X, Y = i % 6*170, i//6*256; out[Y:Y+H, X:X+W] = (o*255).astype(np.uint8)
im = Image.fromarray(out); im.save(f'{R}/art/rbx/ui/fuda.png'); q = Image.new('RGB', im.size, (34, 38, 39)); q.paste(im, (0, 0), im); q.save(os.environ.get('WORK', '/tmp')+'/fuda.jpg', quality=93)
