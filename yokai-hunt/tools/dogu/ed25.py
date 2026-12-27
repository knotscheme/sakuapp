import os; exec(open(os.environ['S']+'/e70.py').read())
ed('rbx/tests/sim.luau',('"SetNetworkOwner", "SetCoreGuiEnabled" }','"SetNetworkOwner", "SetCoreGuiEnabled", "ChangeState" }'),
("""		h.MoveDirection = dir_
""","""		if process.env.RIDE and State:GetAttribute("Phase") == "path" and not player:GetAttribute("Down") then -- 獅子の脚から登り、頭を斬る。RIDE=off: 振り落とされる前に降りる
			for _, m in env.require(clientDir.Mobs).list do
				if not m.def.climb or not m.top or m.over then continue end
				local on = player:GetAttribute("Perch")
				if on ~= log.perch then print(string.format("%.1f秒 乗り場 %s → %s 高さ %.1fm 獅子 %d 自分 %d (%s)", T - start, tostring(log.perch), tostring(on), (r.Position.Y - env.require(shared.Stage).y(r.Position.Z)) / C.M, m.o:GetAttribute("HP"), player:GetAttribute("HP"), m.plan.clip)); log.perch = on; log.perches = log.perches or {}; log.perches[tostring(on)] = (log.perches[tostring(on)] or 0) + 1 end
				if on == "head" then dir_ = V.zero; if T > nextAct then click(1); nextAct = T + 0.3 end
					if process.env.RIDE == "off" and m.plan.clip == "whirl" and m.e > 0.5 then key("LeftControl") end
				elseif on == "back" then dir_ = m.cf.LookVector
				elseif on == "leg" then dir_ = V.zero; if T > nextAct then key("LeftControl"); nextAct = T + 0.5 end
				else
					local best, bd = nil, 1e9
					for _, n in { "FPawL", "FPawR", "HPawL", "HPawR" } do local q = m.p:at(n).Position - r.Position; q = V.new(q.X, 0, q.Z); if q.Magnitude < bd then best, bd = q, q.Magnitude end end
					if bd < 60 then dir_ = best.Unit; if bd < 13 and T > nextAct then key("LeftControl"); nextAct = T + 0.4 end end
				end
			end
		end
		h.MoveDirection = dir_
"""))
