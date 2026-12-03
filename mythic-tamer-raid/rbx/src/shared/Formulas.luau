-- 計算式（純関数）。サーバーでだけ結果を決める（クライアントは表示だけ）
local Config = script.Parent:WaitForChild("Config")
local Eggs = require(Config:WaitForChild("Eggs"))
local Monsters = require(Config:WaitForChild("Monsters"))

local F = {}

local RORD = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Ultra" }
F.RORD = RORD

-- 融合でしか作れないモンスター（たまごからは出ない）
local FUSION_ONLY = { chimera = true, unicorn = true }

local function pickWeighted(rng: Random, keys: { string }, weights: { [string]: number }): string
	local total = 0
	for _, k in keys do
		total += weights[k] or 0
	end
	local t = rng:NextNumber() * total
	for _, k in keys do
		t -= weights[k] or 0
		if t <= 0 and (weights[k] or 0) > 0 then
			return k
		end
	end
	for _, k in keys do
		if (weights[k] or 0) > 0 then
			return k
		end
	end
	return keys[1]
end

-- ドロップするたまごのランク。minR＝下限（ボス報酬）
function F.rollEgg(rng: Random, diff: string, stage: number, minR: string?): string
	local W = Eggs.dropWeights[diff] or Eggs.dropWeights.Normal
	local up = 1 + 0.15 * (stage - 1)
	local keys = {}
	local started = minR == nil
	for _, k in Eggs.order do
		if k == minR then
			started = true
		end
		if started then
			table.insert(keys, k)
		end
	end
	local w = {}
	for i, k in keys do
		w[k] = (W[k] or 0) * (k == "white" and 1 or up)
		if i == 1 and w[k] == 0 then
			w[k] = 1
		end
	end
	return pickWeighted(rng, keys, w)
end

-- 孵化の結果：レア度を決めて、たまごの属性の同じレア度から選ぶ（いなければ全属性から）。色違い2%
function F.hatchRoll(rng: Random, eggRank: string, el: string): (string, boolean)
	local def = Eggs.def[eggRank]
	local rar = pickWeighted(rng, RORD, def.rt)
	local function pool(r: string, sameEl: boolean)
		local o = {}
		for id, m in Monsters do
			if not m.boss and not FUSION_ONLY[id] and m.r == r and (not sameEl or m.el == el) then
				table.insert(o, id)
			end
		end
		table.sort(o)
		return o
	end
	local p = pool(rar, true)
	if #p == 0 then
		p = pool(rar, false)
	end
	if #p == 0 then
		p = pool("Common", false)
	end
	return p[rng:NextInteger(1, #p)], rng:NextNumber() < 0.02
end

return F
