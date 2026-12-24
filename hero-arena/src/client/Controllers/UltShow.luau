--!strict
-- 奥義の 大演出：いつもの わざ（RichFX の ULTS）に かさねて、画面 いっぱいの ショーを つくる
-- pre … うしろが 暗くなり、タイプの 決め絵と 光の すじ／wave … だんごとの 大きな 波／fin … とどめの 一発
-- ぜんぶ 見た目 だけ。キャラより おく（Z が マイナス）に おいて、たたかいは 見えるように する
local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent:WaitForChild("FxTheme"))
local task = Theme.task -- 進化アバターの 色を ひきつぐ task
local os, TweenInfo = Theme.os, Theme.TweenInfo -- スローに あわせる
-- かたづけ係：Debris は 1000こを こえると 古い ものから 消して しまう（派手な 奥義が とちゅうで 欠ける）ので つかわない
local Debris = {}
function Debris:AddItem(x: Instance, t: number)
	task.delay(t + 0.3, x.Destroy, x) -- 光が きえる まえに 消さない
end
local MoveFX: any = require(script.Parent:WaitForChild("MoveFX"))
local _ = require(script.Parent:WaitForChild("RichFX"))
local _ = require(script.Parent:WaitForChild("ClockFX"))
require(script.Parent:WaitForChild("OniFX"))
require(script.Parent:WaitForChild("LowFX"))
local Heroine: any = require(script.Parent:WaitForChild("HeroineFX"))
local H, K = MoveFX._h, MoveFX._r
local part, fade, disc, halo, impactStar, dust, sparks, chunks = H.part, H.fade, H.disc, H.halo, H.impactStar, H.dust, H.sparks, H.chunks
local V, CN, A = Vector3.new, CFrame.new, CFrame.Angles
local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
local MAT, ES, ED = Enum.Material, Enum.EasingStyle, Enum.EasingDirection
local WHITE = Color3.new(1, 1, 1)
local rgb = Color3.fromRGB
local rnd = math.random
local function r1(): number
	return rnd() * 2 - 1
end
local function dir(deg: number): Vector3
	local a = math.rad(deg)
	return V(math.cos(a), math.sin(a), 0)
end
local function tw(p: Instance, t: number, goal: any, s: Enum.EasingStyle?, d: Enum.EasingDirection?)
	TweenService:Create(p, TweenInfo.new(t, s or ES.Quint, d or ED.Out), goal):Play()
end

local BACK = 2.15 -- 背景が のこる 長さ
local Show: any = {}

-- { メイン, サブ, 背景の こい色 }
local C: { [string]: { Color3 } } = {
	beastUlt = { rgb(110, 235, 255), rgb(200, 130, 255), rgb(12, 16, 52) },
	flameUlt = { rgb(255, 90, 30), rgb(255, 170, 50), rgb(58, 8, 8) }, -- FIRE の 色（やわらかい 炎に なる）
	magnetUlt = { rgb(255, 60, 80), rgb(70, 140, 255), rgb(26, 12, 48) },
	plantUlt = { rgb(255, 110, 160), rgb(120, 235, 110), rgb(8, 42, 24) },
	rockUlt = { rgb(255, 165, 60), rgb(255, 225, 140), rgb(48, 24, 12) },
	iceUlt = { rgb(130, 220, 255), WHITE, rgb(8, 30, 70) },
	voltUlt = { rgb(255, 230, 60), rgb(110, 175, 255), rgb(24, 20, 56) },
	slimeUlt = { rgb(110, 230, 60), rgb(215, 255, 110), rgb(8, 46, 16) },
	windUlt = { rgb(120, 255, 205), WHITE, rgb(6, 46, 48) },
	galaxyUlt = { rgb(170, 130, 255), rgb(255, 225, 130), rgb(10, 4, 40) },
	shadowUlt = { rgb(190, 70, 255), rgb(255, 60, 140), rgb(14, 2, 24) },
	chronoUlt = { rgb(90, 225, 255), rgb(255, 205, 100), rgb(8, 24, 52) },
	oniUlt = { rgb(255, 90, 36), rgb(255, 205, 90), rgb(52, 6, 10) },
}

------------------------------------------------------------ 共通
-- おくの もの：ふわっと 出て、のこって、きえる
local function linger(p: BasePart, tr: number, hold: number, size: Vector3?)
	local goal = size or p.Size
	p.Transparency = 1
	if size then
		p.Size = size * 0.25
	end
	tw(p, 0.22, { Transparency = tr, Size = goal }, ES.Back)
	task.delay(hold, fade, p, 0.4, {})
	Debris:AddItem(p, hold + 0.6)
	return p
end
local function backdrop(c: Vector3, col: { Color3 }, t: number, light: boolean?)
	local p = part(V(150, 90, 0.2), CN(c + V(0, 4, -13)), col[3], nil, MAT.SmoothPlastic)
	p.Transparency = 1
	tw(p, 0.2, { Transparency = 0.12 }, ES.Quad)
	task.delay(t, fade, p, 0.45, {})
	Debris:AddItem(p, t + 0.6)
	-- うしろで ゆっくり まわる 光の すじ（集中線）
	for i = 1, light and 0 or 18 do
		local a = i * 20 + r1() * 6
		local w = i % 3 == 0 and 3.4 or 1.5
		local len = 46
		local function at(x: number, near: number): CFrame
			return CN(c + V(0, 1, -12.4) + dir(x) * (near + len / 2)) * A(0, 0, math.rad(x))
		end
		local s = part(V(len, w, 0.1), at(a, 40), i % 2 == 0 and col[1] or col[2])
		s.Transparency = 1
		tw(s, 0.28, { CFrame = at(a, 9), Transparency = i % 3 == 0 and 0.78 or 0.6 })
		task.delay(0.28, tw, s, t - 0.28, { CFrame = at(a + 16, 7) }, ES.Linear)
		task.delay(t, fade, s, 0.3, { Size = V(len, 0.05, 0.1) })
		Debris:AddItem(s, t + 0.5)
	end
end
-- ふとい 光の トゲが 全方向へ
local function crown(c: Vector3, n: number, len: number, w: number, a: Color3, b: Color3, t: number, z: number)
	local a0 = rnd() * 360
	for i = 1, n do
		local d = dir(a0 + i / n * 360 + r1() * 7)
		local l = len * (i % 2 == 0 and 1 or 0.62) * (0.85 + rnd() * 0.3)
		K.tongue(c + d * 1.4, d * l, w * (i % 2 == 0 and 1 or 0.7), i % 3 == 0 and WHITE or (i % 2 == 0 and a or b), t, z, Vector3.zero)
	end
end
-- 天まで とどく 光の 柱
local function beam(g: Vector3, w: number, a: Color3, b: Color3, t: number)
	for i, L in { { 1.5, a, 0.55, -3.4 }, { 0.9, b, 0.3, -3 }, { 0.4, WHITE, 0.05, -2.6 } } do
		local k, z = L[1] :: number, L[4] :: number
		local p = part(V(70, 0.4, 0.4), CN(g + V(0, 34, z)) * A(0, 0, math.pi / 2), L[2] :: Color3, CYL)
		p.Transparency = L[3] :: number
		tw(p, 0.09, { Size = V(70, w * k, w * k * 0.3) }, ES.Back)
		task.delay(0.12 + (3 - i) * 0.04, fade, p, t, { Size = V(70, 0.1, 0.1) }, ES.Quad)
		Debris:AddItem(p, t + 0.5)
	end
end
-- あとに のこる 光の つぶ（ゆっくり のぼる）
local function embers(c: Vector3, n: number, r: number, a: Color3, b: Color3)
	for i = 1, n do
		local s = 0.25 + rnd() * 0.45
		local p = part(V(s, s, s), CN(c + V(r1() * r, r1() * r * 0.5, r1() * 1.5)) * A(rnd() * 6, 0, rnd() * 6), i % 2 == 0 and a or b)
		fade(p, 0.7 + rnd() * 0.7, { CFrame = p.CFrame + V(r1() * 2.5, 4 + rnd() * 7, 0), Size = V(0.05, 0.05, 0.05) }, ES.Sine)
	end
end
-- 左右へ 走る 地面の 光
local function groundWave(g: Vector3, len: number, a: Color3)
	for s = -1, 1, 2 do
		for i = 1, 7 do
			task.delay(i * 0.025, function()
				local h = 5.6 - i * 0.55
				K.tongue(g + V(s * i * len / 7, -0.2, 0.4), V(s * 1.4, h, 0), 1.5, i % 2 == 0 and WHITE or a, 0.34, 0, V(s, 0.8, 0))
			end)
		end
	end
	K.oval(g + V(0, 0.25, 0.8), 2, 0.2, len * 1.15, 0.9, a, 0.45, 0.5)
end
local function finale(g: Vector3, p: Vector3, f: number, c: { Color3 })
	local w = part(V(3, 3, 3), CN(p + V(0, 0, -1.6)), WHITE, BALL)
	fade(w, 0.2, { Size = V(24, 24, 2) }, ES.Quint)
	beam(g, 7.5, c[1], c[2], 0.5)
	crown(p, 16, 19, 2, c[1], c[2], 0.42, -1.2)
	for i = 0, 2 do
		task.delay(i * 0.07, halo, p + V(0, 0, 0.3), 4, 50 - i * 11, i == 1 and WHITE or c[i == 0 and 1 or 2], 0.6)
	end
	groundWave(g, 17, c[1])
	dust(g, 1, 8, 2)
	dust(g, -1, 8, 2)
	sparks(p, c[1], 60, 95, 1.8)
	task.delay(0.12, embers, p, 26, 12, c[1], c[2])
	local l = part(V(0.2, 0.2, 0.2), CN(p + V(0, 0, 5)), WHITE)
	l.Transparency = 1
	local pl = Instance.new("PointLight")
	pl.Color, pl.Range, pl.Brightness = Theme.col(c[1]), 45, 9
	pl.Parent = l
	tw(pl, 0.7, { Brightness = 0 }, ES.Quad)
	Debris:AddItem(l, 0.8)
end

-- 一直線の 巨大な 斬りあと
local function bigCut(c: Vector3, len: number, deg: number, w: number, a: Color3, t: number)
	local cf = CN(c) * A(0, 0, math.rad(deg))
	for i, L in { { a, 1 }, { WHITE, 0.4 } } do
		local ww = w * (L[2] :: number)
		local p = part(V(len * 0.08, ww, 0.1), cf + V(0, 0, i * 0.12), L[1] :: Color3)
		tw(p, 0.07, { Size = V(len, ww, 0.1) })
		task.delay(0.12, fade, p, t, { Size = V(len * 1.08, 0.02, 0.1) }, ES.Quad)
		Debris:AddItem(p, t + 0.4)
	end
end
local function moon(c: Vector3, d: number, col: Color3, hold: number)
	local h = disc(c - V(0, 0, 0.3), d, col, 0.7)
	linger(h, 0.72, hold, V(0.15, d * 1.22, d * 1.22))
	linger(disc(c, d, col, 0), 0.08, hold, V(0.15, d, d))
end

------------------------------------------------------------ タイプごと：emblem（うしろの 決め絵）・beat（だんごと）・sig（とどめ）
type Sig = { emblem: (Vector3, Vector3, number, number, { Color3 }) -> (), beat: (Vector3, Vector3, number, number, { Color3 }) -> (), sig: (Vector3, Vector3, number, { Color3 }) -> (), at: number?, light: boolean? }
local T: { [string]: Sig } = {}

-- 満月を 三本の ツメが きりさく
T.beastUlt = {
	at = 0.16,
	emblem = function(p, g, f, t, c)
		moon(p + V(0, 5, -9), 21, rgb(214, 240, 255), t)
	end,
	beat = function(p, g, f, i, c)
		for k = -1, 1 do
			bigCut(p + V(f * 2 + k * 1.7, k * 0.8, -0.8), 17, (i % 2 == 0 and 58 or -58) * f, 0.6, i % 2 == 0 and c[1] or c[2], 0.2)
		end
	end,
	sig = function(g, p, f, c)
		for k = -1, 1 do
			task.delay((k + 1) * 0.03, bigCut, p + V(k * 5, 2, 0.6), 46, 60 * f, 2, c[1], 0.45)
			task.delay(0.1 + (k + 1) * 0.02, bigCut, p + V(k * 5, 2, 0.9), 40, -60 * f, 1.3, c[2], 0.42)
		end
	end,
}
-- 太陽の ような 巨大いん石
T.flameUlt = {
	at = 0.16,
	emblem = function(p, g, f, t, c)
		moon(p + V(0, 6, -9), 17, rgb(255, 150, 50), t)
		for k = 0, math.floor(t / 0.14) do
			task.delay(k * 0.14, function()
				for i = 1, 5 do
					local d = dir(rnd() * 360)
					K.tongue(p + V(0, 6, -9.5) + d * 7.5, d * 7, 3.4, K.FIRE[2 + i % 3], 0.3, 0, V(0, 1, 0))
				end
			end)
		end
	end,
	beat = function(p, g, f, i, c)
		local s = i % 2 == 0 and 1 or -1
		K.firePillar(g + V(s * (4 + i * 1.2), 0, -1.5), 9 + i, 1.7)
	end,
	sig = function(g, p, f, c)
		local from = g + V(-f * 15, 32, -7)
		local m = K.boulder(from, 8.5, 0.18)
		if Theme.now() then -- 進化：岩の かわりに 青い 太陽（EvoFX）
			m.Transparency = 1
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					d.Transparency = 1
				end
			end
		end
		tw(m, 0.17, { CFrame = CN(g + V(f, 3, -7)) * A(2, 1, 3) }, ES.Quad, ED.In)
		for k = 1, 5 do
			task.delay(k * 0.028, function()
				for i = 1, 3 do
					K.tongue(m.Position + V(r1() * 2.5, r1() * 2.5, -0.6), V(-f * 7, 13, 0), 5, K.FIRE[1 + i], 0.3, 0, V(0, 2, 0))
				end
			end)
		end
		task.delay(0.17, function()
			K.explode(g + V(f, 3, 0), 7.5, 9, 1.35)
			for i = -4, 4 do
				if i ~= 0 then
					task.delay(math.abs(i) * 0.04, K.firePillar, g + V(i * 4, 0, -1.4), 19 - math.abs(i) * 2, 2.6)
				end
			end
		end)
	end,
}
-- 天から 大きな U字じしゃく
local function horseshoe(c: Vector3, s: number, col: { Color3 }): { BasePart }
	local o = {}
	for i = 0, 10 do
		local a = i * 18
		table.insert(o, part(V(s * 0.36, s * 0.42, s * 0.4), CN(c + dir(a) * s) * A(0, 0, math.rad(a)), a < 90 and col[1] or col[2], nil, MAT.SmoothPlastic))
	end
	for x = -1, 1, 2 do
		local cc = x > 0 and col[1] or col[2]
		table.insert(o, part(V(s * 0.36, s * 0.9, s * 0.4), CN(c + V(x * s, -s * 0.45, 0)), cc, nil, MAT.SmoothPlastic))
		table.insert(o, part(V(s * 0.38, s * 0.42, s * 0.42), CN(c + V(x * s, -s * 1.1, 0)), rgb(225, 232, 245), nil, MAT.Metal))
	end
	return o
end
T.magnetUlt = {
	at = 0.17,
	emblem = function(p, g, f, t, c)
		for _, q in horseshoe(p + V(0, 8, -9), 8, c) do
			linger(q, 0.15, t, q.Size)
		end
	end,
	beat = function(p, g, f, i, c)
		for s = -1, 1, 2 do
			K.zbolt(p + V(-8, 9 - i * 0.4, -5) * V(s, 1, 1), p + V(s * -1, 0, -1), s > 0 and c[1] or c[2], 6, 2, 0.2, 0.8)
		end
		if i % 3 == 0 then
			K.fieldLines(p, 9 + i, 0.26, i % 2 == 0)
		end
	end,
	sig = function(g, p, f, c)
		for _, q in horseshoe(g + V(0, 30, -1.6), 6.5, c) do
			tw(q, 0.16, { CFrame = q.CFrame - V(0, 22.6, 0) }, ES.Quad, ED.In)
			task.delay(0.42, fade, q, 0.3, { CFrame = q.CFrame - V(0, 21, 0) })
			Debris:AddItem(q, 0.9)
		end
		task.delay(0.16, function()
			K.quake(g, 13)
			K.magArcs(p, 15, 8)
			K.fieldLines(p, 17, 0.55, true)
			K.scrap(p, 34, 19, false, 0.5)
		end)
	end,
}
-- 画面いっぱいの 薔薇
T.plantUlt = {
	at = 0.26,
	emblem = function(p, g, f, t, c)
		for s = -1, 1, 2 do
			K.vine(g + V(s * 13, -1, -8), g + V(s * 6, 17, -8), s * 3, 2, 0.35, t - 0.5, true)
			K.vine(g + V(s * 17, -1, -8.5), g + V(s * 15, 14, -8.5), -s * 3, 1.6, 0.3, t - 0.4, true)
		end
	end,
	beat = function(p, g, f, i, c)
		local s = i % 2 == 0 and 1 or -1
		K.flower(g + V(s * (3.5 + i * 1.5), 2.5 + rnd() * 5, -3), 2.6, 0.3)
		K.leaves(p, 12, 11, nil, c[1])
	end,
	sig = function(g, p, f, c)
		if Theme.now() then -- 進化：巨大な 光る木（EvoFX）の 足もとに さく
			for s = -1, 1, 2 do
				K.flower(g + V(s * 7.5, 3, -1.5), 4.5, 0.6)
			end
		else
			K.flower(g + V(0, 9, -5), 13, 0.6)
		end
		for i = -4, 4 do
			if i ~= 0 then
				K.vine(g + V(i * 2, -0.5, -1), g + V(i * 4, 13 - math.abs(i) * 1.6, -1), r1() * 3, 1.5, 0.12, 0.6, true)
			end
		end
		for k = 0, 2 do
			task.delay(0.3 + k * 0.12, K.leaves, p + V(0, 5, 0), 26, 17, nil, c[1])
		end
	end,
}
-- 山が つきあがり、巨大な 岩が おちる
T.rockUlt = {
	at = 0.18,
	emblem = function(p, g, f, t, c)
		for i = -3, 3 do
			K.spike(g + V(i * 6, -3, -9), 90 - i * 4, 21 - math.abs(i) * 3.4, 7, i % 2 == 0 and rgb(92, 78, 70) or rgb(122, 102, 88), MAT.Slate, 0, t, math.abs(i) * 0.04)
		end
	end,
	beat = function(p, g, f, i, c)
		for s = -1, 1, 2 do
			K.spike(g + V(s * (3 + i * 1.7), -1, -1.5), 90 - s * 20, 6 + i, 2.4, rgb(120, 100, 88), MAT.Slate, 0, 0.35, 0)
			K.tongue(g + V(s * (3 + i * 1.7), 0, 0.4), V(s * 2, 5, 0), 1.2, c[1], 0.3, 0, V(0, 1, 0))
		end
	end,
	sig = function(g, p, f, c)
		local m = K.boulder(g + V(0, 36, -10), 14, 0.44)
		tw(m, 0.18, { CFrame = CN(g + V(0, 5.5, -10)) * A(0.6, 1.2, 0.4) }, ES.Quad, ED.In)
		task.delay(0.18, function()
			K.quake(g, 17)
			K.slabs(g, 1, 20, 9, 8, c[1])
			K.slabs(g, -1, 20, 9, 8, c[1])
		end)
		task.delay(0.44, function()
			chunks(g + V(0, 6, 0), 30, 2.8, rgb(120, 104, 92), MAT.Slate, 20, 0.9)
			K.explode(g + V(0, 4, 0), 4.5, 6)
		end)
	end,
}
-- 氷の 城 → くだけちる
T.iceUlt = {
	at = 0.42,
	emblem = function(p, g, f, t, c)
		K.flake(p + V(0, 5, -9), 14, t, c[1])
	end,
	beat = function(p, g, f, i, c)
		for s = -1, 1, 2 do
			K.crystals(g + V(s * (3 + i * 1.8), -0.6, -1.6), 90 - s * 12, 18, 3, 7 + i, 2, 0.4)
		end
		K.snow(p + V(0, 4, 0), 14, 12)
	end,
	sig = function(g, p, f, c)
		for i = -4, 4 do
			K.crystals(g + V(i * 3.6, -1, -3), 90 - i * 5, 9, 3, 21 - math.abs(i) * 3, 3.6, 0.3)
		end
		task.delay(0.42, function()
			chunks(p + V(0, 5, 0), 44, 1.7, c[1], MAT.Glass, 22, 0.95, nil, true)
			K.snow(p + V(0, 5, 0), 50, 18)
			K.flake(p + V(0, 4, -2), 13, 0.5, WHITE)
		end)
	end,
}
-- 雷雲 → 空が われるほどの 雷
T.voltUlt = {
	at = 0.12,
	emblem = function(p, g, f, t, c)
		for i = -5, 5 do
			local d = 9 + rnd() * 4
			linger(part(V(2, 2, 2), CN(p + V(i * 4.2, 17 + r1() * 1.5, -8)), i % 2 == 0 and rgb(58, 56, 92) or rgb(84, 82, 126), BALL, MAT.SmoothPlastic), 0.05, t, V(d, d * 0.7, 3))
		end
	end,
	beat = function(p, g, f, i, c)
		local s = i % 2 == 0 and 1 or -1
		K.strike(g + V(s * 9 + r1() * 4, 27, -3), g + V(s * (3 + rnd() * 8), 0, -2), 1.2)
	end,
	sig = function(g, p, f, c)
		K.strike(g + V(0, 40, -1), g, 4.4)
		for i = 1, 4 do
			local s = i % 2 == 0 and 1 or -1
			task.delay(i * 0.06, K.strike, g + V(s * i * 5 + r1() * 3, 36, -2), g + V(s * i * 4, 0, -1.5), 2.3)
		end
		for i = 0, 5 do
			local d = dir(i * 60 + 20)
			K.zbolt(p, p + d * 19, i % 2 == 0 and c[1] or c[2], 7, 2.6, 0.4, 1.1)
		end
	end,
}
-- 巨大スライムが とびあがって つぶす
local function kingSlime(c: Vector3, s: number, hold: number, z: number?): { BasePart }
	local o = { part(V(s, s * 0.8, s * 0.5), CN(c), rgb(105, 215, 55), BALL, MAT.Glass) }
	for x = -1, 1, 2 do
		table.insert(o, part(V(s * 0.13, s * 0.2, 0.3), CN(c + V(x * s * 0.16, s * 0.08, s * 0.26)), rgb(8, 50, 16), BALL, MAT.SmoothPlastic))
		table.insert(o, part(V(s * 0.05, s * 0.07, 0.3), CN(c + V(x * s * 0.16 + s * 0.02, s * 0.13, s * 0.27)), WHITE, BALL))
	end
	table.insert(o, part(V(s * 0.24, s * 0.05, 0.3), CN(c + V(0, -s * 0.08, s * 0.27)), rgb(8, 50, 16), BALL, MAT.SmoothPlastic))
	for _, q in o do
		Debris:AddItem(q, hold)
	end
	return o
end
T.slimeUlt = {
	at = 0.17,
	emblem = function(p, g, f, t, c)
		for _, q in kingSlime(g + V(0, 7, -10), 21, t + 0.6) do
			linger(q, 0.12, t, q.Size)
		end
	end,
	beat = function(p, g, f, i, c)
		for s = -1, 1, 2 do
			K.blob(g + V(s * (3 + i * 1.8), -1, -1.4), 4.5 + i * 0.4, V(s, 3.4 + i * 0.5, 0), 0.5)
		end
		K.splat(p, 6 + i, 6)
	end,
	sig = function(g, p, f, c)
		for _, q in kingSlime(g + V(0, 32, -1.5), 14, 1.1) do
			local to = q.CFrame - V(0, 26.5, 0)
			tw(q, 0.16, { CFrame = to }, ES.Quad, ED.In)
			task.delay(0.17, tw, q, 0.22, { Size = q.Size * V(1.5, 0.55, 1), CFrame = to - V(0, 2.4, 0) }, ES.Back)
			task.delay(0.45, fade, q, 0.45, { Size = q.Size * V(2, 0.1, 1), CFrame = to - V(0, 5, 0) })
		end
		task.delay(0.17, function()
			for k = 1, 8 do
				task.delay(k * 0.025, function()
					for s = -1, 1, 2 do
						K.blob(g + V(s * k * 2.4, -1, -1), 5, V(s * 1.2, 7.4 - k * 0.6, 0), 0.7)
					end
				end)
			end
			K.toss(p + V(0, 3, 0), 36, 1.3, c[1], MAT.Glass, 21, 12, 1.1, BALL)
			K.toss(p + V(0, 3, 0), 16, 0.8, c[2], MAT.Neon, 19, 13, 1, BALL)
		end)
	end,
}
-- 天まで とどく 竜巻
T.windUlt = {
	at = 0.2,
	emblem = function(p, g, f, t, c)
		-- 左右 こうごに（いちどに 出す 部品を おさえる）
		for k = 0, 3 do
			task.delay(k * t / 4, K.tornado, g + V((k % 2 == 0 and 1 or -1) * 14, 0, -8), 24, 2, 8, t / 4)
		end
	end,
	beat = function(p, g, f, i, c)
		K.airRings(p + V(0, 2, 0), i % 2 == 0 and 1 or -1, 4, 6, 3)
		K.gust(p + V(0, 3, -0.5), i % 2 == 0 and 1 or -1, 20, 7)
	end,
	sig = function(g, p, f, c)
		K.tornado(g + V(0, 0, -1), 32, 3, 13, 0.6)
		task.delay(0.27, K.tornado, g + V(8, 0, -2), 22, 1.5, 6, 0.27, 1.4)
		for s = -1, 1, 2 do
			K.arc(p + V(s * 2, 3, 0.8), 15, 12, s * 18, s > 0 and -70 or 250, s > 0 and 80 or 100, 2.6, s > 0 and WHITE or c[1], 0.08, 0.45, s)
		end
		K.toss(g, 14, 0.9, rgb(150, 140, 126), MAT.Slate, 15, 18, 1)
	end,
}
-- ブラックホールが すいこんで → 超新星
T.galaxyUlt = {
	at = 0.3,
	emblem = function(p, g, f, t, c)
		local o = p + V(0, 6, -9)
		for i = 0, 3 do
			task.delay(i * t / 4, K.oval, o, 15, 4.6, 19, 6, i % 2 == 0 and c[1] or c[2], t / 3, 0.5, 18)
		end
		for i, L in { { -15, 5, 5, rgb(255, 140, 170) }, { 14, 9, 7, rgb(110, 170, 255) }, { 10, -3, 3, rgb(255, 205, 110) } } do
			local d = L[3] :: number
			linger(part(V(1, 1, 1), CN(o + V(L[1] :: number, L[2] :: number, 0)), L[4] :: Color3, BALL, MAT.SmoothPlastic), 0, t, V(d, d, d))
		end
		K.starDust(o, 26, 22)
	end,
	beat = function(p, g, f, i, c)
		for s = -1, 1, 2 do
			local x = s * (4 + rnd() * 9)
			K.meteor(g + V(x - s * 8, 26, -2), g + V(x, 0.5, -1.5), 1.8, 0.2)
		end
	end,
	sig = function(g, p, f, c)
		local o = p + V(0, 4, -1)
		K.blackHole(o, 9, 0.26)
		task.delay(0.3, function()
			K.star(o + V(0, 0, 1), Theme.now() and 15 or 24, c[2], 0.6, 0.5)
			for i = 0, 2 do
				task.delay(i * 0.07, K.oval, o, 3, 1, 28 - i * 5, 7 - i, i == 1 and WHITE or c[i == 0 and 1 or 2], 0.65, 0.7, 16)
			end
			K.starDust(o, 40, 20)
			K.toss(o, 26, 0.9, c[2], MAT.Neon, 23, 13, 1)
		end)
	end,
}
-- 赤い 月と 巨大な 目 → 画面を きりさく
T.shadowUlt = {
	at = 0.3,
	emblem = function(p, g, f, t, c)
		if Theme.moon() then -- 満月は EvoFX が 出す
			return
		end
		moon(p + V(0, 6, -9), 19, rgb(214, 40, 110), t)
		linger(disc(p + V(5, 8.5, -8.6), 17, rgb(20, 4, 34), 0), 0, t, V(0.15, 17, 17)).Material = MAT.SmoothPlastic
		for k = 0, 2 do
			task.delay(0.2 + k * t / 3, K.eyes, p + V(-3, 6, -8), 7)
		end
	end,
	beat = function(p, g, f, i, c)
		bigCut(p + V(f * 2, 1, -0.8), 28, i * 32 + r1() * 8, 0.8, i % 2 == 0 and c[1] or c[2], 0.22)
		K.ink(g + V(r1() * 8, 1, -1), 6, 2.6, 3)
	end,
	sig = function(g, p, f, c)
		if Theme.moon() then -- すばやい 3すじ → しずかに なって 月が われる（EvoFX）
			for i = 0, 2 do
				task.delay(i * 0.05, bigCut, p + V(r1() * 2, 1 + r1(), 0.5), 44, i * 60 - 40, 0.7, c[1], 0.24)
			end
			return
		end
		for i = 0, 7 do
			task.delay(i * 0.03, bigCut, p + V(r1() * 4, 2 + r1() * 3, 0.5), 52, i * 23 + r1() * 6, 1.5, i % 2 == 0 and c[1] or c[2], 0.4)
		end
		task.delay(0.3, function()
			K.ink(p + V(0, 2, 0), 34, 7, 4)
			K.eyes(p + V(0, 10, 0), 9)
			for i = -5, 5 do
				K.spike(g + V(i * 3, -0.6, -1.4), 90 - i * 6, 14 - math.abs(i) * 1.5, 2.6, i % 2 == 0 and rgb(24, 6, 40) or rgb(96, 30, 160), MAT.SmoothPlastic, 0, 0.45, math.abs(i) * 0.02)
			end
		end)
	end,
}

-- 巨大な 時計が 止まる → 大きな 針が ひとまわり して 時が うごきだす
T.chronoUlt = {
	at = 0.32,
	emblem = function(p, g, f, t, c)
		local o = p + V(0, 6, -9)
		K.dial(o, 17, t + 0.3, { from = 0.6, turn = 1440, face = 0.7, alpha = 0 })
		for i, L in { { -19, -2, 6.5, 1 }, { 19, 1, 8, -1 }, { 13, 13, 4, 1 }, { -14, 13, 4.6, -1 } } do
			local q = K.clockPiece("Cog", L[3])
			if q then
				local s0 = q.Size
				K.clockAnim(t + 0.4, function(u)
					-- 針と いっしょに だんだん おそく なって 止まる
					local e = 1 - (1 - math.min(1, u * 1.4)) ^ 3
					q.Size = s0 * math.min(1, u * 6 + 0.1)
					q.CFrame = CN(o + V(L[1], L[2], -0.8)) * A(0, 0, L[4] * e * 7)
					q.Transparency = math.clamp((u - 0.8) / 0.2, 0, 1)
				end, function()
					q:Destroy()
				end)
			end
		end
	end,
	beat = function(p, g, f, i, c)
		K.dial(p + V(r1() * 11, 2 + rnd() * 8, -4), 2.4 + rnd() * 2, 0.5, { turn = 300, alpha = 0.2 })
		K.oval(p + V(f * 3, 1, -1), 4, 4, 15, 15, i % 2 == 0 and c[1] or WHITE, 0.3, 0.3)
	end,
	sig = function(g, p, f, c)
		local o = p + V(0, 3.4, -1.6)
		K.dial(o, 17, 1.05, { from = 0.5, turn = 360, face = 0.8 })
		local put, ps = K.clockBlade(17)
		K.clockAnim(0.3, function(u)
			put(K.clockAim(o + V(0, 0, 1), 90 - f * 360 * u * u))
		end, function()
			for _, q in ps do
				fade(q, 0.5, {})
			end
		end)
		task.delay(0.3, function()
			K.gears(o, 30, 2.4, 34, 30, 1.4)
			for i = 0, 2 do
				task.delay(i * 0.07, K.oval, o, 4, 4, 28 - i * 6, 28 - i * 6, i == 1 and WHITE or c[i == 0 and 1 or 2], 0.6, 0.6, 0)
			end
			K.toss(o, 20, 0.5, c[2], MAT.Neon, 22, 14, 1)
		end)
	end,
}

-- 太鼓に かこまれた 大きな 三つ巴 → 天から 鬼の 大うでが 金棒を たたきつける
T.oniUlt = {
	at = 0.24,
	emblem = function(p, g, f, t, c)
		local o = p + V(0, 6, -9)
		K.oniTomoe(o, 13, t + 0.3, { from = 0.5, turn = -260, alpha = 0.3 })
		for i = 0, 6 do
			local a = math.rad(-30 + i * 40)
			task.delay(i * 0.05, K.oniDrum, o + V(math.cos(a) * 19, math.sin(a) * 15, 0.6), 3, t + 0.2 - i * 0.04)
		end
	end,
	beat = function(p, g, f, i, c)
		K.oniBeat(p + V(0, 5, -4), 13 + i)
		for s = -1, 1, 2 do
			K.oniFlames(g + V(s * (5 + i * 1.9), 0, -1), 5, 1.2, 4.6, 2.2)
		end
	end,
	sig = function(g, p, f, c)
		local put, ps = K.oniArm(9)
		-- こぶしを 高く 上げて → 地面へ まっすぐ
		K.clockAnim(0.24, function(u)
			local e = u * u
			local o = g + V(-f * (9 - 6 * e), 27 - 22.4 * e, -2)
			put(CN(o) * A(0, f > 0 and 0 or math.pi, 0) * A(0, 0, math.rad(30 - 122 * e)))
		end, function()
			task.delay(0.42, function()
				for _, q in ps do
					fade(q, 0.4, {})
				end
			end)
		end)
		task.delay(0.24, function()
			K.oniSmash(g + V(f * 6, 0, 0), 12, f)
			K.oniSplit(g + V(f * 2, 0, 0), f, 24, 12, 8, 0.6)
			K.oniSplit(g - V(f * 2, 0, 0), -f, 18, 9, 7, 0.6)
			K.oniRocks(g + V(f * 6, 2, 0.4), 22, 2.2, 26, 32, 1.3)
			for i = 0, 2 do
				task.delay(i * 0.07, K.oval, g + V(f * 6, 1, 0), 4, 1, 30 - i * 6, 5 - i, c[i % 2 + 1], 0.55, 0.7, 0)
			end
		end)
	end,
}

------------------------------------------------------------ 入口（FXController から）
-- スキンに せんようの 奥義が あれば そちら（黄金の女王蜂 など）
local function own(fx: string): string
	local k = (Theme.now() or "") .. "Ult"
	return Heroine.SHOW[k] and k or fx
end
function Show.pre(fx: string, m: Model?, b: Vector3, f: number, t: number)
	fx = own(fx)
	local s, c = T[fx], C[fx]
	if not s then
		return
	end
	local g = K.ground(m, b)
	backdrop(b, c, t + BACK - 0.4, s.light)
	s.emblem(b, g, f, t + BACK - 0.5, c)
	if s.light then
		return
	end
	crown(b, 12, 10, 1.1, c[1], c[2], 0.35, -0.8)
	task.delay(t * 0.8, function()
		halo(b, 3, 30, c[1], 0.45)
		K.oval(g + V(0, 0.2, 0.8), 1, 0.2, 13, 0.8, c[2], 0.4, 0.4)
	end)
end
function Show.wave(fx: string, m: Model?, b: Vector3, f: number, i: number)
	fx = own(fx)
	local s, c = T[fx], C[fx]
	if not s then
		return
	end
	s.beat(b, K.ground(m, b), f, i, c)
	if s.light then
		return
	end
	halo(b + V(f * 2, 0, -1), 5, 20 + i * 3, i % 2 == 0 and c[1] or c[2], 0.3)
	crown(b + V(f * 2, 0, 0), 7, 8 + i, 0.9, c[1], c[2], 0.22, -1)
end
-- とどめ：大わざ → すこし おくれて 光の 柱と しょうげきは
function Show.fin(fx: string, m: Model?, b: Vector3, f: number, onBlast: (() -> ())?)
	fx = own(fx)
	local s, c = T[fx], C[fx]
	if not s then
		return
	end
	local g = K.ground(m, b) + V(f * 1.5, 0, 0)
	local p = V(g.X, math.max(b.Y, g.Y + 2.5), b.Z)
	s.sig(g, p, f, c)
	task.delay(s.at or 0.15, function()
		if s.light then
			halo(p + V(0, 0, -1.5), 4, 30, WHITE, 0.5)
			dust(g, 1, 5, 1.4)
			dust(g, -1, 5, 1.4)
		else
			finale(g, p, f, c)
		end
		if onBlast then
			onBlast()
		end
	end)
end
for fx, s in Heroine.SHOW do
	T[fx], C[fx] = s, Heroine.COLORS[fx]
end
Show.TYPES = T
Show.COLORS = C
MoveFX.SHOW = Show
return Show
