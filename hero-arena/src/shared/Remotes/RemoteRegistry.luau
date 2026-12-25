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
	-- クライアント → サーバー（問い合わせ）
	GetProfile = { kind = "function", dir = "c2s", args = {}, rate = { 5, 1 } },
	SelectJob = { kind = "function", dir = "c2s", args = { A.str(16) }, rate = { 5, 2 } },
	-- へや：つくる(へや番号, ステージ, 人数, NPCで うめる) / 入る / ぬける / じゅんび / スタート
	RoomCreate = { kind = "function", dir = "c2s", args = { A.int(1, 12), A.str(16), A.int(2, 4), A.bool(), A.opt(A.int(1, 3)), A.opt(A.bool()), A.opt(A.bool()), A.opt(A.bool()), A.opt(A.bool()), A.opt(A.bool()) }, rate = { 4, 1 } },
	RoomTeam = { kind = "function", dir = "c2s", args = { A.int(1, 2) }, rate = { 6, 2 } }, -- 2対2：赤・青の チームを うつる
	RoomJoin = { kind = "function", dir = "c2s", args = { A.int(1, 12) }, rate = { 5, 1 } },
	RoomPeople = { kind = "function", dir = "c2s", args = {}, rate = { 5, 1 } }, -- よべる 人の 一覧
	RoomInvite = { kind = "function", dir = "c2s", args = { A.int() }, rate = { 8, 1 } }, -- サーバーに いる 人を へやに よぶ
	RoomLeave = { kind = "function", dir = "c2s", args = {}, rate = { 5, 1 } },
	RoomReady = { kind = "function", dir = "c2s", args = { A.bool() }, rate = { 6, 2 } },
	RoomStart = { kind = "function", dir = "c2s", args = {}, rate = { 4, 1 } },
	BuyAura = { kind = "function", dir = "c2s", args = { A.str(16) }, rate = { 4, 1 } },
	BuyRun = { kind = "function", dir = "c2s", args = { A.str(8) }, rate = { 3, 1 } }, -- ダイヤで 報酬 +1回
	BuyEvo = { kind = "function", dir = "c2s", args = { A.str(16) }, rate = { 3, 1 } }, -- 進化アバター
	PassBuy = { kind = "function", dir = "c2s", args = {}, rate = { 3, 0.5 } }, -- シーズンパスを ダイヤで 買う
	PassClaim = { kind = "function", dir = "c2s", args = { A.str(4), A.int(0, 30) }, rate = { 8, 3 } }, -- ごほうびを もらう（"all" で まとめて）
	MasteryEquip = { kind = "function", dir = "c2s", args = { A.str(16), A.str(8), A.int(2, 10) }, rate = { 6, 2 } }, -- 熟練度の 称号・色ちがいを つける／はずす
	EquipEvo = { kind = "function", dir = "c2s", args = { A.str(16), A.bool() }, rate = { 5, 2 } },
	EquipAura = { kind = "function", dir = "c2s", args = { A.str(16) }, rate = { 5, 2 } },
	BuyNumber = { kind = "function", dir = "c2s", args = { A.str(16) }, rate = { 4, 1 } },
	EquipNumber = { kind = "function", dir = "c2s", args = { A.str(16) }, rate = { 5, 2 } },
	SetMusic = { kind = "function", dir = "c2s", args = { A.bool() }, rate = { 5, 1 } },
	PetEquip = { kind = "function", dir = "c2s", args = { A.str(16) }, rate = { 6, 2 } }, -- ""＝お留守番
	PetBuy = { kind = "function", dir = "c2s", args = { A.str(16) }, rate = { 3, 1 } },
	PetEgg = { kind = "function", dir = "c2s", args = { A.str(16), A.str(16) }, rate = { 3, 1 } }, -- たまごを 買う（2つめ＝えらんだ 中身、なければ ""）
	PetHatch = { kind = "function", dir = "c2s", args = {}, rate = { 3, 1 } },
	PetStroke = { kind = "function", dir = "c2s", args = {}, rate = { 6, 1 } }, -- なでた
	PetRide = { kind = "function", dir = "c2s", args = { A.bool() }, rate = { 5, 2 } }, -- 進化した ペットに 乗る・おりる（ロビーだけ）
	PetUp = { kind = "event", dir = "s2c" }, -- なつき度の レベル・たまごが かえる
	SetPets = { kind = "function", dir = "c2s", args = { A.bool() }, rate = { 5, 1 } }, -- ほかの 人の ペットを 見る
	SetCam3D = { kind = "function", dir = "c2s", args = { A.bool() }, rate = { 5, 1 } },
	SetShake = { kind = "function", dir = "c2s", args = { A.bool() }, rate = { 5, 1 } },
	TutorialDone = { kind = "function", dir = "c2s", args = {}, rate = { 3, 1 } },
	GuideStart = { kind = "function", dir = "c2s", args = { A.str(16) }, rate = { 3, 1 } },
	NewsSeen = { kind = "function", dir = "c2s", args = {}, rate = { 3, 1 } },
	OfferSeen = { kind = "function", dir = "c2s", args = {}, rate = { 3, 1 } },
	IntroDone = { kind = "function", dir = "c2s", args = {}, rate = { 3, 1 } },
	GuideFriend = { kind = "function", dir = "c2s", args = {}, rate = { 3, 1 } },
	DoEmote = { kind = "function", dir = "c2s", args = { A.str(12) }, rate = { 3, 1 } },
	ClaimQuest = { kind = "function", dir = "c2s", args = { A.str(16) }, rate = { 5, 1 } },
	ClaimDaily = { kind = "function", dir = "c2s", args = { A.str(16) }, rate = { 5, 1 } }, -- ログインボーナス・ミッション
	StoryStart = { kind = "function", dir = "c2s", args = { A.str(16), A.int(1, 7), A.opt(A.int(1, 3)) }, rate = { 3, 1 } },
	GachaPull = { kind = "function", dir = "c2s", args = { A.str(8), A.opt(A.str(8)) }, rate = { 4, 1 } },
	GachaPity = { kind = "function", dir = "c2s", args = { A.str(16) }, rate = { 3, 1 } },
	GiftList = { kind = "function", dir = "c2s", args = { A.str(16) }, rate = { 4, 1 } }, -- おなじ サーバーの フレンド
	GiftEvo = { kind = "function", dir = "c2s", args = { A.str(16), A.str(16) }, rate = { 2, 0.5 } },
	OwnRain = { kind = "function", dir = "c2s", args = {}, rate = { 2, 0.5 } },
	ShopBuy = { kind = "function", dir = "c2s", args = { A.str(16) }, rate = { 4, 1 } },
	GachaEquip = { kind = "function", dir = "c2s", args = { A.str(8), A.str(16) }, rate = { 6, 2 } },
	-- ひみつの コード（入力）
	RedeemCode = { kind = "function", dir = "c2s", args = { A.str(32) }, rate = { 3, 0.2 } },
	-- クライアントの エラー報告（しんだん用）
	ClientLog = { kind = "event", dir = "c2s", args = { A.str(400) }, rate = { 6, 0.3 } },
	GetRooms = { kind = "function", dir = "c2s", args = {}, rate = { 4, 1 } },
	-- 日替わりレイド：ようす / さんか(true) ・ やめる(false)
	RaidInfo = { kind = "function", dir = "c2s", args = {}, rate = { 4, 1 } },
	RaidJoin = { kind = "function", dir = "c2s", args = { A.bool() }, rate = { 4, 1 } },
	-- スライム・ラッシュ（コインかせぎ）：ようす / さんか(true) ・ やめる(false)
	FarmInfo = { kind = "function", dir = "c2s", args = {}, rate = { 4, 1 } },
	FarmJoin = { kind = "function", dir = "c2s", args = { A.bool() }, rate = { 4, 1 } },
	-- すぐ遊ぶ（true = 列に 入る / false = やめる）
	QuickPlay = { kind = "function", dir = "c2s", args = { A.bool() }, rate = { 4, 1 } },
	-- ランク戦の ようす（自分の BP・上位）
	AdminDo = { kind = "function", dir = "c2s", args = { A.str(8), A.opt(A.str(420)), A.opt(A.bool()) }, rate = { 6, 1.5 } }, -- 管理者メニュー
	ClanInfo = { kind = "function", dir = "c2s", args = {}, rate = { 3, 0.5 } },
	ClanCreate = { kind = "function", dir = "c2s", args = { A.str(48), A.str(16), A.int(1, 8) }, rate = { 3, 0.2 } },
	ClanJoin = { kind = "function", dir = "c2s", args = { A.str(12) }, rate = { 4, 0.3 } },
	ClanLeave = { kind = "function", dir = "c2s", args = {}, rate = { 2, 0.2 } },
	ClanKick = { kind = "function", dir = "c2s", args = { A.int(1) }, rate = { 4, 0.5 } },
	GetRanking = { kind = "function", dir = "c2s", args = {}, rate = { 3, 0.5 } },

	-- クライアント → サーバー（一方通行）
	-- Attack(わざ, むき, 番号)
	Attack = { kind = "event", dir = "c2s", args = { A.str(12), A.int(-1, 1), A.int(0, 2 ^ 30) }, rate = { 14, 9 } },
	Face = { kind = "event", dir = "c2s", args = { A.int(-1, 1) }, rate = { 20, 15 } },
	-- ガード（true = かまえる / false = とく）
	Guard = { kind = "event", dir = "c2s", args = { A.bool() }, rate = { 20, 12 } },
	-- 空中ジャンプの 見た目（ほかの 人にも 星座を 見せる）
	AirJump = { kind = "event", dir = "c2s", args = {}, rate = { 8, 4 } },
	-- リザルトの OK（おした 人から ロビーへ）
	ResultsOk = { kind = "event", dir = "c2s", args = {}, rate = { 3, 1 } },
	-- 観戦を やめて ロビーへ（ストックが なくなった あと）
	LeaveSpectate = { kind = "event", dir = "c2s", args = {}, rate = { 3, 1 } },
	Practice = { kind = "function", dir = "c2s", args = { A.bool(), A.opt(A.str(16)) }, rate = { 3, 1 } }, -- 練習部屋に 入る・出る
	PracticeSet = { kind = "function", dir = "c2s", args = { A.str(8), A.opt(A.int(1, 4)) }, rate = { 8, 1 } },
	QuitMatch = { kind = "function", dir = "c2s", args = {}, rate = { 3, 1 } },

	-- サーバー → クライアント
	Swing = { kind = "event", dir = "s2c" }, -- だれかが わざを だした（見た目用）
	AirJumpFx = { kind = "event", dir = "s2c" }, -- だれかの 空中ジャンプ（見た目用）
	PowerEnd = { kind = "event", dir = "s2c" }, -- へんしんの おわり（鎧が われる）
	AdminSay = { kind = "event", dir = "s2c" }, -- 拡声器
	AdminFire = { kind = "event", dir = "s2c" }, -- 花火
	Drops = { kind = "event", dir = "s2c" }, -- ロビーに コイン・ダイヤが おちた
	Item = { kind = "event", dir = "s2c" }, -- 対戦中の アイテム（おちる・ひろった・われた）
	Hazard = { kind = "event", dir = "s2c" }, -- ステージの 仕掛け（予告 → うごく）
	DropGot = { kind = "event", dir = "s2c" }, -- だれかが ひろった
	WeekResult = { kind = "event", dir = "s2c" }, -- 週間ランキング：前の 週の けっか
	PassUp = { kind = "event", dir = "s2c" }, -- パスの ポイントが ふえた
	MasteryUp = { kind = "event", dir = "s2c" }, -- 熟練度が ふえた
	BossAwake = { kind = "event", dir = "s2c" }, -- ストーリーの ボスが 覚醒した・もどった
	EvoIntro = { kind = "event", dir = "s2c" }, -- 最終ステージ：進化した すがたで たたかう
	UltFreeze = { kind = "event", dir = "s2c" }, -- 奥義の 時間停止
	Emote = { kind = "event", dir = "s2c" }, -- だれかの ちょうはつ・スタンプ
	GachaNews = { kind = "event", dir = "s2c" }, -- だれかが ★5 を 当てた
	HitFx = { kind = "event", dir = "s2c" }, -- 当たった
	GuardFx = { kind = "event", dir = "s2c" }, -- ガードの かまえ・うけ・ブレイク
	Launch = { kind = "event", dir = "s2c" }, -- あなたが 吹っとぶ（速さ・ひるみ）
	Proj = { kind = "event", dir = "s2c" }, -- とびどうぐ（出る／きえる）
	KO = { kind = "event", dir = "s2c" },
	Respawn = { kind = "event", dir = "s2c" },
	Fighters = { kind = "event", dir = "s2c" }, -- %・ストックの 一覧
	MatchState = { kind = "event", dir = "s2c" },
	RoomInvited = { kind = "event", dir = "s2c" }, -- へやに よばれた
	Rooms = { kind = "event", dir = "s2c" }, -- へやの 一覧
	MyRoom = { kind = "event", dir = "s2c" }, -- じぶんの へや（nil = 入っていない）
	Results = { kind = "event", dir = "s2c" },
	ProfileChanged = { kind = "event", dir = "s2c" },
	Notice = { kind = "event", dir = "s2c" },
	GiantFx = { kind = "event", dir = "s2c" }, -- 巨大戦：巨大化・たおれた
	RaidFx = { kind = "event", dir = "s2c" }, -- レイドボスの よこく・こうげき・ぼうそう
	RaidQueue = { kind = "event", dir = "s2c" }, -- レイドの まち人数
	FarmFx = { kind = "event", dir = "s2c" }, -- スライムに 当たった・たおした
	FarmQueue = { kind = "event", dir = "s2c" }, -- スライム・ラッシュの まち人数
	Queue = { kind = "event", dir = "s2c" }, -- すぐ遊ぶの まち人数
	Dbg = { kind = "event", dir = "s2c" }, -- 作者だけの しんだん表示
}

local RemoteRegistry = {
	Defs = Defs,
	A = A,
	FOLDER = "HeroRemotes",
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
		if net.onReject then
			pcall(net.onReject, plr, name, why)
		end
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
