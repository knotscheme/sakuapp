"""効果音（assets/sfx/*.ogg）を1本につなげて Roblox にオーディオとしてアップロードし、
各音の位置（秒）を rbx/src/shared/Config/SfxSprite.luau に書く。音の数だけアップロード枠を使わないよう1本にまとめる。
使い方: python3 -I tools/make_sfx.py → python3 -I tools/rbx_upload_audio.py
"""
import glob, json, os, subprocess, sys, time, uuid
import numpy as np
sys.path.insert(0, 'tools')
from rbx_upload import req, API, USER_ID, UNIVERSE  # noqa: E402

SR = 44100
GAP = 0.4
parts, pos, t = [], {}, 0.0
for f in sorted(glob.glob('assets/sfx/*.ogg')):
    if os.path.basename(f).startswith('sprite'):
        continue
    raw = subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', f, '-f', 's16le', '-ac', '1', '-ar', str(SR), '-'], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, '<i2')
    name = os.path.basename(f)[:-4]
    pos[name] = (round(t, 3), round(len(x) / SR, 3))
    parts += [x, np.zeros(int(GAP * SR), '<i2')]
    t += len(x) / SR + GAP
pcm = np.concatenate(parts)
out = 'assets/sfx/sprite.ogg'
subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 's16le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '6', out], input=pcm.tobytes(), check=True)
print('sprite', round(t, 1), 's', os.path.getsize(out) // 1024, 'KB')

meta = {'assetType': 'Audio', 'displayName': 'MTR_sfx_gacha', 'description': 'Mythic Tamer Raid sound effects', 'creationContext': {'creator': {'userId': USER_ID}}}
b = uuid.uuid4().hex
body = (f'--{b}\r\nContent-Disposition: form-data; name="request"\r\nContent-Type: application/json\r\n\r\n{json.dumps(meta)}\r\n'
        f'--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="sfx.ogg"\r\nContent-Type: audio/ogg\r\n\r\n').encode() + open(out, 'rb').read() + f'\r\n--{b}--\r\n'.encode()
op = req('POST', API + 'assets', body, f'multipart/form-data; boundary={b}')
opid = op.get('operationId') or op.get('path', '').split('/')[-1]
for _ in range(120):
    if op.get('done'):
        break
    time.sleep(2)
    op = req('GET', API + 'operations/' + opid)
aid = int(op['response']['assetId'])
print('audio', aid)
print('permissions', req('PATCH', 'https://apis.roblox.com/asset-permissions-api/v1/assets/permissions',
                         json.dumps({'subjectType': 'Universe', 'subjectId': UNIVERSE, 'action': 'Use', 'assetIds': [aid]}).encode(), 'application/json'))
lines = ['-- 自動生成（tools/rbx_upload_audio.py）。効果音を1本につなげたオーディオと、各音の { 開始秒, 長さ }', 'return {', f'\tid = {aid},', '\tat = {']
for k, (a, l) in pos.items():
    lines.append(f'\t\t{k} = {{ {a}, {l} }},')
lines += ['\t},', '}', '']
open('rbx/src/shared/Config/SfxSprite.luau', 'w').write('\n'.join(lines))
print('ok')
