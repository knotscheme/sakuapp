--!strict
-- お正月の ロビーの かざり（見る人の 画面で つくる。1月1日〜3日 だけ）
--  門松・鏡もち・しめ縄・ちょうちん・日の丸の かんばん・金の 紙ふぶき。どれも 当たりは ない
local NewYearDeco = {}

local rgb = Color3.fromRGB
local RED, GOLD, WHITE, STRAW, LEAF, INK = rgb(214, 34, 48), rgb(255, 200, 70), rgb(250, 246, 236), rgb(222, 186, 110), rgb(46, 140, 74), rgb(34, 20, 36)
local PLASTIC, NEON, FABRIC, METAL = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Fabric, Enum.Material.Metal

local function part(p: Instance, name: string, size: Vector3, cf: CFrame, col: Color3, mat: Enum.Material?, shape: Enum.PartType?): Part
	local o = Instance.new("Part")
	o.Name = name
	o.Anchored = true
	o.CanCollide = false
	o.CanQuery = false
	o.CanTouch = false
	o.CastShadow = false
	o.Size = size
	o.CFrame = cf
	o.Color = col
	o.Material = mat or PLASTIC
	if shape then
		o.Shape = shape
	end
	o.Parent = p
	return o
end

-- たての 円柱
local function cyl(p: Instance, name: string, h: number, d: number, cf: CFrame, col: Color3, mat: Enum.Material?): Part
	return part(p, name, Vector3.new(h, d, d), cf * CFrame.Angles(0, 0, math.rad(90)), col, mat, Enum.PartType.Cylinder)
end

-- 門松：ななめに 切った 竹 3本、松の 葉、わらの 台、赤と 金の おび
local function kadomatsu(p: Instance, at: Vector3, s: number)
	local m = Instance.new("Model")
	m.Name = "Kadomatsu"
	m.Parent = p
	local function c(x: number, y: number, z: number): CFrame
		return CFrame.new(at + Vector3.new(x, y, z) * s)
	end
	cyl(m, "Base", 2.6 * s, 3.8 * s, c(0, 1.3, 0), STRAW, FABRIC)
	cyl(m, "Band", 0.4 * s, 4 * s, c(0, 0.7, 0), RED)
	cyl(m, "Band", 0.4 * s, 4 * s, c(0, 1.9, 0), RED)
	part(m, "Knot", Vector3.new(1.1, 1.1, 0.4) * s, c(0, 1.3, 2) * CFrame.Angles(0, 0, math.rad(45)), GOLD, METAL)
	for _, b in { { 0, 8.2, -0.3 }, { -1.05, 6.6, 0.35 }, { 1.05, 5.6, 0.35 } } do
		local h = b[2] - 2
		cyl(m, "Bamboo", h * s, 1.25 * s, c(b[1], 2 + h / 2, b[3]), rgb(98, 176, 78))
		for y = 3.4, b[2] - 0.8, 1.7 do
			cyl(m, "Node", 0.16 * s, 1.36 * s, c(b[1], y, b[3]), rgb(62, 128, 56))
		end
		-- 切り口（手前に むけて ななめ）
		cyl(m, "Cut", 0.14 * s, 1.5 * s, c(b[1], b[2] + 0.05, b[3]) * CFrame.Angles(math.rad(38), 0, 0), rgb(236, 240, 180))
	end
	for i = -3, 3 do
		part(m, "Pine", Vector3.new(0.4, 3, 0.4) * s, c(i * 0.45, 3, 1.1) * CFrame.Angles(math.rad(18), 0, math.rad(-i * 17)) * CFrame.new(0, 0.7 * s, 0), i % 2 == 0 and LEAF or rgb(30, 106, 62), FABRIC)
	end
	for _, b in { { -0.9, 2.9 }, { 0.8, 3.1 }, { 0, 3.6 } } do
		part(m, "Berry", Vector3.new(0.6, 0.6, 0.6) * s, c(b[1], b[2], 1.9), RED, nil, Enum.PartType.Ball)
	end
end

-- 鏡もち：台・2だんの もち・みかん
local function kagami(p: Instance, at: Vector3, s: number)
	local m = Instance.new("Model")
	m.Name = "Kagamimochi"
	m.Parent = p
	local function c(x: number, y: number, z: number): CFrame
		return CFrame.new(at + Vector3.new(x, y, z) * s)
	end
	part(m, "Stand", Vector3.new(4, 1.6, 3) * s, c(0, 0.8, 0), rgb(196, 140, 84), Enum.Material.Wood)
	part(m, "Tray", Vector3.new(5.8, 0.5, 4.4) * s, c(0, 1.85, 0), rgb(214, 160, 100), Enum.Material.Wood)
	part(m, "Paper", Vector3.new(3, 1.7, 0.1) * s, c(0, 1.3, 2.25), WHITE)
	part(m, "PaperEdge", Vector3.new(3, 0.3, 0.14) * s, c(0, 0.6, 2.25), RED)
	-- もち：ひらたい 円柱に 小さな たまを まわりに ならべず、うすい 円柱を かさねて まるく 見せる
	for _, r in { { 2.35, 4.3, 0.35 }, { 2.85, 4.8, 0.7 }, { 3.35, 4.3, 0.35 }, { 3.75, 3.1, 0.3 }, { 4.2, 3.5, 0.6 }, { 4.65, 3, 0.35 } } do
		cyl(m, "Mochi", r[3] * s + 0.06, r[2] * s, c(0, r[1], 0), WHITE)
	end
	part(m, "Mikan", Vector3.new(1.7, 1.7, 1.7) * s, c(0, 5.5, 0), rgb(255, 146, 34), nil, Enum.PartType.Ball)
	part(m, "MikanLeaf", Vector3.new(1, 0.16, 0.5) * s, c(0.5, 6.35, 0) * CFrame.Angles(0, 0, math.rad(20)), LEAF)
end

-- しめ縄：まん中が 太い わらの なわ と 白い 紙かざり
local function shimenawa(p: Instance, at: Vector3, w: number)
	local n = 7
	for i = 1, n do
		local k = (i - 0.5) / n * 2 - 1
		local d = 1.5 - math.abs(k) * 0.8
		local y = -(1 - k * k) * 0.9
		local slope = math.atan(2 * k * 0.9 / (w / 2))
		part(p, "Rope", Vector3.new(w / n + 0.35, d, d), CFrame.new(at + Vector3.new(k * w / 2, y, 0)) * CFrame.Angles(0, 0, slope), i % 2 == 0 and STRAW or rgb(200, 160, 86), FABRIC, Enum.PartType.Cylinder)
	end
	for _, k in { -0.55, 0, 0.55 } do
		local x, y = k * w / 2, -(1 - k * k) * 0.9 - 0.9
		for j = 0, 2 do
			part(p, "Shide", Vector3.new(0.8, 0.75, 0.08), CFrame.new(at + Vector3.new(x + (j % 2 == 0 and -0.18 or 0.28), y - j * 0.62, 0.5)) * CFrame.Angles(0, 0, math.rad(-12)), WHITE)
		end
	end
end

-- ちょうちん（たてに うすい ひかり）
local function lantern(p: Instance, at: Vector3, i: number)
	local col = i % 2 == 0 and rgb(255, 74, 60) or rgb(255, 236, 200)
	part(p, "Cord", Vector3.new(0.12, 1.4, 0.12), CFrame.new(at + Vector3.new(0, 2.2, 0)), INK)
	cyl(p, "Lantern", 2.7, 1.7, CFrame.new(at), col, NEON)
	cyl(p, "Lantern", 1.9, 2.2, CFrame.new(at), col, NEON)
	cyl(p, "Lantern", 0.9, 2.5, CFrame.new(at), col, NEON)
	cyl(p, "Cap", 0.3, 1.2, CFrame.new(at + Vector3.new(0, 1.35, 0)), INK)
	cyl(p, "Cap", 0.3, 1.2, CFrame.new(at - Vector3.new(0, 1.35, 0)), INK)
end

-- 日の丸の かんばん（赤い まる・金の ふち・文字）
local function disc(p: Instance, at: Vector3, text: string)
	local flat = CFrame.new(at) * CFrame.Angles(math.rad(90), 0, 0)
	cyl(p, "DiscRim", 0.5, 12, flat, GOLD, METAL)
	cyl(p, "Disc", 0.7, 11.2, flat, RED)
	local s = part(p, "DiscText", Vector3.new(9, 9, 0.1), CFrame.new(at + Vector3.new(0, 0, 0.45)), RED)
	s.Transparency = 1
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Back
	g.CanvasSize = Vector2.new(300, 300)
	g.LightInfluence = 0
	g.Parent = s
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.AutoLocalize = false
	t.TextColor3 = rgb(255, 226, 130)
	t.Text = text
	t.Parent = g
	local st = Instance.new("UIStroke")
	st.Thickness = 5
	st.Color = rgb(80, 8, 20)
	st.Parent = t
end

function NewYearDeco.build(center: Vector3, parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = "NewYearDeco"
	local function at(x: number, y: number, z: number): Vector3
		return center + Vector3.new(x, y, z)
	end
	for _, sx in { -1, 1 } do
		kadomatsu(f, at(sx * 12, 0, -5.4), 1)
		kadomatsu(f, at(sx * 81, 0, -5.4), 0.85)
		disc(f, at(sx * 21, 23, -13), sx < 0 and "謹賀" or "新年")
	end
	kagami(f, at(-26, 0, -5.4), 1.05)
	kagami(f, at(26, 0, -5.4), 1.05)
	-- 扉の しめ縄（かんばんの 下）
	for _, x in { -90, -72, -56, -40, 57, 72, 90 } do
		shimenawa(f, at(x, 14.5, -4.5), 11.5)
	end
	-- ちょうちんの 列（ゆるい カーブ）
	for _, x0 in { -90, -58, 58, 90 } do
		for i = 0, 6 do
			local k = i / 6 * 2 - 1
			lantern(f, at(x0 + k * 14, 27.5 + k * k * 3, -14), i)
		end
	end
	-- 金と 赤の 紙ふぶき（少しだけ）
	local src = part(f, "Confetti", Vector3.new(150, 1, 6), CFrame.new(at(0, 44, -10)), GOLD)
	src.Transparency = 1
	for i, col in { GOLD, rgb(255, 90, 90) } do
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(col)
		e.LightEmission = 0.4
		e.Size = NumberSequence.new(i == 1 and 0.55 or 0.45)
		e.Lifetime = NumberRange.new(9, 12)
		e.Speed = NumberRange.new(3, 5)
		e.EmissionDirection = Enum.NormalId.Bottom
		e.SpreadAngle = Vector2.new(18, 18)
		e.RotSpeed = NumberRange.new(-120, 120)
		e.Rate = 6
		e.Parent = src
	end
	f.Parent = parent
	return f
end

return NewYearDeco
