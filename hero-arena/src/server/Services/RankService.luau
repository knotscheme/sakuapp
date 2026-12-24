--!strict
-- ランク戦：BP の 計算・シーズンの きりかえ・ランキング（OrderedDataStore）
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local RankConfig = require(Shared:WaitForChild("Config"):WaitForChild("RankConfig"))
local WeekConfig = require(Shared:WaitForChild("Config"):WaitForChild("WeekConfig"))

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
	self.weekStoreOf = deps.weekStore or function(week: number)
		return game:GetService("DataStoreService"):GetOrderedDataStore("WK_" .. week)
	end
	self.wkPending = {} :: { [number]: { [number]: number } } -- 週 → userId → ポイント
	self.wkCache, self.wkAt = nil :: any, -1e9
	self.wkFinal = {} :: { [number]: any }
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
function RankService:award(plr: any, place: number, kos: number, botOnly: boolean, foes: { number }?, done: boolean?): number
	local p = self.data:get(plr)
	if not p then
		return 0
	end
	self:touch(p)
	local d = RankConfig.points(place, kos, botOnly)
	local before = p.Rank.BP
	p.Rank.BP = math.max(0, before + d)
	p.Rank.Best = math.max(p.Rank.Best, RankConfig.tierIndex(p.Rank.BP))
	-- 週間：上がった分だけ。NPC だけの 試合は 0（foes が から）
	local wk = WeekConfig.add(p, self.now(), RankConfig.points(place, kos, false), foes or {}, done ~= false)
	if self.clans then
		self.clans:add(plr, wk, done ~= false)
	end
	if wk > 0 then
		self:_weekPut(p.Week.W, plr.UserId, p.Week.Pts)
	end
	self.data:markDirty(plr)
	self.pending[plr.UserId] = p.Rank.BP
	if typeof(plr) == "Instance" then
		self.names[plr.UserId] = plr.DisplayName
	end
	return p.Rank.BP - before
end

-- たまった BP を ランキングに 書く（まとめて）
function RankService:flush()
	self:_flushWeek()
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

----------------------------------------------------------------- 週間
function RankService:_weekPut(week: number, uid: number, pts: number)
	self.wkPending[week] = self.wkPending[week] or {}
	self.wkPending[week][uid] = pts
end

function RankService:_flushWeek()
	local all = self.wkPending
	self.wkPending = {}
	for week, list in all do
		if self.now() > WeekConfig.ends(week) + WeekConfig.Grace - 30 then
			continue -- しめきった 週は もう かえない（サーバーごとに けっかが ちがわない ように）
		end
		local ok, store = pcall(self.weekStoreOf, week)
		for uid, pts in list do
			local done = ok and pcall(function()
				store:SetAsync(tostring(uid), pts)
			end)
			if not done and not (self.wkPending[week] and self.wkPending[week][uid]) then
				self:_weekPut(week, uid, pts) -- つぎに もう一度
			end
		end
		self.wkAt = -1e9
	end
end

-- その 週の 100位まで。読めなければ nil
function RankService:_weekPage(week: number): { any }?
	local out = {}
	local ok = pcall(function()
		for _, e in self.weekStoreOf(week):GetSortedAsync(false, 100):GetCurrentPage() do
			table.insert(out, { id = tonumber(e.key) or 0, bp = e.value })
		end
	end)
	if not ok then
		return nil
	end
	-- おなじ ポイントは おなじ 順位
	for i, e in out do
		e.place = i > 1 and out[i - 1].bp == e.bp and out[i - 1].place or i
	end
	return out
end

local function placeOf(list: { any }, uid: number): number?
	for _, e in list do
		if e.id == uid and e.bp > 0 then
			return e.place
		end
	end
	return nil
end

function RankService:week(plr: any): any
	local now = self.now()
	local p = self.data:get(plr)
	if p then
		WeekConfig.roll(p, now)
	end
	local cur = WeekConfig.id(now)
	local c = self.wkCache
	if not c or c.week ~= cur or self.clock() - self.wkAt >= self.TopEvery then
		self.wkAt = self.clock()
		local list = self:_weekPage(cur)
		if list or not c or c.week ~= cur then
			c = { week = cur, list = list or {}, top = {} }
			for i = 1, math.min(WeekConfig.Top, #c.list) do
				local e = c.list[i]
				c.top[i] = { place = e.place, id = e.id, name = self:_name(e.id), bp = e.bp }
			end
			self.wkCache = c
		end
	end
	local s = p and p.Week or WeekConfig.defaultState()
	return { top = c.top, people = #c.list, place = placeOf(c.list, plr.UserId), pts = s.Pts, games = s.Games, ends = WeekConfig.ends(cur) - now }
end

function RankService:_name(uid: number): string
	local name = self.names[uid]
	if not name then
		local ok, n = pcall(self.nameOf, uid)
		name = ok and n or ("#" .. uid)
		self.names[uid] = name
	end
	return name
end

-- 前の 週の ほうびを わたす（1回だけ）。まだ・なし・読めない ときは nil
function RankService:settle(plr: any): any
	local now = self.now()
	local p = self.data:get(plr)
	if not p then
		return nil
	end
	WeekConfig.roll(p, now)
	local pv = p.Week.Prev
	if not pv or now < WeekConfig.ends(pv.W) + WeekConfig.Grace then
		return nil
	end
	local list = self.wkFinal[pv.W]
	if not list then
		list = self:_weekPage(pv.W)
		if not list then
			return nil -- あとで もう一度
		end
		self.wkFinal[pv.W] = list
	end
	-- 読んで いる あいだに ぬけた・もう わたした
	if self.data:get(plr) ~= p or p.Week.Prev ~= pv then
		return nil
	end
	p.Week.Prev = nil
	self.data:markDirty(plr)
	local place = placeOf(list, plr.UserId)
	local dia = WeekConfig.dia(place, #list)
	local coins = pv.Games >= WeekConfig.Join.Games and WeekConfig.Join.Coins or 0
	if dia == 0 and coins == 0 then
		return nil
	end
	p.Diamonds += dia
	p.Coins += coins
	local crown = place == 1 and pv.W == p.Week.W - 1
	if crown then
		p.Week.Crown = p.Week.W
	end
	return { place = place, pts = pv.Pts, games = pv.Games, dia = dia, coins = coins, half = #list < WeekConfig.Full, crown = crown }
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
		week = self:week(plr),
	}
end

return RankService
