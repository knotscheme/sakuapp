--!strict
-- ガチャの 見た目そうび（せなか・あたま・きせき・称号・バッジ・メタリック）。サーバーが つける → みんなに 見える
local Gear = {}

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

local function mk(m: Model, att: BasePart, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, shape: Enum.PartType?, wedge: boolean?): BasePart
	local p: BasePart
	if wedge then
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
	p.CastShadow = false
	p.Parent = m
	local w = Instance.new("WeldConstraint")
	w.Part0 = att
	w.Part1 = p
	w.Parent = p
	return p
end

-- 3D の そうび（FxMeshes.riftgear）。at … 原点の いち、size … 大きさ、up … 高さの いちだけ べつの 倍率
local function mesh(m: Model, att: BasePart, name: string, at: CFrame, size: number | Vector3, pass: string?, up: number?)
	local k: Vector3 = if typeof(size) == "number" then Vector3.one * size else size :: Vector3
	local all = script.Parent:FindFirstChild(pass and "PassSets" or "FxMeshes")
	local set = all and all:FindFirstChild(pass or "riftgear")
	for _, n in { name, name .. "_N" } do
		local t = set and set:FindFirstChild(n)
		if t and t:IsA("MeshPart") then
			local p = t:Clone()
			p.Size = t.Size * k
			p.CFrame = att.CFrame * at * CFrame.new((t:GetAttribute("Off") :: Vector3) * Vector3.new(k.X, up or k.Y, k.Z))
			p.Parent = m
			local w = Instance.new("WeldConstraint")
			w.Part0 = att
			w.Part1 = p
			w.Parent = p
		end
	end
end

local BACK: { [string]: (Model, BasePart) -> () } = {
	wings = function(m, tor)
		local z = tor.Size.Z / 2 + 0.2
		for _, sx in { -1, 1 } do
			mk(m, tor, Vector3.new(0.3, 0.3, 0.5), CFrame.new(sx * 0.4, 0.4, z), rgb(70, 80, 100), Enum.Material.Metal)
			for i = 0, 3 do
				local len = 2.6 - i * 0.45
				local cf = CFrame.new(sx * 0.5, 0.45 - i * 0.18, z + 0.15) * CFrame.Angles(0, 0, math.rad(sx * (70 - i * 18))) * CFrame.new(0, len / 2, 0)
				mk(m, tor, Vector3.new(0.12, len, 0.45), cf, rgb(180, 190, 210), Enum.Material.Metal)
				mk(m, tor, Vector3.new(0.14, len * 0.85, 0.12), cf * CFrame.new(0, 0, 0.2), rgb(90, 230, 255), Enum.Material.Neon)
			end
		end
	end,
	cape = function(m, tor)
		local z = tor.Size.Z / 2 + 0.12
		mk(m, tor, Vector3.new(tor.Size.X + 0.3, 0.3, 0.4), CFrame.new(0, tor.Size.Y / 2 - 0.1, z - 0.1), rgb(240, 200, 60), Enum.Material.Metal)
		for i = 0, 3 do
			local w = tor.Size.X + 0.2 + i * 0.35
			mk(m, tor, Vector3.new(w, 0.95, 0.1), CFrame.new(0, tor.Size.Y / 2 - 0.6 - i * 0.85, z + 0.12 + i * 0.16) * CFrame.Angles(math.rad(-9), 0, 0), i % 2 == 0 and rgb(210, 30, 50) or rgb(185, 20, 40), Enum.Material.Fabric)
		end
	end,
	jet = function(m, tor)
		local z = tor.Size.Z / 2 + 0.45
		mk(m, tor, Vector3.new(1.3, 1.4, 0.6), CFrame.new(0, 0.1, z), rgb(230, 120, 40), Enum.Material.Metal)
		for _, sx in { -1, 1 } do
			mk(m, tor, Vector3.new(1.4, 0.55, 0.55), CFrame.new(sx * 0.55, -0.1, z + 0.25) * CFrame.Angles(0, 0, math.rad(90)), rgb(200, 205, 215), Enum.Material.Metal, Enum.PartType.Cylinder)
			local nz = mk(m, tor, Vector3.new(0.5, 0.5, 0.5), CFrame.new(sx * 0.55, -0.85, z + 0.25), rgb(255, 170, 60), Enum.Material.Neon, Enum.PartType.Ball)
			nz.Transparency = 0.3
			local f = Instance.new("Fire")
			f.Size = 2.5
			f.Heat = -8
			f.Color = rgb(255, 140, 40)
			f.SecondaryColor = rgb(255, 230, 120)
			f.Parent = nz
		end
	end,
}

BACK.gear = function(m, tor)
	mesh(m, tor, "Gear", CFrame.new(0, 0.35, tor.Size.Z / 2 + 0.35), 0.95)
end
BACK.taiko = function(m, tor)
	mesh(m, tor, "Taiko", CFrame.new(0, 0.35, tor.Size.Z / 2 + 0.45), 1)
end

BACK.moon = function(m, tor)
	mesh(m, tor, "Swords", CFrame.new(0, 0.3, tor.Size.Z / 2 + 0.3), 0.95, "moongear")
end

-- 頭の 箱：かぶりものは この 大きさに あわせる（よこ・たて・おくゆき と まんなか）
type HeadBox = { W: number, H: number, D: number, At: CFrame }
local function headBox(char: Instance, head: BasePart): HeadBox
	local mut = char:FindFirstChild("Mutation")
	local skin = mut and mut:GetAttribute("Skin")
	if mut and (skin == "duck" or skin == "onigiri") then
		-- 着ぐるみ：ドームの 頭の 上に のせる
		for _, d in mut:GetDescendants() do
			if d:IsA("MeshPart") and d.Name == "Head" then
				if skin == "onigiri" then
					local q = d.Size.X / 3.19 -- 三角の 頭：上が せまい
					return { W = 2.2 * q, H = 1.5 * q, D = 2 * q, At = CFrame.new(0, 0.22 * q, 0) }
				end
				local k = d.Size.X / 2.4
				return { W = 2 * k, H = 1.5 * k, D = 2 * k, At = CFrame.new(0, 0.85 * k, 0) }
			end
		end
	end
	local z = head.Size
	return { W = z.X, H = z.Y, D = z.Z, At = CFrame.new() }
end

-- 頭を ぐるっと まく 帯（だ円）
local function band(m: Model, head: BasePart, b: HeadBox, y: number, h: number, thick: number, col: Color3, mat: Enum.Material)
	local n, rx, rz = 16, b.W / 2 + thick / 2, b.D / 2 + thick / 2
	for i = 0, n - 1 do
		local a0, a1 = i / n * math.pi * 2, (i + 1) / n * math.pi * 2
		local p = Vector3.new(math.cos(a0) * rx, y, math.sin(a0) * rz)
		local q = Vector3.new(math.cos(a1) * rx, y, math.sin(a1) * rz)
		mk(m, head, Vector3.new(thick, h, (q - p).Magnitude * 1.12), b.At * CFrame.lookAt((p + q) / 2, q), col, mat)
	end
end

local HAT: { [string]: (Model, BasePart, HeadBox) -> () } = {
	-- ゴーグル：茶色の ベルトと、銀の ふち・むらさきの レンズ（お店の 絵と おなじ）
	helmet = function(m, head, b)
		local w = b.W
		local y = b.H * 0.24
		local brown, brass, steel = rgb(112, 72, 50), rgb(196, 142, 62), rgb(176, 186, 200)
		band(m, head, b, y, w * 0.17, w * 0.05, brown, Enum.Material.Fabric)
		local turn = CFrame.Angles(0, math.rad(90), 0)
		for _, sx in { -1, 1 } do
			-- 顔の まるみに そわせて 少し 外を むく
			local at = b.At * CFrame.new(sx * w * 0.235, y, -b.D * 0.47) * CFrame.Angles(0, math.rad(-sx * 16), 0)
			mk(m, head, Vector3.new(w * 0.24, w * 0.4, w * 0.4), at * turn, brass, Enum.Material.Metal, Enum.PartType.Cylinder)
			mk(m, head, Vector3.new(w * 0.1, w * 0.43, w * 0.43), at * CFrame.new(0, 0, -w * 0.12) * turn, steel, Enum.Material.Metal, Enum.PartType.Cylinder)
			mk(m, head, Vector3.new(w * 0.02, w * 0.33, w * 0.33), at * CFrame.new(0, 0, -w * 0.175) * turn, rgb(150, 62, 226), Enum.Material.Neon, Enum.PartType.Cylinder)
			mk(m, head, Vector3.new(w * 0.02, w * 0.13, w * 0.13), at * CFrame.new(0, 0, -w * 0.182) * turn, rgb(74, 22, 130), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
			mk(m, head, Vector3.new(w * 0.02, w * 0.07, w * 0.07), at * CFrame.new(-w * 0.08, w * 0.08, -w * 0.182) * turn, rgb(245, 230, 255), Enum.Material.Neon, Enum.PartType.Cylinder)
			-- ベルトの 金具
			mk(m, head, Vector3.new(w * 0.09, w * 0.23, w * 0.1), b.At * CFrame.new(sx * (w / 2 + w * 0.02), y, -b.D * 0.05), steel, Enum.Material.Metal)
		end
		mk(m, head, Vector3.new(w * 0.14, w * 0.08, w * 0.08), b.At * CFrame.new(0, y, -b.D * 0.56), brown, Enum.Material.Fabric)
	end,
	mask = function(m, head, b)
		local w, y = b.W, b.H * 0.12
		local black = rgb(20, 20, 30)
		band(m, head, b, y, b.H * 0.32, w * 0.05, black, Enum.Material.SmoothPlastic)
		for _, sx in { -1, 1 } do
			mk(m, head, Vector3.new(w * 0.24, b.H * 0.1, w * 0.05), b.At * CFrame.new(sx * w * 0.19, y + b.H * 0.01, -b.D * 0.5) * CFrame.Angles(0, math.rad(-sx * 20), 0), rgb(255, 255, 255), Enum.Material.Neon)
			mk(m, head, Vector3.new(w * 0.1, b.H * 0.25, w * 0.55), b.At * CFrame.new(sx * w * 0.12, b.H * 0.06, b.D * 0.5 + w * 0.24) * CFrame.Angles(math.rad(-20), 0, math.rad(sx * 15)), black, Enum.Material.Fabric)
		end
	end,
}

-- 1.2 の 頭に あわせて 作った 3D の かぶりもの
local function worn(name: string, pass: string?): (Model, BasePart, HeadBox) -> ()
	return function(m, head, b)
		mesh(m, head, name, b.At * CFrame.new(0, 0.02 * b.H, 0), Vector3.new(b.W, (b.W + b.D) / 2, b.D) / 1.2, pass, b.H / 1.2)
	end
end
HAT.horns = worn("Horns")
HAT.fox = worn("Fox", "moongear")

local function fade(...: Color3): ColorSequence
	local cs = { ... }
	local kps = {}
	for i, c in cs do
		table.insert(kps, ColorSequenceKeypoint.new((i - 1) / (#cs - 1), c))
	end
	return ColorSequence.new(kps)
end
local TRAIL: { [string]: { Color: ColorSequence, Life: number, Core: Color3? } } = {
	rainbow = { Color = fade(rgb(255, 80, 80), rgb(255, 220, 80), rgb(90, 255, 120), rgb(80, 160, 255), rgb(200, 90, 255)), Life = 0.35 },
	clock = { Color = fade(rgb(200, 250, 255), rgb(80, 215, 255), rgb(255, 200, 80)), Life = 0.45, Core = rgb(255, 235, 170) },
	moon = { Color = fade(rgb(250, 253, 255), rgb(140, 205, 255), rgb(40, 70, 190)), Life = 0.5, Core = rgb(255, 255, 255) },
	oni = { Color = fade(rgb(255, 220, 110), rgb(255, 90, 30), rgb(120, 0, 10)), Life = 0.45, Core = rgb(255, 245, 200) },
}

function Gear.clear(char: Instance)
	local g = char:FindFirstChild("HA_Gear")
	if g then
		g:Destroy()
	end
	local root = char:FindFirstChild("HumanoidRootPart")
	if root then
		for _, n in { "HA_Trail", "HA_T0", "HA_T1", "HA_Trail2", "HA_T2", "HA_T3", "HA_Tone" } do
			local x = root:FindFirstChild(n)
			if x then
				x:Destroy()
			end
		end
	end
	local head = char:FindFirstChild("Head")
	if head then
		for _, n in { "HA_Title", "HA_Vip", "HA_Crown", "HA_Admin" } do
			local t = head:FindFirstChild(n)
			if t then
				t:Destroy()
			end
		end
	end
end

-- 体の しんから 頭までの 高さ（じっと 立った とき）。宙がえりでも かわらない
function Gear.headY(char: Instance): number
	local y, from = 0, char:FindFirstChild("HumanoidRootPart")
	for _, s in { { "LowerTorso", "Root" }, { "UpperTorso", "Waist" }, { "Head", "Neck" } } do
		local to = char:FindFirstChild(s[1])
		local a = from and from:FindFirstChild(s[2] .. "RigAttachment")
		local b = to and to:FindFirstChild(s[2] .. "RigAttachment")
		if not (a and b and a:IsA("Attachment") and b:IsA("Attachment")) then
			return 1.5
		end
		y += a.Position.Y - b.Position.Y
		from = to
	end
	return y
end

-- 頭の 上の しるしの 高さを あわせる（変身で 背が のびたとき）。いちは 体の しんから：頭と いっしょに まわらない
function Gear.place(char: Instance)
	local head = char:FindFirstChild("Head")
	local root = char:FindFirstChild("HumanoidRootPart")
	if not head then
		return
	end
	local hy = if root then nil else 0
	for _, n in { "HA_Title", "HA_Vip", "HA_Crown", "HA_Admin" } do
		local bb = head:FindFirstChild(n) :: any
		local up = bb and bb:GetAttribute("Up")
		if up then
			hy = hy or Gear.headY(char)
			local want = Vector3.new(0, hy + up, 0)
			if root and bb.Adornee ~= root then
				bb.Adornee = root
			end
			if (bb.StudsOffsetWorldSpace - want).Magnitude > 0.02 then
				bb.StudsOffsetWorldSpace = want
			end
		end
	end
end

-- look: GachaService.look の 結果（back / hat / trail / title / badge / metal）
function Gear.apply(char: Model, look: { [string]: string })
	Gear.clear(char)
	local m = Instance.new("Model")
	m.Name = "HA_Gear"
	m.Parent = char
	local tor = find(char, { "UpperTorso", "Torso" })
	local head = find(char, { "Head" })
	local root = find(char, { "HumanoidRootPart" })
	if look.back and tor and BACK[look.back] then
		-- ひよこの 着ぐるみは おなかも 背中も まるい：ふくらみの 外に つける
		local mut = char:FindFirstChild("Mutation")
		local sk = mut and mut:GetAttribute("Skin")
		local suit = mut and (sk == "duck" or sk == "onigiri") and mut:FindFirstChild("UpperTorso", true)
		if suit and suit:IsA("BasePart") then
			tor = mk(m, tor, Vector3.new(tor.Size.X, tor.Size.Y, suit.Size.Z * 0.94), CFrame.new(), rgb(255, 255, 255))
			tor.Transparency = 1
			tor.Name = "BackAt"
		end
		BACK[look.back](m, tor)
	end
	if look.hat and head and HAT[look.hat] then
		HAT[look.hat](m, head, headBox(char, head))
	end
	if look.trail and root then
		local a0 = Instance.new("Attachment")
		a0.Name = "HA_T0"
		a0.Position = Vector3.new(0, 1, 0)
		a0.Parent = root
		local a1 = Instance.new("Attachment")
		a1.Name = "HA_T1"
		a1.Position = Vector3.new(0, -1.6, 0)
		a1.Parent = root
		local tr = Instance.new("Trail")
		tr.Name = "HA_Trail"
		tr.Attachment0 = a0
		tr.Attachment1 = a1
		local td = TRAIL[look.trail] or TRAIL.rainbow
		tr.Lifetime = td.Life
		tr.MinLength = 0.2
		tr.LightEmission = 0.6
		tr.FaceCamera = true
		tr.Color = td.Color
		tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		tr.Parent = root
		if td.Core then
			-- まん中の 細い 光
			tr.WidthScale = NumberSequence.new(1, 0.2)
			local b0, b1 = a0:Clone(), a1:Clone()
			b0.Name, b1.Name = "HA_T2", "HA_T3"
			b0.Position, b1.Position = Vector3.new(0, 0.1, -0.1), Vector3.new(0, -0.35, -0.1)
			b0.Parent, b1.Parent = root, root
			local t2 = tr:Clone()
			t2.Name = "HA_Trail2"
			t2.Attachment0, t2.Attachment1 = b0, b1
			t2.Color = ColorSequence.new(td.Core)
			t2.LightEmission = 1
			t2.Lifetime = td.Life * 0.7
			t2.Parent = root
		end
	end
	if (look.title or look.badge) and head then
		local bb = Instance.new("BillboardGui")
		bb.Name = "HA_Title"
		bb.Size = UDim2.fromOffset(180, 26)
		bb:SetAttribute("Up", 3.1)
		bb.AlwaysOnTop = false
		bb.MaxDistance = 90
		bb.LightInfluence = 0
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.TextColor3 = look.badge == "rift" and rgb(140, 235, 255) or look.badge == "moon" and rgb(226, 240, 255) or rgb(255, 215, 70)
		t.TextStrokeTransparency = 0
		t.TextStrokeColor3 = rgb(25, 10, 40)
		t.Text = (look.badge and "◆ " or "") .. (look.title and ("【" .. look.title .. "】") or "ラボ メンバー")
		t.Parent = bb
		bb.Parent = head
	end
	-- 頭の 上に つむ しるし：称号の 上に、管理者 → 週間 1位の 王冠
	local up = (look.title or look.badge) and 4.2 or 3
	local function tag(name: string, w: number, h: number): BillboardGui
		local bb = Instance.new("BillboardGui")
		bb.Name = name
		bb.Size = UDim2.new(w, 0, h, 0)
		bb:SetAttribute("Up", up + h / 2)
		bb.AlwaysOnTop = false
		bb.MaxDistance = 90
		bb.LightInfluence = 0
		bb.Parent = head
		up += h + 0.15
		return bb
	end
	if look.admin and head then
		local bb = tag("HA_Admin", 3, 0.86)
		local f = Instance.new("Frame")
		f.Size = UDim2.fromScale(0.94, 0.84)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		f.Parent = bb
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.3, 0)
		c.Parent = f
		local st = Instance.new("UIStroke")
		st.Thickness = 2
		st.Color = rgb(255, 214, 110)
		st.Parent = f
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Color = ColorSequence.new(rgb(214, 40, 62), rgb(104, 10, 40))
		g.Parent = f
		local ic = Instance.new("ImageLabel")
		ic.Size = UDim2.fromScale(0.24, 0.84)
		ic.Position = UDim2.fromScale(0.05, 0.08)
		ic.BackgroundTransparency = 1
		ic.ScaleType = Enum.ScaleType.Fit
		ic.Image = require(script.Parent:WaitForChild("Art")).UI.res.star
		ic.Parent = f
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(0.64, 0.74)
		t.Position = UDim2.fromScale(0.3, 0.13)
		t.BackgroundTransparency = 1
		t.AutoLocalize = false
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.TextColor3 = rgb(255, 240, 205)
		t.Text = "ADMIN"
		t.Parent = f
	end
	if look.crown and head then
		local bb = tag("HA_Crown", 1.9, 1.37)
		local ic = Instance.new("ImageLabel")
		ic.Size = UDim2.fromScale(1, 1)
		ic.BackgroundTransparency = 1
		ic.ScaleType = Enum.ScaleType.Fit
		ic.Image = require(script.Parent:WaitForChild("Art")).UI.res.crown
		ic.Parent = bb
	end
	-- VIPパス：頭の 右上に 立体の「VIP」ロゴ（上の YOU・称号と かさならない）
	if look.vip and head then
		local Art = require(script.Parent:WaitForChild("Art"))
		local bb = Instance.new("BillboardGui")
		bb.Name = "HA_Vip"
		bb.Size = UDim2.new(2.4, 0, 1.42, 0) -- studs（はなれると 小さく）。画像は 512×302
		bb.StudsOffset = Vector3.new(2.1, 0, 0) -- 画面で 見て 頭の 右上
		bb:SetAttribute("Up", 0.9)
		bb.AlwaysOnTop = false
		bb.MaxDistance = 90
		bb.LightInfluence = 0
		local ic = Instance.new("ImageLabel")
		ic.Name = "Logo"
		ic.Size = UDim2.fromScale(1, 1)
		ic.BackgroundTransparency = 1
		ic.ScaleType = Enum.ScaleType.Fit
		ic.Image = Art.Vip
		ic.Parent = bb
		bb.Parent = head
	end
	Gear.place(char)
	-- 熟練度の 色ちがい：足もとから キラキラ
	local tone = look.tone and (look.tone == "gold" and rgb(255, 205, 70) or rgb(205, 225, 255)) or nil
	if tone and root then
		local at = Instance.new("Attachment")
		at.Name = "HA_Tone"
		at.Position = Vector3.new(0, -1, 0)
		at.Parent = root
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Color = ColorSequence.new(tone)
		pe.LightEmission = 0.9
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.34), NumberSequenceKeypoint.new(1, 0) })
		pe.Rate = look.tone == "gold" and 14 or 8
		pe.Lifetime = NumberRange.new(0.7, 1.2)
		pe.Speed = NumberRange.new(1.5, 3)
		pe.SpreadAngle = Vector2.new(50, 50)
		pe.Parent = at
	end
	-- 2体目の ★5：メタリック カラー（変異パーツが 金ぞくの 光に）
	if look.metal then
		local mut = char:FindFirstChild("Mutation")
		if mut and mut:GetAttribute("Job") == look.metal then
			for _, d in mut:GetDescendants() do
				if d:IsA("MeshPart") then
					-- 3D コスチューム：もようを のこして 金ぞくの つや、光る ところは 金いろ
					if d.Material == Enum.Material.Neon then
						d.Color = tone or rgb(255, 205, 70)
					else
						d.Material = Enum.Material.Foil
						d.Reflectance = 0.28
					end
				elseif d:IsA("BasePart") and d.Material ~= Enum.Material.Neon then
					d.Material = Enum.Material.Foil
					d.Color = d.Color:Lerp(tone or rgb(255, 210, 90), tone and 0.65 or 0.45)
					d.Reflectance = 0.25
				end
			end
		end
	end
end

return Gear
