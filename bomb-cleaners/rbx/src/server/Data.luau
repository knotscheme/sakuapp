--!strict
-- セーブデータ（DataStore）。読めなかった人のデータは上書きしない
local DSS = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))

local M = {}

export type Profile = {
	coins: number,
	own: { [string]: boolean }, -- 雇ったキャラ
	lv: { [string]: number },
	sel: string, -- 使うキャラ
	sp: string, -- 使う必殺技
	spu: { [string]: boolean }, -- 解放した必殺技
	st: { [string]: { best: number, time: number, s: number } }, -- ストーリーのクリア記録（s は星の数 1〜3）
	sr: { [string]: boolean }, -- 星の報酬を受け取った（"<キャラ>:<星数>"）
	ac: { [string]: number }, -- 実績のカウント
	ag: { [string]: boolean }, -- 受け取った実績
	tut: boolean, -- チュートリアルを終えた
	cfg: { b: number, s: number }, -- 音量（0〜10）
	wk: { w: number, ko: number, win: number }, -- 週間ランキング用（週番号と数）
	rc: { string }, -- 処理した購入（同じ購入を2回足さないため）
	sb: boolean, -- スターターパックを買った
	sku: { [string]: boolean }, -- 持っているスキン
	bsu: { [string]: boolean }, -- 持っているボムの着せかえ
	bs: string, -- つけているボム（"" ならいつものボム）
	cd: { [string]: boolean }, -- 使ったコード
	sk: { [string]: string }, -- キャラごとに着ているスキン（キャラID → スキンID）
	dm: { day: number, c: { [string]: number }, got: { [string]: boolean } }, -- デイリーミッション
	lb: { day: number, n: number }, -- ログインボーナス（最後にもらった日・何日目）
	rk: { lv: number, xp: number }, -- リーダーランク
	bp: { [string]: number }, -- 強化ボードのポイント（キャラごと）
	bn: { [string]: { [string]: boolean } }, -- 強化ボードで開けたマス（キャラ → マス番号の文字）
	bf: { [string]: string }, -- 先に開けた奥義のマス（"o1"/"o2"。対戦ではこちらだけ効く）
	gp: number, -- ガチャ：前の大当たりから引いた回数（天井用）
	gm: number, -- ガチャメダル
	dia: number, -- ダイヤ
	gt: number, -- ガチャチケット
	gf: number, -- 無料で引いた日
	su: number, -- ステップアップの今のステップ
	gh: { any }, -- 引いた記録（新しい順）
	pzb: { d: number, n: number }?, -- 広場の的あて：今日のベスト
}

local store: DataStore? = nil
pcall(function()
	store = DSS:GetDataStore("BC_v1")
end)

local profiles: { [number]: Profile } = {}
local ok: { [number]: boolean } = {} -- 読めた（保存してよい）
local dirty: { [number]: boolean } = {}

local function fresh(): Profile
	return { coins = 0, own = { minato = true }, lv = { minato = 1 }, sel = "minato", sp = "burst", spu = { burst = true }, st = {}, dm = { day = 0, c = {}, got = {} }, lb = { day = 0, n = 0 }, rk = { lv = 1, xp = 0 }, sr = {}, ac = {}, ag = {}, tut = false, cfg = { b = 10, s = 10 }, wk = { w = 0, ko = 0, win = 0 }, rc = {}, sb = false, sku = {}, sk = {}, bsu = {}, bs = "", cd = {}, bp = {}, bn = {}, bf = {}, gp = 0, gm = 0, dia = 0, gt = 0, gf = 0, su = 1, gh = {} }
end

-- 足りない項目をうめる（あとで項目が増えても大丈夫なように）
local function fix(d: any): Profile
	local p = fresh()
	if type(d) ~= "table" then
		return p
	end
	if type(d.coins) == "number" then
		p.coins = math.max(0, math.floor(d.coins))
	end
	if type(d.own) == "table" then
		for k, v in d.own do
			if type(k) == "string" and v == true then
				p.own[k] = true
			end
		end
	end
	if type(d.lv) == "table" then
		for k, v in d.lv do
			if type(k) == "string" and type(v) == "number" then
				p.lv[k] = math.clamp(math.floor(v), 1, 99)
			end
		end
	end
	if type(d.spu) == "table" then
		for k, v in d.spu do
			if type(k) == "string" and v == true then
				p.spu[k] = true
			end
		end
	end
	if type(d.st) == "table" then
		for k, v in d.st do
			if type(k) == "string" and type(v) == "table" and type(v.best) == "number" then
				p.st[k] = { best = v.best, time = if type(v.time) == "number" then v.time else 0, s = if type(v.s) == "number" then math.clamp(math.floor(v.s), 1, 3) else 1 }
			end
		end
	end
	if type(d.dm) == "table" and type(d.dm.day) == "number" then
		p.dm.day = d.dm.day
		if type(d.dm.c) == "table" then
			for k, v in d.dm.c do
				if type(k) == "string" and type(v) == "number" then
					p.dm.c[k] = math.max(0, math.floor(v))
				end
			end
		end
		if type(d.dm.got) == "table" then
			for k, v in d.dm.got do
				if type(k) == "string" and v == true then
					p.dm.got[k] = true
				end
			end
		end
	end
	if type(d.lb) == "table" and type(d.lb.day) == "number" and type(d.lb.n) == "number" then
		p.lb.day = d.lb.day
		p.lb.n = math.clamp(math.floor(d.lb.n), 0, 7)
	end
	if type(d.rk) == "table" and type(d.rk.lv) == "number" and type(d.rk.xp) == "number" then
		p.rk.lv = math.clamp(math.floor(d.rk.lv), 1, 99)
		p.rk.xp = math.max(0, math.floor(d.rk.xp))
	end
	for _, f in { "sr", "ag" } do
		if type(d[f]) == "table" then
			for k, v in d[f] do
				if type(k) == "string" and v == true then
					(p :: any)[f][k] = true
				end
			end
		end
	end
	if type(d.ac) == "table" then
		for k, v in d.ac do
			if type(k) == "string" and type(v) == "number" then
				p.ac[k] = math.max(0, math.floor(v))
			end
		end
	end
	p.tut = d.tut == true
	p.sb = d.sb == true
	if type(d.rc) == "table" then
		for _, v in d.rc do
			if type(v) == "string" then
				table.insert(p.rc, v)
			end
		end
	end
	if type(d.wk) == "table" and type(d.wk.w) == "number" and type(d.wk.ko) == "number" and type(d.wk.win) == "number" then
		p.wk = { w = d.wk.w, ko = math.max(0, math.floor(d.wk.ko)), win = math.max(0, math.floor(d.wk.win)) }
	end
	if type(d.cfg) == "table" and type(d.cfg.b) == "number" and type(d.cfg.s) == "number" then
		p.cfg = { b = math.clamp(math.floor(d.cfg.b), 0, 10), s = math.clamp(math.floor(d.cfg.s), 0, 10) }
	end
	if type(d.sku) == "table" then
		for k, v in d.sku do
			if type(k) == "string" and v == true then
				p.sku[k] = true
			end
		end
	end
	if type(d.bsu) == "table" then
		for k, v in d.bsu do
			if type(k) == "string" and v == true then
				p.bsu[k] = true
			end
		end
	end
	if type(d.cd) == "table" then
		for k, v in d.cd do
			if type(k) == "string" and v == true then
				p.cd[k] = true
			end
		end
	end
	if type(d.bs) == "string" and p.bsu[d.bs] then
		p.bs = d.bs
	end
	if type(d.sk) == "table" then
		for k, v in d.sk do
			if type(k) == "string" and type(v) == "string" and p.sku[v] then
				p.sk[k] = v
			end
		end
	end
	if type(d.sel) == "string" and p.own[d.sel] then
		p.sel = d.sel
	end
	if type(d.sp) == "string" and p.spu[d.sp] then
		p.sp = d.sp
	end
	if type(d.bp) == "table" then
		for k, v in d.bp do
			if type(k) == "string" and type(v) == "number" then
				p.bp[k] = math.clamp(math.floor(v), 0, 9999)
			end
		end
	end
	if type(d.bn) == "table" then
		for k, v in d.bn do
			if type(k) == "string" and type(v) == "table" then
				local t = {}
				for id, on in v do
					if on == true and tonumber(id) then
						t[tostring(id)] = true
					end
				end
				p.bn[k] = t
			end
		end
	end
	if type(d.gp) == "number" then
		p.gp = math.clamp(math.floor(d.gp), 0, 9999)
	end
	if type(d.dia) == "number" then
		p.dia = math.clamp(math.floor(d.dia), 0, 9999999)
	end
	if type(d.gt) == "number" then
		p.gt = math.clamp(math.floor(d.gt), 0, 99999)
	end
	if type(d.gf) == "number" then
		p.gf = math.floor(d.gf)
	end
	if type(d.su) == "number" then
		p.su = math.clamp(math.floor(d.su), 1, 5)
	end
	if type(d.gh) == "table" then
		local h = {}
		for _, e in d.gh do
			if type(e) == "table" and type(e.id) == "string" and type(e.r) == "number" and #h < 50 then
				table.insert(h, { id = e.id, r = e.r })
			end
		end
		p.gh = h
	end
	if type(d.gm) == "number" then
		p.gm = math.clamp(math.floor(d.gm), 0, 999999)
	end
	if type(d.bf) == "table" then
		for k, v in d.bf do
			if type(k) == "string" and (v == "o1" or v == "o2") then
				p.bf[k] = v
			end
		end
	end
	for k in p.own do
		p.lv[k] = p.lv[k] or 1
		p.bp[k] = p.bp[k] or Config.Upg.START_PT
		p.bn[k] = p.bn[k] or {}
	end
	return p
end

function M.load(plr: Player): Profile
	local uid = plr.UserId
	local d: any = nil
	local good = false
	if store then
		for i = 1, 3 do
			local s, res = pcall(function()
				return (store :: DataStore):GetAsync("u_" .. uid)
			end)
			if s then
				d, good = res, true
				break
			end
			task.wait(i)
		end
	end
	local p = fix(d)
	if plr.Parent == nil then
		return p -- 読みこみ中に抜けた：残さない（あとで古いデータで上書きしないように）
	end
	profiles[uid] = p
	ok[uid] = good
	return p
end

function M.get(uid: number): Profile?
	return profiles[uid]
end

function M.touch(uid: number)
	dirty[uid] = true
end

function M.save(uid: number): boolean
	local p = profiles[uid]
	if not p or not ok[uid] or not store then
		return false
	end
	dirty[uid] = nil
	local good = pcall(function()
		(store :: DataStore):SetAsync("u_" .. uid, p)
	end)
	if not good and profiles[uid] == p then
		dirty[uid] = true -- 失敗したら次の保存でもう一度
	end
	return good
end

function M.drop(uid: number)
	-- 変わっていなければ保存しない（移動先のサーバーの新しいデータを古いデータで上書きしないため）
	if dirty[uid] then
		M.save(uid)
	end
	profiles[uid] = nil
	ok[uid] = nil
	dirty[uid] = nil
end

-- 1分ごとに、変わった人だけ保存
task.spawn(function()
	while true do
		task.wait(60)
		local list = {}
		for uid in dirty do
			table.insert(list, uid)
		end
		for _, uid in list do
			M.save(uid)
		end
	end
end)

game:BindToClose(function()
	for _, plr in Players:GetPlayers() do
		M.save(plr.UserId)
	end
end)

return M
