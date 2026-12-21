"""src の 中で 画面に 出る 日本語の 文字列を 集める（翻訳表の もと）"""
import re, glob
JP = re.compile('[\u3040-\u30ff\u4e00-\u9fff]')
LIT = re.compile(r'"((?:[^"\\\n]|\\.)*)"')
SKIP_FILES = ('Lang.luau',)

def strip_comment(line):
    # "--" が 文字列の 外に あれば そこから 先は コメント
    out, q, i = [], False, 0
    while i < len(line):
        c = line[i]
        if c == '\\' and q:
            out.append(line[i:i+2]); i += 2; continue
        if c == '"':
            q = not q
        if not q and line.startswith('--', i):
            break
        out.append(c); i += 1
    return ''.join(out)

def unesc(s):
    return s.replace('\\n', '\n').replace('\\"', '"').replace('\\\\', '\\')

def collect():
    found = {}
    for f in sorted(glob.glob('src/**/*.luau', recursive=True)):
        if f.endswith(SKIP_FILES):
            continue
        for ln in open(f, encoding='utf-8'):
            code = strip_comment(ln)
            if 'print(' in code or 'warn(' in code or 'error(' in code:
                continue
            for m in LIT.finditer(code):
                s = unesc(m.group(1))
                if JP.search(s):
                    found.setdefault(s, f)
    # 名前の かたち（Lang.name）
    for k in ('%s兵', '練習人形%s', 'レイド：%s'):
        found.setdefault(k, 'Lang.luau')
    # ストーリーの「名前「せりふ」」は せりふだけでも 引く
    for s in list(found):
        m = re.match(r'^(.{1,12})「(.*)」$', s, re.S)
        if m:
            found.setdefault(m.group(2), found[s])
    return found

if __name__ == '__main__':
    for s, f in collect().items():
        print(f.split('/')[-1] + '\t' + s.replace('\n', '\\n'))
