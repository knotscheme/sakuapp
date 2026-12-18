-- 計算式（純関数）。サーバーでだけ結果を決める（クライアントは表示だけ）
local Config = script.Parent:WaitForChild("Config")
local Eggs = require(Config:WaitForChild("Eggs"))
local Monsters = require(Config:WaitForChild("Monsters"))
local G = require(Config:WaitForChild("Game"))

local F = {}

local RORD = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Ultra" }
F.RORD = RORD

-- 融合でしか作れないモンスター（たまごからは出ない）
local FUSION_ONLY = { chimera = true, unicorn = true }

local function pickWeighted(rng: Random, keys: { string }, weights: { [string]: number }): string
	local total = 0
	for _, k in keys do
		total += weights[k] or 0
	end
	local t = rng:NextNumber() * total
	for _, k in keys do
		t -= weights[k] or 0
		if t <= 0 and (weights[k] or 0) > 0 then
			return k
		end
	end
	for _, k in keys do
		if (weights[k] or 0) > 0 then
			return k
		end
	end
	return keys[1]
end

-- ドロップするたまごのランク。minR＝下限（ボス報酬）、tame＝クラスの「たまごのランク+」
function F.rollEgg(rng: Random, diff: string, stage: number, minR: string?, tame: number?, tbl: any?): string
	local T = tbl or Eggs.dropWeights
	local W = T[diff] or T.Normal
	local up = (1 + 0.15 * (stage - 1)) * (1 + (tame or 0))
	local keys = {}
	local started = minR == nil
	for _, k in Eggs.order do
		if k == minR then
			started = true
		end
		if started then
			table.insert(keys, k)
		end
	end
	local w = {}
	-- 深いボス・クラス補正は、下限より上のランクほど強く効く（1つ上で×up、2つ上で×up²…）
	for i, k in keys do
		w[k] = (W[k] or 0) * up ^ (i - 1)
		if i == 1 and w[k] == 0 then
			w[k] = 1
		end
	end
	return pickWeighted(rng, keys, w)
end

-- 孵化の結果：レア度を決めて、たまごの属性の同じレア度から選ぶ（いなければ全属性から）。色違い2%
function F.hatchRoll(rng: Random, eggRank: string, el: string): (string, boolean)
	local def = Eggs.def[eggRank]
	local rar = pickWeighted(rng, RORD, def.rt)
	local function pool(r: string, sameEl: boolean)
		local o = {}
		for id, m in Monsters do
			if not m.boss and not m.foe and not m.xm and not FUSION_ONLY[id] and m.r == r and (not sameEl or m.el == el) then
				table.insert(o, id)
			end
		end
		table.sort(o)
		return o
	end
	local p = pool(rar, true)
	if #p == 0 then
		p = pool(rar, false)
	end
	if #p == 0 then
		p = pool("Common", false)
	end
	return p[rng:NextInteger(1, #p)], rng:NextNumber() < 0.02
end

-- 魔導書の効果（攻撃倍率・攻撃速度・会心・技までの回数）
function F.bookOf(bk: string?, id: string)
	local b = G.BOOKS[bk or "novice"] or G.BOOKS.novice
	local m = Monsters[id]
	return {
		atk = 1 + (b.atk or 0) + (if b.el and m and m.el == b.el then b.ea else 0),
		spd = 1 + (b.spd or 0),
		crit = b.crit or 0,
		wz = b.wz or 5,
	}
end

-- モンスターの攻撃力（試作の mAtk と同じ式）。upAtk＝アップグレード「モンスター強化」のLv
function F.mAtk(m, cls: string, bk: string?, upAtk: number?): number
	local v = Monsters[m.id]
	if not v or not v.atk then
		return 0
	end
	local r = G.RAR[v.r or "Common"]
	local C = G.CL[cls] or G.CL.BeastTamer
	return math.floor(v.atk * r.m * (1 + 0.08 * ((m.lv or 1) - 1)) * 1.25 ^ ((m.rank or 1) - 1) * (C.mA or 1) * F.bookOf(bk, m.id).atk * (1 + 0.03 * ((upAtk or 1) - 1)) + 0.5)
end

-- 街のアップグレード（最大Lv100）。Lv10までは前と同じ値段・効果、そこから先はゆっくり伸びて値段は重くなる
F.UP_MAX = 100
-- 強化の値段：Lv50 からは上がり方をゆるく（2026-12-10 調整：Lv50 までと同じ値段から、指数 1.5 で上がる）
function F.upCost(k: string, l: number): number
	local function raw(x: number): number
		return if k == "atk" then 200 * x ^ (if x < 10 then 1.5 else 1.7) else 300 * x ^ (if x < 10 then 1.6 else 1.75)
	end
	local c = if l < 50 then raw(l) else raw(50) * (l / 50) ^ 1.5
	return if l < 10 then math.floor(c + 0.5) else math.floor(c / 100 + 0.5) * 100
end
-- 放置効率：たまる時間の上限（時間）と、1時間あたりの倍率
-- 強化をダイヤで払うとき：コインの値段 ÷ 300（切り上げ）
function F.upGem(coins: number): number
	return math.max(1, math.ceil(coins / 300))
end
function F.idleH(l: number): number
	return 1 + math.min(l, 10) + math.floor(math.max(0, l - 10) / 15)
end
function F.idleR(l: number): number
	return 1 + 0.1 * math.min(l - 1, 9) + 0.03 * math.max(0, l - 10)
end

-- 強化（バトル）：体力＝テイマーの最大HPの倍率（Lv100で約3倍）、防御＝受けるダメージを減らす割合（Lv100で約30%）
-- 体力は敵のダメージの基準（bhp）を変えないので、上げたぶんだけ硬くなる
function F.hpUp(l: number?): number
	return 1 + 0.02 * ((l or 1) - 1)
end
function F.defUp(l: number?): number
	return 0.005 * ((l or 1) - 1) -- Lv100 で -49.5%（2026-12-10：0.3% → 0.5%）
end
-- 会心＝クリティカル率に足す（Lv100で+9.9%）、奥義＝奥義のダメージ倍率（Lv100で約3倍）
function F.critUp(l: number?): number
	return 0.001 * ((l or 1) - 1)
end
function F.ougiUp(l: number?): number
	return 1 + 0.02 * ((l or 1) - 1)
end
-- ダッシュ持久＝走れる時間の倍率（Lv100で4秒→約12秒）、ダッシュ回復＝回復の速さの倍率（Lv100で3秒→1秒）
function F.dashLen(l: number?): number
	return 1 + 0.02 * ((l or 1) - 1)
end
function F.dashReg(l: number?): number
	return 1 + 0.02 * ((l or 1) - 1)
end
-- たまご：ドロップ率の倍率（Lv100で約2倍）。孵化スピード＝孵化の時間の倍率（Lv100で -29.7%）は Eggs.time の中
function F.eggDrop(l: number?): number
	return 1 + 0.01 * ((l or 1) - 1)
end
-- バトルのコイン・モンスターの経験値の倍率（Lv100で約2倍）
function F.coinUp(l: number?): number
	return 1 + 0.01 * ((l or 1) - 1)
end
function F.mexpUp(l: number?): number
	return 1 + 0.01 * ((l or 1) - 1)
end

-- テイマーのHP：レベルのHP（敵の攻撃の基準）＋連れているモンスターの攻撃力の合計の80%（レベルのHPの3倍まで）。st＝管理者イベントの倍率
-- 敵の強さの基準（2026-12-10）：前はバトル開始時の自分たちの攻撃力から決めていた（強くなっても敵も同じだけ強くなっていた）。
-- いまはダンジョンごとに決まった値。WAVE が進むと 1.1倍ずつ。人数が多いと 0.5+0.5×人数 倍、ハードは 1.5倍
-- この値が「おすすめ戦闘力」（F.power と同じものさし）
F.DBASE = { Grassland = 80, Volcano = 130, AbyssTemple = 220, SkyRuins = 380, DemonCitadel = 650, Xmas = 300 }
F.RBASE = 1800 -- レイド（ノーマル）。難易度の hp 倍率をこのあとにかける
-- 戦闘力：先頭のモンスターの攻撃力（ほかの子の2割を足したもの）× 攻撃の速さ。敵のHPの基準と同じものさし
function F.power(d): number
	local party = {}
	for _, uid in d.party or {} do
		for _, m in d.mons or {} do
			if m.uid == uid then
				table.insert(party, m)
			end
		end
	end
	if #party == 0 then
		return 0
	end
	local a = F.leadAtk(party, 1, d.cls, d.book, d.up and d.up.atk)
	return math.floor(a * F.bookOf(d.book, party[1].id).spd / 1.1 * 1.6 + 0.5)
end

function F.heroHp(lv: number, party, cls: string, st: number?, upHp: number?): (number, number)
	local bhp = (300 + 40 * (lv - 1)) * (st or 1)
	local mb = 0
	for _, m in party do
		mb += F.mAtk(m, cls, nil, nil)
	end
	-- upHp：強化の「体力」のレベル（最大HPだけを倍にする。bhp はそのまま）
	return math.floor((bhp + math.min(mb * 0.8 * (st or 1), bhp * 3)) * F.hpUp(upHp) + 0.5), bhp
end

-- マップに出る1体目の攻撃力（控えの攻撃力の20%を足す）
function F.leadAtk(party, i: number, cls: string, bk: string?, upAtk: number?): number
	local s = F.mAtk(party[i], cls, bk, upAtk)
	for j, m in party do
		if j ~= i then
			s += 0.2 * F.mAtk(m, cls, bk, upAtk)
		end
	end
	return math.floor(s + 0.5)
end

-- 属性の相性
function F.elemM(a: string?, d: string?, cls: string): number
	if not a or not d then
		return 1
	end
	if G.BEAT[a] == d then
		return (G.CL[cls] and G.CL[cls].adv) or 1.5
	elseif G.BEAT[d] == a then
		return if G.CL[cls] and G.CL[cls].noWeak then 1 else 0.75
	end
	return 1
end

-- "#rrggbb" → Color3
function F.hex(h: string): Color3
	return Color3.fromHex(h)
end

return F
