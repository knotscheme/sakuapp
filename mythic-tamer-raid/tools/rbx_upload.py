"""アトラス画像（rbx/atlas/*.png）を Roblox にアップロードして、番号を rbx/atlas/ids.json に書く。
変わっていない画像（sha が同じ）はアップロードしない。
APIキーは環境のネットワークシークレット（apis.roblox.com・x-api-key）から自動で付く。ここではダミーを送る。
使い方: python3 -I tools/rbx_upload.py   （mythic-tamer-raid フォルダで。終わったら tools/rbx_pack.py をもう一度）
"""
import json, os, sys, time, uuid, urllib.request, urllib.error

USER_ID = '11694137373'  # 画像の持ち主（ゲームの持ち主と同じにする）
UNIVERSE = '10780729563'
ATL = 'rbx/atlas'
API = 'https://apis.roblox.com/assets/v1/'
MAN = json.load(open(f'{ATL}/manifest.json'))
IDS = json.load(open(f'{ATL}/ids.json')) if os.path.exists(f'{ATL}/ids.json') else {}


def req(method, url, body=None, ctype=None):
    r = urllib.request.Request(url, data=body, method=method, headers={'x-api-key': 'set-by-proxy', **({'Content-Type': ctype} if ctype else {})})
    try:
        with urllib.request.urlopen(r, timeout=120) as f:
            return json.loads(f.read() or b'{}')
    except urllib.error.HTTPError as e:
        raise SystemExit(f'{method} {url} → {e.code} {e.read()[:400]!r}')


def upload(path, name):
    meta = {'assetType': 'Image', 'displayName': name, 'description': 'Mythic Tamer Raid sprite atlas', 'creationContext': {'creator': {'userId': USER_ID}}}
    b = uuid.uuid4().hex
    body = (f'--{b}\r\nContent-Disposition: form-data; name="request"\r\nContent-Type: application/json\r\n\r\n{json.dumps(meta)}\r\n'
            f'--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{name}.png"\r\nContent-Type: image/png\r\n\r\n').encode() + open(path, 'rb').read() + f'\r\n--{b}--\r\n'.encode()
    op = req('POST', API + 'assets', body, f'multipart/form-data; boundary={b}')
    opid = op.get('operationId') or op.get('path', '').split('/')[-1]
    for _ in range(90):
        if op.get('done'):
            return op['response']['assetId']
        time.sleep(2)
        op = req('GET', API + 'operations/' + opid)
    raise SystemExit(f'{name}: 時間切れ（operation {opid}）')


def main():
    only = set(sys.argv[1:])
    n = 0
    for g, m in MAN.items():
        for f in m['files']:
            fn = f['file']
            e = IDS.get(fn)
            if (e and e.get('sha') == f['sha'] and e.get('id')) or (only and g not in only):
                continue
            aid = upload(f'{ATL}/{fn}', 'MTR_' + fn[:-4])
            IDS[fn] = {'sha': f['sha'], 'id': int(aid)}
            json.dump(IDS, open(f'{ATL}/ids.json', 'w'), ensure_ascii=False, indent=1)
            n += 1
            print('uploaded', fn, aid, flush=True)
    print('done', n, 'uploaded')

    # ゲーム（ユニバース）にすべての画像を「使ってよい」許可をつける。Studio を通さずに公開すると、これが無いと公開版で絵が出ない
    ids = sorted({e['id'] for e in IDS.values() if isinstance(e, dict) and e.get('id')})
    for i in range(0, len(ids), 50):
        body = json.dumps({'subjectType': 'Universe', 'subjectId': UNIVERSE, 'action': 'Use', 'assetIds': ids[i:i + 50]}).encode()
        print('permissions', req('PATCH', 'https://apis.roblox.com/asset-permissions-api/v1/assets/permissions', body, 'application/json'))


if __name__ == '__main__':
    main()
