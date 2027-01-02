"""攻略wiki（wikiwiki.jp/magagari）を公式の API で更新する。
  python3 tools/wiki_post.py            違いだけを見る（書き込まない）
  python3 tools/wiki_post.py --write [ページ名 …]  違うページだけを書き込む
  python3 tools/wiki_post.py --img ページ名 画像 …   画像をページへ添付する（同じ名前が既にあれば上げない）。
      添付したら、原稿に &attachref(ファイル名); と書いて --write する
鍵は環境変数 WIKIWIKI_API_KEY_ID と WIKIWIKI_SECRET（利用者が環境の設定で入れる。画面にもファイルにも出さない）。
wikiに添付済みの画像（&attachref(...)）は、原稿の空のボタンで上書きせず、いまの物を残す。"""
import sys, os, re, json, base64, time, glob, difflib, urllib.request, urllib.parse
API = os.environ.get('WIKI_API', 'https://api.wikiwiki.jp/magagari'); R = os.path.dirname(os.path.abspath(__file__)) + '/../wiki/'
def call(m, p, d=None, t=None):
    h = {'Content-Type': 'application/json'}
    if t: h['Authorization'] = 'Bearer ' + t
    with urllib.request.urlopen(urllib.request.Request(API + p, json.dumps(d).encode() if d is not None else None, h, method=m), timeout=40) as r: a = json.load(r)
    if a.get('status') == 'error' and p != '/auth': sys.exit(f"wikiに断られました：{m} {urllib.parse.unquote(p)}（{a.get('error')}）") # 断る時も 200 で来る
    return a
def merge(new, old): # 画像のボタンを、いまページにある添付へ戻す
    a = re.findall(r'&attachref\([^)]*\)(?:\{[^}]*\})?;', old)
    a = [x for x in a if '(,button)' not in x]
    if a: new = re.sub(r'&attachref\(,button\)(?:\{[^}]*\})?;', lambda m: a[0], new, count=1) # 名前を書いた画像は、原稿のとおりにする
    ids = {} # 見出しの印（wikiが付ける [#…]）を、同じ見出しへ戻す。直接リンクを切らないため
    for l in old.replace('\r\n', '\n').split('\n'):
        m = re.match(r'(\*{1,3}.*?)\s*(\[#\w+\])\s*$', l)
        if m: ids.setdefault(norm(m[1]), []).append(m[2])
    out = []
    for l in new.replace('\r\n', '\n').split('\n'):
        k = ids.get(norm(l)) if l[:1] == '*' and '[#' not in l else None
        out.append(l + ' ' + k.pop(0) if k else l)
    return '\n'.join(out)
def norm(s): # wikiが自分で変える所（見出しの印、波線の字）は、違いに数えない
    return re.sub(r'(?m)^(\*{1,3}.*?)[ \t]*\[#\w+\][ \t]*$', r'\1', s.replace('\r\n', '\n')).replace('～', '〜').strip()
def main():
    i, s = os.environ.get('WIKIWIKI_API_KEY_ID'), os.environ.get('WIKIWIKI_SECRET')
    if not i or not s: sys.exit('鍵がありません（WIKIWIKI_API_KEY_ID / WIKIWIKI_SECRET）')
    a = call('POST', '/auth', {'api_key_id': i.strip(), 'secret': s.strip()}); t = a.get('token')
    if not t: sys.exit(f"wikiが鍵を受け付けませんでした（{a.get('error')}）。「HTTP API 利用可能」が ON か、キーIDとシークレットが同じ鍵の物かを確かめる") # 断る時も、返事は 200 で来る
    if '--img' in sys.argv:
        n, *fs = sys.argv[sys.argv.index('--img') + 1:]; q = '/page/' + urllib.parse.quote(n, safe='')
        now = call('GET', q + '/attachments', t=t).get('attachments') or {}
        for f in fs:
            b = os.path.basename(f)
            if b in now: print(b, 'は既にある（上げない）'); continue
            call('PUT', q + '/attachment', {'filename': b, 'data': base64.b64encode(open(f, 'rb').read()).decode()}, t)
            print(b, '添付した' if b in (call('GET', q + '/attachments', t=t).get('attachments') or {}) else '送ったが、一覧に見えない')
        return
    want = [a for a in sys.argv[1:] if a != '--write']; have = {p['name'] for p in call('GET', '/pages', t=t)['pages']}
    for f in sorted(glob.glob(R + '*.txt')):
        n = os.path.basename(f)[:-4]; q = '/page/' + urllib.parse.quote(n, safe='')
        if want and n not in want: continue
        old = call('GET', q, t=t)['source'] if n in have else ''
        new = merge(open(f).read(), old); d = [x for x in difflib.unified_diff(norm(old).split('\n'), norm(new).split('\n'), lineterm='', n=0) if x[:1] in '+-' and x[:3] not in ('+++', '---')]
        print(n, '同じ' if not d else f'違い {len(d)} 行' + ('' if n in have else '（新しいページ）')); [print('   ', x[:90]) for x in d[:6]]
        if d and '--write' in sys.argv: call('PUT', q, {'source': new}, t); print('    書き込んだ'); time.sleep(1)
if __name__ == '__main__': main()
