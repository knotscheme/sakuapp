--!strict
-- ワールド生成と、キャラクターの移動（ロビー ⇄ アリーナ）、魔法アイテムの持たせ方。
-- ステージの見た目はすべてパーツでプロシージャル生成（StageConfig の色を使う）。
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local InsertService = game:GetService("InsertService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local StageConfig = require(Shared:WaitForChild("Config"):WaitForChild("StageConfig"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local WeaponConfig = require(Shared:WaitForChild("Config"):WaitForChild("WeaponConfig"))
local Bling = require(Shared:WaitForChild("Bling"))
local Wands = require(Shared:WaitForChild("Wands"))
local Img = require(Shared:WaitForChild("Img"))

local PROPS_ASSET = 70630364355476 -- tools/make_wands.py props（とんがり屋根・ハート・星・雲など）
local MESH: { [string]: MeshPart } = {}

local ARENA_SIZE = 150
local WALL_H = 26
local ARENA_GAP = 600

local ArenaService = {}
ArenaService.__index = ArenaService

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?, mat: Enum.Material?): Part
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

local function cyl(parent, name, h, d, cf, color)
	-- 縦向きの円柱（Roblox の円柱は X 軸向きなので回す）
	return part(parent, name, Vector3.new(h, d, d), cf * CFrame.Angles(0, 0, math.rad(90)), color, Enum.PartType.Cylinder)
end

local function ball(parent, name, d, pos, color)
	return part(parent, name, Vector3.new(d, d, d), CFrame.new(pos), color, Enum.PartType.Ball)
end

-- 読み込んだ小物メッシュを置く（無ければ nil）
local function mesh(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): MeshPart?
	local tpl = MESH[name]
	if not tpl then
		return nil
	end
	local m = tpl:Clone()
	m.Name = name
	m.Anchored = true
	m.Size = size
	m.CFrame = cf
	m.Color = color
	m.Material = mat or Enum.Material.SmoothPlastic
	m.Parent = parent
	return m
end

local function loadPropMeshes()
	local ok, res = pcall(function()
		return InsertService:LoadAsset(PROPS_ASSET)
	end)
	if not ok or not res then
		warn("[Arena] props load failed: " .. tostring(res))
		return
	end
	for _, mp in res:GetDescendants() do
		if mp:IsA("MeshPart") then
			mp.Parent = nil
			mp.CanCollide = true
			mp.CastShadow = true
			MESH[mp.Name] = mp
		end
	end
	res:Destroy()
end

-- ぷっくりハート（メッシュ。無ければ 球2つ＋回した四角）
local function heart(parent, size: number, cf: CFrame, color: Color3)
	if MESH.heart then
		return mesh(parent, "heart", Vector3.new(size, size * 0.9, size * 0.35), cf, color)
	end
	local m = Instance.new("Model")
	m.Name = "Heart"
	m.Parent = parent
	local r = size * 0.55
	part(m, "L", Vector3.new(r, r, r * 0.9), cf * CFrame.new(-r * 0.36, r * 0.18, 0), color, Enum.PartType.Ball)
	part(m, "R", Vector3.new(r, r, r * 0.9), cf * CFrame.new(r * 0.36, r * 0.18, 0), color, Enum.PartType.Ball)
	part(m, "B", Vector3.new(r * 0.72, r * 0.72, r * 0.75), cf * CFrame.new(0, -r * 0.22, 0) * CFrame.Angles(0, 0, math.rad(45)), color)
	return m
end

-- 星（メッシュ。無ければ 5本の腕）
local function star(parent, size: number, cf: CFrame, color: Color3)
	if MESH.star then
		return mesh(parent, "star", Vector3.new(size, size * 0.95, size * 0.32), cf, color)
	end
	local m = Instance.new("Model")
	m.Name = "Star"
	m.Parent = parent
	for i = 0, 4 do
		local a = math.rad(i * 72)
		part(m, "Arm", Vector3.new(size * 0.28, size * 0.55, size * 0.22), cf * CFrame.Angles(0, 0, a) * CFrame.new(0, size * 0.24, 0), color)
	end
	part(m, "Core", Vector3.new(size * 0.4, size * 0.4, size * 0.26), cf, color, Enum.PartType.Ball)
	return m
end

function ArenaService.new()
	local self = setmetatable({}, ArenaService)
	self.arenas = {} :: { [number]: any }
	self.hidden = {} :: { [any]: { [Instance]: number } }
	self.pads = {} :: { [number]: any }
	self.lobbySpawns = {} :: { CFrame }
	self.padPos = {} :: { [number]: Vector3 }
	self.onPad = nil :: ((Player, number) -> ())?
	self.lobbyWeapon = nil :: ((Player) -> string?)?
	self.onPickup = nil :: ((Player, number, number) -> ())?
	self.pickups = {} :: { [number]: { [number]: Instance } }
	self.speedToken = {} :: { [Player]: number }
	self.titles = {} :: { [Player]: any }
	self.inArena = {} :: { [Player]: boolean }
	self.starsOf = nil :: ((Player, string) -> number)?
	self.onBubble = nil :: ((Player?, Vector3) -> ())?
	return self
end

---------------------------------------------------------------- 魔法アイテム
function ArenaService:loadWands()
	local folder = Instance.new("Folder")
	folder.Name = Wands.FOLDER
	for _, w in WeaponConfig.List do
		local model: Model? = nil
		local id = Wands.AssetId[w.WeaponId]
		if id then
			local ok, res = pcall(function()
				return InsertService:LoadAsset(id)
			end)
			if ok and res then
				local src = res:FindFirstChildWhichIsA("Model")
				if src then
					local mdl = Instance.new("Model")
					for _, mp in src:GetDescendants() do
						if mp:IsA("MeshPart") then
							mp.Parent = mdl
						end
					end
					model = mdl
				end
				res:Destroy()
			else
				warn("[Arena] wand load failed " .. w.WeaponId .. ": " .. tostring(res))
			end
		end
		if not model then
			-- 予備：シンプルなステッキ
			local mdl = Instance.new("Model")
			local h = part(mdl, "white", Vector3.new(0.26, 2.2, 0.26), CFrame.new(0, 1.1, 0), Color3.new(1, 1, 1))
			h.Shape = Enum.PartType.Block
			part(mdl, "pink", Vector3.new(1, 1, 1), CFrame.new(0, 2.7, 0), w.Colors[1], Enum.PartType.Ball)
			model = mdl
		end
		assert(model)
		model.Name = w.WeaponId
		local root: BasePart? = nil
		for _, p in model:GetChildren() do
			if p:IsA("BasePart") then
				local col = Wands.Palette[p.Name]
				if col then
					p.Color = col
				end
				p.Material = Enum.Material.SmoothPlastic
				p.Anchored = false
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
				p.Massless = true
				p.CastShadow = false
				if p.Name == "bubble" then
					p.Transparency = 0.3
					p.Material = Enum.Material.Glass
				elseif p.Name == "aqua" and w.WeaponId == "rainbow_prism" then
					p.Material = Enum.Material.Glass
					p.Transparency = 0.15
				elseif p.Name == "gold" then
					p.Reflectance = 0.08
				end
				if not root or p.Size.Y > (root :: BasePart).Size.Y then
					root = p
				end
			end
		end
		assert(root)
		model.PrimaryPart = root
		for _, p in model:GetChildren() do
			if p:IsA("BasePart") and p ~= root then
				local wc = Instance.new("WeldConstraint")
				wc.Part0 = root
				wc.Part1 = p
				wc.Parent = p
			end
		end
		-- 持つ位置（持ち手の下から 0.6）を基準点に
		model.WorldPivot = CFrame.new(0, 0.6, 0)
		model.Parent = folder
	end
	folder.Parent = ReplicatedStorage
	self.wandFolder = folder
end

function ArenaService:equip(plr: Player, weaponId: string)
	self:unequip(plr)
	local char = plr.Character
	if not char or not self.wandFolder then
		return
	end
	local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	local tpl = self.wandFolder:FindFirstChild(weaponId)
	if not hand or not tpl then
		return
	end
	local m = (tpl :: Model):Clone()
	m.Name = "HeldWand"
	m:ScaleTo(0.55)
	local gripCf = (hand :: BasePart).CFrame * CFrame.new(0, -(hand :: BasePart).Size.Y * 0.4, -0.15) * CFrame.Angles(math.rad(-90), 0, 0)
	m:PivotTo(gripCf)
	local w = Instance.new("WeldConstraint")
	w.Part0 = hand :: BasePart
	w.Part1 = m.PrimaryPart
	w.Parent = m
	m.Parent = char
	-- レアほど はなやかに キラキラ（ロビーでも バトルでも 目立つ）
	local wd = WeaponConfig.get(weaponId)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	Bling.apply(m, wd and wd.Rarity or "Common", wd and wd.Colors or nil, root, false, self.starsOf and self.starsOf(plr, weaponId) or 0)
end

-- 頭の上の 称号タグ（ロビーだけ。バトル中は かくれんぼの じゃまに ならないよう 出さない）
function ArenaService:setTitle(plr: Player, level: number, title: string, color: Color3, rainbow: boolean?)
	local kira = self.titles[plr] and self.titles[plr].kira
	self.titles[plr] = { level = level, title = title, color = color, rainbow = rainbow, kira = kira }
	self:applyTitle(plr, true)
end

function ArenaService:applyTitle(plr: Player, show: boolean)
	local char = plr.Character
	local head = char and char:FindFirstChild("Head")
	if not head then
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local old = head:FindFirstChild("TitleTag")
	if old then
		old:Destroy()
	end
	local t = self.titles[plr]
	if not show or not t then
		if hum then
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
		end
		self:_kiraAura(plr, nil)
		return
	end
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "TitleTag"
	bb.Size = UDim2.fromScale(7, 1.7)
	bb.StudsOffset = Vector3.new(0, 2.7, 0)
	bb.MaxDistance = 80
	bb.LightInfluence = 0
	local l1 = Instance.new("TextLabel")
	l1.Name = "Title"
	l1.BackgroundTransparency = 1
	l1.Size = UDim2.fromScale(1, 0.42)
	l1.Font = Enum.Font.FredokaOne
	l1.TextScaled = true
	l1.Text = ("Lv.%d %s"):format(t.level, t.title)
	l1.TextColor3 = t.color
	l1.TextStrokeColor3 = Color3.new(1, 1, 1)
	l1.TextStrokeTransparency = 0
	l1.Parent = bb
	if t.rainbow then
		l1:AddTag("PP_RainbowText")
	end
	if t.kira then
		l1.Text = "✨" .. l1.Text .. "✨"
	end
	local l2 = Instance.new("TextLabel")
	l2.Name = "Name"
	l2.BackgroundTransparency = 1
	l2.Position = UDim2.fromScale(0, 0.44)
	l2.Size = UDim2.fromScale(1, 0.56)
	l2.Font = Enum.Font.FredokaOne
	l2.TextScaled = true
	l2.Text = plr.DisplayName
	l2.TextColor3 = Color3.fromRGB(110, 70, 120)
	l2.TextStrokeColor3 = Color3.new(1, 1, 1)
	l2.TextStrokeTransparency = 0
	l2.Parent = bb
	if t.kira then
		l2:AddTag("PP_RainbowText")
	end
	bb.Parent = head
	-- キラキラパス：まわりに キラキラの オーラ
	self:_kiraAura(plr, t.kira)
end

function ArenaService:setKira(plr: Player, colorIdx: number?)
	local t = self.titles[plr]
	if t then
		t.kira = colorIdx
		self:applyTitle(plr, not self.inArena[plr])
	end
end

function ArenaService:_kiraAura(plr: Player, colorIdx: number?)
	local char = plr.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local old = root:FindFirstChild("PP_Kira")
	if old then
		old:Destroy()
	end
	local def = colorIdx and GameConfig.KiraColors[colorIdx]
	if not def then
		return
	end
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "PP_Kira"
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Rate = 14
	pe.Lifetime = NumberRange.new(0.8, 1.4)
	pe.Speed = NumberRange.new(0.5, 1.5)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 0) })
	pe.LightEmission = 1
	pe.Acceleration = Vector3.new(0, 1.5, 0)
	if def.Rainbow then
		pe.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 180)),
			ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 225, 100)),
			ColorSequenceKeypoint.new(0.66, Color3.fromRGB(120, 230, 190)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(160, 150, 255)),
		})
	else
		pe.Color = ColorSequence.new(def.Color, Color3.new(1, 1, 1))
	end
	pe.Parent = root
end

-- ロビーで持ちかえたとき：頭の上に名前をちょっとだけ出す
function ArenaService:showOff(plr: Player, weaponId: string)
	local char = plr.Character
	local head = char and char:FindFirstChild("Head")
	local w = WeaponConfig.get(weaponId)
	if not head or not w then
		return
	end
	local old = head:FindFirstChild("ShowOff")
	if old then
		old:Destroy()
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "ShowOff"
	local big = w.Rarity == "Legendary" or w.Rarity == "Epic"
	bb.Size = UDim2.fromOffset(big and 320 or 260, big and 96 or 80)
	bb.StudsOffset = Vector3.new(0, 3.4, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 80
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = "✨ " .. w.Name .. " ✨"
	t.TextColor3 = WeaponConfig.RarityColor[w.Rarity] or Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0
	t.TextStrokeColor3 = Color3.fromRGB(70, 30, 90)
	t.Size = UDim2.fromScale(1, 0.62)
	t.Parent = bb
	-- レア度（★と名前）
	local stars = ({ Common = "★", Rare = "★★", Epic = "★★★", Legendary = "★★★★" })[w.Rarity] or "★"
	local r = Instance.new("TextLabel")
	r.Size = UDim2.fromScale(1, 0.38)
	r.Position = UDim2.fromScale(0, 0.62)
	r.BackgroundTransparency = 1
	r.Font = Enum.Font.FredokaOne
	r.TextScaled = true
	r.Text = stars .. " " .. (WeaponConfig.RarityName[w.Rarity] or "")
	r.TextColor3 = Color3.fromRGB(255, 220, 90)
	r.TextStrokeTransparency = 0
	r.TextStrokeColor3 = Color3.fromRGB(70, 30, 90)
	r.Parent = bb
	bb.Parent = head
	-- スーパーレア以上は そうびした瞬間に キラキラが はじける
	local wand = char and char:FindFirstChild("HeldWand") :: Model?
	if big and wand and wand.PrimaryPart then
		for _, pe in wand.PrimaryPart:GetDescendants() do
			if pe:IsA("ParticleEmitter") then
				pe:Emit(w.Rarity == "Legendary" and 40 or 20)
			end
		end
	end
	task.delay(big and 4 or 3, function()
		if bb.Parent then
			bb:Destroy()
		end
	end)
end

function ArenaService:unequip(plr: Player)
	local char = plr.Character
	local old = char and char:FindFirstChild("HeldWand")
	if old then
		old:Destroy()
	end
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		Bling.clearAura(root)
	end
end

---------------------------------------------------------------- ロビー
function ArenaService:buildLobby()
	local lobby = Instance.new("Folder")
	lobby.Name = "Lobby"
	lobby.Parent = workspace
	local R = 80
	-- 丸い広場（タイル模様）
	cyl(lobby, "Floor", 2, R * 2, CFrame.new(0, -1, 0), rgb(255, 228, 240))
	cyl(lobby, "Ring1", 2.1, R * 1.5, CFrame.new(0, -0.98, 0), rgb(255, 205, 226))
	cyl(lobby, "Ring2", 2.2, R * 0.9, CFrame.new(0, -0.96, 0), rgb(240, 222, 255))
	-- まわりの柵とポール
	for i = 0, 47 do
		local a = math.rad(i * 7.5)
		local pos = Vector3.new(math.cos(a) * (R - 1.5), 2, math.sin(a) * (R - 1.5))
		part(lobby, "Fence", Vector3.new(1.2, 4, 10.6), CFrame.lookAt(pos, Vector3.new(0, 2, 0)) * CFrame.Angles(0, math.rad(90), 0), rgb(255, 255, 255))
		if i % 4 == 0 then
			cyl(lobby, "Post", 7, 2, CFrame.new(pos + Vector3.new(0, 1.5, 0)), rgb(255, 170, 205))
			ball(lobby, "PostTop", 2.6, pos + Vector3.new(0, 5.3, 0), rgb(255, 222, 90))
		end
	end
	-- 透明の高い壁（落下防止）
	for i = 0, 23 do
		local a = math.rad(i * 15)
		local pos = Vector3.new(math.cos(a) * R, 30, math.sin(a) * R)
		local w = part(lobby, "Invis", Vector3.new(2, 60, 22), CFrame.lookAt(pos, Vector3.new(0, 30, 0)) * CFrame.Angles(0, math.rad(90), 0), Color3.new(1, 1, 1))
		w.Transparency = 1
	end
	-- 中央の噴水（ハートの水）
	cyl(lobby, "Fountain", 3, 26, CFrame.new(0, 1.5, 0), rgb(255, 255, 255))
	local water = cyl(lobby, "Water", 3.2, 22, CFrame.new(0, 1.6, 0), rgb(150, 220, 255))
	water.Material = Enum.Material.Glass
	water.Transparency = 0.2
	cyl(lobby, "Pillar", 8, 4, CFrame.new(0, 6, 0), rgb(255, 190, 215))
	heart(lobby, 9, CFrame.new(0, 14, 0), rgb(255, 110, 160))
	local spark = Instance.new("ParticleEmitter")
	spark.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	spark.Rate = 6
	spark.Lifetime = NumberRange.new(1.5, 2.5)
	spark.Speed = NumberRange.new(2, 4)
	spark.SpreadAngle = Vector2.new(60, 60)
	spark.Color = ColorSequence.new(rgb(255, 240, 150), rgb(255, 180, 220))
	spark.Size = NumberSequence.new(0.8, 0)
	spark.Parent = (lobby :: any).Pillar
	-- 星のオブジェ
	for i = 0, 5 do
		local a = math.rad(i * 60 + 30)
		local pos = Vector3.new(math.cos(a) * 52, 0, math.sin(a) * 52)
		cyl(lobby, "Base", 2, 6, CFrame.new(pos + Vector3.new(0, 1, 0)), rgb(255, 255, 255))
		cyl(lobby, "Stick", 8, 1, CFrame.new(pos + Vector3.new(0, 6, 0)), rgb(200, 170, 255))
		star(lobby, 6, CFrame.lookAt(pos + Vector3.new(0, 12, 0), Vector3.new(0, 12, 0)), rgb(255, 225, 80))
	end
	-- スポーン地点
	for i = 0, 7 do
		local a = math.rad(i * 45)
		local pos = Vector3.new(math.cos(a) * 28, 3, math.sin(a) * 28)
		table.insert(self.lobbySpawns, CFrame.lookAt(pos, Vector3.new(0, 3, 0)))
	end
	local sp = Instance.new("SpawnLocation")
	sp.Anchored = true
	sp.Size = Vector3.new(10, 1, 10)
	sp.CFrame = CFrame.new(0, 0.1, 30)
	sp.Transparency = 1
	sp.CanCollide = false
	sp.Duration = 0
	sp.Parent = lobby
	-- 部屋の看板（4つ）
	for i = 1, GameConfig.RoomCount do
		local a = math.rad(-90 + (i - 2.5) * 34)
		local pos = Vector3.new(math.cos(a) * 66, 0, math.sin(a) * 66)
		local cf = CFrame.lookAt(pos, Vector3.new(0, 0, 0))
		local padBase = part(lobby, "PadBase", Vector3.new(18, 1, 6), cf * CFrame.new(0, 0.5, 0), rgb(255, 255, 255))
		self.padPos[i] = (cf * CFrame.new(0, 3, -4)).Position
		-- かんばんの前で押すボタン
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "募集する"
		prompt.ObjectText = "おへや" .. i
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 14
		prompt.RequiresLineOfSight = false
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.Parent = padBase
		local id = i
		prompt.Triggered:Connect(function(plr)
			if self.onPad then
				self.onPad(plr, id)
			end
		end)
		local board = part(lobby, "Board", Vector3.new(16, 10, 0.6), cf * CFrame.new(0, 9, 0), rgb(255, 255, 255))
		part(lobby, "Frame", Vector3.new(17.4, 11.4, 0.4), cf * CFrame.new(0, 9, 0.3), rgb(255, 140, 185))
		cyl(lobby, "LegL", 4, 0.8, cf * CFrame.new(-7, 2.5, 0), rgb(255, 140, 185))
		cyl(lobby, "LegR", 4, 0.8, cf * CFrame.new(7, 2.5, 0), rgb(255, 140, 185))
		heart(lobby, 3, cf * CFrame.new(0, 15.6, 0), rgb(255, 110, 160))
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Front
		sg.CanvasSize = Vector2.new(480, 300)
		sg.LightInfluence = 0
		sg.Parent = board
		local img = Instance.new("ImageLabel")
		img.Size = UDim2.fromScale(1, 1)
		img.BackgroundTransparency = 1
		img.ScaleType = Enum.ScaleType.Crop
		img.Parent = sg
		local lab = Instance.new("TextLabel")
		lab.Size = UDim2.new(1, 0, 0, 70)
		lab.Position = UDim2.new(0, 0, 1, -70)
		lab.BackgroundColor3 = Color3.new(1, 1, 1)
		lab.BackgroundTransparency = 0.15
		lab.Font = Enum.Font.FredokaOne
		lab.TextScaled = true
		lab.TextColor3 = rgb(200, 60, 120)
		lab.Parent = sg
		self.pads[i] = { img = img, lab = lab, prompt = prompt }
	end
	self.lobby = lobby
	self:_buildLobbyFun(lobby)
end

function ArenaService:updatePads(rooms: { any })
	local stateName = { Recruiting = "募集中", Countdown = "まもなく！", InMatch = "バトル中", Results = "けっか" }
	for _, r in rooms do
		local pad = self.pads[r.Id]
		if pad then
			if r.State == "Empty" then
				pad.img.Image = Img.Room.Gate
				pad.img.ScaleType = Enum.ScaleType.Fit
				pad.lab.Text = "あいてるよ！ ここで募集できるよ"
				pad.prompt.ActionText = "募集する"
			else
				pad.img.Image = Img.Stage[r.StageId] or ""
				pad.img.ScaleType = Enum.ScaleType.Crop
				pad.lab.Text = ("%s  %d/%d  %s"):format(r.StageName, r.Count, r.Max, stateName[r.State] or "")
				if r.Count >= r.Max then
					pad.prompt.ActionText = "いっぱい"
				elseif r.State == "InMatch" then
					pad.prompt.ActionText = "とちゅう参加"
				else
					pad.prompt.ActionText = "はいる"
				end
			end
			pad.prompt.ObjectText = r.HostName and (r.HostName .. " のおへや") or ("おへや" .. r.Id)
		end
	end
end

---------------------------------------------------------------- アリーナ
-- 遮蔽物の配置（左右・前後対称にして公平に）
local COVER = {
	{ "big", Vector3.new(0, 0, 0) },
	{ "mid", Vector3.new(32, 0, 32) },
	{ "mid", Vector3.new(-32, 0, 32) },
	{ "mid", Vector3.new(32, 0, -32) },
	{ "mid", Vector3.new(-32, 0, -32) },
	{ "small", Vector3.new(0, 0, 46) },
	{ "small", Vector3.new(0, 0, -46) },
	{ "small", Vector3.new(46, 0, 0) },
	{ "small", Vector3.new(-46, 0, 0) },
	{ "low", Vector3.new(18, 0, -10) },
	{ "low", Vector3.new(-18, 0, 10) },
	{ "low", Vector3.new(10, 0, 18) },
	{ "low", Vector3.new(-10, 0, -18) },
	{ "deco", Vector3.new(58, 0, 58) },
	{ "deco", Vector3.new(-58, 0, 58) },
	{ "deco", Vector3.new(58, 0, -58) },
	{ "deco", Vector3.new(-58, 0, -58) },
}

local Props = {}

local WHITE = rgb(255, 250, 252)
local GOLD = rgb(255, 210, 80)

-- とんがり屋根の塔（旗つき）
local function tower(f, cf: CFrame, h: number, d: number, wall: Color3, roof: Color3, flag: Color3)
	cyl(f, "Tower", h, d, cf * CFrame.new(0, h / 2, 0), wall)
	cyl(f, "Band", 1.2, d + 0.6, cf * CFrame.new(0, h - 0.6, 0), roof)
	for i = 0, 7 do
		local a = math.rad(i * 45)
		part(f, "Crenel", Vector3.new(d * 0.18, d * 0.18, d * 0.18), cf * CFrame.new(math.cos(a) * d * 0.45, h + d * 0.09, math.sin(a) * d * 0.45), wall)
	end
	local roofH = d * 1.3
	if not mesh(f, "cone", Vector3.new(d * 1.15, roofH, d * 1.15), cf * CFrame.new(0, h + roofH / 2 + 0.2, 0), roof) then
		ball(f, "Roof", d * 1.1, (cf * CFrame.new(0, h + d * 0.4, 0)).Position, roof)
	end
	local top = cf * CFrame.new(0, h + roofH + 0.2, 0)
	cyl(f, "FlagPole", 4, 0.3, top * CFrame.new(0, 2, 0), GOLD)
	mesh(f, "flag", Vector3.new(3, 1.7, 0.3), top * CFrame.new(1.45, 3.5, 0), flag)
	-- 窓（ハート）
	heart(f, d * 0.22, cf * CFrame.new(0, h * 0.62, -d / 2 - 0.05), roof)
end

local function castleWall(f, cf: CFrame, len: number, h: number, wall: Color3, trim: Color3)
	part(f, "Wall", Vector3.new(len, h, 4), cf * CFrame.new(0, h / 2, 0), wall)
	part(f, "Trim", Vector3.new(len + 0.4, 0.8, 4.4), cf * CFrame.new(0, h - 0.4, 0), trim)
	local n = math.floor(len / 4)
	for i = 0, n - 1 do
		if i % 2 == 0 then
			part(f, "Crenel", Vector3.new(2.6, 2.2, 4), cf * CFrame.new(-len / 2 + 2 + i * 4, h + 1.1, 0), wall)
		end
	end
end

local function cloud(f, size: number, cf: CFrame, color: Color3?)
	if not mesh(f, "cloud", Vector3.new(size * 1.3, size * 0.62, size * 0.62), cf, color or WHITE) then
		ball(f, "Cloud", size * 0.6, cf.Position, color or WHITE)
	end
end

function Props.castle(f: Instance, kind: string, cf: CFrame, st: any)
	local pink, wall = st.Accent[1], st.Wall
	if kind == "big" then
		cyl(f, "Dais", 1.6, 30, cf * CFrame.new(0, 0.8, 0), rgb(255, 205, 222))
		tower(f, cf, 20, 13, wall, pink, rgb(255, 130, 170))
		for _, x in { -11, 11 } do
			tower(f, cf * CFrame.new(x, 0, 0), 11, 6, wall, pink, rgb(255, 210, 90))
		end
	elseif kind == "mid" then
		castleWall(f, cf, 18, 8, wall, pink)
		heart(f, 3.2, cf * CFrame.new(0, 4.5, -2.1), pink)
		heart(f, 3.2, cf * CFrame.new(0, 4.5, 2.1) * CFrame.Angles(0, math.pi, 0), pink)
	elseif kind == "small" then
		-- 金の玉がのった門柱（2本）
		for _, x in { -3.5, 3.5 } do
			part(f, "Pillar", Vector3.new(4, 7, 4), cf * CFrame.new(x, 3.5, 0), wall)
			part(f, "Cap", Vector3.new(4.6, 0.8, 4.6), cf * CFrame.new(x, 7.4, 0), pink)
			ball(f, "GoldBall", 3, (cf * CFrame.new(x, 9.3, 0)).Position, GOLD).Material = Enum.Material.SmoothPlastic
		end
		part(f, "Low", Vector3.new(3, 3, 3.5), cf * CFrame.new(0, 1.5, 0), pink)
	elseif kind == "low" then
		part(f, "Hedge", Vector3.new(10, 4, 3.4), cf * CFrame.new(0, 2, 0), rgb(150, 215, 150))
		for x = -3.6, 3.6, 2.4 do
			star(f, 1.6, cf * CFrame.new(x, 4.3, 0), GOLD)
		end
	else
		cyl(f, "Trunk", 7, 2, cf * CFrame.new(0, 3.5, 0), rgb(205, 160, 130))
		ball(f, "Leaves", 9, (cf * CFrame.new(0, 9.5, 0)).Position, rgb(150, 215, 160))
		ball(f, "Leaves2", 6, (cf * CFrame.new(2.5, 12, 1)).Position, rgb(165, 225, 170))
		star(f, 2.4, cf * CFrame.new(0, 15, 0), GOLD)
	end
end

function Props.park(f: Instance, kind: string, cf: CFrame, st: any)
	local a1, a2, a3, a4 = st.Accent[1], st.Accent[2], st.Accent[3], st.Accent[4]
	if kind == "big" then
		-- メリーゴーランド
		cyl(f, "Base", 2, 26, cf * CFrame.new(0, 1, 0), WHITE)
		cyl(f, "BaseBand", 1, 26.6, cf * CFrame.new(0, 1.6, 0), a2)
		cyl(f, "Pole", 14, 3, cf * CFrame.new(0, 8, 0), GOLD)
		for i = 0, 7 do
			local a = math.rad(i * 45)
			local c = cf * CFrame.new(math.cos(a) * 10, 0, math.sin(a) * 10)
			cyl(f, "Pillar", 13, 0.7, c * CFrame.new(0, 8, 0), GOLD)
			ball(f, "Seat", 2.6, (c * CFrame.new(0, 5, 0)).Position, ({ a1, a3, a4, a2 })[i % 4 + 1])
			heart(f, 1.8, c * CFrame.new(0, 7, 0), a1)
		end
		cyl(f, "Roof", 1.4, 28, cf * CFrame.new(0, 14.6, 0), a1)
		if not mesh(f, "cone", Vector3.new(28, 9, 28), cf * CFrame.new(0, 19.6, 0), a4) then
			ball(f, "Dome", 14, (cf * CFrame.new(0, 16, 0)).Position, a4)
		end
		cyl(f, "FlagPole", 4, 0.4, cf * CFrame.new(0, 25.5, 0), GOLD)
		mesh(f, "flag", Vector3.new(3.4, 1.9, 0.3), cf * CFrame.new(1.6, 27, 0), a1)
	elseif kind == "mid" then
		-- しましま屋根の売店
		part(f, "Booth", Vector3.new(12, 8, 8), cf * CFrame.new(0, 4, 0), rgb(255, 240, 200))
		part(f, "Window", Vector3.new(8, 3, 0.4), cf * CFrame.new(0, 5, -4.1), a2)
		for i = 0, 5 do
			part(f, "Stripe", Vector3.new(2, 1, 9.6), cf * CFrame.new(-5 + i * 2, 8.6, 0), i % 2 == 0 and a2 or WHITE)
		end
		star(f, 3, cf * CFrame.new(0, 11, 0), GOLD)
	elseif kind == "small" then
		cyl(f, "Pot", 3, 4, cf * CFrame.new(0, 1.5, 0), a3)
		for i, c in { a1, a2, a3, a4, a1 } do
			local a = math.rad(i * 72)
			cyl(f, "String", 7, 0.12, cf * CFrame.new(math.cos(a) * 1.2, 6, math.sin(a) * 1.2), WHITE)
			ball(f, "Balloon", 3.4, (cf * CFrame.new(math.cos(a) * 1.8, 10.5 + (i % 2) * 0.8, math.sin(a) * 1.8)).Position, c)
		end
		part(f, "Cover", Vector3.new(6, 6, 2), cf * CFrame.new(0, 3, 2.8), a4)
	elseif kind == "low" then
		for x = -4, 4, 2 do
			part(f, "Fence", Vector3.new(0.8, 4, 0.8), cf * CFrame.new(x, 2, 0), WHITE)
			ball(f, "Knob", 1, (cf * CFrame.new(x, 4.3, 0)).Position, GOLD)
		end
		part(f, "Rail", Vector3.new(10, 0.8, 1), cf * CFrame.new(0, 3.2, 0), a4)
		part(f, "Rail2", Vector3.new(10, 0.8, 1), cf * CFrame.new(0, 1.4, 0), a4)
	else
		-- 観覧車
		local hub = cf * CFrame.new(0, 13, 0)
		if not mesh(f, "ring", Vector3.new(19, 19, 1.2), hub, a4) then
			cyl(f, "Hub", 1, 18, hub * CFrame.Angles(0, math.rad(90), 0), a4)
		end
		for i = 0, 7 do
			local a = math.rad(i * 45)
			part(f, "Spoke", Vector3.new(0.4, 8.6, 0.4), hub * CFrame.Angles(0, 0, a) * CFrame.new(0, 4.3, 0), WHITE)
			ball(f, "Cabin", 2.6, (hub * CFrame.Angles(0, 0, a) * CFrame.new(0, 8.6, 0)).Position, ({ a1, a2, a3, a4 })[i % 4 + 1])
		end
		star(f, 2.6, hub, GOLD)
		part(f, "LegA", Vector3.new(1, 14, 1), cf * CFrame.new(-3.2, 6.4, 0) * CFrame.Angles(0, 0, math.rad(-14)), WHITE)
		part(f, "LegB", Vector3.new(1, 14, 1), cf * CFrame.new(3.2, 6.4, 0) * CFrame.Angles(0, 0, math.rad(14)), WHITE)
	end
end

local function lollipop(f, cf: CFrame, d: number, c1: Color3, c2: Color3, stickH: number)
	cyl(f, "Stick", stickH, d * 0.1, cf * CFrame.new(0, stickH / 2, 0), WHITE)
	local head = cf * CFrame.new(0, stickH + d / 2 - 0.4, 0) * CFrame.Angles(math.rad(90), 0, 0)
	if mesh(f, "swirl_base", Vector3.new(d, d * 0.14, d), head, c2) then
		mesh(f, "swirl_band", Vector3.new(d * 0.9, d * 0.16, d * 0.9), head, c1)
	else
		part(f, "Disc", Vector3.new(d * 0.14, d, d), head * CFrame.Angles(0, 0, math.rad(90)), c1, Enum.PartType.Cylinder)
	end
end

function Props.candy(f: Instance, kind: string, cf: CFrame, st: any)
	local a1, a2, a3, a4 = st.Accent[1], st.Accent[2], st.Accent[3], st.Accent[4]
	if kind == "big" then
		-- 巨大カップケーキ
		cyl(f, "Cup", 10, 20, cf * CFrame.new(0, 5, 0), a2)
		for i = 0, 15 do
			local a = math.rad(i * 22.5)
			part(f, "Rib", Vector3.new(1, 10, 1), cf * CFrame.new(math.cos(a) * 10, 5, math.sin(a) * 10), WHITE)
		end
		ball(f, "Cream1", 22, (cf * CFrame.new(0, 12, 0)).Position, rgb(255, 248, 250))
		ball(f, "Cream2", 15, (cf * CFrame.new(0, 19, 0)).Position, a1)
		ball(f, "Cherry", 5, (cf * CFrame.new(0, 27, 0)).Position, rgb(255, 60, 95))
		for i = 0, 9 do
			local a = math.rad(i * 36)
			part(f, "Sprinkle", Vector3.new(0.5, 0.5, 1.8), cf * CFrame.new(math.cos(a) * 7.5, 20 + (i % 3), math.sin(a) * 7.5) * CFrame.Angles(0, a, 0.6), ({ a3, a4, a2, WHITE })[i % 4 + 1])
		end
	elseif kind == "mid" then
		lollipop(f, cf, 13, a1, WHITE, 10)
		lollipop(f, cf * CFrame.new(6, 0, 1), 7, a2, WHITE, 6)
		part(f, "Block", Vector3.new(12, 7, 5), cf * CFrame.new(0, 3.5, 0), rgb(240, 205, 150))
		for x = -5, 5, 2.5 do
			part(f, "Waffle", Vector3.new(0.3, 7.05, 5.05), cf * CFrame.new(x, 3.5, 0), rgb(220, 170, 110))
		end
	elseif kind == "small" then
		ball(f, "Gumdrop", 8, (cf * CFrame.new(0, 2.5, 0)).Position, a2)
		cyl(f, "GumBase", 2, 8, cf * CFrame.new(0, 1, 0), a2)
		cyl(f, "Marsh", 4, 4, cf * CFrame.new(5, 2, 2), WHITE)
		ball(f, "Gum2", 4, (cf * CFrame.new(-4.5, 1.6, 1)).Position, a3)
	elseif kind == "low" then
		-- ウエハースの柵
		for x = -4, 4, 2 do
			part(f, "Picket", Vector3.new(1.4, 4.6, 0.6), cf * CFrame.new(x, 2.3, 0), rgb(235, 190, 130))
		end
		part(f, "Rail", Vector3.new(10, 0.8, 0.8), cf * CFrame.new(0, 3.4, 0), rgb(220, 170, 110))
		part(f, "Rail2", Vector3.new(10, 0.8, 0.8), cf * CFrame.new(0, 1.4, 0), rgb(220, 170, 110))
	else
		-- キャンディケイン
		for i = 0, 6 do
			cyl(f, "Cane", 2, 2, cf * CFrame.new(0, 1 + i * 2, 0), i % 2 == 0 and WHITE or rgb(255, 80, 110))
		end
		for i = 0, 4 do
			local a = math.rad(i * 45)
			part(f, "Hook", Vector3.new(2, 2, 2), cf * CFrame.new(-2.2 + math.cos(a) * 2.2, 14 + math.sin(a) * 2.2, 0), i % 2 == 0 and rgb(255, 80, 110) or WHITE, Enum.PartType.Ball)
		end
		lollipop(f, cf * CFrame.new(4, 0, 3), 6, a4, WHITE, 5)
	end
end

function ArenaService:_arenaOrigin(roomId: number): Vector3
	return Vector3.new(roomId * ARENA_GAP, 0, 0)
end

function ArenaService:buildArena(roomId: number)
	local o = self:_arenaOrigin(roomId)
	local model = Instance.new("Model")
	model.Name = "Arena_" .. roomId
	local base = Instance.new("Folder")
	base.Name = "Base"
	base.Parent = model
	local props = Instance.new("Folder")
	props.Name = "Props"
	props.Parent = model
	local floor = part(base, "Floor", Vector3.new(ARENA_SIZE, 2, ARENA_SIZE), CFrame.new(o + Vector3.new(0, -1, 0)), Color3.new(1, 1, 1))
	local walls = {}
	for _, d in { Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1) } do
		local pos = o + d * (ARENA_SIZE / 2 + 1) + Vector3.new(0, WALL_H / 2, 0)
		local size = d.X ~= 0 and Vector3.new(2, WALL_H, ARENA_SIZE + 4) or Vector3.new(ARENA_SIZE + 4, WALL_H, 2)
		table.insert(walls, part(base, "Wall", size, CFrame.new(pos), Color3.new(1, 1, 1)))
		-- 上の見えない壁
		local inv = part(base, "Invis", size + Vector3.new(0, 60, 0), CFrame.new(pos + Vector3.new(0, 30 + WALL_H / 2, 0)), Color3.new(1, 1, 1))
		inv.Transparency = 1
	end
	-- 天井（見えない）
	local ceil = part(base, "Ceil", Vector3.new(ARENA_SIZE + 8, 2, ARENA_SIZE + 8), CFrame.new(o + Vector3.new(0, 90, 0)), Color3.new(1, 1, 1))
	ceil.Transparency = 1
	model.Parent = self.arenaFolder
	local spawns = {}
	for i = 0, 7 do
		local a = math.rad(i * 45 + 22.5)
		local pos = o + Vector3.new(math.cos(a) * 62, 3, math.sin(a) * 62)
		table.insert(spawns, CFrame.lookAt(pos, o + Vector3.new(0, 3, 0)))
	end
	self.arenas[roomId] = { model = model, props = props, floor = floor, walls = walls, origin = o, spawns = spawns, stageId = nil }
end

function ArenaService:build()
	loadPropMeshes()
	self:buildLobby()
	local f = Instance.new("Folder")
	f.Name = "Arenas"
	f.Parent = workspace
	self.arenaFolder = f
	for i = 1, GameConfig.RoomCount do
		self:buildArena(i)
		self:prepare(i, StageConfig.List[((i - 1) % #StageConfig.List) + 1].StageId)
	end
end

-- ステージの見た目を組み直す（同じステージなら何もしない）
function ArenaService:prepare(roomId: number, stageId: string)
	local a = self.arenas[roomId]
	if not a or a.stageId == stageId then
		return
	end
	local st = StageConfig.ById[stageId]
	if not st then
		return
	end
	a.stageId = stageId
	a.props:ClearAllChildren()
	a.floor.Color = st.Floor
	for _, w in a.walls do
		w.Color = st.Wall
	end
	-- 床のタイル模様
	for x = -3, 3 do
		for z = -3, 3 do
			if (x + z) % 2 == 0 then
				local t = part(a.props, "Tile", Vector3.new(20, 0.2, 20), CFrame.new(a.origin + Vector3.new(x * 20, 0.05, z * 20)), st.Accent[(math.abs(x * 7 + z) % #st.Accent) + 1])
				t.Transparency = 0.55
				t.CanCollide = false
			end
		end
	end
	-- 壁の飾り（ハートと星）
	for i = -3, 3 do
		for _, side in { 1, -1 } do
			local p1 = a.origin + Vector3.new(i * 20, WALL_H - 4, side * (ARENA_SIZE / 2 - 0.5))
			local p2 = a.origin + Vector3.new(side * (ARENA_SIZE / 2 - 0.5), WALL_H - 4, i * 20)
			heart(a.props, 4, CFrame.lookAt(p1, a.origin + Vector3.new(0, WALL_H - 4, 0)), st.Accent[1])
			star(a.props, 4, CFrame.lookAt(p2, a.origin + Vector3.new(0, WALL_H - 4, 0)), st.Accent[3])
		end
	end
	-- 四すみの塔と、外の雲
	for _, d in { Vector3.new(1, 0, 1), Vector3.new(-1, 0, 1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, -1) } do
		local c = CFrame.new(a.origin + d * (ARENA_SIZE / 2))
		tower(a.props, c, WALL_H + 8, 12, st.Wall, st.Accent[1], st.Accent[2])
	end
	for i = 0, 9 do
		local ang = math.rad(i * 36 + 10)
		local pos = a.origin + Vector3.new(math.cos(ang) * 120, 30 + (i % 3) * 9, math.sin(ang) * 120)
		cloud(a.props, 22 + (i % 2) * 8, CFrame.lookAt(pos, a.origin + Vector3.new(0, 30, 0)), Color3.new(1, 1, 1))
	end
	-- 壁の上のぎざぎざ
	for i = -7, 7 do
		for _, side in { 1, -1 } do
			part(a.props, "Crenel", Vector3.new(4, 3, 2.4), CFrame.new(a.origin + Vector3.new(i * 10, WALL_H + 1.5, side * (ARENA_SIZE / 2 + 1))), st.Wall)
			part(a.props, "Crenel", Vector3.new(2.4, 3, 4), CFrame.new(a.origin + Vector3.new(side * (ARENA_SIZE / 2 + 1), WALL_H + 1.5, i * 10)), st.Wall)
		end
	end
	local build = Props[stageId] or Props.castle
	for _, c in COVER do
		local pos = a.origin + c[2]
		local cf = CFrame.lookAt(pos, a.origin + Vector3.new(0, 0, 0.001) + (c[2].Magnitude < 1 and Vector3.new(0, 0, 1) or Vector3.zero))
		build(a.props, c[1], cf, st)
	end
end

---------------------------------------------------------------- キャラ移動
function ArenaService:_setHidden(plr: Player, hidden: boolean)
	local char = plr.Character
	if not char then
		return
	end
	if hidden then
		local saved = {}
		for _, d in char:GetDescendants() do
			if d:IsA("BasePart") or d:IsA("Decal") then
				saved[d] = (d :: any).Transparency
				;(d :: any).Transparency = 1
			end
		end
		self.hidden[plr] = saved
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			root.Anchored = true
		end
	else
		local saved = self.hidden[plr]
		if saved then
			for d, t in saved do
				if d.Parent then
					(d :: any).Transparency = t
				end
			end
		end
		self.hidden[plr] = nil
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			root.Anchored = false
		end
	end
end

function ArenaService:popDown(plr: Player)
	self:_setHidden(plr, true)
end

-- team を渡すと、そのチームの陣地（1=西がわ、2=東がわ）から選ぶ
function ArenaService:_pickSpawn(roomId: number, plr: Player, team: number?): CFrame
	local a = self.arenas[roomId]
	local list = a.spawns
	if team then
		list = {}
		for _, cf in a.spawns do
			local dx = cf.Position.X - a.origin.X
			if (team == 1 and dx < 0) or (team == 2 and dx > 0) then
				table.insert(list, cf)
			end
		end
		if #list == 0 then
			list = a.spawns
		end
	end
	local best, bestD = list[1], -1
	for _, cf in list do
		local minD = math.huge
		for _, other in Players:GetPlayers() do
			if other ~= plr and other.Character then
				local r = other.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if r then
					minD = math.min(minD, (r.Position - cf.Position).Magnitude)
				end
			end
		end
		minD += math.random() * 8
		if minD > bestD then
			best, bestD = cf, minD
		end
	end
	return best
end

function ArenaService:spawn(plr: Player, roomId: number, protect: number?, team: number?)
	local char = plr.Character
	if not char or not self.arenas[roomId] then
		return
	end
	self:_setHidden(plr, false)
	self.inArena[plr] = true
	self:applyTitle(plr, false)
	char:PivotTo(self:_pickSpawn(roomId, plr, team))
	self:setTeamMark(plr, team)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Health = hum.MaxHealth
	end
	if protect and protect > 0 then
		local ff = Instance.new("ForceField")
		ff.Visible = true
		ff.Parent = char
		task.delay(protect, function()
			ff:Destroy()
		end)
	end
end

-- 頭の上のチームマーク（みんなに見える）
function ArenaService:setTeamMark(plr: Player, team: number?)
	local char = plr.Character
	local head = char and char:FindFirstChild("Head")
	if not head then
		return
	end
	local old = head:FindFirstChild("TeamMark")
	if old then
		old:Destroy()
	end
	local t = team and GameConfig.Teams and GameConfig.Teams[team]
	if not t then
		return
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "TeamMark"
	bb.Size = UDim2.fromOffset(46, 46)
	bb.StudsOffset = Vector3.new(0, 2.6, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 160
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = t.Color
	f.Parent = bb
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = f
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Color = Color3.new(1, 1, 1)
	s.Parent = f
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.TextScaled = true
	l.Text = t.Icon
	l.Parent = f
	bb.Parent = head
end

function ArenaService:returnToLobby(plr: Player)
	self:_setHidden(plr, false)
	self:setTeamMark(plr, nil)
	self.speedToken[plr] = nil
	self.inArena[plr] = nil
	self:applyTitle(plr, true)
	do
		local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = 18
		end
	end
	-- ロビーでも いまの そうびを持つ
	local id = self.lobbyWeapon and self.lobbyWeapon(plr)
	if id then
		self:equip(plr, id)
	else
		self:unequip(plr)
	end
	local char = plr.Character
	if char and #self.lobbySpawns > 0 then
		char:PivotTo(self.lobbySpawns[math.random(1, #self.lobbySpawns)])
	end
end

---------------------------------------------------------------- ステージアイテム
local PICKUP_LOOK = {
	Heal = { color = rgb(255, 120, 170), icon = "💗", name = "ハート", img = Img.Game.Heal },
	Speed = { color = rgb(255, 215, 70), icon = "⭐", name = "スピード", img = Img.Game.Speed },
	Gauge = { color = rgb(170, 140, 255), icon = "🍬", name = "にじキャンディ", img = Img.Game.Candy },
}

function ArenaService:spawnPickup(roomId: number, id: number, kind: string)
	local a = self.arenas[roomId]
	if not a then
		return
	end
	local look = PICKUP_LOOK[kind] or PICKUP_LOOK.Heal
	-- 床の上の空いている場所を探す
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { a.model }
	local pos = a.origin + Vector3.new(0, 2.5, 0)
	for _ = 1, 12 do
		local ang = math.random() * math.pi * 2
		local r = 8 + math.random() * 46
		local top = a.origin + Vector3.new(math.cos(ang) * r, 60, math.sin(ang) * r)
		local hit = workspace:Raycast(top, Vector3.new(0, -80, 0), params)
		if hit and hit.Position.Y < a.origin.Y + 14 then
			pos = hit.Position + Vector3.new(0, 2.6, 0)
			break
		end
	end
	local m = Instance.new("Model")
	m.Name = "Pickup_" .. id
	local orb
	if kind == "Heal" then
		orb = heart(m, 2.6, CFrame.new(pos), look.color)
	elseif kind == "Speed" then
		orb = star(m, 2.8, CFrame.new(pos), look.color)
	end
	if orb and not orb:IsA("BasePart") then
		orb:Destroy()
		orb = nil
	end
	if not orb then
		orb = ball(m, "Orb", 2.4, pos, look.color)
	end
	orb.Name = "Orb"
	orb.Material = Enum.Material.Neon
	orb.CanCollide = false
	orb.CanQuery = false
	-- 下の光る輪
	local ring = cyl(m, "Ring", 0.2, 4.2, CFrame.new(pos - Vector3.new(0, 2.3, 0)), look.color)
	ring.Material = Enum.Material.Neon
	ring.Transparency = 0.45
	ring.CanCollide = false
	ring.CanQuery = false
	local light = Instance.new("PointLight")
	light.Color = look.color
	light.Range = 12
	light.Brightness = 2
	light.Parent = orb
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(look.color, Color3.new(1, 1, 1))
	pe.Size = NumberSequence.new(0.5, 0)
	pe.Lifetime = NumberRange.new(0.6, 1)
	pe.Rate = 10
	pe.Speed = NumberRange.new(1, 3)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.LightEmission = 1
	pe.Parent = orb
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(130, 96)
	bb.StudsOffset = Vector3.new(0, 3.6, 0)
	bb.MaxDistance = 90
	bb.AlwaysOnTop = false
	bb.Parent = orb
	local tl = Instance.new("TextLabel")
	tl.BackgroundTransparency = 1
	tl.Size = UDim2.new(1, 0, 0, 30)
	tl.Position = UDim2.new(0, 0, 1, -30)
	tl.Font = Enum.Font.FredokaOne
	tl.TextScaled = true
	tl.Text = look.name
	local icon = Instance.new("ImageLabel")
	icon.BackgroundTransparency = 1
	icon.Size = UDim2.fromOffset(62, 62)
	icon.Position = UDim2.new(0.5, -31, 0, 0)
	icon.Image = look.img or ""
	icon.Parent = bb
	tl.TextColor3 = Color3.new(1, 1, 1)
	tl.TextStrokeColor3 = look.color:Lerp(Color3.new(0, 0, 0), 0.35)
	tl.TextStrokeTransparency = 0
	tl.Parent = bb
	-- 当たり判定（見えない少し大きめの箱）
	local hb = part(m, "Hitbox", Vector3.new(5, 6, 5), CFrame.new(pos), look.color)
	hb.Transparency = 1
	hb.CanCollide = false
	hb.CanQuery = false
	hb:SetAttribute("PickupId", id)
	m:SetAttribute("Kind", kind)
	m:AddTag("PP_Pickup")
	hb.Touched:Connect(function(other)
		local char = other.Parent
		local plr = char and Players:GetPlayerFromCharacter(char)
		if plr and self.onPickup and m.Parent then
			self.onPickup(plr, roomId, id)
		end
	end)
	m.Parent = a.model
	self.pickups[roomId] = self.pickups[roomId] or {}
	self.pickups[roomId][id] = m
end

function ArenaService:removePickup(roomId: number, id: number)
	local list = self.pickups[roomId]
	local m = list and list[id]
	if m then
		list[id] = nil
		m:Destroy()
	end
end

function ArenaService:clearPickups(roomId: number)
	local list = self.pickups[roomId]
	if list then
		for _, m in list do
			m:Destroy()
		end
	end
	self.pickups[roomId] = {}
end

-- しばらく足が速くなる（あとで元に戻す）
function ArenaService:setSpeed(plr: Player, ws: number, secs: number)
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	local token = (self.speedToken[plr] or 0) + 1
	self.speedToken[plr] = token
	hum.WalkSpeed = ws
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "SpeedFx"
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 160, 220))
	pe.Size = NumberSequence.new(0.6, 0)
	pe.Lifetime = NumberRange.new(0.4, 0.7)
	pe.Rate = 30
	pe.LightEmission = 1
	pe.Speed = NumberRange.new(0.5, 1.5)
	local root = char:FindFirstChild("HumanoidRootPart")
	if root then
		local old = root:FindFirstChild("SpeedFx")
		if old then
			old:Destroy()
		end
		pe.Parent = root
	end
	task.delay(secs, function()
		if self.speedToken[plr] ~= token then
			return
		end
		self.speedToken[plr] = nil
		if hum.Parent then
			hum.WalkSpeed = 18
		end
		pe:Destroy()
	end)
end

---------------------------------------------------------------- ロビーの あそび（トランポリン・バブル・フォトスポット・季節かざり）
function ArenaService:_buildLobbyFun(lobby: Folder)
	local CollectionService = game:GetService("CollectionService")
	-- トランポリン（はねるのは 手元のキャラ：LobbyController）
	local tc = Vector3.new(-42, 0, 0)
	for i, off in { Vector3.new(0, 0, 0), Vector3.new(-9, 0, 8), Vector3.new(-9, 0, -8) } do
		local pos = tc + off
		local d = i == 1 and 11 or 8
		cyl(lobby, "TrampLeg", 1.6, d + 1.2, CFrame.new(pos + Vector3.new(0, 0.8, 0)), rgb(255, 255, 255))
		local top = cyl(lobby, "Trampoline", 0.4, d, CFrame.new(pos + Vector3.new(0, 1.75, 0)), ({ rgb(255, 140, 195), rgb(170, 150, 255), rgb(120, 215, 190) })[i])
		top.Material = Enum.Material.Fabric
		CollectionService:AddTag(top, "PP_Trampoline")
	end
	local tsign = part(lobby, "TrampSign", Vector3.new(10, 3, 0.4), CFrame.lookAt(tc + Vector3.new(9, 6, 0), Vector3.new(0, 6, 0)), rgb(255, 255, 255))
	local function signText(p: BasePart, text: string, col: Color3)
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Front
		sg.CanvasSize = Vector2.new(400, 120)
		sg.LightInfluence = 0
		sg.Parent = p
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.Text = text
		l.TextColor3 = col
		l.Parent = sg
	end
	signText(tsign, "ぴょんぴょん トランポリン", rgb(230, 90, 150))
	cyl(lobby, "SignPole", 5, 0.6, CFrame.new(tc + Vector3.new(9, 2.5, 0)), rgb(255, 170, 205))

	-- バブルマシン（さわると ぱちん！）
	local bc = Vector3.new(42, 0, 0)
	self.bubbleCenter = bc
	cyl(lobby, "BubbleBase", 2, 8, CFrame.new(bc + Vector3.new(0, 1, 0)), rgb(255, 255, 255))
	local bm = ball(lobby, "BubbleMachine", 5, bc + Vector3.new(0, 4.5, 0), rgb(150, 210, 255))
	bm.Material = Enum.Material.Glass
	bm.Transparency = 0.25
	heart(lobby, 2.5, CFrame.new(bc + Vector3.new(0, 7.6, 0)), rgb(255, 140, 195))
	local bsign = part(lobby, "BubbleSign", Vector3.new(10, 3, 0.4), CFrame.lookAt(bc + Vector3.new(-9, 6, 0), Vector3.new(0, 6, 0)), rgb(255, 255, 255))
	signText(bsign, "ぱちぱち バブル", rgb(90, 150, 230))
	cyl(lobby, "SignPole", 5, 0.6, CFrame.new(bc + Vector3.new(-9, 2.5, 0)), rgb(150, 210, 255))
	self.bubbles = {} :: { [BasePart]: boolean }
	self.bubbleFolder = Instance.new("Folder")
	self.bubbleFolder.Name = "Bubbles"
	self.bubbleFolder.Parent = lobby
	task.spawn(function()
		while lobby.Parent do
			local n = 0
			for _ in self.bubbles do
				n += 1
			end
			if n < 14 then
				self:_spawnBubble()
			end
			task.wait(0.9)
		end
	end)

	-- フォトスポット（ハートのアーチ ＋ ばえる 背景）
	local pc = Vector3.new(32, 0, 55)
	local pcf = CFrame.lookAt(pc, Vector3.new(0, 0, 0))
	cyl(lobby, "PhotoStage", 1, 18, CFrame.new(pc + Vector3.new(0, 0.5, 0)), rgb(255, 240, 248))
	-- ステージの ふち（白と ピンクの まるい レース）
	for i = 0, 23 do
		local a = math.rad(i * 15)
		local lp = pc + Vector3.new(math.cos(a) * 9, 1, math.sin(a) * 9)
		if pcf:PointToObjectSpace(lp).Z < 6 then
			ball(lobby, "StageLace", 1.3, lp, i % 2 == 0 and rgb(255, 255, 255) or rgb(255, 180, 215))
		end
	end
	for i = -6, 6 do
		local a = math.rad(i * 15)
		local p = pcf * CFrame.new(math.sin(a) * 7.5, 7 + math.cos(a) * 6.5, 3)
		local b = ball(lobby, "ArchBall", 1.8, p.Position, ({ rgb(255, 150, 200), rgb(255, 255, 255), rgb(200, 175, 255) })[(i + 6) % 3 + 1])
		b.Material = Enum.Material.SmoothPlastic
	end
	for _, sx in { -1, 1 } do
		cyl(lobby, "ArchLeg", 7, 1.4, pcf * CFrame.new(sx * 7.5, 3.5, 3), rgb(255, 170, 205))
	end
	heart(lobby, 4, pcf * CFrame.new(0, 14.4, 3), rgb(255, 110, 160))

	-- うしろの かべ（グラデーション・ボケ玉・ロゴ）
	local backdrop = part(lobby, "PhotoBack", Vector3.new(30, 17, 0.6), pcf * CFrame.new(0, 9, 7), rgb(255, 228, 242))
	do
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Front
		sg.CanvasSize = Vector2.new(1200, 680)
		sg.LightInfluence = 0
		sg.Brightness = 1
		sg.Parent = backdrop
		local bg = Instance.new("Frame")
		bg.Size = UDim2.fromScale(1, 1)
		bg.BorderSizePixel = 0
		bg.BackgroundColor3 = Color3.new(1, 1, 1)
		bg.Parent = sg
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, rgb(255, 120, 190)),
			ColorSequenceKeypoint.new(0.5, rgb(185, 135, 255)),
			ColorSequenceKeypoint.new(1, rgb(110, 175, 255)),
		})
		g.Parent = bg
		local rng = Random.new(2412)
		-- ボケ玉
		for _ = 1, 16 do
			local d = rng:NextInteger(40, 150)
			local c = Instance.new("Frame")
			c.Size = UDim2.fromOffset(d, d)
			c.AnchorPoint = Vector2.new(0.5, 0.5)
			c.Position = UDim2.fromOffset(rng:NextInteger(0, 1200), rng:NextInteger(0, 680))
			c.BackgroundColor3 = Color3.new(1, 1, 1)
			c.BackgroundTransparency = rng:NextNumber(0.7, 0.88)
			c.BorderSizePixel = 0
			c.Parent = bg
			local cr = Instance.new("UICorner")
			cr.CornerRadius = UDim.new(0.5, 0)
			cr.Parent = c
		end
		-- ハートと ほし
		local glyphs = { "♡", "★", "♥", "☆", "✦" }
		local cols = { rgb(255, 255, 255), rgb(255, 220, 90), rgb(255, 170, 215), rgb(255, 255, 255), rgb(140, 230, 255) }
		for i = 1, 34 do
			local x = rng:NextInteger(30, 1170)
			-- まんなか（人が 立つ ところ）は すこし あける
			if x > 430 and x < 770 then
				x += (x < 600 and -260 or 260)
			end
			local t = Instance.new("TextLabel")
			local sz = rng:NextInteger(36, 96)
			t.Size = UDim2.fromOffset(sz, sz)
			t.AnchorPoint = Vector2.new(0.5, 0.5)
			t.Position = UDim2.fromOffset(x, rng:NextInteger(150, 660))
			t.Rotation = rng:NextInteger(-25, 25)
			t.BackgroundTransparency = 1
			t.Font = Enum.Font.FredokaOne
			t.TextScaled = true
			t.Text = glyphs[(i - 1) % #glyphs + 1]
			t.TextColor3 = cols[(i * 3 - 1) % #cols + 1]
			t.TextStrokeTransparency = 0.5
			t.TextStrokeColor3 = rgb(200, 90, 160)
			t.Parent = bg
		end
		-- うえの ロゴ
		local logo = Instance.new("ImageLabel")
		logo.Size = UDim2.fromOffset(460, 150)
		logo.AnchorPoint = Vector2.new(0.5, 0)
		logo.Position = UDim2.new(0.5, 0, 0, 6)
		logo.BackgroundTransparency = 1
		logo.ScaleType = Enum.ScaleType.Fit
		logo.Image = Img.Logo
		logo.Parent = bg
		-- したの レース
		for i = 0, 24 do
			local c = Instance.new("Frame")
			c.Size = UDim2.fromOffset(60, 60)
			c.AnchorPoint = Vector2.new(0.5, 0.5)
			c.Position = UDim2.new(0, i * 50, 1, 0)
			c.BackgroundColor3 = i % 2 == 0 and Color3.new(1, 1, 1) or rgb(255, 200, 230)
			c.BorderSizePixel = 0
			c.Parent = bg
			local cr = Instance.new("UICorner")
			cr.CornerRadius = UDim.new(0.5, 0)
			cr.Parent = c
		end
	end
	-- かべの ふち（白い わく）
	for _, sx in { -1, 1 } do
		cyl(lobby, "BackPost", 17.5, 1.2, pcf * CFrame.new(sx * 15.2, 8.75, 7), rgb(255, 255, 255))
	end
	part(lobby, "BackTop", Vector3.new(31.5, 1, 1), pcf * CFrame.new(0, 17.6, 7), rgb(255, 255, 255))
	-- ふうせんの たば（左右）
	local balloonCols = { rgb(255, 150, 200), rgb(255, 255, 255), rgb(200, 175, 255), rgb(150, 215, 255), rgb(255, 225, 130) }
	for _, sx in { -1, 1 } do
		for k = 0, 6 do
			local p = pcf * CFrame.new(sx * (11.5 + (k % 3) * 1.4), 3 + k * 1.7, 5 - (k % 2) * 1.3)
			local b = part(lobby, "Balloon", Vector3.new(2.2, 2.7, 2.2), p, balloonCols[(k + (sx > 0 and 2 or 0)) % #balloonCols + 1], Enum.PartType.Ball)
			b.Material = Enum.Material.SmoothPlastic
			b.Reflectance = 0.08
		end
		star(lobby, 3.2, pcf * CFrame.new(sx * 10.5, 15.5, 5) * CFrame.Angles(0, 0, math.rad(sx * 12)), rgb(255, 215, 90))
		heart(lobby, 2.4, pcf * CFrame.new(sx * 13, 1.8, 4) * CFrame.Angles(0, 0, math.rad(-sx * 15)), rgb(255, 130, 185))
	end
	-- キラキラの つぶ
	do
		local em = Instance.new("ParticleEmitter")
		em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		em.Rate = 14
		em.Lifetime = NumberRange.new(1.2, 2.2)
		em.Speed = NumberRange.new(0.5, 1.5)
		em.SpreadAngle = Vector2.new(180, 180)
		em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.6), NumberSequenceKeypoint.new(1, 0) })
		em.Color = ColorSequence.new(rgb(255, 230, 250), rgb(255, 220, 140))
		em.LightEmission = 0.8
		em.EmissionDirection = Enum.NormalId.Front
		em.Parent = backdrop
	end
	local spot = part(lobby, "PhotoSpot", Vector3.new(6, 0.2, 6), pcf * CFrame.new(0, 1.1, 1), rgb(255, 210, 90))
	spot.Material = Enum.Material.Neon
	spot.Transparency = 0.55
	CollectionService:AddTag(spot, "PP_PhotoSpot")
	-- 立つ人を あかるく
	local fill = part(lobby, "PhotoLight", Vector3.new(1, 1, 1), pcf * CFrame.new(0, 6, -9), rgb(255, 255, 255))
	fill.Transparency = 1
	fill.CanCollide = false
	fill.CanQuery = false
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Back
	light.Angle = 60
	light.Range = 22
	light.Brightness = 0.8
	light.Color = rgb(255, 235, 245)
	light.Parent = fill

	-- 季節の かざり
	local season = GameConfig.season()
	if season and season.Id == "winter" then
		local tp = Vector3.new(-31, 0, 54)
		cyl(lobby, "TreeTrunk", 4, 2.4, CFrame.new(tp + Vector3.new(0, 2, 0)), rgb(170, 120, 90))
		for i, d in { 16, 12.5, 9, 5.5 } do
			local cone = part(lobby, "TreeLayer", Vector3.new(d, 4.2, d), CFrame.new(tp + Vector3.new(0, 2.5 + i * 3.4, 0)), rgb(110, 200, 150), Enum.PartType.Ball)
			cone.Material = Enum.Material.SmoothPlastic
			for k = 0, 5 do
				local a = math.rad(k * 60 + i * 20)
				local o = ball(lobby, "Ornament", 0.9, tp + Vector3.new(math.cos(a) * d * 0.46, 2.3 + i * 3.4, math.sin(a) * d * 0.46), ({ rgb(255, 120, 170), rgb(255, 220, 90), rgb(150, 200, 255) })[k % 3 + 1])
				o.Material = Enum.Material.Neon
			end
		end
		star(lobby, 3.6, CFrame.lookAt(tp + Vector3.new(0, 18.2, 0), Vector3.new(0, 18.2, 0) + Vector3.new(0, 0, 1)), rgb(255, 225, 80))
		-- ゆき
		local sky = part(lobby, "SnowSky", Vector3.new(160, 1, 160), CFrame.new(0, 50, 0), rgb(255, 255, 255))
		sky.Transparency = 1
		sky.CanCollide = false
		sky.CanQuery = false
		local snow = Instance.new("ParticleEmitter")
		snow.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		snow.Rate = 60
		snow.Lifetime = NumberRange.new(10, 14)
		snow.Speed = NumberRange.new(3, 5)
		snow.EmissionDirection = Enum.NormalId.Bottom
		snow.SpreadAngle = Vector2.new(20, 20)
		snow.Size = NumberSequence.new(0.35)
		snow.Color = ColorSequence.new(Color3.new(1, 1, 1))
		snow.LightEmission = 0.6
		snow.Rotation = NumberRange.new(0, 360)
		snow.RotSpeed = NumberRange.new(-40, 40)
		snow.Parent = sky
		local tsg = part(lobby, "SeasonSign", Vector3.new(12, 3, 0.4), CFrame.lookAt(tp + Vector3.new(0, 3, 10), Vector3.new(0, 3, 0)), rgb(255, 255, 255))
		signText(tsg, "❄ " .. season.Name .. " ❄", rgb(90, 150, 230))
	end
end

function ArenaService:_spawnBubble()
	local bc = self.bubbleCenter
	local d = 2.6 + math.random() * 2
	local cols = { rgb(170, 220, 255), rgb(255, 190, 225), rgb(210, 190, 255), rgb(190, 250, 220) }
	local start = bc + Vector3.new((math.random() - 0.5) * 6, 6, (math.random() - 0.5) * 6)
	local b = ball(self.bubbleFolder, "Bubble", d, start, cols[math.random(#cols)])
	b.Material = Enum.Material.Glass
	b.Transparency = 0.45
	b.CanCollide = false
	b.CanQuery = false
	self.bubbles[b] = true
	-- ふわふわ 上へ（ジャンプで とどく高さまで ただよう）
	local target = start + Vector3.new((math.random() - 0.5) * 34, 1 + math.random() * 7, (math.random() - 0.5) * 34)
	local tw = game:GetService("TweenService"):Create(b, TweenInfo.new(7 + math.random() * 5, Enum.EasingStyle.Sine), { Position = target })
	tw:Play()
	local popped = false
	local function pop(plr: Player?)
		if popped then
			return
		end
		popped = true
		self.bubbles[b] = nil
		local pos = b.Position
		b:Destroy()
		if self.onBubble then
			self.onBubble(plr, pos)
		end
	end
	b.Touched:Connect(function(o)
		local plr = Players:GetPlayerFromCharacter(o.Parent)
		if plr then
			pop(plr)
		end
	end)
	task.delay(20, function()
		pop(nil)
	end)
end

-- 勝った子の よろこびポーズ（サーバーで再生 → みんなに見える）
function ArenaService:celebrate(plr: Player)
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	local list = GameConfig.WinEmotes
	local a = Instance.new("Animation")
	a.AnimationId = "rbxassetid://" .. list[math.random(#list)]
	local ok, track = pcall(function()
		return animator:LoadAnimation(a)
	end)
	if ok and track then
		track.Priority = Enum.AnimationPriority.Action
		track:Play()
		task.delay(4, function()
			track:Stop(0.4)
		end)
	end
end

-- 当たり判定用：同じ試合の相手のキャラ
function ArenaService:characterOf(plr: Player): Model?
	return plr.Character
end

return ArenaService
