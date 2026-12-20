-- ServerInit の 中の ローカル変数（fighters など）を つかって ためす
local out = {}
local function log(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring((select(i, ...))) end table.insert(out, table.concat(t, " ")) end
local __fire, __fireList = net.fire, net.fireList
function net:fire(plr, ...) if typeof(plr) == "Instance" then return __fire(self, plr, ...) end end
function net:fireList(list, ...) local l = {} for _, p in list do if typeof(p) == "Instance" then table.insert(l, p) end end return __fireList(self, l, ...) end
local rig = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
rig.Parent = workspace
local P = { UserId = 4242, Name = "P", DisplayName = "P", Parent = game, Character = rig }
local f = fighters:add(P, "beast", LOBBY, LC, LS)
fighters:respawn(f, 1)
task.wait(3.2)
local dummy
for _, v in fighters.byPlayer do if v.dummy then dummy = v break end end
log("dummy", dummy and dummy.name, dummy and dummy.dead, dummy and dummy.arena)
local dr = fighters:rootOf(dummy)
log("dummy root", dr and dr.Position)
local pr = rig.HumanoidRootPart
pr.Anchored = true
pr.CFrame = CFrame.new(dr.Position + Vector3.new(2.5, 0, 0))
task.wait(0.4)
for i, key in { "attack", "side", "attack" } do
	local ok, why = fighters:attack(P, key, -1, i)
	task.wait(0.8)
	log("atk", key, ok, why, "pct", dummy.pct, "vel", dr.AssemblyLinearVelocity)
end
for _, e in __logErr do log("ERR", e:sub(1, 300)) end
return table.concat(out, "\n")
