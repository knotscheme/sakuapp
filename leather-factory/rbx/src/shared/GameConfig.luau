-- レザーファクトリー：数字ぜんぶ（サーバーと画面の両方が読む）
local C = {}

-- ================= 世界の 寸法 =================
C.MEADOW_R = 126 -- もふもふの森（共有の 狩り場）の 半径（v17 で 1.5倍＝広さ 約2倍）
C.ROAD_R = 158 -- お客さんが 歩く 環状道路の 中心半径
C.ROAD_W = 14
C.PLOT_R = 222 -- 工房の 中心までの 半径
C.PLOT_W = 96 -- 工房の 横幅（x）
C.PLOT_D = 84 -- 工房の 奥行き（z）
C.WALK = 28 -- 歩く速さ（ふつうは 16）
C.SLOTS_MAX = 12 -- 棚の 置き場の 最大
C.SLOTS = 8 -- 工房の 数（＝最大人数）

-- 工房の 置き場所（ローカル -Z が 森の ほう）
function C.slotCF(slot)
	local a = (slot - 1) / C.SLOTS * math.pi * 2
	local pos = Vector3.new(math.cos(a), 0, math.sin(a)) * C.PLOT_R
	return CFrame.lookAt(pos, Vector3.zero), a
end
-- その 場所が どこかの 工房（お店）の 中か
function C.inPlot(pos)
	local r = Vector3.new(pos.X, 0, pos.Z).Magnitude
	if math.abs(r - C.PLOT_R) > C.PLOT_D / 2 + 2 then
		return false
	end
	for i = 1, C.SLOTS do
		local l = C.slotCF(i):PointToObjectSpace(pos)
		if math.abs(l.X) <= C.PLOT_W / 2 + 1 and math.abs(l.Z) <= C.PLOT_D / 2 + 1 then
			return true
		end
	end
	return false
end

-- ================= もふもふ（動物） =================
-- v = 落とす ぬけがらの 種類、n = 落とす数、w = 出やすさ、
-- bonus = { v, p } まれに もう1枚（p の 確率）、fly = 空を 飛ぶ 高さ、rare = 図鑑の 星
C.CREATURES = {
	buta = { name = "ぶたっこ", hp = 2, v = "n", n = 1, w = 30, speed = 7, size = 1, rare = 1, habit = "森の あちこちで ぶうぶう" },
	usagi = { name = "ウサもふ", hp = 2, v = "n", n = 1, w = 24, speed = 12, size = 0.85, rare = 1, bonus = { v = "e", p = 0.04 }, habit = "すばしっこく ぴょんぴょん" },
	moo = { name = "もふウシ", hp = 4, v = "n", n = 2, w = 24, speed = 6, size = 1.25, rare = 1, habit = "のんびり 草を はむ" },
	shika = { name = "もふジカ", hp = 5, v = "n", n = 2, w = 14, speed = 11, size = 1.1, rare = 2, bonus = { v = "e", p = 0.12 }, habit = "角に 花を かざる おしゃれさん" },
	inoshishi = { name = "イノもふ", hp = 6, v = "n", n = 2, w = 12, speed = 10, size = 1.1, rare = 2, bonus = { v = "e", p = 0.15 }, habit = "まっすぐ 走るのが 大好き" },
	tokage = { name = "ちびトカゲ", hp = 4, v = "e", n = 1, w = 10, speed = 10, size = 0.9, rare = 2, habit = "日なたで ちょろちょろ" },
	wani = { name = "ワニっこ", hp = 7, v = "e", n = 1, w = 9, speed = 8, size = 1.1, rare = 2, bonus = { v = "c", p = 0.06 }, habit = "大きな 口で にっこり" },
	kuma = { name = "もふグマ", hp = 14, v = "e", n = 2, w = 5, speed = 6, size = 1.35, rare = 3, bonus = { v = "c", p = 0.12 }, habit = "はちみつの においに つられて 来る" },
	hebi = { name = "キラキラヘビ", hp = 9, v = "c", n = 1, w = 5, speed = 9, size = 1, rare = 3, habit = "うろこが キラキラ 光る" },
	ei = { name = "そらエイ", hp = 10, v = "c", n = 1, w = 4, speed = 9, size = 1.1, rare = 3, fly = 13, bonus = { v = "g", p = 0.08 }, habit = "空を ひらひら 泳ぐ" },
	zou = { name = "もふゾウ", hp = 30, v = "n", n = 5, w = 2.5, speed = 4, size = 1.9, rare = 4, bonus = { v = "g", p = 0.1 }, habit = "大きいけど とても やさしい" },
	same = { name = "そらザメ", hp = 18, v = "c", n = 2, w = 2, speed = 12, size = 1.2, rare = 4, fly = 17, bonus = { v = "g", p = 0.15 }, habit = "空の 王者。でも 歯は ふわふわ" },
	yagi = { name = "メェもふヤギ", hp = 3, v = "n", n = 1, w = 20, speed = 8, size = 0.95, rare = 1, bonus = { v = "e", p = 0.05 }, habit = "なんでも もぐもぐ 食べる" },
	uma = { name = "もふウマ", hp = 8, v = "n", n = 3, w = 10, speed = 14, size = 1.15, rare = 2, bonus = { v = "e", p = 0.12 }, habit = "たてがみを なびかせて かけまわる" },
	kitsune = { name = "こんキツネ", hp = 6, v = "e", n = 1, w = 6, speed = 13, size = 0.95, rare = 3, bonus = { v = "c", p = 0.1 }, habit = "大きな しっぽが じまん" },
	kurage = { name = "そらクラゲ", hp = 7, v = "e", n = 2, w = 4, speed = 6, size = 1, rare = 3, fly = 15, bonus = { v = "c", p = 0.1 }, habit = "空に ぷかぷか うかぶ" },
	koi = { name = "そらゴイ", hp = 12, v = "c", n = 2, w = 3, speed = 10, size = 1, rare = 3, fly = 11, bonus = { v = "g", p = 0.06 }, habit = "空の 川を のぼる えんぎもの" },
	panda = { name = "もふパンダ", hp = 16, v = "e", n = 2, w = 3.5, speed = 5, size = 1.3, rare = 4, bonus = { v = "c", p = 0.15 }, habit = "ササを もって ごろごろ" },
	tyranno = { name = "ティラもふ", hp = 45, v = "c", n = 3, w = 1.2, speed = 7, size = 1.5, rare = 4, bonus = { v = "g", p = 0.15 }, habit = "大きな 口。でも 歯は ふわふわ" },
	hitsuji = { name = "金色ヒツジ", hp = 12, v = "g", n = 1, w = 2, speed = 10, size = 1.1, rare = 5, habit = "めったに 会えない 金の 毛" },
	unicorn = { name = "ゆめユニコーン", hp = 30, v = "g", n = 2, w = 0.7, speed = 11, size = 1.1, rare = 5, fly = 12, habit = "にじの たてがみで 空を かける" },
	dragon = { name = "もふドラゴン", hp = 70, v = "g", n = 3, w = 0.5, speed = 10, size = 1.4, rare = 5, fly = 22, bonus = { v = "g", p = 0.3 }, habit = "伝説の 空の ぬし" },
}
-- 図鑑の 並び
C.DEX_ORDER = { "buta", "usagi", "yagi", "moo", "shika", "inoshishi", "uma", "tokage", "wani", "kitsune", "kuma", "hebi", "ei", "kurage", "koi", "panda", "zou", "same", "tyranno", "hitsuji", "unicorn", "dragon", "boss" }
C.BOSS = { name = "もふもふ大ウシ", hp = 160, v = "g", n = 3, speed = 4, size = 3.2, extra = "e", extraN = 3, rare = 5, habit = "森の ぬし。みんなで ツルツルに しよう" }
function C.creatureDef(kind)
	return kind == "boss" and C.BOSS or C.CREATURES[kind]
end
-- 図鑑に 初めて のったときの ごほうび
function C.dexReward(kind)
	local d = C.creatureDef(kind)
	return math.floor(40 * d.hp ^ 0.9 * (d.rare or 1) / 5 + 0.5) * 5
end

-- 変異（ミュータント）：体力2倍・ぬけがらが 1段 いい種類に・1枚 多い
C.MUTANT_P = 0.02 -- ふだんの 確率
C.MUTANT_EVENT_P = 0.4 -- 変異タイムの 確率
C.MUTANTS = {
	{ k = "neon", name = "ネオン", col = Color3.fromRGB(80, 255, 200) },
	{ k = "crystal", name = "クリスタル", col = Color3.fromRGB(170, 210, 255) },
	{ k = "shadow", name = "シャドウ", col = Color3.fromRGB(150, 80, 255) },
	{ k = "flame", name = "フレイム", col = Color3.fromRGB(255, 120, 60) },
}
function C.upVariant(v)
	local o = C.VARIANTS[v].order
	return C.VAR_ORDER[math.min(#C.VAR_ORDER, o + 1)]
end

-- ================= 〇〇タイム（10分ごと） =================
C.EVENT_EVERY = 600
C.EVENT_FIRST = 240 -- サーバーが 始まってから 最初の タイムまで
C.EVENT_LEN = 180
C.EVENTS = {
	rare = { name = "レアタイム", icon = "🌈", desc = "めずらしい 動物が 4倍 出る！ レア率も UP", col = Color3.fromRGB(255, 140, 220) },
	mutant = { name = "変異タイム", icon = "🧬", desc = "光る 変異どうぶつが いっぱい！ いい ぬけがらを 落とす", col = Color3.fromRGB(150, 90, 255) },
	gold = { name = "ゴールドタイム", icon = "💰", desc = "お店の 売上が 2倍！", col = Color3.fromRGB(255, 200, 60) },
	boss = { name = "ボスラッシュ", icon = "👑", desc = "ボスが つぎつぎ 出てくる！ みんなで たおそう", col = Color3.fromRGB(255, 190, 60) },
	fluff = { name = "もふもふフィーバー", icon = "☁", desc = "動物が どっさり！ ぬけがら 2倍", col = Color3.fromRGB(150, 220, 255) },
}
C.EVENT_ORDER = { "fluff", "rare", "gold", "mutant", "boss" }
C.BOSS_CHECK = 50 -- この秒数ごとに
C.BOSS_CHANCE = 0.22 -- この確率で ボスが 出る
C.CREATURE_BASE = 24
C.CREATURE_PER_PLAYER = 2
C.CREATURE_MAX = 40
C.MAGNET = 11 -- ぬけがらを 自動で ひろう 距離

-- ================= 種類・色・ランク =================
C.VARIANTS = {
	n = { name = "ふつう", mul = 1.0, order = 1 },
	e = { name = "エキゾチック", mul = 1.6, order = 2 },
	c = { name = "クローム", mul = 2.2, order = 3 },
	g = { name = "ゴールデン", mul = 3.0, order = 4 },
}
C.VAR_ORDER = { "n", "e", "c", "g" }
-- 染めるとき ふつうの革が まれに 化ける
C.MUTATE = { { v = "g", p = 0.002 }, { v = "c", p = 0.006 }, { v = "e", p = 0.015 } }

C.COLORS = {
	{ k = "br", name = "茶", rgb = Color3.fromRGB(150, 96, 56), mul = 1.0, lv = 0 },
	{ k = "bk", name = "黒", rgb = Color3.fromRGB(44, 40, 46), mul = 1.1, lv = 1 },
	{ k = "rd", name = "赤", rgb = Color3.fromRGB(200, 44, 56), mul = 1.25, lv = 2 },
	{ k = "bl", name = "青", rgb = Color3.fromRGB(44, 92, 196), mul = 1.25, lv = 3 },
	{ k = "gr", name = "緑", rgb = Color3.fromRGB(46, 150, 86), mul = 1.3, lv = 4 },
	{ k = "wh", name = "白", rgb = Color3.fromRGB(244, 238, 226), mul = 1.5, lv = 5 },
	{ k = "au", name = "金", rgb = Color3.fromRGB(236, 186, 56), mul = 1.8, lv = 6 },
}
C.COLOR = {}
for i, c in C.COLORS do
	c.i = i
	C.COLOR[c.k] = c
end

C.RANKS = {
	{ name = "ノーマル", mul = 1.0, col = Color3.fromRGB(220, 220, 220) },
	{ name = "ファイン", mul = 1.5, col = Color3.fromRGB(110, 220, 120) },
	{ name = "マスター", mul = 2.5, col = Color3.fromRGB(120, 170, 255) },
	{ name = "レジェンド", mul = 5.0, col = Color3.fromRGB(255, 200, 60) },
}

-- 製品（need = 同じ色・種類の 完成革が 何枚いるか、mach = 必要な ミシンLv）
C.PRODUCTS = {
	{ k = "kc", name = "キーケース", base = 20, need = 1, t = 3, mach = 0 },
	{ k = "wl", name = "財布", base = 60, need = 2, t = 5, mach = 0 },
	{ k = "lw", name = "長財布", base = 150, need = 3, t = 7, mach = 1 },
	{ k = "bg", name = "バッグ", base = 400, need = 5, t = 10, mach = 2 },
}
C.PROD = {}
for i, p in C.PRODUCTS do
	p.i = i
	C.PROD[p.k] = p
end

-- 製品図鑑：製品 × ランクを 初めて 作ったときの ごほうび
function C.pdexKey(prod, rank)
	return prod .. "_" .. rank
end
function C.pdexReward(prod, rank)
	return math.floor(C.PROD[prod].base * C.RANKS[rank].mul * 5 + 0.5)
end

-- ================= アイテムの キー =================
-- 原皮 H_v / 鞣し革 L_v / 完成革 F_v_色 / 製品 P_製品_ランク_v_色
function C.kHide(v)
	return "H_" .. v
end
function C.kLeather(v)
	return "L_" .. v
end
function C.kFinished(v, col)
	return "F_" .. v .. "_" .. col
end
function C.kProduct(prod, rank, v, col)
	return "P_" .. prod .. "_" .. rank .. "_" .. v .. "_" .. col
end
function C.parse(key)
	local a = string.split(key, "_")
	local s = a[1]
	if s == "H" or s == "L" then
		if C.VARIANTS[a[2]] then
			return { s = s, v = a[2] }
		end
	elseif s == "F" then
		if C.VARIANTS[a[2]] and C.COLOR[a[3]] then
			return { s = s, v = a[2], col = a[3] }
		end
	elseif s == "P" then
		local r = tonumber(a[3])
		if C.PROD[a[2]] and r and C.RANKS[r] and C.VARIANTS[a[4]] and C.COLOR[a[5]] then
			return { s = s, prod = a[2], rank = r, v = a[4], col = a[5] }
		end
	end
	return nil
end
function C.price(prod, rank, v, col)
	return math.floor(C.PROD[prod].base * C.RANKS[rank].mul * C.VARIANTS[v].mul * C.COLOR[col].mul + 0.5)
end
function C.priceOf(key)
	local p = C.parse(key)
	if not p or p.s ~= "P" then
		return 0
	end
	return C.price(p.prod, p.rank, p.v, p.col)
end
-- 完成革 1枚の ねうち（作業台で どの革から 使うか 決めるため）
function C.leatherValue(v, col)
	return C.VARIANTS[v].mul * C.COLOR[col].mul
end
function C.nameOf(key)
	local p = C.parse(key)
	if not p then
		return "?"
	end
	local vn = p.v ~= "n" and (C.VARIANTS[p.v].name .. "の ") or ""
	if p.s == "H" then
		return vn .. "ぬけがら"
	elseif p.s == "L" then
		return vn .. "鞣し革"
	elseif p.s == "F" then
		return vn .. C.COLOR[p.col].name .. "の 完成革"
	end
	return C.RANKS[p.rank].name .. " " .. vn .. C.COLOR[p.col].name .. "の " .. C.PROD[p.prod].name
end
-- 製品の 見た目の 色（ゴールデンは 金色に）
function C.lookColor(v, col)
	if v == "g" then
		return Color3.fromRGB(255, 205, 70)
	elseif v == "c" then
		return C.COLOR[col].rgb:Lerp(Color3.fromRGB(230, 235, 245), 0.35)
	end
	return C.COLOR[col].rgb
end

-- ================= 道具・強化 =================
local function geo(a, r)
	return function(lv)
		return math.floor(a * r ^ lv / 5 + 0.5) * 5
	end
end
local function list(t)
	return function(lv)
		return t[lv + 1] or math.huge
	end
end
-- ================= 武器（買って 持ちかえる） =================
-- dmg 威力 / cd 連射（秒）/ range 射程 / shots 同時に 出る 弾 / spread 弾の ひろがり
-- pierce 何匹 つらぬく / splash 着弾の まわりの 半径 / luck ぬけがらが 1段 よくなる 確率
C.GUNS = {
	{ k = "fluff", name = "ふわふわ銃", cost = 0, dmg = 1, cd = 0.6, range = 70, col = Color3.fromRGB(255, 150, 190), desc = "はじめの 1丁。やさしい ふわふわ弾" },
	{ k = "bubble", name = "バブルブラスター", cost = 600, dmg = 1.6, cd = 0.42, range = 80, col = Color3.fromRGB(110, 200, 255), desc = "あわ弾を 速く 連射！" },
	{ k = "twin", name = "ツインポッパー", cost = 3500, dmg = 2.4, cd = 0.5, range = 85, shots = 2, spread = 0.05, col = Color3.fromRGB(120, 230, 140), desc = "2発 同時に うてる" },
	{ k = "net", name = "ロングネット", cost = 14000, dmg = 9, cd = 1.0, range = 170, pierce = 3, col = Color3.fromRGB(240, 170, 70), desc = "遠くまで とどき 3匹 つらぬく" },
	{ k = "cannon", name = "もこもこキャノン", cost = 48000, dmg = 10, cd = 0.8, range = 110, splash = 9, col = Color3.fromRGB(190, 120, 255), desc = "着弾で まわりにも もこっと 当たる" },
	{ k = "rainbow", name = "レインボーシャワー", cost = 170000, dmg = 9, cd = 0.32, range = 115, shots = 3, spread = 0.07, luck = 0.08, col = Color3.fromRGB(255, 110, 140), desc = "にじ色 3発・レアな ぬけがらが 出やすい" },
	{ k = "star", name = "スターノヴァ", cost = 650000, dmg = 32, cd = 0.4, range = 160, pierce = 2, splash = 12, luck = 0.15, col = Color3.fromRGB(255, 215, 80), desc = "星の 大砲。つらぬいて はじける 最強の 1丁" },
}
C.GUN = {}
for i, g in C.GUNS do
	g.i = i
	g.shots = g.shots or 1
	C.GUN[g.k] = g
end
-- 弾の 向き（サーバーと 画面で 同じ 計算）
function C.shotDirs(g, dir)
	local out = {}
	local n = g.shots or 1
	local right = dir:Cross(Vector3.yAxis)
	if right.Magnitude < 0.01 then
		right = Vector3.xAxis
	end
	right = right.Unit
	for i = 1, n do
		local off = (i - (n + 1) / 2) * (g.spread or 0)
		table.insert(out, (dir + right * off).Unit)
	end
	return out
end
function C.gunStats(g)
	local t = string.format("威力 %s・連射 %.2f秒・射程 %d", (g.dmg % 1 == 0) and tostring(g.dmg) or string.format("%.1f", g.dmg), g.cd, g.range)
	return t
end
function C.gunPerks(g)
	local t = {}
	if (g.shots or 1) > 1 then
		table.insert(t, g.shots .. "発")
	end
	if g.pierce then
		table.insert(t, g.pierce .. "匹 貫通")
	end
	if g.splash then
		table.insert(t, "はんい " .. g.splash)
	end
	if g.luck then
		table.insert(t, "レア +" .. math.floor(g.luck * 100) .. "%")
	end
	return table.concat(t, "・")
end

-- ================= 再生（リバース） =================
-- お金・道具・持ちものが リセットされるかわりに、売上が ずっと 増える（武器と 図鑑は 残る）
function C.rebirthCost(n)
	return math.floor(60000 * 3 ^ n / 1000 + 0.5) * 1000
end
function C.rebirthMul(n)
	return 1 + 0.5 * n
end

C.UP_ORDER = { "tub", "dye", "knife", "machine", "bench2", "shelf", "ad", "belt1", "belt2", "belt3", "appr", "clerk", "stocker", "dyer", "smith" }
C.UP = {
	tub = { cat = "tool", name = "鞣し桶", icon = "🛁", max = 12, cost = geo(60, 1.6) },
	dye = { cat = "tool", name = "染料セット", icon = "🎨", max = 6, cost = list({ 150, 500, 1500, 4000, 10000, 25000 }) },
	knife = { cat = "tool", name = "革包丁", icon = "🔪", max = 15, cost = geo(80, 1.6) },
	machine = { cat = "tool", name = "ミシン", icon = "🧵", max = 8, cost = list({ 500, 3000, 9000, 22000, 50000, 110000, 240000, 500000 }) },
	bench2 = { cat = "shop", name = "作業場②", icon = "🪑", max = 1, cost = list({ 1200 }) },
	shelf = { cat = "shop", name = "陳列棚", icon = "🛍", max = 4, cost = list({ 300, 1200, 4000, 12000 }) },
	ad = { cat = "shop", name = "お店の宣伝", icon = "📣", max = 12, cost = geo(120, 1.65) },
	belt1 = { cat = "auto", name = "ベルト①　鞣し→染め", icon = "⚙", max = 1, cost = list({ 800 }) },
	belt2 = { cat = "auto", name = "ベルト②　干し場→作業場", icon = "⚙", max = 1, cost = list({ 2500 }) },
	belt3 = { cat = "auto", name = "ベルト③　作業場→棚", icon = "⚙", max = 1, cost = list({ 6000 }) },
	appr = { cat = "staff", name = "見習いくん", icon = "👦", max = 1, cost = list({ 12000 }) },
	clerk = { cat = "staff", name = "店番さん", icon = "🙋", max = 1, cost = list({ 4000 }) },
	stocker = { cat = "staff", name = "品出しさん", icon = "🛍", max = 1, cost = list({ 6000 }) },
	dyer = { cat = "staff", name = "染め職人", icon = "🎨", max = 1, cost = list({ 8000 }) },
	smith = { cat = "staff", name = "革職人", icon = "🧵", max = 1, cost = list({ 30000 }) },
}
-- 道具屋の タブ
C.UP_TABS = {
	{ k = "gun", name = "武器" },
	{ k = "tool", name = "道具" },
	{ k = "shop", name = "お店" },
	{ k = "auto", name = "ベルト" },
	{ k = "staff", name = "やとう" },
}

function C.tubCap(lv)
	return 3 + 2 * lv
end
function C.tubTime(lv)
	return math.max(1.5, 6 * 0.88 ^ lv)
end
function C.dyeCap(lv)
	return 3 + 2 * lv
end
function C.dyeTime(lv)
	return math.max(1.2, 3 * 0.88 ^ lv)
end
-- 革干し場（染めた革を 自動で 干す）
function C.dryCap(lv)
	return 6 + 2 * lv
end
function C.dryTime(lv)
	return math.max(2, 6 * 0.88 ^ lv)
end
function C.craftTime(prod, mach, knife)
	return math.max(1, C.PROD[prod].t * 0.86 ^ mach * 0.95 ^ knife)
end
function C.shelves(lv)
	return math.min(C.SLOTS_MAX, 4 + 2 * lv)
end
-- 同時に 作れる 数：作業場①＋作業場②＋ミシン（3台まで）
function C.craftSlots(up)
	return 1 + (up.bench2 or 0) + math.min(3, up.machine or 0)
end
function C.custEvery(lv)
	return math.max(2, 9 * 0.9 ^ lv)
end
-- 手縫いは ファインまで、ミシンは マスターまで、工業ミシン（Lv2〜）で レジェンド
function C.rankCap(mach)
	return mach <= 0 and 2 or (mach == 1 and 3 or 4)
end
function C.rankWeights(knife, mach)
	local s = knife + 2 * mach
	local w = { 100, 20 + 6 * s, 3 + 2.5 * s, 0.3 + 0.8 * s }
	for i = C.rankCap(mach) + 1, 4 do
		w[i] = 0
	end
	return w
end

-- 強化の 効果の 説明（いま → 次）
function C.upEffect(k, lv)
	if k == "tub" then
		return string.format("%d枚を %.1f秒で 鞣す", C.tubCap(lv), C.tubTime(lv))
	elseif k == "dye" then
		local c = C.COLORS[math.min(#C.COLORS, lv + 1)]
		return string.format("%sまで 染められる・速く 乾く", c.name)
	elseif k == "knife" then
		return "縫う速さ・いいランクが 出やすい"
	elseif k == "machine" then
		local n = ({ "手縫いだけ（ファインまで）", "ミシン1台：長財布・マスター", "ミシン2台：バッグ・レジェンド", "ミシン3台：同時に 作れる" })[math.min(4, lv + 1)]
		local t = lv <= 3 and n or ("ミシン Lv" .. lv .. "：速い・高ランク")
		local look = ({ [3] = "モダン", [5] = "プロ", [7] = "ゴールド" })[lv]
		return look and (t .. "・" .. look .. "ミシンに！") or t
	elseif k == "shelf" then
		return "置ける数 " .. C.shelves(lv) .. "個"
	elseif k == "bench2" then
		return "同時に 作れる 数 +1"
	elseif k == "ad" then
		return string.format("お客さん %.1f秒ごと", C.custEvery(lv))
	elseif k == "belt1" then
		return "鞣し革が 自動で 染色へ"
	elseif k == "belt2" then
		return "乾いた革が 自動で 作業場へ"
	elseif k == "belt3" then
		return "製品が 自動で 棚へ"
	elseif k == "appr" then
		return "ぬけがらを 自動で 桶に 入れてくれる"
	elseif k == "clerk" then
		return "売上を 自動で 回収してくれる"
	elseif k == "stocker" then
		return "持ちものの 製品を 高い順に 棚へ 並べる"
	elseif k == "dyer" then
		return "鞣し革を いつもの色で 自動で 染める"
	elseif k == "smith" then
		return "染めた革で いつもの製品を 自動で 作る"
	end
	return ""
end

-- ================= 大口注文（サーバーの みんなで） =================
C.ORDER_PRODS = { "kc", "wl", "wl", "lw" }
C.ORDER_COLS = { "br", "bk", "rd", "br" }
C.ORDER_PAY = 1.5 -- 納品1個ごとに 値段の 何倍
C.ORDER_TIME = 480
C.ORDER_GAP = 20

C.LIKE_BONUS = 25
C.LIKE_COOLDOWN = 600

function C.fmt(n)
	n = math.floor(n)
	if n < 10000 then
		return tostring(n)
	end
	local u = { { 1e12, "兆" }, { 1e8, "億" }, { 1e4, "万" } }
	for _, x in u do
		if n >= x[1] then
			local v = n / x[1]
			return (v >= 100 and string.format("%d", v) or string.format("%.1f", v)) .. x[2]
		end
	end
	return tostring(n)
end

return C
