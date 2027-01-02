--!strict
-- 陽子編一章：椅子だけが並ぶ、古い集合写真（人は写さない）。椅子の横には、必ず影が落ちている。影だけが残っている所を、指で押さえる
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Kosha = require(Shared:WaitForChild("Kosha")) :: any
local Hud, Type, Fx = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Type")) :: any, require(script.Parent:WaitForChild("Fx")) :: any
local make, px, pic = Hud.make, Hud.px, Hud.pic
local rgb = Color3.fromRGB
local MAT, WALL, DARK = rgb(214, 202, 176), rgb(168, 150, 118), rgb(44, 34, 26)
local W, H = 640, 405
local K = 0.86 -- 横長の画面でも、上下がはみ出さない大きさ
local function at(x: number, y: number): UDim2 return UDim2.fromOffset(px(x * K), px(y * K)) end
local U = { on = false, send = nil :: ((string) -> ())? }
local gui = make("ScreenGui", { Name = "Utsushi", ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false, DisplayOrder = 4, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Hud.gui.Parent)
local root = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(12, 7, 6), BackgroundTransparency = 0.12, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ClipsDescendants = true }, gui)
local card = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(W, H), Rotation = -1, BackgroundColor3 = MAT, BorderSizePixel = 0, ZIndex = 2 }, root)
local film = make("Frame", { Position = at(20, 18), Size = at(W - 40, H - 58), BackgroundColor3 = WALL, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 3 }, card)
-- 写真の中身は、審査済みの木目・壁・床の絵（stage21 の ko21・kabe21・yuka21）で、画面の中に組み立てる。新しい絵は使わない
local KO, KABE, YUKA = "rbxassetid://81103424719718", "rbxassetid://116617941292910", "rbxassetid://125193964232460"
local PW, PH = 1024, 592
local FX, FY = { { 207, 331, 452, 585, 705, 826 }, { 253, 383, 518, 652, 793 }, { 184, 350, 514, 675, 846 } }, { 100, 202, 304 } -- 顔の所（絵の中。1024×592）
local function put(x: number, y: number, w: number, h: number, z: number, c: Color3, a: number?, tex: string?, r: { number }?): any -- 絵の中の四角
	local q = { Position = UDim2.fromScale(x / PW, y / PH), Size = UDim2.fromScale(w / PW, h / PH), BorderSizePixel = 0, ZIndex = z } :: any
	if tex then
		q.BackgroundTransparency, q.Image, q.ImageColor3, q.ImageTransparency, q.ScaleType = 1, tex, c, a or 0, Enum.ScaleType.Stretch
		if r then q.ImageRectOffset, q.ImageRectSize = Vector2.new(r[1], r[2]), Vector2.new(r[3], r[4]) end
		return make("ImageLabel", q, film)
	end
	q.BackgroundColor3, q.BackgroundTransparency = c, a or 0
	return make("Frame", q, film)
end
local function grade(o: any, a: Color3, b: Color3, rot: number) make("UIGradient", { Color = ColorSequence.new(a, b), Rotation = rot }, o) end
grade(put(0, 0, PW, 256, 3, rgb(255, 246, 222), 0, KABE, { 0, 100, 1024, 256 }), rgb(255, 255, 255), rgb(196, 190, 178), 0)
for i, y in { 254, 356, 458 } do -- 段の前の板と、床
	put(0, y, PW, i == 3 and 134 or 102, 3, i == 3 and rgb(176, 168, 152) or rgb(196, 188, 172), 0, YUKA, { 0, i * 190, 1024, i == 3 and 240 or 102 })
	put(0, y, PW, 13, 3, rgb(20, 15, 11), 0.62)
end
-- 椅子。x, y: 背の真ん中。{ 左, 上, 幅, 高さ, 明るさ, 横木か }
local ISU = { { -42, -38, 8, 95, 1, false }, { 34, -38, 8, 95, 0.84, false }, { -34, -33, 68, 20, 1, true }, { -34, 4, 68, 11, 0.94, true }, { -45, 57, 90, 11, 1.12, true }, { -42, 68, 9, 102, 0.96, false }, { 33, 68, 9, 102, 0.8, false }, { -33, 70, 66, 8, 0.66, true }, { -33, 114, 66, 8, 0.86, true } }
local BACK = { { -30, 78, 6, 80 }, { 25, 78, 6, 80 }, { -24, 100, 49, 5 } } -- 奥の脚
local mie = {} :: { { o: any, k: string, a: number } } -- 見つけた後に浮かぶ、わたしの椅子
local function isu(r: number, i: number, gap: boolean)
	local x, y, z = FX[r][i], FY[r], 1 + r * 3
	local function add(o: any, k: string, a: number) if gap then table.insert(mie, { o = o, k = k, a = a }); o[k] = 1 end end
	for _, q in ISU do put(x + q[1] + 17, y + q[2] + 6, q[3], q[4], z, rgb(38, 28, 20), r == 1 and 0.3 or 0.55) end -- 影は、椅子の無い所にもある
	for _, q in BACK do add(put(x + q[1], y + q[2], q[3], q[4], z, rgb(58, 42, 29)), "BackgroundTransparency", 0) end
	for n, q in ISU do
		local v = math.min(255, 236 * q[5])
		local off = 520 + (r * 97 + i * 61 + n * 23) % 420
		add(put(x + q[1], y + q[2], q[3], q[4], z + 1, rgb(v, v * 0.98, v * 0.9), 0, KO, { off, 790, q[6] and 8 or 22, q[6] and 40 or 200 }), "ImageTransparency", 0)
		if q[6] then add(put(x + q[1], y + q[2] + q[4] - 2, q[3], 2, z + 1, rgb(26, 18, 12)), "BackgroundTransparency", 0.45) end
	end
	local tilt = ((r * 5 + i * 3) % 7 - 3) * 1.4 -- 背の名札
	local function fuda(dx: number, dy: number, w: number, h: number, c: Color3, zz: number, rot: number, round: number?)
		local o = put(x + dx, y + dy, w, h, zz, c)
		o.Rotation = rot
		if round then make("UICorner", { CornerRadius = UDim.new(round, 0) }, o) end
		add(o, "BackgroundTransparency", 0)
	end
	fuda(-10, -18, 19, 27, rgb(222, 208, 176), z + 2, tilt)
	if not gap then for n = 0, 2 do fuda(-5 + (n * 3 + i) % 3, -13 + n * 7, 7 + (i + n) % 3, 2, rgb(34, 26, 20), z + 2, tilt) end return end
	for _, q in { { -9, -15, 16, 18 }, { -7, -8, 14, 14 }, { -3, -17, 11, 13 } } do fuda(q[1], q[2], q[3], q[4], rgb(12, 11, 13), z + 2, 20, 0.5) end -- 名は、墨で消えている
	for _, q in { { 11, -24, 19, 12, 16 }, { 30, -24, 19, 12, -16 }, { 23, -12, 5, 24, 9 }, { 32, -12, 5, 24, -9 }, { 26, -22, 9, 9, 0 } } do fuda(q[1], q[2], q[3], q[4], q[4] == 9 and rgb(150, 24, 26) or rgb(182, 32, 34), z + 2, q[5], q[4] < 20 and 0.45 or nil) end -- 赤いリボン
end
for r, q in Kosha.rows do for i = 1, q.n do isu(r, i, Kosha.empty(r, i)) end end
grade(put(0, 0, PW, PH, 13, rgb(255, 255, 255), 0.76), rgb(214, 190, 144), rgb(156, 132, 96), 90) -- 古い写真の、色のあせ
for _, q in { { 0, 0, 170, PH, 0, 0.5, 1 }, { PW - 170, 0, 170, PH, 0, 1, 0.5 }, { 0, PH - 130, PW, 130, 90, 1, 0.5 }, { 0, 0, PW, 90, 90, 0.55, 1 } } do -- 四隅の暗がり
	make("UIGradient", { Rotation = q[5], Transparency = NumberSequence.new(q[6], q[7]) }, put(q[1], q[2], q[3], q[4], 13, rgb(24, 17, 11)))
end
local sent = 0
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
	for i = 1, q.n do
		local b = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(FX[r][i] / 1024, FY[r] / 592), Size = UDim2.fromScale(0.118, 0.172), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 15 }, film)
		local ring = pic("enso", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(78, 78), ImageColor3 = rgb(170, 34, 22), Visible = false, ZIndex = 15 }, b)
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
	told:set("わたしの席は、どこ")
	U.on, gui.Enabled, Hud.note = true, true, true
	Fx.sound("paper", nil, 0.8, 0.9)
end
function U.miss(n: number)
	told:set(n >= 3 and "椅子の無い所に、影がある" or n >= 2 and "壁の影を、よく見てみよう" or "この席には、名札がある")
	Fx.sound("rustle", nil, 0.4, 0.7)
end
function U.found() -- 影だけの所に、わたしの椅子が浮かぶ。名札は、墨で消えている
	told:set("……わたしの席だ")
	for _, h in hits do h.ring.Visible = false end
	for _, m in mie do game:GetService("TweenService"):Create(m.o, TweenInfo.new(1.8), { [m.k] = m.a }):Play() end
	Fx.sound("splash", nil, 0.4, 0.6)
end
function U.step() if U.on and not Hud.note then U.close() end end
function U.reset() for _, m in mie do m.o[m.k] = 1 end; for _, h in hits do h.ring.Visible = false end; U.close() end
return U
