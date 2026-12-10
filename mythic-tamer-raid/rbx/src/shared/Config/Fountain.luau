-- 噴水ルーレット：100コインで1回。10分に10回まで（最初に回したときから10分でリセット）
-- p＝確率（%・合計100）。art＝出す絵、t＝表示名。slots＝ルーレットの12マスに並べる順（prizes の番号）
local Fountain = {
	cost = 100,
	max = 10,
	window = 600,
	mon = "ft_ruria", -- ルーレット限定モンスター
	prizes = {
		{ k = "mon", p = 0.2, art = "Mon/ft_ruria", t = "限定モンスター", big = true },
		{ k = "coin", n = 500, p = 4, art = "Icon/coin", t = "コイン500" },
		{ k = "gem", n = 10, p = 3, art = "Icon/gem", t = "ダイヤ10" },
		{ k = "egg", r = "gold", p = 2, art = "Misc/egg_gold", t = "金のたまご" },
		{ k = "bait", b = "super", n = 1, p = 2, art = "Icon/bait_super", t = "黄金の秘薬" },
		{ k = "egg", r = "silver", p = 6, art = "Misc/egg_silver", t = "銀のたまご" },
		{ k = "bait", b = "elem", n = 1, p = 6, art = "Icon/bait_Water", t = "結晶エサ" },
		{ k = "bait", b = "good", n = 1, p = 10, art = "Icon/bait_good", t = "霜降り肉" },
		{ k = "coin", n = 150, p = 15, art = "Icon/coin", t = "コイン150" },
		{ k = "bait", b = "normal", n = 2, p = 22, art = "Icon/bait_normal", t = "木の実×2" },
		{ k = "coin", n = 50, p = 29.8, art = "Icon/coin", t = "コイン50" },
	},
	-- 時計まわり。いちばん上が限定モンスター
	slots = { 1, 11, 9, 5, 10, 6, 2, 11, 8, 4, 10, 7, 3, 11, 9, 10 },
}
return Fountain
