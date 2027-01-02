exec(open('/tmp/claude-0/s/610201669388/scratchpad/e1.py').read().split("ed('shared/Stage")[0])
ed('server/Mobs.luau',
("serial, name, clock(), -ax * M","serial, name, p.t0 or clock(), -ax * M"),
("	return not m.dead and m.cut == n\nend\n","""	return not m.dead and m.cut == n
end
-- 脚を斬って崩す相手（大獅子）。倒れている間だけ、下りてきた顔に刃が通る
local function felled(m: any): boolean
	local f = m.def.fell
	if not f or m.plan.clip ~= "kneel" then return false end
	local e = clock() - m.plan.t0
	return e > f.from and e < f.to
end
Mobs.felled = felled
-- その一太刀が、倒れた顔に届いているか。pos: 刃の当たった所
function Mobs.face(m: any, pos: Vector3, extra: number?): boolean
	if not felled(m) then return false end
	local x, z, yaw = where(m)
	local dx, dz = Rules.dir(yaw)
	local f = m.def.fell
	return ((pos.X - x - dx * f.at * M) ^ 2 + (pos.Z - z - dz * f.at * M) ^ 2) ^ 0.5 < (f.r + (extra or 0)) * M
end
"""),
("local function post(m: any, v: number)\n	m.post = math.clamp(m.post + v, 0, F.posture)","local function post(m: any, v: number)\n	m.post = math.clamp(m.post + v, 0, F.posture)"),
("	if off > 2.0 and dist < 8 and clock()","	if off > 2.0 and dist < 12 and clock()"),
("turn(m, yaw, dist < 7)","turn(m, yaw, dist < 11)"),
("away > 13 then","away > 18 then"),
("heavy: boolean?, press: number?): (number, boolean, boolean)","heavy: boolean?, press: number?, face: boolean?): (number, boolean, boolean, string?)"),
("	if m.trick and not m.up then reveal(m) end\n","""	if m.trick and not m.up then reveal(m) end
	local fell = m.def.fell
	if fell and not face then -- 脚：傷は入らず、崩れが溜まる。倒れている間の脚には、何も起きない
		if m.plan.clip == "kneel" then return 0, false, false, "vain" end
		if clock() < (m.steady or 0) then return 0, false, false, "leg" end
		post(m, dmg / m.need * F.posture)
		if m.post >= F.posture then Mobs.kneel(m); return 0, false, false, "fell" end
		return 0, false, false, "leg"
	end
"""),
("		start(m, \"kneel\", { yaw1 = m.plan.yaw1, hold = { m.kind == \"tengu\" and 1.7 or 1.6, 60 } })","		if fell and m.plan.clip == \"kneel\" then start(m, \"kneel\", { yaw1 = m.plan.yaw1, t0 = clock() - 1.6, from = 1.6, hold = { 1.6, 60 } }) -- もう倒れている。そのまま待つ\n		else start(m, \"kneel\", { yaw1 = m.plan.yaw1, hold = { m.kind == \"tengu\" and 1.7 or 1.6, 60 } }) end"),
("		if not open and press then\n","		if not open and press and not fell then\n"),
("	if m.dead or m.over or m.up or m.down then return end\n	local k = m.def.react and m.def.react.kneel","	if m.dead or m.over or m.up or m.down or m.def.fell and (m.plan.clip == \"kneel\" or m.react) then return end\n	local k = m.def.react and m.def.react.kneel"),
("	if m.def.boss then post(m, -F.posture); cast(\"kneel\", m.uid) end\n","""	if m.def.boss then post(m, -F.posture); cast("kneel", m.uid) end
	if m.def.fell then
		m.steady = clock() + k[2] + m.def.fell.rest
		m.o:SetAttribute("Felled", true)
		task.delay(m.def.fell.to, function() if not m.over then m.o:SetAttribute("Felled", false) end end)
	end
"""),
("	if m.up or m.down then return end\n	if m.def.boss then\n","""	if m.up or m.down then return end
	local fell = m.def.fell
	if fell then -- 見切りと奥義は、崩れを大きく進める。奥義も、一度では倒しきれない事がある
		if m.plan.clip == "kneel" or m.react then return end
		if clock() > (m.steady or 0) then post(m, (ougi and fell.ougi or fell.parry) / m.crowd ^ 0.5) end
		if m.post >= F.posture then Mobs.kneel(m) return end
		if ougi then return end
	elseif m.def.boss then
"""),
("m.def.boss and m.post > 0 and not m.over then post(m, -F.decay * dt)","m.def.boss and m.post > 0 and not m.over then post(m, -F.decay * dt * (m.def.fell and 0.35 or 1))"),
)
s=open('server/Mobs.luau').read()
i=s.index("function Mobs.spawn("); a="	m.plan.yaw1 = m.plan.yaw0\n"; k=s.index(a,i)
s=s[:k]+"	m.crowd = math.max(1, #targets())\n	if def.fell then m.need = def.fell.need * (1 + 0.55 * (m.crowd - 1)) * Mobs.level.hp end\n"+s[k:]
open('server/Mobs.luau','w').write(s)
# --- main
s=open('server/Main.server.luau').read()
i=s.index("	local n, blocked, dead = Mobs.damage(id,"); j=s.index("\n",i); l=s[i:j]; print(l[-420:])
assert l.endswith(")")
l2=l.replace("local n, blocked, dead =","local n, blocked, dead, where_ =")[:-1]+", m.def.fell and (s and Mobs.face(m, pos) or not s and Mobs.face(m, r.Position, 5)) or false)"
s=s[:i]+l2+s[j:]
a='Fx:FireAllClients("cut", p, name, blocked and "guard" or "mob", pos, n)'; assert s.count(a)==1
s=s.replace(a,'Fx:FireAllClients("cut", p, name, blocked and "guard" or where_ or "mob", pos, n)')
open('server/Main.server.luau','w').write(s)
