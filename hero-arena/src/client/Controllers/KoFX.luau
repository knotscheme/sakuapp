--!strict
-- ショップの KO演出（紙ふぶき・桜・スライム・氷・ブラックホール・虹ダイヤ）
--  * たたかう 人より ずっと 奥（z = BACK）に 出す。キャラや ％ には けっして かぶらない
--  * 1.6秒ほどで きえる。big = false（かんけいない 人の 画面）は 数を 半分に
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")

local KoFX = {}
KoFX.BACK = -11

local V, CN, A = Vector3.new, CFrame.new, CFrame.Angles
local NEON = Enum.Material.Neon
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local rnd = math.random
local function r1(): number
	return rnd() * 2 - 1
end

local live: { any } = {}
local loop: RBXScriptConnection? = nil

-- 飛ぶ もの。o = { p, off, at, v, g, drag, rot, spin, life, wait, size, sway, grow }
local function step(dt: number)
	dt = math.min(dt, 0.05)
	for i = #live, 1, -1 do
		local o = live[i]
		o.t += dt
		if o.t >= o.life or not o.p.Parent then
			o.p:Destroy()
			live[i] = live[#live]
			live[#live] = nil
		elseif o.t > 0 then
			o.v = o.v * math.max(0, 1 - o.drag * dt) + V(0, -o.g * dt, 0)
			o.at += o.v * dt
			local sw = o.sway > 0 and V(math.sin(o.t * 7 + o.ph) * o.sway, 0, 0) or Vector3.zero
			o.p.CFrame = CN(o.at + sw) * (o.rot * A(o.spin.X * o.t, o.spin.Y * o.t, o.spin.Z * o.t))
			local k = o.t / o.life
			local s = math.min(1, o.t / 0.08) * (k > 0.72 and 1 - (k - 0.72) / 0.28 or 1)
			o.p.Size = o.size * math.max(0.02, s)
		end
	end
	if #live == 0 and loop then
		loop:Disconnect()
		loop = nil
	end
end

local function fly(p: BasePart, at: Vector3, v: Vector3, o: { [string]: any })
	p.CFrame = CN(at)
	table.insert(live, {
		p = p, at = at, v = v, t = -(o.wait or 0), ph = rnd() * 6, size = p.Size,
		g = o.g or 60, drag = o.drag or 0.6, life = o.life or 1.3, sway = o.sway or 0,
		rot = o.rot or A(rnd() * 6, rnd() * 6, rnd() * 6), spin = o.spin or V(r1(), r1(), r1()) * 7,
	})
	p.Size = V(0.05, 0.05, 0.05)
	if not loop then
		loop = RunService.Heartbeat:Connect(step)
	end
end

local function part(fx: any, size: Vector3, cf: CFrame, col: Color3, shape: Enum.PartType?, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = mat or NEON
	p.Size, p.CFrame, p.Color = size, cf, col
	if shape then
		p.Shape = shape
	end
	p.Parent = fx.folder
	return p
end

local function mesh(fx: any, set: string, name: string, k: number, cf: CFrame): BasePart
	local all = Shared:FindFirstChild(set)
	local g = all and all:FindFirstChildWhichIsA("Folder")
	local t = g and g:FindFirstChild(name)
	if not (t and t:IsA("MeshPart")) then
		return part(fx, V(k, k, k), cf, Color3.new(1, 1, 1))
	end
	local p = t:Clone() :: BasePart
	p.Anchored = true
	p.CastShadow = false
	p.Size *= k
	p.CFrame = cf
	p.Parent = fx.folder
	return p
end

local function tw(p: Instance, t: number, goal: { [string]: any }, st: Enum.EasingStyle?, d: Enum.EasingDirection?, wait: number?)
	local x = TweenService:Create(p, TweenInfo.new(t, st or Enum.EasingStyle.Quad, d or Enum.EasingDirection.Out), goal)
	if wait and wait > 0 then
		task.delay(wait, x.Play, x) -- DelayTime だと まえの 動きを すぐ 止めて しまう
	else
		x:Play()
	end
end
local function gone(p: Instance, t: number)
	task.delay(t, p.Destroy, p)
end

-- 光の わ（ふちだけ。まん中は すけて 見える）
local function ring(fx: any, c: Vector3, r0: number, r1_: number, w: number, col: Color3, t: number)
	local N = 28
	for i = 1, N do
		local a = i / N * math.pi * 2
		local dir = V(math.cos(a), math.sin(a), 0)
		local s = part(fx, V(w, r0 * 0.24, 0.2), CN(c + dir * r0) * A(0, 0, a), col)
		tw(s, t, { CFrame = CN(c + dir * r1_) * A(0, 0, a), Size = V(0.04, r1_ * 0.24, 0.1), Transparency = 1 })
		gone(s, t + 0.05)
	end
end

local CONF = { rgb(255, 82, 96), rgb(255, 206, 60), rgb(80, 190, 255), rgb(130, 240, 110), rgb(200, 110, 255), rgb(255, 255, 255) }

local FX: { [string]: (any, Vector3, number) -> () } = {}

-- 紙ふぶき：左右の クラッカーが ポンッ、紙と テープが まう
FX.confetti = function(fx, c, n)
	for _, s in { -1, 1 } do
		local g = c + V(s * 13, -7, 0)
		local lean = A(0, 0, math.rad(s * 24))
		local cr = mesh(fx, "KoMeshes", "Cracker", 0.3, CN(g) * lean)
		local full = cr.Size * 9
		tw(cr, 0.16, { Size = full }, Enum.EasingStyle.Back)
		tw(cr, 0.07, { CFrame = CN(g) * lean * CN(0, -1.6, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0.2)
		tw(cr, 0.3, { CFrame = CN(g) * lean, Size = full * 0.05 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 1.0)
		gone(cr, 1.32)
		task.delay(0.2, function()
			local mouth = (CN(g) * lean * CN(0, 3, 0)).Position
			ring(fx, mouth, 0.6, 4.5, 0.8, rgb(255, 240, 170), 0.3)
			for i = 1, math.floor(38 * n) do
				local a = math.rad(90 + s * 24 + r1() * 24)
				local sp = 34 + rnd() * 44
				fly(part(fx, V(1.1, 1.6, 0.08), CN(mouth), CONF[i % #CONF + 1], nil, Enum.Material.SmoothPlastic), mouth + V(0, 0, r1() * 2), V(math.cos(a), math.sin(a), 0) * sp, { g = 26, drag = 2.3, life = 1.35 + rnd() * 0.45, sway = 0.8, spin = V(6 + rnd() * 6, r1() * 5, r1() * 3) })
			end
			for i = 1, math.floor(3 * n + 0.5) do -- テープ：同じ 道を すこしずつ おくれて 飛ぶ
				local a = math.rad(90 + s * 22 + r1() * 16)
				local v, col, ph = V(math.cos(a), math.sin(a), 0) * (56 + rnd() * 20), CONF[(i + s) % 5 + 1], rnd() * 6
				for k = 0, 9 do
					local q = part(fx, V(0.5, 0.95, 0.12), CN(mouth), col, nil, Enum.Material.SmoothPlastic)
					fly(q, mouth, v, { wait = k * 0.022, g = 40, drag = 1.6, life = 1.3, sway = 0, rot = A(0, 0, ph + k * 0.75), spin = V(0, 0, 5) })
				end
			end
		end)
	end
	task.delay(0.2, function()
		fx:play("boom", 1.7, 0.7)
		fx:play("cheer", 1.1, 0.7)
	end)
end

-- 桜吹雪：大きな 桜が さいて、花びらが まう（コインの 形は 本物と まちがえるので つかわない）
local SAKURA = { rgb(255, 170, 205), rgb(255, 205, 225), rgb(255, 236, 244), rgb(246, 128, 176) }
FX.sakura = function(fx, c, n)
	local at = c + V(0, 1, 0)
	local ps = {}
	for i = 1, 5 do
		local p = mesh(fx, "KoMeshes", "Drop", 1, CN(at))
		p.TextureID = ""
		p.Material = Enum.Material.SmoothPlastic
		p.Color = SAKURA[1]
		ps[i] = { p = p, a = i / 5 * math.pi * 2, z = p.Size.Y }
		local q = part(fx, V(0.1, 0.1, 0.1), CN(at), SAKURA[4])
		ps[i + 5] = { p = q, a = ps[i].a, line = true }
	end
	local core = part(fx, V(0.2, 0.2, 0.2), CN(at), rgb(255, 226, 120), Enum.PartType.Ball)
	local v = Instance.new("NumberValue")
	v.Changed:Connect(function(u)
		local k = math.min(1, u * 2.2)
		k = 1 + 2.2 * (k - 1) ^ 3 + 1.2 * (k - 1) ^ 2 -- ぽんっと さく
		k = math.max(0.03, k)
		core.Size = V(1, 1, 1) * 2.4 * k
		for _, o in ps do
			local cf = CN(at) * A(0, 0, o.a + u * 1.3)
			if o.line then
				o.p.Size = V(0.35 * k, 3.4 * k, 0.2)
				o.p.CFrame = cf * CN(0, 2.9 * k, 0.55)
			else
				o.p.Size = V(6.2 * k, 7.6 * k, 0.8)
				o.p.CFrame = cf * CN(0, 4 * k, 0) * A(0, 0, math.pi) -- とがった ほうを まん中へ
			end
		end
	end)
	tw(v, 0.6, { Value = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	fx:play("charge", 1.7, 0.7)
	task.delay(0.62, function()
		v:Destroy()
		core:Destroy()
		for _, o in ps do
			o.p:Destroy()
		end
		ring(fx, at, 4, 17, 0.8, SAKURA[1], 0.5)
		ring(fx, at, 2, 10, 0.4, SAKURA[3], 0.4)
		for i = 1, math.floor(52 * n) do
			local a = rnd() * math.pi * 2
			local p = mesh(fx, "KoMeshes", "Drop", 1, CN(at))
			local k = 0.9 + rnd() * 0.7
			p.TextureID = ""
			p.Material = Enum.Material.SmoothPlastic
			p.Color = SAKURA[i % 4 + 1]
			p.Size = V(1.7, 2.2, 0.2) * k
			fly(p, at + V(math.cos(a), math.sin(a), 0) * 3, V(math.cos(a), math.sin(a) + 0.35, 0) * (18 + rnd() * 34) + V(8, 0, 0), { g = 13, drag = 2.1, life = 1.15 + rnd() * 0.45, sway = 1.1, spin = V(r1() * 5, r1() * 5, r1() * 4) })
		end
		fx:play("boom", 1.8, 0.7)
		fx:play("cheer", 1.3, 0.6)
	end)
end

-- スライム スプラッシュ：ふくらんで べちゃっ！ たれて おちる
FX.goo = function(fx, c, n)
	local ball = part(fx, V(1, 1, 1), CN(c), rgb(96, 214, 60), Enum.PartType.Ball, Enum.Material.SmoothPlastic)
	ball.Reflectance = 0.08
	tw(ball, 0.34, { Size = V(8.5, 8.5, 8.5) }, Enum.EasingStyle.Back)
	fx:play("punchSwing", 0.7, 0.9)
	task.delay(0.36, function()
		ball:Destroy()
		local turn = A(0, 0, rnd() * 6)
		local s = mesh(fx, "KoMeshes", "Splat", 4, CN(c) * turn)
		local full = V(s.Size.X, s.Size.Y, s.Size.Z * 0.5) * 2.7
		tw(s, 0.13, { Size = full }, Enum.EasingStyle.Back)
		tw(s, 0.55, { CFrame = CN(c - V(0, 5, 0)) * turn, Size = full * 0.05 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.75)
		gone(s, 1.32)
		for i = 1, 6 do -- たれる しずく
			local x = -11 + i * 3.2 + r1()
			local at = c + V(x, -4 - rnd() * 3, 0.4)
			local d = mesh(fx, "KoMeshes", "Drop", 1.1 + rnd() * 0.7, CN(at))
			local z = d.Size
			d.Size = z * 0.05
			tw(d, 0.25, { Size = z }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0.15 + i % 3 * 0.1)
			tw(d, 0.65, { CFrame = CN(at - V(0, 13 + rnd() * 4, 0)), Size = V(z.X * 0.6, z.Y * 1.7, z.Z * 0.6) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.4 + i % 3 * 0.1)
			gone(d, 1.36)
		end
		for i = 1, math.floor(26 * n) do
			local a = rnd() * math.pi * 2
			local v = V(math.cos(a), math.sin(a) * 0.9 + 0.25, 0) * (28 + rnd() * 32)
			local k = 0.5 + rnd() * 0.9
			fly(mesh(fx, "KoMeshes", "Drop", k, CN(c)), c, v, { g = 70, drag = 0.5, life = 0.95 + rnd() * 0.3, rot = A(0, 0, math.atan2(v.Y, v.X) + math.pi / 2), spin = V(0, 0, v.X > 0 and -2.4 or 2.4) })
		end
		ring(fx, c, 5, 13, 0.7, rgb(190, 255, 110), 0.4)
		fx:play("boom", 0.7, 0.8)
		fx:play("punchSwing", 0.5, 1)
	end)
end

-- アイス クリスタル：巨大な 結晶が さいて、くだけて きらめく
FX.ice = function(fx, c, n)
	local flake = mesh(fx, "KoMeshes", "Flake_N", 0.8, CN(c - V(0, 0, 1)))
	local fz = flake.Size
	flake.Color = rgb(150, 220, 255)
	tw(flake, 0.35, { Size = fz * 13, CFrame = CN(c - V(0, 0, 1)) * A(0, 0, 1.1) }, Enum.EasingStyle.Back)
	tw(flake, 0.6, { Transparency = 1, CFrame = CN(c - V(0, 0, 1)) * A(0, 0, 1.5) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0.62)
	gone(flake, 1.24)
	fx:play("claw", 1.5, 0.8)
	local cs = {}
	for i = 1, 8 do
		local a = math.pi / 4 * i + 0.2
		local l = i % 2 == 0 and 3.3 or 2.3
		for _, nm in { "Crystal", "Crystal_N" } do
			local base = CN(c) * A(0, 0, a - math.pi / 2)
			local p = mesh(fx, "KoMeshes", nm, l, base)
			local z = p.Size
			if nm == "Crystal" then
				p.Reflectance = 0.1
			end
			p.Size = z * 0.05
			local w = 0.1 + i * 0.022
			tw(p, 0.2, { Size = z, CFrame = base * CN(0, z.Y / 2 + 0.6, 0) * A(0, i, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, w)
			table.insert(cs, p)
		end
	end
	task.delay(0.68, function()
		for _, p in cs do
			p:Destroy()
		end
		ring(fx, c, 5, 17, 0.9, rgb(190, 240, 255), 0.45)
		for i = 1, math.floor(22 * n) do
			local a = rnd() * math.pi * 2
			local d = V(math.cos(a), math.sin(a), 0)
			fly(mesh(fx, "KoMeshes", "Crystal", 0.5 + rnd() * 0.75, CN(c)), c + d * 4, d * (24 + rnd() * 30) + V(0, 8, 0), { g = 46, drag = 1, life = 0.9 + rnd() * 0.3 })
		end
		for _ = 1, math.floor(10 * n) do
			local a = rnd() * math.pi * 2
			local q = mesh(fx, "KoMeshes", "Flake_N", 0.8 + rnd() * 0.7, CN(c))
			q.Color = rgb(215, 245, 255)
			fly(q, c, V(math.cos(a), math.sin(a) + 0.4, 0) * (14 + rnd() * 18), { g = 9, drag = 1.6, life = 1.1, sway = 0.6, rot = A(0, r1() * 0.5, 0), spin = V(0, 0, r1() * 3) })
		end
		fx:play("claw", 1.9, 0.9)
		fx:play("boom", 1.8, 0.7)
	end)
end

-- ブラックホール：うずが すべてを すいこみ、光って はじける
FX.hole = function(fx, c, n)
	local core = part(fx, V(0.6, 0.6, 0.6), CN(c), rgb(8, 3, 18), Enum.PartType.Ball, Enum.Material.SmoothPlastic)
	tw(core, 0.3, { Size = V(8, 8, 8) }, Enum.EasingStyle.Back)
	tw(core, 0.16, { Size = V(0.3, 0.3, 0.3) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.86)
	gone(core, 1.03)
	fx:play("charge", 0.6, 0.9)
	for i, col in { rgb(176, 92, 255), rgb(90, 200, 255) } do
		local s = mesh(fx, "KoMeshes", "Swirl_N", 0.6, CN(c))
		s.Color = col
		local z = s.Size / 0.6
		local v = Instance.new("NumberValue")
		v.Changed:Connect(function(u)
			local k = u < 0.3 and u / 0.3 or (u > 0.84 and math.max(0.03, 1 - (u - 0.84) / 0.16) or 1)
			s.Size = V(z.X, z.Y, 1) * (k * (i == 1 and 8.6 or 6.4)) * V(1, 1, 0) + V(0, 0, 0.25)
			s.CFrame = CN(c - V(0, 0, i * 0.4)) * A(math.rad(-34), math.rad(i == 1 and 10 or -14), 0) * A(0, 0, u * (i == 1 and 9 or 13) + i)
		end)
		tw(v, 1.02, { Value = 1 }, Enum.EasingStyle.Linear)
		gone(v, 1.05)
		gone(s, 1.03)
	end
	for i = 1, math.floor(26 * n) do -- すいこまれる 光
		local a, r = rnd() * math.pi * 2, 13 + rnd() * 9
		local from = c + V(math.cos(a), math.sin(a), 0) * r
		local w = rnd() * 0.45
		local mid = c + V(math.cos(a - 0.9), math.sin(a - 0.9), 0) * r * 0.55
		local s = part(fx, V(1.5, 0.28, 0.28), CN(from) * A(0, 0, a - 1.2), i % 3 == 0 and rgb(255, 235, 170) or (i % 3 == 1 and rgb(190, 120, 255) or rgb(120, 220, 255)))
		s.Transparency = 1
		tw(s, 0.05, { Transparency = 0 }, nil, nil, w)
		tw(s, 0.26, { CFrame = CN(mid) * A(0, 0, a - 2.2) }, Enum.EasingStyle.Sine, Enum.EasingDirection.In, w)
		tw(s, 0.18, { CFrame = CN(c) * A(0, 0, a - 3), Size = V(0.4, 0.1, 0.1) }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, w + 0.26)
		gone(s, w + 0.45)
	end
	task.delay(1.04, function()
		ring(fx, c, 1.5, 19, 1.4, rgb(205, 150, 255), 0.5)
		ring(fx, c, 1, 12, 0.7, rgb(150, 230, 255), 0.4)
		for i = 1, 4 do -- 十字の 光
			local l = part(fx, V(1.2, 1.2, 0.2), CN(c) * A(0, 0, i * math.pi / 4), i % 2 == 0 and rgb(255, 255, 255) or rgb(200, 150, 255))
			tw(l, 0.12, { Size = V(i % 2 == 0 and 30 or 15, 0.55, 0.2) })
			tw(l, 0.3, { Size = V(i % 2 == 0 and 40 or 20, 0.04, 0.1), Transparency = 1 }, nil, nil, 0.12)
			gone(l, 0.45)
		end
		for i = 1, math.floor(24 * n) do
			local a = rnd() * math.pi * 2
			fly(part(fx, V(0.5, 0.5, 0.5), CN(c), CONF[i % 2 == 0 and 5 or 3]), c, V(math.cos(a), math.sin(a), 0) * (30 + rnd() * 40), { g = 4, drag = 2.4, life = 0.65 + rnd() * 0.3 })
		end
		fx:play("bigBoom", 0.9, 0.9)
		fx:play("zap", 0.6, 0.6)
	end)
end

-- レインボー ダイヤ：巨大な ダイヤが あらわれ、虹の 光で くだけちる
FX.gem = function(fx, c, n)
	local ps = { mesh(fx, "DropMeshes", "dia", 1, CN(c)), mesh(fx, "DropMeshes", "dia_N", 1, CN(c)) }
	local z = { ps[1].Size, ps[2].Size }
	local rays = {}
	for i = 1, 14 do
		rays[i] = part(fx, V(0.1, 0.5, 0.15), CN(c), Color3.fromHSV(i / 14, 0.55, 1))
		rays[i].Transparency = 0.25
	end
	local v = Instance.new("NumberValue")
	v.Changed:Connect(function(u)
		local k = math.min(1, u * 2.6)
		k = 1 + 2.2 * (k - 1) ^ 3 + 1.2 * (k - 1) ^ 2 -- ぽんっと 出る
		local up = c + V(0, 1 + math.sin(u * math.pi) * 1.5, 0)
		for i, p in ps do
			p.Size = z[i] * math.max(0.05, k * 5.4)
			p.CFrame = CN(up) * A(0.2, u * 9, 0)
		end
		ps[2].Color = Color3.fromHSV(u * 1.6 % 1, 0.4, 1)
		for i, r in rays do
			local a = i / 14 * math.pi * 2 + u * 1.4
			local l = (i % 2 == 0 and 12 or 7.5) * math.max(0, k)
			r.Size = V(math.max(0.05, l), 0.42 * (1 - u * 0.4), 0.15)
			r.CFrame = CN(up + V(math.cos(a), math.sin(a), 0) * (5.8 + l / 2) - V(0, 0, 2)) * A(0, 0, a)
		end
	end)
	tw(v, 0.85, { Value = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	fx:play("charge", 1.8, 0.7)
	task.delay(0.87, function()
		v:Destroy()
		for _, p in ps do
			p:Destroy()
		end
		for _, r in rays do
			r:Destroy()
		end
		local at = c + V(0, 1, 0)
		for i = 0, 4 do
			task.delay(i * 0.045, ring, fx, at, 3, 18 - i * 1.7, 0.8, Color3.fromHSV(i / 5.2, 0.6, 1), 0.5)
		end
		for i = 1, math.floor(26 * n) do
			local a = rnd() * math.pi * 2
			local q = mesh(fx, "KoMeshes", "Crystal_N", 0.45 + rnd() * 0.6, CN(at)) -- ひろえる ダイヤと まちがえない ように 結晶の かけら
			q.Color = Color3.fromHSV(rnd(), 0.5, 1)
			fly(q, at, V(math.cos(a), math.sin(a) + 0.35, 0) * (26 + rnd() * 34), { g = 52, drag = 0.8, life = 1 + rnd() * 0.3 })
		end
		fx:play("boom", 1.9, 0.8)
		fx:play("claw", 1.9, 0.8)
		fx:play("cheer", 1.2, 0.6)
	end)
end

KoFX.List = FX

-- spot … KOした 場所。奥へ ずらして 出す
function KoFX.play(fx: any, kind: string, spot: Vector3, big: boolean): boolean
	local f = FX[kind]
	if not f then
		return false
	end
	f(fx, V(spot.X, spot.Y, spot.Z + KoFX.BACK), big and 1 or 0.5)
	return true
end

return KoFX
