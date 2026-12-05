-- ランキング（全サーバー共通の OrderedDataStore）。街のランキングボードで見る
-- 種類：power＝総合戦力（編成の攻撃力の合計）／dex＝図鑑の数／boss＝ボス討伐数／hatch＝孵した数／
--       wave:<ダンジョン><難易度>＝最高WAVE。boss・hatch・wave は「今週」（月曜0時 UTC はじまり）もある
-- 書きこみ：保存のたびではなく2分ごと（と退出時）に、変わった値だけ送る
-- 読みこみ：見たいときにだけ。1つの表は90秒ためておく
local DataStoreService = game:GetService("DataStoreService")
local UserService = game:GetService("UserService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local F = require(Shared.Formulas)
local Dungeons = require(Shared.Config.Dungeons)

local Rank = {}
local TOP = 50

-- 週の番号（月曜はじまり。1970-01-01 は木曜なので +3）
function Rank.week(): number
	return math.floor((os.time() / 86400 + 3) / 7)
end

-- 今週の記録：週がかわったら、そのときの累計を「週のはじめ」として覚えなおす
function Rank.wk(d)
	local k = Rank.week()
	d.st = d.st or {}
	if not d.wk or d.wk.k ~= k then
		d.wk = { k = k, boss0 = d.st.boss or 0, hatch0 = d.st.hatch or 0, raid0 = d.st.raidPt or 0, best = {} }
	end
	if d.wk.raid0 == nil then
		d.wk.raid0 = d.st.raidPt or 0
	end
	return d.wk
end

-- 戦いのあと：今週の最高WAVE
function Rank.onWave(d, bk: string?, wave: number)
	if not bk then
		return
	end
	local w = Rank.wk(d)
	if wave > (w.best[bk] or 0) then
		w.best[bk] = wave
	end
end

local function power(d): number
	local s = 0
	for _, uid in d.party or {} do
		for _, m in d.mons do
			if m.uid == uid then
				s += F.mAtk(m, d.cls, d.weapon, d.up and d.up.atk)
			end
		end
	end
	return math.floor(s)
end

local function count(t): number
	local n = 0
	for _ in t or {} do
		n += 1
	end
	return n
end

Rank.BK = {}
for _, dn in Dungeons do
	for _, df in { "Normal", "Hard" } do
		table.insert(Rank.BK, dn.id .. df)
	end
end

-- この人の今の値（表の名前 → 値）
function Rank.scores(d): { [string]: number }
	local w = Rank.wk(d)
	local wk = "_w" .. w.k
	local s = {
		power = power(d),
		dex = count(d.dex),
		boss = d.st.boss or 0,
		hatch = d.st.hatch or 0,
	}
	s["boss" .. wk] = math.max(0, (d.st.boss or 0) - w.boss0)
	s["hatch" .. wk] = math.max(0, (d.st.hatch or 0) - w.hatch0)
	s.raid = d.st.raidPt or 0
	s["raid" .. wk] = math.max(0, (d.st.raidPt or 0) - w.raid0)
	for _, bk in Rank.BK do
		s["wave:" .. bk] = (d.best and d.best[bk]) or 0
		s["wave:" .. bk .. wk] = w.best[bk] or 0
	end
	return s
end

local stores = {}
local function store(name: string)
	if stores[name] == nil then
		local ok, st = pcall(function()
			return DataStoreService:GetOrderedDataStore("rk1_" .. name)
		end)
		stores[name] = if ok then st else false
	end
	return stores[name] or nil
end

local posted: { [number]: { [string]: number } } = {}
function Rank.post(plr: Player, d)
	if not d then
		return
	end
	local mine = posted[plr.UserId] or {}
	posted[plr.UserId] = mine
	for name, v in Rank.scores(d) do
		if v > 0 and mine[name] ~= v then
			local st = store(name)
			if st then
				local ok = pcall(function()
					st:SetAsync(tostring(plr.UserId), v)
				end)
				if ok then
					mine[name] = v
				end
				task.wait(0.2) -- 書きこみの上限にかからないように少しずつ
			end
		end
	end
end
function Rank.forget(plr: Player)
	posted[plr.UserId] = nil
end

-- 名前（表示名）。まとめて聞いて、ためておく
local names: { [number]: string } = {}
local function fillNames(ids: { number })
	local need = {}
	for _, id in ids do
		if not names[id] then
			table.insert(need, id)
		end
	end
	if #need == 0 then
		return
	end
	local ok, infos = pcall(function()
		return UserService:GetUserInfosByUserIdsAsync(need)
	end)
	if ok and infos then
		for _, u in infos do
			names[u.Id] = u.DisplayName
		end
	end
end

local cache: { [string]: { t: number, list: { any } } } = {}
function Rank.top(name: string)
	local c = cache[name]
	if c and os.clock() - c.t < 90 then
		return c.list
	end
	local st = store(name)
	if not st then
		return {}
	end
	local ok, page = pcall(function()
		return st:GetSortedAsync(false, TOP):GetCurrentPage()
	end)
	if not ok then
		return (c and c.list) or {}
	end
	local list, ids = {}, {}
	for _, e in page do
		local id = tonumber(e.key)
		if id then
			table.insert(ids, id)
			table.insert(list, { id = id, v = e.value })
		end
	end
	fillNames(ids)
	for _, e in list do
		e.n = names[e.id] or ("ID " .. e.id)
	end
	cache[name] = { t = os.clock(), list = list }
	return list
end

-- 見る：cat＝power/dex/boss/hatch/wave、bk＝wave のときのダンジョン＋難易度、weekly＝今週
function Rank.view(plr: Player, d, cat: string, bk: string?, weekly: boolean?)
	if typeof(cat) ~= "string" then
		return { err = "?" }
	end
	local name = cat
	if cat == "wave" then
		if typeof(bk) ~= "string" or not table.find(Rank.BK, bk) then
			return { err = "?" }
		end
		name = "wave:" .. bk
	elseif cat ~= "power" and cat ~= "dex" and cat ~= "boss" and cat ~= "hatch" and cat ~= "raid" then
		return { err = "?" }
	end
	if weekly and (cat == "boss" or cat == "hatch" or cat == "wave" or cat == "raid") then
		name ..= "_w" .. Rank.week()
	end
	local list = Rank.top(name)
	local me = d and Rank.scores(d)[name] or 0
	local myRank = nil
	for i, e in list do
		if e.id == plr.UserId then
			myRank = i
			-- 表は90秒ためているので、自分の行は今の値にしておく
			e.v = math.max(e.v, me)
		end
	end
	return { ok = true, list = list, me = me, rank = myRank, top = TOP }
end

return Rank
