"""アトラス画像（rbx/atlas/*.png）を Roblox にアップロードして、番号を rbx/atlas/ids.json に書く。
変わっていない画像（sha が同じ）はアップロードしない。
APIキーは環境のネットワークシークレット（apis.roblox.com・x-api-key）から自動で付く。ここではダミーを送る。
使い方: python3 -I tools/rbx_upload.py   （bomb-cleaners フォルダで。終わると Sprites.luau も作りなおす）
"""
import json, os, sys, time, uuid, urllib.request, urllib.error

USER_ID = '11694137373'  # 画像の持ち主（ゲームの持ち主と同じにする）
UNIVERSE = '10788644930'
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
    meta = {'assetType': 'Image', 'displayName': name, 'description': 'BOMB CLEANERS sprite atlas', 'creationContext': {'creator': {'userId': USER_ID}}}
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
    only = set(a for a in sys.argv[1:] if a != 'gen')
    n = 0
    added = []
    for g, m in MAN.items():
        for f in m['files']:
            fn = f['file']
            e = IDS.get(fn)
            if (e and e.get('sha') == f['sha'] and e.get('id')) or (only and g not in only):
                continue
            aid = upload(f'{ATL}/{fn}', 'BC_' + fn[:-4])
            IDS[fn] = {'sha': f['sha'], 'id': int(aid)}
            json.dump(IDS, open(f'{ATL}/ids.json', 'w'), ensure_ascii=False, indent=1)
            n += 1
            added.append(fn)
            print('uploaded', fn, aid, flush=True)
    print('done', n, 'uploaded')

    # ゲーム（ユニバース）に画像を「使ってよい」許可をつける。Studio を通さずに公開すると、これが無いと公開版で絵が出ない
    # 今回あげた画像を先に（確実に）、そのあと全部を。混んでいると 504 になるので、少なめに分けて何回かやり直す
    new = [IDS[k]['id'] for k in added]
    ids = sorted({e['id'] for e in IDS.values() if isinstance(e, dict) and e.get('id')})
    import time
    for chunk in [new[i:i + 10] for i in range(0, len(new), 10)] + [ids[i:i + 20] for i in range(0, len(ids), 20)]:
        body = json.dumps({'subjectType': 'Universe', 'subjectId': UNIVERSE, 'action': 'Use', 'assetIds': chunk}).encode()
        for t in range(5):
            try:
                print('permissions', req('PATCH', 'https://apis.roblox.com/asset-permissions-api/v1/assets/permissions', body, 'application/json'), flush=True)
                break
            except BaseException as e:
                print('permissions retry', t + 1, e, flush=True)
                time.sleep(5)
        else:
            if set(chunk) & set(new):
                print('!!! 新しい画像の許可がつきませんでした。公開版で絵が出ません。もう一度 rbx_upload.py を実行してください', chunk)




def gen():
    """rects.json と ids.json から rbx/src/shared/Sprites.luau を作る"""
    rects = json.load(open(f'{ATL}/rects.json'))
    ids = json.load(open(f'{ATL}/ids.json')) if os.path.exists(f'{ATL}/ids.json') else {}
    L = ['-- 自動生成（tools/rbx_upload.py）。手で直さない', '-- S[名前] = { 画像, x, y, 幅, 高さ, 基準点x(0-1), 基準点y(0-1) }', 'local M = {}', 'M.IMG = {']
    for fn, e in sorted(ids.items()):
        if isinstance(e, dict) and e.get('id'):
            L.append(f'\t["{fn[:-4]}"] = "rbxassetid://{e["id"]}",')
    L += ['}', 'M.S = {']
    for n, r in sorted(rects.items()):
        L.append(f'\t["{n}"] = {{ "{r[0]}", {r[1]}, {r[2]}, {r[3]}, {r[4]}, {r[5]}, {r[6]} }},')
    L += ['}', 'return M', '']
    open('rbx/src/shared/Sprites.luau', 'w').write('\n'.join(L))
    # ロード画面の絵（ReplicatedFirst から先に使う）
    F = ['-- 自動生成（tools/rbx_upload.py）。ロード画面の絵', 'return {']
    for fn, e in sorted(ids.items()):
        if fn.startswith('load_') and isinstance(e, dict) and e.get('id'):
            F.append(f'\t["{fn[:-4]}"] = "rbxassetid://{e["id"]}",')
    F += ['}', '']
    os.makedirs('rbx/src/first', exist_ok=True)
    open('rbx/src/first/LoadIds.luau', 'w').write('\n'.join(F))
    print('Sprites.luau', len(rects))


if __name__ == '__main__':
    if 'gen' not in sys.argv:
        main()
    gen()
