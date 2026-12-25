--!strict
-- 無双の切り込み：上下の幕、斜めに走る筆、縦の題字。続く間は、画面の縁に刀の色の筆が揺れる
local RS, Tween = game:GetService("ReplicatedStorage"), game:GetService("TweenService")
local Assets = require(RS:WaitForChild("Shared").Assets)
local Hud, Type = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Type")) :: any
local make, px = Hud.make, Hud.px
local SLASH, HIT = "rbxassetid://" .. tostring((Assets.img :: any).fx_musou or 0), "rbxassetid://" .. tostring((Assets.img :: any).fx_hit or 0)
local Cut = {}
local gui = make("ScreenGui", { Name = "Cut", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 3 }, Hud.gui.Parent)
local back = make("ScreenGui", { Name = "CutEdge", ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false, DisplayOrder = -1 }, Hud.gui.Parent) -- 縁の墨は、ボタンや字の後ろ
local function pic(id: string, x: number, y: number, w: number, h: number, props: any): any
	local o = make("ImageLabel", { BackgroundTransparency = 1, Image = id, ImageRectOffset = Vector2.new(x, y), ImageRectSize = Vector2.new(w, h), AnchorPoint = Vector2.new(0.5, 0.5) }, gui)
	for k, v in props do o[k] = v end
	return o
end
-- 縁の筆：左右と下。無双の間だけ
local edge = {}
for i, q in { { 0, 0.5, 90, 1.0 }, { 1, 0.5, -90, 1.0 }, { 0.5, 1, 0, 1.7 }, { 0.5, 0, 180, 1.7 } } do
	for z = 1, 2 do -- 1=刀の色, 2=その上の墨。色は舌の縁にだけ残る
		local h = px((i < 3 and 118 or 78) * (z == 1 and 1 or 0.88))
		local turn = math.rad(q[3])
		local e = pic(SLASH, 0, 680, 1024, 340, { Position = UDim2.new(q[1], math.floor(math.sin(turn) * h * 0.46), q[2], -math.floor(math.cos(turn) * h * 0.46)), Size = UDim2.fromOffset(px(i < 3 and 470 or 940), h), Rotation = q[3], ImageTransparency = 1, ZIndex = z, Visible = false, Parent = back })
		edge[#edge + 1] = { o = e, z = z, i = i, h = h, w = e.Size.X.Offset }
	end
end
local amount, tint = 0, Color3.new(1, 1, 1)
-- 毎コマ呼ぶ。on: 無双中, left: 残りの割合
function Cut.edge(on: boolean, color: Color3, left: number, dt: number)
	amount += ((on and 1 or 0) - amount) * math.min(1, dt * 5)
	local see = amount > 0.02
	tint = on and color or tint
	for _, e in edge do
		e.o.Visible = see
		if see then
			local w = math.noise(os.clock() * 1.7, e.i * 3.1, e.z * 0.15) -- ゆっくり燃えるように
			e.o.ImageColor3 = e.z == 2 and Color3.fromRGB(8, 6, 8) or tint
			e.o.Size = UDim2.fromOffset(e.w, math.floor(e.h * (1 + 0.28 * w)))
			e.o.ImageTransparency = 1 - amount * (e.z == 2 and 0.9 or 0.8 + 0.2 * w) * (left < 0.2 and 0.55 + 0.45 * math.sin(os.clock() * 11) or 1)
		end
	end
end
local id = 0
-- a: 大きな縦の字（一字ずつ）, b: 左に添える名
local function tall(s: string): string local t = {}; for _, c in utf8.codes(s) do table.insert(t, utf8.char(c)) end; return table.concat(t, "\n") end
local A = Type.new(gui, { size = px(104), font = "b", lead = 1.02, align = 0.5, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.79, 0.5), alpha = 0, z = 6 })
local B = Type.new(gui, { size = px(40), font = "b", lead = 1.12, align = 0.5, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.67, 0.55), alpha = 0, z = 6 })
local bars = {}
for i = 0, 1 do bars[i + 1] = make("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), Size = UDim2.fromScale(1, 0), ZIndex = 5 }, gui) end
local blot = pic(HIT, 0, 512, 512, 512, { Position = UDim2.fromScale(0.77, 0.5), Size = UDim2.fromOffset(px(620), px(620)), ImageColor3 = Color3.fromRGB(6, 5, 7), ImageTransparency = 1, ZIndex = 3 })
local brush = pic(SLASH, 0, 0, 1024, 340, { Position = UDim2.fromScale(0.5, 0.56), Size = UDim2.fromScale(1.35, 0.8), Rotation = -24, ImageTransparency = 1, ZIndex = 2 })
local line = pic(SLASH, 0, 340, 1024, 340, { Position = UDim2.fromScale(0.5, 0.56), Size = UDim2.fromScale(1.35, 0.8), Rotation = -24, ImageTransparency = 1, ZIndex = 3 })
local sweep = {}
for i, o in { brush, line } do sweep[i] = make("UIGradient", { Transparency = NumberSequence.new(1) }, o) end
function Cut.play(a: string, b: string, color: Color3, hold: number, turn: number?)
	id += 1
	local my = id
	A:set(tall(a)); B:set(tall(b)); B:color(color)
	A:show(0); B:show(0)
	blot.Size, blot.ImageTransparency = UDim2.fromOffset(px(260), px(260)), 0.05
	brush.ImageColor3, line.ImageColor3 = Color3.fromRGB(6, 5, 7), color
	brush.Rotation, line.Rotation = turn or -24, turn or -24 -- 刀ごとの、振る向き
	brush.ImageTransparency, line.ImageTransparency = 0.05, 0.1
	brush.Size, line.Size = UDim2.fromScale(1.35, 0.8), UDim2.fromScale(1.35, 0.8)
	Tween:Create(blot, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(px(640), px(640)) }):Play()
	for _, f in bars do Tween:Create(f, TweenInfo.new(0.12), { Size = UDim2.fromScale(1, 0.1) }):Play() end
	A:fade(1, 0.12, 0.08); B:fade(1, 0.3, 0.05)
	task.spawn(function()
		local t = 0
		while t < 0.26 and id == my do -- 筆が画面を斜めに走る
			t += task.wait()
			local h = math.clamp(t / 0.22, 0.02, 0.97)
			local s = h >= 0.97 and NumberSequence.new(0) or NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(h, 0), NumberSequenceKeypoint.new(math.min(0.99, h + 0.02), 1), NumberSequenceKeypoint.new(1, 1) })
			for _, g in sweep do g.Transparency = s end
		end
	end)
	task.delay(hold, function()
		if id ~= my then return end
		A:fade(0, 0.25); B:fade(0, 0.25)
		for _, f in bars do Tween:Create(f, TweenInfo.new(0.2), { Size = UDim2.fromScale(1, 0) }):Play() end
		for _, o in { blot, brush, line } do Tween:Create(o, TweenInfo.new(0.3), { ImageTransparency = 1 }):Play() end
	end)
end
-- 奥義の止め：画面を断つ、一瞬の筆
function Cut.strike(color: Color3, turn: number)
	id += 1
	local my = id
	A:fade(0, 0.05); B:fade(0, 0.05)
	for _, f in bars do f.Size = UDim2.fromScale(1, 0.12) end
	brush.ImageColor3, line.ImageColor3 = Color3.fromRGB(6, 5, 7), color
	brush.Rotation, line.Rotation = turn, turn
	brush.ImageTransparency, line.ImageTransparency, blot.ImageTransparency = 0, 0, 1
	for _, g in sweep do g.Transparency = NumberSequence.new(0) end
	brush.Size, line.Size = UDim2.fromScale(1.7, 1.25), UDim2.fromScale(1.7, 1.1)
	task.delay(0.09, function()
		if id ~= my then return end
		for _, o in { brush, line } do Tween:Create(o, TweenInfo.new(0.34, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 1, Size = UDim2.fromScale(1.9, 0.12) }):Play() end
		for _, f in bars do Tween:Create(f, TweenInfo.new(0.5), { Size = UDim2.fromScale(1, 0) }):Play() end
	end)
end
return Cut
