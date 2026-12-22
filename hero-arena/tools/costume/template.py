"""取りこんだ モデルの ID → src/shared/Costumes.model.json（コスチュームの ひながた）
使い方: python3 template.py 書き出しフォルダ ids.json   （ids.json = {"beast": 123, …}）"""
import json, os, sys, time, urllib.request
d, ids = sys.argv[1], json.load(open(sys.argv[2])); U, P = '10791368739', '96417185238415'; API = 'https://apis.roblox.com/cloud/v2/'
def req(m, u, b=None):
    with urllib.request.urlopen(urllib.request.Request(API + u, data=b, method=m, headers={'x-api-key': 'set-by-proxy', 'Content-Type': 'application/json'}), timeout=120) as f: return json.loads(f.read())
src = 'local o={} for n,id in {%s} do for _,p in game:GetService("InsertService"):LoadAsset(id):GetDescendants() do if p:IsA("MeshPart") then table.insert(o,{n,p.Name,p.MeshId,p.TextureID,p.Size.X,p.Size.Y,p.Size.Z}) end end end return game:GetService("HttpService"):JSONEncode(o)' % ','.join(f'{k}={v}' for k, v in ids.items())
t = req('POST', f'universes/{U}/places/{P}/luau-execution-session-tasks', json.dumps({'script': src, 'timeout': '120s'}).encode()); path = t['path']
while t.get('state') not in ('COMPLETE', 'FAILED', 'CANCELLED'): time.sleep(2); t = req('GET', path + '?view=BASIC')
if t['state'] != 'COMPLETE': sys.exit(str(t.get('error')))
got = {(n, p): r for n, p, *r in json.loads(t['output']['results'][0])}; kids = []
hexc = lambda h: [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
for n in ids:
    info = json.load(open(f'{d}/{n}.json')); ch = []
    for p in info['pieces']:
        mesh, tex, *sz = got[(n, p['name'])]; assert all(abs(a - b) < .02 for a, b in zip(sz, p['size'])), (n, p, sz); assert p['neon'] or tex, (n, p)
        col = (('4a9dff' if p['part'].startswith('Left') else 'ff5a5a' if p['part'].startswith('Right') else info['neon']) if n == 'magnet' else info['neon']) if p['neon'] else 'ffffff'
        pr = {'MeshId': mesh, 'InitialSize': sz, 'Size': sz, 'Color': hexc(col), 'Material': 'Neon' if p['neon'] else 'SmoothPlastic', 'Anchored': False, 'CanCollide': False, 'CanQuery': False, 'CanTouch': False, 'Massless': True, 'CastShadow': not p['neon'], 'CollisionFidelity': 'Box'}
        if not p['neon']: pr['TextureID'] = tex; pr['Reflectance'] = {'slime': .06, 'ice': .08, 'magnet': .08}.get(n, 0)
        ch.append({'Name': p['name'], 'ClassName': 'MeshPart', 'Properties': pr, 'attributes': {'Part': {'String': p['part']}, 'Off': {'Vector3': p['off']}}})
    kids.append({'Name': n, 'ClassName': 'Folder', 'Children': ch}); print(n, len(ch))
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../src/shared/Costumes.model.json'); json.dump({'ClassName': 'Folder', 'Children': kids}, open(out, 'w'), indent=1)
