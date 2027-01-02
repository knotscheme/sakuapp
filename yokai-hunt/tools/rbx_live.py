"""公開した場所の中で、本物の Roblox の部品を使ってサーバーと画面側を一緒に動かし、間違った設定名や実行時の誤りを探す。
入力・プレイヤー・通信だけ代役。つかい方: python3 tools/rbx_live.py <universe> <place> [touch]"""
import json, os, re, sys, time, urllib.request, urllib.error
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/rbx/src/'; U, P = sys.argv[1:3]; touch = 'true' if 'touch' in sys.argv else 'false'; weak = 'require(game.ReplicatedStorage.Shared.Config).boss.hp = 900\n' if 'weak' in sys.argv else ''
if 'musou' in sys.argv: weak += 'require(game.ReplicatedStorage.Shared.Config).musou.need = 5\n'
tail = lambda l: (lambda m: l[:m.start()] if m and l[:m.start()].count('"') % 2 == 0 and l[:m.start()].count("'") % 2 == 0 and l[:m.start()].count('`') % 2 == 0 else l)(re.search(r'\s+--(?!\[)[^"\'`]*$', l))      # 行の後ろの注釈
rd = lambda p: re.sub(r'(?m)^\t+(?=\S)', '', re.sub(r'(?m)^\t*--(?!\[).*$', '', '\n'.join(tail(l) for l in open(R+p).read().split('\n'))))      # 字下げと注釈の行を落として、送れる大きさに収める（行の番号は変わらない）
def slim(t):      # 送れる大きさ（1MB）に収める：字句の間の要らない空白と注釈だけを詰める。文字列には触らない
    T = re.findall(r'--\[(=*)\[.*?\]\1\]|(--[^\n]*)|(\[(=*)\[.*?\]\4\]|"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'|`(?:\\.|[^`\\])*`)|(\n)|([ \t\r]+)|(\w+|[^\w\s])', t, re.S); o = []; gap = ''
    for m in T:
        s_, nl, sp, w = m[2], m[4], m[5], m[6]
        if nl: gap = '\n'; continue
        if not (s_ or w): gap = gap or ' '; continue
        k = s_ or w
        if gap == '\n': o.append('\n')
        elif gap and o and ((o[-1][-1].isalnum() or o[-1][-1] == '_') and (k[0].isalnum() or k[0] in '_.') or o[-1][-1]+k[0] in ('--', '[[', '..', '[=', '<<', '>>', '==', '>=') or o[-1][-1] == '.' and k[0].isdigit()): o.append(' ')
        o.append(k); gap = ''
    return ''.join(o)+'\n'
SHORT = """Vector3.new Color3.fromRGB UDim2.fromScale Vector2.new UDim2.fromOffset NumberRange.new task.delay table.insert CFrame.new CFrame.Angles math.random math.min Vector3.yAxis NumberSequence.new math.clamp ColorSequence.new UDim2.new os.clock math.max math.sin task.wait Vector3.zero TweenInfo.new task.spawn Color3.new CFrame.lookAt math.cos table.find math.abs math.floor CFrame.identity math.pi math.rad Enum.EasingDirection Enum.EasingStyle Enum.ParticleOrientation.VelocityParallel Enum.Material Enum.ZIndexBehavior Enum.KeyCode""".split()      # よく出る長い呼び名は、頭で短い名に置く
def alias(t):      # 文字列の中は触らない
    q = re.compile(r'(\[(=*)\[.*?\]\2\]|"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'|`(?:\\.|[^`\\])*`)|(?<![\w.:])('+'|'.join(re.escape(k) for k in sorted(SHORT, key=len, reverse=True))+r')(?!\w)', re.S)
    return ''.join(f'local Q{i}={k} ' for i, k in enumerate(SHORT))+q.sub(lambda m: m[1] or f'Q{SHORT.index(m[3])}', t)
ch = next((a[3:] for a in sys.argv if a.startswith('ch=')), '1')      # ch=2 で二章。ほかの章の仕掛けは送らない（大きさのため）
mod = lambda k, p: '' if re.fullmatch(r'Quest\d+', k) and k[5:] != ch else slim(f"SRC['{k}']=function(script,game,workspace,require,Instance)\n{rd(p)}\nend\n")
if 'weak' in sys.argv and ch == '20': weak += 'require(game.ReplicatedStorage.Shared.Config).mobs.shishi.hp = 60\n'
if 'weak' in sys.argv: weak += 'for _, k in { "tengu", "ushioni", "jorogumo", "honeonna", "yanushi", "gashadokuro" } do require(game.ReplicatedStorage.Shared.Config).mobs[k].hp = 900 end\n'
if ch == '7': weak = 'require(game.ReplicatedStorage.Shared.Config).ch7 = true\n'+weak+('for _, k in { "umibozu", "isonade", "bakegani" } do require(game.ReplicatedStorage.Shared.Config).mobs[k].hp = 900 end\n' if 'weak' in sys.argv else '')      # 七章は隠してあるので、検査の中だけで立てる（公開中の物は変わらない）
blade = next((a[6:] for a in sys.argv if a.startswith('blade=')), '')      # blade=刀 で持ち替えて試す
src = f'local BLADE="{blade}"\nlocal RES=nil local SRC={{}}\n'+mod('World', 'server/World.luau')+mod('SMobs', 'server/Mobs.luau')+mod('Chapter', 'server/Chapter.luau')+mod('Server', 'server/Main.server.luau')+mod('SVillage', 'server/Village.luau')+mod('Body', 'server/Body.luau')+mod('Travel', 'server/Travel.luau')+mod('Save', 'server/Save.luau')+mod('Codes', 'server/Codes.luau')+mod('Back', 'server/Back.luau')+mod('STalk', 'server/Talk.luau')+mod('STrade', 'server/Trade.luau')+mod('Quest', 'server/Quest.luau')+mod('Loading', 'first/Loading.client.luau')+mod('Client', 'client/Main.client.luau')+''.join(mod(f[:-5], 'client/'+f) for f in sorted(os.listdir(R+'client')) if f != 'Main.client.luau')+'local BOT=(function()\n'+re.sub(r'^--.*\n', '', open(R+'../tests/bot.luau').read())+'\nend)()\nlocal CH='+ch+' '+'local FROM="'+next((a[5:] for a in sys.argv if a.startswith('from=')), '')+'" '+'local FILM='+next((a[5:] for a in sys.argv if a.startswith('film=')), '0')+' local TRIAL='+('true' if 'trial' in sys.argv else 'false')+' local TOWN='+('true' if 'town' in sys.argv else 'false')+' local TOUCH='+touch+' local SKIP='+('true' if 'skip' in sys.argv else 'false')+'\n'+weak+r'''
local PLACED = {} local out, errs, seen = {}, 0, {}
local function say(...) local t = {} for _, v in { ... } do t[#t + 1] = tostring(v) end out[#out + 1] = table.concat(t, " ") end
local function bad(e) errs += 1 e = tostring(e) if not seen[e] and errs < 400 then seen[e] = true say("✗", string.sub(e, 1, 700)) end end
game:GetService("ScriptContext").Error:Connect(function(m, st) bad(m .. "\n" .. st) end)
local G, W = game, workspace
local RS = G:GetService("ReplicatedStorage")
local function sig() local s = { l = {} } function s:Connect(f) s.l[f] = true return { Disconnect = function() s.l[f] = nil end } end function s.fire(...) for f in table.clone(s.l) do task.spawn(f, ...) end end return s end
local function proxy(real, over) return setmetatable({}, { __index = function(_, k) if over[k] ~= nil or k == "Character" then return over[k] end local v = real[k] if type(v) == "function" then return function(_, ...) return v(real, ...) end end return v end, __newindex = function(_, k, v) if over[k] ~= nil or k == "Character" then over[k] = v if k == "Character" and v then task.defer(over.CharacterAdded.fire, v) end else real[k] = v end end }) end
local folder = Instance.new("Folder") folder.Name = "bot" folder.Parent = game:GetService("ServerStorage")
local pg = Instance.new("Folder") pg.Name = "PlayerGui" pg.Parent = folder
local me = proxy(folder, { UserId = 1, DisplayName = "bot", LocaleId = "ja-jp", CharacterAdded = sig(), Character = nil, GetJoinData = function() return { SourcePlaceId = game.PlaceId, TeleportData = CH > 1 and { chapter = ({ "yakusoku", "iginashi", "futarizen", "itonoie", "shiranuga", "uranosato", "wasurehama", [20] = "raid_shishi" })[CH], party = 1 } or nil } end })
local rems = {}
local function remote() local r = { Parent = false, OnServerEvent = sig(), OnClientEvent = sig() } table.insert(rems, r)
	function r:FireServer(...) local a = table.pack(...) task.delay(0.05, function() r.OnServerEvent.fire(me, table.unpack(a, 1, a.n)) end) end
	function r:FireAllClients(...) local a = table.pack(...) task.delay(0.05, function() r.OnClientEvent.fire(table.unpack(a, 1, a.n)) end) end
	function r:FireClient(_, ...) r:FireAllClients(...) end return r end
local Inst = { new = function(c, p) if c == "RemoteEvent" then return remote() end return Instance.new(c, p) end }
local net = {} function net:WaitForChild(n) for _, r in rems do if r.Name == n then return r end end error("remote " .. n) end
local steps = {}
local uis = { TouchEnabled = TOUCH, MouseEnabled = not TOUCH, MouseBehavior = Enum.MouseBehavior.Default, MouseIconEnabled = true }
for _, n in { "InputBegan", "InputEnded", "InputChanged", "TouchMoved", "TouchStarted", "TouchEnded", "WindowFocusReleased" } do uis[n] = sig() end
local players = proxy(G:GetService("Players"), { LocalPlayer = me, PlayerAdded = sig(), PlayerRemoving = sig(), GetPlayers = function() return { me } end })
local svc = { Players = players, UserInputService = uis }
svc.RunService = proxy(G:GetService("RunService"), { RenderStepped = G:GetService("RunService").Heartbeat, BindToRenderStep = function(_, _, _, f) table.insert(steps, f) end })
svc.ReplicatedFirst = { WaitForChild = function(_, n) return G:GetService("ReplicatedFirst"):WaitForChild(n, 5) end, RemoveDefaultLoadingScreen = function() end }
svc.StarterGui = { SetCoreGuiEnabled = function() end }
svc.ContentProvider = { PreloadAsync = function() end }
svc.ReplicatedStorage = proxy(RS, { WaitForChild = function(_, n, t) if n == "Net" then return net end return RS:WaitForChild(n, t) end })
local vault, trips = {}, 0
svc.DataStoreService = { GetDataStore = function() return { GetAsync = function(_, k) return vault[k] end, UpdateAsync = function(_, k, f) vault[k] = f(vault[k]) end } end }
svc.MemoryStoreService = { GetHashMap = function() local m = {} return { GetAsync = function(_, k) return m[k] end, SetAsync = function(_, k, v) m[k] = v end, RemoveAsync = function(_, k) m[k] = nil end } end, GetSortedMap = function() return { SetAsync = function() end } end }
svc.TeleportService = { TeleportInitFailed = sig(), TeleportAsync = function(_, p, l, o) trips += 1 say("移動", #l, o.ShouldReserveServer) end }
local g = { IsLoaded = function() return true end, GetService = function(_, n) return svc[n] or G:GetService(n) end }
local gs = { PlaceId = game.PlaceId, PrivateServerId = TOWN and "" or "x", PrivateServerOwnerId = 0, BindToClose = function() end, GetService = function(_, n) return n ~= "ReplicatedStorage" and svc[n] or G:GetService(n) end } -- サーバー側
local cache = {}
local par = setmetatable({ WaitForChild = function(_, n) return n end }, { __index = function(_, n) return n end })
local ours = { World = 1, SMobs = 1, Chapter = 1, SVillage = 1, Body = 1, Travel = 1, Save = 1, Codes = 1, Back = 1, STalk = 1, STrade = 1, Server = 1, Quest = 1 }
local spar = setmetatable({}, { __index = function(_, n) return n == "Mobs" and "SMobs" or n == "Village" and "SVillage" or (n == "Talk" or n == "Trade") and "S" .. n or n end })
local function req(m) if type(m) == "string" then if cache[m] == nil then cache[m] = SRC[m]({ Parent = ours[m] and spar or par }, ours[m] and gs or g, W, req, Inst) end return cache[m] end return require(m) end
local cam = W.CurrentCamera
if not cam then say("カメラなし→作る") cam = Instance.new("Camera") cam.Parent = W W.CurrentCamera = cam end
local t0 = os.clock()
local function go(n) task.spawn(function() xpcall(function() SRC[n]({ Parent = n == "Server" and spar or par }, n == "Server" and gs or g, W, req, Inst) say(n, "開始", string.format("%.1f", os.clock() - t0)) end, function(e) bad(n .. ": " .. tostring(e) .. "\n" .. debug.traceback()) end) end) end
go("Server")
repeat task.wait(0.1) until RS:FindFirstChild("State") and RS:FindFirstChild("Models") and #rems >= 4 or os.clock() - t0 > 30
if not RS:FindFirstChild("State") then return table.concat(out, "\n") end
task.wait(0.5)
if CH > 1 then local M_ = {} for _, p in W.Map:GetDescendants() do M_[p.Name] = true end PLACED = M_ end
go("Loading")
go("Client")
local function key(k) uis.InputBegan.fire({ KeyCode = Enum.KeyCode[k], UserInputType = Enum.UserInputType.Keyboard, Position = Vector3.zero }, false) end
local function click(b) local i = { KeyCode = Enum.KeyCode.Unknown, UserInputType = Enum.UserInputType["MouseButton" .. b], Position = Vector3.zero } uis.InputBegan.fire(i, false) task.delay(math.random() < 0.15 and 1.5 or 0.05, function() uis.InputEnded.fire(i, false) end) end
local C, Rules = require(RS.Shared.Config), require(RS.Shared.Rules)
local State = RS:FindFirstChild("State")
local phases, last, dt, cost, frames, worst, nextA, hits = {}, os.clock(), 1 / 60, 0, 0, 0, 0, 0
local Js = G:GetService("HttpService")
local nextR, wrongSeat, nameN = 0, true, 0
local clips, acts, steps_, kinds, skipped, nextL = {}, {}, {}, {}, false, 0
local function at(x, z, y) return Vector3.new(-x * C.M, y, z * C.M) end
me:GetAttributeChangedSignal("Clip"):Connect(function() local k = string.match(me:GetAttribute("Clip") or "", "^[^|]+") if k then acts[k] = (acts[k] or 0) + 1 end end)
if TOWN then
	local V, Y = require(RS.Shared.Village), require(RS.Shared.Yokai)
	local function run(sec, goal) local a = os.clock() while os.clock() - a < sec do task.wait() local n = os.clock() dt = math.min(n - last, 0.1) last = n
		local r = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		if r and goal then r.CFrame = CFrame.new(-goal[1] * C.M, 2.9, goal[2] * C.M) end
		local b = os.clock() for _, f in steps do xpcall(f, function(e) bad("描画: " .. tostring(e) .. "\n" .. debug.traceback()) end, dt) end b = os.clock() - b
		if #steps > 0 then cost += b frames += 1 worst = math.max(worst, b) end end end
	run(14) say("スタート画面", cache.Title.want, cache.Title.on, "歩けない", cache.Hud.choosing())
	if cache.Title.on then cache.Title.go() local g0 = os.clock() run(2) say("ロード画面", not cache.After.on) for _ = 1, 24 do if not cache.After.on then run(0.5) end end say("ロード画面の長さ", os.clock() - g0) run(1) say("始まりの映像", cache.After.on) run(26) local n_ = 0 for _, m in W:GetDescendants() do if m:IsA("Model") and m:FindFirstChild("Hips", true) then n_ += 1 end end run(18) say("映像の後", cache.After.on, me:GetAttribute("Start")) cache.After.skip() run(2) end
	run(4) say("里", State:GetAttribute("Mode"), State:GetAttribute("Phase"), "動ける", me.Character and not me.Character.HumanoidRootPart.Anchored, "模型", #RS.Models:GetChildren(), "置いた物", #W.Map:GetChildren())
	local miss = {} for n in V.mesh do if not W.Map:FindFirstChild(n) and not (RS.Models:FindFirstChild("Bits") and RS.Models.Bits:FindFirstChild(n)) then table.insert(miss, n) end end say("届いていない部品", table.concat(miss, " "))
	if FILM > 0 then -- 書き物から、章の映像を見直す
		me:SetAttribute("Cleared", "yakusoku,iginashi,futarizen") run(1) local To, Re, L = cache.Tome, cache.Replay, G:GetService("Lighting") local was = { L.ClockTime, L.Brightness }
		for _, n in FILM == 9 and { 2, 3, 4 } or { FILM } do To.open(true) run(0.5) To.read(n, 1) run(0.5) say("頁", n, To.at()) To.watch() local t0 = os.clock()
			while not cache.After.on and os.clock() - t0 < 50 do run(0.5) end say("映像", cache.After.on, string.format("%.1f秒", os.clock() - t0), "部品", W:FindFirstChild("Scene") and #W.Scene:GetChildren(), "章", cache.Way and require(RS.Shared.Stage).n) run(6)
			local cam = W.CurrentCamera.CFrame.Position say("カメラ", cam, "人", #RS.Models:GetChildren()) local k = 0 while Re.on and k < 6 do cache.After.skip() run(1.5) k += 1 end
			say("戻る", not Re.on, To.at(), "里", W:FindFirstChild("Map") ~= nil, "舞台の残り", W:FindFirstChild("Scene") ~= nil, L.ClockTime == was[1], L.Brightness == was[2], "動ける", not me.Character.HumanoidRootPart.Anchored) cache.Tome.shut() run(0.5) end
		return table.concat(out, "\n") end
	if TRIAL then -- 試し斬りだけを見る（BLADE の刀で、通し）
		me:SetAttribute("Loaded", true) local Tr = cache.Trial local seen = {} cache.Gear.open("forge") cache.Gear.pick(table.find(require(RS.Shared.Forge).swordOrder, BLADE) or 1) cache.Gear.try()
		local a, cut = os.clock(), false while os.clock() - a < 40 do run(0.1) local c = Tr.now() if not c or not c.all then break end if c.step then seen[c.step.k] = true end cut = cut or c.dummy.cut ~= nil end
		local c = Tr.now() local top = c and c.dummy.top[1] local s_ = "" for k in seen do s_ ..= k .. " " end
		say("試し斬り", BLADE, "見せ場", s_, "割れた", cut, "藁人形の部品", c and #c.dummy.top + #c.dummy.low, "質感", top and top.p:FindFirstChildOfClass("SurfaceAppearance") ~= nil, string.format("%.1f秒", os.clock() - a), "上半分の高さ", top and (top.p.Position.Y / C.M)) cache.Trial.close() say("閉じて戻る", not Tr.on, cache.Hud.choosing()) cache.Gear.open(nil) end
	if not TRIAL then for n, q in V.npc do run(1.2, { q[1] + 1.2, q[2] + 1 }) cache.Hud.press.look(true) run(1.2) cache.Hud.press.look(true) run(0.6) end
	for _, k in Y.order do cache.Movie.play(k, cache.Book.stage()) run(5) say("映像", k, cache.Movie.on) cache.Movie.skip() end
	me:SetAttribute("Seen", "gaki") cache.Book.open(true) run(0.5) cache.Book.open(false)
	local swN = 0 for _, q in RS.Models.Swords:GetChildren() do swN += 1 if not q:FindFirstChildOfClass("SurfaceAppearance") then bad("質感が無い " .. q.Name) end end say("刀の部品", swN)
	me:SetAttribute("Mat", '{"kami":40,"tama":60,"ke":9,"kama":4}') me:SetAttribute("Loaded", true) cache.Gear.open("forge") run(0.5) for i = 1, 10 do cache.Gear.pick(i) run(0.1) end cache.Gear.forged("tsujikaze", 0) run(3.5) cache.Gear.key() cache.Gear.open(nil) cache.Gear.open("kit") run(0.5) cache.Gear.open(nil)
	for _, k in require(RS.Shared.Forge).swordOrder do me:SetAttribute("Blade", k) run(0.4) end me:SetAttribute("Blade", "mumei")
	xpcall(function() cache.Hud.menu(nil) cache.Gear.open(nil) me:SetAttribute("Cleared", "yakusoku") local g_ = require(RS.Shared.Village).raid.gate cache.Depart.open(function() end, 20) run(1, g_) say("討伐の門出", pg:FindFirstChild("Depart") and pg.Depart.Enabled) cache.Depart.close() net:WaitForChild("Act"):FireServer("gate", "make", "raid_shishi", 1) run(1.5, g_) say("討伐の部屋", State:GetAttribute("Rooms"), "画面", cache.Hud.meet) net:WaitForChild("Act"):FireServer("gate", "leave") run(1, g_) end, function(e) bad("討伐: " .. tostring(e) .. debug.traceback()) end)
	xpcall(function() cache.Hud.menu(nil) cache.Gear.open(nil) run(1, V.gate) local act = net:WaitForChild("Act") act:FireServer("gate", "make", "yakusoku") run(1, V.gate) say("部屋", State:GetAttribute("Rooms"), "画面", cache.Hud.meet) act:FireServer("stamp", 1) act:FireServer("option", "s1", "こっちだぞ") run(1, V.gate) say("言葉", me:GetAttribute("Say")) act:FireServer("gate", "leave") run(1, V.gate) cache.Option.open(true) run(0.5) cache.Option.open(false) cache.Gear.open("kit") run(0.5) cache.Gear.open(nil) run(1, V.gate) cache.Hud.press.look(true) run(0.5) say("門の画面", cache.Hud.choosing()) say("選べた", cache.Hud.pick(1)) run(0.2) cache.Hud.pick(1) run(0.6) cache.Hud.menu(nil) say("一人で行く", cache.Hud.choosing(), cache.Hud.pick(1)) run(4) local r = me.Character.HumanoidRootPart say("移動した回数", trips, "旅立ち", me:GetAttribute("Going"), "門まで", (Vector3.new(r.Position.X, 0, r.Position.Z) - Vector3.new(-V.gate[1] * C.M, 0, V.gate[2] * C.M)).Magnitude / C.M, r.Position, "部屋", State:GetAttribute("Rooms")) end, function(e) bad(tostring(e) .. debug.traceback()) end) end
end
if CH > 1 and BLADE ~= "" then task.spawn(function() while task.wait(0.1) do if me:GetAttribute("Blade") ~= BLADE then me:SetAttribute("Blade", BLADE) me:SetAttribute("BladeLv", 1) if BLADE == "pc" then me:SetAttribute("Skin", "kaihatsu") end end end end) end
if CH > 1 then
	local Stage = require(RS.Shared.Stage) local M = C.M
	repeat task.wait() for _, f in steps do xpcall(f, function(e) bad("描画: " .. tostring(e) .. "\n" .. debug.traceback()) end, 1 / 60) end until os.clock() - t0 > 14
	say("章", State:GetAttribute("Chapter"), "模型", #RS.Models:GetChildren(), "置いた物", #W.Map:GetChildren(), "段", State:GetAttribute("Step"))
	local miss = {} for n in Stage.data.mesh or {} do if not PLACED[n] and not (RS.Models:FindFirstChild("Bits") and RS.Models.Bits:FindFirstChild(n)) then table.insert(miss, n) end end say("届いていない部品", table.concat(miss, " "))
	local bot = BOT({ Stage = Stage, Umi = CH == 7 and require(RS.Shared.Umi) or nil, server = function() return W:GetServerTimeNow() end, Rules = Rules, C = C, State = State, player = me, Hud = cache.Hud, Note = cache.Note, key = key, now = function() return os.clock() - t0 end, name = function(a) net:WaitForChild("Act"):FireServer("name", a) end })
	local FELL = nil local step0, stuck, nextAct, planned, downs, wasDown, act = "", {}, 0, {}, 0, false, 0
	if FROM ~= "" then local Ch, F, T = cache.Chapter, FROM, W:GetServerTimeNow() local all = CH == 2 and "form,diary,diary2,brush" or "form,anvil,drawing"
		if CH == 2 and (F == "name" or F == "last" or F == "crows" or F == "seat") then State:SetAttribute("Pond", true) State:SetAttribute("PondAt", T - 60) State:SetAttribute("Bell", 2) State:SetAttribute("BellAt", T - 60) if F ~= "crows" and F ~= "seat" then all ..= ",bell,voice" end end
		if CH == 3 then local low = F == "bells" or F == "name" or F == "last" State:SetAttribute("Crank", 2) State:SetAttribute("WaterAt", T - 60) State:SetAttribute("Water", low and "low" or "mid") if F == "name" or F == "last" then all ..= ",song" end end
		State:SetAttribute("Clues", all) Ch.set(F) local px, py = Ch.spot() me.Character.HumanoidRootPart.CFrame = CFrame.new(-px * M, Stage.h(py) * M + 3, py * M) say("途中から", F) end
	while os.clock() - t0 < 135 do
		task.wait() local n = os.clock() dt = math.min(n - last, 0.1) last = n
		local ph, step = State:GetAttribute("Phase"), State:GetAttribute("Step") if phases[#phases] ~= ph then table.insert(phases, ph) end
		if step ~= step0 then step0 = step table.insert(steps_, step .. math.floor(n - t0)) end
		local r = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		if r and (ph == "path" or ph == "boss" or ph == "fight" or ph == "purge") then
			local x, y = -r.Position.X / M, r.Position.Z / M local m, md, mp, mx, my = nil, 1e9, nil, 0, 0
			for _, o in State:GetChildren() do if o.Name == "Mob" and not o:GetAttribute("Dead") then local q = Js:JSONDecode(o:GetAttribute("Plan")) kinds[o:GetAttribute("Kind") .. "/" .. q.clip] = true
				local a, b = Rules.pose(q, W:GetServerTimeNow(), require(RS.Shared.Motion[o:GetAttribute("Kind") == "kage" and "jorogumo" or o:GetAttribute("Kind")][q.clip]), M) local d = math.sqrt((-a / M - x) ^ 2 + (b / M - y) ^ 2) if d < md then m, md, mp, mx, my = o, d, q, -a / M, b / M end end end
			if m and CH == 20 then local l = cache.Mobs.list[m] if l and l.top then local q, w = cache.Mobs.lion.reach(l, r.Position) mx, my = -q.X / M, q.Z / M md = math.sqrt((mx - x) ^ 2 + (my - y) ^ 2) - w + 1
				local f = m:GetAttribute("Felled") == true if f ~= FELL then FELL = f say(f and "崩れた" or "立っている", math.floor(n - t0), "残り", m:GetAttribute("HP"), "/", m:GetAttribute("Max"), "描いた骨", l.top ~= nil) end end end
			local goal
			if m and m:GetAttribute("Air") then goal = bot.high(x, y)
			elseif m then if md > (C.mobs[m:GetAttribute("Kind")].big and 2.5 or 1.7) then goal = { mx, my } end
				local at_ = mp.attack and C.mobs[m:GetAttribute("Kind")].attacks[mp.attack] local e = W:GetServerTimeNow() - (mp.t or 0)
				if at_ and not planned[mp.id] and e > at_.hits[1].from - 0.14 and md < 4 then planned[mp.id] = true key(at_.hits[1].parry and "F" or "Space") nextAct = n + 0.4 end
				if md < 3.2 and n > nextAct then nextAct = n + 0.15 if (me:GetAttribute("Jinki") or 0) >= 100 then key("E") else click(math.random() < 0.08 and 2 or 1) end end
				if step == "purge" and md < 2.6 and n > act then act = n + 0.6 click(1) end
			else goal = bot.go(x, y) end
			if goal and not me:GetAttribute("Down") then local ux, uy = bot.way(x, y, goal[1], goal[2])
				if ux ~= 0 or uy ~= 0 then local v = (m and 5 or 9) * dt x, y = x + ux * v, y + uy * v r.CFrame = CFrame.new(-x * M, Stage.h(y) * M + 2.9, y * M) * r.CFrame.Rotation r.AssemblyLinearVelocity = Vector3.zero end
				if bot.stuck and not stuck[bot.stuck] then stuck[bot.stuck] = true say("道", bot.stuck) end end
			if (me:GetAttribute("HP") or 100) < 50 and not me:GetAttribute("Down") then me:SetAttribute("HP", 90) end
			if me:GetAttribute("Down") ~= wasDown then wasDown = me:GetAttribute("Down") if wasDown then downs += 1 end end
		elseif ph == "win" then
			local g = pg:FindFirstChild("Result") if g and g.Enabled and not RES then RES = n say("結果の画面", math.floor(n - t0)) end
			if RES and RES > 0 and n > RES + 2 then RES += 1 cache.Result.go() if cache.After.on then RES = -1 say("続きの場面", math.floor(n - t0)) end end
			if RES == -1 and trips > 0 then say("里へ帰った", math.floor(n - t0)) break end
		end
		local a = os.clock() for _, f in steps do xpcall(f, function(e) bad("描画: " .. tostring(e) .. "\n" .. debug.traceback()) end, dt) end a = os.clock() - a
		if #steps > 0 then cost += a frames += 1 worst = math.max(worst, a) end
	end
	say("帰り", trips, cache.After and cache.After.on, "Leave", State:GetAttribute("Leave"), "LeaveAt", (State:GetAttribute("LeaveAt") or 0) - W:GetServerTimeNow(), "Going", me:GetAttribute("Going"), "HP", me:GetAttribute("HP")) say("倒れた", downs, "手がかり", State:GetAttribute("Clues"))
end
while not TOWN and CH == 1 and os.clock() - t0 < 75 do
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
			if ph == "path" then
				local step = State:GetAttribute("Step") if steps_[#steps_] ~= step then table.insert(steps_, step) end
				if FROM ~= "" and not SKIP and n - t0 > 5 and not skipped then skipped = true local Ch, spot = cache.Chapter, C.path[FROM] Ch.stop() Ch.step = FROM State:SetAttribute("Fork", 3) State:SetAttribute("Step", FROM) if cache.World.gate then cache.World.gate(FROM) end r.CFrame = CFrame.new(at(spot[1], spot[2], y)) say("途中から", FROM) end -- 後半だけを見る
				if SKIP and n - t0 > 12 and not skipped then skipped = true rems[1]:FireServer("look", "skip") end
				local Path, best = require(RS.Shared.Path), 1e9 goal = nil
				for _, o in State:GetChildren() do if o.Name == "Mob" and not o:GetAttribute("Dead") then local q = Js:JSONDecode(o:GetAttribute("Plan")) kinds[o:GetAttribute("Kind") .. "/" .. q.clip] = true
					local mx, mz = Rules.pose(q, W:GetServerTimeNow(), require(RS.Shared.Motion[o:GetAttribute("Kind") == "kage" and "jorogumo" or o:GetAttribute("Kind")][q.clip]), C.M) local v = Vector3.new(mx, y, mz) if (v - r.Position).Magnitude < best then best = (v - r.Position).Magnitude goal = v end end end
				if goal then if best < 4.5 then goal = nil end
				elseif step == "start" and not SKIP then goal = at(0, -130, y)
				elseif step == "trace" then goal = at(0, -126, y) for i, q in require(RS.Shared.Trace).list do if not string.find(State:GetAttribute("Traces"), tostring(i)) then goal = at(q.x, q.y, y) if (goal - r.Position).Magnitude < 3 then cache.Hud.press.look(true) end break end end
				elseif step == "fork" then local f = Path.forks[State:GetAttribute("Low")] goal = r.Position.Z < -106 * C.M and at(0, -104, y) or at(f[1], f[2], y)
				elseif step == "yard" or step == "rain" then goal = at(0, -62, y)
				else local Room, House = require(RS.Shared.Room), require(RS.Shared.House) local px, py = -r.Position.X / C.M, r.Position.Z / C.M
					local function to(gx, gy, what) goal = at(gx, gy, y) if (goal - r.Position).Magnitude < 3 and n > nextR then nextR = n + 1.2 rems[1]:FireServer("look", what) end end
					if step == "hut" then local b = State:GetAttribute("Bowl")
						if px > -13 and math.abs(py + 62) > 1 then goal = at(math.max(px, -6), -62, y) elseif px > -31 then goal = at(-32, -62, y)
						elseif b == 0 then local a, c = Room.at(-1.6, -0.9) to(a, c, "bowl") elseif b == 1 then local q = House.seat[wrongSeat and 5 or 1] local a, c = Room.at(q[1], q[2]) if (at(a, c, y) - r.Position).Magnitude < 3 and n > nextR then local w = wrongSeat to(a, c, w and "seat5" or "seat1") wrongSeat = false else goal = at(a, c, y) end
						else local a, c = Room.at(1.05, 2.4) to(a, c, "deed") end
					elseif step == "out" then goal = px < -30 and math.abs(py + 62) > 0.8 and at(-32, -62, y) or at(0, -62, y) if px < -30 and math.abs(py + 62) > 0.8 and math.abs(px + 32) < 0.5 then goal = at(-31.9, -62, y) end
					elseif step == "axe" then local q = Room.axes[2] to(q[1] - 1, q[2], "axe2")
					elseif step == "wind" then goal = py < -53.5 and at(5, -53, y) or at(12, -40, y)
					elseif step == "name" then goal = at(12, -41, y) if n > nextR then nextR = n + 1.5 nameN += 1 if nameN == 1 then cache.Note.open() elseif nameN == 2 then cache.Note.pick(1) cache.Note.pick(3) cache.Note.pick(1) cache.Note.pick(4) say("帳面", cache.Hud.note) elseif nameN == 3 then cache.Note.send() elseif nameN == 4 then cache.Note.pick(2) cache.Note.pick(2) else cache.Note.send() end end
					elseif step == "last" then goal = py < -34 and px > 2 and at(1, -33.4, y) or at(0, -25, y) end end
				if not SKIP and n > nextL then nextL = n + 1 local h = cache.Hud if h and h.press.look then h.press.look(true) end end
			end
			if goal and (goal - r.Position).Magnitude > 0.1 then r.CFrame += (goal - r.Position).Unit * math.min((ph == "path" and 26 or 12) * dt, (goal - r.Position).Magnitude) end
			if ph == "win" then local g = pg:FindFirstChild("Result") if g and g.Enabled then if not RES then RES = 0 say("結果の画面が開いた", math.floor(n - t0)) end local X = cache.Result if X and X.go then X.go() end if (State:GetAttribute("Leave") or 0) > 0 and RES == 0 then RES = 1 say("帰るを押せた", math.floor(n - t0), "部品", #g:GetDescendants()) end end end
			if BLADE ~= "" and me:GetAttribute("Blade") ~= BLADE then if BLADE == "pc" then me:SetAttribute("Skin", "kaihatsu") end me:SetAttribute("Blade", BLADE) me:SetAttribute("BladeLv", 1) end
			if ph == "fight" and me:GetAttribute("HP") < 60 then me:SetAttribute("HP", 60) end
			if n > nextA and ph ~= "wait" and ph ~= "intro" then nextA = n + 0.2 local q = math.random(12) if ph == "purge" then click(1) elseif q == 1 then key("F") elseif q == 2 then key("Space") elseif q == 3 then click(2) elseif q == 4 then key("R") elseif q == 5 then key("T") elseif q == 6 then key("LeftShift") elseif q == 7 then key("E") else click(1) end
				if TOUCH then local h = cache.Hud if h then for _, b in { "attack", "heavy", "parry", "dodge", "musou" } do if h.press[b] and math.random() < 0.2 then h.press[b](true) h.press[b](false) end end end end end
		end
	end
	local a = os.clock() for _, f in steps do xpcall(f, function(e) bad("描画: " .. tostring(e) .. "\n" .. debug.traceback()) end, dt) end a = os.clock() - a
	if #steps > 0 then cost += a frames += 1 worst = math.max(worst, a) end
	if ph == "lose" and #phases > 6 then break end
end
say("記録", me:GetAttribute("Seen"), me:GetAttribute("Kills"))
if not TOWN and State:GetAttribute("Phase") then say("流れ", table.concat(phases, " → "), "ボス体力", State:GetAttribute("HP"), "/", State:GetAttribute("MaxHP")) end
local cl = {} for k in clips do table.insert(cl, k) end say("鬼の動き", table.concat(cl, " ")) local al = {} for k, v in acts do table.insert(al, k .. v) end local kl = {} for k in kinds do table.insert(kl, k) end table.sort(kl) say("道", table.concat(steps_, " → ")) say("小さな敵", table.concat(kl, " ")) say("自分の技", table.concat(al, " "))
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
src = alias(slim(src)); print('台本', len(src.encode()), '（上限 1048576）')
if os.environ.get('DUMP'): open(os.environ['DUMP'], 'w').write(src); sys.exit()
t = req('POST', f'{A}universes/{U}/places/{P}/luau-execution-session-tasks', json.dumps({'script': src, 'timeout': '240s'}).encode()); path = t['path']
while t.get('state') not in ('COMPLETE', 'FAILED', 'CANCELLED'): time.sleep(3); t = req('GET', f'{A}{path}?view=BASIC')
print(t['state'], t.get('error', '')); [print(v) for v in (t.get('output') or {}).get('results', [])]
seen = set()
for l in req('GET', f'{A}{path}/logs?view=FLAT').get('luauExecutionSessionTaskLogs', []):
    for m in l.get('messages', []):
        if m[:200] not in seen and len(seen) < 25: seen.add(m[:200]); print('LOG', m[:500])
