--!strict
-- 模型を読み込み、広場を組み立てる
local RS, Insert, Lighting = game:GetService("ReplicatedStorage"), game:GetService("InsertService"), game:GetService("Lighting")
local Shared = RS.Shared
local C, A, Assets = require(Shared.Config), require(Shared.Arena), require(Shared.Assets)
local M = C.M
local World = {}

local function at(x: number, y: number, z: number): Vector3
	return Vector3.new(-x, z, y) * M -- 制作時の座標（奥=+y, 上=+z）から
end
World.at = at

local function skin(p: MeshPart, name: string)
	local s = RS.Skins:FindFirstChild(name)
	p.TextureID = ""
	for _, o in p:GetChildren() do if o:IsA("SurfaceAppearance") then o:Destroy() end end
	p.Material = Enum.Material.SmoothPlastic
	p.Color = Color3.new(1, 1, 1)
	if s then s:Clone().Parent = p end
end

local function load(id: number, name: string): Instance?
	for i = 1, 4 do
		local ok, m = pcall(function() return Insert:LoadAsset(id) end)
		if ok and m then
			local r = m:FindFirstChildWhichIsA("Model") or m
			r.Name = name
			return r
		end
		warn("読み込み失敗", name, m)
		task.wait(1.5 * i)
	end
	return nil
end

local function block(parent: Instance, cf: CFrame, size: Vector3, name: string): Part
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Transparency, p.Size, p.CFrame, p.CanQuery, p.CastShadow = name, true, 1, size, cf, true, false
	p.Parent = parent
	return p
end

function World.build()
	local models = Instance.new("Folder")
	models.Name = "Models"
	for _, n in { "hero", "oni" } do
		local m = load(Assets.models[n], n)
		if m then
			local extra = m:FindFirstChild("InitialPoses", true) -- 読み込みの控え。使わないので送らない
			if extra then extra:Destroy() end
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") and not p:IsA("MeshPart") then -- 読み込みで付く見えない箱。体にぶつかると、主人公を地面の下へ押し出してしまう
					p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.CastShadow = true, false, false, false, 1, false
				end
				if p:IsA("MeshPart") then
					p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, true
					skin(p, n .. (string.find(p.Name, "^M_Hand") and "_hand" or (string.find(p.Name, "^M_Weapon") or string.find(p.Name, "^M_Saya")) and "_weapon" or ""))
				end
			end
			m.Parent = models
		end
	end
	local arena = load(Assets.models.arena, "arena")
	local kit: { [string]: MeshPart } = {}
	if arena then
		for _, p in arena:GetDescendants() do
			if p:IsA("MeshPart") then
				local n = string.match(p.Name, "^(%w+)__") or string.match(p.Name, "^(%w+)$")
				if n and A.mesh[n] then
					skin(p, A.mesh[n][1])
					p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
					p.CastShadow = n ~= "Ground" and n ~= "Hito0" and n ~= "Hito1"
					for _, w in p:GetChildren() do if w:IsA("JointInstance") or w:IsA("WeldConstraint") then w:Destroy() end end
					kit[n] = p
				end
			end
		end
	end
	local debris = Instance.new("Folder")
	debris.Name = "Bits" -- 岩と紙の人形は、効果にも使う
	for _, n in { "RockB", "Hito0" } do if kit[n] then local q = kit[n]:Clone(); q.Name = n; q.Parent = debris end end
	debris.Parent = models
	models:SetAttribute("N", #models:GetDescendants())
	models.Parent = RS

	local map = Instance.new("Folder")
	map.Name = "Map"
	local pair = { Torii = "ToriiDark", Bamboo0 = "Leaves0", Bamboo1 = "Leaves1", Bamboo2 = "Leaves2", StumpBig = "StumpBigTop", StumpA = "StumpATop", StumpB = "StumpBTop", StumpC = "StumpCTop" }
	-- 読み込んだ模型は前後が逆（glTF は前=+Z）なので、半回転させて合わせる
	local flip = CFrame.Angles(0, math.pi, 0)
	for _, l in A.list do
		local cf = CFrame.new(at(l[2], l[3], l[4])) * CFrame.Angles(0, math.rad(l[5]), 0) * CFrame.Angles(-math.rad(l[6]), 0, 0)
		for _, n in { l[1], pair[l[1]] } do
			local src, b = kit[n], A.mesh[n]
			if src then
				local p = src:Clone()
				p.Name = n
				p.Size = Vector3.new(b[5], b[7], b[6]) * M * l[7]
				p.CFrame = cf * CFrame.new(at(b[2], b[3], b[4]) * l[7]) * flip
				p.Parent = map
			end
		end
		if string.find(l[1], "^Stump") and l[1] ~= "StumpBig" then
			block(map, cf * CFrame.new(0, 0.7, 0), Vector3.new(1.9, 2.2, 1.9), "Block")
		end
	end
	block(map, CFrame.new(0, -2, 0), Vector3.new(340, 4, 340), "Floor")
	local h, s = A.house, A.stump
	block(map, CFrame.new(at(h[1], h[2], 0)) * CFrame.Angles(0, math.rad(h[3]), 0) * CFrame.new(0, 5, 0), Vector3.new(5.6, 0, 3.7) * M + Vector3.new(0, 14, 0), "House")
	for i = 0, 5 do block(map, CFrame.new(at(s[1], s[2], 0)) * CFrame.Angles(0, i * math.pi / 6, 0) * CFrame.new(0, 0.9, 0), Vector3.new(3.1 * M, 1.9, 0.85 * M), "Stump") end
	-- 広場の外へは出られない。入口だけ参道へ続く
	local R = C.radius + 0.6
	for i = 0, 47 do
		local a = i / 48 * 2 * math.pi
		local x, y = math.cos(a) * R, math.sin(a) * R
		if not (math.abs(x) < 1.9 and y < 0) then block(map, CFrame.lookAt(at(x, y, 4), at(0, 0, 4)), Vector3.new(7.6, 30, 1), "Wall") end
	end
	for _, q in { -1, 1 } do block(map, CFrame.new(at(q * 2.4, -23.5, 4)), Vector3.new(1, 30, 15 * M), "Wall") end
	block(map, CFrame.new(at(0, -30.5, 4)), Vector3.new(20, 30, 1), "Wall")

	local air = Instance.new("Atmosphere") -- 霧
	air.Density, air.Offset, air.Color, air.Decay, air.Glare, air.Haze = 0.52, 0.0, Color3.fromRGB(158, 172, 170), Color3.fromRGB(92, 104, 104), 0, 3.2
	air.Parent = Lighting
	for i = 1, 14 do
		local a, r = i * 2.4, 5 + (i * 7 % 13)
		local p = block(map, CFrame.new(at(math.cos(a) * r, math.sin(a) * r, 0.5)), Vector3.new(14, 1, 14), "Mist")
		p.CanCollide, p.CanQuery = false, false
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Rate, e.Lifetime, e.Speed = "rbxasset://textures/particles/smoke_main.dds", 0.7, NumberRange.new(9, 14), NumberRange.new(0.3, 0.9)
		e.Size, e.Transparency = NumberSequence.new(13, 20), NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.93), NumberSequenceKeypoint.new(0.7, 0.93), NumberSequenceKeypoint.new(1, 1) })
		e.Color, e.LightInfluence, e.SpreadAngle, e.RotSpeed, e.Rotation = ColorSequence.new(Color3.fromRGB(176, 190, 188)), 0.6, Vector2.new(180, 20), NumberRange.new(-4, 4), NumberRange.new(0, 360)
		e.Parent = p
	end
	map:SetAttribute("N", #map:GetDescendants())
	map.Parent = workspace
end
return World
