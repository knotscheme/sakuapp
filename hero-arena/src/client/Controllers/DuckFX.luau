--!strict
-- ひよこさん（限定アバター）の エフェクト：ふわふわの 羽・水しぶき・うきわ・大きな 卵・ひよこの 行進。見た目だけ。
-- 部品は Blender で つくった PassSets の duckfx（Egg / EggA 下半分 / EggB ふた / Chick / Feather / Ring）と
-- duckwave（Drop しずく / Crown 水の かんむり / Pillar 水柱 / Arc 水の 弧 / Web 足あと）
local Theme = require(script.Parent:WaitForChild("FxTheme"))
local task = Theme.task
local MoveFX: any = require(script.Parent:WaitForChild("MoveFX"))
require(script.Parent:WaitForChild("RichFX"))
require(script.Parent:WaitForChild("ClockFX"))
local Show: any = require(script.Parent:WaitForChild("UltShow"))
local H, K = MoveFX._h, MoveFX._r
local V, CN, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb, rnd, rad = Color3.fromRGB, math.random, math.rad
local WHITE = Color3.new(1, 1, 1)
local YEL, AQUA, SKY = rgb(255, 222, 92), rgb(90, 200, 255), rgb(170, 230, 255)
local anim: (number, (number) -> (), (() -> ())?) -> () = K.clockAnim
local SETS = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):FindFirstChild("PassSets")
local Duck: any = {}

local function r1(): number
	return rnd() * 2 - 1
end
local function rootPos(m: Model?, b: Vector3): Vector3
	local r = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
	return r and r.Position + Theme.back() or b
end
local function out(u: number): number
	return 1 - (1 - math.clamp(u, 0, 1)) ^ 3
end
-- ぷるん（いちど 大きく なって もどる）
local function pop(u: number): number
	u = math.clamp(u, 0, 1)
	return 1 + 2.7 * (u - 1) ^ 3 + 1.7 * (u - 1) ^ 2
end
local function tail(u: number, from: number): number -- おわりに きえる すけぐあい
	return math.clamp((u - from) / (1 - from), 0, 1)
end

------------------------------------------------------------ 部品
type Piece = { p: MeshPart, s0: Vector3, off: Vector3 }
local function piece(set: string, name: string, k: number): Piece?
	local st = SETS and SETS:FindFirstChild(set)
	local t = st and st:FindFirstChild(name)
	if not t or not t:IsA("MeshPart") then
		return nil
	end
	local p = t:Clone()
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size = t.Size * k
	p.Parent = H.folder()
	Theme.keep(p)
	return { p = p, s0 = t.Size * k, off = (t:GetAttribute("Off") :: Vector3) * k }
end
local function put(q: Piece, cf: CFrame, s: Vector3?, tr: number?)
	local v = s or Vector3.one
	q.p.Size = V(math.max(0.05, q.s0.X * v.X), math.max(0.05, q.s0.Y * v.Y), math.max(0.05, q.s0.Z * v.Z))
	q.p.CFrame = cf * CN(q.off * v)
	q.p.Transparency = tr or 0
end
-- 1つの 部品を dur 秒 うごかす。fn(u) → いち, 大きさ, すけぐあい
local function run(set: string, name: string, k: number, dur: number, fn: (number) -> (CFrame, Vector3?, number?))
	local q = piece(set, name, k)
	if not q then
		return
	end
	anim(dur, function(u)
		put(q, fn(u))
	end, function()
		q.p:Destroy()
	end)
end

-- 羽が ふわっと 舞う（はじめ いきおい、あとは ゆらゆら おちる）
local function feathers(c: Vector3, n: number, vx: number, vy: number, dur: number, f: number?, k: number?)
	local kind = if Duck.full then "FeatherW" else "Feather"
	for _ = 1, n do
		local vel = V(f and f * vx * (0.25 + rnd()) or r1() * vx, vy * (0.2 + rnd()), 0)
		local life, a, z, ph = dur * (0.75 + rnd() * 0.5), rnd() * 6, r1() * 1.2, rnd() * 6
		run("duckfx", kind, (k or 0.5) * (0.7 + rnd() * 0.6), life, function(u)
			local x = u * life
			local g = (1 - math.exp(-5 * x)) / 5
			return CN(c + vel * g + V(math.sin(x * 6 + ph) * 0.35, -1.6 * x * x, z)) * A(math.sin(x * 5 + ph) * 0.7, a + x * 2, a + math.sin(x * 6 + ph) * 0.9), nil, tail(u, 0.7)
		end)
	end
end
-- 水の しずくが とびちる（すすむ むきへ とがる）
local function drops(c: Vector3, n: number, k: number, vx: number, vy: number, dur: number, f: number?)
	for _ = 1, n do
		local vel = V(f and f * vx * (0.2 + rnd()) or r1() * vx, vy * (0.3 + rnd() * 0.8), 0)
		local life, z = dur * (0.7 + rnd() * 0.5), r1() * 1.2
		run("duckwave", "Drop", k * (0.5 + rnd() * 0.8), life, function(u)
			local x = u * life
			local v = vel + V(0, -38 * x, 0)
			return CN(c + vel * x + V(0, -19 * x * x, z)) * A(0, 0, math.atan2(v.Y, v.X) + math.pi / 2), Vector3.one * (1 - 0.6 * u), tail(u, 0.75)
		end)
	end
end
-- 水の かんむり（地面から ばしゃっ）
local function crown(g: Vector3, r: number, dur: number?)
	run("duckwave", "Crown", r, dur or 0.42, function(u)
		local w = 0.35 + 0.75 * out(u * 1.2)
		return CN(g) * A(rad(10), u * 0.4, 0), V(w, math.max(0.02, 1.25 * math.sin(math.min(1, u * 1.1) * math.pi) ^ 0.7), w), tail(u, 0.72)
	end)
	K.oval(g + V(0, 0.15, 0.3), r * 0.4, 0.12, r * 1.7, 0.5, SKY, 0.4, 0.16)
end
-- 水柱
local function pillar(g: Vector3, h: number, w: number, dur: number?)
	run("duckwave", "Pillar", 1, dur or 0.5, function(u)
		local up = u < 0.35 and pop(u / 0.35) or 1 - 0.85 * ((u - 0.35) / 0.65) ^ 2
		return CN(g) * A(0, u * 3, 0), V(w * (1 + 0.25 * u), h / 2 * math.max(0.03, up), w * (1 + 0.25 * u)), tail(u, 0.6)
	end)
	crown(g, w * 1.5, dur)
end
-- 水の 弧：a0 から a1（度）へ ふりぬく
local function swish(c: Vector3, r: number, a0: number, a1: number, f: number, dur: number?, tilt: CFrame?)
	local ccw = a1 > a0
	run("duckwave", "Arc", r, dur or 0.26, function(u)
		local a = a0 + (a1 - a0) * out(u * 1.5)
		local cf = CN(c) * (tilt or CFrame.identity) * A(0, f > 0 and 0 or math.pi, 0)
		cf *= if ccw then A(0, 0, rad(a - 105)) else A(0, 0, rad(a + 105)) * A(math.pi, 0, 0)
		local s = 0.75 + 0.3 * out(u * 1.3)
		return cf, V(s, s, 1), tail(u, 0.45)
	end)
end
-- 水かきの 足あと「ペチン！」
local function stamp(c: Vector3, k: number, dur: number, roll: number?, tilt: CFrame?)
	run("duckwave", "Web", k, dur, function(u)
		local s = pop(u / 0.3) * (1 + 0.1 * u)
		return CN(c) * (tilt or CFrame.identity) * A(0, 0, roll or 0), V(s, s, 1), tail(u, 0.55)
	end)
end
-- 「ガーッ！」の 声：まるい 弧が 前へ 3つ
local function voice(c: Vector3, f: number, n: number, r: number, col: Color3?)
	for i = 0, n - 1 do
		task.delay(i * 0.06, function()
			local x = i * r * 0.55
			K.arc(c + V(f * x, 0, 0), r * (0.55 + i * 0.28), r * (0.75 + i * 0.4), 0, -52, 52, 0.7 + i * 0.16, i % 2 == 0 and (col or YEL) or WHITE, 0.05, 0.3, f, WHITE)
		end)
	end
end
-- ひよこが ぴょこぴょこ 走る
local function runner(g: Vector3, f: number, len: number, k: number, dur: number, z: number?)
	local ph = rnd() * 3
	run("duckfx", "Chick", k, dur, function(u)
		local hop = math.abs(math.sin(u * dur * 11 + ph))
		return CN(g + V(f * len * u, k * 0.72 + hop * k * 0.75, z or 0)) * A(0, -f * 2.0, 0) * A(0, 0, math.sin(u * dur * 11 + ph) * 0.18), V(1 + 0.1 * (1 - hop), 0.9 + 0.1 * hop, 1) * math.min(1, u * 8 + 0.2), tail(u, 0.85)
	end)
end
-- 卵が ぱかっと われて、ひよこが 顔を 出す
local function hatch(g: Vector3, k: number, dur: number, f: number)
	run("duckfx", "EggA", k, dur, function(u)
		return CN(g + V(0, k * 0.98, 0)) * A(0, 0, math.sin(u * 26) * 0.09 * (1 - u)), V(1 + 0.18 * math.max(0, 1 - u * 6), 1 - 0.18 * math.max(0, 1 - u * 6), 1), tail(u, 0.82)
	end)
	run("duckfx", "EggB", k, dur * 0.85, function(u)
		local x = u * dur * 0.85
		return CN(g + V(-f * 5 * x * k ^ 0.5, k * (1.2 + 7 * x - 13 * x * x) + 0.2, -0.2)) * A(0, 0, f * x * 9), nil, tail(u, 0.75)
	end)
	run("duckfx", "Chick", k * 0.62, dur, function(u)
		local up = pop((u - 0.06) / 0.25)
		return CN(g + V(0, k * (0.35 + 0.85 * up + 0.08 * math.sin(u * 30)), 0.05)) * A(0, -f * 2.3, math.sin(u * 22) * 0.1), nil, tail(u, 0.82)
	end)
end

------------------------------------------------------------ わざ
local R = MoveFX.RICH
local function def(name: string, pre: any, hit: any)
	R["duck" .. name] = { pre = pre, hit = hit }
	MoveFX._base["duck" .. name] = MoveFX._base["beast" .. name] or "slash"
end

def("1", nil, function(_m, c, b, f, r)
	K.arc(b + V(f * 0.8, 0.5, 0.5), r * 1.15, r * 0.7, 0, 75, -55, 0.5, YEL, 0.05, 0.24, f, WHITE)
	feathers(c, 4, 9, 6, 0.6, f, 0.42)
end)
def("2", nil, function(_m, c, b, f, r)
	K.arc(b + V(f * 0.8, 0.6, 0.5), r * 1.15, r * 0.7, 0, -60, 80, 0.5, YEL, 0.05, 0.24, f, WHITE)
	feathers(c, 4, 9, 9, 0.6, f, 0.42)
end)
def("3", nil, function(_m, c, b, f, r)
	stamp(c + V(f * 0.8, 0.2, 0.4), r * 0.62, 0.34, -f * 0.5, A(0, f * 0.5, 0))
	drops(c, 7, 0.42, 13, 10, 0.5, f)
	K.oval(c + V(f * 0.6, 0.1, 0), 0.6, 0.9, r * 0.8, r * 1.2, SKY, 0.26, 0.16)
end)
-- くちばしで「ガーッ！」
def("Side", nil, function(m, _c, b, f, r, _mv)
	local p = rootPos(m, b) + V(f * 1.7, 0.9, 0.6)
	voice(p, f, 4, r * 0.95)
	feathers(p - V(f * 1.2, 0, 0), 7, 14, 6, 0.75, f)
end)
-- 水しぶきと いっしょに とび上がる
def("Up", nil, function(m, _c, b, f, r)
	local g = K.ground(m, b) + V(f * 0.5, 0, 0)
	pillar(g, r * 2.1, 1.3, 0.46)
	swish(b + V(f * 0.3, 1.4, 0.4), r * 1.15, -70, 120, f, 0.3)
	drops(g + V(0, 1, 0), 9, 0.45, 7, 24, 0.7)
end)
-- おなかで 水の 上を すべる
def("Pounce", nil, function(m, _c, b, f, _r, mv)
	local n = 7
	for i = 0, n do
		task.delay(i * (mv.Active + 0.1) / n, function()
			local g = K.ground(m, rootPos(m, b))
			crown(g + V(-f * 0.4, 0, 0.2), 0.8 + (i % 2) * 0.3, 0.34)
			drops(g + V(f * 1.2, 0.3, 0.4), 3, 0.36, 9, 11, 0.45, -f)
		end)
	end
	for s = 0, 1 do
		task.delay(s * 0.09, function()
			local p = rootPos(m, b)
			swish(p + V(-f * 0.6, -1, 0.5), 2.1, -30, 80, f, 0.3)
		end)
	end
	H.speedLines(b, f, SKY, 4, 7)
end)
-- うきわ（この わざの 間だけ）で くるくる。水の うず
def("Spin", function(m, b, _f, mv)
	local T = mv.Startup + mv.Active + 0.16
	run("duckfx", "Ring", 1.12, T, function(u)
		local s = pop(u / 0.18) * (1 - tail(u, 0.86))
		return CN(rootPos(m, b) - Theme.back() + V(0, -0.35, 0)) * A(rad(9), u * T * 24, 0), Vector3.one * math.max(0.05, s)
	end)
end, function(m, _c, b, f, r, mv)
	for i = 0, 3 do
		task.delay(i * mv.Active / 3.4, function()
			local p = rootPos(m, b)
			swish(p + V(0, -0.9 + i * 0.5, 0.4), r * 1.12, i * 130, i * 130 + 210, f, 0.3, A(rad(68), 0, 0))
			K.oval(p + V(0, -1.1 + i * 0.5, 0.3), r * 0.5, 0.25, r * 1.15, 0.75, i % 2 == 0 and AQUA or WHITE, 0.3, 0.16)
			drops(p, 4, 0.42, 14, 10, 0.5)
		end)
	end
end)
-- 大きな 卵を たたきつける → ぱかっ → ひよこ
def("Slam", function(m, b, f, mv)
	local d = mv.Startup
	run("duckfx", "Egg", 1.35, d + 0.09, function(u)
		local x = u * (d + 0.09)
		local p = rootPos(m, b) - Theme.back(Theme.DEPTH - 0.6)
		if x < d then
			return CN(p + V(0, 3.9 + 0.3 * math.sin(x * 9), 0)) * A(0, 0, math.sin(x * 30) * 0.08), Vector3.one * math.max(0.1, pop(x / (d * 0.7)))
		end
		local e = (x - d) / 0.09
		return CN(p + V(f * 3.4 * e, 3.9 - 4.8 * e * e, 0)) * A(0, 0, -f * e), V(1, 1 + 0.15 * e, 1)
	end)
end, function(m, _c, b, f, r)
	task.delay(0.09, function()
		local g = K.ground(m, b) + V(f * 3.4, 0, 0)
		crown(g, r * 0.62, 0.5)
		hatch(g, 1.35, 0.72, f)
		drops(g + V(0, 0.5, 0.2), 8, 0.5, 14, 15, 0.65)
		feathers(g + V(0, 1.4, 0.3), 6, 10, 10, 0.8)
	end)
end)
def("Rise", function(m, b, _f)
	crown(K.ground(m, b), 1.7)
end, function(m, _c, b, _f, _r)
	pillar(K.ground(m, b), 5.5, 1.1, 0.5)
	for i = 0, 4 do
		task.delay(i * 0.06, function()
			local p = rootPos(m, b)
			feathers(p + V(0, -0.6, 0.2), 3, 8, -3, 0.8)
			K.oval(p + V(0, -1.6, 0), 0.5, 0.15, 1.9, 0.45, WHITE, 0.26, 0.14)
		end)
	end
end)
def("Low", nil, function(m, _c, b, f, r)
	local g = K.ground(m, b)
	swish(g + V(f * 0.8, 0.5, 0.5), r * 1.2, -20, 70, f, 0.28, A(rad(50), 0, 0))
	crown(g + V(f * r, 0, 0), 1, 0.34)
	drops(g + V(f * r, 0.3, 0.3), 6, 0.36, 11, 10, 0.45, f)
end)
def("Low2", nil, function(m, _c, b, f, r, mv)
	for i = 0, 2 do
		task.delay(i * mv.Active * 0.4, function()
			local g = K.ground(m, rootPos(m, b))
			swish(g + V(0, 0.6, 0.5), r * 1.25, i * 120, i * 120 + 220, f, 0.32, A(rad(66), 0, 0))
			crown(g + V(f * (0.8 + i), 0, 0), 1.2, 0.36)
			drops(g + V(f * 1.5, 0.3, 0.3), 5, 0.4, 13, 12, 0.5)
		end)
	end
end)
def("DownSm", nil, function(m, _c, b, _f, r)
	local g = K.ground(m, b)
	for s = -1, 1, 2 do
		stamp(g + V(s * r * 0.75, 0.12, 0.6), 1.25, 0.5, -s * 0.4, A(rad(-62), 0, 0))
		crown(g + V(s * r * 0.8, 0, 0), 1.7, 0.46)
		drops(g + V(s * r * 0.8, 0.4, 0.2), 6, 0.45, 12, 16, 0.6, s)
	end
	K.oval(g + V(0, 0.2, 0.6), 1, 0.2, r * 2, 0.8, SKY, 0.4, 0.24)
end)
def("UpSm", nil, function(m, _c, b, f, r)
	local g = K.ground(m, b)
	pillar(g, r * 2.9, 1.9, 0.6)
	-- ふき上がった 水の 上で ひよこが ぴょん
	run("duckfx", "Chick", 0.72, 0.7, function(u)
		return CN(g + V(0, r * 2.9 * math.min(1, out(u * 2)) + 1.6 * math.sin(math.clamp(u, 0, 1) * math.pi) + 0.4, 0.3)) * A(0, -f * 2.2 + u * 5, 0), nil, tail(u, 0.8)
	end)
	drops(g + V(0, 2, 0.2), 10, 0.5, 9, 26, 0.75)
end)

------------------------------------------------------------ 空中 下＋強：おしりから ドスン！ 大きな 水柱
MoveFX._base.diveDuck = "slam"
H.DIVE.diveDuck = {
	build = function(_add, _f) end,
	trail = function(pos, _f)
		if rnd() < 0.4 then
			feathers(pos + V(0, 1.4, 0), 1, 3, 6, 0.6, nil, 0.45)
		end
		K.oval(pos + V(0, 1.6, 0), 1.3, 0.35, 0.4, 0.12, WHITE, 0.2, 0.12)
	end,
	land = function(at, _f)
		pillar(at, 8.5, 2.6, 0.62)
		for s = -1, 1, 2 do
			task.delay(0.06, pillar, at + V(s * 3.4, 0, -0.4), 4.6, 1.5, 0.5)
			task.delay(0.12, crown, at + V(s * 5.8, 0, 0), 1.4)
		end
		drops(at + V(0, 1, 0.3), 14, 0.6, 16, 24, 0.8)
		K.oval(at + V(0, 0.2, 0.7), 2, 0.25, 9, 0.9, SKY, 0.5, 0.3)
	end,
	snd = { "swing", 1.5, "bigSplash", 1.1 },
}

------------------------------------------------------------ 奥義：ひよこ大行進 → 朝日 → 巨大な 卵
MoveFX.ULTS.duckUlt = {
	melee = true,
	pre = function(m, b, f, t)
		local g = K.ground(m, b)
		feathers(b, 14, 14, 13, 1.1)
		for i = 0, 3 do
			task.delay(t * i * 0.22, runner, g + V(-f * (9 - i), 0, -1.5 - i * 0.5), f, 13, 0.75, 1)
		end
	end,
	wave = function(m, b, f, r, i)
		local g = K.ground(m, b)
		for j = 0, 2 do
			runner(g + V(-f * (5 + j * 2.2 + rnd()), 0, -0.8 - j * 0.9), f, 17, 0.62 + 0.18 * ((i + j) % 3), 0.75)
		end
		feathers(b + V(f * 2.4, 0.6, 0.3), 6, 14, 12, 0.8, f)
		if i % 2 == 1 then
			crown(g + V(f * r * 0.8, 0, 0), 2.2, 0.42)
			drops(g + V(f * r * 0.8, 0.5, 0.2), 6, 0.55, 12, 18, 0.6)
		end
	end,
	fin = function(m, _c, b, f, _r)
		local p = rootPos(m, b) + V(f * 1.2, 1.4, 0.6)
		voice(p, f, 5, 4.2)
		task.delay(0.2, function()
			local g = K.ground(m, b)
			for s = -1, 1, 2 do
				for i = 1, 3 do
					task.delay(i * 0.05, pillar, g + V(f * 3 + s * i * 3.6, 0, -1), 8 - i * 1.6, 1.8, 0.6)
				end
			end
			feathers(g + V(f * 3, 3, 0.4), 22, 24, 20, 1.5, nil, 0.62)
		end)
	end,
}
Show.COLORS.duckUlt = { rgb(255, 214, 84), rgb(255, 244, 196), rgb(44, 118, 200) }
Show.TYPES.duckUlt = {
	at = 0.2,
	-- 朝日が のぼる（まわりに 光の 花びら）
	emblem = function(p: Vector3, g: Vector3, _f: number, t: number, _c: any)
		local o = V(p.X, g.Y, p.Z - 9)
		local sun = H.disc(o, 17, rgb(255, 176, 50), 0)
		local glow = H.disc(o - V(0, 0, 0.4), 22, rgb(255, 226, 120), 0.45)
		local rays = {}
		for i = 1, 14 do
			local q = H.part(V(3.2, 1.5, 0.2), CN(o), rgb(255, 214, 90), Enum.PartType.Ball)
			table.insert(rays, q)
		end
		anim(t + 0.5, function(u)
			local x = u * (t + 0.5)
			local y = -6 + 13.5 * out(x / 0.9)
			local fade_ = tail(u, 0.85)
			local at = o + V(0, y, 0)
			sun.CFrame, sun.Transparency = CN(at) * A(0, math.pi / 2, 0), fade_
			glow.CFrame, glow.Transparency = CN(at - V(0, 0, 0.4)) * A(0, math.pi / 2, 0), 0.5 + 0.5 * fade_
			for i, q in rays do
				local a = i / #rays * math.pi * 2 + x * 0.5
				q.CFrame = CN(at + V(math.cos(a), math.sin(a), 0) * (11.6 + 0.5 * math.sin(x * 7 + i * math.pi))) * A(0, 0, a)
				q.Transparency = 0.1 + 0.9 * fade_
			end
		end, function()
			sun:Destroy()
			glow:Destroy()
			for _, q in rays do
				q:Destroy()
			end
		end)
	end,
	beat = function(p: Vector3, g: Vector3, f: number, i: number, _c: any)
		local s = i % 2 == 0 and 1 or -1
		pillar(g + V(s * (4.5 + i * 1.3), 0, -2), 5 + i * 0.7, 1.7, 0.5)
		runner(g + V(-s * 13, 0, -3), s, 26, 1.25, 0.9)
		feathers(p + V(0, 5, -1), 4, 22, 4, 1.1, nil, 0.7)
	end,
	-- 巨大な 卵が おちて われる
	sig = function(g: Vector3, p: Vector3, f: number, _c: any)
		run("duckfx", "Egg", 5.4, 0.2, function(u)
			return CN(g + V(0, 30 - 24.6 * u * u, -2.2)) * A(0, 0, math.sin(u * 20) * 0.05), V(1 - 0.08 * u, 1 + 0.12 * u, 1)
		end)
		task.delay(0.2, function()
			hatch(g - V(0, 0, 2.2), 5.4, 1.35, f)
			crown(g - V(0, 0, 9.5), 7.5, 0.8)
			drops(p + V(0, 1, 0.4), 22, 1.05, 26, 34, 1.1)
			feathers(p + V(0, 5, 0), 16, 26, 16, 1.7, nil, 0.85)
		end)
	end,
}

------------------------------------------------------------ 当たり・へんしんが とける とき
-- ぽんっ：まるい 玉が 輪に なって はじける（とがった 光の かわり）
local function puff(c: Vector3, r: number, col: Color3)
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2 + 0.3
		local d = V(math.cos(a), math.sin(a), 0)
		local s = r * (i % 2 == 0 and 0.5 or 0.36)
		local p = H.part(V(s, s, s), CN(c + d * r * 0.4), i % 2 == 0 and WHITE or col, Enum.PartType.Ball, Enum.Material.SmoothPlastic)
		H.fade(p, 0.24, { CFrame = CN(c + d * r * 1.25), Size = V(0.06, 0.06, 0.06) }, Enum.EasingStyle.Quart)
	end
	local m = H.part(V(r * 0.7, r * 0.7, r * 0.3), CN(c), WHITE, Enum.PartType.Ball)
	H.fade(m, 0.12, { Size = V(r * 1.5, r * 1.5, 0.1) }, Enum.EasingStyle.Quart)
end
function Duck.impact(c: Vector3, heavy: boolean, dir: Vector3?)
	local f = dir and dir.X < 0 and -1 or 1
	feathers(c + V(0, 0, 0.6), heavy and 7 or 3, heavy and 17 or 11, heavy and 12 or 8, heavy and 0.8 or 0.5, f, heavy and 0.55 or 0.4)
	K.oval(c + V(0, 0, 0.7), 0.4, 0.4, heavy and 2.6 or 1.5, heavy and 2.6 or 1.5, heavy and YEL or WHITE, 0.24, heavy and 0.26 or 0.16)
	puff(c + V(0, 0, 0.9), heavy and 1.9 or 1.15, heavy and YEL or SKY)
	if heavy then
		drops(c, 7, 0.45, 15, 13, 0.55, f)
	end
end
-- 羽が ぶわっと 舞って、もとの ひよこに もどる
function Duck.shed(at: Vector3)
	for i = 0, 2 do
		task.delay(i * 0.06, feathers, at + V(0, 0.6 - i * 0.5, 0.8), 12, 15 + i * 5, 12, 1.3, nil, 0.6)
	end
	K.oval(at, 1, 1, 4.6, 4.6, YEL, 0.34, 0.24)
	for i = 0, 5 do
		local a = i * math.pi / 3 + 0.4
		run("duckfx", "Feather", 0.8, 0.5, function(u)
			local q = a + u * 4
			return CN(at + V(math.cos(q) * 2.4, math.sin(q) * 2.4, 1)) * A(0, 0, q), nil, tail(u, 0.6)
		end)
	end
end

------------------------------------------------------------ 音：{ わざの はじまりからの 時間（当たりの しゅんかん ＝ 0）, 音, 高さ, 大きさ }
Duck.SND = {
	duck1 = { { -0.02, "slap", 1.15, 0.6 }, { 0, "piyo", 1.1, 0.4 } },
	duck2 = { { -0.02, "slap", 1.28, 0.6 } },
	duck3 = { { 0, "slap", 0.82, 0.95 }, { 0.02, "squeak", 1.2, 0.5 } },
	duckSide = { { -0.03, "quack", 0.95, 1.1 } },
	duckUp = { { 0, "splash", 1.15, 0.8 }, { 0.04, "piyo", 1.25, 0.6 } },
	duckPounce = { { 0, "splash", 0.95, 0.9 }, { 0, "quack2", 1.15, 0.7 } },
	duckSpin = { { -0.04, "squeak", 0.85, 0.7 }, { 0.02, "splash", 1.05, 0.8 } },
	duckSlam = { { -0.14, "squeak", 0.7, 0.4 }, { 0.09, "egg", 0.9, 1 }, { 0.12, "splash", 0.8, 0.8 }, { 0.22, "piyo", 1.1, 0.9 } },
	duckRise = { { 0, "splash", 1.2, 0.8 }, { 0.05, "quack2", 1.3, 0.6 } },
	duckLow = { { 0, "splash", 1.4, 0.6 }, { 0, "slap", 1, 0.5 } },
	duckLow2 = { { 0, "splash", 1.1, 0.8 }, { 0.05, "quack2", 1.05, 0.5 } },
	duckDownSm = { { 0, "bigSplash", 1.35, 0.7 }, { 0, "slap", 0.7, 0.9 } },
	duckUpSm = { { 0, "bigSplash", 1.2, 0.8 }, { 0.12, "piyo", 1.2, 0.8 } },
	diveDuck = { { -0.05, "quack2", 1.2, 0.8 } },
	duckUlt = { { -0.26, "piyo", 1.2, 0.9 }, { -0.1, "quack2", 1.1, 1 } },
}
Duck.WORDS = { "QUACK!", "SPLASH!", "PECK!" }
Duck.name = function(fx: string): string
	if fx == "diveClaw" then
		return "diveDuck"
	end
	local d = "duck" .. string.sub(fx, 6)
	return if string.sub(fx, 1, 5) == "beast" and (R[d] or MoveFX.ULTS[d]) then d else fx
end
return Duck
