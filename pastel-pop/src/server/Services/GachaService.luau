--!strict
-- ガチャ。抽選はすべてサーバー。重み付き → レア度内で均等。
-- 「支払い → 抽選 → 付与」を yield なしで一気に行うので、途中で失敗して半端な状態にならない。
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GachaConfig = require(Shared:WaitForChild("Config"):WaitForChild("GachaConfig"))
local WeaponConfig = require(Shared:WaitForChild("Config"):WaitForChild("WeaponConfig"))
local Types = require(Shared:WaitForChild("Types"))

type GachaPull = Types.GachaPull

local GachaService = {}
GachaService.__index = GachaService

-- deps: { data, economy, net?, rng = Random? }
function GachaService.new(deps: any)
	local self = setmetatable({}, GachaService)
	self.data = deps.data
	self.economy = deps.economy
	self.net = deps.net
	self.rng = deps.rng or Random.new()
	-- レア度ごとの排出対象
	self.pool = {} :: { [string]: { string } }
	for _, r in WeaponConfig.RarityOrder do
		self.pool[r] = {}
	end
	for _, w in WeaponConfig.List do
		if not GachaConfig.Excluded[w.WeaponId] then
			table.insert(self.pool[w.Rarity], w.WeaponId)
		end
	end
	self.totalWeight = 0
	for _, r in WeaponConfig.RarityOrder do
		if #self.pool[r] > 0 then
			self.totalWeight += GachaConfig.RarityWeights[r]
		end
	end
	return self
end

-- 表示用の確率表（武器ごと）
function GachaService:odds()
	local rows = {}
	for _, r in WeaponConfig.RarityOrder do
		local list = self.pool[r]
		if #list > 0 then
			local pr = GachaConfig.RarityWeights[r] / self.totalWeight
			for _, id in list do
				table.insert(rows, { WeaponId = id, Rarity = r, Chance = pr / #list })
			end
		end
	end
	return {
		rows = rows,
		cost = GachaConfig.Cost,
		multiCount = GachaConfig.MultiCount,
		multiCost = GachaConfig.MultiCost,
		pity = GachaConfig.PityEnabled and GachaConfig.PityThreshold or nil,
	}
end

function GachaService:_rarity(forceLegendary: boolean): string
	if forceLegendary then
		return "Legendary"
	end
	local x = self.rng:NextNumber() * self.totalWeight
	for _, r in WeaponConfig.RarityOrder do
		if #self.pool[r] > 0 then
			x -= GachaConfig.RarityWeights[r]
			if x < 0 then
				return r
			end
		end
	end
	return "Common"
end

function GachaService:_drawOne(p: any): GachaPull
	local pity = GachaConfig.PityEnabled and (p.PityCount + 1 >= GachaConfig.PityThreshold)
	local rarity = self:_rarity(pity)
	local list = self.pool[rarity]
	local id = list[self.rng:NextInteger(1, #list)]
	if rarity == "Legendary" then
		p.PityCount = 0
	else
		p.PityCount += 1
	end
	local pull: GachaPull = { WeaponId = id, Rarity = rarity :: any, IsNew = false, Refund = 0 }
	if p.OwnedWeapons[id] then
		pull.Refund = GachaConfig.DuplicateRefund[rarity]
		p.Coins += pull.Refund
		-- かぶり → ★アップ（キラキラが ふえるだけ）
		if p.Stars then
			local before = p.Stars[id] or 0
			p.Stars[id] = math.min(5, before + 1)
			pull.Stars = p.Stars[id]
		end
	else
		p.OwnedWeapons[id] = true
		pull.IsNew = true
	end
	return pull
end

-- count: 1 または MultiCount
function GachaService:roll(plr: any, count: any): { [string]: any }
	if count ~= 1 and count ~= GachaConfig.MultiCount then
		return { ok = false, err = "BAD_INPUT" }
	end
	local p = self.data:get(plr)
	if not p then
		return { ok = false, err = "NO_PROFILE" }
	end
	local cost = count == 1 and GachaConfig.Cost or GachaConfig.MultiCost
	local ok, err = self.economy:spend(plr, cost, "gacha")
	if not ok then
		return { ok = false, err = err }
	end
	local pulls = {}
	for _ = 1, count do
		table.insert(pulls, self:_drawOne(p))
	end
	self.data:markDirty(plr)
	if self.net then
		self.net:fire(plr, "ProfileChanged", { Coins = p.Coins, OwnedWeapons = p.OwnedWeapons, PityCount = p.PityCount, Stars = p.Stars, reason = "gacha" })
	end
	return { ok = true, pulls = pulls, coins = p.Coins, pity = p.PityCount }
end

return GachaService
