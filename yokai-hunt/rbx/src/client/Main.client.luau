--!strict
-- 操作・カメラ・当たりの判定・演出
local Players, RS, UIS, Run, Http, Lighting = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("UserInputService"), game:GetService("RunService"), game:GetService("HttpService"), game:GetService("Lighting")
local Shared = RS:WaitForChild("Shared")
local me = Players.LocalPlayer
local Hud = require(script.Parent:WaitForChild("Hud"))
game:GetService("ScriptContext").Error:Connect(function(m) Hud.fault(string.sub(m, 1, 220)) end)
if not game:IsLoaded() then game.Loaded:Wait() end -- 共有の部品が全部届くまで待つ
local C, Rules, Forge, Buff = require(Shared.Config), require(Shared.Rules), require(Shared.Forge), require(Shared.Buff)
local Omen = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Omen")) :: any
local Zeni = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Zeni")) :: any
local M, S = C.M, C.slash
local Stage = require(Shared.Stage)
local Fx, Puppet = require(script.Parent:WaitForChild("Fx")), require(script.Parent:WaitForChild("Puppet"))
local Mobs = require(script.Parent:WaitForChild("Mobs"))
pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Health, false); game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end)
local net, State = RS:WaitForChild("Net", 120), RS:WaitForChild("State", 120)
local Act, Hit, Struck, FxR = net:WaitForChild("Act"), net:WaitForChild("Hit"), net:WaitForChild("Struck"), net:WaitForChild("Fx")
-- 模型は中身が少しずつ届くので、サーバーが数えた数だけ揃うまで待つ（途中で組み立てると骨が足りない）
local models = RS:WaitForChild("Models", 120)
local map = workspace:WaitForChild("Map", 60)
Stage.use(State:GetAttribute("Chapter") or 1)
local waited = 0
while waited < 40 do
	local n, all = #models:GetDescendants() + #map:GetDescendants(), models:GetAttribute("N") and map:GetAttribute("N") and models:GetAttribute("N") + map:GetAttribute("N")
	if all and n >= all then break end
	Hud.loading(0.15 + 0.35 * (all and n / all or 0), State:GetAttribute("Mode") == "village" and "ひのさとへ　むかっています" or Stage.going[Stage.n] .. "　向かっています")
	waited += task.wait(0.1)
end
-- 絵の読み込みは先に進めておくが、終わりまでは待たない（遅い回線で止まらないように）
local since, list = os.clock(), {}
for _, o in models:GetDescendants() do if o:IsA("MeshPart") or o:IsA("SurfaceAppearance") then table.insert(list, o) end end
local got = 0
for _, o in list do task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync({ o }) end); got += 1 end) end
task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync(Fx.preload()) end) end)
while got < #list and os.clock() - since < 12 do Hud.loading(0.5 + 0.45 * got / #list, "絵を　よみこんでいます"); task.wait(0.1) end
Hud.loading(0.97, "きりの中へ……")
require(script.Parent:WaitForChild("Type")).report = function(s: string) Act:FireServer("img", s) end
Hud.speak = function(n) Fx.voice(n) end
local Climb = require(script.Parent:WaitForChild("Climb"))
local W = Climb.new() -- 自分の、跳ぶ・登る
local Zoom = require(script.Parent:WaitForChild("Zoom"))
Hud.zoom = Zoom.add
local Movie, Book, After = require(script.Parent:WaitForChild("Movie")), require(script.Parent:WaitForChild("Book")), require(script.Parent:WaitForChild("After")) :: any
local Tome = require(script.Parent:WaitForChild("Tome")) :: any
local Chart = require(script.Parent:WaitForChild("Chart")) :: any
local Way = require(script.Parent:WaitForChild("Way")) :: any
local Gear, Name, Option, Talk = require(script.Parent:WaitForChild("Gear")), require(script.Parent:WaitForChild("Name")), require(script.Parent:WaitForChild("Option")) :: any, require(script.Parent:WaitForChild("Talk")) :: any
local Style = require(script.Parent:WaitForChild("Styles")) :: any -- 刀ごとの見せ方
local Cut = require(script.Parent:WaitForChild("Cut")) :: any
local Result = require(script.Parent:WaitForChild("Result")) :: any
local Tomo = require(script.Parent:WaitForChild("Otomo")) :: any -- お供
local Kaeri = require(script.Parent:WaitForChild("Kaeri")) :: any
local Sanju = require(script.Parent:WaitForChild("Sanju")) :: any
local Yugane, Jusanya = require(script.Parent:WaitForChild("Yugane")) :: any, require(script.Parent:WaitForChild("Jusanya")) :: any
local Meigen = require(script.Parent:WaitForChild("Meigen")) :: any
local Shinken = require(script.Parent:WaitForChild("Shinken")) :: any
local Kamigami = require(script.Parent:WaitForChild("Kamigami")) :: any
local Note, Spirit, Swing = require(script.Parent:WaitForChild("Note")) :: any, require(script.Parent:WaitForChild("Spirit")) :: any, require(script.Parent:WaitForChild("Swing")) :: any
Hud.lost = Way.ask
local Tasuke = require(script.Parent:WaitForChild("Tasuke")) :: any
if State:GetAttribute("Mode") == "village" then require(script.Parent:WaitForChild("Village"))(Hud, Fx, Puppet, Act, FxR, State) return end
Way.use(Stage.path, Stage.data and Stage.data.solid or {}, Stage.h)
local cam = workspace.CurrentCamera
local now = function() return workspace:GetServerTimeNow() end
local ground = function(r: BasePart): CFrame return r.CFrame * CFrame.new(0, -2.8, 0) end
local phase = function(): string return State:GetAttribute("Phase") end

local camPos, camLook = nil :: Vector3?, nil :: Vector3?
local yaw, pitch = math.pi, math.rad(-8)
---------------------------------------------------------------- 赤鬼
local BIG = C.boss.size -- 鬼の大きさ。金棒の位置も、体に合わせる
local BM = M * BIG
local oni = Puppet.new("oni", BIG)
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
	if Stage.n > 1 then return end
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
		if q[4] == "horn" then -- 頭が下がった時だけ、高い太刀が角へ届く
			p2 = p1 + Vector3.new(0, 0.85 * BM, 0)
			local down = p1.Y < 4.2 * M
			p1 = Vector3.new(p1.X, down and math.min(p1.Y, 2.1 * M) or p1.Y + 0.35 * BM, p1.Z)
			if down then local to = Vector3.new(bossCF.X - p1.X, 0, bossCF.Z - p1.Z); p1 -= to.Unit * math.min(0.5 * M, to.Magnitude) end
		end
		local d, at = Rules.segDist(a, b, p1, p2)
		d -= q[3] * BM
		if d < 0.12 * M and d < best then best, part, pos = d, q[4], at end
	end
	return part, pos
end

-- いま向き合う相手。道の途中は一番近い小さな敵、広場では赤鬼
local FAR = CFrame.new(0, -4000, 0)
local foe: any = nil
local foeCF, foeAt = FAR, Vector3.zero
local function fighting(): boolean return phase() == "fight" or phase() == "path" and foe ~= nil end
-- 膝をついて、最後の一太刀を待つ相手の場所
local function closing(): Vector3?
	if phase() == "purge" then return bossCF.Position end
	if Stage.n > 1 and phase() == "path" and State:GetAttribute("Step") == "purge" then
		for _, m in Mobs.list do if m.over and m.alive then return m.def.limbs and Mobs.lion.reach(m, m.cf.Position) or m.cf.Position end end
	end
	return nil
end
-- 向き合う相手の大きさに合わせて、画面を引く割合
local function grown(): number
	local k = foe and (foe.def.view or foe.def.size or 1) or phase() ~= "path" and BIG or 1
	return 1 + (k - 1) * 0.36
end
local function near(): number return foe and (foe.limbR or foe.def.body) + 0.95 or C.boss.body + 0.75 end

---------------------------------------------------------------- 狩人（自分と仲間）
type Actor = any
local actors: { [Player]: Actor } = {}
local BLADE0 = 0.207
local function edgeOf(): number return Forge.of(me).len - 0.06 end -- 刃の届き。長い刀ほど遠くへ
local function newActor(p: Player): Actor
	local a = { puppet = Puppet.new("hero", nil, p:GetAttribute("Skin")), skin = p:GetAttribute("Skin"), player = p, legW = 0, legT = 0, legYaw = 0, stamp = "", step = 0, trail = Fx.trail(1, Color3.fromRGB(255, 246, 232), Style.of(p).life), drawn = false, busy = false }
	a.puppet:play("idle")
	local g = Instance.new("Highlight")
	g.FillColor, g.FillTransparency, g.OutlineColor, g.OutlineTransparency, g.DepthMode, g.Enabled = Color3.fromRGB(255, 60, 30), 0.78, Color3.fromRGB(255, 170, 90), 0.1, Enum.HighlightDepthMode.Occluded, false
	g.Parent = a.puppet.model
	a.glow, a.dash = g, 0
	return a
end
local function dropActor(p: Player)
	local a = actors[p]
	if a then a.puppet:destroy(); a.trail.part:Destroy(); Name.drop(a); Spirit.drop(p); Kaeri.drop(p); Sanju.drop(p); Yugane.drop(p); Jusanya.drop(p); Meigen.drop(p); actors[p] = nil end
	Tomo.gone(p)
end
Players.PlayerRemoving:Connect(dropActor)

local st = { mode = "free", name = "", t = 0, buffer = nil :: string?, bufferT = 0, drawn = false, parryT = -9, dodgeT = -9, lastFight = 0, dir = Vector3.zero, hitDone = false, rx = 0, rz = 0, safe = 0, kick = Vector3.zero, heavyHeld = false, lunge = 0, tap = nil :: Vector3? }
local lock = true
local function root(): (BasePart?, Humanoid?)
	local c = me.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?, c and c:FindFirstChildOfClass("Humanoid")
end
local SPEED = { draw = 1.9, sheathe = 2.2, parry = 1.1, dodge = 1, charge = 2.2, ougi = 1, drink = 1.7, hurt = 1, down = 1 }
local FROM = { drink = 0.25, charge = 0.1 }
local CLIP = { charge = "heavy", drink = "lift_cloth", ougi = "slash1" }
-- 持っている刀の、構え・型・無双
local function clipOf(p: Player, n: string): string return n == "dodge" and Style.of(p).guard or CLIP[n] or n end
local function first(): string return C.first[Forge.of(me).blade] end
local function way(): any return C.musou.of[Forge.of(me).blade] end
local function art(): any return C.ougi.of[Forge.of(me).blade] end
local function musou(): boolean return now() < (me:GetAttribute("Musou") or 0) end
local function rate(n: string): number return S[n] and S[n].speed * Forge.of(me).speed * (musou() and way().speed or 1) or SPEED[n] or 1 end
-- いまの瞬間の速さ。斬り込んだ直後は、刃が肉に食い込んで進みにくい
local function pace(): number return rate(st.name) * (S[st.name] and Rules.pace(S[st.name], st.t) or 1) * (os.clock() < (st.drag or 0) and 0.3 or 1) end
local FIRE = Color3.fromRGB(255, 120, 64)
local function arcOf(p: Player, n: string): any return Swing.arcOf(Style.of(p), n) end
local FREE = { charge = 99, draw = 0.95, sheathe = 2.35, parry = 0.62, dodge = 0.42, ougi = 99, drink = 2.75, hurt = 0.55 }
local ouT, ouYaw, ouCam = 0, 0, Vector3.zAxis -- 奥義：始めてからの秒, 立ち位置とカメラの向き（相手から見た自分の方）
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
	a.puppet:play(clipOf(me, name), { fade = name == "parry" and 0.04 or name == "hurt" and 0.05 or 0.1, speed = rate(name), from = from or FROM[name] or 0, restart = true })
	if name ~= "down" then Act:FireServer(name, now()) end
	if s and s.step and musou() then Spirit.strike(me, s.step, s.last, name, rate(name)) end
	if st.learn then st.learn(s and s.last and "last" or name) end
	local r = root()
	if r then
		if s and name ~= "heavy" then Fx.sound("rustle", r, 0.5)
		elseif name == "charge" then Fx.sound("sheathe", r, 0.6); Fx.sound("rustle", r, 0.6); st.ct, st.clv, st.fx = 0, 0, Shinken.tame(Forge.of(me).blade)
		elseif name == "heavy" and not from then Fx.sound("sheathe", r, 0.4) elseif Shared.Assets and ({ draw = 1, dodge = 1, drink = 1, sheathe = 1 })[name] then Fx.sound(name, r, 0.5) end
	end
	if name == "ougi" and r then
		st.safe, st.swung, ouT, st.ou = os.clock() + art().free + 0.3, false, 0, nil
		local v = (r.Position - foeCF.Position) * Vector3.new(1, 0, 1) + Vector3.new(0.01, 0, 0)
		st.ouC = foeCF.Position
		ouYaw, ouCam = math.atan2(v.X, v.Z), Vector3.new(v.X, 0, v.Z).Unit
	elseif name == "dodge" and r then
		Fx.dust(r.Position - Vector3.new(0, 2.7, 0), 0.35)
		if actors[me] then Spirit.slip(actors[me].puppet.skin, r.Position - Vector3.new(0, 2.8, 0), -st.dir, actors[me].puppet) end
	end
	-- 狙いへ体を向け、踏み込みを伸ばす
	st.lunge = 0
	if s and W.ride then st.face = nil elseif s and r and (fighting() or phase() == "purge") then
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
	if st.mode == "down" or W:busy() then return false end
	if st.mode == "free" then return true end
	if st.name == "charge" then return name == "dodge" or name == "parry" end
	if name == "charge" then name = "heavy" end
	local s = S[st.name]
	if st.name == "ougi" then return st.t > FREE[st.name] end
	if name == "dodge" then return st.name ~= "hurt" and st.name ~= "dodge" and (not s or st.t < s.from * 0.8 or st.t > s.to) or st.t > (FREE[st.name] or 9) * 0.9 end
	if name == "parry" then return s ~= nil or st.name == "draw" or st.name == "sheathe" or (st.name == "dodge" or st.name == "parry") and st.t > 0.16 or st.name == "hurt" and st.t > 0.12 or st.t > (FREE[st.name] or 9) * 0.5 end -- 刀を振っている途中でも、すぐ受けに回れる
	if S[name] then return s ~= nil and st.t >= s.cancel or not s and st.t > (FREE[st.name] or 9) * 0.92 end
	return false
end
local aim: () -> () -- いま合図の出ている攻撃を、見切った事にする
local Dash = require(script.Parent:WaitForChild("Dash"))
local function try(name: string)
	if st.suude and name ~= "dodge" then return end -- 序章：刀を拾うまでは、素手
	local fin = closing()
	if fin and (name == "attack" or name == "heavy") then
		local r = root()
		if r and (r.Position - fin).Magnitude < (Stage.n > 1 and 7.5 or 5.5) * M and (Stage.n > 1 and os.clock() - (st.stepAt or 0) > 2 or Stage.n == 1 and now() - (State:GetAttribute("PhaseAt") or 0) > 1.6) and not st.purged then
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
		if not fighting() or st.mode == "down" or st.name == "ougi" or musou() or W:busy() then return end
		if W.ride then Hud.tip("背の上では、奥義は使えない"); task.delay(3, function() Hud.tip("") end) return end
		if foe and foe.up then Hud.tip(foe.kind == "tengu" and "宙にいる。先に、地へ落とす" or "壁の上だ。先に、地へ落とす"); task.delay(3, function() Hud.tip("") end) return end
		if (me:GetAttribute("Jinki") or 0) >= C.musou.need then
			local r = root()
			if r and (r.Position - foeCF.Position).Magnitude < C.ougi.reach * M then begin("ougi") else Hud.tip("もう少し近づいて、奥義") end
		else Hud.tip("斬る・見切る・避けると、奥義の気が溜まる") end
		return
	elseif name == "drink" then
		if st.mode == "free" and not W:busy() and (me:GetAttribute("Drinks") or 0) > 0 and (me:GetAttribute("HP") or 0) < (me:GetAttribute("Top") or 100) then begin("drink") end
		return
	elseif name == "dodge" and Dash.out then return -- 息が切れている
	elseif can(name) then
		if name == "parry" then st.parryT = os.clock(); aim()
		elseif name == "dodge" then
			Dash.spend()
			st.dodgeT = os.clock()
			local d = moveDir()
			if d.Magnitude < 0.1 and st.tap then d = st.tap end
			local r = root()
			st.dir = d.Magnitude > 0.1 and d.Unit or (r and -r.CFrame.LookVector or Vector3.zero) -- 倒していなければ後ろへ跳ぶ
		end
		begin(name)
		return
	end
	st.buffer, st.bufferT = name, os.clock()
end

---------------------------------------------------------------- 入力
local function hold(key: string, d: boolean)
	if d then st.hold, st.hk, st.rel = os.clock(), key, false else st.hold, st.rel = nil, true end
end
Hud.press.attack = function(d) hold("attack", d); if d then try("attack") end end -- 押し続けると溜め、離すと抜く
Hud.press.musou = function(d) if d then try("musou") end end
Hud.press.heavy = function(d) hold("heavy", d); if d then try(closing() and "heavy" or "charge") end end
Hud.press.parry = function(d) if d then try("parry") end end
Hud.press.dodge = function(d) -- 短く押せば避け、押し続ければ、避けずに駆け出す。立ち止まっている時と、刀を振っている途中は、触れた瞬間に避ける
	local long = Dash.down ~= nil and os.clock() - Dash.down > C.dash.hold
	Dash.press(d)
	if not d then
		if st.tap and not long then try("dodge") end
		st.tap = nil
		return
	end
	local r, h = root()
	local v = moveDir()
	st.tap = nil
	if r and h and W.ride and W.ride.on == "leg" then W:off(r, h)
	elseif st.mode == "free" and v.Magnitude > 0.1 then st.tap = v
	else try("dodge") end
end
local function perch(where: string) local q = W.ride; Act:FireServer("perch", where, q and q.mob and q.src.id or 0) end
Hud.press.jump = function(d)
	local r, h = root()
	if not r or not h then return end
	if not d then return end
	if st.mode ~= "free" and not W:top() or st.name == "ougi" or After.on or Hud.choosing() or closing() and not W.ride then return end
	local got = W:press(r, h, phase() == "path" and Mobs.list or nil)
	if got == "grab" then
		if st.drawn then st.drawn = false; Act:FireServer("sheathe", now()) end
		perch("leg")
	elseif got == "off" then perch("") end
end
Hud.press.drink = function(d) if d then try("drink") end end
Hud.press.lock = function(d) if d then lock = not lock end end
local KEYS: { [any]: string } = { [Enum.KeyCode.F] = "parry", [Enum.KeyCode.E] = "musou", [Enum.KeyCode.ButtonB] = "musou", [Enum.KeyCode.Space] = "dodge", [Enum.KeyCode.LeftControl] = "jump", [Enum.KeyCode.ButtonR1] = "jump", [Enum.KeyCode.R] = "drink", [Enum.KeyCode.ButtonX] = "attack", [Enum.KeyCode.ButtonY] = "heavy", [Enum.KeyCode.ButtonL1] = "parry", [Enum.KeyCode.ButtonA] = "dodge", [Enum.KeyCode.DPadUp] = "drink", [Enum.KeyCode.ButtonR3] = "lock", [Enum.KeyCode.T] = "lock" }
UIS.InputBegan:Connect(function(i, used)
	if i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonA then used = false end
	if After.on then if i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonA or i.KeyCode == Enum.KeyCode.Return then After.skip() end return end
	if Movie.on then if i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonA or i.KeyCode == Enum.KeyCode.Return then Movie.skip() end return end
	if i.KeyCode == Enum.KeyCode.B and not used and not Hud.gear then Tome.key() return end
	if i.KeyCode == Enum.KeyCode.P and not used then Option.key() return end
	if used or Hud.touch and i.UserInputType == Enum.UserInputType.Touch then return end
	if i.KeyCode == Enum.KeyCode.LeftShift or i.KeyCode == Enum.KeyCode.ButtonL3 then Dash.sprint = true end
	if Hud.note and not used and KEYS[i.KeyCode] == "look" then Note.shut() return end
	if Hud.choosing() then Hud.pick(i.KeyCode.Value - Enum.KeyCode.One.Value + 1) return end
	if Talk.key(i.KeyCode) then return end
	local k = KEYS[i.KeyCode]
	if i.UserInputType == Enum.UserInputType.MouseButton1 then k = "attack" elseif i.UserInputType == Enum.UserInputType.MouseButton2 then k = "heavy" elseif i.UserInputType == Enum.UserInputType.MouseButton3 then k = "lock" end
	if k and Hud.press[k] then Hud.press[k](true) end
end)
UIS.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.KeyCode == Enum.KeyCode.ButtonX then if not Hud.touch then Hud.press.attack(false) end
	elseif i.UserInputType == Enum.UserInputType.MouseButton2 or i.KeyCode == Enum.KeyCode.ButtonY then if not Hud.touch then Hud.press.heavy(false) end end
	if i.KeyCode == Enum.KeyCode.LeftShift or i.KeyCode == Enum.KeyCode.ButtonL3 then Dash.sprint = false end
	local k = KEYS[i.KeyCode]
	if k == "jump" or k == "dodge" then Hud.press[k](false) end
end)
local stick = Vector2.zero
UIS.InputChanged:Connect(function(i, used)
	if i.UserInputType == Enum.UserInputType.MouseMovement then if not Hud.choosing() then local k = Option.turn(); yaw -= i.Delta.X * 0.0042 * k; pitch -= i.Delta.Y * 0.0035 * k end
	elseif i.KeyCode == Enum.KeyCode.Thumbstick2 then stick = i.Position.Magnitude > 0.15 and Vector2.new(i.Position.X, i.Position.Y) or Vector2.zero end
end)
Hud.turn = function(dx: number, dy: number) local k = Option.turn(); yaw -= dx * 0.0072 * k; pitch -= dy * 0.005 * k end

-- 斬り込んだ時の手応え。段が高いほど、長く止まり、深く響く。返り値: 強さ
local function bite(r: BasePart, pos: Vector3, paper: boolean): (boolean, number)
	local a = actors[me]
	local big, stop = Swing.bite(r, Style.of(me), st.name, S[st.name], st.lv or 0, musou(), pos, paper, function() return (a.puppet:at("Weapon") * CFrame.new(0, 0.45 * M, 0)).Position end, Hud.flash)
	Hud.combo(big)
	a.puppet.freeze = stop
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
	if kind ~= "push" and kind ~= "block" and dmg <= 30 and Forge.of(me).steady then Fx.sound("hurt", r, 0.6); Hud.flash(nil, 0.7); Fx.hit(0.5) return end -- 恵み：のけぞらない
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
local PARRY = 0
do local function fit() PARRY = (Hud.touch and C.player.parryTouch or C.player.parry) + Forge.of(me).wide + (State:GetAttribute("Yuru") and 0.25 or 0); Dash.long = Forge.of(me).breath end; fit(); for _, k in { "Charm", "Buffs" } do me:GetAttributeChangedSignal(k):Connect(fit) end; task.spawn(function() while task.wait(0.5) do fit() end end) end -- 井戸の鈴を付けると、少し長い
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
local REACH = 5.0 * BIG -- 金棒の届く距離(m)。この内側だけ、見切りの合図を出す
local function judge(r: BasePart)
	if W:over() and st.mode == "free" and plan and plan.attack and (function() for _, h in C.attacks[plan.attack].hits do if (h.kind == "ring" or h.kind == "lines") and Rules.clipTime(plan, now()) > h.from then return true end end return false end)() then return end -- 地を這う波を跳び越えた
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
					local x1, y1, z1, x2, y2, z2 = Rules.blade(BLADES[plan.clip], math.max(h.from, e - k * 0.011), C.attacks[plan.clip])
					local d, p = Rules.segDist(cf * (Vector3.new(x1, y1, z1) * BM), cf * (Vector3.new(x2, y2, z2) * BM), r.Position - Vector3.new(0, 1.7, 0), r.Position + Vector3.new(0, 1.7, 0))
					if d < 0.28 * M + 0.2 * BM then hit, at = true, p break end
				end
			else
				local cx, cz = x, z
				if h.kind == "circle" then
					local _, _, _, x2, _, z2 = Rules.blade(BLADES.slam, 1.31, C.attacks.slam)
					local q = CFrame.new(plan.x, 0, plan.z) * CFrame.Angles(0, plan.yaw1, 0) * Vector3.new(x2 * BM, 0, z2 * BM)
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
					elseif g == "block" then Fx.sparks(at, 0.6); Fx.sound("block", at, 0.8); knocked(5, bossCF.Position, "block")
					elseif g == "hit" then knocked(h.dmg, bossCF.Position, h.kind) end
				end) end
			end
		end
	end
end

-- 小さな敵の攻撃
local function judgeMobs(r: BasePart)
	if st.mode == "down" or W.ride then return end
	for _, m in Mobs.list do
		local a = m.alive and m.plan and m.plan.attack and m.def.attacks[m.plan.attack]
		if not a or not m.top then continue end
		for hi, h in a.hits do
			if (h.kind == "ring" or h.kind == "lines") and W:over() then continue end -- 地を這う波は、跳び越えられる
			local key = m.plan.id .. ":" .. hi
			local cx, cz = Rules.center(h, m.plan, m.cf.X, m.cf.Z, m.face, M)
			if judged[key] or not Rules.areaHit(h, m.e, (r.Position.X - cx) / M, (r.Position.Z - cz) / M, m.face, h.kind == "beam" and Rules.beamLen(h, m.plan, M) or nil) then continue end
			judged[key] = true
			local id, src, at = m.plan.id, m.cf.Position, r.Position:Lerp(m.chest, 0.4)
			outcome(key, h, function(g)
				Struck:FireServer(id, hi, g)
				if g == "parry" then parried(at); bossFreeze = 0; m.freeze = 0.14; m.slip -= m.cf.LookVector * (m.def.big and 0.5 or 1.2)
				elseif g == "block" then Fx.sparks(at, 0.6); Fx.sound("block", at, 0.8); knocked(5, src, "block")
				elseif g == "hit" then knocked(h.dmg, src, h.kind) end
			end)
		end
	end
end
-- 次に来る攻撃を、押すべき頃合いで知らせる。返り値: 種類, 攻撃の名札, 残りの割合（1→0）。mark: 見切れる物すべてに印を付ける
local function mobCue(r: BasePart, mark: boolean?): (string?, number?)
	if W.ride then
		local m = W.ride.src
		local c = m.def and m.def.climb
		if c and W:top() and m.plan.clip == c.shake and m.e < c.throw then return "jump", math.clamp(1 - m.e / c.throw, 0, 1) end
		return nil
	end
	for _, m in Mobs.list do
		local a = m.alive and m.plan and m.plan.attack and m.def.attacks[m.plan.attack]
		if a then
			local d = Vector3.new(r.Position.X - m.cf.X, 0, r.Position.Z - m.cf.Z).Magnitude / M
			for hi, h in a.hits do
				if h.kind == "beam" then -- 薙いでくる光が、自分の向きへ届く時に合わせる
					local x, z = (r.Position.X - m.cf.X) / M, (r.Position.Z - m.cf.Z) / M
					local side = math.deg(Rules.wrap(Rules.yawTo(x, z) - m.face))
					local len = Rules.beamLen(h, m.plan, M)
					local at = h.t0 + (h.a0 - side) / (h.a0 - h.a1) * (h.t1 - h.t0) - h.r / math.max(4, d) / math.rad((h.a0 - h.a1) / (h.t1 - h.t0))
					local lead = (at - m.e) / m.plan.s
					if not mark and not judged[m.plan.id .. ":" .. hi] and math.abs(side) < h.a0 + 6 and d > Rules.beamLow(len) - 1 and d < len + 3 and lead < PARRY and lead > -0.25 then return "dodge", math.clamp(lead / PARRY, 0, 1) end
					continue
				end
				local cx, cz = Rules.center(h, m.plan, m.cf.X, m.cf.Z, m.face, M)
				local dc = h.kind == "spot" and math.sqrt((r.Position.X - cx) ^ 2 + (r.Position.Z - cz) ^ 2) / M or d
				local reach = h.kind == "lines" and h.len or h.kind == "spot" and h.r + 0.6 or (h.r or 1) + (h.at or 0) + 0.9
				if a.v and h.kind == "body" then reach = math.max(4.8 * (m.def.size or 1), (a.leap or 0) > 0 and 9 * (m.def.size or 1) or 0) end
				local far = (h.kind == "lines" or h.kind == "ring") and math.max(0, d - 1.4) / h.speed or 0
				local lead = (math.min(h.from + far, h.to) - m.e) / m.plan.s
				local key = m.plan.id .. ":" .. hi
				if not judged[key] and lead < PARRY and m.e < h.to and dc < reach then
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
			if def.v then lead = (math.max(h.from, h.from + (d - 1.6 * BIG) / def.v) - bossE) / plan.s end
			if lead < PARRY and bossE < h.to and (def.v or d < (h.kind == "club" and REACH or 7.5 * BIG)) then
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
			local _, _, _, x2, _, z2 = Rules.blade(BLADES.slam, 1.31, C.attacks.slam)
			local q = CFrame.new(plan.x, 0, plan.z) * CFrame.Angles(0, plan.yaw1, 0) * Vector3.new(x2 * BM, 0, z2 * BM)
			Fx.sound("slam", q, 1); Fx.dust(q, 2.4); Fx.rocks(q, 14, 1.5); Fx.ring(q, 5 * M, 0.35); Fx.hit(near(2.1))
			if plan.rage then
				Fx.sound("crack", q, 0.9)
				local h = C.attacks.slam.hits[3]
				for i = 1, h.n do local lx, lz = Rules.dir(Rules.lineYaw(plan.yaw1, i, h.n, h.spread)); Fx.fissure(pos, Vector3.new(lx, 0, lz), h.len * M, h.speed * M) end
			end
		end
	elseif clip == "stomp" then
		if once("g", e, 0.35) then Fx.sound("grunt", pos, 0.6, 0.95) end
		if once("i", e, 1.04) then Fx.sound("stomp", pos, 1); Fx.ring(pos, C.attacks.stomp.hits[1].r * M, 0.46); Fx.rocks(pos, 9, 1.2); Fx.dust(pos, 1.6); Fx.hit(near(1.7)) end
	elseif clip == "roar" then
		if once("r", e, 0.85) then Fx.sound("roar", pos, 1); Fx.dust(pos, 2.2) end
		if e > 0.9 and e < 1.95 then Fx.hit(near(0.7)) end
	elseif clip == "kneel" then
		if once("k", e, 0.75) then Fx.sound("stomp", pos, 0.9, 0.95); Fx.dust(pos, 1.9); Fx.hit(near(1.1)) end
	elseif clip == "release" then
		if once("k", e, 0.8) then Fx.sound("stomp", pos, 0.6, 1); Fx.dust(pos, 1) end
	end
end

---------------------------------------------------------------- 章ごとの道のり
if Stage.n > 1 then oni.model.Parent = nil end
local Quest: any = require(script.Parent:WaitForChild("Quest" .. Stage.n) :: ModuleScript)({ Act = Act, Hud = Hud, Fx = Fx, Puppet = Puppet, Note = Note, Mobs = Mobs, State = State, map = map, models = models, st = st, root = root, phase = phase, now = now, foe = function() return foe end, mine = function() return actors[me] end }) :: any
---------------------------------------------------------------- サーバーからの知らせ
local battle = Fx.sound("battle", nil, 0, 1, true)
local forest = Fx.sound("forest", nil, 0.35, 1, true)
local function Buzz(k: string, a: any, n: number, d: Vector3) -- 近い敵の体を、割る
	local G = require(script.Parent:WaitForChild("Glitch")) :: any
	local p, near_ = phase() == "fight" and oni or nil, 9 * M
	if phase() ~= "fight" then for _, m in Mobs.list do local v = (m.cf.Position - d) * Vector3.new(1, 0, 1); if m.alive and v.Magnitude < near_ then near_ = v.Magnitude; p = m.p end end end
	if p then G.body(p, k == "bug" and 0.22 + n * 0.02 or 0.9, k == "bug" and 1 or 2.2) end
	if k == "bugout" then G.crash(d, n, a == me) end
end
FxR.OnClientEvent:Connect(function(k, a, b, c, d, n)
	if k == "hurt" and a == me then
		if (me:GetAttribute("HP") or 1) <= 0 or b >= 999 then return end
		if c == "late" then knocked(b, foeCF.Position, "hit") end
	elseif k == "hurt" then
		local r = a.Character and a.Character:FindFirstChild("HumanoidRootPart")
		if r then Fx.sound("hurt", r, 0.6); local q = actors[a]; if q and c ~= "block" then q.puppet:play("hurt", { fade = 0.05, restart = true }) end end
	elseif k == "tomo" then Tomo.fx(a, b, d)
	elseif k == "result" then st.result = a
	elseif k == "got" then Hud.got(a)
	elseif k == "najimi" then (require(script.Parent:WaitForChild("Irai")) :: any).tame(a)
	elseif k == "irai" then (require(script.Parent:WaitForChild("Irai")) :: any).toast(a, b)
	elseif k == "buff" then -- 奥義の恵み：全員の足元から、使った刀の色の光が昇る
		local y = Style.of(a)
		for _, p in Players:GetPlayers() do
			local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: any
			if r and (p:GetAttribute("Buffs") or "") ~= "" then local g = r.Position - Vector3.new(0, 2.8, 0); Fx.hoop(g + Vector3.new(0, 0.2, 0), 1, 9, 0.55, 0.5, y.hot); Fx.motes(y.motes or "ember", g + Vector3.new(0, 2, 0), Vector3.yAxis, 2.2) end
		end
		Fx.sound("musou", nil, 0.45, 1.5)
	elseif k == "wind" or k == "crack" then -- 刀の技：遅れて走る風の刃、前へ裂ける地面
		local r = a.Character and a.Character:FindFirstChild("HumanoidRootPart")
		if not r then return end
		local p, f = r.Position, r.CFrame.LookVector
		if k == "wind" then Swing.wind(p, f, b or 3, a == me) else Swing.crack(p, f, a == me) end
	elseif k == "pile" then if Forge.of(a).blade == "namidaame" then if b >= 4 then Shinken.hit("namidaame", d, Vector3.yAxis, b >= 8) end else Swing.pile(d, b, Style.nureba) end
	elseif k == "shin" then local r = a.Character and a.Character:FindFirstChild("HumanoidRootPart"); if r then Shinken.big(Forge.of(a).blade, r.Position, r.CFrame.LookVector, b, a == me) end -- 伝説の刀：こもった力を、溜め斬りで放つ
	elseif k == "raku" then local r = a.Character and a.Character:FindFirstChild("HumanoidRootPart"); if r then local q = r.Position + r.CFrame.LookVector * 7 - Vector3.new(0, 2.6, 0); for i = -1, 1 do task.delay(0.02 + (i + 1) * 0.04, function() Shinken.bolt(q + r.CFrame.RightVector * i * 3.4, 18, i == 0) end) end end
	elseif k == "bug" or k == "bugout" then Buzz(k, a, b, d)
	elseif k == "weave" then Swing.thread(d, b, C.arts.weave[1])
	elseif k == "tsubaki" then Swing.plant(a.Name .. b, d, Forge.of(a).blade)
	elseif k == "scatter" then local l = {}; for _, i in b do table.insert(l, a.Name .. i) end; Swing.scatter(l, c, a == me, d, d and actors[a] and function() return actors[a] and actors[a].puppet:at("Chest").Position or d end, Forge.of(a).blade)
	elseif k == "reel" then Swing.reel(d, b, a == me)
	elseif k == "flare" then Swing.flare(d, a == me)
	elseif k == "nine" then local q = actors[a]; if q then local at = q.puppet:at("Chest").Position; Swing.nine(CFrame.new(at) * q.puppet.root.Rotation, at, d, a == me) end
	elseif k == "dawn" then local r = a.Character and a.Character:FindFirstChild("HumanoidRootPart"); if r then Swing.dawn(r.Position, r.CFrame.LookVector, b, a == me) end
	elseif k == "meguri" then local r = a.Character and a.Character:FindFirstChild("HumanoidRootPart"); if r then Kaeri.meguri(r.Position, r.CFrame.LookVector, b, a == me) end
	elseif k == "geko" then local r = a.Character and a.Character:FindFirstChild("HumanoidRootPart"); if r then Yugane.geko(r.Position, r.CFrame.LookVector, b, a == me) end
	elseif k == "hibiki" then local r = a.Character and a.Character:FindFirstChild("HumanoidRootPart"); if r then Meigen.hibiki(r.Position, r.CFrame.LookVector, b, a == me) end
	elseif k == "jusan" then local r = a.Character and a.Character:FindFirstChild("HumanoidRootPart"); if r then Jusanya.wa(r.Position, r.CFrame.LookVector, a == me) end
	elseif k == "sanju" then local r = a.Character and a.Character:FindFirstChild("HumanoidRootPart"); if r then Sanju.go(r.Position, r.CFrame.LookVector, b, d, a == me) end
	elseif k == "burst" then Swing.burst(d, a == me)
	elseif k == "gale" then local r = a.Character and a.Character:FindFirstChild("HumanoidRootPart"); if r then Swing.gale(r.Position, a == me) end
	elseif k == "shadow" then Swing.shadow(b, c, C.arts.shadow[2], a == me)
	elseif k == "cut" and b == "tomo" then Fx.ink(d, Vector3.zero, 0.8); Fx.impact(d, Vector3.xAxis, 0.6, Color3.fromRGB(236, 206, 120)); Fx.sound("cut", d, 0.45, 1.3) -- お供の爪
	elseif k == "cut" and b == "rain" then -- 遅れて降る、骨の一太刀
		Swing.rain(d)
	elseif k == "cut" and (b == "wind" or b == "crack") then
		Fx.ink(d, Vector3.zero, 1.2); Fx.impact(d, Vector3.xAxis, 1, b == "wind" and Color3.fromRGB(206, 232, 244) or FIRE); Fx.sound("cut", d, 0.8)
	elseif k == "cut" and b == "hand" then -- 背後の妖怪の一撃
		local q = actors[a]
		local big = Swing.hand(d, Style.of(a), q and function() return q.puppet:at("Chest").Position end)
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
	elseif k == "ougi" and a ~= me then
		local r = a.Character and a.Character:FindFirstChild("HumanoidRootPart")
		if r then
			local p = r.Position
			Swing.enter(p, Style.of(a), Forge.of(a).blade)
		end
	elseif k == "ougi" then return
	elseif k == "tell" then Hud.tip(a); task.delay(5, function() Hud.tip("") end)
	elseif k == "movie" then -- 初めて出会う妖怪
		Hud.menu(nil); Tome.shut(); Chart.shut(); Gear.open(nil)
		Hud.press.attack(false); Hud.press.heavy(false); Dash.clear(); st.tap = nil -- 押したままの指を離した事にする
		Movie.play(a, CFrame.new(Stage.at(b, c)), function()
			Act:FireServer("seen")
			camPos, camLook = nil, nil
			if not require(Shared.Yokai).list[a] then return end
			Hud.tip("妖怪図鑑に「" .. require(Shared.Yokai).list[a].name .. "」を記した"); task.delay(4, function() Hud.tip("") end)
		end)
	elseif k == "count" then Note.count(a)
	elseif k == "pull" then -- 糸に引かれて、たぐり寄せられる
		local r = root()
		if r and typeof(a) == "Vector3" then
			local to = (a - r.Position) * Vector3.new(1, 0, 1)
			local far = math.clamp(to.Magnitude - 2.6 * M, 0, 4.5 * M)
			if far > 0.5 then
				local t0 = os.clock()
				task.spawn(function() while os.clock() - t0 < 0.34 and r.Parent do r.AssemblyLinearVelocity = to.Unit * far / 0.34; task.wait() end end)
				for i = 0, 2 do Fx.streak(r.Position + Vector3.new(0, i * 0.5, 0), a + Vector3.new(0, 5 + i, 0), 0.16, Color3.fromRGB(228, 230, 224), 0.4) end
			end
		end
	elseif k == "saved" then Hud.flash(Color3.fromRGB(236, 230, 214), 0.7); Fx.sound("bell", nil, 0.6, 1.3); Hud.tip("懐の文が、破れた。……まだ、倒れない"); task.delay(4, function() Hud.tip("") end)
	elseif k == "named" and Quest.named then Quest.named() -- 三人分を、一人ずつ呼び戻す章
	elseif k == "named" then
		Note.close()
		Fx.sound("bell", nil, 0.9, 0.8); Hud.flash(Color3.fromRGB(240, 238, 228), 0.35)
		Fx.wail(0.85); st.cryAt = os.clock() + 120
		task.delay(0.5, function() if Stage.n == 6 then Hud.title("名の無いまま", "それでも、忘れないと、決めた", 4.5) else Hud.title(Stage.soul[Stage.n], "忘れられていた名を、取り戻した", 4.5) end end)
	elseif k == "mob" then Fx.dust(a, 0.9); Fx.papers(a, 5); Fx.sound("v_" .. b, a, 0.5)
	elseif k == "warp" then
		local r = root()
		Hud.veil(0, 0.25)
		Fx.sound(c == "wrong" and "drag" or c == "paper" and "leaf2" or "bell", nil, 0.5, c == "wrong" and 0.7 or 1.1)
		task.wait(0.35)
		if r then r.CFrame = CFrame.new(-a * M + math.random(-2, 2), Stage.n > 1 and Stage.h(b) * M + 3 or r.Position.Y, b * M) * CFrame.Angles(0, math.pi, 0); r.AssemblyLinearVelocity = Vector3.zero end
		yaw, camPos, camLook = math.pi, nil, nil
		task.wait(0.35)
		Hud.veil(1, 1.1)
		Quest.warp(c)
	elseif k == "break" then Fx.sound("break", bossCF.Position, 0.9); Hud.tip("体勢が崩れた。斬り込め")
	elseif k == "horn" then
		Fx.sound("break", a, 1, 0.8); Fx.sparks(a, 1.5); Fx.rocks(a, 3, 0.4); Fx.hit(1)
		Hud.tip("角を断った")
		for _, n2 in { "M_HornL" } do local h = oni.model:FindFirstChild(n2, true); if h then h.Transparency = 1; for _, o in h:GetChildren() do if o:IsA("SurfaceAppearance") then o:Destroy() end end end end
	elseif k == "crash" then Fx.sound("slam", a, 0.9, 1.15); Fx.dust(a, 1.6); Fx.rocks(a, 7, 0.8); Fx.hit(1.2); Hud.tip("切り株に激突した。いまだ")
	elseif k == "purgeCut" then Fx.sound("cut_heavy", bossCF.Position, 0.7)
	elseif k == "purged" then
		task.delay(2.4, Fx.papers, a, 90); Fx.sound("bell", nil, 0.9); Hud.flash(Color3.fromRGB(240, 238, 228), 0.25)
		if Stage.n > 1 then return end
		local o = oni
		Fx.burn(o.model, function() return { o:at("Hips").Position, o:at("Head").Position, o:at("Chest").Position, o:at("HandR").Position, o:at("FootL").Position } end, 2.4 * BIG, 4.5)
		st.gone = true
	elseif k == "kneel" and foe and foe.def.fell then
		Fx.sound("break", foeCF.Position, 1); Hud.flash(Color3.fromRGB(255, 226, 170), 0.6)
		Hud.title("崩れた", "顔が下りてくる。斬り込め", 1.1)
	elseif k == "kneel" then
		Fx.sound("break", foeCF.Position, 0.9); Fx.hit(0.8)
		Hud.tip("体勢が崩れた。斬り込め"); task.delay(2.6, function() Hud.tip("") end)
	else Quest.event(k, a, b, c, d) end
end)
local function restoreOni()
	if Stage.n > 1 then return end
	oni:destroy()
	oni = Puppet.new("oni", BIG)
	dragSnd = Fx.sound("drag", oni.model:FindFirstChildWhichIsA("BasePart"), 0, 1, true)
	if plan then oni:play(plan.clip, { speed = plan.s }) end
	st.gone = false
end
local HELP = Hud.touch and "奥へ進むと、戦いが始まる" or "左クリック 斬る（長押しで溜め斬り）　Space 避け　F 見切り　E 奥義　R 水\n奥へ進むと、戦いが始まる"
local LESSON = {
	{ "move", 1, Hud.touch and "左下で歩く。「避」を長く押すと駆ける" or "WASD で歩く。Space を長く押すと駆ける" },
	{ "last", 1, Hud.touch and "「斬」を続けて押し、最後まで振り切る" or "左クリックを続けて、最後まで振り切る" },
	{ "heavy", 1, Hud.touch and "「斬」を長押しで溜め、光ったら離す" or "左クリック長押しで溜め、光ったら離す" },
	{ "dodge", 2, Hud.touch and "歩きながら「避」を短く2回" or "歩きながら Space を短く押して避ける（2回）" },
	{ "parry", 1, "敵が金色に光ったら「見切」" .. (Hud.touch and "" or "（F）") .. "。まず一度、押してみる" },
}
if (C :: any).jo then LESSON = {} end -- 稽古は、序章で済ませている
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
	for _, m in Tomo.models() do table.insert(o, m) end
	return o
end
After.hide = Movie.hide
Tome.keep = function(id: string) Act:FireServer("read", id) end
Book.stage = function() local r = root(); local p = r and r.Position or Vector3.zero; return CFrame.new(p.X, 0, p.Z) end
Hud.speak = function(n) Fx.voice(n, string.sub(n, 1, 6) == "yasuke" and bossCF.Position + Vector3.new(0, 7 * BIG, 0) or nil) end
State:GetAttributeChangedSignal("Step"):Connect(function()
	local s = State:GetAttribute("Step") :: string
	st.stepAt = os.clock()
	if phase() ~= "path" then return end
	if s == "purge" then st.purged = false end
	Hud.guide(nil)
	st.stepped = s
	if Hud.choosing() then Hud.menu(nil) end -- 前の段の、選択の札を残さない（綴か、仲間が先に解いた時）
	Quest.step(s)
end)
local lastPhase = ""
local function onPhase()
	local p = phase()
	if p == lastPhase then return end
	local before = lastPhase
	lastPhase = p
	if p == "path" then
		judged = {}
		Result.first = Stage.n ~= Stage.raid and not table.find(string.split(me:GetAttribute("Cleared") or "", ","), Stage.key(Stage.n)) -- 終わりの短い場面は、初めての時だけ
		st.purged, st.skipLesson = false, false
		st.seen, st.note, st.hint = {}, false, false
		Note.reset()
		if before == "win" then restoreOni() end
		Result.close(); After.close()
		Hud.haul, st.result = {}, nil
		Hud.tip("")
		Hud.veil(0, 0); task.wait(0.4); Hud.veil(1, 2.4)
		yaw, camPos, camLook = math.pi, nil, nil
		Fx.wail(0.7); st.cryAt = os.clock() + 100
		local lv = State:GetAttribute("Level") or 1
		Hud.title(Stage.name[Stage.n][1], Stage.name[Stage.n][2] .. (lv > 1 and "　難しさ　" .. C.level[lv].name or ""), 4)
		if Quest.reset then Quest.reset() end
		Quest.open()
		local s = State:GetAttribute("Step")
		if s and s ~= "start" and (before == "" or before == "loading") and st.stepped ~= s then st.stepAt = os.clock(); st.stepped = s; Quest.step(s) end -- 途中から加わった
	elseif p == "wait" then
		judged = {}
		st.purged = false
		if before ~= "" and before ~= "loading" then restoreOni() end
		Result.close(); After.close()
		Hud.veil(0, 0); task.wait(0.4); Hud.veil(1, 1.6)
		Fx.wail(0.55, true)
		Hud.title("切り株の広場", "霧の奥から、鉄を引きずる音がする", 4.5)
		Hud.tip(HELP)
		task.delay(5, function() if phase() == "wait" then Hud.say({ "@yasuke1" }) end end)
	elseif p == "intro" then Hud.tip(""); Hud.say({ "@yasuke2" })
	elseif p == "fight" then Fx.hush(1.2); Hud.title("赤鬼", "", 2.2); task.delay(3, function() if phase() == "fight" then Hud.tip("「見切」が金色に光っている間に押すと、受け流せる") end end); task.delay(10, function() if phase() == "fight" then Hud.tip("") end end)
	elseif p == "purge" then
		st.purged = false
		task.delay(1.2, function() if phase() == "purge" then Hud.say({ "@yasuke4" }) end end)
		Hud.tip("膝をついた赤鬼に近づき、最後の一太刀で祓う（斬る）")
	elseif p == "win" then
		Hud.tip("")
		if Stage.n == 1 then Hud.say({ "@nanashi1" }) end
		task.delay(3, function()
			if phase() ~= "win" then return end
			if Stage.n == 1 then Hud.say({ "@yasuke5", "@nanashi2" }); task.wait(10.4) else Quest.win() end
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
	if Stage.n > 1 then return end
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
task.spawn(function() while true do Hud.buffs(Buff.live(me)); task.wait(0.1) end end)
task.spawn(function() -- 仲間の体力
	while true do
		local l = {}
		for _, p in Players:GetPlayers() do
			if p ~= me and #l < (Stage.n == Stage.raid and 8 or C.village.party) - 1 then table.insert(l, { id = p.UserId, name = p.DisplayName, hp = p:GetAttribute("HP") or 100, top = p:GetAttribute("Top") or 100, down = p:GetAttribute("Down") == true }) end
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
	if a.player == me then if r.Anchored then sp = 0 elseif W.ride then sp = W.ride.v or 0; v = r.CFrame.LookVector * sp end end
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
			a.legT = (a.legT + dt * p:pace(a.legN, sp) * (back and -1 or 1)) % Puppet.load(p.who, a.legN).len
		end
	else
		a.legW = 0
		if sp > 3.7 then p:play("run", { fade = 0.2, speed = p:pace("run", sp) }) elseif sp > 1.9 then p:play("brisk", { fade = 0.22, speed = p:pace("brisk", sp) }) elseif sp > 0.2 then p:play("walk", { fade = 0.22, speed = p:pace("walk", sp) }) else p:play("idle", { fade = 0.28 }) end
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
-- 奥義：立ち回りは Swing。ここでは、いまの相手と立てる所を渡す
local function ougi(a: Actor, r: BasePart, dt: number)
	local q = st.ou
	if not q then
		q = { y = Style.of(me), w = art(), p = a.puppet, key = me, yaw = ouYaw, t = 0, i = 0, blade = Forge.of(me).blade }
		st.ou = q
		function q.keep(p: Vector3, c: Vector3): Vector3
			if phase() == "path" or Stage.n > 1 then local x, z = Stage.keep(-p.X / M, p.Z / M, 0.6, State:GetAttribute("Step")); return Vector3.new(-x * M, p.Y + Stage.y(z * M) - Stage.y(p.Z), z * M) end
			return Vector3.new(p.X, 0, p.Z).Magnitude > (C.radius - 0.8) * M and c - (p - c) or p
		end
		function q.hurt()
			Hud.combo()
			if phase() == "path" then for _, m in Mobs.list do if (m.cf.Position - st.ouC).Magnitude < 6.5 * M then m.freeze = 0.05 end end else bossFreeze = 0.05; slip += r.CFrame.LookVector * 0.3 end
		end
		function q.final(f: Vector3)
			Hud.flash(Color3.new(1, 1, 1), 0.15); Hud.title(q.w.name, "", 1.2); Hud.combo(true)
			bossFreeze = 0.26
			if phase() ~= "path" then slip += f * 2.4 end
		end
	end
	q.c, q.mid = Vector3.new(st.ouC.X, r.Position.Y, st.ouC.Z), Vector3.new(st.ouC.X, (foe and not foe.def.big and 1.1 or 2 * grown()) * M + Stage.y(st.ouC.Z), st.ouC.Z)
	Swing.ougi(q, r, dt)
	ouT = q.t
end
-- 背に乗っている間：場所を決め、気づかれたら振り落とされる
local function ride(r: BasePart, h: Humanoid, dt: number, at: Vector3?)
	local got = W:step(r, h, dt, at)
	if got == "top" then perch("back") elseif got == "lost" or got == "off" or got == "stand" then perch("") end
	local q = W.ride
	local say = ""
	if q and q.mob then
		local m, c = q.src, q.src.def.climb
		local shake = m.plan.clip == c.shake
		if q.on == "leg" then say = Hud.touch and "「跳」で勢いよく登る　「避」で飛び降りる" or "Ctrl 勢いよく登る　Space 飛び降りる"
		elseif q.on == "top" then
			local head = W:head()
			if head ~= q.head then q.head = head; perch(head and "head" or "back") end
			q.cling = shake and st.mode == "free" and h.MoveDirection.Magnitude < 0.1
			q.still = shake and m.e > c.throw * 0.55
			if q.cling and st.drawn then st.drawn = false; Act:FireServer("sheathe", now()) end
			if shake and not q.warned then q.warned = true; Fx.sound("roar_" .. m.kind, m.spot, 0.8, 1.15); Fx.hit(0.8); Hud.flash(nil, 0.8) elseif not shake then q.warned = nil end
			say = shake and "気づかれた！　振り落とされる前に「跳」で降りろ" or head and "頭の上だ。いまのうちに斬れ" or "背を伝って、頭へ進め"
			if shake and m.e >= c.throw then
				local id, src = m.plan.id, m.cf.Position
				W:throw(r, h, (m.p:at("Head") :: CFrame).RightVector * (math.random() < 0.5 and 1 or -1) + m.cf.LookVector * 0.5)
				perch("")
				judged[id .. ":1"] = true
				Struck:FireServer(id, 1, "hit")
				knocked(m.def.attacks[m.plan.attack].hits[1].dmg, src, "throw")
				Fx.hit(1.2)
			end
		end
	elseif not W.air and phase() == "path" and st.mode == "free" then
		st.gripT = (st.gripT or 0) - dt
		if st.gripT <= 0 then st.gripT = 0.15; st.grip = (W:near(r.Position, Mobs.list)) ~= nil end
	end
	if q or W.air then st.grip = false end
	Hud.grip(st.grip == true)
	if st.grip and foe and foe.def.climb and (st.taught or 0) < 3 then say = Hud.touch and "「跳」で、脚をよじ登れる" or "Ctrl で、脚をよじ登れる" end
	if say ~= (st.say or "") then
		if q and st.say and string.find(st.say, "よじ登れる") then st.taught = (st.taught or 0) + 1 end
		st.say = say
		Hud.tip(say)
	end
end
local function control(r: BasePart, h: Humanoid, dt: number)
	local a = actors[me]
	local dir = st.go or h.MoveDirection
	local dist = W.ride and 3 or (r.Position - foeCF.Position).Magnitude / M
	local face: number? = nil
	local z0 = r.Position.Z
	h.AutoRotate = false
	if st.mode ~= "free" then Dash.step(dt, false) end
	Hud.breath(Dash.v, Dash.out)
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
				Swing.level(r, hilt, lv)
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
			Swing.release(r, y, st.name, s, st.name == "heavy" and (st.lv or 0) or 0, musou())
		end
		if s and W:top() then -- 背の上：足元へ刃を入れる
			local m = W.ride.src
			if not st.hitDone and st.t >= (s.from + s.to) / 2 and m.alive and not m.over then
				st.hitDone = true
				local pos = r.Position + r.CFrame.LookVector * 0.5 * M - Vector3.new(0, 2.3, 0)
				Hit:FireServer(st.name, "body", pos, m.id)
				local _, stop = bite(r, pos, false)
				m.freeze = stop * 0.5
				Fx.motes(W:head() and "ember" or "ash", pos, r.CFrame.LookVector, W:head() and 1.6 or 0.9)
			end
		elseif s and st.t >= s.from and st.t <= s.to and phase() == "path" then -- 一振りで、触れた相手をみな斬る
			local w = Swing.hilt(a.puppet)
			for k = 0, 3 do
				local q = a.prevW and a.prevW:Lerp(w, k / 3) or w
				for _, t in Mobs.touch(q * Vector3.new(0, BLADE0 * M, 0), q * Vector3.new(0, (edgeOf() + long) * M, 0)) do
					local m, pos = t[1], t[2]
					if st.cut[m] then continue end
					st.cut[m] = true
					if t[3] == "face" and not Mobs.lion.felled(m) then -- いま刃の通らない所
						Fx.sparks(pos, 0.9); Fx.sound("block", pos, 0.7, 0.8); a.puppet.freeze = 0.05
						if os.clock() - (st.vain or -9) > 5 then st.vain = os.clock(); Hud.tip("まだ刃が通らない。脚を斬って、体勢を崩せ"); task.delay(3, function() Hud.tip("") end) end
						continue
					end
					Hit:FireServer(st.name, t[3] == "dan" and "dan" or "body", pos, m.id)
					local big, stop = bite(r, pos, m.kind == "katashiro")
					m.freeze = m.def.giant and stop * 0.5 or stop + 0.015
					if t[3] then Fx.motes(t[3] == "face" and "ember" or "ash", pos, r.CFrame.LookVector, big and 1.6 or 0.9) else m.slip += r.CFrame.LookVector * (m.def.big and (big and 0.7 or 0.35) or big and 2.4 or 1.1) end
				end
			end
		end
		if s and not st.hitDone and st.t >= s.from and st.t <= s.to and (phase() == "fight") then
			local w = Swing.hilt(a.puppet)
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
		if st.name == "ougi" and st.t >= free and musou() then -- 奥義のあと、そのまま無双へ
			Cut.play("無双", way().name, y.hot, 0.45, y.brush)
			Swing.enter(r.Position, y, Forge.of(me).blade, Hud.flash)
		end
		if st.t >= free then st.mode, st.name, st.swung = "free", "", false; st.lastFight = os.clock(); if st.face then st.face = nil end end
	elseif st.mode == "free" then
		-- 走る時・離れた時は刀を納める
		local run = Dash.step(dt, dir.Magnitude > 0.1 and not W:busy() and not W.ride)
		local want = run or dist > 9 or phase() == "wait" or phase() == "win" or (phase() == "path" and not foe and os.clock() - st.lastFight > 6)
		if st.drawn and want and os.clock() - st.lastFight > (run and 0.1 or 2.2) then begin("sheathe"); return end
		h.WalkSpeed = (run and C.player.run or (st.drawn or dir.Magnitude > 0.1 and fighting()) and C.player.drawn or C.player.brisk) * M * Forge.of(me).foot
		if st.drawn and lock and fighting() and not W.ride then face = Rules.yawTo(foeCF.X - r.Position.X, foeCF.Z - r.Position.Z) elseif dir.Magnitude > 0.1 then face = Rules.yawTo(dir.X, dir.Z) end
	else
		h.WalkSpeed = 0
	end
	if st.mode == "free" and foe and foe.def.fell and not foe.over and Mobs.lion.felled(foe) and dist > 4 then h.WalkSpeed = C.player.run * 1.45 * M * Forge.of(me).foot end -- 倒れた顔へ、一気に駆け寄る
	if now() < (me:GetAttribute("Bind") or 0) then h.WalkSpeed *= 0.12 end -- 泥に足を取られている
	if st.sticky then h.WalkSpeed *= st.sticky end -- 粘る糸の上
	if After.on then h.WalkSpeed = 0 end
	-- 押し続けたら溜めに入る。振り始めた直後なら、振らずにそのまま構えへ移る
	if st.hold and st.hk == "attack" and not closing() and st.name ~= "charge" and st.mode ~= "down" then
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
	if W.ride then return end
	if phase() == "path" or Stage.n > 1 then -- 二章からは、祓った後も同じ道の上（一章の広場の境で測ると、遠くへ引き戻されてしまう）。道の外へ出ない・敵の体に埋まらない・霧の壁を越えない
		for _, m in Mobs.list do
			if m.def.limbs then
				if m.alive and m.top and st.name ~= "dodge" then local v = Mobs.lion.push(m, r.Position); r.CFrame += v.Magnitude > 0.01 and v.Unit * math.min(v.Magnitude, dt * 60) or Vector3.zero end
				continue
			end
			local v = Vector3.new(r.Position.X - m.cf.X, 0, r.Position.Z - m.cf.Z)
			local b = (m.def.body + 0.3) * M
			if m.alive and st.name ~= "dodge" and v.Magnitude < b and v.Magnitude > 0.01 then r.CFrame += v.Unit * math.min(b - v.Magnitude, dt * 24) end
		end
		local x, y = -r.Position.X / M, r.Position.Z / M
		local nx, ny = Stage.keep(x, y, 0.35, State:GetAttribute("Step"))
		if nx ~= x or ny ~= y then r.CFrame += Vector3.new(x - nx, 0, ny - y) * M end
		if Stage.n > 1 then r.CFrame += Vector3.new(0, math.max(0, Stage.y(r.Position.Z) - Stage.y(z0)), 0) end -- 坂へ踏み込んでも、地面に埋まらない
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
	local shot = Quest.shot and Quest.shot(dt)
	if shot then cam.CameraType, cam.CFrame, cam.FieldOfView, camPos, camLook = Enum.CameraType.Scriptable, shot, 58, nil, nil; Hud.mark(nil) return end
	yaw -= stick.X * dt * 2.6 * Option.turn()
	pitch += stick.Y * dt * 1.8
	pitch = math.clamp(pitch, math.rad(-55), math.rad(38))
	local ph = phase()
	local aim = lock and (ph == "fight" or ph == "purge" or ph == "intro") and not st.gone or lock and ph == "path" and foe ~= nil
	local chest = foeAt
	if W.ride then aim = false; if W.ride.turned then yaw += W.ride.turned end end
	local huge = aim and foe and foe.def.giant and not Zoom.first
	if W.ride and W.ride.on ~= "top" and W.ride.n and os.clock() - (st.hand or -9) > 1 then yaw += Rules.wrap(Rules.yawTo(-W.ride.n.X, -W.ride.n.Z) - yaw) * math.min(1, dt * 4) end -- 登る間は、面の方を見る
	if math.abs(Rules.wrap(yaw - (st.yaw0 or yaw))) > 0.002 then st.hand = os.clock() end -- 自分で見回した
	if huge then -- 見上げる相手：狩人を大きく映し、体の下では勝手に回さない。倒れたら、顔へ向ける
		local on = Mobs.lion.felled(foe)
		local p = on and foeCF.Position or foeCF.Position:Lerp(foe.cf.Position, 0.5)
		local v = Vector3.new(p.X - r.Position.X, 0, p.Z - r.Position.Z)
		local d = v.Magnitude / M
		if d > 0.5 and os.clock() - (st.hand or -9) > 1.4 then
			yaw += math.clamp(Rules.wrap(Rules.yawTo(v.X, v.Z) - yaw) * math.min(1, dt * 3), -2.6 * dt, 2.6 * dt) * (on and 1 or math.clamp((d - 3.5) / 5, 0, 1))
			pitch += (math.rad(-7) - pitch) * math.min(1, dt * 1.5)
		end
	elseif aim then
		local v = chest - r.Position
		local want = Rules.yawTo(v.X, v.Z)
		yaw += Rules.wrap(want - yaw) * math.min(1, dt * (foe and not foe.def.big and 3 or foe and foe.up and 2.4 or 5))
		pitch += (math.rad(-7 + 5 * (grown() - 1) / 0.5) - pitch) * math.min(1, dt * 3)
	end
	local rot = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
	local show = st.mode == "act" and st.name == "ougi"
	st.yaw0 = yaw
	local head = r.Position + Vector3.new(0, 2.1, 0)
	local back = aim and (foe and foe.def.boss and 17.5 or foe and foe.def.mid and 15 or 13.5) * grown() or W.ride and W.ride.mob and 17 or 11 -- 大物は、全身が入るまで引く
	if huge then back = 23 end
	st.far = (st.far or 1) + ((musou() and C.ougi.of[Forge.of(me).blade].wide and 1.3 or 1) - (st.far or 1)) * math.min(1, dt * 3); back *= st.far -- 大狐が横に立つ間は、引いて見せる
	local z = Zoom.step(dt, show or ph == "intro" or ph == "win" or st.mode == "down")
	local side = math.min(1, z)
	local want = head + rot * Vector3.new((aim and 2.6 or 1.9) * side, 1.2 * side, back * z)
	if huge then want += Vector3.new(0, 3.4, 0) end
	if show then -- 奥義の間は、鬼を中心にゆっくり回り込む
		local turn_, lift_ = Swing.turn(art(), ouT, 0.55, 0.3)
		head = st.ouC + Vector3.new(0, lift_ * M * grown() + (foe and not foe.def.big and 1.4 or 2.2 * grown()) * M, 0)
		want = head + CFrame.Angles(0, turn_, 0) * ouCam * (ouT < art().at[#art().at] - 0.5 and 15 or 18) * (art().wide or 1) * grown() + Vector3.new(0, 1.5 - lift_ * M * grown() * 1.1, 0)
	end
	local godLook: Vector3? = nil
	if show then want, godLook = Kamigami.view(want, head - Vector3.new(0, 1.5, 0), Stage.y(want.Z) + 1.2) end -- 刀の神を見上げる
	rayP.FilterDescendantsInstances = { workspace:FindFirstChild("Map") :: Instance }
	local ray = workspace:Raycast(head, want - head, rayP)
	if ray and ray.Instance.Name ~= "Block" and ray.Instance.Name ~= "Stump" then want = head + (ray.Position - head) * 0.92 end
	if huge and not show then -- 脚や顔が間に入ったら、その手前まで寄る
		local k = Mobs.lion.clear(foe, head, want)
		st.clear = (st.clear or 1) + (k - (st.clear or 1)) * math.min(1, dt * (k < (st.clear or 1) and 12 or 2.5))
		want = head + (want - head) * st.clear
	end
	local low = Stage.y(want.Z) + 0.8
	if want.Y < low then want = Vector3.new(want.X, low, want.Z) end
	if ray and Zoom.first then want = head end
	camPos = camPos and not Zoom.first and (camPos :: Vector3):Lerp(want, 1 - math.exp(-dt * 14)) or want
	local look = aim and (Zoom.first and chest or head:Lerp(chest, 0.45) + rot.RightVector * 1.0) or want + rot.LookVector * 20
	if huge then look = head + rot * Vector3.new(1.5, 0, -14) + Vector3.new(0, 5.6, 0) end
	if show then look = godLook or head - Vector3.new(0, 1.5, 0) end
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
	Zoom.see(dt, workspace:FindFirstChild("Map"), camPos :: Vector3, r.Position + Vector3.new(0, 1, 0), aim and chest or nil)
	local tall = aim and (foe == nil or foe.def.boss or foe.def.mid or foe.def.big)
	Zoom.lamp(dt, camPos :: Vector3, tall and chest + Vector3.new(0, 1.2 * (foe and foe.def.size or C.size.oni), 0) or nil, foe and foe.def.size or C.size.oni)
	Fx.zoom *= math.exp(-dt * 9)
	local wind = st.name == "charge" and math.min(1, st.ct / C.charge.at[3]) or 0
	fov += ((huge and 74 or musou() and 72 or aim and 64 or 66) - 13 * wind - fov) * math.min(1, dt * 5)
	if wind >= 1 then Fx.shake = math.max(Fx.shake, 0.22) end
	cam.FieldOfView = fov - Fx.zoom -- 当てた瞬間に、画面がぐっと寄る
	if UIS.MouseEnabled and not Hud.touch then local on = Hud.choosing(); UIS.MouseBehavior, UIS.MouseIconEnabled = on and Enum.MouseBehavior.Default or Enum.MouseBehavior.LockCenter, on end
	local v, on = cam:WorldToViewportPoint(st.mark or chest)
	Hud.mark(aim and on and (ph == "fight" or ph == "path") and Vector2.new(v.X, v.Y) or nil)
end

---------------------------------------------------------------- 道端の物を調べる
local explore: (BasePart) -> (), cull: (BasePart, number) -> ()
local LOOK: { any } = Quest.LOOK
local spotted: any = nil
Hud.press.look = function(d) if d then if Hud.note then Note.shut() elseif Hud.reading() then Hud.paper(nil) elseif spotted and not Hud.choosing() then spotted[4]() end end end
Hud.notePick = Note.pick
KEYS[Enum.KeyCode.Q] = "look"
KEYS[Enum.KeyCode.H] = "home"
Hud.press.home = function(d)
	if d and Stage.n == Stage.jo then -- 序章：戦っている間でも、飛ばせる
		if phase() ~= "path" or Hud.choosing() or me:GetAttribute("Going") then return end
		Hud.menu("灯ノ里へ", "序章を飛ばす。もらえる物は、同じ。書き物から、いつでも遊べる", { { "このまま進む", function() end }, { "飛ばして、灯ノ里へ", function() Act:FireServer("look", "skip") end } })
		return
	end
	if not d or fighting() and Stage.n ~= Stage.tou or phase() == "intro" or phase() == "win" or Hud.choosing() then return end
	Hud.menu("里へ帰る", Stage.n == Stage.tou and "越えた階は、残る" or "ここまでの道のりは、はじめからになる", { { "このまま進む", function() end }, { "灯ノ里へ帰る", function() Act:FireServer("home") end } })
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
	Hud.look(best and not Hud.choosing() and best[3] or nil, best and (best[6] or string.find(best[3], "読む") and "読む") or nil)
end
-- 遠くの竹や石は、霧で見えないので外しておく（スマホを軽くする）
local rows: { [number]: { Instance } }, shown: { [number]: boolean }, cullT, cullF = {}, {}, 0, nil :: any
for _, p in map:GetChildren() do
	if p:IsA("MeshPart") and p.Name ~= "Ground" and p.Name ~= "PathG" and p.Name ~= "PathW" and p.Name ~= "Notch" and math.max(p.Size.X, p.Size.Z) < 13 * M then
		local k = math.floor(p.Position.Z / M / 10)
		rows[k] = rows[k] or {}
		shown[k] = true
		table.insert(rows[k], p)
	end
end
function cull(r: BasePart, dt: number)
	local film = After.on and After.at -- 章の終わりの場面は、自分から遠い所も映す。映す所の景色を、一度に出す
	cullT -= dt
	if cullT > 0 and not (film and (not cullF or (film - cullF).Magnitude > 4 * M)) then return end
	cullT, cullF = 0.25, film
	local z, n = (film or r.Position).Z / M / 10, film and -1e3 or 0
	for k, list in rows do
		local want = math.abs(k + 0.5 - z) < (Stage.n == Stage.raid and 13 or 5.4)
		if want ~= shown[k] and n < 3 then
			n += 1
			shown[k] = want
			for _, p in list do p.Parent = want and map or nil end
		end
	end
end

local readOn = false
local tone, air = Lighting:WaitForChild("Color") :: ColorCorrectionEffect, Lighting:WaitForChild("Atmosphere", 60) :: Atmosphere
local function floorAt(p: Vector3): number return Stage.n > 1 and Stage.y(p.Z) or 0 end
Run:BindToRenderStep("Magagari", Enum.RenderPriority.Camera.Value + 1, function(dt)
	dt = math.min(dt, 0.1)
	if plan then
		local x, z, y, e = Rules.pose(plan, now(), ROOTS[plan.clip], M)
		slip *= math.exp(-dt * 9)
		slipYaw *= math.exp(-dt * 9)
		bossCF = CFrame.new(x + slip.X, 0, z + slip.Z) * CFrame.Angles(0, y + slipYaw, 0)
		bossE = e
		if not oni.clip.loop then oni.time = math.max(0, e - dt * oni.speed) end
		if bossFreeze > 0 then bossFreeze -= dt; oni.time = lastE; oni:update(0, bossCF * CFrame.Angles(-Rules.lean(C.attacks[plan.clip], Rules.clipTime(plan, now())), 0, 0) * CFrame.new(math.noise(os.clock() * 60) * 0.25, 0, 0)) else oni:update(dt, bossCF * CFrame.Angles(-Rules.lean(C.attacks[plan.clip], Rules.clipTime(plan, now())), 0, 0)); lastE = oni.time end
		oniCues(e, x, z, y)
		-- 金棒の跡と、引きずる音
		local w = oni:at("Weapon")
		local L = CLUB
		local tip, base = w * Vector3.new(0, L * BM, 0), w * Vector3.new(0, 0.9 * BM, 0)
		local prev = oni.prevTip or tip
		local speed = (tip - prev).Magnitude / M / math.max(dt, 0.004)
		oni.prevTip = tip
		setTrail(clubTrail, base, tip, speed > 11 and not st.gone)
		local low = tip.Y < 0.42 * M
		local dragging = low and speed > 0.25 and speed < 14 and not st.gone
		local side = w.UpVector:Cross(Vector3.yAxis)
		side = side.Magnitude > 0.05 and side.Unit or Vector3.xAxis
		setTrail(groove, Vector3.new(tip.X, 0.12, tip.Z) - side * 0.75, Vector3.new(tip.X, 0.12, tip.Z) + side * 0.75, dragging)
		local far = phase() == "wait" and 0.35 or 0
		dragSnd.Volume += ((dragging and math.clamp(speed * 0.35, 0.25, 0.9) or far) - dragSnd.Volume) * math.min(1, dt * 8)
		if plan.clip == "walk" or plan.clip == "charge" then
			oni.step = (oni.step or 0) + dt * (plan.v or 0)
			if oni.step > (plan.clip == "charge" and 1.9 or 1.15) * BIG then oni.step = 0; Fx.sound("oni_step", bossCF.Position, plan.clip == "charge" and 1 or 0.6); Fx.hit(plan.clip == "charge" and 0.55 or 0.28); if plan.clip == "charge" then Fx.dust(bossCF.Position, 0.8) end end
		end
	end
	Mobs.update(State, now(), dt)
	local r, h = root()
	if phase() == "path" then
		foe = r and Mobs.pick(r.Position, foe) or nil
		if foe then
			foeCF, foeAt, st.lastFoe = foe.cf, foe.chest, os.clock()
			st.mark = nil
			if foe.def.limbs and r then -- 見上げる相手：狙いは、いちばん近い脚か、下りてきた顔
				local p, w = Mobs.lion.reach(foe, r.Position)
				local on = Mobs.lion.felled(foe)
				foe.limbR = w
				foeCF = CFrame.new(p)
				st.mark = p + Vector3.new(0, (on and 2.2 or 1.4) * M, 0)
				local want = st.mark:Lerp(foe.top, on and 0.35 or (r.Position - p).Magnitude > 12 * M and 0.7 or 0.42)
				st.aimAt = st.aimAt and (st.aimAt :: Vector3):Lerp(want, 1 - math.exp(-dt * 5)) or want
				foeAt = st.aimAt
			end
		else foeCF, st.aimAt = FAR, nil end
	else foe, foeCF, foeAt = nil, bossCF, oni:at("Chest").Position end
	local tags = {}
	for _, p in Players:GetPlayers() do
		local c = p.Character
		local q = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not q then if actors[p] then dropActor(p) end continue end
		local a = actors[p]
		if a and a.skin ~= p:GetAttribute("Skin") and not a.busy and (p ~= me or st.mode == "free") then dropActor(p); a = nil end -- 着せ替えた
		if not a then a = newActor(p); actors[p] = a end
		Name.follow(a, p, q, true)
			if a.tag and p ~= me then table.insert(tags, q.Position + Vector3.new(0, 4, 0)) end
		local legs
		if p == me and h then
			if h.Health > 0 then
				local at = st.mode == "act" and q.Position or nil
				if Quest.drive then Quest.drive(q, h, dt, { foe = foe, at = foeCF, near = near, cue = mobCue, try = try, press = Hud.press.attack, st = st, me = me }) end -- 塔の自動対戦
				control(q, h, dt)
				ride(q, h, dt, at)
				settle(); judge(q); judgeMobs(q)
			end
			local held = false
			if st.mode == "free" or W.air then legs, held = W:pose(a.puppet, st.drawn or st.mode ~= "free") end
			if not held then legs = locomote(a, q, dt, st.drawn, st.mode == "free") end
			a.puppet:wield(p:GetAttribute("Blade") or "mumei"); a.puppet:deck(Omen.now(p, a.skin), p.UserId)
			a.tilt = nil
			if st.mode == "act" and st.name == "dodge" then legs = dash(a, q, st.dir, st.t) end
		else
			local s = p:GetAttribute("Clip") :: string?
			if s and s ~= a.stamp then
				a.stamp = s
				local n, t = string.match(s, "([^|]+)|(.+)")
				if n then
					if n == "dodge" then a.dash = os.clock(); if (q.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < 120 then Spirit.slip(a.puppet.skin, q.Position - Vector3.new(0, 2.8, 0), -q.AssemblyLinearVelocity, a.puppet) end end
					local sp = S[n] and S[n].speed or SPEED[n] or 1
					if S[n] and S[n].step then Spirit.strike(p, S[n].step, S[n].last, n, sp * C.musou.of[Forge.of(p).blade].speed) end
					local head = n == "heavy" and a.last == "charge" and C.charge.start or FROM[n] or 0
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
				Swing.stroke(q, c, 1, 1, a.hot and y.hot or y.color, y.life + 0.05, y)
				Fx.motes(y.motes, q.Position + q.CFrame.LookVector * 4, q.CFrame.LookVector, 0.6)
				Fx.sound(y.swing[1], q, y.swing[2] * 0.6, y.swing[3])
			end
			local calm, held = os.clock() > (a.free or 0) and not p:GetAttribute("Down"), false
			if calm then legs, held = Climb.other(a, a.puppet, q, p:GetAttribute("Perch"), p:GetAttribute("Drawn") == true, dt) end
			if not held then legs = locomote(a, q, dt, p:GetAttribute("Drawn") == true, calm) end
			a.puppet:wield(p:GetAttribute("Blade") or "mumei"); a.puppet:deck(Omen.now(p, a.skin), p.UserId)
			a.tilt = nil
			local went = a.prevP and (q.Position - a.prevP) * Vector3.new(1, 0, 1) or Vector3.zero
			if os.clock() - a.dash < 0.4 and went.Magnitude > 0.02 then legs = dash(a, q, went.Unit, os.clock() - a.dash) end
			a.prevP = q.Position
		end
		local g = ground(q)
		if (p == me and st.name == "charge" or p ~= me and a.last == "charge") and a.puppet.name == "heavy" and a.puppet.time > 0.6 then a.puppet.time, a.puppet.speed = 0.66 + 0.07 * math.sin(os.clock() * 2.4), 0 end -- 静かに息を整える
		if a.puppet.kami then a.puppet.kami.heat = p:GetAttribute("Heat") or 0 end; if a.puppet.shin then a.puppet.shin.heat = p:GetAttribute("Heat") or 0 end
		a.at, a.legs = g, legs -- 二章の鏡が、少し前の自分を映す
		a.puppet:update(dt, a.tilt and CFrame.new(g.Position) * a.tilt * g.Rotation or g, legs)
		if p:GetAttribute("Tomo") then Tomo.follow(p, g, (q.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude / M, dt, floorAt, foe ~= nil or phase() == "fight") end
		local hot = now() < math.max(p:GetAttribute("Musou") or 0, p:GetAttribute("Ougi") or 0)
		local y = Style.of(p)
		Spirit.update(p, hot, p:GetAttribute("Blade") or "mumei", y, g, dt, p == me, a.puppet:at("HandR").Position)
		Swing.lit(p, g, a.puppet:at("Chest").Position, p:GetAttribute("Blade") == "kyubi" and p:GetAttribute("Fires") or 0, dt)
		Kaeri.follow(p, p:GetAttribute("Blade") == "kaeribi" and p:GetAttribute("Heat") or 0, a.puppet:at("Chest").Position, dt)
		Sanju.follow(p, p:GetAttribute("Blade") == "kumoi" and p:GetAttribute("Heat") or 0, a.puppet:at("Chest").Position, dt)
		Yugane.follow(p, p:GetAttribute("Blade") == "yugane" and p:GetAttribute("Heat") or 0, a.puppet:at("Chest").Position, dt)
		Jusanya.follow(p, p:GetAttribute("Blade") == "jusanya" and p:GetAttribute("Heat") or 0, a.puppet, dt)
		if p:GetAttribute("Blade") == "meigen" then Meigen.follow(p, p:GetAttribute("Heat") or 0, a.puppet, dt) else Meigen.drop(p) end
		local suji = p:GetAttribute("Suji") or ""
		if hot ~= (a.hot or false) or a.look ~= y or a.suji ~= suji then
			a.hot, a.look, a.suji = hot, y, suji
			local dye = Zeni.dye(suji) -- 銭丸の店で選んだ、太刀筋の色
			a.glow.Enabled, a.glow.FillColor, a.glow.OutlineColor = hot, y.deep, y.hot
			a.trail.trail.Color, a.trail.trail.Lifetime = dye and ColorSequence.new(dye.c, dye.hot) or ColorSequence.new(hot and y.hot or y.color, hot and y.deep or y.color), y.life * (hot and 1.6 or 1)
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
					Fx.sound(Fx.floor(g.Position), q, fast > 2.4 and 0.5 or 0.28, n == "FootL" and 1 or 0.95)
					if fast > 2.4 and n == "FootL" then Fx.sound("rustle", q, 0.22) end
				end
			end
		end
		local w = Swing.hilt(a.puppet)
		local t0, t1 = w * Vector3.new(0, BLADE0 * M, 0), w * Vector3.new(0, (Forge.of(p).len - 0.06) * M, 0)
		local sp = a.prevW and (t1 - a.prevW * Vector3.new(0, (Forge.of(p).len - 0.06) * M, 0)).Magnitude / M / math.max(dt, 0.004) or 0
		setTrail(a.trail, t0, t1, sp > 8 and S[a.puppet.name] ~= nil and a.puppet.blade ~= "pc")
		a.prevW = w
	end
	if r then
		camera(r, dt)
		-- 読んでいる・選んでいる間だと知らせる（閉じるまで、敵は現れない）
		local busy = Hud.reading() or Hud.choosing() or Hud.talking() or After.on
		if busy ~= readOn then readOn = busy; Act:FireServer("read", busy) end
		if phase() == "path" then local k, u = mobCue(r); if k == "parry" and Stage.n == Stage.jo and State:GetAttribute("Step") == "yoke" then k = "dodge" end; Hud.cue(k, u) else Hud.cue(nextCue(r)) end
		local left = (me:GetAttribute("Musou") or 0) - now()
		local ki = (me:GetAttribute("Jinki") or 0) / C.musou.need
		Hud.gauge(left > 0 and left / way().sec or ki, left > 0 and "on" or ki >= 1 and "ready" or "fill")
		if phase() == "path" then
			walked += h and h.MoveDirection.Magnitude * dt or 0
			if walked > 0.8 then learn("move") end
			local l, step = LESSON[lesson], State:GetAttribute("Step")
			if Stage.n > 1 then if foe then if Quest.foe then Quest.foe(foe) else Hud.guide(nil) end else Quest.head(step) end
			elseif step == "start" and l then Hud.guide("稽古 " .. lesson .. " / " .. #LESSON .. "（飛ばして進んでもよい）", l[3] :: string)
			elseif step == "start" then Hud.guide((C :: any).jo and "霧竹の森" or "稽古おわり", "鳥居をくぐり、奥へ進む")
			else Quest.head(step) end
			local big = nil
			for _, m in Mobs.list do if m.def.big and m.alive and not m.def.still then big = m end end
			if big then Hud.boss(true, big.hp, big.o:GetAttribute("Max"), big.o:GetAttribute("Post") or 0, 1, big.def.name, big.def.boss); st.bigBar = true elseif st.bigBar then st.bigBar = false; Hud.boss(false, 1, 1, 0, 1) end
			if Quest.frame then Quest.frame() end
			explore(r)
			Quest.tick(r, dt)
			Hud.tidy(tags)
			local mx, my = -r.Position.X / M, r.Position.Z / M
			local calm = not foe and not big and not Movie.on and not Hud.hush and st.mode ~= "down" and not me:GetAttribute("Going")
			local tasu = Tasuke.step(mx, my, step or "", calm) -- 助け舟が出ている間は、矢印もそこへ
			Way.track(dt, Stage, r, Hud.flags, step or "", calm and not busy, tasu or Quest.goal and Quest.goal(-r.Position.X / M, r.Position.Z / M) or nil)
		else Way.step(dt, 0, 0, nil, "", false); Tasuke.hide(); Hud.guide(nil); Hud.look(nil); if Quest.frame then Quest.frame() end end
		Hud.peace(not (fighting() or phase() == "purge"))
		Tome.tab(not fighting() and (phase() == "path" or phase() == "wait") and st.mode ~= "down", 50)
		Option.tab(not fighting() and (phase() == "path" or phase() == "wait") and st.mode ~= "down", 90) -- 身支度は里だけ。狩りの間は、出さない
		Talk.step(not Hud.choosing() and not Hud.reading() and phase() ~= "win" and phase() ~= "intro" and phase() ~= "purge" and not Hud.hush)
		do local on = not fighting() and phase() ~= "win" and phase() ~= "intro" and phase() ~= "purge"; if Stage.n == Stage.jo then Hud.exit(phase() == "path" and not After.on and not me:GetAttribute("Going")) elseif Stage.n == Stage.raid or Stage.n == Stage.tou then Hud.exit(on or Stage.n == Stage.tou) else Chart.tab(on) end end -- 里へ帰るは、地図の中。一本道の討伐だけは、札のまま
		cull(r, dt)
	end
	-- 曲と色：戦いの間だけ太鼓、怒ると赤みが差し、瀕死で色が抜ける
	local ph, rage = phase(), State:GetAttribute("Rage")
	battle.Volume += (((ph == "fight" or ph == "path" and os.clock() - (st.lastFoe or -9) < 1.5) and 0.42 or 0) - battle.Volume) * math.min(1, dt * 1.2)
	if r then Cut.edge(musou() and st.name ~= "ougi", Style.of(me).hot, ((me:GetAttribute("Musou") or 0) - now()) / way().sec, dt) end
	-- 探索の間、ごくまれに、霧の奥から声がする
	if r and ph == "path" and os.clock() > (st.cryAt or 1e9) then
		if os.clock() - (st.lastFoe or -99) < 20 or Hud.reading() or Hud.choosing() or Hud.note or State:GetAttribute("Step") == "boss" then st.cryAt = os.clock() + 15
		else local a = math.random() * 6.28; Fx.wail(0.5, true, r.Position + Vector3.new(math.cos(a), 0.1, math.sin(a)) * 70); st.cryAt = os.clock() + math.random(150, 240) end
	end
	battle.PlaybackSpeed = musou() and 1.16 or rage and 1.08 or 1
	forest.Volume += ((ph == "fight" and 0.12 or 0.4) - forest.Volume) * math.min(1, dt)
	local hp = me:GetAttribute("HP") or 100
	tone.Saturation += ((musou() and -0.5 or hp < 30 and -0.6 or Quest.sat or -0.22) - tone.Saturation) * math.min(1, dt * (musou() and 5 or 2))
	tone.Contrast += ((musou() and 0.2 or 0.05) - tone.Contrast) * math.min(1, dt * 4)
	tone.TintColor = tone.TintColor:Lerp(musou() and Color3.new(1, 1, 1):Lerp(Style.of(me).hot, 0.16) or rage and ph == "fight" and Color3.new(1, 0.93, 0.89) or (Quest.tint or Color3.new(0.93, 1, 0.98)), math.min(1, dt * 1.2))
	if air then air.Density += (((ph == "wait" or ph == "path") and (Stage.n > 1 and Quest.air or 0.56) or ph == "win" and (Stage.n == Stage.raid and Quest.air or 0.36) or 0.47) - air.Density) * math.min(1, dt * 0.6) end
end)
UIS.WindowFocusReleased:Connect(function() Dash.clear(); stick = Vector2.zero end)
onPhase()
if phase() ~= "wait" then Hud.veil(1, 1.6) end -- 戦いの途中から来た人にも、必ず幕を上げる
-- 参加の処理より先に届くことがあるので、動けるようになるまで知らせる
while true do
	local r = root()
	if r and not r.Anchored then break end
	Act:FireServer("ready")
	task.wait(0.5)
end
