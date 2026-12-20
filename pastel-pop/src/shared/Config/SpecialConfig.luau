--!strict
-- 奥義（ゲージがたまったら1回つかえる大技）。武器ごとに ちがう技。
-- Kind:
--   Fan    … 前に扇形でたくさん撃つ（Count 本、Angle 度、Damage は1本ぶん）
--   Beam   … まっすぐ貫通するビーム（Radius 太さ、Range 長さ）
--   Blast  … ねらった場所で ドカンと広がる（Radius）
--   Nova   … 自分のまわりに広がる（Radius）
--   Shield … バリア（Secs 秒 ダメージを受けない）＋ 体力全回復
--   Frenzy … Secs 秒 連射2倍・弾がへらない
local SpecialConfig = {
	Max = 100,
	GainPerDamage = 0.45, -- あいてに与えたダメージ 1 につき
	GainPerHurt = 0.25, -- 自分が受けたダメージ 1 につき（やられ続けても使える）
	GainPerKO = 20,
	GainPerSec = 1, -- 何もしなくても少しずつ
	ByWeapon = {
		heart_wand = { Name = "ラブリーハートシャワー", Desc = "ハートが 扇のように とびだす！", Kind = "Fan", Count = 9, Angle = 40, Damage = 35, Range = 140 },
		bubble_rod = { Name = "ふわふわバブルバリア", Desc = "バリアで まもって 体力も ぜんかい！", Kind = "Shield", Secs = 5 },
		candy_burst = { Name = "キャンディボム", Desc = "ねらった場所で キャンディが ドカン！", Kind = "Blast", Radius = 16, Damage = 80, Range = 120 },
		star_rod = { Name = "シューティングスター", Desc = "流れ星のビームが つきぬける！", Kind = "Beam", Radius = 3.5, Damage = 70, Range = 320 },
		moon_bow = { Name = "ムーンライトアロー", Desc = "とおくまで とどく 月の光の矢！", Kind = "Beam", Radius = 2.2, Damage = 100, Range = 500 },
		dream_bell = { Name = "ドリームノヴァ", Desc = "ベルの音が まわりに ひろがる！", Kind = "Nova", Radius = 24, Damage = 75 },
		rainbow_prism = { Name = "レインボーラッシュ", Desc = "しばらく 連射2倍＆弾が へらない！", Kind = "Frenzy", Secs = 6 },
		unicorn_scepter = { Name = "ユニコーンビーム", Desc = "ふとい 虹色ビームで まとめて ぽんっ！", Kind = "Beam", Radius = 7, Damage = 90, Range = 320 },
	} :: { [string]: any },
}

function SpecialConfig.get(weaponId: string): any
	return SpecialConfig.ByWeapon[weaponId]
end

return SpecialConfig
