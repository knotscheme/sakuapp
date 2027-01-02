"""薄い布に、裏の面を足す（Roblox は裏を描かないので、反対側から見ると消える）。python tools/ura.py art/rbx/village.glb 質感…
縁の開いた布のかたまりだけ、向きを逆にした面を同じ所に足す。形・名前・置き場所は変えない。二度かけても増えない（縁が閉じるため）"""
import json, struct, sys, collections, numpy as np
CT = {5120: 'i1', 5121: 'u1', 5122: 'i2', 5123: 'u2', 5125: 'u4', 5126: 'f4'}; NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
def run(path, mats):
    d = open(path, 'rb').read(); n = struct.unpack('<I', d[12:16])[0]; J = json.loads(d[20:20+n]); B = bytearray(d[28+n:28+n+struct.unpack('<I', d[20+n:24+n])[0]])
    def get(i):
        a = J['accessors'][i]; v = J['bufferViews'][a['bufferView']]; c = NC[a['type']]; t = np.dtype('<'+CT[a['componentType']]); assert v.get('byteStride', t.itemsize*c) == t.itemsize*c
        return np.frombuffer(B, t, a['count']*c, v.get('byteOffset', 0)+a.get('byteOffset', 0)).reshape(a['count'], c).copy()
    def put(i, x, ct=None):      # 新しい置き場と番号へ書く（同じ番号を、ほかの部品と分け合っている事がある）
        while len(B) % 4: B.append(0)
        a = dict(J['accessors'][i]); J['bufferViews'].append({'buffer': 0, 'byteOffset': len(B), 'byteLength': x.nbytes, **({'target': J['bufferViews'][a['bufferView']]['target']} if 'target' in J['bufferViews'][a['bufferView']] else {})}); B.extend(x.tobytes()); a.update(bufferView=len(J['bufferViews'])-1, count=len(x)); a.pop('byteOffset', None); a['componentType'] = ct or a['componentType']; J['accessors'].append(a); return len(J['accessors'])-1
    done = []
    for m in J['meshes']:
        if m['name'].split('__')[-1].split('.')[0] not in mats: continue
        for p in m['primitives']:
            V = get(p['attributes']['POSITION']); F = get(p['indices']).reshape(-1, 3); _, w = np.unique(np.round(V, 4), axis=0, return_inverse=True); w = w.ravel(); G = w[F]; par = list(range(w.max()+1))
            def root(i):
                while par[i] != i: par[i] = par[par[i]]; i = par[i]
                return i
            for a, b, c in G: par[root(a)] = root(b); par[root(b)] = root(c)
            E = {(int(f[i]), int(f[(i+1) % 3])) for f in G for i in range(3)}; op = {root(a) for a, b in E if (b, a) not in E}; k = np.array([root(int(f[0])) in op for f in G]); 
            if not k.any(): continue
            Q = F[k]; u, r = np.unique(Q, return_inverse=True); r = r.reshape(-1, 3)
            for key, i in list(p['attributes'].items()):
                x = get(i); y = x[u].copy()
                if key == 'NORMAL': y = -y
                if key == 'TANGENT': y[:, 3] *= -1
                p['attributes'][key] = put(i, np.concatenate([x, y]))
            I = np.concatenate([F, r[:, ::-1]+len(V)]).reshape(-1, 1); c = 5125 if I.max() > 65535 else J['accessors'][p['indices']]['componentType']; p['indices'] = put(p['indices'], I.astype('<'+CT[c]), c); [J['accessors'][-1].pop(q, None) for q in ('min', 'max')]; done.append((m['name'], int(k.sum()), len(F)))
    J['buffers'][0]['byteLength'] = len(B); j = json.dumps(J, separators=(',', ':')).encode(); j += b' '*(-len(j) % 4); B.extend(b'\0'*(-len(B) % 4)); J['buffers'][0]['byteLength'] = len(B)
    open(path, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28+len(j)+len(B))+struct.pack('<I4s', len(j), b'JSON')+j+struct.pack('<I4s', len(B), b'BIN\0')+bytes(B)); return done
if __name__ == '__main__': [print(*q) for q in run(sys.argv[1], sys.argv[2:])]
