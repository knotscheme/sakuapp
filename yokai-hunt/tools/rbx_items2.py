"""二章・三章の素材と守りの絵を、一枚ずつ背景を抜いて並べる。python tools/rbx_items2.py → art/rbx/ui/items2.png, items3.png（192px・横5縦3、items.png と同じ並び）"""
import math, os, numpy as np, cv2
from scipy.ndimage import binary_fill_holes, label
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); O = f'{R}/art/rbx/ui'; C = 192; K = 3
def cut(a, light, full=0, kage=0):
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
    k = (v > bg.mean()+.022) | (sat > .035) | (v < bg.mean()-.045)
    if kage: k = binary_fill_holes(cv2.morphologyEx(((v > bg.mean()+(.20 if kage == 2 else .035)) | (sat > (9 if kage == 2 else .055)) & (v > bg.mean()-.05)).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8)))      # 床に落ちた影を拾わない（2：床を照らす明かりも）
    k = cv2.morphologyEx(k.astype(np.uint8), cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (13, 13))) > 0
    k = cv2.morphologyEx(k.astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)) > 0; n, m = label(k); size = np.bincount(n.ravel()); size[0] = 0; k = np.isin(n, np.where(size > max(80, size.max()*.02))[0]); m = cv2.GaussianBlur(k.astype(np.float32), (0, 0), 1.6); return np.clip(m*1.7-.45, 0, 1), k, a
def sheet(src, dst, light, tidy=0, g=(5, 3), kara=(), kg=None, te=None):      # tidy: 暗い物の中に開いた小さな穴を埋める広さ。g: 元の絵の横と縦の数（並べる先は、いつも横5）
    src = (src,) if isinstance(src, str) else src; out = np.zeros((C*3+192, 1024, 4), np.float32); n0 = g[0]*g[1]
    for j in range(min(n0*len(src), 15)):      # j: 並べる先の順、i: その絵の中の順
        i = j % n0
        if i == 0: im = cv2.imread(f'{R}/art/raw/{src[j//n0]}.jpg').astype(np.float32)/255; H, W = im.shape[:2]
        c, r = i % g[0], i//g[0]; e = 0 if light else 7; a = im[round(r*H/g[1])+e:round((r+1)*H/g[1])-e, round(c*W/g[0])+e:round((c+1)*W/g[0])-e]; c, r = j % 5, j//5
        if j in kara: continue      # 空の枡
        a = cv2.resize(a, None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC); al, k, a = cut(a, light, {6: 1, 7: -1}.get(i, 0), 0 if g[0] == 5 else (kg if kg is not None else {0: 1, 3: 2, 4: 1}).get(j, 0)); y, x = np.where(k); y0, y1, x0, x1 = y.min(), y.max(), x.min(), x.max(); s = 172/max(y1-y0, x1-x0)
        if tidy: n, m = label(~k); z = np.bincount(n.ravel()); z[0] = 0; h = np.isin(n, np.where((z > 0) & (z < tidy))[0]); al[cv2.dilate(h.astype(np.uint8), np.ones((9, 9), np.uint8)) > 0] = 1; k = k | h
        if te and j in te:      # 暗い地の暗い物は、手で決めた形で抜く
            k = te[j](a); al = np.clip(cv2.GaussianBlur(k.astype(np.float32), (0, 0), 1.3)*1.6-.35, 0, 1); y, x = np.where(k); y0, y1, x0, x1 = y.min(), y.max(), x.min(), x.max(); s = 172/max(y1-y0, x1-x0)
        if light and i == 11:      # 札の、字に見える彫りは、木目に戻す
            hsv = a.mean(2); q = np.zeros(k.shape, np.uint8); yy, xx = np.mgrid[0:k.shape[0], 0:k.shape[1]]; cy, cx = y0+(y1-y0)*.66, x0+(x1-x0)*.33; q[((yy-cy)**2/(.22*(y1-y0))**2+(xx-cx)**2/(.17*(x1-x0))**2 < 1)] = 1
            line = cv2.morphologyEx(hsv, cv2.MORPH_BLACKHAT, np.ones((13, 13), np.uint8)); q = cv2.dilate(((line > .09) & (q > 0)).astype(np.uint8), np.ones((5, 5), np.uint8)); a = cv2.inpaint((np.clip(a, 0, 1)*255).astype(np.uint8), q, 5, cv2.INPAINT_TELEA).astype(np.float32)/255
        M = np.float32([[s, 0, 96-s*(x0+x1)/2], [0, s, 96-s*(y0+y1)/2]]); o = cv2.warpAffine(np.dstack([a*al[..., None], al]), M, (C, C), flags=cv2.INTER_AREA if s < 1 else cv2.INTER_CUBIC); A = np.clip(o[..., 3:], 0, 1)
        out[r*C:(r+1)*C, c*C:(c+1)*C] = np.dstack([np.clip(o[..., :3]/np.maximum(A, .02)*(.92 if light else 1.25), 0, 1), A])
    cv2.imwrite(f'{O}/{dst}.png', (out*255+.5).astype(np.uint8)); return out
def y3_kara(a):      # 音符の殻：楕円と茎（2倍の枡の座標）
    k = np.zeros(a.shape[:2], np.uint8); q = lambda *p: np.int32([((x-7)*2, (y-7)*2) for x, y in p]); cv2.ellipse(k, ((363, 317), (284, 388), 42), 1, -1); cv2.fillPoly(k, [q((106, 212), (134, 240), (122, 254), (90, 290), (78, 314), (57, 296), (57, 286), (100, 232))], 1); return k > 0
def y3_sen(a):      # 細い線：明るい所だけを残し、輪の中と影は抜く
    bg = cv2.medianBlur((np.clip(a, 0, 1)*255).astype(np.uint8), 121).astype(np.float32)/255; v = a.mean(2); d = v-bg.mean(2); k = (d > .045) | (a.max(2)-a.min(2) > .07) | (cv2.morphologyEx(v, cv2.MORPH_BLACKHAT, np.ones((9, 9), np.uint8)) > .05) & (cv2.dilate((d > .06).astype(np.uint8), np.ones((9, 9), np.uint8)) > 0)
    k = cv2.morphologyEx(k.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)); n, m = label(k); z = np.bincount(n.ravel()); z[0] = 0; k = n == z.argmax(); k = cv2.dilate(k.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0; h, m = label(~k); z = np.bincount(h.ravel()); z[0] = 0; return k | np.isin(h, np.where((z > 0) & (z < 260))[0])
Y3 = ('ui_items_y3', 'items13', False, 300, (4, 2), (7,), {i: 1 for i in range(1, 7)}, {0: y3_kara, 1: y3_sen, 4: y3_sen})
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
def menpu():
    '''六章の飾り「白い面布」：絵は今どきの布マスクなので、紐で結んだ一枚の白い布に描き直す'''
    p = f'{O}/items7.png'; im = cv2.imread(p, -1).astype(np.float32)/255; k = 4; N = C*k; y, x = np.mgrid[0:N, 0:N].astype(np.float32)/N; rg = np.random.default_rng(6); u = (x-.5)/.27; v = (y-.30)/.56      # u: 横 −1〜1、v: 縦 0〜1
    w = 1-.10*v+.05*np.sin(v*5+.6); hem = 1+.035*np.sin(u*7+1)+.02*np.sin(u*17); on = (np.abs(u) < w) & (v > .0+.03*u*u) & (v < hem)
    fold = .5+.5*np.sin(u*5.2+.9*np.sin(v*3)+.5); fold = fold*np.clip(v*1.5, 0, 1); gather = np.exp(-v*9)*(.5+.5*np.sin(u*34)); weave = .02*np.sin(x*N*1.1)*np.sin(y*N*1.1); L = .86-.26*fold**2-.20*gather-.16*np.clip(np.abs(u)-.72, 0, 1)*2-.10*v+weave; L += cv2.GaussianBlur(rg.normal(0, 1, (N, N)).astype(np.float32), (0, 0), 14)*.55
    st = cv2.GaussianBlur(((np.sin(x*31)+np.sin(y*23+x*9)) > 1.5).astype(np.float32), (0, 0), 16)*np.clip(v-.55, 0, 1); col = np.dstack([L*.90, L*.965, L])*(1-.55*st[..., None]); al = on.astype(np.float32)
    cv = np.zeros((N, N, 4), np.float32); cv[..., :3] = col; cv[..., 3] = al
    def cord(P, r):
        P = np.array(P, np.float32)*N; q = np.concatenate([P[i:i+1]*(1-t)+P[i+1:i+2]*t for i in range(len(P)-1) for t in np.linspace(0, 1, 40)[:, None, None]]); q = q.reshape(-1, 2); q = cv2.GaussianBlur(q[:, None], (1, 41), 0, borderType=cv2.BORDER_REPLICATE)[:, 0] if len(q) > 60 else q
        for i, (a, b) in enumerate(q): t = .5+.5*math.sin(i*.55); cv2.circle(cv, (int(a), int(b)), int(r*k), (.30+.16*t, .43+.2*t, .55+.22*t, 1), -1, cv2.LINE_AA)
    cord([(.22, .33), (.36, .285), (.5, .30), (.64, .285), (.78, .33)], 2.6); cord([(.78, .33), (.86, .42), (.84, .56), (.88, .64)], 2.2); cord([(.22, .33), (.14, .42), (.17, .55), (.12, .63)], 2.2)
    cord([(.5, .29), (.45, .17), (.52, .07), (.58, .15), (.5, .29)], 2.4); cv2.circle(cv, (int(.5*N), int(.285*N)), int(5*k), (.36, .5, .64, 1), -1, cv2.LINE_AA)
    al = cv[..., 3]; c = cv[..., :3]*np.clip(1.12-.35*(x-.2)-.18*y, .5, 1.1)[..., None]; o = cv2.resize(np.dstack([np.clip(c, 0, 1)*al[..., None], al]), (C, C), interpolation=cv2.INTER_AREA); A = o[..., 3:]; im[2*C:3*C, 2*C:3*C] = np.dstack([o[..., :3]/np.maximum(A, .02), A]); cv2.imwrite(p, (np.clip(im, 0, 1)*255+.5).astype(np.uint8))
if __name__ == '__main__': 
    import sys
    v = [sheet('ui_items2', 'items2', False), sheet('ui_items3', 'items3', True), sheet('ui_items4', 'items4', False), sheet('ui_items5', 'items5', False)]; v.append(sheet('ui_items6', 'items7', False)); menpu(); raid('ui_items_raid', 'items6'); v.append(sheet('ui_items7', 'items8', False))      # items8: 井戸の思い出の品
    v.append(sheet('ui_items8', 'items9', False, 1400))      # 七章
    v.append(sheet('ui_items9', 'items10', False, 1400))     # 八章
    v.append(sheet(('ui_items_y1', 'ui_items_y2'), 'items11', False, 1400, (4, 2)))     # 陽子編一章・二章
    v.append(sheet(*Y3))     # 陽子編三章
    if len(sys.argv) > 1: g = np.concatenate([o[:576, :960, :3]*o[:576, :960, 3:]+.09*(1-o[:576, :960, 3:]) for o in v], 1); cv2.imwrite(sys.argv[1], (g*255).astype(np.uint8))
