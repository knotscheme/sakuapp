--!strict
-- 模型を読み込み、広場を組み立てる
local RS, Insert, Lighting = game:GetService("ReplicatedStorage"), game:GetService("InsertService"), game:GetService("Lighting")
local Shared = RS.Shared
local Set, Otomo, Shiai = require(Shared.Set), require(Shared.Otomo) :: any, require(Shared.Shiai) :: any
local C, A, Assets, Path, V = require(Shared.Config), require(Shared.Arena), require(Shared.Assets), require(Shared.Path), require(Shared.Village)
local Swords, House, Room, Stage = require(Shared.Swords), require(Shared.House), require(Shared.Room), require(Shared.Stage)
local M = C.M
local World = {}
local Men, Omen = require(script.Parent:WaitForChild("Omen")) :: any, require(Shared.Omen) :: any

local function at(x: number, y: number, z: number): Vector3
	return Vector3.new(-x, z, y) * M -- 制作時の座標（奥=+y, 上=+z）から
end
World.at = at

-- 絵を使わない、無地の部品（肌・口・赤い布）。tools/muji.py が分ける
local MUJI: { [string]: { any } } = {
	M_Hada = { Color3.fromRGB(214, 166, 130), Enum.Material.SmoothPlastic },
	M_Kuchi = { Color3.fromRGB(190, 134, 108), Enum.Material.SmoothPlastic },
	M_Aka = { Color3.fromRGB(126, 40, 34), Enum.Material.Fabric },
}
local function skin(p: MeshPart, name: string)
	local s = RS.Skins:FindFirstChild(name)
	p.TextureID = ""
	for _, o in p:GetChildren() do if o:IsA("SurfaceAppearance") then o:Destroy() end end
	p.Material = Enum.Material.SmoothPlastic
	p.Color = Color3.new(1, 1, 1)
	local u = MUJI[p.Name]
	if u then p.Color, p.Material = u[1], u[2] elseif s then s:Clone().Parent = p end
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
local YOKAI = { "kitsune", "oni", "katashiro", "gaki", "karakasa", "kamaitachi", "mokugyo", "datara", "karasu", "tengu", "kappa", "dorotabo", "gama", "ushioni", "momen", "ningyo", "tsuchigumo", "jorogumo", "chochin", "shamisen", "oboro", "honeonna", "nunobito", "teshoji", "yanushi", "gashadokuro", "shishi", "airobo", "oniude" }
if require(Shared.Config).ch7 then for _, n in { "funayurei", "bakegani", "isonade", "umibozu" } do table.insert(YOKAI, n) end end
if (require(Shared.Config) :: any).ch8 then for _, n in { "akaname", "bakedanuki", "kama", "ungaikyo", "nue" } do table.insert(YOKAI, n) end end
if (require(Shared.Config) :: any).yo1 then for _, n in { "yotsuashi", "kageboshi", "tenko" } do table.insert(YOKAI, n) end end -- 陽子編一章
if (require(Shared.Config) :: any).yo2 then for _, n in { "uwabaki", "tobibako", "dankazoe" } do table.insert(YOKAI, n) end end -- 陽子編二章
if (require(Shared.Config) :: any).yo3 then for _, n in { "onpumushi", "yopiano" } do table.insert(YOKAI, n) end end -- 陽子編三章
local Wear: { [string]: boolean } = {}
for _, o in require(Shared.Outfit).of do Wear[o.model] = true end
local PART = { karasu = "wing", tengu = "wing", datara = "hammer", hero = "hero_extra", kyubi = "kyubi_extra", shogatsu = "shogatsu_extra", uragoromo = "uragoromo_extra", guren = "guren_extra", kaihatsu = "kaihatsu_extra", airobo = "airobo_extra", oniude = "oniude_extra", musume = "musume_extra", kitsune = "tailfox", yoko = "yoko_extra", yoko_kitsune = "yoko_extra", shishi = "shishihead" } :: { [string]: string } -- 体とは別の質感の部品
-- まとめて読み込む。順に待つと、模型の数だけ遅くなる
local function fetch(names: { string }): { [string]: Instance }
	local got, left = {}, #names
	for _, n in names do task.spawn(function() local m = load((Assets.models :: any)[n], n); if m then got[n] = m end; left -= 1 end) end
	while left > 0 do task.wait(0.05) end
	return got
end
-- 人と妖怪の模型を、画面から使えるようにする
local function people(got: any, who: { string }, models: Instance)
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
					local hito = string.match(n, "^(yoko)_") or n -- 陽子の着せ替え：顔と髪は、陽子の絵
					local own = Wear[n] and "hero" or n -- 着せ替えの刀は、主人公の刀と同じ
					skin(p, n == "musume" and p.Name == "M_Body2" and "musume_suso" or string.find(p.Name, "^M_Hair") and hito .. "_hair" or string.find(p.Name, "^M_Face") and hito .. "_face" or string.find(p.Name, "^M_Kazari") and "kazari" or string.find(p.Name, "^M_Extra") and PART[n] or (string.find(p.Name, "^M_Weapon") or string.find(p.Name, "^M_Saya")) and own .. "_weapon" or n .. (string.find(p.Name, "^M_Hand") and "_hand" or ""))
				end
			end
			m.Parent = models
		end
	end
end
-- 舞台の部品に質感を付け、名前で引けるようにする
local function dress(got: any, kits: { string }, mesh: any, town: boolean): { [string]: MeshPart }
	local kit: { [string]: MeshPart } = {}
	for _, name in kits do
		local arena = got[name]
		if not arena then continue end
		for _, p in arena:GetDescendants() do
			if p:IsA("MeshPart") then
				-- 形を写して作った部品（同じ座敷の左右など）は、読み込むと元の形の名になる。本当の名は親にある
				local up = p.Parent and string.match(p.Parent.Name, "^(%w+)__")
				local n = up and mesh[up] and up or string.match(p.Name, "^(%w+)__") or string.match(p.Name, "^(%w+)$")
				if n and mesh[n] then
					skin(p, mesh[n][1])
					if mesh[n][1] == "glow" then p.Material, p.Color = Enum.Material.Neon, town and Color3.fromRGB(212, 100, 42) or Color3.fromRGB(255, 158, 78) end -- 障子や提灯の灯り
					if mesh[n][1] == "glowr" then p.Material, p.Color = Enum.Material.Neon, Color3.fromRGB(255, 84, 40) end -- 花街の、赤い提灯
					p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
					p.CastShadow = mesh[n][1] ~= "glowr" and n ~= "Ground" and n ~= "PathG" and n ~= "SatoG" and n ~= "PathW" and n ~= "Hito0" and n ~= "Hito1" and mesh[n][1] ~= "glow" and mesh[n][1] ~= "earth" and not string.find(n, "^Land") and mesh[n][1] ~= "shida" and mesh[n][1] ~= "ashi" and not string.find(n, "^Lamp")
					for _, w in p:GetChildren() do if w:IsA("JointInstance") or w:IsA("WeldConstraint") then w:Destroy() end end
					kit[n] = p
				end
			end
		end
	end
	return kit
end
function World.build(mode: string, chapter: number?)
	local town = mode == "village"
	local stage = not town and (chapter or 1) > 1 and "stage" .. (chapter :: number) or nil
	local SD: any = stage and Stage.data
	local models = Instance.new("Folder")
	models.Name = "Models"
	local who = { "hero" }
	for n in Wear do table.insert(who, n) end
	if town then for _, n in { "tomori", "rokurota", "hatsu", "ibuki", "tsuzuri", "chiyo", "kotaro", "gensai", "zenimaru", "sumi", "shiro", "itono", "tanmonoya", "musume" } do table.insert(who, n) end end
	if town and Omen.on then table.insert(who, "menya") end
	for _, n in Otomo.order do table.insert(who, n) end -- お供
	for _, n in not town and Set.folk(chapter or 1) or {} do table.insert(who, n) end
	for _, n in YOKAI do table.insert(who, n) end
	local need = table.clone(who)
	for id in Swords do local X = require(Shared.Config) :: any; if (id ~= "kaeribi" or X.ch7) and (id ~= "kumoi" or X.ch8) and (id ~= "yugane" or X.yo1) and (id ~= "jusanya" or X.yo2) and (id ~= "meigen" or X.yo3) and (id ~= "mukaebi" or X.kitsunebi) and (not X.shin[id] or X.tou) then table.insert(need, "sw_" .. id) end end
	if (C :: any).tou then for id in require(Shared.Kamisama) :: any do table.insert(need, "kami_" .. id) end end -- 刀に宿る神
	for _, n in Men.need() do table.insert(need, n) end -- 札と飾りは、狩りの間も着けたまま
	table.insert(need, "tsume") -- 八握の、岩の爪
	table.insert(need, "abara") -- 無縁の、肋骨
	local kits = town and { "arena", "path", "village", "dummy", "dress" } or Set.kits(chapter or 1)
	local home: any = town and (require(Shared.Config) :: any).yo1 and require(Shared.Stage22) or nil -- 陽子編のホーム。里から離れた所に建てる
	if home then table.insert(kits, "stage22") end
	local tower: any = town and (C :: any).tou and require(Shared.Stage40) or nil -- 里にそびえる、百灯の塔
	local miya: any = tower and require(Shared.Stage41) or nil -- 塔の前の、打ち直しの社
	if tower then table.insert(kits, "stage40"); table.insert(kits, "stage41") end
	for _, n in kits do table.insert(need, n) end
	local got = fetch(need)
	people(got, who, models)
	Men.box(got, models, skin)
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
	local kami = Instance.new("Folder")
	kami.Name = "Kami"
	for id, b in (C :: any).tou and require(Shared.Kamisama) or {} do
		local m = got["kami_" .. id]
		for _, p in m and m:GetDescendants() or {} do
			local n = p:IsA("MeshPart") and string.match(p.Name, "^" .. id .. "_(%a+)")
			if not n or not b[n] then continue end
			skin(p, "kami_" .. id)
			p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = id .. "_" .. n, true, false, false, false, false
			for _, w in p:GetChildren() do if w:IsA("JointInstance") or w:IsA("WeldConstraint") then w:Destroy() end end
			p.Parent = kami
		end
	end
	kami.Parent = models
	local kit: { [string]: MeshPart }
	if tower then (require(Shared.TouSato) :: any).lay(V) end
	if town then Shiai.lay(V); Omen.lay(V) end -- 試合場とお面屋を、里の地図に足す
	local q: any = town and { mesh = Set.mesh({ V, require(Shared.Dummy), require(Shared.Dress), home or tower, tower, miya }), list = V.list, sets = V.set } or Set.of(chapter or 1)
	local mesh = q.mesh
	kit = dress(got, kits, mesh, town)
	local debris = Instance.new("Folder")
	debris.Name = "Bits" -- 岩と紙の人形は、効果にも使う
	for _, n in { "RockB", "Hito0", "HammerPlank", "HammerIron", "Bowl", "LampPlank", "LampGlow", "DumStrawT", "DumStrawB", "DumThatchT", "DumThatchB", "DumBarkT", "DumBarkB", "DumIronT", "DumStoneB", "BellBronze", "WheelPlank", "CrankIron", "SuzuBronze", "SuzuShoji", "WellWeb", "BoatIta", "CraneClothTan", "HiTorii", "HiIto", "OchiPlank", "OchiShoji", "Te6Plank", "Te6Glow", "Te6Tetsu6", "Te6Shu", "Te6Bronze", "Te6Hada6", "Te6Sode6", "Gando6Plank", "Gando6Glow", "Gando6Tetsu6", "Gando6Shu", "Gando6Bronze" } do if kit[n] then local q = kit[n]:Clone(); q.Name = n; q.Parent = debris end end
	for _, p in got.tsume and got.tsume:GetDescendants() or {} do
		if p:IsA("MeshPart") then local q = p:Clone(); skin(q, "tsume"); q.Name, q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = "Claw", true, false, false, false, false; q.Parent = debris; break end
	end
	for _, p in got.abara and got.abara:GetDescendants() or {} do
		if p:IsA("MeshPart") then local q = p:Clone(); skin(q, "abara"); q.Name, q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = "Rib", true, false, false, false, false; q.Parent = debris; break end
	end
	debris.Parent = models
	models:SetAttribute("N", #models:GetDescendants())
	models.Parent = RS

	local map = Instance.new("Folder")
	map.Name = "Map"
	local solid: any = { Jizo = { 0.6, 1.2, 0.6 }, Toro = { 0.6, 2, 0.6 }, Pole = { 0.4, 3, 0.4 }, Logs = { 1.7, 1, 1.6 } }
	Set.lay(map, function(n) return kit[n] end, q, nil, function(l: any, cf: CFrame)
		if string.find(l[1], "^Stump") and l[1] ~= "StumpBig" then block(map, cf * CFrame.new(0, 0.7, 0), Vector3.new(1.9, 2.2, 1.9), "Block") end
		local b = not town and not SD and solid[l[1]]
		if b then block(map, cf * CFrame.new(0, b[2] * M / 2, 0), Vector3.new(b[1], b[2], b[3]) * M, "Block") end
	end)
	if SD then
		for _, b in SD.solid do block(map, CFrame.new(at(b[1], b[2], b[3])) * CFrame.Angles(0, math.rad(b[4]), 0) * CFrame.Angles(-math.rad(b[5]), 0, 0), Vector3.new(b[6], b[8], b[7]) * M, b[9]) end
		local air = Instance.new("Atmosphere")
		Set.sky(air, Lighting, chapter :: number)
		air.Parent = Lighting
		if chapter == Stage.tou then -- 越えた階で灯す提灯。各自の画面が、消えている物と差し替える
			local lit, l = Instance.new("Folder"), {}
			lit.Name = "Tomoshi"
			for _, v in q.list do if v[1] == "ChoX40" then local w = table.clone(v); w[1] = "ChoA40"; table.insert(l, w) end end
			Set.lay(lit, function(n) return kit[n] end, { mesh = mesh, list = l, sets = q.sets })
			lit.Parent = RS
		end
		World.fog(map, Stage.P.gates)
		map:SetAttribute("N", #map:GetDescendants())
		map.Parent = workspace
		return
	end
	block(map, CFrame.new(0, -2, 0), Vector3.new(340, 4, 340), "Floor")
	Men.stall(map, models:FindFirstChild("Kz"), at)
	if home then
		local f = Instance.new("Folder")
		f.Name = "Home"
		Set.lay(f, function(n) return kit[n] end, { mesh = mesh, list = home.list, sets = home.set }, nil, function() end)
		for _, b in home.solid do block(f, CFrame.new(at(b[1], b[2], b[3])) * CFrame.Angles(0, math.rad(b[4]), 0) * CFrame.Angles(-math.rad(b[5]), 0, 0), Vector3.new(b[6], b[8], b[7]) * M, b[9]) end
		local fine, why = pcall(function() -- 校舎の横の壁・屋根・まわりの地面と木。飾りなので、しくじっても里は止めない
			local kakoi = require(Shared.Kakoi22) :: any
			Set.lay(f, function(n) return kit[n] end, { mesh = mesh, list = kakoi.wood, sets = home.set }, nil, function() end)
			kakoi.build(f, function(n) return kit[n] end, mesh)
		end)
		if not fine then warn("校舎の囲い", why) end
		f.Parent = map
	end
	if town then
		for _, b in V.solid do block(map, CFrame.new(at(b[1], b[2], b[6] / 2)) * CFrame.Angles(0, math.rad(b[3]), 0), Vector3.new(b[4], b[6], b[5]) * M, b[6] > 2.5 and "House" or "Block") end
		do -- 着物を見る座敷。選ぶ時だけ、その人の画面に置く
			local D = require(Shared.Dress) :: any
			local f = Instance.new("Folder")
			f.Name = "Dress"
			Set.lay(f, function(n) return kit[n] end, { mesh = mesh, list = { { "Dress", D.at[1], D.at[2], D.at[3], 0, 0, 1 } }, sets = D.set }, nil, function() end)
			f.Parent = RS
		end
		if (C :: any).duel then -- 家の裏の試合場
			local g = block(map, CFrame.new(at(0, 0, -0.06)) - Vector3.new(0, 0.5, 0), Vector3.new(220 * M, 1, 220 * M), "Tsuchi") -- 里の地面の、はしの先
			g.Transparency, g.Color, g.Material, g.CanCollide, g.CanQuery, g.CastShadow = 0, Color3.fromRGB(70, 58, 44), Enum.Material.Ground, false, false, false
			local s = Instance.new("Texture")
			s.Texture, s.Face, s.StudsPerTileU, s.StudsPerTileV, s.Parent = "rbxassetid://130147389743925", Enum.NormalId.Top, 4 * M, 4 * M, g
			local f = Instance.new("Folder")
			f.Name = "Shiai"
			Set.lay(f, function(n) return kit[n] end, { mesh = mesh, list = Shiai.list, sets = V.set }, nil, function() end)
			for _, w in Shiai.tawara() do -- 土に半分うずめた、藁の俵
				local p = block(f, CFrame.new(at(w[1], w[2], 0.02)) * CFrame.Angles(0, math.rad(w[3]), 0) * CFrame.Angles(0, math.pi / 2, 0), Vector3.new(0.98, 0.17, 0.17) * M, "Tawara")
				p.Shape, p.Transparency, p.Color, p.Material, p.CanCollide, p.CanQuery = Enum.PartType.Cylinder, 0, Color3.fromRGB(126, 104, 66), Enum.Material.Fabric, false, false
			end
			f.Parent = map
		end
		for k, g in V.grow :: any do -- 章を終えるごとに増える露店や灯り。見せるかどうかは、画面が決める
			local f = Instance.new("Folder")
			f.Name = "Grow" .. k
			Set.lay(f, function(n) return kit[n] end, { mesh = mesh, list = g.list, sets = V.set }, nil, function() end)
			for _, b in g.solid do block(f, CFrame.new(at(b[1], b[2], b[6] / 2)) * CFrame.Angles(0, math.rad(b[3]), 0), Vector3.new(b[4], b[6], b[5]) * M, "Block") end
			f.Parent = map
		end
		if tower then
			local S = require(Shared.TouSato) :: any
			local f = Instance.new("Folder")
			f.Name = "Tou"
			Set.lay(f, function(n) return kit[n] end, { mesh = mesh, list = S.list, sets = V.set }, nil, function() end)
			Set.lay(f, function(n) return kit[n] end, { mesh = mesh, list = S.tower, sets = tower.set }, nil, function() end)
			Set.lay(f, function(n) return kit[n] end, { mesh = mesh, list = S.miya, sets = miya.set }, nil, function() end)
			local off, on = Instance.new("Folder"), Instance.new("Folder") -- 百の灯。消えている物は塔に、ともった物は控えに。越えた階の数だけ、各自の画面が差し替える
			off.Name, on.Name = "Hi", "TouAkari"
			for i, h in S.hi do
				for k, to in { HiX40 = off, HiA40 = on } :: any do
					local g = Instance.new("Folder")
					g.Name = tostring(i)
					Set.lay(g, function(n) return kit[n] end, { mesh = mesh, list = { { k, h[1], h[2], h[3], h[4], 0, h[5] } }, sets = tower.set }, nil, function() end)
					for _, p in g:GetChildren() do (p :: any).CastShadow = false end
					g.Parent = to
				end
			end
			off.Parent, on.Parent = f, RS
			f.Parent = map
		end
		do -- 祭り場：催しの間だけの旗や飾り。出すかどうかは、画面が決める
			local f = Instance.new("Folder")
			f.Name = "Fest"
			Set.lay(f, function(n) return kit[n] end, { mesh = mesh, list = (V :: any).raid.list, sets = V.set }, nil, function() end)
			f.Parent = map
		end
		local air = Instance.new("Atmosphere") -- 里の霧。森より少し薄く、灯りが遠くまで見える
		air.Density, air.Offset, air.Color, air.Decay, air.Glare, air.Haze = 0.36, 0.0, Color3.fromRGB(172, 168, 162), Color3.fromRGB(116, 100, 92), 0, 2.2
		air.Parent = Lighting
		Lighting.ClockTime, Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient = 17.5, 1.55, Color3.fromRGB(96, 90, 88), Color3.fromRGB(134, 128, 128)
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
-- 書き物で、終えた章の場面を見直す：その章の部品と人を、頼まれた時に一度だけ読み込む。組み立てるのは各自の画面
local asked: { [number]: boolean } = {}
function World.film(ch: number)
	if asked[ch] or not Stage.name[ch] then return end
	asked[ch] = true
	local kits, who = Set.kits(ch), {}
	for _, n in Set.folk(ch) do if not RS.Models:FindFirstChild(n) then table.insert(who, n) end end
	local need = table.clone(kits)
	for _, n in who do table.insert(need, n) end
	local got = fetch(need)
	for _, n in need do if not got[n] then asked[ch] = nil return end end -- 届かなければ、次に頼まれた時にもう一度
	people(got, who, RS.Models)
	local f = Instance.new("Folder")
	f.Name = "Kit" .. ch
	local n = 0
	for k, p in dress(got, kits, Set.of(ch).mesh, false) do p.Name = k; p.Parent = f; n += 1 end
	f:SetAttribute("N", n)
	f.Parent = RS
end
return World
