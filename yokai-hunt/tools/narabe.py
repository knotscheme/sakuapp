"""紅蓮と裏衣の extra の絵を並べ直す：顔の布を上下逆さに置き、肌の無地を隅の小さな升へ縮めて離す。模型（glb）の貼り位置も一緒に直すので、着せた姿は変わらない。
hero_export.py → muji.py → これ、の順に一度だけ（二度目は、模型の印を見て何もしない）。python3 tools/narabe.py"""
import json, os, struct, cv2, numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
A = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/art/rbx'; GRAY = (70, 72, 74); K, O = .05, .008      # 肌の升の縮み方と、置く所（左上の隅）
SET = {'guren': dict(skin=(.505, .5475), cloth=(.2620, .5525, .4338, .8084)), 'uragoromo': dict(skin=(.665, .7315), cloth=(.6838, .0012, .9148, .3445))}
class Glb:
    def __init__(s, p):
        s.p = p; b = open(p, 'rb').read(); l = struct.unpack('<I', b[12:16])[0]; s.j = json.loads(b[20:20+l]); s.d = bytearray(b[28+l:])
    def acc(s, i):
        a = s.j['accessors'][i]; v = s.j['bufferViews'][a['bufferView']]; t = {5126: '<f4', 5123: '<u2', 5125: '<u4'}[a['componentType']]; k = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3}[a['type']]; assert not v.get('byteStride')
        return np.frombuffer(s.d, t, a['count']*k, v.get('byteOffset', 0)+a.get('byteOffset', 0)).reshape(-1, k)
    def extra(s):      # extra の絵を使う面のまとまりごとに、(貼り位置, 面)
        for m in s.j['meshes']:
            if m['name'].startswith('M_Extra'):
                for p in m['primitives']: yield p['attributes']['TEXCOORD_0'], s.acc(p['attributes']['TEXCOORD_0']), s.acc(p['indices']).ravel().astype(int).reshape(-1, 3)
    def save(s):
        q = json.dumps(s.j, separators=(',', ':'), ensure_ascii=False).encode(); q += b' '*(-len(q) % 4); open(s.p, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28+len(q)+len(s.d))+struct.pack('<I4s', len(q), b'JSON')+q+struct.pack('<I4s', len(s.d), b'BIN\0')+bytes(s.d))
def isle(uv, F):      # 絵の上でつながっている所ごとの番号（点ごと）
    u, iv = np.unique(np.round(uv, 5), axis=0, return_inverse=True); g = iv.ravel()[F]; n = len(u); return connected_components(coo_matrix((np.ones(len(g)*2), (np.r_[g[:, 0], g[:, 1]], np.r_[g[:, 1], g[:, 2]])), shape=(n, n)), directed=False)[1][iv.ravel()]
def go(n):
    g = Glb(f'{A}/{n}.glb'); s = SET[n]
    if g.j['asset'].get('extras', {}).get('narabe'): print(n, '済んでいる'); return
    x1, y1 = s['skin']; c = np.array(s['cloth']); C = np.round((c[:2]+c[2:])*512)/512; used, moved = [], [0, 0]      # C：逆さにする軸。どの大きさの絵でも升目に合う
    for ai, uv, F in g.extra():
        L = isle(uv, F); w = uv.copy()
        for q in np.unique(L):
            m = L == q; P = uv[m]; lo, hi = P.min(0), P.max(0); f = m[F[:, 0]].sum()
            if ((P[:, 0] < x1) & (P[:, 1] < y1)).any(): w[m] = P*K+O; moved[0] += f
            elif np.abs(np.r_[lo, hi]-c).max() < .001: w[m] = C-P; moved[1] += f; used.append(w[F[m[F[:, 0]]]])
            else: used.append(uv[F[m[F[:, 0]]]])
        a = g.j['accessors'][ai]; v = g.j['bufferViews'][a['bufferView']]; o = v.get('byteOffset', 0)+a.get('byteOffset', 0); r = w.astype('<f4').tobytes(); g.d[o:o+len(r)] = r
        if 'min' in a: a['min'], a['max'] = w.min(0).tolist(), w.max(0).tolist()
    assert moved[1] == 1248 and moved[0] > 5000, moved
    for t, e in (('color', 'jpg'), ('normal', 'png'), ('rough', 'png'), ('glow', 'png')):
        p = f'{A}/{n}_extra_{t}.{e}'; im = cv2.imread(p, -1) if os.path.exists(p) else None
        if im is None: continue
        h, w = im.shape[:2]; out = im.copy(); px = lambda v, k: int(round(v*k)); X, Y = px(x1, w), px(y1, h); sk = im[:Y, :X].copy(); bg = {'color': GRAY, 'normal': im[Y//2, X//2], 'rough': im[Y//2, X//2], 'glow': 0}[t]
        a0, b0 = px(c[0], w)-2, max(px(c[1], h)-2, 0); a1, b1 = px(C[0], w)-a0, px(C[1], h)-b0; q = im[b0:b1, a0:a1][::-1, ::-1].copy()      # 逆さにした布
        if t == 'normal': q[..., 1:] = 255-q[..., 1:]      # 凹凸の向きも、逆さに合わせる
        out[b0:b1, a0:a1] = q; U = np.zeros((h, w), np.uint8)
        for T in used:
            for f in np.round(T*[w, h]).astype(np.int32): cv2.fillConvexPoly(U, f, 255)
        r = max(3, w//340); near = cv2.dilate(U, np.ones((2*r+1, 2*r+1), np.uint8)) > 0; zone = np.zeros((h, w), bool); zone[:px(y1+.02, h), :px(x1+.02, w)] = 1; zone[max(b0-px(.012, h), 0):b1+px(.012, h), max(a0-px(.012, w), 0):a1+px(.012, w)] = 1
        _, lb = cv2.distanceTransformWithLabels(255-U, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); at = np.zeros(lb.max()+1, int); at[lb[U > 0]] = np.flatnonzero(U.ravel()); src = out.reshape(h*w, -1)[at[lb]].reshape(out.shape)
        m = zone & (U == 0); out[m & near] = src[m & near]; out[m & ~near] = bg      # 余白：使う面のすぐ外は同じ色、ほかは灰色
        kx, ky, o = px(x1*K, w), px(y1*K, h), px(O, w); b = max(2, w//400); z = cv2.copyMakeBorder(cv2.resize(sk, (kx, ky), interpolation=cv2.INTER_NEAREST), b, b, b, b, cv2.BORDER_REPLICATE); out[o-b:o-b+z.shape[0], o-b:o-b+z.shape[1]] = z
        cv2.imwrite(p, out, [1, 95] if e == 'jpg' else [])
    g.j['asset'].setdefault('extras', {})['narabe'] = 1; g.save(); print(n, '肌の面', moved[0], '布の面', moved[1])
if __name__ == '__main__':
    for n in SET: go(n)
