--!strict
-- 書き物。物語（挿絵・朗読・映像）、妖怪図鑑、拾った手紙、人物をまとめた一冊
local RS, Players, Sounds = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("SoundService")
local Shared = RS:WaitForChild("Shared")
local Tale, Letters, Stage, Assets, Yokai = require(Shared.Tale), require(Shared.Letters), require(Shared.Stage) :: any, require(Shared.Assets) :: any, require(Shared.Yokai) :: any
local Hud, Type, Fx, Book = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Type")), require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Book")) :: any
local make, px, pic = Hud.make, Hud.px, Hud.pic
local me = Players.LocalPlayer
-- film: 里にいる時だけ入る。{ 章, 場面… } を流して、終わると呼び返す
local Tome = { film = nil :: (({ number }, () -> ()) -> ())?, jo = nil :: (() -> ())? } -- jo: 序章へ発つ（里にいる時だけ）
local PAPER, INK, DARK, GOLD, RED, FADE = Color3.fromRGB(232, 226, 212), Color3.fromRGB(12, 11, 13), Color3.fromRGB(34, 26, 20), Color3.fromRGB(214, 172, 96), Color3.fromRGB(150, 38, 28), Color3.fromRGB(120, 104, 84)
local W, H, L = 640, 330, 170
local shade = make("TextButton", { Size = UDim2.new(1, 400, 1, 200), Position = UDim2.fromOffset(-200, -100), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.18, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 40 })
local box = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(px(W), px(H)), BackgroundTransparency = 1, ZIndex = 41 }, shade)
local function text(o: any, parent: Instance): any o.size = px(o.size); if o.wide then o.wide = px(o.wide) end; o.color = o.color or DARK; o.z = o.z or 43; return Type.new(parent, o) end
local function button(s: string, x: number, y: number, w: number, parent: Instance, color: Color3, go: () -> (), h: number?): any
	local o = make("TextButton", { Position = UDim2.fromOffset(px(x), px(y)), Size = UDim2.fromOffset(px(w), px(h or 42)), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 43 }, parent)
	local ink = pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = color, ImageTransparency = 0.05, ZIndex = 43 }, o)
	local t = text({ ruby = "all", size = 16, anchor = Vector2.new(0.5, 0.5), pos = UDim2.new(0.5, 0, 0.5, px(3)), color = PAPER, z = 44 }, o):set(s)
	o.Activated:Connect(go)
	return { o = o, ink = ink, t = t }
end
local function sheet(x: number, w: number): any
	local f = make("Frame", { Position = UDim2.fromOffset(px(x), 0), Size = UDim2.fromOffset(px(w), px(H)), BackgroundColor3 = Color3.fromRGB(232, 222, 196), BorderSizePixel = 0, Visible = false, ZIndex = 41 }, box)
	make("UIStroke", { Color = Color3.fromRGB(120, 98, 68), Transparency = 0.3, Thickness = 2 }, f)
	return f
end
local function done(): number return me:GetAttribute("Admin") == true and Stage.last or Stage.done(me:GetAttribute("Cleared")) end
local function can(c: any): boolean -- 読めるか。番号の無い章（陽子編）は、終えた印で見る
	if c.key then return me:GetAttribute("Admin") == true or table.find(string.split(tostring(me:GetAttribute("Cleared") or ""), ","), c.key) ~= nil end
	return done() >= c.need
end
local function img(n: string): string return "rbxassetid://" .. (Assets.img[n] or 0) end
local tabs, pages, now = {}, {}, "tale"
local show: (string) -> ()

---------------------------------------------------------------- 物語：目次
pages.tale = sheet(L + 6, W - L - 6)
text({ size = 26, font = "b", ruby = false, align = 0, ink = true, pos = UDim2.fromOffset(px(22), px(14)) }, pages.tale):set("物語")
local roll = make("ScrollingFrame", { Position = UDim2.fromOffset(px(8), px(56)), Size = UDim2.fromOffset(px(448), px(H - 62)), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = px(4), ScrollBarImageColor3 = RED, CanvasSize = UDim2.fromOffset(0, px(#Tale.list * 66)), ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 42 }, pages.tale)
local rows: { any } = {}
local open: (number, number?) -> ()
for i, c in Tale.list do
	local y = (i - 1) * 66
	local o = make("TextButton", { Position = UDim2.fromOffset(px(6), px(y)), Size = UDim2.fromOffset(px(432), px(60)), BackgroundColor3 = Color3.fromRGB(214, 202, 172), BackgroundTransparency = 0.25, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 42 }, roll)
	local p = make("ImageLabel", { Position = UDim2.fromOffset(px(4), px(1)), Size = UDim2.fromOffset(px(72), px(58)), BackgroundTransparency = 1, Image = img("tale_" .. c.pages[#c.pages].v), ZIndex = 43 }, o)
	local a = text({ size = 13, ruby = false, align = 0, ink = true, pos = UDim2.fromOffset(px(90), px(10)), color = RED }, o):set(c.head or "ナナシ編　" .. (i == 1 and "序章" or "第" .. c.no .. "章"))
	local b = text({ size = 22, font = "b", ruby = false, align = 0, ink = true, pos = UDim2.fromOffset(px(90), px(27)) }, o)
	local d = text({ size = 13, ruby = false, align = 1, ink = true, anchor = Vector2.new(1, 0.5), pos = UDim2.new(1, -px(16), 0.5, 0), color = FADE }, o)
	o.Activated:Connect(function() open(i) end)
	rows[i] = { o = o, p = p, a = a, b = b, d = d }
end
local function drawTale()
	for i, c in Tale.list do
		local on, r = can(c), rows[i]
		r.b:set(on and c.name or "？？？"); r.b:color(on and DARK or FADE)
		r.d:set(on and "読む" or "この章を終えると、記される"); r.d:color(on and RED or FADE)
		r.p.ImageColor3, r.p.ImageTransparency = on and Color3.new(1, 1, 1) or Color3.new(0, 0, 0), on and 0 or 0.72
	end
end

---------------------------------------------------------------- 物語：読む（左に挿絵、右に文）
local read = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(232, 222, 196), BorderSizePixel = 0, Visible = false, ZIndex = 45 }, box)
make("UIStroke", { Color = Color3.fromRGB(120, 98, 68), Transparency = 0.3, Thickness = 2 }, read)
local plate = make("ImageLabel", { Position = UDim2.fromOffset(px(8), px(8)), Size = UDim2.fromOffset(px(392), px(314)), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 46 }, read)
local rHead = text({ size = 12, ruby = false, align = 0, ink = true, pos = UDim2.fromOffset(px(412), px(14)), color = RED, z = 46 }, read)
local rName = text({ size = 22, font = "b", ruby = false, align = 0, ink = true, wide = 216, pos = UDim2.fromOffset(px(412), px(30)), z = 46 }, read)
local rBody = text({ size = 15, align = 0, lead = 1.55, ink = true, wide = 214, pos = UDim2.fromOffset(px(412), px(66)), z = 46 }, read)
local rLeft = text({ size = 13, align = 0, lead = 1.5, ink = true, wide = 214, pos = UDim2.fromOffset(px(412), px(196)), color = RED, z = 46 }, read)
local cur, leaf, voice, reading = 1, 1, nil :: Sound?, false
local jB: any, vB: any, fB: any, pB: any, nB: any
local turn: (number) -> ()
local function hush()
	reading = false
	if voice then voice:Destroy(); voice = nil; if Fx.talk then Fx.talk(0) end end
	if vB then vB.t:set("声で聴く") end
end
local function speak()
	local q = Tale.list[cur].pages[leaf]
	if voice then voice:Destroy() end
	reading = true
	vB.t:set("声を止める")
	local id = Assets.snd["vo_tale_" .. q.v]
	if not id then hush() return end
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.Parent = "rbxassetid://" .. id, 1, Sounds
	voice = s
	s.Ended:Connect(function() -- 読み終えたら、次の頁へ
		if voice ~= s then return end
		if Tale.list[cur].pages[leaf + 1] then task.wait(0.9); if voice == s then turn(leaf + 1); speak() end else hush() end
	end)
	if Fx.under then Fx.under() end
	if Fx.talk then s.SoundGroup = Fx.speech; Fx.talk(90) end -- 読み終えるか、止めるまで
	s:Play()
	task.delay(6, function() if voice == s and s.TimeLength == 0 then hush(); vB.t:set("声は支度中") end end) -- 届かない時は、黙ったままにしない
end
function turn(n: number)
	local c = Tale.list[cur]
	if not c.pages[n] then return end
	leaf = n
	local q = c.pages[n]
	plate.Image = img("tale_" .. q.v)
	rHead:set((c.head or "ナナシ編　" .. (cur == 1 and "序章" or "第" .. c.no .. "章")) .. "　" .. c.name .. "　　" .. n .. " / " .. #c.pages)
	rName:set(q.t)
	rBody:set(q.s)
	rLeft:set(n == #c.pages and c.left or "")
	for _, k in { 1, 0.93, 0.87, 0.8 } do -- 下のボタンに掛からないように、字を詰める
		rBody.o.size, rLeft.o.size = px(15 * k), px(13 * k); rBody:draw(); rLeft:draw()
		local y = px(66) + rBody.h + px(8)
		rLeft.f.Position = UDim2.fromOffset(px(412), y)
		if y + (n == #c.pages and c.left and rLeft.h or 0) < px(H - 96) then break end
	end
	pB.o.Visible, nB.o.Visible = n > 1, n < #c.pages
	jB.o.Visible = cur == 1 and (require(game:GetService("ReplicatedStorage").Shared.Config) :: any).jo == true and Tome.jo ~= nil
	vB.o.Visible = Assets.snd["vo_tale_" .. q.v] ~= nil -- 声の無い章は、字だけ
	Fx.sound("paper", nil, 0.4)
end
jB = button("序章を遊ぶ", 28, H - 46, 110, read, RED, function() Tome.asobu() end, 40) -- 序章だけ：手ほどきを、もう一度
vB = button("声で聴く", 412, H - 90, 106, read, Color3.fromRGB(58, 40, 26), function() if reading then hush() else speak() end end, 40)
function Tome.watch()
	hush()
	local f = Tale.list[cur].film
	if not Tome.film then fB.t:set("里で見られる"); task.delay(1.6, function() fB.t:set("映像を見る") end) return end
	local i, n = cur, leaf
	shade.Visible = false; Hud.book = false
	Tome.film(f, function() Tome.open(true); open(i, n) end)
end
function Tome.asobu() hush(); if not Tome.jo then return end; shade.Visible = false; Hud.book = false; Tome.jo() end
fB = button("映像を見る", 522, H - 90, 110, read, RED, function() Tome.watch() end, 40)
pB = button("前へ", 412, H - 46, 70, read, INK, function() local r = reading; hush(); turn(leaf - 1); if r then speak() end end, 40)
nB = button("次へ", 486, H - 46, 70, read, INK, function() local r = reading; hush(); turn(leaf + 1); if r then speak() end end, 40)
button("戻る", 562, H - 46, 70, read, INK, function() hush(); read.Visible = false; drawTale() end, 40)
for _, o in read:GetDescendants() do if o:IsA("GuiObject") and o.ZIndex < 46 then o.ZIndex += 4 end end
function open(i: number, n: number?)
	local c = Tale.list[i]
	if not c then return end
	if not can(c) then Fx.sound("rustle", nil, 0.3) return end
	cur = i
	read.Visible = true
	turn(n or 1)
end

---------------------------------------------------------------- 手紙・人物：左に名、右に中身
local function list(key: string, title: string, n: number, name: (number) -> string?, draw: (number, any) -> (), build: (any) -> any): any
	local f = sheet(L + 6, W - L - 6)
	pages[key] = f
	text({ size = 26, font = "b", ruby = false, align = 0, ink = true, pos = UDim2.fromOffset(px(18), px(14)) }, f):set(title)
	local cnt = text({ size = 13, ruby = false, align = 0, ink = true, pos = UDim2.fromOffset(px(86), px(26)), color = RED }, f)
	local r = make("ScrollingFrame", { Position = UDim2.fromOffset(px(10), px(54)), Size = UDim2.fromOffset(px(156), px(H - 62)), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = px(3), ScrollBarImageColor3 = RED, CanvasSize = UDim2.fromOffset(0, px(n * 34)), ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 42 }, f)
	local view = make("Frame", { Position = UDim2.fromOffset(px(176), px(14)), Size = UDim2.fromOffset(px(276), px(H - 28)), BackgroundTransparency = 1, ZIndex = 42 }, f)
	local v = build(view)
	local o: any = { at = 0, item = {} }
	for i = 1, n do
		local b = make("TextButton", { Position = UDim2.fromOffset(0, px((i - 1) * 34)), Size = UDim2.fromOffset(px(150), px(32)), BackgroundColor3 = Color3.fromRGB(70, 22, 18), BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 43 }, r)
		o.item[i] = { b = b, t = text({ size = 14, ruby = false, align = 0, ink = true, anchor = Vector2.new(0, 0.5), pos = UDim2.new(0, px(8), 0.5, 0), z = 44 }, b) }
		b.Activated:Connect(function() o.pick(i) end)
	end
	function o.pick(i: number)
		if not o.item[i] then return end
		o.at = i
		local got = 0
		for k, q in o.item do
			local s = name(k)
			if s then got += 1 end
			q.t:set(s or "？？？"); q.t:color(k == i and PAPER or s and DARK or FADE)
			q.b.BackgroundTransparency = k == i and 0.1 or 1
		end
		cnt:set(got .. " / " .. n)
		draw(i, v)
		Fx.sound("paper", nil, 0.35)
	end
	function o.draw() if o.at == 0 then for k = 1, n do if name(k) then o.at = k break end end end; o.pick(math.max(1, o.at)) end
	return o
end
local lists: { [string]: any } = {}
local function has(id: string): boolean return done() >= Letters.list[id].ch or table.find(string.split(me:GetAttribute("Read") or "", ","), id) ~= nil end
lists.letter = list("letter", "手紙", #Letters.order, function(i) local id = Letters.order[i]; return has(id) and Letters.list[id].name or nil end, function(i, v)
	local id = Letters.order[i]
	local q, on = Letters.list[id], has(id)
	v.where:set(on and q.at or ""); v.a:set(on and q.a or ""); v.b:set(on and q.b or "まだ、拾っていない。")
	for _, k in { 1, 0.9, 0.8, 0.72 } do
		v.a.o.size, v.b.o.size = px(24 * k), px(15 * math.max(k, 0.8)); v.a:draw(); v.b:draw()
		local y = px(34)
		v.a.f.Position = UDim2.new(0.5, 0, 0, y); y += v.a.h + px(12)
		v.line.Position = UDim2.new(0.5, 0, 0, y); y += px(14)
		v.b.f.Position = UDim2.new(0.5, 0, 0, y)
		if y + v.b.h < px(H - 40) then break end
	end
	v.line.Visible = on
end, function(f)
	return {
		where = text({ size = 12, ruby = false, ink = true, anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0, px(6)), color = RED }, f),
		a = text({ size = 24, lead = 1.45, ink = true, anchor = Vector2.new(0.5, 0), wide = 270, pos = UDim2.new(0.5, 0, 0, px(34)) }, f),
		line = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(px(170), 1), BackgroundColor3 = FADE, BorderSizePixel = 0, ZIndex = 43 }, f),
		b = text({ size = 15, lead = 1.6, ink = true, anchor = Vector2.new(0.5, 0), wide = 272, color = Color3.fromRGB(70, 54, 42) }, f),
	}
end)
local function word(i: number): string? local s = nil :: string?; for _, q in Tale.folk[i].of do if done() >= q[1] and (not q[3] or can({ key = q[3] })) then s = q[2] end end; return s end
lists.folk = list("folk", "人物", #Tale.folk, function(i) return word(i) and Tale.folk[i].name or nil end, function(i, v)
	local q, s = Tale.folk[i], word(i)
	v.p.Image = img(q.img)
	local hero = string.sub(q.img, 1, 5) == "hero_" -- 姿絵は周りの余白が広いので、人の所だけを出す
	v.p.ImageRectOffset, v.p.ImageRectSize = Vector2.new(hero and 104 or 0, hero and 108 or 0), Vector2.new(hero and 440 or 0, hero and 608 or 0)
	v.p.ImageColor3, v.p.ImageTransparency = (s and not q.shade) and Color3.new(1, 1, 1) or Color3.new(0, 0, 0), s and 0 or 0.7
	v.n:set(s and q.name or "？？？"); v.r:set(s and q.role or ""); v.b:set(s or "まだ、知らない。")
end, function(f)
	return {
		p = make("ImageLabel", { Position = UDim2.fromOffset(0, px(4)), Size = UDim2.fromOffset(px(112), px(150)), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 43 }, f),
		n = text({ size = 28, font = "b", ruby = false, align = 0, ink = true, pos = UDim2.fromOffset(px(122), px(44)) }, f),
		r = text({ size = 13, ruby = false, align = 0, ink = true, pos = UDim2.fromOffset(px(124), px(84)), color = RED }, f),
		b = text({ size = 15, align = 0, lead = 1.65, ink = true, wide = 266, pos = UDim2.fromOffset(px(4), px(166)) }, f),
	}
end)

---------------------------------------------------------------- つながりの図
pages.web = sheet(L + 6, W - L - 6)
text({ size = 26, font = "b", ruby = false, align = 0, ink = true, pos = UDim2.fromOffset(px(22), px(10)) }, pages.web):set("つながり")
text({ size = 11, ruby = "all", align = 0, ink = true, pos = UDim2.fromOffset(px(140), px(23)), color = RED }, pages.web):set(Hud.touch and "指で動かす。二本の指で大きく。丸を押す" or "引いて動かす。輪で大きく。丸を押す")
lists.web = require(script.Parent:WaitForChild("Web") :: any).new({ make = make, px = px, text = text, img = img, done = done, open = can, word = word, page = pages.web, w = W - L - 6, h = H, live = function() return shade.Visible and pages.web.Visible and not read.Visible end })
do
	local x = 16
	for _, q in { { "家族", RED, 3 }, { "知り合い", DARK, 1.4 }, { "まだ分からない", FADE, 0 }, { "妖怪にされた人", RED, -1 } } do
		if q[3] > 0 then make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(px(x), px(H - 15)), Size = UDim2.fromOffset(px(20), px(q[3])), BackgroundColor3 = q[2], BorderSizePixel = 0, ZIndex = 43 }, pages.web)
		elseif q[3] == 0 then for k = 0, 2 do make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(px(x + k * 8), px(H - 15)), Size = UDim2.fromOffset(px(4), px(2)), BackgroundColor3 = q[2], BorderSizePixel = 0, ZIndex = 43 }, pages.web) end
		else
			local o = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(px(x + 5), px(H - 15)), Size = UDim2.fromOffset(px(13), px(13)), BackgroundTransparency = 1, ZIndex = 43 }, pages.web)
			make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, o); make("UIStroke", { Color = RED, Thickness = px(2) }, o)
		end
		local t = text({ size = 11, ruby = "all", align = 0, ink = true, pos = UDim2.fromOffset(px(x + 25), px(H - 21)) }, pages.web):set(q[1])
		x += 25 + t.w / px(1) + 14
	end
end
button("全体", W - L - 6 - 78, 8, 68, pages.web, INK, function() Fx.sound("paper", nil, 0.3); lists.web.all() end, 32)
---------------------------------------------------------------- 表紙の札
local TABS = { { "tale", "物語" }, { "yokai", "妖怪図鑑" }, { "letter", "手紙" }, { "folk", "人物" }, { "web", "つながり" } }
function show(k: string)
	if k == "yokai" then
		if #Yokai.order == 0 then return end
		shade.Visible = false
		Book.back = function() Tome.open(true) end
		Book.open(true)
		return
	end
	now = k
	for n, f in pages do f.Visible = n == k end
	for _, b in tabs do b.b.ink.ImageColor3 = b.k == k and Color3.fromRGB(70, 22, 18) or INK; b.b.t:color(b.k == k and GOLD or PAPER) end
	if k == "tale" then drawTale() else lists[k].draw() end
end
for i, q in TABS do tabs[i] = { k = q[1], b = button((Hud.touch and "" or i .. "　") .. q[2], 0, 36 + (i - 1) * 50, 160, box, INK, function() Fx.sound("paper", nil, 0.4); show(q[1]) end) } end
function Tome.open(on: boolean)
	hush()
	read.Visible = false
	shade.Visible = on
	Hud.book = on
	if on then Fx.sound("paper", nil, 0.6); show(now) else Book.back = nil end
end
button("閉じる", 0, H - 46, 160, box, INK, function() Tome.open(false) end)
Hud.bookPick = function(i: number)
	if not shade.Visible then Book.pick(i) return end
	if read.Visible then if i == 1 then turn(leaf - 1) elseif i == 2 then turn(leaf + 1) end return end
	if TABS[i] then show(TABS[i][1]) end
end
-- 右上の札
local tag = make("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -px(10), 0, px(10)), Size = UDim2.fromOffset(px(112), px(34)), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false })
pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = INK, ImageTransparency = 0.25, ZIndex = 1 }, tag)
text({ ruby = false, size = 13, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = PAPER, z = 2 }, tag):set(Hud.touch and "書き物" or "B　書き物")
tag.Activated:Connect(function() Tome.open(true) end)
function Tome.tab(on: boolean, y: number) tag.Visible = on and not Hud.hush; tag.Position = UDim2.new(1, -px(10), 0, px(y)) end
function Tome.key()
	if Book.on() then Book.close() elseif shade.Visible then if read.Visible then hush(); read.Visible = false; drawTale() else Tome.open(false) end
	elseif tag.Visible and not Hud.choosing() then Tome.open(true) end
end
-- 拾った紙を読む。読んだ物は、手紙に残る
function Hud.letter(id: string)
	local q = Letters.list[id]
	Hud.paper(q.a, q.b)
	if Tome.keep then Tome.keep(id) end
end
for _, k in { "Cleared", "Read", "Admin" } do me:GetAttributeChangedSignal(k):Connect(function() if shade.Visible and not read.Visible then show(now) end end) end
Tome.read, Tome.web = open, lists.web
function Tome.at(): number return read.Visible and shade.Visible and cur or 0 end -- いま読んでいる章
-- 戦いが始まった時など、どの頁からでも閉じる
function Tome.shut() Book.back = nil; if Book.on() then Book.open(false) end; if shade.Visible then Tome.open(false) end end
return Tome :: any
