--!strict
-- 八章：九つの独り言を、三つの客間へ分ける帳面。行を押すたびに、松・竹・梅と替わる。数字の鍵なら、上から順に決めていく
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Assets, Yu = require(Shared.Assets), require(Shared.Yu) :: any
local Hud, Type, Fx = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Type")) :: any, require(script.Parent:WaitForChild("Fx")) :: any
local make, px, pic = Hud.make, Hud.px, Hud.pic
local INK, SOFT, RED, FAINT, PAPER = Color3.fromRGB(24, 18, 14), Color3.fromRGB(84, 64, 48), Color3.fromRGB(150, 30, 20), Color3.fromRGB(150, 128, 104), Color3.fromRGB(240, 230, 210)
local MARK = { "松", "竹", "梅" }
local TINT = { Color3.fromRGB(46, 74, 52), Color3.fromRGB(92, 84, 34), Color3.fromRGB(140, 44, 52) }
local W, H = 744, 418
local function at(x: number, y: number): UDim2 return UDim2.fromOffset(px(x), px(y)) end
local function text(o: any, parent: Instance): any o.size = px(o.size); if o.wide then o.wide = px(o.wide) end; o.color = o.color or INK; o.z = o.z or 5; if o.ink == nil then o.ink = true end; return Type.new(parent, o) end
local Fuda = { on = false, send = nil :: ((string) -> ())? }
local gui = make("ScreenGui", { Name = "Fuda", ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false, DisplayOrder = 4, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Hud.gui.Parent)
local root = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 8, 7), BorderSizePixel = 0, Text = "", AutoButtonColor = false, ClipsDescendants = true }, gui)
local box = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(W, H), BackgroundTransparency = 1, Image = "rbxassetid://" .. ((Assets.img :: any).bg_note or 0), ZIndex = 2 }, root)
text({ size = 16, align = 0, pos = at(118, 50) }, box):set("聞こえてくる、独り言")
text({ size = 11, align = 0, pos = at(118, 366), color = SOFT }, box):set("札を押すと、松・竹・梅と替わる")
local pick, rows, cur, sent = table.create(#Yu.words, 0) :: { number }, {} :: { any }, 1, 0
local told, call, callI, callT
local function draw()
	local full = true
	for i, r in rows do
		local v = pick[i]
		full = full and v > 0
		r.edge.Visible = i == cur
		r.seal.BackgroundColor3, r.seal.BackgroundTransparency = v > 0 and TINT[v] or FAINT, v > 0 and 0 or 0.75
		r.t:set(v > 0 and MARK[v] or "？"); r.t:color(v > 0 and PAPER or SOFT)
	end
	callI.ImageTransparency = full and 0.05 or 0.75
	callT:color(full and PAPER or FAINT)
end
local function put(i: number, v: number)
	pick[i] = v
	told:set("")
	Fx.sound("rustle", nil, 0.5, 1.2)
	draw()
end
for i, w in Yu.words do
	local left = i <= 5
	local x, y = left and 108 or 390, 86 + ((left and i or i - 5) - 1) * 54
	local b = make("TextButton", { Position = at(x, y), Size = at(246, 52), BackgroundColor3 = Color3.fromRGB(120, 88, 54), BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 4 }, box)
	b.MouseEnter:Connect(function() b.BackgroundTransparency = 0.86 end)
	b.MouseLeave:Connect(function() b.BackgroundTransparency = 1 end)
	b.Activated:Connect(function() cur = i; put(i, pick[i] % 3 + 1) end)
	local edge = make("Frame", { Size = at(3, 46), Position = at(0, 3), BackgroundColor3 = RED, BorderSizePixel = 0, ZIndex = 5, Visible = false }, b)
	text({ size = 12.5, align = 0, wide = 188, lead = 1.3, pos = at(10, (utf8.len(w.t) or 0) > 14 and 9 or 18) }, b):set(w.t)
	local seal = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -px(6), 0.5, 0), Size = at(32, 32), BorderSizePixel = 0, ZIndex = 5 }, b)
	rows[i] = { edge = edge, seal = seal, t = text({ ruby = false, size = 18, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), z = 6 }, seal) }
end
told = text({ size = 12, align = 0, lead = 1.4, wide = 150, pos = at(398, 314), color = RED }, box)
local function send()
	if os.clock() - sent < 1.2 then return end
	local s = ""
	for _, v in pick do if v == 0 then return end; s ..= v end
	sent = os.clock()
	Fx.sound("stamp", nil, 0.8, 0.9)
	if Fuda.send then Fuda.send(s) end
end
call = make("TextButton", { Position = at(540, 312), Size = at(96, 40), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 4 }, box)
callI = pic("band", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.2, 1.05), ImageColor3 = RED, ZIndex = 4 }, call)
callT = text({ ruby = false, size = 18, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), z = 6 }, call):set("分ける")
call.Activated:Connect(send)
local shut = make("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -px(12), 0, px(10)), Size = at(104, 34), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 6 }, root)
pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = Color3.fromRGB(12, 11, 13), ImageTransparency = 0.1, ZIndex = 6 }, shut)
text({ ruby = false, ink = false, size = 13, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = Color3.fromRGB(232, 226, 212), z = 7 }, shut):set(Hud.touch and "閉じる" or "Q　閉じる")
local old: any = nil
function Fuda.close()
	if not Fuda.on then return end
	Fuda.on, gui.Enabled, Hud.note = false, false, false
	if old then Hud.notePick = old end
end
shut.Activated:Connect(Fuda.close)
function Fuda.open()
	if Fuda.on or Hud.note then return end
	old = Hud.notePick
	Hud.notePick = function(i: number)
		if i >= 1 and i <= 3 then put(cur, i); cur = math.min(#rows, cur + 1); draw() elseif i == 4 then send() end
	end
	told:set("")
	draw()
	Fuda.on, gui.Enabled, Hud.note = true, true, true
	Fx.sound("paper", nil, 0.8, 0.9)
end
function Fuda.count(n: number)
	cur = 1 -- もう一度、上から
	draw()
	if n > 0 and n < #rows then told:set("湯気が、揺れた。\n合っているのは、" .. ({ "一つ", "二つ", "三つ", "四つ", "五つ", "六つ", "七つ", "八つ" })[n]) end
	if n == 0 then told:set("一つも、合っていない") end
	Fx.sound("bell", nil, 0.3, 0.6 + n * 0.05)
end
function Fuda.step() if Fuda.on and not Hud.note then Fuda.close() end end -- Q の鍵は、名寄せの帳面と同じ所で閉じる
function Fuda.reset() pick, cur = table.create(#Yu.words, 0), 1; Fuda.close() end
return Fuda
