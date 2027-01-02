"""里の名札のアイコン：art/raw/ui_na_*.jpg（黒い地に一つ）→ nafuda.png（192px。横に5つ、2段まで）。python tools/rbx_nafuda.py [出力.png] [確認の絵.jpg]"""
import os, sys, cv2, numpy as np
sys.argv, av = sys.argv[:1], sys.argv[1:]; R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src = open(f'{R}/tools/rbx_purse.py').read(); exec(src[src.index('import os'):src.index('full = True')].replace('__file__', repr(os.path.abspath(__file__))))      # 切り抜きは、銭の絵と同じ
NA = ('kaji', 'kimono', 'teawase', 'omen', 'mon', 'otomo', 'kutsu', 'shishi'); out = np.zeros((512, 1024, 4), np.float32)
for i, n in enumerate(NA):
    im = cv2.imread(f'{R}/art/raw/ui_na_{n}.jpg')
    if im is None: print('まだ無い', n); continue
    x, y = i % 5*192, i//5*192; q = im.astype(np.float32)
    if n == 'kaji':      # 金床の暗い所が、地に溶けて欠けないように。明るい縁で囲まれた中を塗ってから切り抜く
        g = cv2.GaussianBlur(q, (0, 0), 1.5); bg = np.median(q[:8].reshape(-1, 3), 0); k = cv2.morphologyEx((np.abs(g-bg).max(2) > 9).astype(np.uint8)*(g.mean(2) > bg.mean()+3), cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (31, 31))); c_, _ = cv2.findContours(k, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); m = np.zeros(k.shape, np.uint8); cv2.drawContours(m, [max(c_, key=cv2.contourArea)], -1, 1, -1); m = cv2.erode(m, np.ones((3, 3), np.uint8)); q = np.where(m[..., None] > 0, np.maximum(q*1.3, bg+18), bg)
    if n in ('otomo', 'kutsu'): q = np.where(np.abs(q-np.median(q[:8].reshape(-1, 3), 0)).max(2, keepdims=True) > 12, q*1.18, q)
    out[y:y+192, x:x+192] = cut(q, 1e5 if n == 'kutsu' else 900)
cv2.imwrite(av[0] if av else f'{R}/art/rbx/ui/nafuda.png', (out*255+.5).astype(np.uint8))
if len(av) > 1:
    a = out[:384, :960]; big = np.vstack([a[..., :3]*a[..., 3:]+b*(1-a[..., 3:]) for b in (.10, .6)]); s = cv2.resize(np.float32(a[..., :3]*a[..., 3:]+.05*(1-a[..., 3:])), None, fx=28/192, fy=28/192, interpolation=cv2.INTER_AREA); s = cv2.resize(s, None, fx=4, fy=4, interpolation=cv2.INTER_CUBIC); big = np.vstack([big, np.pad(s, ((0, 0), (0, 960-s.shape[1]), (0, 0)))]); cv2.imwrite(av[1], (big.clip(0, 1)*255).astype(np.uint8))
