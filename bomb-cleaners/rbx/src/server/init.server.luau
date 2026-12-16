--!strict
-- BOMB CLEANERS サーバー
-- フェーズ1：盤面・移動の検証・爆弾・爆風・箱・ダメージ
-- フェーズ2：HP・スキルゲージ・必殺技・ソウル・箱の再出現・時限アイテム
-- フェーズ3：CPU・3v3・撃破・再出現・勝敗（試合時間・夜明け）
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(RS:WaitForChild("Config"))
local Grid = require(RS:WaitForChild("Shared"):WaitForChild("Grid"))
local R, G, MT = Config.Rule, Config.Gauge, Config.Match
local W, H = Config.Board.W, Config.Board.H

-- 通信
local ev = Instance.new("RemoteEvent")
ev.Name = "BC"
ev.Parent = RS
local posEv = Instance.new("UnreliableRemoteEvent")
posEv.Name = "BCPos"
posEv.Parent = RS
local stateEv = Instance.new("UnreliableRemoteEvent")
stateEv.Name = "BCState"
stateEv.Parent = RS

type P = {
	id: number, -- 人は UserId、CPU はマイナス
	plr: Player?, -- CPU は nil
	slot: number,
	team: number,
	char: number,
	x: number,
	y: number,
	f: number, -- 向き（1右 2左 3下 4上）
	hp: number,
	inv: number, -- 無敵の残り秒
	down: number, -- 気絶の残り秒（0＝ふつう）
	last: number,
	pass: { [number]: boolean }, -- すり抜けてよい爆弾（置いた時に重なっていた）
	bombs: number,
	lastFix: number,
	gauge: number,
	buffs: { [string]: number },
	fastT: number,
	ai: any, -- CPU の考え
}
type Bomb = { x: number, y: number, owner: number, team: number, t: number, len: number }

local grid: { { number } } = Grid.generate()
local bombs: { [number]: Bomb } = {}
local blasts: { [number]: { t: number, owners: { number }, teams: { number } } } = {}
local items: { [number]: string } = {}
local soulWarn: { [number]: number } = {}
local ents: { [number]: P } = {} -- 盤面にいる全員（人とCPU）
local rng = Random.new()
local soulT, boxT = 0, 0

-- 試合
local match = { phase = "wait", t = 0, ko = { 0, 0 }, rings = 0 }
local cpuSeq = 0

local function now(): number
	return os.clock()
end

local function charOf(p: P)
	return Config.Characters[p.char]
end

local function fire(p: P, msg: any)
	if p.plr then
		ev:FireClient(p.plr, msg)
	end
end

local function itemList()
	local out = {}
	for k, kind in items do
		table.insert(out, { k % 100, k // 100, kind })
	end
	return out
end

local function snapshot()
	local bl = {}
	for _, b in bombs do
		table.insert(bl, { b.x, b.y, math.max(0, b.t - now()) })
	end
	-- 盤面は文字列で送る（0 始まりの表はそのまま送れないため）。行ごと、y＝0..H+1、x＝0..W+1
	local rows = {}
	for y = 0, H + 1 do
		local r = {}
		for x = 0, W + 1 do
			r[#r + 1] = tostring(grid[x][y])
		end
		rows[#rows + 1] = table.concat(r)
	end
	local warn = {}
	for k in soulWarn do
		table.insert(warn, { k % 100, k // 100 })
	end
	return { t = "init", grid = table.concat(rows), bombs = bl, items = itemList(), warn = warn }
end

local function sendBuffs(p: P)
	local b = {}
	for k, v in p.buffs do
		if v > 0 then
			b[k] = v
		end
	end
	fire(p, { t = "buffs", b = b })
end

local function speedMul(p: P): number
	local m = charOf(p).speed or 1
	if (p.buffs.speed or 0) > 0 then
		m *= Config.Items.speed.mul
	end
	return m
end
local function maxBombs(p: P): number
	return R.MAX_BOMBS + (if (p.buffs.bomb or 0) > 0 then Config.Items.bomb.add else 0)
end
local function blastLen(p: P): number
	return R.BLAST_LEN + (charOf(p).blast or 0) + (if (p.buffs.fire or 0) > 0 then Config.Items.fire.add else 0)
end

local function addGauge(p: P, n: number)
	p.gauge = math.min(G.MAX, p.gauge + n)
end

-- 夜明けで残っている範囲か
local function inside(x: number, y: number): boolean
	local r = match.rings
	return x > r and y > r and x <= W - r and y <= H - r
end

-- (x, y) にいちばん近い、立てるマス（壁・箱・爆弾のない、夜明けの内側）
local function nearestFree(x: number, y: number): (number, number)
	local best, bd = nil, math.huge
	for cx = 1, W do
		for cy = 1, H do
			if grid[cx][cy] == Grid.EMPTY and inside(cx, cy) and not bombs[Grid.key(cx, cy)] then
				local d = math.abs(cx - x) + math.abs(cy - y)
				if d < bd then
					best, bd = { cx, cy }, d
				end
			end
		end
	end
	if best then
		return best[1], best[2]
	end
	return x, y
end

local function spawnAt(p: P)
	local s = Config.Board.SPAWNS[p.slot]
	p.x, p.y = nearestFree(s[1], s[2])
	p.f = if s[1] <= W / 2 then 1 else 2
	p.pass = {}
	p.last = now()
	if p.ai then
		p.ai.dir = 0
		p.ai.think = 0
	end
	fire(p, { t = "warp", x = p.x, y = p.y, f = p.f })
end

local function newEnt(id: number, plr: Player?, slot: number, char: number): P
	return {
		id = id,
		plr = plr,
		slot = slot,
		team = if slot <= MT.TEAM_SIZE then 1 else 2,
		char = char,
		x = 0,
		y = 0,
		f = 1,
		hp = R.HP,
		inv = 0,
		down = 0,
		last = now(),
		pass = {},
		bombs = 0,
		lastFix = 0,
		gauge = 0,
		buffs = {},
		fastT = 0,
		ai = if plr then nil else { think = 0, dir = 0, mode = "", react = 0 },
	}
end

-- チーム内で使っていないキャラ
local function freeChar(team: number, want: number?): number
	local used = {}
	for _, p in ents do
		if p.team == team then
			used[p.char] = true
		end
	end
	if want and not used[want] then
		return want
	end
	for i = 1, #Config.Characters do
		if not used[i] then
			return i
		end
	end
	return 1
end

-- 3v3 にそろえる：人が入る所の CPU をどかし、空いた所を CPU でうめる
local function fillTeams()
	local bySlot: { [number]: P } = {}
	for _, p in ents do
		bySlot[p.slot] = p
	end
	for slot = 1, MT.TEAM_SIZE * 2 do
		if not bySlot[slot] then
			cpuSeq += 1
			local team = if slot <= MT.TEAM_SIZE then 1 else 2
			local p = newEnt(-cpuSeq, nil, slot, 1)
			p.char = freeChar(team, nil)
			ents[p.id] = p
			bySlot[slot] = p
			if match.phase ~= "wait" then
				spawnAt(p)
			end
		end
	end
end

local function humanCount(): number
	local n = 0
	for _, p in ents do
		if p.plr then
			n += 1
		end
	end
	return n
end

-- チームの人数（人だけ）
local function humansIn(team: number): number
	local n = 0
	for _, p in ents do
		if p.plr and p.team == team then
			n += 1
		end
	end
	return n
end

-- そのチームで CPU がいるスロット（なければ空きスロット）
local function cpuSlot(team: number): number?
	local taken: { [number]: P } = {}
	for _, p in ents do
		taken[p.slot] = p
	end
	local s0 = if team == 1 then 1 else MT.TEAM_SIZE + 1
	for s = s0, s0 + MT.TEAM_SIZE - 1 do
		local q = taken[s]
		if not q or not q.plr then
			return s
		end
	end
	return nil
end

-- 人にキャラを決める：ほしいキャラを同じチームの CPU が使っていれば、CPU と取りかえる
local function giveChar(p: P, want: number)
	for _, q in ents do
		if q ~= p and q.team == p.team and q.char == want then
			if q.plr then
				p.char = freeChar(p.team, nil)
				return
			end
			q.char = 0 -- このあと空いているキャラにする
			break
		end
	end
	p.char = want
	-- 念のため：チーム内の重なりを直す
	local used = {}
	for _, q in ents do
		if q.team == p.team and q ~= p then
			if used[q.char] or q.char == p.char or q.char == 0 then
				q.char = freeChar(q.team, nil)
			end
			used[q.char] = true
		end
	end
end

-- 人をどこに入れるか：人の少ないチームへ（同じなら左）。そこの CPU と入れかわる
local function addHuman(plr: Player)
	local team = if humansIn(2) < humansIn(1) then 2 else 1
	local slot = cpuSlot(team) or cpuSlot(if team == 1 then 2 else 1)
	if not slot then
		return -- 6人いっぱい（見るだけ）
	end
	for id, q in ents do
		if q.slot == slot then
			ents[id] = nil -- CPU と入れかわる
		end
	end
	local p = newEnt(plr.UserId, plr, slot, 0)
	ents[p.id] = p
	giveChar(p, Config.PLAYER_CHAR)
	ev:FireClient(plr, snapshot())
	fire(p, { t = "you", char = p.char, team = p.team })
	if match.phase ~= "wait" then
		spawnAt(p)
	end
	fillTeams()
end

-- 試合の前に：人の数が2人以上ちがえば、多いほうから少ないほうへ1人ずつ移す
local function balanceTeams()
	for _ = 1, MT.TEAM_SIZE do
		local a, b = humansIn(1), humansIn(2)
		if math.abs(a - b) < 2 then
			break
		end
		local from = if a > b then 1 else 2
		local to = if from == 1 then 2 else 1
		local slot = cpuSlot(to)
		if not slot then
			break
		end
		local mover: P? = nil
		for _, p in ents do
			if p.plr and p.team == from then
				mover = p -- 最後に見つかった人
			end
		end
		if not mover then
			break
		end
		for id, q in ents do
			if q.slot == slot then
				ents[id] = nil
			end
		end
		mover.slot = slot
		mover.team = to
		giveChar(mover, Config.PLAYER_CHAR)
		fillTeams()
	end
end

Players.PlayerAdded:Connect(addHuman)
for _, plr in Players:GetPlayers() do
	if not ents[plr.UserId] then
		addHuman(plr)
	end
end
Players.PlayerRemoving:Connect(function(plr)
	local p = ents[plr.UserId]
	if p then
		ents[plr.UserId] = nil
		if humanCount() > 0 then
			fillTeams()
		end
	end
end)

-- このキャラにとって、そのマスに入れないか
-- 爆弾は、今その爆弾と少しでも重なっていれば通れる（置いた所・置かれた所から必ず出られる）
local function blockedFor(p: P, cx: number, cy: number): boolean
	local col = grid[cx]
	local v = col and col[cy]
	if v == nil or v ~= Grid.EMPTY then
		return true
	end
	local k = Grid.key(cx, cy)
	return bombs[k] ~= nil and not p.pass[k] and not Grid.overlaps(p.x, p.y, cx, cy)
end

-- クライアントから届いた位置を確かめる
posEv.OnServerEvent:Connect(function(plr, x: any, y: any, f: any)
	local p = ents[plr.UserId]
	if not p or type(x) ~= "number" or type(y) ~= "number" or x ~= x or y ~= y then
		return
	end
	if p.down > 0 or match.phase ~= "play" then
		return
	end
	local t = now()
	local dt = math.min(t - p.last, 0.5)
	p.last = t
	local ok = true
	local mul = speedMul(p)
	if p.fastT > 0 then
		mul = math.max(mul, (charOf(p).speed or 1) * Config.Items.speed.mul)
	end
	local allow = R.SPEED * mul * dt * Config.Net.SLACK + Config.Net.SLACK_ADD
	if math.abs(x - p.x) + math.abs(y - p.y) > allow then
		ok = false
	end
	if ok and math.min(math.abs(x - Grid.round(x)), math.abs(y - Grid.round(y))) > 0.05 then
		ok = false
	end
	if ok then
		for _, c in Grid.cellsAt(x, y) do
			if blockedFor(p, c[1], c[2]) then
				ok = false
				break
			end
		end
	end
	if ok then
		p.x, p.y = x, y
		if type(f) == "number" and f >= 1 and f <= 4 then
			p.f = math.floor(f)
		end
	elseif t - p.lastFix > 0.2 then
		p.lastFix = t
		ev:FireClient(plr, { t = "warp", x = p.x, y = p.y, f = p.f })
	end
end)

local hurt: (P, P?) -> ()

-- 爆発（誘爆もまとめて）
local function explode(first: number)
	local queue = { first }
	local cells: { { number } } = {}
	local boxes: { { number } } = {}
	local drops: { { any } } = {}
	local blown: { { number } } = {}
	local t = now()
	local function addBlast(cx: number, cy: number, b: Bomb)
		local k = Grid.key(cx, cy)
		local e = blasts[k]
		if not e or e.t < t then
			e = { t = t + R.BLAST_TIME, owners = {}, teams = {} }
			blasts[k] = e
		end
		e.t = t + R.BLAST_TIME
		table.insert(e.owners, b.owner)
		table.insert(e.teams, b.team)
		table.insert(cells, { cx, cy })
	end
	while #queue > 0 do
		local k = table.remove(queue, 1) :: number
		local b = bombs[k]
		if b then
			bombs[k] = nil
			table.insert(blown, { b.x, b.y })
			local op = ents[b.owner]
			if op then
				op.bombs = math.max(0, op.bombs - 1)
			end
			for _, q in ents do
				q.pass[k] = nil
			end
			addBlast(b.x, b.y, b)
			for _, d in Grid.DIRS do
				for i = 1, b.len do
					local cx, cy = b.x + d[1] * i, b.y + d[2] * i
					local col = grid[cx]
					local v = col and col[cy]
					if v == nil or v == Grid.WALL then
						break
					end
					addBlast(cx, cy, b)
					if v == Grid.BOX then
						grid[cx][cy] = Grid.EMPTY
						table.insert(boxes, { cx, cy })
						local rate = 1
						if op then
							addGauge(op, G.BOX)
							rate = charOf(op).itemRate or 1
						end
						local r = rng:NextNumber()
						for _, id in Config.ITEM_ORDER do
							r -= Config.Items[id].rate * rate
							if r < 0 then
								items[Grid.key(cx, cy)] = id
								table.insert(drops, { cx, cy, id })
								break
							end
						end
						break
					end
					local k2 = Grid.key(cx, cy)
					if bombs[k2] then
						table.insert(queue, k2) -- 誘爆
					end
				end
			end
		end
	end
	ev:FireAllClients({ t = "boom", bombs = blown, cells = cells, boxes = boxes, drops = drops, dur = R.BLAST_TIME })
end

hurt = function(p: P, by: P?)
	if p.down > 0 or match.phase ~= "play" then
		return
	end
	p.hp -= 1
	p.inv = R.HIT_INVULN
	addGauge(p, G.HURT)
	if by and by ~= p and by.team ~= p.team then
		addGauge(by, G.HIT)
	end
	if p.hp <= 0 then
		-- 気絶（目を回す）→ 3秒後に再出現。相手チームの撃破数 +1。時限アイテムは解除
		p.down = MT.RESPAWN
		p.buffs = {}
		sendBuffs(p)
		local other = if p.team == 1 then 2 else 1
		match.ko[other] += 1
		ev:FireAllClients({ t = "down", uid = p.id, by = if by then by.id else nil })
	end
	ev:FireAllClients({ t = "hit", uid = p.id, hp = p.hp })
end

-- ax, ay：人が画面で立っている位置（サーバーの位置から近ければこちらのマスに置く）
local function placeBomb(p: P, ax: number?, ay: number?): boolean
	if p.down > 0 or match.phase ~= "play" or p.bombs >= maxBombs(p) then
		return false
	end
	local cx, cy = Grid.round(p.x), Grid.round(p.y)
	if ax and ay and math.abs(ax - p.x) + math.abs(ay - p.y) <= 1.0 then
		local bx, by = Grid.round(ax), Grid.round(ay)
		local col = grid[bx]
		if col and col[by] == Grid.EMPTY then
			cx, cy = bx, by
		end
	end
	local k = Grid.key(cx, cy)
	if bombs[k] or grid[cx][cy] ~= Grid.EMPTY then
		return false
	end
	local fuse = charOf(p).fuse or R.FUSE
	bombs[k] = { x = cx, y = cy, owner = p.id, team = p.team, t = now() + fuse, len = blastLen(p) }
	p.bombs += 1
	p.pass[k] = true -- 置いた本人は離れるまでOK
	for _, q in ents do
		if Grid.overlaps(q.x, q.y, cx, cy) then
			q.pass[k] = true
		end
	end
	ev:FireAllClients({ t = "bomb", x = cx, y = cy, fuse = fuse, uid = p.id })
	return true
end

local function special(p: P): boolean
	if p.down > 0 or match.phase ~= "play" or p.gauge < G.MAX then
		return false
	end
	p.gauge = 0
	local cx, cy = Grid.round(p.x), Grid.round(p.y)
	local rad = Config.Special.RADIUS
	ev:FireAllClients({ t = "burst", x = cx, y = cy, r = rad, uid = p.id })
	for _, q in ents do
		if q ~= p and q.team ~= p.team and q.down <= 0 and q.inv <= 0 then
			if math.abs(Grid.round(q.x) - cx) <= rad and math.abs(Grid.round(q.y) - cy) <= rad then
				for _ = 1, Config.Special.DAMAGE do
					hurt(q, p)
				end
			end
		end
	end
	return true
end

ev.OnServerEvent:Connect(function(plr, msg: any)
	local p = ents[plr.UserId]
	if not p or type(msg) ~= "table" then
		return
	end
	if msg.t == "bomb" then
		local ax, ay = msg.x, msg.y
		if type(ax) ~= "number" or type(ay) ~= "number" or ax ~= ax or ay ~= ay then
			ax, ay = nil, nil
		end
		placeBomb(p, ax, ay)
	elseif msg.t == "special" then
		special(p)
	end
end)

------------------------------------------------------------------
-- CPU（ふつう）
------------------------------------------------------------------
-- 危ないマス：爆風が来るまでの秒数（今の爆風は 0）
local function dangerMap(extra: Bomb?): { [number]: number }
	local t = now()
	local d: { [number]: number } = {}
	local list: { Bomb } = {}
	for _, b in bombs do
		table.insert(list, b)
	end
	if extra then
		table.insert(list, extra)
	end
	-- 誘爆：爆風が届く爆弾は、早いほうの時刻にそろえる（2回まわせば十分）
	local when: { [Bomb]: number } = {}
	for _, b in list do
		when[b] = b.t - t
	end
	local function cellsOf(b: Bomb): { number }
		local out = { Grid.key(b.x, b.y) }
		for _, dd in Grid.DIRS do
			for i = 1, b.len do
				local cx, cy = b.x + dd[1] * i, b.y + dd[2] * i
				local col = grid[cx]
				local v = col and col[cy]
				if v == nil or v == Grid.WALL then
					break
				end
				table.insert(out, Grid.key(cx, cy))
				if v == Grid.BOX then
					break
				end
			end
		end
		return out
	end
	local cellsBy: { [Bomb]: { number } } = {}
	for _, b in list do
		cellsBy[b] = cellsOf(b)
	end
	for _ = 1, 2 do
		for _, b in list do
			for _, k in cellsBy[b] do
				for _, b2 in list do
					if b2 ~= b and Grid.key(b2.x, b2.y) == k and when[b] < when[b2] then
						when[b2] = when[b]
					end
				end
			end
		end
	end
	for _, b in list do
		for _, k in cellsBy[b] do
			local w = math.max(0, when[b])
			if d[k] == nil or w < d[k] then
				d[k] = w
			end
		end
	end
	for k, e in blasts do
		if e.t > t then
			d[k] = 0
		end
	end
	return d
end

-- マス単位の道さがし。ok(k, dist) が true のマスだけ通る
local function bfs(p: P, ok: (number, number) -> boolean): ({ [number]: number }, { [number]: number })
	local sx, sy = Grid.round(p.x), Grid.round(p.y)
	local s = Grid.key(sx, sy)
	local dist: { [number]: number } = { [s] = 0 }
	local from: { [number]: number } = {}
	local q = { s }
	local head = 1
	while head <= #q do
		local k = q[head]
		head += 1
		local x, y = k % 100, k // 100
		for _, d in Grid.DIRS do
			local nx, ny = x + d[1], y + d[2]
			local nk = Grid.key(nx, ny)
			if dist[nk] == nil and not blockedFor(p, nx, ny) and ok(nk, dist[k] + 1) then
				dist[nk] = dist[k] + 1
				from[nk] = k
				table.insert(q, nk)
			end
		end
	end
	return dist, from
end

-- 目的のマスへの最初の一歩
local function firstStep(from: { [number]: number }, start: number, goal: number): number?
	local k = goal
	local guard = 0
	while from[k] and from[k] ~= start and guard < 400 do
		k = from[k]
		guard += 1
	end
	if from[k] == start then
		return k
	end
	return nil
end

local function enemyNear(p: P, range: number): P?
	local best, bd = nil, math.huge
	for _, q in ents do
		if q.team ~= p.team and q.down <= 0 then
			local d = math.abs(q.x - p.x) + math.abs(q.y - p.y)
			if d < bd and d <= range then
				best, bd = q, d
			end
		end
	end
	return best
end

-- ここに置いたら、敵か箱に届くか
local function bombUseful(p: P, cx: number, cy: number): boolean
	local len = blastLen(p)
	for _, d in Grid.DIRS do
		for i = 1, len do
			local x, y = cx + d[1] * i, cy + d[2] * i
			local col = grid[x]
			local v = col and col[y]
			if v == nil or v == Grid.WALL then
				break
			end
			if v == Grid.BOX then
				return true
			end
			for _, q in ents do
				if q.team ~= p.team and q.down <= 0 and Grid.round(q.x) == x and Grid.round(q.y) == y then
					return true
				end
			end
		end
	end
	return false
end

-- 安全な所へ逃げる道（なければ nil）
local function escapeStep(p: P, danger: { [number]: number }): (number?, boolean)
	local speed = R.SPEED * speedMul(p)
	local start = Grid.key(Grid.round(p.x), Grid.round(p.y))
	local margin = Config.Cpu.SAFE_MARGIN
	local dist, from = bfs(p, function(k, dd)
		local dt = danger[k]
		return dt == nil or dt > dd / speed + margin
	end)
	local best, bd = nil, math.huge
	for k, dd in dist do
		if danger[k] == nil and dd < bd then
			best, bd = k, dd
		end
	end
	if not best then
		return nil, false
	end
	if best == start then
		return start, true
	end
	return firstStep(from, start, best), true
end

local function cpuThink(p: P)
	local ai = p.ai
	local cx, cy = Grid.round(p.x), Grid.round(p.y)
	local start = Grid.key(cx, cy)
	local danger = dangerMap(nil)
	-- 必殺技：範囲に敵がいれば
	if p.gauge >= G.MAX then
		local n = 0
		for _, q in ents do
			if q.team ~= p.team and q.down <= 0 and q.inv <= 0 then
				if math.abs(Grid.round(q.x) - cx) <= Config.Special.RADIUS and math.abs(Grid.round(q.y) - cy) <= Config.Special.RADIUS then
					n += 1
				end
			end
		end
		if n >= Config.Cpu.SPECIAL_MIN then
			special(p)
		end
	end
	-- 1) 危ない所にいる：逃げる
	if danger[start] ~= nil then
		local step = escapeStep(p, danger)
		ai.goal = step
		ai.mode = "escape"
		return
	end
	-- 2) 置けば箱か敵に届き、逃げ道もある：置く
	if p.bombs < maxBombs(p) and not bombs[start] and bombUseful(p, cx, cy) then
		local fake: Bomb = { x = cx, y = cy, owner = p.id, team = p.team, t = now() + (charOf(p).fuse or R.FUSE), len = blastLen(p) }
		local d2 = dangerMap(fake)
		-- 置いたあとの自分の爆弾はすり抜けられる
		p.pass[start] = true
		bombs[start] = fake
		local _, ok = escapeStep(p, d2)
		bombs[start] = nil
		p.pass[start] = nil
		if ok then
			placeBomb(p)
			ai.mode = "escape"
			ai.goal = nil
			ai.think = 0 -- すぐ逃げる
			return
		end
	end
	-- 3) どこへ行くか（危ないマスは通らない）
	local dist, from = bfs(p, function(k)
		return danger[k] == nil
	end)
	local goal = nil
	-- アイテム・ソウルが近ければ取りに行く
	local bd = Config.Cpu.PICKUP_RANGE + 1
	for k in items do
		local d = dist[k]
		if d and d < bd then
			goal, bd = k, d
		end
	end
	-- 敵が近ければ、置けば届く所へ
	if not goal then
		local e = enemyNear(p, 8)
		if e then
			local ek = Grid.key(Grid.round(e.x), Grid.round(e.y))
			local best, bdd = nil, math.huge
			for k, d in dist do
				local x, y = k % 100, k // 100
				if (x == ek % 100 or y == ek // 100) and math.abs(x - ek % 100) + math.abs(y - ek // 100) <= blastLen(p) and d < bdd then
					best, bdd = k, d
				end
			end
			goal = best
		end
	end
	-- 箱のとなりへ
	if not goal then
		local best, bdd = nil, math.huge
		for k, d in dist do
			local x, y = k % 100, k // 100
			for _, dd in Grid.DIRS do
				local col = grid[x + dd[1]]
				if col and col[y + dd[2]] == Grid.BOX and d < bdd then
					best, bdd = k, d
				end
			end
		end
		goal = best
	end
	-- なにもない：ぶらぶら
	if not goal then
		local keys = {}
		for k in dist do
			table.insert(keys, k)
		end
		if #keys > 0 then
			goal = keys[rng:NextInteger(1, #keys)]
		end
	end
	ai.mode = "go"
	if goal and goal ~= start then
		ai.goal = firstStep(from, start, goal)
	else
		ai.goal = nil
	end
end

local function cpuMove(p: P, dt: number)
	local ai = p.ai
	ai.think -= dt
	if ai.think <= 0 then
		ai.think = Config.Cpu.THINK + rng:NextNumber() * Config.Cpu.REACT
		cpuThink(p)
	end
	local g = ai.goal
	if not g then
		-- マスの中心にそろえる
		local cx, cy = Grid.round(p.x), Grid.round(p.y)
		g = Grid.key(cx, cy)
	end
	local gx, gy = g % 100, g // 100
	local dx, dy = gx - p.x, gy - p.y
	if math.abs(dx) < 0.02 and math.abs(dy) < 0.02 then
		p.x, p.y = gx, gy
		if ai.goal == g then
			ai.goal = nil
			ai.think = 0 -- 着いたらすぐ次を考える
		end
		return
	end
	local mx, my = 0, 0
	-- 横の通路にいる（y がそろっている）なら横から、そうでなければ縦から
	if math.abs(dx) >= 0.02 and math.abs(p.y - Grid.round(p.y)) < 0.02 then
		mx = if dx > 0 then 1 else -1
	elseif math.abs(dy) >= 0.02 then
		my = if dy > 0 then 1 else -1
	else
		mx = if dx > 0 then 1 else -1
	end
	local s = math.min(R.SPEED * speedMul(p) * dt, math.abs(dx) + math.abs(dy))
	local nx, ny = Grid.step(p.x, p.y, mx, my, s, function(a, b)
		return blockedFor(p, a, b)
	end)
	-- 行きすぎない
	if mx ~= 0 and (gx - p.x) * (gx - nx) < 0 then
		nx = gx
	end
	if my ~= 0 and (gy - p.y) * (gy - ny) < 0 then
		ny = gy
	end
	if nx == p.x and ny == p.y then
		ai.goal = nil
		ai.think = 0
	end
	p.x, p.y = nx, ny
	p.f = if mx > 0 then 1 elseif mx < 0 then 2 elseif my > 0 then 3 else 4
end

------------------------------------------------------------------
-- 試合の流れ
------------------------------------------------------------------
local function newBoard()
	match.rings = 0
	grid = Grid.generate(rng)
	bombs, blasts, items, soulWarn = {}, {}, {}, {}
	soulT, boxT = 0, 0
end

local function startMatch()
	balanceTeams()
	newBoard()
	match.phase = "ready"
	match.t = MT.READY
	match.ko = { 0, 0 }
	for _, p in ents do
		p.hp = R.HP
		p.inv = 0
		p.down = 0
		p.bombs = 0
		p.gauge = 0
		p.buffs = {}
		if p.plr then
			ev:FireClient(p.plr, snapshot())
			sendBuffs(p)
			fire(p, { t = "you", char = p.char, team = p.team })
		end
		spawnAt(p)
	end
	ev:FireAllClients({ t = "ready", sec = MT.READY })
end

local function endMatch()
	match.phase = "result"
	match.t = MT.RESULT
	-- 撃破数 → 同じなら残りHPの合計 → それも同じなら引き分け
	local hp = { 0, 0 }
	for _, p in ents do
		hp[p.team] += if p.down > 0 then 0 else math.max(0, p.hp)
	end
	local win = 0
	if match.ko[1] ~= match.ko[2] then
		win = if match.ko[1] > match.ko[2] then 1 else 2
	elseif hp[1] ~= hp[2] then
		win = if hp[1] > hp[2] then 1 else 2
	end
	ev:FireAllClients({ t = "result", win = win, ko = match.ko, hp = hp })
end

-- 夜明け：外周から1周ずつ壁にする
local function dawnRing()
	match.rings += 1
	local r = match.rings
	local add = {}
	for x = 1, W do
		for y = 1, H do
			if (x == r or y == r or x == W + 1 - r or y == H + 1 - r) and x >= r and y >= r and x <= W + 1 - r and y <= H + 1 - r then
				if grid[x][y] ~= Grid.WALL then
					grid[x][y] = Grid.WALL
					local k = Grid.key(x, y)
					items[k] = nil
					soulWarn[k] = nil
					if bombs[k] then
						local b = bombs[k]
						bombs[k] = nil
						local op = ents[b.owner]
						if op then
							op.bombs = math.max(0, op.bombs - 1)
						end
					end
					table.insert(add, { x, y })
				end
			end
		end
	end
	ev:FireAllClients({ t = "dawn", ring = r, add = add })
	-- 壁になったマスの人は内側へ移して 1 ダメージ
	for _, p in ents do
		local caught = false
		for _, c in Grid.cellsAt(p.x, p.y) do
			if grid[c[1]][c[2]] == Grid.WALL then
				caught = true
			end
		end
		if caught then
			p.x, p.y = nearestFree(Grid.round(p.x), Grid.round(p.y))
			p.pass = {}
			fire(p, { t = "warp", x = p.x, y = p.y, f = p.f })
			if p.down <= 0 then
				p.inv = 0
				for _ = 1, MT.DAWN_DAMAGE do
					hurt(p, nil)
				end
			end
		end
	end
end

-- 何もないマス（箱・爆弾・アイテム・ソウル・予告・爆風がなく、人と重なっていない）
local function freeCells(nearOK: boolean): { { number } }
	local occ: { [number]: boolean } = {}
	for _, p in ents do
		local px, py = Grid.round(p.x), Grid.round(p.y)
		local r = if nearOK then 0 else 1
		for dx = -r, r do
			for dy = -r, r do
				occ[Grid.key(px + dx, py + dy)] = true
			end
		end
		for _, c in Grid.cellsAt(p.x, p.y) do
			occ[Grid.key(c[1], c[2])] = true
		end
	end
	local out = {}
	local t = now()
	for x = 1, W do
		for y = 1, H do
			local k = Grid.key(x, y)
			if grid[x][y] == Grid.EMPTY and inside(x, y) and not occ[k] and not bombs[k] and not items[k] and not soulWarn[k] and not (blasts[k] and blasts[k].t > t) then
				table.insert(out, { x, y })
			end
		end
	end
	return out
end

local function countSouls(): number
	local n = 0
	for _, kind in items do
		if kind == "soul" then
			n += 1
		end
	end
	for _ in soulWarn do
		n += 1
	end
	return n
end

local sendT = 0
RunService.Heartbeat:Connect(function(dt)
	local t = now()
	-- 試合の時間
	if match.phase == "wait" then
		if humanCount() > 0 then
			fillTeams()
			startMatch()
		end
	elseif match.phase == "ready" then
		match.t -= dt
		if match.t <= 0 then
			match.phase = "play"
			match.t = MT.TIME
			ev:FireAllClients({ t = "go" })
		end
	elseif match.phase == "play" then
		match.t -= dt
		local left = match.t
		local due = 0
		if left <= MT.DAWN_AT then
			due = math.min(MT.DAWN_RINGS, 1 + math.floor((MT.DAWN_AT - left) / MT.DAWN_EVERY))
		end
		while match.rings < due do
			dawnRing()
		end
		if left <= 0 then
			endMatch()
		end
	elseif match.phase == "result" then
		match.t -= dt
		if match.t <= 0 then
			if humanCount() > 0 then
				startMatch()
			else
				match.phase = "wait"
				for id, p in ents do
					if not p.plr then
						ents[id] = nil
					end
				end
			end
		end
	end
	if match.phase == "play" then
		-- 導火線
		for k, b in bombs do
			if t >= b.t or (blasts[k] and blasts[k].t > t) then
				explode(k)
			end
		end
		for k, e in blasts do
			if e.t <= t then
				blasts[k] = nil
			end
		end
		-- ソウル
		soulT += dt
		if soulT >= Config.Soul.EVERY then
			soulT = 0
			if countSouls() < Config.Soul.MAX then
				local list = freeCells(true)
				if #list > 0 then
					local c = list[rng:NextInteger(1, #list)]
					soulWarn[Grid.key(c[1], c[2])] = t + Config.Soul.WARN
					ev:FireAllClients({ t = "soulWarn", x = c[1], y = c[2], dur = Config.Soul.WARN })
				end
			end
		end
		for k, at in soulWarn do
			if t >= at then
				soulWarn[k] = nil
				local x, y = k % 100, k // 100
				if grid[x][y] == Grid.EMPTY and not items[k] and not bombs[k] then
					items[k] = "soul"
					ev:FireAllClients({ t = "item", x = x, y = y, kind = "soul" })
				else
					ev:FireAllClients({ t = "take", x = x, y = y })
				end
			end
		end
		-- 箱の再出現
		boxT += dt
		if boxT >= Config.BoxRespawn.EVERY then
			boxT = 0
			local list = freeCells(false)
			local add = {}
			for _ = 1, math.min(Config.BoxRespawn.COUNT, #list) do
				local i = rng:NextInteger(1, #list)
				local c = table.remove(list, i) :: { number }
				grid[c[1]][c[2]] = Grid.BOX
				table.insert(add, c)
			end
			if #add > 0 then
				ev:FireAllClients({ t = "boxes", add = add })
			end
		end
		-- 一人ずつ
		for _, p in ents do
			if p.down > 0 then
				p.down -= dt
				if p.down <= 0 then
					p.down = 0
					p.hp = R.HP
					p.inv = R.RESPAWN_INVULN
					spawnAt(p)
					ev:FireAllClients({ t = "hit", uid = p.id, hp = p.hp })
				end
			else
				if p.ai then
					cpuMove(p, dt)
				end
				if p.inv > 0 then
					p.inv = math.max(0, p.inv - dt)
				end
				addGauge(p, G.PER_SEC * dt)
				local ended = false
				for id, left in p.buffs do
					left -= dt
					if left <= 0 then
						p.buffs[id] = nil
						ended = true
						if id == "speed" then
							p.fastT = 0.6
						end
					else
						p.buffs[id] = left
					end
				end
				if ended then
					sendBuffs(p)
				end
				if p.fastT > 0 then
					p.fastT = math.max(0, p.fastT - dt)
				end
				for k in p.pass do
					if not bombs[k] or not Grid.overlaps(p.x, p.y, k % 100, k // 100) then
						p.pass[k] = nil
					end
				end
				-- 拾う
				local ck = Grid.key(Grid.round(p.x), Grid.round(p.y))
				local it = items[ck]
				if it then
					items[ck] = nil
					if it == "soul" then
						addGauge(p, G.SOUL)
					else
						p.buffs[it] = Config.Items[it].time
						sendBuffs(p)
					end
					ev:FireAllClients({ t = "take", x = ck % 100, y = ck // 100, uid = p.id, kind = it })
				end
				-- 爆風（自分の爆風は当たる・味方の爆風は当たらない）
				if p.inv <= 0 then
					local e = blasts[ck]
					if e and e.t > t then
						for i, o in e.owners do
							if o == p.id or e.teams[i] ~= p.team then
								hurt(p, ents[o])
								break
							end
						end
					end
				end
			end
		end
	end
	-- 位置と試合の様子を配る
	sendT += dt
	if sendT >= 1 / Config.Net.SEND_HZ then
		sendT = 0
		local list = {}
		for _, p in ents do
			table.insert(list, {
				p.id,
				p.x,
				p.y,
				p.f,
				p.hp,
				if p.inv > 0 then 1 else 0,
				if p.down > 0 then 1 else 0,
				math.floor(p.gauge),
				p.team,
				p.char,
			})
		end
		stateEv:FireAllClients(list, { match.phase, math.max(0, math.ceil(match.t)), match.ko[1], match.ko[2] })
	end
end)
