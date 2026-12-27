import re
exec(open('/tmp/claude-0/s/610201669388/scratchpad/e1.py').read().split("ed('shared/Stage")[0])
ed('server/Mobs.luau',
("	p.attack, p.yaw1, p.lock, p.s = i, p.yaw1 or yaw, a.lock, s\n","""	if m.def.giant and not p.yaw1 then -- 見上げる体は、振りの間に大きくは回らない。腹の下にいる人を追って、独楽のように回らない
		local _, _, cur = where(m)
		local w = dist < m.def.under and 0.1 or a.breath and 0.9 or 0.5
		p.yaw1 = cur + math.clamp(Rules.wrap(yaw - cur), -w, w)
	end
	p.attack, p.yaw1, p.lock, p.s = i, p.yaw1 or yaw, a.lock, s
"""),
("	if off > 2.0 and dist < 12 and clock() > m.nextA and rng:NextNumber() < 0.65 then","""	if dist < d.under then -- 腹の下：向き直らずに踏み鳴らし、長く居座られたら、前へ抜けて間合いを取り直す
		m.under = m.under or clock()
		if clock() > m.nextA and clock() - m.under > 5.5 then
			for _, i in rng:NextNumber() < 0.5 and { 5, 7 } or { 7, 5 } do
				if room(m, d.attacks[i].room, cur) then
					m.under = nil
					attack(m, i, { yaw1 = cur })
					m.nextA = clock() + rng:NextNumber(1.2, 2.0) * Mobs.level.pace
					return true
				end
			end
		end
		return false
	end
	m.under = nil
	if off > 2.0 and dist > 9 and dist < 15 and clock() > m.nextA and clock() > (m.spinAt or 0) and rng:NextNumber() < 0.5 then"""),
("if a.back then attack(m, i); m.nextA","if a.back then attack(m, i); m.spinAt = clock() + 16; m.nextA"),
('			start(m, "idle", { yaw1 = yaw, lock = 0.3 })\n			wait(m, rng:NextNumber(0.25, 0.5))','			start(m, "idle", d.giant and {} or { yaw1 = yaw, lock = 0.3 })\n			wait(m, rng:NextNumber(0.25, 0.5))'),
("dur = r.dur, lock = r.v and 0.12 or nil","dur = r.dur, lock = r.lock or r.v and 0.12 or nil"),
("	if fell and not face then -- 脚：傷は入らず、崩れが溜まる。倒れている間の脚には、何も起きない\n","	if fell and not face then -- 脚：傷は浅く、崩れが溜まる\n		dmg = math.max(1, math.floor(dmg * fell.leg))\n	end\n	if fell and not face and m.hp > dmg then\n		m.hp -= dmg\n		m.o:SetAttribute(\"HP\", m.hp)\n"),
('then return 0, false, false, "vain" end','then return dmg, false, false, "leg" end'),
('if ougi or clock() < (m.steady or 0) then return 0,','if ougi or clock() < (m.steady or 0) then return dmg,'),
("		post(m, dmg / m.need * F.posture)\n		if m.post >= F.posture then Mobs.kneel(m); return 0,","		post(m, dmg / fell.leg / m.need * F.posture)\n		if m.post >= F.posture then Mobs.kneel(m, from); return dmg,"),
('		return 0, false, false, "leg"\n	end\n	local open = clock() < (m.open or 0)','		return dmg, false, false, "leg"\n	end\n	local open = clock() < (m.open or 0) and (not fell or face)'),
("function Mobs.kneel(m: any)\n","function Mobs.kneel(m: any, from: Vector3?)\n"),
("	m.react = k\n	m.open = clock() + k[2] + 0.2","""	m.react = k
	if m.def.fell then -- 斬った人の方へ、よろけて倒れこむ。顔が、目の前に落ちてくる
		local x, z, cur = where(m)
		local t = from
		if not t then local r = nearest(m); t = r and r.Position end
		if t then
			local yaw = cur + math.clamp(Rules.wrap(Rules.yawTo(t.X - x, t.Z - z) - cur), -0.55, 0.55)
			local dx, dz = Rules.dir(yaw)
			local back = math.clamp(m.def.fell.at + 1.5 - ((t.X - x) * dx + (t.Z - z) * dz) / M, 0, 7.5)
			while back > 0 and not room(m, -back, yaw) do back = math.max(0, back - 1.5) end
			m.react = { k[1], k[2], k[3], yaw = yaw, v = -back / 1.1, dur = 1.1, lock = 1.1 }
		end
	end
	m.open = clock() + k[2] + 0.2"""),
)
ed('shared/Config.luau',
("fell = { need = 800, at = 12, r = 6.5, from = 0.9, to = 7.7, rest = 5,","under = 9, fell = { need = 800, leg = 0.2, at = 12, r = 6.5, from = 1.05, to = 9.4, rest = 5,"),
('kneel = { "kneel", 8.9, 0.72 }','kneel = { "kneel", 10.7, 0.6 }'),
('range = { 0, 12 }, w = 2, back = true','range = { 0, 12 }, w = 0, back = true'),
('{ clip = "whirl", speed = 1, lock = 0.70, stop = 4.2, range = { 6, 20 }','{ clip = "whirl", speed = 1, lock = 0.70, stop = 4.2, range = { 10, 20 }'),
)
ed('client/Main.client.luau',
('if t[3] and (t[3] == "face") ~= Mobs.lion.felled(m) then','if t[3] == "face" and not Mobs.lion.felled(m) then'),
('Hud.tip(t[3] == "face" and "まだ刃が通らない。脚を斬って、体勢を崩せ" or "いま刃が通るのは、下りてきた顔だけだ")','Hud.tip("まだ刃が通らない。脚を斬って、体勢を崩せ")'),
("	if now() < (me:GetAttribute(\"Bind\") or 0) then","""	if st.mode == "free" and foe and foe.def.fell and not foe.over and Mobs.lion.felled(foe) and dist > 4 then h.WalkSpeed = C.player.run * 1.45 * M * Forge.of(me).foot end -- 倒れた顔へ、一気に駆け寄る
	if now() < (me:GetAttribute("Bind") or 0) then"""),
("	if aim then\n		local v = chest - r.Position","""	local huge = aim and foe and foe.def.giant and not Zoom.first
	if math.abs(Rules.wrap(yaw - (st.yaw0 or yaw))) > 0.002 then st.hand = os.clock() end -- 自分で見回した
	if huge then -- 見上げる相手：狩人を大きく映し、体の下では勝手に回さない。倒れたら、顔へ向ける
		local on = Mobs.lion.felled(foe)
		local p = on and foeCF.Position or foeCF.Position:Lerp(foe.cf.Position, 0.5)
		local v = Vector3.new(p.X - r.Position.X, 0, p.Z - r.Position.Z)
		local d = v.Magnitude / M
		if d > 0.5 and os.clock() - (st.hand or -9) > 1.4 then
			yaw += math.clamp(Rules.wrap(Rules.yawTo(v.X, v.Z) - yaw) * math.min(1, dt * 3), -2.6 * dt, 2.6 * dt) * (on and 1 or math.clamp((d - 3.5) / 5, 0, 1))
			pitch += (math.rad(-7) - pitch) * math.min(1, dt * 1.5)
		end
	elseif aim then
		local v = chest - r.Position"""),
("	local head = r.Position + Vector3.new(0, 2.1, 0)\n","	st.yaw0 = yaw\n	local head = r.Position + Vector3.new(0, 2.1, 0)\n"),
("	st.far = (st.far or 1) + (","	if huge then back = 32 end\n	st.far = (st.far or 1) + ("),
("	if show then -- 奥義の間は","	if huge then want += Vector3.new(0, 4.5, 0) end\n	if show then -- 奥義の間は"),
("	local low = Stage.y(want.Z) + 0.8\n","""	if huge and not show then -- 脚や顔が間に入ったら、その手前まで寄る
		local k = Mobs.lion.clear(foe, head, want)
		st.clear = (st.clear or 1) + (k - (st.clear or 1)) * math.min(1, dt * (k < (st.clear or 1) and 12 or 2.5))
		want = head + (want - head) * st.clear
	end
	local low = Stage.y(want.Z) + 0.8
"""),
("	if show then look = head - Vector3.new(0, 1.5, 0) end\n","	if huge then look = head + rot * Vector3.new(1.5, 0, -14) + Vector3.new(0, 6.5, 0) end\n	if show then look = head - Vector3.new(0, 1.5, 0) end\n"),
("(musou() and 72 or aim and 64 or 66)","(huge and 74 or musou() and 72 or aim and 64 or 66)"),
)
ed('client/Lion.luau',("---------------------------------------------------------------- 口からの光\n","""-- 視点と狩人の間に、脚や顔が入らない所まで。返り値: 0.4〜1（引く長さの割合）
function L.clear(m: any, a: Vector3, b: Vector3): number
	local k, len = 1, (b - a).Magnitude
	for _, q in m.def.limbs do
		local lift = q[6] == "face" and Vector3.zero or Vector3.new(0, 2.2 * M, 0)
		local d, at = Rules.segDist(a, b, m.p:at(q[1]).Position + lift, m.p:at(q[2]).Position)
		if d < (q[3] + 0.35) * M then k = math.min(k, ((at - a).Magnitude - (q[3] + 0.6) * M) / len) end
	end
	return math.clamp(k, 0.4, 1)
end

---------------------------------------------------------------- 口からの光
"""))
ed('client/Quest20.luau',("脚を斬り、体勢を崩す。傷が入るのは、倒れた時の顔だけ","脚を斬り、体勢を崩す。倒れた顔に、深く入る"))
ed('shared/Yokai.luau',("傷が入るのは、倒れて下りてきた顔だけ。","倒れて下りてきた顔には、深く傷が入る。"))
s=open('client/Quest20.luau').read()
def up(m):
    v=[float(x) for x in m.group(2).split(',')]; r=[]
    for i,(b) in enumerate(v): pass
    return m.group(0)
rows=re.findall(r'\t\{ [01]\.\d\d, .*\},\n',s); assert len(rows)==5
for i,l in enumerate(rows):
    k=(1.55,1.5,1.35,1.2,1.05)[i]; c=re.findall(r'rgb\([^)]*\)',l); n=l
    for q in c[:2]:
        a=[min(235,round(int(x)*k)) for x in q[4:-1].split(',')]; n=n.replace(q,'rgb(%d, %d, %d)'%tuple(a),1)
    p=l.split(', '); n=n.replace(f', {p[2]}, rgb',f', {float(p[2])+(.7,.6,.5,.3,.1)[i]:.1f}, rgb',1); s=s.replace(l,n)
open('client/Quest20.luau','w').write(s)
