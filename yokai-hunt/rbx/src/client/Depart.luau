--!strict
-- 狩りへ出る画面：章の景色に、出る妖怪の姿と、手に入る素材を並べる。難しさを選んで、一人か、部屋で発つ
local RS, Players, Run = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local Assets, Stage, Forge, Yokai, C = require(Shared.Assets), require(Shared.Stage), require(Shared.Forge), require(Shared.Yokai), require(Shared.Config)
local Najimi = require(Shared.Najimi) :: any
local Act = RS:WaitForChild("Net"):WaitForChild("Act")
local Hud, Fx, Ink = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Ink")) :: any
local make, px, pic, at = Hud.make, Hud.px, Hud.pic, Ink.at
local me, img = Players.LocalPlayer, Assets.img :: any
local Depart = { jo = nil :: (() -> ())?, go = nil :: ((string, string, number) -> ())?, chapter = 1, level = 1, view = "fit", foe = nil :: string? }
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
if Stage.name[Stage.jo] then table.insert(ALL, Stage.jo) end -- 序章。第一章の下に並ぶ
for n = 1, count do table.insert(ALL, n) end
for _, n in Stage.yoko do if Stage.name[n] then table.insert(ALL, n) end end -- 陽子編
for _, s in Stage.soon do table.insert(ALL, s.n) end -- 予告だけの章。選べるが、発てない
local function isYoko(n: number): boolean local s = Stage.ahead(n); return Stage.isYoko(n) or s ~= nil and s.yoko == true end
local function called(n: number): any local s = Stage.ahead(n); return s and s.name or Stage.name[n] end
local function view(n: number): string local s = Stage.ahead(n); return s and s.scene or Stage.scene[n] end
table.insert(ALL, Stage.raid) -- 催しの討伐は、祭り場の門から開いた時だけ並ぶ
for _, n in ALL do
	local soon = Stage.ahead(n)
	local o = make("ImageButton", { Name = "Chap" .. n, Size = at(L - 20, 62), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, AutoButtonColor = false, ScaleType = Enum.ScaleType.Crop, Image = "rbxassetid://" .. (img[view(n)] or img.load_yu), ZIndex = 5 }, list)
	local edge = make("UIStroke", { Color = Ink.GOLD, Thickness = 1.5, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	local s = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 6 }, o)
	make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(1, 0.72) }) }, s)
	local a, b = string.match(called(n)[1], "^(.-)　(.+)$")
	if n == Stage.jo then a = "序章" end
	if n ~= Stage.raid then a = (isYoko(n) and "およう編　" or "ナナシ編　") .. (a or "") end
	Ink.text({ ruby = false, size = 11, align = 0, pos = at(9, 10), color = Ink.GOLD, z = 7 }, o):set(a or "")
	local t = Ink.text({ ruby = false, size = 17, align = 0, pos = at(9, soon and 23 or 28), z = 7 }, o):set(b or called(n)[1])
	if soon then
		local m = make("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -px(4), 1, -px(2)), Size = at(58, 15), BackgroundColor3 = Ink.RED, BorderSizePixel = 0, ZIndex = 7 }, o)
		Ink.text({ ruby = false, size = 11, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), z = 8 }, m):set(soon.mark)
	end
	o.Activated:Connect(function() if Depart.chapter ~= n then Depart.chapter, Depart.foe = n, nil; Fx.sound("paper", nil, 0.4); draw() end end)
	tabs[n] = { o = o, edge = edge, s = s, t = t }
end

---------------------------------------------------------------- 右：章の名、妖怪、素材
local before = box:GetChildren()
local title = Ink.text({ ruby = false, size = 27, font = "b", align = 0, pos = at(L, 0), z = 6 }, box)
local titleM = Ink.text({ ruby = false, size = 27, align = 0, pos = at(L, 0), z = 6 }, box) -- 予告の題。太い字に無い字があるので、ふつうの字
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
	o.Activated:Connect(function() Depart.foe = Depart.foe ~= q.kind and q.kind or nil; if Depart.foe then Depart.view = "mat" end; Fx.sound("paper", nil, 0.35, 1.2); draw() end)
	cards[i] = q
end
-- 下の段は、二つの見出しで切り替える：主によく効く刀と、手に入る素材
local heads: { any } = {}
for i, q in { { "fit", "効く刀" }, { "mat", "手に入る素材" } } do
	local o = make("TextButton", { Position = at(L + (i - 1) * 84 - 6, 180), Size = at(i == 1 and 78 or 116, 26), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 6 }, box)
	local t = Ink.text({ ruby = false, size = 13, align = 0, pos = at(6, 8), z = 6 }, o):set(q[2])
	local u = make("Frame", { Position = at(6, 23), Size = at(i == 1 and 39 or 78, 1.5), BackgroundColor3 = Ink.GOLD, BorderSizePixel = 0, ZIndex = 6 }, o)
	o.Activated:Connect(function() Depart.view = q[1]; Fx.sound("paper", nil, 0.35); draw() end)
	heads[i] = { o = o, t = t, u = u, k = q[1] }
end
local fits: { any } = {}
for i = 1, 4 do
	local w = (W - L - 18) / 4
	local o = make("TextButton", { Position = at(L + (i - 1) * (w + 6), 210), Size = at(w, 72), BackgroundColor3 = Color3.fromRGB(10, 10, 12), BackgroundTransparency = 0.3, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ClipsDescendants = true, ZIndex = 5 }, box)
	local edge = make("UIStroke", { Color = Ink.GOLD, Thickness = 1.5, Transparency = 0.75, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	local f = make("ImageLabel", { Position = at(2, 0), Size = at(w - 4, 46), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 6 }, o)
	local t = Ink.text({ ruby = false, size = 14, align = 0, anchor = Vector2.new(0, 1), pos = UDim2.new(0, px(7), 1, -px(6)), z = 7 }, o)
	local s = Ink.text({ ruby = false, size = 11, align = 1, anchor = Vector2.new(1, 1), pos = UDim2.new(1, -px(7), 1, -px(7)), z = 7 }, o)
	local q: any = { o = o, edge = edge, f = f, t = t, s = s }
	o.Activated:Connect(function() if q.can then Fx.sound("sheathe", nil, 0.6); Act:FireServer("equip", "blade", q.id) end end)
	fits[i] = q
end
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
local function far(): boolean return Stage.ahead(Depart.chapter) ~= nil end
local function jo(): boolean return Depart.chapter == Stage.jo end
local function leave(what: string) if jo() then if Depart.jo and what == "solo" then Depart.close(); Depart.jo() end return end; if Depart.go and not far() then local g = Depart.go; Depart.close(); g(what, Stage.key(Depart.chapter), Depart.level) end end
local roomB = Ink.button("部屋を作る", W - 262, 292, 116, 50, box, function() leave("make") end, nil, 16)
Ink.button("一人で行く", W - 142, 290, 142, 54, box, function() leave("solo") end, Ink.RED, 20)
local shutB = Ink.button("閉じる", W - 74, -4, 74, 34, box, function() Depart.close() end, nil, 14)

-- 予告の章を選んだ時：題と所だけ残し、ほかを隠して、短い言葉を置く
local hide: { any } = {}
for _, o in box:GetChildren() do if not table.find(before, o) and o ~= title.f and o ~= titleM.f and o ~= place.f and o ~= shutB.o then table.insert(hide, o) end end
local tell = make("Frame", { Name = "Soon", Position = at(L, 62), Size = at(W - L, H - 62), BackgroundTransparency = 1, Visible = false, ZIndex = 5 }, box)
local says = {}
for i = 1, 3 do says[i] = Ink.text({ ruby = false, size = 18, align = 0, pos = at(0, 34 + (i - 1) * 40), z = 6 }, tell) end
local stamp = make("Frame", { Position = at(0, 172), Size = at(132, 40), BackgroundColor3 = Ink.RED, BorderSizePixel = 0, ZIndex = 6 }, tell)
local stampT = Ink.text({ ruby = false, size = 20, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), z = 7 }, stamp)

-- 序章を選んだ時：刀と素材と難しさの代わりに、何の章かを一言
local joF = make("Frame", { Name = "Jo", Position = at(L, 196), Size = at(W - L, 90), BackgroundTransparency = 1, Visible = false, ZIndex = 5 }, box)
for i, q in { "三分ほどの、始まりの話。", "斬る・避ける・見切る・奥義を、一つずつ試せる。" } do Ink.text({ ruby = false, size = 16, align = 0, pos = at(0, 8 + (i - 1) * 32), z = 6 }, joF):set(q) end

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
		local yoko, so = isYoko(i), Stage.ahead(i) -- 陽子編は校舎の昇降口から、名無しの章は里の門から
		local k, can, on = tabs[i], raid and i == n or not raid and i ~= Stage.raid and yoko == Depart.yoko and (i == Stage.jo or so ~= nil and (me:GetAttribute("Admin") == true or C.beaten(me:GetAttribute("Cleared"), Stage.key(so.before), 1)) or so == nil and open(i)), i == n
		k.o.Visible = can
		if not can then continue end
		k.o.Position = at(2, 2 + y * 68); y += 1
		k.edge.Transparency = on and 0.05 or 0.8
		k.s.BackgroundTransparency = on and 0.25 or 0
		k.t:color(on and Ink.GOLD or Ink.PAPER)
	end
	list.CanvasSize = at(0, y * 68)
	bg.Image = "rbxassetid://" .. (img[view(n)] or img.load_yu)
	title:set(far() and "" or called(n)[1]); titleM:set(far() and called(n)[1] or ""); place:set((Stage.isYoko(n) and "" or n ~= Stage.raid and (isYoko(n) and "およう編　" or "ナナシ編　") or "") .. called(n)[2])
	place.f.Position = UDim2.fromOffset(px(L) + (far() and titleM or title).w + px(12), px(13)) -- 題の、本当の幅の右
	for _, o in hide do o.Visible = not far() end
	tell.Visible = far()
	joF.Visible = jo()
	if jo() then roomB.o.Visible, hint.f.Visible = false, false; for _, h in heads do h.o.Visible = false end; for _, b in levels do b.o.Visible = false end end
	if far() then
		local s = Stage.ahead(n)
		for i, q in says do q:set(s.say[i] or "") end
		stampT:set(s.mark)
		return
	end
	-- 妖怪。大物は、幅を広く取り、会うまでは影だけ
	local foes = Stage.foes[n]
	local unit = math.min(150, (W - L - (#foes - 1) * 6) / (#foes + 0.55))
	local x, order, from = L, {}, {}
	for i, k in cards do
		local kind = foes[i]
		k.kind = kind
		k.o.Visible = kind ~= nil
		if not kind then continue end
		local boss, know, on = kind == Stage.boss[n] and not jo(), raid or jo() or kind ~= Stage.boss[n] or seen(kind), Depart.foe == kind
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
		k.o.Visible = id ~= nil and Depart.view == "mat" and not jo()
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
	hint:set(Depart.view == "fit" and "主への傷が、一倍半になる。押すと、腰に差す" or Depart.foe and "一体を祓うごとに" or "妖怪を選ぶと、落とす物が分かる")
	for _, h in heads do local on = Depart.view == h.k; h.t:color(on and Ink.GOLD or Ink.DIM); h.u.Visible = on end
	local gear = game:GetService("HttpService"):JSONDecode(me:GetAttribute("Gear") or "{}")
	local j = 0
	if Depart.view == "fit" and not jo() then
		for _, id in Najimi.works[Stage.boss[n]] or {} do
			if not table.find(Forge.swordOrder, id) then continue end -- まだ開いていない章の刀
			j += 1
			local q, has, worn = fits[j], gear[id] ~= nil, me:GetAttribute("Blade") == id
			q.o.Visible, q.id, q.can = true, id, has and not worn
			q.f.Image, q.f.ImageColor3, q.f.ImageTransparency = "rbxassetid://" .. (img["sword_" .. id] or 0), has and Color3.new(1, 1, 1) or Color3.fromRGB(150, 148, 146), has and 0 or 0.45
			q.t:set(Forge.swords[id].name); q.t:color(worn and Ink.GOLD or has and Ink.PAPER or Ink.DIM)
			q.s:set(worn and "装備中" or has and "" or "まだ無い"); q.s:color(worn and Ink.GOLD or Ink.DIM)
			q.edge.Transparency = worn and 0 or 0.75
		end
	end
	for i = j + 1, 4 do fits[i].o.Visible = false end
	for i, b in levels do
		b.set(true, i == lv and Ink.RED or Ink.INK)
		b.done:set(C.beaten(me:GetAttribute("Cleared"), Stage.key(n), i) and "済" or "")
	end
end
function Depart.open(go: (string, string, number) -> (), first: number?) -- first: 初めに見せる章（催しの討伐、陽子編）
	Depart.go = go
	Depart.foe, Depart.view = nil, "fit"
	local n = 1
	for i = 1, count do if open(i) then n = i end end -- いちばん新しい章から見せる
	Depart.chapter, Depart.yoko = first or n, first ~= nil and Stage.isYoko(first)
	draw()
	gui.Enabled, Hud.depart = true, true
	Fx.sound("paper", nil, 0.6)
end
function Depart.close() gui.Enabled, Hud.depart = false, false end
-- 数字の鍵：1〜3 難しさ、4 一人で行く、5 部屋を作る、6 閉じる
function Depart.pick(i: number) if far() and i ~= 6 or jo() and i ~= 4 and i ~= 6 then return elseif levels[i] then Depart.level = i; draw() elseif i == 4 then leave("solo") elseif i == 5 then leave("make") elseif i == 6 then Depart.close() end end
me:GetAttributeChangedSignal("Blade"):Connect(function() if gui.Enabled then draw() end end)
Hud.departPick = Depart.pick
return Depart
