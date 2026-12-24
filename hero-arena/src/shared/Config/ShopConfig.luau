--!strict
-- コインショップ：KO演出（いつでも 買える）と 日替わり 3品（ガチャの 中身を コインで 直接）
local GachaConfig = require(script.Parent:WaitForChild("GachaConfig"))

local ShopConfig = {}

ShopConfig.Ko = GachaConfig.Shop

-- 日替わりの ねだん（レア度ごと）
ShopConfig.DailyPrice = { [3] = 1200, [4] = 3500 }

-- 日替わりに ならぶ もの：★3 と ★4（キャラ・★5・コイン・バッジは 出ない）
local pool: { [number]: { any } } = { [3] = {}, [4] = {} }
for _, it in GachaConfig.Items do
	if pool[it.Rarity] and it.Kind ~= "job" and it.Kind ~= "coins" and it.Kind ~= "badge" then
		table.insert(pool[it.Rarity], it)
	end
end
ShopConfig.Pool = pool

-- n 番目に 出す もの。ひとまわり するまで おなじ ものは 出ない
local function pick(list: { any }, n: number): any
	local size = #list
	local round = n // size
	local order = table.create(size)
	for i = 1, size do
		order[i] = i
	end
	Random.new(round * 7919 + size):Shuffle(order)
	return list[order[n % size + 1]]
end

-- その 日の 3品（★4 が 1つ、★3 が 2つ）。どの サーバーでも おなじ
function ShopConfig.daily(day: number): { any }
	local out = { pick(pool[4], day) }
	local a = pick(pool[3], day * 2)
	local b = pick(pool[3], day * 2 + 1)
	if b == a then
		b = pool[3][(table.find(pool[3], a) :: number) % #pool[3] + 1]
	end
	table.insert(out, a)
	table.insert(out, b)
	return out
end

-- いま その 品が いくらか（売って いなければ nil）
function ShopConfig.price(id: any, day: number): number?
	for _, it in ShopConfig.Ko do
		if it.Id == id then
			return it.Price
		end
	end
	for _, it in ShopConfig.daily(day) do
		if it.Id == id then
			return ShopConfig.DailyPrice[it.Rarity]
		end
	end
	return nil
end

function ShopConfig.has(p: any, it: any): boolean
	if it.Kind == "aura" then
		return (p.OwnedAuras or {})[it.Ref] == true
	elseif it.Kind == "num" then
		return (p.OwnedNumbers or {})[it.Ref] == true
	end
	return ((p.Gacha and p.Gacha.Owned or {})[it.Id] or 0) > 0
end

-- 入れかえまで（秒）
function ShopConfig.left(t: number): number
	return 86400 - (t + (9 - GachaConfig.ResetHourJST) * 3600) % 86400
end

return ShopConfig
