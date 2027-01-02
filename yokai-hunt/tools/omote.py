"""模型の、裏返しの面を表へ返す（Roblox は裏の面を描かないので、裏返しだと中の面が見える）。
python tools/omote.py 名…        閉じた塊ごとに体積の符号を見て、負なら面の順と法線を返す。形・UV・点の数は変えない → art/rbx/名.glb
python tools/omote.py --look     全部の模型を数えるだけ"""
import json, os, struct, sys, glob, numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components as CC
A = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'art/rbx')
def meguru(f):
    b = bytearray(open(f, 'rb').read()); n = struct.unpack('<I', b[12:16])[0]; g = json.loads(b[20:20+n]); o = 28+n
    def acc(i): a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; c = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3}[a['type']]; return np.frombuffer(b, {5126: 'f4', 5123: 'u2', 5125: 'u4'}[a['componentType']], a['count']*c, o+v.get('byteOffset', 0)+a.get('byteOffset', 0)).reshape(-1, c)
    for m in g['meshes']:
        for p in m['primitives']: yield m['name'], acc(p['attributes']['POSITION']), acc(p['attributes']['NORMAL']) if 'NORMAL' in p['attributes'] else None, acc(p['indices'])
    yield None, b, None, None
def ura(P, F, eps=5):      # 裏返しの面。閉じた塊（縁が 12% より少ない）だけを見る
    P = P.astype(float); F = F.reshape(-1, 3).astype(int); s = 1/max(np.ptp(P, 0).max(), 1e-9); _, i = np.unique((P*s).round(eps), axis=0, return_inverse=True); G = i.ravel()[F]; n = G.max()+1
    k = CC(coo_matrix((np.ones(len(F)*2), (np.r_[G[:, 0], G[:, 1]], np.r_[G[:, 1], G[:, 2]])), (n, n)), False)[1][G[:, 0]]; m = k.max()+1; e = np.cross(P[F[:, 1]]-P[F[:, 0]], P[F[:, 2]]-P[F[:, 0]]); c = np.stack([np.bincount(k, P[F[:, 0], j], m) for j in range(3)], 1)/np.bincount(k, minlength=m)[:, None]
    v = np.bincount(k, ((P[F[:, 0]]-c[k])*e).sum(1), m)/(np.bincount(k, np.linalg.norm(e, axis=1), m)**1.5+1e-15); ed = np.sort(np.r_[G[:, :2], G[:, 1:], G[:, [2, 0]]], 1); _, q, ct = np.unique(ed[:, 0].astype(np.int64)*n+ed[:, 1], return_inverse=True, return_counts=True); kk = np.r_[k, k, k]; op = np.bincount(kk, ct[q.ravel()] == 1, m)/np.bincount(kk, minlength=m)
    return ((v < -.004) & (op < .12))[k]
if __name__ == '__main__':
    if sys.argv[1:] == ['--look']:
        for f in sorted(glob.glob(A+'/*.glb')):
            for nm, P, N, F in meguru(f):
                if nm and N is not None: u = ura(P, F); u.sum() > 30 and u.mean() > .02 and print(os.path.basename(f), nm, f'裏返し {u.sum()} / {len(u)}')
        sys.exit()
    for a in sys.argv[1:]:
        f = f'{A}/{a}.glb'; t = 0
        for nm, P, N, F in meguru(f):
            if nm is None: open(f, 'wb').write(P); break
            u = ura(P, F); T = F.reshape(-1, 3); w = np.unique(T[u]); r = np.unique(T[~u]); assert not len(np.intersect1d(w, r)), '表と裏で、点を分け合っている'
            T[u] = T[u][:, [0, 2, 1]]; N[w] *= -1; t += u.sum()
        print(a, '返した面', t)
