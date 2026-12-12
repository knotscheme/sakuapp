-- 街でのやること（ショップ・魔導書・アップグレード・着せかえ・クラス・編成・融合・孵化）
-- クライアントからは「何をしたいか」だけが来る。ここで中身・お金・持ち物を必ず確かめる
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared.Config.Game)
local LOOKP = require(Shared.Config.Looks).PRICE
local Eggs = require(Shared.Config.Eggs)
local Monsters = require(Shared.Config.Monsters)
local F = require(Shared.Formulas)
local PD = require(script.Parent.PlayerData)
local Daily = require(Shared.Config.Daily)
local MQ = require(Shared.Config.MainQuest)
local FuseAll = require(Shared.Config.FuseAll)
local Shop = require(Shared.Config.Shop)
local Sell = require(Shared.Config.Sell)
local Codes = require(script.Parent.Codes)
local Fountain = require(Shared.Config.Fountain)
local Raid = require(Shared.Config.Raid)
local Story = require(Shared.Config.Story)

local rng = Random.new()
local A = {}

local function pay(d, c: number): boolean
	if d.coins < c then
		return false
	end
	d.coins -= c
	return true
end

local function findMon(d, uid)
	for i, m in d.mons do
		if m.uid == uid then
			return m, i
		end
	end
	return nil, nil
end

-- アップグレード（試作の openUpgrade と同じ値段）
local UPG = {
	atk = { cost = function(l) return F.upCost("atk", l) end, max = F.UP_MAX },
	idle = { cost = function(l) return F.upCost("idle", l) end, max = F.UP_MAX },
	hp = { cost = function(l) return F.upCost("atk", l) end, max = F.UP_MAX }, -- 体力（テイマーの最大HP）
	def = { cost = function(l) return F.upCost("atk", l) end, max = F.UP_MAX }, -- 防御（受けるダメージ減）
	crit = { cost = function(l) return F.upCost("atk", l) end, max = F.UP_MAX }, -- 会心（クリティカル率）
	ougi = { cost = function(l) return F.upCost("atk", l) end, max = F.UP_MAX }, -- 奥義（奥義のダメージ）
	dlen = { cost = function(l) return F.upCost("idle", l) end, max = F.UP_MAX }, -- ダッシュ持久（長く走れる）
	dreg = { cost = function(l) return F.upCost("idle", l) end, max = F.UP_MAX }, -- ダッシュ回復（ゲージがはやく戻る）
	dspd = { cost = function(l) return F.upCost("idle", l) end, max = F.UP_MAX }, -- ダッシュスピード
	edrop = { cost = function(l) return F.upCost("idle", l) end, max = F.UP_MAX }, -- たまごドロップ率
	hspd = { cost = function(l) return F.upCost("idle", l) end, max = F.UP_MAX }, -- 孵化スピード
	bcoin = { cost = function(l) return F.upCost("atk", l) end, max = F.UP_MAX }, -- バトルのコイン
	mexp = { cost = function(l) return F.upCost("atk", l) end, max = F.UP_MAX }, -- モンスターの経験値
	slot = { cost = function(l) return if l == 3 then 1000 else 3000 end, max = 5 },
	box = { cost = function(_l) return 100 end, max = 1000, gems = true }, -- ダイヤ100で+50体（最大1000体）
	egg = { cost = function(_l) return 100 end, max = 1000, gems = true }, -- たまごBOX：ダイヤ100で+50個（最大1000個）
}
A.UPG = UPG

local H = {}

function H.buyBait(d, k, n)
	local v = G.BAITS[k]
	if not v or (n ~= 1 and n ~= 10) then
		return { err = "買えません" }
	end
	if not pay(d, v.price * n) then
		return { err = "コインが足りません" }
	end
	d.baits[k] = (d.baits[k] or 0) + n
	return { ok = true }
end

function H.book(d, k)
	local v = G.BOOKS[k]
	if not v then
		return { err = "ありません" }
	end
	if not d.ownBook[k] then
		if v.raid then
			return { err = "レイドのメダル交換所で手に入ります" }
		end
		if v.mem then
			return { err = "記憶のかけらを7つ集めるともどってきます" }
		end
		if not pay(d, v.price) then
			return { err = "コインが足りません" }
		end
		d.ownBook[k] = true
	end
	d.weapon = k
	return { ok = true }
end

function H.upgrade(d, k, how)
	local u = UPG[k]
	if not u then
		return { err = "ありません" }
	end
	local lv = d.up[k]
	if lv >= u.max then
		return { err = "最大です" }
	end
	if how == "gem" and not u.gems then
		-- コインの代わりにダイヤで払う
		local c = F.upGem(u.cost(lv))
		if d.gems < c then
			return { err = "ダイヤが足りません", needGems = true }
		end
		d.gems -= c
	elseif u.gems then
		local c = u.cost(lv)
		if d.gems < c then
			return { err = "ダイヤが足りません", needGems = true }
		end
		d.gems -= c
	elseif not pay(d, u.cost(lv)) then
		return { err = "コインが足りません" }
	end
	d.up[k] = if k == "box" or k == "egg" then math.min(u.max, lv + 50) else lv + 1
	return { ok = true }
end

-- お知らせ（入ったときの窓・ベル）を今日見た：k＝お知らせのキー。日付（日本時間）を覚える。古い日付は消す
function H.pop(d, k)
	if typeof(k) ~= "string" or #k > 24 then
		return { err = "?" }
	end
	local today = math.floor((os.time() + 9 * 3600) / 86400)
	d.pop = if type(d.pop) == "table" then d.pop else {}
	for kk, v in d.pop do
		if type(v) ~= "number" or v < today - 1 then
			d.pop[kk] = nil
		end
	end
	d.pop[k] = today
	return { ok = true }
end

-- 持っているクラスに切りかえる（無料）
function H.class(d, k)
	local v = G.CL[k]
	if not v then
		return { err = "ありません" }
	end
	if not d.ownCls[k] then
		return { err = "まだ持っていない心です" }
	end
	if d.cls == k then
		return { err = "使用中です" }
	end
	d.cls = k
	return { ok = true }
end

-- クラスロール：ダイヤ10個でランダムに1つ。もう持っているクラスが出たらコインに変わる
local CLROLL = 10
local rollRng = Random.new()
function H.classRoll(d)
	if (d.gems or 0) < CLROLL then
		return { err = "ダイヤが足りません" }
	end
	local tot = 0
	for _, v in G.CL do
		tot += v.w or 0
	end
	if tot <= 0 then
		return { err = "ありません" }
	end
	d.gems -= CLROLL
	local r = rollRng:NextNumber() * tot
	local pick = nil
	-- 表の順番は決まっていないので、名前順に並べてから引く
	local keys = {}
	for k, v in G.CL do
		if (v.w or 0) > 0 then
			table.insert(keys, k)
		end
	end
	table.sort(keys)
	for _, k in keys do
		r -= G.CL[k].w
		pick = k
		if r < 0 then
			break
		end
	end
	if d.ownCls[pick] then
		local c = G.CL[pick].dup or 0
		d.coins += c
		return { ok = true, k = pick, dup = c }
	end
	d.ownCls[pick] = true
	return { ok = true, k = pick, new = true }
end

function H.party(d, list)
	if type(list) ~= "table" or #list > d.up.slot then
		return { err = "編成枠がいっぱいです" }
	end
	local seen, out = {}, {}
	for _, uid in list do
		if typeof(uid) == "number" and not seen[uid] and findMon(d, uid) then
			seen[uid] = true
			table.insert(out, uid)
		end
	end
	if #out == 0 then
		return { err = "1体はえらんでください" }
	end
	d.party = out
	return { ok = true }
end

-- 見た目：服・帽子・背中・髪型・顔は持っていなければ買う。髪色・瞳・肌の色は無料
function H.avatar(d, cfg)
	if type(cfg) ~= "table" then
		return { err = "変です" }
	end
	local function idx(v, list)
		return typeof(v) == "number" and v >= 0 and v < #list and v == math.floor(v)
	end
	if not (idx(cfg.skin, G.SKINS) and idx(cfg.hc, G.HAIRC) and idx(cfg.eye, G.EYEC) and idx(cfg.ot, G.TINTC)) then
		return { err = "変です" }
	end
	if not (G.HAIRS[cfg.hair] and G.FACES[cfg.face] and G.OUTFITS[cfg.outfit] and G.HATS[cfg.hat] and G.CAPES[cfg.cape]) then
		return { err = "変です" }
	end
	local cost, gcost, need = 0, 0, {}
	-- いまの髪型・顔は持っている扱い（有料にする前から使っていたもの）。もどすときに払わなくてよい
	if d.av then
		for _, k in { d.av.hair, d.av.face } do
			if k then
				d.own[k] = true
			end
		end
	end
	for _, k in { cfg.outfit, cfg.hat, cfg.cape, cfg.hair, cfg.face } do
		local lp = LOOKP[k]
		if lp and lp <= 0 then
			continue
		end
		if not d.own[k] then
			local item = G.OUTFITS[k] or G.HATS[k] or G.CAPES[k] or { price = lp or 0 }
			if item.gems then
				gcost += item.gems
			else
				cost += item.price
			end
			table.insert(need, k)
		end
	end
	if d.coins < cost then
		return { err = "コインが足りません" }
	end
	if (d.gems or 0) < gcost then
		return { err = "ダイヤが足りません" }
	end
	d.coins -= cost
	d.gems -= gcost
	for _, k in need do
		d.own[k] = true
	end
	d.av = { skin = cfg.skin, hair = cfg.hair, hc = cfg.hc, face = cfg.face, eye = cfg.eye, outfit = cfg.outfit, ot = cfg.ot, hat = cfg.hat, cape = cfg.cape }
	return { ok = true, cost = cost, gems = gcost }
end

-- 融合：同じモンスター2体→ランク+1（大成功10%で+2）。レシピの組み合わせ→特別なモンスター
function A.fusePreview(d, ua, ub)
	local a, b = findMon(d, ua), findMon(d, ub)
	if not a or not b or ua == ub then
		return nil
	end
	if a.id == b.id then
		local base = if (a.rank or 1) >= (b.rank or 1) then a else b
		local n = base.rank or 1
		if (a.rank or 1) >= FuseAll.MAX or (b.rank or 1) >= FuseAll.MAX then
			return { maxed = true, id = base.id, rank = FuseAll.MAX, cost = 0 }
		end
		return { kind = "同種ランクアップ", id = base.id, rank = n + 1, lv = base.lv, shiny = base.shiny, cost = 100 * n * n }
	end
	for _, r in G.RECIPE do
		local pair = r[1]
		if (pair[1] == a.id and pair[2] == b.id) or (pair[1] == b.id and pair[2] == a.id) then
			return { kind = "特殊レシピ融合", id = r[2], rank = 1, lv = 1, cost = 1500 }
		end
	end
	return nil
end

function H.fuse(d, ua, ub)
	local pv = A.fusePreview(d, ua, ub)
	if not pv then
		return { err = "この組み合わせは融合できません" }
	end
	if pv.maxed then
		return { err = "★" .. FuseAll.MAX .. "が最大です" }
	end
	if not pay(d, pv.cost) then
		return { err = "コインが足りません" }
	end
	local big = rng:NextNumber() < 0.1
	for i = #d.mons, 1, -1 do
		if d.mons[i].uid == ua or d.mons[i].uid == ub then
			table.remove(d.mons, i)
		end
	end
	local m = { uid = d.nextUid, id = pv.id, lv = pv.lv or 1, rank = math.min(FuseAll.MAX, pv.rank + (if big then 1 else 0)), shiny = pv.shiny }
	d.nextUid += 1
	table.insert(d.mons, m)
	local party = {}
	for _, u in d.party do
		if findMon(d, u) then
			table.insert(party, u)
		end
	end
	if #party == 0 then
		party = { m.uid }
	end
	d.party = party
	d.dex[m.id] = true
	d.st = d.st or {}
	d.st.fuse = (d.st.fuse or 0) + 1
	return { ok = true, big = big, id = m.id, rank = m.rank }
end

-- モンスターを売る（uids：売るモンスターの番号の表）。編成中は売れない
function H.sell(d, uids)
	if type(uids) ~= "table" or #uids == 0 or #uids > 1000 then
		return { err = "モンスターをえらんでください" }
	end
	local want = {}
	for _, u in uids do
		if typeof(u) ~= "number" then
			return { err = "?" }
		end
		if table.find(d.party, u) then
			return { err = "編成中のモンスターは売れません" }
		end
		want[u] = true
	end
	local total, n = 0, 0
	for i = #d.mons, 1, -1 do
		local m = d.mons[i]
		if want[m.uid] then
			total += Sell.price(m)
			n += 1
			table.remove(d.mons, i)
		end
	end
	if n == 0 then
		return { err = "モンスターがいません" }
	end
	d.coins += total
	return { ok = true, n = n, coins = total, msg = n .. "体を売って " .. total .. "コイン を受け取った！" }
end

-- たまごを売ってコインにする（Eggs.price）。孵化器で温めている卵は売れない
function H.sellEggs(d, uids)
	if type(uids) ~= "table" or #uids == 0 or #uids > 1000 then
		return { err = "たまごをえらんでください" }
	end
	local want = {}
	for _, u in uids do
		if typeof(u) ~= "number" then
			return { err = "?" }
		end
		want[u] = true
	end
	local total, n = 0, 0
	for i = #d.eggs, 1, -1 do
		local e = d.eggs[i]
		if want[e.uid] and not (e.t0 and e.t0 > 0) then
			total += Eggs.price(e)
			n += 1
			table.remove(d.eggs, i)
		end
	end
	if n == 0 then
		return { err = "売れるたまごがありません（孵化器の中の卵は売れません）" }
	end
	d.coins += total
	return { ok = true, n = n, coins = total, msg = "たまご" .. n .. "個を売って " .. total .. "コイン を受け取った！" }
end

-- 一括融合（ルールは Shared/Config/FuseAll）。大成功（10%）はふつうの融合と同じ
function H.fuseAll(d, only)
	if type(only) ~= "string" or not Monsters[only] then
		return { err = "モンスターをえらんでください" }
	end
	local n, total, bigs = 0, 0, 0
	local pools = FuseAll.pools(d, only)
	local gone = {}
	local ids = {}
	for id in pools do
		table.insert(ids, id)
	end
	table.sort(ids)
	for _, id in ids do
		local pool = pools[id]
		local r = 1
		while true do
			local at = {}
			local top = 0
			for _, m in pool do
				if not gone[m.uid] then
					top = math.max(top, m.rank or 1)
					if (m.rank or 1) == r then
						table.insert(at, m)
					end
				end
			end
			if r > top or r >= FuseAll.MAX then
				break
			end
			-- レベルの高いものを残すように、高い順に2体ずつ
			table.sort(at, function(a, b)
				return (a.lv or 1) > (b.lv or 1)
			end)
			local i = 1
			while at[i + 1] and d.coins >= FuseAll.cost(r) do
				local a, b = at[i], at[i + 1]
				d.coins -= FuseAll.cost(r)
				total += FuseAll.cost(r)
				gone[a.uid], gone[b.uid] = true, true
				local big = rng:NextNumber() < 0.1
				if big then
					bigs += 1
				end
				local m = { uid = d.nextUid, id = id, lv = math.max(a.lv or 1, b.lv or 1), rank = math.min(FuseAll.MAX, r + 1 + (if big then 1 else 0)) }
				d.nextUid += 1
				table.insert(d.mons, m)
				table.insert(pool, m)
				n += 1
				i += 2
			end
			r += 1
		end
	end
	if n == 0 then
		return { err = "融合できる組み合わせがありません" }
	end
	for i = #d.mons, 1, -1 do
		if gone[d.mons[i].uid] then
			table.remove(d.mons, i)
		end
	end
	d.st = d.st or {}
	d.st.fuse = (d.st.fuse or 0) + n
	return { ok = true, n = n, cost = total, big = bigs }
end

-- 孵す（useGem＝ダイヤで今すぐ）
function H.hatch(d, uid, useGem)
	local idx
	for i, e in d.eggs do
		if e.uid == uid then
			idx = i
		end
	end
	if not idx then
		return { err = "たまごがありません" }
	end
	local e = d.eggs[idx]
	if not e.t0 or e.t0 == 0 then
		return { err = "孵化器に入っていません" }
	end
	local left = Eggs.time(d, e.r) - (os.time() - e.t0)
	if #d.mons >= d.up.box then
		return { err = "モンスターBOXがいっぱいです" }
	end
	if left > 0 and d.tut ~= 99 and not d.tutHatch then
		d.tutHatch = true -- チュートリアル：最初の1個だけ無料で今すぐ孵せる
	elseif left > 0 then
		if not useGem then
			return { err = "まだ孵りません" }
		end
		local cost = math.max(1, math.ceil(left / 600))
		if d.gems < cost then
			return { err = "ダイヤが足りません" }
		end
		d.gems -= cost
	end
	local id, shiny = F.hatchRoll(rng, e.r, e.el)
	if not shiny and Shop.has(d, "luck") and rng:NextNumber() < 0.02 then
		shiny = true -- ラッキーのパス：色違いの確率が2倍
	end
	Daily.fix(d).h += 1
	d.st = d.st or {}
	d.st.hatch = (d.st.hatch or 0) + 1
	table.remove(d.eggs, idx)
	PD.startEggs(d)
	local isNew = not d.dex[id]
	d.dex[id] = true
	table.insert(d.mons, { uid = d.nextUid, id = id, lv = 1, rank = 1, shiny = shiny or nil })
	d.nextUid += 1
	return { ok = true, id = id, shiny = shiny, new = isNew, rank = e.r }
end

-- イベント：デイリー報酬
-- 好きな卵を孵化器 slot に入れる（ドラッグ＆ドロップ）。入っていた卵とは入れかえ。
-- 孵化器から出た卵は、それまで温めた時間（e.p）を覚えて待ちにもどり、また入れるとその続きから
function H.place(d, uid, slot)
	if typeof(uid) ~= "number" or typeof(slot) ~= "number" or slot ~= math.floor(slot) or slot < 1 or slot > Eggs.inc(d) then
		return { err = "?" }
	end
	local e, other
	for _, x in d.eggs do
		if x.uid == uid then
			e = x
		end
	end
	if not e then
		return { err = "たまごがありません" }
	end
	for _, x in d.eggs do
		if x ~= e and x.t0 and x.t0 > 0 and x.s == slot then
			other = x
		end
	end
	local running = e.t0 and e.t0 > 0
	if running and e.s == slot then
		return { ok = true }
	end
	local now = os.time()
	if running then
		-- 孵化器どうしの入れかえ：時間はそのまま
		if other then
			other.s = e.s
		end
		e.s = slot
	else
		if other then
			other.p = math.clamp(now - other.t0, 0, Eggs.time(d, other.r))
			other.t0, other.s = 0, nil
		end
		e.t0 = now - (e.p or 0)
		e.p, e.s = nil, slot
	end
	return { ok = true }
end

-- メインクエスト：今のクエストが終わっていたら報酬を受け取って次へ
function H.mq(d)
	local q, _, done = MQ.cur(d, Monsters)
	if not q then
		return { err = "すべてのメインクエストをクリアしました" }
	end
	if not done then
		return { err = "まだ終わっていません" }
	end
	local rw = q.rw
	d.coins += rw.coin or 0
	d.gems += rw.gem or 0
	PD.addTix(d, rw.tix)
	if rw.egg then
		local els = { "Fire", "Water", "Grass", "Light", "Dark" }
		if not PD.addEgg(d, rw.egg, els[rng:NextInteger(1, #els)]) then
			-- たまごがいっぱい：PD.addEgg がコインにしてくれる
		end
		PD.startEggs(d)
	end
	d.mq = (d.mq or 0) + 1
	return { ok = true, msg = MQ.rwText(rw) }
end

function H.daily(d)
	Daily.fix(d)
	if not Daily.canClaim(d) then
		return { err = "今日は受け取り済みです（また明日）" }
	end
	local r = Daily.REWARDS[d.daily.n % 7 + 1]
	if r[3] == "coin" then
		d.coins += r[4]
	elseif r[3] == "gem" then
		d.gems += r[4]
	elseif r[3] == "bait" then
		d.baits.good = (d.baits.good or 0) + r[4]
	elseif r[3] == "egg" then
		local els = { "Fire", "Water", "Grass", "Light", "Dark" }
		PD.addEgg(d, "gold", els[rng:NextInteger(1, 5)]) -- たまごがいっぱいならコインになる
	end
	d.daily.n += 1
	d.daily.last = Daily.today()
	return { ok = true, msg = r[2] .. " を受け取った！" }
end

-- 図鑑：登録したモンスターのダイヤを受け取る（id なしなら全部）
function H.dex(d, id)
	d.dexGot = d.dexGot or {}
	local n, g = 0, 0
	for k in d.dex do
		local m = Monsters[k]
		if m and not m.boss and not d.dexGot[k] and (id == nil or id == k) then
			d.dexGot[k] = true
			n += 1
			g += Daily.dexGems(m)
		end
	end
	if n == 0 then
		return { err = "受け取れるダイヤがありません" }
	end
	d.gems += g
	return { ok = true, msg = "図鑑ボーナス：ダイヤ" .. g .. " を受け取った！" }
end

-- イベント：デイリークエストの報酬
function H.quest(d, k)
	local q = Daily.fix(d)
	for _, x in Daily.QUESTS do
		if x[1] == k then
			if q.got[k] then
				return { err = "受け取り済みです" }
			end
			if (q[k] or 0) < x[3] then
				return { err = "まだ終わっていません" }
			end
			q.got[k] = true
			if x[4] == "coin" then
				d.coins += x[5]
			else
				d.gems += x[5]
			end
			return { ok = true, msg = "報酬を受け取った！" }
		end
	end
	return { err = "?" }
end

-- イベントガチャ：n＝1 か 10。useTicket＝チケットで1回。gk＝ガチャの種類（Shop.GACHAS のキー）
local RT = { Common = 0, Rare = 1, Epic = 2, Legendary = 3, Mythic = 4, Ultra = 5 }
local function gachaPick(GC, minTier: number?)
	local list, tot = {}, 0
	for _, x in GC.pool do
		local m = Monsters[x.id]
		if m and (RT[m.r or "Common"] or 0) >= (minTier or 0) then
			table.insert(list, x)
			tot += x.p
		end
	end
	local r = rng:NextNumber() * tot
	for _, x in list do
		r -= x.p
		if r <= 0 then
			return x.id
		end
	end
	return list[#list].id
end
function H.gacha(d, n, useTicket, gk)
	-- クライアントからは b＝{ t＝チケットで引く, k＝ガチャの種類 } で来る（むかしは b＝チケットかどうか）
	if type(useTicket) == "table" then
		gk = if type(useTicket.k) == "string" then useTicket.k else nil
		useTicket = useTicket.t == true
	end
	local GC = Shop.GACHAS[gk or "xmas"]
	if not GC then
		return { err = "このガチャは終わりました" }
	end
	n = if n == 10 then 10 else 1
	if #d.mons + n > d.up.box then
		return { err = "モンスターBOXがいっぱいです" }
	end
	local key = GC.key
	d.tickets = d.tickets or {}
	if useTicket then
		-- イベントのチケットを先に使い、足りない分は共通チケット（10回は10枚）
		local e, a = d.tickets[key] or 0, d.tickets.any or 0
		if e + a < n then
			return { err = "チケットが足りません" }
		end
		local useE = math.min(e, n)
		d.tickets[key] = e - useE
		d.tickets.any = a - (n - useE)
	else
		local cost = if n == 10 then GC.cost10 else GC.cost
		if d.gems < cost then
			return { err = "ダイヤが足りません", needGems = true }
		end
		d.gems -= cost
	end
	-- 天井：引いた回数をガチャごとにためる（Shop.PITY 回で目玉と交換）
	d.gpt = d.gpt or {}
	d.gpt[key] = (d.gpt[key] or 0) + n
	local ids = {}
	local best = 0
	for i = 1, n do
		ids[i] = gachaPick(GC)
		best = math.max(best, RT[Monsters[ids[i]].r] or 0)
	end
	if n == 10 and best < (GC.min or 4) then
		ids[10] = gachaPick(GC, GC.min or 4)
	end
	local out = {}
	for _, id in ids do
		local shiny = rng:NextNumber() < (if Shop.has(d, "luck") then 0.04 else 0.02)
		local isNew = not d.dex[id]
		d.dex[id] = true
		table.insert(d.mons, { uid = d.nextUid, id = id, lv = 1, rank = 1, shiny = shiny or nil })
		d.nextUid += 1
		table.insert(out, { id = id, shiny = shiny, new = isNew })
	end
	return { ok = true, list = out }
end

-- 天井の交換：ガチャポイントを Shop.PITY 使って、目玉（pick）から1体えらんでもらう
function H.gswap(d, gk, id)
	local GC = type(gk) == "string" and Shop.GACHAS[gk]
	if not GC then
		return { err = "このガチャは終わりました" }
	end
	local okId = false
	for _, i in GC.pick or {} do
		if GC.pool[i] and GC.pool[i].id == id then
			okId = true
		end
	end
	if not okId or not Monsters[id] then
		return { err = "交換できないモンスターです" }
	end
	d.gpt = d.gpt or {}
	if (d.gpt[GC.key] or 0) < Shop.PITY then
		return { err = "ガチャポイントが足りません" }
	end
	if #d.mons + 1 > d.up.box then
		return { err = "モンスターBOXがいっぱいです" }
	end
	d.gpt[GC.key] -= Shop.PITY
	local shiny = rng:NextNumber() < (if Shop.has(d, "luck") then 0.04 else 0.02)
	local isNew = not d.dex[id]
	d.dex[id] = true
	table.insert(d.mons, { uid = d.nextUid, id = id, lv = 1, rank = 1, shiny = shiny or nil })
	d.nextUid += 1
	return { ok = true, list = { { id = id, shiny = shiny, new = isNew } } }
end

-- 噴水ルーレット：n 回まとめて回す（1〜のこり回数）
local ELS = { "Fire", "Water", "Grass", "Light", "Dark" }
function A.fountain(d)
	local f = d.ft
	if not f or os.time() - f.t >= Fountain.window then
		f = { t = os.time(), n = 0 }
	end
	return f
end
function H.fountain(d, n)
	n = if typeof(n) == "number" then math.clamp(math.floor(n), 1, Fountain.max) else 1
	local f = A.fountain(d)
	local left = Fountain.max - f.n
	if left <= 0 then
		return { err = "噴水がひと休み中です（10分ごとに10回まで）" }
	end
	n = math.min(n, left)
	if d.coins < Fountain.cost * n then
		return { err = "コインが足りません" }
	end
	d.coins -= Fountain.cost * n
	if f.n == 0 then
		f.t = os.time()
	end
	f.n += n
	d.ft = f
	local out = {}
	for _ = 1, n do
		local x = rng:NextNumber() * 100
		local pi = #Fountain.prizes
		for i, pz in Fountain.prizes do
			x -= pz.p
			if x < 0 then
				pi = i
				break
			end
		end
		local pz = Fountain.prizes[pi]
		local r = { i = pi }
		if pz.k == "mon" then
			-- 限定モンスター：BOXがいっぱいでも入れる
			local id = Fountain.mon
			r.new = not d.dex[id]
			r.shiny = rng:NextNumber() < (if Shop.has(d, "luck") then 0.04 else 0.02)
			d.dex[id] = true
			table.insert(d.mons, { uid = d.nextUid, id = id, lv = 1, rank = 1, shiny = r.shiny or nil })
			d.nextUid += 1
		elseif pz.k == "coin" then
			d.coins += pz.n
		elseif pz.k == "gem" then
			d.gems += pz.n
		elseif pz.k == "egg" then
			local el = ELS[rng:NextInteger(1, #ELS)]
			r.el = el
			if not PD.addEgg(d, pz.r, el) then
				r.full = true -- たまごがいっぱい：コインになった
			end
		elseif pz.k == "bait" then
			local b = pz.b
			if b == "elem" then
				b = ELS[rng:NextInteger(1, #ELS)]
				r.b = b
			end
			d.baits[b] = (d.baits[b] or 0) + pz.n
		end
		table.insert(out, r)
	end
	return { ok = true, list = out, left = Fountain.max - f.n, t = f.t }
end

-- レイド：ダイヤで今日の挑戦回数を1回ふやす
function H.raidBuy(d)
	local rr = Raid.fix(d)
	if rr.bought >= Raid.BUY.max then
		return { err = "今日はこれ以上ふやせません" }
	end
	if (d.gems or 0) < Raid.BUY.gems then
		return { err = "ダイヤが足りません" }
	end
	d.gems -= Raid.BUY.gems
	rr.bought += 1
	return { ok = true, left = Raid.left(rr) }
end

-- レイドメダル交換所。id＝Raid.SHOP の id、k＝ボス素材のときのボス
function H.raidShop(d, id, k)
	local it = nil
	for _, x in Raid.SHOP do
		if x.id == id then
			it = x
		end
	end
	if not it then
		return { err = "?" }
	end
	if (it.mat or it.book or it.chr) and (typeof(k) ~= "string" or not Raid.B[k]) then
		return { err = "ボスを選んでください" }
	end
	if it.book then
		if d.ownBook[Raid.bookKey(k)] then
			return { err = "もう持っています" }
		end
		if (Raid.fix(d).mat[k] or 0) < it.mats then
			return { err = Raid.B[k].mat .. "が足りません（" .. it.mats .. "個）" }
		end
	end
	if it.chr then
		local ck = Raid.chrKey(k)
		for _, m in d.mons do
			if m.id == ck then
				return { err = "もう持っています" }
			end
		end
		local r0 = Raid.fix(d)
		if (r0.mat[k] or 0) < it.mats then
			return { err = Raid.B[k].mat .. "が足りません（" .. it.mats .. "個）" }
		end
		if (r0.soul[k] or 0) < it.souls then
			return { err = "ボスの魂が足りません（" .. it.souls .. "個）" }
		end
	end
	local rr = Raid.fix(d)
	local used = rr.shop.c[id] or 0
	if it.lim and used >= it.lim then
		return { err = "今月の交換数の上限です" }
	end
	if rr.medals < it.cost then
		return { err = "メダルが足りません" }
	end
	if it.egg and #(d.eggs or {}) >= Eggs.cap(d) then
		return { err = "たまごがいっぱいです" }
	end
	rr.medals -= it.cost
	rr.shop.c[id] = used + 1
	local out = { ok = true }
	if it.egg then
		local el = ELS[rng:NextInteger(1, #ELS)]
		PD.addEgg(d, it.egg, el)
		out.el = el
	elseif it.tix then
		d.tickets = d.tickets or {}
		d.tickets[it.tix] = (d.tickets[it.tix] or 0) + 1
	elseif it.gems then
		d.gems += it.gems
	elseif it.coins then
		d.coins += it.coins
	elseif it.bait then
		d.baits[it.bait] = (d.baits[it.bait] or 0) + (it.qty or 1)
	elseif it.mat then
		rr.mat[k] = (rr.mat[k] or 0) + 1
	elseif it.book then
		rr.mat[k] -= it.mats
		d.ownBook[Raid.bookKey(k)] = true
	elseif it.chr then
		-- BOXがいっぱいでも入れる（限定キャラ）
		rr.mat[k] -= it.mats
		rr.soul[k] -= it.souls
		local ck = Raid.chrKey(k)
		out.new = not d.dex[ck]
		d.dex[ck] = true
		table.insert(d.mons, { uid = d.nextUid, id = ck, lv = 1, rank = 1 })
		d.nextUid += 1
		out.id = ck
	end
	return out
end

-- レイド限定キャラの限界突破：ボスの魂＋素材でランク+1
function H.raidLB(d, uid)
	local m = findMon(d, uid)
	local v = m and Monsters[m.id]
	if not v or not v.rd then
		return { err = "?" }
	end
	local k = v.rd
	if (m.rank or 1) >= Raid.LB.max then
		return { err = "これ以上は突破できません" }
	end
	local rr = Raid.fix(d)
	if (rr.soul[k] or 0) < Raid.LB.souls then
		return { err = "ボスの魂が足りません" }
	end
	if (rr.mat[k] or 0) < Raid.LB.mats then
		return { err = Raid.B[k].mat .. "が足りません（" .. Raid.LB.mats .. "個）" }
	end
	rr.soul[k] -= Raid.LB.souls
	rr.mat[k] -= Raid.LB.mats
	m.rank = (m.rank or 1) + 1
	return { ok = true, rank = m.rank }
end

-- イベントコード
function H.code(d, code)
	if type(code) ~= "string" or #code > 30 then
		return { err = "コードがちがいます" }
	end
	local k = string.upper((code:gsub("%s", "")))
	local c = Codes[k]
	if not c then
		return { err = "コードがちがいます" }
	end
	d.codes = d.codes or {}
	if d.codes[k] then
		return { err = "このコードは使用済みです" }
	end
	d.codes[k] = true
	d.coins += c.coins or 0
	d.gems += c.gems or 0
	d.tickets = d.tickets or {}
	for t, v in c.tickets or {} do
		d.tickets[t] = (d.tickets[t] or 0) + v
	end
	if c.pass then
		-- テスト用：ゲームパスを持っている扱いに（passT に残すので、入り直しても消えない）
		d.pass = if type(d.pass) == "table" then d.pass else {}
		d.passT = d.passT or {}
		for _, pk in c.pass do
			d.pass[pk] = true
			d.passT[pk] = true
		end
	end
	if c.mon and Monsters[c.mon] then
		-- 限定キャラ：BOXがいっぱいでも入れる（コードのプレゼント）
		d.dex[c.mon] = true
		table.insert(d.mons, { uid = d.nextUid, id = c.mon, lv = 1, rank = 1 })
		d.nextUid += 1
	end
	return { ok = true, msg = c.msg, mon = c.mon, coins = c.coins, gems = c.gems }
end

-- チュートリアル：egg＝おみやげのたまご（1回だけ）／step＝進んだところを覚える／done＝おわり（報酬）／skip＝とばす
local TUT_RW = { gem = 300, shinryu = 1 }
function H.tut(d, k, step)
	if k == "hint" then
		-- あとからの案内を見た（一度だけ出す）
		if typeof(step) ~= "string" or #step > 12 then
			return { err = "?" }
		end
		d.hints = d.hints or {}
		d.hints[step] = true
		return { ok = true }
	end
	if k == "mem" then
		d.memNew = nil -- 記憶のかけらの回想を見た
		return { ok = true }
	end
	if k == "proSeen" then
		d.pro = true
		return { ok = true }
	end
	if k == "make" then
		-- キャラ作成（1回だけ）：step＝nil なら今の見た目のまま。髪型・顔は、この1回は無料で持ちものになる
		if d.made then
			return { ok = true }
		end
		if type(step) == "table" then
			local cfg = step
			local function idx(v, list)
				return typeof(v) == "number" and v >= 0 and v < #list and v == math.floor(v)
			end
			if not (idx(cfg.skin, G.SKINS) and idx(cfg.hc, G.HAIRC) and idx(cfg.eye, G.EYEC) and G.HAIRS[cfg.hair] and G.FACES[cfg.face]) then
				return { err = "変です" }
			end
			d.av = d.av or {}
			d.av.skin, d.av.hair, d.av.hc, d.av.face, d.av.eye = cfg.skin, cfg.hair, cfg.hc, cfg.face, cfg.eye
			d.own[cfg.hair] = true
			d.own[cfg.face] = true
		end
		d.made = true
		return { ok = true }
	end
	if d.tut == 99 then
		return { ok = true }
	end
	if k == "pro" then
		d.pro = true -- プロローグを見た
		return { ok = true }
	end
	if k == "egg" then
		if not d.tutEgg then
			d.tutEgg = true
			PD.addEgg(d, "silver", "Grass")
			PD.startEggs(d)
		end
	elseif k == "step" then
		if typeof(step) == "number" and step >= 0 and step < 99 then
			d.tut = math.floor(step)
		end
	elseif k == "done" then
		d.tut = 99
		d.gems += TUT_RW.gem
		d.tickets = d.tickets or {}
		d.tickets.shinryu = (d.tickets.shinryu or 0) + TUT_RW.shinryu
		d.seenVer = Shop.VERSION
		return { ok = true, msg = "ダイヤ" .. TUT_RW.gem .. "・神竜祭チケット" .. TUT_RW.shinryu .. "枚" }
	elseif k == "skip" then
		d.tut = 99
		d.seenVer = Shop.VERSION
	else
		return { err = "?" }
	end
	return { ok = true }
end

-- ストーリー：read＝お話を読んだ（"1-3"／"1-7a"）、ach＝実績の報酬、chest＝章の★報酬、title＝称号をつける（"" で外す）
function H.story(d, op, arg)
	local s = Story.fix(d)
	if op == "read" then
		if typeof(arg) ~= "string" then
			return { err = "?" }
		end
		local ch, st, af = string.match(arg, "^(%d+)%-(%d+)(a?)$")
		local C = ch and Story.CH[tonumber(ch)]
		local sd = C and C.st[tonumber(st)]
		if not sd or (af == "a" and not sd.after) then
			return { err = "?" }
		end
		s.read[arg] = true
		return { ok = true }
	elseif op == "ach" then
		local a = typeof(arg) == "string" and Story.ACHI[arg]
		if not a then
			return { err = "?" }
		end
		if s.ach[a.id] then
			return { err = "受け取り済みです" }
		end
		if not Story.done(s, a) then
			return { err = "まだ達成していません" }
		end
		s.ach[a.id] = 2
		d.gems += a.gem or 0
		PD.addTix(d, a.tix)
		if not d.title then
			d.title = a.id
		end
		return { ok = true, msg = Story.achRw(a) .. "・称号「" .. a.title .. "」" }
	elseif op == "achAll" then
		-- 実績を一括で受け取る（達成していて、まだ受け取っていないもの全部）
		local n, gem, tix = 0, 0, 0
		for _, a in Story.ACH do
			if not s.ach[a.id] and Story.done(s, a) then
				s.ach[a.id] = 2
				gem += a.gem or 0
				tix += a.tix or 0
				n += 1
				if not d.title then
					d.title = a.id
				end
			end
		end
		if n == 0 then
			return { err = "受け取れる実績はありません" }
		end
		d.gems += gem
		PD.addTix(d, tix)
		return { ok = true, n = n, gem = gem, tix = tix }
	elseif op == "chest" then
		local ch = typeof(arg) == "number" and math.floor(arg)
		local C = ch and Story.CH[ch]
		if not C then
			return { err = "?" }
		end
		local got = s.chest[tostring(ch)] or 0
		local c = C.chest[got + 1]
		if not c then
			return { err = "全部受け取りました" }
		end
		if Story.stars(s, ch) < c.need then
			return { err = "★が足りません" }
		end
		s.chest[tostring(ch)] = got + 1
		local rw = c.rw
		d.coins += rw.coin or 0
		d.gems += rw.gem or 0
		PD.addTix(d, rw.tix)
		if rw.egg then
			local els = { "Fire", "Water", "Grass", "Light", "Dark" }
			PD.addEgg(d, rw.egg, els[rng:NextInteger(1, #els)])
			PD.startEggs(d)
		end
		return { ok = true, msg = MQ.rwText(rw) }
	elseif op == "title" then
		if arg == "" or arg == nil then
			d.title = nil
			return { ok = true }
		end
		if typeof(arg) ~= "string" or not Story.ACHI[arg] or s.ach[arg] ~= 2 then
			return { err = "まだ持っていない称号です" }
		end
		d.title = arg
		return { ok = true }
	end
	return { err = "?" }
end

-- アップデートのお知らせを見た
function H.seenVer(d)
	d.seenVer = Shop.VERSION
	return { ok = true }
end

function A.run(d, action: string, a, b)
	local h = H[action]
	if not h then
		return { err = "?" }
	end
	local ok, res = pcall(h, d, a, b)
	if not ok then
		warn("[MTR] " .. action .. " で失敗：", res)
		return { err = "うまくいきませんでした" }
	end
	return res
end

local _ = Monsters
return A
