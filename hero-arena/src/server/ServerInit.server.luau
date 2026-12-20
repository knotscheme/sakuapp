--!strict
-- サーバーの 入口：サービスを つなぐ
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local DataStoreService = game:GetService("DataStoreService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local StageConfig = require(Shared:WaitForChild("Config"):WaitForChild("StageConfig"))
local RemoteRegistry = require(Shared:WaitForChild("Remotes"):WaitForChild("RemoteRegistry"))
local Mutation = require(Shared:WaitForChild("Mutation"))

local Services = script.Parent:WaitForChild("Services")
local DataService = require(Services:WaitForChild("DataService"))
local StageService = require(Services:WaitForChild("StageService"))
local FighterService = require(Services:WaitForChild("FighterService"))
local BotService = require(Services:WaitForChild("BotService"))
local MatchService = require(Services:WaitForChild("MatchService"))

-- たたかう人どうしは すりぬける
pcall(function()
	PhysicsService:RegisterCollisionGroup("Fighters")
end)
PhysicsService:CollisionGroupSetCollidable("Fighters", "Fighters", false)

local net = RemoteRegistry.server()

-- データ（Studio で API が つかえない ときは 保存しない モード）
local store: any
do
	local ok, s = pcall(function()
		return DataStoreService:GetDataStore(GameConfig.Data.StoreName)
	end)
	store = ok and s or {
		UpdateAsync = function()
			error("no datastore")
		end,
	}
end
local data = DataService.new({ store = store })

local stages = StageService.new()
stages:buildLobby()
do
	local sp = Instance.new("SpawnLocation")
	sp.Name = "LobbySpawn"
	sp.Anchored = true
	sp.CanCollide = false
	sp.Transparency = 1
	sp.Neutral = true
	sp.Duration = 0
	sp.Size = Vector3.new(6, 1, 6)
	sp.CFrame = CFrame.new(StageConfig.LobbyCenter + Vector3.new(0, 2, 0))
	sp.Parent = workspace
end

local botFolder = Instance.new("Folder")
botFolder.Name = "Bots"
botFolder.Parent = workspace

local match: any
local fighters = FighterService.new({
	net = net,
	onKO = function(f, by)
		if match then
			match:onKO(f, by)
		end
	end,
})
local bots = BotService.new({ fighters = fighters, folder = botFolder })
match = MatchService.new({
	net = net,
	fighters = fighters,
	bots = bots,
	stages = stages,
	data = data,
})

local LOBBY, LC, LS = FighterService.lobby()

-- キャラの じゅんび（毎回 出るたび）
local function setupCharacter(plr: Player, char: Model)
	local f = fighters:get(plr)
	char:SetAttribute("FighterId", plr.UserId)
	local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
	if hum then
		hum.BreakJointsOnDeath = false
		hum.RequiresNeck = false
		hum.UseJumpPower = true
		hum.JumpPower = GameConfig.Move.JumpPower
		local job = f and JobConfig.get(f.job)
		hum.WalkSpeed = GameConfig.Move.WalkSpeed * (job and job.Speed or 1)
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
	char:WaitForChild("HumanoidRootPart", 10)
	for _, d in char:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = "Fighters"
		end
	end
	char.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then
			d.CollisionGroup = "Fighters"
		end
	end)
	if f then
		Mutation.apply(char, f.job)
		task.defer(function()
			if fighters:get(plr) == f and not f.out then
				fighters:respawn(f)
			end
		end)
	end
end

local function profileView(p: any)
	return { Coins = p.Coins, Job = p.Job, OwnedJobs = p.OwnedJobs, Stats = p.Stats }
end

Players.PlayerAdded:Connect(function(plr)
	local sess = data:load(plr)
	if not sess or not plr.Parent then
		return
	end
	local prof = sess.profile
	local f = fighters:add(plr, prof.Job, LOBBY, LC, LS)
	f.spawnIndex = math.random(1, 4)
	plr.CharacterAdded:Connect(function(char)
		setupCharacter(plr, char)
	end)
	if plr.Character then
		setupCharacter(plr, plr.Character)
	end
	net:fire(plr, "ProfileChanged", profileView(prof))
end)

Players.PlayerRemoving:Connect(function(plr)
	match:leave(plr)
	fighters:remove(plr)
	net:forget(plr)
	task.spawn(function()
		data:unload(plr)
	end)
end)

----------------------------------------------------------------- リモート
net:on("GetProfile", function(plr)
	local p = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	return { ok = true, profile = profileView(p) }
end)

net:on("SelectJob", function(plr, id: string)
	local p = data:get(plr)
	local f = fighters:get(plr)
	if not p or not f then
		return { ok = false, err = "LOADING" }
	end
	if not JobConfig.get(id) or not p.OwnedJobs[id] then
		return { ok = false, err = "BAD_JOB" }
	end
	if f.arena ~= LOBBY then
		return { ok = false, err = "IN_MATCH" }
	end
	p.Job = id
	data:markDirty(plr)
	fighters:setJob(f, id)
	local char = plr.Character
	if char then
		Mutation.apply(char, id)
		local hum = char:FindFirstChildOfClass("Humanoid")
		local job = JobConfig.get(id)
		if hum and job then
			hum.WalkSpeed = GameConfig.Move.WalkSpeed * job.Speed
		end
	end
	return { ok = true, profile = profileView(p) }
end)

net:on("JoinQueue", function(plr)
	local f = fighters:get(plr)
	if not f then
		return { ok = false, err = "LOADING" }
	end
	local ok, err = match:join(plr)
	return { ok = ok, err = err }
end)

net:on("LeaveQueue", function(plr)
	match:leaveQueue(plr)
	net:fire(plr, "Queue", { inQueue = false })
	return { ok = true }
end)

net:on("Attack", function(plr, key: string, facing: number, seq: number)
	fighters:attack(plr, key, facing, seq)
end)

----------------------------------------------------------------- ロビーの 練習人形
for i = 1, GameConfig.Bots.Dummies do
	local d = bots:create(JobConfig.List[i].Id, true)
	local f = fighters:add(d, d.job, LOBBY, LC, LS)
	f.dummy = true
	f.spawnIndex = 2 + i
	fighters:respawn(f, i == 1 and 3 or 4)
	local root = d.Character and d.Character:FindFirstChild("HumanoidRootPart")
	if root then
		-- 人形は すこし はなれた ところ
		local x = (i == 1 and -30 or 30)
		;(root :: BasePart).CFrame = CFrame.new(LC + Vector3.new(x, 4, 0))
	end
end

----------------------------------------------------------------- まいフレーム
local qAcc = 0
RunService.Heartbeat:Connect(function(dt)
	fighters:step(dt)
	bots:step()
	match:tick()
	qAcc += dt
	if qAcc >= 1 then
		qAcc = 0
		match:_sendQueue()
	end
end)

-- 自動保存
task.spawn(function()
	while true do
		task.wait(GameConfig.Data.AutoSave)
		for _, plr in Players:GetPlayers() do
			task.spawn(function()
				data:save(plr)
			end)
		end
	end
end)

game:BindToClose(function()
	if RunService:IsStudio() then
		return
	end
	data:saveAll(true)
end)
