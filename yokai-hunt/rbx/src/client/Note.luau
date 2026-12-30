--!strict
-- 綴の帳面：章の最後の推理「名寄せ」。左に手がかりか答えの候補、右に三つの空欄。
-- 間違えても罰はない。いくつ合っているかだけを返し、どれが違うかは教えない
local RS, Tween = game:GetService("ReplicatedStorage"), game:GetService("TweenService")
local Shared = RS:WaitForChild("Shared")
local Assets = require(Shared.Assets)
local Room: any = require(Shared.Story)[require(Shared.Stage).n] or { clues = {}, note = {} } -- 催しの討伐には、名寄せが無い
local pages: { any }? = Room.notes -- 八章：三人分。一人ずつ、頁をめくる
local page = 1
if pages then Room = { clues = Room.clues, note = pages[1].note } end
local Hud, Type, Fx = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Type")) :: any, require(script.Parent:WaitForChild("Fx")) :: any
local make, px, pic = Hud.make, Hud.px, Hud.pic
local State, Act = RS:WaitForChild("State"), RS:WaitForChild("Net"):WaitForChild("Act")
local Note = { pick = nil :: ((number) -> ())? }
local INK, SOFT, RED, FAINT = Color3.fromRGB(24, 18, 14), Color3.fromRGB(84, 64, 48), Color3.fromRGB(150, 30, 20), Color3.fromRGB(150, 128, 104)
local W, H = 744, 418 -- 絵の大きさ。左の頁は x 110〜350、右の頁は 392〜630
local function at(x: number, y: number): UDim2 return UDim2.fromOffset(px(x), px(y)) end
local function text(o: any, parent: Instance): any o.size = px(o.size); if o.wide then o.wide = px(o.wide) end; if o.fit then o.fit = px(o.fit) end; o.color = o.color or INK; o.z = o.z or 5; o.ink = true; return Type.new(parent, o) end
local gui = make("ScreenGui", { Name = "Note", ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false, DisplayOrder = 4, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Hud.gui.Parent)
local root = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 8, 7), BorderSizePixel = 0, Text = "", AutoButtonColor = false, ClipsDescendants = true }, gui)
local box = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(W, H), BackgroundTransparency = 1, Image = "rbxassetid://" .. ((Assets.img :: any).bg_note or 0), ZIndex = 2 }, root)
for i = 0, 1 do -- 絵の左右の端を、闇へ溶かす
	local f = make("Frame", { Position = i == 0 and UDim2.new() or UDim2.new(1, 0, 0, 0), AnchorPoint = Vector2.new(i, 0), Size = UDim2.new(0, px(90), 1, 0), BackgroundColor3 = Color3.fromRGB(10, 8, 7), BorderSizePixel = 0, ZIndex = 3 }, box)
	make("UIGradient", { Transparency = NumberSequence.new(i, 1 - i) }, f)
end
local answer: { number } = { 0, 0, 0 }
local open: number? = nil -- いま選んでいる欄
local sent, picked = 0, 0
local draw: () -> ()
local function button(x: number, y: number, w: number, h: number, parent: Instance, go: () -> ()): TextButton
	local b = make("TextButton", { Position = at(x, y), Size = at(w, h), BackgroundColor3 = Color3.fromRGB(120, 88, 54), BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 4 }, parent)
	b.MouseEnter:Connect(function() b.BackgroundTransparency = 0.86 end)
	b.MouseLeave:Connect(function() b.BackgroundTransparency = 1 end)
	b.Activated:Connect(go)
	return b
end
-- 右の頁
text({ size = 27, font = "b", align = 0, pos = at(396, 40) }, box):set("名寄せ")
local whose = text({ size = 12, align = 0, pos = at(484, 53), color = SOFT }, box):set(pages and pages[1].room .. "の、客" or "その人を、呼び戻す")
local rows: { any } = {}
local function choose(i: number) open = open ~= i and i or nil; Fx.sound("paper", nil, 0.5, 1.1); draw() end
for i, q in Room.note do
	local y = 82 + (i - 1) * 74
	button(390, y, 242, 66, box, function() choose(i) end)
	local mark = make("Frame", { Position = at(390, y + 6), Size = at(3, 54), BackgroundColor3 = RED, BorderSizePixel = 0, ZIndex = 5, Visible = false }, box)
	local ask = text({ size = 13, align = 0, pos = at(400, y + 2), color = SOFT }, box):set(q.ask)
	local a = text({ fit = 224, size = 19, align = 0, pos = at(400, y + 31) }, box)
	make("Frame", { Position = at(400, y + 58), Size = at(224, 1), BackgroundColor3 = SOFT, BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 4 }, box)
	rows[i] = { mark = mark, a = a, ask = ask }
end
local told = text({ size = 13, align = 0, lead = 1.35, wide = 150, pos = at(396, 312), color = RED }, box)
local call = button(540, 312, 96, 40, box, function() (Note :: any).send() end)
local callI = pic("band", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.2, 1.05), ImageColor3 = RED, ZIndex = 4 }, call)
local callT = text({ ruby = false, size = 18, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = Color3.fromRGB(240, 230, 210), z = 6 }, call):set("名を呼ぶ")
-- 左の頁
local head = text({ size = 16, align = 0, fit = 234, pos = at(116, 69) }, box) -- 左上の角は、Roblox のボタンの分だけ空ける
local left: { any } = {}
for i = 1, 6 do
	local y = 92 + (i - 1) * 47
	local b = button(108, y, 246, 45, box, function() if open then (Note.pick :: any)(i) end end)
	left[i] = { b = b, a = text({ size = 11, align = 0, fit = 234, pos = at(8, 3), color = RED }, b), t = text({ size = 14, align = 0, fit = 234, pos = at(8, 24) }, b), big = text({ fit = 228, size = 17, align = 0, anchor = Vector2.new(0, 0.5), pos = UDim2.new(0, px(12), 0.5, 0) }, b) }
end
local back = button(108, 346, 130, 26, box, function() if open then choose(open) end end)
text({ size = 12, align = 0, pos = at(6, 6), color = SOFT }, back):set("手がかりを読み返す")
-- 閉じる
local shut = make("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -px(12), 0, px(10)), Size = at(104, 34), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 6 }, root)
pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = Color3.fromRGB(12, 11, 13), ImageTransparency = 0.1, ZIndex = 6 }, shut)
text({ ruby = false, size = 13, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = Color3.fromRGB(232, 226, 212), z = 7 }, shut):set(Hud.touch and "閉じる" or "Q　閉じる")

function draw()
	local got = string.split(State:GetAttribute("Clues") or "", ",")
	local full = true
	for i, r in rows do
		local v = answer[i]
		r.mark.Visible = open == i
		r.a:set(v > 0 and Room.note[i].list[v] or "　　　　　　"); r.a:color(v > 0 and INK or FAINT)
		if v == 0 then r.a:set("押して、選ぶ"); full = false end
	end
	callI.ImageTransparency = full and 0.05 or 0.75
	callT:color(full and Color3.fromRGB(240, 230, 210) or FAINT)
	back.Visible = open ~= nil
	head:set(open and Room.note[open].ask or "見つけた手がかり")
	for i, l in left do
		local q, c = open and Room.note[open].list[i], Room.clues[i]
		l.b.Visible = q ~= nil or open == nil and c ~= nil
		if open then
			l.a:set(""); l.t:set(""); l.big:set((Hud.touch and "" or i .. "　") .. (q or "")); l.big:color(answer[open] == i and RED or INK)
		elseif c then
			local has = table.find(got, c[1]) ~= nil
			l.big:set("")
			l.a:set(has and c[2] or "…………"); l.a:color(has and RED or FAINT)
			l.t:set(has and c[3] or "まだ、見つけていない"); l.t:color(has and INK or FAINT)
		end
	end
end
Note.pick = function(i: number)
	if not open then if i >= 1 and i <= 3 then choose(i) elseif i == 4 then (Note :: any).send() end return end
	if not Room.note[open].list[i] then return end
	answer[open] = i
	told:set("")
	if Room.blank and answer[open] == i and picked == i then answer[open] = 0 end -- もう一度押すと、欄を白く戻す
	picked = answer[open]
	Fx.sound("rustle", nil, 0.6, 1.2)
	open = nil
	for k = 1, 3 do if answer[k] == 0 then open = k break end end
	draw()
end
function Note.send()
	if answer[1] == 0 or answer[2] == 0 or answer[3] == 0 or os.clock() - sent < 1 then return end
	sent = os.clock()
	Fx.sound("stamp", nil, 0.8, 0.9)
	Act:FireServer("name", answer)
end
function Note.count(n: number)
	told:set(Room.blank and "墨が、紙に染みて、消えた。\n……ここに、書ける名は、ない" or n == 0 and "霧は、動かない。\n一つも、合っていない" or n == 1 and "霧が、わずかに揺れた。\n一つは、合っている" or "霧が、退きかけた。\n二つは、合っている")
	Fx.sound("bell", nil, 0.3, 0.6 + n * 0.12)
end
-- 頁をめくる。答えは、まっさらに戻る
function Note.turn(i: number)
	if not pages or not pages[i] then return end
	page, Room.note = i, pages[i].note
	answer, open = { 0, 0, 0 }, nil
	whose:set(pages[i].room .. "の、客")
	for k, r in rows do r.ask:set(Room.note[k].ask) end
	told:set("")
	if Hud.note then Fx.sound("paper", nil, 0.8, 0.8); draw() end
end
function Note.open()
	if Hud.note then return end
	local na = State:GetAttribute("Na")
	if pages and na and na ~= page then Note.turn(na) end
	open = nil
	for k = 1, 3 do if answer[k] == 0 then open = k break end end
	if open == 1 then open = nil end -- はじめは手がかりから
	told:set("")
	draw()
	gui.Enabled, Hud.note = true, true
	box.Size = at(W * 0.96, H * 0.96)
	Tween:Create(box, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = at(W, H) }):Play()
	Fx.sound("paper", nil, 0.8, 0.9)
end
function Note.close() gui.Enabled, Hud.note = false, false end
local function shutNote() -- 六章：名は、どこにも残っていない。三つとも白いまま閉じると、それが答えになる
	local blank = require(Shared.Stage).n == 6 and Hud.note and State:GetAttribute("Step") == "name" and answer[1] + answer[2] + answer[3] == 0
	Note.close()
	if blank and table.find(string.split(State:GetAttribute("Clues") or "", ","), "dochou") and os.clock() - sent > 1 then sent = os.clock(); Act:FireServer("name", { 0, 0, 0 }) end
end
Note.shut = shutNote
shut.Activated:Connect(shutNote)
function Note.reset() answer = { 0, 0, 0 }; Note.turn(1); Note.close() end
State:GetAttributeChangedSignal("Clues"):Connect(function() if Hud.note then draw() end end)
return Note
