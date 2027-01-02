import os; exec(open(os.environ['S']+'/e70.py').read())
ed('rbx/tests/sim.luau',("""	local function root() return player.Character.HumanoidRootPart end
""","""	local function root() return player.Character.HumanoidRootPart end
	local function air(sec, dir) -- 重さのある世界で、少しずつ進める
		local hi, r, h = 0, root(), player.Character:FindFirstChildOfClass("Humanoid")
		local vy, last, fl = 0, r.AssemblyLinearVelocity.Y, 2.9
		h.FloorMaterial = Enum.Material.Slate
		for _ = 1, sec * 60 do
			tick(1 / 60, dir)
			if h.PlatformStand then vy = 0; hi = math.max(hi, r.Position.Y - fl); last = 0; continue end
			local w = r.AssemblyLinearVelocity.Y; if w ~= last and w ~= 0 then vy = w end
			vy -= 196.2 / 60
			r.CFrame += V.new(0, vy / 60, 0)
			if r.Position.Y <= fl then r.CFrame = CF.new(r.Position.X, fl, r.Position.Z) * r.CFrame.Rotation; vy = 0; h.FloorMaterial = Enum.Material.Slate else h.FloorMaterial = Enum.Material.Air end
			r.AssemblyLinearVelocity = V.new(r.AssemblyLinearVelocity.X, vy, r.AssemblyLinearVelocity.Z); last = vy; hi = math.max(hi, r.Position.Y - fl)
		end
		return hi / 3.2
	end
"""))
s=open('rbx/tests/sim.luau').read()
i=[k for k in range(len(s)) if s.startswith('だめ',k)][-1]
