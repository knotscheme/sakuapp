--!strict
-- ロード画面。いちばん先に端末へ届き、ほかの準備が済むまで出しておく。進み具合は Hud がこの画面の属性に書く
local First, Tween, Run, Content = game:GetService("ReplicatedFirst"), game:GetService("TweenService"), game:GetService("RunService"), game:GetService("ContentProvider")
local me = game:GetService("Players").LocalPlayer
local PAPER, INK, RED = Color3.fromRGB(226, 221, 208), Color3.fromRGB(8, 9, 10), Color3.fromRGB(150, 34, 26)
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.ScreenInsets, gui.DisplayOrder, gui.ZIndexBehavior = "Loading", false, Enum.ScreenInsets.None, 100, Enum.ZIndexBehavior.Sibling
local function make(class: string, props: { [string]: any }, parent: Instance): any
	local o = Instance.new(class) :: any
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function text(props: { [string]: any }): TextLabel
	local o = make("TextLabel", { BackgroundTransparency = 1, TextColor3 = PAPER, FontFace = Font.new("rbxasset://fonts/families/SourceSansPro.json", Enum.FontWeight.SemiBold), ZIndex = 5 }, gui)
	for k, v in props do o[k] = v end
	return o
end
local back = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BorderSizePixel = 0, ZIndex = 1 }, gui)
local art = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.06, 1.06), BackgroundTransparency = 1, ImageTransparency = 1, ImageColor3 = Color3.fromRGB(150, 156, 158), ScaleType = Enum.ScaleType.Crop, ZIndex = 2 }, gui)
local shade = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 3 }, gui) -- 下ほど暗く
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(INK), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(0.45, 0.6), NumberSequenceKeypoint.new(1, 0.05) }) }, shade)
local title = text({ Text = "禍　狩", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.40), Size = UDim2.fromScale(0.8, 0.2), TextScaled = true })
local sub = text({ Text = "M A G A G A R I", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.51), Size = UDim2.fromScale(0.6, 0.04), TextScaled = true, TextTransparency = 0.25 })
local tip = text({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.80), Size = UDim2.new(0.86, 0, 0, 52), TextSize = 19, TextWrapped = true })
local credit = text({ Text = "声　VOICEVOX:東北イタコ　VOICEVOX:玄野武宏　VOICEVOX:雀松朱司", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(0.9, 0, 0, 16), TextSize = 12, TextTransparency = 0.4 })
local bar = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.85), Size = UDim2.new(0.42, 0, 0, 3), BackgroundColor3 = PAPER, BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 5 }, gui)
local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = RED, BorderSizePixel = 0, ZIndex = 6 }, bar)
local state = text({ Text = "霧の中へ……", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.85, 12), Size = UDim2.new(0.9, 0, 0, 20), TextSize = 15, TextTransparency = 0.3 })
gui.Parent = me:WaitForChild("PlayerGui")
First:RemoveDefaultLoadingScreen()

local fading = false
task.spawn(function()
	art.Image = require(First:WaitForChild("Image")) :: string
	pcall(function() Content:PreloadAsync({ art }) end)
	if not fading then Tween:Create(art, TweenInfo.new(1.4), { ImageTransparency = 0 }):Play() end
end)
Tween:Create(art, TweenInfo.new(40, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1.22, 1.22) }):Play() -- ゆっくり奥へ
local TIPS = {
	"金棒が当たる寸前に「見切り」。受け流せば、鬼の体勢が崩れる",
	"突進は、大きな切り株に誘え",
	"横振りは懐へ、叩きつけは横へ",
	"頭を斬り続ければ、角を断てる",
	"離れて息を整え、竹筒の水で傷を癒やせ",
	"膝をついた鬼に、最後の一太刀を。それが祓い",
}
task.spawn(function()
	local i = math.random(#TIPS)
	while gui.Parent and not fading do
		if not gui:GetAttribute("Err") then
			tip.Text, tip.TextTransparency = TIPS[i], 1
			Tween:Create(tip, TweenInfo.new(0.5), { TextTransparency = 0.05 }):Play()
			i = i % #TIPS + 1
		end
		task.wait(4)
	end
end)
local shown, since = 0, os.clock()
while not gui:GetAttribute("Done") do
	local dt = Run.RenderStepped:Wait()
	local want = gui:GetAttribute("V") :: number? or math.min(0.15, (os.clock() - since) * 0.05)
	shown += (want - shown) * math.min(1, dt * 4)
	fill.Size = UDim2.fromScale(shown, 1)
	local e = gui:GetAttribute("Err") :: string?
	if e then tip.Text, tip.TextTransparency, state.Text = e, 0, "準備中に問題が起きました"
	elseif os.clock() - since > 25 then state.Text = "回線が混み合っています。もう少しお待ちください"
	else state.Text = gui:GetAttribute("Text") :: string? or "霧の中へ……" end
end
fading = true
fill.Size = UDim2.fromScale(1, 1)
local t = TweenInfo.new(1.1)
for _, o in { title, sub, tip, state, credit } do Tween:Create(o, t, { TextTransparency = 1 }):Play() end
for _, o in { back, shade, bar, fill } do Tween:Create(o, t, { BackgroundTransparency = 1 }):Play() end
Tween:Create(art, t, { ImageTransparency = 1 }):Play()
task.wait(1.3)
gui:Destroy()
