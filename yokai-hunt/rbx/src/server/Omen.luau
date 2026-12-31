--!strict
-- お面屋の模型：名無しの札と、おようの飾りを画面から使えるようにする（Models.Kz）。里の屋台に品を並べる
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local C, O, Bui, Assets = require(Shared.Config) :: any, require(Shared.Omen) :: any, require(Shared.Kz) :: any, require(Shared.Assets) :: any
local M = C.M
local Omen = {}
-- 読み込む模型の名
function Omen.need(): { string }
	if not O.on then return {} end
	local l = { "men", "men_kao" }
	for _, b in Bui do for _, w in b do if type(w) == "table" and w.m then table.insert(l, w.m) end end end
	return l
end
local function calm(p: any) p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, true end
function Omen.box(got: any, models: Instance, skin: (MeshPart, string) -> ())
	if not O.on then return end
	local f = Instance.new("Folder")
	f.Name = "Kz"
	for _, n in { "men", "men_kao" } do -- 札の布。骨ごと残す
		local m = got[n]
		if not m then continue end
		local extra = m:FindFirstChild("InitialPoses", true)
		if extra then extra:Destroy() end
		for _, p in m:GetDescendants() do
			if p:IsA("MeshPart") and string.find(p.Name, "^M_Men") then skin(p, "")
			elseif p:IsA("BasePart") then p.Transparency = 1 end
			if p:IsA("BasePart") then calm(p); p.CastShadow = false end
		end
		m.Name = n
		m.Parent = f
	end
	for _, q in O.page("nanashi") do -- 柄は、質感のまま渡す。画面側が、札の布へ写す
		local s = RS.Skins:FindFirstChild("men_" .. q.id)
		if s then local c = s:Clone(); c.Name = "men_" .. q.id; c.Parent = f end
	end
	for _, b in Bui do for _, w in b do
		if type(w) ~= "table" or not w.m or not got[w.m] then continue end
		for _, p in got[w.m]:GetDescendants() do
			if not p:IsA("MeshPart") then continue end
			local c = p:Clone()
			for _, o in c:GetChildren() do o:Destroy() end
			skin(c, w.m); calm(c)
			c.Name = w.m
			c.Parent = f
			break
		end
	end end
	f.Parent = models
end
-- 里の屋台：棚の格子・台・品・札
function Omen.stall(map: Instance, box: Instance?, at: (number, number, number) -> Vector3)
	if not O.on then return end
	local f = Instance.new("Folder")
	f.Name = "Omenya"
	local base = CFrame.new(at(O.at[1], O.at[2], 0)) * CFrame.Angles(0, math.rad(O.at[3]), 0)
	local function wood(x: number, y: number, z: number, w: number, d: number, h: number, bamboo: boolean?, tilt: number?)
		local p = Instance.new("Part")
		p.Size, p.Color, p.Material = Vector3.new(w, h, d) * M, bamboo and Color3.fromRGB(122, 98, 56) or Color3.fromRGB(62, 42, 28), Enum.Material.Wood
		p.CFrame = base * CFrame.new(at(x, y, z)) * CFrame.Angles(math.rad(tilt or 0), 0, 0)
		calm(p); p.CastShadow = false
		p.Parent = f
	end
	for _, z in { 1.50, 1.80, 2.12 } do wood(0, 0.43, z, 2.4, 0.02, 0.02, true) end
	for _, x in { -1.17, -0.95, -0.73, -0.40, 0, 0.40, 0.73, 0.95, 1.17 } do wood(x, 0.44, 1.905, 0.018, 0.018, 0.91, true) end
	wood(0.33, -0.02, 1.14, 0.032, 0.032, 0.64); wood(-0.30, -0.06, 1.04, 0.09, 0.09, 0.44) -- 笠とずきんの台
	wood(-0.93, -0.04, 0.99, 0.50, 0.025, 0.34, nil, 7) -- 髪飾りの板
	for _, g in O.goods do
		for _, w in Bui[g[1]] or {} do
			local src = type(w) == "table" and w.m and box and box:FindFirstChild(w.m)
			if not src then continue end
			local p, k = src:Clone(), g[6]
			p.Size = Vector3.new(w.r[1], w.r[2], w.r[3]) * M * k
			p.CFrame = base * CFrame.new(at(g[2], g[3], g[4])) * CFrame.Angles(0, math.rad(g[5]), 0) * CFrame.new(Vector3.new(w.r[4], w.r[5], w.r[6]) * M * k)
			p.Parent = f
		end
	end
	for _, q in O.fuda do
		local id = Assets.img["men_" .. q[1]]
		if not id then continue end
		local p = Instance.new("Part")
		p.Size, p.Color, p.Material = Vector3.new(0.19, 0.27, 0.006) * M, Color3.fromRGB(214, 204, 184), Enum.Material.Fabric
		p.CFrame = base * CFrame.new(at(q[2], 0.40, q[3] - 0.135)) * CFrame.Angles(math.rad(-2), 0, 0)
		calm(p); p.CastShadow = false
		local g, d = Instance.new("SurfaceGui"), Instance.new("ImageLabel")
		g.Face, g.CanvasSize, g.LightInfluence, g.MaxDistance = Enum.NormalId.Front, Vector2.new(190, 270), 1, 60
		d.Size, d.BackgroundTransparency, d.Image, d.ImageRectOffset, d.ImageRectSize = UDim2.fromScale(1, 1), 1, "rbxassetid://" .. id, O.crop[1], O.crop[2]
		d.Parent = g
		g.Parent = p
		p.Parent = f
		wood(q[2], 0.40, q[3], 0.21, 0.012, 0.012)
	end
	f.Parent = map
end
return Omen
