--!strict
-- 助け舟の見せ方：次に調べる所へ光の柱を立て、足元に矢印を出す。長く止まっていたら「綴に頼む」の札を出す
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C, Stage, T = require(Shared.Config), require(Shared.Stage) :: any, require(Shared:WaitForChild("Tasuke")) :: any
local Hud, Type, Fx, Way = require(script.Parent:WaitForChild("Hud")) :: any, require(script.Parent:WaitForChild("Type")) :: any, require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Way")) :: any
local State, Act = RS:WaitForChild("State"), RS:WaitForChild("Net"):WaitForChild("Act")
local make, px, pic = Hud.make, Hud.px, Hud.pic
local M, GOLD = C.M, Color3.fromRGB(236, 196, 116)
local U = { on = false }
local glow = make("Part", { Name = "Tasuke", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Color = GOLD, Transparency = 1, Size = Vector3.new(2.6, 0.34, 0.34) * M }, workspace)
local lamp = make("PointLight", { Color = Color3.fromRGB(255, 214, 140), Range = 15, Brightness = 2.6, Enabled = false }, glow)
-- 帳面や札を開いていても押せるよう、いちばん手前に置く
local gui = make("ScreenGui", { Name = "Tasuke", ScreenInsets = Enum.ScreenInsets.None, ResetOnSpawn = false, DisplayOrder = 7, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Hud.gui.Parent)
local TOP, LOW = UDim2.new(Hud.touch and 0.56 or 0.5, 0, 0, Hud.touch and px(57) + 16 or px(83)), UDim2.new(0.5, 0, 1, -px(44)) -- 目当ての帯の下。帳面や札を開いている時は、画面の下の端
local b = make("TextButton", { Name = "Tanomu", AnchorPoint = Vector2.new(0.5, 0), Position = TOP, Size = UDim2.fromOffset(px(176), px(38)), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, gui)
pic("band", { Size = UDim2.fromScale(1, 1), ImageColor3 = Color3.fromRGB(132, 34, 24), ImageTransparency = 0.05 }, b)
local word = Type.new(b, { ruby = false, size = px(17), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = Color3.fromRGB(246, 236, 214), z = 3 })
word:set((Hud.touch and "" or "T　") .. "綴に頼む")
function U.ask()
	if not gui.Enabled then return end
	gui.Enabled = false
	Fx.sound("bell", nil, 0.5, 1.2)
	if Hud.note then Hud.press.look(true) end -- 開いている札を閉じてから、進めてもらう
	Act:FireServer("tasuke")
	Hud.tip("綴が、道を書き足してくれる"); task.delay(3, function() Hud.tip("") end)
end
b.Activated:Connect(U.ask)
game:GetService("UserInputService").InputBegan:Connect(function(i, used) if not used and i.KeyCode == Enum.KeyCode.T then U.ask() end end)
function U.hide() glow.Transparency, lamp.Enabled, gui.Enabled, U.on = 1, false, false, false end
-- calm: 敵がいない。返り値: 矢印の行き先
function U.step(x: number, y: number, step: string, calm: boolean): { number }?
	local v = State:GetAttribute("Tasuke") or 0
	if v == 4 and Hud.choosing() then Hud.menu(nil) end -- 綴が解いた問いの選択の札を、残さない
	local q = calm and v > 0 and T.next(step, function(k: string): any return State:GetAttribute(k) end, y) or nil
	if not q then U.hide() return nil end
	local lx, ly = q.lx or q.x, q.ly or q.y
	local near = (lx - x) ^ 2 + (ly - y) ^ 2 < 2.2
	U.on = true
	glow.CFrame = CFrame.new(-lx * M, ((Stage.n > 1 and Stage.h(ly) or 0) + 1.6) * M, ly * M) * CFrame.Angles(0, 0, math.pi / 2)
	glow.Transparency = near and 0.9 or 0.62 + 0.12 * math.sin(os.clock() * 3)
	lamp.Enabled = true
	b.Position = (Hud.note or Hud.kagi) and LOW or TOP
	gui.Enabled = v == 3 and Stage.n ~= Stage.jo and (not Hud.choosing() or Hud.note == true or Hud.kagi == true) and not Hud.reading() and not Hud.talking()
	if not near then Way.ask() end
	return { lx, ly }
end
return U
