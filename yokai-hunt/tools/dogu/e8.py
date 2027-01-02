exec(open('/tmp/claude-0/s/610201669388/scratchpad/e1.py').read().split("ed('shared/Stage")[0])
ed('client/Mobs.luau',
('require(script.Parent:WaitForChild("Puppet"))\nlocal M','require(script.Parent:WaitForChild("Puppet"))\nlocal Lion = require(script.Parent:WaitForChild("Lion")) :: any\nlocal M'),
("	if m.lines then m.lines.p:Destroy() end\n	m.p:destroy()","	if m.lines then m.lines.p:Destroy() end\n	if m.def.giant then Lion.drop(m) end\n	m.p:destroy()"),
('{ fade = (p.clip == "hit"','{ from = p.from, fade = m.def.giant and (p.clip == "die" and 0.9 or p.from and 0 or 0.2) or (p.clip == "hit"'),
("		m.spot.Position = m.top + Vector3.new(0, 1.6, 0)\n","""		m.spot.Position = m.top + Vector3.new(0, 1.6, 0)
		if m.def.giant and m.alive then Lion.update(m, dt) end
"""),
("		if k and (p_walk","		if k and not m.def.giant and (p_walk"),
('			Fx.burn(m.p.model, function()','			if m.def.giant then -- 深く頭を垂れてから、青い火に包まれる\n				local q = m.p\n				task.delay(m.def.rest, function() if q.model.Parent then Fx.burn(q.model, function() return { q:at("Hips").Position, q:at("Head").Position, q:at("Chest").Position, q:at("FPawL").Position, q:at("FPawR").Position, q:at("Rump").Position } end, 7, 4) end end)\n			else Fx.burn(m.p.model, function()'),
("m.def.boss and 4.0 or m.def.big and 3.3 or 2.2)","m.def.boss and 4.0 or m.def.big and 3.3 or 2.2) end"),
("		if m.alive and m.top and not m.over and not m.up then\n","		if m.alive and m.top and not m.over and m.def.limbs then\n			local at, tag = Lion.touch(m, a, b)\n			if at then table.insert(o, { m, at, tag }) end\n		elseif m.alive and m.top and not m.over and not m.up then\n"),
("(cur and cur.def.boss and 30 or 15) * M","(cur and (cur.def.sight or cur.def.boss and 30) or 15) * M"),
("			if d < bd then best, bd = m, d end\n		end\n	end\n	return best\nend\nreturn Mobs","			if d < bd or m.def.sight and d < m.def.sight * M and not best then best, bd = m, d end\n		end\n	end\n	return best\nend\nMobs.lion = Lion\nreturn Mobs"),
)
ed('client/Main.client.luau',
("		for _, m in Mobs.list do if m.over and m.alive then return m.cf.Position end end","		for _, m in Mobs.list do if m.over and m.alive then return m.def.limbs and Mobs.lion.reach(m, m.cf.Position) or m.cf.Position end end"),
("(foe.def.size or 1) or phase() ~=","(foe.def.view or foe.def.size or 1) or phase() ~="),
("return foe and foe.def.body + 0.95","return foe and (foe.limbR or foe.def.body) + 0.95"),
("				Struck:FireServer(id, hi, g)\n				if g == \"parry\" then parried(at); bossFreeze = 0;","				Struck:FireServer(id, hi, g)\n				if g == \"parry\" then parried(at); bossFreeze = 0;"),
("(r.Position.Z - cz) / M, m.face) then continue end","(r.Position.Z - cz) / M, m.face, h.kind == \"beam\" and Rules.beamLen(h, m.plan, M) or nil) then continue end"),
("			for hi, h in a.hits do\n				local cx, cz = Rules.center(h, m.plan, m.cf.X, m.cf.Z, m.face, M)\n				local dc","""			for hi, h in a.hits do
				if h.kind == "beam" then -- 薙いでくる光が、自分の向きへ届く時に合わせる
					local x, z = (r.Position.X - m.cf.X) / M, (r.Position.Z - m.cf.Z) / M
					local side = math.deg(Rules.wrap(Rules.yawTo(x, z) - m.face))
					local len = Rules.beamLen(h, m.plan, M)
					local at = h.t0 + (h.a0 - side) / (h.a0 - h.a1) * (h.t1 - h.t0) - h.r / math.max(4, d) / math.rad((h.a0 - h.a1) / (h.t1 - h.t0))
					local lead = (at - m.e) / m.plan.s
					if not mark and not judged[m.plan.id .. ":" .. hi] and math.abs(side) < h.a0 + 6 and d > Rules.beamLow(len) - 1 and d < len + 3 and lead < PARRY and lead > -0.25 then return "dodge", math.clamp(lead / PARRY, 0, 1) end
					continue
				end
				local cx, cz = Rules.center(h, m.plan, m.cf.X, m.cf.Z, m.face, M)
				local dc"""),
("					Hit:FireServer(st.name, \"body\", pos, m.id)\n","""					if t[3] and (t[3] == "face") ~= Mobs.lion.felled(m) then -- いま刃の通らない所
						Fx.sparks(pos, 0.9); Fx.sound("block", pos, 0.7, 0.8); a.puppet.freeze = 0.05
						if os.clock() - (st.vain or -9) > 5 then st.vain = os.clock(); Hud.tip(t[3] == "face" and "まだ刃が通らない。脚を斬って、体勢を崩せ" or "いま刃が通るのは、下りてきた顔だけだ"); task.delay(3, function() Hud.tip("") end) end
						continue
					end
					Hit:FireServer(st.name, "body", pos, m.id)
"""),
("					m.freeze = stop + 0.015\n					m.slip +=","					m.freeze = m.def.giant and stop * 0.5 or stop + 0.015\n					if t[3] then Fx.motes(t[3] == \"face\" and \"ember\" or \"ash\", pos, r.CFrame.LookVector, big and 1.6 or 0.9) else m.slip +="),
("(big and 0.7 or 0.35) or big and 2.4 or 1.1)\n","(big and 0.7 or 0.35) or big and 2.4 or 1.1) end\n"),
("			local v = Vector3.new(r.Position.X - m.cf.X, 0, r.Position.Z - m.cf.Z)\n			local b =","""			if m.def.limbs then
				if m.alive and m.top and st.name ~= "dodge" then local v = Mobs.lion.push(m, r.Position); r.CFrame += v.Magnitude > 0.01 and v.Unit * math.min(v.Magnitude, dt * 34) or Vector3.zero end
				continue
			end
			local v = Vector3.new(r.Position.X - m.cf.X, 0, r.Position.Z - m.cf.Z)
			local b ="""),
("		if foe then foeCF, foeAt, st.lastFoe = foe.cf, foe.chest, os.clock() else foeCF = FAR end","""		if foe then
			foeCF, foeAt, st.lastFoe = foe.cf, foe.chest, os.clock()
			st.mark = nil
			if foe.def.limbs and r then -- 見上げる相手：狙いは、いちばん近い脚か、下りてきた顔
				local p, w = Mobs.lion.reach(foe, r.Position)
				local on = Mobs.lion.felled(foe)
				foe.limbR = w
				foeCF = CFrame.new(p)
				st.mark = p + Vector3.new(0, (on and 2.2 or 1.4) * M, 0)
				local want = st.mark:Lerp(foe.top, on and 0.35 or (r.Position - p).Magnitude > 12 * M and 0.7 or 0.42)
				st.aimAt = st.aimAt and (st.aimAt :: Vector3):Lerp(want, 1 - math.exp(-dt * 5)) or want
				foeAt = st.aimAt
			end
		else foeCF, st.aimAt = FAR, nil end"""),
("	local v, on = cam:WorldToViewportPoint(chest)","	local v, on = cam:WorldToViewportPoint(st.mark or chest)"),
("	elseif k == \"kneel\" then\n		Fx.sound","	elseif k == \"kneel\" and foe and foe.def.fell then\n		Fx.sound(\"break\", foeCF.Position, 1); Hud.flash(Color3.fromRGB(255, 226, 170), 0.6)\n		Hud.title(\"崩れた\", \"顔が下りてくる。斬り込め\", 1.8)\n	elseif k == \"kneel\" then\n		Fx.sound"),
("if foe then Hud.guide(nil) else Quest.head(step) end","if foe then if Quest.foe then Quest.foe(foe) else Hud.guide(nil) end else Quest.head(step) end"),
("local function camera(r: BasePart, dt: number)\n","local function camera(r: BasePart, dt: number)\n	local shot = Quest.shot and Quest.shot(dt)\n	if shot then cam.CameraType, cam.CFrame, cam.FieldOfView, camPos, camLook = Enum.CameraType.Scriptable, shot, 58, nil, nil; Hud.mark(nil) return end\n"),
)
