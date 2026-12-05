"""公開する前に、Roblox のクラウドで全部のスクリプトが「文法として正しいか」を確かめる。
使い方: python3 -I tools/rbx_check.py   （mythic-tamer-raid で実行。0 で終われば OK）
しくみ：rbx の中身に、main のスクリプト（init.client / init.server / Loading）を ModuleScript にした写しを
ServerStorage に足して「保存だけ」のバージョン（公開しない）を作り、Luau 実行 API で require する。
文法エラーなら「ServerStorage.X:行: …」が出る。写しは子モジュールが無いので、実行時のエラー（… is not a valid member）は気にしない。
API キーに luau-execution-sessions（write）の権限が必要。"""
import json, os, subprocess, sys, tempfile, time, urllib.request

U, PL = 10780729563, 122812667755614
API = 'https://apis.roblox.com'
H = {'x-api-key': 'proxy-injected'}
ROOT = os.path.abspath('rbx')
MAINS = {'ClientMain': 'src/client/init.client.luau', 'ServerMain': 'src/server/init.server.luau', 'LoadMain': 'src/first/Loading.client.luau'}


def req(method, url, data=None, ctype=None):
    h = dict(H)
    if ctype:
        h['Content-Type'] = ctype
    r = urllib.request.Request(url, data=data, method=method, headers=h)
    with urllib.request.urlopen(r, timeout=300) as f:
        return json.loads(f.read() or b'{}')


tmp = tempfile.mkdtemp()
p = json.load(open('rbx/default.project.json'))


def fix(t):
    for v in t.values():
        if isinstance(v, dict):
            if '$path' in v:
                v['$path'] = os.path.join(ROOT, v['$path'])
            fix(v)


fix(p['tree'])
p['tree']['ServerStorage'] = {}
for n, f in MAINS.items():
    dst = os.path.join(tmp, n + '.luau')
    open(dst, 'w').write(open(os.path.join(ROOT, f)).read())
    p['tree']['ServerStorage'][n] = {'$path': dst}
pj = os.path.join(tmp, 'check.project.json')
json.dump(p, open(pj, 'w'))
out = os.path.join(tmp, 'check.rbxl')
subprocess.run(['/tmp/rojo/rojo', 'build', pj, '-o', out], check=True, capture_output=True)
v = req('POST', f'{API}/universes/v1/{U}/places/{PL}/versions?versionType=Saved', open(out, 'rb').read(), 'application/octet-stream')['versionNumber']
# 子モジュール（client / server / shared の ModuleScript）も全部 require して、文法エラーだけを拾う
script = '''local out = {}
local function try(m)
	local ok = pcall(require, m)
end
for _, n in {"ClientMain","ServerMain","LoadMain"} do
	task.spawn(try, game:GetService("ServerStorage")[n])
end
for _, root in { game:GetService("StarterPlayer").StarterPlayerScripts.Client, game:GetService("ServerScriptService").Server, game:GetService("ReplicatedStorage").Shared } do
	for _, m in root:GetDescendants() do
		if m:IsA("ModuleScript") then
			task.spawn(try, m)
		end
	end
end
task.wait(3)
return "done"'''
t = req('POST', f'{API}/cloud/v2/universes/{U}/places/{PL}/versions/{v}/luau-execution-session-tasks', json.dumps({'script': script, 'timeout': '90s'}).encode(), 'application/json')
path = t['path']
for _ in range(60):
    st = req('GET', f'{API}/cloud/v2/{path}')
    if st.get('state') not in ('PROCESSING', 'QUEUED'):
        break
    time.sleep(3)
logs = req('GET', f'{API}/cloud/v2/{path}/logs?view=STRUCTURED')
bad = []
for l in logs.get('luauExecutionSessionTaskLogs', []):
    for m in l.get('structuredMessages', []):
        msg = m.get('message', '')
        if m.get('messageType') == 'ERROR' and 'Requested module experienced' not in msg and 'is not a valid member' not in msg and 'attempt to index nil' not in msg and 'Infinite yield' not in msg:
            bad.append(msg.split('\n')[0])
syn = [b for b in bad if 'expected' in b or 'Expected' in b or 'Incomplete' in b or 'Out of' in b or 'syntax' in b.lower() or 'Malformed' in b]
print('saved version', v, '/', st.get('state'))
for b in bad:
    print(('!! ' if b in syn else '   ') + b[:300])
if syn:
    print('文法エラーあり')
    sys.exit(1)
print('OK（文法エラーなし）')
