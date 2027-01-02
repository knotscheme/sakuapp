"""まだ送っていない物の一覧。七章（作りかけ）は外す。ネットには触れない。
python3 tools/rbx_list.py … 名前だけ ／ python3 tools/rbx_list.py <出力の置き場> … 種類ごとに並べた絵も作る（目で見る用。「見た」印は付けない）"""
import glob, hashlib, json, os, re, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); A = f'{ROOT}/art/rbx'
CH7 = re.compile(r'(^|/|_)(bakegani|funayurei|isonade|umibozu|namie|nadakichi|higata|mizu|fuji|iso|oka|stage7|surge|fx_nagare|items9|items10|items11|items12|akaname|bakedanuki|kama|ungaikyo|nue|yotsuashi|tenko|kageboshi|yugane|jusanya|meigen|onpumushi|yopiano|stage24|kuro24|zoge24|y3_\w+|tale_k\d|snd/pf|mukaebi|mukaehi|mukae|y1_shugo|y1_isu|load_y1|tale_i\d|vo_tale_i\d|book_kageboshi|book_tenko|stage8|\w*21|okami|mio|genji|otama|oboro_hito|haha|yoko_kitsune|e8|ishi8|tata8)(_|\.|$)')
def fresh():
    ids = json.load(open(f'{ROOT}/tools/rbx_ids.json')); r = []
    for p in sorted(glob.glob(f'{A}/*.*')+glob.glob(f'{A}/snd/*.ogg')+glob.glob(f'{A}/ui/*.png')+glob.glob(f'{A}/ui/*.jpg')):
        k = os.path.relpath(p, A)
        if ids.get(k, {}).get('h') != hashlib.sha256(open(p, 'rb').read()).hexdigest()[:16]: r.append(k)
    return [k for k in r if not CH7.search(k)], [k for k in r if CH7.search(k)]
def group(k):
    b = os.path.basename(k)
    if k[-4:] in ('.glb', '.ogg'): return k[-3:]
    if not k.startswith('ui/'): return 'tex'
    return 'hero' if b.startswith('hero_') else 'type' if b.startswith('type_') else 'chart' if b.startswith('chart_') else 'ui'
def sheet(ks, cell, n):
    import cv2, numpy as np; T = []
    for k in ks:
        a = cv2.imread(f'{A}/{k}', -1); a = (a/257).astype(np.uint8) if a.dtype == np.uint16 else a; a = np.dstack([a]*3) if a.ndim == 2 else a
        if a.shape[2] == 4: m = a[..., 3:]/255.; a = (a[..., :3]*m+95*(1-m)).astype(np.uint8)
        f = cell/max(a.shape[:2]); a = cv2.resize(a, None, fx=f, fy=f, interpolation=cv2.INTER_AREA); q = np.zeros((cell+22, cell+4, 3), np.uint8); q[:a.shape[0], :a.shape[1]] = a[:cell, :cell]
        cv2.putText(q, os.path.basename(k)[:cell//9], (2, cell+16), 0, .45, (255, 255, 255), 1, cv2.LINE_AA); T.append(q)
    T += [np.zeros_like(T[0])]*(-len(T) % n); return np.vstack([np.hstack(T[i:i+n]) for i in range(0, len(T), n)])
if __name__ == '__main__':
    go, ch7 = fresh(); G = {}
    for k in go: G.setdefault(group(k), []).append(k)
    print('送る候補', len(go), {g: len(v) for g, v in G.items()}, '／七章で外した', len(ch7)); print(' '.join(ch7))
    if len(sys.argv) > 1:
        import cv2
        for g, (c, n, per) in {'tex': (480, 4, 12), 'hero': (300, 6, 18), 'ui': (340, 5, 15), 'chart': (420, 5, 10), 'type': (420, 5, 10)}.items():
            for i in range(0, len(G.get(g, [])), per): cv2.imwrite(f'{sys.argv[1]}/{g}_{i//per:02d}.jpg', sheet(G[g][i:i+per], c, n), [1, 88])
