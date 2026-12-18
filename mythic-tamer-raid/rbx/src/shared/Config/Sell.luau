-- モンスターを売ってコインにする：レア度の値段 × ランク（色違いは3倍）。編成中は売れない
local Monsters = require(script.Parent.Monsters)
local Sell = {}
Sell.BASE = { Common = 50, Rare = 100, Epic = 300, Legendary = 800, Mythic = 2000, Ultra = 5000 }
function Sell.price(m): number
	local v = Monsters[m.id]
	local b = if v and v.sec then 5000 else (Sell.BASE[v and v.r or "Common"] or 50)
	return b * (m.rank or 1) * (if m.shiny then 3 else 1)
end
return Sell
