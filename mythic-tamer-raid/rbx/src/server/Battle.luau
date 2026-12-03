-- 協力バトル（サーバーが全部決める）。いまは「始まりの緑風草原」ステージ1だけ。
-- 出撃した人から順に同じバトルに入る（途中参加もできる）。全員が街へ戻るとバトルは消える
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Monsters = require(Shared.Config.Monsters)
local Dungeons = require(Shared.Config.Dungeons)
local Bal = require(Shared.Config.Balance)
local F = require(Shared.Formulas)

local Battle = {}
Battle.onFinish = function(_plr: Player, _res) end
Battle.send = function(_plr: Player, _st) end

local MAP = { x0 = -740, x1 = 740, y0 = -480, y1 = 490 }
local rng = Random.new()
local B = nil -- いまのバトル

local function clampPos(x: number, y: number): (number, number)
	return math.clamp(x, MAP.x0, MAP.x1), math.clamp(y, MAP.y0, MAP.y1)
end

local function dist(a, b): number
	local dx, dy = a.x - b.x, a.y - b.y
	return math.sqrt(dx * dx + dy * dy)
end

local function moveTo(e, tx: number, ty: number, speed: number, dt: number, stop: number?)
	local dx, dy = tx - e.x, ty - e.y
	local m = math.sqrt(dx * dx + dy * dy)
	local s = stop or 0
	if m <= s + 0.5 then
		return true
	end
	local step = math.min(speed * dt, m - s)
	e.x += dx / m * step
	e.y += dy / m * step
	if math.abs(dx) > 2 then
		e.f = if dx < 0 then -1 else 1
	end
	e.x, e.y = clampPos(e.x, e.y)
	return false
end

local function fx(kind: string, x: number, y: number, a: any?, b: any?)
	table.insert(B.fx, { kind, math.floor(x), math.floor(y), a, b })
end

local function newBattle()
	local d = Dungeons[1]
	B = {
		d = d,
		diff = "Normal",
		stage = 1,
		t = Bal.timeLimit,
		wave = 0,
		players = {}, -- [Player] = { x, y, tx, ty, hp, mh, down, focus, dmg }
		mons = {}, -- 連れているモンスター
		en = {}, -- 敵
		queue = {},
		between = 1.5,
		nextId = 1,
		fx = {},
		over = false,
		clear = false,
		bossT = 0,
		acc = 0,
	}
end

local function centroid()
	local sx, sy, n = 0, 0, 0
	for _, p in B.players do
		sx += p.x
		sy += p.y
		n += 1
	end
	if n == 0 then
		return 0, 0
	end
	return sx / n, sy / n
end

local function spawnEnemy(id: string, hp: number, atk: number, boss: boolean?)
	local cx, cy = centroid()
	local a = rng:NextNumber() * math.pi * 2
	local r = if boss then 220 else rng:NextNumber(260, 330)
	local x, y = clampPos(cx + math.cos(a) * r, cy + math.sin(a) * r * 0.7)
	local e = { id = B.nextId, k = id, x = x, y = y, hp = hp, mh = hp, atk = atk, cd = rng:NextNumber() * 1.2, f = -1, boss = boss or nil, shiny = (not boss and rng:NextNumber() < 0.05) or nil }
	if e.shiny then
		e.hp *= 1.4
		e.mh = e.hp
	end
	B.nextId += 1
	table.insert(B.en, e)
	fx("spawn", x, y)
end

local function nextWave()
	B.wave += 1
	if B.wave <= #Bal.waves then
		local n = Bal.waves[B.wave]
		for _ = 1, n do
			local id = if rng:NextNumber() < 0.85 then B.d.mi[rng:NextInteger(1, 4)] else B.d.mi[5]
			table.insert(B.queue, { id = id, hp = Bal.enemyHp(B.wave), atk = Bal.enemyAtk(B.wave) })
		end
	else
		local np = 0
		for _ in B.players do
			np += 1
		end
		spawnEnemy(B.d.boss, Bal.bossHp(np), Bal.bossAtk, true)
		B.bossT = Bal.bossAoe.every
	end
	fx("wave", 0, 0, B.wave)
end

local function addMons(plr: Player, p, prof)
	local slot = 0
	for _, uid in prof.party do
		for _, m in prof.mons do
			if m.uid == uid and Monsters[m.id] then
				slot += 1
				local atk = Bal.monAtk(Monsters[m.id].atk or 30, m.lv or 1)
				local mh = 120 + atk * Bal.monHpPerAtk
				table.insert(B.mons, { id = B.nextId, k = m.id, o = plr, slot = slot, x = p.x - 30 * slot, y = p.y + 20, hp = mh, mh = mh, atk = atk, cd = 0, dead = 0, f = 1, shiny = m.shiny or nil })
				B.nextId += 1
			end
		end
	end
end

function Battle.join(plr: Player, prof)
	if not B or B.over then
		newBattle()
	end
	if B.players[plr] then
		return
	end
	local cx, cy = centroid()
	local mh = Bal.playerHp(prof.lv)
	local p = { x = cx + rng:NextInteger(-30, 30), y = cy + rng:NextInteger(-10, 10), hp = mh, mh = mh, down = 0, dmg = 0, name = plr.DisplayName }
	p.tx, p.ty = p.x, p.y
	B.players[plr] = p
	addMons(plr, p, prof)
end

function Battle.leave(plr: Player)
	if not B then
		return
	end
	B.players[plr] = nil
	for i = #B.mons, 1, -1 do
		if B.mons[i].o == plr then
			table.remove(B.mons, i)
		end
	end
	if next(B.players) == nil then
		B = nil
	end
end

function Battle.move(plr: Player, x: number, y: number)
	local p = B and B.players[plr]
	if p and not B.over then
		p.tx, p.ty = clampPos(x, y)
	end
end

function Battle.focus(plr: Player, id: number)
	local p = B and B.players[plr]
	if p then
		p.focus = id
	end
end

local function hit(src, tgt, base: number, toEnemy: boolean)
	local crit = toEnemy and rng:NextNumber() < Bal.critRate
	local dmg = math.floor(base * (if crit then Bal.critMul else 1) * rng:NextNumber(0.9, 1.1))
	tgt.hp -= dmg
	if toEnemy and src.o and B.players[src.o] then
		B.players[src.o].dmg += dmg
	end
	fx(if toEnemy then "dmg" else "hurt", tgt.x, tgt.y, dmg, crit or nil)
end

local function finish(clear: boolean)
	B.over = true
	B.clear = clear
	local prog = if clear then 1 else math.clamp((B.wave - 1) / 5, 0, 1)
	for plr, p in B.players do
		local eggs = {}
		if prog >= 0.6 then
			table.insert(eggs, F.rollEgg(rng, B.diff, B.stage, nil))
		end
		if clear then
			table.insert(eggs, F.rollEgg(rng, B.diff, B.stage, if B.diff == "Hard" then "gold" else "silver"))
		end
		Battle.onFinish(plr, {
			clear = clear,
			prog = prog,
			time = Bal.timeLimit - B.t,
			coins = Bal.coins(prog, clear),
			exp = Bal.exp(prog, clear),
			eggs = eggs,
			el = B.d.el,
			dmg = p.dmg,
			dname = B.d.n,
		})
	end
end

local function nearestEnemy(x: number, y: number, range: number)
	local best, bd = nil, range
	for _, e in B.en do
		local d = math.sqrt((e.x - x) ^ 2 + (e.y - y) ^ 2)
		if d < bd then
			best, bd = e, d
		end
	end
	return best
end

local function enemyById(id: number?)
	if not id then
		return nil
	end
	for _, e in B.en do
		if e.id == id then
			return e
		end
	end
	return nil
end

local function stepBattle(dt: number)
	if B.over then
		return
	end
	B.t -= dt
	if B.t <= 0 then
		B.t = 0
		finish(false)
		return
	end
	-- ウェーブ
	if B.wave == 0 then
		nextWave()
	end
	if #B.queue > 0 then
		B.spawnT = (B.spawnT or 0) - dt
		if B.spawnT <= 0 then
			local q = table.remove(B.queue, 1)
			spawnEnemy(q.id, q.hp, q.atk)
			B.spawnT = 0.35
		end
	elseif #B.en == 0 then
		if B.wave > #Bal.waves then
			finish(true)
			return
		end
		B.between -= dt
		if B.between <= 0 then
			B.between = 1.5
			nextWave()
		end
	end
	-- 主人公（攻撃はしない。動くだけ。倒れたら少しして起き上がる）
	local alive = 0
	for _, p in B.players do
		if p.down > 0 then
			p.down -= dt
			if p.down <= 0 then
				p.hp = p.mh * 0.5
				fx("revive", p.x, p.y)
			end
		else
			alive += 1
			moveTo(p, p.tx, p.ty, Bal.playerSpeed, dt)
		end
	end
	if alive == 0 and next(B.players) ~= nil then
		-- 全員倒れた：ここまでの報酬で終わる
		finish(false)
		return
	end
	-- 連れているモンスター
	for _, m in B.mons do
		local o = B.players[m.o]
		if not o then
			continue
		end
		if m.dead > 0 then
			m.dead -= dt
			if m.dead <= 0 then
				m.hp = m.mh
				m.x, m.y = o.x - 20, o.y + 10
			end
			continue
		end
		m.cd -= dt
		local tgt = enemyById(o.focus)
		if tgt and dist(tgt, o) > Bal.leash + 120 then
			tgt = nil
		end
		tgt = tgt or nearestEnemy(o.x, o.y, Bal.search)
		if tgt then
			if moveTo(m, tgt.x + (if m.x < tgt.x then -1 else 1) * Bal.monRange * 0.8, tgt.y + (m.slot - 2) * 10, Bal.monSpeed, dt, 4) or dist(m, tgt) <= Bal.monRange then
				m.f = if tgt.x < m.x then -1 else 1
				if m.cd <= 0 then
					m.cd = Bal.monCooldown
					hit(m, tgt, m.atk, true)
					fx("atk", m.x, m.y, m.id, tgt.id)
				end
			end
		else
			local ang = (m.slot - 2) * 0.9 + math.pi
			moveTo(m, o.x + math.cos(ang) * 42, o.y + math.sin(ang) * 18 + 6, Bal.monSpeed, dt, 6)
		end
	end
	-- 敵
	for _, e in B.en do
		e.cd -= dt
		local best, bd = nil, if e.boss then 9999 else Bal.enemyAggro
		for _, p in B.players do
			if p.down <= 0 then
				local d = dist(e, p)
				if d < bd then
					best, bd = p, d
				end
			end
		end
		for _, m in B.mons do
			if m.dead <= 0 then
				local d = dist(e, m)
				if d < bd then
					best, bd = m, d
				end
			end
		end
		if best then
			local range = if e.boss then 70 else Bal.enemyRange
			if moveTo(e, best.x, best.y, if e.boss then 45 else Bal.enemySpeed, dt, range * 0.8) or bd <= range then
				e.f = if best.x < e.x then -1 else 1
				if e.cd <= 0 then
					e.cd = Bal.enemyCooldown
					hit(e, best, e.atk, false)
				end
			end
		end
		if e.boss then
			B.bossT -= dt
			if B.bossT <= 0 then
				B.bossT = Bal.bossAoe.every
				fx("aoe", e.x, e.y, Bal.bossAoe.radius)
				for _, p in B.players do
					if p.down <= 0 and dist(e, p) <= Bal.bossAoe.radius then
						hit(e, p, Bal.bossAoe.dmg, false)
					end
				end
				for _, m in B.mons do
					if m.dead <= 0 and dist(e, m) <= Bal.bossAoe.radius then
						hit(e, m, Bal.bossAoe.dmg, false)
					end
				end
			end
		end
	end
	-- 倒れたもの
	for i = #B.en, 1, -1 do
		local e = B.en[i]
		if e.hp <= 0 then
			fx("kill", e.x, e.y, e.boss and 1 or 0)
			table.remove(B.en, i)
		end
	end
	for _, m in B.mons do
		if m.dead <= 0 and m.hp <= 0 then
			m.hp = 0
			m.dead = Bal.monRespawn
			fx("down", m.x, m.y)
		end
	end
	for _, p in B.players do
		if p.down <= 0 and p.hp <= 0 then
			p.hp = 0
			p.down = Bal.reviveTime
			fx("down", p.x, p.y)
		end
	end
end

local function snapshot()
	local pl, mo, en = {}, {}, {}
	for plr, p in B.players do
		table.insert(pl, { u = plr.UserId, n = p.name, x = math.floor(p.x), y = math.floor(p.y), hp = math.floor(p.hp), mh = math.floor(p.mh), dn = p.down > 0 or nil })
	end
	for _, m in B.mons do
		table.insert(mo, { id = m.id, k = m.k, o = m.o.UserId, x = math.floor(m.x), y = math.floor(m.y), hp = math.floor(m.hp), mh = math.floor(m.mh), f = m.f, dead = m.dead > 0 or nil, s = m.shiny })
	end
	for _, e in B.en do
		table.insert(en, { id = e.id, k = e.k, x = math.floor(e.x), y = math.floor(e.y), hp = math.floor(e.hp), mh = math.floor(e.mh), f = e.f, boss = e.boss, s = e.shiny })
	end
	return { scene = "battle", t = math.ceil(B.t), wave = B.wave, waves = #Bal.waves + 1, pl = pl, mo = mo, en = en, fx = B.fx, over = B.over or nil, dn = B.d.n }
end

function Battle.step(dt: number)
	if not B then
		return
	end
	stepBattle(dt)
	B.acc += dt
	if B.acc < 0.1 then
		return
	end
	B.acc = 0
	local st = snapshot()
	B.fx = {}
	for plr in B.players do
		Battle.send(plr, st)
	end
end

return Battle
