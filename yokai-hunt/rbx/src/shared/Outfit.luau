--!strict
-- 着せ替え。見た目だけが替わり、強さは同じ。char: 持ち主の人物（その人物を持っていない人には売らない）
-- pass: ゲームパスの番号（0 はまだ売り出していない）
local Outfit = {}
Outfit.plain = { char = "nanashi", name = "旅の衣", line = "霧の中で目を覚ました時から、着ていた物。" }
Outfit.order = { "kyubi" }
Outfit.of = {
	kyubi = { char = "nanashi", name = "九尾", line = "尾を九つに分けるまで、狐は千年を待つ。白い衣は、その千年を縫い込めた物。", model = "kyubi", pass = 0, robux = 999 },
} :: { [string]: any }
return Outfit
