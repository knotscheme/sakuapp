--!strict
-- 魔法アイテム（武器）定義。DPSはほぼ横並び（レア度は見た目と撃ち心地の違い）にして
-- 「ガチャで強さを買う」ゲームにならないようにしている。
local Types = require(script.Parent.Parent:WaitForChild("Types"))

type WeaponDef = Types.WeaponDef

local function c(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local list: { WeaponDef } = {
	{
		WeaponId = "heart_wand", Name = "ハートステッキ", Rarity = "Common",
		FireRate = 4, Damage = 20, MagSize = 12, ReloadTime = 1.2, Spread = 1.2, Range = 220, Pellets = 1,
		ViewModelKey = "HeartWand", VfxPreset = "Heart", Colors = { c(255, 182, 213), c(255, 255, 255) },
		Desc = "はじめての魔法のステッキ。まっすぐ当たる！",
	},
	{
		WeaponId = "bubble_rod", Name = "シャボンロッド", Rarity = "Common",
		FireRate = 10, Damage = 9, MagSize = 30, ReloadTime = 1.6, Spread = 3.2, Range = 160, Pellets = 1,
		ViewModelKey = "BubbleRod", VfxPreset = "Bubble", Colors = { c(150, 220, 255), c(255, 255, 255) },
		Desc = "シャボン玉の魔法をたくさん連射！",
	},
	{
		WeaponId = "candy_burst", Name = "キャンディバースト", Rarity = "Rare",
		FireRate = 1.4, Damage = 10, MagSize = 6, ReloadTime = 1.8, Spread = 7, Range = 70, Pellets = 6,
		ViewModelKey = "CandyBurst", VfxPreset = "Candy", Colors = { c(255, 140, 170), c(255, 236, 120) },
		Desc = "ちかくで当てるとすごい！",
	},
	{
		WeaponId = "star_rod", Name = "スターロッド", Rarity = "Rare",
		FireRate = 6, Damage = 14, MagSize = 24, ReloadTime = 1.7, Spread = 1.8, Range = 240, Pellets = 1,
		ViewModelKey = "StarRod", VfxPreset = "Star", Colors = { c(130, 150, 255), c(255, 240, 140) },
		Desc = "流れ星の魔法がまっすぐとぶ。",
	},
	{
		WeaponId = "moon_bow", Name = "ムーンアロー", Rarity = "Epic",
		FireRate = 1.1, Damage = 70, MagSize = 4, ReloadTime = 2.2, Spread = 0.2, Range = 400, Pellets = 1,
		ViewModelKey = "MoonBow", VfxPreset = "Moon", Colors = { c(255, 90, 150), c(255, 220, 235) },
		Desc = "三日月の弓で、とおくまでとどく！",
	},
	{
		WeaponId = "dream_bell", Name = "ドリームベル", Rarity = "Epic",
		FireRate = 1.8, Damage = 42, MagSize = 5, ReloadTime = 2.0, Spread = 1.5, Range = 140, Pellets = 1,
		ViewModelKey = "DreamBell", VfxPreset = "Bell", Colors = { c(235, 240, 255), c(190, 170, 255) },
		Desc = "ベルの音がドーンとひびく！",
	},
	{
		WeaponId = "rainbow_prism", Name = "レインボープリズム", Rarity = "Legendary",
		FireRate = 8, Damage = 11, MagSize = 32, ReloadTime = 1.6, Spread = 1.0, Range = 220, Pellets = 1,
		ViewModelKey = "RainbowPrism", VfxPreset = "Rainbow", Colors = { c(255, 120, 120), c(120, 220, 255) },
		Desc = "なないろの光がほとばしる！",
	},
	{
		WeaponId = "unicorn_scepter", Name = "ユニコーンセプター", Rarity = "Legendary",
		FireRate = 3, Damage = 30, MagSize = 10, ReloadTime = 1.5, Spread = 0.6, Range = 260, Pellets = 1,
		ViewModelKey = "UnicornScepter", VfxPreset = "Unicorn", Colors = { c(255, 255, 255), c(220, 160, 255) },
		Desc = "伝説のユニコーンの杖。キラッと当たる！",
	},
}

local byId: { [string]: WeaponDef } = {}
for _, w in list do
	assert(byId[w.WeaponId] == nil, "duplicate WeaponId " .. w.WeaponId)
	byId[w.WeaponId] = w
end

local WeaponConfig = {
	List = list,
	ById = byId,
	RarityOrder = { "Common", "Rare", "Epic", "Legendary" },
	RarityColor = {
		Common = c(170, 215, 255),
		Rare = c(150, 235, 180),
		Epic = c(210, 160, 255),
		Legendary = c(255, 210, 90),
	},
	RarityName = { Common = "ノーマル", Rare = "レア", Epic = "スーパーレア", Legendary = "ウルトラレア" },
}

function WeaponConfig.get(id: any): WeaponDef?
	if typeof(id) ~= "string" then
		return nil
	end
	return byId[id]
end

return WeaponConfig
