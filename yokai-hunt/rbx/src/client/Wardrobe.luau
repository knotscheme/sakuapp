--!strict
-- 着せ替え：竹の空き地に立たせて、回して眺める。刀を抜いた姿も見られる。求める・着る
local RS, Run, UIS, Players = game:GetService("ReplicatedStorage"), game:GetService("RunService"), game:GetService("UserInputService"), game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local C, Outfit = require(Shared.Config), require(Shared.Outfit)
local M = C.M
local function part(n: string): any return require(script.Parent:WaitForChild(n)) end
local Hud, Type, Fx, Puppet, Trial, Style = part("Hud"), part("Type"), part("Fx"), part("Puppet"), part("Trial"), part("Styles")
local make, px, pic = Hud.make, Hud.px, Hud.pic
local me = Players.LocalPlayer
local Act = RS:WaitForChild("Net"):WaitForChild("Act")
local Wardrobe = {}
local PAPER, INK, GOLD, DIM, WINE = Color3.fromRGB(232, 226, 212), Color3.fromRGB(12, 11, 13), Color3.fromRGB(214, 172, 96), Color3.fromRGB(168, 162, 150), Color3.fromRGB(70, 22, 18)
local UP = 2.8 -- 地面から体の中心まで（stud）
local gui = make("ScreenGui", { Name = "Wardrobe", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 2, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Hud.gui.Parent)
local pad = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 1 }, gui) -- なぞると回る
local function text(o: any): any o.size = px(o.size); o.color = o.color or PAPER; return Type.new(gui, o) end
local name = text({ size = 40, font = "b", align = 0, pos = UDim2.fromOffset(px(26), px(64)), z = 4 })
local line = text({ size = 14, align = 0, wide = px(250), lead = 1.5, pos = UDim2.fromOffset(px(30), px(120)), color = DIM, z = 4 })
local state = text({ size = 14, anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, 0, 1, -px(62)), color = GOLD, z = 4 })
local function button(s: string, at: UDim2, anchor: Vector2, w: number, h: number, go: () -> ()): any
	local o = make("TextButton", { AnchorPoint = anchor, Position = at, Size = UDim2.fromOffset(px(w), px(h)), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 3 }, gui)
	local ink = pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = INK, ImageTransparency = 0.12, ZIndex = 3 }, o)
	local t = Type.new(o, { ruby = false, size = px(16), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = PAPER, z = 4 }):set(s)
	o.Activated:Connect(go)
	return { o = o, ink = ink, t = t }
end
local cur: any = nil
local LIST = table.clone(Outfit.order)
table.insert(LIST, 1, "")
local function owned(id: string): boolean return id == "" or table.find(string.split(me:GetAttribute("Skins") or "", ","), id) ~= nil end
local wear = button("", UDim2.new(0.5, 0, 1, -px(14)), Vector2.new(0.5, 1), 190, 42, function() Wardrobe.go() end)
local sword = button("刀を抜く", UDim2.new(0.5, px(150), 1, -px(14)), Vector2.new(0.5, 1), 104, 42, function() Wardrobe.draw() end)
button("前の衣", UDim2.new(0, px(12), 1, -px(14)), Vector2.new(0, 1), 92, 40, function() Wardrobe.step(-1) end)
button("次の衣", UDim2.new(1, -px(12), 1, -px(14)), Vector2.new(1, 1), 92, 40, function() Wardrobe.step(1) end)
button("戻る", UDim2.new(1, -px(12), 0, px(14)), Vector2.new(1, 0), 92, 36, function() Wardrobe.close() end)

local function face()
	local id = cur.id
	local def = Outfit.of[id] or Outfit.plain
	local on = (me:GetAttribute("Skin") or "") == id
	name:set(def.name); line:set(def.line)
	local sell = not owned(id)
	wear.t:set(on and "着ている" or not sell and "着る" or def.pass > 0 and "求める　" .. def.robux .. " Robux" or "支度中")
	wear.t:color(on and GOLD or PAPER)
	wear.ink.ImageColor3 = not on and (not sell or def.pass > 0) and WINE or INK
	state:set(sell and "一度求めれば、ずっと着られる。強さは変わらない" or "")
end
local function dress()
	if cur.p then cur.p:destroy() end
	cur.p = Puppet.new("hero", nil, cur.id ~= "" and cur.id or nil)
	local b = me:GetAttribute("Blade") or "mumei"
	cur.p:wield(b)
	for _, l in cur.lights do (l:FindFirstChildOfClass("PointLight") :: any).Brightness = l:GetAttribute("B") * (cur.id ~= "" and 0.42 or 1) end -- 白い衣は、強い灯で模様が飛ぶ
	cur.p:play(cur.out and Style[b].guard or "idle", { fade = 0, restart = true })
end
function Wardrobe.step(n: number)
	if not cur then return end
	local i = table.find(LIST, cur.id) or 1
	cur.id = LIST[(i - 1 + n) % #LIST + 1]
	Fx.sound("rustle", nil, 0.7)
	dress(); face()
end
function Wardrobe.draw()
	if not cur then return end
	cur.out = not cur.out
	sword.t:set(cur.out and "刀を納める" or "刀を抜く")
	Fx.sound(cur.out and "draw" or "sheathe", nil, 0.7)
	cur.p:play(cur.out and "draw" or "sheathe", { fade = 0.15, restart = true })
	cur.next = cur.out and Style[cur.p.blade or "mumei"].guard or "idle"
end
function Wardrobe.go()
	if not cur then return end
	local id = cur.id
	if owned(id) then if (me:GetAttribute("Skin") or "") ~= id then Fx.sound("rustle", nil, 0.9); Act:FireServer("equip", "skin", id) end
	elseif Outfit.of[id].pass > 0 then Act:FireServer("equip", "buy", id) end
end
function Wardrobe.close()
	local c = cur
	if not c then return end
	cur = nil
	c.p:destroy()
	for _, l in c.lights do l:Destroy() end
	gui.Enabled, Hud.gui.Enabled, Trial.on = false, true, false
	Hud.film(false)
	c.done()
end
function Wardrobe.open(done: () -> ())
	if cur or Trial.on or not Trial.stage then return end
	local base = Trial.stage()
	cur = { id = me:GetAttribute("Skin") or "", base = base, done = done, yaw = 0.35, v = 0, lights = {}, out = false, idle = 0 }
	for _, l in { { -2.6, 2.4, 2.6, Color3.fromRGB(255, 214, 170), 1.7, 20 }, { 2.8, 1.6, 2.2, Color3.fromRGB(255, 176, 108), 1.3, 18 }, { 0.6, 2.8, -2.8, Color3.fromRGB(150, 196, 226), 2.2, 20 } } do
		local s = Fx.spot(base * (Vector3.new(l[1], l[2], -l[3]) * M))
		local g = Instance.new("PointLight")
		g.Color, g.Brightness, g.Range, g.Shadows, g.Parent = l[4], l[5], l[6], false, s
		s:SetAttribute("B", l[5])
		table.insert(cur.lights, s)
	end
	Trial.on = true
	Hud.gui.Enabled, gui.Enabled = false, true
	Hud.film(true)
	sword.t:set("刀を抜く")
	Fx.sound("rustle", nil, 0.7)
	dress(); face()
end
function Wardrobe.now(): any return cur end
function Wardrobe.key(k: any): boolean
	if not cur then return false end
	if k == Enum.KeyCode.C or k == Enum.KeyCode.X or k == Enum.KeyCode.Backspace or k == Enum.KeyCode.ButtonB then Wardrobe.close()
	elseif k == Enum.KeyCode.A or k == Enum.KeyCode.Left or k == Enum.KeyCode.ButtonL1 then Wardrobe.step(-1)
	elseif k == Enum.KeyCode.D or k == Enum.KeyCode.Right or k == Enum.KeyCode.ButtonR1 then Wardrobe.step(1)
	elseif k == Enum.KeyCode.F or k == Enum.KeyCode.ButtonY then Wardrobe.draw()
	elseif k == Enum.KeyCode.Return or k == Enum.KeyCode.ButtonA then Wardrobe.go() end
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
for _, k in { "Skin", "Skins" } do me:GetAttributeChangedSignal(k):Connect(function() if cur then face() end end) end
Run:BindToRenderStep("Wardrobe", Enum.RenderPriority.Camera.Value + 6, function(dt)
	if not cur then return end
	dt = math.min(dt, 0.1)
	cur.idle += dt
	if not hold then cur.v += ((cur.idle > 2.5 and 0.35 or 0) - cur.v) * math.min(1, dt * 3); cur.yaw += cur.v * dt end -- 手を離して少し経つと、ゆっくり回る
	if cur.next and cur.p:done() then cur.p:play(cur.next, { fade = 0.25 }); cur.next = nil end
	-- カメラを先に決める。後だと、尾や狐火が「遠くにいる」と見て消える。床ごと回すと布が振り回されるので、体の向きだけを回す
	local far = cur.base * (Vector3.new(0.35, 1.15, -4.1) * M)
	local cam = workspace.CurrentCamera
	cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 36
	cam.CFrame = CFrame.lookAt(far, cur.base * (Vector3.new(0, 0.93, 0) * M))
	cur.p:update(dt, cur.base * CFrame.Angles(0, math.pi + cur.yaw, 0))
end)
return Wardrobe
