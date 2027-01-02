--!strict
-- 設定：一枚に詰めず、三つに分ける（合いの手・視点と音・コード）
local RS, Players = game:GetService("ReplicatedStorage"), game:GetService("Players")
local Words = require(RS:WaitForChild("Shared"):WaitForChild("Words"))
local Hud, Fx, Ink, Talk = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Ink")) :: any, require(script.Parent:WaitForChild("Talk")) :: any
local make, px, pic, at = Hud.make, Hud.px, Hud.pic, Ink.at
local Act, me = RS:WaitForChild("Net"):WaitForChild("Act"), Players.LocalPlayer
local Option = {}
local W, H = 690, 344
local shade = make("TextButton", { Name = "Option", Size = UDim2.new(1, 400, 1, 200), Position = UDim2.fromOffset(-200, -100), BackgroundColor3 = Color3.fromRGB(7, 8, 9), BackgroundTransparency = 0.05, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 44 })
local frame = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(W, H), BackgroundTransparency = 1, ZIndex = 1 }, shade)
local pages: { any }, tabs: { any }, show: (number) -> () = {}, {}, nil :: any
for i = 1, 3 do pages[i] = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = i == 1, ZIndex = 1 }, frame) end
local box = pages[1]
Ink.text({ ruby = false, size = 30, font = "b", align = 0, pos = at(150, -6), z = 5 }, frame):set("設定")
local function rule(x: number, y: number, w: number) pic("thin", { Position = at(x, y), Size = at(w, 4), ImageColor3 = Ink.GOLD, ImageTransparency = 0.45, ZIndex = 4 }, frame) end
rule(140, 34, 544)
for i, n in { "合いの手", "視点と音", "コード" } do tabs[i] = Ink.button(n, 330 + (i - 1) * 118, -10, 112, 38, frame, function() Fx.sound("paper", nil, 0.4); show(i) end, nil, 15) end
Ink.text({ ruby = false, size = 14, align = 0, pos = at(6, 48), color = Ink.GOLD, z = 5 }, box):set("四つの場所")
local pick = 1
local draw: () -> ()
local function save(k: string, v: string) Act:FireServer("option", k, v); Fx.sound("paper", nil, 0.4) end

-- 左：四つの場所
local slots: { any } = {}
for i = 1, 4 do
	local o = make("TextButton", { Position = at((i - 1) * 60, 72), Size = at(56, 142), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 5 }, box)
	local glow = pic("disc", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(1.7, 1.15), ImageColor3 = Ink.GOLD, ImageTransparency = 1, ZIndex = 4 }, o)
	local n = Ink.text({ ruby = false, size = 14, anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0, px(122)), z = 6 }, o):set(tostring(i))
	o.Activated:Connect(function() pick = i; draw() end)
	slots[i] = { o = o, glow = glow, n = n }
end
-- 右：御札から選ぶか、自分で書く
local head = Ink.text({ ruby = false, size = 14, align = 0, pos = at(262, 48), color = Ink.GOLD, z = 5 }, box)
local cells: { any } = {}
for i = 1, 10 do
	local o = make("TextButton", { Position = at(260 + (i - 1) * 42.5, 72), Size = at(42, 92), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 5 }, box)
	cells[i] = Ink.fuda(i, 88, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }, o)
	o.Activated:Connect(function() save("s" .. pick, "#" .. i) end)
end
local field = make("TextBox", { Position = at(264, 174), Size = at(296, 38), BackgroundColor3 = Color3.fromRGB(206, 194, 166), BackgroundTransparency = 0.06, BorderSizePixel = 0, Text = "", PlaceholderText = "自分の言葉を書く（" .. Words.max .. "字まで）", PlaceholderColor3 = Color3.fromRGB(104, 92, 76), TextColor3 = Color3.fromRGB(22, 17, 15), TextSize = px(17), Font = Enum.Font.SourceSansSemibold, ClearTextOnFocus = false, ZIndex = 6 }, box)
make("UIStroke", { Color = Color3.fromRGB(70, 56, 40), Transparency = 0.2, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, field)
local warn_ = Ink.text({ ruby = false, size = 13, align = 0, pos = at(6, 236), color = Ink.DIM, z = 5 }, box)
field:GetPropertyChangedSignal("Text"):Connect(function()
	local n = utf8.len(field.Text)
	if n and n > Words.max then field.Text = string.sub(field.Text, 1, (utf8.offset(field.Text, Words.max + 1) or 2) - 1) end
end)
local function write()
	local s = string.match(field.Text, "^%s*(.-)%s*$") or ""
	if s == "" then return end
	if not Words.fit(s) then warn_:set("その言葉は、登録できない"); return end
	save("s" .. pick, s)
	field.Text = ""
end
Ink.button("登録する", 566, 173, 118, 40, box, write, Ink.RED)
field.FocusLost:Connect(function(enter: boolean) frame.Position = UDim2.fromScale(0.5, 0.5); if enter then write() end end)
if Hud.touch then field.Focused:Connect(function() frame.Position = UDim2.new(0.5, 0, 0.5, -px(130)) end) end -- 画面のキーボードに隠れないように

Ink.text({ ruby = false, size = 13, align = 0, pos = at(6, 262), color = Ink.DIM, z = 5 }, box):set(Hud.touch and "「声」を押すと、四つが開く。仲間がいる時に使える" or "1 2 3 4 のキーで、すぐに出せる")

-- 視点と音
box = pages[2]
local bars: { any } = {}
local function dial(name: string, k: string, attr: string, lo: number, y: number, first: number)
	Ink.text({ ruby = false, size = 17, align = 0, pos = at(130, y + 9), color = Ink.GOLD, z = 5 }, box):set(name)
	local dots = {}
	for i = 1, 5 do dots[i] = pic("disc", { Position = at(340 + (i - 1) * 32, y + 11), Size = at(20, 20), ZIndex = 5 }, box) end
	local function step(d: number) local v = math.clamp((me:GetAttribute(attr) or first) + d, lo, 5); if v ~= me:GetAttribute(attr) then save(k, tostring(v)) end end
	Ink.button("－", 276, y, 50, 44, box, function() step(-1) end, nil, 20)
	Ink.button("＋", 508, y, 50, 44, box, function() step(1) end, nil, 20)
	table.insert(bars, function() local v = me:GetAttribute(attr) or first; for i, d in dots do d.ImageColor3 = i <= v and Ink.GOLD or Ink.DIM; d.ImageTransparency = i <= v and 0 or 0.7 end end)
end
dial("視点の速さ", "cam", "Cam", 1, 104, 3)
dial("音の大きさ", "vol", "Vol", 0, 178, 5)
-- 自動撮影（管理者だけ）
local Photo = require(script.Parent:WaitForChild("Photo")) :: any
local cam = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 1 }, box)
Ink.text({ ruby = false, size = 17, align = 0, pos = at(130, 249), color = Ink.GOLD, z = 5 }, cam):set("自動撮影")
local camB = Ink.button("オフ", 276, 240, 96, 44, cam, function() save("shot", Photo.on and "0" or "1") end, nil, 17)
Ink.button("写真を保存", 390, 240, 168, 44, cam, function() Photo.save() end, nil, 17)
local camT = Ink.text({ ruby = false, size = 13, align = 0, pos = at(130, 294), color = Ink.DIM, z = 5 }, cam)
Photo.changed = function() camB.t:set(Photo.on and "オン" or "オフ"); camB.t:color(Photo.on and Ink.GOLD or Ink.PAPER); camT:set(Photo.told) end

-- コード。画面のキーボードに隠れないように、上の方へ置く
box = pages[3]
Ink.text({ ruby = false, size = 14, align = 0, pos = at(130, 62), color = Ink.GOLD, z = 5 }, box):set("コードを入れる")
local code = make("TextBox", { Position = at(130, 88), Size = at(300, 44), BackgroundColor3 = Color3.fromRGB(206, 194, 166), BackgroundTransparency = 0.06, BorderSizePixel = 0, Text = "", PlaceholderText = "ここに書く", PlaceholderColor3 = Color3.fromRGB(104, 92, 76), TextColor3 = Color3.fromRGB(28, 22, 18), TextSize = px(19), Font = Enum.Font.Code, ClearTextOnFocus = false, ZIndex = 5 }, box)
make("UIStroke", { Color = Color3.fromRGB(70, 56, 40), Transparency = 0.2, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, code)
code:GetPropertyChangedSignal("Text"):Connect(function() if #code.Text > 30 then code.Text = string.sub(code.Text, 1, 30) end end)
local told = Ink.text({ ruby = false, size = 15, align = 0, pos = at(130, 150), z = 5 }, box)
Ink.text({ ruby = false, size = 13, align = 0, pos = at(130, 182), color = Ink.DIM, z = 5 }, box):set("一度入れればよい。大文字でも小文字でも同じ")
local function use() if string.find(code.Text, "%w") then told:set("確かめている"); told:color(Ink.DIM); Act:FireServer("code", string.sub(code.Text, 1, 30)) end end
Ink.button("使う", 446, 87, 112, 46, box, use, Ink.RED)
code.FocusLost:Connect(function(enter: boolean) if enter then use() end end)
local FxR = RS:WaitForChild("Net"):WaitForChild("Fx") :: RemoteEvent
FxR.OnClientEvent:Connect(function(k: string, s: any, good: any)
	if k ~= "code" or typeof(s) ~= "string" then return end
	told:set(s); told:color(good and Ink.GOLD or Ink.PAPER)
	Fx.sound(good and "kin" or "paper", nil, 0.6)
	if good then code.Text = "" end
end)

Ink.button("閉じる", 566, 304, 118, 40, frame, function() Option.open(false) end)
function show(n: number)
	field:ReleaseFocus(); code:ReleaseFocus()
	for i = 1, 3 do pages[i].Visible = i == n; tabs[i].t:color(i == n and Ink.GOLD or Ink.DIM); tabs[i].ink.ImageTransparency = i == n and 0.1 or 0.6 end
end
Option.page = show

function draw()
	local l = Talk.slots()
	for i, q in slots do
		if q.pic then q.pic:Destroy() end
		local n = Words.stamp(l[i])
		local put = { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0) }
		q.pic = n and Ink.fuda(n, 118, put, q.o) or Ink.word(l[i], 118, put, q.o)
		q.glow.ImageTransparency = i == pick and 0.72 or 1
		q.n:color(i == pick and Ink.GOLD or Ink.DIM)
	end
	head:set(pick .. " 番目に入れる言葉")
	for i, f in cells do f.ImageColor3 = l[pick] == "#" .. i and Color3.fromRGB(255, 222, 150) or Color3.fromRGB(176, 172, 166) end
	warn_:set(Talk.can() and "書いた言葉は Roblox のチャットで送られ、よくない言葉は伏せ字になる" or "いまのアカウントでは、書いた言葉は送れない。御札は、だれでも送れる")
	for _, f in bars do f() end
	cam.Visible = me:GetAttribute("Admin") == true
	Photo.changed()
end
for _, k in { "Say", "Cam", "Vol" } do me:GetAttributeChangedSignal(k):Connect(function() if shade.Visible then draw() end end) end
local function volume() Fx.volume((me:GetAttribute("Vol") or 5) / 5) end
me:GetAttributeChangedSignal("Vol"):Connect(volume); volume()
function Option.turn(): number return ({ 0.5, 0.75, 1, 1.35, 1.8 })[me:GetAttribute("Cam") or 3] or 1 end -- 視点の速さの倍率
-- スタート画面では、その上に開く。渡さなければ、元の画面へ戻す
function Option.home(parent: Instance?) shade.Parent = parent or Hud.gui end
function Option.open(on: boolean)
	shade.Visible = on
	Hud.opt = on
	if on then Fx.sound("paper", nil, 0.6); told:set(""); show(1); draw() else field:ReleaseFocus(); code:ReleaseFocus() end
end
Hud.optPick = function(i: number) if slots[i] then pick = i; draw() end end
local tab = Ink.tab(Hud.touch and "設定" or "P　設定", function() Option.open(true) end)
function Option.tab(on: boolean, y: number) tab.Visible = on and not Hud.hush; tab.Position = UDim2.new(1, -px(10), 0, px(y)) end
function Option.key() if shade.Visible then Option.open(false) elseif tab.Visible and not Hud.choosing() then Option.open(true) end end
return Option
