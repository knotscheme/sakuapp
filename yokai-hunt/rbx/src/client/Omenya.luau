--!strict
-- お面屋の画面：奥の座敷で、札や飾りを着けた姿を、頭に寄って回して眺める。買う・着ける・外す。
-- 頁は「名無し用」と「およう用」。買えるのは屋台から開いた時だけ。身支度の「お面・飾り」からは、着け替えだけ
local Lighting = game:GetService("Lighting")
local RS, Run, UIS, Players = game:GetService("ReplicatedStorage"), game:GetService("RunService"), game:GetService("UserInputService"), game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local C, Assets, Dress, Omen, Bui = require(Shared.Config), require(Shared.Assets) :: any, require(Shared.Dress), require(Shared.Omen) :: any, require(Shared.Kz) :: any
local M = C.M
local function part(n: string): any return require(script.Parent:WaitForChild(n)) end
local Hud, Type, Fx, Puppet, Trial = part("Hud"), part("Type"), part("Fx"), part("Puppet"), part("Trial")
local make, px, pic = Hud.make, Hud.px, Hud.pic
local me = Players.LocalPlayer
local Net = RS:WaitForChild("Net")
local Act, FxR = Net:WaitForChild("Act"), Net:WaitForChild("Fx") :: RemoteEvent
local Omenya = {}
local PAPER, INK, GOLD, WINE, DIM = Color3.fromRGB(232, 226, 212), Color3.fromRGB(12, 11, 13), Color3.fromRGB(214, 172, 96), Color3.fromRGB(70, 22, 18), Color3.fromRGB(176, 166, 148)
local gui = make("ScreenGui", { Name = "Omenya", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 2, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Hud.gui.Parent)
local pad = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 1 }, gui) -- なぞると回る
local back = make("ScreenGui", { Name = "OmenyaDark", ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false, DisplayOrder = 1, Enabled = false }, Hud.gui.Parent)
local dark = make("Frame", { Size = UDim2.new(0, px(330), 1, 0), BackgroundColor3 = INK, BorderSizePixel = 0 }, back)
make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.16), NumberSequenceKeypoint.new(0.72, 0.26), NumberSequenceKeypoint.new(1, 1) }) }, dark)
local function reach() dark.Size = UDim2.new(0, px(330) + math.max(0, (back.AbsoluteSize.X - gui.AbsoluteSize.X) / 2), 1, 0) end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(reach)
local function text(o: any, parent: Instance?): any o.size = px(o.size); o.color = o.color or PAPER; return Type.new(parent or gui, o) end
local kind = text({ ruby = false, size = 14, align = 0, pos = UDim2.fromOffset(px(30), px(60)), color = GOLD, z = 4 }) -- どちら用か
local name = text({ size = 32, align = 0, pos = UDim2.fromOffset(px(28), px(89)), z = 4 })
local line = text({ size = 14, align = 0, wide = px(206), lead = 1.5, pos = UDim2.fromOffset(px(30), px(135)), z = 4 })
local rule = text({ size = 12, align = 0, wide = px(206), lead = 1.5, pos = UDim2.fromOffset(px(30), px(218)), color = DIM, z = 4 })
rule:set("一人が着けられるのは、一つだけ。強さは変わらない")
-- 財布
local coin = make("Frame", { Position = UDim2.new(0, px(30), 1, -px(44)), Size = UDim2.fromOffset(px(210), px(30)), BackgroundTransparency = 1, ZIndex = 4 }, gui)
Hud.purse("zeni", 0, px(2), px(24), coin).ZIndex = 4
local z1 = text({ ruby = false, size = 16, align = 0, pos = UDim2.fromOffset(px(30), px(4)), z = 4 }, coin)
Hud.purse("maga", px(104), px(2), px(24), coin).ZIndex = 4
local z2 = text({ ruby = false, size = 16, align = 0, pos = UDim2.fromOffset(px(134), px(4)), z = 4 }, coin)
local state = text({ size = 14, anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, px(62), 1, -px(62)), color = GOLD, z = 4 })
local function button(s: string, at: UDim2, anchor: Vector2, w: number, h: number, go: () -> ()): any
	local o = make("TextButton", { AnchorPoint = anchor, Position = at, Size = UDim2.fromOffset(px(w), px(h)), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 3 }, gui)
	local ink = pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = INK, ImageTransparency = 0.12, ZIndex = 3 }, o)
	local t = Type.new(o, { ruby = false, size = px(16), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = PAPER, z = 4 }):set(s)
	o.Activated:Connect(go)
	return { o = o, ink = ink, t = t }
end
local cur: any = nil
local sure = 0
local wear = button("", UDim2.new(0.5, px(62), 1, -px(14)), Vector2.new(0.5, 1), 220, 42, function() Omenya.go() end)
button("戻る", UDim2.new(1, -px(12), 0, px(14)), Vector2.new(1, 0), 92, 36, function() Omenya.close() end)
local tabs: { any } = {}
for i, w in { "nanashi", "yoko" } do
	local q = button(Omen.kind[w], UDim2.new(1, -px(112 + (2 - i) * 104), 0, px(14)), Vector2.new(1, 0), 98, 36, function() Omenya.who(w) end)
	q.who = w
	q.line = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -px(3)), Size = UDim2.new(0.62, 0, 0, 2), BackgroundColor3 = GOLD, BorderSizePixel = 0, ZIndex = 4 }, q.o)
	table.insert(tabs, q)
end
local function purse(k: string): number local ok, t = pcall(function() return game:GetService("HttpService"):JSONDecode(me:GetAttribute("Mat") or "{}") end); return ok and t[k] or 0 end
local function owned(id: string): boolean return table.find(string.split(me:GetAttribute("Kzs") or "", ","), id) ~= nil end
local function far(who: string): boolean return who == "yoko" and table.find(string.split(me:GetAttribute("Skins") or "", ","), "yoko") == nil end -- およう本人が、まだ使えない（八章の前）
local SLOT = { nanashi = "KzN", yoko = "KzY" }
local function on(q: any): boolean return me:GetAttribute(SLOT[q.who]) == q.id end
-- 品の札
local CW, CH = 80, 97
local rack = make("ScrollingFrame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -px(12), 0, px(58)), Size = UDim2.new(0, px(CW + 6), 1, -px(72)), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = GOLD, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(), ZIndex = 3 }, gui)
local seen = 0
rack:GetPropertyChangedSignal("CanvasPosition"):Connect(function() seen = rack.CanvasPosition.Y end)
local YAW: { [string]: number } = { tsubaki = 0.95, bekko = 2.6 } -- 横と後ろに着ける物は、見える向きから
local cards: { any } = {}
for _, q in Omen.list do
	local o = make("TextButton", { Name = "Card", Size = UDim2.fromOffset(px(CW), px(CH)), BackgroundColor3 = INK, BackgroundTransparency = 0.08, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ClipsDescendants = true, ZIndex = 3 }, rack)
	local edge = make("UIStroke", { Color = GOLD, Thickness = 1, Transparency = 0.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	local see
	if q.who == "nanashi" then see = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, px(3)), Size = UDim2.new(0, px(48), 1, -px(25)), BackgroundTransparency = 1, Image = "rbxassetid://" .. tostring(Assets.img["men_" .. q.id] or 0), ImageRectOffset = Omen.crop[1], ImageRectSize = Omen.crop[2], ScaleType = Enum.ScaleType.Fit, ZIndex = 4 }, o)
	else see = make("ViewportFrame", { Size = UDim2.new(1, 0, 1, -px(20)), BackgroundTransparency = 1, Ambient = Color3.fromRGB(190, 184, 176), LightColor = Color3.fromRGB(255, 240, 220), LightDirection = Vector3.new(0.4, -0.6, 1), ZIndex = 4 }, o) end
	local band = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, px(20)), BackgroundColor3 = INK, BackgroundTransparency = 0.1, BorderSizePixel = 0, ZIndex = 4 }, o)
	local t = Type.new(band, { ruby = false, size = px(12), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = PAPER, z = 5 })
	t.o.fit = px(CW - 6)
	t:set(q.name)
	local mark = make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -px(4), 0, px(4)), Size = UDim2.fromOffset(px(26), px(26)), BackgroundColor3 = WINE, BackgroundTransparency = 0.05, BorderSizePixel = 0, ZIndex = 5 }, o)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, mark)
	Type.new(mark, { ruby = false, size = px(13), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = PAPER, z = 6 }):set("着")
	local lock = make("Frame", { Name = "Lock", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -px(10)), Size = UDim2.new(1, 0, 0, px(24)), BackgroundColor3 = WINE, BackgroundTransparency = 0.12, BorderSizePixel = 0, ZIndex = 5 }, o) -- およう本人がまだの時の札
	Type.new(lock, { ruby = false, size = px(13), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = PAPER, z = 6 }):set("第八章の後")
	o.Activated:Connect(function() Omenya.pick(q.id) end)
	table.insert(cards, { q = q, o = o, edge = edge, see = see, t = t, mark = mark, lock = lock })
end
-- 飾りの札には、模型をそのまま小さく映す。はじめて開いた時に一度だけ
local shot = false
local function mini()
	local box = RS:WaitForChild("Models"):FindFirstChild("Kz")
	if shot or not box then return end
	shot = true
	for _, c in cards do
		local b = c.q.who == "yoko" and Bui[c.q.id]
		if not b then continue end
		local top = 0
		for _, w in b do
			local src = type(w) == "table" and w.m and box:FindFirstChild(w.m)
			if not src then continue end
			local p = src:Clone() :: MeshPart
			local s = p:FindFirstChildOfClass("SurfaceAppearance")
			if s then s:Destroy() end
			p.TextureID = "rbxassetid://" .. tostring(Assets.img[w.m] or 0) -- 質感（SurfaceAppearance）の番号は、画面側からは読めない
			if string.find(w.m, "_nuno$") then p.Transparency = 0.5 end
			p.Size = Vector3.new(w.r[1], w.r[2], w.r[3]) * 10
			p.CFrame = CFrame.new(Vector3.new(w.r[4], w.r[5], w.r[6]) * 10)
			top = math.max(top, w.r[1], w.r[2])
			p.Parent = c.see
		end
		local w = b[1]
		local mid = Vector3.new(w.r[4], w.r[5], w.r[6]) * 10
		local cam = Instance.new("Camera")
		cam.FieldOfView = 24
		cam.CFrame = CFrame.lookAt(mid + Vector3.new(0.25, 0.12, -1).Unit * top * 10 * 2.9, mid)
		cam.Parent = c.see
		c.see.CurrentCamera = cam
	end
end
local function face()
	local q = Omen.of[cur.id]
	for _, t in tabs do local at = q.who == t.who; t.t:color(at and GOLD or DIM); t.ink.ImageColor3 = at and WINE or INK; t.line.Visible = at end
	cur.last[q.who] = q.id
	kind:set(Omen.kind[q.who] .. "　" .. q.sort); name:set(q.name); line:set(q.line)
	z1:set(tostring(purse("zeni"))); z2:set(tostring(purse("maga")))
	local own, now = owned(q.id), on(q)
	local have, cost = purse(q.maga and "maga" or "zeni"), q.maga or q.cost
	local price = q.maga and "まが玉　" .. cost or cost .. "文"
	local shut = far(q.who) and not own
	local can = not own and cur.shop and have >= cost and not shut
	if not can then sure = 0 end
	wear.t:set(now and "外す" or own and "着ける" or shut and "第八章の後に" or not cur.shop and "お面屋で買える" or sure > 0 and "もう一度押すと買う" or price .. "で買う")
	wear.t:color((own or can) and PAPER or DIM)
	wear.ink.ImageColor3 = (own and not now or can) and WINE or INK
	state:set(now and "着けている" or own and "持っている" or shut and "第八章を終えると、およう本人として遊べる" or not cur.shop and price or have < cost and "あと " .. (cost - have) .. (q.maga and "" or "文") .. " 足りない" or "試着中")
	local list = Omen.page(q.who)
	rack.CanvasSize = UDim2.fromOffset(0, #list * px(CH + 8))
	for _, c in cards do
		local i, here = table.find(list, c.q) or 0, c.q == q
		c.o.Visible = i > 0
		c.o.Position = UDim2.fromOffset(0, (math.max(i, 1) - 1) * px(CH + 8))
		c.edge.Thickness, c.edge.Transparency = here and 2 or 1, here and 0 or 0.65
		c.t:color(here and GOLD or PAPER)
		local dim = far(c.q.who) and not owned(c.q.id)
		c.lock.Visible = dim
		c.see.ImageColor3 = dim and Color3.fromRGB(70, 66, 64) or here and Color3.new(1, 1, 1) or Color3.fromRGB(150, 146, 140)
		c.mark.Visible = on(c.q)
		local high = workspace.CurrentCamera.ViewportSize.Y - px(72)
		if here and high > 0 then -- 選んだ札が、いつも見える所に
			local top = (i - 1) * px(CH + 8)
			seen = math.clamp(seen, math.max(0, top + px(CH) - high), top)
			rack.CanvasPosition = Vector2.new(0, seen)
		end
	end
end
-- その人の、いまの衣。別の人の頁を見ている時は、その人のはじめの衣
local function skinOf(who: string): string?
	local s = me:GetAttribute("Skin") or ""
	if Omen.who(s) == who then return s ~= "" and s or nil end
	return who == "yoko" and "yoko" or nil
end
local function dress()
	local q = Omen.of[cur.id]
	if cur.whoNow ~= q.who then
		if cur.p then cur.p:destroy() end
		cur.p, cur.whoNow = Puppet.new("hero", nil, skinOf(q.who)), q.who
		local s = me:GetAttribute("Skin") or ""
		cur.p:wield(Omen.who(s) == q.who and me:GetAttribute("Blade") or "mumei")
		cur.p:play("idle", { fade = 0, restart = true })
	end
	cur.p:deck(q.id, me.UserId)
end
function Omenya.pick(id: string)
	if not cur or cur.id == id or not Omen.of[id] then return end
	cur.id = id; sure = 0
	cur.yaw, cur.v, cur.idle = YAW[id] or 0.3, 0, 0
	Fx.sound("rustle", nil, 0.6)
	dress(); face()
end
function Omenya.step(n: number)
	if not cur then return end
	local l = Omen.page(Omen.of[cur.id].who)
	Omenya.pick(l[((table.find(l, Omen.of[cur.id]) or 1) - 1 + n) % #l + 1].id)
end
function Omenya.who(who: string)
	if not cur or Omen.of[cur.id].who == who then return end
	local had = me:GetAttribute(SLOT[who]) or ""
	Omenya.pick(cur.last[who] or had ~= "" and had or Omen.page(who)[1].id)
end
function Omenya.go()
	if not cur then return end
	local q = Omen.of[cur.id]
	if on(q) then Act:FireServer("omen", "off", q.who)
	elseif owned(q.id) then Act:FireServer("omen", "wear", q.id)
	elseif cur.shop and not far(q.who) and purse(q.maga and "maga" or "zeni") >= (q.maga or q.cost) then
		if sure == 0 then -- 押し間違えないように、二度押して買う
			sure = os.clock(); face()
			local at = sure
			task.delay(4, function() if sure == at then sure = 0; if cur then face() end end end)
		elseif os.clock() - sure > 0.3 then
			sure = 0
			Act:FireServer("omen", "buy", q.id)
		end
	end
end
function Omenya.close(quiet: boolean?)
	local c = cur
	if not c then return end
	cur = nil
	c.p:destroy()
	for _, l in c.lights do l:Destroy() end
	gui.Enabled, back.Enabled, Hud.gui.Enabled, Trial.on = false, false, true, false
	Hud.film(false)
	if c.room then c.room.Parent = RS end
	for k, v in c.sky do (Lighting :: any)[k] = v end
	if c.air then c.air.Density = c.thick end
	if not quiet then c.done() end
end
-- shop: 屋台から開いた（買える）。無ければ、着け替えだけ
function Omenya.open(done: () -> (), shop: boolean?)
	if cur or Trial.on or not Trial.stage or not Omen.on then return end
	local room = RS:FindFirstChild("Dress")
	local base = room and CFrame.new(-Dress.at[1] * M, Dress.at[3] * M, Dress.at[2] * M) or Trial.stage()
	if room then room.Parent = workspace end
	local air = Lighting:FindFirstChildOfClass("Atmosphere") :: Atmosphere?
	local who = Omen.who(me:GetAttribute("Skin")) or "nanashi"
	local had = me:GetAttribute(SLOT[who]) or ""
	local id = Omen.of[had] and had or Omen.page(who)[1].id
	sure = 0
	cur = { last = {}, id = id, shop = shop, base = base, done = done, yaw = YAW[id] or 0.3, v = 0, lights = {}, idle = 0, room = room, air = air, thick = air and air.Density or 0, sky = { Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient } }
	local function lamp(at: Vector3, color: Color3, bright: number, range: number)
		local s = Fx.spot(base * (at * M))
		local g = Instance.new("PointLight")
		g.Color, g.Brightness, g.Range, g.Shadows, g.Parent = color, bright, range, false, s
		table.insert(cur.lights, s)
	end
	if room then
		Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromRGB(84, 74, 66), Color3.fromRGB(84, 74, 66)
		if air then air.Density = 0 end
		for _, a in Dress.andon do lamp(Vector3.new(-a[1], a[3], a[2] - 0.2), Color3.fromRGB(255, 160, 86), 1.5, 15) end
	end
	lamp(Vector3.new(-1.8, 2.3, -2.6), Color3.fromRGB(255, 220, 184), 1.5, 20)
	lamp(Vector3.new(2.8, 1.7, -2.2), Color3.fromRGB(255, 196, 140), 1.2, 18)
	lamp(Vector3.new(0.6, 2.6, 1.7), Color3.fromRGB(150, 196, 226), 1.6, 20)
	Trial.on = true
	Hud.gui.Enabled, gui.Enabled, back.Enabled = false, true, true
	reach()
	Hud.film(true)
	Fx.sound("rustle", nil, 0.7)
	dress(); face(); mini()
end
function Omenya.now(): any return cur end
function Omenya.key(k: any): boolean
	if not cur then return false end
	if k == Enum.KeyCode.C or k == Enum.KeyCode.X or k == Enum.KeyCode.Backspace or k == Enum.KeyCode.ButtonB then Omenya.close()
	elseif k == Enum.KeyCode.A or k == Enum.KeyCode.Left or k == Enum.KeyCode.ButtonL1 then Omenya.step(-1)
	elseif k == Enum.KeyCode.D or k == Enum.KeyCode.Right or k == Enum.KeyCode.ButtonR1 then Omenya.step(1)
	elseif k == Enum.KeyCode.Q or k == Enum.KeyCode.ButtonL2 or k == Enum.KeyCode.ButtonR2 then Omenya.who(Omen.of[cur.id].who == "yoko" and "nanashi" or "yoko")
	elseif k == Enum.KeyCode.Return or k == Enum.KeyCode.ButtonA then Omenya.go() end
	return true
end
local hold: any = nil
pad.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then hold = i.Position end end)
UIS.InputChanged:Connect(function(i)
	if not cur then return end
	if hold and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then
		local d = i.Position.X - hold.X
		hold = i.Position
		cur.yaw += d * 0.011; cur.v, cur.idle = d * 0.011 * 60, 0
	elseif i.KeyCode == Enum.KeyCode.Thumbstick2 and math.abs(i.Position.X) > 0.15 then cur.v, cur.idle = i.Position.X * 3, 0 end
end)
UIS.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then hold = nil end end)
FxR.OnClientEvent:Connect(function(k, what, got) if k == "omen" and cur then if got then Fx.sound(what == "buy" and "kin" or "rustle", nil, 0.5) else Fx.sound("paper", nil, 0.3, 0.8) end end end)
for _, k in { "Skins", "Kzs", "KzN", "KzY", "Mat" } do me:GetAttributeChangedSignal(k):Connect(function() if cur then face() end end) end
Run:BindToRenderStep("Omenya", Enum.RenderPriority.Camera.Value + 6, function(dt)
	if not cur then return end
	dt = math.min(dt, 0.1)
	cur.idle += dt
	if not hold then cur.v += ((cur.idle > 4 and 0.3 or 0) - cur.v) * math.min(1, dt * 3); cur.yaw += cur.v * dt end
	local cam = workspace.CurrentCamera
	cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 32
	cam.CFrame = CFrame.lookAt(cur.base * (Vector3.new(0.12, 1.52, -2.15) * M), cur.base * (Vector3.new(-0.02, 1.38, 0) * M)) -- 胸から上に寄る
	cur.p:update(dt, cur.base * CFrame.Angles(0, cur.yaw, 0))
end)
return Omenya
