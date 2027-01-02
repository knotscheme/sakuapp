--!strict
-- 鍛冶場（打つ・鍛える・守りを作る）と、身支度（装備・力・持ち物）
local RS, Players, Http, Tween = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("HttpService"), game:GetService("TweenService")
local Shared = RS:WaitForChild("Shared")
local Najimi = require(Shared.Najimi) :: any
local Outfit, Buff = require(Shared.Outfit), require(Shared.Buff)
local Forge, Assets, C = require(Shared.Forge), require(Shared.Assets), require(Shared.Config)
local Hud, Type, Fx = require(script.Parent:WaitForChild("Hud")), require(script.Parent:WaitForChild("Type")), require(script.Parent:WaitForChild("Fx"))
local Trial, Wardrobe = require(script.Parent:WaitForChild("Trial")) :: any, require(script.Parent:WaitForChild("Wardrobe")) :: any
local make, px, pic = Hud.make, Hud.px, Hud.pic
local me = Players.LocalPlayer
local Act = RS:WaitForChild("Net"):WaitForChild("Act")
local img = Assets.img :: any
local Gear = { town = false }
local PAPER, INK, GOLD, RED, DIM = Color3.fromRGB(232, 226, 212), Color3.fromRGB(12, 11, 13), Color3.fromRGB(214, 172, 96), Color3.fromRGB(150, 38, 28), Color3.fromRGB(150, 144, 132)
local GOOD, BAD = Color3.fromRGB(224, 184, 104), Color3.fromRGB(206, 92, 74)
local function text(o: any, parent: Instance): any o.size = px(o.size); if o.wide then o.wide = px(o.wide) end; o.color = o.color or PAPER; return Type.new(parent, o) end
local function at(x: number, y: number): UDim2 return UDim2.fromOffset(px(x), px(y)) end
local function read(k: string): any local ok, v = pcall(function() return Http:JSONDecode(me:GetAttribute(k) or "{}") end); return ok and v or {} end
local function owns(k: string): boolean return table.find(string.split(me:GetAttribute("Charms") or "", ","), k) ~= nil end

local W, H = 690, 344
local shade = make("TextButton", { Size = UDim2.new(1, 400, 1, 200), Position = UDim2.fromOffset(-200, -100), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 40 })
local back = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -380, 1, -190), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop, ImageColor3 = Color3.fromRGB(205, 198, 190), ZIndex = 40 }, shade)
local dark = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 40 }, shade)
make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.42, 0.2), NumberSequenceKeypoint.new(1, 0) }) }, dark)
local box = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(W, H), BackgroundTransparency = 1, ZIndex = 41 }, shade)
local shake = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 41 }, box)
local forgeP = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 41 }, shake)
local kitP = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 41 }, shake)
local function button(x: number, y: number, w: number, h: number, parent: Instance, go: () -> ()): any
	local o = make("TextButton", { Position = at(x, y), Size = at(w, h), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 42 }, parent)
	local ink = pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = INK, ImageTransparency = 0.12, ZIndex = 42 }, o)
	local t = text({ ruby = false, size = 16, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), z = 43 }, o)
	o.Activated:Connect(go)
	return { o = o, ink = ink, t = t }
end
local function rule(x: number, y: number, w: number, parent: Instance) pic("thin", { Position = at(x, y), Size = at(w, 4), ImageColor3 = GOLD, ImageTransparency = 0.45, ZIndex = 42 }, parent) end
-- 力の棒。いまの値と、選んだ物にした時の差
local function meter(x: number, y: number, w: number, name: string, parent: Instance): (number, number?, number, number, string?) -> ()
	text({ size = 13, align = 0, pos = at(x, y), color = DIM, z = 43 }, parent):set(name)
	local f = make("Frame", { Position = at(x + 42, y + 6), Size = at(w, 7), BackgroundTransparency = 1, ZIndex = 42 }, parent)
	pic("thin", { Size = UDim2.fromScale(1, 1), ImageColor3 = INK, ImageTransparency = 0.1, ZIndex = 42 }, f)
	local function strip(z: number): (any, any) local c = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = z }, f); return c, pic("thin", { Size = at(w, 7), ZIndex = z }, c) end
	local lo, loI = strip(43)
	local hi, hiI = strip(44)
	hiI.ImageColor3 = PAPER
	local n = text({ size = 14, align = 0, pos = at(x + 50 + w, y), z = 43 }, parent)
	local d = text({ size = 12, align = 0, pos = at(x + 80 + w, y + 1), z = 43 }, parent)
	return function(v: number, was: number?, a: number, b: number, unit: string?)
		local k = function(q: number): number return math.clamp((q - a) / (b - a), 0.03, 1) end
		local old = was or v
		local up = v > old
		lo.Size, hi.Size = UDim2.fromScale(k(math.max(v, old)), 1), UDim2.fromScale(k(math.min(v, old)), 1)
		loI.ImageColor3 = up and GOOD or BAD
		n:set(tostring(v))
		d:set(v == old and "" or (up and "+" or "-") .. math.abs(v - old)); d:color(up and GOOD or BAD)
	end
end

---------------------------------------------------------------- 鍛冶場
local tab, pick = "sword", 1
local rows: { any } = {}
local drawForge: () -> ()
local tabs = {}
for i, q in { { "sword", "刀" }, { "charm", "守り" } } do
	tabs[q[1]] = button(-2 + (i - 1) * 86, 40, 88, 32, forgeP, function() Fx.sound("paper", nil, 0.4); Gear.tabTo(q[1]) end)
	tabs[q[1]].t:set(q[2])
end
-- 中身が多い時に、指でも送れる一覧
local function roll(x: number, y: number, w: number, h: number, parent: Instance): ScrollingFrame
	return make("ScrollingFrame", { Position = at(x, y), Size = at(w, h), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = GOLD, ScrollBarImageTransparency = 0.4, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(), ZIndex = 42 }, parent) :: ScrollingFrame
end
local listF = roll(-2, 78, 182, 266, forgeP)
for i = 1, math.max(#Forge.swordOrder, #Forge.charmOrder) do
	local o = make("TextButton", { Position = at(0, (i - 1) * 44), Size = at(176, 42), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 42 }, listF)
	local ink = pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = INK, ImageTransparency = 0.15, ZIndex = 42 }, o)
	local a = text({ ruby = false, size = 17, align = 0, anchor = Vector2.new(0, 0.5), pos = UDim2.new(0, px(24), 0.5, 0), z = 43 }, o)
	local b = text({ ruby = false, size = 12, align = 1, anchor = Vector2.new(1, 0.5), pos = UDim2.new(1, -px(22), 0.5, 0), z = 43 }, o)
	o.Activated:Connect(function() Gear.pick(i) end)
	rows[i] = { o = o, ink = ink, a = a, b = b }
end
local sword = make("ImageLabel", { Position = at(186, 6), Size = at(500, 200), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 42 }, forgeP)
local charm: any = nil
local name = text({ size = 38, font = "b", align = 0, pos = at(192, -4), z = 44 }, forgeP)
local plus = text({ size = 18, align = 0, pos = at(192, 14), color = GOLD, z = 44 }, forgeP)
local from = text({ size = 12, align = 0, pos = at(196, 48), color = DIM, z = 44 }, forgeP)
local line = text({ size = 14, align = 0, pos = at(196, 176), color = PAPER, z = 44 }, forgeP)
local trait = text({ size = 14, align = 0, pos = at(196, 199), color = GOLD, z = 44 }, forgeP)
local power_ = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 41 }, forgeP)
-- 奥義を放つと付くバフ。絵に触れると、効き目を下の行に出す
local gifts: { any } = {}
text({ ruby = false, size = 12, align = 1, anchor = Vector2.new(1, 0), pos = at(690, 34), color = DIM, z = 44 }, power_):set("奥義のバフ")
for i = 1, Buff.max do
	local b = make("ImageButton", { Position = at(652, 52 + (i - 1) * 36), Size = at(31, 31), BackgroundTransparency = 1, AutoButtonColor = false, Image = "rbxassetid://" .. (img.buffs or 0), ImageRectSize = Vector2.new(192, 192), ZIndex = 44 }, power_)
	gifts[i] = { b = b, id = "" }
	b.Activated:Connect(function() local d = Buff.of[gifts[i].id]; if d then Fx.sound("paper", nil, 0.3); trait:set(d.name .. "：" .. d.say) end end)
end
rule(194, 222, 226, power_)
local stats = { meter(196, 230, 104, "攻め", power_), meter(196, 256, 104, "崩し", power_), meter(196, 282, 104, "気", power_), meter(196, 308, 104, "速さ", power_) }
local needHead = text({ size = 13, align = 0, pos = at(446, 214), color = DIM, z = 43 }, forgeP)
local needs: { any } = {}
for i = 1, 4 do
	local f = make("Frame", { Position = at(442 + (i - 1) * 62, 232), Size = at(58, 62), BackgroundTransparency = 1, ZIndex = 42 }, forgeP)
	pic("disc", { Position = at(4, 0), Size = at(50, 50), ImageColor3 = INK, ImageTransparency = 0.25, ZIndex = 42 }, f)
	local im = Hud.icon("kami", { Position = at(6, 1), Size = at(46, 46), ZIndex = 43 }, f)
	local t = text({ size = 13, anchor = Vector2.new(0.5, 0), pos = at(29, 46), z = 44 }, f)
	needs[i] = { f = f, im = im, t = t }
end
local waiting = false
local chosen: () -> string = function(): string return (tab == "sword" and Forge.swordOrder or Forge.charmOrder)[pick] or "" end
-- 選んだ刀を、藁人形で試す（打っていない刀も）
local try = button(566, 164, 122, 38, forgeP, function() Gear.try() end)
try.t:set("試し斬り"); try.t:color(GOLD)
-- 宿す：馴染み切った刀の力を、選んだ刀へ二つまで。押すたびに、宿す・外す
local put = button(526, 122, 122, 38, forgeP, function() Gear.souls(true) end)
put.t:set("宿す"); put.t:color(GOLD)
local soulP = make("TextButton", { Position = at(-6, -8), Size = at(702, 380), BackgroundColor3 = Color3.fromRGB(14, 12, 12), BackgroundTransparency = 0.04, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 46 }, forgeP)
local soulH = text({ size = 22, font = "b", align = 0, pos = at(16, 12), z = 48 }, soulP)
text({ ruby = false, size = 12, align = 0, pos = at(16, 44), color = DIM, z = 48 }, soulP):set("刀を差して妖怪を祓うと、なじむ。なじみ切ると、その力をほかの刀へ宿せる。元の刀は、無くならない。")
local soulF = roll(12, 68, 680, 278, soulP); soulF.ZIndex = 47
local sr: { any } = {}
for i = 1, #Forge.swordOrder do
	local o = make("TextButton", { Position = at(0, (i - 1) * 42), Size = at(668, 40), BackgroundColor3 = Color3.fromRGB(26, 22, 21), BackgroundTransparency = 0.2, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 47 }, soulF)
	local a = text({ ruby = false, size = 16, align = 0, anchor = Vector2.new(0, 0.5), pos = UDim2.new(0, px(12), 0.5, 0), z = 48 }, o)
	local b = text({ ruby = false, size = 13, align = 0, anchor = Vector2.new(0, 0.5), pos = UDim2.new(0, px(124), 0.5, 0), z = 48 }, o)
	local c = text({ ruby = false, size = 13, align = 1, anchor = Vector2.new(1, 0.5), pos = UDim2.new(1, -px(12), 0.5, 0), z = 48 }, o)
	local bar = make("Frame", { Position = at(500, 18), Size = at(80, 4), BackgroundColor3 = Color3.fromRGB(60, 54, 50), BorderSizePixel = 0, ZIndex = 47 }, o)
	local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GOLD, BorderSizePixel = 0, ZIndex = 48 }, bar)
	local q: any = { o = o, a = a, b = b, c = c, bar = bar, fill = fill, id = "" }
	o.Activated:Connect(function() if q.can then Fx.sound("anvil", nil, 0.5, 1.2); Act:FireServer("yado", chosen(), q.id) end end)
	sr[i] = q
end
local soulX = button(600, 8, 92, 34, soulP, function() Gear.souls(false) end)
soulX.t:set("戻る"); soulX.o.ZIndex = 48; for _, d in soulX.o:GetDescendants() do if d:IsA("GuiObject") then d.ZIndex += 7 end end
function Gear.souls(on: boolean) Fx.sound("paper", nil, 0.4); soulP.Visible = on; if on then drawForge() end end
local function drawSoul(id: string, has: boolean)
	put.o.Visible = has and Najimi.soul[id] ~= nil
	if not put.o.Visible then soulP.Visible = false end
	local on, na, gear = Najimi.read(read("Yados")[id]), read("Naji"), read("Gear")
	put.t:set("宿す　" .. #on .. "／" .. Najimi.slots)
	if not soulP.Visible then return end
	soulH:set(Forge.swords[id].name .. "に宿す　" .. #on .. "／" .. Najimi.slots)
	local l = {}
	for _, k in Forge.swordOrder do if k ~= id and gear[k] ~= nil and Najimi.soul[k] then table.insert(l, k) end end
	local function rank(k: string): number return (table.find(on, k) and 1000 or 0) + (na[k] or 0) end -- 宿した物・馴染んだ物を、上に
	local at_ = {}; for i, k in l do at_[k] = i end
	table.sort(l, function(a, b) local x, y = rank(a), rank(b); return x > y or x == y and at_[a] < at_[b] end)
	soulF.CanvasSize = UDim2.fromOffset(0, px(#l * 42))
	for i, q in sr do
		local k = l[i]
		q.o.Visible = k ~= nil
		if not k then continue end
		local v, yes = na[k] or 0, table.find(on, k) ~= nil
		local full = v >= Najimi.full or me:GetAttribute("Admin") == true
		q.id, q.can = k, yes or full and #on < Najimi.slots
		q.a:set(Forge.swords[k].name); q.a:color(yes and GOLD or full and PAPER or DIM)
		q.b:set(Najimi.soul[k].say); q.b:color((yes or full) and PAPER or DIM)
		q.c:set(yes and "宿している" or full and (#on < Najimi.slots and "宿す" or "二つまで") or v .. "／" .. Najimi.full); q.c:color(yes and GOLD or q.can and PAPER or DIM)
		q.bar.Visible, q.fill.Size = not yes and not full, UDim2.fromScale(v / Najimi.full, 1)
		q.o.BackgroundColor3 = yes and Color3.fromRGB(70, 22, 18) or Color3.fromRGB(26, 22, 21)
	end
end
local go = button(548, 302, 140, 42, forgeP, function()
	if waiting then return end
	waiting = true
	Fx.sound("rustle", nil, 0.5)
	Act:FireServer("forge", tab, chosen())
	task.delay(3, function() waiting = false end)
end)
local wear = button(424, 302, 124, 42, forgeP, function() Fx.sound("sheathe", nil, 0.6); Act:FireServer("equip", tab == "sword" and "blade" or "charm", chosen()) end)
local names = { kami = "形代", tsume = "爪", hone = "骨", abura = "油紙", ke = "尾毛", kama = "鎌", byo = "鋲", nuno = "布", tsuno = "角", tama = "玉鋼" } :: { [string]: string }
function drawForge()
	local list = tab == "sword" and Forge.swordOrder or Forge.charmOrder
	local gear, mat = read("Gear"), read("Mat")
	for k, q in tabs do q.t:color(k == tab and GOLD or DIM); q.ink.ImageColor3 = k == tab and Color3.fromRGB(70, 22, 18) or INK end
	listF.CanvasSize = UDim2.fromOffset(0, px(#list * 44))
	for i, q in rows do
		local id = list[i]
		q.o.Visible = id ~= nil
		if not id then continue end
		local def = (tab == "sword" and Forge.swords or Forge.charms)[id]
		local has = tab == "sword" and gear[id] ~= nil or tab == "charm" and owns(id)
		q.a:set(def.name); q.a:color(i == pick and GOLD or has and PAPER or DIM)
		local worn = me:GetAttribute(tab == "sword" and "Blade" or "Charm") == id
		local cost = has and (tab == "sword" and gear[id] < Forge.top and Forge.up(id, gear[id])) or not has and not def.outfit and not def.gift and def.cost
		local can = cost and Forge.enough(mat, cost)
		q.b:set(worn and "装備中" or has and (tab == "sword" and gear[id] > 0 and "+" .. gear[id] or "") or can and (tab == "sword" and "打てる" or "作れる") or "")
		q.b:color(worn and PAPER or GOLD)
		q.ink.ImageColor3 = i == pick and Color3.fromRGB(70, 22, 18) or INK
	end
	local id = list[pick]
	local isS = tab == "sword"
	local def = (isS and Forge.swords or Forge.charms)[id]
	local lv = isS and gear[id] or nil
	local has = isS and lv ~= nil or not isS and owns(id)
	sword.Visible = isS
	if charm then charm:Destroy(); charm = nil end
	if isS then sword.Image = "rbxassetid://" .. (img["sword_" .. id] or 0); sword.ImageColor3 = has and Color3.new(1, 1, 1) or Color3.fromRGB(176, 172, 168)
	else charm = Hud.icon(id, { AnchorPoint = Vector2.new(0.5, 0.5), Position = at(436, 108), Size = at(170, 170), ZIndex = 42 }, forgeP) end
	name:set(def.name)
	plus:set(lv and lv > 0 and "+" .. lv or ""); plus.f.Position = UDim2.fromOffset(px(200) + name.w, px(14))
	from:set(isS and (id == "mumei" and "はじめから腰にある刀" or def.how or def.from .. "の素材で打つ") or "身に付けられる守りは、一つ")
	line:set(isS and def.line or ""); trait:set(def.trait)
	power_.Visible, try.o.Visible = isS, isS
	drawSoul(id, isS and has)
	for i, q in gifts do
		local b = isS and Buff.blade[id] and Buff.blade[id][i]
		q.b.Visible, q.id = b ~= nil and b ~= false, b or ""
		if b then local x, y = Buff.pic(b); q.b.ImageRectOffset = Vector2.new(x, y) end
	end
	if isS then
		local w = Forge.of(me)
		local now = Forge.swords[w.blade]
		local L = lv or 0
		local same = w.blade == id
		local next_ = same and L < Forge.top and 5 or 0 -- いま使っている刀は、鍛えた後の値を見せる
		stats[1](def.atk + 5 * L + next_, now.atk + 5 * w.lv, 60, 155)
		stats[2](def.post, now.post, 60, 155); stats[3](def.gain, now.gain, 60, 155); stats[4](def.speed, now.speed, 60, 155)
	end
	local cost = isS and (lv == nil and not def.outfit and not def.gift and def.cost or lv and lv < Forge.top and Forge.up(id, lv)) or not isS and not has and def.cost or nil
	local n = 0
	for _, k in Forge.itemOrder do
		local want = cost and cost[k]
		if want then
			n += 1
			local q, s, x, y = needs[n], Forge.pic(k)
			local have = mat[k] or 0
			q.f.Visible = true
			q.im.Image, q.im.ImageRectOffset = "rbxassetid://" .. ((img :: any)[s] or 0), Vector2.new(x, y)
			q.im.ImageColor3 = have >= want and Color3.new(1, 1, 1) or Color3.fromRGB(120, 112, 108)
			q.t:set(have .. "/" .. want); q.t:color(have >= want and PAPER or BAD)
		end
	end
	for i = n + 1, 4 do needs[i].f.Visible = false end
	local can = cost ~= nil and Forge.enough(mat, cost) and me:GetAttribute("Loaded") == true
	needHead:set(cost and (lv and "鍛えるのに要る素材　+" .. (lv + 1) or "要る素材") or isS and not lv and "九尾の衣を求めると使える" or isS and "これ以上は、鍛えられない" or "もう身に付けられる")
	go.o.Visible = cost ~= nil
	go.t:set(not can and "素材が足りない" or lv and "鍛える" or isS and "打つ" or "作る")
	go.t:color(can and PAPER or DIM); go.ink.ImageColor3 = can and RED or INK
	go.can = can
	local worn = me:GetAttribute(isS and "Blade" or "Charm") == id
	wear.o.Visible = has and not worn
	wear.t:set(isS and "腰に差す" or "身に付ける")
end

---------------------------------------------------------------- 身支度
local room: string, item: string? = "bag", nil
local drawKit: () -> ()
-- 姿：差している刀を構え、守りを帯に提げる。持ち替えると、その場で変わる
local figure = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = at(85, 342), Size = at(307, 346), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 42 }, kitP)
local cord = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = at(99, 190), Size = at(1.5, 16), BackgroundColor3 = Color3.fromRGB(116, 96, 66), BorderSizePixel = 0, Rotation = 4, ZIndex = 43 }, kitP)
local hung = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = at(98, 200), Size = at(32, 32), Rotation = 6, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ImageColor3 = Color3.fromRGB(226, 220, 210), ZIndex = 44 }, kitP)
text({ size = 32, font = "b", align = 0, pos = at(204, -2), z = 43 }, kitP):set("身支度")
local rank = text({ size = 13, align = 0, pos = at(312, 16), color = DIM, z = 43 }, kitP)
rule(202, 40, 226, kitP)
local function slot(y: number, h: string, r: string): any
	local o = make("TextButton", { Position = at(200, y), Size = at(230, 43), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 42 }, kitP)
	local ink = pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = INK, ImageTransparency = 0.15, ZIndex = 42 }, o)
	text({ size = 12, align = 0, pos = at(16, 13), color = DIM, z = 44 }, o):set(h)
	local t = text({ ruby = false, size = 17, align = 0, pos = at(58, 11), z = 44 }, o)
	local im = make("ImageLabel", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -px(14), 0.5, 0), Size = r == "blade" and at(92, 37) or at(37, 37), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 43 }, o)
	o.Activated:Connect(function() if r == "skin" then Gear.dress() return end room = room == r and "bag" or r; Fx.sound("paper", nil, 0.4); drawKit() end)
	return { o = o, ink = ink, t = t, im = im }
end
local slotB, slotC, slotS: any = slot(44, "刀", "blade"), slot(85, "守り", "charm"), slot(126, "装い", "skin")
slotS.t.o.fit = px(150)
local power = { meter(206, 170, 112, "体力", kitP), meter(206, 191, 112, "攻め", kitP), meter(206, 212, 112, "崩し", kitP), meter(206, 233, 112, "気", kitP), meter(206, 254, 112, "速さ", kitP) }
-- 刀・守りの力と、奥義のバフ。一つずつ一行。閉じるの札の手前（350）までで、長い行だけ字を詰める
local traits: { any } = {}
for i = 1, 3 do traits[i] = text({ size = 12, align = 0, pos = at(206, 281 + (i - 1) * 21), color = GOLD, z = 43 }, kitP); traits[i].o.fit = px(346) end
Gear.traits = traits
local rHead = text({ size = 16, align = 0, pos = at(452, 6), color = GOLD, z = 43 }, kitP)
rule(450, 30, 236, kitP)
local cells: { any } = {}
local bagF = roll(448, 36, 246, 136, kitP)
bagF.CanvasSize = UDim2.fromOffset(0, px(math.ceil(#Forge.itemOrder / 5) * 62 + 4))
for i, id in Forge.itemOrder do
	local o = make("TextButton", { Position = at(2 + (i - 1) % 5 * 47, 4 + math.floor((i - 1) / 5) * 62), Size = at(46, 60), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 42 }, bagF)
	local d = pic("disc", { Size = at(46, 46), ImageColor3 = INK, ImageTransparency = 0.3, ZIndex = 42 }, o)
	local im = Hud.icon(id, { Position = at(3, 2), Size = at(40, 40), ZIndex = 43 }, o)
	local t = text({ size = 12, anchor = Vector2.new(0.5, 0), pos = at(23, 42), z = 44 }, o)
	o.Activated:Connect(function() item = id; Fx.sound("paper", nil, 0.3); drawKit() end)
	cells[i] = { o = o, d = d, im = im, t = t, id = id }
end
local iName = text({ size = 16, align = 0, pos = at(452, 176), z = 43 }, kitP)
local iFrom = text({ size = 13, align = 0, lead = 1.55, wide = 228, pos = at(452, 202), color = DIM, z = 43 }, kitP)
local opts: { any } = {}
local optF = roll(446, 36, 248, 236, kitP)
for i = 1, math.max(#Forge.swordOrder, #Forge.charmOrder) do
	local q
	q = button(0, (i - 1) * 43, 242, 41, optF, function() Gear.pick(i) end)
	q.b = text({ ruby = false, size = 12, align = 1, anchor = Vector2.new(1, 0.5), pos = UDim2.new(1, -px(24), 0.5, 0), z = 43 }, q.o)
	opts[i] = q
end
local function bladesOf(): { string } local g, l = read("Gear"), {}; for _, k in Forge.swordOrder do if g[k] then table.insert(l, k) end end; return l end
local function charmsOf(): { string } local l = {}; for _, k in Forge.charmOrder do if owns(k) then table.insert(l, k) end end; return l end
function drawKit()
	local w, gear, mat = Forge.of(me), read("Gear"), read("Mat")
	local def = Forge.swords[w.blade]
	slotB.t:set(def.name .. (w.lv > 0 and " +" .. w.lv or "")); slotB.im.Image = "rbxassetid://" .. (img["sword_" .. w.blade] or 0)
	slotC.t:set(w.charm ~= "" and Forge.charms[w.charm].name or "なし")
	slotC.im.Visible = w.charm ~= ""
	local skin = me:GetAttribute("Skin") or ""
	local od = Outfit.of[skin] or Outfit.plain
	slotS.t:set((od.char == "yoko" and "およう・" or od.char == "nanashi" and (C :: any).ch8 and "ナナシ・" or "") .. od.name) -- だれの装いかも出す
	local pose = "rbxassetid://" .. ((img :: any)["hero_" .. w.blade .. (skin ~= "" and "_" .. skin or "")] or (img :: any)["hero_mumei" .. (skin ~= "" and "_" .. skin or "")] or od.pose and (img :: any)[od.pose] or img.hero_mumei) -- 絵の無い刀の時も、着ている衣は変えない
	if figure.Image ~= pose then
		if figure.Image ~= "" then figure.ImageTransparency = 0.7; game:GetService("TweenService"):Create(figure, TweenInfo.new(0.35), { ImageTransparency = 0 }):Play() end
		figure.Image = pose
	end
	cord.Visible, hung.Visible = w.charm ~= "", w.charm ~= ""
	if w.charm ~= "" then local s, x, y = Forge.pic(w.charm); slotC.im.Image, slotC.im.ImageRectOffset, slotC.im.ImageRectSize = "rbxassetid://" .. ((img :: any)[s] or 0), Vector2.new(x, y), Vector2.new(192, 192); hung.Image, hung.ImageRectOffset, hung.ImageRectSize = slotC.im.Image, slotC.im.ImageRectOffset, slotC.im.ImageRectSize end
	slotB.ink.ImageColor3, slotC.ink.ImageColor3 = room == "blade" and Color3.fromRGB(70, 22, 18) or INK, room == "charm" and Color3.fromRGB(70, 22, 18) or INK
	power[1](C.player.hp + w.hp, nil, 40, 130); power[2](math.floor((def.atk + 5 * w.lv) * w.hand + 0.5), nil, 60, 155); power[3](def.post, nil, 60, 155); power[4](def.gain, nil, 60, 155); power[5](math.floor(def.speed * Outfit.hito(me:GetAttribute("Skin") :: string?).speed + 0.5), nil, 60, 155)
	local tl = { def.trait, "奥義のバフ：" .. Buff.line(w.blade) }
	if w.charm ~= "" then table.insert(tl, 2, Forge.charms[w.charm].trait) end
	for i, t in traits do t:set(tl[i] or "") end
	local n = 0
	for _, v in read("Kills") do n += v end
	rank:set("祓った数　" .. n)
	local bag = room == "bag"
	for _, q in cells do
		q.o.Visible = bag
		local c = mat[q.id] or 0
		q.im.ImageColor3, q.im.ImageTransparency = c > 0 and Color3.new(1, 1, 1) or Color3.new(0, 0, 0), c > 0 and 0 or 0.35
		q.t:set(tostring(c)); q.t:color(c > 0 and PAPER or DIM)
		q.d.ImageColor3 = item == q.id and Color3.fromRGB(90, 28, 20) or INK
	end
	local it = bag and item and Forge.items[item]
	iName:set(it and (mat[item :: string] or 0) > 0 and it.name or it and "？？？" or "")
	iFrom:set(it and it.from .. "から手に入る" or bag and "素材を押すと、出どころが分かる。" or "")
	rHead:set(bag and "持ち物" or room == "blade" and "刀を選ぶ" or "守りを選ぶ")
	local l = room == "blade" and bladesOf() or room == "charm" and charmsOf() or {}
	bagF.Visible, optF.Visible, optF.CanvasSize = bag, not bag, UDim2.fromOffset(0, px(#l * 43))
	for i, q in opts do
		local k = l[i]
		q.o.Visible = k ~= nil
		if not k then continue end
		local worn = k == w.blade or k == w.charm
		q.t:set((room == "blade" and Forge.swords or Forge.charms)[k].name .. (room == "blade" and gear[k] > 0 and " +" .. gear[k] or "")); q.t:color(worn and GOLD or PAPER)
		q.b:set((room == "blade" and table.find(string.split(me:GetAttribute("Kyo") or "", ","), k) and "素材二倍　" or "") .. (worn and "装備中" or ""))
		q.ink.ImageColor3 = worn and Color3.fromRGB(70, 22, 18) or INK
	end
	if not bag and #l == 0 then iFrom:set("まだ一つも無い。六郎太に作ってもらえる。") elseif not bag and not Gear.town then iName:set(""); iFrom:set("") end
end

---------------------------------------------------------------- 開け閉め
if (C :: any).zeni then -- 買った太刀筋の色を、ここからも替えられる
	button(570, -2, 118, 30, kitP, function()
		if not Gear.town then Hud.tip("身支度を替えられるのは、灯ノ里だけ"); task.delay(3, function() Hud.tip("") end); return end
		Gear.open(nil); (require(script.Parent:WaitForChild("Mise")) :: any).open("suji")
	end).t:set("太刀筋の色")
end
local view = ""
local close = button(560, 302, 128, 42, kitP, function() Gear.open(nil) end)
close.t:set("閉じる")
local shut = button(604, -12, 92, 34, forgeP, function() Gear.open(nil) end)
shut.t:set("閉じる")
local playing = false
local function draw() if view == "forge" then drawForge() elseif view == "kit" then drawKit() end end
function Gear.open(v: string?)
	if playing then return end
	view = v or ""
	shade.Visible = v ~= nil
	Hud.gear = v ~= nil
	forgeP.Visible, kitP.Visible = v == "forge", v == "kit"
	if not v then return end
	back.Image = "rbxassetid://" .. (v == "forge" and img.bg_forge or img.bg_room)
	Fx.sound("paper", nil, 0.6)
	room, item = "bag", nil
	soulP.Visible = false
	if v == "forge" then local i = tab == "sword" and table.find(Forge.swordOrder, me:GetAttribute("Blade") or ""); pick = i or 1 end
	draw()
end
function Gear.pick(i: number)
	if view == "forge" then
		if (tab == "sword" and Forge.swordOrder or Forge.charmOrder)[i] then pick = i; Fx.sound("paper", nil, 0.35); drawForge() end
	elseif view == "kit" and room ~= "bag" then
		local k = (room == "blade" and bladesOf() or charmsOf())[i]
		if not k then return end
		if not Gear.town then Hud.tip("身支度を替えられるのは、灯ノ里だけ"); task.delay(3, function() Hud.tip("") end); return end
		Fx.sound("sheathe", nil, 0.6)
		Act:FireServer("equip", room == "blade" and "blade" or "charm", room == "charm" and me:GetAttribute("Charm") == k and "" or k)
	end
end
Hud.gearPick = Gear.pick
function Gear.dress()
	if playing then return end
	if not Gear.town then Hud.tip("身支度を替えられるのは、灯ノ里だけ"); task.delay(3, function() Hud.tip("") end); return end
	Wardrobe.open(function() if shade.Visible then drawKit() end end)
end
function Gear.try()
	if playing or view ~= "forge" or tab ~= "sword" then return end
	local gear = read("Gear")
	Trial.open(chosen(), function(id: string): boolean return gear[id] ~= nil end, function(id: string) pick = table.find(Forge.swordOrder, id) or pick; if shade.Visible then drawForge() end end)
end
function Gear.tabTo(k: string) soulP.Visible = false; tab, pick = k, 1; draw() end
function Gear.slot(k: string) room = k; draw() end
for _, k in { "Mat", "Gear", "Charms", "Blade", "BladeLv", "Charm", "Skin", "Loaded", "Yados", "Naji" } do me:GetAttributeChangedSignal(k):Connect(function() if shade.Visible and not playing then draw() end end) end

---------------------------------------------------------------- 打ち上がり：三度の槌、火花、名乗り
local stage = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.12, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 60 }, shade)
local hot = pic("disc", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = at(420, 260), ImageColor3 = Color3.fromRGB(255, 92, 30), ImageTransparency = 1, ZIndex = 61 }, stage)
local work = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = at(600, 240), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 62 }, stage)
local burst = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.52, 0.42), Size = at(10, 10), BackgroundTransparency = 1, Image = "rbxassetid://" .. img.fx_hit, ImageRectSize = Vector2.new(512, 512), ImageColor3 = Color3.fromRGB(255, 190, 110), ImageTransparency = 1, ZIndex = 63 }, stage)
local done = text({ size = 60, font = "b", anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0.5, px(72)), z = 64, alpha = 0 }, stage)
local said = text({ size = 16, anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0.5, px(146)), color = GOLD, z = 64, alpha = 0 }, stage)
local over = false
stage.Activated:Connect(function() if over then stage.Visible = false; playing = false; draw() end end)
function Gear.forged(id: string?, lv: number?)
	waiting = false
	if not id then draw() return end
	local isS = Forge.swords[id] ~= nil
	local def = (isS and Forge.swords or Forge.charms)[id]
	playing, over = true, false
	stage.Visible = true
	done:show(0); said:show(0)
	done.o.size = px((utf8.len(def.name) or 3) > 4 and 40 or 60)
	done:set(def.name); said:set((lv or 0) > 0 and "鍛え上がった　+" .. lv or def.line or def.trait)
	if isS then work.Image, work.ImageRectOffset, work.ImageRectSize, work.Size = "rbxassetid://" .. (img["sword_" .. id] or 0), Vector2.zero, Vector2.zero, at(600, 240)
	else local s, x, y = Forge.pic(id); work.Image, work.ImageRectOffset, work.ImageRectSize, work.Size = "rbxassetid://" .. ((img :: any)[s] or 0), Vector2.new(x, y), Vector2.new(192, 192), at(210, 210) end
	work.ImageColor3 = isS and Color3.fromRGB(255, 96, 30) or Color3.fromRGB(150, 140, 130)
	hot.ImageTransparency = isS and 0.45 or 1
	task.spawn(function()
		for i = 1, 3 do
			task.wait(i == 1 and 0.45 or 0.52)
			Fx.sound(isS and "anvil" or "rustle", nil, 1, 0.94 + i * 0.04)
			if isS then Fx.haptic(i == 3) end
			burst.Size, burst.ImageTransparency, burst.Rotation = at(60, 60), 0, i * 47
			burst.Position = UDim2.fromScale(0.40 + i * 0.08, 0.40)
			Tween:Create(burst, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = at(330 + i * 40, 330 + i * 40), ImageTransparency = 1 }):Play()
			work.Position = UDim2.new(0.5, 0, 0.45, px(9))
			Tween:Create(work, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.45) }):Play()
			if isS then work.ImageColor3 = Color3.fromRGB(255, 96 + i * 34, 30 + i * 30) end
		end
		task.wait(0.35)
		Fx.sound("kin", nil, 0.8)
		Tween:Create(work, TweenInfo.new(0.9), { ImageColor3 = Color3.new(1, 1, 1) }):Play()
		Tween:Create(hot, TweenInfo.new(0.9), { ImageTransparency = 0.86, ImageColor3 = GOLD }):Play()
		done:fade(1, 0.4, 0.08); said:fade(1, 0.8, 0.02)
		task.wait(0.8)
		over = true
	end)
end
-- 右上の札
local tag = make("TextButton", { AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(px(112), px(34)), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false })
pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = INK, ImageTransparency = 0.25, ZIndex = 1 }, tag)
text({ ruby = false, size = 13, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5) }, tag):set(Hud.touch and "身支度" or "C　身支度")
tag.Activated:Connect(function() Gear.open("kit") end)
function Gear.tab(on: boolean, y: number) tag.Visible = on and not Hud.hush; tag.Position = UDim2.new(1, -px(10), 0, px(y)) end
function Gear.key()
	if playing then if over then stage.Visible = false; playing = false; draw() end
	elseif shade.Visible then Gear.open(nil) elseif tag.Visible and not Hud.choosing() then Gear.open("kit") end
end
return Gear
