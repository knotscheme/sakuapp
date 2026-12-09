"""髪・顔の位置とサイズを調整するエディタ（editor/index.html）を、assets/pixel の画像を埋め込んで作る。

使い方: python3 tools/build_editor.py
"""
import base64, json, pathlib
root = pathlib.Path(__file__).resolve().parent.parent
px = root / 'assets' / 'pixel'
uri = lambda p: 'data:image/png;base64,' + base64.b64encode(p.read_bytes()).decode()
data = {
    'base': uri(px / 'base_full.png'),
    'hair': [uri(px / f'hair_{i:02d}.png') for i in range(1, 11)] + [uri(px / 'final' / f'hair_{i:02d}.png') for i in range(11, 21)],  # 11〜20 は作り直し済みの画像が元（調整値は0から）
    'face': [uri(px / f'face_{i:02d}.png') for i in range(1, 11)] + [uri(px / 'final' / f'face_{i:02d}.png') for i in range(11, 21)],
}
adj = json.loads((root / 'assets' / 'adjust.json').read_text(encoding='utf-8'))
init_st = {t: [{'x': o['x'], 'y': o['y'], 's': o['s']} for o in adj[t]] + [{'x': 0, 'y': 0, 's': 1}] * (20 - len(adj[t])) for t in ('hair', 'face')}
init_ed = {}
for k, rel in (adj.get('edits') or {}).items():  # 例 hair_01 → hair0
    t, n = k.split('_')
    init_ed[f'{t}{int(n) - 1}'] = uri(root / rel)
data['init'] = {'st': init_st, 'ed': init_ed}
tpl = (root / 'tools' / 'editor_template.html').read_text(encoding='utf-8')
(root / 'editor' / 'index.html').write_text(tpl.replace('/*__DATA__*/null', json.dumps(data)), encoding='utf-8')
print('ok', (root / 'editor' / 'index.html').stat().st_size)
