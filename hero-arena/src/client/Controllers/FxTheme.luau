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

local function ramp(list: Ramp, k: number): Color3
	for i = 2, #list do
		if k <= list[i][1] then
			local a, b = list[i - 1], list[i]
			return a[2]:Lerp(b[2], (k - a[1]) / (b[1] - a[1]))
		end
	end
	return list[#list][2]
end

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
}
-- UI や からだの 光に つかう 代表の 色
Theme.MAIN = { flame = rgb(70, 180, 255), shadow = rgb(255, 36, 54), beast = rgb(196, 218, 255) } :: { [string]: Color3 }

local cur: { [thread]: string } = setmetatable({}, { __mode = "k" }) :: any

function Theme.now(): string?
	return cur[coroutine.running()]
end

-- その キャラが 進化アバターなら テーマの 名前
function Theme.of(model: Instance?): string?
	local m = model and model:FindFirstChild("Mutation")
	local job = m and m:GetAttribute("Evo") == true and m:GetAttribute("Job")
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

-- いまの テーマを ひきつぐ task
local function carry(fn: any): any
	local n = Theme.now()
	if not n or typeof(fn) ~= "function" then
		return fn
	end
	return function(...)
		cur[coroutine.running()] = n
		fn(...)
		-- task の コルーチンは つかいまわされる ことが あるので かならず けす
		cur[coroutine.running()] = nil :: any
	end
end
Theme.bind = carry
Theme.task = {
	delay = function(t: number, fn: any, ...: any): thread
		return task.delay(t, carry(fn), ...)
	end,
	spawn = function(fn: any, ...: any): thread
		return task.spawn(carry(fn), ...)
	end,
	defer = function(fn: any, ...: any): thread
		return task.defer(carry(fn), ...)
	end,
	wait = task.wait,
	cancel = task.cancel,
}

return Theme
