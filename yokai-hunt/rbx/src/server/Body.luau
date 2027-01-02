--!strict
-- 主人公の「当たりの体」を作る。見た目の人形は各自の画面が動かす。村でも狩りでも同じ物を使う
local C = require(game:GetService("ReplicatedStorage").Shared.Config)
return function(p: Player, cf: CFrame, ready: boolean): BasePart
	if p.Character then p.Character:Destroy() end
	local m = Instance.new("Model")
	m.Name = p.Name
	local r = Instance.new("Part")
	r.Name, r.Size, r.Transparency, r.CanCollide, r.TopSurface = "HumanoidRootPart", Vector3.new(1.7, 2.8, 1.4), 1, true, Enum.SurfaceType.Smooth
	r.CustomPhysicalProperties = PhysicalProperties.new(1.2, 0.2, 0, 100, 1)
	local h = Instance.new("Humanoid")
	h.RigType, h.HipHeight, h.RequiresNeck, h.BreakJointsOnDeath = Enum.HumanoidRigType.R15, 1.4, false, false
	h.UseJumpPower, h.JumpPower, h.AutoJumpEnabled, h.DisplayDistanceType, h.WalkSpeed = true, 0, false, Enum.HumanoidDisplayDistanceType.None, C.player.walk * C.M
	r.Parent, h.Parent = m, m
	m.PrimaryPart = r
	m:PivotTo(cf)
	p:SetAttribute("Clip", nil)
	p:SetAttribute("Drawn", false)
	p.Character = m
	m.Parent = workspace
	r.Anchored = not ready -- 画面の準備ができるまでは動かない
	if ready then pcall(function() r:SetNetworkOwner(p) end) end
	return r
end
