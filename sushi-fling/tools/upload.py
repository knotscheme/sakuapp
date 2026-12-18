"""assets/out/*.png を Roblox にアップロードして rbx/src/shared/Img.luau を作る（変わっていない絵はあげない）
使い方: python3 -I tools/upload.py （sushi-fling フォルダで）"""
import glob, hashlib, json, os, time, uuid, urllib.request, urllib.error

USER_ID = '11694137373'
UNIVERSE = '10789299505'
API = 'https://apis.roblox.com/assets/v1/'
IDF = 'assets/ids.json'
IDS = json.load(open(IDF)) if os.path.exists(IDF) else {}


def req(method, url, body=None, ctype=None):
    r = urllib.request.Request(url, data=body, method=method, headers={'x-api-key': 'set-by-proxy', **({'Content-Type': ctype} if ctype else {})})
    try:
        with urllib.request.urlopen(r, timeout=120) as f:
            return json.loads(f.read() or b'{}')
    except urllib.error.HTTPError as e:
        raise RuntimeError(f'{method} {url} -> {e.code} {e.read()[:300]!r}')


def upload(path, name):
    meta = {'assetType': 'Image', 'displayName': name, 'description': 'Sushi Fling image', 'creationContext': {'creator': {'userId': USER_ID}}}
    b = uuid.uuid4().hex
    body = (f'--{b}\r\nContent-Disposition: form-data; name="request"\r\nContent-Type: application/json\r\n\r\n{json.dumps(meta)}\r\n'
            f'--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{name}.png"\r\nContent-Type: image/png\r\n\r\n').encode() + open(path, 'rb').read() + f'\r\n--{b}--\r\n'.encode()
    op = req('POST', API + 'assets', body, f'multipart/form-data; boundary={b}')
    opid = op.get('operationId') or op.get('path', '').split('/')[-1]
    for _ in range(90):
        if op.get('done'):
            return int(op['response']['assetId'])
        time.sleep(2)
        op = req('GET', API + 'operations/' + opid)
    raise RuntimeError(f'{name}: timeout')


new = []
for p in sorted(glob.glob('assets/out/*.png')):
    n = os.path.basename(p)[:-4]
    sha = hashlib.sha1(open(p, 'rb').read()).hexdigest()
    e = IDS.get(n)
    if e and e.get('sha') == sha:
        continue
    for t in range(4):
        try:
            aid = upload(p, 'SF_' + n)
            break
        except RuntimeError as ex:
            print('retry', n, ex, flush=True)
            time.sleep(5 * (t + 1))
    else:
        print('!!! failed', n)
        continue
    IDS[n] = {'sha': sha, 'id': aid}
    json.dump(IDS, open(IDF, 'w'), indent=1)
    new.append(aid)
    print('uploaded', n, aid, flush=True)

ids = sorted(e['id'] for e in IDS.values())
for chunk in [ids[i:i + 20] for i in range(0, len(ids), 20)]:
    body = json.dumps({'subjectType': 'Universe', 'subjectId': UNIVERSE, 'action': 'Use', 'assetIds': chunk}).encode()
    for t in range(5):
        try:
            print('permissions', req('PATCH', 'https://apis.roblox.com/asset-permissions-api/v1/assets/permissions', body, 'application/json'), flush=True)
            break
        except RuntimeError as ex:
            print('perm retry', ex, flush=True)
            time.sleep(5)
    else:
        print('!!! permissions failed', chunk)

lines = ['--!strict', '-- 自動で作るファイル（tools/upload.py）。絵の名前 → 画像の番号', 'return {']
for n in sorted(IDS):
    lines.append(f'\t{n} = "rbxassetid://{IDS[n]["id"]}",')
lines.append('} :: { [string]: string }')
open('rbx/src/shared/Img.luau', 'w').write('\n'.join(lines) + '\n')
print('done', len(new))
