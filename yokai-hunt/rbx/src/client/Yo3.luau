--!strict
-- 陽子編三章の妖怪の、絵の側の仕掛け：音符の虫の列の、つなぎの糸と、先頭・はしの印
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C = require(Shared.Config)
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local Type = require(script.Parent:WaitForChild("Type")) :: any
local M = C.M
local Y = {}
function Y.new(m: any, list: any)
	local b = Instance.new("BillboardGui")
	b.Size, b.AlwaysOnTop, b.LightInfluence, b.StudsOffsetWorldSpace = UDim2.fromOffset(44, 26), true, 0, Vector3.new(0, 1.1 * M, 0)
	b.Parent = m.spot
	local t = Type.new(b, { ruby = false, size = 19, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = Color3.fromRGB(255, 222, 164), z = 3 })
	t:set(m.def.kusari and "はし" or "先")
	b.Enabled = false
	local l = Fx.spot(Vector3.zero) :: any
	l.Material, l.Color, l.Transparency = Enum.Material.Neon, Color3.fromRGB(168, 200, 236), 1
	m.yo3 = { fuda = b, ito = l, list = list }
end
function Y.step(m: any)
	local y = m.yo3
	local lead, tail = nil, false
	local id = m.o:GetAttribute("Lead")
	for _, q in y.list do
		if q.alive and q.yo3 then
			if id and q.id == id then lead = q end
			if q.o:GetAttribute("Lead") == m.id then tail = true end
		end
	end
	y.fuda.Enabled = m.alive and (m.def.kusari and (not lead or not tail) or not m.def.kusari and not lead and tail)
	if lead and m.alive then
		local a, b = m.p:at("Hips").Position, lead.p:at("Hips").Position
		local d = (b - a).Magnitude
		if d > 0.2 and d < 4 * M then
			y.ito.Size, y.ito.CFrame, y.ito.Transparency = Vector3.new(0.05, 0.05, d), CFrame.lookAt((a + b) / 2, b), 0.45
			return
		end
	end
	y.ito.Transparency = 1
end
function Y.drop(m: any) m.yo3.ito:Destroy() end
return Y
