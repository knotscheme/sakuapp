--!strict
-- 妖怪図鑑。出会った妖怪だけが読め、登場の映像を見直せる
local RS, Players, Http = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("HttpService")
local Yokai = require(RS:WaitForChild("Shared").Yokai)
local Hud, Movie, Type, Fx = require(script.Parent:WaitForChild("Hud")), require(script.Parent:WaitForChild("Movie")), require(script.Parent:WaitForChild("Type")), require(script.Parent:WaitForChild("Fx"))
local make, px, pic = Hud.make, Hud.px, Hud.pic
local me = Players.LocalPlayer
local Book = { stage = nil :: (() -> CFrame)? }
local PAPER, INK, DARK, GOLD, RED = Color3.fromRGB(232, 226, 212), Color3.fromRGB(12, 11, 13), Color3.fromRGB(34, 26, 20), Color3.fromRGB(214, 172, 96), Color3.fromRGB(150, 38, 28)
local function text(o: any, parent: Instance): any o.size = px(o.size); if o.wide then o.wide = px(o.wide) end; o.color = o.color or PAPER; return Type.new(parent, o) end
local shade = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.25, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 40 })
local W, H = 640, 330
local box = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(px(W), px(H)), BackgroundTransparency = 1, ZIndex = 41 }, shade)
text({ size = 22, pos = UDim2.fromOffset(px(6), 0), align = 0, z = 42 }, box):set("妖怪図鑑")
local page = make("Frame", { Position = UDim2.fromOffset(px(176), 0), Size = UDim2.fromOffset(px(W - 176), px(H)), BackgroundColor3 = Color3.fromRGB(232, 222, 196), BorderSizePixel = 0, ZIndex = 41 }, box)
make("UIStroke", { Color = Color3.fromRGB(120, 98, 68), Transparency = 0.3, Thickness = 2 }, page)
local names, big = {}, {}
for i = 1, 2 do big[i] = text({ size = 92, font = "k", ink = false, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromOffset(px(66), px(74 + (i - 1) * 98)), color = DARK, z = 42 }, page) end
local yomi = text({ size = 15, align = 0, ink = true, pos = UDim2.fromOffset(px(132), px(18)), color = RED, z = 42 }, page)
local line = text({ size = 19, align = 0, ink = true, pos = UDim2.fromOffset(px(132), px(40)), color = DARK, z = 42 }, page)
local body = text({ size = 15, align = 0, lead = 1.6, ink = true, wide = 316, pos = UDim2.fromOffset(px(132), px(78)), color = DARK, z = 42 }, page)
local hint = text({ size = 15, align = 0, lead = 1.5, ink = true, wide = 316, pos = UDim2.fromOffset(px(132), px(184)), color = RED, z = 42 }, page)
local count = text({ size = 14, align = 0, ink = true, pos = UDim2.fromOffset(px(22), px(H - 40)), color = DARK, z = 42 }, page)
local function button(s: string, x: number, y: number, w: number, parent: Instance, color: Color3, go: () -> ()): any
	local o = make("TextButton", { Position = UDim2.fromOffset(px(x), px(y)), Size = UDim2.fromOffset(px(w), px(42)), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 42 }, parent)
	local ink = pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = color, ImageTransparency = 0.05, ZIndex = 42 }, o)
	local t = text({ size = 16, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), z = 43 }, o):set(s)
	o.Activated:Connect(go)
	return { o = o, ink = ink, t = t }
end
local pick = 1
local function seen(k: string): boolean return table.find(string.split(me:GetAttribute("Seen") or "", ","), k) ~= nil end
local play: any
local function draw()
	for i, k in Yokai.order do
		local on = seen(k)
		names[i].t:set((Hud.touch and "" or i .. "　") .. (on and Yokai.list[k].name or "？？？"))
		names[i].t:color(i == pick and GOLD or PAPER)
		names[i].ink.ImageColor3 = i == pick and Color3.fromRGB(70, 22, 18) or INK
	end
	local k = Yokai.order[pick]
	local q, on = Yokai.list[k], seen(k)
	local j = 0
	for _, c in utf8.codes(q.name) do j += 1; if big[j] then big[j]:set(on and utf8.char(c) or "？") end end
	yomi:set(on and q.yomi or ""); line:set(on and q.line or "まだ出会っていない"); body:set(on and q.text or "霧の中で出会うと、ここに記される。"); hint:set(on and q.hint or "")
	local ok, kills = pcall(function() return Http:JSONDecode(me:GetAttribute("Kills") or "{}") end)
	count:set(on and "祓った数　" .. tostring(ok and kills[k] or 0) or "")
	play.o.Visible = on
end
function Book.open(on: boolean)
	shade.Visible = on
	Hud.book = on
	if on then Fx.sound("paper", nil, 0.6); draw() end
end
function Book.pick(i: number) if Yokai.order[i] then pick = i; Fx.sound("paper", nil, 0.4); draw() end end
for i in Yokai.order do names[i] = button("", 0, 34 + (i - 1) * 48, 160, box, INK, function() Book.pick(i) end) end
play = button("登場を見る", 176 + 170, H - 52, 150, box, RED, function()
	local k = Yokai.order[pick]
	if not seen(k) or not Book.stage then return end
	Book.open(false)
	Movie.play(k, Book.stage(), function() Book.open(true) end)
end)
button("閉じる", 176 + 328, H - 52, 120, box, INK, function() Book.open(false) end)
-- 右上の札
local tab = make("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -px(10), 0, px(10)), Size = UDim2.fromOffset(px(112), px(34)), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false })
pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = INK, ImageTransparency = 0.25, ZIndex = 1 }, tab)
text({ size = 13, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5) }, tab):set(Hud.touch and "妖怪図鑑" or "B　妖怪図鑑")
tab.Activated:Connect(function() Book.open(true) end)
function Book.tab(on: boolean, y: number) tab.Visible = on; tab.Position = UDim2.new(1, -px(10), 0, px(y)) end
function Book.key() if shade.Visible then Book.open(false) elseif tab.Visible and not Hud.choosing() then Book.open(true) end end
Hud.bookPick = Book.pick
me:GetAttributeChangedSignal("Seen"):Connect(function() if shade.Visible then draw() end end)
return Book
