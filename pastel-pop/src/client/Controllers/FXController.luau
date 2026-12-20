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

function FX:special(s: any)
	local w = WeaponConfig.get(s.w)
	local cols = w and w.Colors or { Color3.fromRGB(255, 150, 200), Color3.new(1, 1, 1) }
	local caster = Players:GetPlayerByUserId(s.u)
	local from: Vector3 = s.o
	local char = caster and caster.Character
	local wand = char and char:FindFirstChild("HeldWand") :: Model?
	if wand and caster ~= Players.LocalPlayer then
		from = (wand:GetBoundingBox()).Position
	end
	local SND = { Fan = "special", Beam = "special", Blast = "boom", Nova = "boom", Shield = "shield", Frenzy = "fanfare" }
	self:play(SND[s.k] or "special")
	if s.k == "Blast" or s.k == "Nova" then
		self:play("legend")
	end
	if s.k == "Fan" then
		for i, e in s.e or {} do
			self:shot(s.w, from, e)
			if i % 2 == 1 then
				self:burst(e, cols, false)
			end
			local h = fxPart(self.folder, Enum.PartType.Ball, Vector3.one * 1.2, CFrame.new(from), cols[1], 0.1)
			TweenService:Create(h, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = e, Transparency = 0.6 }):Play()
			Debris:AddItem(h, 0.4)
		end
	elseif s.k == "Beam" then
		local to: Vector3 = s.e
		local len = (to - from).Magnitude
		local r = (s.r or 3) * 2
		local cf = CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.rad(90), 0)
		local core = fxPart(self.folder, Enum.PartType.Cylinder, Vector3.new(len, r * 0.45, r * 0.45), cf, Color3.new(1, 1, 1), 0)
		local outer = fxPart(self.folder, Enum.PartType.Cylinder, Vector3.new(len, r, r), cf, cols[1], 0.35)
		if w and (w.VfxPreset == "Unicorn" or w.VfxPreset == "Rainbow") then
			task.spawn(function()
				for i = 1, 20 do
					if not outer.Parent then
						break
					end
					outer.Color = rainbow(i)
					task.wait(0.03)
				end
			end)
		end
		TweenService:Create(core, TweenInfo.new(0.7), { Transparency = 1, Size = Vector3.new(len, 0.1, 0.1) }):Play()
		TweenService:Create(outer, TweenInfo.new(0.7), { Transparency = 1, Size = Vector3.new(len, r * 1.6, r * 1.6) }):Play()
		Debris:AddItem(core, 0.75)
		Debris:AddItem(outer, 0.75)
		self:burst(to, cols, true)
	elseif s.k == "Blast" or s.k == "Nova" then
		local c: Vector3 = s.e
		local rad = s.r or 15
		local ball = fxPart(self.folder, Enum.PartType.Ball, Vector3.one * 2, CFrame.new(c), cols[1], 0.2)
		local ring = fxPart(self.folder, Enum.PartType.Cylinder, Vector3.new(0.4, 2, 2), CFrame.new(c) * CFrame.Angles(0, 0, math.rad(90)), cols[2] or Color3.new(1, 1, 1), 0.1)
		TweenService:Create(ball, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.one * rad * 2, Transparency = 1 }):Play()
		TweenService:Create(ring, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.4, rad * 2.2, rad * 2.2), Transparency = 1 }):Play()
		Debris:AddItem(ball, 0.6)
		Debris:AddItem(ring, 0.75)
		if s.k == "Blast" then
			self:shot(s.w, from, c)
		end
		for i = 1, 4 do
			local a = i * math.pi / 2
			self:burst(c + Vector3.new(math.cos(a), 0.3, math.sin(a)) * rad * 0.5, cols, i == 1)
		end
	elseif s.k == "Shield" or s.k == "Frenzy" then
		self:_aura(caster, s.k, s.secs or 5, cols)
		if char and char:FindFirstChild("HumanoidRootPart") then
			self:burst((char.HumanoidRootPart :: BasePart).Position, cols, true)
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
