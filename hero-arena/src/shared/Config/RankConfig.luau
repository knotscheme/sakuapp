--!strict
-- ランク戦：シーズン（毎月）ごとに BP（バトルポイント）を ためて ランクを 上げる
local RankConfig = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

export type Tier = { Id: string, Name: string, Min: number, Color: Color3, Reward: number }

-- Reward：シーズンが おわったとき、その ランクに いた人が もらう コイン
RankConfig.Tiers = {
	{ Id = "bronze", Name = "ブロンズ", Min = 0, Color = rgb(205, 130, 70), Reward = 50 },
	{ Id = "silver", Name = "シルバー", Min = 150, Color = rgb(200, 210, 225), Reward = 100 },
	{ Id = "gold", Name = "ゴールド", Min = 400, Color = rgb(255, 205, 50), Reward = 200 },
	{ Id = "platinum", Name = "プラチナ", Min = 800, Color = rgb(120, 230, 220), Reward = 350 },
	{ Id = "diamond", Name = "サファイア", Min = 1400, Color = rgb(120, 170, 255), Reward = 500 },
	{ Id = "master", Name = "マスター", Min = 2200, Color = rgb(230, 90, 255), Reward = 800 },
} :: { Tier }

-- 1試合の BP（順位・KO）。NPC だけの 試合は 半分（下がる分は そのまま）
RankConfig.Place = { 30, 15, 5, -5 }
RankConfig.KO = 2
RankConfig.BotOnlyRate = 0.5
RankConfig.Top = 10 -- ランキングに ならべる 人数

function RankConfig.tierIndex(bp: number): number
	local idx = 1
	for i, t in RankConfig.Tiers do
		if bp >= t.Min then
			idx = i
		end
	end
	return idx
end

function RankConfig.tier(bp: number): Tier
	return RankConfig.Tiers[RankConfig.tierIndex(bp)]
end

-- シーズン番号（UTC の 年×100＋月）。例：202612
function RankConfig.seasonId(t: number): number
	local d = os.date("!*t", t) :: any
	return d.year * 100 + d.month
end

-- 今の シーズンが おわる 時こく（次の 月の 1日 0時 UTC）
function RankConfig.seasonEnds(t: number): number
	local d = os.date("!*t", t) :: any
	local y, m = d.year, d.month + 1
	if m > 12 then
		y += 1
		m = 1
	end
	-- os.time は ローカル時間で 読むので、UTC との ずれを なおす
	local localGuess = os.time({ year = y, month = m, day = 1, hour = 0, min = 0, sec = 0 })
	local off = os.time(os.date("*t", localGuess) :: any) - os.time(os.date("!*t", localGuess) :: any)
	return localGuess + off
end

-- 1試合で ふえる／へる BP
function RankConfig.points(place: number, kos: number, botOnly: boolean): number
	local p = (RankConfig.Place[place] or RankConfig.Place[#RankConfig.Place]) + RankConfig.KO * math.max(0, kos)
	if botOnly and p > 0 then
		p = math.floor(p * RankConfig.BotOnlyRate + 0.5)
	end
	return p
end

function RankConfig.defaultState(t: number?)
	return { Season = RankConfig.seasonId(t or os.time()), BP = 0, Best = 0 }
end

function RankConfig.migrate(raw: any, t: number?)
	local s = RankConfig.defaultState(t)
	if typeof(raw) ~= "table" then
		return s
	end
	if typeof(raw.Season) == "number" then
		s.Season = math.floor(raw.Season)
	end
	if typeof(raw.BP) == "number" and raw.BP == raw.BP then
		s.BP = math.clamp(math.floor(raw.BP), 0, 1e7)
	end
	if typeof(raw.Best) == "number" and raw.Best == raw.Best then
		s.Best = math.clamp(math.floor(raw.Best), 0, #RankConfig.Tiers)
	end
	return s
end

return RankConfig
