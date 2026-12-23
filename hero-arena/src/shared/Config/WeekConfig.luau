--!strict
-- 週間ランキング：日本時間の 月曜 0時に はじまり、日曜の おわりに しめきる
--  * ポイント … ほかの 人との 対戦で ふえた BP の 合計（NPC だけの 試合・下がった分は 数えない）
--  * おなじ 相手とは 1週間に SameFoe 試合まで（わざと 負けて もらう ズルを ふせぐ）
local WeekConfig = {}

export type Prize = { From: number, To: number, Dia: number, Crown: boolean? }

WeekConfig.Prizes = {
	{ From = 1, To = 1, Dia = 300, Crown = true },
	{ From = 2, To = 2, Dia = 150 },
	{ From = 3, To = 3, Dia = 80 },
	{ From = 4, To = 10, Dia = 20 },
} :: { Prize }
WeekConfig.Join = { Games = 5, Coins = 300 } -- 参加賞
WeekConfig.Full = 10 -- この 人数より すくない 週は ダイヤが 半分
WeekConfig.SameFoe = 10
WeekConfig.Top = 10 -- まどに ならべる 人数
WeekConfig.Grace = 300 -- しめきって から 順位が きまるまで（秒）

local DAY, JST = 86400, 9 * 3600

-- 週の 番号（1970-01-05 の 月曜が 0）
function WeekConfig.id(t: number): number
	return math.floor((math.floor((t + JST) / DAY) - 4) / 7)
end
-- その 週が おわる 時こく
function WeekConfig.ends(week: number): number
	return ((week + 1) * 7 + 4) * DAY - JST
end

function WeekConfig.dia(place: number?, people: number): number
	for _, p in WeekConfig.Prizes do
		if place and place >= p.From and place <= p.To then
			return people >= WeekConfig.Full and p.Dia or math.floor(p.Dia / 2)
		end
	end
	return 0
end

-- W＝週、Pts＝ポイント、Games＝試合の 数、Vs＝相手ごとの 数、Prev＝まだ わたして いない 前の 週、Crown＝王冠が 出る 週
function WeekConfig.defaultState(): any
	return { W = 0, Pts = 0, Games = 0, Vs = {}, Crown = 0 }
end

local function int(v: any, hi: number): number
	return typeof(v) == "number" and v == v and math.floor(math.clamp(v, 0, hi)) or 0
end

function WeekConfig.migrate(raw: any): any
	local s = WeekConfig.defaultState()
	if typeof(raw) ~= "table" then
		return s
	end
	s.W, s.Pts, s.Games, s.Crown = int(raw.W, 1e6), int(raw.Pts, 1e7), int(raw.Games, 1e5), int(raw.Crown, 1e6)
	if typeof(raw.Vs) == "table" then
		for k, n in raw.Vs do
			if typeof(k) == "string" and int(n, 1e4) > 0 then
				s.Vs[k] = int(n, 1e4)
			end
		end
	end
	local pv = raw.Prev
	if typeof(pv) == "table" and int(pv.W, 1e6) > 0 then
		s.Prev = { W = int(pv.W, 1e6), Pts = int(pv.Pts, 1e7), Games = int(pv.Games, 1e5) }
	end
	return s
end

-- 週が かわって いたら 前の 週を しまって 0 から
function WeekConfig.roll(p: any, t: number)
	local cur = WeekConfig.id(t)
	p.Week = p.Week or WeekConfig.defaultState()
	local s = p.Week
	if s.W == cur then
		return
	end
	if s.Games > 0 or s.Pts > 0 then
		s.Prev = { W = s.W, Pts = s.Pts, Games = s.Games }
	end
	s.W, s.Pts, s.Games, s.Vs = cur, 0, 0, {}
end

-- 試合 1回ぶん。foes＝相手の 人間の id（いなければ NPC だけ）。done＝さいごまで やった
function WeekConfig.add(p: any, t: number, bp: number, foes: { number }, done: boolean): number
	WeekConfig.roll(p, t)
	local s = p.Week
	if done then
		s.Games += 1
	end
	local fresh = false
	for _, id in foes do
		local k = tostring(id)
		local n = s.Vs[k] or 0
		if n < WeekConfig.SameFoe then
			fresh = true
		end
		s.Vs[k] = n + 1
	end
	local got = fresh and math.max(0, bp) or 0
	s.Pts += got
	return got
end

function WeekConfig.crown(p: any, t: number): boolean
	return p.Week ~= nil and p.Week.Crown == WeekConfig.id(t)
end

return WeekConfig
