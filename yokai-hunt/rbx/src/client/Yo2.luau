--!strict
-- 陽子編二章の妖怪の、絵の側の仕掛け：上履きの左右の札・跳び箱から抜けた段・床に残った段
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C = require(Shared.Config)
local Type = require(script.Parent:WaitForChild("Type")) :: any
local M = C.M
local Y = {}
local DAN = { [3] = "M_Body2", [4] = "M_Body3" } -- 段の番号 → 部品の名
local REST = { [3] = 0.9638, [4] = 1.2072 } -- その段の、休みの高さ（m）
local GAP, LOW = 0.2434, 0.15 -- 段ひとつの高さ・床に落ちた段の、中心の高さ（m）
local UP = { "Dan5", "Dan6", "Za" } -- 抜けた段より、上にある物
local function skins(m: any): { any }
	local l = {}
	for _, o in m.p.model:GetDescendants() do if o:IsA("BasePart") and o.Transparency < 1 then table.insert(l, o) end end
	return l
end
local function show(m: any, n: number) -- n: 抜けている段の数
	for i, name in DAN do local o = m.p.model:FindFirstChild(name, true); if o then o.Transparency = n >= i - 2 and 1 or 0 end end
end
function Y.new(m: any)
	m.yo2 = { gap = 0, was = 0 }
	if m.def.ashi then
		local b = Instance.new("BillboardGui")
		b.Size, b.AlwaysOnTop, b.LightInfluence, b.StudsOffsetWorldSpace = UDim2.fromOffset(34, 34), true, 0, Vector3.new(0, 0.9, 0)
		b.Parent = m.spot
		local left = m.o:GetAttribute("Ashi") == "L"
		Type.new(b, { ruby = false, size = 24, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = left and Color3.fromRGB(198, 220, 240) or Color3.fromRGB(246, 212, 176), z = 3 }):set(left and "左" or "右")
		m.yo2.fuda = b
	elseif m.def.hen then
		m.yo2.hen = true
		local keep = DAN[m.o:GetAttribute("Dan") or 3]
		for _, o in skins(m) do if o.Name ~= keep and not (o.Parent and o.Parent.Name == keep) then o.Transparency = 1 end end
	else
		m.p.sway = function(X: { CFrame }, dt: number)
			local y = m.yo2
			y.gap += (y.was * GAP - y.gap) * math.min(1, dt * 12)
			if y.gap < 0.002 then return end
			for _, n in UP do local i = m.p.index[n]; if i then X[i] += Vector3.new(0, -y.gap * M, 0) end end
		end
	end
end
function Y.step(m: any, _dt: number): CFrame -- その体の、置く所
	local y = m.yo2
	if y.fuda then y.fuda.Enabled = m.alive return m.cf end
	if y.hen then return m.cf * CFrame.new(0, -(REST[m.o:GetAttribute("Dan") or 3] - LOW) * M, 0) end
	local n = m.o:GetAttribute("Dan") or 0
	if n ~= y.was then y.was = n; show(m, n) end
	return m.cf
end
function Y.drop(m: any) if m.p then m.p.sway = nil end end
return Y
