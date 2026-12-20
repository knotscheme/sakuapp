--!strict
-- リモートの一元定義。
--  * 名前・方向・引数スキーマ・レート制限をここで宣言
--  * サーバー側 :on() は「型/範囲チェック → レート制限 → ハンドラ」の順で必ず通す
--  * RemoteFunction のハンドラは pcall で包み、エラー時も { ok=false } を返す
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = script.Parent.Parent
local Validate = require(Shared:WaitForChild("Validate"))
local RateLimiter = require(Shared:WaitForChild("RateLimiter"))

type Check = (any) -> boolean

-- 引数チェッカー
local A = {}
function A.int(lo: number?, hi: number?): Check
	return function(v)
		return Validate.int(v, lo, hi)
	end
end
function A.num(lo: number?, hi: number?): Check
	return function(v)
		return Validate.number(v, lo, hi)
	end
end
function A.str(maxLen: number?): Check
	return function(v)
		return Validate.string(v, maxLen)
	end
end
function A.vec(maxMag: number?): Check
	return function(v)
		return Validate.vector3(v, maxMag)
	end
end
function A.unit(): Check
	return Validate.unit
end
function A.bool(): Check
	return Validate.boolean
end
function A.tbl(maxKeys: number): Check
	return function(v)
		if typeof(v) ~= "table" then
			return false
		end
		local n = 0
		for _ in v do
			n += 1
			if n > maxKeys then
				return false
			end
		end
		return true
	end
end
function A.opt(f: Check): Check
	return function(v)
		return v == nil or f(v)
	end
end

export type Def = {
	kind: "event" | "function",
	dir: "c2s" | "s2c",
	args: { Check }?,
	rate: { number }?, -- { capacity, refillPerSec }
}

local Defs: { [string]: Def } = {
	-- クライアント → サーバー（問い合わせ：結果を返す）
	RequestRooms = { kind = "function", dir = "c2s", args = {}, rate = { 6, 2 } },
	JoinRoom = { kind = "function", dir = "c2s", args = { A.int(1, 64) }, rate = { 4, 1 } },
	CreateRoom = { kind = "function", dir = "c2s", args = { A.int(1, 64), A.int(1, 16), A.int(1, 16), A.str(16) }, rate = { 4, 1 } },
	SetReady = { kind = "function", dir = "c2s", args = { A.bool() }, rate = { 6, 2 } },
	LeaveRoom = { kind = "function", dir = "c2s", args = {}, rate = { 4, 1 } },
	StartNow = { kind = "function", dir = "c2s", args = {}, rate = { 3, 0.5 } },
	RollGacha = { kind = "function", dir = "c2s", args = { A.int(1, 10) }, rate = { 3, 1 } },
	EquipWeapon = { kind = "function", dir = "c2s", args = { A.str(32) }, rate = { 5, 2 } },
	GetProfile = { kind = "function", dir = "c2s", args = {}, rate = { 5, 1 } },
	GetOdds = { kind = "function", dir = "c2s", args = {}, rate = { 3, 0.5 } },
	UpdateSettings = { kind = "function", dir = "c2s", args = { A.tbl(8) }, rate = { 4, 1 } },
	CostumeAct = { kind = "function", dir = "c2s", args = { A.str(8), A.str(32) }, rate = { 6, 2 } },

	-- クライアント → サーバー（一方通行）
	Fire = { kind = "event", dir = "c2s", args = { A.vec(100000), A.unit(), A.int(0, 2 ^ 30) }, rate = { 20, 14 } },
	Reload = { kind = "event", dir = "c2s", args = {}, rate = { 4, 2 } },
	UseSpecial = { kind = "event", dir = "c2s", args = { A.vec(100000), A.unit() }, rate = { 3, 0.5 } },
	SendStamp = { kind = "event", dir = "c2s", args = { A.int(1, 16) }, rate = { 3, 0.5 } },

	-- サーバー → クライアント
	RoomsChanged = { kind = "event", dir = "s2c" },
	MyRoom = { kind = "event", dir = "s2c" },
	MatchState = { kind = "event", dir = "s2c" },
	Scoreboard = { kind = "event", dir = "s2c" },
	ShotFx = { kind = "event", dir = "s2c" },
	HitConfirm = { kind = "event", dir = "s2c" },
	Damaged = { kind = "event", dir = "s2c" },
	KOFeed = { kind = "event", dir = "s2c" },
	Respawned = { kind = "event", dir = "s2c" },
	Stamp = { kind = "event", dir = "s2c" },
	ProfileChanged = { kind = "event", dir = "s2c" },
	AmmoChanged = { kind = "event", dir = "s2c" },
	Notice = { kind = "event", dir = "s2c" },
	OpenHost = { kind = "event", dir = "s2c" },
	SpecialGauge = { kind = "event", dir = "s2c" },
	SpecialFx = { kind = "event", dir = "s2c" },
	MatchEvent = { kind = "event", dir = "s2c" },
	Progress = { kind = "event", dir = "s2c" },
	PassState = { kind = "event", dir = "s2c" },
	LobbyFx = { kind = "event", dir = "s2c" },
	ProgressEvent = { kind = "event", dir = "s2c" },
}

local RemoteRegistry = {
	Defs = Defs,
	A = A,
	FOLDER = "PastelRemotes",
}

local function checkArgs(def: Def, args: { any }, n: number): boolean
	local spec = def.args or {}
	if n > #spec then
		return false -- 余計な引数は拒否
	end
	for i, f in spec do
		if not f(args[i]) then
			return false
		end
	end
	return true
end
RemoteRegistry.checkArgs = checkArgs

----------------------------------------------------------------- サーバー
export type ServerNet = {
	on: (self: ServerNet, name: string, fn: (Player, ...any) -> any) -> (),
	fire: (self: ServerNet, plr: any, name: string, ...any) -> (),
	fireList: (self: ServerNet, list: { any }, name: string, ...any) -> (),
	fireAll: (self: ServerNet, name: string, ...any) -> (),
	forget: (self: ServerNet, plr: any) -> (),
	rejects: { [number]: number },
}

function RemoteRegistry.server(): ServerNet
	assert(RunService:IsServer(), "server only")
	local folder = ReplicatedStorage:FindFirstChild(RemoteRegistry.FOLDER)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = RemoteRegistry.FOLDER
		folder.Parent = ReplicatedStorage
	end
	local objs: { [string]: Instance } = {}
	local limiters: { [string]: any } = {}
	for name, def in Defs do
		local o = Instance.new(def.kind == "function" and "RemoteFunction" or "RemoteEvent")
		o.Name = name
		o.Parent = folder
		objs[name] = o
		if def.rate then
			limiters[name] = RateLimiter.new(def.rate[1], def.rate[2])
		end
	end

	local net = { rejects = {} } :: any

	local function reject(plr: Player, name: string, why: string)
		local id = plr.UserId
		net.rejects[id] = (net.rejects[id] or 0) + 1
		if net.rejects[id] % 50 == 1 then
			warn(("[Remote] reject %s from %s: %s (total %d)"):format(name, plr.Name, why, net.rejects[id]))
		end
	end

	function net:on(name: string, fn: (Player, ...any) -> any)
		local def = assert(Defs[name], "unknown remote " .. name)
		assert(def.dir == "c2s", name .. " is not client->server")
		local lim = limiters[name]
		if def.kind == "function" then
			(objs[name] :: RemoteFunction).OnServerInvoke = function(plr: Player, ...)
				local n = select("#", ...)
				local args = { ... }
				if lim and not lim:allow(plr) then
					reject(plr, name, "rate")
					return { ok = false, err = "RATE_LIMITED" }
				end
				if not checkArgs(def, args, n) then
					reject(plr, name, "args")
					return { ok = false, err = "BAD_INPUT" }
				end
				local ok, res = pcall(fn, plr, table.unpack(args, 1, n))
				if not ok then
					warn("[Remote] " .. name .. " error: " .. tostring(res))
					return { ok = false, err = "SERVER_ERROR" }
				end
				return res
			end
		else
			(objs[name] :: RemoteEvent).OnServerEvent:Connect(function(plr: Player, ...)
				local n = select("#", ...)
				local args = { ... }
				if lim and not lim:allow(plr) then
					reject(plr, name, "rate")
					return
				end
				if not checkArgs(def, args, n) then
					reject(plr, name, "args")
					return
				end
				local ok, err = pcall(fn, plr, table.unpack(args, 1, n))
				if not ok then
					warn("[Remote] " .. name .. " error: " .. tostring(err))
				end
			end)
		end
	end

	function net:fire(plr: Player, name: string, ...)
		local def = Defs[name]
		assert(def and def.dir == "s2c", "bad s2c " .. name)
		if plr and plr.Parent then
			(objs[name] :: RemoteEvent):FireClient(plr, ...)
		end
	end

	function net:fireList(list: { Player }, name: string, ...)
		for _, p in list do
			net:fire(p, name, ...)
		end
	end

	function net:fireAll(name: string, ...)
		local def = Defs[name]
		assert(def and def.dir == "s2c", "bad s2c " .. name)
		;(objs[name] :: RemoteEvent):FireAllClients(...)
	end

	function net:forget(plr: Player)
		for _, lim in limiters do
			lim:forget(plr)
		end
		net.rejects[plr.UserId] = nil
	end

	return net
end

-- テスト用：送信を記録するだけの偽ネット
function RemoteRegistry.fake(): any
	local net = { sent = {}, handlers = {} }
	function net:on(name, fn)
		self.handlers[name] = fn
	end
	function net:fire(plr, name, ...)
		table.insert(self.sent, { to = plr, name = name, args = { ... } })
	end
	function net:fireList(list, name, ...)
		for _, p in list do
			self:fire(p, name, ...)
		end
	end
	function net:fireAll(name, ...)
		table.insert(self.sent, { to = "all", name = name, args = { ... } })
	end
	function net:forget() end
	function net:count(name, to)
		local n = 0
		for _, s in self.sent do
			if s.name == name and (to == nil or s.to == to) then
				n += 1
			end
		end
		return n
	end
	function net:last(name, to)
		for i = #self.sent, 1, -1 do
			local s = self.sent[i]
			if s.name == name and (to == nil or s.to == to) then
				return table.unpack(s.args)
			end
		end
		return nil
	end
	return net
end

----------------------------------------------------------------- クライアント
function RemoteRegistry.client(): any
	local folder = ReplicatedStorage:WaitForChild(RemoteRegistry.FOLDER)
	local net = {}
	local function get(name: string): Instance
		assert(Defs[name], "unknown remote " .. name)
		return folder:WaitForChild(name)
	end
	-- 結果が必ずテーブルで返る invoke
	function net:invoke(name: string, ...): { [string]: any }
		local args = table.pack(...)
		local ok, res = pcall(function()
			return (get(name) :: RemoteFunction):InvokeServer(table.unpack(args, 1, args.n))
		end)
		if not ok or typeof(res) ~= "table" then
			return { ok = false, err = "NETWORK" }
		end
		return res
	end
	function net:send(name: string, ...)
		(get(name) :: RemoteEvent):FireServer(...)
	end
	function net:on(name: string, fn: (...any) -> ())
		return (get(name) :: RemoteEvent).OnClientEvent:Connect(fn)
	end
	return net
end

return RemoteRegistry
