--!strict
-- ランク戦：BP の 計算・シーズンの きりかえ・ランキング（OrderedDataStore）
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local RankConfig = require(Shared:WaitForChild("Config"):WaitForChild("RankConfig"))

local RankService = {}
RankService.__index = RankService

-- deps: { data, now = () -> number, store = (seasonId) -> OrderedDataStore 互換, nameOf = (userId) -> string, clock }
function RankService.new(deps: any)
	local self = setmetatable({}, RankService)
	self.data = deps.data
	self.now = deps.now or os.time
	self.clock = deps.clock or os.clock
	self.storeOf = deps.store or function(season: number)
		return game:GetService("DataStoreService"):GetOrderedDataStore("BP_S" .. season)
	end
	self.nameOf = deps.nameOf or function(userId: number): string
		return game:GetService("Players"):GetNameFromUserIdAsync(userId)
	end
	self.pending = {} :: { [number]: number } -- userId → BP（まだ 送っていない）
	self.names = {} :: { [number]: string }
	self.topCache = nil :: any
	self.topAt = -1e9
	self.TopEvery = 60
	return self
end

-- シーズンが かわっていたら ほうびを わたして リセット。わたした ほうびを かえす
function RankService:touch(p: any): any
	local cur = RankConfig.seasonId(self.now())
	p.Rank = p.Rank or RankConfig.defaultState(self.now())
	local r = p.Rank
	if r.Season == cur then
		return nil
	end
	local reward = nil
	if r.BP > 0 then
		local t = RankConfig.tier(r.BP)
		p.Coins += t.Reward
		reward = { season = r.Season, tier = t.Id, name = t.Name, coins = t.Reward }
	end
	p.Rank = { Season = cur, BP = 0, Best = 0 }
	return reward
end

-- 試合の あと：BP を ふやす（へらす）。かわった 量を かえす
function RankService:award(plr: any, place: number, kos: number, botOnly: boolean): number
	local p = self.data:get(plr)
	if not p then
		return 0
	end
	self:touch(p)
	local d = RankConfig.points(place, kos, botOnly)
	local before = p.Rank.BP
	p.Rank.BP = math.max(0, before + d)
	p.Rank.Best = math.max(p.Rank.Best, RankConfig.tierIndex(p.Rank.BP))
	self.data:markDirty(plr)
	self.pending[plr.UserId] = p.Rank.BP
	if typeof(plr) == "Instance" then
		self.names[plr.UserId] = plr.DisplayName
	end
	return p.Rank.BP - before
end

-- たまった BP を ランキングに 書く（まとめて）
function RankService:flush()
	local season = RankConfig.seasonId(self.now())
	local list = self.pending
	self.pending = {}
	if next(list) == nil then
		return
	end
	local ok, store = pcall(self.storeOf, season)
	if not ok or not store then
		return
	end
	for uid, bp in list do
		pcall(function()
			store:SetAsync(tostring(uid), bp)
		end)
	end
	self.topAt = -1e9 -- 次に 見るとき 読みなおす
end

-- 上位の 一覧（60秒ごとに 読みなおす）
function RankService:top(): { any }
	if self.topCache and self.clock() - self.topAt < self.TopEvery then
		return self.topCache
	end
	self.topAt = self.clock()
	local season = RankConfig.seasonId(self.now())
	local out = {}
	local ok = pcall(function()
		local store = self.storeOf(season)
		local pages = store:GetSortedAsync(false, RankConfig.Top)
		for i, e in pages:GetCurrentPage() do
			local uid = tonumber(e.key) or 0
			local name = self.names[uid]
			if not name then
				local okN, n = pcall(self.nameOf, uid)
				name = okN and n or ("#" .. uid)
				self.names[uid] = name
			end
			table.insert(out, { place = i, id = uid, name = name, bp = e.value, tier = RankConfig.tier(e.value).Id })
		end
	end)
	if ok then
		self.topCache = out
	end
	return self.topCache or {}
end

-- まどに 出す ようす
function RankService:info(plr: any): any
	local p = self.data:get(plr)
	local r = p and p.Rank or RankConfig.defaultState(self.now())
	local now = self.now()
	return {
		season = RankConfig.seasonId(now),
		ends = RankConfig.seasonEnds(now) - now,
		bp = r.BP,
		tier = RankConfig.tier(r.BP).Id,
		top = self:top(),
	}
end

return RankService
