--!strict
-- 変異の 見た目（アバターに 3D パーツを くっつける）。サーバーが つける → みんなに 見える
local BossConfig = require(script.Parent:WaitForChild("Config"):WaitForChild("BossConfig"))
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
	local GOO = rgb(115, 225, 60)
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

-- クロノ：白い かぶと・水色の 目・背中の 歯車（3Dの 衣装が つかない R6 などの とき）
function Build.chrono(m: Model, char: Model)
	local PALE, GOLD, CY = rgb(232, 236, 244), rgb(222, 176, 84), rgb(110, 233, 255)
	local head = find(char, { "Head" })
	if head then
		local sz = head.Size.Y
		mk(m, head, Vector3.new(1.16 * sz, 1.1 * sz, 1.14 * sz), CFrame.new(0, 0.05 * sz, 0), PALE, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		mk(m, head, Vector3.new(0.7 * sz, 0.12 * sz, 0.2 * sz), CFrame.new(0, 0.08 * sz, -0.52 * sz), CY, Enum.Material.Neon)
	end
	local tor = find(char, { "UpperTorso", "Torso" })
	if tor then
		mk(m, tor, Vector3.new(0.3, 2.6, 2.6), CFrame.new(0, 0.3, tor.Size.Z / 2 + 0.3) * CFrame.Angles(0, math.rad(90), 0), GOLD, Enum.Material.Metal, Enum.PartType.Cylinder)
		mk(m, tor, Vector3.new(0.2, 0.8, 0.8), CFrame.new(0, 0.1, -tor.Size.Z / 2 - 0.08) * CFrame.Angles(0, math.rad(90), 0), CY, Enum.Material.Neon, Enum.PartType.Cylinder)
	end
	for _, h in hands(char) do
		mk(m, h, Vector3.new(0.5, 0.3, 0.5), bottomOf(h), GOLD, Enum.Material.Metal)
	end
end

-- オニ：赤い 顔・2本の 角・太鼓の かた（3Dの 衣装が つかない とき）
function Build.oni(m: Model, char: Model)
	local RED, BONE, GOLD = rgb(200, 34, 40), rgb(60, 56, 64), rgb(232, 180, 70)
	local head = find(char, { "Head" })
	if head then
		local sz = head.Size.Y
		mk(m, head, Vector3.new(1.12 * sz, 1.06 * sz, 1.1 * sz), CFrame.new(0, 0.03 * sz, 0), RED, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		for _, s in { -1, 1 } do
			mk(m, head, Vector3.new(0.22 * sz, 0.9 * sz, 0.22 * sz), CFrame.new(s * 0.42 * sz, 0.75 * sz, 0) * CFrame.Angles(0, 0, math.rad(-18 * s)), BONE, Enum.Material.SmoothPlastic)
			mk(m, head, Vector3.new(0.2 * sz, 0.1 * sz, 0.12 * sz), CFrame.new(s * 0.22 * sz, 0.12 * sz, -0.54 * sz), rgb(255, 160, 40), Enum.Material.Neon)
		end
	end
	local tor = find(char, { "UpperTorso", "Torso" })
	if tor then
		for _, s in { -1, 1 } do
			mk(m, tor, Vector3.new(1, 1.3, 1.3), CFrame.new(s * (tor.Size.X / 2 + 0.6), tor.Size.Y / 2 + 0.2, 0), RED, Enum.Material.Wood, Enum.PartType.Cylinder)
			mk(m, tor, Vector3.new(0.16, 1.4, 1.4), CFrame.new(s * (tor.Size.X / 2 + 1.05), tor.Size.Y / 2 + 0.2, 0), GOLD, Enum.Material.Metal, Enum.PartType.Cylinder)
		end
	end
	for _, h in hands(char) do
		mk(m, h, Vector3.new(0.5, 0.3, 0.5), bottomOf(h), RED, Enum.Material.SmoothPlastic)
	end
end

-- 新ヒロイン 3人：3Dの 衣装が つかない とき（R6）だけの かんたんな かざり
local function trim(main: Color3, glow: Color3): (m: Model, char: Model) -> ()
	return function(m: Model, char: Model)
		local head = find(char, { "Head" })
		if head then
			local sz = head.Size.Y
			mk(m, head, Vector3.new(1.1 * sz, 0.14 * sz, 1.1 * sz), CFrame.new(0, 0.46 * sz, 0), main, Enum.Material.Metal)
			mk(m, head, Vector3.new(0.24 * sz, 0.24 * sz, 0.12 * sz), CFrame.new(0, 0.5 * sz, -0.56 * sz) * CFrame.Angles(0, 0, math.rad(45)), glow, Enum.Material.Neon)
		end
		for _, h in hands(char) do
			mk(m, h, Vector3.new(0.5, 0.3, 0.5), bottomOf(h), main, Enum.Material.Metal)
		end
	end
end
Build.melody = trim(rgb(40, 46, 66), rgb(90, 235, 255))
Build.papillon = trim(rgb(70, 40, 120), rgb(180, 140, 255))
Build.mirror = trim(rgb(190, 204, 224), rgb(170, 230, 255))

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

-- 関節の いち（根もとからの いち。右がわだけ。左は X を はんたいに する）。tools/costume/kit.py の CENTER・JOINT と おなじ
local CENTER: { [string]: Vector3 } = {
	HumanoidRootPart = Vector3.zero, Head = Vector3.new(0, 1.586, 0), UpperTorso = Vector3.new(0, 0.2, 0), LowerTorso = Vector3.new(0, -0.8, 0),
	UpperArm = Vector3.new(1.5, 0.369, 0), LowerArm = Vector3.new(1.5, -0.224, 0), Hand = Vector3.new(1.5, -0.85, 0),
	UpperLeg = Vector3.new(0.5, -1.421, 0), LowerLeg = Vector3.new(0.5, -2.201, 0), Foot = Vector3.new(0.5, -2.85, 0),
}
-- { 関節, おや, こ, いち, 見本の ときの かくど }
Mutation.CENTER = CENTER
local JOINTS: { { any } } = {
	{ "Root", "HumanoidRootPart", "LowerTorso", Vector3.new(0, -1, 0), Vector3.zero },
	{ "Waist", "LowerTorso", "UpperTorso", Vector3.new(0, -0.6, 0), Vector3.zero },
	{ "Neck", "UpperTorso", "Head", Vector3.new(0, 1.05, 0), Vector3.zero },
	{ "Shoulder", "UpperTorso", "UpperArm", Vector3.new(1, 0.79, 0), Vector3.new(4, 0, 12) },
	{ "Elbow", "UpperArm", "LowerArm", Vector3.new(1.5, 0.03, 0), Vector3.new(22, 0, 0) },
	{ "Wrist", "LowerArm", "Hand", Vector3.new(1.5, -0.74, 0), Vector3.zero },
	{ "Hip", "LowerTorso", "UpperLeg", Vector3.new(0.5, -0.95, 0), Vector3.new(0, 0, 6) },
	{ "Knee", "UpperLeg", "LowerLeg", Vector3.new(0.5, -1.83, 0), Vector3.zero },
	{ "Ankle", "LowerLeg", "Foot", Vector3.new(0.5, -2.77, 0), Vector3.new(0, 0, -6) },
}
local CollectionService = game:GetService("CollectionService")
local SHAPED = "HA_Shaped"
Mutation.WORN = "HA_Mutant" -- 変異している キャラの しるし（待機の しせいを つける 相手）
-- 待機の しせい（関節の かくど。Pose.luau と おなじ キー）。add … ふつうの 待機に 足す。float … うく 高さ
Mutation.IDLE = {
	-- すこし 猫背で ひざを まげて、えものを ねらう
	beast = {
		add = true,
		stand = { RT = { -8, 0, 0 }, W = { -16, 0, 0 }, N = { 20, 0, 0 }, RS = { 24, 0, 18 }, LS = { 18, 0, -18 }, RE = { 36, 0, 0 }, LE = { 32, 0, 0 }, RH = { 30, 0, 9 }, LH = { -4, 0, -9 }, RK = { -34, 0, 0 }, LK = { -22, 0, 0 }, RA = { 12, 0, -9 }, LA = { 34, 0, 9 } },
	},
	-- こぶしを 上げた ファイター
	flame = {
		add = true,
		stand = { RT = { -4, 0, 0 }, W = { -6, 0, 0 }, N = { 8, 0, 0 }, RS = { 34, 0, 16 }, LS = { 52, 0, -12 }, RE = { 84, 0, 0 }, LE = { 78, 0, 0 }, RH = { 22, 0, 8 }, LH = { -12, 0, -8 }, RK = { -28, 0, 0 }, LK = { -16, 0, 0 }, RA = { 10, 0, -8 }, LA = { 32, 0, 8 } },
	},
	-- むねを はって 仁王立ち
	magnet = {
		add = true,
		stand = { RT = { 0, 0, 0 }, W = { 7, 0, 0 }, N = { -4, 0, 0 }, RS = { 10, 0, 30 }, LS = { 10, 0, -30 }, RE = { 34, 0, 0 }, LE = { 34, 0, 0 }, RH = { 8, 0, 14 }, LH = { -8, 0, -14 }, RK = { -10, 0, 0 }, LK = { -6, 0, 0 }, RA = { 2, 0, -14 }, LA = { 14, 0, 14 } },
	},
	-- ツルの うでを ひろげて 前かがみ
	plant = {
		add = true,
		stand = { RT = { -5, 0, 0 }, W = { -11, 0, 0 }, N = { 14, 0, 0 }, RS = { 32, 0, 28 }, LS = { 22, 0, -28 }, RE = { 40, 0, 0 }, LE = { 44, 0, 0 }, RH = { 20, 0, 9 }, LH = { -10, 0, -9 }, RK = { -26, 0, 0 }, LK = { -14, 0, 0 }, RA = { 11, 0, -9 }, LA = { 29, 0, 9 } },
	},
	-- ゴリラの ように うでを 前へ
	rock = {
		add = true,
		stand = { RT = { -6, 0, 0 }, W = { -14, 0, 0 }, N = { 18, 0, 0 }, RS = { 28, 0, 30 }, LS = { 28, 0, -30 }, RE = { 36, 0, 0 }, LE = { 36, 0, 0 }, RH = { 20, 0, 14 }, LH = { -4, 0, -14 }, RK = { -28, 0, 0 }, LK = { -18, 0, 0 }, RA = { 14, 0, -14 }, LA = { 28, 0, 14 } },
	},
	-- すまして 片手を かまえる
	ice = {
		add = true,
		stand = { RT = { 0, 0, 0 }, W = { 3, 0, 0 }, N = { -2, 0, 0 }, RS = { 4, 0, 16 }, LS = { 46, 0, -8 }, RE = { 22, 0, 0 }, LE = { 70, 0, 0 }, RH = { 8, 0, 6 }, LH = { -10, 0, -6 }, RK = { -10, 0, 0 }, LK = { -6, 0, 0 }, RA = { 2, 0, -6 }, LA = { 16, 0, 6 } },
	},
	-- いまにも 走りだす
	volt = {
		add = true,
		stand = { RT = { -10, 0, 0 }, W = { -10, 0, 0 }, N = { 18, 0, 0 }, RS = { -22, 0, 14 }, LS = { 52, 0, -8 }, RE = { 88, 0, 0 }, LE = { 84, 0, 0 }, RH = { 32, 0, 6 }, LH = { -16, 0, -6 }, RK = { -34, 0, 0 }, LK = { -14, 0, 0 }, RA = { 12, 0, -6 }, LA = { 40, 0, 6 } },
	},
	-- うでを だらんと ゆらす
	slime = {
		add = true,
		stand = { RT = { 0, 0, 0 }, W = { -4, 0, 0 }, N = { 6, 0, 0 }, RS = { 16, 0, 24 }, LS = { 10, 0, -24 }, RE = { 26, 0, 0 }, LE = { 30, 0, 0 }, RH = { 10, 0, 10 }, LH = { -8, 0, -10 }, RK = { -14, 0, 0 }, LK = { -10, 0, 0 }, RA = { 4, 0, -10 }, LA = { 18, 0, 10 } },
	},
	-- ウィンド：羽で すこし うく。いどうは 前へ かたむいて 足を のこし、すべる ように とぶ
	wind = {
		float = 0.55,
		stand = { RT = { -4, 0, 0 }, W = { 4, 0, 0 }, N = { 2, 0, 0 }, RS = { -12, 0, 30 }, LS = { -4, 0, -30 }, RE = { 30, 0, 0 }, LE = { 36, 0, 0 }, RW = { 0, 0, 0 }, LW = { 0, 0, 0 }, RH = { 18, 0, 5 }, LH = { -8, 0, -5 }, RK = { -44, 0, 0 }, LK = { -14, 0, 0 }, RA = { -22, 0, 0 }, LA = { -30, 0, 0 } },
		move = { RT = { -40, 0, 0 }, W = { -8, 0, 0 }, N = { 38, 0, 0 }, RS = { -46, 0, 26 }, LS = { -46, 0, -26 }, RE = { 12, 0, 0 }, LE = { 12, 0, 0 }, RW = { 0, 0, 0 }, LW = { 0, 0, 0 }, RH = { -6, 0, 3 }, LH = { -22, 0, -3 }, RK = { -26, 0, 0 }, LK = { -10, 0, 0 }, RA = { -42, 0, 0 }, LA = { -42, 0, 0 } },
	},
	-- ひくく しずんだ 忍び
	shadow = {
		add = true,
		stand = { RT = { -14, 0, 0 }, W = { -16, 0, 0 }, N = { 28, 0, 0 }, RS = { -26, 0, 18 }, LS = { 58, 0, -10 }, RE = { 48, 0, 0 }, LE = { 76, 0, 0 }, RH = { 44, 0, 9 }, LH = { -14, 0, -9 }, RK = { -52, 0, 0 }, LK = { -28, 0, 0 }, RA = { 22, 0, -9 }, LA = { 56, 0, 9 } },
	},
	-- 進化した シャドウ：右手を せなかの 大鎌に かけて、いつでも ぬける かまえ
	reaper = {
		add = true,
		stand = { RT = { -8, 0, 0 }, W = { -12, 0, 0 }, N = { 20, 0, 0 }, RS = { 210, 48, -60 }, LS = { 20, 0, -20 }, RE = { 100, 0, 0 }, LE = { 38, 0, 0 }, RH = { 36, 0, 9 }, LH = { -14, 0, -9 }, RK = { -42, 0, 0 }, LK = { -24, 0, 0 }, RA = { 18, 0, -9 }, LA = { 46, 0, 9 } },
	},
	reaperFull = {
		add = true,
		stand = { RT = { -8, 0, 0 }, W = { -12, 0, 0 }, N = { 20, 0, 0 }, RS = { 230, 48, -24 }, LS = { 20, 0, -20 }, RE = { 85, 0, 0 }, LE = { 38, 0, 0 }, RH = { 36, 0, 9 }, LH = { -14, 0, -9 }, RK = { -42, 0, 0 }, LK = { -24, 0, 0 }, RA = { 18, 0, -9 }, LA = { 46, 0, 9 } },
	},
	-- 月影の忍：こしを おとし、左手で さや、右手を つかに かけた 居合の かまえ
	ninja = {
		add = true,
		stand = { RT = { -10, -14, 0 }, W = { -14, -10, 0 }, N = { 22, 24, 0 }, RS = { 22, 64, 6 }, LS = { -16, 0, -16 }, RE = { 58, 0, 0 }, LE = { 58, 0, 0 }, RH = { 44, 0, 12 }, LH = { -16, 0, -12 }, RK = { -54, 0, 0 }, LK = { -30, 0, 0 }, RA = { 24, 0, -12 }, LA = { 58, 0, 12 } },
	},
	-- ギャラクシー：うでを くんで うく。うごく ときは 前に たおれて すべる
	galaxy = {
		float = 0.7,
		stand = { RT = { 0, 0, 0 }, W = { 4, 0, 0 }, N = { -4, 0, 0 }, RS = { 20, 68, 0 }, LS = { 31, -68, 0 }, RE = { 82, 0, 0 }, LE = { 80, 0, 0 }, RW = { 0, 0, 0 }, LW = { 0, 0, 0 }, RH = { 16, 0, 0 }, LH = { -4, 0, 0 }, RK = { -34, 0, 0 }, LK = { -14, 0, 0 }, RA = { -24, 0, 0 }, LA = { -30, 0, 0 } },
		move = { RT = { -22, 0, 0 }, W = { -6, 0, 0 }, N = { 22, 0, 0 }, RS = { 20, 68, 0 }, LS = { 31, -68, 0 }, RE = { 82, 0, 0 }, LE = { 80, 0, 0 }, RW = { 0, 0, 0 }, LW = { 0, 0, 0 }, RH = { -2, 0, 0 }, LH = { -14, 0, 0 }, RK = { -30, 0, 0 }, LK = { -16, 0, 0 }, RA = { -35, 0, 0 }, LA = { -38, 0, 0 } },
	},
	-- せすじを のばして、右手を いつでも ふれる ように ひらく
	chrono = {
		add = true,
		stand = { RT = { 0, 0, 0 }, W = { 4, 0, 0 }, N = { -2, 0, 0 }, RS = { 22, 0, 22 }, LS = { -14, 0, -16 }, RE = { 44, 0, 0 }, LE = { 30, 0, 0 }, RH = { 10, 0, 8 }, LH = { -12, 0, -8 }, RK = { -14, 0, 0 }, LK = { -8, 0, 0 }, RA = { 4, 0, -8 }, LA = { 20, 0, 8 } },
	},
	-- 金棒を かたに かついで どっしり。carry の うでは 走っても かついだ まま
	oni = {
		add = true,
		carry = { RS = true, RE = true },
		stand = { RT = { -2, 0, 0 }, W = { 4, 0, 0 }, N = { 2, 0, 0 }, RS = { 42, 0, 14 }, LS = { 12, 0, -30 }, RE = { 138, 0, 0 }, LE = { 40, 0, 0 }, RH = { 14, 0, 13 }, LH = { -10, 0, -13 }, RK = { -20, 0, 0 }, LK = { -12, 0, 0 }, RA = { 6, 0, -13 }, LA = { 22, 0, 13 } },
	},
	-- メロディ：マイクスタンドの 槍を ななめ上に かまえ、かた足に 体重を のせる
	melody = {
		add = true,
		carry = { RS = true, RE = true },
		stand = { RT = { 0, -12, 0 }, W = { 2, -6, 0 }, N = { 0, 16, 0 }, RS = { 16, 0, 10 }, LS = { 10, 0, -22 }, RE = { 112, 0, 0 }, LE = { 62, 0, 0 }, RH = { 6, 0, 6 }, LH = { -8, 0, -8 }, RK = { -10, 0, 0 }, LK = { -10, 0, 0 }, RA = { 4, 0, -6 }, LA = { 18, 0, 8 } },
	},
	-- パピヨン：すこし うかび、レイピアを 前に、左手は うしろへ ひらく
	papillon = {
		float = 0.4,
		stand = { RT = { -3, -16, 0 }, W = { 4, -8, 0 }, N = { 0, 20, 0 }, RS = { 34, 0, 14 }, LS = { -24, 0, -34 }, RE = { 62, 0, 0 }, LE = { 26, 0, 0 }, RW = { 0, 0, 0 }, LW = { 20, 0, 0 }, RH = { 10, 0, 3 }, LH = { -6, 0, -4 }, RK = { -40, 0, 0 }, LK = { -14, 0, 0 }, RA = { -30, 0, 0 }, LA = { -34, 0, 0 } },
		move = { RT = { -34, 0, 0 }, W = { -6, 0, 0 }, N = { 32, 0, 0 }, RS = { 58, 0, 10 }, LS = { -50, 0, -22 }, RE = { 24, 0, 0 }, LE = { 14, 0, 0 }, RW = { 0, 0, 0 }, LW = { 0, 0, 0 }, RH = { -8, 0, 3 }, LH = { -22, 0, -3 }, RK = { -24, 0, 0 }, LK = { -10, 0, 0 }, RA = { -42, 0, 0 }, LA = { -42, 0, 0 } },
	},
	-- ミラー：左うでの 鏡の盾を 前に、短剣は こしの うしろへ ひく
	mirror = {
		add = true,
		stand = { RT = { -4, -20, 0 }, W = { -6, -12, 0 }, N = { 8, 28, 0 }, RS = { -16, 0, 18 }, LS = { 58, 0, 4 }, RE = { 58, 0, 0 }, LE = { 74, 0, 0 }, RH = { 18, 0, 9 }, LH = { -10, 0, -9 }, RK = { -24, 0, 0 }, LK = { -16, 0, 0 }, RA = { 8, 0, -9 }, LA = { 28, 0, 9 } },
	},
	-- ひよこさん：羽を すこし ひらいて まっすぐ。うごきは Pose の stepDuck が ぜんぶ きめる
	-- おにぎり：短い うでを さげて どっしり
	onigiri = {
		duck = true,
		rice = true,
		stand = { RT = { 0, 0, 0 }, W = { 0, 0, 0 }, N = { 0, 0, 0 }, RS = { 6, 0, 17 }, LS = { 6, 0, -17 }, RE = { 0, 0, 0 }, LE = { 0, 0, 0 }, RW = { 0, 0, 0 }, LW = { 0, 0, 0 }, RH = { 0, 0, 0 }, LH = { 0, 0, 0 }, RK = { 0, 0, 0 }, LK = { 0, 0, 0 }, RA = { 0, 0, 0 }, LA = { 0, 0, 0 } },
	},
	duck = {
		duck = true,
		stand = { RT = { 0, 0, 0 }, W = { 0, 0, 0 }, N = { 0, 0, 0 }, RS = { 4, 0, 14 }, LS = { 4, 0, -14 }, RE = { 0, 0, 0 }, LE = { 0, 0, 0 }, RW = { 0, 0, 0 }, LW = { 0, 0, 0 }, RH = { 0, 0, 0 }, LH = { 0, 0, 0 }, RK = { 0, 0, 0 }, LK = { 0, 0, 0 }, RA = { 0, 0, 0 }, LA = { 0, 0, 0 } },
	},
} :: { [string]: any }
-- きぐるみの 限定アバター：ふだんも 変身中も 全身を つつむ（じぶんの アバターは かくれる）。
-- Big … 大きさ、Full … 変身中の 大きさ。
-- あたり判定・つよさは ほかの 見た目と おなじ（HumanoidRootPart は かえない）
local BODY: { [string]: { Big: number, Full: number } } = { duck = { Big = 0.96, Full = 1.24 }, onigiri = { Big = 0.98, Full = 1.26 } }
Mutation.BODY = BODY
-- 体格：ふつうの 人より ひとまわり 大きく（あたり判定は かわらない）
local BUILD: { [string]: number } = { beast = 1.17, flame = 1.14, magnet = 1.3, plant = 1.18, rock = 1.38, ice = 1.15, volt = 1.11, slime = 1.24, wind = 1.11, galaxy = 1.16, shadow = 1.12, chrono = 1.19, oni = 1.3, melody = 1.13, papillon = 1.12, mirror = 1.13 }
-- ほそい 体の ヒロイン：かたと 足の つけねが 内がわ（おやがわの いち・この がわの いち）。のびちぢみは しない
-- tools/costume/shot.py の SLIM と おなじ
local SLIM: { [string]: { Vector3 } } = {
	Shoulder = { Vector3.new(0.62, 0.86, 0), Vector3.new(1.46, 0.82, 0) },
	Hip = { Vector3.new(0.31, -0.95, 0), Vector3.new(0.5, -0.95, 0) },
}
-- 細い 体の バランス（部品ごとに よこ・たて・おくゆき。関節の いちも いっしょに うごく）。
-- 四角い 骨ぐみの ままだと 胴が 長く 頭が 大きいので、頭は 小さく・胴は みじかく・足は 長く
local THIN: { [string]: Vector3 } = {
	Head = Vector3.new(0.8, 0.8, 0.8),
	UpperTorso = Vector3.new(0.96, 0.8, 0.96),
	LowerTorso = Vector3.new(0.96, 0.86, 0.96),
	UpperArm = Vector3.new(0.92, 0.9, 0.92),
	LowerArm = Vector3.new(0.92, 0.9, 0.92),
	UpperLeg = Vector3.new(0.98, 1.14, 0.98),
	LowerLeg = Vector3.new(0.98, 1.14, 0.98),
}
-- 作り直した ミュータント：胴を みじかく、足を 長く（うでと 足は モデルの ほうで 細い）
local TALL: { [string]: Vector3 } = {
	Head = Vector3.new(0.92, 0.92, 0.92),
	UpperTorso = Vector3.new(0.9, 0.87, 1.02),
	LowerTorso = Vector3.new(0.96, 0.9, 1),
	UpperArm = Vector3.new(1, 0.96, 1),
	UpperLeg = Vector3.new(1, 1.22, 1),
	LowerLeg = Vector3.new(1, 1.22, 1),
}
-- かたを 内がわへ よせて、かたはばを せまく
local TALLJ: { [string]: { Vector3 } } = { Shoulder = { Vector3.new(0.76, 0.79, 0), Vector3.new(1, 0.79, 0) }, Hip = { Vector3.new(0.46, -0.95, 0), Vector3.new(0.5, -0.95, 0) } }
local SLIMS: { [string]: { [string]: Vector3 } } = { melody = THIN, papillon = THIN, mirror = THIN, plant = TALL }
-- 初期キャラ 10体の 体つき（tools/costume/base3.py の FORM と おなじ）：イラストに あわせて、細身の 狼・大きな 岩 など。
-- 部品ごとの のびちぢみ と、かた・足の つけねの はば（1 = もとの 骨ぐみ）
local JOIN: { [any]: { [string]: { Vector3 } } } = { [THIN] = SLIM, [TALL] = TALLJ }
local function frame(head: Vector3, ut: Vector3, lt: Vector3, ua: Vector3, la: Vector3, ul: Vector3, ll: Vector3, sh: number, arm: number, hp: number): { [string]: Vector3 }
	local f = { Head = head, UpperTorso = ut, LowerTorso = lt, UpperArm = ua, LowerArm = la, UpperLeg = ul, LowerLeg = ll }
	JOIN[f] = {
		Shoulder = { Vector3.new(sh, 0.79, 0), Vector3.new(arm, 0.79, 0) }, -- うでの がわは さんかく筋の まんなか
		Hip = { Vector3.new(0.5 * hp, -0.95, 0), Vector3.new(0.5, -0.95, 0) },
	}
	return f
end
local FORMS: { [string]: { [string]: Vector3 } } = {
	beast = frame(Vector3.new(1.1, 1.1, 1.1), Vector3.new(0.97, 0.82, 0.94), Vector3.new(0.88, 0.86, 0.92), Vector3.new(0.93, 1.02, 0.93), Vector3.new(0.95, 1.08, 0.95), Vector3.new(0.94, 1.32, 0.94), Vector3.new(0.94, 1.32, 0.94), 0.82, 1.42, 0.84),
	flame = frame(Vector3.new(1.12, 1.12, 1.12), Vector3.new(0.86, 0.8, 0.9), Vector3.new(0.88, 0.84, 0.92), Vector3.new(0.93, 0.96, 0.93), Vector3.new(0.95, 0.98, 0.95), Vector3.new(0.94, 1.34, 0.94), Vector3.new(0.94, 1.34, 0.94), 0.84, 1.42, 0.84),
	magnet = frame(Vector3.new(1.08, 1.08, 1.08), Vector3.new(1.23, 0.87, 1.14), Vector3.new(0.94, 0.86, 0.96), Vector3.new(0.98, 0.98, 0.98), Vector3.new(1, 1.02, 1), Vector3.new(0.98, 1.2, 0.98), Vector3.new(1, 1.2, 1), 1.07, 1.4, 1),
	rock = frame(Vector3.new(1, 1, 1), Vector3.new(1.17, 0.89, 1.08), Vector3.new(0.98, 0.86, 0.98), Vector3.new(1, 1, 1), Vector3.new(1.03, 1.06, 1.03), Vector3.new(0.98, 1.18, 0.98), Vector3.new(1, 1.16, 1), 1.04, 1.34, 1.04),
	ice = frame(Vector3.new(0.97, 0.97, 0.97), Vector3.new(0.86, 0.8, 0.9), Vector3.new(0.88, 0.84, 0.92), Vector3.new(0.93, 0.96, 0.93), Vector3.new(0.95, 0.98, 0.95), Vector3.new(0.94, 1.34, 0.94), Vector3.new(0.94, 1.34, 0.94), 0.84, 1.42, 0.84),
	volt = frame(Vector3.new(0.97, 0.97, 0.97), Vector3.new(0.86, 0.8, 0.9), Vector3.new(0.88, 0.84, 0.92), Vector3.new(0.93, 0.96, 0.93), Vector3.new(0.95, 0.98, 0.95), Vector3.new(0.94, 1.34, 0.94), Vector3.new(0.94, 1.34, 0.94), 0.84, 1.42, 0.84),
	slime = frame(Vector3.new(1.06, 1.06, 1.06), Vector3.new(1.14, 0.86, 1.16), Vector3.new(1.1, 0.92, 1.14), Vector3.new(1.14, 0.96, 1.14), Vector3.new(1.14, 1, 1.14), Vector3.new(1.2, 1.08, 1.2), Vector3.new(1.18, 1.06, 1.18), 1.04, 1.36, 1.14),
	wind = frame(Vector3.new(1.12, 1.12, 1.12), Vector3.new(0.86, 0.8, 0.9), Vector3.new(0.88, 0.84, 0.92), Vector3.new(0.93, 0.96, 0.93), Vector3.new(0.95, 0.98, 0.95), Vector3.new(0.94, 1.34, 0.94), Vector3.new(0.94, 1.34, 0.94), 0.84, 1.42, 0.84),
	galaxy = frame(Vector3.new(1.08, 1.08, 1.08), Vector3.new(0.98, 0.82, 0.96), Vector3.new(0.9, 0.85, 0.94), Vector3.new(0.95, 0.96, 0.95), Vector3.new(0.97, 0.98, 0.97), Vector3.new(0.96, 1.32, 0.96), Vector3.new(0.96, 1.32, 0.96), 0.88, 1.4, 0.88),
	shadow = frame(Vector3.new(1.12, 1.12, 1.12), Vector3.new(0.86, 0.8, 0.9), Vector3.new(0.88, 0.84, 0.92), Vector3.new(0.93, 0.96, 0.93), Vector3.new(0.95, 0.98, 0.95), Vector3.new(0.94, 1.34, 0.94), Vector3.new(0.94, 1.34, 0.94), 0.84, 1.42, 0.84),
	magnet2 = frame(Vector3.new(1.08, 1.08, 1.08), Vector3.new(1.23, 0.87, 1.14), Vector3.new(0.94, 0.86, 0.96), Vector3.new(0.98, 0.98, 0.98), Vector3.new(1, 1.02, 1), Vector3.new(0.98, 1.2, 0.98), Vector3.new(1, 1.2, 1), 1.07, 1.4, 1),
	slime2 = frame(Vector3.new(1.06, 1.06, 1.06), Vector3.new(1.14, 0.86, 1.16), Vector3.new(1.1, 0.92, 1.14), Vector3.new(1.14, 0.96, 1.14), Vector3.new(1.14, 1, 1.14), Vector3.new(1.2, 1.08, 1.2), Vector3.new(1.18, 1.06, 1.18), 1.04, 1.36, 1.14),
	rock2 = frame(Vector3.new(1, 1, 1), Vector3.new(1.26, 0.92, 1.18), Vector3.new(1.02, 0.86, 1.04), Vector3.new(1.08, 1.02, 1.08), Vector3.new(1.1, 1.08, 1.1), Vector3.new(1.04, 1.16, 1.04), Vector3.new(1.06, 1.14, 1.06), 1.1, 1.34, 1.08),
	plant2 = frame(Vector3.new(1, 1, 1), Vector3.new(0.9, 0.83, 0.96), Vector3.new(0.9, 0.86, 0.94), Vector3.new(0.92, 0.98, 0.92), Vector3.new(0.93, 1, 0.93), Vector3.new(0.8, 1.32, 0.8), Vector3.new(0.8, 1.32, 0.8), 0.86, 1.4, 0.84),
	wind2 = frame(Vector3.new(1.12, 1.12, 1.12), Vector3.new(0.86, 0.8, 0.9), Vector3.new(0.88, 0.84, 0.92), Vector3.new(0.93, 0.96, 0.93), Vector3.new(0.95, 0.98, 0.95), Vector3.new(0.94, 1.34, 0.94), Vector3.new(0.94, 1.34, 0.94), 0.84, 1.42, 0.84),
	shadow2 = frame(Vector3.new(1.12, 1.12, 1.12), Vector3.new(0.86, 0.8, 0.9), Vector3.new(0.88, 0.84, 0.92), Vector3.new(0.93, 0.96, 0.93), Vector3.new(0.95, 0.98, 0.95), Vector3.new(0.94, 1.34, 0.94), Vector3.new(0.94, 1.34, 0.94), 0.84, 1.42, 0.84),
	galaxy2 = frame(Vector3.new(1.06, 1.06, 1.06), Vector3.new(1, 0.83, 0.97), Vector3.new(0.92, 0.85, 0.95), Vector3.new(0.96, 0.97, 0.96), Vector3.new(0.98, 0.99, 0.98), Vector3.new(0.97, 1.31, 0.97), Vector3.new(0.97, 1.31, 0.97), 0.89, 1.4, 0.89),
	flame2 = frame(Vector3.new(1.06, 1.06, 1.06), Vector3.new(1.04, 0.84, 1.02), Vector3.new(0.92, 0.86, 0.94), Vector3.new(0.98, 1, 0.98), Vector3.new(1, 1.02, 1), Vector3.new(0.98, 1.3, 0.98), Vector3.new(0.98, 1.3, 0.98), 0.92, 1.4, 0.92),
	ice2 = frame(Vector3.new(1.02, 1.02, 1.02), Vector3.new(1.02, 0.84, 1), Vector3.new(0.94, 0.86, 0.94), Vector3.new(0.98, 0.98, 0.98), Vector3.new(1, 1, 1), Vector3.new(0.98, 1.3, 0.98), Vector3.new(0.98, 1.3, 0.98), 0.9, 1.4, 0.92),
	volt2 = frame(Vector3.new(1, 1, 1), Vector3.new(0.94, 0.82, 0.94), Vector3.new(0.9, 0.85, 0.92), Vector3.new(0.95, 0.98, 0.95), Vector3.new(0.97, 1, 0.97), Vector3.new(0.95, 1.33, 0.95), Vector3.new(0.95, 1.33, 0.95), 0.86, 1.4, 0.86),
	beast2 = frame(Vector3.new(1.1, 1.1, 1.1), Vector3.new(1, 0.83, 0.97), Vector3.new(0.9, 0.86, 0.94), Vector3.new(0.95, 1.02, 0.95), Vector3.new(0.97, 1.08, 0.97), Vector3.new(0.95, 1.32, 0.95), Vector3.new(0.95, 1.32, 0.95), 0.85, 1.42, 0.85),
}
-- 作り直した 進化アバターは、初期キャラと おなじ 体の わりあい
local function formed(job: string, evo: any): any
	if not evo then
		return FORMS[job]
	end
	return evo == true and FORMS[job .. "2"] or nil
end
local function form(slim: any, part: string): Vector3
	return slim and slim[part] or Vector3.one
end
local KEYS: { [string]: string } = { Root = "RT", Waist = "W", Neck = "N", RightShoulder = "RS", LeftShoulder = "LS", RightElbow = "RE", LeftElbow = "LE", RightWrist = "RW", LeftWrist = "LW", RightHip = "RH", LeftHip = "LH", RightKnee = "RK", LeftKnee = "LK", RightAnkle = "RA", LeftAnkle = "LA" }
local ROOT_SIZE = Vector3.new(2, 2, 1)
local HIP_HEIGHT = 2.006
-- 見ばえの ちょうせい：頭は すこし 大きく（関節を 中心に のびちぢみ）
-- 3つめ … よこ・たて・おくゆき。よこから 見る ゲーム なので 胸と うでを あつくする
local SCALE: { [string]: { any } } = {
	Head = { 1.08, Vector3.new(0, -0.536, 0), Vector3.one },
	Hand = { 0.9, Vector3.new(0, 0.11, 0), Vector3.one },
	Foot = { 1, Vector3.new(0, -0.156, 0), Vector3.one }, -- 足のうらを 中心に
	UpperTorso = { 1, Vector3.new(0, -0.3, 0), Vector3.new(1.1, 1.03, 1.3) },
	LowerTorso = { 1, Vector3.zero, Vector3.new(1.05, 1, 1.18) },
	UpperArm = { 1, Vector3.zero, Vector3.new(1.16, 1.04, 1.18) },
	LowerArm = { 1, Vector3.zero, Vector3.new(1.14, 1.02, 1.16) },
	UpperLeg = { 1, Vector3.zero, Vector3.new(1.08, 1.02, 1.18) },
	LowerLeg = { 1, Vector3.zero, Vector3.new(1.08, 1.02, 1.12) },
}
-- 手と 足は タイプごとに 大きさが ちがうので、ここまで 大きくする（よこと おくゆきの 平均）。
-- もとの アバターの 手足より 小さく 見えない ように。もう 大きい タイプは そのまま
local WANT = { Hand = 0.9, Foot = 1 }
-- worn … ふだんの そうび。試合で 変身しても、ロビーの ときより 手足が 小さく ならない（体の のびに あわせて 1わり まし）
local function wide(set: Instance?, part: string): number?
	local t = set and set:FindFirstChild("Right" .. part)
	return if t and t:IsA("MeshPart") then (t.Size.X + t.Size.Z) / 2 else nil
end
local function grown(set: Instance, part: string, worn: Instance?, big: number, slim: any): { any }
	local base = SCALE[part]
	local mine = wide(set, part)
	if not mine then
		return base
	end
	local want = math.max(WANT[part], (wide(worn, part) or 0) * 1.1 / big)
	-- ほそい ヒロインは 手足だけ ミトンの ように ならない ところまで
	return { math.clamp(want / mine, 1, if slim == THIN then 1.3 else 1.75), base[2], base[3] }
end
local FEET = 3.006 -- 根もとから 足のうらまで

local function bare(key: string): string
	return (string.gsub(string.gsub(key, "^Right", ""), "^Left", ""))
end

local function flip(v: Vector3): Vector3
	return Vector3.new(-v.X, v.Y, v.Z)
end

local function modelScale(char: Model): number
	local ok, k = pcall(char.GetScale, char)
	return ok and k or 1
end

local function saveOnce(x: Instance, name: string, v: any)
	if x:GetAttribute(name) == nil then
		x:SetAttribute(name, v)
	end
end

-- アバターの 体型は 人によって ぜんぜん ちがう（手が 2ばい・すねが 3分の1 など）。
-- 変身中は みんな おなじ ほねぐみに そろえて、コスチュームを 設計した とおりの 形で きせる
local function shape(char: Model, job: string, big0: number?, slim: any)
	local idle = Mutation.IDLE[job]
	local k = modelScale(char)
	local big = big0 or BUILD[job] or 1
	local free = not char:IsDescendantOf(workspace) -- 見本用の コピー：関節が うごかないので じぶんで ならべる
	local function size(p: Instance?, v: Vector3)
		if p and p:IsA("BasePart") then
			saveOnce(p, "HA_OrigSize", p.Size / k)
			p.Size = v * k * (p.Name == "HumanoidRootPart" and 1 or big)
		end
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		saveOnce(hum, "HA_OrigHip", hum.HipHeight / k)
		saveOnce(hum, "HA_OrigAuto", hum.AutomaticScalingEnabled)
		hum.AutomaticScalingEnabled = false
		hum.HipHeight = HIP_HEIGHT * k
	end
	size(char:FindFirstChild("HumanoidRootPart"), ROOT_SIZE)
	-- 根もとの 関節から 足のうらまで（足を 長く すると ふえる）
	local depth = FEET - 1
	if slim then
		depth = -0.05 * form(slim, "LowerTorso").Y + 0.88 * form(slim, "UpperLeg").Y + 0.94 * form(slim, "LowerLeg").Y + 0.236 * form(slim, "Foot").Y
	end
	for name, v0 in REF do
		local v = v0 * form(slim, name)
		size(char:FindFirstChild(name), v)
		size(char:FindFirstChild("Right" .. name), v)
		size(char:FindFirstChild("Left" .. name), v)
	end
	for _, j in JOINTS do
		local both = char:FindFirstChild(j[3]) == nil
		for _, side in if both then { "Right", "Left" } else { "" } do
			local a = char:FindFirstChild(j[2]) or char:FindFirstChild(side .. j[2])
			local b = char:FindFirstChild(side .. j[3])
			if a and b and a:IsA("BasePart") and b:IsA("BasePart") then
				local sl = slim and (JOIN[slim] or TALLJ)[j[1]]
				local p0, p1 = (if sl then sl[1] else j[4]) - CENTER[j[2]], (if sl then sl[2] else j[4]) - CENTER[j[3]]
				if slim then
					p0, p1 = p0 * form(slim, j[2]), p1 * form(slim, j[3])
				end
				local rot: Vector3 = j[5]
				if side == "Left" then
					p0, p1, rot = flip(p0), flip(p1), Vector3.new(rot.X, -rot.Y, -rot.Z)
				end
				local pose = idle and idle.stand[KEYS[side .. j[1]]]
				if pose then
					rot = if idle.add then rot + Vector3.new(pose[1], pose[2], pose[3]) else Vector3.new(pose[1], pose[2], pose[3])
				end
				if j[1] == "Root" and idle and idle.float then
					p0 += Vector3.new(0, idle.float, 0)
				end
				p1 *= big
				if j[1] == "Root" then
					-- 足のうらの 高さは そのままで 上に 大きくする
					p0 += Vector3.new(0, big * depth - (FEET - 1), 0)
				else
					p0 *= big
				end
				p0, p1 = p0 * k, p1 * k
				for part, pos in { [a] = p0, [b] = p1 } :: { [Instance]: Vector3 } do
					local at = part:FindFirstChild(side .. j[1] .. "RigAttachment")
					if at and at:IsA("Attachment") then
						saveOnce(at, "HA_OrigCF", CFrame.new(at.CFrame.Position / k) * at.CFrame.Rotation)
						at.CFrame = CFrame.new(pos)
					end
				end
				local mo = b:FindFirstChild(side .. j[1])
				if mo and mo:IsA("Motor6D") then
					saveOnce(mo, "HA_OrigC0", CFrame.new(mo.C0.Position / k) * mo.C0.Rotation)
					saveOnce(mo, "HA_OrigC1", CFrame.new(mo.C1.Position / k) * mo.C1.Rotation)
					mo.C0 = CFrame.new(p0)
					mo.C1 = CFrame.new(p1)
				end
				if free then
					b.CFrame = a.CFrame * CFrame.new(p0) * CFrame.Angles(math.rad(rot.X), math.rad(rot.Y), math.rad(rot.Z)) * CFrame.new(-p1)
				end
			end
		end
	end
	CollectionService:AddTag(char, SHAPED)
	Mutation.refresh(char)
end

-- 関節の いちを かえても、エンジンは つなぎ直すまで 古い いちの まま 体を ならべる。
-- ずれている 関節だけ つなぎ直す（直した 数を かえす）。サーバーと 画面の 両方で よぶ
function Mutation.refresh(char: Instance): number
	local n = 0
	if not char:IsDescendantOf(workspace) then
		return 0
	end
	for _, p in char:GetChildren() do
		if p:IsA("BasePart") then
			for _, j in p:GetChildren() do
				if j:IsA("AnimationConstraint") and j.Enabled then
					local a, b = j.Attachment0, j.Attachment1
					if a and b then
						local moved = j.Transform.Position.Magnitude -- 技で わざと ずらして いる ぶん
						if (a.WorldPosition - b.WorldPosition).Magnitude > moved + 0.02 then
							j.Enabled = false
							j.Enabled = true
							n += 1
						end
					end
				end
			end
		end
	end
	return n
end

-- 画面がわ：変身中の キャラを 見はる（とどく じゅんばんが 前後しても、そろったら つなぎ直す）
function Mutation.watch()
	local acc = 0
	game:GetService("RunService").Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then
			return
		end
		acc = 0
		for _, c in CollectionService:GetTagged(SHAPED) do
			Mutation.refresh(c)
		end
	end)
end

-- もとの 体型に もどす
local function unshape(char: Instance)
	local k = if char:IsA("Model") then modelScale(char) else 1
	CollectionService:RemoveTag(char, SHAPED)
	local function take(x: Instance, name: string): any
		local v = x:GetAttribute(name)
		if v ~= nil then
			x:SetAttribute(name, nil)
		end
		return v
	end
	for _, d in char:GetDescendants() do
		if d:IsA("BasePart") then
			local v = take(d, "HA_OrigSize")
			if v then
				d.Size = v * k
			end
		elseif d:IsA("Attachment") then
			local v = take(d, "HA_OrigCF")
			if v then
				d.CFrame = CFrame.new(v.Position * k) * v.Rotation
			end
		elseif d:IsA("Motor6D") then
			local c0, c1 = take(d, "HA_OrigC0"), take(d, "HA_OrigC1")
			if c0 and c1 then
				d.C0 = CFrame.new(c0.Position * k) * c0.Rotation
				d.C1 = CFrame.new(c1.Position * k) * c1.Rotation
			end
		elseif d:IsA("Humanoid") then
			local hip, auto = take(d, "HA_OrigHip"), take(d, "HA_OrigAuto")
			if hip then
				d.HipHeight = hip * k
				d.AutomaticScalingEnabled = auto == true
			end
		end
	end
	Mutation.refresh(char)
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

-- はばたく つばさ：つけねの いちを のこす（画面がわで うごかす：FXController）
local function wing(p: BasePart, att: BasePart, off: CFrame, hinge: Vector3)
	p:SetAttribute("Hinge", hinge)
	weld(p, att, off, "WingWeld")
end

-- ゆれる 布の 1段：つけねと さきの いちを のこす（画面がわで うごかす：ClothFX）
local function cloth(p: BasePart, att: BasePart, off: CFrame, hinge: Vector3, tip: Vector3)
	p:SetAttribute("Hinge", hinge)
	p:SetAttribute("Tip", tip)
	weld(p, att, off, "ClothWeld")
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
local function aura(m: Model, char: Model, job: string, evo: any)
	local root = find(char, { "HumanoidRootPart" })
	local FIRE = "rbxasset://textures/particles/fire_main.dds"
	local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
	if job == "flame" or job == "volt" or job == "shadow" then
		for _, h in hands(char) do
			if job == "flame" then
				emitter(m, h, Vector3.new(0, -0.2, 0), "HA_HandFire", { Texture = FIRE, Color = if evo then ColorSequence.new(rgb(190, 240, 255), rgb(20, 70, 255)) else ColorSequence.new(rgb(255, 210, 80), rgb(230, 50, 10)), LightEmission = 0.8, Size = seq(1.3, 0.2), Transparency = seq(0.25, 1), Lifetime = NumberRange.new(0.25, 0.45), Speed = NumberRange.new(2, 5), EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(25, 25), Rate = 26 })
			elseif job == "volt" then
				emitter(m, h, Vector3.new(0, -0.2, 0), "HA_HandSpark", { Texture = SPARK, Color = ColorSequence.new(rgb(255, 255, 255), if evo then rgb(160, 70, 255) else rgb(110, 220, 255)), LightEmission = 1, Size = seq(0.45, 0), Lifetime = NumberRange.new(0.15, 0.35), Speed = NumberRange.new(3, 8), SpreadAngle = Vector2.new(180, 180), Rate = 16 })
			end
		end
	end
	if not root then
		return
	end
	if job == "galaxy" then
		emitter(m, root, Vector3.zero, "HA_Stars", { Texture = SPARK, Color = ColorSequence.new(rgb(255, 255, 255), if evo then rgb(255, 200, 80) else rgb(180, 140, 255)), LightEmission = 1, Size = seq(0.25, 0), Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), Rate = 10 })
	elseif job == "chrono" then
		emitter(m, root, Vector3.zero, "HA_Time", { Texture = SPARK, Color = ColorSequence.new(rgb(255, 255, 255), if evo then rgb(255, 205, 100) else rgb(90, 225, 255)), LightEmission = 1, Size = seq(0.22, 0), Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(0.5, 1.5), Acceleration = Vector3.new(0, 1.2, 0), SpreadAngle = Vector2.new(180, 180), Rate = 9 })
	elseif job == "oni" then
		emitter(m, root, Vector3.new(0, -1, 0), "HA_Ember", { Texture = SPARK, Color = ColorSequence.new(rgb(255, 230, 150), if evo then rgb(255, 170, 30) else rgb(255, 70, 20)), LightEmission = 1, Size = seq(0.2, 0), Lifetime = NumberRange.new(0.7, 1.2), Speed = NumberRange.new(0.6, 1.8), Acceleration = Vector3.new(0, 2.4, 0), SpreadAngle = Vector2.new(180, 180), Rate = 9 })
		-- ダメージが たまるほど もえ上がる 怒りの 炎（Mutation.rage で つよさを かえる）
		emitter(m, root, Vector3.new(0, -1.4, 0.3), "HA_Rage", { Texture = FIRE, Color = if evo then ColorSequence.new(rgb(255, 236, 150), rgb(255, 130, 10)) else ColorSequence.new(rgb(255, 150, 50), rgb(200, 10, 10)), LightEmission = 0.7, Size = seq(2.1, 0.3), Transparency = seq(0.35, 1), Lifetime = NumberRange.new(0.45, 0.8), Speed = NumberRange.new(4, 8), SpreadAngle = Vector2.new(24, 24), EmissionDirection = Enum.NormalId.Top, Rate = 0 })
	elseif job == "melody" then
		-- 音の つぶ：テンポが 上がるほど ふえる（Mutation.tempo）
		emitter(m, root, Vector3.new(0, -0.8, 0), "HA_Beat", { Texture = SPARK, Color = ColorSequence.new(rgb(255, 255, 255), if evo == "diva" then rgb(150, 196, 255) elseif evo then rgb(255, 110, 50) else rgb(90, 235, 255)), LightEmission = 1, Size = seq(0.24, 0), Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(1, 2.4), Acceleration = Vector3.new(0, 3, 0), SpreadAngle = Vector2.new(180, 180), Rate = 6 })
	elseif job == "papillon" then
		emitter(m, root, Vector3.new(0, 0.6, 0.8), "HA_Scale", { Texture = SPARK, Color = ColorSequence.new(rgb(255, 246, 235), if evo == "bee" then rgb(255, 180, 40) elseif evo then rgb(110, 240, 225) else rgb(170, 120, 255)), LightEmission = 0.9, Size = seq(0.2, 0), Lifetime = NumberRange.new(0.8, 1.5), Speed = NumberRange.new(0.4, 1.4), Acceleration = Vector3.new(0, -1.6, 0), SpreadAngle = Vector2.new(180, 180), Rate = 10 })
	elseif job == "mirror" then
		emitter(m, root, Vector3.zero, "HA_Glint", { Texture = SPARK, Color = if evo == "glass" then ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(120, 200, 255)), ColorSequenceKeypoint.new(0.35, rgb(120, 240, 160)), ColorSequenceKeypoint.new(0.7, rgb(255, 214, 90)), ColorSequenceKeypoint.new(1, rgb(255, 120, 120)) }) else ColorSequence.new(rgb(255, 255, 255), if evo then rgb(255, 214, 90) else rgb(180, 230, 255)), LightEmission = 1, Size = seq(0.26, 0), Lifetime = NumberRange.new(0.3, 0.6), Speed = NumberRange.new(0.4, 1.2), SpreadAngle = Vector2.new(180, 180), Rate = 7 })
	elseif job == "wind" then
		emitter(m, root, Vector3.new(0, -2.4, 0), "HA_Wind", { Color = ColorSequence.new(rgb(235, 255, 250), if evo then rgb(90, 140, 255) else rgb(110, 255, 205)), LightEmission = 0.6, Size = seq(0.12, 0), Transparency = seq(0.3, 1), Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(4, 8), SpreadAngle = Vector2.new(180, 20), Rate = 12 })
	elseif job == "shadow" then
		emitter(m, root, Vector3.new(0, -2.6, 0), "HA_ShadowFire", { Texture = FIRE, Color = if evo == "moon" then ColorSequence.new(rgb(150, 215, 255), rgb(14, 34, 110)) elseif evo == "moong" then ColorSequence.new(rgb(255, 206, 90), rgb(60, 26, 0)) elseif evo then ColorSequence.new(rgb(230, 20, 40), rgb(24, 0, 4)) else ColorSequence.new(rgb(150, 60, 230), rgb(20, 0, 40)), LightEmission = 0.2, Size = seq(1.1, 0.2), Transparency = seq(0.2, 1), Lifetime = NumberRange.new(0.35, 0.6), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(30, 30), EmissionDirection = Enum.NormalId.Top, Rate = 30 })
	elseif job == "ice" then
		emitter(m, root, Vector3.new(0, -1, 0), "HA_Frost", { Texture = SPARK, Color = ColorSequence.new(rgb(235, 250, 255), if evo then rgb(80, 150, 255) else rgb(150, 220, 255)), LightEmission = 0.5, Size = seq(0.18, 0), Lifetime = NumberRange.new(0.8, 1.3), Speed = NumberRange.new(0.3, 1), Acceleration = Vector3.new(0, -1.5, 0), SpreadAngle = Vector2.new(180, 180), Rate = 6 })
	elseif evo and (job == "magnet" or job == "plant" or job == "rock" or job == "slime") then
		-- 進化だけの こまかい 光（重力の つぶ・ほたる・火の粉・金の つぶ）
		local c1 = ({ magnet = rgb(232, 200, 255), plant = rgb(230, 255, 248), rock = rgb(255, 210, 110), slime = rgb(255, 240, 180) } :: any)[job]
		local c2 = ({ magnet = rgb(130, 50, 240), plant = rgb(60, 220, 200), rock = rgb(255, 60, 10), slime = rgb(240, 170, 40) } :: any)[job]
		emitter(m, root, Vector3.new(0, -0.6, 0), "HA_EvoGlow", { Texture = SPARK, Color = ColorSequence.new(c1, c2), LightEmission = 0.9, Size = seq(0.24, 0), Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(0.5, 1.6), Acceleration = Vector3.new(0, if job == "slime" then -1 else 1.6, 0), SpreadAngle = Vector2.new(180, 180), Rate = 10 })
	end
end

-- 進化アバター（EvoSets）。名前は ジョブ + 2（全身）・g_ジョブ2（ふだんの 装備）。
-- skin … シーズンの 限定アバター（PassSets）。名前は スキン・g_スキン・スキンfx
local function passSet(name: string): Instance?
	local all = script.Parent:FindFirstChild("PassSets")
	return all and all:FindFirstChild(name)
end
local function evoSet(job: string, skin: any, pre: string?): Instance?
	if typeof(skin) == "string" then
		return passSet((pre or "") .. skin)
	end
	local all = script.Parent:FindFirstChild("EvoSets")
	return all and all:FindFirstChild((pre or "") .. job .. "2")
end
function Mutation.hasEvo(job: any, skin: any?): boolean
	return typeof(job) == "string" and evoSet(job, skin) ~= nil and evoSet(job, skin, "g_") ~= nil
end
Mutation.passSet = passSet
-- 忍の 刀：左の こしの さやに おさめた つか。わざの ときは 画面の ほうで ぬく（EvoFX）
local SAYA = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, 0.8, 0.6), Vector3.new(0, -0.6, 0.8), Vector3.new(1, 0, 0))
local function sword(m: Model, char: Model, skin: string, at: Vector3, k: number, held: number)
	local set, hip = passSet(skin .. "fx"), find(char, { "LowerTorso" })
	local t = set and set:FindFirstChild("Hilt")
	if hip and t and t:IsA("MeshPart") then
		local p = t:Clone()
		p.Name = "HA_Scythe"
		p.Size = t.Size * k
		p.Parent = m
		weld(p, hip, CFrame.new(at) * SAYA * CFrame.new((t:GetAttribute("Off") :: Vector3) * k))
		p:SetAttribute("K", held)
	end
end
-- 死神の 大鎌：せなかに せおう。わざの ときは 画面の ほうで 手に もちかえる（EvoFX）
local function scythe(m: Model, tor: BasePart, k: number, z: number)
	local all = script.Parent:FindFirstChild("EvoSets")
	local set = all and all:FindFirstChild("evofx")
	if not set then
		return
	end
	for _, t in set:GetChildren() do
		if t:IsA("MeshPart") then
			local p = t:Clone()
			p.Name = "HA_Scythe"
			p.Size = t.Size * k
			p.Parent = m
			weld(p, tor, CFrame.new(0.05 * k, 0.2 * k, z * k) * CFrame.Angles(0, 0, math.rad(-34)) * CFrame.Angles(0, math.rad(92), 0) * CFrame.new((t:GetAttribute("Off") :: Vector3) * k))
			p:SetAttribute("K", k)
		end
	end
end

-- 鬼の 金棒：いつも 右手に もつ。うでを 下げると 前ななめ下、かつぐと かたの うしろへ むく
local function ironClub(m: Model, char: Model, k: number, evo: boolean?)
	local hand = find(char, { "RightHand" })
	local all = script.Parent:FindFirstChild("FxMeshes")
	local set = all and all:FindFirstChild("onifx")
	if not hand or not set then
		return
	end
	for _, n in if evo then { "ClubG" } else { "Club", "Club_N" } do
		local t = set:FindFirstChild(n)
		if t and t:IsA("MeshPart") then
			local p = t:Clone()
			p.Name = "HA_Club"
			p.Size = t.Size * k
			p.Parent = m
			weld(p, hand, CFrame.new(0, -0.05 * k, 0) * CFrame.Angles(math.rad(212), 0, 0) * CFrame.Angles(0, math.rad(90), 0) * CFrame.new((t:GetAttribute("Off") :: Vector3) * k))
		end
	end
end
-- 新ヒロインの 武器：右手に もつ（メロディ＝マイクの 槍・パピヨン＝レイピア・ミラー＝短剣）、ミラーは 左うでに 盾
-- うでを 前へ のばすと 刃先も まっすぐ 前を むく
local ARMS: { [string]: any } = {
	melody = { Set = "melodyfx", Name = "Spear", K = 0.96, Evo = rgb(255, 90, 42) },
	ice = { Set = "icefx", Name = "Spear", K = 1, Same = true, At = Vector3.new(-0.1, -0.39, 0), Tilt = -112, Evo = rgb(111, 230, 255) }, -- Same：進化しても おなじ 槍
	papillon = { Set = "papillonfx", Name = "Rapier", K = 1.1, Evo = rgb(111, 240, 230) },
	mirror = { Set = "mirrorfx", Name = "Dagger", K = 1, Off = "Shield", Evo = rgb(255, 216, 74) },
}
Mutation.ARMS = ARMS
local function arms(m: Model, char: Model, job: string, k: number, evo: any)
	if job == "magnet" and not evo then -- 右手は 赤、左手は 青に 光る
		for _, h in { { "RightHand", rgb(255, 74, 74) }, { "LeftHand", rgb(63, 155, 255) } } :: { any } do
			local limb = find(char, { h[1] })
			local p = Instance.new("Part")
			p.Name = "HA_HandGlow"
			p.Size, p.Transparency = Vector3.one * 0.1, 1
			p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.Anchored = false, false, false, true, false
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows = h[2], 7 * k, 2.2, false
			l.Parent = p
			if limb then
				p.Parent = m
				weld(p, limb, CFrame.new(0, -0.3 * k, -0.4 * k))
			end
		end
	end
	local A = ARMS[job]
	local all = script.Parent:FindFirstChild("FxMeshes")
	local own = if typeof(evo) == "string" then passSet(evo .. "fx") else nil -- スキンの 武器
	local set = own or A and all and all:FindFirstChild(A.Set)
	if not A or not set then
		return
	end
	local function hold(name: string, part: string, at: CFrame, size: number)
		local limb = find(char, { part })
		local want = name .. (if evo and not own and not A.Same then "G" else "")
		for _, t in set:GetChildren() do
			if limb and t:IsA("MeshPart") and t:GetAttribute("Part") == want then
				local p = t:Clone()
				p.Name = "HA_Weapon"
				p.Size = t.Size * size
				if evo and not own and p.Material == Enum.Material.Neon then
					p.Color = A.Evo
				end
				p.Parent = m
				weld(p, limb, at * CFrame.new((t:GetAttribute("Off") :: Vector3) * size))
			end
		end
	end
	hold(A.Name, "RightHand", CFrame.new((A.At or Vector3.new(0, -0.1, 0)) * k) * CFrame.Angles(math.rad(A.Tilt or -168), 0, 0), k * A.K)
	if A.Off then
		hold(A.Off, "LeftLowerArm", CFrame.new(-0.42 * k, -0.24 * k, 0) * CFrame.Angles(0, math.rad(90), 0), k)
		if own then -- 盾の うらがわにも バラ窓（よこから 見て いつも 見える）
			hold("Rose", "LeftLowerArm", CFrame.new(-0.42 * k, -0.24 * k, 0) * CFrame.Angles(0, math.rad(90), 0) * CFrame.new(0, 0, 0.17 * k) * CFrame.Angles(0, math.pi, 0), k)
		end
	end
end
-- メロディ：テンポが 上がるほど 音の つぶが ふえる（0〜5）
function Mutation.tempo(char: Model?, n: number)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local e = root and root:FindFirstChild("HA_Beat", true)
	if e and e:IsA("ParticleEmitter") then
		e.Rate = 6 + n * 9
	end
end
-- パピヨンの 毒：かかって いる 人の まわりに むらさきの りんぷん
function Mutation.poison(char: Model, on: boolean)
	local root = char:FindFirstChild("HumanoidRootPart")
	local at = root and root:FindFirstChild("HA_PoisonAt")
	if at then
		if not on then
			at:Destroy()
		end
	elseif on and root then
		local a = Instance.new("Attachment")
		a.Name = "HA_PoisonAt"
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = ColorSequence.new(rgb(240, 210, 255), rgb(140, 50, 230))
		pe.LightEmission = 0.7
		pe.Size = seq(0.4, 0)
		pe.Lifetime = NumberRange.new(0.6, 1.1)
		pe.Speed = NumberRange.new(1, 3)
		pe.Acceleration = Vector3.new(0, 2, 0)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Rate = 22
		pe.Parent = a
		a.Parent = root
	end
end
-- 鬼の 怒り：0（なし）〜 1（全開）
function Mutation.rage(char: Model?, k: number)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local e = root and root:FindFirstChild("HA_Rage", true) -- つぶは 体の ほうに ついている
	if e and e:IsA("ParticleEmitter") then
		e.Rate = math.floor(k * 46)
	end
end

-- 紅い 目の 光：うごくと 線に なって 尾を ひく
local EYE: { [string]: { Color3 } } = { moon = { rgb(236, 249, 255), rgb(120, 200, 255), rgb(30, 70, 200) }, moong = { rgb(255, 246, 200), rgb(255, 196, 60), rgb(170, 90, 0) } }
local function eyeTrail(m: Model, head: BasePart, skin: any, at: (Vector3) -> Vector3)
	local ec = EYE[skin] or { rgb(255, 150, 150), rgb(255, 36, 54), rgb(150, 0, 16) }
	for _, sx in { -1, 1 } do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Name, a1.Name = "HA_EyeA", "HA_EyeB"
		a0.Position = at(Vector3.new(sx * 0.17, 0.18, -0.5))
		a1.Position = at(Vector3.new(sx * 0.17, 0.05, -0.5))
		a0.Parent, a1.Parent = head, head
		local t = Instance.new("Trail")
		t.Name = "HA_EyeTrail"
		t.Attachment0, t.Attachment1 = a0, a1
		t.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, ec[1]), ColorSequenceKeypoint.new(0.25, ec[2]), ColorSequenceKeypoint.new(1, ec[3]) })
		t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.5, 0.4), NumberSequenceKeypoint.new(1, 1) })
		t.WidthScale = seq(1, 0.15)
		t.LightEmission = 1
		t.LightInfluence = 0
		t.Lifetime = 0.45
		t.MinLength = 0.04
		t.Parent = head
		extra(m, a0)
		extra(m, a1)
		extra(m, t)
	end
end

-- コスチュームを きせる。きせられなかったら false（R6 や テンプレートが ない とき）
local function costume(m: Model, char: Model, job: string, boss: string?, evo: any, full: boolean?): boolean
	local all = script.Parent:FindFirstChild(if boss then "BossSets" else "Costumes")
	if boss and not (all and all:FindFirstChild(boss)) then
		all = script.Parent:FindFirstChild("StoryBossSets")
	end
	local body = if boss then nil else BODY[evo]
	local set = if evo then evoSet(job, evo, if body and not full then "g_" else nil) else all and all:FindFirstChild(boss or job)
	local tor = find(char, { "UpperTorso" })
	if not set or not tor then
		return false
	end
	local big = if body then (if full then body.Full else body.Big) else BUILD[job] or 1
	local slim = not body and not boss and (SLIMS[job] or formed(job, evo))
	shape(char, if body then evo else job, big, slim)
	local all1 = modelScale(char) * big
	local worn = 0
	local limb: { [string]: { any } } = {}
	if not boss and not body then
		local gears = script.Parent:FindFirstChild("GearSets")
		local worn0 = if evo then evoSet(job, evo, "g_") else gears and gears:FindFirstChild("g_" .. job)
		for _, n in { "Hand", "Foot" } do
			limb[n] = grown(set, n, worn0, big, slim)
		end
	end
	for _, t in set:GetChildren() do
		local key = t:GetAttribute("Part")
		local off = t:GetAttribute("Off") :: Vector3
		if t:IsA("MeshPart") and typeof(key) == "string" then
			local orbit = string.match(key, "^Planet(%d)$")
			local att = if orbit then tor else find(char, { key })
			if att then
				local tune = if body then nil else limb[bare(key)] or (if slim then nil else SCALE[bare(key)])
				local k = all1 * (if tune then tune[1] else 1)
				local wide = if tune then tune[3] else Vector3.one
				local at = off * all1
				local sway = t:GetAttribute("Cloth")
				if slim and sway then
					wide = form(slim, bare(key))
					at = off * wide * all1
				elseif slim and not orbit then -- つばさは 形を つぶさず、つけねの いちだけ あわせる
					local fm = form(slim, bare(key))
					local h = t:GetAttribute("Hinge") :: Vector3?
					at = (if h then h * fm + (off - h) * 0.9 else off * fm) * all1
					wide = if h then Vector3.one * 0.9 else fm
				end
				if tune then
					at = (tune[2] + (off - tune[2]) * tune[1] * wide) * all1
				end
				local p = t:Clone()
				local hinge = t:GetAttribute("Hinge")
				p.Size = t.Size * k * wide
				p.Parent = m
				worn += 1
				if orbit then
					local i = tonumber(orbit) :: number
					local h = (i - 2) * 0.6
					p.Name = "HA_Orbit"
					p:SetAttribute("Phase", i * 2.1)
					p:SetAttribute("H", h)
					weld(p, att, CFrame.new(math.cos(i * 2.1) * 2.2 * k, h * k, math.sin(i * 2.1) * 2.2 * k), "OrbitWeld")
				elseif sway then
					local function put(q: Vector3): Vector3
						return (if tune then tune[2] + (q - tune[2]) * tune[1] * wide else q * wide) * all1
					end
					cloth(p, att, CFrame.new(at), put(hinge), put(t:GetAttribute("Tip")))
				elseif hinge then
					wing(p, att, CFrame.new(at), (if tune then tune[2] + (hinge - tune[2]) * tune[1] * wide elseif slim then hinge * form(slim, bare(key)) else hinge) * all1)
				else
					weld(p, att, CFrame.new(at))
				end
			end
		end
	end
	-- 1つも つかなかったら 体を かくさない（とうめい人間に しない）
	if worn == 0 then
		unshape(char)
		return false
	end
	hideBody(char)
	if job == "oni" then
		ironClub(m, char, all1 * 2.9, evo)
	end
	if not boss then
		arms(m, char, job, all1, evo)
	end
	if evo and job == "shadow" then
		if typeof(evo) == "string" then
			sword(m, char, evo, Vector3.new(-0.86, 0.14, -0.36) * SCALE.LowerTorso[3] * all1, all1 * 0.84, all1 * 1.12)
		else
			scythe(m, tor, all1 * 1.2, 0.85)
		end
		local head = find(char, { "Head" })
		local tune = SCALE.Head
		if head then
			eyeTrail(m, head, evo, function(off: Vector3): Vector3
				return (if tune then tune[2] + (off - tune[2]) * tune[1] * tune[3] else off) * all1
			end)
		end
	end
	aura(m, char, job, evo)
	local lit = ({ flame = if evo then rgb(70, 170, 255) else rgb(255, 150, 60), volt = rgb(120, 220, 255) } :: { [string]: Color3 })[job]
	if lit then
		light(tor, lit, 9)
		extra(m, tor:FindFirstChildOfClass("PointLight") :: Instance)
	end
	return true
end

-- ふだんの すがた：じぶんの アバターの まま、手・足・かた などに 装備を つける。
-- 体型は さわらない。装備の ほうを その人の 体に あわせ、大きく なりすぎない ように 上限を つける
local SWAP: { [string]: { string } } = { -- 装備と いれかわる 体
	beast = { "LowerArm" },
	rock = { "LowerArm" },
	plant = { "LowerArm", "LowerLeg" },
	slime = { "UpperArm", "LowerArm" },
}
local function fit(key: string, size: Vector3): (Vector3, number)
	local b = bare(key)
	local r = REF[b]
	local x, y, z = size.X / r.X, size.Y / r.Y, size.Z / r.Z
	local w = math.sqrt(x * z)
	if b == "UpperTorso" then
		return Vector3.new(math.clamp(x, 0.7, 1.3), math.clamp(y, 0.7, 1.35), math.clamp(z, 0.75, 1.65)), 0
	elseif b == "LowerTorso" then
		return Vector3.new(math.clamp(x, 0.7, 1.3), math.clamp(w, 0.8, 1.15), math.clamp(z, 0.75, 1.6)), 0
	elseif b == "Head" then
		return Vector3.one * math.clamp((x + z) / 2, 0.8, 1.25), 1 -- 頭の てっぺんに あわせる
	elseif b == "Hand" then
		return Vector3.one * math.clamp(w, 0.72, 1.12), 1 -- 手首に あわせる
	elseif b == "Foot" then
		return Vector3.one * math.clamp(w, 0.72, 1.12), -1 -- 足のうらに あわせる
	end
	local k = math.clamp(w, 0.72, 1.15)
	return Vector3.new(k, math.clamp(y, 0.35, 1.2), k), 0
end

-- 見本の コピー（関節が うごかない）を まっすぐ 立たせる。そうびも いっしょに うごかす。
-- ViewportFrame の 中では 体と 重ね着（ジャケットなど）は 関節を まげても まっすぐの まま 描かれる。
-- ポーズを つけると 装備だけが うごいて 肩や 靴が 体から はずれて 見えるので、まげない
local function poseFree(char: Model)
	local was: { [BasePart]: CFrame } = {}
	for _, j in JOINTS do
		local both = char:FindFirstChild(j[3]) == nil
		for _, side in if both then { "Right", "Left" } else { "" } do
			local a = char:FindFirstChild(j[2]) or char:FindFirstChild(side .. j[2])
			local b = char:FindFirstChild(side .. j[3])
			local n = side .. j[1] .. "RigAttachment"
			local aa, ba = a and a:FindFirstChild(n), b and b:FindFirstChild(n)
			if a and b and aa and ba and a:IsA("BasePart") and b:IsA("BasePart") and aa:IsA("Attachment") and ba:IsA("Attachment") then
				was[b] = b.CFrame
				b.CFrame = a.CFrame * CFrame.new(aa.Position) * CFrame.new(-ba.Position)
			end
		end
	end
	for _, c in char:GetChildren() do
		if c:IsA("Accessory") then
			local h = c:FindFirstChild("Handle")
			local w = h and (h:FindFirstChild("AccessoryWeld") or h:FindFirstChildOfClass("Weld"))
			local p: any = w and (if (w :: Weld).Part1 == h then (w :: Weld).Part0 else (w :: Weld).Part1)
			if h and not p then
				-- つなぎが Weld でない アバターも ある：おなじ 名前の 取りつけ点を もつ 体の 部分を さがす
				for _, at in h:GetChildren() do
					if at:IsA("Attachment") and not p then
						for b in was do
							if b:FindFirstChild(at.Name) then
								p = b
								break
							end
						end
					end
				end
			end
			if h and h:IsA("BasePart") and p and was[p] then
				h.CFrame = p.CFrame * (was[p]:Inverse() * h.CFrame)
			end
		end
	end
end

-- 足の 短い アバター：腰まきや マントが ゆかに ささって 足が かくれない ように、たれる ぶんを ちぢめる。
-- 体の まん中が ふつうの 人の 何倍の 高さに あるか（1より 大きくは しない）
local function hang(char: Model, k0: number): { [string]: number }
	local out = { LowerTorso = 1, UpperTorso = 1 }
	local hum = char:FindFirstChildOfClass("Humanoid")
	local from = char:FindFirstChild("HumanoidRootPart")
	if not hum or not from or not from:IsA("BasePart") then
		return out
	end
	local y = hum.HipHeight + from.Size.Y / 2
	for _, s in { { "LowerTorso", "Root" }, { "UpperTorso", "Waist" } } do
		local to = char:FindFirstChild(s[1])
		local a = from and from:FindFirstChild(s[2] .. "RigAttachment")
		local b = to and to:FindFirstChild(s[2] .. "RigAttachment")
		if not (a and b and a:IsA("Attachment") and b:IsA("Attachment")) then
			break
		end
		y += a.Position.Y - b.Position.Y
		out[s[1]] = math.clamp(y / k0 / (CENTER[s[1]].Y + FEET), 0.4, 1)
		from = to :: any
	end
	return out
end

local function gear(m: Model, char: Model, job: string, evo: any): boolean
	local all = script.Parent:FindFirstChild("GearSets")
	local set = if evo then evoSet(job, evo, "g_") else all and all:FindFirstChild("g_" .. job)
	local tor = find(char, { "UpperTorso" })
	if not set or not tor then
		return false
	end
	local k0 = modelScale(char)
	local short = hang(char, k0)
	local idle = Mutation.IDLE[job]
	if idle and idle.float then
		-- うく：根もとの つなぎめを もちあげる（体型は そのまま）
		local rp = find(char, { "HumanoidRootPart" })
		local at = rp and rp:FindFirstChild("RootRigAttachment")
		if at and at:IsA("Attachment") then
			saveOnce(at, "HA_OrigCF", CFrame.new(at.CFrame.Position / k0) * at.CFrame.Rotation)
			at.CFrame += Vector3.new(0, idle.float * k0, 0)
			CollectionService:AddTag(char, SHAPED)
			Mutation.refresh(char)
		end
	end
	if not char:IsDescendantOf(workspace) then
		poseFree(char)
	end
	local worn = 0
	for _, t in set:GetChildren() do
		local key = t:GetAttribute("Part")
		local off = t:GetAttribute("Off") :: Vector3
		if t:IsA("MeshPart") and typeof(key) == "string" then
			local orbit = string.match(key, "^Planet(%d)$")
			local att = if orbit then tor else find(char, { key })
			if att then
				local p = t:Clone()
				if orbit then
					local i = tonumber(orbit) :: number
					local k = math.clamp(tor.Size.X / k0 / 1.943, 0.8, 1.2) * k0
					local h = (i - 2) * 0.6
					p.Size = t.Size * k * 0.85
					p.Name = "HA_Orbit"
					p:SetAttribute("Phase", i * 2.1)
					p:SetAttribute("H", h)
					p.Parent = m
					weld(p, att, CFrame.new(math.cos(i * 2.1) * 2.2 * k, h * k, math.sin(i * 2.1) * 2.2 * k), "OrbitWeld")
				else
					local s = att.Size / k0
					local k, edge = fit(key, s)
					local ry = REF[bare(key)].Y
					local y = edge * s.Y / 2 + (off.Y - edge * ry / 2) * k.Y
					local sy = t.Size.Y * k.Y
					local sway = t:GetAttribute("Cloth")
					local low, cut = sy / 2 - y, if sway then nil else short[key]
					if cut and cut < 0.97 and low > s.Y / 2 + 0.25 then
						-- 体の 下の はしから 先だけ ちぢめた 長さに
						local less = (low - s.Y / 2) * (1 - cut) + s.Y / 2 * (1 - cut) * 0.5
						less = math.min(less, sy * 0.6)
						sy -= less
						y += less / 2
					end
					p.Size = Vector3.new(t.Size.X * k.X, sy, t.Size.Z * k.Z) * k0
					p.Parent = m
					local at = CFrame.new(Vector3.new(off.X * k.X, y, off.Z * k.Z) * k0)
					local hinge = t:GetAttribute("Hinge")
					if sway then
						-- 体の 下の はしから 先を、どの 段も おなじ わりあいで ちぢめる（段と 段は つながった まま）
						local less = if string.sub(sway, 1, 1) == "s" then 1 else math.max(short[key] or 1, 0.4)
						local top = -s.Y / 2
						local function squeeze(q: Vector3): Vector3
							return Vector3.new(q.X, if q.Y < top then top + (q.Y - top) * less else q.Y, q.Z)
						end
						if off.Y * k.Y < top then
							p.Size *= Vector3.new(1, less, 1)
						end
						cloth(p, att, CFrame.new(squeeze(at.Position / k0) * k0), squeeze(hinge * k) * k0, squeeze(t:GetAttribute("Tip") * k) * k0)
					elseif hinge then
						wing(p, att, at, hinge * k * k0)
					else
						weld(p, att, at)
					end
				end
				worn += 1
			end
		end
	end
	if worn == 0 then
		return false
	end
	local swap = { "Hand", "Foot" }
	-- 初期キャラの 作り直した 装備は うでも すねも まるごと いれかわる
	for _, n in (if formed(job, evo) then (if job == "slime" then { "UpperArm", "LowerArm", "LowerLeg" } else { "LowerArm", "LowerLeg" }) else SWAP[job] or {}) do
		table.insert(swap, n)
	end
	for _, n in swap do
		for _, side in { "Right", "Left" } do
			local p = char:FindFirstChild(side .. n)
			if p then
				hide(p)
				for _, d in p:GetChildren() do
					if d:IsA("Decal") then
						hide(d)
					end
				end
			end
		end
	end
	if job == "oni" then
		ironClub(m, char, k0 * 3, evo)
	end
	arms(m, char, job, k0 * 1.12, evo)
	if evo and job == "shadow" then
		if typeof(evo) == "string" then
			local hip = find(char, { "LowerTorso" })
			local s = if hip then hip.Size / REF.LowerTorso else Vector3.one * k0
			sword(m, char, evo, Vector3.new(-1.24 * s.X, 0.1 * k0, -0.42 * s.Z), k0 * 0.95, k0 * 1.2)
		else
			scythe(m, tor, k0 * 1.15, 1)
		end
		local head = find(char, { "Head" })
		if head then
			local s = head.Size
			eyeTrail(m, head, evo, function(off: Vector3): Vector3
				return Vector3.new(off.X * s.X, (off.Y - 0.04) * s.Y, -s.Z * 0.5)
			end)
		end
	end
	aura(m, char, job, evo)
	return true
end

local function strip(char: Instance)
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

function Mutation.clear(char: Instance)
	strip(char)
	CollectionService:RemoveTag(char, Mutation.WORN)
	unshape(char)
end

-- full … 全身の へんしん（奥義の あいだ・NPC）。なければ じぶんの アバターに 装備
-- ストーリーの ボスの 覚醒：オーラ・色・すこし 大きく（見た目だけ。強さは かわらない）
function Mutation.awaken(char: Model, on: boolean): boolean
	local m = char:FindFirstChild("Mutation")
	local cfg = m and BossConfig.get(m:GetAttribute("Boss"))
	if not m or not cfg or (m:GetAttribute("Awake") == true) == on then
		return false
	end
	m:SetAttribute("Awake", on or nil)
	local col, main = Color3.fromHex(cfg.Awake), Color3.fromHex(cfg.Main)
	for _, d in m:GetChildren() do
		if d:IsA("MeshPart") and d.Material == Enum.Material.Neon then
			if on then
				d:SetAttribute("Base", d.Color) -- 九尾の 目の ように ちがう 色の ところも もとに もどせる ように
			end
			d.Color = on and col or d:GetAttribute("Base") or main
		end
	end
	for _, d in char:GetDescendants() do
		if d.Name == "HA_AwakeAt" or d.Name == "HA_AwakeLight" then
			d:Destroy()
		end
	end
	local k = BossConfig.AwakeScale
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local old = modelScale(char)
	local new = if on then old * k else old / k
	pcall(char.ScaleTo, char, new)
	if root then
		root.CFrame += Vector3.new(0, 3 * (new - old), 0) -- 足が 床に うまらない ように
	end
	if on then
		local soft = col:Lerp(Color3.new(1, 1, 1), 0.45)
		for _, name in { "UpperTorso", "LowerTorso" } do
			local p = find(char, { name })
			if p then
				emitter(m, p, Vector3.new(0, -0.6, 0), "HA_Awake", { Texture = "rbxasset://textures/particles/fire_main.dds", Color = ColorSequence.new(soft, col), LightEmission = 0.8, Size = seq(2.6 * new, 0.3), Transparency = seq(0.55, 1), Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(5, 10), SpreadAngle = Vector2.new(35, 35), EmissionDirection = Enum.NormalId.Top, Rate = 26, ZOffset = -1.5 })
			end
		end
		if root then
			emitter(m, root, Vector3.new(0, -1, 0), "HA_Awake", { Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(Color3.new(1, 1, 1), col), LightEmission = 1, Size = seq(0.55, 0), Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(4, 10), Acceleration = Vector3.new(0, 10, 0), SpreadAngle = Vector2.new(180, 180), Rate = 24 })
			local l = Instance.new("PointLight")
			l.Name = "HA_AwakeLight"
			l.Color, l.Range, l.Brightness = col, 18, 2
			l.Parent = root
			extra(m, l)
		end
	end
	return true
end

-- boss … ボスの すがた（レイド = BossSets / ストーリー = StoryBossSets の 名前）
-- evo … true＝進化アバター、文字＝シーズンの 限定アバター（ない タイプは いつもの すがた）
function Mutation.apply(char: Model, job: string, full: boolean?, boss: string?, evo: any)
	if not evo or boss or not Mutation.hasEvo(job, evo) then
		evo = false
	end
	strip(char)
	unshape(char)
	local fn = Build[job]
	if not fn then
		CollectionService:RemoveTag(char, Mutation.WORN)
		return
	end
	local m = Instance.new("Model")
	m.Name = "Mutation"
	m:SetAttribute("Job", job)
	m.Parent = char
	local ok = if full or boss or BODY[evo] then costume(m, char, job, boss, evo, full == true) else gear(m, char, job, evo)
	if not ok then
		fn(m, char)
	end
	m:SetAttribute("Full", full == true or boss ~= nil)
	m:SetAttribute("Boss", boss)
	m:SetAttribute("Evo", (evo and ok and true) or nil)
	m:SetAttribute("Skin", if ok and typeof(evo) == "string" then evo else nil)
	CollectionService:AddTag(char, Mutation.WORN)
end

return Mutation
