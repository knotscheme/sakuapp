--!strict
-- オニ（鬼の変異）の エフェクト：金棒・われる地面・太鼓の音の輪・三つ巴・鬼火。見た目だけ。
-- 部品は Blender で つくった FxMeshes の onifx（Club / ClubG / Drum / Tomoe / Arm / Rock / Slab）
local Theme = require(script.Parent:WaitForChild("FxTheme"))
local task = Theme.task
local os, TweenInfo = Theme.os, Theme.TweenInfo -- スローに あわせる
local MoveFX: any = require(script.Parent:WaitForChild("MoveFX"))
local RichFX: any = require(script.Parent:WaitForChild("RichFX"))
require(script.Parent:WaitForChild("ClockFX")) -- clockAnim（うごきの 部品）を つかう
local H, K = MoveFX._h, MoveFX._r
local V, CN, A = Vector3.new, CFrame.new, CFrame.Angles
local WHITE, NEON = Color3.new(1, 1, 1), Enum.Material.Neon
local rgb, rnd, rad = Color3.fromRGB, math.random, math.rad
local RED, ORANGE, GOLD = rgb(240, 40, 36), rgb(255, 122, 36), rgb(255, 205, 90)
local anim: (number, (number) -> (), (() -> ())?) -> () = K.clockAnim
local FXM = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):FindFirstChild("FxMeshes")
local SET = FXM and FXM:FindFirstChild("onifx")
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
		p.Color = Theme.col(ORANGE)
	end
	p.Parent = H.folder()
	Theme.keep(p)
	return p, (t:GetAttribute("Off") :: Vector3) * k
end
-- いくつかの 部品を ひとまとめに うごかす
local function group(names: { string }, k: number): ((CFrame) -> (), { BasePart })
	local ps, offs = {}, {}
	for _, n in names do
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
local function club(k: number): ((CFrame) -> (), { BasePart })
	return group(if Theme.now() then { "ClubG" } else { "Club", "Club_N" }, k)
end
-- 鬼の 大うで（こぶしが まん中、うでは うしろ、金棒は 上むき）
local function arm(k: number): ((CFrame) -> (), { BasePart })
	local put, ps = group({ "Arm", "Arm_N" }, k)
	local gold = Theme.now() ~= nil
	if gold and ps[1] then
		(ps[1] :: MeshPart).TextureID = ""
		ps[1].Color = rgb(236, 168, 52)
	end
	local putC, pc = club(k * 1.7)
	local all = table.clone(ps)
	for _, p in pc do
		table.insert(all, p)
	end
	return function(cf: CFrame)
		put(cf)
		putC(cf * CN(0, -k * 0.1, 0))
	end, all
end

-- 三つ巴の 紋：ひろがって まわって きえる。o { from, turn, tilt, alpha, col }
local function tomoe(c: Vector3, r: number, dur: number, o: any?)
	local q = o or {}
	local p = piece("Tomoe_N", r)
	if not p then
		return
	end
	if q.col then
		p.Color = Theme.col(q.col)
	end
	local s0, from = p.Size, q.from or 0.35
	local base = CN(c) * (q.tilt or CFrame.identity)
	anim(dur, function(u)
		p.Size = s0 * (from + (1 - from) * out(u / 0.4))
		p.CFrame = base * A(0, 0, rad((q.turn or -160) * out(u)))
		p.Transparency = 1 - (1 - (q.alpha or 0.05)) * math.clamp((1 - u) / 0.4, 0, 1)
	end, function()
		p:Destroy()
	end)
end
-- 太鼓の 音：ドン と 輪が 2つ ひろがる
local function beat(c: Vector3, r: number, tilt: number?)
	for i = 0, 1 do
		task.delay(i * 0.07, K.oval, c, r * 0.3, r * 0.3, r * (1.25 - i * 0.35), r * (1.25 - i * 0.35), i == 0 and ORANGE or GOLD, 0.32, r * 0.09, tilt)
	end
end
-- 太鼓が あらわれて、たたかれて ふるえる
local function drum(c: Vector3, r: number, dur: number, tilt: CFrame?)
	local p = piece("Drum", r)
	if not p then
		return
	end
	local s0 = p.Size
	anim(dur, function(u)
		local x = u * dur
		local k = out(u / 0.2) * (1 + 0.12 * math.exp(-x * 9) * math.cos(x * 60)) * math.clamp((1 - u) / 0.2, 0.05, 1)
		p.Size = V(s0.X * k, s0.Y * k, s0.Z * (2 - math.min(k, 1.4)))
		p.CFrame = CN(c) * (tilt or CFrame.identity)
	end, function()
		p:Destroy()
	end)
end
-- 岩が はじけとぶ（重い ので 高く 上がらず ドスンと おちる）
local function rocks(c: Vector3, n: number, s: number, vx: number, vy: number, t: number, f: number?)
	for _ = 1, n do
		local p = piece("Rock", s * (0.45 + rnd() * 0.8))
		if p then
			local v = V(f and f * vx * (0.2 + rnd()) or r1() * vx, vy * (0.35 + rnd() * 0.8), 0)
			local s0, z, w = p.Size, r1() * 1.1, V(r1(), r1(), r1() * 1.6) * 6
			local life = t * (0.75 + rnd() * 0.5)
			anim(life, function(u)
				local x = u * life
				p.CFrame = CN(c + v * x + V(0, -30 * x * x, z)) * A(w.X * x, w.Y * x, w.Z * x)
				p.Size = s0 * math.clamp((1 - u) / 0.25, 0.05, 1)
			end, function()
				p:Destroy()
			end)
		end
	end
end
-- 地面の 板が 順番に めくれ上がる。われ目から 赤い 光
local function split(g: Vector3, f: number, len: number, n: number, h: number, hold: number?)
	for i = 1, n do
		local u = i / n
		task.delay(u * 0.09, function()
			local k = h * (0.55 + 0.45 * math.sin(u * math.pi * 0.8 + 0.5)) * (0.85 + rnd() * 0.3)
			local p = piece("Slab", k)
			if not p then
				return
			end
			local at = g + V(f * len * u, 0, r1() * 0.5 - 0.7)
			local rot = A(0, r1() * 0.5, rad(90 - f * (12 + 30 * u) + r1() * 8))
			local life = 0.2 + (hold or 0.26)
			anim(life, function(e)
				local y = -k * 0.8 + k * 1.15 * out(e / 0.3) - k * 1.2 * math.max(0, (e - 0.7) / 0.3)
				p.CFrame = CN(at + V(0, y, 0)) * rot
			end, function()
				p:Destroy()
			end)
			if i % 2 == 0 then
				K.tongue(at + V(0, 0.2, 0.9), V(f * 0.8, 1.6 + k * 0.5, 0), 0.9 + k * 0.14, K.FIRE[3], 0.34, 0, V(0, 1, 0))
			end
		end)
	end
	local c = H.part(V(len, 0.16, 0.3), CN(g + V(f * len / 2, 0.12, 1.1)), RED)
	H.fade(c, 0.5, { Size = V(len, 0.03, 0.1) })
end
-- 鬼火：やわらかい 炎を まとめて 上げる
local function flames(c: Vector3, n: number, r: number, up: number, w: number)
	for i = 1, n do
		task.delay(rnd() * 0.08, function()
			K.tongue(c + V(r1() * r, r1() * r * 0.3, 0.2), V(r1() * 0.7, up * (0.6 + rnd() * 0.7), 0), w, K.FIRE[i % 3 == 0 and 2 or 3], 0.36, 0, V(0, up * 0.3, 0))
		end)
	end
end
-- 金棒の ひとふり：太い 赤い あと ＋ 金の ふち ＋ 炎
local function swing(c: Vector3, r: number, a0: number, a1: number, f: number, w: number, t: number?, fire: boolean?)
	K.arc(c, r, r, 0, a0, a1, w, RED, 0.055, t or 0.3, f, ORANGE)
	K.arc(c + V(0, 0, 0.12), r * 1.06, r * 1.06, 0, a0, a1, w * 0.22, GOLD, 0.06, (t or 0.3) * 0.8, f, WHITE)
	if fire then
		for i = 1, 6 do
			task.delay(0.01 * i, function()
				local a = a0 + (a1 - a0) * i / 6
				if f < 0 then
					a = 180 - a
				end
				local d = V(math.cos(rad(a)), math.sin(rad(a)), 0)
				K.tongue(c + d * r * 0.95 + V(0, 0, 0.3), d * 0.5 + V(0, 1.5, 0), w, K.FIRE[3], 0.3, 0, V(0, 1, 0))
			end)
		end
	end
end
-- ドスン：地面に たたきつけた ところ
local function smash(g: Vector3, r: number, f: number)
	K.oval(g + V(0, 0.25, 0.9), r * 0.3, 0.14, r * 1.6, 0.6, ORANGE, 0.34, 0.36)
	H.dust(g, 1, 6, r * 0.32)
	H.dust(g, -1, 6, r * 0.32)
	rocks(g + V(0, 0.4, 0.2), math.floor(5 + r), 0.5 + r * 0.09, r * 2.6, 9 + r * 2, 0.75)
	H.impactStar(g + V(0, 0.6, 0.2), r * 0.62, GOLD, V(f * 0.3, 1, 0))
end

------------------------------------------------------------ わざ
local R = MoveFX.RICH
local function def(name: string, pre: any, hit: any)
	R["oni" .. name] = { pre = pre, hit = hit }
end

def("1", nil, function(m, c, b, f, r)
	swing(b + V(f * 0.6, 0.5, 0.5), r * 1.4, 130, -45, f, 0.95)
	rocks(c, 2, 0.4, 8, 7, 0.5, f)
end)
def("2", nil, function(m, c, b, f, r)
	swing(b + V(f * 0.6, 0.5, 0.5), r * 1.42, -70, 125, f, 0.95)
	rocks(c, 2, 0.4, 8, 9, 0.5, f)
end)
-- りょう手で ふりおろす
def("3", nil, function(m, c, b, f, r)
	swing(b + V(f * 0.3, 0.7, 0.5), r * 1.55, 150, -55, f, 1.35, 0.34, true)
	local g = K.ground(m, b) + V(f * 3.6, 0, 0)
	task.delay(0.05, smash, g, 3.2, f)
end)
-- 金棒 フルスイング：横に ぶんまわして 三つ巴の 音が ひびく
def("Side", function(m, b, f, mv)
	flames(b + V(-f * 1.6, 1.6, 0.4), 6, 1.2, 1.8, 1)
end, function(m, c, b, f, r, mv)
	H.speedLines(b, f, ORANGE, 6, 10)
	task.delay(mv.Active * 0.4, function()
		local p = rootPos(m, b) + V(f * 0.8, 0.5, 0.6)
		swing(p, r * 1.6, 215, -55, f, 1.6, 0.38, true)
		tomoe(p + V(f * 3.4, 0.1, 0.4), 2.4, 0.5, { tilt = A(0, rad(48 * f), 0), turn = -220 })
		beat(p + V(f * 3.8, 0, 0.2), 3.6)
		rocks(p + V(f * 2, -1.6, 0), 6, 0.65, 17, 10, 0.7, f)
	end)
end)
def("Up", nil, function(m, c, b, f, r)
	swing(b + V(f * 0.2, 1.2, 0.5), r * 1.55, -80, 175, f, 1.25, 0.34)
	local g = K.ground(m, b) + V(f * 1.6, 0, 0)
	split(g, f, 1.6, 2, 2.2, 0.16)
	rocks(g + V(0, 0.6, 0.2), 7, 0.6, 5, 24, 0.75)
	flames(b + V(f * 1.2, 2.6, 0.3), 5, 1, 2.6, 1.1)
end)
-- 鬼太鼓：太鼓を たたいて 音の 玉を とばす
def("Sp1", function(m, b, f, mv)
	drum(b + V(f * 2.5, 0.6, -0.3), 1.5, mv.Startup + 0.4, A(0, rad(62 * f), 0))
end, function(m, c, b, f, r)
	beat(b + V(f * 3, 0.6, 0.6), 2.4)
	H.speedLines(b + V(f * 2, 0.6, 0), f, ORANGE, 4, 6)
end)
-- 四股ふみ：足もとから 地面が めくれる
def("Sp2", nil, function(m, c, b, f, r)
	local g = K.ground(m, b)
	split(g + V(f * 0.8, 0, 0), f, 5.4, 5, 2.5)
	split(g - V(f * 0.8, 0, 0), -f, 2.4, 2, 1.8)
	smash(g + V(f * 1.6, 0, 0), 3, f)
	tomoe(g + V(f * 1.4, 0.35, 0.6), 4, 0.6, { tilt = A(rad(-74), 0, 0), turn = 120 })
end)
-- 鬼神 大金棒：巨大な 金棒を ふりおろす
def("Sp3", function(m, b, f, mv)
	tomoe(b + V(0, 2.8, -1.4), 3.6, mv.Startup + 0.4, { turn = -260, alpha = 0.15 })
	flames(b + V(-f * 0.6, 3.4, 0.2), 9, 1.4, 2.4, 1.3)
end, function(m, c, b, f, r)
	local put, ps = club(8.4)
	local at = b + V(-f * 0.4, 1, 0.5)
	anim(0.11, function(u)
		local d = 125 - 142 * u * u
		put(CN(at) * A(0, 0, rad((f > 0 and d or 180 - d) - 90)))
	end, function()
		for _, p in ps do
			H.fade(p, 0.35, {})
		end
	end)
	swing(at, 7.4, 125, -20, f, 1.9, 0.42, true)
	task.delay(0.08, function()
		local g = K.ground(m, b)
		smash(g + V(f * 5, 0, 0), 5.4, f)
		split(g + V(f * 1.6, 0, 0), f, 9, 7, 3.8, 0.36)
		beat(g + V(f * 5, 1.4, 0.6), 5)
	end)
end)
-- 鬼火のぼり：足もとを なぐって、炎に のって とび上がる
def("Rise", function(m, b, f, mv)
	smash(K.ground(m, b), 2.2, f)
end, function(m, c, b, f, r)
	local g = K.ground(m, b)
	K.firePillar(g, 7, 1.6)
	for i = 0, 5 do
		task.delay(i * 0.04, function()
			local p = rootPos(m, b)
			K.tongue(p + V(r1() * 0.8, -1.6, 0.3), V(r1() * 0.5, -2.6, 0), 1.3, K.FIRE[3], 0.32, 0, V(0, 0.6, 0))
			if i % 2 == 0 then
				swing(p + V(0, 0.4, 0.5), 3.3, i * 150, i * 150 + 200, f, 0.7, 0.24)
			end
		end)
	end
end)

------------------------------------------------------------ 奥義：鬼神 百貫落とし
MoveFX.ULTS.oniUlt = {
	melee = true,
	pre = function(m, b, f, t)
		tomoe(b + V(0, 1.4, -1.2), 6, t + 0.35, { turn = -540, from = 0.2 })
		for i = 0, 2 do
			task.delay(t * (0.15 + i * 0.28), function()
				beat(b + V(0, 0.6, 0.6), 4 + i * 1.6)
				flames(K.ground(m, b), 8 + i * 3, 2.4 + i, 3, 1.5)
			end)
		end
	end,
	wave = function(m, b, f, r, i)
		local o = b + V(f * 2, 0.8, 0.6)
		swing(o, 4.6, i % 2 == 0 and 150 or -80, i % 2 == 0 and -60 or 140, f, 1.5, 0.3, true)
		drum(b + V(f * (i % 2 == 0 and 5.4 or -4.6), 3.6 + (i % 3) * 1, -1.6), 1.9, 0.34, A(0, rad(20 * f), 0))
		beat(b + V(f * 3.2, 0.8, 0.5), 4.4 + i * 0.4)
		local g = K.ground(m, b)
		split(g + V(f * (1 + i * 0.6), 0, 0), i % 2 == 0 and f or -f, 4.4, 3, 2.4 + i * 0.2, 0.14)
	end,
	fin = function(m, c, b, f, r)
		local g = K.ground(m, b)
		task.delay(0.2, function()
			smash(g + V(f * 5, 0, 0), 8, f)
			split(g + V(f * 1, 0, 0), f, 15, 10, 5.4, 0.5)
			split(g - V(f * 1, 0, 0), -f, 10, 7, 4.4, 0.5)
			tomoe(g + V(f * 4, 0.4, 0.8), 9.5, 0.9, { tilt = A(rad(-74), 0, 0), turn = 200 })
			H.halo(g + V(f * 4, 2, 0), 3, 28, ORANGE, 0.5)
			for i = 0, 4 do
				task.delay(i * 0.05, K.firePillar, g + V(f * (1 + i * 2.6), 0, -0.6), 9 + (i % 2) * 3, 1.8)
			end
		end)
	end,
}

------------------------------------------------------------ 当たり・とび道具
RichFX.IMPACT.oni = function(c: Vector3, k: number, f: number)
	beat(c + V(0, 0, 0.7), 1.5 * k)
	if k > 1.2 then
		tomoe(c + V(0, 0, 0.9), 1.25 * k, 0.36, { turn = -120 })
	end
	rocks(c, math.floor(2 * k), 0.36 * k, 8 * k, 8, 0.5, f)
end
RichFX.TAIL.oni = function(p: Vector3, r: number, f: number, i: number)
	if i % 2 == 0 then
		K.tongue(p - V(f * 0.8, r1() * 0.5, 0), V(-f * 1.4, 0.5, 0), 0.9, K.FIRE[3], 0.24, 0, V(0, 0.5, 0))
	end
	if i % 4 == 0 then
		K.oval(p - V(f * 0.6, 0, 0), 0.5, 1.6, 0.9, 2.4, GOLD, 0.26, 0.16)
	end
end
RichFX.BODY.oni = function(p: BasePart, info: any, f: number)
	p.Transparency = 1
	local q = piece("Tomoe_N", info.r * 1.15)
	if q then
		q.CFrame = p.CFrame * A(0, rad(34 * f), 0)
		q.Anchored, q.Massless = false, true
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = p, q
		w.Parent = q
		q.Parent = p
	end
end

------------------------------------------------------------ 空中 下＋強：大きな 金棒ごと おちてくる
H.DIVE.diveClub = {
	build = function(add, _f)
		for _, n in Theme.now() and { "ClubG" } or { "Club", "Club_N" } do
			local p, off = piece(n, 7.6)
			if p then
				add(p, CN(0, 2, 0.9) * A(0, 0, math.pi) * CN(off))
			end
		end
	end,
	trail = function(pos, _f)
		K.tongue(pos + V(r1() * 1.2, 0.6, 0.3), V(r1() * 0.3, 2.8, 0), 1.2, K.FIRE[3], 0.28, 0, V(0, 1, 0))
	end,
	land = function(at, f)
		smash(at, 5, f)
		split(at + V(0.6, 0, 0), 1, 5.6, 4, 3.4, 0.36)
		split(at - V(0.6, 0, 0), -1, 5.6, 4, 3.4, 0.36)
		tomoe(at + V(0, 0.4, 0.8), 5.4, 0.7, { tilt = A(rad(-74), 0, 0), turn = 160 })
		flames(at, 9, 3, 2.6, 1.4)
	end,
	snd = { "swing", 0.7, "boom", 0.8 },
}

for name, x in { oniArm = arm, oniTomoe = tomoe, oniBeat = beat, oniDrum = drum, oniRocks = rocks, oniSplit = split, oniFlames = flames, oniSmash = smash } :: { [string]: any } do
	K[name] = x
end
return {}
