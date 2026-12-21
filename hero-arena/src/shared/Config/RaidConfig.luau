--!strict
-- 日替わりレイド：みんなで 巨大ボスを たおす（きょうりょく）
--  * ボスは 毎日 かわる（日本時間 0時）
--  * ほうびは コインと レイドメダル（メダルは レイド限定オーラと こうかん）
--  * Robux で つよくは ならない
local GachaConfig = require(script.Parent:WaitForChild("GachaConfig"))

local RaidConfig = {}

export type Boss = {
	Id: string,
	Name: string,
	Sub: string,
	Job: string, -- 見た目の もとに なる ミュータント
	Stage: string,
	Hp: number, -- ひとりの とき
	HpPerHuman: number, -- ふえる プレイヤー 1人ごと
	Scale: number,
	Weight: number, -- おもさ（ふつうは 100。大きいほど とびにくい）
	Speed: number,
	Gimmick: string,
	Attacks: { string },
	Cooldown: number,
	Enrage: number?, -- HP が この わりあいを きると ぼうそう
	Color: Color3,
	Tint: Color3?,
}

RaidConfig.Bosses = {
	{
		Id = "gigarock",
		Name = "ギガ・ロック",
		Sub = "いわの 王",
		Job = "rock",
		Stage = "mine",
		Hp = 520,
		HpPerHuman = 230,
		Scale = 2,
		Weight = 420,
		Speed = 7,
		Gimmick = "空から いわが ふってくる！ 赤い まるから にげよう",
		Attacks = { "swipe", "slam", "rockrain", "wave" },
		Cooldown = 2.5,
		Color = Color3.fromRGB(230, 150, 70),
	},
	{
		Id = "gigaice",
		Name = "ギガ・アイス",
		Sub = "こおりの 女王",
		Job = "ice",
		Stage = "roof",
		Hp = 480,
		HpPerHuman = 220,
		Scale = 2,
		Weight = 420,
		Speed = 8,
		Gimmick = "足もとから こおりの トゲ！ 赤い 地面から はなれよう",
		Attacks = { "swipe", "icespike", "breath", "slam" },
		Cooldown = 2.4,
		Color = Color3.fromRGB(120, 210, 255),
	},
	{
		Id = "nullmech",
		Name = "ヌル・メカ",
		Sub = "なぞの 機械ミュータント",
		Job = "magnet",
		Stage = "lab",
		Hp = 600,
		HpPerHuman = 260,
		Scale = 2,
		Weight = 420,
		Speed = 7.5,
		Gimmick = "HPが 半分で ぼうそう！ レーザーは ジャンプで よけよう",
		Attacks = { "swipe", "laser", "missile", "slam" },
		Cooldown = 2.6,
		Enrage = 0.5,
		Color = Color3.fromRGB(255, 70, 90),
		Tint = Color3.fromRGB(70, 75, 95),
	},
}

local byId: { [string]: Boss } = {}
for _, b in RaidConfig.Bosses do
	byId[b.Id] = b :: any
end

function RaidConfig.get(id: any): Boss?
	if typeof(id) ~= "string" then
		return nil
	end
	return byId[id]
end

RaidConfig.Size = 4 -- なかまの 人数（たりない ぶんは NPC）
RaidConfig.Time = 180
RaidConfig.Stocks = 3
RaidConfig.QueueWait = 8
RaidConfig.AllyDamage = 0.6 -- なかま NPC の こうげきりょく（プレイヤーが 主役）
RaidConfig.HurtR = 2.6 -- ボスの からだの 大きさ（2倍サイズぶん 当たりやすく）
RaidConfig.MaxStun = 0.18 -- ボスの ひるみ（みじかい：すぐ うごきだす）
RaidConfig.Slot0 = 60 -- レイド用の 会場番号（ほかと かぶらない）
RaidConfig.Slots = 20

-- こうげきの しゅるい：Warn = 赤い まるが 出てから 当たるまで（秒）
RaidConfig.Attacks = {
	swipe = { Warn = 0.75, Damage = 12, Base = 42, Growth = 70, Angle = 38 },
	slam = { Warn = 1.0, Damage = 16, Base = 46, Growth = 75, Angle = 78, R = 12 },
	rockrain = { Warn = 1.15, Damage = 14, Base = 40, Growth = 65, Angle = 80, R = 4.5, Count = 5 },
	wave = { Warn = 0.95, Damage = 12, Base = 38, Growth = 60, Angle = 62, H = 3.2 },
	icespike = { Warn = 0.9, Damage = 13, Base = 44, Growth = 70, Angle = 88, R = 3.6 },
	breath = { Warn = 0.9, Damage = 10, Base = 34, Growth = 55, Angle = 22, Len = 30, H = 7 },
	laser = { Warn = 1.0, Damage = 13, Base = 40, Growth = 65, Angle = 30, H = 3.6 },
	missile = { Warn = 1.0, Damage = 12, Base = 38, Growth = 62, Angle = 75, R = 4.2, Count = 3 },
}

-- ほうび
RaidConfig.Reward = {
	Play = 40, -- まけても もらえる
	Clear = 120,
	FirstCoins = 200, -- その日 はじめての クリア
	FirstMedals = 10,
	Medals = { S = 6, A = 4, B = 2 },
	LoseMedals = 1,
	WeekGoal = 5, -- 1週間で 5日 クリア
	WeekCoins = 500,
	WeekMedals = 15,
}

function RaidConfig.day(t: number): number
	return GachaConfig.day(t)
end

function RaidConfig.week(t: number): number
	-- 日本時間の 月曜 0時で かわる（1970/1/1 は 木曜）
	return math.floor((RaidConfig.day(t) + 3) / 7)
end

function RaidConfig.today(t: number): Boss
	return RaidConfig.Bosses[RaidConfig.day(t) % #RaidConfig.Bosses + 1]
end

-- つぎの ボスに かわるまでの 秒
function RaidConfig.secondsLeft(t: number): number
	local d = RaidConfig.day(t)
	local nextT = (d + 1) * 86400 - (9 - GachaConfig.ResetHourJST) * 3600
	return math.max(0, nextT - t)
end

function RaidConfig.maxHp(b: Boss, humans: number): number
	return b.Hp + b.HpPerHuman * math.max(0, humans - 1)
end

-- ひょうか：S / A / B（かつ ＋ ボスへの ダメージ ＋ やられた 回数）
function RaidConfig.rank(won: boolean, dmg: number, maxHp: number, humans: number, falls: number): string
	local share = dmg / math.max(1, maxHp / math.max(1, humans))
	local pts = (won and 50 or 0) + math.min(35, share * 45) + (falls == 0 and 15 or (falls == 1 and 8 or 0))
	if pts >= 85 then
		return "S"
	elseif pts >= 60 then
		return "A"
	end
	return "B"
end

function RaidConfig.defaultState()
	return { Medals = 0, Clears = 0, Day = -1, Week = -1, WeekClears = 0, WeekDone = false, Best = "" }
end

function RaidConfig.migrate(raw: any)
	local s = RaidConfig.defaultState()
	if typeof(raw) ~= "table" then
		return s
	end
	local function n(v: any, lo: number, hi: number, def: number): number
		if typeof(v) ~= "number" or v ~= v then
			return def
		end
		return math.floor(math.clamp(v, lo, hi))
	end
	s.Medals = n(raw.Medals, 0, 1e9, 0)
	s.Clears = n(raw.Clears, 0, 1e9, 0)
	s.Day = n(raw.Day, -1, 1e7, -1)
	s.Week = n(raw.Week, -1, 1e7, -1)
	s.WeekClears = n(raw.WeekClears, 0, 7, 0)
	s.WeekDone = raw.WeekDone == true
	s.Best = (raw.Best == "S" or raw.Best == "A" or raw.Best == "B") and raw.Best or ""
	return s
end

-- 週が かわったら 週の かずを もどす
function RaidConfig.rollWeek(s: any, t: number)
	local w = RaidConfig.week(t)
	if s.Week ~= w then
		s.Week = w
		s.WeekClears = 0
		s.WeekDone = false
	end
end

return RaidConfig
