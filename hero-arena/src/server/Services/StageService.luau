--!strict
-- ステージを くみたてる（ロビーの れんしゅう場 ＋ しあい会場）。
-- たたかう 平面は Z = 中心の Z。カメラは +Z がわから 見るので、かざりは うしろ（-Z）に おく。
local CollectionService = game:GetService("CollectionService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local StageConfig = require(Shared:WaitForChild("Config"):WaitForChild("StageConfig"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))

local StageService = {}
StageService.__index = StageService

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

local function deco(p: BasePart)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	return p
end

local function cyl(parent, name, h, d, cf, color, mat)
	return part(parent, name, Vector3.new(h, d, d), cf * CFrame.Angles(0, 0, math.rad(90)), color, mat, Enum.PartType.Cylinder)
end

local function cloud(parent: Instance, c: Vector3, s: number)
	for i = 0, 4 do
		local off = Vector3.new((i - 2) * s * 0.55, math.sin(i * 1.7) * s * 0.18, (i % 2) * s * 0.2)
		local d = s * (0.7 + (2 - math.abs(i - 2)) * 0.22)
		deco(part(parent, "Cloud", Vector3.new(d, d * 0.7, d), CFrame.new(c + off), rgb(255, 255, 255), Enum.Material.SmoothPlastic, Enum.PartType.Ball))
	end
end

local function banner(parent: Instance, cf: CFrame, color: Color3)
	cyl(parent, "Pole", 12, 0.5, cf * CFrame.new(0, 6, 0), rgb(240, 220, 160), Enum.Material.Metal)
	local flag = deco(part(parent, "Flag", Vector3.new(4.5, 6, 0.2), cf * CFrame.new(2.4, 9, 0), color, Enum.Material.Fabric))
	flag.Name = "Flag"
	deco(part(parent, "Tip", Vector3.new(1, 1, 1), cf * CFrame.new(0, 12.4, 0), rgb(255, 215, 90), Enum.Material.Neon, Enum.PartType.Ball))
end

local function tower(parent: Instance, cf: CFrame, h: number, d: number, wall: Color3, roof: Color3)
	deco(cyl(parent, "Tower", h, d, cf * CFrame.new(0, h / 2, 0), wall, Enum.Material.Slate))
	-- とんがり屋根（くさびを 4まい）
	for k = 0, 3 do
		local w = deco(Instance.new("WedgePart") :: any)
		w.Anchored = true
		w.Size = Vector3.new(d * 1.2, d * 1.4, d * 0.62)
		w.CFrame = cf * CFrame.new(0, h + d * 0.7, 0) * CFrame.Angles(0, math.rad(k * 90), 0) * CFrame.new(0, 0, d * 0.31)
		w.Color = roof
		w.Material = Enum.Material.SmoothPlastic
		w.Parent = parent
	end
	banner(parent, cf * CFrame.new(0, h + d * 0.9, 0), roof)
end

function StageService.new()
	local self = setmetatable({}, StageService)
	self.folder = Instance.new("Folder")
	self.folder.Name = "Stages"
	self.folder.Parent = workspace
	self.arenas = {} :: { [number]: { center: Vector3, stage: any, model: Folder? } }
	return self
end

-- 足場（メイン ＋ すりぬけ）。どのテーマでも 同じ 形
function StageService:_platforms(f: Folder, center: Vector3, st: any, theme: any)
	local W, H = st.Main.W, st.Main.H
	local top = part(f, "Main", Vector3.new(W, H, 18), CFrame.new(center - Vector3.new(0, H / 2, 0)), theme.top, theme.topMat)
	CollectionService:AddTag(top, "HA_Ground")
	-- ふちの かざり（金の ライン）
	deco(part(f, "Trim", Vector3.new(W + 0.4, 0.6, 18.4), CFrame.new(center - Vector3.new(0, 0.6, 0)), theme.trim, Enum.Material.Metal))
	-- 下の 土台（だんだん 細く）
	for i = 1, 4 do
		local w = W * (1 - i * 0.18)
		deco(part(f, "Under", Vector3.new(w, 4, 16 - i * 1.5), CFrame.new(center - Vector3.new(0, H + i * 4 - 2, 0)), theme.under, theme.underMat))
	end
	for _, s in st.Soft do
		local p = part(f, "Soft", Vector3.new(s.W, 1, 10), CFrame.new(center + Vector3.new(s.X, s.Y - 0.5, 0)), theme.soft, Enum.Material.SmoothPlastic)
		p.Transparency = 0.1
		p:SetAttribute("Top", center.Y + s.Y)
		CollectionService:AddTag(p, "HA_Soft")
		deco(part(f, "SoftTrim", Vector3.new(s.W + 0.3, 0.3, 10.3), CFrame.new(center + Vector3.new(s.X, s.Y - 1, 0)), theme.trim, Enum.Material.Neon))
	end
end

local THEMES = {
	sky = { top = rgb(245, 242, 235), topMat = Enum.Material.Marble, trim = rgb(255, 205, 90), under = rgb(225, 220, 210), underMat = Enum.Material.Marble, soft = rgb(150, 205, 255) },
	castle = { top = rgb(170, 165, 160), topMat = Enum.Material.Cobblestone, trim = rgb(230, 190, 90), under = rgb(140, 130, 125), underMat = Enum.Material.Slate, soft = rgb(160, 110, 70) },
	lobby = { top = rgb(110, 190, 90), topMat = Enum.Material.Grass, trim = rgb(255, 210, 100), under = rgb(150, 120, 90), underMat = Enum.Material.Ground, soft = rgb(200, 160, 110) },
}

function StageService:_theme(f: Folder, center: Vector3, st: any)
	local th = st.Theme
	if th == "sky" then
		-- うしろの 大きな 門と 柱、雲
		for _, sx in { -1, 1 } do
			deco(cyl(f, "Pillar", 34, 4, CFrame.new(center + Vector3.new(sx * 26, 17, -30)), rgb(245, 240, 230), Enum.Material.Marble))
			deco(part(f, "Cap", Vector3.new(6, 2, 6), CFrame.new(center + Vector3.new(sx * 26, 35, -30)), rgb(255, 210, 100), Enum.Material.Metal))
		end
		deco(part(f, "Arch", Vector3.new(58, 3, 4), CFrame.new(center + Vector3.new(0, 37, -30)), rgb(245, 240, 230), Enum.Material.Marble))
		deco(part(f, "Sun", Vector3.new(14, 14, 1), CFrame.new(center + Vector3.new(0, 30, -32)), rgb(255, 220, 120), Enum.Material.Neon, Enum.PartType.Cylinder)).CFrame = CFrame.new(center + Vector3.new(0, 30, -32)) * CFrame.Angles(0, math.rad(90), 0)
		for i = 1, 9 do
			cloud(f, center + Vector3.new(-120 + i * 26, -25 + (i % 3) * 18, -70 - (i % 2) * 30), 10 + (i % 3) * 4)
		end
		for i = -2, 2 do
			if i ~= 0 then
				deco(part(f, "Isle", Vector3.new(14, 4, 10), CFrame.new(center + Vector3.new(i * 45, 10 + math.abs(i) * 8, -80)), rgb(120, 200, 100), Enum.Material.Grass))
			end
		end
	elseif th == "castle" then
		-- うしろの お城
		deco(part(f, "Keep", Vector3.new(40, 40, 16), CFrame.new(center + Vector3.new(0, 14, -55)), rgb(200, 195, 185), Enum.Material.Slate))
		for _, sx in { -1, 1 } do
			tower(f, CFrame.new(center + Vector3.new(sx * 28, -6, -50)), 46, 10, rgb(205, 200, 190), rgb(60, 110, 220))
			tower(f, CFrame.new(center + Vector3.new(sx * 48, -6, -70)), 34, 8, rgb(195, 190, 180), rgb(220, 60, 70))
			banner(f, CFrame.new(center + Vector3.new(sx * 34, 0, -6)), sx < 0 and rgb(60, 110, 220) or rgb(220, 60, 70))
		end
		tower(f, CFrame.new(center + Vector3.new(0, 34, -58)), 22, 9, rgb(210, 205, 195), rgb(255, 200, 80))
		for i = 1, 7 do
			cloud(f, center + Vector3.new(-110 + i * 32, 40 + (i % 2) * 14, -110), 12)
		end
	else
		-- ロビー：はた、看板、雲
		for _, sx in { -1, 1 } do
			banner(f, CFrame.new(center + Vector3.new(sx * 40, 0, -5)), sx < 0 and rgb(70, 140, 255) or rgb(255, 120, 50))
		end
		local sign = deco(part(f, "Sign", Vector3.new(40, 9, 1), CFrame.new(center + Vector3.new(0, 28, -24)), rgb(40, 50, 100), Enum.Material.Wood))
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Front
		sg.CanvasSize = Vector2.new(800, 180)
		sg.LightInfluence = 0
		sg.Parent = sign
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.Text = "⚔️ " .. GameConfig.Title .. " ⚔️"
		t.TextColor3 = rgb(255, 215, 100)
		t.TextStrokeTransparency = 0
		t.TextStrokeColor3 = rgb(20, 20, 50)
		t.Parent = sg
		for _, sx in { -1, 1 } do
			deco(cyl(f, "SignPole", 30, 1.2, CFrame.new(center + Vector3.new(sx * 19, 12, -24)), rgb(120, 80, 50), Enum.Material.Wood))
		end
		for i = 1, 8 do
			cloud(f, center + Vector3.new(-130 + i * 32, -20 + (i % 3) * 22, -80), 12)
		end
	end
end

function StageService:build(center: Vector3, st: any, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = self.folder
	self:_platforms(f, center, st, THEMES[st.Theme] or THEMES.sky)
	self:_theme(f, center, st)
	return f
end

function StageService:buildLobby()
	self.lobbyFolder = self:build(StageConfig.LobbyCenter, StageConfig.Lobby, "Lobby")
end

-- しあい会場 i を その ステージで 作りなおす
function StageService:prepare(i: number, stageId: string)
	local a = self.arenas[i]
	if a and a.model then
		a.model:Destroy()
	end
	local st = StageConfig.get(stageId) or StageConfig.List[1]
	local center = StageConfig.arenaCenter(i)
	local f = self:build(center, st, "Arena" .. i)
	self.arenas[i] = { center = center, stage = st, model = f }
	return center, st
end

function StageService:clear(i: number)
	local a = self.arenas[i]
	if a and a.model then
		a.model:Destroy()
		a.model = nil
	end
end

-- 出る いち（中心 ＋ スポーン点）
function StageService.spawnPos(center: Vector3, st: any, k: number): Vector3
	local s = st.Spawns[(k - 1) % #st.Spawns + 1]
	return center + Vector3.new(s.X, s.Y, 0)
end

return StageService
