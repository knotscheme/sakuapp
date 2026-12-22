--!strict
-- むずかしさ：1 ノーマル ／ 2 ハード ／ 3 ベリーハード（ストーリー・レイド・スライム・ラッシュ きょうつう）
local StoryConfig = require(script.Parent:WaitForChild("StoryConfig"))
local FarmConfig = require(script.Parent:WaitForChild("FarmConfig"))

local DiffConfig = {}

export type Diff = {
	Name: string,
	Color: Color3,
	Story: { FoeDamage: number, SkillMul: number, SkillAdd: number, FoeStocks: number, FoeLaunch: number, PlayerLaunch: number, PlayerStocks: number, First: number },
	Raid: { Hp: number, Damage: number, Warn: number, Cooldown: number, Reward: number, Enrage: number? },
	Farm: { Hp: number, Coins: number, BumpEvery: number, BumpChance: number, BumpDamage: number },
}

DiffConfig.List = {
	{
		Name = "ノーマル",
		Color = Color3.fromRGB(70, 200, 90),
		Story = { FoeDamage = StoryConfig.FoeDamage, SkillMul = StoryConfig.FoeSkill, SkillAdd = 0, FoeStocks = StoryConfig.FoeStocks, FoeLaunch = StoryConfig.FoeLaunch, PlayerLaunch = StoryConfig.PlayerLaunch, PlayerStocks = StoryConfig.PlayerStocks, First = StoryConfig.Reward.First },
		Raid = { Hp = 1, Damage = 1, Warn = 1, Cooldown = 1, Reward = 1 },
		Farm = { Hp = 1, Coins = 1, BumpEvery = FarmConfig.Bump.Every, BumpChance = FarmConfig.Bump.Chance, BumpDamage = FarmConfig.Bump.Damage },
	},
	{
		Name = "ハード",
		Color = Color3.fromRGB(255, 140, 30),
		Story = { FoeDamage = 0.7, SkillMul = 1, SkillAdd = 0.28, FoeStocks = 2, FoeLaunch = 1.15, PlayerLaunch = 0.9, PlayerStocks = 3, First = 50 },
		-- HP が 半分で ぼうそうする
		Raid = { Hp = 1.6, Damage = 1.4, Warn = 0.88, Cooldown = 0.85, Reward = 1.5, Enrage = 0.5 },
		Farm = { Hp = 1.8, Coins = 1.5, BumpEvery = 3.5, BumpChance = 0.45, BumpDamage = 5 },
	},
	{
		Name = "ベリーハード",
		Color = Color3.fromRGB(225, 40, 70),
		Story = { FoeDamage = 1.05, SkillMul = 1, SkillAdd = 0.55, FoeStocks = 3, FoeLaunch = 1, PlayerLaunch = 1.05, PlayerStocks = 3, First = 100 },
		Raid = { Hp = 2.4, Damage = 1.8, Warn = 0.76, Cooldown = 0.7, Reward = 2.5, Enrage = 0.7 },
		Farm = { Hp = 3, Coins = 2.4, BumpEvery = 2.2, BumpChance = 0.7, BumpDamage = 9 },
	},
} :: { Diff }

-- まちがった 値は ノーマルに
function DiffConfig.id(v: any): number
	return (v == 2 or v == 3) and v or 1
end

function DiffConfig.get(v: any): Diff
	return DiffConfig.List[DiffConfig.id(v)]
end

-- ストーリーの すすみ（プロフィールの どこに しまうか）
DiffConfig.StoryKey = { "Story", "StoryHard", "StoryVH" }

function DiffConfig.storyDone(profile: any, diff: any, chapter: string): number
	local t = profile[DiffConfig.StoryKey[DiffConfig.id(diff)]]
	return typeof(t) == "table" and t[chapter] or 0
end

-- その ステージを あそべるか：前の ステージと、ひとつ 下の むずかしさの おなじ ステージを クリアずみ
function DiffConfig.storyOpen(profile: any, diff: any, chapter: string, stage: number): boolean
	local d = DiffConfig.id(diff)
	if DiffConfig.storyDone(profile, d, chapter) + 1 < stage then
		return false
	end
	return d == 1 or DiffConfig.storyDone(profile, d - 1, chapter) >= stage
end

-- レイドの ボスを その むずかしさに（もとの 設定は かえない）
function DiffConfig.raidBoss(cfg: any, diff: any): any
	local d = DiffConfig.id(diff)
	local r = DiffConfig.List[d].Raid
	local c = table.clone(cfg)
	c.Diff = d
	c.Hp = math.floor(cfg.Hp * r.Hp + 0.5)
	c.HpPerHuman = math.floor(cfg.HpPerHuman * r.Hp + 0.5)
	c.Cooldown = cfg.Cooldown * r.Cooldown
	c.Enrage = cfg.Enrage or r.Enrage
	if cfg.Enrage and r.Enrage then
		c.Enrage = math.max(cfg.Enrage, r.Enrage)
	end
	return c
end

return DiffConfig
