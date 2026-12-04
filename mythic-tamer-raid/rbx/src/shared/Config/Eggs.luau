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
	-- 2026-12-04 調整：虹・ピンクがほぼ出なかったので上位を増やした（ボスのたまご：ノーマルは銀から・ハードは金から）
	Normal = { white = 65, silver = 50, gold = 30, red = 13, pink = 5, rainbow = 2 },
	Hard = { white = 15, silver = 40, gold = 40, red = 32, pink = 18, rainbow = 10 },
}

Eggs.MAX = 12 -- 孵化器の分も合わせて持てる数
Eggs.INCUBATORS = 3

return Eggs
