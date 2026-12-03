-- バランスの数値（ここだけ直せば調整できる）
return {
	-- 主人公
	playerHp = function(lv: number): number
		return 300 + 40 * (lv - 1)
	end,
	expNext = function(lv: number): number
		return math.floor(50 * lv ^ 1.6)
	end,
	playerSpeed = 140, -- 画素/秒

	-- 連れているモンスター
	monAtk = function(baseAtk: number, lv: number): number
		return baseAtk * (1 + 0.1 * (lv - 1))
	end,
	monHpPerAtk = 3, -- HP = 120 + 攻撃 × これ
	monSpeed = 160,
	monRange = 44,
	monCooldown = 1.0,
	monRespawn = 5,
	leash = 180, -- 主人から離れられる距離
	search = 280, -- 主人のまわりで敵を探す距離
	critRate = 0.15,
	critMul = 1.8,

	-- 敵
	waves = { 5, 6, 7, 8 }, -- 1〜4ウェーブの数。5ウェーブ目はボス
	enemyHp = function(wave: number): number
		return 260 * (1 + 0.3 * (wave - 1))
	end,
	enemyAtk = function(wave: number): number
		return 12 + 3 * wave
	end,
	enemySpeed = 70,
	enemyAggro = 300,
	enemyRange = 40,
	enemyCooldown = 1.4,
	bossHp = function(players: number): number
		return 6000 * (0.6 + 0.4 * players)
	end,
	bossAtk = 30,
	bossAoe = { every = 6, radius = 130, dmg = 45 },

	timeLimit = 600, -- 秒
	reviveTime = 8,

	-- 報酬
	coins = function(prog: number, clear: boolean): number
		return math.floor(200 * prog + (clear and 300 or 0))
	end,
	exp = function(prog: number, clear: boolean): number
		return math.floor(60 * prog + (clear and 60 or 0))
	end,
}
