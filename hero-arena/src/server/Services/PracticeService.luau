--!strict
-- 練習部屋：へや（ROOM）とは べつの、いつでも 入れる スペース。
--  * みんな 同じ 場所：プレイヤーどうしは じゆうに なぐりあえる（勝ち負け・ストック・ほうび なし）
--  * ひとりに 1体 じぶん専用の 練習人形（ほかの 人の 攻撃は 当たらない）
--  * 人形の うごき・%、奥義ゲージ、%リセットを じぶんで えらべる
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local StageConfig = require(Shared:WaitForChild("Config"):WaitForChild("StageConfig"))
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))

local PracticeService = {}
PracticeService.__index = PracticeService

PracticeService.Arena = "practice"
PracticeService.Modes = { "stand", "guard", "jump", "fight" }
PracticeService.Pcts = { 0, 50, 100, 150 }
local BACK = 1.8 -- さいごに 当ててから この 秒で 人形の %を もとに もどす

function PracticeService.new(deps: any)
	return setmetatable({
		fighters = deps.fighters,
		bots = deps.bots,
		stages = deps.stages,
		clock = deps.clock or os.clock,
		center = StageConfig.PracticeCenter,
		stage = StageConfig.Practice,
		built = false,
		who = {} :: { [any]: any },
	}, PracticeService)
end

function PracticeService:has(plr: any): boolean
	return self.who[plr] ~= nil
end

function PracticeService:count(): number
	local n = 0
	for _ in self.who do
		n += 1
	end
	return n
end

function PracticeService:enter(plr: any): (boolean, string?)
	local f = self.fighters:get(plr)
	if not f then
		return false, "LOADING"
	end
	if self.who[plr] then
		return true
	end
	if not self.built then
		-- はじめての 人が 来た ときに 作る
		self.built = true
		if self.stages then
			self.stages:build(self.center, self.stage, "Practice")
		end
	end
	local st: any = { f = f, mode = "stand", base = 0, max = true, jumpAt = 0 }
	self.who[plr] = st
	f.team = nil
	self.fighters:setArena(f, PracticeService.Arena, self.center, self.stage)
	self.fighters:respawn(f, self:count())
	local bot = self.bots:create("rock", true)
	st.bot = bot
	local d = self.fighters:add(bot, bot.job, PracticeService.Arena, self.center, self.stage)
	d.dummy = true
	d.owner = f
	d.name = "練習人形"
	st.dummy = d
	self.fighters:respawn(d, 1)
	self:_front(st)
	return true
end

-- 人形だけ かたづける（サーバーから ぬけた ときも）
function PracticeService:drop(plr: any): boolean
	local st = self.who[plr]
	if not st then
		return false
	end
	self.who[plr] = nil
	st.f.solo = nil
	self.fighters:remove(st.bot)
	self.bots:destroy(st.bot)
	return true
end

function PracticeService:leave(plr: any): boolean
	if not self:drop(plr) then
		return false
	end
	local f = self.fighters:get(plr)
	if f and f.arena == PracticeService.Arena then
		local arena, center, stage = self.fighters.lobby()
		f.meter = 0
		self.fighters:setArena(f, arena, center, stage)
		self.fighters:respawn(f, math.random(1, 4))
	end
	return true
end

-- 人形を じぶんの 前に
function PracticeService:_front(st: any)
	local d, f = st.dummy, st.f
	local root = self.fighters:rootOf(d)
	if not root or d.dead then
		return
	end
	local mine = self.fighters:rootOf(f)
	local half = self.stage.Main.W / 2 - 6
	local x = (mine and not f.dead) and mine.Position.X - self.center.X or 0
	local dir = f.facing ~= 0 and f.facing or 1
	local to = x + dir * 8
	if math.abs(to) > half then
		to = x - dir * 8
	end
	to = math.clamp(to, -half, half)
	local side = to > x and -1 or 1
	local pos = self.center + Vector3.new(to, 3.2, 0)
	root.Anchored = false
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = CFrame.lookAt(pos, pos + Vector3.new(side, 0, 0))
	d.facing = side
	d.hitstunUntil = 0
	d.attack = nil
end

function PracticeService:set(plr: any, act: string, n: number?): (boolean, string?)
	local st = self.who[plr]
	if not st then
		return false, "NOT_IN_MATCH"
	end
	if act == "mode" then
		local m = PracticeService.Modes[n or 0]
		if not m then
			return false, "BAD_ARGS"
		end
		st.mode = m
		st.bot.ai = m == "fight" and "fighter" or "dummy"
		st.bot.skill = 0.55
		if m ~= "guard" and st.dummy.guard then
			self.fighters:_setGuard(st.dummy, false)
		end
	elseif act == "pct" then
		local p = PracticeService.Pcts[n or 0]
		if not p then
			return false, "BAD_ARGS"
		end
		st.base = p
		st.dummy.pct = p
	elseif act == "max" then
		st.max = n == 1
		if not st.max then
			st.f.meter = 0
		end
	elseif act == "tutor" then
		-- チュートリアル … 1:はじめる（ほかの 人の 攻撃が 当たらない・ゲージ 0）  2:おわり  3:ふっとばす れんしゅう（%が 高い）
		if n == 1 then
			st.f.solo = true
			st.max = false
			st.f.meter = 0
			st.mode, st.bot.ai = "stand", "dummy"
			st.base, st.dummy.pct = 0, 0
			self:_front(st)
		elseif n == 2 then
			st.f.solo = nil
			st.base, st.dummy.pct = 0, 0
		elseif n == 3 then
			st.base, st.dummy.pct = 220, 220
			self:_front(st)
		else
			return false, "BAD_ARGS"
		end
	elseif act == "reset" then
		st.f.pct = 0
		st.dummy.pct = st.base
		self:_front(st)
	else
		return false, "BAD_ARGS"
	end
	self.fighters:markDirty(PracticeService.Arena)
	return true
end

function PracticeService:tick()
	local now = self.clock()
	for _, st in self.who do
		local f, d = st.f, st.dummy
		-- 奥義ゲージ いつも MAX（奥義の うごきが おわってから）
		if st.max and not f.dead and f.meter < JobConfig.Ult.Max and now >= f.busyUntil then
			f.meter = JobConfig.Ult.Max
			self.fighters:markDirty(f.arena)
		end
		if d.dead then
			st.wasDead = true
			continue
		end
		if st.wasDead then
			st.wasDead = false
			d.pct = st.base
			self:_front(st)
		end
		local root = self.fighters:rootOf(d)
		if not root then
			continue
		end
		-- コンボが おわったら もとの %に もどす
		if d.pct ~= st.base and st.mode ~= "fight" and now - (d.lastHitAt or 0) > BACK then
			d.pct = st.base
			self.fighters:markDirty(d.arena)
		end
		local calm = now >= d.hitstunUntil and now >= d.busyUntil
		if st.mode == "guard" then
			d.gp = GameConfig.Guard.Max -- われない
			if calm and not d.guard then
				self.fighters:guard(st.bot, true)
			end
		elseif st.mode == "jump" and calm and now >= st.jumpAt and math.abs(root.AssemblyLinearVelocity.Y) < 2 then
			st.jumpAt = now + 1.3
			local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.Jump = true
			end
		end
	end
end

return PracticeService
