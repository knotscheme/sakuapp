--!strict
-- 地図。歩いた所だけ、モヤが晴れる（仲間が歩いても、自分の地図は晴れない）。章を終えると、全部晴れる
local RS, Players, Run, UIS = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("RunService"), game:GetService("UserInputService")
local Shared = RS:WaitForChild("Shared")
local Assets, Stage, Data = require(Shared.Assets) :: any, require(Shared.Stage) :: any, require(Shared:WaitForChild("Chart"))
local Hud, Ink, Fx = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Ink")) :: any, require(script.Parent:WaitForChild("Fx")) :: any
local make, px, pic = Hud.make, Hud.px, Hud.pic
local me = Players.LocalPlayer
local Chart = {}
local M, K = 3.2, 7.4 -- K: 紙の 1 m を、画面でいくつの大きさに描くか
local DARK, RED, FADE, GOLD, HAZE = Color3.fromRGB(38, 31, 27), Color3.fromRGB(150, 38, 28), Color3.fromRGB(110, 92, 72), Color3.fromRGB(226, 176, 84), Color3.fromRGB(26, 24, 27)
local MATE = { Color3.fromRGB(96, 176, 206), Color3.fromRGB(132, 186, 104), Color3.fromRGB(206, 132, 176), Color3.fromRGB(222, 142, 78), Color3.fromRGB(170, 150, 220), Color3.fromRGB(214, 206, 120), Color3.fromRGB(120, 200, 176) }
local function img(n: string): string return "rbxassetid://" .. (Assets.img[n] or 0) end
local function set(i: number, props: any, parent: Instance): any -- 1〜3 煙、4 灯り、5 地図、6 矢印、7 丸
	local o = make("ImageLabel", { BackgroundTransparency = 1, Image = img("chart_set"), ImageRectOffset = i < 5 and Vector2.new((i - 1) * 256, 0) or Vector2.new((i - 5) * 128, 256), ImageRectSize = i < 5 and Vector2.new(256, 256) or Vector2.new(128, 128), AnchorPoint = Vector2.new(0.5, 0.5) }, parent)
	for k, v in props do o[k] = v end
	return o
end
local shade = make("ImageButton", { Name = "Chart", Size = UDim2.new(1, 400, 1, 200), Position = UDim2.fromOffset(-200, -100), BackgroundColor3 = Color3.fromRGB(226, 209, 176), BorderSizePixel = 0, AutoButtonColor = false, Visible = false, ZIndex = 40 })
local paper = make("ImageLabel", { Size = UDim2.new(1, -400, 1, -200), Position = UDim2.fromOffset(200, 100), BackgroundTransparency = 1, ZIndex = 40 }, shade)
local sheet = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 120, 1, 120), BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Crop, ZIndex = 40 }, paper) -- 切り欠きの外まで、紙で覆う
local roll = make("ScrollingFrame", { Position = UDim2.fromOffset(0, -60), Size = UDim2.new(1, 0, 1, 120), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(), ZIndex = 41 }, paper)
local PAD = 150 -- 紙の上と下の余り
local n, blobs, names, laid, clear = 0, {} :: { [number]: any }, {} :: { any }, "", false
local field: any, layA: any, layB: any, warm: any, arrow: any, you: any = nil, nil, nil, nil, nil, nil
local dots: { any } = {}
local head: any = nil
local function done(): boolean return table.find(string.split(me:GetAttribute("Cleared") or "", ","), Stage.key(n)) ~= nil end
local function at(u: number, v: number): UDim2 return UDim2.fromOffset(px(u * K), px(v * K)) end
-- 名は、そこへ着いてから
local function known(u: number, v: number): boolean
	local c = Data.list[n]
	return clear or Data.has(laid, (v // Data.cell) * c.cols + u // Data.cell)
end
local function refresh()
	laid, clear = me:GetAttribute("Chart") or "", done()
	for i, o in blobs do if clear or Data.has(laid, i) then o:Destroy(); blobs[i] = nil end end
	for _, q in names do q.f.Visible = known(q.u, q.v) end
end
local function build()
	if n == Stage.n then return end
	n = Stage.n
	if field then field:Destroy() end
	blobs, names = {}, {}
	local c = Data.list[n]
	sheet.Image = img("chart_paper")
	roll.CanvasSize = UDim2.fromOffset(0, px(c.high * K) + px(PAD * 2))
	field = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, px(PAD)), Size = at(Data.wide, c.high), BackgroundTransparency = 1, ZIndex = 41 }, roll)
	local t = Data.wide -- 絵の一枚は、紙の幅と同じ高さ
	for i = 1, c.tiles do make("ImageLabel", { Position = at(0, (i - 1) * t), Size = UDim2.fromOffset(px(t * K) + 1, px(t * K) + 1), BackgroundTransparency = 1, Image = img(`chart_{n}_{i}`), ZIndex = 41 }, field) end
	local rng = Random.new(n * 7)
	-- 名の札は、モヤの上（着いた所だけに出るので、欠けさせない）
	local function label(u: number, v: number, dx: number, dy: number, s: string, big: boolean)
		local f = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 46 }, field)
		if big then
			pic("disc", { AnchorPoint = Vector2.new(0.5, 0.5), Position = at(u, v), Size = UDim2.fromOffset(px(#s > 9 and 92 or 64), px(64)), ImageColor3 = Color3.fromRGB(168, 40, 26), ZIndex = 46 }, f)
			Ink.text({ ruby = false, size = #s > 9 and 15 or #s > 6 and 18 or 23, font = "b", ink = true, anchor = Vector2.new(0.5, 0.5), pos = at(u, v), color = Color3.fromRGB(244, 232, 206), z = 47 }, f):set(s)
		else
			local x, y, l = u + dx, v + dy, math.sqrt(dx * dx + dy * dy)
			make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = at(u + dx / 2, v + dy / 2), Size = UDim2.fromOffset(px(l * K), 1), Rotation = math.deg(math.atan2(dy, dx)), BackgroundColor3 = DARK, BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 46 }, f)
			set(7, { Position = at(u, v), Size = UDim2.fromOffset(px(13), px(13)), ImageColor3 = Color3.fromRGB(196, 50, 32), ZIndex = 46 }, f)
			local w = #s // 3 * 14.6 + 14
			local b = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = at(x, y), Size = UDim2.fromOffset(px(w), px(24)), BackgroundColor3 = Color3.fromRGB(238, 225, 196), BackgroundTransparency = 0.06, BorderSizePixel = 0, ZIndex = 46 }, f)
			make("UICorner", { CornerRadius = UDim.new(0, 3) }, b)
			Ink.text({ ruby = false, size = 14, ink = true, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = DARK, z = 47 }, b):set(s)
		end
		table.insert(names, { f = f, u = u, v = v })
	end
	for _, p in c.pins do label(p[1], p[2], p[4], p[5], p[3], false) end
	label(c.boss[1], c.boss[2], 0, 0, c.boss[3], true)
	-- モヤ：煙のかたまりを、互いに重ねて隙間なく。二つの組に分けて、逆向きにゆっくり流す
	layA = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 44 }, field)
	layB = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 45 }, field)
	for j = 0, c.rows - 1 do for i = 0, c.cols - 1 do
		if string.sub(c.mask[j + 1], i + 1, i + 1) == "0" then continue end
		local e, d = Data.cell, rng:NextNumber(13.5, 16)
		blobs[j * c.cols + i] = set(rng:NextInteger(1, 3), { Position = at((i + 0.5) * e + rng:NextNumber(-0.7, 0.7), (j + 0.5) * e + rng:NextNumber(-0.7, 0.7)), Size = at(d, d), Rotation = rng:NextInteger(0, 359), ImageColor3 = HAZE:Lerp(Color3.fromRGB(92, 84, 82), rng:NextNumber() ^ 2 * 0.8), ImageTransparency = 0, ZIndex = (i + j) % 2 == 0 and 44 or 45 }, (i + j) % 2 == 0 and layA or layB)
	end end
	warm = set(4, { Size = at(30, 30), ImageColor3 = Color3.fromRGB(255, 176, 84), ImageTransparency = 0.45, ZIndex = 46 }, field)
	arrow = set(6, { Size = UDim2.fromOffset(px(34), px(34)), ZIndex = 49 }, field)
	you = make("Frame", { Size = UDim2.fromOffset(px(48), px(18)), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = DARK, BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 49 }, field)
	make("UICorner", { CornerRadius = UDim.new(0, 3) }, you)
	Ink.text({ ruby = false, size = 12, font = "b", ink = true, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = Color3.fromRGB(252, 232, 180), z = 50 }, you):set("あなた")
	dots = {}
	if head then head:Destroy() end
	head = make("Frame", { Position = Ink.at(20, 20), Size = Ink.at(180, 110), BackgroundTransparency = 1, ZIndex = 51 }, paper)
	for i = 0, 2 do set(1, { Position = Ink.at(18 + i * 56, 38), Size = Ink.at(180, 170), Rotation = i * 80, ImageColor3 = Color3.fromRGB(226, 209, 176), ZIndex = 51 }, head) end -- 題の下は、モヤが流れて来ても紙のまま
	Ink.text({ ruby = false, size = 14, align = 0, ink = true, pos = Ink.at(2, 0), color = RED, z = 52 }, head):set(c.head)
	Ink.text({ ruby = false, size = 25, font = "b", align = 0, ink = true, pos = Ink.at(0, 20), color = DARK, z = 52 }, head):set(c.name)
	Ink.text({ ruby = false, size = 14, align = 0, ink = true, pos = Ink.at(2, 56), color = FADE, z = 52 }, head):set(c.place)
end
local function spot(p: Player): (number?, number?, any)
	local r: any = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	if not r then return nil, nil, nil end
	local u, v = Data.lay(n, -r.Position.X / M, r.Position.Z / M)
	return math.clamp(u, 0, Data.wide), math.clamp(v, 0, Data.list[n].high), r
end
local function step()
	local t = os.clock()
	layA.Position, layB.Position = UDim2.fromOffset(math.sin(t * 0.22) * px(9), math.cos(t * 0.17) * px(6)), UDim2.fromOffset(-math.sin(t * 0.19 + 1) * px(9), -math.cos(t * 0.23) * px(6))
	local u, v, r = spot(me)
	arrow.Visible, warm.Visible, you.Visible = u ~= nil, u ~= nil, u ~= nil
	if u and v then
		local l = r.CFrame.LookVector
		arrow.Position, arrow.Rotation, warm.Position, warm.ImageTransparency = at(u, v), math.deg(math.atan2(-l.X, l.Z)), at(u, v), 0.45 + 0.06 * math.sin(t * 2.1)
		you.Position = at(u, v) + UDim2.fromOffset(0, px(19))
	end
	local k = 0
	for _, p in Players:GetPlayers() do -- 仲間は、モヤの中でも見える
		if p == me then continue end
		k += 1
		local q = dots[k]
		if not q then
			q = { o = set(7, { Size = UDim2.fromOffset(px(20), px(20)), ImageColor3 = MATE[(k - 1) % #MATE + 1], ZIndex = 47 }, field) }
			q.t = Ink.plain("", 15, { AnchorPoint = Vector2.new(0.5, 0), Size = Ink.at(130, 20), TextColor3 = Color3.fromRGB(250, 244, 228), TextStrokeColor3 = DARK, TextStrokeTransparency = 0, ZIndex = 48 }, field)
			dots[k] = q
		end
		local a, b = spot(p)
		q.o.Visible, q.t.Visible = a ~= nil, a ~= nil
		if a and b then q.o.Position, q.t.Position, q.t.Text = at(a, b), at(a, b) + UDim2.fromOffset(0, px(11)), p.DisplayName end
	end
	for i = k + 1, #dots do dots[i].o.Visible, dots[i].t.Visible = false, false end
end
local loop: any = nil
function Chart.open(on: boolean)
	if on and not Data.list[Stage.n] or shade.Visible == on then return end
	if on then
		build(); refresh(); step()
		local _, v = spot(me)
		local h = workspace.CurrentCamera.ViewportSize.Y + 120
		roll.CanvasPosition = Vector2.new(0, math.max(0, math.min((v or 0) * px(K * 100) / 100 + px(PAD) - h / 2, px(Data.list[n].high * K) + px(PAD * 2) - h)))
		loop = Run.RenderStepped:Connect(step)
	elseif loop then loop:Disconnect(); loop = nil end
	shade.Visible, Hud.map = on, on
	Fx.sound("paper", nil, 0.5, on and 1 or 0.85)
end
function Chart.shut() if shade.Visible then Chart.open(false) end end
me:GetAttributeChangedSignal("Chart"):Connect(function() if shade.Visible then refresh() end end)
me:GetAttributeChangedSignal("Cleared"):Connect(function() if shade.Visible then refresh() end end)
local function button(s: string, w: number, low: boolean, color: Color3, go: () -> ())
	local o = make("TextButton", { AnchorPoint = Vector2.new(1, low and 1 or 0), Position = UDim2.new(1, -px(14), low and 1 or 0, low and -px(14) or px(14)), Size = Ink.at(w, 42), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 52 }, paper)
	pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = color, ImageTransparency = 0.05, ZIndex = 52 }, o)
	Ink.text({ ruby = false, size = 16, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), z = 53 }, o):set(s)
	o.Activated:Connect(go)
end
button("閉じる", 116, false, Ink.INK, function() Chart.open(false) end)
button(Hud.touch and "里へ帰る" or "H　里へ帰る", 140, true, RED, function() Chart.open(false); if Hud.press.home then Hud.press.home(true) end end)
-- 右上の札（前は「里へ帰る」だった所）
local tag = Ink.tab(Hud.touch and "　地図" or "　M　地図", function() if not Hud.choosing() then Chart.open(true) end end)
tag.Position = UDim2.new(1, -px(10), 0, px(10))
set(5, { Position = UDim2.new(0, px(Hud.touch and 30 or 22), 0.5, 0), Size = Ink.at(20, 20), ZIndex = 2 }, tag)
function Chart.tab(on: boolean)
	if not on then Chart.shut() end
	on = on and not Hud.hush and Data.list[Stage.n] ~= nil -- 地図の無い所では、札も出さない
	if tag.Visible ~= on then tag.Visible = on; Hud.comboSeat(on) end
end
function Chart.key() if shade.Visible then Chart.open(false) elseif tag.Visible and not Hud.choosing() then Chart.open(true) end end
UIS.InputBegan:Connect(function(i, used) if not used and i.KeyCode == Enum.KeyCode.M and (tag.Visible or shade.Visible) then Chart.key() end end)
return Chart
