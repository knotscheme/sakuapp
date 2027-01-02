"""刀「返り灯」の筆跡 → art/rbx/ui/fx_sl_kaeribi.png。砕ける波の弧。python tools/nami_fx.py [見本.jpg]"""
import sys, numpy as np, cv2
sys.argv, A_ = sys.argv[:1], sys.argv[1:]
import rbx_fx as R_
from rbx_fx import field, env, grain, st, sheet, noise, O, H, W, K
R_.y, R_.x = np.mgrid[0:H*K, 0:W*K].astype(np.float32)/K
def nami():      # 外の縁は刃と灯りの線。その内側へ、設計図の刀の波がしらを、弧に沿って並べる
    i = cv2.imread(f'{O}/../../raw/kaeribi_sword.jpg'); h, w = i.shape[:2]; m = np.zeros((h+2, w+2), np.uint8); cv2.floodFill(cv2.GaussianBlur(i, (3, 3), 0), m, (3, 3), 0, (7,)*3, (7,)*3, 4 | (255 << 8) | cv2.FLOODFILL_FIXED_RANGE | cv2.FLOODFILL_MASK_ONLY); k = (m[1:-1, 1:-1] == 0).astype(np.float32); l = i.astype(np.float32).max(-1)/255
    u, e = field(); t = env(u, .5); n = grain(u, e, 26, 60, 3); f = st(0, .08, t); rim = np.exp(-np.clip(e, 0, 9)*50)*st(-.005, .003, e); steel = st(-.003, .004, e)*st(.050*t+.004, .040*t, e)
    X = 545+np.clip((u-.05)/.90, 0, 1)*632; base = np.interp(X, (545, 700, 900, 1000, 1100, 1177), (203, 205, 203, 197, 188, 172)); Y = base-(e-.022)/.0021/np.clip(t, .45, 1)      # 波は刃の側から内へ立つ
    on = (e > .012)*st(.03, .06, u)*st(.97, .945, u); q = lambda a: cv2.remap(a.astype(np.float32), X.astype(np.float32), Y.astype(np.float32), cv2.INTER_CUBIC, borderValue=0)*on
    M, B = np.clip(q(k), 0, 1), np.clip(q(l), 0, 1); foam = st(.42, .80, B); L = np.maximum.reduce([rim, steel*(.12+.35*st(.5, .8, n)), M*(.10+.30*B), M*foam*.98]); A = np.maximum.reduce([rim*.7, steel, M*(.62+.36*foam)]); sheet('fx_sl_kaeribi', L*f, A*f)
if __name__ == '__main__':
    nami()
    if A_: i = cv2.imread(f'{O}/fx_sl_kaeribi.png', -1).astype(np.float32); print(i.shape); a = i[..., 3:]/255; bg = np.array([70, 60, 50.]); cv2.imwrite(A_[0], cv2.resize(i[..., :3]*a+bg*(1-a), (900, int(900*i.shape[0]/i.shape[1]))))
