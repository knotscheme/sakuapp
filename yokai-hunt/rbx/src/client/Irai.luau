--!strict
-- 日替わりの依頼板：里の者が貼った紙を三枚並べる。狩りの途中の知らせも、ここで出す
local RS, Players = game:GetService("ReplicatedStorage"), game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local List, Well, Forge, Yokai, Assets = require(Shared.Irai) :: any, require(Shared.Ido) :: any, require(Shared.Forge) :: any, require(Shared.Yokai) :: any, require(Shared.Assets)
local Hud, Fx, Ink = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Ink")) :: any
local make, px, pic, at = Hud.make, Hud.px, Hud.pic, Ink.at
local me = Players.LocalPlayer
local Act = RS:WaitForChild("Net"):WaitForChild("Act")
local Irai = { news = nil :: (() -> ())? }
local W, H, CW, CH = 690, 344, 218, 236
local DARK, SOFT, RED = Color3.fromRGB(38, 28, 22), Color3.fromRGB(104, 82, 62), Color3.fromRGB(150, 38, 28)
local shade = make("TextButton", { Name = "Irai", Size = UDim2.new(1, 400, 1, 200), Position = UDim2.fromOffset(-200, -100), BackgroundColor3 = Color3.fromRGB(11, 9, 8), BackgroundTransparency = 0.1, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 40 }, Hud.gui)
local box = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(W, H), BackgroundTransparency = 1, ZIndex = 41 }, shade)
Ink.text({ size = 26, font = "b", align = 1, anchor = Vector2.new(1, 0), pos = at(W, 0), z = 45 }, box):set("依頼板")
local left = Ink.text({ ruby = false, size = 14, align = 1, anchor = Vector2.new(1, 0), pos = at(W - 104, 12), color = Ink.DIM, z = 45 }, box)
pic("thin", { Position = at(236, 38), Size = UDim2.fromOffset(px(W - 236), px(4)), ImageColor3 = Ink.GOLD, ImageTransparency = 0.4, ZIndex = 44 }, box)
local function now(): number return workspace:GetServerTimeNow() end
local wait_ = 0
local function claim(i: number) if os.clock() < wait_ then return end; wait_ = os.clock() + 0.6; Act:FireServer("irai", "take", i) end
local TILT = { -1.2, 0.7, -0.5 }
local cards: { any } = {}
for i = 1, 3 do
	local c = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = at((i - 1) * 236 + CW / 2, 50 + (i == 2 and 5 or 0)), Size = at(CW, CH), Rotation = TILT[i], BackgroundTransparency = 1, ZIndex = 42 }, box)
	make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "rbxassetid://" .. tostring((Assets.img :: any).chart_paper or 0), ImageRectOffset = Vector2.new(40 + i * 60, 20), ImageRectSize = Vector2.new(495, 536), ImageColor3 = Color3.fromRGB(236, 226, 206), ZIndex = 42 }, c)
	make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, px(7)), Size = at(7, 7), BackgroundColor3 = Color3.fromRGB(42, 36, 34), BorderSizePixel = 0, ZIndex = 46 }, c):SetAttribute("Pin", true)
	local face = make("ImageLabel", { AnchorPoint = Vector2.new(1, 1), Position = at(CW - 6, 196), Size = at(84, 98), BackgroundTransparency = 1, ImageTransparency = 0.12, ScaleType = Enum.ScaleType.Fit, ZIndex = 43 }, c)
	local function text(o: any): any o.z = 45; o.color = o.color or DARK; return Ink.text(o, c) end
	local q: any = { f = c, face = face, icons = {} }
	q.title = text({ size = 19, font = "b", align = 0, pos = at(14, 18) })
	q.text = text({ ruby = false, size = 13, align = 0, wide = CW - 22, lead = 1.5, pos = at(14, 58) })
	q.who = text({ ruby = false, size = 13, align = 0, pos = at(14, 106), color = SOFT })
	q.n = text({ ruby = false, size = 22, font = "b", align = 0, pos = at(14, 130) })
	q.gift = make("Frame", { Position = at(14, 200), Size = at(190, 28), BackgroundTransparency = 1, ZIndex = 44 }, c)
	q.b = Ink.button("礼を受け取る", 24, 154, CW - 48, 42, c, function() claim(i) end, RED, 16)
	q.seal = pic("enso", { AnchorPoint = Vector2.new(0.5, 0.5), Position = at(CW - 48, 148), Size = at(76, 76), Rotation = -12, ImageColor3 = RED, ImageTransparency = 0.1, ZIndex = 46 }, c)
	Ink.text({ ruby = false, size = 26, font = "b", anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = RED, z = 47 }, q.seal):set("済")
	for _, o in q.b.o:GetDescendants() do if o:IsA("GuiObject") then o.ZIndex += 41 end end
	q.b.o.ZIndex = 45
	cards[i] = q
end
local bonus = Ink.text({ size = 14, align = 0, pos = at(4, 308), z = 45 }, box)
local bonusB = Ink.button("受け取る", 246, 300, 112, 38, box, function() claim(4) end, RED, 16)
Ink.button("寄合の知らせ", 440, 300, 136, 38, box, function() Irai.close(); if Irai.news then Irai.news() end end, nil, 15)
Ink.button("戻る", 588, 300, 102, 38, box, function() Irai.close() end, nil, 16)
for _, o in box:GetDescendants() do if o:IsA("GuiObject") and o.ZIndex < 42 then o.ZIndex += 41 end end
local function put(f: any, t: { [string]: number })
	for _, o in f:GetChildren() do o:Destroy() end
	local n = 0
	for _, k in Forge.itemOrder do
		if not t[k] then continue end
		Hud.icon(k, { Position = at(n * 48, 1), Size = at(26, 26), ZIndex = 44 }, f)
		Ink.text({ ruby = false, size = 13, align = 0, anchor = Vector2.new(0, 0.5), pos = at(n * 48 + 25, 17), color = DARK, z = 45 }, f):set("×" .. t[k])
		n += 1
	end
end
local shown = ""
local function draw()
	local r = List.read(me:GetAttribute("Irai"), now())
	local s = Well.left(now())
	left:set(r and (s >= 3600 and "あと " .. s // 3600 .. "時間で、貼り替わる" or "あと " .. math.max(1, s // 60) .. "分で、貼り替わる") or "……貼り替えている")
	for i, c in cards do
		local o = r and r.list[i]
		c.f.Visible = o ~= nil
		if not o then continue end
		local k = o.q.k
		c.title:set(List.title(o.q, Yokai.list)); c.text:set(o.q.text); c.who:set("（" .. o.q.who .. "）")
		c.n:set(o.v .. " ／ " .. o.q.n); c.n:color(o.done and RED or DARK)
		c.face.Visible = Yokai.list[k] ~= nil
		if Yokai.list[k] then c.face.Image = "rbxassetid://" .. tostring((Assets.img :: any)["book_" .. k] or 0) end
		put(c.gift, List.gift(o.q))
		c.b.o.Visible = o.done and not o.got
		c.seal.Visible = o.got
		c.face.ImageTransparency = o.done and 0.6 or 0.12
	end
	local last = r and r.all and not r.bonus
	bonus:set(not r and "" or r.bonus and "今日の頼みは、全部、片付いた。" or last and "三つとも、片付いた。" or "三つ納めると、玉鋼を、あと " .. List.bonus.tama)
	bonus:color(last and Ink.GOLD or Ink.DIM)
	bonusB.o.Visible = last == true
end
function Irai.open() Act:FireServer("irai", "look", 0); draw(); shade.Visible = true; Hud.deal = true; Fx.sound("paper", nil, 0.6) end
function Irai.close() if shade.Visible then shade.Visible = false; Hud.deal = false; Fx.sound("paper", nil, 0.4, 0.9) end end
function Irai.on(): boolean return shade.Visible end
function Irai.due(): boolean return List.due(me:GetAttribute("Irai"), now()) end
function Irai.shown(): string return shown end
me:GetAttributeChangedSignal("Irai"):Connect(function() if shade.Visible then draw() end end)
-- 礼を受け取った知らせ
function Irai.reply(i: number, got: { [string]: number })
	Fx.sound("bell", nil, 0.45, 1.2); Hud.got(got)
	if i == 4 then Hud.title("依頼板", "今日の頼みを、全部、片付けた", 3) end
end
-- 狩りの途中：右の端に、細く出してすぐ消す。続けて当てた数の、すぐ下
local note = Ink.text({ ruby = false, size = 15, align = 1, anchor = Vector2.new(1, 0), pos = UDim2.new(1, -px(14), 0.22, px(34)), color = Ink.PAPER, alpha = 0, z = 6 }, Hud.gui)
local turn = 0
function Irai.toast(i: number, v: number)
	local r = List.read(me:GetAttribute("Irai"), now())
	local o = r and r.list[i]
	if not o then return end
	turn += 1
	local t = turn
	shown = v >= o.q.n and "依頼を果たした　" .. List.title(o.q, Yokai.list) or "依頼　" .. (Yokai.list[o.q.k] and Yokai.list[o.q.k].name or o.q.title) .. "　" .. v .. " ／ " .. o.q.n
	note:set(shown); note:color(v >= o.q.n and Ink.GOLD or Ink.PAPER); note:fade(1, 0.2)
	if v >= o.q.n then Fx.sound("suzu", nil, 0.35, 1.1) end
	task.delay(v >= o.q.n and 4 or 2.2, function() if turn == t then note:fade(0, 0.5) end end)
end
return Irai
