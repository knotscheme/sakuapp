--!strict
-- ロビーに おちる コイン・ダイヤ（管理者の イベント）。数と 1日の 上限
local DropConfig = {}

-- Value＝1まいの 数、Life＝おちてから きえるまで（秒）、Cap＝1人 1日の 上限、Base・Per・Max＝雨の まい数（ぜんたい・1人ふえるごと・さいだい）
DropConfig.Kinds = {
	hit = { Item = "coin", Value = 5, Life = 10, Cap = 200 }, -- 管理者に 攻撃を 当てた
	coin = { Item = "coin", Value = 10, Life = 12, Cap = 500, Base = 40, Per = 12, Max = 110 }, -- コインの 雨
	dia = { Item = "dia", Value = 1, Life = 12, Cap = 30, Base = 20, Per = 5, Max = 60 }, -- ダイヤの 雨
} :: { [string]: any }
DropConfig.RainTime = 30 -- 雨が ふる 長さ（秒）。まい数は この 長さの ぶん
DropConfig.Times = { 15, 30, 60, 120 } -- 管理者が えらべる 長さ（秒）
DropConfig.ClubTail = 10 -- 雨の あとも クラブタイムが つづく 時間（秒）
DropConfig.RainWait = 25 -- 雨が おわって から つぎの 雨まで（秒）
-- 毎週の 雨（日本時間）。Day … 0＝日 〜 5＝金 6＝土。Every 秒ごとに コインと ダイヤが 交互
DropConfig.Weekly = { { Day = 5, From = 23, To = 24 }, { Day = 6, From = 9, To = 11 }, { Day = 6, From = 23, To = 24 } }
DropConfig.Every = 300
DropConfig.Soon = 600 -- はじまる 何秒 前から カウントを 出すか
DropConfig.OwnCost = 30 -- じぶんで コインの 雨を ふらせる（ダイヤ）
DropConfig.Wide = 75 -- ふる はば（まん中から）
DropConfig.HitEvery = 0.35 -- 攻撃で おちる 間かく（秒）
DropConfig.Reach = { X = 3.4, Y = 5 } -- ひろえる きょり

local function day(t: number): number
	return math.floor((t + 9 * 3600) / 86400) -- 日本時間で 日が かわる
end

-- きょう もう ひろった 数
function DropConfig.today(drop: any, kind: string, t: number): number
	return typeof(drop) == "table" and drop.Day == day(t) and drop[kind] or 0
end

function DropConfig.day(t: number): number
	return day(t)
end

-- えらべる 長さ だけ
function DropConfig.secs(v: any): number
	local n = tonumber(v)
	return n and table.find(DropConfig.Times, n) and n or DropConfig.RainTime
end

-- 毎週の 雨。いまの 回（kind, はじまった 時こく）と つぎの 回（kind, 時こく）。なければ nil
function DropConfig.weekly(t: number): (string?, number?, string?, number?)
	local d = day(t)
	local zero = d * 86400 - 9 * 3600
	local wd = (d + 4) % 7
	for _, w in DropConfig.Weekly do
		if w.Day == wd then
			local a, z = zero + w.From * 3600, zero + w.To * 3600
			if t >= a - DropConfig.Soon and t < a then
				return nil, nil, "coin", a
			elseif t >= a and t < z then
				local i = math.floor((t - a) / DropConfig.Every)
				local at = a + i * DropConfig.Every
				local nx = at + DropConfig.Every
				local k, k2 = i % 2 == 0 and "coin" or "dia", i % 2 == 0 and "dia" or "coin"
				if nx < z then
					return k, at, k2, nx
				end
				return k, at, nil, nil
			end
		end
	end
	return nil, nil, nil, nil
end

-- じぶんの 雨を ふらせて いいか。ends＝いまの 雨が おわる 時こく（ふって いる・おわった ばかり・もうすぐ 毎週の 雨 なら だめ）
function DropConfig.ownOk(t: number, ends: number): boolean
	if t < ends + DropConfig.RainWait then
		return false
	end
	local _, _, _, nx = DropConfig.weekly(t)
	return not (nx and nx - t < DropConfig.RainTime + DropConfig.RainWait)
end

function DropConfig.migrate(raw: any): any
	local s: any = { Day = 0 }
	for k in DropConfig.Kinds do
		s[k] = 0
	end
	if typeof(raw) == "table" then
		for k in s do
			local v = raw[k]
			if typeof(v) == "number" and v == v then
				s[k] = math.floor(math.clamp(v, 0, 1e6))
			end
		end
	end
	return s
end

-- ひろう。もらえた 数（上限なら 0）
function DropConfig.take(p: any, kind: string, t: number): number
	local K = DropConfig.Kinds[kind]
	if not p.Drop or p.Drop.Day ~= day(t) then
		p.Drop = DropConfig.migrate(nil)
		p.Drop.Day = day(t)
	end
	local n = math.min(K.Value, K.Cap - p.Drop[kind])
	if n <= 0 then
		return 0
	end
	p.Drop[kind] += n
	if K.Item == "dia" then
		p.Diamonds += n
	else
		p.Coins += n
	end
	return n
end

return DropConfig
