"""顔・首・髪・手の面だけを、元の絵（2048）から縮めずに切り出し、1024 の一枚へ詰め直す（書き出しで全体を 1024 に縮めても、顔はぼけない）。
rbx_mob.py から kao_e.wakeru(名, 部品の網) で使う。UV は平行移動だけなので、法線の絵の向きは変わらない → art/rbx/<名>_face_{color,normal,rough}"""
import os, cv2, numpy as np
R_ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def wakeru(n, obs, S=1024, pad=5):
    im = {k: cv2.imread(f'{R_}/art/tex/{n}_{k}.{e}') for k, e in (('color', 'jpg'), ('normal', 'png'), ('rough', 'jpg'))}; T = im['color'].shape[0]; Q = []; m = np.zeros((T, T), np.uint8)
    for o in obs:
        u = o.data.uv_layers.active.data; q = np.empty(len(u)*2); u.foreach_get('uv', q); q = (q.reshape(-1, 3, 2)*[1, -1]+[0, 1])*T; Q.append(q)
        for t in np.floor(q).astype(np.int32).clip(0, T-1): cv2.fillConvexPoly(m, t, 255)
    k, lab, st, _ = cv2.connectedComponentsWithStats(m); od = sorted(range(1, k), key=lambda i: -st[i, 3]); at = {}; x = y = h = 0
    sky = np.zeros(S, int)
    for i in od:      # 背の高い島から、いちばん低くおさまる所へ落とす。小さい島は、すき間を狭く
        q_ = pad if st[i, 4] > 600 else 3; a, b = st[i, 2]+2*q_, st[i, 3]+2*q_; tp = np.lib.stride_tricks.sliding_window_view(sky, a).max(1); x = int(tp.argmin()); y = int(tp[x]); assert y+b <= S, ('絵に入りきらない', n, i, k); at[i] = (x+q_, y+q_); sky[x:x+a] = y+b
    y, h = int(sky.max()), 0
    print('顔の絵：島', k-1, '使った高さ', y+h, '/', S); out = {q: np.zeros((S, S, 3), np.uint8) for q in im}; ok = np.zeros((S, S), np.uint8); K_ = np.ones((3, 3), np.uint8)
    for i in od:
        x0, y0, w, h, _ = st[i]; X, Y = at[i]; a, b, c, d = max(x0-2, 0), max(y0-2, 0), min(x0+w+2, T), min(y0+h+2, T); g = cv2.dilate((lab[b:d, a:c] == i).astype(np.uint8), K_, iterations=2) > 0; sl = np.s_[Y+b-y0:Y+d-y0, X+a-x0:X+c-x0]; ok[sl][g] = 1
        for q in im: out[q][sl][g] = im[q][b:d, a:c][g]
    _, l2 = cv2.distanceTransformWithLabels(1-ok, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); ys, xs = np.nonzero(ok); lut = np.zeros((l2.max()+1, 2), int); lut[l2[ys, xs]] = np.c_[ys, xs]; f = lut[l2]      # すき間は、いちばん近い色で埋める（遠くで見た時ににじまない）
    for q in out: out[q] = out[q][f[..., 0], f[..., 1]]
    far = cv2.distanceTransform(1-ok, cv2.DIST_L2, 5) > 7; out['color'][far] = (40, 38, 38); hira(out['normal'])      # 島から離れたすき間は、肌を伸ばさず無地に
    c = out['color'].astype(np.float32); b_, g_, r_ = np.moveaxis(c, 2, 0); aka = cv2.GaussianBlur((((r_-g_) > 22) & (r_ < 150)).astype(np.float32), (0, 0), 1.2); i0 = max(od, key=lambda i: st[i, 2]*st[i, 3]*(st[i, 4] > .6*st[i, 2]*st[i, 3])*(im['color'][lab == i].mean() > 110)); X, Y = at[i0]; aka[Y:Y+st[i0, 3], X:X+st[i0, 2]] = 0      # 目の裏など、見えない所の暗い赤は、灰みの茶へ（顔の島は触らない）
    gr = c.mean(2, keepdims=True)*[.90, .98, 1.12]; out['color'] = (c+(gr-c)*aka[..., None]*.85).clip(0, 255).astype(np.uint8)
    O = f'{R_}/art/rbx/{n}_face_'; cv2.imwrite(O+'color.jpg', out['color'], [1, 95]); cv2.imwrite(O+'normal.png', out['normal']); cv2.imwrite(O+'rough.png', cv2.resize(out['rough'], (S//2, S//2), interpolation=cv2.INTER_AREA))
    mv = np.zeros((k, 2)); [mv.__setitem__(i, (at[i][0]-st[i, 0], at[i][1]-st[i, 1])) for i in od]
    for o, q in zip(obs, Q):
        p = np.floor(q).astype(int).clip(0, T-1); L = lab[p[..., 1], p[..., 0]]; assert (L > 0).all() and (L == L[:, :1]).all(), ('島をまたぐ面', o.name); v = (q+mv[L])/S; o.data.uv_layers.active.data.foreach_set('uv', (v*[1, -1]+[0, 1]).ravel().astype(np.float32))


def hira(N):      # 凹凸の絵の、黒く抜けた所（向きが無い）を平らにする
    N[N.max(2) < 60] = (255, 128, 128)


def nokosu(n, obs, S=1024):
    """体の絵から、もう使わない顔・目・肌の切れ端を消す（使う面の所だけ残し、ほかは一番近い布の色）。書き出した後に呼ぶ"""
    O = f'{R_}/art/rbx/{n}_'; m = np.zeros((S, S), np.uint8)
    for o in obs:
        u = o.data.uv_layers.active.data; q = np.empty(len(u)*2); u.foreach_get('uv', q); q = (q.reshape(-1, 3, 2)*[1, -1]+[0, 1])*S
        for t in np.floor(q).astype(np.int32).clip(0, S-1): cv2.fillConvexPoly(m, t, 1)
    ok = cv2.dilate(m, np.ones((3, 3), np.uint8)); _, l2 = cv2.distanceTransformWithLabels(1-ok, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); ys, xs = np.nonzero(ok); lut = np.zeros((l2.max()+1, 2), int); lut[l2[ys, xs]] = np.c_[ys, xs]; f = lut[l2]; far = cv2.distanceTransform(1-ok, cv2.DIST_L2, 5) > 5
    c = cv2.imread(O+'color.jpg')[f[..., 0], f[..., 1]]; c[far] = (150, 152, 152); cv2.imwrite(O+'color.jpg', c, [1, 94]); N = cv2.imread(O+'normal.png'); N[far] = (255, 128, 128); hira(N); cv2.imwrite(O+'normal.png', N)
