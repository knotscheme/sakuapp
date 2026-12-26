--!strict
-- 模型を読み込み、広場を組み立てる
local RS, Insert, Lighting = game:GetService("ReplicatedStorage"), game:GetService("InsertService"), game:GetService("Lighting")
local Shared = RS.Shared
local Rules = require(Shared.Rules)
local C, A, Assets, Path, V = require(Shared.Config), require(Shared.Arena), require(Shared.Assets), require(Shared.Path), require(Shared.Village)
local Swords, House, Room, Stage = require(Shared.Swords), require(Shared.House), require(Shared.Room), require(Shared.Stage)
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

-- 先へ進めない時に、道をふさぐ濃い霧
function World.fog(map: Instance, gates: any)
	local mist: any = {}
	for k, g in gates do
		local p = block(map, CFrame.new(Stage.at(g.x, g.y, 1.6)) * CFrame.Angles(0, math.rad(g.yaw), 0), Vector3.new((g.side or 2.8) * 2, 3.2, 0.4) * M, "Mist")
		p.CanCollide, p.CanQuery = false, false
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Rate, e.Lifetime, e.Speed, e.Enabled = "rbxasset://textures/particles/smoke_main.dds", 16 * math.max(1, (g.side or 2.8) / 2.8), NumberRange.new(2, 4), NumberRange.new(0.2, 1), false
		e.Size, e.Transparency = NumberSequence.new(7, 11), NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(0.7, 0.35), NumberSequenceKeypoint.new(1, 1) })
		e.Color, e.LightInfluence, e.SpreadAngle, e.Rotation = ColorSequence.new(Color3.fromRGB(60, 66, 68)), 0.7, Vector2.new(180, 180), NumberRange.new(0, 360)
		e.Parent = p
		mist[k] = e
	end
	function World.gate(step: string) for k, e in mist do e.Enabled = gates[k].on[step] == true end end
end
-- 奥義で呼ぶ妖怪は、どの刀を持つ人が来ても出せるように、どこでも全員ぶん読み込む
local YOKAI = { "oni", "katashiro", "gaki", "karakasa", "kamaitachi", "mokugyo", "datara", "karasu", "tengu", "kappa", "dorotabo", "gama", "ushioni" }
local PART = { karasu = "wing", tengu = "wing", datara = "hammer" } :: { [string]: string } -- 体とは別の質感の部品
-- まとめて読み込む。順に待つと、模型の数だけ遅くなる
local function fetch(names: { string }): { [string]: Instance }
	local got, left = {}, #names
	for _, n in names do task.spawn(function() local m = load((Assets.models :: any)[n], n); if m then got[n] = m end; left -= 1 end) end
	while left > 0 do task.wait(0.05) end
	return got
end
function World.build(mode: string, chapter: number?)
	local town = mode == "village"
	local stage = not town and (chapter or 1) > 1 and "stage" .. (chapter :: number) or nil
	local SD: any = stage and Stage.data
	local models = Instance.new("Folder")
	models.Name = "Models"
	local who = { "hero" }
	if town then for _, n in { "tomori", "rokurota", "hatsu" } do table.insert(who, n) end end
	for _, n in stage and ({ [2] = { "enkei", "ryonen" }, [3] = { "otaki", "sayo" } } :: any)[chapter] or {} do table.insert(who, n) end
	for _, n in YOKAI do table.insert(who, n) end
	local need = table.clone(who)
	for id in Swords do table.insert(need, "sw_" .. id) end
	local kits = town and { "arena", "path", "village", "dummy" } or stage and { "arena", "path", stage } or { "arena", "path", "house" }
	for _, n in kits do table.insert(need, n) end
	local got = fetch(need)
	for _, n in who do
		local m = got[n]
		if m then
			local extra = m:FindFirstChild("InitialPoses", true) -- 読み込みの控え。使わないので送らない
			if extra then extra:Destroy() end
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") and not p:IsA("MeshPart") then -- 読み込みで付く見えない箱。体にぶつかると、主人公を地面の下へ押し出してしまう
					p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.CastShadow = true, false, false, false, 1, false
				end
				if p:IsA("MeshPart") then
					p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, true
					skin(p, string.find(p.Name, "^M_Extra") and PART[n] or n .. (string.find(p.Name, "^M_Hand") and "_hand" or (string.find(p.Name, "^M_Weapon") or string.find(p.Name, "^M_Saya")) and "_weapon" or ""))
				end
			end
			m.Parent = models
		end
	end
	-- 打った刀：形の違う五本。寸法は表のとおりに合わせ、主人公の刀の骨に乗せる
	local rack = Instance.new("Folder")
	rack.Name = "Swords"
	for id, b in Swords do
		local m = got["sw_" .. id]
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
	if town then for k, v in V.mesh do mesh[k] = v end; for k, v in require(Shared.Dummy).mesh do mesh[k] = v end elseif SD then for k, v in SD.mesh do mesh[k] = v end else for k, v in House.mesh do mesh[k] = v end end
	for _, name in kits do
		local arena = got[name]
		if not arena then continue end
		for _, p in arena:GetDescendants() do
			if p:IsA("MeshPart") then
				local n = string.match(p.Name, "^(%w+)__") or string.match(p.Name, "^(%w+)$")
				if n and mesh[n] then
					skin(p, mesh[n][1])
					if mesh[n][1] == "glow" then p.Material, p.Color = Enum.Material.Neon, town and Color3.fromRGB(240, 126, 58) or Color3.fromRGB(255, 158, 78) end -- 障子や提灯の灯り
					p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
					p.CastShadow = n ~= "Ground" and n ~= "PathG" and n ~= "PathW" and n ~= "Hito0" and n ~= "Hito1" and mesh[n][1] ~= "glow" and mesh[n][1] ~= "earth" and not string.find(n, "^Land") and mesh[n][1] ~= "shida" and mesh[n][1] ~= "ashi" and not string.find(n, "^Lamp")
					for _, w in p:GetChildren() do if w:IsA("JointInstance") or w:IsA("WeldConstraint") then w:Destroy() end end
					kit[n] = p
				end
			end
		end
	end
	local debris = Instance.new("Folder")
	debris.Name = "Bits" -- 岩と紙の人形は、効果にも使う
	for _, n in { "RockB", "Hito0", "HammerPlank", "HammerIron", "Bowl", "LampPlank", "LampGlow", "DumStrawT", "DumStrawB", "DumThatchT", "DumThatchB", "DumBarkT", "DumBarkB", "DumIronT", "DumStoneB", "BellBronze", "WheelPlank", "CrankIron", "SuzuBronze", "SuzuShoji", "WellWeb", "BoatIta" } do if kit[n] then local q = kit[n]:Clone(); q.Name = n; q.Parent = debris end end
	debris.Parent = models
	models:SetAttribute("N", #models:GetDescendants())
	models.Parent = RS

	local map = Instance.new("Folder")
	map.Name = "Map"
	local pair = { Torii = "ToriiDark", Bamboo0 = "Leaves0", Bamboo1 = "Leaves1", Bamboo2 = "Leaves2", StumpBig = "StumpBigTop", StumpA = "StumpATop", StumpB = "StumpBTop", StumpC = "StumpCTop", Jizo = "JizoBib", Logs = "LogsTop", Axe = "AxeHead" }
	local solid: any = { Jizo = { 0.6, 1.2, 0.6 }, Toro = { 0.6, 2, 0.6 }, Pole = { 0.4, 3, 0.4 }, Logs = { 1.7, 1, 1.6 } }
	-- 前後は Roblox が読み込む時に合わせている（部品の Position が (-x, z, y) と一致する）。ここで回すと裏返しになる
	local list = town and V.list or SD and SD.list or table.clone(A.list) :: any
	if not town and not SD then
		for i = #list, 1, -1 do local l = list[i]; if string.find(l[1], "^Bamboo") and l[3] < -17 and Rules.edge(Path, l[2], l[3]) < 0.4 then table.remove(list, i) end end -- 広場の竹が、手前の空き地にかからないように
		for _, n in House.set do table.insert(list, { n, Room.x, Room.y, 0, Room.yaw, 0, 1 }) end
		for _, l in Path.list do table.insert(list, l) end; for _, l in require(Shared.Trace).put do table.insert(list, l) end
	end
	local sets: any = town and V.set or SD and SD.set or {}
	for _, l in list do
		if SD and l[1] == "Bell" then continue end -- 動く物は、各自の画面が置く
		local cf = CFrame.new(at(l[2], l[3], l[4])) * CFrame.Angles(0, math.rad(l[5]), 0) * CFrame.Angles(-math.rad(l[6]), 0, 0)
		for _, n in sets[l[1]] or { l[1], pair[l[1]] } do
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
		local b = not town and not SD and solid[l[1]]
		if b then block(map, cf * CFrame.new(0, b[2] * M / 2, 0), Vector3.new(b[1], b[2], b[3]) * M, "Block") end
	end
	if SD then
		for _, b in SD.solid do block(map, CFrame.new(at(b[1], b[2], b[3])) * CFrame.Angles(0, math.rad(b[4]), 0) * CFrame.Angles(-math.rad(b[5]), 0, 0), Vector3.new(b[6], b[8], b[7]) * M, b[9]) end
		local two = chapter == 2
		local air = Instance.new("Atmosphere") -- 二章は杉の冷たい霧、三章は水から立つ、青く淀んだ靄
		air.Density, air.Offset, air.Color, air.Decay, air.Glare, air.Haze = two and 0.50 or 0.54, 0, two and Color3.fromRGB(150, 160, 162) or Color3.fromRGB(132, 148, 144), two and Color3.fromRGB(78, 88, 94) or Color3.fromRGB(66, 82, 82), 0, 3.2
		air.Parent = Lighting
		Lighting.ClockTime, Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient = two and 17.3 or 17.6, two and 1.15 or 0.85, two and Color3.fromRGB(46, 52, 56) or Color3.fromRGB(38, 48, 48), two and Color3.fromRGB(80, 90, 96) or Color3.fromRGB(64, 80, 80)
		World.fog(map, Stage.P.gates)
		map:SetAttribute("N", #map:GetDescendants())
		map.Parent = workspace
		return
	end
	block(map, CFrame.new(0, -2, 0), Vector3.new(340, 4, 340), "Floor")
	if town then
		for _, b in V.solid do block(map, CFrame.new(at(b[1], b[2], b[6] / 2)) * CFrame.Angles(0, math.rad(b[3]), 0), Vector3.new(b[4], b[6], b[5]) * M, b[6] > 2.5 and "House" or "Block") end
		local air = Instance.new("Atmosphere") -- 里の霧。森より少し薄く、灯りが遠くまで見える
		air.Density, air.Offset, air.Color, air.Decay, air.Glare, air.Haze = 0.36, 0.0, Color3.fromRGB(172, 168, 162), Color3.fromRGB(116, 100, 92), 0, 2.2
		air.Parent = Lighting
		Lighting.ClockTime, Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient = 17.5, 1.25, Color3.fromRGB(74, 74, 78), Color3.fromRGB(112, 112, 118)
		-- 通りの上に渡した、提灯の綱と、両端の柱
		local function bar(a: Vector3, b: Vector3, w: number, color: Color3, m: Enum.Material)
			local p = block(map, CFrame.lookAt((a + b) / 2, b, math.abs((b - a).Unit.Y) > 0.9 and Vector3.xAxis or Vector3.yAxis), Vector3.new(w, w, (b - a).Magnitude), "Rope")
			p.Transparency, p.Color, p.Material, p.CanCollide, p.CanQuery = 0, color, m, false, false
		end
		for _, r in V.ropes do
			for i = 2, #r do bar(at(r[i - 1][1], r[i - 1][2], r[i - 1][3]), at(r[i][1], r[i][2], r[i][3]), 0.09, Color3.fromRGB(92, 74, 50), Enum.Material.Fabric) end
			for _, e in { r[1], r[#r] } do bar(at(e[1], e[2], 0), at(e[1], e[2], e[3] + 0.18), 0.36, Color3.fromRGB(74, 52, 36), Enum.Material.Wood) end
		end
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
	World.fog(map, C.path.gates)
	map:SetAttribute("N", #map:GetDescendants())
	map.Parent = workspace
end
return World
