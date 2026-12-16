--!strict
-- BOMB CLEANERS サーバー
-- フェーズ1：盤面・移動の検証・爆弾・爆風・箱・ダメージ
-- フェーズ2：HP・スキルゲージ・必殺技・ソウル・箱の再出現・時限アイテム
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(RS:WaitForChild("Config"))
local Grid = require(RS:WaitForChild("Shared"):WaitForChild("Grid"))
local R, G = Config.Rule, Config.Gauge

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
	plr: Player,
	slot: number,
	team: number,
	x: number,
	y: number,
	f: number, -- 向き（1右 2左 3下 4上）
	hp: number,
	inv: number, -- 無敵の残り秒
	down: number, -- 気絶の残り秒（0＝ふつう）
	last: number, -- 最後に位置を受けた時刻
	pass: { [number]: boolean }, -- すり抜けてよい爆弾（置いた時に重なっていた）
	bombs: number,
	lastFix: number,
	gauge: number,
	buffs: { [string]: number }, -- 時限アイテムの残り秒
	fastT: number, -- スピードアップが切れたあとも少しだけ速さを許す
}
type Bomb = { x: number, y: number, owner: Player, team: number, t: number, len: number }

local grid: { { number } } = Grid.generate()
local bombs: { [number]: Bomb } = {}
local blasts: { [number]: { t: number, owners: { Player }, teams: { number } } } = {}
local items: { [number]: string } = {} -- 盤面の拾いもの（fire / speed / bomb / soul）
local soulWarn: { [number]: number } = {} -- ソウルの予告（出る時刻）
local players: { [Player]: P } = {}
local rng = Random.new()
local soulT, boxT = 0, 0

local function now(): number
	return os.clock()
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
	for y = 0, Config.Board.H + 1 do
		local r = {}
		for x = 0, Config.Board.W + 1 do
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

local function freeSlot(): number
	local used = {}
	for _, p in players do
		used[p.slot] = true
	end
	for i = 1, #Config.Board.SPAWNS do
		if not used[i] then
			return i
		end
	end
	return 1
end

local function sendBuffs(p: P)
	local b = {}
	for k, v in p.buffs do
		if v > 0 then
			b[k] = v
		end
	end
	ev:FireClient(p.plr, { t = "buffs", b = b })
end

local function spawnAt(p: P)
	local s = Config.Board.SPAWNS[p.slot]
	p.x, p.y = s[1], s[2]
	p.f = if s[1] <= Config.Board.W / 2 then 1 else 2
	p.pass = {}
	ev:FireClient(p.plr, { t = "warp", x = p.x, y = p.y, f = p.f })
end

Players.PlayerAdded:Connect(function(plr)
	if next(players) == nil then
		-- だれもいなかった：新しい盤面
		grid = Grid.generate()
		bombs, blasts, items, soulWarn = {}, {}, {}, {}
		soulT, boxT = 0, 0
	end
	local slot = freeSlot()
	local p: P = {
		plr = plr,
		slot = slot,
		team = if slot <= 3 then 1 else 2,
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
	}
	players[plr] = p
	ev:FireClient(plr, snapshot())
	spawnAt(p)
end)

Players.PlayerRemoving:Connect(function(plr)
	players[plr] = nil
end)

local function speedMul(p: P): number
	return if (p.buffs.speed or 0) > 0 then Config.Items.speed.mul else 1
end
local function maxBombs(p: P): number
	return R.MAX_BOMBS + (if (p.buffs.bomb or 0) > 0 then Config.Items.bomb.add else 0)
end
local function blastLen(p: P): number
	return R.BLAST_LEN + (if (p.buffs.fire or 0) > 0 then Config.Items.fire.add else 0)
end

local function addGauge(p: P, n: number)
	p.gauge = math.min(G.MAX, p.gauge + n)
end

-- このキャラにとって、そのマスに入れないか
local function blockedFor(p: P, cx: number, cy: number): boolean
	local col = grid[cx]
	local v = col and col[cy]
	if v == nil or v ~= Grid.EMPTY then
		return true
	end
	local k = Grid.key(cx, cy)
	return bombs[k] ~= nil and not p.pass[k]
end

-- クライアントから届いた位置を確かめる
posEv.OnServerEvent:Connect(function(plr, x: any, y: any, f: any)
	local p = players[plr]
	if not p or type(x) ~= "number" or type(y) ~= "number" or x ~= x or y ~= y then
		return
	end
	if p.down > 0 then
		return
	end
	local t = now()
	local dt = math.min(t - p.last, 0.5)
	p.last = t
	local ok = true
	-- 速さ（通路の上を動くので、縦横の合計で見る）
	local mul = if p.fastT > 0 then Config.Items.speed.mul else speedMul(p)
	local allow = R.SPEED * mul * dt * Config.Net.SLACK + Config.Net.SLACK_ADD
	if math.abs(x - p.x) + math.abs(y - p.y) > allow then
		ok = false
	end
	-- 通路の上にいるか（横か縦のどちらかが、マスの中心にそろっている）
	if ok and math.min(math.abs(x - Grid.round(x)), math.abs(y - Grid.round(y))) > 0.05 then
		ok = false
	end
	-- 重なっているマスに入れるか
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
		-- まちがった位置：サーバーの位置へもどす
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
			local op = players[b.owner]
			if op then
				op.bombs = math.max(0, op.bombs - 1)
			end
			for _, q in players do
				q.pass[k] = nil
			end
			addBlast(b.x, b.y, b)
			for _, d in Grid.DIRS do
				for i = 1, b.len do
					local cx, cy = b.x + d[1] * i, b.y + d[2] * i
					local v = grid[cx][cy]
					if v == Grid.WALL then
						break
					end
					addBlast(cx, cy, b)
					if v == Grid.BOX then
						grid[cx][cy] = Grid.EMPTY
						table.insert(boxes, { cx, cy })
						if op then
							addGauge(op, G.BOX)
						end
						-- 箱からアイテム（それぞれの出現率で1つ）
						local r = rng:NextNumber()
						for _, id in Config.ITEM_ORDER do
							r -= Config.Items[id].rate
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
	p.hp -= 1
	p.inv = R.HIT_INVULN
	addGauge(p, G.HURT)
	if by and by ~= p and by.team ~= p.team then
		addGauge(by, G.HIT)
	end
	if p.hp <= 0 then
		-- 気絶（目を回す）。時限アイテムは解除
		p.down = 1.2
		p.buffs = {}
		sendBuffs(p)
		ev:FireAllClients({ t = "down", uid = p.plr.UserId })
	end
	ev:FireAllClients({ t = "hit", uid = p.plr.UserId, hp = p.hp })
end

-- 爆弾を置く・必殺技
ev.OnServerEvent:Connect(function(plr, msg: any)
	local p = players[plr]
	if not p or type(msg) ~= "table" or p.down > 0 then
		return
	end
	if msg.t == "bomb" then
		if p.bombs >= maxBombs(p) then
			return
		end
		local cx, cy = Grid.round(p.x), Grid.round(p.y)
		local k = Grid.key(cx, cy)
		if bombs[k] or grid[cx][cy] ~= Grid.EMPTY then
			return
		end
		bombs[k] = { x = cx, y = cy, owner = plr, team = p.team, t = now() + R.FUSE, len = blastLen(p) }
		p.bombs += 1
		-- 置いた時に重なっていた人は、離れるまですり抜けられる
		for _, q in players do
			if Grid.overlaps(q.x, q.y, cx, cy) then
				q.pass[k] = true
			end
		end
		ev:FireAllClients({ t = "bomb", x = cx, y = cy, fuse = R.FUSE })
	elseif msg.t == "special" then
		if p.gauge < G.MAX then
			return
		end
		p.gauge = 0
		local cx, cy = Grid.round(p.x), Grid.round(p.y)
		local rad = Config.Special.RADIUS
		ev:FireAllClients({ t = "burst", x = cx, y = cy, r = rad, uid = plr.UserId })
		for _, q in players do
			if q ~= p and q.team ~= p.team and q.down <= 0 and q.inv <= 0 then
				if math.abs(Grid.round(q.x) - cx) <= rad and math.abs(Grid.round(q.y) - cy) <= rad then
					for _ = 1, Config.Special.DAMAGE do
						if q.down <= 0 then
							hurt(q, p)
						end
					end
				end
			end
		end
	end
end)

-- 何もないマス（箱・爆弾・アイテム・ソウル・予告・爆風がなく、人と重なっていない）
local function freeCells(nearOK: boolean): { { number } }
	local occ: { [number]: boolean } = {}
	for _, p in players do
		local px, py = Grid.round(p.x), Grid.round(p.y)
		local r = if nearOK then 0 else 1 -- 人の隣にも出さない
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
	for x = 1, Config.Board.W do
		for y = 1, Config.Board.H do
			local k = Grid.key(x, y)
			if grid[x][y] == Grid.EMPTY and not occ[k] and not bombs[k] and not items[k] and not soulWarn[k] and not (blasts[k] and blasts[k].t > t) then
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
	-- 導火線
	for k, b in bombs do
		if t >= b.t or (blasts[k] and blasts[k].t > t) then
			explode(k)
		end
	end
	-- 消えた爆風
	for k, e in blasts do
		if e.t <= t then
			blasts[k] = nil
		end
	end
	-- ソウル：20秒ごと。2秒前に影で予告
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
	-- 箱の再出現：20秒ごとに最大4個（人の隣には出さない）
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
	-- 人ごと
	for _, p in players do
		if p.down > 0 then
			p.down -= dt
			if p.down <= 0 then
				p.down = 0
				p.hp = R.HP
				p.inv = R.RESPAWN_INVULN
				spawnAt(p)
				ev:FireAllClients({ t = "hit", uid = p.plr.UserId, hp = p.hp })
			end
		else
			if p.inv > 0 then
				p.inv = math.max(0, p.inv - dt)
			end
			addGauge(p, G.PER_SEC * dt)
			-- 時限アイテムの残り時間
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
			-- まだ乗っている爆弾以外のすり抜けを消す
			for k in p.pass do
				local bx, by = k % 100, k // 100
				if not bombs[k] or not Grid.overlaps(p.x, p.y, bx, by) then
					p.pass[k] = nil
				end
			end
			-- 拾う（自分のいるマス）
			local ck = Grid.key(Grid.round(p.x), Grid.round(p.y))
			local it = items[ck]
			if it then
				items[ck] = nil
				if it == "soul" then
					addGauge(p, G.SOUL)
				else
					p.buffs[it] = Config.Items[it].time -- 重ねがけせず時間を更新
					sendBuffs(p)
				end
				ev:FireAllClients({ t = "take", x = ck % 100, y = ck // 100, uid = p.plr.UserId, kind = it })
			end
			-- 爆風に当たったか（自分の爆風は当たる・味方の爆風は当たらない）
			if p.inv <= 0 then
				local e = blasts[ck]
				if e and e.t > t then
					for i, o in e.owners do
						if o == p.plr or e.teams[i] ~= p.team then
							hurt(p, players[o])
							break
						end
					end
				end
			end
		end
	end
	-- みんなの位置を配る
	sendT += dt
	if sendT >= 1 / Config.Net.SEND_HZ then
		sendT = 0
		local list = {}
		for _, p in players do
			table.insert(list, {
				p.plr.UserId,
				p.x,
				p.y,
				p.f,
				p.hp,
				if p.inv > 0 then 1 else 0,
				if p.down > 0 then 1 else 0,
				math.floor(p.gauge),
				p.team,
			})
		end
		stateEv:FireAllClients(list)
	end
end)
