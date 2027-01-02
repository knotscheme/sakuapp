--!strict
-- 祭り場の交換所：獅子の品と、鍛えた刀の条件がそろうと、限りの装いと刀をもらえる
local RS, Players, Http = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("HttpService")
local Shared = RS:WaitForChild("Shared")
local Forge, Raid, Outfit, Assets = require(Shared.Forge), require(Shared.Raid), require(Shared.Outfit), require(Shared.Assets)
local Hud, Fx, Ink = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Ink")) :: any
local make, px, pic, at = Hud.make, Hud.px, Hud.pic, Ink.at
local me = Players.LocalPlayer
local Act = RS:WaitForChild("Net"):WaitForChild("Act")
local Kokan = {}
local W, H = 690, 344
local def = (Outfit.of :: any)[Raid.skin]
local shade = make("TextButton", { Name = "Kokan", Size = UDim2.new(1, 400, 1, 200), Position = UDim2.fromOffset(-200, -100), BackgroundColor3 = Color3.fromRGB(7, 8, 9), BackgroundTransparency = 0.1, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 40 }, Hud.gui)
local box = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(W, H), BackgroundTransparency = 1, ZIndex = 41 }, shade)
local function word(o: any, s: string): any o.z = 45; return Ink.text(o, box):set(s) end
-- 左：もらえる姿
make("ImageLabel", { Position = at(-6, -4), Size = at(310, 349), BackgroundTransparency = 1, Image = "rbxassetid://" .. tostring((Assets.img :: any)["hero_" .. Raid.blade .. "_" .. Raid.skin] or 0), ScaleType = Enum.ScaleType.Fit, ZIndex = 43 }, box)
-- 右：名と、要る物
word({ size = 30, font = "b", align = 0, pos = at(316, 0) }, def.name)
word({ size = 14, align = 0, pos = at(318, 42), color = Ink.DIM }, "装いと、刀「" .. Forge.swords[Raid.blade].name .. "」が、そろいでもらえる")
pic("thin", { Position = at(316, 66), Size = UDim2.fromOffset(px(368), px(4)), ImageColor3 = Ink.GOLD, ImageTransparency = 0.4, ZIndex = 44 }, box)
word({ ruby = false, size = 13, align = 0, pos = at(318, 74), color = Ink.GOLD }, "獅子の品")
local cells: { any } = {}
for _, k in Forge.itemOrder do
	local n = Raid.cost[k]
	if not n then continue end
	local x = 318 + #cells * 122
	Hud.icon(k, { Position = at(x, 94), Size = at(50, 50), ZIndex = 44 }, box)
	word({ ruby = false, size = 12, align = 0, pos = at(x + 52, 98), wide = 68, lead = 1.2, color = Ink.DIM }, Forge.items[k].name)
	table.insert(cells, { id = k, n = n, t = Ink.text({ ruby = false, size = 16, align = 0, pos = at(x + 52, 124), z = 45 }, box) })
end
word({ ruby = false, size = 13, align = 0, pos = at(318, 156), color = Ink.GOLD }, "持っている刀")
local rows: { any } = {}
for i in Raid.need do rows[i] = { a = Ink.text({ ruby = false, size = 16, align = 0, pos = at(318, 176 + (i - 1) * 26), z = 45 }, box), b = Ink.text({ ruby = false, size = 14, align = 1, anchor = Vector2.new(1, 0), pos = at(684, 177 + (i - 1) * 26), z = 45 }, box) } end
local tell = Ink.text({ size = 14, align = 0, wide = 366, lead = 1.3, pos = at(318, 238), color = Ink.DIM, z = 45 }, box)
local GREEN = Color3.fromRGB(166, 206, 150)
local ready, owned = false, false
local function json(k: string): any local ok, v = pcall(function() return Http:JSONDecode(me:GetAttribute(k) :: any) end); return ok and type(v) == "table" and v or {} end
local go: any
go = Ink.button("替える", 510, 292, 174, 50, box, function()
	if owned then
		if me:GetAttribute("Skin") ~= Raid.skin then Fx.sound("rustle", nil, 0.9); Act:FireServer("equip", "skin", Raid.skin) end
	elseif ready then Act:FireServer("equip", "raid", Raid.skin)
	else Fx.sound("paper", nil, 0.3, 0.8) end
end, Ink.RED, 20)
Ink.button("戻る", 384, 296, 116, 42, box, function() Kokan.close() end, nil, 16)
for _, o in box:GetDescendants() do if o:IsA("GuiObject") and o.ZIndex < 42 then o.ZIndex = 43 end end
local function draw()
	owned = table.find(string.split(me:GetAttribute("Skins") or "", ","), Raid.skin) ~= nil
	local mat, short = json("Mat"), false
	for _, c in cells do
		local v = mat[c.id] or 0
		c.t:set(math.min(v, 999) .. " ／ " .. c.n); c.t:color(v >= c.n and GREEN or Ink.PAPER or Color3.fromRGB(232, 226, 212))
		if v < c.n then short = true end
	end
	local all, l = Raid.check(json("Gear"))
	for i, q in l do
		rows[i].a:set("「" .. q[1] .. "」　＋" .. q[2])
		rows[i].b:set(q[4] and "済" or q[3] and "いま ＋" .. q[3] or "まだ持っていない"); rows[i].b:color(q[4] and GREEN or Ink.DIM)
	end
	ready = all and not short
	tell:set(owned and "この装いは、もう持っている。いつでも着られる。" or ready and "そろった。替えると、獅子の品はなくなる。刀はなくならない。" or "獅子の品は、大獅子を倒すと手に入る。刀はなくならない。")
	go.t:set(owned and (me:GetAttribute("Skin") == Raid.skin and "着ている" or "着る") or ready and "替える" or "まだ足りない")
	go.t:color((owned or ready) and Color3.fromRGB(240, 232, 214) or Ink.DIM)
end
function Kokan.open() draw(); shade.Visible = true; Hud.deal = true; Fx.sound("paper", nil, 0.6) end
function Kokan.close() if shade.Visible then shade.Visible = false; Hud.deal = false; Fx.sound("paper", nil, 0.4, 0.9) end end
function Kokan.on(): boolean return shade.Visible end
for _, k in { "Mat", "Gear", "Skin", "Skins" } do
	me:GetAttributeChangedSignal(k):Connect(function()
		if not shade.Visible then return end
		local had = owned
		draw()
		if owned and not had then Fx.sound("bell", nil, 0.6); Fx.sound("rustle", nil, 0.9); Hud.title(def.name, "刀「" .. Forge.swords[Raid.blade].name .. "」と共に、手に入れた", 3) end
	end)
end
return Kokan
