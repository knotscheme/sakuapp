--!strict
-- タイプごとの 専用ステージ（11こ）の 見た目。足場の 当たりは StageService が つくる。ここは かざりだけ。
-- 絵（Art.Bg[テーマ]）が まだ ない ときは、色の グラデーションの 空を つかう
local CollectionService = game:GetService("CollectionService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")

local ThemeStages = {}
local M = Enum.Material
local V, CN = Vector3.new, CFrame.new
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local function R(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

type Look = { top: Color3, topMat: Enum.Material, trim: Color3, under: Color3, underMat: Enum.Material, soft: Color3, softMat: Enum.Material?, sky: { Color3 }, fx: { Color3 }, rise: number, skin: string }
-- rise … 粒の うごき（＋ のぼる ／ − ふる）
ThemeStages.LOOK = {
	beast = { top = rgb(58, 92, 74), topMat = M.Grass, trim = rgb(70, 220, 235), under = rgb(62, 54, 60), underMat = M.Slate, soft = rgb(96, 74, 62), softMat = M.Wood, sky = { rgb(14, 20, 52), rgb(34, 66, 110), rgb(16, 30, 46) }, fx = { rgb(130, 255, 250) }, rise = 1, skin = "wood" },
	flame = { top = rgb(52, 40, 42), topMat = M.Basalt, trim = rgb(255, 120, 30), under = rgb(44, 32, 34), underMat = M.CrackedLava, soft = rgb(70, 50, 50), softMat = M.Basalt, sky = { rgb(52, 10, 14), rgb(170, 46, 18), rgb(255, 130, 40) }, fx = { rgb(255, 190, 70), rgb(255, 80, 20) }, rise = 6, skin = "rock" },
	magnet = { top = rgb(112, 120, 134), topMat = M.DiamondPlate, trim = rgb(90, 220, 255), under = rgb(66, 72, 84), underMat = M.CorrodedMetal, soft = rgb(150, 158, 172), softMat = M.Metal, sky = { rgb(22, 26, 40), rgb(52, 66, 92), rgb(30, 34, 48) }, fx = { rgb(120, 230, 255) }, rise = 1, skin = "steel" },
	plant = { top = rgb(86, 160, 74), topMat = M.Grass, trim = rgb(255, 130, 190), under = rgb(104, 76, 54), underMat = M.Ground, soft = rgb(108, 186, 86), softMat = M.LeafyGrass, sky = { rgb(120, 200, 190), rgb(200, 240, 200), rgb(96, 160, 110) }, fx = { rgb(255, 150, 200), rgb(255, 210, 230) }, rise = -2, skin = "leaf" },
	rock = { top = rgb(168, 138, 104), topMat = M.Sandstone, trim = rgb(255, 180, 60), under = rgb(124, 98, 76), underMat = M.Rock, soft = rgb(150, 122, 92), softMat = M.Sandstone, sky = { rgb(232, 138, 80), rgb(255, 196, 120), rgb(150, 92, 70) }, fx = { rgb(255, 215, 140) }, rise = 1, skin = "rock" },
	ice = { top = rgb(196, 234, 250), topMat = M.Ice, trim = rgb(110, 210, 255), under = rgb(132, 184, 222), underMat = M.Glacier, soft = rgb(210, 242, 255), softMat = M.Ice, sky = { rgb(26, 34, 92), rgb(76, 120, 196), rgb(150, 200, 236) }, fx = { rgb(255, 255, 255) }, rise = -4, skin = "ice" },
	volt = { top = rgb(64, 70, 86), topMat = M.DiamondPlate, trim = rgb(255, 210, 30), under = rgb(46, 50, 62), underMat = M.Metal, soft = rgb(245, 200, 40), softMat = M.Metal, sky = { rgb(16, 18, 40), rgb(48, 54, 96), rgb(30, 32, 52) }, fx = { rgb(140, 240, 255), rgb(255, 240, 120) }, rise = 2, skin = "stripe" },
	slime = { top = rgb(112, 108, 128), topMat = M.Cobblestone, trim = rgb(125, 230, 60), under = rgb(78, 76, 96), underMat = M.Brick, soft = rgb(140, 200, 196), softMat = M.Metal, sky = { rgb(16, 30, 26), rgb(34, 76, 52), rgb(52, 120, 44) }, fx = { rgb(170, 255, 110) }, rise = 3, skin = "goo" },
	wind = { top = rgb(120, 210, 140), topMat = M.Grass, trim = rgb(90, 230, 210), under = rgb(150, 140, 130), underMat = M.Limestone, soft = rgb(255, 255, 255), softMat = M.SmoothPlastic, sky = { rgb(60, 160, 235), rgb(150, 220, 250), rgb(240, 252, 255) }, fx = { rgb(255, 255, 255) }, rise = 1, skin = "cloud" },
	galaxy = { top = rgb(62, 56, 120), topMat = M.Marble, trim = rgb(255, 205, 90), under = rgb(36, 34, 78), underMat = M.Metal, soft = rgb(120, 104, 220), softMat = M.Glass, sky = { rgb(10, 8, 36), rgb(60, 28, 110), rgb(24, 16, 60) }, fx = { rgb(255, 240, 200), rgb(190, 160, 255) }, rise = 0.5, skin = "steel" },
	shadow = { top = rgb(96, 66, 56), topMat = M.WoodPlanks, trim = rgb(170, 80, 255), under = rgb(48, 40, 56), underMat = M.Slate, soft = rgb(60, 48, 78), softMat = M.WoodPlanks, sky = { rgb(12, 8, 28), rgb(46, 24, 78), rgb(22, 14, 38) }, fx = { rgb(190, 110, 255) }, rise = 1.5, skin = "roof" },
	chrono = { top = rgb(206, 196, 176), topMat = M.Marble, trim = rgb(90, 225, 255), under = rgb(120, 92, 54), underMat = M.Metal, soft = rgb(214, 168, 84), softMat = M.Metal, sky = { rgb(16, 26, 58), rgb(50, 92, 150), rgb(190, 160, 110) }, fx = { rgb(150, 240, 255), rgb(255, 215, 130) }, rise = 1, skin = "steel" },
	oni = { top = rgb(92, 78, 74), topMat = M.Slate, trim = rgb(255, 96, 40), under = rgb(62, 50, 54), underMat = M.Rock, soft = rgb(186, 48, 40), softMat = M.WoodPlanks, sky = { rgb(14, 12, 26), rgb(70, 24, 38), rgb(40, 20, 30) }, fx = { rgb(255, 170, 70), rgb(255, 80, 30) }, rise = 3, skin = "rock" },
	moon = { top = rgb(66, 72, 98), topMat = M.Slate, trim = rgb(150, 205, 255), under = rgb(44, 40, 52), underMat = M.Slate, soft = rgb(62, 68, 94), softMat = M.Slate, sky = { rgb(6, 12, 30), rgb(22, 44, 88), rgb(46, 78, 124) }, fx = { rgb(120, 200, 255), rgb(210, 235, 255) }, rise = 1.5, skin = "roof" },
} :: { [string]: Look }

local function part(f: Instance, name: string, size: Vector3, cf: CFrame, col: Color3, mat: Enum.Material?, shape: Enum.PartType?): BasePart
	local p = Instance.new("Part")
	p.Name, p.Anchored = name, true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Size, p.CFrame, p.Color, p.Material = size, cf, col, mat or M.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = f
	return p
end
-- たての つつ
local function pole(f: Instance, name: string, at: Vector3, h: number, d: number, col: Color3, mat: Enum.Material?, tilt: CFrame?): BasePart
	return part(f, name, V(h, d, d), CN(at) * (tilt or CFrame.identity) * CN(0, h / 2, 0) * R(0, 0, 90), col, mat, Enum.PartType.Cylinder)
end
local function ball(f: Instance, name: string, at: Vector3, d: number, col: Color3, mat: Enum.Material?): BasePart
	return part(f, name, V(d, d, d), CN(at), col, mat, Enum.PartType.Ball)
end
-- ふとい 2点の あいだの 棒
local function rod(f: Instance, name: string, a: Vector3, b: Vector3, d: number, col: Color3, mat: Enum.Material?): BasePart
	return part(f, name, V(d, d, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), col, mat)
end
local function ring(f: Instance, name: string, c: CFrame, r: number, w: number, col: Color3, mat: Enum.Material?, n: number?, from: number?, to: number?)
	local N, a0, a1 = n or 14, from or 0, to or 360
	local step = (a1 - a0) / N
	for i = 0, N - 1 do
		local a = math.rad(a0 + (i + 0.5) * step)
		part(f, name, V(2 * r * math.tan(math.rad(step / 2)) * 1.12 + w * 0.2, w, w), c * CN(math.cos(a) * r, math.sin(a) * r, 0) * CFrame.Angles(0, 0, a + math.pi / 2), col, mat)
	end
end
local function light(p: BasePart, col: Color3, range: number, b: number?)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = col, range, b or 1.6
	l.Parent = p
end
local function gem(f: Instance, at: Vector3, tilt: CFrame, h: number, w: number, col: Color3, mat: Enum.Material?)
	local cf = CN(at) * tilt
	part(f, "Gem", V(w, h, w), cf * CN(0, h / 2, 0) * R(0, 45, 0), col, mat or M.Glass)
	for s = 0, 1 do
		local t = Instance.new("WedgePart")
		t.Name, t.Anchored, t.CanCollide, t.CanQuery, t.CanTouch = "Gem", true, false, false, false
		t.Size, t.Color, t.Material = V(w, w * 1.3, w / 2), col, mat or M.Glass
		t.CFrame = cf * CN(0, h + w * 0.65, 0) * R(0, 45 + s * 180, 0) * CN(0, 0, -w / 4) * R(0, 180, 0)
		t.Parent = f
	end
end

local function sky(f: Instance, c: Vector3, look: Look, image: string?)
	local W, H = 344, 193.5
	local p = part(f, "Backdrop", V(W, H, 1), CN(c + V(0, 22, -75)), look.sky[1])
	p.CastShadow = false
	local sg = Instance.new("SurfaceGui")
	sg.Face, sg.CanvasSize, sg.LightInfluence, sg.Brightness = Enum.NormalId.Back, Vector2.new(1024, 576), 0, 1.1
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sg.Parent = p
	if image and image ~= "" then
		local img = Instance.new("ImageLabel")
		img.Size, img.BackgroundTransparency, img.Image, img.ScaleType = UDim2.fromScale(1, 1), 1, image, Enum.ScaleType.Crop
		img.ImageColor3 = rgb(188, 184, 204) -- 少し 暗く して キャラを 目立たせる
		img.Parent = sg
		return
	end
	local bg = Instance.new("Frame")
	bg.Size, bg.BorderSizePixel, bg.BackgroundColor3 = UDim2.fromScale(1, 1), 0, Color3.new(1, 1, 1)
	bg.Parent = sg
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, look.sky[1]), ColorSequenceKeypoint.new(0.6, look.sky[2]), ColorSequenceKeypoint.new(1, look.sky[3]) })
	g.Parent = bg
end

-- 会場ぜんたいに ただよう 粒（火の粉・雪・花びら・星）
local function air(f: Instance, c: Vector3, look: Look)
	local p = part(f, "Air", V(110, 1, 16), CN(c + V(0, look.rise > 0 and -12 or 52, -14)), look.fx[1])
	p.Transparency = 1
	for _, col in look.fx do
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(col)
		e.LightEmission = 0.7
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.55), NumberSequenceKeypoint.new(1, 0.1) })
		e.EmissionDirection = look.rise > 0 and Enum.NormalId.Top or Enum.NormalId.Bottom
		e.SpreadAngle = Vector2.new(20, 20)
		local v = math.max(math.abs(look.rise) * 1.6, 3)
		e.Speed = NumberRange.new(v * 0.6, v)
		e.Lifetime = NumberRange.new(6, 9)
		e.Rate = 16 / #look.fx
		e.Parent = p
	end
end

-- うしろの だいじな かざりは 左右に。まんなかは キャラが 見やすい ように あける
local THEME: { [string]: (Instance, Vector3, Look, number) -> () } = {}

THEME.beast = function(f, c, L, W)
	for _, s in { -1, 1 } do
		-- 大木（ねじれた 幹・根・枝・葉）
		local b = c + V(s * (W / 2 + 9), -10, -20)
		local P = { b, b + V(s * -2, 14, 0), b + V(s * 1.5, 27, 1), b + V(s * -5, 40, 2) }
		for i = 1, 3 do
			rod(f, "Trunk", P[i], P[i + 1] + (P[i + 1] - P[i]).Unit, 8 - i * 1.7, rgb(66, 50, 52), M.Wood)
			ball(f, "Trunk", P[i + 1], 8 - i * 1.7, rgb(66, 50, 52), M.Wood)
		end
		for i = -2, 2 do
			rod(f, "Root", b + V(0, 5, 0), b + V(i * 5, -3, 4), 2.2, rgb(58, 44, 46), M.Wood)
		end
		rod(f, "Branch", P[3], P[3] + V(s * -14, 8, 2), 2, rgb(66, 50, 52), M.Wood)
		for i, o in { V(0, 6, 0), V(9, 2, -2), V(-9, 3, -1), V(s * -15, -4, 1), V(3, 11, -3) } do
			ball(f, "Leaves", P[4] + o, 15 - i, i % 2 == 0 and rgb(24, 62, 74) or rgb(32, 80, 84), M.LeafyGrass)
		end
		-- 幹の ツメあと
		for i = -1, 1 do
			part(f, "Claw", V(0.35, 6, 0.3), CN(b + V(s * -1 + i * 1.3, 15, 3.4)) * R(0, 0, -24), L.trim, M.Neon)
		end
		-- 光る キノコ
		for i, x in { 26, 21, 31 } do
			local m = c + V(s * x, 0, -6.5 - i * 0.6)
			pole(f, "Stem", m, 1 + i * 0.6, 0.5, rgb(220, 240, 235))
			local cap = part(f, "Cap", V(2.2 + i * 0.4, 1.1, 2.2), CN(m + V(0, 1.2 + i * 0.6, 0)), L.trim, M.Neon, Enum.PartType.Ball)
			if i == 1 then
				light(cap, L.trim, 14)
			end
		end
	end
	local moon = part(f, "Moon", V(1, 44, 44), CN(c + V(0, 46, -72)) * R(0, 90, 0), rgb(226, 246, 255), M.Neon, Enum.PartType.Cylinder)
	moon.Transparency = 0.15
end

THEME.flame = function(f, c, L, W)
	for _, s in { -1, 1 } do
		for i = 0, 3 do -- 黒い 岩山
			part(f, "Crag", V(16 - i * 3, 20, 14 - i * 2), CN(c + V(s * (W / 2 + 14 + i), -8 + i * 13, -26)) * R(0, i * 25, s * (6 - i * 5)), rgb(44 + i * 4, 34, 38), M.Basalt)
		end
		-- 溶岩の 滝
		local fall = part(f, "Lava", V(5, 44, 2), CN(c + V(s * (W / 2 + 7), 8, -18.5)) * R(0, 0, s * 3), rgb(255, 110, 20), M.Neon)
		part(f, "LavaCore", V(2, 44, 2.2), fall.CFrame * CN(0.6, 0, 0.2), rgb(255, 214, 90), M.Neon)
		light(fall, rgb(255, 120, 40), 40, 3)
		-- 足場の 横を 流れる すじ
		for i = 1, 3 do
			part(f, "Vein", V(0.6, 3 + i * 2, 0.4), CN(c + V(s * (W / 2 - i * 6), -3 - i * 0.8, 9.1)) * R(0, 0, s * (12 - i * 9)), rgb(255, 130, 30), M.Neon)
		end
	end
	part(f, "LavaSea", V(320, 2, 60), CN(c + V(0, -34, -40)), rgb(255, 96, 16), M.CrackedLava)
end

THEME.magnet = function(f, c, L, W)
	local RED, BLUE = rgb(222, 40, 50), rgb(40, 100, 230)
	for _, s in { -1, 1 } do
		-- クレーンから ぶらさがる 大きな U字磁石
		local o = c + V(s * (W / 2 + 2), 34, -20)
		pole(f, "Mast", c + V(s * (W / 2 + 15), -14, -24), 74, 3.4, rgb(230, 180, 40), M.Metal)
		rod(f, "Arm", o + V(s * 15, 22, -3), o + V(s * -8, 22, 0), 2.6, rgb(230, 180, 40), M.Metal)
		rod(f, "Rope", o + V(0, 21, 0), o + V(0, 7, 0), 0.5, rgb(40, 44, 54), M.Metal)
		ring(f, "Magnet", CN(o), 7, 4, RED, M.SmoothPlastic, 6, 0, 90)
		ring(f, "Magnet", CN(o), 7, 4, BLUE, M.SmoothPlastic, 6, 90, 180)
		for _, x in { -1, 1 } do
			part(f, "Magnet", V(4, 6, 4), CN(o + V(x * 7, -3, 0)), x > 0 and RED or BLUE)
			local tip = part(f, "Tip", V(4.1, 3, 4.1), CN(o + V(x * 7, -7.4, 0)), rgb(236, 240, 246), M.Metal)
			light(tip, L.trim, 14, 1.2)
		end
		for i = 1, 6 do -- すいつけられて うく くず鉄
			part(f, "Scrap", V(1 + i % 3, 1.2, 1.4), CN(o + V((i % 4 - 1.5) * 4, -13 - i * 1.5, 1)) * R(i * 40, i * 65, i * 33), rgb(140 + i * 8, 146 + i * 8, 158 + i * 8), M.CorrodedMetal)
		end
		-- 歯車
		local g = CN(c + V(s * (W / 2 - 4), -17, -12)) * R(0, 0, s * 9)
		ring(f, "Gear", g, 7, 2.4, rgb(120, 126, 140), M.Metal, 12)
		for i = 0, 9 do
			part(f, "Tooth", V(2.6, 2.4, 2.4), g * R(0, 0, i * 36) * CN(8.8, 0, 0), rgb(120, 126, 140), M.Metal)
		end
		for i = 0, 2 do
			part(f, "Spoke", V(13, 1.4, 1.6), g * R(0, 0, i * 60), rgb(92, 98, 112), M.Metal)
		end
	end
end

-- 3Dの 薔薇（わざと おなじ 形を 大きく）
local function rose(f: Instance, c: CFrame, s: number)
	local set = Shared:FindFirstChild("FxMeshes")
	set = set and set:FindFirstChild("fx")
	for _, n in { "RoseOuter", "RoseMid", "RoseInner" } do
		local t = set and set:FindFirstChild(n)
		if t and t:IsA("MeshPart") then
			local p = t:Clone()
			p.Name = "Rose"
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.Size = t.Size * s
			local off = t:GetAttribute("Off")
			p.CFrame = c * CN((typeof(off) == "Vector3" and off or Vector3.zero) * s)
			p.Parent = f
		end
	end
end
THEME.plant = function(f, c, L, W)
	for _, s in { -1, 1 } do
		-- 太い ツル（うねる）と 大きな 薔薇
		local last = c + V(s * (W / 2 + 10), -26, -16)
		for i = 1, 12 do
			local q = c + V(s * (W / 2 + 8 + math.sin(i * 0.8) * 6), -26 + i * 6.4, -16 - math.cos(i * 0.6) * 2)
			rod(f, "Vine", last, q + (q - last).Unit * 0.8, 3.4 - i * 0.18, rgb(70, 140, 62), M.Grass)
			if i % 2 == 0 then
				local sp = part(f, "Thorn", V(0.9, 2.6, 0.9), CN(q + V(s * -2, 0.6, 1)) * R(0, 0, s * 60), rgb(180, 60, 90))
				sp.Material = M.SmoothPlastic
			end
			if i % 3 == 0 then
				part(f, "Leaf", V(8, 0.5, 4.4), CN(q + V(s * -4, 1, 1.5)) * R(20, s * 20, s * 28), rgb(98, 178, 80), M.LeafyGrass)
			end
			last = q
		end
		rose(f, CN(c + V(s * (W / 2 + 6), 20, -12)) * R(70, 0, s * 14), 11)
		rose(f, CN(c + V(s * (W / 2 + 13), 42, -15)) * R(74, 0, s * -12), 9)
		rose(f, CN(c + V(s * (W / 2 - 3), 2.6, -7.6)) * R(58, 0, s * 20), 3.6)
	end
	-- 温室の 骨ぐみ（大きな アーチ）
	for i, r in { 66, 56 } do
		ring(f, "Arch", CN(c + V(0, -4, -46 - i * 6)), r, 1.6, rgb(236, 244, 240), M.Metal, 22, 0, 180)
	end
	for i = -5, 5 do
		local x = i * 11
		rod(f, "Bar", c + V(x, -20, -52), c + V(x, -4 + math.sqrt(math.max(0, 66 * 66 - x * x)), -52), 0.9, rgb(226, 238, 232), M.Metal)
	end
end

THEME.rock = function(f, c, L, W)
	for _, s in { -1, 1 } do
		-- こわれた 石の 巨人（むねから 上）
		local b = CN(c + V(s * (W / 2 + 13), 4, -24)) * R(0, s * -24, s * -5)
		local A, B = rgb(150, 122, 94), rgb(128, 102, 78)
		part(f, "Golem", V(20, 22, 12), b * CN(0, -8, 0), B, M.Rock)
		part(f, "Golem", V(24, 9, 13), b * CN(0, 5, 0), A, M.Rock)
		part(f, "GolemHead", V(10, 10, 9), b * CN(0, 14.5, 1), A, M.Rock)
		part(f, "GolemBrow", V(10.6, 2.4, 2), b * CN(0, 17, 5.4), B, M.Rock)
		for _, x in { -1, 1 } do
			local eye = part(f, "Eye", V(2, 1.1, 0.6), b * CN(x * 2.4, 15, 5.6), L.trim, M.Neon)
			if x > 0 then
				light(eye, L.trim, 20, 2)
			end
		end
		part(f, "GolemArm", V(8, 20, 9), b * CN(s * -14, -4, 3) * R(12, 0, s * 10), A, M.Rock)
		part(f, "GolemFist", V(9, 8, 10), b * CN(s * -16, -16, 6), B, M.Rock)
		-- 折れた 柱
		for i, h in { 14, 7 } do
			local at = c + V(s * (W / 2 - 3 - i * 6), 0, -7.4)
			part(f, "Base", V(4.6, 1, 3), CN(at + V(0, 0.5, 0)), A, M.Sandstone)
			pole(f, "Pillar", at + V(0, 1, 0), h, 2.8, rgb(190, 160, 122), M.Sandstone)
			part(f, "Broken", V(2.6, 2, 2.4), CN(at + V(0, h + 1.2, 0)) * R(14, 30, 18), rgb(190, 160, 122), M.Sandstone)
		end
		for i = 1, 3 do
			gem(f, c + V(s * (W / 2 - 1 + i * 1.7), -1, -5 - i), R(0, 0, s * (-8 - i * 9)), 5 - i, 1.3, L.trim, M.Neon)
		end
	end
end

THEME.ice = function(f, c, L, W)
	local I, J = rgb(150, 216, 250), rgb(226, 246, 255)
	for _, s in { -1, 1 } do
		for i = 0, 2 do -- 水晶の 柱
			local at = c + V(s * (W / 2 + 6 + i * 11), -18, -18 - i * 9)
			part(f, "Pillar", V(6, 74, 6), CN(at + V(0, 37, 0)) * R(0, 45, 0), i % 2 == 0 and I or J, M.Ice)
			part(f, "Collar", V(8.6, 2, 8.6), CN(at + V(0, 24, 0)) * R(0, 45, 0), J, M.Glacier)
			part(f, "Collar", V(8.6, 2, 8.6), CN(at + V(0, 58, 0)) * R(0, 45, 0), J, M.Glacier)
		end
		for i = 1, 5 do
			gem(f, c + V(s * (W / 2 - 8 + i * 2.4), -0.6, -6 - i % 2 * 2), R(0, 0, s * (18 - i * 11)), 3 + i % 3 * 1.8, 1.5, i % 2 == 0 and I or J, M.Glass)
		end
	end
	-- アーチの 大窓
	ring(f, "Window", CN(c + V(0, 26, -60)), 30, 2.6, J, M.Glacier, 18, 0, 180)
	for i = -2, 2 do
		rod(f, "Window", c + V(i * 15, -24, -60), c + V(i * 15, 26 + math.sqrt(math.max(0, 900 - (i * 15) ^ 2)), -60), 1.8, J, M.Glacier)
	end
	-- 足場から さがる つらら
	for i = -4, 4 do
		gem(f, c + V(i * W / 9.4, -5.4, 7), R(180, 0, i * 3), 2.5 + (i % 3) * 1.6, 1.4, i % 2 == 0 and I or J, M.Glass)
	end
end

THEME.volt = function(f, c, L, W)
	for _, s in { -1, 1 } do
		-- テスラコイル
		local b = c + V(s * (W / 2 + 10), -16, -20)
		pole(f, "Base", b, 10, 14, rgb(58, 64, 80), M.Metal)
		pole(f, "Core", b + V(0, 10, 0), 34, 5, rgb(48, 52, 66), M.Metal)
		for i = 0, 8 do
			pole(f, "Coil", b + V(0, 11 + i * 3.4, 0), 1.8, 8.4 - i * 0.25, rgb(214, 122, 50), M.Metal)
		end
		pole(f, "Ring", b + V(0, 44, 0), 2.4, 13, rgb(170, 178, 192), M.Metal)
		local orb = ball(f, "Orb", b + V(0, 51, 0), 9, rgb(150, 244, 255), M.Neon)
		light(orb, rgb(150, 240, 255), 46, 3)
		CollectionService:AddTag(orb, "HA_Spark")
		-- 放電（ぎざぎざ）
		local p = orb.Position
		for k = 0, 2 do
			local a = p
			for i = 1, 5 do
				local q = a + V(s * -(3 + k * 1.2) + (i % 2 == 0 and 2.6 or -2.6), (k - 1) * 3 + (i % 2 == 0 and 3 or -3), 0)
				rod(f, "Arc", a, q, 0.45, k == 1 and rgb(255, 244, 150) or rgb(150, 240, 255), M.Neon)
				a = q
			end
		end
		-- 発電機と メーター
		local g = c + V(s * (W / 2 - 6), 0, -7)
		part(f, "Generator", V(9, 6, 3.4), CN(g + V(0, 3, 0)), rgb(236, 190, 40), M.Metal)
		part(f, "Panel", V(6, 3, 0.3), CN(g + V(0, 3.4, 1.8)), rgb(30, 34, 46))
		for i = -1, 1 do
			part(f, "Lamp", V(1, 1, 0.3), CN(g + V(i * 1.7, 3.4, 2)), i == 0 and rgb(255, 230, 90) or rgb(120, 240, 255), M.Neon)
		end
	end
	-- 黄色と 黒の しま（足場の ふち）
	for i = 0, math.floor(W / 4) - 1 do
		part(f, "Stripe", V(2, 1.7, 0.3), CN(c + V(-W / 2 + 2 + i * 4, -1.7, 9.15)) * R(0, 0, 0), rgb(255, 206, 30))
	end
end

THEME.slime = function(f, c, L, W)
	local G, H = rgb(82, 184, 40), rgb(140, 232, 80)
	for _, s in { -1, 1 } do
		for i, q in { { 8, 26, 17 }, { 22, 4, 13 } } do -- 土管から たれる スライム
			local at = CN(c + V(s * (W / 2 + q[1]), q[2], -24)) * R(0, s * -32, 0)
			ring(f, "PipeRim", at, q[3] / 2, 2.4, rgb(110, 150, 150), M.Metal, 14)
			part(f, "Pipe", V(16, q[3], q[3]), at * CN(0, 0, -8.6) * R(0, 90, 0), rgb(80, 112, 114), M.Metal, Enum.PartType.Cylinder)
			part(f, "Hole", V(0.4, q[3] - 1.6, q[3] - 1.6), at * CN(0, 0, -0.4) * R(0, 90, 0), rgb(16, 48, 22), M.SmoothPlastic, Enum.PartType.Cylinder)
			for k = -2, 2 do
				local len = 9 + (k * 7 + i * 5) % 11
				local w = 2.6 - math.abs(k) * 0.3
				local top = at * CN(k * 2.2, -q[3] * 0.26, 1.4)
				local d = part(f, "Goo", V(len, w, w), top * CN(0, -len / 2, 0) * R(0, 0, 90), k % 2 == 0 and G or H, M.SmoothPlastic, Enum.PartType.Cylinder)
				d.Reflectance = 0.08
				ball(f, "Goo", (top * CN(0, -len, 0)).Position, w * 1.35, k % 2 == 0 and G or H).Reflectance = 0.08
				ball(f, "Goo", top.Position, w * 1.2, k % 2 == 0 and G or H).Reflectance = 0.08
			end
		end
		-- ちびスライム
		local m = c + V(s * (W / 2 - 5), 1.4, -7)
		part(f, "Baby", V(4.6, 3.6, 4), CN(m), H, nil, Enum.PartType.Ball).Reflectance = 0.08
		for _, x in { -0.55, 0.55 } do
			ball(f, "BabyEye", m + V(x * 1.1, 0.4, 1.7), 0.6, rgb(10, 40, 16))
		end
	end
	local sea = part(f, "GooSea", V(320, 2, 60), CN(c + V(0, -32, -40)), G, M.SmoothPlastic)
	sea.Reflectance = 0.15
	for i = -5, 5 do -- 足場の ふちから たれる
		local len = 2 + (i * 5) % 4
		local x = i * W / 11.4
		part(f, "Goo", V(len, 1.8, 1.8), CN(c + V(x, -len / 2, 8.6)) * R(0, 0, 90), i % 2 == 0 and G or H, nil, Enum.PartType.Cylinder).Reflectance = 0.08
		ball(f, "Goo", c + V(x, -len, 8.6), 2.3, i % 2 == 0 and G or H).Reflectance = 0.08
	end
	part(f, "GooTop", V(W * 0.99, 0.5, 1.4), CN(c + V(0, -0.35, 8.7)), G).Reflectance = 0.08
end

THEME.wind = function(f, c, L, W)
	for _, s in { -1, 1 } do
		-- うく 島と 風車
		local b = c + V(s * (W / 2 + 16), 2, -26)
		part(f, "Isle", V(26, 3, 18), CN(b), rgb(120, 206, 130), M.Grass)
		for i = 1, 4 do
			part(f, "Isle", V(24 - i * 5, 5, 16 - i * 3), CN(b - V(0, i * 4.4 - 1, 0)) * R(0, i * 9, 0), rgb(160, 146, 132), M.Limestone)
		end
		pole(f, "Mill", b + V(0, 1, 0), 22, 6, rgb(250, 246, 236), M.SmoothPlastic)
		part(f, "MillRoof", V(7.6, 5, 7.6), CN(b + V(0, 24.6, 0)) * R(0, 45, 0), rgb(50, 190, 176), M.SmoothPlastic)
		local hub = CN(b + V(0, 21, 4.6)) * R(0, 0, 20)
		ball(f, "Hub", hub.Position, 2.4, rgb(255, 214, 90), M.Metal)
		for i = 0, 3 do
			local a = hub * R(0, 0, i * 90)
			part(f, "Blade", V(0.7, 15, 0.6), a * CN(0, 7.5, 0), rgb(130, 96, 70), M.Wood)
			part(f, "Sail", V(4, 11, 0.3), a * CN(2.1, 8.6, 0), i % 2 == 0 and rgb(255, 255, 255) or rgb(110, 232, 214), M.Fabric)
		end
		-- 足場の はしの はた
		local p = c + V(s * (W / 2 - 3), 0, -7)
		pole(f, "FlagPole", p, 17, 0.7, rgb(250, 246, 236), M.Metal)
		for i = 0, 3 do
			part(f, "Flag", V(2.6, 4.4 - i * 0.8, 0.25), CN(p + V(s * -(1.5 + i * 2.4), 14.4 + math.sin(i * 1.4) * 0.7, 0)) * R(0, 0, s * math.cos(i * 1.4) * -14), i % 2 == 0 and rgb(50, 206, 186) or rgb(110, 232, 214), M.Fabric)
		end
	end
	for i, q in { V(-92, -24, -50), V(-52, -34, -44), V(-10, -38, -50), V(38, -34, -44), V(84, -26, -50), V(-76, 54, -62), V(70, 60, -62) } do -- 雲
		for k = -2, 2 do
			ball(f, "Cloud", c + q + V(k * 9, 4 - math.abs(k) * 2.6, k % 2 * 3), 20 - math.abs(k) * 4 - i % 2, rgb(255, 255, 255)).Transparency = 0.06
		end
	end
end

local function planet(f: Instance, at: Vector3, d: number, col: Color3, belt: Color3, r: Color3?)
	ball(f, "Planet", at, d, col, M.Marble)
	for i = -1, 1 do
		local w = math.sqrt(math.max(0, 1 - (i * 0.42) ^ 2)) * d * 1.015
		part(f, "Belt", V(d * 0.09, w, w), CN(at + V(0, i * d * 0.21, 0)) * R(0, 0, 90), belt, M.SmoothPlastic, Enum.PartType.Cylinder)
	end
	if r then
		ring(f, "Ring", CN(at) * R(74, 0, 12), d * 0.92, d * 0.07, r, M.Neon, 26)
	end
end
THEME.galaxy = function(f, c, L, W)
	local GO = rgb(236, 190, 90)
	for _, s in { -1, 1 } do
		-- 天球儀（金の 輪が かさなる）
		local at = c + V(s * (W / 2 + 12), 18, -22)
		pole(f, "Stand", at - V(0, 40, 0), 26, 5, rgb(230, 232, 246), M.Metal)
		pole(f, "Stand", at - V(0, 16, 0), 2, 13, GO, M.Metal)
		for i, a in { 0, 58, -52 } do
			ring(f, "Orbit", CN(at) * R(70 - i * 14, a, 0), 13 - i, 0.9, i == 2 and L.trim or GO, i == 2 and M.Neon or M.Metal, 22)
		end
		local sun = ball(f, "Star", at, 7, rgb(255, 236, 170), M.Neon)
		light(sun, rgb(255, 226, 160), 34, 2.4)
		-- 操作パネルと ホログラム
		local g = c + V(s * (W / 2 - 6), 0, -7)
		part(f, "Console", V(8, 3.4, 2.6), CN(g + V(0, 1.7, 0)), rgb(232, 234, 246), M.Metal)
		part(f, "ConsoleTop", V(8.2, 0.4, 2.8), CN(g + V(0, 3.5, 0.2)) * R(18, 0, 0), GO, M.Metal)
		local h = part(f, "Holo", V(6.6, 4.2, 0.1), CN(g + V(0, 6.6, 0)), rgb(150, 120, 255), M.Neon)
		h.Transparency = 0.6
		ring(f, "HoloRing", CN(g + V(0, 6.6, 0.2)), 1.5, 0.18, rgb(255, 240, 200), M.Neon, 12)
	end
	planet(f, c + V(-58, 58, -64), 30, rgb(228, 120, 200), rgb(176, 76, 164), rgb(255, 214, 240))
	planet(f, c + V(66, 66, -66), 20, rgb(96, 170, 255), rgb(52, 116, 214))
	planet(f, c + V(24, -26, -60), 12, rgb(255, 184, 84), rgb(216, 130, 50), rgb(255, 230, 180))
end

THEME.shadow = function(f, c, L, W)
	local WOOD, TILE = rgb(70, 48, 48), rgb(44, 40, 62)
	for _, s in { -1, 1 } do
		-- 忍者屋敷の やぐら（反った 屋根 2だん）
		local b = c + V(s * (W / 2 + 14), -20, -28)
		for k = 0, 1 do
			local y, w = k * 24, 24 - k * 7
			part(f, "Wall", V(w, 18, 14 - k * 3), CN(b + V(0, y + 9, 0)), rgb(214, 204, 196), M.SmoothPlastic)
			for i = -1, 1 do
				part(f, "Beam", V(1.4, 18, 0.6), CN(b + V(i * (w / 2 - 0.7), y + 9, 7.2 - k * 1.5)), WOOD, M.Wood)
			end
			local win = part(f, "Shoji", V(w * 0.3, 8, 0.4), CN(b + V(w * 0.24, y + 9, 7.1 - k * 1.5)), rgb(255, 206, 130), M.Neon)
			part(f, "Shoji", V(w * 0.3, 8, 0.4), CN(b + V(-w * 0.24, y + 9, 7.1 - k * 1.5)), rgb(255, 206, 130), M.Neon)
			light(win, rgb(255, 180, 100), 20, 1)
			part(f, "Roof", V(w + 4, 2, 20 - k * 4), CN(b + V(0, y + 19.4, 0)), TILE, M.Slate)
			for _, x in { -1, 1 } do
				part(f, "Eave", V(8, 1.8, 20 - k * 4), CN(b + V(x * (w / 2 + 4.6), y + 20.4, 0)) * R(0, 0, x * 17), TILE, M.Slate)
			end
			part(f, "Ridge", V(w * 0.7, 4, 9), CN(b + V(0, y + 22, 0)), TILE, M.Slate)
		end
		for _, x in { -1, 1 } do
			rod(f, "Horn", b + V(x * 5, 48, 0), b + V(x * 9, 53, 0), 1, rgb(236, 190, 90), M.Metal)
		end
		-- ちょうちんと 紫の 火
		for i = 0, 1 do
			local at = c + V(s * (W / 2 - 4 - i * 9), 0, -7.4)
			pole(f, "LampPost", at, 9 + i * 2, 0.6, WOOD, M.Wood)
			rod(f, "LampArm", at + V(0, 9 + i * 2, 0), at + V(s * -2.4, 9 + i * 2, 0), 0.5, WOOD, M.Wood)
			local la = part(f, "Lantern", V(2.4, 3.2, 2.4), CN(at + V(s * -2.4, 6.8 + i * 2, 0)), rgb(186, 100, 255), M.Neon, Enum.PartType.Ball)
			part(f, "LanternCap", V(1.5, 0.4, 1.5), CN(at + V(s * -2.4, 8.5 + i * 2, 0)), rgb(30, 24, 40))
			light(la, rgb(180, 100, 255), 18, 1.8)
		end
		for i = 0, 4 do -- 竹
			pole(f, "Bamboo", c + V(s * (W / 2 + 32 + i * 4), -26, -34 - i % 2 * 5), 84 - i * 6, 1.6, rgb(50, 84, 74), M.Wood, R(0, 0, s * (i - 3)))
		end
	end
	local moon = part(f, "Moon", V(1, 32, 32), CN(c + V(0, 52, -72)) * R(0, 90, 0), rgb(236, 220, 255), M.Neon, Enum.PartType.Cylinder)
	moon.Transparency = 0.1
	part(f, "MoonShade", V(1, 29, 29), CN(c + V(6, 55, -71.2)) * R(0, 90, 0), rgb(26, 16, 48), M.SmoothPlastic, Enum.PartType.Cylinder)
end

THEME.chrono = function(f, c, L, W)
	-- 絵が ない ときの かざり：左右の 大きな 歯車と 奥の 時計
	for _, s in { -1, 1 } do
		ring(f, "Gear", CN(c + V(s * (W / 2 + 16), 6, -26)), 16, 3, rgb(214, 168, 84), M.Metal, 16)
		pole(f, "GearPost", c + V(s * (W / 2 + 16), -26, -27), 34, 3, L.under, M.Metal)
	end
	ring(f, "ClockRing", CN(c + V(0, 34, -60)), 26, 2, L.trim, M.Neon, 24)
	part(f, "ClockHand", V(1.6, 20, 0.6), CN(c + V(0, 44, -59)), rgb(255, 255, 255), M.Neon)
	part(f, "ClockHand", V(14, 1.6, 0.6), CN(c + V(7, 34, -59)), rgb(255, 205, 100), M.Neon)
end

THEME.oni = function(f, c, L, W)
	-- 絵が ない ときの かざり：左右の 鳥居と 赤い 月
	local VERM = rgb(196, 52, 40)
	for _, s in { -1, 1 } do
		local o = c + V(s * (W / 2 + 14), 0, -28)
		for _, x in { -8, 8 } do
			pole(f, "Torii", o + V(x, -4, 0), 30, 2.4, VERM, M.Wood)
		end
		part(f, "ToriiTop", V(26, 2.6, 3), CN(o + V(0, 27, 0)), VERM, M.Wood)
		part(f, "ToriiBar", V(21, 1.8, 2), CN(o + V(0, 20, 0)), VERM, M.Wood)
	end
	part(f, "RedMoon", V(1, 34, 34), CN(c + V(0, 46, -72)) * R(0, 90, 0), rgb(255, 92, 78), M.Neon, Enum.PartType.Cylinder).Transparency = 0.1
end

-- 満月の 城：絵が ない ときの かざり（大きな 満月と 左右の 天守）
THEME.moon = function(f, c, L, W)
	local TILE, WALL = rgb(40, 46, 68), rgb(196, 204, 222)
	local halo = part(f, "MoonHalo", V(1, 64, 64), CN(c + V(0, 42, -73.4)) * R(0, 90, 0), rgb(120, 180, 240), M.Neon, Enum.PartType.Cylinder)
	halo.Transparency = 0.82
	part(f, "Moon", V(1, 50, 50), CN(c + V(0, 42, -72)) * R(0, 90, 0), rgb(222, 238, 255), M.Neon, Enum.PartType.Cylinder).Transparency = 0.08
	for _, m in { { -9, 50, 11 }, { 11, 34, 8 }, { 4, 54, 5 }, { -13, 32, 6 } } do
		part(f, "MoonMark", V(1, m[3], m[3]), CN(c + V(m[1], m[2], -71.6)) * R(0, 90, 0), rgb(188, 212, 240), M.Neon, Enum.PartType.Cylinder).Transparency = 0.5
	end
	for _, s in { -1, 1 } do
		local b = c + V(s * (W / 2 + 18), -24, -34)
		for k = 0, 2 do
			local y, w = k * 19, 32 - k * 7
			part(f, "Wall", V(w, 14, 16 - k * 3), CN(b + V(0, y + 7, 0)), WALL)
			for i = -1, 1 do
				local win = part(f, "Win", V(2.6, 5, 0.4), CN(b + V(i * w * 0.3, y + 7, 8.2 - k * 1.5)), rgb(255, 214, 140), M.Neon)
				if i == 0 then
					light(win, rgb(255, 190, 110), 16, 0.8)
				end
			end
			part(f, "Roof", V(w + 4, 2, 23 - k * 4), CN(b + V(0, y + 15, 0)), TILE, M.Slate)
			for _, x in { -1, 1 } do
				part(f, "Eave", V(8, 1.8, 23 - k * 4), CN(b + V(x * (w / 2 + 4.6), y + 16, 0)) * R(0, 0, x * 17), TILE, M.Slate)
			end
			part(f, "Ridge", V(w * 0.66, 4, 10), CN(b + V(0, y + 17.6, 0)), TILE, M.Slate)
		end
		for _, x in { -1, 1 } do -- 金の しゃちほこ
			rod(f, "Shachi", b + V(x * 6, 56, 0), b + V(x * 8, 61, 0), 1.4, rgb(236, 190, 90), M.Metal)
		end
	end
end

-- 城の 屋根：かわらの すじ・しっくいの かべ・金の かざり・狐火の とうろう
local function castle(f: Instance, c: Vector3, st: any)
	local W = st.Main.W
	local TILE, TILE2, GOLD = rgb(46, 52, 76), rgb(74, 82, 112), rgb(226, 180, 84)
	local function eaves(o: Vector3, w: number, y: number)
		local n = math.floor(w / 2.4)
		for i = 0, n do
			local x = (i / n - 0.5) * (w - 1.2)
			part(f, "Tile", V(1.4, 1.5, 1.5), CN(o + V(x, y, 9.1)) * R(0, 90, 0), i % 2 == 0 and TILE2 or TILE, M.Slate, Enum.PartType.Cylinder)
		end
		for _, s in { -1, 1 } do -- 反った はし
			part(f, "EaveTip", V(3.4, 1.1, 3), CN(o + V(s * (w / 2 + 0.9), y + 0.75, 7.6)) * R(0, 0, s * 26), TILE2, M.Slate)
			ball(f, "EaveGold", o + V(s * (w / 2 + 2.4), y + 1.5, 8.4), 0.9, GOLD, M.Metal)
		end
	end
	eaves(c, W, -1.2)
	for _, s in st.Soft do
		eaves(c + V(s.X, s.Y, 0), s.W, -1.1)
	end
	-- 天守の 上の かい（足場の 下に つづく）
	part(f, "Plaster", V(W * 0.76, 13, 9), CN(c + V(0, -12.4, 3)), rgb(188, 196, 216))
	for i = -5, 5 do
		part(f, "Beam", V(0.9, 13, 0.5), CN(c + V(i * W * 0.074, -12.4, 7.7)), rgb(44, 34, 38), M.Wood)
	end
	for _, y in { -7, -13, -18.4 } do
		part(f, "Beam", V(W * 0.77, 0.9, 0.6), CN(c + V(0, y, 7.75)), rgb(44, 34, 38), M.Wood)
	end
	for _, x in { -3, -1, 1, 3 } do
		part(f, "Shoji", V(W * 0.062, 4.6, 0.3), CN(c + V(x * W * 0.111, -10, 7.6)), rgb(255, 208, 134), M.Neon).Transparency = 0.12
	end
	part(f, "LowRoof", V(W * 0.9, 1.8, 15), CN(c + V(0, -19.8, 1)), TILE, M.Slate)
	-- 狐火の とうろう（左右の はし。うしろに おいて じゃまを しない）
	for _, s in { -1, 1 } do
		local o = c + V(s * (W / 2 - 4), 0, -7.6)
		part(f, "LampBase", V(2.6, 1, 2.6), CN(o + V(0, 0.5, 0)), rgb(112, 118, 134), M.Slate)
		pole(f, "LampPole", o + V(0, 1, 0), 3, 1.1, rgb(112, 118, 134), M.Slate)
		part(f, "LampTop", V(3, 0.7, 3), CN(o + V(0, 4.3, 0)), rgb(112, 118, 134), M.Slate)
		local fire = ball(f, "FoxFire", o + V(0, 5.6, 0), 1.9, rgb(110, 200, 255), M.Neon)
		fire.Transparency = 0.15
		light(fire, rgb(110, 190, 255), 20, 2)
		part(f, "LampRoof", V(4, 0.8, 4), CN(o + V(0, 7.2, 0)), TILE, M.Slate)
		local fl = Instance.new("ParticleEmitter")
		fl.Texture = "rbxasset://textures/particles/fire_main.dds"
		fl.Color = ColorSequence.new(rgb(190, 235, 255), rgb(60, 130, 255))
		fl.LightEmission, fl.Rate, fl.Lifetime, fl.Speed = 0.8, 12, NumberRange.new(0.5, 0.9), NumberRange.new(2, 4)
		fl.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.8), NumberSequenceKeypoint.new(1, 0.2) })
		fl.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
		fl.Parent = fire
	end
end

-- 足場を その場所らしく（ふちの 岩・氷・はっぱ など）
local function dress(f: Instance, c: Vector3, st: any, L: Look)
	local rnd = Random.new(7)
	local W, H = st.Main.W, st.Main.H
	if st.Theme == "moon" then
		castle(f, c, st)
	elseif L.skin == "steel" or L.skin == "stripe" then
		for i = -3, 3 do
			part(f, "Girder", V(1.2, H + 1, 0.6), CN(c + V(i * W / 6.6, -H / 2 - 0.4, 9.1)), L.under:Lerp(Color3.new(1, 1, 1), 0.18), M.Metal)
		end
	else
		for i = 1, 16 do -- 下の 岩の かたまり（まっすぐな 箱に 見せない）
			local u = (i - 0.5) / 16 * 2 - 1
			local h = H + (1 - math.abs(u)) * 12
			part(f, "Chunk", V(W / 13, h, 9), CN(c + V(u * W * 0.48, -1.2 - h / 2, 4.2)) * R(rnd:NextNumber(-4, 4), rnd:NextNumber(-14, 14), u * -7), L.under:Lerp(Color3.new(0, 0, 0), rnd:NextNumber(0, 0.22)), L.underMat)
		end
	end
	for _, s in st.Soft do
		local p = c + V(s.X, s.Y - 1.6, 0)
		if L.skin == "wood" or L.skin == "roof" then
			for _, x in { -1, 1 } do
				rod(f, "Brace", p + V(x * s.W * 0.42, 0.4, 3), p + V(x * s.W * 0.2, -2.4, 3), 0.8, L.under, M.Wood)
			end
		elseif L.skin == "cloud" then
			for k = -2, 2 do
				ball(f, "SoftCloud", p + V(k * s.W * 0.2, 0.1, 1), 4.4 - math.abs(k) * 0.6, rgb(255, 255, 255))
			end
		elseif L.skin == "ice" then
			for k = -2, 2 do
				gem(f, p + V(k * s.W * 0.2, 0.6, 3), R(180, 0, 0), 1 + (k % 2) * 0.9, 0.9, L.under, M.Glass)
			end
		elseif L.skin == "leaf" then
			for k = -2, 2 do
				part(f, "SoftLeaf", V(s.W * 0.26, 0.4, 3), CN(p + V(k * s.W * 0.21, 0, 4.6)) * R(34, k * 12, k * -8), k % 2 == 0 and rgb(98, 178, 80) or rgb(70, 146, 66), M.LeafyGrass)
			end
		elseif L.skin == "rock" then
			for k = -1, 1 do
				part(f, "SoftRock", V(s.W * 0.34, 2.6 - math.abs(k), 6), CN(p + V(k * s.W * 0.27, -0.5, 0)) * R(0, k * 12, k * -9), L.under, L.underMat)
			end
		elseif L.skin == "goo" then
			for k = -1, 1 do
				ball(f, "SoftGoo", p + V(k * s.W * 0.3, 0, 4.4), 2 - math.abs(k) * 0.4, rgb(82, 184, 40)).Reflectance = 0.08
			end
		end
	end
end

function ThemeStages.build(f: Instance, c: Vector3, st: any, image: string?): boolean
	local L = ThemeStages.LOOK[st.Theme]
	local fn = THEME[st.Theme]
	if not L or not fn then
		return false
	end
	sky(f, c, L, image)
	-- 絵が ある ときは、絵の 中に 木・磁石・風車などが あるので 大きな 3Dの かざりは 出さない（二重に 見える）
	if not image or image == "" then
		fn(f, c, L, st.Main.W)
	end
	dress(f, c, st, L)
	air(f, c, L)
	return true
end

return ThemeStages
