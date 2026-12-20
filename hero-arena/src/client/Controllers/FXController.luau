--!strict
-- 音と 演出（わざの 光、当たった時の 火花、KO の 光の柱、とびどうぐ）
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local Snd = require(Shared:WaitForChild("Snd"))
local MoveFX = require(script.Parent:WaitForChild("MoveFX"))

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
	RunService.Heartbeat:Connect(function(dt)
		self:_stepProjs(dt)
	end)
	return self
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

function FX:playBgm(name: string)
	if self.bgmName == name then
		return
	end
	self.bgmName = name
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
	p.Color = color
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
	em.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	em.LightEmission = 1
	em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	em.Speed = NumberRange.new(speed * 0.5, speed)
	em.Lifetime = NumberRange.new(0.2, 0.45)
	em.SpreadAngle = Vector2.new(180, 180)
	em.Rate = 0
	em.Drag = 4
	em.Parent = p
	em:Emit(n)
	Debris:AddItem(p, 1)
end

-- わざの 見た目（タイプごと）
function FX:swing(rootPos: Vector3, job: string, key: string, facing: number, model: Model?)
	local mv = JobConfig.move(job, key)
	local jc = JobConfig.get(job)
	if not mv or not jc then
		return
	end
	local delayT = mv.Startup
	local fxName = mv.Fx
	local isUlt = key == "ult"
	local elem = jc.Elem
	-- 音
	if elem and not isUlt then
		local snd = ({ goo = "punchSwing", zap = "zap", vine = "claw", ice = "claw", rock = "punchSwing", wind = "swing" })[elem] or "swing"
		task.delay(delayT * 0.6, function()
			self:play(snd, 0.9 + math.random() * 0.2, 0.8)
			if mv.Heavy and elem == "rock" then
				self:play("boom", 1.2, 0.5)
			end
		end)
	elseif isUlt then
		self:play("charge", 1, 1)
		task.delay(delayT * 0.9, function()
			local u = ({ magnet = "zap", beast = "claw", zap = "zap", vine = "claw", ice = "claw", wind = "swing", goo = "punchSwing", rock = "boom" })[elem or job] or "fire"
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
	if isUlt then
		MoveFX.charge(model, jc.Color, delayT)
		self.shake = math.max(self.shake, 0.4)
	end
	task.delay(delayT, function()
		-- 前に つっこむ わざは 今の いちで 出す
		local root = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
		local base = (root and (mv.Lunge or mv.SelfVel)) and root.Position or rootPos
		local hit = mv.Hit or { X = 2, Y = 0.5, R = 2 }
		local c = base + Vector3.new(hit.X * facing, hit.Y, 1)
		if isUlt then
			if elem then
				MoveFX.elem(elem, c, base, facing, hit.R, 3)
			else
				MoveFX.ult(fxName, c, base, facing, hit.R)
			end
			self.shake = math.max(self.shake, 1.6)
		else
			if elem then
				if not mv.Proj then
					MoveFX.elem(elem, c, base, facing, hit.R, mv.Heavy and 1.5 or 1)
				end
			else
				MoveFX.normal(fxName, c, base, facing, hit.R, mv)
			end
			-- 3だんめ（しめ）は 画面も ゆれる
			if key == "side" then
				self.shake = math.max(self.shake, 0.6)
			elseif key == "attack3" or key == "special3" then
				self.shake = math.max(self.shake, key == "special3" and 0.9 or 0.45)
			end
		end
	end)
end

-- 当たった
-- 奥義の 時間停止（オーラ）
function FX:ultFreeze(model: Model?, job: string, dur: number)
	local jc = JobConfig.get(job)
	local col = jc and jc.Color or Color3.new(1, 1, 0.5)
	MoveFX.ultAura(model, col, dur)
	self:play("charge", 1.1, 1)
	self:play("bigBoom", 1.6, 0.35)
	self.shake = math.max(self.shake, 0.25)
end

function FX:hit(info: any, isMe: boolean)
	local pos: Vector3 = info.pos
	local heavy = info.heavy == true
	local jc = JobConfig.get(info.job)
	local color = jc and jc.Color or Color3.new(1, 1, 1)
	burst(pos, heavy and rgb(255, 230, 90) or color, heavy and 40 or 18, heavy and 60 or 35, heavy and 1.6 or 1)
	-- ほしがたの 光
	local flash = part(Vector3.new(0.2, 3, 3), CFrame.new(pos + Vector3.new(0, 0, 1)) * CFrame.Angles(0, math.rad(90), 0), Color3.new(1, 1, 1), Enum.PartType.Cylinder)
	flash.Transparency = 0.1
	flash.Parent = self.folder
	TweenService:Create(flash, TweenInfo.new(0.16), { Size = Vector3.new(0.2, heavy and 9 or 5, heavy and 9 or 5), Transparency = 1 }):Play()
	Debris:AddItem(flash, 0.3)
	local hj = JobConfig.get(info.job)
	MoveFX.hit(hj and hj.Elem or info.job, pos, heavy)
	if heavy then
		self:comic(pos, info.job)
	end
	if info.pct then
		self:pctPop(pos, info.pct, heavy)
	end
	if info.fx == "fireball" then
		self:play("fireHit")
	else
		self:play(heavy and "heavy" or "hit", 0.95 + math.random() * 0.15)
	end
	self.shake = math.max(self.shake, math.clamp((info.power or 30) / 160, 0.15, 1.2) * (isMe and 1.3 or 1))
end

-- アメコミの 文字（BAM! など）
local WORDS = {
	beast = { "SLASH!", "RIP!", "GRAAH!" },
	flame = { "BOOM!", "FWOOSH!", "KABOOM!" },
	magnet = { "ZAP!", "KZZT!", "BZZT!" },
}
function FX:comic(pos: Vector3, job: string?)
	local list = WORDS[job or ""] or { "BAM!", "POW!", "WHAM!" }
	local anchor = part(Vector3.new(0.2, 0.2, 0.2), CFrame.new(pos + Vector3.new(math.random(-2, 2), 3, 2)), Color3.new(1, 1, 1))
	anchor.Transparency = 1
	anchor.Parent = self.folder
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(200, 90)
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

-- あたった 人の ％を ポンと 出す
function FX:pctPop(pos: Vector3, pct: number, heavy: boolean)
	local anchor = part(Vector3.new(0.2, 0.2, 0.2), CFrame.new(pos + Vector3.new(0, 2, 2)), Color3.new(1, 1, 1))
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.Parent = self.folder
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(120, 50)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Adornee = anchor
	bb.Parent = anchor
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.Bangers
	t.TextScaled = true
	t.Text = ("%d%%"):format(math.floor(pct))
	local k = math.clamp(pct / 150, 0, 1)
	t.TextColor3 = Color3.new(1, 1, 1):Lerp(rgb(255, 60, 40), k)
	t.Parent = bb
	local st = Instance.new("UIStroke")
	st.Thickness = 2.5
	st.Color = rgb(20, 10, 30)
	st.Parent = t
	local up = heavy and 5 or 3.5
	TweenService:Create(anchor, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = anchor.CFrame + Vector3.new(0, up, 0) }):Play()
	task.delay(0.4, function()
		TweenService:Create(t, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
		TweenService:Create(st, TweenInfo.new(0.3), { Transparency = 1 }):Play()
	end)
	Debris:AddItem(anchor, 0.9)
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
	self:play("ko")
	self:play("boom", 1, 0.7)
	task.delay(0.15, function()
		self:play("cheer", 1, 0.8)
	end)
	self.shake = math.max(self.shake, 1.4)
end

-- とびどうぐ
function FX:proj(info: any)
	if info.kind == "spawn" then
		local jc = JobConfig.get(info.job)
		local color = jc and jc.Color or rgb(255, 120, 40)
		local p = part(Vector3.new(info.r * 1.4, info.r * 1.4, info.r * 1.4), CFrame.new(info.pos), color, Enum.PartType.Ball)
		p.Transparency = 0.1
		p.Parent = self.folder
		local el = jc and jc.Elem
		if el then
			p.Material = ({ rock = Enum.Material.Slate, ice = Enum.Material.Glass, goo = Enum.Material.Glass, wind = Enum.Material.ForceField })[el] or Enum.Material.Neon
			if el == "wind" or el == "ice" then
				p.Size = Vector3.new(info.r * 0.6, info.r * 1.8, info.r * 1.8)
				p.Shape = Enum.PartType.Block
			end
			local l = Instance.new("PointLight")
			l.Color = color
			l.Range = 10
			l.Parent = p
			self.projs[info.id] = { part = p, vel = info.vel, ends = os.clock() + info.life + 0.3 }
			return
		end
		local fire = Instance.new("Fire")
		fire.Heat = 8
		fire.Size = info.r * 2.5
		fire.Color = color
		fire.SecondaryColor = rgb(255, 230, 90)
		fire.Parent = p
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 12
		light.Parent = p
		self.projs[info.id] = { part = p, vel = info.vel, ends = os.clock() + info.life + 0.3 }
	else
		local pr = self.projs[info.id]
		if pr then
			self.projs[info.id] = nil
			burst(pr.part.Position, rgb(255, 160, 50), 14, 30, 1.2)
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
	local s = self.shake
	self.shake = math.max(0, s - dt * 4)
	return Vector3.new((math.random() - 0.5) * s, (math.random() - 0.5) * s, 0)
end

return FX
