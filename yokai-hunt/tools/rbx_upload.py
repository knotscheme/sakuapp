"""模型・質感・音を Roblox に上げ、番号を rbx/src/shared/Assets.luau と rbx/src/skins.model.json に書く。
変わっていない物は上げ直さない（tools/rbx_ids.json に中身の指紋を残す）。鍵は通信の途中で付くので、ここには無い。"""
import glob, hashlib, json, os, sys, time, uuid, urllib.request, urllib.error
from concurrent.futures import ThreadPoolExecutor
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); A = f'{ROOT}/art/rbx'; API = 'https://apis.roblox.com/assets/v1/'; USER = '11694137373'; DB = f'{ROOT}/tools/rbx_ids.json'
ids = json.load(open(DB)) if os.path.exists(DB) else {}
KIND = {'.glb': ('Model', 'model/gltf-binary'), '.jpg': ('Image', 'image/jpeg'), '.png': ('Image', 'image/png'), '.ogg': ('Audio', 'audio/ogg')}


STOP = []      # 審査で止められたら、残りは送らない


def req(m, url, body=None, ct=None):
    if STOP: raise RuntimeError('審査で止まっているので、送らない')
    for i in range(6):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, data=body, method=m, headers={'x-api-key': 'set-by-proxy', **({'Content-Type': ct} if ct else {})}), timeout=180) as f: return json.loads(f.read() or b'{}')
        except urllib.error.HTTPError as e:
            if e.code not in (429, 500, 502, 503) or i == 5:
                t = e.read()[:300]
                if b'moderated' in t: STOP.append(1)
                raise RuntimeError(f'{m} {url} {e.code} {t!r}')
            time.sleep(4+i*5)


def held(k):      # 送らない物（tools/rbx_hold.json）と、作りかけの七章
    import rbx_list; H = json.load(open(f'{ROOT}/tools/rbx_hold.json')); return any(k in H.get(q, ()) for q in ('ng', 'wait', 'last', 'chui')) or (bool(rbx_list.CH7.search(k)) and k not in H['ok7'])


def up(p):
    k = os.path.relpath(p, A)
    if held(k): raise RuntimeError(f'{k}: 送らない物（rbx_hold.json か七章）')
    d = open(p, 'rb').read(); h = hashlib.sha256(d).hexdigest()[:16]
    if ids.get(k, {}).get('h') == h: return k, ids[k]
    t, ct = KIND[os.path.splitext(p)[1]]; b = uuid.uuid4().hex; meta = {'assetType': t, 'displayName': 'MG_'+os.path.splitext(os.path.basename(p))[0][:40], 'description': 'game asset', 'creationContext': {'creator': {'userId': USER}}}
    body = f'--{b}\r\nContent-Disposition: form-data; name="request"\r\nContent-Type: application/json\r\n\r\n{json.dumps(meta)}\r\n--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{os.path.basename(p)}"\r\nContent-Type: {ct}\r\n\r\n'.encode()+d+f'\r\n--{b}--\r\n'.encode()
    op = req('POST', API+'assets', body, f'multipart/form-data; boundary={b}'); o = op.get('operationId') or op['path'].split('/')[-1]
    for _ in range(100):
        if op.get('done'): break
        time.sleep(3); op = req('GET', API+'operations/'+o)
    if 'response' not in op: raise RuntimeError(f'{k}: {op}')
    print(k, op['response']['assetId'], flush=True); return k, {'h': h, 'id': int(op['response']['assetId'])}


if __name__ == '__main__':
    fs = sorted(glob.glob(f'{A}/*.*')+glob.glob(f'{A}/snd/*.ogg')+glob.glob(f'{A}/ui/*.png')+glob.glob(f'{A}/ui/*.jpg')); err = []; no = [p for p in fs if held(os.path.relpath(p, A))]; fs = [p for p in fs if p not in no]; print('送らない', len(no))
    # 目で見ていない絵は、送らない。python tools/rbx_upload.py look <出力.jpg> で一枚に並べて見てから、本番を動かす
    SEEN = f'{ROOT}/tools/rbx_seen.json'; seen = set(json.load(open(SEEN))) if os.path.exists(SEEN) else set(); fp = lambda p: hashlib.sha256(open(p, 'rb').read()).hexdigest()[:16]
    fresh = [(p, h) for p in fs if p[-4:] in ('.jpg', '.png') for h in [fp(p)] if ids.get(os.path.relpath(p, A), {}).get('h') != h and h not in seen]
    if sys.argv[1:2] == ['look']:
        import cv2, numpy as np; T = []
        for p, h in fresh:
            a = cv2.imread(p, -1); a = np.dstack([a]*3) if a.ndim == 2 else a; a = (a[..., :3]*(a[..., 3:]/255.)+70*(1-a[..., 3:]/255.)).astype(np.uint8) if a.shape[2] == 4 else a; k = 300/max(a.shape[:2]); a = cv2.resize(a, None, fx=k, fy=k, interpolation=cv2.INTER_AREA); q = np.zeros((324, 304, 3), np.uint8); q[:a.shape[0], :a.shape[1]] = a; cv2.putText(q, os.path.basename(p)[:34], (2, 318), 0, .42, (255, 255, 255), 1); T.append(q)
        n_ = 7; T += [np.zeros((324, 304, 3), np.uint8)]*(-len(T) % n_); cv2.imwrite(sys.argv[2], np.vstack([np.hstack(T[i:i+n_]) for i in range(0, len(T), n_)])); json.dump(sorted(seen | {h for _, h in fresh}), open(SEEN, 'w')); print('並べた', len(fresh)); sys.exit()
    if fresh: sys.exit('まだ目で見ていない絵がある（look で並べて見る）: '+', '.join(os.path.basename(p) for p, _ in fresh))
    with ThreadPoolExecutor(5) as ex:
        for f in [ex.submit(up, p) for p in fs]:
            try: k, v = f.result(); ids[k] = v
            except Exception as e: err.append(str(e))
    json.dump(ids, open(DB, 'w'), indent=0, sort_keys=True)
    if err: sys.exit('\n'.join(err[:4])+f'\n失敗 {len(err)}')
    n = lambda k: os.path.splitext(os.path.basename(k))[0]; g = lambda e: ', '.join(f'["{n(k)}"] = {v["id"]}' for k, v in sorted(ids.items()) if k.endswith(e))
    MEN = lambda k: k.startswith('men_') and k.endswith('_color.jpg')      # お面屋の札の柄。画面と屋台の札にも使う
    KZ = lambda k: k.startswith('kz_') and not k.endswith('.glb')      # およう用の飾りの絵。お面屋の小さな札に使う（画面からは、質感の番号を読めない）
    u = ', '.join(f'["{n(k).removesuffix("_color") if MEN(k) or KZ(k) else n(k)}"] = {v["id"]}' for k, v in sorted(ids.items()) if k.startswith('ui/') or MEN(k) or KZ(k))
    open(f'{ROOT}/rbx/src/shared/Assets.luau', 'w').write(f'-- tools/rbx_upload.py が書く\nreturn {{ models = {{ {g(".glb")} }}, snd = {{ {g(".ogg")} }}, img = {{ {u} }} }}\n')
    q = ', '.join(f'{x} = "rbxassetid://{ids[f"ui/load_{x}.{e}"]["id"]}"' for x, e in (('oni', 'jpg'), ('torii', 'jpg'), ('shrine', 'jpg'), ('stair', 'jpg'), ('marsh', 'jpg'), ('silk', 'jpg'), ('hana', 'jpg'), ('ura', 'jpg'), ('hama', 'jpg'), ('sando', 'jpg'), ('yu', 'jpg'), ('y1', 'jpg'), ('fog', 'png'), ('text', 'png'), ('text2', 'png'), ('text3', 'png'), ('text4', 'png'), ('text5', 'png')) if f"ui/load_{x}.{e}" in ids)
    open(f'{ROOT}/rbx/src/first/Image.luau', 'w').write(f'-- tools/rbx_upload.py が書く\nreturn {{ {q} }}\n')
    im = {n(k): f'rbxassetid://{v["id"]}' for k, v in ids.items() if k[-4:] in ('.png', '.jpg')}; ch = []
    for c in sorted(k[:-6] for k in im if k.endswith('_color')):
        p = {a: im[f'{c}_{b}'] for a, b in (('ColorMap', 'color'), ('NormalMap', 'normal'), ('RoughnessMap', 'rough'), ('MetalnessMap', 'metal')) if f'{c}_{b}' in im}
        if f'{c}_glow' in im: p |= {'EmissiveMaskContent': im[f'{c}_glow'], 'EmissiveStrength': 2.2}      # 光る所
        if c in ('leaves', 'hito', 'earth', 'frond', 'shida', 'yanagi', 'ashi', 'kuwaba', 'yukieda', 'tsubaki', 'wadachi', 'kage', 'kaihatsu_hair', 'musume_hair', 'yoko_hair', 'nuno6', 'momiji21'): p['AlphaMode'] = 'Transparency'
        ch.append({'name': c, 'className': 'SurfaceAppearance', 'properties': p})
    ch.append({'name': 'kz_ichimegasa_nuno', 'className': 'SurfaceAppearance', 'properties': {'ColorMap': im['kz_ichimegasa_nuno'], 'AlphaMode': 'Transparency'}})      # 市女笠の透ける布
    json.dump({'className': 'Sky', 'properties': {**{f'Skybox{f}': im[f'sky_{f}'] for f in ('Ft', 'Bk', 'Lf', 'Rt', 'Up', 'Dn')}, 'StarCount': 0, 'SunAngularSize': 0, 'MoonAngularSize': 0, 'CelestialBodiesShown': False}}, open(f'{ROOT}/rbx/src/sky.model.json', 'w'), indent=1)
    # 画面と効果の絵は、部品としても入れておく。番号だけだと、公開の時に「このゲームが使う絵」と数えられない
    json.dump({'className': 'Folder', 'children': [{'name': n(k), 'className': 'Decal', 'properties': {'Texture': f'rbxassetid://{v["id"]}'}} for k, v in sorted(ids.items()) if k.startswith('ui/') or MEN(k)]}, open(f'{ROOT}/rbx/src/images.model.json', 'w'), indent=1)
    json.dump({'className': 'Folder', 'children': ch}, open(f'{ROOT}/rbx/src/skins.model.json', 'w'), indent=1); print('模型', g('.glb'), '質感', len(ch))
