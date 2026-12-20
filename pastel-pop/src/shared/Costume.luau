--!strict
-- きせかえの 3D パーツを その場で 組み立てて キャラに くっつける（サーバーでも ロビーの見本でも使える）
local CostumeConfig = require(script.Parent:WaitForChild("Config"):WaitForChild("CostumeConfig"))

local Costume = {}
Costume.PREFIX = "PP_Costume_"

local PINK = Color3.fromRGB(255, 150, 195)
local PINK_D = Color3.fromRGB(255, 105, 165)
local WHITE = Color3.fromRGB(255, 252, 255)
local GOLD = Color3.fromRGB(255, 210, 90)
local LAV = Color3.fromRGB(200, 170, 255)

local function mk(m: Model, size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?, mat: Enum.Material?, cls: string?): BasePart
	local p: BasePart
	if cls == "Wedge" then
		p = Instance.new("WedgePart")
	else
		local q = Instance.new("Part")
		if shape then
			q.Shape = shape
		end
		p = q
	end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.Anchored = true
	p.Parent = m
	return p
end

local BALL = Enum.PartType.Ball
local CYL = Enum.PartType.Cylinder

-- 各パーツを作る：base は くっつける体の CFrame（あたま／せなか）、s は あたまの大きさ
local Build: { [string]: (Model, CFrame, number) -> () } = {}

Build.ribbon = function(m, head, s)
	local c = head * CFrame.new(0, s * 0.42, s * 0.25)
	for _, sx in { -1, 1 } do
		mk(m, Vector3.new(s * 0.62, s * 0.42, s * 0.22), c * CFrame.new(sx * s * 0.3, 0, 0) * CFrame.Angles(0, 0, math.rad(sx * 18)), PINK, BALL)
		mk(m, Vector3.new(s * 0.18, s * 0.42, s * 0.14), c * CFrame.new(sx * s * 0.18, -s * 0.22, s * 0.04) * CFrame.Angles(0, 0, math.rad(sx * -20)), PINK_D)
	end
	mk(m, Vector3.new(s * 0.24, s * 0.24, s * 0.24), c, PINK_D, BALL)
end

Build.cat_ears = function(m, head, s)
	for _, sx in { -1, 1 } do
		local c = head * CFrame.new(sx * s * 0.3, s * 0.62, 0) * CFrame.Angles(0, 0, math.rad(sx * -14))
		mk(m, Vector3.new(s * 0.14, s * 0.42, s * 0.36), c * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(255, 205, 225), nil, nil, "Wedge")
		mk(m, Vector3.new(s * 0.08, s * 0.28, s * 0.22), c * CFrame.new(0, -s * 0.04, -s * 0.04) * CFrame.Angles(0, math.rad(90), 0), PINK_D, nil, nil, "Wedge")
	end
end

Build.bunny_ears = function(m, head, s)
	for _, sx in { -1, 1 } do
		local c = head * CFrame.new(sx * s * 0.22, s * 0.95, 0) * CFrame.Angles(math.rad(-8), 0, math.rad(sx * -10))
		mk(m, Vector3.new(s * 0.3, s * 0.95, s * 0.16), c, WHITE, BALL)
		mk(m, Vector3.new(s * 0.16, s * 0.7, s * 0.06), c * CFrame.new(0, 0, -s * 0.07), PINK, BALL)
	end
end

Build.tiara = function(m, head, s)
	local c = head * CFrame.new(0, s * 0.5, -s * 0.12)
	for i = -2, 2 do
		local a = math.rad(i * 22)
		local h = i == 0 and s * 0.3 or s * 0.18
		mk(m, Vector3.new(s * 0.12, h, s * 0.06), c * CFrame.Angles(0, a, 0) * CFrame.new(0, h / 2, -s * 0.45), GOLD, nil, Enum.Material.Metal)
	end
	mk(m, Vector3.new(s * 1.0, s * 0.08, s * 0.06), c * CFrame.new(0, 0, -s * 0.42), GOLD, nil, Enum.Material.Metal)
	mk(m, Vector3.new(s * 0.16, s * 0.16, s * 0.1), c * CFrame.new(0, s * 0.2, -s * 0.5), Color3.fromRGB(255, 120, 200), BALL, Enum.Material.Neon)
end

Build.star_pack = function(m, back, s)
	local c = back * CFrame.new(0, s * 0.1, s * 0.62)
	mk(m, Vector3.new(s * 1.3, s * 1.3, s * 0.7), c, PINK, BALL)
	for i = 0, 4 do
		local a = math.rad(i * 72)
		mk(m, Vector3.new(s * 0.2, s * 0.42, s * 0.12), c * CFrame.new(0, 0, s * 0.36) * CFrame.Angles(0, 0, a) * CFrame.new(0, s * 0.18, 0), GOLD)
	end
	mk(m, Vector3.new(s * 0.3, s * 0.3, s * 0.16), c * CFrame.new(0, 0, s * 0.38), GOLD, BALL)
	for _, sx in { -1, 1 } do
		mk(m, Vector3.new(s * 0.12, s * 1.0, s * 0.08), back * CFrame.new(sx * s * 0.42, s * 0.1, -s * 0.32), PINK_D)
	end
end

local function wing(m: Model, base: CFrame, s: number, sx: number, color: Color3, mat: Enum.Material?, tr: number?)
	local c = base * CFrame.new(sx * s * 0.3, s * 0.3, s * 0.55) * CFrame.Angles(0, math.rad(sx * -28), 0)
	local parts = {
		mk(m, Vector3.new(s * 1.3, s * 0.62, s * 0.12), c * CFrame.new(sx * s * 0.62, s * 0.4, 0) * CFrame.Angles(0, 0, math.rad(sx * 18)), color, BALL, mat),
		mk(m, Vector3.new(s * 1.1, s * 0.5, s * 0.12), c * CFrame.new(sx * s * 0.58, s * 0.02, 0.01) * CFrame.Angles(0, 0, math.rad(sx * 4)), color, BALL, mat),
		mk(m, Vector3.new(s * 0.85, s * 0.42, s * 0.12), c * CFrame.new(sx * s * 0.5, -s * 0.32, 0.02) * CFrame.Angles(0, 0, math.rad(sx * -12)), color, BALL, mat),
	}
	for _, p in parts do
		p.Transparency = tr or 0
	end
end

Build.angel_wings = function(m, back, s)
	for _, sx in { -1, 1 } do
		wing(m, back, s, sx, WHITE)
	end
end

Build.fairy_wings = function(m, back, s)
	for _, sx in { -1, 1 } do
		local c = back * CFrame.new(sx * s * 0.25, s * 0.25, s * 0.55) * CFrame.Angles(0, math.rad(sx * -25), 0)
		local up = mk(m, Vector3.new(s * 1.2, s * 0.9, s * 0.06), c * CFrame.new(sx * s * 0.6, s * 0.4, 0) * CFrame.Angles(0, 0, math.rad(sx * 30)), LAV, BALL, Enum.Material.Glass)
		up.Transparency = 0.3
		local lo = mk(m, Vector3.new(s * 0.8, s * 0.6, s * 0.06), c * CFrame.new(sx * s * 0.42, -s * 0.36, 0.02) * CFrame.Angles(0, 0, math.rad(sx * -32)), Color3.fromRGB(255, 180, 225), BALL, Enum.Material.Glass)
		lo.Transparency = 0.3
	end
end

Build.snow_beanie = function(m, head, s)
	local c = head * CFrame.new(0, s * 0.32, 0)
	local cap = mk(m, Vector3.new(s * 1.12, s * 0.9, s * 1.12), c * CFrame.new(0, s * 0.12, 0), Color3.fromRGB(170, 215, 255), BALL, Enum.Material.Fabric)
	local _ = cap
	-- ふち（白いもこもこ）
	mk(m, Vector3.new(s * 0.26, s * 1.18, s * 1.18), c * CFrame.new(0, -s * 0.12, 0) * CFrame.Angles(0, 0, math.rad(90)), WHITE, CYL, Enum.Material.Fabric)
	-- ぽんぽん
	mk(m, Vector3.new(s * 0.36, s * 0.36, s * 0.36), c * CFrame.new(0, s * 0.62, 0), WHITE, BALL, Enum.Material.Fabric)
	-- ゆきの結晶（前）
	local f = c * CFrame.new(0, s * 0.18, -s * 0.55)
	for i = 0, 2 do
		mk(m, Vector3.new(s * 0.05, s * 0.3, s * 0.04), f * CFrame.Angles(0, 0, math.rad(i * 60)), WHITE, nil, Enum.Material.Neon)
	end
end

Build.halo = function(m, head, s)
	local c = head * CFrame.new(0, s * 0.95, 0)
	local n = 14
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		mk(m, Vector3.new(s * 0.16, s * 0.16, s * 0.16), c * CFrame.new(math.cos(a) * s * 0.45, 0, math.sin(a) * s * 0.45), GOLD, BALL, Enum.Material.Neon)
	end
end

-- 体の どこに つけるか
local ATTACH = { Head = "Head", Float = "Head", Back = "UpperTorso" }

function Costume.clear(char: Instance, slot: string?)
	for _, c in char:GetChildren() do
		if c:IsA("Model") and c.Name:sub(1, #Costume.PREFIX) == Costume.PREFIX then
			if not slot or c.Name == Costume.PREFIX .. slot then
				c:Destroy()
			end
		end
	end
end

-- 1つ つける（同じ場所のは はずす）。できた Model を返す
function Costume.attach(char: Model, id: string): Model?
	local def = CostumeConfig.get(id)
	local fn = def and Build[id]
	if not def or not fn then
		return nil
	end
	local partName = ATTACH[def.Slot]
	local att = char:FindFirstChild(partName) or (partName == "UpperTorso" and char:FindFirstChild("Torso")) or nil
	local head = char:FindFirstChild("Head") :: BasePart?
	if not att or not att:IsA("BasePart") or not head then
		return nil
	end
	Costume.clear(char, def.Slot)
	local m = Instance.new("Model")
	m.Name = Costume.PREFIX .. def.Slot
	m:SetAttribute("CostumeId", id)
	local s = math.max(1, head.Size.Y)
	fn(m, (att :: BasePart).CFrame, s)
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			local w = Instance.new("WeldConstraint")
			w.Part0 = att :: BasePart
			w.Part1 = p
			w.Parent = p
			p.Anchored = false
		end
	end
	m.Parent = char
	return m
end

-- 着ているもの { Head = id?, Back = id?, Float = id? } を まとめて反映
function Costume.apply(char: Model, wearing: { [string]: string }?)
	Costume.clear(char)
	if not wearing then
		return
	end
	for _, slot in CostumeConfig.Slots do
		local id = wearing[slot]
		if id then
			Costume.attach(char, id)
		end
	end
end

return Costume
