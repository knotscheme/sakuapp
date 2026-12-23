"""tools/lang/*.txt の 訳から src/localization/Game.csv（LocalizationTable）を 作る。
使い方: python3 tools/lang_build.py   （足りない訳や %d のズレを 見つけたら 止まる）"""
import csv, io, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lang_strings import collect

LOCALES = ['en', 'es', 'pt', 'id', 'ko', 'zh-tw', 'zh-cn', 'th', 'fr', 'de', 'ru', 'tr']
PH = re.compile(r'%[-+ #0]*\d*(?:\.\d+)?[sdif%]')
# 画面に 出ない かけら（翻訳いらない）
SKIP = {'謹賀新年', '%s ・ %s ・ %d/%d', '兵', '練習人形', '%s', '%s ・ %s', '%s ・ %d/%d ・ %s', ' ・ '}

def load(path, cols):
    out = {}
    for n, ln in enumerate(open(path, encoding='utf-8'), 1):
        ln = ln.rstrip('\n')
        if not ln.strip() or ln.startswith('#'):
            continue
        parts = [p.replace('\\n', '\n') for p in ln.split(' || ')]
        if len(parts) != len(cols) + 1:
            sys.exit(f'{path}:{n}: 列の数が ちがう ({len(parts)})')
        out[parts[0]] = dict(zip(cols, parts[1:]))
    return out

def keep_names():
    keys = set()
    one = re.compile(r'\b(?:Name|title)\s*=\s*"([^"\n]*)"')
    lst = re.compile(r'\bNames\s*=\s*\{([^}]*)\}')
    for fn in ('JobConfig', 'CosmeticConfig', 'GachaConfig', 'RaidConfig', 'GameConfig'):
        src = open(f'src/shared/Config/{fn}.luau', encoding='utf-8').read()
        found = one.findall(src)
        for m in lst.findall(src):
            found += re.findall(r'"([^"\n]*)"', m)
        for s in found:
            if not s.startswith('コイン'):
                keys.add(s)
    keys.update(re.findall(r'\b(?:low2?|down|up) = \{ "([^"]+)"', open('src/shared/Config/LowMoves.luau', encoding='utf-8').read()))   # 下段・上下スマッシュ
    for pair in re.findall(r'\bb\("\w+", "([^"]*)", "([^"]*)"', open('src/shared/Config/BossConfig.luau', encoding='utf-8').read()):
        keys.update(pair)   # ストーリーの ボス
    for t in ('エース', 'ラボの王', 'ラッキー'):
        keys.update({f'【{t}】', f'◆ 【{t}】'})
    return keys

def main():
    here = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'lang')
    table = {}
    for k, v in load(os.path.join(here, 'en.txt'), ['en']).items():
        table.setdefault(k, {}).update(v)
    multi = os.path.join(here, 'multi.txt')
    if os.path.exists(multi):
        for k, v in load(multi, LOCALES[1:]).items():
            if k not in table:
                sys.exit(f'multi.txt に あって en.txt に ない: {k!r}')
            table[k].update(v)
    # キャラ名・技名・アイテム名は どの言語でも 英語の 名前に そろえる（自動翻訳で ばらばらに ならないように）
    for k in keep_names():
        if k in table and table[k].get('en'):
            for loc in LOCALES[1:]:
                table[k].setdefault(loc, table[k]['en'])
    errs = []
    for k, row in table.items():
        want = PH.findall(k)
        for loc, s in row.items():
            if PH.findall(s) != want:
                errs.append(f'{loc}: %の ズレ {k!r} -> {s!r}')
        # %d や %s が 入る 文は 自動翻訳が 効かないので 全部の 言語が 必要
        if want and k not in SKIP:
            for loc in LOCALES:
                if not row.get(loc):
                    errs.append(f'{loc}: 訳が ない（%入り） {k!r}')
    need = {s for s in collect() if s not in SKIP}
    for s in sorted(need - set(table)):
        errs.append(f'訳が ない: {s!r}')
    if errs:
        print('\n'.join(errs))
        sys.exit(1)
    buf = io.StringIO()
    w = csv.writer(buf, lineterminator='\n')
    w.writerow(['Key', 'Source', 'Context', 'Example'] + LOCALES)
    for k in sorted(table):
        row = table[k]
        w.writerow(['', k, '', ''] + [row.get(l, '') for l in LOCALES])
    os.makedirs('src/localization', exist_ok=True)
    open('src/localization/Game.csv', 'w', encoding='utf-8').write(buf.getvalue())
    print(len(table), 'entries;', {l: sum(1 for r in table.values() if r.get(l)) for l in LOCALES})

if __name__ == '__main__':
    main()
