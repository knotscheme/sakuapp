--!strict
-- 着せ替え：反物屋の奥の座敷に立たせて、回して眺める。右に並んだ衣の札を押すと、その場で着替わる。求める・着る
local Lighting = game:GetService("Lighting")
local RS, Run, UIS, Players = game:GetService("ReplicatedStorage"), game:GetService("RunService"), game:GetService("UserInputService"), game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local C, Outfit, Assets, Dress = require(Shared.Config), require(Shared.Outfit), require(Shared.Assets), require(Shared.Dress)
local Forge, Buff = require(Shared.Forge), require(Shared.Buff)
local Maga = require(Shared.Maga) :: any
local M = C.M
local function part(n: string): any return require(script.Parent:WaitForChild(n)) end
local Hud, Type, Fx, Puppet, Trial, Style = part("Hud"), part("Type"), part("Fx"), part("Puppet"), part("Trial"), part("Styles")
local make, px, pic = Hud.make, Hud.px, Hud.pic
local me = Players.LocalPlayer
local Act = RS:WaitForChild("Net"):WaitForChild("Act")
local Wardrobe = {}
local PAPER, INK, GOLD, WINE = Color3.fromRGB(232, 226, 212), Color3.fromRGB(12, 11, 13), Color3.fromRGB(214, 172, 96), Color3.fromRGB(70, 22, 18)
local UP = 2.8 -- 地面から体の中心まで（stud）
local gui = make("ScreenGui", { Name = "Wardrobe", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 2, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Hud.gui.Parent)
local pad = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 1 }, gui) -- なぞると回る
-- 明るい座敷でも左の字が読めるように、暗い帯を敷く。切り欠きのある画面でも、端まで届く別の幕に置く
local back = make("ScreenGui", { Name = "WardrobeDark", ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false, DisplayOrder = 1, Enabled = false }, Hud.gui.Parent)
local dark = make("Frame", { Size = UDim2.new(0, px(330), 1, 0), BackgroundColor3 = INK, BorderSizePixel = 0 }, back)
make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.16), NumberSequenceKeypoint.new(0.72, 0.26), NumberSequenceKeypoint.new(1, 1) }) }, dark)
local function reach() dark.Size = UDim2.new(0, px(330) + math.max(0, (back.AbsoluteSize.X - gui.AbsoluteSize.X) / 2), 1, 0) end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(reach)
local function text(o: any): any o.size = px(o.size); o.color = o.color or PAPER; return Type.new(gui, o) end
local name = text({ size = 40, font = "b", align = 0, pos = UDim2.fromOffset(px(26), px(64)), z = 4 })
local line = text({ size = 14, align = 0, wide = px(206), lead = 1.5, pos = UDim2.fromOffset(px(30), px(120)), z = 4 })
-- 説明の下：付いてくる刀・奥義・無双の名と、奥義の恵み（絵・名・効き目）
local set = make("Frame", { Size = UDim2.fromOffset(px(230), px(200)), BackgroundTransparency = 1, ZIndex = 4 }, gui)
local function word(size: number, x: number, y: number, color: Color3, s: string?): any
	local t = Type.new(set, { ruby = false, size = px(size), align = 0, pos = UDim2.fromOffset(px(x), px(y)), color = color, z = 4 })
	return s and t:set(s) or t
end
local DIM = Color3.fromRGB(176, 166, 148)
local rows = {}
for i = 1, 3 do rows[i] = { a = word(12, 0, (i - 1) * 18, DIM), b = word(14, 64, (i - 1) * 18 - 1, PAPER) } end
make("Frame", { Position = UDim2.fromOffset(0, px(57)), Size = UDim2.fromOffset(px(196), 1), BackgroundColor3 = GOLD, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 4 }, set)
word(12, 0, 61, GOLD, "奥義のバフ　仲間全員に " .. Buff.sec .. "秒")
local gifts = {}
for i = 1, Buff.max do
	local y = 79 + (i - 1) * 30
	local icon = make("ImageLabel", { Position = UDim2.fromOffset(0, px(y)), Size = UDim2.fromOffset(px(28), px(28)), BackgroundTransparency = 1, Image = "rbxassetid://" .. tostring((Assets.img :: any).buffs or 0), ImageRectSize = Vector2.new(192, 192), ZIndex = 4 }, set)
	gifts[i] = { icon = icon, a = word(13, 35, y - 1, PAPER), b = word(12, 35, y + 14, DIM) }
end
local state = text({ size = 14, anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, px(62), 1, -px(62)), color = GOLD, z = 4 })
local function button(s: string, at: UDim2, anchor: Vector2, w: number, h: number, go: () -> ()): any
	local o = make("TextButton", { AnchorPoint = anchor, Position = at, Size = UDim2.fromOffset(px(w), px(h)), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 3 }, gui)
	local ink = pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = INK, ImageTransparency = 0.12, ZIndex = 3 }, o)
	local t = Type.new(o, { ruby = false, size = px(16), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = PAPER, z = 4 }):set(s)
	o.Activated:Connect(go)
	return { o = o, ink = ink, t = t }
end
local cur: any = nil
local LIST = table.clone(Outfit.order)
local function shown(id: string): boolean local o = Outfit.of[id]; return not (o and o.dev) or table.find(string.split(me:GetAttribute("Skins") or "", ","), id) ~= nil end -- 開発者の姿は、開発者にだけ見える
table.insert(LIST, 1, "")
-- だれの衣か。頁を人ごとに分ける（開発者の姿は、ナナシの頁の終わりに）
local WHO = { { "nanashi", "ナナシ" }, { "yoko", "およう" } }
local function whoOf(id: string): string return id ~= "" and Outfit.of[id] and Outfit.of[id].char == "yoko" and "yoko" or "nanashi" end
local function page(who: string): { string } local l = {}; for _, id in LIST do if whoOf(id) == who and shown(id) then table.insert(l, id) end end; return l end
local function owned(id: string): boolean return id == "" or table.find(string.split(me:GetAttribute("Skins") or "", ","), id) ~= nil end
local function ready(id: string): boolean local o = Outfit.of[id]; return o == nil or o.after == nil or owned(o.after) end -- 先の衣（八章）がまだなら、求められない
local function far(id: string): boolean return not owned(id) and (not ready(id) or Outfit.of[id] ~= nil and Outfit.of[id].clear == 8) end -- およう本人が、まだ使えない
local wear = button("", UDim2.new(0.5, px(62), 1, -px(14)), Vector2.new(0.5, 1), 190, 42, function() Wardrobe.go() end)
local sword = button("刀を抜く", UDim2.new(0.5, px(214), 1, -px(14)), Vector2.new(0.5, 1), 104, 42, function() Wardrobe.draw() end)
button("奥義を見る", UDim2.new(0.5, -px(97), 1, -px(14)), Vector2.new(0.5, 1), 118, 42, function() Wardrobe.ougi() end)
button("戻る", UDim2.new(1, -px(12), 0, px(14)), Vector2.new(1, 0), 92, 36, function() Wardrobe.close() end)

-- 人の頁。右上、「戻る」の左に並べる。おようの衣が無い間は出さない
local tabs: { any } = {}
if #page("yoko") > 0 then
	for i, w in WHO do
		local q = button(w[2], UDim2.new(1, -px(112 + (#WHO - i) * 104), 0, px(14)), Vector2.new(1, 0), 98, 36, function() Wardrobe.who(w[1]) end)
		q.who = w[1]
		q.line = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -px(3)), Size = UDim2.new(0.62, 0, 0, 2), BackgroundColor3 = GOLD, BorderSizePixel = 0, ZIndex = 4 }, q.o)
		table.insert(tabs, q)
	end
end

-- お面屋の品を着け替える。終わって戻ると、同じ衣の前に立っている
if (require(Shared.Omen) :: any).on then button("お面・飾り", UDim2.new(1, -px(112 + #tabs * 104), 0, px(14)), Vector2.new(1, 0), 112, 36, function() Wardrobe.deck() end) end

-- 勾玉で替える。押し間違えないように、二度押して替える
local swap = button("", UDim2.new(0.5, px(62), 1, -px(62)), Vector2.new(0.5, 1), 250, 36, function() Wardrobe.swap() end)
Hud.purse("maga", px(22), px(4), px(28), swap.o).ZIndex = 4
local sure = 0
local function maga(): number local ok, t = pcall(function() return game:GetService("HttpService"):JSONDecode(me:GetAttribute("Mat") or "{}") end); return ok and t.maga or 0 end

-- 衣の札。その衣を着た姿の絵と名
local CW, CH = 80, 97
local rack = make("ScrollingFrame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -px(12), 0, px(58)), Size = UDim2.new(0, px(CW + 6), 1, -px(72)), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = GOLD, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.fromOffset(0, #LIST * px(CH + 8)), ZIndex = 3 }, gui) :: ScrollingFrame
local cards: { any } = {}
local seen = 0
rack:GetPropertyChangedSignal("CanvasPosition"):Connect(function() seen = rack.CanvasPosition.Y end)
for i, id in LIST do
	local o = make("TextButton", { Name = "Card", Position = UDim2.fromOffset(0, (i - 1) * px(CH + 8)), Size = UDim2.fromOffset(px(CW), px(CH)), BackgroundColor3 = INK, BackgroundTransparency = 0.08, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 3 }, rack)
	local edge = make("UIStroke", { Color = GOLD, Thickness = 1, Transparency = 0.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	local see = make("ImageLabel", { Size = UDim2.new(1, 0, 1, -px(20)), BackgroundTransparency = 1, Image = "rbxassetid://" .. tostring((Assets.img :: any)[id ~= "" and Outfit.of[id].pose or "hero_" .. (id ~= "" and Outfit.of[id].blade or "mumei") .. (id ~= "" and "_" .. id or "")] or 0), ScaleType = Enum.ScaleType.Crop, ZIndex = 4 }, o)
	local band = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, px(20)), BackgroundColor3 = INK, BackgroundTransparency = 0.1, BorderSizePixel = 0, ZIndex = 4 }, o)
	local t = Type.new(band, { ruby = false, size = px(12), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = PAPER, z = 5 }):set((Outfit.of[id] or Outfit.plain).name)
	local mark = make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -px(5), 0, px(5)), Size = UDim2.fromOffset(px(28), px(28)), BackgroundColor3 = WINE, BackgroundTransparency = 0.05, BorderSizePixel = 0, ZIndex = 5 }, o)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, mark)
	Type.new(mark, { ruby = false, size = px(14), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = PAPER, z = 6 }):set("着")
	local lock = make("Frame", { Name = "Lock", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -px(10)), Size = UDim2.new(1, 0, 0, px(24)), BackgroundColor3 = WINE, BackgroundTransparency = 0.12, BorderSizePixel = 0, ZIndex = 5 }, o) -- およう本人がまだの時の札
	Type.new(lock, { ruby = false, size = px(13), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = PAPER, z = 6 }):set("第八章の後")
	o.Activated:Connect(function() Wardrobe.pick(id) end)
	cards[i] = { id = id, o = o, edge = edge, see = see, t = t, mark = mark, lock = lock }
end
local bladeOf: (string) -> string
local function face()
	local id = cur.id
	local def = Outfit.of[id] or Outfit.plain
	local on = (me:GetAttribute("Skin") or "") == id
	local who = whoOf(id)
	for _, q in tabs do local at = q.who == who; q.t:color(at and GOLD or DIM); q.ink.ImageColor3 = at and WINE or INK; q.line.Visible = at end
	cur.last[who] = id
	name:set(def.name); line:set(def.line)
	local b = bladeOf(id)
	set.Position = UDim2.fromOffset(px(30), px(120) + line.h + px(9))
	for i, q in { { id ~= "" and "付く刀" or "差す刀", Forge.swords[b].name }, { "奥義", C.ougi.of[b].name }, { "無双", C.musou.of[b].name } } do rows[i].a:set(q[1]); rows[i].b:set(q[2]) end
	for i, q in gifts do
		local g = (Buff.blade[b] or {})[i]
		q.icon.Visible = g ~= nil
		q.a:set(g and Buff.of[g].name or ""); q.b:set(g and Buff.of[g].short or "")
		if g then local x, y = Buff.pic(g); q.icon.ImageRectOffset = Vector2.new(x, y) end
	end
	local sell = not owned(id)
	wear.t:set(on and "着ている" or not sell and "着る" or far(id) and "第八章の後に" or def.pass > 0 and "求める　" .. def.robux .. " Robux" or def.raid and "討伐でもらえる" or def.clear and "章を終えるともらえる" or "支度中")
	wear.t:color(on and GOLD or PAPER)
	wear.ink.ImageColor3 = not on and (not sell or def.pass > 0 and ready(id)) and WINE or INK
	local gem = sell and Maga.can(id) and ready(id)
	swap.o.Visible = gem
	state.f.Position = UDim2.new(0.5, px(62), 1, -px(gem and 104 or 62))
	if gem then
		local n = maga()
		local on2 = n >= Maga.cost
		if not on2 then sure = 0 end
		swap.t:set(sure > 0 and "もう一度押すと替わる" or on2 and "まが玉" .. Maga.cost .. "で替える" or "まが玉　" .. n .. "／" .. Maga.cost)
		swap.t:color(on2 and PAPER or DIM)
		swap.ink.ImageColor3 = on2 and Color3.fromRGB(22, 62, 50) or INK
	end
	local list = page(who)
	rack.CanvasSize = UDim2.fromOffset(0, #list * px(CH + 8))
	for _, c in cards do
		local here = c.id == id
		local i = table.find(list, c.id) or 0
		c.o.Visible = i > 0
		c.o.Position = UDim2.fromOffset(0, (math.max(i, 1) - 1) * px(CH + 8))
		c.edge.Thickness, c.edge.Transparency = here and 2 or 1, here and 0 or 0.65
		c.t:color(here and GOLD or PAPER)
		c.lock.Visible = far(c.id)
		c.see.ImageColor3 = far(c.id) and Color3.fromRGB(70, 66, 64) or here and Color3.new(1, 1, 1) or Color3.fromRGB(150, 146, 140)
		c.mark.Visible = c.id == (me:GetAttribute("Skin") or "")
		local high = workspace.CurrentCamera.ViewportSize.Y - px(72)
		if here and high > 0 then -- 選んだ札が、いつも見える所に
			local top = (i - 1) * px(CH + 8)
			seen = math.clamp(seen, math.max(0, top + px(CH) - high), top)
			rack.CanvasPosition = Vector2.new(0, seen)
		end
	end
	state:set(sell and def.raid and "正月の討伐の品と、祭り場の交換所で替える" or far(id) and "第八章を終えると、およう本人として遊べる" or sell and def.clear and "第六章を終えると、刀といっしょにもらえる" or sell and "一度求めれば、ずっと着られる。強さは変わらない" or (C :: any).ch8 and "持ち味　" .. Outfit.hito(id).line or "")
end
-- その衣に付いてくる刀。無ければ、いま差している刀
function bladeOf(id: string): string
	if id ~= "" and Outfit.of[id].blade then return Outfit.of[id].blade end
	for k, s in Forge.swords do if id ~= "" and s.outfit == id then return k end end
	local b = (me:GetAttribute("Blade") or "mumei") :: string
	return Forge.swords[b] and not Forge.swords[b].outfit and b or "mumei" -- ほかの衣に付く刀は、旅の衣には持たせない
end
local function dress()
	if cur.p then cur.p:destroy() end
	cur.p = Puppet.new("hero", nil, cur.id ~= "" and cur.id or nil)
	local b = bladeOf(cur.id)
	cur.p:wield(b); cur.p:deck((require(Shared.Omen) :: any).now(me, cur.id), me.UserId)
	for _, l in cur.lights do if l:GetAttribute("B") then (l:FindFirstChildOfClass("PointLight") :: any).Brightness = l:GetAttribute("B") * (cur.id == "kyubi" and 0.42 or 1) end end -- 白い衣は、強い灯で模様が飛ぶ
	cur.p:play(cur.out and Style[b].guard or "idle", { fade = 0, restart = true })
end
function Wardrobe.pick(id: string)
	if not cur or cur.id == id then return end
	cur.id = id; sure = 0
	cur.yaw, cur.v, cur.idle = 0.3, 0, 0 -- 着替えたら、正面から見せる
	Fx.sound("rustle", nil, 0.7)
	dress(); face()
end
function Wardrobe.step(n: number)
	if not cur then return end
	local l = page(whoOf(cur.id))
	Wardrobe.pick(l[((table.find(l, cur.id) or 1) - 1 + n) % #l + 1])
end
-- 人の頁を替える。前に見ていた衣、無ければ、持っている衣を選ぶ
function Wardrobe.who(who: string)
	if not cur or whoOf(cur.id) == who then return end
	local l = page(who)
	if #l == 0 then return end
	local go = cur.last[who]
	if not go then for _, id in l do if owned(id) then go = id; break end end end
	Wardrobe.pick(go or l[1])
end
function Wardrobe.draw()
	if not cur then return end
	cur.out = not cur.out
	sword.t:set(cur.out and "刀を納める" or "刀を抜く")
	Fx.sound(cur.out and "draw" or "sheathe", nil, 0.7)
	cur.p:play(cur.out and "draw" or "sheathe", { fade = 0.15, restart = true })
	cur.next = cur.out and Style[cur.p.blade or "mumei"].guard or "idle"
end
function Wardrobe.go()
	if not cur then return end
	local id = cur.id
	if owned(id) then if (me:GetAttribute("Skin") or "") ~= id then Fx.sound("rustle", nil, 0.9); Act:FireServer("equip", "skin", id) end
	elseif Outfit.of[id].pass > 0 and ready(id) then Act:FireServer("equip", "buy", id) end
end
function Wardrobe.swap()
	if not cur or owned(cur.id) or not Maga.can(cur.id) or not ready(cur.id) or maga() < Maga.cost then return end
	if sure == 0 then
		sure = os.clock(); face()
		local at = sure
		task.delay(4, function() if sure == at then sure = 0; if cur then face() end end end)
	elseif os.clock() - sure > 0.3 then -- 続けて触れただけでは、替わらない
		sure = 0
		Fx.sound("rustle", nil, 0.9)
		Act:FireServer("equip", "maga", cur.id)
	end
end
-- 奥義を見る：稽古場へ移り、終わって戻ると、同じ衣の前に立っている
function Wardrobe.ougi()
	if not cur then return end
	local id, done = cur.id, cur.done
	Wardrobe.close(true)
	Trial.open(bladeOf(id), function(b: string): boolean return Forge.swords[b].outfit == nil or owned(Forge.swords[b].outfit) end, function() Wardrobe.open(done, id) end, id, "ougi")
end
function Wardrobe.deck()
	if not cur then return end
	local id, done = cur.id, cur.done
	Wardrobe.close(true)
	part("Omenya").open(function() Wardrobe.open(done, id) end)
end
function Wardrobe.close(quiet: boolean?)
	local c = cur
	if not c then return end
	cur = nil
	c.p:destroy()
	for _, l in c.lights do l:Destroy() end
	gui.Enabled, back.Enabled, Hud.gui.Enabled, Trial.on = false, false, true, false
	Hud.film(false)
	if c.room then c.room.Parent = RS end
	for k, v in c.sky do (Lighting :: any)[k] = v end
	if c.air then c.air.Density = c.thick end
	if not quiet then c.done() end
end
function Wardrobe.open(done: () -> (), id: string?)
	if cur or Trial.on or not Trial.stage then return end
	-- 座敷は、開いている間だけ世界に置く。里からは見えない遠くにある
	local room = RS:FindFirstChild("Dress")
	local base = room and CFrame.new(-Dress.at[1] * M, Dress.at[3] * M, Dress.at[2] * M) or Trial.stage()
	if room then room.Parent = workspace end
	local air = Lighting:FindFirstChildOfClass("Atmosphere") :: Atmosphere?
	cur = { last = {}, id = id or me:GetAttribute("Skin") or "", base = base, done = done, yaw = 0.3, v = 0, lights = {}, out = false, idle = 0, room = room, air = air, thick = air and air.Density or 0, sky = { Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient } }
	if room then
		Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromRGB(84, 74, 66), Color3.fromRGB(84, 74, 66)
		if air then air.Density = 0 end
		for _, a in Dress.andon do
			local s = Fx.spot(base * (Vector3.new(-a[1], a[3], a[2] - 0.2) * M))
			local g = Instance.new("PointLight")
			g.Color, g.Brightness, g.Range, g.Shadows, g.Parent = Color3.fromRGB(255, 160, 86), 1.5, 15, false, s
			table.insert(cur.lights, s)
		end
	end
	for _, l in { { -1.8, 2.3, 2.6, Color3.fromRGB(255, 214, 170), 1.7, 20 }, { 2.8, 1.6, 2.2, Color3.fromRGB(255, 176, 108), 1.3, 18 }, { 0.6, 2.6, -1.7, Color3.fromRGB(150, 196, 226), 2.2, 20 } } do
		local s = Fx.spot(base * (Vector3.new(l[1], l[2], -l[3]) * M))
		local g = Instance.new("PointLight")
		g.Color, g.Brightness, g.Range, g.Shadows, g.Parent = l[4], l[5], l[6], false, s
		s:SetAttribute("B", l[5])
		table.insert(cur.lights, s)
	end
	Trial.on = true
	Hud.gui.Enabled, gui.Enabled, back.Enabled = false, true, true
	reach()
	Hud.film(true)
	sword.t:set("刀を抜く")
	Fx.sound("rustle", nil, 0.7)
	dress(); face()
end
function Wardrobe.now(): any return cur end
function Wardrobe.key(k: any): boolean
	if not cur then return false end
	if k == Enum.KeyCode.C or k == Enum.KeyCode.X or k == Enum.KeyCode.Backspace or k == Enum.KeyCode.ButtonB then Wardrobe.close()
	elseif k == Enum.KeyCode.A or k == Enum.KeyCode.Left or k == Enum.KeyCode.ButtonL1 then Wardrobe.step(-1)
	elseif k == Enum.KeyCode.D or k == Enum.KeyCode.Right or k == Enum.KeyCode.ButtonR1 then Wardrobe.step(1)
	elseif k == Enum.KeyCode.Q or k == Enum.KeyCode.ButtonL2 or k == Enum.KeyCode.ButtonR2 then Wardrobe.who(whoOf(cur.id) == "yoko" and "nanashi" or "yoko")
	elseif k == Enum.KeyCode.F or k == Enum.KeyCode.ButtonY then Wardrobe.draw()
	elseif k == Enum.KeyCode.E or k == Enum.KeyCode.ButtonX then Wardrobe.ougi()
	elseif k == Enum.KeyCode.Return or k == Enum.KeyCode.ButtonA then Wardrobe.go() end
	return true
end
local hold: any = nil
pad.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then hold = i.Position end end)
UIS.InputChanged:Connect(function(i)
	if not cur then return end
	if hold and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then
		local d = i.Position.X - hold.X
		hold = i.Position
		cur.yaw += d * 0.011; cur.v, cur.idle = d * 0.011 * 60, 0
	elseif i.KeyCode == Enum.KeyCode.Thumbstick2 and math.abs(i.Position.X) > 0.15 then cur.v, cur.idle = i.Position.X * 3, 0 end
end)
UIS.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then hold = nil end end)
for _, k in { "Skin", "Skins", "Mat" } do me:GetAttributeChangedSignal(k):Connect(function() if cur then face() end end) end
Run:BindToRenderStep("Wardrobe", Enum.RenderPriority.Camera.Value + 6, function(dt)
	if not cur then return end
	dt = math.min(dt, 0.1)
	cur.idle += dt
	if not hold then cur.v += ((cur.idle > 2.5 and 0.35 or 0) - cur.v) * math.min(1, dt * 3); cur.yaw += cur.v * dt end -- 手を離して少し経つと、ゆっくり回る
	if cur.next and cur.p:done() then cur.p:play(cur.next, { fade = 0.25 }); cur.next = nil end
	-- カメラを先に決める。後だと、尾や狐火が「遠くにいる」と見て消える。床ごと回すと布が振り回されるので、体の向きだけを回す
	local far = cur.base * (Vector3.new(0.35, 1.15, -4.1) * M)
	local cam = workspace.CurrentCamera
	cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 36
	cam.CFrame = CFrame.lookAt(far, cur.base * (Vector3.new(0, 0.93, 0) * M))
	cur.p:update(dt, cur.base * CFrame.Angles(0, cur.yaw, 0))
end)
return Wardrobe
