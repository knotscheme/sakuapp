"""公開した場所の中で、本物の Roblox の部品を使ってサーバーと画面側を一緒に動かし、間違った設定名や実行時の誤りを探す。
入力・プレイヤー・通信だけ代役。つかい方: python3 tools/rbx_live.py <universe> <place> [touch]"""
import json, os, sys, time, urllib.request, urllib.error
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/rbx/src/'; U, P = sys.argv[1:3]; touch = 'true' if 'touch' in sys.argv else 'false'; weak = 'require(game.ReplicatedStorage.Shared.Config).boss.hp = 900\n' if 'weak' in sys.argv else ''
if 'musou' in sys.argv: weak += 'require(game.ReplicatedStorage.Shared.Config).musou.need = 5\n'
rd = lambda p: open(R+p).read().replace('--!strict', '')
mod = lambda k, p: f"SRC['{k}']=function(script,game,workspace,require,Instance)\n{rd(p)}\nend\n"
src = 'local SRC={}\n'+mod('World', 'server/World.luau')+mod('Server', 'server/Main.server.luau')+''.join(mod(k, os.path.normpath(f'client/{f}.luau')) for k, f in (('Loading', '../first/Loading.client'), ('Fx', 'Fx'), ('Hud', 'Hud'), ('Puppet', 'Puppet'), ('Client', 'Main.client')))+'local TOUCH='+touch+'\n'+weak+r'''
local out, errs, seen = {}, 0, {}
local function say(...) local t = {} for _, v in { ... } do t[#t + 1] = tostring(v) end out[#out + 1] = table.concat(t, " ") end
local function bad(e) errs += 1 e = tostring(e) if not seen[e] and errs < 400 then seen[e] = true say("✗", string.sub(e, 1, 700)) end end
game:GetService("ScriptContext").Error:Connect(function(m, st) bad(m .. "\n" .. st) end)
local G, W = game, workspace
local RS = G:GetService("ReplicatedStorage")
local function sig() local s = { l = {} } function s:Connect(f) s.l[f] = true return { Disconnect = function() s.l[f] = nil end } end function s.fire(...) for f in table.clone(s.l) do task.spawn(f, ...) end end return s end
local function proxy(real, over) return setmetatable({}, { __index = function(_, k) if over[k] ~= nil or k == "Character" then return over[k] end local v = real[k] if type(v) == "function" then return function(_, ...) return v(real, ...) end end return v end, __newindex = function(_, k, v) if over[k] ~= nil or k == "Character" then over[k] = v if k == "Character" and v then task.defer(over.CharacterAdded.fire, v) end else real[k] = v end end }) end
local folder = Instance.new("Folder") folder.Name = "bot"
local pg = Instance.new("Folder") pg.Name = "PlayerGui" pg.Parent = folder
local me = proxy(folder, { UserId = 1, CharacterAdded = sig(), Character = nil })
local rems = {}
local function remote() local r = { Parent = false, OnServerEvent = sig(), OnClientEvent = sig() } table.insert(rems, r)
	function r:FireServer(...) local a = table.pack(...) task.delay(0.05, function() r.OnServerEvent.fire(me, table.unpack(a, 1, a.n)) end) end
	function r:FireAllClients(...) local a = table.pack(...) task.delay(0.05, function() r.OnClientEvent.fire(table.unpack(a, 1, a.n)) end) end
	function r:FireClient(_, ...) r:FireAllClients(...) end return r end
local Inst = { new = function(c, p) if c == "RemoteEvent" then return remote() end return Instance.new(c, p) end }
local net = {} function net:WaitForChild(n) for _, r in rems do if r.Name == n then return r end end error("remote " .. n) end
local steps = {}
local uis = { TouchEnabled = TOUCH, MouseEnabled = not TOUCH, MouseBehavior = Enum.MouseBehavior.Default, MouseIconEnabled = true }
for _, n in { "InputBegan", "InputEnded", "InputChanged", "TouchMoved", "WindowFocusReleased" } do uis[n] = sig() end
local players = proxy(G:GetService("Players"), { LocalPlayer = me, PlayerAdded = sig(), PlayerRemoving = sig(), GetPlayers = function() return { me } end })
local svc = { Players = players, UserInputService = uis }
svc.RunService = proxy(G:GetService("RunService"), { RenderStepped = G:GetService("RunService").Heartbeat, BindToRenderStep = function(_, _, _, f) table.insert(steps, f) end })
svc.ReplicatedFirst = { WaitForChild = function(_, n) return G:GetService("ReplicatedFirst"):WaitForChild(n, 5) end, RemoveDefaultLoadingScreen = function() end }
svc.StarterGui = { SetCoreGuiEnabled = function() end }
svc.ContentProvider = { PreloadAsync = function() end }
svc.ReplicatedStorage = proxy(RS, { WaitForChild = function(_, n, t) if n == "Net" then return net end return RS:WaitForChild(n, t) end })
local g = { IsLoaded = function() return true end, GetService = function(_, n) return svc[n] or G:GetService(n) end }
local gs = { GetService = function(_, n) return n ~= "ReplicatedStorage" and svc[n] or G:GetService(n) end } -- サーバー側
local cache = {}
local par = setmetatable({ WaitForChild = function(_, n) return n end }, { __index = function(_, n) return n end })
local function req(m) if type(m) == "string" then if cache[m] == nil then cache[m] = SRC[m]({ Parent = par }, m == "World" and gs or g, W, req, Inst) end return cache[m] end return require(m) end
local cam = W.CurrentCamera
if not cam then say("カメラなし→作る") cam = Instance.new("Camera") cam.Parent = W W.CurrentCamera = cam end
local t0 = os.clock()
local function go(n) task.spawn(function() xpcall(function() SRC[n]({ Parent = par }, n == "Server" and gs or g, W, req, Inst) say(n, "開始", string.format("%.1f", os.clock() - t0)) end, function(e) bad(n .. ": " .. tostring(e) .. "\n" .. debug.traceback()) end) end) end
go("Server")
repeat task.wait(0.1) until RS:FindFirstChild("State") and RS:FindFirstChild("Models") and #rems >= 4 or os.clock() - t0 > 30
if not RS:FindFirstChild("State") then return table.concat(out, "\n") end
task.wait(0.5)
go("Loading")
go("Client")
local function key(k) uis.InputBegan.fire({ KeyCode = Enum.KeyCode[k], UserInputType = Enum.UserInputType.Keyboard, Position = Vector3.zero }, false) end
local function click(b) uis.InputBegan.fire({ KeyCode = Enum.KeyCode.Unknown, UserInputType = Enum.UserInputType["MouseButton" .. b], Position = Vector3.zero }, false) end
local C, Rules = require(RS.Shared.Config), require(RS.Shared.Rules)
local State = RS:FindFirstChild("State")
local phases, last, dt, cost, frames, worst, nextA, hits = {}, os.clock(), 1 / 60, 0, 0, 0, 0, 0
local Js = G:GetService("HttpService")
local clips, acts = {}, {}
me:GetAttributeChangedSignal("Clip"):Connect(function() local k = string.match(me:GetAttribute("Clip") or "", "^[^|]+") if k then acts[k] = (acts[k] or 0) + 1 end end)
while os.clock() - t0 < 60 do
	task.wait() local n = os.clock() dt = math.min(n - last, 0.1) last = n
	local ph = State:GetAttribute("Phase") if phases[#phases] ~= ph then table.insert(phases, ph) end
	local ch = me.Character local r = ch and ch:FindFirstChild("HumanoidRootPart")
	if r and ph then
		local s = State:GetAttribute("Plan")
		if s then local p = Js:JSONDecode(s) clips[p.clip] = true
			local x, z, _, e = Rules.pose(p, W:GetServerTimeNow(), require(RS.Shared.Motion.oni[p.clip]), C.M)
			local y = r.Position.Y local goal
			if ph == "fight" or ph == "purge" then goal = Vector3.new(x, y, z) local d = goal - r.Position if d.Magnitude < 1.6 * C.M then goal = nil end
			elseif r.Position.Z < -12 * C.M then goal = Vector3.new(0, y, 0) end
			if goal then r.CFrame += (goal - r.Position).Unit * math.min(12 * dt, (goal - r.Position).Magnitude) end
			if ph == "fight" and me:GetAttribute("HP") < 60 then me:SetAttribute("HP", 60) end
			if n > nextA and ph ~= "wait" and ph ~= "intro" then nextA = n + 0.2 local q = math.random(12) if ph == "purge" then click(1) elseif q == 1 then key("F") elseif q == 2 then key("Space") elseif q == 3 then click(2) elseif q == 4 then key("R") elseif q == 5 then key("T") elseif q == 6 then key("LeftShift") elseif q == 7 then key("E") else click(1) end
				if TOUCH then local h = cache.Hud if h then for _, b in { "attack", "heavy", "parry", "dodge", "musou" } do if h.press[b] and math.random() < 0.2 then h.press[b](true) h.press[b](false) end end end end end
		end
	end
	local a = os.clock() for _, f in steps do xpcall(f, function(e) bad("描画: " .. tostring(e) .. "\n" .. debug.traceback()) end, dt) end a = os.clock() - a
	if #steps > 0 then cost += a frames += 1 worst = math.max(worst, a) end
	if ph == "lose" and #phases > 6 then break end
end
if State:GetAttribute("Phase") then say("流れ", table.concat(phases, " → "), "ボス体力", State:GetAttribute("HP"), "/", State:GetAttribute("MaxHP")) end
local cl = {} for k in clips do table.insert(cl, k) end say("鬼の動き", table.concat(cl, " ")) local al = {} for k, v in acts do table.insert(al, k .. v) end say("自分の技", table.concat(al, " "))
say("1コマの計算", string.format("平均 %.2fms 最悪 %.1fms コマ数 %d", cost / math.max(1, frames) * 1000, worst * 1000, frames))
local gui = pg:FindFirstChild("Magagari") say("画面の部品", gui and #gui:GetDescendants())
say("ロード画面が残っているか", pg:FindFirstChild("Loading") ~= nil)
say("誤り", errs)
return table.concat(out, "\n")
'''


def req(m, url, body=None):
    r = urllib.request.Request(url, data=body, method=m, headers={'x-api-key': 'set-by-proxy', 'Content-Type': 'application/json'})
    try:
        with urllib.request.urlopen(r, timeout=120) as f: return json.loads(f.read() or b'{}')
    except urllib.error.HTTPError as e: raise SystemExit(f'{e.code} {e.read()[:500]!r}')


A = 'https://apis.roblox.com/cloud/v2/'
t = req('POST', f'{A}universes/{U}/places/{P}/luau-execution-session-tasks', json.dumps({'script': src, 'timeout': '240s'}).encode()); path = t['path']
while t.get('state') not in ('COMPLETE', 'FAILED', 'CANCELLED'): time.sleep(3); t = req('GET', f'{A}{path}?view=BASIC')
print(t['state'], t.get('error', '')); [print(v) for v in (t.get('output') or {}).get('results', [])]
seen = set()
for l in req('GET', f'{A}{path}/logs?view=FLAT').get('luauExecutionSessionTaskLogs', []):
    for m in l.get('messages', []):
        if m[:200] not in seen and len(seen) < 25: seen.add(m[:200]); print('LOG', m[:500])
