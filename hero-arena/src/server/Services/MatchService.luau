--!strict
-- しあいの ながれ：「たたかう」の 列 → 会場を 作る → カウントダウン → ストック制バトル → 結果・ほうび → ロビーへ
local HttpService = game:GetService("HttpService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local EventConfig = require(Shared:WaitForChild("Config"):WaitForChild("EventConfig"))
local StageConfig = require(Shared:WaitForChild("Config"):WaitForChild("StageConfig"))
local RaidConfig = require(Shared:WaitForChild("Config"):WaitForChild("RaidConfig"))
local TwistConfig = require(Shared:WaitForChild("Config"):WaitForChild("TwistConfig"))
local GiantConfig = require(Shared:WaitForChild("Config"):WaitForChild("GiantConfig"))
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local BossConfig = require(Shared:WaitForChild("Config"):WaitForChild("BossConfig"))

local M = GameConfig.Match
local R = GameConfig.Rewards

local MatchService = {}
MatchService.__index = MatchService
local TUTOR_DMG = 24 -- これだけ 当てたら れんしゅう おわり

export type Match = {
	id: string,
	slot: number,
	center: Vector3,
	stage: any,
	fighters: { any },
	humans: { any },
	bots: { any },
	state: string, -- "countdown" | "fight" | "done"
	startAt: number,
	endsAt: number,
	outOrder: { any },
	teams: boolean?, -- 2対2（赤・青）
	winTeam: string?,
	gone: { any }, -- とちゅうで 観戦を やめて ロビーへ もどった 人
	headcount: number, -- はじまった ときの 人間の 数
	roomId: number?,
	tutor: boolean?,
	story: any?, -- { chapter, stage, player }
	raid: any?, -- { cfg, boss, won }
	twist: string?, -- 今日のルール
	giant: any?, -- 巨大戦 { boss, down }
	farm: any?, -- { total, pops, coinsBy }
}

-- deps: { net, clock, fighters, bots, stages, data, onReturn = (plr) -> () }
function MatchService.new(deps: any)
	local self = setmetatable({}, MatchService)
	self.net = deps.net
	self.clock = deps.clock or os.clock
	self.fighters = deps.fighters
	self.bots = deps.bots
	self.stages = deps.stages
	self.data = deps.data
	self.onReturn = deps.onReturn
	self.onFinish = deps.onFinish
	self.onStory = deps.onStory
	self.onMastery = deps.onMastery
	self.onRaid = deps.onRaid
	self.onFarm = deps.onFarm
	self.onQuit = deps.onQuit
	self.quitting = {} :: { [any]: any } -- 退会して じぶんだけ リザルトを 見ている 人 → { f, untilAt }
	self.queue = {} :: { any }
	self.queueEnds = nil :: number?
	self.matches = {} :: { [number]: Match }
	self.byFighter = {} :: { [any]: Match }
	self.newId = deps.newId or function()
		return HttpService:GenerateGUID(false)
	end
	self.isFriends = deps.isFriends -- (plrA, plrB) -> boolean（まつ かも）
	return self
end

----------------------------------------------------------------- 列
function MatchService:inQueue(plr: any): boolean
	return table.find(self.queue, plr) ~= nil
end

function MatchService:join(plr: any): (boolean, string?)
	if self:matchOf(plr) then
		return false, "IN_MATCH"
	end
	if self:inQueue(plr) then
		return true
	end
	table.insert(self.queue, plr)
	if not self.queueEnds then
		self.queueEnds = self.clock() + M.QueueWait
	end
	self:_sendQueue()
	return true
end

function MatchService:leaveQueue(plr: any)
	local i = table.find(self.queue, plr)
	if i then
		table.remove(self.queue, i)
	end
	if #self.queue == 0 then
		self.queueEnds = nil
	end
	self:_sendQueue()
end

function MatchService:_sendQueue()
	if not self.net then
		return
	end
	local left = self.queueEnds and math.max(0, self.queueEnds - self.clock()) or nil
	for _, plr in self.queue do
		self.net:fire(plr, "Queue", { inQueue = true, count = #self.queue, size = M.Size, left = left })
	end
end

function MatchService:matchOf(plr: any): Match?
	local f = self.fighters:get(plr)
	return f and self.byFighter[f] or nil
end

function MatchService:_freeSlot(): number?
	-- 「すぐ遊ぶ」の 会場：対戦の へや（1〜4）とは べつの 番号（5〜）
	local first = GameConfig.Rooms.Count
	for i = first + 1, first + M.Arenas do
		if not self.matches[i] then
			return i
		end
	end
	return nil
end

----------------------------------------------------------------- はじめる
-- opts: { slot, stageId, size, bots, roomId }
function MatchService:start(players: { any }, opts: any?): Match?
	opts = opts or {}
	local slot = opts.slot or self:_freeSlot()
	if not slot or self.matches[slot] then
		return nil
	end
	local stage = StageConfig.get(opts.stageId) or StageConfig.List[math.random(#StageConfig.List)]
	if stage.Id == "lobby" then
		stage = StageConfig.List[1]
	end
	local size = opts.size or M.Size
	local useBots = opts.bots ~= false
	local center = StageConfig.arenaCenter(slot)
	if self.stages then
		center, stage = self.stages:prepare(slot, stage.Id)
	end
	local now = self.clock()
	local m: Match = {
		id = self.newId(),
		slot = slot,
		center = center,
		stage = stage,
		fighters = {},
		humans = {},
		bots = {},
		state = "countdown",
		startAt = now + M.Countdown + (opts.story and (M.StoryIntro or 0) or 0),
		endsAt = now + M.Countdown + (opts.story and (M.StoryIntro or 0) or 0) + (opts.time or M.Time),
		outOrder = {},
		gone = {},
		headcount = #players,
		roomId = opts.roomId,
		diff = opts.diff,
		story = opts.story,
		tutor = opts.tutor,
		items = opts.items == true,
		hazards = opts.hazards == true, -- ステージの 仕掛け
		twist = opts.twist,
		teams = opts.teams ~= nil or opts.giant ~= nil,
		giant = opts.giant and { boss = nil, down = false } or nil,
		raid = opts.raid and { cfg = opts.raid, boss = nil, won = false } or nil,
		farm = opts.farm and { total = 0, pops = setmetatable({}, { __mode = "k" }), coinsBy = setmetatable({}, { __mode = "k" }) } or nil,
	}
	self.matches[slot] = m
	local k = 0
	local function enter(f: any)
		k += 1
		self.fighters:setArena(f, slot, center, stage)
		f.stocks = M.Stocks
		f.meter = 0
		f.kos = 0
		f.falls = 0
		;(f :: any).dealt, (f :: any).bestCombo = 0, 0
		f.frozen = true
		f.spawnIndex = k
		self.byFighter[f] = m
		table.insert(m.fighters, f)
		self.fighters:respawn(f, k)
	end
	for _, plr in players do
		local f = self.fighters:get(plr)
		if f then
			table.insert(m.humans, plr)
			enter(f)
			f.stocks = opts.playerStocks or M.Stocks
			f.team = (opts.raid or opts.farm) and "hero" or nil
			if opts.teams then
				f.team = opts.teams[plr] == 2 and "blue" or "red"
			elseif opts.giant then
				-- 巨大戦：赤 = 巨大、青 = 3人
				f.team = plr == opts.giant.plr and "red" or "blue"
				f.stocks = GiantConfig.HeroStocks
				if f.team == "red" then
					m.giant.boss = f
				end
			end
			f.kbMul = opts.playerLaunch -- ストーリーだけ（ほかの 試合では nil に もどる）
			if opts.farm or opts.tutor then
				-- スライム・ラッシュ：おちても なんども でなおせる
				f.stocks = nil
			end
		end
	end
	;(m :: any).roster = {}
	for _, f in m.fighters do
		table.insert((m :: any).roster, { id = f.id, team = f.team })
	end
	-- 友だちどうし？（Roblox に きくので 別の すじで。おわるまでに わかれば ボーナス）
	if self.isFriends and #m.humans > 1 then
		local hs = table.clone(m.humans)
		task.spawn(function()
			for a = 1, #hs do
				for b = a + 1, #hs do
					local ok, fr = pcall(self.isFriends, hs[a], hs[b])
					if ok and fr then
						m.friends = m.friends or {}
						m.friends[hs[a]] = true
						m.friends[hs[b]] = true
					end
				end
			end
		end)
	end
	-- ストーリー：きまった あいて（よわめ）
	if self.bots and opts.foes then
		for _, foe in opts.foes do
			local bot = self.bots:create(foe.Job)
			bot.skill = foe.Skill
			if foe.Model then
				self.bots:dress(bot, foe.Model)
			end
			if foe.Name then
				bot.DisplayName = foe.Name
				local h = bot.Character and bot.Character:FindFirstChildOfClass("Humanoid")
				if h then
					h.DisplayName = foe.Name
				end
			end
			table.insert(m.bots, bot)
			local f = self.fighters:add(bot, bot.job, slot, center, stage)
			enter(f)
			f.stocks = foe.Stocks or 1
			f.dmgMul = opts.foeDamage
			f.kbMul = opts.foeLaunch
			if opts.tutor then
				bot.ai = "dummy" -- れんしゅうの あいだは 立って いるだけ
				f.kbMul = 0.4
			end
			f.boss = foe.Boss == true
			f.face = foe.Model
			if foe.Model then
				f.meter = BossConfig.Meter
				local bc = BossConfig.get(foe.Model)
				f.evo = bc and bc.Fx or nil -- わざの 色
			end
		end
		useBots = false
	end
	-- レイド：たりない なかまは NPC、さいごに 巨大ボス
	if self.bots and opts.raid then
		local cfg = opts.raid
		while #m.fighters < size do
			local bot = self.bots:create()
			table.insert(m.bots, bot)
			local f = self.fighters:add(bot, bot.job, slot, center, stage)
			enter(f)
			f.team = "hero"
			f.dmgMul = RaidConfig.AllyDamage
		end
		local bot = self.bots:createBoss(cfg)
		table.insert(m.bots, bot)
		local f = self.fighters:add(bot, bot.job, slot, center, stage)
		enter(f)
		f.team = "boss"
		f.stocks = nil
		f.hurtR = RaidConfig.HurtR
		local hp = RaidConfig.maxHp(cfg, #m.humans)
		f.raidBoss = { hp = hp, maxHp = hp, dmgBy = setmetatable({}, { __mode = "k" }), weight = cfg.Weight, maxStun = RaidConfig.MaxStun, bossId = cfg.Id, enraged = false }
		local root = self.fighters:rootOf(f)
		if root then
			root.CFrame = CFrame.lookAt(center + Vector3.new(12, 10, 0), center + Vector3.new(11, 10, 0))
		end
		f.facing = -1
		m.raid.boss = f
		useBots = false
	end
	-- たりない 人数は NPC
	if self.bots and useBots then
		while #m.fighters < size do
			local bot = self.bots:create()
			table.insert(m.bots, bot)
			local f = self.fighters:add(bot, bot.job, slot, center, stage)
			enter(f)
			if opts.teams then
				-- 人の 少ない チームへ
				local red, blue = 0, 0
				for _, o in m.fighters do
					red += o.team == "red" and 1 or 0
					blue += o.team == "blue" and 1 or 0
				end
				f.team = red <= blue and "red" or "blue"
			elseif opts.giant then
				f.team = m.giant.boss and "blue" or "red"
				f.stocks = GiantConfig.HeroStocks
				m.giant.boss = m.giant.boss or f
			end
		end
	end
	local gf = m.giant and m.giant.boss
	if gf then
		self:_setGiant(m, gf, GiantConfig.maxHp(#m.fighters - 1))
		self.fighters:respawn(gf, gf.spawnIndex)
	end
	if self.net then
		self.net:fireList(m.humans, "MatchState", { state = "countdown", twist = opts.twist, giant = gf and { id = gf.id, name = gf.name } or nil, t = M.Countdown + (opts.story and (M.StoryIntro or 0) or 0), time = opts.time or M.Time, stageId = stage.Id, stageName = opts.title or stage.Name, center = center, slot = slot, story = opts.story ~= nil, tutor = opts.tutor, chapter = opts.story and opts.story.chapter or nil, raid = opts.raid and opts.raid.Id or nil, farm = opts.farm and true or nil, teams = m.teams or nil, diff = opts.diff })
	end
	self:_twist(m, now, 0)
	self.fighters:markDirty(slot)
	return m
end

-- 今日のルール：全員に おなじ ききめを かけつづける（でなおした あとも・とちゅうで 入った NPC にも）
function MatchService:_twist(m: any, now: number, dt: number)
	local id = m.twist
	if not id then
		return
	end
	local fight = m.state == "fight"
	for _, f in m.fighters do
		local fa = f :: any
		if f.out or f.dead then
			continue
		end
		if id == "pinch" then
			if not fa.startPct then
				fa.startPct = TwistConfig.StartPct
				f.pct = math.max(f.pct, TwistConfig.StartPct)
				self.fighters:markDirty(m.slot)
			end
		elseif id == "moon" then
			local root = self.fighters:rootOf(f)
			local up = root and root:FindFirstChild("HA_Moon") :: VectorForce?
			if root and not up then
				local at = root:FindFirstChild("RootAttachment") or root:FindFirstChildOfClass("Attachment")
				if not at then
					at = Instance.new("Attachment")
					at.Parent = root
				end
				up = Instance.new("VectorForce")
				up.Name = "HA_Moon"
				up.ApplyAtCenterOfMass = true
				up.RelativeTo = Enum.ActuatorRelativeTo.World
				up.Attachment0 = at
				up.Parent = root
			end
			if root and up then
				local k = root.AssemblyMass * workspace.Gravity * TwistConfig.Lift
				if math.abs(up.Force.Y - k) > k * 0.02 then
					up.Force = Vector3.new(0, k, 0)
				end
			end
		elseif fight and id == "morph" then
			if not fa.powerUntil or fa.powerUntil < now + 1 then
				self.fighters:itemPower(f, math.max(2, m.endsAt - now + 1))
			end
		elseif fight and id == "speed" then
			if not fa.itSpeed and not fa.itPower then
				fa.itSpeed = m.endsAt + 1
				self.fighters:markDirty(m.slot)
			end
		elseif fight and id == "ult" and dt > 0 then
			local old = f.meter
			f.meter = math.min(JobConfig.Ult.Max, old + JobConfig.Ult.Max * dt / TwistConfig.UltTime)
			if math.floor(f.meter / 10) ~= math.floor(old / 10) then
				self.fighters:markDirty(m.slot)
			end
		end
	end
end

-- 巨大の 役に する（見た目は onGiant … ServerInit）
function MatchService:_setGiant(m: any, f: any, maxHp: number, hp: number?)
	m.giant.boss = f
	f.team = "red"
	f.giant = true
	f.stocks = nil
	f.hurtR = GiantConfig.HurtR
	f.dmgMul = GiantConfig.DmgMul
	f.raidBoss = { giant = true, hp = hp or maxHp, maxHp = maxHp, dmgBy = setmetatable({}, { __mode = "k" }), weight = GiantConfig.Weight, maxStun = GiantConfig.MaxStun }
	if self.onGiant then
		self.onGiant(f, true, m.state == "countdown" and math.max(0, m.startAt - self.clock() - GiantConfig.GrowAt) or 0)
	end
end

function MatchService:_endGiant(f: any)
	if not f.giant then
		return
	end
	f.giant, f.hurtR, f.dmgMul, f.raidBoss = nil, nil, nil, nil
	if self.onGiant then
		self.onGiant(f, false, 0)
	end
end

----------------------------------------------------------------- KO
function MatchService:onKO(f: any, by: any?)
	local m = self.byFighter[f]
	if not m or m.state ~= "fight" then
		return
	end
	-- NPC は KO を とったら たまに ちょうはつ／スタンプ
	if by and by.isBot and math.random() < 0.35 then
		local pick = ({ "s_gg", "s_lol", "s_nice", "t_flex", "t_cool", "t_come" })[math.random(1, 6)]
		task.delay(0.4, function()
			pcall(function()
				self.fighters:emote(by.player, pick)
			end)
		end)
	end
	if m.farm or (m.tutor and not f.isBot) then
		-- スライム・ラッシュ・はじめての ステージ：ストックは へらない（すぐ でなおす）
		return
	end
	f.stocks = math.max(0, (f.stocks or 1) - 1)
	if f.stocks <= 0 then
		f.out = true
		table.insert(m.outOrder, f)
		-- プレイヤーは その場で 観戦（見えない ところで まつ。ロビーへは「ロビーへ戻る」か 試合の おわりで）
		if not f.isBot and self.net then
			self.net:fire(f.player, "MatchState", { state = "out", rank = not m.teams and #m.fighters - #m.outOrder + 1 or nil, spectate = true })
		end
		-- 人間が ぜんいん やられたら、NPC だけで つづけない（すぐ おわる）
		if not f.isBot and self:_humansAlive(m) == 0 and m.state == "fight" then
			task.delay(1.2, function()
				self:finish(m, m.raid and "wipe" or "last")
			end)
			return
		end
		if m.raid then
			-- レイド：なかまが ぜんいん やられたら まけ
			if self:_heroesAlive(m) == 0 then
				task.delay(1.2, function()
					self:finish(m, "wipe")
				end)
			end
		elseif self:_alive(m) <= 1 or self:_teamDown(m) then
			task.delay(1.2, function()
				self:finish(m, "last")
			end)
		end
	end
end

-- まだ たたかっている 人間（観戦中・ぬけた 人は かぞえない）
function MatchService:_humansAlive(m: Match): number
	local n = 0
	for _, plr in m.humans do
		local f = self.fighters:get(plr)
		if f and self.byFighter[f] == m and not f.out then
			n += 1
		end
	end
	return n
end

-- 観戦を やめて ロビーへ（試合は つづく）
function MatchService:leaveSpectate(plr: any): boolean
	local f = self.fighters:get(plr)
	local m = f and self.byFighter[f]
	if not m or not f.out or m.state == "done" then
		return false
	end
	-- 試合には「きろく」だけ のこす（じゅんいと ほうびは おわった ときに 1回だけ）
	local rec = { left = true, player = plr, isBot = false, id = f.id, name = f.name, job = f.job, kos = f.kos, falls = f.falls, pct = f.pct, stocks = 0, out = true, team = f.team }
	for _, list in { m.fighters, m.outOrder } do
		local i = table.find(list, f)
		if i then
			list[i] = rec
		end
	end
	local rb = m.raid and m.raid.boss and m.raid.boss.raidBoss
	if rb then
		rb.dmgBy[rec] = rb.dmgBy[f]
	end
	local hi = table.find(m.humans, plr)
	if hi then
		table.remove(m.humans, hi)
	end
	table.insert(m.gone, plr)
	self.byFighter[f] = nil
	self:_toLobby(f)
	if self.net then
		self.net:fire(plr, "MatchState", { state = "lobby" })
	end
	if m.state == "fight" and #self:_humansIn(m) == 0 then
		task.defer(function()
			self:finish(m, "empty")
		end)
	end
	return true
end

----------------------------------------------------------------- 退会（とちゅうで やめる）
-- その人だけ すぐ リザルト（ほうび なし）→ OK で ロビーへ。あいた 席には NPC が 入る
function MatchService:quit(plr: any): boolean
	local f = self.fighters:get(plr)
	local m = f and self.byFighter[f]
	if not f or not m or m.state == "done" or self.quitting[plr] then
		return false
	end
	local wasOut = f.out == true
	local stocks = f.stocks
	local grb = f.giant and f.raidBoss
	self:_endGiant(f)
	local bp = self:_quitRank(m, f)
	-- しあいから はずす
	local i = table.find(m.fighters, f)
	if i then
		table.remove(m.fighters, i)
	end
	local hi = table.find(m.humans, plr)
	if hi then
		table.remove(m.humans, hi)
	end
	self.byFighter[f] = nil
	-- その場で 見えない ところに かくして まつ（ロビーへは OK を おしてから）
	local row = { rank = 0, id = f.id, name = f.name, job = f.job, kos = f.kos, falls = f.falls, coins = 0, bp = bp, quit = true }
	self.fighters:setArena(f, "quit:" .. tostring(f.id), m.center, m.stage)
	f.dead = true
	f.out = true
	f.frozen = true
	f.attack = nil
	f.respawnAt = nil
	local root = self.fighters:rootOf(f)
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
		root.Anchored = true
		root.CFrame = CFrame.new(m.center + Vector3.new(0, 300, 40))
	end
	self.quitting[plr] = { f = f, untilAt = self.clock() + GameConfig.Match.ResultsMax }
	if self.net then
		self.net:fire(plr, "Results", { rows = { row }, why = "quit", quit = true, stageName = m.stage.Name, myId = plr.UserId })
		self.net:fire(plr, "MatchState", { state = "results", t = GameConfig.Match.ResultsMax, hold = true, quit = true })
	end
	-- あいた 席には NPC（まだ たたかって いた 人だけ。ストーリー・スライムは なし）
	if not wasOut and self.bots and not m.story and not m.farm then
		local bot = self.bots:create(f.job)
		table.insert(m.bots, bot)
		local nf = self.fighters:add(bot, bot.job, m.slot, m.center, m.stage)
		nf.meter = 0
		nf.kos = 0
		nf.falls = 0
		nf.spawnIndex = f.spawnIndex
		nf.stocks = stocks
		if m.raid then
			nf.team = "hero"
			nf.dmgMul = RaidConfig.AllyDamage
		elseif m.teams then
			nf.team = f.team
		end
		if grb and m.giant then
			self:_setGiant(m, nf, grb.maxHp, grb.hp) -- 巨大の 役も HP も ひきつぐ
		end
		nf.frozen = m.state == "countdown"
		self.byFighter[nf] = m
		table.insert(m.fighters, nf)
		self.fighters:respawn(nf, f.spawnIndex or 1)
		if self.net then
			self.net:fireList(m.humans, "Notice", { fmt = "%sが抜けた。NPCが入ったよ", args = { f.name } })
		end
	end
	if self.onQuit then
		self.onQuit(plr, m)
	end
	-- のこりの 人で つづけられる？
	if m.state == "fight" then
		if #self:_humansIn(m) == 0 then
			task.defer(function()
				self:finish(m, "empty")
			end)
		elseif self:_humansAlive(m) == 0 then
			task.delay(1.2, function()
				self:finish(m, m.raid and "wipe" or "last")
			end)
		elseif not m.raid and not m.farm and (self:_alive(m) <= 1 or self:_teamDown(m)) then
			task.delay(1.2, function()
				self:finish(m, "last")
			end)
		end
	end
	return true
end

-- とちゅうで ぬけた 人の BP：まだ たたかえるのに ぬけたら さいかい あつかい（負けそうな ときの にげどく ぼうし）
function MatchService:_quitRank(m: Match, f: any): number?
	if not self.rank or f.isBot or m.story or m.raid or m.farm or (m :: any).giant or (m :: any).twist or m.state == "done" then
		return nil
	end
	local at = f.out and table.find(m.outOrder, f)
	return self.rank:award(f.player, at and #m.fighters - at + 1 or 4, 0, m.headcount <= 1, self:_foes(m, f), at ~= nil and at ~= false)
end

-- 相手だった 人間の id（はじまった ときの 顔ぶれ。とちゅうで ぬけた 人も）。チーム戦は 相手チームだけ
function MatchService:_foes(m: any, f: any): { number }
	local out = {}
	for _, r in m.roster or {} do
		if r.id ~= f.id and not (m.teams and r.team == f.team) then
			table.insert(out, r.id)
		end
	end
	return out
end

-- 退会した 人の OK（または 時間ぎれ）→ ロビーへ
function MatchService:_quitDone(plr: any)
	local q = self.quitting[plr]
	if not q then
		return
	end
	self.quitting[plr] = nil
	local f = q.f
	if self.fighters:get(plr) == f then
		self:_toLobby(f)
	end
	if self.net and plr.Parent then
		self.net:fire(plr, "MatchState", { state = "lobby" })
	end
end

function MatchService:_heroesAlive(m: Match): number
	local n = 0
	for _, f in m.fighters do
		if f.team == "hero" and not f.out and self.fighters:get(f.player) == f then
			n += 1
		end
	end
	return n
end

-- レイドの ボスが たおれた
function MatchService:onBossDown(boss: any, by: any?)
	local m = self.byFighter[boss]
	local g = m and (m :: any).giant
	if g and m.state == "fight" and not g.down then
		g.down = true
		if by then
			by.kos += 1
		end
		if self.net then
			self.net:fireList(m.humans, "GiantFx", { kind = "down", id = boss.id, by = by and by.id or nil })
		end
		for _, f in m.fighters do
			f.invulnUntil = math.max(f.invulnUntil, self.clock() + 4)
		end
		task.delay(self.bossDownDelay or 2.2, function()
			self:finish(m, "giant")
		end)
		return
	end
	if not m or not m.raid or m.state ~= "fight" or m.raid.won then
		return
	end
	m.raid.won = true
	if self.net then
		self.net:fireList(m.humans, "RaidFx", { kind = "down", id = boss.id, boss = m.raid.cfg.Id, by = by and by.id or nil })
	end
	-- ボスが たおれる えんしゅつの あいだ みんな むてき
	for _, f in m.fighters do
		f.invulnUntil = math.max(f.invulnUntil, self.clock() + 4)
	end
	task.delay(self.bossDownDelay or 2.2, function()
		self:finish(m, "boss")
	end)
end

function MatchService:_alive(m: Match): number
	local n = 0
	for _, f in m.fighters do
		if not f.out and self.fighters:get(f.player) == f then
			n += 1
		end
	end
	return n
end

-- 2対2：どちらかの チームが ぜんいん おちた
function MatchService:_teamDown(m: Match): boolean
	if not m.teams then
		return false
	end
	local left: { [string]: boolean } = {}
	for _, f in m.fighters do
		if not f.out and f.team and self.fighters:get(f.player) == f then
			left[f.team] = true
		end
	end
	return not (left.red and left.blue)
end

-- 勝った チーム：のこり ストックの 合計が 多い → ％の 合計が 少ない
function MatchService:_winTeam(m: Match): string
	local g = (m :: any).giant
	if g then
		-- 巨大戦：時間内に 巨大の HP を 0に できたら 3人の 勝ち
		local b = g.boss
		local here = b and self.byFighter[b] == m and b.raidBoss
		return here and here.hp > 0 and "red" or "blue"
	end
	local st, pct = { red = 0, blue = 0 }, { red = 0, blue = 0 }
	for _, f in m.fighters do
		local t = f.team
		if st[t] and not f.out then
			st[t] += f.stocks or 0
			pct[t] += f.pct
		end
	end
	if st.red ~= st.blue then
		return st.red > st.blue and "red" or "blue"
	end
	return pct.red <= pct.blue and "red" or "blue"
end

function MatchService:_toLobby(f: any)
	local arena, center, st = self.fighters.lobby()
	self.fighters:setArena(f, arena, center, st)
	f.stocks = nil
	f.frozen = false
	f.team = nil -- レイド・スライムの「なかま」を ロビーでは といて おく
	f.kbMul = nil
	self:_endGiant(f)
	self.fighters:respawn(f, math.random(1, 4))
	if self.onReturn then
		self.onReturn(f.player)
	end
end

----------------------------------------------------------------- まいフレーム
function MatchService:tick()
	local now = self.clock()
	-- 列
	if self.queueEnds and #self.queue > 0 then
		if now >= self.queueEnds or #self.queue >= M.Size then
			if self:_freeSlot() then
				local players = {}
				while #self.queue > 0 and #players < M.Size do
					table.insert(players, table.remove(self.queue, 1))
				end
				self.queueEnds = #self.queue > 0 and now + M.QueueWait or nil
				self:start(players)
				for _, plr in players do
					if self.net then
						self.net:fire(plr, "Queue", { inQueue = false })
					end
				end
			end
		end
	end
	for plr, q in self.quitting do
		if now >= q.untilAt or not plr.Parent then
			self:_quitDone(plr)
		end
	end
	for _, m in self.matches do
		if m.state == "countdown" and now >= m.startAt then
			m.state = "fight"
			for _, f in m.fighters do
				f.frozen = false
			end
			if self.net then
				self.net:fireList(m.humans, "MatchState", { state = "fight", time = math.max(0, m.endsAt - now) })
			end
		elseif m.state == "done" and (m :: any).resultsUntil then
			-- ぜんいん OK を おしたか、時間ぎれ
			if now >= (m :: any).resultsUntil or #self:_humansIn(m) == 0 then
				self:_endResults(m)
			end
		elseif m.state == "fight" then
			local mm = m :: any
			self:_twist(m, now, math.clamp(now - (mm.twistAt or now), 0, 0.5))
			mm.twistAt = now
			if m.tutor then
				self:_tutor(m)
			end
			if now >= m.endsAt and not (m.raid and m.raid.won) and not ((m :: any).giant and (m :: any).giant.down) then
				self:finish(m, "time")
			elseif #self:_humansIn(m) == 0 then
				self:finish(m, "empty")
			end
		end
	end
end

-- はじめての ステージ：れんしゅうが すむと 敵が うごきだし、どんどん 飛びやすく なる（かならず 勝てる）
function MatchService:_tutor(m: any)
	local dealt = 0
	for _, f in m.fighters do
		if not f.isBot then
			dealt = math.max(dealt, f.dealt or 0)
		end
	end
	for _, bot in m.bots do
		local f = self.fighters:get(bot)
		if f and dealt >= TUTOR_DMG then
			bot.ai = nil
			f.kbMul = 1.6 + dealt / 50
		end
	end
end

function MatchService:_humansIn(m: Match): { any }
	local out = {}
	for _, plr in m.humans do
		local f = self.fighters:get(plr)
		if f and self.byFighter[f] == m then
			table.insert(out, plr)
		end
	end
	return out
end

-- じゅんい：のこっている人（ストック多い → % 少ない）→ 先に おちた人ほど 下
function MatchService:ranking(m: Match): { any }
	local alive, out = {}, {}
	for _, f in m.fighters do
		if f.out then
			table.insert(out, f)
		else
			table.insert(alive, f)
		end
	end
	table.sort(alive, function(a, b)
		if (a.stocks or 0) ~= (b.stocks or 0) then
			return (a.stocks or 0) > (b.stocks or 0)
		end
		return a.pct < b.pct
	end)
	local rank = alive
	for i = #m.outOrder, 1, -1 do
		local f = m.outOrder[i]
		if table.find(m.fighters, f) then
			table.insert(rank, f)
		end
	end
	for _, f in out do
		if not table.find(rank, f) then
			table.insert(rank, f)
		end
	end
	return rank
end

-- つかった タイプの 熟練度（ひとりぶん）
function MatchService:_mastery(f: any, won: boolean, kos: number)
	if self.onMastery and not f.isBot then
		pcall(self.onMastery, f.player, f.job, won, kos)
	end
end

function MatchService:finish(m: Match, why: string)
	if m.state == "done" then
		return
	end
	m.state = "done"
	if m.raid then
		self:_finishRaid(m, why)
		return
	end
	if m.farm then
		self:_finishFarm(m, why)
		return
	end
	local rank = self:ranking(m)
	local rows = {}
	if m.teams then
		-- 勝った チームを さきに（中の じゅんは KO・ダメージ）
		m.winTeam = self:_winTeam(m)
		table.sort(rank, function(a, b)
			if a.team ~= b.team then
				return a.team == m.winTeam
			end
			if a.kos ~= b.kos then
				return a.kos > b.kos
			end
			return (a.dealt or 0) > (b.dealt or 0)
		end)
	end
	for n, f in rank do
		self:_mastery(f, m.teams and f.team == m.winTeam or not m.teams and n == 1 and not f.out, f.kos)
		-- 2対2 は 勝ち＝1位、負け＝ほうびは 3位 あつかい
		local i = m.teams and (f.team == m.winTeam and 1 or 3) or n
		local coins = 0
		local bp = nil
		if not f.isBot then
			-- ストーリーは ステージの ほうび（はじめての クリア）だけ。ここでは コインを わたさない
			coins = m.story and 0 or (R.Play + R.KO * math.min(f.kos, R.KOMax) + (i == 1 and R.Win or (i == 2 and R.Second or 0)))
			if m.friends and m.friends[f.player] then
				coins = math.floor(coins * (1 + (R.FriendBonus or 0)) + 0.5)
			end
			local wk = EventConfig.coinMul() -- 週末は 2倍
			coins *= wk
			;(f :: any).coinMul = coins > 0 and wk > 1 and wk or nil
			-- ランク戦の BP（ストーリーは のぞく）
			if self.rank and not m.story and not (m :: any).giant and not (m :: any).twist then
				bp = self.rank:award(f.player, i, f.kos, m.headcount <= 1, self:_foes(m, f))
			end
			local prof = self.data and self.data:get(f.player)
			if prof then
				-- 今日のルール：1日 1回の ボーナス
				local day = TwistConfig.day(os.time())
				if (m :: any).twist and prof.TwistDay ~= day then
					prof.TwistDay = day
					coins += TwistConfig.Bonus
					if self.net then
						self.net:fire(f.player, "Notice", { fmt = "今日のルールボーナス +%d コイン！", args = { TwistConfig.Bonus } })
					end
				end
				prof.Coins += coins
				prof.Stats.Matches += 1
				prof.Stats.KOs += f.kos
				if i == 1 then
					prof.Stats.Wins += 1
				end
				self.data:markDirty(f.player)
				if self.net then
					self.net:fire(f.player, "ProfileChanged", { Coins = prof.Coins, Stats = prof.Stats, Rank = prof.Rank })
					if f.left then
						self.net:fire(f.player, "Notice", { fmt = "さっきの試合は %d位！ +%d コイン", args = { i, coins } })
					end
				end
			end
		end
		table.insert(rows, { rank = m.teams and math.min(i, 2) or i, team = m.teams and f.team or nil, id = f.id, name = f.name, job = f.job, face = (f :: any).face, kos = f.kos, falls = f.falls, bot = f.isBot, sig = self.sigOf and self.sigOf(f) or nil, coins = coins, mul = not f.isBot and (f :: any).coinMul or nil, bp = bp, dmg = math.floor((f :: any).dealt or 0), combo = (f :: any).bestCombo or 0, friend = (not f.isBot and m.friends and m.friends[f.player]) or nil })
	end
	local story = nil
	if m.story and self.onStory then
		local ok, res = pcall(self.onStory, m, rank)
		story = ok and res or nil
	end
	if self.net then
		for _, plr in m.humans do
			if plr.Parent then
				self.net:fire(plr, "Results", { rows = rows, why = why, stageName = m.stage.Name, myId = plr.UserId, story = story, winTeam = m.winTeam, mvp = not m.story and rows[1] and rows[1].id or nil })
			end
		end
	end
	-- リザルトの あいだは その場で 止まって まつ（すぐ ロビーへ とばさない）。ストーリーは みじかめ
	local wait = self.resultsDelay or (m.story and 4 or GameConfig.Match.ResultsTime)
	for _, f in m.fighters do
		f.frozen = true
		f.attack = nil
	end
	self:_holdResults(m, wait)
end

-- レイドの おわり：ボスへの ダメージじゅんで ならべ、ほうびは RaidService が きめる
function MatchService:_finishRaid(m: Match, why: string)
	local rb = m.raid.boss and m.raid.boss.raidBoss
	local heroes = {}
	for _, f in m.fighters do
		if f.team == "hero" then
			table.insert(heroes, f)
		end
	end
	local function dmgOf(f: any): number
		return rb and rb.dmgBy[f] or 0
	end
	table.sort(heroes, function(a, b)
		return dmgOf(a) > dmgOf(b)
	end)
	local res = {}
	if self.onRaid then
		local ok, r = pcall(self.onRaid, m, heroes)
		if ok and r then
			res = r
		else
			warn("[Raid] reward: " .. tostring(r))
		end
	end
	local rows = {}
	for i, f in heroes do
		local r = res[f]
		self:_mastery(f, m.raid.won == true, 0)
		table.insert(rows, { rank = i, id = f.id, name = f.name, job = f.job, kos = f.kos, falls = f.falls, bot = f.isBot, coins = r and r.coins or 0, dmg = dmgOf(f), grade = r and r.rank or nil })
	end
	if self.net then
		for _, plr in m.humans do
			if plr.Parent then
				local f = self.fighters:get(plr)
				local mine = f and res[f] or nil
				self.net:fire(plr, "Results", {
					rows = rows,
					why = why,
					stageName = m.stage.Name,
					myId = plr.UserId,
					raid = { boss = m.raid.cfg.Id, won = m.raid.won == true, hp = rb and rb.hp or 0, maxHp = rb and rb.maxHp or 1, me = mine },
				})
			end
		end
	end
	local wait = self.resultsDelay or GameConfig.Match.ResultsTime
	for _, f in m.fighters do
		f.frozen = true
		f.attack = nil
	end
	self:_holdResults(m, wait)
end

-- スライム・ラッシュの おわり：たおした かずじゅん。みんなの 合計が みんなの ほうび
function MatchService:_finishFarm(m: Match, why: string)
	local fm = m.farm :: any
	local res = {}
	if self.onFarm then
		local ok, r = pcall(self.onFarm, m)
		if ok and r then
			res = r
		else
			warn("[Farm] reward: " .. tostring(r))
		end
	end
	local list = {}
	for _, f in m.fighters do
		if not f.isBot then
			table.insert(list, f)
		end
	end
	table.sort(list, function(a, b)
		return (fm.pops[a] or 0) > (fm.pops[b] or 0)
	end)
	local rows = {}
	for i, f in list do
		local r = res[f]
		self:_mastery(f, false, 0)
		table.insert(rows, { rank = i, id = f.id, name = f.name, job = f.job, pops = fm.pops[f] or 0, found = fm.coinsBy[f] or 0, coins = r and r.coins or 0, kos = f.kos, falls = f.falls })
	end
	if self.net then
		for _, plr in m.humans do
			if plr.Parent then
				local f = self.fighters:get(plr)
				local mine = f and res[f] or nil
				self.net:fire(plr, "Results", {
					rows = rows,
					why = why,
					stageName = m.stage.Name,
					myId = plr.UserId,
					farm = { total = math.floor(fm.total), players = #rows, me = mine },
				})
			end
		end
	end
	local wait = self.resultsDelay or GameConfig.Match.ResultsTime
	for _, f in m.fighters do
		f.frozen = true
		f.attack = nil
	end
	self:_holdResults(m, wait)
end

-- リザルトは OK を おすまで その場で まつ（おした 人から ロビーへ）。さいだい ResultsMax 秒
-- テスト（resultsDelay）だけは きまった 秒で おわる（ストーリーも「次へ」を おすまで まつ）
function MatchService:_holdResults(m: Match, wait: number)
	local hold = not self.resultsDelay
	if self.net then
		self.net:fireList(m.humans, "MatchState", { state = "results", t = hold and GameConfig.Match.ResultsMax or wait, hold = hold })
	end
	if hold then
		local mm = m :: any
		mm.resultsUntil = self.clock() + GameConfig.Match.ResultsMax
	else
		task.delay(wait, function()
			self:_endResults(m)
		end)
	end
end

-- リザルトの OK
function MatchService:ackResults(plr: any): boolean
	if self.quitting[plr] then
		self:_quitDone(plr)
		return true
	end
	local f = self.fighters:get(plr)
	local m = f and self.byFighter[f]
	if not m or m.state ~= "done" or not (m :: any).resultsUntil then
		return false
	end
	self.byFighter[f] = nil
	if f.arena == m.slot then
		self:_toLobby(f)
	end
	if self.net then
		self.net:fire(plr, "MatchState", { state = "lobby" })
	end
	return true
end

-- リザルトが おわったら みんな ロビーへ。NPC は けす
function MatchService:_endResults(m: Match)
	local mm = m :: any
	if mm.ended then
		return
	end
	mm.ended = true
	mm.resultsUntil = nil
	-- さきに OK を おした 人は もう つぎの 試合に いるかも しれないので さわらない
	local here = self:_humansIn(m)
	for _, f in m.fighters do
		local mine = self.byFighter[f] == m
		if mine then
			self.byFighter[f] = nil
		end
		if f.left then
			continue
		elseif f.isBot then
			self.fighters:remove(f.player)
			if self.bots then
				self.bots:destroy(f.player)
			end
		elseif mine and self.fighters:get(f.player) == f and f.arena == m.slot then
			self:_toLobby(f)
		end
	end
	if self.net then
		self.net:fireList(here, "MatchState", { state = "lobby" })
	end
	self.matches[m.slot] = nil
	if self.onFinish then
		self.onFinish(m)
	end
	if self.stages then
		task.delay(2, function()
			if not self.matches[m.slot] then
				self.stages:clear(m.slot)
			end
		end)
	end
end

-- 抜けた（ゲームから 出た）
function MatchService:leave(plr: any)
	self:leaveQueue(plr)
	self.quitting[plr] = nil
	local f = self.fighters:get(plr)
	if f then
		local m = self.byFighter[f]
		self.byFighter[f] = nil
		if m then
			-- ほかの 人との 試合を きって ぬけた（サーバーが しまる ときは べつ）
			if not self.closing and m.headcount > 1 and not f.out then
				self:_quitRank(m, f)
			end
			local i = table.find(m.fighters, f)
			if i then
				table.remove(m.fighters, i)
			end
			if m.state == "fight" and not m.raid and not m.farm and (self:_alive(m) <= 1 or self:_teamDown(m)) then
				task.defer(function()
					self:finish(m, "last")
				end)
			end
		end
	end
end

return MatchService
