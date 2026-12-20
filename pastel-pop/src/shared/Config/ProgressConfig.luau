--!strict
-- ログインボーナス・デイリーミッション・レベル/称号・★アップの設定（ぜんぶ見た目かコインだけ。強さは変わらない）
local ProgressConfig = {}

-- 日付の区切り（日本時間 0時）
ProgressConfig.DayOffset = 9 * 3600

-- 7日ログインボーナス（7日目はガチャ1回ぶん）
ProgressConfig.LoginRewards = { 30, 40, 50, 60, 70, 80, 100 }

-- デイリーミッション（毎日このなかから3つ）
ProgressConfig.MissionsPerDay = 3
ProgressConfig.MissionPool = {
	{ Id = "Play", Text = "バトルに %d回 さんかしよう", Stat = "Play", Goal = 2, Reward = 40 },
	{ Id = "KO", Text = "ぽんっ を %d回 きめよう", Stat = "KOs", Goal = 5, Reward = 50 },
	{ Id = "Special", Text = "おうぎ を %d回 つかおう", Stat = "Specials", Goal = 2, Reward = 50 },
	{ Id = "Pickup", Text = "アイテムを %dこ ひろおう", Stat = "Pickups", Goal = 3, Reward = 40 },
	{ Id = "Stamp", Text = "スタンプを %d回 おくろう", Stat = "Stamps", Goal = 3, Reward = 30 },
	{ Id = "Win", Text = "%d回 かとう（チームか1位）", Stat = "Wins", Goal = 1, Reward = 60 },
	{ Id = "Bubble", Text = "ロビーで バブルを %dこ わろう", Stat = "Bubbles", Goal = 10, Reward = 30 },
}

-- けいけんち
ProgressConfig.Xp = { Play = 20, PerKO = 5, KOCap = 50, Win = 30, Special = 5 }
ProgressConfig.MaxLevel = 50
ProgressConfig.LevelUpCoins = 50
function ProgressConfig.need(level: number): number
	return 100 + (level - 1) * 40
end

-- 称号（このレベルから）
ProgressConfig.Titles = {
	{ Level = 1, Name = "みならい魔法少女", Color = Color3.fromRGB(255, 170, 205) },
	{ Level = 5, Name = "ほしの魔法少女", Color = Color3.fromRGB(255, 205, 70) },
	{ Level = 10, Name = "つきの魔法少女", Color = Color3.fromRGB(170, 170, 255) },
	{ Level = 20, Name = "にじの魔法少女", Color = Color3.fromRGB(120, 220, 200), Rainbow = true },
	{ Level = 30, Name = "でんせつの魔法少女", Color = Color3.fromRGB(255, 120, 190), Rainbow = true },
}
function ProgressConfig.title(level: number): any
	local t = ProgressConfig.Titles[1]
	for _, x in ProgressConfig.Titles do
		if level >= x.Level then
			t = x
		end
	end
	return t
end

-- かぶりで ★アップ（キラキラが ふえるだけ）
ProgressConfig.MaxStars = 5

return ProgressConfig
