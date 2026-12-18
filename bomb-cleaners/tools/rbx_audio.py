"""assets/audio/*.ogg を Roblox に音声としてアップロードし、rbx/src/shared/Sounds.luau を作る。
変わっていない音（sha が同じ）はアップロードしない。番号は assets/audio/ids.json。
使い方: python3 -I tools/rbx_audio.py   （bomb-cleaners フォルダで）
"""
# Roblox の素材（クリエイターストアの公開音声）を使う音。自分で上げた音より優先
ROBLOX_AUDIO = {
    'sfx_down': 79348298352567,  # Roblox 公式「Official OOF Sound Effect」（やられた時）
    'sfx_tap': 15675059323,  # Roblox 公式「Roblox_UI_Bright_Click」（ボタン）
    'sfx_item': 17208319162,  # Roblox 公式「Roblox GUI - Pickup」（アイテム）
    'sfx_coin': 127645268874265,  # Roblox 公式「CoinTransfer_01」（コイン）
    'sfx_win': 1836473422,  # APM「Victory Fanfare Sting」（勝ち）
    'bgm_home': 1847692770,  # APM「Edm Party Time」（ホーム）
    'bgm_battle': 1841067508,  # APM「Starburst」（対戦）
    'bgm_story': 107651138576223,  # APM「Night Fight 1」（ストーリー）
}
import hashlib, json, os, sys, time, uuid, urllib.request, urllib.error

USER_ID = '11694137373'
UNIVERSE = '10788644930'
DIR = 'assets/audio'
API = 'https://apis.roblox.com/assets/v1/'
IDP = f'{DIR}/ids.json'
IDS = json.load(open(IDP)) if os.path.exists(IDP) else {}


def req(method, url, body=None, ctype=None):
    r = urllib.request.Request(url, data=body, method=method, headers={'x-api-key': 'set-by-proxy', **({'Content-Type': ctype} if ctype else {})})
    try:
        with urllib.request.urlopen(r, timeout=120) as f:
            return json.loads(f.read() or b'{}')
    except urllib.error.HTTPError as e:
        raise SystemExit(f'{method} {url} → {e.code} {e.read()[:600]!r}')


def upload(path, name):
    meta = {'assetType': 'Audio', 'displayName': name, 'description': 'BOMB CLEANERS sound (original chiptune)', 'creationContext': {'creator': {'userId': USER_ID}}}
    b = uuid.uuid4().hex
    body = (f'--{b}\r\nContent-Disposition: form-data; name="request"\r\nContent-Type: application/json\r\n\r\n{json.dumps(meta)}\r\n'
            f'--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{name}.ogg"\r\nContent-Type: audio/ogg\r\n\r\n').encode() + open(path, 'rb').read() + f'\r\n--{b}--\r\n'.encode()
    op = req('POST', API + 'assets', body, f'multipart/form-data; boundary={b}')
    opid = op.get('operationId') or op.get('path', '').split('/')[-1]
    for _ in range(120):
        if op.get('done'):
            if 'response' not in op:
                raise SystemExit(f'{name}: {op}')
            return op['response']['assetId']
        time.sleep(2)
        op = req('GET', API + 'operations/' + opid)
    raise SystemExit(f'{name}: 時間切れ（operation {opid}）')


def main():
    only = set(sys.argv[1:])
    new = []
    for fn in sorted(os.listdir(DIR)):
        if not fn.endswith('.ogg') or (only and fn[:-4] not in only):
            continue
        sha = hashlib.sha1(open(f'{DIR}/{fn}', 'rb').read()).hexdigest()
        e = IDS.get(fn)
        if e and e.get('sha') == sha and e.get('id'):
            continue
        aid = upload(f'{DIR}/{fn}', 'BC_' + fn[:-4])
        IDS[fn] = {'sha': sha, 'id': int(aid)}
        json.dump(IDS, open(IDP, 'w'), indent=1)
        new.append(int(aid))
        print('uploaded', fn, aid, flush=True)
    ids = sorted({e['id'] for e in IDS.values()})
    for chunk in [ids[i:i + 20] for i in range(0, len(ids), 20)]:
        body = json.dumps({'subjectType': 'Universe', 'subjectId': UNIVERSE, 'action': 'Use', 'assetIds': chunk}).encode()
        for t in range(5):
            try:
                print('permissions', req('PATCH', 'https://apis.roblox.com/asset-permissions-api/v1/assets/permissions', body, 'application/json'), flush=True)
                break
            except BaseException as ex:
                print('retry', ex, flush=True)
                time.sleep(5)
    L = ['-- 自動生成（tools/rbx_audio.py）。手で直さない', 'return {']
    names = {fn[:-4]: e['id'] for fn, e in IDS.items()}
    names.update(ROBLOX_AUDIO)
    for nm, aid in sorted(names.items()):
        L.append(f'\t["{nm}"] = "rbxassetid://{aid}",')
    L += ['}', '']
    open('rbx/src/shared/Sounds.luau', 'w').write('\n'.join(L))
    print('Sounds.luau', len(IDS))


if __name__ == '__main__':
    main()
