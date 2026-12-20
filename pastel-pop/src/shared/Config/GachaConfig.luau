--!strict
-- ガチャ設定。確率はゲーム内で必ず表示する（UIController が GetOdds で取得）。
-- Robux でガチャを回す/コインを売る仕組みは入れない方針。
local GachaConfig = {
	Cost = 100, -- 1回
	MultiCount = 10,
	MultiCost = 1000, -- 10回（割引なし＝わかりやすさ優先）
	RarityWeights = {
		Common = 60,
		Rare = 28,
		Epic = 10,
		Legendary = 2,
	},
	-- かぶり（もう持っている武器）はコインに変換
	DuplicateRefund = {
		Common = 10,
		Rare = 30,
		Epic = 80,
		Legendary = 200,
	},
	-- 天井：この回数目は必ずウルトラレア（Legendary 当選でリセット）
	PityEnabled = true,
	PityThreshold = 40,
	-- 排出対象外（初期武器）
	Excluded = { heart_wand = true },
}

return GachaConfig
