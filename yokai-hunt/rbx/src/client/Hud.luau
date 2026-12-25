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
-- 奥義の気
local gb, gf = bar(UDim2.new(1, 0, 0, 9), UDim2.new(0, 0, 0, 18), Vector2.zero, GOLD, me)
local gLabel = text({ Position = UDim2.new(0, 0, 0, 29), Size = UDim2.new(0.66, 0, 0, 20), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 15 }, me)
local drink = text({ Position = UDim2.new(0.6, 0, 0, 29), Size = UDim2.new(0.4, 0, 0, 20), TextXAlignment = Enum.TextXAlignment.Right, TextSize = 15 }, me)
local lifeText = text({ Position = UDim2.new(0, 0, 0, 48), Size = UDim2.new(1, 0, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 14, TextTransparency = 0.25 }, me)
function Hud.me(hp: number, drinks: number)
	set(hpF, hpG, hp / 100)
	drink.Text = "水 " .. drinks
end
-- v: 0〜1, mode: "fill"=溜め中 "ready"=満ちた "on"=無双中
local gauge = ""
function Hud.gauge(v: number, mode: string)
	gf.Size = UDim2.fromScale(math.clamp(v, 0, 1), 1)
	local blink = 0.5 + 0.5 * math.sin(os.clock() * 9)
	gf.BackgroundColor3 = mode == "on" and Color3.fromRGB(255, 84, 50) or mode == "ready" and GOLD:Lerp(Color3.new(1, 1, 1), blink * 0.8) or GOLD
	if gauge ~= mode then
		gauge = mode
		gLabel.Text = mode == "on" and "無双　もう一度押すと奥義" or mode == "ready" and (Hud.touch and "無双 解放できる！" or "E　無双 解放！") or "無双の気"
	end
	if Hud.pad and Hud.pad.musou then
		local b = Hud.pad.musou
		b.o.BackgroundColor3 = mode == "on" and Color3.fromRGB(190, 40, 20) or mode == "ready" and Color3.fromRGB(150, 100, 20) or INK
		b.o.TextTransparency = mode == "fill" and 0.6 or 0
		b.sub.Text = mode == "on" and "奥義" or mode == "ready" and "解放！" or math.floor(v * 100) .. "%"
		b.ring.Thickness = mode == "fill" and 1.5 or 2.5 + blink * 3
		b.ring.Color = mode == "fill" and PAPER or GOLD
		b.ring.Transparency = mode == "fill" and 0.6 or 0
	end
end
-- ボス
local bf = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.new(0.52, 0, 0, 50), Position = UDim2.new(0.5, 0, 1, touch and -14 or -34), Visible = false })
local bossName = text({ Text = "赤鬼", Size = UDim2.new(1, 0, 0, 24), TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left }, bf)
local _, bhF, bhG = bar(UDim2.new(1, 0, 0, 10), UDim2.new(0, 0, 0, 27), Vector2.zero, RED, bf)
local pb, ppF = bar(UDim2.new(1, 0, 0, 4), UDim2.new(0.5, 0, 0, 41), Vector2.new(0.5, 0), GOLD, bf)
ppF.AnchorPoint, ppF.Position = Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0)
pb.BackgroundTransparency = 0.6
function Hud.boss(vis: boolean, hp: number, max: number, posture: number, lives: number, name: string?)
	bossName.Text = name or "赤鬼"
	pb.Visible = name == nil
	bf.Visible = vis
	set(bhF, bhG, hp / math.max(1, max))
	ppF.Size = UDim2.fromScale(math.clamp(posture / 100, 0, 1), 1)
	ppF.BackgroundColor3 = posture > 75 and Color3.fromRGB(240, 120, 50) or GOLD
	lifeText.Text = lives > 1 and ("あと" .. (lives - 1) .. "回まで倒れてよい") or "次に倒れたら終わり"
	lifeText.Visible = vis and name == nil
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
-- 語り：下に一行ずつ出す
local line = text({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, touch and -34 or -60), Size = UDim2.new(touch and 0.5 or 0.7, 0, 0, 60), TextSize = 21, TextWrapped = true, TextTransparency = 1, TextStrokeTransparency = 1, TextYAlignment = Enum.TextYAlignment.Bottom })
local sayId = 0
function Hud.say(list: { string })
	sayId += 1
	local id = sayId
	task.spawn(function()
		for _, s in list do
			if sayId ~= id then return end
			line.Text = s
			Tween:Create(line, TweenInfo.new(0.5), { TextTransparency = 0, TextStrokeTransparency = 0.4 }):Play()
			task.wait(1.8 + (utf8.len(s) or 20) * 0.11)
			if sayId ~= id then return end
			Tween:Create(line, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			task.wait(0.5)
		end
	end)
end
-- 拾った紙。どこかを押すと閉じる
local paper = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.new(0, 420, 0, 230), BackgroundColor3 = Color3.fromRGB(214, 203, 176), BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 20, Rotation = -1.2 })
make("UIGradient", { Rotation = 100, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(196, 184, 160)) }, paper)
local pBody = text({ Position = UDim2.fromScale(0.08, 0.08), Size = UDim2.fromScale(0.84, 0.56), TextSize = 27, TextWrapped = true, TextColor3 = Color3.fromRGB(38, 32, 28), TextStrokeTransparency = 1, ZIndex = 21 }, paper)
local pNote = text({ Position = UDim2.fromScale(0.08, 0.66), Size = UDim2.fromScale(0.84, 0.26), TextSize = 15, TextWrapped = true, TextColor3 = Color3.fromRGB(92, 78, 64), TextStrokeTransparency = 1, ZIndex = 21 }, paper)
paper.Activated:Connect(function() paper.Visible = false end)
function Hud.paper(a: string?, b: string?) paper.Visible = a ~= nil; pBody.Text, pNote.Text = a or "", b or "" end
function Hud.reading(): boolean return paper.Visible end
-- 近くの物を調べるボタン
local act = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.64), Size = UDim2.fromOffset(190, 48), BackgroundColor3 = INK, BackgroundTransparency = 0.25, BorderSizePixel = 0, TextColor3 = PAPER, FontFace = FONT, TextSize = 20, AutoButtonColor = false, Visible = false })
make("UICorner", { CornerRadius = UDim.new(0, 8) }, act)
make("UIStroke", { Color = GOLD, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, act)
act.Activated:Connect(function() if Hud.press.look then Hud.press.look(true) end end)
function Hud.look(s: string?) act.Visible = s ~= nil and not paper.Visible; if s then act.Text = (touch and "" or "[ Q ]  ") .. s end end
-- 狙いの印
local mark = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(7, 7), Rotation = 45, BackgroundColor3 = PAPER, BackgroundTransparency = 0.25, BorderSizePixel = 0, Visible = false })
make("UIStroke", { Color = INK, Thickness = 1.5, Transparency = 0.3 }, mark)
function Hud.mark(p: Vector2?) mark.Visible = p ~= nil; if p then mark.Position = UDim2.fromOffset(p.X, p.Y) end end
-- スマホのボタン：主な四つ（斬る・避け・見切り・無双）と、水
if touch then
	Hud.pad = {}
	for _, b in { { "attack", "斬る", "長押しで溜め斬り", 112, -84, -96 }, { "dodge", "避け", "赤く光ったら", 82, -200, -64 }, { "parry", "見切り", "金に光ったら", 86, -192, -164 }, { "musou", "無双", "0%", 82, -86, -214 }, { "drink", "水", "回復", 54, -290, -48 } } do
		local size = b[4] :: number
		local o = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size), Position = UDim2.new(1, b[5] :: number, 1, b[6] :: number), BackgroundColor3 = INK, BackgroundTransparency = 0.4, Text = b[2], TextColor3 = PAPER, FontFace = FONT, TextSize = size > 100 and 28 or size > 60 and 21 or 16, AutoButtonColor = false })
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, o)
		local ring = make("UIStroke", { Color = PAPER, Transparency = 0.5, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
		local scale = make("UIScale", { Scale = 1 }, o)
		local sub = text({ Text = b[3], AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.66), Size = UDim2.new(1.3, 0, 0, 14), TextSize = size > 60 and 12 or 10, TextTransparency = 0.1 }, o)
		Hud.pad[b[1] :: string] = { o = o, ring = ring, scale = scale, sub = sub }
		o.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then scale.Scale = 0.9; o.BackgroundTransparency = 0.1; Hud.press[b[1] :: string](true) end end)
		o.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then scale.Scale = 1; o.BackgroundTransparency = 0.4; Hud.press[b[1] :: string](false) end end)
	end
end
-- 敵の攻撃の合図。金=見切れる、赤=避ける
local cue = text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.24), Size = UDim2.new(0.8, 0, 0, 44), TextSize = 32, Visible = false, TextStrokeTransparency = 0.2 })
local cued: string? = nil
function Hud.cue(kind: string?)
	if kind == cued then return end
	if Hud.pad and cued and Hud.pad[cued] then local b = Hud.pad[cued]; b.ring.Color, b.ring.Thickness, b.ring.Transparency, b.scale.Scale = PAPER, 1.5, 0.5, 1 end
	cued = kind
	cue.Visible = kind ~= nil
	if not kind then return end
	local c = kind == "parry" and Color3.fromRGB(255, 206, 96) or Color3.fromRGB(255, 82, 60)
	cue.Text, cue.TextColor3 = (kind == "parry" and "見切れ！" or "避けろ！") .. (touch and "" or kind == "parry" and "  [ F ]" or "  [ Space ]"), c
	if Hud.pad and Hud.pad[kind] then local b = Hud.pad[kind]; b.ring.Color, b.ring.Thickness, b.ring.Transparency, b.scale.Scale = c, 6, 0, 1.18 end
end
-- 続けて当てた数
local combo = text({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -40, 0.24, 0), Size = UDim2.fromOffset(200, 60), TextXAlignment = Enum.TextXAlignment.Right, TextSize = 40, TextTransparency = 1, TextStrokeTransparency = 1 })
local comboScale = make("UIScale", { Scale = 1 }, combo)
local comboN, comboT = 0, 0
function Hud.combo(big: boolean?)
	comboN = os.clock() - comboT > 2.6 and 1 or comboN + 1
	comboT = os.clock()
	if comboN < 2 then return end
	combo.Text, combo.TextTransparency, combo.TextStrokeTransparency = comboN .. " 連", 0, 0.5
	combo.TextColor3 = comboN >= 20 and Color3.fromRGB(255, 110, 70) or comboN >= 10 and GOLD or PAPER
	comboScale.Scale = big and 1.6 or 1.3
	Tween:Create(comboScale, TweenInfo.new(0.16), { Scale = 1 }):Play()
	local mine = comboT
	task.delay(2.2, function() if mine == comboT then Tween:Create(combo, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play() end end)
end
-- 始まる前の稽古
local guide = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.13, 0), Size = UDim2.new(0, 430, 0, 66), BackgroundColor3 = INK, BackgroundTransparency = 0.3, BorderSizePixel = 0, Visible = false })
make("UICorner", { CornerRadius = UDim.new(0, 6) }, guide)
local gHead = text({ Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 18), TextSize = 14, TextColor3 = GOLD }, guide)
local gBody = text({ Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 32), TextSize = 22 }, guide)
function Hud.guide(head: string?, body: string?) guide.Visible = head ~= nil; gHead.Text, gBody.Text = head or "", body or "" end
-- 結果
local res = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.58), Size = UDim2.new(0, 360, 0, 170), BackgroundTransparency = 1, Visible = false })
make("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center }, res)
function Hud.result(list: any?)
	for _, o in res:GetChildren() do if o:IsA("TextLabel") then o:Destroy() end end
	res.Visible = list ~= nil
	if list then for _, d in list do text({ Text = d[1] .. "　×" .. d[2], Size = UDim2.new(1, 0, 0, 26), TextSize = 20 }, res) end end
end
return Hud
