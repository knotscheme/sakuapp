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

local HAT: { [string]: (Model, BasePart) -> () } = {
	helmet = function(m, head)
		local s = head.Size.Y
		mk(m, head, Vector3.new(1.2 * s, 0.75 * s, 1.2 * s), CFrame.new(0, 0.3 * s, 0.03 * s), rgb(60, 70, 85), Enum.Material.Metal, Enum.PartType.Ball)
		mk(m, head, Vector3.new(0.95 * s, 0.22 * s, 0.25 * s), CFrame.new(0, 0.12 * s, -0.5 * s), rgb(110, 255, 140), Enum.Material.Neon)
		for i = -2, 2 do
			mk(m, head, Vector3.new(0.14 * s, 0.45 * s, 0.25 * s), CFrame.new(i * 0.13 * s, 0.75 * s - math.abs(i) * 0.06 * s, 0.05 * s) * CFrame.Angles(0, 0, math.rad(i * 10)), rgb(230, 235, 245), Enum.Material.Metal, nil, true)
		end
	end,
	mask = function(m, head)
		local s = head.Size.Y
		mk(m, head, Vector3.new(0.32 * s, 1.1 * s, 1.1 * s), CFrame.new(0, 0.12 * s, 0) * CFrame.Angles(0, 0, math.rad(90)), rgb(20, 20, 30), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		for _, sx in { -1, 1 } do
			mk(m, head, Vector3.new(0.26 * s, 0.1 * s, 0.06 * s), CFrame.new(sx * 0.2 * s, 0.13 * s, -0.55 * s), rgb(255, 255, 255), Enum.Material.Neon)
			mk(m, head, Vector3.new(0.1 * s, 0.25 * s, 0.6 * s), CFrame.new(sx * 0.12 * s, 0.1 * s, 0.75 * s) * CFrame.Angles(math.rad(-20), 0, math.rad(sx * 15)), rgb(20, 20, 30), Enum.Material.Fabric)
		end
	end,
}

function Gear.clear(char: Instance)
	local g = char:FindFirstChild("HA_Gear")
	if g then
		g:Destroy()
	end
	local root = char:FindFirstChild("HumanoidRootPart")
	if root then
		for _, n in { "HA_Trail", "HA_T0", "HA_T1" } do
			local x = root:FindFirstChild(n)
			if x then
				x:Destroy()
			end
		end
	end
	local head = char:FindFirstChild("Head")
	if head then
		for _, n in { "HA_Title", "HA_Vip" } do
			local t = head:FindFirstChild(n)
			if t then
				t:Destroy()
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
		BACK[look.back](m, tor)
	end
	if look.hat and head and HAT[look.hat] then
		HAT[look.hat](m, head)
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
		tr.Lifetime = 0.35
		tr.MinLength = 0.2
		tr.LightEmission = 0.6
		tr.FaceCamera = true
		tr.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, rgb(255, 80, 80)),
			ColorSequenceKeypoint.new(0.25, rgb(255, 220, 80)),
			ColorSequenceKeypoint.new(0.5, rgb(90, 255, 120)),
			ColorSequenceKeypoint.new(0.75, rgb(80, 160, 255)),
			ColorSequenceKeypoint.new(1, rgb(200, 90, 255)),
		})
		tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		tr.Parent = root
	end
	if (look.title or look.badge) and head then
		local bb = Instance.new("BillboardGui")
		bb.Name = "HA_Title"
		bb.Size = UDim2.fromOffset(180, 26)
		bb.StudsOffsetWorldSpace = Vector3.new(0, 3.1, 0)
		bb.AlwaysOnTop = false
		bb.MaxDistance = 90
		bb.LightInfluence = 0
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.TextColor3 = rgb(255, 215, 70)
		t.TextStrokeTransparency = 0
		t.TextStrokeColor3 = rgb(25, 10, 40)
		t.Text = (look.badge and "◆ " or "") .. (look.title and ("【" .. look.title .. "】") or "ラボ メンバー")
		t.Parent = bb
		bb.Parent = head
	end
	-- VIPパス：頭の 横に 小さな 金の かんむりアイコン（上の YOU・称号と かさならない）
	if look.vip and head then
		local Art = require(script.Parent:WaitForChild("Art"))
		local bb = Instance.new("BillboardGui")
		bb.Name = "HA_Vip"
		bb.Size = UDim2.new(1.6, 0, 1.6, 0) -- studs（はなれると 小さく）
		bb.StudsOffset = Vector3.new(1.9, 0.9, 0) -- 画面で 見て 頭の 右上
		bb.AlwaysOnTop = false
		bb.MaxDistance = 90
		bb.LightInfluence = 0
		local f = Instance.new("Frame")
		f.Size = UDim2.fromScale(1, 1)
		f.BackgroundColor3 = rgb(50, 22, 90)
		f.BackgroundTransparency = 0.05
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = f
		local s = Instance.new("UIStroke")
		s.Color = rgb(255, 205, 50)
		s.Thickness = 2
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = f
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Color = ColorSequence.new(rgb(255, 255, 255), rgb(170, 150, 200))
		g.Parent = f
		local ic = Instance.new("ImageLabel")
		ic.Name = "Crown"
		ic.Size = UDim2.fromScale(0.82, 0.82)
		ic.AnchorPoint = Vector2.new(0.5, 0.5)
		ic.Position = UDim2.fromScale(0.5, 0.47)
		ic.BackgroundTransparency = 1
		ic.Image = Art.Icon.crown
		ic.Parent = f
		f.Parent = bb
		bb.Parent = head
	end
	-- 2体目の ★5：メタリック カラー（変異パーツが 金ぞくの 光に）
	if look.metal then
		local mut = char:FindFirstChild("Mutation")
		if mut and mut:GetAttribute("Job") == look.metal then
			for _, d in mut:GetDescendants() do
				if d:IsA("BasePart") and d.Material ~= Enum.Material.Neon then
					d.Material = Enum.Material.Foil
					d.Color = d.Color:Lerp(rgb(255, 210, 90), 0.45)
					d.Reflectance = 0.25
				end
			end
		end
	end
end

return Gear
