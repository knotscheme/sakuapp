"""わざの 動きと エフェクトを クラウドで 動かして 記録する（公開中の版は かえない）。
使い方: python3 tools/preview/run.py 出力フォルダ 名前:ジョブ:高さ:キー,キー …   （VER= 版の番号。いくつも まとめて とれる）"""
import json, os, subprocess, sys, time, urllib.error, urllib.request
U, P = '10791368739', '96417185238415'
out, items = sys.argv[1], [a.split(':') for a in sys.argv[2:]]
name = items[0][0]
here = os.path.dirname(os.path.abspath(__file__))
root = os.path.join(here, '..', '..')
src = open(os.path.join(here, 'capture.luau'), encoding='utf-8').read()
src = src.replace('__LIST', '{' + ', '.join('{ %s, {%s}, %s }' % (json.dumps(j), ','.join(json.dumps(k) for k in ks.split(',')), air) for _, j, air, ks in items) + '}')
if os.environ.get('HALF'):  # 記録が 大きすぎる 奥義は 2コマに 1つ
    src = src.replace('\trec(now - t00)\n', '\ttickN = (tickN or 0) + 1; if tickN % 2 == 0 then rec(now - t00) end\n').replace('local frames = {}\n', 'local frames, tickN = {}, 0\n')
tmp = os.path.join(out, name + '.cap.luau'); open(tmp, 'w', encoding='utf-8').write(src)
os.environ['FXLOCAL'] = '1'  # エフェクトは 保存まえの 手もとの もので
s = subprocess.check_output([sys.executable, os.path.join(root, 'tests', 'client_bundle.py'), tmp], text=True, encoding='utf-8')
def req(m, url, body=None):
    r = urllib.request.Request('https://apis.roblox.com/cloud/v2/' + url, data=body, method=m, headers={'x-api-key': 'set-by-proxy', 'Content-Type': 'application/json'})
    for i in range(6):
        try:
            with urllib.request.urlopen(r, timeout=120) as f: return json.loads(f.read())
        except urllib.error.HTTPError as e:
            if e.code != 429 or i == 5: raise
            time.sleep(6 + i * 4)
v = os.environ.get('VER'); vp = f'/versions/{v}' if v else ''
t = req('POST', f'universes/{U}/places/{P}{vp}/luau-execution-session-tasks', json.dumps({'script': s, 'timeout': '60s'}).encode())
path = t['path']
while t.get('state') not in ('COMPLETE', 'FAILED', 'CANCELLED'):
    time.sleep(2); t = req('GET', path + '?view=BASIC')
if t['state'] != 'COMPLETE': sys.exit(name + ' ' + json.dumps(t.get('error')))
for (n, *_), j in zip(items, json.loads(''.join(t['output']['results']))):
    prev = {}
    for fr in j['frames']:
        for i, q in enumerate(fr['p']):   # はぶいた ところを もどす
            if not isinstance(q, list): q = list(prev[q])
            elif len(q) == 2: k = q[1]; q = list(prev[q[0]]); q[4] = k
            elif len(q) == 8: q = q + prev[q[0]][8:]
            fr['p'][i] = q; prev[q[0]] = q
        for i, q in enumerate(fr['p']):
            q = fr['p'][i] = q[:14]
            a, b = q[8:11], q[11:14]; q += [round(a[1] * b[2] - a[2] * b[1], 2), round(a[2] * b[0] - a[0] * b[2], 2), round(a[0] * b[1] - a[1] * b[0], 2)]
    d = json.dumps(j, separators=(',', ':'))
    open(os.path.join(out, n + '.json'), 'w').write(d)
    print(n, len(j['frames']), 'frames dt %.4f' % j['dt'], len(d) // 1000, 'KB errs', j['errs'][:3])
