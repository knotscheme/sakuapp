-- lune run tests/sim.luau [上手さ 0〜1] [秒]：Roblox の最小の代役の上で、本物のサーバーと画面側を動かし、ボットが赤鬼と戦う
local fs, luau, rb, serde, process = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/serde"), require("@lune/process")
local skill, LIMIT = tonumber(process.args[1]) or 0.7, tonumber(process.args[2]) or 240
local rnd = tonumber(process.args[3]) or 1
math.randomseed(rnd)
local V, CF = rb.Vector3, rb.CFrame
---------------------------------------------------------------- 時間
local T, queue = 1000, {}
local errors = 0
local function run(co: any, ...) local ok, e = coroutine.resume(co, ...); if not ok then errors += 1; if errors < 9 then print("エラー", e, debug.traceback(co)) end end end
local task_ = {}
local function wrap(f: any): any return type(f) == "thread" and f or coroutine.create(f) end
function task_.spawn(f, ...) local c = wrap(f); run(c, ...); return c end
function task_.defer(f, ...) return task_.delay(0, f, ...) end
function task_.delay(t, f, ...) table.insert(queue, { T + t, wrap(f), table.pack(...) }) end
function task_.wait(t) local c = coroutine.running(); local t0 = T; table.insert(queue, { T + math.max(t or 0, 1 / 60), c, table.pack() }); coroutine.yield(); return T - t0 end
local function signal(): any
	local s = { fs = {}, wait = {} }
	function s.Connect(_, f) table.insert(s.fs, f); return { Disconnect = function() local i = table.find(s.fs, f); if i then table.remove(s.fs, i) end end } end
	function s.Wait(_) table.insert(s.wait, coroutine.running()); return coroutine.yield() end
	function s.fire(...) for _, f in table.clone(s.fs) do run(coroutine.create(f), ...) end; local w = s.wait; s.wait = {}; for _, c in w do run(c, ...) end end
	return s
end
---------------------------------------------------------------- 物
local anyMeta = {}
local function enum(p: string): any return setmetatable({ _n = p }, { __index = function(t, k) local v = k == "Value" and 200 or k == "Name" and p or enum(p .. "." .. k); rawset(t, k, v); return v end, __tostring = function() return p end }) end
local Enum = enum("Enum")
for i, n in { "One", "Two", "Three", "Four", "Five", "Six" } do rawset(Enum.KeyCode[n], "Value", 48 + i) end
local Obj = {}
local PARTS = { Part = 1, MeshPart = 1 }
local SIGNALS = { "InputBegan", "InputEnded", "InputChanged", "TouchMoved", "TouchStarted", "TouchEnded", "WindowFocusReleased", "Activated", "FocusLost", "Focused", "PlayerAdded", "PlayerRemoving", "CharacterAdded", "OnServerEvent", "OnClientEvent", "TeleportInitFailed", "MouseEnter", "MouseLeave" }
local counts = {}
local function new(class: string): any
	counts[class] = (counts[class] or 0) + 1
	local o = { ClassName = class, Name = class, _kids = {}, _attr = {}, _sig = {}, _asig = {}, _v = V.zero }
	if class == "Humanoid" then o.Health, o.MoveDirection, o.WalkSpeed = 100, V.zero, 16; rawset(o, "Move", function(q, d) rawset(q, "_mv", d) end) end
	if class == "Trail" or class == "ParticleEmitter" then o.Enabled = true end
	if class == "Sound" then o.Volume = 0.5 end
	if class == "ColorCorrectionEffect" then o.Saturation, o.Contrast, o.TintColor = -0.2, 0.05, rb.Color3.new(1, 1, 1) end
	if class == "Atmosphere" then o.Density = 0.5 end
	if class == "Model" then o._scale, o._pivot = 1, CF.identity end
	if class == "Camera" then o.CFrame, o.FieldOfView, o.ViewportSize = CF.identity, 66, rb.Vector2.new(1280, 720) end
	if PARTS[class] then o._cf, o.Size, o.Transparency, o.Anchored, o.AssemblyLinearVelocity = CF.identity, V.new(1, 1, 1), 0, false, V.zero end
	if class == "Bone" then o.CFrame, o.Transform = CF.identity, CF.identity end
	return setmetatable(o, Obj)
end
local M_ = {}
local function parts(o, f) for _, k in o._kids do if PARTS[k.ClassName] then f(k) end; parts(k, f) end end
function M_.GetChildren(s) return table.clone(s._kids) end
function M_.GetDescendants(s) local r = {}; local function w(o) for _, k in o._kids do table.insert(r, k); w(k) end end; w(s); return r end
function M_.FindFirstChild(s, n, deep) for _, k in s._kids do if k.Name == n then return k end end; if deep then for _, k in M_.GetDescendants(s) do if k.Name == n then return k end end end; return nil end
function M_.WaitForChild(s, n) local k = M_.FindFirstChild(s, n); while not k do task_.wait(0.05); k = M_.FindFirstChild(s, n) end; return k end
function M_.FindFirstChildOfClass(s, c) for _, k in s._kids do if k.ClassName == c then return k end end; return nil end
function M_.FindFirstChildWhichIsA(s, c) for _, k in M_.GetDescendants(s) do if M_.IsA(k, c) then return k end end; return nil end
function M_.IsA(s, c) return s.ClassName == c or c == "BasePart" and PARTS[s.ClassName] ~= nil end
function M_.SetAttribute(s, k, v) if s._attr[k] == v then return end; s._attr[k] = v; if s._asig[k] then s._asig[k].fire() end end
function M_.GetAttribute(s, k) return s._attr[k] end
function M_.GetAttributeChangedSignal(s, k) s._asig[k] = s._asig[k] or signal(); return s._asig[k] end
function M_.GetPropertyChangedSignal(s, k) s._psig = rawget(s, "_psig") or {}; s._psig[k] = s._psig[k] or signal(); return s._psig[k] end
function M_.ReleaseFocus() end
function M_.Emit(s, n) rawset(s, "_em", (rawget(s, "_em") or 0) + (n or 16)) end
function M_.SetTextureOffset(s, n) rawset(s, "_to", n) end
function M_.Destroy(s) s.Parent = nil; s._dead = true end
function M_.Clone(s)
	local c = new(s.ClassName)
	for k, v in s do if k ~= "_kids" and k ~= "_parent" and k ~= "_sig" and k ~= "_psig" and k ~= "_asig" then rawset(c, k, v) end end
	c._kids = {}
	for _, k in s._kids do local q = M_.Clone(k); q.Parent = c end
	return c
end
function M_.PivotTo(s, cf) parts(s, function(p) p._cf = cf * (s._pivot:Inverse() * p._cf) end); s._pivot = cf end
function M_.GetPivot(s) return s._pivot end
function M_.GetScale(s) return s._scale end
function M_.ScaleTo(s, k) local r = k / s._scale; s._scale = k; for _, o in M_.GetDescendants(s) do if o.ClassName == "Bone" then o.CFrame = o.CFrame.Rotation + o.CFrame.Position * r elseif PARTS[o.ClassName] then local q = s._pivot:Inverse() * o._cf; o._cf = s._pivot * (q.Rotation + q.Position * r) end end end
for _, n in { "Play", "Stop", "SetNetworkOwner", "SetCoreGuiEnabled", "ChangeState" } do M_[n] = function() end end
function M_.PreloadAsync() task_.wait(500) end -- 絵の読み込みが終わらない回線
function M_.WorldToViewportPoint() return V.new(600, 300, 10), true end
function M_.Raycast() return nil end
function M_.GetServerTimeNow() return T + (process.env.FEST and 1798300000 or 0) end -- FEST=1：催しの前の日付にする
local function world(b): any local p = b._parent; if p.ClassName == "Bone" then return world(p) * b.CFrame end; while not PARTS[p.ClassName] do p = p._parent end; return p._cf * b.CFrame end
Obj.__index = function(o, k)
	if M_[k] then return M_[k] end
	if k == "Parent" then return rawget(o, "_parent") end
	if o.ClassName == "SurfaceAppearance" and k == "ColorMap" then error("ColorMap は、画面からもサーバーからも読めない") end -- 本物と同じ
	if k == "CFrame" and PARTS[o.ClassName] then return o._cf end
	if k == "Position" and PARTS[o.ClassName] then return o._cf.Position end
	if o.ClassName == "Bone" and (k == "WorldPosition" or k == "WorldCFrame") then local w = world(o); return k == "WorldCFrame" and w or w.Position end
	if table.find(SIGNALS, k) then o._sig[k] = o._sig[k] or signal(); return o._sig[k] end
	for _, c in rawget(o, "_kids") do if c.Name == k then return c end end
	return nil
end
Obj.__newindex = function(o, k, v)
	if k == "Parent" then
		local p = rawget(o, "_parent")
		if p then local i = table.find(p._kids, o); if i then table.remove(p._kids, i) end end
		rawset(o, "_parent", v)
		if v then table.insert(v._kids, o) end
	elseif k == "CFrame" and PARTS[o.ClassName] then assert(v.Position == v.Position, "NaN の位置"); rawset(o, "_cf", v)
	elseif k == "Position" and PARTS[o.ClassName] then rawset(o, "_cf", CF.new(v))
	elseif k == "Character" then rawset(o, k, v); if o._sig.CharacterAdded then task_.defer(o._sig.CharacterAdded.fire, v) end
	else rawset(o, k, v); local ps = rawget(o, "_psig"); if ps and ps[k] then ps[k].fire() end end
end
---------------------------------------------------------------- 場
local services = {}
local game = { CreatorId = 0, CreatorType = "User", IsLoaded = function() return T > 1002 end, Loaded = { Wait = function() task_.wait(2.1) end }, GetService = function(_, n) services[n] = services[n] or new(n); return services[n] end }
local workspace = game:GetService("Workspace")
local VILLAGE = process.args[4] == "village"
local CH = process.env.CH and ({ ["2"] = "iginashi", ["3"] = "futarizen", ["4"] = "itonoie", ["5"] = "shiranuga", ["6"] = "uranosato", ["7"] = "wasurehama", ["8"] = "yukemuri", ["20"] = "raid_shishi", ["21"] = "yo1", ["23"] = "yo2", ["24"] = "yo3", ["30"] = "jo", ["40"] = "tou" })[process.env.CH] -- 二章・三章を通す
game.PlaceId, game.PrivateServerOwnerId, game.PrivateServerId = 7, 0, VILLAGE and "" or "x"
local vault = {} -- 記録の代役
rawset(game, "BindToClose", function() end)
rawset(game:GetService("DataStoreService"), "GetDataStore", function() return { GetAsync = function(_, k) return vault[k] end, UpdateAsync = function(_, k, f) vault[k] = f(vault[k]) end } end)
local memo_ = {} -- 一時記録の代役。RESUME: 控えから始める（段 と 印の JSON）
if process.env.RESUME then memo_.sx = { code = "k", ch = CH or "yakusoku", snap = process.env.RESUME } end
rawset(game:GetService("MemoryStoreService"), "GetHashMap", function() return { GetAsync = function(_, k) return memo_[k] end, SetAsync = function(_, k, v) memo_[k] = v end, RemoveAsync = function(_, k) memo_[k] = nil end } end)
local trips, block = {}, 0 -- サーバー移動の記録。block 回だけ失敗させる
rawset(game:GetService("TeleportService"), "TeleportAsync", function(_, place, list, o) assert(place == 7 and #list > 0); if block > 0 then block -= 1; error("混雑") end; table.insert(trips, { n = #list, new = o.ShouldReserveServer, data = o.data, code = o.ReservedServerAccessCode, t = T }); return { PrivateServerId = "sid" .. #trips, ReservedServerAccessCode = "code" .. #trips } end)
if not VILLAGE then block = CH == "jo" and 0 or 1e9 end
do local mk = game:GetService("MarketplaceService"); rawset(mk, "UserOwnsGamePassAsync", function() return false end); rawset(mk, "PromptGamePassPurchase", function() end); rawset(mk, "PromptGamePassPurchaseFinished", signal and signal() or { Connect = function() end }) end
rawset(game:GetService("TextService"), "FilterStringAsync", function(_, t) return { GetNonChatStringForBroadcastAsync = function() return t end } end)
workspace.CurrentCamera = new("Camera")
local RS, Players, Run = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("RunService")
local steps = {}
rawset(Run, "Heartbeat", signal())
rawset(Run, "RenderStepped", signal())
rawset(Run, "BindToRenderStep", function(_, _, _, f) table.insert(steps, f) end)
rawset(game:GetService("ScriptContext"), "Error", signal())
rawset(game:GetService("HttpService"), "JSONEncode", function(_, t) return serde.encode("json", t) end)
rawset(game:GetService("HttpService"), "JSONDecode", function(_, t) return serde.decode("json", t) end)
rawset(game:GetService("TweenService"), "Create", function(_, o, inf, p) return { Play = function() local sec = type(inf) == "number" and inf or type(inf) == "table" and (rawget(inf, "Time") or inf[1]) or 0.3; for k, v in p do local a = o[k]; if type(v) == "number" and type(a) == "number" and type(sec) == "number" and sec > 0 then task_.spawn(function() local t = 0; while t < sec do t += task_.wait() or 1 / 60; o[k] = a + (v - a) * math.min(1, t / sec) ^ 2 end end) else o[k] = v end end end } end)
rawset(game:GetService("Debris"), "AddItem", function(_, o, t) task_.delay(t, function() o:Destroy() end) end)
local uis = game:GetService("UserInputService")
uis.TouchEnabled, uis.MouseEnabled = process.args[5] == "touch", process.args[5] ~= "touch"
local lit = game:GetService("Lighting"); lit.ClockTime = 17.5
local cc = new("ColorCorrectionEffect"); cc.Name = "Color"; cc.Parent = lit
local at = new("Atmosphere"); at.Parent = lit
local player = new("Player"); player.Name = "bot"
new("PlayerGui").Parent = player
local crowd = { player }; player.Parent = Players
if process.args[6] == "won" then rawset(game:GetService("TeleportService"), "GetLocalPlayerTeleportData", function() return { won = process.env.JO == "3" and "jo" or "yakusoku", home = true } end) end
rawset(player, "UserId", 11); rawset(player, "DisplayName", "bot"); rawset(player, "GetJoinData", function() return { SourcePlaceId = (CH or process.args[6] == "won") and 7 or 0, TeleportData = CH and { chapter = CH, level = tonumber(process.env.LV) } or { won = process.env.JO == "3" and "jo" or "yakusoku" } } end)
rawset(Players, "GetPlayers", function() return table.clone(crowd) end)
Players.LocalPlayer = player
do -- チャットの代役
	local T_ = game:GetService("TextChatService"); local box, ch = new("Folder"), new("TextChannel"); box.Name, ch.Name = "TextChannels", "RBXGeneral"; box.Parent = T_; ch.Parent = box
	local src = new("TextSource"); src.Name = "bot"; src.CanSend, src.UserId = true, 11; src.Parent = ch; rawset(T_, "MessageReceived", signal())
	rawset(ch, "SendAsync", function(_, t, m) local q = { Text = t, Metadata = m or "", TextSource = src, Status = Enum.TextChatMessageStatus.Success }; T_.MessageReceived.fire(q); return q end)
end
local LAG = 0.06 -- 片道の遅れ
local function event(n: string): any
	local r = new("RemoteEvent")
	rawset(r, "FireServer", function(_, ...) local a = table.pack(...); task_.delay(LAG, function() r.OnServerEvent.fire(player, table.unpack(a, 1, a.n)) end) end)
	rawset(r, "FireClient", function(_, p, ...) if p ~= player then return end; local a = table.pack(...); task_.delay(LAG, function() r.OnClientEvent.fire(table.unpack(a, 1, a.n)) end) end)
	rawset(r, "FireAllClients", function(_, ...) local a = table.pack(...); task_.delay(LAG, function() r.OnClientEvent.fire(table.unpack(a, 1, a.n)) end) end)
	return r
end
local Rand = {}
Rand.new = function() return { NextNumber = function(_, a, b) a, b = a or 0, b or 1; return a + math.random() * (b - a) end, NextInteger = function(_, a, b) return math.random(a, b) end, NextUnitVector = function() return V.new(0, 1, 0) end } end
local fake = setmetatable({ new = function() return {} end }, { __index = function() return function() return {} end end })
---------------------------------------------------------------- 読み込み
local env: any
local mods = {}
local files = {}
local function dir(p: string): any -- フォルダの中身を先に全部読んでおく
	local t: any = { _dir = p, WaitForChild = function(s, n) return s[n] end, FindFirstChild = function(s, n) return s[n] end }
	for _, f in fs.readDir(p) do
		if fs.isDir(p .. "/" .. f) then t[f] = dir(p .. "/" .. f)
		elseif string.find(f, "%.luau$") then
			files[p .. "/" .. f] = fs.readFile(p .. "/" .. f)
			if f == "init.luau" then t._path = p .. "/" .. f else t[string.match(f, "^[^.]+")] = { _path = p .. "/" .. f, Parent = t } end
		end
	end
	return t
end
local function load(p: string, self: any): any
	local e = table.clone(env); e.script = self
	return luau.load(luau.compile(files[p], { optimizationLevel = 1 }), { debugName = p, environment = e, injectGlobals = true })
end
env = { game = game, workspace = workspace, task = task_, Enum = Enum, Instance = { new = function(c, p) local o = c == "RemoteEvent" and event(c) or new(c); if c == "ScreenGui" then rawset(o, "AbsoluteSize", rb.Vector2.new(751, 390)) elseif c == "Frame" then rawset(o, "AbsoluteSize", rb.Vector2.new(330, 9)) end; if c == "TeleportOptions" then rawset(o, "SetTeleportData", function(q, d) q.data = d end) end; if p then o.Parent = p end; return o end }, Vector3 = V, CFrame = CF, Vector2 = rb.Vector2, Color3 = rb.Color3, UDim2 = rb.UDim2, UDim = rb.UDim, NumberRange = rb.NumberRange, NumberSequence = rb.NumberSequence, NumberSequenceKeypoint = rb.NumberSequenceKeypoint, ColorSequenceKeypoint = rb.ColorSequenceKeypoint, ColorSequence = rb.ColorSequence, PhysicalProperties = rb.PhysicalProperties, Font = fake, TweenInfo = fake, RaycastParams = fake, Random = Rand, os = { date = os.date, time = function() return 1800000000 + math.floor(T) end, clock = function() return T end }, warn = print,
	require = function(m) assert(m and m._path, "require できない"); if mods[m._path] == nil then mods[m._path] = load(m._path, m)() end; return mods[m._path] end }
local shared = dir("src/shared"); rawset(shared, "Parent", RS); rawset(RS, "Shared", shared)
local wfc = M_.WaitForChild
M_.WaitForChild = function(s, n) if s == RS and n == "Shared" then return shared end; return wfc(s, n) end
-- 模型の代役：glb の骨の木。読み込みで向きや大きさが変わっても合うかを、わざと変えて確かめる
local BONES = {}
for _, n in { "men", "menya", "haha", "akaname", "bakedanuki", "kama", "ungaikyo", "nue", "yotsuashi", "kageboshi", "tenko", "uwabaki", "tobibako", "dankazoe", "onpumushi", "yopiano", "namie", "nadakichi", "oniude", "musume", "airobo", "kaihatsu", "shishi", "hero", "yoko", "yoko_kitsune", "kyubi", "shogatsu", "uragoromo", "guren", "kitsune", "oni", "katashiro", "gaki", "karakasa", "kamaitachi", "tomori", "rokurota", "hatsu", "ibuki", "tsuzuri", "chiyo", "kotaro", "gensai", "zenimaru", "sumi", "shiro", "mamedanuki", "nekomata", "datara", "mokugyo", "karasu", "tengu", "kappa", "gama", "dorotabo", "ushioni", "momen", "ningyo", "tsuchigumo", "jorogumo", "okinu", "itono", "tanmonoya", "chochin", "shamisen", "oboro", "honeonna", "nunobito", "teshoji", "yanushi", "gashadokuro", "funayurei", "bakegani", "isonade", "umibozu", "shino", "banto" } do BONES[n] = fs.readFile("tests/bones_" .. n .. ".json") end -- 途中で読むと処理が置き去りになる
local function rig(n: string): any
	local m = new("Model"); m.Name = n
	local part = new("MeshPart"); part.Name = "RootPart"; part.Parent = m
	local k = n == "oni" and 1 or 3.571
	part._cf = CF.new(3, 5, -2) * CF.Angles(0, n == "oni" and 0 or math.pi, 0)
	local function add(b, parent) local o = new("Bone"); o.Name = b.name; o.CFrame = CF.new(b.p[1] * k, b.p[2] * k, b.p[3] * k, b.q[1], b.q[2], b.q[3], b.q[4]); o.Parent = parent; for _, c in b.c do add(c, o) end end
	for _, b in serde.decode("json", BONES[n] or BONES.tomori) do add(b, part) end
	for _, q in { "M_Upper", "M_HornL" } do local p = new("MeshPart"); p.Name = q; p._cf = part._cf; p.Parent = m end
	return m
end
local heroRig, oniRig, foxRig = rig("hero"), rig("oni"), rig("kyubi")
local lionRig, uraRig, gurenRig = rig("shogatsu"), rig("uragoromo"), rig("guren")
local YOKO = (process.env.CH == "8" or process.env.CH == "21" or process.env.CH == "23" or process.env.CH == "24" or process.env.OMEN or process.env.TRY == "mukaebi") and rig(process.env.TRY == "mukaebi" and "yoko_kitsune" or "yoko") -- 陽子。YOKO=1 で、陽子の姿で遊ぶ
local MOBS = { "akaname", "bakedanuki", "kama", "ungaikyo", "nue", "yotsuashi", "kageboshi", "tenko", "uwabaki", "tobibako", "dankazoe", "onpumushi", "yopiano", "kitsune", "katashiro", "gaki", "karakasa", "kamaitachi", "datara", "mokugyo", "karasu", "tengu", "kappa", "gama", "dorotabo", "ushioni", "momen", "ningyo", "tsuchigumo", "jorogumo", "chochin", "shamisen", "oboro", "honeonna", "nunobito", "teshoji", "yanushi", "gashadokuro", "funayurei", "bakegani", "isonade", "umibozu", "shishi", "airobo", "oniude", "mamedanuki", "nekomata" }
if process.env.STUB then local A_ = env.require(shared.Assets); for _, k in { "img", "snd", "models" } do setmetatable(A_[k], { __index = function(_, n) return k == "img" and "@" .. tostring(n) or 1 end }) end end -- 絵と音を、まだ上げていない時の試し
if process.env.CH == "7" or process.env.CH == "8" or process.env.CH == "21" or process.env.CH == "23" or process.env.CH == "24" or process.env.TRY then env.require(shared.Config).ch7 = true end
if process.env.TRY == "kumoi" then env.require(shared.Config).ch8 = true end
if process.env.CH == "30" or process.env.JO then env.require(shared.Config).jo = true end
if process.env.CH == "30" and process.env.JDUMP then env.require(shared.Stage).go = nil; local q = env.require(shared.Set).of(30); local d = env.require(shared.Stage30); require("@lune/fs").writeFile("/tmp/jo30.json", require("@lune/serde").encode("json", { mesh = q.mesh, list = q.list, set = q.sets, parts = {}, wood = {}, lights = d.light })); print("並び", #q.list); process.exit(0) end
if process.env.TOUJ then local c = env.require(shared.Config); c.tou = true; c.duel = true; local V, S, d = env.require(shared.Village), env.require(shared.TouSato), env.require(shared.Stage40); env.require(shared.Shiai).lay(V); S.lay(V); local lit = tonumber(process.env.TOUJ) or 0; local list, sets = table.clone(V.list), table.clone(V.set); for k, v in d.set do sets[k] = v end; for _, t in { env.require(shared.Shiai).list, S.list, S.tower } do for _, l in t do table.insert(list, l) end end; for i, h in S.hi do table.insert(list, { i <= lit and "HiA40" or "HiX40", h[1], h[2], h[3], h[4], 0, h[5] }) end
	local mesh = env.require(shared.Set).mesh({ V, d }); local L = table.clone(V.lights); require("@lune/fs").writeFile("/tmp/tou.json", require("@lune/serde").encode("json", { mesh = mesh, list = list, set = sets, parts = {}, wood = {}, lights = L })); print("並び", #list, "灯", #S.hi, "高さ", S.top); process.exit(0) end
if process.env.TOU then env.require(shared.Config).tou = true end -- 里に、百灯の塔を建てる
if process.env.DAN then env.require(shared.Config).dan = true end
if process.env.OMEN or process.env.UI == "omen" then local c = env.require(shared.Config); c.omen = true; c.ch8 = true; c.maga = true; c.zeni = true end
if process.env.DUEL or process.env.DON or process.env.UI == "duel" then env.require(shared.Config).duel = true end
if process.env.TRY == "yugane" or process.env.TRY == "mukaebi" or process.env.TRY == "jusanya" or process.env.TRY == "meigen" then for _, n in { "fx_meigen", "fx_sl_meigen", "fx_jusanya", "fx_sl_jusanya", "fx_mukae", "fx_mukaehi", "fx_sl_mukaebi", "fx_yugane", "fx_sl_yugane" } do local I = env.require(shared.Assets).img; I[n] = I[n] or n end end -- まだ送っていない絵は、手元の名で
if ({ kaminari = 1, naraku = 1, namidaame = 1, ieji = 1 })[process.env.TRY or ""] then env.require(shared.Config).tou = true; local I = env.require(shared.Assets).img; for _, f in require("@lune/fs").readDir("../art/rbx/ui") do local n = string.match(f, "^(fx_[%w_]+)%.png$"); if n then I[n] = I[n] or n end end end
if process.env.TRY == "meigen" then local c = env.require(shared.Config); c.ch8, c.yo1, c.yo2, c.yo3 = true, true, true, true end
if process.env.TRY == "jusanya" then local c = env.require(shared.Config); c.ch8, c.yo1, c.yo2 = true, true, true end
if process.env.YO1 or process.env.TRY == "yugane" or process.env.UI == "film" and (process.env.N == "21" or process.env.N == "23") then env.require(shared.Config).yo1 = true end
if process.env.TRY == "mukaebi" then env.require(shared.Config).kitsunebi = true end
if process.env.MAGA then env.require(shared.Config).maga = true end; if (process.env.ZENI or "") ~= "" or process.env.UI == "mise" or process.env.UI == "ban" then env.require(shared.Config).zeni = true end; if process.env.CH == "21" or process.env.CH == "23" or process.env.CH == "24" or process.env.HOME_ then env.require(shared.Config).yo1 = true end; if process.env.CH == "23" or process.env.CH == "24" or process.env.YO2 then env.require(shared.Config).yo2 = true end; if process.env.HOME_ then env.require(shared.Config).ch8 = true end
if process.env.CH == "24" or process.env.YO3 then env.require(shared.Config).yo3 = true end
if process.env.CH == "8" or process.env.CH == "21" or process.env.CH == "23" or process.env.CH == "24" then env.require(shared.Config).ch8 = true; require("./mobs8")(env.require(shared.Config), shared.Motion) end
if process.env.CH == "40" then -- 百灯の塔。FLOOR: 始める階　AUTO=1: 自動対戦に任せる　WON・LOST: 放置の設定
	local c = env.require(shared.Config); c.tou, c.maga, c.zeni, c.ch7 = true, true, true, true
	local t = env.require(shared.Tou); t.on = true; t.fit = function() return tonumber(process.env.FLOOR) or 1 end
	t.std.auto, t.std.won, t.std.lost = process.env.AUTO and 1 or 0, tonumber(process.env.WON) or 1, tonumber(process.env.LOST) or 1
end
local serverDir = dir("src/server"); local clientDir = dir("src/client")
if process.env.TRY then -- 舞台ができる前の妖怪を、別の章の相手と入れ替えて戦わせる（TRY=yanushi:isonade,nunobito:funayurei）
	local C_, sv = env.require(shared.Config), env.require(serverDir.Mobs); local sp, to = sv.spawn, {}
	for a, b in string.gmatch(process.env.TRY, "(%a+):(%a+)") do to[a] = b; C_.mobs[b].area = C_.mobs[a].area end
	sv.spawn = function(k, ...) print("出る", k, to[k] or ""); return sp(to[k] or k, ...) end
end
local function film(ch) -- 頼まれた章の部品を、名前だけの箱で渡す
	local f, n = new("Folder"), 0
	f.Name = "Kit" .. ch
	for k in env.require(shared.Set).of(ch).mesh do local b = new("MeshPart"); b.Name = k; b.Parent = f; n += 1 end
	for _, k in env.require(shared.Set).folk(ch) do rig(k).Parent = RS.Models end
	f:SetAttribute("N", n); f.Parent = RS
end
rawset(mods, "src/server/World.luau", { film = film, at = function(x, y, z) return V.new(-x, z, y) * 3.2 end, build = function() if VILLAGE then local d = new("Folder"); d.Name = "Dress"; d.Parent = RS end; local f = new("Folder"); f.Name = "Models"; heroRig.Parent = f; uraRig.Parent = f; gurenRig.Parent = f; oniRig.Parent = f; if YOKO then YOKO.Parent = f end; foxRig.Parent = f; lionRig.Parent = f; for _, n in MOBS do rig(n).Parent = f end; rig("menya").Parent = f; if process.env.OMEN and process.env.TRY then rig("yoko").Parent = f end; if process.env.OMEN or process.env.TRY == "mukaebi" then -- お面屋の模型の代役
		local kz = new("Folder"); kz.Name = "Kz"
		for n, q in { men = "M_Men", men_kao = "M_MenKao" } do local m = rig("men"); m.Name = n; local p = new("MeshPart"); p.Name = q; p._cf = m:FindFirstChild("RootPart")._cf; p.Parent = m; m.Parent = kz end
		for _, q in env.require(shared.Omen).page("nanashi") do local s = new("SurfaceAppearance"); s.Name = "men_" .. q.id; s.Parent = kz end
		for _, b in env.require(shared.Kz) do for _, w in b do if type(w) == "table" and w.m then local p = new("MeshPart"); p.Name = w.m; local sa = new("SurfaceAppearance"); sa.Parent = p; p.Parent = kz end end end
		kz.Parent = f
		local Y_ = f:FindFirstChild("yoko") or YOKO; if Y_ then for _, n in { "M_HairB1", "M_HairF1", "M_HairF2" } do local p = new("MeshPart"); p.Name = n; p.Transparency = 0; p.Parent = Y_ end end
	end; for _, n in { "tomori", "rokurota", "hatsu", "ibuki", "tsuzuri", "chiyo", "kotaro", "gensai", "zenimaru", "sumi", "shiro", "itono", "tanmonoya", "musume", "kaihatsu" } do rig(n).Parent = f end; local bits = new("Folder"); bits.Name = "Bits"; bits.Parent = f; for _, n in { "HammerPlank", "HammerIron", "Bowl", "LampPlank", "LampGlow", "BellBronze", "WheelPlank", "CrankIron", "BoatIta", "WellWeb", "SuzuBronze", "SuzuShoji", "OchiPlank", "OchiShoji" } do local b = new("MeshPart"); b.Name = n; b.Parent = bits end; f:SetAttribute("N", #f:GetDescendants())
	local late = oniRig:FindFirstChild("RootPart"); late.Parent = nil; task_.delay(3, function() late.Parent = oniRig end) -- 模型の中身が遅れて届く
	do local kk = new("Folder"); kk.Name = "Kami"; for id, l in env.require(shared.Kamisama) do for n in l do local p = new("MeshPart"); p.Name = id .. "_" .. n; p.Size = rb.Vector3.new(1, 1, 1); p._cf = rb.CFrame.new(0, -900, 0); p.Parent = kk end end; kk.Parent = f end
	local rk = new("Folder"); rk.Name = "Swords"; for _, k in { "shiranagashi", "uemura", "honeshigure", "tsujikaze", "yakusoku", "nureba", "yamaoroshi", "mizukagami", "yonaki", "hataori", "yatsuka", "hyoka", "wadachi", "shirasawari", "muen", "kaeribi", "kumoi", "yugane", "jusanya", "meigen", "mukaebi", "yuibi", "kyubi", "guren", "hatsuhi", "pc", "kaminari", "naraku", "namidaame", "ieji" } do for b in table.clone(env.require(shared.Swords)[k] or {}) do local q = new("MeshPart"); q.Name = k .. "_" .. b; q.Parent = rk end end; rk.Parent = f; f.Parent = RS; local mp = new("Folder"); mp.Name = "Map"; mp:SetAttribute("N", 0); mp.Parent = workspace end })
if process.env.MAKASE then env.require(shared.Tasuke).AT = { 2, 4, 6 } end
task_.spawn(load("src/server/Main.server.luau", { Parent = serverDir }))
local first = dir("src/first"); first.RemoveDefaultLoadingScreen = function() end; services.ReplicatedFirst = first
task_.spawn(load("src/first/Loading.client.luau", first))
task_.spawn(load("src/client/Main.client.luau", { Parent = clientDir }))
---------------------------------------------------------------- 進める
local C, Rules = env.require(shared.Config), env.require(shared.Rules)
if process.env.HP then C.mobs.shishi.hp = tonumber(process.env.HP); C.mobs.umibozu.hp = tonumber(process.env.HP) end -- 終わり方だけを早く見る
if process.env.IRAI then -- 依頼を決め打ちにして、狩りの途中の数えと知らせを見る（IRAI=datara）
	local L = env.require(shared.Irai); local a, b
	for _, q in L.small do if q.k == process.env.IRAI then a = q end end; for _, q in L.big do if q.k == process.env.IRAI then b = q end end
	L.list = function() return { a or L.small[1], b or L.big[1], L.skill[1] } end
	M_.GetServerTimeNow = function() return 1800000000 + T end
end
if process.args[4] == "wrong" or process.env.HURT then for _, m in C.mobs do for _, a in m.attacks do for _, h in a.hits do h.dmg *= 12 end end end end
local State = RS:FindFirstChild("State")
do -- 人の持ち味：着ている衣の人で決まる
	local Fo, O = env.require(shared.Forge), env.require(shared.Outfit)
	local function of(skin: string): any return Fo.of({ GetAttribute = function(_, k) return k == "Skin" and skin or nil end }) end
	local a, b, c = of(""), of("kyubi"), O.of.yoko and of("yoko")
	if a.speed ~= 1 or a.hand ~= 1 or b.speed ~= 1 or b.hand ~= 1 then error("名無しの強さが変わっている") end
	if c and (math.abs(c.speed - 1.12) > 1e-6 or c.hand ~= 0.9 or c.atk ~= a.atk) then error("陽子の持ち味が効いていない") end
	print("  ✓ 持ち味", c and "名無しと陽子" or "名無しだけ（八章の前）")
end
if process.env.YOKO then -- 陽子の姿で遊ぶ
	local Sv = env.require(serverDir.Save); local own = Sv.own
	Sv.own = function(p, id) return id == "yoko" or own(p, id) end
	task_.spawn(function()
		for i = 1, 40 do
			if player:GetAttribute("Skin") == "yoko" then print("陽子の姿になった", i); break end
			Sv.equip(player, "skin", "yoko"); task_.wait(0.5)
		end
	end)
end
local log = { hits = {}, moves = {}, parry = 0, hurt = 0, act = {} }
RS:FindFirstChild("Net"):FindFirstChild("Fx").OnClientEvent:Connect(function(k, a, b, c) if k == "nine" or k == "buff" then log[k] = (log[k] or 0) + 1; if k == "buff" then log.gift = player:GetAttribute("Buffs") end end; if k == "cut" then log.hits[b] = (log.hits[b] or 0) + 1; if c == "horn" then log.horn = (log.horn or 0) + 1 end elseif k == "parry" then log.parry += 1 elseif k == "hurt" then log.hurt += b; log.kind = log.kind or {}; log.kind[c] = (log.kind[c] or 0) + 1 elseif k == "warp" then log["warp" .. c] = (log["warp" .. c] or 0) + 1 elseif k == "ougi" then log[k] = (log[k] or 0) + 1; log.musou = math.max(log.musou or 0, a:GetAttribute("Musou") - T) elseif k == "horn" or k == "crash" or k == "break" then log[k] = (log[k] or 0) + 1 end end)
local function key(k) uis.InputBegan.fire({ KeyCode = Enum.KeyCode[k], UserInputType = Enum.UserInputType.Keyboard }, false) end
local function click(b) if process.args[5] == "touch" then local H = env.require(clientDir.Hud); local n = b == 1 and "attack" or "heavy"; H.press[n](true); H.press[n](false) return end; for _, e in { "InputBegan", "InputEnded" } do uis[e].fire({ KeyCode = Enum.KeyCode.Unknown, UserInputType = Enum.UserInputType["MouseButton" .. b] }, false) end end
local holding = 0
local DASH_: any = nil
local function hold(sec) if T < holding then return end; holding = T + sec + 0.1; local i = { KeyCode = Enum.KeyCode.Unknown, UserInputType = Enum.UserInputType.MouseButton1 }; if process.args[5] == "touch" then local H = env.require(clientDir.Hud); H.press.attack(true); task_.delay(sec, function() H.press.attack(false) end) return end; uis.InputBegan.fire(i, false); task_.delay(sec, function() uis.InputEnded.fire(i, false) end) end
local lvs = {}
RS:FindFirstChild("Net"):FindFirstChild("Fx").OnClientEvent:Connect(function(k, a, b, c, d, n) if k == "cut" and b == "heavy" and n then lvs[n] = (lvs[n] or 0) + 1 end end)
local lastPlan, planned, seen, start, fight, finish, nextAct = nil, {}, {}, T, nil, nil, 0
local jump, lastB, maxErr = 0, nil, 0
local frame = 0
local bot: any = nil
local function m_keys(t) local o = {}; for k in t do table.insert(o, k) end; return o end
local lastStep, stepLog, skipped, fork, pickN, wasDown, downs, wrongs = nil, {}, false, nil, 1, false, 0, 0
-- 部品の位置を書き出す（tools/rbx_shot.py が絵にする）。重なりは ZIndex の順
local function dump(path: string, gui: any)
	local out, W, H = {}, 751, 390
	local function walk(o, x, y, w, h, clip, k0, xf, r0) -- xf・r0: 親の傾き（中心のまわりに回す）
		local kids = {}
		for i, k in o._kids do if k.Visible ~= false and k.ClassName ~= "BillboardGui" and (k.Size or k.ClassName == "ImageLabel") and type(k.Size) ~= "number" then table.insert(kids, { k.ZIndex or 1, i, k }) end end
		table.sort(kids, function(a, b) return a[1] == b[1] and a[2] < b[2] or a[1] < b[1] end)
		for _, q_ in kids do
			local k = q_[3]
			local z, p, a = k.Size or rb.UDim2.new(), k.Position or rb.UDim2.new(), k.AnchorPoint or rb.Vector2.new()
			local sc = k0
			local us = M_.FindFirstChildOfClass(k, "UIScale"); if us then sc = k0 * us.Scale end
			local kw, kh = z.X.Scale * w + z.X.Offset * sc, z.Y.Scale * h + z.Y.Offset * sc
			if us then kw, kh = (z.X.Scale * w + z.X.Offset * k0) * us.Scale, (z.Y.Scale * h + z.Y.Offset * k0) * us.Scale end
			local kx, ky = x + p.X.Scale * w + p.X.Offset * k0 - a.X * kw, y + p.Y.Scale * h + p.Y.Offset * k0 - a.Y * kh
			local uc = M_.FindFirstChildOfClass(k, "UICorner"); local cn = uc and uc.CornerRadius and uc.CornerRadius.Scale * math.min(kw, kh) + uc.CornerRadius.Offset * k0 or nil
			local own, f, r1 = k.Rotation or 0, xf, (r0 or 0) + (k.Rotation or 0)
			if own ~= 0 then local mx, my, t = kx + kw / 2, ky + kh / 2, math.rad(own); f = function(u, v) u, v = mx + (u - mx) * math.cos(t) - (v - my) * math.sin(t), my + (u - mx) * math.sin(t) + (v - my) * math.cos(t); if xf then return xf(u, v) end; return u, v end end
			local bx, by = kx, ky; if f then local u, v = f(kx + kw / 2, ky + kh / 2); bx, by = u - kw / 2, v - kh / 2 end
			local c = clip
			if k.ClipsDescendants then c = { kx, ky, kx + kw, ky + kh }; if clip then c = { math.max(c[1], clip[1]), math.max(c[2], clip[2]), math.min(c[3], clip[3]), math.min(c[4], clip[4]) } end end
			local ug, gr = M_.FindFirstChildOfClass(k, "UIGradient"), nil
			if ug then gr = { rot = ug.Rotation or 0, c = {}, a = {} }
				for _, q in ug.Color and ug.Color.Keypoints or {} do table.insert(gr.c, { q.Time, q.Value.R, q.Value.G, q.Value.B }) end
				for _, q in ug.Transparency and ug.Transparency.Keypoints or {} do table.insert(gr.a, { q.Time, q.Value }) end end
			if (k.BackgroundTransparency or 0) < 1 and k.BackgroundColor3 then local i = k.BackgroundColor3; table.insert(out, { kind = "f", b = { bx, by, kw, kh }, c = { i.R, i.G, i.B }, a = 1 - (k.BackgroundTransparency or 0), rot = r1, clip = c, g = gr, cn = cn }) end
			if (k.ClassName == "ImageLabel" or k.ClassName == "ImageButton") and k.Image and k.Image ~= "" then
				local q, s_, i = k.ImageRectOffset or rb.Vector2.new(), k.ImageRectSize or rb.Vector2.new(), k.ImageColor3 or rb.Color3.new(1, 1, 1)
				table.insert(out, { kind = "i", id = k.Image, r = { q.X, q.Y, s_.X, s_.Y }, b = { bx, by, kw, kh }, c = { i.R, i.G, i.B }, a = 1 - (k.ImageTransparency or 0), rot = r1, clip = c, cn = cn, fit = k.ScaleType and tostring(k.ScaleType) or "", tile = k.TileSize and { k.TileSize.X.Scale, k.TileSize.Y.Scale } or nil })
			end
			if k.ClassName == "TextLabel" and (k.Text or "") ~= "" then local i = k.TextColor3; table.insert(out, { kind = "t", al = tostring(k.TextXAlignment), text = k.Text, size = k.TextSize, b = { kx, ky, kw, kh }, c = { i.R, i.G, i.B }, a = 1, rot = 0 }) end
			local st = M_.FindFirstChildOfClass(k, "UIStroke")
			if st and (st.Transparency or 0) < 1 then local i, t, a_ = st.Color, st.Thickness or 1, 1 - (st.Transparency or 0); for _, e in { { kx - t, ky - t, kw + 2 * t, t }, { kx - t, ky + kh, kw + 2 * t, t }, { kx - t, ky, t, kh }, { kx + kw, ky, t, kh } } do table.insert(out, { kind = "f", b = e, c = { i.R, i.G, i.B }, a = a_, rot = 0, clip = clip }) end end
			walk(k, kx, ky - (k.ClassName == "ScrollingFrame" and k.CanvasPosition and k.CanvasPosition.Y or 0), kw, kh, c, sc, f, r1)
		end
	end
	if gui.ScreenInsets == Enum.ScreenInsets.None then walk(gui, -46.5, 0, 844, H, nil, 1) else walk(gui, 0, 0, W, H, nil, 1) end -- 端まで使う画面は、切り欠きの下にも描く
	fs.writeFile(path, serde.encode("json", out))
end
if VILLAGE then -- 里：歩く・話す・調べる・待ち合わせ・出発・失敗してからのやり直し
	local V_, Hud, Act = env.require(shared.Village), env.require(clientDir.Hud), RS.Net.Act
	local bad, won = 0, process.args[6] == "won"
	local tick; function tick(sec, dir) for _ = 1, math.floor(sec * 60) do
		T += 1 / 60; table.sort(queue, function(a, b) return a[1] < b[1] end)
		while queue[1] and queue[1][1] <= T do local q = table.remove(queue, 1); run(q[2], table.unpack(q[3], 1, q[3].n)) end
		local c = player.Character; local r, h = c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
		if r and h then local d = dir and dir(r) or V.zero; h.MoveDirection = d; local v = r.Anchored and V.zero or d * (h.WalkSpeed or 0); r.AssemblyLinearVelocity = V.new(v.X, r.AssemblyLinearVelocity.Y, v.Z); r.CFrame += v / 60 end
		for _, f in steps do local good, e = xpcall(f, function(m) return m .. debug.traceback() end, 1 / 60); if not good then print("画面のエラー", e); errors += 1; if errors > 3 then process.exit(1) end end end
		Run.Heartbeat.fire(1 / 60)
	end end
	local function root() return player.Character.HumanoidRootPart end
	local function air(sec, dir) -- 重さのある世界で、少しずつ進める
		local hi, r, h = 0, root(), player.Character:FindFirstChildOfClass("Humanoid")
		local vy, last, fl = 0, r.AssemblyLinearVelocity.Y, 2.9
		h.FloorMaterial = Enum.Material.Slate
		for _ = 1, sec * 60 do
			tick(1 / 60, dir)
			if h.PlatformStand then vy = 0; hi = math.max(hi, r.Position.Y - fl); last = 0; continue end
			local w = r.AssemblyLinearVelocity.Y; if w ~= last and w ~= 0 then vy = w end
			vy -= 196.2 / 60
			r.CFrame += V.new(0, vy / 60, 0)
			if r.Position.Y <= fl then r.CFrame = CF.new(r.Position.X, fl, r.Position.Z) * r.CFrame.Rotation; vy = 0; h.FloorMaterial = Enum.Material.Slate else h.FloorMaterial = Enum.Material.Air end
			r.AssemblyLinearVelocity = V.new(r.AssemblyLinearVelocity.X, vy, r.AssemblyLinearVelocity.Z); last = vy; hi = math.max(hi, r.Position.Y - fl)
		end
		return hi / 3.2
	end
	local function ok(n, v, more) print(v and "○" or "✗", n, more or ""); if not v then bad += 1 end end
	local function shown() local s = {}; local function w(o) for _, k in o._kids do if k.Visible ~= false and k.Enabled ~= false then if k.ClassName == "TextLabel" then table.insert(s, k.Text) end; w(k) end end end; w(Hud.gui); return s end
	local looked, said, menus, pap = nil, {}, {}, nil
	local l0, s0, m0, p0 = Hud.look, Hud.say, Hud.menu, Hud.paper
	Hud.look = function(s, w) looked = s; return l0(s, w) end
	Hud.say = function(l, f, e) for _, x in l do table.insert(said, x) end; return s0(l, f, e) end
	Hud.menu = function(a, b, l) if a then table.insert(menus, l) end; return m0(a, b, l) end
	Hud.paper = function(a, b) pap = a or pap; return p0(a, b) end
	local function key(k) uis.InputBegan.fire({ KeyCode = Enum.KeyCode[k], UserInputType = Enum.UserInputType.Keyboard }, false); tick(0.4) end
	local function go(x, y, near) -- 建物に当たらずに歩けるかも見る
		local a = T
		while T - a < 25 do
			local r = root(); local px, py = -r.Position.X / 3.2, r.Position.Z / 3.2
			if math.sqrt((px - x) ^ 2 + (py - y) ^ 2) < near then return true end
			assert(Rules.edge(V_, px, py) < 0.6, "里の外")
			for _, b in V_.solid do local q = math.rad(b[3]); local dx, dy = px - b[1], py - b[2]; local u, v = dx * math.cos(q) + dy * math.sin(q), -dx * math.sin(q) + dy * math.cos(q); if math.abs(u) < b[4] / 2 + 0.15 and math.abs(v) < b[5] / 2 + 0.15 then print("物の中", px, py, b[1], b[2]); return false end end
			tick(1 / 60, function() return V.new(-(x - px), 0, y - py).Unit end)
		end
		return false
	end
	tick(22)
	do -- スタート画面 → 始める → 始まりの映像 → 里（帰ってきた人には、出ない）
		local Ti, Af = env.require(clientDir.Title), env.require(clientDir.After)
		if process.env.JO == "3" then -- 序章から、里へ着く
			ok("スタート画面は出ず、見つけられる所が流れる", not Ti.on and Af.on); tick(26); ok("里で始まる", not Af.on and player:GetAttribute("Start") == 1 and not Hud.choosing(), player:GetAttribute("Start"))
			print("エラー", errors, "だめ", bad); process.exit(0)
		end
		if won then ok("帰った時は、スタート画面が出ない", not Ti.on) else
			ok("スタート画面が出て、歩けない", Ti.on and Hud.choosing() and not Af.on)
			if process.env.UI == "title" then local cv = player:FindFirstChild("PlayerGui"):FindFirstChild("Loading")
				cv.AbsoluteSize = rb.Vector2.new(844, 390); for _ = 1, 300 do tick(1.01 / 60); Run.RenderStepped.fire(1 / 60) end
				if process.env.N == "3" then Ti.go(); M_.PreloadAsync = function() task_.wait(0.12) end; for _, o in M_.GetDescendants(cv) do if o.ClassName == "Frame" then o.AbsoluteSize = rb.Vector2.new(330, 9) end end; for _ = 1, (tonumber(process.env.AT) or 3) * 60 do tick(1.01 / 60); Run.RenderStepped.fire(1 / 60) end end
				if process.env.N == "2" then env.require(clientDir.Option).open(true); tick(0.5) end
				dump("/tmp/ui.json", cv); print("エラー", errors); process.exit(0) end
			Ti.go(); tick(3); ok("始めると、まずロード画面が出る", not Af.on and player:FindFirstChild("PlayerGui"):FindFirstChild("Loading"):GetAttribute("Go") == true); tick(13); ok("その後、始まりの映像が流れる", Af.on and not Hud.choosing())
			if process.env.JO == "1" then -- 序章へ発つ。行けなかった時は、里の映像から始める
				tick(14); ok("石が砕けた後、序章へ発つ", not Af.on and #trips == 1 and trips[1].data.chapter == "jo" and player:GetAttribute("Going") == true, serde.encode("json", trips))
				tick(4); player:SetAttribute("Going", nil); tick(2); ok("行けなければ、見つけられる所から", Af.on); tick(28); ok("里で始まる", not Af.on and player:GetAttribute("Start") == 1)
				print("エラー", errors, "だめ", bad); process.exit(0)
			end
			if process.env.UI then Af.skip() else tick(20); ok("二人が立つ", RS.Models ~= nil and Af.on); tick(26) end
			tick(1); ok("映像の後、里を歩ける", not Af.on and player:GetAttribute("Start") == 1, player:GetAttribute("Start"))
		end
	end
	if process.env.JO == "2" then -- 進んでいる人が、書き物から序章へ
		player:SetAttribute("Start", 2); player:SetAttribute("Cleared", "yakusoku,iginashi"); tick(2)
		local Tm = env.require(clientDir.Tome); key("B"); Tm.read(1, 1); tick(0.5); ok("序章の頁が開く", Tm.at() == 1); dump("/tmp/ui_jo_2.json", Hud.gui)
		local n = #trips; Tm.asobu(); tick(3); ok("序章へ発つ", #trips == n + 1 and trips[#trips].data.chapter == "jo", serde.encode("json", trips)); ok("進み具合は、そのまま", player:GetAttribute("Cleared") == "yakusoku,iginashi" and player:GetAttribute("Start") == 2)
		print("エラー", errors, "だめ", bad); process.exit(0)
	end
	if process.env.UI then -- 画面を絵にする（UI=book など）
		local shots = { book = function() player:SetAttribute("Seen", "katashiro,gaki,oni,kamaitachi"); player:SetAttribute("Kills", '{"gaki":4,"oni":1}'); tick(0.2); key("B"); player:SetAttribute("Seen", "katashiro,gaki,karakasa,oni,kamaitachi"); Hud.bookPick(tonumber(process.env.N) or 2); tick(0.2) end }
		local function rich() for k, v in { Kyo = "shiranagashi,honeshigure,mumei", Mat = '{"kami":9,"tsume":3,"hone":6,"abura":2,"ke":4,"byo":3,"nuno":2,"tsuno":1,"tama":12}', Gear = '{"mumei":2,"shiranagashi":1,"honeshigure":0}', Charms = "kakewan", Charm = "kakewan", Blade = "shiranagashi", BladeLv = 1, Kills = '{"gaki":14,"oni":2}' } do player:SetAttribute(k, v) end end
		local G = env.require(clientDir.Gear)
		local other
		shots.forge = function() rich(); G.open("forge"); G.pick(tonumber(process.env.N) or 6) end
		shots.yado = function() -- 刀に力を宿す画面。N=1: 二つ宿した所
			rich(); player:SetAttribute("Gear", '{"mumei":2,"shiranagashi":1,"honeshigure":0,"yakusoku":3,"nureba":0,"yamaoroshi":0,"kumoi":0,"uemura":1}'); player:SetAttribute("Naji", '{"mumei":50,"yakusoku":50,"nureba":23,"uemura":50,"yamaoroshi":7}')
			player:SetAttribute("Yados", process.env.N == "1" and '{"shiranagashi":"yakusoku,uemura"}' or "{}"); G.open("forge"); if process.env.BLADE ~= "0" then G.souls(true) end
		end
		shots.charm = function() rich(); G.open("forge"); local H = Hud.gui; for _, o in M_.GetDescendants(H) do if o.ClassName == "TextButton" and rawget(o, "_tab") then end end; G.tabTo("charm"); G.pick(tonumber(process.env.N) or 1) end
		shots.forged = function() rich(); G.open("forge"); G.forged("yakusoku", 0) end
		shots.kit = function() rich(); G.open("kit"); if process.env.SKIN then player:SetAttribute("Skin", process.env.SKIN) end; local b, c = process.env.BLADE, process.env.N; if b and b ~= "" then player:SetAttribute("Gear", `\{"mumei":2,"{b}":1}`); player:SetAttribute("Blade", b) end; if c and c ~= "" then player:SetAttribute("Charms", c); player:SetAttribute("Charm", c) end; tick(0.3) end
		shots.result = function()
			local X = env.require(clientDir.Result); local party = process.env.N == "2"
			X.open({ sec = 107, list = party and { { id = 11, name = "bot", parry = 9, hurt = 3, fell = 0, rank = "秀" }, { id = 2, name = "Taro_2010", parry = 4, hurt = 8, rank = "良" }, { id = 3, name = "さくら", parry = 12, hurt = 1, rank = "極" } } or { { id = 11, name = "bot", parry = 9, hurt = 1, fell = 0, rank = "極" } } }, party and { kami = 9, tsume = 5, hone = 2, abura = 1, ke = 2, kama = 1, byo = 3, nuno = 2, tsuno = 2, tama = 9 } or { byo = 3, nuno = 2, tsuno = 1, tama = 5 })
			for _ = 1, 60 do tick(0.3); Run.RenderStepped.fire(1 / 60) end
			if process.env.TAP then X.rush() end
			dump("/tmp/ui.json", player:FindFirstChild("PlayerGui"):FindFirstChild("Result")); print("エラー", errors); process.exit(0)
		end
		shots.musou = function() -- 切り込み（AT=1）と、続いている間の縁
			local X, Y = env.require(clientDir.Cut), env.require(clientDir.Styles)
			local n = ({ "mumei", "shiranagashi", "uemura", "honeshigure", "tsujikaze", "yakusoku", "nureba", "yamaoroshi", "mizukagami", "yonaki", "hataori", "yatsuka", "hyoka", "wadachi", "shirasawari", "muen", "yuibi", "kyubi", "guren", "hatsuhi", "pc" })[tonumber(process.env.N) or 1]
			if process.env.AT then X.play("無双", C.musou.of[n].name, Y[n].hot, 9) else for _ = 1, 90 do X.edge(true, Y[n].hot, 0.8, 1 / 30) end end
			tick(0.4); dump("/tmp/ui.json", player:FindFirstChild("PlayerGui"):FindFirstChild("Cut")); print("エラー", errors); process.exit(0)
		end
		shots.trial = function() -- 試し斬り。N=1〜5 の見せ場、BLADE=刀の番号
			rich(); if process.env.BLADE == "18" then table.insert(env.require(shared.Forge).swordOrder, "pc"); player:SetAttribute("Gear", '{"mumei":0,"pc":0}') end; G.open("forge"); G.pick(tonumber(process.env.BLADE) or 6); if process.env.SKIN ~= "" then player:SetAttribute("Skin", process.env.SKIN) end; G.try(); tick(0.5); local Tr = env.require(clientDir.Trial); Tr.show(({ "all", "slash", "heavy", "ougi", "musou" })[tonumber(process.env.N) or 4]); local pup, Pu = {}, env.require(clientDir.Puppet); local up = Pu.update
Pu.update = function(self, ...) pup[self] = true; return up(self, ...) end
local Tn = env.require(clientDir.Trial)
env.game:GetService("RunService"):BindToRenderStep("zz", 0, function() local c = Tn.now(); if c and c.pos then local k = env.workspace.CurrentCamera; k.CFrame = env.CFrame.lookAt(c.pos, c.look); k.FieldOfView = c.fov end end)
local SW = env.require(shared.Swords); local Sp = env.require(clientDir.Spirit); local hd = Sp.hide; Sp.hide = function(k, sec) hd(k, 99) end
local function cf(c) return { c:GetComponents() } end
local all = {}
for f = 0, tonumber(process.env.FC) - 1 do
	tick(f == 0 and tonumber(process.env.F0) or tonumber(process.env.FD))
	pup = {}; tick(1 / 60)
	local o = { cam = cf(env.workspace.CurrentCamera.CFrame), fov = env.workspace.CurrentCamera.FieldOfView, parts = {}, bones = {}, bb = {} }
	for p in pup do if (p:at("Hips").Position - Tn.now().look).Magnitude > 60 then continue end
		local l = {}; for i, k in p.names do l[k] = cf(p.root * p.X[i]) end; for k, c in p.extra or {} do if not l[k] and c.GetComponents then l[k] = cf(p.root * c) end end
		for _, q in p.model:GetDescendants() do if q.Name == "Hikitsune" then table.insert(o.parts, { name = q.Name, cf = cf(q.CFrame), size = { q.Size.X, q.Size.Y, q.Size.Z }, t = q.Transparency }) end end
		local see, hl = 1, nil; for _, q in p.model:GetDescendants() do if q.Name == "M_Upper" or q.Name == "M_Body" or q.Name == "M_Body1" then see = 1 - (q.Transparency or 0) elseif q.ClassName == "Highlight" and q.Enabled ~= false then hl = { q.FillColor.R, q.FillColor.G, q.FillColor.B, q.FillTransparency or 0, q.OutlineColor and q.OutlineColor.R or 1, q.OutlineColor and q.OutlineColor.G or 1, q.OutlineColor and q.OutlineColor.B or 1, q.OutlineTransparency or 0 } end end
		table.insert(o.bones, { who = p.who, skin = p.skin, blade = p.blade, tucked = p.tucked, l = l, z = p.m, see = see, hl = hl }) end
	local function ims(g, rot, out_)
		for _, k in g._kids do
			if k.ClassName == "Frame" then ims(k, k.Rotation or 0, out_)
			elseif k.ClassName == "ImageLabel" and k.Visible ~= false then
				local gr; for _, u in k._kids do if u.ClassName == "UIGradient" and u.Enabled ~= false and u.Transparency then gr = { r = u.Rotation or 0, k = {} }; local T = u.Transparency; for _, q in (type(T) == "table" and (T.Keypoints or T)) or T.Keypoints do table.insert(gr.k, { q.Time, q.Value }) end end end
				local c, ps, sz, an = k.ImageColor3, k.Position, k.Size, k.AnchorPoint
				table.insert(out_, { n = tostring(k.Image), z = k.ZIndex or 1, off = { k.ImageRectOffset and k.ImageRectOffset.X or 0, k.ImageRectOffset and k.ImageRectOffset.Y or 0 }, rs = { k.ImageRectSize and k.ImageRectSize.X or 0, k.ImageRectSize and k.ImageRectSize.Y or 0 }, t = k.ImageTransparency or 0, col = c and { c.R, c.G, c.B } or { 1, 1, 1 }, rot = k.Rotation or 0, hold = rot, pos = { ps and ps.X.Scale or 0, ps and ps.Y.Scale or 0 }, size = { sz and sz.X.Scale or 1, sz and sz.Y.Scale or 1 }, an = { an and an.X or 0, an and an.Y or 0 }, gr = gr, po = { ps and ps.X.Offset or 0, ps and ps.Y.Offset or 0 }, so = { sz and sz.X.Offset or 0, sz and sz.Y.Offset or 0 } })
			end
		end
	end
	local function v3(v) return v and { v.X, v.Y, v.Z } or { 0, 0, 0 } end
	for _, p in env.workspace:FindFirstChild("Fx"):GetDescendants() do
		if (p.ClassName == "SurfaceGui" or p.ClassName == "BillboardGui") and p.Parent and p.Parent.CFrame and p.Enabled ~= false then
			local im = {}; ims(p, 0, im)
			if #im > 0 then table.insert(o.bb, { gui = p.ClassName == "BillboardGui", cf = cf(p.Parent.CFrame), size = p.ClassName == "BillboardGui" and { p.Size.X.Scale, p.Size.Y.Scale } or { p.Parent.Size.X, p.Parent.Size.Z }, so = v3(p.StudsOffset), sw = v3(p.StudsOffsetWorldSpace), im = im, face = p.ClassName == "SurfaceGui" and p.Face and (tostring(p.Face.Name or p.Face)) or nil, s3 = v3(p.Parent.Size), cv = p.ClassName == "SurfaceGui" and p.CanvasSize and { p.CanvasSize.X, p.CanvasSize.Y } or nil }) end
		elseif p.ClassName == "Beam" and not p.Texture and p.Attachment0 and (rawget(p.Attachment0, "WorldPosition") or p.Attachment0.Position) and p.Attachment0.Parent.CFrame and p.Enabled ~= false then
			local h = p.Attachment0.Parent.CFrame
			local w0, w1 = rawget(p.Attachment0, "WorldPosition"), rawget(p.Attachment1, "WorldPosition"); local a, b = w0 or h * p.Attachment0.Position, w1 or p.Attachment1.Parent.CFrame * p.Attachment1.Position; local tk; if w0 and p.Transparency then tk = {}; for _, k in p.Transparency.Keypoints do table.insert(tk, { k.Time, k.Value }) end end
			local c = p.Color and (p.Color.Keypoints and p.Color.Keypoints[1].Value or p.Color)
			local tr = p.Transparency and (p.Transparency.Keypoints and p.Transparency.Keypoints[1].Value) or 0.4
			table.insert(o.bb, { a = v3(a), b = v3(b), w = { p.Width0, p.Width1 }, c = { c and c.R or 1, c and c.G or 1, c and c.B or 1 }, t = tr, tk = tk })
		elseif p.ClassName == "MeshPart" and p.CFrame and p.Size and (p.Transparency or 0) < 0.9 then
			table.insert(o.parts, { name = p.Name, cf = cf(p.CFrame), size = v3(p.Size) })
		end
	end
	for _, p in env.workspace:FindFirstChild("Trial") and env.workspace.Trial:GetDescendants() or {} do if p.CFrame and p.Size and p.ClassName ~= "Attachment" then table.insert(o.parts, { name = p.Name, cf = cf(p.CFrame), size = v3(p.Size), doll = true }) end end
	for _, q in env.workspace:GetDescendants() do if (q.Name == "Hikari" or q.Name == "DanIta") and (q.Transparency or 0) < 0.99 and q.CFrame.Y > -100 then table.insert(o.parts, { name = q.Name, cf = cf(q.CFrame), size = { q.Size.X, q.Size.Y, q.Size.Z }, t = q.Transparency, col = { q.Color.R, q.Color.G, q.Color.B } }) end end
	o.rb, o.em, o.time, o.mp = {}, {}, f / 30, {}
	for _, q in env.workspace:GetDescendants() do local a, b = string.match(tostring(q.Name), "^(%a+)_(.+)$"); if q.Size and q.CFrame and ((a == "kami") or ({ kaminari = 1, naraku = 1, namidaame = 1, ieji = 1 })[a] and not ({ Blade = 1, Hilt = 1, Sheath = 1 })[b]) and q.CFrame.Y > -100 and (q.Transparency or 0) < 0.98 then table.insert(o.mp, { name = q.Name, cf = cf(q.CFrame), size = v3(q.Size), t = q.Transparency or 0 }) end end
	local function ks(q, one) if not q then return nil end; local l = {}; for _, k in (q.Keypoints or { q }) do local v = k.Value; if v and type(v) ~= "number" then table.insert(l, { k.Time, v.R, v.G, v.B }) elseif v then table.insert(l, { k.Time, v, k.Envelope or 0 }) end end; if #l == 0 and q.R then l = { { 0, q.R, q.G, q.B }, { 1, q.R, q.G, q.B } } end; return l end
	local function wcf(a) local c = rawget(a, "WorldCFrame"); if c then return c end; local w = rawget(a, "WorldPosition"); if w then return env.CFrame.new(w) end; local h = a.Parent and a.Parent.CFrame; if not h then return nil end; local k = rawget(a, "CFrame"); return h * (k or env.CFrame.new(a.Position or env.Vector3.zero)) end
	local function nr(q, d) if not q then return { d, d } end; if type(q) == "number" then return { q, q } end; return { q.Min, q.Max } end
	for _, p in env.workspace:FindFirstChild("Fx"):GetDescendants() do
		if p.ClassName == "Beam" and p.Texture and p.Attachment0 and p.Attachment1 and p.Enabled ~= false then
			local a, b = wcf(p.Attachment0), wcf(p.Attachment1)
			if a and b then table.insert(o.rb, { a = cf(a), b = cf(b), c = { p.CurveSize0 or 0, p.CurveSize1 or 0 }, w = { p.Width0 or 1, p.Width1 or 1 }, n = tostring(p.Texture), tm = tostring(p.TextureMode), tl = p.TextureLength or 1, ts = p.TextureSpeed or 1, to = rawget(p, "_to") or 0, col = ks(p.Color), tr = ks(p.Transparency), br = p.Brightness or 1, le = p.LightEmission or 0 }) end
		elseif p.ClassName == "Trail" and p.Attachment0 and p.Attachment1 then
			local a, b = wcf(p.Attachment0), wcf(p.Attachment1); p._id = p._id or {}; if a and b then table.insert(o.em, { trail = true, id = tostring(p._id), on = p.Enabled ~= false, a = v3(a.Position), b = v3(b.Position), life = p.Lifetime or 2, n = p.Texture and tostring(p.Texture) or nil, col = ks(p.Color), tr = ks(p.Transparency), le = p.LightEmission or 0 }) end
		elseif p.ClassName == "ParticleEmitter" and p.Parent then
			local h = p.Parent.ClassName == "Attachment" and wcf(p.Parent) or p.Parent.CFrame; p._id = p._id or {}
			local n = rawget(p, "_em") or 0; rawset(p, "_em", 0)
			if h and (n > 0 or (p.Rate or 20) > 0 or rawget(p, "_seen")) then rawset(p, "_seen", true); table.insert(o.em, { id = tostring(p._id), cf = cf(h), box = p.Parent.ClassName ~= "Attachment" and v3(p.Parent.Size) or { 0, 0, 0 }, emit = n, rate = p.Enabled ~= false and (p.Rate or 20) or 0, n = tostring(p.Texture), life = nr(p.Lifetime, 1), sp = nr(p.Speed, 5), sa = p.SpreadAngle and { p.SpreadAngle.X, p.SpreadAngle.Y } or { 0, 0 }, acc = v3(p.Acceleration), drag = p.Drag or 0, size = ks(p.Size) or { { 0, 1, 0 }, { 1, 1, 0 } }, sq = ks(p.Squash), tr = ks(p.Transparency), col = ks(p.Color), le = p.LightEmission or 0, li = p.LightInfluence or 0, br = p.Brightness or 1, rot = nr(p.Rotation, 0), rs = nr(p.RotSpeed, 0), fl = p.FlipbookLayout and tostring(p.FlipbookLayout.Name or p.FlipbookLayout) or "", fm = p.FlipbookMode and tostring(p.FlipbookMode.Name or p.FlipbookMode) or "", fs = p.FlipbookStartRandom == true, orient = p.Orientation and tostring(p.Orientation.Name or p.Orientation) or "", ball = p.ShapeInOut ~= nil and string.find(tostring(p.ShapeInOut.Name or p.ShapeInOut), "Inward") ~= nil, dir = p.EmissionDirection and tostring(p.EmissionDirection.Name or p.EmissionDirection) or "Top" }) end
		end
	end
	table.insert(all, o)
end
fs.writeFile("/tmp/claude-0/s/610201669388/scratchpad/h/fx_og_kaminari_4.json", env.game:GetService("HttpService"):JSONEncode({ sw = SW['kaminari'], f = all, name = env.require(shared.Config).ougi.of['kaminari'].name })); print("書いた", errors); process.exit(0)
		end
		shots.omen = function() rich(); player:SetAttribute("Mat", '{"zeni":640,"maga":12}'); player:SetAttribute("Kzs", "heno,tsubaki"); player:SetAttribute("KzN", "heno"); if (process.env.SK or "") ~= "" then player:SetAttribute("Skins", process.env.SK) end; local W = env.require(clientDir.Omenya); W.open(function() end, true); local i = tonumber(process.env.N) or 0; if i > 0 then W.pick(({ "ryu", "ichimegasa", "tsubaki", "jibun" })[i]) end; tick(0.6); Hud.gui = Hud.gui.Parent:FindFirstChild("Omenya") end
		shots.dress = function() rich(); player:SetAttribute("Skins", process.env.MAGA and "" or (process.env.SK or "") ~= "" and process.env.SK or "kyubi"); if process.env.MAGA then player:SetAttribute("Mat", '{"maga":' .. process.env.MAGA .. "}") end; G.open("kit"); G.dress(); local Wd = env.require(clientDir.Wardrobe); if (tonumber(process.env.N) or 0) >= 10 then Wd.who("yoko") end; for _ = 1, (tonumber(process.env.N) or 0) % 10 do Wd.step(1) end; tick(0.5); if (process.env.OSU or "") ~= "" then Wd.swap(); tick(0.4) end; Hud.gui = Hud.gui.Parent:FindFirstChild("Wardrobe") end
		shots.note = function() local St = env.require(shared.Story); if process.env.CH then local a, b = St[env.require(shared.Stage).n], St[tonumber(process.env.CH)]; local l = {}; for i, c in b.clues do table.insert(l, c[1]) end; a.clues, a.note = b.clues, b.notes and b.notes[1].note or b.note; State:SetAttribute("Clues", table.concat(l, ",")) end; if process.env.LONG then St[1].note[1].list[3], St[1].note[1].list[1] = "もう一度、右から髪を梳いてもらうこと", "連れ合い（名の所だけ、欠けている）" end; local Nt = env.require(clientDir.Note); Nt.open(); tick(1); for i = 1, tonumber(process.env.N) or 0 do Nt.pick(({ 1, 1, 2, 2 })[i]); tick(0.4) end; Hud.gui = Hud.gui.Parent:FindFirstChild("Note") end
		shots.fuda = function() -- 八章：独り言の帳面。N=1: 分け終えた所
			local Fu = env.require(clientDir.Fuda); Fu.open(); tick(0.5)
			if process.env.N == "1" then for i, w in env.require(shared.Yu).words do Hud.notePick(i == 3 and 1 or w.of) end; Fu.count(8) else for _, v in { 2, 1, 3 } do Hud.notePick(v) end end
			tick(0.5); Hud.gui = Hud.gui.Parent:FindFirstChild("Fuda")
		end
		shots.tomo = function() -- お供を選ぶ画面。N=1: 豆狸, 2: 猫又、BLADE=品
			rich(); player:SetAttribute("Tomos", "mamedanuki,nekomata"); player:SetAttribute("Tomo", "mamedanuki"); player:SetAttribute("Ido", "nigiri,koma,suzu,temari,chawan"); player:SetAttribute("Gave", "nigiri,suzu"); tick(0.2)
			local T = env.require(clientDir.Otomo); T.open(process.env.N == "2" and "nekomata" or "mamedanuki"); if process.env.BLADE and process.env.BLADE ~= "" then T.show(process.env.BLADE) end
		end
		shots.see = function() -- 間に入った屏風だけが透ける
			local Z, map = env.require(clientDir.Zoom), new("Folder")
			local function put(x, z, sx, sz) local p = new("MeshPart"); p.Size, p.CFrame, p.Parent = V.new(sx, 8, sz), CF.new(x, 4, z), map; return p end
			local a, b, c = put(0, 10, 17, 1), put(0, -20, 17, 1), put(30, 10, 17, 1)
			for i = 1, 60 do Z.see(1 / 60, map, V.new(0, 5, 20), V.new(0, 3, 0), V.new(0, 5, -12)) end
			print("透ける", a.LocalTransparencyModifier, "奥", b.LocalTransparencyModifier, "横", c.LocalTransparencyModifier)
			for i = 1, 120 do Z.see(1 / 60, map, V.new(0, 5, 8), V.new(0, 3, 0), nil) end
			print("戻る", a.LocalTransparencyModifier)
		end
		shots.paper = function() if process.env.N == "2" then Hud.paper("祖母　きわ\n女房　とよ\n長男　松吉\n長女　はつ\n次男　竹", "この家の者、五人。\n一番上の行だけ、墨で塗りつぶされている。\n……膳は、六つある。") else Hud.paper("米 三俵\n残る家の者 五人へ", "村の寄合の控え。\n誰に渡すのか、名の所だけが、\n墨で塗りつぶされている。") end end
		shots.pads = function() -- ボタンの並び。N=0/1: 狩り, 2: 村
			local n = process.env.N or "0"; local town = n == "2"
			Hud.pad.jump.o.Visible = true
			if not town then Hud.gauge(0.7); Hud.me(82, 3) end
			tick(1)
			if town then Hud.look("ハツと話す", "話す") else
				Hud.inTown = false; Hud.look(nil); for _, q in Hud.pad do q.o.Visible = true end
				for _, k in Hud.gui:GetChildren() do if k.ClassName == "TextButton" and k.AnchorPoint and k.AnchorPoint.X == 1 and k.AnchorPoint.Y == 0 then k.Visible = false end end
			end
			local g0 = Hud.guide; Hud.guide = function() end; g0(nil); Hud.look = function() end
			other = Hud.gui
		end
		shots.hud = function()
			Hud.guide("家の中を調べる", "席の持ち物を見て、持ち主のいない席に椀を置く"); Hud.look("地蔵に手を合わせる"); Hud.gauge(1, "ready"); Hud.me(62, 2)
			Hud.say({ "霧竹の森へ入った木こりが四人、まだ帰らない。門は開けてあるわ。支度ができたら、行きなさい" }); tick(1.5)
		end
		shots.buff = function() -- N=1: 九尾, 2: ふつうの刀を重ねて
			local B = env.require(shared.Buff)
			B.give(player, process.env.N == "2" and "mizukagami" or "kyubi"); if process.env.N == "2" then B.give(player, "yakusoku") end
			Hud.me(62, 2); Hud.gauge(1, "on"); Hud.party({ { id = 1, name = "さくら", hp = 100, top = 100 }, { id = 2, name = "Taro_2010", hp = 45, top = 125 } }); Hud.buffs(B.live(player)); ok("三つまで", #B.live(player) == 3)
			Hud.buffCard(B.live(player)[1].id); tick(0.5); Hud.body.Visible = true
		end
		shots.menu = function() Hud.menu("この斧を、抜くか", "柄は、左手の形に、深く減っている", { { "抜く", function() end }, { "ほかを見る", function() end } }) end
		shots.book = function() rich(); player:SetAttribute("Seen", table.concat(env.require(shared.Yokai).order, ",")); local B = env.require(clientDir.Book); B.open(true); B.pick(tonumber(process.env.N) or 2) end
		shots.film = function() -- 書き物から、章の映像を見直す（UI=film N=1〜4）
		local Tome, Replay, Af = env.require(clientDir.Tome), env.require(clientDir.Replay), env.require(clientDir.After)
		local St_, was = env.require(shared.Stage), player:GetAttribute("Cleared")
		player:SetAttribute("Cleared", table.concat(St_.ids, ",") .. ",yo1,yo2,yo3"); tick(0.2)
		for n, q in env.require(shared.Tale).list do
			if n ~= tonumber(process.env.N) and not (q.key == "yo1" and process.env.N == "21" or q.key == "yo2" and process.env.N == "23" or q.key == "yo3" and process.env.N == "24") then continue end
			key("B"); Tome.read(n, 1); ok("読む " .. q.name, Tome.at() == n)
			local L0, map = lit.ClockTime, workspace:FindFirstChild("Map")
			Tome.watch(); local t0 = T
			while not Af.on and T - t0 < 60 do tick(0.5) end
			if process.env.STOP then Tome.shut(); Replay.on = false; Af.play(function() end, n - 1); tick(tonumber(process.env.STOP) or 1); other = Hud.gui.Parent:FindFirstChild("After"); return end -- 最後の場面だけを、途中で止めて撮る
			ok("映像が始まる " .. q.name, Af.on and St_.n == math.max(1, q.film[1]) and (q.film[1] == 0 or workspace:FindFirstChild("Scene") ~= nil and map.Parent == nil and root().Anchored), string.format("%.1f秒 部品%d", T - t0, workspace:FindFirstChild("Scene") and #workspace:FindFirstChild("Scene"):GetChildren() or 0))
			while Replay.on and T - t0 < 160 do tick(1) end
			ok("見終えて、頁へ戻る " .. q.name, not Replay.on and Tome.at() == n and map.Parent == workspace and St_.n == 1 and not root().Anchored and lit.ClockTime == L0 and workspace:FindFirstChild("Scene") == nil, string.format("%.1f秒 %s", T - t0, table.concat({ tostring(Replay.on), Tome.at(), tostring(map.Parent == workspace), St_.n, tostring(root().Anchored), tostring(lit.ClockTime), tostring(L0), tostring(workspace:FindFirstChild("Scene")) }, " ")))
			key("B"); key("B")
		end
		player:SetAttribute("Cleared", was); tick(0.2)
		end
		shots.tome = function() rich(); player:SetAttribute("Read", "paper,record"); player:SetAttribute("Cleared", process.env.BLADE == "0" and "" or "yakusoku,iginashi,futarizen"); tick(0.2); local Tm = env.require(clientDir.Tome); Tm.open(true); local k = tonumber(process.env.N) or 1; if k <= 4 then Hud.bookPick(k) else Tm.read((k - 5) // 4 + 1, (k - 5) % 4 + 1) end end
		shots.web = function() rich(); player:SetAttribute("Cleared", process.env.CL or "yakusoku,iginashi,futarizen"); tick(0.2); local Tm = env.require(clientDir.Tome); Tm.open(true); Hud.bookPick(5); local function ease() for _ = 1, 90 do Run.RenderStepped.fire(1 / 60) end end; if process.env.WHO then Tm.web.pick(process.env.WHO); ease() elseif process.env.N == "0" then Tm.web.all(); ease() end end
		shots.webtest = function() -- 指：なぞる・つまむ・端・押す・閉じている間は動かない
			shots.web(); local w, U = env.require(clientDir.Tome).web, services.UserInputService; local TT, bad_ = Enum.UserInputType.Touch, 0; w.view.AbsolutePosition = rb.Vector2.new(0, 0)
			local function say(a, good, x) if not good then bad_ += 1 end; print(good and "○" or "✗", a, x or "") end
			local function new(x, y) return { UserInputType = TT, Position = rb.Vector3.new(x, y, 0), UserInputState = Enum.UserInputState.Begin } end
			local function mv(i, x, y) i.Position = rb.Vector3.new(x, y, 0); U.InputChanged.fire(i, true) end
			local _, s0, x0, y0 = w.at(); local a = new(200, 120); U.InputBegan.fire(a, true); mv(a, 180, 120); mv(a, 150, 110); U.InputEnded.fire(a, true); local n1, s1, x1, y1 = w.at()
			say("なぞると動く", math.abs(x1 - x0 + 50) < 1.5 and math.abs(y1 - y0 + 10) < 1.5 and s1 == s0 and n1 == nil, string.format("%.1f %.1f", x1 - x0, y1 - y0))
			local p, q = new(150, 120), new(250, 120); U.InputBegan.fire(p, true); U.InputBegan.fire(q, true); mv(p, 125, 120); mv(q, 275, 120); local _, s2, x2 = w.at(); say("広げると大きく", math.abs(s2 / s1 - 1.5) < 0.02, s2 / s1); say("指の間は動かない", math.abs((200 - x2) / s2 - (200 - x1) / s1) < 1.5)
			mv(p, 199, 120); mv(q, 201, 120); local _, s3 = w.at(); say("縮めても、全体まで", s3 > 0.2 and s3 < s0 + 0.01, s3); U.InputEnded.fire(p, true); U.InputEnded.fire(q, true); say("二本の後は、押した事にならない", w.at() == nil)
			local b = new(200, 120); U.InputBegan.fire(b, true); for _ = 1, 40 do mv(b, 5000, 5000); mv(b, 200, 120) end; U.InputEnded.fire(b, true); local _, s4, x4, y4 = w.at(); say("端で止まる", x4 == x4 and math.abs(x4) < 3000 and math.abs(y4) < 3000)
			w.all(); for _ = 1, 120 do Run.RenderStepped.fire(1 / 60) end; local _, s5, x5, y5 = w.at(); local t = new(x5, y5); U.InputBegan.fire(t, true); U.InputEnded.fire(t, true); say("丸を押すと、その人", w.at() == "名無し", tostring(w.at()))
			for _ = 1, 120 do Run.RenderStepped.fire(1 / 60) end; local e = new(10, 250); U.InputBegan.fire(e, true); U.InputEnded.fire(e, true); say("外を押すと閉じる", w.at() == nil, tostring(w.at()))
			env.require(clientDir.Tome).open(false); local _, s6, x6 = w.at(); local g = new(200, 120); U.InputBegan.fire(g, true); mv(g, 100, 120); U.InputEnded.fire(g, true); local _, _, x7 = w.at(); say("閉じている間は動かない", x6 == x7)
			for ch = 0, 8 do player:SetAttribute("Cleared", table.concat({ "yakusoku", "iginashi", "futarizen", "itonoie", "shiranuga", "uranosato", "wasurehama", "yukemuri" }, ",", 1, ch)); tick(0.1); env.require(clientDir.Tome).open(true); Hud.bookPick(5); local k, l = 0, 0; for _, o in w.node do if o.met then k += 1 end end; for _, o in w.ties do if o.on then l += 1 end end; print(ch .. "章", "出会った", k, "線", l) end
			print("つながりの検査 不合格", bad_)
		end
		shots.arms = function() rich(); G.open("kit"); G.slot("blade") end
		shots.party = function() Hud.party({ { id = 1, name = "さくら", hp = 100, top = 100 }, { id = 2, name = "Taro_2010", hp = 45, top = 125 }, { id = 3, name = "けんじ", hp = 0, top = 100, down = true } }); Hud.got({ ke = 2, kama = 1, tama = 2 }) end
		shots.load = function()
			services.TeleportService.GetLocalPlayerTeleportData = function() return ({ { }, { chapter = "yakusoku" }, { home = true }, { chapter = "jo" }, { chapter = "yo2" }, { chapter = "yo3" }, { chapter = "yo1" } })[tonumber(process.env.N) or 1] end
			M_.PreloadAsync = function() task_.wait(0.3) end
			task_.spawn(load("src/first/Loading.client.luau", first)); local pg = player:FindFirstChild("PlayerGui")
			for _, g in pg:GetChildren() do if g.Name == "Loading" then other = g end end
			other.AbsoluteSize = rb.Vector2.new(844, 390); for _, o in M_.GetDescendants(other) do if o.ClassName == "Frame" then o.AbsoluteSize = rb.Vector2.new(330, 9) end end
			other:SetAttribute("V", 0.6); for _ = 1, (tonumber(process.env.AT) or 6) * 60 do tick(1.01 / 60); Run.RenderStepped.fire(1 / 60) end
		end
		local function guests() for i, n in { "さくら", "Taro_2010", "けんじ" } do local q = new("Player"); rawset(q, "UserId", 20 + i); rawset(q, "DisplayName", n); q.Name = n; rawset(q, "GetJoinData", function() return {} end); q:SetAttribute("Blade", ({ "yonaki", "nureba", "mumei" })[i]); table.insert(crowd, q) end end
		shots.chart = function() -- 地図。N=章、BLADE=歩いた割合（0〜9、x は全部）、T=hunt で使う
			local St_, D_, C_ = env.require(shared.Stage), env.require(shared.Chart), env.require(clientDir.Chart); local n = tonumber(process.env.N) or 1; St_.use(n); guests()
			local c, s, w = D_.list[n], "", {}; local far = (tonumber(process.env.BLADE) or 9) / 9
			local P0 = nil
			for v = c.start[2], c.start[2] + (c.boss[2] - c.start[2]) * far, -2 do -- 紙の上を、入口から奥へ
				local y = nil; for _, q in c.sect do local gy = c.y1 - v - q[6]; if not y and gy >= q[3] and gy <= q[4] and 0 >= q[1] and 0 <= q[2] then y = gy end end
				if y then s = D_.mark(n, s, 0, y); P0 = { 0, y } end
			end
			player:SetAttribute("Chart", s); if process.env.BLADE == "x" then player:SetAttribute("Cleared", St_.key(n)) end
			root().CFrame = rb.CFrame.new(0, 3, P0[2] * 3.2)
			for i, q in crowd do if q ~= player then local ch = new("Model"); local r = new("Part"); r.Name = "HumanoidRootPart"; r.CFrame = rb.CFrame.new(i * 6 - 12, 3, (P0[2] + i * 5) * 3.2); r.Parent = ch; q.Character = ch end end
			workspace.CurrentCamera.ViewportSize = rb.Vector2.new(844, 390)
			if process.env.TAG then C_.tab(true) else C_.open(true) end
		end
		shots.tasuke = function() -- 綴に頼む札。N=0: 狩りの画面 1: 集合写真の上 2: 独り言の帳面の上
			local k = process.env.N
			if k == "1" then shots.utsu() elseif k == "2" then shots.fuda() else shots.pads(); Hud.guide("折れた斧", "左手の形に減った斧を、抜く") end
			local U_, Tk = env.require(clientDir.Tasuke), env.require(shared.Tasuke); Tk.next = function() return { x = 0, y = 0, what = "a" } end
			State:SetAttribute("Tasuke", 3); local ch, nt = Hud.choosing, Hud.note; if k ~= "1" and k ~= "2" then Hud.choosing = function() return false end else Hud.note = true end
			U_.step(0, 20, "axe", true); Hud.choosing, Hud.note = ch, nt
			local b = player:FindFirstChild("PlayerGui"):FindFirstChild("Tasuke"); print("札", b and b.Enabled); b:FindFirstChild("Tanomu").Parent = Hud.gui
		end
		shots.room = function() guests(); rich(); tick(1)
			local ME = tonumber(process.env.N) == 2 and { 21, 11, 22 } or { 11, 21, 22 }
			State:SetAttribute("Rooms", serde.encode("json", { { id = 1, ch = "iginashi", list = ME, ok = { false, tonumber(process.env.N) == 3, true } } })); tick(1); env.require(clientDir.Meet).open(); tick(0.5)
			if process.env.N == "3" then for _, f in env.require(clientDir.Talk).heard do f(21, "#4") end end; tick(0.6); Run.RenderStepped.fire(1 / 60); other = player:FindFirstChild("PlayerGui"):FindFirstChild("Meet") end
		shots.level = function() root().CFrame = CF.new(0, 2.9, -23 * 3.2); tick(0.5); player:SetAttribute("Cleared", "yakusoku"); if process.env.BLADE then player:SetAttribute("Cleared", "yakusoku,iginashi,futarizen"); player:SetAttribute("Seen", process.env.BLADE) end; key("Q"); tick(0.4); local D = env.require(clientDir.Depart); local n = process.env.N or "1"; if n == "2" then D.level = 2; D.foe = "oni"; D.chapter = 1; D.pick(2) elseif n == "3" then D.close(); player:SetAttribute("Back", 3); key("Q"); tick(0.3) end; Hud.gui = Hud.gui.Parent:FindFirstChild("Depart") or Hud.gui end
		shots.tsuzuku = function() -- 章の終わりの「つづく」。N=章
			local A, St = env.require(clientDir.After), env.require(shared.Stage); St.use(tonumber(process.env.N) or 8); A.play(function() end, tonumber(process.env.N) or 8); tick(1); A.skip(); tick(2.6); Hud.gui = A.card.Parent end
		shots.pick = function() rich(); player:SetAttribute("Cleared", table.concat(env.require(shared.Stage).ids, ",")); tick(0.3); local D = env.require(clientDir.Depart); D.open(function() end, tonumber(process.env.N) == 21 and 21 or nil); D.chapter = tonumber(process.env.N) or 1; if D.chapter == 109 or D.chapter == 202 then player:SetAttribute("Cleared", player:GetAttribute("Cleared") .. ",yo1"); D.close(); D.open(function() end, D.chapter == 202 and 21 or nil); D.pick(1); for _, o in player:GetDescendants() do if o.Name == "Chap" .. process.env.N then o.Activated.fire() end end else D.pick(1) end; tick(0.5); Run.RenderStepped.fire(1 / 60); other = player:FindFirstChild("PlayerGui"):FindFirstChild("Depart") end -- 狩りへ出る章を選ぶ
		shots.rooms = function() guests(); State:SetAttribute("Rooms", serde.encode("json", { { id = 1, ch = "iginashi", list = { 21, 22 }, ok = { false, false } }, { id = 2, ch = "yakusoku", list = { 23 }, ok = { false } } })); tick(1); env.require(clientDir.Meet).list(function() end); tick(0.5); Run.RenderStepped.fire(1 / 60); other = player:FindFirstChild("PlayerGui"):FindFirstChild("Meet") end
		shots.koe = function() table.insert(crowd, { UserId = 22, Name = "mate", FindFirstChild = function() return nil end, GetAttribute = function() return nil end }); tick(0.2); env.require(clientDir.Talk).tab.Activated.fire(); tick(0.1) end
		shots.option = function() player:SetAttribute("Say", '["#5","みんな集まれ","#7","#8"]'); player:SetAttribute("Admin", true); local O = env.require(clientDir.Option); O.open(true); O.page(tonumber(process.env.N) or 1) end
		shots.gift = function() -- 開発者から結灯を受け取る画面。N=秒
			local Q; for _, f in { "Dev" } do Q = env.require(clientDir[f]) end
			local D = Q({ at = function(x, y, z) return V.new(-x * 3.2, z * 3.2, y * 3.2) end, Hud = Hud, Fx = env.require(clientDir.Fx), Act = Act }); D.got(); local n = tonumber(process.env.N) or 8
			local k = 0; while k < n do D.view(1 / 30); tick(1 / 30); k += 1 / 30 end; other = player:FindFirstChild("PlayerGui"):FindFirstChild("Gift")
		end
		shots.ido = function() -- N=0: 今日まだ汲んでいない 1: 汲んだ所 2: いくつか集めて、選んだ所
			local Wl, Id = env.require(clientDir.Ido), env.require(shared.Ido); local n = tonumber(process.env.N) or 0
			player:SetAttribute("Loaded", true); player:SetAttribute("Cleared", "yakusoku"); player:SetAttribute("Ido", n == 0 and "" or n == 1 and "koma,suzu,kagi" or "nigiri,koma,netsuke,suzu,temari,chochin,kagi,kubimaki"); player:SetAttribute("IdoDay", n == 0 and -1 or Id.day(env.workspace:GetServerTimeNow())); Wl.open(); tick(0.3)
			if n == 1 then Wl.show("kagi") elseif n == 2 then Wl.show("netsuke") end; tick(0.3)
		end
		shots.irai = function() -- N=0: 朝 1: 途中と、受け取れる札 2: 全部済み 3: 一枚受け取った後 4: 受け取った瞬間（AT=秒）／ BLADE=日のずれ
			local L, Id = env.require(shared.Irai), env.require(shared.Ido); M_.GetServerTimeNow = function() return 1800000000 + T end; local n, d = tonumber(process.env.N) or 0, Id.day(env.workspace:GetServerTimeNow()); local off = tonumber(process.env.BLADE)
			if off then local was = L.list; L.list = function(day, ch) return was(day + off, ch) end end
			local l = L.list(d, off and 6 or 1); local card = d .. "|" .. (off and 6 or 1) .. "|" .. (n == 0 and "0,0,0" or (n == 1 or n == 4) and l[1].n .. ",0," .. l[3].n - 1 or n == 3 and l[1].n .. ",1,0" or "9,9,9") .. "|" .. (n == 2 and "123" or n == 3 and "1" or ""); env.require(clientDir.Irai).open(); tick(0.5); player:SetAttribute("Irai", card); tick(0.3); if n == 4 then player:SetAttribute("Irai", string.gsub(card, "|$", "|1") .. ""); tick(tonumber(process.env.AT) or 0.1) end; if off == 3 then env.require(clientDir.Irai).close(); env.require(clientDir.Irai).toast(1, l[1].n); Hud.menu(nil); Hud.exit(true); Hud.comboSeat(false); for _ = 1, 12 do Hud.combo() end; tick(0.4) end
		end
		shots.utsu = function() local U_ = env.require(clientDir.Utsushi); U_.open(); tick(0.5); if process.env.N == "1" then U_.found(); tick(3) elseif process.env.N == "2" then U_.miss(3); tick(0.5) end; Hud.gui = Hud.gui.Parent:FindFirstChild("Utsushi") end -- 陽子編一章の集合写真
		shots.mise = function() -- 銭丸の店。N=0: 買う 1: 売る 2: 色
			rich(); player:SetAttribute("Cleared", "yakusoku,iginashi,futarizen"); player:SetAttribute("Mat", '{"kami":29,"tsume":3,"hone":6,"abura":12,"ke":4,"byo":3,"nuno":2,"tsuno":1,"tama":12,"zeni":640}')
			player:SetAttribute("Sujis", "yuki,waka"); player:SetAttribute("Suji", "waka"); M_.GetServerTimeNow = function() return 1800000000 + T end
			local X = env.require(clientDir.Mise); X.open(); X.page(({ "buy", "sell", "suji" })[(tonumber(process.env.N) or 0) + 1])
		end
		shots.duel = function() -- 手合わせ。N=0: 選ぶ 1: 影と 2: 決まり 3: 申し込まれた 4: 人と
			local Sh, n = env.require(shared.Shiai), tonumber(process.env.N) or 0
			root().CFrame = CF.new(-Sh.gate[1] * 3.2, 2.9, Sh.gate[2] * 3.2); tick(0.6)
			local p2 = new("Player"); p2.Name, p2.UserId, p2.DisplayName = "友", 22, "さくら"; rawset(p2, "GetJoinData", function() return {} end)
			if n == 0 or n >= 3 then p2.Parent = Players; table.insert(crowd, p2); Players.PlayerAdded.fire(p2); tick(1); Act.OnServerEvent.fire(p2, "ready"); tick(0.5); p2.Character.HumanoidRootPart.CFrame = root().CFrame * CF.new(3, 0, 0); tick(0.4) end
			if n == 0 then key("Q"); tick(0.3)
			elseif n == 1 then key("Q"); key("One"); tick(5.4); click(1); tick(0.9)
			elseif n == 2 then key("Q"); key("Two"); tick(0.3)
			elseif n == 3 then Act.OnServerEvent.fire(p2, "duel", "ask", player.UserId); tick(0.5)
			else Act.OnServerEvent.fire(p2, "duel", "ask", player.UserId); tick(0.5); key("One"); tick(4.5); if process.env.DAN then player:SetAttribute("Dan", 64); p2:SetAttribute("Dan", 160) end; p2.Character.HumanoidRootPart.CFrame = CF.lookAt(root().Position + root().CFrame.LookVector * 5, root().Position); tick(0.1); click(1); tick(0.6); State:SetAttribute("Duel", (string.gsub(State:GetAttribute("Duel"), '"w":%[0,0%]', '"w":[1,0]'))); State:SetAttribute("Duel", (string.gsub(State:GetAttribute("Duel"), '"ki":%[[%d,]+%]', '"ki":[100,55]'))); tick(0.3) end
		end
		shots.ban = function() -- 番付。N=0: 速さ 1: 祓った数 2: 誰もいない
			local X, k = env.require(clientDir.Banzuke), tonumber(process.env.N) or 0
			player:SetAttribute("Cleared", "yakusoku,iginashi,futarizen"); X.open(k == 1 and 0 or k == 3 and -1 or 3, 1); tick(0.2)
			local l = {}; for i = 1, k == 2 and 0 or 7 do l[i] = { i == 4 and player.UserId or 20 + i, i == 4 and "Tabibito" or "Player_" .. i, k == 3 and 430 - i * 52 or k == 1 and 4200 - i * 217 or 4310 + i * 377 } end
			RS:FindFirstChild("Net"):FindFirstChild("Fx").OnClientEvent.fire("ban", k == 3 and "dan" or k == 1 and "kills" or "t_3_1", l, k == 2 and nil or l[4][3])
		end
		shots.kokan = function() player:SetAttribute("Gear", '{"mumei":0,"yakusoku":5,"hyoka":' .. (process.env.N == "1" and 5 or 2) .. '}'); player:SetAttribute("Mat", process.env.N == "1" and '{"kinba":43,"karakusa":66,"hatsuhi":21}' or '{"kinba":4,"karakusa":18,"hatsuhi":2}'); player:SetAttribute("Skins", process.env.N == "2" and "shogatsu" or ""); env.require(clientDir.Kokan).open(); tick(0.5) end
		shots.trade = function() guests(); rich(); RS:FindFirstChild("Net"):FindFirstChild("Fx").OnClientEvent.fire("trade", { who = 21, mine = { kami = 3, abura = 1 }, theirs = { ke = 2, tsuno = 1, hone = 10 }, ok = false, yes = true, at = 0 }) end
		shots.head = function() shots.pads(); Hud.tip("頭の上だ。いまのうちに斬れ") end
		shots.leg = function() shots.pads(); Hud.tip("「跳」で、脚をよじ登れる"); Hud.grip(true) end
		shots.poster = function() env.require(clientDir.Hud).poster(({ { { "raid_ema", 1024, 580, "右の大鳥居から、討伐へ出られる" }, { "raid_need", 1024, 860 } }, { { "raid_need", 1024, 860 } }, { { "raid_set", 640, 1024 }, { "x", 1, 1 } } })[tonumber(process.env.N) or 1]) end
		shots.shake = function() shots.pads(); Hud.tip("気づかれた！　振り落とされる前に「跳」で降りろ"); Hud.cue("jump", 0.5) end
		shots.fan = function() guests(); rich(); tick(0.5); local b = Hud.gui:FindFirstChild("Koe"); b.Visible = true; b.Activated.fire() end
		shots.jodep = function() rich(); player:SetAttribute("Cleared", "yakusoku,iginashi"); tick(0.2); local De = env.require(clientDir.Depart); De.open(function() end); other = Hud.gui.Parent:FindFirstChild("Depart")
			if process.env.N ~= "0" then for _, o in other:GetDescendants() do if o.Name == "Chap30" then o.Activated.fire() end end; De.pick(3); De.pick(5); ok("序章では、難しさも部屋も選べない", De.level == 1 and #trips == 0 and De.chapter == 30) end
			if process.env.N == "2" then De.pick(4); tick(3); ok("門の画面から、序章へ発つ", #trips == 1 and trips[1].data.chapter == "jo", serde.encode("json", trips)) end
		end
		shots.got = function() Hud.got({ ke = 2, kama = 1, tama = 2 }) end
		shots[process.env.UI](); if not other then tick(3) end; dump("/tmp/ui.json", other or Hud.gui); print("エラー", errors); process.exit(0)
	end
	ok("里に着いて動ける", not root().Anchored and State:GetAttribute("Mode") == "village" and State:GetAttribute("Phase") == "village")
	if process.env.TOU then -- 百灯の塔：入口に立つ → 設定 → 登る。一章を終えていない人は入れない
		local S, U, HH = env.require(shared.TouSato), env.require(clientDir.Tou), env.require(clientDir.Hud)
		tick(3); player:SetAttribute("Start", 2); player:SetAttribute("Admin", nil)
		root().CFrame = CF.new(-S.door[1] * 3.2, 2.9, S.door[2] * 3.2); tick(1)
		player:SetAttribute("Cleared", ""); key("Q"); tick(0.5); ok("一章の前は、扉が開かない", not U.isOpen() and #trips == 0); tick(6)
		player:SetAttribute("Cleared", "yakusoku"); HH.say({}); tick(0.5); key("Q"); tick(0.5); ok("入口で、設定が開く", U.isOpen())
		dump("/tmp/ui.json", HH.gui)
		local click = {}; for _, o in HH.gui:GetDescendants() do if o.Name == "Tou" then for _, b in o:GetDescendants() do if b.ClassName == "TextButton" then table.insert(click, b) end end end end
		for _, i in { 3, 4, 5, 6, 7, 8 } do if click[i] then click[i].Activated.fire(); tick(0.2) end end; tick(1)
		local q = env.require(shared.Tou).read(player:GetAttribute("TouSet")); ok("設定が残る", q.won == 2 and q.lost == 2 and q.auto == 1 and q.ougi == 0 and q.drink == 0 and q.boss == 1, tostring(player:GetAttribute("TouSet")))
		player:SetAttribute("Cleared", "yakusoku"); U.climb(); tick(4); ok("塔へ発つ", #trips == 1 and trips[1].data.chapter == "tou" and not U.isOpen(), serde.encode("json", trips)); print("エラー", errors); process.exit(errors > 0 and 1 or 0)
	end
	if process.env.OMEN then -- お面屋：買う・着ける・外す、札の骨が頭と面布に重なるか、髪をしまうか
		local O, W, KZ = env.require(shared.Omen), env.require(clientDir.Omenya), env.require(shared.Kz)
		tick(3); player:SetAttribute("Start", 2)
		local function att(k) return player:GetAttribute(k) or "" end
		local function mat(k) return tonumber(string.match(att("Mat"), '"' .. k .. '":(%d+)')) or 0 end
		local Sv = env.require(serverDir.Save)
		local function buy(id) W.pick(id); tick(0.2); W.go(); tick(0.5); W.go(); tick(0.5) end
		root().CFrame = CF.new(-(O.npc[1] + 0.5) * 3.2, 2.9, (O.npc[2] - 0.8) * 3.2); tick(1)
		ok("お面屋の案内が出る", looked ~= nil and string.find(looked, "お面屋") ~= nil, looked)
		W.open(function() end, true); tick(0.3); ok("店が開く", W.now() ~= nil)
		do local n, want = 0, 0 -- 右の札：およう用の品が、小さな模型で映る
			for _, q in O.page("yoko") do for _, w in KZ[q.id] do if type(w) == "table" and w.m then want += 1 end end end
			for _, v in W.now().p and player:GetDescendants() or {} do if v.ClassName == "ViewportFrame" and v.CurrentCamera then for _, m in v:GetChildren() do if m.ClassName == "MeshPart" and string.find(m.TextureID or "", "%d%d%d%d") or string.find(m.TextureID or "", "@kz_") then n += 1 end end end end
			ok("右の札に、飾りが映る", n == want and n > 0, n .. "/" .. want) end
		buy("heno"); ok("銭が足りないと、買えない", att("Kzs") == "", att("Kzs"))
		Sv.give(player, { zeni = 3000, maga = 31 }); tick(0.3)
		W.go(); tick(0.1); W.go(); tick(0.4); ok("続けて触れただけでは、買えない", att("Kzs") == "", att("Kzs")); tick(5)
		buy("heno"); ok("札を買うと、そのまま着ける", att("Kzs") == "heno" and att("KzN") == "heno" and mat("zeni") == 2800, att("Kzs") .. " " .. att("KzN") .. " " .. mat("zeni"))
		buy("jibun"); ok("まが玉の札は、まが玉で買う", att("KzN") == "jibun" and mat("maga") == 1 and mat("zeni") == 2800, att("KzN") .. mat("maga"))
		local function ww(b) local q = b._parent; if q.ClassName == "Bone" then return ww(q) * b.CFrame * (b.Transform or CF.identity) end; while not q._cf do q = q._parent end; return q._cf * b.CFrame * (b.Transform or CF.identity) end -- 動きを足した、骨の世界の姿勢
		local function check(p, id)
			local kao = 0
			for _, m in p.kzParts or {} do if m.ClassName == "Model" then for _, b in m:GetDescendants() do if b.ClassName == "Bone" then
				local want = p.model:FindFirstChild("RootPart"); local h; for _, o in want:GetDescendants() do if o.ClassName == "Bone" and o.Name == b.Name then h = o end end
				local hw, bw = ww(h), ww(b); local d = (hw.Position - bw.Position).Magnitude; local a = (hw.LookVector - bw.LookVector).Magnitude + (hw.UpVector - bw.UpVector).Magnitude
				kao += 1; if d > 0.01 or a > 0.01 then ok("札の骨が合う " .. b.Name, false, string.format("%.3f %.3f", d, a)) end
			end end end end
			ok("札の骨が、頭と面布に重なる " .. id, kao >= 3, kao)
		end
		check(W.now().p, "jibun"); W.close(); tick(0.3)
		for _, s in { "guren", "kyubi", "shogatsu", "uragoromo", "" } do player:SetAttribute("Skin", s); tick(0.3); W.open(function() end); tick(0.4); check(W.now().p, "jibun " .. s); W.close(); tick(0.2) end
		if process.env.TRY == "mukaebi" then -- 狐火の衣でも、飾りが頭に付く
			player:SetAttribute("Skin", "kitsunebi"); tick(0.3); W.open(function() end); W.pick("tsubaki"); tick(0.4); local q = W.now().p
			ok("狐火の衣でも、飾りが付く", q.skin == "kitsunebi" and #q.kzParts == 1); W.close(); player:SetAttribute("Skin", ""); tick(0.2)
		end
		W.open(function() end, true); tick(0.3)
		ok("本人のキャラが映る", #W.now().p.kzParts == 2)
		W.who("yoko"); tick(0.3); ok("頁を替えると、おようになる", W.now().p.who == "yoko" and #W.now().p.kzParts == 1)
		do -- およう本人がまだの人：札に印が出て、買えない（画面からも、じかに頼んでも）。八章を終えると買える
			local function locks() local a, b = 0, 0; for _, v in player:GetDescendants() do if v.Name == "Lock" and v.Parent.Parent and v.Parent.Parent.Parent.Name == "Omenya" and v.Visible then if v.Parent.Visible then a += 1 else b += 1 end end end; return a, b end
			local z = mat("zeni"); local net = RS:FindFirstChild("Net"):FindFirstChild("Act")
			ok("八章の前は、およう用に印が出る", locks() == #O.page("yoko"), (locks())); buy("nekozukin"); net:FireServer("omen", "buy", "nekozukin"); tick(0.5)
			ok("八章の前は、およう用を買えない", att("KzY") == "" and mat("zeni") == z)
			Sv.win(player, env.require(shared.Stage).ids[8]); tick(0.5); ok("八章を終えると、印が消える", locks() == 0, (locks())) end
		buy("nekozukin"); ok("おようの分は別に覚える", att("KzY") == "nekozukin" and att("KzN") == "jibun", att("KzY") .. att("KzN"))
		local p = W.now().p
		local function hair(n) for _, o in p.model:GetDescendants() do if o.Name == n then return o.Transparency end end end
		ok("ずきんは、長い髪をしまう", hair("M_HairB1") == 1 and hair("M_HairF1") == 1 and hair("M_HairF2") == 0)
		do local o, k = p.kzParts[1], KZ.nekozukin[1].c; local head = p.root * p.X[p.index.Head]; ok("飾りが頭に付く", (o.CFrame.Position - head * (V.new(k[1], k[2], k[3]) * p.m)).Magnitude < 0.02) end
		W.pick("ichimegasa"); tick(0.3); ok("笠は、髪を出したまま", hair("M_HairB1") == 0 and #p.kzParts == 2)
		W.pick("nekozukin"); tick(0.3); W.go(); tick(0.5); ok("外せる", att("KzY") == "" and att("KzN") == "jibun"); W.go(); tick(0.5); ok("また着けられる", att("KzY") == "nekozukin")
		W.close(); tick(0.3); ok("閉じると、里へ戻る", W.now() == nil and not env.require(clientDir.Trial).on)
		W.open(function() end); tick(0.2); W.pick("daruma"); tick(0.2); local z = mat("zeni"); W.go(); tick(0.5); W.go(); tick(0.5); ok("身支度からは、買えない", mat("zeni") == z); W.close(); tick(0.3)
		root().CFrame = CF.new(0, 2.9, -20 * 3.2); tick(0.5); RS:FindFirstChild("Net"):FindFirstChild("Act"):FireServer("omen", "buy", "daruma"); tick(0.5); ok("店から離れて、買えない", mat("zeni") == z)
		RS:FindFirstChild("Net"):FindFirstChild("Act"):FireServer("omen", "wear", "oni"); tick(0.5); ok("持っていない物は、着けられない", att("KzN") == "jibun")
		do -- 屋台の品の並び。下見は tools/omen_look.py
			local map = new("Folder"); env.require(serverDir.Omen).stall(map, RS.Models:FindFirstChild("Kz"), function(x, y, z) return V.new(-x, z, y) * 3.2 end)
			local f, l = map:FindFirstChild("Omenya"), {}
			for _, o in f:GetChildren() do local c = o:FindFirstChildOfClass("SurfaceGui"); c = c and c:FindFirstChildOfClass("ImageLabel"); table.insert(l, { n = o.Name, cf = { o.CFrame:GetComponents() }, s = { o.Size.X, o.Size.Y, o.Size.Z }, d = c and c.Image or nil }) end
			fs.writeFile("/tmp/omen.json", serde.encode("json", l)); ok("屋台に品が並ぶ", #l > 40, #l)
		end
		player:SetAttribute("Skin", "yoko"); tick(0.5); player:SetAttribute("Skin", "guren"); tick(0.5); player:SetAttribute("Skin", "kaihatsu"); tick(0.5); player:SetAttribute("Skin", ""); tick(0.5)
		print("エラー", errors, "だめ", bad); process.exit((errors + bad) > 0 and 1 or 0)
	end
	if process.env.HOME_ then -- 陽子編のホーム：里の祠と校舎を行き来し、戸・作業台・姿見・掲示板・棚を使う
		do local St, D = env.require(shared.Stage), env.require(clientDir.Depart); local was0 = player:GetAttribute("Cleared")
			do -- 予告の札：その編の、前の章を終えた人にだけ出る
				local function see(k) for _, o in player:GetDescendants() do if o.Name == "Chap" .. k then return o.Visible end end end
				local was = player:GetAttribute("Cleared"); local a = {}
				for i = 1, 7 do a[i] = St.ids[i] end
				player:SetAttribute("Cleared", table.concat(a, ",")); D.open(function() end); ok("八章の前は、九章の予告が無い", see(109) == false); D.close()
				a[8] = St.ids[8]; player:SetAttribute("Cleared", table.concat(a, ",")); D.open(function() end); ok("八章を終えると、九章の予告が出る", see(109) == true and not see(202)); D.close()
				if St.name[23] then -- 二章が開いている時：一章の後に二章、二章の後に三章の予告
					D.open(function() end, 21); ok("一章の前は、二章へ発てない", see(21) == true and not St.open(23, player:GetAttribute("Cleared"), false) and not see(203)); D.close()
					a[9] = "yo1"; player:SetAttribute("Cleared", table.concat(a, ",")); D.open(function() end, 23); ok("一章を終えると、二章へ発てる", see(23) == true and St.open(23, player:GetAttribute("Cleared"), false) and D.chapter == 23 and D.yoko == true and not see(203)); D.close()
					a[10] = "yo2"; player:SetAttribute("Cleared", table.concat(a, ",")); D.open(function() end, 23); local san = env.require(shared.Config).yo3; if not san then ok("二章を終えると、三章の予告が出る", see(203) == true) end; D.close()
					if san then
						D.open(function() end, 24); ok("二章を終えると、三章へ発てる", see(24) == true and St.open(24, player:GetAttribute("Cleared"), false) and D.chapter == 24 and D.yoko == true and not see(204)); D.close()
						a[11] = "yo3"; player:SetAttribute("Cleared", table.concat(a, ",")); D.open(function() end, 24); ok("三章を終えると、四章の予告が出る", see(204) == true and not see(203)); D.close()
					end; ok("十三夜の力は、獅子に効く", env.require(shared.Najimi).works.shishi[3] == "jusanya")
				else
				D.open(function() end, 21); ok("およう一章の前は、二章の予告が無い", see(202) == false and see(21) == true and see(109) == false); D.close()
				a[9] = "yo1"; player:SetAttribute("Cleared", table.concat(a, ",")); D.open(function() end, 21); ok("およう一章を終えると、二章の予告が出る", see(202) == true and see(109) == false and D.chapter == 21); D.close()
				end
				player:SetAttribute("Cleared", was); tick(0.2)
			end
			do local n = St.last; player:SetAttribute("Cleared", table.concat(St.ids, ",")) -- 予告の章：札は見えるが、発てない
				local went = 0; D.open(function() went += 1 end); tick(0.2)
				local function soonCard() for _, o in player:GetDescendants() do if o.Name == "Soon" then return o end end end
				ok("初めは、遊べる章を見せる", D.chapter == St.last and not soonCard().Visible)
				D.chapter = St.after(n).n; D.pick(3); ok("予告では、難しさを選べない", D.level == 1); Hud.departPick(4); D.pick(5); tick(0.2)
				ok("予告の章へは、発てない", went == 0 and Hud.depart == true); D.pick(6); tick(0.3); ok("予告から閉じられる", Hud.depart == false)
			end
		player:SetAttribute("Cleared", was0); tick(0.3) end
		local Ho, Sv, St_, Gr, De, D22 = env.require(clientDir.Home), env.require(serverDir.Save), env.require(shared.Stage), env.require(clientDir.Gear), env.require(clientDir.Depart), env.require(shared.Stage22)
		local L_, Lit, night = env.require(shared.Set).air, services.Lighting, nil
		local function put(p, dx, dy) root().CFrame = CF.new(-(p[1] + (dx or 0)) * 3.2, 2.9, (p[2] + (dy or 0)) * 3.2); tick(0.5) end
		local function y() return root().Position.Z / 3.2 end
		put({ 0, 30.2 }); key("Q"); tick(0.5); ok("八章の前は、祠はただの祠", not Hud.choosing() and y() < 40); for _ = 1, 9 do if not Hud.talking() then break end key("Q"); tick(0.2) end
		for i = 1, 8 do Sv.win(player, St_.ids[i]) end; tick(0.5); if Hud.choosing() then Hud.menu(nil) end
		local day = Lit.ClockTime
		put({ 0, 30.2 }); key("Q"); ok("祠で、行き先が出る", Hud.choosing()); key("Two"); tick(1.5); ok("やめると、里のまま", y() < 40 and not Ho.on)
		key("Q"); key("One"); tick(3); ok("校舎は、里と同じくらい明るい", Lit.Ambient.R > 0.33 and Lit.OutdoorAmbient.R > 0.45 and Lit:FindFirstChild("Color").Contrast < 0.05); ok("校舎の裏へ出る", Ho.on and y() > 429 and Lit.ClockTime == L_[22][4], string.format("%.1f %s", y(), tostring(Lit.ClockTime)))
		local function walk(p, near) -- 当たりの中へ入らずに、道のり（足元の光と同じ計算）で歩く
			local W_ = env.require(clientDir.Way); local a, f, list = T, {}, {}
			local gx, gy = math.round(p[1] / W_.cell), math.round(p[2] / W_.cell); local function id(i, j) return i * 10000 + j end
			for i = -4, 4 do for j = -4, 4 do if W_.free(gx + i, gy + j) and (i * i + j * j) * W_.cell ^ 2 < near * near then f[id(gx + i, gy + j)] = 0; table.insert(list, { gx + i, gy + j }) end end end
			local h = 1; while list[h] do local c = list[h]; h += 1; for _, o in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do local i, j = c[1] + o[1], c[2] + o[2]; if f[id(i, j)] == nil and W_.free(i, j) then f[id(i, j)] = f[id(c[1], c[2])] + 1; table.insert(list, { i, j }) end end end
			local function nxt(x_, y_)
				local i, j, b, q = math.round(x_ / W_.cell), math.round(y_ / W_.cell), 1e9, nil
				for u = -1, 1 do for w = -1, 1 do local d = f[id(i + u, j + w)]; if d and d + 0.1 * (math.abs(u) + math.abs(w)) < b then b, q = d + 0.1 * (math.abs(u) + math.abs(w)), { (i + u) * W_.cell, (j + w) * W_.cell } end end end
				return q
			end
			while T - a < 30 do
				local r = root(); local px, py = -r.Position.X / 3.2, r.Position.Z / 3.2
				if math.sqrt((px - p[1]) ^ 2 + (py - p[2]) ^ 2) < near then return true end
				local q = nxt(px, py); if not q then tick(0.1); continue end
				tick(1 / 30, function() return V.new(-(q[1] - px), 0, q[2] - py).Unit end)
			end
			return false
		end
		local P = D22.pt
		tick(6); ok("放送が一度流れる", Hud.talking()); for _ = 1, 20 do if not Hud.talking() then break end key("Q"); tick(0.3) end; Hud.menu(nil)
		for _, q in { { "掲示板", P.kei, 1.0, "依頼板", function() return env.require(clientDir.Irai).on() end, function() env.require(clientDir.Irai).close() end }, { "作業台", P.kaji, 1.0, "作業台", function() return Hud.gear == true end, function() Gr.open(nil) end },
			{ "棚", P.zukan, 1.0, "図鑑", function() return env.require(clientDir.Book).on() end, function() env.require(clientDir.Book).close() end }, { "書き物", P.fumi, 0.9, "書き物", function() return Hud.book == true end, function() env.require(clientDir.Tome).open(false) end },
			{ "姿見", P.sugata, 0.9, "姿見", function() return env.require(clientDir.Wardrobe).now() ~= nil end, function() env.require(clientDir.Wardrobe).close() end } } do
			local got = walk(q[2], q[3]); tick(0.3); local seen_ = looked; key("Q"); tick(0.6); local on = q[5](); q[6](); tick(1.5)
			ok(q[1] .. "まで歩けて、使える", got and seen_ ~= nil and string.find(seen_, q[4]) ~= nil and on and not q[5](), tostring(seen_) .. string.format(" %s %s %.1f", tostring(got), tostring(on), y()))
		end
		do -- 二章の後：下駄箱に、片方の上履きが戻る
			local function kutsu() return env.workspace:FindFirstChild("Uwabaki1") end
			local a = walk({ -3.5, 395.74 }, 0.8); tick(0.4); local b = looked; if env.require(shared.Config).yo2 then ok("下駄箱まで歩ける", a) else ok("二章の前は、下駄箱は見られない", a and not kutsu() and not (b and string.find(b, "下駄箱")), tostring(b)) end
			player:SetAttribute("Cleared", player:GetAttribute("Cleared") .. ",yo1,yo2"); tick(0.5); local c = looked; local n = #said; key("Q"); tick(0.3)
			ok("二章の後、下駄箱に上履きが戻る", kutsu() ~= nil and #kutsu():GetChildren() == 5 and c and string.find(c, "下駄箱") ~= nil and #said > n, tostring(c)); for _ = 1, 9 do if not Hud.talking() then break end key("Q"); tick(0.3) end
			local h = walk({ P.hoso[1] + 0.5, P.hoso[2] + 1.4 }, 1); tick(0.3); key("Q"); tick(0.3); local t = ""; for i = n + 1, #said do t ..= tostring(said[i]) end; ok("放送が、一つ増える", h and string.find(t, "放送室") ~= nil, t); for _ = 1, 9 do if not Hud.talking() then break end key("Q"); tick(0.3) end
		end
		if env.require(shared.Config).yo3 then -- 三章の後：ラジオの砂嵐の奥から、子守唄
			player:SetAttribute("Cleared", player:GetAttribute("Cleared") .. ",yo3"); local Fx_ = env.require(clientDir.Fx); local old, oto = Fx_.sound, 0
			Fx_.sound = function(n_, a_, v_, r_) if n_ == (env.require(shared.Assets).snd.pf and "pf" or "suzu") then oto += 1 end; return old(n_, a_, v_, r_) end
			local e0 = errors; local a = walk({ P.radio[1] - 0.9, P.radio[2] }, 0.9); tick(0.4); key("Q"); tick(6); Fx_.sound = old
			ok("三章の後、ラジオから子守唄", a and oto >= 6 and errors == e0, "音 " .. oto); for _ = 1, 9 do if not Hud.talking() then break end key("Q"); tick(0.3) end
		end
		ok("着せ替えの後も、夜のまま", Lit.ClockTime == L_[22][4])
		do local got_; local old = Sv.forge; Sv.forge = function() got_ = true; return nil end; walk(P.kaji, 1); Act.OnServerEvent.fire(player, "forge", "make", "uemura"); tick(0.5); local a = got_; got_ = false; put({ 0, 430 }); Act.OnServerEvent.fire(player, "forge", "make", "uemura"); tick(0.5); ok("作業台のそばだけで、打てる", a == true and got_ == false); Sv.forge = old end
		put({ 0, 420 }); ok("昇降口まで歩ける", walk(P.to, 1.2)); tick(0.4); key("Q"); tick(0.4); ok("昇降口からは、およう編だけが出る", Hud.choosing() and De.chapter == Ho.newest() and De.yoko == true); key("Four"); tick(2.5)
		ok("昇降口から発てる", #trips == 1 and player:GetAttribute("Going") == true, #trips); player:SetAttribute("Going", nil); tick(1)
		put(P.hokora, 0, -1); key("Q"); key("One"); tick(3); ok("里へ戻ると、夕方に戻る", not Ho.on and y() < 32 and Lit.ClockTime == day, string.format("%.1f %s", y(), tostring(Lit.ClockTime)))
		ok("里でも歩ける", go(0, 20, 1))
		print("エラー", errors, "だめ", bad); process.exit((errors + bad) > 0 and 1 or 0)
	end
	if process.env.HANASHI then -- 里の人と話せるか。章を進めるごとに、一人ずつ
		local Np, src = V_.npc, require("@lune/fs").readFile("src/client/Village.luau")
		local a = string.find(src, "local LINES", 1, true); local lines = require("@lune/luau").load("return " .. string.match(string.sub(src, a, (string.find(src, "\n\t}\n", a, true)) + 2), "= (.+)$"))()
		local ids = env.require(shared.Stage).ids
		ok("話が、最後の章まである", #lines == #ids, #lines)
		for ch = 0, #ids do for n in Np do if n ~= "musume" and n ~= "kaihatsu" and n ~= "tanmonoya" and (n ~= "itono" or ch >= 4) then
			local q = lines[ch] and lines[ch][n]; if not (q and #q > 0 and #q[1] > 0) then ok("話がある " .. ch .. " " .. n, false) end
		end end end
		local san = process.env.HANASHI == "3" and string.match(src, "local Y3.-\n\t}\n") or nil -- およう三章の後だけの話
		for _, ch in (san and { 8 } or process.env.HANASHI == "2" and { 0, 6 } or { 7, 8 }) do
			player:SetAttribute("Cleared", table.concat(ids, ",", 1, ch) .. ",sayo_told,kinu_told" .. (san and ",yo1,yo2,yo3" or "")); tick(0.6)
			for _, n in san and (process.env.HITO and { process.env.HITO } or m_keys(Np)) or { "tomori", "tsuzuri", "chiyo", "hatsu", "zenimaru", "rokurota", "itono", "tanmonoya" } do
				if n == "itono" and ch < 4 or san and not string.find(san, "%f[%w]" .. n .. " = {") then continue end
				local q = Np[n]; local d = math.sqrt((q[3] - q[1]) ^ 2 + (q[4] - q[2]) ^ 2)
				root().CFrame = CF.new(-(q[1] + (q[3] - q[1]) / d * 0.9) * 3.2, 2.9, (q[2] + (q[4] - q[2]) / d * 0.9) * 3.2); tick(0.5)
				local aruku = ({ gensai = { 1.9 - 1.1, 22.4 }, kotaro = { 2.6, 12.4 } } :: any)[n] -- 歩き回る人は、立ち止まる所で待つ
				if san and aruku then root().CFrame = CF.new(-aruku[1] * 3.2, 2.9, aruku[2] * 3.2); local t0 = T; while T - t0 < 90 and not (looked and string.find(looked, n == "gensai" and "玄斎" or "小太郎")) do
					do local L = n == "gensai" and { { 0.8, 22.4 }, { 0.5, 24.2 }, { 0.0, 26.0 }, { -0.8, 27.8 } } or { { 2.6, 12.4 }, { 2.4, 14.9 }, { 0.3, 17.2 }, { -0.6, 15.6 }, { -1.6, 13.2 }, { -1.6, 11.4 }, { -0.6, 9.0 }, { 1.6, 8.8 }, { 2.4, 10.5 } }; local q_ = L[math.floor(T - t0) % #L + 1]; root().CFrame = CF.new(-q_[1] * 3.2, 2.9, q_[2] * 3.2) end -- 駆け回る子は、道すじを探して回る
					tick(0.1)
				end; if process.env.DBG then print("待った", n, math.floor(T - t0), tostring(looked), string.format("%.1f %.1f", -root().Position.X / 3.2, root().Position.Z / 3.2)) end end
				local k, see = #said, looked; key("Q"); if Hud.choosing() then key("Two") end; tick(0.3)
				ok(ch .. "章の後 " .. n .. " と話せる", #said > k and Hud.talking(), tostring(see) .. " " .. tostring(said[k + 1]))
				if san then local w = string.match(san, "%f[%w]" .. n .. " = { { \"([^\"]+)\""); ok("三章の後の話 " .. n, w ~= nil and said[k + 1] ~= nil and string.find(tostring(said[k + 1]), string.sub(w, 1, 12), 1, true) ~= nil, tostring(said[k + 1]) .. " ／ " .. tostring(w)) end
				for _ = 1, 12 do if not Hud.talking() then break end; key("Q"); tick(0.2) end
				root().CFrame = CF.new(0, 2.9, -11 * 3.2); tick(0.6); Hud.menu(nil)
			end
		end
		do -- 太刀筋の色：買う前に試せて、身支度からも開ける
			local Ms, Tr = env.require(clientDir.Mise), env.require(clientDir.Trial)
			Ms.open("suji"); tick(0.3); Ms.try("beni"); tick(1.5); ok("色を試せる", Tr.on); tick(1); Tr.close(); tick(0.3); ok("閉じると、店へ戻る", not Tr.on and Ms.on()); Ms.close()
			env.require(shared.Config).zeni = true; player:SetAttribute("Suji", ""); root().CFrame = CF.new(0, 2.9, -20 * 3.2); player:SetAttribute("Loaded", true)
		end
		print("エラー", errors, "だめ", bad); process.exit((errors + bad) > 0 and 1 or 0)
	end
	if process.env.DUEL then -- 手合わせ：DUEL=kage（影と）・hito（人と） [YOKO=1] [BLADE=刀]
		local Sh = env.require(shared.Shiai)
		if process.env.YOKO then player:SetAttribute("Skin", "yoko") end
		if process.env.BLADE then player:SetAttribute("Blade", process.env.BLADE) end
		tick(1); root().CFrame = CF.new(0, 2.9, -8 * 3.2); tick(0.2)
		ok("路地の入り口まで", go(-4.4, -2.8, 0.6)); ok("屋台の脇を抜ける", go(-7.4, -2.5, 0.7)); ok("家の裏へ出る", go(-13, -2, 0.8)); ok("試合場の前まで", go(Sh.gate[1], Sh.gate[2], 1))
		tick(0.3); ok("手合わせをする、が出る", looked == "手合わせをする", looked)
		local function dd(a) return ((a - V.new(-Sh.at[1] * 3.2, a.Y, Sh.at[2] * 3.2)) * V.new(1, 0, 1)).Magnitude / 3.2 end
		if process.env.DUEL == "kage" then
			if process.env.GIVE then Sh.ougi.give = tonumber(process.env.GIVE) end
			local Sw = env.require(clientDir.Swing); local o0, me_, him = Sw.ougi, 0, 0; Sw.ougi = function(q, r, dt) if q.t == 0 then if q.key == "kage" then him += 1 else me_ += 1 end end; return o0(q, r, dt) end
			key("Q"); ok("選ぶ画面", Hud.choosing()); key("One"); tick(0.6)
			ok("影と始まる", player:GetAttribute("Duel") == 0)
			local far, t0, hits, seen = 0, T, 0, {}
			while T - t0 < 200 and player:GetAttribute("Duel") == 0 do
				tick(1 / 30, function() return math.random() < 0.3 and V.new(math.random() - 0.5, 0, math.random() - 0.5).Unit or V.zero end)
				far = math.max(far, dd(root().Position)); hits += 1
				if hits % 40 == 0 then if process.args[5] == "touch" then Hud.press.musou(true) else key("E") end end
				if hits % 14 == 0 then local c = math.random(); if c < 0.55 then click(1) elseif c < 0.7 then hold(0.6) elseif c < 0.85 then uis.InputBegan.fire({ KeyCode = Enum.KeyCode.F, UserInputType = Enum.UserInputType.Keyboard }, false) else uis.InputBegan.fire({ KeyCode = Enum.KeyCode.Space, UserInputType = Enum.UserInputType.Keyboard }, false) end end
				local s = player:GetAttribute("Clip"); if s then seen[string.match(s, "^[^|]+")] = true end
			end
			local l = {}; for k in seen do table.insert(l, k) end; table.sort(l)
			ok("決着がつく", player:GetAttribute("Duel") == nil, string.format("%.0f秒", T - t0)); ok("輪の外へ出ない", far <= Sh.ring + 0.05, far); print("出した動き", table.concat(l, " ")); print("奥義　自分", me_, "影", him); if process.env.GIVE then ok("どちらも奥義を打った", me_ > 0 and him > 0) end
			tick(1); ok("終われば、里の操作に戻る", go(-13, -2, 1.2)); ok("位置がおかしくない", root().Position.Y < 6 and root().Position.Y > 0, root().Position.Y)
		else
			local p2 = new("Player"); p2.Name, p2.UserId, p2.DisplayName = "友", 22, "友"; rawset(p2, "GetJoinData", function() return {} end)
			p2.Parent = Players; table.insert(crowd, p2); Players.PlayerAdded.fire(p2); tick(1); Act.OnServerEvent.fire(p2, "ready"); tick(0.5)
			local function r2() return p2.Character.HumanoidRootPart end
			r2().CFrame = root().CFrame * CF.new(3, 0, 0); tick(0.4)
			local function st() local s = State:GetAttribute("Duel"); return s ~= "" and serde.decode("json", s) or nil end
			if process.env.DUEL == "ougi" then -- 奥義：BLADES の刀で、当たる・避ければ外れる・溜まるまで打てない
				Act.OnServerEvent.fire(p2, "duel", "ask", player.UserId); tick(0.4); key("One"); tick(4)
				local i = st().who[1] == player.UserId and 1 or 2; local n0 = st().ki[i]
				Act.OnServerEvent.fire(player, "duel", "act", "ougi"); tick(1); ok("溜まる前は、打てない", st().hp[3 - i] == 100 and n0 == 0)
				local function fill() -- 斬り合って、溜める
					local z, n = T, 0
					while st() and st().ki[i] < 100 and T - z < 200 do n += 1; if n % 10 == 0 then r2().CFrame = CF.lookAt(root().Position + root().CFrame.LookVector * 1.6 * 3.2, root().Position) end; if n % 12 == 0 then click(1) end; if n % 70 == 0 and st() and st().ph == "fight" then local b2 = env.require(shared.Config).first[p2:GetAttribute("Blade") or "mumei"]; Act.OnServerEvent.fire(p2, "duel", "act", b2); tick(0.2); Act.OnServerEvent.fire(p2, "duel", "hit", b2) end; tick(1 / 30) end
					return T - z
				end
				local s = fill(); ok("斬り合って溜まる", st() and st().ki[i] == 100, string.format("%.0f秒 %d本目 %d-%d", s, st().r, st().w[1], st().w[2])); tick(0.3)
				Sh.ougi.give = 30; Sh.hp = 5000; Sh.sec = 1e5; Act.OnServerEvent.fire(player, "duel", "leave"); tick(6) -- ここからは、一太刀で満ちる事にして、刀を一本ずつ見る
				local all = {}; for b in env.require(shared.Forge).swords do table.insert(all, b) end; table.sort(all)
				local part_, of_ = tonumber(process.env.PART) or 1, tonumber(process.env.OF) or 1
				for j, b in all do
					if j % of_ ~= part_ % of_ then continue end
					local out, e0 = {}, errors
					for k = 1, 2 do
						local z = T; while T - z < 14 and st() and st().ph ~= "fight" do tick(0.2) end
						if not st() then Act.OnServerEvent.fire(p2, "duel", "ask", player.UserId); tick(0.4); key("One"); tick(4) end
						player:SetAttribute("Blade", b); r2().CFrame = CF.lookAt(root().Position + root().CFrame.LookVector * 1.6 * 3.2, root().Position); tick(1.3)
						if st().ki[i] < 100 then local f = env.require(shared.Config).first[b]; local s = env.require(shared.Config).slash[f]; Act.OnServerEvent.fire(player, "duel", "act", f); tick(s.from / s.speed + 0.05); Act.OnServerEvent.fire(player, "duel", "hit", f); tick(0.9) end
						i = st().who[1] == player.UserId and 1 or 2
						local h, at, w = st().hp[3 - i], st().at, st().w[i]; local full = st().ki[i]; r2().CFrame = CF.lookAt(root().Position + root().CFrame.LookVector * 1.6 * 3.2, root().Position)
						if process.args[5] == "touch" then Hud.press.musou(true) else key("E") end; tick(0.45); local none = st().ki[i]
						if k == 2 then Act.OnServerEvent.fire(p2, "duel", "act", "dodge") end; tick(0.3 + Sh.ougi.sec + 0.3)
						out[k] = { full = full, none = none, d = math.min(h, h - st().hp[3 - i]), h = h, add = st().at - at }; tick(0.9)
					end
					ok("奥義 " .. b, errors == e0 and out[1].full == 100 and out[1].none == 0 and out[1].d == math.min(out[1].h, 30) and out[1].add > 2 and out[2].d == 0 and out[2].none == 0, string.format("傷%d 時%.1f 避%d", out[1].d, out[1].add, out[2].d))
				end
				do -- 自分が受ける側
					local z = T; while T - z < 14 and st() and st().ph ~= "fight" do tick(0.2) end
					local b2 = env.require(shared.Config).first[p2:GetAttribute("Blade") or "mumei"]
					local function aim_() r2().CFrame = CF.lookAt(root().Position + root().CFrame.LookVector * 1.6 * 3.2, root().Position) end
					for k = 1, 2 do
						aim_(); tick(1.2); Act.OnServerEvent.fire(p2, "duel", "act", b2); tick(0.2); Act.OnServerEvent.fire(p2, "duel", "hit", b2); tick(0.9)
						local h, was = st().hp[i], root().Position; aim_(); Act.OnServerEvent.fire(p2, "duel", "act", "ougi"); tick(0.4)
						if k == 2 then Hud.press.dodge(true); Hud.press.dodge(false) end; tick(0.6); click(1); tick(2.2)
						local got = h - st().hp[i]; ok(k == 1 and "受けると、三十減って、動けない" or "合図を見て避ければ、外れる", got == (k == 1 and 30 or 0) and (k == 2 or (root().Position - was).Magnitude < 2), got)
						tick(1)
					end
				end
				tick(1); ok("終われば動ける", player:GetAttribute("Duel") ~= nil); local rs = root().Position; ok("高さが変わらない", math.abs(rs.Y - 2.9) < 0.4, rs.Y)
				print("エラー", errors, "だめ", bad); process.exit((errors + bad) > 0 and 1 or 0)
			end
			if process.env.DUEL == "waza" then -- 刀の技：全部の刀で、受けて減る・避ければ減らない
				Act.OnServerEvent.fire(p2, "duel", "ask", player.UserId); tick(0.4); key("One"); tick(4); local i = st().who[1] == player.UserId and 1 or 2
				for b in env.require(shared.Forge).swords do
					local n = env.require(shared.Config).first[b]; for _ = 1, 8 do if env.require(shared.Config).slash[n].last then break end; n = env.require(shared.Config).slash[n].next end
					local out, plain = {}, b == "mumei" or b == "shiranagashi" or b == "uemura"
					for k = 1, 2 do
						if st().ph ~= "fight" then local z = T; while T - z < 12 and st() and st().ph ~= "fight" do tick(0.2) end end
						if not st() then Act.OnServerEvent.fire(p2, "duel", "ask", player.UserId); tick(0.4); key("One"); tick(4) end
						player:SetAttribute("Blade", b); r2().CFrame = CF.lookAt(root().Position + root().CFrame.LookVector * 1.6 * 3.2, root().Position); tick(0.9)
						local s = env.require(shared.Config).slash[n]; local h0, e0 = st().hp[3 - i], errors
						Act.OnServerEvent.fire(player, "duel", "act", n); tick(s.from / s.speed + 0.05); Act.OnServerEvent.fire(player, "duel", "hit", n); tick(0.2); local h1 = st().hp[3 - i]
						if k == 2 then Act.OnServerEvent.fire(p2, "duel", "act", "dodge") end; tick(0.5); out[k] = string.format("%d+%d", h0 - h1, h1 - st().hp[3 - i]); out[k + 2] = h1 - st().hp[3 - i]; out[k + 4] = h0 - h1; tick(0.6); if errors > e0 then print("技のエラー", b) end
					end
					ok("技 " .. b, out[5] > 0 and (plain and out[3] == 0 or not plain and out[3] > 0) and out[4] == 0, out[1] .. " 避 " .. out[2])
				end
				print("エラー", errors, "だめ", bad); process.exit((errors + bad) > 0 and 1 or 0)
			end
			key("Q"); key("One"); tick(0.4); ok("返事を待つ間は、始まらない", st() == nil)
			Act.OnServerEvent.fire(p2, "duel", "yes"); tick(0.4); ok("受けると、始まる", st() ~= nil and st().ph == "ready" and player:GetAttribute("Duel") == 22 and p2:GetAttribute("Duel") == player.UserId)
			local function face(m) r2().CFrame = CF.lookAt(root().Position + root().CFrame.LookVector * m * 3.2, root().Position) end
			face(1.6); tick(3.4); ok("一本目", st().ph == "fight" and st().hp[1] == 100 and st().hp[2] == 100)
			local i = st().who[1] == player.UserId and 1 or 2
			-- 届かない所からの嘘の当たりは、通らない
			r2().CFrame = root().CFrame * CF.new(0, 0, -8 * 3.2); Act.OnServerEvent.fire(player, "duel", "act", "slash1"); tick(0.25); Act.OnServerEvent.fire(player, "duel", "hit", "slash1"); tick(0.4); ok("遠い当たりは通らない", st().hp[3 - i] == 100, st().hp[3 - i])
			Act.OnServerEvent.fire(player, "duel", "act", "hatsuhi_1"); tick(0.3); Act.OnServerEvent.fire(player, "duel", "hit", "hatsuhi_1"); tick(0.3); ok("差していない刀の太刀は通らない", st().hp[3 - i] == 100)
			face(1.6); tick(0.3); click(1); tick(0.8); ok("斬ると、減る", st().hp[3 - i] < 100, st().hp[3 - i])
			local was = st().hp[3 - i]; face(1.6); tick(0.6); click(1); tick(0.12); Act.OnServerEvent.fire(p2, "duel", "act", "parry"); tick(0.7); ok("見切られると、減らない", st().hp[3 - i] == was, st().hp[3 - i])
			local h0 = st().hp[i]; face(1.6); tick(1); local b2 = env.require(shared.Config).first[p2:GetAttribute("Blade") or "mumei"]; Act.OnServerEvent.fire(p2, "duel", "act", b2); tick(0.2); Act.OnServerEvent.fire(p2, "duel", "hit", b2); tick(0.5); ok("相手の太刀で、自分も減る", st().hp[i] < h0, st().hp[i])
			local far, t0, n, rr = 0, T, 0, 0
			while st() and st().ph ~= "over" and T - t0 < 200 do
				n += 1; if n % 10 == 0 then face(1.6) end; if n % 12 == 0 then click(1) end; tick(1 / 30); far = math.max(far, dd(root().Position))
				if process.env.DBG and n % 15 == 0 and n < 700 then print(n, player:GetAttribute("Clip"), State:GetAttribute("Duel")) end
				if st() and st().ph == "end" and rr == 0 then rr = 1; tick(1); ok("取られた方は、膝をつく", st().w[i] == 1, st().w[i]) end
			end
			ok("二本取って終わる", st() and st().ph == "over" and st().win == i and st().w[i] == 2, string.format("%.0f秒", T - t0)); ok("輪の外へ出ない", far <= Sh.ring + 0.05, far)
			tick(1); tick(4.5); ok("終われば、もとに戻る", st() == nil and player:GetAttribute("Duel") == nil and p2:GetAttribute("Duel") == nil)
			local coin = tonumber(string.match(player:GetAttribute("Mat") or "", '"zeni":(%d+)')); ok("銭が入る", coin == (env.require(shared.Config).dan and 50 or 30), coin)
			if process.env.DAN then ok("段位が付く", player:GetAttribute("Dan") == 10 and p2:GetAttribute("Dan") == 0, player:GetAttribute("Dan")) end
			-- 三回までしか数えない
			local Sv = env.require(serverDir.Save); local c = {}; for k = 1, 4 do c[k] = Sv.duel(player, 22, true, os.time()) or "×" end; ok("同じ相手は三回まで", c[1] == 2 and c[3] == 4 and c[4] == "×", table.concat(c, " ")); ok("次の日は、また数える", Sv.duel(player, 22, true, os.time() + 86400 * 2) == 5)
			-- 途中で抜ける
			root().CFrame = CF.new(-(Sh.gate[1]) * 3.2, 2.9, Sh.gate[2] * 3.2); r2().CFrame = root().CFrame * CF.new(3, 0, 0); tick(4); key("Q"); key("One"); tick(0.4); Act.OnServerEvent.fire(p2, "duel", "yes"); tick(5); ok("もう一度始まる", st() ~= nil and st().ph == "fight", State:GetAttribute("Duel"))
			table.remove(crowd, 2); Players.PlayerRemoving.fire(p2); p2.Parent = nil; tick(0.5); ok("相手が抜けたら、終わる", st() ~= nil and st().ph == "over"); tick(5); ok("片付く", st() == nil and player:GetAttribute("Duel") == nil); ok("また歩ける", go(-13, -2, 1.2))
		end
		print("エラー", errors, "だめ", bad); process.exit((errors + bad) > 0 and 1 or 0)
	end
	if process.env.TAIKO then -- 太鼓：TAIKO=1
		if process.env.YOKO then player:SetAttribute("Skin", "yoko"); tick(1) end
		local list = {}; for _, l in V_.list do if l[1] == "Taiko" then table.insert(list, l) end end
		for n, l in list do
			local a = math.rad(l[5]); local dx, dy = math.sin(a), -math.cos(a); if dx * (V_.raid.x - l[2]) + dy * (V_.raid.y - l[3]) < 0 then dx, dy = -dx, -dy end
			root().CFrame = CF.new(-(l[2] + dx * 1.9) * 3.2, 2.9, (l[3] + dy * 1.9) * 3.2); tick(0.4)
			ok("叩くが出る " .. n, looked ~= nil and string.find(looked, "太鼓") ~= nil, looked)
			local near_, up = -9, 0
			for k = 1, 4 do
				uis.InputBegan.fire({ KeyCode = Enum.KeyCode.Q, UserInputType = Enum.UserInputType.Keyboard }, false)
				for _ = 1, 10 do
					tick(1 / 30)
					for _, q in M_.GetDescendants(env.workspace) do
						if q.ClassName == "Part" and math.abs(q.Size.X - 1.28) < 1e-3 then
							for _, e in { -0.64, 0.64 } do
								local t = q.CFrame * env.Vector3.new(e, 0, 0); local m = (-t.X / 3.2 - l[2]) * dx + (t.Z / 3.2 - l[3]) * dy
								near_ = math.max(near_, 0.75 - m); up = math.max(up, t.Y / 3.2)
							end
						end
					end
				end
			end
			print("ばちの先が皮へ入る深さ(m)", near_, "いちばん高い所", up)
			ok("ばちが皮へ届く " .. n, near_ > -0.06 and near_ < 0.08 and up > 1.9)
		end
		tick(1.4); local left = 0; for _, q in M_.GetDescendants(env.workspace) do if q.ClassName == "Part" and math.abs(q.Size.X - 1.28) < 1e-3 then left += 1 end end
		ok("やめると、ばちをしまう", left == 0, left); local fl = 0; for _, q in M_.GetDescendants(env.workspace) do if q.ClassName == "Part" and q.Shape == env.Enum.PartType.Ball and q.Material == env.Enum.Material.Neon then fl += 1 end end; print("灯籠の芯", fl)
		print("エラー", errors, "だめ", bad); process.exit((errors + bad) > 0 and 1 or 0)
	end
	if process.env.TOMO then -- お供：待っている → 近づくと場面 → 仲間 → ついて来る・待たせる・品を渡す
		local To, Sv, St_, Ot = env.require(clientDir.Otomo), env.require(serverDir.Save), env.require(shared.Stage), env.require(shared.Otomo)
		tick(2); ok("終えていない章のお供は、いない", next(To.home) == nil)
		Act.OnServerEvent.fire(player, "tomo", "join", "mamedanuki"); Act.OnServerEvent.fire(player, "tomo", "ato", "mamedanuki"); tick(0.5); ok("章を終える前は、仲間にならない", player:GetAttribute("Tomos") == "" and player:GetAttribute("Ato") == "")
		local function talkOut() for _ = 1, 40 do if not Hud.talking() then break end; key("Q"); tick(0.2) end; tick(0.8) end
		local function flagAt(x, y) for _, f in Hud.flags do local d = f.part.Position - V.new(-x * 3.2, 0, y * 3.2); if f.on and (d * V.new(1, 0, 1)).Magnitude < 1 then return true end end return false end -- その場所の上に、旗が出ているか
		local function hunt(id) -- 三つの跡をたどり、ハツに飯をもらう
			local n = 0
			for i, q in Ot.trail[id].at do root().CFrame = CF.new(-(q[1] + 0.6) * 3.2, 2.9, q[2] * 3.2); tick(0.6); if looked and string.find(looked, "足あと") then n += 1 end; key("Q"); talkOut(); if Ot.step(player:GetAttribute("Ato"), id) ~= i then print("跡", i, player:GetAttribute("Ato"), looked) end end
			ok("足あとを、三つたどれる " .. id, n == 3 and Ot.step(player:GetAttribute("Ato"), id) == 3, player:GetAttribute("Ato")); ok("飯を渡すまでは、仲間にならない", To.home[id] ~= nil and (Act.OnServerEvent.fire(player, "tomo", "join", id) or true) and not string.find(player:GetAttribute("Tomos"), id))
			root().CFrame = CF.new(0, 2.9, 20 * 3.2); tick(0.5); ok("跡の後は、ハツの上に旗", flagAt(V_.npc.hatsu[1], V_.npc.hatsu[2]))
			root().CFrame = CF.new(-(V_.npc.hatsu[1] - 1.2) * 3.2, 2.9, V_.npc.hatsu[2] * 3.2); tick(0.6); key("Q"); talkOut(); ok("ハツから、飯をもらう", Ot.step(player:GetAttribute("Ato"), id) == 4, player:GetAttribute("Ato")); root().CFrame = CF.new(0, 2.9, 20 * 3.2); tick(0.8); ok("待っている者の旗が、遠くからでも出る", flagAt(Ot.of[id].spot[1], Ot.of[id].spot[2]) and not flagAt(V_.npc.hatsu[1], V_.npc.hatsu[2]))
		end
		Sv.win(player, St_.ids[1]); tick(1); ok("初めは、足あとだけ", To.home.mamedanuki == nil and To.atoOn == true); hunt("mamedanuki"); tick(0.5); ok("豆狸が、門のそばで待っている", To.home.mamedanuki ~= nil and To.home.mamedanuki.bag ~= nil and To.home.nekomata == nil)
		root().CFrame = CF.new(-1.0 * 3.2, 2.9, -18.4 * 3.2); tick(0.5); local on = To.on; tick(2); ok("近づくと、場面が始まる", on and Hud.gui.Enabled == false)
		local n = 0; while To.on and n < 60 do tick(0.5); n += 1 end; ok("場面が終わる", not To.on and Hud.gui.Enabled, n / 2 .. "秒"); tick(1)
		ok("豆狸が、お供になった", player:GetAttribute("Tomo") == "mamedanuki" and To.of(player) ~= nil and To.of(player).id == "mamedanuki" and To.home.mamedanuki == nil)
		local far_, names = 0, {}
		for _ = 1, 40 do tick(0.1, function(r) return V.new(0, 0, 1) end); local q = To.of(player); far_ = math.max(far_, ((q.pos - root().Position) * V.new(1, 0, 1)).Magnitude / 3.2); names[q.p.name] = true end
		ok("歩くと、ついて来る", far_ < 4.5 and (names.run or names.walk) == true, string.format("離れ %.1fm %s", far_, table.concat(m_keys(names), ","))); tick(10); ok("止まっていると、座る", To.of(player).p.name == "sit", To.of(player).p.name)
		Sv.win(player, St_.ids[2]); Sv.win(player, St_.ids[3]); tick(1); hunt("nekomata"); tick(0.5); ok("猫又が、膳のそばに座っている", To.home.nekomata ~= nil and To.home.nekomata.p.name == "sit")
		go(-5, -4.8, 0.3); go(-7.6, -6.6, 0.8); tick(0.5); on = To.on; tick(1.2); To.skip(); tick(1.5)
		ok("飛ばしても、仲間になる", on and not To.on and player:GetAttribute("Tomos") == "mamedanuki,nekomata" and player:GetAttribute("Tomo") == "nekomata"); ok("豆狸は、空き家の前へ", To.home.mamedanuki ~= nil and To.home.mamedanuki.p.name == "sit")
		Act.OnServerEvent.fire(player, "tomo", "give", "koma"); tick(0.5); ok("持っていない品は、渡せない", player:GetAttribute("Gave") == "")
		local rng = env.Random.new(3); for d = 1, 15 do Sv.ido(player, d * 86400, rng) end; tick(0.3)
		To.open("mamedanuki"); tick(0.3); ok("お供の画面が開く", Hud.deal == true and To.shown()); To.show("koma"); tick(0.2); To.close()
		Act.OnServerEvent.fire(player, "tomo", "give", "koma"); tick(0.5); ok("思い出の品を渡せる", player:GetAttribute("Gave") == "koma" and Ot.bond("mamedanuki", "koma") == 1)
		do local h = To.home.mamedanuki; local k = {}; for i = 1, 4 do k[i] = env.Instance.new("Part"); k[i].Name = "M_Kazari" .. i; k[i].Parent = h.p.model end; h.gave = nil; tick(0.2); ok("渡した品だけ、身に着ける", k[1].Transparency == 1 and k[2].Transparency == 0 and k[3].Transparency == 1 and k[4].Transparency == 1) end
		Act.OnServerEvent.fire(player, "tomo", "with", "-"); tick(0.8); ok("里で待たせる", player:GetAttribute("Tomo") == "" and To.of(player) == nil and To.home.nekomata ~= nil); root().CFrame = CF.new(0, 2.9, -20 * 3.2); tick(0.8); ok("待たせている者の旗が、遠くからでも出る", flagAt(Ot.of.nekomata.rest[1], Ot.of.nekomata.rest[2]))
		Act.OnServerEvent.fire(player, "tomo", "with", "mamedanuki"); tick(0.8); ok("連れて行く", To.of(player) ~= nil and To.of(player).id == "mamedanuki" and To.home.mamedanuki == nil)
		print("エラー", errors, "だめ", bad); process.exit((errors + bad) > 0 and 1 or 0)
	end
	local seenAll = true
	for _, l in { { V_.npc.hatsu, "ハツ", 1.7 }, { { -3.0, 7.6 }, "井戸", 1.4 }, { { 0, 9 }, nil, 1 }, { { 0, 30.4 }, "祠", 0.4 }, { { 0, -6 }, nil, 1 }, { { -5, -4.8 }, nil, 0.3 }, { V_.npc.rokurota, "鍛冶場", 2 }, { { -5, -4.8 }, nil, 0.3 }, { { 0, -10 }, nil, 1 }, { V_.board, "依頼板", 1.2 }, { V_.npc.tomori, "燈", 1.4 }, { { 0, -10.6 }, nil, 1 }, { { 11, -10.6 }, nil, 0.8 }, { { V_.raid.ema[1] + 1.2, V_.raid.ema[2] + 1.6 }, "札", 0.5 }, { { V_.raid.shop[1], V_.raid.shop[2] + 0.8 }, "交換所", 0.5 }, { { V_.raid.show[1], V_.raid.show[2] - 3.1 }, "褒美", 0.5 }, { V_.raid.gate, "石段", 1.2 }, { { 11, -10.6 }, nil, 0.8 }, { { 0, -10.6 }, nil, 1 } } do
		local got = go(l[1][1], l[1][2], l[3]); tick(0.2)
		if l[2] then
			local n, b4 = #said, pap; local was_ = looked; local hit = looked ~= nil and (string.find(looked, l[2]) ~= nil or looked == "続きを聞く"); key("Q")
			if l[2] == "鍛冶場" then -- 一度目の一押しで開き、話もできる
				local a = Hud.choosing(); key("One"); tick(0.3); local b = Hud.gear == true; env.require(clientDir.Gear).open(nil); tick(0.3); key("Q"); key("Two"); ok("鍛冶場は一度目から開く", a and b and #said > n)
			end
			local Kk = env.require(clientDir.Kokan); local re = #said > n or pap ~= b4 or Hud.reading() or Kk.on() or env.require(clientDir.Ido).on() or env.require(clientDir.Irai).on(); env.require(clientDir.Irai).close(); Kk.close(); env.require(clientDir.Ido).close(); if not (got and hit and re) then seenAll = false; print("届かない", l[2], was_, got, looked, re, -root().Position.X / 3.2, root().Position.Z / 3.2) end
			for _ = 1, 4 do if not Hud.reading() then break end key("Q"); tick(0.05) end
			for _ = 1, 90 do if not Hud.talking() then break end key("Q"); tick(0.05) end; if Hud.choosing() then Hud.menu(nil) end
		elseif not got then seenAll = false; print("歩けない", l[1][1], l[1][2]) end
	end
	ok("全員と話し、全部調べられる", seenAll, #said .. "行")
	do -- 着物屋：二章を終えると店が出て、着せ替えが開く
		local Wd, old = env.require(clientDir.Wardrobe), player:GetAttribute("Cleared")
		go(0, 9, 1); go(-3.6, 18.2, 0.5); tick(0.2); local early = looked ~= nil and string.find(looked, "着物") ~= nil
		player:SetAttribute("Cleared", "yakusoku,iginashi"); tick(0.3); local seen = looked ~= nil and string.find(looked, "着物") ~= nil
		key("Q"); tick(0.5); local open = Wd.now() ~= nil; Wd.pick("kyubi"); tick(0.3); open = open and Wd.now().id == "kyubi" and Wd.now().room ~= nil; do local p_ = Wd.now().p; tick(0.6); local n0 = p_.blaze and p_.blaze.lit; Wd.draw(); tick(0.45); local n1 = p_.blaze and p_.blaze.lit; tick(2); ok("九つ火は、納めていれば燃えず、抜くと刃いっぱいに燃える", n0 == 0 and p_.blaze.lit == 8, tostring(n0) .. " " .. tostring(n1) .. " " .. tostring(p_.blaze and p_.blaze.lit)); Wd.draw(); tick(3); ok("納めると消える", p_.blaze.lit == 0, tostring(p_.blaze.lit)) end; do local Tr = env.require(clientDir.Trial); Wd.ougi(); tick(1.5); ok("着せ替えから、奥義を見て戻れる", Wd.now() == nil and Tr.now() ~= nil and Tr.now().id == "kyubi" and Tr.now().tab == "ougi" and (function() key("C"); tick(0.5); return Tr.now() == nil and Wd.now() ~= nil and Wd.now().id == "kyubi" end)()) end; Wd.pick(""); tick(0.3); open = open and Wd.now().id == ""; Wd.close(); tick(1.5)
		do -- 装いの頁は、人ごと
			local C_ = env.require(shared.Outfit); Wd.open(function() end); tick(0.2); local m, o, bad = {}, {}, 0
			for _ = 1, 8 do Wd.step(1); m[Wd.now().id] = true; if (C_.of[Wd.now().id] or C_.plain).char == "yoko" then bad += 1 end end; local was = Wd.now().id
			Wd.who("yoko"); tick(0.2); for _ = 1, 4 do Wd.step(1); o[Wd.now().id] = true; if (C_.of[Wd.now().id] or C_.plain).char ~= "yoko" then bad += 1 end end; Wd.who("nanashi"); tick(0.2)
			ok("装いは、ナナシとおようの頁に分かれる", bad == 0 and m[""] and o.yoko and Wd.now().id == was, tostring(bad) .. " " .. was); Wd.close(); tick(0.3)
		end
		ok("着物屋で、着物を見られる", seen and open and Wd.now() == nil and early, `{seen} {open} {early} {looked}`)
		if won ~= nil then player:SetAttribute("Cleared", "yakusoku,iginashi"); tick(0.3); go(-3.0, 20.6, 0.5); tick(0.3); local at_ = looked; key("Q"); tick(0.4); local m = Hud.choosing(); key("Two"); tick(0.4); local said_ = not Hud.choosing(); for _ = 1, 4 do key("Q"); tick(3) end; key("Q"); tick(0.4); key("One"); tick(0.5); local op = Wd.now() ~= nil; Wd.close(); tick(0.5); ok("女主人と話し、着物を見せてもらえる", at_ ~= nil and string.find(at_, "着物屋") ~= nil and m and said_ and op, `{at_} {m} {said_} {op}`) end
		player:SetAttribute("Cleared", old); tick(0.3); go(0, 9, 1); go(0, -6, 1); go(0, -10, 1)
	end
	do -- 跳ぶ・はしご（どこへ置いても、同じ仕組み）
		local Cl, h = env.require(clientDir.Climb), player.Character:FindFirstChildOfClass("Humanoid")
		local function hop() Hud.press.jump(true); Hud.press.jump(false) end
		air(0.3); hop(); local hi = air(1); hop(); hop(); local hi2 = air(1.2)
		ok("里で跳べる", hi > 0.9 and hi < 1.6 and math.abs(hi - hi2) < 0.1 and root().Position.Y < 3, string.format("高さ %.2fm %.2fm", hi, hi2))
		do -- 動きながら跳ぶと、駆ける一歩のまま跳び、着いたらそのまま駆け続ける。その場では、両足で跳ぶ
			local at0, seen, P_ = root().CFrame, {}, env.require(clientDir.Puppet)
			local old_ = P_.play; P_.play = function(q, n, o) if seen[#seen] ~= n and q.who == "hero" then table.insert(seen, n) end; return old_(q, n, o) end
			air(0.4, function() return V.new(1, 0, 0) end); root().AssemblyLinearVelocity = V.new(10, 0, 0); hop(); air(1.0, function() return V.new(1, 0, 0) end)
			local l_ = table.concat(seen, " "); table.clear(seen); air(0.4); hop(); air(1.3); local m_ = table.concat(seen, " "); P_.play = old_
			ok("動きながらの跳びと、その場の跳びが違う", string.find(l_, "bound%u brisk") ~= nil or string.find(l_, "bound%u run") ~= nil, l_ .. " / " .. m_); root().CFrame = at0; air(0.2)
		end
		do -- 「避」を押し続けると駆ける。離すと早歩き、跳ばない
			local at0, away = root().CFrame, function() return V.new(1, 0, 0) end
			air(0.3, away); local slow = h.WalkSpeed; Hud.press.dodge(true); local lift_ = air(0.6, away); local fast = h.WalkSpeed; Hud.press.dodge(false); air(0.3, away); local back = h.WalkSpeed
			ok("「避」の長押しで駆ける", slow < 12 and fast > 18 and back == slow and lift_ < 0.1, string.format("%.1f → %.1f → %.1f 浮き %.2f", slow / 3.2, fast / 3.2, back / 3.2, lift_)); root().CFrame = at0; air(0.3)
		end
		local at, f = root().Position, V.new(0, 0, 1)
		local l = { base = at + V.new(0, -2.9, 2.5), top = at + V.new(0, -2.9 + 6 * 3.2, 2.5), face = f }
		table.insert(Cl.ladders, l)
		Hud.press.jump(true); air(1); local still = root().Position.Y - at.Y; local up = air(1.2, function() return f end)
		local part = root().Position.Y - at.Y; air(3.5, function() return h.PlatformStand and f or V.zero end)
		ok("はしごを登る。手を止めれば止まる", h.PlatformStand and still < 1 and up > 2 and up < 5 or not h.PlatformStand and still < 1 and up > 2, string.format("止 %.1f 途中 %.1f 上 %.1f", still, up, (root().Position.Y - at.Y) / 3.2))
		table.clear(Cl.ladders); _ = part
		h.PlatformStand = false; root().CFrame = CF.new(at); root().AssemblyLinearVelocity = V.zero; air(1)
	end
	tick(16)
	ok("門まで歩ける", go(V_.gate[1], V_.gate[2], 0.8)); tick(0.3)
	key("Q"); ok("出発の画面が出る", Hud.choosing()); key("Six"); ok("やめられる", not Hud.choosing() and #trips == 0)
	-- 待ち合わせ：もう一人が加わり、二人で出る
	local p2 = new("Player"); p2.Name, p2.UserId, p2.DisplayName = "友", 22, "友"; rawset(p2, "GetJoinData", function() return {} end)
	p2.Parent = Players; table.insert(crowd, p2); Players.PlayerAdded.fire(p2); tick(1); Act.OnServerEvent.fire(p2, "ready"); tick(0.5)
	do local r2 = p2.Character and M_.FindFirstChild(p2.Character, "HumanoidRootPart"); print((r2 and M_.FindFirstChild(r2, "Name") and "○" or "だめ") .. " ほかの人の頭の上に、アイコンと名前") end
	local Meet, Talk, Trade, Opt = env.require(clientDir.Meet), env.require(clientDir.Talk), env.require(clientDir.Trade), env.require(clientDir.Option)
	local function room() local q = Meet.rooms()[1]; if not q then return "" end; local t = {}; for i, id in q.list do t[i] = id .. (q.ok[i] and "o" or "") end; return table.concat(t, ",") end
	local function from2(...) Act.OnServerEvent.fire(p2, ...); tick(0.3) end
	key("Q"); key("Five"); tick(0.4); ok("部屋を作ると、部屋の画面が開く", room() == "11" and Hud.meet == true)
	from2("gate", "join", 1); ok("遠い人は入れない", room() == "11")
	p2.Character.HumanoidRootPart.CFrame = CF.new(-(V_.gate[1] + 1) * 3.2, 2.9, (V_.gate[2] + 1) * 3.2); tick(0.5)
	from2("gate", "join", 1); ok("近くの人は入れる", room() == "11,22")
	Act.OnServerEvent.fire(player, "gate", "go"); tick(3); ok("準備がそろうまで、親でも出発できない", #trips == 0 and not player:GetAttribute("Going"))
	from2("gate", "go"); from2("gate", "ok", true); ok("準備よしが付く", room() == "11,22o")
	from2("gate", "go"); tick(2.5); ok("子は出発させられない", #trips == 0)
	local heard = {}; table.insert(Talk.heard, function(id, w) table.insert(heard, id .. w) end)
	key("One"); tick(0.5); from2("stamp", 2); from2("stamp", 3); ok("御札が届く。続けては送れない", table.concat(heard, " ") == "11#1 22#2")
	Act.OnServerEvent.fire(player, "gate", "kick", 22); tick(0.3); ok("親は、外せる", room() == "11"); from2("gate", "join", 1); ok("外された人は、戻れない", room() == "11")
	Act.OnServerEvent.fire(player, "gate", "leave"); tick(0.3); ok("出ると画面も閉じる", room() == "" and not Hud.meet)
	from2("gate", "make", "yakusoku"); tick(0.2); key("Q"); tick(0.2); ok("ほかの人の部屋が並ぶ", Hud.meet == true and not Meet.mine()); Meet.close()
	Act.OnServerEvent.fire(player, "gate", "join", 2); tick(0.4); from2("gate", "leave"); ok("親が抜けると、次の人が親になる", room() == "11")
	Act.OnServerEvent.fire(player, "gate", "leave"); tick(0.3)
	-- 取引
	local function mat(p, k) return serde.decode("json", p:GetAttribute("Mat"))[k] or 0 end
	env.require(serverDir.Save).give(player, { kami = 5 }); env.require(serverDir.Save).give(p2, { tsume = 3 }); tick(0.2)
	local k0, t0, k2 = mat(player, "kami"), mat(player, "tsume"), mat(p2, "kami")
	from2("trade", "ask", 11); ok("取引の申し込みが届く", Hud.choosing()); key("One"); tick(0.4); ok("取引の画面が開く", Hud.deal == true)
	Act.OnServerEvent.fire(player, "trade", "put", "kami", 2); from2("trade", "put", "tsume", 99); from2("trade", "ok", true); ok("中身を変えた直後は、承諾できない", Hud.deal == true)
	tick(2.2); from2("trade", "ok", true); Act.OnServerEvent.fire(player, "trade", "put", "kami", 1); tick(2.3)
	Act.OnServerEvent.fire(player, "trade", "ok", true); tick(0.3); ok("中身が変わると、承諾は外れる", Hud.deal == true and mat(player, "kami") == k0)
	from2("trade", "ok", true); ok("両方の承諾で入れ替わる", not Hud.deal and mat(player, "kami") == k0 - 3 and mat(player, "tsume") == t0 + 3 and mat(p2, "kami") == k2 + 3 and mat(p2, "tsume") == 0, mat(player, "tsume"))
	tick(4); from2("trade", "ask", 11); key("Two"); tick(0.3); ok("断れる", not Hud.deal and not Hud.choosing())
	-- 合いの手の登録
	do -- コードと着せ替え
		local Codes, Sv = env.require(serverDir.Codes), env.require(serverDir.Save)
		ok("混ぜ方が標準の SHA-256 と同じ", (string.gsub(Codes.sha("abc"), ".", function(c) return string.format("%02x", string.byte(c)) end)) == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
		ok("買っていない衣は着られない", (function() Act.OnServerEvent.fire(player, "equip", "skin", "kyubi"); tick(0.5); return (player:GetAttribute("Skin") or "") == "" end)())
		Act.OnServerEvent.fire(player, "code", "WRONG-CODE-1"); tick(1.5); ok("違うコードでは開かない", player:GetAttribute("Skins") == "")
		local h; for k, v in Codes.of do if v.id == "outfits" then h = k end end; local real = Codes.find; Codes.find = function(q) return q == "TEST" and Codes.of[h] or real(q) end
		Act.OnServerEvent.fire(player, "code", "TEST"); tick(1.5); Codes.find = real
		ok("コードで着せ替えが開く", player:GetAttribute("Skins") == (env.require(shared.Config).ch8 and "yoko," .. (env.require(shared.Config).kitsunebi and "kitsunebi," or "") or "") .. "uragoromo,kyubi,guren,shogatsu", player:GetAttribute("Skins"))
		Act.OnServerEvent.fire(player, "equip", "skin", "kyubi"); tick(1); ok("九尾に着替えられる", player:GetAttribute("Skin") == "kyubi")
		Act.OnServerEvent.fire(player, "equip", "skin", "kaihatsu"); tick(0.5); ok("開発者の姿は、コードでも着られない", player:GetAttribute("Skin") == "kyubi")
		Act.OnServerEvent.fire(player, "equip", "blade", "pc"); tick(0.5); ok("パソコンは、ほかの人には持てない", player:GetAttribute("Blade") ~= "pc")
		tick(3); local h2; for k, v in Codes.of do if v.id == "dev" then h2 = k end end
		Codes.find = function(q) return q == "TESTDEV" and Codes.of[h2] or real(q) end
		Act.OnServerEvent.fire(player, "code", "TESTDEV"); tick(1.5); Codes.find = real
		Act.OnServerEvent.fire(player, "equip", "skin", "kaihatsu"); tick(0.5); ok("開発者のコードで、開発者の姿とパソコンになる", player:GetAttribute("Skin") == "kaihatsu" and player:GetAttribute("Blade") == "pc", player:GetAttribute("Skins"))
		Act.OnServerEvent.fire(player, "equip", "skin", ""); tick(1); ok("元の衣へ戻せる", player:GetAttribute("Skin") == "")
		do -- 開発者から、結灯を受け取る
			local r, V9 = root(), env.require(shared.Village); local was = r.CFrame
			Act.OnServerEvent.fire(player, "gift"); tick(0.3); ok("離れた所では、もらえない", player:GetAttribute("Gift") ~= true)
			r.CFrame = CF.new(-(V9.npc.kaihatsu[1] + 1.4) * 3.2, 2.9, V9.npc.kaihatsu[2] * 3.2); tick(2.2)
			rawset(player, "IsInGroup", function() return false end)
			Act.OnServerEvent.fire(player, "gift"); tick(2.5); ok("コミュニティに入っていない人には、渡さない", player:GetAttribute("Gift") ~= true)
			rawset(player, "IsInGroup", function(_, g) return g == 341221787 end)
			Act.OnServerEvent.fire(player, "gift"); tick(0.5); ok("入っている人は、結灯をもらって腰に差す", player:GetAttribute("Gift") == true and player:GetAttribute("Blade") == "yuibi", player:GetAttribute("Blade"))
			local function gift() return player:FindFirstChild("PlayerGui"):FindFirstChild("Gift") end
			ok("受け取る場面が始まる", gift() ~= nil and not Hud.gui.Enabled); tick(8); key("Space"); tick(0.3)
			ok("腰に差すと、場面が終わって里へ戻る", gift() == nil and Hud.gui.Enabled == true)
			player:SetAttribute("Blade", "mumei"); tick(2.2); Act.OnServerEvent.fire(player, "gift"); tick(0.5); ok("結灯は、一人に一本", player:GetAttribute("Blade") == "mumei")
			Act.OnServerEvent.fire(player, "equip", "blade", "mumei"); r.CFrame = was; tick(0.5)
		end
		do -- 依頼板：三枚。進み具合は、祓った数からの引き算。礼は一度ずつ
			local r, L, Sv, Bd = root(), env.require(shared.Irai), env.require(serverDir.Save), env.require(clientDir.Irai); local was = r.CFrame
			local keep = M_.GetServerTimeNow; M_.GetServerTimeNow = function() return 1800000000 + T end -- 画面とサーバーの日付をそろえる
			local function now() return env.workspace:GetServerTimeNow() end
			local function rd() return L.read(player:GetAttribute("Irai"), now()) end
			local function mats() return serde.decode("json", player:GetAttribute("Mat") or "{}") end
			local function take(i) Act.OnServerEvent.fire(player, "irai", "take", i); tick(0.5) end
			local byo = mats().byo or 0; local o = rd(); ok("依頼が三枚、貼られている", o ~= nil and #o.list == 3 and o.list[1].v == 0, player:GetAttribute("Irai"))
			r.CFrame = CF.new(-V_.board[1] * 3.2, 2.9, (V_.board[2] + 2) * 3.2); tick(0.6)
			local q = o.list[1].q; take(1); ok("済むまでは、受け取れない", not rd().list[1].got)
			for _ = 1, q.n - 1 do Sv.kill(player, q.k) end; ok("あと一匹", rd().list[1].v == q.n - 1 and not L.due(player:GetAttribute("Irai"), now()))
			local i, v = Sv.kill(player, q.k); ok("何枚目かを知らせる", i == 1 and v == q.n and rd().list[1].done and L.due(player:GetAttribute("Irai"), now()))
			ok("済んだ後は、知らせない", Sv.kill(player, q.k) == nil)
			r.CFrame = CF.new(0, 2.9, 20 * 3.2); tick(0.6); take(1); ok("板から離れた所では、受け取れない", not rd().list[1].got)
			r.CFrame = CF.new(-V_.board[1] * 3.2, 2.9, (V_.board[2] + 2) * 3.2); tick(0.6)
			local b4 = mats(); take(1); local g, all = mats(), true; for k, n in L.gift(q) do if (g[k] or 0) - (b4[k] or 0) ~= n then all = false end end
			ok("礼が、書いてある通りに入る", all and rd().list[1].got); take(1); ok("二度は受け取れない", mats().tama == g.tama)
			take(4); ok("三つ納めるまで、最後の礼は無い", mats().tama == g.tama); take(9); take(0 / 0)
			for j = 2, 3 do local w = rd().list[j].q; for _ = 1, w.n do Sv.kill(player, w.k) end; take(j) end
			ok("三つとも納めた", rd().all); local t = mats().tama; take(4); take(4); ok("最後の礼は一度だけ", mats().tama == t + L.bonus.tama and rd().bonus)
			ok("技の数は、図鑑に混ざらない", not string.find(player:GetAttribute("Kills"), "#", 1, true), player:GetAttribute("Kills"))
			Bd.open(); tick(0.3); ok("板を開ける", Bd.on())
			do -- 済の印は、受け取った瞬間に押される（模擬の Tween は一瞬で終わるので、落ちた時の大きさ 0.93 → 戻って 1 を見る）
				local card, seal = player:GetAttribute("Irai"), nil; local head = string.match(card, "^%d+|%d+|"); for _, x in player:FindFirstChild("PlayerGui"):GetDescendants() do if x:IsA("ImageLabel") and x.Name == "Seal" and not seal then seal = x end end
				player:SetAttribute("Irai", head .. "9,0,0|"); tick(0.3); ok("終えただけでは、印は無い", seal and not seal.Visible)
				player:SetAttribute("Irai", head .. "9,0,0|1"); tick(0.05); local up = M_.FindFirstChildOfClass(seal, "UIScale").Scale; tick(0.8); ok("受け取った瞬間に、印が落ちてくる", seal.Visible and math.abs(up - 0.93) < 0.01 and math.abs(M_.FindFirstChildOfClass(seal, "UIScale").Scale - 1) < 0.01, up)
				player:SetAttribute("Irai", card); tick(0.2)
			end; Bd.close(); r.CFrame = was; Sv.give(player, { byo = byo - (mats().byo or 0) }); tick(0.5); M_.GetServerTimeNow = keep
		end
		do -- 井戸：一日に一度、思い出の品
			local r, W9, Wl = root(), env.require(shared.Ido), env.require(clientDir.Ido); local was = r.CFrame; local got = {}
			local cn = RS:FindFirstChild("Net"):FindFirstChild("Fx").OnClientEvent:Connect(function(k, a) if k == "ido" then table.insert(got, a) end end)
			r.CFrame = CF.new(-15 * 3.2, 2.9, 30 * 3.2); tick(0.6); Act.OnServerEvent.fire(player, "ido"); tick(0.6); ok("井戸から離れた所では、汲めない", #got == 0)
			r.CFrame = CF.new(-(W9.at[1] + 1) * 3.2, 2.9, W9.at[2] * 3.2); tick(0.6)
			Act.OnServerEvent.fire(player, "ido"); tick(0.6); ok("井戸から、思い出の品が上がる", W9.of[got[1]] ~= nil and player:GetAttribute("Ido") == got[1], got[1])
			Act.OnServerEvent.fire(player, "ido"); tick(0.6); ok("二度目は、次の日まで待つ", got[2] == "wait" and player:GetAttribute("Ido") == got[1] and not Wl.able(), got[2])
			local have, seq = {}, env.Random.new(3); for i = 1, 15 do local k = W9.pick(seq, have, i % 7); if not k or have[k] then ok("井戸の品が重なる", false, k) end; have[k or ""] = true end; ok("十五そろうと、玉鋼", W9.pick(seq, have, 3) == nil)
			ok("日の変わり目は、日本の零時", W9.day(15 * 3600 - 1) == 0 and W9.day(15 * 3600) == 1 and W9.left(15 * 3600 - 60) == 60)
			cn:Disconnect(); r.CFrame = was; tick(0.5)
		end
		do -- 女の子の、十五分に一度の贈り物
			local r, G9 = root(), env.require(shared.Girl); local was = r.CFrame; local n0, w0 = 0, 0
			local cn = RS:FindFirstChild("Net"):FindFirstChild("Fx").OnClientEvent:Connect(function(k, a, b) if k == "girl" then if a == "wait" then w0 = b else n0 += b end end end)
			r.CFrame = CF.new(-15 * 3.2, 2.9, 30 * 3.2); tick(0.6); Act.OnServerEvent.fire(player, "girl"); tick(0.6); ok("女の子から離れた所では、もらえない", n0 == 0 and w0 == 0)
			r.CFrame = CF.new(-(G9.beat[1][1] + 1) * 3.2, 2.9, G9.beat[1][2] * 3.2); tick(0.6)
			Act.OnServerEvent.fire(player, "girl"); tick(0.6); ok("女の子が、品物をくれる", n0 > 0, n0)
			local was0 = n0; Act.OnServerEvent.fire(player, "girl"); tick(0.6); ok("二度目は、十五分待つ", n0 == was0 and w0 > 800 and w0 <= 900, w0)
			for i = 1, 300 do local k, c = G9.pick(env.Random.new(i), i % 7); if not env.require(shared.Forge).items[k] or c < 1 then ok("女の子の品", false, k) end end
			for i, a in G9.beat do local b = G9.beat[i % #G9.beat + 1]; for t = 0, 1, 0.1 do local x, y = a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t; for _, s in env.require(shared.Village).solid do local c, q = math.cos(math.rad(s[3])), math.sin(math.rad(s[3])); local dx, dy = x - s[1], y - s[2]; if math.abs(dx * c + dy * q) < s[4] / 2 + 0.2 and math.abs(-dx * q + dy * c) < s[5] / 2 + 0.2 then ok("女の子の道に、物がある", false, `{i} {x} {y}`) end end end end
			cn:Disconnect(); r.CFrame = was; tick(4.5)
		end
	end
	heard = {}; Act.OnServerEvent.fire(player, "option", "s1", "こっちこっち"); tick(0.2); Act.OnServerEvent.fire(player, "option", "s2", string.rep("長", 17)); tick(0.2)
	ok("言葉を登録できる。長すぎる物は断る", Talk.slots()[1] == "こっちこっち" and Talk.slots()[2] == "#6"); tick(8)
	key("One"); tick(0.4); key("Two"); tick(1.6); key("Two"); tick(0.5); ok("数字キーで、すぐに出る", table.concat(heard, " ") == "11こっちこっち 11#6", table.concat(heard, " "))
	do -- 自動撮影：新しい撮り方が無い端末でも撮れ、しまう窓に全部渡る
		local Ph, cap, sent = env.require(clientDir.Photo), env.game:GetService("CaptureService"), 0
		local ad = player:GetAttribute("Admin")
		rawset(cap, "TakeScreenshotCaptureAsync", function() error("無い") end)
		rawset(cap, "CaptureScreenshot", function(_, f) f("rbxtemp://1") end)
		rawset(cap, "PromptSaveCapturesToGallery", function(_, l, f) sent = #l; f({ ["rbxtemp://1"] = true }) end)
		player:SetAttribute("Admin", false); Ph.turn(true); ok("自動撮影は、管理者だけ", not Ph.on)
		player:SetAttribute("Admin", true); Ph.turn(true); Ph.mark(0.1); tick(0.5); ok("見せ場を撮る", #Ph.list == 1)
		Ph.mark(0); tick(0.3); ok("続けては撮らない", #Ph.list == 1)
		Ph.save(); ok("アルバムへしまう", sent == 1 and #Ph.list == 0); Ph.turn(false); Act.OnServerEvent.fire(player, "option", "shot", "1"); tick(0.2); player:SetAttribute("Admin", true); ok("自動撮影の入り切りが残る", Ph.on); Act.OnServerEvent.fire(player, "option", "shot", "0"); tick(0.2); ok("自動撮影を切る", not Ph.on); player:SetAttribute("Admin", ad)
	end
	Act.OnServerEvent.fire(player, "option", "cam", "5"); tick(0.2); ok("視点の速さが変わる", Opt.turn() == 1.8); Act.OnServerEvent.fire(player, "option", "cam", "3")
	Opt.open(true); ok("設定が開く", Hud.choosing()); key("P"); ok("設定が閉じる", not Hud.choosing())
	block = 3; Act.OnServerEvent.fire(player, "gate", "make", "yakusoku"); tick(0.4); from2("gate", "join", 3); from2("gate", "ok", true); Act.OnServerEvent.fire(player, "gate", "go"); tick(8)
	ok("二人で出発し、失敗なら知らせて里に残る", #trips == 0 and not player:GetAttribute("Going") and not Hud.meet); tick(6)
	block = 0; Act.OnServerEvent.fire(player, "gate", "make", "yakusoku"); tick(0.4); from2("gate", "join", 4); from2("gate", "ok", true); Act.OnServerEvent.fire(player, "gate", "go"); tick(3); ok("二人いっしょに、同じ専用サーバーへ", #trips == 1 and trips[1].n == 2 and trips[1].new == true)
	ok("落ちた時のために、行き先を控える", memo_.u11 and memo_.u11.code == "code1" and memo_.u22 and memo_.ssid1 and memo_.ssid1.ch == "yakusoku")
	do -- 落ちて、入り直した
		trips = {}; for _, q in { player, p2 } do q:SetAttribute("Going", nil) end; tick(1)
		player:SetAttribute("Back", 1); key("Q"); ok("門で、続きへ戻るかを聞く", Hud.choosing()); key("One"); tick(3)
		ok("同じ専用サーバーへ戻る", #trips == 1 and trips[1].code == "code1" and not trips[1].new and memo_.u11.code == "code1")
		memo_.u11 = nil; player:SetAttribute("Going", nil); tick(1); key("Q"); key("One"); tick(3); ok("終わった狩りへは、戻さない", #trips == 1 and not player:GetAttribute("Back") and not player:GetAttribute("Going"))
	end
	trips = {}; for _, q in { player, p2 } do q:SetAttribute("Going", nil) end; tick(1)
	key("Q"); ok("もう一度選べる", Hud.choosing()); key("Three"); key("Four"); tick(3); ok("選んだ難しさが届く", trips[1] and trips[1].data.level == 3)
	ok("一人で、専用サーバーへ", #trips == 1 and trips[1].n == 1 and trips[1].new == true and trips[1].data.chapter == "yakusoku")
	Act.OnServerEvent.fire(player, "gate", "solo"); tick(3); ok("二重に出発しない", #trips == 1)
	game:GetService("TeleportService").TeleportInitFailed.fire(player, "Flooded", "x", 7, { ShouldReserveServer = true, data = trips[1].data }); tick(4); ok("途中で失敗しても、送り直す", #trips == 2)
	from2("gate", "make", "yakusoku"); table.remove(crowd, 2); Players.PlayerRemoving.fire(p2); tick(1); ok("抜けた人の部屋は消える", State:GetAttribute("Rooms") == "")
	ok(won and "帰ってきた後の話になる" or "初めての話になる", table.find(said, won and "燈「……おかえり」" or "燈「起きていたのね、名無し」") ~= nil)
	local G = env.require(shared.Glyph).m.map; local miss = {}
	for ch in string.gmatch((string.gsub(fs.readFile("src/client/Village.luau") .. fs.readFile("src/client/Gear.luau") .. fs.readFile("src/shared/Forge.luau") .. fs.readFile("src/client/Meet.luau") .. fs.readFile("src/client/Option.luau") .. fs.readFile("src/client/Trade.luau") .. fs.readFile("src/server/Trade.luau") .. fs.readFile("src/server/Village.luau"), "%-%-[^\n]*", "")), utf8.charpattern) do if utf8.codepoint(ch) > 0x2000 and ch ~= "　" and not G[ch] then miss[ch] = true end end
	ok("字がすべて焼いてある", next(miss) == nil, next(miss) or "")
	do -- 寄り引き：寄り切ると一人称、引くと戻る
		local Z = env.require(clientDir.Zoom); local cam = env.workspace.CurrentCamera
		local function gap() return (cam.CFrame.Position - root().Position - V.new(0, 2.1, 0)).Magnitude end
		tick(1); local a = gap(); for _ = 1, 8 do env.require(clientDir.Hud).zoom(-0.14) end; tick(1.5); local b = gap(); ok("寄り切ると一人称", Z.first and b < 0.2)
		for _ = 1, 3 do Z.add(0.14) end; tick(1.5); local c = gap(); for _ = 1, 20 do Z.add(0.14) end; tick(1.5); print("距離", a, b, c, gap()); ok("引くと戻る", not Z.first and c > 3 and gap() >= c); Z.want = 1
	end
	do -- 鍛冶：素材を得て打ち、鍛え、差し替え、書き残す
		local Save, G = env.require(serverDir.Save), env.require(clientDir.Gear)
		local function pos(x, y) root().CFrame = CF.new(-x * 3.2, 2.9, y * 3.2); tick(0.3) end
		Act.OnServerEvent.fire(player, "forge", "sword", "tsujikaze"); tick(1); ok("素材が無ければ打てない", player:GetAttribute("Blade") == "mumei")
		Save.give(player, { ke = 9, kama = 3, tama = 20, byo = 5 }); pos(0, 20); Act.OnServerEvent.fire(player, "forge", "sword", "tsujikaze"); tick(1); ok("離れた所からは打てない", player:GetAttribute("Blade") == "mumei")
		pos(V_.npc.rokurota[1] + 1.2, V_.npc.rokurota[2] + 1); G.open("forge"); tick(0.5); local b4 = tonumber(string.match(player:GetAttribute("Mat"), '"tama":(%d+)')); Act:FireServer("forge", "sword", "tsujikaze"); tick(4); G.key(); tick(0.2)
		ok("刀を打つと腰に差す", player:GetAttribute("Blade") == "tsujikaze" and tonumber(string.match(player:GetAttribute("Mat"), '"tama":(%d+)')) == b4 - 6, player:GetAttribute("Mat"))
		Act:FireServer("forge", "sword", "tsujikaze"); tick(4); G.key(); ok("鍛えると段が上がる", player:GetAttribute("BladeLv") == 1)
		Act:FireServer("forge", "charm", "byowa"); tick(4); G.key(); ok("守りを作ると身に付く", player:GetAttribute("Charm") == "byowa")
		Act:FireServer("equip", "blade", "yakusoku"); tick(0.5); ok("持っていない刀は差せない", player:GetAttribute("Blade") == "tsujikaze")
		Act:FireServer("equip", "blade", "mumei"); tick(0.5); ok("差し替えられる", player:GetAttribute("Blade") == "mumei"); G.open(nil)
		tick(1); Save.flush(player); tick(1); local d = vault.u11; ok("書き残される", d and d.gear.tsujikaze == 1 and d.mat.byo == 0 and d.charm.byowa and d.use.blade == "mumei", d and serde.encode("json", d))
		for _, k in env.require(shared.Forge).swordOrder do player:SetAttribute("Blade", k); tick(0.2) end
	end
	do -- 管理者：全部使えて、記録には混ざらない
		local Save = env.require(serverDir.Save)
		game.CreatorId, game.CreatorType = 77, env.Enum.CreatorType.User
		local q = new("Player"); rawset(q, "UserId", 77); rawset(q, "DisplayName", "boss"); q.Parent = Players
		Save.load(q); tick(1)
		ok("管理者は刀と素材が全部ある", string.find(q:GetAttribute("Gear"), "yakusoku") ~= nil and string.find(q:GetAttribute("Mat"), '"tama":999') ~= nil and string.find(q:GetAttribute("Charms"), "byowa") ~= nil and string.find(q:GetAttribute("Seen"), "oni") ~= nil)
		ok("管理者にも登場の映像は流れる", not Save.seen(q, "oni"))
		do -- 交換所：条件がそろうまで替えられず、替えると品が減って装いが残る
			local r = new("Player"); r.Name, r.UserId, r.Parent = "兄弟", 87, Players
			vault.u87 = { mat = { kinba = 42, karakusa = 60, hatsuhi = 19 }, gear = { yakusoku = 5, hyoka = 4 } }
			Save.load(r); tick(1)
			local now = M_.GetServerTimeNow; M_.GetServerTimeNow = function() return 1798400000 end
			Save.equip(r, "raid", "shogatsu"); local a = Save.own(r, "shogatsu")
			vault.u88 = { mat = { kinba = 42, karakusa = 60, hatsuhi = 20 }, gear = { yakusoku = 5, hyoka = 5 } }
			local s = new("Player"); s.Name, s.UserId, s.Parent = "姉妹", 88, Players
			Save.load(s); tick(1); Save.equip(s, "raid", "kyubi"); local b = Save.own(s, "kyubi")
			Save.equip(s, "raid", "shogatsu"); Save.equip(s, "raid", "shogatsu"); tick(1)
			ok("条件が足りないと、替えられない", not a and not b)
			do -- 裏衣：第六章を終えた人だけ。前に終えていた人にも、刀ごと渡る
				local St = env.require(shared.Stage)
				ok("第六章の前は、裏衣も白障も無い", not Save.own(s, "uragoromo") and not string.find(s:GetAttribute("Gear"), "shirasawari"))
				Save.win(s, St.ids[6]); tick(0.2); Save.equip(s, "skin", "uragoromo"); Save.equip(s, "blade", "shirasawari"); tick(0.5)
				ok("第六章を終えると、裏衣と白障がもらえる", s:GetAttribute("Skin") == "uragoromo" and s:GetAttribute("Blade") == "shirasawari", s:GetAttribute("Blade"))
			end
			ok("そろえば替えられ、品は一度だけ減る", Save.own(s, "shogatsu") and Save.has(s, "kinba") == 2 and Save.has(s, "hatsuhi") == 0, Save.has(s, "kinba"))
			Save.equip(s, "blade", "hatsuhi"); Save.equip(s, "skin", "shogatsu"); tick(1); ok("装いと刀を身に着けられる", s:GetAttribute("Skin") == "shogatsu" and s:GetAttribute("Blade") == "hatsuhi", s:GetAttribute("Blade"))
			ok("替えた事が書き残る", vault.u88.code and vault.u88.code.raid_shogatsu == true)
			M_.GetServerTimeNow = now; r.Parent, s.Parent = nil, nil; Save.leave(r); Save.leave(s)
		end
		Save.forge(q, "sword", "yakusoku"); Save.equip(q, "blade", "yakusoku"); tick(1); Save.flush(q); tick(1)
		local d = vault.u77; ok("鍛えた段だけが残る", d and d.gear.yakusoku == 1 and not d.gear.uemura and next(d.mat) == nil and next(d.seen) == nil, d and serde.encode("json", d))
		Save.equip(q, "skin", "kaihatsu"); tick(1); ok("開発者は、開発者の姿とパソコンになる", q:GetAttribute("Skin") == "kaihatsu" and q:GetAttribute("Blade") == "pc", tostring(q:GetAttribute("Skin")) .. "/" .. tostring(q:GetAttribute("Blade")))
		ok("ほかの人は解放されない", not Save.admin(player)); q.Parent = nil; Save.leave(q)
	end
	do -- 無双の妖怪は、足で歩く。地に付いた足が滑らないか（歩く・走る・止まる・向きを変える・斬る）
		local Sp, St_ = env.require(clientDir.Spirit), env.require(clientDir.Styles)
		for _, id in { "yakusoku", "mumei", "uemura" } do
			local V, CF = rb.Vector3, rb.CFrame
			local x, z, yaw, v, dt = 0, 0, 0, 0, 1 / 60
			local bad, all, worst, was, far, jump = 0, 0, 0, {}, 0, 0
			local slip = {}
			for f = 0, 60 * 14 do
				local t = f * dt
				v = t < 1.2 and 0 or t < 4 and 2 or t < 6.5 and 6 or t < 8 and 0 or t < 10 and 4.3 or 0
				yaw += (t > 3 and t < 5 or t > 8.5 and t < 9.5) and dt * 1.2 or 0
				x -= math.sin(yaw) * v * dt; z -= math.cos(yaw) * v * dt
				Sp.update("walk", true, id, St_[id], CF.new(x * 3.2, 0, z * 3.2) * CF.Angles(0, yaw, 0), dt, false, V.new(0, 3, 0))
				if t > 10.5 and f % 40 == 0 and t < 13 then Sp.strike("walk", f // 40 % 3 + 1, f // 40 % 3 == 2, id == "mumei" and "slash1" or nil, 1.5) end
				for i, q in Sp.list("walk") do
					far = math.max(far, t > 2 and math.sqrt((q.pos.X / 3.2 - x) ^ 2 + (q.pos.Z / 3.2 - z) ^ 2) or 0)
					local L, R_ = q.p:at("FootL").Position, q.p:at("FootR").Position
					local n = L.Y < R_.Y and "L" or "R"
					local p_ = n == "L" and L or R_
					local w = was[i]
					if w and t > 1.4 then if w[1] == n and not q.back and w[3] == q.p.name and q.p.fadeT >= q.p.fade then
						local s_ = math.sqrt((p_.X - w[2].X) ^ 2 + (p_.Z - w[2].Z) ^ 2) / 3.2 / dt
						local body = math.sqrt((q.pos.X - w[4].X) ^ 2 + (q.pos.Z - w[4].Z) ^ 2) / 3.2 / dt
						if body > 0.3 then all += 1; table.insert(slip, s_ / body) end
					end end
					was[i] = { n, p_, q.p.name, q.pos }
				end
			end
			table.sort(slip)
			Sp.drop("walk")
			ok("妖怪が足で歩く " .. id, slip[math.floor(#slip * 0.5)] < 0.35, string.format("支える足の滑り/体の速さ 中央 %.2f 九割 %.2f コマ %d 離れた最大 %.1fm", slip[math.floor(#slip * 0.5)], slip[math.floor(#slip * 0.9)], #slip, far))
		end
	end
	if process.env.ONLY == nil then -- 試し斬り：六振りとも、通しで最後まで進み、藁人形が割れ、閉じると鍛冶場へ戻る
		local Tr, G, Forge = env.require(clientDir.Trial), env.require(clientDir.Gear), env.require(shared.Forge)
		player:SetAttribute("Gear", '{"mumei":0}'); player:SetAttribute("Loaded", true)
		G.open("forge")
		for i, id in Forge.swordOrder do
			G.pick(i); G.try()
			local saw, cut, t0, near_ = {}, false, T, 1e9
			while T - t0 < 60 do
				tick(0.1)
				local c = Tr.now()
				if c.step then saw[c.step.k] = true end
				if c.dummy.cut then cut = true end
				near_ = math.min(near_, ((c.r.Position - c.base.Position) * rb.Vector3.new(1, 0, 1)).Magnitude / 3.2)
				if not c.all then break end
			end
			ok("試し斬り " .. id, saw.slash and saw.heavy and saw.wake and saw.ougi and cut and Tr.on and not Hud.gui.Enabled, string.format("%.1f秒 近さ%.2fm", T - t0, near_))
			key("C")
			ok("鍛冶場へ戻る", not Tr.on and Hud.gui.Enabled and Hud.choosing())
		end
		G.try(); key("D"); ok("次の刀へ", Tr.now().id == "mumei"); key("Three"); ok("溜め斬りだけ", Tr.now().tab == "heavy"); tick(1); key("C"); G.open(nil)
	end
	if process.env.ONLY == nil then -- 図鑑：未登録は伏せ、登録後は読めて、映像を見て戻る
		local Movie, Book = env.require(clientDir.Movie), env.require(clientDir.Book)
		do -- 行き先の矢印：絵の上（部品の -X）が、並ぶ先を向く
			root().CFrame = CF.new(0, root().Position.Y, 20 * 3.2); tick(0.5) -- 門の前だと、行き先に着いている
			env.require(clientDir.Way).ask(); tick(2)
			local q = {}
			for _, o in workspace:GetChildren() do if o.Name == "Way" then table.insert(q, o) end end
			local v = (q[3].Position - q[1].Position).Unit
			ok("矢印が、並ぶ先を向く", won or #q == 3 and -q[2].CFrame.RightVector:Dot(v) > 0.9, string.format("%.2f", -q[2].CFrame.RightVector:Dot(v)))
		end
		local Tome = env.require(clientDir.Tome)
		key("B"); ok("書き物が開く", Hud.choosing()); player:SetAttribute("Seen", "gaki,oni"); tick(0.2)
		key("Two"); ok("図鑑へ移る", Book.on()); key("Two"); key("B"); ok("図鑑から、書き物へ戻る", not Book.on() and Hud.choosing())
		key("Three"); key("Four"); key("One"); key("B"); ok("書き物が閉じる", not Hud.choosing())
		RS:FindFirstChild("Net"):FindFirstChild("Act"):FireServer("read", "deed"); tick(0.3); ok("読んだ紙が残る", string.find(player:GetAttribute("Read") or "", "deed") ~= nil, player:GetAttribute("Read"))
		local Y, good = env.require(shared.Yokai), true
		for _, k in Y.order do local back = false; Movie.play(k, Book.stage(), function() back = true end); tick(3); good = good and Movie.on; tick(7); good = good and back and not Movie.on end
		ok("五体の映像が最後まで流れる", good)
		local sk; Movie.play("gaki", Book.stage(), function(s) sk = s end); tick(1); key("Space"); ok("飛ばせる", sk == true and not Movie.on and Hud.gui.Enabled)
	end
	do -- 章が進むと、行き先と里の人の話が変わる
		local St, Sv = env.require(shared.Stage), env.require(serverDir.Save)
		player:SetAttribute("Going", nil); player:SetAttribute("Admin", false)
		Hud.menu(nil); tick(1)
		root().CFrame = CF.new(0, root().Position.Y, -6 * 3.2)
		local was = {}
		for n = 0, 5 do
			if n > 0 then Sv.win(player, St.ids[n]); for _, o in { "mamedanuki", "nekomata" } do for _ = 1, 4 do Sv.tomo(player, "ato", o) end; Sv.tomo(player, "join", o) end; tick(0.3) end -- 仲間になる場面は TOMO=1 で確かめる
			ok("記録 " .. n, St.done(player:GetAttribute("Cleared")) >= n, player:GetAttribute("Cleared"))
			go(0, -6, 1); go(V_.npc.hatsu[1], V_.npc.hatsu[2], 1.7); tick(0.2)
			local k = #said; key("Q"); tick(1); local w = said[k + 1] or ""
			ok("ハツの話 " .. n, w ~= "" and (not was[w] or won and n == 1), w); was[w] = true
			for _ = 1, 8 do key("Q") end
			go(0, -6, 1); go(0, -20.5, 0.6); tick(0.2); k = #menus; key("Q")
			local D = env.require(clientDir.Depart)
			ok("行き先 " .. n, Hud.depart == true and D.chapter == math.min(n + 1, St.last), D.chapter)
			key("Two"); ok("難しさを選ぶ " .. n, D.level == 2); key("One")
			D.close(); tick(0.4)
		end
		go(0, -6, 1); go(-5, -4.8, 0.3); go(V_.npc.rokurota[1] + 1.4, V_.npc.rokurota[2] + 0.6, 0.6); tick(0.3)
		local k = #said; key("Q"); key("Two"); tick(0.5)
		ok("角を渡す", said[k + 1] ~= nil and string.find(said[k + 1], "角を手に取る") ~= nil, said[k + 1])
		for _ = 1, 40 do key("Q"); if string.find((menus[#menus][1] or {})[1] or "", "小夜") then break end end
		key("One"); tick(0.5); for _ = 1, 12 do key("Q") end
		ok("告げた事が残る", string.find(player:GetAttribute("Cleared"), "sayo_told") ~= nil, player:GetAttribute("Cleared"))
	end
	if process.args[7] then Hud.paper("おとうが\nまよわないように", "子どもの字だ。\n低い所で書いたのか、紙の下だけが汚れている。\n道の印も、この子が付けたのだろう。\n背は、大人の腰ほど。") end
	print("エラー", errors, "だめ", bad); process.exit((errors + bad > 0) and 1 or 0)
end
local HUMAN = process.env.HUMAN ~= nil -- 合図を見てから、人の速さ（0.2〜0.45秒）で「見切」を押す
local react = { seen = 0, won = 0, shown = false, movies = {} }
do
	local H, Mv = env.require(clientDir.Hud), nil
	local c0 = H.cue
	H.cue = function(k, u) c0(k, u); if HUMAN then if k == "parry" and not react.shown then react.seen += 1; if State:GetAttribute("Phase") == "fight" then local n = log.parry; react.boss = (react.boss or 0) + 1; task_.delay(1.6, function() if log.parry > n then react.bossWon = (react.bossWon or 0) + 1 else print("鬼の合図を逃した", State:GetAttribute("Plan")) end end) end; react.cueAt = T; local was = T; task_.delay(0.2 + math.random() * 0.25, function() react.pressAt = T; H.press.parry(true) end) end; react.shown = k == "parry" end end
	RS.Net.Fx.OnClientEvent:Connect(function(k, a, b, c) if HUMAN and k == "hurt" and (c == "arc" or c == "body" or c == "club") then print("打たれた", c, string.format("合図から%.2f 押してから%.2f", T - (react.cueAt or 0), T - (react.pressAt or 0))) end; if k == "movie" then table.insert(react.movies, a); if #react.movies % 2 == 0 then task_.delay(1.5, function() env.require(clientDir.Movie).skip() end) end end end)
end
while T < start + LIMIT do
	T += 1 / 60; frame += 1
	table.sort(queue, function(a, b) return a[1] < b[1] end)
	while queue[1] and queue[1][1] <= T do local q = table.remove(queue, 1); run(q[2], table.unpack(q[3], 1, q[3].n)) end
	local ph = State:GetAttribute("Phase")
	local ch = player.Character
	local r, h = ch and ch:FindFirstChild("HumanoidRootPart"), ch and ch:FindFirstChildOfClass("Humanoid")
	if r and State:GetAttribute("Plan") then
		if ph ~= seen[#seen] then table.insert(seen, ph); if ph == "fight" and not fight then fight = T end; if (ph == "win" or ph == "lose") and not finish then finish = T end end
		-- ボット
		local plan = serde.decode("json", State:GetAttribute("Plan"))
		local x, z, _, e = Rules.pose(plan, T, env.require(shared.Motion.oni[plan.clip]), C.M)
		local v = V.new(x - r.Position.X, 0, z - r.Position.Z); local d = v.Magnitude / C.M - (C.boss.body - 1.15)
		local dir_ = V.zero
		if ph == "path" then
			local Path, step, x, y = env.require(shared.Stage).path, State:GetAttribute("Step"), -r.Position.X / C.M, r.Position.Z / C.M
			if step ~= lastStep then lastStep = step; table.insert(stepLog, step .. string.format("%.0f", T - start)); if process.env.MAKASE and step == "boss" then LIMIT = 0 end end
			if CH then log.path = 0; if Rules.edge(Path, x, y) >= 0.6 then errors += 1; print("道の外", step, x, y); process.exit(1) end else assert(Rules.edge(Path, x, y) < 0.6, "道の外 " .. x .. " " .. y) end
			if process.args[4] == "skip" and not skipped and T > start + 18 then skipped = true; RS:FindFirstChild("Net"):FindFirstChild("Act"):FireServer("look", "skip") end
			local m, md, plan_ = nil, 1e9, nil
			for _, o in State:GetChildren() do if o.Name == "Mob" and not o:GetAttribute("Dead") then
				local q = serde.decode("json", o:GetAttribute("Plan")); local mx, mz, _, me_ = Rules.pose(q, T, env.require(shared.Motion[C.mobs[o:GetAttribute("Kind")].like or o:GetAttribute("Kind")][q.clip]), C.M)
				if Rules.edge(Path, -mx / C.M, mz / C.M) > 1.5 and not q.wall and not o:GetAttribute("Air") then log.out = log.out or {}; log.out[o:GetAttribute("Kind") .. ":" .. q.clip] = math.floor(Rules.edge(Path, -mx / C.M, mz / C.M) * 10) / 10 end; if not CH then assert(Rules.edge(Path, -mx / C.M, mz / C.M) < 1.5, "敵が道の外 " .. o:GetAttribute("Kind")) end
				local w = V.new(mx - r.Position.X, 0, mz - r.Position.Z); if w.Magnitude < md then m, md, plan_ = o, w.Magnitude, q; v = w; e = me_ end
			end end
			if m and log.memo and not log.memoAt then log.memoAt = T - log.memo; print(log.memoAt > 9.5 and log.memoAt < 40 and "○" or "だめ", "手紙を閉じてから敵が出る", string.format("開いてから %.1f 秒（閉じたのは約9秒）", log.memoAt)) end
			if CH == "wasurehama" and m and m:GetAttribute("Kind") == "umibozu" then -- 光が外れている間は、傷が付かない
				local h, l = m:GetAttribute("HP"), m:GetAttribute("Lit") == 1
				local u = log.umi or { hp = h, on = 0, all = 0, cut = 0, dark = 0 }; log.umi = u
				u.all += 1; if l then u.on += 1 end
				if h < u.hp then u.cut += 1; if not l and not u.last and not string.find(m:GetAttribute("Plan"), '"kneel"') then u.dark += 1; errors += 1; print("だめ 光の外で傷", u.hp, h) end end
				u.hp, u.last = h, l
			end
			local goal
			if CH and not bot then bot = require("./bot")({ Dash = env.require(clientDir.Dash), Story = env.require(shared.Story), Yu = env.require(shared.Yu), Umi = env.require(shared.Umi), Kosha = env.require(shared.Kosha), Dan13 = env.require(shared.Dan13), Kyoku = env.require(shared.Kyoku), Act = function(w) RS.Net.Act:FireServer("look", w) end, server = function() return workspace:GetServerTimeNow() end, debug = process.env.DBG, Stage = env.require(shared.Stage), Rules = Rules, C = C, State = State, player = player, Hud = env.require(clientDir.Hud), Note = env.require(clientDir.Note), key = key, now = function() return T end, name = function(a) RS:FindFirstChild("Net"):FindFirstChild("Act"):FireServer("name", a) end }) end
			if CH and process.env.FROM and (step == "start" or step == "field") and T > start + 16.5 and not log.from then -- 途中の段から
				log.from = true
				local CH = tonumber(process.env.CH)
				local Ch = env.require(serverDir.Chapter); local W, F = Ch.waves, process.env.FROM
				local all = CH == 2 and "form,diary,diary2,brush" or "form,anvil,drawing"
				if CH == 2 and (F == "name" or F == "last" or F == "crows" or F == "seat") then State:SetAttribute("Pond", true); State:SetAttribute("PondAt", T - 60); State:SetAttribute("Bell", 2); State:SetAttribute("BellAt", T - 60) end
				if CH == 2 and (F == "name" or F == "last") then all ..= ",bell,voice" end
				if CH == 3 and (F == "bells" or F == "name" or F == "last") then State:SetAttribute("Crank", 2); State:SetAttribute("WaterAt", T - 60); State:SetAttribute("Water", "low") elseif CH == 3 and F ~= "loft" then State:SetAttribute("Crank", 2); State:SetAttribute("WaterAt", T - 60); State:SetAttribute("Water", "mid") end
				if CH == 3 and (F == "name" or F == "last") then all ..= ",song" end
				if CH == 4 then
					all = F == "field" and "" or "soba,haha,kinu"
					if F ~= "field" and F ~= "web" and F ~= "house" and F ~= "kura" and F ~= "stair" then all ..= ",hi2" end
					if F == "wish" or F == "name" or F == "last" then all ..= ",cloth,hi1,hi3,crane"; State:SetAttribute("Crane", 1); State:SetAttribute("CraneAt", T - 60) end
					if F == "name" or F == "last" then State:SetAttribute("Lamp", true) end
				end
				if CH == 5 then
					all = "fall"; if F ~= "street" and F ~= "lamp" then all ..= ",rope"; State:SetAttribute("Light", 2); State:SetAttribute("LightAt", T - 60) end
					if F == "mirror" or F == "snow" or F == "name" or F == "last" then all ..= ",sham,kage,tea"; State:SetAttribute("Tea", 2) end
					if F == "snow" or F == "name" or F == "last" then all ..= ",yuki"; State:SetAttribute("Snow", true); State:SetAttribute("SnowAt", T - 60) end
				end
				if CH == 6 then
					all = "ro,dango"; State:SetAttribute("Ura", true); State:SetAttribute("UraAt", T - 60)
					if F ~= "door" and F ~= "zen" then all ..= ",wan" end
					if F ~= "door" and F ~= "zen" and F ~= "zenOut" and F ~= "rooms" then all ..= ",same" end
					if F == "hole" or F == "name" or F == "last" then all ..= ",ana"; State:SetAttribute("Hole", true) end
					if F == "last" then all ..= ",dochou" end
				end
				if CH == 7 then all = "namie"; if F ~= "mura" and F ~= "shio" then all ..= ",kui"; State:SetAttribute("Water", "low") end; if F == "name" or F == "last" then all ..= ",hi" end end
				if CH == "yukemuri" then State:SetAttribute("Nise", 1); State:SetAttribute("Wave", 0); all = "okami,yado"; if F ~= "rouka" then all ..= ",rouka" end; if F ~= "rouka" and F ~= "yudono" then all ..= ",kagami" end; if F == "futari" then all ..= ",wake" elseif F == "name" or F == "last" then all ..= ",wake,you" end end
				if CH == 21 then State:SetAttribute("Wave", 0); all = F == "seki" and "geta" or "geta,seki"; if F == "kage" or F == "hoso" or F == "last" or F == "ie" or F == "hokora" or F == "edo" then all ..= ",utsu" end; if F ~= "hoso" and F ~= "kage" and string.find(all, "utsu") then all ..= ",kane" end end
				if CH == "yo3" then State:SetAttribute("Wave", 0); all = F == "start" and "" or "fu"; if F ~= "start" and F ~= "hikae" then all ..= ",hyo" end; if F == "last" or F == "kami" or F == "kaeri" then all ..= ",kagi" end end
				if CH == "yo2" or CH == 23 then State:SetAttribute("Wave", 0); all = F == "start" and "" or "dan"; if F ~= "start" and F ~= "rouka" and F ~= "kagami" then all ..= ",kaga" end end
				State:SetAttribute("Clues", all); Ch.set(F); local px_, py_ = Ch.spot(); r.CFrame = CF.new(-px_ * C.M, env.require(shared.Stage).h(py_) * C.M + 3, py_ * C.M); x, y, step = px_, py_, F; _ = W
			end
			local high = CH and m and m:GetAttribute("Air") and bot.high(x, y)
			if CH == "tou" and process.env.AUTO then goal = nil
			elseif high then goal = high; local at_ = plan_.attack and C.mobs[m:GetAttribute("Kind")].attacks[plan_.attack]; if at_ and not planned[plan_.id] and e > at_.hits[1].from - 0.35 then planned[plan_.id] = true; if math.random() < skill then key("Space") end end; if T > (log.highAt or 0) then log.highAt = T + 5 end
			elseif CH == "yukemuri" and step == "purge" and env.require(clientDir.Hud).choosing() then if T > nextAct then key("Two"); nextAct = T + 0.6 end
			elseif (CH == "yo2" or CH == "yo3") and step == "kotae" then goal = bot.go(x, y)
			elseif CH == "yo3" and step == "boss" and m and bot.kagi(x, y) then goal = bot.kagi(x, y)
				local bx, by = -(v.X + r.Position.X) / C.M, (v.Z + r.Position.Z) / C.M; local gx, gy = goal[1] - x, goal[2] - y; local l = math.sqrt(gx * gx + gy * gy) -- 体の向こうの鍵へは、回り込む
				if l > 0.3 then
					local ux, uy = gx / l, gy / l; local s_, o_ = (bx - x) * ux + (by - y) * uy, (bx - x) * uy - (by - y) * ux
					if s_ > -0.3 and s_ < l + 0.5 and math.abs(o_) < 2.6 then
						if T > (log.mawT or 0) then log.maw = o_ >= 0 and -1 or 1 end; log.mawT = T + 1 -- 回る向きは、しばらく変えない
						local cx, cy = x - bx, y - by; local cl = math.max(0.1, math.sqrt(cx * cx + cy * cy)); cx, cy = cx / cl, cy / cl; local out = (3.2 - cl) * 0.9
						goal = { x + 2 * (-cy * log.maw + cx * out), y + 2 * (cx * log.maw + cy * out) }
					end
				end
			elseif CH and step == "purge" then if m then goal = { -(v.X + r.Position.X) / C.M, (v.Z + r.Position.Z) / C.M }; if md / C.M < 4.5 and T > nextAct then click(1); nextAct = T + 0.6 end end
			elseif m and process.env.RIDE then -- 登る試し：下で決める
			elseif m then
				d = md / C.M
				if process.env.PLAN and plan_.id ~= log.planId then log.planId = plan_.id; print("手順", math.floor(T), plan_.clip, m:GetAttribute("HP"), string.format("%.1fm", d), m:GetAttribute("Gone") or "") end
				if CH == "yukemuri" and step == "boss" then bot.call(plan_, e) elseif CH == "yo1" and step == "boss" then bot.hai() end
				local lim = m:GetAttribute("Kind") == "shishi" and env.require(clientDir.Mobs).list[m] -- 見上げる相手：脚か、下りてきた顔へ
				if lim and lim.top then
					local q, w = env.require(clientDir.Mobs).lion.reach(lim, r.Position)
					v = V.new(q.X - r.Position.X, 0, q.Z - r.Position.Z); d = v.Magnitude / C.M - w + 1.2
					local fell = m:GetAttribute("Felled") == true
					if fell ~= log.fell then log.fell = fell; log.falls = (log.falls or 0) + (fell and 1 or 0); print(string.format("%.0f秒 %s 残り%d%% 崩れ%d 体力%d", T - start, fell and "崩れた" or "起きた", 100 * m:GetAttribute("HP") / m:GetAttribute("Max"), m:GetAttribute("Post") or 0, player:GetAttribute("HP"))) end
					local k_ = plan_.attack or plan_.clip; if plan_.id ~= log.pid then log.pid = plan_.id; log.used = log.used or {}; log.used[k_] = (log.used[k_] or 0) + 1 end
				end
				local a = plan_.attack and C.mobs[m:GetAttribute("Kind")].attacks[plan_.attack]
				if a and not planned[plan_.id] and e > a.hits[1].from - 0.14 and d < 3 + C.mobs[m:GetAttribute("Kind")].body then planned[plan_.id] = true; if math.random() < skill then key(a.hits[1].parry and "F" or "Space"); nextAct = T + 0.4 end end
				if step == "yoke" and a and e > a.hits[1].from - 0.3 and T > nextAct then key("Space"); nextAct = T + 0.6 end
				if step == "tame" and T > nextAct and T > holding and d < 3.5 then hold(1.2); nextAct = T + 1.6 end
				if CH and a and a.hits[1].kind == "spot" and not planned[plan_.id] and e > a.hits[1].from - 0.35 then planned[plan_.id] = true; if math.random() < skill then key("Space"); nextAct = T + 0.5 end end
				if (player:GetAttribute("Jinki") or 0) >= 100 then if math.random() < 0.05 then key("E"); nextAct = T + 0.1 end end
				if player:GetAttribute("HP") < 40 and player:GetAttribute("Drinks") > 0 and math.random() < 0.02 then key("R"); nextAct = T + 1.5 end
				local kb = lim and { size = 1, body = 1.2 } or C.mobs[m:GetAttribute("Kind")]; if d > (kb.size and kb.body + 1.0 or CH and kb.big and 2.5 or 1.9) then if CH then goal = { -(v.X + r.Position.X) / C.M, (v.Z + r.Position.Z) / C.M } else dir_ = v.Unit end end
				if d < (kb.size and kb.body + 1.8 or 3.2) and not (CH == "jo" and (step == "yoke" or step == "mikiri")) and T > nextAct and T > holding then if math.random() < 0.1 then hold(math.random() * 1.7) else click(math.random() < 0.06 and 2 or 1) end; nextAct = T + 0.12 end
			elseif process.env.MAKASE and State:GetAttribute("Wave") ~= nil and env.require(shared.Tasuke).next(step, function(k) return State:GetAttribute(k) end, y) then -- 綴に頼むだけで進める：謎の間は、立ったまま
				local H = env.require(clientDir.Hud); if H.reading() and T > nextAct then key("Q"); nextAct = T + 1 elseif H.choosing() and T > nextAct then key("Four"); nextAct = T + 1 end
				if State:GetAttribute("Tasuke") == 3 and T > nextAct then key("T"); nextAct = T + 1.5; log.tano = log.tano or {}; table.insert(log.tano, step) end
			elseif CH == "tou" then goal = { 0, env.require(shared.Tou).cy(math.max(1, State:GetAttribute("Floor") or 1)) }
			elseif CH then goal = bot.go(x, y)
			elseif step == "start" then goal = { 0, -130 }
			elseif step == "trace" then
				for i, q in env.require(shared.Trace).list do if not string.find(State:GetAttribute("Traces"), tostring(i)) then goal = { q.x, q.y }; if (x - q.x) ^ 2 + (y - q.y) ^ 2 < 1.5 and T > nextAct then key("Q"); nextAct = T + 0.5 end; break end end
				if not goal then goal = { 0, -126 } end
			elseif step == "fork" then
				local low = State:GetAttribute("Low"); if fork ~= (State:GetAttribute("Fork") or 0) .. "" .. low then fork = State:GetAttribute("Fork") .. "" .. low; pickN = (process.args[4] == "wrong" and wrongs < 2 or math.random() < 0.25) and low % 3 + 1 or low; if pickN ~= low then wrongs += 1 end end
				goal = Path.forks[pickN]; if y < -112 then goal = { 0, -108 } elseif math.abs(x) < 1 and y < -105 then goal = { 0, -103.5 } end
			elseif step == "yard" and not (log.memo and T > log.memo + 9) then -- 書き付けを開いたまま九秒。閉じるまで敵が出ない事
				local H = env.require(clientDir.Hud)
				if not log.memo then goal = { -8.6, -61 }; if (x + 8.6) ^ 2 + (y + 61) ^ 2 < 2.5 and T > nextAct then key("Q"); nextAct = T + 1; if H.reading() then log.memo = T end end
				elseif T > log.memo + 8.8 then if H.reading() then key("Q") end end
			elseif step == "yard" or step == "rain" then goal = { 0, -62 }
			else -- 木こりの家 → 斧 → 風の空き地 → 名寄せ → 広場
				local Room, Act = env.require(shared.Room), RS:FindFirstChild("Net"):FindFirstChild("Act")
				local function to(gx, gy, what) goal = { gx, gy }; if (x - gx) ^ 2 + (y - gy) ^ 2 < 1.6 and T > nextAct then nextAct = T + 1; if what == "Q" then key("Q") elseif what then Act:FireServer("look", what) end end end
				if step == "hut" then
					local b = State:GetAttribute("Bowl")
					if x > -13 and math.abs(y + 62) > 1 then goal = { math.max(x, -6), -62 } elseif x > -29 then goal = { -30, -62 }
					elseif b == 0 then local gx, gy = Room.at(-1.2, -0.9); to(gx, gy, "bowl")
					elseif b == 1 then -- 一度は間違えてみる
						local i = log.seat and 1 or 5; local q = env.require(shared.House).seat[i]; local gx, gy = Room.at(i == 1 and 1.7 or 2.6, i == 1 and 2.4 or q[2])
						if i == 1 and x > -34.5 then gx, gy = Room.at(1.9, 0.6) end
						local near5 = i == 5 and (x - gx) ^ 2 + (y - gy) ^ 2 < 1.6 and T > nextAct
						to(gx, gy, "seat" .. i)
						if near5 then log.seat = true end
						if i == 1 and x > -34.5 and (x - gx) ^ 2 + (y - gy) ^ 2 < 1 then goal = { -36.4, y } end
					else local gx, gy = Room.at(1.05, 2.4); to(gx, gy, "deed") end
				elseif step == "out" then local ix, iy = -(-34 - x), 0; goal = x < -30.5 and math.abs(y + 62) > 0.8 and { x < -33.4 and x + 1 or -31.5, x < -32.4 and y or -62 } or { 0, -62 }
				elseif step == "axe" then local i = log.axe and 2 or 1; local q = Room.axes[i]; if (x - q[1]) ^ 2 + (y - q[2]) ^ 2 < 3 and i == 1 and T > nextAct then Act:FireServer("look", "axe1"); log.axe = true; nextAct = T + 1 else to(q[1] - 1, q[2], "axe" .. i) end
				elseif step == "wind" then goal = y < -53 and { 5, -52.8 } or { 12, -40 }
				elseif step == "name" then goal = { 12, -41 }
					local N = env.require(clientDir.Note)
					if T > nextAct then nextAct = T + 1.2
						if not env.require(clientDir.Hud).note then key("Q"); log.nopen = true else log.name = (log.name or 0) + 1; key(log.name % 2 == 1 and "One" or "Two") end end
				elseif step == "last" then goal = y < -34 and x > 2 and { 1, -33.4 } or { 0, -20 } end end
			if CH and goal then
				local ux, uy = bot.way(x, y, goal[1], goal[2]); dir_ = V.new(-ux, 0, uy)
				if bot.stuck and not (log.stuck or {})[bot.stuck] then log.stuck = log.stuck or {}; log.stuck[bot.stuck] = true; if #m_keys(log.stuck) < 8 then errors += 1; print("✗", bot.stuck) end end
				goal = nil
			end
			if goal then local w = V.new(-goal[1] * C.M - r.Position.X, 0, goal[2] * C.M - r.Position.Z); if w.Magnitude > 0.5 then dir_ = w.Unit end end
			if player:GetAttribute("Down") then dir_ = V.zero; if not wasDown then wasDown = true; downs += 1 end else wasDown = false end
		elseif ph == "wait" or ph == "intro" then dir_ = r.Position.Z < -12 * C.M and V.new(0, 0, 1) or V.zero
		elseif ph == "fight" and player:GetAttribute("HP") > 0 then
			if plan.id ~= lastPlan then lastPlan = plan.id; log.moves[plan.attack or plan.clip] = (log.moves[plan.attack or plan.clip] or 0) + 1 end
			local a = plan.attack and C.attacks[plan.attack]
			if a and not planned[plan.id] and a.hits[1].dmg > 0 then
				local to = a.hits[1].from + (a.hits[1].kind == "club" and 0.15 or 0)
				if a.v then to = math.max(0.5, (d - 1.5) / a.v * plan.s + 0.5) end
				if e > to - 0.11 then planned[plan.id] = true; if math.random() < skill then if a.hits[1].parry and d < 5 then key("F") else key("Space") end; nextAct = T + 0.5 end end
			end
			local danger = a and e < (a.hits[1].to) and e > a.hits[1].from - 0.75
			if player:GetAttribute("HP") < 45 and player:GetAttribute("Drinks") > 0 and d > 5 and T > nextAct then key("R"); nextAct = T + 2 end
			if d < 6 and T > nextAct and math.random() < 0.04 and (player:GetAttribute("Jinki") or 0) >= 100 then key("E"); nextAct = T + 0.1 end
			if d > 2.2 then dir_ = v.Unit elseif not danger and T > nextAct then if plan.clip == "kneel" and math.random() < 0.02 then click(2) else click(1) end; nextAct = T + 0.12 end
			if d < 2.6 and not danger and T > nextAct then click(1); nextAct = T + 0.15 end
		elseif ph == "purge" then if d > 3 then dir_ = v.Unit else click(1) end end
		if r.Anchored then dir_ = V.zero; log.held = T - start; if process.args[4] == "mid" and T > start + 10 and ph == "wait" then State:SetAttribute("Phase", "intro") end end
		if process.env.RIDE and State:GetAttribute("Phase") == "path" and not player:GetAttribute("Down") and not r.Anchored then
			if not log.rode and State:GetAttribute("Step") == "start" then log.rode = true; r.CFrame = CF.new(0, env.require(shared.Stage).y(-41 * C.M) + 3, -41 * C.M) end -- 参道は飛ばす
			-- 獅子の脚から登り、頭を斬る。RIDE=off: 振り落とされる前に降りる
			for _, m in env.require(clientDir.Mobs).list do
				if not m.def.climb or not m.top or m.over then continue end
				local on = player:GetAttribute("Perch")
				if process.env.SNAP and (on or r.AssemblyLinearVelocity.Y > 5) and T - (log.snap or 0) > 0.33 then log.snap = T; local q = m.cf:Inverse() * r.CFrame * CF.new(0, -2.8, 0); local a = env.require(clientDir.Climb); _ = a; print("SNAP", string.format("%.2f", T - start), m.plan.clip, string.format("%.3f", m.e), on, r:GetAttribute("Pose") or "", q) end
				if on ~= log.perch then print(string.format("%.1f秒 乗り場 %s → %s 高さ %.1fm 獅子 %d 自分 %d (%s)", T - start, tostring(log.perch), tostring(on), (r.Position.Y - env.require(shared.Stage).y(r.Position.Z)) / C.M, m.o:GetAttribute("HP"), player:GetAttribute("HP"), m.plan.clip)); log.perch = on; log.perches = log.perches or {}; log.perches[tostring(on)] = (log.perches[tostring(on)] or 0) + 1 end
				if on == "head" then dir_ = V.zero; if T > nextAct then click(1); nextAct = T + 0.3 end
					if process.env.RIDE == "off" and m.plan.clip == "whirl" and m.e > 0.5 then key("LeftControl") end
				elseif on == "back" then dir_ = m.cf.LookVector
				elseif on == "leg" then dir_ = V.zero; if T > nextAct then key("LeftControl"); nextAct = T + 0.5 end
				else
					local best, bd = nil, 1e9
					for _, n in { "FPawL", "FPawR", "HPawL", "HPawR" } do local q = m.p:at(n).Position - r.Position; q = V.new(q.X, 0, q.Z); if q.Magnitude < bd then best, bd = q, q.Magnitude end end
					if bd < 400 then dir_ = best.Unit; if bd < 13 and T > nextAct then key("LeftControl"); nextAct = T + 0.4 end end
				end
			end
		end
		if CH == "uranosato" and process.env.STILL ~= "0" then -- 灯りが消えたら、動かない
			local dk, hs = State:GetAttribute("Dark") or 0, State:GetAttribute("Hush") or 0
			if dk > 0 and T - dk < 4.0 then log.darks = log.darks or {}; log.darks[dk] = true; dir_ = V.zero end
			if hs > T then nextAct = math.max(nextAct, T + 0.2); log.hush = log.hush or {}; log.hush[hs] = true; dir_ = V.zero end
		end
		if CH == "tou" and process.env.AUTO then dir_ = rawget(h, "_mv") or V.zero; rawset(h, "_mv", nil) end
		if CH == "tou" then
			local f, s_ = State:GetAttribute("Floor") or 0, State:GetAttribute("Step"); local k_ = f .. s_
			if k_ ~= log.touK then log.touK = k_; print(string.format("塔 %5.1f秒 %d階 %s 体力%d 水%d 神器%d", T - start, f, s_, player:GetAttribute("HP") or 0, player:GetAttribute("Drinks") or 0, player:GetAttribute("Jinki") or 0)) end
		end
		h.MoveDirection = dir_
		if process.env.DASH then -- 「避」を押したまま歩く：避けずに、そのまま駆け出すか。短く押せば避けて、息が減るか
			local q = DASH_ or { at = T + 3, fast = 0 }; DASH_ = q
			if T > q.at then h.MoveDirection = V.new(0, 0, -1) end
			if T > q.at and not q.on and not env.require(clientDir.Hud).press.dodge then q.at = T + 0.2 end
			if T > q.at and not q.on and env.require(clientDir.Hud).press.dodge then q.on = true; env.require(clientDir.Hud).press.dodge(true) end
			if q.on and not q.off then q.fast = math.max(q.fast, h.WalkSpeed); if h.WalkSpeed > 18 and not q.t then q.t = T - q.at end end
			if q.on and not q.off and T > q.at + 1.5 then q.off = true; local D_ = env.require(clientDir.Dash); q.v = D_.v; env.require(clientDir.Hud).press.dodge(false); print(string.format("避の長押し 速さ %.1fm/s 駆け出すまで %.2f秒 残りの息 %.2f（避けていれば 0.65 より下）", q.fast / 3.2, q.t or -1, q.v)) end
			if q.off and not q.tap and T > q.at + 8 then q.tap = T; env.require(clientDir.Hud).press.dodge(true) end
			if q.tap and not q.up and T > q.tap + 0.09 then q.up = true; env.require(clientDir.Hud).press.dodge(false) end
			if q.up and not q.said and T > q.tap + 0.3 then q.said = true; print(string.format("避を短く 残りの息 %.2f", env.require(clientDir.Dash).v)) end
		end
		if h.PlatformStand then h.FloorMaterial = Enum.Material.Air -- 登っている・背の上
		else
			local vy = h.hop and h.hop.Y or 0
			if r.AssemblyLinearVelocity.Y ~= (h.lastY or 0) then vy = r.AssemblyLinearVelocity.Y end
			vy -= 196.2 / 60
			local xz = h.FloorMaterial == Enum.Material.Air and r.AssemblyLinearVelocity * V.new(1, 0, 1) or dir_ * h.WalkSpeed
			if h.FloorMaterial == Enum.Material.Air and dir_.Magnitude > 0.1 then xz = dir_ * h.WalkSpeed end
			r.CFrame += (xz + V.new(0, vy, 0)) / 60
			local St_ = CH and env.require(shared.Stage)
			local fl = (St_ and St_.y(r.Position.Z) or 0) + 2.9
			if r.Position.Y <= fl then r.CFrame = CF.new(r.Position.X, fl, r.Position.Z) * r.CFrame.Rotation; vy = 0; h.FloorMaterial = Enum.Material.Slate else h.FloorMaterial = Enum.Material.Air end
			h.hop = V.new(0, vy, 0); r.AssemblyLinearVelocity = xz + h.hop; h.lastY = vy
			log.high = math.max(log.high or 0, r.Position.Y - fl)
		end
	end
	if process.env.SKIN and player:GetAttribute("Loaded") and player:GetAttribute("Skin") ~= process.env.SKIN then player:SetAttribute("Skin", process.env.SKIN) end -- 着せ替えて通す
	if process.env.PAL and player:GetAttribute("Loaded") and player:GetAttribute("Tomo") ~= process.env.PAL then -- お供を連れて通す（PAL=mamedanuki / nekomata）
		player:SetAttribute("Tomos", process.env.PAL); player:SetAttribute("Tomo", process.env.PAL)
		RS:FindFirstChild("Net"):FindFirstChild("Fx").OnClientEvent:Connect(function(k, _, what) if k == "tomo" then print("お供", what, math.floor(T - start)) end end)
	end
	if process.env.BLADE and player:GetAttribute("Loaded") and player:GetAttribute("Blade") ~= process.env.BLADE then player:SetAttribute("Blade", process.env.BLADE); player:SetAttribute("BladeLv", 1) end -- 刀を持ち替えて通す
	for _, f in steps do run(coroutine.create(f), 1 / 60) end
	Run.Heartbeat.fire(1 / 60); Run.RenderStepped.fire(1 / 60)
	local cover = player:FindFirstChild("PlayerGui"):FindFirstChild("Loading"); if cover then log.cover = T - start end
	if process.env.YOBU and State:GetAttribute("Step") == "boss" then -- 鵺の名札の画面を絵にする（YOBU=1 呼べる時 / 0 待つ時）
		for _, m in env.require(clientDir.Mobs).list do local g = m.o:GetAttribute("Sign"); if g and (g - workspace:GetServerTimeNow() > 1.2) == (process.env.YOBU == "1") and (log.yobu or 0) > 40 then dump("/tmp/ui" .. process.env.YOBU .. ".json", env.require(clientDir.Hud).gui); print("絵"); process.exit(0) end end
		log.yobu = (log.yobu or 0) + 1
	end
	if process.env.JOD and State:GetAttribute("Step") == "mikiri" and frame % 6 == 0 then for _, o in State:GetChildren() do if o.Name == "Mob" then local q = o:GetAttribute("Plan"); if q ~= log.jq then log.jq = q; print("手", string.format("%.1f", T - start), string.sub(q, 1, 90)) end end end end
	if process.env.TOBASU and CH == "jo" and State:GetAttribute("Step") == "tame" and not log.tobi and T > start + 40 then log.tobi = true; env.require(clientDir.Hud).press.home(true); key("Two") end -- 途中で飛ばす
	if process.env.JSHOT and CH == "jo" and State:GetAttribute("Step") == process.env.JSHOT then log.js = (log.js or 0) + 1; if log.js == math.floor((tonumber(process.env.AT) or 2) * 60) then dump("/tmp/ui_js_" .. process.env.JSHOT .. ".json", env.require(clientDir.Hud).gui); process.exit(0) end end -- 序章の画面を、段ごとに絵にする
	if CH == "jo" and #trips > 0 and not log.jo then log.jo = T; print("序章", string.format("%.0f秒", T - start), serde.encode("json", trips), "終えた印", player:GetAttribute("Cleared")); break end
	if finish and T > finish + 5 then -- 結果の画面を見終えて「帰る」を押す
		local X = env.require(clientDir.Result)
		local g = player:FindFirstChild("PlayerGui"):FindFirstChild("Result")
		if g and g.Enabled and not log.res then log.res = T - finish end
		if process.env.AGAIN then
			if X.again and not player:GetAttribute("Again") and (log.pushed or 0) < T - 6 then log.pushed = T; X.again() end
			if State:GetAttribute("Phase") == "path" then print("もう一度", "段", State:GetAttribute("Step"), "結果から", T - finish, "画面が残る", g.Enabled, "移動", #trips, "体力", player:GetAttribute("HP"), "手がかり", State:GetAttribute("Clues") or "", State:GetAttribute("Traces") or "", "エラー", errors); process.exit(0) end
		elseif X.go then X.go() end
		if CH == "yukemuri" and env.require(clientDir.After).on and T - finish > 50 and not log.film then -- 八章の終わり：映す廊下の景色が、出ているか
			log.film = 0
			for _, o in workspace:GetDescendants() do if o:IsA("BasePart") and math.abs(o.Position.Z / C.M + 140) < 16 and o.Name ~= "Block" and o.Name ~= "House" and o.Name ~= "Floor" then log.film += 1 end end
			print("廊下の部品", log.film, log.film < 5 and "だめ" or "")
		end
		local Af = env.require(clientDir.After); if Af.on then log.after = math.max(log.after or 0, T - finish) end
		if (State:GetAttribute("Leave") or 0) > 0 and not log.left then log.left = T - finish end
	end
	if finish and T > finish + (process.env.AGAIN and 110 or CH == "yukemuri" and 100 or CH and 85 or 76) then break end
end
if process.env.QUICK then -- 戦いだけを見る。骨や指の検査は、QUICK 無しの回で
	print("終わり", math.floor(T - start), "秒 倒れた", downs, "エラー", errors, "今の階", State:GetAttribute("Floor"), State:GetAttribute("Step"))
	if CH == "tou" then print("記録", player:GetAttribute("TouTop"), player:GetAttribute("TouTe"), player:GetAttribute("Mat")) end
	for _, m in State:GetChildren() do if m.Name == "Mob" and not m:GetAttribute("Dead") then print("残り", m:GetAttribute("Kind"), m:GetAttribute("HP"), m:GetAttribute("Plan")) end end
	process.exit(errors > 0 and 1 or 0)
end
if process.args[5] == "touch" then
	local Hud = env.require(clientDir.Hud)
	local got, spun = {}, 0
	for _, n in { "attack", "dodge", "parry", "musou", "drink" } do Hud.press[n] = function(d) table.insert(got, n .. (d and "+" or "-")) end end
	Hud.turn = function(dx) spun += dx end
	local state = Enum.UserInputState
	local function finger(x, y) return { UserInputType = Enum.UserInputType.Touch, UserInputState = state.Begin, Position = V.new(x, y, 0) } end
	local function on(n, i) local o = Hud.pad[n].o; o.AbsolutePosition, o.AbsoluteSize = rb.Vector2.new(1000, 500), rb.Vector2.new(70, 70); o.InputBegan.fire(i) end
	local function step(sec) T += sec; table.sort(queue, function(a, b) return a[1] < b[1] end); while queue[1] and queue[1][1] <= T do local q = table.remove(queue, 1); run(q[2], table.unpack(q[3], 1, q[3].n)) end end
	local function expect(what, list, turn) local a = table.concat(got, " "); print(a == list and (turn == (spun ~= 0)) and "○" or "✗ 指", what, "[" .. a .. "]", spun); if not (a == list and turn == (spun ~= 0)) then errors += 1 end; got, spun = {}, 0 end
	local function move(i, x) i.UserInputState = state.Change; i.Position += V.new(x, 0, 0); uis.TouchMoved.fire(i, true) end
	step(4); got, spun = {}, 0 -- 時間切れの時に溜めていた分の「離す」を、先に片付ける
	local i = finger(900, 520); uis.TouchStarted.fire(i, false); move(i, 130); on("dodge", i); move(i, 60); uis.TouchEnded.fire(i); expect("カメラの指が避けの上を通る", "", true)
	Hud.peace(true)
	i = finger(1035, 535); on("dodge", i); step(0.05); move(i, 40); uis.TouchEnded.fire(i); expect("平時、避けの上からなぞる", "", true)
	i = finger(1035, 535); on("dodge", i); step(0.08); uis.TouchEnded.fire(i); expect("平時、避けを軽く押す", "dodge+ dodge-", false)
	i = finger(1035, 535); on("attack", i); step(0.3); uis.TouchEnded.fire(i); expect("平時、斬るを長押し", "attack+ attack-", false)
	i = finger(1035, 535); on("attack", i); step(0.05); move(i, 40); step(0.3); uis.TouchEnded.fire(i); expect("平時、斬るの上からなぞる", "", true)
	Hud.peace(false)
	i = finger(1035, 535); on("parry", i); expect("戦い、見切りは触れた瞬間", "parry+", false); uis.TouchEnded.fire(i); got = {}
	i = finger(1035, 535); on("attack", i); step(0.4); move(i, 30); uis.TouchEnded.fire(i); expect("戦い、溜めながら見回す", "attack+ attack-", true)
	i = finger(1035, 535); on("musou", i); move(i, 40); uis.TouchEnded.fire(i); expect("戦い、無双の上からなぞる", "", true)
	i = finger(1068, 502); on("parry", i); uis.TouchEnded.fire(i); expect("丸の外の角", "", false)
	-- 部品の位置を書き出す（tools/rbx_shot.py が絵にする）
	if process.args[6] then
		Hud.title("", "", 0); step(2)
		if process.args[7] == "fight" then Hud.peace(false); Hud.guide(nil); Hud.look(nil); Hud.boss(true, 4200, 6400, 60, 2); Hud.gauge(1, "ready"); Hud.me(62, 2); Hud.combo(); Hud.combo(); Hud.combo(); Hud.cue("parry"); Hud.charge(1.0, C.charge.at, 2)
		else Hud.peace(true); Hud.boss(false, 1, 1, 0, 1); Hud.me(90, 3); Hud.gauge(0.4, "fill"); Hud.guide("迷い竹　2 / 3", "三本の道の、杭の印を見比べる　1 / 3"); Hud.look("地蔵に手を合わせる"); Hud.say({ "三つ並んだ地蔵。前掛けは、古いのに、ほつれが繕ってある。" }) end
		step(0.1)
		if process.env.PARTY then
			Hud.party({ { id = 1, name = "さくら", hp = 100, top = 100 }, { id = 2, name = "Taro_2010", hp = 45, top = 125 }, { id = 3, name = "けんじ", hp = 0, top = 100, down = true } }); Hud.got({ ke = 2, kama = 1, tama = 2 })
		end
		dump(process.args[6], Hud.gui)
	end
	-- 絵が届かない時の代わりの描き方：長い文が切れず、戻した時に元へ戻るか
	do
		local Type = env.require(clientDir.Type)
		local t = Type.new(Hud.gui, { size = 16, wide = 300, pos = rb.UDim2.new() }):set("大人の目の高さに、深いなた目が三つ。子どもの手は、届かない。")
		Type.bad = true; t:draw(); for _, f in Type.onChange do f(true) end
		local ok = t.h >= 16 * 1.45 * 2 and t.plain ~= nil
		Type.bad = false; t:draw(); for _, f in Type.onChange do f(false) end
		ok = ok and t.plain == nil and t.n > 20
		print(ok and "○" or "✗", "絵が届かない時の表示"); if not ok then errors += 1 end
		t:destroy()
	end
	-- 使っている字が、すべて焼いてあるか
	local G = env.require(shared.Glyph).m.map; local miss = {}
	for _, f in { "Hud", "Main.client", "Village", "Book", "Movie", "Zoom" } do for _, c in utf8.codes((string.gsub(fs.readFile("src/client/" .. f .. ".luau"), "%-%-[^\n]*", ""))) do local ch = utf8.char(c); if c > 0x2000 and ch ~= "　" and not G[ch] then miss[ch] = true end end end
	local m = {}; for ch in miss do table.insert(m, ch) end; print("焼いていない字", #m, table.concat(m, "")); if #m > 0 then errors += 1 end
end
---------------------------------------------------------------- 骨の合わせ方の検査
local Puppet = env.require(clientDir.Puppet)
for _, n in { "hero", YOKO and "yoko" or "oni", "oni", "katashiro", "gaki", "karakasa", "kamaitachi" } do
	local p = Puppet.new(n == "yoko" and "hero" or n, nil, n == "yoko" and n or nil); maxErr = math.max(maxErr, p.err)
	p:play((n == "hero" or n == "yoko") and "slash1" or n == "oni" and "slam" or "die"); p.time = 0.6
	local root = CF.new(10, 0, -7) * CF.Angles(0, 1, 0)
	p:update(0, root)
	local worst = 0
	local function tw(b) local q = b._parent; local up = q.ClassName == "Bone" and tw(q) or q._cf; return up * b.CFrame * b.Transform end
	for _, b in p.model:GetDescendants() do if b.ClassName == "Bone" and p.index[b.Name] then worst = math.max(worst, (tw(b).Position - p:at(b.Name).Position).Magnitude) end end
	print(n, "骨のずれ(stud) 休み", string.format("%.4f", p.err), "動き", string.format("%.5f", worst), "頭の高さ(m)", string.format("%.2f", p:at(n == "karakasa" and "Eye" or "Head").Position.Y / 3.2))
	maxErr = math.max(maxErr, worst)
end
-- 動きが切り替わる途中でも、腕と脚の長さが変わらず、右手が柄を離れないか（全ての構え × 全ての動き）
do
	local MINE = process.env.YOKO and "yoko" or "hero"
	local p, clips = Puppet.new("hero", nil, process.env.YOKO and "yoko" or nil), {}
	p.flow = nil -- 布と髪は別の検査（nuno・nagare）で見る
	for n in shared.Motion[MINE] do if type(n) == "string" and not string.find(n, "^_") and not string.find(n, "_blade$") and type(shared.Motion[MINE][n]) == "table" and shared.Motion[MINE][n]._path and n ~= "init" then table.insert(clips, n) end end
	local LIMB = {}; for _, k in { "L", "R" } do for _, q in { { "UpperArm", "Forearm" }, { "Forearm", "Hand" }, { "Thigh", "Shin" }, { "Shin", "Foot" } } do table.insert(LIMB, { q[1] .. k, q[2] .. k }) end end
	local function lens(X) local o = {}; for i, q in LIMB do o[i] = (X[p.index[q[1]]].Position - X[p.index[q[2]]].Position).Magnitude / 3.2 * 1000 end; return o end
	local bad, old, grip, cnt, why = 0, 0, 0, 0, {}
	for _, from in clips do
		if not string.find(from, "guard$") and from ~= "idle" and from ~= "slash3" and from ~= "dodge" then continue end
		for _, to in clips do
			p:play(from, { restart = true }); p.time = 0.3; p.fade = 0; p:update(0, CF.identity)
			local L0 = lens(p.X); local A = table.clone(p.X)
			p:play(to, { fade = 0.1, restart = true })
			for _ = 1, 5 do
				p:update(0.02, CF.identity); local X = p.X; cnt += 1
				for i, v in lens(X) do local e = math.abs(v - L0[i]); if e > 1 then why[from .. '>' .. to .. ' ' .. LIMB[i][1]] = math.floor(e) end; bad = math.max(bad, e) end
				if from ~= "pc_guard" and not string.find(to, "^pc_") and string.find(from, "guard") and string.find(to, "_%d$") then grip = math.max(grip, math.abs((X[p.index.HandR].Position - X[p.index.Weapon].Position).Magnitude - (A[p.index.HandR].Position - A[p.index.Weapon].Position).Magnitude) / 3.2 * 1000) end
			end
			local B = table.clone(p.X); local H = {}; for i = 1, p.count do H[i] = A[i]:Lerp(B[i], 0.5) end
			for i, v in lens(H) do old = math.max(old, math.abs(v - L0[i])) end
		end
	end
	for _, n in clips do
		p:play(n, { restart = true }); p.fade = 0
		for k = 0, 150 do p.time = k / 150 * p.clip.len; p:update(0, CF.identity); if k == 0 then p.L = lens(p.X) end; for i, v in lens(p.X) do local e = math.abs(v - p.L[i]); if e > 1 then why[n .. " " .. LIMB[i][1]] = math.floor(e) end; bad = math.max(bad, e) end end
	end
	print("切り替え中の骨の伸び縮み(mm) 今", string.format("%.2f", bad), "前の方式", string.format("%.0f", old), "右手と柄のずれ", string.format("%.2f", grip), "調べたコマ", cnt)
	if bad > 1 or grip > 2 or cnt < 1000 then errors += 1; local t = {}; for k, v in why do table.insert(t, k .. v) end; table.sort(t); print("✗ 関節が伸びる", #t, table.concat(t, " ", 1, math.min(#t, 12))) end
	p:destroy()
end
local s = function(t) local o = {}; for k, v in t or {} do table.insert(o, k .. v) end; table.sort(o); return table.concat(o, " ") end
if log.out then print("敵が道の外", s(log.out)) end
if log.tano then print("綴に頼んだ段", table.concat(log.tano, " ")) end
print("道のり", table.concat(stepLog, " "), "終わり" .. math.floor(T - start), "倒れた", downs)
print("流れ", table.concat(seen, " → "))
print("戦いの長さ", fight and finish and string.format("%.0f秒", finish - fight) or "決着せず", "残り", State:GetAttribute("HP"), "/", State:GetAttribute("MaxHP"), "命", State:GetAttribute("Lives"))
print("当てた太刀", s(log.hits), " 角", log.horn, " 見切り", log.parry, " 受けた傷", log.hurt, "[", s(log.kind), "] 崩し", log["break"], "激突", log.crash, "角断ち", type(log.horn))
print("ロード画面が消えた時刻(秒)", log.cover, "動けるようになった時刻", log.held, "残っているか", player:FindFirstChild("PlayerGui"):FindFirstChild("Loading") ~= nil)
print("分かれ道 正", log.warpright, "誤", log.warpwrong, "抜けた", log.warpthrough)
do local t = {}; for n, c in lvs do table.insert(t, { n, c }) end; table.sort(t, function(a, b) return a[1] < b[1] end); local q = {}; for _, v in t do table.insert(q, v[1] .. "×" .. v[2]) end; print("溜め斬りの傷", table.concat(q, " ")) end
if finish and CH == "yukemuri" and block > 1e9 - 1 then print("だめ 章の終わりの場面から、帰れない") end
print("続きの場面", log.after); print("結果の画面が出るまで", log.res, "帰るまで", log.left)
print("九つ火", log.nine, "恵み", log.buff, log.gift); print("奥義", log.ougi, "奥義から無双が終わるまでの秒", log.musou)
print("鬼の手", s(log.moves))
print("依頼", player:GetAttribute("Irai"), env.require(clientDir.Irai).shown())
print("映像", table.concat(react.movies, " "), "記録", player:GetAttribute("Seen"), player:GetAttribute("Kills"), vault.u11 and "保存あり" or "保存なし")
do local v = vault.u11; if v then print("銭", v.mat and v.mat.zeni, "速さの記録", v.use and serde.encode("json", v.use)) end end
if log.umi then print("海坊主 光の中", math.floor(log.umi.on / log.umi.all * 100) .. "%", "傷の回数", log.umi.cut, "光の外の傷", log.umi.dark) end
if HUMAN then print("鬼の合図", react.boss, "成功", react.bossWon, "合図", react.seen, "見切り", log.parry, "鬼・敵に打たれた", log.hurt) end
if process.env.CH ~= "30" and process.env.CH ~= "20" and process.env.CH ~= "7" and process.env.CH ~= "8" and process.env.CH ~= "21" and process.env.CH ~= "23" and process.env.CH ~= "24" then -- 地図：歩いた分だけ晴れている。戦いの外で開いて、閉じる
	local Hud = env.require(clientDir.Hud); local C_, D_, St_ = env.require(clientDir.Chart), env.require(shared.Chart), env.require(shared.Stage)
	local s, c, k, all = player:GetAttribute("Chart") or "", D_.list[St_.n], 0, 0
	for i = 0, c.rows * c.cols - 1 do if string.sub(c.mask[i // c.cols + 1], i % c.cols + 1, i % c.cols + 1) ~= "0" then all += 1; if D_.has(s, i) then k += 1 end end end
	C_.open(true); local on = Hud.choosing(); Run.RenderStepped.fire(1 / 60); C_.open(false)
	print(k > 0 and on and not Hud.map and "○" or "✗", "地図", string.format("%d%% が晴れた", k * 100 // all)); if k == 0 or not on or Hud.map then errors += 1 end
end
print("エラー", errors, " 骨のずれ", maxErr < 0.05 and "なし" or maxErr)
process.exit((errors > 0 or maxErr > 0.05) and 1 or 0)
