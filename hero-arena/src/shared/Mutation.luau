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

-- かぜ ウインド：せなかに 風の 刃の つばさ・うでに 竜巻の リング・足に 小さな はね・たなびく マフラー
function Build.wind(m: Model, char: Model)
	local W = rgb(110, 255, 205)
	local DEEP = rgb(20, 150, 140)
	local WHITE = rgb(235, 255, 250)
	local tor = find(char, { "UpperTorso", "Torso" })
	if tor then
		local back = tor.Size.Z / 2 + 0.15
		-- 風の 刃の つばさ（左右 3まいずつ、上に むかって ひろがる）
		for _, sx in { -1, 1 } do
			for i = 0, 2 do
				local len = 2.3 - i * 0.45
				local cf = CFrame.new(sx * 0.35, 0.45 - i * 0.25, back + 0.1) * CFrame.Angles(math.rad(-12), math.rad(sx * 18), math.rad(sx * (58 - i * 26))) * CFrame.new(0, len / 2, 0)
				local blade = mk(m, tor, Vector3.new(0.1, len, 0.55), cf, i == 0 and WHITE or W, Enum.Material.Glass, nil, "Wedge")
				blade.Transparency = 0.15
				mk(m, tor, Vector3.new(0.12, len * 0.92, 0.12), cf * CFrame.new(0, 0, -0.22), DEEP, Enum.Material.Neon).Transparency = 0.1
			end
		end
		-- 首の マフラー ＋ うしろへ たなびく 2本
		mk(m, tor, Vector3.new(tor.Size.X * 0.85, 0.4, tor.Size.Z + 0.35), CFrame.new(0, tor.Size.Y / 2 - 0.05, 0), DEEP, Enum.Material.SmoothPlastic)
		for k, sx in { -1, 1 } do
			for i = 0, 3 do
				local w = 0.42 - i * 0.07
				mk(m, tor, Vector3.new(w, 0.12, 0.75), CFrame.new(sx * 0.18, tor.Size.Y / 2 - 0.15 - i * 0.05 + k * 0.05, back + 0.35 + i * 0.62) * CFrame.Angles(math.rad(-8 - i * 6), math.rad(sx * 6), 0), i == 3 and W or DEEP, i == 3 and Enum.Material.Neon or Enum.Material.SmoothPlastic)
			end
		end
		-- むねの 風の コア
		local core = mk(m, tor, Vector3.new(0.55, 0.55, 0.2), CFrame.new(0, 0.15, -tor.Size.Z / 2 - 0.08) * CFrame.Angles(0, 0, math.rad(45)), W, Enum.Material.Neon)
		core.Transparency = 0.1
	end
	-- うでの 竜巻（ななめの 細い リングを 3本 かさねる）
	for _, n in { "RightLowerArm", "LeftLowerArm", "Right Arm", "Left Arm" } do
		local a = find(char, { n })
		if a then
			local y = a.Size.Y > 1.5 and -a.Size.Y * 0.25 or 0
			for i = 0, 2 do
				local d = 1.25 + i * 0.22
				local r = mk(m, a, Vector3.new(0.06, d, d), CFrame.new(0, y + (i - 1) * 0.22, 0) * CFrame.Angles(math.rad(i * 25 - 25), math.rad(i * 60), math.rad(90)), i == 1 and WHITE or W, Enum.Material.Neon, Enum.PartType.Cylinder)
				r.Transparency = 0.45 + i * 0.1
			end
		end
	end
	-- 足首の 小さな はね
	for _, n in { "RightFoot", "LeftFoot", "Right Leg", "Left Leg" } do
		local a = find(char, { n })
		if a then
			local y = a.Size.Y > 1.5 and -a.Size.Y / 2 + 0.6 or 0.15
			for _, sx in { -1, 1 } do
				mk(m, a, Vector3.new(0.08, 0.7, 0.45), CFrame.new(sx * (a.Size.X / 2 + 0.05), y, 0.15) * CFrame.Angles(math.rad(-40), 0, math.rad(sx * 20)), WHITE, Enum.Material.Glass, nil, "Wedge").Transparency = 0.1
			end
		end
	end
	-- 頭の よこへ ながれる ヒレ
	local head = find(char, { "Head" })
	if head then
		local sz = head.Size.Y
		for _, sx in { -1, 1 } do
			mk(m, head, Vector3.new(0.08 * sz, 0.35 * sz, 0.7 * sz), CFrame.new(sx * 0.52 * sz, 0.1 * sz, 0.25 * sz) * CFrame.Angles(math.rad(-25), 0, 0), W, Enum.Material.Neon, nil, "Wedge").Transparency = 0.1
		end
	end
	-- 足もとに ゆるい 風の すじ
	local root = find(char, { "HumanoidRootPart" })
	if root then
		local at = Instance.new("Attachment")
		at.Name = "HA_WindAt"
		at.Position = Vector3.new(0, -2.4, 0)
		at.Parent = root
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "HA_Wind"
		pe.Color = ColorSequence.new(WHITE, W)
		pe.LightEmission = 0.6
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
		pe.Lifetime = NumberRange.new(0.4, 0.7)
		pe.Speed = NumberRange.new(4, 8)
		pe.SpreadAngle = Vector2.new(180, 20)
		pe.Rate = 12
		pe.Parent = at
		local tag = Instance.new("ObjectValue")
		tag.Name = "HA_Extra"
		tag.Value = at
		tag.Parent = m
	end
end

-- ギャラクシー：ほしぞらの よろい・白い バイザー・まわる 3つの わく星
function Build.galaxy(m: Model, char: Model)
	local NAVY = rgb(40, 25, 90)
	local GOLD = rgb(240, 190, 70)
	local SILVER = rgb(210, 215, 230)
	local CY = rgb(110, 230, 255)
	local head = find(char, { "Head" })
	if head then
		local sz = head.Size.Y
		local helm = mk(m, head, Vector3.new(1.18 * sz, 1.08 * sz, 1.15 * sz), CFrame.new(0, 0.05 * sz, 0), NAVY, Enum.Material.Glass, Enum.PartType.Ball)
		helm.Transparency = 0.1
		mk(m, head, Vector3.new(0.85 * sz, 0.18 * sz, 0.2 * sz), CFrame.new(0, 0.08 * sz, -0.52 * sz), rgb(240, 250, 255), Enum.Material.Neon)
		mk(m, head, Vector3.new(0.12 * sz, 0.5 * sz, 0.9 * sz), CFrame.new(0, 0.5 * sz, 0), SILVER, Enum.Material.Metal)
	end
	local tor = find(char, { "UpperTorso", "Torso" })
	if tor then
		mk(m, tor, Vector3.new(tor.Size.X + 0.15, 0.45, tor.Size.Z + 0.25), CFrame.new(0, tor.Size.Y / 2 - 0.15, 0), SILVER, Enum.Material.Metal)
		mk(m, tor, Vector3.new(0.7, 0.35, 0.2), CFrame.new(0, tor.Size.Y / 2 - 0.45, -tor.Size.Z / 2 - 0.12) * CFrame.Angles(0, 0, math.rad(45)), GOLD, Enum.Material.Metal)
		-- 星座の 線
		for i, v in { { -0.35, 0.1, 30 }, { 0.2, -0.15, -40 }, { 0.05, 0.35, 75 } } do
			mk(m, tor, Vector3.new(0.06, 0.6, 0.06), CFrame.new(v[1], v[2], -tor.Size.Z / 2 - 0.04) * CFrame.Angles(0, 0, math.rad(v[3])), CY, Enum.Material.Neon)
			mk(m, tor, Vector3.new(0.16, 0.16, 0.16), CFrame.new(v[1], v[2] + 0.3, -tor.Size.Z / 2 - 0.06), rgb(255, 255, 255), Enum.Material.Neon, Enum.PartType.Ball)
		end
		-- まわる わく星（サーバーは 置くだけ。見る人の 画面で まわす：HA_Orbit）
		local colors = { rgb(240, 120, 220), rgb(110, 190, 255), rgb(255, 180, 70) }
		for i, c in colors do
			local pl = mk(m, tor, Vector3.new(0.55, 0.55, 0.55), CFrame.new(math.cos(i * 2.1) * 2.2, (i - 2) * 0.6, math.sin(i * 2.1) * 2.2), c, Enum.Material.Neon, Enum.PartType.Ball)
			pl.Name = "HA_Orbit"
			pl:SetAttribute("Phase", i * 2.1)
			pl:SetAttribute("H", (i - 2) * 0.6)
			-- 見る人の 画面で C0 を うごかして まわす
			local wc = pl:FindFirstChildOfClass("WeldConstraint")
			if wc then
				wc:Destroy()
			end
			local w = Instance.new("Weld")
			w.Name = "OrbitWeld"
			w.Part0 = tor
			w.Part1 = pl
			w.C0 = CFrame.new(math.cos(i * 2.1) * 2.2, (i - 2) * 0.6, math.sin(i * 2.1) * 2.2)
			w.Parent = pl
			local ring = mk(m, pl, Vector3.new(0.05, 1, 1), CFrame.Angles(0, 0, math.rad(70)), rgb(255, 255, 255), Enum.Material.Neon, Enum.PartType.Cylinder)
			ring.Transparency = 0.5
		end
	end
	for _, h in hands(char) do
		local base = bottomOf(h)
		mk(m, h, Vector3.new(h.Size.X + 0.3, 0.55, h.Size.Z + 0.3), base * CFrame.new(0, 0.25, 0), GOLD, Enum.Material.Metal)
		local g = mk(m, h, Vector3.new(0.7, 0.7, 0.7), base * CFrame.new(0, -0.4, 0), rgb(200, 120, 255), Enum.Material.Neon, Enum.PartType.Ball)
		g.Transparency = 0.35
	end
	for _, n in { "RightLowerLeg", "LeftLowerLeg", "Right Leg", "Left Leg" } do
		local a = find(char, { n })
		if a then
			mk(m, a, Vector3.new(a.Size.X + 0.25, a.Size.Y * 0.55, a.Size.Z + 0.25), CFrame.new(0, -a.Size.Y * 0.18, 0), SILVER, Enum.Material.Metal)
			mk(m, a, Vector3.new(a.Size.X + 0.3, 0.14, a.Size.Z + 0.3), CFrame.new(0, a.Size.Y * 0.12, 0), GOLD, Enum.Material.Metal)
		end
	end
	local root = find(char, { "HumanoidRootPart" })
	if root then
		local sp = Instance.new("ParticleEmitter")
		sp.Name = "HA_Stars"
		sp.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sp.Color = ColorSequence.new(rgb(255, 255, 255), rgb(180, 140, 255))
		sp.LightEmission = 1
		sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0) })
		sp.Lifetime = NumberRange.new(0.6, 1)
		sp.Speed = NumberRange.new(0.5, 1.5)
		sp.SpreadAngle = Vector2.new(180, 180)
		sp.Rate = 10
		sp.Parent = root
		local tag = Instance.new("ObjectValue")
		tag.Name = "HA_Extra"
		tag.Value = sp
		tag.Parent = m
	end
end

-- シャドウ：くろい からだ・むらさきの 目と りんかく・たなびく スカーフ・足もとの 影の ほのお
function Build.shadow(m: Model, char: Model)
	local BLACK = rgb(18, 12, 26)
	local VIO = rgb(190, 90, 255)
	local SCARF = rgb(90, 40, 130)
	-- からだを 黒く（見た目だけ。元の 色は もどせるよう 属性に のこす）
	for _, d in char:GetChildren() do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			if d:GetAttribute("HA_OrigColor") == nil then
				d:SetAttribute("HA_OrigColor", d.Color)
			end
			d.Color = BLACK
		end
	end
	local hl = Instance.new("Highlight")
	hl.Name = "HA_ShadowHL"
	hl.FillTransparency = 1
	hl.OutlineColor = VIO
	hl.OutlineTransparency = 0.1
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Adornee = char
	hl.Parent = m
	local head = find(char, { "Head" })
	if head then
		local sz = head.Size.Y
		local mask = mk(m, head, Vector3.new(1.12 * sz, 1.08 * sz, 1.12 * sz), CFrame.new(0, 0.03 * sz, 0), BLACK, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		mask.Name = "Mask"
		for _, sx in { -1, 1 } do
			mk(m, head, Vector3.new(0.3 * sz, 0.1 * sz, 0.1 * sz), CFrame.new(sx * 0.2 * sz, 0.1 * sz, -0.53 * sz) * CFrame.Angles(0, 0, math.rad(sx * -14)), VIO, Enum.Material.Neon, nil, "Wedge")
		end
	end
	local tor = find(char, { "UpperTorso", "Torso" })
	if tor then
		mk(m, tor, Vector3.new(tor.Size.X * 0.9, 0.45, tor.Size.Z + 0.35), CFrame.new(0, tor.Size.Y / 2 - 0.05, 0), SCARF, Enum.Material.Fabric)
		for i = 0, 3 do
			mk(m, tor, Vector3.new(0.5 - i * 0.08, 0.12, 0.8), CFrame.new(0.25, tor.Size.Y / 2 - 0.15 - i * 0.12, tor.Size.Z / 2 + 0.4 + i * 0.68) * CFrame.Angles(math.rad(-12 - i * 8), math.rad(10), math.rad(i * 8)), i == 3 and VIO or SCARF, i == 3 and Enum.Material.Neon or Enum.Material.Fabric)
		end
		mk(m, tor, Vector3.new(0.08, tor.Size.Y * 0.8, 0.06), CFrame.new(0.25, 0, -tor.Size.Z / 2 - 0.03) * CFrame.Angles(0, 0, math.rad(30)), VIO, Enum.Material.Neon)
	end
	-- 足もとの 影の ほのお
	local root = find(char, { "HumanoidRootPart" })
	if root then
		local at = Instance.new("Attachment")
		at.Name = "HA_ShadowAt"
		at.Position = Vector3.new(0, -2.6, 0)
		at.Parent = root
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "HA_ShadowFire"
		pe.Texture = "rbxasset://textures/particles/fire_main.dds"
		pe.Color = ColorSequence.new(rgb(150, 60, 230), rgb(20, 0, 40))
		pe.LightEmission = 0.2
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 0.2) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		pe.Lifetime = NumberRange.new(0.35, 0.6)
		pe.Speed = NumberRange.new(2, 5)
		pe.SpreadAngle = Vector2.new(30, 30)
		pe.EmissionDirection = Enum.NormalId.Top
		pe.Rate = 35
		pe.Parent = at
		local tag = Instance.new("ObjectValue")
		tag.Name = "HA_Extra"
		tag.Value = at
		tag.Parent = m
	end
end

------------------------------------------------------------ 全身の 3D コスチューム（Costumes.rbxm。tools/costume で つくる）
local REF: { [string]: Vector3 } = {
	Head = Vector3.new(1.159, 1.182, 1.161), UpperTorso = Vector3.new(1.943, 1.698, 1.004), LowerTorso = Vector3.new(1.991, 0.401, 1.004),
	UpperArm = Vector3.new(1.001, 1.242, 1.002), LowerArm = Vector3.new(1.001, 1.118, 1.002), Hand = Vector3.new(0.984, 0.316, 1.028),
	UpperLeg = Vector3.new(0.993, 1.363, 0.973), LowerLeg = Vector3.new(0.993, 1.301, 0.973), Foot = Vector3.new(1.009, 0.312, 1.001),
}

-- 体の 大きさに あわせる ばいりつ（細い アバターでも 形が くずれない ように はばを もたせる）
local function fit(part: BasePart, key: string): Vector3
	local ref = REF[(string.gsub(string.gsub(key, "^Right", ""), "^Left", ""))]
	local sz = part.Size
	local function c(v: number, k: number): number
		return math.max(v, 0.85 * k)
	end
	-- 全体の 大きさ（ボスは 2ばい など）を さきに はかる
	local all = sz.Y / ref.Y
	if key == "Head" then
		local u = math.clamp((sz.X / ref.X + sz.Y / ref.Y + sz.Z / ref.Z) / 3, 0.2, 12)
		return Vector3.new(u, u, u)
	end
	return Vector3.new(math.min(c(sz.X / ref.X, all), 1.25 * all), all, math.min(c(sz.Z / ref.Z, all), 1.25 * all))
end

-- もとの 体と そうびを かくす（はずした とき もどせる ように 属性に のこす）
local function hide(d: Instance)
	if (d:IsA("BasePart") and d.Name ~= "HumanoidRootPart") or d:IsA("Decal") then
		local x = d :: any
		if x:GetAttribute("HA_OrigT") == nil then
			x:SetAttribute("HA_OrigT", x.Transparency)
		end
		x.Transparency = 1
	elseif d:IsA("ParticleEmitter") or d:IsA("Fire") or d:IsA("Sparkles") or d:IsA("Smoke") then
		local x = d :: any
		if x.Enabled then
			x:SetAttribute("HA_WasOn", true)
			x.Enabled = false
		end
	end
end

local function hideBody(char: Model)
	for _, c in char:GetChildren() do
		if c:IsA("BasePart") then
			hide(c)
			for _, d in c:GetChildren() do
				if d:IsA("Decal") then
					hide(d)
				end
			end
		elseif c:IsA("Accessory") then
			for _, d in c:GetDescendants() do
				hide(d)
			end
		end
	end
end

local function showBody(char: Instance)
	for _, d in char:GetDescendants() do
		local t = d:GetAttribute("HA_OrigT")
		if typeof(t) == "number" then
			(d :: any).Transparency = t
			d:SetAttribute("HA_OrigT", nil)
		end
		if d:GetAttribute("HA_WasOn") then
			(d :: any).Enabled = true
			d:SetAttribute("HA_WasOn", nil)
		end
	end
end

local function weld(p: BasePart, att: BasePart, off: CFrame, name: string?)
	p.CFrame = att.CFrame * off
	local w = Instance.new("Weld")
	w.Name = name or "CostumeWeld"
	w.Part0 = att
	w.Part1 = p
	w.C0 = off
	w.Parent = p
end

local function extra(m: Model, x: Instance)
	local tag = Instance.new("ObjectValue")
	tag.Name = "HA_Extra"
	tag.Value = x
	tag.Parent = m
end

local function seq(a: number, b: number): NumberSequence
	return NumberSequence.new(a, b)
end

local function emitter(m: Model, att: BasePart, pos: Vector3, name: string, props: { [string]: any })
	local at = Instance.new("Attachment")
	at.Name = name .. "At"
	at.Position = pos
	at.Parent = att
	local pe = Instance.new("ParticleEmitter")
	pe.Name = name
	for k, v in props do
		(pe :: any)[k] = v
	end
	pe.Parent = at
	extra(m, at)
end

local function light(p: BasePart, c: Color3, range: number)
	local l = Instance.new("PointLight")
	l.Color = c
	l.Range = range
	l.Brightness = 1
	l.Parent = p
end

-- タイプごとの つぶ（こぶしの 炎・火花・星・影）
local function aura(m: Model, char: Model, job: string)
	local root = find(char, { "HumanoidRootPart" })
	local FIRE = "rbxasset://textures/particles/fire_main.dds"
	local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
	if job == "flame" or job == "volt" or job == "shadow" then
		for _, h in hands(char) do
			if job == "flame" then
				emitter(m, h, Vector3.new(0, -0.2, 0), "HA_HandFire", { Texture = FIRE, Color = ColorSequence.new(rgb(255, 210, 80), rgb(230, 50, 10)), LightEmission = 0.8, Size = seq(1.3, 0.2), Transparency = seq(0.25, 1), Lifetime = NumberRange.new(0.25, 0.45), Speed = NumberRange.new(2, 5), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(25, 25), Rate = 26 })
			elseif job == "volt" then
				emitter(m, h, Vector3.new(0, -0.2, 0), "HA_HandSpark", { Texture = SPARK, Color = ColorSequence.new(rgb(255, 255, 255), rgb(110, 220, 255)), LightEmission = 1, Size = seq(0.45, 0), Lifetime = NumberRange.new(0.15, 0.35), Speed = NumberRange.new(3, 8), SpreadAngle = Vector2.new(180, 180), Rate = 16 })
			end
		end
	end
	if not root then
		return
	end
	if job == "galaxy" then
		emitter(m, root, Vector3.zero, "HA_Stars", { Texture = SPARK, Color = ColorSequence.new(rgb(255, 255, 255), rgb(180, 140, 255)), LightEmission = 1, Size = seq(0.25, 0), Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), Rate = 10 })
	elseif job == "wind" then
		emitter(m, root, Vector3.new(0, -2.4, 0), "HA_Wind", { Color = ColorSequence.new(rgb(235, 255, 250), rgb(110, 255, 205)), LightEmission = 0.6, Size = seq(0.12, 0), Transparency = seq(0.3, 1), Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(4, 8), SpreadAngle = Vector2.new(180, 20), Rate = 12 })
	elseif job == "shadow" then
		emitter(m, root, Vector3.new(0, -2.6, 0), "HA_ShadowFire", { Texture = FIRE, Color = ColorSequence.new(rgb(150, 60, 230), rgb(20, 0, 40)), LightEmission = 0.2, Size = seq(1.1, 0.2), Transparency = seq(0.2, 1), Lifetime = NumberRange.new(0.35, 0.6), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(30, 30), EmissionDirection = Enum.NormalId.Top, Rate = 30 })
	elseif job == "ice" then
		emitter(m, root, Vector3.new(0, -1, 0), "HA_Frost", { Texture = SPARK, Color = ColorSequence.new(rgb(235, 250, 255), rgb(150, 220, 255)), LightEmission = 0.5, Size = seq(0.18, 0), Lifetime = NumberRange.new(0.8, 1.3), Speed = NumberRange.new(0.3, 1), Acceleration = Vector3.new(0, -1.5, 0), SpreadAngle = Vector2.new(180, 180), Rate = 6 })
	end
end

-- コスチュームを きせる。きせられなかったら false（R6 や テンプレートが ない とき）
local function costume(m: Model, char: Model, job: string): boolean
	local all = script.Parent:FindFirstChild("Costumes")
	local set = all and all:FindFirstChild(job)
	local tor = find(char, { "UpperTorso" })
	if not set or not tor then
		return false
	end
	local worn = 0
	for _, t in set:GetChildren() do
		local key = t:GetAttribute("Part")
		local off = t:GetAttribute("Off") :: Vector3
		if t:IsA("MeshPart") and typeof(key) == "string" then
			local orbit = string.match(key, "^Planet(%d)$")
			local att = if orbit then tor else find(char, { key })
			if att then
				local k = fit(att, if orbit then "UpperTorso" else key)
				if orbit then
					k = Vector3.one * k.Y
				end
				local p = t:Clone()
				p.Size = t.Size * k
				p.Parent = m
				worn += 1
				if orbit then
					local i = tonumber(orbit) :: number
					local h = (i - 2) * 0.6
					p.Name = "HA_Orbit"
					p:SetAttribute("Phase", i * 2.1)
					p:SetAttribute("H", h)
					weld(p, att, CFrame.new(math.cos(i * 2.1) * 2.2, h, math.sin(i * 2.1) * 2.2), "OrbitWeld")
				else
					weld(p, att, CFrame.new(off * k))
				end
			end
		end
	end
	-- 1つも つかなかったら 体を かくさない（とうめい人間に しない）
	if worn == 0 then
		return false
	end
	hideBody(char)
	aura(m, char, job)
	local lit = ({ flame = rgb(255, 150, 60), volt = rgb(120, 220, 255) } :: { [string]: Color3 })[job]
	if lit then
		light(tor, lit, 9)
		extra(m, tor:FindFirstChildOfClass("PointLight") :: Instance)
	end
	return true
end

function Mutation.clear(char: Instance)
	for _, c in char:GetChildren() do
		if c:IsA("Model") and c.Name == "Mutation" then
			for _, x in c:GetChildren() do
				if x:IsA("ObjectValue") and x.Name == "HA_Extra" and x.Value then
					x.Value:Destroy()
				end
			end
			c:Destroy()
		end
		if c:IsA("BasePart") or c:IsA("Accessory") then
			showBody(c)
			local t = c:GetAttribute("HA_OrigT")
			if typeof(t) == "number" and c:IsA("BasePart") then
				c.Transparency = t
				c:SetAttribute("HA_OrigT", nil)
			end
		end
		-- シャドウで 黒くした 色を もどす
		if c:IsA("BasePart") then
			local o = c:GetAttribute("HA_OrigColor")
			if typeof(o) == "Color3" then
				c.Color = o
				c:SetAttribute("HA_OrigColor", nil)
			end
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
	if not costume(m, char, job) then
		fn(m, char)
	end
end

return Mutation
