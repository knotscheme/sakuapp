--!strict
-- 火狐：狐の面をかぶった、火だけの狐（迎え火）。骨と動きは狐の物を借り、模型は見せずに、骨に沿って狐火の絵を伸ばす。尾は一本で、長くなびく
-- 九尾の大狐とは別の物に見せる：毛も体も無い、赤い火、白い面、一本の尾
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local M, Kz = require(Shared.Config).M, require(Shared.Kz) :: any
local Fx, Puppet = require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Puppet")) :: any
local Kitsunebi = require(script.Parent:WaitForChild("Kitsunebi")) :: any
local H = {}
local HOT, CORE = Kitsunebi.HOT, Color3.fromRGB(255, 226, 170)
local TAU = math.pi * 2
local function ease(u: number): number u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
-- 火の舌：{ 芯の骨, 芯の骨からのずれ, 先の骨, 先のずれ（右, 上, 後ろ）, 見える太さ, 長さの倍 }。長さは狐の体の寸法（大きさ 1 の時の m）
local TONGUE = {
	{ "Chest", { 0, -0.03, -0.10 }, "Tail1", { 0, 0.0, -0.01 }, 0.27, 1.25 }, -- 胴：胸が深く、腰へ細る
	{ "Spine", { 0, -0.03, -0.12 }, "Tail1", { 0, 0.02, 0.10 }, 0.22, 1.15 }, -- 腰
	{ "Chest", { 0, -0.03, 0.12 }, "Head", { 0, 0.04, 0.0 }, 0.26, 1.75 }, -- 首
	{ "Head", { 0, 0.09, -0.12 }, "Spine", { 0, 0.10, 0.05 }, 0.27, 1.05 }, -- 面の後ろから背へ流れる、たてがみの火
	{ "FUpperL", { 0, 0.06, 0.03 }, "FPawL", { 0, -0.03, 0 }, 0.10, 1.12 }, { "FUpperR", { 0, 0.06, 0.03 }, "FPawR", { 0, -0.03, 0 }, 0.10, 1.12 },
	{ "HUpperL", { 0, 0.05, 0 }, "HMetaL", { 0, 0.02, 0 }, 0.17, 1.1 }, { "HUpperR", { 0, 0.05, 0 }, "HMetaR", { 0, 0.02, 0 }, 0.17, 1.1 },
	{ "HLowerL", { 0, 0.09, 0 }, "HPawL", { 0, 0.0, 0 }, 0.10, 1.1 }, { "HLowerR", { 0, 0.09, 0 }, "HPawR", { 0, 0.0, 0 }, 0.10, 1.1 },
	{ "HMetaL", { 0, 0.05, 0 }, "HPawL", { 0, -0.03, -0.01 }, 0.07, 1.2 }, { "HMetaR", { 0, 0.05, 0 }, "HPawR", { 0, -0.03, -0.01 }, 0.07, 1.2 },
} :: { any }
local BUSHY = { { 1, 5, 0.17 }, { 2, 6, 0.24 }, { 3, 7, 0.27 }, { 4, 7, 0.20 } } -- 尾：どの節から、どの節へ、太さ
local TAIL = 7
local VIEW, SPAN, DROP = 0.62, 0.82, 0.38 -- 絵の中の、火の見える幅・芯から先までの長さ・芯の下がり（コマの大きさに対する割合）
local function mask(p: any, size: number): any
	local box = RS:WaitForChild("Models"):FindFirstChild("Kz")
	local w = Kz.kitsunemen[1]
	local src = box and box:FindFirstChild(w.m)
	if not src then return nil end
	local o = src:Clone() :: MeshPart
	local k = 0.86 * size * M -- 狐の頭より、ひと回り大きい面
	o.Size = Vector3.new(w.s[1], w.s[2], w.s[3]) * k
	o.Anchored, o.CanCollide, o.CanQuery, o.CanTouch, o.CastShadow = true, false, false, false, false
	o.Name, o.Transparency, o.Parent = "Hikitsune", 1, p.model
	return o
end
-- 狐の骨 p に、火の体を着せる。a: 濃さ（外から決める）
function H.wear(p: any, size: number): any
	local s: any = { a = 0, list = {}, tail = {}, t = math.random() * 9, spark = 0, size = size }
	for _, o in p.model:GetDescendants() do if o:IsA("BasePart") then o.Transparency = 1; o.CastShadow = false end end
	for i = 1, #TONGUE + #BUSHY do s.list[i] = Fx.pic("fx_mukae", Vector2.zero, Vector2.new(128, 512), Vector2.new(1, 1), 1.45) end
	s.men = mask(p, size)
	s.eye = Fx.pic("fx_mukae", Vector2.new(512, 512), Vector2.new(512, 512), Vector2.new(1, 1), 3.0)
	local U = size * M
	-- 芯 a から先 b へ伸びる、火の舌一つ。画面の上での傾きと長さに直す
	local function lay(q: any, a: Vector3, b: Vector3, wide: number, see: number, i: number)
		local c = workspace.CurrentCamera.CFrame
		local v = b - a
		local x, y = v:Dot(c.RightVector), v:Dot(c.UpVector)
		local flat = math.sqrt(x * x + y * y)
		local w = wide * U / VIEW * (1 + 0.06 * math.sin(s.t * 13 + i * 1.9))
		local h = math.max(flat / SPAN, w * 1.15) * (1 + 0.05 * math.sin(s.t * 9 + i * 2.7))
		local dx, dy = 0, 1
		if flat > 0.05 then dx, dy = x / flat, y / flat end
		q.i.ImageRectOffset = Vector2.new(math.floor(s.t * 14 + i * 1.7) % 4 * 128, 0)
		q.set(a + (c.RightVector * dx + c.UpVector * dy) * DROP * h, see, math.deg(math.atan2(dx, dy)))
		q.g.Size = UDim2.fromScale(w, h)
	end
	-- 毎コマ（骨を動かした後）
	function s.step(dt: number, drive: number?)
		dt = math.min(dt, 0.05); s.t += dt
		local root, hips = p:at("Head"), p:at("Hips")
		local back = hips.Position - p:at("Chest").Position
		back = back.Magnitude > 0.01 and back.Unit or Vector3.zAxis
		-- 尾：前の節を追って、遅れて付いてくる。休むと、後ろへ高く立ち上がって揺れる
		local at = p:at("Tail1").Position
		local side = back:Cross(Vector3.yAxis)
		side = side.Magnitude > 0.05 and side.Unit or Vector3.xAxis
		for i = 1, TAIL do
			local u = (i - 1) / (TAIL - 1)
			local len = 0.115 * U
			if not s.tail[i] then s.tail[i] = at + back * len * (i - 1) end
			if i == 1 then s.tail[1] = at; continue end
			local prev = s.tail[i - 1]
			local rest = (back * (1.0 - 0.35 * u) + Vector3.yAxis * (0.10 + 0.95 * u) + side * 0.55 * u * math.sin(s.t * 2.6 - i * 0.7)).Unit
			local want = prev + rest * len
			local q = s.tail[i]:Lerp(want, 1 - math.exp(-dt * (15 - 1.2 * i)))
			local d = q - prev
			s.tail[i] = prev + (d.Magnitude > 0.01 and d.Unit or rest) * len
		end
		local mid = p:at("Spine").Position
		local see = s.a * Kitsunebi.clear(mid, 0.72 * U + 3) -- カメラの近くでは、薄くする（画面をふさがない）
		for i, w in TONGUE do
			local A, B = p:at(w[1]), p:at(w[3])
			lay(s.list[i], A * (Vector3.new(w[2][1], w[2][2], w[2][3]) * U), A.Position:Lerp(B * (Vector3.new(w[4][1], w[4][2], w[4][3]) * U), w[6]), w[5], see * 0.95, i)
		end
		for i, w in BUSHY do lay(s.list[#TONGUE + i], s.tail[w[1]], s.tail[w[2]], w[3], see * 0.95, i + 20) end
		if s.men then
			s.men.CFrame = root * CFrame.new(0, 0.035 * U, -0.075 * U) * CFrame.Angles(math.rad(-6), 0, 0)
			s.men.Transparency = 1 - math.clamp(see * 1.15 - 0.15, 0, 1) -- 体の火より先に薄れる（面だけ残さない）
			local c = workspace.CurrentCamera.CFrame.Position
			local front = root.LookVector:Dot((c - root.Position).Unit)
			s.eye.set(s.men.Position + root.LookVector * 0.09 * U, see * ease((front - 0.35) / 0.4) * (0.85 + 0.15 * math.sin(s.t * 17)), 0, 0.30 * U)
		end
		s.spark -= dt * (drive or 1)
		if s.spark <= 0 and see > 0.4 then s.spark = 0.09; Fx.motes("ember", s.tail[TAIL - 1], back, 0.22 + 0.05 * size) end
	end
	function s.drop() for _, q in s.list do q.drop() end; s.eye.drop(); if s.men then s.men:Destroy() end end
	return s
end
-- 小さな火狐が一匹、from から to を駆け抜けて、火になって消える。使い回す
local pool: { any } = {}
function H.dash(from: Vector3, to: Vector3, size: number, sec: number)
	if not RS.Models:FindFirstChild("kitsune") then return end
	local v = (to - from) * Vector3.new(1, 0, 1)
	if v.Magnitude < 1 then return end
	local s: any
	for i, q in pool do if q.size == size then s = table.remove(pool, i); break end end
	if not s then local p = Puppet.new("kitsune", size); s = { p = p, size = size, fire = H.wear(p, size) } end
	s.fire.tail = {}
	local base = CFrame.lookAt(from, from + v)
	s.p:play("run", { from = 0.1, speed = v.Magnitude / M / sec / Puppet.load("kitsune", "run").speed / size, restart = true, fade = 0 })
	Kitsunebi.blaze(from, 0.45 * size, 0.36, Vector3.new(0, 0.2 * M, 0))
	task.spawn(function()
		local t, was = 0, from
		while t < sec do
			local dt = math.min(0.05, task.wait())
			t += dt
			local u = math.min(1, t / sec)
			local cf = base + v * u + Vector3.new(0, math.sin(u * math.pi) * 0.35 * M * size, 0) -- ひと跳びの、低い弧
			s.p:update(dt, cf)
			s.fire.a = ease(u / 0.10) * (1 - ease((u - 0.78) / 0.22))
			s.fire.step(dt, 2)
			if (cf.Position - was).Magnitude > 3 then local g = Vector3.new(cf.X, from.Y, cf.Z); Fx.streak(Vector3.new(was.X, from.Y + 0.2, was.Z), g + Vector3.new(0, 0.2, 0), 0.5, HOT, 0.3); was = cf.Position end
		end
		s.fire.a = 0; s.fire.step(0)
		Kitsunebi.blaze(to, 0.5 * size, 0.4, Vector3.new(0, 0.3 * M, 0)); Fx.motes("ember", to, Vector3.yAxis, 0.6)
		s.p:update(0, CFrame.new(0, -400, 0))
		if #pool < 4 then table.insert(pool, s) else s.fire.drop(); s.p:destroy() end
	end)
end
-- 噛み合わせる一撃：上と下から閉じる火の弧と、噴き上がる炎
function H.bite(to: Vector3, low: Vector3, look: Vector3, y: any, big: boolean, mine: boolean)
	local face, k = CFrame.lookAt(to, to + look).Rotation, big and 1.3 or 1
	Fx.slash(CFrame.new(to) * face, 84, 9 * k, 3.4, y.hot, 0.30, false, y.ink, y.core, y.tex); Fx.slash(CFrame.new(to) * face, -84, 9 * k, 3.4, y.core, 0.30, true, y.ink, y.core, y.tex)
	Fx.card(to, "burst", 11 * k, math.random(0, 360), y.hot, 0.24, 1.8, 3, true); Fx.impact(to, look, 1.3 * k, y.hot); Fx.motes("ember", to, Vector3.yAxis, 1.6 * k)
	for i = 1, big and 6 or 3 do local a = i / (big and 6 or 3) * TAU; local d = Vector3.new(math.cos(a), 0, math.sin(a)); Kitsunebi.blaze(low + d * 0.8 * M * k, 1.0 * k, 0.42, d * 0.5 * M, (Vector3.yAxis + d * 0.4).Unit) end
	Fx.hoop(low + Vector3.new(0, 0.2, 0), 1, 9 * k, 0.4, 0.8 * k, y.hot); Fx.dust(low, k)
	Fx.sound("cut_heavy", to, 0.8, big and 0.8 or 1.0); Fx.sound("honoo_fuku", to, 0.55, big and 0.85 or 1.2)
	if big then Fx.geyser(low, 1.1, CORE, y.hot); Fx.sound("roar_kitsune", to, 0.45, 1.3) end
	if mine then Fx.hit(big and 1.5 or 1.0) end
end
return H
