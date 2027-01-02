--!strict
-- 無双の間、刀の元になった妖怪が背後に現れ、太刀に合わせて一緒に斬る（傷はサーバーが決める。ここは姿だけ）
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local M, Rules = require(Shared.Config).M, require(Shared.Rules)
local Fx, Puppet = require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Puppet")) :: any
local Guren = require(script.Parent:WaitForChild("Guren")) :: any
local Kitsunebi = require(script.Parent:WaitForChild("Kitsunebi")) :: any
local Mukaebi = require(script.Parent:WaitForChild("Mukaebi")) :: any -- 迎え火は、妖怪ではなく提灯の行列が並ぶ
local Hikitsune = require(script.Parent:WaitForChild("Hikitsune")) :: any -- 迎え火の、面をかぶった火の狐
local Aura = require(script.Parent:WaitForChild("Aura")) :: any
local Fires = require(script.Parent:WaitForChild("Fires")) :: any
local Toro = require(script.Parent:WaitForChild("Toro")) :: any -- 結灯は、妖怪ではなく灯籠が巡る
local Waza = require(script.Parent:WaitForChild("Waza")) :: any -- 轍の車輪と、八握の岩の爪
local Abara, Shoji = require(script.Parent:WaitForChild("Abara")) :: any, require(script.Parent:WaitForChild("Shoji")) :: any
local Ude = require(script.Parent:WaitForChild("Ude")) :: any -- 紅蓮は、鬼の腕だけが地から生える
local TREAD: { [string]: any } = { tread = Waza.tread, stab = Waza.stab, march = Abara.march }
local Spirit = {}
local TAU = math.pi * 2
-- at: 打つ動き { 名前, 当たる時刻, 速さ, 前へ出る m, 横へ出る m }。hit: 太刀を出してから当たるまでの秒（サーバーの hand.at と同じ）
-- foot: 地に足の付く妖怪の歩き方 { 歩く動き, 走る動き, 走りに替わる速さ, 一番速い m/s, これより離れたら墨に溶けて現れ直す m, 太刀の時の同じ境 }。位置を直に動かさず、足で進む
-- home(i, t): 控えている所（右, 上, 後ろ m）。see: 透け具合
local KIND: { [string]: any } = {
	yakusoku = { who = "oni", n = 1, idle = "idle", wake = { "roar", 0.35, 1.0 }, hit = 0.40, heavy = true, smoke = 7, fill = { 16, 4, 5, 0.22 }, eyes = { 0.052, 0.085, -0.135 }, foot = { "walk", "charge", 2.7, 6.8, 5.5, 1.5 },
		home = function(_, _) return Vector3.new(-1.75, 0, -0.2) end,
		at = { { "sweep", 1.16, 1.75, 0.5, 0.35 }, { "slam", 1.29, 1.85, 0.4, 0.9 }, { "backhand", 0.74, 1.4, 0.5, 0.35 } } },
	mumei = { who = "hero", n = 2, idle = "guard", wake = { "guard", 0, 1 }, fill = { 5, 4, 7, 0.04 }, smoke = 2.4, hit = 0.34, same = true, foot = { "walk", "run", 2.4, 6.6, 4, 1.0 },
		home = function(i, _) return Vector3.new(i == 1 and -1.5 or 1.5, 0, 0.7) end, rise = Vector3.new(0, 0, 0), at = {} },
	shiranagashi = { who = "katashiro", n = 3, idle = "idle", wake = { "idle", 0, 1 }, fill = { 214, 234, 255, 0.72 }, hit = 0.30, one = true,
		home = function(i, t) local a = t * 1.5 + i * TAU / 3; return Vector3.new(math.cos(a) * 1.9, 0.35 + 0.18 * math.sin(t * 2.3 + i), math.sin(a) * 0.7 - 0.35) end, rise = Vector3.new(0, 1.5, 0),
		at = { { "attack", 0.65, 1.6, 2.3, 0 } } },
	uemura = { who = "gaki", n = 4, idle = "idle", wake = { "leap", 0.3, 1 }, fill = { 20, 2, 5, 0.25 }, smoke = 2.6, hit = 0.34, foot = { "run", "run", 0, 7, 6, 4, fly = true },
		home = function(i, _) return Vector3.new((i % 2 * 2 - 1) * (i > 2 and 1.0 or 1.9), 0, i > 2 and 0.55 or -0.25) end, rise = Vector3.new(0, 0, 2.2), over = 0.9,
		at = { { "leap", 0.80, 1.7, 2.3, 0.5 } } },
	honeshigure = { who = "karakasa", n = 1, idle = "idle", wake = { "spin", 0.2, 1 }, fill = { 16, 4, 5, 0.3 }, dim = 0.35, hit = 0.34,
		home = function(_, t) return Vector3.new(-1.35, 0.75 + 0.12 * math.sin(t * 1.9), 0.35) end, rise = Vector3.new(0, 2, 0),
		at = { { "spin", 0.90, 1.7, 2.9, 0.35 } } },
	tsujikaze = { who = "kamaitachi", n = 3, idle = "run", wake = { "run", 0, 1 }, fill = { 10, 26, 42, 0.3 }, hit = 0.30, one = true, pass = 6.5, ring = true,
		home = function(i, t) local a = -t * 3.4 + i * TAU / 3; return Vector3.new(math.cos(a) * 2.4, 0, math.sin(a) * 1.0 - 1.5) end, rise = Vector3.new(0, 0, 3),
		at = { { "slash", 0.70, 1.6, 2.6, 0 } } },
	nureba = { who = "karasu", n = 2, idle = "idle", wake = { "dive", 0.9, 1 }, fill = { 14, 9, 28, 0.28 }, smoke = 2.2, hit = 0.32, one = true, foot = { "run", "run", 0, 7, 6, 4, fly = true }, flock = true,
		home = function(i, _) return Vector3.new(i == 1 and -1.7 or 1.7, 0, 0.1) end, rise = Vector3.new(0, 3, 1), at = { { "dive", 1.71, 1.9, 2.5, 0.6 } } },
	yamaoroshi = { who = "tengu", n = 1, size = 0.82, idle = "fly", wake = { "fly", 0, 1 }, fill = { 26, 18, 8, 0.24 }, smoke = 5, hit = 0.40, -- 宙に立ち、扇で煽ぐ
		home = function(_, t) return Vector3.new(-1.9, -1.05 + 0.10 * math.sin(t * 1.7), 0.1) end, air = true, rise = Vector3.new(0, 3.5, 1.5), at = { { "storm", 0.66, 1.4, 0.5, 0.3 }, { "storm", 1.21, 1.4, 0.5, 0.3 }, { "storm", 1.76, 1.4, 0.8, 0.5 } } },
	mizukagami = { who = "kappa", n = 2, idle = "idle", wake = { "idle", 0, 1 }, fill = { 8, 46, 48, 0.30 }, smoke = 2.2, hit = 0.34, one = true, foot = { "run", "run", 0, 6.8, 6, 2.2 },
		home = function(i, _) return Vector3.new(i == 1 and -1.45 or 1.45, 0, -0.35) end, rise = Vector3.new(0, -1.5, 0), at = { { "ram", 1.30, 2.0, 1.4, 0.5 } } },
	yonaki = { who = "ushioni", n = 1, size = 0.60, idle = "idle", wake = { "roar", 0.4, 1.1 }, fill = { 20, 14, 30, 0.22 }, smoke = 5, hit = 0.38, foot = { "walk", "run", 2.2, 7, 5.5, 1.8 },
		home = function(_, _) return Vector3.new(-1.95, 0, 0.35) end, rise = Vector3.new(0, 0, 1.5), at = { { "gore", 0.81, 1.5, 1.0, 0.5 }, { "stab", 0.69, 1.4, 0.8, 0.5 }, { "pounce", 1.25, 1.9, 2.0, 0.9 } } },
	hataori = { who = "ningyo", n = 2, idle = "idle", wake = { "idle", 0, 1 }, fill = { 46, 8, 14, 0.24 }, smoke = 2.2, hit = 0.34, one = true, strings = true, -- 天から糸で吊られ、両脇で舞う
		home = function(i, t) return Vector3.new(i == 1 and -1.7 or 1.7, 0.30 + 0.16 * math.sin(t * 2.1 + i * 2), 0.0) end, rise = Vector3.new(0, 3.5, 0), at = { { "spin", 0.95, 1.8, 2.2, 0.5 } } },
	kyubi = { who = "kitsune", n = 1, size = 7.5, beast = true, aim = 1.05, idle = "idle", wake = { "howl", 1.0, 1.25 }, fill = { 120, 214, 236, 0.84 }, smoke = 4, alpha = 0.94, hit = 0.38, tips = 1.0, foot = { "run", "run", 0, 10, 10, 5.4, fly = true }, -- 跳ばずに、その場から前足・牙・尾で打つ（当たる所は、主人公の前 2.6m あたり）
		home = function(_, _) return Vector3.new(-4.7, 0, 0.1) end, rise = Vector3.new(0, 0, 2.6), at = { { "claw", 0.64, 1.5, 0, 0 }, { "snap", 0.60, 1.4, 0, 0 }, { "tail", 0.74, 1.7, 0, 0 } } },
	mukaebi = { who = "kitsune", n = 2, size = 4.2, fire = true, one = true, beast = true, idle = "idle", wake = { "howl", 1.0, 1.3 }, fill = { 255, 96, 52, 1 }, hit = 0.38, foot = { "run", "run", 0, 13, 11, 6.0, fly = true }, -- 提灯の列の外を二匹で守り、太刀に合わせて交互に飛びかかって噛む
		home = function(i, t) return Vector3.new((i == 1 and -1 or 1) * 3.5, 0, 0.5 + 0.5 * math.sin(t * 0.8 + i * 2)) end, rise = Vector3.new(0, 0, 2.2), at = { { "bite", 1.36, 2.7, 1.3, 1.5 }, { "claw", 0.64, 1.7, 1.6, 1.6 }, { "bite", 1.36, 2.7, 1.7, 2.0 } } },
	hyoka = { who = "honeonna", n = 1, size = 1.3, idle = "idle", wake = { "veil", 0.2, 1.3 }, fill = { 150, 206, 240, 0.40 }, smoke = 3.2, alpha = 0.95, hit = 0.38, frost = true, foot = { "walk", "run", 2.2, 7, 5.5, 1.8 }, -- 斜め後ろで打掛を引き、扇のように袖で薙ぎ、舞い、三味線の撥で突く
		home = function(_, _) return Vector3.new(-1.9, 0, 0.3) end, rise = Vector3.new(0, 0, 1.4), at = { { "sweep", 0.91, 1.7, 1.0, 0.5 }, { "whirl", 1.30, 2.0, 1.4, 0.6 }, { "thrust", 0.95, 1.7, 1.0, 0.4 } } },
	wadachi = { who = "oboro", n = 1, size = 0.80, idle = "idle", wake = { "roar", 0.4, 1.2 }, fill = { 96, 26, 12, 0.72 }, smoke = 4, hit = 0.38, tread = "tread", foot = { "walk", "run", 2.4, 7.5, 6, 1.8 }, -- 横に並んで走り、噛み、車輪で踏みつける
		home = function(_, _) return Vector3.new(-2.15, 0, 0.35) end, rise = Vector3.new(0, 0, 2.4), at = { { "bite", 0.96, 1.7, 0.9, 0.5 }, { "stomp", 1.14, 1.9, 0.7, 0.4 }, { "stomp", 1.14, 1.9, 1.2, 0.6 } } },
	yatsuka = { who = "tsuchigumo", n = 1, size = 0.72, idle = "idle", wake = { "erupt", 0.05, 1.2 }, fill = { 70, 42, 14, 0.62 }, smoke = 4, hit = 0.38, tread = "stab", foot = { "walk", "run", 2.2, 7, 5.5, 1.8 }, -- 地から現れ、噛み、脚で地を打つ
		home = function(_, _) return Vector3.new(-2.25, 0, 0.35) end, rise = Vector3.new(0, -1.2, 0.6), at = { { "bite", 0.75, 1.5, 0.9, 0.5 }, { "quake", 1.14, 1.9, 0.7, 0.4 }, { "quake", 1.14, 1.9, 1.1, 0.6 } } },
	muen = { who = "gashadokuro", n = 1, size = 1.15, idle = "idle", wake = { "roar", 0.5, 1.25 }, fill = { 24, 96, 98, 0.70 }, smoke = 4, hit = 0.38, tread = "march", foot = { "walk", "walk", 1.8, 5.2, 5, 1.8 }, -- 横に並び、手を叩きつけ、薙ぎ、喰らいつく
		home = function(_, _) return Vector3.new(-2.35, 0, 0.45) end, rise = Vector3.new(0, -1.6, 0.4), at = { { "sweep", 1.24, 1.9, 0.9, 0.5 }, { "bite", 1.02, 1.8, 0.8, 0.4 }, { "slam", 1.25, 1.9, 1.1, 0.6 } } },
	kaeribi = { who = "umibozu", n = 1, size = 0.78, idle = "idle", wake = { "rise", 1.6, 1.6 }, fill = { 14, 52, 74, 0.55 }, smoke = 4, hit = 0.38, -- 足元の海から半身を起こし、薙ぎ、叩きつける
		home = function(_, t) return Vector3.new(-2.3, 0.04 * math.sin(t * 1.4), 0.45) end, rise = Vector3.new(0, -2.0, 0), at = { { "sweep", 1.44, 2.1, 0.8, 0 }, { "slam", 1.42, 2.1, 0.8, 0 }, { "slam", 1.42, 2.0, 1.0, 0 } } },
	yugane = { who = "tenko", n = 1, size = 0.86, idle = "idle", wake = { "rise", 1.6, 1.6 }, fill = { 70, 34, 20, 0.62 }, smoke = 4, hit = 0.38, -- 斜め後ろに浮かび、指し棒で薙ぎ、突き、出席簿を叩きつける
		home = function(_, t) return Vector3.new(-1.95, 0.10 + 0.08 * math.sin(t * 1.5), 0.45) end, rise = Vector3.new(0, -1.2, 0.5), at = { { "nagi", 1.02, 1.8, 0.9, 0 }, { "tsuki", 1.03, 1.8, 0.8, 0 }, { "tataki", 1.38, 2.0, 1.0, 0 } } },
	meigen = { who = "yopiano", n = 1, size = 0.40, idle = "idle", wake = { "rise", 1.6, 1.6 }, fill = { 20, 56, 92, 0.58 }, smoke = 4, hit = 0.38, foot = { "run", "run", 0, 7, 5.5, 1.8 }, -- 横に並び、かみつき、弦の尾で払い、蓋を打ち鳴らす
		home = function(_, _) return Vector3.new(-2.35, 0, 0.5) end, rise = Vector3.new(0, -1.2, 0.5), at = { { "kami", 1.06, 1.9, 0.9, 0.5 }, { "nagi", 1.15, 1.9, 0.9, 0.4 }, { "futa", 1.0, 1.9, 1.0, 0.5 } } },
	jusanya = { who = "dankazoe", n = 1, size = 0.60, idle = "idle", wake = { "rise", 1.4, 1.6 }, fill = { 46, 42, 84, 0.58 }, smoke = 4, hit = 0.38, foot = { "run", "run", 0, 7, 5.5, 1.8 }, -- 横に並び、噛み、首で薙ぎ、体で打つ
		home = function(_, _) return Vector3.new(-2.3, 0, 0.5) end, rise = Vector3.new(0, -1.2, 0.5), at = { { "kami", 0.87, 1.7, 0.9, 0.5 }, { "nagi", 1.0, 1.8, 0.9, 0.4 }, { "uchi", 1.18, 1.9, 1.0, 0.5 } } },
	kumoi = { who = "nue", n = 1, size = 0.74, idle = "idle", wake = { "roar", 0.5, 1.4 }, fill = { 26, 34, 58, 0.55 }, smoke = 5, hit = 0.38, foot = { "run", "run", 0, 7, 5.5, 1.8 }, -- 黒雲を引いて横に並び、左の腕で薙ぎ、伏せて尾で払い、両の拳を落とす
		home = function(_, _) return Vector3.new(-2.25, 0, 0.4) end, rise = Vector3.new(0, 0, 1.8), at = { { "ude", 1.15, 1.9, 0.9, 0.5 }, { "haku", 1.35, 2.0, 0.8, 0.4 }, { "naki", 1.70, 2.2, 1.0, 0.5 } } },
	pc = { who = "airobo", n = 1, size = 1.25, idle = "idle", wake = { "idle", 0, 1 }, fill = { 0, 220, 255, 0.90 }, smoke = 1.2, alpha = 1, hit = 0.38, one = true, -- 肩ごしに浮き、大太刀で薙ぐ
		home = function(_, t) return Vector3.new(-1.75, 0.22 + 0.10 * math.sin(t * 1.9), 0.75) end, rise = Vector3.new(0, 3.2, 0.6), at = { { "cut", 0.82, 1.6, 1.0, 0.5 }, { "sweep", 0.88, 1.7, 1.0, 0.5 }, { "slash", 1.76, 2.0, 1.0, 0.4 } } },
	hatsuhi = { who = "shishi", n = 1, size = 3.6, beast = true, lion = true, aim = 0.80, idle = "idle", wake = { "roar", 0.5, 1.5 }, fill = { 255, 150, 84, 0.88 }, smoke = 4, alpha = 0.96, hit = 0.38, foot = { "walk", "run", 4, 10, 10, 5.4 }, -- 横に控え、噛む・前足・たてがみで打つ
		home = function(_, _) return Vector3.new(-3.5, 0, 0.4) end, rise = Vector3.new(0, 0, 2.2), at = { { "claw", 1.02, 1.8, 0, 0 }, { "bite", 1.01, 1.8, 0, 0 }, { "whirl", 1.35, 1.9, 0, 0 } } },
}
local TIP = { oni = { "Weapon", 1.55 }, hero = { "Weapon", 0.66 }, kamaitachi = { "SickleR", 0.5 }, airobo = { "Sword", 1.5, true } } :: { [string]: any }
local function along(z: any, n: number): Vector3 return z and Vector3.new(0, 0, -n) or Vector3.new(0, n, 0) end -- 刃の伸びる向き。機神の大太刀だけは、骨の前へ伸びる
-- 機神の背に浮く、回路の光の輪（SurfaceGui を前と後ろに一枚ずつ）
local function halo(s: any)
	local o = Fx.spot(Vector3.zero)
	local z = 1.72 * s.p.m
	o.Size, o.Parent = Vector3.new(z, z, 0.05), s.spot
	local im = {}
	for _, f in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g, i = Instance.new("SurfaceGui"), Instance.new("ImageLabel")
		g.Face, g.LightInfluence, g.Brightness, g.CanvasSize, g.Adornee = f, 0, 2.6, Vector2.new(1024, 1024), o
		i.BackgroundTransparency, i.Size, i.Image = 1, UDim2.fromScale(1, 1), "rbxassetid://" .. tostring((require(Shared.Assets).img :: any).fx_halo or 0)
		i.Parent, g.Parent = g, o
		table.insert(im, { i = i, w = f == Enum.NormalId.Front and 1 or -1 })
	end
	s.halo = { o = o, im = im }
end
local live: { [any]: any } = {}
local OUT = 0.9 -- 消えるまでの秒
local function ease(u: number): number u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
-- 大きな獣が画面の手前にかぶる時は、透けさせる。毛や布の内側が、黒い塊に見えるのを防ぐ
local TRUNK = { "Hips", "Spine", "Chest", "ThighL", "ThighR", "ShinL", "ShinR", "Head" }
local function near(s: any): number
	if not s.def.beast then return 1 end
	local eye, d = workspace.CurrentCamera.CFrame.Position, math.huge
	for _, b in TRUNK do if s.p.index[b] then d = math.min(d, (s.p:at(b).Position - eye).Magnitude) end end
	return 0.12 + 0.88 * ease((d / s.p.m - 0.45) / 0.40)
end
local function shade(s: any, a: number)
	if s.hi then s.hi.a = a; s.lamp.Brightness = 1.9 * a; for _, e in s.smoke do e.Enabled = a > 0.25 and not s.gone end; return end -- 火狐は、模型を見せない
	if a > 0 then a *= near(s) end
	for _, p in s.parts do p.Transparency = 1 - a * (s.def.alpha or 1) end
	s.glow.FillTransparency, s.glow.OutlineTransparency = 1 - (1 - s.def.fill[4]) * math.sqrt(a), 1 - 0.95 * a
	for _, e in s.smoke do e.Enabled = a > 0.25 and not s.gone end
	s.lamp.Brightness = 1.7 * (s.def.dim or 1) * a
	if s.halo then -- 胸のうしろで、ゆっくり回る。現れる時と消える時は、ちらつく
		s.halo.o.CFrame = s.p:at("Chest") * CFrame.new(0, 0.32 * s.p.m, 0.34 * s.p.m)
		for _, q in s.halo.im do q.i.Rotation = q.w * os.clock() * 14; q.i.ImageTransparency = a < 0.97 and math.random() < 0.35 and 1 or 1 - a end
	end
	for _, e in s.eyes do e.part.Transparency = 1 - a; e.trail.Enabled = a > 0.9 end
	if s.rope then for _, q in s.rope.list do q.m.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 - 0.75 * a), NumberSequenceKeypoint.new(1, 1) }) end end
end
local function make(d: any, i: number, y: any, blade: string, size: number?): any
	size = size or d.size
	local p = Puppet.new(d.who, size)
	if d.who == "hero" then p:wield(blade) end
	local s = { p = p, def = d, i = i, parts = {}, smoke = {}, eyes = {}, act = nil, pos = nil :: Vector3?, yaw = 0 }
	for _, o in p.model:GetDescendants() do
		if o:IsA("BasePart") then
			o.CastShadow = false
			if o.Transparency > 0.9 then o.Transparency = 1 else table.insert(s.parts, o) end
		end
	end
	local g = Instance.new("Highlight")
	g.DepthMode, g.FillColor, g.OutlineColor = Enum.HighlightDepthMode.Occluded, Color3.fromRGB(d.fill[1], d.fill[2], d.fill[3]), y.hot
	g.Parent = p.model
	s.glow = g
	s.spot = Fx.spot(Vector3.zero)
	s.low = Fx.spot(Vector3.zero)
	s.low.Size = Vector3.new(d.smoke or 1.6, 0.4, d.smoke or 1.6)
	local e = Fx.aura(s.low, y.ink, Color3.new(0, 0, 0)) -- 足元から湧く、墨の煙。光らせない
	e.Rate, e.LightEmission, e.Speed, e.Lifetime = d.smoke and 7 * d.smoke or 7, 0, NumberRange.new(1, 4), NumberRange.new(0.8, 1.5)
	table.insert(s.smoke, e)
	if d.eyes then -- 闇の中で、眼だけが光り、尾を引く
		for i = 1, 2 do
			local t = Fx.trail(1, y.hot, 0.28)
			t.part.Shape, t.part.Size, t.part.Material, t.part.Color = Enum.PartType.Ball, Vector3.one * 0.17 * (size or 1), Enum.Material.Neon, y.hot:Lerp(y.core, 0.55)
			t.trail.LightEmission, t.trail.LightInfluence = 1, 0
			s.eyes[i] = t
		end
	end
	if d.strings then -- 天から降りる操り糸。手と頭を吊る
		s.rope = { host = Fx.spot(Vector3.zero), list = {} }
		s.rope.host.CFrame = CFrame.identity
		for k, bone in { "HandL", "HandR", "Head" } do
			local u, v, m = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
			u.Parent, v.Parent = s.rope.host, s.rope.host
			m.Attachment0, m.Attachment1, m.FaceCamera, m.Segments, m.Width0, m.Width1 = u, v, true, 1, 0.07, 0.07
			m.Color, m.LightEmission, m.LightInfluence, m.Parent = ColorSequence.new(k == 3 and y.hot or y.core), 0.8, 0, s.rope.host
			m.Transparency = NumberSequence.new(1)
			s.rope.list[k] = { u = u, v = v, m = m, bone = bone }
		end
	end
	if d.tips then -- 九つの尾の先に、狐火が燃える
		s.fur = { host = Fx.spot(Vector3.zero), list = {}, k = 0 }
		s.fur.host.CFrame = CFrame.identity
		for k = 0, 8 do
			local at, f = Instance.new("Attachment"), Aura.flame()
			local z = d.tips
			f.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.0 * z), NumberSequenceKeypoint.new(0.3, 2.1 * z), NumberSequenceKeypoint.new(1, 0.3 * z) })
			f.Parent, at.Parent = at, s.fur.host
			s.fur.list[k + 1] = { at = at, f = f, bone = "Q" .. k .. "c" }
		end
	end
	local fire = Fx.embers(s.spot, y.hot, d.heavy and 16 or 6) -- 立ちのぼる火の粉（刀の色）
	table.insert(s.smoke, fire)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = y.hot, d.heavy and 16 or 9, 0, false, s.spot
	s.lamp = l
	if TIP[d.who] then s.trail = Fx.trail(1, y.hot, d.heavy and 0.3 or 0.2); s.trail.trail.Color = ColorSequence.new(y.hot, y.deep) end
	if d.heavy then -- 燃える金棒
		s.club = Fx.spot(Vector3.zero)
		s.club.Size = Vector3.one * 1.5
		s.fire = Fx.embers(s.club, y.hot, 90)
		s.fire.Enabled = false
	end
	if d.who == "airobo" then halo(s) end
	if d.fire then g:Destroy(); s.hi = Hikitsune.wear(p, size or 1); l.Range = 7 + 3 * (size or 1) end
	p:play(d.wake[1], { from = d.wake[2], speed = d.wake[3] })
	shade(s, 0)
	return s
end
-- 約束の赤い糸：刀の柄と、鬼の手首を結ぶ。ふだんは緩み、太刀を振ると張って、鬼を引く
local function thread(a: any, y: any)
	local h = Fx.spot(Vector3.zero)
	h.CFrame = CFrame.identity
	local q: any = { host = h, p = Instance.new("Attachment"), q = Instance.new("Attachment"), beams = {}, slack = 1 }
	q.p.Parent, q.q.Parent = h, h
	for i, w in { 0.5, 0.11 } do -- 淡い滲みと、芯の糸
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments, b.Width0, b.Width1 = q.p, q.q, true, 22, w, w
		b.Color, b.LightEmission, b.LightInfluence, b.Parent = ColorSequence.new(i == 1 and y.deep or Color3.fromRGB(255, 40, 34), i == 1 and y.deep or Color3.fromRGB(190, 8, 18)), i == 1 and 0.6 or 1, 0, h
		q.beams[i] = b
	end
	a.thread = q
end
local function pull(q: any, from: Vector3, to: Vector3, tight: boolean, see: number, dt: number, t: number)
	q.slack += ((tight and 0 or 1) - q.slack) * math.min(1, dt * (tight and 22 or 4))
	local n = math.min(4.5, (to - from).Magnitude * 0.45) * q.slack
	local down = CFrame.Angles(0, 0, -math.pi / 2 + 0.25 * math.sin(t * 1.7) * q.slack)
	q.p.CFrame, q.q.CFrame = CFrame.new(from) * down, CFrame.new(to) * down
	for i, b in q.beams do
		b.CurveSize0, b.CurveSize1 = n, -n
		b.Transparency = NumberSequence.new(1 - see * (i == 1 and (tight and 0.55 or 0.25) or 0.95))
	end
end
-- 尾の先の火。rate: 一秒に灯る数（尾ごと）
local function tips(s: any, dt: number, rate: number)
	if not s.fur or dt <= 0 then return end
	s.fur.k += dt * rate
	local n = math.floor(s.fur.k); s.fur.k -= n
	for _, q in s.fur.list do q.at.WorldPosition = s.p:at(q.bone).Position; if n > 0 then q.f:Emit(math.min(n, 3)) end end
end
local function drop(a: any)
	if a.thread then a.thread.host:Destroy() end
	for _, s in a.list do if s.hi then s.hi.drop() end; s.p:destroy(); game:GetService("Debris"):AddItem(s.spot, 1.5); s.low:Destroy(); for _, e in s.eyes do e.part:Destroy() end; if s.rope then s.rope.host:Destroy() end; if s.trail then s.trail.part:Destroy() end; if s.club then s.club:Destroy() end; if s.fur then game:GetService("Debris"):AddItem(s.fur.host, 1) end end
end
local function flat(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end
local function wrap(a: number): number return math.atan2(math.sin(a), math.cos(a)) end
-- 滑らせずに場所を移す：墨になって溶け、行き先で現れ直す
local function melt(s: any, to: Vector3, yaw: number)
	Fx.motes(s.def.who == "oni" and "ember" or "ash", s.pos + Vector3.new(0, 3, 0), Vector3.yAxis, 0.7)
	s.pos, s.yaw, s.back, s.v, s.go = to, yaw, 0, 0, false
end
-- 足で歩いて want へ寄る。体の向いた方へだけ進み、足の運びは実際の速さに合わせる
local function tread(s: any, want: Vector3, yaw: number, dt: number, mine: boolean)
	local f, p = s.def.foot, s.p
	local gap = flat(want - s.pos)
	local far = gap.Magnitude / M
	if far > f[5] then melt(s, want, yaw); far = 0 end
	if s.go then s.go = far > 0.22 else s.go = far > 0.75 end
	local aim = s.go and math.atan2(-gap.X, -gap.Z) or yaw
	local off = wrap(aim - s.yaw)
	local turn = not s.go and (s.turning and math.abs(off) > 0.06 or math.abs(off) > 0.4) -- 止まっている時は、少しの向きの違いでは動かない
	s.turning = turn
	if s.go or turn then s.yaw += math.clamp(off, -dt * (s.go and 7 or 3.2), dt * (s.go and 7 or 3.2)) end
	local v = s.go and math.clamp(far * 2.4, 0.7, f[4]) * math.max(0, math.cos(wrap(aim - s.yaw))) or 0
	s.v = (s.v or 0) + (v - (s.v or 0)) * math.min(1, dt * (v > (s.v or 0) and 5 or 12))
	if not s.go and s.v < 0.25 then s.v = 0 end
	s.pos += Vector3.new(-math.sin(s.yaw), 0, -math.cos(s.yaw)) * s.v * dt * M
	s.pos = Vector3.new(s.pos.X, want.Y, s.pos.Z)
	if s.v > 0 or turn then
		s.fast = s.v > f[3] + (s.fast and -0.35 or 0.35)
		local n = s.fast and f[2] or f[1]
		local pace = math.max(s.v, turn and 0.6 or 0) / Puppet.load(s.def.who, n).speed / (s.def.size or 1)
		if p.name == n then p.speed = pace else p:play(n, { speed = pace, fade = 0.2 }) end
		if s.def.heavy then -- 重い足音
			s.foot = (s.foot or 0) + s.v * dt
			if s.foot > (s.fast and 1.9 or 1.15) then s.foot = 0; Fx.sound("oni_step", s.spot, s.fast and 0.7 or 0.45); if mine then Fx.hit(s.fast and 0.3 or 0.16) end end
		end
	elseif p.name ~= s.def.idle and (p.clip.loop or p:done() or not s.act) then p:play(s.def.idle, { fade = 0.25 }) end
end
-- 太刀の間は、動きに入っている踏み込みの分だけ進む。跳ぶ物は、宙にいる間に間合いを詰める
local function stride(s: any, c: any, goal: Vector3)
	local clip, big = Puppet.load(s.def.who, c.m[1]), M * (s.def.size or 1)
	local x, z = Rules.root(clip, s.p.time)
	if not c.x then
		c.x, c.z = x, z
		if s.def.foot.fly then
			local ex, ez = Rules.root(clip, c.m[2])
			c.path = math.max(0.05, z - ez)
			c.more = flat(goal - s.pos) - CFrame.Angles(0, s.yaw, 0) * Vector3.new(ex - x, 0, ez - z) * big
		end
	end
	s.pos += CFrame.Angles(0, s.yaw, 0) * Vector3.new(x - c.x, 0, z - c.z) * big
	if c.more and s.p.time <= c.m[2] then s.pos += c.more * (c.z - z) / c.path end
	c.x, c.z = x, z
end
-- 太刀を出した。step: 何太刀目（奥義では何度目か）, last: 締めの太刀, clip/speed: 本人の動き
function Spirit.strike(key: any, step: number, last: boolean, clip: string?, speed: number?)
	Toro.strike(key, step, last); Shoji.strike(key, step, last); Ude.strike(key, step, last); Mukaebi.strike(key, step, last)
	local a = live[key]
	if not a or a.off then return end
	local d = a.def
	for _, s in a.list do
		if d.one and s.i ~= (step - 1) % d.n + 1 and not last then continue end
		if d.same then
			if clip then s.act = { m = { clip, 0, speed or 1, 1.0, 0 }, t = -0.09 * s.i, hit = d.hit, go = false } end
		else
			local m = d.at[d.heavy and (last and 2 or (step - 1) % 2 == 0 and 1 or 3) or #d.at > 1 and (last and 3 or (step - 1) % 2 + 1) or 1]
			s.act = { m = m, t = d.one and last and -0.07 * (s.i - 1) or 0, hit = d.hit, go = false, wide = last }
		end
	end
	if d.heavy then a.boom = { t = d.hit, last = last } end
end
-- 大獅子の一撃：牙は閉じる火花、爪は地を裂き、たてがみは白い髪の弧が三度めぐる
local function mane(s: any, c: any, cf: CFrame, y: any, mine: boolean)
	local k = c.m[1]
	local to = cf * (Vector3.new(0, 1.1, -2.6) * M)
	local low = Vector3.new(to.X, cf.Y + 0.1, to.Z)
	local face = CFrame.lookAt(to, to + cf.LookVector)
	if not c.cry and c.t > c.hit - 0.30 then
		c.cry = true
		Fx.sound("swing_heavy", s.spot, 0.9, 0.6)
		if k == "whirl" then Fx.sound("roar_shishi", s.spot, 0.45, 1.25) end
	end
	if c.arc or c.t < c.hit - 0.07 then return end
	c.arc = true
	if k == "whirl" then
		for i = 0, 2 do task.delay(i * 0.09, function()
			Fx.slash(CFrame.new(to + Vector3.new(0, i * 0.9 - 0.4, 0)) * face.Rotation, i % 2 == 0 and 9 or -12, 13 - i, 4.4, i == 1 and y.hot or y.color, 0.40, i % 2 == 0, y.ink, y.core, y.tex)
			Fx.motes("ember", to, face.RightVector * (i % 2 == 0 and -1 or 1), 1.4)
		end) end
		Fx.hoop(low, 2, 17, 0.5, 0.9, y.hot); Fx.dust(low, 1.8)
		Fx.sound("cut_heavy", to, 1, 0.8); Fx.sound("swing_hatsuhi", to, 1, 0.7)
	elseif k == "claw" then
		for i = -1, 1 do Fx.slash(CFrame.new((face * CFrame.new(i * 0.9, 0, 0)).Position) * face.Rotation, 74, 11 - math.abs(i), 1.7, i == 0 and y.core or y.hot, 0.36 + i * 0.03, true, y.ink, y.core, y.tex) end
		Fx.impact(to, -Vector3.yAxis, 1.7, y.hot); Fx.rocks(low, 6, 0.9); Fx.dust(low, 2); Fx.fissure(low, cf.LookVector, 3 * M, 34 * M)
		Fx.sound("slam", low, 0.8, 1); Fx.sound("cut_heavy", to, 0.9, 0.8)
	else
		Fx.slash(CFrame.new(to) * face.Rotation, 84, 9, 2.6, y.hot, 0.28, false, y.ink, y.core, y.tex); Fx.slash(CFrame.new(to) * face.Rotation, -84, 9, 2.6, y.core, 0.28, true, y.ink, y.core, y.tex)
		Fx.card(to, "burst", 13, math.random(0, 360), y.hot, 0.26, 1.7, 3, true); Fx.impact(to, cf.LookVector, 1.6, y.hot); Fx.motes("ember", to, Vector3.yAxis, 2); Fx.dust(low, 1.2)
		Fx.sound("break", to, 0.8, 0.75); Fx.sound("cut_heavy", to, 0.9, 0.7)
	end
	if mine then Fx.hit(1.35) end
end
-- 九尾の一撃：爪は三筋の裂け目、牙は噛み砕く火花、尾は九つの狐火と天気雨（狐の嫁入り）
local function maul(s: any, c: any, cf: CFrame, y: any, mine: boolean)
	local k, z = c.m[1], s.def.size
	if s.def.fire then
		if not c.cry and c.t > c.hit - 0.26 then c.cry = true; Fx.sound("swing_heavy", s.spot, 0.7, 0.95) end
		if c.arc or c.t < c.hit - 0.03 then return end
		c.arc = true
		if c.wide and s.i == 1 then return end -- 締めは二匹で。音と光は一つ
		local q = cf * (Vector3.new(0, 1.1, -2.6) * M)
		Hikitsune.bite(q, Vector3.new(q.X, cf.Y + 0.1, q.Z), cf.LookVector, y, c.wide == true, mine)
		return
	end
	if s.def.lion then return mane(s, c, cf, y, mine) end
	local to = cf * (Vector3.new(0, 1.1, -2.6) * M)
	local low = Vector3.new(to.X, cf.Y + 0.1, to.Z)
	local face = CFrame.lookAt(to, to + cf.LookVector)
	if not c.cry and c.t > c.hit - 0.30 then
		c.cry = true
		Fx.sound("swing_heavy", s.spot, 0.9, k == "tail" and 0.62 or 0.74)
		if k == "tail" or math.random() < 0.4 then Fx.sound("roar_kitsune", s.spot, 0.4, 1.35) end
	end
	if k == "tail" and not c.shot and c.t > c.hit - 0.17 then -- 尾の先から、火が放たれる
		c.shot = true
		local l = {}
		for i = 0, 8 do l[i + 1] = s.p:at("Q" .. i .. "c").Position end
		Fires.shoot(l, to, 0.17, 0.62 * z, function(i, p)
			Fx.motes("foxfire", p, Vector3.yAxis, 0.7)
			if i % 3 == 0 then Fx.card(p, "burst", 9, math.random(0, 360), y.hot, 0.22, 1.7, 2.6, true); Fx.sound("cut", p, 0.4, 0.8 + i * 0.05) end
			if i == 9 then Fx.geyser(low, 1.25, y.hot, y.deep); Fx.card(to, "ring", 11, 0, y.core, 0.4, 2.6, 2.2); Fx.sound("soul", to, 0.7, 0.9); if mine then Fx.hit(1.5) end end
		end)
		for i = 1, 12 do task.delay(i * 0.035, function() -- 晴れた空から降る雨
			local d = Vector3.new(math.random(-90, 90) / 10, 0, math.random(-90, 90) / 10)
			Fx.streak(low + d + Vector3.new(1.5, 30, 0), low + d, 0.22, y.core, 0.28)
		end) end
	end
	if c.arc or c.t < c.hit - 0.07 then return end
	c.arc = true
	if k == "claw" then
		for i = -1, 1 do -- 平行に走る、三筋の爪
			local at = face * CFrame.Angles(0, 0, math.rad(-38)) * CFrame.new(0, i * 1.35, i * 0.25)
			Fx.slash(CFrame.new(at.Position) * face.Rotation, -128, 11.5 - math.abs(i) * 1.2, 1.7, i == 0 and y.core or y.hot, 0.36 + i * 0.03, false, y.ink, y.core, y.tex)
		end
		Fx.impact(to, face.RightVector, 1.7, y.hot); Fx.dust(low, 1.9); Fx.rocks(low, 5, 0.8); Fx.fissure(low, cf.LookVector, 3 * M, 34 * M)
		Fx.motes("foxfire", to, -face.RightVector, 1.8)
		Fx.sound("cut_heavy", to, 1, 0.78); Fx.sound("slam", to, 0.6, 1.1)
		if mine then Fx.hit(1.3) end
	elseif k == "snap" then
		local j = s.p:at("Jaw").Position
		local m_ = j:Lerp(to, 0.5)
		Fx.slash(CFrame.new(m_) * face.Rotation, 84, 9, 2.6, y.hot, 0.28, false, y.ink, y.core, y.tex); Fx.slash(CFrame.new(m_) * face.Rotation, -84, 9, 2.6, y.core, 0.28, true, y.ink, y.core, y.tex) -- 上と下から閉じる
		Fx.card(m_, "burst", 13, math.random(0, 360), y.hot, 0.26, 1.7, 3, true); Fx.card(m_, "splat", 9, math.random(0, 360), y.ink, 0.4, 1.6, 1)
		Fx.impact(m_, cf.LookVector, 1.6, y.hot); Fx.motes("foxfire", m_, Vector3.yAxis, 2.2); Fx.dust(low, 1.2)
		Fx.sound("break", m_, 0.8, 0.8); Fx.sound("cut_heavy", m_, 0.9, 0.7)
		if mine then Fx.hit(1.4) end
	end
end
-- 毎コマ。on: 無双か奥義の間, cf: 足元, wake: 目覚めてからの秒
function Spirit.update(key: any, on: boolean, blade: string, y: any, cf: CFrame, dt: number, mine: boolean, grip: Vector3?)
	local a = live[key]
	if a and a.blade ~= blade then drop(a); live[key] = nil; a = nil end
	Toro.follow(key, on and blade == "yuibi", cf, dt); Shoji.follow(key, on and blade == "shirasawari", cf, dt); Ude.follow(key, on and blade == "guren", cf, dt); Mukaebi.follow(key, on and blade == "mukaebi", cf, dt)
	if blade == "yuibi" or blade == "shirasawari" or blade == "guren" or y.shin then return end
	if not a then
		if not on then return end
		local d = KIND[blade] or KIND.mumei
		a = { def = d, blade = blade, list = {}, t = 0, a = 0 }
		for i = 1, d.n do a.list[i] = make(d, i, y, blade) end
		if d.heavy and grip then thread(a, y) end
		live[key] = a
	end
	local d = a.def
	a.t += dt
	if a.hide then a.hide -= dt; if a.hide <= 0 then a.hide = nil end end
	if on then a.off = nil elseif not a.off then a.off = 0 end
	if a.off then
		if a.off == 0 then for _, s in a.list do s.gone = true; Fx.motes(y.motes or "ember", s.spot.Position + Vector3.new(0, 3, 0), Vector3.yAxis, 2.4) end; Fx.sound("soul", a.list[1].spot, 0.55, d.heavy and 0.7 or 1.1) end
		a.off += dt
		if a.off > OUT then drop(a); live[key] = nil; return end
	end
	local see = a.off and 1 - ease(a.off / OUT) or ease((a.t - 0.18) / 0.4)
	if a.hide then see *= 1 - ease(math.min((a.hid - a.hide) / 0.2, a.hide / 0.4)) end -- 巨きな姿になっている間
	local born = ease((a.t - 0.15) / 0.5)
	if d.flock and on then -- 頭の上を、鴉が渡っていく
		a.birds = (a.birds or 0) - dt
		if a.birds <= 0 then
			a.birds = 0.42
			local w = a.t * 2.1
			Fx.crows(cf.Position + Vector3.new(math.cos(w) * 2.2 * M, 2.1 * M, math.sin(w) * 2.2 * M), 1, Vector3.new(-math.sin(w), 0.05, math.cos(w)), 0.55)
		end
	end
	for _, s in a.list do
		local h = d.home(s.i, a.t)
		local face = a.t < 0.75 -- 目覚めの間は、真後ろに立ち上がる
		if d.rise and born < 1 then h += d.rise * (1 - born) end
		if d.over then h += Vector3.new(0, d.over * math.sin(born * math.pi), 0) end
		if d.heavy and face then h = Vector3.new(0.35, 0, 2.5) end
		if d.who == "katashiro" and face then h += Vector3.new(0, 0, 1.5) end
		local out, side = 0, 0
		local c = s.act
		if c then
			c.t += dt
			if c.t >= 0 and not c.go then
				c.go = true
				if d.foot and s.pos then
					local _, yaw = cf:ToOrientation()
					local to = cf * (h * M)
					if flat(to - s.pos).Magnitude / M > d.foot[6] then melt(s, to, yaw) end
					s.turn = yaw - (d.aim or 0) -- 横に控える大きな狐は、相手の方へ体を振る
				end
				s.p:play(c.m[1], { from = d.same and 0 or math.max(0, c.m[2] - c.hit * c.m[3]), speed = c.m[3], fade = 0.07, restart = true })
			end
			if c.go then
				local u = c.t < c.hit and ease(c.t / c.hit) or 1 - ease((c.t - c.hit - 0.18) / 0.42)
				out, side = c.m[4] * u, c.m[5] * u
				if d.pass and c.t >= c.hit then out = c.m[4] + (d.pass - c.m[4]) * ease((c.t - c.hit) / 0.22) end
				if c.t > c.hit + 0.62 then s.act = nil; if not d.foot then s.p:play(d.idle, { fade = 0.2 }) end end
			end
		elseif not d.foot and s.p.name ~= d.idle and s.p:done() then s.p:play(d.idle, { fade = 0.25 }) end
		local x = h.X
		if side > 0 then x = x - math.sign(x) * math.min(math.abs(x), side) end
		local up = h.Y
		if d.who == "karakasa" and out > 0 then up = h.Y * (1 + 0.5 * math.sin(math.min(1, out / 2.9) * math.pi)) end
		local back = d.ring and out > 0 and h.Z * (1 - math.min(1, out / 2.6)) or h.Z
		if d.ring and out > 0 then x += ((c and c.wide and (s.i - 2) * 1.5 or 0) - x) * math.min(1, out / 2.6) end
		if a.off then up += 0.7 * ease(a.off / OUT) end -- 煙のように、昇りながらほどける
		local want = cf * Vector3.new(x * M, up * M, (back - out) * M)
		local _, yaw = cf:ToOrientation()
		if d.foot and s.pos and not face then
			if c and c.go and s.act then
				s.yaw += wrap(s.turn - s.yaw) * math.min(1, dt * 14)
				stride(s, c, want)
				s.pos, s.go, s.v = Vector3.new(s.pos.X, cf.Y, s.pos.Z), false, 0
			else tread(s, Vector3.new(want.X, cf.Y, want.Z), yaw, dt, mine) end
		else s.pos = s.pos and not d.foot and s.pos:Lerp(want, 1 - math.exp(-dt * (c and 26 or 12))) or want end
		if d.ring and not c and s.was then local v = want - s.was; if v.Magnitude > 0.01 then yaw = math.atan2(-v.X, -v.Z) end end
		if d.ring and not c and s.was and dt > 0 then s.p.speed = math.clamp((want - s.was).Magnitude / M / dt / s.p.clip.speed, 0.6, 2.4) end -- 走る足を、実際の速さに合わせる
		s.was = want
		if not d.foot or face then s.yaw += wrap(yaw - s.yaw) * math.min(1, dt * 16) end
		s.p:update(dt, CFrame.new(s.pos + Vector3.new(0, d.foot and not face and (up - h.Y) * M or 0, 0)) * CFrame.Angles(0, s.yaw, 0))
		s.spot.CFrame = CFrame.new(s.p:at("Hips").Position)
		s.low.CFrame = CFrame.new(d.air and s.spot.Position - Vector3.new(0, 1.0 * M, 0) or s.pos + Vector3.new(0, 0.3, 0))
		for i, e in s.eyes do
			local q, h_ = d.eyes, s.p:at("Head")
			local v = h_ * (Vector3.new(i == 1 and -q[1] or q[1], q[2], q[3]) * M)
			e.part.CFrame = CFrame.new(v)
			e.a.Position, e.b.Position = Vector3.new(0, 0.07, 0), Vector3.new(0, -0.07, 0)
		end
		if s.rope then for k, q in s.rope.list do
			local at = s.p:at(q.bone).Position
			q.u.Position, q.v.Position = at, at + Vector3.new(k == 1 and -0.8 or k == 2 and 0.8 or 0, 13, 0)
		end end
		if s.trail then
			local q = TIP[d.who]
			local w = s.p:at(q[1])
			local t0, t1 = w * along(q[3], q[2] * 0.45 * M * (d.who == "airobo" and d.size or 1)), w * along(q[3], q[2] * M * (d.who == "airobo" and d.size or 1))
			Fx.edge(s.trail, t0, t1, c ~= nil and c.go and c.t < c.hit + 0.16 and c.t > c.hit - 0.24)
		end
		if c and c.go and not c.arc and d.heavy and c.t > c.hit - 0.10 then -- 金棒が風を割る、墨の大きな弧
			c.arc = true
			local down = c.m[1] == "slam"
			Fx.slash(CFrame.new(s.pos + Vector3.new(0, 1.35 * M, 0)) * CFrame.Angles(0, s.yaw, 0), down and 86 or c.m[1] == "sweep" and 6 or -8, down and 11 or 12, down and 4 or 3.4, y.hot, 0.34, c.m[1] ~= "sweep", y.ink, y.core, y.tex)
			local at, tilt = CFrame.new(s.pos + Vector3.new(0, 1.35 * M, 0)) * CFrame.Angles(0, s.yaw, 0), down and 80 or c.m[1] == "sweep" and 12 or -14
			task.delay(0.05, function() Fx.slash(at, tilt, down and 13 or 14, 2.2, y.core, 0.26, c.m[1] ~= "sweep", y.deep, y.hot) end) -- 二重の弧：墨のあとを、火が追う
			Fx.sound("swing_heavy", s.spot, 1, 0.66)
		end
		if d.tread and c and c.go and not c.arc and c.t > c.hit - (d.tread == "tread" and 0.16 or 0.02) then -- 轍：車輪が前へ転がり出る / 八握：岩の爪が前へ走る
			c.arc = true
			local to = cf * (Vector3.new(0, 1.1, -2.6) * M);
			TREAD[d.tread](Vector3.new(to.X, cf.Y + 0.1, to.Z), to, cf.LookVector, c.wide == true)
			Fx.sound("swing_heavy", s.spot, 0.7, 0.8)
			if mine then Fx.hit(c.wide and 1.5 or 1.0) end
		end
		if d.beast and c and c.go then maul(s, c, cf, y, mine) end
		if s.club then
			s.club.CFrame = CFrame.new(s.p:at("Weapon") * Vector3.new(0, 1.2 * M, 0))
			s.fire.Enabled = c ~= nil and c.go and c.t < c.hit + 0.3 and not a.off
			if a.thread and grip then pull(a.thread, grip, s.p:at("HandL").Position, c ~= nil and c.t < c.hit + 0.12, see, dt, a.t) end
		end
		tips(s, dt, see > 0.4 and 9 or 0)
		if s.hi then s.hi.step(dt) end
		if s.back then s.back += dt; if s.back > 0.16 then s.back = nil end end
		shade(s, s.back and see * (0.25 + 0.75 * s.back / 0.16) or see)
	end
	if a.boom then
		a.boom.t -= dt
		if a.boom.t <= 0 then -- 金棒が地を打つ
			local last = a.boom.last
			a.boom = nil
			local w = a.list[1].p:at("Weapon") * Vector3.new(0, 1.5 * M, 0)
			local g = Vector3.new(w.X, cf.Y + 0.1, w.Z)
			Fx.sound(last and "slam" or "club", w, last and 1 or 0.8, last and 0.85 or 0.95)
			Fx.dust(g, last and 2 or 1); Fx.rocks(g, last and 8 or 3, last and 1 or 0.6)
			if last then -- 締め：割れ目に沿って、火が走る
				Fx.ring(g, 13, 0.4)
				local f = cf.LookVector
				for i = 0, 4 do task.delay(0.05 + i * 0.075, function() Fx.geyser(g + f * i * 3.4 + cf.RightVector * (i % 2 * 1.4 - 0.7), 1.25 - i * 0.12, y.hot, y.deep) end) end
			else Fx.geyser(g, 0.6, y.hot, y.deep) end
			if mine then Fx.hit(last and 1.6 or 0.9) end
		end
	end
end
-- 奥義の止め。刀の妖怪が、巨きな姿で現れて一撃を下ろす。{ 動き, 当たる時刻, 大きさ, 当てる部位, その先 m, 立つ向き(度) }
local GIANT = {
	yakusoku = { "slam", 1.36, 2.3, "Weapon", 2.25, 180 }, mumei = { "slash3", 0.58, 3.3, "Weapon", 0.6, 180 }, shiranagashi = { "attack", 0.65, 3.0, "HandR", 0, 180 },
	uemura = { "leap", 0.94, 3.9, "Head", 0, 180 }, honeshigure = { "spin", 0.90, 2.8, "Hips", 0, 180, 7 }, tsujikaze = { "slash", 0.70, 2.7, "SickleR", 0.4, 249 },
	nureba = { "dive", 1.71, 4.0, "Head", 0, 180 }, yamaoroshi = { "dive", 0.98, 2.1, "Hips", 0, 180, 4 }, mizukagami = { "slam", 1.47, 1.9, "Hips", 0, 180, 7, who = "gama" }, yonaki = { "pounce", 1.25, 1.75, "Head", 0, 180 }, hataori = { "drop", 0.52, 1.9, "Hips", 0, 180, 5, who = "jorogumo" },
	hyoka = { "sweep", 1.47, 2.7, "HandR", 0, 180 },
	wadachi = { "ram", 1.55, 2.4, "Face", 0, 98 }, -- 朧車が、横ざまに轢いて駆け抜ける
	yatsuka = { "erupt", 0.74, 2.3, "Head", 0, 180 }, -- 地の底から跳ね上がって、のしかかる
	muen = { "slam", 1.25, 3.1, "HandR", 0, 180 }, -- 見上げるがしゃどくろが、両の手で叩き潰す
	kaeribi = { "slam", 1.42, 2.6, "HandR", 0, 180 }, -- 夜の海から海坊主が立ち、両の腕で叩き伏せる
	kumoi = { "naki", 1.70, 2.5, "HandR", 0, 180 }, -- 黒い雲の下に鵺がそびえ、両の拳と雷を落とす
	meigen = { "kami", 1.06, 1.15, "Head", 0, 180 }, -- 五本の線の向こうに夜鳴きがそびえ、大きな口でかみつく
	jusanya = { "uchi", 1.18, 1.7, "Head", 0, 180 }, -- 月の下に段数えが立ち、十三の段ごと叩きつける
	pc = { "slash", 1.81, 3.7, "Sword", 1.25, 180 }, -- 相手の向こうにそびえ、頭上から一刀
} :: { [string]: any }
-- 九尾の衣の大狐：主人公の背後から頭上を越えて跳びかかり、噛む。刀の妖怪とは向かい合わせに来る
local FOXY = { hot = Color3.fromRGB(120, 226, 240), core = Color3.fromRGB(226, 252, 255), ink = Color3.fromRGB(16, 44, 70), deep = Color3.fromRGB(40, 110, 190), motes = "foxfire" }
local KITSUNE = { who = "kitsune", idle = "idle", wake = { "idle", 0, 1 }, fill = { 120, 214, 236, 0.86 }, smoke = 3, alpha = 0.94, tips = 2.2 }
GIANT.kyubi = { "bite", 1.36, 7.0, "Jaw", 0, 0 }
GIANT.mukaebi = { "bite", 1.36, 8.0, "Jaw", 0, 0 }
local HIGITSUNE = { who = "kitsune", fire = true, idle = "idle", wake = { "idle", 0, 1 }, fill = { 255, 96, 52, 1 }, smoke = 3 }
function Spirit.giant(blade: string, y: any): any
	if blade == "kyubi" then
		if not RS.Models:FindFirstChild("kitsune") then return nil end
		y = FOXY
	end
	local g = GIANT[blade] or GIANT.mumei
	if blade == "mukaebi" and not RS.Models:FindFirstChild("kitsune") then return nil end
	local d = blade == "kyubi" and KITSUNE or blade == "mukaebi" and HIGITSUNE or KIND[blade] or KIND.mumei
	if g.who then d = { who = g.who, idle = "idle", wake = { "idle", 0, 1 }, fill = d.fill, smoke = 6 } end
	local s = make(d, 1, y, blade, g[3])
	local o = { alive = true, s = s, t = 0 }
	s.lamp.Range = 34
	s.p:update(0, CFrame.new(0, -400, 0))
	function o.stop() if o.alive then o.alive = false; drop({ list = { s } }) end end
	if blade == "kyubi" then o.rise = function(low: Vector3, yaw: number, left: number) Spirit.leap(o, low, yaw, left) end; return o end
	if blade == "mukaebi" then -- 夜に浮かぶ面を破って、画面の奥から相手へ跳びかかる。open: 面が割れる時
		function o.rise(low: Vector3, _: number, left: number, open: () -> ())
			local c = workspace.CurrentCamera.CFrame.LookVector
			Spirit.leap(o, low, math.atan2(c.X, c.Z), left, y, open)
		end
		return o
	end
	-- low: 相手の足元, yaw: 主人公のいる向き, left: 当たるまでの秒
	function o.rise(low: Vector3, yaw: number, left: number)
		local speed = math.min(1.5, g[2] / left)
		s.p:play(g[1], { from = g[2], restart = true, fade = 0 })
		s.p:update(0, CFrame.identity)
		local w = (s.p:at(g[4]) * along(d.who == "airobo", g[5] * M * g[3])) :: Vector3 -- 一撃が、ちょうど相手の上に落ちる所へ立つ
		local x, z = Rules.root(s.p.clip, g[2])
		local a = yaw + math.rad(g[6])
		local face = CFrame.Angles(0, a, 0) -- 立つ所から見て、相手は前（-z）にいる
		local base = CFrame.new(low - face:VectorToWorldSpace(flat(w) + Vector3.new(x, 0, z) * M * g[3])) * face
		s.p:play(g[1], { from = math.max(0, g[2] - left * speed), speed = speed, restart = true, fade = 0 })
		Fx.sound(blade == "yakusoku" and "roar" or "soul", low, 0.9, 0.72)
		task.spawn(function()
			local fired = false
			while o.alive and o.t < left + 1.0 do
				local dt = math.min(0.05, task.wait())
				if not o.alive then return end
				o.t += dt
				if o.t >= left and not fired then fired = true; s.p.freeze = 0.24; for _, e in s.smoke do e:Emit(24) end end
				local rx, rz = Rules.root(s.p.clip, s.p.time)
				local up = g[7] and g[7] * M * (1 - math.min(1, o.t / left) ^ 3) or -(1 - ease(o.t / 0.3)) * 0.8 * M
				local cf = base * CFrame.new(rx * M * g[3], up, rz * M * g[3])
				s.p:update(dt, cf)
				s.spot.CFrame, s.low.CFrame = CFrame.new(s.p:at("Hips").Position), CFrame.new(cf.Position + Vector3.new(0, 0.4, 0))
				for i, e in s.eyes do
					local q = d.eyes
					e.part.CFrame = CFrame.new(s.p:at("Head") * (Vector3.new(i == 1 and -q[1] or q[1], q[2], q[3]) * M * g[3]))
				end
				if s.trail then
					local q = TIP[d.who]
					local w_ = s.p:at(q[1])
					Fx.edge(s.trail, w_ * along(q[3], q[2] * 0.4 * M * g[3]), w_ * along(q[3], q[2] * M * g[3]), o.t > left - 0.3 and o.t < left + 0.1)
				end
				if s.club then s.club.CFrame, s.fire.Enabled = CFrame.new(s.p:at("Weapon") * Vector3.new(0, 1.2 * M * g[3], 0)), o.t < left + 0.2 end
				local see = ease(o.t / 0.22) * (1 - ease((o.t - left - 0.42) / 0.5))
				shade(s, see)
				if o.t > left + 0.42 and not s.gone then s.gone = true; Fx.motes(y.motes or "ember", s.spot.Position + Vector3.new(0, 4, 0), Vector3.yAxis, 5); Fx.sound("soul", s.spot, 0.6, 0.6) end
			end
			o.stop()
		end)
	end
	return o
end
-- 初日の出の結び：昇りきった陽を背に、獅子が黒い影となって現れ、天へ吠える。縁だけが金に燃える
function Spirit.dawn(q: any, low: Vector3, yaw: number, k: number)
	if not RS.Models:FindFirstChild("shishi") then return end
	local z = 4.6 * k
	local s = make({ who = "shishi", idle = "idle", wake = { "roar", 0.15, 1.12 }, fill = { 52, 16, 10, 0.34 }, smoke = 5 * k, alpha = 1 }, 1, q.y, "hatsuhi", z)
	s.glow.OutlineColor, s.lamp.Range = Color3.fromRGB(255, 214, 128), 30
	local face = CFrame.Angles(0, yaw, 0) -- 前（-z）が、相手の向こう
	local cf = CFrame.new(low + face:VectorToWorldSpace(Vector3.new(k > 1 and 5.5 * k or 1.1, 0, -8.2 * k) * M)) * face * CFrame.Angles(0, math.pi - 0.34, 0)
	local t, cried = 0, false
	task.spawn(function()
		while t < 2.75 and not q.off do
			local dt = math.min(0.05, task.wait())
			t += dt
			s.p:update(dt, cf)
			s.spot.CFrame, s.low.CFrame = CFrame.new(s.p:at("Chest").Position), CFrame.new(cf.Position + Vector3.new(0, 0.4, 0))
			shade(s, ease(t / 0.35) * (1 - ease((t - 2.05) / 0.6)))
			if t > 0.42 and not cried then -- 吠え声で、金の輪と火の粉が広がる
				cried = true
				Fx.sound("roar_shishi", nil, 0.85, 1)
				local h = s.p:at("Head").Position
				for i = 0, 2 do task.delay(i * 0.2, function() if not q.off then Fx.card(h, "ring", 9 * k, i * 40, Color3.fromRGB(255, 206, 116), 0.6, 4.5, 1.5) end end) end
				Fx.motes("ember", h, Vector3.yAxis, 6); Fx.dust(cf.Position, 2); Fx.shake = math.max(Fx.shake, 0.9); Fx.haptic(true)
			end
			if t > 2.05 and not s.gone then s.gone = true; Fx.motes("ember", s.spot.Position, Vector3.yAxis, 7); Fx.papers(cf.Position, 18) end
		end
		drop({ list = { s } })
	end)
end
-- 主人公の背後に立ち上がって吠え、身を沈め、頭上を越えて噛みつく。降り立って振り返り、尾の先から狐火にほどける
function Spirit.leap(o: any, low: Vector3, yaw: number, left: number, red: any?, open: (() -> ())?)
	local s, y, z = o.s, red or FOXY, red and GIANT.mukaebi[3] or GIANT.kyubi[3]
	local dust = y.motes or "ember"
	local hit, from = GIANT.kyubi[2], 0.42
	local rate = red and 1.75 or 1.12 -- 跳ぶ速さ
	local wait = math.max(0, left - (hit - from) / rate) -- 吠えている間
	local face = CFrame.Angles(0, yaw, 0) -- 前（-z）に、主人公と相手がいる
	s.p:play("bite", { from = hit, restart = true, fade = 0 }); s.p:update(0, CFrame.identity)
	local x, d = Rules.root(s.p.clip, hit)
	local goal = low - face:VectorToWorldSpace(flat(s.p:at("Jaw").Position) + Vector3.new(x, 0, d) * M * z)
	local start = low + face:VectorToWorldSpace(Vector3.new(0, 0, (red and 6.4 or 2.6 + 2.9) * M))
	if (goal - low):Dot(start - low) > (start - low).Magnitude ^ 2 * 0.8 then goal = start end
	s.p:play("howl", { from = 0.95, speed = 1.35, restart = true, fade = 0 })
	s.lamp.Range = 40
	if not red then Fx.sound("roar_kitsune", start, 1.2, 0.92) end
	Fx.hoop(start + Vector3.new(0, 0.3, 0), 2, 22, 0.9, 1.0, y.hot); Fx.motes(dust, start + Vector3.new(0, 3, 0), Vector3.yAxis, 5)
	task.spawn(function()
		local bit, sprung, landed = false, false, false
		while o.alive and o.t < left + 1.85 do
			local dt = math.min(0.05, task.wait())
			if not o.alive then return end
			o.t += dt
			if o.t >= wait and not sprung then sprung = true; if open then open(); Fx.sound("roar_kitsune", nil, 1.1, 0.8) end; s.p:play("bite", { from = from, speed = rate, restart = true, fade = 0.12 }) end
			if sprung and not o.off and s.p.time > 0.92 then o.off = true; Fx.dust(start, 2.4); Fx.sound("rustle", start, 1, 0.6); Fx.sound("swing_heavy", start, 0.9, 0.7) end
			if o.t >= left and not bit then
				bit = true
				s.p.freeze = 0.20
				local j = s.p:at("Jaw").Position
				Fx.card(j, "burst", 17, math.random(0, 360), y.hot, 0.26, 1.6, 3.4, true); Fx.motes(dust, j, Vector3.yAxis, 4); if red then Fx.geyser(low, 1.8, y.core, y.hot) end
			end
			if s.p.name == "bite" and s.p.time > 1.52 and not landed then landed = true; Fx.dust(goal, 2); Fx.sound("stamp", goal, 1, 0.6) end
			local u = sprung and math.clamp((s.p.time - 0.87) / (hit - 0.87), 0, 1) or 0
			local rx, rz = 0, 0
			if sprung then rx, rz = Rules.root(s.p.clip, s.p.time) end
			local base = CFrame.new(start:Lerp(goal, u * u * (3 - 2 * u))) * face
			local cf = base * CFrame.new(rx * M * z, 0, rz * M * z)
			s.p:update(dt, cf)
			s.spot.CFrame, s.low.CFrame = CFrame.new(s.p:at("Hips").Position), CFrame.new(cf.Position + Vector3.new(0, 0.4, 0))
			local gone = ease((o.t - left - 0.95) / 0.75)
			shade(s, (red and (sprung and ease((o.t - wait) / 0.14) or 0) or ease(o.t / 0.35)) * (1 - gone)) -- 火狐は、面が割れるまで見えない
			if s.hi then s.hi.step(dt, 2) end
			tips(s, dt, gone >= 1 and 0 or gone > 0 and 40 or 14)
			if gone > 0 then
				s.melt = (s.melt or 0) - dt
				if s.melt <= 0 then s.melt = 0.09; for _, n in { "Chest", "Hips", "Head" } do Fx.motes(dust, s.p:at(n).Position, Vector3.yAxis, 1.4) end end
				if not s.gone then s.gone = true; Fx.sound("soul", s.spot, 0.7, 0.75) end
			end
		end
		o.stop()
	end)
end
-- 九尾の衣の避け：いた所から小さな白狐が抜け出し、逆へ駆けて、狐火になって消える
local spare: any = nil
-- 衣ごとの、避けた時の技
function Spirit.slip(skin: string?, p: Vector3, dir: Vector3, puppet: any?)
	if skin == "kyubi" then Spirit.fox(p, dir) elseif skin == "guren" then Guren.ring(p, -dir) elseif skin == "kitsunebi" then Kitsunebi.slip(p, -dir, puppet) end
end
function Spirit.fox(p: Vector3, dir: Vector3)
	if not RS.Models:FindFirstChild("kitsune") then return end
	local v = flat(dir)
	if v.Magnitude < 0.1 then return end
	v = v.Unit
	local size = 1.45
	local s = spare or make({ who = "kitsune", idle = "run", wake = { "run", 0, 1 }, fill = { 120, 214, 236, 0.6 }, alpha = 0.62, tips = 0.35 }, 1, FOXY, "kyubi", size)
	spare = nil
	if not s.flame then s.flame = Aura.flame(); s.flame.Parent = s.spot; s.spot.Size = Vector3.new(0.8, 0.8, 2.4) end
	s.gone = false
	local pace = 8.8
	s.p:play("run", { from = 0.1, speed = pace / Puppet.load("kitsune", "run").speed / size, restart = true, fade = 0 })
	s.flame:Emit(9)
	local base = CFrame.lookAt(p, p + v)
	task.spawn(function()
		local t = 0
		while t < 0.62 do
			local dt = math.min(0.05, task.wait())
			t += dt
			local cf = base + v * pace * M * t
			local see = ease(t / 0.07) * (1 - ease((t - 0.34) / 0.26))
			s.p:update(dt, cf)
			s.spot.CFrame, s.low.CFrame = CFrame.lookAt(s.p:at("Hips").Position, s.p:at("Hips").Position + v), CFrame.new(cf.Position + Vector3.new(0, 0.3, 0))
			tips(s, dt, see > 0.3 and 12 or 0)
			if t > 0.30 and not s.gone then s.gone = true; s.flame:Emit(12) end
			shade(s, see)
		end
		shade(s, 0)
		s.p:update(0, CFrame.new(0, -400, 0))
		if spare then drop({ list = { s } }) else spare = s end
	end)
end
-- 水の影：もう一人の自分が水から立ち、sec 秒後に q を突いて、水へ戻る
function Spirit.echo(p: Vector3, q: Vector3, y: any, blade: string, clip: string, hot: number, sec: number)
	local v = flat(q - p)
	if v.Magnitude < 0.5 then v = Vector3.new(0, 0, -1) end
	local yaw = math.atan2(-v.X, -v.Z)
	local far = math.max(0, v.Magnitude - 1.9 * M)
	local s = make({ who = "hero", idle = "guard", wake = { clip, 0, 1 }, fill = { 70, 196, 184, 0.22 }, smoke = 1.6 }, 1, y, blade)
	local speed = math.max(0.4, hot / sec)
	s.p:play(clip, { from = 0, speed = speed, restart = true, fade = 0 })
	Fx.splash(p, 0.9); Fx.hoop(p + Vector3.new(0, 0.3, 0), 0.6, 6, 0.5, 0.3, y.hot)
	task.spawn(function()
		local t, out = 0, false
		while t < sec + 0.34 do
			local dt = math.min(0.05, task.wait())
			t += dt
			local u = ease((t - sec * 0.35) / (sec * 0.6))
			local at = p + v.Unit * far * u - Vector3.new(0, (1 - ease(t / 0.16)) * 0.7 * M, 0)
			s.p:update(dt, CFrame.new(at) * CFrame.Angles(0, yaw, 0))
			s.spot.CFrame, s.low.CFrame = CFrame.new(s.p:at("Hips").Position), CFrame.new(at + Vector3.new(0, 0.3, 0))
			if t > sec and not out then out = true; s.gone = true; Fx.splash(at, 1.1); Fx.motes("water", at + Vector3.new(0, 3, 0), v.Unit, 1.4) end
			shade(s, 0.9 * ease(t / 0.12) * (1 - ease((t - sec - 0.08) / 0.24)))
		end
		drop({ list = { s } })
	end)
end
-- 巨きな姿の間、控えの妖怪は溶けている
function Spirit.hide(key: any, sec: number?) Toro.hide(key, sec or 1.5); Shoji.hide(key, sec or 1.5); Ude.hide(key, sec or 1.5); Mukaebi.hide(key, sec or 1.5); local a = live[key]; if a then a.hid = sec or 1.5; a.hide = a.hid end end
function Spirit.list(key: any): any return live[key] and live[key].list end -- 検査用
function Spirit.drop(key: any) Toro.drop(key); Shoji.drop(key); Ude.drop(key); Mukaebi.drop(key); local a = live[key]; if a then drop(a); live[key] = nil end end
return Spirit
