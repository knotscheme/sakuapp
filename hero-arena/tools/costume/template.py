"""取りこんだ モデルの ID → src/shared/Costumes.model.json（コスチュームの ひながた）
使い方: python3 template.py 書き出しフォルダ ids.json [出力の 名前]   （ids.json = {"beast": 123, …}。花は FxMeshes）"""
import json, os, sys, time, urllib.request
d, ids = sys.argv[1], json.load(open(sys.argv[2])); U, P = '10791368739', '96417185238415'; API = 'https://apis.roblox.com/cloud/v2/'
def req(m, u, b=None):
    with urllib.request.urlopen(urllib.request.Request(API + u, data=b, method=m, headers={'x-api-key': 'set-by-proxy', 'Content-Type': 'application/json'}), timeout=120) as f: return json.loads(f.read())
src = 'local o={} for n,id in {%s} do for _,p in game:GetService("InsertService"):LoadAsset(id):GetDescendants() do if p:IsA("MeshPart") then table.insert(o,{n,p.Name,p.MeshId,p.TextureID,p.Size.X,p.Size.Y,p.Size.Z}) end end end return game:GetService("HttpService"):JSONEncode(o)' % ','.join(f'{k}={v}' for k, v in ids.items())
t = req('POST', f'universes/{U}/places/{P}/luau-execution-session-tasks', json.dumps({'script': src, 'timeout': '120s'}).encode()); path = t['path']
while t.get('state') not in ('COMPLETE', 'FAILED', 'CANCELLED'): time.sleep(2); t = req('GET', path + '?view=BASIC')
if t['state'] != 'COMPLETE': sys.exit(str(t.get('error')))
got = {(n, p): r for n, p, *r in json.loads(t['output']['results'][0])}; kids = []
TJ = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'tex_ids.json'); dark = json.load(open(TJ)) if os.path.exists(TJ) and (len(sys.argv) < 4 or sys.argv[3] in ('Costumes', 'GearSets')) else {}  # darken.py の こい 絵
hexc = lambda h: [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
for n in ids:
    info = json.load(open(f'{d}/{n}.json')); ch = []
    for p in info['pieces']:
        mesh, tex, *sz = got[(n, p['name'])]; assert all(abs(a - b) < .02 for a, b in zip(sz, p['size'])), (n, p, sz); assert p['neon'] or tex, (n, p)
        col = (('4a9dff' if p['part'].startswith('Left') else 'ff5a5a' if p['part'].startswith('Right') else info['neon']) if n in ('magnet', 'g_magnet') else 'ffc21f' if n == 'kyubi' and p['part'] == 'Head' else info['neon']) if p['neon'] else 'ffffff'
        pr = {'MeshId': mesh, 'InitialSize': sz, 'Size': sz, 'Color': hexc(col), 'Material': 'Neon' if p['neon'] else 'SmoothPlastic', 'Anchored': False, 'CanCollide': False, 'CanQuery': False, 'CanTouch': False, 'Massless': True, 'CastShadow': not p['neon'], 'CollisionFidelity': 'Box'}
        if not p['neon']: pr['TextureID'] = f'rbxassetid://{dark[n]}' if n in dark else tex; pr['Reflectance'] = {'slime': .06, 'ice': .08, 'magnet': .08}.get(n.replace('g_', '').replace('2', ''), 0)
        if n == 'goofx' or (n == 'g_slime' and any(q in p['part'] for q in ('Arm', 'Hand'))): pr.pop('TextureID', 0); pr.update(Color=hexc('3c9e42'), Reflectance=.06)   # のびる うでと おなじ 色
        at = {'Part': {'String': p['part']}, 'Off': {'Vector3': p['off']}}
        if p.get('hinge'): at.update(Hinge={'Vector3': p['hinge']}, Up={'String': p['up']})   # ペット：まわる 中心と 親
        if p['part'].endswith('Wing'):   # むねに つけて、つけねを 中心に はばたく
            s_ = 1 if p['part'].startswith('Right') else -1; hx, hy, hz = {'wind': (.28, .35, .6), 'g_wind': (.36, .4, .74), 'astral': (.42, .7, .5), 'papillon': (.1, .45, .36), 'bee': (.1, .5, .36), 'g_bee': (.3, .5, .72), 'glass': (.12, .28, .36), 'g_glass': (.3, .25, .72), 'g_papillon': (.3, .4, .72)}[n.replace('2', '')]
            at.update(Part={'String': 'UpperTorso'}, Hinge={'Vector3': [s_ * hx, hy, hz]})
        ch.append({'Name': p['name'], 'ClassName': 'MeshPart', 'Properties': pr, 'attributes': at})
    kids.append({'Name': n, 'ClassName': 'Folder', 'Children': ch}); print(n, len(ch))
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), f'../../src/shared/{sys.argv[3] if len(sys.argv) > 3 else "Costumes"}.model.json'); json.dump({'ClassName': 'Folder', 'Children': kids}, open(out, 'w'), indent=1)
