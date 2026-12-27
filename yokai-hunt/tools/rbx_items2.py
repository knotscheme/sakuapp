"""二章・三章の素材と守りの絵を、一枚ずつ背景を抜いて並べる。python tools/rbx_items2.py → art/rbx/ui/items2.png, items3.png（192px・横5縦3、items.png と同じ並び）"""
import os, numpy as np, cv2
from scipy.ndimage import binary_fill_holes, label
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); O = f'{R}/art/rbx/ui'; C = 192; K = 3
def cut(a, light, full=0):
    """a: 一枡。背景との違いで形を取り、穴を埋め、影を外す。full: 白い中身も全部残す"""
    rim = np.concatenate([a[:10].reshape(-1, 3), a[-10:].reshape(-1, 3), a[:, :10].reshape(-1, 3), a[:, -10:].reshape(-1, 3)]); bg = np.median(rim, 0); d = np.abs(a-bg).max(2); sat = a.max(2)-a.min(2); v = a.mean(2)
    if light:      # 濃さをそのまま透け具合に。線の外の白いふちは残さない
        al = np.clip((d-.10)/.22, 0, 1)*np.clip(np.maximum((sat-.05)/.05, (.62-v)/.1), 0, 1); k = al > .5; f = binary_fill_holes(k)
        n, m = label(f & ~k)
        for q in range(1, m+1):
            e = n == q
            if full >= 0 and np.abs(np.median(a[e], 0)-bg).max() > .035: al[e] = 1
        if full == 1: al[f] = 1
        k = al > .5; n, m = label(k); size = np.bincount(n.ravel()); size[0] = 0; big = np.isin(n, np.where(size > max(80, size.max()*.01))[0]); al = al*cv2.dilate(big.astype(np.uint8), np.ones((3, 3), np.uint8)); col = np.clip((a-(1-al[..., None])*bg)/np.maximum(al[..., None], .15), 0, 1); return al, big, col
    k = (v > bg.mean()+.022) | (sat > .035) | (v < bg.mean()-.045); k = cv2.morphologyEx(k.astype(np.uint8), cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (13, 13))) > 0
    k = cv2.morphologyEx(k.astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)) > 0; n, m = label(k); size = np.bincount(n.ravel()); size[0] = 0; k = np.isin(n, np.where(size > max(80, size.max()*.02))[0]); m = cv2.GaussianBlur(k.astype(np.float32), (0, 0), 1.6); return np.clip(m*1.7-.45, 0, 1), k, a
def sheet(src, dst, light):
    im = cv2.imread(f'{R}/art/raw/{src}.jpg').astype(np.float32)/255; H, W = im.shape[:2]; out = np.zeros((C*3+192, 1024, 4), np.float32)
    for i in range(15):
        c, r = i % 5, i//5; e = 0 if light else 7; a = im[round(r*H/3)+e:round((r+1)*H/3)-e, round(c*W/5)+e:round((c+1)*W/5)-e]
        a = cv2.resize(a, None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC); al, k, a = cut(a, light, {6: 1, 7: -1}.get(i, 0)); y, x = np.where(k); y0, y1, x0, x1 = y.min(), y.max(), x.min(), x.max(); s = 172/max(y1-y0, x1-x0)
        if light and i == 11:      # 札の、字に見える彫りは、木目に戻す
            hsv = a.mean(2); q = np.zeros(k.shape, np.uint8); yy, xx = np.mgrid[0:k.shape[0], 0:k.shape[1]]; cy, cx = y0+(y1-y0)*.66, x0+(x1-x0)*.33; q[((yy-cy)**2/(.22*(y1-y0))**2+(xx-cx)**2/(.17*(x1-x0))**2 < 1)] = 1
            line = cv2.morphologyEx(hsv, cv2.MORPH_BLACKHAT, np.ones((13, 13), np.uint8)); q = cv2.dilate(((line > .09) & (q > 0)).astype(np.uint8), np.ones((5, 5), np.uint8)); a = cv2.inpaint((np.clip(a, 0, 1)*255).astype(np.uint8), q, 5, cv2.INPAINT_TELEA).astype(np.float32)/255
        M = np.float32([[s, 0, 96-s*(x0+x1)/2], [0, s, 96-s*(y0+y1)/2]]); o = cv2.warpAffine(np.dstack([a*al[..., None], al]), M, (C, C), flags=cv2.INTER_AREA if s < 1 else cv2.INTER_CUBIC); A = np.clip(o[..., 3:], 0, 1)
        out[r*C:(r+1)*C, c*C:(c+1)*C] = np.dstack([np.clip(o[..., :3]/np.maximum(A, .02)*(.92 if light else 1.25), 0, 1), A])
    cv2.imwrite(f'{O}/{dst}.png', (out*255+.5).astype(np.uint8)); return out
def raid(src, dst):
    """催しの品：一枚に六つ（横3縦2、灰の地）。左上から詰めて並べる"""
    im = cv2.imread(f'{R}/art/raw/{src}.jpg').astype(np.float32)/255; H, W = im.shape[:2]; out = np.zeros((C*3+192, 1024, 4), np.float32)
    for i in range(6):
        c, r = i % 3, i//3; xs = ((0, 341, 690, W), (0, 381, 662, W))[r]; a = im[r*H//2:(r+1)*H//2, xs[c]:xs[c+1]].copy(); a = cv2.resize(a, None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC)
        rim = np.concatenate([a[:12].reshape(-1, 3), a[-12:].reshape(-1, 3), a[:, :12].reshape(-1, 3), a[:, -12:].reshape(-1, 3)]); bg = np.median(rim, 0); d = np.abs(a-bg).max(2)
        k = d > (.16 if i == 2 else .075); k = cv2.morphologyEx(k.astype(np.uint8), cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (7, 7))) > 0
        n, m = label(~k); size = np.bincount(n.ravel()); size[0] = 0; k |= np.isin(n, np.where(size < (6e4 if i in (0, 2, 3) else 900))[0]) & (n > 0) & (True if i != 3 else np.indices(k.shape)[0] > k.shape[0]*.32)
        n, m = label(k); size = np.bincount(n.ravel()); size[0] = 0; k = n == size.argmax(); al = np.clip(cv2.GaussianBlur(k.astype(np.float32), (0, 0), 1.5)*1.7-.5, 0, 1)
        if i == 0: # 歯の付け根の朱は、地と同じ、飴色に
            q = cv2.GaussianBlur(((a[..., 2]-a[..., 1] > .22) & (a[..., 1]-a[..., 0] < .12)).astype(np.float32), (0, 0), 2)[..., None]; g = a.mean(2, keepdims=True); a = a*(1-q)+q*np.clip(g*1.55+.10, 0, 1)*np.float32([.42, .66, .84])
        y, x = np.where(k); y0, y1, x0, x1 = y.min(), y.max(), x.min(), x.max(); s = 172/max(y1-y0, x1-x0); M = np.float32([[s, 0, 96-s*(x0+x1)/2], [0, s, 96-s*(y0+y1)/2]])
        o = cv2.warpAffine(np.dstack([a*al[..., None], al]), M, (C, C), flags=cv2.INTER_AREA); A = np.clip(o[..., 3:], 0, 1); r2, c2 = i//5, i % 5
        out[r2*C:(r2+1)*C, c2*C:(c2+1)*C] = np.dstack([np.clip(o[..., :3]/np.maximum(A, .02)*1.05, 0, 1), A])
    cv2.imwrite(f'{O}/{dst}.png', (out*255+.5).astype(np.uint8))
if __name__ == '__main__': 
    import sys
    v = [sheet('ui_items2', 'items2', False), sheet('ui_items3', 'items3', True), sheet('ui_items4', 'items4', False), sheet('ui_items5', 'items5', False)]; raid('ui_items_raid', 'items6')
    if len(sys.argv) > 1: g = np.concatenate([o[:576, :960, :3]*o[:576, :960, 3:]+.09*(1-o[:576, :960, 3:]) for o in v], 1); cv2.imwrite(sys.argv[1], (g*255).astype(np.uint8))
