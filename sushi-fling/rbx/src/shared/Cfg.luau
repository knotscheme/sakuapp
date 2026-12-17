--!strict
-- 寿司を飛ばして届けろ：決まりごと（サーバーとクライアントで同じものを使う）
local C = {}

-- 投げる
C.XS = 2 -- 横の広さ（エリアを長くした倍率）
C.LAUNCH = Vector3.new(0, 6, 0) -- 屋台のカウンター（ここから +X へ飛ぶ）
C.ANGLE = 40 -- 投げる角度（度）
C.V0 = 50 -- 最初の速さ
C.V_ARM = 3.5 -- うで力 1 レベルで増える速さ
C.G = 30 -- 重力
C.DRAG = 0.04 -- 空気のブレーキ（少しだけ）
C.GROUND_Y = 0.6 -- 着地の高さ
C.MAX_FRAMES = 60 * 40 -- 最長 40 秒
C.PERFECT_ZONE = 0.08 -- ゲージの真ん中のパーフェクトのはば（0〜1）

-- わさびブースト
C.WASABI_VX = 20
C.WASABI_VY = 14
C.TAP_GAP = 15 -- 連打できる間隔（フレーム）

-- 跳ねるかさ（道のまん中に立っている）
C.BOUNCE_H = 9 -- かさの上の高さ
C.BOUNCE_R = 4.5 -- かさの半径
C.BOUNCE_K = 0.55 -- はね返りの強さ
C.BOUNCE_UP = 12
C.BOUNCE_VX = 1.08
C.BOUNCERS = { 140, 320, 530, 780, 1080, 1440, 1860, 2360, 2940, 3600, 4400, 5400 }

-- お客さん
C.CATCH_R = 6 -- この近さに落ちたらキャッチ
C.PERFECT_R = 2.2 -- ぴったり
C.CUST_X = {} :: { number }
do
	local x, i = 34, 0
	while x < 3200 * C.XS do
		i += 1
		table.insert(C.CUST_X, x)
		x += (15 + (i * 37) % 17) * C.XS
	end
end

-- エリア（x がこれ以上で、そのエリア）
export type Who = { n: string, c: Color3, f: number }
export type Area = { x: number, name: string, ground: Color3, pay: number, who: { Who } }
C.AREAS = {
	{ x = 0, name = "店の前", ground = Color3.fromRGB(125, 205, 90), pay = 5, who = { { n = "近所の子", c = Color3.fromRGB(255, 170, 90), f = 1 }, { n = "ねこ", c = Color3.fromRGB(240, 230, 220), f = 2 } } },
	{ x = 300, name = "商店街", ground = Color3.fromRGB(135, 205, 100), pay = 12, who = { { n = "学生", c = Color3.fromRGB(60, 70, 130), f = 3 }, { n = "会社員", c = Color3.fromRGB(70, 70, 80), f = 4 } } },
	{ x = 900, name = "港", ground = Color3.fromRGB(170, 180, 190), pay = 25, who = { { n = "漁師", c = Color3.fromRGB(60, 120, 170), f = 5 }, { n = "カモメ", c = Color3.fromRGB(250, 250, 250), f = 6 } } },
	{ x = 1800, name = "山の上", ground = Color3.fromRGB(115, 190, 85), pay = 50, who = { { n = "お相撲さん", c = Color3.fromRGB(240, 200, 170), f = 7 }, { n = "天狗", c = Color3.fromRGB(210, 60, 50), f = 8 } } },
	{ x = 3000, name = "雲の上", ground = Color3.fromRGB(235, 240, 255), pay = 100, who = { { n = "雷さま", c = Color3.fromRGB(250, 220, 60), f = 9 }, { n = "龍", c = Color3.fromRGB(60, 170, 120), f = 10 } } },
	{ x = 4600, name = "月", ground = Color3.fromRGB(200, 200, 190), pay = 200, who = { { n = "うさぎ", c = Color3.fromRGB(255, 255, 255), f = 11 }, { n = "宇宙人", c = Color3.fromRGB(140, 230, 140), f = 12 } } },
} :: { Area }

function C.areaAt(x: number): (Area, number)
	local a, idx = C.AREAS[1], 1
	for i, ar in C.AREAS do
		if x >= ar.x then
			a, idx = ar, i
		end
	end
	return a, idx
end

-- お客さんの種類（場所で決まる）
function C.custWho(i: number): Who
	local a = C.areaAt(C.CUST_X[i])
	return a.who[(i % #a.who) + 1]
end

-- ネタ（お客さんのお礼でもらう。回転レーンに流すと 1 皿ごとに毎秒コイン）
export type Neta = { id: string, n: string, inc: number }
C.NETA = {
	{ id = "tamago", n = "たまご", inc = 1 },
	{ id = "kappa", n = "かっぱ巻き", inc = 1 },
	{ id = "inari", n = "いなり", inc = 2 },
	{ id = "salmon", n = "サーモン", inc = 4 },
	{ id = "ebi", n = "えび", inc = 5 },
	{ id = "ika", n = "いか", inc = 6 },
	{ id = "maguro", n = "まぐろ", inc = 14 },
	{ id = "hamachi", n = "はまち", inc = 16 },
	{ id = "tako", n = "たこ", inc = 40 },
	{ id = "otoro", n = "大トロ", inc = 60 },
	{ id = "uni", n = "うに", inc = 180 },
	{ id = "ikura", n = "いくら", inc = 500 },
} :: { Neta }
C.NETA_BY = {} :: { [string]: Neta }
for _, nt in C.NETA do
	C.NETA_BY[nt.id] = nt
end
-- エリアごとにもらえるネタ（前ほど出やすい）
C.POOL = {
	{ "tamago", "kappa", "inari" },
	{ "salmon", "ebi", "ika" },
	{ "maguro", "hamachi" },
	{ "tako", "otoro" },
	{ "uni" },
	{ "ikura" },
} :: { { string } }
C.POOL_W = { 6, 3, 1 }

-- エリアのゲート（2 番目のエリアから。開けるまで寿司はそこで止まる）
C.GATE_COST = { 0, 200, 2500, 25000, 250000, 2500000 }
function C.gateX(opened: number): number
	local nx = C.AREAS[opened + 1]
	return if nx then nx.x else math.huge
end

-- 回転レーン
C.LANE_START = 5 -- 最初の皿の数
C.LANE_MAX = 25 -- 増やせる回数
function C.laneCost(lv: number): number
	return math.floor(100 * 1.6 ^ lv)
end
C.TAP_MUL = 3 -- レーンの寿司をつつくと、その皿の 3 秒分

-- ネタのランク：ふつう → 特上（3 つ合体）→ 光る（特上 3 つ合体／たまにお礼で出る）
-- 持ち物のキーは "maguro" "maguro+1" "maguro+2"
C.TIER_MUL = { 1, 4, 15 }
C.TIER_NAME = { "", "特上", "光る" }
C.GLOW_RATE = 0.03 -- お礼が光るネタになる確率（ぴったりなら 2 倍）
function C.parseKey(k: string): (string?, number)
	local id, t = string.match(k, "^(%a+)%+(%d)$")
	if id then
		local tn = tonumber(t) or 0
		if C.NETA_BY[id] and tn >= 1 and tn <= 2 then
			return id, tn
		end
		return nil, 0
	end
	if C.NETA_BY[k] then
		return k, 0
	end
	return nil, 0
end
function C.keyOf(id: string, tier: number): string
	return if tier > 0 then id .. "+" .. tier else id
end
function C.incOf(k: string): number
	local id, t = C.parseKey(k)
	if not id then
		return 0
	end
	return C.NETA_BY[id].inc * C.TIER_MUL[t + 1]
end
function C.netaName(k: string): string
	local id, t = C.parseKey(k)
	if not id then
		return "?"
	end
	return C.TIER_NAME[t + 1] .. C.NETA_BY[id].n
end

-- 回転レーンに乗る皿（かせぎの多い順に、皿の数まで）
function C.laneList(inv: { [string]: number }, lane: number): { string }
	local keys = {}
	for k, n in inv do
		if n > 0 and C.parseKey(k) then
			table.insert(keys, k)
		end
	end
	table.sort(keys, function(x, y)
		local a, b = C.incOf(x), C.incOf(y)
		if a ~= b then
			return a > b
		end
		return x < y
	end)
	local list = {}
	for _, k in keys do
		for _ = 1, inv[k] do
			if #list >= C.LANE_START + lane then
				return list
			end
			table.insert(list, k)
		end
	end
	return list
end
function C.income(inv: { [string]: number }, lane: number): number
	local n = 0
	for _, k in C.laneList(inv, lane) do
		n += C.incOf(k)
	end
	return n
end

-- のれん分け（2 号店を出す）：コイン・強化・ゲート・皿をリセット、ネタは残る。かせぎ全部が増える
C.NOREN_GATE = 4 -- 山の上のゲートを開けたらできる
function C.norenMul(lv: number): number
	return 1 + 0.5 * lv
end

-- 毎日ボーナス（7 日目は光るネタ）
C.DAILY = { 1, 1.5, 2, 2.5, 3, 4, 5 }
function C.dailyCoins(day: number, inc: number): number
	return math.floor(math.max(300, inc * 60) * (C.DAILY[day] or 1))
end

-- ===== ショップ（id が 0 のものは準備中）=====
C.PASS = {
	{ k = "x2", id = 2128564553, n = "コイン2倍", d = "ずっと、もらえるコインがぜんぶ 2 倍", price = 199, icon = "s_x2" },
	{ k = "vip", id = 2128184580, n = "VIP", d = "わさび +2 回・コイン ×1.25・名前に VIP", price = 299, icon = "s_vip" },
	{ k = "plates", id = 2125734052, n = "レーン拡張", d = "回転レーンの皿が ずっと +10 まい", price = 149, icon = "s_plates" },
} :: { { k: string, id: number, n: string, d: string, price: number, icon: string } }
C.PROD = {
	{ k = "coins", id = 3747185014, n = "コインぶくろ", d = "レーン 10 分ぶんのコイン（さいてい 5000）", price = 49, icon = "s_coins" },
	{ k = "glow", id = 3747185016, n = "光るネタ", d = "いま行けるエリアの いちばんいいネタ（光る）", price = 99, icon = "s_glow" },
	{ k = "boost", id = 3747185020, n = "スーパーわさび", d = "15 分間 コイン ×3", price = 79, icon = "s_boost" },
} :: { { k: string, id: number, n: string, d: string, price: number, icon: string } }
C.VIP_WAS = 2
C.PLATES_PASS = 10
C.BOOST_SEC = 15 * 60

-- ===== イベント =====
-- おまつりタイム：毎時 0〜10 分。コイン 2 倍・光るネタ 3 倍
C.FEST_LEN = 600
function C.festLeft(t: number): number
	local m = t % 3600
	return if m < C.FEST_LEN then C.FEST_LEN - m else 0
end
-- 金のお客さん：つかまえると お代 ×10 と特上ネタ
C.GOLD_PAY = 10
C.GOLD_EVERY = 90

-- コード
C.CODES = {
	SUSHI = { coins = 1000 },
	TOBASHI = { neta = "salmon+2" },
	WASABI = { coins = 3000 },
} :: { [string]: { coins: number?, neta: string? } }

-- コイン
C.DIST_COIN = 0.1 -- 1m あたり

-- 強化
C.ARM_MAX = 60
C.WAS_MAX = 9 -- わさびは 1 + レベル 回
function C.armCost(lv: number): number
	return math.floor(15 * 1.28 ^ lv)
end
function C.wasCost(lv: number): number
	return math.floor(80 * 2.2 ^ lv)
end

return C
