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


# 1) 同じファイルの中で、同じ名前の関数を2回作っていないか（あとの方が前のを上書きしてしまう）
import re, glob
dups = []
for f in glob.glob(os.path.join(ROOT, 'src', '**', '*.luau'), recursive=True):
    seen = {}
    for i, line in enumerate(open(f), 1):
        m = re.match(r'^function ([A-Za-z_][\w]*)[.:]([A-Za-z_]\w*)\s*\(', line) or re.match(r'^([A-Za-z_]\w*)\.([A-Za-z_]\w*)\s*=\s*function\b', line)
        if m:
            k = m.group(1) + '.' + m.group(2)
            if k in seen:
                dups.append(f'{os.path.relpath(f, ROOT)}:{i} {k}（{seen[k]}行目と同じ名前）')
            seen.setdefault(k, i)
# Battle.onEnd = function(_b) end のような「あとで差しかえる前提の初期値」は、init 側で上書きするので対象外（同じファイル内の重複だけ見る）
if dups:
    print('同じ名前の関数が2つあります（上書きされます）:')
    for d in dups:
        print('!! ' + d)
    sys.exit(1)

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
# 3) バトルの試運転：ストーリー・ダンジョンを 1・3・6人で、サーバーのコードのまま動かす。エラー・途中で勝手に終わる・作れない、があれば止める
smoke = """local SSS = game:GetService("ServerScriptService")
local Battle = require(SSS.Server.Battle)
local PD = require(SSS.Server.PlayerData)
Battle.step = function() end
Battle.onFinish = function() end
Battle.send = function() end
local out = {}
local cur = nil
local L0 = Battle.leave
Battle.leave = function(self, plr)
	if self == cur and not self.over then
		table.insert(out, "!! 途中で抜けた: " .. self.tag .. " t=" .. string.format("%.1f", self.t) .. " " .. debug.traceback())
	end
	return L0(self, plr)
end
local function run(n, cfg, tag, secs)
	local members = {}
	for i = 1, n do
		local p = PD.default()
		p.lv = 60
		p.tut = 99
		p.auto = { on = true, af = "next" }
		local ids = { "slime_Grass", "wolf_Fire", "turtle_Water", "griffin_Light", "slime_Grass" }
		p.mons = {}
		p.party = {}
		for k, id in ids do
			table.insert(p.mons, { uid = k, id = id, lv = 60, rank = 3 })
			table.insert(p.party, k)
		end
		table.insert(members, { plr = { UserId = 9000 + i, Name = "t" .. i, DisplayName = "t" .. i }, prof = p })
	end
	local ok, b = xpcall(Battle.new, debug.traceback, members, cfg)
	if not ok then
		table.insert(out, "!! 作れない: " .. tag .. " " .. tostring(b))
		return
	end
	b.tag = tag
	cur = b
	for f = 1, secs * 30 do
		local ok2, er = xpcall(b.stepOne, debug.traceback, b, 1 / 30)
		if not ok2 then
			table.insert(out, "!! エラー: " .. tag .. " t=" .. string.format("%.1f", b.t) .. " " .. tostring(er))
			break
		end
		if f % 3 == 0 then
			local ok3, er3 = xpcall(b.snapshot, debug.traceback, b)
			if not ok3 then
				table.insert(out, "!! snapshot: " .. tag .. " " .. tostring(er3))
				break
			end
			b.fxl = {}
		end
		if b.over then
			break
		end
	end
	cur = nil
	for _, a in table.clone(b.order) do
		pcall(L0, b, a.plr)
	end
end
for _, n in { 1, 3, 6 } do
	for _, cs in { { 1, 1 }, { 1, 7 }, { 2, 1 }, { 4, 7 }, { 6, 2 }, { 7, 7 } } do
		run(n, { d = 1, diff = "Normal", story = { ch = cs[1], st = cs[2] } }, n .. "人 " .. cs[1] .. "-" .. cs[2], 40)
	end
	run(n, { d = 1, diff = "Normal" }, n .. "人 ダンジョン", 40)
end
return table.concat(out, "\\n")"""
t2 = req('POST', f'{API}/cloud/v2/universes/{U}/places/{PL}/versions/{v}/luau-execution-session-tasks', json.dumps({'script': smoke, 'timeout': '240s'}).encode(), 'application/json')
for _ in range(120):
    st2 = req('GET', f"{API}/cloud/v2/{t2['path']}")
    if st2.get('state') not in ('PROCESSING', 'QUEUED'):
        break
    time.sleep(3)
res2 = ((st2.get('output') or {}).get('results') or [''])[0] if st2.get('state') == 'COMPLETE' else str(st2.get('error'))
if st2.get('state') != 'COMPLETE' or '!!' in (res2 or ''):
    print('バトルの試運転でエラー:')
    print((res2 or '')[:3000])
    sys.exit(1)
print('バトル試運転 OK（ストーリー・ダンジョン × 1/3/6人）')
print('OK（文法エラーなし）')
