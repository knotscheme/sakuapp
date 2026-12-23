--!strict
-- お正月の ロビーの かざり（見る人の 画面で つくる。1月1日〜3日 だけ）
--  門松・鏡もち・しめ縄・ちょうちん・大かんばんの 絵の 板と、金の 紙ふぶき。どれも 当たりは ない
local Art = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Art"))

local NewYearDeco = {}

local rgb = Color3.fromRGB

-- 絵の 板（手前＝カメラの ほうを むく）。w＝よこはば、ratio＝絵の よこ÷たて、at＝まん中
local function board(p: Instance, name: string, img: string, w: number, ratio: number, at: Vector3): SurfaceGui
	local o = Instance.new("Part")
	o.Name = name
	o.Anchored = true
	o.CanCollide = false
	o.CanQuery = false
	o.CanTouch = false
	o.CastShadow = false
	o.Transparency = 1
	o.Size = Vector3.new(w, w / ratio, 0.1)
	o.CFrame = CFrame.new(at)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Back
	g.CanvasSize = Vector2.new(900, math.floor(900 / ratio))
	g.LightInfluence = 0
	g.Parent = o
	local i = Instance.new("ImageLabel")
	i.Size = UDim2.fromScale(1, 1)
	i.BackgroundTransparency = 1
	i.Image = img
	i.Parent = g
	o.Parent = p
	return g
end

local function text(g: SurfaceGui, s: string, font: Enum.Font, y: number, h: number, col: Color3)
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(0.62, h)
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, y)
	t.BackgroundTransparency = 1
	t.Font = font
	t.TextScaled = true
	t.AutoLocalize = false
	t.TextColor3 = col
	t.Text = s
	t.ZIndex = 2
	t.Parent = g
	local st = Instance.new("UIStroke")
	st.Thickness = 5
	st.Color = rgb(70, 6, 16)
	st.Parent = t
end

function NewYearDeco.build(center: Vector3, parent: Instance): Folder
	local E = Art.Event
	local f = Instance.new("Folder")
	f.Name = "NewYearDeco"
	-- 下の はしを y に あわせて おく
	local function stand(name: string, img: string, h: number, ratio: number, x: number, z: number)
		board(f, name, img, h * ratio, ratio, center + Vector3.new(x, h / 2 - 0.1, z))
	end
	for _, sx in { -1, 1 } do
		stand("Kadomatsu", E.kado, 11, 669 / 917, sx * 13, -5)
		stand("Kagamimochi", E.kagami, 8.4, 748 / 895, sx * 24.5, -5)
	end
	-- 扉の しめ縄（かんばんと 入口の あいだ）
	for _, x in { -90, -72, -56, -40, 57, 72, 90 } do
		board(f, "Shimenawa", E.shime, 13, 901 / 307, center + Vector3.new(x, 14, -3.6))
	end
	-- ちょうちんの 列（扉の かんばんの 上・おく）
	for _, x in { -88, -58, 63, 93 } do
		board(f, "Lanterns", E.lantern, 29, 966 / 310, center + Vector3.new(x, 29, -13))
	end
	-- 大かんばん（ゲームの かんばんの 前に かさねる）
	local g = board(f, "Board", E.board, 46, 942 / 463, center + Vector3.new(0, 41, -22))
	text(g, "謹賀新年", Enum.Font.GothamBlack, 0.47, 0.27, rgb(255, 224, 120))
	text(g, "HAPPY NEW YEAR", Enum.Font.Bangers, 0.65, 0.11, Color3.new(1, 1, 1))
	-- 金と 赤の 紙ふぶき（少しだけ）
	local src = Instance.new("Part")
	src.Name = "Confetti"
	src.Anchored = true
	src.CanCollide = false
	src.CanQuery = false
	src.CanTouch = false
	src.Transparency = 1
	src.Size = Vector3.new(150, 1, 6)
	src.CFrame = CFrame.new(center + Vector3.new(0, 50, -10))
	for i, col in { rgb(255, 205, 80), rgb(255, 90, 90) } do
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(col)
		e.LightEmission = 0.4
		e.Size = NumberSequence.new(i == 1 and 0.55 or 0.45)
		e.Lifetime = NumberRange.new(9, 12)
		e.Speed = NumberRange.new(3, 5)
		e.EmissionDirection = Enum.NormalId.Bottom
		e.SpreadAngle = Vector2.new(18, 18)
		e.RotSpeed = NumberRange.new(-120, 120)
		e.Rate = 6
		e.Parent = src
	end
	src.Parent = f
	f.Parent = parent
	return f
end

-- 3Dカメラで 回りこんだ とき、立って いる かざりを カメラの ほうへ むける（うすい 板に 見えない）
function NewYearDeco.face(f: Folder, yaw: number)
	for _, p in f:GetChildren() do
		if p:IsA("BasePart") and (p.Name == "Kadomatsu" or p.Name == "Kagamimochi") then
			p.CFrame = CFrame.new(p.Position) * CFrame.Angles(0, yaw, 0)
		end
	end
end

return NewYearDeco
