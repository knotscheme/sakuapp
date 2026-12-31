--!strict
-- 陽子編一章：古い集合写真。人の横には、必ず影が落ちている。影だけが残っている所を、指で押さえる
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Kosha = require(Shared:WaitForChild("Kosha")) :: any
local Hud, Type, Fx = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Type")) :: any, require(script.Parent:WaitForChild("Fx")) :: any
local make, px, pic = Hud.make, Hud.px, Hud.pic
local rgb = Color3.fromRGB
local MAT, WALL, FLOOR, DARK, CLOTH, FACE = rgb(214, 202, 176), rgb(168, 150, 118), rgb(118, 100, 74), rgb(44, 34, 26), rgb(62, 50, 40), rgb(206, 190, 158)
local W, H = 640, 400
local K = 0.86 -- 横長の画面でも、上下がはみ出さない大きさ
local function at(x: number, y: number): UDim2 return UDim2.fromOffset(px(x * K), px(y * K)) end
local U = { on = false, send = nil :: ((string) -> ())? }
local gui = make("ScreenGui", { Name = "Utsushi", ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false, DisplayOrder = 4, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Hud.gui.Parent)
local root = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(12, 7, 6), BackgroundTransparency = 0.12, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ClipsDescendants = true }, gui)
local card = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(W, H), Rotation = -1, BackgroundColor3 = MAT, BorderSizePixel = 0, ZIndex = 2 }, root)
local film = make("Frame", { Position = at(20, 18), Size = at(W - 40, H - 58), BackgroundColor3 = WALL, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 3 }, card)
make("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(255, 250, 238), rgb(196, 186, 170)) }, film)
make("Frame", { Position = UDim2.fromScale(0, 0.86), Size = UDim2.fromScale(1, 0.14), BackgroundColor3 = FLOOR, BorderSizePixel = 0, ZIndex = 3 }, film)
local function round(o: any, r: number): any make("UICorner", { CornerRadius = UDim.new(r, 0) }, o); return o end
local function blob(p: any, x: number, y: number, w: number, h: number, c: Color3, a: number, r: number, z: number): any
	return round(make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = at(x, y), Size = at(w, h), BackgroundColor3 = c, BackgroundTransparency = a, BorderSizePixel = 0, ZIndex = z }, p), r)
end
local function shadow(p: any, x: number, y: number, s: number, z: number) -- 右へ落ちる影。頭と肩の形
	blob(p, x + 0.40 * s, y + 0.06 * s, 0.50 * s, 0.56 * s, DARK, 0.42, 0.5, z)
	blob(p, x + 0.40 * s, y + 0.56 * s, 0.94 * s, 1.3 * s, DARK, 0.42, 0.36, z)
end
local function person(p: any, x: number, y: number, s: number, girl: boolean, z: number, ink: boolean?): { any }
	local l = {}
	local function b(...: any) local o = blob(p, ...); table.insert(l, o); return o end
	if girl then b(x, y + 0.02 * s, 0.60 * s, 0.80 * s, DARK, 0, 0.4, z) end -- 髪
	b(x, y + 0.60 * s, 0.92 * s, 1.6 * s, CLOTH, 0, 0.30, z)
	b(x, y + 0.52 * s, 0.18 * s, 0.20 * s, FACE:Lerp(CLOTH, 0.3), 0, 0.2, z) -- 首
	if girl then
		b(x, y + 0.68 * s, 0.50 * s, 0.30 * s, FACE:Lerp(CLOTH, 0.35), 0, 0.5, z); b(x, y + 0.64 * s, 0.32 * s, 0.24 * s, CLOTH, 0, 0.5, z)
	else for i = 0, 2 do b(x, y + (0.80 + i * 0.22) * s, 0.06 * s, 0.06 * s, FACE, 0.15, 0.5, z) end end
	b(x, y, 0.52 * s, 0.50 * s, DARK, 0, 0.5, z)
	if ink then b(x - 0.02 * s, y + 0.08 * s, 0.48 * s, 0.54 * s, rgb(8, 7, 8), 0, 0.42, z); b(x + 0.12 * s, y + 0.50 * s, 0.09 * s, 0.34 * s, rgb(8, 7, 8), 0, 0.5, z); b(x - 0.13 * s, y + 0.50 * s, 0.07 * s, 0.20 * s, rgb(8, 7, 8), 0, 0.5, z)
	else b(x, y + 0.14 * s, 0.42 * s, 0.46 * s, FACE, 0, 0.5, z) end -- 顔は、白くとんでいる
	return l
end
local mine: { any } = {}
local gx, gy, gs, sent = 0, 0, 0, 0
local told
local hits = {} :: { { r: number, i: number, b: any, ring: any } }
local curR, curI = 1, 1
local function pick(r: number, i: number)
	curR, curI = r, i
	for _, h in hits do h.ring.Visible = h.r == r and h.i == i end
	if os.clock() - sent < 1.2 then return end
	sent = os.clock()
	Fx.sound("rustle", nil, 0.5, 1.1)
	if U.send then U.send(r .. "-" .. i) end
end
for r, q in Kosha.rows do
	local s = 56 + r * 5
	local y = -24 + r * 62
	local gap = (W - 40 - 96) / 6
	for i = 1, q.n do
		local x = (W - 40) / 2 + (i - (q.n + 1) / 2) * gap - 8
		local empty = Kosha.empty(r, i)
		local z = 3 + r
		shadow(film, x, y, s, z)
		if empty then gx, gy, gs = x, y, s else person(film, x, y, s, (r * 3 + i * 5) % 7 < 3, z) end
		local b = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0), Position = at(x + 6, y), Size = at(gap - 6, 62), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 9 }, film)
		local ring = pic("enso", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = at(74, 74), ImageColor3 = rgb(170, 34, 22), Visible = false, ZIndex = 9 }, b)
		table.insert(hits, { r = r, i = i, b = b, ring = ring })
		b.Activated:Connect(function() pick(r, i) end)
	end
end
Type.new(card, { ruby = false, size = px(13), align = 0, pos = at(24, H - 32), color = DARK, z = 4 }):set("昭和四十年　二年三組")
told = Type.new(card, { size = px(13), anchor = Vector2.new(1, 0), align = 1, pos = at(W - 24, H - 32), color = rgb(120, 26, 18), z = 4 })
local shut = make("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -px(12), 0, px(10)), Size = at(104, 34), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 6 }, root)
pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = rgb(12, 11, 13), ImageTransparency = 0.1, ZIndex = 6 }, shut)
Type.new(shut, { ruby = false, size = px(13), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = rgb(232, 226, 212), z = 7 }):set(Hud.touch and "閉じる" or "Q　閉じる")
local old: any = nil
function U.close()
	if not U.on then return end
	U.on, gui.Enabled, Hud.note = false, false, false
	if old then Hud.notePick = old end
end
shut.Activated:Connect(U.close)
function U.open()
	if U.on or Hud.note then return end
	old = Hud.notePick
	Hud.notePick = function(i: number) -- 数字の鍵：1 前の人　2 次の人　3 列を替える　4 ここだ
		local n = Kosha.rows[curR].n
		if i == 1 then curI = (curI - 2) % n + 1 elseif i == 2 then curI = curI % n + 1 elseif i == 3 then curR = curR % #Kosha.rows + 1; curI = math.min(curI, Kosha.rows[curR].n) elseif i == 4 then pick(curR, curI) return end
		for _, h in hits do h.ring.Visible = h.r == curR and h.i == curI end
	end
	told:set("写っていない人は、どこ")
	U.on, gui.Enabled, Hud.note = true, true, true
	Fx.sound("paper", nil, 0.8, 0.9)
end
function U.miss(n: number)
	told:set(n >= 3 and "人のいない所にも、影がある" or n >= 2 and "影の数を、数えてみよう" or "この人は、ちゃんと写っている")
	Fx.sound("rustle", nil, 0.4, 0.7)
end
function U.found() -- 影だけの所に、わたしが浮かぶ。顔は、墨になる
	told:set("……わたしだ")
	for _, h in hits do h.ring.Visible = false end
	if #mine == 0 then mine = person(film, gx, gy, gs, true, 4, true) end
	for _, o in mine do o.BackgroundTransparency = 1; game:GetService("TweenService"):Create(o, TweenInfo.new(1.6), { BackgroundTransparency = 0 }):Play() end
	Fx.sound("splash", nil, 0.4, 0.6)
end
function U.step() if U.on and not Hud.note then U.close() end end
function U.reset() for _, o in mine do o:Destroy() end; mine = {}; for _, h in hits do h.ring.Visible = false end; U.close() end
return U
