--!strict
-- 奥義の見せ場：色が抜ける → 斬り跡が宙に残る → 静寂 → 妖怪が巨きな姿で止めを刺す → 斬り跡が一斉に爆ぜる
-- 自分の奥義と試し斬りだけで使う。傷と時刻には触らない
local RS, Tween, Lighting = game:GetService("ReplicatedStorage"), game:GetService("TweenService"), game:GetService("Lighting")
local Shared = RS:WaitForChild("Shared")
local M = require(Shared.Config).M
local function part(n: string): any return require(script.Parent:WaitForChild(n)) end
local Stage = require(RS:WaitForChild("Shared"):WaitForChild("Stage")) :: any
local Fx, Cut, Spirit, Hinode = part("Fx"), part("Cut"), part("Spirit"), part("Hinode")
local Glitch, Toro = part("Glitch"), part("Toro")
local Waza = require(script.Parent:WaitForChild("Waza")) :: any
local Ude = require(script.Parent:WaitForChild("Ude")) :: any
local Kaeri = require(script.Parent:WaitForChild("Kaeri")) :: any
local Sanju = require(script.Parent:WaitForChild("Sanju")) :: any
local Mukaebi, Yugane, Jusanya = require(script.Parent:WaitForChild("Mukaebi")) :: any, require(script.Parent:WaitForChild("Yugane")) :: any, require(script.Parent:WaitForChild("Jusanya")) :: any
local Meigen = require(script.Parent:WaitForChild("Meigen")) :: any
local Abara, Shoji = require(script.Parent:WaitForChild("Abara")) :: any, require(script.Parent:WaitForChild("Shoji")) :: any
local Shinken = require(script.Parent:WaitForChild("Shinken")) :: any
local Grand = {}
local HUSH = 0.36 -- 止めの前の、静けさの長さ
local tone, bloom
do
	tone = Instance.new("ColorCorrectionEffect")
	tone.Name, tone.Enabled, tone.Parent = "OugiTone", false, Lighting
	bloom = Instance.new("BloomEffect")
	bloom.Name, bloom.Enabled, bloom.Intensity, bloom.Size, bloom.Threshold, bloom.Parent = "OugiBloom", false, 0, 34, 1.1, Lighting
end
local turn = 0
local function to(sec: number, sat: number, con: number, bri: number, tint: Color3, glow: number)
	turn += 1
	tone.Enabled, bloom.Enabled = true, true
	if sec <= 0 then tone.Saturation, tone.Contrast, tone.Brightness, tone.TintColor, bloom.Intensity = sat, con, bri, tint, glow return end
	Tween:Create(tone, TweenInfo.new(sec, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Saturation = sat, Contrast = con, Brightness = bri, TintColor = tint }):Play()
	Tween:Create(bloom, TweenInfo.new(sec), { Intensity = glow }):Play()
end
local WHITE, GOLD = Color3.new(1, 1, 1), Color3.fromRGB(255, 206, 116)
function Grand.clear(q: any?)
	to(0, 0, 0, 0, WHITE, 0)
	tone.Enabled, bloom.Enabled = false, false
	if q then
		if q.snow then q.snow:Destroy(); q.snow = nil end
		for _, h in q.hana or {} do h.stop() end
		q.hana = nil
		for _, h in q.ware or {} do h.stop() end
		q.ware = nil
		if q.big then q.big.stop(); q.big = nil end
		if q.scars then for _, s in q.scars do s.host:Destroy() end; q.scars = {} end
	end
end
-- 場の色：彩り, 締まり, 明るさ, 色, 滲み
local SHIN = { kaminari = { -0.35, 0.26, -0.20, Color3.fromRGB(190, 184, 240), 0.35 }, naraku = { -0.40, 0.28, -0.20, Color3.fromRGB(164, 196, 236), 0.35 }, namidaame = { -0.72, 0.22, -0.10, Color3.fromRGB(226, 226, 236), 0.2 }, ieji = { -0.20, 0.24, -0.20, Color3.fromRGB(255, 212, 168), 0.35 } }
function Grand.start(q: any)
	local y = q.y
	q.scars = {}
	to(0.18, -0.6, 0.22, -0.05, WHITE:Lerp(y.hot, 0.10), 0.15)
	Cut.play("奥義", q.w.name, y.hot, 0.5, y.brush)
	Fx.sound("musou", nil, 0.9, 1.12)
	if q.blade == "hatsuhi" then to(0.3, -0.45, 0.24, -0.20, Color3.fromRGB(176, 190, 232), 0.1); q.big = Hinode.new() return end -- 夜明け前の闇。そこへ陽が昇る
	if q.blade == "yuibi" then to(0.3, -0.15, 0.26, -0.16, Color3.fromRGB(168, 184, 232), 0.3); q.big = Toro.new(q.mid) return end -- 夜が深くなり、灯籠が昇りはじめる
	if q.blade == "wadachi" and q.mid then -- 霞んだ夜に朧月が昇り、二つの火の車輪が巡って、輪の轍を焼き付ける
		to(0.3, -0.25, 0.20, -0.12, Color3.fromRGB(204, 188, 226), 0.35)
		local w, g = Waza.orbit(q.mid), Spirit.giant(q.blade, y)
		q.big = { stop = function() w.stop(); if g then g.stop() end end, rise = function(low: Vector3, yaw: number, left: number) w.shut(left); if g then g.rise(low, yaw, left) end end }
		return
	end
	if q.blade == "shirasawari" and q.mid then to(0.3, -0.30, 0.24, -0.20, Color3.fromRGB(236, 206, 172), 0.3); q.big = Shoji.room(q.mid); Shoji.hide(q.key, q.w.at[#q.w.at] + 1.2) return end -- 四方の障子が閉まり、手の影が増えていく
	if q.blade == "guren" then to(0.3, -0.35, 0.28, -0.18, Color3.fromRGB(255, 196, 168), 0.35); q.big = Ude.new(q.mid) return end -- 火の色だけが残り、足元が割れていく
	if q.blade == "mukaebi" and q.mid then to(0.3, -0.25, 0.26, -0.20, Color3.fromRGB(255, 190, 172), 0.35); local w, g = Mukaebi.new(q.mid), Spirit.giant(q.blade, y)
		q.big = { stop = function() w.stop(); if g then g.stop() end end, hand = w.hand, boom = w.boom, rise = function(low: Vector3, yaw: number, left: number) w.rise(low, yaw, left); if g then g.rise(low, yaw, left, w.open) end end }
		return
	end -- 狐火が輪に灯り、夜の奥に、大きな狐の面が浮かぶ
	if y.shin and q.mid then -- 伝説の四振り：雷雲 / 地の底 / 止まった雨 / 百の灯
		local T = (SHIN :: any)[q.blade]
		to(0.3, T[1], T[2], T[3], T[4], T[5]); q.big = Shinken.sen(q.blade, q.mid, q.c - Vector3.new(0, 2.6, 0))
		return
	end
	if q.blade == "meigen" and q.mid then to(0.3, -0.35, 0.24, -0.20, Color3.fromRGB(184, 212, 244), 0.35); local w, g = Meigen.sen(q.mid), Spirit.giant(q.blade, y)
		q.big = { stop = function() w.stop(); if g then g.stop() end end, hand = w.hand, boom = w.boom, rise = function(low: Vector3, yaw: number, left: number) w.rise(low, yaw, left); if g then g.rise(low, yaw, left) end end }
		return
	end -- 五本の光の線が、相手のまわりを巡る
	if q.blade == "jusanya" and q.mid then to(0.3, -0.35, 0.24, -0.20, Color3.fromRGB(196, 204, 244), 0.35); local w, g = Jusanya.dan(q.mid), Spirit.giant(q.blade, y)
		q.big = { stop = function() w.stop(); if g then g.stop() end end, hand = w.hand, boom = w.boom, rise = function(low: Vector3, yaw: number, left: number) w.rise(low, yaw, left); if g then g.rise(low, yaw, left) end end }
		return
	end -- 月の夜に、十三の段が浮かぶ
	if q.blade == "yugane" then to(0.3, -0.25, 0.24, -0.16, Color3.fromRGB(255, 200, 158), 0.35); q.big = Yugane.school(q.mid) return end -- 夕焼けの校舎の影が、地から立ち上がる
	if q.blade == "muen" then q.ware = {}; to(0.3, -0.40, 0.26, -0.16, Color3.fromRGB(176, 224, 218), 0.3) end -- 青ざめた夜に、肋骨が一組ずつ立つ
	if q.blade == "kaeribi" and q.mid then -- 夜の海。灯台の光が巡り、沖から海坊主が近づく
		to(0.3, -0.45, 0.26, -0.22, Color3.fromRGB(150, 184, 214), 0.35)
		local w, g = Kaeri.tower(q.mid), Spirit.giant(q.blade, y)
		q.big = { stop = function() w.stop(); if g then g.stop() end end, rise = function(low: Vector3, yaw: number, left: number) if g then g.rise(low, yaw, left) end end }
		return
	end
	if q.blade == "kumoi" and q.mid then -- 頭の上に黒雲が渦を巻き、稲光の中に、鵺の影が立つ
		to(0.3, -0.45, 0.30, -0.24, Color3.fromRGB(164, 186, 224), 0.35)
		local w, g = Sanju.sky(q.mid), Spirit.giant(q.blade, y)
		q.big = { stop = function() w.stop(); if g then g.stop() end end, rise = function(low: Vector3, yaw: number, left: number) if g then g.rise(low, yaw, left) end end, hand = function(n: number) if n % 2 == 0 then Sanju.bolt(q.mid + Vector3.new(math.cos(n * 2.1), 0, math.sin(n * 2.1)) * 8 - Vector3.new(0, 2.8, 0), 0.7) end end }
		return
	end
	if q.blade == "yatsuka" then q.ware = {}; to(0.3, -0.35, 0.26, -0.14, Color3.fromRGB(228, 200, 158), 0.25) end -- 土けむりの中で、足元が割れていく
	if q.blade == "hyoka" then -- 音の無い雪が降り、斬るたびに椿が咲いていく
		q.hana = {}
		to(0.3, -0.35, 0.22, -0.10, Color3.fromRGB(196, 214, 246), 0.2)
		if q.mid then q.snow = Fx.spot(q.mid + Vector3.new(0, 13, 0), 6); q.snow.Size = Vector3.new(44, 1, 44); Fx.snow(q.snow, q.snow.Size, 90) end
	end
	q.big = Spirit.giant(q.blade, y) -- 出番までは見えない
end
-- 斬った跡が、細い光になって宙に残る
function Grand.scar(q: any, n: number)
	local a = math.rad(n * 67 % 180 - 90 + math.random(-9, 9))
	local cam = workspace.CurrentCamera.CFrame
	if q.hana then -- 傷の所に、氷の椿。止めまで散らない
		local b = n * 2.4
		table.insert(q.hana, Fx.hana(q.mid + cam.RightVector * math.cos(b) * (1.6 + n * 0.28) + cam.UpVector * (math.sin(b) * (1.2 + n * 0.16) + 0.6) - cam.LookVector * 1.2, 2.9 + n % 3 * 0.7, n * 47, 5))
		Fx.sound("hana_saku", q.mid, 0.9, 0.85 + n * 0.05)
	end
	if q.ware then table.insert(q.ware, (q.blade == "muen" and Abara.pair or Waza.split)(q.mid, n)) end
	if q.big and q.big.hand then q.big.hand(n) end
	local dir = cam.RightVector * math.cos(a) + cam.UpVector * math.sin(a)
	local mid = q.mid + cam.UpVector * math.random(-10, 10) / 10 + cam.RightVector * math.random(-10, 10) / 10
	local h = Fx.spot(Vector3.zero, 6)
	h.CFrame = CFrame.identity
	local s: any = { host = h, mid = mid, dir = dir, beams = {} }
	local p: { Attachment } = {}
	for i = -1, 1 do local o = Instance.new("Attachment"); o.Position = mid + dir * i * (n % 3 + 8.5); o.Parent = h; p[i + 2] = o end
	for i = 1, 2 do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments = p[i], p[i + 1], true, 1
		b.Width0, b.Width1 = i == 1 and 0 or 0.2, i == 1 and 0.2 or 0 -- 両端は細く消える
		b.LightEmission, b.LightInfluence, b.Color, b.Transparency, b.Parent = 1, 0, ColorSequence.new(n % 2 == 0 and q.y.hot or q.y.core), NumberSequence.new(0.2), h
		s.beams[i] = b
	end
	table.insert(q.scars, s)
end
-- 止めの直前：音と色が消え、画面がゆっくり寄る。毎コマ
function Grand.hush(q: any, left: number, tip: Vector3)
	if not q.hush and left < HUSH then
		q.hush = true
		if q.blade == "yuibi" then to(0.16, -0.05, 0.30, -0.14, WHITE:Lerp(q.y.hot, 0.14), 0.6) elseif q.blade == "guren" or q.blade == "mukaebi" or q.blade == "yugane" or q.blade == "jusanya" or q.blade == "meigen" or q.y.shin then to(0.16, -0.20, 0.36, -0.16, WHITE:Lerp(q.y.hot, 0.20), 0.5) elseif q.blade == "shirasawari" then to(0.16, -0.75, 0.42, -0.30, WHITE:Lerp(q.y.hot, 0.10), 0.1) elseif q.blade == "hatsuhi" then to(0.16, -0.10, 0.34, -0.06, WHITE:Lerp(q.y.hot, 0.18), 0.5) else to(0.1, -1, 0.5, -0.12, WHITE, 0) end -- 初日は、陽の色だけを残す
		Fx.sound("kin", nil, 0.8, 0.62)
		Fx.card(tip, "glint", 15, -18, q.y.core, 0.34, 1.4, 3, true)
	end
	if q.hush then Fx.zoom = 15 * (1 - math.max(0, left) / HUSH) end
end
local function around(n: number, r: number, fn: (Vector3, number) -> ()) for i = 1, n do local a = i / n * math.pi * 2; fn(Vector3.new(math.cos(a), 0, math.sin(a)) * r, i) end end
-- 刀ごとの、爆ぜ方。low: 相手の足元, f: 前
local BOOM: { [string]: (any, Vector3, Vector3) -> () } = {
	mumei = function(q, low, _) -- 百の夜が、扇に裂ける
		for i = 0, 7 do task.delay(i * 0.022, function() if q.off then return end; local a = i / 8 * math.pi; local c = workspace.CurrentCamera.CFrame; local d = (c.RightVector * math.cos(a) + c.UpVector * math.sin(a)) * 40; Fx.streak(q.mid - d, q.mid + d, i % 2 == 0 and 1.1 or 0.6, i % 2 == 0 and q.y.core or q.y.hot, 0.32) end) end
		around(6, 7, function(d) Fx.geyser(low + d, 0.7, q.y.hot, q.y.deep) end)
		Fx.papers(low, 34)
	end,
	shiranagashi = function(q, low, _) -- 千の紙が、柱になって昇る
		for i = 0, 5 do task.delay(i * 0.09, function() if not q.off then Fx.papers(low + Vector3.new(0, i * 2.2, 0), 30); Fx.motes("paper", low + Vector3.new(0, 2 + i * 3, 0), Vector3.yAxis, 3) end end) end
		around(5, 5, function(d, i) task.delay(i * 0.03, function() Fx.streak(low + d - Vector3.new(0, 2, 0), low + d + Vector3.new(0, 34, 0), 0.9, i % 2 == 0 and q.y.hot or q.y.core, 0.5) end) end)
	end,
	uemura = function(q, low, f) -- 上と下から、顎が閉じる
		local cf = CFrame.lookAt(q.mid, q.mid + f)
		Fx.slash(cf + Vector3.new(0, 3.4, 0), 4, 17, 6, q.y.hot, 0.55, false, q.y.ink, q.y.core, q.y.tex); Fx.slash(cf - Vector3.new(0, 2.2, 0), 184, 17, 6, q.y.hot, 0.55, false, q.y.ink, q.y.core, q.y.tex)
		around(9, 6.5, function(d, i) task.delay(0.02 * i, function() Fx.motes("soot", low + d, Vector3.yAxis, 2.2); Fx.geyser(low + d, 0.6, q.y.hot, q.y.ink) end) end)
	end,
	honeshigure = function(q, low, _) -- 骨の柱と、土砂降り
		Fx.streak(q.mid + Vector3.new(0, 60, 0), low, 5, q.y.core, 0.42); Fx.streak(q.mid + Vector3.new(0, 60, 0), low, 9, q.y.hot, 0.26)
		for i = 1, 26 do task.delay(0.05 + i * 0.028, function()
			if q.off then return end
			local d = Vector3.new(math.random(-15, 15), 0, math.random(-15, 15))
			Fx.streak(low + d + Vector3.new(math.random(-3, 3), 34, 0), low + d, 0.8, i % 3 == 0 and q.y.core or q.y.hot, 0.24)
			if i % 3 == 0 then Fx.dust(low + d, 0.6); Fx.sound("cut", low + d, 0.4, 0.8 + i * 0.01) end
		end) end
		Fx.motes("rain", q.mid, Vector3.yAxis, 5)
	end,
	tsujikaze = function(q, low, _) -- 竜巻。風の輪が、下から上へ
		for i = 0, 6 do task.delay(i * 0.05, function()
			if q.off then return end
			local p = low + Vector3.new(0, 0.8 + i * 1.9, 0)
			Fx.slash(CFrame.lookAt(p, p + workspace.CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)), i % 2 == 0 and 9 or -9, 8 + i * 1.5, 2.2, i % 2 == 0 and q.y.hot or q.y.color, 0.42, i % 2 == 0, q.y.ink, q.y.core, q.y.tex)
			Fx.leaves(p, Vector3.yAxis * 2, 22); Fx.motes("wind", p, Vector3.yAxis, 2)
		end) end
	end,
	yakusoku = function(q, low, f) -- 地が割れ、火の柱が走る
		for k = -1, 1 do
			local d = CFrame.Angles(0, k * 0.62, 0):VectorToWorldSpace(f)
			for i = 1, 5 do task.delay(i * 0.055 + math.abs(k) * 0.04, function() if not q.off then Fx.geyser(low + d * i * 4.2, (k == 0 and 1.7 or 1.25) - i * 0.12, q.y.hot, q.y.deep) end end) end
		end
		around(8, 6, function(d, i) task.delay(0.24 + i * 0.02, function() if not q.off then Fx.geyser(low + d, 1, q.y.hot, q.y.deep) end end) end)
		Fx.rocks(low, 12, 1.3)
	end,
	nureba = function(q, low, _) -- 百羽の鴉が、天へ噴き上がる
		for i = 0, 5 do task.delay(i * 0.05, function()
			if q.off then return end
			local p = low + Vector3.new(0, 1.5 + i * 2.0, 0)
			Fx.crows(p, 7, Vector3.yAxis, 1.1); Fx.motes("feather", p, Vector3.yAxis, 4)
			Fx.slash(CFrame.new(p), i * 33 - 80, 13 - i, 3.4, i % 2 == 0 and q.y.hot or q.y.color, 0.42, i % 2 == 0, q.y.ink, q.y.core, q.y.tex)
		end) end
		around(10, 5, function(d, i) task.delay(i * 0.02, function() if not q.off then Fx.streak(low + d, low + d * 2.6 + Vector3.new(0, 26, 0), 0.8, i % 2 == 0 and q.y.hot or q.y.core, 0.4) end end) end)
	end,
	yamaoroshi = function(q, low, f) -- 山が崩れ、土石と風が押し寄せる
		Fx.twister(low, 3.4 * M, 7 * M, q.y.color, 0.7); Fx.rocks(low, 18, 1.5)
		for i = 0, 3 do task.delay(i * 0.08, function() if not q.off then Fx.hoop(low + Vector3.new(0, 0.5 + i, 0), 2, 30 - i * 4, 0.7, 1.6 - i * 0.3, i % 2 == 0 and q.y.color or q.y.hot); Fx.dust(low, 3) end end) end
		for i = -3, 3 do local d = CFrame.Angles(0, i * 0.42, 0):VectorToWorldSpace(f); Fx.gust(low + Vector3.new(0, 3, 0), d, 11 * M, 84); if i % 2 == 0 then Fx.fissure(low, d, 9 * M, 46 * M) end end
		for i = 1, 16 do task.delay(0.10 + i * 0.03, function() -- 空から降る岩
			if q.off then return end
			local d = Vector3.new(math.random(-16, 16), 0, math.random(-16, 16))
			Fx.streak(low + d + Vector3.new(math.random(-6, 6), 30, 0), low + d, 1.1, q.y.ink, 0.22, true); Fx.dust(low + d, 1); Fx.rocks(low + d, 1, 1.1)
			if i % 4 == 0 then Fx.sound("slam", low + d, 0.5, 0.9 + i * 0.01) end
		end) end
	end,
	mizukagami = function(q, low, _) -- 水柱が立ち、鏡になった水面が割れて、雨になる
		for i = 0, 3 do Fx.hoop(low + Vector3.new(0, 0.3, 0), 1 + i, 32 - i * 6, 0.9 - i * 0.1, 0.9 - i * 0.18, i % 2 == 0 and q.y.hot or q.y.core) end
		Fx.streak(low, low + Vector3.new(0, 46, 0), 8, q.y.hot, 0.5); Fx.streak(low, low + Vector3.new(0, 46, 0), 3.4, q.y.core, 0.42)
		Fx.splash(low, 3); Fx.sound("splash", low, 1, 0.6)
		around(12, 8, function(d, i) task.delay(i * 0.018, function() if not q.off then Fx.splash(low + d, 1.5); Fx.streak(low + d * 0.3 + Vector3.new(0, 0.3, 0), low + d * 3 + Vector3.new(0, 0.3, 0), 0.5, q.y.core, 0.34) end end) end)
		for i = 1, 30 do task.delay(0.35 + i * 0.03, function() if not q.off then local d = Vector3.new(math.random(-18, 18), 0, math.random(-18, 18)); Fx.streak(low + d + Vector3.new(0, 22, 0), low + d, 0.22, q.y.color, 0.2); if i % 3 == 0 then Fx.hoop(low + d + Vector3.new(0, 0.2, 0), 0.2, 2.4, 0.5, 0.14, q.y.core) end end end) end
	end,
	yonaki = function(q, low, _) -- 巣が張り、八つの脚が一度に閉じる
		Fx.web(low, 26, q.y.hot, 0.9); Fx.sound("suzu", nil, 0.9, 0.5)
		around(8, 17, function(d, i) task.delay(i * 0.012, function() if not q.off then Fx.leg(q.mid + Vector3.new(0, 17, 0), low + d, 2.2, q.y.hot, q.y.ink, 0.62) end end) end)
		task.delay(0.2, function() if q.off then return end; around(8, 7, function(d) Fx.geyser(low + d, 0.9, q.y.hot, q.y.deep) end); Fx.motes("venom", q.mid, Vector3.yAxis, 6); Fx.venom(low, 10, 1.2) end)
	end,
	hataori = function(q, low, f) -- 張りめぐらせた糸が、一度に締まり、空に巨きな巣が灯る
		local side = f:Cross(Vector3.yAxis)
		Fx.web(low, 30, q.y.hot, 1.0); Fx.sound("ito", nil, 1, 0.55); Fx.sound("ito", nil, 0.8, 1.2)
		local hub = q.mid + Vector3.new(0, 7, 0) + f * 6
		local function at(i: number, d: number): Vector3 local a = i / 10 * 6.283 + 0.16; return hub + (side * math.cos(a) + Vector3.yAxis * math.sin(a)) * d end
		for i = 1, 10 do Fx.string(hub, at(i, 27), 0.30, q.y.core, 1.05) end
		for k = 1, 5 do task.delay(k * 0.045, function() if q.off then return end; for i = 1, 10 do local d = 5 * k; local a, b = at(i, d), at(i + 1, d); local m = (a + b) / 2 + (hub - (a + b) / 2) * 0.12; Fx.streak(a, m, 0.26, k % 2 == 0 and q.y.core or q.y.hot, 0.95); Fx.streak(m, b, 0.26, k % 2 == 0 and q.y.core or q.y.hot, 0.95) end end) end
		around(10, 16, function(d, i) task.delay(i * 0.012, function() if not q.off then Fx.string(low + d + Vector3.new(0, 14 + i % 3 * 5, 0), q.mid, 0.24, i % 2 == 0 and q.y.hot or q.y.core, 0.42) end end) end)
		task.delay(0.24, function() if q.off then return end; around(6, 8, function(d) Fx.geyser(low + d, 0.8, q.y.hot, q.y.deep) end); Fx.motes("silk", q.mid, Vector3.yAxis, 7); Fx.hoop(low + Vector3.new(0, 0.4, 0), 2, 28, 0.8, 1.1, q.y.core) end)
	end,
	hyoka = function(q, low, f) -- 咲いた椿が一度に落ち、地に巨きな氷の花が開いて、花びらが降る
		local side = f:Cross(Vector3.yAxis)
		for i, h in q.hana or {} do task.delay(i * 0.018, function() h.stop(true) end) end
		q.hana = nil
		local big = Fx.hana(q.mid + f * 5 + Vector3.new(0, 7, 0), 25, 18, 1.5)
		task.delay(0.55, function() big.stop(not q.off) end)
		for i = -2, 2 do Fx.frost(low, CFrame.Angles(0, i * 0.5, 0):VectorToWorldSpace(f), 26 - math.abs(i) * 3, 90, 1.15) end
		around(7, 6, function(d, i) task.delay(i * 0.014, function() if not q.off then Fx.bloom(low + d, 1.7, 0.8) end end) end)
		around(9, 14, function(d, i) task.delay(0.10 + i * 0.014, function() if not q.off then Fx.bloom(low + d, 1.25, 0.7) end end) end)
		for i = 0, 2 do Fx.hoop(low + Vector3.new(0, 0.4 + i * 0.7, 0), 2, 30 - i * 6, 0.8, 1.2 - i * 0.3, i == 1 and q.y.hot or q.y.core) end
		for i = 1, 12 do task.delay(0.15 + i * 0.05, function() if not q.off then Fx.motes("hana", low + side * math.random(-14, 14) + f * math.random(-4, 14) + Vector3.new(0, 11, 0), -Vector3.yAxis * 0.4, 0.8) end end) end
		Fx.chill(q.mid, 5); Fx.sound("hana_chiru", nil, 1, 0.6); Fx.sound("kin", nil, 0.7, 0.8); Fx.sound("v_shamisen", nil, 0.9, 0.7)
	end,
	pc = function(q, low, f) -- 一刀の跡から世界の絵が裂け、色のずれた柱が立って、欠けになって降る
		local side = f:Cross(Vector3.yAxis)
		local top = low + Vector3.new(0, 44, 0) - f * 8
		for i, c in { Glitch.vivid[1], Color3.new(1, 1, 1), Glitch.vivid[2] } do Fx.streak(top + side * (i - 2) * 1.8, low + f * 16 + side * (i - 2) * 1.8, i == 2 and 5 or 3.4, c, 0.6) end -- 縦に割る光
		for k = 0, 4 do task.delay(k * 0.07, function() if not q.off then Glitch.bars(q.mid + Vector3.new(0, 4 - k, 0), 46 - k * 5, 24, 12, 0.26); Glitch.bits(q.mid + side * math.random(-9, 9) + Vector3.new(0, k * 2, 0), 3) end end) end
		around(10, 12, function(d, i) task.delay(0.06 + i * 0.02, function() if not q.off then local c = Glitch.vivid[i % #Glitch.vivid + 1]; Fx.streak(low + d, low + d + Vector3.new(0, 15 + i % 3 * 6, 0), 1.6, c, 0.4); Glitch.bits(low + d + Vector3.new(0, 4, 0), 1, Vector3.yAxis) end end) end)
		for i = 0, 2 do Fx.hoop(low + Vector3.new(0, 0.4 + i * 0.6, 0), 2, 32 - i * 6, 0.7, 1.1 - i * 0.2, Glitch.vivid[i + 1]) end
		for i = 1, 6 do task.delay(i * 0.05, function() if not q.off then Glitch.word(q.mid + side * math.random(-12, 12) + Vector3.new(0, math.random(-2, 10), 0), 2.6, 0.8) end end) end
		Glitch.grid(low, 22, 0.8); Fx.sound("glitch", nil, 1, 0.5); Fx.sound("glitch", nil, 0.7, 0.9)
	end,
	wadachi = function(q, low, f) -- 轢いた跡が十字に燃え、八つの車輪が、火を引いて駆け去る
		local side = f:Cross(Vector3.yAxis)
		for i, d in { f, side, (f + side).Unit, (f - side).Unit } do task.delay((i - 1) * 0.03, function() if not q.off then for k = -3, 3 do if k ~= 0 then Fx.geyser(low + d * k * 3.4, 1.15 - math.abs(k) * 0.16, i % 2 == 0 and q.y.hot or q.y.core, q.y.deep) end end end end) end
		for i = 0, 2 do Fx.hoop(low + Vector3.new(0, 0.4 + i * 0.7, 0), 2, 32 - i * 7, 0.8, 1.2 - i * 0.25, i == 1 and q.y.core or q.y.hot) end
		Fx.geyser(low, 1.8, q.y.core, q.y.hot); Fx.motes("ember", q.mid, Vector3.yAxis, 6); Fx.rocks(low, 10, 1.1)
		Fx.sound("wa_ataru", nil, 1, 0.7); Fx.sound("wa_hashiru", nil, 0.9, 0.8)
		Waza.boomRut(low, function() return q.off == true end)
	end,
	yatsuka = function(q, low, f) -- 八つの岩の脚が、まわりから立って閉じる
		for i = 0, 1 do Fx.hoop(low + Vector3.new(0, 0.4 + i * 0.8, 0), 2, 32 - i * 9, 0.8, 1.3 - i * 0.3, i == 1 and q.y.core or q.y.hot) end
		Fx.geyser(low, 1.7, q.y.hot, q.y.deep); Fx.rocks(low, 18, 1.4); Fx.motes("soot", low, Vector3.yAxis, 4)
		around(8, 11, function(d, i) task.delay(0.06 + i * 0.02, function() if not q.off then Fx.dust(low + d, 2); Fx.geyser(low + d, 0.7, q.y.hot, q.y.deep) end end) end)
		Fx.sound("ji_wareru", nil, 1, 0.65); Fx.sound("ji_naru", nil, 0.9, 0.6)
		Waza.boomWare(low, function() return q.off == true end)
	end,
	kaeribi = function(q, low, f) -- 大波が砕けて輪に広がり、灯台の光がひと巡りして、灯りが柱になって帰っていく
		local side = f:Cross(Vector3.yAxis)
		local sea, deep = Color3.fromRGB(150, 206, 222), Color3.fromRGB(16, 52, 78)
		Fx.geyser(low, 1.9, sea, deep)
		for i = 0, 2 do Fx.hoop(low + Vector3.new(0, 0.4 + i * 0.7, 0), 2, 34 - i * 8, 0.9, 1.4 - i * 0.3, i == 1 and q.y.hot or sea) end
		around(8, 6.5, function(d, i) task.delay(0.03 * i, function() if not q.off then Fx.geyser(low + d, 1.1, sea, deep); Fx.dust(low + d, 0.8) end end) end)
		around(10, 13, function(d, i) task.delay(0.20 + 0.03 * i, function() if not q.off then Fx.geyser(low + d, 0.7, q.y.hot, q.y.deep); Fx.motes("ember", low + d, Vector3.yAxis, 1.2) end end) end)
		for i = -2, 2 do Fx.slash(CFrame.lookAt(q.mid + side * i * 1.6, q.mid + side * i * 1.6 + f), 80 + i * 9, 14 - math.abs(i) * 2, 5, i % 2 == 0 and q.y.color or q.y.hot, 0.55, i % 2 == 0, q.y.ink, q.y.core, q.y.tex) end
		Kaeri.meguri(low + Vector3.new(0, 3.4, 0), f, 8, false)
		Fx.sound("splash", nil, 1, 0.55); Fx.sound("slam", nil, 0.9, 0.7); Fx.sound("bell", nil, 0.6, 0.7)
	end,
	kumoi = function(q, low, f) -- 猿・虎・蛇が三方から噛み合い、雷が輪になって落ちる
		local side = f:Cross(Vector3.yAxis)
		Fx.geyser(low, 1.9, q.y.core, q.y.hot)
		for i = 0, 2 do Fx.hoop(low + Vector3.new(0, 0.4 + i * 0.8, 0), 2, 34 - i * 8, 0.85, 1.4 - i * 0.3, i == 1 and q.y.core or q.y.hot) end
		for i = -1, 1 do Fx.slash(CFrame.lookAt(q.mid + side * i * 1.8, q.mid + side * i * 1.8 + f), 62 + i * 34, 15, 5, i == 0 and Color3.fromRGB(255, 140, 46) or q.y.hot, 0.55, i == 1, q.y.ink, q.y.core, q.y.tex) end
		around(8, 9, function(d, i) task.delay(0.05 + 0.03 * i, function() if not q.off then Fx.motes("soot", low + d, Vector3.yAxis, 2.4); Fx.dust(low + d, 1) end end) end)
		Fx.rocks(low, 16, 1.3); Fx.motes("ember", q.mid, Vector3.yAxis, 3)
		for i = 0, 3 do Fx.fissure(low, CFrame.Angles(0, i * math.pi / 2 + 0.4, 0):VectorToWorldSpace(f), 4 * 3.2, 46) end
		Fx.sound("ji_wareru", nil, 1, 0.7); Fx.sound("break", nil, 0.9, 0.55); Fx.sound("slam", nil, 1, 0.6); Fx.sound("v_nue", nil, 0.7, 0.8)
		Sanju.boom(low, function() return q.off == true end)
	end,
	muen = function(q, low, f) -- 立っていた肋骨が、いちどに閉じて噛み砕き、弔われた火が昇る
		for _, h in q.ware or {} do if h.shut then h.shut() end end
		for i = 0, 2 do Fx.hoop(low + Vector3.new(0, 0.4 + i * 0.8, 0), 2, 34 - i * 8, 0.85, 1.3 - i * 0.3, i == 1 and q.y.core or q.y.hot) end
		Fx.geyser(low, 1.9, q.y.core, q.y.hot); Fx.rocks(low, 16, 1.3); Fx.motes("foxfire", q.mid, Vector3.yAxis, 6); Fx.dust(low, 3)
		around(8, 8, function(d, i) task.delay(0.05 + i * 0.025, function() if not q.off then Fx.geyser(low + d, 0.9, q.y.hot, q.y.deep) end end) end)
		for i = 0, 3 do Fx.fissure(low, CFrame.Angles(0, i * math.pi / 2 + 0.5, 0):VectorToWorldSpace(f), 4 * 3.2, 46) end
		Fx.sound("hone_kamu", nil, 1, 0.62); Fx.sound("v_gashadokuro", nil, 0.7, 0.8)
		Abara.boom(low, function() return q.off == true end)
	end,
	guren = function(q, low, f) -- 拳が地を砕き、溶岩の割れ目が八方へ走って、火柱の輪が立つ
		for i = 0, 2 do Fx.hoop(low + Vector3.new(0, 0.4 + i * 0.8, 0), 2, 36 - i * 8, 0.8, 1.6 - i * 0.35, i == 1 and q.y.core or q.y.hot) end
		Fx.geyser(low, 2.0, q.y.core, q.y.hot); Fx.rocks(low, 20, 1.6); Fx.dust(low, 3.2); Fx.motes("ember", q.mid, Vector3.yAxis, 7); Fx.scorch(low, 3)
		Fx.sound("honoo_wareru", nil, 1, 0.62); Fx.sound("honoo_fuku", nil, 1, 0.7); Fx.sound("slam", nil, 1, 0.6)
		Ude.boom(low, q.mid, f, function() return q.off == true end)
	end,
	mukaebi = function(q, low, f) -- 閉じた火の輪が、花のように開いて立ち上がる
		if q.big and q.big.boom then q.big.boom() end
		for i = 0, 2 do Fx.hoop(low + Vector3.new(0, 0.4 + i * 0.8, 0), 2, 35 - i * 8, 0.85, 1.5 - i * 0.3, i == 1 and q.y.core or q.y.hot) end
		for i = -1, 1 do Fx.slash(CFrame.lookAt(q.mid, q.mid + f), 78 + i * 44, 15 - math.abs(i) * 2, 5.4, i == 0 and q.y.color or q.y.hot, 0.6, i == 1, q.y.ink, q.y.core, q.y.tex) end
		Fx.geyser(low, 1.6, q.y.core, q.y.hot); Fx.motes("ember", q.mid, Vector3.yAxis, 7); Fx.scorch(low, 2.4); Fx.dust(low, 2)
		Fx.sound("honoo_wareru", nil, 1, 0.72); Fx.sound("roar_kitsune", nil, 0.7, 0.7); Fx.sound("suzu", nil, 0.7, 0.55)
		Mukaebi.boom(low, q.mid, function() return q.off == true end)
	end,
	shin = function(q, low, f) -- 伝説の四振り：場ごと弾ける
		if q.big and q.big.boom then q.big.boom() end
		for i = 0, 1 do Fx.paint(CFrame.lookAt(q.mid, q.mid + f), q.blade, 84 - i * 130, 15, 0.6, i == 1, 2.2) end
		Fx.dust(low, 2.4); Fx.sound("slam", nil, 0.9, 0.75)
	end,
	meigen = function(q, low, f) -- 張りつめた弦が、一度に弾ける
		if q.big and q.big.boom then q.big.boom() end
		for i = -1, 1 do Fx.slash(CFrame.lookAt(q.mid, q.mid + f), 84 + i * 42, 16 - math.abs(i) * 2, 5.8, i == 0 and q.y.core or q.y.hot, 0.6, i == 1, q.y.ink, q.y.core, q.y.tex) end
		Fx.geyser(low, 1.5, q.y.core, q.y.hot); Fx.dust(low, 2.4); Fx.rocks(low, 8, 1.0)
		Fx.sound("slam", nil, 0.9, 0.8); Fx.sound("bell", nil, 0.8, 0.75); Fx.sound("kin", nil, 0.5, 0.8)
		Meigen.boom(low, q.mid, function() return q.off == true end)
	end,
	jusanya = function(q, low, f) -- 月が弾け、段に欠けた大きな弧が、十字に抜ける
		if q.big and q.big.boom then q.big.boom() end
		for i = -1, 1 do Fx.slash(CFrame.lookAt(q.mid, q.mid + f), 84 + i * 42, 16 - math.abs(i) * 2, 5.8, i == 0 and q.y.core or q.y.hot, 0.6, i == 1, q.y.ink, q.y.core, q.y.tex) end
		Fx.geyser(low, 1.7, q.y.core, q.y.hot); Fx.dust(low, 2.4); Fx.rocks(low, 10, 1.1)
		Fx.sound("slam", nil, 0.9, 0.7); Fx.sound("ji_wareru", nil, 0.6, 0.8); Fx.sound("sho", nil, 0.5, 1.3)
		Jusanya.boom(low, q.mid, function() return q.off == true end)
	end,
	yugane = function(q, low, f) -- 鐘が鳴り、夕焼けの輪が幾重にも広がる
		if q.big and q.big.boom then q.big.boom() end
		local side = f:Cross(Vector3.yAxis)
		for i = -2, 2 do Fx.streak(q.mid - side * 44 + Vector3.new(0, i * 1.6, 0), q.mid + side * 44 + Vector3.new(0, i * 1.6, 0), 1.6 - math.abs(i) * 0.4, i % 2 == 0 and q.y.core or q.y.hot, 0.6) end
		Fx.geyser(low, 1.7, q.y.core, q.y.hot); Fx.motes("ember", q.mid, Vector3.yAxis, 5); Fx.dust(low, 2.6); Fx.rocks(low, 10, 1.1)
		Fx.sound("slam", nil, 0.8, 0.6); Fx.sound("ji_naru", nil, 0.6, 0.6)
		Yugane.boom(low, q.mid, function() return q.off == true end)
	end,
	shirasawari = function(q, low, f) -- 灯りが戻った時には、間ごと斬れている
		local side = f:Cross(Vector3.yAxis)
		Fx.streak(q.mid - side * 46 - Vector3.new(0, 7, 0), q.mid + side * 46 + Vector3.new(0, 7, 0), 2.4, q.y.core, 0.55); Fx.streak(q.mid - side * 46 - Vector3.new(0, 7, 0), q.mid + side * 46 + Vector3.new(0, 7, 0), 5.5, q.y.hot, 0.36)
		for i = 0, 1 do Fx.hoop(q.mid + Vector3.new(0, i * 1.2 - 0.6, 0), 2, 30 - i * 8, 0.75, 1.2 - i * 0.3, i == 1 and q.y.core or q.y.hot) end
		for i = 0, 3 do task.delay(i * 0.07, function() if not q.off then Fx.papers(low + Vector3.new(0, 1 + i * 2, 0), 26); Fx.motes("paper", q.mid, Vector3.yAxis, 3) end end) end
		Fx.motes("ember", q.mid, Vector3.yAxis, 2)
		Fx.sound("te_tsukamu", nil, 0.9, 0.7)
		Shoji.away(low, function() return q.off == true end)
	end,
	yuibi = function(q, low, f) -- 降りそそいだ灯りが柱になって立ち、輪が広がり、小さな灯りが帰っていく
		local side = f:Cross(Vector3.yAxis)
		for i = 0, 2 do Fx.hoop(low + Vector3.new(0, 0.4 + i * 0.8, 0), 2, 32 - i * 7, 0.9, 1.3 - i * 0.3, i == 1 and q.y.hot or q.y.core) end
		Fx.geyser(low, 1.7, q.y.core, q.y.hot)
		around(6, 6, function(d, i) task.delay(0.04 + i * 0.05, function() if not q.off then Fx.geyser(low + d, 1.0, q.y.hot, q.y.deep); Fx.motes("ember", low + d, Vector3.yAxis, 1.4) end end) end)
		around(10, 13, function(d, i) task.delay(0.16 + i * 0.03, function() if not q.off then Fx.geyser(low + d, 0.6, GOLD, q.y.hot) end end) end)
		for i = -3, 3 do Fx.streak(low + side * i * 2.4, low + side * i * 3.4 + Vector3.new(0, 30 - math.abs(i) * 4, 0), 1.8 - math.abs(i) * 0.3, i % 2 == 0 and q.y.core or q.y.hot, 0.6) end
		Fx.sound("bell", nil, 0.7, 1.15); Fx.sound("hi_tobu", nil, 1, 0.6)
		Toro.home(low, function() return q.off == true end)
	end,
	hatsuhi = function(q, low, f) -- 地平に一筋の光が走り、陽の光が八方へ射す
		local side = f:Cross(Vector3.yAxis)
		local far = low + f * 9 + Vector3.new(0, 1.2, 0)
		Fx.streak(far - side * 70, far + side * 70, 2.6, q.y.core, 0.7); Fx.streak(far - side * 70, far + side * 70, 6, q.y.hot, 0.5)
		for i = -5, 5 do task.delay(0.05 + math.abs(i) * 0.022, function() -- 射す光。根元は細く、先で広い
			if q.off then return end
			local a = i * 0.27
			local d = side * math.sin(a) + Vector3.yAxis * math.cos(a)
			Fx.streak(far + d * 7, far + d * (52 - math.abs(i) * 2), i % 2 == 0 and 2.4 or 1.3, i % 2 == 0 and GOLD or q.y.core, 0.62)
		end) end
		for i = 0, 2 do Fx.slash(CFrame.lookAt(q.mid, q.mid + f), i * 64 - 58, 16 - i * 2, 5.4, i == 1 and q.y.hot or q.y.color, 0.55, i == 1, q.y.ink, q.y.core, q.y.tex) end
		around(8, 8, function(d, i) task.delay(0.10 + i * 0.03, function() if not q.off then Fx.geyser(low + d, 0.95, GOLD, q.y.hot) end end) end)
		Fx.hoop(low + Vector3.new(0, 0.4, 0), 2, 32, 0.8, 1.3, GOLD); Fx.papers(low, 30); Fx.motes("ember", q.mid, Vector3.yAxis, 7)
		Fx.sound("sho", nil, 0.8, 1.2); Fx.sound("suzu", nil, 0.5, 0.6)
		task.delay(0.42, function() if not q.off then Spirit.dawn(q, low, q.yaw, Stage.n == Stage.raid and 2.6 or 1) end end)
	end,
	kyubi = function(q, low, f) -- 九つの尾が扇に開き、狐火の柱が輪になって立つ
		local side = f:Cross(Vector3.yAxis)
		for i = -4, 4 do task.delay(math.abs(i) * 0.022, function()
			if q.off then return end
			local a = i * 0.36
			local d = (side * math.sin(a) + Vector3.yAxis * math.cos(a)) * (30 - math.abs(i) * 1.6)
			local was = low
			for k = 1, 5 do local u = k / 5; local p = low + d * u + side * math.sin(u * 3.1) * (i == 0 and 1 or math.sign(i)) * 3.2; Fx.streak(was, p, 2.3 * (1 - u * 0.65), k % 2 == 0 and q.y.hot or q.y.core, 0.5 + 0.03 * k); was = p end
			Fx.motes("foxfire", was, Vector3.yAxis, 1.1)
		end) end
		for i = 0, 2 do Fx.slash(CFrame.lookAt(q.mid, q.mid + f), i * 62 - 60, 15 - i * 2, 5, i == 1 and q.y.core or q.y.hot, 0.5, i == 1, q.y.ink, q.y.core, q.y.tex) end
		around(9, 7.5, function(d, i) task.delay(0.10 + i * 0.03, function() if not q.off then Fx.geyser(low + d, 1.05, q.y.hot, q.y.deep); Fx.motes("foxfire", low + d, Vector3.yAxis, 1.2) end end) end)
		Fx.hoop(low + Vector3.new(0, 0.4, 0), 2, 30, 0.8, 1.2, q.y.hot); Fx.motes("foxfire", q.mid, Vector3.yAxis, 6)
	end,
}
function Grand.boom(q: any, low: Vector3, f: Vector3)
	local y = q.y
	q.hush = nil
	to(0, -1, 0.75, 0.38, WHITE:Lerp(y.hot, 0.25), 1.2) -- 一瞬、焼き付く
	local my = turn
	task.delay(0.075, function() if turn == my and not q.off then to(0.16, 0.12, 0.2, -0.03, WHITE:Lerp(y.hot, 0.22), 0.7) end end)
	task.delay(0.55, function() if not q.off then to(0.7, 0, 0, 0, WHITE, 0) end end)
	task.delay(1.35, function() if not q.off then tone.Enabled, bloom.Enabled = false, false end end)
	Cut.strike(y.hot, y.brush)
	Fx.card(q.mid, "ring", 12, 0, y.core, 0.42, 4.2, 2.4, true); Fx.card(q.mid, "ring", 9, 40, y.hot, 0.62, 5, 1.6); Fx.card(q.mid, "burst", 20, math.random(0, 360), y.hot, 0.24, 1.6, 4, true)
	Fx.ring(low, 19, 0.45); Fx.dust(low, 2.6)
	Fx.sound("slam", q.mid, 1, 0.72); Fx.sound("musou", nil, 0.8, 0.8)
	Fx.shake, Fx.zoom = 2.1, -15 -- 弾けるように、画角が開く
	Fx.haptic(true)
	;(BOOM[y.shin and "shin" or q.blade] or BOOM.mumei)(q, low, f)
	-- 残っていた斬り跡が、遅れて一斉に爆ぜる
	task.delay(0.30, function()
		if q.off then return end
		for i, s in q.scars do
			s.host:Destroy()
			Fx.streak(s.mid - s.dir * 13, s.mid + s.dir * 13, 1.5, i % 2 == 0 and y.hot or y.core, 0.3)
			if i % 3 == 1 then Fx.impact(s.mid + s.dir * math.random(-4, 4), s.dir, 0.9, y.hot) end
		end
		q.scars = {}
		Fx.motes(y.motes or "ember", q.mid, Vector3.yAxis, 5)
		Fx.sound("break", q.mid, 0.8, 0.9); Fx.sound("cut_heavy", q.mid, 0.9, 0.8); Fx.sound("crack", q.mid, 0.7)
		Fx.shake = math.max(Fx.shake, 1.35); Fx.zoom = -6
	end)
end
Grand.HUSH = HUSH
return Grand
