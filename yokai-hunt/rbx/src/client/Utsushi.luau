--!strict
-- 陽子編一章：椅子だけが並ぶ、古い集合写真（人は写さない。本物の写真に見える人の絵は、審査で断られる）。椅子の横には、必ず影が落ちている。影だけが残っている所を、指で押さえる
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
local img = (require(Shared:WaitForChild("Assets")) :: any).img
local function photo(n: string, a: number, z: number): any -- 絵は tools/isu21.py
	return make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "rbxassetid://" .. (img[n] or 0), ImageTransparency = a, ScaleType = Enum.ScaleType.Stretch, ZIndex = z }, film)
end
photo("y1_isu", 0, 3)
local mie = photo("y1_isu_mie", 1, 4) -- 見つけた後
local FX, FY = { { 207, 331, 452, 585, 705, 826 }, { 253, 383, 518, 652, 793 }, { 184, 350, 514, 675, 846 } }, { 100, 202, 304 } -- 顔の所（絵の中。1024×592）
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
		local b = make("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(FX[r][i] / 1024, FY[r] / 592), Size = UDim2.fromScale(0.118, 0.172), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 9 }, film)
		local ring = pic("enso", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(78, 78), ImageColor3 = rgb(170, 34, 22), Visible = false, ZIndex = 9 }, b)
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
	game:GetService("TweenService"):Create(mie, TweenInfo.new(1.8), { ImageTransparency = 0 }):Play()
	Fx.sound("splash", nil, 0.4, 0.6)
end
function U.step() if U.on and not Hud.note then U.close() end end
function U.reset() mie.ImageTransparency = 1; for _, h in hits do h.ring.Visible = false end; U.close() end
return U
