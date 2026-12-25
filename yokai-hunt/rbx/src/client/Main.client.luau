--!strict
-- 操作・カメラ・当たりの判定・演出
local Players, RS, UIS, Run, Http, Lighting = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("UserInputService"), game:GetService("RunService"), game:GetService("HttpService"), game:GetService("Lighting")
local Shared = RS:WaitForChild("Shared")
local me = Players.LocalPlayer
local Hud = require(script.Parent:WaitForChild("Hud"))
game:GetService("ScriptContext").Error:Connect(function(m) Hud.fault(string.sub(m, 1, 220)) end)
if not game:IsLoaded() then game.Loaded:Wait() end -- 共有の部品が全部届くまで待つ
local C, Rules = require(Shared.Config), require(Shared.Rules)
local M, S = C.M, C.slash
local Fx, Puppet = require(script.Parent:WaitForChild("Fx")), require(script.Parent:WaitForChild("Puppet"))
pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Health, false); game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end)
local net, State = RS:WaitForChild("Net", 120), RS:WaitForChild("State", 120)
local Act, Hit, Struck, FxR = net:WaitForChild("Act"), net:WaitForChild("Hit"), net:WaitForChild("Struck"), net:WaitForChild("Fx")
-- 模型は中身が少しずつ届くので、サーバーが数えた数だけ揃うまで待つ（途中で組み立てると骨が足りない）
local models = RS:WaitForChild("Models", 120)
local map = workspace:WaitForChild("Map", 60)
local waited = 0
while waited < 40 do
	local n, all = #models:GetDescendants() + #map:GetDescendants(), models:GetAttribute("N") and map:GetAttribute("N") and models:GetAttribute("N") + map:GetAttribute("N")
	if all and n >= all then break end
	Hud.loading(0.15 + 0.35 * (all and n / all or 0), "切り株の広場へ向かっています")
	waited += task.wait(0.1)
end
-- 絵の読み込みは先に進めておくが、終わりまでは待たない（遅い回線で止まらないように）
local since, list = os.clock(), {}
for _, o in models:GetDescendants() do if o:IsA("MeshPart") or o:IsA("SurfaceAppearance") then table.insert(list, o) end end
local got = 0
for _, o in list do task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync({ o }) end); got += 1 end) end
while got < #list and os.clock() - since < 12 do Hud.loading(0.5 + 0.45 * got / #list, "絵を読み込んでいます"); task.wait(0.1) end
Hud.loading(0.97, "霧の中へ……")
local cam = workspace.CurrentCamera
local now = function() return workspace:GetServerTimeNow() end
local ground = function(r: BasePart): CFrame return r.CFrame * CFrame.new(0, -2.8, 0) end
local phase = function(): string return State:GetAttribute("Phase") end

---------------------------------------------------------------- 赤鬼
local oni = Puppet.new("oni")
local ROOTS = {}
for _, n in { "idle", "walk", "sweep", "backhand", "slam", "stomp", "charge", "roar", "stagger", "kneel", "release" } do ROOTS[n] = Puppet.load("oni", n) end
local BLADES = { sweep = require(Shared.Motion.oni.sweep_blade), backhand = require(Shared.Motion.oni.backhand_blade), slam = require(Shared.Motion.oni.slam_blade) }
local plan: any = nil
local bossCF, bossE, slip, slipYaw = CFrame.identity, 0, Vector3.zero, 0
local bossFreeze, judged, cues, lastE = 0, {} :: { [string]: boolean }, {} :: { [string]: boolean }, 0
local clubTrail = Fx.trail(1, Color3.fromRGB(190, 180, 165), 0.22)
local groove = Fx.trail(1, Color3.fromRGB(24, 20, 17), 7) -- 引きずった溝
groove.trail.FaceCamera, groove.trail.LightEmission, groove.trail.LightInfluence = false, 0, 1
groove.trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.8, 0.4), NumberSequenceKeypoint.new(1, 1) })
local dragSnd = Fx.sound("drag", oni.model:FindFirstChildWhichIsA("BasePart"), 0, 1, true)
local function readPlan()
	local s = State:GetAttribute("Plan")
	if not s then return end
	local p = Http:JSONDecode(s :: string)
	local old = plan
	plan = p
	if old then
		local x, z, y = Rules.pose(p, now(), ROOTS[p.clip], M)
		local v = Vector3.new(bossCF.X - x, 0, bossCF.Z - z)
		slip = v.Magnitude < 14 and v or Vector3.zero -- 通信の遅れで出る小さなずれは、滑らかに消す
		local _, cy = bossCF:ToOrientation()
		slipYaw = v.Magnitude < 14 and Rules.wrap(cy - y) or 0
	end
	if not old or old.id ~= p.id then
		cues, lastE = {}, 0
		oni:play(p.clip, { fade = (p.clip == "stagger" and 0.05) or (p.clip == "backhand" and 0.1) or 0.2, speed = p.s })
	end
end
State:GetAttributeChangedSignal("Plan"):Connect(readPlan)
readPlan()
-- 鬼の体：刃が触れたかを調べる太い線（m）
local BODY = { { "Hips", "Chest", 0.44, "body" }, { "Chest", "Head", 0.34, "body" }, { "Head", "Head", 0.42, "horn" }, { "UpperArmL", "HandL", 0.20, "body" }, { "UpperArmR", "HandR", 0.20, "body" }, { "ThighL", "FootL", 0.24, "body" }, { "ThighR", "FootR", 0.24, "body" } }
local function touchBoss(a: Vector3, b: Vector3): (string?, Vector3?)
	local best, part, pos = 1e9, nil, nil
	for _, q in BODY do
		local p1, p2 = oni:at(q[1]).Position, oni:at(q[2]).Position
		if q[4] == "horn" then p1 += Vector3.new(0, 0.35 * M, 0); p2 = p1 + Vector3.new(0, 0.5 * M, 0) end
		local d, at = Rules.segDist(a, b, p1, p2)
		d -= q[3] * M
		if d < 0.12 * M and d < best then best, part, pos = d, q[4], at end
	end
	return part, pos
end

---------------------------------------------------------------- 狩人（自分と仲間）
type Actor = any
local actors: { [Player]: Actor } = {}
local BLADE0, BLADE1 = 0.207, 0.661
local function newActor(p: Player): Actor
	local a = { puppet = Puppet.new("hero"), player = p, legW = 0, legT = 0, legYaw = 0, stamp = "", step = 0, trail = Fx.trail(1, Color3.fromRGB(255, 246, 232), 0.12), drawn = false, busy = false }
	a.puppet:play("idle")
	return a
end
local function dropActor(p: Player)
	local a = actors[p]
	if a then a.puppet:destroy(); a.trail.part:Destroy(); actors[p] = nil end
end
Players.PlayerRemoving:Connect(dropActor)

local st = { mode = "free", name = "", t = 0, buffer = nil :: string?, bufferT = 0, drawn = false, parryT = -9, dodgeT = -9, lastFight = 0, dir = Vector3.zero, hitDone = false, rx = 0, rz = 0, safe = 0, kick = Vector3.zero, heavyHeld = false, lunge = 0 }
local lock = true
local yaw, pitch = math.pi, math.rad(-8)
local function root(): (BasePart?, Humanoid?)
	local c = me.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?, c and c:FindFirstChildOfClass("Humanoid")
end
local SPEED = { draw = 1.9, sheathe = 2.0, parry = 1, dodge = 1.05, drink = 1.7, hurt = 1, down = 1 }
local FROM = { drink = 0.25 }
local CLIP = { drink = "lift_cloth" }
local FREE = { draw = 0.95, sheathe = 2.35, parry = 0.62, dodge = 0.58, drink = 2.75, hurt = 0.55 }
local function begin(name: string)
	local a = actors[me]
	if not a then return end
	local s = S[name]
	st.mode, st.name, st.t, st.hitDone, st.rx, st.rz = "act", name, FROM[name] or 0, false, 0, 0
	st.drawn = name ~= "sheathe" and name ~= "drink"
	a.puppet:play(CLIP[name] or name, { fade = name == "parry" and 0.04 or name == "hurt" and 0.05 or 0.1, speed = s and s.speed or SPEED[name] or 1, from = FROM[name] or 0, restart = true })
	if name ~= "down" then Act:FireServer(name, now()) end
	local r = root()
	if r then
		if name == "slash1" or name == "slash2" or name == "slash3" then Fx.sound("swing", r, 0.5, name == "slash3" and 0.85 or 1)
		elseif name == "heavy" then Fx.sound("sheathe", r, 0.4) elseif Shared.Assets and ({ draw = 1, dodge = 1, drink = 1, sheathe = 1 })[name] then Fx.sound(name, r, 0.5) end
	end
	-- 狙いへ体を向け、少しだけ踏み込みを伸ばす
	st.lunge = 0
	if s and r and plan and (phase() == "fight" or phase() == "purge") then
		local v = Vector3.new(bossCF.X - r.Position.X, 0, bossCF.Z - r.Position.Z)
		if v.Magnitude < 6.5 * M then
			st.face = Rules.yawTo(v.X, v.Z)
			st.lunge = math.clamp(v.Magnitude / M - 2.0, 0, 1.3)
		end
	end
end
local function moveDir(): Vector3
	local _, h = root()
	return h and h.MoveDirection or Vector3.zero
end
local function can(name: string): boolean
	if st.mode == "down" then return false end
	if st.mode == "free" then return true end
	local s = S[st.name]
	if name == "dodge" then return st.name ~= "hurt" and st.name ~= "dodge" and (not s or st.t < s.from * 0.55 or st.t > s.to) or st.t > (FREE[st.name] or 9) end
	if name == "parry" then return (s ~= nil and (st.t < s.from * 0.6 or st.t > s.to + 0.04)) or st.name == "draw" or st.t > (FREE[st.name] or 9) * 0.8 end
	if S[name] then return s ~= nil and st.t >= s.cancel or not s and st.t > (FREE[st.name] or 9) * 0.92 end
	return false
end
local function try(name: string)
	if phase() == "purge" and (name == "attack" or name == "heavy") then
		local r = root()
		if r and (r.Position - bossCF.Position).Magnitude < 5.5 * M and now() - (State:GetAttribute("PhaseAt") or 0) > 1.6 and not st.purged then
			st.purged = true
			Act:FireServer("purge", now())
			begin("heavy")
		end
		return
	end
	if name == "attack" then
		if not st.drawn and st.mode == "free" then begin("draw"); st.buffer, st.bufferT = "attack", os.clock() + 0.3; return end
		local s = st.mode == "act" and S[st.name]
		local n = s and s.next or "slash1"
		if can(n) then begin(n); return end
	elseif name == "drink" then
		if st.mode == "free" and (me:GetAttribute("Drinks") or 0) > 0 and (me:GetAttribute("HP") or 0) < 100 then begin("drink") end
		return
	elseif can(name) then
		if name == "parry" then st.parryT = os.clock()
		elseif name == "dodge" then
			st.dodgeT = os.clock()
			local d = moveDir()
			local r = root()
			st.dir = d.Magnitude > 0.1 and d.Unit or (r and -r.CFrame.LookVector or Vector3.zero)
		end
		begin(name)
		return
	end
	st.buffer, st.bufferT = name, os.clock()
end

---------------------------------------------------------------- 入力
local sprint = false
Hud.press.attack = function(d) if d then try("attack") end end
Hud.press.heavy = function(d) if d then try("heavy") end end
Hud.press.parry = function(d) if d then try("parry") end end
Hud.press.dodge = function(d) if d then try("dodge") end end
Hud.press.drink = function(d) if d then try("drink") end end
Hud.press.lock = function(d) if d then lock = not lock end end
local KEYS: { [any]: string } = { [Enum.KeyCode.F] = "parry", [Enum.KeyCode.Space] = "dodge", [Enum.KeyCode.R] = "drink", [Enum.KeyCode.ButtonX] = "attack", [Enum.KeyCode.ButtonY] = "heavy", [Enum.KeyCode.ButtonL1] = "parry", [Enum.KeyCode.ButtonA] = "dodge", [Enum.KeyCode.DPadUp] = "drink", [Enum.KeyCode.ButtonR3] = "lock", [Enum.KeyCode.T] = "lock" }
UIS.InputBegan:Connect(function(i, used)
	if i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonA then used = false end
	if used then return end
	if i.KeyCode == Enum.KeyCode.LeftShift or i.KeyCode == Enum.KeyCode.ButtonL3 then sprint = true end
	local k = KEYS[i.KeyCode]
	if i.UserInputType == Enum.UserInputType.MouseButton1 then k = "attack" elseif i.UserInputType == Enum.UserInputType.MouseButton2 then k = "heavy" elseif i.UserInputType == Enum.UserInputType.MouseButton3 then k = "lock" end
	if k and Hud.press[k] then Hud.press[k](true) end
end)
UIS.InputEnded:Connect(function(i) if i.KeyCode == Enum.KeyCode.LeftShift or i.KeyCode == Enum.KeyCode.ButtonL3 then sprint = false end end)
local stick = Vector2.zero
UIS.InputChanged:Connect(function(i, used)
	if i.UserInputType == Enum.UserInputType.MouseMovement then yaw -= i.Delta.X * 0.0042; pitch -= i.Delta.Y * 0.0035
	elseif i.KeyCode == Enum.KeyCode.Thumbstick2 then stick = i.Position.Magnitude > 0.15 and Vector2.new(i.Position.X, i.Position.Y) or Vector2.zero end
end)
UIS.TouchMoved:Connect(function(i, used)
	if used or i.Position.X < cam.ViewportSize.X * 0.4 then return end
	yaw -= i.Delta.X * 0.007
	pitch -= i.Delta.Y * 0.005
end)

---------------------------------------------------------------- 打たれる・受ける
local function knocked(dmg: number, from: Vector3, kind: string)
	local r = root()
	if not r or st.mode == "down" then return end
	local v = r.Position - from
	v = Vector3.new(v.X, 0, v.Z)
	st.kick = (v.Magnitude > 0.1 and v.Unit or -r.CFrame.LookVector) * (kind == "push" and 26 or kind == "block" and 12 or dmg > 45 and 44 or 27)
	st.safe = os.clock() + C.player.safe
	if kind ~= "push" and kind ~= "block" then
		st.buffer = nil
		begin("hurt")
		Fx.sound("hurt", r, 0.9)
		Hud.flash(nil, 0.55)
		Fx.hit(dmg > 45 and 1.5 or 1)
	else
		Fx.hit(0.5)
	end
end
local PARRY = Hud.touch and C.player.parryTouch or C.player.parry
local function parried(pos: Vector3)
	Fx.sound("parry", nil, 1)
	Fx.sparks(pos, 1.4)
	Fx.hit(0.8)
	Hud.flash(Color3.fromRGB(255, 240, 210), 0.72)
	local a = actors[me]
	if a then a.puppet.freeze = 0.13 end
	bossFreeze = 0.13
	st.t = math.max(st.t, 0.42) -- すぐ反撃へ移れる
end
local function judge(r: BasePart)
	if not plan or not plan.attack or st.mode == "down" or phase() ~= "fight" then return end
	local def = C.attacks[plan.attack]
	local t = now()
	local x, z, y, e = Rules.pose(plan, t, ROOTS[plan.clip], M)
	for hi, h in def.hits do
		local key = plan.id .. ":" .. hi
		if not judged[key] and e >= h.from and e <= h.to and not (h.rage and not plan.rage) then
			local hit, at = false, r.Position
			if h.kind == "club" then
				local cf = CFrame.new(plan.x, 0, plan.z) * CFrame.Angles(0, plan.yaw1, 0)
				for k = 0, 2 do -- 1コマの間も飛ばさない
					local x1, y1, z1, x2, y2, z2 = Rules.blade(BLADES[plan.clip], math.max(h.from, e - k * 0.011))
					local d, p = Rules.segDist(cf * (Vector3.new(x1, y1, z1) * M), cf * (Vector3.new(x2, y2, z2) * M), r.Position - Vector3.new(0, 1.7, 0), r.Position + Vector3.new(0, 1.7, 0))
					if d < 0.40 * M then hit, at = true, p break end
				end
			else
				local cx, cz = x, z
				if h.kind == "circle" then
					local _, _, _, x2, _, z2 = Rules.blade(BLADES.slam, 1.31)
					local q = CFrame.new(plan.x, 0, plan.z) * CFrame.Angles(0, plan.yaw1, 0) * Vector3.new(x2 * M, 0, z2 * M)
					cx, cz = q.X, q.Z
				end
				hit = Rules.areaHit(h, e, (r.Position.X - cx) / M, (r.Position.Z - cz) / M, y)
				at = r.Position:Lerp(Vector3.new(x, r.Position.Y, z), 0.3)
			end
			if hit then
				judged[key] = true
				local c = os.clock()
				local dodge = st.name == "dodge" and c - st.dodgeT > C.player.dodgeFrom and c - st.dodgeT < C.player.dodgeTo
				local g = h.parry and Rules.guard(c - st.parryT, PARRY, C.player.parryLate) or "none"
				if h.kind == "push" then knocked(0, bossCF.Position, "push")
				elseif c < st.safe or dodge then Struck:FireServer(plan.id, hi, "dodge")
				elseif g == "parry" then Struck:FireServer(plan.id, hi, "parry"); parried(at)
				elseif g == "block" then Struck:FireServer(plan.id, hi, "block"); Fx.sparks(at, 0.6); Fx.sound("cut", at, 0.6, 0.7); knocked(5, bossCF.Position, "block")
				else Struck:FireServer(plan.id, hi, "hit"); knocked(h.dmg, bossCF.Position, h.kind) end
			end
		end
	end
end

---------------------------------------------------------------- 鬼の音と土煙（動きの時刻に合わせる）
local function once(k: string, e: number, t: number): boolean
	if not cues[k] and e >= t and e < t + 0.5 then cues[k] = true; return true end
	return false
end
local function oniCues(e: number, x: number, z: number, y: number)
	local pos, clip = Vector3.new(x, 0, z), plan.clip
	local near = function(k: number): number return k * math.clamp(1.25 - (cam.CFrame.Position - pos).Magnitude / 90, 0.15, 1) end
	if clip == "sweep" then
		if once("g", e, 0.25) then Fx.sound("grunt", pos, 0.7) end
		if once("w", e, 0.88) then Fx.sound("club", pos, 1) end
	elseif clip == "backhand" then
		if once("w", e, 0.46) then Fx.sound("grunt", pos, 0.6, 1.1); Fx.sound("club", pos, 1, 1.1) end
	elseif clip == "slam" then
		if once("g", e, 0.35) then Fx.sound("grunt", pos, 0.8, 0.85) end
		if once("w", e, 0.98) then Fx.sound("club", pos, 0.9, 0.9) end
		if once("i", e, 1.31) then
			local _, _, _, x2, _, z2 = Rules.blade(BLADES.slam, 1.31)
			local q = CFrame.new(plan.x, 0, plan.z) * CFrame.Angles(0, plan.yaw1, 0) * Vector3.new(x2 * M, 0, z2 * M)
			Fx.sound("slam", q, 1); Fx.dust(q, 1.6); Fx.rocks(q, 9, 1); Fx.hit(near(1.7))
			if plan.rage then
				Fx.sound("crack", q, 0.9)
				local h = C.attacks.slam.hits[3]
				for i = 1, h.n do local lx, lz = Rules.dir(Rules.lineYaw(plan.yaw1, i, h.n, h.spread)); Fx.fissure(pos, Vector3.new(lx, 0, lz), h.len * M, h.speed * M) end
			end
		end
	elseif clip == "stomp" then
		if once("g", e, 0.35) then Fx.sound("grunt", pos, 0.6, 0.95) end
		if once("i", e, 1.04) then Fx.sound("stomp", pos, 1); Fx.ring(pos, 6 * M, 0.42); Fx.rocks(pos, 5, 0.7); Fx.hit(near(1.3)) end
	elseif clip == "roar" then
		if once("r", e, 0.85) then Fx.sound("roar", pos, 1); Fx.dust(pos, 1.4) end
		if e > 0.9 and e < 1.95 then Fx.hit(near(0.7)) end
	elseif clip == "kneel" then
		if once("k", e, 0.75) then Fx.sound("stomp", pos, 0.7, 1.2); Fx.dust(pos, 1); Fx.hit(near(0.7)) end
	elseif clip == "release" then
		if once("k", e, 0.8) then Fx.sound("stomp", pos, 0.6, 1); Fx.dust(pos, 1) end
	end
end

---------------------------------------------------------------- サーバーからの知らせ
local battle = Fx.sound("battle", nil, 0, 1, true)
local forest = Fx.sound("forest", nil, 0.35, 1, true)
FxR.OnClientEvent:Connect(function(k, a, b, c, d, n)
	if k == "hurt" and a == me then
		if (me:GetAttribute("HP") or 1) <= 0 or b >= 999 then return end
		if c == "late" then knocked(b, bossCF.Position, "hit") end
	elseif k == "hurt" then
		local r = a.Character and a.Character:FindFirstChild("HumanoidRootPart")
		if r then Fx.sound("hurt", r, 0.6); local q = actors[a]; if q and c ~= "block" then q.puppet:play("hurt", { fade = 0.05, restart = true }) end end
	elseif k == "cut" and a ~= me then
		Fx.ink(d, Vector3.zero, b == "heavy" and 1.6 or 1)
		Fx.sound(b == "heavy" and "cut_heavy" or "cut", d, 0.6)
	elseif k == "parry" and a ~= me then
		local r = a.Character and a.Character:FindFirstChild("HumanoidRootPart")
		if r then Fx.sparks(r.Position + r.CFrame.LookVector * 2, 1); Fx.sound("parry", r.Position, 0.7) end
	elseif k == "break" then Fx.sound("break", bossCF.Position, 0.9); Hud.tip("体勢が崩れた。斬り込め")
	elseif k == "horn" then
		Fx.sound("break", a, 1, 0.8); Fx.sparks(a, 1.5); Fx.rocks(a, 3, 0.4); Fx.hit(1)
		Hud.tip("角を断った")
		for _, n2 in { "M_HornL" } do local h = oni.model:FindFirstChild(n2, true); if h then h.Transparency = 1; for _, o in h:GetChildren() do if o:IsA("SurfaceAppearance") then o:Destroy() end end end end
	elseif k == "crash" then Fx.sound("slam", a, 0.9, 1.15); Fx.dust(a, 1.6); Fx.rocks(a, 7, 0.8); Fx.hit(1.2); Hud.tip("切り株に激突した。いまだ")
	elseif k == "purgeCut" then Fx.sound("cut_heavy", bossCF.Position, 0.7)
	elseif k == "purged" then
		Fx.papers(a, 150); Fx.sound("bell", nil, 0.9); Hud.flash(Color3.fromRGB(240, 238, 228), 0.25)
		for _, p in oni.model:GetDescendants() do if p:IsA("BasePart") then p.Transparency = 1; for _, o in p:GetChildren() do if o:IsA("SurfaceAppearance") then o.Parent = nil end end end end
		st.gone = true
	end
end)
local function restoreOni()
	oni:destroy()
	oni = Puppet.new("oni")
	dragSnd = Fx.sound("drag", oni.model:FindFirstChildWhichIsA("BasePart"), 0, 1, true)
	if plan then oni:play(plan.clip, { speed = plan.s }) end
	st.gone = false
end
local HELP = Hud.touch and "左で歩く　右下のボタンで斬る・見切る・避ける" or "左クリック 斬る　右クリック 居合の溜め斬り　F 見切り　Space 避ける\nShift 走る　R 水を飲む　T 注視"
local lastPhase = ""
local function onPhase()
	local p = phase()
	if p == lastPhase then return end
	local before = lastPhase
	lastPhase = p
	if p == "wait" then
		judged = {}
		st.purged = false
		if before ~= "" and before ~= "loading" then restoreOni() end
		Hud.result(nil)
		Hud.veil(0, 0); task.wait(0.4); Hud.veil(1, 1.6)
		Hud.title("切り株の広場", "霧の奥から、鉄を引きずる音がする", 4.5)
		Hud.tip(HELP)
	elseif p == "intro" then Hud.tip("")
	elseif p == "fight" then Hud.title("赤鬼", "", 2.2); task.delay(3, function() if phase() == "fight" then Hud.tip("金棒が当たる寸前に「見切り」で受け流せる") end end); task.delay(10, function() if phase() == "fight" then Hud.tip("") end end)
	elseif p == "purge" then
		st.purged = false
		Hud.tip("膝をついた赤鬼に近づき、最後の一太刀で祓う（斬る）")
	elseif p == "win" then
		Hud.tip("")
		task.delay(2.2, function() Hud.title("祓い了", "「……うちの子は、飯、食えてるか」", 9); Hud.result(C.drops) end)
	elseif p == "lose" then Hud.tip(""); Hud.title("影に呑まれた", "霧が、もう一度だけ道を開く", 5); Hud.veil(0.25, 3) end
end
State:GetAttributeChangedSignal("Phase"):Connect(function() task.spawn(onPhase) end)
local function hudBoss()
	local p = phase()
	Hud.boss(p == "fight" or p == "intro" or p == "purge", State:GetAttribute("HP") or 0, State:GetAttribute("MaxHP") or 1, State:GetAttribute("Posture") or 0, State:GetAttribute("Lives") or 3)
end
for _, k in { "HP", "MaxHP", "Posture", "Lives", "Phase" } do State:GetAttributeChangedSignal(k):Connect(hudBoss) end
local function hudMe() Hud.me(me:GetAttribute("HP") or 100, me:GetAttribute("Jinki") or 0, me:GetAttribute("Drinks") or 0) end
for _, k in { "HP", "Jinki", "Drinks" } do me:GetAttributeChangedSignal(k):Connect(hudMe) end
hudMe(); hudBoss()
me:GetAttributeChangedSignal("Down"):Connect(function()
	if me:GetAttribute("Down") then begin("down"); st.mode = "down"; Hud.veil(0.35, 2.4) else st.mode, st.drawn = "free", false; Hud.veil(1, 1) end
end)
me.CharacterAdded:Connect(function() st.mode, st.name, st.drawn, st.buffer = "free", "", false, nil; yaw = math.pi; pitch = math.rad(-8); if actors[me] then actors[me].puppet:play("idle", { restart = true, fade = 0 }) end end)

---------------------------------------------------------------- 毎コマ
-- 金棒や太刀の跡
local function setTrail(t: any, a: Vector3, b: Vector3, on: boolean)
	t.part.CFrame = CFrame.new(a)
	t.b.Position = b - a
	t.trail.Enabled = on
end
local CLUB = 2.462 -- 握りから先までの長さ(m)
local function locomote(a: Actor, r: BasePart, dt: number, drawn: boolean, free: boolean): any
	local v = r.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local sp = v.Magnitude / M
	if a.player == me and r.Anchored then sp = 0 end
	if not free then a.legW = math.max(0, a.legW - dt * 9); return a.legW > 0 and { name = "walk", time = a.legT, yaw = a.legYaw, w = a.legW } or nil end
	local p = a.puppet
	if drawn then
		p:play("guard", { fade = 0.22 })
		local on = sp > 0.25
		a.legW += ((on and 1 or 0) - a.legW) * math.min(1, dt * 11)
		if on then
			local l = r.CFrame:VectorToObjectSpace(v)
			local y = math.atan2(-l.X, -l.Z)
			local back = math.abs(y) > 1.9
			if back then y = Rules.wrap(y + math.pi) end
			a.legYaw += Rules.wrap(math.clamp(y, -1.2, 1.2) - a.legYaw) * math.min(1, dt * 12)
			a.legT = (a.legT + dt * sp / 1.28 * (back and -1 or 1)) % (31 / 30)
		end
	else
		a.legW = 0
		if sp > 2.4 then p:play("run", { fade = 0.2, speed = sp / 3.94 }) elseif sp > 0.2 then p:play("walk", { fade = 0.22, speed = sp / 1.28 }) else p:play("idle", { fade = 0.28 }) end
	end
	-- 足音
	if sp > 0.3 then
		a.step += dt * sp
		if a.step > (sp > 2.4 and 1.15 or 0.68) then a.step = 0; Fx.sound("step", r, sp > 2.4 and 0.35 or 0.2) end
	end
	return a.legW > 0.01 and { name = "walk", time = a.legT, yaw = a.legYaw, w = a.legW } or nil
end

local function control(r: BasePart, h: Humanoid, dt: number)
	local a = actors[me]
	local dir = h.MoveDirection
	local dist = (r.Position - bossCF.Position).Magnitude / M
	local face: number? = nil
	h.AutoRotate = false
	if st.mode == "act" then
		if a.puppet.freeze <= 0 then st.t += dt * (S[st.name] and S[st.name].speed or SPEED[st.name] or 1) end
		h.WalkSpeed = 0
		face = st.face
		local g = Puppet.load("hero", CLIP[st.name] or st.name)
		local rx, rz = Rules.root(g, st.t)
		local dx, dz = rx - st.rx, rz - st.rz
		st.rx, st.rz = rx, rz
		local move = r.CFrame:VectorToWorldSpace(Vector3.new(dx, 0, dz) * M)
		if S[st.name] and st.lunge > 0 then
			local s = S[st.name]
			local w = s.to - s.from * 0.4
			if st.t > s.from * 0.4 and st.t < s.to then move += r.CFrame.LookVector * st.lunge * M * dt * s.speed / w end
		end
		if st.name == "dodge" then
			face = Rules.yawTo(st.dir.X, st.dir.Z)
			local u = math.clamp((st.t - 0.03) / 0.42, 0, 1)
			move = st.dir * C.player.dodgeDist * M * (u > 0 and u < 1 and (1 - u) * 2 or 0) * dt * 1.05 / 0.42
		elseif st.name == "drink" and dir.Magnitude > 0.1 then
			h.WalkSpeed = 0.7 * M
		end
		r.CFrame += Vector3.new(move.X, 0, move.Z)
		-- 刃が届いたか
		local s = S[st.name]
		if s and not st.hitDone and st.t >= s.from and st.t <= s.to and (phase() == "fight") then
			local w = a.puppet:at("Weapon")
			for k = 0, 3 do
				local q = a.prevW and a.prevW:Lerp(w, k / 3) or w
				local part, pos = touchBoss(q * Vector3.new(0, BLADE0 * M, 0), q * Vector3.new(0, BLADE1 * M, 0))
				if part and pos then
					st.hitDone = true
					Hit:FireServer(st.name, part, pos)
					local big = st.name == "heavy" or st.name == "slash3"
					Fx.ink(pos, r.CFrame.RightVector * (st.name == "slash1" and -1 or 1), big and 1.7 or 1)
					Fx.sound(big and "cut_heavy" or "cut", pos, 0.9)
					Fx.hit(big and 0.9 or 0.45)
					a.puppet.freeze = big and 0.11 or 0.06 -- 手応え
					bossFreeze = big and 0.09 or 0.045
					break
				end
			end
		end
		if s and st.name == "heavy" and st.t > 0.93 and not st.swung then st.swung = true; Fx.sound("swing_heavy", r, 0.8); Fx.sound("draw", r, 0.35, 1.3) end
		local free = s and s.free or FREE[st.name] or 0.6
		if s and st.t > s.free and dir.Magnitude < 0.1 and not st.buffer then free = Puppet.load("hero", st.name).len end
		if st.t >= free then st.mode, st.name, st.swung = "free", "", false; st.lastFight = os.clock(); if st.face then st.face = nil end end
	elseif st.mode == "free" then
		-- 走る時・離れた時は刀を納める
		local want = sprint or dist > 9 or phase() == "wait" or phase() == "win"
		if st.drawn and want and os.clock() - st.lastFight > (sprint and 0.1 or 2.2) then begin("sheathe"); return end
		h.WalkSpeed = (st.drawn and C.player.drawn or (sprint or Hud.touch or dir.Magnitude > 0.1 and phase() == "fight") and C.player.run or C.player.walk * 1.5) * M
		if st.drawn and lock and phase() == "fight" then face = Rules.yawTo(bossCF.X - r.Position.X, bossCF.Z - r.Position.Z) elseif dir.Magnitude > 0.1 then face = Rules.yawTo(dir.X, dir.Z) end
	else
		h.WalkSpeed = 0
	end
	if st.buffer then
		local b = st.buffer
		if os.clock() - st.bufferT > 0.45 then st.buffer = nil
		elseif (b == "attack" and (st.mode == "free" or can("slash1"))) or (b ~= "attack" and can(b)) then st.buffer = nil; try(b) end
	end
	if st.kick.Magnitude > 0.5 then r.CFrame += st.kick * dt; st.kick *= math.exp(-dt * 6.5) end
	if face then
		local _, cy = r.CFrame:ToOrientation()
		r.CFrame = CFrame.new(r.Position) * CFrame.Angles(0, cy + Rules.wrap(face - cy) * math.min(1, dt * 16), 0)
	end
	-- 鬼の体に埋まらない・広場の外へ出ない
	local v = Vector3.new(r.Position.X - bossCF.X, 0, r.Position.Z - bossCF.Z)
	if not st.gone and v.Magnitude < C.boss.body * M and v.Magnitude > 0.01 then r.CFrame += v.Unit * (C.boss.body * M - v.Magnitude) end
	local q = Vector3.new(r.Position.X, 0, r.Position.Z)
	if q.Magnitude > C.radius * M and q.Z > C.gate * M then r.CFrame += q.Unit * (C.radius * M - q.Magnitude) end
end

local camPos, camLook = nil :: Vector3?, nil :: Vector3?
local rayP = RaycastParams.new()
rayP.FilterType = Enum.RaycastFilterType.Include
local function camera(r: BasePart, dt: number)
	yaw -= stick.X * dt * 2.6
	pitch += stick.Y * dt * 1.8
	pitch = math.clamp(pitch, math.rad(-55), math.rad(38))
	local ph = phase()
	local aim = lock and (ph == "fight" or ph == "purge" or ph == "intro") and not st.gone
	local chest = oni:at("Chest").Position
	if aim then
		local v = chest - r.Position
		local want = Rules.yawTo(v.X, v.Z)
		yaw += Rules.wrap(want - yaw) * math.min(1, dt * 5)
		pitch += (math.rad(-7) - pitch) * math.min(1, dt * 3)
	end
	local rot = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
	local head = r.Position + Vector3.new(0, 2.1, 0)
	local back = aim and 13.5 or 11
	local want = head + rot * Vector3.new(aim and 2.6 or 1.9, 1.2, back)
	rayP.FilterDescendantsInstances = { workspace:FindFirstChild("Map") :: Instance }
	local ray = workspace:Raycast(head, want - head, rayP)
	if ray and ray.Instance.Name ~= "Block" and ray.Instance.Name ~= "Stump" then want = head + (ray.Position - head) * 0.92 end
	if want.Y < 0.8 then want = Vector3.new(want.X, 0.8, want.Z) end
	camPos = camPos and (camPos :: Vector3):Lerp(want, 1 - math.exp(-dt * 14)) or want
	local look = aim and head:Lerp(chest, 0.45) + rot.RightVector * 1.0 or want + rot.LookVector * 20
	camLook = camLook and aim and (camLook :: Vector3):Lerp(look, 1 - math.exp(-dt * 10)) or look
	Fx.shake = math.max(0, Fx.shake - dt * 2.6)
	local s, t = Fx.shake * Fx.shake, os.clock() * 31
	local sh = CFrame.Angles(math.noise(t, 1) * 0.055 * s, math.noise(t, 2) * 0.055 * s, math.noise(t, 3) * 0.04 * s)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt(camPos :: Vector3, camLook :: Vector3) * sh
	cam.FieldOfView += ((aim and 62 or 66) - cam.FieldOfView) * math.min(1, dt * 4)
	if UIS.MouseEnabled and not Hud.touch then UIS.MouseBehavior, UIS.MouseIconEnabled = Enum.MouseBehavior.LockCenter, false end
	local v, on = cam:WorldToViewportPoint(chest)
	Hud.mark(aim and on and ph == "fight" and Vector2.new(v.X, v.Y) or nil)
end

local tone, air = Lighting:WaitForChild("Color") :: ColorCorrectionEffect, Lighting:WaitForChild("Atmosphere", 60) :: Atmosphere
Run:BindToRenderStep("Magagari", Enum.RenderPriority.Camera.Value + 1, function(dt)
	dt = math.min(dt, 0.1)
	if plan then
		local x, z, y, e = Rules.pose(plan, now(), ROOTS[plan.clip], M)
		slip *= math.exp(-dt * 9)
		slipYaw *= math.exp(-dt * 9)
		bossCF = CFrame.new(x + slip.X, 0, z + slip.Z) * CFrame.Angles(0, y + slipYaw, 0)
		bossE = e
		if not oni.clip.loop then oni.time = math.max(0, e - dt * oni.speed) end
		if bossFreeze > 0 then bossFreeze -= dt; oni.time = lastE; oni:update(0, bossCF * CFrame.new(math.noise(os.clock() * 60) * 0.25, 0, 0)) else oni:update(dt, bossCF); lastE = oni.time end
		oniCues(e, x, z, y)
		-- 金棒の跡と、引きずる音
		local w = oni:at("Weapon")
		local L = CLUB
		local tip, base = w * Vector3.new(0, L * M, 0), w * Vector3.new(0, 0.9 * M, 0)
		local prev = oni.prevTip or tip
		local speed = (tip - prev).Magnitude / M / math.max(dt, 0.004)
		oni.prevTip = tip
		setTrail(clubTrail, base, tip, speed > 11 and not st.gone)
		local low = tip.Y < 0.42 * M
		local dragging = low and speed > 0.25 and speed < 14 and not st.gone
		local side = w.UpVector:Cross(Vector3.yAxis)
		side = side.Magnitude > 0.05 and side.Unit or Vector3.xAxis
		setTrail(groove, Vector3.new(tip.X, 0.12, tip.Z) - side * 0.45, Vector3.new(tip.X, 0.12, tip.Z) + side * 0.45, dragging)
		local far = phase() == "wait" and 0.35 or 0
		dragSnd.Volume += ((dragging and math.clamp(speed * 0.35, 0.25, 0.9) or far) - dragSnd.Volume) * math.min(1, dt * 8)
		if plan.clip == "walk" or plan.clip == "charge" then
			oni.step = (oni.step or 0) + dt * (plan.v or 0)
			if oni.step > (plan.clip == "charge" and 1.9 or 1.15) then oni.step = 0; Fx.sound("oni_step", bossCF.Position, plan.clip == "charge" and 1 or 0.6); Fx.hit(plan.clip == "charge" and 0.55 or 0.28); if plan.clip == "charge" then Fx.dust(bossCF.Position, 0.8) end end
		end
	end
	local r, h = root()
	for _, p in Players:GetPlayers() do
		local c = p.Character
		local q = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not q then if actors[p] then dropActor(p) end continue end
		local a = actors[p]
		if not a then a = newActor(p); actors[p] = a end
		local legs
		if p == me and h then
			if h.Health > 0 then control(q, h, dt); judge(q) end
			legs = locomote(a, q, dt, st.drawn, st.mode == "free")
		else
			local s = p:GetAttribute("Clip") :: string?
			if s and s ~= a.stamp then
				a.stamp = s
				local n, t = string.match(s, "([^|]+)|(.+)")
				if n then
					local sp = S[n] and S[n].speed or SPEED[n] or 1
					a.puppet:play(CLIP[n] or n, { fade = 0.1, speed = sp, from = (FROM[n] or 0) + math.clamp(now() - tonumber(t) :: number, 0, 0.4) * sp, restart = true })
					a.free = os.clock() + ((S[n] and S[n].free or FREE[n] or 99) - (FROM[n] or 0)) / sp
				end
			end
			legs = locomote(a, q, dt, p:GetAttribute("Drawn") == true, os.clock() > (a.free or 0) and not p:GetAttribute("Down"))
		end
		a.puppet:update(dt, ground(q), legs)
		local w = a.puppet:at("Weapon")
		local t0, t1 = w * Vector3.new(0, BLADE0 * M, 0), w * Vector3.new(0, BLADE1 * M, 0)
		local sp = a.prevW and (t1 - a.prevW * Vector3.new(0, BLADE1 * M, 0)).Magnitude / M / math.max(dt, 0.004) or 0
		setTrail(a.trail, t0, t1, sp > 8 and S[a.puppet.name] ~= nil)
		a.prevW = w
	end
	if r then camera(r, dt) end
	-- 曲と色：戦いの間だけ太鼓、怒ると赤みが差し、瀕死で色が抜ける
	local ph, rage = phase(), State:GetAttribute("Rage")
	battle.Volume += ((ph == "fight" and 0.42 or 0) - battle.Volume) * math.min(1, dt * 1.2)
	battle.PlaybackSpeed = rage and 1.08 or 1
	forest.Volume += ((ph == "fight" and 0.12 or 0.4) - forest.Volume) * math.min(1, dt)
	local hp = me:GetAttribute("HP") or 100
	tone.Saturation += ((hp < 30 and -0.6 or -0.22) - tone.Saturation) * math.min(1, dt * 2)
	tone.TintColor = tone.TintColor:Lerp(rage and ph == "fight" and Color3.new(1, 0.93, 0.89) or Color3.new(0.93, 1, 0.98), math.min(1, dt * 1.2))
	if air then air.Density += ((ph == "wait" and 0.56 or ph == "win" and 0.36 or 0.47) - air.Density) * math.min(1, dt * 0.6) end
end)
UIS.WindowFocusReleased:Connect(function() sprint = false; stick = Vector2.zero end)
onPhase()
if phase() ~= "wait" then Hud.veil(1, 1.6) end -- 戦いの途中から来た人にも、必ず幕を上げる
-- 参加の処理より先に届くことがあるので、動けるようになるまで知らせる
while true do
	local r = root()
	if r and not r.Anchored then break end
	Act:FireServer("ready")
	task.wait(0.5)
end
