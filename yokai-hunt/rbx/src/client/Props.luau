--!strict
-- 二章・三章の、動く物と灯り。模型は Bits にある元から写し、寸法は舞台の表に合わせる
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C, Stage = require(Shared.Config), require(Shared.Stage)
local Fx = require(script.Parent:WaitForChild("Fx"))
local M = C.M
local P = {}
local function at(x: number, y: number, z: number): Vector3 return Vector3.new(-x, z, y) * M end
P.at = at
-- 置き場所（m・度）→ 世界の向き。舞台の並べ方と同じ式
function P.cf(x: number, y: number, z: number, yaw: number?, tilt: number?): CFrame
	return CFrame.new(at(x, y, z)) * CFrame.Angles(0, math.rad(yaw or 0), 0) * CFrame.Angles(-math.rad(tilt or 0), 0, 0)
end
-- 一組の部品を作る。set で動かし、fade で透かす
function P.make(names: { string }): any
	local bits = (RS :: any).Models:FindFirstChild("Bits")
	local list = {}
	for _, n in names do
		local src, b = bits and bits:FindFirstChild(n), Stage.data.mesh[n]
		if src and b then
			local p = src:Clone() :: any
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.Size = Vector3.new(b[5], b[7], b[6]) * M
			p.Parent = workspace
			table.insert(list, { p, CFrame.new(at(b[2], b[3], b[4])) })
		end
	end
	local o = { list = list, now = CFrame.identity }
	function o.set(cf: CFrame) o.now = cf; for _, q in list do q[1].CFrame = cf * q[2] end end
	function o.fade(v: number) for _, q in list do q[1].Transparency = v end end
	return o
end
-- 水面。暗く沈んだ色で、照り返しはごくわずか
function P.water(cf: CFrame, size: Vector3, round: boolean?): Part
	local p = Fx.spot(cf.Position, nil) :: any
	p.Shape = round and Enum.PartType.Cylinder or Enum.PartType.Block
	p.Size, p.CFrame, p.Transparency, p.Color, p.Material, p.Reflectance = size, cf, 0.16, Color3.fromRGB(24, 34, 35), Enum.Material.SmoothPlastic, 0.05
	return p
end
function P.lights()
	for _, l in Stage.data.light do
		local g = Instance.new("PointLight")
		local cool = l[6] == 1
		g.Color, g.Range, g.Brightness, g.Shadows = cool and Color3.fromRGB(150, 184, 200) or l[6] == 2 and Color3.fromRGB(255, 96, 54) or Color3.fromRGB(255, 156, 80), math.min(60, l[4] * 1.4), l[5], false
		g.Parent = Fx.spot(at(l[1], l[2], l[3]))
	end
end
-- 石灯籠の火
function P.lamps()
	for _, l in Stage.data.list do
		if l[1] == "Toro" then
			local g = Instance.new("PointLight")
			g.Color, g.Range, g.Brightness = Color3.fromRGB(255, 168, 84), 13, 0.9
			g.Parent = Fx.hibukuro(at(l[2], l[3], l[4] + 1.33 * l[7]), l[7])
		end
	end
end
-- 机の上に元からある紙や道具を、かすかに照らす
function P.glint(x: number, y: number, z: number)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = Color3.fromRGB(255, 236, 196), 5, 0.7
	l.Parent = Fx.spot(at(x, y, z))
end
-- 落ちている紙。かすかに光る
function P.sheet(x: number, y: number, z: number): BasePart
	local p = Fx.spot(at(x, y, z)) :: any
	p.Size, p.Transparency, p.Color, p.CFrame = Vector3.new(1.0, 0.03, 1.4), 0, Color3.fromRGB(214, 203, 176), CFrame.new(at(x, y, z)) * CFrame.Angles(0.02, 0.5, 0.02)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = Color3.fromRGB(255, 236, 196), 5, 0.6
	l.Parent = p
	return p
end
return P
