--!strict
-- 日替わりの依頼板：里の者が貼った紙を三枚並べる。狩りの途中の知らせも、ここで出す
local RS, Players, Tween = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("TweenService")
local Shared = RS:WaitForChild("Shared")
local List, Well, Forge, Yokai, Assets = require(Shared.Irai) :: any, require(Shared.Ido) :: any, require(Shared.Forge) :: any, require(Shared.Yokai) :: any, require(Shared.Assets)
local Hud, Fx, Ink = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Ink")) :: any
local make, px, at = Hud.make, Hud.px, Ink.at
local me = Players.LocalPlayer
local Act = RS:WaitForChild("Net"):WaitForChild("Act")
local Irai = { news = nil :: (() -> ())? }
local W, H, CW, CH = 690, 398, 214, 280
local DARK, RED = Color3.fromRGB(34, 25, 20), Color3.fromRGB(150, 38, 28)
local img = Assets.img :: any
local function src(n: string): string return "rbxassetid://" .. tostring(img[n] or 0) end
-- 墨絵の並び（irai_sumi1〜5 に 6 枚ずつ）と、朱印の並び。tools/rbx_irai.py と同じ順
local INK = { "katashiro", "gaki", "karakasa", "mokugyo", "karasu", "kappa", "dorotabo", "momen", "ningyo", "chochin", "shamisen", "nunobito", "teshoji", "kamaitachi", "oni", "datara", "tengu", "gama", "ushioni", "tsuchigumo", "jorogumo", "oboro", "honeonna", "yanushi", "gashadokuro", "#parry", "#clean", "#ougi" }
local WHO = { "千代", "ハツ", "銭丸", "玄斎", "伊吹", "小太郎", "綴", "澄", "六郎太", "燈" }
-- 板：画面の端まで、透けない
local shade = make("TextButton", { Name = "Irai", Size = UDim2.new(1, 400, 1, 200), Position = UDim2.fromOffset(-200, -100), BackgroundColor3 = Color3.fromRGB(20, 16, 14), BackgroundTransparency = 0, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 40 }, Hud.gui)
make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -270, 1, -198), BackgroundTransparency = 1, Image = src("bg_irai"), ScaleType = Enum.ScaleType.Crop, ZIndex = 40 }, shade)
local box = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(W, H), BackgroundTransparency = 1, ZIndex = 41 }, shade)
local fit = make("UIScale", { Scale = 1 }, box)
Ink.text({ ruby = false, size = 28, font = "b", align = 0, pos = at(190, 0), z = 45 }, box):set("依頼板")
local left = Ink.text({ ruby = false, size = 13, align = 0, pos = at(290, 2), z = 45 }, box)
-- 左上は Roblox のボタンが重なる（140 くらいまで）。今日の刀は、板のいちばん下の真ん中に、一行で
local kyo = Ink.text({ ruby = false, size = 14, anchor = Vector2.new(0.5, 0.5), pos = at(W / 2, 388), color = Ink.GOLD, z = 45 }, box)
local bonus = Ink.text({ ruby = false, size = 13, align = 0, pos = at(290, 21), color = Ink.GOLD, z = 45 }, box)
local function now(): number return workspace:GetServerTimeNow() end
local wait_ = 0
local function claim(i: number) if os.clock() < wait_ then return end; wait_ = os.clock() + 0.6; Act:FireServer("irai", "take", i) end
-- 紙：形・しみ・破れ・釘は絵ごとに違う。p: 絵の中の、紙だけの大きさと、絵の全体
local PAPER = { { rot = -1.6, y = 46, p = { 374, 553, 426, 605 } }, { rot = 0.9, y = 43, p = { 410, 591, 462, 643 } }, { rot = 2.1, y = 47, p = { 376, 563, 428, 615 } } }
local cards: { any } = {}
for i, s in PAPER do
	local x = (i - 1) * 238 + CW / 2
	local c = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = at(x, s.y), Size = at(CW, CH), Rotation = s.rot, BackgroundTransparency = 1, ZIndex = 42 }, box)
	make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(CW * s.p[3] / s.p[1], CH * s.p[4] / s.p[2]), BackgroundTransparency = 1, Image = src("irai_kami" .. i), ZIndex = 42 }, c)
	local function text(o: any): any o.z = 45; o.color = o.color or DARK; return Ink.text(o, c) end
	local q: any = { f = c, rot = s.rot }
	q.face = make("ImageLabel", { Position = at(6, 13), Size = at(170, 113), BackgroundTransparency = 1, ImageRectSize = Vector2.new(512, 340), ZIndex = 43 }, c) -- 手配書の、墨の絵
	q.who = make("ImageLabel", { Position = at(172, 20), Size = at(36, 72), BackgroundTransparency = 1, Image = src("irai_in"), ImageRectSize = Vector2.new(128, 256), ZIndex = 44 }, c) -- 頼んだ人の印
	q.title = text({ size = 20, font = "b", align = 0, pos = at(14, 133) })
	q.text = text({ ruby = false, size = 12.5, align = 0, wide = CW - 16, lead = 1.4, pos = at(14, 160) })
	q.n = text({ ruby = false, size = 30, font = "b", align = 0, pos = at(14, 191) })
	q.seal = make("ImageLabel", { Name = "Seal", AnchorPoint = Vector2.new(0.5, 0.5), Position = at(104, 74), Size = at(94, 94), Rotation = -11, BackgroundTransparency = 1, Image = src("irai_in"), ImageRectSize = Vector2.new(256, 256), ZIndex = 46 }, c)
	q.big, q.push = make("UIScale", { Scale = 1 }, q.seal), make("UIScale", { Scale = 1 }, c)
	q.gift = make("Frame", { Position = at(12, 225), Size = at(190, 48), BackgroundTransparency = 1, ZIndex = 44 }, c)
	-- 礼のボタンは、紙の下の板の上に、離して置く
	q.b = Ink.button("礼を受け取る", x - 76, 336, 152, 38, box, function() claim(i) end, RED, 17)
	q.took = Ink.text({ ruby = false, size = 14, anchor = Vector2.new(0.5, 0.5), pos = at(x, 355), color = Ink.DIM, z = 45 }, box):set("受け取った")
	cards[i] = q
end
local bonusB = Ink.button("三つ納めた礼を受け取る", 225, 334, 240, 42, box, function() claim(4) end, RED, 17)
local paid = (require(Shared.Config) :: any).zeni -- 銭と番付を出している時だけ、「番付」が並ぶ
if paid then Ink.button("番付", 462, 0, 60, 38, box, function() Irai.close(); (require(script.Parent:WaitForChild("Banzuke")) :: any).open() end, nil, 15) end
Ink.button(paid and "知らせ" or "寄合の知らせ", paid and 526 or 462, 0, paid and 70 or 134, 38, box, function() Irai.close(); if Irai.news then Irai.news() end end, nil, 15)
Ink.button("戻る", 602, 0, 88, 38, box, function() Irai.close() end, nil, 16)
for _, o in box:GetDescendants() do if o:IsA("GuiObject") and o.ZIndex < 42 then o.ZIndex += 41 end end
local function put(f: any, t: { [string]: number })
	for _, o in f:GetChildren() do o:Destroy() end
	local l = {}
	for _, k in Forge.itemOrder do if t[k] then table.insert(l, k) end end
	if t.zeni then Ink.text({ ruby = false, size = 15, align = 1, anchor = Vector2.new(1, 1), pos = UDim2.new(1, 0, 0, -px(4)), color = DARK, z = 45 }, f):set(t.zeni .. "文"); local c = Hud.purse("zeni", 0, 0, px(24), f); c.AnchorPoint, c.Position, c.ZIndex = Vector2.new(1, 1), UDim2.new(1, -px(48), 0, -px(3)), 45 end
	for i, k in l do -- 絵の下に数。一つだけの時は、横に大きく
		local x = (i - 1) * 46
		Hud.icon(k, { Position = at(x, #l == 1 and 3 or 0), Size = at(#l == 1 and 40 or 35, #l == 1 and 40 or 35), ZIndex = 44 }, f)
		Ink.text({ ruby = false, size = #l == 1 and 18 or 13, align = #l == 1 and 0 or 0.5, anchor = Vector2.new(#l == 1 and 0 or 0.5, 0.5), pos = #l == 1 and at(46, 25) or at(x + 18, 40), color = DARK, z = 45 }, f):set("×" .. t[k])
	end
end
local shown = ""
-- 礼を受け取った瞬間：印が手前から落ちて、紙がへこみ、戻る
local function press(c: any)
	c.big.Scale, c.seal.ImageTransparency, c.face.ImageTransparency = 2.5, 1, 0
	Tween:Create(c.big, TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.93 }):Play()
	Tween:Create(c.seal, TweenInfo.new(0.09), { ImageTransparency = 0 }):Play()
	task.delay(0.13, function()
		Fx.sound("stamp", nil, 0.9, 0.85)
		c.push.Scale, c.f.Rotation = 0.95, c.rot + 1.6
		Tween:Create(c.big, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		Tween:Create(c.push, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		Tween:Create(c.f, TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = c.rot }):Play()
		Tween:Create(c.face, TweenInfo.new(0.3), { ImageTransparency = 0.62 }):Play()
	end)
end
local function draw()
	local r = List.read(me:GetAttribute("Irai"), now())
	local s = Well.left(now())
	left:set(r and (s >= 3600 and "あと" .. s // 3600 .. "時間で、貼り替え" or "あと" .. math.max(1, s // 60) .. "分で、貼り替え") or "……貼り替えている")
	local kl = {}
	for _, k in string.split(me:GetAttribute("Kyo") or "", ",") do if Forge.swords[k] then table.insert(kl, Forge.swords[k].name) end end
	kyo:set(#kl > 0 and "今日の刀　" .. table.concat(kl, "・") .. "　素材が二倍" or "")
	for i, c in cards do
		local o = r and r.list[i]
		c.f.Visible = o ~= nil
		c.b.o.Visible = o ~= nil and o.done and not o.got
		c.took:show(o and o.got and not r.all and 1 or 0)
		if not o then continue end
		local at_ = (table.find(INK, o.q.k) or 1) - 1
		c.face.Image = src("irai_sumi" .. at_ // 6 + 1)
		c.face.ImageRectOffset = Vector2.new(at_ % 2 * 512, at_ % 6 // 2 * 340)
		c.face.ImageTransparency = o.got and 0.62 or 0
		local w = (table.find(WHO, o.q.who) or 1) - 1
		c.who.ImageRectOffset = Vector2.new(256 + w % 6 * 128, w // 6 * 256)
		c.title:set(List.title(o.q, Yokai.list)); c.text:set(o.q.text)
		c.n:set(o.v .. "／" .. o.q.n)
		c.n:color(o.done and RED or DARK)
		c.seal.Visible = o.got
		if o.got and c.was == o.q.k and shade.Visible then press(c) end -- 開いて見ている間に受け取った時だけ
		c.was = not o.got and o.q.k or nil
		put(c.gift, List.gift(o.q))
	end
	local last = r and r.all and not r.bonus
	bonus:set(not r and "" or r.bonus and "今日の頼みは、片付いた" or (List.bonus.maga and "三つで玉鋼" or "三つ納めると、玉鋼") .. List.bonus.tama .. (List.bonus.zeni and "・" .. List.bonus.zeni .. "文" or List.bonus.maga and "" or "つ") .. (List.bonus.maga and "・まが玉" or ""))
	bonusB.o.Visible = last == true
	local a = Hud.gui.AbsoluteSize -- 小さな画面では縮め、大きな画面では板いっぱいに
	fit.Scale = math.clamp(math.min(a.X / px(W + 14), a.Y / px(H + 10)), 0.6, 1.3)
end
function Irai.open() Act:FireServer("irai", "look", 0); draw(); shade.Visible = true; Hud.deal = true; Fx.sound("paper", nil, 0.6) end
function Irai.close() if shade.Visible then shade.Visible = false; Hud.deal = false; Fx.sound("paper", nil, 0.4, 0.9) end end
function Irai.on(): boolean return shade.Visible end
function Irai.due(): boolean return List.due(me:GetAttribute("Irai"), now()) end
function Irai.shown(): string return shown end
me:GetAttributeChangedSignal("Irai"):Connect(function() if shade.Visible then draw() end end)
-- 礼を受け取った知らせ
function Irai.reply(i: number, got: { [string]: number })
	task.delay(i == 4 and 0 or 0.4, function() Fx.sound("bell", nil, 0.45, 1.2); Hud.got(got) end) -- 印の音の、後に鳴る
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
-- 刀が馴染み切った知らせ
function Irai.tame(k: string)
	if not Forge.swords[k] then return end
	turn += 1
	local t = turn
	shown = Forge.swords[k].name .. "が、なじんだ。鍛冶場で、ほかの刀に宿せる"
	note:set(shown); note:color(Ink.GOLD); note:fade(1, 0.2)
	Fx.sound("kin", nil, 0.4, 1.1)
	task.delay(6, function() if turn == t then note:fade(0, 0.5) end end)
end
return Irai
