--!strict
-- たたかう 人（プレイヤーと NPC）の 状態を サーバーが もつ。
--  * %・ストック・ひるみ・むてき・わざの 当たりは ぜんぶ サーバーが きめる
--  * じぶんの キャラの うごきは その人の 画面が うごかす（すぐ 反応するように）
--  * 当たりは こうげきした人の 画面で 見えていた いちに さかのぼって しらべる（ラグ補正）
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local EmoteConfig = require(Shared:WaitForChild("Config"):WaitForChild("EmoteConfig"))
local StageConfig = require(Shared:WaitForChild("Config"):WaitForChild("StageConfig"))
local Combat = require(Shared:WaitForChild("Combat"))
local GiantConfig = require(Shared:WaitForChild("Config"):WaitForChild("GiantConfig"))
local ItemConfig = require(Shared:WaitForChild("Config"):WaitForChild("ItemConfig"))
local Mutation = require(Shared:WaitForChild("Mutation"))
local Traits = require(script.Parent:WaitForChild("Traits"))

local L = GameConfig.Lag
local MV = GameConfig.Move
local G = GameConfig.Guard

local FighterService = {}
FighterService.__index = FighterService

export type Attack = {
	key: string,
	move: any,
	t0: number,
	facing: number,
	hit: { [any]: boolean },
	projDone: boolean?,
}

export type Fighter = {
	id: number,
	player: any,
	isBot: boolean,
	name: string,
	job: string,
	arena: any, -- "lobby" か 会場番号
	center: Vector3,
	stage: any,
	pct: number,
	stocks: number?,
	facing: number,
	busyUntil: number,
	hitstunUntil: number,
	invulnUntil: number,
	attack: Attack?,
	hist: { { t: number, p: Vector3 } },
	dead: boolean,
	out: boolean, -- ストックが なくなった
	frozen: boolean,
	respawnAt: number?,
	lastHitBy: Fighter?,
	lastHitAt: number,
	kos: number,
	falls: number,
	lastSeq: number,
	launchCheck: { t: number, p0: Vector3, v: Vector3 }?,
	spawnIndex: number,
	dummy: boolean?,
	meter: number,
}

local function isBot(x: any): boolean
	return type(x) == "table" and rawget(x, "IsBot") == true
end

-- deps: { net, clock, ping = (plr) -> number, onKO = (f, by) -> (), onOut = (f) -> () }
function FighterService.new(deps: any)
	local self = setmetatable({}, FighterService)
	self.net = deps.net
	self.clock = deps.clock or os.clock
	self.ping = deps.ping or function(plr)
		local ok, p = pcall(function()
			return plr:GetNetworkPing()
		end)
		return ok and p or 0.1
	end
	self.onKO = deps.onKO
	self.onBossDown = deps.onBossDown
	self.extraHit = deps.extraHit -- (att, c, r, mv, facing, now, hitSet?) -> boolean
	self.byPlayer = {} :: { [any]: Fighter }
	self.projs = {} :: { [number]: any }
	self.freezeUntil = {} :: { [any]: number }
	self.projSeq = 0
	self.dirty = {} :: { [any]: boolean }
	self.lastSnap = 0
	return self
end

function FighterService:get(plr: any): Fighter?
	return self.byPlayer[plr]
end

function FighterService:rootOf(f: Fighter): BasePart?
	local c = f.player and f.player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart? or nil
end

function FighterService:add(plr: any, job: string, arena: any, center: Vector3, stage: any): Fighter
	local bot = isBot(plr)
	local f: Fighter = {
		id = bot and plr.UserId or plr.UserId,
		player = plr,
		isBot = bot,
		name = plr.DisplayName or plr.Name,
		job = JobConfig.get(job) and job or GameConfig.DefaultJob,
		arena = arena,
		center = center,
		stage = stage,
		pct = 0,
		stocks = nil,
		facing = 1,
		busyUntil = 0,
		hitstunUntil = 0,
		invulnUntil = 0,
		attack = nil,
		hist = {},
		dead = false,
		out = false,
		frozen = false,
		respawnAt = nil,
		lastHitBy = nil,
		lastHitAt = 0,
		kos = 0,
		falls = 0,
		lastSeq = -1,
		launchCheck = nil,
		spawnIndex = 1,
		meter = 0,
	}
	self.byPlayer[plr] = f
	self.dirty[arena] = true
	return f
end

function FighterService:remove(plr: any)
	local f = self.byPlayer[plr]
	if f then
		self.dirty[f.arena] = true
		self.byPlayer[plr] = nil
		for id, pr in self.projs do
			if pr.owner == f then
				self:_endProj(id)
			end
		end
	end
end

-- 会場を うつる（ロビー ↔ しあい）
-- いまの 攻撃力（奥義の あとの へんしん中は 2ばい）
function FighterService:powerOf(f: Fighter, now: number): number
	local fa = f :: any
	local k = (fa.powerUntil and now >= fa.powerFrom and now < fa.powerUntil) and (fa.giant and GiantConfig.PowerMul or JobConfig.Ult.PowerMul) or 1
	if k == 1 and fa.itPower and now < fa.itPower then
		k = ItemConfig.get("power").Mul -- 変身中は 変身の 2ばい だけ（重ねない）
	end
	local j = JobConfig.get(f.job)
	if j and j.Rage then
		k *= 1 + j.Rage * JobConfig.rage(f.job, f.pct) -- 鬼の 怒り
	end
	return k
end

-- へんしんの おわり（時間ぎれ・やられた・会場や タイプが かわった）
-- shed … 時間ぎれ：鎧が われて はがれる 演出を 見せる
function FighterService:_endPower(f: Fighter, shed: boolean?)
	local fa = f :: any
	if not fa.powerUntil then
		return
	end
	fa.powerFrom, fa.powerUntil = nil, nil
	self.dirty[f.arena] = true
	if (self :: any).onPowerEnd then
		(self :: any).onPowerEnd(f, shed == true)
	end
end

-- アイテムの ききめを けす（やられた・会場が かわった）
function FighterService:_endItems(f: Fighter)
	local fa = f :: any
	fa.itPower, fa.itSpeed, fa.itShield, fa.itBomb = nil, nil, nil, nil
end

-- 虹色カプセル：奥義の あとと おなじ 変身を dur びょう
function FighterService:itemPower(f: Fighter, dur: number)
	local fa, now = f :: any, self.clock()
	fa.powerFrom = math.min(fa.powerFrom or now, now)
	fa.powerUntil = math.max(fa.powerUntil or 0, now + dur)
	self.dirty[f.arena] = true
	if (self :: any).onUlt then
		(self :: any).onUlt(f, 0)
	end
end

function FighterService:setArena(f: Fighter, arena: any, center: Vector3, stage: any)
	self:_endPower(f)
	self:_endItems(f)
	self.dirty[f.arena] = true
	;(f :: any).startPct = nil
	local rt = self:rootOf(f)
	local up = rt and rt:FindFirstChild("HA_Moon")
	if up then
		up:Destroy() -- 低重力は その 試合だけ
	end
	f.arena = arena
	f.center = center
	f.stage = stage
	f.pct = 0
	f.attack = nil
	f.hist = {}
	;(f :: any).mvFree = self.clock() + MV.Check.Grace
	f.lastHitBy = nil
	f.out = false
	self.dirty[arena] = true
	if (self :: any).onArena then
		(self :: any).onArena(f)
	end
end

function FighterService:setJob(f: Fighter, job: string)
	if JobConfig.get(job) then
		self:_endPower(f)
		f.job = job
		self.dirty[f.arena] = true
	end
end

-- 同じ 会場の 人（プレイヤーだけ：送り先）
function FighterService:viewers(arena: any): { Player }
	local out = {}
	for plr, f in self.byPlayer do
		if f.arena == arena and not f.isBot then
			table.insert(out, plr)
		end
	end
	return out
end

function FighterService:inArena(arena: any): { Fighter }
	local out = {}
	for _, f in self.byPlayer do
		if f.arena == arena then
			table.insert(out, f)
		end
	end
	return out
end

----------------------------------------------------------------- 出る・やられる
function FighterService:respawn(f: Fighter, k: number?)
	self:_endPower(f)
	local root = self:rootOf(f)
	f.dead = false
	f.respawnAt = nil
	f.pct = (f :: any).startPct or 0
	f.attack = nil
	f.busyUntil = 0
	f.hitstunUntil = 0
	f.lastHitBy = nil
	f.invulnUntil = self.clock() + GameConfig.Match.RespawnInvuln
	f.hist = {}
	local fg = f :: any
	fg.mvFree = self.clock() + MV.Check.Grace
	if fg.guard then
		self:_setGuard(f, false)
	end
	fg.gp = G.Max
	fg.recoverUsed = false
	Traits.clear(fg)
	f.launchCheck = nil
	if k then
		f.spawnIndex = k
	end
	local pos = f.center + Vector3.new(0, 0, 0)
	local sp = f.stage and f.stage.Spawns
	if sp and #sp > 0 then
		local s = sp[(f.spawnIndex - 1) % #sp + 1]
		pos = f.center + Vector3.new(s.X, s.Y + (fg.giant and 3 * (GiantConfig.Scale - 1) or 0), 0)
	end
	f.facing = (pos.X - f.center.X) > 0 and -1 or 1
	if root then
		root.Anchored = false
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.lookAt(pos, pos + Vector3.new(f.facing, 0, 0))
		local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
		if hum and f.isBot then
			hum.PlatformStand = false
		end
	end
	self.dirty[f.arena] = true
	if not f.isBot and self.net then
		self.net:fire(f.player, "Respawn", { pos = pos, invuln = GameConfig.Match.RespawnInvuln, center = f.center, stageId = f.stage and f.stage.Id, arena = f.arena })
	end
end

function FighterService:_ko(f: Fighter, now: number)
	self:_endPower(f)
	self:_endItems(f)
	if (f :: any).guard then
		self:_setGuard(f, false)
	end
	local root = self:rootOf(f)
	local pos = root and root.Position or f.center
	f.dead = true
	f.falls += 1
	f.attack = nil
	local by: Fighter? = nil
	if f.lastHitBy and now - f.lastHitAt < 8 and self.byPlayer[f.lastHitBy.player] == f.lastHitBy then
		by = f.lastHitBy
		by.kos += 1
	end
	f.respawnAt = now + GameConfig.Match.RespawnDelay
	-- 見えない ところで まつ
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
		root.Anchored = true
		root.CFrame = CFrame.new(f.center + Vector3.new(0, 300, 40))
	end
	if self.net then
		local bl = by and (by :: any).look
		self.net:fireList(self:viewers(f.arena), "KO", { id = f.id, by = by and by.id or nil, byName = by and by.name or nil, name = f.name, pos = pos, center = f.center, koFx = bl and bl.ko or nil })
	end
	self.dirty[f.arena] = true
	if self.onKO then
		self.onKO(f, by)
	end
end

----------------------------------------------------------------- わざ
-- プレイヤー（または NPC）からの わざ。ok, 理由 を かえす
function FighterService:attack(plr: any, key: string, facing: number, seq: number): (boolean, string?)
	local f = self.byPlayer[plr]
	if not f then
		return false, "NO_FIGHTER"
	end
	local now = self.clock()
	if f.dead or f.frozen then
		return false, "BLOCKED"
	end
	if f.arena ~= nil and now < (self.freezeUntil[f.arena] or 0) then
		return false, "BLOCKED"
	end
	if seq <= f.lastSeq then
		return false, "OLD"
	end
	-- タメ攻撃：はじめる（charge）／はなす（release）
	if key == "release" then
		if not (f :: any).charge then
			return false, "NO_CHARGE"
		end
		f.lastSeq = seq
		if facing ~= 0 then
			f.facing = facing
		end
		self:_release(f, now)
		return true
	end
	if key == "charge" then
		if not JobConfig.move(f.job, "charge") then
			return false, "BAD_MOVE"
		end
		if now < f.busyUntil - L.Grace or now < f.hitstunUntil - L.Grace then
			return false, "BUSY"
		end
		f.lastSeq = seq
		if facing ~= 0 then
			f.facing = facing
		end
		local fc = f :: any
		fc.charge = { t0 = now }
		fc.lastKey = nil
		f.attack = nil
		f.busyUntil = now + JobConfig.Charge.Max + 0.5
		self:_broadcastSwing(f, plr, { id = f.id, job = f.job, key = "chargeStart", facing = f.facing })
		return true
	end
	local mv = JobConfig.move(f.job, key)
	if not mv then
		return false, "BAD_MOVE"
	end
	if now < f.busyUntil - L.Grace or now < f.hitstunUntil - L.Grace then
		return false, "BUSY"
	end
	-- れんぞく わざ：まえの だんが すぐ まえに 出ていた ときだけ みとめる
	local C = JobConfig.Chain
	local fa = f :: any
	if C.Prev[key] then
		if not (fa.lastKey == C.Prev[key] and now <= (fa.lastEnd or 0) + C.Window + 0.25) then
			key = C.Base[key]
			mv = JobConfig.move(f.job, key) :: any
		end
	elseif f.isBot and C.Next[key] and fa.lastKey then
		local nx = C.Next[fa.lastKey]
		if nx and C.Base[nx] == key and now <= (fa.lastEnd or 0) + C.Window then
			key = nx
			mv = JobConfig.move(f.job, key) :: any
		end
	end
	if not mv then
		return false, "BAD_MOVE"
	end
	mv = JobConfig.tempoMove(mv, fa.tempo) -- メロディ：つづけて 当てるほど はやい
	-- 上＋必殺（復帰）は 着地するまで 1回だけ
	if key == "recover" then
		-- 着地の しらせが おくれて いる ことが あるので、足もとは すこし 長めに 見る
		if fa.recoverUsed and not self:_nearGround(f, 7) then
			return false, "NO_RECOVER"
		end
		fa.recoverUsed = true
		fa.recoverT = now
	end
	if key == "ult" then
		if f.meter < JobConfig.Ult.Max or f.dummy then
			return false, "NO_METER"
		end
		f.meter = 0
		-- 奥義の ためている あいだは むてき
		f.invulnUntil = math.max(f.invulnUntil, now + mv.Startup + ((mv.Hits or 1) > 1 and mv.Active or 0))
		self.dirty[f.arena] = true
	end
	f.lastSeq = seq
	if facing ~= 0 then
		f.facing = facing
	end
	if fa.guard then
		self:_setGuard(f, false)
	end
	f.busyUntil = now + JobConfig.total(mv)
	fa.lastKey = key
	fa.lastEnd = f.busyUntil
	f.attack = { key = key, move = mv, t0 = now, facing = f.facing, hit = {} }
	-- 奥義：みんなの 時間が 一瞬 止まり、オーラを ためてから はなつ
	local freeze = 0
	if key == "ult" and f.arena ~= nil then
		freeze = JobConfig.Ult.Freeze
		self:_timeStop(f, freeze, now)
		if (self :: any).onUlt then
			(self :: any).onUlt(f, freeze + JobConfig.total(mv))
		end
		-- 奥義が おわってから PowerTime びょう：へんしんした まま 攻撃力 2ばい
		fa.powerFrom = now + freeze + JobConfig.total(mv)
		fa.powerUntil = fa.powerFrom + JobConfig.Ult.PowerTime
	end
	-- NPC は サーバーが とばす（プレイヤーは じぶんの 画面で とぶ）
	if f.isBot and freeze > 0 then
		task.delay(freeze, function()
			local root = self:rootOf(f)
			if root and f.attack and f.attack.key == "ult" then
				local v = root.AssemblyLinearVelocity
				if mv.Lunge then
					root.AssemblyLinearVelocity = Vector3.new(mv.Lunge * f.facing, math.max(v.Y, 0), 0)
				end
				if mv.SelfVel then
					root.AssemblyLinearVelocity = Vector3.new(mv.SelfVel.X * f.facing, mv.SelfVel.Y, 0)
				end
			end
		end)
	elseif f.isBot and mv.Dive then
		task.delay(mv.Startup, function()
			local root = self:rootOf(f)
			if root and f.attack and f.attack.move == mv and now >= f.hitstunUntil then
				local v = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(v.X * 0.3 + f.facing * (mv.DiveX or 4), -mv.Dive, 0)
			end
		end)
	elseif f.isBot then
		local root = self:rootOf(f)
		if root then
			local v = root.AssemblyLinearVelocity
			if mv.Lunge then
				root.AssemblyLinearVelocity = Vector3.new(mv.Lunge * f.facing, math.max(v.Y, 0), 0)
			end
			if mv.SelfVel then
				root.AssemblyLinearVelocity = Vector3.new(mv.SelfVel.X * f.facing, mv.SelfVel.Y, 0)
			end
		end
	end
	if self.net then
		local list = {}
		for _, p in self:viewers(f.arena) do
			if p ~= plr then
				table.insert(list, p)
			end
		end
		local info = { id = f.id, job = f.job, key = key, facing = f.facing }
		if freeze > 0 then
			self.net:fireList(list, "UltFreeze", { id = f.id, job = f.job, dur = freeze })
			task.delay(freeze, function()
				self.net:fireList(list, "Swing", info)
			end)
		else
			self.net:fireList(list, "Swing", info)
		end
	end
	return true
end

-- 足もと（こしから dist まで）に 地面が あるか。人は 地面に かぞえない
function FighterService:_nearGround(f: Fighter, dist: number): boolean
	local root = self:rootOf(f)
	if not root then
		return false
	end
	local skip: { Instance } = {}
	for _, o in self.byPlayer do
		local c = o.player and o.player.Character
		if c then
			table.insert(skip, c)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = skip
	params.RespectCanCollide = true
	return workspace:Raycast(root.Position, Vector3.new(0, -dist * ((f :: any).giant and GiantConfig.Scale or 1), 0), params) ~= nil
end

----------------------------------------------------------------- ガード
function FighterService:_setGuard(f: Fighter, on: boolean, extra: any?)
	local fa = f :: any
	fa.guard = on
	if self.net and f.arena ~= nil then
		local info = { id = f.id, job = f.job, on = on, gp = math.floor(fa.gp or G.Max) }
		if extra then
			for k, v in extra do
				info[k] = v
			end
		end
		self.net:fireList(self:viewers(f.arena), "GuardFx", info)
	end
end

-- 地上で 下を 長おし：かまえる／はなす：とく
function FighterService:guard(plr: any, on: boolean): boolean
	local f = self.byPlayer[plr]
	if not f then
		return false
	end
	local fa = f :: any
	if not on then
		if fa.guard then
			self:_setGuard(f, false)
		end
		return true
	end
	local now = self.clock()
	if fa.guard or f.dead or f.out or f.frozen then
		return false
	end
	if now < f.busyUntil - L.Grace or now < f.hitstunUntil - L.Grace then
		return false
	end
	if (fa.gp or G.Max) < G.MinStart then
		return false
	end
	-- 空中では できない（とんでいる さいちゅう）
	local root = self:rootOf(f)
	if root and math.abs(root.AssemblyLinearVelocity.Y) > 30 then
		return false
	end
	fa.gp = fa.gp or G.Max
	f.attack = nil
	fa.charge = nil
	self:_setGuard(f, true)
	return true
end

-- ガードで うけた
function FighterService:_block(att: Fighter, vic: Fighter, mv: any, at: Vector3, facing: number, now: number)
	local fa = vic :: any
	local cost = mv.Damage * G.BlockMul * (mv.Heavy and G.HeavyMul or 1)
	fa.gp = math.max(0, (fa.gp or G.Max) - cost)
	-- 当てた がわも すこし ゲージが たまる
	local U = JobConfig.Ult
	if not att.dummy and att.arena ~= nil then
		att.meter = math.min(U.Max, att.meter + mv.Damage * U.PerDamageDealt * 0.35)
	end
	local root = self:rootOf(vic)
	vic.lastHitAt = now
	if fa.gp <= 0 then
		-- ガードブレイク：ふらふら
		vic.hitstunUntil = now + G.BreakStun
		vic.busyUntil = 0
		vic.attack = nil
		fa.lastKey = nil
		self:_setGuard(vic, false, { broke = true, pos = at, stun = G.BreakStun })
		if vic.isBot and root then
			root.AssemblyLinearVelocity = Vector3.new(0, 22, 0)
		end
	else
		vic.hitstunUntil = now + G.BlockStun
		local push = facing * G.Push * (mv.Heavy and 1.6 or 1)
		if vic.isBot and root then
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(push, v.Y, 0)
			;(vic :: any).stopXAt = nil
		end
		if self.net and vic.arena ~= nil then
			self.net:fireList(self:viewers(vic.arena), "GuardFx", { id = vic.id, on = true, block = true, gp = math.floor(fa.gp), pos = at, push = push, stun = G.BlockStun, heavy = mv.Heavy == true })
		end
	end
	self.dirty[vic.arena] = true
end

-- わざの 見た目を ほかの 人へ
function FighterService:_broadcastSwing(f: Fighter, except: any, info: any)
	if not self.net then
		return
	end
	local list = {}
	for _, p in self:viewers(f.arena) do
		if p ~= except then
			table.insert(list, p)
		end
	end
	self.net:fireList(list, "Swing", info)
end

-- タメを はなす（サーバーが 時間を はかる）
function FighterService:_release(f: Fighter, now: number)
	local fc = f :: any
	local ch = fc.charge
	if not ch then
		return
	end
	fc.charge = nil
	local lvl = JobConfig.chargeLevel(now - ch.t0)
	local mv = JobConfig.chargeMove(f.job, lvl)
	if not mv then
		f.busyUntil = now
		return
	end
	mv = JobConfig.tempoMove(mv, fc.tempo)
	f.busyUntil = now + JobConfig.total(mv)
	fc.lastKey = "charge"
	fc.lastEnd = f.busyUntil
	f.attack = { key = "charge", move = mv, t0 = now, facing = f.facing, hit = {} }
	if f.isBot then
		local root = self:rootOf(f)
		if root and mv.Lunge then
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(mv.Lunge * f.facing, math.max(v.Y, 0), 0)
		end
	end
	self:_broadcastSwing(f, f.player, { id = f.id, job = f.job, key = "charge", facing = f.facing, lvl = lvl })
end

-- エモート（ちょうはつ・スタンプ）。ちょうはつ中は わざが 出せない（すき）
function FighterService:emote(plr: any, id: string): (boolean, string?)
	local f = self.byPlayer[plr]
	local e = EmoteConfig.get(id)
	if not f or not e then
		return false, "BAD_EMOTE"
	end
	if e.Pose == "sig" and not (f.isBot or self.canPose and self.canPose(plr, f.job)) then
		return false, "MASTERY"
	end
	local now = self.clock()
	local fa = f :: any
	if f.dead or now < (fa.emoteAt or 0) + EmoteConfig.Cooldown then
		return false, "BUSY"
	end
	do
		if f.frozen or now < f.busyUntil or now < f.hitstunUntil then
			return false, "BUSY"
		end
		if f.arena ~= nil and now < (self.freezeUntil[f.arena] or 0) then
			return false, "BUSY"
		end
		f.busyUntil = now + EmoteConfig.time(e)
		f.attack = nil
	end
	fa.emoteAt = now
	if self.net then
		local list = {}
		for _, p in self:viewers(f.arena) do
			if p ~= plr then
				table.insert(list, p)
			end
		end
		self.net:fireList(list, "Emote", { id = f.id, emote = e.Id, job = f.job })
	end
	return true
end

-- 奥義の 「時間停止」：会場の みんなの タイマーを ずらし、NPC は その場で 止める
function FighterService:_timeStop(by: Fighter, dur: number, now: number)
	local arena = by.arena
	self.freezeUntil[arena] = now + dur
	by.busyUntil += dur
	local bm = by.attack and by.attack.move
	by.invulnUntil = math.max(by.invulnUntil, now + dur + (bm and (bm.Startup + ((bm.Hits or 1) > 1 and bm.Active or 0)) or 0))
	if by.attack then
		by.attack.t0 += dur
	end
	(by :: any).lastEnd = by.busyUntil
	for _, f in self.byPlayer do
		if f.arena == arena and not f.dead then
			if f ~= by then
				f.busyUntil = math.max(f.busyUntil, now) + dur
				f.hitstunUntil = f.hitstunUntil > now and f.hitstunUntil + dur or f.hitstunUntil
				f.invulnUntil = f.invulnUntil > now and f.invulnUntil + dur or f.invulnUntil
				if f.attack then
					f.attack.t0 += dur
				end
				if (f :: any).stopXAt then
					(f :: any).stopXAt += dur
				end
				if (f :: any).charge then
					(f :: any).charge.t0 += dur
				end
			end
			if f.isBot then
				local root = self:rootOf(f)
				if root and not root.Anchored then
					local v, w = root.AssemblyLinearVelocity, root.AssemblyAngularVelocity
					root.Anchored = true
					task.delay(dur, function()
						if root.Parent then
							root.Anchored = false
							if f ~= by then
								root.AssemblyLinearVelocity = v
								root.AssemblyAngularVelocity = w
							end
						end
					end)
				end
			end
		end
	end
	for _, pr in self.projs do
		if pr.arena == arena then
			pr.ends += dur
			pr.frozenUntil = now + dur
		end
	end
end

-- いちの 記録から、t の ときの いちを さがす
-- その人の ％の きせかえ（プレイヤーだけ。クラシックは nil）
function FighterService.numSkin(f: any): string?
	if f and not f.isBot and typeof(f.player) == "Instance" then
		local n = (f.player :: any):GetAttribute("HA_Num")
		if typeof(n) == "string" and n ~= "classic" then
			return n
		end
	end
	return nil
end

function FighterService:posAt(f: Fighter, t: number): Vector3?
	local h = f.hist
	if #h == 0 then
		local r = self:rootOf(f)
		return r and r.Position or nil
	end
	for i = #h, 1, -1 do
		if h[i].t <= t then
			local a = h[i]
			local b = h[i + 1]
			if b then
				local k = math.clamp((t - a.t) / math.max(1e-3, b.t - a.t), 0, 1)
				return a.p:Lerp(b.p, k)
			end
			return a.p
		end
	end
	return h[1].p
end

-- れんぞくヒットの わざを つくる（rush = とちゅうの 1発、そうでなければ しめの 1発）
local rushCache: { [any]: { rush: any, last: any } } = setmetatable({}, { __mode = "k" }) :: any
function FighterService.rushMove(mv: any, rush: boolean): any
	local e = rushCache[mv]
	if not e then
		local hits = mv.Hits or 1
		local per = mv.HitDmg or 2
		local r = table.clone(mv)
		r.Damage = per
		r.Heavy = false
		r.Rush = mv.Active / hits + 0.25
		local l = table.clone(mv)
		l.Damage = math.max(per, mv.Damage - per * (hits - 1))
		e = { rush = r, last = l }
		rushCache[mv] = e
	end
	return rush and e.rush or e.last
end

-- レイドの ボス：HP が へる。おもいので ほとんど とばない（HP が へるほど すこし とびやすい）
function FighterService:_hitBoss(att: Fighter, vic: Fighter, mv: any, at: Vector3, facing: number, now: number, boom: boolean?)
	local rb = (vic :: any).raidBoss
	if rb.hp <= 0 then
		return
	end
	local dmg = mv.Damage
	local dm = ((att :: any).dmgMul or 1) * self:powerOf(att, now)
	if dm ~= 1 then
		dmg = math.max(1, math.floor(dmg * dm + 0.5))
	end
	if boom then
		dmg += ItemConfig.get("bomb").Damage
	end
	dmg = math.min(dmg, rb.hp)
	rb.hp -= dmg
	rb.dmgBy[att] = (rb.dmgBy[att] or 0) + dmg
	Traits.landed(att, vic, mv, now)
	local U = JobConfig.Ult
	if rb.giant then
		-- 巨大戦：巨大も 人なので、与えた ダメージの きろくと ゲージは ふつうの 対戦と おなじ
		(att :: any).dealt = ((att :: any).dealt or 0) + dmg
		if (self :: any).onHit then
			(self :: any).onHit(att, vic)
		end
		if not mv.Hits then
			vic.meter = math.min(U.Max, vic.meter + mv.Damage * U.PerDamageTaken * GiantConfig.MeterTaken)
		end
	end
	if not att.dummy and not mv.Hits then
		att.meter = math.min(U.Max, att.meter + mv.Damage * U.PerDamageDealt)
	end
	vic.lastHitBy = att
	vic.lastHitAt = now
	local lost = 100 * (1 - rb.hp / math.max(1, rb.maxHp))
	local speed, stun = Combat.launch(mv.Base, mv.Growth, mv.Damage, lost, rb.weight or 400)
	stun = math.min(stun, rb.maxStun or 0.18)
	local dir = Combat.dir(mv.Angle, facing)
	local root = self:rootOf(vic)
	if rb.giant and not mv.Heavy then
		root = nil -- 弱い 攻撃では びくとも しない
	end
	if root and not vic.isBot and not mv.Rush and not root.Anchored then
		-- 人の 巨大：じぶんの 画面で おされる
		local vel = Vector3.new(dir.X * speed, math.max(6, dir.Y * speed * 0.5), 0)
		vic.hitstunUntil = math.max(vic.hitstunUntil, now + stun)
		;(vic :: any).mvTok = ((vic :: any).mvTok or 0) + vel.Magnitude * 2 + 30
		if self.net then
			self.net:fire(vic.player, "Launch", { vel = vel, stun = stun, by = att.id, pct = 0 })
		end
	elseif root and not mv.Rush and not root.Anchored then
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(dir.X * speed, math.max(v.Y, dir.Y * speed * 0.5), 0)
		vic.hitstunUntil = math.max(vic.hitstunUntil, now + stun)
	end
	self.dirty[vic.arena] = true
	if self.net then
		self.net:fireList(self:viewers(vic.arena), "HitFx", {
			pos = at,
			victim = vic.id,
			attacker = att.id,
			pct = 0,
			power = math.max(speed, 40),
			heavy = mv.Heavy == true,
			fx = mv.Fx,
			job = att.job,
			dir = dir,
			skin = (att :: any).look and (att :: any).look.hit or nil,
			evo = (att :: any).evo or nil,
			boss = true,
			dmg = dmg,
		})
		if boom then
			self.net:fireList(self:viewers(vic.arena), "Item", { e = "boom", by = att.id, pos = at })
		end
	end
	if rb.hp <= 0 then
		vic.attack = nil
		if self.onBossDown then
			self.onBossDown(vic, att)
		end
	end
end

-- 下段で ころぶか：ころぶなら たおれて いる 秒。弱は 2回目（％が 高い・走って いる ときは 1回目）、強は かならず
function FighterService:_trip(vic: Fighter, mv: any, now: number): number?
	if not mv.Trip then
		return nil
	end
	local va, P = vic :: any, JobConfig.Trip
	if now < (va.tripSafe or 0) or not self:_nearGround(vic, 4.6) then
		return nil
	end
	local root = self:rootOf(vic)
	local n = (now - (va.lowT or -99) <= P.Memory and va.lowN or 0) + mv.Trip
	if vic.pct >= P.Pct or (root and math.abs(root.AssemblyLinearVelocity.X) > P.Run) then
		n += 1
	end
	va.lowN, va.lowT = n, now
	if n < 2 then
		return nil
	end
	va.lowN = 0
	local t = P.Time[mv.Trip] or P.Time[1]
	va.downUntil = now + t
	va.tripSafe = now + t + P.Safe
	return t
end

function FighterService:_hit(att: Fighter, vic: Fighter, mv: any, at: Vector3, facing: number, now: number)
	local rb = (vic :: any).raidBoss
	if rb and not rb.giant then
		self:_hitBoss(att, vic, mv, at, facing, now)
		return
	end
	-- ガード中：奥義（れんぞくヒット）いがいは うけとめる
	if (vic :: any).guard and not mv.Hits and not mv.Unblockable then
		self:_block(att, vic, mv, at, facing, now)
		return
	end
	-- アイテムの バリア：1回だけ うけとめて われる
	if (vic :: any).itShield and att ~= vic then
		(vic :: any).itShield = nil
		vic.invulnUntil = math.max(vic.invulnUntil, now + (mv.Hits and ItemConfig.Invuln.Ult or ItemConfig.Invuln.Hit))
		self.dirty[vic.arena] = true
		if self.net then
			self.net:fireList(self:viewers(vic.arena), "Item", { e = "block", by = vic.id, pos = at })
		end
		return
	end
	-- アイテムの 爆弾：つぎの 強い 攻撃が 爆発する
	local boom = (att :: any).itBomb and mv.Heavy and not mv.Hits and not mv.Rush and att ~= vic
	if boom then
		(att :: any).itBomb = nil
	end
	if rb then
		self:_hitBoss(att, vic, mv, at, facing, now, boom)
		return
	end
	local job = JobConfig.get(vic.job)
	local weight = job and job.Weight or 100
	-- ストーリーの NPC は ダメージ ひかえめ（dmgMul）
	local dmg = mv.Damage
	local dm = ((att :: any).dmgMul or 1) * self:powerOf(att, now)
	if dm ~= 1 then
		dmg = math.max(1, math.floor(dmg * dm + 0.5))
	end
	if boom then
		dmg += ItemConfig.get("bomb").Damage
	end
	vic.pct = math.min(999, vic.pct + dmg)
	Traits.landed(att, vic, mv, now)
	if (self :: any).onHit then
		(self :: any).onHit(att, vic)
	end
	if att ~= vic then
		(att :: any).dealt = ((att :: any).dealt or 0) + dmg -- 与えた ダメージ（MVP画面）
	end
	local U = JobConfig.Ult
	if not att.dummy and att.arena ~= nil and not mv.Hits then
		att.meter = math.min(U.Max, att.meter + mv.Damage * U.PerDamageDealt)
	end
	if not mv.Hits then
		vic.meter = math.min(U.Max, vic.meter + mv.Damage * U.PerDamageTaken)
	end
	self.dirty[att.arena] = true
	local speed, stun = Combat.launch(mv.Base, mv.Growth, mv.Damage, vic.pct, weight)
	-- ストーリー：てきは よく 飛び、じぶんは 飛びにくい（kbMul）
	local km = (vic :: any).kbMul
	if km then
		speed *= km
	end
	if boom then
		speed *= ItemConfig.get("bomb").Launch
	end
	local dir = Combat.dir(mv.Angle, facing)
	local vel = dir * speed
	-- 叩きおとす わざ：空中の あいては 真下へ。地面の 近くなら 地面で はねて 上へ
	local spike = mv.Angle < -30 and not mv.Rush
	if spike and self:_nearGround(vic, 5) then
		vel = Vector3.new(vel.X, math.max(8, -vel.Y * 0.6), 0)
		spike = false
	end
	-- 地面に うまらないよう 少しだけ 上むきに
	if vel.Y < 8 and not spike then
		vel = Vector3.new(vel.X, 8, 0)
	end
	-- コンボの かず（あいだが あくと リセット）。ながく つながれたら ぬけやすく する
	local CB = GameConfig.Combo
	local va = vic :: any
	if not va.comboBy or va.comboBy ~= att or now - (vic.lastHitAt or 0) > CB.Gap then
		va.comboBy = att
		va.comboStart = now
		va.comboHits = 0
	end
	va.comboHits += 1
	;(att :: any).bestCombo = math.max((att :: any).bestCombo or 0, va.comboHits)
	local decayed = now - va.comboStart > CB.Decay
	-- 引きよせ わざ：じぶんの すこし 前で とまるように（うしろへ 通りすぎない）
	local stopX = false
	if mv.Link and vic.pct < CB.PctFull then
		-- つなぎ技：その場に とめる（%が 高いほど ふつうの ふっとびに ちかづく）
		local vr = self:rootOf(vic)
		if vr then
			local k = math.clamp((vic.pct - CB.Pct) / (CB.PctFull - CB.Pct), 0, 1)
			local d = at - vr.Position
			local hold = Vector3.new(math.clamp(d.X * 6, -40, 40) + facing * 3, math.clamp(d.Y * 4 + 5, -8, 14), 0)
			vel = hold:Lerp(vel, k)
			speed = math.max(20, speed * k)
			local hs = (decayed and CB.DecayStun or CB.Stun) * (mv.T or 1) -- スローの わざは つぎの だんまで 長めに
			stun = hs + (stun - hs) * k
			stopX = k < 0.5
		end
	elseif mv.Rush then
		-- とちゅうの 1発：あたりの 中に とどめて おく（吹っとばさない）
		local vr = self:rootOf(vic)
		if vr then
			local d = at - vr.Position
			vel = Vector3.new(math.clamp(d.X * 7, -60, 60), math.clamp(d.Y * 5 + 6, -10, 24), 0)
			speed = 20
			stun = mv.Rush
			stopX = true
		end
	elseif mv.PullTo then
		local ar, vr = self:rootOf(att), self:rootOf(vic)
		if ar and vr then
			local T = 0.32
			local dx = (ar.Position.X + facing * mv.PullTo) - vr.Position.X
			local k = (1 - math.exp(-MV.HitstunDrag * T)) / MV.HitstunDrag
			vel = Vector3.new(math.clamp(dx / k, -90, 90), 10, 0)
			speed = vel.Magnitude
			stun = T
			stopX = true
		end
	end
	local trip = self:_trip(vic, mv, now)
	if trip then
		vel = Vector3.new(facing * 7, 9, 0)
		speed, stun, stopX = 30, trip, true
	elseif now < (va.downUntil or 0) and not mv.Rush then
		-- たおれて いる 相手は すこし とびにくい
		vel *= JobConfig.Trip.Kb
		va.downUntil = 0
	end
	vic.hitstunUntil = now + stun
	local slow = mv.Slow
	if slow then
		va.slowUntil = now + stun + slow
	end
	va.recoverUsed = false -- 吹っとばされたら 上＋必殺が もどる
	if va.guard then
		self:_setGuard(vic, false)
	end
	local combo = va.comboHits
	vic.busyUntil = 0
	(vic :: any).lastKey = nil
	vic.attack = nil
	(vic :: any).charge = nil
	vic.lastHitBy = att
	vic.lastHitAt = now
	local root = self:rootOf(vic)
	if vic.isBot then
		if root then
			local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
			-- つよい 当たりだけ たおれて 回る。よわい 当たりは 立ったまま
			local tumble = vel.Magnitude >= (GameConfig.Knockback.TumbleSpeed or 0)
			if hum then
				hum.PlatformStand = tumble
			end
			if not tumble then
				root.AssemblyAngularVelocity = Vector3.zero
				root.CFrame = CFrame.lookAt(root.Position, root.Position + Vector3.new(-facing, 0, 0))
			end
			root.AssemblyLinearVelocity = vel
		end
		(vic :: any).stopXAt = stopX and (now + stun) or nil
	elseif self.net then
		self.net:fire(vic.player, "Launch", { vel = vel, stun = stun, by = att.id, pct = vic.pct, stopX = stopX, slow = slow, trip = trip })
		;(vic :: any).mvTok = ((vic :: any).mvTok or 0) + vel.Magnitude * 2 + 30
		-- 真下へ 叩きおとした ときは 地面で 止まるので、うごいた 長さは しらべない
		if root and not spike then
			vic.launchCheck = { t = now, p0 = root.Position, v = vel }
		end
	end
	if self.net then
		self.net:fireList(self:viewers(vic.arena), "HitFx", {
			pos = at,
			victim = vic.id,
			attacker = att.id,
			pct = vic.pct,
			-- 当たったときに 出る ％は「当てた 人」の ナンバー きせかえ（NPC が 当てたときは うたれた 人の）
			num = FighterService.numSkin(att) or FighterService.numSkin(vic),
			power = speed,
			heavy = mv.Heavy == true or speed > 110,
			fx = mv.Fx,
			job = mv.FromJob or att.job,
			dir = dir,
			skin = (att :: any).look and (att :: any).look.hit or nil,
			evo = (att :: any).evo or nil,
			combo = combo >= 2 and combo or nil,
			slow = slow and stun + slow or nil,
			trip = trip,
			dmg = dmg,
		})
	end
	self.dirty[vic.arena] = true
	if boom then
		if self.net then
			self.net:fireList(self:viewers(vic.arena), "Item", { e = "boom", by = att.id, pos = at })
		end
		-- 近くに いた ほかの 相手も まきこむ
		for _, o in self:inArena(att.arena) do
			local r = o ~= vic and self:_canHit(att, o, now) and self:rootOf(o)
			if r and (r.Position - at).Magnitude <= ItemConfig.get("bomb").Radius then
				self:_hit(att, o, ItemConfig.Blast, at, r.Position.X >= at.X and 1 or -1, now)
			end
		end
	end
end

function FighterService:_canHit(att: Fighter, vic: Fighter, now: number): boolean
	if vic == att or vic.arena ~= att.arena or vic.dead or vic.out or now < vic.invulnUntil then
		return false
	end
	-- おなじ チーム（レイドの なかま）どうしは 当たらない
	local ta = (att :: any).team
	if ta ~= nil and ta == (vic :: any).team then
		return false
	end
	-- 練習人形は 持ち主とだけ たたかう
	local va, aa = vic :: any, att :: any
	if (va.owner and va.owner ~= att) or (aa.owner and aa.owner ~= vic) then
		return false
	end
	-- チュートリアル中の 人は じぶんの 人形とだけ
	if (va.solo and aa.owner ~= vic) or (aa.solo and va.owner ~= att) then
		return false
	end
	local rb = va.raidBoss
	if rb and rb.hp <= 0 then
		return false
	end
	return true
end

----------------------------------------------------------------- とびどうぐ
function FighterService:_spawnProj(f: Fighter, mv: any, now: number)
	local root = self:rootOf(f)
	if not root or not mv.Proj then
		return
	end
	self.projSeq += 1
	local id = self.projSeq
	local gk = (f :: any).giant and GiantConfig.Reach or 1
	local pos = root.Position + Vector3.new(2.2 * gk * f.facing, 0.6, 0)
	pos = Vector3.new(pos.X, pos.Y, f.center.Z)
	local vel = Vector3.new(mv.Proj.Speed * f.facing, 0, 0)
	self.projs[id] = { id = id, owner = f, move = mv, pos = pos, vel = vel, ends = now + mv.Proj.Life, r = mv.Proj.Radius * gk, facing = f.facing, arena = f.arena }
	if self.net then
		self.net:fireList(self:viewers(f.arena), "Proj", { kind = "spawn", id = id, pos = pos, vel = vel, life = mv.Proj.Life, r = mv.Proj.Radius * gk, job = f.job, fx = mv.Fx, evo = (f :: any).evo or nil })
	end
end

function FighterService:_endProj(id: number)
	local pr = self.projs[id]
	if not pr then
		return
	end
	self.projs[id] = nil
	if self.net then
		self.net:fireList(self:viewers(pr.arena), "Proj", { kind = "end", id = id, pos = pr.pos })
	end
end

----------------------------------------------------------------- まいフレーム
-- 瞬間移動・高速移動の チェック（プレイヤーだけ）。歩き・ジャンプ・わざ・吹っとびの ぶんは「動いて いい 長さ」に 入れて おく。
-- 通信が つまって まとめて 動いた ぶんは Cap まで ゆるす。こえたら さいごの 正しい いちへ もどすだけ（追い出しは しない）
function FighterService:_checkMove(f: Fighter, root: BasePart, now: number)
	local fg, C = f :: any, MV.Check
	local p = root.Position
	if f.arena == "lobby" or f.frozen or root.Anchored or not fg.mvP or now < (fg.mvFree or 0) then
		fg.mvP, fg.mvT, fg.mvTok, fg.mvA = p, now, C.Cap, f.attack
		return
	end
	if fg.mvTok < C.Cap then
		fg.mvTok = math.min(C.Cap, fg.mvTok + C.Rate * (now - fg.mvT))
	end
	fg.mvT = now
	-- 新しい わざ：とびだす ぶんを 足す
	local a = f.attack
	if a and a ~= fg.mvA then
		local mv = a.move
		fg.mvTok += ((mv.Lunge or 0) + (mv.SelfVel and mv.SelfVel.Magnitude or 0)) * (JobConfig.total(mv) + 0.3) + (mv.Rewind or 0)
	end
	fg.mvA = a
	local d = Vector3.new(p.X - fg.mvP.X, math.max(0, p.Y - fg.mvP.Y), 0).Magnitude
	if d > fg.mvTok then
		fg.mvBad = (fg.mvBad or 0) + 1
		root.CFrame = root.CFrame - p + fg.mvP
		root.AssemblyLinearVelocity = Vector3.zero
		return
	end
	fg.mvTok -= d
	fg.mvP = p
end

function FighterService:step(dt: number)
	local now = self.clock()
	-- いちの 記録
	for _, f in self.byPlayer do
		if not f.dead then
			local r = self:rootOf(f)
			if r then
				if not f.isBot then
					self:_checkMove(f, r, now)
				end
				table.insert(f.hist, { t = now, p = r.Position })
				while #f.hist > 2 and now - f.hist[1].t > L.History do
					table.remove(f.hist, 1)
				end
			end
		end
	end

	for _, f in self.byPlayer do
		local fg = f :: any
		-- 鬼の 怒り：ダメージに あわせて 炎を 4だんかいで 強くする（きせかえた あとも つけなおす）
		local rj = JobConfig.get(f.job)
		if rj and rj.Rage then
			local lv = f.dead and 0 or math.ceil(JobConfig.rage(f.job, f.pct) * 4) / 4
			local ch = f.player.Character
			local mu = ch and ch:FindFirstChild("Mutation")
			if mu and mu:GetAttribute("Rage") ~= lv then
				mu:SetAttribute("Rage", lv)
				Mutation.rage(ch, lv)
			end
		end
		Traits.step(self, f, now)
		-- ガードゲージ（かまえて いると へる、といて いると もどる）
		if fg.powerUntil and now >= fg.powerUntil then
			self:_endPower(f, true)
		end
		if fg.itPower and now >= fg.itPower or fg.itSpeed and now >= fg.itSpeed then
			fg.itPower, fg.itSpeed = nil, nil
			self.dirty[f.arena] = true
		end
		if fg.guard then
			fg.gp = (fg.gp or G.Max) - G.Drain * dt
			if fg.gp <= 0 then
				fg.gp = 0
				self:_setGuard(f, false)
			end
		elseif (fg.gp or G.Max) < G.Max then
			fg.gp = math.min(G.Max, (fg.gp or G.Max) + G.Regen * dt)
		end
		-- 出なおし
		if f.dead then
			if not f.out and f.respawnAt and now >= f.respawnAt then
				self:respawn(f)
			end
			continue
		end
		local root = self:rootOf(f)
		-- 場外
		if root and f.stage and Combat.outOfBlast(root.Position, f.center, f.stage.Blast) then
			local gb = (f :: any).raidBoss
			if gb and gb.giant then
				-- 巨大戦：おちても KO に ならず、HP が へって もどる
				if gb.hp > 0 then
					gb.hp = math.max(1, gb.hp - math.floor(gb.maxHp * GiantConfig.FallHp))
					f.falls += 1
					self:respawn(f)
				end
				continue
			elseif gb then
				-- ボスは 場外で おちない：まんなかに もどる
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = CFrame.lookAt(f.center + Vector3.new(0, 16, 0), f.center + Vector3.new(f.facing, 16, 0))
				continue
			end
			self:_ko(f, now)
			continue
		end
		-- 着地したら 上＋必殺が もどる
		if fg.recoverUsed and root and now - fg.recoverT > 0.25 and root.AssemblyLinearVelocity.Y <= 5 and self:_nearGround(f, 4) then
			fg.recoverUsed = false
		end
		-- NPC の ひるみ（よこ方向に へらしていく）
		if f.isBot and root then
			local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
			-- 時間を おそく された NPC（もとの 速さを おぼえて おく）
			-- （アイテムの スピードアップも ここで）
			if hum and (fg.slowUntil or fg.itSpeed or fg.slowBase) then
				local mul = (fg.slowUntil and now < fg.slowUntil and MV.SlowMul or 1) * (fg.itSpeed and ItemConfig.get("speed").Mul or 1)
				if mul ~= 1 then
					fg.slowBase = fg.slowBase or hum.WalkSpeed
					hum.WalkSpeed = fg.slowBase * mul
				else
					if fg.slowBase then
						hum.WalkSpeed = fg.slowBase
					end
					fg.slowBase, fg.slowUntil = nil, nil
				end
			end
			if now < f.hitstunUntil then
				local v = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(v.X * math.max(0, 1 - MV.HitstunDrag * dt), v.Y, 0)
			elseif hum and hum.PlatformStand then
				hum.PlatformStand = false
				if (f :: any).stopXAt then
					(f :: any).stopXAt = nil
					local v = root.AssemblyLinearVelocity
					root.AssemblyLinearVelocity = Vector3.new(0, math.min(v.Y, 0), 0)
				end
			end
		end
		-- 吹っとびを 無視していないか（プレイヤー）
		local lc = f.launchCheck
		if lc and root and now - lc.t > 0.3 then
			f.launchCheck = nil
			local expect = lc.v * 0.3
			local moved = root.Position - lc.p0
			if expect.Magnitude > 12 and moved:Dot(expect.Unit) < expect.Magnitude * 0.25 then
				-- ほとんど うごいていない：サーバーが とばしなおす
				local fixed = lc.p0 + expect * 0.6
				;(f :: any).mvFree = now + 0.5
				root.CFrame = CFrame.new(Vector3.new(fixed.X, fixed.Y, f.center.Z)) * (root.CFrame - root.Position)
				root.AssemblyLinearVelocity = lc.v * 0.6
			end
		end
		-- タメ：ながすぎたら じどうで はなす（はなす 合図が とどかなくても すすむ）
		local ch = (f :: any).charge
		if ch and now > ch.t0 + JobConfig.Charge.Max + 0.3 then
			self:_release(f, now)
		end
		-- わざの 当たり
		local a = f.attack
		if a then
			local mv = a.move
			local t1 = a.t0 + mv.Startup
			local t2 = t1 + mv.Active
			if mv.Proj then
				if not a.projDone and now >= t1 then
					a.projDone = true
					self:_spawnProj(f, mv, now)
				end
				if now >= t1 + 0.05 then
					f.attack = nil
				end
			elseif now >= t1 and now <= t2 + 0.03 and root and mv.Hit then
				local gk = (f :: any).giant and GiantConfig.Reach or 1
				local c = Combat.hitCenter(root.Position, a.facing, mv.Hit.X * gk, mv.Hit.Y * gk)
				local rewind = f.isBot and 0 or math.clamp(self.ping(f.player), 0, L.MaxRewind)
				-- れんぞくヒット（奥義）：だんごとに あてなおせる。さいごの だんで 吹っとばす
				local useMv = mv
				local hits = mv.Hits or 1
				if hits > 1 then
					local wave = math.clamp(math.floor((now - t1) / (mv.Active / hits)), 0, hits - 1)
					if wave ~= (a.wave or 0) then
						a.wave = wave
						table.clear(a.hit)
					end
					useMv = FighterService.rushMove(mv, wave < hits - 1)
				end
				for _, v in self.byPlayer do
					if not a.hit[v] and self:_canHit(f, v, now) then
						local vp = self:posAt(v, now - rewind)
						if vp and Combat.touches(c, mv.Hit.R * gk + ((v :: any).hurtR or 0), vp) then
							a.hit[v] = true
							local face = a.facing
							local at = c
							if mv.Both then -- 下スマッシュ：じぶんから 外へ
								face = vp.X >= root.Position.X and 1 or -1
								at = Vector3.new((c.X + vp.X) / 2, c.Y, c.Z)
							end
							self:_hit(f, v, useMv, at, face, now)
						end
					end
				end
				if mv.Erase then
					Traits.erase(self, f, c, mv.Hit.R * gk)
				end
				-- ほかの まと（スライム・ラッシュの スライム など）
				if self.extraHit then
					self.extraHit(f, c, mv.Hit.R * gk, useMv, a.facing, now, a.hit)
				end
			elseif now > t2 + 0.03 then
				f.attack = nil
			end
		end
	end

	-- とびどうぐ
	local back = {}
	for id, pr in self.projs do
		if pr.frozenUntil and now < pr.frozenUntil then
			continue
		end
		pr.pos += pr.vel * dt
		if now >= pr.ends or not self.byPlayer[pr.owner.player] then
			self:_endProj(id)
			continue
		end
		local gone = false
		-- うった 人の 画面で 見えていた いちで あてる（近接と おなじ さかのぼり。ないと 当たって 見えても すりぬける）
		local own = pr.owner
		local rewind = own.isBot and 0 or math.clamp(self.ping(own.player), 0, L.MaxRewind)
		for _, v in self.byPlayer do
			if self:_canHit(pr.owner, v, now) then
				local vp = self:posAt(v, now - rewind)
				if vp and Combat.touches(pr.pos, pr.r + ((v :: any).hurtR or 0), vp) then
					if Traits.canReflect(v, now) then
						table.insert(back, Traits.reflect(self, pr, v, now))
						self:_endProj(id)
						gone = true
						break
					end
					self:_hit(pr.owner, v, pr.move, pr.pos, pr.facing, now)
					self:_endProj(id)
					gone = true
					break
				end
			end
		end
		if not gone and self.extraHit and self.extraHit(pr.owner, pr.pos, pr.r, pr.move, pr.facing, now, nil) then
			self:_endProj(id)
		end
	end

	for _, q in back do
		Traits.launch(self, q, now)
	end

	-- %・ストックの 一覧（かわった 会場だけ、1秒に 10回まで）
	if now - self.lastSnap >= 0.1 then
		self.lastSnap = now
		for arena in self.dirty do
			self:_sendSnapshot(arena)
		end
		table.clear(self.dirty)
	end
end

function FighterService:snapshot(arena: any)
	local list = {}
	for _, f in self.byPlayer do
		if f.arena == arena then
			local rb = (f :: any).raidBoss
			local fa, now = f :: any, self.clock()
			local it = (fa.itPower or fa.itSpeed or fa.itShield or fa.itBomb) and { p = fa.itPower and math.max(0, fa.itPower - now), s = fa.itSpeed and math.max(0, fa.itSpeed - now), g = fa.itShield, b = fa.itBomb } or nil
			table.insert(list, { it = it, id = f.id, name = f.name, job = f.job, face = (f :: any).face, pct = f.pct, num = typeof(f.player) == "Instance" and (f.player :: any):GetAttribute("HA_Num") or nil, meter = math.floor(f.meter), stocks = f.stocks, bot = f.isBot, dead = f.dead, out = f.out, kos = f.kos, dummy = f.dummy, power = (f :: any).powerUntil and math.max(0, (f :: any).powerUntil - self.clock()) or nil, owner = (f :: any).owner and (f :: any).owner.id or nil, team = (f :: any).team, hp = rb and rb.hp or nil, maxHp = rb and rb.maxHp or nil, boss = rb and rb.bossId or nil, enraged = rb and rb.enraged or nil })
		end
	end
	table.sort(list, function(a, b)
		return a.id > b.id
	end)
	return list
end

function FighterService:_sendSnapshot(arena: any)
	if self.net then
		self.net:fireList(self:viewers(arena), "Fighters", { arena = arena, list = self:snapshot(arena) })
	end
end

function FighterService:markDirty(arena: any)
	self.dirty[arena] = true
end

-- ロビーの 中心と ステージ（べんり）
function FighterService.lobby()
	return "lobby", StageConfig.LobbyCenter, StageConfig.Lobby
end

return FighterService
