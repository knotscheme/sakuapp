-- クライアントの 画面・演出を サーバーで ためす（エラーが 出ないか）
local L, fails = {}, 0
-- task.delay の 中の エラーも ひろう
local logErr = {}
game:GetService("LogService").MessageOut:Connect(function(msg, t)
	if t == Enum.MessageType.MessageError then
		table.insert(logErr, msg)
	end
end)
local function try(name, fn)
	local t0 = os.clock()
	local ok, e = pcall(fn)
	if os.clock() - t0 > 2 then table.insert(L, string.format("TIME %.1f %s", os.clock() - t0, name)) end -- おそい ものを 見つける
	if ok then table.insert(L, "OK   " .. name) else fails += 1; table.insert(L, "FAIL " .. name .. " " .. tostring(e)) end
end
if not workspace.CurrentCamera then
	local c = Instance.new("Camera"); c.Parent = workspace; workspace.CurrentCamera = c
end
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local JobConfig = require(Shared.Config.JobConfig)
local GameConfig = require(Shared.Config.GameConfig)
local CosmeticConfig = require(Shared.Config.CosmeticConfig)
local Pose = __req("Pose")
local MoveFX = __req("MoveFX")
local FX = __req("FXController")
local UI = __req("UIController")
local Style = __req("Style")
local Art = require(Shared.Art)

local fx
try("FX.new", function() fx = FX.new() end)
local rig = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
rig.Parent = workspace
rig:PivotTo(CFrame.new(0, 60, 0))
for _, j in JobConfig.List do
	for key, mv in j.Moves do
		try("swing " .. j.Id .. "." .. key, function()
			fx:swing(Vector3.new(0, 60, 0), j.Id, key, 1, rig)
		end)
		try("pose " .. j.Id .. "." .. key, function()
			local r2 = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
			r2.Parent = workspace
			Pose.play(r2, mv.Fx, mv.Startup, mv.Active, mv.Recovery)
			task.delay(1.5, function() r2:Destroy() end)
		end)
	end
	try("hit " .. j.Id, function()
		fx:hit({ pos = Vector3.new(0, 60, 0), job = j.Id, heavy = true, fx = "slash", power = 120 }, true)
		fx:hit({ pos = Vector3.new(0, 60, 0), job = j.Id, heavy = false, fx = "fireball", power = 30, pct = 88, num = "neon" }, false)
	end)
end
try("trip", function()
	Pose.trip(rig, 0.9, 0.05)
	assert(Pose._running[rig], "trip pose")
	fx:trip(rig, 0.9)
	for _, j in JobConfig.List do
		for _, k in JobConfig.MoveKeys do
			assert(Pose._moves[JobConfig.move(j.Id, k).Fx], "pose " .. j.Id .. k)
			assert(k == "ult" or MoveFX.RICH[JobConfig.move(j.Id, k).Fx] or k == "special", "fx " .. j.Id .. k)
		end
	end
end)
-- 急降下：タイプごとの 変身（出る・ついてくる・着地で きえる）
try("dive transforms", function()
	-- 前の テストで 全部の わざを いっぺんに 出した ぶんが きえるのを まつ（時間を はかる テストなので）
	for _ = 1, 40 do
		if #fx.folder:GetChildren() < 60 then break end
		task.wait(0.1)
	end
	local floor = Instance.new("Part")
	floor.Anchored = true; floor.Size = Vector3.new(400, 2, 20); floor.CFrame = CFrame.new(3000, 100, 0); floor.Parent = workspace
	for i, j in JobConfig.List do
		local mv = JobConfig.move(j.Id, "downSp") :: any
		assert(MoveFX.DIVE[mv.Fx] and Pose._moves[mv.Fx], "dive fx/pose " .. j.Id)
		local r2 = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		r2.Parent = workspace
		r2.HumanoidRootPart.Anchored = true
		local x = 3000 + (i - 7) * 14
		r2:PivotTo(CFrame.lookAt(Vector3.new(x, 125, 0), Vector3.new(x + 1, 125, 0)))
		local n0 = #fx.folder:GetChildren()
		local landed = 0
		MoveFX.dive(mv.Fx, r2, 1, 0.05, 0.3, function() landed += 1 end)
		Pose.play(r2, mv.Fx, 0.06, 0.3, 0.3)
		assert(#fx.folder:GetChildren() > n0, "no shell " .. j.Id)
		for _, p in fx.folder:GetChildren() do
			if p:IsA("BasePart") then assert(p.Position == p.Position, "nan " .. j.Id) end
		end
		task.wait(0.1)
		assert(landed == 0, "landed in air " .. j.Id)
		r2:PivotTo(CFrame.lookAt(Vector3.new(x, 104, 0), Vector3.new(x + 1, 104, 0)))
		task.wait(0.1)
		assert(landed == 1, "landing " .. j.Id .. " " .. landed)
		r2:Destroy()
	end
	floor:Destroy()
end)
-- 弱こうげきの スタイル：ミュータントごとに ちがう うごき
try("light attack styles", function()
	local seen = {}
	for _, j in JobConfig.List do
		assert(j.Style and JobConfig.Styles[j.Style], "style " .. j.Id)
		local trip = {}
		for _, k in { "attack", "attack2", "attack3" } do
			local fxn = j.Moves[k].Fx
			assert(Pose._moves[fxn], "pose " .. j.Id .. "." .. k .. " " .. tostring(fxn))
			table.insert(trip, fxn)
		end
		local key = table.concat(trip, "/")
		assert(not seen[key], "same light attacks: " .. j.Id .. " & " .. tostring(seen[key]))
		seen[key] = j.Id
		-- 弱こうげき 1だんめは ほかの ミュータントと かぶらない
		assert(not seen["1:" .. trip[1]], "same jab: " .. j.Id)
		seen["1:" .. trip[1]] = j.Id
	end
	for name, b in MoveFX._base do
		assert(Pose._moves[name], "pose for " .. name)
		assert(MoveFX.base(name) == b)
	end
end)
try("hit feel (hold, flash)", function()
	local r2 = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	r2.Parent = workspace
	Pose.play(r2, "hook", 0.1, 0.1, 0.2)
	Pose.hold(r2, 0.05)
	Pose.hold(r2, 0.08)
	Pose._step()
	fx:hitFlash(r2, true)
	assert(r2:FindFirstChild("HA_HitFlash"), "flash")
	fx:pctPop(Vector3.new(0, 60, 0), 77, true, "rainbow")
	task.delay(1, function() r2:Destroy() end)
end)
try("pose twice (restore)", function()
	Pose.play(rig, "slash", 0.1, 0.1, 0.1)
	Pose.play(rig, "punch", 0.1, 0.1, 0.1)
end)
try("ko", function() fx:ko({ center = Vector3.new(0, 60, 0), pos = Vector3.new(120, 70, 0), name = "X" }, { X = 88, Top = 95, Bottom = -45 }) end)
try("proj", function()
	fx:proj({ kind = "spawn", id = 1, pos = Vector3.new(0, 60, 0), vel = Vector3.new(70, 0, 0), life = 1, r = 1.8, job = "flame" })
	fx:proj({ kind = "end", id = 1, pos = Vector3.new(5, 60, 0) })
end)
try("music", function() fx:setMusic(false); fx:playBgm("battle"); fx:setMusic(true) end)
task.wait(1.2) -- task.delay の 中身も うごかす
try("shake", function() fx:takeShake(0.016) end)
-- 遅れて うごいた 演出の エラーは ログで わかる。ここでは 残った パーツが 消えるか
task.wait(1.5)
table.insert(L, "fx parts left: " .. #fx.folder:GetChildren())

-- UI
local fakeFighter = { press = function() end }
local ctx = {
	fx = fx, fighter = fakeFighter, state = { job = "beast", fighters = {}, profile = { Coins = 500, OwnedAuras = { none = true, toxic = true }, Aura = "toxic" } },
	selectJob = function() end, refreshRooms = function() end, roomCreate = function() end, roomJoin = function() end, roomLeave = function() end,
	roomReady = function() end, roomTeam = function() end, roomStart = function() end, buyAura = function() end, equipAura = function() end, setMusic = function() end,
	tutorialDone = function() end, updateGates = function() end,
}
local ui
try("UI.new", function() ui = UI.new(ctx) end)
if ui then
	local rooms = {
		{ id = 1, state = "Empty", count = 0, max = 4, stageId = "random", stageName = "ランダム", bots = true, members = {} },
		{ id = 2, state = "Recruiting", count = 2, max = 4, stageId = "lab", stageName = "ミュータジェン研究所", bots = false, hostId = 2, hostName = "B", members = {} },
		{ id = 3, state = "InMatch", count = 4, max = 4, stageId = "mine", stageName = "クリスタル鉱山", bots = true, hostId = 3, hostName = "C", members = {} },
		{ id = 4, state = "Recruiting", count = 3, max = 3, stageId = "roof", stageName = "ネオン街の屋上", bots = true, hostId = 4, hostName = "D", members = {} },
	}
	try("setRooms", function() ui:setRooms(rooms) end)
	try("type select avatars", function()
		local r3 = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		r3.Parent = workspace
		__LP.Character = r3
		ui:open(ui.typeWin)
		task.wait(0.2)
		local n = 0
		for _, c in ui.jobCards do
			assert(c.model and c.model:FindFirstAncestorOfClass("ViewportFrame") == c.vp, "no avatar for " .. c.id)
			assert(c.model:FindFirstChild("Mutation"), "no mutation on " .. c.id)
			local tag = c.btn and c.btn:FindFirstChild("Style") or nil
			if c.btn then
				assert(tag and tag.Txt.Text == JobConfig.Styles[JobConfig.get(c.id).Style].Name, "style tag " .. c.id)
			end
			n += 1
		end
		assert(n == #JobConfig.List, "cards " .. n)
		ui:setJob("flame")
		ui.typeWin.Visible = false
		__LP.Character = nil
		r3:Destroy()
	end)
	-- スライムの うでは 本当に のびて、おわったら もとに もどる
	try("slime arm stretch", function()
		local Mutation = require(game:GetService("ReplicatedStorage").Shared.Mutation)
		local Rich, Move = __req("RichFX"), __req("MoveFX")
		local r = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		r.HumanoidRootPart.Anchored = true
		r.Parent = workspace
		Mutation.apply(r, "slime")
		local hand: any = r.Mutation:FindFirstChild("RightHand")
		local before = #Move._h.folder():GetChildren()
		Rich.gooArm(r, "Right", 0.45, 0.08, 0.1, 6.4, 90)
		local far, hid = 0, false
		local t0 = os.clock()
		while os.clock() - t0 < 0.4 do
			for _, d in Move._h.folder():GetChildren() do
				if d:IsA("MeshPart") and d.Name == "GooFist" then
					far = math.max(far, (d.Position - r.HumanoidRootPart.Position):Dot(r.HumanoidRootPart.CFrame.LookVector))
				end
			end
			hid = hid or hand.LocalTransparencyModifier == 1
			task.wait()
		end
		task.wait(0.35)
		assert(far > 5.5, "reach " .. far)
		assert(hid and hand.LocalTransparencyModifier == 0, "arm hidden/restored")
		assert(#Move._h.folder():GetChildren() <= before, "leftover " .. #Move._h.folder():GetChildren() - before)
		r:Destroy()
	end)
	try("wings flap from the root", function()
		local Mutation = require(game:GetService("ReplicatedStorage").Shared.Mutation)
		local r = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		r.HumanoidRootPart.Anchored = true
		r.Parent = workspace
		for _, full in { false, true } do
			Mutation.apply(r, "wind", full)
			local n, w0 = 0, nil
			for _, d in r:GetDescendants() do
				if d:IsA("Weld") and d.Name == "WingWeld" then
					n += 1
					w0 = d
				end
			end
			assert(n == 4, "wing parts " .. n)
			local fx = __req("FXController").new({ state = {}, cam = {} })
			local o = fx.wings[w0]
			assert(o and o.char == r, "wing not tracked")
			fx:hop(r, "wind")
			for _ = 1, 20 do
				fx:_stepWings(1 / 60)
			end
			assert(w0.C0 ~= o.c0, "wing did not move")
			assert((w0.C0 * o.c0:PointToObjectSpace(o.h) - o.h).Magnitude < 0.01, "hinge moved")
		end
		r:Destroy()
	end)
	try("capes and scarves sway", function()
		local Mutation = require(game:GetService("ReplicatedStorage").Shared.Mutation)
		local C = __req("ClothFX")
		local r = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		r.HumanoidRootPart.Anchored = true
		r.Parent = workspace
		for _, q in { { "shadow", true, true, { c0 = 7, s1 = 6, s2 = 6 } }, { "shadow", false, true, { c0 = 7, s1 = 6, s2 = 6 } }, { "wind", true, nil, { s0 = 6, s1 = 6 } }, { "chrono", true, true, { c0 = 7 } }, { "ice", true, true, { f1 = 3, b0 = 4 } }, { "shadow", true, "moon", { s0 = 6, s1 = 6, b0 = 4, f1 = 3 } } } do
			local tag = q[1] .. tostring(q[3]) .. tostring(q[2])
			Mutation.apply(r, q[1], q[2], nil, q[3])
			for _, d in r:GetDescendants() do
				C.track(d)
				C.track(d)
			end
			local set = C.chains[r.Mutation]
			assert(set, "no cloth " .. tag)
			for id, n in q[4] do
				local c = set[id]
				assert(c and #c.segs == n, tag .. id .. " " .. (c and #c.segs or -1))
				-- 段と 段が つながって いる（つけねと さき）
				for _ = 1, 20 do
					r:PivotTo(r:GetPivot() + r.HumanoidRootPart.CFrame.LookVector * 0.35)
					C.step(1 / 60)
				end
				local at = nil
				for _, s in c.segs do
					local head = s.w.C0 * s.c0:PointToObjectSpace(s.h)
					local tail = s.w.C0 * s.c0:PointToObjectSpace(s.tip)
					assert((head - (at or s.h)).Magnitude < 0.02, tag .. id .. " gap " .. (head - (at or s.h)).Magnitude)
					at = tail
					assert((s.h - s.tip).Magnitude < 1.2, tag .. " long " .. (s.h - s.tip).Magnitude)
				end
				local last = c.segs[n]
				assert((at - last.tip).Magnitude > 0.05, tag .. id .. " still")
				if id ~= "f1" then
					assert((at :: Vector3).Z > last.tip.Z - 0.6, tag .. id .. " streams back " .. (at :: Vector3).Z .. " " .. last.tip.Z)
				end
			end
		end
		local m = r.Mutation
		r:Destroy()
		task.wait()
		assert(C.chains[m] == nil, "cloth left")
	end)
	try("idle stance", function()
		local Mutation = require(game:GetService("ReplicatedStorage").Shared.Mutation)
		local P = __req("Pose")
		for _, id in { "wind", "galaxy" } do
			assert(P.has(id .. "Hop") and Mutation.IDLE[id].float, id .. " flies")
		end
		for id, want in { beast = -24, galaxy = 4 } do
			local r = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
			r.HumanoidRootPart.Anchored = true
			r.Parent = workspace
			Mutation.apply(r, id)
			P.idle(r, id)
			local it = P._idlers[r]
			assert(it, "no idle " .. id)
			if id == "galaxy" then
				task.wait(0.8)
				local lx = math.deg((r.LowerTorso.Root.Transform * r.UpperTorso.Waist.Transform):ToEulerAnglesXYZ())
				assert(math.abs(lx - want) < 6, id .. " lean " .. lx)
				local base = r.HumanoidRootPart.RootRigAttachment:GetAttribute("HA_OrigCF").Position.Y
				assert(math.abs(r.HumanoidRootPart.RootRigAttachment.Position.Y - base - Mutation.IDLE.galaxy.float) < 0.01, "float " .. r.HumanoidRootPart.RootRigAttachment.Position.Y)
			end
			-- わざの あいだは ひっこむ
			P.play(r, id .. "1", 0.08, 0.1, 0.2)
			task.wait(0.05)
			assert(it.w == 0, "idle off while attacking " .. it.w)
			P.idle(r, "none")
			assert(P._idlers[r] == nil, "idle removed")
			r:Destroy()
		end
	end)
	try("rose meshes", function()
		local set = game:GetService("ReplicatedStorage").Shared.FxMeshes.fx
		for _, n in { "RoseInner", "RoseMid", "RoseOuter", "RoseLeaf", "Petal", "Leaf" } do
			assert(set:FindFirstChild(n) and set[n].TextureID ~= "", n)
		end
	end)
	-- 奥義の 大演出：11タイプ ぜんぶ 出て、あとに のこらない。おもく なりすぎない
	try("ult shows", function()
		local Show, Move, JC = __req("UltShow"), __req("MoveFX"), require(game:GetService("ReplicatedStorage").Shared.Config.JobConfig)
		local fold = Move._h.folder()
		local before = #fold:GetDescendants()
		local n, heavy, peaks = 0, "", ""
		for _, j in JC.List do
			local fx = j.Moves.ult.Fx
			assert(Show.TYPES[fx] and Show.COLORS[fx], "no show " .. fx)
			n += 1
			local at = Vector3.new(n * 400, 500, 0)
			local blast = false
			Show.pre(fx, nil, at, 1, 0.3)
			local peak = 0
			local function seen()
				local c = 0
				for _, d in fold:GetDescendants() do
					if d:IsA("BasePart") and math.abs(d.Position.X - at.X) < 190 then c += 1 end
				end
				peak = math.max(peak, c)
			end
			task.wait(0.3)
			seen()
			for i = 0, 4 do Show.wave(fx, nil, at, 1, i) for _ = 1, 4 do task.wait(0.05) seen() end end -- ゲームと おなじ 間かく（1.2びょうに 6だん）
			Show.fin(fx, nil, at, 1, function() blast = true end)
			for _ = 1, 10 do task.wait(0.06) seen() end
			assert(blast, "no blast " .. fx)
			peaks ..= fx .. "=" .. peak .. " "
			if peak <= 15 or peak >= 1300 then heavy ..= fx .. " parts " .. peak .. " " end
		end
		assert(n == #JC.List and n >= 12, n)
		assert(not game:GetService("Lighting"):FindFirstChild("HA_TimeStop"), "gray left")
		table.insert(L, "ult parts: " .. peaks)
		assert(heavy == "", heavy)
		task.wait(3)
		local left = #fold:GetDescendants() - before
		assert(left <= 0, "leftover " .. left)
	end)
	try("stamp faces screen", function()
		local P = __req("Pose")
		for _, s in { 1, -1 } do
			local r = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
			r.HumanoidRootPart.Anchored = true
			r.HumanoidRootPart.CFrame = CFrame.lookAt(Vector3.new(0, 900, 0), Vector3.new(s, 900, 0))
			r.Parent = workspace
			P.emote(r, "wave", 1.6, true)
			task.wait(0.5)
			P._step()
			local look = (r.HumanoidRootPart.CFrame * r.LowerTorso.Root.Transform).LookVector
			assert(look.Z > 0.8, "look " .. tostring(look))
			P.emote(r, "powerUp", 0.5)
			assert(P._running[r].face == nil, "power up keeps side")
			r:Destroy()
		end
	end)
	try("camera wide", function()
		local C = __req("CameraController")
		local c: any = setmetatable({}, C)
		c:wide(0, 1)
		assert(c.wideTo - c.wideFrom == 1)
	end)
	try("tutorial pages", function()
		ui:showTutorial()
		local T = ui.tut
		assert(#T.pages >= 7, "pages " .. #T.pages)
		assert(not T.back.Visible, "back on page 1")
		local heads, smash, dash, ult, flow = {}, false, false, false, false
		for k = 1, #T.pages do
			T.go(k)
			local pg = T.pages[k]
			heads[pg.head] = true
			assert(T.head.Text ~= "" and T.back.Visible == (k > 1), "page ui " .. k)
			local shown = 0
			for _, r in T.rows do
				if r.frame.Visible then shown += 1 end
			end
			assert(shown == #pg.rows and shown <= 5, "rows " .. k)
			for _, r in pg.rows do
				if string.find(r[2], "スマッシュ", 1, true) then smash = true end
				if string.find(r[2], "ダッシュ", 1, true) then dash = true end
				if string.find(r[2], "ゲージ", 1, true) then ult = true end
				if string.find(r[2], "クエスト", 1, true) then flow = true end
			end
		end
		assert(smash and dash and ult and flow, "missing topic")
		assert(heads["下段攻撃"] and heads["ガード"] and heads["空中の下わざ"], "guard and dive pages")
		-- 絵は ページごとに ちがう（使いまわさない）
		local used = {}
		for _, pg in T.pages do
			assert(string.match(pg.img, "^rbxassetid://%d+$") and not used[pg.img] and not pg.fit, "picture " .. pg.head)
			used[pg.img] = true
		end
		assert(heads["スマッシュ攻撃"] and heads["ダッシュ"] and heads["奥義ゲージ"] and heads["遊びかたのながれ"], "missing page")
		assert(T.next.Text == "すぐ遊ぶ ▶" or string.find(T.next.Text, "Play", 1, true), "last button " .. T.next.Text)
		ui.tutWin.Visible = false
	end)
	try("openRooms/create", function() ui:openRooms(); ui:openCreate(1) end)
	try("stage pick / invite", function()
		local SC = require(game:GetService("ReplicatedStorage").Shared.Config.StageConfig)
		local n = 0
		for _ in ui.stageCards do n += 1 end
		assert(n == #SC.List + 1, "cards " .. n)
		ui:_refreshCreatePeople({ { id = 5, name = "A", state = "free" }, { id = 6, name = "B", state = "match" }, { id = 7, name = "C", state = "room" } })
		local b = 0
		for _, c in ui.createPeople:GetChildren() do b += c:IsA("TextButton") and 1 or 0 end
		assert(b == 2 and not ui.createNoOne.Visible, "people " .. b)
		ui:_refreshCreatePeople({})
		assert(ui.createNoOne.Visible, "no one")
		ui:openInvite({ { id = 5, name = "A", state = "free" }, { id = 6, name = "B", state = "here" } })
		assert(ui.inviteWin.Visible and not ui.createWin.Visible and not ui.inviteNone.Visible, "invite win")
		local m = ui.mode
		ui.mode = "lobby"
		ui:showInvite({ roomId = 2, index = 2, stageName = "氷の城", count = 1, max = 4, fromId = 5, fromName = "A" })
		assert(ui.invited.root.Visible and ui.invited.room == 2, "invited card")
		ui.invited.root.Visible = false
		ui.mode = m
		ui:closeAll()
		assert(not ui.inviteWin.Visible, "closed")
	end)
	try("myRoom host", function() ui:setMyRoom({ id = 1, state = "Recruiting", count = 2, max = 4, stageName = "ランダム", bots = true, hostId = 1, canStart = true, members = { { id = 1, name = "Tester", host = true, ready = false }, { id = 2, name = "B", host = false, ready = true } } }) end)
	try("myRoom member", function() ui:setMyRoom({ id = 2, state = "Recruiting", count = 2, max = 4, stageName = "x", bots = false, hostId = 2, canStart = false, members = { { id = 2, name = "B", host = true, ready = false }, { id = 1, name = "Tester", host = false, ready = false } } }) end)
	try("myRoom inmatch", function() ui:setMyRoom({ id = 2, state = "InMatch", count = 2, max = 4, stageName = "x", bots = false, hostId = 2, canStart = false, members = {} }) end)
	try("myRoom nil", function() ui:setMyRoom(nil) end)
	try("job", function() ui:setJob("flame") end)
	try("shop", function() ui:openShop(); ui:refreshShop(); ui:setCoins(1234) end)
	try("diamond", function()
		local pr = ui.ctx.state.profile or {}
		ui.ctx.state.profile = pr
		local DC = require(Shared.Config.DiamondConfig)
		pr.Diamonds, pr.Daily = 5, DC.defaultDaily()
		ui.diamond:refresh()
		assert(ui.diamond.top.Text == "5", "top")
		local raidB, farmB = ui.raidWin:FindFirstChild("BuyRun", true), ui.farmWin:FindFirstChild("BuyRun", true)
		assert(raidB and farmB and not raidB.Visible and not farmB.Visible, "no buy while left")
		for _ = 1, 3 do DC.use(pr.Daily, "raid", os.time()) end
		ui.diamond:refresh()
		assert(raidB.Visible and not farmB.Visible and ui.diamond:left("raid") == 0, "buy shown")
		assert(#ui.diamond.packs == 4, "packs")
		ui.diamond:open()
		assert(ui.diaWin.Visible, "open")
		ui:closeAll()
		assert(not ui.diaWin.Visible, "close")
		pr.Diamonds, pr.Daily = nil, nil
		ui.diamond:refresh()
	end)
	try("avatar shop", function()
		local pr = ui.ctx.state.profile or {}
		ui.ctx.state.profile = pr
		local keep, oldCam, oldMode, oldFx = table.clone(pr), ui.ctx.cam, ui.mode, ui.ctx.fx
		ui.ctx.cam = {}
		ui.mode = "lobby"
		pr.Diamonds, pr.OwnedEvo, pr.EvoOn, pr.OwnedJobs = 10, {}, {}, { beast = true }
		local A = ui.avatar
		assert(#A.list == 23, "list " .. #A.list)
		ui:openShop()
		A:open("flame")
		assert(A:isOpen() and not ui.gui.Enabled and ui.ctx.cam.show, "open")
		assert(not ui.shopWin.Visible, "shop closed")
		assert(A.buy.Text == "300", "price " .. A.buy.Text)
		A:select("duck")
		assert(A.buy.Text == "600" and A.gift.Visible, "duck is sold for diamonds " .. A.buy.Text)
		A:select("onigiri")
		assert(A.buy.Text == "600" and A.gift.Visible, "onigiri is sold for diamonds " .. A.buy.Text)
		for id, job in { bee = "papillon", glass = "mirror", diva = "melody" } do
			A:select(id)
			assert(A.buy.Text == "600" and A.gift.Visible and A.job == job, id .. " is sold for diamonds " .. A.buy.Text)
		end
		A:select("moon")
		assert(A.buy.Text ~= "600" and not A.gift.Visible, "season skin is not sold")
		A:select("shadow")
		assert(A.buy.Text == "400" and A.job == "shadow", "select")
		A:_action() -- ダイヤが たりない → ダイヤの まど
		assert(not A:isOpen() and ui.gui.Enabled and ui.diaWin.Visible and ui.ctx.cam.show == nil, "to diamonds")
		assert(workspace:FindFirstChild("HA_Showcase") == nil, "cleanup")
		ui:closeAll()
		pr.Diamonds = 1000
		A:open("beast")
		A:_action()
		assert(A.ask.Visible, "ask")
		pr.OwnedEvo, pr.EvoOn = { beast = true }, { beast = true }
		ui:refreshEvo()
		assert(A.buy.Text == "ノーマルに戻す", "owned")
		assert(ui.jobCards.beast.evoBtn.Text == "進化中" and ui.jobCards.flame.evoBtn.Text == "進化を見る" and ui.jobCards.ice.evoBtn.Text == "進化を見る", "cards")
		for _, e in A.list do -- 11体 ぜんぶ 着せかえて、進化だけの エフェクトも 出す
			A:select(e.Id)
			assert(A.job == ((e :: any).Job or e.Id) and A.name.Text ~= "", "select " .. e.Id)
		end
		do -- フレンドに おくる
			local c, sentTo = ui.ctx, nil
			local g0, g1 = c.giftList, c.giftEvo
			c.giftList = function() return { ok = true, list = { { uid = "7", name = "Tomo", has = false }, { uid = "8", name = "Aki", has = true } } } end
			c.giftEvo = function(_, id, uid) sentTo = id .. uid; return { ok = true } end
			A:select("moon"); assert(not A.gift.Visible, "no gift for pass skin")
			A:select("flame"); assert(A.gift.Visible, "gift btn")
			A:_friends()
			assert(A.giftWin.Visible and #A.giftBtns == 2 and A.giftBtns[1].Text == "Tomo", "friends")
			A.giftTo = { uid = "7", name = "Tomo" }
			A:_give()
			assert(sentTo == "flame7" and not A.giftWin.Visible and not A.ask.Visible and A.giftTo == nil, "gift sent")
			c.giftList = function() return { ok = true, list = {} } end
			A:_friends(); assert(A.giftNote.Text ~= "", "nobody")
			c.giftList, c.giftEvo = g0, g1
		end
		assert(string.find(ui.diamond.rainBtn.Text, "30", 1, true), "own rain btn")
		A:select("beast")
		if A.model then
			for _, i in { 1, 2, 3, 4, 5 } do
				A.acting = false
				A:_perform({ A.moves[i][2] })
				task.wait(0.3)
			end
		end
		do -- 変身モード（奥義とは べつ）と 舞台の あかり
			local L = game:GetService("Lighting")
			assert(A.lit and L.Brightness < A.lit.b, "shop light is soft")
			local mu = function() return A.model and A.model:FindFirstChild("Mutation") end
			if A.model then
				A.acting = false
				A:_change()
				assert(A.full and A.fullBtn.Text == "変身を解く" and mu() and mu():GetAttribute("Full") == true, "full look")
				A.acting = false
				A:_perform({ A.moves[1][2] })
				task.wait(0.4)
				assert(mu() and mu():GetAttribute("Full") == true, "full stays while attacking")
				A:select("flame")
				assert(A.full and mu() and mu():GetAttribute("Full") == true, "full stays for next avatar")
				A:_change()
				assert(not A.full and A.fullBtn.Text == "変身" and not mu():GetAttribute("Full"), "back to gear")
			end
			local b0 = A.lit.b
			A:close()
			assert(not A.lit and math.abs(L.Brightness - b0) < 0.001, "light restored")
			A:open("beast")
		end
		ui:setMode("match")
		assert(not A:isOpen() and ui.gui.Enabled, "closed by match")
		ui:setMode("lobby")
		ui.ctx.cam, ui.mode, ui.ctx.fx = oldCam, oldMode, oldFx
		table.clear(pr)
		for k, v in keep do pr[k] = v end
		ui:refreshEvo()
	end)
	try("coin shop", function()
		local SC, GC = require(Shared.Config.ShopConfig), require(Shared.Config.GachaConfig)
		local pr, keep = ui.ctx.state.profile, table.clone(ui.ctx.state.profile)
		pr.Coins, pr.Gacha, pr.OwnedAuras, pr.OwnedNumbers = 1600, { Owned = {}, Equip = {} }, { none = true }, {}
		ui:openShop()
		local K = ui.koshop
		K:tick()
		assert(ui.shopPages.daily.Visible and #K.today == 3 and string.find(K.clock.Text, ":", 1, true), "daily page")
		assert(K.today[1].btn.Text == "3500" and K.today[2].btn.Text == "1200", "daily price")
		ui:_shopTab("ko")
		local a, b = K.cards.s_confetti, K.cards.s_gem
		assert(ui.shopPages.ko.Visible and a.btn.Text == "1000" and b.btn.Text == "3000" and a.btn.BackgroundColor3 ~= b.btn.BackgroundColor3, "ko price")
		for _, c in K.cards do assert(c.art.Image == GC and "" or string.find(c.art.Image, "rbxassetid", 1, true), "ko art") end
		pr.Gacha.Owned.s_gem = 1
		K:refresh(); assert(b.btn.Text == "つける", "owned")
		pr.Gacha.Equip.ko = "s_gem"
		K:refresh(); assert(b.btn.Text == "装備中", "on")
		table.clear(pr); for k, v in keep do pr[k] = v end
		ui:closeAll()
		assert(not ui:anyOpen(), "closed")
	end)
	try("story foes 3d faces", function()
		for _, j in JobConfig.List do assert(Art.Face3D[j.Id], "face " .. j.Id) end
		local keep, rest = __req("ArtLoad").list()
		assert(table.find(keep, require(Shared.Config.BossConfig).List[1].Face), "boss face preload")
	end)
	try("shop number tab", function()
		ui:openShop()
		ui:_shopTab("number")
		assert(ui.shopPages.number.Visible and not ui.shopPages.aura.Visible, "tab")
		local n = 0
		for _ in ui.numCards do n += 1 end
		assert(n == #CosmeticConfig.Numbers, "num cards")
		assert(ui.numCards.classic.btn.Text == "装備中", "classic default equipped")
		assert(ui.numCards.gold.btn.Text == "199", "gold via VIP")
		for _, sk in CosmeticConfig.Numbers do
			local l = Instance.new("TextLabel")
			Style.number(l, sk.Id, 0)
			Style.number(l, sk.Id, 180)
			assert(l:FindFirstChildOfClass("UIStroke"), "stroke " .. sk.Id)
		end
		for id, c in ui.shopCards do
			assert(c.art.Image ~= "", "aura art " .. id)
		end
		ui:_shopTab("aura")
		ui.shopWin.Visible = false
	end)
	try("aura art not clipped", function()
		local a = ui.shopCards.gold.art
		assert(a.Image ~= "" and a.ZIndex >= 2 and not a.Parent.ClipsDescendants and a.Rotation == 0, "aura art setup")
	end)
	try("hud number skin", function()
		local oldMode = ui.mode
		ui.mode = "match"
		ui:setFighters({ { id = 77, name = "N", job = "beast", pct = 30, meter = 0, stocks = 3, num = "burning" } })
		local c = ui.cards[77]
		local g = c and c.pct:FindFirstChild("NumGrad")
		local info = c and ("grad=%s en=%s c0=%s font=%s"):format(tostring(g ~= nil), tostring(g and g.Enabled), g and tostring(g.Color.Keypoints[1].Value) or "-", tostring(c.pct.Font)) or "nocard"
		local st = c and c.pct:FindFirstChildOfClass("UIStroke")
		local s1 = st and st.Color
		task.wait(0.25)
		local moved = st and st.Color ~= s1
		ui:setFighters({})
		ui.mode = oldMode
		assert(g and g.Enabled, info)
		assert(moved, "burning not animating on HUD")
	end)
	try("settings", function() ui:setMusic(false) end)
	try("label icon left of text", function()
		local sg = Instance.new("ScreenGui"); sg.Parent = workspace
		local l = Instance.new("TextLabel"); l.Size = UDim2.fromOffset(200, 36); l.Text = "BGM"; l.Parent = sg
		local ic = Style.icon(l, Art.UI.ic.music)
		task.wait(0.1)
		local pad = l:FindFirstChild("IcPad")
		local ok = ic and pad and ic.Position.X.Offset == -pad.PaddingLeft.Offset and pad.PaddingLeft.Offset > 0
		sg:Destroy()
		assert(ok, "icon overlaps text")
	end)
	try("screen shake setting", function()
		ui:setShake(false)
		assert(ui.shakeBtn.Text == "OFF", "btn")
		ui:setShake(true)
		local fx = ui.ctx.fx
		fx.shake = 1; fx.shakeOff = true
		local v = fx:takeShake(0.016)
		fx.shakeOff = false; fx.shake = 0
		assert(v == Vector3.zero, "shake while off")
	end)
	try("tutorial", function() ui:showTutorial() end)
	try("gate prompt", function() ui:closeAll(); ui:setGatePrompt(2); ui:setGatePrompt(nil) end)
	try("match mode", function()
		ui:setMode("match")
		ui:setTimer(180)
		ui:setFighters({
			{ id = 1, name = "Tester", job = "beast", pct = 42, meter = 100, stocks = 3, num = "rainbow" },
			{ id = -1, name = "🤖ゼータ", job = "flame", pct = 130, meter = 20, stocks = 2, bot = true, num = "burning" },
			{ id = -2, name = "🤖ミュウ", job = "magnet", pct = 0, meter = 0, stocks = 0, out = true, bot = true },
			{ id = -3, name = "🤖ガロン", job = "beast", pct = 0, meter = 0, stocks = 1, dead = true, bot = true },
		})
		ui:setFighters({ { id = 1, name = "Tester", job = "beast", pct = 60, meter = 100, stocks = 3 } })
	end)
	try("transition", function() ui:transition("研究所", 0.1); task.wait(0.8); assert(not ui.trans.gui.Enabled, "still on") end)
	try("story transition", function()
		ui:transition("目ざめ", 0.3, "beast"); task.wait(0.4)
		assert(ui.trans.art.Image == Art.Story.beast and ui.trans.char.Image == "", "story art")
		assert(ui.trans.chap.Text == "ビースト編", "chapter " .. ui.trans.chap.Text)
		task.wait(0.6); assert(not ui.trans.gui.Enabled, "still on")
		ui:transition("x", 0.05); assert(ui.trans.art.Image == Art.UI.loading and ui.trans.chap.Text == "", "reset")
		task.wait(0.6)
	end)
	try("story cover holds into countdown", function()
		ui:transitionCover("ビースト編 1. 目ざめ", "beast")
		assert(ui.trans.gui.Enabled and ui.trans.bg.BackgroundTransparency < 0.05, "cover not instant")
		task.wait(0.5)
		assert(ui.trans.gui.Enabled, "cover dropped early")
		ui:transition("ビースト編 1. 目ざめ", 0.2, "beast")
		assert(ui.trans.bg.BackgroundTransparency < 0.05, "cover flickered")
		task.wait(0.8); assert(not ui.trans.gui.Enabled, "cover still on")
		ui:transitionCover("y", "beast"); ui:transitionEnd(); task.wait(0.5)
		assert(not ui.trans.gui.Enabled, "cover end")
	end)
	try("timer full during countdown", function()
		local vis = ui.timer.Visible
		ui.timer.Visible = true
		ui:setTimer(240, 2)
		task.wait(1.1); ui:_tickTimer()
		local txt = ui.timerText.Text
		ui:setTimer(240)
		ui.timer.Visible = vis
		assert(txt == "4:00", "timer " .. txt)
	end)
	try("notice icon", function() ui:notice("hi", Art.UI.ic.star); assert(ui.toastIcon.Visible); ui:notice("plain"); assert(not ui.toastIcon.Visible) end)
	try("style icon toggle", function()
		local b = Style.button(ui.gui, "x", Color3.new(0, 1, 0), { Size = UDim2.fromOffset(200, 50) })
		Style.icon(b, Art.UI.ic.check); assert(b:FindFirstChild("Ic").Visible)
		Style.icon(b, nil); assert(not b:FindFirstChild("Ic").Visible)
		b:Destroy()
	end)
	try("ult freeze/release", function()
		ui:ultFreeze("magnet", 0.3); assert(ui.ultDim.Visible)
		ui:ultRelease("magnet")
		ctx.fx:ultFreeze(nil, "beast", 0.3)
	end)
	try("armor shatters", function()
		local Mut = require(Shared.Mutation)
		local r = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		r.HumanoidRootPart.Anchored = true
		r.Parent = workspace
		Mut.apply(r, "beast", true)
		ctx.fx:shed(r, "beast")
		assert(ctx.fx.folder:FindFirstChild("HA_Shed"), "no flash")
		Mut.apply(r, "beast") -- サーバーが さきに もどしても われる
		task.wait(JobConfig.Ult.Shed + 0.1)
		local a, b = 0, 0
		for _, d in ctx.fx.folder:GetChildren() do
			a += d.Name == "Shed" and 1 or 0
			b += d.Name == "ShedShard" and 1 or 0
		end
		assert(a >= 5 and b >= 60, "pieces " .. a .. " " .. b)
		task.wait(1.2)
		assert(not ctx.fx.folder:FindFirstChild("Shed") and not ctx.fx.folder:FindFirstChild("ShedShard"), "left over")
		ctx.fx:shed(nil, "beast")
		r:Destroy()
	end)
	try("ult ring", function()
		assert(ui.ultRings and #ui.ultRings >= 1, "no ring")
		ui:setMeter(50)
		local lit = 0
		for _, sg in ui.ultRings[1].segs do if sg.BackgroundTransparency == 0 then lit += 1 end end
		assert(lit == 15, "lit " .. lit)
		ui:setMeter(100); ui:setMeter(0)
	end)
	try("daily login and missions", function()
		local pr = ui.ctx.state.profile
		local oldMode, oldFx = ui.mode, ui.ctx.fx
		local calls = {}
		ui.mode = "lobby"
		ui.ctx.fx = { play = function() end }
		local oldClaim = ui.ctx.claimDaily
		ui.ctx.claimDaily = function(_, id) table.insert(calls, id) end
		pr.Stats = { Matches = 13, Wins = 1, KOs = 7 }
		pr.Mission = { Day = 20000, Base = { Matches = 10, KOs = 5, Wins = 1, Farm = 0, Raid = 0 }, Got = {}, Login = 2, LoginDay = 19999 }
		ui.quest.tab = 1
		ui:refreshQuests()
		local n = 0
		for _, c in ui.quest.list:GetChildren() do if c:IsA("GuiObject") and c.LayoutOrder < 0 then n += 1 end end
		assert(n == 5, "login + 4 missions " .. n)
		assert(ui.quest.badge.Visible, "badge")
		local D = ui.daily
		D:open()
		assert(ui.dailyWin.Visible and D.btn.Text == "もらう", "open")
		assert(D.cards[2].check.Visible and not D.cards[3].check.Visible, "day 3 is next")
		D:claim()
		assert(calls[1] == "login", "claim")
		pr.Mission.Login, pr.Mission.LoginDay = 7, 20000
		D:refresh()
		assert(D.btn.Text == "また明日" and D.cards[7].check.Visible and D.cards[1].check.Visible, "all seven")
		D:claim()
		assert(not ui.dailyWin.Visible and #calls == 1, "closes")
		pr.Tutorial, pr.Mission.LoginDay, D.shownDay = false, 0, 0
		D:_auto()
		assert(not ui.dailyWin.Visible, "wait for the tutorial")
		pr.Mission = nil
		ui.ctx.claimDaily = oldClaim
		ui.mode, ui.ctx.fx = oldMode, oldFx
		ui:closeAll()
	end)
	try("events", function()
		local E, pr = ui.event, ctx.state.profile
		local oldNow, oldMode, oldFx, oldClaim = E.now, ui.mode, ui.ctx.fx, ui.ctx.claimDaily
		local function jst(y, m, d) return DateTime.fromUniversalTime(y, m, d, 1).UnixTimestamp - 9 * 3600 end
		local EVC = require(game:GetService("ReplicatedStorage").Shared.Config.EventConfig)
		local was = EVC.Enabled
		EVC.Enabled = true
		local t, calls = jst(2026, 12, 23), {}
		E.now = function() return t end
		ui.mode, ui.ctx.fx = "lobby", { play = function() end }
		ui.ctx.claimDaily = function(_, id) table.insert(calls, id); pr.NewYear = { Y = 2027, Got = { ["1"] = true } } end
		pr.NewYear = nil
		E:tick()
		assert(not E.nyChip.b.Visible and not E.wkChip.b.Visible and not E.deco, "plain day")
		t = jst(2026, 12, 26); E:tick()
		assert(E.nyChip.b.Visible and E.wkChip.b.Visible and not E.deco, "soon + weekend")
		E:open(); assert(E.win.Visible and E.btn.Text == "1月1日から", "not yet " .. E.btn.Text)
		E:claim(); assert(not E.win.Visible and #calls == 0, "nothing to claim")
		t = jst(2027, 1, 1); E:tick()
		assert(E.deco and E.deco.Parent == workspace and E.nyChip.dot.Visible and not E.wkChip.b.Visible, "new year")
		for _, d in E.deco:GetDescendants() do if d:IsA("BasePart") then assert(d.Anchored and not d.CanCollide and not d.CanQuery and not d.CanTouch, "deco is only a picture") end end
		E:open(); assert(E.btn.Text == "もらう", "claim button")
		E:claim(); assert(calls[1] == "newyear" and E.cards[1].check.Visible and E.btn.Text == "また明日", "claimed")
		ui.dailyWin.Visible = false; ui:open(ui.dailyWin); assert(not E.win.Visible, "one window")
		t = jst(2027, 1, 3); E:refresh(); assert(E.btn.Text == "もらう" and E.cards[2].pic.ImageTransparency > 0.6, "missed day")
		t = jst(2027, 1, 4); E:tick(); assert(not E.deco and not E.nyChip.b.Visible and not workspace:FindFirstChild("NewYearDeco"), "over")
		local t9 = t; EVC.Enabled = false; t = jst(2027, 1, 2); E:tick(); assert(not E.deco and not E.nyChip.b.Visible and not E.wkChip.b.Visible, "switched off"); EVC.Enabled = was; t = t9
		E.test = true; E:tick(); assert(E.deco and E.wkChip.b.Visible, "preview"); E.test = false; E:tick(); assert(not E.deco, "preview off")
		pr.NewYear = nil
		E.now, ui.mode, ui.ctx.fx, ui.ctx.claimDaily = oldNow, oldMode, oldFx, oldClaim
		ui:closeAll()
	end)
	try("quests panel", function()
		ctx.state.profile.Stats = { Matches = 3, Wins = 1, KOs = 0 }
		ctx.state.profile.Quests = { Matches1 = true }
		ctx.state.profile.Story = { beast = 1 }
		ctx.state.profile.OwnedJobs = { beast = true, flame = true, magnet = true }
		ui:refreshQuests()
		local n = 0
		for _, c in ui.quest.list:GetChildren() do if c:IsA("Frame") then n += 1 end end
		assert(n == 5, "rows " .. n)
		ui.quest.tab = 2; ui:refreshQuests()
		ui.setQuestOpen(false); assert(ui.quest.mini.Visible and ui.quest.badge.Visible, "badge")
		ui.setQuestOpen(true); ui.quest.tab = 1
	end)
	try("menu toggle", function() ui.setMenuOpen(true); assert(ui.phone.Visible and ui.menuItems.Visible); ui.setMenuOpen(false); assert(not ui.menuItems.Visible and not ui.phone.Visible) end)
	try("phone apps", function()
		ui:setMode("lobby")
		ui.setMenuOpen(true)
		local n = 0
		for _, c in ui.menuItems:GetChildren() do
			if c:IsA("Frame") then n += 1 end
		end
		assert(n == 8, "apps " .. n)
		assert(ui.rankBadge:IsDescendantOf(ui.phone), "rank in phone")
		assert(ui.battle.quick:IsDescendantOf(ui.battle.panel) and ui.phoneQuickSub:IsDescendantOf(ui.battle.quick), "quick in the battle panel")
		ui:setMode("match")
		assert(not ui.phone.Visible, "phone should close in match")
		ui:setMode("lobby")
		ui:setNewbie(false)
		ui:setQuickQueue({ inQueue = false })
		assert(not ui.quickBtn.Visible, "big quick button only for newbies")
		ui:setNewbie(true)
		assert(ui.quickBtn.Visible, "newbie sees quick button")
		ui:setNewbie(false)
	end)
	try("menu hides with window", function()
		ui:setMode("lobby"); ui:open(ui.shopWin); assert(not ui.menu.Visible, "menu shown"); ui:closeAll(); assert(ui.menu.Visible, "menu hidden")
	end)
	try("emote panel + stamp", function()
		assert(ui.emotePanel, "no panel")
		local m = Instance.new("Model"); local h = Instance.new("Part"); h.Name = "Head"; h.Parent = m; m.Parent = workspace
		ui:showStamp(m, "s_gg"); assert(h:FindFirstChild("HA_Stamp"), "no stamp")
		task.wait(2.6); assert(not h:FindFirstChild("HA_Stamp"), "stamp stays")
		m:Destroy()
	end)
	try("create room: mode first, then size", function()
		local Z = ui.createSizes
		ui.createOpt.mode = "multi"
		for _, fn in ui.createRefresh do fn() end
		assert(Z.multi.Visible and not Z.team.Visible, "multi sizes")
		local n = 0
		for _, c in Z.multi:GetChildren() do if c:IsA("GuiButton") then n += 1 end end
		assert(n == 3, "multi has 3 " .. n)
		ui.createOpt.mode = "team"
		for _, fn in ui.createRefresh do fn() end
		assert(Z.team.Visible and not Z.multi.Visible and ui.createOpt.tmax == 4, "team size")
		ui.createOpt.mode = "giant"
		for _, fn in ui.createRefresh do fn() end
		assert(Z.giant.Visible and not Z.team.Visible and not Z.multi.Visible, "giant size")
		ui.createOpt.mode = "multi"
		for _, fn in ui.createRefresh do fn() end
	end)
	try("story ui", function()
		ui:setOwnedJobs({ beast = true, flame = true, magnet = true })
		ui:setStory({ beast = 2 })
		ui:openStory(); assert(ui.storyWin.Visible)
		ui:_showChapter("beast")
		assert((ui.storyNodes[1].star[1].Image == Art.UI.res.star) and not (ui.storyNodes[3].star[1].Image == Art.UI.res.star))
		ui:_pickStage(5) -- locked
		assert(ui.storyWin.Visible, "locked stage opened")
		local went = false
		ui:talkShow("beast", "3. test", { { Who = "あなた", Text = "テスト" }, { Who = "Dr.ヌル", Text = "ふはは" } }, true, function() went = true end)
		ui:_talkNext(); ui:_talkNext(); ui:_talkNext()
		assert(ui.talk.go.Visible, "no fight button")
		assert(ui.talk.scene.Visible and ui.talk.scene.Image ~= "", "talk scene bg")
		ui.talk.root.Visible = false
		ui:storyAfter({ chapter = "beast", stage = 3, won = true, first = true, coins = 80, unlock = "plant", line = "あなた「やった」" })
		for _ = 1, 8 do ui:_talkNext() end
		assert(ui.unlockUi.root.Visible, "no unlock")
		ui.unlockUi.root.Visible = false
		ui:storyAfter({ chapter = "flame", stage = 1, won = false })
		for _ = 1, 4 do ui:_talkNext() end
		ui:closeAll()
	end)
	local StoryCfg = require(Shared.Config.StoryConfig)
	try("moon chapter", function()
		local keep, keepCh = ui.ownedJobs, ui.storyChapter
		ui.ownedJobs = { beast = true }
		ui:setStory({ moon = 2 }, {}, {})
		ui:openStory()
		local open = StoryCfg.canPlay(StoryCfg.get("moon"), {})
		assert(ui.storyTabs.moon.btn.Visible == open, "moon tab")
		if open then
			ui.storySel = nil
			ui:_showChapter("moon")
			assert(ui.storyNodes[5].btn.Visible and not ui.storyNodes[6].btn.Visible and ui.storyNodes[5].btn.Position.X.Scale > 0.92, "five nodes")
			assert(ui.storySel == 3 and ui.storyNodes[3].rwText.Text == "+8", "sel " .. tostring(ui.storySel))
			assert(string.find(ui.storyTabs.moon.prog.Text, "5"), "of five")
			ui:talkShow("moon", nil, StoryCfg.get("moon").Stages[5].Lines, true)
			assert(string.find(ui.talk.face.Image, "82559752389849"), "boss face")
			ui:_talkNext(); ui:_talkNext()
			assert(ui.talk.face.Image == Art.SkinFace.moon, "my face")
			ui.talk.root.Visible = false
			ui:storyResult({ chapter = "moon", stage = 5, won = true, first = true, diamonds = 17, pass = 60 })
			ui.res.at = 0; ui.res:skip()
			assert(ui.res.chipList[1].t.Text == "+17" and ui.res.chipList[2].t.Text == "+60", "pass points")
			ui.res:hide()
			ui:_showChapter("beast")
			assert(ui.storyNodes[7].btn.Visible and ui.storyNodes[7].btn.Position.X.Scale > 0.92, "seven nodes")
		end
		ui.ownedJobs = keep; ui.storyChapter = keepCh; ui.storySel = nil
		ui:setStory({ beast = 2 }, {}, {}); ui:closeAll()
	end)
	try("friend chapters locked until recruited", function()
		local keep, keepCh = ui.ownedJobs, ui.storyChapter
		local function own(t) ui.ownedJobs = t; ui:openStory() end
		own({ beast = true })
		local pl, gx = ui.storyTabs.plant, ui.storyTabs.galaxy
		assert(pl.btn.Visible and pl.lock.Visible and not pl.bar.Visible, "plant should show locked")
		assert(not gx.btn.Visible, "galaxy hidden")
		assert(not ui.storyTabs.beast.lock.Visible, "beast open")
		ui.storyChapter = "plant"; ui:openStory()
		assert(ui.storyChapter == "beast", "locked chapter shown " .. tostring(ui.storyChapter))
		own({ beast = true, plant = true, galaxy = true })
		assert(not pl.lock.Visible and pl.bar.Visible and gx.btn.Visible, "plant opens")
		for _, id in { "plant", "rock", "ice", "volt", "slime", "wind" } do
			ui:_showChapter(id)
			assert(ui.storyChapter == id and ui.storyNodes[3].rw.Visible and ui.storyNodes[3].rwText.Text == "+5" and ui.storyNodes[3].rwImg.Image == Art.Dia.one, "chapter " .. id)
			for i = 1, 7 do ui:_selectStage(i, true) end
		end
		ui.ownedJobs = keep; ui.storyChapter = keepCh; ui.storySel = nil; ui:openStory()
	end)
	try("story difficulty", function()
		ui:setStory({ beast = 3 }, { beast = 1 }, {})
		ui:openStory()
		ui:_showChapter("beast")
		assert(ui:_stageOpen("beast", 4), "normal 4")
		ui.storyDiff = 2
		assert(ui:_stageOpen("beast", 2) and not ui:_stageOpen("beast", 5), "hard lock")
		assert(ui:_lockText("beast", 5) ~= "", "lock text")
		ui.storyDiff = 1
		ui:setStory({ beast = 3 }, {}, {})
		ui:closeAll()
	end)
	try("test play", function() -- 一覧の カード → 練習部屋 → もどると 一覧
		local old, args = ui.ctx.practice, nil
		ui.ctx.practice = function(_, on, id) args = { on, id }; return { ok = true } end
		ui:setMode("lobby")
		ui:open(ui.typeWin)
		for id, c in ui.jobCards do
			local jc: any = JobConfig.get(id)
			local t = c.btn and c.btn:FindFirstChild("Test")
			assert(not c.btn or jc.Soon or (t and t.ZIndex > c.lock.ZIndex), "test btn " .. id)
		end
		ui:testPlay("ice")
		assert(args and args[1] == true and args[2] == "ice" and not ui.typeWin.Visible and ui.testJob == "ice", "test play call")
		ui:setMode("match"); ui:setPractice(true)
		ui:setMode("lobby")
		task.wait(1)
		assert(ui.typeWin.Visible and ui.testJob == nil, "list comes back")
		ui.typeWin.Visible = false
		ui.ctx.practice = old
	end)
	try("practice ui", function()
		ui:setMode("match")
		ui:setPractice(true)
		assert(ui.practice.root.Visible and not ui.timer.Visible and ui.quitBtn.Visible, "practice hud")
		ui.typeWin.Visible = true; ui:_syncHud(); assert(not ui.quitBtn.Visible, "quit under window")
		ui.typeWin.Visible = false; ui:_syncHud(); assert(ui.quitBtn.Visible, "quit comes back")
		ui.practice:hit(8); ui.practice:hit(9)
		assert(ui.practice.hits == 2 and ui.practice.bestDmg == 17, "record")
		ui:setMode("lobby")
		assert(not ui.practice.root.Visible and not ui.practice.on, "practice stays")
		ui:setGatePrompt(-4); assert(ui.gatePrompt.Visible and ui.gateKind == "practice"); ui:setGatePrompt(nil)
		-- チュートリアル
		local t = ui.tutorial
		t.pending = true
		ui:setMode("match"); ui:setPractice(true)
		assert(t.on and t.step == 1 and t.root.Visible and not ui.practice.root.Visible, "tutorial start")
		for i, st in t.Steps do
			t.step = i; t:_show()
			assert(t.text.Text == st.text and not t.last.Visible, "tutorial step " .. i)
			if st.count then
				for _ = 1, st.count do t:event(st.id == "ko" and "ko" or "hit") end
				t:tick(0.1); assert(t.okAt and t.okMark.Visible, "tutorial count " .. st.id)
			end
		end
		t.step = #t.Steps + 1; t:_show()
		assert(t.last.Visible and not t.skip.Visible, "tutorial end")
		ui:setMode("lobby"); assert(not t.on and not t.root.Visible, "tutorial stop")
	end)
	try("big/notice/feed", function()
		ui:bigText("FIGHT!"); ui:notice("hello"); ui:error("NO_COINS")
		ui:feedKO({ name = "A", byName = "B" }); ui:feedKO({ name = "A" })
	end)
	try("results", function()
		ui:showResults({ myId = 1, why = "last", stageName = "研究所", rows = {
			{ rank = 1, id = 1, name = "Tester", job = "beast", kos = 3, falls = 0, coins = 55 },
			{ rank = 2, id = -1, name = "Z", job = "flame", kos = 1, falls = 3, bot = true, coins = 0 },
			{ rank = 3, id = 2, name = "B", job = "magnet", kos = 0, falls = 3, coins = 10 },
		} })
	end)
	try("win/lose/signature poses exist for all", function()
		local PS = Pose._showDefs
		for _, j in JobConfig.List do
			for _, k in PS.KINDS do
				local d = PS.find(j.Id, nil, k)
				assert(d and #d.keys > 1, j.Id .. " " .. k)
			end
		end
		for th, j in { duck = "beast", onigiri = "rock", moon = "shadow", shadow = "shadow" } do
			assert(PS.find(j, th, "lose") ~= PS.find(j, nil, "lose"), th)
		end
		for th, j in { bee = "papillon", glass = "mirror", diva = "melody" } do
			assert(PS.find(j, th, "win") ~= PS.find(j, nil, "win") and PS.find(j, th, "lose") == PS.find(j, nil, "lose"), th)
		end
		for _, d in PS.DEF do
			for _, s in d.se or {} do
				assert(require(Shared.Snd).Sfx[s[2]], "sound " .. tostring(s[2]))
			end
		end
	end)
	try("replay", function()
		local Replay = __req("Replay")
		local rig = workspace:FindFirstChild("HA_RepRig") or Instance.new("Model")
		local rp = Replay.new({}, ui)
		assert(rp:span(10) == nil, "nothing to show")
		for i = 1, 100 do table.insert(rp.frames, { t = i / 30, c = {} }) end
		rp.ko = { t = 3, i = { id = 7 } }
		rp.events = { { t = 1.0, k = "hit", i = { victim = 7 } }, { t = 2.2, k = "hit", i = { victim = 7 } }, { t = 2.6, k = "hit", i = { victim = 8 } } }
		local a, h, b = rp:span(4)
		assert(math.abs(a - 1.45) < .02 and h == 2.2 and math.abs(b - 3.3) < .01, "span")
		assert(rp:span(9) == nil, "old KO is not replayed")
		assert(Replay.rate(h, h, b) < Replay.rate(a, h, b), "slow at impact")
		local len = 0
		local t = a
		while t < b do t += Replay.rate(t, h, b) / 60 len += 1 / 60 end
		assert(len > 2 and len < 6, "length " .. len)
		local called = 0
		rp.off = true
		rp:play(nil, function() called += 1 end)
		assert(called == 1, "always continues")
		rig:Destroy()
	end)
	try("replay with real rigs", function()
		local Replay = __req("Replay")
		local ms = {}
		for i = 1, 2 do
			local r = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
			r.Parent = workspace
			r.HumanoidRootPart.Anchored = true
			r:PivotTo(CFrame.new(i * 8, 300, 0))
			ms[i] = r
		end
		local sent = {}
		local fk = setmetatable({}, { __index = function(_, k) return function() sent[k] = (sent[k] or 0) + 1 end end })
		local cam = { modelOf = function(_, id) return ms[id] end }
		local rp = Replay.new({ cam = cam, fx = fk, state = { fighters = { { id = 1 }, { id = 2 } } } }, ui)
		rp.tick = game:GetService("RunService").Heartbeat
		local t0 = os.clock()
		for i = 0, 60 do
			ms[2]:PivotTo(CFrame.new(16 + math.max(0, i - 30) * 1.5, 300, 0))
			local j = ms[1].RightUpperArm:FindFirstChildWhichIsA("Motor6D") or ms[1].RightUpperArm:FindFirstChildWhichIsA("AnimationConstraint")
			j.Transform = CFrame.Angles(i / 60, 0, 0)
			rp:record({ { id = 1 }, { id = 2 } }, function(id) return ms[id] end, t0 - 2 + i / 30)
		end
		rp.events = { { t = t0 - 1.2, k = "swing", i = { id = 1, job = "beast", key = "side", facing = 1 } }, { t = t0 - 1, k = "hit", i = { victim = 2, attacker = 1, heavy = true, pos = Vector3.new(16, 300, 0) } } }
		rp:onKO({ id = 2, by = 1, name = "B", byName = "A", pos = Vector3.new(60, 300, 0), center = Vector3.new(0, 300, 0) })
		rp.ko.t = t0 - 0.05
		local done = 0
		local started = rp:play({ X = 88, Top = 95, Bottom = -45 }, function() done += 1 end)
		assert(started and rp.playing and rp.gui.root.Visible, "plays")
		local gh = workspace:FindFirstChild("HA_Replay")
		assert(gh and #gh:GetChildren() == 2 and ms[1].Head.LocalTransparencyModifier == 1, "ghosts")
		local minX, maxX = math.huge, 0
		local lim = os.clock() + 9
		local g2 = nil
		repeat
			task.wait()
			assert(done > 0 or cam.film and typeof(cam.film(1 / 60)) == "CFrame", "camera")
			for _, g in gh:GetChildren() do
				local x = g.HumanoidRootPart.Position.X
				if x > 12 then minX, maxX = math.min(minX, x), math.max(maxX, x) end
			end
		until done > 0 or os.clock() > lim
		assert(done == 1 and not rp.playing, "ends once")
		assert(minX < 17 and maxX > 40, "victim flies " .. minX .. " " .. maxX)
		assert(sent.swing == 1 and sent.hit == 1 and sent.ko == 1, "effects")
		assert(cam.film == nil and not workspace:FindFirstChild("HA_Replay") and ms[1].Head.LocalTransparencyModifier == 0 and #rp.frames == 0, "cleans up")
		for _, m in ms do m:Destroy() end
	end)
	try("clan window", function()
		local cu = ui.week.clan
		cu:fill({ top = {}, near = {} })
		assert(cu.find.Visible and not cu.mine.Visible, "find page")
		cu:_show("make")
		cu:fill({ top = {}, near = {} })
		assert(cu.make.Visible, "keeps make page")
		cu:fill({ mine = { id = "K7PXR2", name = "A", emb = "beast", col = 4, n = 2, pts = 9, place = 1, owner = ui.ctx.myId, members = { { id = ui.ctx.myId, name = "Me", pts = 9 }, { id = 5, name = "B", pts = 0 } } }, games = 9, ends = 999, top = { { id = "K7PXR2", name = "A", emb = "beast", col = 4, n = 2, pts = 9, place = 1 } } })
		assert(cu.mine.Visible and cu.name.Text == "A", "mine page")
		ui.week:tab(2)
		assert(ui.week.clanPane.Visible and not ui.week.pane.Visible and not ui.week.season.Visible, "tab")
		ui.week:tab(1)
	end)
	try("mastery", function()
		ui.ctx.state.profile = ui.ctx.state.profile or {}
		local was = ui.ctx.state.profile.Mastery
		ui.ctx.state.profile.Mastery = { XP = { beast = 510 }, Title = { Job = "beast", Lv = 3 }, Color = {} }
		ui.mastery:open("beast")
		assert(ui.mastery.win.Visible and ui.mastery.lv.Text == "Lv.5" and ui.jobCards.beast.mastery.Text == "Lv.5" and ui.jobCards.flame.mastery.Text == "Lv.1", "mastery level")
		assert(#ui.mastery.rows == 11, "rows " .. #ui.mastery.rows)
		local on = 0
		for _, r in ui.mastery.rows do on += r.on and 1 or 0 end
		assert(on == 1 and ui.mastery.rows[2].text.Text == "ビースト使い", "mastery title on")
		ui.mastery:open("oni")
		assert(ui.mastery.lv.Text == "Lv.1", "other type")
		ui.ctx.state.profile.Mastery = was
		ui:closeAll()
		assert(not ui.mastery.win.Visible, "mastery closes")
	end)
	try("guide", function()
		local pr, G, calls = ui.ctx.state.profile, ui.guide, {}
		local keep = table.clone(pr)
		ui:closeAll(); ui:setMode("lobby")
		pr.Guide, pr.GuideJob = 3, "flame"
		G.live, G.shown, G.last = true, 2, 2
		ui.ctx.quickPlay = function() table.insert(calls, "quick") return { ok = true } end
		G:refresh()
		assert(G.chip.Visible and G.count.Text == "3/7" and G:active(), "chip")
		task.wait(0.8)
		assert(G.win.Visible and G.shown == 3 and not G.got.Visible, "popup by itself")
		assert(not G.chip.Visible, "chip hides behind the window")
		G.last, pr.Guide = 3, 4
		G:open(true); assert(G.got.Visible and string.find(G.gotText.Text, "100"), "reward shown")
		pr.Guide = 2; G:open(true)
		assert(#G.list == 2 and G.rows[3].frame.Visible and not G.later.Visible, "manual first")
		for n = 1, 8 do pr.Guide = n; G:open(); assert(G.pic.Image ~= "" and G.head.Text ~= "", "page " .. n) end
		assert(G.go.Text == "OK", "end")
		ui:closeAll(); assert(not G.win.Visible, "closes")
		pr.Guide = nil; G:refresh(); assert(not G.chip.Visible and not G:active(), "old players: nothing")
		G.live = false
		table.clear(pr); for k, v in keep do pr[k] = v end
	end)
	try("intro", function()
		local I, got = ui.intro, nil
		task.spawn(function() I:play(function(j) got = j end) end)
		I.skipping = true
		local t0 = os.clock()
		while not I.card.Visible and os.clock() - t0 < 8 do task.wait(0.1) end
		assert(I.card.Visible and I.zones[1].btn.Visible, "pick screen")
		assert(I.voice and I.voice.PlaybackRegion.Min > 15 and I.loops.hum and I.loops.score, "voice and music")
		I:choose(1); assert(I.cardName.Text == "ビースト", "name")
		I.chosen = "beast"
		task.wait(0.3); I.skipping = true
		t0 = os.clock()
		while I.on and os.clock() - t0 < 5 do task.wait(0.1) end
		task.wait(1)
		local left = 0
		for _, s in game:GetService("SoundService"):GetChildren() do if string.sub(s.Name, 1, 6) == "Intro_" then left += 1 end end
		assert(left == 0 and not I.voice, "sounds left " .. left)
		assert(got == "beast" and not I.on and not I.gui.Enabled, "done " .. tostring(got))
	end)
	try("story tutorial", function()
		local t = ui.tutorial
		ui:setMode("match")
		t:startFight()
		assert(t.on and t.fight and #t.list == 5 and t.root.Visible and not t.dots[6].Visible, "start")
		t.step = 3; t:_show()
		for _ = 1, 3 do t:event("hit") end
		t:tick(0.1); assert(t.okAt, "three hits")
		t.step = 6; t:_show(); assert(not t.on and not t.root.Visible, "ends quietly")
		ui:setMode("lobby")
	end)
	try("top menu", function()
		task.spawn(function() __req("Loading") end)
		task.wait(0.3)
		local g = __PG:FindFirstChild("HA_Loading")
		assert(g and g:FindFirstChildWhichIsA("ImageButton", true), "menu")
		g:Destroy()
	end)
	try("season pass", function()
		local pr = ui.ctx.state.profile
		local keep, calls, oldCam = table.clone(pr), {}, ui.ctx.cam
		ui.ctx.cam = {}
		local SP = require(game:GetService("ReplicatedStorage").Shared.Config.SeasonPassConfig)
		local U = ui.pass
		ui:closeAll()
		ui:setMode("lobby")
		pr.Pass, pr.Skins, pr.SkinOn, pr.Diamonds = SP.defaultState(), {}, {}, 10
		U:refresh()
		assert(not U.btn.Parent.Visible, "hidden without a season")
		pr.Pass.Season, pr.Pass.Xp = SP.Seasons[1].Id, 450
		ui.ctx.passClaim = function(_, lane, i) table.insert(calls, lane .. i) if lane ~= "all" then pr.Pass.Got[lane .. i] = true end return { ok = true } end
		ui.ctx.passBuy = function() table.insert(calls, "buy") pr.Pass.Paid = true return { ok = true } end
		U:open()
		assert(U.win.Visible and U.btn.Parent.Visible and U.lv.Text == "5" and U.dot.Visible, "open")
		assert(#U.cards == SP.Max * 2, "cards " .. #U.cards)
		assert(U.buy.Text == "500", "price")
		U:_buy()
		assert(not U.win.Visible and ui.diaWin.Visible and #calls == 0, "to diamonds")
		pr.Diamonds = 900
		U:open()
		U:_buy()
		assert(U.ask.Visible and #calls == 0, "ask first")
		pr.Pass.Paid = true
		U:refresh()
		assert(U.buy.Text == "購入済み", "bought")
		for _, c in U.cards do if c.reward then U:_tap(c) end end
		assert(#calls > 3 and U.dotText.Text == "0", "claimed " .. #calls)
		U:_claim("all", 0)
		assert(calls[#calls] == "all0", "claim all")
		-- タイプの カード：ノーマル → 月影 → ノーマル
		pr.OwnedEvo, pr.EvoOn, pr.Skins, pr.SkinOn = { shadow = true }, {}, { moon = true }, { shadow = "moon" }
		ui:refreshEvo()
		assert(ui.jobCards.shadow.evoBtn.Text == "月影", "card")
		local ArtT = require(game:GetService("ReplicatedStorage").Shared.Art)
		local EvoC = require(game:GetService("ReplicatedStorage").Shared.Config.EvoConfig)
		assert(ui.jobArt.shadow.Image == ArtT.Skin.moon and ui.jobArt.beast.Image == (ArtT.Char.beast), "card picture follows the look")
		assert(ArtT.look("beast", false) == ArtT.Char.beast and ArtT.look("beast", true) == (ArtT.Evo.beast or ArtT.Char.beast) and ArtT.look("shadow", "moong") == ArtT.Skin.moong, "look")
		for _, e in EvoC.List do assert(ArtT.Evo[e.Id] and ArtT.look(e.Id, true) ~= ArtT.look(e.Id, false), "evo picture " .. e.Id) end
		ui.avatar:open("moon")
		assert(ui.avatar.job == "shadow" and ui.avatar.buy.Text == "ノーマルに戻す" and ui.avatar:_look() == "moon", "avatar skin")
		ui.avatar:select("moong")
		assert(ui.avatar.buy.Text == "シーズンパスを見る", "locked skin")
		ui.avatar:_action()
		assert(not ui.avatar:isOpen() and U.win.Visible, "back to pass")
		ui:closeAll()
		assert(not U.win.Visible, "closes")
		ui.ctx.cam = oldCam
		table.clear(pr)
		for k, v in keep do pr[k] = v end
	end)
	try("2v2", function()
		ui:setMyRoom({ id = 1, state = "Recruiting", count = 2, max = 4, team = true, stageName = "x", bots = true, hostId = 1, canStart = false, members = { { id = 1, name = "T", host = true, team = 1 }, { id = 2, name = "B", team = 2 } } })
		assert(ui.mySlots[1].name.Text == "T" and ui.mySlots[3].name.Text == "B" and ui.myTeam == 1, "team seats")
		assert(ui.mySlots[4].name.Text ~= ui.mySlots[2].name.Text, "other side can be tapped")
		ui:setMyRoom(nil)
		ui:setMode("match")
		ui:setFighters({ { id = 1, name = "T", job = "beast", pct = 0, stocks = 3, meter = 0, team = "red" }, { id = 2, name = "B", job = "flame", pct = 0, stocks = 3, meter = 0, team = "blue" } })
		assert(ui.cards[1].slot == 1 and ui.cards[2].slot == 2, "team card colour")
		ui:showResults({ myId = 1, winTeam = "blue", rows = { { rank = 1, team = "blue", id = 2, name = "B", job = "flame", kos = 1, falls = 0, coins = 5 }, { rank = 2, team = "red", id = 1, name = "T", job = "beast", kos = 0, falls = 3, coins = 5 } } })
		assert(ui.resTitle.Text == "YOU LOSE" and ui.res.ribbon.Image == Art.UI.res.riblose and ui.res.wings[1].img.Image == "", "team lose")
		ui:setMode("lobby")
	end)
	try("result show", function()
		ui:setMode("match")
		local R, said = ui.res, false
		local rows = { { rank = 1, id = 1, name = "Tester", job = "oni", kos = 3, falls = 0, coins = 55, combo = 6, bp = 12 }, { rank = 2, id = 2, name = "B", job = "flame", kos = 1, falls = 3, coins = 5 }, { rank = 3, id = 3, name = "C", job = "rock", kos = 0, falls = 3, coins = 5 } }
		ui:showResults({ myId = 1, why = "last", stageName = "研究所", rows = rows })
		assert(R.root.Visible and not ui.hud.Visible and ui.resTitle.Text == "YOU WIN!", "win")
		assert(R.wings[1].img.Image == Art.UI.res.wingl and R.wings[1].img.ImageTransparency == 1 and not R.stars[1].on.Visible, "starts folded")
		R:skip()
		assert(R.tok, "no skip right away")
		task.wait(3.6)
		assert(not R.tok and R.stars[3].on.Visible and R.wings[2].hinge.Rotation == 0 and R.wings[2].img.ImageTransparency == 0, "ends open")
		assert(R.chipList[1].t.Text == "6 COMBO" and R.chipList[2].t.Text == "+12 BP" and R.chipList[3].t.Text == "+55", "chips")
		assert(R.panel.Position.X.Offset == -30 and not R.againBtn.Visible, "panel in")
		-- 2位は 銀・星 2つ、さいごの 順位は 負けの リボン
		ui:showResults({ myId = 2, rows = rows })
		R.at = 0; R:skip()
		assert(ui.resTitle.Text == "2nd PLACE" and R.wings[2].img.Image == Art.UI.res.wings and R.stars[2].on.Visible and not R.stars[3].on.Visible, "silver")
		ui:showResults({ myId = 3, rows = rows })
		assert(R.ribbon.Image == Art.UI.res.riblose and R.crown.Image == "", "last place")
		-- ストーリー：負けたら もう一度、星と ランク
		ui:storyResult({ chapter = "beast", stage = 2, won = false, kos = 1, falls = 3, time = 75 })
		assert(R.againBtn.Visible and not R.gradeShown, "again")
		ui:storyResult({ chapter = "beast", stage = 2, won = true, first = true, stars = 2, kos = 3, falls = 1, time = 75, diamonds = 2 })
		R.at = 0; R:skip()
		assert(not R.againBtn.Visible and R.gradeText.Text == "A" and R.grade.Visible and R.stars[2].on.Visible and not R.stars[3].on.Visible, "two stars")
		ui:setMode("lobby")
		assert(not R.root.Visible and ui.hud.Visible and R.o == nil, "closes in the lobby")
	end)
	try("story stars on the stage buttons", function()
		local pr = ui.ctx.state.profile
		local was = pr.Stars
		pr.Stars = { beast1 = "3200000" }
		ui:setStory({ beast = 3 }, {}, {})
		ui:openStory(); ui:_showChapter("beast")
		local function n(i) local k = 0 for _, st in ui.storyNodes[i].star do k += st.Image == Art.UI.res.star and 1 or 0 end return k end
		assert(n(1) == 3 and n(2) == 2 and n(3) == 1 and n(4) == 0, "stars " .. n(1) .. n(2) .. n(3) .. n(4))
		pr.Stars = was
		ui:setStory({}, {}, {}); ui:closeAll()
	end)
	try("right buttons are one size", function()
		local p, a, b = ui.menu.PhoneBtn, ui.avatarBtn, ui.pet.btn
		assert(p.Size.X.Offset == 66 and a.Size.X.Offset == 66 and b.Size.X.Offset == 66, "same width")
		assert(p.Position.X.Offset == 0 and a.Position.X.Offset == 0 and b.Position.X.Offset == 0, "one column")
		assert(ui.pass.btn:IsDescendantOf(ui.phone) and ui.pass.dot:IsDescendantOf(ui.phone), "pass lives in the phone")
		assert(b.Position.Y.Offset - a.Position.Y.Offset == a.Position.Y.Offset - p.Position.Y.Offset, "same gap")
	end)
	try("new mutant news", function()
		local OC = require(Shared.Config.OfferConfig)
		local N, pr = ui.news, ui.ctx.state.profile
		local keep = table.clone(pr)
		ui:setMode("lobby"); ui:setMyRoom(nil); ui:closeAll()
		pr.Offer = { At = -1, Seen = true, News = OC.News }
		for _ = 1, 6 do N:tick() end
		assert(not N.win.Visible, "seen people get nothing")
		pr.Offer = { At = -1, Seen = true, News = 0 }
		for _ = 1, 6 do N:tick() end
		assert(N.win.Visible and pr.Offer.News == OC.News, "opens once")
		ui:closeAll()
		for _ = 1, 6 do N:tick() end
		assert(not N.win.Visible, "only once")
		table.clear(pr); for k, v in keep do pr[k] = v end
	end)
	-- 新しい アバター：全部の わざと 奥義が、せんようの 部品で 出る（まちがいが 出ない）
	for id, job in { bee = "papillon", glass = "mirror", diva = "melody" } do
		try("skin effects " .. id, function()
			local Theme, HF, US, MF = __req("FxTheme"), __req("HeroineFX"), __req("UltShow"), __req("MoveFX")
			local set = Shared.PassSets:FindFirstChild(id .. "fx")
			assert(set and #set:GetChildren() >= 6, "fx set")
			local b = Vector3.new(0, 900, 0)
			Theme.with(id, function()
				for key, r in MF.RICH do
					if string.sub(key, 1, #job) == job then
						local mv = { Startup = 0.1, Active = 0.1, Recovery = 0.1 }
						if r.pre then r.pre(nil, b, 1, mv) end
						if r.hit then r.hit(nil, b, b, -1, 2.4, mv) end
					end
				end
				local fx = job .. "Ult"
				US.pre(fx, nil, b, 1, 0.3)
				for i = 0, 3 do US.wave(fx, nil, b, 1, i) end
				US.fin(fx, nil, b, 1)
				HF.HITS[job](b, 2, true)
				HF.evoFin(job, b, 1)
			end)
			assert(HF.SHOW[id .. "Ult"] and HF.COLORS[id .. "Ult"], "ult show")
		end)
	end
	task.wait(0.4)
	try("beginner offer", function()
		local OC = require(Shared.Config.OfferConfig)
		local O, pr, id0 = ui.offer, ui.ctx.state.profile, OC.Id
		local keep = table.clone(pr)
		OC.Id = 777
		ui:setMode("lobby"); ui:setMyRoom(nil); ui:closeAll()
		pr.Skins, pr.SkinOn = {}, {}
		pr.Stats = { Matches = 0, Wins = 0, KOs = 0 }
		pr.Offer = { At = os.time() - 3600, Seen = false }
		O:refresh()
		assert(O.btn.Visible and O.btnText.Text:match("^7[01]:%d%d:%d%d$"), "icon " .. O.btnText.Text)
		for _ = 1, 6 do O:tick() end
		assert(not O.win.Visible, "not before the first battle")
		pr.Stats.Matches = 1
		for _ = 1, 6 do O:tick() end
		assert(O.win.Visible and pr.Offer.Seen, "opens once")
		ui:closeAll()
		assert(not O.win.Visible, "closes with others")
		for _ = 1, 6 do O:tick() end
		assert(not O.win.Visible, "only once")
		O:open(); pr.Skins = { duck = true }; O:refresh()
		assert(not O.btn.Visible and not O.win.Visible, "gone when owned")
		pr.Skins, pr.Offer = {}, { At = os.time() - 3 * 86400, Seen = true }; O:refresh()
		assert(not O.btn.Visible, "gone after 3 days")
		OC.Id = 0; pr.Offer.At = os.time(); O:refresh()
		assert(not O.btn.Visible, "off without a product")
		OC.Id = id0
		table.clear(pr); for k, v in keep do pr[k] = v end
	end)
	try("lobby mode", function() ui:setMode("lobby"); ui:introTitle() end)
	task.wait(1)
	table.insert(L, "gui objects: " .. #ui.gui:GetDescendants())
end

-- 全身ポーズ：関節が 本当に うごくか
for fxName in Pose._moves do
	try("pose moves " .. fxName, function()
		local r2 = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		r2.Parent = workspace
		Pose.play(r2, fxName, 0.1, 0.1, 0.3)
		task.wait(0.15)
		Pose._step()
		local j = r2.RightUpperArm.RightShoulder :: any
		local w = r2.UpperTorso.Waist :: any
		-- 横に 上げる うで（ひよこの はね）は 前の 向きが かわらないので、上の 向きも 見る
		local function turned(c) return c.LookVector:Dot(Vector3.new(0, 0, -1)) < 0.999 or c.UpVector:Dot(Vector3.yAxis) < 0.999 end
		local moved = turned(j.Transform) or turned(w.Transform)
		local ok = w.Transform == w.Transform and j.Transform == j.Transform -- 計算できない 数（NaN）に なって いないか
		r2:Destroy()
		assert(moved and ok, "joint did not move")
	end)
end

-- なめらかな うごき：こし・首・手首も うごく、1→2→3 が つながる、カクッと とばない
try("smooth body motion", function()
	local r2 = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	r2.Parent = workspace
	local sh = r2.RightUpperArm.RightShoulder :: any
	local function ang(cf: CFrame): number
		return math.deg(math.acos(math.clamp(cf.LookVector:Dot(Vector3.new(0, 0, -1)), -1, 1)))
	end
	Pose.play(r2, "hook", 0.12, 0.1, 0.3)
	local prev, maxJump, frames = ang(sh.Transform), 0, 0
	local moved = { RT = false, N = false, RW = false }
	local t0 = os.clock()
	while os.clock() - t0 < 0.3 do
		game:GetService("RunService").Heartbeat:Wait()
		Pose._step()
		local a = ang(sh.Transform)
		assert(a == a, "nan")
		maxJump = math.max(maxJump, math.abs(a - prev))
		prev = a
		frames += 1
		if ang(r2.LowerTorso.Root.Transform) > 2 then moved.RT = true end
		if ang(r2.Head.Neck.Transform) > 2 then moved.N = true end
		if ang(r2.RightHand.RightWrist.Transform) > 2 then moved.RW = true end
	end
	assert(frames >= 5, "frames " .. frames)
	assert(maxJump < 45, ("jerky %.1f"):format(maxJump))
	assert(moved.RT and moved.N and moved.RW, ("hip %s neck %s wrist %s"):format(tostring(moved.RT), tostring(moved.N), tostring(moved.RW)))
	-- つづけて 出すと いきおいを ひきつぐ
	local r = Pose._running[r2]
	assert(r and r.w > 0.5, "running")
	Pose.play(r2, "straightPow", 0.1, 0.1, 0.2)
	assert(Pose._running[r2].w0 > 0.5, "combo did not carry over")
	assert(Pose._running[r2].sp.RS == r.sp.RS, "springs reset")
	r2:Destroy()
end)
try("punch uses hips, kick winds up", function()
	local M = Pose._moves
	-- 右パンチ：ふりかぶりで 右かたを うしろ（Y -）、当たりで 前（Y +）。こしも いっしょ
	for _, n in { "punch", "straightPow", "hook", "jabQuick", "elbow", "haymaker" } do
		local mv = M[n]
		assert(mv.wind.W[2] < 0 and mv.hit.W[2] > 0, "waist twist " .. n)
		assert(mv.wind.RT and mv.hit.RT and mv.wind.RT[2] < 0 and mv.hit.RT[2] > 0, "hip twist " .. n)
		assert(mv.fol, "follow " .. n)
	end
	-- けり：足を うしろへ ふりかぶって から 出す
	for _, n in { "kick", "highKick", "kickSpin", "flameKick", "cycloneKick" } do
		local mv = M[n]
		assert(mv.wind.RH[1] < 0, "no backswing " .. n)
		assert(mv.mid and mv.mid.RH[1] > 60 and mv.mid.RK[1] < -90, "no chamber " .. n)
		assert(mv.fol, "no re-chamber " .. n)
	end
	assert(M.sideKick.wind.LH[1] < 0 and M.sideKick.mid.LK[1] < -90, "side kick")
end)
try("guard pose and down kick pose", function()
	assert(Pose._moves.downKick and Pose._emotes.guard, "poses")
	local r2 = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	r2.Parent = workspace
	Pose.sustain(r2, "guard")
	task.wait(0.3)
	Pose._step()
	assert(Pose._running[r2], "guard pose ended early")
	local sh = r2.RightUpperArm.RightShoulder.Transform
	assert(sh.LookVector:Dot(Vector3.new(0, 0, -1)) < 0.9, "arms not up")
	Pose.release(r2)
	task.wait(0.2)
	Pose._step()
	assert(not Pose._running[r2], "guard pose did not release")
	r2:Destroy()
end)
try("ult power-up and finisher", function()
	for _, u in { "ultBeast", "ultFlame", "ultMagnet" } do
		assert(Pose.finisher(u) == u .. "Fin" and Pose._moves[u .. "Fin"], "fin " .. u)
	end
	assert(Pose.finisher("punch") == "punch", "fallback")
	local r2 = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	r2.Parent = workspace
	Pose.powerUp(r2, 0.6)
	task.wait(0.25)
	Pose._step()
	local k = r2.RightLowerLeg.RightKnee.Transform
	assert(k.LookVector:Dot(Vector3.new(0, 0, -1)) < 0.95, "no crouch")
	assert(Pose._running[r2].tremble, "no tremble")
	r2:Destroy()
end)
try("double jump flip", function()
	local r2 = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	r2.Parent = workspace
	Pose.flip(r2, 0.4, 1)
	task.wait(0.15)
	Pose._step()
	local j = r2.LowerTorso.Root :: any
	local moved = j.Transform.LookVector:Dot(Vector3.new(0, 0, -1)) < 0.99
	r2:Destroy()
	assert(moved, "root did not spin")
end)

-- UI は ctx の 関数が まだ ない ときも こわれない
try("UI.new bare ctx", function()
	local u = UI.new({ fx = fx, fighter = fakeFighter, state = { job = "beast", fighters = {} } })
	u:setRooms({})
	u:setMode("lobby")
end)
-- ClientInit を まるごと（起動の じゅんばん バグを みつける）
local cctx
try("ClientInit runs", function() cctx = __req("ClientInit") end)
-- 当たった ときの「止まり」（Anchored）で カメラが 自分を 見うしなわない
try("camera keeps you during hit stop", function()
	local Cam = getmetatable(cctx.cam)
	local c = setmetatable({ ctx = cctx }, Cam)
	local r = Instance.new("Part")
	r.Anchored = false
	assert(c:_live(r), "free")
	r.Anchored = true
	assert(c:_live(r), "hit stop")
	task.wait(1.3)
	assert(not c:_live(r), "waiting body")
	-- まるごと：中央から はなれた ところで 止まっても 画面は うごかない
	local old = __LP.Character
	local rig = Instance.new("Model")
	r.Name, r.Anchored, r.Position = "HumanoidRootPart", false, Vector3.new(40, 62, 0)
	r.Parent = rig
	__LP.Character = rig
	c.center, c.mode, c.models, c.blast = Vector3.new(0, 60, 0), "lobby", {}, { X = 100, Top = 90, Bottom = -40 }
	c:_step(0.016)
	local x = c.cur.Position.X
	r.Anchored = true
	for _ = 1, 8 do c:_step(0.016) end
	local moved = math.abs(c.cur.Position.X - x)
	__LP.Character = old
	assert(moved < 0.05, "camera jumped " .. moved)
end)
-- 設定「カメラ」：3D は ななめ上から。背景の 絵は カメラを むき、横に もどすと もとどおり
try("3D camera", function()
	local Cam = getmetatable(cctx.cam)
	local st = workspace:FindFirstChild("Stages") or Instance.new("Folder")
	st.Name = "Stages"; st.Parent = workspace
	local bp = Instance.new("Part")
	bp.Name, bp.Anchored, bp.Size, bp.CFrame = "Backdrop", true, Vector3.new(330, 193, 1), CFrame.new(7000, 82, -75)
	local room = Instance.new("Folder")
	room.Name = "TestArena"; room.Parent = st
	bp.Parent = room
	local c = setmetatable({ ctx = cctx, center = Vector3.new(7000, 60, 0), mode = "lobby", models = {}, blast = { X = 100, Top = 90, Bottom = -40 } }, Cam)
	local old = __LP.Character
	__LP.Character = nil
	c:_step(0.016)
	assert(math.abs(c.cur.LookVector.X) < 0.01, "side view")
	c:set3D(true)
	for _ = 1, 200 do c:_step(0.016) end
	local yaw = math.deg(math.atan2(-c.cur.LookVector.X, -c.cur.LookVector.Z))
	assert(yaw > 12 and yaw < 26, "yaw " .. yaw)
	assert(bp.Size.X > 400 and bp.CFrame.LookVector:Dot(Vector3.new(c.cur.LookVector.X, 0, c.cur.LookVector.Z).Unit) > 0.999, "backdrop faces the camera")
	-- 画面の 右＝右（操作は かわらない）
	assert(c.cur.RightVector.X > 0.8, "right stays right")
	-- 自分で まわす：ふつうの Roblox と おなじ 向き・65度で とまる・はなしても のこる・もとに もどせる
	c:drag(-60, 0)
	for _ = 1, 100 do c:_step(0.016) end
	local y2 = math.deg(math.atan2(-c.cur.LookVector.X, -c.cur.LookVector.Z))
	assert(math.abs(y2 - (yaw + 15)) < 3, "drag left " .. y2)
	c:drag(9000, 9000)
	for _ = 1, 200 do c:_step(0.016) end
	y2 = math.deg(math.atan2(-c.cur.LookVector.X, -c.cur.LookVector.Z))
	assert(math.abs(y2 + 65) < 2 and c.cur.LookVector.Y < -0.6 and c.cur.RightVector.X > 0.35, "limit " .. y2)
	assert(bp.CFrame.LookVector:Dot(Vector3.new(c.cur.LookVector.X, 0, c.cur.LookVector.Z).Unit) > 0.999, "backdrop follows")
	c:dragReset()
	c.dragT = nil
	for _ = 1, 400 do c:_step(0.016) end
	y2 = math.deg(math.atan2(-c.cur.LookVector.X, -c.cur.LookVector.Z))
	assert(math.abs(y2 - yaw) < 2, "reset " .. y2)
	c:set3D(false)
	c:drag(100, 0)
	assert(not c.userYaw, "no turn in side view")
	-- ズーム：よる・ひく・はんいの 中・もとに もどる（横カメラでも）
	local function far() for _ = 1, 200 do c:_step(0.016) end return c.cur.Position.Z end
	local z0 = far()
	c:zoomBy(1.3); assert(far() < z0 * 0.85, "zoom in")
	c:zoomBy(0.001); local z1 = far(); assert(z1 > z0 * 1.4 and z1 < 73, "zoom out " .. z1)
	c:zoomBy(0); c:zoomBy(0 / 0); assert(c.userZoom == 1.7, "bad value")
	c:dragReset(); assert(math.abs(far() - z0) < 0.5, "zoom reset")
	assert(bp.Size.X == 330 and (bp.Position - Vector3.new(7000, 82, -75)).Magnitude < 0.01, "backdrop restored")
	room:Destroy()
	__LP.Character = old
	-- 設定の ボタン
	cctx:setCam3D(true)
	assert(cctx.cam.is3D and cctx.ui.camBtn.Text == "3D", "button")
	cctx:setCam3D(false)
	assert(not cctx.cam.is3D and cctx.ui.camBtn.Text == "横", "button back")
end)
-- スロー：強と 奥義だけ 長く なり、演出の 時計・task・Tween も おなじ 倍率。ほかの 演出には うつらない
try("slow strong and ult", function()
	local JC = require(game:GetService("ReplicatedStorage").Shared.Config.JobConfig)
	for _, j in JC.List do
		local u, s, a = j.Moves.ult, j.Moves.special, j.Moves.attack
		assert(u.T == JC.Slow.Ult and math.abs(JC.total(u) - JC.total(u.Raw) * JC.Slow.Ult) < 0.001, j.Id .. " ult")
		assert(s.T == JC.Slow.Strong and s.Startup > s.Raw.Startup, j.Id .. " strong")
		assert(not a.T and not j.Moves.recover.T, j.Id .. " normal moves keep their speed")
		local d = JC.move(j.Id, "downSp")
		assert(d.T == JC.Slow.Strong and d.Dive < d.Raw.Dive, j.Id .. " dive")
		if s.Proj then assert(math.abs(s.Proj.Speed * s.Proj.Life - s.Raw.Proj.Speed * s.Raw.Proj.Life) < 0.01, "same reach") end
	end
	local Theme = __req("FxTheme")
	local t0, real, virt, inner = os.clock(), nil, nil, nil
	Theme.timed(2, function()
		local v0 = Theme.os.clock()
		assert(math.abs(Theme.TweenInfo.new(0.3).Time - 0.6) < 0.001, "tween")
		Theme.task.delay(0.2, function()
			real, virt, inner = os.clock() - t0, Theme.os.clock() - v0, Theme.scale()
		end)
	end)
	assert(Theme.scale() == 1, "scale leaks out")
	task.wait(0.7)
	assert(real and real >= 0.38 and math.abs(virt - real / 2) < 0.02 and inner == 2, "slow task " .. tostring(real) .. " " .. tostring(virt))
end)
-- 一撃の ズーム：ホームでは うごかない・つづけて よらない・ゆれ OFF なら よらない
try("camera punch is gentle", function()
	local Cam = getmetatable(cctx.cam)
	local c = setmetatable({ ctx = { fx = { shakeOff = false } }, mode = "lobby" }, Cam)
	c:punch(Vector3.new(5, 0, 0), 0.12)
	assert(not c.punchT, "no zoom at home")
	c.mode = "match"
	c:punch(Vector3.new(5, 0, 0), 0.12)
	local t1 = c.punchT
	assert(t1, "zoom in a match")
	task.wait(0.1)
	c:punch(Vector3.new(5, 0, 0), 0.12)
	assert(c.punchT == t1, "no repeat")
	c.punchLast, c.punchT, c.ctx.fx.shakeOff = nil, nil, true
	c:punch(Vector3.new(5, 0, 0), 0.12)
	assert(not c.punchT, "setting off")
end)
-- トップメニュー →（HA_Go）→ オープニング：まえから いる 人も 1回だけ
try("opening from the top menu", function()
	local old, asked = __fakeNet.invoke, {}
	__fakeNet.invoke = function(_, n)
		table.insert(asked, n)
		if n == "GetProfile" then
			return { ok = true, profile = { Coins = 5, Guide = 8, Intro = false, Tutorial = true, Settings = { Music = true, Shake = true }, Stats = { Matches = 3, Wins = 0, KOs = 0 } } }
		end
		return { ok = n == "IntroDone", err = "FAKE" }
	end
	local t0 = os.clock()
	while not __LP:GetAttribute("HA_Ready") and os.clock() - t0 < 12 do task.wait(0.1) end
	assert(cctx.state.profile and cctx.state.profile.Guide == 8, "profile")
	local I = cctx.ui.intro
	assert(not I.on, "waits for the button")
	__LP:SetAttribute("HA_Go", true)
	task.wait(0.3)
	assert(I.on and I.gui.Enabled, "opening starts")
	I.skipping = true
	t0 = os.clock()
	while not I.card.Visible and os.clock() - t0 < 8 do task.wait(0.1) end
	I.chosen = "magnet"
	t0 = os.clock()
	task.wait(0.3); I.skipping = true
	while I.on and os.clock() - t0 < 6 do task.wait(0.1) end
	assert(not I.on and cctx.state.profile.Intro == true and table.find(asked, "IntroDone"), "ends and remembers")
	assert(not table.find(asked, "GuideStart"), "old players keep their progress")
	-- 2回目は ながさない。メニューの「見る」なら ながす
	__LP:SetAttribute("HA_Go", nil); __LP:SetAttribute("HA_Go", true); task.wait(0.3)
	assert(not I.on, "only once")
	__LP:SetAttribute("HA_Replay", true); __LP:SetAttribute("HA_Go", nil); __LP:SetAttribute("HA_Go", true); task.wait(0.3)
	assert(I.on, "replay")
	I.skipping = true; task.wait(1.5); I.chosen = "beast"; task.wait(0.3); I.skipping = true
	t0 = os.clock(); while I.on and os.clock() - t0 < 6 do task.wait(0.1) end
	__LP:SetAttribute("HA_Replay", nil)
	__fakeNet.invoke = old
end)
if cctx then
	local H = __fakeNet.handlers
	for _, n in { "ProfileChanged", "Fighters", "Swing", "HitFx", "Launch", "Proj", "KO", "Respawn", "MatchState", "Rooms", "MyRoom", "Results", "Notice", "Dbg", "UltFreeze", "PowerEnd", "Emote" } do
		try("handler " .. n, function() assert(H[n], "missing") end)
	end
	for _, m in { "selectJob", "refreshRooms", "roomCreate", "roomJoin", "roomLeave", "roomReady", "roomTeam", "roomStart", "buyAura", "equipAura", "setMusic", "tutorialDone", "updateGates", "onUlt", "ultFreeze", "storyStart", "claimQuest", "emote", "masteryEquip", "clan" } do
		try("ctx." .. m, function() assert(type(cctx[m]) == "function", "missing") end)
	end
	try("fire HitFx", function() H.HitFx({ pos = Vector3.new(0, 62, 0), victim = -1, attacker = 1, pct = 30, power = 80, heavy = true, fx = "slash", job = "beast", dir = Vector3.new(1, 0.3, 0) }) end)
	try("fire Rooms", function() H.Rooms({ { id = 1, state = "Empty", count = 0, max = 4, members = {} } }) end)
	try("fire Dbg", function() H.Dbg("test") end)
	try("fire Notice", function() H.Notice("hi") end)
	try("combo chain 1-2-3", function()
		local fc = cctx.fighter
		local rig = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		rig.Parent = workspace
		local old = __LP.Character
		__LP.Character = rig
		fc.frozen = false
		fc.ctx.state.job = "flame"
		fc.lastKey = nil
		local got = {}
		for i = 1, 4 do
			fc.busyUntil = 0
			fc.stunUntil = 0
			fc:_tryAttack("attack")
			table.insert(got, fc.lastKey)
			fc.lastEnd = os.clock()
		end
		fc.busyUntil = 0
		fc.lastEnd = os.clock() - 5
		fc:_tryAttack("attack")
		table.insert(got, fc.lastKey)
		-- あるいて こうげき ＝ ふつう、はじいて こうげき ＝ スマッシュ
		fc.busyUntil = 0; fc.lastEnd = 0; fc.lastKey = nil
		fc.up = false; fc.moveX = 1; fc.flickT = 0
		fc:press("attack")
		table.insert(got, fc.lastKey)
		fc.busyUntil = 0; fc.lastEnd = 0; fc.lastKey = nil
		fc.flickT = os.clock(); fc.flickDir = -1; fc.moveX = 0
		fc:press("attack")
		table.insert(got, fc.lastKey .. ":" .. fc.facing)
		-- 地上の 下・上：はじいて すぐ ＝ スマッシュ、おしながら ＝ 下段・上攻撃
		local floor2 = Instance.new("Part"); floor2.Anchored = true; floor2.Size = Vector3.new(40, 2, 40); floor2.Parent = workspace
		local parts0 = fc.parts
		fc.parts = function(me) local c, _, r = parts0(me); return c, { FloorMaterial = Enum.Material.Plastic, MoveDirection = Vector3.zero } :: any, r end
		local low = {}
		for _, q in { { true, false, "attack", 0 }, { true, false, "attack", 1 }, { false, true, "attack", 0 }, { false, true, "attack", 1 }, { false, true, "special", 0 } } do
			fc.busyUntil = 0; fc.stunUntil = 0; fc.lastEnd = 0; fc.lastKey = nil
			fc.up, fc.down, fc.moveX = q[1], q[2], 0
			fc.flickTZ = q[4] == 1 and os.clock() or 0
			fc:press(q[3])
			table.insert(low, tostring(fc.lastKey))
		end
		fc.up, fc.down = false, false
		fc.parts = parts0
		floor2:Destroy()
		assert(table.concat(low, ",") == "up,upSm,low,downSm,low2", table.concat(low, ","))
		local okJ = pcall(function() fc:touchJump() end)
		table.insert(got, tostring(okJ))
		__LP.Character = old
		rig:Destroy()
		local str = table.concat(got, ",")
		assert(str == "attack,attack2,attack3,attack,attack,attack,side:-1,true", str)
	end)
	try("weak hit stays standing", function()
		local fc = cctx.fighter
		local rig = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		rig.Parent = workspace
		local old = __LP.Character
		__LP.Character = rig
		local hum = rig:FindFirstChildOfClass("Humanoid")
		fc:onLaunch({ vel = Vector3.new(20, 8, 0), stun = 0.2 })
		local weak = hum.PlatformStand
		local spinW = rig.HumanoidRootPart.AssemblyAngularVelocity.Magnitude
		task.wait(0.15)
		fc:onLaunch({ vel = Vector3.new(90, 40, 0), stun = 0.5 })
		local strong = hum.PlatformStand
		fc.stunUntil = 0; fc.launched = false; hum.PlatformStand = false
		__LP.Character = old
		rig:Destroy()
		assert(not weak and spinW < 0.01, "weak tumbles")
		assert(strong, "strong no tumble")
	end)
	try("charge attack", function()
		local fc = cctx.fighter
		local rig = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		rig.Parent = workspace
		local old = __LP.Character
		__LP.Character = rig
		fc.frozen = false
		fc.ctx.state.job = "rock"
		fc.busyUntil = 0; fc.stunUntil = 0; fc.lastKey = nil
		fc:_chargeBegin()
		assert(fc.charging, "not charging")
		task.wait(0.3)
		fc:releasePress("special")
		assert(fc.charging == nil and fc.lastKey == "charge", "release " .. tostring(fc.lastKey))
		fc.busyUntil = 0
		fc:_chargeBegin(); fc:_chargeCancel()
		assert(fc.charging == nil, "cancel")
		-- みじかく おした（holding）→ ふつうの ひっさつ
		fc.busyUntil = 0; fc.lastKey = nil
		fc.holding = { t = os.clock(), token = {} }
		fc:releasePress("special")
		assert(fc.lastKey == "special", "tap " .. tostring(fc.lastKey))
		-- れんぞく わざの とちゅう（2だんめの あと）でも 長おしで タメ
		fc.lastKey = "special2"; fc.lastEnd = os.clock(); fc.busyUntil = os.clock() + 0.1
		assert(fc:_canCharge(), "charge mid chain")
		fc.holding = nil
		fc:press("special")
		assert(fc.holding ~= nil, "hold wait mid chain")
		task.wait(JobConfig.Charge.Hold + 0.2)
		local hum = rig:FindFirstChildOfClass("Humanoid")
		local onGround = hum and hum.FloorMaterial ~= Enum.Material.Air
		if onGround then
			assert(fc.charging ~= nil, "charge began after busy")
		end
		fc.holding = nil
		fc:_chargeCancel()
		H.Swing({ id = -7, job = "shadow", key = "chargeStart", facing = 1 })
		H.Swing({ id = -7, job = "shadow", key = "charge", facing = 1, lvl = 1 })
		fc.ctx.state.job = "beast"
		assert(not fc:_canCharge(), "beast can charge")
		__LP.Character = old
		rig:Destroy()
	end)
	try("dash stamina", function()
		local fc = cctx.fighter
		local rig = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		rig.Parent = workspace
		local old = __LP.Character
		__LP.Character = rig
		local D = GameConfig.Move.Dash
		fc.stamina = D.Max; fc.exhausted = false; fc.dashing = nil; fc.moveX = 1; fc.busyUntil = 0; fc.stunUntil = 0; fc.frozen = false
		-- 2回 はじく
		local t = os.clock()
		fc.prevFlickT = t - 0.1; fc.prevFlickDir = 1
		fc.lowT = t; fc.lastAx = 0
		fc.controls = { GetMoveVector = function() return Vector3.new(1, 0, 0) end }
		fc:_readIntent()
		assert(fc.dashReq == 1, "no dash req")
		assert(fc:_dashStep(0.016, t, false, true), "dash not started")
		assert(fc.stamina < D.Max, "no start cost")
		local endI, endEx
		for i = 1, 400 do
			fc:_dashStep(0.016, t + i * 0.016, false, true)
			if not fc.dashing and not endI then endI = i; endEx = fc.exhausted and fc.stamina == 0 end
		end
		assert(endI and endI > 60 and endEx, "not exhausted " .. tostring(endI))
		fc.stamina = 10; fc.exhausted = true
		fc.dashReq = 1
		assert(not fc:_dashStep(0.016, t + 7, false, true), "dash while exhausted")
		for i = 1, 300 do fc:_staminaTick(0.016, t + 8 + i * 0.016) end
		assert(not fc.exhausted and fc.stamina > D.Recover, "no regen " .. fc.stamina)
		fc.dashReq = 1
		assert(not fc:_dashStep(0.016, t + 20, false, false), "air dash start")
		fc.controls = nil
		__LP.Character = old
		rig:Destroy()
	end)
	-- せの 低い・高い アバターでも すりぬけ足場に のれる
	try("soft platforms fit any height", function()
		local fc = cctx.fighter
		local old, c0 = __LP.Character, fc.center
		local s = Instance.new("Part")
		s.Anchored, s.Size, s.Position = true, Vector3.new(16, 1, 10), Vector3.new(0, 899.5, 0)
		s:SetAttribute("Top", 900)
		s.Parent = workspace
		game:GetService("CollectionService"):AddTag(s, "HA_Soft")
		for _, hip in { 0.9, 1.19, 2, 3 } do
			local rig = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
			local hum, root = rig:FindFirstChildOfClass("Humanoid"), rig.HumanoidRootPart
			hum.AutomaticScalingEnabled = false
			hum.HipHeight = hip
			rig.Parent = workspace
			__LP.Character = rig
			fc.center, fc.dropUntil, fc.dropReq, fc.launched = Vector3.new(0, 890, 0), 0, 0, false
			local low = hip + root.Size.Y / 2
			local function at(y, vy)
				root.CFrame = CFrame.new(0, 900 + low + y, 0)
				root.AssemblyLinearVelocity = Vector3.new(0, vy, 0)
				fc:_physics(0.016)
				return s.CanCollide
			end
			s.CanCollide = false
			assert(not at(-3, 30), "pass from below " .. hip)
			assert(not at(-1.6, 0), "still below " .. hip)
			assert(at(0.1, -20), "land " .. hip)
			assert(at(-0.9, -5), "dip " .. hip)
			assert(at(0, 0), "stand " .. hip)
			fc.dropUntil = os.clock() + 1
			assert(not at(0, 0), "drop on purpose " .. hip)
			rig:Destroy()
		end
		s:Destroy()
		__LP.Character = old
		fc.center, fc.dropUntil = c0, 0
	end)
	try("star step", function()
		local rig2 = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		rig2.Parent = workspace
		fx:starStep(rig2, Color3.new(0.5, 0.4, 1))
		rig2:PivotTo(rig2:GetPivot() + Vector3.new(0, 6, 0))
		fx:starStep(rig2, Color3.new(0.5, 0.4, 1))
		assert(fx.lastStar[rig2], "no star")
		H.AirJumpFx({ id = -9, job = "galaxy" })
		rig2:Destroy()
	end)
	try("shadow trail", function()
		local rig3 = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		rig3.Parent = workspace
		local n0 = #workspace:GetDescendants()
		fx:shadowTrail(rig3, Vector3.new(30, 0, 0))
		assert(#workspace:GetDescendants() > n0, "no ghost parts")
		rig3:Destroy()
	end)
	try("time stop", function()
		local fc = cctx.fighter
		local rig = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		rig.Parent = workspace
		local old = __LP.Character
		__LP.Character = rig
		local root = rig.HumanoidRootPart
		fc.busyUntil = 0
		H.UltFreeze({ id = -5, job = "flame", dur = 0.3 })
		assert(root.Anchored, "not anchored")
		assert(fc.busyUntil > os.clock() + 0.2, "busy not shifted")
		task.wait(0.45)
		assert(not root.Anchored, "still anchored")
		-- じぶんの 奥義
		fc.frozen = false; fc.busyUntil = 0; fc.stunUntil = 0; fc.lastKey = nil
		fc.ctx.state.job = "beast"
		fc:_tryAttack("ult")
		assert(root.Anchored and fc.lastKey == "ult", "own ult not frozen")
		task.wait(1.2)
		assert(not root.Anchored, "own ult stuck")
		__LP.Character = old
		rig:Destroy()
	end)
	try("guard and down kick", function()
		local fc = cctx.fighter
		local rig = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		rig.Parent = workspace
		local old = __LP.Character
		__LP.Character = rig
		local root = rig.HumanoidRootPart
		fc.frozen = false; fc.busyUntil = 0; fc.stunUntil = 0; fc.launched = false; fc.gp = 100
		local sentBefore = #__fakeNet.sent
		fc:guardOn()
		assert(fc.guarding and rig:FindFirstChild("HA_Guard"), "no bubble")
		local found = false
		for i = sentBefore + 1, #__fakeNet.sent do
			if __fakeNet.sent[i] == "Guard" then found = true end
		end
		assert(found, "guard not sent")
		-- うけた
		H.GuardFx({ id = __LP.UserId, on = true, block = true, gp = 70, pos = root.Position, push = 14, stun = 0.14 })
		assert(fc.gp == 70 and fc.stunUntil > os.clock(), "block not applied")
		assert(fc.guarding, "guard dropped on block")
		-- ゲージは へる
		local g0 = fc.gp
		fc:_guardTick(0.5, os.clock(), rig.Humanoid)
		assert(fc.gp < g0, "no drain")
		-- ブレイク
		task.wait(0.2)
		H.GuardFx({ id = __LP.UserId, on = false, broke = true, gp = 0, pos = root.Position, stun = 1.5 })
		assert(not fc.guarding and fc.stunUntil > os.clock() + 1, "break not applied")
		task.wait(0.15)
		assert(not rig:FindFirstChild("HA_Guard"), "bubble left after break")
		-- ほかの 人の ガード
		local other = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		other.Parent = workspace
		cctx.cam.models[-77] = other
		H.GuardFx({ id = -77, job = "flame", on = true, gp = 100 })
		assert(other:FindFirstChild("HA_Guard"), "no bubble on other")
		H.GuardFx({ id = -77, job = "flame", on = true, block = true, gp = 40, pos = other.HumanoidRootPart.Position })
		H.GuardFx({ id = -77, job = "flame", on = false, gp = 40 })
		task.wait(0.15)
		assert(not other:FindFirstChild("HA_Guard"), "bubble left on other")
		-- 空中で 下＋攻撃 ＝ 下げり（press の きまり）
		fc.stunUntil = 0; fc.busyUntil = 0; fc.lastKey = nil
		fc.down = true
		local hum = rig.Humanoid
		local okAir = hum.FloorMaterial == Enum.Material.Air
		if okAir then
			fc:press("attack")
			assert(fc.lastKey == "down", "down air key " .. tostring(fc.lastKey))
		end
		if okAir then
			fc.stunUntil = 0; fc.busyUntil = 0; fc.lastKey = nil
			fc:press("special")
			assert(fc.lastKey == "downSp", "dive key " .. tostring(fc.lastKey))
		end
		fc.down = false
		-- 上＋必殺の れんだ：空中では 1回しか 出ない
		do
			fc.diving = nil; fc.recoverUsed = false; fc.up = true
			local shots = 0
			for _ = 1, 6 do
				fc.stunUntil = 0; fc.busyUntil = 0; fc.lastKey = nil
				fc:_tryAttack("recover")
				if fc.lastKey == "recover" then shots += 1 end
			end
			fc.up = false
			assert(shots == 1, "recover shots " .. shots)
			fc:onLaunch({ vel = Vector3.new(30, 30, 0), stun = 0.1 })
			assert(not fc.recoverUsed, "recover not restored by launch")
		end
		other:Destroy()
		__LP.Character = old
		rig:Destroy()
	end)
	try("fire Emote", function() H.Emote({ id = -9, emote = "t_flex" }); H.Emote({ id = -9, emote = "s_lol" }) end)
	try("taunt poses exist", function()
		local P = __req("Pose")
		for _, n in { "come", "flex", "cool", "bow", "thumb", "wave", "apologize", "laugh", "wow", "stomp", "cry" } do assert(P._emotes[n], n) end
	end)
	try("fire MatchState results", function() H.MatchState({ state = "results", t = 0.2 }); assert(cctx.fighter.frozen); H.MatchState({ state = "lobby" }); assert(not cctx.fighter.frozen) end)
	try("fire Results story", function()
		H.Results({ myId = 1, why = "last", stageName = "x", rows = {
			{ rank = 1, id = 1, name = "me", job = "beast", kos = 1, falls = 0, bot = false, coins = 30 },
			{ rank = 2, id = -3, name = "フレイム兵", job = "flame", kos = 0, falls = 1, bot = true, coins = 0 },
		}, story = { chapter = "beast", stage = 1, won = true, first = true, coins = 25, line = "あなた「よし」" } })
		task.wait(0.1)
		assert(cctx.ui.results.Visible, "story result hidden")
		cctx.ui.res:hide()
	end)
	try("fire Profile", function() H.ProfileChanged({ Coins = 10, Job = "flame", Settings = { Music = false }, Tutorial = true, OwnedAuras = { none = true }, Aura = "none" }) end)
	-- ガチャ
	try("gacha profile", function()
		H.ProfileChanged({ Coins = 2000, GachaDay = 5, Gacha = { Pity = 80, Pulls = 3, FreeDay = 4, FirstTen = false, Owned = { j_galaxy = 1, b_wings = 1, h_star = 1 }, Equip = { back = "b_wings" }, Metal = {}, Hist = { { id = "m_20", t = 1700000000 }, { id = "j_galaxy", t = 1700000100 } } } })
		assert(cctx.ui.gachaBadge.Visible, "free badge hidden")
	end)
	try("gacha open", function()
		cctx.ui:setMode("lobby")
		cctx.ui:openGacha("shadow")
		assert(cctx.ui.gacha.root.Visible and cctx.ui.gacha.pick == 2, "not open")
		assert(cctx.ui.gacha.pityBtn.Visible, "pity button hidden")
		assert(not cctx.ui.menu.Visible, "menu still visible")
	end)
	for _, k in { "odds", "coll", "hist", "pity" } do
		try("gacha sub " .. k, function() cctx.ui.gacha:openSub(k) end)
	end
	try("gacha second banner", function()
		local g = cctx.ui.gacha
		-- カプセルの 中の 体は、ガチャも キャラも かえても おなじ 大きさ（トゲや 角に ひっぱられない）
		local seen
		for _, id in { "galaxy", "shadow", "chrono", "oni" } do
			local m = g.avatar(id)
			if m then
				local top, low = g.bodySpan(m)
				seen = seen or top - low
				assert(math.abs(top - low - seen) < 0.35, id .. " body " .. (top - low) .. " / " .. seen)
				m:Destroy()
			end
		end
		g:setBanner("rift")
		assert(g.banner.Id == "rift" and not g.pityBtn.Visible and g.pickName.Text == "クロノ", g.pickName.Text)
		assert(string.find(g.pickRate.Text, "1.5%", 1, true), g.pickRate.Text)
		assert(string.find(g.pityText.Text, "80", 1, true) and g.tenRibbon.Text == "初回半額！", g.pityText.Text)
		for _, k in { "odds", "coll", "hist", "pity" } do g:openSub(k) end
		g.sub.Visible = false
		cctx.ui:closeAll()
		g.root.Visible = false
		cctx.ui:openGacha("oni")
		assert(g.banner.Id == "rift" and g.pick == 2 and g.pickName.Text == "オニ", "oni pick")
		g.root.Visible = false
		cctx.ui:openGacha("shadow")
		assert(g.banner.Id == "lab" and g.pick == 2 and g.pityBtn.Visible, "back to lab")
	end)
	try("gacha play ten", function()
		local g = cctx.ui.gacha
		g.sub.Visible = false
		local res = {}
		for i, id in { "m_20", "m_40", "h_star", "j_shadow", "b_jet", "m_100", "n_ace", "g_badge", "a_galaxy", "t_rainbow" } do
			local it = require(Shared.Config.GachaConfig).get(id)
			res[i] = { id = id, rarity = it.Rarity, new = i % 2 == 0, refund = i == 3 and 30 or 0, coins = it.Amount or 0, metal = false }
		end
		g.busy = true
		g:play(res, "ten")
		task.wait(0.05)
		g.skipping = true
		local t0 = os.clock()
		while not g.okBtn.Visible and os.clock() - t0 < 12 do
			g.skipping = true
			task.wait(0.05)
		end
		assert(g.okBtn.Visible, "cards never finished")
		g:_endShow()
		assert(not g.busy and not g.show.Visible, "show stuck")
	end)
	try("gacha close", function()
		cctx.ui.gacha:close()
		assert(not cctx.ui.gacha.root.Visible and cctx.ui.menu.Visible, "menu not back")
	end)
	-- 日替わりレイド
	local RaidConfig = require(Shared.Config.RaidConfig)
	local RaidFX = __req("RaidFX")
	try("raid menu item", function()
		assert(cctx.ui.raidBadge ~= nil and cctx.ui.menuRaidIcon ~= nil, "no raid menu")
	end)
	try("raid window opens", function()
		cctx.ui:setMode("lobby")
		cctx.ui:openRaid()
		assert(cctx.ui.raidWin.Visible, "raid window hidden")
		cctx.ui.raid:refresh({ boss = "nullmech", left = 3700, medals = 12, cleared = false, week = 2, weekGoal = 5, weekDone = false, best = "A", inQueue = false, count = 0 })
		assert(cctx.ui.raid.bossName.Text == "ヌル・メカ", cctx.ui.raid.bossName.Text)
		assert(cctx.ui.raid.medals.Text == "12")
		cctx.ui.raid:tick()
		assert(cctx.ui.raid.leftTime.Text == "1:01:40" or cctx.ui.raid.leftTime.Text == "1:01:39", cctx.ui.raid.leftTime.Text)
		assert(not cctx.ui.menu.Visible, "menu should hide while window open")
	end)
	try("raid queue status", function()
		H.RaidQueue({ inQueue = true, count = 2, size = 4, left = 6 })
		assert(cctx.ui.raid.go.Text == "やめる", cctx.ui.raid.go.Text)
		assert(string.find(cctx.ui.raid.qText.Text, "2/4") ~= nil, cctx.ui.raid.qText.Text)
		H.RaidQueue({ inQueue = false })
		assert(cctx.ui.raid.go.Text == "部屋を作る・入る", cctx.ui.raid.go.Text)
		cctx.ui.raidWin.Visible = false
	end)
	try("raid boss bar", function()
		cctx.ui:setMode("match")
		H.Fighters({ arena = 61, list = {
			{ id = 1, name = "Tester", job = "beast", pct = 10, meter = 0, stocks = 3, team = "hero" },
			{ id = -50, name = "ヌル・メカ", job = "magnet", pct = 0, meter = 0, bot = true, team = "boss", hp = 700, maxHp = 1000, boss = "nullmech", enraged = false },
		} })
		local r = cctx.ui.raid
		assert(r.bar.Visible, "bar hidden")
		assert(cctx.ui.cards[-50] == nil, "boss should not get a % card")
		assert(cctx.ui.cards[1] ~= nil, "my card missing")
		H.Fighters({ arena = 61, list = {
			{ id = 1, name = "Tester", job = "beast", pct = 10, meter = 0, stocks = 3, team = "hero" },
			{ id = -50, name = "ヌル・メカ", job = "magnet", pct = 0, meter = 0, bot = true, team = "boss", hp = 400, maxHp = 1000, boss = "nullmech", enraged = true },
		} })
		assert(math.abs(r.barFill.Size.X.Scale - 0.4) < 0.01 and r.barRage.Visible, "bar not updated")
		cctx.ui:setMode("lobby")
		assert(not r.bar.Visible, "bar should hide in lobby")
	end)
	try("raid fx all attacks", function()
		local boss = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		boss.Parent = workspace
		boss:PivotTo(CFrame.new(0, 63, 0))
		boss:ScaleTo(2)
		local n0 = #RaidFX.folder():GetChildren()
		for _, atk in { "swipe", "slam", "wave", "rockrain", "icespike", "breath", "laser", "laser2", "missile" } do
			local zones = { { x0 = -6, x1 = 6, y0 = 58, y1 = 70, s = (atk == "rockrain" or atk == "missile" or atk == "icespike") and "col" or "band" } }
			RaidFX.warn({ atk = atk, zones = zones, dur = 0.5, z = 0, gy = 60, boss = "gigarock" }, boss)
			for _, who in { "gigarock", "gigaice", "nullmech" } do
				RaidFX.impact({ atk = atk, zones = zones, z = 0, gy = 60, boss = who }, boss)
			end
			task.wait(0.3)
		end
		assert(#RaidFX.folder():GetChildren() > n0, "no raid fx parts")
		RaidFX.enrage(boss, "nullmech")
		assert(boss:FindFirstChild("RaidRage") ~= nil, "no enrage glow")
		for _, who in { "gigarock", "gigaice", "nullmech" } do
			RaidFX.down(boss, who)
		end
		RaidFX.dmg(Vector3.new(0, 62, 0), 14, true)
		H.RaidFx({ kind = "warn", atk = "laser", zones = { { x0 = 0, x1 = 30, y0 = 60.4, y1 = 64, s = "band" } }, dur = 0.4, id = -50, z = 0, gy = 60, boss = "nullmech" })
		H.RaidFx({ kind = "impact", atk = "laser", zones = { { x0 = 0, x1 = 30, y0 = 60.4, y1 = 64, s = "band" } }, id = -50, z = 0, gy = 60, boss = "nullmech" })
		H.RaidFx({ kind = "enrage", id = -50, boss = "nullmech" })
		H.RaidFx({ kind = "down", id = -50, boss = "nullmech" })
		cctx.fx:hit({ pos = Vector3.new(0, 62, 0), job = "beast", heavy = true, boss = true, dmg = 12, power = 40 }, true)
		task.delay(2.5, function() boss:Destroy() end)
	end)
	-- 対戦中の アイテム：おちる → 取る → 印、ぜんぶ かたづく
	try("match items", function()
		local I, IC = __req("ItemFX"), require(Shared.Config.ItemConfig)
		local m = Instance.new("Model")
		local root = Instance.new("Part"); root.Name = "HumanoidRootPart"; root.Size = Vector3.new(2, 2, 1); root.Anchored = true; root.Parent = m
		Instance.new("Humanoid").Parent = m
		m.Parent = workspace
		local names = {}
		local function play(n) names[n] = true; assert(require(Shared.Snd).Sfx[n], "no sound " .. n) end
		local function of() return m end
		for i, K in IC.List do
			assert((Art.Item :: any)[K.Id], "icon " .. K.Id)
			assert(Shared.ItemMeshes.items:FindFirstChild(K.Id), "mesh " .. K.Id)
			I.on({ e = "drop", id = i, k = K.Id, pos = Vector3.new(i * 5, 0, 0), warn = 2, fall = 0.8, life = 10 }, play, of)
			I.step(0.1)
		end
		for _ = 1, 40 do I.step(0.1) end
		local n = 0
		for _, d in I.live do n += 1; assert(d.inner and d.landed and not d.beam, "landed " .. d.kind) end
		assert(n == 8, "live " .. n)
		I.on({ e = "hp", id = 8, hp = 0.5 }, play, of)
		for i, K in IC.List do
			I.on({ e = i == 1 and "end" or "got", id = i, k = K.Id, by = 1, hit = K.Id == "slow" and { 1 } or nil }, play, of)
		end
		assert(next(I.live) == nil, "live left")
		for _, n in { "CapT", "CapB", "Swirl_N", "Wisp_N", "Stroke_N", "Aura_N", "Crack_N", "Bolt_N", "Arc_N", "Blast", "Puff", "Hex_N", "Pane_N", "Plus_N", "Glint_N", "Feather", "Chip_N" } do
			assert(Shared.ItemFxMeshes.itemfx:FindFirstChild(n), "fx mesh " .. n)
		end
		for _ = 1, 16 do I.step(0.1) end -- ぜんぶの 部品が エラーなしで おわる
		I.on({ e = "block", by = 1, pos = Vector3.zero }, play, of)
		I.on({ e = "boom", by = 1, pos = Vector3.zero }, play, of)
		I.status({ { id = 1, it = { p = 5, g = true, b = true } } })
		I.step(0.1)
		local mk = I.marks[1]
		assert(mk and mk.ring and mk.bubble and mk.gui and mk.icons.power.Visible and mk.icons.bomb.Visible and not mk.icons.speed.Visible, "marks")
		assert(not mk.gui.Enabled, "small icons wait for the pop")
		mk.hush = 0
		I.status({ { id = 1 } })
		assert(next(I.marks) == nil, "marks left")
		I.on({ e = "clear" }, play, of)
		task.wait(1.5)
		local f = workspace:FindFirstChild("HA_Items")
		assert(f and #f:GetChildren() == 0, "left " .. #f:GetChildren())
		m:Destroy()
	end)
	-- ステージの 仕掛け：19ステージ ぜんぶ、予告 → うごく → かたづく
	try("stage hazards", function()
		local H, HC, SC = __req("HazardFX"), require(Shared.Config.HazardConfig), require(Shared.Config.StageConfig)
		for _, n in { "Bull", "BullLeg", "Wolf", "Wolf_N", "WolfLeg", "Gear", "Kanabo", "Shuriken", "Shuriken_N", "Press", "Icicle", "Geode", "Thorn", "Rock", "Rock_N", "Geyser", "GooDrop", "Tesla", "Tesla_N", "Coil_N", "Sign", "Sign_N", "Arrow_N" } do
			assert(Shared.HazardMeshes.hazards:FindFirstChild(n), "mesh " .. n)
		end
		local function play(n) assert(require(Shared.Snd).Sfx[n], "no sound " .. n) end
		H.clear()
		for i, st in SC.List do
			local c = HC.get(st.Id)
			local run = c.Shape == "run"
			local name = H.on({ e = "warn", id = i, k = st.Id, xs = not run and { 0, 9 } or nil, dir = i % 2 == 0 and 1 or -1, half = 30, pos = Vector3.new(0, 900, 0), warn = 1.5 }, play)
			assert((name ~= nil) == (i == 1), "name only once " .. st.Id)
			local top = 0
			for k = 1, 150 do
				H.step(0.05)
				top = math.max(top, #workspace.HA_Hazard:GetChildren())
				if k == 10 then assert(H.live, "live " .. st.Id) end
			end
			assert(not H.live and top > 4 and top < 170, st.Id .. " parts " .. top)
		end
		H.on({ e = "warn", id = 1, k = "lab", xs = { 0 }, half = 30, pos = Vector3.zero, warn = 1.5 }, play)
		H.pause(0.5)
		H.step(0.4)
		assert(H.live.t < 0, "paused")
		H.on({ e = "clear" }, play)
		assert(not H.live and #workspace.HA_Hazard:GetChildren() == 0, "left")
	end)
	try("room item choice", function()
		assert(ui.createOpt.items == true and ui.createOpt.hazards == true, "default on")
	end)
	-- 着ぐるみ：もとの タイプの 技が ぜんぶ 着ぐるみの 動き・見た目・音に かわる
	try("kigurumi moves", function()
		local P, M = __req("Pose"), __req("MoveFX")
		local bad = {}
		for _, s in { { "beast", __req("DuckFX"), P.duckName }, { "rock", __req("RiceFX"), P.riceName } } do
			for key, m in JobConfig.get(s[1]).Moves do
				local fx = m.Fx
				local n = s[2].name(fx)
				local seen = M.RICH[n] or M.ULTS[n] or M._h.DIVE[n]
				if n == fx or s[3](fx) ~= n or not P.has(n) or not seen or not s[2].SND[n] then
					table.insert(bad, key .. "=" .. tostring(fx) .. ">" .. n)
				end
			end
		end
		assert(#bad == 0, table.concat(bad, " "))
	end)
	try("slime rush flow", function()
		local u = cctx.ui
		assert(H.FarmFx and H.FarmQueue, "farm handlers")
		assert(type(cctx.farmJoin) == "function" and type(cctx.farmInfo) == "function", "farm ctx")
		-- まど
		u:setMode("lobby")
		u:openFarm()
		assert(u.farmWin.Visible, "farm window")
		local pf0 = cctx.state.profile
		cctx.state.profile = { Pets = { Own = {}, On = "" } }; u.farm:refresh(); assert(u.farm.gift.Visible, "slime gift shown")
		cctx.state.profile = { Pets = { Own = { slime = true }, On = "slime" } }; u.farm:refresh(); assert(not u.farm.gift.Visible, "gift hidden once owned")
		cctx.state.profile = pf0
		H.FarmQueue({ inQueue = true, count = 2, size = 4, left = 6 })
		u.farm:tick()
		assert(u.farm.go.Text == "やめる", u.farm.go.Text)
		H.FarmQueue({ inQueue = false })
		assert(u.farm.go.Text ~= "やめる")
		u:closeAll()
		-- しあい開始 → カウンター
		H.MatchState({ state = "countdown", t = 0, time = 180, stageId = "roof", stageName = "スライム・ラッシュ", center = Vector3.new(0, 60, 0), slot = 81, farm = true })
		assert(u.farm.counter.Visible, "counter shown")
		-- スライムの 見た目（サーバーの ボールに かぶせる）
		local sf = workspace:FindFirstChild("Slimes") or Instance.new("Folder")
		sf.Name = "Slimes"; sf.Parent = workspace
		if not cctx.slimes.root then
			cctx.slimes.root = sf
		end
		local fo = Instance.new("Folder"); fo.Name = "FarmT"; fo.Parent = sf
		local p = Instance.new("Part"); p.Anchored = true; p.Shape = Enum.PartType.Ball; p.Size = Vector3.one * 3.2; p.Transparency = 1
		p:SetAttribute("R", 1.6); p:SetAttribute("Color", "green"); p:SetAttribute("Big", true); p:SetAttribute("Id", 777)
		p.Position = Vector3.new(0, 62, 0)
		cctx.slimes:_add(p)
		p.Parent = fo
		task.wait(0.1)
		local v = cctx.slimes.views[p]
		assert(v and v.model.Parent and v.crown, "slime view")
		task.wait(0.5) -- ふくらみ おわるまで
		local by = v.parts.Body.p
		assert(by.Size.X > 3 and by.Size.X < 4.4 and by.Transparency < .5 and not by.CanCollide, "slime size " .. tostring(by.Size))
		assert(v.crown.p.Position.Y > by.Position.Y and v.parts.Eyes.p.Position.Z > by.Position.Z, "faces the camera")
		H.FarmFx({ kind = "hit", id = 777, pos = p.Position, by = 1, heavy = false, fx = "slash", job = "beast", hp = 5, maxHp = 14 })
		assert(v.flashUntil > os.clock(), "hit flash")
		H.FarmFx({ kind = "pop", id = 777, pos = p.Position, coins = 4, color = "green", big = true, by = 1, total = 4 })
		H.FarmFx({ kind = "bump", id = 777, pos = p.Position })
		p:Destroy()
		task.wait(1.2)
		assert(cctx.slimes.views[p] == nil, "view removed")
		assert(u.farm.total == 4 and u.farm.counterText.Text == "4", "counter " .. u.farm.counterText.Text)
		fo:Destroy()
		-- けっか
		H.Results({ rows = {
			{ rank = 1, id = 1, name = "Tester", job = "beast", pops = 40, found = 120, coins = 200, kos = 0, falls = 0 },
			{ rank = 2, id = 2, name = "Pal", job = "flame", pops = 25, found = 80, coins = 200, kos = 0, falls = 1 },
		}, why = "time", stageName = "x", myId = 1, farm = { total = 200, players = 2, me = { coins = 200, pops = 40, best = true, pet = "slime" } } })
		assert(u.results.Visible and u.resTitle.Text == "SLIME RUSH!", u.resTitle.Text)
		assert((function() for _, d in u.results:GetDescendants() do if d:IsA("TextLabel") and d.Text == "ミニスライムが仲間になった！" then return true end end return false end)(), "slime pet note")
		H.MatchState({ state = "lobby" })
		assert(not u.farm.counter.Visible, "counter hidden in lobby")
	end)
	try("phone farm widget", function()
		local u = cctx.ui
		u:setMode("lobby")
		u.setMenuOpen(true)
		assert(u.battle.rows.farm:IsDescendantOf(u.battle.panel) and u.raidBadge:IsDescendantOf(u.battle.mini), "play modes live in the battle panel")
		assert(u.menu.AnchorPoint.X == 1, "phone icon top-right")
		u.setMenuOpen(false)
	end)
	try("raid results", function()
		H.Results({ rows = {
			{ rank = 1, id = 1, name = "Tester", job = "beast", kos = 0, falls = 0, bot = false, coins = 360, dmg = 420, grade = "S" },
			{ rank = 2, id = -2, name = "NPC", job = "flame", kos = 0, falls = 1, bot = true, coins = 0, dmg = 200 },
		}, why = "boss", stageName = "x", myId = 1, raid = { boss = "gigarock", won = true, hp = 0, maxHp = 750, me = { won = true, rank = "S", medals = 16, coins = 360, first = true, week = false } } })
		assert(cctx.ui.results.Visible and cctx.ui.resTitle.Text == "RAID CLEAR!", cctx.ui.resTitle.Text)
		assert(cctx.ui.res.gradeShown and cctx.ui.res.gradeText.Text == "S")
		do -- ボタンは 下の まん中（攻撃ボタンの 上に おかない）・まわりの 人は しまって とじたら もどす
			local u, R = cctx.ui, cctx.ui.res
			assert(R.okBtn.AnchorPoint.X == 0.5 and R.okBtn.Position.X.Scale == 0.5 and R.okBtn.Position.X.Offset == 0, "OK in the middle")
			local bots = workspace:FindFirstChild("Bots") or Instance.new("Folder")
			bots.Name = "Bots"; bots.Parent = workspace
			local hero, other = Instance.new("Model"), Instance.new("Model")
			local p1, p2, e2 = Instance.new("Part"), Instance.new("Part"), Instance.new("ParticleEmitter")
			p1.Parent, p2.Parent, e2.Parent, hero.Parent, other.Parent = hero, other, p2, bots, bots
			p2.LocalTransparencyModifier = 0.25
			R:_solo(hero)
			assert(p1.LocalTransparencyModifier == 0 and p2.LocalTransparencyModifier == 1 and not e2.Enabled, "only the hero")
			R:_clean()
			assert(math.abs(p2.LocalTransparencyModifier - 0.25) < 0.01 and e2.Enabled and not R.hidden, "others are back")
			hero:Destroy(); other:Destroy()
			u.powerEnds = os.clock() + 9; u:_tickPower()
			assert(not u.powerUi.fr.Visible, "power bar hides behind the results")
			u.powerEnds = nil; u:_tickPower()
		end
		H.Results({ rows = {}, why = "wipe", stageName = "x", myId = 1, raid = { boss = "gigaice", won = false, hp = 300, maxHp = 750, me = { won = false, rank = "B", medals = 1, coins = 40 } } })
		assert(cctx.ui.resTitle.Text == "RAID FAILED")
		-- ふつうの しあいでは はんこを けす
		H.Results({ rows = { { rank = 1, id = 1, name = "Tester", job = "beast", kos = 1, falls = 0, bot = false, coins = 50 } }, why = "time", stageName = "x", myId = 1 })
		assert(not cctx.ui.res.gradeShown, "grade stamp should hide")
		local n0 = #__fakeNet.sent
		cctx.ui:_call("resultsOk")
		assert(__fakeNet.sent[#__fakeNet.sent] == "ResultsOk" and #__fakeNet.sent == n0 + 1, "ResultsOk not sent")
		H.MatchState({ state = "lobby" })
		assert(not cctx.ui.results.Visible, "results should close in lobby")
		-- ストーリーは「次へ」で はじめて ResultsOk
		cctx.ui:storyResult({ chapter = "beast", stage = 1, won = true, diamonds = 2 })
		assert(cctx.ui.res.chipList[1].n == 2, "story pays diamonds")
		local n1 = #__fakeNet.sent
		assert(cctx.ui.results.Visible and #__fakeNet.sent == n1, "story result waits")
		cctx.ui:_storyNext()
		assert(__fakeNet.sent[#__fakeNet.sent] == "ResultsOk" and not cctx.ui.results.Visible, "story next sends ResultsOk")
		if cctx.ui.talk and cctx.ui.talk.root then
			cctx.ui.talk.root.Visible = false
		end
	end)
	try("story gate prompt", function()
		cctx.ui:setMode("lobby")
		cctx.ui:setGatePrompt(-2)
		assert(cctx.ui.gatePrompt.Visible and cctx.ui.gateKind == "story", "story prompt")
		cctx.ui:setGatePrompt(nil)
	end)
	try("spectate banner", function()
		local u = cctx.ui
		u:setMode("match")
		H.MatchState({ state = "out", rank = 3, spectate = true })
		task.wait(1.4)
		assert(u.spectateUi and u.spectateUi.Visible, "spectate shown")
		H.MatchState({ state = "lobby" })
		assert(not u.spectateUi.Visible, "spectate hidden")
	end)
	try("quit button top-right", function()
		local u = cctx.ui
		u:setMode("match")
		u:setQuit(true)
		assert(u.quitBtn.Visible and u.quitBtn.AnchorPoint.X == 1 and u.quitBtn.Position.X.Scale == 1, "quit top-right")
		assert(u.feed.Position.Y.Offset > u.quitBtn.Position.Y.Offset + 40, "feed below quit")
		u:_askQuit(true)
		assert(u.quitAsk.Visible and u.quitAskText.Text ~= "", "confirm shown")
		u:_askQuit(false)
		assert(not u.quitAsk.Visible, "confirm hidden")
		u:setSpectate(true)
		assert(not u.quitBtn.Visible, "quit hidden while spectating")
		u:setSpectate(false)
		H.Results({ rows = { { rank = 0, id = 1, name = "me", job = "beast", kos = 1, falls = 2, coins = 0, quit = true } }, why = "quit", quit = true, stageName = "Lab", myId = 1 })
		assert(u.results.Visible and u.resTitle.Text == "QUIT", "quit results")
		u.results.Visible = false
		H.MatchState({ state = "lobby" })
		assert(not u.quitBtn.Visible, "quit hidden in lobby")
	end)
	try("raid and farm rooms", function()
		local u = cctx.ui
		u:setMode("lobby")
		local list = {}
		for i = 1, 12 do
			local kind, idx = GameConfig.roomKind(i)
			list[i] = { id = i, kind = kind, index = idx, state = i == 6 and "Recruiting" or "Empty", count = i == 6 and 1 or 0, max = 4, stageName = "Boss", bots = true, hostName = "host" }
		end
		u:setRooms(list)
		u:openKindRooms("raid")
		assert(u.kindWin.Visible and u.kindRows[2].btn.Text == "入る" and u.kindRows[1].btn.Text == "作る", "raid rows")
		assert(u:recruitingRooms("raid") == 1 and u:recruitingRooms("farm") == 0, "recruiting count")
		u:openKindRooms("farm")
		assert(u.kindRows[2].btn.Text == "作る", "farm rows")
		u:closeAll()
		u:setMyRoom({ id = 9, kind = "farm", index = 1, state = "Recruiting", count = 1, max = 4, stageName = "Slime", bots = false, hostId = 0, members = {}, canStart = true })
		assert(u.myTitle.Text:find("1") ~= nil, "farm myroom title")
		-- 親：みんな準備OK → 「スタート」の 案内、枠は 人数ぶん
		u:setMyRoom({ id = 5, kind = "raid", index = 1, state = "Recruiting", count = 2, max = 4, stageName = "Boss", bots = true, hostId = 1, canStart = true, members = { { id = 1, name = "Tester", host = true, ready = false }, { id = 2, name = "B", host = false, ready = true } } })
		assert(u.myRoomFrame.Visible and u.myStatus.Text:find("スタート") ~= nil, u.myStatus.Text)
		assert(u.mySlots[1].crown.Visible and u.mySlots[2].chipText.Text == "準備OK" and u.mySlots[3].name.Text:find("NPC") ~= nil, "slots")
		assert(u.myScale.Scale > 0.4, "fit scale")
		-- 子：まだ 準備していない
		u:setMyRoom({ id = 2, kind = "vs", index = 2, state = "Recruiting", count = 2, max = 2, stageName = "x", bots = false, hostId = 2, canStart = false, members = { { id = 2, name = "B", host = true, ready = false }, { id = 1, name = "Tester", host = false, ready = false } } })
		assert(u.myStatus.Text:find("準備OK") ~= nil and u.myMain.Text == "準備OK！" and not u.mySlots[3].row.Visible, u.myStatus.Text)
		u:setMyRoom(nil)
	end)
	try("farm gate prompt", function()
		cctx.ui:setMode("lobby")
		cctx.ui:closeAll()
		cctx.ui:setGatePrompt(-3)
		assert(cctx.ui.gatePrompt.Visible and cctx.ui.gateKind == "farm", "farm prompt")
		cctx.ui:setGatePrompt(nil)
	end)
	try("combo counter", function()
		cctx.ui:combo(3)
		local c = cctx.ui.comboUi
		assert(c and c.fr.Visible and c.num.Text == "3", "combo shown")
		cctx.ui:combo(4)
		assert(c.num.Text == "4", "combo updates")
	end)
	try("hud cards fit", function()
		cctx.ui:setMode("match")
		local list = {}
		for i = 1, 4 do
			table.insert(list, { id = i, name = "P" .. i, job = "beast", pct = 0, meter = 0, stocks = 3, bot = i > 1 })
		end
		H.Fighters({ arena = 1, list = list })
		cctx.ui:_fitHud()
		local hud = cctx.ui.hud
		local vp = workspace.CurrentCamera.ViewportSize
		if vp.X >= 300 then
			assert(hud.Position.X.Offset > 0 and hud.Position.X.Offset < vp.X, "bad hud pos")
		end
		assert(cctx.ui.hudScale.Scale > 0 and cctx.ui.hudScale.Scale <= 1, "bad scale")
		cctx.ui:setMode("lobby")
	end)
	try("raid medal shop", function()
		H.ProfileChanged({ Coins = 100, Raid = { Medals = 30, Day = -1, WeekClears = 0 } })
		cctx.ui:openShop()
		local q = cctx.ui.shopCards.quake
		local nc = cctx.ui.shopCards.nullcore
		assert(q and q.btn.Text == "25" and q.card.Visible, "quake card")
		assert(nc.btn.BackgroundColor3 ~= q.btn.BackgroundColor3, "affordable color should differ")
		assert(cctx.ui.raidBadge.Visible, "badge should show when not cleared today")
		H.ProfileChanged({ Raid = { Medals = 30, Day = RaidConfig.day(os.time()), WeekClears = 1 } })
		assert(not cctx.ui.raidBadge.Visible, "badge should hide after clearing")
		cctx.ui.shopWin.Visible = false
	end)
	try("raid countdown notice", function()
		H.MatchState({ state = "countdown", t = 0.1, time = 180, stageId = "lab", stageName = "レイド：ヌル・メカ", center = Vector3.new(0, 60, 0), slot = 61, raid = "nullmech" })
		task.wait(0.2)
		H.MatchState({ state = "lobby" })
	end)
	try("gacha news", function() cctx.__H = nil; H.GachaNews({ name = "Bob", id = "j_galaxy", userId = 5 }) end)
	try("rank badge and window", function()
		local u = cctx.ui
		u:setRank({ BP = 500 })
		assert(u.rankName.Text == "ゴールド" and u.rankBP.Text == "500 BP", u.rankName.Text)
		u:_fillRanking({ bp = 500, ends = 86400 * 3, top = { { place = 1, id = 1, name = "A", bp = 900, tier = "platinum" }, { place = 2, id = 2, name = "B", bp = 10, tier = "bronze" } } })
		assert(string.find(u.rkNext.Text, "300", 1, true), u.rkNext.Text)
		assert(string.find(u.rkEnds.Text, "3", 1, true), u.rkEnds.Text)
		local rows = 0
		for _, c in u.rkList:GetChildren() do
			if c:IsA("Frame") then
				rows += 1
			end
		end
		assert(rows == 2 and not u.rkEmpty.Visible, rows)
		u:_fillRanking({ bp = 3000, ends = 10, top = {} })
		assert(u.rkNext.Text == "最高ランク！" and u.rkEmpty.Visible)
		local w = u.week
		assert(w.pane.Visible and not w.season.Visible, "week tab first")
		w:fill({ pts = 120, games = 3, place = 2, people = 4, ends = 86400 * 2, top = { { place = 1, id = 5, name = "A", bp = 200 }, { place = 2, id = 1, name = "Tester", bp = 120 } } })
		assert(w.place.Text == "2位" and string.find(w.join.Text, "2", 1, true) and string.find(w.note.Text, "半分", 1, true) and not w.empty.Visible, w.place.Text)
		w:tab(3); assert(w.season.Visible and not w.pane.Visible); w:tab(1)
		w:showResult({ place = 1, pts = 330, games = 14, dia = 150, coins = 300, half = true, crown = true })
		assert(w.win.Visible and w.big.Text == "先週は 1位！" and w.prize[1].t.Text == "+150" and w.prize[2].f.Visible, w.big.Text)
		w.win.Visible = false
	end)
	try("admin menu", function()
		local u, A = cctx.ui, cctx.ui.admin
		assert(not u.adminBtn.Visible, "hidden for players")
		A:fill({ owner = true, hit = true, list = { { id = "5", name = "Joe" } }, people = { { id = "6", name = "Ann", show = "An" } } })
		assert(A.rows == 2 and A.own.Visible and string.find(A.btns.hit.Text, "ON", 1, true), "owner view")
		A:_found({ id = "6", name = "Ann" }); assert(string.find(A.addBtn.Text, "Ann", 1, true) and A.found)
		A.nameBox.Text = "x"; task.wait(0.1); assert(not A.found, "typing again clears")
		A:fill({ owner = false, hit = false, list = { { id = "5", name = "Joe" } }, people = { { id = "6", name = "Ann", show = "An" } } })
		assert(A.rows == 1 and not A.own.Visible, "admin view")
		A:fill({ owner = true, hit = false, list = { { id = "5", name = "Joe" } }, gifts = { { id = "8", name = "Kay" }, { id = "6", name = "Ann" } }, people = { { id = "6", name = "Ann", show = "An", gift = true }, { id = "7", name = "Bob", show = "Bo" } } })
		assert(A.rows == 3 and A.tabs.gift.Visible, "admin tab")
		A.mode = "gift"; A:fill(A.info)
		assert(A.rows == 3 and not A.head.Visible, "gift tab " .. A.rows)
		local asked
		local call0 = u._call
		u._call = function(_, _, act, id) asked = act .. id; return { ok = true, info = A.info } end
		A:_give({ id = "7", name = "Bob" })
		u._call = call0
		assert(asked == "gift7", "gift sent " .. tostring(asked))
		A.mode = "admin"
		H.AdminSay({ n = "P", m = "hello <b>" }); task.wait(0.1)
		assert(A.band.Visible and A.bandText.Text == "hello <b>", "band")
		local FX = __req("AdminFX")
		H.Drops({ { 901, "coin", 0, 40, 0, 0, 0, 0.1, 5, 0 }, { 902, "dia", 0, 3, 4, 0, 0, 0.1, 0.1, 1 } })
		assert(FX.live[901] and FX.live[902], "drops")
		task.wait(0.6)
		assert(FX.live[901] and not FX.live[902], "drop ends")
		H.DropGot({ { 901, 1, 10 } }); assert(not FX.live[901], "picked")
		H.AdminFire({})
		H.Drops({ { 903, "dia", 0, 9, 0, 0, 0, 0.1, 5, 0 }, { 904, "coin", 0, 9, 0, 0, 0, 0.1, 5, 0 }, { 905, "coin", 0, 9, 0, 0, 30, 0.1, 5, 0 } })
		task.wait(0.4)
		local d3 = FX.live[903]
		assert(d3 and #d3.parts == 2 and d3.parts[1]:IsA("MeshPart") and d3.parts[2].Material == Enum.Material.Neon and d3.light and FX.live[904].parts[1]:IsA("MeshPart"), "3d drops")
		assert(not FX.live[905].parts, "not made before it falls")
		H.DropGot({ { 903, 1, 1 }, { 904, 1, 10 }, { 905, 1, 10 } }); assert(next(FX.live) == nil and not d3.parts[1].Parent, "3d picked")
		-- 雨の 長さと カウント
		A:fill({ owner = true, hit = false, list = {}, gifts = {}, people = {} })
		assert(A.secs == 30 and string.find(A.btns.time.Text, "30", 1, true), "rain time")
		local RU = __req("RainUI")
		local t0, now0 = 1798207200, RU.now
		RU.now = function() return t0 end
		u:setMode("lobby")
		for _, k in { "coin", "dia", "giant" } do workspace:SetAttribute("HA_Ev_" .. k, nil) end
		workspace:SetAttribute("HA_Ev_coin", t0 + 23)
		cctx.state.profile.Drop = { Day = math.floor((t0 + 32400) / 86400), coin = 120, dia = 30, hit = 0 }
		u.rain:step()
		assert(u.rain.frame.Visible and u.rain.rows[1].time.Text == "0:23" and string.find(u.rain.rows[1].got.Text, "120", 1, true) and not u.rain.rows[2].frame.Visible, "count " .. u.rain.rows[1].time.Text)
		workspace:SetAttribute("HA_Ev_coin", nil)
		u.rain:step()
		assert(u.rain.rows[1].time.Text == "5:00" and string.find(u.rain.rows[1].got.Text, "30", 1, true), "next rain " .. u.rain.rows[1].time.Text)
		RU.now = function() return t0 - 5000 end
		u.rain:step(); assert(not u.rain.frame.Visible, "nothing on")
		RU.now = now0
	end)
	try("club time", function()
		local CX, PS, SC = __req("ClubFX"), __req("Pose"), require(game:GetService("ReplicatedStorage").Shared.Config.StageConfig)
		local fx = cctx.fx
		fx:playBgm("lobby")
		local id0 = fx.bgm.SoundId
		workspace:SetAttribute("HA_ClubEnd", workspace:GetServerTimeNow() + 60)
		assert(not CX.step(false, 0.5) and not CX.on(), "not outside the lobby")
		assert(CX.step(true, 0.5) and CX.on(), "on in the lobby")
		task.wait(0.5); CX.step(true, nil)
		assert(workspace:FindFirstChild("HA_Club") and game:GetService("Lighting"):FindFirstChild("HA_ClubLight"), "lights")
		fx:party(true); assert(fx.bgm.SoundId ~= id0, "music changes")
		fx:playBgm("battle"); local bt = fx.bgm.SoundId; fx:party(false); assert(fx.bgm.SoundId == bt, "battle music stays")
		fx:party(true); fx:playBgm("lobby"); assert(fx.bgm.SoundId ~= id0); fx:party(false); assert(fx.bgm.SoundId == id0, "music back")
		workspace:SetAttribute("HA_ClubEnd", nil)
		CX.step(true, 0.5)
		assert(not CX.on() and not workspace:FindFirstChild("HA_Club") and not game:GetService("Lighting"):FindFirstChild("HA_ClubLight"), "cleaned")
		local r = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		r.HumanoidRootPart.Anchored = true
		r:PivotTo(CFrame.new(SC.LobbyCenter + Vector3.new(0, 3, 0))); r.Parent = workspace
		local beat = 0
		for n = 0, 4 do
			PS.dance({ [r] = n }, function() return beat end)
			assert(PS._dancers[r], "dancer")
			for _ = 1, 20 do beat += 0.13; task.wait(0.02); PS._step() end
			assert(PS._dancers[r].w > 0.3, "moves " .. n)
			PS.dance({}, function() return 0 end)
			for _ = 1, 60 do task.wait(0.02); PS._step(); if not PS._dancers[r] then break end end
			assert(not PS._dancers[r], "stops " .. n)
		end
		assert(r.RightUpperArm:FindFirstChild("RightShoulder").Transform == CFrame.identity, "straight again")
		r:Destroy()
	end)
	try("quick play button", function()
		local u = cctx.ui
		assert(u.quickBtn, "no quick button")
		u:setQuickQueue({ inQueue = true, left = 5 })
		assert(string.find(u.quickBtn.Text, "5", 1, true), u.quickBtn.Text)
		u:setQuickQueue({ inQueue = false })
		assert(u.quickBtn.Text == "すぐ遊ぶ ▶" and u.quickIn == false, u.quickBtn.Text)
		u:setNewbie(true)
		assert(u.quickHint.Visible)
		u:setNewbie(false)
		assert(not u.quickHint.Visible)
	end)
	try("no gate prompt behind windows", function()
		-- ガチャの ポッドの 前で 連打：うしろに「ROOM 0」が のこらない
		local u = cctx.ui
		u:setMode("lobby")
		u:closeAll()
		for id, open in { [0] = function() u:openGacha() end, [-1] = function() u:open(u.raidWin) end, [-2] = function() u:open(u.storyWin) end, [-3] = function() u:open(u.farmWin) end, [2] = function() u:open(u.roomsWin) end } do
			u:setGatePrompt(id)
			assert(u.gatePrompt.Visible, "prompt " .. id)
			open()
			assert(u:anyOpen(), "open " .. id)
			u:setGatePrompt(id)
			assert(not u.gatePrompt.Visible and u.gateKind == nil, "behind " .. id)
			u:closeAll()
			u.gacha.root.Visible = false
		end
		assert(u.gacha.root.Active and u.gacha.show.Active, "gacha lets taps through")
		u:setGatePrompt(nil)
	end)
	try("gacha pod prompt", function() cctx.ui:setGatePrompt(0); assert(cctx.ui.gatePrompt.Visible); cctx.ui:setGatePrompt(nil) end)
	try("fx hit skins", function()
		for _, k in { "star", "heart", "sakura", "gear", "taiko", "zzz" } do
			cctx.fx:hitSkin(k, Vector3.new(0, 60, 0), true)
		end
		cctx.fx:hit({ pos = Vector3.new(0, 60, 0), job = "galaxy", heavy = false, skin = "heart" }, false)
	end)
	try("fx ko skins", function()
		for _, k in { "fireworks", "meteor", "thunder", "clock", "club", "confetti", "sakura", "goo", "ice", "hole", "gem" } do
			cctx.fx:koSkin(k, Vector3.new(0, 60, 0), Vector3.new(1, 0, 0))
		end
	end)
end
try("card portrait follows outfit and transform", function()
	local Portrait = __req("Portrait")
	local Mutation = require(Shared.Mutation)
	local bots = workspace:FindFirstChild("Bots") or Instance.new("Folder")
	bots.Name = "Bots"
	bots.Parent = workspace
	local r2 = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	r2:SetAttribute("FighterId", -77)
	r2.Parent = bots
	local holder = Instance.new("Frame")
	local p = Portrait.new(holder, { Size = UDim2.fromOffset(62, 62) })
	assert(not p:update(-77), "no outfit yet")
	Mutation.apply(r2, "slime")
	assert(not p:update(-77))
	task.wait(0.5)
	assert(p:update(-77) and p.root.Visible, "outfit")
	local m1 = p.model
	assert(m1:FindFirstChild("Mutation"):GetAttribute("Full") == false)
	assert(p:update(-77) and p.model == m1, "kept")
	Mutation.apply(r2, "slime", true)
	p:update(-77)
	task.wait(0.5)
	assert(p:update(-77) and p.model ~= m1 and m1.Parent == nil, "transformed")
	assert(p.model:FindFirstChild("Mutation"):GetAttribute("Full") == true)
	-- 顔が まん中に くる
	local v = p.cam.CFrame:PointToObjectSpace(p.model.Head.Position)
	assert(v.Z < -3 and math.abs(v.X) < 0.3 and math.abs(v.Y) < 0.5, tostring(v))
	Mutation.apply(r2, "beast", nil, nil, true)
	p:update(-77)
	task.wait(0.5)
	assert(p:update(-77) and p.model:FindFirstChild("Mutation"):GetAttribute("Evo") == true, "evolved")
	r2:Destroy()
	assert(p:update(-77), "keeps last picture")
end)
try("coin and diamond bars top right", function()
	local u = UI.new(setmetatable({ fx = fx, state = { job = "beast", fighters = {}, profile = {} } }, { __index = function() return function() end end }))
	u:setMode("lobby")
	u:closeAll()
	local s = u.coinScale.Scale
	assert(u.coinFrame.AnchorPoint.X == 1 and u.coinFrame.Position.X.Scale == 1)
	-- スマホの 上（かさならない）・画面から はみ出さない
	local cy = u.coinFrame.Position.Y.Offset
	assert(cy >= 0 and cy + 46 * s <= u.menu.Position.Y.Offset + 4, "above the phone " .. cy)
	assert(-u.coinFrame.Position.X.Offset - 194 * s >= 17, "inside the screen")
	assert(u.diamond.topFrame.Position.X.Offset == 192)
	u:open(u.diaWin)
	assert(u.diamond.topFrame.Position.Y.Offset > 42, "stacked")
	u:closeAll()
	assert(u.diamond.topFrame.Position.Y.Offset == 0)
	-- スマホの 下の アバターショップ ボタン（へやに いる ときは パネルに ゆずる）
	assert(u.avatarBtn.Visible and u.avatarBtn:IsDescendantOf(u.menu) and u.avatarBtn.Position.Y.Offset > 62)
	assert(string.match(u.avatarBtn:FindFirstChildOfClass("ImageLabel").Image, "^rbxassetid://%d+$"), "avatar picture")
	-- 変身の 表示が ほかの 表示に かさならない
	u:setMode("match")
	u.farm:startMatch()
	u:setPower(10)
	assert(u.powerUi.fr.Position.Y.Offset >= 66 + 48 * u.farm.counterScale.Scale, "farm")
	u.farm:endMatch()
	u.raid.bar.Visible = true
	u:_tickPower()
	assert(u.powerUi.fr.Position.Y.Offset >= 66 + 64 * u.raid.barScale.Scale, "raid")
	u.raid.bar.Visible = false
	u:_tickPower()
	assert(u.powerUi.fr.Position.Y.Offset == 64)
	-- ストックの ない 遊び
	u:setFighters({ { id = 1, name = "A", job = "slime", pct = 0 }, { id = 2, name = "B", job = "beast", pct = 0, stocks = 2 } })
	assert(not u.cards[1].sbar.Visible and u.cards[2].sbar.Visible)
	u.gui:Destroy()
end)
try("shop hides name marks and gives them back", function()
	local AvatarUI = __req("AvatarUI")
	local r2 = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	r2.Parent = workspace
	local bb, hl = Instance.new("BillboardGui"), Instance.new("Highlight")
	bb.Parent, hl.Parent = r2, r2
	local off = Instance.new("BillboardGui")
	off.Enabled = false
	off.Parent = r2
	local h = r2:FindFirstChildOfClass("Humanoid")
	local was = h.DisplayDistanceType
	local me = setmetatable({}, AvatarUI)
	me:_marks(true)
	me:_marks(true)
	assert(not bb.Enabled and not hl.Enabled and h.DisplayDistanceType == Enum.HumanoidDisplayDistanceType.None)
	me:_marks(false)
	assert(bb.Enabled and hl.Enabled and not off.Enabled and h.DisplayDistanceType == was)
	r2:Destroy()
end)
try("art preload order", function()
	local list = __req("ArtLoad").list()
	local at = {}
	for i, id in list do
		assert(not at[id], "twice")
		at[id] = i
	end
	assert(at[Art.UI.part.close] <= 14 and at[Art.Type.slime] <= 28 and at[Art.Dia.one] <= 36 and at[Art.UI.ic.power], "first")
	local _, rest = __req("ArtLoad").list()
	for _, id in rest do
		assert(not at[id], "in both")
	end
	assert(table.find(rest, Art.Story.beast) and #rest < #list, "big art is not held")
	local first, n = __req("ArtLoad").first(), 0
	for id in first do
		n += 1
		assert(at[id], "waits for art that is not held")
	end
	assert(n > 15 and n < 60, "loading waits for too much: " .. n)
	print("loading waits for " .. n .. " of " .. #list)
	-- 見えない 絵を のこさない・なんども 入れなおさない
	local got, t0 = {}, os.clock()
	__req("ArtLoad").fetch({ Art.UI.part.close, Art.Type.oni }, 2, function(k) table.insert(got, k) end)
	assert(got[#got] == 2, "fetch end")
	assert(not __PG:FindFirstChild("HA_Keep"), "no hidden art")
	local im = Instance.new("ImageLabel"); im.Image = Art.Type.oni; im.Parent = __PG
	__req("ArtLoad").kick({ [Art.Type.oni] = true })
	assert(im.Image == Art.Type.oni, "kick keeps the picture")
	im:Destroy()
end)
-- ペット（ミニスライム）：ついて くる・足場の ないところ・しぐさ・あとかたづけ
try("battle button under quests", function()
	local u = cctx.ui
	local B, Q = u.battle, u.quest
	u:setMode("lobby"); u:closeAll()
	u.setQuestOpen(false)
	assert(B.mini.Visible and Q.mini.Visible and B.mini.AbsolutePosition.Y >= Q.mini.AbsolutePosition.Y + Q.mini.AbsoluteSize.Y, "below the quest button")
	B:set(true); assert(B.panel.Visible and not B.mini.Visible and not Q.mini.Visible and not Q.panel.Visible, "opens")
	B:set(false); assert(not B.panel.Visible and B.mini.Visible and Q.mini.Visible, "closes")
	-- クエストが ひらいて いた ときは もとに もどる・重ならない
	u.setQuestOpen(true); assert(B.mini.AbsolutePosition.Y >= Q.panel.AbsolutePosition.Y + Q.panel.AbsoluteSize.Y, "under the open panel")
	B:set(true); assert(not Q.panel.Visible and B.panel.Visible, "one at a time")
	B:set(false); assert(Q.panel.Visible, "quests come back")
	B:set(true); u.setQuestOpen(true); assert(not B.panel.Visible and Q.panel.Visible, "quests take over")
	local ic, got = cctx.quickPlay, nil
	cctx.quickPlay = function(_, on) got = on end
	B:set(true); assert(B.quick.AbsolutePosition.Y < B.rows.room.AbsolutePosition.Y, "play now on top")
	u:_call("quickPlay", not u.quickIn); assert(got == true, "play now")
	cctx.quickPlay = ic; B:set(false)
	u.raidBadge.Visible = false; u.raidBadge.Visible = true; assert(B.rows.raid.Mark.Visible, "raid mark on its row"); u.raidBadge.Visible = false
	for _, k in { "room", "story", "raid", "farm", "practice" } do assert(B.rows[k], k) end
	u.setQuestOpen(false)
end)
try("pet window", function()
	local u = cctx.ui
	local st = cctx.state
	local keep, coins, inv = st.profile, st.coins, __fakeNet.invoke
	st.profile, st.coins = { Coins = 3200, Settings = {}, Pets = { Own = { slime = true }, On = "slime" } }, 3200
	local sent = {}
	__fakeNet.invoke = function(_, n, x)
		table.insert(sent, n .. ":" .. tostring(x))
		if n == "PetBuy" then
			return { ok = true, profile = { Coins = 200, Pets = { Own = { slime = true, [x] = true }, On = x } } }
		elseif n == "PetEquip" then
			return { ok = true, profile = { Pets = { Own = { slime = true, wolf = true }, On = x } } }
		end
		if n == "PetHatch" then
			return { ok = true, pet = { id = "dragon", new = true, xp = 0 }, profile = { Pets = { Own = { slime = true, dragon = true }, On = "slime", Xp = {} } } }
		end
		return { ok = true }
	end
	local PC = require(game:GetService("ReplicatedStorage").Shared.Config.PetConfig)
	local ok, err = pcall(function()
		local P = u.pet
		P:open()
		assert(P.win.Visible and P.sel == "slime" and P.act.Text == "お留守番にする" and P.cards.wolf.tag.Text == "3000", "open")
		P:open("dragon"); assert(P.act.Text == "たまごを見る" and not P.bond.Visible, "egg pet")
		P:_action(); assert(#sent == 0 and P.eggView.Visible and P.eggShop.Visible and not P.act.Visible, "opens the eggs")
		-- 確率・えらぶ 地域
		P._choose = function() return false end; P:refresh()
		local cc, sc = P.eggCards.coin, P.eggCards.star
		assert(cc.head.Text == "出る確率" and cc.rows[3].pct.Text == "15%" and sc.rows[1].pct.Text == "35%", "odds")
		P._choose = function() return true end; P:refresh()
		assert(cc.rows[3].pct.Text == "15%" and sc.head.Text == "中身を選べる" and sc.rows[1].pct.Text == "選ぶ", "choose")
		st.profile.Diamonds = 100
		P:_buyEgg(PC.egg("star")); assert(#sent == 0 and not P.eggSure, "must choose")
		P.pick = "bee"; P:_buyEgg(PC.egg("star")); assert(#sent == 0 and P.eggSure == "star", "egg asks first")
		P:_buyEgg(PC.egg("star")); assert(table.remove(sent) == "PetEgg:star", "egg bought")
		P:_buyEgg(PC.egg("coin")); P:_buyEgg(PC.egg("coin")); assert(table.remove(sent) == "PetEgg:coin", "coin egg"); st.coins = 3200
		-- あたためて いる → かえす
		st.profile.Pets.Egg = { Id = "coin", Left = 2 }; P:refresh()
		assert(P.warm.Visible and not P.eggShop.Visible and P.warmBar.Visible and not P.warmBtn.Visible and not P.dot.Visible, "warming")
		st.profile.Pets.Egg.Left = 0; P:refresh()
		assert(P.warmBtn.Visible and P.dot.Visible, "ready")
		P:_hatch()
		assert(sent[1] == "PetHatch:nil" and P.born and P.warmBtn.Text == "OK" and st.profile.Pets.Own.dragon and not P.dot.Visible, "hatched")
		P:open("dragon"); assert(not P.eggView.Visible and P.act.Visible and P.bond.Visible and P.act.Text == "連れていく", "back")
		table.clear(sent)
		P:open("fire"); P:_action(); assert(#sent == 0 and not P.sure, "too expensive")
		P:open("wolf"); P:_action(); assert(#sent == 0 and P.sure, "asks first")
		P:_action(); assert(sent[1] == "PetBuy:wolf" and st.profile.Pets.On == "wolf" and st.coins == 200, "bought")
		assert(P.cards.wolf.tag.Text == "お供中" and P.cards.slime.tag.Text == "仲間", "tags")
		P:_action(); assert(sent[2] == "PetEquip:" and P.act.Text == "連れていく", "left at home")
		-- 進化：絵・名前・「乗る」ボタン
		assert(not P.ride.Visible, "no ride yet")
		st.profile.Pets = { Own = { slime = true, wolf = true }, On = "wolf", Xp = { wolf = 550 } }
		P:open("wolf")
		assert(P.ride.Visible and P.name.Text == PC.get("wolf").Name2 and P.pic.Image == require(game:GetService("ReplicatedStorage").Shared.Art).Pet.wolf2, "evolved look")
		local rode, r0, s0 = nil, cctx.riding, cctx.setRide
		cctx.setRide = function(_, on) rode = on end
		cctx.riding = function() return false end
		assert(P.ride:IsDescendantOf(P.win) and not P.foot.Visible and P.ride.Text == "乗る", "ride button in the pet window")
		P:toggleRide(); assert(rode == true and not P.win.Visible and #sent == 2, "get on, window closes")
		cctx.riding = function() return true end
		P:open("wolf"); assert(P.ride.Text == "降りる", "off label"); P:toggleRide(); assert(rode == false, "get off")
		cctx.riding, cctx.setRide = r0, s0
		P:open("slime"); assert(not P.ride.Visible and P.foot.Visible, "not evolved")
		-- るすばん中の ペットは、つれて いってから 乗る
		cctx.riding, cctx.setRide = function() return false end, function(_, on) rode = on end
		st.profile.Pets.On = ""; P:open("wolf"); assert(P.ride.Visible, "can ride from home")
		P:toggleRide(); assert(table.remove(sent) == "PetEquip:wolf" and rode == true, "takes it along first")
		cctx.riding, cctx.setRide = r0, s0
		st.profile.Pets = { Own = { slime = true, wolf = true }, On = "", Xp = {} }; P:open("wolf")
		cctx.pet.others = true; P:setOthers(true)
		P:toggleOthers(); assert(cctx.pet.others == false and sent[3] == "SetPets:false" and u.petsBtn.Text == "非表示", "hide others")
		P:toggleOthers(); assert(cctx.pet.others == true and u.petsBtn.Text == "表示", "show others")
		assert(u:anyOpen(), "counts as a window")
		u:closeAll(); assert(not P.win.Visible, "closes")
		for _, d in require(game:GetService("ReplicatedStorage").Shared.Config.PetConfig).List do assert(require(game:GetService("ReplicatedStorage").Shared.Art).Pet[d.Id], d.Id .. " art") end
	end)
	__fakeNet.invoke, st.profile, st.coins = inv, keep, coins
	u.pet._choose = nil
	assert(ok, err)
end)
try("sitting on a pet", function()
	local PO = __req("Pose")
	local r = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	r.HumanoidRootPart.Anchored = true
	r.Parent = workspace
	assert(PO.seatDrop(r) > 0.3 and PO.seatDrop(r) < 2.5, "seat drop " .. PO.seatDrop(r))
	for _, n in { "straddle", "sit" } do
		for _ = 1, 30 do PO.ride(r, n, 2); PO._step(); task.wait() end
		local j = r.LowerTorso.Root
		assert(math.abs(j.Transform.Y - 2) < 0.1, n .. " lifts the body " .. j.Transform.Y)
		assert(math.abs(select(1, r.RightUpperLeg.RightHip.Transform:ToOrientation())) > 0.7, n .. " bends the legs")
	end
	PO.ride(r, nil)
	assert(PO._rides[r] == nil and math.abs(r.LowerTorso.Root.Transform.Y) < 0.1, "stands up")
	r:Destroy()
end)
try("dark covers reach the screen edges", function()
	-- スマホの 切り欠き（左右 50〜60）まで 黒い 帯や 幕が とどく
	assert(ui.gui.ClipToDeviceSafeArea == false, "clips to the safe area")
	local W = ui.gui.AbsoluteSize.X
	local rep = __req("Replay").new({}, ui)
	local S = rep:_screen()
	local list = { results = ui.res.shade, bar1 = S.bars[1], bar2 = S.bars[2], pass = ui.pass.bg, phone = ui.gui:FindFirstChild("PhoneShade") }
	for k, f in list do
		local x, w = f.AbsolutePosition.X - ui.gui.AbsolutePosition.X, f.AbsoluteSize.X
		assert(x <= -100 and x + w >= W + 100, k .. " " .. x .. " " .. w)
		local p = f.Parent
		while p:IsA("GuiObject") do
			assert(not p.ClipsDescendants, k .. " clipped")
			p = p.Parent
		end
	end
	local n = 0
	for _, d in ui.gui:GetDescendants() do
		n += d.Name == "Edge" and 1 or 0
	end
	assert(n >= 8, "edges " .. n)
	S.root:Destroy()
end)
try("pet follows its owner", function()
	local P, CS = __req("PetFX"), game:GetService("CollectionService")
	P.clear()
	P.lane = false
	local floor = Instance.new("Part"); floor.Anchored, floor.Size, floor.Position = true, Vector3.new(120, 2, 40), Vector3.new(3000, 99, 0); floor.Parent = workspace
	local m = Instance.new("Model"); m.Name = "PetOwner"
	local root = Instance.new("Part"); root.Name, root.Size, root.Anchored, root.CanCollide = "HumanoidRootPart", Vector3.new(2, 2, 1), true, false
	root.CFrame = CFrame.lookAt(Vector3.new(3000, 103, 0), Vector3.new(3001, 103, 0)); root.Parent = m
	local hu = Instance.new("Humanoid"); hu.HipHeight = 2; hu.Parent = m
	m:SetAttribute("HA_Pet", "slime"); m.Parent = workspace
	local q = P.add(m)
	assert(q, "pet model")
	local clock = 100
	local function V2(v) return Vector3.new(v.X, 0, v.Z).Magnitude end
	local function run(sec, vx)
		for _ = 1, math.floor(sec * 60) do
			clock += 1 / 60
			root.CFrame += Vector3.new((vx or 0) / 60, 0, 0)
			P._step(1 / 60, clock)
		end
	end
	run(1)
	assert(math.abs(q.pos.Y - 100) < 0.2, "stands on the ground " .. q.pos.Y)
	run(2, 14)
	assert((root.Position - q.pos).Magnitude < 11, "keeps up " .. (root.Position - q.pos).Magnitude)
	run(1.2)
	assert((root.Position - q.pos).Magnitude < 6, "comes back")
	for _, p in q.model:GetDescendants() do
		if p:IsA("BasePart") then assert(p.Anchored and not p.CanCollide and not p.CanTouch, "no hit box") end
	end
	-- しぐさ：顔が かわって、もとに もどる
	P.act(m, "pet"); run(0.5)
	assert(q.parts.Happy.p.Transparency == 0 and q.parts.Eyes.p.Transparency == 1, "happy face")
	run(3)
	assert(q.parts.Happy.p.Transparency == 1 and q.act == nil, "back to normal")
	for _, k in { "hurt", "ult", "win", "love" } do P.act(m, k); run(3); assert(q.act == nil and math.abs(q.s) < 0.2, k) end
	-- 足場が ない ときは あわで うかぶ・遠くへ ワープしたら すぐ 来る
	P.lane = true
	root.CFrame = CFrame.new(3000, 160, 0); run(1)
	assert(q.bub > 0.8 and (root.Position - q.pos).Magnitude < 8, "floats in a bubble")
	-- ほかの 人の ペットを 消す
	P.others = false; run(0.1); assert(q.model.Parent == nil, "hidden")
	P.others = true; run(0.1); assert(q.model.Parent ~= nil, "shown")
	-- ほかの 5匹：ついて くる・しぐさ・部品が はなれない
	P.lane = false
	for _, kind in { "wolf", "fire", "bee", "rabbit", "dragon" } do
		root.CFrame = CFrame.lookAt(Vector3.new(2960, 103, 0), Vector3.new(2961, 103, 0))
		m:SetAttribute("HA_Pet", kind)
		q = P.add(m)
		assert(q and q.parts.Eyes and q.parts.Body, kind .. " model")
		run(1); run(2, 14)
		assert((root.Position - q.pos).Magnitude < 12, kind .. " keeps up " .. (root.Position - q.pos).Magnitude)
		run(1.5)
		assert((root.Position - q.pos).Magnitude < 7, kind .. " comes back")
		for _, k in { "pet", "hurt", "ult", "win", "love" } do
			P.act(m, k); run(0.6)
			for n, t in q.parts do assert((t.p.Position - q.pos).Magnitude < 6, kind .. " " .. n .. " is off in " .. k) end
			run(2.5); assert(q.act == nil, kind .. k)
		end
		run(22); assert(q.parts.Sleep.p.Transparency == 0, kind .. " sleeps")
	end
	-- 進化した 6匹：大きく なる・しぐさ・乗る・おりる
	m:SetAttribute("HA_PetLv", 10)
	for _, kind in { "slime", "wolf", "fire", "bee", "rabbit", "dragon" } do
		root.CFrame = CFrame.lookAt(Vector3.new(2960, 103, 0), Vector3.new(2961, 103, 0))
		m:SetAttribute("HA_Pet", kind); m:SetAttribute("HA_Ride", nil)
		q = P.add(m)
		assert(q and q.form == kind .. "2" and q.parts.Eyes and q.parts.Body, kind .. " evolved model")
		run(1.5)
		for _, k in { "pet", "hurt", "ult", "win", "love" } do
			P.act(m, k); run(0.6)
			for n, t in q.parts do assert((t.p.Position - q.pos).Magnitude < 8, kind .. "2 " .. n .. " is off in " .. k) end
			run(2.5); assert(q.act == nil, kind .. "2 " .. k)
		end
		m:SetAttribute("HA_Ride", true); run(1)
		assert(q.ride and math.abs(q.k - q.ride.k) < 0.05, kind .. " big enough to ride " .. q.k)
		run(1.5, 24)
		assert(V2(root.Position - q.pos) < 0.5, kind .. " stays under the rider")
		P.act(m, "ult"); assert(q.act == nil, "no jumping while riding")
		for n, t in q.parts do assert((t.p.Position - root.Position).Magnitude < 10, kind .. "2 " .. n .. " is off while riding") end
		P.lane = true; run(0.1); assert(not q.ride, kind .. " gets off in a match"); P.lane = false; run(0.2)
		m:SetAttribute("HA_Ride", nil); run(2)
		assert(not q.ride and q.k < 1.2 and (root.Position - q.pos).Magnitude < 7, kind .. " follows again")
	end
	m:Destroy(); run(0.1)
	assert(next(P.pets) == nil, "cleaned up")
	run(2); assert(#workspace.HA_Pets:GetChildren() == 0, "bits left")
	floor:Destroy(); P.lane = false
end)
task.wait(1)
for _, m in logErr do
	fails += 1
	table.insert(L, "LOGERR " .. m)
end
table.insert(L, 1, ("fails=%d"):format(fails))
return table.concat(L, "\n")
