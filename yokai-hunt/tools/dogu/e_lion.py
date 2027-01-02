import os
exec(open(os.environ['S']+'/e70.py').read())
R='rbx/src/'
ed(R+'shared/Config.luau',
("大獅子。高さ二十四メートル。数字は、本当の大きさでのメートル（上の倍率は掛けない）","大獅子。高さ十八メートル。下の数字は、十二倍（二十四メートル）の時のメートル。最後に、いまの大きさへ縮める"),
("C.size.shishi = 12\n","C.size.shishi = 9\n"),
("C.foe.shishi = { every = 17","""do
	local d = (C.mobs :: any).shishi
	local k = C.size.shishi / 12
	d.size, d.body, d.reach, d.near, d.v, d.under = 12 * k, d.body * k, d.reach * k, d.near * k, d.v * k, d.under * k
	d.fell.at, d.fell.r = d.fell.at * k, d.fell.r * k
	for _, q in d.limbs do for i = 3, 5 do q[i] *= k end end
	for _, a in d.attacks do
		a.range = { a.range[1] * k, a.breath and a.range[2] or a.range[2] * k }
		if a.room then a.room *= k end
		for _, h in a.hits do
			for _, n in { "at", "r", "near" } do if h[n] then h[n] *= k end end
			if h.kind == "ring" then h.speed *= k; h.slam *= k end
		end
	end
end
C.foe.shishi = { every = 17"""))
ed(R+'shared/Rules.luau',("return 12.9 + (len - 12.9) * 0.6","return 9.7 + (len - 9.7) * 0.6"))
ed(R+'server/Mobs.luau',("off > 2.0 and dist > 9 and dist < 15","off > 2.0 and dist > d.under and dist < 12"),("turn(m, yaw, dist < 11)","turn(m, yaw, dist < 8.5)"),("away > 18 then","away > 14 then"))
p=R+'client/Lion.luau'
ed(p,
('local PAW = {','local K = C.size.shishi -- 体の大きさ（数字は、大きさ一の時のメートル）\nlocal TOE, WIDE = 0.20 * K, 0.185 * K -- 足の骨から爪の付け根まで、足の半分の幅\nlocal PAW = {'),
("CFrame.new(0, -2.1 * M, -3.4 * M)","CFrame.new(0, -0.175 * K * M, -0.283 * K * M)"),
("-- 刃が届く所。いちばん近い脚","""-- 足の真ん中を通る線（踵から爪の付け根）の上で、p にいちばん近い所
local function sole(m: any, o: Vector3, p: Vector3): Vector3
	local f = Vector3.new(m.cf.LookVector.X, 0, m.cf.LookVector.Z).Unit
	return o + f * math.clamp((p - o):Dot(f), 0, TOE * M)
end
-- 刃が届く所。いちばん近い脚"""),
('q[5] * M end\n		local d = Vector3','q[5] * M else o = sole(m, o, p) end\n		local d = Vector3'),
("best, bd, rad, key = o, d, q[3], i end","best, bd, rad, key = o, d, q[6] == \"face\" and q[3] or WIDE, i end"),
("		d -= (q[3] + 0.28) * M\n","""		d -= (q[3] + 0.28) * M
		if q[6] ~= "face" then -- 足の甲と爪
			local o = m.p:at(q[2]).Position
			local d2, at2 = Rules.segDist(a, b, o, sole(m, o, o + m.cf.LookVector * 99))
			d2 -= WIDE * M
			if d2 < d then d, at = d2, at2 end
		end
"""),
("local o = m.p:at(face and q[1] or q[2]).Position + (face and m.cf.LookVector * 1.4 * M or Vector3.zero)\n		if not face and o.Y - p.Y > 4.5 * M then continue end",
 "local o = m.p:at(face and q[1] or q[2]).Position + (face and m.cf.LookVector * 0.117 * K * M or Vector3.zero)\n		if not face then\n			if o.Y - p.Y > 0.34 * K * M then continue end -- 上がっている足の下は通れる\n			o = sole(m, o, p)\n		end"),
("(face and 3.4 or 2.0) * M","(face and 0.283 * K or WIDE + 0.35) * M"),
("Vector3.new(0, 2.2 * M, 0)","Vector3.new(0, 0.183 * K * M, 0)"),
("(0.4 + 2.6 * u ^ 1.6) * M","(0.3 + 2.0 * u ^ 1.6) * M"),("rng:NextNumber(5, 11) * M","rng:NextNumber(4, 8) * M"),
("size = 2.7 * M * u","size = 2.1 * M * u"),("{ { 6.2, RED","{ { 4.8, RED"),("{ 3.9, GOLD","{ 3.0, GOLD"),("{ 1.9, WHITE","{ 1.5, WHITE"),("0.95 * M * u * flick, 0.95 * M * u * flick","0.75 * M * u * flick, 0.75 * M * u * flick"),
("q.top > 2.85 and y < 2.5","q.top > 0.2375 * K and y < 0.208 * K"),("(q.top - 2.5) / 3","(q.top - 0.208 * K) / 2.3"),("elseif y < 2.5 then","elseif y < 0.208 * K then"),
("m.cf.LookVector * 14 * M)","m.cf.LookVector * 1.17 * K * M)"),("RightVector * k * 3 * M, 3)","RightVector * k * 2.3 * M, 2.4)"),("Fx.ring(p, 13 * M","Fx.ring(p, 10 * M"))
ed(R+'client/Main.client.luau',("math.min(v.Magnitude, dt * 34)","math.min(v.Magnitude, dt * 60)"))
ed(R+'client/Village.luau',
("	for i, f in V.fires do\n		local p","	for i, f in V.fires do\n		for k, g in V.grow :: any do for _, q in g.list do if q[1] == \"Kagari\" and math.abs(q[2] - f[1]) + math.abs(q[3] - f[2]) < 0.1 then late[i] = k end end end\n		local p"),
("	local torch: { any } = {}\n","	local torch: { any } = {}\n	local late: { [number]: number }, fires: { [number]: { any } } = {}, {} -- まだ置かれていない篝火は、火も灯さない\n"),
("		torch[i] = g\n","		torch[i], fires[i] = g, { e, s, g, q }\n"),
("	local function grow()\n","""	local function grow()
		for i, k in late do
			local on = far() >= k
			for n, o in fires[i] do if n < 4 then o.Enabled = on else o.Playing = on end end
		end
"""))
