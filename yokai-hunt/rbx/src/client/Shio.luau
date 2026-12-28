--!strict
-- 海坊主の水：腰から足元へ流れ落ちる筋、足元で回る泡、しぶき。海藻は潮に揺れる
-- 霧に沈まないよう、顔と胸を弱く照らす。胸の灯籠は、Lit（0〜1。灯台の光が当たった時）か、せり上がる間と、吠える間にともる
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C, Assets = require(Shared.Config), require(Shared.Assets)
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local M = C.M
local Shio = {}
local FALL, RING = 14, 10
local TEAL, FOAM = Color3.fromRGB(104, 138, 138), Color3.fromRGB(196, 208, 204)
local FACE, WARM, FIRE = Color3.fromRGB(196, 214, 222), Color3.fromRGB(255, 226, 190), Color3.fromRGB(255, 176, 92)
local WEED = { "WeedF", "WeedB", "WeedL", "WeedR", "WeedUL", "WeedUR", "WeedWL", "WeedWR" }
local function beam(p: Instance, a: Attachment, b: Attachment, tex: string, w0: number, w1: number, len: number, speed: number, col: Color3, alpha: number): Beam
	local l = Instance.new("Beam")
	l.Attachment0, l.Attachment1, l.Texture, l.TextureMode, l.TextureLength, l.TextureSpeed = a, b, tex, Enum.TextureMode.Wrap, len, speed
	l.Width0, l.Width1, l.Segments, l.CurveSize0, l.CurveSize1, l.LightEmission, l.LightInfluence = w0, w1, 8, 0, 0, 0, 1
	l.Color, l.Transparency, l.Parent = ColorSequence.new(col), NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.16, alpha), NumberSequenceKeypoint.new(1, alpha) }), p
	return l
end
local function lamp(p: Instance, col: Color3, range: number, power: number): PointLight
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = col, range, power, false, p
	return l
end
function Shio.new(m: any): any
	local host = Fx.spot(Vector3.zero)
	host.CFrame = CFrame.identity
	local s = { host = host, fall = {}, ring = {}, spray = {}, on = true, t = 0, lit = 0 } :: any
	s.face, s.chest = Fx.spot(Vector3.zero), Fx.spot(Vector3.zero)
	lamp(s.face, FACE, 5.6 * M, 0.85)
	lamp(s.chest, WARM, 5.2 * M, 0.9)
	-- 灯籠の中の火：格子の内側に収まる、光る筒
	local f = Fx.spot(Vector3.zero)
	f.Shape, f.Material, f.Color, f.Size, f.Transparency = Enum.PartType.Cylinder, Enum.Material.Neon, FIRE, Vector3.new(1.74, 1.31, 1.31) * M, 1
	s.fire, s.glow = f, lamp(f, FIRE, 9 * M, 0)
	local id = (Assets.img :: any).fx_nagare
	if id then -- 絵がまだ無い時は、しぶきだけ
		local tex = "rbxassetid://" .. tostring(id)
		for i = 1, FALL do
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.Parent, b.Parent = host, host
			local l = beam(host, a, b, tex, 0.55 * M, 0.95 * M, 2.6 * M, 0.55 + 0.12 * (i % 4), TEAL, 0.28)
			l.FaceCamera, l.CurveSize0, l.CurveSize1 = true, 0.35 * M, 0.7 * M
			table.insert(s.fall, { a = a, b = b, l = l, r = (i + (i % 3) * 0.2) / FALL * math.pi * 2, top = 1.75 + 0.28 * (i % 3) })
		end
		for i = 1, RING do
			local a = Instance.new("Attachment")
			a.Parent = host
			table.insert(s.ring, { a = a, r = i / RING * math.pi * 2 })
		end
		for i, q in s.ring do
			local l = beam(host, q.a, s.ring[i % RING + 1].a, tex, 1.5 * M, 1.5 * M, 3.4 * M, 0.16, FOAM, 0.45)
			l.FaceCamera, l.Transparency = false, NumberSequence.new(0.45)
			local arc = 2 * math.pi / RING / 3 * 3.5 * M -- 円に沿わせる
			l.CurveSize0, l.CurveSize1 = arc * 1.02, arc * 1.02
			q.l = l
		end
	end
	for i = 1, 4 do
		local a = Instance.new("Attachment")
		a.Parent = host
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Rate, e.Lifetime, e.Speed = "rbxassetid://" .. tostring((Assets.img :: any).p_spark or 0), 18, NumberRange.new(0.35, 0.8), NumberRange.new(4, 11)
		e.EmissionDirection, e.SpreadAngle, e.Acceleration, e.Drag = Enum.NormalId.Top, Vector2.new(46, 46), Vector3.new(0, -40, 0), 0.6
		e.Size, e.Transparency, e.Color, e.LightInfluence = NumberSequence.new(0.34, 0.08), NumberSequence.new(0.35, 1), ColorSequence.new(FOAM), 1
		e.Parent = a
		table.insert(s.spray, { a = a, e = e, r = i * math.pi / 2 })
	end
	m.p.sway = function(X: { CFrame }, _: number) -- 海藻：一房ずつ、ずれて揺れる
		local t = os.clock()
		for i, n in WEED do
			local b = m.p.index[n]
			if b then
				local c = X[b].Position
				X[b] = CFrame.new(c) * CFrame.Angles(math.sin(t * 1.1 + i * 1.9) * 0.085, 0, math.sin(t * 0.83 + i * 2.7) * 0.10) * X[b].Rotation
			end
		end
	end
	return s
end
-- 腰の高さに合わせて、水を置き直す。海へ沈んでいる間は止める
function Shio.step(s: any, m: any, dt: number)
	s.t += dt
	local head, lan = m.p:at("Head"), m.p:at("Lantern")
	local want = math.max(m.o:GetAttribute("Lit") or 0, m.plan and (m.plan.clip == "roar" or m.plan.clip == "rise") and 1 or 0)
	s.lit += (want - s.lit) * math.min(1, dt * (want > s.lit and 3.2 or 1.1))
	s.face.CFrame = head * CFrame.new(0, 1.0 * M, -4.6 * M)
	s.chest.CFrame = lan * CFrame.new(0, -0.6 * M, -3.4 * M)
	local fire = s.lit * (0.93 + 0.07 * math.sin(s.t * 9 + 2 * math.sin(s.t * 5.3))) -- 火のゆらぎ
	s.fire.CFrame = lan * CFrame.new(0, -2.05 * M, -0.22 * M) * CFrame.Angles(0, 0, math.pi / 2)
	s.fire.Transparency, s.glow.Brightness = 1 - 0.86 * fire, 3.4 * fire
	local foot = m.cf.Position
	local hip = m.p:at("Hips").Position
	local up = (hip.Y - foot.Y) / M -- 立っている時は 3.2 ほど
	local on = up > 1.7
	if on ~= s.on then
		s.on = on
		for _, q in s.fall do q.l.Enabled = on end
		for _, q in s.ring do q.l.Enabled = on end
		for _, q in s.spray do q.e.Enabled = on end
	end
	if not on then return end
	local mid = Vector3.new(hip.X, foot.Y, hip.Z)
	local _, yaw = m.cf:ToOrientation()
	local turn = CFrame.Angles(0, yaw, 0)
	-- 体の断面は横に広い楕円（腰 2.66×2.2、足元 3.15×2.75 m）
	local function oval(a: number, x: number, z: number): Vector3 return turn * Vector3.new(math.cos(a) * x, 0, math.sin(a) * z) end
	for i, q in s.fall do
		local a = q.r + math.sin(s.t * 0.7 + i) * 0.05
		local v = oval(a, 1, 1)
		q.a.WorldCFrame = CFrame.fromMatrix(mid + oval(a, 2.66, 2.2) * M + Vector3.new(0, math.min(q.top, up - 0.6) * M, 0), -Vector3.yAxis, v)
		q.b.WorldCFrame = CFrame.fromMatrix(mid + (oval(a, 3.15, 2.75) + v * 0.1 * math.sin(s.t * 2.1 + i * 1.3)) * M + Vector3.new(0, 0.12 * M, 0), v, Vector3.yAxis)
	end
	local rise = 0.09 + 0.03 * math.sin(s.t * 1.4)
	for i, q in s.ring do
		local a = q.r + s.t * 0.10
		local along = (oval(a + 0.01, 3.7, 3.3) - oval(a, 3.7, 3.3)).Unit
		q.a.WorldCFrame = CFrame.fromMatrix(mid + oval(a, 3.7, 3.3) * (1 + 0.035 * math.sin(s.t * 1.1 + i * 1.7)) * M + Vector3.new(0, rise * M, 0), along, Vector3.yAxis)
	end
	for i, q in s.spray do
		local a = q.r + s.t * (0.5 + 0.1 * i)
		q.a.WorldPosition = mid + (oval(a, 3.2, 2.8) + Vector3.new(0, 0.15, 0)) * M
	end
end
function Shio.drop(s: any) for _, o in { s.host, s.face, s.chest, s.fire } do o:Destroy() end end
return Shio
