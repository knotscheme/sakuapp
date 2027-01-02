--!strict
-- 祭り場の大太鼓：近づいて叩くと、ばちを両手に持って打つ。音と動きは、里にいる皆に届く。続けて押すと、右・左と交互に打つ
local M = 3.2
local WOOD = Color3.fromRGB(196, 158, 104)
local LONG, STAND = 0.40, 1.43 -- ばちの長さ、太鼓の真ん中から立つ所まで（m）
-- 手の骨から見た、握りの真ん中とばちの向き（右手。左手は左右を返す）。tools/anim.py の hand・wl と同じ
local GRIP: any = {
	hero = { Vector3.new(-0.0208, -0.0646, -0.0008), Vector3.new(-0.054, -0.437, -0.898) },
	yoko = { Vector3.new(0.0056, -0.0601, -0.0018), Vector3.new(0.142, -0.399, -0.906) },
}
return function(o: any): any
	local V = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Village")) :: any
	local Assets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Assets")) :: any
	local me = game:GetService("Players").LocalPlayer
	local at, Fx, Act, FxR, actors = o.at, o.Fx, o.Act, o.FxR, o.actors
	local Q: any = { look = {}, drums = {} }
	local mid = V.raid
	for _, l in V.list do
		if l[1] ~= "Taiko" then continue end
		local a = math.rad(l[5])
		local x, y = math.sin(a), -math.cos(a) -- 皮の向き。広場の側の皮を打つ
		if x * (mid.x - l[2]) + y * (mid.y - l[3]) < 0 then x, y = -x, -y end
		local n = #Q.drums + 1
		Q.drums[n] = { x = l[2], y = l[3], dx = x, dy = y, skin = at(l[2] + x * 0.75, l[3] + y * 0.75, 1.62), parts = nil }
		table.insert(Q.look, { l[2] + x * STAND, l[3] + y * STAND, "太鼓を叩く", function() Q.hit(n) end, 1.5, nil, "叩く" })
	end
	-- 皮が震える：太鼓を、打った向きへわずかに揺らして戻す
	local function shake(d: any)
		if not d.parts then
			d.parts = {}
			local c = at(d.x, d.y, 1.4)
			for _, p in workspace.Map:GetDescendants() do
				if p:IsA("BasePart") and string.sub(p.Name, 1, 5) == "Taiko" and (p.Position - c).Magnitude < 1.5 * M then table.insert(d.parts, { p, p.CFrame }) end
			end
		end
		d.t = 0
	end
	local function sound(d: any, big: boolean, hand: string)
		if Assets.snd.taiko then -- 大太鼓の音。右と左、一打ごとに、わずかに高さを変える
			Fx.sound("taiko", d.skin, big and 1.15 or 0.85, (hand == "R" and 1 or 1.05) * (big and 1 or 1.03) * (0.99 + 0.02 * math.random()))
		else
			Fx.sound("pon", d.skin, 1, (hand == "R" and 0.5 or 0.53))
			Fx.sound("slam", d.skin, big and 0.34 or 0.2, 1.1)
		end
		shake(d)
	end
	local function strike(a: any, n: number, hand: string)
		local d = Q.drums[n]
		local r = a.root
		if not d then return end
		local now = os.clock()
		local big = now - (d.last or 0) > 0.7 -- 間を置いた一打は、深く響く
		d.last = now
		a.beat = now + 0.85
		a.p:play("taiko" .. hand, { fade = 0.05, restart = true, from = 0.09 })
		task.delay(0.19, function() if r and r.Parent then sound(d, big, hand) end end)
	end
	local last, hand = 0, "L"
	function Q.hit(n: number)
		local a, d = actors[me], Q.drums[n]
		if not a or not a.root or os.clock() - last < 0.2 then return end
		last = os.clock()
		hand = hand == "R" and "L" or "R"
		-- 太鼓の正面へ立って、皮を向く
		local p = at(d.x + d.dx * STAND, d.y + d.dy * STAND, 0)
		local pos = Vector3.new(p.X, a.root.Position.Y, p.Z)
		local c = at(d.x, d.y, 0)
		a.root.CFrame = CFrame.lookAt(pos, Vector3.new(c.X, pos.Y, c.Z))
		strike(a, n, hand)
		Act:FireServer("taiko", n, hand)
	end
	FxR.OnClientEvent:Connect(function(k, who, n, h)
		if k ~= "taiko" or who == me then return end
		local a = actors[who]
		if a and a.root and Q.drums[n] and (h == "L" or h == "R") then strike(a, n, h) end
	end)
	-- 打っている間は、立ち姿に戻さない。歩き出したら、やめる
	function Q.pose(a: any, speed: number, _dt: number): boolean
		if not a.beat then return false end
		if speed < 0.6 and os.clock() < a.beat then return true end
		a.beat = nil
		if a.bachi then for _, q in a.bachi do q:Destroy() end; a.bachi = nil end
		return false
	end
	function Q.hold(a: any)
		if not a.beat then return end
		if not a.bachi then
			a.bachi = {}
			for _, k in { "L", "R" } do
				local q = Instance.new("Part")
				q.Shape, q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch = Enum.PartType.Cylinder, true, false, false, false
				q.Size, q.Color, q.Material = Vector3.new(LONG, 0.03, 0.03) * M, WOOD, Enum.Material.Wood
				q.Parent = a.p.model
				a.bachi[k] = q
			end
		end
		for k, q in a.bachi do
			local h = a.p:at("Hand" .. k) :: CFrame
			local g = GRIP[a.p.who] or GRIP.hero
			local s = k == "L" and Vector3.new(-1, 1, 1) or Vector3.one
			local palm, dir = h * (g[1] * s * M), (h.Rotation * (g[2] * s)).Unit
			q.CFrame = CFrame.lookAt(palm + dir * (LONG / 2 - 0.07) * M, palm + dir * 9 * M) * CFrame.Angles(0, math.pi / 2, 0)
		end
	end
	function Q.step(dt: number)
		for _, d in Q.drums do
			if not d.t then continue end
			d.t += dt
			local v = d.t > 0.5 and 0 or math.sin(d.t * 62) * 0.012 * math.exp(-d.t * 9) * M
			for _, q in d.parts do q[1].CFrame = q[2] + Vector3.new(d.dx, 0, -d.dy) * v end
			if d.t > 0.5 then d.t = nil end
		end
	end
	return Q
end
