--!strict
-- 番付の画面：主を一人で祓う速さ（章と難しさを選ぶ）と、祓った数
local RS, Players = game:GetService("ReplicatedStorage"), game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local Ban, Stage, Yokai, C = require(Shared.Ban) :: any, require(Shared.Stage) :: any, require(Shared.Yokai) :: any, require(Shared.Config) :: any
local Dan = require(Shared.Dan) :: any
local Tou = require(Shared:WaitForChild("Tou")) :: any
local Hud, Fx, Ink = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Ink")) :: any
local make, px, at = Hud.make, Hud.px, Ink.at
local me = Players.LocalPlayer
local Act, FxR = RS:WaitForChild("Net"):WaitForChild("Act"), RS:WaitForChild("Net"):WaitForChild("Fx")
local B = {}
local W, H, L = 690, 344, 168
local shade = make("TextButton", { Name = "Banzuke", Size = UDim2.new(1, 400, 1, 200), Position = UDim2.fromOffset(-200, -100), BackgroundColor3 = Color3.fromRGB(12, 11, 12), BackgroundTransparency = 0.04, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 50 })
local box = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(W, H), BackgroundTransparency = 1, ZIndex = 51 }, shade)
local function lift(o: any) for _, d in o:GetDescendants() do if d:IsA("GuiObject") and d.ZIndex < 51 then d.ZIndex += 51 end end end
Ink.text({ ruby = false, size = 28, font = "b", align = 0, pos = at(140, 0), z = 55 }, box):set("番付") -- 左上は Roblox のボタンが重なる
local head = Ink.text({ ruby = false, size = 15, align = 0, pos = at(208, 8), color = Ink.GOLD, z = 55 }, box)
local chapter, level = 1, 1 -- chapter 0: 祓った数
local pick: () -> ()
local waiting = false -- 返事を待っている
Ink.button("戻る", 602, 0, 88, 38, box, function() B.close() end, nil, 16)
local lvs: { any } = {}
for i, l in C.level do lvs[i] = Ink.button(l.name, L + (i - 1) * 78, 34, 74, 34, box, function() level = i; Fx.sound("paper", nil, 0.35); pick() end, nil, 15) end
lift(box)
local left = make("ScrollingFrame", { Position = at(0, 40), Size = at(L - 14, H - 40), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = Ink.GOLD, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(), ZIndex = 52 }, box)
local tabs: { any } = {}
local order = { 0 }
if C.dan then table.insert(order, 1, -1) end -- -1: 今月の段位
if Tou.on then table.insert(order, 1, -2) end -- -2: 百灯の塔
for n = 1, math.min(#Stage.ids, Stage.last) do table.insert(order, n) end
for i, n in order do
	local t = Ink.button(n == 0 and "祓った数" or n == -2 and "百灯の塔" or n == -1 and "段位" or Yokai.list[Stage.boss[n]].name, 0, (i - 1) * 42, L - 22, 38, left, function() chapter = n; Fx.sound("paper", nil, 0.35); pick() end, nil, 15)
	tabs[i] = { b = t, n = n }
end
lift(left)
left.CanvasSize = UDim2.fromOffset(0, px(#order * 42))
local list = make("ScrollingFrame", { Position = at(L, 74), Size = at(W - L, H - 74 - 44), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = Ink.GOLD, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(), ZIndex = 52 }, box)
local none = Ink.text({ ruby = false, size = 15, anchor = Vector2.new(0.5, 0.5), pos = at(L + (W - L) / 2, 180), color = Ink.DIM, z = 55 }, box)
local foot = make("Frame", { Position = at(L, H - 38), Size = at(W - L, 38), BackgroundColor3 = Color3.fromRGB(70, 22, 18), BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 52 }, box)
local mineA = Ink.text({ ruby = false, size = 14, align = 0, anchor = Vector2.new(0, 0.5), pos = UDim2.new(0, px(14), 0.5, 0), z = 55 }, foot):set("自分の記録")
local mineB = Ink.text({ ruby = false, size = 17, align = 1, anchor = Vector2.new(1, 0.5), pos = UDim2.new(1, -px(16), 0.5, 0), color = Ink.GOLD, z = 55 }, foot)
local rows: { any } = {}
for i = 1, Ban.top do
	local o = make("Frame", { Position = at(0, (i - 1) * 34), Size = at(W - L - 8, 32), BackgroundColor3 = Color3.fromRGB(30, 26, 25), BackgroundTransparency = 0.3, BorderSizePixel = 0, Visible = false, ZIndex = 52 }, list)
	local a = Ink.text({ ruby = false, size = i <= 3 and 20 or 15, anchor = Vector2.new(0.5, 0.5), pos = UDim2.new(0, px(24), 0.5, 0), color = i <= 3 and Ink.GOLD or Ink.PAPER, z = 55 }, o):set(tostring(i))
	local f = Ink.face(1, 26, { Position = at(48, 3), ZIndex = 53 }, o)
	local n = Ink.plain("", 15, { Position = at(84, 0), Size = at(250, 32), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 53 }, o)
	local v = Ink.text({ ruby = false, size = 16, align = 1, anchor = Vector2.new(1, 0.5), pos = UDim2.new(1, -px(12), 0.5, 0), z = 55 }, o)
	rows[i] = { o = o, a = a, f = f, n = n, v = v }
end
local function id(): string return chapter == 0 and "kills" or chapter == -1 and "dan" or chapter == -2 and "tou" or Ban.id(chapter, level) end
local function value(v: number): string return chapter == -2 and Tou.say(v) or chapter == 0 and v .. "体" or chapter == -1 and Dan.name(Dan.of(v)) .. "　" .. v .. "点" or Ban.time(v) end
local function fill(l: { any }?, mine: number?)
	for i, r in rows do
		local q = l and l[i]
		r.o.Visible = q ~= nil
		if not q then continue end
		r.f.Image = "rbxthumb://type=AvatarHeadShot&id=" .. math.max(1, q[1]) .. "&w=150&h=150"
		r.n.Text, r.n.TextColor3 = q[2], q[1] == me.UserId and Ink.GOLD or Ink.PAPER
		r.v:set(value(q[3]))
		r.o.BackgroundColor3 = q[1] == me.UserId and Color3.fromRGB(70, 22, 18) or Color3.fromRGB(30, 26, 25)
	end
	list.CanvasSize = UDim2.fromOffset(0, px((l and #l or 0) * 34))
	none:set(l == nil and "いまは読めない。少し待ってから、もう一度" or #l == 0 and "まだ、だれもいない" or "")
	mineB:set(mine and mine > 0 and value(mine) or "まだ無い")
end
function pick()
	for _, t in tabs do t.b.set(true, t.n == chapter and Ink.RED or Ink.INK) end
	for i, b in lvs do b.o.Visible = chapter > 0; b.set(true, i == level and Ink.RED or Ink.INK) end
	head:set(chapter == -2 and "自分の手で登った高さ　上から五十人" or chapter == -1 and "今月の段位　月の初めに、始めへ戻る" or chapter == 0 and "祓った妖怪の数　上から五十人" or "一人で主を祓う速さ　上から五十人")
	list.Position, list.Size = at(L, chapter < 1 and 38 or 74), at(W - L, H - (chapter < 1 and 38 or 74) - 44)
	for _, r in rows do r.o.Visible = false end
	waiting = true; none:set("……"); mineB:set(""); list.CanvasPosition = Vector2.zero
	Act:FireServer("ban", id())
	local was = id()
	task.delay(6, function() if shade.Visible and id() == was and waiting then fill(nil, nil) end end)
end
function B.open(n: number?, lv: number?)
	if n then chapter = n else chapter = 1; for i in order do if C.beaten(me:GetAttribute("Cleared"), Stage.key(i), 1) then chapter = i end end end
	level = lv or 1
	shade.Visible = true; Hud.deal = true; Fx.sound("paper", nil, 0.6); pick()
end
function B.close() if shade.Visible then shade.Visible = false; Hud.deal = false; Fx.sound("paper", nil, 0.4, 0.9) end end
FxR.OnClientEvent:Connect(function(k, what, l, mine) if k == "ban" and shade.Visible and what == id() then waiting = false; fill(l, mine) end end)
return B
