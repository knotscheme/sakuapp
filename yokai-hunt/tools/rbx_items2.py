"""二章・三章の素材と守りの絵を、一枚ずつ背景を抜いて並べる。python tools/rbx_items2.py → art/rbx/ui/items2.png, items3.png（192px・横5縦3、items.png と同じ並び）"""
import os, numpy as np, cv2
from scipy.ndimage import binary_fill_holes, label
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); O = f'{R}/art/rbx/ui'; C = 192; K = 3
def cut(a, light):
    """a: 一枡。背景との違いで形を取り、穴を埋め、影を外す"""
    h, w = a.shape[:2]; rim = np.concatenate([a[:10].reshape(-1, 3), a[-10:].reshape(-1, 3), a[:, :10].reshape(-1, 3), a[:, -10:].reshape(-1, 3)]); bg = np.median(rim, 0)
    d = np.abs(a-bg).max(2); sat = a.max(2)-a.min(2)
    k = (d > .07) & ((sat > .06) | (a.mean(2) < .55) | (a.mean(2) > bg.mean()+.02)) if light else (a.mean(2) > bg.mean()+.045) | (sat > .05)
    k = cv2.morphologyEx(k.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8)) > 0
    if light:      # 線で囲まれた所は、紙と同じ色でも中身。ただし、縄の輪や網の目は抜く
        f = binary_fill_holes(k); hole = f & ~k; n, m = label(hole); keep = np.zeros_like(k)
        for i in range(1, m+1):
            q = n == i; 
            if np.abs(np.median(a[q], 0)-bg).max() > .012 or False: keep |= q
        k = k | keep
    n, m = label(k); size = np.bincount(n.ravel()); size[0] = 0; k = np.isin(n, np.where(size > max(60, size.max()*.006))[0])
    m = cv2.GaussianBlur(k.astype(np.float32), (0, 0), 1.0); return np.clip(m*1.7-.45, 0, 1), k
def sheet(src, dst, light):
    im = cv2.imread(f'{R}/art/raw/{src}.jpg').astype(np.float32)/255; H, W = im.shape[:2]; out = np.zeros((C*3+192, 1024, 4), np.float32)
    for i in range(15):
        c, r = i % 5, i//5; e = 0 if light else 7; a = im[round(r*H/3)+e:round((r+1)*H/3)-e, round(c*W/5)+e:round((c+1)*W/5)-e]
        a = cv2.resize(a, None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC); al, k = cut(a, light); y, x = np.where(k); y0, y1, x0, x1 = y.min(), y.max(), x.min(), x.max(); s = 172/max(y1-y0, x1-x0)
        if light and i == 11:      # 札の、字に見える彫りは、木目に戻す
            hsv = a.mean(2); q = np.zeros(k.shape, np.uint8); yy, xx = np.mgrid[0:k.shape[0], 0:k.shape[1]]; cy, cx = y0+(y1-y0)*.66, x0+(x1-x0)*.33; q[((yy-cy)**2/(.24*(y1-y0))**2+(xx-cx)**2/(.21*(x1-x0))**2 < 1)] = 1
            line = cv2.morphologyEx(hsv, cv2.MORPH_BLACKHAT, np.ones((13, 13), np.uint8)); q = cv2.dilate(((line > .05) & (q > 0)).astype(np.uint8), np.ones((5, 5), np.uint8)); a = cv2.inpaint((np.clip(a, 0, 1)*255).astype(np.uint8), q, 5, cv2.INPAINT_TELEA).astype(np.float32)/255
        M = np.float32([[s, 0, 96-s*(x0+x1)/2], [0, s, 96-s*(y0+y1)/2]]); o = cv2.warpAffine(np.dstack([a*al[..., None], al]), M, (C, C), flags=cv2.INTER_AREA if s < 1 else cv2.INTER_CUBIC); A = np.clip(o[..., 3:], 0, 1)
        out[r*C:(r+1)*C, c*C:(c+1)*C] = np.dstack([np.clip(o[..., :3]/np.maximum(A, .02)*(.92 if light else 1.25), 0, 1), A])
    cv2.imwrite(f'{O}/{dst}.png', (out*255+.5).astype(np.uint8)); return out
if __name__ == '__main__': 
    import sys
    v = [sheet('ui_items2', 'items2', False), sheet('ui_items3', 'items3', True)]
    if len(sys.argv) > 1: g = np.concatenate([o[:576, :960, :3]*o[:576, :960, 3:]+.09*(1-o[:576, :960, 3:]) for o in v], 1); cv2.imwrite(sys.argv[1], (g*255).astype(np.uint8))
