-- 公開した場所の中で：体にぶつかる物が、地面・壁・切り株の箱だけであることを確かめる
local RS, SSS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService")
require(SSS:FindFirstChild("World", true)).build()
local bad, solid = {}, {}
for _, r in { RS.Models, workspace.Map } do for _, p in r:GetDescendants() do if p:IsA("BasePart") then
	if p.CanCollide then solid[p.Name] = (solid[p.Name] or 0) + 1 end
	if not p.Anchored or p.CanCollide and (r == RS.Models or p.Transparency < 1) then table.insert(bad, p:GetFullName()) end
end end end
local hit = {} -- 入口の体の下に床があり、体の位置に物が無いこと
local C, W = require(RS.Shared.Config), require(SSS:FindFirstChild("World", true))
local o = OverlapParams.new()
local ray, at
for _, e in { { C.entry.x, C.entry.y }, C.path.start, C.path.glade, C.path.fork, C.path.yard, C.path.last } do
at = W.at(e[1], e[2], 0) + Vector3.new(0, 2.9, 0)
for _, p in workspace:GetPartBoundsInBox(CFrame.new(at), Vector3.new(1.7, 2.8, 1.4), o) do if p.CanCollide then table.insert(hit, p.Name) end end
ray = workspace:Raycast(at, Vector3.new(0, -10, 0))
if not ray then table.insert(hit, "✗床なし" .. e[2]) end
end
local s = {} for k, v in solid do table.insert(s, k .. v) end
local sky = game:GetService("Lighting"):FindFirstChildOfClass("Sky")
return "ぶつかる物 " .. table.concat(s, " ") .. "\n問題 " .. #bad .. " " .. table.concat(bad, " ") .. "\n入口に重なる物 " .. table.concat(hit, " ") .. "\n足元 " .. (ray and ray.Instance.Name .. " y=" .. ray.Position.Y or "✗床なし") .. "\n空 " .. (sky and sky.SkyboxUp or "✗")
