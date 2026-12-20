--!strict
-- ロード画面：背景イラスト＋タイトルロゴ＋ナビの女の子＋進みぐあい。
-- 画像の先読み（ContentProvider）と、ワールドとキャラの準備ができるまで表示して、ふわっと消す。
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
pcall(function()
	ReplicatedFirst:RemoveDefaultLoadingScreen()
end)

local INK = Color3.fromRGB(95, 40, 110)
local PINK = Color3.fromRGB(255, 120, 175)

local function new(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local gui = new("ScreenGui", { Name = "Loading", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 100, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
local bg = new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(250, 220, 238), BorderSizePixel = 0, ScaleType = Enum.ScaleType.Crop, Image = "" }, gui)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(240, 225, 255), Color3.fromRGB(255, 225, 240)) }, bg)
-- 1280×720 基準
local root = new("Frame", { Size = UDim2.fromOffset(1280, 720), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1 }, gui)
local scale = new("UIScale", {}, root)
local function rescale()
	local vp = workspace.CurrentCamera.ViewportSize
	scale.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.35, 2)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
rescale()

local logo = new("ImageLabel", { Size = UDim2.fromOffset(640, 230), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.36, 0), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Image = "" }, root)
local title = new("TextLabel", { Size = UDim2.new(0.62, 0, 0.4, 0), Position = UDim2.new(0.19, 0, 0.23, 0), BackgroundTransparency = 1, Text = "マジカル☆ぽんぽん", Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = PINK, ZIndex = 2 }, logo)
new("UIStroke", { Thickness = 4, Color = Color3.new(1, 1, 1), ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, title)
local logoScale = new("UIScale", { Scale = 0.6 }, logo)
local girl = new("ImageLabel", { Size = UDim2.fromOffset(300, 300), Position = UDim2.new(1, -330, 1, -340), BackgroundTransparency = 1, Image = "", ImageTransparency = 1 }, root)

-- 進みぐあい
local barBox = new("Frame", { Size = UDim2.fromOffset(560, 40), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.7, 0), BackgroundColor3 = Color3.new(1, 1, 1) }, root)
new("UICorner", { CornerRadius = UDim.new(0, 20) }, barBox)
new("UIStroke", { Thickness = 4, Color = INK }, barBox)
local fill = new("Frame", { Size = UDim2.fromScale(0.03, 1), BackgroundColor3 = PINK, BorderSizePixel = 0 }, barBox)
new("UICorner", { CornerRadius = UDim.new(0, 20) }, fill)
new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(255, 150, 200), Color3.fromRGB(255, 215, 90)) }, fill)
local status = new("TextLabel", { Size = UDim2.fromOffset(560, 40), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.7, 48), BackgroundTransparency = 1, Text = "まほうを じゅんびちゅう…", Font = Enum.Font.FredokaOne, TextSize = 28, TextColor3 = INK }, root)
new("UIStroke", { Thickness = 3, Color = Color3.new(1, 1, 1), ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, status)
local tip = new("TextLabel", { Size = UDim2.fromOffset(900, 36), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.7, 96), BackgroundTransparency = 1, Text = "", Font = Enum.Font.FredokaOne, TextSize = 24, TextColor3 = Color3.fromRGB(150, 80, 160) }, root)
new("UIStroke", { Thickness = 2, Color = Color3.new(1, 1, 1), ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, tip)

local TIPS = {
	"💡 あいてを タップすると 魔法が とんでいくよ",
	"💡 ゲージが たまったら おうぎボタンを おしてね",
	"💡 ステッキごとに おうぎが ちがうよ",
	"💡 おへやの かんばんの前で 募集・参加できるよ",
	"💡 ガチャで あつめた ステッキは ロビーで 見せびらかせるよ",
}

local t0 = os.clock()
local done = false
local progress = 0.03
task.spawn(function()
	local i = math.random(1, #TIPS)
	while not done do
		tip.Text = TIPS[i]
		i = i % #TIPS + 1
		for _ = 1, 30 do
			if done then
				break
			end
			task.wait(0.1)
		end
	end
end)
task.spawn(function()
	TweenService:Create(logoScale, TweenInfo.new(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	while not done do
		local t = os.clock() - t0
		logo.Rotation = math.sin(t * 1.6) * 2
		logo.Position = UDim2.new(0.5, 0, 0.36, math.sin(t * 2) * 6)
		girl.Position = UDim2.new(1, -330, 1, -340 + math.abs(math.sin(t * 3)) * -14)
		fill.Size = fill.Size:Lerp(UDim2.fromScale(progress, 1), 0.15)
		task.wait()
	end
end)

-- 画像IDは Shared.Img から
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared", 30)
local Img: any = Shared and require(Shared:WaitForChild("Img")) or {}
if Img.LoadingBg then
	bg.Image = Img.LoadingBg
	for _, g in bg:GetChildren() do
		if g:IsA("UIGradient") then
			g:Destroy()
		end
	end
	bg.BackgroundColor3 = Color3.new(1, 1, 1)
end
logo.Image = Img.Logo or ""
girl.Image = Img.Girl and Img.Girl.Hello or ""
TweenService:Create(girl, TweenInfo.new(0.5), { ImageTransparency = 0 }):Play()
pcall(function()
	ContentProvider:PreloadAsync({ bg, logo, girl })
end)

-- のこりの画像を先読み（ガチャやスタンプが ぱっと出るように）
local list = {}
local function collect(v: any)
	if typeof(v) == "string" and v:find("rbxassetid://") then
		table.insert(list, v)
	elseif typeof(v) == "table" then
		for _, x in v do
			collect(x)
		end
	end
end
collect(Img)
local loaded = 0
local total = #list + 2
local function step()
	loaded += 1
	progress = math.clamp(loaded / total, 0.03, 1) * 0.85
end
for i = 1, #list, 8 do
	local batch = {}
	for j = i, math.min(i + 7, #list) do
		table.insert(batch, list[j])
	end
	pcall(function()
		ContentProvider:PreloadAsync(batch)
	end)
	for _ = 1, #batch do
		step()
	end
end

-- ワールドとキャラの準備
status.Text = "おしろを つくっているよ…"
if not game:IsLoaded() then
	game.Loaded:Wait()
end
step()
local waitStart = os.clock()
while not player.Character and os.clock() - waitStart < 20 do
	task.wait(0.1)
end
local pg = player:WaitForChild("PlayerGui")
pg:WaitForChild("MagicUI", 10)
step()
progress = 1
status.Text = "じゅんび できたよ！"
while os.clock() - t0 < 2.5 do
	task.wait(0.05)
end
task.wait(0.4)
done = true
-- ふわっと消す
local info = TweenInfo.new(0.6)
for _, d in gui:GetDescendants() do
	if d:IsA("ImageLabel") then
		TweenService:Create(d, info, { ImageTransparency = 1, BackgroundTransparency = 1 }):Play()
	elseif d:IsA("TextLabel") then
		TweenService:Create(d, info, { TextTransparency = 1 }):Play()
	elseif d:IsA("Frame") and d.BackgroundTransparency < 1 then
		TweenService:Create(d, info, { BackgroundTransparency = 1 }):Play()
	elseif d:IsA("UIStroke") then
		TweenService:Create(d, info, { Transparency = 1 }):Play()
	end
end
task.wait(0.7)
gui:Destroy()
