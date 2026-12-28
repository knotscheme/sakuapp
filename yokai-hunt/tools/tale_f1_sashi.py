"""物語 f1：元の一枚を土台に、手前の手と龕灯・灯りに白く飛んだ布の先だけを、撮り直した舞台（NOHERO=1 tale_shot.py f1）に差し替える。ほかの所は1点も変えない。
python tools/tale_f1_sashi.py 元のraw.jpg 元の仕上がり.png 撮り直し.png"""
import sys, cv2, numpy as np, rbx_tale as T
R = T.R; rd = lambda p: cv2.imread(p, -1)[..., :3].astype(np.float32); o, old, n = rd(sys.argv[1]), cv2.imread(sys.argv[2], -1), rd(sys.argv[3]); h, w = o.shape[:2]
def mask(L, s): m = np.zeros((h, w), np.uint8); [cv2.fillPoly(m, [np.int32(q)], 255) for q in L]; return cv2.GaussianBlur(m, (0, 0), s).astype(np.float32)/255
# 布：先を細らせて切り、光った所から下を外す
NUNO = [[(655, 296), (663, 306), (671, 330), (678, 308), (686, 290), (692, 304), (700, 326), (707, 306), (715, 288), (730, 300), (737, 318), (744, 340), (751, 322), (761, 306), (770, 320), (770, 470), (655, 470)]]
TE = [[(576, 922), (574, 850), (584, 800), (612, 758), (660, 724), (704, 718), (704, 690), (722, 684), (800, 684), (816, 664), (842, 664), (1152, 756), (1152, 922)]]
# 主人公の影の濃さを、差し替えた石畳にもなだらかに続ける
q = np.array([o[y, max(0, x-26):x-10].mean()/max(1, n[y, max(0, x-26):x-10].mean()) for y in range(h) for x in [int(np.interp(y, (718, 758, 800, 850, 922), (660, 612, 584, 574, 576)))]], np.float32); q = np.convolve(np.pad(q, 20, 'edge'), np.ones(41)/41, 'valid')[:, None].astype(np.float32)
xx, yy = np.meshgrid(np.arange(w), np.arange(h)); x0 = np.interp(np.arange(h), (718, 758, 800, 850, 922), (660, 612, 584, 574, 576))[:, None]; f = np.clip((xx-x0)/110, 0, 1); f = 1-f*f*(3-2*f); n = n*np.where(yy > 712, 1+(np.minimum(q, 1)-1)*f, 1)[..., None]
m = np.maximum(mask(NUNO, .9), mask(TE, 5))[..., None]; r = o*(1-m)+n*m; cv2.imwrite(f'{R}/art/raw/tale_f1.jpg', r.astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 95])
# 筆の仕上げ：明るさの基準は元の一枚から取る。差し替えた所だけを、元の仕上がりに重ねる
bgr = lambda im: np.clip(cv2.warpAffine(im/255, np.float32([[T.W/(h*T.W/T.H), 0, -np.clip(w/2-h*T.W/T.H/2, 0, max(0, w-h*T.W/T.H))*T.W/(h*T.W/T.H)], [0, T.W/(h*T.W/T.H), 0]]), (T.W, T.H), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT), 0, 1)
a, b, k = bgr(o), bgr(r.astype(np.float32)), bgr(np.repeat(m, 3, 2)*255)[..., :1]; back = T.bg('temple_summit', .5, .3, 1.4)
A = T.mist(T.sky(a, back, .22, (1.12, 1.0, .92)), .5, .75, .10, 4); B = np.where(k > .002, 0, A)+np.where(k > .002, 1, 0)*T.mist(b, .5, .75, .10, 4)
real = np.percentile; keep = []
def rec(x, p): v = real(x, p); keep.append(v); return v
i = list(T.P).index('f1'); np.percentile = rec; pa, _ = T.paint(A.astype(np.float32), 20+i, soft=True); it = iter(list(keep)); np.percentile = lambda x, p: next(it); pb, _ = T.paint(B.astype(np.float32), 20+i, soft=True); np.percentile = real
chk = np.abs(pa*255-old[..., :3])[old[..., 3] > 8]; print('元の仕上がりの再現（差の中央値・最大）', np.median(chk), chk.max())
k2 = cv2.GaussianBlur(cv2.dilate((k[..., 0] > .02).astype(np.float32), np.ones((7, 7))), (0, 0), 2.)[..., None]; k2[k2 < .01] = 0; out = old.astype(np.float32); out[..., :3] = out[..., :3]*(1-k2)+pb*255*k2
out = (out+.5).astype(np.uint8); print('変わった広さ %.1f%%' % (100*(np.abs(out.astype(int)-old).max(2) > 0).mean())); cv2.imwrite(f'{R}/art/rbx/ui/tale_f1.png', out)
