--!strict
-- スライム・ラッシュ（コインかせぎ）：4人まで きょうりょく。
--  * 空から スライムが どんどん ふってくる（0.2秒に 1たい、ステージに 20たいを キープ）
--  * たおすと 1〜5 コイン。みんなの 合計が みんなの ほうび
--  * スライムは ほとんど こうげき しない。にげまわるだけ
local FarmConfig = {}

FarmConfig.Name = "スライム・ラッシュ"
FarmConfig.Size = 4
FarmConfig.Time = 180
FarmConfig.QueueWait = 8
FarmConfig.Slot0 = 80 -- 会場番号（へや 1-4・ストーリー 11-50・レイド 61-80 と かぶらない）
FarmConfig.Slots = 20
FarmConfig.Stage = "rush" -- スライム研究室（いちばん ひろい）

FarmConfig.Max = 20 -- ステージに いる かず
FarmConfig.SpawnEvery = 0.2 -- へったら この 間かくで 1たいずつ
FarmConfig.FirstWave = 8 -- はじまった しゅんかんに いる かず
FarmConfig.Hp = 14 -- 弱こうげき 2〜3発
FarmConfig.Radius = 1.6 -- からだの 大きさ（半径）
FarmConfig.Big = { Chance = 0.08, Hp = 40, Radius = 2.6, Bonus = 5 } -- たまに 大きい スライム（コイン ＋5）
FarmConfig.Coins = { 1, 5 }
FarmConfig.HopEvery = { 0.7, 1.7 }
FarmConfig.Flee = 11 -- この きょり より 近いと にげる
FarmConfig.Bump = { Every = 5, Chance = 0.2, Damage = 2, Base = 26, Growth = 10, Angle = 45 } -- たまの 体当たり（よわい）

FarmConfig.Colors = {
	{ Id = "purple", Body = Color3.fromRGB(170, 70, 255), Core = Color3.fromRGB(230, 170, 255), Tex = { slime = "rbxassetid://73734447123850", slime2 = "rbxassetid://89467376438046" } },
	{ Id = "green", Body = Color3.fromRGB(70, 220, 90), Core = Color3.fromRGB(190, 255, 170) },
}

-- ほうびは 合計を みんなに。そうさの 上限（ありえない かず を ふせぐ）
FarmConfig.MaxTotal = 3000

function FarmConfig.defaultState()
	return { Best = 0, Plays = 0, Earned = 0 }
end

function FarmConfig.migrate(raw: any)
	local s = FarmConfig.defaultState()
	if typeof(raw) ~= "table" then
		return s
	end
	local function n(v: any): number
		if typeof(v) ~= "number" or v ~= v then
			return 0
		end
		return math.floor(math.clamp(v, 0, 1e9))
	end
	s.Best = n(raw.Best)
	s.Plays = n(raw.Plays)
	s.Earned = n(raw.Earned)
	return s
end

return FarmConfig
