"""glb から、部品ごとの 点（x, y奥, z高さ）・UV・面 を読む"""
import json, struct, numpy as np
def parts(p):
    d = open(p, 'rb').read(); n = struct.unpack('<I', d[12:16])[0]; g = json.loads(d[20:20+n]); b = d[28+n:]
    def acc(i):
        a = g['accessors'][i]; v = g['bufferViews'][a['bufferView']]; t = {5126: '<f4', 5125: '<u4', 5123: '<u2'}[a['componentType']]; c = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3}[a['type']]
        return np.frombuffer(b, t, a['count']*c, v.get('byteOffset', 0)+a.get('byteOffset', 0)).reshape(-1, c)
    out = []
    for q in g['nodes']:
        if 'mesh' in q:
            for r in g['meshes'][q['mesh']]['primitives']: V = acc(r['attributes']['POSITION']); out.append((q['name'], np.stack([V[:, 0], -V[:, 2], V[:, 1]], 1).astype(float), acc(r['attributes']['TEXCOORD_0']).astype(float), acc(r['indices']).reshape(-1, 3).astype(np.int32)))
    return out
