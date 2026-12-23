--!strict
-- コインで かえる 見た目（つよさは かわらない）
local CosmeticConfig = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

export type Aura = { Id: string, Name: string, Price: number, Colors: { Color3 }, Style: string, Order: number, Gacha: boolean?, Medal: number?, Raid: string?, Pass: string?, Season: boolean?, Texture: string? }

-- Style: "gear" 小さな 歯車（Texture の 絵）/ "spark" きらきら / "flame" ほのお / "smoke" けむり / "bolt" いなずま / "orbit" まわる光
CosmeticConfig.Auras = {
	{ Id = "none", Name = "なし", Price = 0, Colors = { rgb(255, 255, 255) }, Style = "none", Order = 0 },
	{ Id = "toxic", Name = "トキシック", Price = 200, Colors = { rgb(110, 255, 90), rgb(40, 160, 40) }, Style = "smoke", Order = 1 },
	{ Id = "spark", Name = "スパーク", Price = 350, Colors = { rgb(255, 240, 120), rgb(255, 200, 40) }, Style = "spark", Order = 2 },
	{ Id = "frost", Name = "フロスト", Price = 500, Colors = { rgb(170, 230, 255), rgb(90, 170, 255) }, Style = "spark", Order = 3 },
	{ Id = "inferno", Name = "インフェルノ", Price = 800, Colors = { rgb(255, 150, 40), rgb(230, 40, 40) }, Style = "flame", Order = 4 },
	{ Id = "volt", Name = "ボルテージ", Price = 1100, Colors = { rgb(120, 200, 255), rgb(255, 255, 255) }, Style = "bolt", Order = 5 },
	{ Id = "void", Name = "ヴォイド", Price = 1500, Colors = { rgb(170, 70, 255), rgb(40, 10, 70) }, Style = "smoke", Order = 6 },
	{ Id = "galaxy", Name = "ギャラクシー", Price = 0, Gacha = true, Colors = { rgb(255, 255, 255), rgb(170, 120, 255), rgb(90, 60, 200) }, Style = "orbit", Order = 8 },
	{ Id = "shadow", Name = "シャドウ フレイム", Price = 0, Gacha = true, Colors = { rgb(190, 90, 255), rgb(40, 0, 70) }, Style = "flame", Order = 9 },
	{ Id = "chrono", Name = "クロック", Price = 0, Gacha = true, Colors = { rgb(120, 235, 255), rgb(255, 255, 255), rgb(255, 205, 90) }, Style = "gear", Texture = "rbxassetid://81479761735402", Order = 9.1 },
	{ Id = "oni", Name = "鬼火", Price = 0, Gacha = true, Colors = { rgb(255, 190, 70), rgb(255, 70, 30), rgb(130, 0, 10) }, Style = "flame", Order = 9.2 },
	{ Id = "moon", Name = "月光", Price = 0, Gacha = true, Season = true, Colors = { rgb(245, 252, 255), rgb(150, 212, 255), rgb(70, 110, 220) }, Style = "flame", Order = 9.3 },
	-- レイドメダルで こうかん（レイド限定）
	{ Id = "quake", Name = "アースクエイク", Price = 0, Medal = 25, Raid = "gigarock", Colors = { rgb(255, 170, 70), rgb(120, 70, 30) }, Style = "smoke", Order = 10 },
	{ Id = "glacier", Name = "グレイシャー", Price = 0, Medal = 35, Raid = "gigaice", Colors = { rgb(230, 250, 255), rgb(110, 200, 255), rgb(60, 120, 255) }, Style = "spark", Order = 11 },
	{ Id = "nullcore", Name = "ヌル・コア", Price = 0, Medal = 50, Raid = "nullmech", Colors = { rgb(255, 60, 80), rgb(30, 30, 40) }, Style = "bolt", Order = 12 },
	-- ゲームパス（Robux）の 見た目
	{ Id = "gold", Name = "ゴールド", Price = 0, Pass = "vip", Colors = { rgb(255, 245, 170), rgb(255, 200, 40), rgb(200, 130, 20) }, Style = "orbit", Order = -3 },
	{ Id = "neon", Name = "ネオン", Price = 0, Pass = "auras", Colors = { rgb(255, 60, 200), rgb(60, 240, 255) }, Style = "bolt", Order = -2 },
	{ Id = "sakura", Name = "さくら", Price = 0, Pass = "auras", Colors = { rgb(255, 200, 230), rgb(255, 130, 190) }, Style = "spark", Order = -1 },
	{ Id = "rainbow", Name = "プリズム", Price = 2500, Colors = { rgb(255, 80, 80), rgb(255, 220, 80), rgb(90, 255, 120), rgb(80, 160, 255), rgb(200, 90, 255) }, Style = "orbit", Order = 7 },
}

-- ％の 数字の きせかえ（HUD と ヒットの 数字。つよさは かわらない）
--  Font … Enum.Font の 名前、Colors … 文字の グラデーション、Heat … ％で 色が かわる（いつもの）
--  Anim … "rainbow" 色が まわる / "flicker" ほのおの ように ゆれる / "pulse" 光が いきを する
export type NumberSkin = { Id: string, Name: string, Price: number, Font: string, Colors: { Color3 }, Stroke: Color3, Thick: number, Order: number, Heat: boolean?, Anim: string?, Pass: string?, Medal: number?, Gacha: boolean?, Season: boolean? }
CosmeticConfig.Numbers = {
	{ Id = "classic", Name = "クラシック", Price = 0, Font = "Bangers", Colors = { rgb(255, 255, 255) }, Stroke = rgb(20, 10, 30), Thick = 3, Heat = true, Order = 0 },
	{ Id = "pop", Name = "ポップ", Price = 300, Font = "LuckiestGuy", Colors = { rgb(255, 250, 140), rgb(255, 150, 30) }, Stroke = rgb(20, 10, 30), Thick = 4, Order = 1 },
	{ Id = "candy", Name = "キャンディ", Price = 500, Font = "FredokaOne", Colors = { rgb(255, 255, 255), rgb(255, 150, 210), rgb(255, 80, 170) }, Stroke = rgb(120, 20, 80), Thick = 3, Order = 2 },
	{ Id = "pixel", Name = "ドット", Price = 700, Font = "Arcade", Colors = { rgb(190, 255, 120), rgb(60, 220, 90) }, Stroke = rgb(10, 50, 20), Thick = 3, Order = 3 },
	{ Id = "graffiti", Name = "らくがき", Price = 900, Font = "PermanentMarker", Colors = { rgb(255, 90, 200), rgb(255, 230, 60) }, Stroke = rgb(20, 10, 30), Thick = 3, Order = 4 },
	{ Id = "neon", Name = "ネオン", Price = 1200, Font = "Michroma", Colors = { rgb(120, 255, 255), rgb(255, 90, 230) }, Stroke = rgb(255, 40, 200), Thick = 2, Anim = "pulse", Order = 5 },
	{ Id = "cyber", Name = "サイバー", Price = 1500, Font = "SciFi", Colors = { rgb(255, 255, 255), rgb(90, 200, 255), rgb(40, 90, 255) }, Stroke = rgb(10, 20, 60), Thick = 3, Order = 6 },
	{ Id = "burning", Name = "バーニング", Price = 2000, Font = "Bangers", Colors = { rgb(255, 235, 90), rgb(255, 100, 20), rgb(190, 0, 0) }, Stroke = rgb(110, 0, 0), Thick = 4, Anim = "flicker", Order = 7 },
	{ Id = "rainbow", Name = "レインボー", Price = 3000, Font = "LuckiestGuy", Colors = { rgb(255, 80, 80), rgb(255, 220, 80), rgb(90, 255, 120), rgb(80, 160, 255), rgb(200, 90, 255) }, Stroke = rgb(20, 10, 30), Thick = 4, Anim = "rainbow", Order = 8 },
	-- ガチャ（時と鬼の門）だけ
	{ Id = "clock", Name = "時計", Price = 0, Gacha = true, Font = "Garamond", Colors = { rgb(255, 255, 255), rgb(150, 240, 255), rgb(60, 180, 230) }, Stroke = rgb(120, 80, 20), Thick = 3, Anim = "pulse", Order = 8.1 },
	{ Id = "brush", Name = "筆", Price = 0, Gacha = true, Font = "PermanentMarker", Colors = { rgb(60, 50, 60), rgb(20, 14, 20) }, Stroke = rgb(255, 245, 225), Thick = 4, Order = 8.2 },
	{ Id = "koban", Name = "小判", Price = 0, Gacha = true, Font = "Fondamento", Colors = { rgb(255, 245, 160), rgb(255, 190, 40), rgb(225, 120, 10) }, Stroke = rgb(130, 15, 20), Thick = 4, Order = 8.3 },
	{ Id = "moon", Name = "月影", Price = 0, Gacha = true, Season = true, Font = "Bangers", Colors = { rgb(255, 255, 255), rgb(226, 240, 255), rgb(150, 190, 240) }, Stroke = rgb(18, 32, 84), Thick = 4, Anim = "pulse", Order = 8.4 },
	-- レイドメダルで こうかん
	{ Id = "crystal", Name = "クリスタル", Price = 0, Medal = 30, Font = "DenkOne", Colors = { rgb(255, 255, 255), rgb(170, 235, 255), rgb(90, 160, 255) }, Stroke = rgb(20, 40, 90), Thick = 3, Anim = "pulse", Order = 9 },
	-- VIP パス
	{ Id = "gold", Name = "ゴールド", Price = 0, Pass = "vip", Font = "Bodoni", Colors = { rgb(255, 250, 200), rgb(255, 205, 60), rgb(190, 120, 20) }, Stroke = rgb(60, 30, 5), Thick = 3, Anim = "pulse", Order = -1 },
}

local numById: { [string]: NumberSkin } = {}
for _, n in CosmeticConfig.Numbers do
	numById[n.Id] = n :: any
end

function CosmeticConfig.number(id: any): NumberSkin?
	if typeof(id) ~= "string" then
		return nil
	end
	return numById[id]
end

local byId: { [string]: Aura } = {}
for _, a in CosmeticConfig.Auras do
	byId[a.Id] = a :: any
end

function CosmeticConfig.aura(id: any): Aura?
	if typeof(id) ~= "string" then
		return nil
	end
	return byId[id]
end

local function seq(colors: { Color3 }): ColorSequence
	if #colors == 1 then
		return ColorSequence.new(colors[1])
	end
	local kps = {}
	for i, c in colors do
		table.insert(kps, ColorSequenceKeypoint.new((i - 1) / (#colors - 1), c))
	end
	return ColorSequence.new(kps)
end

-- キャラに オーラを つける（サーバーで よぶ → みんなに 見える）
function CosmeticConfig.applyAura(char: Model, id: string)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local old = root:FindFirstChild("HA_Aura")
	if old then
		old:Destroy()
	end
	local oldHl = char:FindFirstChild("HA_AuraHL")
	if oldHl then
		oldHl:Destroy()
	end
	local a = byId[id]
	if not a or a.Style == "none" then
		return
	end
	local att = Instance.new("Attachment")
	att.Name = "HA_Aura"
	att.Position = Vector3.new(0, -1.5, 0)
	att.Parent = root
	local em = Instance.new("ParticleEmitter")
	em.Color = seq(a.Colors)
	em.LightEmission = 0.8
	em.LockedToPart = false
	em.ZOffset = -0.5
	if a.Style == "flame" then
		em.Texture = "rbxasset://textures/particles/fire_main.dds"
		em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 0) })
		em.Speed = NumberRange.new(3, 6)
		em.Lifetime = NumberRange.new(0.4, 0.7)
		em.Rate = 40
		em.Acceleration = Vector3.new(0, 8, 0)
		em.SpreadAngle = Vector2.new(25, 25)
	elseif a.Style == "smoke" then
		em.Texture = "rbxasset://textures/particles/smoke_main.dds"
		em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3) })
		em.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
		em.Speed = NumberRange.new(1, 3)
		em.Lifetime = NumberRange.new(0.8, 1.3)
		em.Rate = 18
		em.Acceleration = Vector3.new(0, 4, 0)
		em.SpreadAngle = Vector2.new(60, 60)
	elseif a.Style == "bolt" then
		em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
		em.Speed = NumberRange.new(8, 14)
		em.Lifetime = NumberRange.new(0.15, 0.3)
		em.Rate = 50
		em.SpreadAngle = Vector2.new(180, 180)
		em.LightEmission = 1
	elseif a.Style == "gear" then
		em.Texture = a.Texture or ""
		em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.25, 0.85), NumberSequenceKeypoint.new(1, 0.5) })
		em.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.1), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) })
		em.Color = ColorSequence.new(Color3.new(1, 1, 1)) -- 絵の 色の まま
		em.LightEmission = 0.15
		em.Speed = NumberRange.new(1.5, 3)
		em.Lifetime = NumberRange.new(1, 1.6)
		em.Rate = 7
		em.Rotation = NumberRange.new(0, 360)
		em.RotSpeed = NumberRange.new(90, 160)
		em.SpreadAngle = Vector2.new(70, 70)
		em.Acceleration = Vector3.new(0, 2.5, 0)
	elseif a.Style == "orbit" then
		em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0.2) })
		em.Speed = NumberRange.new(2, 4)
		em.Lifetime = NumberRange.new(0.8, 1.2)
		em.Rate = 35
		em.RotSpeed = NumberRange.new(-180, 180)
		em.SpreadAngle = Vector2.new(180, 180)
		em.Acceleration = Vector3.new(0, 3, 0)
	else
		em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
		em.Speed = NumberRange.new(2, 5)
		em.Lifetime = NumberRange.new(0.5, 0.9)
		em.Rate = 30
		em.SpreadAngle = Vector2.new(180, 180)
		em.Acceleration = Vector3.new(0, 4, 0)
	end
	-- めだつように：量と 大きさを ふやす
	em.Rate *= 1.8
	local sz = em.Size.Keypoints
	local big = {}
	for _, kp in sz do
		table.insert(big, NumberSequenceKeypoint.new(kp.Time, kp.Value * 1.05))
	end
	em.Size = NumberSequence.new(big)
	em.Parent = att
	-- 足もとから 立ちのぼる 光の つぶ（どの オーラにも）
	local glow = Instance.new("ParticleEmitter")
	glow.Name = "Glow"
	glow.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	glow.Color = seq(a.Colors)
	glow.LightEmission = 0.6
	glow.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	glow.Speed = NumberRange.new(4, 7)
	glow.Lifetime = NumberRange.new(0.6, 1)
	glow.Rate = 16
	glow.EmissionDirection = Enum.NormalId.Top
	glow.SpreadAngle = Vector2.new(15, 15)
	glow.Shape = Enum.ParticleEmitterShape.Disc
	glow.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	glow.Parent = att
	att.CFrame = CFrame.new(0, -2.6, 0)
	local light = Instance.new("PointLight")
	light.Color = a.Colors[1]
	light.Range = 10
	light.Brightness = 0.7
	light.Parent = att
	-- からだの ふちを オーラの 色で 光らせる（色の 近い ミュータントでも わかる）
	local hl = Instance.new("Highlight")
	hl.Name = "HA_AuraHL"
	hl.FillTransparency = 1
	hl.OutlineColor = a.Colors[#a.Colors > 1 and 1 or 1]
	hl.OutlineTransparency = 0.15
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = char
end

return CosmeticConfig
