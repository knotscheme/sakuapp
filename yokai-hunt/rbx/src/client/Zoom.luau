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
-- 屏風や柱が、狩人や相手との間に入ったら、透かす。ひと続きの壁や天井（大きい物）はそのまま
local near: { any }, faded: { [any]: number }, looked, lamp = {}, {}, -9, nil :: any
local function between(p: any, a: Vector3, b: Vector3): boolean
	local u, v = p.CFrame:PointToObjectSpace(a), p.CFrame:PointToObjectSpace(b)
	local d, h = v - u, p.Size / 2 + Vector3.new(0.7, 0.3, 0.7)
	local t0, t1 = 0, 1
	for _, k in { "X", "Y", "Z" } do
		local o, w, e = (u :: any)[k], (d :: any)[k], (h :: any)[k]
		if math.abs(w) < 1e-4 then if math.abs(o) > e then return false end continue end
		local q, r = (-e - o) / w, (e - o) / w
		if q > r then q, r = r, q end
		t0, t1 = math.max(t0, q), math.min(t1, r)
		if t0 > t1 then return false end
	end
	return true
end
function Zoom.see(dt: number, map: Instance?, eye: Vector3, body: Vector3, foe: Vector3?)
	if not map then return end
	if os.clock() - looked > 0.4 then -- 近くの物だけを、時々数え直す
		looked = os.clock()
		table.clear(near)
		for _, p in map:GetDescendants() do
			if not p:IsA("MeshPart") then continue end
			local s, c = p.Size, p.Position
			if math.max(s.X, s.Z) > 46 or c.Y + s.Y / 2 < body.Y or s.Y < 2 or (c - body).Magnitude > 75 + math.max(s.X, s.Z) then continue end
			local v = p.CFrame:PointToObjectSpace(body)
			if math.abs(v.X) < s.X / 2 and math.abs(v.Z) < s.Z / 2 and math.min(s.X, s.Z) > 6 then continue end -- いま居る部屋や家そのもの
			table.insert(near, p)
		end
	end
	local want: { [any]: boolean } = {}
	for _, p in near do
		if between(p, eye, body) or foe and between(p, eye, foe) then want[p] = true; faded[p] = faded[p] or 0 end
	end
	for p, v in faded do
		v += ((want[p] and 0.88 or 0) - v) * math.min(1, dt * (want[p] and 14 or 5))
		if not want[p] and v < 0.02 then v = 0 end
		p.LocalTransparencyModifier = v
		faded[p] = v > 0 and v or want[p] and 0 or nil
	end
end
-- 大物の顔と胸を照らす灯り。天井の高い暗がりでも、上半身が見える
function Zoom.lamp(dt: number, eye: Vector3, top: Vector3?, size: number)
	if not lamp then
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size, p.Parent = true, false, false, false, 1, Vector3.one, workspace
		lamp = Instance.new("PointLight")
		lamp.Color, lamp.Brightness, lamp.Shadows, lamp.Parent = Color3.fromRGB(255, 224, 196), 0, false, p
	end
	if top then
		local v = Vector3.new(eye.X - top.X, 0, eye.Z - top.Z)
		local at = top + (v.Magnitude > 0.1 and v.Unit or Vector3.zero) * math.min(v.Magnitude * 0.6, 4 + 4 * size) + Vector3.new(0, 1.5, 0)
		lamp.Parent.Position = lamp.Brightness < 0.05 and at or lamp.Parent.Position:Lerp(at, math.min(1, dt * 6))
		lamp.Range = math.min(60, 16 + 11 * size)
	end
	lamp.Brightness += ((top and 1.5 or 0) - lamp.Brightness) * math.min(1, dt * 3)
end
return Zoom
