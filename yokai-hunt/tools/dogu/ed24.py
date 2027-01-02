import os; exec(open(os.environ['S']+'/e70.py').read())
ed('rbx/src/server/Mobs.luau',("local Mobs = { live = {} :: { [number]: any },","local Mobs = { live = {} :: { [number]: any }, perch = {} :: { [string]: any },"),("	Mobs.live, Mobs.count = {}, 0","	Mobs.live, Mobs.count, Mobs.perch = {}, 0, {}"))
ed('rbx/src/client/Village.luau',("""	---------------------------------------------------------------- 入力
	local USE""","""	---------------------------------------------------------------- 入力
	local W = Climb.new()
	Hud.press.jump = function(d)
		local r, h = root()
		if not d or not r or not h or not began or Hud.choosing() or Hud.reading() or me:GetAttribute("Going") or After.on or Replay.on or Movie.on or Trial.on then return end
		W:press(r, h)
	end
	local JUMP = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.LeftControl] = true, [Enum.KeyCode.ButtonR1] = true } :: { [any]: boolean }
	local USE"""),
("""		if not used and Talk.key(i.KeyCode) then return end
		if not used and USE""","""		if not used and Talk.key(i.KeyCode) then return end
		if JUMP[i.KeyCode] then Hud.press.jump(true) return end
		if not used and USE"""),
("""			local x, y = -r.Position.X / M, r.Position.Z / M
			local nx, ny = Rules.keep(V, x, y, 0.35)
			if nx""","""			W:step(r, h, dt)
			Hud.grip(not W.ride and #Climb.ladders > 0 and (W:near(r.Position)) ~= nil)
			local x, y = -r.Position.X / M, r.Position.Z / M
			local nx, ny = Rules.keep(V, x, y, 0.35)
			if not W.ride and nx"""),
("""			if sp > 2.4 then a.p:play("run\"""","""			local held
			if p == me then _, held = W:pose(a.p, false) else _, held = Climb.other(a, a.p, q, p:GetAttribute("Perch"), false, dt) end
			if held then elseif sp > 2.4 then a.p:play("run\""""),
("""nx ~= x or ny ~= y then r.CFrame += Vector3.new(x - nx, 0, ny - y) * M end
		end
		-- みんなの体""","""(nx ~= x or ny ~= y) then r.CFrame += Vector3.new(x - nx, 0, ny - y) * M end
		end
		-- みんなの体"""))
ed('rbx/tests/sim.luau',("""		r.AssemblyLinearVelocity = dir_ * h.WalkSpeed
		r.CFrame += dir_ * h.WalkSpeed / 60
		if CH then local St_ = env.require(shared.Stage); r.CFrame = CF.new(r.Position.X, St_.y(r.Position.Z) + 2.9, r.Position.Z) * r.CFrame.Rotation end""","""		if h.PlatformStand then h.FloorMaterial = Enum.Material.Air -- 登っている・背の上
		else
			local vy = h.hop and h.hop.Y or 0
			if r.AssemblyLinearVelocity.Y ~= (h.lastY or 0) then vy = r.AssemblyLinearVelocity.Y end
			vy -= 196.2 / 60
			local xz = h.FloorMaterial == Enum.Material.Air and r.AssemblyLinearVelocity * V.new(1, 0, 1) or dir_ * h.WalkSpeed
			if h.FloorMaterial == Enum.Material.Air and dir_.Magnitude > 0.1 then xz = dir_ * h.WalkSpeed end
			r.CFrame += (xz + V.new(0, vy, 0)) / 60
			local St_ = CH and env.require(shared.Stage)
			local fl = (St_ and St_.y(r.Position.Z) or 0) + 2.9
			if r.Position.Y <= fl then r.CFrame = CF.new(r.Position.X, fl, r.Position.Z) * r.CFrame.Rotation; vy = 0; h.FloorMaterial = Enum.Material.Slate else h.FloorMaterial = Enum.Material.Air end
			h.hop = V.new(0, vy, 0); r.AssemblyLinearVelocity = xz + h.hop; h.lastY = vy
			log.high = math.max(log.high or 0, r.Position.Y - fl)
		end"""))
