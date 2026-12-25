--!strict
-- 操作・カメラ・当たりの判定・演出
local Players, RS, UIS, Run, Http, Lighting = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("UserInputService"), game:GetService("RunService"), game:GetService("HttpService"), game:GetService("Lighting")
local Shared = RS:WaitForChild("Shared")
local me = Players.LocalPlayer
local Hud = require(script.Parent:WaitForChild("Hud"))
game:GetService("ScriptContext").Error:Connect(function(m) Hud.fault(string.sub(m, 1, 220)) end)
if not game:IsLoaded() then game.Loaded:Wait() end -- 共有の部品が全部届くまで待つ
local C, Rules, Forge = require(Shared.Config), require(Shared.Rules), require(Shared.Forge)
local M, S = C.M, C.slash
local Path, House, Room = require(Shared.Path), require(Shared.House), require(Shared.Room)
local Fx, Puppet = require(script.Parent:WaitForChild("Fx")), require(script.Parent:WaitForChild("Puppet"))
local Mobs = require(script.Parent:WaitForChild("Mobs"))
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
	Hud.loading(0.15 + 0.35 * (all and n / all or 0), State:GetAttribute("Mode") == "village" and "灯ノ里へ向かっています" or "霧竹の森へ向かっています")
	waited += task.wait(0.1)
end
-- 絵の読み込みは先に進めておくが、終わりまでは待たない（遅い回線で止まらないように）
local since, list = os.clock(), {}
for _, o in models:GetDescendants() do if o:IsA("MeshPart") or o:IsA("SurfaceAppearance") then table.insert(list, o) end end
local got = 0
for _, o in list do task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync({ o }) end); got += 1 end) end
task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync(Fx.preload()) end) end)
while got < #list and os.clock() - since < 12 do Hud.loading(0.5 + 0.45 * got / #list, "絵を読み込んでいます"); task.wait(0.1) end
Hud.loading(0.97, "霧の中へ……")
require(script.Parent:WaitForChild("Type")).report = function(s: string) Act:FireServer("img", s) end
Hud.speak = function(n) Fx.voice(n) end
local Zoom = require(script.Parent:WaitForChild("Zoom"))
Hud.zoom = Zoom.add
local Movie, Book = require(script.Parent:WaitForChild("Movie")), require(script.Parent:WaitForChild("Book"))
local Gear, Name = require(script.Parent:WaitForChild("Gear")), require(script.Parent:WaitForChild("Name"))
local Style = require(script.Parent:WaitForChild("Styles")) :: any -- 刀ごとの見せ方
local Cut = require(script.Parent:WaitForChild("Cut")) :: any
local Result = require(script.Parent:WaitForChild("Result")) :: any
local Note, Spirit = require(script.Parent:WaitForChild("Note")) :: any, require(script.Parent:WaitForChild("Spirit")) :: any
if State:GetAttribute("Mode") == "village" then require(script.Parent:WaitForChild("Village"))(Hud, Fx, Puppet, Act, FxR, State) return end
local cam = workspace.CurrentCamera
local now = function() return workspace:GetServerTimeNow() end
local ground = function(r: BasePart): CFrame return r.CFrame * CFrame.new(0, -2.8, 0) end
local phase = function(): string return State:GetAttribute("Phase") end

local camPos, camLook = nil :: Vector3?, nil :: Vector3?
local yaw, pitch = math.pi, math.rad(-8)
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

-- いま向き合う相手。道の途中は一番近い小さな敵、広場では赤鬼
local FAR = CFrame.new(0, -4000, 0)
local foe: any = nil
local foeCF, foeAt = FAR, Vector3.zero
local function fighting(): boolean return phase() == "fight" or phase() == "path" and foe ~= nil end
local function near(): number return foe and foe.def.body + 0.95 or 1.8 end

---------------------------------------------------------------- 狩人（自分と仲間）
type Actor = any
local actors: { [Player]: Actor } = {}
local BLADE0 = 0.207
local function edgeOf(): number return Forge.of(me).len - 0.06 end -- 刃の届き。長い刀ほど遠くへ
local function newActor(p: Player): Actor
	local a = { puppet = Puppet.new("hero"), player = p, legW = 0, legT = 0, legYaw = 0, stamp = "", step = 0, trail = Fx.trail(1, Color3.fromRGB(255, 246, 232), Style.of(p).life), drawn = false, busy = false }
	a.puppet:play("idle")
	local g = Instance.new("Highlight")
	g.FillColor, g.FillTransparency, g.OutlineColor, g.OutlineTransparency, g.DepthMode, g.Enabled = Color3.fromRGB(255, 60, 30), 0.78, Color3.fromRGB(255, 170, 90), 0.1, Enum.HighlightDepthMode.Occluded, false
	g.Parent = a.puppet.model
	a.glow, a.dash = g, 0
	return a
end
local function dropActor(p: Player)
	local a = actors[p]
	if a then a.puppet:destroy(); a.trail.part:Destroy(); Name.drop(a); Spirit.drop(p); actors[p] = nil end
end
Players.PlayerRemoving:Connect(dropActor)

local st = { mode = "free", name = "", t = 0, buffer = nil :: string?, bufferT = 0, drawn = false, parryT = -9, dodgeT = -9, lastFight = 0, dir = Vector3.zero, hitDone = false, rx = 0, rz = 0, safe = 0, kick = Vector3.zero, heavyHeld = false, lunge = 0 }
local lock = true
local function root(): (BasePart?, Humanoid?)
	local c = me.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?, c and c:FindFirstChildOfClass("Humanoid")
end
local SPEED = { draw = 1.9, sheathe = 2.2, parry = 1.1, dodge = 1, musou = 1, charge = 2.2, ougi = 1, drink = 1.7, hurt = 1, down = 1 }
local FROM = { drink = 0.25, charge = 0.1 }
local CLIP = { charge = "heavy", drink = "lift_cloth", ougi = "slash1" }
-- 持っている刀の、構え・型・無双
local function clipOf(p: Player, n: string): string return n == "musou" and Style.of(p).wake[1] or n == "dodge" and Style.of(p).guard or CLIP[n] or n end
local function first(): string return C.first[Forge.of(me).blade] end
local function way(): any return C.musou.of[Forge.of(me).blade] end
local function art(): any return C.ougi.of[Forge.of(me).blade] end
local function musou(): boolean return now() < (me:GetAttribute("Musou") or 0) end
local function rate(n: string): number return S[n] and S[n].speed * Forge.of(me).speed * (musou() and way().speed or 1) or n == "musou" and Style.of(me).wake[3] or SPEED[n] or 1 end
-- いまの瞬間の速さ。斬り込んだ直後は、刃が肉に食い込んで進みにくい
local function pace(): number return rate(st.name) * (S[st.name] and Rules.pace(S[st.name], st.t) or 1) * (os.clock() < (st.drag or 0) and 0.3 or 1) end
local FIRE = Color3.fromRGB(255, 120, 64)
local function arcOf(p: Player, n: string): any local y = Style.of(p); return y.arc[n] or n == "heavy" and y.heavy or nil end
local function wayOf(p: Player, n: string): number local a = arcOf(p, n); return a and a[4] and -1 or 1 end -- 刃の走る向き（右へなら +1）
local FREE = { charge = 99, draw = 0.95, sheathe = 2.35, parry = 0.62, dodge = 0.42, musou = 0.95, ougi = 99, drink = 2.75, hurt = 0.55 }
local function begin(name: string, from: number?)
	FREE.ougi = art().free
	if st.fx and name ~= "charge" then st.fx.stop(); st.fx = nil; Hud.charge(nil) end
	local a = actors[me]
	if not a then return end
	local s = S[name]
	st.mode, st.name, st.t, st.hitDone, st.cut = "act", name, from or FROM[name] or 0, false, {}
	st.rx, st.rz = 0, 0
	if from then st.rx, st.rz = Rules.root(Puppet.load("hero", clipOf(me, name)), from) end
	if name ~= "heavy" then st.lv = 0 end
	st.arc = false
	st.drawn = name ~= "sheathe" and name ~= "drink"
	a.puppet:play(clipOf(me, name), { fade = name == "parry" and 0.04 or name == "hurt" and 0.05 or 0.1, speed = rate(name), from = from or name == "musou" and Style.of(me).wake[2] or FROM[name] or 0, restart = true })
	if name ~= "down" then Act:FireServer(name, now()) end
	if s and s.step and musou() then Spirit.strike(me, s.step, s.last, name, rate(name)) end
	if st.learn then st.learn(s and s.last and "last" or name) end
	local r = root()
	if r then
		if s and name ~= "heavy" then Fx.sound("rustle", r, 0.5)
		elseif name == "charge" then Fx.sound("sheathe", r, 0.6); Fx.sound("rustle", r, 0.6); st.ct, st.clv, st.fx = 0, 0, Fx.charge()
		elseif name == "heavy" and not from then Fx.sound("sheathe", r, 0.4) elseif Shared.Assets and ({ draw = 1, dodge = 1, drink = 1, sheathe = 1 })[name] then Fx.sound(name, r, 0.5) end
	end
	if name == "musou" then
		st.safe, st.burst = os.clock() + 1.3, false
	elseif name == "ougi" and r then
		st.safe, st.swung, ouT, ouI = os.clock() + art().free + 0.3, false, 0, 0
		local v = (r.Position - foeCF.Position) * Vector3.new(1, 0, 1) + Vector3.new(0.01, 0, 0)
		st.ouC = foeCF.Position
		ouYaw, ouCam = math.atan2(v.X, v.Z), Vector3.new(v.X, 0, v.Z).Unit
	elseif name == "dodge" and r then
		Fx.dust(r.Position - Vector3.new(0, 2.7, 0), 0.35)
	end
	-- 狙いへ体を向け、踏み込みを伸ばす
	st.lunge = 0
	if s and r and plan and (fighting() or phase() == "purge") then
		local v = Vector3.new(foeCF.X - r.Position.X, 0, foeCF.Z - r.Position.Z)
		if v.Magnitude < 7 * M then
			st.face = Rules.yawTo(v.X, v.Z)
			st.lunge = math.clamp(v.Magnitude / M - near(), 0, 3.2 + (C.charge.step[st.lv or 0] or 0))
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
	if st.name == "charge" then return name == "dodge" or name == "parry" end
	if name == "charge" then name = "heavy" end
	local s = S[st.name]
	if st.name == "ougi" or st.name == "musou" then return st.t > FREE[st.name] end
	if name == "dodge" then return st.name ~= "hurt" and st.name ~= "dodge" and (not s or st.t < s.from * 0.8 or st.t > s.to) or st.t > (FREE[st.name] or 9) * 0.9 end
	if name == "parry" then return s ~= nil or st.name == "draw" or st.name == "sheathe" or (st.name == "dodge" or st.name == "parry") and st.t > 0.16 or st.name == "hurt" and st.t > 0.12 or st.t > (FREE[st.name] or 9) * 0.5 end -- 刀を振っている途中でも、すぐ受けに回れる
	if S[name] then return s ~= nil and st.t >= s.cancel or not s and st.t > (FREE[st.name] or 9) * 0.92 end
	return false
end
local aim: () -> () -- いま合図の出ている攻撃を、見切った事にする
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
		local s = st.mode == "act" and S[st.name]
		local n = s and s.next or first()
		if st.name == "charge" then return end
		if can(n) then begin(n); return end
	elseif name == "charge" then
		if st.name == "charge" then return end
		if can("charge") then begin("charge"); return end
	elseif name == "musou" then
		if not fighting() or st.mode == "down" or st.name == "ougi" or st.name == "musou" then return end
		if musou() then
			local r = root()
			if r and (r.Position - foeCF.Position).Magnitude < C.ougi.reach * M then begin("ougi") else Hud.tip("もう少し近づいて、奥義") end
		elseif (me:GetAttribute("Jinki") or 0) >= C.musou.need then begin("musou")
		else Hud.tip("斬る・見切る・避けると、無双の気が溜まる") end
		return
	elseif name == "drink" then
		if st.mode == "free" and (me:GetAttribute("Drinks") or 0) > 0 and (me:GetAttribute("HP") or 0) < (me:GetAttribute("Top") or 100) then begin("drink") end
		return
	elseif can(name) then
		if name == "parry" then st.parryT = os.clock(); aim()
		elseif name == "dodge" then
			st.dodgeT = os.clock()
			local d = moveDir()
			local r = root()
			st.dir = d.Magnitude > 0.1 and d.Unit or (r and -r.CFrame.LookVector or Vector3.zero) -- 倒していなければ後ろへ跳ぶ
		end
		begin(name)
		return
	end
	st.buffer, st.bufferT = name, os.clock()
end

---------------------------------------------------------------- 入力
local sprint = false
local function hold(key: string, d: boolean)
	if d then st.hold, st.hk, st.rel = os.clock(), key, false else st.hold, st.rel = nil, true end
end
Hud.press.attack = function(d) hold("attack", d); if d then try("attack") end end -- 押し続けると溜め、離すと抜く
Hud.press.musou = function(d) if d then try("musou") end end
Hud.press.heavy = function(d) hold("heavy", d); if d then try(phase() == "purge" and "heavy" or "charge") end end
Hud.press.parry = function(d) if d then try("parry") end end
Hud.press.dodge = function(d) if d then try("dodge") end end
Hud.press.drink = function(d) if d then try("drink") end end
Hud.press.lock = function(d) if d then lock = not lock end end
local KEYS: { [any]: string } = { [Enum.KeyCode.F] = "parry", [Enum.KeyCode.E] = "musou", [Enum.KeyCode.ButtonB] = "musou", [Enum.KeyCode.Space] = "dodge", [Enum.KeyCode.R] = "drink", [Enum.KeyCode.ButtonX] = "attack", [Enum.KeyCode.ButtonY] = "heavy", [Enum.KeyCode.ButtonL1] = "parry", [Enum.KeyCode.ButtonA] = "dodge", [Enum.KeyCode.DPadUp] = "drink", [Enum.KeyCode.ButtonR3] = "lock", [Enum.KeyCode.T] = "lock" }
UIS.InputBegan:Connect(function(i, used)
	if i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonA then used = false end
	if Movie.on then if i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonA or i.KeyCode == Enum.KeyCode.Return then Movie.skip() end return end
	if i.KeyCode == Enum.KeyCode.B and not used and not Hud.gear then Book.key() return end
	if i.KeyCode == Enum.KeyCode.C and not used and not Hud.book then Gear.key() return end
	if used or Hud.touch and i.UserInputType == Enum.UserInputType.Touch then return end
	if i.KeyCode == Enum.KeyCode.LeftShift or i.KeyCode == Enum.KeyCode.ButtonL3 then sprint = true end
	if Hud.choosing() then Hud.pick(i.KeyCode.Value - Enum.KeyCode.One.Value + 1) return end
	local k = KEYS[i.KeyCode]
	if i.UserInputType == Enum.UserInputType.MouseButton1 then k = "attack" elseif i.UserInputType == Enum.UserInputType.MouseButton2 then k = "heavy" elseif i.UserInputType == Enum.UserInputType.MouseButton3 then k = "lock" end
	if k and Hud.press[k] then Hud.press[k](true) end
end)
UIS.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.KeyCode == Enum.KeyCode.ButtonX then if not Hud.touch then Hud.press.attack(false) end
	elseif i.UserInputType == Enum.UserInputType.MouseButton2 or i.KeyCode == Enum.KeyCode.ButtonY then if not Hud.touch then Hud.press.heavy(false) end end
	if i.KeyCode == Enum.KeyCode.LeftShift or i.KeyCode == Enum.KeyCode.ButtonL3 then sprint = false end
end)
local stick = Vector2.zero
UIS.InputChanged:Connect(function(i, used)
	if i.UserInputType == Enum.UserInputType.MouseMovement then yaw -= i.Delta.X * 0.0042; pitch -= i.Delta.Y * 0.0035
	elseif i.KeyCode == Enum.KeyCode.Thumbstick2 then stick = i.Position.Magnitude > 0.15 and Vector2.new(i.Position.X, i.Position.Y) or Vector2.zero end
end)
Hud.turn = function(dx: number, dy: number) yaw -= dx * 0.0072; pitch -= dy * 0.005 end

-- 斬り込んだ時の手応え。段が高いほど、長く止まり、深く響く。返り値: 強さ
local function bite(r: BasePart, pos: Vector3, paper: boolean): (boolean, number)
	local lv = st.name == "heavy" and math.max(1, st.lv or 0) or 0
	local y, w = Style.of(me), wayOf(me, st.name)
	local big = lv > 0 or S[st.name].last == true
	local k = big and 1.25 + lv * 0.22 or 0.85
	local hot = musou() and y.hot or lv > 1 and y == Style.mumei and Fx.heat[lv] or y.color
	local side = r.CFrame.RightVector * w
	Fx.impact(pos, side, k, hot)
	Fx.sound(paper and "cut_paper" or big and "cut_heavy" or "cut", pos, (big and 1 or 0.85) * math.min(1.1, y.cut[1]), (1 - lv * 0.06) * y.cut[2])
	Fx.motes(y.motes, pos, side, big and 1.6 or 0.9)
	if y.drain then local a = actors[me]; Fx.drain(pos, function() return (a.puppet:at("Weapon") * CFrame.new(0, 0.45 * M, 0)).Position end, big and 7 or 4) end
	if paper and big then Fx.sound("cut_heavy", pos, 0.6) end
	local cut = side * (big and 6 + lv * 1.5 or 4) + Vector3.new(0, st.name == "heavy" and 0 or 2.6, 0)
	Fx.streak(pos - cut, pos + cut, big and 0.7 or 0.4, hot, big and 0.2 or 0.13)
	if lv >= 2 then Fx.sound("slam", pos, 0.35 + 0.2 * lv, 1.35); Fx.leaves(r.Position - Vector3.new(0, 2, 0), r.CFrame.LookVector, 14 * lv) end
	if lv == 3 then Fx.sound("final", pos, 0.6, 1.1); Hud.flash(Color3.fromRGB(255, 226, 196), 0.55); Fx.rocks(pos - Vector3.new(0, 2, 0), 5, 0.6) end
	Fx.hit(big and 1.1 + lv * 0.28 or 0.72)
	Fx.kick(big and -2.6 - lv * 0.9 or -1.3, -w * (big and 1.6 or 1.1), -w * (big and 3.2 or 2)) -- 刃が止まる向きへ、画面ごと持っていかれる
	Fx.haptic(big)
	Hud.combo(big)
	local stop = ({ [0] = big and 0.15 or 0.085, 0.17, 0.23, 0.33 })[lv] * (musou() and 0.6 or 1) * y.cut[1] ^ 2
	actors[me].puppet.freeze = stop
	st.drag = os.clock() + stop + (big and 0.11 or 0.06)
	return big, stop
end

---------------------------------------------------------------- 打たれる・受ける
local function knocked(dmg: number, from: Vector3, kind: string)
	local r = root()
	if not r or st.mode == "down" then return end
	if musou() or st.name == "ougi" then if kind ~= "push" then Fx.hit(0.6); Hud.flash(nil, 0.75) end return end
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
	Fx.sparks(pos, 1.6); Fx.card(pos, "burst", 9, math.random(0, 360), Color3.fromRGB(255, 226, 170), 0.2, 1.5, 4, true); Fx.card(pos, "ring", 6, 0, Color3.fromRGB(255, 214, 140), 0.32, 2.6, 2, true); Fx.card(pos, "glint", 22, -8, Color3.new(1, 1, 1), 0.22, 1.2, 3, true)
	Fx.hit(0.9)
	Hud.flash(Color3.fromRGB(255, 240, 210), 0.72)
	local a = actors[me]
	if a then a.puppet.freeze = 0.13 end
	bossFreeze = 0.13
	st.t = math.max(st.t, 0.42) -- すぐ反撃へ移れる
	st.safe = math.max(st.safe, os.clock() + 0.6) -- 続けて別の敵に打たれない
	Hud.novice = false
end
-- ready: 合図の間に「見切」を押した攻撃。late: 触れた直後で、まだ見切りが間に合う攻撃
local ready: { [string]: boolean }, late: { [string]: any } = {}, {}
local function outcome(key: string, h: any, done: (string) -> ())
	local c = os.clock()
	if h.parry and (ready[key] or c - st.parryT <= PARRY) then ready[key] = nil; done("parry") return end
	local dodge = st.name == "dodge" and c - st.dodgeT > C.player.dodgeFrom and c - st.dodgeT < C.player.dodgeTo
	if c < st.safe or dodge then done("dodge")
	elseif h.parry and c - st.parryT <= C.player.parryLate then done("block")
	elseif h.parry then late[key] = { at = c, done = done }
	else done("hit") end
end
local function settle()
	for k, l in late do
		if st.parryT > l.at then late[k] = nil; l.done("parry")
		elseif os.clock() - l.at > C.player.grace then late[k] = nil; l.done("hit") end
	end
end
local REACH = 5.0 -- 金棒の届く距離(m)。この内側だけ、見切りの合図を出す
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
			-- 合図の間に押していれば、金棒がわずかに逸れていても、必ず弾いた事にする
			local far = Vector3.new(r.Position.X - x, 0, r.Position.Z - z).Magnitude / M
			if not hit and h.parry and ready[key] and (h.kind == "club" and far < REACH and e >= h.from + 0.17 or h.kind == "body" and far < h.r + 1.0) then hit, at = true, r.Position:Lerp(Vector3.new(x, r.Position.Y, z), 0.3) end
			if hit then
				judged[key] = true
				local id = plan.id
				if h.parry and (ready[key] or os.clock() - st.parryT <= PARRY) then for k in def.hits do judged[id .. ":" .. k] = true end end -- 弾いた一撃に続く、地面の衝撃や地割れも起きない
				if h.kind == "push" then knocked(0, bossCF.Position, "push")
				else outcome(key, h, function(g)
					Struck:FireServer(id, hi, g)
					if g == "parry" then parried(at)
					elseif g == "block" then Fx.sparks(at, 0.6); Fx.sound("cut", at, 0.6, 0.7); knocked(5, bossCF.Position, "block")
					elseif g == "hit" then knocked(h.dmg, bossCF.Position, h.kind) end
				end) end
			end
		end
	end
end

-- 小さな敵の攻撃
local function judgeMobs(r: BasePart)
	if st.mode == "down" then return end
	for _, m in Mobs.list do
		local a = m.alive and m.plan and m.plan.attack and m.def.attacks[m.plan.attack]
		if not a or not m.top then continue end
		for hi, h in a.hits do
			local key = m.plan.id .. ":" .. hi
			if judged[key] or not Rules.areaHit(h, m.e, (r.Position.X - m.cf.X) / M, (r.Position.Z - m.cf.Z) / M, m.face) then continue end
			judged[key] = true
			local id, src, at = m.plan.id, m.cf.Position, r.Position:Lerp(m.chest, 0.4)
			outcome(key, h, function(g)
				Struck:FireServer(id, hi, g)
				if g == "parry" then parried(at); bossFreeze = 0; m.freeze = 0.14; m.slip -= m.cf.LookVector * 1.2
				elseif g == "block" then Fx.sparks(at, 0.6); Fx.sound("cut", at, 0.6, 0.7); knocked(5, src, "block")
				elseif g == "hit" then knocked(h.dmg, src, h.kind) end
			end)
		end
	end
end
-- 次に来る攻撃を、押すべき頃合いで知らせる。返り値: 種類, 攻撃の名札, 残りの割合（1→0）。mark: 見切れる物すべてに印を付ける
local function mobCue(r: BasePart, mark: boolean?): (string?, number?)
	for _, m in Mobs.list do
		local a = m.alive and m.plan and m.plan.attack and m.def.attacks[m.plan.attack]
		if a then
			local d = Vector3.new(r.Position.X - m.cf.X, 0, r.Position.Z - m.cf.Z).Magnitude / M
			for hi, h in a.hits do
				local lead = (h.from - m.e) / m.plan.s
				local key = m.plan.id .. ":" .. hi
				if not judged[key] and lead < PARRY and m.e < h.to and d < (a.v and 4.8 or h.r + 0.9) then
					if not mark then return h.parry and "parry" or "dodge", math.max(0, lead / PARRY) elseif h.parry then ready[key] = true end
				end
			end
		end
	end
	return nil
end
local function nextCue(r: BasePart, mark: boolean?): (string?, number?)
	if not plan or not plan.attack or phase() ~= "fight" or st.name == "ougi" then return nil end
	local def = C.attacks[plan.attack]
	local d = Vector3.new(r.Position.X - bossCF.X, 0, r.Position.Z - bossCF.Z).Magnitude / M
	for hi, h in def.hits do
		if h.dmg > 0 and not judged[plan.id .. ":" .. hi] and not (h.rage and not plan.rage) then
			local lead = (h.from - bossE) / plan.s
			if def.v then lead = (math.max(h.from, h.from + (d - 1.6) / def.v) - bossE) / plan.s end
			if lead < PARRY and bossE < h.to and (def.v or d < (h.kind == "club" and REACH or 7.5)) then
				if not mark then return h.parry and "parry" or "dodge", math.max(0, lead / PARRY) elseif h.parry then ready[plan.id .. ":" .. hi] = true end
			end
			if lead >= PARRY then return nil end
		end
	end
	return nil
end

aim = function()
	local r = root()
	if r then mobCue(r, true); nextCue(r, true) end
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
		if c == "late" then knocked(b, foeCF.Position, "hit") end
	elseif k == "hurt" then
		local r = a.Character and a.Character:FindFirstChild("HumanoidRootPart")
		if r then Fx.sound("hurt", r, 0.6); local q = actors[a]; if q and c ~= "block" then q.puppet:play("hurt", { fade = 0.05, restart = true }) end end
	elseif k == "result" then st.result = a
	elseif k == "got" then Hud.got(a)
	elseif k == "wind" or k == "crack" then -- 刀の技：遅れて走る風の刃、前へ裂ける地面
		local r = a.Character and a.Character:FindFirstChild("HumanoidRootPart")
		if not r then return end
		local p, f = r.Position, r.CFrame.LookVector
		if k == "wind" then
			for i = 0, (b or 3) - 1 do task.delay(i * 0.05, function() Fx.slash(CFrame.lookAt(p + f * (4 + i * 4 + (b == 1 and 4 or 0)), p + f * 30), i * 24 - (b == 1 and 0 or 24), 7 + i, 1.4, Style.tsujikaze.color, 0.32, i % 2 == 0, Style.tsujikaze.ink, Style.tsujikaze.core) end) end
			Fx.leaves(p + f * 6, f, 16); Fx.sound("swing", p, 1, 1.35); if a == me then Fx.hit(0.5) end
		else
			Fx.fissure(p - Vector3.new(0, 2.7, 0), f, 8 * M, 26 * M); Fx.dust(p + f * 4 - Vector3.new(0, 2.6, 0), 1.4); Fx.rocks(p + f * 5 - Vector3.new(0, 2.6, 0), 6, 0.7); Fx.sound("crack", p, 1); if a == me then Fx.hit(1.3) end
		end
	elseif k == "cut" and b == "rain" then -- 遅れて降る、骨の一太刀
		local y = Style.honeshigure
		Fx.streak(d + Vector3.new(math.random(-3, 3), 26, math.random(-3, 3)), d, 0.8, y.hot, 0.2); Fx.motes("rain", d, Vector3.zero, 0.8); Fx.impact(d, Vector3.yAxis, 0.7, y.hot); Fx.sound("cut", d, 0.6, 0.9)
	elseif k == "cut" and (b == "wind" or b == "crack") then
		Fx.ink(d, Vector3.zero, 1.2); Fx.impact(d, Vector3.xAxis, 1, b == "wind" and Color3.fromRGB(206, 232, 244) or FIRE); Fx.sound("cut", d, 0.8)
	elseif k == "cut" and b == "hand" then -- 背後の妖怪の一撃
		local y = Style.of(a)
		local big = y == Style.yakusoku
		Fx.impact(d, Vector3.xAxis, big and 1.6 or 0.9, y.hot); Fx.motes(y.motes, d, Vector3.yAxis, big and 1.4 or 0.8)
		if big then Fx.card(d, "burst", 13, math.random(0, 360), y.hot, 0.25, 1.7, 3, true); Fx.card(d, "splat", 9, math.random(0, 360), y.ink, 0.45, 1.6, 1)
		else Fx.slash(CFrame.new(d), math.random(-80, 80), 6, 1.6, y.hot, 0.24, math.random() < 0.5, y.ink, y.core) end
		Fx.sound(big and "cut_heavy" or "cut", d, big and 0.9 or 0.55, big and 0.75 or 1.1)
		if y.drain and actors[a] then local q = actors[a]; Fx.drain(d, function() return q.puppet:at("Chest").Position end, 4) end
		if big then if phase() == "fight" then bossFreeze = math.max(bossFreeze, 0.09) else for _, m in Mobs.list do if (m.cf.Position - d).Magnitude < 1.5 * M then m.freeze = 0.12 end end end end
	elseif k == "cut" and a ~= me and b == "ougi" then
		Fx.slash(CFrame.new(d), math.random(-90, 90), 8, 2.4, Style.of(a).hot, 0.25); Fx.ink(d, Vector3.zero, 1); Fx.sound("cut", d, 0.6)
	elseif k == "cut" and c == "guard" then
		Fx.sparks(d, 0.5); Fx.sound("parry", d, 0.4, 0.8)
		if a == me then Hud.tip("傘に弾かれた。溜め斬りか、見切りで崩す"); task.delay(3, function() if phase() == "path" then Hud.tip("") end end) end
	elseif k == "cut" and a ~= me then
		Fx.ink(d, Vector3.zero, b == "heavy" and 1.6 or 1)
		Fx.sound(b == "heavy" and "cut_heavy" or "cut", d, 0.6)
	elseif k == "parry" and a ~= me then
		local r = a.Character and a.Character:FindFirstChild("HumanoidRootPart")
		if r then Fx.sparks(r.Position + r.CFrame.LookVector * 2, 1); Fx.sound("parry", r.Position, 0.7) end
	elseif k == "musou" then
		local r = a.Character and a.Character:FindFirstChild("HumanoidRootPart")
		if r then
			local p = r.Position
			local y, w = Style.of(a), C.musou.of[Forge.of(a).blade]
			Fx.sound("draw", p, 0.6); Fx.sound("kin", p, 0.7, 0.8)
			Fx.motes(y.motes or "ember", p, Vector3.yAxis, 1.4)
			if a == me then Hud.flash(Color3.new(0, 0, 0), 0.25); Cut.play("無双", w.name, y.hot, 0.62, y.brush) end
			if y == Style.yakusoku then Fx.sound("roar", p, 1, 0.92) elseif y ~= Style.mumei then Fx.sound("v_" .. ({ [Style.shiranagashi] = "katashiro", [Style.uemura] = "gaki", [Style.honeshigure] = "karakasa", [Style.tsujikaze] = "kamaitachi" })[y], p, 1, 0.8) end
			task.delay(0.6, function() -- 溜めた気が、弾ける
				local g = p - Vector3.new(0, 2.6, 0)
				Fx.sound("musou", p, 1); Fx.sound(y.swing[1], p, 1, 0.8)
				Fx.card(p, "burst", 18, math.random(0, 360), y.hot, 0.4, 1.7, 4, true); Fx.card(p, "ring", 13, 0, y.hot, 0.5, 3, 2.4); Fx.card(p, "splat", 13, math.random(0, 360), Color3.fromRGB(6, 5, 7), 0.6, 1.8, 1)
				Fx.motes(y.motes or "ember", p, Vector3.yAxis, 3); Fx.leaves(g, Vector3.yAxis, 24); Fx.ring(g, 14, 0.35); Fx.rocks(g, 5, 0.6)
				for i = 0, 2 do Fx.slash(CFrame.new(p) * CFrame.Angles(0, i * 2.1, 0), i * 14, 10, 2.4, y.hot, 0.45, i == 1, y.ink, y.core) end
				if y.quake then for i = 0, 4 do Fx.fissure(g, CFrame.Angles(0, i * 1.257, 0).LookVector, 5 * M, 30 * M) end; Fx.sound("slam", p, 1, 0.8) end -- 地が、放射に割れる
				if a == me then Fx.hit(1.7); Hud.flash(y.hot, 0.45) end
			end)
		end
	elseif k == "ougi" then return
	elseif k == "tell" then Hud.tip(a); task.delay(5, function() Hud.tip("") end)
	elseif k == "movie" then -- 初めて出会う妖怪
		Hud.menu(nil); Book.open(false); Gear.open(nil)
		Hud.press.attack(false); Hud.press.heavy(false); sprint = false -- 押したままの指を離した事にする
		Movie.play(a, CFrame.new(-b * M, 0, c * M), function()
			Act:FireServer("seen")
			camPos, camLook = nil, nil
			Hud.tip("妖怪図鑑に「" .. require(Shared.Yokai).list[a].name .. "」を記した"); task.delay(4, function() Hud.tip("") end)
		end)
	elseif k == "count" then Note.count(a)
	elseif k == "named" then
		Note.close()
		Fx.sound("bell", nil, 0.9, 0.8); Hud.flash(Color3.fromRGB(240, 238, 228), 0.35)
		task.delay(0.5, function() Hud.title("弥助", "忘れられていた名を、取り戻した", 4.5) end)
	elseif k == "seat" then st.seat(a, b)
	elseif k == "axe" then
		local q = Room.axes[a]
		local p = Vector3.new(-q[1] * M, 0.7 * M, q[2] * M)
		if b then
			Fx.sound("draw", p, 0.9, 0.7); Fx.sound("bell", nil, 0.4, 0.9)
			Hud.say({ "柄の減りに、左手が、ぴたりと収まった。", "左利きの男だ。……振るう時は、左から来る。" })
		else
			Fx.sound("drag", p, 0.6, 0.8)
			Hud.say({ "切り株は、斧を離さない。", "柱の傷は、左側が深かった。……この柄では、合わない。" })
		end
	elseif k == "mob" then Fx.dust(a, 0.9); Fx.papers(a, 5); Fx.sound("v_" .. b, a, 0.5)
	elseif k == "warp" then
		local r = root()
		Hud.veil(0, 0.25)
		Fx.sound(c == "wrong" and "drag" or c == "paper" and "leaf2" or "bell", nil, 0.5, c == "wrong" and 0.7 or 1.1)
		task.wait(0.35)
		if r then r.CFrame = CFrame.new(-a * M + math.random(-2, 2), r.Position.Y, b * M) * CFrame.Angles(0, math.pi, 0); r.AssemblyLinearVelocity = Vector3.zero end
		yaw, camPos, camLook = math.pi, nil, nil
		task.wait(0.35)
		Hud.veil(1, 1.1)
		if c == "wrong" then st.hint, st.note = true, true end
		Hud.say(c == "wrong" and { "気がつくと、同じ場所に立っていた。", "……大人の印ではない。子どもが付けた、低い印だ。" } or c == "right" and ((State:GetAttribute("Fork") or 0) >= 3 and { "飯の炊ける匂いがした。", "……けれど、この森に、家の灯りは見えない。" } or { "道が、少しだけ明るくなった。", "背の低い足音が、前を駆けていった。" })
			or c == "paper" and { "霧が、止まった。", "紙の擦れる音がする。……人の形をした紙が、立っている。" } or { "斬った紙から、墨の匂いがした。", "霧が切れた。木を割る場所に出たようだ。" })
		if c == "right" then for i = 0, 6 do task.delay(3.4 + i * 0.17, function() Fx.sound("leaf" .. i % 4 + 1, Fx.spot(Vector3.new((i - 3) * 1.4 * M, 1, (-100 + i * 1.6) * M), 4), 0.55, 1.35) end) end end -- 子どもの駆ける足音
	elseif k == "break" then Fx.sound("break", bossCF.Position, 0.9); Hud.tip("体勢が崩れた。斬り込め")
	elseif k == "horn" then
		Fx.sound("break", a, 1, 0.8); Fx.sparks(a, 1.5); Fx.rocks(a, 3, 0.4); Fx.hit(1)
		Hud.tip("角を断った")
		for _, n2 in { "M_HornL" } do local h = oni.model:FindFirstChild(n2, true); if h then h.Transparency = 1; for _, o in h:GetChildren() do if o:IsA("SurfaceAppearance") then o:Destroy() end end end end
	elseif k == "crash" then Fx.sound("slam", a, 0.9, 1.15); Fx.dust(a, 1.6); Fx.rocks(a, 7, 0.8); Fx.hit(1.2); Hud.tip("切り株に激突した。いまだ")
	elseif k == "purgeCut" then Fx.sound("cut_heavy", bossCF.Position, 0.7)
	elseif k == "purged" then
		task.delay(2.4, Fx.papers, a, 90); Fx.sound("bell", nil, 0.9); Hud.flash(Color3.fromRGB(240, 238, 228), 0.25)
		local o = oni
		Fx.burn(o.model, function() return { o:at("Hips").Position, o:at("Head").Position, o:at("Chest").Position, o:at("HandR").Position } end, 2.4, 4.5)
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
local HELP = Hud.touch and "奥へ進むと、戦いが始まる" or "左クリック 斬る（長押しで溜め斬り）　Space 避け　F 見切り　E 無双　R 水\n奥へ進むと、戦いが始まる"
local LESSON = {
	{ "move", 1, Hud.touch and "左下を押して動かし、歩く" or "WASD で歩く" },
	{ "last", 1, Hud.touch and "「斬」を続けて押し、最後まで振り切る" or "左クリックを続けて、最後まで振り切る" },
	{ "heavy", 1, Hud.touch and "「斬」を長押しで溜め、光ったら離す" or "左クリック長押しで溜め、光ったら離す" },
	{ "dodge", 2, Hud.touch and "歩く方向へ「避」を2回" or "歩きながら Space で避ける（2回）" },
	{ "parry", 1, "敵が金色に光ったら「見切」" .. (Hud.touch and "" or "（F）") .. "。まず一度、押してみる" },
}
local lesson, lessonN, walked = 1, 0, 0
local function learn(what: string)
	local l = LESSON[lesson]
	if not l or l[1] ~= what or phase() ~= "path" then return end
	lessonN += 1
	if lessonN >= (l[2] :: number) then lesson += 1; lessonN = 0; Fx.sound("parry", nil, 0.35, 1.3) end
end
st.learn = learn
Movie.hide = function() -- 映像の間は、狩人と本物の鬼を隠す
	local o = { oni.model }
	for _, a in actors do table.insert(o, a.puppet.model) end
	return o
end
Book.stage = function() local r = root(); local p = r and r.Position or Vector3.zero; return CFrame.new(p.X, 0, p.Z) end
Hud.speak = function(n) Fx.voice(n, string.sub(n, 1, 6) == "yasuke" and bossCF.Position + Vector3.new(0, 7, 0) or nil) end
-- 霧の奥に立つ人影。近づくと、紙になって散る
local shadow: any = nil
local function watcher()
	Fx.sound("drag", Fx.spot(Vector3.new(0, 2, -84 * M), 9), 0.8, 0.8)
	if shadow then shadow.p:destroy() end
	local p = Puppet.new("katashiro")
	for _, o in p.model:GetDescendants() do
		if o:IsA("SurfaceAppearance") then o:Destroy() elseif o:IsA("BasePart") then o.Color, o.Material, o.CastShadow = Color3.fromRGB(12, 14, 15), Enum.Material.SmoothPlastic, false end
	end
	p:play("idle")
	shadow = { p = p, cf = CFrame.new(0.4 * M, 0, -112.5 * M), t = os.clock() }
	p:update(0, shadow.cf)
end
local function watch(dt: number, r: BasePart)
	local s = shadow
	if not s then return end
	s.p:update(dt * 0.4, s.cf)
	if (r.Position - s.cf.Position).Magnitude < 9.5 * M or os.clock() - s.t > 40 then
		shadow = nil
		s.p:destroy()
		Fx.papers(s.cf.Position + Vector3.new(0, 3.5, 0), 14)
		Fx.sound("leaf3", s.cf.Position, 0.8, 0.8)
	end
end
local STEP: { [string]: { string } } = {
	trace = { "開けた場所に出た。誰かが、ここで休んでいた。" },
	fork = { "奥で、鉄を引きずる音がした。", "……道の先に、誰か立っている。" },
	hut = { "西の霧が、薄くなった。", "竹の間に、家が一軒。……囲炉裏の火が、見える。" },
	out = { "一人を山へやり、残る五人が食べていく。", "この家の者は、それを知っていたのか。", "……外で、何かが鳴った。" },
	rain = { "背後で、傘の骨が鳴った。" },
	axe = { "竹に立てかけてあった傘が、消えている。", "切り株に、斧が三本。……家の柱を打ったのは、どれだろう。" },
	wind = { "斧を抜くと、北の霧が、風に押されて流れた。" },
	name = { "獣が消えて、森が静かになった。", "懐には、綴から預かった帳面がある。", "ここまでに見た物を、三つの欄に、寄せてみよう。" },
	last = { "霧が、退いていく。", "奥で、鉄を引きずる音がする。", "……弥助。その名を、持っていこう。" },
}
State:GetAttributeChangedSignal("Step"):Connect(function()
	local s = State:GetAttribute("Step") :: string
	if phase() ~= "path" or not STEP[s] then return end
	Hud.guide(nil)
	Hud.say(STEP[s])
	if s == "fork" then watcher() end
	if s == "last" then task.delay(3, function() Fx.sound("drag", Fx.spot(Vector3.new(0, 2, -28 * M), 9), 1, 0.9) end) end
	if s == "rain" then Fx.sound("v_karakasa", Fx.spot(Vector3.new(6 * M, 3, -60 * M), 4), 0.9, 0.7) end
	st.stepAt = os.clock()
end)
local lastPhase = ""
local function onPhase()
	local p = phase()
	if p == lastPhase then return end
	local before = lastPhase
	lastPhase = p
	if p == "path" then
		judged = {}
		st.purged, st.skipLesson = false, false
		st.seen, st.note, st.hint = {}, false, false
		Note.reset()
		if before == "win" then restoreOni() end
		Result.close()
		Hud.haul, st.result = {}, nil
		Hud.tip("")
		Hud.veil(0, 0); task.wait(0.4); Hud.veil(1, 2.4)
		yaw, camPos, camLook = math.pi, nil, nil
		Hud.title("第一章　約束", "霧竹の森", 4)
		task.delay(4.5, function() if State:GetAttribute("Step") == "start" and phase() == "path" then Hud.say({ "灯ノ里から、歩いて半日。霧の晴れない竹林で、木こりが四人、戻らない。", "出がけに、燈は言った。", "@tomori1", "@tomori2", "懐には、茶屋のハツが持たせた団子。いつも、一人分だけ多い。" }) end end)
	elseif p == "wait" then
		judged = {}
		st.purged = false
		if before ~= "" and before ~= "loading" then restoreOni() end
		Result.close()
		Hud.veil(0, 0); task.wait(0.4); Hud.veil(1, 1.6)
		Hud.title("切り株の広場", "霧の奥から、鉄を引きずる音がする", 4.5)
		Hud.tip(HELP)
		task.delay(5, function() if phase() == "wait" then Hud.say({ "@yasuke1" }) end end)
	elseif p == "intro" then Hud.tip(""); Hud.say({ "@yasuke2" })
	elseif p == "fight" then Hud.title("赤鬼", "", 2.2); task.delay(3, function() if phase() == "fight" then Hud.tip("「見切」が金色に光っている間に押すと、受け流せる") end end); task.delay(10, function() if phase() == "fight" then Hud.tip("") end end)
	elseif p == "purge" then
		st.purged = false
		task.delay(1.2, function() if phase() == "purge" then Hud.say({ "@yasuke4" }) end end)
		Hud.tip("膝をついた赤鬼に近づき、最後の一太刀で祓う（斬る）")
	elseif p == "win" then
		Hud.tip("")
		Hud.say({ "@nanashi1" })
		task.delay(3, function()
			if phase() ~= "win" then return end
			Hud.say({ "@yasuke5", "@nanashi2" })
			task.wait(10.4)
			if phase() ~= "win" then return end
			Hud.veil(0, 0.9)
			task.wait(1)
			while phase() == "win" and not st.result do task.wait(0.1) end
			if phase() == "win" then Result.open(st.result, Hud.haul) end
			Hud.veil(1, 0)
		end)
	elseif p == "lose" then Hud.tip(""); Hud.title("影に呑まれた", "霧が、もう一度だけ道を開く", 5); Hud.veil(0.25, 3) end
end
State:GetAttributeChangedSignal("Phase"):Connect(function() task.spawn(onPhase) end)
local function hudBoss()
	local p = phase()
	Hud.boss(p == "fight" or p == "intro" or p == "purge", State:GetAttribute("HP") or 0, State:GetAttribute("MaxHP") or 1, State:GetAttribute("Posture") or 0, State:GetAttribute("Lives") or 3)
end
-- 半分まで斬られると、待たされた怒りが言葉になる
State:GetAttributeChangedSignal("HP"):Connect(function()
	local hp, top = State:GetAttribute("HP") or 0, State:GetAttribute("MaxHP") or 1
	if phase() ~= "fight" then st.raged = false elseif not st.raged and hp < top * 0.5 and hp > 0 then st.raged = true; Hud.say({ "@yasuke3" }) end
end)
for _, k in { "HP", "MaxHP", "Posture", "Lives", "Phase" } do State:GetAttributeChangedSignal(k):Connect(hudBoss) end
local function hudMe() Hud.me(me:GetAttribute("HP") or 100, me:GetAttribute("Drinks") or 0, me:GetAttribute("Top")) end
for _, k in { "HP", "Drinks", "Top" } do me:GetAttributeChangedSignal(k):Connect(hudMe) end
hudMe(); hudBoss()
task.spawn(function() -- 仲間の体力
	while true do
		local l = {}
		for _, p in Players:GetPlayers() do
			if p ~= me and #l < C.village.party - 1 then table.insert(l, { id = p.UserId, name = p.DisplayName, hp = p:GetAttribute("HP") or 100, top = p:GetAttribute("Top") or 100, down = p:GetAttribute("Down") == true }) end
		end
		Hud.party(l)
		task.wait(0.12)
	end
end)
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
	if not free then a.legW = math.max(0, a.legW - dt * 9); return a.legW > 0 and { name = a.legN or "walk", time = a.legT, yaw = a.legYaw, w = a.legW } or nil end
	local p = a.puppet
	if drawn then
		p:play(Style.of(a.player).guard, { fade = 0.22 })
		local on = sp > 0.25
		a.legW += ((on and 1 or 0) - a.legW) * math.min(1, dt * 11)
		if on then
			local l = r.CFrame:VectorToObjectSpace(v)
			local y = math.atan2(-l.X, -l.Z)
			local back = math.abs(y) > 1.9
			if back then y = Rules.wrap(y + math.pi) end
			a.legYaw += Rules.wrap(math.clamp(y, -1.2, 1.2) - a.legYaw) * math.min(1, dt * 12)
			a.legN = (sp > 2.6 or a.legN == "run" and sp > 2.2) and "run" or "walk" -- 速い時は走る足に替える
			a.legT = (a.legT + dt * sp / (a.legN == "run" and 3.94 or 1.28) * (back and -1 or 1)) % ((a.legN == "run" and 19 or 31) / 30)
		end
	else
		a.legW = 0
		if sp > 2.4 then p:play("run", { fade = 0.2, speed = sp / 3.94 }) elseif sp > 0.2 then p:play("walk", { fade = 0.22, speed = sp / 1.28 }) else p:play("idle", { fade = 0.28 }) end
	end
	return a.legW > 0.01 and { name = a.legN or "walk", time = a.legT, yaw = a.legYaw, w = a.legW } or nil
end

-- 避け：体は構えたまま、倒した方向へ低く一歩で跳ぶ
local function dash(a: Actor, r: BasePart, dir: Vector3, t: number): any
	local l = r.CFrame:VectorToObjectSpace(dir)
	local y = math.atan2(-l.X, -l.Z)
	local back = math.abs(y) > 1.75
	if back then y = Rules.wrap(y + math.pi) end
	local u = math.clamp(t / C.player.dodgeSec, 0, 1)
	local k = math.sin(math.min(1, u * 1.1) * math.pi) ^ 0.6
	local axis = Vector3.yAxis:Cross(dir)
	a.tilt = axis.Magnitude > 0.1 and CFrame.fromAxisAngle(axis.Unit, math.rad(17) * k) or nil
	return { name = "run", time = (back and 1 - u or u) * 0.32, yaw = math.clamp(y, -1.4, 1.4), w = math.min(1, t / 0.05) * math.clamp((0.42 - t) / 0.1, 0, 1) }
end
local ouT, ouI, ouYaw, ouCam = 0, 0, 0, Vector3.zAxis
-- 奥義：立ち回りは刀ごと（Styles の ougi）。傷はサーバーが同じ時刻に入れる
local function ougi(a: Actor, r: BasePart, dt: number)
	local y, w = Style.of(me), art()
	local o, at, c = y.ougi, w.at, Vector3.new(st.ouC.X, r.Position.Y, st.ouC.Z)
	local mid = Vector3.new(st.ouC.X, (foe and 1.1 or 2) * M, st.ouC.Z)
	local low = c - Vector3.new(0, 2.6, 0)
	ouT += dt
	local function stand(ang: number, d: number)
		local q = c + Vector3.new(math.sin(ang), 0, math.cos(ang)) * d * M
		if phase() == "path" then local x, z = Rules.keep(Path, -q.X / M, q.Z / M, 0.6); q = Vector3.new(-x * M, q.Y, z * M)
		elseif Vector3.new(q.X, 0, q.Z).Magnitude > (C.radius - 0.8) * M then q = c - (q - c) end
		if (q - c).Magnitude < 0.5 then q += Vector3.new(0, 0, -2) end
		if (q - r.Position).Magnitude > 1 then Fx.streak(r.Position, q, 1.1, y.hot, 0.22); Fx.motes(y.motes, r.Position, (q - r.Position).Unit, 0.8) end
		r.CFrame = CFrame.lookAt(q, c)
	end
	-- 刃が当たる瞬間 hot に、ちょうど at が来るように振る
	local function swing(q: any, lead: number, speed: number, fade: number) a.puppet:play(q[1], { from = math.max(0, q[2] - lead * speed), speed = speed, fade = fade, restart = true }) end
	local function hurt(n: number, k: number)
		Fx.sound(k > 1.3 and "cut_heavy" or "cut", mid, 0.9, y.cut[2] * (1 + n * 0.02)); Fx.impact(mid, r.CFrame.RightVector, k, n % 2 == 0 and y.hot or y.color); Fx.motes(y.motes, mid, r.CFrame.LookVector, k); Fx.hit(0.7 * k); Hud.combo()
		if y.drain then Fx.drain(mid, function() return (a.puppet:at("Weapon") * CFrame.new(0, 0.45 * M, 0)).Position end, 5) end
		if phase() == "path" then for _, m in Mobs.list do if (m.cf.Position - st.ouC).Magnitude < 6.5 * M then m.freeze = 0.05 end end else bossFreeze = 0.05; slip += r.CFrame.LookVector * 0.3 end
	end
	local n = ouI + 1
	local lead = o.slow and 0.34 or 0.07
	if n < #at and ouT >= at[n] - lead then
		ouI = n
		local cf = CFrame.lookAt(mid, mid + r.CFrame.LookVector)
		if o.rain then -- 骨時雨：上段に構えたまま。骨の太刀が、空から降る
			if n == 1 then stand(ouYaw, o.near); a.puppet:play(o.clips[1][1], { fade = 0.12 }); Fx.sound("kin", r, 0.8, 0.7) end
			local d = Vector3.new(math.random(-20, 20) / 10, 0, math.random(-20, 20) / 10) * M * 0.8
			task.delay(0.02, function() Fx.streak(mid + d + Vector3.new(math.random(-4, 4), 34, math.random(-4, 4)), mid + d - Vector3.new(0, 4, 0), 1.3, n % 2 == 0 and y.hot or y.core, 0.26); Fx.dust(low + d, 0.5) end)
			Fx.sound(y.swing[1], mid, 0.5, 1.1 + n * 0.03)
			task.delay(lead, hurt, n, 1)
		elseif o.pass and n > o.pass then -- 辻風：刀を納めた後、斬った跡が一度に開く
			Fx.slash(cf, n * 71 % 180 - 90, 11, 2.0, n % 2 == 0 and y.hot or y.color, 0.4, n % 2 == 0, y.ink, y.core)
			task.delay(lead, hurt, n, 1.2)
		else
			stand(ouYaw + n * o.turn, o.near)
			swing(o.clips[(n - 1) % #o.clips + 1], lead, o.speed, 0.04)
			Spirit.strike(me, n, false, o.clips[(n - 1) % #o.clips + 1][1], o.speed)
			task.delay(math.max(0, lead - 0.07), function() Fx.slash(cf, n * 67 % 180 - 90, o.slow and 11 or 7.5, o.slow and 4.4 or 2.2, n % 2 == 0 and y.hot or y.color, o.slow and 0.4 or 0.26, n % 2 == 0, y.ink, y.core) end)
			Fx.sound(y.swing[1], r, 0.7, y.swing[3] * 1.1)
			task.delay(lead, function()
				hurt(n, o.slow and 1.8 or 1.1)
				if o.slow then Fx.fissure(low, r.CFrame.LookVector, 6 * M, 30 * M); Fx.rocks(low, 7, 0.9); Fx.dust(low, 1.8); Fx.sound("slam", mid, 0.9); Fx.hit(1.4); a.puppet.freeze = 0.12 end
			end)
		end
	elseif n == #at and not st.swung and ouT >= at[n] - (o.pass and 0.95 or 0.58) then
		st.swung = true
		task.delay(o.pass and 0.6 or 0.2, function() Spirit.strike(me, n, true, o.last[1], o.last[3]) end)
		if o.pass then stand(ouYaw + math.pi, o.last[4]); r.CFrame = r.CFrame * CFrame.Angles(0, math.pi, 0); a.puppet:play("sheathe", { from = 0.95, speed = o.last[3], fade = 0.1, restart = true }) -- 背を向けて、静かに納める
			task.delay((o.last[2] - 0.95) / o.last[3], function() Fx.sound("kin", r, 1, 1.2); Fx.sound("sheathe", r, 0.9, 1.1); Fx.card(a.puppet:at("Saya").Position, "glint", 14, -12, y.core, 0.3, 1.3, 3, true) end)
		else stand(ouYaw, o.last[4]); swing(o.last, at[n] - ouT, o.last[3], 0.1); Fx.sound("sheathe", r, 0.8, 0.8) end
	elseif n == #at and ouT >= at[n] then
		ouI = n
		local cf = CFrame.lookAt(mid, mid + r.CFrame.LookVector)
		local main = arcOf(me, o.last[1]) or { 12 }
		Fx.slash(cf, main[1], 16, 6, y.color, 0.6, main[4], y.ink, y.core); Fx.slash(cf, 58, 12, 4, y.hot, 0.5, false, y.ink, y.core); Fx.slash(cf, -62, 12, 4, y.hot, 0.5, true, y.ink, y.core)
		local side = CFrame.Angles(0, 0, math.rad(main[1]))
		local dir = (cf.Rotation * side).RightVector * 34
		Fx.streak(mid - dir, mid + dir, 2.4, y.core, 0.5)
		Fx.impact(mid, r.CFrame.RightVector, 2.4, y.hot); Fx.sound("cut_heavy", mid, 1, y.cut[2]); Fx.sound("final", mid, 1); Fx.sound("break", mid, 0.6, 0.8); Fx.sound(y.swing[1], r, 1, 0.85)
		Fx.motes(y.motes or "ember", mid, Vector3.yAxis, 4); Fx.ink(mid, r.CFrame.LookVector, 2.6); Fx.dust(low, 2); Fx.rocks(low, 8, 0.9)
		Fx.papers(low, y == Style.shiranagashi and 60 or y == Style.mumei and 26 or 8)
		if y.quake then for i = -1, 1 do Fx.fissure(low, (r.CFrame * CFrame.Angles(0, i * 0.6, 0)).LookVector, 10 * M, 34 * M) end; Fx.sound("slam", mid, 1, 0.8); Fx.sound("crack", mid, 1) end
		if y.drain then Fx.drain(mid, function() return r.Position + Vector3.new(0, 1, 0) end, 18) end
		if o.rain then for i = 1, 10 do task.delay(i * 0.03, function() local d = Vector3.new(math.random(-12, 12), 0, math.random(-12, 12)); Fx.streak(mid + d + Vector3.new(0, 30, 0), mid + d - Vector3.new(0, 4, 0), 0.7, y.hot, 0.3) end) end end
		Hud.flash(Color3.new(1, 1, 1), 0.15); Hud.title(w.name, "", 1.2); Hud.combo(true); Fx.hit(1.7)
		a.puppet.freeze, bossFreeze = 0.26, 0.26
		if phase() ~= "path" then slip += r.CFrame.LookVector * 2.4 end
	end
end
local function control(r: BasePart, h: Humanoid, dt: number)
	local a = actors[me]
	local dir = h.MoveDirection
	local dist = (r.Position - foeCF.Position).Magnitude / M
	local face: number? = nil
	h.AutoRotate = false
	if st.mode == "act" then
		if st.name == "charge" then -- 鞘に手をかけ、低く構えて溜める
			st.ct += dt
			st.t = math.min(0.62, st.t + dt * rate("charge"))
			local lv = Rules.level(C, st.ct)
			if foe or phase() == "fight" then if dist < 12 then st.face = Rules.yawTo(foeCF.X - r.Position.X, foeCF.Z - r.Position.Z) end elseif dir.Magnitude > 0.1 then st.face = Rules.yawTo(dir.X, dir.Z) else st.face = yaw end
			local hilt = a.puppet:at("HandR").Position
			st.fx.set(r.Position, hilt, math.min(1, st.ct / C.charge.at[3]), lv)
			if lv > st.clv then
				st.clv = lv
				Fx.sound("kin", r, 0.35 + 0.12 * lv, 0.8 + 0.2 * lv)
				Fx.card(hilt, "glint", 7 + 5 * lv, -12, Fx.heat[lv], 0.3, 1.3, 3, true)
				Fx.card(r.Position - Vector3.new(0, 0.6, 0), "ring", 7, 0, Fx.heat[lv], 0.3, 1.5 + 0.3 * lv, 1)
				Fx.hit(0.18 * lv)
				if lv == 3 then Fx.sound("musou", r, 0.4, 1.3); Fx.leaves(r.Position - Vector3.new(0, 2.4, 0), Vector3.yAxis, 16) end
			end
			Hud.charge(st.ct, C.charge.at, lv)
			if st.rel then
				if lv >= 1 then
					st.lv = lv
					begin("heavy", C.charge.start)
				elseif st.hk == "attack" then begin(st.cutoff or first(), 0.10) end -- すぐ離したら、続きの太刀として振る
			end
		end
		if a.puppet.freeze <= 0 and st.name ~= "charge" then
			a.puppet.speed = pace()
			st.t += dt * a.puppet.speed
		end
		h.WalkSpeed = 0
		face = st.face
		local g = Puppet.load("hero", clipOf(me, st.name))
		local rx, rz = Rules.root(g, st.t)
		local dx, dz = rx - st.rx, rz - st.rz
		st.rx, st.rz = rx, rz
		local move = r.CFrame:VectorToWorldSpace(Vector3.new(dx, 0, dz) * M)
		if st.name == "ougi" then move = Vector3.zero; face = nil; ougi(a, r, dt) end
		if S[st.name] and st.lunge > 0 then
			local s = S[st.name]
			local w = s.to - s.from * 0.4
			if st.t > s.from * 0.4 and st.t < s.to and dist > near() - 0.1 then move += r.CFrame.LookVector * st.lunge * M * dt * (a.puppet.freeze <= 0 and pace() or 0) / w end
		end
		if st.name == "dodge" then
			-- 戦いの間は鬼を見たまま跳ぶ。それ以外は進む方を向く
			face = lock and fighting() and Rules.yawTo(foeCF.X - r.Position.X, foeCF.Z - r.Position.Z) or (dir.Magnitude > 0.1 and Rules.yawTo(st.dir.X, st.dir.Z) or nil)
			local D = C.player.dodgeSec
			local f = function(t: number): number local u = math.clamp(t / D, 0, 1); return 1 - (1 - u) ^ 2 end
			move = st.dir * C.player.dodgeDist * M * (f(st.t) - f(st.t - dt))
		elseif st.name == "drink" and dir.Magnitude > 0.1 then
			h.WalkSpeed = 0.7 * M
		end
		r.CFrame += Vector3.new(move.X, 0, move.Z)
		-- 刃の光と、刃が届いたか
		local s = S[st.name]
		local arc = arcOf(me, st.name)
		local y = Style.of(me)
		local long = st.name == "heavy" and C.charge.reach[st.lv or 0] or 0
		if arc and not st.arc and st.t >= arc[5] then
			st.arc = true
			if st.name ~= "heavy" then -- 踏み込んだ足が地を打ち、刃が風を割る
				Fx.sound(y == Style.mumei and s.last and "swing_heavy" or y.swing[1], r, y.swing[2], y.swing[3] * (s.last and 0.93 or 1))
				Fx.dust(r.Position + r.CFrame.LookVector * 1.4 - Vector3.new(0, 2.7, 0), 0.3)
			end
			Fx.sound("stamp", r, (st.name == "heavy" and 0.9 or 0.55) * (y.stamp or 1))
			Fx.kick(s.last and 1.6 or st.name == "heavy" and 1.2 or 0.5, wayOf(me, st.name) * 0.7, wayOf(me, st.name) * (st.name == "heavy" and 2.2 or 1.3))
			local on = musou()
			local lv = st.name == "heavy" and (st.lv or 0) or 0
			local k = (on and 1.25 or 1) * (1 + math.max(0, lv - 1) * 0.28)
			Fx.slash(r.CFrame * CFrame.new(0, 0.5, 0.4), arc[1], arc[2] * k, arc[3] * (on and 1.2 or 1), on and y.hot or lv > 1 and y == Style.mumei and Fx.heat[lv] or y.color, st.name == "heavy" and 0.30 + lv * 0.05 or y.life + 0.05, arc[4], y.ink, y.core)
			Fx.motes(y.motes, r.Position + r.CFrame.LookVector * 4 + Vector3.new(0, 0.6, 0), r.CFrame.RightVector * wayOf(me, st.name) + r.CFrame.LookVector, (s.last or lv > 1) and 1.3 or 0.6)
			if on and s.last then Fx.slash(r.CFrame * CFrame.new(0, 0.7, -1.2), -arc[1] * 0.6, arc[2] * 1.45, arc[3] * 0.6, y.hot, 0.36, not arc[4], y.ink, y.core); Fx.card(r.Position + r.CFrame.LookVector * 3, "splat", 9, math.random(0, 360), y.deep, 0.4, 1.6, 1) end
			if y.quake and s.last then Fx.rocks(r.Position + r.CFrame.LookVector * 5 - Vector3.new(0, 2.6, 0), 4, 0.6); Fx.dust(r.Position + r.CFrame.LookVector * 5 - Vector3.new(0, 2.6, 0), 1.2); Fx.sound("slam", r, 0.45, 1.1); Fx.hit(0.7) end
			if lv == 3 then Fx.slash(r.CFrame * CFrame.new(0, 0.9, -1), 26, 12, 1.4, y.hot, 0.5, false, y.ink, y.core); Fx.card(r.Position + r.CFrame.LookVector * 2, "ring", 9, 0, Fx.heat[3], 0.35, 2.6, 1.6) end
			if st.name == "heavy" then Fx.leaves(r.Position - Vector3.new(0, 2.2, 0), r.CFrame.LookVector, 8 + 8 * lv); Fx.hit(0.25 + 0.2 * lv) end
			if st.name == "heavy" or s.last then Fx.dust(r.Position - Vector3.new(0, 2.6, 0), 0.5) end
		end
		if s and st.t >= s.from and st.t <= s.to and phase() == "path" then -- 一振りで、触れた相手をみな斬る
			local w = a.puppet:at("Weapon")
			for k = 0, 3 do
				local q = a.prevW and a.prevW:Lerp(w, k / 3) or w
				for _, t in Mobs.touch(q * Vector3.new(0, BLADE0 * M, 0), q * Vector3.new(0, (edgeOf() + long) * M, 0)) do
					local m, pos = t[1], t[2]
					if st.cut[m] then continue end
					st.cut[m] = true
					Hit:FireServer(st.name, "body", pos, m.id)
					local big, stop = bite(r, pos, m.kind == "katashiro")
					m.freeze = stop + 0.015
					m.slip += r.CFrame.LookVector * (m.def.big and (big and 0.7 or 0.35) or big and 2.4 or 1.1)
				end
			end
		end
		if s and not st.hitDone and st.t >= s.from and st.t <= s.to and (phase() == "fight") then
			local w = a.puppet:at("Weapon")
			for k = 0, 3 do
				local q = a.prevW and a.prevW:Lerp(w, k / 3) or w
				local part, pos = touchBoss(q * Vector3.new(0, BLADE0 * M, 0), q * Vector3.new(0, (edgeOf() + long) * M, 0))
				if part and pos then
					st.hitDone = true
					Hit:FireServer(st.name, part, pos)
					local big, stop = bite(r, pos, false)
					bossFreeze = stop
					slip += r.CFrame.LookVector * (big and 1.3 or 0.45) -- 鬼がわずかに押される
					break
				end
			end
		end
		if s and st.name == "heavy" and st.t > 0.93 and not st.swung then st.swung = true; Fx.sound("swing_heavy", r, 0.75 + 0.1 * (st.lv or 0), 1.05 - 0.07 * (st.lv or 0)); Fx.sound("draw", r, 0.5, 1.25) end
		local free = s and s.free or FREE[st.name] or 0.6
		if s and st.t > s.free and dir.Magnitude < 0.1 and not st.buffer then free = Puppet.load("hero", st.name).len end
		if st.name == "ougi" then free = art().free end
		if st.t >= free then st.mode, st.name, st.swung = "free", "", false; st.lastFight = os.clock(); if st.face then st.face = nil end end
	elseif st.mode == "free" then
		-- 走る時・離れた時は刀を納める
		local want = sprint or dist > 9 or phase() == "wait" or phase() == "win" or (phase() == "path" and not foe and os.clock() - st.lastFight > 6)
		if st.drawn and want and os.clock() - st.lastFight > (sprint and 0.1 or 2.2) then begin("sheathe"); return end
		h.WalkSpeed = (st.drawn and C.player.drawn or (sprint or Hud.touch or dir.Magnitude > 0.1 and fighting()) and C.player.run or C.player.walk * 1.5) * M
		if st.drawn and lock and fighting() then face = Rules.yawTo(foeCF.X - r.Position.X, foeCF.Z - r.Position.Z) elseif dir.Magnitude > 0.1 then face = Rules.yawTo(dir.X, dir.Z) end
	else
		h.WalkSpeed = 0
	end
	-- 押し続けたら溜めに入る。振り始めた直後なら、振らずにそのまま構えへ移る
	if st.hold and st.hk == "attack" and phase() ~= "purge" and st.name ~= "charge" and st.mode ~= "down" then
		local s = st.mode == "act" and S[st.name]
		if os.clock() - st.hold > 0.11 and (s and st.name ~= "heavy" and st.t < s.from - 0.01 or os.clock() - st.hold > 0.2 and can("charge")) then st.buffer = nil; st.cutoff = s and st.t < s.from and st.name or first(); begin("charge") end
	end
	if st.buffer then
		local b = st.buffer
		if os.clock() - st.bufferT > 0.45 then st.buffer = nil
		elseif (b == "attack" and (st.mode == "free" or can(first()))) or (b ~= "attack" and (st.mode == "free" or can(b))) then st.buffer = nil; try(b) end
	end
	if st.kick.Magnitude > 0.5 then r.CFrame += st.kick * dt; st.kick *= math.exp(-dt * 6.5) end
	if face then
		local _, cy = r.CFrame:ToOrientation()
		r.CFrame = CFrame.new(r.Position) * CFrame.Angles(0, cy + Rules.wrap(face - cy) * math.min(1, dt * 16), 0)
	end
	if phase() == "path" then -- 道の外へ出ない・敵の体に埋まらない・霧の壁を越えない
		for _, m in Mobs.list do
			local v = Vector3.new(r.Position.X - m.cf.X, 0, r.Position.Z - m.cf.Z)
			local b = (m.def.body + 0.3) * M
			if m.alive and st.name ~= "dodge" and v.Magnitude < b and v.Magnitude > 0.01 then r.CFrame += v.Unit * math.min(b - v.Magnitude, dt * 24) end
		end
		local x, y = -r.Position.X / M, r.Position.Z / M
		local nx, ny = Rules.keep(Path, x, y, 0.35)
		nx, ny = Rules.gate(C.path, State:GetAttribute("Step"), nx, ny)
		if nx ~= x or ny ~= y then r.CFrame += Vector3.new(x - nx, 0, ny - y) * M end
		return
	end
	-- 鬼の体に埋まらない・広場の外へ出ない
	local v = Vector3.new(r.Position.X - bossCF.X, 0, r.Position.Z - bossCF.Z)
	if not st.gone and v.Magnitude < C.boss.body * M and v.Magnitude > 0.01 then r.CFrame += v.Unit * (C.boss.body * M - v.Magnitude) end
	local q = Vector3.new(r.Position.X, 0, r.Position.Z)
	if q.Magnitude > C.radius * M and q.Z > C.gate * M then r.CFrame += q.Unit * (C.radius * M - q.Magnitude) end
end

local rayP = RaycastParams.new()
rayP.FilterType = Enum.RaycastFilterType.Include
local fov = 66
local function camera(r: BasePart, dt: number)
	yaw -= stick.X * dt * 2.6
	pitch += stick.Y * dt * 1.8
	pitch = math.clamp(pitch, math.rad(-55), math.rad(38))
	local ph = phase()
	local aim = lock and (ph == "fight" or ph == "purge" or ph == "intro") and not st.gone or lock and ph == "path" and foe ~= nil
	local chest = foeAt
	if aim then
		local v = chest - r.Position
		local want = Rules.yawTo(v.X, v.Z)
		yaw += Rules.wrap(want - yaw) * math.min(1, dt * (foe and not foe.def.big and 3 or 5))
		pitch += (math.rad(-7) - pitch) * math.min(1, dt * 3)
	end
	local rot = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
	local show = st.mode == "act" and st.name == "ougi"
	local head = r.Position + Vector3.new(0, 2.1, 0)
	local back = aim and 13.5 or 11
	local z = Zoom.step(dt, show or ph == "intro" or ph == "win" or st.mode == "down")
	local side = math.min(1, z)
	local want = head + rot * Vector3.new((aim and 2.6 or 1.9) * side, 1.2 * side, back * z)
	if show then -- 奥義の間は、鬼を中心にゆっくり回り込む
		head = st.ouC + Vector3.new(0, (foe and 1.4 or 2.2) * M, 0)
		want = head + CFrame.Angles(0, 0.55 + ouT * 0.3, 0) * ouCam * (ouT < art().at[#art().at] - 0.5 and 15 or 18) + Vector3.new(0, 1.5, 0)
	end
	local face = st.mode == "act" and st.name == "musou" and st.t < 0.6 and not Zoom.first
	if face then head = r.Position + Vector3.new(0, 1.9, 0); want = head + r.CFrame:VectorToWorldSpace(Vector3.new(2.0 - st.t * 1.2, -0.5 + st.t * 0.5, -5.4 + st.t)) end
	rayP.FilterDescendantsInstances = { workspace:FindFirstChild("Map") :: Instance }
	local ray = workspace:Raycast(head, want - head, rayP)
	if ray and ray.Instance.Name ~= "Block" and ray.Instance.Name ~= "Stump" then want = head + (ray.Position - head) * 0.92 end
	if want.Y < 0.8 then want = Vector3.new(want.X, 0.8, want.Z) end
	if ray and Zoom.first then want = head end
	camPos = camPos and not Zoom.first and (camPos :: Vector3):Lerp(want, 1 - math.exp(-dt * 14)) or want
	local look = aim and (Zoom.first and chest or head:Lerp(chest, 0.45) + rot.RightVector * 1.0) or want + rot.LookVector * 20
	if show then look = head - Vector3.new(0, 1.5, 0) end
	if face then camPos, camLook, look = want, head + r.CFrame.RightVector * -0.9, head + r.CFrame.RightVector * -0.9 elseif st.faced then camPos, camLook = nil, nil; camPos = want end
	st.faced = face
	camLook = camLook and (aim and not Zoom.first or show) and (camLook :: Vector3):Lerp(look, 1 - math.exp(-dt * 10)) or look
	Zoom.body(actors[me] and actors[me].puppet.model)
	Fx.shake = math.max(0, Fx.shake - dt * 3.2)
	local s, t = Fx.shake * Fx.shake, os.clock() * 31
	local sh = CFrame.Angles(math.noise(t, 1) * 0.055 * s, math.noise(t, 2) * 0.055 * s, math.noise(t, 3) * 0.04 * s)
	Fx.tilt *= math.exp(-dt * 8)
	st.lean = (st.lean or Vector3.zero):Lerp(Fx.tilt, 1 - math.exp(-dt * 30))
	sh *= CFrame.Angles(math.rad(st.lean.X), math.rad(st.lean.Y), math.rad(st.lean.Z))
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt(camPos :: Vector3, camLook :: Vector3) * sh
	Fx.zoom *= math.exp(-dt * 9)
	local wind = st.name == "charge" and math.min(1, st.ct / C.charge.at[3]) or 0
	if face then fov = 46 end
	fov += ((musou() and 72 or aim and 64 or 66) - 13 * wind - fov) * math.min(1, dt * 5)
	if wind >= 1 then Fx.shake = math.max(Fx.shake, 0.22) end
	cam.FieldOfView = fov - Fx.zoom -- 当てた瞬間に、画面がぐっと寄る
	if UIS.MouseEnabled and not Hud.touch then local on = Hud.choosing(); UIS.MouseBehavior, UIS.MouseIconEnabled = on and Enum.MouseBehavior.Default or Enum.MouseBehavior.LockCenter, on end
	local v, on = cam:WorldToViewportPoint(chest)
	Hud.mark(aim and on and (ph == "fight" or ph == "path") and Vector2.new(v.X, v.Y) or nil)
end

---------------------------------------------------------------- 道端の物を調べる
local explore: (BasePart) -> (), cull: (BasePart, number) -> ()
local MARK = { low = "腰ほどの低い所に、小さななた目が三つ。子どもの手が、届く高さだ。", high = "大人の目の高さに、深いなた目が三つ。子どもの手は、届かない。", none = "印はない。竹の肌が、濡れているだけだ。" }
local function spottedFar(p: Vector3): number local r = root(); return r and ((r.Position - p) * Vector3.new(1, 0, 1)).Magnitude / M or 1e9 end
local LOOK: { any } = {
	{ -1.9, -157.5, "近道の札を読む", function() Act:FireServer("look", "skip") end, "start" },
	{ 1.3, -114.2, "落ちている紙を読む", function() st.note = true; Act:FireServer("look", "paper"); Hud.paper("おとうが\nまよわないように", "子どもの字だ。\n低い所で書いたのか、紙の下だけが汚れている。\n道の印も、この子が付けたのだろう。\n背は、大人の腰ほど。") end },
	{ -7.2, -109.6, "地蔵に手を合わせる", function() Act:FireServer("look", "jizo"); Fx.sound("bell", nil, 0.4, 1.2); Hud.say({ "三つ並んだ地蔵。前掛けは、古いのに、ほつれが繕ってある。", "傷と水が、元に戻った。" }) end },
	{ 1.6, -137.2, "地蔵に手を合わせる", function() Act:FireServer("look", "jizo"); Fx.sound("bell", nil, 0.4, 1.2); Hud.say({ "傷と水が、元に戻った。" }) end },
	{ 5.4, -35.2, "地蔵に手を合わせる", function() Act:FireServer("look", "jizo"); Fx.sound("bell", nil, 0.4, 1.2); Hud.say({ "傷と水が、元に戻った。" }) end },
	{ -8.6, -61, "書き付けを読む", function() Act:FireServer("look", "memo"); Hud.paper("米 三俵\n残る家の者 五人へ", "村の寄合の控え。\n誰に渡すのか、名の所だけが、\n墨で塗りつぶされている。") end },
}
-- 木こりの家
local HUT = CFrame.new(-Room.x * M, 0, Room.y * M) * CFrame.Angles(0, math.rad(Room.yaw), 0)
local function hut(x: number, y: number, z: number): Vector3 return HUT * (Vector3.new(-x, z, y) * M) end
local function inside(name: string, x: number, y: number, word: string, go: () -> (), when: (() -> boolean)?)
	local a, b = Room.at(x, y)
	table.insert(LOOK, { a, b, name, go, when, word })
end
local bowlP: MeshPart, boardP: BasePart?, boardAt: CFrame
do
	local src, q = (models :: any).Bits:FindFirstChild("Bowl"), House.mesh.Bowl
	bowlP = src and src:Clone() or Instance.new("Part") :: any
	bowlP.Anchored, bowlP.CanCollide, bowlP.CanQuery, bowlP.CanTouch = true, false, false, false
	bowlP.Size = Vector3.new(q[5], q[7], q[6]) * M
	bowlP.Parent = workspace
	boardP = map:FindFirstChild("Board") :: BasePart?
	boardAt = boardP and boardP.CFrame or CFrame.new()
	local fire = Instance.new("PointLight")
	fire.Color, fire.Range, fire.Brightness, fire.Shadows = Color3.fromRGB(255, 138, 62), 26, 2.2, true
	fire.Parent = Fx.spot(hut(House.hearth[1], House.hearth[2], Room.floor + 0.62))
	st.fire = fire
	for _, l in { { 0, -3.3, 2.3, 18, 0.8 }, { 2.3, -2.5, 1.7, 9, 1.4 }, { 0, 0.4, 2.9, 26, 0.55 } } do -- 戸口から入る、青い外の光
		local g = Instance.new("PointLight")
		g.Color, g.Range, g.Brightness = Color3.fromRGB(150, 184, 200), l[4], l[5]
		g.Parent = Fx.spot(hut(l[1], l[2], l[3]))
	end
end
local deed: BasePart
local function bowlTo(v: number)
	bowlP.Transparency = v == 1 and 1 or 0
	local t = House.tray[Room.seat]
	bowlP.CFrame = v == 2 and CFrame.new(hut(t[1] - 0.09, t[2] + 0.02, Room.floor + 0.165 + 0.036)) or CFrame.new(hut(Room.bowl[1], Room.bowl[2], Room.floor + 0.036))
	if boardP then boardP.CFrame = boardAt * CFrame.new(v == 2 and Vector3.new(0, 0.07, 0.95) * M or Vector3.zero) end
	deed.Transparency = v == 2 and 0 or 1
	local g = deed:FindFirstChildOfClass("PointLight")
	if g then g.Enabled = v == 2 end
end
st.seat = function(i: number, ok: boolean)
	local t = House.tray[i]
	bowlP.Transparency, bowlP.CFrame = 0, CFrame.new(hut(t[1] - 0.09, t[2] + 0.02, Room.floor + 0.2))
	Fx.sound("rustle", bowlP.Position, 0.8, 0.8)
	st.seatBusy = os.clock() + 1.6
	task.delay(1.5, function()
		bowlTo(State:GetAttribute("Bowl") or 0)
		if ok then
			Fx.sound("crack", boardAt.Position, 0.8, 0.8); Fx.dust(boardAt.Position, 0.5)
			Hud.say({ "家の主が座る、横座。", "六つ目の膳は、帰らない男のために、毎晩並べてあった。", "……床板が、浮いた。" })
		else
			Fx.sound("drag", nil, 0.35, 1.2)
			Hud.say({ "瞬きをした間に、椀が消えた。……元の所に、落ちている。", "ここは、もう、誰かの席だ。" })
		end
	end)
end
inside("欠けた椀を拾う", Room.bowl[1], Room.bowl[2], "拾う", function()
	Act:FireServer("look", "bowl"); Fx.sound("rustle", nil, 0.6)
	Hud.say({ "縁の欠けた椀。欠けは、長く使って丸くなっている。", "膳が一つだけ、椀が足りない。……誰の席だろう。" })
end, function() return State:GetAttribute("Bowl") == 0 and os.clock() > (st.seatBusy or 0) end)
for i, s in House.seat do
	inside(i == 1 and "奥の席を調べる" or "席を調べる", s[1], s[2], "調べる", function()
		local t = Room.seats[i]
		if State:GetAttribute("Bowl") ~= 1 then Hud.say(t) return end
		Hud.menu("この席に、椀を置くか", t[2] or t[1], { { "椀を置く", function() Act:FireServer("look", "seat" .. i) end }, { "やめておく", function() end } })
	end, function() return State:GetAttribute("Bowl") ~= 2 end)
end
inside("書き付けを読む", 4.0, 2.9, "読む", function()
	Act:FireServer("look", "record")
	Hud.paper("祖母　きわ\n女房　とよ\n長男　松吉\n長女　はつ\n次男　竹", "この家の者、五人。\n一番上の行だけ、墨で塗りつぶされている。\n……膳は、六つある。")
end)
inside("証文を読む", House.board[1], House.board[2], "読む", function()
	Act:FireServer("look", "deed")
	Hud.paper("一人を　山へ\n残る家族は　村が養う", "寄合の判が、十。\n受け取った者の名は、墨で消されている。\n紙の端に、力の入りすぎた、左手の跡。")
end, function() return State:GetAttribute("Bowl") == 2 end)
inside("柱の傷を調べる", 3.1, -2.1, "調べる", function()
	Act:FireServer("look", "post")
	Hud.say({ "大人の背丈の所に、斧の打ち傷。何度も、何度も、打ちつけてある。", "傷は、どれも左側が深い。", "……出ていく前の晩に、付けたのだろうか。" })
end)
inside("低い所の文字を読む", 1.9, -1.9, "読む", function()
	Act:FireServer("look", "name")
	Hud.paper("おとう　やすけ\nはつ　これだけ　のびた", "背比べの線の横に、子どもの字。\n大人たちは、漢字の名だけを、\n塗りつぶして回ったらしい。")
end)
local AXE = {
	{ "刃こぼれのない、手入れされた斧。", "柄は、右手の形に減っている" },
	{ "ほかの二本より、柄が太い。柄の端に、線が五本。", "柄は、左手の形に、深く減っている" },
	{ "柄に、村の焼き印がある。", "柄は、右手の形に減っている" },
}
for i, q in Room.axes do
	table.insert(LOOK, { q[1], q[2], "斧を調べる", function()
		local t = AXE[i]
		if State:GetAttribute("Step") ~= "axe" then Hud.say({ t[1], t[2] .. "。" }) return end
		Hud.menu("この斧を、抜くか", t[2], { { "抜く", function() Act:FireServer("look", "axe" .. i) end }, { "ほかを見る", function() end } })
	end })
end
local axeFlag = {}
for i, q in Room.axes do axeFlag[i] = Hud.flag(Vector3.new(-q[1] * M, 1.6 * M, q[2] * M), "斧") end
local hutFlag = Hud.flag(hut(0, -4.4, 2.0), "木こりの家")
-- 段階ごとの道しるべ。手が止まっている時は、少しずつ詳しくする
local function roomGuide(on: boolean)
	local s = State:GetAttribute("Step")
	local late = os.clock() - (st.stepAt or 0)
	local bowl = State:GetAttribute("Bowl") or 0
	hutFlag.set(on and s == "hut" and spottedFar(hut(0, 0, 0)) > 9 and "木こりの家" or nil)
	for i, f in axeFlag do f.set(on and s == "axe" and "斧" or nil) end
	if not on then return end
	if s == "hut" then
		if spottedFar(hut(0, 0, 0)) > 9 then Hud.guide("木こりの家", "西の道を、灯りの方へ")
		elseif bowl == 0 then Hud.guide("余った膳", late > 60 and "上がり口に落ちている、欠けた椀を拾う" or "家の中を調べる")
		elseif bowl == 1 then Hud.guide("余った膳", late > 150 and "囲炉裏の奥、土間を見渡す席に置く" or late > 80 and "持ち物の無い席が、一つだけある" or "欠けた椀を、持ち主の席に置く")
		else Hud.guide("床の下", "浮いた床板の下を見る") end
	elseif s == "out" then Hud.guide("木こりの家", "外へ出る")
	elseif s == "axe" then Hud.guide("折れた斧", late > 90 and "左手の形に減った斧を、抜く" or string.find(State:GetAttribute("Clues") or "", "post") and "柱の傷は、左側が深い。合う斧を抜く" or "家の柱の傷に合う斧を、選ぶ")
	elseif s == "wind" then Hud.guide("薪割り場の先", "風の来る方へ")
	elseif s == "name" then Hud.guide("名寄せ", "帳面を開き、三つの欄を埋める")
	elseif s == "last" then Hud.guide("切り株の広場へ", "引きずった溝をたどる") end
end
local TRACE = require(Shared.Trace).list
local tflags = {}
for i, q in TRACE do
	table.insert(LOOK, { q.x, q.y, q.name, function() Hud.say(q.say); if i == 3 then Fx.sound("leaf4", nil, 0.5, 0.8) end; Act:FireServer("look", "trace" .. i) end, "trace" })
	tflags[i] = Hud.flag(Vector3.new(-q.x * M, 1.5 * M, q.y * M), "")
end
for i, q in Path.marks do table.insert(LOOK, { q[1] * 0.93, -104 + (q[2] + 104) * 0.93, "竹の印を調べる", function() st.seen = st.seen or {}; st.seen[i] = true; Hud.say({ (MARK :: any)[State:GetAttribute("Mark" .. i) or "none"] }) end, "fork" }) end
local function sheet(x: number, y: number, z: number): BasePart -- 落ちている紙。かすかに光る
	local p = Fx.spot(Vector3.new(-x * M, z * M, y * M))
	p.Size, p.Transparency, p.Color, p.CFrame = Vector3.new(1.0, 0.03, 1.4), 0, Color3.fromRGB(214, 203, 176), CFrame.new(-x * M, z * M, y * M) * CFrame.Angles(0.04, 0.6, 0.03)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = Color3.fromRGB(255, 236, 196), 9, 0.9
	l.Parent = p
	return p
end
do
	local x, y = Room.at(4.0, 3.45)
	sheet(x, y, Room.floor + 0.72)
	x, y = Room.at(House.board[1], House.board[2])
	deed = sheet(x, y, Room.floor - 0.2)
	bowlTo(State:GetAttribute("Bowl") or 0)
	State:GetAttributeChangedSignal("Bowl"):Connect(function() if os.clock() > (st.seatBusy or 0) then task.delay(0.15, function() if os.clock() > (st.seatBusy or 0) then bowlTo(State:GetAttribute("Bowl") or 0) end end) end end)
end
sheet(1.3, -114.2, 0.03)
sheet(-8.6, -61, 0.03)
do -- 近道の立て札
	local p = Fx.spot(Vector3.new(1.9 * M, 1.05 * M, -157.5 * M))
	p.Size, p.Transparency, p.Color, p.Material, p.CFrame = Vector3.new(0.16, 1.7, 3.0), 0, Color3.fromRGB(96, 78, 60), Enum.Material.Wood, CFrame.lookAt(p.Position, Vector3.new(0, 1.05 * M, -160.5 * M)) * CFrame.Angles(0, math.pi / 2, 0)
	local leg = Fx.spot(p.Position - Vector3.new(0, 1.7, 0))
	leg.Size, leg.Transparency, leg.Color, leg.Material = Vector3.new(0.3, 3.4, 0.3), 0, Color3.fromRGB(70, 56, 44), Enum.Material.Wood
	for _, f in { Enum.NormalId.Left, Enum.NormalId.Right } do
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = f, Enum.SurfaceGuiSizingMode.PixelsPerStud, 60, 0.4
		g.Parent = p
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency, t.Size, t.TextScaled, t.Text, t.TextColor3 = 1, UDim2.fromScale(1, 1), true, "赤鬼の広場へ\n（近道・試し用）", Color3.fromRGB(230, 220, 196)
		t.Parent = g
	end
end
local spotted: any = nil
-- 分かれ道：灯りと目印。紙を読む → 三つの印を見比べる → 低い印の道へ
local flags, noteFlag = {}, Hud.flag(Vector3.new(-1.3 * M, 0.9 * M, -114.2 * M), "紙")
for i, q in Path.marks do flags[i] = Hud.flag(Vector3.new(-q[1] * M, 2.35 * M, q[2] * M), "印") end
local TAG: any = { low = { "低い印", Color3.fromRGB(255, 214, 130) }, high = { "高い印", Color3.fromRGB(190, 196, 200) }, none = { "印なし", Color3.fromRGB(150, 156, 160) } }
local function forkGuide()
	local seen = State:GetAttribute("Traces") or ""
	for i, f in tflags do f.set(phase() == "path" and State:GetAttribute("Step") == "trace" and not string.find(seen, tostring(i)) and "調べる" or nil) end
	local on = phase() == "path" and State:GetAttribute("Step") == "fork" and not foe
	roomGuide(phase() == "path" and not foe)
	noteFlag.set(on and not st.note and "紙" or nil)
	local n = 0
	for i, f in flags do
		local k = TAG[State:GetAttribute("Mark" .. i) or "none"] or TAG.none
		if st.seen and st.seen[i] then n += 1; f.set(on and k[1] or nil, k[2]) else f.set(on and "調べる" or nil) end
	end
	if not on then return end
	local head = "迷い竹　" .. (State:GetAttribute("Fork") or 1) .. " / 3"
	if st.hint then Hud.guide(head, "子どもが付けた「低い印」の道へ進む")
	elseif not st.note then Hud.guide(head, "落ちている紙を読む")
	elseif n < 3 then Hud.guide(head, "三本の道の、杭の印を見比べる　" .. n .. " / 3")
	else Hud.guide(head, "この紙を書いた子の、手が届く印の道へ") end
end
State:GetAttributeChangedSignal("Low"):Connect(function() st.seen = {} end)
for _, l in Path.list do -- 石灯籠に火を入れる。分かれ道の三つは、遠くからも見えるよう明るく
	if l[1] == "Toro" then
		local fork = l[3] > -110 and l[3] < -90
		local q = Vector3.new(-l[2] * M, 1.33 * l[7] * M, l[3] * M)
		local f = Fx.spot(q)
		local g = Instance.new("PointLight")
		g.Color, g.Range, g.Brightness, g.Parent = Color3.fromRGB(255, 168, 84), fork and 24 or 13, fork and 2.2 or 0.9, f
		local b = Instance.new("BillboardGui")
		b.Size, b.LightInfluence, b.Brightness, b.Parent = UDim2.fromScale(fork and 5 or 3, fork and 5 or 3), 0, 1.6, f
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency, i.Size, i.Image, i.ImageRectOffset, i.ImageRectSize, i.ImageColor3, i.ImageTransparency, i.Parent = 1, UDim2.fromScale(1, 1), "rbxassetid://" .. require(Shared.Assets).img.fx_hit, Vector2.new(512, 512), Vector2.new(512, 512), Color3.fromRGB(255, 176, 92), 0.25, b
	end
end
Hud.press.look = function(d) if d then if Hud.note then Note.close() elseif Hud.reading() then Hud.paper(nil) elseif spotted and not Hud.choosing() then spotted[4]() end end end
Hud.notePick = Note.pick
KEYS[Enum.KeyCode.Q] = "look"
KEYS[Enum.KeyCode.H] = "home"
Hud.press.home = function(d)
	if not d or fighting() or phase() == "intro" or phase() == "win" or Hud.choosing() then return end
	Hud.menu("里へ帰る", "ここまでの道のりは、はじめからになる", { { "このまま進む", function() end }, { "灯ノ里へ帰る", function() Act:FireServer("home") end } })
end
me:GetAttributeChangedSignal("Going"):Connect(function() if me:GetAttribute("Going") then Hud.tip(""); Hud.veil(0, 1.2) else Hud.veil(1, 0.8) end end)
KEYS[Enum.KeyCode.DPadDown] = "look"
local NOTE: any = { 0, 0, "綴の帳面を開く", function() Note.open() end, nil, "開く" }
function explore(r: BasePart)
	local best, bd = nil, 2.1
	local s = State:GetAttribute("Step")
	if not foe and st.mode ~= "down" then
		local x, y = -r.Position.X / M, r.Position.Z / M
		for _, l in LOOK do
			local d = math.sqrt((l[1] - x) ^ 2 + (l[2] - y) ^ 2)
			if d < bd and (not l[5] or type(l[5]) == "function" and l[5]() or l[5] == s) then best, bd = l, d end
		end
	end
	if not best and s == "name" and not foe and phase() == "path" then best = NOTE end
	spotted = best
	st.fire.Brightness = 2.2 + 0.5 * math.noise(os.clock() * 4, 3)
	Hud.look(best and not Hud.choosing() and best[3] or nil, best and (best[6] or string.find(best[3], "読む") and "読む") or nil)
end
-- 遠くの竹や石は、霧で見えないので外しておく（スマホを軽くする）
local rows: { [number]: { Instance } }, shown: { [number]: boolean }, cullT = {}, {}, 0
for _, p in map:GetChildren() do
	if p:IsA("MeshPart") and p.Name ~= "Ground" and p.Name ~= "PathG" and p.Name ~= "PathW" and p.Name ~= "Notch" then
		local k = math.floor(p.Position.Z / M / 10)
		rows[k] = rows[k] or {}
		shown[k] = true
		table.insert(rows[k], p)
	end
end
function cull(r: BasePart, dt: number)
	cullT -= dt
	if cullT > 0 then return end
	cullT = 0.25
	local z, n = r.Position.Z / M / 10, 0
	for k, list in rows do
		local want = math.abs(k + 0.5 - z) < 5.4
		if want ~= shown[k] and n < 3 then
			n += 1
			shown[k] = want
			for _, p in list do p.Parent = want and map or nil end
		end
	end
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
	Mobs.update(State, now(), dt)
	local r, h = root()
	if phase() == "path" then
		foe = r and Mobs.pick(r.Position, foe) or nil
		if foe then foeCF, foeAt, st.lastFoe = foe.cf, foe.chest, os.clock() else foeCF = FAR end
	else foe, foeCF, foeAt = nil, bossCF, oni:at("Chest").Position end
	for _, p in Players:GetPlayers() do
		local c = p.Character
		local q = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not q then if actors[p] then dropActor(p) end continue end
		local a = actors[p]
		if not a then a = newActor(p); actors[p] = a end
		Name.follow(a, p, q, true)
		local legs
		if p == me and h then
			if h.Health > 0 then control(q, h, dt); settle(); judge(q); judgeMobs(q) end
			legs = locomote(a, q, dt, st.drawn, st.mode == "free")
			a.puppet:wield(p:GetAttribute("Blade") or "mumei")
			a.tilt = nil
			if st.mode == "act" and st.name == "dodge" then legs = dash(a, q, st.dir, st.t) end
		else
			local s = p:GetAttribute("Clip") :: string?
			if s and s ~= a.stamp then
				a.stamp = s
				local n, t = string.match(s, "([^|]+)|(.+)")
				if n then
					if n == "dodge" then a.dash = os.clock() end
					local wake = n == "musou" and Style.of(p).wake
					local sp = wake and wake[3] or S[n] and S[n].speed or SPEED[n] or 1
					if S[n] and S[n].step then Spirit.strike(p, S[n].step, S[n].last, n, sp * C.musou.of[Forge.of(p).blade].speed) end
					local head = n == "heavy" and a.last == "charge" and C.charge.start or wake and wake[2] or FROM[n] or 0
					a.last = n
					a.arcAt = arcOf(p, n)
					a.puppet:play(clipOf(p, n), { fade = 0.1, speed = sp, from = head + math.clamp(now() - tonumber(t) :: number, 0, 0.4) * sp, restart = true })
					a.free = os.clock() + ((S[n] and S[n].free or FREE[n] or 99) - head) / sp
				end
			end
			if S[a.last] and a.puppet.name == a.last then a.puppet.speed = S[a.last].speed * Rules.pace(S[a.last], a.puppet.time) end
			if a.arcAt and a.puppet.name == a.last and a.puppet.time >= a.arcAt[5] then
				local c, y = a.arcAt, Style.of(p)
				a.arcAt = nil
				Fx.slash(q.CFrame * CFrame.new(0, 0.5, 0.4), c[1], c[2], c[3], a.hot and y.hot or y.color, y.life + 0.05, c[4], y.ink, y.core)
				Fx.motes(y.motes, q.Position + q.CFrame.LookVector * 4, q.CFrame.LookVector, 0.6)
				Fx.sound(y.swing[1], q, y.swing[2] * 0.6, y.swing[3])
			end
			legs = locomote(a, q, dt, p:GetAttribute("Drawn") == true, os.clock() > (a.free or 0) and not p:GetAttribute("Down"))
			a.puppet:wield(p:GetAttribute("Blade") or "mumei")
			a.tilt = nil
			local went = a.prevP and (q.Position - a.prevP) * Vector3.new(1, 0, 1) or Vector3.zero
			if os.clock() - a.dash < 0.4 and went.Magnitude > 0.02 then legs = dash(a, q, went.Unit, os.clock() - a.dash) end
			a.prevP = q.Position
		end
		local g = ground(q)
		if (p == me and st.name == "charge" or p ~= me and a.last == "charge") and a.puppet.name == "heavy" and a.puppet.time > 0.6 then a.puppet.time, a.puppet.speed = 0.66 + 0.07 * math.sin(os.clock() * 2.4), 0 end -- 静かに息を整える
		a.puppet:update(dt, a.tilt and CFrame.new(g.Position) * a.tilt * g.Rotation or g, legs)
		local hot = now() < math.max(p:GetAttribute("Musou") or 0, p:GetAttribute("Ougi") or 0)
		local y = Style.of(p)
		Spirit.update(p, hot, p:GetAttribute("Blade") or "mumei", y, g, dt, p == me)
		if hot ~= (a.hot or false) or a.look ~= y then
			a.hot, a.look = hot, y
			a.glow.Enabled, a.glow.FillColor, a.glow.OutlineColor = hot, y.deep, y.hot
			a.trail.trail.Color, a.trail.trail.Lifetime = ColorSequence.new(hot and y.hot or y.color, hot and y.deep or y.color), y.life * (hot and 1.6 or 1)
			if a.aura then a.aura:Destroy(); a.aura = nil end
			if hot then a.aura = Fx.aura(q, y.hot, y.deep) end
		end
		local fast = (q.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude / M
		a.foot = a.foot or { FootL = { 0, false }, FootR = { 0, false } }
		for n, f in a.foot do
			local y = a.puppet:at(n).Position.Y - g.Position.Y
			local v = (y - f[1]) / M / math.max(dt, 0.004)
			f[1] = y
			if v < -0.45 then f[2] = true
			elseif f[2] and v > -0.12 then
				f[2] = false
				if fast > 0.3 and not q.Anchored then
					Fx.sound("step", q, fast > 2.4 and 0.5 or 0.28, n == "FootL" and 1 or 0.95)
					if fast > 2.4 then Fx.leaves(a.puppet:at(n).Position, q.CFrame.LookVector * -0.3, 2); if n == "FootL" then Fx.sound("rustle", q, 0.22) end end
				end
			end
		end
		local w = a.puppet:at("Weapon")
		local t0, t1 = w * Vector3.new(0, BLADE0 * M, 0), w * Vector3.new(0, (Forge.of(p).len - 0.06) * M, 0)
		local sp = a.prevW and (t1 - a.prevW * Vector3.new(0, (Forge.of(p).len - 0.06) * M, 0)).Magnitude / M / math.max(dt, 0.004) or 0
		setTrail(a.trail, t0, t1, sp > 8 and S[a.puppet.name] ~= nil)
		a.prevW = w
	end
	if r then
		camera(r, dt)
		if phase() == "path" then Hud.cue(mobCue(r)) else Hud.cue(nextCue(r)) end
		local left = (me:GetAttribute("Musou") or 0) - now()
		local ki = (me:GetAttribute("Jinki") or 0) / C.musou.need
		Hud.gauge(left > 0 and left / way().sec or ki, left > 0 and "on" or ki >= 1 and "ready" or "fill")
		if phase() == "path" then
			walked += h and h.MoveDirection.Magnitude * dt or 0
			if walked > 0.8 then learn("move") end
			local l, step = LESSON[lesson], State:GetAttribute("Step")
			if step == "start" and l then Hud.guide("稽古 " .. lesson .. " / " .. #LESSON .. "（飛ばして進んでもよい）", l[3] :: string)
			elseif step == "start" then Hud.guide("稽古おわり", "鳥居をくぐり、奥へ進む")
			elseif step == "trace" then
				local n = select(2, string.gsub(State:GetAttribute("Traces") or "", "%d", ""))
				if n < 3 then Hud.guide("木こりたちの跡　" .. n .. " / 3", "広場に残された物を調べる") else Hud.guide("霧の奥へ", "霧が、薄くなるのを待つ") end
			elseif step == "yard" and State:GetAttribute("Wave") == 0 then Hud.guide("薪割り場", "残された斧と、書き付けを調べる")
			elseif step == "fork" and not foe then -- 案内は forkGuide
			else Hud.guide(nil) end
			local big = nil
			for _, m in Mobs.list do if m.def.big and m.alive then big = m end end
			if big then Hud.boss(true, big.hp, big.o:GetAttribute("Max"), 0, 1, big.def.name); st.bigBar = true elseif st.bigBar then st.bigBar = false; Hud.boss(false, 1, 1, 0, 1) end
			forkGuide()
			explore(r)
			watch(dt, r)
		else Hud.guide(nil); Hud.look(nil); forkGuide() end
		Hud.peace(not (fighting() or phase() == "purge"))
		Book.tab(not fighting() and (phase() == "path" or phase() == "wait") and st.mode ~= "down", 50)
		Gear.tab(not fighting() and (phase() == "path" or phase() == "wait") and st.mode ~= "down", 90)
		Hud.exit(not fighting() and phase() ~= "win" and phase() ~= "intro" and phase() ~= "purge")
		cull(r, dt)
	end
	-- 曲と色：戦いの間だけ太鼓、怒ると赤みが差し、瀕死で色が抜ける
	local ph, rage = phase(), State:GetAttribute("Rage")
	battle.Volume += (((ph == "fight" or ph == "path" and os.clock() - (st.lastFoe or -9) < 1.5) and 0.42 or 0) - battle.Volume) * math.min(1, dt * 1.2)
	if r then Cut.edge(musou() and st.name ~= "musou", Style.of(me).hot, ((me:GetAttribute("Musou") or 0) - now()) / way().sec, dt) end
	battle.PlaybackSpeed = musou() and 1.16 or rage and 1.08 or 1
	forest.Volume += ((ph == "fight" and 0.12 or 0.4) - forest.Volume) * math.min(1, dt)
	local hp = me:GetAttribute("HP") or 100
	tone.Saturation += ((st.name == "musou" and -1 or musou() and -0.5 or hp < 30 and -0.6 or -0.22) - tone.Saturation) * math.min(1, dt * (st.name == "musou" and 16 or musou() and 5 or 2))
	tone.Contrast += ((musou() and 0.2 or 0.05) - tone.Contrast) * math.min(1, dt * 4)
	tone.TintColor = tone.TintColor:Lerp(musou() and Color3.new(1, 1, 1):Lerp(Style.of(me).hot, 0.16) or rage and ph == "fight" and Color3.new(1, 0.93, 0.89) or Color3.new(0.93, 1, 0.98), math.min(1, dt * 1.2))
	if air then air.Density += (((ph == "wait" or ph == "path") and 0.56 or ph == "win" and 0.36 or 0.47) - air.Density) * math.min(1, dt * 0.6) end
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
