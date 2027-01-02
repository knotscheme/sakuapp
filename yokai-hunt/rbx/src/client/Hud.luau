--!strict
-- 画面の表示：墨の筆跡と明朝。余白を広く取り、ボタンと文字を重ねない
local Players, Tween, UIS, RS = game:GetService("Players"), game:GetService("TweenService"), game:GetService("UserInputService"), game:GetService("ReplicatedStorage")
local Voice = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Voice"))
local Assets = require(RS:WaitForChild("Shared"):WaitForChild("Assets"))
local Type = require(script.Parent:WaitForChild("Type"))
local Words = require(RS.Shared:WaitForChild("Words"))
local Buff = require(RS.Shared:WaitForChild("Buff"))
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.ZIndexBehavior = "Magagari", false, true, Enum.ZIndexBehavior.Sibling
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local full = Instance.new("ScreenGui") -- 幕や縁の暗さは、画面の丸みや切り欠きまで覆う
full.Name, full.ResetOnSpawn, full.ScreenInsets, full.DisplayOrder, full.ZIndexBehavior = "MagagariFull", false, Enum.ScreenInsets.None, -1, Enum.ZIndexBehavior.Sibling
full.Parent = gui.Parent
local Hud = { gui = gui, press = {} :: { [string]: (boolean) -> () }, turn = nil :: ((number, number) -> ())?, calm = true }
local PAPER, INK, RED, GOLD, FLAME = Color3.fromRGB(232, 226, 212), Color3.fromRGB(12, 11, 13), Color3.fromRGB(172, 40, 30), Color3.fromRGB(214, 172, 96), Color3.fromRGB(255, 96, 48)
local touch = UIS.TouchEnabled and not UIS.MouseEnabled
Hud.touch = touch
local cam = workspace.CurrentCamera
local K = touch and 1 or math.clamp(cam.ViewportSize.Y / 760, 1, 1.7) -- 大きな画面では、字も大きく
local function px(n: number): number return math.floor(n * K + 0.5) end
local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class) :: any
	for k, v in props do o[k] = v end
	o.Parent = parent or gui
	return o
end
local SHEET: { [string]: { number } } = { disc = { 0, 0, 384, 384 }, enso = { 384, 0, 384, 384 }, glow = { 768, 0, 256, 256 }, band = { 0, 400, 1024, 192 }, bar = { 0, 604, 1024, 96 }, thin = { 0, 712, 1024, 48 } }
-- 絵が届くまでの代わり：同じ場所に、角の丸い図形で描く
local plain: { [any]: string } = {}
local kept: { [any]: { parts: { any }, links: { any } } } = {}
local function sketch(o: any, n: string, bad: boolean)
	local old = kept[o]
	if old then
		for _, q in old.parts do q:Destroy() end
		for _, q in old.links do q:Disconnect() end
	end
	kept[o] = nil
	o.BackgroundTransparency = 1
	if not bad then return end
	local round = n == "disc" or n == "enso" or n == "glow"
	local list: { any } = { make("UICorner", { CornerRadius = UDim.new(round and 1 or 0.5, 0) }, o) }
	local line = (n == "enso" or n == "glow") and make("UIStroke", { Thickness = n == "enso" and 2.5 or 5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o) or nil
	if line then table.insert(list, line) end
	if n == "band" then table.insert(list, make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.16, 0.15), NumberSequenceKeypoint.new(0.84, 0.15), NumberSequenceKeypoint.new(1, 1) }) }, o)) end
	local function sync()
		if line then line.Color, line.Transparency = o.ImageColor3, n == "glow" and 0.4 + 0.6 * o.ImageTransparency or o.ImageTransparency
		else o.BackgroundColor3, o.BackgroundTransparency = o.ImageColor3, o.ImageTransparency end
	end
	sync()
	kept[o] = { parts = list, links = { o:GetPropertyChangedSignal("ImageColor3"):Connect(sync), o:GetPropertyChangedSignal("ImageTransparency"):Connect(sync) } }
end
local function pic(n: string, props: { [string]: any }, parent: Instance?): any
	local q = SHEET[n]
	local o = make("ImageLabel", { BackgroundTransparency = 1, ImageTransparency = 0, Image = "rbxassetid://" .. Assets.img.ui, ImageRectOffset = Vector2.new(q[1], q[2]), ImageRectSize = Vector2.new(q[3], q[4]) }, parent)
	for k, v in props do o[k] = v end
	plain[o] = n
	if Type.bad then sketch(o, n, true) end
	return o
end
Hud.make, Hud.px, Hud.pic = make, px, pic
table.insert(Type.onChange, function(bad: boolean) for o, n in plain do if o.Parent then sketch(o, n, bad) else plain[o], kept[o] = nil, nil end end end)
local function text(o: any, parent: Instance?): any
	o.size = px(o.size)
	if o.wide then o.wide = px(o.wide) end
	o.color = o.color or PAPER
	return Type.new(parent or gui, o)
end
-- 筆で引いた棒。減った分は、遅れて消える
local function bar(w: number, h: number, pos: UDim2, color: Color3, parent: Instance, kind: string?): any
	local b = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(w, h), Position = pos }, parent)
	pic(kind or "bar", { Size = UDim2.new(1, px(10), 1, px(6)), Position = UDim2.fromOffset(-px(5), -px(3)), ImageColor3 = INK, ImageTransparency = 0.25, ZIndex = 1 }, b)
	local function clip(c: Color3, z: number): (Frame, ImageLabel)
		local f = make("Frame", { BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.fromScale(1, 1), ZIndex = z }, b)
		return f, pic(kind or "bar", { Size = UDim2.fromOffset(w, h), ImageColor3 = c, ZIndex = z }, f)
	end
	local g = clip(Color3.fromRGB(206, 188, 150), 2)
	local f, i = clip(color, 3)
	return { b = b, f = f, g = g, i = i, v = 1 }
end
local function set(q: any, v: number)
	v = math.clamp(v, 0, 1)
	if math.abs(q.v - v) < 0.001 then return end
	q.v = v
	Tween:Create(q.f, TweenInfo.new(0.10), { Size = UDim2.fromScale(v, 1) }):Play()
	Tween:Create(q.g, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.35), { Size = UDim2.fromScale(v, 1) }):Play()
end

-- 自分：左上（Roblox のボタンの下）
local MW = touch and 176 or px(270)
local me = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(MW, px(50)), Position = UDim2.fromOffset(px(26), touch and 64 or px(66)) })
Hud.body = me
local hpB = bar(MW, px(11), UDim2.new(), Color3.fromRGB(190, 52, 40), me)
local kiB = bar(MW * 0.8, px(5), UDim2.fromOffset(0, px(18)), GOLD, me, "thin")
local airB = bar(MW * 0.62, px(4), UDim2.fromOffset(0, px(27)), Color3.fromRGB(168, 200, 132), me, "thin") -- 息。満ちている時は隠す
airB.b.Visible = false
local airT = 0
function Hud.breath(v: number, out: boolean)
	if v < 0.999 then airT = os.clock() end
	airB.b.Visible = os.clock() - airT < 0.5
	if not airB.b.Visible and airB.v == 1 then return end
	airB.v = v
	airB.f.Size, airB.g.Size = UDim2.fromScale(v, 1), UDim2.fromScale(v, 1)
	airB.i.ImageColor3 = out and Color3.fromRGB(196, 84, 60) or Color3.fromRGB(168, 200, 132)
end
kiB.g.Visible = false
local kiText = text({ size = 12, align = 0, pos = UDim2.fromOffset(0, px(26)), alpha = 0.9 }, me)
local lifeText = text({ size = 12, align = 0, pos = UDim2.fromOffset(0, px(44)), alpha = 0.75 }, me)
local drinkN: any = nil
function Hud.me(hp: number, drinks: number, top: number?)
	set(hpB, hp / (top or 100))
	if drinkN then drinkN:set(tostring(drinks)) else kiB.drinks = drinks end
end
-- 奥義の恵み：体力の右に、丸い絵と残りの秒。触れると、効き目の説明が下に出る。list: Buff.live の並び
do
	local cells: { [string]: any } = {}
	local D = touch and 34 or px(38)
	local X0 = MW + px(14)
	local card = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(X0 - px(6), D + px(18)), Size = UDim2.fromOffset(px(236), px(58)), Visible = false, ZIndex = 12 }, me)
	local back = make("Frame", { BackgroundColor3 = INK, BackgroundTransparency = 0.12, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 12 }, card)
	make("UICorner", { CornerRadius = UDim.new(0, px(4)) }, back)
	make("UIStroke", { Color = GOLD, Transparency = 0.5, Thickness = 1 }, back)
	local head = text({ size = 14, align = 0, pos = UDim2.fromOffset(px(12), px(8)), color = GOLD, z = 13 }, card)
	local body = text({ size = 12, align = 0, pos = UDim2.fromOffset(px(12), px(30)), wide = 214, z = 13 }, card)
	local shown: string?, till = nil, 0
	local function open(id: string)
		if shown == id then shown = nil; card.Visible = false return end
		local d = Buff.of[id]
		shown, till = id, os.clock() + 6
		head:set(d.name); body:set(d.say)
		card.Size = UDim2.fromOffset(px(236), px(40) + body.h)
		card.Visible = true
	end
	Hud.buffCard = open
	function Hud.buffs(list: { { id: string, at: number } })
		local now, on = workspace:GetServerTimeNow(), {}
		for i, v in list do
			on[v.id] = true
			local q = cells[v.id]
			if not q then
				local x, y = Buff.pic(v.id)
				local b = make("ImageButton", { BackgroundTransparency = 1, AutoButtonColor = false, Size = UDim2.fromOffset(D, D), AnchorPoint = Vector2.new(0.5, 0.5), Image = "rbxassetid://" .. ((Assets.img :: any).buffs or 0), ImageRectOffset = Vector2.new(x, y), ImageRectSize = Vector2.new(192, 192), ZIndex = 5 }, me)
				local pop = make("UIScale", { Scale = 1.7 }, b)
				Tween:Create(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				q = { b = b, n = text({ size = 12, align = 0.5, pos = UDim2.new(0.5, 0, 1, px(1)), z = 6 }, b) }
				b.Activated:Connect(function() open(v.id) end)
				cells[v.id] = q
			end
			q.b.Position = UDim2.fromOffset(X0 + D * 0.5 + (i - 1) * (D + px(9)), D * 0.5 - px(8))
			local left = v.at - now
			q.n:set(tostring(math.clamp(math.ceil(left), 1, Buff.sec)))
			q.b.ImageTransparency = left < 5 and 0.35 - 0.35 * math.cos(left * math.pi * 2) or 0 -- 切れる前は、明滅する
		end
		for id, q in cells do if not on[id] then q.b:Destroy(); cells[id] = nil; if shown == id then shown = nil; card.Visible = false end end end
		if shown and os.clock() > till then shown = nil; card.Visible = false end
	end
end
-- 仲間：自分の下に、アイコン・名前・体力を小さく並べる。list: { { id, name, hp, top, down } }
local mates: { any } = {}
function Hud.party(list: { any })
	for i, d in list do
		local q = mates[i]
		if not q then
			local f = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(MW, 24), Position = UDim2.new(0, 0, 0, px(64) + (i - 1) * 27) }, me)
			local face = make("ImageLabel", { Size = UDim2.fromOffset(22, 22), BackgroundColor3 = INK, BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 2 }, f)
			make("UICorner", { CornerRadius = UDim.new(1, 0) }, face)
			local edge = make("UIStroke", { Color = GOLD, Transparency = 0.35, Thickness = 1 }, face)
			-- 名前には絵の字に無い字もあるので、標準の文字で出す
			local n = make("TextLabel", { Position = UDim2.fromOffset(29, -2), Size = UDim2.fromOffset(MW - 30, 15), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextSize = 13, TextStrokeTransparency = 0.55, Font = Enum.Font.SourceSansSemibold, ZIndex = 2 }, f)
			q = { f = f, face = face, edge = edge, n = n, hp = bar(MW * 0.62, 6, UDim2.fromOffset(29, 15), Color3.fromRGB(190, 52, 40), f) }
			mates[i] = q
		end
		q.f.Visible = true
		q.f.Position = UDim2.new(0, 0, 0, px(64) + (i - 1) * (#list > 3 and 21 or 27))
		q.id = d.id
		q.face.Image = "rbxthumb://type=AvatarHeadShot&id=" .. math.max(1, d.id) .. "&w=48&h=48"
		q.face.ImageColor3 = d.down and Color3.fromRGB(90, 86, 84) or Color3.new(1, 1, 1)
		q.edge.Color = d.down and Color3.fromRGB(190, 52, 40) or GOLD
		q.n.Text = d.name .. (d.down and "　倒れた" or "")
		q.n.TextColor3 = d.down and Color3.fromRGB(206, 92, 74) or Color3.fromRGB(232, 226, 212)
		set(q.hp, d.down and 0 or d.hp / d.top)
	end
	for i = #list + 1, #mates do mates[i].f.Visible = false end
	Hud.mates = #list
end
-- 仲間の合いの手を、その人の体力の横に出す（姿が見えない所にいても分かる）
function Hud.mateSay(id: number, s: string, stamp: number?)
	for _, q in mates do
		if q.id ~= id or not q.f.Visible then continue end
		if q.say then q.say:Destroy() end
		local o = make("Frame", { Position = UDim2.new(1, px(4), 0, -px(3)), Size = UDim2.fromOffset(px(118), px(28)), BackgroundTransparency = 1, ZIndex = 6 }, q.f)
		q.say = o
		pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = INK, ImageTransparency = 0.12, ZIndex = 6 }, o)
		make("TextLabel", { Position = UDim2.fromOffset(px(10), 0), Size = UDim2.new(1, -px(20), 1, 0), BackgroundTransparency = 1, Text = stamp and Words.say(stamp, Players.LocalPlayer.LocaleId) or s, TextTruncate = Enum.TextTruncate.AtEnd, TextSize = px(14), TextColor3 = PAPER, Font = Enum.Font.SourceSansSemibold, ZIndex = 7 }, o)
		task.delay(4, function() if q.say == o then q.say = nil end; o:Destroy() end)
	end
end
-- v: 0〜1, mode: "fill"=溜め中 "ready"=満ちた "on"=無双中
local gauge = ""
function Hud.gauge(v: number, mode: string)
	kiB.f.Size = UDim2.fromScale(math.clamp(v, 0, 1), 1)
	local blink = 0.5 + 0.5 * math.sin(os.clock() * 7)
	kiB.i.ImageColor3 = mode == "on" and FLAME or mode == "ready" and GOLD:Lerp(Color3.new(1, 1, 1), blink * 0.7) or GOLD
	if gauge ~= mode then
		gauge = mode
		kiText:color(mode == "fill" and PAPER or GOLD)
	end
	kiText:set((mode == "on" and "無双" or mode == "ready" and (touch and "奥義を放てる" or "E　奥義を放てる") or touch and "" or "奥義の気") .. (touch and "" or "　水 " .. (kiB.drinks or 0) .. "（R）"))
	if Hud.pad then
		local b = Hud.pad.musou
		b.fill.Size = UDim2.fromScale(1, mode == "ready" and 1 or v)
		b.fillI.ImageColor3 = mode == "on" and Color3.fromRGB(196, 44, 22) or mode == "ready" and Color3.fromRGB(176, 118, 30) or Color3.fromRGB(104, 78, 34)
		b.ring.ImageColor3 = mode == "fill" and PAPER or GOLD
		b.glow.ImageTransparency = mode == "fill" and 1 or 0.15 + 0.5 * blink
		b.word:set(mode == "on" and "無双" or "奥義")
		b.live = mode ~= "fill"
	end
end
-- 強敵：スマホでは上、大きな画面では下
local BW = touch and 330 or px(560)
local bf = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(BW, px(44)), Position = touch and UDim2.new(0.55, 0, 0, 12) or UDim2.new(0.5, 0, 1, -px(84)), Visible = false })
local bossName = text({ size = 19, font = "b", align = 0, pos = UDim2.fromOffset(px(2), 0) }, bf):set("赤鬼")
local bhB = bar(BW, px(9), UDim2.fromOffset(0, px(27)), RED, bf)
local pb = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(BW, px(4)), Position = UDim2.fromOffset(0, px(41)) }, bf)
local ppF = pic("thin", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0, 1), ImageColor3 = GOLD }, pb)
function Hud.boss(vis: boolean, hp: number, max: number, posture: number, lives: number, name: string?, post: boolean?)
	bossName:set(name or "赤鬼")
	pb.Visible = name == nil or post == true
	bf.Visible = vis
	set(bhB, hp / math.max(1, max))
	ppF.Size = UDim2.fromScale(math.clamp(posture / 100, 0, 1), 1)
	ppF.ImageColor3 = posture > 75 and FLAME or GOLD
	lifeText:set(vis and name == nil and (lives > 1 and ("あと" .. (lives - 1) .. "回まで倒れてよい") or "次に倒れたら終わり") or "")
end
-- 大きな題字：墨の一筆の上に、筆文字
local bigF = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.34), Size = UDim2.fromOffset(px(560), px(110)) })
local bigInk = pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = INK, ImageTransparency = 1, ZIndex = 1 }, bigF)
local bigG = make("UIGradient", { Transparency = NumberSequence.new(0) }, bigInk)
local big = text({ size = 52, font = "b", anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), space = 1.12, alpha = 0, z = 3 }, bigF)
local sub = text({ size = 17, anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 1, px(4)), space = 1.12, alpha = 0, z = 3 }, bigF)
local bigId = 0
-- 景色だけを見せる間：題字のほかを、すべて片付ける。戻す時は、元の所へ
local shelf: { Instance } = {}
function Hud.scene(on: boolean)
	local home = bigF.Parent
	if on and #shelf == 0 then
		for _, o in home:GetChildren() do if o ~= bigF and o:IsA("GuiObject") then table.insert(shelf, o) end end
		for _, o in shelf do o.Parent = nil end
	elseif not on then
		for _, o in shelf do pcall(function() o.Parent = home end) end -- 片付けている間に消えた物は、戻さない
		shelf = {}
	end
end
function Hud.title(a: string, b: string, sec: number)
	bigId += 1
	local id = bigId
	big.o.size = px((utf8.len(a) or 4) > 6 and 40 or 52)
	big:show(0); sub:show(0)
	big:set(a); sub:set(b)
	bigF.Size = UDim2.fromOffset(math.max(px(300), big.w * 1.7), px(110))
	bigInk.ImageTransparency = 0.18
	bigG.Transparency = NumberSequence.new(0)
	bigG.Offset = Vector2.zero
	task.spawn(function() -- 筆が左から走る
		local t = 0
		while t < 0.32 and bigId == id do
			t += task.wait()
			local h = math.clamp(t / 0.32, 0.02, 0.97)
			bigG.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(h, 0), NumberSequenceKeypoint.new(math.min(0.99, h + 0.02), 1), NumberSequenceKeypoint.new(1, 1) })
		end
		if bigId == id then bigG.Transparency = NumberSequence.new(0) end
	end)
	big:fade(1, 0.35, 0.05); sub:fade(1, 0.8, 0.03)
	task.delay(sec, function()
		if bigId ~= id then return end
		big:fade(0, 0.9); sub:fade(0, 0.9)
		Tween:Create(bigInk, TweenInfo.new(1), { ImageTransparency = 1 }):Play()
	end)
end
-- 下の短い知らせ
local tip = text({ size = 16, anchor = Vector2.new(0.5, 0), pos = UDim2.new(touch and 0.5 or 0.5, 0, 0, touch and 92 or px(120)), wide = touch and 330 or 620 })
function Hud.tip(s: string) tip:set(s) end
-- 幕と、縁の暗さ・赤み
local veil = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0, ZIndex = 50, BorderSizePixel = 0 }, full)
-- 準備中の進み具合と誤りは、ロード画面（first/Loading）へ渡す
local cover = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Loading", 10)
local ready = false
function Hud.loading(v: number, s: string) if cover and not ready then cover:SetAttribute("V", v); cover:SetAttribute("Text", s) end end
function Hud.fault(m: string) if cover and not ready then cover:SetAttribute("Err", m) end end
function Hud.veil(v: number, sec: number)
	if cover and not ready then cover:SetAttribute("V", 1); cover:SetAttribute("Done", true) end
	ready = true
	Tween:Create(veil, TweenInfo.new(sec), { BackgroundTransparency = v }):Play()
end
local edges = {}
for i, r in { 0, 90, 180, 270 } do
	local side = r % 180 == 0
	local f = make("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, BackgroundTransparency = 0, Size = side and UDim2.fromScale(0.34, 1) or UDim2.fromScale(1, 0.36), AnchorPoint = Vector2.new(r == 180 and 1 or 0, r == 270 and 1 or 0), Position = UDim2.fromScale(r == 180 and 1 or 0, r == 270 and 1 or 0), ZIndex = 0 }, full)
	make("UIGradient", { Rotation = r, Color = ColorSequence.new(Color3.new(0, 0, 0)), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.35, 0.8), NumberSequenceKeypoint.new(0.7, 0.95), NumberSequenceKeypoint.new(1, 1) }) }, f)
	edges[i] = f
end
local dark = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1 }, full)
local flash = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = RED, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1 }, full)
function Hud.flash(c: Color3?, a: number)
	flash.BackgroundColor3, flash.BackgroundTransparency = c or RED, a
	Tween:Create(flash, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()
end
-- 語り：下に一行ずつ。スマホでは左の指とボタンの間に置く
local line = text({ size = touch and 16 or 20, lead = 1.5, anchor = Vector2.new(0.5, 1), pos = touch and UDim2.new(0.43, 0, 1, -18) or UDim2.new(0.5, 0, 1, -px(104)), wide = touch and 300 or 640, alpha = 0 })
local sayId, skip, saying = 0, false, false
-- 「@名前」は、声のある台詞（shared/Voice）
Hud.speak = nil :: ((string) -> ())?
function Hud.say(list: { string }, done: (() -> ())?, each: ((number) -> ())?) -- each：何行目かが出た時に呼ぶ（人の動きを、言葉に合わせる）
	sayId += 1
	local id = sayId
	saying, skip = true, false
	if #list == 0 then line:fade(0, 0.25) end -- 話の途中で離れた時、出ていた行を残さない
	local function hold(sec: number)
		local t = 0
		while t < sec and not skip and sayId == id do t += task.wait() end
		skip = false
	end
	task.spawn(function()
		for i, s in list do
			if sayId ~= id then return end
			if each then each(i) end
			local v = string.sub(s, 1, 1) == "@" and Voice[string.sub(s, 2)] or nil
			if v and Hud.speak then Hud.speak(string.sub(s, 2)) end
			line:show(0)
			line:set(v and v[1] or s)
			line:fade(1, 0.35, 0.022)
			hold(v and math.max(2.4, v[2] + 0.2) or 1.9 + (utf8.len(s) or 20) * 0.12)
			if sayId ~= id then return end
			line:fade(0, 0.25)
			task.wait(0.3)
		end
		if sayId == id then saying = false; if done then done() end end
	end)
end
function Hud.talking(): boolean return saying end
function Hud.next(): boolean -- 話の途中なら、次の行へ送る
	if saying then skip = true end
	return saying
end
-- 拾った紙。どこかを押すと閉じる
local shade = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.3, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 20 })
local paper = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -px(12)), BackgroundColor3 = Color3.fromRGB(232, 222, 196), BorderSizePixel = 0, ZIndex = 21 }, shade)
make("UIStroke", { Color = Color3.fromRGB(120, 98, 68), Transparency = 0.3, Thickness = 2 }, paper)
local pBody = text({ size = 30, lead = 1.45, anchor = Vector2.new(0.5, 0), wide = 440, color = Color3.fromRGB(20, 15, 12), ink = true, z = 22 }, paper)
local pLine = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.new(1, -px(60), 0, 1), BackgroundColor3 = Color3.fromRGB(120, 98, 68), BackgroundTransparency = 0.4, BorderSizePixel = 0, ZIndex = 22 }, paper)
local pNote = text({ size = 18, lead = 1.55, anchor = Vector2.new(0.5, 0), wide = 440, color = Color3.fromRGB(52, 38, 28), ink = true, z = 22 }, paper)
local pClose = text({ ruby = false, size = 14, anchor = Vector2.new(0.5, 0), z = 22 }, paper):set(touch and "画面を押して閉じる" or "Q で閉じる")
-- 絵の貼り紙：画面いっぱいに大きく。押すたびに次の一枚へめくり、終わりで閉じる
local poster = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -px(18)), BackgroundTransparency = 1, Visible = false, ZIndex = 21 }, shade)
make("UIStroke", { Color = Color3.fromRGB(46, 26, 18), Thickness = px(4) }, poster)
local posterT = text({ size = 17, anchor = Vector2.new(0.5, 0.5), pos = UDim2.new(0.5, 0, 1, -px(20)), z = 22 }, shade)
local pages: { any } = {}
local function page()
	local q = table.remove(pages, 1)
	if not q then shade.Visible = false; return end
	local V = gui.AbsoluteSize
	local k = math.min((V.Y - px(64)) / q[3], V.X * 0.82 / q[2]) -- 絵の縦横のまま、画面に収まる一番大きい所まで
	poster.Image, poster.Size = "rbxassetid://" .. tostring((Assets.img :: any)[q[1]] or 0), UDim2.fromOffset(q[2] * k, q[3] * k)
	posterT:set((q[4] and q[4] .. "　　" or "") .. (#pages > 0 and (touch and "押すと次へ" or "Q で次へ") or touch and "押して閉じる" or "Q で閉じる"))
end
-- list: { 絵の名, 横, 縦, 下に添える言葉? } …
function Hud.poster(list: { any })
	pages = table.clone(list)
	paper.Visible, poster.Visible, posterT.f.Visible, shade.BackgroundTransparency, shade.Visible = false, true, true, 0.12, true
	page()
end
shade.Activated:Connect(function() if poster.Visible then page() else shade.Visible = false end end)
function Hud.paper(a: string?, b: string?) -- 中身の行数に合わせて、紙の大きさを決める
	if not a and shade.Visible and poster.Visible then page() return end
	shade.Visible = a ~= nil
	if not a then return end
	paper.Visible, poster.Visible, posterT.f.Visible, shade.BackgroundTransparency = true, false, false, 0.3
	local y = px(16)
	for _, k in { 1, 0.88, 0.77, 0.68 } do -- 行の多い紙は、画面に収まるまで字を詰める
		pBody.o.size, pNote.o.size = px(30 * k), px(18 * math.max(k, 0.84))
		pBody.text, pNote.text = a, b or ""
		pBody:draw(); pNote:draw()
		if pBody.h + pNote.h + px(50) < gui.AbsoluteSize.Y - px(66) then break end
	end
	pBody.f.Position = UDim2.new(0.5, 0, 0, y); y += pBody.h + px(8)
	pLine.Position = UDim2.new(0.5, 0, 0, y); y += px(10)
	pNote.f.Position = UDim2.new(0.5, 0, 0, y); y += pNote.h + px(16)
	pClose.f.Position = UDim2.new(0.5, 0, 0, y + px(8))
	paper.Size = UDim2.fromOffset(px(480), y)
end
function Hud.reading(): boolean return shade.Visible end
-- 話す・調べる：「斬」の場所が、そのまま切り替わる（親指が自然に届く所）
local talkB = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -px(80), 1, -px(88)), Size = UDim2.fromOffset(px(112), px(112)), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false })
local talkS = make("UIScale", { Scale = 1 }, talkB)
local mid = { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) }
local talkGlow = pic("glow", mid, talkB); talkGlow.Size, talkGlow.ImageColor3 = UDim2.fromScale(1.3, 1.3), GOLD
local talkDisc = pic("disc", mid, talkB); talkDisc.ImageColor3, talkDisc.ImageTransparency = INK, 0.2
local talkRing = pic("enso", mid, talkB); talkRing.ImageColor3, talkRing.ZIndex = GOLD, 3
local talkW = text({ ruby = false, size = 30, font = "b", anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), z = 4, space = 1 }, talkB)
local capF = pic("band", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -px(6)), Size = UDim2.fromOffset(px(150), px(32)), ImageColor3 = INK, ImageTransparency = 0.15 }, talkB)
local capT = text({ ruby = false, size = 15, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), z = 4 }, capF)
talkB.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then talkS.Scale = 0.9 end end)
talkB.InputEnded:Connect(function() talkS.Scale = 1 end)
talkB.MouseLeave:Connect(function() talkS.Scale = 1 end)
talkB.Activated:Connect(function() talkS.Scale = 1; if Hud.press.look then Hud.press.look(true) end end)
function Hud.look(s: string?, word: string?)
	local pad = Hud.pad
	local on = s ~= nil and not shade.Visible and not (pad and pad.attack.held) -- 斬っている指の下では、すり替えない
	talkB.Visible = on
	if pad and not Hud.inTown and not Hud.arena then for _, n in { "attack", "parry", "musou" } do pad[n].o.Visible = not on end end
	if not on then return end
	talkW:set(word or "調べる"); capT:set((touch and "" or "Q　") .. s)
	capF.Size = UDim2.fromOffset(capT.w + px(40), px(32))
	capF.Position = UDim2.new(0.5, math.min(0, px(80) - px(8) - math.floor((capT.w + px(40)) / 2)), 0, -px(6)) -- 長い言葉でも画面の外へ出さない
	talkGlow.ImageTransparency = 0.45 + 0.25 * math.sin(os.clock() * 4)
end
-- 右下の大きなボタンと、その見出しに重なる所か。重なる名札は、しまう
function Hud.under(p: Vector3): boolean
	local cam = workspace.CurrentCamera
	if not talkB.Visible or not cam then return false end
	local v = cam:WorldToViewportPoint(p)
	return v.Z > 0 and v.X > cam.ViewportSize.X - px(300) and v.Y > cam.ViewportSize.Y - px(260)
end
-- 選ぶ画面。list: { 文字, 選んだ時 }。大きな画面では数字キーでも選べる
local menuF = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 30 })
local menuInk = pic("band", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -px(104)), Size = UDim2.fromOffset(px(460), px(84)), ImageColor3 = INK, ImageTransparency = 0.1, ZIndex = 30 }, menuF)
local menuA = text({ size = 34, font = "b", anchor = Vector2.new(0.5, 0.5), pos = UDim2.new(0.5, 0, 0.5, -px(112)), z = 31 }, menuF)
local menuB = text({ size = 15, anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0.5, -px(76)), z = 31, color = GOLD }, menuF)
local picks: { any } = {}
local menuWho: any = nil
-- who: 人の名前（焼いていない字もあるので、標準の文字で添える）
function Hud.menu(a: string?, b: string?, list: { any }?, who: string?)
	for _, q in picks do q.o:Destroy() end
	if menuWho then menuWho:Destroy(); menuWho = nil end
	picks = {}
	menuF.Visible = a ~= nil
	if not a or not list then return end
	menuA:set(a); menuB:set(b or "")
	local step = #list > 4 and 44 or 52 -- 行が多い時は詰め、題ごと上へずらして、下を画面に収める
	local up = math.max(0, #list * step - 46 - 176)
	menuA.f.Position, menuB.f.Position, menuInk.Position = UDim2.new(0.5, 0, 0.5, -px(112 + up)), UDim2.new(0.5, 0, 0.5, -px(76 + up)), UDim2.new(0.5, 0, 0.5, -px(104 + up))
	if who then menuWho = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.5, -px(146 + up)), Size = UDim2.fromOffset(px(360), px(24)), BackgroundTransparency = 1, Text = who, TextSize = px(18), TextColor3 = PAPER, Font = Enum.Font.SourceSansSemibold, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 31 }, menuF) end
	for i, l in list do
		local o = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, -px(46 + up) + (i - 1) * px(step)), Size = UDim2.fromOffset(px(300), px(step - 6)), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 31 }, menuF)
		local ink = pic("band", { Size = UDim2.new(1, px(30), 1, px(4)), Position = UDim2.fromOffset(-px(15), -px(2)), ImageColor3 = i == 1 and RED or INK, ImageTransparency = 0.08, ZIndex = 31 }, o)
		text({ ruby = false, size = 18, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), z = 32 }, o):set((touch and "" or i .. "　") .. l[1])
		o.MouseEnter:Connect(function() ink.ImageTransparency = 0 end)
		o.MouseLeave:Connect(function() ink.ImageTransparency = 0.08 end)
		local function go() Hud.menu(nil); l[2]() end
		o.Activated:Connect(go)
		picks[i] = { o = o, go = go }
	end
end
function Hud.choosing(): boolean return Hud.map == true or Hud.front == true or Hud.res == true or Hud.meet == true or Hud.depart == true or Hud.opt == true or Hud.deal == true or Hud.note == true or menuF.Visible or Hud.book == true or Hud.gear == true or Hud.kagi == true end
function Hud.pick(i: number): boolean if Hud.kagi then Hud.kagiPick(i); return true end; if Hud.front and not Hud.opt then return true end; if Hud.res then return true end; if Hud.note then Hud.notePick(i); return true end; if Hud.opt then Hud.optPick(i); return true end; if Hud.gear then Hud.gearPick(i); return true end; if Hud.meet then Hud.meetPick(i); return true end; if Hud.depart then Hud.departPick(i); return true end; if Hud.deal then return true end; if Hud.gear then Hud.gearPick(i); return true end; if Hud.book then Hud.bookPick(i); return true end; if menuF.Visible and picks[i] then picks[i].go(); return true end return false end
-- 右上の小さな札（里へ帰る）
local exit = make("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -px(10), 0, px(10)), Size = UDim2.fromOffset(px(112), px(34)), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false })
pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = INK, ImageTransparency = 0.25, ZIndex = 1 }, exit)
local exitT = text({ ruby = false, size = 13, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5) }, exit)
function Hud.exitWord(s: string) exitT:set((touch and "" or "H　") .. s) end -- 序章では「飛ばす」
Hud.exitWord("里へ帰る")
exit.Activated:Connect(function() if Hud.press.home then Hud.press.home(true) end end)
function Hud.exit(on: boolean)
	on = on and not Hud.hush
	if exit.Visible ~= on then exit.Visible = on; if Hud.comboSeat then Hud.comboSeat(on) end end
end
-- 狙いの印
local mark = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(px(6), px(6)), Rotation = 45, BackgroundColor3 = PAPER, BackgroundTransparency = 0.2, BorderSizePixel = 0, Visible = false })
make("UIStroke", { Color = INK, Thickness = 1.5, Transparency = 0.3 }, mark)
function Hud.mark(p: Vector2?) mark.Visible = p ~= nil; if p then mark.Position = UDim2.fromOffset(p.X, p.Y) end end

---------------------------------------------------------------- 指
-- ボタンは「そこで触り始めた指」だけに反応する。滑って入った指はカメラのまま
if touch then
	Hud.pad = {}
	local fingers: { [any]: any } = {}
	for _, b in { { "attack", "斬", 104, -80, -88, 46 }, { "dodge", "避", 70, -178, -56, 31 }, { "parry", "見切", 74, -172, -142, 26 }, { "musou", "奥義", 70, -78, -192, 25 }, { "drink", "水", 48, -150, -216, 21 }, { "jump", "跳", 48, -27, -29, 21 } } do
		local name, size = b[1] :: string, b[3] :: number
		local o = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size), Position = UDim2.new(1, b[4] :: number, 1, b[5] :: number), BackgroundTransparency = 1, Text = "", AutoButtonColor = false })
		local C5 = { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }
		local function layer(n: string, k: number, c: Color3, a: number, z: number): any local i = pic(n, C5, o); i.Size, i.ImageColor3, i.ImageTransparency, i.ZIndex = UDim2.fromScale(k, k), c, a, z; return i end
		local q: any = { o = o, name = name, live = true, scale = make("UIScale", { Scale = 1 }, o), glow = layer("glow", 1.3, GOLD, 1, 1), disc = layer("disc", 1, INK, 0.35, 1), ring = layer("enso", 1.06, PAPER, 0.15, 3) }
		q.ring.Rotation = ({ attack = 0, dodge = 70, parry = 200, musou = 130, drink = 300, jump = 30 })[name]
		if name == "musou" then
			q.fill = make("Frame", { BackgroundTransparency = 1, ClipsDescendants = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), ZIndex = 2 }, o)
			q.fillI = pic("disc", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromOffset(size, size), ImageTransparency = 0.2, ZIndex = 2 }, q.fill)
		end
		q.word = text({ ruby = false, size = b[6], font = "b", anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), z = 4, space = 1 }, o):set(b[2] :: string)
		if name == "drink" then drinkN = text({ size = 13, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.86, 0.86), z = 5, color = GOLD }, o):set("3") end
		Hud.pad[name] = q
		q.down = function(d: boolean)
			q.held = d
			Tween:Create(q.scale, TweenInfo.new(d and 0.04 or 0.12), { Scale = d and 0.88 or 1 }):Play()
			q.disc.ImageTransparency = d and 0.05 or 0.35
		end
		o.InputBegan:Connect(function(i)
			if i.UserInputType ~= Enum.UserInputType.Touch or i.UserInputState ~= Enum.UserInputState.Begin or fingers[i] then return end
			local d = Vector2.new(i.Position.X, i.Position.Y) - (o.AbsolutePosition + o.AbsoluteSize / 2)
			if d.Magnitude > size * 0.56 and d.Magnitude < size then return end -- 円の外の角は押していない
			-- 戦いの間の 斬・避・見切 は、触れた瞬間に出す。それ以外は、指が動かなければ押したとみなす
			local f = { b = q, at = os.clock(), p = i.Position, now = name == "jump" or not Hud.calm and (name == "attack" or name == "dodge" or name == "parry") }
			fingers[i] = f
			q.down(true)
			if f.now then f.sent = true; Hud.press[name](true)
			elseif name == "attack" or name == "dodge" then task.delay(Hud.inTown and 0 or 0.16, function() if fingers[i] == f and not f.look and not f.sent then f.sent = true; Hud.press[name](true) end end) end
		end)
	end
	local pinch: number? = nil
	UIS.TouchStarted:Connect(function(i, used)
		if used or fingers[i] or i.Position.X < cam.ViewportSize.X * 0.4 then return end
		fingers[i] = { look = true, p = i.Position }
		pinch = nil
	end)
	UIS.TouchMoved:Connect(function(i)
		local f = fingers[i]
		if not f then return end
		local other: any, oi: any = nil, nil
		if f.look and not f.b then for j, g in fingers do if j ~= i and g.look and not g.b then other, oi = g, j end end end
		if other then -- 何も無い所を二本の指で：寄る・引く（その間は見回さない）
			f.last = i.Position
			local gap = (i.Position - (other.last or other.p)).Magnitude
			if pinch and Hud.zoom and math.abs(gap - pinch) < cam.ViewportSize.Y * 0.3 then Hud.zoom((pinch - gap) / cam.ViewportSize.Y * 2.6) end
			pinch = gap
			return
		end
		pinch = nil
		if not f.look and not f.now and not (f.sent and (f.b.name == "attack" or f.b.name == "dodge")) and (i.Position - f.p).Magnitude > 11 then f.look = true; f.b.down(false) end
		local d = i.Position - (f.last or f.p)
		f.last = i.Position
		if Hud.turn and (f.look or (f.b.name == "attack" or f.b.name == "dodge") and f.sent) then Hud.turn(d.X, d.Y) end -- 溜めている指でも、見回せる
	end)
	local function lift(i: any, ok: boolean)
		local f = fingers[i]
		if not f then return end
		fingers[i] = nil
		if not f.b then return end
		if f.b.held then f.b.down(false) end
		if f.sent then Hud.press[f.b.name](false)
		elseif ok and not f.look and os.clock() - f.at < 0.45 then Hud.press[f.b.name](true); Hud.press[f.b.name](false) end
	end
	UIS.TouchEnded:Connect(function(i) lift(i, true) end)
	UIS.WindowFocusReleased:Connect(function() for i in table.clone(fingers) do lift(i, false) end end)
	Hud.fingers = fingers
end
-- 戦いの外では、使わないボタンを薄くする
local mood: boolean? = nil
function Hud.peace(on: boolean)
	Hud.calm = on
	if mood == on or not Hud.pad then return end
	mood = on
	for n, q in Hud.pad do
		local a = on and (n == "attack" and 0.3 or 0.6) or 0
		Tween:Create(q.ring, TweenInfo.new(0.4), { ImageTransparency = 0.15 + a * 0.85 }):Play()
		Tween:Create(q.disc, TweenInfo.new(0.4), { ImageTransparency = 0.35 + a * 0.6 }):Play()
		q.word:fade(1 - a, 0.4)
	end
end
-- 村では、戦いの表示をしまう
function Hud.town()
	Hud.inTown = true
	me.Visible = false
	for n, q in Hud.pad or {} do q.o.Visible = n == "jump" or n == "dodge"; if n == "dodge" then q.word:set("走") end end
end
-- 里の試合場で手合わせをする間だけ、斬・見切・避と、息の棒を出す
function Hud.duel(on: boolean)
	Hud.arena = on
	if not on then Hud.town(); Hud.calm = true; return end
	Hud.inTown = false
	me.Visible = true
	hpB.b.Visible, kiB.b.Visible = false, false
	for n, q in Hud.pad or {} do q.o.Visible = n == "attack" or n == "parry" or n == "dodge" or n == "musou"; if n == "dodge" then q.word:set("避") end end
	Hud.peace(false)
	Hud.calm = false
end
-- 溜め：刀の下に三つの刻み。段が上がるたびに、色が変わる
local cg = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, touch and 0.80 or 0.76), Size = UDim2.fromOffset(px(150), px(7)), Visible = false })
local cgs = {}
for i = 1, 3 do
	local w = px(46)
	local f = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset((i - 1) * px(52), 0), Size = UDim2.fromOffset(w, px(7)) }, cg)
	pic("thin", { Size = UDim2.new(1, px(4), 1, px(4)), Position = UDim2.fromOffset(-px(2), -px(2)), ImageColor3 = INK, ImageTransparency = 0.25 }, f)
	local c = make("Frame", { BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.fromScale(0, 1), ZIndex = 2 }, f)
	cgs[i] = { c, pic("thin", { Size = UDim2.fromOffset(w, px(7)), ZIndex = 2 }, c) }
end
local HEAT = { [0] = PAPER, PAPER, GOLD, FLAME }
-- t: 溜めた秒, at: 段の秒, lv: いまの段。nil で消す
function Hud.charge(t: number?, at: { number }?, lv: number?)
	cg.Visible = t ~= nil
	dark.BackgroundTransparency = t and 1 - math.min(0.24, t * 0.2) or 1
	local b = Hud.pad and Hud.pad.attack
	if b then b.glow.ImageTransparency = t and math.max(0, 0.85 - t * 0.7) or 1; b.glow.ImageColor3 = HEAT[lv or 0]; b.glow.Size = UDim2.fromScale(1.3 + 0.05 * math.sin(os.clock() * 24), 1.3) end
	if not t or not at or not lv then return end
	for i, q in cgs do
		local a = i > 1 and at[i - 1] or 0
		q[1].Size = UDim2.fromScale(math.clamp((t - a) / (at[i] - a), 0, 1), 1)
		q[2].ImageColor3 = lv >= 1 and HEAT[lv] or PAPER
	end
end
-- 敵の攻撃の合図。金=見切れる、赤=避ける
local cue = text({ size = 34, font = "b", anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.27) })
local cued: string? = nil
local cueRing = pic("glow", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.27), ImageTransparency = 0, Visible = false, ZIndex = 3 })
Hud.novice = true -- 初めて見切るまでは、言葉でも教える
-- u: 当たるまでの残り（1→0）。輪が文字へ縮み、閉じ切る前に押せば成功
function Hud.cue(kind: string?, u: number?)
	cueRing.Visible = kind ~= nil
	if kind then local z = px(70 + 130 * (u or 0)); cueRing.Size = UDim2.fromOffset(z, z) end
	if kind == cued then return end
	if Hud.pad and cued and Hud.pad[cued] then local b = Hud.pad[cued]; b.glow.ImageTransparency, b.ring.ImageColor3, b.scale.Scale = 1, PAPER, 1 end
	cued = kind
	if not kind then cue:set(""); return end
	local c = kind == "parry" and Color3.fromRGB(255, 206, 96) or Color3.fromRGB(255, 82, 60)
	cue:color(c)
	cueRing.ImageColor3 = c
	cue:set((kind == "parry" and (Hud.novice and "いま「見切」" or "見切") or kind == "jump" and "跳" or "避") .. (touch and "" or kind == "parry" and "　F" or kind == "jump" and "　Ctrl" or "　Space"))
	if Hud.pad and Hud.pad[kind] then local b = Hud.pad[kind]; b.glow.ImageColor3, b.glow.ImageTransparency, b.ring.ImageColor3, b.scale.Scale = c, 0, c, 1.2 end
end
-- つかめる物が近い：「跳」が金に灯る
function Hud.grip(on: boolean)
	local b = Hud.pad and Hud.pad.jump
	if not b or b.grip == on or cued == "jump" then return end
	b.grip = on
	b.ring.ImageColor3, b.glow.ImageColor3, b.glow.ImageTransparency = on and GOLD or PAPER, GOLD, on and 0.35 or 1
end
-- 続けて当てた数
local comboF = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -px(48), 0.22, 0), Size = UDim2.fromOffset(px(120), px(56)) })
function Hud.comboSeat(menu: boolean) comboF.Position = UDim2.new(1, -px(menu and 158 or 48), 0.22, 0) end -- 右上の札が出ている間は、札の左へよける
local comboScale = make("UIScale", { Scale = 1 }, comboF)
local comboInk = pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = INK, ImageTransparency = 1, ZIndex = 1 }, comboF)
local combo = text({ ruby = false, size = 38, font = "b", anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), alpha = 0 }, comboF)
local comboN, comboT = 0, 0
function Hud.combo(big_: boolean?)
	comboN = os.clock() - comboT > 2.6 and 1 or comboN + 1
	comboT = os.clock()
	if comboN < 2 then return end
	combo:color(comboN >= 20 and FLAME or comboN >= 10 and GOLD or PAPER)
	combo:set(comboN .. "連")
	combo:fade(1, 0.02)
	comboInk.ImageTransparency = 0.35
	comboScale.Scale = big_ and 1.6 or 1.3
	Tween:Create(comboScale, TweenInfo.new(0.16), { Scale = 1 }):Play()
	local mine = comboT
	task.delay(2.2, function() if mine == comboT then combo:fade(0, 0.4); Tween:Create(comboInk, TweenInfo.new(0.4), { ImageTransparency = 1 }):Play() end end)
end
-- 目当て・稽古：上の中央に、細い墨の帯
local guide = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = touch and UDim2.new(0.56, 0, 0, 10) or UDim2.new(0.5, 0, 0, px(20)), Size = UDim2.fromOffset(px(300), px(50)), BackgroundTransparency = 1, Visible = false })
pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = INK, ImageTransparency = 0.25, ZIndex = 1 }, guide)
local gHead = text({ ruby = false, size = 12, color = GOLD, anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0, px(4)) }, guide) -- 下の行のふりがなと重なるので、見出しには振らない
guide.InputBegan:Connect(function(i) if (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1) and Hud.lost then Hud.lost() end end) -- 帯を押すと、行き先の矢印が出る
local gBody = text({ size = 17, anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0, px(27)) }, guide)
function Hud.guide(head: string?, body: string?)
	guide.Visible = head ~= nil and not Hud.hush -- 昔の姿が見えている間は、顔に重ねない
	gHead:set(head or ""); gBody:set(body or "")
	guide.Size = UDim2.fromOffset(math.max(gHead.w, gBody.w) + px(96), px(57))
end
-- 昔の姿など、画面に人が大きく出る間は、上の帯と右上の札をしまう
function Hud.quiet(on: boolean) Hud.hush = on; if on then guide.Visible = false; Hud.exit(false); tip:set("") end end
-- 世界に浮かぶ目印（調べる場所）
Hud.flags = {} :: { any }
-- 映像の間は、名札も、指のスティックも出さない
function Hud.film(on: boolean)
	Hud.filming = on
	for _, q in Hud.flags do q.g.Enabled = q.on and not on end
	pcall(function() game:GetService("GuiService").TouchControlsEnabled = not on end)
end
local NAFUDA: { [string]: number } = { kaji = 0, kimono = 1, teawase = 2, omen = 3, mon = 4, otomo = 5, kutsu = 6, shishi = 7 } -- 名札の絵（tools/rbx_nafuda.py の並び）
function Hud.flag(p: Vector3, s: string): any
	local part = make("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one * 0.2, Position = p }, workspace)
	local g = make("BillboardGui", { Size = UDim2.fromOffset(px(120), px(40)), LightInfluence = 0, AlwaysOnTop = true, Adornee = part, ResetOnSpawn = false }, part)
	local ink = pic("band", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 0.8), ImageColor3 = INK, ImageTransparency = 0.25, ZIndex = 1 }, g)
	local t = text({ size = 14, anchor = Vector2.new(0.5, 0.5), pos = UDim2.new(0.5, px(7), 0.5, 0) }, g):set(s)
	local dot = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(px(6), px(6)), Rotation = 45, BackgroundColor3 = GOLD, BorderSizePixel = 0, ZIndex = 2 }, g)
	local q: any = { part = part, on = false, g = g, w = px(120) }
	local slim = false
	function q.small(v: boolean)
		if v == slim then return end
		slim = v
		ink.Visible = not v
		t:show(v and 0 or 1)
		dot.Position = v and UDim2.fromScale(0.5, 0.5) or UDim2.new(0.5, -t.w / 2 - px(5), 0.5, 0)
	end
	function q.mark(id: string) -- 点の代わりに、店や場所の絵
		local i, im = NAFUDA[id], (Assets.img :: any).nafuda
		if i and not im then return end -- 絵が無い間は、点のまま
		dot.BackgroundTransparency = 1
		local o = i and make("ImageLabel", { BackgroundTransparency = 1, Image = "rbxassetid://" .. im, ImageRectOffset = Vector2.new(i % 5 * 192, i // 5 * 192), ImageRectSize = Vector2.new(192, 192), Size = UDim2.fromOffset(px(28), px(28)) }, dot) or (Hud :: any).purse(id, 0, 0, px(26), dot)
		o.AnchorPoint, o.Position, o.Rotation, o.ZIndex = Vector2.new(0.5, 0.5), UDim2.new(0.5, -px(3), 0.5, px(3)), -45, 3
	end
	table.insert(Hud.flags, q)
	function q.set(v: string?, c: Color3?)
		g.Enabled, q.on = v ~= nil and not Hud.filming, v ~= nil
		if v then t:set(v); if slim then t:show(0) end; t:color(c or PAPER); q.w = t.w + px(50); ink.Size = UDim2.new(0, t.w + px(50), 0.8, 0); g.Size = UDim2.fromOffset(math.max(px(120), t.w + px(54)), px(40)); dot.Position = slim and UDim2.fromScale(0.5, 0.5) or UDim2.new(0.5, -t.w / 2 - px(5), 0.5, 0) end
	end
	return q
end
-- 重なる札は、いちばん近い一枚だけ字を出し、ほかは印の点だけにする。over: 仲間の名札の位置
function Hud.tidy(over: { Vector3 })
	local cam = workspace.CurrentCamera
	if not cam then return end
	local box, list = {}, {}
	for _, p in over do
		local v = cam:WorldToViewportPoint(p)
		if v.Z > 0 then table.insert(box, { v.X, v.Y, 70, 14 }) end
	end
	for _, q in Hud.flags do
		if q.on then local v = cam:WorldToViewportPoint(q.part.Position); if v.Z > 0 then table.insert(list, { q, v }) else q.small(false) end end
	end
	table.sort(list, function(a, b) return a[2].Z < b[2].Z end)
	for _, o in list do
		local q, v, hit = o[1], o[2], false
		local w = q.w / 2
		for _, b in box do if math.abs(b[1] - v.X) < b[3] + w and math.abs(b[2] - v.Y) < b[4] + px(15) then hit = true; break end end
		q.small(hit)
		if not hit then table.insert(box, { v.X, v.Y, w, px(15) }) end
	end
end
-- 手に入れた物：左の中ほどに、絵と名前が一つずつ流れる
local Forge = require(RS.Shared:WaitForChild("Forge"))
local got: { any } = {}
local function icon(id: string, props: { [string]: any }, parent: Instance): any
	local s, x, y = Forge.pic(id)
	local o = make("ImageLabel", { BackgroundTransparency = 1, Image = "rbxassetid://" .. ((Assets.img :: any)[s] or 0), ImageRectOffset = Vector2.new(x, y), ImageRectSize = Vector2.new(192, 192) }, parent)
	for k, v in props do o[k] = v end
	return o
end
Hud.icon = icon
Hud.haul = {} :: { [string]: number }
-- 素材でない物（銭・勾玉）の絵。絵がまだ無い間は、色の丸
local PURSE: { [string]: any } = { zeni = { Color3.fromRGB(150, 112, 58), 0, "銭" }, taba = { Color3.fromRGB(150, 112, 58), 192, "銭" }, maga = { Color3.fromRGB(74, 150, 118), 384, "まが玉" } } -- taba: 銭の束（店）
local function purse(id: string, x: number, y: number, s: number, parent: Instance): any
	local q, im = PURSE[id], (Assets.img :: any).items12
	if im then return make("ImageLabel", { BackgroundTransparency = 1, Image = "rbxassetid://" .. im, ImageRectOffset = Vector2.new(q[2], 0), ImageRectSize = Vector2.new(192, 192), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(s, s), ZIndex = 2 }, parent) end
	return pic("disc", { Position = UDim2.fromOffset(x + s * 0.15, y + s * 0.15), Size = UDim2.fromOffset(s * 0.7, s * 0.7), ImageColor3 = q[1], ZIndex = 2 }, parent)
end
Hud.purse = purse
function Hud.got(list: { [string]: number })
	local n = 0
	if (Hud.mates or 0) > 0 then -- 仲間がいる時は、その下に絵と数だけを一行で（視界と指の邪魔をしない）
		local f = make("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, px(64) + Hud.mates * (Hud.mates > 3 and 21 or 27) + 4), Size = UDim2.fromOffset(MW, 26) }, me)
		for _, id in Forge.itemOrder do
			if not list[id] then continue end
			Hud.haul[id] = (Hud.haul[id] or 0) + list[id]
			icon(id, { Position = UDim2.fromOffset(n * 46, 0), Size = UDim2.fromOffset(24, 24), ZIndex = 2 }, f)
			text({ size = 12, align = 0, anchor = Vector2.new(0, 0.5), pos = UDim2.new(0, n * 46 + 25, 0.5, 0), z = 2 }, f):set("×" .. list[id])
			n += 1
		end
		for _, id in { "maga", "zeni" } do
			if not list[id] then continue end
			purse(id, n * 46, 0, 24, f)
			text({ size = 12, align = 0, anchor = Vector2.new(0, 0.5), pos = UDim2.new(0, n * 46 + 25, 0.5, 0), color = Color3.fromRGB(214, 172, 96), z = 2 }, f):set("×" .. list[id])
			n += 1
		end
		if Hud.gotRow then Hud.gotRow:Destroy() end
		Hud.gotRow = f
		task.delay(3.2, function() if Hud.gotRow == f then f:Destroy(); Hud.gotRow = nil end end)
		return
	end
	local left = touch and px(20) or px(26)
	local order: { string } = table.clone(Forge.itemOrder)
	table.insert(order, 1, "zeni"); table.insert(order, 1, "maga") -- 勾玉と銭は、いちばん上に
	for _, id in order do
		local c = list[id]
		if not c then continue end
		if not PURSE[id] then Hud.haul[id] = (Hud.haul[id] or 0) + c end
		n += 1
		task.delay(n * 0.28, function()
			local f = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, -px(210), touch and 0.62 or 0.7, 0), Size = UDim2.fromOffset(px(200), px(36)) })
			local ink = pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = INK, ImageTransparency = 0.2, ZIndex = 1 }, f)
			local im = PURSE[id] and purse(id, px(16), px(1), px(34), f) or icon(id, { Position = UDim2.fromOffset(px(16), px(1)), Size = UDim2.fromOffset(px(34), px(34)), ZIndex = 2 }, f)
			local t = text({ size = 14, align = 0, anchor = Vector2.new(0, 0.5), pos = UDim2.new(0, px(56), 0.5, 0), z = 2 }, f):set(id == "zeni" and "銭　" .. c .. "文" or (PURSE[id] and PURSE[id][3] or Forge.items[id].name) .. "　×" .. c)
			for _, q in got do q.y += px(38); Tween:Create(q.f, TweenInfo.new(0.2), { Position = UDim2.new(0, left, touch and 0.62 or 0.7, -q.y) }):Play() end
			local e = { f = f, y = 0 }
			table.insert(got, e)
			Tween:Create(f, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.new(0, left, touch and 0.62 or 0.7, 0) }):Play()
			task.wait(3.4)
			t:fade(0, 0.4); Tween:Create(ink, TweenInfo.new(0.4), { ImageTransparency = 1 }):Play(); Tween:Create(im, TweenInfo.new(0.4), { ImageTransparency = 1 }):Play()
			task.wait(0.5)
			local i = table.find(got, e); if i then table.remove(got, i) end
			t:destroy(); f:Destroy()
		end)
	end
end
return Hud
