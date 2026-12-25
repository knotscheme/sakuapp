"""切りわけた 布（cloth.py）の ID → モデルの 入れもの。使い方: python3 cloth_merge.py フォルダ ids.json"""
import json, os, sys, time, urllib.request
d, ids = sys.argv[1], json.load(open(sys.argv[2])); R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../src/shared/'); API = 'https://apis.roblox.com/cloud/v2/'
def req(m, u, b=None):
    with urllib.request.urlopen(urllib.request.Request(API + u, data=b, method=m, headers={'x-api-key': 'set-by-proxy', 'Content-Type': 'application/json'}), timeout=120) as f: return json.loads(f.read())
src = 'local o={} for n,id in {%s} do for _,p in game:GetService("InsertService"):LoadAsset(id):GetDescendants() do if p:IsA("MeshPart") then table.insert(o,{n,p.Name,p.MeshId,p.Size.X,p.Size.Y,p.Size.Z}) end end end return game:GetService("HttpService"):JSONEncode(o)' % ','.join(f'{k}={v}' for k, v in ids.items())
t = req('POST', 'universes/10791368739/places/96417185238415/luau-execution-session-tasks', json.dumps({'script': src, 'timeout': '120s'}).encode()); path = t['path']
while t.get('state') not in ('COMPLETE', 'FAILED', 'CANCELLED'): time.sleep(2); t = req('GET', path + '?view=BASIC')
if t['state'] != 'COMPLETE': sys.exit(str(t.get('error')))
got = {(n, p): r for n, p, *r in json.loads(t['output']['results'][0])}; left = set(ids)
for f in ('Costumes', 'GearSets', 'EvoSets', 'PassSets'):
    D = json.load(open(R + f + '.model.json')); hit = False
    for c in D['Children']:
        n = c['Name']
        if n not in ids: continue
        hit = True; left.discard(n); old = {k['Name']: k for k in c['Children']}; c['Children'] = [k for k in c['Children'] if not k['Name'].startswith('Cloth_')]
        for p in json.load(open(f'{d}/{n}.cloth')):
            mesh, *sz = got[n, p['name']]; assert all(abs(a - b) < .02 for a, b in zip(sz, p['size'])), (n, p, sz)
            if 'cloth' in p:
                k = json.loads(json.dumps(old[p['part']])); k['Name'] = p['name']; k['attributes'].update(Hinge={'Vector3': p['hinge']}, Tip={'Vector3': p['tip']}, Cloth={'String': p['cloth']}, Seg={'Float64': p['seg']}); c['Children'].append(k)
            else: k = next(k for k in c['Children'] if k['Name'] == p['name'])
            k['Properties'].update(MeshId=mesh, InitialSize=sz, Size=sz); k['attributes']['Off'] = {'Vector3': p['off']}
        print(n, len(c['Children']))
    if hit: json.dump(D, open(R + f + '.model.json', 'w'), indent=1)
assert not left, left
