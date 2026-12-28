--!strict
-- 里の井戸：釣瓶を下ろすと、一日に一度、思い出の品が上がる。集めた品は、棚で見返せる
local RS, Players = game:GetService("ReplicatedStorage"), game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local Well, Stage, Assets = require(Shared.Ido) :: any, require(Shared.Stage) :: any, require(Shared.Assets)
local Hud, Fx, Ink = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Ink")) :: any
local make, px, pic, at = Hud.make, Hud.px, Hud.pic, Ink.at
local me = Players.LocalPlayer
local Act = RS:WaitForChild("Net"):WaitForChild("Act")
local Ido = {}
local IMG = "rbxassetid://" .. tostring((Assets.img :: any).items8 or 0)
local W, H, C = 690, 344, 66
local WATER = Color3.fromRGB(120, 186, 206)
local shade = make("TextButton", { Name = "Ido", Size = UDim2.new(1, 400, 1, 200), Position = UDim2.fromOffset(-200, -100), BackgroundColor3 = Color3.fromRGB(5, 9, 12), BackgroundTransparency = 0.1, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 40 }, Hud.gui)
local box = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(W, H), BackgroundTransparency = 1, ZIndex = 41 }, shade)
local function text(o: any): any o.z = 45; return Ink.text(o, box) end
local function icon(props: any, parent: Instance): any
	local i = make("ImageLabel", { BackgroundTransparency = 1, Image = IMG, ImageRectSize = Vector2.new(192, 192), ZIndex = 44 }, parent)
	for k, v in props do i[k] = v end
	return i
end
-- 左：品の棚（四つの列＝四つの者）
text({ size = 26, font = "b", align = 0, pos = at(142, 2) }):set("思い出の品") -- 左上は、Roblox のボタンの場所。題は、その右から
local count = text({ ruby = false, size = 15, align = 1, anchor = Vector2.new(1, 0), pos = at(346, 14), color = Ink.DIM })
pic("thin", { Position = at(0, 42), Size = UDim2.fromOffset(px(346), px(4)), ImageColor3 = Ink.GOLD, ImageTransparency = 0.4, ZIndex = 44 }, box)
local cells: { any }, picked = {}, nil :: string?
local draw: () -> ()
local row: { [number]: number } = {}
local heads: { any } = {}
for i, w in Well.who do heads[i] = text({ ruby = false, size = 12, align = 0, wide = 62, lead = 1.2, pos = at(0, 74 + (i - 1) * 73), color = Ink.GOLD }) end
for _, q in Well.list do
	row[q.who] = (row[q.who] or 0) + 1
	local o = make("ImageButton", { Position = at(66 + (row[q.who] - 1) * 71, 52 + (q.who - 1) * 73), Size = at(C, C), BackgroundColor3 = Color3.fromRGB(52, 68, 78), BackgroundTransparency = 0.3, BorderSizePixel = 0, AutoButtonColor = false, ZIndex = 43 }, box)
	local edge = make("UIStroke", { Color = Ink.GOLD, Thickness = 1.5, Transparency = 1 }, o)
	local x, y = Well.pic(q.id)
	local i = icon({ Position = UDim2.fromScale(0.05, 0.05), Size = UDim2.fromScale(0.9, 0.9), ImageRectOffset = Vector2.new(x, y) }, o)
	o.Activated:Connect(function() if Ido.busy then return end; picked = q.id; Fx.sound("paper", nil, 0.3); draw() end)
	table.insert(cells, { id = q.id, i = i, edge = edge })
end
-- 右：選んだ品と、釣瓶
local glow = pic("glow", { AnchorPoint = Vector2.new(0.5, 0.5), Position = at(530, 96), Size = at(230, 230), ImageColor3 = WATER, ImageTransparency = 1, ZIndex = 43 }, box)
local big = icon({ AnchorPoint = Vector2.new(0.5, 0.5), Position = at(530, 96), Size = at(150, 150), ZIndex = 45 }, box)
local name = text({ size = 21, font = "b", align = 0.5, anchor = Vector2.new(0.5, 0), pos = at(530, 180) })
local whose = text({ ruby = false, size = 13, align = 0.5, anchor = Vector2.new(0.5, 0), pos = at(530, 210), color = Ink.GOLD })
local say = text({ size = 14, align = 0.5, wide = 310, lead = 1.45, anchor = Vector2.new(0.5, 0), pos = at(530, 232), color = Ink.DIM })
local function have(): { [string]: boolean } local t = {}; for _, k in string.split(me:GetAttribute("Ido") or "", ",") do if Well.of[k] then t[k] = true end end; return t end
local function able(): boolean return me:GetAttribute("Loaded") == true and (me:GetAttribute("IdoDay") or 0) < Well.day(workspace:GetServerTimeNow()) end
local go: any
go = Ink.button("釣瓶を下ろす", 516, 294, 170, 48, box, function()
	if Ido.busy then return end
	if not able() then Fx.sound("paper", nil, 0.3, 0.8) return end
	Ido.busy = true
	picked = nil; draw()
	Fx.sound("rustle", nil, 0.7, 0.7); task.delay(0.55, function() Fx.sound("splash", nil, 0.5, 0.8) end)
	say:set("釣瓶が、水を打つ音がした。")
	Act:FireServer("ido")
	local n = Ido.n
	task.delay(5, function() if Ido.busy and Ido.n == n then Ido.busy = false; say:set("手応えが無い。もう一度、試してみよう。") end end)
end, Ink.RED, 18)
Ink.button("戻る", 384, 298, 112, 40, box, function() Ido.close() end, nil, 16)
for _, o in box:GetDescendants() do if o:IsA("GuiObject") and o.ZIndex < 42 then o.ZIndex = 43 end end
Ido.busy, Ido.n = false, 0
function draw()
	local t, n = have(), 0
	local done = Stage.done(me:GetAttribute("Cleared"))
	for i, w in Well.who do heads[i]:set(done >= w.ch and w.name or "誰かの") end
	for _, c in cells do
		if t[c.id] then n += 1 end
		c.i.ImageColor3 = t[c.id] and Color3.new(1, 1, 1) or Color3.new(0, 0, 0)
		c.i.ImageTransparency = t[c.id] and 0 or 0.35
		c.edge.Transparency = c.id == picked and 0.1 or 1
	end
	count:set(n .. " ／ " .. #Well.list)
	local q = picked and Well.of[picked]
	big.Visible = q ~= nil
	if q then
		local x, y = Well.pic(q.id)
		big.ImageRectOffset = Vector2.new(x, y)
		big.ImageColor3, big.ImageTransparency = t[q.id] and Color3.new(1, 1, 1) or Color3.new(0, 0, 0), t[q.id] and 0 or 0.35
		name:set(t[q.id] and q.name or "まだ、水の底")
		whose:set(t[q.id] and (done >= Well.who[q.who].ch and Well.who[q.who].name .. "の、思い出の品" or "誰の物かは、まだ分からない") or "")
		say:set(t[q.id] and q.text or "井戸から上がるのを、待とう。")
	else name:set(""); whose:set(""); if not Ido.busy then say:set(able() and "一日に一度、ただで汲める。\n上がった品をお供に渡すと、なついて強くなる。" or "今日の分は、もう汲んだ。") end end
	local ok = able()
	local l = Well.left(workspace:GetServerTimeNow())
	go.t:set(ok and "釣瓶を下ろす" or l >= 3600 and "あと " .. math.ceil(l / 3600) .. " 時間" or "あと " .. math.ceil(l / 60) .. " 分")
	go.set(ok and not Ido.busy)
end
-- サーバーの返事。k: 品 / "tama" / "wait"
function Ido.reply(k: string, n: number)
	Ido.n += 1
	if not Ido.busy then draw() return end
	task.delay(1.1, function()
		Ido.busy = false
		if not shade.Visible then return end
		if k == "wait" then draw(); return end
		if k == "tama" then picked = nil; draw(); say:set("水の底で、鋼が光った。\n「玉鋼」を " .. n .. " つ、手に入れた。"); Fx.sound("kin", nil, 0.5) return end
		picked = k; draw()
		Fx.sound("water", nil, 0.5, 1.3); Fx.sound("suzu", nil, 0.5, 0.8); Fx.haptic(true)
		task.spawn(function() -- 黒い影のまま水から上がり、色が戻る
			local t = 0
			while t < 1.5 and picked == k and shade.Visible do
				t += task.wait()
				local u = math.clamp(t / 1.1, 0, 1); u = u * u * (3 - 2 * u)
				big.Position = at(530, 96 + 46 * (1 - u))
				local c = math.clamp((t - 0.45) / 0.8, 0, 1)
				big.ImageColor3, big.ImageTransparency = Color3.new(c, c, c), 0.6 * (1 - u)
				glow.ImageTransparency = 1 - 0.55 * math.sin(math.clamp(t / 1.5, 0, 1) * math.pi)
			end
			big.Position, glow.ImageTransparency = at(530, 96), 1
			draw()
		end)
	end)
end
function Ido.open() picked = nil; draw(); shade.Visible = true; Hud.deal = true; Fx.sound("water", nil, 0.35, 0.9) end
function Ido.close() if shade.Visible then shade.Visible = false; Hud.deal = false; Ido.busy = false; Fx.sound("paper", nil, 0.4, 0.9) end end
function Ido.on(): boolean return shade.Visible end
function Ido.able(): boolean return able() end
function Ido.show(id: string?) picked = id; draw() end
for _, k in { "Ido", "IdoDay", "Loaded" } do me:GetAttributeChangedSignal(k):Connect(function() if shade.Visible and not Ido.busy then draw() end end) end
return Ido
