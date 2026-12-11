-- セーブデータ（DataStore）。Studio で「APIサービスへのStudioアクセス」がオフのときは保存せずに遊べる
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Eggs = require(Shared.Config.Eggs)
local Balance = require(Shared.Config.Balance)
local F = require(Shared.Formulas)

local PD = {}
PD.profiles = {} :: { [Player]: any }
PD.canSave = {} :: { [Player]: boolean }

local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore("MTR_PlayerData_v1")
end)

local function default()
	return {
		v = 2,
		coins = 1500,
		gems = 30,
		lv = 3,
		exp = 60,
		cls = "BeastTamer",
		-- 見た目（数字は 0 から。試作と同じ）
		av = { skin = 1, hair = "h1", hc = 1, face = "f3", eye = 0, outfit = "apprentice", ot = 0, hat = "none", cape = "none" },
		own = { apprentice = true, none = true },
		ownCls = { BeastTamer = true }, -- 買ったクラス（クラスの館でだけ買う・切りかえる）
		weapon = "novice",
		ownBook = { novice = true },
		up = { atk = 1, idle = 1, slot = 3, box = 30, egg = 12, hp = 1, def = 1, crit = 1, ougi = 1, dlen = 1, dreg = 1, edrop = 1, hspd = 1, bcoin = 1, mexp = 1, dspd = 1 }, -- hp・def：強化の体力・防御
		baits = { normal = 10, good = 3, super = 1, Fire = 0, Water = 0, Grass = 2, Light = 0, Dark = 0 },
		mons = {
			{ uid = 1, id = "slime_Grass", lv = 6, rank = 1 },
			{ uid = 2, id = "slime_Grass", lv = 3, rank = 1 },
			{ uid = 3, id = "wolf_Fire", lv = 4, rank = 1 },
			{ uid = 4, id = "turtle_Water", lv = 2, rank = 1 },
			{ uid = 5, id = "griffin_Light", lv = 2, rank = 1 },
		},
		party = { 1, 2, 3 },
		eggs = {},
		dex = { slime_Grass = true, wolf_Fire = true, turtle_Water = true, griffin_Light = true },
		dexGot = {}, -- 図鑑のダイヤを受け取ったモンスター
		nextUid = 6,
		lastSeen = 0,
		daily = { n = 0, last = "" }, -- デイリー報酬（何日目まで受け取ったか・最後に受け取った日）
		q = { d = "", b = 0, k = 0, h = 0, got = {} }, -- デイリークエストの進み
		best = {}, -- ダンジョン×難易度ごとの最高WAVE
		tickets = { xmas = 0 }, -- ガチャのチケット
		st = {}, -- 累計（hatch＝孵した数・fuse＝融合した数・boss＝倒したボスの数）。メインクエストで使う
		mq = 0, -- メインクエストを受け取った数
		mqv = 2, -- メインクエストの版（2＝7章×10のストーリー版）
		codes = {}, -- 使ったコード
		seenVer = "", -- お知らせを見たバージョン
		receipts = {}, -- 処理したダイヤ購入（同じ購入を2回数えないため。新しい50件）
		tut = 0, -- はじめての人のチュートリアル（99＝おわり。前から遊んでいる人は 99 にする）
	}
end

-- 古いセーブ（v1）に足りない項目を足す
local function migrate(d)
	local def = default()
	for k, v in def do
		if d[k] == nil then
			d[k] = v
		end
	end
	for k, v in def.av do
		if d.av[k] == nil then
			d.av[k] = v
		end
	end
	for k, v in def.up do
		if d.up[k] == nil then
			d.up[k] = v
		end
	end
	for k, v in def.baits do
		if d.baits[k] == nil then
			d.baits[k] = v
		end
	end
	if d.box then
		d.up.box = math.max(d.up.box, d.box)
		d.box = nil
	end
	for _, m in d.mons do
		m.rank = m.rank or 1
		m.lv = m.lv or 1
	end
	-- v1 のころに選んでいたクラスは持っていることにする
	d.ownCls[d.cls] = true
	d.v = 2
	return d
end
PD.default = default

function PD.load(plr: Player)
	local data = nil
	local ok = false
	if store then
		local s, res = pcall(function()
			return (store :: DataStore):GetAsync("u" .. plr.UserId)
		end)
		if s then
			ok = true
			data = res
		else
			warn("[MTR] セーブデータを読めませんでした（Studioなら、ゲーム設定→セキュリティ→「APIサービスへのStudioアクセスを有効化」）：", res)
		end
	end
	if type(data) == "table" and data.tut == nil then
		data.tut = 99 -- チュートリアルができる前から遊んでいる人には出さない
	end
	local d = if type(data) == "table" then migrate(data) else default()
	if (d.mqv or 0) < 2 then
		-- メインクエストがストーリー版（7章×10）になったので、最初からやり直す
		d.mq = 0
		d.mqv = 2
	end
	PD.profiles[plr] = d
	PD.canSave[plr] = ok
	return d
end

function PD.save(plr: Player)
	local d = PD.profiles[plr]
	if d then
		d.lastSeen = os.time()
	end
	if not d or not PD.canSave[plr] or not store then
		return
	end
	local s, err = pcall(function()
		(store :: DataStore):SetAsync("u" .. plr.UserId, d)
	end)
	if not s then
		warn("[MTR] 保存できませんでした：", err)
	end
end

-- 孵化器：空いていれば待っているたまごを入れて時間を始める
function PD.startEggs(d)
	-- 孵化器は番号つき（e.s＝1〜INCUBATORS）。前のデータで番号がない卵には空いている番号をつける
	local used = {}
	for _, e in d.eggs do
		if e.t0 and e.t0 > 0 and e.s and not used[e.s] and e.s >= 1 and e.s <= Eggs.inc(d) then
			used[e.s] = true
		elseif e.t0 and e.t0 > 0 then
			e.s = nil
		end
	end
	local function free(): number?
		for k = 1, Eggs.inc(d) do
			if not used[k] then
				return k
			end
		end
		return nil
	end
	for _, e in d.eggs do
		if e.t0 and e.t0 > 0 and not e.s then
			local k = free()
			if k then
				e.s, used[k] = k, true
			else
				-- 番号が足りない（ありえないはず）：途中までの時間を残して待ちにもどす
				e.p, e.t0 = math.max(0, os.time() - e.t0), 0
			end
		end
	end
	-- 空いた孵化器に自動では入れない（どの卵を温めるかはプレイヤーが H.place で決める）
end

-- たまごを足す。いっぱいならコインに
-- 共通ガチャチケット（どのガチャでも使える。tickets.any）を n 枚足す
function PD.addTix(d, n: number?)
	if not n or n <= 0 then
		return
	end
	d.tickets = d.tickets or {}
	d.tickets.any = (d.tickets.any or 0) + n
end

function PD.addEgg(d, rank: string, el: string): boolean
	if #d.eggs >= Eggs.cap(d) then
		d.coins += 100 * table.find(Eggs.order, rank)
		return false
	end
	table.insert(d.eggs, { uid = d.nextUid, r = rank, el = el, t0 = 0 })
	d.nextUid += 1
	PD.startEggs(d)
	return true
end

-- 放置の報酬：離れていた時間（上限 F.idleH 時間）× 1時間あたり 660 コイン × 放置効率
function PD.idleCoins(d): (number, number)
	if not d.lastSeen or d.lastSeen == 0 then
		return 0, 0
	end
	local vip = type(d.pass) == "table" and d.pass.vip == true -- VIP のパス：2倍・+12時間
	local hours = math.min((os.time() - d.lastSeen) / 3600, F.idleH(d.up.idle) + (if vip then 12 else 0))
	local c = math.floor(660 * F.idleR(d.up.idle) * (if vip then 2 else 1) * hours / 10 + 0.5) * 10
	return c, hours
end

function PD.addExp(d, n: number)
	d.exp += n
	while d.exp >= Balance.expNext(d.lv) do
		d.exp -= Balance.expNext(d.lv)
		d.lv += 1
	end
end

return PD
