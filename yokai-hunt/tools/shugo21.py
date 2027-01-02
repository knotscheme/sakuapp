"""【使わない。2026-12-31 に審査で断られた。今は tools/isu21.py】陽子編一章の集合写真。利用者の絵（art/raw/y1_shugo.jpg）に、壁へ落ちる影と、影だけの一人（後ろの列の左から三人目）を足す → art/rbx/ui/y1_shugo.jpg。見つけた後（そこに墨の顔の陽子が浮かぶ）→ y1_shugo_mie.jpg"""
import os, numpy as np, cv2
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); a = cv2.imread(f'{R}/art/raw/y1_shugo.jpg'); H, W = a.shape[:2]; g = a.mean(2)
FACE = [(207, 97), (331, 103), (585, 114), (705, 113), (826, 104), (253, 208), (383, 210), (518, 205), (652, 208), (793, 212), (184, 310), (350, 305), (514, 305), (675, 315), (846, 322)]; X3 = 446      # 顔の真ん中。X3＝居ない人の立つ所
m = np.full((H, W), cv2.GC_PR_BGD, np.uint8); m[g < 95] = cv2.GC_PR_FGD; m[g < 60] = cv2.GC_FGD; m[:52] = cv2.GC_BGD; m[:, :84] = m[:, 936:] = cv2.GC_BGD; m[(g < 120) & (np.mgrid[0:H, 0:W][0] > 300)] = cv2.GC_FGD
for x, y in FACE: cv2.ellipse(m, (x, y+2), (19, 29), 0, 0, 360, cv2.GC_FGD, -1)
cv2.grabCut(a, m, None, np.zeros((1, 65)), np.zeros((1, 65)), 5, cv2.GC_INIT_WITH_MASK); m = np.isin(m, (1, 3)).astype(np.uint8)
n, lb, st, _ = cv2.connectedComponentsWithStats(m); m = (lb == 1+st[1:, 4].argmax()).astype(np.uint8) if n > 1 else m; m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)); c_ = cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0]; cv2.drawContours(m, c_, -1, 1, -1); m = cv2.erode(m, np.ones((3, 3), np.uint8)); mf = cv2.GaussianBlur(m.astype(np.float32), (0, 0), .8)      # 首と手の抜けを埋め、白いふちを一つ削る
# 居ない人の形：後ろの列の右から二人目（705）の頭と肩を写し、下は隠れる所まで伸ばす
q = np.zeros((H, W), np.uint8); q[60:246, 648:762] = m[60:246, 648:762]; dx = X3-705; one = np.zeros_like(q); one[:, :W+dx] = q[:, -dx:]; one[236:330, X3-54:X3+55] = 1
e_ = np.array([(0, -58), (11, -56), (20, -50), (26, -40), (29, -26), (30, -8), (31, 12), (33, 32), (34, 54), (33, 76), (27, 84), (22, 78), (20, 58), (19, 36), (17, 22), (0, 30)], float); hair = np.array([(X3+x, 142+y) for x, y in e_]+[(X3-x, 142+y) for x, y in e_[::-1]], np.int32); cv2.fillPoly(one, [hair], 1, cv2.LINE_AA)
sh = lambda k: cv2.GaussianBlur(cv2.warpAffine(k.astype(np.float32), np.float32([[1, 0, 30], [0, 1, 7]]), (W, H)), (0, 0), 3.2)
s = np.maximum(sh(m), sh(one)*1.05); s = np.clip(s*(1-mf), 0, 1)*np.clip((548-np.mgrid[0:H, 0:W][0])/20, .35, 1); o = a*(1-s[..., None]*np.array([.60, .53, .46]))
def save(n, v): v = v[8:600]; cv2.imwrite(f'{R}/art/rbx/ui/{n}.jpg', cv2.resize(np.clip(v, 0, 255).astype(np.uint8), (1024, 592), interpolation=cv2.INTER_AREA), [1, 92])      # 足元は切る
save('y1_shugo', o)
# 見つけた後：同じ制服の、髪の長い一人。顔は墨
p = o.copy(); src = np.zeros_like(a, np.float32); src[:, :W+dx] = a[:, -dx:]; r = np.random.default_rng(3); cl = np.median(a[200:236, 668:690].reshape(-1, 3), 0)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); u = np.clip((yy-196)/34, 0, 1)[..., None]; src = src*(1-u)+(cl*.72+r.normal(0, 3, (H, W, 1)))*u
f = np.zeros((H, W), np.float32); cv2.fillPoly(f, [hair], 1.); f = cv2.GaussianBlur(f, (0, 0), 1.3); st_ = cv2.GaussianBlur(np.repeat(r.normal(0, 1, (1, W)), H, 0).astype(np.float32), (0, 0), 1.2); gl = np.exp(-((yy-104-((xx-X3)/9)**2)/7)**2)      # 髪の筋と、つや
hc = np.array([24, 30, 34.])*(1+.5*st_+1.1*gl)[..., None]; src = src*(1-f[..., None])+np.clip(hc, 6, 110)*f[..., None]
fc = np.zeros((H, W), np.float32); cv2.ellipse(fc, (X3, 121), (19, 28), 0, 0, 360, 1., -1); fc = fc*(yy > 106+2*np.sin(xx*.9)); fc = cv2.GaussianBlur(fc, (0, 0), 1.2)[..., None]; src = src*(1-fc)+np.array([186, 208, 218.])*fc
ink = np.zeros((H, W), np.float32); cv2.ellipse(ink, (X3+1, 121), (13, 14), 8, 0, 360, 1., -1)      # 顔の真ん中に落ちた墨。ふちに、白い肌が少し残る
for x, y, q_ in ((-11, 113, 5), (12, 125, 5), (-7, 131, 4), (8, 111, 6), (12, 137, 1), (-14, 126, 1)): cv2.circle(ink, (X3+x, y), q_, 1., -1, cv2.LINE_AA)
for x, y1, w in ((X3-5, 145, 1), (X3+5, 158, 2)): cv2.line(ink, (x, 130), (x, y1), 1., w, cv2.LINE_AA); cv2.circle(ink, (x, y1), w, 1., -1, cv2.LINE_AA)
ink = np.clip(cv2.GaussianBlur(ink, (0, 0), 1.)*1.15, 0, 1); src = src*(1-ink[..., None])+np.array([6, 7, 9.])*ink[..., None]
k = cv2.GaussianBlur(np.maximum(one, (ink > .5)).astype(np.float32), (0, 0), .9)*(1-mf); p = p*(1-k[..., None])+(src+r.normal(0, 3, (H, W, 1)))*k[..., None]; save('y1_shugo_mie', p); cv2.imwrite('/tmp/m21.png', m*255)
