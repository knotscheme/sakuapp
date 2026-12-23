--!strict
-- 日替わりレイド：まち列 → 4人（たりない ぶんは なかま NPC）で 巨大ボスに いどむ
--  * ボスの こうげきは かならず 赤い よこく（Warn 秒）が 出てから 当たる
--  * 当たり・HP・ほうびは ぜんぶ サーバーが きめる
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local RaidConfig = require(Shared:WaitForChild("Config"):WaitForChild("RaidConfig"))
local DiffConfig = require(Shared:WaitForChild("Config"):WaitForChild("DiffConfig"))
local DiamondConfig = require(Shared:WaitForChild("Config"):WaitForChild("DiamondConfig"))
local EventConfig = require(Shared:WaitForChild("Config"):WaitForChild("EventConfig"))

local B = GameConfig.Body
local AT = RaidConfig.Attacks

local RaidService = {}
RaidService.__index = RaidService

-- deps: { net, clock, now (os.time), fighters, match, data }
function RaidService.new(deps: any)
	local self = setmetatable({}, RaidService)
	self.net = deps.net
	self.clock = deps.clock or os.clock
	self.now = deps.now or os.time
	self.fighters = deps.fighters
	self.match = deps.match
	self.data = deps.data
	self.queue = {} :: { any }
	self.queueEnds = nil :: number?
	self.active = {} :: { [any]: any } -- match -> ようす
	self.rng = Random.new()
	return self
end

----------------------------------------------------------------- ようす
function RaidService:info(plr: any)
	local t = self.now()
	local b = RaidConfig.today(t)
	local p = self.data and self.data:get(plr)
	local rs = p and p.Raid
	if rs then
		RaidConfig.rollWeek(rs, t)
	end
	return {
		boss = b.Id,
		left = RaidConfig.secondsLeft(t),
		medals = rs and rs.Medals or 0,
		cleared = rs ~= nil and rs.Day == RaidConfig.day(t),
		week = rs and rs.WeekClears or 0,
		weekGoal = RaidConfig.Reward.WeekGoal,
		weekDone = rs ~= nil and rs.WeekDone == true,
		best = rs and rs.Best or "",
		inQueue = table.find(self.queue, plr) ~= nil,
		count = #self.queue,
		qleft = self.queueEnds and math.max(0, self.queueEnds - self.clock()) or nil,
	}
end

----------------------------------------------------------------- まち列
function RaidService:inQueue(plr: any): boolean
	return table.find(self.queue, plr) ~= nil
end

function RaidService:join(plr: any): (boolean, string?)
	local f = self.fighters:get(plr)
	if not f then
		return false, "LOADING"
	end
	if f.arena ~= "lobby" or (self.match and self.match:matchOf(plr)) then
		return false, "IN_MATCH"
	end
	if self:inQueue(plr) then
		return true
	end
	if self.match then
		self.match:leaveQueue(plr)
	end
	table.insert(self.queue, plr)
	if not self.queueEnds then
		self.queueEnds = self.clock() + RaidConfig.QueueWait
	end
	self:_sendQueue()
	return true
end

function RaidService:leave(plr: any)
	local i = table.find(self.queue, plr)
	if i then
		table.remove(self.queue, i)
		if self.net then
			self.net:fire(plr, "RaidQueue", { inQueue = false })
		end
	end
	if #self.queue == 0 then
		self.queueEnds = nil
	end
	self:_sendQueue()
end

function RaidService:_sendQueue()
	if not self.net then
		return
	end
	local left = self.queueEnds and math.max(0, self.queueEnds - self.clock()) or nil
	for _, plr in self.queue do
		self.net:fire(plr, "RaidQueue", { inQueue = true, count = #self.queue, size = RaidConfig.Size, left = left })
	end
end

function RaidService:_freeSlot(): number?
	for i = RaidConfig.Slot0 + 1, RaidConfig.Slot0 + RaidConfig.Slots do
		if not self.match.matches[i] then
			return i
		end
	end
	return nil
end

-- その場で はじめる（テストや へやからも よべる）
function RaidService:start(players: { any }, bossId: string?, roomId: number?, diff: number?): any
	local cfg = DiffConfig.raidBoss(RaidConfig.get(bossId) or RaidConfig.today(self.now()), diff)
	local slot = self:_freeSlot()
	if not slot then
		return nil
	end
	local m = self.match:start(players, {
		slot = slot,
		stageId = cfg.Stage,
		size = RaidConfig.Size,
		playerStocks = RaidConfig.Stocks,
		time = RaidConfig.Time,
		title = ("レイド：%s"):format(cfg.Name),
		raid = cfg,
		diff = cfg.Diff,
		roomId = roomId,
	})
	if not m then
		return nil
	end
	local boss = m.raid and m.raid.boss
	self.active[m] = {
		m = m,
		cfg = cfg,
		boss = boss,
		mul = DiffConfig.get(cfg.Diff).Raid,
		nextAt = (m.startAt or self.clock()) + 2.2,
		pending = {},
		last = nil,
		n = 0,
	}
	return m
end

function RaidService:ended(m: any)
	self.active[m] = nil
end

----------------------------------------------------------------- まいフレーム
function RaidService:tick(dt: number)
	local now = self.clock()
	if self.queueEnds and #self.queue > 0 and (now >= self.queueEnds or #self.queue >= RaidConfig.Size) then
		if self:_freeSlot() then
			local players = {}
			while #self.queue > 0 and #players < RaidConfig.Size do
				local plr = table.remove(self.queue, 1)
				local f = self.fighters:get(plr)
				if f and f.arena == "lobby" and plr.Parent then
					table.insert(players, plr)
				end
			end
			self.queueEnds = #self.queue > 0 and now + RaidConfig.QueueWait or nil
			for _, plr in players do
				if self.net then
					self.net:fire(plr, "RaidQueue", { inQueue = false })
				end
			end
			if #players > 0 then
				self:start(players)
			end
			self:_sendQueue()
		end
	end
	for m, st in self.active do
		local ok, err = pcall(self._stepBoss, self, st, now, dt)
		if not ok then
			warn("[Raid] " .. tostring(err))
		end
	end
end

local function sign(x: number): number
	return x > 0 and 1 or (x < 0 and -1 or 0)
end

-- いきている なかま（ねらう あいて）
function RaidService:_heroes(st: any): { any }
	local out = {}
	for _, f in st.m.fighters do
		if f.team == "hero" and not f.dead and not f.out then
			table.insert(out, f)
		end
	end
	return out
end

function RaidService:_stepBoss(st: any, now: number, dt: number)
	local m = st.m
	local f = st.boss
	if not f or m.state ~= "fight" then
		-- カウントダウンの あいだは はじまりを ずらす
		if m.state == "countdown" then
			st.nextAt = math.max(st.nextAt, (m.startAt or now) + 2.2)
		end
		return
	end
	local rb = f.raidBoss
	-- 奥義の 時間停止：ボスの 予定も ずらす
	if now < (self.fighters.freezeUntil[f.arena] or 0) then
		st.nextAt += dt
		for _, e in st.pending do
			e.t += dt
		end
		return
	end
	local root = self.fighters:rootOf(f)
	local hum = root and root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
	if rb.hp <= 0 then
		if hum then
			hum:Move(Vector3.zero)
		end
		table.clear(st.pending)
		return
	end
	-- よこくした こうげきを 当てる
	for i = #st.pending, 1, -1 do
		local e = st.pending[i]
		if now >= e.t then
			table.remove(st.pending, i)
			self:_resolve(st, e, now)
		end
	end
	-- ぼうそう
	local cfg = st.cfg
	if cfg.Enrage and not rb.enraged and rb.hp <= rb.maxHp * cfg.Enrage then
		rb.enraged = true
		st.nextAt = now + 1.4
		f.busyUntil = now + 1.2
		self.fighters:markDirty(f.arena)
		if self.net then
			self.net:fireList(self.fighters:viewers(f.arena), "RaidFx", { kind = "enrage", id = f.id, boss = cfg.Id })
		end
	end
	if not root or not hum then
		return
	end
	-- いちばん 近い なかまの ほうへ ゆっくり あるく
	local heroes = self:_heroes(st)
	local best, bd = nil, math.huge
	for _, h in heroes do
		local r = self.fighters:rootOf(h)
		if r then
			local d = math.abs(r.Position.X - root.Position.X)
			if d < bd then
				best, bd = r, d
			end
		end
	end
	local busy = now < f.busyUntil or now < f.hitstunUntil
	local half = f.stage.Main.W / 2 - 5
	local rel = root.Position.X - f.center.X
	if best and not busy then
		local dx = best.Position.X - root.Position.X
		local d = sign(dx)
		if d ~= 0 then
			f.facing = d
		end
		local dir = math.abs(dx) > 7 and d or 0
		if (rel > half and dir > 0) or (rel < -half and dir < 0) then
			dir = 0
		end
		hum:Move(Vector3.new(dir, 0, 0))
	else
		hum:Move(Vector3.zero)
	end
	-- 平面に のせる ＋ むき
	local p = root.Position
	local look = root.CFrame.LookVector
	if math.abs(p.Z - f.center.Z) > 0.05 or sign(look.X) ~= f.facing then
		local v = root.AssemblyLinearVelocity
		root.CFrame = CFrame.lookAt(Vector3.new(p.X, p.Y, f.center.Z), Vector3.new(p.X + f.facing, p.Y, f.center.Z))
		root.AssemblyLinearVelocity = Vector3.new(v.X, v.Y, 0)
	end
	-- つぎの こうげき
	if now >= st.nextAt and not busy and #heroes > 0 then
		local kind = self:_pick(st)
		local warn = self:_telegraph(st, kind, now, root.Position)
		local cd = cfg.Cooldown * (rb.enraged and 0.65 or 1)
		st.nextAt = now + warn + cd
	end
end

function RaidService:_pick(st: any): string
	local list = st.cfg.Attacks
	local kind = list[self.rng:NextInteger(1, #list)]
	if kind == st.last and #list > 1 then
		kind = list[(table.find(list, kind) :: number) % #list + 1]
	end
	st.last = kind
	st.n += 1
	return kind
end

-- ゾーン：{ x0, x1, y0, y1, s = "band" | "col" }（ワールドの いち）
function RaidService:_zones(st: any, kind: string, bp: Vector3): { any }
	local f = st.boss
	local c = f.center
	local gy = c.Y
	local W = f.stage.Main.W / 2 + 8
	local face = f.facing
	local a = AT[kind]
	local zones = {}
	local function col(x: number, r: number, h: number)
		table.insert(zones, { x0 = x - r, x1 = x + r, y0 = gy - 2, y1 = gy + h, s = "col" })
	end
	if kind == "swipe" then
		local x1 = bp.X + face * 14
		table.insert(zones, { x0 = math.min(bp.X, x1), x1 = math.max(bp.X, x1), y0 = gy - 1, y1 = gy + 11, s = "band" })
	elseif kind == "slam" then
		table.insert(zones, { x0 = bp.X - a.R, x1 = bp.X + a.R, y0 = gy - 2, y1 = gy + 4.5, s = "band" })
	elseif kind == "wave" then
		table.insert(zones, { x0 = c.X - W, x1 = c.X + W, y0 = gy - 2, y1 = gy + a.H, s = "band" })
	elseif kind == "breath" then
		local x1 = bp.X + face * a.Len
		local my = bp.Y + 1
		table.insert(zones, { x0 = math.min(bp.X, x1), x1 = math.max(bp.X, x1), y0 = my - a.H / 2, y1 = my + a.H / 2, s = "band" })
	elseif kind == "laser" then
		local x1 = face > 0 and c.X + W or c.X - W
		table.insert(zones, { x0 = math.min(bp.X, x1), x1 = math.max(bp.X, x1), y0 = gy + 0.4, y1 = gy + 0.4 + a.H, s = "band" })
	elseif kind == "laser2" then
		local x1 = face > 0 and c.X + W or c.X - W
		table.insert(zones, { x0 = math.min(bp.X, x1), x1 = math.max(bp.X, x1), y0 = gy + 6.5, y1 = gy + 6.5 + AT.laser.H, s = "band" })
	elseif kind == "rockrain" or kind == "missile" or kind == "icespike" then
		local h = kind == "icespike" and 7.5 or 60
		local xs = {}
		for _, hf in self:_heroes(st) do
			local r = self.fighters:rootOf(hf)
			if r then
				table.insert(xs, r.Position.X)
			end
		end
		local count = (a.Count or #xs) + ((kind == "missile" and f.raidBoss.enraged) and 2 or 0)
		local half = f.stage.Main.W / 2 - 3
		while #xs < count do
			table.insert(xs, c.X + self.rng:NextNumber(-half, half))
		end
		local used = {}
		for i, x in xs do
			if i > math.max(count, 1) + 1 then
				break
			end
			-- かさなりすぎない ように すこし ずらす
			for _, u in used do
				if math.abs(u - x) < a.R then
					x = x + a.R * 1.3 * (x >= u and 1 or -1)
				end
			end
			table.insert(used, x)
			col(x, a.R, h)
		end
	end
	return zones
end

function RaidService:_telegraph(st: any, kind: string, now: number, bp: Vector3): number
	local f = st.boss
	local a = AT[kind]
	local warnT = a.Warn * (f.raidBoss.enraged and 0.85 or 1) * st.mul.Warn
	local zones = self:_zones(st, kind, bp)
	table.insert(st.pending, { t = now + warnT, kind = kind, zones = zones })
	f.busyUntil = now + warnT + 0.35
	if self.net then
		self.net:fireList(self.fighters:viewers(f.arena), "RaidFx", { kind = "warn", atk = kind, zones = zones, dur = warnT, id = f.id, boss = st.cfg.Id, z = f.center.Z, gy = f.center.Y })
	end
	-- ぼうそうした メカの レーザーは 上・下の 2れんぱつ
	if kind == "laser" and f.raidBoss.enraged then
		local z2 = self:_zones(st, "laser2", bp)
		local t2 = warnT + 0.7
		table.insert(st.pending, { t = now + t2, kind = "laser2", zones = z2 })
		f.busyUntil = now + t2 + 0.35
		if self.net then
			self.net:fireList(self.fighters:viewers(f.arena), "RaidFx", { kind = "warn", atk = "laser2", zones = z2, dur = t2, id = f.id, boss = st.cfg.Id, z = f.center.Z, gy = f.center.Y })
		end
		return t2
	end
	return warnT
end

local function inZone(z: any, p: Vector3): boolean
	return p.X + B.Radius >= z.x0 and p.X - B.Radius <= z.x1 and p.Y + B.High >= z.y0 and p.Y - B.Low <= z.y1
end
RaidService.inZone = inZone

function RaidService:_resolve(st: any, e: any, now: number)
	local f = st.boss
	local a = AT[e.kind] or AT.laser
	local mv = { Damage = a.Damage * st.mul.Damage, Base = a.Base, Growth = a.Growth, Angle = a.Angle, Heavy = true, Fx = "raid_" .. e.kind }
	if self.net then
		self.net:fireList(self.fighters:viewers(f.arena), "RaidFx", { kind = "impact", atk = e.kind, zones = e.zones, id = f.id, boss = st.cfg.Id, z = f.center.Z, gy = f.center.Y })
	end
	for _, v in st.m.fighters do
		if v.team == "hero" and self.fighters:_canHit(f, v, now) then
			local r = self.fighters:rootOf(v)
			if r then
				for _, z in e.zones do
					if inZone(z, r.Position) then
						local cx = (z.x0 + z.x1) / 2
						local face = sign(r.Position.X - cx)
						if face == 0 or z.s == "band" and (e.kind == "swipe" or e.kind == "breath" or e.kind == "laser" or e.kind == "laser2") then
							face = f.facing
						end
						self.fighters:_hit(f, v, mv, Vector3.new(r.Position.X, r.Position.Y, f.center.Z), face, now)
						break
					end
				end
			end
		end
	end
end

----------------------------------------------------------------- ほうび
-- MatchService の finish から よぶ：プレイヤーごとの 結果を かえす
function RaidService:reward(m: any, heroes: { any }): { [any]: any }
	local out = {}
	local cfg = m.raid.cfg
	local boss = m.raid.boss
	local rb = boss and boss.raidBoss
	local won = m.raid.won == true
	local t = self.now()
	local today = RaidConfig.day(t)
	local R = RaidConfig.Reward
	local humans = math.max(1, m.headcount or #m.humans)
	for _, f in heroes do
		if not f.isBot then
			local dmg = rb and rb.dmgBy[f] or 0
			local rank = RaidConfig.rank(won, dmg, rb and rb.maxHp or 1, humans, f.falls)
			local res = { won = won, rank = rank, dmg = dmg, coins = R.Play, medals = won and R.Medals[rank] or R.LoseMedals, first = false, week = false, boss = cfg.Id }
			if won then
				res.coins += R.Clear
			end
			-- むずかしいほど ほうびが ふえる（1日 1回の ボーナスは おなじ）
			local rm = DiffConfig.get(cfg.Diff).Raid.Reward
			res.coins = math.floor(res.coins * rm + 0.5)
			res.medals = math.floor(res.medals * rm + 0.5)
			res.diff = cfg.Diff
			local p = self.data and self.data:get(f.player)
			if p then
				local rs = p.Raid
				RaidConfig.rollWeek(rs, t)
				local paid = DiamondConfig.use(p.Daily, "raid", t)
				if not paid then
					res.none = true -- 今日の 報酬は もう おわり（きろくは のこる）
					res.coins = 0
					res.medals = 0
				end
				if won then
					rs.Clears += 1
					local ORDER = { S = 3, A = 2, B = 1 }
					if (ORDER[rank] or 0) > (ORDER[rs.Best] or 0) then
						rs.Best = rank
					end
					if paid and rs.Day ~= today then
						rs.Day = today
						res.first = true
						res.coins += R.FirstCoins
						res.medals += R.FirstMedals
						rs.WeekClears = math.min(7, rs.WeekClears + 1)
						if rs.WeekClears >= R.WeekGoal and not rs.WeekDone then
							rs.WeekDone = true
							res.week = true
							res.coins += R.WeekCoins
							res.medals += R.WeekMedals
						end
					end
				end
				res.weekClears = rs.WeekClears
				rs.Medals += res.medals
				local wk = EventConfig.coinMul() -- 週末は 2倍
				if wk > 1 and res.coins > 0 then
					res.coins *= wk
					res.mul = wk
				end
				p.Coins += res.coins
				p.Stats.Matches += 1
				if won then
					p.Stats.Wins += 1
				end
				p.Stats.KOs += f.kos
				self.data:markDirty(f.player)
				res.totalMedals = rs.Medals
				if self.net then
					self.net:fire(f.player, "ProfileChanged", { Coins = p.Coins, Stats = p.Stats, Raid = rs, Daily = p.Daily })
				end
			end
			out[f] = res
		end
	end
	return out
end

return RaidService
