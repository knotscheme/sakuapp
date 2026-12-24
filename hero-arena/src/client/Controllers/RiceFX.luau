--!strict
-- なかみナイショおにぎり（限定アバター）の エフェクト：具（うめ・さけ・こんぶ・ツナマヨ）と ごはん粒・のり・げた・炭火。見た目だけ。
-- 部品は Blender で つくった PassSets の onigirifx。うごかす 道具は DuckFX と おなじ もの
local Theme = require(script.Parent:WaitForChild("FxTheme"))
local task = Theme.task
local MoveFX: any = require(script.Parent:WaitForChild("MoveFX"))
local Show: any = require(script.Parent:WaitForChild("UltShow"))
local Kit: any = require(script.Parent:WaitForChild("DuckFX")).kit
local H, K = MoveFX._h, MoveFX._r
local run, rootPos, out, pop, tail, puff = Kit.run, Kit.rootPos, Kit.out, Kit.pop, Kit.tail, Kit.puff
local V, CN, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb, rnd, rad = Color3.fromRGB, math.random, math.rad
local WHITE, MAYO = Color3.new(1, 1, 1), rgb(255, 240, 190)
local RED, GOLD = rgb(236, 60, 70), rgb(255, 196, 96)
local FX = "onigirifx"
local Rice: any = {}

local function r1(): number
	return rnd() * 2 - 1
end
local function hand(m: Model?, b: Vector3, f: number): CFrame
	local h = m and m:FindFirstChild("RightHand") :: BasePart?
	return if h then h.CFrame + Theme.back() else CN(b + V(f * 1.5, 0.6, 0))
end

-- とびちる：name の 部品 n こ（vx … よこ、vy … 上、f … むき）
local function toss(name: string, c: Vector3, n: number, k: number, vx: number, vy: number, dur: number, f: number?, spin: number?)
	for _ = 1, n do
		local vel = V(f and f * vx * (0.2 + rnd() * 0.9) or r1() * vx, vy * (0.25 + rnd() * 0.85), 0)
		local life, z, a, w = dur * (0.75 + rnd() * 0.45), r1() * 1.1, rnd() * 6, (spin or 9) * r1()
		run(FX, name, k * (0.75 + rnd() * 0.5), life, function(u)
			local x = u * life
			return CN(c + vel * x + V(0, -21 * x * x, z)) * A(a, 0, a + w * x), nil, tail(u, 0.75)
		end)
	end
end
-- ごはん粒（変身中は こんがり）
local function grains(c: Vector3, n: number, vx: number, vy: number, dur: number, f: number?, k: number?)
	toss(if Rice.full then "GrainT" else "Grain", c, n, k or 0.26, vx, vy, dur, f)
end
-- マヨや うめの しる：まるい 玉が 飛んで ちいさく なる
local function blobs(c: Vector3, n: number, col: Color3, s: number, vx: number, vy: number, dur: number, f: number?)
	for _ = 1, n do
		local z = s * (0.6 + rnd() * 0.7)
		local p = H.part(V(z, z, z), CN(c + V(0, 0, 0.3)), col, Enum.PartType.Ball, Enum.Material.SmoothPlastic)
		p.Color = col -- 具の 色は かえない
		local vel = V(f and f * vx * (0.2 + rnd()) or r1() * vx, vy * (0.2 + rnd() * 0.9), 0)
		H.fade(p, dur * (0.8 + rnd() * 0.4), { CFrame = CN(c + vel * dur + V(0, -10 * dur * dur, 0.3)), Size = V(0.08, 0.08, 0.08) }, Enum.EasingStyle.Quad)
	end
end
-- 湯気：白い まるが もくもく あがる
local function steam(c: Vector3, n: number, w: number, s: number, dur: number)
	for i = 1, n do
		task.delay(i * 0.03, function()
			local z = s * (0.6 + rnd() * 0.6)
			local at = c + V(r1() * w, rnd() * 0.6, -0.6 + r1() * 0.5)
			local p = H.part(V(z, z, z) * 0.5, CN(at), WHITE, Enum.PartType.Ball, Enum.Material.SmoothPlastic)
			p.Transparency = 0.45
			H.fade(p, dur * (0.8 + rnd() * 0.5), { CFrame = CN(at + V(r1() * 0.8, 2.6 + rnd() * 2.4, 0)), Size = V(z, z, z) * 1.3 }, Enum.EasingStyle.Quad)
		end)
	end
end
-- 昆布の ムチ：a0 から a1（度）へ ふりぬく。きえるのは さいごだけ（形が 見える）
local function whip(c: Vector3, r: number, a0: number, a1: number, f: number, dur: number, tilt: CFrame?)
	local ccw = a1 > a0
	run(FX, "Whip", r, dur, function(u)
		local a = a0 + (a1 - a0) * out(u * 1.35)
		local cf = CN(c) * (tilt or CFrame.identity) * A(0, f > 0 and 0 or math.pi, 0)
		cf *= if ccw then A(0, 0, rad(a - 100)) else A(0, 0, rad(a + 100)) * A(math.pi, 0, 0)
		local s = 0.6 + 0.4 * out(u * 2)
		return cf, V(s, s, 1), tail(u, 0.72)
	end)
end
-- げたの うら「カランッ！」
local function geta(c: Vector3, k: number, dur: number, tilt: CFrame)
	run(FX, "Geta", k, dur, function(u)
		return CN(c) * tilt, Vector3.one * pop(u / 0.3), tail(u, 0.55)
	end)
end
-- 具が 1つ どさっと おちて はねる
local FILL = { "Ume", "Salmon", "Kombu", "Can" }
local SIZE = { Ume = 1.05, Salmon = 1.25, Kombu = 1.2, Can = 1.05 }
local function drop(g: Vector3, i: number, k: number)
	local n = FILL[(i - 1) % #FILL + 1]
	local s = SIZE[n] * k
	local w = r1() * 3
	run(FX, n, s, 0.8, function(u)
		local x = u * 0.8
		local y = if x < 0.26 then 13 * (1 - (x / 0.26) ^ 2) else 2.6 * math.abs(math.sin((x - 0.26) * 6.2)) * (1 - u)
		return CN(g + V((x > 0.26 and (x - 0.26) or 0) * w, y + s * 0.8, 0)) * A(0, 0, w * x), nil, tail(u, 0.82)
	end)
end

------------------------------------------------------------ わざ
local R = MoveFX.RICH
local function def(name: string, pre: any, hit: any)
	R["rice" .. name] = { pre = pre, hit = hit }
	MoveFX._base["rice" .. name] = MoveFX._base["rock" .. name] or "smash"
end

def("1", nil, function(_m, c, _b, f, r)
	K.oval(c + V(f * 0.6, 0, 0.5), 0.5, 0.7, r * 0.6, r * 0.9, WHITE, 0.2, 0.18)
	grains(c, 5, 13, 8, 0.45, f)
end)
def("2", nil, function(_m, c, _b, f, r)
	K.oval(c + V(f * 0.6, 0, 0.5), 0.5, 0.7, r * 0.6, r * 0.9, WHITE, 0.2, 0.18)
	grains(c, 5, 13, 11, 0.45, f)
end)
def("3", nil, function(_m, c, _b, f, r)
	geta(c + V(f * 0.9, 0.3, 0.5), r * 0.72, 0.34, A(0, f * 0.5, -f * 0.35))
	K.oval(c + V(f * 0.8, 0.2, 0), 0.6, 0.9, r * 0.85, r * 1.2, GOLD, 0.26, 0.18)
	grains(c, 6, 15, 10, 0.5, f)
end)
-- やき鮭の フルスイング：手に もった 切り身が そのまま バットに なる
def("Side", function(m, b, f, mv)
	local T = mv.Startup + mv.Active + 0.2
	run(FX, "Salmon", 1.75, T, function(u)
		return hand(m, b, f) * CN(0, -0.15, 0) * A(math.pi, 0, 0) * A(0, math.pi / 2, 0), Vector3.one * math.max(0.1, pop(u / 0.3)), tail(u, 0.88)
	end)
end, function(m, c, b, f, r)
	K.arc(b + V(f * 0.6, 0.4, 0.5), r * 1.35, r * 0.62, 0, -70, 62, 0.55, rgb(255, 150, 90), 0.05, 0.26, f, WHITE)
	grains(c, 6, 18, 9, 0.5, f)
	steam(c, 3, 0.8, 0.8, 0.45)
	K.oval(rootPos(m, b) + V(f * 3.4, 0.4, 0), 0.6, 0.9, r * 0.7, r, GOLD, 0.24, 0.16)
end)
-- 昆布の ムチを ふり上げる
def("Up", nil, function(m, _c, b, f, r)
	whip(b + V(f * 0.2, 1.1, 0.5), r * 1.35, -70, 100, f, 0.32)
	grains(K.ground(m, b) + V(f * 0.5, 0.4, 0), 4, 5, 18, 0.5)
end)
-- ツナマヨ缶：手の 中に 出て、とんで いく（玉の 見た目は Rice.proj）
def("Sp1", function(m, b, f, mv)
	run(FX, "Can", 1.05, mv.Startup, function(u)
		return hand(m, b, f) * CN(0, -0.6, 0), Vector3.one * math.max(0.1, pop(u / 0.4)), 0
	end)
end, function(m, _c, b, f)
	local p = rootPos(m, b) + V(f * 2.2, 0.8, 0.4)
	blobs(p, 5, MAYO, 0.6, 12, 7, 0.35, f)
	K.oval(p, 0.4, 0.4, 1.5, 1.9, MAYO, 0.2, 0.16)
end)
-- ごろごろ 転がる：ごはん粒と すなけむりが うしろへ
def("Sp2", nil, function(m, c, b, f, r, mv)
	for i = 0, 4 do
		task.delay(i * (mv.Active + 0.1) / 4, function()
			local g = K.ground(m, rootPos(m, b))
			grains(g + V(-f * 0.8, 0.5, 0.4), 3, 9, 13, 0.45, -f)
			K.dust(g, -f, 1, 1)
		end)
	end
	K.arc(b + V(f * 0.4, 0, 0.5), r * 0.9, r * 0.9, 0, 120, -60, 0.4, WHITE, 0.05, 0.28, f, WHITE)
	K.oval(c, 0.5, 0.6, r * 0.6, r * 0.8, GOLD, 0.24, 0.16)
end)
-- 巨大な うめぼしを たたきつける → 赤い しる →「すっぱーい！」の ギザギザの 輪
def("Sp3", function(m, b, f, mv)
	local d = mv.Startup
	run(FX, "Ume", 1.7, d + 0.09, function(u)
		local x = u * (d + 0.09)
		local p = rootPos(m, b) - Theme.back(Theme.DEPTH - 0.6)
		if x < d then
			return CN(p + V(0, 4.2 + 0.25 * math.sin(x * 9), 0)) * A(0, 0, math.sin(x * 26) * 0.07), Vector3.one * math.max(0.1, pop(x / (d * 0.7)))
		end
		local e = (x - d) / 0.09
		return CN(p + V(f * 3.5 * e, 4.2 - 5 * e * e, 0)) * A(0, 0, -f * e), V(1, 1 + 0.15 * e, 1)
	end)
end, function(m, _c, b, f, r)
	task.delay(0.09, function()
		local g = K.ground(m, b) + V(f * 3.5, 0, 0)
		-- ぺちゃっと つぶれて ぷるん
		run(FX, "Ume", 1.7, 0.55, function(u)
			local s = 1 - 0.42 * math.exp(-u * 7) * math.cos(u * 26)
			return CN(g + V(0, 1.5 * s, 0)), V(2 - s, s, 2 - s), tail(u, 0.72)
		end)
		blobs(g + V(0, 0.8, 0.2), 9, RED, 0.75, 17, 20, 0.5)
		for i = 0, 1 do
			task.delay(i * 0.09, function()
				K.oval(g + V(0, 1.4, 0.3), 1, 0.8, r * (0.95 + i * 0.35), r * (0.8 + i * 0.3), i == 0 and RED or WHITE, 0.32, 0.22)
			end)
		end
		K.dust(g, 1, 3, 1.2)
		K.dust(g, -1, 3, 1.2)
	end)
end)
-- 復帰：のりの 竹とんぼ
def("Rise", nil, function(m, _c, b, _f, _r)
	run(FX, "Nori", 1.5, 0.75, function(u)
		return CN(rootPos(m, b) - Theme.back(Theme.DEPTH - 0.2) + V(0, 4.2, 0)) * A(0, u * 26, 0) * A(rad(80), 0, 0), Vector3.one * math.max(0.1, pop(u / 0.2)), tail(u, 0.82)
	end)
	grains(K.ground(m, b) + V(0, 0.4, 0), 6, 9, 12, 0.5)
	K.dust(K.ground(m, b), 1, 2, 1)
	K.dust(K.ground(m, b), -1, 2, 1)
end)
def("Low", nil, function(m, _c, b, f, r)
	local g = K.ground(m, b) + V(f * r * 0.95, 0.7, 0.4)
	K.oval(g, 0.3, 0.3, 1.2, 1, GOLD, 0.2, 0.14)
	grains(g, 4, 11, 8, 0.4, f)
end)
def("Low2", nil, function(m, _c, b, f, r, mv)
	for i = 0, 1 do
		task.delay(i * mv.Active * 0.5, function()
			local g = K.ground(m, rootPos(m, b))
			whip(g + V(0, 1.1, 0.5), r * 1.35, i * 160, i * 160 + 230, f, 0.36, A(rad(58), 0, 0))
			grains(g + V(f * 1.2, 0.3, 0.3), 3, 12, 9, 0.45)
		end)
	end
end)
-- りょうがわに のりの 壁が バサッ
def("DownSm", nil, function(m, _c, b, _f, r)
	local g = K.ground(m, b)
	for s = -1, 1, 2 do
		run(FX, "Nori", 1.45, 0.5, function(u)
			local up = out(u * 2.6)
			return CN(g + V(s * (1.6 + r * 0.45 * up), 1.5 * up, 0.3)) * A(0, s * 0.5, -s * (0.9 - 0.75 * up)), V(1, math.max(0.1, up), 1), tail(u, 0.7)
		end)
		geta(g + V(s * r * 0.4, 0.15, 0.7), 0.9, 0.36, A(rad(-68), 0, 0))
		grains(g + V(s * r * 0.8, 0.4, 0.2), 4, 11, 13, 0.5, s)
		K.dust(g, s, 2, 1.1)
	end
end)
-- 頭の 上へ 鮭が ぴょーんと はねる
def("UpSm", nil, function(m, _c, b, f, r)
	local g = K.ground(m, b)
	run(FX, "Salmon", 1.5, 0.62, function(u)
		local a = u * 2.6 - 0.35
		return CN(g + V(f * (u - 0.4) * 2.6, 2.6 + r * 1.5 * math.sin(math.clamp(u * 0.85 + 0.1, 0, 1) * math.pi), 0.4)) * A(0, 0, -f * a) * CN(0, -1.8, 0), nil, tail(u, 0.78)
	end)
	grains(b + V(0, 2.4, 0.3), 7, 9, 16, 0.55)
	steam(b + V(0, 3.6, 0), 3, 1, 0.8, 0.5)
end)

------------------------------------------------------------ とびどうぐ：くるくる まわる ツナ缶と マヨの 尾
function Rice.proj(p: BasePart, info: any)
	for _, d in p:GetChildren() do
		d:Destroy()
	end
	p.Transparency = 1
	local f = info.vel.X < 0 and -1 or 1
	local last = 0
	local at = p.Position
	run(FX, "Can", info.r * 0.62, info.life + 0.3, function(u)
		local x = u * (info.life + 0.3)
		if p.Parent then
			at = p.Position
			if x - last > 0.045 then
				last = x
				blobs(at - V(f * 0.9, 0, 0), 1, MAYO, 0.75, 4, 3, 0.32, -f)
			end
		end
		return CN(at + Theme.back(1.5)) * A(0, 0, -f * x * 17), nil, if p.Parent then 0 else 1
	end)
end
function Rice.projEnd(c: Vector3, r: number)
	blobs(c, 9, MAYO, 0.85, 15, 14, 0.42)
	grains(c, 5, 12, 11, 0.5)
	K.oval(c, 0.6, 0.6, r * 1.5, r * 1.5, MAYO, 0.26, 0.2)
end

------------------------------------------------------------ 空中 下＋強：三角の かどから ドスン！
MoveFX._base.diveRice = "slam"
H.DIVE.diveRice = {
	build = function(_add, _f) end,
	trail = function(pos, _f)
		if rnd() < 0.45 then
			grains(pos + V(0, 1.6, 0), 1, 3, 6, 0.5)
		end
		K.oval(pos + V(0, 1.6, 0), 1.3, 0.35, 0.4, 0.12, WHITE, 0.2, 0.12)
	end,
	land = function(at, _f)
		grains(at + V(0, 0.8, 0.3), 9, 17, 20, 0.6, nil, 0.3)
		K.oval(at + V(0, 0.4, 0.3), 1, 0.3, 5, 0.9, GOLD, 0.3, 0.24)
		K.dust(at, 1, 4, 1.4)
		K.dust(at, -1, 4, 1.4)
	end,
	snd = { "swing", 0.8, "mochi", 0.75 },
}

------------------------------------------------------------ 奥義：具の 雨 → 炭火と 大きな 網 → 巨大な 焼きおにぎりが ドーン
MoveFX.ULTS.riceUlt = {
	melee = true,
	pre = function(m, b, _f, t)
		grains(b, 7, 11, 11, 0.8)
		for i = 1, 4 do
			task.delay(t * i * 0.18, function()
				drop(K.ground(m, b) + V((i - 2.5) * 4.2, 0, -2.6), i, 1)
			end)
		end
	end,
	wave = function(m, b, f, _r, i)
		drop(K.ground(m, b) + V(f * (rnd() * 7 - 1), 0, -1.6 - rnd()), i + 1, 1.15)
		grains(b + V(f * 2.4, 0.6, 0.3), 3, 13, 10, 0.5, f)
	end,
	fin = function(m, _c, b, _f, _r)
		steam(K.ground(m, b), 7, 5, 1.5, 0.8)
	end,
}
Show.COLORS.riceUlt = { rgb(255, 170, 74), rgb(255, 236, 196), rgb(104, 44, 20) }
Show.TYPES.riceUlt = {
	at = 0.2,
	light = true, -- 光の 柱や しょうげきはは 出さない
	-- うしろに 大きな やき網、足もとに 赤く 光る 炭
	emblem = function(p: Vector3, g: Vector3, _f: number, t: number, _c: any)
		local T = t + 0.5
		local glow = H.disc(V(p.X, g.Y + 6, p.Z - 9.6), 21, rgb(255, 120, 40), 0.35)
		glow.Color = rgb(176, 40, 18) -- 炭火の 赤（こんがりした 体が 前に うかぶ）
		Kit.anim(T, function(u)
			glow.Transparency = 0.45 + 0.1 * math.sin(u * T * 11) + 0.55 * tail(u, 0.85)
		end, function()
			glow:Destroy()
		end)
		run(FX, "Net", 10.5, T, function(u)
			return CN(p.X, g.Y + 6, p.Z - 9), Vector3.one * math.max(0.05, pop(u * T / 0.4)), tail(u, 0.86)
		end)
		for i = -4, 4 do
			local a, q = rnd() * 6, 1.5 + rnd() * 0.5
			run(FX, "Coal", q, T, function(u)
				return CN(p.X + i * 2.7, g.Y + q * 0.35 - 2.4 * (1 - out(u * T / 0.35)), p.Z - 7.4 + (i % 2)) * A(a, a, 0), nil, tail(u, 0.88)
			end)
		end
	end,
	beat = function(_p: Vector3, g: Vector3, _f: number, i: number, _c: any)
		-- 炭火が ぼっと あがる（まるい 炎）
		for s = -1, 1, 2 do
			local at = g + V(s * (4 + (i % 3) * 2.6), 0.4, -5)
			blobs(at, 5, i % 2 == 0 and rgb(255, 110, 30) or rgb(255, 176, 50), 1.5, 3, 15, 0.45)
		end
	end,
	-- 巨大な 焼きおにぎりが おちて ぺたん → ジューッ
	sig = function(g: Vector3, p: Vector3, _f: number, _c: any)
		local k = 2.9
		run(FX, "Big", k, 0.2, function(u)
			return CN(g + V(0, 30 - (30 - k * 1.6) * u * u, -2.6)) * A(0, math.pi + math.sin(u * 9) * 0.1, 0), V(1 - 0.06 * u, 1 + 0.1 * u, 1)
		end)
		task.delay(0.2, function()
			run(FX, "Big", k, 1.35, function(u)
				local s = 1 - 0.3 * math.exp(-u * 9) * math.cos(u * 34)
				return CN(g + V(0, k * 1.6 * s, -2.6)) * A(0, math.pi, 0), V(2 - s, s, 2 - s), tail(u, 0.84)
			end)
			grains(p + V(0, 1, 0.4), 12, 24, 26, 0.9, nil, 0.42)
			steam(g + V(0, 6, -1), 10, 6, 2.2, 1.1)
			toss("Coal", g + V(0, 0.8, -1.5), 6, 0.42, 20, 20, 0.8)
		end)
	end,
}

------------------------------------------------------------ 当たり・へんしんが とける とき
function Rice.impact(c: Vector3, heavy: boolean, dir: Vector3?)
	local f = dir and dir.X < 0 and -1 or 1
	grains(c + V(0, 0, 0.6), heavy and 9 or 4, heavy and 19 or 12, heavy and 14 or 9, heavy and 0.6 or 0.42, f, heavy and 0.32 or 0.24)
	K.oval(c + V(0, 0, 0.7), 0.4, 0.4, heavy and 2.6 or 1.5, heavy and 2.6 or 1.5, heavy and GOLD or WHITE, 0.24, heavy and 0.26 or 0.16)
	puff(c + V(0, 0, 0.9), heavy and 1.9 or 1.15, heavy and GOLD or WHITE)
	if Rice.full then
		blobs(c, heavy and 6 or 2, rgb(120, 60, 24), 0.4, 14, 12, 0.4, f) -- しょうゆ
	end
end
-- こげ目が ぽろぽろ はがれて、白い おにぎりに もどる
function Rice.shed(at: Vector3)
	for i = 0, 2 do
		task.delay(i * 0.06, function()
			toss("GrainT", at + V(0, 0.8 - i * 0.7, 0.8), 11, 0.34, 16 + i * 4, 15, 0.9)
		end)
	end
	steam(at, 8, 1.8, 1.5, 0.8)
	K.oval(at, 1, 1, 4.6, 4.6, GOLD, 0.34, 0.24)
end

------------------------------------------------------------ 音：{ 当たりの しゅんかんからの 時間, 音, 高さ, 大きさ }
Rice.SND = {
	rice1 = { { -0.02, "mochi", 1.1, 0.8 } },
	rice2 = { { -0.02, "mochi", 1.25, 0.8 } },
	rice3 = { { 0, "geta", 1, 1.1 } },
	riceSide = { { -0.05, "swing", 0.8, 0.7 }, { 0.02, "slap", 0.75, 1 } },
	riceUp = { { -0.04, "swing", 1.3, 0.8 }, { 0.02, "slap", 1.3, 0.6 } },
	riceSp1 = { { -0.03, "punchSwing", 1.1, 0.8 }, { 0, "pop", 0.8, 0.7 } },
	riceSp2 = { { 0, "mochi", 0.8, 0.9 }, { 0.09, "mochi", 0.95, 0.8 }, { 0.18, "mochi", 1.1, 0.7 } },
	riceSp3 = { { -0.16, "pop", 0.7, 0.5 }, { 0.09, "splash", 0.7, 1 }, { 0.09, "mochi", 0.6, 1.1 } },
	riceRise = { { 0, "swing", 1.5, 0.8 }, { 0.12, "swing", 1.7, 0.6 } },
	riceLow = { { 0, "geta", 1.25, 0.8 } },
	riceLow2 = { { -0.02, "swing", 1, 0.8 }, { 0.04, "slap", 1.1, 0.7 } },
	riceDownSm = { { 0, "geta", 0.8, 1.2 }, { 0.02, "boom", 1.3, 0.4 } },
	riceUpSm = { { 0, "splash", 1.3, 0.7 }, { -0.03, "swing", 1.2, 0.6 } },
	diveRice = { { -0.05, "pop", 0.9, 0.6 } },
	riceUlt = { { -0.3, "geta", 0.9, 1 }, { -0.1, "sizzle", 1, 1 } },
}
Rice.WORDS = { "SQUISH!", "CLACK!", "SOUR!" }
Rice.CHEER = { { "mochi", "geta" }, { "mochi", "slap" } } -- 奥義の れんだの 音
Rice.VOICE = { "sizzle", 1.35, 0.22 } -- 変身中：わざの たびに ジュッ
Rice.FREEZE = { "sizzle", 0.9, 0.9 }
Rice.FIN = { "geta", 0.75, 1.3 }
Rice.LAND = { { 0, "mochi", 0.5, 1.5 }, { 0.02, "sizzle", 0.8, 1.4 } }
Rice.SHED = { { 0, "sizzle", 1.3, 0.6 }, { 1, "pop", 1, 0.8 }, { 1, "mochi", 1.2, 0.8 } }
Rice.HIT = { { "mochi", 0.7, 1 }, { "mochi", 1.3, 0.5 } }
Rice.name = function(fx: string): string
	if fx == "diveRock" then
		return "diveRice"
	end
	local d = "rice" .. string.sub(fx, 5)
	return if string.sub(fx, 1, 4) == "rock" and (R[d] or MoveFX.ULTS[d]) then d else fx
end
return Rice
