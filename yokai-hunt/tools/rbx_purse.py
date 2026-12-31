"""銭と勾玉の絵を抜いて並べる：art/raw/ui_zeni.jpg・ui_maga.jpg（黒い地に、左右に一つずつ）→ art/rbx/ui/items12.png（192px が横に4つ：銭・銭の束・勾玉・勾玉の束）。python tools/rbx_purse.py [確認の絵.jpg]"""
import os, sys, cv2, numpy as np
from scipy.ndimage import label
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); out = np.zeros((256, 1024, 4), np.float32)
def cut(a, hole, at=None):      # hole: これより広い、囲まれた地は、穴として抜く。at: ここは狭くても穴
    bg = np.median(np.r_[a[:8].reshape(-1, 3), a[-8:].reshape(-1, 3)], 0); d = np.abs(a-bg).max(2); sat = a.max(2)-a.min(2)
    k = cv2.morphologyEx(((d > 16) & ((a.mean(2) > bg.mean()+8) | (sat > 14))).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8)); n, _ = label(k); z = np.bincount(n.ravel()); z[0] = 0; k = n == z.argmax()
    n, m = label(~k); z = np.bincount(n.ravel()); edge = set(np.r_[n[0], n[-1], n[:, 0], n[:, -1]])
    for q in range(1, m+1):
        if q not in edge and z[q] < hole and (at is None or n[at] != q): k |= n == q
    al = np.clip(cv2.GaussianBlur(k.astype(np.float32), (0, 0), 1.2)*1.7-.5, 0, 1); y, x = np.where(k); y0, y1, x0, x1 = y.min(), y.max(), x.min(), x.max(); s = 176/max(y1-y0, x1-x0)
    o = cv2.warpAffine(np.dstack([a/255*al[..., None], al]), np.float32([[s, 0, 96-s*(x0+x1)/2], [0, s, 96-s*(y0+y1)/2]]), (192, 192), flags=cv2.INTER_AREA); A = np.clip(o[..., 3:], 0, 1); return np.dstack([np.clip(o[..., :3]/np.maximum(A, .02)*1.12, 0, 1), A])
full = True
for j, (f, hole) in enumerate((('ui_zeni', (1500, 1e5)), ('ui_maga', (1e5, 3000)))):
    im = cv2.imread(f'{R}/art/raw/{f}.jpg')
    if im is None: full = False; print('まだ無い', f); continue
    W = im.shape[1]
    for i in (0, 1): out[:192, (j*2+i)*192:(j*2+i+1)*192] = cut(im[:, i*W//2:(i+1)*W//2].astype(np.float32), hole[i], (218, 315) if f == 'ui_maga' and i == 0 else None)
if full: cv2.imwrite(f'{R}/art/rbx/ui/items12.png', (out*255+.5).astype(np.uint8))      # 四つそろってから書く（一度で送るため）
if len(sys.argv) > 1: cv2.imwrite(sys.argv[1], (np.vstack([out[:192, :768, :3]*out[:192, :768, 3:]+b*(1-out[:192, :768, 3:]) for b in (.09, .7)])*255).astype(np.uint8))
