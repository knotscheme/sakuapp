--!strict
-- 新ヒロイン 3人の エフェクト。見た目だけ。部品は Blender で つくった FxMeshes（melodyfx / papillonfx / mirrorfx）
--  メロディ … 音の 波・音符・スピーカー ／ パピヨン … 蝶・りんぷん・羽の あと ／ ミラー … 鏡の かけら・大きな 鏡・分身
--  大きい ものは キャラの うしろ（z < 0）に 出して、すがたを かくさない
local Theme = require(script.Parent:WaitForChild("FxTheme"))
local task = Theme.task
local MoveFX: any = require(script.Parent:WaitForChild("MoveFX"))
local RichFX: any = require(script.Parent:WaitForChild("RichFX"))
require(script.Parent:WaitForChild("ClockFX")) -- clockAnim
require(script.Parent:WaitForChild("OniFX"))
local H, K = MoveFX._h, MoveFX._r
local V, CN, A = Vector3.new, CFrame.new, CFrame.Angles
local WHITE, NEON = Color3.new(1, 1, 1), Enum.Material.Neon
local BALL = Enum.PartType.Ball
local rgb, rnd, rad, PI = Color3.fromRGB, math.random, math.rad, math.pi
local CYAN, BLUE = rgb(84, 226, 255), rgb(40, 120, 240)
local VIO, LILAC = rgb(150, 84, 255), rgb(206, 160, 255)
local ICE, SILVER = rgb(150, 220, 255), rgb(222, 240, 255)
local FLAT = A(rad(-74), 0, 0)
local anim: (number, (number) -> (), (() -> ())?) -> () = K.clockAnim
local FXM = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):FindFirstChild("FxMeshes")
-- 進化アバターの とき 光る ところの 色
local GLOW: { [string]: { Color3 } } = {
	melodyfx = { CYAN, rgb(255, 96, 42) }, papillonfx = { rgb(200, 150, 255), rgb(110, 240, 226) }, mirrorfx = { rgb(143, 230, 255), rgb(255, 214, 74) },
}

-- ダイヤの スキン（黄金の女王蜂・彩光の聖女・月夜の歌姫）：おなじ 作りの まま、部品と かたちを さしかえる
local SETS = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):FindFirstChild("PassSets")
local SKIN: { [string]: any } = {
	bee = { set = "beefx", glow = rgb(255, 214, 110), as = { Fly = "Bee" } },
	glass = { set = "glassfx", glow = rgb(190, 238, 255), as = { Shard = { "ShardB", "ShardG", "ShardY", "ShardR", "ShardB" } } },
	diva = { set = "divafx", glow = rgb(214, 230, 255), as = { Note = { "Star", "Moon", "Star" }, Crescent = "Moon" } },
}
-- ステンドグラスの 色
local PANE = { rgb(64, 150, 255), rgb(70, 214, 130), rgb(255, 200, 60), rgb(255, 92, 92), rgb(110, 220, 255) }
local GOLD = rgb(255, 214, 110)
local function look(): string?
	local n = Theme.now()
	return n and SKIN[n] and n or nil
end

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
local function every(n: number, gap: number, fn: (number) -> ())
	for i = 0, n - 1 do
		task.delay(i * gap, fn, i)
	end
end
local function dir(deg: number, f: number): Vector3
	return V(math.cos(rad(deg)) * f, math.sin(rad(deg)), 0)
end

------------------------------------------------------------ 部品
type Bit = { p: BasePart, s: Vector3, off: Vector3 }
-- name の 部品（光る ところも いっしょ）。進化アバターなら G つき
local function bits(set: string, name: string, k: number): { Bit }
	local f = FXM and FXM:FindFirstChild(set)
	local list: { Bit } = {}
	if not f then
		return list
	end
	local evo = Theme.now() ~= nil
	local want = evo and f:FindFirstChild(name .. "G") and name .. "G" or name
	local glow = GLOW[set][evo and 2 or 1]
	local q = SKIN[Theme.now() or ""]
	local g = q and SETS and SETS:FindFirstChild(q.set)
	if g then
		local as = q.as[name] or name
		f, want, glow = g, if typeof(as) == "table" then as[rnd(#as)] else as, q.glow
		if want == "Star" and rnd() < 0.4 then
			glow = GOLD
		end
	end
	for _, n in { want, want .. "_N" } do
		local t = f:FindFirstChild(n)
		if t and t:IsA("MeshPart") then
			local p = t:Clone()
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			if p.Material == NEON then
				p.Color = glow
			end
			p.Size = t.Size * k
			p.Parent = H.folder()
			Theme.keep(p)
			table.insert(list, { p = p, s = t.Size * k, off = (t:GetAttribute("Off") :: Vector3) * k })
		end
	end
	return list
end
local function put(list: { Bit }, cf: CFrame, s: Vector3?, a: number?)
	local v = s or Vector3.one
	for _, b in list do
		b.p.Size = b.s * v
		b.p.CFrame = cf * CN(b.off * v)
		b.p.Transparency = a or 0
	end
end
local function drop(list: { Bit })
	for _, b in list do
		b.p:Destroy()
	end
end
-- dur 秒 うごかす。fn(0〜1) → いち, 大きさ, すけぐあい
local function play(set: string, name: string, k: number, dur: number, fn: (number) -> (CFrame, Vector3?, number?), done: (() -> ())?)
	local list = bits(set, name, k)
	if #list == 0 then
		if done then
			task.delay(dur, done)
		end
		return
	end
	anim(dur, function(u)
		put(list, fn(u))
	end, function()
		drop(list)
		if done then
			done()
		end
	end)
end
-- 出て きえる 大きさ（はじめ ポン、おわり すっ）
local function pop(u: number, inn: number, outt: number): number
	return math.max(0.02, out(u / inn) * math.clamp((1 - u) / outt, 0, 1))
end
-- まっすぐの つき：先の とがった 光
local function thrust(c: Vector3, f: number, deg: number, len: number, w: number, col: Color3, t: number?)
	local a = f > 0 and deg or 180 - deg
	K.spike(c, a, len, w, col, NEON, 0.2, t or 0.06)
	K.spike(c + V(0, 0, 0.25), a, len * 1.12, w * 0.36, WHITE, NEON, 0.05, t or 0.06)
end

------------------------------------------------------------ メロディ：音
-- 音の 波：前へ すすむ 弧 ")))"
local function waves(c: Vector3, f: number, n: number, r: number, step: number, deg: number?, tilt: number?)
	local d = deg or 0
	local v = dir(d, f)
	local moon = look() == "diva"
	every(n, 0.05, function(i)
		local k = r * (0.75 + i * 0.22)
		if moon then -- 三日月が とんで いく
			local a = f > 0 and d or 180 - d
			play("melodyfx", "Crescent", k * 1.15, 0.36, function(u)
				return CN(c + v * (step * i + 1.5 * out(u)) + V(0, 0, 0.1)) * A(0, 0, rad(a)), Vector3.one * (0.7 + 0.3 * out(u / 0.3)), math.clamp((u - 0.3) / 0.7, 0, 1)
			end)
			if i % 2 == 1 then
				return
			end
		end
		K.arc(c + v * (step * i), k, k, 0, d - 46, d + 46, 0.2 + r * 0.05, i % 2 == 0 and CYAN or BLUE, 0.02, 0.3, f, WHITE)
	end)
end
-- 音符が はずんで とぶ
local function notes(c: Vector3, n: number, k: number, vx: number, vy: number, t: number, f: number?)
	for i = 1, n do
		local v = V(f and f * vx * (0.35 + rnd() * 0.8) or r1() * vx, vy * (0.5 + rnd() * 0.6), 0)
		local s, z, ph = k * (0.6 + rnd() * 0.5), 0.3 + rnd() * 0.6, rnd() * 6
		task.delay(i * 0.025, play, "melodyfx", "Note", s, t * (0.8 + rnd() * 0.4), function(u: number)
			local x = u * t
			return CN(c + v * x + V(math.sin(x * 9 + ph) * 0.35, -5 * x * x, z)) * A(0, 0, math.sin(x * 11 + ph) * 0.35), Vector3.one * pop(u, 0.18, 0.3)
		end)
	end
end
-- 音量バー：ゆかから のびちぢみ（うしろ）
local function bars(g: Vector3, f: number, n: number, gap: number, h: number, t: number)
	if look() == "diva" then -- 客席の ペンライト：いっせいに ゆれる
		for i = 0, n - 1 do
			local y, x, z = math.min(3.4, 1.3 + h * 0.18), f * gap * (i + r1() * 0.2), -1.6 - (i % 3) * 0.5
			local p = H.part(V(0.24, y, 0.24), CN(g), i % 4 == 3 and GOLD or i % 2 == 0 and CYAN or WHITE)
			Theme.keep(p)
			anim(t, function(u)
				local s = pop(u, 0.16, 0.3)
				p.Size = V(0.24, math.max(0.05, y * s), 0.24)
				p.CFrame = CN(g + V(x, 0.2, z)) * A(0, 0, math.sin(u * t * 9 + i * 0.35) * 0.5) * CN(0, y * s / 2 + 0.6, 0)
				p.Transparency = 0.15
			end, function()
				p:Destroy()
			end)
		end
		return
	end
	for i = 0, n - 1 do
		local w = gap * 0.56
		local p = H.part(V(w, 0.1, w * 0.5), CN(g), i % 3 == 1 and rgb(24, 70, 190) or i % 2 == 0 and CYAN or BLUE)
		local ph, x = rnd() * 6, f * gap * i
		Theme.keep(p)
		anim(t, function(u)
			local y = h * (0.45 + 0.55 * math.abs(math.sin(ph + u * 9 + i * 0.7))) * pop(u, 0.16, 0.35)
			p.Size = V(w, math.max(0.05, y), w * 0.5)
			p.CFrame = CN(g + V(x, y / 2, -1.6))
			p.Transparency = n > 8 and 0.5 or 0.3
		end, function()
			p:Destroy()
		end)
	end
end
-- 大きな スピーカー：あらわれて、ズンと ふるえる
local function speaker(c: Vector3, k: number, t: number, yaw: number, from: Vector3?)
	play("melodyfx", "Speaker", k, t, function(u)
		local x = u * t
		local b = 1 + 0.09 * math.abs(math.sin(x * 15))
		local s = pop(u, 0.14, 0.16)
		return CN(c + (from or Vector3.zero) * (1 - out(u / 0.18))) * A(0, PI + rad(yaw), 0), V(s * b, s * (2 - b), s)
	end)
end
-- 重低音：ゆかを はう 音の 輪
local function bass(g: Vector3, r: number, n: number?)
	every(n or 2, 0.08, function(i)
		K.oval(g + V(0, 0.25, 0.7), r * 0.25, 0.12, r * (1.5 - i * 0.3), 0.55, i % 2 == 0 and CYAN or WHITE, 0.36, 0.3)
	end)
	H.dust(g, 1, 4, 0.8)
	H.dust(g, -1, 4, 0.8)
end

------------------------------------------------------------ パピヨン：蝶
-- 1ぴき：はばたきながら from → to
local function fly(from: Vector3, to: Vector3, k: number, t: number, bend: number?)
	local ph, z = rnd() * 6, from.Z
	local side = to.X >= from.X and -1 or 1
	local bee = look() == "bee"
	play("papillonfx", "Fly", bee and k * 1.05 or k, t, function(u)
		local x = u * t
		if bee then -- ブーンと まっすぐ。はねの ぶんだけ こまかく ふるえる
			local p = from:Lerp(to, u) + V(0, math.sin(u * PI) * (bend or 0) + math.sin(x * 70 + ph) * 0.07, 0)
			return CN(p.X, p.Y, z) * A(0, side * PI * 0.5 + side * 0.45, 0) * A(rad(10) + math.sin(x * 9 + ph) * 0.2, 0, 0), Vector3.one * pop(u, 0.12, 0.2)
		end
		local p = from:Lerp(to, u) + V(0, math.sin(u * PI) * (bend or 0) + math.sin(x * 10 + ph) * 0.3, 0)
		local wing = 0.35 + 0.65 * math.abs(math.cos(x * 17 + ph))
		return CN(p.X, p.Y, z) * A(rad(-12), rad(16 * side), rad(18 * side + math.sin(x * 7 + ph) * 12)), V(wing, 1, 1) * pop(u, 0.12, 0.25)
	end)
end
-- ハチの巣：六角の かべが ポンと あらわれる（うしろ）
local function comb(c: Vector3, k: number, t: number)
	play("papillonfx", "Comb", k, t, function(u)
		return CN(c + V(0, 0, -0.9)) * A(0, PI, rad(30 * (1 - out(u / 0.3)))), Vector3.one * pop(u, 0.2, 0.3), 0.12
	end)
end
local function flies(c: Vector3, n: number, r: number, k: number, t: number, go: Vector3?)
	if look() == "bee" and n >= 3 then
		comb(c, math.clamp(r * 0.75, 1, 3.4), t * 0.8)
	end
	for i = 1, n do
		local a = i / n * PI * 2 + rnd()
		local d = V(math.cos(a), math.sin(a), 0)
		task.delay(i * 0.018, fly, c + d * r * 0.3 + V(0, 0, 0.3 + rnd() * 0.5), c + d * r * (0.9 + rnd() * 0.5) + (go or V(0, r * 0.4, 0)) + V(0, 0, 0.5), k * (0.7 + rnd() * 0.5), t * (0.8 + rnd() * 0.4), r * 0.2)
	end
end
-- りんぷん：こまかい 光が ふわふわ おちる
local function scales(c: Vector3, n: number, r: number, t: number)
	if look() == "bee" then -- 黄金の 蜜が とろりと はねる
		for i = 1, math.ceil(n * 0.4) do
			local v, s, life = V(r1() * r * 2.4, (1 + rnd()) * (2.2 + r), 0), 0.34 + rnd() * 0.34 + r * 0.03, t * (0.8 + rnd() * 0.5)
			local z = 0.4 + rnd() * 0.5
			task.delay(i * 0.008, play, "papillonfx", "Drop", s, life, function(u: number)
				local x = u * life
				local w = v + V(0, -26 * x, 0)
				local fast = math.clamp(w.Magnitude / 14, 0, 0.7)
				return CN(c + v * x + V(0, -13 * x * x, z)) * A(0, 0, math.atan2(w.X, -w.Y)), V(1 - fast * 0.3, 1 + fast, 1) * pop(u, 0.1, 0.3)
			end)
		end
		n = math.ceil(n * 0.35)
	end
	for i = 1, n do
		local s = 0.1 + rnd() * 0.16
		local p = H.part(V(s, s, s), CN(c + V(r1() * r * 0.4, r1() * r * 0.4, 0.4 + rnd() * 0.5)), i % 3 == 0 and WHITE or i % 2 == 0 and LILAC or VIO, BALL)
		H.fade(p, t * (0.7 + rnd() * 0.6), { CFrame = p.CFrame + V(r1() * r, r1() * r * 0.8 - 0.6, 0), Size = V(0.02, 0.02, 0.02) })
	end
end
-- 羽の もようの あと：2まい かさねた 弧
local function plume(c: Vector3, r: number, a0: number, a1: number, f: number, w: number)
	K.arc(c, r, r, 0, a0, a1, w, VIO, 0.04, 0.28, f, WHITE)
	K.arc(c + V(0, -0.15, -0.2), r * 0.76, r * 0.76, 0, a0 - 8, a1 + 8, w * 0.6, LILAC, 0.05, 0.3, f)
end
-- 大きな 羽が ひらく（うしろ）。k … 大きさ
local function wings(at: () -> Vector3, k: number, t: number)
	for s = -1, 1, 2 do
		for i, q in { { 26, 1 }, { 112, 0.74 } } do
			play("papillonfx", "WingU", k * q[2], t, function(u)
				local o = out(u / 0.25)
				local beat = 0.75 + 0.25 * math.cos(u * t * 13)
				local c = at()
				return CN(c + V(0, i == 1 and 0.2 * k or -0.2 * k, -0.9 - i * 0.1)) * A(0, s > 0 and 0 or PI, 0) * A(0, 0, rad(-q[1] * o + 14)) * CN(0, 0, 0), V(o * beat, 1, 1) * math.max(0.02, o), math.clamp((u - 0.7) / 0.3, 0, 1) * 0.95
			end)
		end
	end
end

------------------------------------------------------------ ミラー：鏡
local function shards(c: Vector3, n: number, k: number, vx: number, vy: number, t: number, f: number?)
	for _ = 1, n do
		local v = V(f and f * vx * (0.3 + rnd()) or r1() * vx, vy * (r1() * 0.5 + 0.55), 0)
		local w, z, life, s = V(r1(), r1() * 1.5, r1() * 2) * 7, r1() * 0.8 + 0.3, t * (0.7 + rnd() * 0.5), k * (0.45 + rnd() * 0.8)
		play("mirrorfx", "Shard", s, life, function(u)
			local x = u * life
			return CN(c + v * x + V(0, -18 * x * x, z)) * A(w.X * x, w.Y * x, w.Z * x), Vector3.one * math.clamp((1 - u) / 0.35, 0.03, 1)
		end)
	end
end
-- かけらの 刃が ならんで つきでる
local function blades(c: Vector3, f: number, d0: number, d1: number, n: number, r: number, k: number, t: number?)
	for i = 0, n - 1 do
		local d = d0 + (d1 - d0) * (n > 1 and i / (n - 1) or 0)
		local a = f > 0 and d or 180 - d
		local v = V(math.cos(rad(a)), math.sin(rad(a)), 0)
		task.delay(i * 0.016, play, "mirrorfx", "Shard", k, t or 0.4, function(u: number)
			return CN(c + v * r * (0.3 + 0.7 * out(u / 0.25)) + V(0, 0, 0.25)) * A(0, 0, rad(a - 90)), V(0.8, 1.7, 1) * pop(u, 0.12, 0.4)
		end)
	end
end
-- きらっ
local function glint(c: Vector3, size: number, col: Color3?)
	local s = size > 1.3 and 1.3 + (size - 1.3) * 0.4 or size -- 大きすぎると 絵を かくす
	if size >= 2 and look() == "glass" then -- 窓から さす 光の 柱
		local h = 5 + size * 1.6
		for i = -1, 1 do
			K.spike(c + V(i * size * 0.5 + h * 0.18, h, -1.6), -100, h * 1.15, 0.7 + size * 0.12, PANE[(i + size * 10 // 1) % 4 + 1], NEON, 0.84, 0.16)
		end
	end
	K.star(c + V(0, 0, 0.8), s, col or SILVER, 0.26, 0.3)
end
-- まるい 鏡。o { yaw, tilt, burst, from }
local function glass(c: Vector3, k: number, t: number, o: any?)
	local q = o or {}
	play("mirrorfx", k >= 2.4 and look() == "glass" and "Rose" or "Shield", k, t, function(u)
		local s = pop(u, 0.16, q.burst and 0.02 or 0.3)
		return CN(c) * (q.tilt or CFrame.identity) * A(0, PI + rad((q.yaw or 0) + (q.spin or 0) * out(u)), 0), Vector3.one * s, q.alpha
	end, q.burst and function()
		shards(c, q.burst, k * 0.5, k * 5, k * 4, 0.6, q.f)
		if k > 1.4 then
			glint(c, k * 0.9)
		end
	end or nil)
end
local function cut(c: Vector3, r: number, a0: number, a1: number, f: number, w: number)
	if look() == "glass" then -- 色ガラスを つないだ 弧
		for i = 0, 2 do
			local s = (a1 - a0) / 3
			K.arc(c, r, r, 0, a0 + s * (i - 0.12), a0 + s * (i + 1.12), w * (i % 3 == 0 and 0.8 or 1.05), PANE[i + 1], 0.02 + i * 0.006, 0.28, f)
		end
		K.arc(c + V(0, 0, 0.1), r * 0.98, r * 0.98, 0, a0, a1, w * 0.26, WHITE, 0.035, 0.22, f)
		return
	end
	K.arc(c, r, r, 0, a0, a1, w, ICE, 0.035, 0.24, f, WHITE)
	K.arc(c + V(0, 0, -0.2), r * 1.1, r * 1.1, 0, a0 + 6, a1 - 6, w * 0.3, SILVER, 0.045, 0.3, f)
end
local function ghost(m: Model?, off: Vector3, t: number)
	MoveFX.afterimage(m, ICE, off, t, 0.6)
end

------------------------------------------------------------ わざ
local function R(job: string, name: string, pre: any, hit: any)
	MoveFX.RICH[job .. name] = { pre = pre, hit = hit }
end

-- メロディ
do
	local J = "melody"
	R(J, "1", nil, function(_m, c, b, f, _r)
		thrust(b + V(f * 1.4, 0.5, 0.4), f, 0, 4.2, 0.6, CYAN)
		waves(b + V(f * 3.4, 0.5, 0.5), f, 2, 1.3, 0.6)
		notes(c, 1, 0.8, 5, 6, 0.5, f)
	end)
	R(J, "2", nil, function(_m, c, b, f, r)
		K.arc(b + V(f * 0.6, 0.4, 0.5), r * 1.6, r * 1.6, 0, -60, 70, 0.6, CYAN, 0.045, 0.26, f, WHITE)
		waves(b + V(f * 3.2, 0.9, 0.5), f, 2, 1.4, 0.6, 14)
		notes(c, 1, 0.8, 5, 8, 0.5, f)
	end)
	-- 風車：1回転の あと に 音の 輪
	R(J, "3", nil, function(m, c, b, f, r)
		local p = rootPos(m, b) + V(f * 0.8, 0.4, 0.5)
		K.arc(p, r * 1.5, r * 0.85, 0, -190, 150, 0.8, CYAN, 0.09, 0.3, f, WHITE)
		task.delay(0.05, H.halo, c, 2, r * 3.2, BLUE, 0.34)
		waves(p + V(f * 3, 0, 0), f, 3, 1.7, 0.8)
		notes(c, 3, 0.9, 9, 9, 0.6, f)
	end)
	R(J, "Side", function(m, b, f, mv)
		K.oval(b + V(-f * 0.8, 0.4, 0.5), 3, 3, 0.4, 0.4, CYAN, mv.Startup, 0.16)
	end, function(m, c, b, f, r, mv)
		H.speedLines(b, f, CYAN, 6, 11)
		task.delay(mv.Active * 0.35, function()
			local p = rootPos(m, b)
			thrust(p + V(f * 1.2, 0.5, 0.5), f, 0, 7, 1.1, CYAN, 0.1)
			waves(p + V(f * 4, 0.5, 0.5), f, 4, 2, 1)
			-- つきぬけた 音の 壁：たての 輪
			every(3, 0.045, function(i)
				K.oval(p + V(f * (2.4 + i * 1.7), 0.5, 0.2), 0.3, 1, 0.8, 3.4 - i * 0.6, i % 2 == 0 and WHITE or BLUE, 0.32, 0.18)
			end)
			notes(p + V(f * 4, 0.6, 0), 4, 1, 12, 8, 0.65, f)
		end)
	end)
	R(J, "Up", nil, function(m, _c, b, f, r)
		local p = b + V(f * 0.5, 1.4, 0.5)
		thrust(p, f, 88, 4.6, 0.8, CYAN)
		waves(p + V(0, 2.4, 0), f, 3, 1.6, 0.8, 90)
		notes(p + V(0, 2, 0), 3, 0.9, 4, 13, 0.7)
	end)
	R(J, "Sp1", nil, function(_m, _c, b, f, _r)
		waves(b + V(f * 1.4, 0.9, 0.5), f, 3, 1.1, 0.7)
		H.speedLines(b + V(f * 2, 0.7, 0), f, CYAN, 3, 6)
	end)
	-- 音の 壁：目の まえに たつ 大きな 弧が 3まい。とびどうぐを けす
	R(J, "Sp2", function(m, b, f, mv)
		K.oval(b + V(f * 1.2, 0.5, 0.5), 0.6, 3.4, 0.2, 0.6, CYAN, mv.Startup, 0.2)
	end, function(m, c, b, f, r)
		local p = rootPos(m, b)
		every(3, 0.06, function(i)
			local k = r * (0.95 + i * 0.2)
			K.arc(p + V(f * (0.2 + i * 0.5), 0.5, 0.4), k, k * 1.15, 0, -66, 66, 0.5 - i * 0.1, i == 1 and WHITE or CYAN, 0.05, 0.42, f, WHITE)
		end)
		bars(K.ground(m, b) + V(f * 1.4, 0, 0), f, 5, 0.8, 4.2, 0.6)
		notes(c, 3, 0.9, 7, 8, 0.6, f)
	end)
	-- ドロップ・ザ・ベース：うしろに スピーカー、ゆかから 重低音
	R(J, "Sp3", function(m, b, f, mv)
		speaker(b + V(-f * 1.2, 2.4, -3), 1.25, mv.Startup + 0.8, 24 * f, V(0, 5, 0))
	end, function(m, _c, b, f, r)
		local g = K.ground(m, b)
		local p = b + V(-f * 0.2, 0.8, 0.5)
		K.arc(p, 5.2, 5.2, 0, 130, -36, 1.2, CYAN, 0.055, 0.34, f, WHITE)
		task.delay(0.06, function()
			bass(g + V(f * 3.8, 0, 0), r * 1.5, 3)
			bars(g + V(f * 0.8, 0, 0), f, 8, 0.95, 6.4, 0.75)
			H.impactStar(g + V(f * 3.8, 0.9, 0.3), 2.2, CYAN, V(0, 1, 0))
			waves(g + V(f * 3.8, 1.4, 0.4), f, 3, 2, 0.9, 34)
			notes(g + V(f * 3.8, 1, 0), 6, 1.1, 11, 14, 0.8)
		end)
	end)
	-- クレッシェンド：音の 輪を ふんで のぼる
	R(J, "Rise", function(m, b, _f)
		bass(K.ground(m, b), 2.4, 1)
	end, function(m, _c, b, f, _r)
		every(6, 0.045, function(i)
			local p = rootPos(m, b)
			K.oval(p - V(0, 2.4, 0), 0.5, 0.12, 1.5 + i * 0.28, 0.42, i % 2 == 0 and CYAN or WHITE, 0.32, 0.2)
			if i % 2 == 0 then
				waves(p + V(f * 0.2, 1.6, 0.4), f, 1, 1.4, 0, 88)
				notes(p - V(0, 1.4, 0), 1, 0.8, 4, 3, 0.55)
			end
		end)
	end)
	MoveFX.ULTS.melodyUlt = {
		melee = true,
		pre = function(m, b, f, t)
			for s = -1, 1, 2 do
				speaker(b + V(s * 8, 3.4, -5), 2.1, t + 1.6, -18 * s, V(0, 12, 0))
			end
			every(3, t * 0.27, function(i)
				H.halo(b + V(0, 0.8, -0.6), 9 - i * 2, 1.2, i % 2 == 0 and CYAN or WHITE, 0.3)
				notes(K.ground(m, b), 3 + i, 1, 7, 9, 0.8)
			end)
		end,
		wave = function(m, b, f, _r, i)
			local o = b + V(f * 2, 0.6, 0.5)
			K.arc(o, 4.4, 4.4, 0, i % 2 == 0 and 110 or -70, i % 2 == 0 and -50 or 120, 1, i % 2 == 0 and CYAN or BLUE, 0.045, 0.28, f, WHITE)
			waves(b + V(f * 3.6, 0.6, 0.4), f, 3, 2 + i * 0.12, 0.9)
			bass(K.ground(m, b) + V(f * 2, 0, 0), 5 + i * 0.6, 1)
			notes(b + V(f * 3, 0, 0), 2, 1.1, 9, 11, 0.6)
		end,
		fin = function(m, _c, b, f, _r)
			local g = K.ground(m, b)
			for i = 0, 1 do
				bars(g + V((i == 0 and f or -f) * 1.4, 0, -1.6), i == 0 and f or -f, 11, 1.6, 12 - i * 3, 1.1)
			end
			every(4, 0.07, function(i)
				H.halo(b + V(f * 3, 1.5, -0.4), 3, 17 + i * 5, i % 2 == 0 and CYAN or WHITE, 0.5)
			end)
			notes(b + V(f * 3, 1, 0), 14, 1.5, 19, 17, 1.1)
		end,
	}
	RichFX.IMPACT.melody = function(c: Vector3, k: number, f: number)
		H.halo(c + V(0, 0, 0.6), 0.7 * k, 3 * k, CYAN, 0.26)
		if k > 1.2 then
			task.delay(0.04, H.halo, c + V(0, 0, 0.6), 0.5 * k, 4.2 * k, WHITE, 0.3)
		end
		notes(c, math.ceil(k), 0.7 * k, 7, 9, 0.5, f)
	end
	RichFX.TAIL.melody = function(p: Vector3, r: number, f: number, i: number)
		if i % 3 == 0 then
			K.oval(p - V(f * 0.5, 0, 0), 0.4, r * 0.8, 0.7, r * 1.5, i % 2 == 0 and CYAN or WHITE, 0.24, 0.14)
		end
	end
	H.DIVE.diveMic = {
		build = function(add, _f)
			for _, q in bits("melodyfx", "Spear", 1.9) do
				add(q.p, CN(0, 0.6, 0.6) * A(0, 0, PI) * CN(q.off))
			end
		end,
		trail = function(pos, _f)
			K.oval(pos + V(0, 1.2, 0.2), 0.6, 0.16, 1.9, 0.5, rnd() < 0.5 and CYAN or WHITE, 0.26, 0.16)
		end,
		land = function(at, f)
			bass(at, 6, 3)
			bars(at + V(1, 0, 0), 1, 5, 0.95, 4.6, 0.6)
			bars(at - V(1, 0, 0), -1, 5, 0.95, 4.6, 0.6)
			H.impactStar(at + V(0, 0.8, 0.3), 2.2, CYAN, V(0, 1, 0))
			notes(at + V(0, 0.8, 0), 7, 1, 12, 13, 0.8)
		end,
		snd = { "swing", 1, "boom", 1.1 },
	}
	-- 下段・スマッシュ
	R(J, "Low", nil, function(m, _c, b, f, r)
		local g = K.ground(m, b) + V(f * 1, 0.5, 0.5)
		K.arc(g, r * 1.6, r * 0.4, 0, -150, 30, 0.6, CYAN, 0.05, 0.26, f, WHITE)
		waves(g + V(f * 2.6, 0.2, 0), f, 2, 0.8, 0.6)
	end)
	R(J, "Low2", nil, function(m, _c, b, f, r)
		local g = K.ground(m, b)
		K.arc(g + V(f * 0.4, 0.55, 0.5), r * 1.75, r * 0.45, 0, -210, 150, 0.8, CYAN, 0.08, 0.32, f, WHITE)
		waves(g + V(f * 3, 0.9, 0.4), f, 3, 1.2, 0.8)
		notes(g + V(f * 3, 0.4, 0), 3, 0.9, 9, 9, 0.6, f)
	end)
	R(J, "DownSm", nil, function(m, _c, b, _f, r)
		local g = K.ground(m, b)
		bass(g, r * 1.6, 3)
		for s = -1, 1, 2 do
			waves(g + V(s * 1.6, 1.1, 0.4), s, 3, 1.5, 0.9)
			bars(g + V(s * 1.2, 0, 0), s, 4, 0.9, 3.4, 0.5)
		end
		notes(g + V(0, 1, 0), 4, 0.9, 10, 10, 0.7)
	end)
	R(J, "UpSm", nil, function(_m, _c, b, f, r)
		local p = b + V(f * 0.4, 2, 0.4)
		thrust(p, f, 90, 5.4, 1, CYAN, 0.1)
		waves(p + V(0, 2, 0), f, 4, 2, 0.95, 90)
		notes(p + V(0, 2.4, 0), 5, 1, 7, 13, 0.8)
	end)
end

-- パピヨン
do
	local J = "papillon"
	R(J, "1", nil, function(_m, c, b, f, _r)
		thrust(b + V(f * 1.5, 1.1, 0.4), f, 0, 4.2, 0.4, VIO)
		scales(c, 6, 1.6, 0.5)
	end)
	R(J, "2", nil, function(_m, c, b, f, r)
		plume(b + V(f * 0.8, 0.5, 0.5), r * 1.6, -50, 70, f, 0.45)
		scales(c, 6, 1.7, 0.5)
	end)
	R(J, "3", nil, function(m, c, b, f, _r)
		local p = rootPos(m, b)
		thrust(p + V(f * 1.6, 1.1, 0.4), f, 0, 5.4, 0.55, VIO, 0.09)
		plume(p + V(f * 0.4, 0.4, 0.4), 2.9, 120, -40, f, 0.5)
		flies(c, 3, 2, 0.6, 0.6, V(f * 1.5, 1.4, 0))
		scales(c, 9, 2.2, 0.6)
	end)
	-- アゲハ・ランジュ：とおった あとに 蝶が のこる
	R(J, "Side", function(m, b, _f, mv)
		wings(function()
			return rootPos(m, b) + V(0, 0.8, 0)
		end, 1.05, mv.Startup + mv.Active + 0.2)
	end, function(m, _c, b, f, _r, mv)
		H.speedLines(b, f, LILAC, 6, 12)
		every(5, mv.Active / 5, function(i)
			local p = rootPos(m, b)
			fly(p + V(0, (i % 2) * 0.9 - 0.3, 0.5), p + V(-f * 1.4, 2.2 + (i % 2), 0.5), 0.62, 0.6)
			scales(p, 4, 1.4, 0.55)
		end)
		task.delay(mv.Active * 0.4, function()
			thrust(rootPos(m, b) + V(f * 1.2, 0.9, 0.5), f, 0, 7, 0.8, VIO, 0.1)
		end)
	end)
	R(J, "Up", nil, function(_m, _c, b, f, r)
		local p = b + V(f * 0.4, 1.3, 0.5)
		plume(p, r * 1.55, -70, 150, f, 0.6)
		flies(p + V(0, 2, 0), 4, 1.7, 0.6, 0.65, V(0, 2.6, 0))
		scales(p + V(0, 1.6, 0), 8, 2, 0.6)
	end)
	R(J, "Sp1", nil, function(_m, _c, b, f, _r)
		plume(b + V(f * 1.6, 0.6, 0.4), 1.5, -60, 60, f, 0.34)
		scales(b + V(f * 2.4, 0.6, 0), 8, 1.8, 0.6)
	end)
	-- 蝶の ワルツ：体の まわりを 輪に なって まわる
	R(J, "Sp2", nil, function(m, _c, b, f, r, mv)
		local t = mv.Active + 0.35
		for i = 0, 5 do
			local a0 = i / 6 * PI * 2
			play("papillonfx", "Fly", 0.72, t, function(u)
				local a = a0 + f * u * PI * 2.6
				local p = rootPos(m, b)
				local wing = 0.35 + 0.65 * math.abs(math.cos(u * t * 17 + i))
				return CN(p + V(math.cos(a) * r * 0.95, 0.5 + math.sin(a) * 1.1, math.sin(a) * -1.6)) * A(0, 0, math.cos(a) * -0.6), V(wing, 1, 1) * pop(u, 0.14, 0.25)
			end)
		end
		plume(rootPos(m, b) + V(0, 0.3, 0.4), r * 1.05, -160, 60, f, 0.5)
		task.delay(mv.Active * 0.5, function()
			plume(rootPos(m, b) + V(0, 0.5, 0.4), r * 1.05, 200, -20, f, 0.5)
			scales(rootPos(m, b), 12, r, 0.7)
		end)
	end)
	-- 毒の 花吹雪：大きな 羽が ひらいて りんぷんの 風
	R(J, "Sp3", function(m, b, _f, mv)
		wings(function()
			return rootPos(m, b) + V(0, 0.8, 0)
		end, 1.75, mv.Startup + mv.Active + 0.45)
	end, function(m, c, b, f, r)
		local p = rootPos(m, b)
		every(3, 0.05, function(i)
			local k = r * (0.8 + i * 0.28)
			K.arc(p + V(f * (0.8 + i * 0.9), 0.6, 0.3), k, k, 0, -52, 52, 0.55, i % 2 == 0 and VIO or LILAC, 0.05, 0.36, f, WHITE)
		end)
		for i = 1, 7 do
			task.delay(i * 0.02, fly, p + V(f * 1, r1(), 0.5), p + V(f * (4.5 + rnd() * 4), r1() * 3 + 1, 0.5), 0.6 + rnd() * 0.4, 0.7, 0.6)
		end
		scales(c, 24, r * 1.3, 0.85)
	end)
	-- 羽化：さなぎの 光が われて とびたつ
	R(J, "Rise", function(m, b, _f, mv)
		K.oval(b + V(0, 0, 0.4), 1.8, 3, 0.9, 1.8, LILAC, mv.Startup + 0.05, 0.2)
		wings(function()
			return rootPos(m, b) + V(0, 0.8, 0)
		end, 1.2, mv.Startup + mv.Active + 0.25)
	end, function(m, _c, b, f, _r)
		every(5, 0.05, function(i)
			local p = rootPos(m, b)
			scales(p - V(0, 1.4, 0), 5, 1.4, 0.6)
			fly(p + V(r1(), -1.6, 0.5), p + V((i % 2 == 0 and 1 or -1) * 2, -0.6, 0.5), 0.55, 0.55)
			if i % 2 == 0 then
				plume(p, 2.4, i * 90, i * 90 + 150, f, 0.36)
			end
		end)
	end)
	MoveFX.ULTS.papillonUlt = {
		melee = true,
		pre = function(m, b, _f, t)
			wings(function()
				return rootPos(m, b) + V(0, 1, -0.6)
			end, 2.7, t + 0.7)
			every(12, t / 13, function(i)
				local a = i * 2.4
				fly(b + V(math.cos(a) * 9, math.sin(a) * 6 + 2, -0.8), b + V(math.cos(a) * 1.6, math.sin(a) * 1.6 + 0.5, -0.8), 0.9, 0.5)
			end)
		end,
		wave = function(m, b, f, _r, i)
			local o = b + V(f * 3, 0.6, 0.4)
			thrust(b + V(f * 1.2, 0.5 + (i % 3 - 1) * 0.6, 0.5), f, (i % 3 - 1) * 9, 5.4, 0.45, i % 2 == 0 and VIO or LILAC)
			plume(o, 2.8 + i * 0.12, i * 70, i * 70 + 150, f, 0.5)
			-- 相手を おおう 蝶
			for k = 0, 3 do
				local a = i * 0.9 + k * PI / 2
				fly(o + V(math.cos(a) * 6.5, math.sin(a) * 4.5, -0.6), o + V(math.cos(a + 1.4) * 1.9, math.sin(a + 1.4) * 1.9, -0.6), 1, 0.36, 0.6)
			end
			scales(o, 7, 3, 0.5)
		end,
		fin = function(m, _c, b, f, _r)
			local o = b + V(f * 3.4, 1, 0)
			for i = 1, 22 do
				local a = i / 22 * PI * 2
				task.delay((i % 4) * 0.03, fly, o + V(math.cos(a) * 1.4, math.sin(a) * 1.4, 0.2), o + V(math.cos(a) * (9 + rnd() * 5), math.sin(a) * (7 + rnd() * 3) + 2, 0.4), 1 + rnd() * 0.7, 0.95)
			end
			every(3, 0.07, function(i)
				H.halo(o - V(0, 0, 0.6), 2, 18 + i * 6, i == 1 and WHITE or LILAC, 0.5)
			end)
			scales(o, 40, 9, 1.1)
		end,
	}
	RichFX.IMPACT.papillon = function(c: Vector3, k: number, f: number)
		scales(c, math.floor(7 * k), 1.7 * k, 0.5)
		if k > 1.2 then
			flies(c, 3, 1.5 * k, 0.55, 0.55, V(f * 1.4, 1.2, 0))
		end
		H.halo(c + V(0, 0, 0.6), 0.5 * k, 2.6 * k, LILAC, 0.24)
	end
	RichFX.TAIL.papillon = function(p: Vector3, _r: number, f: number, i: number)
		if i % 2 == 0 then
			scales(p - V(f * 0.5, 0, 0), 2, 0.9, 0.55)
		end
	end
	H.DIVE.diveFly = {
		build = function(add, _f)
			for _, q in bits("papillonfx", "Rapier", 2.1) do
				add(q.p, CN(0, -0.2, 0.7) * A(0, 0, PI) * CN(q.off))
			end
			for s = -1, 1, 2 do
				for _, q in bits("papillonfx", "WingU", 0.95) do
					add(q.p, CN(0, 1.4, -0.7) * A(0, s > 0 and 0 or PI, 0) * A(0, 0, rad(24)) * CN(q.off))
				end
			end
		end,
		trail = function(pos, _f)
			scales(pos + V(0, 1, 0), 3, 1, 0.5)
		end,
		land = function(at, _f)
			K.oval(at + V(0, 0.25, 0.7), 1, 0.14, 7, 0.6, VIO, 0.36, 0.28)
			H.impactStar(at + V(0, 0.7, 0.3), 1.8, LILAC, V(0, 1, 0))
			flies(at + V(0, 1.2, 0), 8, 3.2, 0.7, 0.75, V(0, 2, 0))
			scales(at + V(0, 0.8, 0), 18, 4, 0.7)
			H.dust(at, 1, 4, 0.8)
			H.dust(at, -1, 4, 0.8)
		end,
		snd = { "swing", 1.4, "claw", 1.2 },
	}
	R(J, "Low", nil, function(m, _c, b, f, r)
		local g = K.ground(m, b) + V(f * 1, 0.5, 0.5)
		K.arc(g, r * 1.7, r * 0.4, 0, -140, 25, 0.42, VIO, 0.05, 0.26, f, WHITE)
		scales(g + V(f * 2.6, 0.3, 0), 6, 1.4, 0.5)
	end)
	R(J, "Low2", nil, function(m, _c, b, f, _r)
		local g = K.ground(m, b)
		thrust(g + V(f * 1.4, 0.9, 0.5), f, -4, 5.6, 0.6, VIO, 0.09)
		plume(g + V(f * 1.6, 1, 0.4), 2.4, 60, -60, f, 0.42)
		flies(g + V(f * 3.6, 0.9, 0), 3, 1.6, 0.6, 0.6, V(f * 1.2, 1.4, 0))
		H.dust(g + V(f, 0, 0), f, 5, 0.7)
	end)
	R(J, "DownSm", nil, function(m, _c, b, f, r)
		local g = K.ground(m, b)
		K.arc(g + V(0, 0.6, 0.4), r * 1.35, r * 0.4, 0, -210, 150, 0.7, VIO, 0.09, 0.36, f, WHITE)
		K.oval(g + V(0, 0.3, 0.7), 0.8, 0.14, r * 1.5, 0.6, LILAC, 0.4, 0.26)
		for s = -1, 1, 2 do
			for i = 1, 3 do
				task.delay(i * 0.02, fly, g + V(s * 0.8, 0.8, 0.5), g + V(s * r * (0.7 + i * 0.25), 0.8 + i * 0.7, 0.5), 0.62, 0.62)
			end
		end
		scales(g + V(0, 0.8, 0), 18, r * 1.2, 0.7)
	end)
	R(J, "UpSm", nil, function(m, _c, b, f, r)
		local p = b + V(f * 0.3, 2, 0.4)
		wings(function()
			return rootPos(m, b) + V(0, 0.8, 0)
		end, 1.4, 0.5)
		plume(p, r * 1.3, -60, 170, f, 0.6)
		thrust(p, f, 90, 5, 0.6, LILAC, 0.09)
		flies(p + V(0, 2.4, 0), 6, 2, 0.66, 0.75, V(0, 3, 0))
		scales(p + V(0, 2, 0), 12, 2.6, 0.7)
	end)
end

-- ミラー
do
	local J = "mirror"
	R(J, "1", nil, function(_m, c, b, f, r)
		cut(b + V(f * 0.7, 0.5, 0.5), r * 1.4, 95, -50, f, 0.55)
		shards(c, 2, 0.5, 8, 6, 0.4, f)
	end)
	R(J, "2", nil, function(_m, c, b, f, r)
		cut(b + V(f * 0.7, 0.5, 0.5), r * 1.42, -60, 100, f, 0.55)
		shards(c, 2, 0.5, 8, 8, 0.4, f)
	end)
	-- 盾で ドン：鏡の 面が ひかって かけらが 前へ
	R(J, "3", nil, function(_m, c, b, f, r)
		glass(b + V(f * 2.6, 0.5, 0.2), 1.35, 0.26, { yaw = -62 * f, burst = 6, f = f })
		K.oval(b + V(f * 3, 0.5, 0.4), 0.4, 1.2, 1, r * 1.3, WHITE, 0.3, 0.22)
		H.speedLines(b + V(f * 1.6, 0.4, 0), f, ICE, 4, 6)
	end)
	-- 鏡わたり：鏡に きえて、むこうの 鏡から きりぬける
	R(J, "Side", function(m, b, f, mv)
		glass(b + V(f * 1.5, 0.5, -0.9), 1.5, mv.Startup + 0.12, { yaw = -58 * f, burst = 5 })
	end, function(m, _c, b, f, r, mv)
		ghost(m, V(-f * 0.4, 0, -0.5), 0.3)
		H.speedLines(b, f, ICE, 5, 11)
		task.delay(mv.Active * 0.45, function()
			local p = rootPos(m, b)
			ghost(m, V(-f * 1.2, 0, -0.5), 0.26)
			cut(p + V(f * 0.8, 0.5, 0.5), r * 1.55, 160, -40, f, 0.85)
			blades(p + V(f * 1.4, 0.4, 0), f, -28, 32, 4, 3.6, 0.95)
			glint(p + V(f * 3.6, 0.8, 0), 1.7)
			shards(p + V(f * 2.6, 0.4, 0), 6, 0.7, 14, 9, 0.6, f)
		end)
	end)
	R(J, "Up", nil, function(_m, _c, b, f, r)
		local p = b + V(f * 0.4, 1.2, 0.5)
		cut(p, r * 1.5, -70, 150, f, 0.7)
		blades(p, f, 66, 114, 4, 3.8, 0.9)
		-- プリズム：七色の うすい すじ
		for i, c in { rgb(255, 120, 130), rgb(255, 220, 120), rgb(130, 240, 170), rgb(130, 180, 255) } do
			K.spike(p + V((i - 2.5) * 0.5, 1.2, -0.7), 90 - (i - 2.5) * 9, 5, 0.34, c, NEON, 0.45, 0.12, i * 0.012)
		end
		glint(p + V(0, 3.2, 0), 1.4)
	end)
	R(J, "Sp1", nil, function(_m, _c, b, f, _r)
		blades(b + V(f * 1, 0.6, 0), f, -20, 20, 3, 2.4, 0.7, 0.3)
		H.speedLines(b + V(f * 2, 0.6, 0), f, ICE, 3, 6)
		glint(b + V(f * 2.2, 0.7, 0), 1.2)
	end)
	-- はね返しの 鏡：まえに 大きな 鏡。出している あいだ とびどうぐを はね返す
	R(J, "Sp2", nil, function(m, _c, b, f, r, mv)
		local p = rootPos(m, b) + V(f * 2.3, 0.6, 0)
		glass(p, 2.1, mv.Active + 0.3, { yaw = -66 * f, burst = 7, f = f })
		K.oval(p, 0.5, 1.6, 1.3, r * 1.15, SILVER, 0.36, 0.22)
		glint(p + V(f * 0.4, 1.4, 0), 1.8)
		blades(p, f, -50, 50, 5, 2.6, 0.7, mv.Active + 0.2)
	end)
	-- 万華鏡ブレイク：うしろに 鏡が 花の ように ひらき、いっきに くだける
	R(J, "Sp3", function(m, b, f, mv)
		local o = b + V(f * 1.6, 1.6, -2.4)
		for i = 0, 5 do
			local a = i / 6 * PI * 2
			task.delay(i * mv.Startup * 0.1, glass, o + V(math.cos(a) * 2.7, math.sin(a) * 2.7, 0), 1.15, mv.Startup * 0.9, { burst = 3, spin = 360 })
		end
	end, function(m, _c, b, f, r)
		local g = K.ground(m, b)
		local at = b + V(f * 3.6, 0.6, 0)
		cut(b + V(f * 0.4, 1, 0.5), 5, 140, -40, f, 1.1)
		blades(at, f, -40, 220, 10, 4.4, 1.25, 0.5)
		task.delay(0.05, function()
			shards(at, 14, 1, 17, 14, 0.8)
			H.halo(at, 1.4, r * 2.6, SILVER, 0.36)
			glint(at, 3)
			H.dust(g + V(f * 3, 0, 0), f, 5, 1)
		end)
	end)
	-- 鏡ぬけ：足もとの 鏡に しずんで 上の 鏡から
	R(J, "Rise", function(m, b, _f, mv)
		glass(K.ground(m, b) + V(0, 0.2, 0), 1.7, mv.Startup + 0.25, { tilt = FLAT, burst = 6 })
	end, function(m, _c, b, f, _r)
		ghost(m, V(0, -1.4, -0.5), 0.3)
		every(4, 0.06, function(i)
			local p = rootPos(m, b)
			shards(p - V(0, 1.6, 0), 2, 0.6, 5, 2, 0.5)
			cut(p + V(0, 0.4, 0.4), 2.5, i * 120, i * 120 + 170, f, 0.42)
		end)
	end)
	MoveFX.ULTS.mirrorUlt = {
		melee = true,
		pre = function(m, b, f, t)
			-- 鏡に かこまれる
			for i = 0, 6 do
				local a = rad(-25 + i * 38)
				task.delay(i * t * 0.1, glass, b + V(f * 2.5 + math.cos(a) * 9.5, 1.2 + math.sin(a) * 6.5, -3.4), 2, t + 2 - i * t * 0.1, { spin = 360 })
			end
			every(3, t * 0.28, function(i)
				glint(b + V(r1() * 4, 2 + r1() * 2, -1), 2 + i)
			end)
		end,
		wave = function(m, b, f, _r, i)
			-- あちこちの 鏡から とびだす 分身の 斬撃
			local o = b + V(f * 3, 0.7, 0.4)
			local d = ({ 24, -30, 78, 0, -62, 48 })[i % 6 + 1]
			local v = dir(d, f)
			local L = 5.4
			thrust(o - v * L, f, d, L * 2, 0.55, i % 2 == 0 and ICE or SILVER, 0.08)
			ghost(m, V(f * (2 + i % 3), (i % 2) * 1.6, -0.9), 0.24)
			shards(o, 4, 0.8, 12, 10, 0.5)
			if i % 2 == 0 then
				glint(o + v * 2, 1.2)
			end
		end,
		fin = function(_m, _c, b, f, _r)
			local o = b + V(f * 3.4, 1.4, 0)
			blades(o, f, 0, 340, 16, 10, 2.5, 0.75)
			shards(o, 34, 1.9, 32, 24, 1.2)
			every(3, 0.06, function(i)
				H.halo(o - V(0, 0, 0.6), 2, 18 + i * 6, i == 1 and WHITE or ICE, 0.5)
			end)
			glint(o, 7)
		end,
	}
	RichFX.IMPACT.mirror = function(c: Vector3, k: number, f: number)
		glint(c, 1.1 * k)
		shards(c, math.floor(3 * k), 0.5 * k, 9 * k, 8, 0.5, f)
	end
	RichFX.TAIL.mirror = function(p: Vector3, _r: number, f: number, i: number)
		if i % 4 == 0 then
			K.star(p - V(f * 0.6, r1() * 0.4, 0), 0.8, i % 8 == 0 and WHITE or ICE, 0.22, 0.3)
		end
	end
	H.DIVE.diveMirror = {
		build = function(add, _f)
			for _, q in bits("mirrorfx", "Shard", 4.4) do
				add(q.p, CN(0, -1.4, 0.2) * A(0, rad(20), PI) * CN(q.off))
			end
			for s = -1, 1, 2 do
				for _, q in bits("mirrorfx", "Shard", 2.4) do
					add(q.p, CN(s * 1.3, 0.4, -0.3) * A(0, 0, PI + rad(16 * s)) * CN(q.off))
				end
			end
		end,
		trail = function(pos, _f)
			K.star(pos + V(r1() * 1.2, 1.4, 0), 0.7, rnd() < 0.5 and ICE or WHITE, 0.24, 0.3)
		end,
		land = function(at, _f)
			blades(at, 1, 20, 160, 7, 3.8, 1.35, 0.55)
			shards(at + V(0, 0.8, 0), 14, 0.95, 15, 13, 0.8)
			K.oval(at + V(0, 0.25, 0.7), 1, 0.14, 7.4, 0.6, ICE, 0.36, 0.3)
			glint(at + V(0, 1.4, 0), 3)
			H.dust(at, 1, 5, 1)
			H.dust(at, -1, 5, 1)
		end,
		snd = { "swing", 0.9, "glass", 0.8 },
	}
	R(J, "Low", nil, function(m, _c, b, f, r)
		local g = K.ground(m, b) + V(f * 1, 0.5, 0.5)
		K.arc(g, r * 1.6, r * 0.4, 0, -150, 30, 0.5, ICE, 0.05, 0.26, f, WHITE)
		shards(g + V(f * 2.4, 0, 0), 3, 0.45, 8, 6, 0.4, f)
	end)
	-- ゆかの 鏡を すべって、かけらが 足もとから
	R(J, "Low2", function(m, b, f, mv)
		glass(K.ground(m, b) + V(f * 2, 0.15, 0.3), 1.5, mv.Startup + 0.3, { tilt = FLAT })
	end, function(m, _c, b, f, r)
		local g = K.ground(m, b)
		for i = 0, 4 do
			task.delay(i * 0.03, blades, g + V(f * (0.8 + i * 1), -0.3, 0), f, 58, 78, 1, 1.3, 0.9 + i * 0.08, 0.36)
		end
		K.oval(g + V(f * 2.6, 0.25, 0.7), 0.6, 0.12, r * 1.5, 0.5, SILVER, 0.32, 0.22)
		H.dust(g + V(f, 0, 0), f, 4, 0.7)
	end)
	R(J, "DownSm", nil, function(m, _c, b, _f, r)
		local g = K.ground(m, b)
		for s = -1, 1, 2 do
			for i = 0, 3 do
				task.delay(i * 0.025, blades, g + V(s * (0.9 + i * 0.95), -0.4, 0), s, 62 - i * 7, 62, 1, 1.7, 1.25 - i * 0.14, 0.42)
			end
		end
		K.oval(g + V(0, 0.25, 0.7), 0.8, 0.14, r * 1.5, 0.6, ICE, 0.36, 0.28)
		shards(g + V(0, 0.8, 0), 8, 0.7, 13, 9, 0.6)
	end)
	R(J, "UpSm", nil, function(m, _c, b, f, r)
		local g = K.ground(m, b)
		glass(b + V(f * 0.3, 4, -0.5), 1.6, 0.4, { burst = 8 })
		blades(b + V(f * 0.3, 1.8, 0), f, 60, 120, 5, 4, 1.25, 0.45)
		blades(g + V(f * 0.3, -0.2, -0.6), f, 78, 102, 3, 2.6, 1.6, 0.4)
		glint(b + V(f * 0.3, 5, 0), 2.2)
	end)
end

------------------------------------------------------------ とびどうぐ（玉の かわりに 音符・蝶・かけら）
for job, q in { melody = { "melodyfx", "Note", 1.5, 0 }, papillon = { "papillonfx", "Fly", 1.7, 0 }, mirror = { "mirrorfx", "Shard", 1.6, -90 } } :: { [string]: any } do
	RichFX.BODY[job] = function(p: BasePart, info: any, f: number)
		p.Transparency = 1
		local list = bits(q[1], q[2], q[3] * info.r / 1.5)
		for _, b in list do
			b.p.Parent = p
		end
		local t0, trail = os.clock(), 0
		task.spawn(function()
			while p.Parent and #list > 0 do
				local x = os.clock() - t0
				local cf, s = CN(p.Position), Vector3.one
				if job == "papillon" and look() == "bee" then
					if x > trail then
						trail = x + 0.05
						scales(p.Position - V(f * 0.5, 0.2, 0), 1, 0.3, 0.4)
					end
					cf *= CN(0, math.sin(x * 60) * 0.06, 0) * A(0, f * -PI * 0.5 - f * 0.45, 0) * A(rad(8), 0, 0)
				elseif job == "papillon" then
					-- 光る りんぷんの 尾（暗い ステージでも 見える ように）
					if x > trail then
						trail = x + 0.03
						local k = 0.24 + rnd() * 0.2
						local g = H.part(V(k, k, k), CN(p.Position + V(-f * 0.5, r1() * 0.5, -0.2)), rnd() < 0.4 and WHITE or LILAC, BALL)
						H.fade(g, 0.4, { CFrame = g.CFrame + V(-f * 0.6, -0.5, 0), Size = V(0.03, 0.03, 0.03) })
					end
					cf *= CN(0, math.sin(x * 9) * 0.35, 0) * A(rad(-14), 0, rad(-24 * f))
					s = V(0.35 + 0.65 * math.abs(math.cos(x * 16)), 1, 1)
				elseif job == "mirror" then
					cf *= A(0, 0, rad(-90 * f)) * A(0, x * 13, 0)
					s = V(1, 1.25, 1)
				else
					cf *= A(0, 0, math.sin(x * 12) * 0.3)
					s = Vector3.one * (1 + 0.12 * math.sin(x * 20))
				end
				put(list, cf, s)
				task.wait()
			end
			drop(list)
		end)
	end
end

------------------------------------------------------------ 奥義の 大演出（UltShow が つかう）
local Heroine: any = {}
-- 流れ星：尾を ひいて おちる
function Heroine.star(from: Vector3, v: Vector3, k: number, t: number, wait_: number)
	task.delay(wait_, function()
		K.tongue(from + v * t, v * -t * 0.6, k * 0.2, rnd() < 0.5 and WHITE or GOLD, t, -0.2, v * t * 0.2)
		play("melodyfx", "Star", k, t, function(u)
			return CN(from + v * (u * t)) * A(0, 0, u * 5), Vector3.one * pop(u, 0.1, 0.12)
		end)
	end)
end
Heroine.SHOW = {
	-- ライブ会場：バーが 光り、巨大スピーカーの 重低音
	melodyUlt = {
		at = 0.2,
		emblem = function(p, g, f, t, _c)
			for s = -1, 1, 2 do
				speaker(p + V(s * 15, 6, -10), 4.2, t + 0.5, -20 * s, V(0, 20, 0))
				bars(g + V(s * 3, 0, -8), s, 12, 1.9, 9, t + 0.4)
			end
			-- スポットライト
			for i = -2, 2 do
				K.spike(p + V(i * 7, 21, -11), -90 + i * 6, 24, 5, i % 2 == 0 and CYAN or BLUE, NEON, 0.86, t * 0.8, math.abs(i) * 0.05)
			end
		end,
		beat = function(p, g, _f, i, c)
			H.halo(p + V(0, 5, -7), 6, 26 + i * 2, c[i % 2 + 1], 0.34)
			for s = -1, 1, 2 do
				bars(g + V(s * 4, 0, -7), s, 8, 1.9, 7 + i, 0.4)
			end
		end,
		sig = function(g, p, f, c)
			speaker(p + V(f * 4, 5.5, -7), 5.4, 1.5, 0, V(0, 22, 0))
			task.delay(0.2, function()
				bass(g + V(f * 4, 0, 0), 15, 4)
				every(4, 0.08, function(i)
					K.oval(p + V(f * 4, 5, -5), 4, 4, 26 - i * 3, 26 - i * 3, i % 2 == 0 and c[1] or WHITE, 0.6, 0.7, 0)
				end)
				notes(p + V(f * 4, 3, 0), 16, 2.2, 26, 24, 1.3)
			end)
		end,
	},
	-- 千の 蝶：空いっぱいの 大きな 羽
	papillonUlt = {
		at = 0.22,
		emblem = function(p, _g, _f, t, _c)
			wings(function()
				return p + V(0, 6, -9)
			end, 7, t + 0.4)
			every(16, t / 18, function(i)
				local s = i % 2 == 0 and 1 or -1
				fly(p + V(s * 24, r1() * 8 + 6, -7), p + V(s * -4, r1() * 5 + 5, -7), 1.7 + rnd(), 0.9, 2)
			end)
		end,
		beat = function(p, _g, f, i, _c)
			for k = 0, 4 do
				local a = i * 0.8 + k * PI * 0.4
				fly(p + V(f * 3 + math.cos(a) * 17, 4 + math.sin(a) * 11, -6), p + V(f * 3 + math.cos(a + 1) * 6, 3 + math.sin(a + 1) * 5, -6), 1.8, 0.45, 1)
			end
		end,
		sig = function(_g, p, f, c)
			local o = p + V(f * 4, 4, -6)
			wings(function()
				return o
			end, 6, 1.3)
			for i = 1, 26 do
				local a = i / 26 * PI * 2
				local d = V(math.cos(a), math.sin(a), 0)
				task.delay(0.2 + (i % 5) * 0.03, fly, o + d * 3 + V(0, 0, 3), o + d * (20 + rnd() * 9) + V(0, 3, 3), 1.7 + rnd() * 1.3, 1.1)
			end
			task.delay(0.22, function()
				every(3, 0.08, function(i)
					K.oval(o, 3, 3, 27 - i * 5, 22 - i * 4, i == 1 and WHITE or c[i == 0 and 1 or 2], 0.6, 0.6, 0)
				end)
				scales(o + V(0, 0, 5), 50, 17, 1.4)
			end)
		end,
	},
	-- 鏡の 国：巨大な 鏡に とじこめて わる
	mirrorUlt = {
		at = 0.26,
		emblem = function(p, _g, _f, t, _c)
			glass(p + V(0, 6, -10), 8, t + 0.4, {})
			for i = 0, 7 do
				local a = i / 8 * PI * 2
				task.delay(i * 0.04, glass, p + V(math.cos(a) * 19, 6 + math.sin(a) * 13, -9.4), 2.6, t + 0.3 - i * 0.04, { spin = 360 })
			end
		end,
		beat = function(p, _g, f, i, _c)
			local a = i * 1.1
			glass(p + V(f * 3 + math.cos(a) * 14, 5 + math.sin(a) * 9, -7), 3, 0.32, { burst = 6 })
			glint(p + V(f * 3 + math.cos(a + 2) * 10, 5 + math.sin(a + 2) * 7, -5), 4)
		end,
		sig = function(_g, p, f, c)
			local o = p + V(f * 4, 4.5, -5)
			glass(o, 9.5, 0.26, {})
			-- ひび
			for i = 0, 8 do
				K.spike(o + V(0, 0, 0.8), i * 40 + r1() * 12, 9 + rnd() * 4, 0.5, WHITE, NEON, 0.05, 0.16, 0.06 + i * 0.008)
			end
			task.delay(0.26, function()
				shards(o + V(0, 0, 3), 46, 3.4, 40, 34, 1.5)
				blades(o, f, 0, 345, 18, 17, 4.4, 0.8)
				every(3, 0.07, function(i)
					K.oval(o, 4, 4, 28 - i * 5, 24 - i * 4, i == 1 and WHITE or c[i == 0 and 1 or 2], 0.55, 0.6, 0)
				end)
				glint(o + V(0, 0, 3), 15)
			end)
		end,
	},
	-- 女王蜂：巨大な ハチの巣の かべ。むれが うずを まき、いっせいに つっこむ
	beeUlt = {
		at = 0.3,
		emblem = function(p, _g, _f, t, _c)
			for x = -2, 2 do
				for y = 0, 1 do
					local k = 4.6
					task.delay((math.abs(x) + y) * 0.05, play, "papillonfx", "Comb", k, t + 0.4 - math.abs(x) * 0.05, function(u: number)
						local s = pop(u, 0.12, 0.14)
						return CN(p + V(x * 9.4, 1.6 + y * 10.2 + (x % 2) * 5.1, -11)) * A(0, PI, 0), Vector3.one * s, 0.1
					end)
				end
			end
			-- うずを まく むれ
			for i = 1, 14 do
				local a0, r = i / 14 * PI * 2, 8 + (i % 3) * 3.4
				play("papillonfx", "Fly", 1.5 + rnd() * 0.7, t + 0.3, function(u)
					local a = a0 + u * (t + 0.3) * (3.4 - (i % 3) * 0.6)
					return CN(p + V(math.cos(a) * r, 5 + math.sin(a) * r * 0.62 + math.sin(u * 160 + i) * 0.1, -6.4)) * A(0, math.sin(a) > 0 and 2 or -2, 0) * A(math.cos(a) * 0.5, 0, 0), Vector3.one * pop(u, 0.14, 0.14)
				end)
			end
		end,
		beat = function(p, _g, f, i, _c)
			local o = p + V(f * 3, 1.5, -2)
			for k = 0, 4 do
				local a = i * 1.1 + k * PI * 0.4
				fly(o + V(math.cos(a) * 17, math.sin(a) * 10 + 3, -3), o + V(math.cos(a + PI) * 3, math.sin(a + PI) * 2, -3), 1.6, 0.34, 0)
			end
			scales(o, 8, 3, 0.6)
		end,
		sig = function(_g, p, f, c)
			local o = p + V(f * 4, 3, -5)
			for i = 1, 26 do
				local a = i / 26 * PI * 2
				local d = V(math.cos(a), math.sin(a), 0)
				task.delay((i % 6) * 0.02, fly, o + d * (24 + rnd() * 8), o + d * 1.5 + V(0, 0, 0.5), 2 + rnd() * 0.9, 0.34, 0)
			end
			task.delay(0.3, function()
				comb(o, 8, 1.1)
				scales(o + V(0, 0, 4), 46, 9, 1.3)
				every(3, 0.08, function(i)
					K.oval(o, 3, 3, 26 - i * 5, 21 - i * 4, i == 1 and WHITE or c[i == 0 and 1 or 2], 0.6, 0.6, 0)
				end)
			end)
		end,
	},
	-- 聖女：大聖堂の バラ窓が かがやき、色の 光が ふりそそぐ
	glassUlt = {
		at = 0.28,
		emblem = function(p, g, _f, t, _c)
			glass(p + V(0, 9, -11), 9, t + 0.4, {})
			K.oval(p + V(0, 9, -11.2), 6, 6, 20, 20, GOLD, 0.7, 0.9, 0)
			for i = -3, 3 do -- 光の 柱
				task.delay(math.abs(i) * 0.06, function()
					local at = p + V(i * 2.2, 14, -10.4)
					K.spike(at, -90 + i * 11, 30, 3.6, PANE[(i + 3) % 4 + 1], NEON, 0.86, t * 0.9)
				end)
			end
			for s = -1, 1, 2 do
				glass(p + V(s * 20, 7, -11), 4, t + 0.3, {})
			end
			every(8, t / 9, function(i)
				shards(p + V(r1() * 16, 14, -6), 2, 1.2, 3, 2, 1)
				glint(V(p.X + (i % 2 == 0 and 1 or -1) * (4 + i), g.Y + 3, p.Z - 4), 1.6, PANE[i % 4 + 1])
			end)
		end,
		beat = function(p, _g, f, i, _c)
			local x = f * 3 + ((i * 5) % 13 - 6)
			K.spike(p + V(x + 4, 17, -6), -102, 24, 2.6, PANE[i % 4 + 1], NEON, 0.6, 0.3)
			shards(p + V(x, 2, -4), 5, 1.5, 13, 12, 0.7)
			glint(p + V(x, 2, -3), 1.9, PANE[(i + 1) % 4 + 1])
		end,
		sig = function(g, p, f, c)
			local o = p + V(f * 4, 5, -5)
			glass(o, 9.5, 0.3, {})
			for i = 0, 8 do
				K.spike(o + V(0, 0, 0.8), i * 40 + r1() * 12, 9 + rnd() * 4, 0.45, WHITE, NEON, 0.05, 0.16, 0.08 + i * 0.008)
			end
			task.delay(0.3, function()
				shards(o + V(0, 0, 3), 44, 3.2, 38, 32, 1.5)
				blades(o, f, 0, 345, 18, 17, 4.2, 0.8)
				for i = -3, 3 do
					K.spike(V(o.X + i * 4.4, g.Y - 1, p.Z - 5 - math.abs(i) * 0.2), 90, 27 - math.abs(i) * 3, 2.4, PANE[(i + 3) % 4 + 1], NEON, 0.42, 0.5, math.abs(i) * 0.04)
				end
				K.oval(o, 4, 4, 28, 24, c[1], 0.6, 0.6, 0)
				K.oval(o, 3, 3, 20, 17, WHITE, 0.5, 0.5, 0)
			end)
		end,
	},
	-- 歌姫：満月の ライブステージ。スポットライトと 流れ星
	divaUlt = {
		at = 0.24,
		emblem = function(p, g, _f, t, _c)
			local m = H.part(V(17, 17, 0.6), CN(p + V(0, 10, -11.4)), rgb(255, 246, 214), BALL)
			m.Material = NEON
			Theme.keep(m)
			anim(t + 0.4, function(u)
				local s = pop(u, 0.14, 0.14)
				m.Size = V(17 * s, 17 * s, 0.6)
				m.CFrame = CN(p + V(0, 10 - 5 * (1 - out(u / 0.2)), -11.4))
			end, function()
				m:Destroy()
			end)
			for _, q in { { -3, 3, 4.4 }, { 3.4, 1, 3 }, { 0.4, -4, 3.6 }, { -4.8, -2, 2 } } do -- 月の もよう
				local w = H.part(V(q[3], q[3], 0.2), CN(p + V(q[1], 10 + q[2], -11)), rgb(232, 218, 182), BALL)
				Theme.keep(w)
				anim(t + 0.4, function(u)
					w.Size = V(q[3], q[3] * 0.8, 0.2) * pop(u, 0.2, 0.18)
				end, function()
					w:Destroy()
				end)
			end
			for s = -1, 1, 2 do
				speaker(p + V(s * 17, 6, -10), 4, t + 0.5, -20 * s, V(0, 20, 0))
				bars(g + V(s * 1.5, 0, -7), s, 14, 1.5, 9, t + 0.4)
			end
			for i = -2, 2 do -- 交わる スポットライト
				if i ~= 0 then
					K.spike(p + V(i * 9, 22, -10.6), -90 - i * 13, 30, 5, i % 2 == 0 and rgb(255, 220, 130) or CYAN, NEON, 0.8, t * 0.85, math.abs(i) * 0.06)
				end
			end
		end,
		beat = function(p, g, f, i, c)
			H.halo(p + V(0, 8, -8), 6, 22 + i * 2, c[i % 2 + 1], 0.34)
			for s = -1, 1, 2 do
				bars(g + V(s * 3, 0, -5), s, 7, 1.6, 9, 0.45)
			end
			for k = 0, 2 do -- 流れ星
				Heroine.star(p + V(f * -4 + k * 8 + r1() * 4, 17, -5), V(f * 20, -30, 0), 1.6, 0.42, k * 0.06)
			end
		end,
		sig = function(g, p, f, c)
			local o = p + V(f * 4, 4, -5)
			for i = 0, 13 do
				Heroine.star(o + V(-f * 14 + i * 2.4 + r1() * 2, 22 + r1() * 4, 1), V(f * 22, -44, 0), 1.8 + rnd() * 1.3, 0.46, i * 0.025)
			end
			task.delay(0.24, function()
				bass(g + V(f * 4, 0, 0), 13, 3)
				play("melodyfx", "Crescent", 6.5, 0.8, function(u)
					return CN(o + V(0, 2, -2)) * A(0, 0, rad(-40 + 70 * out(u))), Vector3.one * pop(u, 0.16, 0.35), 0.3
				end)
				every(3, 0.08, function(i)
					K.oval(o, 4, 4, 26 - i * 4, 23 - i * 4, i % 2 == 0 and c[1] or WHITE, 0.6, 0.6, 0)
				end)
				notes(o + V(0, 0, 3), 18, 2.2, 28, 24, 1.3)
			end)
		end,
	},
} :: { [string]: any }
Heroine.COLORS = {
	melodyUlt = { CYAN, WHITE, rgb(8, 18, 58) },
	papillonUlt = { rgb(180, 120, 255), rgb(236, 200, 255), rgb(26, 8, 56) },
	mirrorUlt = { rgb(160, 226, 255), WHITE, rgb(14, 22, 44) },
	beeUlt = { rgb(255, 184, 60), rgb(255, 226, 130), rgb(60, 32, 6) },
	glassUlt = { rgb(120, 210, 255), rgb(255, 214, 110), rgb(12, 18, 46) },
	divaUlt = { rgb(150, 200, 255), WHITE, rgb(8, 14, 46) },
} :: { [string]: { Color3 } }

-- 進化アバター：当たりに かさねる ぶん（EvoFX が つかう）
Heroine.HITS = {
	melody = function(c: Vector3, r: number, heavy: boolean)
		H.halo(c - V(0, 0, 0.4), r * 0.6, r * (heavy and 3.4 or 2.3), rgb(255, 205, 100), 0.34)
		notes(c, heavy and 5 or 2, 1, 11, 12, 0.6)
	end,
	papillon = function(c: Vector3, r: number, heavy: boolean)
		flies(c, heavy and 5 or 2, r * 0.8, 0.66, 0.65)
		scales(c, heavy and 16 or 8, r * 1.2, 0.6)
	end,
	mirror = function(c: Vector3, r: number, heavy: boolean)
		blades(c, 1, rnd() * 90, rnd() * 90 + 270, heavy and 6 or 3, r * 0.9, 0.9, 0.36)
		glint(c, r * (heavy and 1.2 or 0.7))
	end,
} :: { [string]: any }
-- 進化アバターの 奥義の とどめに たす 光
function Heroine.evoFin(job: string, b: Vector3, f: number)
	local o = b + V(f * 4, 4, -4)
	local skin = look()
	if skin == "bee" then
		comb(o, 6, 1)
		scales(o + V(0, 0, 3), 34, 9, 1.2)
		flies(o + V(0, 0, 3), 12, 11, 1.8, 0.9)
	elseif skin == "diva" then
		for i = 0, 9 do
			Heroine.star(o + V(-f * 12 + i * 3, 19, 2), V(f * 18, -38, 0), 1.5 + rnd(), 0.46, i * 0.03)
		end
		notes(o + V(0, 0, 3), 12, 2, 24, 22, 1.2)
	elseif job == "melody" then
		every(5, 0.05, function(i)
			K.firePillar(o + V((i - 2) * 5, -4 - 1.6, 0), 13 - math.abs(i - 2) * 2, 2)
		end)
		notes(o, 14, 2, 26, 24, 1.3)
	elseif job == "papillon" then
		flies(o + V(0, 0, 3), 16, 11, 1.7, 1.2)
		scales(o + V(0, 0, 3), 36, 14, 1.3)
	else
		shards(o + V(0, 0, 3), 26, 2.6, 32, 28, 1.4)
		glint(o + V(0, 0, 2), 11)
	end
end
-- はね返した：盾が きらっと 光る
function Heroine.reflect(c: Vector3, f: number)
	glass(c + V(-f * 0.3, 0, 0.3), 1.2, 0.3, { yaw = -60 * f })
	glint(c, 2.2)
	K.oval(c, 0.4, 1, 1.1, 3.4, WHITE, 0.3, 0.2)
end

-- 音の えらびかた
for _, job in { "melody", "papillon", "mirror" } do
	for name, b in { ["1"] = "punch", ["2"] = "punch2", ["3"] = "kick", Side = "smash", Up = "punchUp", Sp1 = "smash", Sp2 = "smash", Sp3 = "smash", Rise = "punchUp" } :: { [string]: string } do
		MoveFX._base[job .. name] = b
	end
	MoveFX._base[job .. "Ult"] = "ultFlame"
end

K.heroine = { speaker = speaker, bass = bass, bars = bars, notes = notes, flies = flies, scales = scales, glass = glass, shards = shards, glint = glint, bits = bits, put = put, skins = SKIN }
return Heroine
