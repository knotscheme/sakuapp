--!strict
-- 下段こうげき と 上・下スマッシュの エフェクト（タイプごと）。見た目だけ。部品は RichFX / ClockFX / OniFX の もの
local Theme = require(script.Parent:WaitForChild("FxTheme"))
local task = Theme.task
local MoveFX: any = require(script.Parent:WaitForChild("MoveFX"))
local RichFX: any = require(script.Parent:WaitForChild("RichFX"))
require(script.Parent:WaitForChild("ClockFX"))
require(script.Parent:WaitForChild("OniFX"))
require(script.Parent:WaitForChild("HeroineFX")) -- メロディ・パピヨン・ミラーの ぶんは こちらに ある
local H, K = MoveFX._h, MoveFX._r
local V, A = Vector3.new, CFrame.Angles
local rgb, rnd, rad = Color3.fromRGB, math.random, math.rad
local WHITE, MAT = Color3.new(1, 1, 1), Enum.Material
local BALL = Enum.PartType.Ball
type C2 = { Color3 }
local COL: { [string]: C2 } = {
	beast = { rgb(90, 200, 255), rgb(30, 90, 230) }, flame = { rgb(255, 170, 50), rgb(255, 90, 30) }, magnet = { rgb(255, 60, 80), rgb(70, 140, 255) },
	plant = { rgb(90, 220, 90), rgb(255, 130, 180) }, rock = { rgb(190, 150, 110), rgb(255, 170, 70) }, ice = { rgb(150, 230, 255), rgb(70, 150, 255) },
	volt = { rgb(255, 230, 60), rgb(90, 160, 255) }, slime = { rgb(110, 230, 60), rgb(215, 255, 110) }, wind = { rgb(130, 255, 210), rgb(40, 200, 160) },
	galaxy = { rgb(170, 130, 255), rgb(255, 225, 130) }, shadow = { rgb(190, 70, 255), rgb(255, 60, 140) }, chrono = { rgb(90, 225, 255), rgb(255, 205, 100) },
	oni = { rgb(255, 122, 36), rgb(200, 30, 34) },
}
local FLAT = A(rad(-74), 0, 0) -- 地面に ねかせる

local function r1(): number
	return rnd() * 2 - 1
end
local function pos(m: Model?, b: Vector3): Vector3
	local r = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
	return r and r.Position + Theme.back() or b
end
local function limb(m: Model?, n: string, b: Vector3): Vector3
	local r = m and m:FindFirstChild(n) :: BasePart?
	return r and r.Position or b
end
local function every(n: number, gap: number, fn: (number) -> ())
	for i = 0, n - 1 do
		task.delay(i * gap, fn, i)
	end
end
-- 右左 どちらにも
local function both(fn: (number) -> ())
	fn(1)
	fn(-1)
end
-- 足もとを はらう 光：地面すれすれの ひらたい 弧（奥から 手前を とおって 前へ）
local function sweep(m: Model?, b: Vector3, f: number, r: number, job: string, w: number, full: boolean?, t: number?)
	local c = COL[job]
	local g = K.ground(m, b) + V(f * (full and 0.3 or 1), 0.55, 0.5)
	local a0, a1 = full and -200 or -150, full and 150 or 35
	K.arc(g, r * 1.5, r * 0.4, 0, a0, a1, w, c[1], 0.06, t or 0.26, f, WHITE)
	K.arc(g - V(0, 0.12, 0.2), r * 1.72, r * 0.5, 0, a0 + 10, a1 - 10, w * 0.4, c[2], 0.075, (t or 0.26) + 0.05, f)
	H.dust(K.ground(m, b) + V(f, 0, 0), f, full and 7 or 4, 0.7)
end
local function trail(name: string, job: string, w: number, foot: boolean?): any
	return function(m: Model?, _b: Vector3, _f: number, mv: any)
		H.limbTrail(m, name, w, foot and H.FOOT or V(0, -0.3, 0), COL[job][1], mv.Startup + mv.Active + 0.1, 0.16, mv.Startup * 0.7, COL[job][2])
	end
end
local function trails(a: any, b2: any): any
	return function(...)
		a(...)
		b2(...)
	end
end

local R = MoveFX.RICH
local function def(job: string, name: string, pre: any, hit: any)
	local old = pre
	if job == "chrono" and R.chrono1 then
		-- 針の剣を 手に もつ（chrono1 の はじまりが 出して くれる）
		pre = function(m, b, f, mv)
			R.chrono1.pre(m, b, f, mv)
			if old then
				old(m, b, f, mv)
			end
		end
	end
	R[job .. name] = { pre = pre, hit = hit }
	MoveFX._base[job .. name] = ({ Low = job == "flame" and "flameKick" or "kick", Low2 = job == "flame" and "flameKick" or "smash", DownSm = job == "flame" and "burst" or "smash", UpSm = job == "flame" and "pillar" or "punchUp" } :: any)[name]
end
if MoveFX._base then
	for _, n in { "Low", "Low2", "DownSm", "UpSm" } do
		MoveFX._base["beast" .. n] = "slash"
	end
end

------------------------------------------------------------ ビースト：3本の ツメあと
local function claws(c: Vector3, rx: number, ry: number, a0: number, a1: number, w: number, f: number, t: number?)
	for i = -1, 1 do
		K.arc(c + V(0, i * 0.42, 0.1 * i), rx * (1 - math.abs(i) * 0.08), ry, 0, a0, a1, w, i == 0 and COL.beast[1] or COL.beast[2], 0.05, t or 0.22, f, WHITE)
	end
end
local RHAND, LHAND = trail("RightHand", "beast", 0.28), trail("LeftHand", "beast", 0.28)
def("beast", "Low", RHAND, function(m, c, b, f, r)
	claws(K.ground(m, b) + V(f * 1.6, 0.9, 0.5), r * 1.3, r * 0.34, -150, 40, 0.42, f)
	H.dust(K.ground(m, b) + V(f * 2, 0, 0), f, 5, 0.7)
end)
def("beast", "Low2", trails(RHAND, trail("RightFoot", "beast", 0.34, true)), function(m, _c, b, f, r, mv)
	every(3, mv.Active / 3, function(i)
		local p = K.ground(m, pos(m, b)) + V(f * 0.6, 0.8, 0.5)
		claws(p, r * (1.25 + i * 0.16), r * 0.4, -200, 150, 0.5, i % 2 == 0 and f or -f, 0.24)
		H.dust(p, -f, 5, 0.9)
	end)
	H.sparks(b + V(f * 2, -1.8, 0), COL.beast[1], 16, 36, 0.8)
end)
def("beast", "DownSm", trails(RHAND, LHAND), function(m, _c, b, _f, r)
	local g = K.ground(m, b)
	both(function(s)
		claws(g + V(s * 1.6, 1.5, 0.5), r * 0.92, r * 0.62, 100, -30, 0.8, s, 0.3)
		K.slabs(g + V(s * 1.6, 0, 0), s, 3.4, 4, 1.7, COL.beast[1])
		H.dust(g, s, 9, 1.2)
	end)
	H.impactStar(g + V(0, 0.8, 0), 2.6, COL.beast[1], V(0, 1, 0))
end)
def("beast", "UpSm", trails(RHAND, LHAND), function(m, _c, b, f, r)
	local p = b + V(f * 0.5, 2.4, 0.5)
	claws(p, r * 1.25, r * 1.35, -30, 165, 0.85, f, 0.3)
	claws(p + V(0, 0.2, -0.2), r * 1.1, r * 1.2, 210, 15, 0.6, f, 0.32)
	H.halo(p + V(0, r * 0.9, 0), 1.2, r * 2.6, COL.beast[1], 0.3)
	H.dust(K.ground(m, b), 0, 9, 1)
end)

------------------------------------------------------------ フレイム
def("flame", "Low", trail("RightFoot", "flame", 0.34, true), function(m, _c, b, f, r)
	local g = K.ground(m, b)
	sweep(m, b, f, r, "flame", 0.6)
	every(4, 0.03, function(i)
		K.tongue(g + V(f * (1.6 + i * 0.9), 0.1, 0.3), V(f * 0.7, 1.3 + rnd() * 0.5, 0), 0.9, K.FIRE[i % 2 == 0 and 2 or 3], 0.3, 0, V(0, 0.7, 0))
	end)
end)
def("flame", "Low2", trail("RightFoot", "flame", 0.42, true), function(m, _c, b, f, r, mv)
	local g = K.ground(m, b)
	every(3, mv.Active / 3, function(i)
		sweep(m, pos(m, b), i % 2 == 0 and f or -f, r * (0.95 + i * 0.1), "flame", 0.85, true, 0.3)
	end)
	-- 炎の 輪が 地面に のこる
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		task.delay(i * 0.012, function()
			K.tongue(g + V(f * 0.3 + math.cos(a) * r * 1.35, 0.1, math.sin(a) * 1.1), V(math.cos(a) * 0.5, 1.5 + rnd() * 0.9, 0), 1.1, K.FIRE[i % 3 == 0 and 2 or 3], 0.4, 0, V(0, 0.9, 0))
		end)
	end
	K.toss(g + V(f * 2, 0.5, 0), 8, 0.22, K.FIRE[2], MAT.Neon, 5, 4, 0.6)
end)
def("flame", "DownSm", trails(trail("RightHand", "flame", 0.4), trail("LeftHand", "flame", 0.4)), function(m, _c, b, _f, r)
	local g = K.ground(m, b)
	K.explode(g + V(0, 0.8, 0), 1.7, 3)
	both(function(s)
		for i = 1, 4 do
			task.delay(i * 0.035, function()
				local at = g + V(s * i * r * 0.27, 0, 0)
				K.tongue(at, V(s * 0.9, 4.4 - i * 0.55, 0), 1.9, K.FIRE[4], 0.4, -0.2, V(0, 1.2, 0))
				K.tongue(at, V(s * 0.6, 2.8 - i * 0.35, 0), 1.2, K.FIRE[2], 0.34, 0.2, V(0, 0.9, 0))
			end)
		end
		H.dust(g, s, 6, 1)
	end)
	K.oval(g + V(0, 0.2, 0.7), 0.8, 0.2, r * 1.4, 0.9, K.FIRE[2], 0.34, 0.4)
end)
def("flame", "UpSm", trails(trail("RightHand", "flame", 0.4), trail("LeftHand", "flame", 0.4)), function(_m, _c, b, f, r)
	local p = b + V(f * 0.4, 3.9, 0.3)
	K.explode(p + V(0, 0.4, 0), r * 0.62, 5)
	for i = -3, 3 do
		local a = rad(90 - i * 26)
		K.tongue(p, V(math.cos(a), math.sin(a), 0) * r * 1.25, 1.7, K.FIRE[math.abs(i) % 2 == 0 and 3 or 4], 0.4, -0.1, V(0, 1, 0))
		K.tongue(p, V(math.cos(a), math.sin(a), 0) * r * 0.8, 1.1, K.FIRE[2], 0.34, 0.2, V(0, 0.8, 0))
	end
end)

------------------------------------------------------------ マグネット
def("magnet", "Low", trail("RightHand", "magnet", 0.3), function(m, c, b, f, r)
	local g = K.ground(m, b)
	K.oval(g + V(f * 1.8, 0.9, 0.4), 0.3, 0.7, 0.9, 2.2, COL.magnet[1], 0.24, 0.32)
	K.oval(g + V(f * 2.8, 0.9, 0.3), 0.3, 0.6, 0.8, 1.8, COL.magnet[2], 0.24, 0.28)
	K.scrap(g + V(f * 2.4, 0.5, 0), 5, 3, false, 0.2, f)
	K.magArcs(c, 1.6, 3)
end)
def("magnet", "Low2", function(m, b, f, mv)
	-- 鉄くずが 相手の 足もとへ あつまる
	local g = K.ground(m, b) + V(f * 4.6, 0.5, 0)
	K.scrap(g, 12, 5, true, mv.Startup * 0.9)
	every(3, mv.Startup / 4, function()
		H.bolt(limb(m, "RightHand", b), g + V(r1(), 0, 0), COL.magnet[2], 6, 0.7, 0.09)
	end)
end, function(m, _c, b, f, r)
	local g = K.ground(m, b)
	every(5, 0.032, function(i)
		K.oval(g + V(f * (6.4 - i * 1.15), 0.8, 0.4), 0.7, 1.7, 0.25, 0.7, i % 2 == 0 and COL.magnet[1] or COL.magnet[2], 0.26, 0.34)
	end)
	K.scrap(g + V(f * 1.4, 0.6, 0), 14, 7, true, 0.24, f)
	K.fieldLines(g + V(f * 3.6, 0.8, 0), r * 0.9, 0.28, false)
	H.dust(g + V(f * 4, 0, 0), -f, 8, 0.9)
end)
def("magnet", "DownSm", function(m, b, _f, mv)
	K.scrap(b - V(0, 0.8, 0), 14, 6, true, mv.Startup * 0.85)
end, function(m, _c, b, f, r)
	local p = b - V(0, 0.6, 0)
	both(function(s)
		local col = s == f and COL.magnet[1] or COL.magnet[2]
		every(4, 0.03, function(i)
			K.oval(p + V(s * (1.4 + i * r * 0.24), 0, 0.3), 0.5, 1.2, 1.1 + i * 0.2, 3 + i * 0.5, col, 0.28, 0.42)
		end)
		K.scrap(p + V(s * 1.4, 0, 0), 9, 7, false, 0.28, s)
		H.dust(K.ground(m, b), s, 7, 1)
	end)
	K.magArcs(p, r * 0.8, 8)
	H.impactStar(p, 2, WHITE)
end)
def("magnet", "UpSm", function(m, b, _f, mv)
	K.scrap(b + V(0, 4.4, 0), 16, 6, true, mv.Startup * 0.85)
end, function(_m, _c, b, f, r)
	every(5, 0.028, function(i)
		K.oval(b + V(f * 0.4, 1.8 + i * 1.15, 0.3), 0.7, 0.2, 2.2 + i * 0.35, 0.7, i % 2 == 0 and COL.magnet[1] or COL.magnet[2], 0.3, 0.36)
	end)
	K.scrap(b + V(f * 0.4, 4.6, 0), 20, r * 1.8, false, 0.32)
	K.fieldLines(b + V(f * 0.4, 4, 0), r, 0.3, true)
	K.magArcs(b + V(f * 0.4, 4.4, 0), r * 0.9, 6)
end)

------------------------------------------------------------ プラント
def("plant", "Low", nil, function(m, _c, b, f, r)
	local g = K.ground(m, b)
	K.vine(b + V(f * 1.2, -1, 0), g + V(f * (3.6 + r), 0.5, 0), -0.9, 0.42, 0.045, 0.1)
	K.arc(g + V(f * 2, 0.5, 0.4), r * 2, r * 0.5, 0, -140, 25, 0.5, COL.plant[1], 0.05, 0.24, f)
	K.leaves(g + V(f * 5, 0.8, 0), 6, 1.8, f)
end)
def("plant", "Low2", trail("RightHand", "plant", 0.3), function(m, _c, b, f, r)
	local g = K.ground(m, b)
	-- 根っこが 地面を はしって、足に からみつく
	every(6, 0.018, function(i)
		H.dust(g + V(f * (1.4 + i * 0.9), 0, 0), f, 2, 0.6)
	end)
	for i = 0, 3 do
		local x = 3.6 + i * 1.15
		task.delay(0.03 + i * 0.02, K.vine, g + V(f * x, -0.4, 0.3 * r1()), g + V(f * (x + (i % 2 == 0 and 0.9 or -0.7)), 2.2 - math.abs(i - 1.5) * 0.4, 0.2), i % 2 == 0 and 1 or -1, 0.55, 0.06, 0.3, true)
	end
	task.delay(0.08, K.leaves, g + V(f * 5.4, 1, 0), 10, r)
end)
def("plant", "DownSm", nil, function(m, _c, b, _f, r)
	local g = K.ground(m, b)
	both(function(s)
		K.vine(b + V(s * 0.8, -0.6, 0), g + V(s * r * 1.15, 0.7, 0.2), 1.5, 0.7, 0.05, 0.22, true)
		for i = 1, 4 do
			K.spike(g + V(s * i * r * 0.27, -0.3, 0), 90 - s * (18 + i * 5), 2.5 - i * 0.2, 0.7, i % 2 == 0 and rgb(220, 60, 100) or COL.plant[1], MAT.SmoothPlastic, 0, 0.18, i * 0.025)
		end
		H.dust(g, s, 6, 0.9)
	end)
	K.leaves(b - V(0, 1, 0), 18, r, nil)
	K.leaves(b - V(0, 1, 0), 8, r, nil, COL.plant[2])
end)
def("plant", "UpSm", nil, function(m, _c, b, f, r)
	local g = K.ground(m, b)
	K.vine(g + V(f * 0.4, 0, -0.4), b + V(f * 0.4, 3.4, -0.2), 0.5, 0.8, 0.05, 0.3)
	task.delay(0.05, function()
		K.flower(b + V(f * 0.4, 4.6, 0.3), r * 0.85, 0.3)
		H.halo(b + V(f * 0.4, 4.6, 0), 1.2, r * 2.8, COL.plant[2], 0.34)
		K.leaves(b + V(f * 0.4, 4.6, 0), 18, r * 1.2, nil, COL.plant[2])
	end)
end)

------------------------------------------------------------ ロック
local function stones(c: Vector3, n: number, s: number, vx: number, vy: number, f: number?)
	K.toss(c, n, s, rgb(122, 108, 96), MAT.Slate, vx, vy, 0.65, nil, f)
end
def("rock", "Low", trail("RightHand", "rock", 0.4), function(m, _c, b, f)
	local g = K.ground(m, b)
	K.slabs(g + V(f * 2, 0, 0), f, 2.4, 3, 1.3, COL.rock[2])
	stones(g + V(f * 2.4, 0.5, 0.2), 6, 0.5, 4, 3, f)
	K.oval(g + V(f * 2.6, 0.3, 0.7), 0.5, 0.14, 2.6, 0.5, COL.rock[2], 0.26, 0.32)
	H.dust(g + V(f * 2, 0, 0), f, 7, 0.9)
end)
def("rock", "Low2", trails(trail("RightHand", "rock", 0.5), trail("LeftHand", "rock", 0.5)), function(m, _c, b, f)
	local g = K.ground(m, b) + V(f * 1.8, 0, 0)
	K.quake(g, 4.4)
	-- 地面の 波が 前へ はしる
	K.slabs(g + V(f * 0.5, 0, 0), f, 6.4, 7, 2.4, COL.rock[2])
	every(5, 0.035, function(i)
		stones(g + V(f * (1 + i * 1.2), 0.4, 0.3), 3, 0.6, 2.4, 3.4, f)
		H.dust(g + V(f * (1 + i * 1.2), 0, 0), f, 3, 1)
	end)
	H.impactStar(g + V(0, 0.6, 0), 2.6, COL.rock[2], V(f * 0.6, 1, 0))
end)
def("rock", "DownSm", trails(trail("RightHand", "rock", 0.5), trail("LeftHand", "rock", 0.5)), function(m, _c, b, _f, r)
	local g = K.ground(m, b)
	K.quake(g, r)
	both(function(s)
		K.slabs(g + V(s * 1.2, 0, 0), s, r * 1.1, 6, 3.3, COL.rock[2])
		stones(g + V(s * 2, 0.6, 0.3), 8, 0.8, 6, 5, s)
		H.dust(g, s, 10, 1.4)
	end)
	H.impactStar(g + V(0, 0.8, 0), 3.4, COL.rock[2], V(0, 1, 0))
end)
def("rock", "UpSm", function(m, b, _f, mv)
	every(4, mv.Startup / 5, function()
		stones(K.ground(m, b) + V(r1() * 2.4, 0.2, 0.3), 2, 0.45, 0.6, 1.8)
	end)
end, function(m, _c, b, f, r)
	local g = K.ground(m, b)
	-- 地面から 岩の 柱が つき上がる
	for i = -2, 2 do
		K.spike(g + V(f * 0.5 + i * 1.05, -0.4, -0.4), 90 - i * 7, 8.6 - math.abs(i) * 1.8, 1.9, i % 2 == 0 and rgb(122, 108, 96) or rgb(104, 92, 84), MAT.Slate, 0, 0.26, math.abs(i) * 0.02)
	end
	stones(b + V(f * 0.5, 4.4, 0.3), 12, 0.8, r * 1.8, 5)
	H.halo(b + V(f * 0.5, 4.6, 0), 1.2, r * 2.6, COL.rock[2], 0.3)
	K.quake(g, 3.2)
end)

------------------------------------------------------------ アイス
def("ice", "Low", trail("RightHand", "ice", 0.26), function(m, _c, b, f, r)
	local g = K.ground(m, b)
	K.crystals(g + V(f * 2.4, 0.7, 0.2), f > 0 and 4 or 176, 7, 3, r * 1.5, 0.55, 0.1)
	K.snow(g + V(f * 4, 0.8, 0), 6, 1.6)
end)
def("ice", "Low2", trail("RightFoot", "ice", 0.4, true), function(m, _c, b, f, r, mv)
	-- すべった あとに 氷の 道
	every(6, mv.Active / 5, function(i)
		local g = K.ground(m, pos(m, b))
		local p = H.part(V(2, 0.1, 2.2), CFrame.new(g + V(-f * 0.6, 0.05, 0)), COL.ice[1], nil, MAT.Glass)
		p.Transparency = 0.2
		H.fade(p, 0.7, { Size = V(2.1, 0.02, 2.4) })
		K.snow(g + V(f * 1.6, 0.7, 0), 3, 1.2)
		if i % 2 == 0 then
			K.crystals(g + V(-f * 0.6, -0.1, 0.2), 90 + f * 28, 16, 2, 1.7, 0.6, 0.18)
		end
	end)
	K.arc(b + V(f * 1.6, -1.7, 0.4), r * 1.5, r * 0.4, 0, -160, 30, 0.6, COL.ice[1], 0.06, 0.28, f, WHITE)
end)
def("ice", "DownSm", nil, function(m, _c, b, _f, r)
	local g = K.ground(m, b)
	for i = -4, 4 do
		if i ~= 0 then
			task.delay(math.abs(i) * 0.02, K.crystals, g + V(i * r * 0.2, -0.2, r1() * 0.4), 90 - i * 15, 8, 2, 3.4 - math.abs(i) * 0.25, 0.95, 0.2)
		end
	end
	K.flake(g + V(0, 1, 0.6), r * 0.8, 0.36)
	K.oval(g + V(0, 0.2, 0.7), 0.8, 0.2, r * 1.3, 0.8, COL.ice[1], 0.34, 0.4)
	K.snow(b - V(0, 1, 0), 14, r)
end)
def("ice", "UpSm", trail("RightHand", "ice", 0.32), function(_m, _c, b, f, r)
	local p = b + V(f * 0.5, 2.4, 0)
	K.crystals(p, 90, 34, 7, r * 1.7, 1, 0.22)
	task.delay(0.05, function()
		K.flake(p + V(0, r * 1.1, 0.7), r * 0.9, 0.4)
		K.snow(p + V(0, r, 0), 16, r * 1.1)
	end)
end)

------------------------------------------------------------ ボルト
def("volt", "Low", trail("RightFoot", "volt", 0.3, true), function(m, _c, b, f, r)
	local g = K.ground(m, b)
	K.zbolt(g + V(f * 0.8, 0.6, 0.3), g + V(f * (2 + r * 1.2), 0.7, 0.3), COL.volt[1], 6, 0.5, 0.14)
	sweep(m, b, f, r * 0.9, "volt", 0.4, false, 0.18)
end)
def("volt", "Low2", trail("RightFoot", "volt", 0.44, true), function(m, _c, b, f, r, mv)
	local last = K.ground(m, b) + V(-f * 1.5, 0.6, 0.3)
	every(5, mv.Active / 4, function(i)
		local g = K.ground(m, pos(m, b))
		local to = g + V(f * 2.4, i % 2 == 0 and 1.7 or 0.4, 0.3)
		K.zbolt(last, to, i % 2 == 0 and COL.volt[1] or COL.volt[2], 5, 0.7, 0.2, 0.34)
		last = to
		H.dust(g, -f, 2, 0.6)
	end)
	H.speedLines(b - V(0, 1.6, 0), f, COL.volt[1], 6, 9)
	H.sparks(b + V(f * r, -1.8, 0), COL.volt[1], 14, 38, 0.7)
end)
def("volt", "DownSm", nil, function(m, _c, b, _f, r)
	local g = K.ground(m, b)
	K.strike(g + V(0, 11, 0), g, 1.1)
	both(function(s)
		every(3, 0.045, function(i)
			K.zbolt(g + V(0, 0.4 + i * 0.5, 0.3), g + V(s * r * 1.25, 0.5 + i * 0.8, 0.3), i == 1 and COL.volt[2] or COL.volt[1], 8, 0.9, 0.18, 0.3)
		end)
		H.dust(g, s, 6, 0.9)
	end)
	K.oval(g + V(0, 0.25, 0.7), 0.8, 0.2, r * 1.35, 0.8, COL.volt[1], 0.3, 0.4)
	H.sparks(g + V(0, 1, 0), COL.volt[1], 22, 46, 0.8)
end)
def("volt", "UpSm", trail("RightFoot", "volt", 0.44, true), function(m, _c, b, f, r)
	local p = b + V(f * 0.4, 1.8, 0.5)
	K.arc(p, r * 1.25, r * 1.3, 0, -60, 190, 1, COL.volt[1], 0.055, 0.28, f, WHITE)
	K.arc(p, r * 1.45, r * 1.5, 0, -50, 180, 0.4, COL.volt[2], 0.065, 0.32, f)
	-- いなずまが 空へ のぼる
	for i = -1, 1 do
		K.zbolt(K.ground(m, b) + V(i * 0.7, 0.3, 0.2), b + V(f * 0.4 + i * 2.2, 8, 0.2), i == 0 and COL.volt[1] or COL.volt[2], 9, 1, 0.2, 0.36)
	end
end)

------------------------------------------------------------ スライム
local gooArm = RichFX.gooArm
def("slime", "Low", function(m, _b, _f, mv)
	gooArm(m, "Right", mv.Startup + mv.Active + 0.24, mv.Startup, mv.Active, 6.4, 66)
end, function(m, _c, b, f)
	K.splat(K.ground(m, b) + V(f * 5.6, 0.8, 0.2), 0.8, 5, f)
end)
def("slime", "Low2", nil, function(m, _c, b, f, r)
	local g = K.ground(m, b)
	sweep(m, b, f, r * 1.1, "slime", 0.8, true, 0.32)
	-- ぬるぬるの 波が 前へ
	every(6, 0.03, function(i)
		K.blob(g + V(f * (1.4 + i * 0.95), 0.2, 0.3), 1.7 - i * 0.12, V(f * 0.6, 0.35, 0), 0.5)
	end)
	K.toss(g + V(f * 3.4, 0.5, 0.3), 9, 0.45, COL.slime[1], MAT.Glass, 5, 3, 0.6, BALL, f)
end)
def("slime", "DownSm", nil, function(m, _c, b, _f, r)
	local g = K.ground(m, b)
	K.splat(g + V(0, 0.8, 0.3), 2, 12)
	both(function(s)
		for i = 1, 4 do
			task.delay(i * 0.028, K.blob, g + V(s * i * r * 0.25, 0.2, 0.2), 2.4 - i * 0.28, V(s * 0.6, 0.4, 0), 0.56)
		end
	end)
	K.oval(g + V(0, 0.2, 0.8), 1, 0.2, r * 1.4, 0.9, COL.slime[2], 0.36, 0.46)
end)
def("slime", "UpSm", function(m, _b, _f, mv)
	gooArm(m, "Right", mv.Startup + mv.Active + 0.28, mv.Startup, mv.Active, 6.2, 164)
	gooArm(m, "Left", mv.Startup + mv.Active + 0.28, mv.Startup, mv.Active, 6.2, 184)
end, function(_m, _c, b, f, r)
	K.splat(b + V(f * 0.8, 5.8, 0.3), r * 0.5, 14)
	H.halo(b + V(f * 0.8, 5.6, 0), 1.2, r * 2.6, COL.slime[2], 0.34)
	every(4, 0.03, function(i)
		K.blob(b + V(f * 0.8 + r1() * 1.6, 5 + i * 0.5, 0.2), 1.3, V(r1(), 0.9, 0), 0.42)
	end)
end)

------------------------------------------------------------ ウィンド
def("wind", "Low", trail("RightFoot", "wind", 0.34, true), function(m, _c, b, f, r)
	sweep(m, b, f, r, "wind", 0.55, true, 0.24)
	K.gust(K.ground(m, b) + V(f * 2, 0.7, 0), f, 4, 3)
end)
def("wind", "Low2", trail("RightFoot", "wind", 0.4, true), function(m, _c, b, f, r, mv)
	every(4, mv.Active / 4, function(i)
		sweep(m, pos(m, b), i % 2 == 0 and f or -f, r * (0.85 + i * 0.1), "wind", 0.6, true, 0.26)
	end)
	K.tornado(K.ground(m, b) + V(f * 1.4, 0, 0), 2.6, 1.6, r * 1.2, 0.36, f)
	K.gust(K.ground(m, b) + V(f * 2, 0.7, 0), f, 7, 5)
end)
def("wind", "DownSm", trails(trail("RightFoot", "wind", 0.4, true), trail("LeftFoot", "wind", 0.4, true)), function(m, _c, b, _f, r)
	both(function(s)
		-- 三日月の かまいたちが 左右へ とぶ
		for i = 0, 2 do
			task.delay(i * 0.035, function()
				K.arc(b + V(s * (0.6 + i * 1.1), -0.5, 0.4), r * 0.62, r * 0.55, 0, 70, -70, 0.8 - i * 0.12, COL.wind[1], 0.04, 0.28, s, WHITE)
			end)
		end
		K.gust(b + V(s * 2, -1, 0), s, 6, 4)
		H.dust(K.ground(m, b), s, 6, 0.9)
	end)
	H.halo(b - V(0, 0.8, 0), 1.2, r * 2.2, COL.wind[1], 0.3)
end)
def("wind", "UpSm", trail("RightFoot", "wind", 0.42, true), function(m, _c, b, f, r)
	K.tornado(K.ground(m, b), 8.6, 1.2, r * 1.15, 0.46, f)
	every(4, 0.035, function(i)
		K.arc(b + V(f * 0.3, 0.6 + i * 1.2, 0.4), r * (0.8 + i * 0.1), r * 0.34, 6, i * 110, i * 110 + 210, 0.6, COL.wind[1], 0.045, 0.26, f, WHITE)
	end)
end)

------------------------------------------------------------ ギャラクシー
def("galaxy", "Low", trail("RightHand", "galaxy", 0.28), function(m, _c, b, f)
	local g = K.ground(m, b)
	K.meteor(b + V(f * 0.8, 0.6, 0.3), g + V(f * 4.2, 0.6, 0.3), 0.8, 0.08)
	K.starDust(g + V(f * 3.6, 0.8, 0.2), 6, 1.6)
end)
def("galaxy", "Low2", function(_m, b, f, mv)
	K.starDust(b + V(f * 1.4, 2.6, 0), 8, 1.8)
end, function(m, _c, b, f, r)
	local at = K.ground(m, b) + V(f * 4.6, 0.7, 0.2)
	K.blackHole(at, 1.7, 0.36)
	K.oval(at - V(0, 0.4, -0.5), r * 1.3, 0.6, 0.5, 0.12, COL.galaxy[1], 0.34, 0.36)
	K.oval(at - V(0, 0.4, -0.5), r * 1.7, 0.8, 0.8, 0.2, COL.galaxy[2], 0.42, 0.2)
end)
def("galaxy", "DownSm", nil, function(m, _c, b, _f, r)
	local g = K.ground(m, b)
	both(function(s)
		-- 星が 左右の 地面に おちる
		K.meteor(b + V(s * 0.8, 4.4, 0.2), g + V(s * r * 0.75, 0.7, 0.2), 1.6, 0.09)
		task.delay(0.09, function()
			K.oval(g + V(s * r * 0.75, 0.3, 0.7), 0.6, 0.2, 3.2, 0.7, s > 0 and COL.galaxy[1] or COL.galaxy[2], 0.34, 0.4)
			K.starDust(g + V(s * r * 0.8, 1.4, 0.3), 7, 2)
		end)
		H.dust(g, s, 5, 0.9)
	end)
end)
def("galaxy", "UpSm", function(_m, b, f, _mv)
	K.starDust(b + V(f * 0.4, 1, 0), 9, 2.4)
end, function(_m, _c, b, f, r)
	local p = b + V(f * 0.4, 4.6, 0.3)
	K.star(p, r * 1.15, COL.galaxy[2], 0.42)
	H.halo(p, 1, r * 3, COL.galaxy[1], 0.36)
	K.oval(p, 0.8, 0.3, r * 1.5, r * 0.42, COL.galaxy[1], 0.4, 0.34, 18)
	K.starDust(p, 14, r * 1.2)
end)

------------------------------------------------------------ シャドウ
local function cutS(c: Vector3, rx: number, ry: number, a0: number, a1: number, w: number, f: number, t: number?)
	K.arc(c, rx, ry, 0, a0, a1, w, COL.shadow[1], 0.045, t or 0.26, f, rgb(24, 6, 40))
	K.arc(c + V(0, 0, 0.15), rx * 1.08, ry * 1.1, 0, a0, a1, w * 0.22, COL.shadow[2], 0.05, (t or 0.26) * 0.85, f, WHITE)
end
def("shadow", "Low", trail("RightHand", "shadow", 0.28), function(m, _c, b, f, r)
	cutS(K.ground(m, b) + V(f * 1.2, 0.7, 0.5), r * 1.5, r * 0.36, -160, 45, 0.6, f)
	K.ink(K.ground(m, b) + V(f * 2.4, 0.4, 0), 6, 0.6)
end)
def("shadow", "Low2", function(m, b, _f, _mv)
	-- 影に しずむ
	K.ink(K.ground(m, b) + V(0, 0.4, 0), 16, 1.1, 0.9)
	K.oval(K.ground(m, b) + V(0, 0.1, 0.6), 0.4, 0.1, 3, 0.6, COL.shadow[1], 0.3, 0.4)
end, function(m, _c, b, f, r, mv)
	every(4, mv.Active / 4, function(i)
		MoveFX.afterimage(m, rgb(120, 40, 200), V(-f * (0.8 + i * 0.4), 0, -0.4), 0.3, 0.5 + i * 0.08)
		K.ink(K.ground(m, pos(m, b)) + V(-f * 0.6, 0.3, 0), 4, 0.6)
	end)
	task.delay(mv.Active * 0.5, function()
		cutS(K.ground(m, pos(m, b)) + V(f * 0.8, 0.8, 0.5), r * 1.9, r * 0.44, -190, 50, 0.85, f, 0.32)
		K.eyes(pos(m, b) + V(f * 1.2, 0.4, 0), 0.5)
	end)
end)
def("shadow", "DownSm", trail("RightHand", "shadow", 0.32), function(m, _c, b, f, r)
	local p = K.ground(m, b) + V(0, 1.3, 0.5)
	both(function(s)
		cutS(p + V(s * 1.2, 0, 0), r * 0.95, r * 0.6, 75, -50, 0.95, s, 0.3)
		MoveFX.afterimage(m, rgb(120, 40, 200), V(s * 2.4, 0, -0.5), 0.32, 0.45)
	end)
	task.delay(0.05, function()
		cutS(p, r * 1.25, r * 0.4, -190, 170, 0.6, f, 0.3)
	end)
	K.ink(p - V(0, 0.8, 0), 18, 1.4, 1)
end)
def("shadow", "UpSm", trail("RightHand", "shadow", 0.34), function(m, _c, b, f, r)
	cutS(b + V(f * 0.4, 2.2, 0.5), r * 1.3, r * 1.35, -55, 175, 1.15, f, 0.32)
	task.delay(0.06, function()
		cutS(b + V(f * 0.4, 3, 0.2), r * 1.05, r * 1.15, -40, 190, 0.6, f, 0.3)
	end)
	K.ink(K.ground(m, b) + V(0, 0.5, 0), 12, 1, 2.2)
end)

------------------------------------------------------------ クロノ
def("chrono", "Low", nil, function(m, _c, b, f, r)
	local g = K.ground(m, b)
	K.arc(g + V(f * 1.2, 0.6, 0.5), r * 1.6, r * 0.38, 0, -160, 40, 0.6, COL.chrono[1], 0.055, 0.26, f, WHITE)
	K.arc(g + V(f * 1.2, 0.6, 0.6), r * 1.3, r * 0.3, 0, -160, 40, 0.18, COL.chrono[2], 0.06, 0.26, f)
	K.gears(g + V(f * 3, 0.8, 0), 3, 0.7, 3, 3, 0.5, f)
end)
def("chrono", "Low2", nil, function(m, _c, b, f, r)
	-- 地面に 大きな 文字ばん：ふんだ 足が 止まる
	local g = K.ground(m, b) + V(f * 4.2, 0.25, 0.3)
	K.dial(g, r * 1.25, 0.7, { tilt = FLAT, spin = 900 })
	K.oval(g + V(0, 0, 0.4), 0.6, 0.16, r * 1.4, 0.8, COL.chrono[2], 0.34, 0.3)
	for i = -2, 2 do
		K.spike(g + V(i * 1.1, -0.2, 0), 90 - i * 9, 2 - math.abs(i) * 0.3, 0.35, i % 2 == 0 and COL.chrono[1] or COL.chrono[2], MAT.Neon, 0.1, 0.16, math.abs(i) * 0.02)
	end
end)
def("chrono", "DownSm", nil, function(m, _c, b, f, r)
	local p = b - V(0, 0.8, 0)
	K.dial(p - V(0, 0, 0.8), r * 0.8, 0.5, {})
	both(function(s)
		-- 9時と 3時へ 針が のびる
		local put, ps = K.clockBlade(r * 1.25)
		put(K.clockAim(p + V(s * 0.6, 0, 0.4), s > 0 and 0 or 180))
		for _, q in ps do
			H.fade(q, 0.4, {})
		end
		K.clockCut(p + V(s * 1.2, 0, 0.3), r * 0.8, 60, -60, s, 0.7, 0.28)
		H.dust(K.ground(m, b), s, 5, 0.9)
	end)
end)
def("chrono", "UpSm", nil, function(_m, _c, b, f, r)
	local p = b + V(f * 0.4, 4.2, 0)
	K.dial(p - V(0, 0, 0.8), r * 0.95, 0.6, {})
	local put, ps = K.clockBlade(r * 1.6)
	put(K.clockAim(b + V(f * 0.4, 2, 0.4), 90))
	for _, q in ps do
		H.fade(q, 0.45, {})
	end
	-- 鐘の 音の 輪
	every(3, 0.07, function(i)
		H.halo(p, 1, r * (1.8 + i * 0.8), i % 2 == 0 and COL.chrono[2] or COL.chrono[1], 0.4)
	end)
	K.gears(p, 5, 0.9, 6, 5, 0.6)
end)

------------------------------------------------------------ オニ
def("oni", "Low", nil, function(m, _c, b, f, r)
	sweep(m, b, f, r, "oni", 0.8)
	K.oniRocks(K.ground(m, b) + V(f * 3, 0.5, 0.2), 4, 0.45, 8, 7, 0.5, f)
end)
def("oni", "Low2", function(m, b, f, mv)
	K.oniFlames(K.ground(m, b) + V(-f * 1.6, 0.6, 0.3), 6, 1, 1.8, 1)
end, function(m, _c, b, f, r)
	local g = K.ground(m, b)
	sweep(m, b, f, r * 1.2, "oni", 1.2, true, 0.36)
	K.oniTomoe(g + V(f * 1.2, 0.35, 0.6), r * 1.25, 0.55, { tilt = FLAT, turn = -260 })
	K.oniRocks(g + V(f * 3, 0.6, 0.2), 9, 0.6, 15, 9, 0.7, f)
	K.oniFlames(g + V(f * 3.4, 0.4, 0.3), 7, 1.6, 1.8, 1.1)
end)
def("oni", "DownSm", nil, function(m, _c, b, _f, r)
	local g = K.ground(m, b)
	K.oniSmash(g, r, 0)
	both(function(s)
		K.oniSplit(g + V(s * 0.6, 0, 0), s, r * 1.15, 4, 3, 0.26)
		K.oniFlames(g + V(s * r * 0.6, 0.3, 0.3), 5, 1.4, 2.4, 1.3)
	end)
	K.oniTomoe(g + V(0, 0.4, 0.8), r * 1.1, 0.6, { tilt = FLAT, turn = 160 })
	K.oniBeat(g + V(0, 1.4, 0.7), r * 0.8)
end)
def("oni", "UpSm", nil, function(m, _c, b, f, r)
	local p = b + V(f * 0.4, 2.2, 0.5)
	K.arc(p, r * 1.35, r * 1.4, 0, -70, 170, 1.5, COL.oni[2], 0.055, 0.34, f, COL.oni[1])
	K.arc(p + V(0, 0, 0.12), r * 1.45, r * 1.5, 0, -70, 170, 0.34, rgb(255, 205, 90), 0.06, 0.28, f, WHITE)
	K.firePillar(K.ground(m, b) + V(f * 0.4, 0, -0.6), 8, 1.7)
	K.oniBeat(b + V(f * 0.4, 5, 0.3), r * 1.1)
	K.oniTomoe(b + V(f * 0.4, 5, -0.4), r * 0.9, 0.5, { turn = -200 })
	K.oniRocks(K.ground(m, b) + V(0, 0.6, 0.2), 8, 0.6, 5, 26, 0.8)
end)

------------------------------------------------------------ ころんだ：足もとの すじ と、せなかの 土けむり
local Low = {}
function Low.trip(m: Model?, dur: number)
	local root = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local g = K.ground(m, root.Position)
	local f = root.CFrame.LookVector.X >= 0 and 1 or -1
	K.arc(g + V(f * 0.4, 0.6, 0.7), 2.2, 0.7, 0, 200, -40, 0.35, WHITE, 0.05, 0.22, f)
	task.delay(0.16, function()
		local p = K.ground(m, root.Position)
		H.dust(p, 1, 6, 0.9)
		H.dust(p, -1, 6, 0.9)
		K.oval(p + V(0, 0.15, 0.8), 0.6, 0.12, 3, 0.5, WHITE, 0.26, 0.2)
	end)
	-- 頭の上で 星が まわる
	local n = math.floor(math.max(0, dur - 0.35) / 0.06)
	for i = 0, n do
		task.delay(0.24 + i * 0.06, function()
			local head = m and m:FindFirstChild("Head") :: BasePart?
			if head then
				local a = i * 0.7
				for k = 0, 1 do
					local x = a + k * math.pi
					K.star(head.Position + V(math.cos(x) * 1.1, 0.9 + math.sin(x) * 0.2, 0.6 + math.sin(x) * 0.6), 0.36, rgb(255, 225, 90), 0.14)
				end
			end
		end)
	end
end

return Low
