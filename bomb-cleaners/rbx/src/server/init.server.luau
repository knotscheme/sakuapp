--!strict
-- BOMB CLEANERS サーバー（フェーズ1：盤面・移動の検証・爆弾・爆風・箱・ダメージ）
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(RS:WaitForChild("Config"))
local Grid = require(RS:WaitForChild("Shared"):WaitForChild("Grid"))
local R = Config.Rule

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
}
type Bomb = { x: number, y: number, owner: Player, team: number, t: number }

local grid: { { number } } = Grid.generate()
local bombs: { [number]: Bomb } = {}
local blasts: { [number]: { t: number, owners: { Player }, teams: { number } } } = {}
local players: { [Player]: P } = {}

local function now(): number
	return os.clock()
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
	return { t = "init", grid = table.concat(rows), bombs = bl }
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
		bombs, blasts = {}, {}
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
	}
	players[plr] = p
	ev:FireClient(plr, snapshot())
	spawnAt(p)
end)

Players.PlayerRemoving:Connect(function(plr)
	players[plr] = nil
end)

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
	local allow = R.SPEED * dt * Config.Net.SLACK + Config.Net.SLACK_ADD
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

-- 爆弾を置く
ev.OnServerEvent:Connect(function(plr, msg: any)
	local p = players[plr]
	if not p or type(msg) ~= "table" then
		return
	end
	if msg.t == "bomb" then
		if p.down > 0 or p.bombs >= R.MAX_BOMBS then
			return
		end
		local cx, cy = Grid.round(p.x), Grid.round(p.y)
		local k = Grid.key(cx, cy)
		if bombs[k] or grid[cx][cy] ~= Grid.EMPTY then
			return
		end
		bombs[k] = { x = cx, y = cy, owner = plr, team = p.team, t = now() + R.FUSE }
		p.bombs += 1
		-- 置いた時に重なっていた人は、離れるまですり抜けられる
		for _, q in players do
			if Grid.overlaps(q.x, q.y, cx, cy) then
				q.pass[k] = true
			end
		end
		ev:FireAllClients({ t = "bomb", x = cx, y = cy, fuse = R.FUSE })
	end
end)

-- 爆発（誘爆もまとめて）
local function explode(first: number)
	local queue = { first }
	local cells: { { number } } = {}
	local boxes: { { number } } = {}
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
				for i = 1, R.BLAST_LEN do
					local cx, cy = b.x + d[1] * i, b.y + d[2] * i
					local v = grid[cx][cy]
					if v == Grid.WALL then
						break
					end
					addBlast(cx, cy, b)
					if v == Grid.BOX then
						grid[cx][cy] = Grid.EMPTY
						table.insert(boxes, { cx, cy })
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
	ev:FireAllClients({ t = "boom", bombs = blown, cells = cells, boxes = boxes, dur = R.BLAST_TIME })
end

local function hurt(p: P)
	p.hp -= 1
	p.inv = R.HIT_INVULN
	if p.hp <= 0 then
		-- 気絶（目を回す）→ 初期位置にもどる（フェーズ1はすぐにもどす）
		p.down = 1.2
		ev:FireAllClients({ t = "down", uid = p.plr.UserId })
	end
	ev:FireAllClients({ t = "hit", uid = p.plr.UserId, hp = p.hp })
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
	-- 爆風に当たったか（自分の爆風は当たる・味方の爆風は当たらない）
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
			-- まだ乗っている爆弾以外のすり抜けを消す
			for k in p.pass do
				local bx, by = k % 100, k // 100
				if not bombs[k] or not Grid.overlaps(p.x, p.y, bx, by) then
					p.pass[k] = nil
				end
			end
			if p.inv <= 0 then
				local e = blasts[Grid.key(Grid.round(p.x), Grid.round(p.y))]
				if e and e.t > t then
					for i, o in e.owners do
						if o == p.plr or e.teams[i] ~= p.team then
							hurt(p)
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
			table.insert(list, { p.plr.UserId, p.x, p.y, p.f, p.hp, if p.inv > 0 then 1 else 0, if p.down > 0 then 1 else 0 })
		end
		stateEv:FireAllClients(list)
	end
end)
