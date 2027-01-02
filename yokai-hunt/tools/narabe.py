"""紅蓮と裏衣の extra の絵を並べ直す：顔の布を、列の境目で三つ（左・しみのある真ん中・右）に切り、横に寝かせて離して置く。肌の無地は隅の小さな升へ縮める。
模型（glb）の貼り位置も一緒に直すので、着せた姿は変わらない。切った所の点は、同じ場所に二つ重ねる（隙間は出ない）。
hero_export.py → muji.py → これ、の順に一度だけ（二度目は、模型の印を見て何もしない）。python3 tools/narabe.py"""
import json, os, struct, cv2, numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
A = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/art/rbx'; GRAY = (70, 72, 74); K, O = .05, .008      # 肌の升の縮み方と、置く所（左上の隅）
CUT = (0, 9, 17, 26); M = 4      # 布の 26 列をどこで切るか。M：帯のまわりに足す余白（1/512 の升）
SET = {'guren': dict(skin=(.505, .5475), cloth=(.2620, .5525, .4338, .8084), put=((.07, .08), (.17, .25), (.21, .42))),      # put：左・真ん中・右の帯の置き場（左上）
       'uragoromo': dict(skin=(.665, .7315), cloth=(.6838, .0012, .9148, .3445), put=((.07, .10), (.52, .34), (.12, .58)))}
T = {5126: '<f4', 5123: '<u2', 5125: '<u4', 5121: 'u1'}; N = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}
class Glb:
    def __init__(s, p):
        s.p = p; b = open(p, 'rb').read(); l = struct.unpack('<I', b[12:16])[0]; s.j = json.loads(b[20:20+l]); d = b[28+l:]; s.v = [d[v.get('byteOffset', 0):v.get('byteOffset', 0)+v['byteLength']] for v in s.j['bufferViews']]
    def acc(s, i):
        a = s.j['accessors'][i]; k = N[a['type']]; assert not s.j['bufferViews'][a['bufferView']].get('byteStride'); return np.frombuffer(s.v[a['bufferView']], T[a['componentType']], a['count']*k, a.get('byteOffset', 0)).reshape(-1, k)
    def put(s, i, r):      # 中身を丸ごと差し替える（点が増えてもよい）
        a = s.j['accessors'][i]; assert not a.get('byteOffset') and sum(q.get('bufferView') == a['bufferView'] for q in s.j['accessors']) == 1; r = r.astype(T[a['componentType']]); s.v[a['bufferView']] = r.tobytes(); a['count'] = len(r)
        if 'min' in a: a['min'], a['max'] = r.min(0).tolist(), r.max(0).tolist()
    def prims(s): return [p for m in s.j['meshes'] if m['name'].startswith('M_Extra') for p in m['primitives']]
    def extra(s):      # extra の絵を使う面のまとまりごとに、(貼り位置, 面)
        for p in s.prims(): yield p['attributes']['TEXCOORD_0'], s.acc(p['attributes']['TEXCOORD_0']), s.acc(p['indices']).ravel().astype(int).reshape(-1, 3)
    def save(s):
        d = b''
        for v, b in zip(s.j['bufferViews'], s.v): d += b'\0'*(-len(d) % 4); v['byteOffset'], v['byteLength'] = len(d), len(b); d += b
        d += b'\0'*(-len(d) % 4); s.j['buffers'][0]['byteLength'] = len(d); q = json.dumps(s.j, separators=(',', ':'), ensure_ascii=False).encode(); q += b' '*(-len(q) % 4)
        open(s.p, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28+len(q)+len(d))+struct.pack('<I4s', len(q), b'JSON')+q+struct.pack('<I4s', len(d), b'BIN\0')+d)
def isle(uv, F):      # 絵の上でつながっている所ごとの番号（点ごと）
    u, iv = np.unique(np.round(uv, 5), axis=0, return_inverse=True); g = iv.ravel()[F]; n = len(u); return connected_components(coo_matrix((np.ones(len(g)*2), (np.r_[g[:, 0], g[:, 1]], np.r_[g[:, 1], g[:, 2]])), shape=(n, n)), directed=False)[1][iv.ravel()]
def go(n):
    g = Glb(f'{A}/{n}.glb'); s = SET[n]
    if g.j['asset'].get('extras', {}).get('narabe'): print(n, '済んでいる'); return
    x1, y1 = s['skin']; c = np.array(s['cloth']); cx = lambda k: c[0]+(c[2]-c[0])*k/26; used, moved, add = [], [0, 0], 0
    R = [(int(np.floor(cx(a)*512))-M, int(np.floor(c[1]*512))-M, int(np.ceil(cx(b)*512))+M, int(np.ceil(c[3]*512))+M) for a, b in zip(CUT, CUT[1:])]; D = [np.round(np.array(q)*512).astype(int) for q in s['put']]      # 切り出す枠と置き場（1/512 の升）。どの大きさの絵でも画素に合う
    lay = lambda P, i: np.c_[D[i][0]+P[:, 1]*512-R[i][1], D[i][1]+R[i][2]-P[:, 0]*512]/512      # 左へ 90 度寝かせる
    for p in g.prims():
        at = p['attributes']; uv = g.acc(at['TEXCOORD_0']); F = g.acc(p['indices']).ravel().astype(int).reshape(-1, 3); L = isle(uv, F); w = uv.astype(np.float64); F2 = F.copy(); src = []
        for q in np.unique(L):
            m = L == q; P = uv[m]; lo, hi = P.min(0), P.max(0); fm = m[F[:, 0]]
            if ((P[:, 0] < x1) & (P[:, 1] < y1)).any(): w[m] = P*K+O; moved[0] += fm.sum()
            elif np.abs(np.r_[lo, hi]-c).max() < .001:
                col = (uv[:, 0]-c[0])/(c[2]-c[0])*26; band = np.digitize(col[F].mean(1), CUT[1:3]); own = np.full(len(uv), -1); moved[1] += fm.sum()
                for i in range(3):
                    fs = np.flatnonzero(fm & (band == i)); assert col[F[fs]].min() > CUT[i]-.05 and col[F[fs]].max() < CUT[i+1]+.05
                    for v in np.unique(F[fs]):
                        if own[v] < 0: own[v] = i; w[v] = lay(uv[v:v+1].astype(np.float64), i)[0]
                        else: F2[fs] = np.where(F[fs] == v, len(uv)+len(src), F2[fs]); src.append((v, lay(uv[v:v+1].astype(np.float64), i)[0]))
            else: used.append(uv[F[fm]])
        if src:
            ix = [v for v, _ in src]; add += len(ix)
            for k, i in at.items():
                if k != 'TEXCOORD_0': r = g.acc(i); g.put(i, np.vstack([r, r[ix]]))
            w = np.vstack([w, [u for _, u in src]]); assert len(w) < 65536; o = g.acc(p['indices']); g.put(p['indices'], F2.reshape(o.shape))
        g.put(at['TEXCOORD_0'], w)
    assert moved[1] == 1248 and moved[0] > 5000 and add == 50, (moved, add)
    for t, e in (('color', 'jpg'), ('normal', 'png'), ('rough', 'png'), ('glow', 'png')):
        p = f'{A}/{n}_extra_{t}.{e}'; im = cv2.imread(p, -1) if os.path.exists(p) else None
        if im is None: continue
        h, w = im.shape[:2]; out = im.copy(); z = w//512; px = lambda v: int(round(v*w)); sk = im[:px(y1), :px(x1)].copy(); bg = {'color': GRAY, 'normal': im[px(y1)//2, px(x1)//2], 'rough': im[px(y1)//2, px(x1)//2], 'glow': 0}[t]
        a0, b0, a1, b1 = [px(v) for v in c]; b0 = max(b0, 0); pad = 12*z; big = cv2.copyMakeBorder(im[b0:b1, a0:a1], pad, pad, pad, pad, cv2.BORDER_REPLICATE)
        if t == 'normal': assert np.ptp(im[b0+2:b1-2, a0+2:a1-2].reshape(-1, 3), 0).max() == 0      # 布の凹凸は平ら。向きを直す必要は無い
        U = np.zeros((h, w), np.uint8)
        for Q in used:
            for f in np.round(Q*[w, h]).astype(np.int32): cv2.fillConvexPoly(U, f, 255)
        r = max(3, w//340); near = cv2.dilate(U, np.ones((2*r+1, 2*r+1), np.uint8)) > 0; zone = np.zeros((h, w), bool); zone[:px(y1+.02), :px(x1+.02)] = 1; zone[max(b0-px(.012), 0):b1+px(.012), max(a0-px(.012), 0):a1+px(.012)] = 1
        _, lb = cv2.distanceTransformWithLabels(255-U, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); at = np.zeros(lb.max()+1, int); at[lb[U > 0]] = np.flatnonzero(U.ravel()); src = out.reshape(h*w, -1)[at[lb]].reshape(out.shape)
        m = zone & (U == 0); out[m & near] = src[m & near]; out[m & ~near] = bg      # 余白：使う面のすぐ外は同じ色、ほかは灰色
        kx, ky, o = px(x1*K), px(y1*K), px(O); b = max(2, w//400); q = cv2.copyMakeBorder(cv2.resize(sk, (kx, ky), interpolation=cv2.INTER_NEAREST), b, b, b, b, cv2.BORDER_REPLICATE); out[o-b:o-b+q.shape[0], o-b:o-b+q.shape[1]] = q
        for (l, u, r_, d), (X, Y) in zip(R, D):      # 帯：切り口の外には、となりの布の続きを少し残す（つなぎ目が見えないように）
            q = np.rot90(big[u*z-b0+pad:d*z-b0+pad, l*z-a0+pad:r_*z-a0+pad]); hh, ww = q.shape[:2]; assert (hh, ww) == ((r_-l)*z, (d-u)*z) and not U[Y*z-8:Y*z+hh+8, X*z-8:X*z+ww+8].any(); out[Y*z:Y*z+hh, X*z:X*z+ww] = q
        cv2.imwrite(p, out, [1, 95] if e == 'jpg' else [])
    g.j['asset'].setdefault('extras', {})['narabe'] = 2; g.save(); print(n, '肌の面', moved[0], '布の面', moved[1], '切り口に足した点', add)
if __name__ == '__main__':
    for n in SET: go(n)
