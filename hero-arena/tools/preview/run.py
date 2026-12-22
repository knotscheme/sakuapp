"""わざの 動きと エフェクトを クラウドで 動かして 記録する（公開中の版は かえない）。
使い方: python3 tools/preview/run.py 出力フォルダ 名前 ジョブ 高さ キー,キー,…   （VER= 版の番号）"""
import json, os, subprocess, sys, time, urllib.error, urllib.request
U, P = '10791368739', '96417185238415'
out, name, job, air, keys = sys.argv[1:6]
here = os.path.dirname(os.path.abspath(__file__))
root = os.path.join(here, '..', '..')
src = open(os.path.join(here, 'capture.luau'), encoding='utf-8').read()
src = src.replace('__JOB, __SEQ, __AIR', json.dumps(job) + ', {' + ','.join(json.dumps(k) for k in keys.split(',')) + '}, ' + air)
tmp = os.path.join(out, name + '.cap.luau'); open(tmp, 'w', encoding='utf-8').write(src)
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
d = ''.join(t['output']['results']); j = json.loads(d)
open(os.path.join(out, name + '.json'), 'w').write(d)
print(name, len(j['frames']), 'frames dt %.4f' % j['dt'], len(d) // 1000, 'KB errs', j['errs'][:3])
