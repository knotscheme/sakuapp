--!strict
-- 小さな敵の頭脳。動きの約束（Plan）を決めて配り、各画面は同じ式で位置を求める
local RS, Http = game:GetService("ReplicatedStorage"), game:GetService("HttpService")
local Shared = RS.Shared
local C, Rules, Path = require(Shared.Config), require(Shared.Rules), require(Shared.Path)
local M = C.M
local Mobs = { live = {} :: { [number]: any }, recent = {} :: { [number]: any }, count = 0 }
local rng = Random.new()
local clock = function() return workspace:GetServerTimeNow() end
local motion: { [string]: any } = {}
local function clip(kind: string, name: string): any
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
local function start(m: any, name: string, extra: any?)
	local x, z, yaw = where(m)
	local ax, ay = Rules.keep(Path, -x / M, z / M, 0.7)
	local p = extra or {}
	serial += 1
	p.id, p.clip, p.t0, p.x, p.z, p.yaw0, p.s, p.lock = serial, name, clock(), -ax * M, ay * M, yaw, p.s or 1, p.lock or 0
	p.yaw1 = p.yaw1 or yaw
	m.plan = p
	m.o:SetAttribute("Plan", Http:JSONEncode(p))
end
local function nearest(m: any): (BasePart?, number, number)
	local x, z = where(m)
	local best, bd, by = nil, 1e9, 0
	for _, r in targets() do
		local q = r.Position
		local d = math.sqrt((q.X - x) ^ 2 + (q.Z - z) ^ 2) / M
		if d < bd then best, bd, by = r, d, Rules.yawTo(q.X - x, q.Z - z) end
	end
	return best, bd, by
end
local function wait(m: any, sec: number): boolean -- 途中で斬られたら false
	local n, t = m.cut, clock() + sec
	while clock() < t do
		if m.dead or m.cut ~= n then return false end
		task.wait(0.05)
	end
	return not m.dead and m.cut == n
end
local function busy(m: any): number
	local n = 0
	for _, q in Mobs.live do if q ~= m and q.attacking then n += 1 end end
	return n
end
local function attack(m: any, a: any, i: number)
	local _, _, yaw = nearest(m)
	m.attacking = true
	start(m, a.clip, { attack = i, yaw1 = yaw, lock = a.lock, s = a.speed, v = a.v, delay = a.v and a.delay / a.speed or nil, dur = a.v and a.dur or nil })
	Mobs.recent[m.plan.id] = { plan = m.plan, def = a, mob = m }
	local id = m.plan.id
	task.delay(6, function() Mobs.recent[id] = nil end)
	wait(m, a.stop / a.speed)
	m.attacking = false
end
local function brain(m: any)
	local d = m.def
	start(m, "idle")
	wait(m, rng:NextNumber(0.3, 1.0))
	while not m.dead do
		if m.react then
			local r = m.react
			m.react = nil
			start(m, r[1], { yaw1 = m.plan.yaw1, s = r[3] })
			wait(m, r[2])
			continue
		end
		local r, dist, yaw = nearest(m)
		if not r or dist > 22 then
			if m.plan.clip ~= "idle" then start(m, "idle") end
			wait(m, 0.4)
			continue
		end
		local can, sum = {}, 0
		if clock() > m.nextA and busy(m) < math.max(1, math.min(2, #targets() - 1)) then
			for i, a in d.attacks do if dist >= a.range[1] and dist <= a.range[2] then sum += a.w; table.insert(can, { a, i, sum }) end end
		end
		if #can > 0 then
			local roll = rng:NextNumber(0, sum)
			for _, q in can do if roll <= q[3] then attack(m, q[1], q[2]); break end end
			m.nextA = clock() + rng:NextNumber(1.3, 2.6) * (d.big and 0.6 or 1)
		elseif d.guard and dist < 3 and rng:NextNumber() < 0.5 then
			start(m, "guard", { yaw1 = yaw, lock = 0.25 })
			m.shield = clock() + 1.35
			wait(m, 1.6)
			m.shield = 0
		elseif dist > d.near + 0.3 then
			-- 固まらないように、少しずつ回り込む
			local off = dist > d.near + 1.5 and math.sin(m.uid * 2.1) * 0.5 or 0
			start(m, d.move, { yaw1 = yaw + off, lock = 0.2, v = d.v, dur = math.min(0.55, (dist - d.near) / d.v), s = d.v / clip(m.kind, d.move).speed * (d.move == "hop" and 0.8 or d.v > 2 and 0.8 or 0.7) })
			wait(m, 0.45)
		else
			start(m, "idle", { yaw1 = yaw, lock = 0.3 })
			wait(m, rng:NextNumber(0.25, 0.5))
		end
	end
end
function Mobs.spawn(kind: string, x: number, y: number)
	uid += 1
	local def = C.mobs[kind]
	local o = Instance.new("Folder")
	o.Name = "Mob"
	o:SetAttribute("Kind", kind)
	o:SetAttribute("Uid", uid)
	local hp = math.floor(def.hp * (1 + 0.5 * (math.max(1, #targets()) - 1)))
	local m = { uid = uid, kind = kind, def = def, hp = hp, max = hp, o = o, cut = 0, dead = false, attacking = false, nextA = clock() + rng:NextNumber(0.5, 1.6), hurt = 0, shield = 0, plan = { clip = "idle", t0 = clock(), x = -x * M, z = y * M, yaw0 = rng:NextNumber(-3, 3), yaw1 = 0, lock = 0, s = 1, id = 0 } }
	m.plan.yaw1 = m.plan.yaw0
	o:SetAttribute("HP", hp)
	o:SetAttribute("Max", hp)
	start(m, "idle")
	Mobs.live[uid] = m
	Mobs.count += 1
	o.Parent = holder
	task.spawn(brain, m)
end
-- 返り値: 与えた傷, 防がれたか, 倒したか
function Mobs.damage(id: number, dmg: number, from: Vector3?, heavy: boolean?): (number, boolean, boolean)
	local m = Mobs.live[id]
	if not m or m.dead then return 0, false, false end
	local x, z, yaw = where(m)
	local blocked = false
	if from and clock() < m.shield then
		local dx, dz = Rules.dir(yaw)
		local v = Vector3.new(from.X - x, 0, from.Z - z)
		if v.Magnitude > 0.01 and (v.Unit.X * dx + v.Unit.Z * dz) > 0.2 then
			if heavy then m.shield = 0; m.react = { "broken", 2.2, 1 }; m.open = clock() + 2.2; m.cut += 1 else blocked = true; dmg = math.ceil(dmg * m.def.guard) end
		end
	end
	if clock() < (m.open or 0) then dmg = math.floor(dmg * C.boss.weak) end
	m.hp -= dmg
	m.o:SetAttribute("HP", math.max(0, m.hp))
	if m.hp <= 0 then
		m.dead = true
		m.cut += 1
		Mobs.live[id] = nil
		Mobs.count -= 1
		m.o:SetAttribute("Dead", true)
		start(m, "die", { yaw1 = m.plan.yaw1, s = m.def.big and 1 or 1.25 })
		task.delay(m.def.big and 3.6 or 2.5, function() m.o:Destroy() end)
		return dmg, false, true
	end
	if not blocked and not m.react then
		m.hurt += dmg
		if m.hurt >= m.def.flinch and not (m.attacking and (m.def.big or dmg < 55)) then -- 攻撃に入ったら、軽い太刀では止まらない（三太刀目・溜め斬り・見切りで止める）
			m.hurt = 0
			m.cut += 1
			m.attacking = false
			m.react = m.kind == "karakasa" and { "idle", 0.35, 1 } or { "hit", 0.55, 1.2 }
			m.nextA = math.max(m.nextA, clock() + 0.25)
		end
	end
	return dmg, blocked, false
end
function Mobs.parried(m: any)
	if m.dead then return end
	m.cut += 1
	m.attacking = false
	local long = m.def.big and 1.9 or m.kind == "karakasa" and 2.2 or 1.3
	m.react = { m.kind == "karakasa" and "broken" or "hit", long, m.kind == "karakasa" and 1 or m.def.big and 0.42 or 0.55 }
	m.open = clock() + long
	m.nextA = clock() + long + 0.6
end
function Mobs.around(p: Vector3, r: number): { any }
	local o = {}
	for _, m in Mobs.live do
		local x, z = where(m)
		if (Vector3.new(x - p.X, 0, z - p.Z)).Magnitude < r * M then table.insert(o, m) end
	end
	return o
end
function Mobs.near(p: Vector3): (any, number)
	local best, bd = nil, 1e9
	for _, m in Mobs.live do
		local x, z = where(m)
		local d = Vector3.new(x - p.X, 0, z - p.Z).Magnitude
		if d < bd then best, bd = m, d end
	end
	return best, bd
end
function Mobs.clear()
	for _, m in Mobs.live do m.dead = true; m.cut += 1; m.o:Destroy() end
	Mobs.live, Mobs.count = {}, 0
end
return Mobs
