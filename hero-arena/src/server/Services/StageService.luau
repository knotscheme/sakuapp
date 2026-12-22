--!strict
-- ステージを くみたてる（ロビーの れんしゅう場 ＋ しあい会場）。
-- たたかう 平面は Z = 中心の Z。カメラは +Z がわから 見るので、かざりは うしろ（-Z）に おく。
local CollectionService = game:GetService("CollectionService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local StageConfig = require(Shared:WaitForChild("Config"):WaitForChild("StageConfig"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Art = require(Shared:WaitForChild("Art"))
local ThemeStages = require(script.Parent:WaitForChild("ThemeStages"))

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

-- ガチャの 培養ポッド（ロビーの まんなか おく）。中の キャラは 見る人の 画面で つくる
local function labPod(f: Instance, center: Vector3)
	local m = Instance.new("Model")
	m.Name = "LabPod"
	m.Parent = f
	local base = center + Vector3.new(0, 0, -6)
	local METAL, DARK, GREEN = rgb(80, 90, 105), rgb(35, 40, 52), rgb(120, 255, 110)
	deco(cyl(m, "PodBase", 2.4, 11, CFrame.new(base + Vector3.new(0, 1.2, 0)), DARK, Enum.Material.Metal))
	deco(cyl(m, "PodRing", 0.5, 11.6, CFrame.new(base + Vector3.new(0, 2.5, 0)), GREEN, Enum.Material.Neon))
	local glass = deco(cyl(m, "PodGlass", 13, 8.4, CFrame.new(base + Vector3.new(0, 9.2, 0)), rgb(200, 255, 220), Enum.Material.Glass))
	glass.Transparency = 0.75
	local liquid = deco(cyl(m, "PodLiquid", 12.4, 8, CFrame.new(base + Vector3.new(0, 9, 0)), GREEN, Enum.Material.Neon))
	liquid.Transparency = 0.82
	deco(cyl(m, "PodCap", 2.6, 10, CFrame.new(base + Vector3.new(0, 17, 0)), DARK, Enum.Material.Metal))
	deco(cyl(m, "PodCapRing", 0.5, 10.6, CFrame.new(base + Vector3.new(0, 15.9, 0)), GREEN, Enum.Material.Neon))
	for _, sx in { -1, 1 } do
		deco(part(m, "PodPipe", Vector3.new(0.9, 16, 0.9), CFrame.new(base + Vector3.new(sx * 5.4, 9, -1.5)), METAL, Enum.Material.Metal))
		deco(part(m, "PodLight", Vector3.new(0.3, 12, 0.3), CFrame.new(base + Vector3.new(sx * 4.6, 9, 1.2)), GREEN, Enum.Material.Neon))
	end
	-- 中の キャラを うかべる 場所
	local holo = deco(part(m, "PodHolo", Vector3.new(1, 1, 1), CFrame.new(base + Vector3.new(0, 8.6, 0)), GREEN, Enum.Material.Neon))
	holo.Transparency = 1
	local light = Instance.new("PointLight")
	light.Color = GREEN
	light.Range = 22
	light.Brightness = 2.5
	light.Parent = holo
	local bub = Instance.new("ParticleEmitter")
	bub.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	bub.Color = ColorSequence.new(rgb(220, 255, 220))
	bub.LightEmission = 0.8
	bub.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0.15) })
	bub.Lifetime = NumberRange.new(1.5, 2.2)
	bub.Speed = NumberRange.new(3, 5)
	bub.EmissionDirection = Enum.NormalId.Top
	bub.SpreadAngle = Vector2.new(25, 25)
	bub.Rate = 14
	bub.Parent = holo
	-- かんばん
	local sign = deco(part(m, "PodSign", Vector3.new(16, 4.4, 0.4), CFrame.new(base + Vector3.new(0, 20.6, 0)), rgb(30, 12, 50)))
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back
	sg.CanvasSize = Vector2.new(480, 132)
	sg.LightInfluence = 0
	sg.Parent = sign
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 0.62)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.Bangers
	t.TextScaled = true
	t.TextColor3 = GREEN
	t.TextStrokeTransparency = 0
	t.Text = "MUTANT LAB"
	t.Parent = sg
	local t2 = t:Clone()
	t2.Font = Enum.Font.GothamBlack
	t2.Size = UDim2.fromScale(1, 0.38)
	t2.Position = UDim2.fromScale(0, 0.62)
	t2.TextColor3 = rgb(255, 215, 70)
	t2.Text = "★5 ギャラクシー 出現中！"
	t2.Parent = sg
	return m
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
		local p = part(f, "Soft", Vector3.new(s.W, 1, 10), CFrame.new(center + Vector3.new(s.X, s.Y - 0.5, 0)), theme.soft, theme.softMat or Enum.Material.SmoothPlastic)
		p.Transparency = 0.1
		p:SetAttribute("Top", center.Y + s.Y)
		CollectionService:AddTag(p, "HA_Soft")
		deco(part(f, "SoftTrim", Vector3.new(s.W + 0.3, 0.3, 10.3), CFrame.new(center + Vector3.new(s.X, s.Y - 1, 0)), theme.trim, Enum.Material.Neon))
	end
end

local THEMES = {
	lab = { top = rgb(150, 160, 170), topMat = Enum.Material.DiamondPlate, trim = rgb(110, 255, 90), under = rgb(70, 80, 95), underMat = Enum.Material.Metal, soft = rgb(90, 200, 120) },
	roof = { top = rgb(70, 70, 82), topMat = Enum.Material.Asphalt, trim = rgb(255, 70, 200), under = rgb(120, 70, 60), underMat = Enum.Material.Brick, soft = rgb(80, 200, 255) },
	mine = { top = rgb(120, 95, 75), topMat = Enum.Material.Slate, trim = rgb(190, 90, 255), under = rgb(80, 65, 55), underMat = Enum.Material.Rock, soft = rgb(150, 110, 70) },
	lobby = { top = rgb(140, 150, 165), topMat = Enum.Material.DiamondPlate, trim = rgb(110, 255, 90), under = rgb(60, 70, 85), underMat = Enum.Material.Metal, soft = rgb(160, 90, 230) },
}

-- うしろの 大きな 絵（アメコミの 背景）
local function backdrop(f: Folder, center: Vector3, image: string, width: number?)
	local W = width or 330
	local H = W * 193 / 330
	local p = deco(part(f, "Backdrop", Vector3.new(W, H, 1), CFrame.new(center + Vector3.new(0, 22, -75)), rgb(20, 20, 30)))
	p.CastShadow = false
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back
	sg.CanvasSize = Vector2.new(1024, 599)
	sg.LightInfluence = 0
	sg.Brightness = 1.1
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sg.Parent = p
	local img = Instance.new("ImageLabel")
	img.Size = UDim2.fromScale(1, 1)
	img.BackgroundTransparency = 1
	img.Image = image
	img.ScaleType = Enum.ScaleType.Crop
	-- 背景は 暗めに（黒を 乗算）して、キャラと 足場を 目立たせる
	img.ImageColor3 = Color3.fromRGB(150, 145, 175)
	img.Parent = sg
	-- 下の ほう（キャラが いる あたり）を さらに 暗く
	local shade = Instance.new("Frame")
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Color3.fromRGB(8, 4, 20)
	shade.BorderSizePixel = 0
	shade.Parent = sg
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 0.9), NumberSequenceKeypoint.new(1, 0.5) })
	g.Parent = shade
	return p
end

local function crystal(f: Folder, at: CFrame, h: number, color: Color3)
	local c = deco(part(f, "Crystal", Vector3.new(h * 0.35, h, h * 0.35), at * CFrame.new(0, h / 2, 0), color, Enum.Material.Neon))
	c.Transparency = 0.15
	local tip = deco(Instance.new("WedgePart") :: any)
	tip.Anchored = true
	tip.Size = Vector3.new(h * 0.35, h * 0.35, h * 0.35)
	tip.CFrame = at * CFrame.new(0, h + h * 0.175, 0)
	tip.Color = color
	tip.Material = Enum.Material.Neon
	tip.Transparency = 0.15
	tip.Parent = f
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = 14
	l.Brightness = 1.4
	l.Parent = c
end

-- 日替わりレイドの 大きな 赤い ゲート（看板に きょうの ボスの 顔）
local function raidGate(f: Folder, base: Vector3)
	local m = Instance.new("Model")
	m.Name = "RaidGate"
	m.Parent = f
	local RED, DARKR = rgb(255, 50, 70), rgb(45, 30, 40)
	for _, sx in { -1, 1 } do
		deco(part(m, "RaidPost", Vector3.new(2.4, 19, 2.4), CFrame.new(base + Vector3.new(sx * 7.5, 9.5, 0)), DARKR, Enum.Material.Metal))
		deco(part(m, "RaidLight", Vector3.new(0.5, 17, 0.5), CFrame.new(base + Vector3.new(sx * 6.1, 9.5, 1.3)), RED, Enum.Material.Neon))
		-- かいだんの ような つの
		deco(part(m, "RaidSpike", Vector3.new(1.4, 4, 1.4), CFrame.new(base + Vector3.new(sx * 7.5, 20.5, 0)) * CFrame.Angles(0, 0, math.rad(sx * -20)), DARKR, Enum.Material.Metal))
	end
	deco(part(m, "RaidTop", Vector3.new(18, 2.2, 2.6), CFrame.new(base + Vector3.new(0, 19.2, 0)), DARKR, Enum.Material.Metal))
	local portal = deco(part(m, "RaidPortal", Vector3.new(12.6, 17.6, 0.3), CFrame.new(base + Vector3.new(0, 9.2, -0.3)), RED, Enum.Material.Neon))
	portal.Transparency = 0.4
	local l = Instance.new("PointLight")
	l.Color = RED
	l.Range = 22
	l.Brightness = 2
	l.Parent = portal
	-- 看板：きょうの ボスの 絵（16:9）＋ 赤い 鉄わく ＋「RAID」と ボスの 名前
	deco(part(m, "RaidFrame", Vector3.new(16.8, 9.8, 0.3), CFrame.new(base + Vector3.new(0, 25.6, -0.3)), rgb(150, 20, 35), Enum.Material.Metal))
	for _, sx in { -1, 1 } do
		-- わくの かどの ボルト
		for _, sy in { -1, 1 } do
			deco(part(m, "RaidBolt", Vector3.new(0.7, 0.7, 0.5), CFrame.new(base + Vector3.new(sx * 7.9, 25.6 + sy * 4.4, 0.05)), rgb(255, 200, 60), Enum.Material.Metal))
		end
	end
	local sign = deco(part(m, "RaidSign", Vector3.new(16, 9, 0.4), CFrame.new(base + Vector3.new(0, 25.6, 0)), rgb(25, 10, 20), Enum.Material.SmoothPlastic))
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back
	sg.CanvasSize = Vector2.new(640, 360)
	sg.LightInfluence = 0
	sg.Parent = sign
	local face = Instance.new("ImageLabel")
	face.Name = "Face"
	face.Size = UDim2.fromScale(1, 1)
	face.BackgroundTransparency = 1
	face.ScaleType = Enum.ScaleType.Crop
	face.Image = Art.Raid and Art.Raid.Gate or ""
	face.Parent = sg
	-- 左上：日替わり の 赤い 帯
	local tag = Instance.new("Frame")
	tag.Size = UDim2.fromOffset(210, 54)
	tag.Position = UDim2.fromOffset(-10, 16)
	tag.Rotation = -4
	tag.BackgroundColor3 = rgb(220, 30, 50)
	tag.BorderSizePixel = 0
	tag.Parent = sg
	local tt = Instance.new("TextLabel")
	tt.Size = UDim2.new(1, -24, 1, -8)
	tt.Position = UDim2.fromOffset(20, 4)
	tt.BackgroundTransparency = 1
	tt.Font = Enum.Font.GothamBlack
	tt.TextScaled = true
	tt.TextColor3 = Color3.new(1, 1, 1)
	tt.Text = "日替わり"
	tt.Parent = tag
	-- 下の 帯
	local band = Instance.new("Frame")
	band.Size = UDim2.new(1, 0, 0, 175)
	band.Position = UDim2.new(0, 0, 1, -175)
	band.BackgroundColor3 = Color3.new(0, 0, 0)
	band.BorderSizePixel = 0
	band.Parent = sg
	local g = Instance.new("UIGradient")
	g.Rotation = -90
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.7, 0.25), NumberSequenceKeypoint.new(1, 1) })
	g.Parent = band
	local r = Instance.new("TextLabel")
	r.Name = "Raid"
	r.Size = UDim2.new(0.9, 0, 0, 112)
	r.AnchorPoint = Vector2.new(0.5, 1)
	r.Position = UDim2.new(0.5, 0, 1, -52)
	r.BackgroundTransparency = 1
	r.Font = Enum.Font.Bangers
	r.TextScaled = true
	r.TextColor3 = rgb(255, 70, 80)
	r.Text = "RAID BOSS"
	r.Rotation = -2
	r.Parent = sg
	local rs = Instance.new("UIStroke")
	rs.Thickness = 5
	rs.Color = rgb(30, 5, 10)
	rs.Parent = r
	local t = Instance.new("TextLabel")
	t.Name = "Title"
	t.Size = UDim2.new(0.8, 0, 0, 52)
	t.AnchorPoint = Vector2.new(0.5, 1)
	t.Position = UDim2.new(0.5, 0, 1, -4)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.TextColor3 = rgb(255, 230, 90)
	t.Text = "今日のボス"
	t.Parent = sg
	local ts = Instance.new("UIStroke")
	ts.Thickness = 4
	ts.Color = rgb(30, 5, 10)
	ts.Parent = t
	return m
end

-- ストーリーの 扉（金わくの 門。看板は ストーリーの 絵が じゅんばんに かわる）
local STORY_ART = { "beast", "flame", "magnet", "galaxy", "shadow" }
local function storyGate(f: Folder, base: Vector3)
	local m = Instance.new("Model")
	m.Name = "StoryGate"
	m.Parent = f
	local BLUE, NAVY, GOLDC = rgb(90, 190, 255), rgb(28, 30, 70), rgb(255, 205, 70)
	for _, sx in { -1, 1 } do
		deco(part(m, "StoryPost", Vector3.new(1.6, 14, 1.6), CFrame.new(base + Vector3.new(sx * 5, 7, 0)), NAVY, Enum.Material.Metal))
		deco(part(m, "StoryTrim", Vector3.new(1.9, 0.5, 1.9), CFrame.new(base + Vector3.new(sx * 5, 1, 0)), GOLDC, Enum.Material.Metal))
		deco(part(m, "StoryTrim", Vector3.new(1.9, 0.5, 1.9), CFrame.new(base + Vector3.new(sx * 5, 9.5, 0)), GOLDC, Enum.Material.Metal))
		deco(part(m, "StoryLight", Vector3.new(0.4, 13, 0.4), CFrame.new(base + Vector3.new(sx * 4.1, 7, 0.9)), GOLDC, Enum.Material.Neon))
		-- かどの 宝石
		local gem = deco(part(m, "StoryGem", Vector3.new(0.9, 0.9, 0.9), CFrame.new(base + Vector3.new(sx * 5, 15.6, 0.5)) * CFrame.Angles(0, 0, math.rad(45)), BLUE, Enum.Material.Neon))
		gem.Transparency = 0.1
	end
	deco(part(m, "StoryTop", Vector3.new(12, 1.6, 1.8), CFrame.new(base + Vector3.new(0, 14.4, 0)), NAVY, Enum.Material.Metal))
	deco(part(m, "StoryTopTrim", Vector3.new(12.2, 0.35, 1.9), CFrame.new(base + Vector3.new(0, 13.6, 0)), GOLDC, Enum.Material.Metal))
	local portal = deco(part(m, "StoryPortal", Vector3.new(8.4, 12.6, 0.3), CFrame.new(base + Vector3.new(0, 6.6, -0.2)), BLUE, Enum.Material.Neon))
	portal.Transparency = 0.35
	local l = Instance.new("PointLight")
	l.Color = BLUE
	l.Range = 20
	l.Brightness = 2
	l.Parent = portal
	local sp = Instance.new("ParticleEmitter")
	sp.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sp.Color = ColorSequence.new(rgb(255, 235, 150))
	sp.LightEmission = 0.9
	sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	sp.Lifetime = NumberRange.new(1.2, 1.8)
	sp.Speed = NumberRange.new(1, 2)
	sp.Rate = 8
	sp.EmissionDirection = Enum.NormalId.Back
	sp.Parent = portal
	-- 看板：金の わく ＋ 16:9 の 絵 ＋ STORY の 帯
	deco(part(m, "StoryFrame", Vector3.new(11.8, 6.9, 0.3), CFrame.new(base + Vector3.new(0, 18.7, -0.3)), GOLDC, Enum.Material.Metal))
	local sign = deco(part(m, "StorySign", Vector3.new(11.2, 6.3, 0.4), CFrame.new(base + Vector3.new(0, 18.7, 0)), NAVY, Enum.Material.SmoothPlastic))
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back
	sg.CanvasSize = Vector2.new(640, 360)
	sg.LightInfluence = 0
	sg.Parent = sign
	local img = Instance.new("ImageLabel")
	img.Name = "Art"
	img.Size = UDim2.fromScale(1, 1)
	img.BackgroundTransparency = 1
	img.ScaleType = Enum.ScaleType.Crop
	img.Image = Art.Story[STORY_ART[1]] or ""
	img.Parent = sg
	local band = Instance.new("Frame")
	band.Size = UDim2.new(1, 0, 0, 175)
	band.Position = UDim2.new(1, 0, 1, -175)
	band.AnchorPoint = Vector2.new(1, 0)
	band.BackgroundColor3 = Color3.new(0, 0, 0)
	band.BorderSizePixel = 0
	band.Parent = sg
	local g = Instance.new("UIGradient")
	g.Rotation = -90
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.7, 0.25), NumberSequenceKeypoint.new(1, 1) })
	g.Parent = band
	local t = Instance.new("TextLabel")
	t.Name = "Title"
	t.Size = UDim2.new(0.9, 0, 0, 112)
	t.AnchorPoint = Vector2.new(0.5, 1)
	t.Position = UDim2.new(0.5, 0, 1, -52)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.Bangers
	t.TextScaled = true
	t.TextColor3 = GOLDC
	t.Text = "STORY"
	t.Rotation = -2
	t.Parent = sg
	local st = Instance.new("UIStroke")
	st.Thickness = 5
	st.Color = rgb(20, 10, 40)
	st.Parent = t
	local jp = Instance.new("TextLabel")
	jp.Name = "Sub"
	jp.Size = UDim2.new(0.8, 0, 0, 52)
	jp.AnchorPoint = Vector2.new(0.5, 1)
	jp.Position = UDim2.new(0.5, 0, 1, -4)
	jp.BackgroundTransparency = 1
	jp.Font = Enum.Font.GothamBlack
	jp.TextScaled = true
	jp.TextColor3 = Color3.new(1, 1, 1)
	jp.Text = "ストーリー"
	jp.Parent = sg
	local st2 = Instance.new("UIStroke")
	st2.Thickness = 4
	st2.Color = rgb(20, 10, 40)
	st2.Parent = jp
	task.spawn(function()
		local i = 1
		while sign.Parent do
			task.wait(4)
			i = i % #STORY_ART + 1
			img.Image = Art.Story[STORY_ART[i]] or img.Image
		end
	end)
	return m
end

-- スライム・ラッシュの 扉（ぷよぷよの スライムが のった 緑と 紫の 門。看板は キービジュアル）
local function farmGate(f: Folder, base: Vector3)
	local m = Instance.new("Model")
	m.Name = "FarmGate"
	m.Parent = f
	local GREEN, PURPLE, DARK, GOLDC = rgb(80, 230, 100), rgb(175, 80, 255), rgb(35, 22, 55), rgb(255, 205, 60)
	for _, sx in { -1, 1 } do
		local col = sx < 0 and GREEN or PURPLE
		deco(part(m, "FarmPost", Vector3.new(1.6, 14, 1.6), CFrame.new(base + Vector3.new(sx * 5, 7, 0)), DARK, Enum.Material.Metal))
		deco(part(m, "FarmLight", Vector3.new(0.4, 13, 0.4), CFrame.new(base + Vector3.new(sx * 4.1, 7, 0.9)), col, Enum.Material.Neon))
		-- 柱の 上の スライム（目つき）
		local blob = deco(part(m, "FarmBlob", Vector3.new(3, 2.4, 3), CFrame.new(base + Vector3.new(sx * 5, 16.4, 0.2)), col, Enum.Material.SmoothPlastic, Enum.PartType.Ball))
		blob.Transparency = 0.1
		for ex = -1, 1, 2 do
			deco(part(m, "FarmEye", Vector3.new(0.4, 0.6, 0.3), CFrame.new(base + Vector3.new(sx * 5 + ex * 0.45, 16.6, 1.6)), rgb(20, 10, 30), Enum.Material.SmoothPlastic, Enum.PartType.Ball))
		end
		-- 足もとの 小さい スライム
		local small = deco(part(m, "FarmBlob", Vector3.new(2, 1.5, 2), CFrame.new(base + Vector3.new(sx * 6.6, 0.75, 1.5)), sx < 0 and PURPLE or GREEN, Enum.Material.SmoothPlastic, Enum.PartType.Ball))
		small.Transparency = 0.1
		for ex = -1, 1, 2 do
			deco(part(m, "FarmEye", Vector3.new(0.28, 0.4, 0.2), CFrame.new(base + Vector3.new(sx * 6.6 + ex * 0.3, 0.9, 2.45)), rgb(20, 10, 30), Enum.Material.SmoothPlastic, Enum.PartType.Ball))
		end
	end
	deco(part(m, "FarmTop", Vector3.new(12, 1.6, 1.8), CFrame.new(base + Vector3.new(0, 14.4, 0)), DARK, Enum.Material.Metal))
	-- 上から たれる スライム
	for i = -2, 2 do
		local d = deco(part(m, "FarmDrip", Vector3.new(1.4, 1.2 + (i % 2) * 1.1, 1.2), CFrame.new(base + Vector3.new(i * 2.2, 13.2 - (i % 2) * 0.5, 0.6)), i % 2 == 0 and GREEN or PURPLE, Enum.Material.SmoothPlastic, Enum.PartType.Ball))
		d.Transparency = 0.1
	end
	local portal = deco(part(m, "FarmPortal", Vector3.new(8.4, 12.6, 0.3), CFrame.new(base + Vector3.new(0, 6.6, -0.2)), rgb(120, 255, 140), Enum.Material.Neon))
	portal.Transparency = 0.4
	local l = Instance.new("PointLight")
	l.Color = rgb(140, 255, 140)
	l.Range = 20
	l.Brightness = 2
	l.Parent = portal
	-- コインの きらきら
	local sp = Instance.new("ParticleEmitter")
	sp.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sp.Color = ColorSequence.new(GOLDC)
	sp.LightEmission = 0.9
	sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
	sp.Lifetime = NumberRange.new(1.2, 1.8)
	sp.Speed = NumberRange.new(1, 2.5)
	sp.Rate = 10
	sp.EmissionDirection = Enum.NormalId.Back
	sp.Parent = portal
	-- 足もとの コインの 山
	for i = 1, 7 do
		local x = (i - 4) * 0.9
		local c = deco(part(m, "FarmCoin", Vector3.new(0.25, 1.2, 1.2), CFrame.new(base + Vector3.new(x, 0.15 + (i % 3) * 0.22, 2.2 + (i % 2) * 0.4)) * CFrame.Angles(0, 0, math.rad(90 + (i % 3) * 8)), GOLDC, Enum.Material.Neon, Enum.PartType.Cylinder))
		c.Transparency = 0
	end
	-- 看板：わく ＋ キービジュアル ＋ SLIME RUSH の 帯
	deco(part(m, "FarmFrame", Vector3.new(11.8, 6.9, 0.3), CFrame.new(base + Vector3.new(0, 19.7, -0.3)), GREEN, Enum.Material.Neon))
	local sign = deco(part(m, "FarmSign", Vector3.new(11.2, 6.3, 0.4), CFrame.new(base + Vector3.new(0, 19.7, 0)), DARK, Enum.Material.SmoothPlastic))
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back
	sg.CanvasSize = Vector2.new(640, 360)
	sg.LightInfluence = 0
	sg.Parent = sign
	local img = Instance.new("ImageLabel")
	img.Name = "Art"
	img.Size = UDim2.fromScale(1, 1)
	img.BackgroundTransparency = 1
	img.ScaleType = Enum.ScaleType.Crop
	img.Image = Art.Farm and Art.Farm.Banner or ""
	img.Parent = sg
	local band = Instance.new("Frame")
	band.Size = UDim2.new(1, 0, 0, 175)
	band.Position = UDim2.new(0, 0, 1, -175)
	band.BackgroundColor3 = Color3.new(0, 0, 0)
	band.BorderSizePixel = 0
	band.Parent = sg
	local g = Instance.new("UIGradient")
	g.Rotation = -90
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.7, 0.25), NumberSequenceKeypoint.new(1, 1) })
	g.Parent = band
	local t = Instance.new("TextLabel")
	t.Name = "Title"
	t.Size = UDim2.new(0.9, 0, 0, 112)
	t.AnchorPoint = Vector2.new(0.5, 1)
	t.Position = UDim2.new(0.5, 0, 1, -52)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.Bangers
	t.TextScaled = true
	t.TextColor3 = rgb(140, 255, 120)
	t.Text = "SLIME RUSH"
	t.Rotation = -2
	t.Parent = sg
	local st = Instance.new("UIStroke")
	st.Thickness = 5
	st.Color = rgb(20, 10, 40)
	st.Parent = t
	local jp = Instance.new("TextLabel")
	jp.Name = "Sub"
	jp.Size = UDim2.new(0.8, 0, 0, 52)
	jp.AnchorPoint = Vector2.new(0.5, 1)
	jp.Position = UDim2.new(0.5, 0, 1, -4)
	jp.BackgroundTransparency = 1
	jp.Font = Enum.Font.GothamBlack
	jp.TextScaled = true
	jp.TextColor3 = rgb(255, 225, 80)
	jp.Text = "コインかせぎ"
	jp.Parent = sg
	local st2 = Instance.new("UIStroke")
	st2.Thickness = 4
	st2.Color = rgb(20, 10, 40)
	st2.Parent = jp
	return m
end

-- 練習部屋の 扉（黒い 金属の 門に オレンジの 細い 光。柱に サンドバッグ）
local function practiceGate(f: Folder, base: Vector3)
	local m = Instance.new("Model")
	m.Name = "PracticeGate"
	m.Parent = f
	local ORANGE, STEEL, DARK = rgb(255, 150, 50), rgb(70, 80, 95), rgb(28, 26, 44)
	for _, sx in { -1, 1 } do
		deco(part(m, "PracticePost", Vector3.new(1.6, 14, 1.6), CFrame.new(base + Vector3.new(sx * 5, 7, 0)), DARK, Enum.Material.Metal))
		deco(part(m, "PracticeLight", Vector3.new(0.4, 13, 0.4), CFrame.new(base + Vector3.new(sx * 4.1, 7, 0.9)), ORANGE, Enum.Material.Neon))
		for _, y in { 1, 13 } do
			deco(part(m, "PracticeRing", Vector3.new(1.9, 0.5, 1.9), CFrame.new(base + Vector3.new(sx * 5, y, 0)), STEEL, Enum.Material.Metal))
		end
		-- 柱の 前に さがる サンドバッグ
		deco(cyl(m, "PracticeChain", 2.4, 0.16, CFrame.new(base + Vector3.new(sx * 5.6, 12.2, 1.7)), STEEL, Enum.Material.Metal))
		deco(cyl(m, "PracticeBag", 4.4, 1.7, CFrame.new(base + Vector3.new(sx * 5.6, 8.9, 1.7)), rgb(52, 44, 66), Enum.Material.SmoothPlastic))
		for _, y in { 7.4, 10.4 } do
			deco(cyl(m, "PracticeBand", 0.25, 1.78, CFrame.new(base + Vector3.new(sx * 5.6, y, 1.7)), ORANGE, Enum.Material.SmoothPlastic))
		end
	end
	deco(part(m, "PracticeTop", Vector3.new(12, 1.6, 1.8), CFrame.new(base + Vector3.new(0, 14.4, 0)), DARK, Enum.Material.Metal))
	deco(part(m, "PracticeTrim", Vector3.new(12.2, 0.35, 1.9), CFrame.new(base + Vector3.new(0, 13.6, 0)), ORANGE, Enum.Material.Neon))
	local portal = deco(part(m, "PracticePortal", Vector3.new(8.4, 12.6, 0.3), CFrame.new(base + Vector3.new(0, 6.6, -0.2)), ORANGE, Enum.Material.Neon))
	portal.Transparency = 0.35
	local l = Instance.new("PointLight")
	l.Color = ORANGE
	l.Range = 20
	l.Brightness = 2
	l.Parent = portal
	-- 看板
	deco(part(m, "PracticeFrame", Vector3.new(11.8, 6.9, 0.3), CFrame.new(base + Vector3.new(0, 18.7, -0.3)), ORANGE, Enum.Material.Neon))
	local sign = deco(part(m, "PracticeSign", Vector3.new(11.2, 6.3, 0.4), CFrame.new(base + Vector3.new(0, 18.7, 0)), DARK, Enum.Material.SmoothPlastic))
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back
	sg.CanvasSize = Vector2.new(640, 360)
	sg.LightInfluence = 0
	sg.Parent = sign
	for i, d in { 330, 230, 130 } do
		local r = Instance.new("Frame")
		r.Name = "Ring"
		r.Size = UDim2.fromOffset(d, d)
		r.AnchorPoint = Vector2.new(0.5, 0.5)
		r.Position = UDim2.new(0.5, 0, 0, 112)
		r.BackgroundColor3 = i == 2 and DARK or ORANGE
		r.BackgroundTransparency = i == 2 and 0 or 0.7
		r.BorderSizePixel = 0
		r.Parent = sg
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = r
	end
	local img = Instance.new("ImageLabel")
	img.Name = "Art"
	img.Size = UDim2.fromOffset(200, 200)
	img.AnchorPoint = Vector2.new(0.5, 0)
	img.Position = UDim2.new(0.5, 0, 0, 8)
	img.BackgroundTransparency = 1
	img.ScaleType = Enum.ScaleType.Fit
	img.Image = Art.UI.ic.dummy
	img.Parent = sg
	for _, v in { { "Title", "PRACTICE", Enum.Font.Bangers, 100, 58, ORANGE }, { "Sub", "練習部屋", Enum.Font.GothamBlack, 54, 4, Color3.new(1, 1, 1) } } :: { { any } } do
		local t = Instance.new("TextLabel")
		t.Name = v[1]
		t.Text = v[2]
		t.Font = v[3]
		t.Size = UDim2.new(0.9, 0, 0, v[4])
		t.AnchorPoint = Vector2.new(0.5, 1)
		t.Position = UDim2.new(0.5, 0, 1, -v[5])
		t.BackgroundTransparency = 1
		t.TextScaled = true
		t.TextColor3 = v[6]
		t.Parent = sg
		local s = Instance.new("UIStroke")
		s.Thickness = 5
		s.Color = rgb(20, 10, 40)
		s.Parent = t
	end
	return m
end

local function tank(f: Folder, at: Vector3, h: number)
	deco(cyl(f, "TankBase", 2, 7, CFrame.new(at + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(-90)), rgb(70, 80, 95), Enum.Material.Metal))
	local g = deco(part(f, "Tank", Vector3.new(h, 5.5, 5.5), CFrame.new(at + Vector3.new(0, 2 + h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(110, 255, 90), Enum.Material.Neon, Enum.PartType.Cylinder))
	g.Transparency = 0.35
	deco(cyl(f, "TankTop", 1.5, 7, CFrame.new(at + Vector3.new(0, 2.7 + h, 0)) * CFrame.Angles(0, 0, math.rad(-90)), rgb(70, 80, 95), Enum.Material.Metal))
	local l = Instance.new("PointLight")
	l.Color = rgb(110, 255, 90)
	l.Range = 18
	l.Parent = g
end

function StageService:_theme(f: Folder, center: Vector3, st: any)
	local th = st.Theme
	if ThemeStages.build(f, center, st, (Art.Bg :: any)[th]) then
		return
	end
	if th == "practice" then
		-- 訓練室：明るい パネルの かべ、ものさしの 線、まとの マーク
		backdrop(f, center, Art.Bg.lab, 420)
		local W = st.Main.W
		for i = -4, 4 do
			local p = deco(part(f, "Panel", Vector3.new(13.4, 24, 1), CFrame.new(center + Vector3.new(i * 14, 13, -16)), i % 2 == 0 and rgb(58, 74, 104) or rgb(48, 62, 90), Enum.Material.SmoothPlastic))
			p.CastShadow = false
			deco(part(f, "PanelLight", Vector3.new(11, 0.5, 0.3), CFrame.new(center + Vector3.new(i * 14, 23.4, -15.3)), rgb(120, 230, 255), Enum.Material.Neon))
			deco(part(f, "PanelFoot", Vector3.new(13.4, 1.2, 0.4), CFrame.new(center + Vector3.new(i * 14, 1.6, -15.3)), rgb(255, 190, 40), Enum.Material.SmoothPlastic))
		end
		-- 床の ものさし（10 ごと。まん中は きいろ）
		for x = -W / 2 + 5, W / 2 - 5, 10 do
			local mid = math.abs(x) < 1
			deco(part(f, "Ruler", Vector3.new(mid and 0.7 or 0.35, 0.12, 5), CFrame.new(center + Vector3.new(x, 0.05, 1)), mid and rgb(255, 210, 60) or rgb(120, 230, 255), Enum.Material.Neon))
		end
		for _, x in { -42, 0, 42 } do
			for k, r in { 9, 6, 3 } do
				deco(cyl(f, "Target", 0.3 + k * 0.1, r, CFrame.new(center + Vector3.new(x, 13, -15.4)) * CFrame.Angles(0, math.rad(90), 0), k == 2 and rgb(235, 240, 250) or rgb(225, 60, 80), Enum.Material.SmoothPlastic))
			end
		end
		return
	end
	if th == "lab" or th == "lobby" then
		backdrop(f, center, Art.Bg.lab, th == "lobby" and 420 or nil)
		for _, sx in { -1, 1 } do
			tank(f, center + Vector3.new(sx * (th == "lobby" and 108 or 44), -8, -18), 16)
			if th == "lobby" then
				if sx > 0 or not st.PracticeGate then -- 扉の うしろに かさなる ほうは おかない
					tank(f, center + Vector3.new(sx * 56, -8, -22), 12)
				end
			end
			deco(part(f, "Rail", Vector3.new(30, 0.6, 0.6), CFrame.new(center + Vector3.new(sx * 18, 3, -8.6)), rgb(90, 100, 115), Enum.Material.Metal))
		end
		if th == "lobby" then
			-- へやの ゲート（Z を すこし おくに。前を とおれる）
			for i, gx in st.Gates or {} do
				local base = center + Vector3.new(gx, 0, -6)
				for _, sx in { -1, 1 } do
					deco(part(f, "GatePost", Vector3.new(1.6, 14, 1.6), CFrame.new(base + Vector3.new(sx * 5, 7, 0)), rgb(70, 80, 95), Enum.Material.Metal))
					deco(part(f, "GateLight", Vector3.new(0.4, 13, 0.4), CFrame.new(base + Vector3.new(sx * 4.1, 7, 0.9)), rgb(110, 255, 90), Enum.Material.Neon))
				end
				deco(part(f, "GateTop", Vector3.new(12, 1.6, 1.8), CFrame.new(base + Vector3.new(0, 14.4, 0)), rgb(70, 80, 95), Enum.Material.Metal))
				local portal = deco(part(f, "GatePortal", Vector3.new(8.4, 12.6, 0.3), CFrame.new(base + Vector3.new(0, 6.6, -0.2)), rgb(120, 120, 140), Enum.Material.Neon))
				portal.Transparency = 0.45
				portal:SetAttribute("GateId", i)
				local sign = deco(part(f, "GateSign", Vector3.new(11, 4.2, 0.3), CFrame.new(base + Vector3.new(0, 17.6, 0)), rgb(30, 15, 50), Enum.Material.SmoothPlastic))
				sign:SetAttribute("GateId", i)
				local sg = Instance.new("SurfaceGui")
				sg.Face = Enum.NormalId.Back
				sg.CanvasSize = Vector2.new(330, 126)
				sg.LightInfluence = 0
				sg.Parent = sign
				local t = Instance.new("TextLabel")
				t.Size = UDim2.fromScale(1, 1)
				t.BackgroundTransparency = 1
				t.Font = Enum.Font.GothamBlack
				t.TextScaled = true
				t.TextColor3 = rgb(255, 230, 90)
				t.TextStrokeTransparency = 0
				t.Text = ("ROOM %d\n空き"):format(i)
				t.Parent = sg
			end
			labPod(f, center)
			if st.StoryGate then
				storyGate(f, center + Vector3.new(st.StoryGate, 0, -6))
			end
			if st.PracticeGate then
				practiceGate(f, center + Vector3.new(st.PracticeGate, 0, -6))
			end
			if st.RaidGate then
				raidGate(f, center + Vector3.new(st.RaidGate, 0, -7))
			end
			if st.FarmGate then
				farmGate(f, center + Vector3.new(st.FarmGate, 0, -6))
			end
			local sign = deco(part(f, "Sign", Vector3.new(44, 15, 0.6), CFrame.new(center + Vector3.new(0, 38, -24)), rgb(20, 10, 30)))
			sign.Transparency = 1
			local sg = Instance.new("SurfaceGui")
			sg.Face = Enum.NormalId.Back
			sg.CanvasSize = Vector2.new(1024, 389)
			sg.LightInfluence = 0
			sg.Parent = sign
			local img = Instance.new("ImageLabel")
			img.Size = UDim2.fromScale(1, 1)
			img.BackgroundTransparency = 1
			img.Image = Art.Banner
			img.Parent = sg
			local t = Instance.new("TextLabel")
			t.Size = UDim2.fromScale(0.62, 0.42)
			t.AnchorPoint = Vector2.new(0.5, 0.5)
			t.Position = UDim2.fromScale(0.5, 0.48)
			t.BackgroundTransparency = 1
			t.Font = Enum.Font.Bangers
			t.TextScaled = true
			t.Text = GameConfig.TitleEn
			t.TextColor3 = rgb(120, 40, 200)
			t.Parent = sg
		end
	elseif th == "roof" then
		backdrop(f, center, Art.Bg.roof)
		for _, sx in { -1, 1 } do
			-- エアコンの 室外機と パイプ
			deco(part(f, "AC", Vector3.new(6, 4, 4), CFrame.new(center + Vector3.new(sx * 30, 2, -7)), rgb(150, 155, 165), Enum.Material.Metal))
			deco(cyl(f, "Pipe", 20, 1.2, CFrame.new(center + Vector3.new(sx * 14, 0.8, -8)), rgb(110, 115, 125), Enum.Material.Metal))
			local neon = deco(part(f, "Neon", Vector3.new(10, 0.5, 0.5), CFrame.new(center + Vector3.new(sx * 28, 16, -30)), sx < 0 and rgb(255, 70, 200) or rgb(80, 200, 255), Enum.Material.Neon))
			neon.Name = "Neon"
		end
	else
		backdrop(f, center, Art.Bg.mine)
		local cols = { rgb(110, 255, 90), rgb(190, 90, 255) }
		for i, x in { -34, -27, 27, 35 } do
			crystal(f, CFrame.new(center + Vector3.new(x, -1, -6 - (i % 2) * 3)) * CFrame.Angles(0, 0, math.rad(x < 0 and 14 or -14)), 6 + (i % 2) * 3, cols[i % 2 + 1])
		end
		for i, x in { -20, 0, 20 } do
			crystal(f, CFrame.new(center + Vector3.new(x, -14 - i * 2, -10)) * CFrame.Angles(0, 0, math.rad(180)), 7, cols[(i + 1) % 2 + 1])
		end
	end
end

function StageService:build(center: Vector3, st: any, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = self.folder
	self:_platforms(f, center, st, THEMES[st.Theme] or ThemeStages.LOOK[st.Theme] or THEMES.lab)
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
