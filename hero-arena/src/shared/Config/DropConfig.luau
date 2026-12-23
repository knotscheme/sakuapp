--!strict
-- ロビーに おちる コイン・ダイヤ（管理者の イベント）。数と 1日の 上限
local DropConfig = {}

-- Value＝1まいの 数、Life＝おちてから きえるまで（秒）、Cap＝1人 1日の 上限、Base・Per・Max＝雨の まい数（ぜんたい・1人ふえるごと・さいだい）
DropConfig.Kinds = {
	hit = { Item = "coin", Value = 5, Life = 10, Cap = 200 }, -- 管理者に 攻撃を 当てた
	coin = { Item = "coin", Value = 10, Life = 12, Cap = 500, Base = 40, Per = 12, Max = 110 }, -- コインの 雨
	dia = { Item = "dia", Value = 1, Life = 12, Cap = 30, Base = 20, Per = 5, Max = 60 }, -- ダイヤの 雨
} :: { [string]: any }
DropConfig.RainTime = 22 -- 雨が ふる 長さ（秒）
DropConfig.ClubTime = 34 -- クラブタイム（雨の あいだと そのあと すこし。秒）
DropConfig.RainWait = 60 -- つぎの 雨まで（秒）
DropConfig.Wide = 75 -- ふる はば（まん中から）
DropConfig.HitEvery = 0.35 -- 攻撃で おちる 間かく（秒）
DropConfig.Reach = { X = 3.4, Y = 5 } -- ひろえる きょり

local function day(t: number): number
	return math.floor((t + 9 * 3600) / 86400) -- 日本時間で 日が かわる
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
