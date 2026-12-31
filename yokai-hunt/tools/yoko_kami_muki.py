"""陽子の髪の、光を受ける向き（法線）を、面の表に合わせる。形・骨・重み・絵は1バイトも変えない。逆だと、後ろの火を前髪で受けてオレンジに光る。
python tools/yoko_kami_muki.py [yoko yoko_kitsune]（yoko_export.py の最後からも呼ぶ。2度かけても同じ）"""
import json, os, struct, sys
import numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
T = {5126: '<f4', 5123: '<u2', 5125: '<u4'}


def naosu(path):
    b = bytearray(open(path, 'rb').read()); L = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20+L]); out = {}
    def acc(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3}[a['type']]; assert 'byteStride' not in v
        return np.frombuffer(b, T[a['componentType']], a['count']*n, 28+L+v.get('byteOffset', 0)+a.get('byteOffset', 0)).reshape(-1, n)
    for m in j['meshes']:
        if not m['name'].startswith('M_Hair'): continue
        for p in m['primitives']:
            V, N, F = acc(p['attributes']['POSITION']), acc(p['attributes']['NORMAL']), acc(p['indices']).reshape(-1, 3); g = np.cross(V[F[:, 1]]-V[F[:, 0]], V[F[:, 2]]-V[F[:, 0]]); s = np.zeros(len(V))
            for k in range(3): np.add.at(s, F[:, k], (g*N[F[:, k]]).sum(1))
            N[s < 0] *= -1; out[m['name']] = (int((s < 0).sum()), float(((g*N[F].mean(1)).sum(1) > 0).mean()))
    open(path, 'wb').write(b); return out


if __name__ == '__main__':
    for n in sys.argv[1:] or ('yoko', 'yoko_kitsune'): print(n, naosu(f'{R}/art/rbx/{n}.glb'))
