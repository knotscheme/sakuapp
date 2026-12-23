--!strict
-- 期間の イベント（日付だけで じどうで はじまって おわる。毎週・毎年）
--  * 週末：日本時間の 土・日は 試合・レイド・スライムの コインが 2倍
--  * お正月：1月1日〜3日は 1日1回 お年玉（ダイヤ）。ロビーも お正月の かざりに なる
local EventConfig = {}

EventConfig.Enabled = true -- false に すると 何も 出ない・コインも ふつう
EventConfig.WeekendMul = 2
EventConfig.NewYear = { From = 1, To = 3, Gift = 10, Notice = 26 } -- Notice＝12月の この日から「もうすぐ」を 見せる

EventConfig.clock = os.time :: () -> number -- テストで とめられる ように

local JST = 9 * 3600

local function date(t: number): any
	return os.date("!*t", math.floor(t) + JST)
end

function EventConfig.weekend(t: number): boolean
	local w = date(t).wday
	return EventConfig.Enabled and (w == 1 or w == 7)
end

function EventConfig.coinMul(t: number?): number
	return EventConfig.weekend(t or EventConfig.clock()) and EventConfig.WeekendMul or 1
end

-- お正月の 何日目か（1〜3）と 年。ちがう日は nil
function EventConfig.newYear(t: number): (number?, number)
	local d = date(t)
	local N = EventConfig.NewYear
	if EventConfig.Enabled and d.month == 1 and d.day >= N.From and d.day <= N.To then
		return d.day - N.From + 1, d.year
	end
	return nil, d.year
end

-- もうすぐ お正月：あと 何日（12月26日〜31日 だけ）
function EventConfig.soon(t: number): number?
	local d = date(t)
	if EventConfig.Enabled and d.month == 12 and d.day >= EventConfig.NewYear.Notice then
		return 32 - d.day
	end
	return nil
end

-- Y＝年、Got＝もらった 日（"1","2","3"）
function EventConfig.defaultState(): any
	return { Y = 0, Got = {} }
end

function EventConfig.migrate(raw: any): any
	local s = EventConfig.defaultState()
	if typeof(raw) ~= "table" or typeof(raw.Y) ~= "number" or raw.Y ~= raw.Y then
		return s
	end
	s.Y = math.floor(math.clamp(raw.Y, 0, 9999))
	if typeof(raw.Got) == "table" then
		for i = 1, EventConfig.NewYear.To do
			if raw.Got[tostring(i)] == true then
				s.Got[tostring(i)] = true
			end
		end
	end
	return s
end

function EventConfig.got(p: any, day: number, year: number): boolean
	local s = p.NewYear
	return typeof(s) == "table" and s.Y == year and s.Got[tostring(day)] == true
end

function EventConfig.canClaim(p: any, t: number): boolean
	local day, year = EventConfig.newYear(t)
	return day ~= nil and not EventConfig.got(p, day, year)
end

-- お年玉を もらう（サーバーだけ）
function EventConfig.claim(p: any, t: number): (number?, string?)
	local day, year = EventConfig.newYear(t)
	if not day then
		return nil, "NOT_OPEN"
	elseif EventConfig.got(p, day, year) then
		return nil, "CLAIMED"
	end
	if p.NewYear.Y ~= year then
		p.NewYear = { Y = year, Got = {} }
	end
	p.NewYear.Got[tostring(day)] = true
	p.Diamonds += EventConfig.NewYear.Gift
	return EventConfig.NewYear.Gift, nil
end

return EventConfig
