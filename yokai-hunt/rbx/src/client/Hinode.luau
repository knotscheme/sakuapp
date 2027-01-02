--!strict
-- 奥義「初日の出」：夜明け前の闇の向こうから、巨きな陽が昇り、斬り下ろしとともに光が射す。Grand と Swing が使う
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local M, img = require(Shared.Config).M, require(Shared.Assets).img :: any
local Stage = require(Shared.Stage) :: any
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local Hinode = {}
local function ease(u: number): number u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function disc(name: string, z: number, tall: number?): any
	local o = Fx.spot(Vector3.zero)
	local g, i = Instance.new("BillboardGui"), Instance.new("ImageLabel")
	g.Size, g.LightInfluence, g.Brightness, g.MaxDistance = UDim2.fromScale(z, tall or z), 0, 1.5, 900
	i.BackgroundTransparency, i.Size, i.Image, i.ImageTransparency = 1, UDim2.fromScale(1, 1), "rbxassetid://" .. tostring(img[name] or 0), 1
	i.Parent, g.Parent = g, o
	return { o = o, g = g, i = i }
end
function Hinode.new(): any
	local o: any = { alive = true, t = 0 }
	local k = Stage.n == Stage.raid and 2.6 or 1 -- 広い山頂では、陽も遠く大きく
	local all = { disc("fx_asayake", 58 * M * k, 24 * M * k), disc("fx_hinode_halo", 34 * M * k), disc("fx_hinode", 9.5 * M * k) }
	o.discs = all
	function o.stop() if o.alive then o.alive = false; for _, d in all do d.o:Destroy() end end end
	-- low: 相手の足元, yaw: 主人公のいる向き, left: 当たるまでの秒
	function o.rise(low: Vector3, yaw: number, left: number)
		local back = -Vector3.new(math.sin(yaw), 0, math.cos(yaw))
		Fx.sound("sho", nil, 0.7, 1)
		task.spawn(function()
			while o.alive and o.t < left + 2.7 do
				local dt = math.min(0.05, task.wait())
				if not o.alive then return end
				o.t += dt
				local u = ease(o.t / left)
				local gone = 1 - ease((o.t - left - 1.85) / 0.8)
				local flare = math.max(0, 1 - math.abs(o.t - left) / 0.35)
				local up = low + Vector3.new(0, (-5.0 + 9.6 * u + 0.8 * ease((o.t - left) / 1.4)) * M * k, 0)
				all[1].o.Position = low + back * 13 * M * k + Vector3.new(0, 1.5 * M * k, 0)
				all[2].o.Position, all[3].o.Position = up + back * 12 * M * k, up + back * 11.6 * M * k
				all[1].i.ImageTransparency = 1 - 0.85 * u * gone
				all[2].i.ImageTransparency = 1 - (0.35 + 0.6 * flare) * u * gone
				all[3].i.ImageTransparency = 1 - math.min(1, u * 3) * gone
				all[2].g.Size = UDim2.fromScale((34 + 16 * flare) * M * k, (34 + 16 * flare) * M * k)
			end
			o.stop()
		end)
	end
	return o
end
return Hinode
