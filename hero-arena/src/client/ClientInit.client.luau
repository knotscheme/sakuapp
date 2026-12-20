--!strict
-- クライアントの 入口。サーバーからの おしらせを 各コントローラーへ くばる。
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemoteRegistry = require(Shared:WaitForChild("Remotes"):WaitForChild("RemoteRegistry"))
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local StageConfig = require(Shared:WaitForChild("Config"):WaitForChild("StageConfig"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))

local Controllers = script.Parent:WaitForChild("Controllers")
local FX = require(Controllers:WaitForChild("FXController"))
local Cam = require(Controllers:WaitForChild("CameraController"))
local FC = require(Controllers:WaitForChild("FighterController"))
local UI = require(Controllers:WaitForChild("UIController"))
local Pose = require(Controllers:WaitForChild("Pose"))

local player = Players.LocalPlayer
local myId = player.UserId

local ctx: any = {
	net = RemoteRegistry.client(),
	state = { job = GameConfig.DefaultJob, coins = 0, fighters = {} },
}
ctx.fx = FX.new()
ctx.cam = Cam.new(ctx)
ctx.fighter = FC.new(ctx)
ctx.ui = UI.new(ctx)

local net = ctx.net
local ui = ctx.ui

local function applyProfile(p: any)
	if typeof(p) ~= "table" then
		return
	end
	if p.Coins then
		ctx.state.coins = p.Coins
		ui:setCoins(p.Coins)
	end
	if p.Job and JobConfig.get(p.Job) then
		ctx.state.job = p.Job
		ui:setJob(p.Job)
	end
end

local ERR = {
	IN_MATCH = "しあい中は かえられないよ",
	LOADING = "よみこみ中… すこし まってね",
	BAD_JOB = "そのタイプは えらべないよ",
	RATE_LIMITED = "ちょっと まってね",
	NETWORK = "つうしんが うまく いかなかった",
}

function ctx:selectJob(id: string)
	if id == self.state.job then
		return
	end
	local res = net:invoke("SelectJob", id)
	if res.ok then
		applyProfile(res.profile)
		local jc = JobConfig.get(id)
		if jc then
			ui:notice(jc.Icon .. " " .. jc.Name .. " に 変異！")
		end
	else
		ui:notice(ERR[res.err] or "できなかった")
	end
end

function ctx:joinQueue()
	local res = net:invoke("JoinQueue")
	if not res.ok then
		ui:notice(ERR[res.err] or "いまは さんか できないよ")
	end
end

function ctx:leaveQueue()
	net:invoke("LeaveQueue")
	ui:setQueue({ inQueue = false })
end

----------------------------------------------------------------- サーバーから
net:on("ProfileChanged", applyProfile)

net:on("Fighters", function(info: any)
	ctx.state.fighters = info.list or {}
	ui:setFighters(ctx.state.fighters)
end)

net:on("Swing", function(info: any)
	local m = ctx.cam:modelOf(info.id)
	local root = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
	local mv = JobConfig.move(info.job, info.key)
	if root and mv then
		ctx.fx:swing(root.Position, info.job, info.key, info.facing)
		Pose.play(m, mv.Fx or "punch", mv.Startup, mv.Active, mv.Recovery)
	end
end)

net:on("HitFx", function(info: any)
	ctx.fx:hit(info, info.victim == myId or info.attacker == myId)
end)

net:on("Launch", function(info: any)
	ctx.fighter:onLaunch(info)
end)

net:on("Proj", function(info: any)
	ctx.fx:proj(info)
end)

net:on("KO", function(info: any)
	ctx.fx:ko(info, ctx.cam.blast)
	ui:feedKO(info)
	if info.id == myId then
		ui:bigText("KO!", Color3.fromRGB(255, 80, 80), 1)
	elseif info.by == myId then
		ui:bigText("NICE KO!", Color3.fromRGB(120, 255, 120), 1)
	end
end)

local function toLobby()
	if ui.mode ~= "lobby" then
		ui:setMode("lobby")
	end
	ctx.fighter:setFrozen(false)
	ctx.fx:playBgm("lobby")
end

net:on("Respawn", function(info: any)
	ctx.fighter:onRespawn(info)
	if info.arena == "lobby" then
		ctx.cam:setArena("lobby", info.center, StageConfig.Lobby.Blast)
		toLobby()
	else
		local st = StageConfig.get(info.stageId)
		ctx.cam:setArena("match", info.center, st and st.Blast or StageConfig.Lobby.Blast)
	end
end)

net:on("MatchState", function(info: any)
	if info.state == "countdown" then
		ui:setMode("match")
		ui:setQueue({ inQueue = false })
		ctx.fighter:setFrozen(true, (info.t or 3) + 0.6)
		ctx.fighter:setCenter(info.center)
		local st = StageConfig.get(info.stageId)
		ctx.cam:setArena("match", info.center, st and st.Blast or StageConfig.Lobby.Blast)
		ctx.fx:playBgm("battle")
		ui:setTimer(info.time or GameConfig.Match.Time)
		ui:notice("🏟️ " .. tostring(info.stageName or ""))
		local n = math.max(1, math.floor(info.t or 3))
		task.spawn(function()
			for i = n, 1, -1 do
				ui:bigText(tostring(i), nil, 0.9)
				ctx.fx:play("countdown")
				task.wait(1)
			end
		end)
	elseif info.state == "fight" then
		ctx.fighter:setFrozen(false)
		ui:bigText("FIGHT!", Color3.fromRGB(120, 255, 90), 0.9)
		ctx.fx:play("countdown", 1.5)
		ui:setTimer(info.time or GameConfig.Match.Time)
	elseif info.state == "out" then
		ui:bigText("OUT…  " .. tostring(info.rank or "") .. "位", Color3.fromRGB(200, 200, 220), 1.5)
	elseif info.state == "lobby" then
		toLobby()
	end
end)

net:on("Queue", function(info: any)
	ui:setQueue(info)
end)

net:on("Results", function(info: any)
	ctx.fx:playBgm("results")
	ui:showResults(info)
	task.delay(GameConfig.Match.ResultsTime, function()
		if ui.mode == "lobby" then
			ctx.fx:playBgm("lobby")
		end
	end)
end)

net:on("Notice", function(text: any)
	if typeof(text) == "string" then
		ui:notice(text)
	elseif typeof(text) == "table" and typeof(text.text) == "string" then
		ui:notice(text.text)
	end
end)

----------------------------------------------------------------- はじめ
ctx.fx:playBgm("lobby")
ctx.cam:setArena("lobby", StageConfig.LobbyCenter, StageConfig.Lobby.Blast)
ctx.fighter:setCenter(StageConfig.LobbyCenter)
task.spawn(function()
	for _ = 1, 10 do
		local res = net:invoke("GetProfile")
		if res.ok then
			applyProfile(res.profile)
			return
		end
		task.wait(1)
	end
end)
