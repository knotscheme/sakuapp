--!strict
-- 画面の表示。余白を広く取り、数字はなるべく出さない
local Players, Tween, UIS = game:GetService("Players"), game:GetService("TweenService"), game:GetService("UserInputService")
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.ZIndexBehavior = "Magagari", false, true, Enum.ZIndexBehavior.Sibling
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local full = Instance.new("ScreenGui") -- 幕や縁の暗さは、画面の丸みや切り欠きまで覆う
full.Name, full.ResetOnSpawn, full.ScreenInsets, full.DisplayOrder, full.ZIndexBehavior = "MagagariFull", false, Enum.ScreenInsets.None, -1, Enum.ZIndexBehavior.Sibling
full.Parent = gui.Parent
local Hud = { gui = gui, press = {} :: { [string]: (boolean) -> () } }
local PAPER, INK, RED, GOLD = Color3.fromRGB(226, 221, 208), Color3.fromRGB(14, 14, 16), Color3.fromRGB(150, 34, 26), Color3.fromRGB(205, 164, 92)
local FONT = Font.new("rbxasset://fonts/families/SourceSansPro.json", Enum.FontWeight.SemiBold)
local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class) :: any
	for k, v in props do o[k] = v end
	o.Parent = parent or gui
	return o
end
local function text(props: { [string]: any }, parent: Instance?): TextLabel
	local o = make("TextLabel", { BackgroundTransparency = 1, FontFace = FONT, TextColor3 = PAPER, TextSize = 18, TextStrokeTransparency = 0.6, TextStrokeColor3 = INK }, parent)
	for k, v in props do o[k] = v end
	return o
end
local function bar(size: UDim2, pos: UDim2, anchor: Vector2, color: Color3, parent: Instance?): (Frame, Frame, Frame)
	local b = make("Frame", { Size = size, Position = pos, AnchorPoint = anchor, BackgroundColor3 = INK, BackgroundTransparency = 0.35, BorderSizePixel = 0 }, parent)
	make("UIStroke", { Color = PAPER, Transparency = 0.72, Thickness = 1 }, b)
	local g = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(196, 176, 140), BackgroundTransparency = 0.3, BorderSizePixel = 0 }, b) -- 減った分が遅れて縮む
	local f = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BorderSizePixel = 0 }, b)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 150)) }, f)
	return b, f, g
end
local function set(f: Frame, g: Frame, v: number)
	v = math.clamp(v, 0, 1)
	Tween:Create(f, TweenInfo.new(0.10), { Size = UDim2.fromScale(v, 1) }):Play()
	Tween:Create(g, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.35), { Size = UDim2.fromScale(v, 1) }):Play()
end
local touch = UIS.TouchEnabled and not UIS.MouseEnabled
Hud.touch = touch

-- 自分
local me = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0.28, 40, 0, 60), Position = UDim2.new(0, 28, 0, touch and 70 or 66) })
local _, hpF, hpG = bar(UDim2.new(1, 0, 0, 12), UDim2.new(), Vector2.zero, Color3.fromRGB(176, 58, 44), me)
local jin = {}
for i = 1, 3 do
	local b, f = bar(UDim2.new(0.2, 0, 0, 5), UDim2.new(0.215 * (i - 1), 0, 0, 20), Vector2.zero, GOLD, me)
	b.Name, jin[i] = "Jinki", f
end
local drink = text({ Position = UDim2.new(0.68, 0, 0, 14), Size = UDim2.new(0.32, 0, 0, 18), TextXAlignment = Enum.TextXAlignment.Right, TextSize = 15 }, me)
local lifeText = text({ Position = UDim2.new(0, 0, 0, 32), Size = UDim2.new(1, 0, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 14, TextTransparency = 0.25 }, me)
function Hud.me(hp: number, jinki: number, drinks: number)
	set(hpF, hpG, hp / 100)
	for i = 1, 3 do jin[i].Size = UDim2.fromScale(math.clamp(jinki / 100 - (i - 1), 0, 1), 1) end
	drink.Text = "竹筒の水 " .. drinks
end
-- ボス
local bf = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.new(0.52, 0, 0, 50), Position = UDim2.new(0.5, 0, 1, touch and -14 or -34), Visible = false })
text({ Text = "赤鬼", Size = UDim2.new(1, 0, 0, 24), TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left }, bf)
local _, bhF, bhG = bar(UDim2.new(1, 0, 0, 10), UDim2.new(0, 0, 0, 27), Vector2.zero, RED, bf)
local pb, ppF = bar(UDim2.new(1, 0, 0, 4), UDim2.new(0.5, 0, 0, 41), Vector2.new(0.5, 0), GOLD, bf)
ppF.AnchorPoint, ppF.Position = Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0)
pb.BackgroundTransparency = 0.6
function Hud.boss(vis: boolean, hp: number, max: number, posture: number, lives: number)
	bf.Visible = vis
	set(bhF, bhG, hp / math.max(1, max))
	ppF.Size = UDim2.fromScale(math.clamp(posture / 100, 0, 1), 1)
	ppF.BackgroundColor3 = posture > 75 and Color3.fromRGB(240, 120, 50) or GOLD
	lifeText.Text = lives > 1 and ("あと" .. (lives - 1) .. "回まで倒れてよい") or "次に倒れたら終わり"
	lifeText.Visible = vis
end
-- 大きな文字と、下の案内
local big = text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.new(0.9, 0, 0, 90), TextSize = 58, TextTransparency = 1, TextStrokeTransparency = 1 })
local sub = text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.36, 54), Size = UDim2.new(0.9, 0, 0, 30), TextSize = 20, TextTransparency = 1, TextStrokeTransparency = 1 })
local bigId = 0
function Hud.title(a: string, b: string, sec: number)
	bigId += 1
	local id = bigId
	big.Text, sub.Text = a, b
	for _, o in { big, sub } do Tween:Create(o, TweenInfo.new(0.7), { TextTransparency = 0, TextStrokeTransparency = 0.7 }):Play() end
	task.delay(sec, function()
		if bigId ~= id then return end
		for _, o in { big, sub } do Tween:Create(o, TweenInfo.new(1), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play() end
	end)
end
local tip = text({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, touch and -84 or -104), Size = UDim2.new(0.9, 0, 0, 46), TextSize = 19, TextWrapped = true, Text = "" })
function Hud.tip(s: string) tip.Text = s end
-- 幕と、縁の暗さ・赤み
local veil = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0, ZIndex = 50, BorderSizePixel = 0 }, full)
-- 準備中の進み具合と誤りは、ロード画面（first/Loading）へ渡す
local cover = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Loading", 10)
local ready = false
function Hud.loading(v: number, s: string) if cover and not ready then cover:SetAttribute("V", v); cover:SetAttribute("Text", s) end end
function Hud.fault(m: string) if cover and not ready then cover:SetAttribute("Err", m) end end
function Hud.veil(v: number, sec: number)
	if cover and not ready then cover:SetAttribute("V", 1); cover:SetAttribute("Done", true) end
	ready = true
	Tween:Create(veil, TweenInfo.new(sec), { BackgroundTransparency = v }):Play()
end
local edges = {}
for i, r in { 0, 90, 180, 270 } do
	local side = r % 180 == 0
	local f = make("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, BackgroundTransparency = 0, Size = side and UDim2.fromScale(0.34, 1) or UDim2.fromScale(1, 0.36), AnchorPoint = Vector2.new(r == 180 and 1 or 0, r == 270 and 1 or 0), Position = UDim2.fromScale(r == 180 and 1 or 0, r == 270 and 1 or 0), ZIndex = 0 }, full)
	make("UIGradient", { Rotation = r, Color = ColorSequence.new(Color3.new(0, 0, 0)), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.35, 0.8), NumberSequenceKeypoint.new(0.7, 0.95), NumberSequenceKeypoint.new(1, 1) }) }, f)
	edges[i] = f
end
local flash = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = RED, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1 }, full)
function Hud.flash(c: Color3?, a: number)
	flash.BackgroundColor3, flash.BackgroundTransparency = c or RED, a
	Tween:Create(flash, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()
end
-- 狙いの印
local mark = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(7, 7), Rotation = 45, BackgroundColor3 = PAPER, BackgroundTransparency = 0.25, BorderSizePixel = 0, Visible = false })
make("UIStroke", { Color = INK, Thickness = 1.5, Transparency = 0.3 }, mark)
function Hud.mark(p: Vector2?) mark.Visible = p ~= nil; if p then mark.Position = UDim2.fromOffset(p.X, p.Y) end end
-- スマホのボタン
if touch then
	for _, b in { { "attack", "斬る", 92, -76, -86 }, { "heavy", "溜め", 62, -168, -58 }, { "parry", "見切り", 72, -154, -140 }, { "dodge", "避け", 62, -70, -180 }, { "drink", "水", 46, -232, -40 }, { "lock", "注視", 46, -148, -214 } } do
		local o = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(b[3], b[3]), Position = UDim2.new(1, b[4] :: number, 1, b[5] :: number), BackgroundColor3 = INK, BackgroundTransparency = 0.45, Text = b[2], TextColor3 = PAPER, FontFace = FONT, TextSize = (b[3] :: number) > 60 and 18 or 14, AutoButtonColor = false })
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, o)
		make("UIStroke", { Color = PAPER, Transparency = 0.55, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
		o.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then o.BackgroundTransparency = 0.15; if Hud.press[b[1] :: string] then Hud.press[b[1] :: string](true) end end end)
		o.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then o.BackgroundTransparency = 0.45; if Hud.press[b[1] :: string] then Hud.press[b[1] :: string](false) end end end)
	end
end
-- 結果
local res = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.58), Size = UDim2.new(0, 360, 0, 170), BackgroundTransparency = 1, Visible = false })
make("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center }, res)
function Hud.result(list: any?)
	for _, o in res:GetChildren() do if o:IsA("TextLabel") then o:Destroy() end end
	res.Visible = list ~= nil
	if list then for _, d in list do text({ Text = d[1] .. "　×" .. d[2], Size = UDim2.new(1, 0, 0, 26), TextSize = 20 }, res) end end
end
return Hud
