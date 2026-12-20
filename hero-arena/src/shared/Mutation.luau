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
