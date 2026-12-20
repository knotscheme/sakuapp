--!strict
-- そうびのキラキラ。レア度が高いほど はなやかに（遠くからでも わかるように）。
--   ノーマル     ：小さなキラキラ
--   レア         ：キラキラ多め＋ほんのり光る
--   スーパーレア ：たくさんのキラキラ＋光の玉＋足もとに 光の輪
--   ウルトラレア ：虹色のキラキラ＋大きな星のきらめき＋虹の光＋足もとから 虹のオーラ＋ふちどり
-- 虹色に変わるものには "PP_Rainbow" タグ（クライアントが毎フレーム色をかえる）。
local CollectionService = game:GetService("CollectionService")

local Bling = {}

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 180)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 200, 90)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(130, 235, 170)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(120, 200, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 140, 255)),
})
Bling.RAINBOW_TAG = "PP_Rainbow"
Bling.NAME = "PP_Bling"

local RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4 }

local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
	local pe = Instance.new("ParticleEmitter")
	pe.Name = Bling.NAME
	pe.Texture = SPARKLE
	pe.LightEmission = 1
	pe.LightInfluence = 0
	for k, v in props do
		(pe :: any)[k] = v
	end
	pe.Parent = parent
	return pe
end

local function sizeSeq(a: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(0.5, a * 0.8), NumberSequenceKeypoint.new(1, 0) })
end

-- model: ステッキ（PrimaryPart あり）。root: キャラの HumanoidRootPart（足もとのオーラ用。なければ省く）
-- firstPerson: 一人称の手元用（量をひかえめ）
-- stars: かぶりで ふえた★（0〜5）。金色の キラキラが ふえるだけ
function Bling.apply(model: Model, rarity: string, colors: { Color3 }?, root: BasePart?, firstPerson: boolean?, stars: number?)
	local pp = model.PrimaryPart
	if not pp then
		return
	end
	local r = RANK[rarity] or 1
	local c1 = colors and colors[1] or Color3.fromRGB(255, 180, 220)
	local c2 = colors and colors[2] or Color3.new(1, 1, 1)
	local mul = firstPerson and 0.4 or 1
	-- ステッキの先っぽ
	local cf, size = model:GetBoundingBox()
	local tip = Instance.new("Attachment")
	tip.Name = Bling.NAME
	tip.Parent = pp
	tip.WorldPosition = (cf * CFrame.new(0, size.Y * 0.38, 0)).Position
	local body = Instance.new("Attachment")
	body.Name = Bling.NAME
	body.Parent = pp
	body.WorldPosition = cf.Position

	local col = r == 4 and RAINBOW or ColorSequence.new(c1, c2)
	-- 1) キラキラ（全レア）
	emitter(tip, {
		Rate = ({ 4, 10, 20, 32 })[r] * mul,
		Lifetime = NumberRange.new(0.5, 1.1),
		Speed = NumberRange.new(0.6, 2.2),
		SpreadAngle = Vector2.new(180, 180),
		Size = sizeSeq(({ 0.3, 0.42, 0.55, 0.7 })[r] * (firstPerson and 0.5 or 1)),
		Color = col,
		Drag = 2,
	})
	local st = math.clamp(stars or 0, 0, 5)
	if st > 0 then
		-- ★アップ：金色の 小さな星が くるくる
		emitter(body, {
			Rate = st * 3 * mul,
			Lifetime = NumberRange.new(0.8, 1.4),
			Speed = NumberRange.new(1, 2.5),
			SpreadAngle = Vector2.new(180, 180),
			RotSpeed = NumberRange.new(-90, 90),
			Size = sizeSeq((0.25 + st * 0.05) * (firstPerson and 0.5 or 1)),
			Color = st >= 5 and RAINBOW or ColorSequence.new(Color3.fromRGB(255, 225, 110), Color3.fromRGB(255, 255, 220)),
			Drag = 3,
		})
		if st >= 5 and r < 2 then
			local gl = Instance.new("PointLight")
			gl.Name = Bling.NAME
			gl.Color = Color3.fromRGB(255, 220, 120)
			gl.Brightness = 1.5
			gl.Range = 7 * (firstPerson and 0.6 or 1)
			gl.Shadows = false
			gl.Parent = tip
		end
	end
	if r >= 2 then
		-- 2) ほんのり光る
		local light = Instance.new("PointLight")
		light.Name = Bling.NAME
		light.Color = c1
		light.Brightness = ({ 0, 1.2, 2, 3 })[r]
		light.Range = ({ 0, 6, 8, 11 })[r] * (firstPerson and 0.6 or 1)
		light.Shadows = false
		light.Parent = tip
		if r == 4 then
			CollectionService:AddTag(light, Bling.RAINBOW_TAG)
		end
	end
	if r >= 3 then
		-- 3) ふわふわ ただよう 光の玉
		emitter(body, {
			Rate = (r == 4 and 8 or 5) * mul,
			Lifetime = NumberRange.new(1.2, 2),
			Speed = NumberRange.new(0.3, 0.8),
			SpreadAngle = Vector2.new(180, 180),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, (firstPerson and 0.25 or 0.45)), NumberSequenceKeypoint.new(1, 0) }),
			Transparency = NumberSequence.new(0.2),
			Color = col,
			Acceleration = Vector3.new(0, 0.6, 0),
		})
	end
	if r == 4 then
		-- 4) ときどき 大きな星が キラーン
		emitter(tip, {
			Rate = 2.5 * mul,
			Lifetime = NumberRange.new(0.25, 0.4),
			Speed = NumberRange.new(0, 0),
			Rotation = NumberRange.new(0, 45),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, firstPerson and 0.9 or 1.8), NumberSequenceKeypoint.new(1, 0) }),
			Color = ColorSequence.new(Color3.new(1, 1, 1)),
		})
		-- 5) ふちどり（虹色にかわる）
		if not firstPerson then
			local hl = Instance.new("Highlight")
			hl.Name = Bling.NAME
			hl.FillTransparency = 0.75
			hl.FillColor = Color3.new(1, 1, 1)
			hl.OutlineColor = Color3.fromRGB(255, 220, 120)
			hl.OutlineTransparency = 0.1
			hl.DepthMode = Enum.HighlightDepthMode.Occluded
			hl.Adornee = model
			hl.Parent = model
			CollectionService:AddTag(hl, Bling.RAINBOW_TAG)
		end
	end
	-- 6) 足もとのオーラ（スーパーレア以上・キャラだけ）
	if root and r >= 3 then
		Bling.aura(root, rarity, c1)
	end
end

function Bling.aura(root: BasePart, rarity: string, c1: Color3)
	Bling.clearAura(root)
	local r = RANK[rarity] or 1
	if r < 3 then
		return
	end
	local feet = Instance.new("Attachment")
	feet.Name = "PP_Aura"
	feet.Position = Vector3.new(0, -2.8, 0)
	feet.Parent = root
	-- 足もとから ふわっと のぼる光
	emitter(feet, {
		Rate = r == 4 and 26 or 12,
		Lifetime = NumberRange.new(0.9, 1.4),
		Speed = NumberRange.new(1.2, 2.4),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(8, 8),
		Shape = Enum.ParticleEmitterShape.Cylinder,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
		Size = sizeSeq(r == 4 and 0.5 or 0.38),
		Color = r == 4 and RAINBOW or ColorSequence.new(c1),
	}).Name = "PP_Aura"
	-- 地面の 光の輪
	local ring = emitter(feet, {
		Rate = r == 4 and 2 or 1.2,
		Lifetime = NumberRange.new(1.2, 1.2),
		Speed = NumberRange.new(0, 0),
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Top,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, r == 4 and 5 or 4) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }),
		Texture = "rbxasset://textures/particles/explosion01_core_main.dds",
		Color = r == 4 and RAINBOW or ColorSequence.new(c1),
	})
	ring.Name = "PP_Aura"
	-- 切りかえで 消せるよう、名前でまとめる
	ring.Parent = feet
end

function Bling.clearAura(root: BasePart)
	for _, c in root:GetChildren() do
		if c.Name == "PP_Aura" then
			c:Destroy()
		end
	end
end

return Bling
