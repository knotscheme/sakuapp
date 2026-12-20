--!strict
-- 演出：魔法の弾道・ぽふっと弾ける雲・敵のふちどり・スタンプ・効果音。
-- 6人同時でも重くならないように、弾道と弾けるエフェクトは使い回し（プール）＋上限つき。
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local WeaponConfig = require(Shared:WaitForChild("Config"):WaitForChild("WeaponConfig"))
local Snd = require(Shared:WaitForChild("Snd"))
local Img = require(Shared:WaitForChild("Img"))

local FX = {}
FX.__index = FX

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

function FX.new()
	local self = setmetatable({}, FX)
	local folder = Instance.new("Folder")
	folder.Name = "MagicFX"
	folder.Parent = workspace
	self.folder = folder
	self.volume = 0.7
	self.sfxGroup = Instance.new("SoundGroup")
	self.sfxGroup.Name = "SFX"
	self.sfxGroup.Parent = SoundService
	self.bgmGroup = Instance.new("SoundGroup")
	self.bgmGroup.Name = "BGM"
	self.bgmGroup.Parent = SoundService
	self.sounds = {}
	for k, s in Snd.Sfx do
		local snd = Instance.new("Sound")
		snd.Name = k
		snd.SoundId = s.id
		snd.Volume = s.vol
		snd.PlaybackSpeed = s.speed or 1
		snd.SoundGroup = self.sfxGroup
		snd.Parent = SoundService
		self.sounds[k] = snd
	end
	-- BGM：場面ごとに 曲のリスト。1曲おわったら つぎの曲（1曲だけならループ）
	self.bgm = {} :: { [string]: { Sound } }
	self.bgmIdx = {} :: { [string]: number }
	for k, list in Snd.Bgm do
		self.bgm[k] = {}
		for i, t in list do
			local snd = Instance.new("Sound")
			snd.Name = ("Bgm_%s_%d"):format(k, i)
			snd.SoundId = t.id
			snd.Volume = t.vol
			snd:SetAttribute("BaseVol", t.vol)
			snd.Looped = #list == 1
			snd.SoundGroup = self.bgmGroup
			snd.Parent = SoundService
			snd.Ended:Connect(function()
				if self.curBgm == k and self.curSound == snd then
					self:_startBgm(k, true)
				end
			end)
			self.bgm[k][i] = snd
		end
		self.bgmIdx[k] = math.random(1, #list)
	end
	self.curBgm = nil :: string?
	self.curSound = nil :: Sound?

	-- 弾道プール
	self.tracers = {}
	self.tracerIdx = 0
	for i = 1, GameConfig.Fx.MaxTracers do
		local p = Instance.new("Part")
		p.Name = "Tracer"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Shape = Enum.PartType.Cylinder
		p.Transparency = 1
		p.Size = Vector3.new(1, 0.25, 0.25)
		p.Parent = folder
		self.tracers[i] = p
	end
	-- ぽふっ（雲＋キラキラ）プール
	self.bursts = {}
	self.burstIdx = 0
	for i = 1, GameConfig.Fx.MaxBursts do
		local anchor = Instance.new("Part")
		anchor.Name = "Burst"
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.CanTouch = false
		anchor.Transparency = 1
		anchor.Size = Vector3.one * 0.2
		anchor.Parent = folder
		local att = Instance.new("Attachment")
		att.Parent = anchor
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = SPARKLE
		pe.Enabled = false
		pe.Lifetime = NumberRange.new(0.4, 0.8)
		pe.Speed = NumberRange.new(8, 16)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Drag = 4
		pe.LightEmission = 0.6
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0) })
		pe.Parent = att
		local puffs = {}
		for j = 1, 5 do
			local b = Instance.new("Part")
			b.Name = "Puff"
			b.Shape = Enum.PartType.Ball
			b.Anchored = true
			b.CanCollide = false
			b.CanQuery = false
			b.CanTouch = false
			b.CastShadow = false
			b.Material = Enum.Material.SmoothPlastic
			b.Transparency = 1
			b.Size = Vector3.one
			b.Parent = folder
			puffs[j] = b
		end
		self.bursts[i] = { anchor = anchor, pe = pe, puffs = puffs }
	end
	self.highlights = {} :: { [Player]: Highlight }
	-- ウルトラレアの光・ふちどりを 虹色に まわす
	local CollectionService = game:GetService("CollectionService")
	game:GetService("RunService").Heartbeat:Connect(function()
		local t = os.clock()
		for i, o in CollectionService:GetTagged("PP_Rainbow") do
			local c = Color3.fromHSV((t * 0.35 + i * 0.17) % 1, 0.45, 1)
			if o:IsA("PointLight") then
				o.Color = c
			elseif o:IsA("Highlight") then
				o.OutlineColor = c
			end
		end
		for _, l in CollectionService:GetTagged("PP_RainbowText") do
			if l:IsA("TextLabel") then
				l.TextColor3 = Color3.fromHSV((t * 0.3) % 1, 0.55, 1)
			end
		end
		-- ステージのアイテムを ふわふわ くるくる（見た目だけ・手元で）
		for _, m in CollectionService:GetTagged("PP_Pickup") do
			local orb = m:FindFirstChild("Orb") :: BasePart?
			if orb then
				local base = orb:GetAttribute("BaseY")
				if not base then
					base = orb.Position.Y
					orb:SetAttribute("BaseY", base)
				end
				local p = orb.Position
				orb.CFrame = CFrame.new(p.X, base + math.sin(t * 2.5) * 0.5, p.Z) * CFrame.Angles(0, t * 2, 0)
			end
		end
	end)
	self.revealUntil = {} :: { [Player]: number }
	return self
end

function FX:setVolume(v: number)
	self.volume = v
	self.sfxGroup.Volume = v
	self.bgmGroup.Volume = v
end

function FX:play(name: string, speedMul: number?)
	local s = self.sounds[name]
	if not s then
		return
	end
	if speedMul then
		local c = s:Clone()
		c.PlaybackSpeed = s.PlaybackSpeed * speedMul
		c.Parent = SoundService
		c:Play()
		Debris:AddItem(c, math.max(4, s.TimeLength / math.max(0.1, c.PlaybackSpeed) + 0.5))
	else
		s.TimePosition = 0
		s:Play()
	end
end

function FX:_startBgm(name: string, nextTrack: boolean)
	local list = self.bgm[name]
	if not list or #list == 0 then
		return
	end
	if nextTrack then
		self.bgmIdx[name] = self.bgmIdx[name] % #list + 1
	end
	local snd = list[self.bgmIdx[name]]
	self.curSound = snd
	local base = snd:GetAttribute("BaseVol") or 0.3
	snd.Volume = 0
	snd.TimePosition = 0
	snd:Play()
	TweenService:Create(snd, TweenInfo.new(1.2), { Volume = base }):Play()
end

-- いまの曲の はやさ（ボーナスタイムで少し速く）
function FX:setBgmSpeed(speed: number)
	local snd = self.curSound
	if snd then
		TweenService:Create(snd, TweenInfo.new(0.6), { PlaybackSpeed = speed }):Play()
	end
	for _, list in self.bgm do
		for _, s in list do
			if s ~= snd then
				s.PlaybackSpeed = 1
			end
		end
	end
end

-- 場面の曲に切りかえ（前の曲は ふわっと小さくして止める）
function FX:playBgm(name: string?)
	if self.curBgm == name then
		return
	end
	local old = self.curSound
	if old then
		local tw = TweenService:Create(old, TweenInfo.new(0.8), { Volume = 0 })
		tw:Play()
		tw.Completed:Connect(function()
			if self.curSound ~= old then
				old:Stop()
			end
		end)
	end
	self.curBgm = name
	self.curSound = nil
	if old then
		task.delay(0.9, function()
			if self.curSound ~= old then
				old.PlaybackSpeed = 1
			end
		end)
	end
	if name then
		self:_startBgm(name, old ~= nil)
	end
end

-- 魔法の弾道（from → to）。武器の色で、少し太めのキラッとした線。
function FX:shot(weaponId: string, from: Vector3, to: Vector3)
	local w = WeaponConfig.get(weaponId)
	local colors = w and w.Colors or { Color3.new(1, 0.6, 0.8) }
	self.tracerIdx = self.tracerIdx % #self.tracers + 1
	local p = self.tracers[self.tracerIdx]
	local len = (to - from).Magnitude
	if len < 0.5 then
		return
	end
	local thick = (w and w.Pellets > 1) and 0.18 or 0.32
	if w and w.VfxPreset == "Moon" then
		thick = 0.22
	elseif w and (w.VfxPreset == "Bell" or w.VfxPreset == "Unicorn") then
		thick = 0.45
	end
	p.Size = Vector3.new(len, thick, thick)
	p.CFrame = CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.rad(90), 0)
	p.Color = colors[1]
	if w and w.VfxPreset == "Rainbow" then
		p.Color = Color3.fromHSV((os.clock() * 1.5) % 1, 0.55, 1)
	end
	p.Transparency = 0.05
	TweenService:Create(p, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1, Size = Vector3.new(len, 0.05, 0.05) }):Play()
end

-- ぽふっ（命中）: 小さな雲とキラキラ。big=true は KO の大きな雲
function FX:burst(pos: Vector3, colors: { Color3 }?, big: boolean?)
	self.burstIdx = self.burstIdx % #self.bursts + 1
	local b = self.bursts[self.burstIdx]
	b.anchor.Position = pos
	local cols = colors or { Color3.fromRGB(255, 180, 220), Color3.fromRGB(255, 240, 150) }
	b.pe.Color = ColorSequence.new(cols[1], cols[2] or cols[1])
	b.pe:Emit(big and 40 or 10)
	local scale = big and 2.6 or 1
	local puffCols = { Color3.new(1, 1, 1), Color3.fromRGB(255, 220, 240), Color3.fromRGB(235, 220, 255), Color3.fromRGB(220, 245, 255), cols[1] }
	for j, p in b.puffs do
		local off = Vector3.new(math.random() - 0.5, math.random() * 0.6 - 0.2, math.random() - 0.5) * 2.2 * scale
		p.Position = pos + off
		p.Size = Vector3.one * 0.6 * scale
		p.Color = puffCols[j]
		p.Transparency = 0.1
		TweenService:Create(p, TweenInfo.new(big and 0.6 or 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.one * (big and 4.5 or 1.8) * (0.8 + math.random() * 0.4),
			Transparency = 1,
			Position = p.Position + off * 0.6 + Vector3.new(0, big and 2 or 0.6, 0),
		}):Play()
	end
end

---------------------------------------------------------------- 奥義の演出（みんなに見える）
local function fxPart(folder: Instance, shape: Enum.PartType, size: Vector3, cf: CFrame, color: Color3, tr: number): Part
	local p = Instance.new("Part")
	p.Shape = shape
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Transparency = tr
	p.Parent = folder
	return p
end

local function rainbow(i: number): Color3
	return Color3.fromHSV(((os.clock() * 0.8) + i * 0.13) % 1, 0.5, 1)
end

-- おうぎの持ち主のまわりに しばらく ついている演出（バリア・虹オーラ）
function FX:_aura(plr: Player?, kind: string, secs: number, colors: { Color3 })
	local char = plr and plr.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	if kind == "Shield" then
		local b = fxPart(self.folder, Enum.PartType.Ball, Vector3.one * 7.5, root.CFrame, Color3.fromRGB(170, 230, 255), 0.6)
		b.Material = Enum.Material.ForceField
		local w = Instance.new("WeldConstraint")
		b.Anchored = false
		b.Massless = true
		w.Part0 = root
		w.Part1 = b
		w.Parent = b
		b.Parent = char
		Debris:AddItem(b, secs)
	else
		local a = Instance.new("Attachment")
		a.Parent = root
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = SPARKLE
		pe.LightEmission = 1
		pe.Rate = 40
		pe.Lifetime = NumberRange.new(0.5, 0.9)
		pe.Speed = NumberRange.new(2, 5)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0) })
		pe.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 180)),
			ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 230, 90)),
			ColorSequenceKeypoint.new(0.66, Color3.fromRGB(120, 230, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 140, 255)),
		})
		pe.Parent = a
		Debris:AddItem(a, secs)
	end
end

-- 画面ゆれ（強さ・秒）。カメラ処理のあとに ずらす
function FX:shake(power: number, secs: number)
	self.shakeUntil = os.clock() + secs
	self.shakePower = math.max(self.shakePower or 0, power)
	if not self.shakeBound then
		self.shakeBound = true
		game:GetService("RunService"):BindToRenderStep("PP_Shake", Enum.RenderPriority.Camera.Value + 5, function()
			local left = (self.shakeUntil or 0) - os.clock()
			if left <= 0 then
				self.shakePower = 0
				return
			end
			local p = (self.shakePower or 0) * math.clamp(left / 0.4, 0, 1)
			local cam = workspace.CurrentCamera
			cam.CFrame = cam.CFrame * CFrame.Angles((math.random() - 0.5) * p * 0.02, (math.random() - 0.5) * p * 0.02, (math.random() - 0.5) * p * 0.01)
		end)
	end
end

-- ズームのパンチ（ぐっと広がって もどる）
function FX:fovPunch(add: number)
	local cam = workspace.CurrentCamera
	local base = self.baseFov or cam.FieldOfView
	self.baseFov = base
	cam.FieldOfView = base + add
	TweenService:Create(cam, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = base }):Play()
end

-- その場で 一瞬だけ 強く光る
function FX:_flashLight(pos: Vector3, color: Color3, range: number, secs: number)
	local a = fxPart(self.folder, Enum.PartType.Ball, Vector3.one * 0.2, CFrame.new(pos), color, 1)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = 6
	l.Shadows = false
	l.Parent = a
	TweenService:Create(l, TweenInfo.new(secs), { Brightness = 0 }):Play()
	Debris:AddItem(a, secs + 0.1)
end

-- キラキラを どばっと
function FX:_spray(pos: Vector3, color: ColorSequence, count: number, speed: number, size: number)
	local a = fxPart(self.folder, Enum.PartType.Ball, Vector3.one * 0.2, CFrame.new(pos), Color3.new(1, 1, 1), 1)
	local att = Instance.new("Attachment")
	att.Parent = a
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = SPARKLE
	pe.Enabled = false
	pe.LightEmission = 1
	pe.Lifetime = NumberRange.new(0.6, 1.3)
	pe.Speed = NumberRange.new(speed * 0.5, speed)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Drag = 3
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-200, 200)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	pe.Color = color
	pe.Parent = att
	pe:Emit(count)
	Debris:AddItem(a, 1.6)
end

-- ひろがる 光の輪（地面と平行）
function FX:_ring(pos: Vector3, color: Color3, toSize: number, secs: number, delay: number?)
	task.delay(delay or 0, function()
		local ring = fxPart(self.folder, Enum.PartType.Cylinder, Vector3.new(0.5, 2, 2), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, 0.05)
		TweenService:Create(ring, TweenInfo.new(secs, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = Vector3.new(0.15, toSize, toSize), Transparency = 1 }):Play()
		Debris:AddItem(ring, secs + 0.1)
	end)
end

-- 光の柱
function FX:_pillar(pos: Vector3, color: Color3, w: number, h: number, secs: number)
	local p = fxPart(self.folder, Enum.PartType.Cylinder, Vector3.new(h, w, w), CFrame.new(pos + Vector3.new(0, h / 2 - 3, 0)) * CFrame.Angles(0, 0, math.rad(90)), color, 0.2)
	TweenService:Create(p, TweenInfo.new(secs, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = Vector3.new(h, w * 0.1, w * 0.1), Transparency = 1 }):Play()
	Debris:AddItem(p, secs + 0.1)
end

local RAINBOW_SEQ = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 180)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 210, 90)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(130, 235, 170)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(120, 200, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 140, 255)),
})

function FX:special(s: any)
	local w = WeaponConfig.get(s.w)
	local cols = w and w.Colors or { Color3.fromRGB(255, 150, 200), Color3.new(1, 1, 1) }
	local c1, c2 = cols[1], cols[2] or Color3.new(1, 1, 1)
	local isRainbow = w and (w.VfxPreset == "Unicorn" or w.VfxPreset == "Rainbow")
	local seq = isRainbow and RAINBOW_SEQ or ColorSequence.new(c1, c2)
	local caster = Players:GetPlayerByUserId(s.u)
	local mine = caster == Players.LocalPlayer
	local from: Vector3 = s.o
	local char = caster and caster.Character
	local wand = char and char:FindFirstChild("HeldWand") :: Model?
	if wand and not mine then
		from = (wand:GetBoundingBox()).Position
	end
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local SND = { Fan = "special", Beam = "special", Blast = "boom", Nova = "boom", Shield = "shield", Frenzy = "fanfare" }
	self:play(SND[s.k] or "special")
	self:play("legend")
	-- つかった人の足もと：魔法の輪＋光の柱（だれが撃ったか 一目でわかる）
	if root then
		local feet = root.Position - Vector3.new(0, 2.8, 0)
		self:_ring(feet, c1, 16, 0.7)
		self:_ring(feet, c2, 10, 0.6, 0.1)
		self:_pillar(root.Position, c1, 5, 28, 0.8)
		self:_spray(root.Position, seq, 40, 14, 0.9)
	end
	-- 近くにいる人の画面も ゆれる
	local cam = workspace.CurrentCamera
	local dist = (cam.CFrame.Position - (typeof(s.e) == "Vector3" and s.e or from)).Magnitude
	local near = math.clamp(1 - dist / 70, 0, 1)
	if mine then
		self:shake(1.6, 0.45)
		self:fovPunch(12)
	elseif near > 0 then
		self:shake(1.2 * near, 0.35)
	end

	if s.k == "Fan" then
		self:play("boom", 1.3)
		for i, e in s.e or {} do
			task.delay(i * 0.025, function()
				local h = fxPart(self.folder, Enum.PartType.Ball, Vector3.one * 2.2, CFrame.new(from), i % 2 == 0 and c1 or c2, 0)
				local trail = fxPart(self.folder, Enum.PartType.Ball, Vector3.one * 3.4, CFrame.new(from), c1, 0.6)
				local dur = math.clamp((e - from).Magnitude / 140, 0.12, 0.45)
				TweenService:Create(h, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = e }):Play()
				TweenService:Create(trail, TweenInfo.new(dur * 1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = e, Transparency = 1, Size = Vector3.one * 1 }):Play()
				self:shot(s.w, from, e)
				task.delay(dur, function()
					self:burst(e, cols, i % 3 == 1)
					self:_spray(e, seq, 12, 10, 0.7)
					TweenService:Create(h, TweenInfo.new(0.25), { Size = Vector3.one * 6, Transparency = 1 }):Play()
				end)
				Debris:AddItem(h, dur + 0.3)
				Debris:AddItem(trail, dur * 1.2 + 0.1)
			end)
		end
	elseif s.k == "Beam" then
		local to: Vector3 = s.e
		local len = (to - from).Magnitude
		local r = (s.r or 3) * 2
		local look = CFrame.lookAt((from + to) / 2, to)
		local cf = look * CFrame.Angles(0, math.rad(90), 0)
		-- ためる：手元に光が あつまる
		self:_spray(from, seq, 30, 6, 1)
		self:_flashLight(from, c1, 30, 0.8)
		local core = fxPart(self.folder, Enum.PartType.Cylinder, Vector3.new(len, r * 0.5, r * 0.5), cf, Color3.new(1, 1, 1), 0)
		local outer = fxPart(self.folder, Enum.PartType.Cylinder, Vector3.new(len, r, r), cf, c1, 0.25)
		local halo = fxPart(self.folder, Enum.PartType.Cylinder, Vector3.new(len, r * 1.8, r * 1.8), cf, c2, 0.75)
		if isRainbow then
			task.spawn(function()
				for i = 1, 40 do
					if not outer.Parent then
						break
					end
					outer.Color = rainbow(i)
					halo.Color = rainbow(i + 3)
					task.wait(0.03)
				end
			end)
		end
		-- うずまく 輪っかが ビームにそって 走る
		local n = math.clamp(math.floor(len / 12), 4, 16)
		for i = 1, n do
			local pos = from + (to - from) * (i / n)
			task.delay(i * 0.02, function()
				local ring = fxPart(self.folder, Enum.PartType.Cylinder, Vector3.new(0.4, r * 1.3, r * 1.3), CFrame.lookAt(pos, to) * CFrame.Angles(0, math.rad(90), 0), i % 2 == 0 and c1 or c2, 0.1)
				TweenService:Create(ring, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.1, r * 3, r * 3), Transparency = 1 }):Play()
				Debris:AddItem(ring, 0.6)
				if i % 3 == 0 then
					self:_spray(pos, seq, 8, 8, 0.8)
				end
			end)
		end
		TweenService:Create(core, TweenInfo.new(1.0, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Size = Vector3.new(len, 0.1, 0.1) }):Play()
		TweenService:Create(outer, TweenInfo.new(1.0, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Size = Vector3.new(len, r * 0.3, r * 0.3) }):Play()
		TweenService:Create(halo, TweenInfo.new(0.7), { Transparency = 1, Size = Vector3.new(len, r * 3, r * 3) }):Play()
		Debris:AddItem(core, 1.05)
		Debris:AddItem(outer, 1.05)
		Debris:AddItem(halo, 0.75)
		self:burst(to, cols, true)
		self:_spray(to, seq, 60, 20, 1.2)
		self:_flashLight(to, c1, 40, 0.8)
		self:_ring(to, c1, r * 5, 0.6)
	elseif s.k == "Blast" or s.k == "Nova" then
		local c: Vector3 = s.e
		local rad = s.r or 15
		local function explode()
			self:play("boom")
			self:_flashLight(c, c1, rad * 3, 1)
			local ball = fxPart(self.folder, Enum.PartType.Ball, Vector3.one * 2, CFrame.new(c), Color3.new(1, 1, 1), 0)
			local ball2 = fxPart(self.folder, Enum.PartType.Ball, Vector3.one * 2, CFrame.new(c), c1, 0.3)
			TweenService:Create(ball, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.one * rad * 1.2, Transparency = 1 }):Play()
			TweenService:Create(ball2, TweenInfo.new(0.7, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = Vector3.one * rad * 2.2, Transparency = 1 }):Play()
			Debris:AddItem(ball, 0.4)
			Debris:AddItem(ball2, 0.75)
			-- 3重の しょうげきは
			self:_ring(c, c1, rad * 2.4, 0.7)
			self:_ring(c, c2, rad * 1.8, 0.6, 0.12)
			self:_ring(c, Color3.new(1, 1, 1), rad * 2.8, 0.8, 0.24)
			self:_pillar(c, c2, rad * 0.6, 40, 0.7)
			self:_spray(c, seq, 90, 30, 1.4)
			for i = 1, 6 do
				local a = i * math.pi / 3
				self:burst(c + Vector3.new(math.cos(a), 0.3, math.sin(a)) * rad * 0.6, cols, i % 2 == 0)
			end
		end
		if s.k == "Blast" then
			-- キャンディが とんでいって ドカン
			local candy = fxPart(self.folder, Enum.PartType.Ball, Vector3.one * 3, CFrame.new(from), c1, 0)
			local dur = math.clamp((c - from).Magnitude / 90, 0.15, 0.6)
			local mid = (from + c) / 2 + Vector3.new(0, (c - from).Magnitude * 0.25, 0)
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < dur do
					local t = (os.clock() - t0) / dur
					local p = from:Lerp(mid, t):Lerp(mid:Lerp(c, t), t)
					candy.CFrame = CFrame.new(p) * CFrame.Angles(t * 12, t * 8, 0)
					task.wait()
				end
				candy:Destroy()
				explode()
			end)
		else
			explode()
		end
	elseif s.k == "Shield" or s.k == "Frenzy" then
		self:_aura(caster, s.k, s.secs or 5, cols)
		if root then
			self:burst(root.Position, cols, true)
			self:_spray(root.Position, s.k == "Frenzy" and RAINBOW_SEQ or seq, 80, 18, 1.2)
			self:_flashLight(root.Position, c1, 30, 1)
			self:_ring(root.Position - Vector3.new(0, 2.8, 0), Color3.new(1, 1, 1), 24, 0.8, 0.15)
		end
	end
end

-- 敵のふちどり。reveal=true の相手（自分を撃った人）は壁ごしでも見える
function FX:setEnemies(list: { Player }, color: Color3?)
	local keep = {}
	for _, plr in list do
		keep[plr] = true
		local char = plr.Character
		local h = self.highlights[plr]
		if char and (not h or h.Parent ~= char) then
			if h then
				h:Destroy()
			end
			h = Instance.new("Highlight")
			h.FillTransparency = 1
			h.OutlineColor = color or Color3.fromRGB(255, 90, 160)
			h.OutlineTransparency = 0.1
			h.DepthMode = Enum.HighlightDepthMode.Occluded
			h.Parent = char
			self.highlights[plr] = h
		end
	end
	for plr, h in self.highlights do
		if not keep[plr] then
			h:Destroy()
			self.highlights[plr] = nil
		end
	end
end

-- なかまは かべの向こうでも 見える（チームの色）
function FX:setAllies(list: { Player }, color: Color3?)
	self.allyHl = self.allyHl or {}
	local keep = {}
	for _, plr in list do
		keep[plr] = true
		local char = plr.Character
		local h = self.allyHl[plr]
		if char and (not h or h.Parent ~= char) then
			if h then
				h:Destroy()
			end
			h = Instance.new("Highlight")
			h.FillColor = color or Color3.fromRGB(90, 190, 245)
			h.FillTransparency = 0.75
			h.OutlineColor = color or Color3.fromRGB(90, 190, 245)
			h.OutlineTransparency = 0
			h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			h.Parent = char
			self.allyHl[plr] = h
		end
	end
	for plr, h in self.allyHl do
		if not keep[plr] then
			h:Destroy()
			self.allyHl[plr] = nil
		end
	end
end

function FX:reveal(plr: Player?)
	if not plr then
		return
	end
	local h = self.highlights[plr]
	if not h then
		return
	end
	local untilT = os.clock() + GameConfig.Combat.RevealTime
	self.revealUntil[plr] = untilT
	h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	h.FillColor = Color3.fromRGB(255, 120, 180)
	h.FillTransparency = 0.7
	task.delay(GameConfig.Combat.RevealTime, function()
		if self.revealUntil[plr] == untilT and h.Parent then
			h.DepthMode = Enum.HighlightDepthMode.Occluded
			h.FillTransparency = 1
		end
	end)
end

function FX:clearEnemies()
	self:setEnemies({})
	self:setAllies({})
end

-- スタンプ（頭の上にふきだし）
function FX:stamp(plr: Player, text: string, image: string?)
	local char = plr.Character
	local head = char and char:FindFirstChild("Head")
	if not head then
		return
	end
	local old = head:FindFirstChild("StampBB")
	if old then
		old:Destroy()
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "StampBB"
	bb.Size = UDim2.fromOffset(130, 150)
	bb.StudsOffset = Vector3.new(0, 4, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 120
	bb.Parent = head
	local box = Instance.new("Frame")
	box.Size = UDim2.fromScale(1, 1)
	box.BackgroundTransparency = 1
	box.Parent = bb
	local sc = Instance.new("UIScale")
	sc.Scale = 0.2
	sc.Parent = box
	if image and image ~= "" then
		local im = Instance.new("ImageLabel")
		im.Size = UDim2.fromOffset(130, 130)
		im.BackgroundTransparency = 1
		im.Image = image
		im.Parent = box
	end
	local f = Instance.new("TextLabel")
	f.Size = UDim2.fromOffset(130, 30)
	f.Position = UDim2.fromOffset(0, image and 118 or 50)
	f.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	f.Text = text
	f.Font = Enum.Font.FredokaOne
	f.TextScaled = true
	f.TextColor3 = Color3.fromRGB(230, 70, 140)
	f.Parent = box
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = Color3.fromRGB(255, 140, 190)
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = f
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.PaddingTop = UDim.new(0, 3)
	pad.PaddingBottom = UDim.new(0, 3)
	pad.Parent = f
	TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	self:play("stamp")
	Debris:AddItem(bb, 3)
end

return FX
