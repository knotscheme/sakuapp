"""検査用：glb の骨の木を tests/bones_<名前>.json に書く（Roblox が読み込んだ時の Bone と同じ親子・相対位置）"""
import json, struct, os
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
for n in ('hero', 'nue', 'ungaikyo', 'nadakichi', 'namie', 'kyubi', 'shogatsu', 'uragoromo', 'guren', 'oniude', 'kitsune', 'oni', 'katashiro', 'gaki', 'karakasa', 'kamaitachi', 'tomori', 'rokurota', 'hatsu', 'datara', 'mokugyo', 'karasu', 'tengu', 'kappa', 'gama', 'dorotabo', 'ushioni', 'enkei', 'ryonen', 'otaki', 'sayo', 'ibuki', 'tsuzuri', 'chiyo', 'kotaro', 'gensai', 'zenimaru', 'sumi', 'shiro', 'mamedanuki', 'nekomata', 'okinu', 'itono', 'tanmonoya', 'shino', 'banto', 'musume', 'chochin', 'shamisen', 'oboro', 'honeonna', 'momen', 'ningyo', 'tsuchigumo', 'jorogumo', 'shishi', 'airobo', 'kaihatsu', 'nunobito', 'teshoji', 'yanushi', 'gashadokuro', 'umibozu', 'isonade', 'funayurei', 'bakegani', 'akaname', 'bakedanuki', 'kama'):
    d = open(f'{R}/art/rbx/{n}.glb', 'rb').read(); g = json.loads(d[20:20+struct.unpack('<I', d[12:16])[0]]); N = g['nodes']; J = set(g['skins'][0]['joints'])
    def t(i): q = N[i]; return dict(name=q['name'], p=q.get('translation', [0, 0, 0]), q=q.get('rotation', [0, 0, 0, 1]), c=[t(c) for c in q.get('children', []) if c in J])
    ch = {c for i in J for c in N[i].get('children', [])}; json.dump([t(i) for i in J if i not in ch], open(f'{R}/rbx/tests/bones_{n}.json', 'w'))
