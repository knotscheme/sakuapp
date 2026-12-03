-- 街でのやること（ショップ・魔導書・アップグレード・着せかえ・クラス・編成・融合・孵化）
-- クライアントからは「何をしたいか」だけが来る。ここで中身・お金・持ち物を必ず確かめる
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local G = require(Shared.Config.Game)
local Eggs = require(Shared.Config.Eggs)
local Monsters = require(Shared.Config.Monsters)
local F = require(Shared.Formulas)
local PD = require(script.Parent.PlayerData)
local Daily = require(Shared.Config.Daily)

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
	atk = { cost = function(l) return math.floor(200 * l ^ 1.5 + 0.5) end, max = 10 },
	idle = { cost = function(l) return math.floor(300 * l ^ 1.6 + 0.5) end, max = 10 },
	slot = { cost = function(l) return if l == 3 then 1000 else 3000 end, max = 5 },
	box = { cost = function(l) return 200 + (l - 30) * 20 end, max = 150 },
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
		if not pay(d, v.price) then
			return { err = "コインが足りません" }
		end
		d.ownBook[k] = true
	end
	d.weapon = k
	return { ok = true }
end

function H.upgrade(d, k)
	local u = UPG[k]
	if not u then
		return { err = "ありません" }
	end
	local lv = d.up[k]
	if lv >= u.max then
		return { err = "最大です" }
	end
	if not pay(d, u.cost(lv)) then
		return { err = "コインが足りません" }
	end
	d.up[k] = if k == "box" then lv + 10 else lv + 1
	return { ok = true }
end

-- 持っているクラスに切りかえる（無料）
function H.class(d, k)
	local v = G.CL[k]
	if not v then
		return { err = "ありません" }
	end
	if not d.ownCls[k] then
		return { err = "まだ持っていないクラスです" }
	end
	if d.cls == k then
		return { err = "使用中です" }
	end
	d.cls = k
	return { ok = true }
end

-- クラスロール：ジェム10個でランダムに1つ。もう持っているクラスが出たらコインに変わる
local CLROLL = 10
local rollRng = Random.new()
function H.classRoll(d)
	if (d.gems or 0) < CLROLL then
		return { err = "ジェムが足りません" }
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

-- 見た目：服・帽子・背中は持っていなければ買う。髪・顔・肌は無料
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
	local cost, need = 0, {}
	for _, k in { cfg.outfit, cfg.hat, cfg.cape } do
		if not d.own[k] then
			local item = G.OUTFITS[k] or G.HATS[k] or G.CAPES[k]
			cost += item.price
			table.insert(need, k)
		end
	end
	if cost > 0 and not pay(d, cost) then
		return { err = "コインが足りません" }
	end
	for _, k in need do
		d.own[k] = true
	end
	d.av = { skin = cfg.skin, hair = cfg.hair, hc = cfg.hc, face = cfg.face, eye = cfg.eye, outfit = cfg.outfit, ot = cfg.ot, hat = cfg.hat, cape = cfg.cape }
	return { ok = true, cost = cost }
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
	if not pay(d, pv.cost) then
		return { err = "コインが足りません" }
	end
	local big = rng:NextNumber() < 0.1
	for i = #d.mons, 1, -1 do
		if d.mons[i].uid == ua or d.mons[i].uid == ub then
			table.remove(d.mons, i)
		end
	end
	local m = { uid = d.nextUid, id = pv.id, lv = pv.lv or 1, rank = pv.rank + (if big then 1 else 0), shiny = pv.shiny }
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
	return { ok = true, big = big, id = m.id, rank = m.rank }
end

-- 孵す（useGem＝ジェムで今すぐ）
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
	local left = Eggs.def[e.r].t - (os.time() - e.t0)
	if #d.mons >= d.up.box then
		return { err = "モンスターBOXがいっぱいです" }
	end
	if left > 0 then
		if not useGem then
			return { err = "まだ孵りません" }
		end
		local cost = math.max(1, math.ceil(left / 600))
		if d.gems < cost then
			return { err = "ジェムが足りません" }
		end
		d.gems -= cost
	end
	local id, shiny = F.hatchRoll(rng, e.r, e.el)
	Daily.fix(d).h += 1
	table.remove(d.eggs, idx)
	PD.startEggs(d)
	local isNew = not d.dex[id]
	d.dex[id] = true
	table.insert(d.mons, { uid = d.nextUid, id = id, lv = 1, rank = 1, shiny = shiny or nil })
	d.nextUid += 1
	return { ok = true, id = id, shiny = shiny, new = isNew, rank = e.r }
end

-- イベント：デイリー報酬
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
