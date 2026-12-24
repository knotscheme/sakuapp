--!strict
-- ガチャの しくみ（サーバーだけが ひく。結果は サーバーの 乱数で きまる）
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local MasteryConfig = require(Shared:WaitForChild("Config"):WaitForChild("MasteryConfig"))
local GachaConfig = require(Shared:WaitForChild("Config"):WaitForChild("GachaConfig"))
local ShopConfig = require(Shared:WaitForChild("Config"):WaitForChild("ShopConfig"))
local CosmeticConfig = require(Shared:WaitForChild("Config"):WaitForChild("CosmeticConfig"))

local GachaService = {}
GachaService.__index = GachaService

-- deps: { rng = Random?, now = () -> number }
function GachaService.new(deps: any)
	local self = setmetatable({}, GachaService)
	self.rng = deps and deps.rng or Random.new()
	self.now = deps and deps.now or os.time
	return self
end

function GachaService.defaultState()
	return { Pity = 0, Pulls = 0, FreeDay = -1, FirstTen = false, Owned = {}, Equip = {}, Metal = {}, Hist = {}, Rift = { Pity = 0, FirstTen = false } }
end

-- 天井と 初回半額の いれもの（ラボは むかしから g の じか）
local function slotOf(g: any, bannerId: string): any
	return if bannerId == "rift" then g.Rift else g
end

-- 保存データを なおす
function GachaService.migrate(raw: any)
	local g = GachaService.defaultState()
	if typeof(raw) ~= "table" then
		return g
	end
	local function n(v, lo, hi)
		return typeof(v) == "number" and v == v and math.clamp(math.floor(v), lo, hi) or lo
	end
	g.Pity = n(raw.Pity, 0, GachaConfig.Pity)
	g.Pulls = n(raw.Pulls, 0, 1e9)
	g.FreeDay = typeof(raw.FreeDay) == "number" and math.floor(raw.FreeDay) or -1
	g.FirstTen = raw.FirstTen == true
	if typeof(raw.Rift) == "table" then
		g.Rift.Pity = n(raw.Rift.Pity, 0, GachaConfig.Pity)
		g.Rift.FirstTen = raw.Rift.FirstTen == true
	end
	if typeof(raw.Owned) == "table" then
		for id, c in raw.Owned do
			local it = GachaConfig.get(id)
			if it and typeof(c) == "number" and c >= 1 then
				g.Owned[id] = math.min(9999, math.floor(c))
			end
		end
	end
	if typeof(raw.Equip) == "table" then
		for _, slot in GachaConfig.Slots do
			local id = raw.Equip[slot]
			local it = GachaConfig.get(id)
			if it and it.Kind == slot and g.Owned[id] then
				g.Equip[slot] = id
			end
		end
	end
	if typeof(raw.Metal) == "table" then
		for id, v in raw.Metal do
			if v == true and typeof(id) == "string" then
				g.Metal[id] = true
			end
		end
	end
	if typeof(raw.Hist) == "table" then
		for _, h in raw.Hist do
			if typeof(h) == "table" and GachaConfig.get(h.id) and typeof(h.t) == "number" then
				table.insert(g.Hist, { id = h.id, t = h.t })
				if #g.Hist >= GachaConfig.HistoryMax then
					break
				end
			end
		end
	end
	return g
end

function GachaService.clone(g: any)
	return {
		Pity = g.Pity,
		Pulls = g.Pulls,
		FreeDay = g.FreeDay,
		FirstTen = g.FirstTen,
		Owned = table.clone(g.Owned),
		Equip = table.clone(g.Equip),
		Metal = table.clone(g.Metal),
		Hist = table.clone(g.Hist),
		Rift = table.clone(g.Rift),
	}
end

-- 1こ もらう。{ id, new, refund, coins, metal } を かえす
function GachaService:_grant(p: any, it: any)
	local g = p.Gacha
	local res = { id = it.Id, rarity = it.Rarity, new = false, refund = 0, coins = 0, metal = false }
	if it.Kind == "coins" then
		res.coins = it.Amount or 0
		p.Coins += res.coins
		return res
	end
	local had = (g.Owned[it.Id] or 0) > 0
	g.Owned[it.Id] = (g.Owned[it.Id] or 0) + 1
	if it.Kind == "job" then
		if had or p.OwnedJobs[it.Ref] then
			-- 2体目：メタリックカラーが ひらく（3体目からは コイン）
			if not g.Metal[it.Ref] then
				g.Metal[it.Ref] = true
				res.metal = true
			else
				res.refund = 300
			end
		else
			res.new = true
		end
		p.OwnedJobs[it.Ref] = true
	elseif it.Kind == "aura" then
		if p.OwnedAuras[it.Ref] then
			res.refund = GachaConfig.Rarity[it.Rarity].Refund
		else
			res.new = true
		end
		p.OwnedAuras[it.Ref] = true
	elseif it.Kind == "num" then
		if p.OwnedNumbers[it.Ref] then
			res.refund = GachaConfig.Rarity[it.Rarity].Refund
		else
			res.new = true
		end
		p.OwnedNumbers[it.Ref] = true
	else
		if had then
			res.refund = GachaConfig.Rarity[it.Rarity].Refund
		else
			res.new = true
		end
	end
	p.Coins += res.refund
	return res
end

-- mode: "free" / "one" / "ten"、bannerId: "lab"（なければ これ）/ "rift"。 ok, 結果 or err
-- best … さいしょの 1回だけ ★4 いじょうを 約束する（はじめての道）
function GachaService:pull(p: any, mode: string, bannerId: string?, best: boolean?): (boolean, any)
	local g = p.Gacha
	local bn = GachaConfig.banner(bannerId)
	if not bn then
		return false, "BAD_BANNER"
	end
	local sl = slotOf(g, bn.Id)
	local n, cost = 1, 0
	local today = GachaConfig.day(self.now())
	if mode == "free" then
		if g.FreeDay == today then
			return false, "FREE_USED"
		end
	elseif mode == "one" then
		cost = GachaConfig.Cost.One
	elseif mode == "ten" then
		n = 10
		cost = sl.FirstTen and GachaConfig.Cost.Ten or GachaConfig.Cost.FirstTen
	else
		return false, "BAD_MODE"
	end
	if p.Coins < cost then
		return false, "NO_COINS"
	end
	p.Coins -= cost
	if mode == "free" then
		g.FreeDay = today
	elseif mode == "ten" then
		sl.FirstTen = true
	end
	local out = {}
	local good = false
	for i = 1, n do
		-- 10連の さいごは ★3 いじょう ほしょう
		local minR = best and 4 or (n == 10 and i == n and not good) and 3 or nil
		local it = GachaConfig.roll(self.rng, minR, bn.Id)
		if it.Rarity >= 3 then
			good = true
		end
		g.Pulls += 1
		if it.Rarity >= 5 then
			sl.Pity = 0
		else
			sl.Pity = math.min(GachaConfig.Pity, sl.Pity + 1)
		end
		table.insert(out, self:_grant(p, it))
		table.insert(g.Hist, 1, { id = it.Id, t = self.now() })
	end
	while #g.Hist > GachaConfig.HistoryMax do
		table.remove(g.Hist)
	end
	return true, out
end

-- 天井：すきな ★5 を もらう
function GachaService:claimPity(p: any, id: string): (boolean, any)
	local g = p.Gacha
	local it = GachaConfig.get(id)
	if not it or it.Rarity ~= 5 or it.Banner == "pass" then
		return false, "BAD_ITEM"
	end
	local sl = slotOf(g, it.Banner or "lab") -- その キャラの ガチャの 天井だけ つかう
	if sl.Pity < GachaConfig.Pity then
		return false, "NOT_YET"
	end
	sl.Pity = 0
	local r = self:_grant(p, it)
	table.insert(g.Hist, 1, { id = it.Id, t = self.now() })
	while #g.Hist > GachaConfig.HistoryMax do
		table.remove(g.Hist)
	end
	return true, { r }
end

-- コインショップで 買う（KO演出・日替わり）。ok, 品物 or err
function GachaService:buy(p: any, id: string): (boolean, any)
	local it = GachaConfig.get(id)
	local price = it and ShopConfig.price(id, GachaConfig.day(self.now()))
	if not it or not price then
		return false, "SOLD_OUT"
	end
	if ShopConfig.has(p, it) then
		return false, "OWNED"
	end
	if p.Coins < price then
		return false, "NO_COINS"
	end
	p.Coins -= price
	self:_grant(p, it)
	if it.Kind == "aura" then
		p.Aura = it.Ref
	elseif it.Kind == "num" then
		p.Number = it.Ref
	elseif GachaConfig.isGear(it.Kind) then
		p.Gacha.Equip[it.Kind] = it.Id
	end
	return true, it
end

-- そうび（id = nil / "" で はずす）
function GachaService:equip(p: any, slot: string, id: string?): (boolean, string?)
	local g = p.Gacha
	if not GachaConfig.SlotName[slot] then
		return false, "BAD_SLOT"
	end
	if id == nil or id == "" or id == "none" then
		g.Equip[slot] = nil
		return true
	end
	local it = GachaConfig.get(id)
	if not it or it.Kind ~= slot or not g.Owned[it.Id] then
		return false, "NOT_OWNED"
	end
	g.Equip[slot] = it.Id
	return true
end

-- 見た目に つかう まとめ（Ref の 名前）
function GachaService.look(p: any): { [string]: string }
	local out = {}
	local g = p and p.Gacha
	if not g then
		return out
	end
	for slot, id in g.Equip do
		local it = GachaConfig.get(id)
		if it then
			out[slot] = it.Ref or it.Id
		end
	end
	if p.Job and g.Metal[p.Job] and g.UseMetal ~= false then
		out.metal = p.Job
	end
	-- 熟練度：称号は ガチャの 称号より 優先、色ちがいは つかっている タイプだけ
	local ms = p.Mastery
	if ms then
		out.title = ms.Title and MasteryConfig.titleOf(ms.Title.Job, ms.Title.Lv) or out.title
		if p.Job and ms.Color[p.Job] then
			out.metal = p.Job
			out.tone = ms.Color[p.Job]
		end
	end
	return out
end

GachaService._CosmeticConfig = CosmeticConfig
return GachaService
