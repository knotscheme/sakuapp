-- たまご 6ランク（SPEC 5.5）。t＝孵化までの秒数、rt＝生まれるレア度の重み
local Eggs = {}

Eggs.order = { "white", "silver", "gold", "red", "pink", "rainbow" }

Eggs.def = {
	white = { n = "白のたまご", t = 180, rt = { Common = 75, Rare = 22, Epic = 3 } },
	silver = { n = "銀のたまご", t = 900, rt = { Common = 40, Rare = 45, Epic = 13, Legendary = 2 } },
	gold = { n = "金のたまご", t = 3600, rt = { Common = 10, Rare = 45, Epic = 35, Legendary = 9, Mythic = 1 } },
	red = { n = "赤のたまご", t = 7200, rt = { Rare = 30, Epic = 45, Legendary = 20, Mythic = 5 } },
	pink = { n = "ピンクのたまご", t = 14400, rt = { Epic = 40, Legendary = 42, Mythic = 18 } },
	rainbow = { n = "虹のたまご", t = 21600, rt = { Epic = 25, Legendary = 45, Mythic = 27, Ultra = 3 } },
}

-- ドロップするランクの重み（ボス報酬以外）
Eggs.dropWeights = {
	Normal = { white = 65, silver = 27, gold = 7, red = 1, pink = 0, rainbow = 0 },
	Hard = { white = 15, silver = 40, gold = 28, red = 12, pink = 4, rainbow = 1 },
}

Eggs.MAX = 12 -- 孵化器の分も合わせて持てる数
Eggs.INCUBATORS = 3

return Eggs
