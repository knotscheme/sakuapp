"""assets/audio/*.ogg を Roblox に音声としてアップロードし、rbx/src/shared/Snd.luau を作る。
変わっていない音（sha が同じ）はアップロードしない。番号は assets/audio/ids.json。
使い方: python3 -I tools/rbx_audio.py   （leather-factory フォルダで）
"""
# Roblox の素材（クリエイターストアの公開音声）を使う音。自分で上げた音より優先
ROBLOX_AUDIO = {
    # 寿司を飛ばして届けろ！で 作った 音（同じ アカウント）を 使い回す ぶん
    'sfx_burst': 124490457120541, 'sfx_count': 103018333235016, 'sfx_glow': 96854558764609, 'sfx_gold': 97887414309379,
    'sfx_hanabi': 84686207471625, 'sfx_merge': 101420986292379, 'sfx_open': 118770963986425, 'sfx_perfect': 126939630799732,
    'sfx_riser': 73315627494670, 'sfx_throw': 125576198745323, 'sfx_tierup': 71256245132077,
    'sfx_tap': 15675059323,  # Roblox 公式「Roblox_UI_Bright_Click」（ボタン）
    'sfx_coin': 127645268874265,  # Roblox 公式「CoinTransfer_01」（コイン）
}
import hashlib, json, os, sys, time, uuid, urllib.request, urllib.error

USER_ID = '11694137373'
UNIVERSE = '10791053406'
DIR = 'assets/audio'
API = 'https://apis.roblox.com/assets/v1/'
IDP = f'{DIR}/ids.json'
# BGM は Roblox の Creator Store（APM 公式ライセンス曲）を使う。自作 ogg より優先
BGM_STORE = {
    'bgm_main': 9047876673,    # Happy Adventure
    'bgm_fluff': 1847773889,   # Cheerful Electro A
    'bgm_rare': 1839930857,    # Sparkle Breeze (b)
    'bgm_gold': 9038367768,    # Funky Disco Beats
    'bgm_mutant': 1845419243,  # Escape The Maze
    'bgm_boss': 1846875833,    # The Shootout (a)
}
IDS = json.load(open(IDP)) if os.path.exists(IDP) else {}


def req(method, url, body=None, ctype=None):
    r = urllib.request.Request(url, data=body, method=method, headers={'x-api-key': 'set-by-proxy', **({'Content-Type': ctype} if ctype else {})})
    try:
        with urllib.request.urlopen(r, timeout=120) as f:
            return json.loads(f.read() or b'{}')
    except urllib.error.HTTPError as e:
        raise SystemExit(f'{method} {url} → {e.code} {e.read()[:600]!r}')


def upload(path, name):
    meta = {'assetType': 'Audio', 'displayName': name, 'description': 'Mofu Leather Tycoon sound (original)', 'creationContext': {'creator': {'userId': USER_ID}}}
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
        aid = upload(f'{DIR}/{fn}', 'LF_' + fn[:-4])
        IDS[fn] = {'sha': sha, 'id': int(aid)}
        json.dump(IDS, open(IDP, 'w'), indent=1)
        new.append(int(aid))
        print('uploaded', fn, aid, flush=True)
    ids = sorted({e['id'] for e in IDS.values()} | {v for k, v in ROBLOX_AUDIO.items() if k not in ('sfx_tap', 'sfx_coin')})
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
    names = dict(ROBLOX_AUDIO)
    names.update({fn[:-4]: e['id'] for fn, e in IDS.items()})
    names.update(BGM_STORE)
    for nm, aid in sorted(names.items()):
        L.append(f'\t["{nm}"] = "rbxassetid://{aid}",')
    L += ['}', '']
    open('rbx/src/shared/Snd.luau', 'w').write('\n'.join(L))
    print('Sounds.luau', len(IDS))


if __name__ == '__main__':
    main()
