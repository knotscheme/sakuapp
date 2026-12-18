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
-- ボスのたまご（2026-12-05）：上位がかなり出やすい
Eggs.bossWeights = {
	Normal = { silver = 30, gold = 40, red = 20, pink = 8, rainbow = 3 },
	Hard = { gold = 25, red = 35, pink = 25, rainbow = 15 },
}
-- ふつうの敵のたまご（2026-12-05）：たまに落とす。ほとんど白・銀
Eggs.mobChance = { Normal = 0.015, Hard = 0.02 } -- 1体倒すごと・一人ずつ
Eggs.mobMax = 8 -- 1回のバトルで、ふつうの敵から出る数の上限（一人）
Eggs.mobWeights = {
	Normal = { white = 78, silver = 19, gold = 3 },
	Hard = { white = 45, silver = 40, gold = 12, red = 3 },
}

Eggs.BASE = 12 -- 持てる数（孵化器の分も合わせて）のはじめ。アップグレード「たまごBOX」でダイヤ100で+50（最大 Eggs.MAX）
Eggs.MAX = 1000
function Eggs.cap(d): number
	return math.min(Eggs.MAX, (d and d.up and d.up.egg) or Eggs.BASE)
end
-- たまごを売る値段（いっぱいでコインになるときと同じ）：白100・銀200・金300・赤400・ピンク500・虹600
function Eggs.price(e): number
	return 100 * (table.find(Eggs.order, e.r) or 1)
end
Eggs.INCUBATORS = 3
Eggs.INC_MAX = 5 -- ゲームパス「孵化スピード2倍」で +2
-- 使える孵化器の数（パスがあれば5つ）
function Eggs.inc(d): number
	if d and type(d.pass) == "table" and d.pass.hatch then
		return Eggs.INC_MAX
	end
	return Eggs.INCUBATORS
end
-- 孵化までの秒数（ゲームパス「孵化スピード2倍」なら半分）
function Eggs.time(d, rank: string): number
	local t = Eggs.def[rank].t
	-- アップグレード「孵化スピード」：1レベルで -0.3%（Lv100で -29.7%）
	local hs = d and type(d.up) == "table" and d.up.hspd or 1
	t = math.floor(t * (1 - 0.003 * (hs - 1)))
	if d and type(d.pass) == "table" and d.pass.hatch then
		return math.floor(t / 2)
	end
	return t
end

return Eggs
