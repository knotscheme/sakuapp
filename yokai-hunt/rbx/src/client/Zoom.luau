--!strict
-- 視点の寄り引き。スマホは指二本でつまむ、大きな画面はホイール（I / O でも）。寄り切ると一人称になる
local UIS = game:GetService("UserInputService")
local Zoom = { want = 1, now = 1, first = false } -- 1 = いつもの距離
local FAR, SNAP = 1.55, 0.32
function Zoom.add(d: number)
	local w = Zoom.want + d
	if Zoom.want <= 0 then Zoom.want = d > 0 and SNAP + 0.06 or 0 -- 一人称から出る
	else Zoom.want = w < SNAP and 0 or math.min(FAR, w) end
end
UIS.InputChanged:Connect(function(i, used) if not used and i.UserInputType == Enum.UserInputType.MouseWheel then Zoom.add(-i.Position.Z * 0.14) end end)
UIS.InputBegan:Connect(function(i, used)
	if used then return end
	if i.KeyCode == Enum.KeyCode.I then Zoom.add(-0.2) elseif i.KeyCode == Enum.KeyCode.O then Zoom.add(0.2)
	elseif i.KeyCode == Enum.KeyCode.ButtonR3 then Zoom.want = Zoom.want <= 0 and 1 or 0 end
end)
-- pull: 奥義など、体を見せたい間は一人称から引く
function Zoom.step(dt: number, pull: boolean?): number
	local to = pull and math.max(Zoom.want, 1) or Zoom.want
	Zoom.now += (to - Zoom.now) * (1 - math.exp(-dt * 12))
	if to == 0 and Zoom.now < 0.02 then Zoom.now = 0 end
	Zoom.first = Zoom.now < 0.13
	return Zoom.now
end
-- 自分の体を隠す（一人称で、体の内側が見えないように）。刀と腕を振る間は、その軌跡だけが見える
local hid: { [Instance]: string } = {}
function Zoom.body(model: Instance?)
	local key = model and tostring(Zoom.first) .. #model:GetChildren() -- 刀を替えた時も、隠し直す
	if not model or hid[model] == key then return end
	hid[model] = key :: string
	for _, p in model:GetDescendants() do if p:IsA("BasePart") then (p :: any).LocalTransparencyModifier = Zoom.first and 1 or 0 end end
end
return Zoom
