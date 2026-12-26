--!strict
-- 九つ火：太刀ごとに背に灯る狐火。九つそろうと、いちばん近い敵へ飛ぶ（数はサーバーが数える。ここは姿だけ）
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local M, img = require(Shared.Config).M, require(Shared.Assets).img :: any
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local Fires = {}
local HOT, CORE = Color3.fromRGB(120, 226, 240), Color3.fromRGB(226, 252, 255)
local live: { [any]: any } = {}
local function ease(u: number): number u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function make(): any
	local o = Fx.spot(Vector3.zero)
	local g = Instance.new("BillboardGui")
	g.Size, g.LightInfluence, g.Brightness, g.MaxDistance = UDim2.fromScale(1, 1), 0, 1.6, 150
	local m = Instance.new("ImageLabel")
	m.BackgroundTransparency, m.Size, m.Image, m.ImageRectSize = 1, UDim2.fromScale(1, 1), "rbxassetid://" .. tostring(img.fx_foxfire or 0), Vector2.new(256, 256)
	m.Parent, g.Parent = g, o
	return { o = o, g = g, m = m, t = 0, seed = math.random() * 9 }
end
local function draw(f: any, p: Vector3, z: number, see: number)
	f.o.Position = p
	f.g.Size = UDim2.fromScale(z, z)
	local n = math.floor(f.t * 15 + f.seed * 5) % 16
	f.m.ImageRectOffset, f.m.ImageTransparency = Vector2.new(n % 4 * 256, n // 4 * 256), 1 - see
end
-- i 番目の火の置き場。背の後ろに、尾を広げたような扇
local function seat(root: CFrame, chest: Vector3, i: number, t: number): Vector3
	local a = math.rad((i - 5) * 25)
	local r = (0.98 + 0.05 * math.sin(t * 1.9 + i * 1.3)) * M
	return chest + root.RightVector * math.sin(a) * r + Vector3.yAxis * (math.cos(a) * r + 0.05 * M * math.sin(t * 2.3 + i)) - root.LookVector * 0.42 * M
end
-- 毎コマ。n: いま灯っている数
function Fires.step(key: any, root: CFrame, chest: Vector3, n: number, dt: number)
	local a = live[key]
	if not a then
		if n <= 0 then return end
		a = { list = {}, t = 0 }
		live[key] = a
	end
	a.t += dt
	while #a.list < n do
		local f = make()
		table.insert(a.list, f)
		local p = seat(root, chest, #a.list, a.t)
		Fx.card(p, "glint", 2.4, math.random(0, 90), CORE, 0.22, 1.5, 2, true)
		if #a.list % 3 == 0 then Fx.sound("suzu" .. math.random(1, 3), root.Position, 0.16, 1.2 + #a.list * 0.03) end
	end
	while #a.list > n do local f = table.remove(a.list); f.o:Destroy() end
	for i, f in a.list do
		f.t += dt
		local want = seat(root, chest, i, a.t)
		f.x = f.x and (f.x - want).Magnitude < 14 and f.x:Lerp(want, 1 - math.exp(-dt * 11)) or want -- 少し遅れて付いてくる
		draw(f, f.x, 1.0 * (0.4 + 0.6 * ease(f.t / 0.16)) * (1 + 0.35 * math.max(0, 1 - f.t / 0.25)), 0.88 * ease(f.t / 0.1))
	end
	if n <= 0 then live[key] = nil end
end
-- 灯っている火が、次々に to へ飛ぶ。each: 一つ当たるたび
function Fires.fly(from: CFrame, chest: Vector3, to: Vector3, n: number, sec: number, each: ((number, Vector3) -> ())?)
	for i = 1, n do
		local f = make()
		local a = seat(from, chest, n == 9 and i or math.random(1, 9), 0)
		draw(f, a, 1, 0)
		local side = (a - chest) * 1.5 + Vector3.new(0, 2.5, 0)
		task.delay((i - 1) * 0.028, function()
			local t, was = 0, a
			while t < sec do
				local dt = math.min(0.05, task.wait())
				t += dt; f.t += dt
				local u = math.min(1, t / sec)
				local k = u * u
				local p = a:Lerp(to, k) + side * math.sin(u * math.pi) * (1 - k * 0.6)
				draw(f, p, 1.1 + 0.9 * u, 0.95)
				if (p - was).Magnitude > 0.4 then Fx.streak(was, p, 0.34, HOT, 0.2) end
				was = p
			end
			f.o:Destroy()
			if each then each(i, to) end
		end)
	end
end
-- 狐が尾の先から放つ火。from: それぞれの出どころ, z: 火の大きさ
function Fires.shoot(from: { Vector3 }, to: Vector3, sec: number, z: number, each: ((number, Vector3) -> ())?)
	for i, a in from do
		local f = make()
		draw(f, a, z, 0)
		local spread = Vector3.new(math.random(-10, 10) / 10, math.random(-6, 10) / 10, math.random(-10, 10) / 10) * z * 0.35
		task.delay((i - 1) * 0.022, function()
			local t, was = 0, a
			while t < sec do
				local dt = math.min(0.05, task.wait())
				t += dt; f.t += dt
				local u = math.min(1, t / sec)
				local p = a:Lerp(to + spread, u * u) + Vector3.new(0, math.sin(u * math.pi) * z * 1.1, 0)
				draw(f, p, z, 0.95)
				if (p - was).Magnitude > 0.4 then Fx.streak(was, p, 0.3 * z, HOT, 0.2) end
				was = p
			end
			f.o:Destroy()
			if each then each(i, to + spread) end
		end)
	end
end
function Fires.drop(key: any) local a = live[key]; if a then for _, f in a.list do f.o:Destroy() end; live[key] = nil end end
function Fires.count(key: any): number return live[key] and #live[key].list or 0 end -- 検査用
return Fires
