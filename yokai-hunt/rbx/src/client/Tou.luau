--!strict
-- 百灯の塔の画面：登り始める階と、放置の設定。里の入口と、塔の中で同じ物を使う
local RS, Players = game:GetService("ReplicatedStorage"), game:GetService("Players")
local T = require(RS:WaitForChild("Shared"):WaitForChild("Tou")) :: any
local Hud, Fx, Ink = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Ink")) :: any
local make, px, pic, at = Hud.make, Hud.px, Hud.pic, Ink.at
local Act, me = RS:WaitForChild("Net"):WaitForChild("Act"), Players.LocalPlayer
local U: any = { changed = nil }
local W, H = 690, 344
local shade = make("TextButton", { Name = "Tou", Size = UDim2.new(1, 400, 1, 200), Position = UDim2.fromOffset(-200, -100), BackgroundColor3 = Color3.fromRGB(9, 8, 8), BackgroundTransparency = 0.05, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 40 })
local box = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(W, H), BackgroundTransparency = 1, ZIndex = 1 }, shade)
Ink.text({ ruby = false, size = 30, font = "b", align = 0, pos = at(150, -6), z = 5 }, box):set("百灯の塔")
local best = Ink.text({ ruby = false, size = 15, align = 1, anchor = Vector2.new(1, 0), pos = at(W - 6, 6), color = Ink.GOLD, z = 5 }, box)
pic("thin", { Position = at(140, 34), Size = at(544, 4), ImageColor3 = Ink.GOLD, ImageTransparency = 0.45, ZIndex = 4 }, box)
local set = T.read(nil)
local draw: () -> ()
local function top(): number return me:GetAttribute("Admin") and T.top or me:GetAttribute("TouTop") or 0 end
local function put(k: string, v: number)
	set[k] = v
	Act:FireServer("tou", "set", T.write(set))
	Fx.sound("paper", nil, 0.4)
	draw()
	if U.changed then U.changed(set) end
end
local function word(s: string, x: number, y: number) Ink.text({ ruby = false, size = 15, align = 0, pos = at(x, y), color = Ink.GOLD, z = 5 }, box):set(s) end
-- 左：登り始める階・越えたら・全滅したら
word("登り始める階", 20, 56)
local from = Ink.text({ ruby = false, size = 22, anchor = Vector2.new(0.5, 0.5), pos = at(165, 98), z = 5 }, box)
local function slide(d: number)
	local l = T.starts(top())
	local i = (table.find(l, T.fit(top(), set.from)) or 1) + d
	if l[i] then put("from", l[i]) end
end
local minus = Ink.button("－", 20, 76, 54, 44, box, function() slide(-1) end, nil, 20)
local plus = Ink.button("＋", 256, 76, 54, 44, box, function() slide(1) end, nil, 20)
word("越えたら", 20, 134)
local won = Ink.button("", 20, 154, 290, 44, box, function() put("won", set.won % #T.won + 1) end, nil, 17)
word("全滅したら", 20, 212)
local lost = Ink.button("", 20, 232, 290, 44, box, function() put("lost", set.lost % #T.lost + 1) end, nil, 17)
-- 右：入と切
local sw: { any } = {}
for i, q in { { "auto", "はじめから自動で戦う" }, { "ougi", "奥義を使う" }, { "drink", "薬を使う" }, { "boss", "主の階の前で止まる" } } do
	local y = 62 + (i - 1) * 54
	Ink.text({ ruby = false, size = 16, align = 0, pos = at(370, y + 12), z = 5 }, box):set(q[2])
	sw[i] = { k = q[1], b = Ink.button("", 592, y, 92, 44, box, function() put(q[1], 1 - set[q[1]]) end, nil, 17) }
end
local note = Ink.text({ ruby = false, size = 13, align = 0, pos = at(20, 284), color = Ink.DIM, z = 5 }, box)
local go = Ink.button("登る", 440, 296, 118, 44, box, function() U.close(); if U.climb then U.climb() end end, Ink.RED, 18)
Ink.button("閉じる", 566, 296, 118, 44, box, function() U.close() end)
function draw()
	local l, f = T.starts(top()), T.fit(top(), set.from)
	local i = table.find(l, f) or 1
	from:set(f .. "階"); minus.set(i > 1); plus.set(i < #l)
	won.t:set(T.won[set.won]); lost.t:set(T.lost[set.lost])
	for _, q in sw do q.b.t:set(set[q.k] == 1 and "入" or "切"); q.b.t:color(set[q.k] == 1 and Ink.GOLD or Ink.DIM) end
	best:set("いちばん上　" .. (me:GetAttribute("TouTop") or 0) .. "階　　自分の手で　" .. (me:GetAttribute("TouTe") or 0) .. "階")
	go.o.Visible = U.climb ~= nil
end
for _, d in shade:GetDescendants() do if d:IsA("GuiObject") and d.ZIndex < 40 then d.ZIndex += 40 end end
function U.set(): any return set end
function U.open(climb: (() -> ())?)
	U.climb = climb
	set = T.read(me:GetAttribute("TouSet"))
	note:set("自動で越えた階も、褒美は同じ。番付と刀の素材は、自分の手で越えた時だけ")
	shade.Visible = true; Hud.deal = true; Fx.sound("paper", nil, 0.6); draw()
end
function U.close() if shade.Visible then shade.Visible = false; Hud.deal = false; Fx.sound("paper", nil, 0.4, 0.9) end end
function U.isOpen(): boolean return shade.Visible end
local function sync() if not shade.Visible then set = T.read(me:GetAttribute("TouSet")); if U.changed then U.changed(set) end end end
me:GetAttributeChangedSignal("TouSet"):Connect(sync); sync()
return U
