"""ふりがな（rbx/src/shared/Ruby.luau）の点検。LUNE=lune python tools/rbx_ruby.py [all]
画面に出る言葉をすべて集め、読みの無い漢字と、辞書（unidic）の読みと違う所を知らせる"""
import glob, json, os, re, subprocess, sys, tempfile
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/rbx'
files = sorted(glob.glob(f'{R}/src/client/*.luau')+glob.glob(f'{R}/src/server/*.luau'))+[f'{R}/src/shared/{n}.luau' for n in ('Config', 'Voice', 'Yokai', 'Trace', 'Room', 'Forge', 'Stage', 'Story', 'Outfit', 'Buff', 'Ido', 'Otomo', 'Irai', 'Kizuna')]
Q = []
for f in files:
    for q in re.findall(r'"((?:[^"\\]|\\.)*)"', re.sub(r'--[^\n]*', '', open(f).read())):
        q = q.replace('\\n', '\n')
        if re.search('[一-龥々]', q) and q not in Q: Q.append(q)
d = tempfile.mkdtemp(); json.dump(Q, open(d+'/q.json', 'w'), ensure_ascii=False)
open(d+'/t.luau', 'w').write(f'''local fs, serde = require("@lune/fs"), require("@lune/serde")
local Ruby = require("{os.path.relpath(R+'/src/shared/Ruby', d)}")
local o = {{}}
for i, s in serde.decode("json", fs.readFile("{d}/q.json")) do o[i] = Ruby.of(s) end
fs.writeFile("{d}/o.json", serde.encode("json", o))''')
subprocess.run([os.environ['LUNE'], 'run', d+'/t.luau'], check=True)
from fugashi import Tagger
tag = Tagger(); hira = lambda s: ''.join(chr(ord(c)-96) if 'ァ' <= c <= 'ヶ' else c for c in s)
bad, diff = [], []
for q, spans in zip(Q, json.load(open(d+'/o.json'))):
    t = list(q.replace('\n', '')); show = t[:]; read = t[:]
    for a, n, r in spans or []:
        if not r: bad.append((''.join(t[a-1:a+3]), q[:30])); r = '？'
        show[a-1:a-1+n] = [f'{"".join(t[a-1:a-1+n])}({r})']+['']*(n-1); read[a-1:a-1+n] = [r]+['']*(n-1)
    want = ''.join(hira(w.feature.kana or w.surface) if re.search('[一-龥々]', w.surface) and w.feature.kana else w.surface for w in tag(''.join(t)))
    if 'all' in sys.argv: print(''.join(show))
    elif want.replace(' ', '') != ''.join(read).replace(' ', ''): diff.append(''.join(show))
print('言葉', len(Q), '読みの無い所', len(bad), ' '.join(sorted({b[0] for b in bad})))
if diff: print('辞書と違う', len(diff)); print('\n'.join(diff))
sys.exit(bool(bad))
