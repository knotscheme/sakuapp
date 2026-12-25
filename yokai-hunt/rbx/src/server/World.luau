--!strict
-- 模型を読み込み、広場を組み立てる
local RS, Insert, Lighting = game:GetService("ReplicatedStorage"), game:GetService("InsertService"), game:GetService("Lighting")
local Shared = RS.Shared
local Rules = require(Shared.Rules)
local C, A, Assets, Path, V = require(Shared.Config), require(Shared.Arena), require(Shared.Assets), require(Shared.Path), require(Shared.Village)
local Swords, House, Room = require(Shared.Swords), require(Shared.House), require(Shared.Room)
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

function World.build(mode: string)
	local town = mode == "village"
	local models = Instance.new("Folder")
	models.Name = "Models"
	for _, n in town and { "hero", "tomori", "rokurota", "hatsu", "oni", "katashiro", "gaki", "karakasa", "kamaitachi" } or { "hero", "oni", "katashiro", "gaki", "karakasa", "kamaitachi" } do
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
	-- 打った刀：形の違う五本。寸法は表のとおりに合わせ、主人公の刀の骨に乗せる
	local rack = Instance.new("Folder")
	rack.Name = "Swords"
	for id, b in Swords do
		local m = load(Assets.models["sw_" .. id], id)
		if not m then continue end
		for _, p in m:GetDescendants() do
			local q = p:IsA("MeshPart") and (b[p.Name] or b[string.match(p.Name, "^(%a+)") or ""])
			if not q then continue end
			skin(p, "sw_" .. id)
			p.Name = id .. "_" .. string.match(p.Name, "^(%a+)") :: string
			p.Size = Vector3.new(q[4], q[6], q[5]) * M
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, true
			for _, w in p:GetChildren() do if w:IsA("JointInstance") or w:IsA("WeldConstraint") then w:Destroy() end end
			p.Parent = rack
		end
	end
	rack.Parent = models
	local kit: { [string]: MeshPart } = {}
	local mesh = table.clone(A.mesh) :: any
	for k, v in Path.mesh do mesh[k] = v end
	if town then for k, v in V.mesh do mesh[k] = v end; for k, v in require(Shared.Dummy).mesh do mesh[k] = v end else for k, v in House.mesh do mesh[k] = v end end
	for _, name in town and { "arena", "path", "village", "dummy" } or { "arena", "path", "house" } do
		local arena = load(Assets.models[name], name)
		if not arena then continue end
		for _, p in arena:GetDescendants() do
			if p:IsA("MeshPart") then
				local n = string.match(p.Name, "^(%w+)__") or string.match(p.Name, "^(%w+)$")
				if n and mesh[n] then
					skin(p, mesh[n][1])
					if mesh[n][1] == "glow" then p.Material, p.Color = Enum.Material.Neon, Color3.fromRGB(255, 158, 78) end -- 障子や提灯の灯り
					p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
					p.CastShadow = n ~= "Ground" and n ~= "PathG" and n ~= "PathW" and n ~= "Hito0" and n ~= "Hito1" and mesh[n][1] ~= "glow" and mesh[n][1] ~= "earth" and not string.find(n, "^Lamp")
					for _, w in p:GetChildren() do if w:IsA("JointInstance") or w:IsA("WeldConstraint") then w:Destroy() end end
					kit[n] = p
				end
			end
		end
	end
	local debris = Instance.new("Folder")
	debris.Name = "Bits" -- 岩と紙の人形は、効果にも使う
	for _, n in { "RockB", "Hito0", "HammerPlank", "HammerIron", "Bowl", "LampPlank", "LampGlow", "DumStrawT", "DumStrawB", "DumThatchT", "DumThatchB", "DumBarkT", "DumBarkB", "DumIronT", "DumStoneB" } do if kit[n] then local q = kit[n]:Clone(); q.Name = n; q.Parent = debris end end
	debris.Parent = models
	models:SetAttribute("N", #models:GetDescendants())
	models.Parent = RS

	local map = Instance.new("Folder")
	map.Name = "Map"
	local pair = { Torii = "ToriiDark", Bamboo0 = "Leaves0", Bamboo1 = "Leaves1", Bamboo2 = "Leaves2", StumpBig = "StumpBigTop", StumpA = "StumpATop", StumpB = "StumpBTop", StumpC = "StumpCTop", Jizo = "JizoBib", Logs = "LogsTop", Axe = "AxeHead" }
	local solid: any = { Jizo = { 0.6, 1.2, 0.6 }, Toro = { 0.6, 2, 0.6 }, Pole = { 0.4, 3, 0.4 }, Logs = { 1.7, 1, 1.6 } }
	-- 前後は Roblox が読み込む時に合わせている（部品の Position が (-x, z, y) と一致する）。ここで回すと裏返しになる
	local list = town and V.list or table.clone(A.list) :: any
	if not town then
		for i = #list, 1, -1 do local l = list[i]; if string.find(l[1], "^Bamboo") and l[3] < -17 and Rules.edge(Path, l[2], l[3]) < 0.4 then table.remove(list, i) end end -- 広場の竹が、手前の空き地にかからないように
		for _, n in House.set do table.insert(list, { n, Room.x, Room.y, 0, Room.yaw, 0, 1 }) end
		for _, l in Path.list do table.insert(list, l) end; for _, l in require(Shared.Trace).put do table.insert(list, l) end
	end
	for _, l in list do
		local cf = CFrame.new(at(l[2], l[3], l[4])) * CFrame.Angles(0, math.rad(l[5]), 0) * CFrame.Angles(-math.rad(l[6]), 0, 0)
		for _, n in town and (V.set :: any)[l[1]] or { l[1], pair[l[1]] } do
			local src, b = kit[n], mesh[n]
			if src then
				local p = src:Clone()
				p.Name = n
				p.Size = Vector3.new(b[5], b[7], b[6]) * M * l[7]
				p.CFrame = cf * CFrame.new(at(b[2], b[3], b[4]) * l[7])
				p.Parent = map
			end
		end
		if string.find(l[1], "^Stump") and l[1] ~= "StumpBig" then
			block(map, cf * CFrame.new(0, 0.7, 0), Vector3.new(1.9, 2.2, 1.9), "Block")
		end
		local b = not town and solid[l[1]]
		if b then block(map, cf * CFrame.new(0, b[2] * M / 2, 0), Vector3.new(b[1], b[2], b[3]) * M, "Block") end
	end
	block(map, CFrame.new(0, -2, 0), Vector3.new(340, 4, 340), "Floor")
	if town then
		for _, b in V.solid do block(map, CFrame.new(at(b[1], b[2], b[6] / 2)) * CFrame.Angles(0, math.rad(b[3]), 0), Vector3.new(b[4], b[6], b[5]) * M, b[6] > 2.5 and "House" or "Block") end
		local air = Instance.new("Atmosphere") -- 里の霧。森より少し薄く、灯りが遠くまで見える
		air.Density, air.Offset, air.Color, air.Decay, air.Glare, air.Haze = 0.44, 0.0, Color3.fromRGB(150, 162, 164), Color3.fromRGB(84, 92, 98), 0, 2.8
		air.Parent = Lighting
		Lighting.ClockTime, Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient = 17.75, 0.7, Color3.fromRGB(40, 46, 52), Color3.fromRGB(62, 72, 80)
		map:SetAttribute("N", #map:GetDescendants())
		map.Parent = workspace
		return
	end
	block(map, CFrame.new(at(0, -112, 0)) - Vector3.new(0, 2, 0), Vector3.new(230, 4, 130 * M), "Floor")
	block(map, CFrame.new(at(-34, -62, 0)) - Vector3.new(0, 2.02, 0), Vector3.new(60 * M, 4, 50 * M), "Floor")
	-- 木こりの家：壁・床・屋根。中を歩ける
	do
		local base = CFrame.new(at(Room.x, Room.y, 0)) * CFrame.Angles(0, math.rad(Room.yaw), 0)
		local function b(x: number, y: number, z: number, sx: number, sy: number, sz: number, name: string, tilt: CFrame?)
			block(map, base * CFrame.new(at(x, y, z)) * (tilt or CFrame.identity), Vector3.new(sx, sz, sy) * M, name)
		end
		local w, d, h, fl, e = House.w, House.d, House.h, House.floor, House.edge
		b(0, d / 2, h / 2, w, 0.2, h, "House")
		for _, q in { -1, 1 } do
			b(q * w / 2, 0, h / 2 + 0.8, 0.2, d, h + 1.6, "House")
			b(q * (w / 4 + 0.6), -d / 2, h / 2, w / 2 - 1.2, 0.2, h, "House")
			b(0, q * 2.35, h / 2 + 3.2, w, 5.9, 0.15, "House", CFrame.Angles(q * 0.575, 0, 0))
		end
		b(0, -d / 2, 2.7, 2.6, 0.2, 0.7, "House")
		b(0, (e + d / 2) / 2, fl / 2, w, d / 2 - e, fl, "Floor")
		b(0, e - 0.35, fl / 2 - 0.06, w, 0.85, 0.1, "Floor", CFrame.Angles(math.atan(fl / 0.7), 0, 0)) -- 上がり口。見えない坂で、つまずかずに上がる
		b(House.hearth[1], House.hearth[2], fl + 0.3, 1.5, 1.5, 0.6, "Block")
		b(House.post[1], House.post[2], h / 2, 0.42, 0.42, h, "Block")
		b(-3.7, -3.3, 0.5, 2.2, 1.1, 1, "Block")
		b(3.9, -3.4, 0.5, 1.2, 0.9, 1, "Block")
	end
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
	-- 分かれ道の印：低い所か、大人の目の高さに、なた目が三つ
	local cuts = {}
	for i, q in Path.marks do
		local b = kit.Notch and Path.mesh.Notch
		if b then
			local p = (kit.Notch :: MeshPart):Clone()
			for _, o in p:GetChildren() do if o:IsA("SurfaceAppearance") then o:Destroy() end end
			p.Name, p.Material, p.Color, p.Size, p.CastShadow = "Notch", Enum.Material.SmoothPlastic, Color3.fromRGB(232, 212, 164), Vector3.new(b[5], b[7], b[6]) * M, false
			p.Parent = map
			cuts[i] = { p, CFrame.new(at(q[1], q[2], 0)) * CFrame.Angles(0, math.rad(q[3]), 0) * CFrame.new(at(b[2], b[3], b[4])) }
		end
	end
	function World.marks(f: (number) -> any)
		for i, c in cuts do
			local k = f(i)
			c[1].Transparency = k == "none" and 1 or 0
			c[1].CFrame = CFrame.new(0, (k == "low" and 0.62 or 1.68) * M, 0) * c[2]
		end
	end
	World.marks(function() return "none" end)
	-- 先へ進めない時に、道をふさぐ濃い霧
	local mist: any = {}
	for k, g in C.path.gates do
		local p = block(map, CFrame.new(at(g.x, g.y, 1.6)) * CFrame.Angles(0, math.rad(g.yaw), 0), Vector3.new(5.6, 3.2, 0.4) * M, "Mist")
		p.CanCollide, p.CanQuery = false, false
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Rate, e.Lifetime, e.Speed, e.Enabled = "rbxasset://textures/particles/smoke_main.dds", 16, NumberRange.new(2, 4), NumberRange.new(0.2, 1), false
		e.Size, e.Transparency = NumberSequence.new(7, 11), NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(0.7, 0.35), NumberSequenceKeypoint.new(1, 1) })
		e.Color, e.LightInfluence, e.SpreadAngle, e.Rotation = ColorSequence.new(Color3.fromRGB(60, 66, 68)), 0.7, Vector2.new(180, 180), NumberRange.new(0, 360)
		e.Parent = p
		mist[k] = e
	end
	function World.gate(step: string) for k, e in mist do e.Enabled = C.path.gates[k].on[step] == true end end
	map:SetAttribute("N", #map:GetDescendants())
	map.Parent = workspace
end
return World
