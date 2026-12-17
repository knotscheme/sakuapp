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
type Prof = { coins: number, best: number, arm: number, was: number, n: number }
local store: DataStore? = nil
local bestStore: OrderedDataStore? = nil
pcall(function()
	store = DSS:GetDataStore("SF_v1")
	bestStore = DSS:GetOrderedDataStore("SF_best_v1")
end)
local profs: { [number]: Prof } = {}
local loaded: { [number]: boolean } = {}
local lastThrow: { [number]: number } = {}

local function fresh(): Prof
	return { coins = 0, best = 0, arm = 0, was = 0, n = 0 }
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
	return p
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
		ev:FireClient(plr, { t = "data", p = p })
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
		local r = Flight.sim(p.arm, p.was, g, taps)
		-- 連打よけ：飛んでいた時間くらいは間があいているはず
		local t = os.clock()
		if lastThrow[uid] and t - lastThrow[uid] < math.max(1.2, r.frames * Flight.DT * 0.7) then
			return
		end
		lastThrow[uid] = t
		local dc, pay = Flight.coins(r)
		p.coins += dc + pay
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
		ev:FireClient(plr, { t = "res", dist = r.dist, cust = r.cust, cp = r.catchPerfect, perfect = r.perfect, dc = dc, pay = pay, nb = nb })
		send(plr)
		-- ほかの人にも見せる（同じ手順で飛ばす）
		for _, o in Players:GetPlayers() do
			if o ~= plr then
				ev:FireClient(o, { t = "other", u = uid, arm = p.arm, was = p.was, g = g, taps = taps, cust = r.cust })
			end
		end
	elseif m.t == "buy" then
		if m.k == "arm" and p.arm < Cfg.ARM_MAX then
			local cost = Cfg.armCost(p.arm)
			if p.coins >= cost then
				p.coins -= cost
				p.arm += 1
			end
		elseif m.k == "was" and p.was < Cfg.WAS_MAX then
			local cost = Cfg.wasCost(p.was)
			if p.coins >= cost then
				p.coins -= cost
				p.was += 1
			end
		end
		send(plr)
	end
end)
