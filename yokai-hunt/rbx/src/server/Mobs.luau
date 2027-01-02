--!strict
-- 鬼のほかの、すべての妖怪の頭脳。動きの約束（Plan）を決めて配り、各画面は同じ式で位置を求める。
-- 大物（def.boss）は、体勢の計り・空や壁への逃げ・祓いを持つ
local RS, Http = game:GetService("ReplicatedStorage"), game:GetService("HttpService")
local Shared = RS.Shared
local C, Rules, Stage = require(Shared.Config), require(Shared.Rules), require(Shared.Stage)
local Dan13 = require(Shared.Dan13) :: any
local M, F = C.M, C.foe
local Mobs = { live = {} :: { [number]: any }, perch = {} :: { [string]: any }, recent = {} :: { [number]: any }, count = 0, beaten = nil :: ((any) -> ())?, light = nil :: ((any) -> boolean)?, level = C.level[1] }
local rng = Random.new()
local clock = function() return workspace:GetServerTimeNow() end
local motion: { [string]: any } = {}
local function clip(kind: string, name: string): any
	kind = C.mobs[kind].like or kind
	local k = kind .. "/" .. name
	motion[k] = motion[k] or require(Shared.Motion[kind][name])
	return motion[k]
end
local serial, uid = 100000, 0
local holder: Instance
local targets: () -> { BasePart }
local cast: (string, ...any) -> ()
function Mobs.init(state: Instance, t: () -> { BasePart }, fx: (string, ...any) -> ())
	holder, targets, cast = state, t, fx
end

local function where(m: any): (number, number, number, number) return Rules.pose(m.plan, clock(), clip(m.kind, m.plan.clip), M) end
Mobs.where = where
-- 立てる所へ戻す。大物は、戦う場所の円の外へ出ない
local function keep(m: any, ax: number, ay: number): (number, number)
	ax, ay = Rules.keep(Stage.path, ax, ay, 0.7)
	local r = m.def.area
	if r then
		local dx, dy = ax - r[1], ay - r[2]
		local d = math.sqrt(dx * dx + dy * dy)
		if d > r[3] then ax, ay = r[1] + dx * r[3] / d, r[2] + dy * r[3] / d end
		if r[4] then ax = math.clamp(ax, r[1] - r[4], r[1] + r[4]) end -- 屋根の低い端へは、寄らない
	end
	return ax, ay
end
local function start(m: any, name: string, extra: any?)
	local x, z, yaw = where(m)
	local p = extra or {}
	local ax, ay = -x / M, z / M
	if not p.wall then ax, ay = keep(m, ax, ay) end
	serial += 1
	p.id, p.clip, p.t0, p.x, p.z, p.yaw0, p.s, p.lock = serial, name, p.t0 or clock(), -ax * M, ay * M, p.yaw0 or yaw, p.s or 1, p.lock or 0
	p.yaw1, p.k = p.yaw1 or yaw, m.def.size
	m.plan = p
	m.o:SetAttribute("Plan", Http:JSONEncode(p))
end
-- far: いちばん遠い人を選ぶ（光線の狙い）
local function nearest(m: any, far: boolean?): (BasePart?, number, number)
	local x, z = where(m)
	local best, bd, by = nil, far and -1 or 1e9, 0
	local r = m.def.area
	local all, low = targets(), {}
	for _, t in all do local w = t.Parent and Mobs.perch[t.Parent.Name]; if not (w and w.id == m.uid) then table.insert(low, t) end end
	for _, t in #low > 0 and low or all do -- 背に乗った人は、下に誰かいる間は狙わない
		local q = t.Position
		if r and ((-q.X / M - r[1]) ^ 2 + (q.Z / M - r[2]) ^ 2) > (r[3] + (m.def.out or 3.5)) ^ 2 then continue end -- 戦う場所の外にいる人は、追わない
		local d = math.sqrt((q.X - x) ^ 2 + (q.Z - z) ^ 2) / M
		if far and d > bd or not far and d < bd then best, bd, by = t, d, Rules.yawTo(q.X - x, q.Z - z) end
	end
	return best, best and bd or 1e9, by
end
local function wait(m: any, sec: number): boolean -- 途中で斬られたら false
	local n, t = m.cut, clock() + sec
	while clock() < t do
		if m.dead or m.over or m.cut ~= n then return false end
		task.wait(0.05)
	end
	return not m.dead and m.cut == n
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
function Mobs.face(m: any, pos: Vector3, extra: number?, who: string?): boolean
	local w = who and Mobs.perch[who]
	if w and w.id == m.uid and w.on == "head" then return true end -- 頭の上からなら、いつでも刃が通る
	if not felled(m) then return false end
	local x, z, yaw = where(m)
	local dx, dz = Rules.dir(yaw)
	local f = m.def.fell
	return ((pos.X - x - dx * f.at * M) ^ 2 + (pos.Z - z - dz * f.at * M) ^ 2) ^ 0.5 < (f.r + (extra or 0)) * M
end
-- 頭の上からの太刀の重み
function Mobs.crown(m: any, who: string): number
	local w = Mobs.perch[who]
	return w and w.id == m.uid and w.on == "head" and m.plan.clip ~= "kneel" and m.def.climb.weak or 1
end
local function busy(m: any): number
	local n = 0
	for _, q in Mobs.live do if q ~= m and q.attacking then n += 1 end end
	return n
end
-- ex: 約束への付け足し（壁の位置など）
local function attack(m: any, i: number, ex: any?)
	local a = m.def.attacks[i]
	local r, dist, yaw = nearest(m, a.far)
	local s = a.speed * (m.rage and 1.16 or 1) * Mobs.level.speed
	m.attacking = true
	if a.soul then m.sign, m.signTo = a.soul, clock() + a.stop / s; m.o:SetAttribute("Sign", m.signTo + (#targets() > 1 and 1.3 or 2.4)) end -- 八章：この動きの持ち主。画面へは、名を呼べる間だけを知らせる（誰かは伝えない）
	local p = ex or {}
	if m.def.giant and not p.yaw1 then -- 見上げる体は、振りの間に大きくは回らない。腹の下にいる人を追って、独楽のように回らない
		local _, _, cur = where(m)
		local w = dist < m.def.under and 0.1 or a.breath and 0.9 or 0.5
		p.yaw1 = cur + math.clamp(Rules.wrap(yaw - cur), -w, w)
	end
	if a.isle and r then -- 鵺の虎：湯に触れない。狙う人にいちばん近い畳を選んで、そこへ跳ぶ
		local tx, ty = -r.Position.X / M, r.Position.Z / M
		local bx, by, bd
		for _, q in (Stage.path :: any).shima or {} do
			local w, h = math.max(q[3] / 2 - 0.5, 0), math.max(q[4] / 2 - 0.5, 0)
			local ix, iy = math.clamp(tx, q[1] - w, q[1] + w), math.clamp(ty, q[2] - h, q[2] + h)
			local kx, ky = keep(m, ix, iy)
			local far = (ix - tx) ^ 2 + (iy - ty) ^ 2
			if (kx - ix) ^ 2 + (ky - iy) ^ 2 < 0.04 and (not bd or far < bd) then bx, by, bd = ix, iy, far end
		end
		if bx then
			local x, z = where(m)
			local vx, vz = -bx * M - x, by * M - z
			dist = math.sqrt(vx * vx + vz * vz) / M + (bd < 1 and 0 or a.leap)
			if dist > a.leap + 0.6 then p.yaw1 = Rules.yawTo(vx, vz) end
		end
	end
	p.attack, p.yaw1, p.lock, p.s = i, p.yaw1 or yaw, a.lock, s
	if a.v then
		p.v, p.delay, p.dur = a.v, a.delay / s, a.dur / s
		if a.leap then -- ちょうど届く所へ跳ぶ。戦う場所の外へは出ない
			local far = r and math.max(dist - a.leap, 0) or 0
			local x, z = where(m)
			local dx, dz = Rules.dir(p.yaw1)
			while far > 0.3 do
				local gx, gy = -(x + dx * far * M) / M, (z + dz * far * M) / M
				local kx, ky = keep(m, gx, gy)
				if (kx - gx) ^ 2 + (ky - gy) ^ 2 < 0.36 then break end
				far -= 0.4
			end
			p.v = math.max(far, 0) / p.dur
		end
	end
	if r then p.tx, p.tz = r.Position.X, r.Position.Z end
	start(m, a.clip, p)
	Mobs.recent[m.plan.id] = { plan = m.plan, def = a, mob = m }
	local id = m.plan.id
	task.delay(6, function() Mobs.recent[id] = nil end)
	if a.call then
		task.delay(1.6 / s, function() -- 経の紙を、呼び起こす
			if m.dead or m.plan.id ~= id or Mobs.count >= 5 then return end
			local x, z = where(m)
			local b = rng:NextNumber(0, 6.28)
			local cx, cy = Rules.keep(Stage.path, -x / M + math.sin(b) * 1.6, z / M + math.cos(b) * 1.6, 0.7)
			cast("mob", Stage.at(cx, cy), "katashiro")
			Mobs.spawn("katashiro", cx, cy)
		end)
	end
	local ok = wait(m, a.stop / s)
	m.attacking = false
	return ok
end
local function post(m: any, v: number)
	m.post = math.clamp(m.post + v, 0, F.posture)
	m.o:SetAttribute("Post", math.floor(m.post))
end

---------------------------------------------------------------- 大獅子：見上げる体。向き直りは足を運び、走る先に場の余地があるかを見てから走る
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
-- 背に人が乗っている：しばらくすると気づき、頭を振り回して落とす。climb のある相手なら、どれでも使える
local function shed(m: any): boolean
	local c = m.def.climb
	if not c or m.plan.clip == "kneel" then return false end
	local head, back = nil :: number?, nil :: number?
	for _, w in Mobs.perch do
		if w.id ~= m.uid then continue end
		if w.on == "head" then head = math.min(head or w.t, w.t) end
		if w.on ~= "leg" then back = math.min(back or w.up, w.up) end
	end
	if not (head and clock() - head > c.patience / (m.rage and 1.35 or 1) or back and clock() - back > c.linger) then return false end
	for i, a in m.def.attacks do
		if a.clip == c.shake then
			local _, _, cur = where(m)
			attack(m, i, { yaw1 = cur })
			m.nextA = clock() + rng:NextNumber(0.8, 1.4) * Mobs.level.pace
			return true
		end
	end
	return false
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
	if dist < d.under then -- 腹の下：向き直らずに踏み鳴らし、長く居座られたら、前へ抜けて間合いを取り直す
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
	if off > 2.0 and dist > d.under and dist < 12 and clock() > m.nextA and clock() > (m.spinAt or 0) and rng:NextNumber() < 0.5 then -- 後ろへ回り込まれたら、体ごと回って払う
		for i, a in d.attacks do if a.back then attack(m, i); m.spinAt = clock() + 16; m.nextA = clock() + rng:NextNumber(0.9, 1.7) * Mobs.level.pace; return true end end
	end
	if turn(m, yaw, dist < 8.5) then return true end
	if clock() < m.nextA then return false end
	m.breathAt = m.breathAt or clock() + C.foe.shishi.first
	local _, away = nearest(m, true)
	if clock() > m.breathAt and away > 14 then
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
---------------------------------------------------------------- 大天狗：宙へ昇り、風を撒いて、降ってくる
local function sky(m: any)
	m.air = clock() + 0.35
	m.up = true
	m.o:SetAttribute("Air", true)
	start(m, "rise")
	local ok = wait(m, 1.4)
	local r = m.def.area
	for round = 1, 2 do
		if not ok then break end
		-- 広場の縁に沿って、大きく回る
		local x, z = where(m)
		local a = math.atan2(z / M - r[2], -x / M - r[1]) + (round == 1 and 1.9 or -1.7)
		local gx, gy = r[1] + math.cos(a) * 8.6, r[2] + math.sin(a) * 8.6
		local dx, dz = -gx * M - x, gy * M - z
		local far = math.sqrt(dx * dx + dz * dz) / M
		start(m, "fly", { yaw1 = Rules.yawTo(dx, dz), lock = 0.4, v = 8.5, dur = far / 8.5 })
		ok = wait(m, far / 8.5)
		if not ok then break end
		local _, _, yaw = nearest(m)
		start(m, "fly", { yaw1 = yaw, lock = 0.45 })
		ok = wait(m, 0.6)
		if ok then ok = attack(m, 4) end
		if ok then local _, _, y = nearest(m); start(m, "fly", { yaw1 = y, lock = 0.5 }); ok = wait(m, round == 1 and 2.6 or 1.5) end
	end
	if ok then
		m.diving = true
		attack(m, 3) -- 鐘が鳴らなければ、自分から降ってくる
		m.diving = false
	end
	m.up, m.air = false, 0
	m.o:SetAttribute("Air", false)
	m.landed = clock()
end
-- 鐘が答えた：宙から落ちて、長く隙ができる。鐘は三度で割れる。返り値：効いたか
function Mobs.bell(): boolean
	for _, m in Mobs.live do
		if m.kind == "tengu" and m.up and not m.diving and not m.over then
			m.bells = (m.bells or 0) + 1
			m.cut += 1
			m.up, m.air, m.attacking = false, 0, false
			m.o:SetAttribute("Air", false)
			m.react = { "fall", F.tengu.fall, 1 }
			m.open = clock() + F.tengu.fall
			m.landed = clock() + F.tengu.fall
			post(m, -F.posture)
			if m.bells >= F.tengu.bells then m.rage = true; m.o:SetAttribute("Rage", true) end
			return true
		end
	end
	return false
end

---------------------------------------------------------------- 牛鬼：井戸の壁を駆け、上から毒を落とす
local function wall(m: any)
	local r, w = m.def.area, F.ushioni
	local x, z = where(m)
	local a = math.atan2(z / M - r[2], -x / M - r[1])
	-- 壁まで走る
	local gx, gy = r[1] + math.cos(a) * (r[3] - 0.2), r[2] + math.sin(a) * (r[3] - 0.2)
	local dx, dz = -gx * M - x, gy * M - z
	local far = math.sqrt(dx * dx + dz * dz) / M
	if far > 0.6 then
		start(m, "run", { yaw1 = Rules.yawTo(dx, dz), lock = 0.3, v = 7.5, dur = far / 7.5, s = 1.0 })
		if not wait(m, far / 7.5) then return end
	end
	m.up, m.air = true, clock()
	m.o:SetAttribute("Air", true)
	local ok, turn = true, rng:NextNumber() < 0.5 and 1 or -1
	local t0 = clock()
	while ok and clock() - t0 < w.wall do
		start(m, "run", { wall = { r[1], r[2], w.r, a, turn * w.v / w.r, w.h }, s = 0.85, yaw1 = 0, yaw0 = 0, dir = turn })
		local sec = rng:NextNumber(3.2, 4.6)
		ok = wait(m, sec)
		a += turn * w.v / w.r * (clock() - m.plan.t0)
		if ok then ok = attack(m, 4, { wall = { r[1], r[2], w.r, a, 0, w.h }, yaw1 = 0, yaw0 = 0, dir = 0 }) end
		if rng:NextNumber() < 0.4 then turn = -turn end
	end
	if ok then -- 鈴が鳴らなければ、自分から跳び下りる
		m.up, m.air = false, clock() + 1.0
		m.o:SetAttribute("Air", false)
		attack(m, 5)
	end
	m.up, m.air = false, 0
	m.o:SetAttribute("Air", false)
	m.landed = clock()
end
-- 鈴の音で、壁から落ちる。返り値：効いたか
function Mobs.drop(): boolean
	for _, m in Mobs.live do
		if m.kind == "ushioni" and m.up and not m.over then
			local x, z = where(m)
			local ax, ay = keep(m, -x / M, z / M)
			m.plan = { clip = "idle", t0 = clock(), x = -ax * M, z = ay * M, yaw0 = 0, yaw1 = 0, lock = 0, s = 1, id = 0 }
			m.plan.yaw0 = Rules.yawTo(-m.def.area[1] * M - m.plan.x, m.def.area[2] * M - m.plan.z)
			m.plan.yaw1 = m.plan.yaw0
			m.cut += 1
			m.up, m.air, m.attacking = false, 0, false
			m.o:SetAttribute("Air", false)
			m.react = { "fall", F.ushioni.fall, 1 }
			m.open = clock() + F.ushioni.fall
			m.landed = clock() + F.ushioni.fall
			post(m, -F.posture)
			return true
		end
	end
	return false
end

---------------------------------------------------------------- 土蜘蛛：地にもぐり、足元から突き上げる
local function dig(m: any)
	start(m, "dig")
	if not wait(m, 1.0) then return end
	m.up = true
	m.o:SetAttribute("Air", true)
	local ok = wait(m, 0.8)
	local t0 = clock()
	while ok and clock() - t0 < F.tsuchigumo.under do -- 盛り上がる土が、追ってくる
		local r, d, yaw = nearest(m)
		if r and d < 0.8 then break end
		local x, z = where(m)
		local dx, dz = Rules.dir(yaw)
		local far = math.min(d, F.tsuchigumo.v * 0.35)
		local kx, ky = keep(m, -(x + dx * far * M) / M, (z + dz * far * M) / M)
		local gx, gz = -kx * M - x, ky * M - z
		local go = math.sqrt(gx * gx + gz * gz) / M
		start(m, "erupt", { yaw1 = go > 0.1 and Rules.yawTo(gx, gz) or yaw, yaw0 = go > 0.1 and Rules.yawTo(gx, gz) or yaw, s = 0.001, v = go / 0.35, dur = 0.35 })
		ok = wait(m, 0.35)
	end
	if ok then start(m, "erupt", { s = 0.001 }); ok = wait(m, 0.55) end -- 土が静まる。ここで避ける
	if ok then
		task.delay(0.35, function() m.up = false; m.o:SetAttribute("Air", false) end)
		m.open = clock() + 3.4 -- 這い出たばかりで、甲が開いている
		if attack(m, 4) then start(m, "idle"); wait(m, 1.3) end
	end
	m.up = false
	m.o:SetAttribute("Air", false)
	m.landed = clock()
end
---------------------------------------------------------------- 絡新婦：天井へ昇り、二つの影を連れて降りる
local function fakes(m: any, burst: boolean)
	for _, q in m.kage or {} do
		if not q.dead then
			q.dead = true
			q.cut += 1
			Mobs.live[q.uid] = nil
			Mobs.count -= 1
			local x, z = where(q)
			if q.def.still then start(q, "die"); task.delay(0.78, function() q.o:Destroy() end) continue end -- 空の茶釜：蓋が跳ねて、煙になる
			cast("thread", Vector3.new(x, Stage.y(z), z), burst)
			q.o:Destroy()
		end
	end
	m.kage = nil
end
local function trick(m: any)
	start(m, "climb")
	if not wait(m, 0.6) then return end
	m.up = true
	m.o:SetAttribute("Air", true)
	wait(m, 1.9)
	if m.dead or m.over then return end
	local r = m.def.area
	local a0 = rng:NextNumber(0, 6.28)
	local list = {}
	for i = 1, 3 do local a = a0 + i * 2.094; list[i] = { r[1] + math.cos(a) * 6.4, r[2] + math.sin(a) * 6.4 } end
	m.kage = {}
	local function face(q: { number }): number return Rules.yawTo(-(r[1] - q[1]), r[2] - q[2]) end
	for i = 2, 3 do
		local q = Mobs.spawn("kage", list[i][1], list[i][2], face(list[i]))
		q.owner = m
		table.insert(m.kage, q)
	end
	m.plan = { clip = "idle", t0 = clock(), x = -list[1][1] * M, z = list[1][2] * M, yaw0 = face(list[1]), yaw1 = face(list[1]), lock = 0, s = 1, id = 0 }
	cast("kage")
	m.trick = clock() + F.jorogumo.sec
	task.delay(0.5, function() m.up = false; m.o:SetAttribute("Air", false) end)
	attack(m, 4)
	m.landed = clock()
end
-- 本物を斬った：影が弾け、長く隙ができる
local function reveal(m: any)
	m.trick = nil
	fakes(m, true)
	m.cut += 1
	m.attacking = false
	local fall = (F :: any)[m.kind].fall
	m.react = { "kneel", fall, m.kind == "bakedanuki" and 1 or 0.62 }
	m.open = clock() + fall
	m.landed = clock() + fall
	post(m, -F.posture)
	cast("real", m.uid)
end
---------------------------------------------------------------- 化け狸：煙の後に、同じ茶釜が三つ。本物だけ、蓋から湯気が出ない
local function kama(m: any)
	start(m, "bake")
	if not wait(m, 0.7) then return end
	m.up = true
	m.o:SetAttribute("Air", true)
	if not wait(m, 0.7) then m.up = false; m.o:SetAttribute("Air", false) return end
	local r = m.def.area
	local a0, list = rng:NextNumber(0, 6.28), {}
	for i = 1, 3 do local a = a0 + i * 2.094; list[i] = { r[1] + math.cos(a) * 3.6, r[2] + math.sin(a) * 3.6 } end
	m.kage = {}
	for i = 2, 3 do
		local q = Mobs.spawn("kama", list[i][1], list[i][2], 0)
		q.owner = m
		q.o:SetAttribute("Yuge", true)
		table.insert(m.kage, q)
	end
	m.plan = { clip = "kama", t0 = clock(), x = -list[1][1] * M, z = list[1][2] * M, yaw0 = 0, yaw1 = 0, lock = 0, s = 1, id = 0 }
	start(m, "kama")
	m.up = false
	m.o:SetAttribute("Air", false)
	m.trick = clock() + F.bakedanuki.sec
	cast("k8_kama", m.uid)
	wait(m, F.bakedanuki.sec)
	if m.dead or m.over then return end
	if m.trick then m.trick = nil; fakes(m, false); attack(m, m.def.boo) end -- 見つけられなかった：腹を打って、おどかす
	m.landed = clock()
end
---------------------------------------------------------------- 陽子編二章
-- 跳び箱：段を二つ、両脇へ飛ばす。残った段が二つとも斬られる前に、積み直して落ちてくる
local function nage(m: any)
	attack(m, m.def.nage)
	if m.dead then return end
	local x, z, yaw = where(m)
	m.kage = {}
	for i = -1, 1, 2 do
		local dx, dz = Rules.dir(yaw + i * rng:NextNumber(1.0, 1.6))
		local cx, cy = keep(m, -(x + dx * 3.2 * M) / M, (z + dz * 3.2 * M) / M)
		local q = Mobs.spawn("danhen", cx, cy, yaw + i)
		q.owner = m
		q.o:SetAttribute("Dan", i < 0 and 3 or 4)
		table.insert(m.kage, q)
	end
	m.o:SetAttribute("Dan", 2)
	m.tsumi = clock() + F.tobibako.sec / Mobs.level.speed
	m.o:SetAttribute("Tsumi", m.tsumi)
	cast("y2_dan", m.uid)
end
local function tsumu(m: any) -- 積み直す。残っていた段の数だけ、高くなる
	local left = #(m.kage or {})
	m.tsumi = nil
	fakes(m, false)
	m.o:SetAttribute("Dan", 0)
	m.o:SetAttribute("Tsumi", 0)
	m.landed = clock()
	if left > 0 then cast("y2_tsumu", m.uid, left); attack(m, m.def.boo[3 - left]) end
	m.landed = clock()
end
local function kuzure(m: any) -- 二つとも斬られた：崩れて、長く隙ができる
	m.tsumi = nil
	m.cut += 1
	m.attacking = false
	m.react = { "kneel", F.tobibako.fall, 3.0 / F.tobibako.fall }
	m.open = clock() + F.tobibako.fall
	m.landed = clock() + F.tobibako.fall
	m.nextA = clock() + F.tobibako.fall + 0.4
	m.o:SetAttribute("Tsumi", 0)
	task.delay(F.tobibako.fall - 0.4, function() if not m.dead then m.o:SetAttribute("Dan", 0) end end)
	cast("y2_kuzure", m.uid)
end
-- 段数え：頭から尾へ、一段ずつ光らせて数える。途中で光った段を斬られなければ、十三で体ごと打つ
local function kazoe(m: any)
	local r, _, yaw = nearest(m)
	local s = (m.rage and F.dankazoe.fast or F.dankazoe.pace) * Mobs.level.speed ^ 0.5
	m.o:SetAttribute("Uso", m.rage == true)
	start(m, "kazoe", { yaw1 = r and yaw or nil, lock = 0.4, s = s })
	local id = m.plan.id
	local ok = wait(m, Dan13.OVER / s)
	if m.dead or m.over or m.plan.id ~= id or not ok then m.landed = math.max(m.landed, clock()) return end
	attack(m, m.def.jusan)
	m.landed = clock()
end
-- いま光っている段を斬った。返り値：効いたか
function Mobs.tomeru(m: any): boolean
	if m.kind ~= "dankazoe" or m.over or m.dead or m.react or m.plan.clip ~= "kazoe" then return false end
	local _, _, _, e = where(m)
	local n = Dan13.lit(e - 0.10) -- 一太刀が届くまでの、遅れの分
	if n == 0 then return false end
	m.cut += 1
	m.attacking = false
	local fall = F.dankazoe.fall
	m.react = { "kneel", fall, 3.8 / fall }
	m.open = clock() + fall
	m.landed = clock() + fall
	m.nextA = clock() + fall + 0.4
	post(m, -F.posture)
	cast("y2_tomaru", m.uid, n)
	return true
end
-- 上履き：左右が続けて祓われると揃う。残りの仲間が、一瞬止まる
local function soroi(m: any)
	local was = (Mobs :: any).ashi
	local mine = m.o:GetAttribute("Ashi")
	if not was or was[1] == mine or clock() - was[2] > 6 then (Mobs :: any).ashi = { mine, clock() } return end
	(Mobs :: any).ashi = nil
	local x, z = where(m)
	cast("y2_soroi", Vector3.new(x, Stage.y(z), z))
	for _, q in Mobs.live do if q ~= m and not q.def.boss and not q.def.still then Mobs.kneel(q) end end
end
-- 陽子編三章。音符の虫の列：先頭だけが考え、後ろは前の虫に付いて走る
local function tsuzuku(m: any): boolean -- 返り値：付いて行く間は true
	local h = m.lead
	if not h then return false end
	if h.dead or h.over then m.lead = nil; m.o:SetAttribute("Lead", nil) return false end
	local x, z = where(m)
	local hx, hz, hy = where(h)
	local dx, dz = Rules.dir(hy)
	local gx, gz = hx - dx * m.def.retsu * M, hz - dz * m.def.retsu * M
	local d = math.sqrt((gx - x) ^ 2 + (gz - z) ^ 2) / M
	if d < 0.30 then start(m, "idle", { yaw1 = Rules.yawTo(hx - x, hz - z), lock = 0.15 }); wait(m, 0.22) return true end
	local v = math.min(d / 0.34, m.def.v * 1.9)
	start(m, m.def.move, { yaw1 = Rules.yawTo(gx - x, gz - z), lock = 0.12, v = v, dur = 0.34, s = math.clamp(v / 1.7, 0.8, 2.4) })
	wait(m, 0.30)
	return true
end
local function narabu(m: any) -- 続けて現れた虫は、一列につながる
	local p = (Mobs :: any).saki
	m.at = clock()
	if p and not p.dead and p.kind == m.kind and m.at - p.at < 3 then m.lead = p; m.o:SetAttribute("Lead", p.uid) end
	;(Mobs :: any).saki = m
end
local function kireru(m: any) -- 一匹祓われた：すぐ後ろの虫から先が、つまずく。つながった曲の真ん中なら、二つに分かれて怒る
	local back: any = nil
	for _, q in Mobs.live do if q ~= m and q.lead == m then back = q end end
	if not back then return end
	back.lead = nil
	back.o:SetAttribute("Lead", nil)
	local x, z = where(m)
	local p = Vector3.new(x, Stage.y(z), z)
	if m.def.kusari and m.lead and not m.lead.dead then
		local top = m.lead
		while top.lead do top = top.lead end
		for _, q in { top, back } do q.rage = true; q.o:SetAttribute("Rage", true); q.nextA = math.min(q.nextA, clock() + 0.6) end
		cast("y3_futatsu", p)
		return
	end
	cast("y3_tsumazuku", p)
	if m.def.kusari then Mobs.kneel(back) return end
	local q: any = back
	while q do -- 列の終わりまで、将棋倒しになる
		Mobs.kneel(q)
		local nx: any = nil
		for _, w in Mobs.live do if w.lead == q then nx = w end end
		q = nx
	end
end
-- 骨女の打掛：翻すと、姿が消える。雪に残る足あとと、爪弾く音だけが、居場所を告げる
local function veil(m: any)
	start(m, "veil")
	if not wait(m, 1.4) then return end
	m.veil = clock() + F.honeonna.sec * (m.rage and 0.8 or 1)
	m.veiled = clock() + 0.5 -- 翻しているあいだの太刀では、まだ暴けない
	m.o:SetAttribute("Veil", true)
	cast("veil", m.uid)
	local turn = rng:NextNumber() < 0.5 and 1 or -1
	local r = m.def.area
	while m.veil and clock() < m.veil do -- 人のまわりを、大きく巡る
		if m.dead or m.over then return end
		local q, dist, yaw = nearest(m)
		if not q then break end
		local x, z = where(m)
		if math.sqrt((-x / M - r[1]) ^ 2 + (z / M - r[2]) ^ 2) > r[3] - 1.6 then yaw = Rules.yawTo(-r[1] * M - x, r[2] * M - z); turn = -turn else yaw += turn * (dist > 6.5 and 0.7 or dist < 4 and 2.0 or 1.45) end
		start(m, "walk", { yaw1 = yaw, lock = 0.3, v = F.honeonna.v, dur = 0.55, s = 1.25 })
		if not wait(m, 0.5) then return end
	end
	if not m.veil or m.dead or m.over then return end
	m.veil = nil -- 見つけられなかった：背後から、姿を現して斬る
	m.o:SetAttribute("Veil", false)
	cast("ambush", m.uid)
	attack(m, 5)
	m.landed = clock()
end
-- 見えない相手を斬った：打掛が裂け、長く隙ができる
local function unveil(m: any)
	m.veil = nil
	m.o:SetAttribute("Veil", false)
	m.cut += 1
	m.attacking = false
	m.react = { "kneel", F.honeonna.fall, 0.62 }
	m.open = clock() + F.honeonna.fall
	m.landed = clock() + F.honeonna.fall
	post(m, -F.posture)
	cast("bare", m.uid)
end
-- がしゃどくろの闇：吠え声で、穴の灯りが、みな消える。動いた者の所へ、骨の手が落ちる。誰も動かなければ、骨は、手探りのまま崩れる
local function hush(m: any)
	local f = F.gashadokuro
	start(m, "roar")
	if not wait(m, 2.0) then return end
	holder:SetAttribute("Hush", clock() + f.warn + f.sec)
	cast("k6_hush", m.uid)
	if not wait(m, 0.5) then holder:SetAttribute("Hush", 0) return end
	start(m, "idle")
	local was: { [BasePart]: Vector3 } = {}
	local go, over = clock() + f.warn - 0.5, clock() + f.warn - 0.5 + f.sec
	local ok = true
	while clock() < over and ok do
		if m.dead or m.over then holder:SetAttribute("Hush", 0) return end
		if m.react or m.cut ~= m.quiet then ok = false; break end
		if clock() > go then
			for _, t in targets() do
				local p = was[t]
				if not p then was[t] = t.Position elseif ((t.Position - p) * Vector3.new(1, 0, 1)).Magnitude > f.move * M then ok = false; break end
			end
		end
		task.wait(0.05)
	end
	holder:SetAttribute("Hush", 0)
	m.landed = clock()
	if m.dead or m.over then return end
	if not ok then
		cast("k6_moved", m.uid)
		if not m.react then attack(m, 5) end
		return
	end
	m.cut += 1
	m.attacking = false
	m.react = { "kneel", f.fall, 0.70 }
	m.open = clock() + f.fall
	m.landed = clock() + f.fall
	post(m, -F.posture)
	cast("k6_still", m.uid)
end
-- 弟子の人形を、天井から下ろす
local function puppet(m: any)
	start(m, "puppet")
	if not wait(m, 1.6) then return end
	local r = m.def.area
	for i = -1, 1, 2 do
		local x, z = where(m)
		local cx, cy = keep(m, -x / M + i * 3.4, z / M + (r[2] - z / M) * 0.4)
		cast("mob", Stage.at(cx, cy), "ningyo")
		Mobs.spawn("ningyo", cx, cy)
	end
	m.called = clock()
	wait(m, 1.4)
end
-- 人形：一度目は、糸が切れたように崩れる。倒れている所をもう一度斬ると、糸ごと断てる
local function sleep(m: any)
	start(m, "fall", { hold = { 0.98, 60 } })
	if not wait(m, 4.6) then return end
	m.down = nil
	m.o:SetAttribute("Down", false)
	m.hp = math.floor(m.max * 0.5)
	m.o:SetAttribute("HP", m.hp)
	start(m, "revive")
	wait(m, 1.8)
end

local function brain(m: any)
	local d = m.def
	if d.still then start(m, d.still) return end -- 偽の茶釜。斬られるまで、座っているだけ
	if d.fake then
		local o = C.mobs.jorogumo.attacks[4]
		start(m, "drop", { yaw1 = m.plan.yaw1 })
		wait(m, o.stop)
	end
	if d.fake then
	elseif d.born then start(m, d.born); wait(m, d.bornSec or 2.0) else start(m, "idle"); wait(m, rng:NextNumber(0.3, 1.0)) end
	m.landed = clock()
	while not m.dead and not m.over do
		if m.burst then
			attack(m, 2)
			m.burst = nil
			if m.owner and m.owner.kage then
				local i = table.find(m.owner.kage, m)
				if i then table.remove(m.owner.kage, i) end
			end
			fakes({ kage = { m } }, true)
			return
		end
		if m.down then sleep(m) continue end
		if m.react then
			local r = m.react
			m.react = nil
			start(m, r[1], { yaw1 = r.yaw or m.plan.yaw1, s = r[3], v = r.v, dur = r.dur, lock = r.lock or r.v and 0.12 or nil })
			wait(m, r[2])
			continue
		end
		local r, dist, yaw = nearest(m)
		if not r or dist > (d.sight or 22) then
			if m.plan.clip ~= "idle" then start(m, "idle") end
			wait(m, 0.4)
			continue
		end
		if m.lead and tsuzuku(m) then continue end
		if shed(m) then continue end
		if d.giant and giant(m, dist, yaw) then continue end
		if m.kind == "tengu" and (m.bells or 0) < F.tengu.bells and m.hp < m.max * 0.9 and clock() - m.landed > F.tengu.land then sky(m) continue end
		if m.kind == "ushioni" and not (Mobs :: any).flat and m.hp < m.max * 0.9 and clock() - m.landed > F.ushioni.floor then wall(m) continue end
		if m.kind == "tsuchigumo" and m.hp < m.max * 0.86 and clock() - m.landed > F.tsuchigumo.every then dig(m) continue end
		if m.kind == "jorogumo" then
			if m.trick and clock() > m.trick then m.trick = nil; fakes(m, false); m.landed = clock() end
			if not m.trick and m.hp < m.max * 0.8 and clock() - m.landed > F.jorogumo.every * (m.kaged and 1 or 0.3) then m.kaged = true; trick(m) continue end
			if not m.trick and m.hp < m.max * 0.5 and Mobs.count == 1 and clock() - (m.called or -99) > 30 then puppet(m) continue end
		end
		if d.nage then
			if m.tsumi and clock() > m.tsumi then tsumu(m) continue end
			if not m.tsumi and m.hp < m.max * 0.92 and clock() - m.landed > F.tobibako.every * (m.hid and 1 or 0.2) then m.hid = true; nage(m) continue end
		end
		if d.jusan then
			if not m.rage and m.hp < m.max * 0.5 then m.rage = true; m.o:SetAttribute("Rage", true); cast("y2_uso", m.uid) end -- 半分で、数を飛ばし始める
			if m.hp < m.max * 0.95 and clock() - m.landed > F.dankazoe.every * (m.hid and (m.rage and 0.75 or 1) or 0.25) then m.hid = true; kazoe(m) continue end
		end
		if m.kind == "honeonna" and m.hp < m.max * 0.85 and clock() - m.landed > F.honeonna.every * (m.hid and 1 or 0.3) then m.hid = true; veil(m) continue end
		if m.kind == "gashadokuro" and m.hp < m.max * 0.85 and clock() - m.landed > F.gashadokuro.every * (m.hid and 1 or 0.3) then m.hid = true; m.quiet = m.cut; hush(m) continue end
		if m.kind == "bakedanuki" then
			if not m.half and m.hp < m.max * 0.5 then -- 銭丸の声に、一度だけ化けそこなう
				m.half = true
				cast("k8_zeni", m.uid)
				m.react = { "kneel", F.bakedanuki.fall, 1 }
				m.open = clock() + F.bakedanuki.fall
				m.landed = clock() + F.bakedanuki.fall
				continue
			end
			if m.hp < m.max * 0.85 and clock() - m.landed > F.bakedanuki.every * (m.hid and 1 or 0.3) then m.hid = true; kama(m) continue end
		end
		local can, sum = {}, 0
		if clock() > m.nextA and not (Mobs :: any).nagi and busy(m) < math.max(1, math.min(2, #targets() - 1)) + Mobs.level.crowd then
			for i, a in d.attacks do if a.w > 0 and i ~= m.lastI and dist >= (m.keiko and 0 or a.range[1]) and dist <= a.range[2] and (not a.room or room(m, a.room, yaw)) and Mobs.may(m, a) then sum += a.w; table.insert(can, { i, sum }) end end
		end
		if #can > 0 then
			local roll = rng:NextNumber(0, sum)
			for _, q in can do if roll <= q[2] then if d.giant then m.lastI = q[1] end; if m.cry and not d.attacks[q[1]].soul then m.cry = nil end; attack(m, q[1]); break end end
			m.nextA = clock() + rng:NextNumber(1.3, 2.6) * Mobs.level.pace * (m.rage and 0.35 or d.big and 0.6 or 1)
		elseif d.guard and dist < 3 and rng:NextNumber() < 0.5 then
			start(m, "guard", { yaw1 = yaw, lock = 0.25 })
			m.shield = clock() + 1.35
			wait(m, 1.6)
			m.shield = 0
		elseif dist > d.near + 0.3 then
			-- 固まらないように、少しずつ回り込む
			local off = dist > d.near + 1.5 and not d.big and math.sin(m.uid * 2.1) * 0.5 or 0
			local cs = (clip(m.kind, d.move).speed or d.v / (d.size or 1)) * (d.size or 1)
			start(m, d.move, { yaw1 = yaw + off, lock = d.big and 0.4 or 0.2, v = d.v, dur = math.min(0.55, (dist - d.near) / d.v), s = d.v / cs * (d.big and 1 or d.move == "hop" and 0.8 or d.v > 2 and 0.8 or 0.7) })
			wait(m, 0.45)
		else
			start(m, "idle", d.giant and {} or { yaw1 = yaw, lock = 0.3 })
			wait(m, rng:NextNumber(0.25, 0.5))
		end
	end
end
-- 八章：その動きを、いま使えるか。soul: 名を呼ばれて離れた人の動きは、二度と出ない／echo: 鏡は、見せられた技だけを返す／wet: 床が乾いている間は、滑れない
function Mobs.may(m: any, a: any): boolean
	if a.soul and (m.freed and m.freed[a.soul] or clock() < (m.cry or 0)) then return false end
	if a.echo and a.echo ~= (m.seen or "karui") then return false end
	if a.wet and clock() < ((Mobs :: any).dryTo or 0) then return false end
	return true
end
-- 鵺に、名を呼ぶ。grace: 動きが終わってから、間に合う秒。返り値："ok" 離れた・"miss" 違う・nil 鵺がいない
-- 点呼：呼ぶ・静まる・引き寄せる。その動きに移れたら true
function Mobs.yobu(clip: string, sec: number, open: boolean?): boolean
	for _, m in Mobs.live do
		if not m.def.yobu then continue end
		if m.over or m.dead or m.react or not open and m.plan.clip == "kneel" then return false end
		m.cut += 1
		m.attacking = false
		m.react = { clip, sec, 1 }
		m.nextA = clock() + sec + 0.4
		if open then m.open = clock() + sec; post(m, -F.posture) end
		return true
	end
	return false
end
function Mobs.call(name: string, grace: number): string?
	for _, m in Mobs.live do
		if not m.def.souls or m.over or m.dead then continue end
		m.freed = m.freed or {}
		if m.freed[name] or m.sign ~= name or clock() > (m.signTo or 0) + grace then return "miss" end
		m.freed[name] = true
		m.sign, m.signTo = nil, 0
		m.o:SetAttribute("Sign", 0)
		local n = 0
		for _ in m.freed do n += 1 end
		m.o:SetAttribute("Freed", n)
		m.o:SetAttribute("Gone", (n > 1 and (m.o:GetAttribute("Gone") .. ",") or "") .. name)
		m.hp = math.max(math.floor(m.hp - m.max * F.nue.cut), 1)
		if n >= 3 then m.hp = math.min(m.hp, math.floor(m.max * F.nue.rest)) end -- 三人が離れたら、残りはわずか
		m.cry = clock() + F.nue.fall + F.nue.cry -- 離れた後は、まず泣いて、両の拳を落とす
		m.o:SetAttribute("HP", m.hp)
		m.cut += 1
		m.attacking = false
		m.react = { "kneel", F.nue.fall, 0.7 }
		m.open = clock() + F.nue.fall
		m.nextA = clock() + F.nue.fall + 0.4
		post(m, -F.posture)
		return "ok"
	end
	return nil
end
function Mobs.spawn(kind: string, x: number, y: number, yaw: number?): any
	uid += 1
	local def = C.mobs[kind]
	local o = Instance.new("Folder")
	o.Name = "Mob"
	o:SetAttribute("Kind", kind)
	o:SetAttribute("Uid", uid)
	local hp = math.floor(def.hp * (1 + (def.big and 0.7 or 0.5) * (math.max(1, #targets()) - 1)) * Mobs.level.hp)
	local m: any = { uid = uid, kind = kind, def = def, hp = hp, max = hp, o = o, cut = 0, dead = false, attacking = false, nextA = clock() + rng:NextNumber(0.5, 1.6), hurt = 0, shield = 0, post = 0, air = 0, plan = { clip = "idle", t0 = clock(), x = -x * M, z = y * M, yaw0 = yaw or rng:NextNumber(-3, 3), yaw1 = 0, lock = 0, s = 1, id = 0 } }
	m.crowd = math.max(1, #targets())
	if def.fell then m.need = def.fell.need * (1 + 0.55 * (m.crowd - 1)) * Mobs.level.hp end
	m.plan.yaw1 = m.plan.yaw0
	if def.ashi then (Mobs :: any).step = ((Mobs :: any).step or 0) + 1; o:SetAttribute("Ashi", (Mobs :: any).step % 2 == 0 and "R" or "L") end -- 左・右・左・右
	if def.crack and (Mobs :: any).soft then m.hp = math.floor(hp * (Mobs :: any).soft); (Mobs :: any).soft = nil; o:SetAttribute("Ware", true) end -- 八章：見抜かれた鏡は、割れて始まる
	o:SetAttribute("HP", m.hp)
	o:SetAttribute("Max", hp)
	start(m, "idle")
	Mobs.live[uid] = m
	Mobs.count += 1
	o.Parent = holder
	if def.retsu then narabu(m) end
	task.spawn(brain, m)
	return m
end
-- 返り値: 与えた傷, 防がれたか, 倒したか
function Mobs.damage(id: number, dmg: number, from: Vector3?, heavy: boolean?, press: number?, face: boolean?, ougi: boolean?): (number, boolean, boolean, string?)
	local m = Mobs.live[id]
	if not m or m.dead or m.over or m.up then return 0, false, false end
	local x, z, yaw, e = where(m)
	local a = m.plan.attack and m.def.attacks[m.plan.attack]
	if Mobs.light and not (Mobs.light :: any)(m) then return 0, true, false end -- 七章：灯台の光が当たっていない
	if a and a.high and e > a.high[1] and e < a.high[2] then return 0, false, false end -- 跳んでいる間は、届かない
	local blocked = false
	if from and clock() < m.shield then
		local dx, dz = Rules.dir(yaw)
		local v = Vector3.new(from.X - x, 0, from.Z - z)
		if v.Magnitude > 0.01 and (v.Unit.X * dx + v.Unit.Z * dz) > 0.2 then
			if heavy then m.shield = 0; m.react = { "broken", 2.2, 1 }; m.open = clock() + 2.2; m.cut += 1 else blocked = true; dmg = math.ceil(dmg * m.def.guard) end
		end
	end
	if m.def.still then -- 空の茶釜だった
		local o = m.owner
		if o and o.kage then local i = table.find(o.kage, m); if i then table.remove(o.kage, i) end end
		fakes({ kage = { m } }, true)
		if m.def.hen and o and not o.dead then -- 飛ばした段を、斬った
			cast("y2_kiru", m.uid, #(o.kage or {}))
			if #(o.kage or {}) == 0 and o.tsumi then o.kage = nil; kuzure(o) end
		end
		return 0, false, false
	end
	if m.def.fake then -- 影だった。糸が弾ける
		if not m.burst then m.burst = true; m.cut += 1; m.react = nil end
		return 0, false, false
	end
	if m.down then
		if clock() < m.down then return 0, false, false end
		dmg = math.max(dmg, m.hp)
	end
	if m.trick and not m.up then reveal(m) end
	if m.veil and clock() > m.veiled then unveil(m) end
	local fell = m.def.fell
	if fell and not face then -- 脚：傷は浅く、崩れが溜まる
		dmg = math.max(1, math.floor(dmg * fell.leg))
	end
	if fell and not face and m.hp > dmg then
		m.hp -= dmg
		m.o:SetAttribute("HP", m.hp)
		if m.plan.clip == "kneel" then return dmg, false, false, "leg" end
		if ougi or clock() < (m.steady or 0) then return dmg, false, false, "leg" end
		post(m, dmg / fell.leg / m.need * F.posture)
		if m.post >= F.posture then Mobs.kneel(m, from); return dmg, false, false, "fell" end
		return dmg, false, false, "leg"
	end
	local open = clock() < (m.open or 0) and (not fell or face)
	if open then dmg = math.floor(dmg * C.boss.weak) end
	if m.def.crack then -- 鏡：軽い技を返している隙に、溜め斬り
		local weak = a and a.echo == "karui" and heavy
		m.seen = ougi and "ougi" or heavy and "tame" or "karui"
		if weak and not open then m.hp -= dmg; if m.hp > 0 then m.o:SetAttribute("HP", m.hp); m.o:SetAttribute("Ware", true); cast("k8_hibi", m.uid); Mobs.kneel(m) return dmg, false, false end; m.hp += dmg end
	end
	if m.keiko then dmg = math.min(dmg, m.hp - 1) end -- 序章：稽古の相手は、教え終えるまで倒れない
	m.hp -= dmg
	if m.def.souls then -- 鵺：三人とも離れるまでは、倒れない
		local n = 0
		for _ in m.freed or {} do n += 1 end
		if n < 3 then m.hp = math.max(m.hp, math.ceil(m.max * F.nue.low)) end
	end
	m.o:SetAttribute("HP", math.max(0, m.hp))
	if m.hp <= 0 and m.def.boss then -- 大物は、膝をついて、祓われるのを待つ
		m.over = true
		if m.veil then m.veil = nil; m.o:SetAttribute("Veil", false) end
		if m.kage then fakes(m, false) end
		for _, q in Mobs.live do if q ~= m and not q.def.boss then q.hp = 0; Mobs.finish(q) end end -- 手下も、糸が切れる
		m.cut += 1
		m.attacking = false
		m.o:SetAttribute("Over", true)
		if fell and m.plan.clip == "kneel" then start(m, "kneel", { yaw1 = m.plan.yaw1, t0 = clock() - 1.6, from = 1.6, hold = { 1.6, 60 } }) -- もう倒れている。そのまま待つ
		else start(m, "kneel", { yaw1 = m.plan.yaw1, hold = { m.kind == "tengu" and 1.7 or 1.6, 60 } }) end
		if Mobs.beaten then (Mobs.beaten :: any)(m) end
		return dmg, false, false
	end
	if m.hp <= 0 and m.kind == "ningyo" and not m.down and not heavy then
		m.hp = 1
		m.down = clock() + 0.6 -- 同じ太刀の続きでは、断てない
		m.o:SetAttribute("Down", true)
		m.cut += 1
		m.attacking, m.react = false, nil
		cast("limp", m.uid)
		return dmg, false, false
	end
	if m.hp <= 0 then
		if m.kage then fakes(m, false) end
		m.dead = true
		m.cut += 1
		Mobs.live[id] = nil
		Mobs.count -= 1
		m.o:SetAttribute("Dead", true)
		if m.def.ashi then soroi(m) end
		if m.def.retsu then kireru(m) end
		start(m, "die", { yaw1 = m.plan.yaw1, s = m.def.big and 1 or 1.25 })
		task.delay(m.def.yield and 6.5 or m.def.big and 3.6 or 2.5, function() m.o:Destroy() end)
		return dmg, false, true
	end
	if m.def.boss then
		if not open and press and not fell then
			post(m, press)
			if m.post >= F.posture then Mobs.kneel(m) end
		end
	elseif not blocked and not m.react then
		m.hurt += dmg
		if m.hurt >= m.def.flinch and not m.keiko and not (m.attacking and (m.def.big or dmg < 55)) then -- 攻撃に入ったら、軽い太刀では止まらない（三太刀目・溜め斬り・見切りで止める）
			m.hurt = 0
			m.cut += 1
			m.attacking = false
			m.react = m.def.react and m.def.react.hit or m.kind == "karakasa" and { "idle", 0.35, 1 } or { "hit", 0.55, 1.2 }
			m.nextA = math.max(m.nextA, clock() + 0.25)
		end
	end
	return dmg, blocked, false
end
-- 体勢が崩れた：膝をつき、深く斬り込める
function Mobs.kneel(m: any, from: Vector3?)
	if m.dead or m.over or m.up or m.down or m.def.fell and (m.plan.clip == "kneel" or m.react) then return end
	local k = m.def.react and m.def.react.kneel or m.def.react and m.def.react.parry or { "hit", 1.6, 0.5 }
	m.cut += 1
	m.attacking = false
	m.react = k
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
	m.open = clock() + k[2] + 0.2
	m.nextA = clock() + k[2] + 0.5
	m.landed = (m.landed or 0) + k[2]
	if m.def.boss then post(m, -F.posture); cast("kneel", m.uid) end
	if m.def.fell then
		m.steady = clock() + k[2] + m.def.fell.rest
		m.o:SetAttribute("Felled", true)
		task.delay(m.def.fell.to, function() if not m.over then m.o:SetAttribute("Felled", false) end end)
	end
end
function Mobs.parried(m: any, ougi: boolean?)
	if m.dead or m.over then return end
	if m.up or m.down then return end
	local fell = m.def.fell
	if fell then -- 見切りと奥義は、崩れを大きく進める。奥義も、一度では倒しきれない事がある
		if m.plan.clip == "kneel" or m.react then return end
		if clock() > (m.steady or 0) then post(m, (ougi and fell.ougi or fell.parry) / m.crowd ^ 0.5) end
		if m.post >= F.posture then Mobs.kneel(m) return end
		if ougi then return end
	elseif m.def.boss then
		post(m, F.parry)
		if ougi or m.post >= F.posture then Mobs.kneel(m) return end
	end
	m.cut += 1
	m.attacking = false
	local k = m.def.react and m.def.react.parry
	local long = k and k[2] or m.def.big and 1.9 or m.kind == "karakasa" and 2.2 or 1.3
	m.react = k or { m.kind == "karakasa" and "broken" or "hit", long, m.kind == "karakasa" and 1 or m.def.big and 0.42 or 0.55 }
	m.open = clock() + long
	m.nextA = clock() + long + (m.def.boss and 0.25 or 0.6)
end
-- 突風に煽られて、後ろへ飛ばされる。大物は、よろめくだけ
function Mobs.blow(m: any, from: Vector3)
	if m.dead or m.over or m.up or m.down or m.def.boss or m.def.fake then return end
	if m.def.big then m.hurt = math.max(m.hurt, m.def.flinch * 0.6) return end
	local x, z = where(m)
	local yaw = Rules.yawTo(from.X - x, from.Z - z)
	local dx, dz = Rules.dir(yaw)
	local far = 2.4
	while far > 0.2 do -- 道の外へは出さない
		local gx, gy = -(x - dx * far * M) / M, (z - dz * far * M) / M
		local kx, ky = keep(m, gx, gy)
		if (kx - gx) ^ 2 + (ky - gy) ^ 2 < 0.04 then break end
		far -= 0.4
	end
	m.cut += 1
	m.attacking = false
	local k = m.kind == "karakasa" and { "broken", 1.8, 1 } or { "hit", 1.2, 0.6 }
	m.react = { k[1], k[2], k[3], yaw = yaw, v = -math.max(far, 0) / 0.34, dur = 0.34 } :: any
	m.open = clock() + k[2]
	m.nextA = clock() + k[2] + 0.5
end
-- 祓い終えた
function Mobs.finish(m: any)
	if m.dead then return end
	m.dead = true
	m.cut += 1
	Mobs.live[m.uid] = nil
	Mobs.count -= 1
	m.o:SetAttribute("Dead", true)
	start(m, "die", { yaw1 = m.plan.yaw1 })
	task.delay(4.6 + (m.def.rest or 0), function() m.o:Destroy() end)
end
function Mobs.tick(dt: number) -- 体勢は、攻めが途切れると戻る
	for _, m in Mobs.live do if m.def.boss and m.post > 0 and not m.over then post(m, -F.decay * dt * (m.def.fell and 0.35 or 1)) end end
end
function Mobs.around(p: Vector3, r: number): { any }
	local o = {}
	for _, m in Mobs.live do
		local x, z = where(m)
		if (Vector3.new(x - p.X, 0, z - p.Z)).Magnitude < (r + (m.def.reach or m.def.size and m.def.body * 0.7 or 0)) * M then table.insert(o, m) end
	end
	return o
end
function Mobs.near(p: Vector3): (any, number)
	local best, bd = nil, 1e9
	for _, m in Mobs.live do
		if m.over then continue end
		local x, z = where(m)
		local d = Vector3.new(x - p.X, 0, z - p.Z).Magnitude
		if d < bd then best, bd = m, d end
	end
	return best, bd
end
function Mobs.clear()
	for _, m in Mobs.live do m.dead = true; m.cut += 1; m.o:Destroy() end
	Mobs.live, Mobs.count, Mobs.perch = {}, 0, {}
	;(Mobs :: any).ashi, (Mobs :: any).step, (Mobs :: any).saki = nil, 0, nil
end
return Mobs
