--!strict
-- 着せ替え。見た目だけが替わり、強さは同じ。char: 持ち主の人物（その人物を持っていない人には売らない）
-- pass: ゲームパスの番号（0 はまだ売り出していない）
local Outfit = {}
Outfit.order = { "kyubi" }
Outfit.of = {
	kyubi = { char = "nanashi", name = "九尾", model = "kyubi", pass = 0, robux = 999 },
} :: { [string]: any }
return Outfit
