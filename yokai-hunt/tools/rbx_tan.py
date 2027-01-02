"""四章の終わりに見つかる反物の端：草木染めの地に、灯ノ里の提灯が三十一。python tools/rbx_tan.py → art/rbx/ui/bg_tan.png（背景なし、16:9）"""
import os, numpy as np, cv2
R_ = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); W, H = 1024, 576; K = 2; w, h = W*K, H*K; g = np.random.default_rng(31); B = lambda a, s: cv2.GaussianBlur(a, (0, 0), s)
y, x = np.mgrid[0:h, 0:w].astype(np.float32); nz = lambda s: (lambda q: (q-q.mean())/q.std())(B(g.normal(0, 1, (h, w)).astype(np.float32), s))
t = cv2.imread(f'{R_}/art/raw/tex_nuno.jpg').astype(np.float32)/255; t = cv2.resize(t, (w, w), interpolation=cv2.INTER_AREA)[:h]; tl = t.mean(2, keepdims=True); base = np.array([.30, .23, .17], np.float32)*(tl/tl.mean())**1.1      # 褪せた藍の地 (BGR)
line = np.zeros((h, w), np.float32); glow = line.copy(); body = line.copy(); cap = line.copy()
def lantern(cx, cy, s, tilt):
    M = lambda p: ((np.array(p)*s @ np.array([[np.cos(tilt), np.sin(tilt)], [-np.sin(tilt), np.cos(tilt)]]))+[cx, cy]); P = lambda pts: np.round(M(pts)*8).astype(np.int32)
    a = np.linspace(0, 2*np.pi, 48); oval = np.c_[np.sign(np.cos(a))*np.abs(np.cos(a))**.8*.42, np.sin(a)*.56]; cv2.fillPoly(body, [P(oval)], 1., cv2.LINE_AA, 3)
    for q in (-1, 1): cv2.fillPoly(cap, [P([(-.22, q*.52-.05), (.22, q*.52-.05), (.22, q*.52+.05), (-.22, q*.52+.05)])], 1., cv2.LINE_AA, 3)
    for u in np.linspace(-.40, .40, 6): e = .42*(1-(u/.56)**2)**.4; cv2.polylines(line, [P(np.c_[np.linspace(-e, e, 12), u+.03*np.cos(np.linspace(-1.5, 1.5, 12))])], False, 1., max(1, int(s*.022)), cv2.LINE_AA, 3)
    cv2.polylines(cap, [P([(0, -.58), (0, -.80)])], False, 1., max(1, int(s*.03)), cv2.LINE_AA, 3)
    c = M((0, 0)); glow[:] = np.maximum(glow, np.exp(-(((x-c[0])/(s*.75))**2+((y-c[1])/(s*.85))**2)*1.4))
n = 0
for k, v in [(8, .215), (8, .425), (8, .635), (7, .835)]:
    for i in range(k): lantern(w*(.115+(i+(.5 if k == 7 else 0))*.11), h*v+g.normal(0, 3), 118, g.normal(0, .035)); n += 1
assert n == 31
thread = .5+.5*np.sin(x*np.pi/3.1); weft = .5+.5*np.sin(y*np.pi/3.1); weave = (.86+.10*thread+.10*weft)[..., None]; wear = np.clip(.92+.16*nz(26), .5, 1.1)[..., None]; T1 = tl/tl.mean()
o = base*(1+.55*glow[..., None]*np.array([.25, .6, 1.], np.float32)); dye = np.array([.36, .62, .86], np.float32); k = body[..., None]*.92*np.clip(wear, 0, 1); o = o*(1-k)+dye*k*(.55+.35*T1)
o = o*(1-line[..., None]*.55)+np.array([.10, .14, .24], np.float32)*line[..., None]*.55; o = o*(1-cap[..., None]*.9)+np.array([.10, .11, .14], np.float32)*cap[..., None]*.9
o = o*weave*(1+.05*nz(60)[..., None])*(1-.30*np.clip(np.hypot((x-w/2)/(w*.62), (y-h/2)/(h*.62))-.45, 0, 1))[..., None]; o = o*(1-.35*np.clip(nz(70)-1.1, 0, 1)[..., None])
# ほつれた端：右は、ほどけた糸。上下は織り耳
edge = w*.955+B(g.normal(0, 1, (h, 8)).astype(np.float32), 9)[:, 3:4]*160; a = np.clip((edge-x)/3, 0, 1)*np.clip((x-w*.018)/3, 0, 1)*np.clip((y-h*.045)/3, 0, 1)*np.clip((h*.965-y)/3, 0, 1); fr = np.zeros((h, w), np.float32)
for _ in range(330): yy = g.uniform(h*.05, h*.96); L = g.uniform(10, 62); p = np.c_[np.linspace(0, L, 9)+w*.948, yy+np.cumsum(g.normal(0, 1.5, 9))]; cv2.polylines(fr, [np.round(p*8).astype(np.int32)], False, float(g.uniform(.5, 1)), 2, cv2.LINE_AA, 3)
o = np.where((a < .5)[..., None], np.array([.30, .27, .24], np.float32), o); a = np.maximum(a, fr); sel = ((np.abs(y-h*.056) < 5) | (np.abs(y-h*.954) < 5)).astype(np.float32)[..., None]; o = o*(1-.35*sel)
out = np.dstack([np.clip(o*1.10, 0, 1)*255, a*255]); cv2.imwrite(f'{R_}/art/rbx/ui/bg_tan.png', cv2.resize(out, (W, H), interpolation=cv2.INTER_AREA).astype(np.uint8)); print('提灯', n)
