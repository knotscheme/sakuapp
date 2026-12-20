-- レザーファクトリー：数字ぜんぶ（サーバーと画面の両方が読む）
local C = {}

-- ================= 世界の 寸法 =================
C.MEADOW_R = 84 -- もふもふの森（共有の 狩り場）の 半径
C.ROAD_R = 116 -- お客さんが 歩く 環状道路の 中心半径
C.ROAD_W = 14
C.PLOT_R = 180 -- 工房の 中心までの 半径
C.PLOT_W = 96 -- 工房の 横幅（x）
C.PLOT_D = 84 -- 工房の 奥行き（z）
C.WALK = 28 -- 歩く速さ（ふつうは 16）
C.SLOTS_MAX = 12 -- 棚の 置き場の 最大
C.SLOTS = 8 -- 工房の 数（＝最大人数）

-- ================= もふもふ（動物） =================
-- v = 落とす ぬけがらの 種類、n = 落とす数、w = 出やすさ
C.CREATURES = {
	buta = { name = "ぶたっこ", hp = 2, v = "n", n = 1, w = 44, speed = 7, size = 1 },
	moo = { name = "もふウシ", hp = 4, v = "n", n = 2, w = 34, speed = 6, size = 1.25 },
	wani = { name = "ワニっこ", hp = 7, v = "e", n = 1, w = 13, speed = 8, size = 1.1 },
	hebi = { name = "キラキラヘビ", hp = 9, v = "c", n = 1, w = 6, speed = 9, size = 1 },
	hitsuji = { name = "金色ヒツジ", hp = 12, v = "g", n = 1, w = 2.2, speed = 10, size = 1.1 },
}
C.BOSS = { name = "もふもふ大ウシ", hp = 160, v = "g", n = 3, speed = 4, size = 3.2, extra = "e", extraN = 3 }
C.BOSS_CHECK = 50 -- この秒数ごとに
C.BOSS_CHANCE = 0.22 -- この確率で ボスが 出る
C.CREATURE_BASE = 14
C.CREATURE_PER_PLAYER = 2
C.CREATURE_MAX = 28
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
C.UP_ORDER = { "gun", "tub", "dye", "knife", "machine", "bench2", "shelf", "ad", "belt1", "belt2", "belt3", "appr", "clerk" }
C.UP = {
	gun = { cat = "tool", name = "ふわふわ銃", icon = "🔫", max = 15, cost = geo(40, 1.55) },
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
}
-- 道具屋の タブ
C.UP_TABS = {
	{ k = "tool", name = "道具" },
	{ k = "shop", name = "お店" },
	{ k = "auto", name = "ベルト" },
	{ k = "staff", name = "やとう" },
}

function C.gunDmg(lv)
	return 1 + 0.6 * lv
end
function C.gunCd(lv)
	return math.max(0.2, 0.6 * 0.92 ^ lv)
end
function C.gunRange(lv)
	return 70 + 4 * lv
end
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
	if k == "gun" then
		return string.format("威力 %.1f・連射 %.2f秒", C.gunDmg(lv), C.gunCd(lv))
	elseif k == "tub" then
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
