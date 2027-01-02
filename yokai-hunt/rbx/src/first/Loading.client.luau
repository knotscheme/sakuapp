--!strict
-- ロード画面。いちばん先に端末へ届き、ほかの準備が済むまで出しておく。進み具合は Hud がこの画面の属性に書く
-- 開いた瞬間は、埋め込みの色だけで描いた、霧にぼけた場面（通信を待たない）。絵が届いたら、霧が晴れるように替わる
local First, Tween, Run, Content, Teleport = game:GetService("ReplicatedFirst"), game:GetService("TweenService"), game:GetService("RunService"), game:GetService("ContentProvider"), game:GetService("TeleportService")
local me = game:GetService("Players").LocalPlayer
local PAPER, INK, RED = Color3.fromRGB(226, 221, 208), Color3.fromRGB(6, 7, 8), Color3.fromRGB(168, 40, 30)
local Haze, Img = require(First:WaitForChild("Haze")) :: any, require(First:WaitForChild("Image")) :: any
-- どこへ行く所か：はじめ＝竹林の鬼と題字、狩りへ＝鳥居と章の名、狩りから里へ＝社
local ok, data = pcall(function() return Teleport:GetLocalPlayerTeleportData() end)
data = ok and typeof(data) == "table" and data or {}
local scene = data.chapter and (({ iginashi = "stair", futarizen = "marsh", itonoie = "silk", shiranuga = "hana", uranosato = "ura", wasurehama = "hama", yukemuri = "yu", yo1 = "y1", yo2 = "y1", yo3 = "y1", raid_shishi = "sando" } :: any)[data.chapter] or "torii") or data.won ~= nil and "shrine" or data.home and "shrine" or "oni"
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.ScreenInsets, gui.DisplayOrder, gui.ZIndexBehavior = "Loading", false, Enum.ScreenInsets.None, 100, Enum.ZIndexBehavior.Sibling
local function make(class: string, props: { [string]: any }, parent: Instance): any
	local o = Instance.new(class) :: any
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function text(props: { [string]: any }): TextLabel
	local o = make("TextLabel", { BackgroundTransparency = 1, TextColor3 = PAPER, TextTransparency = 1, FontFace = Font.new("rbxasset://fonts/families/SourceSansPro.json", Enum.FontWeight.SemiBold), ZIndex = 7 }, gui)
	for k, v in props do o[k] = v end
	return o
end
local back = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BorderSizePixel = 0, ZIndex = 1 }, gui)
local view = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.1, 1.1), BackgroundTransparency = 1, ZIndex = 2 }, gui) -- 16:9 のまま、画面を覆う
local rows: { any } = {}
do
	local hex, n = Haze[scene] :: string, 0
	for y = 0, 63 do
		local f = make("Frame", { Position = UDim2.fromScale(0, y / 64), Size = UDim2.new(1, 0, 1 / 64, 2), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 1 }, view)
		local k = {}
		for x = 0, 19 do table.insert(k, ColorSequenceKeypoint.new(x / 19, Color3.fromRGB(tonumber(string.sub(hex, n + 1, n + 2), 16) :: number, tonumber(string.sub(hex, n + 3, n + 4), 16) :: number, tonumber(string.sub(hex, n + 5, n + 6), 16) :: number))); n += 6 end
		make("UIGradient", { Color = ColorSequence.new(k) }, f)
		rows[y + 1] = f
	end
end
local art = make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ImageTransparency = 1, Image = Img[scene], ZIndex = 2 }, view)
local fogs = {}
for i = 1, 2 do -- 手前と奥、速さの違う霧。横二枚分の幅で、つなぎ目なく流す
	fogs[i] = make("ImageLabel", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, i == 1 and 0.56 or 0.8), Size = UDim2.fromScale(i == 1 and 3 or 4.4, i == 1 and 0.8 or 0.9), BackgroundTransparency = 1, Image = Img.fog, ImageTransparency = 1, ImageColor3 = scene == "shrine" and Color3.fromRGB(104, 120, 124) or Color3.fromRGB(150, 164, 164), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromScale(0.5, 1), ZIndex = 3 }, gui)
end
local shade = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 4 }, gui) -- 上下を沈める
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(INK), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(0.3, 1), NumberSequenceKeypoint.new(0.6, 0.85), NumberSequenceKeypoint.new(1, 0.08) }) }, shade)
-- 筆と明朝の一枚から切り出す
local function cut(x: number, y: number, w: number, h: number, props: { [string]: any }, parent: Instance?): any
	local o = make("ImageLabel", { BackgroundTransparency = 1, Image = Img.text, ImageRectOffset = Vector2.new(x, y), ImageRectSize = Vector2.new(w, h), ImageTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 6 }, parent or gui)
	for k, v in props do o[k] = v end
	return o
end
local more = scene == "stair" or scene == "marsh" -- 二章からの題字と助言は、もう一枚の方
local new = scene == "silk" or scene == "hana" or scene == "sando" -- 四章からは、三枚目
local yu = (scene == "yu" or scene == "y1") and Img.text5 ~= nil -- 八章からは、五枚目
local ura = scene == "ura" or scene == "hama" or scene == "yu" or scene == "y1" -- 六章からは、四枚目
local sheet = yu and Img.text5 or ura and Img.text4 or new and Img.text3 or more and Img.text2 or Img.text
local inks = {} -- 絵が届いてから、ふっと浮かぶ物
local side = scene == "shrine" and 0.80 or scene == "oni" and 0.235 or 0.14
local T = ({ oni = { 6, 6, 250, 470 }, torii = { 252, 6, 220, 470 }, shrine = { 482, 6, 180, 464 }, stair = { 40, 4, 180, 470 }, marsh = { 280, 4, 160, 470 }, silk = { 40, 4, 180, 470 }, hana = { 250, 4, 160, 470 }, sando = { 450, 4, 160, 470 }, ura = { 40, 4, 180, 470 }, hama = { 250, 4, 160, 470 }, yu = { 250, 4, 160, 470 }, y1 = { 40, 4, 180, 470 } } :: any)[scene]
local title = cut(T[1], T[2], T[3], T[4], { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(side, 0.46), Size = UDim2.fromScale(0.3, scene == "oni" and 0.5 or 0.42) })
title.Image = sheet
-- 題字の絵が無い章は、画面の字を一つずつ縦に並べる（章を足したら、ここにも足す。足さないと、同じ景色の章の題が出る）
local jo: any = ({ jo = { "白い着物", "序章" }, tou = { "百灯の塔", "試練" }, yo2 = { "十三段目", "二章" }, yo3 = { "弾く人のいない曲", "三章" } } :: any)[data.chapter or ""]
if not jo then table.insert(inks, title) end
if not jo and (scene == "torii" or more or scene == "silk" or scene == "hana" or ura) then table.insert(inks, cut((scene == "hama" or scene == "yu") and 706 or (scene == "stair" or ura) and 576 or scene == "marsh" and 706 or scene == "silk" and 666 or scene == "hana" and 796 or 696, 24, 68, 140, { Image = sheet, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(side, 0, 0.27, 0), Size = UDim2.fromScale(0.1, 0.13) })); (inks[2] :: any).Position = UDim2.fromScale(side + 0.075, 0.26) end
local tip = cut(120, 468, 784, 48, { Image = sheet, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.82), Size = UDim2.fromScale(0.9, 0.062) })
local credit = cut(40, 850, 944, 81, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -3), Size = UDim2.fromScale(0.9, 0.078) }) -- 声の表記。三行とも出す
local barF = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.89), Size = UDim2.new(0.44, 0, 0, 9), BackgroundTransparency = 1, ZIndex = 6 }, gui)
local base = cut(0, 932, 1024, 36, { Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Stretch, ImageColor3 = Color3.fromRGB(96, 100, 100) }, barF)
local clip = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 7 }, barF)
local fill = cut(0, 932, 1024, 36, { ScaleType = Enum.ScaleType.Stretch, ImageColor3 = RED }, clip)
local state = text({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.82), Size = UDim2.new(0.86, 0, 0, 52), TextSize = 18, TextWrapped = true, Text = "" })
gui.Parent = me:WaitForChild("PlayerGui")
First:RemoveDefaultLoadingScreen()

local start, fading = os.clock(), false
local turn = 1 -- 1: 起動した時、2: 「始める」の後
local function show(o: any, to: number, sec: number) Tween:Create(o, TweenInfo.new(sec), { ImageTransparency = to }):Play() end
local function arrive(list: { any }, go: () -> ()) -- 読み終えた合図が来なくても、八秒で見せ始める
	local came = false
	task.spawn(function() pcall(function() Content:PreloadAsync(list) end); came = true end)
	task.spawn(function() while not came and not fading and os.clock() - start < 8 do task.wait(0.05) end; if not fading then go() end end)
end
arrive({ art }, function() show(art, 0, 1.8); task.wait(1.9); for _, f in rows do f.Visible = false end end)
arrive({ fogs[1] }, function() show(fogs[1], 0.62, 2.5); show(fogs[2], 0.7, 2.5) end)
local function tips(from: number, many: number) -- 帯と、代わる代わるの助言
	local my = turn
	show(base, 0.45, 0.5); show(fill, 0, 0.5)
	local i = math.random(0, many - 1)
	while gui.Parent and not fading and turn == my do
		if state.TextTransparency == 1 then tip.ImageRectOffset = Vector2.new(120, 468 + (from + i) * 48); show(tip, 0.05, 0.6) end
		task.wait(3.6)
		if fading or turn ~= my then break end
		show(tip, 1, 0.4); task.wait(0.45)
		i = (i + 1) % many
	end
end
arrive({ title }, function()
	show(credit, 0.45, 1)
	for i, o in inks do task.delay((i - 1) * 0.5, function() if not fading then show(o, 0, 1.3) end end) end
	if scene ~= "oni" then tips((scene == "marsh" or scene == "hana" or scene == "hama" or scene == "yu") and 4 or scene == "sando" and 8 or 0, scene == "sando" and 3 or (more or new or ura) and 4 or 8) return end
	while os.clock() - start < 6 do task.wait(0.1) end -- 起動した時は、景色と題字だけ。長く掛かる時に限って、帯を出す
	if turn == 1 and not gui:GetAttribute("Done") then tips(0, 8) end
end)
if jo then task.spawn(function()
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared", 30)
	local g, a = Shared and Shared:WaitForChild("Glyph", 30), Shared and Shared:WaitForChild("Assets", 30)
	if not g or not a then return end
	local G, A, list = require(g) :: any, (require(a) :: any).img, {}
	local big = math.min(0.118, 0.5 / (utf8.len(jo[1]) or 4))
	for _, l in { { "b", jo[1], side, 0.29, big }, { "m", jo[2], side + 0.062, 0.25, 0.056 } } do
		local i = 0
		for _, c in utf8.codes(l[2]) do
			i += 1
			local ch = utf8.char(c)
			local q, cell = G[l[1]].map[ch], G[l[1]].cell
			if not q then continue end
			table.insert(list, make("ImageLabel", { Name = "Jo", BackgroundTransparency = 1, Image = "rbxassetid://" .. tostring(A["type_" .. l[1] .. q[1]]), ImageRectOffset = Vector2.new(q[2], q[3]), ImageRectSize = Vector2.new(cell, cell), ImageColor3 = PAPER, ImageTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(l[3], l[4] + (i - 1) * l[5] * 0.94), Size = UDim2.fromScale(0.12, l[5]), ScaleType = Enum.ScaleType.Fit, ZIndex = 6 }, gui))
		end
	end
	arrive(list, function() for i, o in list do table.insert(inks, o); task.delay((i - 1) * 0.16, function() if not fading then show(o, 0, 1.0) end end) end end)
end) end
local shown = 0
local function step()
	local dt = Run.RenderStepped:Wait()
	local t = os.clock() - start
	local want = gui:GetAttribute("V") :: number? or math.min(0.15, t * 0.05)
	shown += (want - shown) * math.min(1, dt * 4)
	clip.Size = UDim2.fromScale(shown, 1)
	fill.Size = UDim2.new(0, barF.AbsoluteSize.X, 1, 0)
	-- 絵は 16:9 のまま、画面の端の端まで覆う（横に長い電話でも、左右に切れ目を出さない）
	local s, cam = gui.AbsoluteSize, workspace.CurrentCamera
	if cam then s = Vector2.new(math.max(s.X, cam.ViewportSize.X), math.max(s.Y, cam.ViewportSize.Y)) end
	local w = math.max(s.X, s.Y * 16 / 9) * (1.04 + 0.16 * (1 - math.exp(-t / 22))) -- ゆっくり奥へ
	if s.X > 0 then view.Size = UDim2.fromOffset(w, w * 9 / 16) end
	fogs[1].Position = UDim2.fromScale(-(t * 0.022) % 1.5 - 1.5, 0.56)
	fogs[2].Position = UDim2.fromScale(-(t * 0.05) % 2.2 - 2.2, 0.82)
	local e = gui:GetAttribute("Err") :: string? or t > 25 and not gui:GetAttribute("Done") and "回線が混み合っています。もう少しお待ちください" or nil
	if e and state.Text ~= e then state.Text, state.TextTransparency, tip.Visible = e, 0, false end
end
while not gui:GetAttribute("Done") do step() end
gui:SetAttribute("Err", nil)
if gui:GetAttribute("Front") then -- スタート画面：景色と題字を残して、待つ
	fading = true
	state.Visible = false
	turn = 2
	for _, o in { tip, credit, base, fill } do show(o, 1, 0.5) end
	if art.ImageTransparency > 0.5 then show(art, 0, 1.2) end
	for _, o in inks do if o.ImageTransparency > 0.5 then show(o, 0, 1.0) end end
	local next_ = make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ImageTransparency = 1, Image = Img.shrine, ZIndex = 2 }, view)
	task.spawn(function() pcall(function() Content:PreloadAsync({ next_ }) end) end)
	while not gui:GetAttribute("Go") do step() end
	-- 「始める」の後：里のロード画面。社の景色へ替わり、里の絵が届くまで、帯が進む
	fading, shown = false, 0
	show(next_, 0, 0.9)
	for _, o in inks do show(o, 1, 0.5) end
	inks = { cut(482, 6, 180, 464, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.8, 0.46), Size = UDim2.fromScale(0.3, 0.42) }) }
	task.delay(0.6, function() if not fading then show(inks[1], 0, 1.1) end end)
	show(credit, 0.45, 1)
	task.spawn(tips, 0, 8)
	while not gui:GetAttribute("In") do step() end
	while shown < 0.985 do step() end
	art:Destroy()
	art = next_
end
fading = true
clip.Size = UDim2.fromScale(1, 1)
local t = TweenInfo.new(1.1)
for _, o in { art, tip, credit, base, fill, fogs[1], fogs[2] } do Tween:Create(o, t, { ImageTransparency = 1 }):Play() end
for _, o in inks do Tween:Create(o, t, { ImageTransparency = 1 }):Play() end
for _, f in rows do if f.Visible then Tween:Create(f, t, { BackgroundTransparency = 1 }):Play() end end
for _, o in { back, shade } do Tween:Create(o, t, { BackgroundTransparency = 1 }):Play() end
Tween:Create(state, t, { TextTransparency = 1 }):Play()
task.wait(1.3)
gui:Destroy()
