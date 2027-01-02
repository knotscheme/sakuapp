exec(open('/tmp/claude-0/s/610201669388/scratchpad/e1.py').read().split("ed('shared/Stage")[0])
ed('server/Mobs.luau',
("local function nearest(m: any): (BasePart?, number, number)\n	local x, z = where(m)\n	local best, bd, by = nil, 1e9, 0",
 "-- far: いちばん遠い人を選ぶ（光線の狙い）\nlocal function nearest(m: any, far: boolean?): (BasePart?, number, number)\n	local x, z = where(m)\n	local best, bd, by = nil, far and -1 or 1e9, 0"),
("> (r[3] + 3.5) ^ 2 then continue end","> (r[3] + (m.def.out or 3.5)) ^ 2 then continue end"),
("		if d < bd then best, bd, by = t, d, Rules.yawTo(q.X - x, q.Z - z) end\n	end\n	return best, bd, by","		if far and d > bd or not far and d < bd then best, bd, by = t, d, Rules.yawTo(q.X - x, q.Z - z) end\n	end\n	return best, best and bd or 1e9, by"),
("	local r, dist, yaw = nearest(m)\n	local s = a.speed","	local r, dist, yaw = nearest(m, a.far)\n	local s = a.speed"),
("---------------------------------------------------------------- 大天狗：宙へ昇り","""---------------------------------------------------------------- 大獅子：見上げる体。向き直りは足を運び、走る先に場の余地があるかを見てから走る
local function room(m: any, far: number, yaw: number): boolean
	local x, z = where(m)
	local dx, dz = Rules.dir(yaw)
	local gx, gy = -(x + dx * far * M) / M, (z + dz * far * M) / M
	local kx, ky = keep(m, gx, gy)
	return (kx - gx) ^ 2 + (ky - gy) ^ 2 < 0.5
end
local function turn(m: any, yaw: number, slow: boolean?): boolean -- 大きく向きがずれていれば、足踏みで向き直る。向き直ったら true
	local _, _, cur = where(m)
	local off = math.abs(Rules.wrap(yaw - cur))
	if off < (slow and 0.9 or 0.5) then return false end
	local sec = math.min(off / m.def.turn, 1.5) / (m.rage and 1.2 or 1)
	start(m, m.def.move, { yaw1 = cur + math.clamp(Rules.wrap(yaw - cur), -m.def.turn * 1.5, m.def.turn * 1.5), lock = sec, v = 0.01, dur = sec, s = 0.95 })
	wait(m, sec)
	return true
end
-- 大獅子の一手。返り値：何かしたら true
local function giant(m: any, dist: number, yaw: number): boolean
	local d = m.def
	if not m.rage and m.hp < m.max * 0.5 then -- 半ばで天を仰いで吠え、手数が増える
		m.rage = true
		m.o:SetAttribute("Rage", true)
		start(m, "roar")
		wait(m, 3.3)
		m.breathAt = clock() + 2
		return true
	end
	local _, _, cur = where(m)
	local off = math.abs(Rules.wrap(yaw - cur))
	if off > 2.0 and dist < 8 and clock() > m.nextA and rng:NextNumber() < 0.65 then -- 後ろへ回り込まれたら、体ごと回って払う
		for i, a in d.attacks do if a.back then attack(m, i); m.nextA = clock() + rng:NextNumber(0.9, 1.7) * Mobs.level.pace; return true end end
	end
	if turn(m, yaw, dist < 7) then return true end
	if clock() < m.nextA then return false end
	m.breathAt = m.breathAt or clock() + C.foe.shishi.first
	local _, away = nearest(m, true)
	if clock() > m.breathAt and away > 13 then
		for i, a in d.attacks do if a.breath then
			local _, _, fy = nearest(m, true)
			turn(m, fy)
			if m.dead or m.over or m.react then return true end
			attack(m, i)
			m.breathAt = clock() + C.foe.shishi.every * (m.rage and 0.7 or 1) * rng:NextNumber(0.85, 1.15)
			m.nextA = clock() + rng:NextNumber(0.8, 1.6) * Mobs.level.pace
			return true
		end end
	end
	return false
end
---------------------------------------------------------------- 大天狗：宙へ昇り"""),
("if not r or dist > 22 then","if not r or dist > (d.sight or 22) then"),
("		if m.kind == \"tengu\" and (m.bells or 0)","		if d.giant and giant(m, dist, yaw) then continue end\n		if m.kind == \"tengu\" and (m.bells or 0)"),
("if a.w > 0 and dist >= a.range[1] and dist <= a.range[2] then sum","if a.w > 0 and i ~= m.lastI and dist >= a.range[1] and dist <= a.range[2] and (not a.room or room(m, a.room, yaw)) then sum"),
("for _, q in can do if roll <= q[2] then attack(m, q[1]); break end end","for _, q in can do if roll <= q[2] then if d.giant then m.lastI = q[1] end; attack(m, q[1]); break end end"),
("	task.delay(4.6, function() m.o:Destroy() end)","	task.delay(4.6 + (m.def.rest or 0), function() m.o:Destroy() end)"),
)
