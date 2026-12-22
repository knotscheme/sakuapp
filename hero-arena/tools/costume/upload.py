"""GLB を Roblox に Model としてアップロードし、アセットIDを表示する。
使い方: python3 -I tools/costume/upload.py フォルダ キャラ ..."""
import json, sys, time, uuid, urllib.request, urllib.error

USER_ID = '11694137373'
API = 'https://apis.roblox.com/assets/v1/'


def req(method, url, body=None, ctype=None):
    r = urllib.request.Request(url, data=body, method=method, headers={'x-api-key': 'set-by-proxy', **({'Content-Type': ctype} if ctype else {})})
    try:
        with urllib.request.urlopen(r, timeout=180) as f:
            return json.loads(f.read() or b'{}')
    except urllib.error.HTTPError as e:
        raise RuntimeError(f'{method} {url} -> {e.code} {e.read()[:400]!r}')


def upload(path, name):
    meta = {'assetType': 'Model', 'displayName': name, 'description': 'Mutant Brawl costume', 'creationContext': {'creator': {'userId': USER_ID}}}
    b = uuid.uuid4().hex
    body = (f'--{b}\r\nContent-Disposition: form-data; name="request"\r\nContent-Type: application/json\r\n\r\n{json.dumps(meta)}\r\n'
            f'--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{name}.glb"\r\nContent-Type: model/gltf-binary\r\n\r\n').encode() + open(path, 'rb').read() + f'\r\n--{b}--\r\n'.encode()
    op = req('POST', API + 'assets', body, f'multipart/form-data; boundary={b}')
    print(n, op, flush=True)
    opid = op.get('operationId') or op.get('path', '').split('/')[-1]
    for _ in range(290):
        if op.get('done'):
            if 'response' not in op:
                raise RuntimeError(f'{name}: {op}')
            return int(op['response']['assetId'])
        time.sleep(3)
        op = req('GET', API + 'operations/' + opid)
    raise RuntimeError(f'{name}: timeout')


out = {}
for n in sys.argv[2:]:
    out[n] = upload(f'{sys.argv[1]}/{n}.glb', 'MB_' + n)
    print(n, out[n], flush=True)
print(json.dumps(out))
