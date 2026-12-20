--!strict
-- 試合の進行。MatchId を発行し、KO/スコア、リスポーン、時間切れ、結果と報酬を扱う。
-- 途中参加・途中退出があってもスコア表は「いま参加中の人」だけで組み直すので崩れない。
local HttpService = game:GetService("HttpService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local SpecialConfig = require(Shared:WaitForChild("Config"):WaitForChild("SpecialConfig"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))

local R = GameConfig.Rewards

-- NPC は ただの table。本物の Player に .IsBot を きくと エラーになるので かならず これで しらべる
local function isBot(x: any): boolean
	return type(x) == "table" and rawget(x, "IsBot") == true
end

local MatchService = {}
MatchService.__index = MatchService

export type Participant = {
	player: any,
	UserId: number,
	Name: string,
	KOs: number,
	Downs: number,
	Score: number,
	JoinedAt: number,
	Alive: boolean,
	Health: number,
	ProtectUntil: number,
	RespawnAt: number?,
	Team: number?,
	Left: boolean,
	Special: number,
	GaugeAt: number,
	Streak: number,
	Specials: number,
	PickupsTaken: number,
	Stamps: number,
	IsBot: boolean?,
	HasFriend: boolean?,
}

export type Match = {
	MatchId: string,
	Room: any,
	StageId: string,
	StartedAt: number,
	EndsAt: number,
	Players: { [any]: Participant },
	Order: { Participant },
	Finished: boolean,
	TeamScore: { number },
	BonusOn: boolean,
	Pickups: { [number]: string },
	NextPickupAt: number,
	PickupSeq: number,
	Mode: string,
}

-- deps: { rooms, economy, data, net, arena, combat?, clock, newId }
function MatchService.new(deps: any)
	local self = setmetatable({}, MatchService)
	self.rooms = deps.rooms
	self.economy = deps.economy
	self.data = deps.data
	self.net = deps.net
	self.arena = deps.arena
	self.progress = deps.progress
	self.isFriend = deps.isFriend
	self.combat = deps.combat
	self.bots = deps.bots
	self.clock = deps.clock or os.clock
	self.newId = deps.newId or function()
		return HttpService:GenerateGUID(false)
	end
	self.matches = {} :: { [number]: Match }
	self.byPlayer = {} :: { [any]: Match }
	return self
end

-- RoomService 用の backend を返す
function MatchService:backend()
	return {
		startMatch = function(room)
			self:start(room)
		end,
		midJoin = function(room, plr)
			return self:midJoin(room, plr)
		end,
		leaveMatch = function(room, plr)
			self:leave(plr)
		end,
	}
end

function MatchService:participantOf(plr: any): (Match?, Participant?)
	local m = self.byPlayer[plr]
	if not m then
		return nil, nil
	end
	local p = m.Players[plr]
	if not p or p.Left then
		return nil, nil
	end
	return m, p
end

function MatchService:active(m: Match): { Participant }
	local out = {}
	for _, p in m.Order do
		if not p.Left then
			table.insert(out, p)
		end
	end
	return out
end

function MatchService:members(m: Match): { any }
	local out = {}
	for _, p in self:active(m) do
		table.insert(out, p.player)
	end
	return out
end

function MatchService:isEnemy(a: Participant, b: Participant): boolean
	if a == b then
		return false
	end
	if a.Team and b.Team then
		return a.Team ~= b.Team
	end
	return true
end

function MatchService:scoreRows(m: Match)
	local rows = {}
	for _, p in self:active(m) do
		table.insert(rows, { UserId = p.UserId, Name = p.Name, KOs = p.KOs, Downs = p.Downs, Score = p.Score, Team = p.Team })
	end
	table.sort(rows, function(a, b)
		if a.Score ~= b.Score then
			return a.Score > b.Score
		end
		return a.Downs < b.Downs
	end)
	return rows
end

function MatchService:teamsOn(m: Match?): boolean
	return ((m and m.Mode) or GameConfig.DefaultMode) == "Teams"
end

-- 人（NPC ではない）だけ
function MatchService:humans(m: Match): { Participant }
	local out = {}
	for _, p in self:active(m) do
		if not p.IsBot then
			table.insert(out, p)
		end
	end
	return out
end

function MatchService:_addBot(m: Match, team: number?)
	local bot = self.bots:create()
	local p = self:_add(m, bot, team)
	if self.net then
		self.net:fireList(self:members(m), "MatchEvent", { kind = "BotJoin", name = bot.Name, team = p.Team })
	end
	return p
end

function MatchService:_removeBot(m: Match, p: Participant)
	p.Left = true
	p.Alive = false
	self.byPlayer[p.player] = nil
	if self.combat then
		self.combat:forget(p.player)
	end
	if self.bots then
		self.bots:destroy(p.player)
	end
	if self.net then
		self.net:fireList(self:members(m), "MatchEvent", { kind = "BotLeft", name = p.Name, team = p.Team })
	end
end

-- NPC の数を あわせる：
--  サバイバル … NPC こみで SurvivalTotal 人に なるまで 入る（人が来たら 1体ずつ 交代）
--  チーム     … 人数の少ないチームに NPC を入れて そろえる（どちらも さいてい1人）
function MatchService:_rebalanceBots(m: Match)
	if not self.bots or m.Finished then
		return
	end
	local humans = self:humans(m)
	if #humans == 0 then
		return
	end
	local function botsOn(team: number?): { Participant }
		local out = {}
		for _, q in self:active(m) do
			if q.IsBot and (team == nil or q.Team == team) then
				table.insert(out, q)
			end
		end
		-- けすときは たおれている子 → 点の低い子 から
		table.sort(out, function(a, b)
			if a.Alive ~= b.Alive then
				return not a.Alive
			end
			return a.Score < b.Score
		end)
		return out
	end
	local function adjust(team: number?, want: number)
		local have = botsOn(team)
		while #have > want do
			self:_removeBot(m, table.remove(have, 1) :: Participant)
		end
		for _ = #have + 1, want do
			self:_addBot(m, team)
		end
	end
	if self:teamsOn(m) then
		local hc = { 0, 0 }
		for _, h in humans do
			if h.Team then
				hc[h.Team] += 1
			end
		end
		local target = math.max(hc[1], hc[2], 1)
		for t = 1, 2 do
			adjust(t, target - hc[t])
		end
	else
		adjust(nil, math.max(0, GameConfig.Bots.SurvivalTotal - #humans))
	end
end

-- いま参加中の人数（チームごと）
function MatchService:teamCounts(m: Match, except: Participant?): { number }
	local c = { 0, 0 }
	for _, q in self:active(m) do
		if q ~= except and q.Team then
			c[q.Team] += 1
		end
	end
	return c
end

function MatchService:scorePayload(m: Match)
	return { rows = self:scoreRows(m), teams = self:teamsOn(m) and { m.TeamScore[1], m.TeamScore[2] } or nil }
end

function MatchService:_broadcastScore(m: Match)
	if self.net then
		self.net:fireList(self:members(m), "Scoreboard", self:scorePayload(m))
	end
end

function MatchService:_spawn(m: Match, p: Participant)
	local now = self.clock()
	p.Alive = true
	p.Health = GameConfig.MaxHealth
	p.ProtectUntil = now + GameConfig.SpawnProtectTime
	p.RespawnAt = nil
	if self.arena then
		self.arena:spawn(p.player, m.Room.Id, GameConfig.SpawnProtectTime, p.Team)
	end
	if self.combat then
		self.combat:resetFor(p.player)
	end
	if self.net then
		self.net:fire(p.player, "Respawned", { hp = p.Health, protect = GameConfig.SpawnProtectTime })
	end
end

function MatchService:_add(m: Match, plr: any, forceTeam: number?)
	local now = self.clock()
	local existing = m.Players[plr]
	local p: Participant
	if existing then
		-- いったん抜けて戻ってきた：スコアは引き継ぐ
		p = existing
		p.Left = false
	else
		p = {
			player = plr,
			UserId = plr.UserId,
			Name = plr.DisplayName or plr.Name,
			KOs = 0,
			Downs = 0,
			Score = 0,
			JoinedAt = now,
			Alive = false,
			Health = GameConfig.MaxHealth,
			ProtectUntil = 0,
			Team = nil,
			Left = false,
			Special = 0,
			GaugeAt = now,
			Streak = 0,
			Specials = 0,
			PickupsTaken = 0,
			Stamps = 0,
			HasFriend = false,
			IsBot = isBot(plr),
		}
		m.Players[plr] = p
		table.insert(m.Order, p)
		-- なかよしボーナス：同じバトルの フレンドを さがす（Web をまつので べつスレッド）
		if self.isFriend and not isBot(plr) then
			local others = {}
			for _, q in m.Order do
				if q ~= p then
					table.insert(others, q)
				end
			end
			task.spawn(function()
				for _, q in others do
					if self.isFriend(plr, q.UserId) then
						p.HasFriend = true
						q.HasFriend = true
					end
				end
			end)
		end
	end
	if self:teamsOn(m) then
		if forceTeam then
			p.Team = forceTeam
		else
			-- 人数の少ないチームへ。同じなら NPC がいるチーム（あとで NPC と こうたい）→ 点の低いほう
			local c = self:teamCounts(m, p)
			if c[1] ~= c[2] then
				p.Team = c[1] < c[2] and 1 or 2
			else
				local nb = { 0, 0 }
				for _, q in self:active(m) do
					if q.IsBot and q.Team then
						nb[q.Team] += 1
					end
				end
				if nb[1] ~= nb[2] then
					p.Team = nb[1] > nb[2] and 1 or 2
				else
					p.Team = (m.TeamScore[1] <= m.TeamScore[2]) and 1 or 2
				end
			end
		end
	else
		p.Team = nil
	end
	self.byPlayer[plr] = m
	if self.combat then
		if isBot(plr) then
			self.combat:equip(plr, plr.WeaponId or GameConfig.StarterWeaponId)
		else
			local prof = self.data and self.data:get(plr)
			self.combat:equip(plr, prof and prof.EquippedWeaponId or GameConfig.StarterWeaponId)
		end
	end
	self:_spawn(m, p)
	if self.net then
		self.net:fire(plr, "MatchState", {
			state = "InMatch",
			matchId = m.MatchId,
			roomId = m.Room.Id,
			stageId = m.StageId,
			timeLeft = math.max(0, m.EndsAt - now),
			weaponId = self.combat and self.combat:weaponOf(plr) or nil,
			team = p.Team,
			mode = m.Mode,
		})
	end
	self:_sendGauge(p)
	return p
end

function MatchService:start(room: any): Match
	local now = self.clock()
	local m: Match = {
		MatchId = self.newId(),
		Room = room,
		StageId = room.StageId,
		StartedAt = now,
		EndsAt = now + GameConfig.MatchTime,
		Players = {},
		Order = {},
		Finished = false,
		TeamScore = { 0, 0 },
		BonusOn = false,
		Pickups = {},
		NextPickupAt = now + GameConfig.Pickups.FirstDelay,
		PickupSeq = 0,
		Mode = room.Mode or GameConfig.DefaultMode,
	}
	room.MatchId = m.MatchId
	room.StateEnds = m.EndsAt
	self.matches[room.Id] = m
	if self.arena then
		self.arena:prepare(room.Id, room.StageId)
	end
	-- チームは毎回ランダムに分ける
	local order = table.clone(room.Members)
	for i = #order, 2, -1 do
		local j = math.random(1, i)
		order[i], order[j] = order[j], order[i]
	end
	for _, plr in order do
		self:_add(m, plr)
	end
	self:_rebalanceBots(m)
	self:_broadcastScore(m)
	return m
end

function MatchService:midJoin(room: any, plr: any): (boolean, string?)
	local m = self.matches[room.Id]
	if not m or m.Finished then
		return false, "MATCH_ENDING"
	end
	if m.EndsAt - self.clock() < GameConfig.MidJoinMinRemaining then
		return false, "MATCH_ENDING"
	end
	-- RoomService がメンバー追加した直後に実体化する
	task.defer(function()
		if self.matches[room.Id] == m and not m.Finished and table.find(room.Members, plr) then
			self:_add(m, plr)
			self:_rebalanceBots(m)
			self:_broadcastScore(m)
		end
	end)
	return true
end

function MatchService:leave(plr: any)
	local m = self.byPlayer[plr]
	if not m then
		return
	end
	self.byPlayer[plr] = nil
	local p = m.Players[plr]
	if p then
		p.Left = true
		p.Alive = false
	end
	if self.combat then
		self.combat:forget(plr)
	end
	if self.arena and (typeof(plr) ~= "Instance" or plr.Parent) then
		self.arena:returnToLobby(plr)
	end
	if self.net then
		self.net:fire(plr, "MatchState", { state = "Left" })
	end
	if m.Finished then
		return
	end
	if self.bots then
		-- NPC がいるときは 人が 1人でも のこっていれば つづける
		if #self:humans(m) == 0 then
			self:finish(m, "not_enough")
			return
		end
		self:_rebalanceBots(m)
		self:_broadcastScore(m)
		return
	end
	if #self:active(m) < GameConfig.MinPlayers then
		self:_broadcastScore(m)
		self:finish(m, "not_enough")
		return
	end
	-- チームが空になったら、多いチームから1人うつってもらう
	if self:teamsOn(m) then
		local c = self:teamCounts(m)
		local empty = (c[1] == 0 and 1) or (c[2] == 0 and 2) or nil
		if empty then
			local mover: Participant? = nil
			for _, q in self:active(m) do
				if q.Team ~= empty and (not mover or q.JoinedAt > mover.JoinedAt) then
					mover = q
				end
			end
			if mover then
				mover.Team = empty
				self:_spawn(m, mover)
				if self.net then
					local t = GameConfig.Teams[empty]
					self.net:fire(mover.player, "MatchState", {
						state = "TeamChanged",
						team = empty,
					})
					self.net:fire(mover.player, "Notice", { text = ("人数をそろえるため %s に うつったよ！"):format(t.Name) })
				end
			end
		end
	end
	self:_broadcastScore(m)
end

-- CombatService から呼ばれる（検証済みのダメージ）。戻り値: 与えたダメージ, KOしたか
function MatchService:damage(attacker: any, victim: any, amount: number, noGauge: boolean?): (number, boolean)
	local m, a = self:participantOf(attacker)
	local m2, v = self:participantOf(victim)
	if not m or m ~= m2 or not a or not v or m.Finished then
		return 0, false
	end
	if not a.Alive or not v.Alive or not self:isEnemy(a, v) then
		return 0, false
	end
	local now = self.clock()
	if now < v.ProtectUntil then
		return 0, false
	end
	local dealt = math.min(v.Health, amount)
	v.Health -= dealt
	if not noGauge then
		self:addGauge(a, dealt * SpecialConfig.GainPerDamage)
	end
	self:addGauge(v, dealt * SpecialConfig.GainPerHurt)
	if v.Health > 0 then
		return dealt, false
	end
	-- ぽんっ（KO）
	v.Alive = false
	v.Downs += 1
	v.RespawnAt = now + GameConfig.RespawnTime
	-- 点数：ボーナスタイムは2点、連続ぽんっ中の子を止めたら +1
	local pts = m.BonusOn and GameConfig.BonusPoints or 1
	local victimStreak = v.Streak
	local shutdown = victimStreak >= GameConfig.ShutdownStreak
	if shutdown then
		pts += 1
	end
	a.Streak += 1
	v.Streak = 0
	a.KOs += 1
	a.Score += pts
	if not noGauge then
		self:addGauge(a, SpecialConfig.GainPerKO)
	end
	if self:teamsOn(m) and a.Team then
		m.TeamScore[a.Team] += pts
	end
	if self.arena then
		self.arena:popDown(victim)
	end
	if self.net then
		self.net:fireList(self:members(m), "KOFeed", { by = a.UserId, byName = a.Name, byTeam = a.Team, who = v.UserId, whoName = v.Name, whoTeam = v.Team, respawn = GameConfig.RespawnTime, pts = pts, streak = a.Streak, shutdown = shutdown and victimStreak or nil, bonus = m.BonusOn, teams = self:teamsOn(m) and { m.TeamScore[1], m.TeamScore[2] } or nil })
	end
	self:_broadcastScore(m)
	return dealt, true
end

---------------------------------------------------------------- 奥義ゲージ
function MatchService:_sendGauge(p: Participant)
	if self.net then
		self.net:fire(p.player, "SpecialGauge", { v = math.floor(p.Special), max = SpecialConfig.Max })
	end
end

function MatchService:addGauge(p: Participant, amount: number)
	if amount <= 0 or p.Left then
		return
	end
	local before = p.Special
	p.Special = math.min(SpecialConfig.Max, p.Special + amount)
	-- 通信をへらす：5 きざみ か 満タンのときだけ知らせる
	if math.floor(before / 5) ~= math.floor(p.Special / 5) or (p.Special >= SpecialConfig.Max and before < SpecialConfig.Max) then
		self:_sendGauge(p)
	end
end

-- 満タンなら 0 にもどして true
function MatchService:takeSpecial(p: Participant): boolean
	if p.Special < SpecialConfig.Max then
		return false
	end
	p.Special = 0
	p.Specials += 1
	self:_sendGauge(p)
	return true
end

---------------------------------------------------------------- ステージのアイテム
function MatchService:_tickPickups(m: Match, now: number)
	local cfg = GameConfig.Pickups
	if now < m.NextPickupAt then
		return
	end
	m.NextPickupAt = now + cfg.Interval
	local n = 0
	for _ in m.Pickups do
		n += 1
	end
	if n >= cfg.Max then
		return
	end
	local total = 0
	for _, k in cfg.Kinds do
		total += k.Weight
	end
	local r = math.random() * total
	local kind = cfg.Kinds[1].Id
	for _, k in cfg.Kinds do
		r -= k.Weight
		if r <= 0 then
			kind = k.Id
			break
		end
	end
	m.PickupSeq += 1
	local id = m.PickupSeq
	m.Pickups[id] = kind
	if self.arena and self.arena.spawnPickup then
		self.arena:spawnPickup(m.Room.Id, id, kind)
	end
end

local function kindDef(id: string): any
	for _, k in GameConfig.Pickups.Kinds do
		if k.Id == id then
			return k
		end
	end
	return nil
end

-- アイテムにさわった（サーバーの Touched から）。ok を返す
function MatchService:pickup(plr: any, roomId: number, id: number): boolean
	local m, p = self:participantOf(plr)
	if not m or not p or m.Finished or m.Room.Id ~= roomId or not p.Alive then
		return false
	end
	local kind = m.Pickups[id]
	local k = kind and kindDef(kind)
	if not k then
		return false
	end
	m.Pickups[id] = nil
	p.PickupsTaken += 1
	local hp = nil
	if kind == "Heal" then
		p.Health = math.min(GameConfig.MaxHealth, p.Health + k.Amount)
		hp = p.Health
	elseif kind == "Speed" then
		if self.arena and self.arena.setSpeed then
			self.arena:setSpeed(plr, k.WalkSpeed, k.Secs)
		end
	elseif kind == "Gauge" then
		self:addGauge(p, k.Amount)
		self:_sendGauge(p)
	end
	if self.arena and self.arena.removePickup then
		self.arena:removePickup(roomId, id)
	end
	if self.net then
		self.net:fire(plr, "MatchEvent", { kind = "Pickup", item = kind, hp = hp, secs = k.Secs })
		self.net:fireList(self:members(m), "MatchEvent", { kind = "PickupGone", id = id, by = p.UserId, item = kind })
	end
	return true
end

function MatchService:countStamp(plr: any)
	local _, p = self:participantOf(plr)
	if p then
		p.Stamps += 1
	end
end

-- MVP（いろいろな賞。1位じゃなくても ほめられる）
function MatchService:awards(m: Match): { any }
	local defs = {
		{ Id = "KO", Name = "ぽんっ王", field = "KOs" },
		{ Id = "Special", Name = "おうぎマスター", field = "Specials" },
		{ Id = "Pickup", Name = "アイテムハンター", field = "PickupsTaken" },
		{ Id = "Friendly", Name = "なかよしで賞", field = "Stamps" },
	}
	local out = {}
	for _, d in defs do
		local best, bv = nil, 0
		for _, p in self:humans(m) do
			local v = (p :: any)[d.field] or 0
			if v > bv then
				best, bv = p, v
			end
		end
		if best then
			table.insert(out, { Id = d.Id, Name = d.Name, UserId = best.UserId, Who = best.Name, Value = bv })
		end
	end
	return out
end

function MatchService:tick()
	local now = self.clock()
	for _, m in self.matches do
		if not m.Finished then
			for _, p in self:active(m) do
				if not p.Alive and p.RespawnAt and now >= p.RespawnAt then
					self:_spawn(m, p)
				end
				local dt = now - (p.GaugeAt or now)
				p.GaugeAt = now
				if p.Alive and dt > 0 and dt < 5 then
					self:addGauge(p, dt * SpecialConfig.GainPerSec)
				end
			end
			if not m.BonusOn and now >= m.EndsAt - GameConfig.BonusTime then
				m.BonusOn = true
				if self.net then
					self.net:fireList(self:members(m), "MatchEvent", { kind = "Bonus", secs = GameConfig.BonusTime, pts = GameConfig.BonusPoints })
				end
			end
			self:_tickPickups(m, now)
			if now >= m.EndsAt then
				self:finish(m, "time")
			end
		end
	end
end

function MatchService:computeRewards(m: Match)
	local now = self.clock()
	local rows = {}
	for _, p in self:active(m) do
		table.insert(rows, p)
	end
	table.sort(rows, function(a, b)
		if a.Score ~= b.Score then
			return a.Score > b.Score
		end
		if a.Downs ~= b.Downs then
			return a.Downs < b.Downs
		end
		return a.JoinedAt < b.JoinedAt
	end)
	local winner = self:winnerTeam(m)
	local out = {}
	for i, p in rows do
		local played = now - p.JoinedAt
		local reward = R.Participation
		local teamBonus = 0
		if played >= R.MinPlaySeconds then
			reward += R.Placement[i] or 0
			reward += math.min(p.KOs * R.PerKO, R.KOCap)
			if self:teamsOn(m) then
				if winner == 0 then
					teamBonus = R.TeamDraw
				elseif p.Team == winner then
					teamBonus = R.TeamWin
				end
			end
		end
		reward += teamBonus
		local friendBonus = 0
		if (p :: any).HasFriend then
			friendBonus = math.floor(reward * (GameConfig.FriendBonus or 0))
			reward += friendBonus
		end
		table.insert(out, { p = p, Rank = i, Reward = reward, TeamBonus = teamBonus, FriendBonus = friendBonus })
	end
	return out, winner
end

-- 勝ったチーム（1/2）、引き分けは 0、チーム戦でなければ nil
function MatchService:winnerTeam(m: Match): number?
	if not self:teamsOn(m) then
		return nil
	end
	if m.TeamScore[1] > m.TeamScore[2] then
		return 1
	elseif m.TeamScore[2] > m.TeamScore[1] then
		return 2
	end
	return 0
end

function MatchService:finish(m: Match, reason: string)
	if m.Finished then
		return
	end
	m.Finished = true
	local results = {}
	local rewards, winner = self:computeRewards(m)
	for _, r in rewards do
		local p = r.p
		local claimed = false
		if self.economy and not p.IsBot then
			claimed = self.economy:grantMatchReward(p.player, m.MatchId, r.Reward, function(prof)
				prof.Stats.Matches += 1
				prof.Stats.KOs += p.KOs
				if (winner and winner ~= 0 and p.Team == winner) or (not winner and r.Rank == 1) then
					prof.Stats.Wins += 1
				end
			end)
		end
		local xp = nil
		if claimed and self.progress then
			local won = (winner and winner ~= 0 and p.Team == winner) or (not winner and r.Rank == 1)
			xp = self.progress:onMatch(p.player, { KOs = p.KOs, Specials = p.Specials, Pickups = p.PickupsTaken, Won = won })
		end
		table.insert(results, {
			IsBot = p.IsBot,
			Xp = xp,
			UserId = p.UserId,
			Name = p.Name,
			KOs = p.KOs,
			Downs = p.Downs,
			Score = p.Score,
			Rank = r.Rank,
			Reward = r.Reward,
			TeamBonus = r.TeamBonus,
			FriendBonus = r.FriendBonus,
			Team = p.Team,
			Claimed = claimed,
		})
	end
	if self.arena and self.arena.clearPickups then
		self.arena:clearPickups(m.Room.Id)
	end
	local members = self:members(m)
	for _, plr in members do
		self.byPlayer[plr] = nil
		if self.combat then
			self.combat:forget(plr)
		end
		if isBot(plr) then
			if self.bots then
				self.bots:destroy(plr)
			end
		elseif self.arena then
			self.arena:returnToLobby(plr)
		end
	end
	-- 勝った子は よろこびポーズ（チーム戦は かったチーム、ちがえば 1〜3位）
	if self.arena and self.arena.celebrate then
		for _, r in rewards do
			local q = r.p
			local won = (winner and winner ~= 0 and q.Team == winner) or (not winner and r.Rank <= 3)
			if won and not q.Left then
				task.delay(0.6, function()
					self.arena:celebrate(q.player)
				end)
			end
		end
	end
	if self.net then
		self.net:fireList(members, "MatchState", { state = "Results", matchId = m.MatchId, reason = reason, results = results, winner = winner, awards = self:awards(m), teams = self:teamsOn(m) and { m.TeamScore[1], m.TeamScore[2] } or nil })
	end
	self.matches[m.Room.Id] = nil
	if self.rooms then
		self.rooms:matchEnded(m.Room)
	end
	return results
end

return MatchService
