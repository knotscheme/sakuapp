"""八章の舞台の絵。襖の墨絵（松・竹・梅・金地の松）と、濡れた石畳。python tools/e8.py → art/rbx/{e8,ishi8}_{color,normal,rough}
墨絵は、利用者の絵 art/raw/key_ch8_kyaku.jpg から筆だけを取り出し、舞台の襖紙（fusu6）・金箔（kin）に重ねる"""
import os, cv2, numpy as np
from scipy.spatial import cKDTree
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); O = f'{R}/art/rbx'; S = 1024; g = np.random.default_rng(8); A = lambda *q: np.array(q, np.float32)
nz = lambda s, n=S: (lambda a: a/a.std())(cv2.GaussianBlur(np.pad(g.normal(0, 1, (n, n)).astype(np.float32), 200, mode='wrap'), (0, 0), s)[200:-200, 200:-200])
def save(n, c, rough, hh, k):
    cv2.imwrite(f'{O}/{n}_color.jpg', np.clip(c, 0, 255).astype(np.uint8), [1, 92]); gx, gy = (np.roll(hh, -1, 1)-np.roll(hh, 1, 1))*k, (np.roll(hh, -1, 0)-np.roll(hh, 1, 0))*k; v = np.stack([-gx, gy, np.ones_like(gx)], 2); v /= np.linalg.norm(v, axis=2, keepdims=True)
    cv2.imwrite(f'{O}/{n}_normal.png', cv2.resize((v[..., ::-1]*127.5+127.5).astype(np.uint8), (1024, 1024), interpolation=cv2.INTER_AREA)); cv2.imwrite(f'{O}/{n}_rough.png', cv2.resize(np.clip(rough*255, 0, 255).astype(np.uint8), (512, 512)))
def sumi(x0, x1):      # 筆の濃さ（1=紙のまま）。布団・行灯に隠れた隅は、絵が無いので紙に戻す
    im = cv2.imread(f'{R}/art/raw/key_ch8_kyaku.jpg').astype(np.float32)[205:370, x0:x1]; h, w = im.shape[:2]; lu = cv2.resize(im.mean(2), (S*2, S*2), interpolation=cv2.INTER_CUBIC); mid = S; b = cv2.GaussianBlur(cv2.dilate(cv2.GaussianBlur(lu, (0, 0), 6), np.ones((9, 9)), iterations=12), (0, 0), 60); r = np.clip(lu/b, 0, 1)
    Y, X = np.mgrid[0:S*2, 0:S*2]/(S*2.); st = lambda t: np.clip(t, 0, 1)**2*(3-2*np.clip(t, 0, 1)); hide = np.maximum.reduce([st((Y-.80)/.05)*st((.36-X)/.05), st((Y-.74)/.05)*st((X-.86)/.03), np.exp(-((X-.5)/.012)**4), st((.10-X)/.03)*st((Y-.45)/.03)*st((.64-Y)/.03), st((X-.90)/.03)*st((Y-.45)/.03)*st((.64-Y)/.03), st((.03-Y)/.02), st((.02-X)/.02), st((X-.98)/.02), st((Y-.97)/.02)])
    r = np.clip((r-.30)/.52, 0, 1); r = r+(r-cv2.GaussianBlur(r, (0, 0), 9))*1.1; return np.clip(r*(1-hide)+hide, 0, 1)
P = [sumi(*q) for q in ((84, 259), (426, 600), (769, 941))]; out = np.zeros((S*2, S*2, 3), np.float32); Hh = np.zeros((S*2, S*2), np.float32)
pap = cv2.resize(cv2.imread(f'{O}/fusu6_color.jpg').astype(np.float32), (S, S)); pap = pap*0+A(108, 138, 154)*(1+.10*nz(90)+.05*nz(14)+.03*nz(2))[..., None]; kin = cv2.resize(cv2.imread(f'{O}/kin_color.jpg').astype(np.float32), (S, S))*(1+.10*nz(60))[..., None]; kin = (kin.mean(2, keepdims=True)*.42+kin*.58)*A(1.0, 1.06, 1.06)
def drop(k):      # 剥げ
    f = nz(70)*.75+nz(18)*.35+nz(5)*.12; return cv2.GaussianBlur((f > np.quantile(f, 1-k)).astype(np.float32), (0, 0), 1.2)[..., None]
for i, r in enumerate(P+[P[0]]):
    r = cv2.resize(r, (S, S), interpolation=cv2.INTER_AREA)[..., None]; r = r**.8; gold = i == 3; base = kin if gold else pap; ink = A(26, 34, 36) if not gold else A(30, 44, 34); leaf = np.clip((.62-np.mgrid[0:S, 0:S][0]/S)*4, 0, 1)[..., None] if gold else 0
    ink = ink*(1-leaf)+A(38, 66, 44)*leaf if gold else ink; c = base*r+ink*(.8+.2*r)*(1-r); d = drop(.045 if gold else .02); c = c*(1-d)+A(46, 64, 78)*(1+.1*nz(3))[..., None]*d; e = np.minimum.reduce([*[np.abs(q) for q in (np.mgrid[0:S, 0:S][0]/S, 1-np.mgrid[0:S, 0:S][0]/S)]]); c *= (.72+.28*np.clip(e/.10, 0, 1))[..., None]; y, x = i//2*S, i % 2*S; out[y:y+S, x:x+S] = c; Hh[y:y+S, x:x+S] = -d[..., 0]*2+nz(2)*.15
save('e8', out, np.full((S, S), .93, np.float32), Hh, .5)
# 石畳：角の取れた不ぞろいの平石。目地は暗く沈み、所々に水が残る
n = 7; jit = g.uniform(-.47, .47, (n, n, 2)); pt = np.array([((i+.5+jit[i, j, 0])*S/n, (j+.5+jit[i, j, 1])*S/n) for i in range(n) for j in range(n)]); al = np.concatenate([pt+[a*S, b*S] for a in (-1, 0, 1) for b in (-1, 0, 1)]); Y, X = np.mgrid[0:S, 0:S]; w = np.stack([X+7*nz(26)+2.5*nz(7), Y+7*nz(26)+2.5*nz(7)], 2).reshape(-1, 2); d, k = cKDTree(al).query(w, k=2, workers=1)
ed = ((d[:, 1]**2-d[:, 0]**2)/(2*np.linalg.norm(al[k[:, 1]]-al[k[:, 0]], axis=1))).reshape(S, S).astype(np.float32); m = np.clip((ed-1.5)/5, 0, 1); m = m*m*(3-2*m); t = (k[:, 0] % (n*n)).reshape(S, S); v = g.uniform(.72, 1.18, n*n)[t]; tl = g.normal(0, 1, (n*n, 2))[t]; hh = m*6+(tl[..., 0]*(X % 113)+tl[..., 1]*(Y % 113))*0+nz(9)*.55+nz(3)*.3+v*3
iwa = cv2.resize(cv2.imread(f'{O}/iwa_color.jpg').astype(np.float32), (S, S)); iwa = (iwa.mean(2, keepdims=True)*.72+iwa*.28)*.86*A(.90, .98, 1.0); wet = np.clip(nz(70)*.6+nz(20)*.3+.1, 0, 1); c = iwa*(v*(1-.35*wet))[..., None]*m[..., None]+A(27, 32, 33)*(1-m)[..., None]; save('ishi8', c, .62-.40*wet*m+.05*nz(4), hh, .55)
# 畳：六章の傷んだ畳に、藺草の色を戻す（五章の畳は新しすぎて黄色い）
a, b = [cv2.resize(cv2.imread(f'{O}/{n}_color.jpg').astype(np.float32), (S, S)) for n in ('tata6', 'tatami5')]; lo = cv2.GaussianBlur(a, (0, 0), 30); c = a/np.maximum(lo, 12)*(lo*.55+lo.mean()*.45); t = b.mean((0, 1)); t = t/t.mean(); eg = np.abs((np.mgrid[0:S, 0:S][0]/S % .5)-.25) > .233; c = np.where(eg[..., None], a, c*(t*.36+.64)*A(1.10, 1.10, 1.12)); save('tata8', c, np.full((S, S), .9, np.float32), c.mean(2)/40, .4)
