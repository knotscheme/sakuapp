-- 一括融合（モンスターごと）：同じモンスター・同じランクの2体ずつをランクアップ。できたものがまたそろえば続けて融合する（ランクの低い順）
-- 編成中・色違いは素材にしない。費用は1回ごとに 100×ランク²（ふつうの融合と同じ）。コインが足りなくなったらそこまで
local FuseAll = {}

-- ランクの上限（★10）。上限のモンスターはもう融合できない。大成功でも上限をこえない
FuseAll.MAX = 10

function FuseAll.cost(rank: number): number
	return 100 * rank * rank
end

-- 素材にできるモンスターを id ごとに集める
function FuseAll.pools(d, only: string?)
	local inParty = {}
	for _, u in d.party or {} do
		inParty[u] = true
	end
	local pools = {}
	for _, m in d.mons do
		if not inParty[m.uid] and not m.shiny and (only == nil or m.id == only) then
			pools[m.id] = pools[m.id] or {}
			table.insert(pools[m.id], m)
		end
	end
	return pools
end

-- 予定（大成功なしで数える）：融合の回数・合計費用・id ごとの { 回数, 最高ランク }
function FuseAll.plan(d, only: string?)
	local coins = d.coins or 0
	local n, cost, by = 0, 0, {}
	local ids = {}
	local pools = FuseAll.pools(d, only)
	for id in pools do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ids do
		local cnt, top = {}, 0
		for _, m in pools[id] do
			local r = m.rank or 1
			cnt[r] = (cnt[r] or 0) + 1
			top = math.max(top, r)
		end
		local r, k = 1, 0
		while r <= top do
			local c = cnt[r] or 0
			local pairs_ = c // 2
			while pairs_ > 0 and r < FuseAll.MAX and coins >= FuseAll.cost(r) do
				coins -= FuseAll.cost(r)
				cost += FuseAll.cost(r)
				n += 1
				k += 1
				pairs_ -= 1
				cnt[r + 1] = (cnt[r + 1] or 0) + 1
				top = math.max(top, r + 1)
			end
			r += 1
		end
		if k > 0 then
			local best = 0
			for rr, c in cnt do
				if c > 0 and rr > best then
					best = rr
				end
			end
			by[id] = { k, best }
		end
	end
	return n, cost, by
end

return FuseAll
