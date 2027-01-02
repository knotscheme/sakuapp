--!strict
-- 打ち直しの社：塔の巫女が、三本の刀から、伝説の一本を打つ画面。条件と素材は shared/Tou、渡すのはサーバー（Save.shin）
local RS, Players, Http, Tween = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("HttpService"), game:GetService("TweenService")
local Shared = RS:WaitForChild("Shared")
local T, Forge, Assets = require(Shared:WaitForChild("Tou")) :: any, require(Shared.Forge) :: any, require(Shared.Assets) :: any
local function part(n: string): any return require(script.Parent:WaitForChild(n)) end
local Hud, Fx, Ink, Styles = part("Hud"), part("Fx"), part("Ink"), part("Styles")
local make, px, pic, at, img = Hud.make, Hud.px, Hud.pic, Ink.at, Assets.img
local Act, me = RS:WaitForChild("Net"):WaitForChild("Act"), Players.LocalPlayer
local BAD = Color3.fromRGB(206, 92, 74)
local U: any = {}
local W, H = 736, 356
local shade = make("TextButton", { Name = "Miko", Size = UDim2.new(1, 400, 1, 200), Position = UDim2.fromOffset(-200, -100), BackgroundColor3 = Color3.fromRGB(9, 8, 8), BackgroundTransparency = 0.04, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 40 })
local box = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(W, H), BackgroundTransparency = 1, ZIndex = 1 }, shade)
local function read(k: string): any local ok, v = pcall(function() return Http:JSONDecode(me:GetAttribute(k) or "{}") end); return ok and v or {} end
local function id(n: string): string return "rbxassetid://" .. tostring(img[n] or 0) end
local function picture(n: string, p: any, parent: Instance): any
	local i = make("ImageLabel", { BackgroundTransparency = 1, Image = id(n), ScaleType = Enum.ScaleType.Fit, ZIndex = 3 }, parent)
	for k, v in p do i[k] = v end
	return i
end
local MID = Vector2.new(0.5, 0.5)
---------------------------------------------------------------- 左：四本の札
local cur, sure, waiting, playing = T.shinOrder[1], 0, false, false
local draw: () -> ()
Ink.text({ ruby = false, size = 21, font = "b", align = 0, pos = at(8, -4), z = 5 }, box):set("打ち直しの社")
local rows: { [string]: any } = {}
for i, k in T.shinOrder do
	local b = Ink.button("", 0, 34 + (i - 1) * 52, 150, 46, box, function() cur = k; sure = 0; Fx.sound("paper", nil, 0.4); draw() end)
	b.t:set("")
	rows[k] = { b = b,
		name = Ink.text({ ruby = false, size = 19, align = 0, pos = at(16, 11), z = 6 }, b.o),
		mark = Ink.text({ ruby = false, size = 12, align = 1, anchor = Vector2.new(1, 0), pos = at(140, 17), color = Ink.GOLD, z = 6 }, b.o) }
	rows[k].name:set(T.shin[k].name)
end
---------------------------------------------------------------- 右：刀の姿と、元になる三本、素材
picture("fx_asayake", { AnchorPoint = MID, Position = at(470, 66), Size = at(560, 190), ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.72, ZIndex = 2 }, box) -- 火の明かり
local blade = picture("sword_kaminari", { AnchorPoint = MID, Position = at(482, 66), Size = at(400, 160) }, box)
local name = Ink.text({ ruby = false, size = 40, font = "b", align = 0, pos = at(172, 2), z = 5 }, box)
local line = Ink.text({ ruby = false, size = 13, align = 0, pos = at(174, 138), z = 5 }, box)
local trait = Ink.text({ ruby = false, size = 12, align = 0, wide = 552, lead = 1.35, pos = at(174, 158), color = Ink.DIM, z = 5 }, box)
local function rule(y: number, s: string)
	pic("thin", { Position = at(168, y), Size = at(564, 4), ImageColor3 = Ink.GOLD, ImageTransparency = 0.5, ZIndex = 4 }, box)
	Ink.text({ ruby = false, size = 13, align = 0, pos = at(174, y + 7), color = Ink.GOLD, z = 5 }, box):set(s)
end
rule(192, "三本の刀を、＋" .. T.need.lv .. "まで鍛える　　刀は無くならない")
local from: { any } = {}
for i = 1, 3 do
	local f = make("Frame", { Position = at(172 + (i - 1) * 188, 218), Size = at(180, 40), BackgroundColor3 = Ink.INK, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 3 }, box)
	from[i] = { f = f, im = picture("", { Position = at(2, 2), Size = at(92, 36), ZIndex = 4 }, f),
		name = Ink.text({ ruby = false, size = 14, align = 0, pos = at(98, 3), z = 5 }, f), lv = Ink.text({ ruby = false, size = 13, align = 0, pos = at(98, 21), z = 5 }, f) }
	from[i].name.o.fit = px(78)
end
rule(264, "納める素材")
local ORDER = { "own", "hyakutou", "hidane", "tama", "zeni" }
local needs: { any } = {}
for i = 1, 5 do
	local f = make("Frame", { Position = at(172 + (i - 1) * 76, 288), Size = at(74, 66), BackgroundTransparency = 1, ZIndex = 3 }, box)
	needs[i] = { f = f, t = Ink.text({ ruby = false, size = 12, anchor = Vector2.new(0.5, 0), pos = at(37, 47), z = 5 }, f) }
end
local hint = Ink.text({ ruby = false, size = 12, align = 1, anchor = Vector2.new(1, 0), pos = at(W - 4, 271), color = Ink.GOLD, z = 5 }, box)
local go = Ink.button("打つ", 564, 298, 168, 50, box, function()
	if waiting then return end
	if os.clock() - sure > 4 then sure = os.clock(); Fx.sound("paper", nil, 0.5); draw(); task.delay(4.1, function() if shade.Visible and not playing then draw() end end) return end -- 二度押して決める
	waiting, sure = true, 0
	Act:FireServer("tou", "shin", cur)
	draw()
	task.delay(6, function() if waiting then waiting = false; draw() end end)
end, Ink.RED, 20)
Ink.button("閉じる", 632, -6, 100, 36, box, function() U.close() end, nil, 14)
local function place(k: string): string -- その素材は、どこで手に入るか
	local q = T.shin[cur]
	if k == q.item then return T.items[k] .. "は、塔の" .. q.f .. "階の主から" elseif k == "hidane" then return T.items[k] .. "は、塔の50階の主から" elseif k == "hyakutou" then return T.items[k] .. "は、塔の21階から上で" elseif k == "tama" then return "玉鋼が、まだ足りない" end
	return "銭が、まだ足りない"
end
function draw()
	local gear, mat, q = read("Gear"), read("Mat"), T.shin[cur]
	local def = Forge.swords[cur]
	for k, r in rows do
		local lack = T.lack(k, gear, mat)
		r.b.ink.ImageColor3 = k == cur and Ink.RED or Ink.INK
		r.name:color(k == cur and Ink.PAPER or gear[k] ~= nil and Ink.GOLD or Ink.DIM)
		r.mark:set(gear[k] ~= nil and "あり" or lack == nil and "打てる" or "")
	end
	local has, lack = gear[cur] ~= nil, T.lack(cur, gear, mat)
	blade.Image = id("sword_" .. cur); blade.ImageColor3 = has and Color3.new(1, 1, 1) or Color3.fromRGB(206, 200, 196)
	name:set(q.name); line:set(def.line); trait:set(def.trait)
	for i, k in q.from do
		local f, lv = from[i], gear[k]
		f.im.Image = id("sword_" .. k); f.im.ImageColor3 = lv and Color3.new(1, 1, 1) or Color3.fromRGB(80, 76, 74)
		f.name:set(Forge.swords[k].name); f.name:color(lv and Ink.PAPER or Ink.DIM)
		f.lv:set(not lv and "まだ無い" or lv >= T.need.lv and "＋" .. lv .. "　よし" or "＋" .. lv .. "／" .. T.need.lv); f.lv:color(lv and lv >= T.need.lv and Ink.GOLD or BAD)
	end
	local cost, short = T.cost(cur), nil
	for i, o in ORDER do
		local k = o == "own" and q.item or o
		local n, have, want = needs[i], mat[k] or 0, cost[k]
		if n.id ~= k then if n.im then n.im:Destroy() end; n.id = k; n.im = k == "zeni" and Hud.purse(k, px(14), 0, px(46), n.f) or Hud.icon(k, { AnchorPoint = Vector2.new(0.5, 0), Position = at(37, 0), Size = at(46, 46), ZIndex = 4 }, n.f) end
		if n.im:IsA("ImageLabel") then n.im.ImageColor3 = have >= want and Color3.new(1, 1, 1) or Color3.fromRGB(128, 120, 114) end
		n.t:set(math.min(have, 9999) .. "／" .. want); n.t:color(have >= want and Ink.PAPER or BAD)
		if have < want and not short then short = place(k) end
	end
	if not has and lack == "sword" or lack == "lv" then short = nil end
	local first: string? = nil
	for _, k in q.from do if gear[k] == nil then first = Forge.swords[k].name .. "を、まず手に入れる" break elseif gear[k] < T.need.lv then first = Forge.swords[k].name .. "を、鍛冶場で＋" .. T.need.lv .. "に" break end end
	hint:set(has and "もう、あなたの腰にある" or first or short or "すべて、そろった")
	go.o.Visible = not has
	local live = not has and lack == nil and not waiting and me:GetAttribute("Loaded") == true
	go.set(live)
	go.t:set(waiting and "……" or live and os.clock() - sure <= 4 and "もう一度押す" or "打つ")
end
---------------------------------------------------------------- 打つ場面：三本が炎に溶けて重なり、三度の槌で、一本になる
local stage = make("TextButton", { AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ClipsDescendants = true, ZIndex = 20 }, shade)
local C0 = UDim2.fromScale(0.5, 0.46) -- 槌の落ちる所
local function off(x: number, y: number): UDim2 return C0 + at(x, y) end
local heat = picture("fx_asayake", { AnchorPoint = MID, Position = off(0, 70), Size = at(1100, 520), ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 1, ZIndex = 21 }, stage)
local fire: { any } = {} -- 奥と手前の、燃える火
for i = 1, 7 do fire[i] = picture("fx_honoo", { AnchorPoint = Vector2.new(0.5, 1), Position = off(-360 + i * 90, i % 2 == 0 and 205 or 225), Size = at(210, i % 2 == 0 and 250 or 200), ImageRectSize = Vector2.new(256, 256), ImageTransparency = 1, ZIndex = i % 2 == 0 and 22 or 29 }, stage) end
local art = picture("", { AnchorPoint = MID, Position = C0, Size = at(620, 480), ImageTransparency = 1, ZIndex = 23 }, stage)
local three: { any } = {}
for i = 1, 3 do three[i] = picture("", { AnchorPoint = MID, ImageRectSize = Vector2.new(1000, 196), ImageTransparency = 1, ZIndex = 24 }, stage) end
local core = picture("fx_hinode_halo", { AnchorPoint = MID, Position = C0, Size = at(10, 10), ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 1, ZIndex = 25 }, stage)
local ring = picture("fx_bu_ieji", { AnchorPoint = MID, Position = C0, ImageRectSize = Vector2.new(512, 512), ImageRectOffset = Vector2.new(0, 512), ImageTransparency = 1, ZIndex = 25 }, stage)
local work = picture("", { AnchorPoint = MID, Position = C0, Size = at(640, 138), ImageRectSize = Vector2.new(1000, 216), ImageTransparency = 1, ZIndex = 26 }, stage)
local burst = make("ImageLabel", { AnchorPoint = MID, Position = C0, Size = at(10, 10), BackgroundTransparency = 1, Image = id("fx_hit"), ImageRectSize = Vector2.new(512, 512), ImageTransparency = 1, ZIndex = 27 }, stage)
local white = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 28 }, stage)
local done = Ink.text({ ruby = false, size = 64, font = "b", anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0.5, px(72)), z = 30, alpha = 0 }, stage)
local said = Ink.text({ ruby = false, size = 15, anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0.5, px(150)), color = Ink.GOLD, z = 30, alpha = 0 }, stage)
local over = false
local function tw(o: any, t: number, p: any, e: Enum.EasingStyle?, d: Enum.EasingDirection?) Tween:Create(o, TweenInfo.new(t, e or Enum.EasingStyle.Quad, d or Enum.EasingDirection.Out), p):Play() end
local embers: { any } = {}
local function ember(n: number, color: Color3, wide: number) -- 下から舞い上がる火の粉
	for _ = 1, n do
		local s, x = 2 + math.random() * 4, 0.5 + (math.random() - 0.5) * wide
		local e = picture("fx_hit", { AnchorPoint = MID, Position = UDim2.fromScale(x, 0.62 + math.random() * 0.3), Size = at(s * 9, s * 9), ImageRectOffset = Vector2.new(512, 512), ImageRectSize = Vector2.new(512, 512), ImageColor3 = color, ImageTransparency = 0.1, ZIndex = 29 }, stage)
		table.insert(embers, e)
		local t = 1.1 + math.random() * 1.5
		tw(e, t, { Position = UDim2.fromScale(x + (math.random() - 0.5) * 0.22, 0.02 + math.random() * 0.4), ImageTransparency = 1 }, Enum.EasingStyle.Sine)
		task.delay(t, function() e:Destroy() end)
	end
end
local SEAT = { { -215, -105 }, { 215, -105 }, { 0, 118 } }
function U.forged(k: string?)
	waiting = false
	if not k or not T.shin[k] then draw() return end
	local q, st = T.shin[k], Styles[k]
	cur, playing, over = k, true, false
	stage.Visible = true
	done:show(0); said:show(0); done:set(q.name); said:set(Forge.swords[k].line)
	art.Image, art.ImageTransparency, art.Size, art.ImageColor3 = id("fx_og_" .. k), 1, at(420, 320), Color3.new(1, 1, 1)
	work.Image, work.ImageTransparency, work.Size = id("sword_" .. k), 1, at(900, 194)
	heat.ImageTransparency, core.ImageTransparency, core.Size = 1, 1, at(10, 10)
	for i, im in three do
		im.Image, im.Position, im.Size, im.Rotation, im.ImageTransparency, im.ImageColor3 = id("sword_" .. q.from[i]), off(SEAT[i][1], SEAT[i][2]), at(360, 72), ({ 12, -12, 0 })[i], 1, Color3.new(1, 1, 1)
	end
	task.spawn(function()
		Fx.sound("bell", nil, 0.5, 0.8)
		for i, im in three do -- 三本が、闇に浮かぶ
			tw(im, 0.5, { ImageTransparency = 0 }); task.wait(0.22); Fx.sound("sheathe", nil, 0.35, 0.9 + i * 0.07)
		end
		task.wait(0.35)
		Fx.sound("surge", nil, 0.7, 0.9); tw(heat, 0.9, { ImageTransparency = 0.1 }); for _, f in fire do tw(f, 0.8, { ImageTransparency = 0.12 }) end
		task.spawn(function() local n = 0; while stage.Visible and fire[1].ImageTransparency < 1 or n < 6 do n += 1; for i, f in fire do local c = (n + i * 5) % 16; f.ImageRectOffset = Vector2.new(c % 4 * 256, c // 4 * 256) end; task.wait(0.06) end end)
		for i, im in three do -- 炎に溶けながら、真ん中へ寄る
			tw(im, 1.0, { ImageColor3 = Color3.fromRGB(255, 176, 96), Position = off(SEAT[i][1] * 0.35, SEAT[i][2] * 0.5) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		end
		for _ = 1, 5 do ember(7, Color3.fromRGB(255, 150, 62), 0.5); task.wait(0.2) end
		for i, im in three do -- 一度の槌で、一本ずつ重なる
			local c = (Styles[q.from[i]] or st).color
			tw(im, 0.1, { Position = C0, Rotation = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(0.1)
			Fx.sound("anvil", nil, 1, 0.9 + i * 0.05); Fx.haptic(i == 3)
			im.ImageTransparency = 1
			burst.Size, burst.ImageTransparency, burst.Rotation, burst.ImageColor3 = at(60, 60), 0, i * 47, c
			tw(burst, 0.34, { Size = at(430 + i * 60, 430 + i * 60), ImageTransparency = 1 })
			core.ImageTransparency = 0
			core.Size = at(380 + i * 130, 300 + i * 90); tw(core, 0.5, { Size = at(260 + i * 90, 150 + i * 50) })
			ring.Size, ring.ImageTransparency, ring.Rotation = at(90, 90), 0.05, i * 70; tw(ring, 0.5, { Size = at(480 + i * 90, 480 + i * 90), ImageTransparency = 1, Rotation = i * 70 + 40 })
			for _, f in fire do local w, h = f.Size.X.Offset, f.Size.Y.Offset; f.Size = UDim2.fromOffset(w, h * 1.45); tw(f, 0.4, { Size = UDim2.fromOffset(w, h) }) end
			stage.Position = UDim2.new(0.5, px((i % 2 * 2 - 1) * 7), 0.5, px(5)); tw(stage, 0.28, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Elastic)
			ember(16, c, 0.34)
			task.wait(0.5)
		end
		tw(heat, 0.3, { ImageTransparency = 1 }); for _, f in fire do tw(f, 0.3, { ImageTransparency = 1 }) end; tw(core, 0.45, { Size = at(4, 4) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) -- 灯が、ふっと小さくなる
		task.wait(0.75)
		white.BackgroundColor3, white.BackgroundTransparency = st.core, 0
		Fx.sound("kin", nil, 1, 0.8); Fx.sound("slam", nil, 0.7, 0.8); Fx.haptic(true)
		core.ImageTransparency = 1
		work.ImageTransparency, work.ImageColor3 = 0, Color3.new(1, 1, 1); tw(work, 1.4, { Size = at(760, 164) })
		art.ImageTransparency = 0.05; tw(art, 1.6, { Size = at(700, 540) }); tw(white, 0.8, { BackgroundTransparency = 1 })
		ember(34, st.hot, 1)
		task.wait(0.5)
		done:fade(1, 0.5, 0.1); task.wait(0.6)
		said:fade(1, 0.8, 0.02); tw(art, 2.2, { ImageTransparency = 0.62 })
		over = true
		while stage.Visible and playing do ember(3, st.color, 1); task.wait(0.3) end
	end)
end
local function finish() if over then over = false; playing = false; stage.Visible = false; for _, e in embers do if e.Parent then e:Destroy() end end; embers = {}; draw() end end
stage.Activated:Connect(finish)
for _, k in { "Mat", "Gear", "Loaded" } do me:GetAttributeChangedSignal(k):Connect(function() if shade.Visible and not playing then draw() end end) end
function U.open()
	local gear, mat = read("Gear"), read("Mat")
	for _, k in T.shinOrder do if T.lack(k, gear, mat) == nil then cur = k break end end -- 打てる刀があれば、それから見せる
	sure = 0; shade.Visible = true; Hud.deal = true; Fx.sound("paper", nil, 0.6); draw()
end
function U.pick(k: string) cur = k; draw() end
function U.close() if playing then finish() return end; if shade.Visible then shade.Visible = false; Hud.deal = false; Fx.sound("paper", nil, 0.4, 0.9) end end
function U.isOpen(): boolean return shade.Visible end
return U
