--!strict
-- 出発の部屋：四つの席に、来た人と支度のようすが並ぶ。みんなの準備がそろうと、親が出発できる
local RS, Players, Run, Tween, Http = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("RunService"), game:GetService("TweenService"), game:GetService("HttpService")
local Shared = RS:WaitForChild("Shared")
local Assets, Stage, Forge, C = require(Shared.Assets), require(Shared.Stage), require(Shared.Forge), require(Shared.Config)
local Raid = require(Shared.Raid) :: any
local Hud, Fx, Ink, Talk = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Ink")) :: any, require(script.Parent:WaitForChild("Talk")) :: any
local Gear = require(script.Parent:WaitForChild("Gear")) :: any
local make, px, pic, at = Hud.make, Hud.px, Hud.pic, Ink.at
local State, Act, me, img = RS:WaitForChild("State"), RS:WaitForChild("Net"):WaitForChild("Act"), Players.LocalPlayer, Assets.img :: any
local Meet = {}
local W, H = 690, 344
local function top(ch: string): number return Stage.of(ch) == Stage.raid and Raid.party or C.village.party end -- 催しの討伐は、八人まで
local SCENE = Stage.scene
local gui = make("ScreenGui", { Name = "Meet", ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false, DisplayOrder = 3, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Hud.gui.Parent)
local root = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Text = "", AutoButtonColor = false, ClipsDescendants = true }, gui)
local bg = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.06, 1.06), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop, ImageColor3 = Color3.fromRGB(150, 150, 146), ZIndex = 1 }, root)
local fogs = {}
for i = 0, 1 do fogs[i + 1] = make("ImageLabel", { AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromScale(1.01, 0.62), BackgroundTransparency = 1, Image = "rbxassetid://" .. img.load_fog, ImageColor3 = Color3.fromRGB(150, 164, 168), ImageTransparency = 0.6, ZIndex = 2 }, root) end
local dark = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(4, 5, 7), BorderSizePixel = 0, ZIndex = 3 }, root)
make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.42), NumberSequenceKeypoint.new(0.5, 0.5), NumberSequenceKeypoint.new(1, 0.12) }) }, dark)
local box = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(W, H), BackgroundTransparency = 1, ZIndex = 4 }, root)
local roomP = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4 }, box)
local listP = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4, Visible = false }, box)
Run.RenderStepped:Connect(function()
	if not gui.Enabled then return end
	local u = os.clock() * 0.012 % 1
	for i, f in fogs do f.Position = UDim2.fromScale(u - i + 1, 1.1) end
end)

---------------------------------------------------------------- サーバーの部屋の一覧
function Meet.rooms(): { any }
	local s = State:GetAttribute("Rooms")
	if typeof(s) ~= "string" or s == "" then return {} end
	local ok, l = pcall(function() return Http:JSONDecode(s) end)
	return ok and l or {}
end
function Meet.mine(): any for _, q in Meet.rooms() do if table.find(q.list, me.UserId) then return q end end return nil end
local function send(what: string, v: any?) Act:FireServer("gate", what, v) end

---------------------------------------------------------------- 部屋
local chap = Ink.text({ ruby = false, size = 14, lead = 1.2, anchor = Vector2.new(0.5, 0), pos = at(12, 48), color = Ink.GOLD, z = 6 }, roomP)
local name = Ink.text({ ruby = false, size = 38, font = "b", lead = 1.06, anchor = Vector2.new(0.5, 0), pos = at(46, 44), z = 6 }, roomP)
local place = Ink.text({ ruby = false, size = 14, align = 0, pos = at(150, 6), color = Ink.DIM, z = 6 }, roomP)
local wait_ = Ink.text({ ruby = false, size = 15, align = 1, anchor = Vector2.new(1, 0), pos = at(W, 6), z = 6 }, roomP)
pic("thin", { Position = at(140, 28), Size = at(W - 140, 4), ImageColor3 = Ink.GOLD, ImageTransparency = 0.45, ZIndex = 5 }, roomP)
local cards: { any } = {}
for i = 1, math.max(C.village.party, Raid.party) do
	local f = make("Frame", { Position = at(94 + (i - 1) * 151, 38), Size = at(143, 172), BackgroundColor3 = Color3.fromRGB(10, 10, 12), BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 4 }, roomP)
	make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.7, 0.25), NumberSequenceKeypoint.new(1, 1) }) }, f)
	local top = pic("thin", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(1.02, 0, 0, px(5)), ZIndex = 5 }, f)
	local face, edge = Ink.face(1, 62, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, px(14)) }, f)
	local ring = pic("enso", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, px(14)), Size = at(62, 62), ImageColor3 = Ink.DIM, ImageTransparency = 0.6, ZIndex = 5 }, f)
	local n = Ink.plain("", 15, { Position = UDim2.new(0, px(6), 0, px(80)), Size = UDim2.new(1, -px(12), 0, px(18)), ZIndex = 6 }, f)
	local arm = Ink.text({ ruby = false, size = 12, anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0, px(100)), color = Ink.GOLD, z = 6 }, f)
	local state = Ink.text({ ruby = false, size = 14, anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0, px(126)), color = Ink.DIM, z = 6 }, f)
	local host = Ink.text({ ruby = false, size = 17, font = "b", align = 0, pos = at(9, 8), color = Ink.GOLD, z = 6 }, f)
	local seal = Ink.fuda(1, 104, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -px(22), 0, px(118)), Rotation = 7, Visible = false, ZIndex = 8 }, f)
	local z = make("UIScale", { Scale = 1 }, seal)
	local q: any = { f = f, top = top, face = face, edge = edge, ring = ring, n = n, arm = arm, state = state, host = host, seal = seal, z = z }
	q.out = Ink.button("外す", 44, 142, 56, 28, f, function() if q.id then send("kick", q.id) end end, nil, 12)
	cards[i] = q
	-- 席の並べ方：四人までは縦長の札、八人の部屋は二段の横札
	local full = { seal.Size, seal.Position }
	function q.fit(small: boolean)
		if q.small == small then return end
		q.small = small
		f.Position, f.Size = small and at(94 + (i - 1) % 4 * 151, 38 + (i - 1) // 4 * 88) or at(94 + (i - 1) * 151, 38), small and at(143, 84) or at(143, 172)
		local s = small and at(44, 44) or at(62, 62)
		face.Size, ring.Size = s, s
		face.Position = small and UDim2.fromOffset(px(30), px(18)) or UDim2.new(0.5, 0, 0, px(14))
		ring.Position = face.Position
		n.Position, n.Size = small and at(56, 12) or at(6, 80), small and at(84, 18) or UDim2.new(1, -px(12), 0, px(18))
		n.TextSize = small and px(13) or px(15)
		arm.f.Position = small and at(98, 33) or UDim2.new(0.5, 0, 0, px(100))
		state.f.Position = small and at(98, 56) or UDim2.new(0.5, 0, 0, px(126))
		state.o.size = small and px(11) or px(14); state:draw()
		host.f.Position = small and at(5, 2) or at(9, 8)
		seal.Size, seal.Position = small and UDim2.fromOffset(full[1].X.Offset * 0.68, full[1].Y.Offset * 0.68) or full[1], small and at(116, 44) or full[2]
		q.out.o.Position, q.out.o.Size = small and at(74, 52) or at(44, 142), small and at(50, 24) or at(56, 28)
	end
end
-- 御札の列
local strip = {}
for i = 1, 10 do
	local o = make("TextButton", { Position = at(94 + (i - 1) * 60, 216), Size = at(56, 76), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 5 }, roomP)
	local f = Ink.fuda(i, 74, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ImageColor3 = Color3.fromRGB(196, 190, 182) }, o)
	o.Activated:Connect(function()
		if not Talk.stamp(i) then return end
		f.Rotation = -5
		Tween:Create(f, TweenInfo.new(0.3), { Rotation = 0 }):Play()
	end)
	strip[i] = f
end
local shown = false -- 部屋の画面を開いているか（部屋に居たまま、里を歩ける）
local function show(on: boolean) gui.Enabled = on; Hud.meet = on end
Ink.button("部屋を出る", 90, 300, 112, 42, roomP, function() send("leave"); shown = false; show(false) end, nil, 15)
Ink.button("身支度", 206, 300, 100, 42, roomP, function() Gear.open("kit") end, nil, 15)
Ink.button("里を歩いて待つ", 310, 300, 146, 42, roomP, function() shown = false; show(false) end, nil, 15)
local mainB: any = nil
local act: (() -> ())? = nil
mainB = Ink.button("準備よし", 476, 296, 214, 50, roomP, function() if act then act() end end, Ink.RED, 21)

local was: { [number]: boolean } = {}
local function draw()
	local q = Meet.mine()
	if not q then return end
	local n = Stage.of(q.ch)
	local a, b = string.match(Stage.name[n][1], "^(.-)　(.+)$")
	local function down(s: string): string local t = {}; for _, c in utf8.codes(s) do table.insert(t, utf8.char(c)) end; return table.concat(t, "\n") end
	chap:set(down(a or "")); name:set(down(b or Stage.name[n][1]))
	name.o.size = px((utf8.len(b or "") or 0) > 5 and 32 or 38); name:draw()
	place:set(Stage.name[n][2] .. "　難しさ　" .. C.level[q.lv or 1].name)
	bg.Image = "rbxassetid://" .. (img[SCENE[n]] or img.load_torii)
	local ready, host = 0, q.list[1] == me.UserId
	local seats = top(q.ch)
	for i, k in cards do
		k.f.Visible = i <= seats
		if i > seats then k.id = nil; continue end
		k.fit(seats > 4)
		local id = q.list[i]
		local ok = id ~= nil and (i == 1 or q.ok[i] == true)
		k.id = id
		k.face.Visible, k.n.Visible, k.ring.Visible = id ~= nil, id ~= nil, id == nil
		k.top.ImageColor3 = id and Ink.GOLD or Ink.DIM
		k.top.ImageTransparency = id and 0.2 or 0.7
		k.f.BackgroundTransparency = id and 0.25 or 0.6
		k.out.o.Visible = host and id ~= nil and i > 1 and not ok
		if not id then
			k.arm:set(""); k.host:set(""); k.state:set("空いた席"); k.state:color(Ink.DIM); k.seal.Visible = false
			was[i] = false
			continue
		end
		if ok then ready += 1 end
		local p = Ink.who(id)
		k.face.Image = "rbxthumb://type=AvatarHeadShot&id=" .. math.max(1, id) .. "&w=150&h=150"
		k.n.Text = p and p.DisplayName or ""
		local s = p and Forge.swords[p:GetAttribute("Blade") or "mumei"]
		k.arm:set(s and s.name or "無銘")
		k.host:set(i == 1 and "親" or "")
		k.state:set(i == 1 and "支度を待っている" or ok and "" or "支度中")
		k.state:color(Ink.DIM)
		local mark = i > 1 and ok
		if mark and not was[i] then -- 札を、貼り付ける
			k.z.Scale = 1.7
			Tween:Create(k.z, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 1 }):Play()
			if shown then Fx.sound("stamp", nil, 0.6, 1.2) end
		end
		k.seal.Visible = mark
		was[i] = mark
	end
	local all = ready == #q.list
	wait_:set(#q.list < 2 and "仲間を待っている" or all and "みんなの準備が、そろった" or "準備よし　" .. ready - 1 .. " / " .. #q.list - 1)
	wait_:color(all and #q.list > 1 and Ink.GOLD or Ink.PAPER)
	if host then
		cards[1].state:set(#q.list < 2 and "仲間を待っている" or all and "いつでも発てる" or "支度を待っている")
		mainB.t:set(#q.list < 2 and "一人で出発" or "出発")
		mainB.set(all, Ink.RED)
		act = function() send("go") end
	else
		local i = table.find(q.list, me.UserId) or 1
		local ok = q.ok[i] == true
		mainB.t:set(ok and "準備をやり直す" or "準備よし")
		mainB.set(true, ok and Ink.INK or Ink.RED)
		act = function() send("ok", not ok) end
	end
end
-- 席の上に、御札や言葉を大きく出す
local pops: { [number]: any } = {}
table.insert(Talk.heard, function(id: number, s: string)
	if not shown then return end
	for i, k in cards do
		if k.id ~= id then continue end
		if pops[i] then pops[i]:Destroy() end
		local n = tonumber(string.match(s, "^#(%d+)$") or "")
		local c = make("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, k.small and px(42) or px(84)), Size = at(143, 170), BackgroundTransparency = 1, GroupTransparency = 0, ZIndex = 9 }, k.f)
		pops[i] = c
		local z = make("UIScale", { Scale = 0.6 }, c)
		local put = { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = -4 }
		if n then Ink.fuda(n, 158, put, c) else Ink.word(s, 158, put, c) end
		Tween:Create(z, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		task.delay(2.4, function() Tween:Create(c, TweenInfo.new(0.4), { GroupTransparency = 1 }):Play(); task.wait(0.45); if pops[i] == c then pops[i] = nil end; c:Destroy() end)
	end
end)

---------------------------------------------------------------- 開いている部屋の一覧
Ink.text({ ruby = false, size = 30, font = "b", align = 0, pos = at(150, -4), z = 6 }, listP):set("仲間の部屋")
pic("thin", { Position = at(140, 40), Size = at(W - 140, 4), ImageColor3 = Ink.GOLD, ImageTransparency = 0.45, ZIndex = 5 }, listP)
local rowsF = make("ScrollingFrame", { Position = at(0, 50), Size = at(W, 238), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = Ink.GOLD, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 5 }, listP)
local rows: { any } = {}
local other: (() -> ())? = nil
local function drawList()
	for _, o in rows do o:Destroy() end
	rows = {}
	local l = Meet.rooms()
	rowsF.CanvasSize = at(0, #l * 60)
	for i, q in l do
		local n = Stage.of(q.ch)
		local o = make("Frame", { Position = at(0, (i - 1) * 60), Size = at(W - 8, 56), BackgroundTransparency = 1, ZIndex = 5 }, rowsF)
		pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = Ink.INK, ImageTransparency = 0.12, ZIndex = 5 }, o)
		Ink.text({ ruby = false, size = 19, align = 0, pos = at(40, 9), z = 6 }, o):set(Stage.name[n][1])
		Ink.text({ ruby = false, size = 12, align = 0, pos = at(40, 34), color = Ink.DIM, z = 6 }, o):set(Stage.name[n][2] .. "　" .. C.level[q.lv or 1].name .. "　" .. #q.list .. " / " .. top(q.ch))
		for k, id in q.list do Ink.face(id, #q.list > 4 and 27 or 38, { Position = at(300 + (k - 1) * (#q.list > 4 and 29 or 48), #q.list > 4 and 14 or 9), ZIndex = 6 }, o) end
		local can = n == Stage.raid and (Raid.may(me:GetAttribute("Cleared")) or me:GetAttribute("Admin") == true) or n ~= Stage.raid and Stage.open(n, me:GetAttribute("Cleared"), me:GetAttribute("Admin"))
		local full = #q.list >= top(q.ch)
		Ink.button(full and "満員" or can and "入る" or "まだ行けない", 536, 7, 128, 42, o, function() send("join", q.id) end, Ink.RED, can and 17 or 13).set(can and not full)
		rows[i] = o
	end
end
Ink.button("ほかの霧へ行く", 0, 298, 170, 44, listP, function() show(false); listP.Visible = false; if other then other() end end)
Ink.button("閉じる", W - 128, 298, 128, 44, listP, function() show(false); listP.Visible = false end)

---------------------------------------------------------------- 開け閉め
function Meet.open()
	if not Meet.mine() then return end
	shown = true
	listP.Visible, roomP.Visible = false, true
	draw(); show(true)
	Fx.sound("paper", nil, 0.6)
end
function Meet.list(fallback: () -> ())
	other = fallback
	bg.Image = "rbxassetid://" .. img.load_torii
	listP.Visible, roomP.Visible = true, false
	drawList(); show(true)
	Fx.sound("paper", nil, 0.6)
end
function Meet.close() shown = false; listP.Visible = false; show(false) end
local had = false
State:GetAttributeChangedSignal("Rooms"):Connect(function()
	local q = Meet.mine()
	if q and not had then had = true; Meet.open()
	elseif not q then
		had, was = false, {}
		if shown then shown = false; show(false) end
	end
	if shown then draw() elseif listP.Visible then if #Meet.rooms() == 0 then Meet.close() else drawList() end end
end)
-- 刀を替えた時・身支度を開いている間
Hud.meetPick = function(i: number) if shown and i >= 1 and i <= 10 then Talk.stamp(i) end end
function Meet.step()
	if Hud.meet then gui.Enabled = not Hud.gear and not Hud.opt end
end
task.spawn(function() while true do task.wait(1); if shown then draw() end end end) -- 仲間が持ち替えた刀も、すぐ映る
return Meet
