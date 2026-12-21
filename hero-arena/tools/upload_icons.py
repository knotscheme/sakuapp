"""art/ の 指定した png を Roblox に Image として アップロードし、ID を 表示する
使い方: python3 -I tools/upload_icons.py gun_twin gun_bubble ... （pastel-pop フォルダで）"""
import json, sys, time, uuid, urllib.request, urllib.error

USER_ID = '11694137373'
API = 'https://apis.roblox.com/assets/v1/'


def req(method, url, body=None, ctype=None):
    r = urllib.request.Request(url, data=body, method=method, headers={'x-api-key': 'set-by-proxy', **({'Content-Type': ctype} if ctype else {})})
    try:
        with urllib.request.urlopen(r, timeout=120) as f:
            return json.loads(f.read() or b'{}')
    except urllib.error.HTTPError as e:
        raise RuntimeError(f'{method} {url} -> {e.code} {e.read()[:300]!r}')


def upload(path, name, typ):
    meta = {'assetType': typ, 'displayName': name, 'description': 'Mutant Brawl UI', 'creationContext': {'creator': {'userId': USER_ID}}}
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


import os
typ = os.environ.get('ASSET_TYPE', 'Decal')
out = {}
for n in sys.argv[1:]:
    out[n] = upload(f'art/{n}.png', 'MB_' + n, typ)
    print(n, out[n], flush=True)
print(json.dumps(out))
