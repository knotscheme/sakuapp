"""ゲームの ライトは 明るく、焼いた 絵の 2ばい くらいに 見える。その ぶん こく した 絵を 作って アップし、ひながたの 絵を さしかえる。
使い方: python3 darken.py 書き出しフォルダ キャラ…  → tools/costume/tex_ids.json（template.py が つかう）"""
import json, os, re, sys, time, uuid, urllib.request
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from PIL import Image
H = os.path.dirname(os.path.abspath(__file__)); API = 'https://apis.roblox.com/assets/v1/'; d = sys.argv[1]; J = os.path.join(H, 'tex_ids.json'); ids = json.load(open(J)) if os.path.exists(J) else {}
GAIN = {'volt': .66, 'galaxy': .7, 'shadow': .72, 'beast': .72, 'wind': .7, 'rock': .56, 'ice': .66}
def dark(n):
    a = np.asarray(Image.open(f'{d}/{n}.png').convert('RGB')).astype(float) / 255; g = a.mean(2, keepdims=True); a = np.clip(g + (a - g) * 1.12, 0, 1); a = a ** 1.12 * GAIN.get(n, .64); p = f'{d}/{n}_d.jpg.png'; Image.fromarray((a * 255 + .5).astype('uint8')).save(p); return p
def req(m, u, b=None, c=None):
    with urllib.request.urlopen(urllib.request.Request(API + u, data=b, method=m, headers={'x-api-key': 'set-by-proxy', **({'Content-Type': c} if c else {})}), timeout=120) as f: return json.loads(f.read())
def up(n):
    p = dark(n); b = uuid.uuid4().hex; meta = {'assetType': 'Image', 'displayName': f'MB_T_{n}', 'description': 'Mutant Brawl costume texture', 'creationContext': {'creator': {'userId': '11694137373'}}}
    body = f'--{b}\r\nContent-Disposition: form-data; name="request"\r\nContent-Type: application/json\r\n\r\n{json.dumps(meta)}\r\n--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{n}.png"\r\nContent-Type: image/png\r\n\r\n'.encode() + open(p, 'rb').read() + f'\r\n--{b}--\r\n'.encode()
    o = req('POST', 'assets', body, f'multipart/form-data; boundary={b}'); i = o.get('operationId') or o['path'].split('/')[-1]
    for _ in range(100):
        if o.get('done'): return n, int(o['response']['assetId']), o['response'].get('moderationResult')
        time.sleep(2); o = req('GET', 'operations/' + i)
    raise SystemExit(n + ' timeout')
with ThreadPoolExecutor(4) as e:
    for n, i, m in e.map(up, sys.argv[2:]): ids[n] = i; print(n, i, m, flush=True)
json.dump(ids, open(J, 'w'), indent=0)
