--!strict
-- チーム：作る・入る・ぬける・外す、週の ポイントの 合計、週間 ランキングの ほうび
--  きろく（DataStore HA_Clans）… { Id, Name, Emb, Col, Owner, Members = { [uid] = { N, T } }, Ban, W, Pts = { [uid] = pts } }
--  ならび（OrderedDataStore CW_<週>）… チームの Id → 合計。書くのは この サービスだけ
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local ClanConfig = require(Config:WaitForChild("ClanConfig"))
local WeekConfig = require(Config:WaitForChild("WeekConfig"))

local ClanService = {}
ClanService.__index = ClanService

-- deps: { data, now, clock, store, weekStore = (week) -> Ordered, filter = (plr, text) -> string?, players = () -> {plr}, rng }
function ClanService.new(deps: any): any
	local self: any = setmetatable({}, ClanService)
	self.data = deps.data
	self.now = deps.now or os.time
	self.clock = deps.clock or os.clock
	self.storeOf = deps.store or function()
		return game:GetService("DataStoreService"):GetDataStore("HA_Clans")
	end
	self.weekStoreOf = deps.weekStore or function(week: number)
		return game:GetService("DataStoreService"):GetOrderedDataStore("CW_" .. week)
	end
	self.filter = deps.filter or function(plr: any, text: string): string
		return game:GetService("TextService"):FilterStringAsync(text, plr.UserId, Enum.TextFilterContext.PublicChat):GetNonChatStringForBroadcastAsync()
	end
	self.players = deps.players or function()
		return game:GetService("Players"):GetPlayers()
	end
	self.rng = deps.rng or Random.new()
	self.cache = {} -- id → { c, at }
	self.pending = {} -- 週 → id → uid → ポイント
	self.busy = setmetatable({}, { __mode = "k" })
	self.topAt, self.top = -1e9, nil
	self.final = {}
	self.Keep = 60
	return self
end

local function count(t: any): number
	local n = 0
	for _ in t or {} do
		n += 1
	end
	return n
end

local function total(c: any, week: number): number
	local n = 0
	if c.W == week then
		for _, v in c.Pts or {} do
			n += v
		end
	end
	return n
end

-- 読む。nil＝ない、false＝読めなかった
function ClanService:_get(id: string, fresh: boolean?): any
	local h = self.cache[id]
	if h and not fresh and self.clock() - h.at < self.Keep then
		return h.c
	end
	local ok, c = pcall(function()
		return self.storeOf():GetAsync(id)
	end)
	if not ok then
		return h and h.c or false
	end
	if c and c.Dead then
		c = nil
	end
	self.cache[id] = { c = c, at = self.clock() }
	return c
end

-- 書きかえ。fn は かえた きろく か nil（やめる）を かえす。成功なら 新しい きろく、やめたら nil＋理由
function ClanService:_edit(id: string, fn: (any) -> (any, string?)): (any, string?)
	local why: string? = nil
	local out = nil
	local ok = pcall(function()
		out = self.storeOf():UpdateAsync(id, function(c: any)
			if c and c.Dead then
				c = nil
			end
			local r, w = fn(c)
			why = w
			return r
		end)
	end)
	if not ok then
		return nil, "STORE"
	end
	if why or not out then
		return nil, why or "STORE"
	end
	self.cache[id] = { c = not out.Dead and out or nil, at = self.clock() }
	return out, nil
end

local function memberOf(plr: any, now: number): any
	return { N = tostring(plr.DisplayName or plr.Name), T = now }
end

-- 同じ 人の そうさは 1つずつ
function ClanService:_one(plr: any, fn: () -> (boolean, string?)): (boolean, string?)
	if self.busy[plr] then
		return false, "BUSY"
	end
	self.busy[plr] = true
	local ok, a, b = pcall(fn)
	self.busy[plr] = nil
	if not ok then
		warn("[Clan] " .. tostring(a))
		return false, "STORE"
	end
	return a, b
end

function ClanService:create(plr: any, name: any, emb: any, col: any): (boolean, string?)
	return self:_one(plr, function()
		local p = self.data:get(plr)
		local nm = ClanConfig.name(name)
		if not p then
			return false, "LOADING"
		elseif not nm or not ClanConfig.emblem(emb, col) then
			return false, "BAD_NAME"
		end
		local s = ClanConfig.roll(p, self.now())
		if s.Id ~= "" then
			return false, "IN_CLAN"
		elseif p.Coins < ClanConfig.Cost then
			return false, "NO_COINS"
		end
		local ok, clean = pcall(self.filter, plr, nm)
		if not ok or not clean then
			return false, "STORE"
		elseif clean ~= nm then
			return false, "NAME_NG" -- よくない ことばは つかえない
		end
		if self.data:get(plr) ~= p or p.Coins < ClanConfig.Cost or s.Id ~= "" then
			return false, "LOADING"
		end
		p.Coins -= ClanConfig.Cost
		local uid = tostring(plr.UserId)
		local made, err = nil, nil
		for _ = 1, 3 do
			local id = ClanConfig.newCode(self.rng)
			made, err = self:_edit(id, function(c)
				if c then
					return nil, "TAKEN"
				end
				return { Id = id, Name = nm, Emb = emb, Col = col, Owner = plr.UserId, Members = { [uid] = memberOf(plr, self.now()) }, Ban = {}, W = 0, Pts = {} }, nil
			end)
			if err ~= "TAKEN" then
				break
			end
		end
		if not made then
			p.Coins += ClanConfig.Cost
			return false, err or "STORE"
		end
		s.Id, s.Games = made.Id, 0
		self.data:markDirty(plr)
		return true, nil
	end)
end

function ClanService:join(plr: any, code: any): (boolean, string?)
	return self:_one(plr, function()
		local p = self.data:get(plr)
		local id = ClanConfig.code(code)
		if not p then
			return false, "LOADING"
		elseif not id then
			return false, "BAD_CODE"
		end
		local s = ClanConfig.roll(p, self.now())
		if s.Id ~= "" then
			return false, "IN_CLAN"
		end
		local uid = tostring(plr.UserId)
		local c, err = self:_edit(id, function(c)
			if not c then
				return nil, "BAD_CODE"
			elseif c.Ban and c.Ban[uid] then
				return nil, "BANNED"
			elseif not c.Members[uid] and count(c.Members) >= ClanConfig.Max then
				return nil, "FULL"
			end
			c.Members[uid] = c.Members[uid] or memberOf(plr, self.now())
			return c, nil
		end)
		if not c then
			return false, err
		end
		s.Id, s.Games = id, 0
		self.data:markDirty(plr)
		return true, nil
	end)
end

-- 出る・外す。リーダーが 出たら いちばん 長い 人へ。だれも いなく なったら 消す
function ClanService:_remove(id: string, uid: string, ban: boolean): (any, string?)
	return self:_edit(id, function(c)
		if not c then
			return nil, "GONE"
		end
		c.Members[uid] = nil
		if ban then
			c.Ban = c.Ban or {}
			c.Ban[uid] = true
		end
		if tostring(c.Owner) == uid then
			local best, t = nil, math.huge
			for k, m in c.Members do
				if m.T < t then
					best, t = k, m.T
				end
			end
			c.Owner = tonumber(best) or 0
		end
		if next(c.Members) == nil then
			c.Dead = true
		end
		return c, nil
	end)
end

function ClanService:leave(plr: any): (boolean, string?)
	return self:_one(plr, function()
		local p = self.data:get(plr)
		local s = p and ClanConfig.roll(p, self.now())
		if not s or s.Id == "" then
			return false, "NO_CLAN"
		end
		self:flush() -- いままでの ポイントを さきに とどける
		local id = s.Id
		local c, err = self:_remove(id, tostring(plr.UserId), false)
		if not c and err ~= "GONE" then
			return false, err
		end
		s.Id, s.Games = "", 0
		self.data:markDirty(plr)
		if c and c.Dead then
			pcall(function()
				self.weekStoreOf(WeekConfig.id(self.now())):RemoveAsync(id)
			end)
		end
		self.topAt = -1e9
		return true, nil
	end)
end

function ClanService:kick(plr: any, uid: any): (boolean, string?)
	return self:_one(plr, function()
		local p = self.data:get(plr)
		local id = p and p.Clan and p.Clan.Id or ""
		if id == "" or typeof(uid) ~= "number" or uid == plr.UserId then
			return false, "NO_CLAN"
		end
		local c = self:_get(id, true)
		if not c or c.Owner ~= plr.UserId or not c.Members[tostring(uid)] then
			return false, "NOT_OWNER"
		end
		local r, err = self:_remove(id, tostring(uid), true)
		if not r then
			return false, err
		end
		for _, o in self.players() do
			local op = o.UserId == uid and self.data:get(o)
			if op and op.Clan and op.Clan.Id == id then
				op.Clan.Id, op.Clan.Games = "", 0
				self.data:markDirty(o)
			end
		end
		return true, nil
	end)
end

----------------------------------------------------------------- ポイント
-- 対戦 1回ぶん（RankService から）。pts＝週間ランキングと おなじ ポイント
function ClanService:add(plr: any, pts: number, done: boolean)
	local p = self.data:get(plr)
	if not p then
		return
	end
	local s = ClanConfig.roll(p, self.now())
	if s.Id == "" then
		return
	end
	if done then
		s.Games += 1
	end
	if pts > 0 then
		local w = self.pending[s.W] or {}
		self.pending[s.W] = w
		w[s.Id] = w[s.Id] or {}
		local uid = tostring(plr.UserId)
		w[s.Id][uid] = (w[s.Id][uid] or 0) + pts
	end
end

function ClanService:flush()
	local all = self.pending
	self.pending = {}
	for week, clans in all do
		if self.now() > WeekConfig.ends(week) + WeekConfig.Grace - 30 then
			continue -- しめきった 週は もう かえない
		end
		for id, list in clans do
			local c, err = self:_edit(id, function(c)
				if not c then
					return nil, "GONE"
				elseif (c.W or 0) > week then
					return nil, "OLD"
				end
				if c.W ~= week then
					c.W, c.Pts = week, {}
				end
				for uid, n in list do
					if c.Members[uid] then
						c.Pts[uid] = (c.Pts[uid] or 0) + n
					end
				end
				return c, nil
			end)
			if c then
				pcall(function()
					self.weekStoreOf(week):SetAsync(id, total(c, week))
				end)
			elseif err == "STORE" then
				-- つぎに もう一度
				local w = self.pending[week] or {}
				self.pending[week] = w
				w[id] = w[id] or {}
				for uid, n in list do
					w[id][uid] = (w[id][uid] or 0) + n
				end
			end
		end
	end
end

function ClanService:_page(week: number): { any }?
	local out = {}
	local ok = pcall(function()
		for _, e in self.weekStoreOf(week):GetSortedAsync(false, 100):GetCurrentPage() do
			table.insert(out, { id = e.key, pts = e.value })
		end
	end)
	if not ok then
		return nil
	end
	for i, e in out do
		e.place = i > 1 and out[i - 1].pts == e.pts and out[i - 1].place or i
	end
	return out
end

local function placeOf(list: any, id: string): number?
	for _, e in list or {} do
		if e.id == id and e.pts > 0 then
			return e.place
		end
	end
	return nil
end

local function brief(c: any, week: number): any
	return { id = c.Id, name = c.Name, emb = c.Emb, col = c.Col, n = count(c.Members), pts = total(c, week) }
end

-- まどに 出す ようす
function ClanService:info(plr: any): any
	local now = self.now()
	local week = WeekConfig.id(now)
	local p = self.data:get(plr)
	if not p then
		return nil
	end
	local s = ClanConfig.roll(p, now)
	if not self.top or self.topWeek ~= week or self.clock() - self.topAt >= self.Keep then
		self.topAt = self.clock()
		local list = self:_page(week)
		if list or self.topWeek ~= week then
			self.top, self.topWeek, self.topShow = list or {}, week, {}
			for i = 1, math.min(ClanConfig.Top, #self.top) do
				local e = self.top[i]
				local c = self:_get(e.id)
				if c then
					local b = brief(c, week)
					b.place, b.pts = e.place, e.pts
					table.insert(self.topShow, b)
				end
			end
		end
	end
	local mine = nil
	if s.Id ~= "" then
		local c = self:_get(s.Id, true)
		if c == nil or c and not c.Members[tostring(plr.UserId)] then
			s.Id, s.Games = "", 0 -- 外された・なくなった
			self.data:markDirty(plr)
		elseif c then
			mine = brief(c, week)
			mine.owner = c.Owner
			mine.place = placeOf(self.top, s.Id)
			mine.members = {}
			for uid, m in c.Members do
				table.insert(mine.members, { id = tonumber(uid), name = m.N, pts = c.W == week and c.Pts[uid] or 0 })
			end
			table.sort(mine.members, function(a, b)
				return if a.pts ~= b.pts then a.pts > b.pts else (a.id or 0) < (b.id or 0)
			end)
		end
	end
	-- おなじ サーバーの 人の チーム
	local near, seen = {}, {}
	for _, o in self.players() do
		local op = self.data:get(o)
		local id = op and op.Clan and op.Clan.Id or ""
		if id ~= "" and not seen[id] and id ~= s.Id then
			seen[id] = true
			local c = self:_get(id)
			if c then
				table.insert(near, brief(c, week))
			end
		end
	end
	return { mine = mine, top = self.topShow or {}, near = near, teams = #(self.top or {}), games = s.Games, ends = WeekConfig.ends(week) - now }
end

-- 前の 週の ほうび（1回だけ）
function ClanService:settle(plr: any): any
	local now = self.now()
	local p = self.data:get(plr)
	if not p then
		return nil
	end
	local s = ClanConfig.roll(p, now)
	local pv = s.Prev
	if not pv or now < WeekConfig.ends(pv.W) + WeekConfig.Grace then
		return nil
	end
	local list = self.final[pv.W]
	if not list then
		list = self:_page(pv.W)
		if not list then
			return nil
		end
		self.final[pv.W] = list
	end
	if self.data:get(plr) ~= p or s.Prev ~= pv then
		return nil
	end
	s.Prev = nil
	self.data:markDirty(plr)
	local place = placeOf(list, pv.Id)
	if pv.Games < ClanConfig.Games or not place then
		return nil
	end
	local dia = ClanConfig.dia(place, #list)
	p.Diamonds += dia
	p.Coins += ClanConfig.Join
	return { place = place, dia = dia, coins = ClanConfig.Join }
end

return ClanService
