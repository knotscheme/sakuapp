--!strict
-- 里での素材の取引。近くの人に申し込み、両方が承諾すると入れ替わる
local RS, Players, Http = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("HttpService")
local Shared = RS:WaitForChild("Shared")
local Forge, C = require(Shared.Forge), require(Shared.Config)
local Hud, Fx, Ink = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Ink")) :: any
local make, px, pic, at = Hud.make, Hud.px, Hud.pic, Ink.at
local Net, me = RS:WaitForChild("Net"), Players.LocalPlayer
local Act, FxR = Net:WaitForChild("Act"), Net:WaitForChild("Fx")
local Trade = {}
local W, H = 690, 344
local function send(what: string, a: any?, b: any?) Act:FireServer("trade", what, a, b) end
local shade = make("TextButton", { Name = "Trade", Size = UDim2.new(1, 400, 1, 200), Position = UDim2.fromOffset(-200, -100), BackgroundColor3 = Color3.fromRGB(7, 8, 9), BackgroundTransparency = 0.1, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 43 })
local box = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(W, H), BackgroundTransparency = 1 }, shade)
Ink.text({ ruby = false, size = 28, font = "b", align = 0, pos = at(150, -6), z = 5 }, box):set("取引")
local now_: any = nil
local by = 1 -- 一度に動かす数

-- 上の段：左が自分、右が相手
local sides: { any } = {}
for i = 1, 2 do
	local X = i == 1 and 0 or 352
	local f = make("Frame", { Position = at(X, 34), Size = at(338, 146), BackgroundColor3 = Color3.fromRGB(12, 12, 14), BackgroundTransparency = 0.3, BorderSizePixel = 0 }, box)
	pic("thin", { Size = UDim2.new(1, 0, 0, px(4)), ImageColor3 = Ink.GOLD, ImageTransparency = 0.4, ZIndex = 4 }, f)
	local face = Ink.face(1, 26, { Position = at(10, 11) }, f)
	local n = Ink.plain("", 15, { Position = at(44, 14), Size = at(170, 20), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 }, f)
	local yes = Ink.text({ ruby = false, size = 15, align = 1, anchor = Vector2.new(1, 0), pos = UDim2.new(1, -px(10), 0, px(14)), z = 5 }, f)
	local none = Ink.text({ ruby = false, size = 14, anchor = Vector2.new(0.5, 0.5), pos = UDim2.new(0.5, 0, 0, px(94)), color = Ink.DIM, z = 5 }, f)
	local cells = {}
	for k = 1, 6 do
		local o = make("TextButton", { Position = at(8 + (k - 1) * 54, 46), Size = at(52, 92), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 5 }, f)
		local c = Ink.text({ ruby = false, size = 15, anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0, px(48)), color = Ink.GOLD, z = 7 }, o)
		local t = Ink.text({ ruby = false, size = 11, lead = 1.2, wide = 52, anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0, px(66)), color = Ink.DIM, z = 7 }, o)
		cells[k] = { o = o, c = c, t = t }
		if i == 1 then o.Activated:Connect(function() if cells[k].id then send("put", cells[k].id, -by); Fx.sound("paper", nil, 0.3) end end) end
	end
	sides[i] = { f = f, face = face, n = n, yes = yes, none = none, cells = cells }
end
-- 下の段：自分の持ち物
local tell = Ink.text({ ruby = false, size = 13, align = 0, pos = at(6, 188), color = Ink.DIM, z = 5 }, box)
local bag = make("ScrollingFrame", { Position = at(0, 208), Size = at(W, 84), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = Ink.GOLD, ScrollingDirection = Enum.ScrollingDirection.X, CanvasSize = UDim2.new(), ZIndex = 5 }, box)
local held: { any } = {}
local function mats(): { [string]: number } local ok, v = pcall(function() return Http:JSONDecode(me:GetAttribute("Mat") or "{}") end); return ok and v or {} end
local okB: any
local many: any
many = Ink.button("一つずつ", 0, 300, 116, 42, box, function() by = by == 1 and 10 or 1; many.t:set(by == 1 and "一つずつ" or "十ずつ"); Fx.sound("paper", nil, 0.3) end, nil, 15)
Ink.button("やめる", 392, 300, 116, 42, box, function() send("stop") end, nil, 16)
okB = Ink.button("承諾する", 516, 296, 174, 50, box, function() if now_ then send("ok", not now_.ok) end end, Ink.RED, 20)

local function fill(s: any, give: { [string]: number }, mine: boolean)
	local k = 0
	for _, id in Forge.itemOrder do
		if not give[id] then continue end
		k += 1
		local q = s.cells[k]
		if q.id ~= id then
			if q.pic then q.pic:Destroy() end
			q.pic = Hud.icon(id, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = at(48, 48), ZIndex = 6 }, q.o)
			q.id = id
			q.t:set(Forge.items[id].name)
		end
		q.c:set("×" .. give[id])
	end
	for i = k + 1, 6 do local q = s.cells[i]; if q.pic then q.pic:Destroy(); q.pic = nil end; q.id = nil; q.c:set(""); q.t:set("") end
	s.none:set(k == 0 and (mine and "下の素材を押すと、ここに並ぶ" or "まだ、何も出していない") or "")
end
local function draw()
	local d = now_
	if not d then return end
	local p = Ink.who(d.who)
	for i, id in { me.UserId, d.who } do
		sides[i].face.Image = "rbxthumb://type=AvatarHeadShot&id=" .. math.max(1, id) .. "&w=150&h=150"
		sides[i].n.Text = i == 1 and me.DisplayName or p and p.DisplayName or ""
		local yes = i == 1 and d.ok or i == 2 and d.yes
		sides[i].yes:set(yes and "承諾した" or "考えている"); sides[i].yes:color(yes and Ink.GOLD or Ink.DIM)
	end
	fill(sides[1], d.mine, true); fill(sides[2], d.theirs, false)
	for _, o in held do o:Destroy() end
	held = {}
	local m, k = mats(), 0
	for _, id in Forge.itemOrder do
		local left = (m[id] or 0) - (d.mine[id] or 0)
		if left <= 0 then continue end
		local o = make("TextButton", { Position = at(k * 62, 0), Size = at(60, 80), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 5 }, bag)
		Hud.icon(id, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = at(46, 46), ZIndex = 6 }, o)
		Ink.text({ ruby = false, size = 13, anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0, px(45)), z = 6 }, o):set("×" .. left)
		Ink.text({ ruby = false, size = 10, anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0, px(63)), color = Ink.DIM, z = 6 }, o):set(Forge.items[id].name)
		o.Activated:Connect(function() send("put", id, math.min(by, left)); Fx.sound("paper", nil, 0.3) end)
		held[k + 1] = o
		k += 1
	end
	bag.CanvasSize = at(k * 62, 0)
end
-- 中身が変わった直後は押せない。その間、理由を出す
function Trade.step(r: BasePart, busy: boolean)
	local d = now_
	if not d then return end
	local empty = next(d.mine) == nil and next(d.theirs) == nil
	local hold = d.at - workspace:GetServerTimeNow()
	okB.t:set(d.ok and "取り消す" or "承諾する")
	okB.set(d.ok or not empty and hold <= 0, d.ok and Ink.INK or Ink.RED)
	tell:set(d.ok and "相手の承諾を、待っている" or empty and "出す物を選ぶ。素材だけを、やり取りできる" or hold > 0 and "中身が変わった。もう一度、よく確かめる" or next(d.theirs) == nil and "相手は、何も出していない。贈り物になる" or "両方が承諾すると、入れ替わる")
end
function Trade.close() now_ = nil; shade.Visible = false; Hud.deal = false end
-- 話せるほど近くの、いちばん近い人
function Trade.near(r: BasePart): Player?
	local best: Player?, bd = nil, 3.0 * C.M
	for _, p in Players:GetPlayers() do
		local q = p ~= me and p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if q and not p:GetAttribute("Going") then local d = ((q :: BasePart).Position - r.Position).Magnitude; if d < bd then best, bd = p, d end end
	end
	return best
end
function Trade.ask(p: Player) send("ask", p.UserId) end
FxR.OnClientEvent:Connect(function(k: string, a: any)
	if k == "trade_ask" then
		if Hud.choosing() or Hud.reading() or me:GetAttribute("Going") then send("no") return end
		Fx.sound("paper", nil, 0.7)
		local p = Ink.who(a)
		Hud.menu("取引の申し込み", "素材を、やり取りする", { { "受ける", function() send("yes") end }, { "断る", function() send("no") end } }, p and p.DisplayName)
	elseif k == "trade" then
		if typeof(a) ~= "table" then Trade.close() return end
		local first = now_ == nil
		now_ = a
		shade.Visible, Hud.deal = true, true
		if first then Hud.menu(nil); by = 1; many.t:set("一つずつ"); Fx.sound("paper", nil, 0.6) end
		draw()
	elseif k == "traded" and typeof(a) == "table" then Fx.sound("kin", nil, 0.6); Hud.got(a) end
end)
me:GetAttributeChangedSignal("Mat"):Connect(function() if now_ then draw() end end)
return Trade
