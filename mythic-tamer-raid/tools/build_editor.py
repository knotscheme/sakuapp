"""髪・顔の位置とサイズを調整するエディタ（editor/index.html）を、assets/pixel の画像を埋め込んで作る。

使い方: python3 tools/build_editor.py
"""
import base64, json, pathlib
root = pathlib.Path(__file__).resolve().parent.parent
px = root / 'assets' / 'pixel'
uri = lambda p: 'data:image/png;base64,' + base64.b64encode(p.read_bytes()).decode()
data = {
    'base': uri(px / 'base_full.png'),
    'hair': [uri(px / f'hair_{i:02d}.png') for i in range(1, 11)],
    'face': [uri(px / f'face_{i:02d}.png') for i in range(1, 11)],
}
tpl = (root / 'tools' / 'editor_template.html').read_text(encoding='utf-8')
(root / 'editor' / 'index.html').write_text(tpl.replace('/*__DATA__*/null', json.dumps(data)), encoding='utf-8')
print('ok', (root / 'editor' / 'index.html').stat().st_size)
