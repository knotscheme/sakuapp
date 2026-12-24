--!strict
-- NPC：たりない 人数を うめる 相手と、ロビーの 練習人形。サーバーが うごかす。
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local GiantConfig = require(Shared:WaitForChild("Config"):WaitForChild("GiantConfig"))
local BossConfig = require(Shared:WaitForChild("Config"):WaitForChild("BossConfig"))
local Mutation = require(Shared:WaitForChild("Mutation"))

local B = GameConfig.Bots
local MV = GameConfig.Move

local BotService = {}
BotService.__index = BotService

export type Bot = {
	IsBot: boolean,
	UserId: number,
	Name: string,
	DisplayName: string,
	Character: Model?,
	ai: string, -- "fighter" | "dummy"
	skill: number?, -- 1 = ふつう、小さいほど よわい（ストーリー）
	job: string,
	seq: number,
	nextThink: number,
	nextAttack: number,
	airJumps: number,
	usedRecover: boolean,
	jumpCd: number,
}

local SUITS = {
	Color3.fromRGB(40, 45, 70),
	Color3.fromRGB(70, 40, 90),
	Color3.fromRGB(30, 80, 70),
	Color3.fromRGB(90, 50, 40),
}
local SKIN = { Color3.fromRGB(255, 220, 190), Color3.fromRGB(225, 180, 140), Color3.fromRGB(160, 110, 80) }

-- deps: { fighters, clock, folder }
function BotService.new(deps: any)
	local self = setmetatable({}, BotService)
	self.fighters = deps.fighters
	self.clock = deps.clock or os.clock
	self.folder = deps.folder
	self.bots = {} :: { [Bot]: boolean }
	self.seq = 0
	self.nameIdx = 0
	return self
end

local ANIMS = { idle = 507766388, walk = 507777826, run = 507767714, jump = 507765000, fall = 507767968 }
local animTracks: { [Model]: { [string]: AnimationTrack } } = setmetatable({}, { __mode = "k" }) :: any

-- いまの うごきに あう アニメを ながす
local function playAnim(rig: Model, want: string, speed: number?)
	local tracks = animTracks[rig]
	if not tracks then
		return
	end
	local cur = rig:GetAttribute("HA_Anim")
	local tr = tracks[want]
	if cur ~= want then
		for k, t in tracks do
			if k ~= want and t.IsPlaying then
				t:Stop(0.15)
			end
		end
		if tr then
			tr:Play(0.15)
		end
		rig:SetAttribute("HA_Anim", want)
	end
	if tr and speed then
		tr:AdjustSpeed(speed)
	end
end

function BotService:_rig(name: string, job: string, dummy: boolean): Model?
	local desc = Instance.new("HumanoidDescription")
	local skin = SKIN[math.random(#SKIN)]
	local suit = SUITS[math.random(#SUITS)]
	local jc = JobConfig.get(job)
	desc.HeadColor = skin
	desc.LeftArmColor = skin
	desc.RightArmColor = skin
	desc.TorsoColor = dummy and Color3.fromRGB(200, 190, 170) or suit
	desc.LeftLegColor = dummy and Color3.fromRGB(170, 160, 140) or (jc and jc.Color:Lerp(suit, 0.5) or suit)
	desc.RightLegColor = desc.LeftLegColor
	local ok, rig = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not rig then
		return nil
	end
	rig.Name = "NPC_" .. name
	local hum = rig:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayName = name
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
		hum.NameDisplayDistance = 120
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.BreakJointsOnDeath = false
		hum.RequiresNeck = false
		hum.WalkSpeed = MV.WalkSpeed * (jc and jc.Speed or 1) * 0.92
		hum.UseJumpPower = true
		hum.JumpPower = MV.JumpPower
		hum.AutoRotate = false
		hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
		hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
		hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	end
	-- 歩く・立つ・ジャンプの アニメ（Roblox 標準）。NPC は Animate が ないので ここで つける
	if hum then
		local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
		animator.Parent = hum
		local tracks = {}
		for k, aid in ANIMS do
			local a = Instance.new("Animation")
			a.AnimationId = "rbxassetid://" .. aid
			local okT, tr = pcall(function()
				return animator:LoadAnimation(a)
			end)
			if okT and tr then
				tr.Looped = k ~= "jump"
				tr.Priority = k == "idle" and Enum.AnimationPriority.Idle or Enum.AnimationPriority.Movement
				tracks[k] = tr
			end
		end
		rig:SetAttribute("HA_Anim", "")
		animTracks[rig] = tracks
	end
	rig:PivotTo(CFrame.new(0, -500, 0))
	rig.Parent = self.folder or workspace
	if not dummy then
		Mutation.apply(rig, job, true)
	end
	for _, d in rig:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = "Fighters"
		end
	end
	local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
	end
	return rig
end

function BotService:create(job: string?, dummy: boolean?): Bot
	self.seq += 1
	self.nameIdx = self.nameIdx % #B.Names + 1
	local name = dummy and ("練習人形" .. self.seq) or B.Names[self.nameIdx]
	local j = job or JobConfig.List[math.random(#JobConfig.List)].Id
	local bot: Bot = {
		IsBot = true,
		UserId = -self.seq,
		Name = name,
		DisplayName = name,
		Character = nil,
		ai = dummy and "dummy" or "fighter",
		job = j,
		seq = 0,
		nextThink = 0,
		nextAttack = 0,
		airJumps = JobConfig.airJumps(j, MV.MaxAirJumps),
		usedRecover = false,
		jumpCd = 0,
	}
	bot.Character = self:_rig(name, j, dummy == true)
	if bot.Character then
		bot.Character:SetAttribute("FighterId", bot.UserId)
	end
	self.bots[bot] = true
	return bot
end

-- レイドの ボス：2ばいの 大きさ・おもい
function BotService:createBoss(cfg: any): Bot
	local bot = self:create(cfg.Job)
	bot.ai = "boss"
	bot.Name = cfg.Name
	bot.DisplayName = cfg.Name
	local rig = bot.Character
	if rig then
		rig.Name = "BOSS_" .. cfg.Id
		Mutation.apply(rig, cfg.Job, true, cfg.Id) -- ボス せんようの 3D モデル
		pcall(function()
			rig:ScaleTo(cfg.Scale or 2)
		end)
		for _, d in rig:GetDescendants() do
			if d:IsA("BasePart") then
				d.CollisionGroup = "Fighters"
			end
		end
		local hum = rig:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.DisplayName = cfg.Name
			hum.WalkSpeed = cfg.Speed or 7
			hum.NameDisplayDistance = 200
		end
		rig:SetAttribute("RaidBoss", cfg.Id)
	end
	return bot
end

-- ストーリーの ボス：NPC に せんようの すがたを きせる（わざ・強さは Job の まま）
function BotService:dress(bot: Bot, id: string)
	local cfg = BossConfig.get(id)
	local rig = bot.Character
	if not cfg or not rig then
		return
	end
	rig.Name = "BOSS_" .. cfg.Id
	Mutation.apply(rig, bot.job, true, cfg.Id)
	local mu = rig:FindFirstChild("Mutation")
	if mu then
		mu:SetAttribute("Fx", cfg.Fx)
	end
	pcall(rig.ScaleTo, rig, BossConfig.Scale)
	for _, d in rig:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = "Fighters"
		end
	end
end

function BotService:destroy(bot: Bot)
	self.bots[bot] = nil
	if bot.Character then
		bot.Character:Destroy()
		bot.Character = nil
	end
end

local function sign(x: number): number
	return x > 0 and 1 or (x < 0 and -1 or 0)
end

function BotService:_attack(bot: Bot, key: string, facing: number)
	bot.seq += 1
	self.fighters:attack(bot, key, facing, bot.seq)
end

function BotService:step()
	local now = self.clock()
	for bot in self.bots do
		local ok, err = pcall(self._stepOne, self, bot, now)
		if not ok then
			warn("[Bot] " .. tostring(err))
		end
	end
end

function BotService:_stepOne(bot: Bot, now: number)
	local f = self.fighters:get(bot)
	local char = bot.Character
	if not f or not char then
		return
	end
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or root.Anchored then
		return
	end
	-- 平面に のせる ＋ むき
	local p = root.Position
	local c = f.center
	local look = root.CFrame.LookVector
	if math.abs(p.Z - c.Z) > 0.05 or math.abs(look.Z) > 0.05 or sign(look.X) ~= f.facing then
		local v = root.AssemblyLinearVelocity
		root.CFrame = CFrame.lookAt(Vector3.new(p.X, p.Y, c.Z), Vector3.new(p.X + f.facing, p.Y, c.Z))
		if math.abs(v.Z) > 0.01 then
			root.AssemblyLinearVelocity = Vector3.new(v.X, v.Y, 0)
		end
	end
	local grounded = hum.FloorMaterial ~= Enum.Material.Air
	if grounded then
		bot.airJumps = JobConfig.airJumps(bot.job, MV.MaxAirJumps)
		bot.usedRecover = false
	end
	-- アニメ
	do
		local v = root.AssemblyLinearVelocity
		local sp = math.abs(v.X)
		if hum.PlatformStand then
			playAnim(char, "fall")
		elseif not grounded then
			playAnim(char, v.Y > 2 and "jump" or "fall")
		elseif sp > 1.5 then
			playAnim(char, "walk", math.clamp(sp / 14, 0.6, 1.8))
		else
			playAnim(char, "idle")
		end
	end
	if f.dead or f.frozen or now < f.hitstunUntil then
		hum:Move(Vector3.zero)
		return
	end
	-- ガード中は うごかない。時間が きたら とく
	if (f :: any).guard then
		hum:Move(Vector3.zero)
		if now >= (bot.guardUntil or 0) then
			self.fighters:guard(bot, false)
		end
		return
	end
	if bot.ai == "dummy" or bot.ai == "boss" then
		-- ボスは RaidService が うごかす
		if bot.ai == "dummy" then
			hum:Move(Vector3.zero)
		end
		return
	end
	if now < bot.nextThink then
		return
	end
	bot.nextThink = now + B.Think
	local st = f.stage
	local half = st.Main.W / 2
	local rel = p - c
	local busy = now < f.busyUntil
	-- 場外から もどる
	local off = math.abs(rel.X) > half - 0.5 or rel.Y < -1.5
	if off then
		local d = sign(-rel.X)
		f.facing = d ~= 0 and d or f.facing
		hum:Move(Vector3.new(d, 0, 0))
		local v = root.AssemblyLinearVelocity
		if not busy and v.Y < 4 then
			if bot.airJumps > 0 and now >= bot.jumpCd then
				bot.airJumps -= 1
				bot.jumpCd = now + 0.35
				root.AssemblyLinearVelocity = Vector3.new(v.X, JobConfig.airJumpVel(bot.job, MV.DoubleJump), 0)
			elseif not bot.usedRecover and (rel.Y < 2 or math.abs(rel.X) > half + 6) then
				bot.usedRecover = true
				self:_attack(bot, "recover", f.facing)
			end
		end
		return
	end
	-- ステージの 仕掛け：気づいたら にげる・とびこえる
	if (self :: any).danger then
		local away, jump = (self :: any).danger(f, p)
		if away then
			if not busy and away ~= 0 then
				f.facing = away
			end
			hum:Move(Vector3.new(away, 0, 0))
			if jump and now >= bot.jumpCd then
				if grounded then
					bot.jumpCd = now + 0.28
					hum.Jump = true
				elseif bot.airJumps > 0 and root.AssemblyLinearVelocity.Y < 6 then
					bot.airJumps -= 1
					bot.jumpCd = now + 0.35
					root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, JobConfig.airJumpVel(bot.job, MV.DoubleJump), 0)
				end
			end
			return
		end
	end
	-- いちばん 近い 相手
	local best, bd, bestF = nil, math.huge, nil
	for _, o in self.fighters:inArena(f.arena) do
		local ob = (o :: any).raidBoss
		local sameTeam = (f :: any).team ~= nil and (f :: any).team == (o :: any).team
		local ow = (f :: any).owner
		if o ~= f and not o.dead and not o.out and not sameTeam and (not ow or ow == o) and not (ob and ob.hp <= 0) then
			local r = self.fighters:rootOf(o)
			if r then
				local d = (r.Position - p).Magnitude
				if d < bd then
					best, bd, bestF = r, d, o
				end
			end
		end
	end
	if not best then
		hum:Move(Vector3.zero)
		return
	end
	local tp = (best :: BasePart).Position
	local dx = tp.X - p.X
	local dy = tp.Y - p.Y
	-- 巨大戦：とどく 長さと あいての 大きさ（高さは 足もとで くらべる）
	local myK = (f :: any).giant and GiantConfig.Reach or 1
	local bodyR = (bestF :: any).hurtR or 0
	if (f :: any).giant or (bestF :: any).giant then
		dy += 3 * (GiantConfig.Scale - 1) * (((f :: any).giant and 1 or 0) - ((bestF :: any).giant and 1 or 0))
	end
	if not busy then
		f.facing = sign(dx) ~= 0 and sign(dx) or f.facing
	end
	-- アイテムが 近くに おちて いて、相手が すぐ そばに いなければ 取りに いく（虹色カプセルは なぐって わる）
	local goal = bd > 6 and (self :: any).itemGoal and (self :: any).itemGoal(f, p)
	if goal then
		local gx, gy = goal.pos.X - p.X, goal.pos.Y - p.Y
		if not busy then
			f.facing = sign(gx) ~= 0 and sign(gx) or f.facing
		end
		local near = goal.hit and math.abs(gx) < 3.4
		hum:Move(near and Vector3.zero or Vector3.new(sign(gx), 0, 0))
		if gy > 5 and grounded and now >= bot.jumpCd then
			bot.jumpCd = now + 0.9
			hum.Jump = true
		end
		if near and not busy and math.abs(gy) < 4 and now >= bot.nextAttack then
			bot.nextAttack = now + B.ReactTime * 1.6
			self:_attack(bot, "attack", f.facing)
		end
		return
	end
	-- 足場の はしで とまる
	local wantDir = sign(dx)
	local nextX = rel.X + wantDir * 3
	if math.abs(nextX) > half - 2 and math.abs(tp.X - c.X) > half then
		wantDir = 0
	end
	if math.abs(dx) > 4.5 * myK + bodyR then
		hum:Move(Vector3.new(wantDir, 0, 0))
	else
		hum:Move(Vector3.new(wantDir * 0.2, 0, 0))
	end
	-- 上に いたら ジャンプ
	if dy > 6 and grounded and now >= bot.jumpCd and math.random() < 0.4 then
		bot.jumpCd = now + 0.6
		hum.Jump = true
	end
	local adx = math.max(0, math.abs(dx) - bodyR) / myK
	local skill = bot.skill or 1
	-- あいての わざを 見て ガード（1回の わざに つき 1回だけ 考える）
	local oa = bestF and bestF.attack
	if oa and oa ~= bot.seenAtk and not busy and grounded and adx < 7 and math.abs(dy) < 4 then
		bot.seenAtk = oa
		if math.random() < B.GuardChance * skill and self.fighters:guard(bot, true) then
			bot.guardUntil = now + 0.35 + math.random() * 0.35
			hum:Move(Vector3.zero)
			return
		end
	end
	if busy or now < bot.nextAttack then
		return
	end
	local key: string? = nil
	local ultR = (bot.job == "beast" and 14) or 8
	if f.meter >= 100 and adx < ultR and math.abs(dy) < 5 and math.random() < 0.5 then
		key = "ult"
	elseif not grounded and dy < -2 and dy > -9 and adx < 3.5 then
		-- 空中から 真下の あいてへ 下げり（ときどき メテオダイブ）
		key = (dy < -4 and math.random() < 0.35) and "downSp" or "down"
	elseif adx < 5.5 and math.abs(dy) < 5 then
		if math.random() < B.AttackChance then
			local tf = nil
			for _, o in self.fighters:inArena(f.arena) do
				if self.fighters:rootOf(o) == best then
					tf = o
				end
			end
			local pct = tf and tf.pct or 0
			local r = math.random()
			if dy > 3 then
				key = grounded and pct > 60 and r < 0.4 and "upSm" or "up"
			elseif tf and now < ((tf :: any).downUntil or 0) then
				key = "side" -- ころんだ 相手には スマッシュ
			elseif grounded and r < 0.16 then
				-- 足もとを ねらう（ガードや 近づきすぎへの 下スマッシュも）
				key = pct > 70 and adx < 3.5 and r < 0.05 and "downSm" or (r < 0.07 and "low2" or "low")
			elseif pct > 80 and math.random() < 0.6 then
				key = "side"
			else
				key = math.random() < 0.3 and "side" or "attack"
			end
		end
	else
		-- ひっさつは わざの しゅるいで つかいどころを きめる
		local sp = JobConfig.move(bot.job, "special")
		if sp and math.abs(dy) < 3 then
			if sp.Proj and adx > 10 and adx < 34 and math.random() < 0.25 then
				key = "special"
			elseif sp.PullTo and adx > 5 and adx < 12 and math.random() < 0.3 then
				key = "special"
			elseif sp.Lunge and adx > 8 and adx < 20 and math.random() < 0.15 then
				key = "special"
			end
		end
	end
	-- よわい NPC（ストーリー）は ときどき なにも しない
	-- （よわくても ちゃんと こうげきは する。間が あくだけ）
	if key and math.random() < (1 - skill) * 0.45 then
		key = nil
		bot.nextAttack = now + B.ReactTime * (1 + (1 - skill))
	end
	if key == "ult" and skill < 0.6 then
		key = "attack"
	end
	if key then
		bot.nextAttack = now + B.ReactTime * (0.6 + math.random() * 0.8) / math.max(0.45, bot.skill or 1)
		self:_attack(bot, key, f.facing)
	end
end

return BotService
