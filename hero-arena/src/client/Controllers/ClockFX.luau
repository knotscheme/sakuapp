--!strict
-- クロノ（時の変異）の エフェクト：時計の針の剣・文字盤・歯車・時間の残像。見た目だけ。
-- 部品は Blender で つくった FxMeshes の clockfx（Hand / Blade / Dial / Cog / Shard）
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Theme = require(script.Parent:WaitForChild("FxTheme"))
local task = Theme.task
local os, TweenInfo = Theme.os, Theme.TweenInfo -- スローに あわせる
local MoveFX: any = require(script.Parent:WaitForChild("MoveFX"))
local RichFX: any = require(script.Parent:WaitForChild("RichFX"))
local H, K = MoveFX._h, MoveFX._r
local V, CN, A = Vector3.new, CFrame.new, CFrame.Angles
local WHITE, NEON = Color3.new(1, 1, 1), Enum.Material.Neon
local rgb, rnd, rad = Color3.fromRGB, math.random, math.rad
local CY, DEEP, GOLD = rgb(90, 225, 255), rgb(30, 110, 200), rgb(255, 205, 100)
local FXM = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):FindFirstChild("FxMeshes")
local SET = FXM and FXM:FindFirstChild("clockfx")
local function r1(): number
	return rnd() * 2 - 1
end
local function rootPos(m: Model?, b: Vector3): Vector3
	local r = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
	return r and r.Position + Theme.back() or b
end

local Clock = {}

------------------------------------------------------------ 部品
local function piece(name: string, k: number): (BasePart?, Vector3)
	local t = SET and SET:FindFirstChild(name)
	if not t or not t:IsA("MeshPart") then
		return nil, Vector3.zero
	end
	local p = t:Clone()
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size = t.Size * k
	if p.Material == NEON then
		p.Color = Theme.col(CY)
	end
	p.Parent = H.folder()
	Theme.keep(p)
	return p, (t:GetAttribute("Off") :: Vector3) * k
end
-- dur 秒 うごかす。u … 0〜1
local function anim(dur: number, fn: (number) -> (), done: (() -> ())?)
	local t0 = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.Heartbeat:Connect(Theme.bind(function()
		local u = math.min(1, (os.clock() - t0) / dur)
		fn(u)
		if u >= 1 then
			conn:Disconnect()
			if done then
				done()
			end
		end
	end))
	fn(0)
end
local function out(u: number): number
	return 1 - (1 - math.clamp(u, 0, 1)) ^ 3
end

-- 文字盤：ひろがって、針が まわって、きえる
--  r … 大きさ、dur … 長さ、o { from 最初の大きさ, tilt むき, turn 針の回転（度）, face 面の こさ, spin 盤の回転, hands 針なし false, alpha }
local function dial(c: Vector3, r: number, dur: number, o: any?)
	local q = o or {}
	local base = CN(c) * (q.tilt or CFrame.identity)
	local ring = piece("Dial_N", r)
	if not ring then
		return
	end
	local list: { { p: BasePart, s: Vector3, a: number, cf: (number) -> CFrame } } = {}
	table.insert(list, { p = ring, s = ring.Size, a = q.alpha or 0.05, cf = function(u)
		return A(0, 0, rad((q.spin or 0) * u))
	end })
	if q.face then
		local d = H.part(V(0.08, r * 1.86, r * 1.86), base, DEEP, Enum.PartType.Cylinder)
		table.insert(list, { p = d, s = d.Size, a = q.face, cf = function()
			return CN(0, 0, -0.08) * A(0, rad(90), 0)
		end })
	end
	if q.hands ~= false then
		for i, h in { { 0.82, 1 }, { 0.54, 1 / 12 } } do
			local p, off = piece("Blade_N", r * h[1])
			if p then
				p.Color = i == 1 and WHITE or Theme.col(GOLD)
				table.insert(list, { p = p, s = p.Size, a = 0, cf = function(u)
					return A(0, 0, rad((q.at or (i == 1 and 0 or 60)) - (q.turn or 360) * out(u) * h[2])) * CN(off * 0.9 - V(0, r * h[1] * 0.06, 0)) * CN(0, 0, 0.05 * i)
				end })
			end
		end
	end
	local from = q.from or 0.3
	anim(dur, function(u)
		local s = from + (1 - from) * out(u / 0.35)
		local vis = math.clamp((1 - u) / 0.35, 0, 1)
		for _, x in list do
			local cf = x.cf(u)
			x.p.Size = x.s * s
			x.p.CFrame = base * CN(cf.Position * s) * cf.Rotation
			x.p.Transparency = 1 - (1 - x.a) * vis
		end
	end, function()
		for _, x in list do
			x.p:Destroy()
		end
	end)
end

-- 歯車と かけらが はじけとぶ
local function gears(c: Vector3, n: number, s: number, vx: number, vy: number, t: number, f: number?)
	for i = 1, n do
		local p = piece(i % 3 == 0 and "Cog" or "Shard", s * (i % 3 == 0 and 0.62 or 1) * (0.6 + rnd() * 0.7))
		if p then
			local v = V(f and f * vx * (0.3 + rnd()) or r1() * vx, vy * (0.35 + rnd() * 0.8), 0)
			local s0, z, w = p.Size, r1() * 0.8, V(r1(), r1(), r1() * 2) * 9
			local life = t * (0.7 + rnd() * 0.5)
			anim(life, function(u)
				local x = u * life
				p.CFrame = CN(c + v * x + V(0, -22 * x * x, z)) * A(w.X * x, w.Y * x, w.Z * x)
				p.Size = s0 * math.clamp((1 - u) / 0.3, 0.05, 1)
			end, function()
				p:Destroy()
			end)
		end
	end
end

-- 針の剣を 1本 おく。cf … つか、+Y が 刃さき
local function blade(k: number): (((CFrame) -> ()), { BasePart })
	local ps, offs = {}, {}
	for _, n in { "Hand", "Hand_N", "Blade_N" } do
		local p, off = piece(n, k)
		if p then
			table.insert(ps, p)
			table.insert(offs, off)
		end
	end
	return function(cf: CFrame)
		for i, p in ps do
			p.CFrame = cf * CN(offs[i])
		end
	end, ps
end
-- deg の むき（90 = 上）に 刃さきを むける
local function aim(at: Vector3, deg: number): CFrame
	return CN(at) * A(0, 0, rad(deg - 90))
end

-- 斬撃：水色の 三日月 ＋ 時計の めもりが 順番に ともる
local function cut(c: Vector3, r: number, a0: number, a1: number, f: number, w: number, t: number?)
	K.arc(c, r, r, 0, a0, a1, w, CY, 0.05, t or 0.28, f, WHITE)
	K.arc(c + V(0, 0, 0.1), r * 0.8, r * 0.8, 0, a0, a1, w * 0.3, GOLD, 0.06, t or 0.26, f)
	local n = math.max(5, math.floor(math.abs(a1 - a0) / 18))
	for i = 0, n do
		task.delay(0.06 * i / n, function()
			local a = a0 + (a1 - a0) * i / n
			if f < 0 then
				a = 180 - a
			end
			local d = V(math.cos(rad(a)), math.sin(rad(a)), 0)
			local big = i % 3 == 0
			local p = H.part(V(big and r * 0.2 or r * 0.11, big and 0.16 or 0.1, 0.1), CN(c + d * r * 1.2) * A(0, 0, rad(a)), big and WHITE or CY)
			H.fade(p, 0.3, { Size = V(0.05, 0.05, 0.1), CFrame = CN(c + d * r * 1.32) * A(0, 0, rad(a)) })
		end)
	end
end

-- 時間の 残像：すこし まえの すがたが のこる
local function echo(m: Model?, f: number, n: number, gap: number, life: number)
	for i = 1, n do
		MoveFX.afterimage(m, i % 2 == 1 and CY or DEEP, V(-f * i * gap, 0, -0.3 - i * 0.1), life + i * 0.05, 0.66 + i * 0.07)
	end
end

------------------------------------------------------------ 手に もつ 剣
local GRIP = A(rad(212), 0, 0) * A(0, rad(90), 0)
local held: { [Model]: { parts: { BasePart }, till: number } } = setmetatable({}, { __mode = "k" }) :: any
local function sword(m: Model?, dur: number)
	local mut = m and m:FindFirstChild("Mutation")
	local hand = m and m:FindFirstChild("RightHand") :: BasePart?
	if not m or not mut or not hand then
		return
	end
	local till = Theme.real() + dur * Theme.scale() -- スローの ちがう わざが つづいても ずれない 本当の 時こく
	local h = held[m]
	if h and h.parts[1] and h.parts[1].Parent then
		h.till = math.max(h.till, till)
	else
		local k = 3.7 * math.clamp(hand.Size.Y / 0.3, 0.85, 1.25)
		local put, ps = blade(k)
		put(hand.CFrame * GRIP * CN(0, -0.08 * k, 0))
		for _, p in ps do
			p.Name = "HA_Sword"
			p.Massless = true
			p.Anchored = false
			p.Parent = mut
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = hand, p
			w.Parent = p
		end
		h = { parts = ps, till = till }
		held[m] = h
	end
	local function check()
		local now = held[m :: Model]
		if now ~= h then
			return
		end
		local left = h.till - Theme.real()
		if left > 0.02 then
			task.delay(left / Theme.scale(), check)
		else
			held[m :: Model] = nil :: any
			for _, p in h.parts do
				p:Destroy()
			end
		end
	end
	task.delay(dur, check)
end

------------------------------------------------------------ わざ
local R = MoveFX.RICH
local function def(name: string, pre: any, hit: any)
	R["chrono" .. name] = {
		pre = function(m, b, f, mv)
			sword(m, mv.Startup + mv.Active + mv.Recovery + 0.35)
			if pre then
				pre(m, b, f, mv)
			end
		end,
		hit = hit,
	}
end
local FLAT = function(f: number): CFrame
	return A(0, rad(62 * f), 0)
end

def("1", nil, function(m, c, b, f, r)
	cut(b + V(f * 0.9, 0.5, 0.5), r * 1.45, 125, -40, f, 0.6)
end)
def("2", nil, function(m, c, b, f, r)
	cut(b + V(f * 0.9, 0.5, 0.5), r * 1.5, -60, 120, f, 0.65)
	echo(m, f, 1, 1, 0.2)
end)
-- 長針と 短針の ように ぐるっと 2回転
def("3", nil, function(m, c, b, f, r)
	cut(b + V(f * 0.4, 0.4, 0.6), r * 1.45, 200, -150, f, 0.8, 0.32)
	dial(b + V(f * 0.4, 0.4, -0.7), r * 1.5, 0.5, { from = 0.6, turn = 720, alpha = 0.25 })
	gears(c, 4, 0.8, 9, 9, 0.6, f)
end)
-- じぶんの 時間だけ すすめて とびこむ
def("Side", function(m, b, f, mv)
	dial(b + V(0, 0.3, -0.8), 2.5, mv.Startup + 0.35, { turn = 540, from = 0.9, alpha = 0.15 })
	MoveFX.afterimage(m, CY, V(0, 0, -0.4), mv.Startup + 0.2, 0.62)
end, function(m, c, b, f, r, mv)
	H.speedLines(b, f, CY, 6, 12)
	for i = 0, 2 do
		task.delay(i * 0.05, function()
			echo(m, f, 1, 0.8, 0.3)
		end)
	end
	task.delay(mv.Active * 0.45, function()
		local p = rootPos(m, b) + V(f * 2, 0.4, 0.5)
		cut(p, 3.9, 80, -75, f, 1.05, 0.34)
		dial(p + V(f * 1.2, 0, -0.3), 3, 0.5, { tilt = FLAT(f), turn = 200 })
		gears(p + V(f, 0, 0), 6, 1, 13, 9, 0.7, f)
	end)
end)
def("Up", nil, function(m, c, b, f, r)
	cut(b + V(f * 0.3, 1.5, 0.5), r * 1.45, -75, 190, f, 0.9, 0.34)
	dial(b + V(f * 0.6, 5.2, -0.4), 2.3, 0.55, { turn = 180, at = 180 })
	gears(b + V(f * 0.6, 4.4, 0.3), 3, 0.8, 6, 13, 0.7)
end)
-- 剣を 針の 矢に して なげる
def("Sp1", nil, function(m, c, b, f, r)
	dial(b + V(f * 2.4, 0.7, 0.2), 1.9, 0.42, { tilt = FLAT(f), turn = 270 })
	H.speedLines(b + V(f, 0.5, 0), f, CY, 4, 7)
end)
-- まわりの 時間を おそく する 文字盤
def("Sp2", function(m, b, f, mv)
	K.oval(b + V(0, 0.4, 0.4), 5.4, 5.4, 0.8, 0.8, CY, mv.Startup + 0.05, 0.25)
end, function(m, c, b, f, r)
	local p = b + V(f * 1.4, 0.4, 0)
	dial(p + V(0, 0, -0.9), r * 1.25, 0.75, { face = 0.72, turn = -420, spin = 40 })
	dial(p + V(0, 0, 0.7), r * 0.7, 0.55, { hands = false, spin = -90, alpha = 0.2 })
	H.halo(p, r * 0.5, r * 2.4, CY, 0.3)
	echo(m, f, 2, 0.9, 0.3)
end)
-- 十二時の 針：大きな 長針を ふりおろす
def("Sp3", function(m, b, f, mv)
	dial(b + V(0, 2.6, -1.2), 5, mv.Startup + 0.75, { face = 0.8, at = 90 * f, turn = 90 * f })
end, function(m, c, b, f, r)
	local put, ps = blade(8.6)
	local at = b + V(f * 0.3, 0.6, 0.7)
	anim(0.12, function(u)
		local d = 105 - 128 * u * u
		put(aim(at, f > 0 and d or 180 - d))
	end, function()
		for _, p in ps do
			H.fade(p, 0.35, {})
		end
	end)
	cut(at, 7, 108, -24, f, 1.5, 0.4)
	task.delay(0.09, function()
		local g = K.ground(m, b) + V(f * 5, 0, 0)
		gears(g + V(0, 0.6, 0.4), 11, 1.2, 12, 17, 0.95)
		K.oval(g + V(0, 0.3, 0.6), 1, 0.3, 6, 1.2, CY, 0.4, 0.45)
		for i = -2, 2 do
			K.spike(g + V(i * 1.2, -0.2, -0.2), 90 - i * 14, 4 - math.abs(i) * 0.7, 0.6, i % 2 == 0 and CY or WHITE, NEON, 0.05, 0.12)
		end
		H.dust(g, f, 6, 1)
	end)
end)
-- 時間を まきもどす
def("Rise", function(m, b, f, mv)
	dial(b + V(0, 0.2, -0.8), 3, mv.Startup + 0.4, { turn = -900, face = 0.8 })
end, function(m, c, b, f, r)
	dial(rootPos(m, b) + V(0, 0, 0.6), 2.4, 0.45, { turn = -540, hands = true })
	for i = 0, 5 do
		task.delay(i * 0.045, function()
			MoveFX.afterimage(m, i % 2 == 0 and CY or DEEP, V(0, -0.4, -0.4), 0.3, 0.68)
		end)
	end
end)

------------------------------------------------------------ 時間停止：画面の 色が ぬける
local gray: ColorCorrectionEffect? = nil
local grayId = 0
local function drain(on: boolean, max: number?)
	grayId += 1
	local my = grayId
	local g = gray
	if on then
		if not g or not g.Parent then
			g = Instance.new("ColorCorrectionEffect")
			;(g :: ColorCorrectionEffect).Name = "HA_TimeStop"
			;(g :: ColorCorrectionEffect).Parent = Lighting
			gray = g
		end
		TweenService:Create(g :: Instance, TweenInfo.new(0.16), { Saturation = -0.82, Contrast = 0.12, TintColor = rgb(214, 236, 255) }):Play()
		task.delay(max or 2.6, function()
			if grayId == my then
				drain(false)
			end
		end)
	elseif g then
		TweenService:Create(g, TweenInfo.new(0.2), { Saturation = 0, Contrast = 0, TintColor = WHITE }):Play()
		task.delay(0.3, function()
			if grayId == my and gray == g then
				gray = nil
				g:Destroy()
			end
		end)
	end
end

-- 奥義：時を 止める → 空中に 針が ずらりと うかぶ → 時が うごいて いっせいに ささる
type Hang = { put: (CFrame) -> (), ps: { BasePart }, at: Vector3, deg: number }
local hang: { [any]: { Hang } } = {}
local function clearHang(key: any)
	local l = hang[key]
	hang[key] = nil
	for _, h in l or {} do
		for _, p in h.ps do
			p:Destroy()
		end
	end
end
MoveFX.ULTS.chronoUlt = {
	melee = true,
	pre = function(m, b, f, t)
		sword(m, t + 2.6)
		clearHang(m or 0)
		dial(b + V(0, 1, -1), 6.4, t + 0.3, { turn = 1080, face = 0.8 })
		task.delay(t * 0.7, function()
			drain(true, 2.6)
			H.halo(b, 3, 34, WHITE, 0.4)
			H.halo(b, 2, 24, CY, 0.4)
		end)
	end,
	wave = function(m, b, f, r, i)
		local key = m or 0
		local l = hang[key]
		if not l then
			l = {}
			hang[key] = l
			task.delay(3, function()
				if hang[key] == l then
					clearHang(key)
				end
			end)
		end
		echo(m, f, 2, 1.3, 0.3)
		-- ねらう ところを かこむ ように、だんごとに 3本ずつ
		local o = b + V(f * 3.4, 1, 0.8)
		for j = 0, 2 do
			local a = (i * 3 + j) * 24 + i * 5
			local d = V(math.cos(rad(a)), math.sin(rad(a)), 0)
			local rr = 7.4 + (j % 2) * 1.6
			local put, ps = blade(3.6)
			local h = { put = put, ps = ps, at = o + d * rr, deg = a + 180 }
			table.insert(l, h)
			anim(0.14, function(u)
				put(aim(o + d * (rr + 3 * (1 - out(u))), a + 180))
			end)
		end
		cut(b + V(f * 2.6, 0.6, 0.7), 3.6, i % 2 == 0 and 130 or -70, i % 2 == 0 and -50 or 120, f, 0.7)
	end,
	fin = function(m, c, b, f, r)
		local key = m or 0
		local o = b + V(f * 3.4, 1, 0.8)
		drain(false)
		local l = hang[key] or {}
		hang[key] = nil
		for n, h in l do
			task.delay(n * 0.006, function()
				anim(0.09, function(u)
					h.put(aim(h.at:Lerp(o, u * u * 0.86), h.deg))
				end, function()
					for _, p in h.ps do
						H.fade(p, 0.22, {})
					end
				end)
			end)
		end
		task.delay(0.13, function()
			dial(o - V(0, 0, 1.4), 9.5, 0.9, { from = 0.2, turn = 720, face = 0.75 })
			H.impactStar(o, 6, CY, V(f, 0.3, 0))
			H.halo(o, 2, 27, CY, 0.5)
			H.halo(o, 2, 18, GOLD, 0.44)
			gears(o, 26, 1.7, 26, 24, 1.2)
			for i = 0, 2 do
				cut(o, 8 + i * 1.5, i * 120, i * 120 + 200, f, 1.2, 0.4)
			end
		end)
	end,
}

------------------------------------------------------------ 当たり・とび道具
RichFX.IMPACT.chrono = function(c: Vector3, k: number, f: number)
	dial(c + V(0, 0, 0.8), 1.3 * k, 0.34, { turn = 200, hands = k > 1.3 })
	gears(c, math.floor(3 * k), 0.6 * k, 7 * k, 7, 0.5, f)
end
RichFX.TAIL.chrono = function(p: Vector3, r: number, f: number, i: number)
	local q = H.part(V(1.5, 0.16, 0.1), CN(p - V(f * 1.2, r1() * 0.25, 0)), i % 3 == 0 and GOLD or CY)
	H.fade(q, 0.2, { Size = V(0.2, 0.03, 0.1) })
	if i % 4 == 0 then
		dial(p - V(f * 0.8, 0, 0), 0.8, 0.3, { tilt = FLAT(f), hands = false })
	end
end
RichFX.BODY.chrono = function(p: BasePart, info: any, f: number)
	p.Transparency = 1
	local put, ps = blade(info.r * 2.4)
	put(aim(p.Position - V(f * info.r * 0.9, 0, 0), f > 0 and 0 or 180))
	for _, q in ps do
		q.Anchored, q.Massless = false, true
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = p, q
		w.Parent = q
		q.Parent = p
	end
end

-- 時間を おそく された 人の 頭の上に 小さな 時計
local slowed: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local function slowMark(m: Model?, dur: number)
	local head = m and m:FindFirstChild("Head") :: BasePart?
	if not m or not head then
		return
	end
	local fresh = (slowed[m] or 0) < os.clock()
	slowed[m] = os.clock() + dur
	if not fresh then
		return
	end
	local ring = piece("Dial_N", 0.85)
	local nd, off = piece("Blade_N", 0.66)
	if not ring or not nd then
		return
	end
	nd.Color = WHITE
	local t0 = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.Heartbeat:Connect(function()
		if os.clock() > (slowed[m] or 0) or not head.Parent then
			conn:Disconnect()
			ring:Destroy()
			nd:Destroy()
			return
		end
		local at = CN(head.Position + V(0, 2.3, 0.4))
		ring.CFrame = at
		nd.CFrame = at * A(0, 0, -(os.clock() - t0) * 2.4) * CN(off)
	end)
end

------------------------------------------------------------ 空中 下＋強：大きな 針に なって まっすぐ おちる
H.DIVE.diveClock = {
	build = function(add, _f)
		for _, n in { "Hand", "Hand_N", "Blade_N" } do
			local p, off = piece(n, 6.6)
			if p then
				add(p, CN(0, 1.4, 0.9) * A(0, 0, math.pi) * CN(off))
			end
		end
		for _, L in { { "Cog", 1.7, 1.6, -0.8 }, { "Dial_N", 2.5, 1.6, -1 } } do
			local p = piece(L[1] :: string, L[2] :: number)
			if p then
				add(p, CN(0, L[3] :: number, L[4] :: number))
			end
		end
	end,
	trail = function(pos, _f)
		local x = r1() * 1.3
		local q = H.part(V(0.14, 2.6, 0.1), CN(pos + V(x, 2.6, 0.3)), rnd() < 0.3 and GOLD or CY)
		H.fade(q, 0.24, { Size = V(0.03, 0.6, 0.1) })
	end,
	land = function(at, _f)
		dial(at + V(0, 0.5, 0), 4.4, 0.75, { tilt = A(rad(-78), 0, 0), turn = 360 })
		dial(at + V(0, 3, -1.2), 4, 0.6, { turn = 540, face = 0.8 })
		gears(at + V(0, 0.6, 0.4), 12, 1.2, 15, 17, 0.95)
		for i = -2, 2 do
			K.spike(at + V(i * 1.7, -0.3, -0.2), 90 - i * 13, 4.6 - math.abs(i) * 0.8, 0.7, i % 2 == 0 and CY or WHITE, NEON, 0.05, 0.14)
		end
	end,
	snd = { "swing", 1.3, "boom", 1.3 },
}

for name, x in { dial = dial, gears = gears, clockBlade = blade, clockAim = aim, clockCut = cut, clockAnim = anim, clockPiece = piece, slowMark = slowMark } :: { [string]: any } do
	K[name] = x
end
Clock.drain = drain
Clock.clearHang = clearHang
return Clock
