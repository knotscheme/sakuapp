--!strict
-- ペット：見た目だけの なかま（強さは かわらない）。1匹だけ ついて くる
--  * 手に入れかた：rush … スライム・ラッシュを 1回 クリア／coins … コインで むかえる／egg … たまごから
--  * なつき度は 見た目（しぐさ・進化）だけ
local CollectionService = game:GetService("CollectionService")

local PetConfig = {}

export type Pet = { Id: string, Name: string, Desc: string, Name2: string, Desc2: string, How: string, Price: number?, Color: Color3 }

PetConfig.TAG = "HA_Pet"
PetConfig.First = "slime"
PetConfig.List = {
	{ Id = "slime", Name = "ミニスライム", Desc = "研究所で生まれた最初の仲間。ぷるぷるはねてついてくる", Name2 = "キングスライム", Desc2 = "王かんをかぶった大きなスライム。背中はぷるぷるの特等席", How = "rush", Color = Color3.fromRGB(120, 235, 80) },
	{ Id = "wolf", Name = "子オオカミ", Desc = "走るのが大好き。奥義を使うと遠ぼえで応援する", Name2 = "双尾の銀狼", Desc2 = "二本のしっぽを持つ銀色の狼。背中に乗せて風のように走る", How = "coins", Price = 3000, Color = Color3.fromRGB(130, 200, 255) },
	{ Id = "fire", Name = "ひのたま", Desc = "ふわふわ浮かぶ小さな炎。うれしいと大きく燃える", Name2 = "蒼炎の精霊", Desc2 = "腹に青い炎を宿した精霊。背中に乗せて低く飛ぶ", How = "coins", Price = 5000, Color = Color3.fromRGB(255, 150, 60) },
	{ Id = "bee", Name = "こばち", Desc = "はちみつが大好物。勝つとくるくる飛び回る", Name2 = "黄金の蜂騎士", Desc2 = "金の剣とよろいの騎士。羽音をひびかせて空を飛ぶ", How = "egg", Color = Color3.fromRGB(255, 205, 60) },
	{ Id = "rabbit", Name = "月うさぎ", Desc = "月の光を集めるうさぎ。ぴょんと高くはねる", Name2 = "月の輪うさぎ", Desc2 = "光る月の輪に乗るうさぎ。輪の中にいっしょに座れる", How = "egg", Color = Color3.fromRGB(150, 160, 255) },
	{ Id = "dragon", Name = "ミニドラゴン", Desc = "いちばん珍しい仲間。小さなつばさで空を飛ぶ", Name2 = "天空竜", Desc2 = "青く光るつばさを広げた竜。背中に乗せて空をかける", How = "egg", Color = Color3.fromRGB(80, 215, 220) },
} :: { Pet }

-- なつき度：つれて 試合を すると ふえる。強さは かわらない
PetConfig.Need = { 0, 20, 50, 90, 140, 200, 270, 350, 440, 550 } -- その レベルに なるまでの 合計
PetConfig.Max = #PetConfig.Need
PetConfig.Play = 10 -- 1試合
PetConfig.Stroke, PetConfig.StrokeMax = 2, 5 -- なでた とき・1日の 回数
PetConfig.Same = 60 -- たまごから おなじ ペットが 出た とき
PetConfig.Gesture = 5 -- この レベルから 新しい しぐさ
PetConfig.Evolve = 10 -- 進化して 大きく なり、ロビーで 乗れる
PetConfig.RideSpeed = 1.3 -- 乗って いる ときの はやさ（ロビーだけ）

-- たまご：1つずつ あたためる。Weight の 合計は 100（そのまま 画面に 出す）
--  * star は ダイヤで 買うので、もって いない ペットだけが 出る（ダブらない・ぜんぶ そろったら 売らない）
PetConfig.Eggs = {
	{ Id = "coin", Name = "ふしぎなたまご", Matches = 5, Coins = 2500, Color = Color3.fromRGB(120, 235, 80), Weight = { bee = 45, rabbit = 40, dragon = 15 } },
	{ Id = "star", Name = "星のたまご", Matches = 3, Diamonds = 100, New = true, Color = Color3.fromRGB(120, 190, 255), Weight = { bee = 35, rabbit = 35, dragon = 30 } },
} :: { any }

local byId: { [string]: Pet } = {}
for _, p in PetConfig.List do
	byId[p.Id] = p
end

function PetConfig.get(id: any): Pet?
	return typeof(id) == "string" and byId[id] or nil
end

-- Own[Id] = true（もっている）、On = つれて いる ペット（"" は お留守番）、Xp[Id] = なつき度の 合計
-- Egg = { Id, Left＝あと なん試合, Pick＝えらんだ 中身（えらべる 地域だけ） }、Day・Rub＝きょう なでた 回数
function PetConfig.defaultState(): any
	return { Own = {}, On = "", Xp = {}, Day = 0, Rub = 0 }
end

function PetConfig.egg(id: any): any
	for _, e in PetConfig.Eggs do
		if e.Id == id then
			return e
		end
	end
	return nil
end

function PetConfig.migrate(raw: any): any
	local s = PetConfig.defaultState()
	if typeof(raw) ~= "table" then
		return s
	end
	if typeof(raw.Own) == "table" then
		for id, v in raw.Own do
			if v == true and byId[id] then
				s.Own[id] = true
			end
		end
	end
	local function int(v: any, hi: number): number
		return typeof(v) == "number" and v == v and math.floor(math.clamp(v, 0, hi)) or 0
	end
	if typeof(raw.Xp) == "table" then
		for id in byId do
			s.Xp[id] = raw.Xp[id] ~= nil and int(raw.Xp[id], PetConfig.Need[PetConfig.Max]) or nil
		end
	end
	s.Day, s.Rub = int(raw.Day, 1e7), int(raw.Rub, 99)
	local e = raw.Egg
	local ed = typeof(e) == "table" and PetConfig.egg(e.Id)
	if ed then
		s.Egg = { Id = ed.Id, Left = int(e.Left, ed.Matches), Pick = typeof(e.Pick) == "string" and ed.Weight[e.Pick] and e.Pick or nil }
	end
	if raw.On == "" or typeof(raw.On) == "string" and s.Own[raw.On] then
		s.On = raw.On
	end
	return s
end

-- つれて いく（"" で お留守番）
function PetConfig.equip(p: any, id: any): (boolean, string?)
	if id ~= "" and not (typeof(id) == "string" and p.Pets.Own[id]) then
		return false, "NOT_OWNED"
	end
	p.Pets.On = id
	return true
end

-- スライム・ラッシュを クリアした：はじめてなら ミニスライムが ついて くる（ほかの ペットを つれて いたら かえない）
function PetConfig.rushed(p: any): string?
	for _, d in PetConfig.List do
		if d.How == "rush" and not p.Pets.Own[d.Id] then
			p.Pets.Own[d.Id] = true
			if p.Pets.On == "" then
				p.Pets.On = d.Id
			end
			return d.Id
		end
	end
	return nil
end

-- コインで むかえる。すぐ つれて いく
function PetConfig.buy(p: any, id: any): (boolean, string?)
	local d = PetConfig.get(id)
	if not d or d.How ~= "coins" or not d.Price then
		return false, "BAD_ITEM"
	elseif p.Pets.Own[d.Id] then
		return false, "OWNED"
	elseif p.Coins < d.Price then
		return false, "NO_COINS"
	end
	p.Coins -= d.Price
	p.Pets.Own[d.Id] = true
	p.Pets.On = d.Id
	return true
end

------------------------------------------------------------ なつき度
function PetConfig.level(xp: any): number
	local n = 1
	for i, need in PetConfig.Need do
		if (tonumber(xp) or 0) >= need then
			n = i
		end
	end
	return n
end
-- つぎの レベルまでの すすみ（0〜1）
function PetConfig.ratio(xp: any): number
	local lv = PetConfig.level(xp)
	local a, b = PetConfig.Need[lv], PetConfig.Need[lv + 1]
	return b and math.clamp(((tonumber(xp) or 0) - a) / (b - a), 0, 1) or 1
end
-- 進化して いるか・いまの すがた（モデルと 絵の 名前）・名前・説明
function PetConfig.evolved(p: any, id: any): boolean
	return typeof(id) == "string" and byId[id] ~= nil and p.Pets.Own[id] == true and PetConfig.level(p.Pets.Xp[id]) >= PetConfig.Evolve
end
function PetConfig.form(id: string, lv: any): string
	return (tonumber(lv) or 1) >= PetConfig.Evolve and byId[id] and id .. "2" or id
end
function PetConfig.name(d: Pet, lv: any): string
	return (tonumber(lv) or 1) >= PetConfig.Evolve and d.Name2 or d.Name
end
-- まえの レベル・あとの レベル
function PetConfig.addXp(p: any, id: string, n: number): (number, number)
	local X = p.Pets.Xp
	local a = X[id] or 0
	X[id] = math.clamp(a + n, 0, PetConfig.Need[PetConfig.Max])
	return PetConfig.level(a), PetConfig.level(X[id])
end

-- 試合が おわった：つれて いる ペットと、あたためて いる たまご
function PetConfig.played(p: any): any
	local res: any = {}
	local on = p.Pets.On
	if on ~= "" then
		local a, b = PetConfig.addXp(p, on, PetConfig.Play)
		if b > a then
			res.id, res.lv = on, b
		end
	end
	local e = p.Pets.Egg
	if e and e.Left > 0 then
		e.Left -= 1
		res.ready = e.Left == 0
	end
	return res
end

-- なでた（1日 StrokeMax 回まで ふえる）
function PetConfig.stroke(p: any, day: number): (boolean, number?, number?)
	local s = p.Pets
	if s.On == "" then
		return false
	end
	if s.Day ~= day then
		s.Day, s.Rub = day, 0
	end
	if s.Rub >= PetConfig.StrokeMax then
		return false
	end
	s.Rub += 1
	return true, PetConfig.addXp(p, s.On, PetConfig.Stroke)
end

------------------------------------------------------------ たまご
-- いま 出る ペットと 確率（％）。合計 100。ならびは List の じゅん
function PetConfig.odds(ed: any, own: any): { { Id: string, Pct: number } }
	local out, sum = {}, 0
	for pass = 1, 2 do
		for _, d in PetConfig.List do
			local w = ed.Weight[d.Id]
			if w and (pass == 2 or not ed.New or not own[d.Id]) then
				table.insert(out, { Id = d.Id, Pct = w })
				sum += w
			end
		end
		if sum > 0 then
			break
		end
	end
	for _, o in out do
		o.Pct = o.Pct * 100 / sum
	end
	return out
end
-- ぜんぶ もって いるか（ダイヤの たまごは もう 売らない）
function PetConfig.complete(ed: any, own: any): boolean
	for id in ed.Weight do
		if not own[id] then
			return false
		end
	end
	return true
end

-- choose … ランダムの 有料アイテムを 売れない 地域の 人（ダイヤの たまごは 中身を えらんで 買う）
function PetConfig.buyEgg(p: any, id: any, pick: any, choose: boolean): (boolean, string?)
	local ed = PetConfig.egg(id)
	if not ed then
		return false, "BAD_ITEM"
	elseif p.Pets.Egg then
		return false, "EGG_BUSY"
	elseif ed.New and PetConfig.complete(ed, p.Pets.Own) then
		return false, "OWNED"
	end
	local want = nil
	if ed.Diamonds and choose then
		if typeof(pick) ~= "string" or not ed.Weight[pick] or p.Pets.Own[pick] then
			return false, "EGG_PICK"
		end
		want = pick
	elseif pick ~= "" and pick ~= nil then
		return false, "LOADING" -- 画面と サーバーで 売りかたが ちがう ときは 売らない
	end
	if ed.Diamonds then
		if p.Diamonds < ed.Diamonds then
			return false, "NO_DIAMONDS"
		end
		p.Diamonds -= ed.Diamonds
	else
		if p.Coins < ed.Coins then
			return false, "NO_COINS"
		end
		p.Coins -= ed.Coins
	end
	p.Pets.Egg = { Id = ed.Id, Left = ed.Matches, Pick = want }
	return true
end

-- かえす。roll … 0〜1 の 乱数。{ id, new, xp }
function PetConfig.hatch(p: any, roll: number): (boolean, any)
	local s = p.Pets
	local e = s.Egg
	local ed = e and PetConfig.egg(e.Id)
	if not ed or e.Left > 0 then
		return false, "NOT_YET"
	end
	local id = e.Pick
	if not id then
		local r = roll * 100
		for _, o in PetConfig.odds(ed, s.Own) do
			id = o.Id
			r -= o.Pct
			if r < 0 then
				break
			end
		end
	end
	s.Egg = nil
	local new = not s.Own[id]
	s.Own[id] = true
	if not new then
		PetConfig.addXp(p, id, PetConfig.Same)
	end
	return true, { id = id, new = new, xp = new and 0 or PetConfig.Same }
end

-- 乗る・おりる（サーバー）。lobby … ロビーに いるか
function PetConfig.ride(char: Instance, p: any, lobby: boolean, on: boolean): (boolean, string?)
	if on and not lobby then
		return false, "IN_MATCH"
	elseif on and not PetConfig.evolved(p, p.Pets.On) then
		return false, "NOT_OWNED"
	end
	char:SetAttribute("HA_Ride", on or nil)
	return true
end

-- キャラに しるしを つける（見た目は みんなの 画面の PetFX が 出す）
function PetConfig.wear(char: Instance?, p: any)
	if not char or not p or not p.Pets then
		return
	end
	local on = p.Pets.On
	if char:GetAttribute("HA_Pet") ~= on or not PetConfig.evolved(p, on) then
		char:SetAttribute("HA_Ride", nil) -- ペットが かわったら おりる
	end
	char:SetAttribute("HA_PetLv", PetConfig.level(p.Pets.Xp[on]))
	char:SetAttribute("HA_Pet", on ~= "" and on or nil)
	CollectionService:AddTag(char, PetConfig.TAG)
end

return PetConfig
