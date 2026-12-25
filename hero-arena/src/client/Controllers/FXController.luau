--!strict
-- 音と 演出（わざの 光、当たった時の 火花、KO の 光の柱、とびどうぐ）
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent:WaitForChild("FxTheme"))
local task = Theme.task -- 進化アバターの 色を ひきつぐ task
local os, TweenInfo = Theme.os, Theme.TweenInfo -- スローに あわせる
local EvoFX = require(script.Parent:WaitForChild("EvoFX"))
local KoFX = require(script.Parent:WaitForChild("KoFX"))
local DebrisService = game:GetService("Debris")
local Debris = {}
function Debris:AddItem(x: Instance, t: number)
	DebrisService:AddItem(x, t * Theme.scale())
end
local player = game:GetService("Players").LocalPlayer

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local CosmeticConfig = require(Shared:WaitForChild("Config"):WaitForChild("CosmeticConfig"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Snd = require(Shared:WaitForChild("Snd"))
local ClothFX = require(script.Parent:WaitForChild("ClothFX"))
local MoveFX = require(script.Parent:WaitForChild("MoveFX"))
local RichFX = require(script.Parent:WaitForChild("RichFX"))
local LowFX: any = require(script.Parent:WaitForChild("LowFX"))
local UltShow = require(script.Parent:WaitForChild("UltShow"))
local DuckFX: any = require(script.Parent:WaitForChild("DuckFX"))
local Heroine: any = require(script.Parent:WaitForChild("HeroineFX"))
local RiceFX: any = require(script.Parent:WaitForChild("RiceFX"))
-- 着ぐるみの 限定アバター：わざの 見た目と 音を まるごと いれかえる
local SUIT: { [string]: any } = { duck = DuckFX, onigiri = RiceFX }
local Pose = require(script.Parent:WaitForChild("Pose"))
local RaidFX = require(script.Parent:WaitForChild("RaidFX"))
local Style = require(script.Parent:WaitForChild("Style"))

local Art = require(Shared:WaitForChild("Art"))

local FX = {}
FX.__index = FX

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

function FX.new()
	local self = setmetatable({}, FX)
	self.sounds = {} :: { [string]: Sound }
	for name, s in Snd.Sfx do
		local o = Instance.new("Sound")
		o.Name = name
		o.SoundId = s.id
		o.Volume = s.vol
		o.PlaybackSpeed = s.speed or 1
		o.Parent = SoundService
		self.sounds[name] = o
	end
	self.bgm = Instance.new("Sound")
	self.bgm.Name = "Bgm"
	self.bgm.Looped = true
	self.bgm.Parent = SoundService
	self.bgmName = ""
	self.folder = Instance.new("Folder")
	self.folder.Name = "FX"
	self.folder.Parent = workspace
	MoveFX.setFolder(self.folder)
	self.projs = {} :: { [number]: { part: BasePart, vel: Vector3, ends: number } }
	self.shake = 0
	self.dives = setmetatable({}, { __mode = "k" }) :: any -- 急降下の 変身（あたらしく 出したら 前のを けす）
	-- ギャラクシーの まわる わく星（見た目だけ、じぶんの 画面で うごかす）
	self.orbits = {} :: { [Weld]: { ph: number, h: number } }
	-- ウィンドの つばさ（つけねを 中心に はばたく。はやく のぼる ほど 大きく）
	self.wings = {} :: { [Weld]: any }
	local function track(d: Instance)
		ClothFX.track(d)
		if d:IsA("Weld") and d.Name == "WingWeld" then
			local p = d.Parent
			local h = p and p:GetAttribute("Hinge")
			if typeof(h) == "Vector3" then
				local char = p:FindFirstAncestorOfClass("Model")
				char = char and char.Name == "Mutation" and char.Parent or char
				self.wings[d] = { c0 = d.C0, h = h, s = h.X < 0 and -1 or 1, char = char }
				d.AncestryChanged:Connect(function()
					if not d:IsDescendantOf(workspace) then
						self.wings[d] = nil
					end
				end)
			end
		end
		if d:IsA("Weld") and d.Name == "OrbitWeld" then
			local pl = d.Parent
			self.orbits[d] = { ph = pl and pl:GetAttribute("Phase") or 0, h = pl and pl:GetAttribute("H") or 0 }
			d.AncestryChanged:Connect(function()
				if not d:IsDescendantOf(workspace) then
					self.orbits[d] = nil
				end
			end)
		end
	end
	for _, d in workspace:GetDescendants() do
		track(d)
	end
	workspace.DescendantAdded:Connect(track)
	RunService.Heartbeat:Connect(function(dt)
		self:_stepProjs(dt)
		local t = os.clock() * 1.6
		for w, o in self.orbits do
			local a = t + o.ph
			w.C0 = CFrame.new(math.cos(a) * 2.2, o.h + math.sin(a * 0.7) * 0.25, math.sin(a) * 2.2)
		end
	end)
	RunService.Heartbeat:Connect(function(dt)
		self:_stepWings(dt)
		local cam = workspace.CurrentCamera
		ClothFX.step(dt, cam and cam.CFrame.Position)
	end)
	return self
end

-- つばさの うごき。待機 … ゆっくり、いどう … うしろへ たたんで 小きざみ、のぼる … 大きく はばたく、おちる … ひろげて すべる
function FX:_stepWings(dt: number)
	local st = self.wingState or setmetatable({}, { __mode = "k" })
	self.wingState = st
	local done = {}
	for w, o in self.wings do
		local char = o.char
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then
			continue
		end
		local q = st[char]
		if not q then
			q = { ph = 0, amp = 10, rate = 3, sweep = 10, lift = 0 }
			st[char] = q
		end
		if not done[char] then
			done[char] = true
			local v = root.AssemblyLinearVelocity
			local amp, rate, sweep, lift = 9, 3.2, 12, 0
			if v.Y > 14 then
				amp, rate, sweep, lift = 36, 20, 14, 6
			elseif v.Y < -14 then
				amp, rate, sweep, lift = 5, 9, 8, 16
			elseif math.abs(v.X) > 3 then
				amp, rate, sweep, lift = 13, 9, 34, -4
			end
			local a = math.min(1, dt * 9)
			q.amp += (amp - q.amp) * a
			q.rate += (rate - q.rate) * a
			q.sweep += (sweep - q.sweep) * a
			q.lift += (lift - q.lift) * a
			q.ph += q.rate * dt
		end
		-- うちおろしは 速く、もどしは ゆっくり
		local beat = math.sin(q.ph + math.sin(q.ph) * 0.35)
		local up = math.rad(q.lift + beat * q.amp) * o.s
		local back = math.rad(q.sweep + math.cos(q.ph) * q.amp * 0.3) * -o.s
		w.C0 = CFrame.new(o.h) * CFrame.Angles(0, back, 0) * CFrame.Angles(0, 0, up) * CFrame.new(-o.h) * o.c0
	end
end

function FX:play(name: string, speedMul: number?, vol: number?)
	local s = self.sounds[name]
	if not s then
		return
	end
	local c = s:Clone()
	c.PlaybackSpeed = s.PlaybackSpeed * (speedMul or 1)
	c.Volume = s.Volume * (vol or 1)
	c.Parent = SoundService
	c:Play()
	Debris:AddItem(c, 5)
end

function FX:setMusic(on: boolean)
	self.musicOn = on
	self.bgm.Volume = on and (self.bgmVol or 0.25) or 0
end

-- クラブタイム：ロビーの 曲だけ 入れかえる
function FX:party(on: boolean)
	if self.partyOn == on then
		return
	end
	self.partyOn = on
	if self.bgmName == "lobby" then
		self.bgmName = nil
		self:playBgm("lobby")
	end
end

function FX:playBgm(name: string)
	if self.bgmName == name then
		return
	end
	self.bgmName = name
	if name == "lobby" and self.partyOn then
		name = "club"
	end
	local b = Snd.Bgm[name]
	if name == "battle" and math.random() < 0.5 then
		b = Snd.Bgm.battle2
	end
	if not b then
		self.bgm:Stop()
		return
	end
	self.bgm:Stop()
	self.bgm.SoundId = b.id
	self.bgmVol = b.vol
	self.bgm.Volume = self.musicOn == false and 0 or b.vol
	self.bgm.Looped = name ~= "results"
	self.bgm.TimePosition = 0
	self.bgm:Play()
end

local function part(size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Size = size
	p.CFrame = cf
	p.Color = Theme.col(color)
	if shape then
		p.Shape = shape
	end
	return p
end

local function burst(at: Vector3, color: Color3, n: number, speed: number, size: number)
	local p = part(Vector3.new(0.2, 0.2, 0.2), CFrame.new(at), color)
	p.Transparency = 1
	p.Parent = workspace
	local em = Instance.new("ParticleEmitter")
	em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	em.Color = ColorSequence.new(Theme.col(color), Color3.new(1, 1, 1))
	em.LightEmission = 1
	em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	em.Speed = NumberRange.new(speed * 0.5, speed)
	em.Lifetime = NumberRange.new(0.2, 0.45)
	em.SpreadAngle = Vector2.new(180, 180)
	em.Rate = 0
	em.Drag = 4
	em.Parent = p
	em.TimeScale = 1 / math.max(1, Theme.scale())
	em:Emit(n)
	Debris:AddItem(p, 1)
end

-- わざの 見た目（タイプごと）
function FX:swing(rootPos: Vector3, job: string, key: string, facing: number, model: Model?, lvl: number?)
	local mv = JobConfig.live(JobConfig.move(job, key), model)
	local jc = JobConfig.get(job)
	if not mv or not jc then
		return
	end
	-- 強・奥義は スロー：もとの 時間の 演出を まるごと mv.T 倍 ゆっくり ながす（当たりは サーバーも おなじ 倍率）
	local T = mv.T or 1
	mv = mv.Raw or mv
	-- 巨大ミュータント：わざの エフェクトも 大きく
	local gk = model and tonumber(model:GetAttribute("HA_Giant"))
	if gk and mv.Hit then
		mv = table.clone(mv)
		mv.Hit = { X = mv.Hit.X * gk, Y = mv.Hit.Y * gk, R = mv.Hit.R * gk }
	end
	-- 着ぐるみ（ひよこさん・おにぎり）：つよさ・時間は もとの まま、見た目と 音だけ べつの わざに
	local duck = SUIT[Theme.now() or ""]
	if duck then
		local mu = model and model:FindFirstChild("Mutation")
		duck.full = mu ~= nil and mu:GetAttribute("Full") == true -- 変身中は 羽・ごはん粒の 色が かわる
		mv = table.clone(mv)
		mv.Fx = duck.name(mv.Fx)
	end
	local delayT = mv.Startup
	local fxName = MoveFX.base(mv.Fx)
	local isUlt = key == "ult"
	local elem = jc.Elem
	-- 音
	if duck then
		self:duckSounds(duck, duck.SND[mv.Fx], delayT, model)
		if isUlt then
			self:play("charge", 1.35, 0.7)
		end
	elseif elem and not isUlt then
		local snd = ({ goo = "punchSwing", zap = "zap", vine = "claw", ice = "claw", rock = "punchSwing", wind = "swing", cosmic = "magnet", shadow = "claw", clock = "claw", oni = "swing", melody = "punchSwing", papillon = "swing", mirror = "glass" })[elem] or "swing"
		task.delay(delayT * 0.6, function()
			self:play(snd, 0.9 + math.random() * 0.2, snd == "glass" and 0.35 or 0.8)
			if mv.Heavy and (elem == "rock" or elem == "oni") then
				self:play("boom", 1.2, 0.5)
			end
		end)
	elseif isUlt then
		self:play("charge", 1, 1)
		task.delay(delayT * 0.9, function()
			local u = ({ magnet = "zap", beast = "claw", zap = "zap", vine = "claw", ice = "claw", wind = "swing", goo = "punchSwing", rock = "boom", cosmic = "zap", shadow = "claw", clock = "claw", oni = "boom", melody = "boom", papillon = "swing", mirror = "glass" })[elem or job] or "fire"
			self:play(u, 0.8, 1.2)
			self:play("bigBoom", 1, 0.9)
		end)
	elseif fxName == "fireball" or fxName == "burst" or fxName == "pillar" or fxName == "magic" or fxName == "magic2" or fxName == "flameKick" or fxName == "flameUpper" or fxName == "bigBurst" then
		task.delay(delayT * 0.6, function()
			self:play("fire", 1, 0.8)
		end)
	elseif fxName == "pull" or fxName == "repel" or fxName == "punch" or fxName == "punchUp" or fxName == "punch2" or fxName == "kick" or fxName == "smash" or fxName == "bigRepel" then
		task.delay(delayT * 0.6, function()
			local light = fxName == "punch" or fxName == "punch2" or fxName == "kick"
			self:play(light and "punchSwing" or "magnet")
			if fxName == "repel" or fxName == "pull" or fxName == "smash" or fxName == "bigRepel" then
				self:play("zap", 1.1, 0.6)
			end
		end)
	elseif fxName == "slash" or fxName == "slashUp" or fxName == "dash" or fxName == "slash2" or fxName == "kickSpin" or fxName == "spinClaw" or fxName == "slam" then
		task.delay(delayT * 0.6, function()
			self:play("claw", 0.95 + math.random() * 0.15, 0.8)
		end)
	else
		task.delay(delayT * 0.6, function()
			self:play("swing")
		end)
	end
	-- 急降下（空中 下＋必殺）：タイプごとの ものに 変身して おちる
	if mv.Dive and model then
		local old = self.dives[model]
		if old then
			old()
		end
		local spec = MoveFX.DIVE[mv.Fx]
		if spec then
			local sn = spec.snd
			task.delay(delayT, function()
				self:play(sn[1], sn[2], 0.9)
			end)
			self.dives[model] = MoveFX.dive(mv.Fx, model, facing, mv.Startup, mv.Active, function(_at)
				self:play(sn[3], sn[4], 0.9)
				self:play("bigBoom", 1.25, mv.Fx == "diveRock" and 0.9 or 0.5)
				if player and model == player.Character then
					self.shake = math.max(self.shake, mv.Fx == "diveRock" and 0.6 or 0.35)
				end
			end)
		end
	end
	-- 作りこんだ わざ：ふりかぶりから 光の おびや 土けむり
	local rich = MoveFX.RICH[mv.Fx]
	if rich and rich.pre then
		local r0 = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
		rich.pre(model, (r0 and r0.Position or rootPos) + Theme.back(), facing, mv)
	end
	-- はやく 動いた 手足だけに 細い 光の すじ（前に 見える ただ ひとつの もの。どこで 打ったか わかる）
	if model and not mv.Dive and not isUlt and not duck then
		for limb, tip in { RightHand = MoveFX._h.HAND, LeftHand = MoveFX._h.HAND, RightFoot = MoveFX._h.FOOT, LeftFoot = MoveFX._h.FOOT } do
			local p = model:FindFirstChild(limb)
			if p and not p:FindFirstChild("HA_TrailA") then
				MoveFX._h.limbTrail(model, limb, 0.14, tip, jc.Color, mv.Startup + mv.Active + 0.06, 0.09, mv.Startup * 0.75, jc.Color)
			end
		end
	end
	local evo = Theme.now() ~= nil and not duck
	if evo then
		EvoFX.swing(model, job, key, mv, facing, rootPos)
	end
	if isUlt then
		if evo then
			EvoFX.pre(model, job, rootPos, facing, delayT)
		end
		if mv.Fx == "beastUlt" then
			MoveFX.roar(model, facing, delayT)
		elseif MoveFX.ULTS[mv.Fx] then
			MoveFX.ULTS[mv.Fx].pre(model, rootPos + Theme.back(), facing, delayT)
		else
			MoveFX.charge(model, jc.Color, delayT)
		end
		UltShow.pre(mv.Fx, model, rootPos + Theme.back(2), facing, delayT)
		self.shake = math.max(self.shake, 0.4)
	end
	-- 残像：つよい わざの 通り道に うすい すがたが のこる（速くても 動きが わかる）
	if not isUlt and not duck and elem ~= "shadow" and model and (mv.Heavy or mv.Lunge or mv.SelfVel or key == "side" or key == "up" or key == "recover") then
		local col = jc.Color
		for i = 0, 1 do
			task.delay(delayT * 0.7 + i * math.max(0.06, mv.Active / 2), function()
				MoveFX.afterimage(model, col, Vector3.new(-facing * 0.25, 0, -0.35), 0.2, (job == "oni" and 0.86 or 0.78) + i * 0.05)
			end)
		end
	end
	-- シャドウ：わざの たびに 影の 分身が うしろに のこる
	if elem == "shadow" then
		task.delay(delayT * 0.5, function()
			MoveFX.afterimage(model, Color3.fromRGB(120, 40, 200), Vector3.new(-facing * 2.5, 0, 0.6), isUlt and 0.6 or 0.26, 0.66)
		end)
		if isUlt and not MoveFX.ULTS[mv.Fx] then
			for i = 1, 4 do
				task.delay(delayT + i * 0.06, function()
					MoveFX.afterimage(model, Color3.fromRGB(80 + i * 20, 20, 160), Vector3.new(facing * i * 1.5, 0, 0.4), 0.45)
				end)
			end
		end
	end
	task.delay(delayT, function()
		-- 前に つっこむ わざは 今の いちで 出す
		local root = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
		local base = (root and (mv.Lunge or mv.SelfVel)) and root.Position or rootPos
		local hit = mv.Hit or { X = 2, Y = 0.5, R = 2 }
		-- 大きな 光は 奥へ。前に 出す わざは すこし 相手の がわへ（むきが わかる）
		base += Theme.back()
		local c = base + Vector3.new((hit.X + (hit.X > 0.5 and 0.9 or 0)) * facing, hit.Y, 1)
		if isUlt then
			local hits = mv.Hits or 1
			local gap = mv.Active / hits
			local RUSH = { ultBeast = "slash", ultFlame = "magic", ultMagnet = "punch" }
			-- れんぞくヒット：だんごとに 小さめの エフェクト → さいごに 大きく
			for i = 0, hits - 2 do
				task.delay(i * gap, function()
					local r2 = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
					local b2 = r2 and r2.Position + Theme.back() or base
					local c2 = b2 + Vector3.new(hit.X * facing, hit.Y, 1) + Vector3.new((math.random() - 0.5) * hit.R * 0.6, (math.random() - 0.5) * hit.R * 0.5, 0)
					local k = 1.1 + i * 0.12
					local RUSHM = Pose.rush(mv.Fx)
					if RUSHM then
						-- 作りこんだ れんだ：動きと 斬撃を そろえる
						local n = RUSHM[i % #RUSHM + 1]
						local rm = { Startup = 0.05, Active = gap * 0.5, Recovery = gap * 0.6 }
						Pose.play(model, n, rm.Startup * T, rm.Active * T, rm.Recovery * T)
						local rr = MoveFX.RICH[n]
						local ud = MoveFX.ULTS[mv.Fx]
						UltShow.wave(mv.Fx, model, b2 - Theme.back(Theme.DEPTH - 2), facing, i)
						if ud then
							ud.wave(model, b2, facing, hit.R, i)
						end
						if rr and (not ud or ud.melee) then
							if rr.pre then
								rr.pre(model, b2, facing, rm)
							end
							rr.hit(model, b2 + Vector3.new(3.2 * facing, 0.4, 1), b2, facing, 3, rm)
						end
						if duck then
							local ch = duck.CHEER[i % 2 + 1]
							self:play(ch[1], 0.95 + i * 0.05, 0.75)
							self:play(ch[2], 1 + i * 0.05, 0.55)
							self.shake = math.max(self.shake, 0.24 + i * 0.05)
							return
						end
						self:play((mv.Fx == "beastUlt" or elem == "shadow") and "claw" or (i % 2 == 0 and "punchSwing" or "swing"), 0.9 + i * 0.06, 0.7)
						if ud then
							self:play(({ flame = "fire", volt = "zap", magnet = "zap", rock = "boom", chrono = "click", oni = "boom", melody = "boom", mirror = "glass" })[job] or "swing", 0.9 + i * 0.05, 0.5)
						end
						self.shake = math.max(self.shake, 0.3 + i * 0.06)
						return
					end
					if elem then
						MoveFX.elem(elem, c2, b2, facing, hit.R * 0.6, k)
					else
						MoveFX.normal(RUSH[fxName] or "punch", c2, b2, facing, hit.R * 0.7, mv)
						if i % 2 == 1 then
							MoveFX.normal(RUSH[fxName] or "punch", c2, b2, -facing, hit.R * 0.6, mv)
						end
					end
					-- からだも だんごとに うごかす（れんだ）
					-- そのミュータントの 弱こうげきの うごきで れんだ
					local ms = jc.Moves
					local POSES = { ms.attack and ms.attack.Fx or "punch", ms.attack2 and ms.attack2.Fx or "punch2", ms.attack3 and ms.attack3.Fx or "kick" }
					Pose.play(model, POSES[i % #POSES + 1], 0.04 * T, gap * 0.45 * T, gap * 0.4 * T)
					self:play(i % 2 == 0 and "punchSwing" or "swing", 1 + i * 0.05, 0.6)
					self.shake = math.max(self.shake, 0.2)
				end)
			end
			task.delay((hits - 1) * gap, function()
				local r2 = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
				local b2 = r2 and r2.Position + Theme.back() or base
				local c2 = b2 + Vector3.new(hit.X * facing, hit.Y, 1)
				if mv.Fx == "beastUlt" then
					MoveFX.beastFinish(model, c2, b2, facing, hit.R)
				elseif MoveFX.ULTS[mv.Fx] then
					MoveFX.ULTS[mv.Fx].fin(model, c2, b2, facing, hit.R)
				elseif elem then
					MoveFX.elem(elem, c2, b2, facing, hit.R, 3)
				else
					MoveFX.ult(fxName, c2, b2, facing, hit.R)
				end
				if evo then
					EvoFX.fin(model, job, b2, facing)
				elseif duck then
					self:play(duck.FIN[1], duck.FIN[2], duck.FIN[3])
				end
				UltShow.fin(mv.Fx, model, b2 - Theme.back(Theme.DEPTH - 2), facing, function()
					if duck then
						for _, n in duck.LAND do
							task.delay(n[1], function()
								self:play(n[2], n[3], n[4])
							end)
						end
					end
					self:play("bigBoom", 0.7, duck and 0.6 or 1.2)
					self:play("boom", 0.6, duck and 0.5 or 1)
					self.shake = math.max(self.shake, 2.2)
				end)
				if hits > 1 then
					Pose.play(model, Pose.finisher(Pose.has(mv.Fx .. "Fin") and mv.Fx or fxName), 0.06 * T, 0.22 * T, (mv.Recovery + 0.15) * T)
					self:play("bigBoom", 1, 0.9)
				end
				self.shake = math.max(self.shake, 1.6)
			end)
		else
			local boost = key == "charge" and (lvl or 0) or 0
			if mv.Dive then
				-- 見た目は MoveFX.dive が ぜんぶ 出す
			elseif rich then
				rich.hit(model, c, base, facing, hit.R * (1 + boost * 0.4), mv)
			elseif elem then
				if not mv.Proj then
					MoveFX.elem(elem, c, base, facing, hit.R * (1 + boost * 0.4), (mv.Heavy and 1.5 or 1) * (1 + boost))
				end
			else
				MoveFX.normal(fxName, c, base, facing, hit.R * (1 + boost * 0.4), mv)
			end
			if key == "charge" then
				self:chargeEnd(model)
				self.shake = math.max(self.shake, 0.5 + boost * 0.9)
				if boost >= 0.99 then
					self:play("bigBoom", 1.1, 0.8)
					self:comic(c, job)
				end
			end
			-- ふるだけでは ゆらさない（当たった ときだけ）。大わざの しめだけ すこし
			if key == "special3" then
				self.shake = math.max(self.shake, 0.4)
			end
		end
	end)
end

-- ひよこさんの わざの 音（変身中は ニワトリの「コッコッ」も）
function FX:duckSounds(suit: any, list: { any }?, at: number, model: Model?)
	for _, n in list or {} do
		task.delay(math.max(0, at + n[1]), function()
			self:play(n[2], n[3] * (0.96 + math.random() * 0.08), n[4])
		end)
	end
	local mu = model and model:FindFirstChild("Mutation")
	if mu and mu:GetAttribute("Full") then
		task.delay(math.max(0, at - 0.02), function()
			local v = suit.VOICE
			self:play(v[1], v[2] * (0.92 + math.random() * 0.16), v[3])
		end)
	end
end

-- まきもどし：いまの いちから もどる 先まで 残像を ならべる
function FX:rewind(model: Model?, d: Vector3)
	for i = 0, 5 do
		MoveFX.afterimage(model, Color3.fromRGB(90, 225, 255), d * (i / 6) + Vector3.new(0, 0, -0.4), 0.3 + i * 0.05, 0.62)
	end
	self:play("click", 0.7, 0.8)
end

-- 時間を おそく された しるし（クロノの わざ）
function FX:slowMark(model: Model?, dur: number)
	(MoveFX :: any)._r.slowMark(model, dur)
end

-- 下段で ころんだ
function FX:trip(model: Model?, dur: number)
	LowFX.trip(model, dur)
	self:play("swing", 1.5, 0.6)
	task.delay(0.17, function()
		self:play("punchSwing", 0.6, 0.8)
	end)
end

-- 急降下の とちゅうで なぐられた：変身を とく
function FX:diveCancel(model: Model?)
	local stop = model and self.dives[model]
	if stop then
		self.dives[model] = nil
		stop()
	end
end

-- ダッシュ：足もとから けむり、ビュン
function FX:dash(model: Model?, dir: number)
	local root = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local feet = root.Position + Vector3.new(-dir * 1.2, -2.6, 0)
	burst(feet, Color3.fromRGB(235, 230, 220), 14, 22, 1.1)
	local ring = part(Vector3.new(0.2, 1.5, 1.5), CFrame.new(feet + Vector3.new(0, 0.8, 0)) * CFrame.Angles(0, math.rad(90), 0), Color3.new(1, 1, 1), Enum.PartType.Cylinder)
	ring.Transparency = 0.3
	ring.Parent = self.folder
	TweenService:Create(ring, TweenInfo.new(0.22), { Size = Vector3.new(0.2, 6, 6), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.3)
	self:play("swing", 1.45, 0.55)
end

-- 星座ステップ：空中ジャンプの たびに 足もとに 星を のこし、まえの 星と 光の 線で つなぐ
local STAR_LIFE, STAR_LINK = 1.6, 1.4
local function neon(size: Vector3, cf: CFrame, color: Color3, folder: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = Theme.col(color)
	p.Size = size
	p.CFrame = cf
	p.Parent = folder
	return p
end

-- ふわふわ ジャンプの エフェクト
function FX:hop(model: Model?, job: string)
	local jc = JobConfig.get(job)
	if job == "wind" then
		self:windStep(model)
	elseif jc then
		self:starStep(model, jc.Color)
	end
end

-- 羽ばたき：羽を うちおろし、足もとへ 風が ぬける
function FX:windStep(model: Model?)
	local root = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not model or not root then
		return
	end
	local q = self.wingState and self.wingState[model]
	if q then
		q.ph, q.amp, q.rate = 1.2, 40, 18 -- ふりあげた ところから うちおろす
	end
	self:play("jump", 1.35, 0.6)
	local white, mint = Color3.new(1, 1, 1), Color3.fromRGB(150, 245, 215)
	local base = root.Position + Vector3.new(0, -2.6, 0.6)
	for i = 0, 1 do
		local ring = neon(Vector3.new(0.12, 1.4 - i * 0.5, 1.4 - i * 0.5), CFrame.new(base - Vector3.new(0, i * 0.7, 0)) * CFrame.Angles(0, 0, math.rad(90)), i == 0 and white or mint, self.folder)
		ring.Shape = Enum.PartType.Cylinder
		ring.Transparency = 0.45
		TweenService:Create(ring, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { Size = Vector3.new(0.05, 5 - i * 1.6, 5 - i * 1.6), Transparency = 1 }):Play()
		Debris:AddItem(ring, 0.35)
	end
	for i = 1, 6 do
		local x = (i - 3.5) * 0.8
		local len = 1.4 + (i % 3) * 0.6
		local at = base + Vector3.new(x, 0.9, 0.3)
		local s = neon(Vector3.new(0.1, len, 0.1), CFrame.new(at) * CFrame.Angles(0, 0, math.rad(x * 9)), i % 2 == 0 and white or mint, self.folder)
		s.Transparency = 0.2
		TweenService:Create(s, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = s.CFrame * CFrame.new(0, -3.4, 0), Size = Vector3.new(0.03, len * 0.5, 0.03), Transparency = 1 }):Play()
		Debris:AddItem(s, 0.32)
	end
end

function FX:starStep(model: Model?, color: Color3)
	local root = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not model or not root then
		return
	end
	local now = os.clock()
	local pos = root.Position + Vector3.new(0, -2.9, 1.2)
	local white = Color3.new(1, 1, 1)
	local col = color:Lerp(white, 0.45)
	-- 4本の 光の すじの 星（カメラに むける）
	local star = Instance.new("Model")
	star.Parent = self.folder
	local core = neon(Vector3.new(0.9, 0.9, 0.9), CFrame.new(pos), white, star)
	core.Shape = Enum.PartType.Ball
	local rays = {}
	for i = 0, 3 do
		local long = i % 2 == 0
		local r = neon(Vector3.new(0.14, long and 3.2 or 1.8, 0.14), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(i * 45)), col, star)
		table.insert(rays, r)
	end
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 10
	light.Brightness = 3
	light.Parent = core
	-- ぱっと 光って、ゆっくり きえる
	for _, r in rays do
		local sz = r.Size
		r.Size = Vector3.new(sz.X, sz.Y * 1.8, sz.Z)
		TweenService:Create(r, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { Size = sz }):Play()
		TweenService:Create(r, TweenInfo.new(STAR_LIFE, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	end
	TweenService:Create(core, TweenInfo.new(STAR_LIFE, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Size = Vector3.new(0.3, 0.3, 0.3) }):Play()
	TweenService:Create(light, TweenInfo.new(STAR_LIFE), { Brightness = 0 }):Play()
	Debris:AddItem(star, STAR_LIFE + 0.1)
	-- まえの 星と つなぐ（星座）
	self.lastStar = self.lastStar or setmetatable({}, { __mode = "k" }) :: any
	local prev = self.lastStar[model]
	if prev and now - prev.t < STAR_LINK then
		local a, b = prev.p, pos
		local len = (b - a).Magnitude
		if len > 0.5 and len < 40 then
			local line = neon(Vector3.new(0.12, 0.12, 0.1), CFrame.lookAt(a, b), col, self.folder)
			line.Transparency = 0.15
			-- 線が 前の 星から のびる
			TweenService:Create(line, TweenInfo.new(0.12), { Size = Vector3.new(0.12, 0.12, len), CFrame = CFrame.lookAt(a, b) * CFrame.new(0, 0, -len / 2) }):Play()
			TweenService:Create(line, TweenInfo.new(STAR_LIFE - (now - prev.t) * 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
			Debris:AddItem(line, STAR_LIFE + 0.1)
		end
	end
	self.lastStar[model] = { p = pos, t = now }
	-- 蹴った しゅんかんの 小さな 光の 波と 星くず
	local wave = neon(Vector3.new(0.1, 1, 1), CFrame.new(pos) * CFrame.Angles(0, math.rad(90), 0), col, self.folder)
	wave.Shape = Enum.PartType.Cylinder
	wave.Transparency = 0.3
	TweenService:Create(wave, TweenInfo.new(0.25), { Size = Vector3.new(0.1, 4.5, 4.5), Transparency = 1 }):Play()
	Debris:AddItem(wave, 0.3)
	burst(pos, col, 6, 14, 0.6)
	self:play("zap", 1.8, 0.35)
	self:play("jump", 1.35, 0.4)
end

-- シャドウ：うごく たびに うしろへ のこる 影の 分身
function FX:shadowTrail(model: Model?, vel: Vector3)
	local back = vel.Magnitude > 0.1 and -vel.Unit * 0.8 or Vector3.zero
	MoveFX.afterimage(model, Color3.fromRGB(120, 50, 210), Vector3.new(back.X, back.Y, 0.3), 0.32, 0.62)
end

-- ダッシュ中の ざんぞう（タイプの 色）
function FX:dashTrail(model: Model?, dir: number, job: string)
	local jc = JobConfig.get(job)
	MoveFX.afterimage(model, jc and jc.Color or Color3.new(1, 1, 1), Vector3.new(-dir * 1.2, 0, 0.3), 0.22)
end

-- タメ：からだが だんだん 光る。Full で ピカッ
function FX:chargeStart(model: Model?, job: string)
	if not model then
		return
	end
	self:chargeEnd(model)
	local jc = JobConfig.get(job)
	local col = Theme.col(jc and jc.Color or Color3.new(1, 1, 1))
	local C = JobConfig.Charge
	local hl = Instance.new("Highlight")
	hl.FillColor = col
	hl.OutlineColor = Color3.new(1, 1, 1)
	hl.FillTransparency = 1
	hl.OutlineTransparency = 0.6
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = model
	TweenService:Create(hl, TweenInfo.new(C.Full), { FillTransparency = 0.35, OutlineTransparency = 0 }):Play()
	Debris:AddItem(hl, C.Max + 1)
	self.chargeHL = self.chargeHL or {}
	self.chargeHL[model] = hl
	MoveFX.charge(model, col, C.Full)
	self:play("charge", 1.25, 0.7)
	task.delay(C.Full, function()
		if self.chargeHL and self.chargeHL[model] == hl and hl.Parent then
			hl.FillColor = Color3.new(1, 1, 1)
			TweenService:Create(hl, TweenInfo.new(0.25), { FillColor = col }):Play()
			local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				burst(root.Position, Color3.new(1, 1, 1), 24, 40, 1.2)
			end
			self:play("zap", 1.3, 0.7)
		end
	end)
end

function FX:chargeEnd(model: Model?)
	local hl = model and self.chargeHL and self.chargeHL[model]
	if hl then
		self.chargeHL[model] = nil
		TweenService:Create(hl, TweenInfo.new(0.2), { FillTransparency = 1, OutlineTransparency = 1 }):Play()
		Debris:AddItem(hl, 0.25)
	end
end

-- 当たった
-- 奥義の 時間停止（オーラ）
function FX:ultFreeze(model: Model?, job: string, dur: number)
	local jc = JobConfig.get(job)
	local col = jc and jc.Color or Color3.new(1, 1, 0.5)
	MoveFX.ultAura(model, col, dur)
	pcall(Pose.powerUp, model, dur)
	self:play("charge", 1.1, 1)
	self:play("bigBoom", 1.6, 0.35)
	local suit = SUIT[Theme.now() or ""]
	if suit then
		self:play(suit.FREEZE[1], suit.FREEZE[2], suit.FREEZE[3])
	end
	self.shake = math.max(self.shake, 0.25)
end

-- 変身が とける：ピカッと 白く 光って、鎧が パリーンと われて とびちる
function FX:shed(model: Model?, job: string)
	local root = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local mut = model and model:FindFirstChild("Mutation")
	if not model or not root or not mut then
		return
	end
	local jc = JobConfig.get(job)
	local col = Theme.col(jc and jc.Color or Color3.new(1, 1, 1))
	local wait_ = JobConfig.Ult.Shed
	local suit = SUIT[Theme.now() or ""]
	if suit then
		-- 着ぐるみは われない：羽や ごはん粒が ふわっと 舞って、もとの すがたに もどる
		for _, n in suit.SHED do
			task.delay(n[1] * wait_ * 0.6, function()
				self:play(n[2], n[3], n[4])
			end)
		end
		task.delay(wait_ * 0.6, function()
			suit.shed(root.Position)
		end)
		return
	end
	-- 鎧の かけらを さきに うつしておく（サーバーが さきに はずしても だいじょうぶ なように）
	local bits: { any } = {}
	local srcs: { BasePart } = {}
	local spots: { CFrame } = {}
	for _, d in mut:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 and #srcs < 30 then
			table.insert(srcs, d)
			local rel = root.CFrame:ToObjectSpace(d.CFrame)
			table.insert(spots, rel)
			-- 頭・手・足は そのまま とばすと 体が とれた ように 見えるので、こまかい かけらだけに する
			local key = tostring(d:GetAttribute("Part"))
			if string.find(key, "Head") or string.find(key, "Hand") or string.find(key, "Foot") then
				continue
			end
			local c = d:Clone()
			for _, x in c:GetChildren() do
				if not x:IsA("SurfaceAppearance") and not x:IsA("DataModelMesh") then
					x:Destroy()
				end
			end
			c.Name = "Shed"
			c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow = true, false, false, false, false
			table.insert(bits, { p = c, rel = rel, size = d.Size, life = 0.4 })
		end
	end
	local hl = Instance.new("Highlight")
	hl.Name = "HA_Shed"
	hl.FillColor, hl.OutlineColor = Color3.new(1, 1, 1), col
	hl.FillTransparency, hl.OutlineTransparency = 1, 0
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Adornee = model
	hl.Parent = self.folder
	TweenService:Create(hl, TweenInfo.new(wait_, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { FillTransparency = 0.1 }):Play()
	Debris:AddItem(hl, wait_ + 0.02)
	self:play("charge", 2.2, 0.35)
	task.delay(wait_, function()
		if not root.Parent then
			for _, b in bits do
				b.p:Destroy()
			end
			return
		end
		for _, d in srcs do
			d.LocalTransparencyModifier = 1
		end
		local at = root.CFrame
		local mid = at.Position
		-- ガラスの ような こまかい かけら（鎧の いちから）
		local n0 = #spots
		local DARK, WHITE = rgb(34, 30, 48), Color3.new(1, 1, 1)
		for i = 1, n0 > 0 and 72 or 0 do
			local w = Instance.new("WedgePart")
			w.Name = "ShedShard"
			w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch, w.CastShadow = true, false, false, false, false
			local kind = i % 4 -- 鎧の 板 2・ガラス 1・光 1
			w.Material = kind == 0 and Enum.Material.Neon or kind == 1 and Enum.Material.Glass or Enum.Material.Metal
			w.Color = kind == 0 and col:Lerp(WHITE, 0.6) or kind == 1 and col:Lerp(WHITE, 0.3) or col:Lerp(DARK, 0.65)
			local big = kind >= 2 and 1.5 or 0.9
			local sz = Vector3.new(0.12, (0.35 + math.random() * 0.6) * big, (0.3 + math.random() * 0.4) * big)
			local off = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 1.1
			local rot = CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
			table.insert(bits, { p = w, rel = (spots[(i - 1) % n0 + 1] + off) * rot, size = sz, life = 0.55 + math.random() * 0.4, shard = true })
		end
		for _, b in bits do
			local cf = at * b.rel
			local out = cf.Position - mid
			out = Vector3.new(out.X, out.Y, 0)
			out = out.Magnitude > 0.2 and out.Unit or Vector3.new(math.random() < 0.5 and -1 or 1, 0.4, 0)
			local sp = b.shard and 9 + math.random() * 17 or 5 + math.random() * 4
			b.cf = cf
			b.v = out * sp + Vector3.new((math.random() - 0.5) * 6, (b.shard and 4 or 3) + math.random() * 7, (math.random() - 0.35) * 8)
			b.w = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * (b.shard and 26 or 12)
			b.t0 = b.p.Transparency
			b.p.Size = b.size
			b.p.CFrame = cf
			b.p.Parent = self.folder
		end
		local ring = part(Vector3.new(0.15, 2, 2), CFrame.new(mid + Vector3.new(0, 0, -0.8)) * CFrame.Angles(0, math.rad(90), 0), col:Lerp(Color3.new(1, 1, 1), 0.5), Enum.PartType.Cylinder)
		ring.Transparency = 0.45
		ring.Parent = self.folder
		TweenService:Create(ring, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.15, 11, 11), Transparency = 1 }):Play()
		Debris:AddItem(ring, 0.35)
		burst(mid, col, 30, 34, 1)
		self:play("glass")
		self.shake = math.max(self.shake, 0.18)
		local t = 0
		local conn
		conn = RunService.Heartbeat:Connect(function(dt)
			dt = math.min(dt, 0.05)
			t += dt
			local left = false
			for _, b in bits do
				if b.p.Parent then
					local k = t / b.life
					if k >= 1 then
						b.p:Destroy()
					else
						left = true
						b.v += Vector3.new(0, -46 * dt, 0)
						b.cf = CFrame.new(b.cf.Position + b.v * dt) * b.cf.Rotation * CFrame.Angles(b.w.X * dt, b.w.Y * dt, b.w.Z * dt)
						b.p.CFrame = b.cf
						if not b.shard then
							b.p.Size = b.size * (1 - 0.75 * k) -- 板は くだけて 小さく なる
						end
						-- うしろ 半分で すっと 消える
						b.p.Transparency = b.t0 + (1 - b.t0) * math.clamp((k - 0.5) * 2, 0, 1)
					end
				end
			end
			if not left then
				conn:Disconnect()
			end
		end)
	end)
end

function FX:hit(info: any, isMe: boolean)
	local pos: Vector3 = info.pos
	local heavy = info.heavy == true
	local jc = JobConfig.get(info.job)
	local color = jc and jc.Color or Color3.new(1, 1, 1)
	local far = pos + Theme.back()
	burst(far, heavy and rgb(255, 230, 90) or color, heavy and 22 or 10, heavy and 60 or 35, heavy and 1.4 or 0.9)
	-- ほしがたの 光（作りこんだ わざは MoveFX.hit が 出す）
	local duck = SUIT[Theme.now() or ""]
	if duck then
		duck.impact(far, heavy, info.dir)
		local n = duck.HIT[heavy and 1 or 2]
		self:play(n[1], n[2] * (0.94 + math.random() * 0.12), n[3])
	end
	local rich = duck ~= nil or MoveFX.IMPACT(info.job, far, heavy, info.dir)
	local hj = JobConfig.get(info.job)
	if not rich then
		MoveFX.hit(hj and hj.Elem or info.job, far, heavy, info.dir)
	end
	if not duck then
		MoveFX._h.impactStar(pos, heavy and 1.5 or 0.95, color, info.dir, true) -- 当たった ところ（前に 小さく）
	end
	if info.skin then
		self:hitSkin(info.skin, far, heavy)
	end
	if heavy then
		self:comic(pos, if duck then Theme.now() else info.job)
	end
	if info.boss then
		RaidFX.dmg(pos, tonumber(info.dmg) or 0, heavy)
	elseif info.pct then
		self:pctPop(pos, info.pct, heavy, info.num)
	end
	if info.fx and MoveFX.base(info.fx) == "fireball" then
		self:play("fireHit")
	else
		self:play(heavy and "heavy" or "hit", 0.95 + math.random() * 0.15)
	end
	-- 当たりの ゆれ：じぶんが からむ「つよい 一撃」だけ。ジャブ などの 小さい 当たりでは ゆらさない（よい 防止）
	local pw = info.power or 30
	local tumble = GameConfig.Knockback.TumbleSpeed or 45
	if isMe and pw >= tumble then
		self.shake = math.max(self.shake, math.clamp((pw - tumble) / 220, 0.12, 0.5))
	end
end

-- アメコミの 文字（BAM! など）
local WORDS = {
	beast = { "SLASH!", "RIP!", "GRAAH!" },
	flame = { "BOOM!", "FWOOSH!", "KABOOM!" },
	magnet = { "ZAP!", "KZZT!", "BZZT!" },
	duck = DuckFX.WORDS,
	onigiri = RiceFX.WORDS,
}
function FX:comic(pos: Vector3, job: string?)
	local list = WORDS[job or ""] or { "BAM!", "POW!", "WHAM!" }
	local anchor = part(Vector3.new(0.2, 0.2, 0.2), CFrame.new(pos + Vector3.new(math.random(-2, 2), 5.5, 0)), Color3.new(1, 1, 1))
	anchor.Transparency = 1
	anchor.Parent = self.folder
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(150, 68)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Adornee = anchor
	bb.Parent = anchor
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(0.4, 0.4)
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.5)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.Bangers
	t.TextScaled = true
	t.Text = list[math.random(#list)]
	t.TextColor3 = rgb(255, 230, 60)
	t.Rotation = math.random(-15, 15)
	t.Parent = bb
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = rgb(200, 30, 40)
	st.Parent = t
	TweenService:Create(t, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Size = UDim2.fromScale(1, 1) }):Play()
	task.delay(0.45, function()
		TweenService:Create(t, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
		TweenService:Create(st, TweenInfo.new(0.25), { Transparency = 1 }):Play()
	end)
	Debris:AddItem(anchor, 0.8)
end

-- 当たった 人を 白く 光らせる（ほんの 一瞬）
----------------------------------------------------------------- ガード（からだを つつむ バリア）
local GUARD_MAX = 100
local function bubbleSize(gp: number): number
	return 3.2 + 3.6 * math.clamp(gp / GUARD_MAX, 0, 1)
end

function FX:guardOn(model: Model?, color: Color3?, gp: number?)
	local root = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not model or not root then
		return
	end
	local b = model:FindFirstChild("HA_Guard") :: Part?
	if not b then
		local p = Instance.new("Part")
		p.Name = "HA_Guard"
		p.Shape = Enum.PartType.Ball
		p.Material = Enum.Material.ForceField
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Massless = true
		p.Anchored = false
		p.CFrame = root.CFrame
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = p
		w.Parent = p
		p.Parent = model
		b = p
	end
	local bb = b :: Part
	bb.Color = color or Color3.fromRGB(120, 200, 255)
	bb.Transparency = 0.15
	local sz = bubbleSize(gp or GUARD_MAX)
	bb.Size = Vector3.new(0.5, 0.5, 0.5)
	TweenService:Create(bb, TweenInfo.new(0.1, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = Vector3.new(sz, sz, sz) }):Play()
	self:play("zap", 1.6, 0.35)
end

function FX:guardSet(model: Model?, gp: number)
	local b = model and model:FindFirstChild("HA_Guard") :: Part?
	if b then
		local sz = bubbleSize(gp)
		b.Size = Vector3.new(sz, sz, sz)
		-- へってきたら 赤く
		local k = math.clamp(gp / GUARD_MAX, 0, 1)
		b.Color = b.Color:Lerp(Color3.fromRGB(255, 70, 60), (1 - k) * 0.08)
	end
end

function FX:guardOff(model: Model?)
	local b = model and model:FindFirstChild("HA_Guard") :: Part?
	if b then
		b.Name = "HA_GuardOld"
		TweenService:Create(b, TweenInfo.new(0.1), { Size = b.Size * 0.4, Transparency = 1 }):Play()
		Debris:AddItem(b, 0.12)
	end
end

-- ガードで うけた：カキン！
function FX:guardBlock(model: Model?, pos: Vector3?, gp: number?, heavy: boolean?)
	local b = model and model:FindFirstChild("HA_Guard") :: Part?
	if b then
		local base = b.Color
		b.Color = Color3.new(1, 1, 1)
		task.delay(0.07, function()
			if b.Parent then
				b.Color = base
			end
		end)
		if gp then
			self:guardSet(model, gp)
		end
	end
	if pos then
		burst(pos, Color3.fromRGB(200, 240, 255), heavy and 22 or 12, heavy and 45 or 30, heavy and 0.9 or 0.6)
	end
	self:play("zap", heavy and 1.1 or 1.35, 0.6)
	self:play("punchSwing", 1.6, 0.4)
end

-- ガードブレイク：バリアが われて ふらふら
function FX:guardBreak(model: Model?, pos: Vector3?)
	local b = model and model:FindFirstChild("HA_Guard") :: Part?
	local at = pos or (b and b.Position)
	if b then
		b:Destroy()
	end
	if at then
		burst(at, Color3.fromRGB(150, 220, 255), 40, 60, 1.2)
		burst(at, Color3.fromRGB(255, 255, 255), 18, 35, 0.8)
	end
	self:play("bigBoom", 1.3, 0.8)
	self:play("zap", 0.8, 0.8)
	self.shake = math.max(self.shake or 0, 0.3)
	-- 頭の 上で 星が くるくる
	local head = model and model:FindFirstChild("Head") :: BasePart?
	if head then
		for i = 1, 3 do
			local st = part(Vector3.new(0.5, 0.5, 0.5), head.CFrame, Color3.fromRGB(255, 230, 80), Enum.PartType.Ball)
			st.Parent = self.folder
			local t0 = os.clock()
			local conn
			conn = game:GetService("RunService").Heartbeat:Connect(function()
				local t = os.clock() - t0
				if t > 1.4 or not head.Parent or not st.Parent then
					conn:Disconnect()
					st:Destroy()
					return
				end
				local a = t * 7 + i * (math.pi * 2 / 3)
				st.CFrame = CFrame.new(head.Position + Vector3.new(math.cos(a) * 1.3, 1.2 + math.sin(t * 9) * 0.15, math.sin(a) * 1.3))
			end)
		end
	end
end

function FX:hitFlash(model: Model, heavy: boolean)
	local old = model:FindFirstChild("HA_HitFlash")
	if old then
		old:Destroy()
	end
	local hl = Instance.new("Highlight")
	hl.Name = "HA_HitFlash"
	hl.FillColor = Color3.new(1, 1, 1)
	hl.OutlineColor = Color3.new(1, 1, 1)
	hl.FillTransparency = heavy and 0.05 or 0.25
	hl.OutlineTransparency = 0.2
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Adornee = model
	hl.Parent = model
	TweenService:Create(hl, TweenInfo.new(heavy and 0.2 or 0.13), { FillTransparency = 1, OutlineTransparency = 1 }):Play()
	Debris:AddItem(hl, 0.25)
end

-- あたった 人の ％を ポンと 出す（画面の UI で 出すので 録画にも うつる）
function FX:pctPop(pos: Vector3, pct: number, heavy: boolean, num: string?)
	local pg = player and player:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return
	end
	local sg = pg:FindFirstChild("HA_Pops") :: ScreenGui?
	if not sg then
		local g = Instance.new("ScreenGui")
		g.Name = "HA_Pops"
		g.ResetOnSpawn = false
		g.IgnoreGuiInset = true
		g.DisplayOrder = 9
		g.Parent = pg
		sg = g
	end
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Size = UDim2.fromOffset(heavy and 130 or 104, heavy and 54 or 44)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.Bangers
	t.TextScaled = true
	t.Text = ("%d%%"):format(math.floor(pct))
	t.Rotation = math.random(-10, 10)
	local k = math.clamp(pct / 150, 0, 1)
	t.TextColor3 = Color3.new(1, 1, 1):Lerp(rgb(255, 60, 40), k)
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = rgb(20, 10, 30)
	st.Parent = t
	if num and num ~= "classic" then
		-- うたれた 人の ナンバー きせかえ
		pcall(function()
			Style.number(t, num, pct)
		end)
	end
	local nk = num and CosmeticConfig.number(num)
	local animNum = nk ~= nil and nk.Anim ~= nil and num ~= "classic"
	local sc = Instance.new("UIScale")
	sc.Scale = 1.6
	sc.Parent = t
	t.Parent = sg
	local cam = workspace.CurrentCamera
	local base = pos + Vector3.new(0, 2, 2)
	local up = heavy and 5 or 3.5
	local t0 = os.clock()
	TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	local conn: RBXScriptConnection? = nil
	conn = RunService.RenderStepped:Connect(function()
		local u = (os.clock() - t0) / 0.9
		if u >= 1 or not t.Parent then
			if conn then
				conn:Disconnect()
			end
			t:Destroy()
			return
		end
		local w = base + Vector3.new(0, up * (1 - (1 - math.min(1, u / 0.66)) ^ 2), 0)
		local sp, on = cam:WorldToViewportPoint(w)
		t.Visible = on
		t.Position = UDim2.fromOffset(sp.X, sp.Y)
		-- うごく きせかえ（バーニングの ゆらぎ など）
		if animNum then
			pcall(function()
				Style.number(t, num :: string, pct)
			end)
		end
		if u > 0.45 then
			local f = (u - 0.45) / 0.55
			t.TextTransparency = f
			local s2 = t:FindFirstChildOfClass("UIStroke")
			if s2 then
				s2.Transparency = f
			end
		end
	end)
end

-- KO：画面の はしに 光の柱
function FX:ko(info: any, blast: any)
	local center: Vector3 = info.center
	local pos: Vector3 = info.pos
	local d = pos - center
	local edge = center + Vector3.new(math.clamp(d.X, -(blast.X - 12), blast.X - 12), math.clamp(d.Y, blast.Bottom + 12, blast.Top - 12), 0)
	local dir = (pos - center)
	dir = Vector3.new(dir.X, dir.Y, 0)
	if dir.Magnitude < 1 then
		dir = Vector3.new(0, 1, 0)
	end
	local cf = CFrame.lookAt(edge, edge + dir.Unit) * CFrame.Angles(0, math.rad(90), 0)
	local beam = part(Vector3.new(80, 4, 4), cf * CFrame.new(-30, 0, 0), rgb(255, 240, 160), Enum.PartType.Cylinder)
	beam.Transparency = 0.15
	beam.Parent = self.folder
	TweenService:Create(beam, TweenInfo.new(0.9, Enum.EasingStyle.Quad), { Size = Vector3.new(80, 0.3, 0.3), Transparency = 1 }):Play()
	Debris:AddItem(beam, 1)
	burst(edge, rgb(255, 220, 90), 60, 80, 2.2)
	burst(edge, rgb(120, 255, 140), 30, 50, 1.6)
	-- 名前の はなび
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(320, 90)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	local anchor = part(Vector3.new(0.2, 0.2, 0.2), CFrame.new(edge - dir.Unit * 8), Color3.new(1, 1, 1))
	anchor.Transparency = 1
	anchor.Parent = self.folder
	bb.Adornee = anchor
	bb.Parent = anchor
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = "KO! " .. tostring(info.name)
	t.TextColor3 = rgb(255, 230, 90)
	t.TextStrokeTransparency = 0
	t.TextStrokeColor3 = rgb(40, 20, 60)
	t.Parent = bb
	TweenService:Create(t, TweenInfo.new(1.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(anchor, 1.6)
	if info.koFx then
		self:koSkin(info.koFx, edge, dir.Unit, info.mine ~= false)
	end
	self:play("ko")
	self:play("boom", 1, 0.7)
	task.delay(0.15, function()
		self:play("cheer", 1, 0.8)
	end)
	self.shake = math.max(self.shake, info.mine == false and 0.3 or 1.4)
end

-- ガチャの ヒット演出（星・ハート・さくらが とびちる）
local SKIN = { star = { "★", rgb(255, 225, 60) }, heart = { "♥", rgb(255, 90, 160) }, sakura = { "✿", rgb(255, 190, 220) }, gear = { "", Color3.new(1, 1, 1), Art.UI.ic.r_hitgear }, moon = { "", Color3.new(1, 1, 1), Art.UI.ic.ps_trail }, taiko = { "", Color3.new(1, 1, 1), Art.UI.ic.r_hittaiko } } :: { [string]: { any } }
function FX:hitSkin(skin: string, pos: Vector3, heavy: boolean)
	local s = SKIN[skin]
	if not s then
		return
	end
	local n = heavy and 9 or 5
	for i = 1, n do
		local a = part(Vector3.new(0.2, 0.2, 0.2), CFrame.new(pos + Vector3.new(0, 0, 2)), Color3.new(1, 1, 1))
		a.Transparency = 1
		a.Parent = self.folder
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(heavy and 46 or 34, heavy and 46 or 34)
		bb.LightInfluence = 0
		bb.AlwaysOnTop = true
		bb.Adornee = a
		bb.Parent = a
		if s[3] then
			-- 絵の もの（歯車・太鼓）
			bb.Size = UDim2.fromOffset(heavy and 66 or 48, heavy and 66 or 48)
			local im = Instance.new("ImageLabel")
			im.Size = UDim2.fromScale(1, 1)
			im.BackgroundTransparency = 1
			im.Image = s[3]
			im.ScaleType = Enum.ScaleType.Fit
			im.Rotation = math.random(-30, 30)
			im.Parent = bb
			local a2 = (i / n) * math.pi * 2 + math.random() * 0.5
			local d2 = (heavy and 6.5 or 4.2) * (0.7 + math.random() * 0.5)
			TweenService:Create(a, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { CFrame = a.CFrame + Vector3.new(math.cos(a2) * d2, math.sin(a2) * d2 + 1, 0) }):Play()
			TweenService:Create(im, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = 1, Rotation = im.Rotation + (skin == "gear" and 200 or 40) }):Play()
			Debris:AddItem(a, 0.65)
			continue
		end
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.TextScaled = true
		t.Font = Enum.Font.GothamBlack
		t.Text = s[1]
		t.TextColor3 = s[2]
		t.TextStrokeTransparency = 0
		t.TextStrokeColor3 = rgb(40, 20, 60)
		t.Rotation = math.random(-30, 30)
		t.Parent = bb
		local ang = (i / n) * math.pi * 2 + math.random() * 0.5
		local dist = (heavy and 6 or 4) * (0.7 + math.random() * 0.5)
		TweenService:Create(a, TweenInfo.new(0.55, Enum.EasingStyle.Quad), { CFrame = a.CFrame + Vector3.new(math.cos(ang) * dist, math.sin(ang) * dist + 1, 0) }):Play()
		TweenService:Create(t, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1, Rotation = t.Rotation + math.random(-90, 90) }):Play()
		Debris:AddItem(a, 0.6)
	end
end

-- 3D の 部品（FxMeshes）を 1つ 出す
function FX:_mesh(set: string, name: string, cf: CFrame, k: number): BasePart?
	local all = Shared:FindFirstChild("FxMeshes")
	local g = all and all:FindFirstChild(set)
	local t = g and g:FindFirstChild(name)
	if not (t and t:IsA("MeshPart")) then
		return nil
	end
	local p = t:Clone()
	p.Size = t.Size * k
	p.Anchored = true
	p.CastShadow = false
	p.CFrame = cf * CFrame.new((t:GetAttribute("Off") :: Vector3) * k)
	p.Parent = self.folder
	return p
end

-- 大時計が 止まって くだけちる
function FX:_koClock(spot: Vector3)
	local cf = CFrame.new(spot + Vector3.new(0, 3, -4))
	local cyan, gold = rgb(120, 235, 255), rgb(255, 205, 90)
	local dial = self:_mesh("clockfx", "Dial_N", cf, 2)
	local cog = self:_mesh("clockfx", "Cog", cf * CFrame.new(0, 0, -0.6), 2)
	if dial then
		dial.Color = cyan
		TweenService:Create(dial, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Size = dial.Size * 4.6 }):Play()
	end
	if cog then
		TweenService:Create(cog, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Size = cog.Size * 4 }):Play()
	end
	local hands = {}
	for i, h in { { 8.4, 0.55, cyan }, { 5.8, 0.8, gold } } do
		local p = part(Vector3.new(h[2], h[1], 0.3), cf, h[3])
		p.Material = Enum.Material.Neon
		p.Parent = self.folder
		hands[i] = { p, h[1] }
	end
	self:play("charge", 1.4, 0.7)
	task.spawn(function()
		local t0 = os.clock()
		while true do
			local u = math.min(1, (os.clock() - t0) / 0.6)
			local e = 1 - (1 - u) ^ 3
			for i, h in hands do
				h[1].CFrame = cf * CFrame.Angles(0, 0, -math.rad(i == 1 and 40 + 1080 * e or -50 + 420 * e)) * CFrame.new(0, h[2] * 0.42, 0.5 + i * 0.1)
			end
			if cog then
				cog.CFrame = cf * CFrame.new(0, 0, -0.6) * CFrame.Angles(0, 0, math.rad(200 * e))
			end
			if u >= 1 then
				break
			end
			task.wait()
		end
		self:play("countdown", 0.7, 1)
		task.wait(0.16) -- ぴたっ
		for _, h in hands do
			h[1]:Destroy()
		end
		if dial then
			dial:Destroy()
		end
		if cog then
			cog:Destroy()
		end
		for i = 1, 16 do
			local a = i / 16 * math.pi * 2 + math.random() * 0.3
			local out = Vector3.new(math.cos(a), math.sin(a), 0)
			local from = cf.Position + out * (2 + math.random() * 5)
			local sh = self:_mesh("clockfx", i % 4 == 0 and "Cog" or "Shard", CFrame.new(from) * CFrame.Angles(0, 0, math.random() * 6), i % 4 == 0 and 0.9 or 2 + math.random() * 1.6)
			if sh then
				TweenService:Create(sh, TweenInfo.new(0.75, Enum.EasingStyle.Quad), { CFrame = CFrame.new(from + out * (8 + math.random() * 9) - Vector3.new(0, 3, 0)) * CFrame.Angles(math.random() * 5, math.random() * 5, math.random() * 6), Size = sh.Size * 0.25 }):Play()
				Debris:AddItem(sh, 0.8)
			end
		end
		local ring = self:_mesh("clockfx", "Dial_N", cf, 6)
		if ring then
			ring.Color = Color3.new(1, 1, 1)
			TweenService:Create(ring, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Size = ring.Size * 2.2, Transparency = 1 }):Play()
			Debris:AddItem(ring, 0.55)
		end
		burst(cf.Position, cyan, 60, 75, 1.8)
		burst(cf.Position, gold, 40, 60, 1.4)
		self:play("bigBoom", 1.5, 0.7)
		self.shake = math.max(self.shake, 1.8)
	end)
end

-- 巨大な 金棒が おちて くる
function FX:_koClub(spot: Vector3)
	local k = 15
	local down = CFrame.Angles(0, 0, math.rad(168))
	local ps = {}
	for _, n in { "Club", "Club_N" } do
		local p = self:_mesh("onifx", n, CFrame.new(spot + Vector3.new(4, 48, -3)) * down, k)
		if p then
			local off = CFrame.new(p.CFrame.Position - (spot + Vector3.new(4, 48, -3)))
			TweenService:Create(p, TweenInfo.new(0.34, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(spot + Vector3.new(0, 10, -4)) * off * p.CFrame.Rotation }):Play()
			table.insert(ps, p)
		end
	end
	self:play("fire", 0.6, 0.8)
	task.delay(0.34, function()
		burst(spot, rgb(255, 110, 40), 80, 95, 2.4)
		burst(spot, rgb(255, 230, 130), 40, 60, 1.5)
		local mark = self:_mesh("onifx", "Tomoe_N", CFrame.new(spot + Vector3.new(0, 2, -4.5)), 3)
		if mark then
			mark.Color = rgb(255, 80, 30)
			TweenService:Create(mark, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { Size = mark.Size * 4.5, CFrame = mark.CFrame * CFrame.Angles(0, 0, math.rad(110)), Transparency = 1 }):Play()
			Debris:AddItem(mark, 0.65)
		end
		for i = 1, 11 do
			local a = math.rad(20 + 140 * (i - 1) / 10 + math.random(-6, 6))
			local r = self:_mesh("onifx", i % 3 == 0 and "Slab" or "Rock", CFrame.new(spot) * CFrame.Angles(math.random() * 6, 0, math.random() * 6), 1 + math.random() * 1.6)
			if r then
				local d = 9 + math.random() * 11
				local top = spot + Vector3.new(math.cos(a) * d * 0.6, math.sin(a) * d, -1)
				TweenService:Create(r, TweenInfo.new(0.32, Enum.EasingStyle.Quad), { CFrame = CFrame.new(top) * CFrame.Angles(math.random() * 6, 0, math.random() * 6) }):Play()
				task.delay(0.32, function()
					TweenService:Create(r, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(spot + Vector3.new(math.cos(a) * d * 1.2, -12, -1)), Size = r.Size * 0.4 }):Play()
				end)
				Debris:AddItem(r, 0.78)
			end
		end
		self:play("bigBoom", 0.8, 1)
		self.shake = math.max(self.shake, 2.6)
		task.wait(0.55)
		for _, p in ps do
			TweenService:Create(p, TweenInfo.new(0.35), { Transparency = 1, Size = p.Size * 0.8 }):Play()
			Debris:AddItem(p, 0.4)
		end
	end)
end

-- ガチャの KO演出（はなび・メテオ・サンダー・時計・金棒）
-- たたかって いる 人の じゃまを しない：ぜんぶ キャラより 奥に 出し、画面の ゆれは KOした人と された人だけ（mine）
function FX:koSkin(kind: string, edge: Vector3, dir: Vector3, mine: boolean?)
	local spot = edge - dir * 10
	if mine == false then
		local real = self
		self = setmetatable({}, { __index = real, __newindex = function(_, k, v)
			if k ~= "shake" then
				real[k] = v
			end
		end }) :: any
	end
	if KoFX.play(self, kind, spot, mine ~= false) then
		return
	end
	spot += Vector3.new(0, 0, KoFX.BACK + 3)
	if kind == "clock" then
		self:_koClock(spot)
	elseif kind == "club" then
		self:_koClub(spot)
	elseif kind == "moon" then
		EvoFX.koMoon(spot)
		self:play("charge", 1.2, 0.6)
		task.delay(0.46, function()
			self:play("claw", 0.7, 1)
			self:play("bigBoom", 1.3, 0.7)
			self.shake = math.max(self.shake, 1.8)
		end)
	elseif kind == "fireworks" then
		local cols = { rgb(255, 80, 90), rgb(255, 220, 70), rgb(90, 200, 255), rgb(150, 255, 110), rgb(220, 120, 255) }
		for i = 1, 5 do
			task.delay(i * 0.16, function()
				local p = spot + Vector3.new(math.random(-14, 14), math.random(-4, 12), -3)
				local c = cols[(i - 1) % #cols + 1]
				local ring = part(Vector3.new(0.2, 1, 1), CFrame.new(p) * CFrame.Angles(0, math.rad(90), 0), c, Enum.PartType.Cylinder)
				ring.Material = Enum.Material.Neon
				ring.Transparency = 0.2
				ring.Parent = self.folder
				TweenService:Create(ring, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { Size = Vector3.new(0.2, 14, 14), Transparency = 1 }):Play()
				Debris:AddItem(ring, 0.7)
				burst(p, c, 40, 55, 1.4)
				self:play("boom", 1.3 + math.random() * 0.3, 0.45)
			end)
		end
	elseif kind == "meteor" then
		local from = spot + Vector3.new(-30, 60, -4)
		local m = part(Vector3.new(5, 5, 5), CFrame.new(from), rgb(255, 120, 40), Enum.PartType.Ball)
		m.Material = Enum.Material.Neon
		m.Parent = self.folder
		local core = part(Vector3.new(3.2, 3.2, 3.2), CFrame.new(from), rgb(255, 240, 180), Enum.PartType.Ball)
		core.Material = Enum.Material.Neon
		core.Parent = m
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = m, core
		w.Parent = m
		core.Anchored = false
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 2.4, 0)
		a0.Parent = m
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -2.4, 0)
		a1.Parent = m
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = 0.35
		tr.LightEmission = 1
		tr.Color = ColorSequence.new(rgb(255, 230, 120), rgb(255, 60, 30))
		tr.Transparency = NumberSequence.new(0, 1)
		tr.Parent = m
		local tw = TweenService:Create(m, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(spot) })
		tw:Play()
		self:play("fire", 0.7, 0.8)
		task.delay(0.45, function()
			m:Destroy()
			burst(spot, rgb(255, 140, 40), 70, 90, 2.4)
			burst(spot, rgb(255, 240, 160), 40, 60, 1.6)
			local sw = part(Vector3.new(0.3, 2, 2), CFrame.new(spot) * CFrame.Angles(0, math.rad(90), 0), rgb(255, 180, 80), Enum.PartType.Cylinder)
			sw.Material = Enum.Material.Neon
			sw.Transparency = 0.2
			sw.Parent = self.folder
			TweenService:Create(sw, TweenInfo.new(0.5), { Size = Vector3.new(0.3, 30, 30), Transparency = 1 }):Play()
			Debris:AddItem(sw, 0.6)
			self:play("bigBoom", 1, 0.8)
			self.shake = math.max(self.shake, 2)
		end)
	elseif kind == "thunder" then
		local top = spot + Vector3.new(0, 45, -2)
		local prev = top
		for i = 1, 6 do
			local nxt = top:Lerp(spot, i / 6) + (i < 6 and Vector3.new(math.random(-4, 4), 0, 0) or Vector3.zero)
			local len = (nxt - prev).Magnitude
			local seg = part(Vector3.new(len, 1.1, 1.1), CFrame.lookAt((prev + nxt) / 2, nxt) * CFrame.Angles(0, math.rad(90), 0), rgb(200, 230, 255), Enum.PartType.Block)
			seg.Material = Enum.Material.Neon
			seg.Parent = self.folder
			TweenService:Create(seg, TweenInfo.new(0.5), { Transparency = 1, Size = Vector3.new(len, 0.2, 0.2) }):Play()
			Debris:AddItem(seg, 0.55)
			prev = nxt
		end
		burst(spot, rgb(160, 210, 255), 60, 80, 2)
		local fl = part(Vector3.new(0.3, 8, 8), CFrame.new(spot) * CFrame.Angles(0, math.rad(90), 0), Color3.new(1, 1, 1), Enum.PartType.Cylinder)
		fl.Material = Enum.Material.Neon
		fl.Parent = self.folder
		TweenService:Create(fl, TweenInfo.new(0.35), { Size = Vector3.new(0.3, 26, 26), Transparency = 1 }):Play()
		Debris:AddItem(fl, 0.4)
		self:play("zap", 0.8, 1)
		self:play("bigBoom", 1.3, 0.6)
		self.shake = math.max(self.shake, 1.8)
	end
end

-- とびどうぐ
function FX:proj(info: any)
	if info.kind == "spawn" then
		local jc = JobConfig.get(info.job)
		local color = Theme.col(jc and jc.Color or rgb(255, 120, 40))
		local p = part(Vector3.new(info.r * 1.4, info.r * 1.4, info.r * 1.4), CFrame.new(info.pos), color, Enum.PartType.Ball)
		p.Transparency = 0.1
		p.Parent = self.folder
		local el = jc and jc.Elem
		if info.turn then -- ミラーが はね返した
			Heroine.reflect(info.pos + Theme.back(), info.vel.X >= 0 and 1 or -1)
			self:play("glass", 1.3, 0.8)
		end
		if Theme.now() == "onigiri" then
			self.projs[info.id] = { part = p, vel = info.vel, ends = os.clock() + info.life + 0.3, job = info.job, r = info.r, rice = true }
			RiceFX.proj(p, info)
			return
		end
		if el then
			p.Material = ({ rock = Enum.Material.Slate, ice = Enum.Material.Glass, goo = Enum.Material.Glass, wind = Enum.Material.ForceField, cosmic = Enum.Material.Neon })[el] or Enum.Material.Neon
			if el == "cosmic" then
				-- わく星：まわりに 光る わ ＋ 星の つぶ
				local ring = part(Vector3.new(0.1, info.r * 2.4, info.r * 2.4), p.CFrame * CFrame.Angles(0, 0, math.rad(70)), Color3.new(1, 1, 1), Enum.PartType.Cylinder)
				ring.Material = Enum.Material.Neon
				ring.Transparency = 0.35
				ring.Parent = p
				local w = Instance.new("WeldConstraint")
				w.Part0 = p
				w.Part1 = ring
				w.Parent = ring
				ring.Anchored = false
				ring.Massless = true
				local tr = Instance.new("Sparkles")
				tr.SparkleColor = Color3.fromRGB(255, 230, 150)
				tr.Parent = p
			end
			if el == "wind" or el == "ice" then
				p.Size = Vector3.new(info.r * 0.6, info.r * 1.8, info.r * 1.8)
				p.Shape = Enum.PartType.Block
			end
			local l = Instance.new("PointLight")
			l.Color = color
			l.Range = 10
			l.Parent = p
			self.projs[info.id] = { part = p, vel = info.vel, ends = os.clock() + info.life + 0.3, job = info.job, r = info.r }
			RichFX.proj(info.job, p, info)
			return
		end
		local fire = Instance.new("Fire")
		fire.Heat = 8
		fire.Size = info.r * 2.5
		fire.Color = color
		fire.SecondaryColor = Theme.col(rgb(255, 230, 90))
		fire.Parent = p
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 12
		light.Parent = p
		self.projs[info.id] = { part = p, vel = info.vel, ends = os.clock() + info.life + 0.3, job = info.job, r = info.r }
		RichFX.proj(info.job, p, info)
	else
		local pr = self.projs[info.id]
		if pr then
			self.projs[info.id] = nil
			if pr.rice then
				RiceFX.projEnd(pr.part.Position + Theme.back(), pr.r)
			elseif not RichFX.projEnd(pr.job, pr.part.Position + Theme.back(), pr.r) then
				burst(pr.part.Position, rgb(255, 160, 50), 14, 30, 1.2)
			end
			pr.part:Destroy()
		end
	end
end

function FX:_stepProjs(dt: number)
	local now = os.clock()
	for id, pr in self.projs do
		if now >= pr.ends then
			pr.part:Destroy()
			self.projs[id] = nil
		else
			pr.part.CFrame += pr.vel * dt
		end
	end
end

-- カメラの ゆれ（CameraController が よむ）
function FX:takeShake(dt: number): Vector3
	if self.shake <= 0.01 then
		self.shake = 0
		return Vector3.zero
	end
	local s = math.min(self.shake, 2)
	self.shake = math.max(0, s - dt * 7)
	if self.shakeOff then
		return Vector3.zero
	end
	-- なめらかな ゆれ（まいフレーム ランダムに とばない）。はばは ひかえめ、よこは さらに 小さく（よいにくい）
	local a = (s * s * 0.25 + s * 0.12) * 0.55
	local t = os.clock() * 18
	return Vector3.new(math.noise(t, 0.3) * a * 0.5, math.noise(0.7, t) * a, 0)
end

-- 進化アバター：わざを 出した 人の テーマ色で ぜんぶ えがく
do
	local function wrap(name: string, who: (...any) -> string?)
		local fn = (FX :: any)[name];
		(FX :: any)[name] = function(self, ...)
			return Theme.with(who(...), fn, self, ...)
		end
	end
	-- 当たった ときの 光も 強は 少し ゆっくり
	local swing0, hit0 = FX.swing, FX.hit
	local lights: { [any]: { BasePart } } = setmetatable({}, { __mode = "k" }) :: any
	FX.swing = function(self, pos, job, key, ...)
		local _, model = ...
		local mv = JobConfig.live(JobConfig.move(job, key), model)
		-- まえの わざの 光が のこって いたら すっと けす（かさなって 何の わざか わからなく ならない ように）
		local list = {}
		if model then
			local old = lights[model]
			if old then
				Theme.soften(old)
			end
			lights[model] = list
		end
		return Theme.owned(list, Theme.timed, mv and mv.T or 1, swing0, self, pos, job, key, ...)
	end
	FX.hit = function(self, info, ...)
		return Theme.timed(info.heavy and JobConfig.Slow.Hit or 1, hit0, self, info, ...)
	end
	local function first(m: any): string?
		return Theme.of(m)
	end
	for _, n in { "dash", "hop", "windStep", "starStep", "shadowTrail", "dashTrail", "chargeStart", "chargeEnd", "ultFreeze", "shed" } do
		wrap(n, first)
	end
	wrap("swing", function(_pos, _job, _key, _f, model)
		return Theme.of(model)
	end)
	local function byInfo(info: any): string?
		-- evo … true＝進化 / 文字＝シーズンの 限定アバター
		local n = if info.evo == true then info.job else info.evo
		return if n and Theme.MAIN[n] then n else nil
	end
	wrap("hit", byInfo)
	local shot: { [any]: string } = {}
	wrap("proj", function(info)
		if info.kind == "spawn" then
			local n = byInfo(info)
			shot[info.id] = n :: any
			return n
		end
		local n = shot[info.id]
		shot[info.id] = nil :: any
		return n
	end)
end

return FX
