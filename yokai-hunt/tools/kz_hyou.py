"""飾りの置き方の表 → rbx/src/shared/Kz.luau。着け方は tools/kz_kiru.py の KIRU（決まり）、大きさは art/rbx/kz_*.glb から測る。
Blender の (x, y, z) → Roblox の (-x, z, y)。頭の骨からの位置（m）と、部品の大きさ（m）。python tools/kz_hyou.py"""
import json, math, os, struct
import numpy as np
import re
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); t = open(R+'/tools/kz_kiru.py').read(); g = {}
exec('from collections import OrderedDict\n'+re.search(r'^KIRU = \{.*?\n?.*?\)\}', t, re.S | re.M).group(0)+'\n'+re.search(r'^KAKUSU = .*$', t, re.M).group(0), g); HEAD = np.array([0, .026, 1.451])
def rot(a, k): c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); return np.array({'x': [[1, 0, 0], [0, c, -s], [0, s, c]], 'y': [[c, 0, s], [0, 1, 0], [-s, 0, c]], 'z': [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[k])
C = np.array([[-1, 0, 0], [0, 0, 1], [0, 1, 0]]); o = []
for n, (p, r, k) in g['KIRU'].items():
    q = []
    for x in ('', '_nuno') if n == 'ichimegasa' else ('',):
        b = open(f'{R}/art/rbx/kz_{n}{x}.glb', 'rb').read(); j = json.loads(b[20:20+struct.unpack('<I', b[12:16])[0]]); a = [j['accessors'][z['attributes']['POSITION']] for m in j['meshes'] for z in m['primitives']]; assert all(set(z) & {'translation', 'rotation', 'scale', 'matrix'} == set() for z in j['nodes']), n
        lo, hi = np.min([z['min'] for z in a], 0), np.max([z['max'] for z in a], 0); c = (lo+hi)/2; c = np.array([c[0], -c[2], c[1]]); M_ = rot(r[0], 'z')@rot(r[1], 'x')@rot(r[2], 'y'); P = C@(np.array(p)+M_@(k*c)-HEAD); Q = C@M_@C.T; s = k*(hi-lo)
        q.append(f'{{ m = "kz_{n}{x}", s = {{ {", ".join(f"{v:.4f}" for v in s)} }}, c = {{ {", ".join(f"{v:.4f}" for v in [*P, *Q.ravel()])} }}, r = {{ {", ".join(f"{v:.4f}" for v in [*(hi-lo), *(C@c)])} }} }}')
    o.append(f'\t{n} = {{ {", ".join(q)}'+(', hide = { '+', '.join(f'"M_{h}"' for h in g['KAKUSU'][n])+' }' if n in g['KAKUSU'] else '')+' },')
open(os.environ.get('OUT', R+'/rbx/src/shared/Kz.luau'), 'w').write('--!strict\n-- tools/kz_hyou.py が書く。おようの飾り：m 模型、s 大きさ（m）、c 頭の骨から見た姿勢（位置 m と回り）、hide しまう髪、r 店に置く時の大きさと、模型の元の点から見た真ん中\nreturn {\n'+'\n'.join(o)+'\n} :: { [string]: any }\n'); print('\n'.join(o)[:900])
