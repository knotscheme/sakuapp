"""送る絵から、服や髪に隠れて決して見えない肌を消す（布の色で塗る）。見える所は一画素も変えない。元の art/tex は変えない。
どの動き・どの向きからも見えない面を探す → art/rbx/<名>_color.jpg・_normal.png。python tools/kakure.py 名…（rbx_mob.py の後）"""
import os, sys, cv2, numpy as np
from preview_mob import load, posed
from sculpt import raster
R0 = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); A = np.array; NUNO = dict(okami=(70, 52, 78), mio=(150, 132, 112), genji=(44, 62, 84), otama=(58, 120, 150), oboro_hito=(54, 58, 60), nue=(58, 60, 62), akaname=(50, 66, 80))
def mieru(n):      # 一度でも見えた面
    P, N, F, U, W, tex, nm, an, J = load(n); s = np.zeros(len(F), bool); H = 1000; Z = None
    for c in map(str, an['clips']):
        m = len(an[c+'_T'])
        for i in (np.linspace(0, m-1, 4 if c in ('walk', 'bow', 'himo') else 1 if c in ('idle', 'look') and n in ('nue', 'akaname') else 2).astype(int)):
            V = posed(n, c, int(i))[0]; ce = (V.min(0)+V.max(0))/2; k = H/np.ptp(V, axis=0).max()*.96
            for el in (-12, 8, 38, 70):      # 真下からのぞく向きは入れない（袖の奥は影になる）
                for az in np.arange(0, 360, 30 if el < 60 else 90)+(15 if el else 0):
                    a, e = np.radians(az), np.radians(el); f = A([np.sin(a)*np.cos(e), -np.cos(a)*np.cos(e), np.sin(e)]); r = A([np.cos(a), np.sin(a), 0]); u = np.cross(f, r) if np.cross(f, r)[2] > 0 else np.cross(r, f); q = V-ce      # f は見る人の向き
                    f_ = raster(np.stack([H/2+q@r*k, H/2-q@u*k], 1), -(q@f), F, np.zeros((len(V), 1), np.float32), H, H)[2]; s[np.unique(f_[f_ >= 0])] = True
    key = np.unique(np.round(P*(1000/np.ptp(P[:, 2]))).astype(int), axis=0, return_inverse=True)[1].ravel()[F]
    for _ in range(1): v = np.zeros(key.max()+1, bool); v[key[s].ravel()] = True; s = s | v[key].any(1)      # 縁は一回り残す
    return s, F, U
def hada(b):      # 肌の色か
    h, s, v = [q.astype(int) for q in cv2.split(cv2.cvtColor(b, cv2.COLOR_BGR2HSV))]; return ((h < 19) | (h > 175)) & (s > 34) & (s < 150) & (v > 105)
def nuru(n):
    s, F, U = mieru(n); T = 1024; p = f'{R0}/art/rbx/{n}_'; c, m = cv2.imread(f'{R0}/art/tex/{n}_color.jpg'), cv2.imread(p+'normal.png'); c = cv2.resize(c, (T, T), interpolation=cv2.INTER_AREA); c0 = c.copy()
    uv = np.stack([U[..., 0]*T, (1-U[..., 1])*T], -1)[F]; see = np.zeros((T, T), np.uint8); [cv2.fillConvexPoly(see, np.round(t*16).astype(np.int32), 1, cv2.LINE_8, 4) for t in uv[s]]
    see = cv2.dilate(see, np.ones((9, 9), np.uint8)) > 0; k = ~see & (hada(c) | (n in ('nue', 'akaname'))); k = cv2.morphologyEx(k.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)).astype(bool) & ~see      # 見える面の周り4画素は、にじみ止めに残す
    nz = cv2.GaussianBlur(np.random.default_rng(3).random((T, T)).astype(np.float32), (0, 0), 1.2); nz = (nz-nz.mean())/nz.std(); c[k] = np.clip(A(NUNO[n])*(1+.05*nz[k])[:, None], 0, 255); m[k] = (255, 128, 128)
    if n in ('nue', 'akaname'): from ungaikyo_himo import cha; from akami import soft; c = cha(c) if n == 'nue' else soft(c)      # 赤い布を茶へ、舌の赤みを灰へ（肉や血に見えないように）
    if n in ('nue', 'akaname'): r = cv2.resize(cv2.imread(f'{R0}/art/tex/{n}_rough.jpg', 0), (512, 512), interpolation=cv2.INTER_AREA).astype(np.float32); cv2.imwrite(p+'rough.png', cv2.GaussianBlur(r.mean()+(r-r.mean())*.35, (0, 0), 2).astype(np.uint8))      # 手足の形が浮かないように
    cv2.imwrite(p+'color.jpg', c, [1, 94]); cv2.imwrite(p+'normal.png', m); a = np.abs(cv2.imread(p+'color.jpg').astype(int)-c0)[see].max() if see.any() else 0
    print(n, '見えない面 %d/%d' % ((~s).sum(), len(s)), '肌の広さ %.1f%% → %.1f%%' % (100*hada(c0).mean(), 100*hada(c).mean())); return c
if __name__ == '__main__': [nuru(n) for n in sys.argv[1:]]
