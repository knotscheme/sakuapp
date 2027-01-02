"""点呼の指を、白から灰色にする（2026-12-31、利用者「グレーぐらいにしておいて」）。形も、審査済みの色の絵も変えず、指の貼り場所だけを、色の絵の中の灰色の所へ移す。
rbx_mob.py tenko で書き出した後に一度だけ動かす（色の絵は git checkout で審査済みの物へ戻す）。python tools/tenko_te.py"""
import json, os, struct, numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); PX, PY, W = 509.5, 57.5, 1.4      # 灰色の所（1024 の絵の画素）と、使う半幅
F = {5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}; N = dict(SCALAR=1, VEC2=2, VEC3=3, VEC4=4, MAT4=16)
def yomu(p):
    d = open(p, 'rb').read(); n = struct.unpack('<I', d[12:16])[0]; j = json.loads(d[20:20+n]); return j, bytearray(d[28+n:]), d
def toru(j, b, i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; o = v.get('byteOffset', 0)+a.get('byteOffset', 0); assert not v.get('byteStride') ; k = N[a['type']]; return np.frombuffer(b, F[a['componentType']], a['count']*k, o).reshape(-1, k), o
g, gb, _ = yomu(f'{R}/art/mesh/tenko.glb'); P = np.concatenate([toru(g, gb, q['attributes']['POSITION'])[0] for m in g['meshes'] if m['name'].startswith('Chalk') for q in m['primitives']])
p = f'{R}/art/rbx/tenko.glb'; j, b, d = yomu(p); from scipy.spatial import cKDTree; T = cKDTree(P); n_ = 0; f_ = 0
for m in j['meshes']:
    for q in m['primitives']:
        X, _ = toru(j, b, q['attributes']['POSITION']); u, o = toru(j, b, q['attributes']['TEXCOORD_0']); near = T.query(X)[0] < 2e-5; I = toru(j, b, q['indices'])[0].reshape(-1, 3); ok = near[I].all(1); k = np.zeros(len(X), bool); k[I[ok]] = True
        assert not k[I[~ok]].any(), '指でない面と、点を分け合っている'
        u = u.copy(); t = np.stack([np.sin(X[k] @ [61., 23, 11]), np.sin(X[k] @ [17., 47, 71])], 1); u[k] = (np.array([PX, PY])+t*W)/1024; b[o:o+u.nbytes] = u.astype('<f4').tobytes(); n_ += int(k.sum()); f_ += int(ok.sum())
print('移した点', n_, '面', f_, '元の指の点', len(P)); h = len(d)-len(b); open(p, 'wb').write(d[:h]+bytes(b))
