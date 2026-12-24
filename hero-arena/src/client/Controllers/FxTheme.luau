--!strict
-- 進化アバターの 色：おなじ わざの 部品を つかいながら、色だけ べつの 世界に かえる。
-- 「いま だれの わざを 出しているか」を コルーチンごとに おぼえ、task.delay / spawn にも ひきつぐ。
local Theme = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
type Ramp = { { any } } -- { { 明るさ 0〜1, 色 }, … }

local BLUE: Ramp = { { 0, rgb(4, 8, 30) }, { 0.2, rgb(14, 34, 120) }, { 0.36, rgb(28, 84, 255) }, { 0.6, rgb(60, 165, 255) }, { 0.8, rgb(130, 225, 255) }, { 1, rgb(240, 252, 255) } }
local BLOOD: Ramp = { { 0, rgb(6, 0, 2) }, { 0.12, rgb(40, 3, 9) }, { 0.3, rgb(170, 10, 26) }, { 0.45, rgb(255, 30, 48) }, { 0.7, rgb(255, 96, 84) }, { 1, rgb(255, 236, 224) } }
local SILVER: Ramp = { { 0, rgb(8, 12, 28) }, { 0.2, rgb(30, 42, 84) }, { 0.45, rgb(104, 140, 220) }, { 0.75, rgb(186, 212, 255) }, { 1, rgb(248, 252, 255) } }
local GOLD: Ramp = { { 0, rgb(30, 16, 4) }, { 0.3, rgb(170, 104, 20) }, { 0.55, rgb(255, 190, 60) }, { 1, rgb(255, 246, 210) } }

local GRAVITY: Ramp = { { 0, rgb(6, 2, 14) }, { 0.15, rgb(44, 12, 92) }, { 0.32, rgb(128, 44, 236) }, { 0.55, rgb(186, 104, 255) }, { 0.8, rgb(224, 186, 255) }, { 1, rgb(250, 244, 255) } }
local TEAL: Ramp = { { 0, rgb(2, 20, 24) }, { 0.25, rgb(10, 88, 92) }, { 0.5, rgb(34, 190, 178) }, { 0.7, rgb(126, 240, 220) }, { 1, rgb(236, 255, 250) } }
local MOON: Ramp = { { 0, rgb(18, 30, 60) }, { 0.3, rgb(96, 140, 214) }, { 0.6, rgb(186, 220, 255) }, { 1, rgb(250, 253, 255) } }
local BIRCH: Ramp = { { 0, rgb(60, 58, 54) }, { 0.3, rgb(176, 170, 158) }, { 0.6, rgb(234, 229, 216) }, { 1, rgb(255, 255, 250) } }
local MAGMA: Ramp = { { 0, rgb(10, 8, 8) }, { 0.4, rgb(48, 34, 32) }, { 0.5, rgb(150, 34, 8) }, { 0.62, rgb(255, 86, 18) }, { 0.82, rgb(255, 178, 58) }, { 1, rgb(255, 244, 206) } }
local GLACIER: Ramp = { { 0, rgb(4, 10, 40) }, { 0.35, rgb(20, 58, 180) }, { 0.6, rgb(48, 124, 250) }, { 0.8, rgb(122, 200, 255) }, { 1, rgb(240, 251, 255) } }
local RAIJIN: Ramp = { { 0, rgb(12, 4, 32) }, { 0.3, rgb(74, 22, 180) }, { 0.6, rgb(142, 62, 255) }, { 0.82, rgb(200, 150, 255) }, { 1, rgb(252, 246, 255) } }
local EMERALD: Ramp = { { 0, rgb(2, 26, 14) }, { 0.3, rgb(7, 84, 44) }, { 0.5, rgb(13, 124, 66) }, { 0.68, rgb(24, 178, 98) }, { 0.85, rgb(110, 236, 168) }, { 1, rgb(230, 255, 240) } }
local STORM: Ramp = { { 0, rgb(6, 10, 32) }, { 0.35, rgb(30, 54, 140) }, { 0.6, rgb(70, 126, 236) }, { 0.8, rgb(168, 206, 255) }, { 1, rgb(246, 250, 255) } }
local NOVA: Ramp = { { 0, rgb(4, 4, 12) }, { 0.16, rgb(26, 20, 52) }, { 0.3, rgb(140, 78, 18) }, { 0.5, rgb(255, 182, 52) }, { 0.75, rgb(255, 226, 144) }, { 1, rgb(255, 255, 246) } }

local CROWN: Ramp = { { 0, rgb(34, 18, 6) }, { 0.3, rgb(150, 86, 20) }, { 0.55, rgb(250, 178, 56) }, { 0.8, rgb(255, 226, 140) }, { 1, rgb(255, 252, 236) } }
local SCARLET: Ramp = { { 0, rgb(40, 4, 6) }, { 0.35, rgb(190, 20, 24) }, { 0.65, rgb(255, 60, 40) }, { 1, rgb(255, 214, 190) } }
local SKYBLUE: Ramp = { { 0, rgb(6, 18, 50) }, { 0.4, rgb(30, 110, 220) }, { 0.7, rgb(90, 220, 255) }, { 1, rgb(240, 253, 255) } }

-- 緋色のロックスター・白夜の女王蝶・黒曜の鏡姫
local ROCK: Ramp = { { 0, rgb(40, 4, 6) }, { 0.35, rgb(200, 24, 26) }, { 0.6, rgb(255, 84, 36) }, { 0.8, rgb(255, 196, 90) }, { 1, rgb(255, 248, 228) } }
local AURORA: Ramp = { { 0, rgb(20, 60, 96) }, { 0.35, rgb(60, 186, 196) }, { 0.6, rgb(120, 240, 224) }, { 0.8, rgb(204, 244, 255) }, { 1, rgb(255, 255, 255) } }
local PEARL: Ramp = { { 0, rgb(50, 40, 110) }, { 0.35, rgb(150, 130, 240) }, { 0.6, rgb(214, 196, 255) }, { 1, rgb(255, 255, 255) } }

local function ramp(list: Ramp, k: number): Color3
	for i = 2, #list do
		if k <= list[i][1] then
			local a, b = list[i - 1], list[i]
			return a[2]:Lerp(b[2], (k - a[1]) / (b[1] - a[1]))
		end
	end
	return list[#list][2]
end

local MOONLIGHT: Ramp = { { 0, rgb(4, 8, 24) }, { 0.2, rgb(14, 30, 92) }, { 0.38, rgb(76, 138, 236) }, { 0.6, rgb(150, 212, 255) }, { 1, rgb(246, 252, 255) } }
local BLACKGOLD: Ramp = { { 0, rgb(8, 6, 5) }, { 0.2, rgb(54, 32, 6) }, { 0.4, rgb(214, 138, 24) }, { 0.65, rgb(255, 206, 84) }, { 1, rgb(255, 251, 230) } }

-- ひよこさん：羽の 黄色・くちばしの オレンジ・水の 青
local CHICK: Ramp = { { 0, rgb(150, 70, 10) }, { 0.35, rgb(255, 150, 40) }, { 0.65, rgb(255, 216, 84) }, { 1, rgb(255, 252, 232) } }
local WATER: Ramp = { { 0, rgb(30, 90, 200) }, { 0.4, rgb(70, 170, 245) }, { 0.7, rgb(140, 220, 255) }, { 1, rgb(245, 253, 255) } }

-- おにぎり：こんがり しょうゆ色 → ごはんの 白。赤は うめぼし
local TOAST: Ramp = { { 0, rgb(80, 40, 14) }, { 0.35, rgb(206, 124, 44) }, { 0.65, rgb(255, 206, 122) }, { 1, rgb(255, 250, 236) } }
local PLUM: Ramp = { { 0, rgb(90, 8, 16) }, { 0.4, rgb(224, 48, 58) }, { 0.7, rgb(255, 128, 116) }, { 1, rgb(255, 238, 230) } }

-- 女王蜂：蜜の 金 ／ 歌姫：夜空の 青と 月の 白、星だけ 金
local HONEY: Ramp = { { 0, rgb(40, 20, 4) }, { 0.25, rgb(160, 84, 8) }, { 0.5, rgb(255, 166, 30) }, { 0.75, rgb(255, 212, 92) }, { 1, rgb(255, 250, 226) } }
local STARRY: Ramp = { { 0, rgb(8, 12, 40) }, { 0.25, rgb(34, 58, 150) }, { 0.45, rgb(96, 146, 246) }, { 0.7, rgb(176, 212, 255) }, { 1, rgb(250, 252, 255) } }
local STARGOLD: Ramp = { { 0, rgb(60, 44, 20) }, { 0.4, rgb(236, 178, 70) }, { 0.7, rgb(255, 224, 138) }, { 1, rgb(255, 250, 232) } }

local MAP: { [string]: (number, number) -> Color3 } = {
	flame = function(_h, k)
		return ramp(BLUE, k)
	end,
	shadow = function(_h, k)
		return ramp(BLOOD, k)
	end,
	beast = function(h, k)
		return ramp(if h > 0.4 and h < 0.7 then SILVER else GOLD, k)
	end,
	-- 赤い極 → むらさき、青い極 → 金
	magnet = function(h, k)
		return ramp(if h > 0.08 and h < 0.7 then GOLD else GRAVITY, k)
	end,
	-- 葉 → 青緑、花 → 月の 白、木 → 白木
	plant = function(h, k)
		return ramp(if h > 0.17 and h < 0.7 then TEAL elseif h > 0.02 and h <= 0.17 then BIRCH else MOON, k)
	end,
	rock = function(_h, k)
		return ramp(MAGMA, k)
	end,
	-- 緑は オーロラ。のこす
	ice = function(h, k)
		return ramp(if h > 0.3 and h < 0.47 then TEAL else GLACIER, k)
	end,
	volt = function(_h, k)
		return ramp(RAIJIN, k)
	end,
	-- 緑 → エメラルド、ほかは 金
	slime = function(h, k)
		return ramp(if h > 0.18 and h < 0.55 then EMERALD else GOLD, k)
	end,
	wind = function(_h, k)
		return ramp(STORM, k)
	end,
	galaxy = function(_h, k)
		return ramp(NOVA, k)
	end,
	-- 月影の忍（シーズン）：青白い 月の光／黒金
	moon = function(_h, k)
		return ramp(MOONLIGHT, k)
	end,
	moong = function(_h, k)
		return ramp(BLACKGOLD, k)
	end,
	onigiri = function(h, k)
		return ramp(if h < 0.03 or h > 0.94 then PLUM else TOAST, k)
	end,
	duck = function(h, k)
		return ramp(if h > 0.4 and h < 0.75 then WATER else CHICK, k)
	end,
	-- 時の皇帝：水色と 金が いれかわる
	chrono = function(h, k)
		return ramp(if h > 0.4 and h < 0.72 then CROWN else SKYBLUE, k)
	end,
	-- 黄金の鬼神：赤い 炎 → 金、金の ふち → 紅
	oni = function(h, k)
		return ramp(if h > 0.085 and h < 0.6 then SCARLET else CROWN, k)
	end,
	melody = function(h, k)
		return ramp(if h > 0.085 and h < 0.56 then CROWN else ROCK, k)
	end,
	papillon = function(h, k)
		return ramp(if h > 0.73 and h < 0.765 then PEARL else AURORA, k)
	end,
	mirror = function(_h, k)
		return ramp(BLACKGOLD, k)
	end,
	bee = function(_h, k)
		return ramp(HONEY, k)
	end,
	-- 聖女：色ガラス。もとの 色みを のこして すんだ 色に
	glass = function(h, k)
		return Color3.fromHSV(h, if k > 0.8 then 0.4 else 0.68, math.clamp(k * 1.7, 0.2, 1))
	end,
	diva = function(h, k)
		return ramp(if h > 0.05 and h < 0.2 then STARGOLD else STARRY, k)
	end,
}
-- UI や からだの 光に つかう 代表の 色
Theme.MAIN = { bee = rgb(255, 190, 60), glass = rgb(120, 214, 255), diva = rgb(170, 206, 255), melody = rgb(255, 84, 50), papillon = rgb(140, 240, 226), mirror = rgb(255, 206, 84), onigiri = rgb(255, 214, 140), duck = rgb(255, 214, 80), moon = rgb(150, 214, 255), moong = rgb(255, 200, 70), flame = rgb(70, 180, 255), shadow = rgb(255, 36, 54), beast = rgb(196, 218, 255), magnet = rgb(184, 100, 255), plant = rgb(110, 240, 218), rock = rgb(255, 96, 28), ice = rgb(96, 170, 255), volt = rgb(170, 100, 255), slime = rgb(30, 190, 106), wind = rgb(110, 160, 255), galaxy = rgb(255, 214, 110), chrono = rgb(255, 224, 140), oni = rgb(255, 190, 60) } :: { [string]: Color3 }

local cur: { [thread]: string } = setmetatable({}, { __mode = "k" }) :: any

function Theme.now(): string?
	return cur[coroutine.running()]
end

-- 月影の忍（通常・黒金）の わざの 中か
function Theme.moon(): boolean
	local n = Theme.now()
	return n == "moon" or n == "moong"
end

-- その キャラが 進化アバターなら テーマの 名前
function Theme.of(model: Instance?): string?
	local m = model and model:FindFirstChild("Mutation")
	local job = m and (m:GetAttribute("Fx") or m:GetAttribute("Evo") == true and (m:GetAttribute("Skin") or m:GetAttribute("Job")))
	return if typeof(job) == "string" and MAP[job] then job else nil
end

local memo: { [string]: { [string]: Color3 } } = {}
function Theme.map(name: string, c: Color3): Color3
	local h, s, v = c:ToHSV()
	if s < 0.18 or v < 0.02 or (s < 0.32 and v < 0.4) then
		return c -- 白・灰色・けむりは そのまま
	end
	local box = memo[name]
	if not box then
		box = {}
		memo[name] = box
	end
	local key = c:ToHex()
	local got = box[key]
	if not got then
		got = MAP[name](h, 0.3 * c.R + 0.5 * c.G + 0.2 * c.B)
		box[key] = got
	end
	return got
end
function Theme.col(c: Color3): Color3
	local n = Theme.now()
	return if n then Theme.map(n, c) else c
end
function Theme.seq(s: ColorSequence): ColorSequence
	local n = Theme.now()
	if not n then
		return s
	end
	local out = {}
	for i, k in s.Keypoints do
		out[i] = ColorSequenceKeypoint.new(k.Time, Theme.map(n, k.Value))
	end
	return ColorSequence.new(out)
end

-- name の 色で fn を よぶ（おわったら もどす。まちがいが 出ても もどす）
function Theme.with(name: string?, fn: (...any) -> ...any, ...: any): ...any
	local co = coroutine.running()
	local old = cur[co]
	if old == name then
		return fn(...)
	end
	cur[co] = name :: any
	local r = table.pack(pcall(fn, ...))
	cur[co] = old :: any
	if not r[1] then
		error(r[2], 0)
	end
	return table.unpack(r, 2, r.n)
end

-- スロー：わざの 演出を まるごと k 倍 ゆっくり（task・Tween・時計・つぶが そろって おそく なる）
local slow: { [thread]: number } = setmetatable({}, { __mode = "k" }) :: any
Theme.real = os.clock
function Theme.scale(): number
	return slow[coroutine.running()] or 1
end
function Theme.timed(k: number, fn: (...any) -> ...any, ...: any): ...any
	local co = coroutine.running()
	local old = slow[co]
	slow[co] = k
	local r = table.pack(pcall(fn, ...))
	slow[co] = old :: any
	if not r[1] then
		error(r[2], 0)
	end
	return table.unpack(r, 2, r.n)
end
-- エフェクトの 中では os / TweenInfo の かわりに これを つかう
Theme.os = {
	clock = function(): number
		return os.clock() / Theme.scale()
	end,
}
Theme.TweenInfo = {
	new = function(t: number?, s: any, d: any, n: number?, rev: boolean?, wait_: number?): TweenInfo
		local k = Theme.scale()
		return TweenInfo.new((t or 1) * k, s or Enum.EasingStyle.Quad, d or Enum.EasingDirection.Out, n or 0, rev or false, (wait_ or 0) * k)
	end,
}

-- 奥ゆき：大きな エフェクトは たたかう 人の うしろへ（カメラから 見た 奥。横でも 3Dカメラでも 見た目の いちは ずれない）
-- 手足に ついた 光の おびと、当たった しゅんかんの 小さな ほしだけが 前に のこる
Theme.DEPTH = 4.5
function Theme.back(d: number?): Vector3
	local cam = workspace.CurrentCamera
	local l = cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1)
	local flat = Vector3.new(l.X, 0, l.Z)
	flat = if flat.Magnitude > 0.2 then flat.Unit else Vector3.new(0, 0, -1)
	return flat * (d or Theme.DEPTH)
end

-- 持ちぬし：その わざで 出した 部品を おぼえる（つぎの わざを 出したら 前のを はやく けす）
type Own = { BasePart }
local own: { [thread]: Own } = setmetatable({}, { __mode = "k" }) :: any
function Theme.keep(p: BasePart)
	local o = own[coroutine.running()]
	if o then
		table.insert(o, p)
	end
end
function Theme.owned(list: Own, fn: (...any) -> ...any, ...: any): ...any
	local co = coroutine.running()
	local old = own[co]
	own[co] = list
	local r = table.pack(pcall(fn, ...))
	own[co] = old :: any
	if not r[1] then
		error(r[2], 0)
	end
	return table.unpack(r, 2, r.n)
end
function Theme.soften(list: Own)
	for _, p in list do
		if p.Parent and p.Transparency < 0.98 then
			game:GetService("TweenService"):Create(p, TweenInfo.new(0.16), { Transparency = 1 }):Play()
		end
	end
	table.clear(list)
end

-- いまの テーマと スローを ひきつぐ task
local function carry(fn: any): any
	local n = Theme.now()
	local k = Theme.scale()
	local o = own[coroutine.running()]
	if (not n and k == 1 and not o) or typeof(fn) ~= "function" then
		return fn
	end
	return function(...)
		local co = coroutine.running()
		cur[co] = n :: any
		slow[co] = if k ~= 1 then k else nil :: any
		own[co] = o
		fn(...)
		-- task の コルーチンは つかいまわされる ことが あるので かならず けす
		cur[co] = nil :: any
		slow[co] = nil :: any
		own[co] = nil :: any
	end
end
Theme.bind = carry
Theme.task = {
	delay = function(t: number, fn: any, ...: any): thread
		return task.delay(t * Theme.scale(), carry(fn), ...)
	end,
	spawn = function(fn: any, ...: any): thread
		return task.spawn(carry(fn), ...)
	end,
	defer = function(fn: any, ...: any): thread
		return task.defer(carry(fn), ...)
	end,
	wait = function(t: number?): number
		local k = Theme.scale()
		return task.wait((t or 0) * k) / k
	end,
	cancel = task.cancel,
}

return Theme
