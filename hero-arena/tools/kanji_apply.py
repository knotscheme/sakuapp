"""kanji_map.py の 対応表で、src と tests の "文字列" を 置きかえる"""
import glob, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kanji_map import MAP

n = 0
for f in glob.glob('src/**/*.luau', recursive=True) + glob.glob('tests/*.luau'):
    s = open(f, encoding='utf-8').read()
    o = s
    for a, b in MAP.items():
        if a != b:
            s = s.replace('"' + a + '"', '"' + b + '"')
    if s != o:
        open(f, 'w', encoding='utf-8').write(s)
        n += 1
        print('updated', f)
print(n, 'files')
