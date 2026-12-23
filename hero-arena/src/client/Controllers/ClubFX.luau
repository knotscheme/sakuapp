--!strict
-- クラブタイム（コイン・ダイヤの 雨の あいだ、ロビーが クラブに なる）
-- おわる 時こくは workspace の HA_ClubEnd（サーバー時間）。ロビーに いる 人だけに 見える
-- 光は ゆっくり 色が うつる だけ（つよい 点めつは しない）
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Lighting = game:GetService("Lighting")
local StageConfig = require(Shared:WaitForChild("Config"):WaitForChild("StageConfig"))

local ClubFX = {}
ClubFX.BPM = 128

local C = StageConfig.LobbyCenter
local HUES = { 0.83, 0.55, 0.08, 0.38, 0.72, 0.95 }
local set: any = nil

function ClubFX.left(): number
	local e = workspace:GetAttribute("HA_ClubEnd")
	return typeof(e) == "number" and e - workspace:GetServerTimeNow() or 0
end

-- いま 何はく目か（みんな おなじ サーバー時間なので そろって おどる）
function ClubFX.beat(): number
	return workspace:GetServerTimeNow() * ClubFX.BPM / 60 % 4096
end

-- 色：4はくごとに となりの 色へ なめらかに
local function hue(i: number, b: number): Color3
	local k = b / 4 + i
	local a, z = HUES[math.floor(k) % #HUES + 1], HUES[(math.floor(k) + 1) % #HUES + 1]
	local f = math.clamp((k % 1 - 0.7) / 0.3, 0, 1)
	return Color3.fromHSV(a, 0.8, 1):Lerp(Color3.fromHSV(z, 0.8, 1), f)
end

local function part(f: Instance, size: Vector3, at: Vector3, mat: Enum.Material): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.CFrame, p.Material = size, CFrame.new(C + at), mat
	p.Parent = f
	return p
end

local function build(): any
	local f = Instance.new("Folder")
	f.Name = "HA_Club"
	local s: any = { f = f, beams = {}, bars = {}, tiles = {}, t0 = os.clock() }
	-- ミラーボール
	s.ball = part(f, Vector3.new(9, 9, 9), Vector3.new(0, 44, -8), Enum.Material.Foil)
	s.ball.Shape, s.ball.Reflectance, s.ball.Color = Enum.PartType.Ball, 0.35, Color3.fromRGB(225, 230, 245)
	part(f, Vector3.new(0.4, 40, 0.4), Vector3.new(0, 68, -8), Enum.Material.Metal)
	local glow = Instance.new("PointLight")
	glow.Range, glow.Brightness, glow.Parent = 60, 2, s.ball
	s.glow = glow
	local tw = Instance.new("ParticleEmitter")
	tw.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	tw.Rate, tw.Lifetime, tw.Speed = 26, NumberRange.new(1.2, 2.2), NumberRange.new(10, 22)
	tw.SpreadAngle, tw.LightEmission, tw.Size = Vector2.new(180, 180), 1, NumberSequence.new(0.9, 0)
	tw.Parent = s.ball
	-- うえから ふる 光の すじ
	for i = 1, 8 do
		local x = (i - 4.5) * 21
		local top = part(f, Vector3.new(2, 2, 2), Vector3.new(x, 52, -10), Enum.Material.Neon)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = top, top
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.FaceCamera, b.LightEmission, b.LightInfluence, b.Segments = true, 1, 0, 1
		b.Width0, b.Width1 = 1.2, 13
		b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.7, 0.75), NumberSequenceKeypoint.new(1, 1) })
		b.Parent = top
		s.beams[i] = { top = top, beam = b, a1 = a1 }
	end
	-- おくの イコライザー（ゲートの うしろ）
	for i = 1, 56 do
		s.bars[i] = part(f, Vector3.new(2.5, 1, 1), Vector3.new((i - 28.5) * 3.4, 0, -21), Enum.Material.Neon)
		s.bars[i].Transparency = 0.25
	end
	-- 光る ゆか（まえの ふち）
	for i = 1, 25 do
		s.tiles[i] = part(f, Vector3.new(7.4, 0.12, 3), Vector3.new((i - 13) * 7.8, 0.08, 3.2), Enum.Material.Neon)
		s.tiles[i].Transparency = 0.35
	end
	-- 紙ふぶき
	local up = part(f, Vector3.new(150, 1, 14), Vector3.new(0, 50, 0), Enum.Material.SmoothPlastic)
	up.Transparency = 1
	for i, h in { 0.14, 0.52, 0.9 } do
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(Color3.fromHSV(h, 0.7, 1))
		e.Rate, e.Lifetime, e.Speed = 14, NumberRange.new(5, 7), NumberRange.new(5, 9)
		e.EmissionDirection = Enum.NormalId.Bottom
		e.SpreadAngle, e.LightEmission, e.Size = Vector2.new(25, 25), 0.6, NumberSequence.new(0.55)
		e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-180, 180)
		e.Parent = up
	end
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "HA_ClubLight"
	cc.Parent = Lighting
	s.cc = cc
	f.Parent = workspace
	return s
end

local function clear()
	if set then
		set.f:Destroy()
		set.cc:Destroy()
		set = nil
	end
end

function ClubFX.on(): boolean
	return set ~= nil
end

-- 毎フレーム。here … じぶんが ロビーに いる、loud … 音楽の いまの 大きさ 0〜1（なければ はくだけ）
function ClubFX.step(here: boolean, loud: number?): boolean
	local left = ClubFX.left()
	if left <= 0 or not here then
		clear()
		return false
	end
	if not set then
		set = build()
	end
	local s = set
	local b = ClubFX.beat()
	local hit = (1 - b % 1) ^ 2 -- はくの あたまで 1、すぐ よわく
	local k = math.clamp(math.min((os.clock() - s.t0) / 1.2, left / 1.5), 0, 1) -- はじめと おわりは ふわっと
	local amp = 0.45 + 0.55 * math.clamp(loud or 0.5, 0, 1)
	s.cc.TintColor = Color3.new(1, 1, 1):Lerp(hue(0, b):Lerp(Color3.new(1, 1, 1), 0.62), k)
	s.cc.Brightness = (-0.16 + 0.05 * hit) * k
	s.cc.Contrast, s.cc.Saturation = 0.2 * k, 0.3 * k
	s.ball.CFrame = CFrame.new(C + Vector3.new(0, 44, -8)) * CFrame.Angles(0, b * 0.5, 0)
	s.glow.Color, s.glow.Brightness = hue(1, b), (1.5 + 1.5 * hit) * k
	for i, e in s.beams do
		local a = math.sin(b * math.pi / 4 + i * 0.8) * 0.5 * (i % 2 == 0 and 1 or -1)
		local c = hue(i % 3, b)
		e.top.Color = c
		e.a1.Position = Vector3.new(math.sin(a) * 60, -math.cos(a) * 56, 8)
		e.beam.Color = ColorSequence.new(c)
		e.beam.Width1 = (11 + 4 * hit) * k
	end
	for i, p in s.bars do
		local w = 0.5 + 0.5 * math.sin(i * 1.7 + b * 1.9) * math.cos(i * 0.6 - b * 0.7)
		local h = (3 + 17 * w * (0.45 + 0.55 * hit) * amp) * k + 0.2
		p.Size = Vector3.new(2.5, h, 1)
		p.CFrame = CFrame.new(C + Vector3.new((i - 28.5) * 3.4, h / 2, -21))
		p.Color = hue(math.floor(i / 9), b)
	end
	for i, p in s.tiles do
		p.Color = hue((i + math.floor(b)) % 3, b)
		p.Transparency = 1 - k * (0.4 + 0.3 * hit)
	end
	return true
end

return ClubFX
