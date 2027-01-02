--!strict
-- 銭丸の店：足りない素材を買う・余った素材を売る・太刀筋の色を選ぶ
local RS, Players, Http = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("HttpService")
local Shared = RS:WaitForChild("Shared")
local C, Dan = require(Shared.Config) :: any, require(Shared.Dan) :: any
local Forge, Zeni, Well, Stage = require(Shared.Forge) :: any, require(Shared.Zeni) :: any, require(Shared.Ido) :: any, require(Shared.Stage) :: any
local Hud, Fx, Ink = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Ink")) :: any
local make, px, at = Hud.make, Hud.px, Ink.at
local me = Players.LocalPlayer
local Act, FxR = RS:WaitForChild("Net"):WaitForChild("Act"), RS:WaitForChild("Net"):WaitForChild("Fx")
local Mise = {}
local W, H = 690, 344
local shade = make("TextButton", { Name = "Mise", Size = UDim2.new(1, 400, 1, 200), Position = UDim2.fromOffset(-200, -100), BackgroundColor3 = Color3.fromRGB(12, 10, 9), BackgroundTransparency = 0.06, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 40 })
local box = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(W, H), BackgroundTransparency = 1, ZIndex = 41 }, shade)
local function lift(o: any) for _, d in o:GetDescendants() do if d:IsA("GuiObject") and d.ZIndex < 41 then d.ZIndex += 41 end end end
Ink.text({ ruby = false, size = 28, font = "b", align = 0, pos = at(140, 0), z = 45 }, box):set("銭の店") -- 店の主は、銭丸。左上は Roblox のボタンが重なるので、空ける
local purse = Ink.text({ ruby = false, size = 18, align = 1, anchor = Vector2.new(1, 0), pos = at(580, 9), color = Ink.GOLD, z = 45 }, box)
local taba = Hud.purse("taba", 0, 0, px(38), box)
local tell = Ink.text({ ruby = false, size = 12.5, align = 0, pos = at(2, 86), color = Ink.DIM, z = 45 }, box)
local page, tabs = "buy", {} :: { any }
local draw: () -> ()
for i, q in { { "buy", "買う" }, { "sell", "売る" }, { "suji", "太刀筋の色" } } do
	local b = Ink.button(q[2], (i - 1) * 124, 44, 118, 36, box, function() page = q[1]; Fx.sound("paper", nil, 0.4); draw() end, nil, 16)
	tabs[i] = { b = b, k = q[1] }
end
Ink.button("戻る", 602, 0, 88, 38, box, function() Mise.close() end, nil, 16)
lift(box)
local list = make("ScrollingFrame", { Position = at(0, 108), Size = at(W, H - 108), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = Ink.GOLD, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(), ZIndex = 42 }, box)
local function read(k: string): any local ok, v = pcall(function() return Http:JSONDecode(me:GetAttribute(k) or "{}") end); return ok and v or {} end
local wait_ = 0
local function send(what: string, id: string, n: number)
	if os.clock() < wait_ then return end
	wait_ = os.clock() + 0.2
	Act:FireServer("zeni", what, id, n)
end
-- 一つの品：絵・名・持っている数・値・押すボタン
local cards: { any } = {}
local many = math.max(#Forge.itemOrder, #Zeni.color + 1)
local CW, CH = 224, 74
for i = 1, many do
	local o = make("Frame", { Position = at((i - 1) % 3 * (CW + 7), (i - 1) // 3 * (CH + 6)), Size = at(CW, CH), BackgroundColor3 = Color3.fromRGB(28, 23, 20), BackgroundTransparency = 0.15, BorderSizePixel = 0, Visible = false, ZIndex = 42 }, list)
	local edge = make("UIStroke", { Color = Ink.GOLD, Thickness = 1.5, Transparency = 0.8, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	local pic = make("ImageLabel", { Position = at(8, 13), Size = at(48, 48), BackgroundTransparency = 1, ImageRectSize = Vector2.new(192, 192), ZIndex = 43 }, o)
	local dab = make("Frame", { Position = at(12, 34), Size = at(42, 6), Rotation = -24, BorderSizePixel = 0, ZIndex = 43 }, o)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, dab)
	local q: any = { o = o, edge = edge, pic = pic, dab = dab }
	q.name = Ink.text({ ruby = false, size = 14, align = 0, pos = at(64, 8), z = 44 }, o)
	q.sub = Ink.text({ ruby = false, size = 11.5, align = 0, pos = at(64, 29), color = Ink.DIM, z = 44 }, o)
	q.cost = Ink.text({ ruby = false, size = 14, align = 0, pos = at(64, 48), color = Ink.GOLD, z = 44 }, o)
	q.b = Ink.button("", 136, 41, 82, 30, o, function() if q.can then send(page, q.id, 1) end end, Ink.RED, 14)
	q.b2 = Ink.button("十", 112, 41, 42, 30, o, function() if page == "suji" then Mise.try(q.id) elseif q.ten then send(page, q.id, 10) end end, nil, 14)
	lift(o)
	cards[i] = q
end
local function show(i: number, id: string): any local q = cards[i]; q.o.Visible, q.id, q.b2.o.Visible = true, id, false; q.b2.t:set("十"); q.b2.o.Position = at(112, 41); q.b.o.Position = at(136, 41); return q end
local function item(q: any, id: string)
	local s, x, y = Forge.pic(id)
	q.pic.Visible, q.dab.Visible = true, false
	q.pic.Image, q.pic.ImageRectOffset = "rbxassetid://" .. tostring((require(Shared.Assets).img :: any)[s] or 0), Vector2.new(x, y)
	q.name:set(Forge.items[id].name); q.edge.Transparency = 0.8
end
local function done(): number return Stage.done(me:GetAttribute("Cleared")) end
function draw()
	local mat = read("Mat")
	local zeni = mat.zeni or 0
	purse:set(zeni .. "文")
	taba.Position = UDim2.fromOffset(px(574) - purse.w - px(38), px(0))
	for _, t in tabs do t.b.set(true, t.k == page and Ink.RED or Ink.INK) end
	local n = 0
	if page == "buy" then
		tell:set("品は、毎日替わる。一日に、一つの品は" .. Zeni.daily .. "つまで")
		local got: { [string]: number } = {}
		for k, v in string.gmatch(me:GetAttribute("Shop") or "", "(%w+)=(%d+)") do got[k] = tonumber(v) :: number end
		for _, id in Zeni.shelf(Well.day(workspace:GetServerTimeNow()), done()) do
			n += 1
			local q, left = show(n, id), Zeni.daily - (got[id] or 0)
			item(q, id)
			q.sub:set("持っている " .. (mat[id] or 0) .. "・あと" .. left); q.cost:set(Zeni.buy(id) .. "文")
			q.can = left > 0 and zeni >= Zeni.buy(id)
			q.b.t:set(left <= 0 and "売り切れ" or "買う"); q.b.set(true, q.can and Ink.RED or Ink.INK)
		end
	elseif page == "sell" then
		tell:set("余った素材を、銭に替える。主の素材は、買い取らない")
		for _, id in Forge.itemOrder do
			local c = mat[id] or 0
			if c < 1 or not Zeni.sell(id) then continue end
			n += 1
			local q = show(n, id)
			item(q, id)
			q.sub:set("持っている " .. c); q.cost:set(Zeni.sell(id) .. "文")
			q.can, q.ten = true, c >= 10
			q.b.t:set("一つ"); q.b.set(true, Ink.RED); q.b2.o.Visible = c >= 10
			q.b.o.Position = at(158, 41); q.b.o.Size = at(60, 30)
		end
		if n == 0 then tell:set("売れる素材が、まだ無い。妖怪を祓うと、手に入る") end
	else
		tell:set("刀を振った跡の色が変わる。見た目だけ。「試す」を押すと、買う前でも見られる")
		local have, now = string.split(me:GetAttribute("Sujis") or "", ","), me:GetAttribute("Suji") or ""
		local l: { any } = { { id = "moto", name = "元の色", cost = 0, c = Color3.fromRGB(232, 226, 212) } }
		for _, c in Zeni.color do if not c.dan or C.dan or table.find(have, c.id) then table.insert(l, c) end end
		for _, c in l do
			n += 1
			local q = show(n, c.id)
			local own, on = c.id == "moto" or table.find(have, c.id) ~= nil, now == c.id or c.id == "moto" and now == ""
			q.pic.Visible, q.dab.Visible, q.dab.BackgroundColor3 = false, true, c.c
			q.name:set(c.name); q.sub:set(on and "使っている" or own and "持っている" or c.dan and "手合わせの段位" or ""); q.cost:set(own and "" or c.dan and Dan.name(c.dan) .. "でもらえる" or c.cost .. "文")
			q.can = not on and (own or not c.dan and zeni >= c.cost)
			q.b.o.Visible = not on and (own or not c.dan); q.b.t:set(own and "使う" or "買う"); q.b.set(true, q.can and Ink.RED or Ink.INK)
			q.b2.t:set("試す"); q.b2.o.Visible = true; q.b2.o.Position = at(170, 6)
			q.edge.Transparency = on and 0 or 0.8
		end
	end
	if page ~= "suji" then for i = 1, n do cards[i].b.o.Visible = true end end
	if page ~= "sell" then for i = 1, n do cards[i].b.o.Size = at(82, 30) end end
	for i = n + 1, many do cards[i].o.Visible = false end
	list.CanvasSize = UDim2.fromOffset(0, px(math.ceil(n / 3) * (CH + 6)))
end
-- いまの刀で、その色を振って見せる。閉じると、ここへ戻る
function Mise.try(id: string)
	local T = require(script.Parent:WaitForChild("Trial")) :: any
	local gear = read("Gear")
	T.open(me:GetAttribute("Blade") or "mumei", function(b: string): boolean return gear[b] ~= nil end, function() if shade.Visible then draw() end end, nil, "slash", id)
end
function Mise.page(k: string) page = k; draw() end
function Mise.open(k: string?) page = k or page; draw(); list.CanvasPosition = Vector2.zero; shade.Visible = true; Hud.deal = true; Fx.sound("paper", nil, 0.6) end
function Mise.close() if shade.Visible then shade.Visible = false; Hud.deal = false; Fx.sound("paper", nil, 0.4, 0.9) end end
function Mise.on(): boolean return shade.Visible end
for _, k in { "Mat", "Shop", "Suji", "Sujis", "Cleared" } do me:GetAttributeChangedSignal(k):Connect(function() if shade.Visible then draw() end end) end
FxR.OnClientEvent:Connect(function(k, what, got) if k == "zeni" and shade.Visible then if got then Fx.sound(what == "suji" and "rustle" or "kin", nil, 0.45, 1.2) else Fx.sound("paper", nil, 0.3, 0.8) end end end)
return Mise
