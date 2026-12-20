local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Services = SSS:WaitForChild("Services")
local GameConfig = require(Shared.Config.GameConfig)
local JobConfig = require(Shared.Config.JobConfig)
local FighterService = require(Services.FighterService)
local BotService = require(Services.BotService)
local out = {}
local function log(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring((select(i, ...))) end table.insert(out, table.concat(t, " ")) end

local fs = FighterService.new({})
local folder = Instance.new("Folder"); folder.Parent = workspace
local bots = BotService.new({ fighters = fs, folder = folder })
local LOBBY, LC, LS = FighterService.lobby()
log("LC", LC)
local rig = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
rig.Parent = workspace
local P = { UserId = 999, Name = "P", DisplayName = "P", Parent = game, Character = rig }
local pf = fs:add(P, "beast", LOBBY, LC, LS)
fs:respawn(pf, 1)
local d = bots:create("magnet", true)
local df = fs:add(d, d.job, LOBBY, LC, LS)
df.dummy = true
fs:respawn(df, 4)
local droot = d.Character.HumanoidRootPart
droot.CFrame = CFrame.new(LC + Vector3.new(30, 4, 0))
local proot = rig.HumanoidRootPart
local conn = game:GetService("RunService").Heartbeat:Connect(function(dt) fs:step(dt); bots:step() end)
task.wait(3.5)
log("dummy pos", droot.Position, "dead", df.dead, "out", df.out, "inv", df.invulnUntil - os.clock())
proot.Anchored = true
proot.CFrame = CFrame.new(droot.Position + Vector3.new(2.5, 0, 0))
task.wait(0.5)
for i, key in { "attack", "side", "special", "attack" } do
	local ok, why = fs:attack(P, key, -1, i)
	log("attack", key, ok, why)
	task.wait(0.9)
	log("  pct", df.pct, "vel", droot.AssemblyLinearVelocity, "pos", droot.Position)
end
conn:Disconnect()
return table.concat(out, "\n")
