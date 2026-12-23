"""UI の 画面を クラウドで くみたてて 書き出し、絵に する。
使い方: VER=版 python3 tools/preview/ui.py 出力フォルダ [幅x高さ] 画面…   （画面は ui_shots.luau の --@名前）"""
import os; os.environ['PREVIEW'] = '1'
import json, os, re, subprocess, sys, time, urllib.request, urllib.error
U, P = '10791368739', '96417185238415'; here = os.path.dirname(os.path.abspath(__file__)); root = os.path.join(here, '..', '..')
out, size, names = sys.argv[1], sys.argv[2], sys.argv[3:]; W, H = size.split('x')
shots = dict(re.findall(r'--@(\w+)\n(.*?)(?=\n--@|\Z)', open(os.path.join(here, 'ui_shots.luau'), encoding='utf-8').read(), re.S)); pre = shots.pop('setup', '')
body = pre + '\n' + '\n'.join(f'do\n{shots[n]}\nshot("{n}")\nend' for n in names)
s = open(os.path.join(here, 'ui.luau'), encoding='utf-8').read().replace('__W', W).replace('__H', H).replace('__SHOTS', body).replace('__PROFILE', shots['profile'].strip())
tmp = os.path.join(out, 'ui_%s.luau' % names[0]); open(tmp, 'w', encoding='utf-8').write(s)
b = subprocess.check_output([sys.executable, os.path.join(root, 'tests', 'client_bundle.py'), tmp], text=True, encoding='utf-8')
b = b.replace('__PG.Parent = workspace', '__PG.Parent = game:GetService("StarterGui")').replace('workspace.CurrentCamera.ViewportSize', f'Vector2.new({W}, {H})')
if os.environ.get('TOUCH'): b = b.replace('UserInputService.TouchEnabled', 'true')
def req(m, url, body=None):
    r = urllib.request.Request('https://apis.roblox.com/cloud/v2/' + url, data=body, method=m, headers={'x-api-key': 'set-by-proxy', 'Content-Type': 'application/json'})
    for i in range(6):
        try:
            with urllib.request.urlopen(r, timeout=120) as f: return json.loads(f.read())
        except urllib.error.HTTPError as e:
            if e.code != 429 or i == 5: raise
            time.sleep(6 + i * 4)
v = os.environ.get('VER'); vp = f'/versions/{v}' if v else ''
t = req('POST', f'universes/{U}/places/{P}{vp}/luau-execution-session-tasks', json.dumps({'script': b, 'timeout': '90s'}).encode()); path = t['path']
while t.get('state') not in ('COMPLETE', 'FAILED', 'CANCELLED'): time.sleep(2); t = req('GET', path + '?view=BASIC')
if t['state'] != 'COMPLETE': sys.exit(json.dumps(t.get('error'))[:600])
d = json.loads(''.join(t['output']['results']))
for n, L in d.items(): json.dump({'w': int(W), 'h': int(H), 'list': L}, open(os.path.join(out, n + '.ui.json'), 'w'), ensure_ascii=False); print(n, len(L))
