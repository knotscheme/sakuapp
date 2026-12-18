"""羽（背中の小物 cape_angel / cape_bat）の位置と大きさを合わせるエディタ editor/wings.html を作る。
ゲームと同じ 128 キャンバスの絵（rbx/assets/av）をそのまま重ねる。
使い方: python3 tools/build_wings_editor.py
"""
import base64, json, pathlib
root = pathlib.Path(__file__).resolve().parent.parent
av = root / 'rbx' / 'assets' / 'av'
uri = lambda p: 'data:image/png;base64,' + base64.b64encode(p.read_bytes()).decode()
OUT = ['overall', 'apprentice', 'wizard', 'knight', 'maid', 'hoodie_0', 'suit', 'frill', 'ninja', 'paladin']
HAIR = ['h1', 'h2', 'h4', 'h9', 'h14']
data = {
    'wing': {w: uri(av / f'cape_{w}.png') for w in ('angel', 'bat')},
    'body': {o: uri(av / f'body_0_{o}.png') for o in OUT if (av / f'body_0_{o}.png').exists()},
    'head': uri(av / 'head_0.png'),
    'face': uri(av / 'face_f1_0.png'),
    'hair': {h: uri(av / f'hair_{h}_0.png') for h in HAIR if (av / f'hair_{h}_0.png').exists()},
    'hairb': {h: uri(av / f'hairb_{h}_0.png') for h in HAIR if (av / f'hairb_{h}_0.png').exists()},
}
tpl = (root / 'tools' / 'wings_editor_template.html').read_text(encoding='utf-8')
(root / 'editor' / 'wings.html').write_text(tpl.replace('/*__DATA__*/null', json.dumps(data)), encoding='utf-8')
print('ok')
