--!strict
-- 寿司を飛ばして届けろ：サーバー
-- 投げた結果はサーバーで計算しなおす（クライアントはゲージの位置と、わさびを使ったフレームだけ送る）
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local DSS = game:GetService("DataStoreService")

local Shared = RS:WaitForChild("Shared")
local Cfg = require(Shared:WaitForChild("Cfg"))
local Flight = require(Shared:WaitForChild("Flight"))
local World = require(script:WaitForChild("World"))

local ev = Instance.new("RemoteEvent")
ev.Name = "SF"
ev.Parent = RS

World.build()

-- セーブデータ
type Prof = { coins: number, best: number, arm: number, was: number, n: number, inv: { [string]: number }, gate: number, lane: number, noren: number, dday: number, streak: number, codes: { [string]: boolean } }
local store: DataStore? = nil
local bestStore: OrderedDataStore? = nil
pcall(function()
	store = DSS:GetDataStore("SF_v1")
	bestStore = DSS:GetOrderedDataStore("SF_best_v1")
end)
local profs: { [number]: Prof } = {}
local loaded: { [number]: boolean } = {}
local lastThrow: { [number]: number } = {}
local tapLog: { [number]: { number } } = {}

local function fresh(): Prof
	return { coins = 0, best = 0, arm = 0, was = 0, n = 0, inv = {}, gate = 1, lane = 0, noren = 0, dday = 0, streak = 0, codes = {} }
end

local function fix(d: any): Prof
	local p = fresh()
	local pa: any = p
	if type(d) == "table" then
		for k, v in pa do
			if type(d[k]) == type(v) then
				pa[k] = d[k]
			end
		end
	end
	p.arm = math.clamp(math.floor(p.arm), 0, Cfg.ARM_MAX)
	p.was = math.clamp(math.floor(p.was), 0, Cfg.WAS_MAX)
	-- ゲートができる前に遊んでいた人：もう届いたエリアまでは開けておく
	if type(d) == "table" and d.gate == nil then
		local _, ai = Cfg.areaAt(Cfg.LAUNCH.X + p.best)
		p.gate = ai
	end
	p.gate = math.clamp(math.floor(p.gate), 1, #Cfg.AREAS)
	p.lane = math.clamp(math.floor(p.lane), 0, Cfg.LANE_MAX)
	local inv = {}
	for k, v in p.inv do
		if type(k) == "string" and Cfg.parseKey(k) and type(v) == "number" and v > 0 then
			inv[k] = math.floor(v)
		end
	end
	p.inv = inv
	p.noren = math.max(0, math.floor(p.noren))
	p.streak = math.clamp(math.floor(p.streak), 0, 7)
	local cs = {}
	for k, v in p.codes do
		if type(k) == "string" and v == true then
			cs[k] = true
		end
	end
	p.codes = cs
	return p
end

local function laneList(p: Prof): { string }
	return Cfg.laneList(p.inv, p.lane)
end
local function mul(p: Prof): number
	return Cfg.norenMul(p.noren)
end
local function income(p: Prof): number
	return math.floor(Cfg.income(p.inv, p.lane) * mul(p))
end
local function today(): number
	return math.floor(os.time() / 86400)
end
local function addNeta(p: Prof, k: string, n: number)
	p.inv[k] = (p.inv[k] or 0) + n
end

-- お客さんのお礼：そのエリアのネタ（前ほど出やすい）
local function dropNeta(custI: number): string
	local _, ai = Cfg.areaAt(Cfg.CUST_X[custI])
	local pool = Cfg.POOL[ai] or Cfg.POOL[1]
	local tot = 0
	for i = 1, #pool do
		tot += Cfg.POOL_W[i] or 1
	end
	local r = math.random() * tot
	for i, id in pool do
		r -= Cfg.POOL_W[i] or 1
		if r <= 0 then
			return id
		end
	end
	return pool[1]
end

local function save(uid: number)
	local p = profs[uid]
	if not p or not loaded[uid] or not store then
		return
	end
	local st = store :: DataStore
	pcall(function()
		st:SetAsync("u_" .. uid, p)
	end)
end

local function stats(plr: Player)
	local p = profs[plr.UserId]
	local ls = plr:FindFirstChild("leaderstats")
	if not p or not ls then
		return
	end
	local b = ls:FindFirstChild("最長") :: IntValue?
	local c = ls:FindFirstChild("コイン") :: IntValue?
	if b then
		b.Value = math.floor(p.best)
	end
	if c then
		c.Value = p.coins
	end
end

local function send(plr: Player)
	local p = profs[plr.UserId]
	if p then
		ev:FireClient(plr, { t = "data", p = p, inc = income(p), mul = mul(p), td = today() })
		stats(plr)
	end
end

Players.PlayerAdded:Connect(function(plr)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local b = Instance.new("IntValue")
	b.Name = "最長"
	b.Parent = ls
	local c = Instance.new("IntValue")
	c.Name = "コイン"
	c.Parent = ls
	ls.Parent = plr
	local d: any = nil
	local ok = store == nil
	if store then
		local st = store :: DataStore
		for i = 1, 3 do
			local s, res = pcall(function()
				return st:GetAsync("u_" .. plr.UserId)
			end)
			if s then
				d, ok = res, true
				break
			end
			task.wait(i)
		end
	end
	if plr.Parent == nil then
		return
	end
	profs[plr.UserId] = fix(d)
	loaded[plr.UserId] = ok and store ~= nil
	send(plr)
	ev:FireClient(plr, { t = "top", l = World.topList() })
end)

Players.PlayerRemoving:Connect(function(plr)
	save(plr.UserId)
	profs[plr.UserId] = nil
	loaded[plr.UserId] = nil
	lastThrow[plr.UserId] = nil
	tapLog[plr.UserId] = nil
end)

task.spawn(function()
	while true do
		task.wait(60)
		for _, plr in Players:GetPlayers() do
			save(plr.UserId)
		end
	end
end)

game:BindToClose(function()
	for _, plr in Players:GetPlayers() do
		save(plr.UserId)
	end
end)

-- 全体ランキング（最長きょり）
task.spawn(function()
	while true do
		if bestStore then
			World.refreshTop(bestStore :: OrderedDataStore)
			ev:FireAllClients({ t = "top", l = World.topList() })
		end
		task.wait(60)
	end
end)

ev.OnServerEvent:Connect(function(plr: Player, m: any)
	local uid = plr.UserId
	local p = profs[uid]
	if type(m) ~= "table" or not p then
		return
	end
	if m.t == "throw" then
		local g = if type(m.g) == "number" and m.g == m.g then math.clamp(m.g, 0, 1) else 0.5
		local taps: { number } = {}
		if type(m.taps) == "table" then
			for i, f in m.taps do
				if i > 20 then
					break
				end
				if type(f) == "number" and f == f then
					table.insert(taps, math.floor(f))
				end
			end
		end
		local gx = Cfg.gateX(p.gate)
		local r = Flight.sim(p.arm, p.was, g, taps, gx)
		-- 連打よけ：飛んでいた時間くらいは間があいているはず
		local t = os.clock()
		if lastThrow[uid] and t - lastThrow[uid] < math.max(1.2, r.frames * Flight.DT * 0.7) then
			return
		end
		lastThrow[uid] = t
		local dc, pay = Flight.coins(r)
		dc = math.floor(dc * mul(p))
		pay = math.floor(pay * mul(p))
		p.coins += dc + pay
		-- お礼のネタ（ぴったりなら 2 つ）
		local got: { string } = {}
		if r.cust then
			for _ = 1, (if r.catchPerfect then 2 else 1) do
				local id = dropNeta(r.cust)
				-- たまに光るネタ
				local k = if math.random() < Cfg.GLOW_RATE * (if r.catchPerfect then 2 else 1) then Cfg.keyOf(id, 2) else id
				addNeta(p, k, 1)
				table.insert(got, k)
			end
		end
		p.n += 1
		local nb = r.dist > p.best
		if nb then
			p.best = r.dist
			if bestStore then
				local bs = bestStore :: OrderedDataStore
				local v = math.floor(p.best)
				task.spawn(function()
					pcall(function()
						bs:SetAsync(tostring(uid), v)
					end)
				end)
			end
		end
		World.serverBest(plr, p.best)
		ev:FireClient(plr, { t = "res", dist = r.dist, cust = r.cust, cp = r.catchPerfect, perfect = r.perfect, dc = dc, pay = pay, nb = nb, got = got, gate = r.gateHit })
		send(plr)
		-- ほかの人にも見せる（同じ手順で飛ばす）
		for _, o in Players:GetPlayers() do
			if o ~= plr then
				ev:FireClient(o, { t = "other", u = uid, arm = p.arm, was = p.was, g = g, taps = taps, cust = r.cust, gx = gx })
			end
		end
	elseif m.t == "buy" then
		if m.k == "arm" and p.arm < Cfg.ARM_MAX then
			local cost = Cfg.armCost(p.arm)
			if p.coins >= cost then
				p.coins -= cost
				p.arm += 1
			end
		elseif m.k == "lane" and p.lane < Cfg.LANE_MAX then
			local cost = Cfg.laneCost(p.lane)
			if p.coins >= cost then
				p.coins -= cost
				p.lane += 1
			end
		elseif m.k == "gate" and p.gate < #Cfg.AREAS then
			local cost = Cfg.GATE_COST[p.gate + 1]
			if p.coins >= cost then
				p.coins -= cost
				p.gate += 1
			end
		elseif m.k == "was" and p.was < Cfg.WAS_MAX then
			local cost = Cfg.wasCost(p.was)
			if p.coins >= cost then
				p.coins -= cost
				p.was += 1
			end
		end
		send(plr)
	elseif m.t == "tap" then
		-- レーンの寿司をつつく（1 秒に 8 回まで）
		local t = os.clock()
		local tl = tapLog[uid] or {}
		while tl[1] and t - tl[1] > 1 do
			table.remove(tl, 1)
		end
		if #tl >= 8 then
			return
		end
		table.insert(tl, t)
		tapLog[uid] = tl
		local id = if type(m.id) == "string" then m.id else ""
		if table.find(laneList(p), id) then
			local add = math.floor(Cfg.incOf(id) * Cfg.TAP_MUL * mul(p))
			p.coins += add
			ev:FireClient(plr, { t = "c", c = p.coins, inc = income(p) })
			stats(plr)
		end
	elseif m.t == "merge" then
		-- 3 つ合体で 1 つ上のランク
		local k = if type(m.k) == "string" then m.k else ""
		local id, tier = Cfg.parseKey(k)
		if id and tier < 2 and (p.inv[k] or 0) >= 3 then
			p.inv[k] -= 3
			if p.inv[k] <= 0 then
				p.inv[k] = nil
			end
			local nk = Cfg.keyOf(id, tier + 1)
			addNeta(p, nk, 1)
			ev:FireClient(plr, { t = "merged", k = nk })
		end
		send(plr)
	elseif m.t == "noren" then
		-- のれん分け
		if p.gate >= Cfg.NOREN_GATE then
			p.noren += 1
			p.coins, p.arm, p.was, p.gate, p.lane = 0, 0, 0, 1, 0
			ev:FireClient(plr, { t = "noren", lv = p.noren })
		end
		send(plr)
	elseif m.t == "daily" then
		local td = today()
		if p.dday ~= td then
			p.streak = if p.dday == td - 1 then (p.streak % 7) + 1 else 1
			p.dday = td
			local c = Cfg.dailyCoins(p.streak, income(p))
			p.coins += c
			local nk: string? = nil
			if p.streak == 7 then
				local pool = Cfg.POOL[p.gate] or Cfg.POOL[1]
				nk = Cfg.keyOf(pool[math.random(1, #pool)], 2)
				addNeta(p, nk :: string, 1)
			end
			ev:FireClient(plr, { t = "dailyOk", day = p.streak, c = c, k = nk })
		end
		send(plr)
	elseif m.t == "code" then
		local code = if type(m.c) == "string" then string.upper((string.gsub(m.c, "%s", ""))) else ""
		local cd = Cfg.CODES[code]
		if not cd then
			ev:FireClient(plr, { t = "codeRes", ok = false, msg = "そのコードはないよ" })
		elseif p.codes[code] then
			ev:FireClient(plr, { t = "codeRes", ok = false, msg = "もう使ったよ" })
		else
			p.codes[code] = true
			if cd.coins then
				p.coins += cd.coins
			end
			if cd.neta then
				addNeta(p, cd.neta, 1)
			end
			local msg = if cd.neta then Cfg.netaName(cd.neta) .. " をもらった！" else (cd.coins or 0) .. " コインもらった！"
			ev:FireClient(plr, { t = "codeRes", ok = true, msg = msg })
			send(plr)
		end
	end
end)

-- 回転レーンのかせぎ（1 秒ごと）
task.spawn(function()
	while true do
		task.wait(1)
		for _, plr in Players:GetPlayers() do
			local p = profs[plr.UserId]
			if p then
				local inc = income(p)
				if inc > 0 then
					p.coins += inc
					ev:FireClient(plr, { t = "c", c = p.coins, inc = inc })
					stats(plr)
				end
			end
		end
	end
end)
