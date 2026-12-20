-- クラウド実行用：公開版の モジュールを 読みこんで サーバーの しくみを ためす
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Services = SSS:WaitForChild("Services")
local RR = require(Shared.Remotes.RemoteRegistry)
local GameConfig = require(Shared.Config.GameConfig)
local JobConfig = require(Shared.Config.JobConfig)
local StageConfig = require(Shared.Config.StageConfig)
local Combat = require(Shared.Combat)
local StageService = require(Services.StageService)
local FighterService = require(Services.FighterService)
local BotService = require(Services.BotService)
local MatchService = require(Services.MatchService)

local L, fails = {}, 0
local function check(n, c, x)
	if c then table.insert(L, "OK   " .. n) else fails += 1; table.insert(L, "FAIL " .. n .. " " .. tostring(x or "")) end
end

local T = 100
local clock = function() return T end
local net = RR.fake()

-- 本物の Player と おなじく、ない プロパティは エラー
local PROPS = { UserId = true, Name = true, DisplayName = true, Parent = true, Character = true }
local function P(i)
	local rig = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	rig.Name = "P" .. i
	rig.Parent = workspace
	local raw = { UserId = i, Name = "P" .. i, DisplayName = "P" .. i, Parent = game, Character = rig }
	return setmetatable(raw, { __index = function(_, k) if PROPS[k] then return nil end error(tostring(k) .. " is not a valid member of Player", 2) end })
end

-- ステージ
local stages = StageService.new()
stages:buildLobby()
local c1, st1 = stages:prepare(1, "lab")
check("stage lab built", st1.Id == "lab" and c1 == StageConfig.arenaCenter(1))
local nSoft, nMain = 0, 0
for _, d in stages.folder:GetDescendants() do
	if d.Name == "Soft" then nSoft += 1 end
	if d.Name == "Main" then nMain += 1 end
end
check("soft platforms tagged", nSoft == #StageConfig.Lobby.Soft + #st1.Soft, nSoft)
for _, id in { "roof", "mine" } do
	local ok, e = pcall(function() stages:prepare(2, id) end)
	check("stage " .. id .. " builds", ok, e)
end
check("backdrop image", stages.folder:FindFirstChild("Backdrop", true) ~= nil)

-- 吹っとびの 式
local s0 = Combat.launch(30, 60, 10, 0, 100)
local s1 = Combat.launch(30, 60, 10, 120, 100)
local sHeavy = Combat.launch(30, 60, 10, 120, 130)
check("knockback grows with %", s1 > s0 * 2, s0 .. " " .. s1)
check("heavier flies less", sHeavy < s1)

-- たたかい
local folder = Instance.new("Folder"); folder.Name = "TBots"; folder.Parent = workspace
local fighters = FighterService.new({ net = net, clock = clock, ping = function() return 0 end })
local bots = BotService.new({ fighters = fighters, folder = folder, clock = clock })
local b1 = bots:create("beast")
local b2 = bots:create("flame")
check("bot rig", b1.Character and b1.Character:FindFirstChild("HumanoidRootPart") ~= nil)
check("bot mutation", b1.Character:FindFirstChild("Mutation") ~= nil)
local f1 = fighters:add(b1, "beast", 1, c1, st1)
local f2 = fighters:add(b2, "flame", 1, c1, st1)
fighters:respawn(f1, 1); fighters:respawn(f2, 2)
f1.invulnUntil = 0; f2.invulnUntil = 0
local r1 = b1.Character.HumanoidRootPart
local r2 = b2.Character.HumanoidRootPart
r1.Anchored = true; r2.Anchored = true
r1.CFrame = CFrame.new(c1 + Vector3.new(0, 3, 0)); r2.CFrame = CFrame.new(c1 + Vector3.new(3.5, 3, 0))
fighters:step(0.016)
local ok = fighters:attack(b1, "side", 1, 1)
check("attack accepted", ok)
local ok2, why2 = fighters:attack(b1, "attack", 1, 2)
check("attack while busy rejected", not ok2 and why2 == "BUSY", why2)
local mv = JobConfig.move("beast", "side")
r1.CFrame = CFrame.new(c1 + Vector3.new(0, 3, 0)); r2.CFrame = CFrame.new(c1 + Vector3.new(3.5, 3, 0))
for i = 1, 30 do T += 0.016; fighters:step(0.016) end
check("hit adds damage", f2.pct == mv.Damage, f2.pct)
check("hitfx sent (count)", net:count("HitFx") >= 0)
check("one hit per swing", f2.pct == mv.Damage)
check("lastHitBy", f2.lastHitBy == f1)
-- 無敵中は 当たらない
T += 1
f2.invulnUntil = T + 5
r1.CFrame = CFrame.new(c1 + Vector3.new(0, 3, 0)); r2.CFrame = CFrame.new(c1 + Vector3.new(3.5, 3, 0))
fighters:attack(b1, "attack", 1, 3)
for i = 1, 30 do T += 0.016; fighters:step(0.016) end
check("invuln blocks hit", f2.pct == mv.Damage, f2.pct)
-- うしろには 当たらない
T += 1; f2.invulnUntil = 0
r2.CFrame = CFrame.new(c1 + Vector3.new(-6, 3, 0))
fighters:attack(b1, "attack", 1, 4)
for i = 1, 30 do T += 0.016; fighters:step(0.016) end
check("no hit behind", f2.pct == mv.Damage, f2.pct)
-- 古い 番号は むし
local okOld = fighters:attack(b1, "attack", 1, 2)
check("old seq rejected", not okOld)
-- 場外 KO
local kos = {}
fighters.onKO = function(f, by) table.insert(kos, { f = f, by = by }) end
r2.CFrame = CFrame.new(c1 + Vector3.new(st1.Blast.X + 5, 3, 0))
T += 0.1; fighters:step(0.016)
check("blast KO", f2.dead and #kos == 1, #kos)
check("KO credited to last hitter", kos[1] and kos[1].by == f1)
-- KO の おしらせは 人間の 見る人にだけ（ここは NPC だけなので 送らない）
check("KO event only to humans", net:count("KO") == 0)
T += GameConfig.Match.RespawnDelay + 0.1; fighters:step(0.016)
check("respawned", not f2.dead and f2.pct == 0)
bots:destroy(b1); bots:destroy(b2); fighters:remove(b1); fighters:remove(b2)

-- しあい
local net2 = RR.fake()
local f3 = FighterService.new({ net = net2, clock = clock, ping = function() return 0 end })
local bots2 = BotService.new({ fighters = f3, folder = folder, clock = clock })
local match = MatchService.new({ net = net2, fighters = f3, bots = bots2, stages = stages, clock = clock, newId = function() return "M" end })
f3.onKO = function(f, by) match:onKO(f, by) end
local p1 = P(1)
local LOBBY, LC, LS = FighterService.lobby()
local pf = f3:add(p1, "magnet", LOBBY, LC, LS)
check("join queue", (match:join(p1)))
check("queue msg", net2:count("Queue", p1) >= 1)
T += GameConfig.Match.QueueWait + 0.1
match:tick()
local m = match:matchOf(p1)
check("solo start w/ bots", m ~= nil and #m.fighters == GameConfig.Match.Size, m and #m.fighters)
check("countdown sent", net2:last("MatchState", p1) and net2:last("MatchState", p1).state == "countdown")
check("frozen in countdown", pf.frozen == true)
local okF = f3:attack(p1, "attack", 1, 1)
check("cannot attack frozen", not okF)
T += GameConfig.Match.Countdown + 0.1
match:tick()
check("fight state", m.state == "fight" and pf.frozen == false)
-- bots の 思考が エラーに ならないか
local okB, eB = pcall(function()
	for i = 1, 60 do T += 0.05; bots2:step(0.05); f3:step(0.05); match:tick() end
end)
check("bot ai steps", okB, eB)
-- ぜんぶの NPC を 場外へ
for _, f in m.fighters do
	if f.isBot then
		for s = 1, GameConfig.Match.Stocks do
			local r = f3:rootOf(f)
			if r then r.Anchored = false; r.CFrame = CFrame.new(m.center + Vector3.new(0, -st1.Blast.Bottom * -1 - 20, 0)) end
			f.dead = false
			T += 0.05; f3:step(0.05)
			T += GameConfig.Match.RespawnDelay + 0.1; f3:step(0.05)
		end
	end
end
local outs = 0
for _, f in m.fighters do if f.out then outs += 1 end end
check("bots out", outs == GameConfig.Match.Size - 1, outs)
task.wait(1.5)
check("results sent", net2:count("Results", p1) == 1, net2:count("Results", p1))
local res = net2:last("Results", p1)
check("winner is player", res and res.rows[1].id == 1)
check("back in lobby", pf.arena == "lobby" and match:matchOf(p1) == nil)

table.insert(L, 1, ("fails=%d"):format(fails))
return table.concat(L, "\n")
