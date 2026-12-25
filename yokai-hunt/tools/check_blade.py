"""刀が自分の頭・胴を貫いていないか、書き出した全コマ（間も4分割）で測る。python tools/check_blade.py [名前の先頭…]
頭は模型の頂点（art/rbx/hero.glb）を骨に乗せて動かし、柄と刃の線からの距離を見る"""
import base64, glob, json, os, re, struct, sys
import numpy as np
from scipy.spatial.transform import Rotation as Ro, Slerp
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); D = f'{R}/rbx/src/shared/Motion/hero/'
t = open(D+'init.luau').read(); N = re.findall(r'"(\w+)"', t.split('rest')[0]); rest = np.array([[float(x) for x in v.split(',')] for v in re.findall(r'\{(-?[\d.e-]+,-?[\d.e-]+,-?[\d.e-]+)\}', t)][:len(N)]); I = {n: i for i, n in enumerate(N)}
d = open(f'{R}/art/rbx/hero.glb', 'rb').read(); l = struct.unpack('<I', d[12:16])[0]; J = json.loads(d[20:20+l]); B = d[28+l:]
def acc(i): a = J['accessors'][i]; v = J['bufferViews'][a['bufferView']]; T = {5126: '<f4', 5123: '<u2', 5121: 'u1', 5125: '<u4'}[a['componentType']]; k = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a['type']]; o = v.get('byteOffset', 0)+a.get('byteOffset', 0); return np.frombuffer(B, T, a['count']*k, o).reshape(-1, k)
H = {b: [] for b in ('Head', 'Chest')}
for n in J['nodes']:
    if 'mesh' not in n or 'Weapon' in n['name'] or 'Saya' in n['name'] or 'skin' not in n: continue
    names = [J['nodes'][j]['name'] for j in J['skins'][n['skin']]['joints']]
    for p in J['meshes'][n['mesh']]['primitives']:
        a = p['attributes']; V, W, G = acc(a['POSITION']), acc(a['WEIGHTS_0']).astype(float), acc(a['JOINTS_0']); top = G[np.arange(len(G)), W.argmax(1)]
        for b in H: H[b].append(V[top == names.index(b)])
V = np.concatenate(H['Head']); s = np.sign(np.median(V[:, 2]))      # glTF は y が上。向きを rest（前=-Z, 右=+X）へ合わせる
HEAD = np.concatenate(H['Head']); CHEST = np.concatenate(H['Chest'])
if '-v' in sys.argv: print('頭の頂点', HEAD.min(0).round(2), HEAD.max(0).round(2), '骨', rest[I['Head']])
def fit(V): return V*[-1, 1, -1]      # Blender の glTF 書き出しは前=+Z
HEAD, CHEST = fit(HEAD)[::3], fit(CHEST)[::4]
C = HEAD[HEAD[:, 1] > np.percentile(HEAD[:, 1], 12)]; mid = (C.max(0)+C.min(0))/2; rad = (C.max(0)-C.min(0))/2
bad = 0
for f in sorted(glob.glob(D+'*.luau')):
    n = os.path.basename(f)[:-5]; only = [a for a in sys.argv[1:] if a[0] != '-']
    if n == 'init' or n.endswith('_blade') or only and not any(n.startswith(o) for o in only): continue
    s = open(f).read(); m = int(re.search(r'n = (\d+)', s)[1]); a = np.frombuffer(base64.b64decode(re.search(r'data = "([^"]+)"', s)[1]), '<i2').reshape(m, -1, 7).astype(float); P, Q = a[..., :3]/4000, a[..., 3:]/32767; hit = []
    for k in range(m):
        w, h = I['Weapon'], I['Head']; L = np.linspace(-.12, .80, 60)[:, None]*[0, 1, 0]; X = Ro.from_quat(Q[k, w]).apply(L)+P[k, w]; Y = Ro.from_quat(Q[k, h]).inv().apply(X-P[k, h])+rest[h]; e = np.linalg.norm((Y-mid)/(rad+.012), axis=1); i = e.argmin()
        if e[i] < 1: hit.append((k/30, round(1-e[i], 2), round(L[i, 1], 2)))
    if hit: bad += 1; print(f'✗ {n:16} {len(hit):3}コマ {hit[0][0]:.2f}〜{hit[-1][0]:.2f}秒 最も深い {max(hit, key=lambda q: q[1])}')
print('頭を貫く動き', bad)
