--!strict
-- 部屋・設定・取引の画面で使う、墨のボタンと御札
local RS, Players = game:GetService("ReplicatedStorage"), game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local Assets, Words = require(Shared.Assets), require(Shared:WaitForChild("Words"))
local Hud, Type = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Type")) :: any
local make, px, pic = Hud.make, Hud.px, Hud.pic
local Ink = { PAPER = Color3.fromRGB(232, 226, 212), INK = Color3.fromRGB(12, 11, 13), GOLD = Color3.fromRGB(214, 172, 96), RED = Color3.fromRGB(150, 38, 28), DIM = Color3.fromRGB(150, 144, 132) }
local tongue = Words.tongue(Players.LocalPlayer.LocaleId)
function Ink.at(x: number, y: number): UDim2 return UDim2.fromOffset(px(x), px(y)) end
function Ink.text(o: any, parent: Instance): any o.size = px(o.size); if o.wide then o.wide = px(o.wide) end; o.color = o.color or Ink.PAPER; return Type.new(parent, o) end
-- 人の名前や、自分で書いた言葉。焼いていない字もあるので、標準の文字で出す
function Ink.plain(s: string, size: number, props: any, parent: Instance): any
	local t = make("TextLabel", { BackgroundTransparency = 1, Text = s, TextSize = px(size), TextColor3 = Ink.PAPER, TextXAlignment = Enum.TextXAlignment.Center, TextStrokeTransparency = 0.65, TextTruncate = Enum.TextTruncate.AtEnd, Font = Enum.Font.SourceSansSemibold }, parent)
	for k, v in props do t[k] = v end
	return t
end
function Ink.button(s: string, x: number, y: number, w: number, h: number, parent: Instance, go: () -> (), color: Color3?, size: number?): any
	local o = make("TextButton", { Position = Ink.at(x, y), Size = Ink.at(w, h), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 5 }, parent)
	local ink = pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = color or Ink.INK, ImageTransparency = 0.1, ZIndex = 5 }, o)
	local t = Ink.text({ ruby = false, size = size or 16, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), z = 6 }, o):set(s)
	local q: any = { o = o, ink = ink, t = t, live = true }
	o.Activated:Connect(function() if q.live then go() end end)
	function q.set(live: boolean, c: Color3?) q.live = live; t:show(live and 1 or 0.4); ink.ImageColor3 = c or color or Ink.INK; ink.ImageTransparency = live and 0.1 or 0.45 end
	return q
end
-- 御札。日本語は筆の絵、ほかの言葉は、字の無い札に縦に寝かせて載せる。h: 高さ
function Ink.fuda(i: number, h: number, props: any, parent: Instance): any
	local k = i >= Words.blank and i or tongue and 11 + i % 2 or i
	local c, r = (k - 1) % Words.cols, (k - 1) // Words.cols
	local o = make("ImageLabel", { BackgroundTransparency = 1, Size = Ink.at(h * 0.4516, h), Image = "rbxassetid://" .. (Assets.img :: any).fuda, ImageRectOffset = Vector2.new(c * 170 + 29, r * 256), ImageRectSize = Vector2.new(112, 248), ZIndex = 5 }, parent)
	for n, v in props do o[n] = v end
	if tongue and tongue[i] then
		make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = Ink.at(h * 0.7, h * 0.24), Rotation = 90, BackgroundTransparency = 1, Text = tongue[i], TextScaled = true, TextColor3 = Color3.fromRGB(24, 19, 18), Font = Enum.Font.Garamond, ZIndex = o.ZIndex + 1 }, o)
	end
	return o
end
-- 自分で書いた言葉。字の無い札に、右の行から縦に書く。英字だけの言葉は、札ごと寝かせて読ませる
local SIDE = "ー〜～…（）()「」-ｰ" -- 縦に書く時は、寝かせる字
function Ink.word(s: string, h: number, props: any, parent: Instance): any
	local f = Ink.fuda(Words.blank, h, props, parent)
	local z = (props.ZIndex or 5) + 2
	local BLACK = Color3.fromRGB(24, 19, 18)
	local l: { string } = {}
	local wide = false
	for _, c in utf8.codes(s) do local ch = utf8.char(c); if c > 0x2000 then wide = true end; if ch ~= " " and ch ~= "　" or #l > 0 then table.insert(l, ch) end end
	if not wide then
		Ink.plain(s, 20, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = Ink.at(h * 0.76, h * 0.36), Rotation = 90, TextWrapped = true, TextScaled = true, TextColor3 = BLACK, TextStrokeTransparency = 1, ZIndex = z }, f)
		return f
	end
	local cols = #l <= 6 and 1 or 2
	local rows = math.ceil(#l / cols)
	local size = math.min(h * 0.76 / rows, h * (cols == 1 and 0.2 or 0.165))
	for i, ch in l do
		local c, r = (i - 1) // rows, (i - 1) % rows
		local x = cols == 1 and 0 or (0.5 - c) * h * 0.18
		make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, px(x), 0.45, px((r - (rows - 1) / 2) * size)), Size = Ink.at(size * 1.3, size * 1.3), BackgroundTransparency = 1, Text = ch, Rotation = string.find(SIDE, ch, 1, true) and 90 or 0, TextSize = px(size * 0.94), TextColor3 = BLACK, TextStrokeColor3 = BLACK, TextStrokeTransparency = 0.75, Font = Enum.Font.SourceSansSemibold, ZIndex = z }, f)
	end
	return f
end
-- 人の顔の丸い窓
function Ink.face(id: number, size: number, props: any, parent: Instance): any
	local i = make("ImageLabel", { Size = Ink.at(size, size), BackgroundColor3 = Ink.INK, BackgroundTransparency = 0.2, BorderSizePixel = 0, Image = "rbxthumb://type=AvatarHeadShot&id=" .. math.max(1, id) .. "&w=150&h=150", ZIndex = 5 }, parent)
	for k, v in props do i[k] = v end
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, i)
	return i, make("UIStroke", { Color = Ink.GOLD, Transparency = 0.3, Thickness = 1.5 }, i)
end
function Ink.who(id: number): Player? for _, p in Players:GetPlayers() do if p.UserId == id then return p end end return nil end
-- 右上の札
function Ink.tab(s: string, go: () -> ()): any
	local o = make("TextButton", { AnchorPoint = Vector2.new(1, 0), Size = Ink.at(112, 34), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = false })
	pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = Ink.INK, ImageTransparency = 0.25, ZIndex = 1 }, o)
	Ink.text({ ruby = false, size = 13, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5) }, o):set(s)
	o.Activated:Connect(go)
	return o
end
return Ink
