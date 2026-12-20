--!strict
-- NPC（まほうのおともだち）：人数が たりないときだけ 試合に入る。
-- からだは サーバーが うごかし、撃つのは 人と同じ CombatService:fire を通す（ずるなし・同じルール）。
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local WeaponConfig = require(Shared:WaitForChild("Config"):WaitForChild("WeaponConfig"))
local CostumeConfig = require(Shared:WaitForChild("Config"):WaitForChild("CostumeConfig"))
local Costume = require(Shared:WaitForChild("Costume"))

local B = GameConfig.Bots

local BotService = {}
BotService.__index = BotService

export type Bot = {
	IsBot: boolean,
	UserId: number,
	Name: string,
	DisplayName: string,
	WeaponId: string,
	Character: Model?,
	-- AI
	target: any?,
	seenAt: number,
	nextShot: number,
	strafe: number,
	strafeUntil: number,
	seq: number,
	nextJump: number,
}

local SKIN = {
	Color3.fromRGB(255, 224, 205),
	Color3.fromRGB(245, 205, 180),
	Color3.fromRGB(230, 185, 150),
}
local OUTFIT = {
	Color3.fromRGB(255, 160, 205),
	Color3.fromRGB(190, 160, 255),
	Color3.fromRGB(140, 215, 255),
	Color3.fromRGB(150, 230, 190),
	Color3.fromRGB(255, 215, 120),
}

-- deps: { match, combat, arena, castWorld = (origin, vec, shooter) -> (pos?, dist?), folder?, makeRig? }
function BotService.new(deps: any)
	local self = setmetatable({}, BotService)
	self.match = deps.match
	self.combat = deps.combat
	self.arena = deps.arena
	self.castWorld = deps.castWorld
	self.clock = deps.clock or os.clock
	self.makeRig = deps.makeRig
	self.folder = deps.folder
	self.bots = {} :: { [Bot]: boolean }
	self.seq = 0
	self.nameIdx = 0
	self.lastThink = 0
	return self
end

function BotService:_rig(name: string): Model?
	if self.makeRig then
		return self.makeRig(name)
	end
	local desc = Instance.new("HumanoidDescription")
	local skin = SKIN[math.random(#SKIN)]
	local cloth = OUTFIT[math.random(#OUTFIT)]
	desc.HeadColor = skin
	desc.LeftArmColor = skin
	desc.RightArmColor = skin
	desc.TorsoColor = cloth
	desc.LeftLegColor = cloth:Lerp(Color3.new(1, 1, 1), 0.3)
	desc.RightLegColor = cloth:Lerp(Color3.new(1, 1, 1), 0.3)
	local ok, rig = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not rig then
		return nil
	end
	rig.Name = "NPC_" .. name
	local hum = rig:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayName = "🤖 " .. name
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
		hum.NameDisplayDistance = 60
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.BreakJointsOnDeath = false
		hum.WalkSpeed = 16
		hum.AutoRotate = false
		hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	end
	-- かわいく：ランダムな きせかえ
	local heads, backs = {}, {}
	for _, c in CostumeConfig.List do
		if not c.Season then
			if c.Slot == "Head" then
				table.insert(heads, c.Id)
			elseif c.Slot == "Back" then
				table.insert(backs, c.Id)
			end
		end
	end
	local wearing = { Head = heads[math.random(#heads)] }
	if math.random() < 0.5 then
		wearing.Back = backs[math.random(#backs)]
	end
	rig:PivotTo(CFrame.new(0, -500, 0))
	rig.Parent = self.folder or workspace
	Costume.apply(rig, wearing :: any)
	local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
	end
	return rig
end

-- あたらしい NPC（まだ 試合には 入っていない）
function BotService:create(): Bot
	self.seq += 1
	self.nameIdx = self.nameIdx % #B.Names + 1
	local name = B.Names[self.nameIdx]
	local wid = B.Wands[math.random(#B.Wands)]
	if not WeaponConfig.get(wid) then
		wid = GameConfig.StarterWeaponId
	end
	local bot: Bot = {
		IsBot = true,
		UserId = -self.seq,
		Name = name,
		DisplayName = "🤖" .. name,
		WeaponId = wid,
		Character = nil,
		target = nil,
		seenAt = 0,
		nextShot = 0,
		strafe = 1,
		strafeUntil = 0,
		seq = 0,
		nextJump = 0,
	}
	bot.Character = self:_rig(name)
	self.bots[bot] = true
	if self.arena and bot.Character then
		self.arena:equip(bot, wid)
	end
	return bot
end

function BotService:destroy(bot: Bot)
	self.bots[bot] = nil
	if bot.Character then
		bot.Character:Destroy()
		bot.Character = nil
	end
	if self.arena and self.arena.hidden then
		self.arena.hidden[bot] = nil
	end
end

local function posOf(x: any): Vector3?
	local c = x and x.Character
	local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	return r and r.Position or nil
end

local function headOf(x: any): Vector3?
	local c = x and x.Character
	local h = c and c:FindFirstChild("Head") :: BasePart?
	return h and h.Position or nil
end

-- 毎フレーム（ServerInit の Heartbeat から）。考えるのは B.Think びょうごと
function BotService:step()
	local now = self.clock()
	if now - self.lastThink < B.Think then
		return
	end
	self.lastThink = now
	for bot in self.bots do
		local ok, err = pcall(self._think, self, bot, now)
		if not ok then
			warn("[Bot] " .. tostring(err))
		end
	end
end

function BotService:_think(bot: Bot, now: number)
	local m, me = self.match:participantOf(bot)
	local char = bot.Character
	if not m or not me or not char then
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hum or not root then
		return
	end
	if not me.Alive then
		hum:Move(Vector3.zero)
		bot.target = nil
		return
	end
	local myPos = root.Position
	-- いちばん近い 相手
	local best, bestD = nil, math.huge
	for _, q in self.match:active(m) do
		if q ~= me and q.Alive and self.match:isEnemy(me, q) then
			local pos = posOf(q.player)
			if pos then
				local d = (pos - myPos).Magnitude
				if d < bestD then
					best, bestD = q, d
				end
			end
		end
	end
	if not best then
		hum:Move(Vector3.zero)
		return
	end
	if bot.target ~= best then
		bot.target = best
		bot.seenAt = now
	end
	local tPos = posOf(best.player) :: Vector3
	local flat = Vector3.new(tPos.X - myPos.X, 0, tPos.Z - myPos.Z)
	local fwd = flat.Magnitude > 0.1 and flat.Unit or root.CFrame.LookVector
	-- 相手の ほうを むく
	root.CFrame = CFrame.lookAt(myPos, myPos + fwd)
	-- うごき：ちかすぎたら はなれ、とおすぎたら ちかづき、あいだは よこに ステップ
	if now > bot.strafeUntil then
		bot.strafe = -bot.strafe
		bot.strafeUntil = now + 1.2 + math.random() * 1.8
	end
	local right = fwd:Cross(Vector3.yAxis)
	local move = right * bot.strafe * 0.8
	local lo, hi = B.KeepDist[1], B.KeepDist[2]
	if bestD > hi then
		move += fwd
	elseif bestD < lo then
		move -= fwd
	end
	hum:Move(move.Magnitude > 0 and move.Unit or Vector3.zero)
	if now > bot.nextJump then
		bot.nextJump = now + 2.5 + math.random() * 4
		if math.random() < 0.5 then
			hum.Jump = true
		end
	end
	-- 撃つ
	local w = WeaponConfig.get(bot.WeaponId)
	local head = headOf(bot)
	local tHead = headOf(best.player)
	if not w or not head or not tHead then
		return
	end
	if now - bot.seenAt < B.ReactTime or now < bot.nextShot or bestD > w.Range * 0.85 then
		return
	end
	local vec = tHead - head
	if self.castWorld then
		local _, wallDist = self.castWorld(head, vec, bot)
		if wallDist and wallDist < vec.Magnitude - 2 then
			return -- かべの むこう
		end
	end
	-- すこし ずらして ねらう（人より へたっぴ）
	local e = math.rad(B.AimError)
	local dir = (CFrame.lookAt(Vector3.zero, vec.Unit) * CFrame.Angles((math.random() - 0.5) * e, (math.random() - 0.5) * e, 0)).LookVector
	bot.seq += 1
	self.combat:fire(bot, head, dir, bot.seq % 2 ^ 30)
	bot.nextShot = now + (1 / w.FireRate) / B.FireMul
end

return BotService
