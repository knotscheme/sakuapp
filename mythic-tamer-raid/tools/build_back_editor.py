"""背中の小物（Av/cape_*：マント・羽・しっぽ）の位置と大きさを合わせるエディタ editor/back.html を作る。
ゲームと同じ 128 キャンバスの絵（rbx/assets/av）をそのまま重ねる。もとの絵は assets/raw/cape_orig/（tools/adjust_back.py が使う）
使い方: python3 tools/build_back_editor.py
"""
import base64, json, pathlib
root = pathlib.Path(__file__).resolve().parent.parent
av = root / 'rbx' / 'assets' / 'av'
org = root / 'assets' / 'raw' / 'cape_orig'
uri = lambda p: 'data:image/png;base64,' + base64.b64encode(p.read_bytes()).decode()
NAMES = {'hero': '勇者のマント', 'cloak': '星の魔導士マント', 'angel': '天使の羽', 'bat': 'コウモリの羽', 'fox': 'キツネのしっぽ'}
OUT = ['denim', 'apprentice', 'overall', 'wizard', 'knight', 'maid', 'hoodie_0', 'suit', 'frill', 'ninja', 'paladin', 'blazer']
HAIR = ['h1', 'h2', 'h4', 'h9', 'h14']
src = lambda k: org / f'cape_{k}.png' if (org / f'cape_{k}.png').exists() else av / f'cape_{k}.png'
data = {
    'names': NAMES,
    'wing': {k: uri(src(k)) for k in NAMES},
    'body': {o: uri(av / f'body_0_{o}.png') for o in OUT if (av / f'body_0_{o}.png').exists()},
    'book': uri(av / 'book_novice.png') if (av / 'book_novice.png').exists() else None,
    'head': uri(av / 'head_0.png'),
    'face': uri(av / 'face_f1_0.png'),
    'hair': {h: uri(av / f'hair_{h}_0.png') for h in HAIR if (av / f'hair_{h}_0.png').exists()},
    'hairb': {h: uri(av / f'hairb_{h}_0.png') for h in HAIR if (av / f'hairb_{h}_0.png').exists()},
}
tpl = (root / 'tools' / 'back_editor_template.html').read_text(encoding='utf-8')
(root / 'editor' / 'back.html').write_text(tpl.replace('/*__DATA__*/null', json.dumps(data)), encoding='utf-8')
print('ok', list(data['body']))
