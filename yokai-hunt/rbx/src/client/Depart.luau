--!strict
-- 狩りへ出る画面：章の景色に、出る妖怪の姿と、手に入る素材を並べる。難しさを選んで、一人か、部屋で発つ
local RS, Players, Run = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local Assets, Stage, Forge, Yokai, C = require(Shared.Assets), require(Shared.Stage), require(Shared.Forge), require(Shared.Yokai), require(Shared.Config)
local Hud, Fx, Ink = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Ink")) :: any
local make, px, pic, at = Hud.make, Hud.px, Hud.pic, Ink.at
local me, img = Players.LocalPlayer, Assets.img :: any
local Depart = { go = nil :: ((string, string, number) -> ())?, chapter = 1, level = 1, foe = nil :: string? }
local W, H, L = 690, 344, 164 -- L: 右の面の左端
local gui = make("ScreenGui", { Name = "Depart", ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false, DisplayOrder = 3, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Hud.gui.Parent)
local root = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Text = "", AutoButtonColor = false, ClipsDescendants = true }, gui)
local bg = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.06, 1.06), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop, ImageColor3 = Color3.fromRGB(176, 176, 172), ZIndex = 1 }, root)
local fogs = {}
for i = 0, 1 do fogs[i + 1] = make("ImageLabel", { AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromScale(1.01, 0.62), BackgroundTransparency = 1, Image = "rbxassetid://" .. img.load_fog, ImageColor3 = Color3.fromRGB(150, 164, 168), ImageTransparency = 0.62, ZIndex = 2 }, root) end
local dark = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(4, 5, 7), BorderSizePixel = 0, ZIndex = 3 }, root)
make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.46), NumberSequenceKeypoint.new(0.4, 0.52), NumberSequenceKeypoint.new(1, 0.22) }) }, dark)
local box = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(W, H), BackgroundTransparency = 1, ZIndex = 4 }, root)
Run.RenderStepped:Connect(function()
	if not gui.Enabled then return end
	local u = os.clock() * 0.012 % 1
	for i, f in fogs do f.Position = UDim2.fromScale(u - i + 1, 1.1) end
end)
local draw: () -> ()
local function open(n: number): boolean return Stage.open(n, me:GetAttribute("Cleared"), me:GetAttribute("Admin")) end
local function seen(k: string): boolean return table.find(string.split(me:GetAttribute("Seen") or "", ","), k) ~= nil end
local function label(s: string, y: number): any return Ink.text({ ruby = false, size = 13, align = 0, pos = at(L, y), color = Ink.GOLD, z = 6 }, box):set(s) end

---------------------------------------------------------------- 左：章
local list = make("ScrollingFrame", { Position = at(0, 40), Size = at(L - 12, H - 40), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = Ink.GOLD, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(), ZIndex = 5 }, box)
local tabs: { any } = {}
local count = math.min(#Stage.ids, Stage.last)
local ALL = {}
for n = 1, count do table.insert(ALL, n) end
if Stage.name[Stage.yo1] then table.insert(ALL, Stage.yo1) end -- 陽子編一章
table.insert(ALL, Stage.raid) -- 催しの討伐は、祭り場の門から開いた時だけ並ぶ
for _, n in ALL do
	local o = make("ImageButton", { Size = at(L - 20, 62), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, AutoButtonColor = false, ScaleType = Enum.ScaleType.Crop, Image = "rbxassetid://" .. (img[Stage.scene[n]] or img.load_yu), ZIndex = 5 }, list)
	local edge = make("UIStroke", { Color = Ink.GOLD, Thickness = 1.5, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	local s = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 6 }, o)
	make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(1, 0.72) }) }, s)
	local a, b = string.match(Stage.name[n][1], "^(.-)　(.+)$")
	Ink.text({ ruby = false, size = 11, align = 0, pos = at(9, 10), color = Ink.GOLD, z = 7 }, o):set(a or "")
	local t = Ink.text({ ruby = false, size = 17, align = 0, pos = at(9, 28), z = 7 }, o):set(b or Stage.name[n][1])
	o.Activated:Connect(function() if Depart.chapter ~= n then Depart.chapter, Depart.foe = n, nil; Fx.sound("paper", nil, 0.4); draw() end end)
	tabs[n] = { o = o, edge = edge, s = s, t = t }
end

---------------------------------------------------------------- 右：章の名、妖怪、素材
local title = Ink.text({ ruby = false, size = 27, font = "b", align = 0, pos = at(L, 0), z = 6 }, box)
local place = Ink.text({ ruby = false, size = 13, align = 0, pos = at(L, 13), color = Ink.DIM, z = 6 }, box)
pic("thin", { Position = at(L, 35), Size = at(W - L, 4), ImageColor3 = Ink.GOLD, ImageTransparency = 0.45, ZIndex = 5 }, box)
label("出る妖怪", 44)
local TOP, HIGH = 62, 118
local cards: { any } = {}
for i = 1, 6 do
	local o = make("TextButton", { Size = at(90, HIGH), BackgroundColor3 = Color3.fromRGB(10, 10, 12), BackgroundTransparency = 0.3, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ClipsDescendants = true, ZIndex = 5 }, box)
	local edge = make("UIStroke", { Color = Ink.GOLD, Thickness = 1.5, Transparency = 0.75, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	local haze = make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "rbxassetid://" .. img.load_fog, ScaleType = Enum.ScaleType.Crop, ZIndex = 5 }, o) -- 後ろに立ちこめる霧
	local f = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -px(20)), Size = UDim2.new(1, -px(6), 1, -px(24)), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 6 }, o)
	local shade = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, px(34)), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 7 }, o)
	make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 0.25), NumberSequenceKeypoint.new(1, 0.1) }) }, shade)
	local t = Ink.text({ ruby = false, size = 13, anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, 0, 1, -px(4)), z = 8 }, o)
	local big = make("Frame", { Position = at(5, 5), Size = at(34, 18), BackgroundColor3 = Ink.RED, BorderSizePixel = 0, ZIndex = 8 }, o)
	Ink.text({ ruby = false, size = 11, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), z = 9 }, big):set("大物")
	local q: any = { o = o, edge = edge, f = f, t = t, big = big, haze = haze }
	o.Activated:Connect(function() Depart.foe = Depart.foe ~= q.kind and q.kind or nil; Fx.sound("paper", nil, 0.35, 1.2); draw() end)
	cards[i] = q
end
label("手に入る素材", 188)
local hint = Ink.text({ ruby = false, size = 11, align = 1, anchor = Vector2.new(1, 0), pos = at(W, 190), color = Ink.DIM, z = 6 }, box)
local COLS, CW = 6, (W - L) / 6
local mats: { any } = {}
for i = 1, 12 do
	local o = make("Frame", { Position = at(L + (i - 1) % COLS * CW, 206 + (i - 1) // COLS * 39), Size = at(CW - 3, 36), BackgroundTransparency = 1, ZIndex = 5 }, box)
	local plate = pic("disc", { Position = at(0, 1), Size = at(34, 34), ImageColor3 = Ink.INK, ImageTransparency = 0.25, ZIndex = 5 }, o)
	local f = make("ImageLabel", { Position = at(1, 2), Size = at(32, 32), BackgroundTransparency = 1, ImageRectSize = Vector2.new(192, 192), ZIndex = 6 }, o)
	local t = Ink.text({ ruby = false, size = 9.6, lead = 1.16, align = 0, wide = CW - 40, pos = at(36, 4), z = 6 }, o)
	local n = Ink.text({ ruby = false, size = 10.5, align = 0, pos = at(37, 21), color = Ink.GOLD, z = 6 }, o)
	mats[i] = { o = o, plate = plate, f = f, t = t, n = n }
end

---------------------------------------------------------------- 下：難しさと、発ち方
local levels: { any } = {}
for i, l in C.level do
	local b = Ink.button("", L + (i - 1) * 84, 292, 80, 50, box, function() Depart.level = i; Fx.sound("paper", nil, 0.35); draw() end)
	b.name = Ink.text({ ruby = false, size = 19, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.36), z = 6 }, b.o):set(l.name)
	b.line = Ink.text({ ruby = false, size = 9.5, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.72), color = Color3.fromRGB(196, 188, 174), z = 6 }, b.o):set(l.line)
	b.done = Ink.text({ ruby = false, size = 11, anchor = Vector2.new(1, 0), pos = UDim2.new(1, -px(8), 0, px(5)), color = Ink.GOLD, z = 6 }, b.o)
	levels[i] = b
end
local function leave(what: string) if Depart.go then local g = Depart.go; Depart.close(); g(what, Stage.key(Depart.chapter), Depart.level) end end
Ink.button("部屋を作る", W - 262, 292, 116, 50, box, function() leave("make") end, nil, 16)
Ink.button("一人で行く", W - 142, 290, 142, 54, box, function() leave("solo") end, Ink.RED, 20)
Ink.button("閉じる", W - 74, -4, 74, 34, box, function() Depart.close() end, nil, 14)

local function many(n: number): string -- 難しさで増える数。端数は、多い方が出ることもある
	local a, b = math.floor(n), math.ceil(n)
	return "×" .. a .. (b > a and "〜" .. b or "")
end
function draw()
	local n, lv = Depart.chapter, Depart.level
	list.CanvasSize = at(0, count * 68)
	local y = 0
	local raid = n == Stage.raid
	for j = #ALL, 1, -1 do -- 新しい章を、上に
		local i = ALL[j]
		local k, can, on = tabs[i], raid and i == n or not raid and i ~= Stage.raid and open(i), i == n
		k.o.Visible = can
		if not can then continue end
		k.o.Position = at(2, 2 + y * 68); y += 1
		k.edge.Transparency = on and 0.05 or 0.8
		k.s.BackgroundTransparency = on and 0.25 or 0
		k.t:color(on and Ink.GOLD or Ink.PAPER)
	end
	list.CanvasSize = at(0, y * 68)
	bg.Image = "rbxassetid://" .. (img[Stage.scene[n]] or img.load_yu)
	title:set(Stage.name[n][1]); place:set(Stage.name[n][2])
	place.f.Position = at(L + 27 * (utf8.len(Stage.name[n][1]) or 0) + 14, 13)
	-- 妖怪。大物は、幅を広く取り、会うまでは影だけ
	local foes = Stage.foes[n]
	local unit = (W - L - (#foes - 1) * 6) / (#foes + 0.55)
	local x, order, from = L, {}, {}
	for i, k in cards do
		local kind = foes[i]
		k.kind = kind
		k.o.Visible = kind ~= nil
		if not kind then continue end
		local boss, know, on = kind == Stage.boss[n], raid or kind ~= Stage.boss[n] or seen(kind), Depart.foe == kind
		local w = boss and unit * 1.55 or unit
		k.o.Position, k.o.Size = at(x, TOP), at(w, HIGH); x += w + 6
		k.f.Image = "rbxassetid://" .. tostring(img["book_" .. kind] or 0)
		k.f.ImageColor3, k.f.ImageTransparency = know and Color3.new(1, 1, 1) or Color3.new(0, 0, 0), know and 0 or 0.12
		k.haze.ImageColor3, k.haze.ImageTransparency = know and Color3.fromRGB(96, 104, 106) or Color3.fromRGB(150, 160, 162), know and 0.45 or 0.2
		k.t:set(know and Yokai.list[kind].name or "？？？"); k.t:color(on and Ink.GOLD or Ink.PAPER)
		k.big.Visible = boss
		k.edge.Transparency, k.edge.Color = on and 0 or boss and 0.35 or 0.75, on and Ink.GOLD or boss and Ink.RED or Ink.GOLD
		for _, id in Forge.itemOrder do if Forge.drops[kind][id] then from[id] = (from[id] or 0) + 1; if not table.find(order, id) then table.insert(order, id) end end end
	end
	table.sort(order, function(a, b) return (table.find(Forge.itemOrder, a) or 0) + (a == "tama" and 99 or 0) < (table.find(Forge.itemOrder, b) or 0) + (b == "tama" and 99 or 0) end) -- どの妖怪も落とす玉鋼は、終わりに
	for i, k in mats do
		local id = order[i]
		k.o.Visible = id ~= nil
		if not id then continue end
		local s, u, v = Forge.pic(id)
		local got = Depart.foe and Forge.drops[Depart.foe][id]
		local on = not Depart.foe or got ~= nil
		k.f.Image, k.f.ImageRectOffset, k.f.ImageTransparency = "rbxassetid://" .. (img[s] or 0), Vector2.new(u, v), on and 0 or 0.78
		k.plate.ImageTransparency = on and 0.25 or 0.75
		k.t:set(Forge.items[id].name); k.t:show(on and 1 or 0.3)
		k.n:set(got and many(got * C.level[lv].gift) or "")
		local two = k.t.h > px(16)
		k.t.f.Position, k.n.f.Position = at(37, got and (two and -2 or 5) or two and 5 or 11), at(37, two and 23 or 19)
	end
	hint:set(Depart.foe and "一体を祓うごとに" or "妖怪を選ぶと、落とす物が分かる")
	for i, b in levels do
		b.set(true, i == lv and Ink.RED or Ink.INK)
		b.done:set(C.beaten(me:GetAttribute("Cleared"), Stage.key(n), i) and "済" or "")
	end
end
function Depart.open(go: (string, string, number) -> (), first: number?) -- first: 初めに見せる章（催しの討伐、陽子編）
	Depart.go = go
	Depart.foe = nil
	local n = 1
	for i = 1, count do if open(i) then n = i end end -- いちばん新しい章から見せる
	Depart.chapter = first or n
	draw()
	gui.Enabled, Hud.depart = true, true
	Fx.sound("paper", nil, 0.6)
end
function Depart.close() gui.Enabled, Hud.depart = false, false end
-- 数字の鍵：1〜3 難しさ、4 一人で行く、5 部屋を作る、6 閉じる
function Depart.pick(i: number) if levels[i] then Depart.level = i; draw() elseif i == 4 then leave("solo") elseif i == 5 then leave("make") elseif i == 6 then Depart.close() end end
Hud.departPick = Depart.pick
return Depart
