--!strict
-- 変異の 見た目（アバターに 3D パーツを くっつける）。サーバーが つける → みんなに 見える
local Mutation = {}
Mutation.TAG = "HA_Mutation"

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local function find(char: Model, names: { string }): BasePart?
	for _, n in names do
		local p = char:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			return p
		end
	end
	return nil
end

local function mk(m: Model, att: BasePart, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, shape: Enum.PartType?, cls: string?): BasePart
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
	p.CFrame = att.CFrame * cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Anchored = false
	p.CastShadow = false
	p.Parent = m
	local w = Instance.new("WeldConstraint")
	w.Part0 = att
	w.Part1 = p
	w.Parent = p
	return p
end

local function hands(char: Model): { BasePart }
	local out = {}
	local r = find(char, { "RightHand", "Right Arm" })
	local l = find(char, { "LeftHand", "Left Arm" })
	if r then
		table.insert(out, r)
	end
	if l then
		table.insert(out, l)
	end
	return out
end

local function bottomOf(p: BasePart): CFrame
	-- R6 の うでは 長いので 先っぽへ
	if p.Size.Y > 1.5 then
		return CFrame.new(0, -p.Size.Y / 2 + 0.3, 0)
	end
	return CFrame.new()
end

local Build = {}

-- 🐾 ビースト：ツメ・耳・しっぽ
function Build.beast(m: Model, char: Model)
	local CLAW = rgb(120, 235, 255)
	for _, h in hands(char) do
		local base = bottomOf(h)
		for i = -1, 1 do
			local c = mk(m, h, Vector3.new(0.18, 0.35, 1.6), base * CFrame.new(i * 0.28, -0.25, -0.9) * CFrame.Angles(math.rad(-18), 0, 0), CLAW, Enum.Material.Neon, nil, "Wedge")
			c.Name = "Claw"
		end
	end
	local head = find(char, { "Head" })
	if head then
		local s = head.Size.Y
		for _, sx in { -1, 1 } do
			mk(m, head, Vector3.new(0.25 * s, 0.5 * s, 0.42 * s), CFrame.new(sx * 0.32 * s, 0.55 * s, 0) * CFrame.Angles(0, 0, math.rad(-sx * 12)), rgb(70, 80, 110), Enum.Material.SmoothPlastic, nil, "Wedge")
			mk(m, head, Vector3.new(0.12 * s, 0.3 * s, 0.22 * s), CFrame.new(sx * 0.32 * s, 0.52 * s, -0.06 * s) * CFrame.Angles(0, 0, math.rad(-sx * 12)), CLAW, Enum.Material.Neon, nil, "Wedge")
		end
	end
	local tor = find(char, { "LowerTorso", "Torso" })
	if tor then
		local y = tor.Name == "Torso" and -0.6 or 0
		for i = 0, 3 do
			mk(m, tor, Vector3.new(0.4 - i * 0.05, 0.4 - i * 0.05, 0.6), CFrame.new(0, y + i * 0.28, 0.6 + i * 0.4) * CFrame.Angles(math.rad(35 + i * 10), 0, 0), i == 3 and CLAW or rgb(70, 80, 110), i == 3 and Enum.Material.Neon or Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		end
	end
end

-- 🔥 フレイム：手が もえる・うでに 光る わ
function Build.flame(m: Model, char: Model)
	for _, h in hands(char) do
		local base = bottomOf(h)
		local core = mk(m, h, Vector3.new(0.9, 0.9, 0.9), base, rgb(255, 150, 40), Enum.Material.Neon, Enum.PartType.Ball)
		core.Transparency = 0.35
		core.Name = "FireCore"
		local fire = Instance.new("Fire")
		fire.Heat = 6
		fire.Size = 3
		fire.Color = rgb(255, 120, 30)
		fire.SecondaryColor = rgb(255, 230, 90)
		fire.Parent = core
		local light = Instance.new("PointLight")
		light.Color = rgb(255, 150, 60)
		light.Range = 8
		light.Brightness = 1.2
		light.Parent = core
	end
	for _, n in { "RightLowerArm", "LeftLowerArm" } do
		local a = find(char, { n })
		if a then
			mk(m, a, Vector3.new(a.Size.X + 0.12, 0.18, a.Size.Z + 0.12), CFrame.new(0, 0.1, 0), rgb(255, 120, 30), Enum.Material.Neon)
		end
	end
end

-- 🧲 マグネット：赤と銀の ガントレット・青い 磁力の わ
function Build.magnet(m: Model, char: Model)
	local RED = rgb(225, 45, 60)
	local SILVER = rgb(215, 220, 230)
	for i, h in hands(char) do
		local base = bottomOf(h)
		mk(m, h, Vector3.new(h.Size.X + 0.35, 0.7, h.Size.Z + 0.35), base * CFrame.new(0, 0.1, 0), i == 1 and RED or rgb(60, 110, 235), Enum.Material.SmoothPlastic)
		for _, sx in { -1, 1 } do
			mk(m, h, Vector3.new(0.26, 0.5, 0.34), base * CFrame.new(sx * 0.32, -0.45, 0), SILVER, Enum.Material.Metal)
		end
		local ring = mk(m, h, Vector3.new(0.12, 1.5, 1.5), base * CFrame.new(0, -0.1, 0) * CFrame.Angles(0, 0, math.rad(90)), rgb(110, 190, 255), Enum.Material.Neon, Enum.PartType.Cylinder)
		ring.Transparency = 0.55
		ring.Name = "Field"
	end
	local tor = find(char, { "UpperTorso", "Torso" })
	if tor then
		mk(m, tor, Vector3.new(0.9, 0.9, 0.3), CFrame.new(0, 0.2, -tor.Size.Z / 2 - 0.1), RED, Enum.Material.Neon, Enum.PartType.Ball).Transparency = 0.2
	end
end

-- ねばねば スライム：むらさきの ゼリーの 手・したたる しずく
function Build.slime(m: Model, char: Model)
	local GOO = rgb(185, 90, 255)
	for _, h in hands(char) do
		local base = bottomOf(h)
		local b = mk(m, h, Vector3.new(1.25, 1.25, 1.25), base, GOO, Enum.Material.Glass, Enum.PartType.Ball)
		b.Transparency = 0.25
		mk(m, h, Vector3.new(0.45, 0.45, 0.45), base * CFrame.new(0.2, -0.75, 0), GOO, Enum.Material.Glass, Enum.PartType.Ball).Transparency = 0.25
	end
	local head = find(char, { "Head" })
	if head then
		local s = head.Size.Y
		local top = mk(m, head, Vector3.new(1.1 * s, 0.45 * s, 1.1 * s), CFrame.new(0, 0.5 * s, 0), GOO, Enum.Material.Glass, Enum.PartType.Ball)
		top.Transparency = 0.3
	end
	local tor = find(char, { "UpperTorso", "Torso" })
	if tor then
		mk(m, tor, Vector3.new(0.6, 0.6, 0.6), CFrame.new(0.3, -0.2, -tor.Size.Z / 2 - 0.1), rgb(120, 255, 140), Enum.Material.Neon, Enum.PartType.Ball).Transparency = 0.3
	end
end

-- でんき ボルト：うでに いなずま・手が 光る
function Build.volt(m: Model, char: Model)
	local Y = rgb(255, 230, 60)
	for _, h in hands(char) do
		local base = bottomOf(h)
		local core = mk(m, h, Vector3.new(0.8, 0.8, 0.8), base, Y, Enum.Material.Neon, Enum.PartType.Ball)
		core.Transparency = 0.3
		local l = Instance.new("PointLight")
		l.Color = Y
		l.Range = 7
		l.Brightness = 1.2
		l.Parent = core
		local sp = Instance.new("Sparkles")
		sp.SparkleColor = Y
		sp.Parent = core
	end
	for _, n in { "RightUpperArm", "LeftUpperArm", "Right Arm", "Left Arm" } do
		local a = find(char, { n })
		if a then
			for i = -1, 1, 2 do
				mk(m, a, Vector3.new(0.12, 0.6, a.Size.Z + 0.1), CFrame.new(i * 0.1, i * 0.15, 0) * CFrame.Angles(0, 0, math.rad(i * 35)), Y, Enum.Material.Neon)
			end
		end
	end
	local head = find(char, { "Head" })
	if head then
		local s = head.Size.Y
		for _, sx in { -1, 1 } do
			mk(m, head, Vector3.new(0.12 * s, 0.6 * s, 0.12 * s), CFrame.new(sx * 0.3 * s, 0.65 * s, 0) * CFrame.Angles(0, 0, math.rad(-sx * 25)), Y, Enum.Material.Neon)
		end
	end
end

-- しょくぶつ プラント：うでに まきつく ツタ・頭に 花
function Build.plant(m: Model, char: Model)
	local G = rgb(60, 180, 70)
	for _, n in { "RightLowerArm", "LeftLowerArm", "RightUpperArm", "LeftUpperArm", "Right Arm", "Left Arm" } do
		local a = find(char, { n })
		if a then
			for i = 0, 2 do
				mk(m, a, Vector3.new(a.Size.X + 0.14, 0.14, a.Size.Z + 0.14), CFrame.new(0, (i - 1) * a.Size.Y * 0.3, 0) * CFrame.Angles(0, 0, math.rad(20)), G, Enum.Material.Grass)
			end
		end
	end
	for _, h in hands(char) do
		local base = bottomOf(h)
		mk(m, h, Vector3.new(0.15, 0.9, 0.5), base * CFrame.new(0.3, -0.3, 0) * CFrame.Angles(0, 0, math.rad(-30)), rgb(90, 220, 90), Enum.Material.SmoothPlastic, nil, "Wedge")
	end
	local head = find(char, { "Head" })
	if head then
		local s = head.Size.Y
		local c = CFrame.new(0.35 * s, 0.55 * s, -0.1 * s)
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2
			mk(m, head, Vector3.new(0.28 * s, 0.1 * s, 0.28 * s), c * CFrame.new(math.cos(a) * 0.18 * s, 0, math.sin(a) * 0.18 * s), rgb(255, 120, 190), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		end
		mk(m, head, Vector3.new(0.16 * s, 0.14 * s, 0.16 * s), c * CFrame.new(0, 0.04 * s, 0), rgb(255, 230, 80), Enum.Material.Neon, Enum.PartType.Ball)
	end
end

-- こおり アイス：氷の こぶし・かたに とがった 氷
function Build.ice(m: Model, char: Model)
	local I = rgb(150, 225, 255)
	for _, h in hands(char) do
		local base = bottomOf(h)
		local f = mk(m, h, Vector3.new(h.Size.X + 0.4, 0.9, h.Size.Z + 0.4), base, I, Enum.Material.Glass)
		f.Transparency = 0.2
		for i = -1, 1 do
			mk(m, h, Vector3.new(0.2, 0.7, 0.2), base * CFrame.new(i * 0.25, 0, -0.45) * CFrame.Angles(math.rad(-90), 0, 0), rgb(220, 245, 255), Enum.Material.Glass, nil, "Wedge").Transparency = 0.15
		end
	end
	for _, n in { "RightUpperArm", "LeftUpperArm", "Right Arm", "Left Arm" } do
		local a = find(char, { n })
		if a then
			local sx = (string.find(n, "Right") and 1 or -1)
			for i = 0, 2 do
				mk(m, a, Vector3.new(0.3, 0.9 - i * 0.2, 0.3), CFrame.new(sx * 0.2, a.Size.Y / 2 + 0.2, (i - 1) * 0.3) * CFrame.Angles(0, 0, math.rad(-sx * (20 + i * 10))), I, Enum.Material.Glass, nil, "Wedge").Transparency = 0.15
			end
		end
	end
end

-- いわ ロック：岩の こぶし・マグマの ひび・かたの 岩
function Build.rock(m: Model, char: Model)
	local R = rgb(120, 100, 85)
	local LAVA = rgb(255, 120, 30)
	for _, h in hands(char) do
		local base = bottomOf(h)
		mk(m, h, Vector3.new(h.Size.X + 0.6, 1.1, h.Size.Z + 0.6), base * CFrame.Angles(0.2, 0.3, 0.1), R, Enum.Material.Slate)
		mk(m, h, Vector3.new(h.Size.X + 0.62, 0.12, h.Size.Z + 0.3), base * CFrame.new(0, 0.1, 0), LAVA, Enum.Material.Neon)
	end
	for _, n in { "RightUpperArm", "LeftUpperArm", "Right Arm", "Left Arm" } do
		local a = find(char, { n })
		if a then
			mk(m, a, Vector3.new(a.Size.X + 0.5, 0.7, a.Size.Z + 0.5), CFrame.new(0, a.Size.Y / 2, 0) * CFrame.Angles(0.3, 0.2, 0.2), R, Enum.Material.Slate)
		end
	end
	local tor = find(char, { "UpperTorso", "Torso" })
	if tor then
		mk(m, tor, Vector3.new(0.2, 1.1, 0.1), CFrame.new(0.2, 0, -tor.Size.Z / 2 - 0.02) * CFrame.Angles(0, 0, math.rad(25)), LAVA, Enum.Material.Neon)
	end
end

-- かぜ ウインド：足と うでに 風の わ・マフラー
function Build.wind(m: Model, char: Model)
	local W = rgb(120, 255, 210)
	for _, n in { "RightLowerLeg", "LeftLowerLeg", "Right Leg", "Left Leg", "RightLowerArm", "LeftLowerArm" } do
		local a = find(char, { n })
		if a then
			local r = mk(m, a, Vector3.new(0.1, 1.6, 1.6), CFrame.new(0, -a.Size.Y * 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)), W, Enum.Material.ForceField, Enum.PartType.Cylinder)
			r.Transparency = 0.2
		end
	end
	local tor = find(char, { "UpperTorso", "Torso" })
	if tor then
		mk(m, tor, Vector3.new(tor.Size.X + 0.2, 0.35, tor.Size.Z + 0.2), CFrame.new(0, tor.Size.Y / 2 - 0.1, 0), W, Enum.Material.SmoothPlastic)
		for i = 0, 2 do
			mk(m, tor, Vector3.new(0.5 - i * 0.1, 0.25, 0.9), CFrame.new(0.3, tor.Size.Y / 2 - 0.25 - i * 0.2, tor.Size.Z / 2 + 0.35 + i * 0.5) * CFrame.Angles(math.rad(-15), 0, 0), W, Enum.Material.SmoothPlastic)
		end
	end
end

function Mutation.clear(char: Instance)
	for _, c in char:GetChildren() do
		if c:IsA("Model") and c.Name == "Mutation" then
			c:Destroy()
		end
	end
end

function Mutation.apply(char: Model, job: string)
	Mutation.clear(char)
	local fn = Build[job]
	if not fn then
		return
	end
	local m = Instance.new("Model")
	m.Name = "Mutation"
	m:SetAttribute("Job", job)
	m.Parent = char
	fn(m, char)
end

return Mutation
