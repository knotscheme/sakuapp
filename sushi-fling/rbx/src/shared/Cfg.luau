--!strict
-- 寿司を飛ばして届けろ：決まりごと（サーバーとクライアントで同じものを使う）
local C = {}

-- 投げる
C.XS = 2 -- 横の広さ（エリアを長くした倍率）
C.LEN = 2 -- コースの長さの倍率（ステージの距離を まとめて のばす）
C.LAUNCH = Vector3.new(8, 6, 0) -- 屋台のカウンター（ここから +X へ飛ぶ）
C.ANGLE = 40 -- 投げる角度（度）
C.V0 = 45 -- 最初の速さ
C.V_ARM = 1.6 -- うで力 1 レベルで増える速さ（少しずつ遠くへ）
C.G = 30 -- 重力
C.DRAG = 0.04 -- 空気のブレーキ（少しだけ）
C.GROUND_Y = 0.6 -- 着地の高さ
C.MAX_FRAMES = 60 * 40 -- 最長 40 秒
C.PERFECT_ZONE = 0.08 -- ゲージの真ん中のパーフェクトのはば（0〜1）

-- わさびブースト
-- ふつうのわさびは弱め。薬味屋で いい薬味を買うと強くなる（YAKUMI の mul をかける）
C.WASABI_VX = 5
C.WASABI_VY = 9
export type Yakumi = { id: string, n: string, mul: number, cost: number, col: Color3, img: string }
C.YAKUMI = {
	{ id = "wasabi", n = "わさび", mul = 1, cost = 0, col = Color3.fromRGB(140, 220, 60), img = "y_wasabi" },
	{ id = "gari", n = "ガリ", mul = 1.25, cost = 5000, col = Color3.fromRGB(255, 170, 170), img = "y_gari" },
	{ id = "karashi", n = "からし", mul = 1.5, cost = 60000, col = Color3.fromRGB(255, 205, 40), img = "y_karashi" },
	{ id = "yuzu", n = "ゆずこしょう", mul = 1.8, cost = 800000, col = Color3.fromRGB(170, 200, 60), img = "y_yuzu" },
	{ id = "sansho", n = "さんしょう", mul = 2.1, cost = 10000000, col = Color3.fromRGB(90, 160, 60), img = "y_sansho" },
	{ id = "hon", n = "本わさび", mul = 2.5, cost = 120000000, col = Color3.fromRGB(120, 200, 90), img = "y_hon" },
	{ id = "kin", n = "金のわさび", mul = 3, cost = 1500000000, col = Color3.fromRGB(255, 210, 60), img = "y_kin" },
	{ id = "niji", n = "虹のわさび", mul = 3.6, cost = 20000000000, col = Color3.fromRGB(255, 140, 220), img = "y_niji" },
} :: { Yakumi }
function C.yakumi(lv: number?): Yakumi
	return C.YAKUMI[math.clamp(math.floor(lv or 1), 1, #C.YAKUMI)]
end
C.TAP_GAP = 15 -- 連打できる間隔（フレーム）

-- 跳ねるかさ（道のまん中に立っている）
C.BOUNCE_H = 9 -- かさの上の高さ
C.BOUNCE_R = 4.5 -- かさの半径
C.BOUNCE_K = 0.55 -- はね返りの強さ
C.BOUNCE_UP = 12
C.BOUNCE_VX = 1.08
C.BOUNCERS = { 140, 320, 530, 780, 1080, 1440, 1860, 2360, 2940, 3600, 4400, 5400 }
for i, b in C.BOUNCERS do
	C.BOUNCERS[i] = b * C.LEN
end

-- お客さん
C.CATCH_R = 6 -- この近さに落ちたらキャッチ
C.PERFECT_R = 2.2 -- ぴったり
C.CUST_X = {} :: { number }
do
	local x, i = 34, 0
	while x < 5500 * C.LEN do
		i += 1
		table.insert(C.CUST_X, x)
		x += (15 + (i * 37) % 17) * C.XS
	end
end

-- エリア（x がこれ以上で、そのエリア）
export type Who = { n: string, c: Color3, f: number }
export type Area = { x: number, name: string, ground: Color3, pay: number, who: { Who }, icon: string }
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
-- 短いエリアが 12 こ。どんどん景色が変わる
C.AREAS = {
	{ x = 0, name = "店の前", ground = rgb(125, 205, 90), pay = 5, icon = "st1", who = { { n = "近所の子", c = rgb(255, 170, 90), f = 1 } } },
	{ x = 300, name = "商店街", ground = rgb(135, 205, 100), pay = 9, icon = "st2", who = { { n = "学生", c = rgb(60, 70, 130), f = 3 } } },
	{ x = 650, name = "お祭り通り", ground = rgb(205, 120, 85), pay = 15, icon = "st_fest", who = { { n = "ねこ", c = rgb(240, 230, 220), f = 2 } } },
	{ x = 1000, name = "港", ground = rgb(170, 180, 190), pay = 25, icon = "st3", who = { { n = "漁師", c = rgb(60, 120, 170), f = 5 } } },
	{ x = 1400, name = "砂浜", ground = rgb(242, 218, 150), pay = 32, icon = "st_beach", who = { { n = "カモメ", c = rgb(250, 250, 250), f = 6 } } },
	{ x = 1800, name = "竹林", ground = rgb(70, 145, 70), pay = 40, icon = "st_bamboo", who = { { n = "会社員", c = rgb(70, 70, 80), f = 4 } } },
	{ x = 2250, name = "山の上", ground = rgb(115, 190, 85), pay = 50, icon = "st4", who = { { n = "お相撲さん", c = rgb(240, 200, 170), f = 7 } } },
	{ x = 2700, name = "温泉郷", ground = rgb(200, 125, 75), pay = 65, icon = "st_onsen", who = { { n = "天狗", c = rgb(210, 60, 50), f = 8 } } },
	{ x = 3200, name = "雪山", ground = rgb(238, 244, 252), pay = 80, icon = "st_snow", who = { { n = "雷さま", c = rgb(250, 220, 60), f = 9 } } },
	{ x = 3700, name = "雲の上", ground = rgb(250, 230, 245), pay = 100, icon = "st5", who = { { n = "龍", c = rgb(60, 170, 120), f = 10 } } },
	{ x = 4250, name = "天の川", ground = rgb(60, 50, 120), pay = 140, icon = "st_galaxy", who = { { n = "宇宙人", c = rgb(140, 230, 140), f = 12 } } },
	{ x = 4850, name = "月", ground = rgb(200, 200, 190), pay = 200, icon = "st6", who = { { n = "うさぎ", c = rgb(255, 255, 255), f = 11 } } },
} :: { Area }
for _, a in C.AREAS do
	a.x *= C.LEN
end
C.END_X = 5600 * C.LEN -- コースのおわり
-- 見た目の高さ：高く上がっても画面では低めに（景色の近くを飛ぶ。計算の高さはそのまま）
function C.visY(y: number): number
	if y < 8 then
		return y
	end
	-- 壁（6〜11）の少し上までしか上がらない：谷の中を飛ぶ
	return 8 + 11 * math.tanh((y - 8) / 35)
end
-- 空中の金の皿（とるたびに、その投げのコイン +1%、100 まいで 最大 2 倍）
-- うで力ごとの飛び方の線にそって並べる（どの強さでも、いくつか拾える）
C.ITEM_R = 4
C.ITEM_BONUS = 0.01
C.ITEM_MAX = 100
C.ITEMS = {} :: { Vector3 }
do
	local dt = 1 / 60
	for arm = 0, 200, 10 do
		local v = C.V0 + arm * C.V_ARM
		local a = math.rad(40)
		local vx, vy = v * math.cos(a) * C.XS, v * math.sin(a)
		local x, y = 0, 6
		local last = -999
		while y > 0.6 do
			vy -= 30 * dt
			vx *= (1 - 0.04 * dt)
			x += vx * dt
			y += vy * dt
			if x - last >= 90 and x > 60 and y > 3 and x < C.END_X - 20 then
				table.insert(C.ITEMS, Vector3.new(x, y, 0))
				last = x
			end
		end
	end
	table.sort(C.ITEMS, function(p, q)
		return p.X < q.X
	end)
end
-- 前の 6 エリアの版で開けていたゲートを、同じ場所の番号に
C.OLD_GATE = { 1, 2, 4, 7, 10, 12 }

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
export type Neta = { id: string, n: string, inc: number, side: boolean?, pct: number?, area: number?, xmas: boolean? }
C.NETA = {
	{ id = "tamago", n = "たまご", inc = 1 },
	{ id = "kappa", n = "かっぱ巻き", inc = 1 },
	{ id = "natto", n = "なっとう巻き", inc = 1 },
	{ id = "corn", n = "コーン軍艦", inc = 2 },
	{ id = "inari", n = "いなり", inc = 2 },
	{ id = "tunamayo", n = "ツナマヨ軍艦", inc = 2 },
	{ id = "hamburg", n = "ハンバーグ寿司", inc = 3 },
	{ id = "salmon", n = "サーモン", inc = 4 },
	{ id = "aburi", n = "炙りチーズサーモン", inc = 4 },
	{ id = "ebi", n = "えび", inc = 5 },
	{ id = "aji", n = "あじ", inc = 5 },
	{ id = "ika", n = "いか", inc = 6 },
	{ id = "hotate", n = "ほたて", inc = 7 },
	{ id = "kanikama", n = "かにかま", inc = 8 },
	{ id = "amaebi", n = "甘えび", inc = 10 },
	{ id = "maguro", n = "まぐろ", inc = 14 },
	{ id = "hamachi", n = "はまち", inc = 16 },
	{ id = "tai", n = "たい", inc = 18 },
	{ id = "engawa", n = "えんがわ", inc = 20 },
	{ id = "negitoro", n = "ねぎとろ軍艦", inc = 28 },
	{ id = "buri", n = "ぶり", inc = 32 },
	{ id = "tako", n = "たこ", inc = 40 },
	{ id = "unagi", n = "うなぎ", inc = 45 },
	{ id = "anago", n = "あなご", inc = 50 },
	{ id = "otoro", n = "大トロ", inc = 60 },
	{ id = "chutoro", n = "中トロ", inc = 75 },
	{ id = "kani", n = "かに", inc = 90 },
	{ id = "nodoguro", n = "のどぐろ", inc = 130 },
	{ id = "kinme", n = "金目鯛", inc = 150 },
	{ id = "uni", n = "うに", inc = 180 },
	{ id = "hoshi", n = "星くず軍艦", inc = 260 },
	{ id = "ikura", n = "いくら", inc = 500 },
	{ id = "tsukimi", n = "月見うずら軍艦", inc = 700 },
	{ id = "kinpaku", n = "金ぱく大トロ", inc = 1000 },
	-- サイドメニュー（下駄ではなく 店のサイド棚に置く。店のかせぎが +pct%）
	{ id = "miso", n = "味噌汁", inc = 0, side = true, pct = 3, area = 1 },
	{ id = "ocha", n = "緑茶", inc = 0, side = true, pct = 3, area = 1 },
	{ id = "potato", n = "ポテト", inc = 0, side = true, pct = 4, area = 2 },
	{ id = "karaage", n = "唐揚げ", inc = 0, side = true, pct = 5, area = 2 },
	{ id = "chawan", n = "茶碗蒸し", inc = 0, side = true, pct = 6, area = 3 },
	{ id = "ramune", n = "ラムネ", inc = 0, side = true, pct = 6, area = 3 },
	{ id = "takoyaki", n = "たこ焼き", inc = 0, side = true, pct = 8, area = 4 },
	{ id = "arajiru", n = "あら汁", inc = 0, side = true, pct = 8, area = 5 },
	{ id = "udon", n = "うどん", inc = 0, side = true, pct = 10, area = 6 },
	{ id = "melon", n = "メロンソーダ", inc = 0, side = true, pct = 10, area = 6 },
	{ id = "ebiten", n = "えび天", inc = 0, side = true, pct = 12, area = 7 },
	{ id = "purin", n = "プリン", inc = 0, side = true, pct = 14, area = 8 },
	{ id = "ramen", n = "ラーメン", inc = 0, side = true, pct = 16, area = 9 },
	{ id = "matcha", n = "抹茶アイス", inc = 0, side = true, pct = 18, area = 10 },
	{ id = "ikuradon", n = "いくら丼", inc = 0, side = true, pct = 22, area = 11 },
	{ id = "parfait", n = "パフェ", inc = 0, side = true, pct = 30, area = 12 },
	-- ===== クリスマス限定（クリスマスタイムだけ 出る。area は 出はじめる エリア）=====
	{ id = "xchicken", n = "ローストチキン寿司", inc = 6, area = 1, xmas = true },
	{ id = "xichigo", n = "いちごショート寿司", inc = 55, area = 5, xmas = true },
	{ id = "xsanta", n = "サンタまぐろ", inc = 400, area = 9, xmas = true },
	{ id = "xcake", n = "クリスマスケーキ", inc = 0, side = true, pct = 15, area = 1, xmas = true },
} :: { Neta }
C.NETA_BY = {} :: { [string]: Neta }
for _, nt in C.NETA do
	C.NETA_BY[nt.id] = nt
end
-- エリアごとにもらえるネタ（前ほど出やすい）
C.POOL = {
	{ "tamago", "kappa", "natto", "corn" },
	{ "inari", "tunamayo", "hamburg", "corn" },
	{ "inari", "salmon", "aburi" },
	{ "salmon", "ebi", "aji", "hotate" },
	{ "ebi", "ika", "kanikama", "amaebi" },
	{ "maguro", "hamachi", "tai", "engawa" },
	{ "maguro", "negitoro", "buri", "tako" },
	{ "tako", "unagi", "anago", "otoro" },
	{ "otoro", "chutoro", "kani" },
	{ "otoro", "nodoguro", "kinme", "uni" },
	{ "uni", "hoshi" },
	{ "ikura", "tsukimi", "kinpaku" },
} :: { { string } }
C.POOL_W = { 6, 3, 1, 1 }
-- サイドメニュー
C.SHELF_START = 5 -- サイド棚の数（さいしょ）
C.SHELF_MAX = 8 -- 強化屋で ここまで ふやせる
function C.shelfN(lv: number): number
	return math.clamp(C.SHELF_START + math.floor(lv), C.SHELF_START, C.SHELF_MAX)
end
function C.shelfCost(lv: number): number
	return math.floor(2e6 * 15 ^ lv)
end
-- 定食ボーナス：ちがう品が 5 種類で +20%、6 で +25%、7 で +30%、8 で +40%
C.TEI_PCT = { [5] = 20, [6] = 25, [7] = 30, [8] = 40 }
-- 売る ねだん：寿司は 下駄で かせぐ 60 秒分、サイドは +% × 2 万
function C.sellPrice(k: string): number
	if C.isSide(k) then
		return math.floor(C.sidePct(k) * 20000)
	end
	return math.floor(C.incOf(k) * 60)
end
C.SIDE_DROP = 0.15 -- お礼に サイドが ついてくる 確率（おまつりは 2 倍）
C.SIDE_TIER = { 1, 1.4, 1.9, 2.6 } -- レアで +% が ふえる
C.TEISHOKU = 20 -- 棚が 5 つとも ちがう品で うまると さらに +20%
function C.isSide(k: string): boolean
	local id = C.parseKey(k)
	return id ~= nil and C.NETA_BY[id].side == true
end
function C.isSushi(k: string): boolean
	local id = C.parseKey(k)
	return id ~= nil and C.NETA_BY[id].side ~= true
end
-- そのサイドの +%
-- サイドの大きさで 棚のボーナスも かわる（小・ふつう・大・特大）
C.SIDE_SIZE = { 0.8, 1, 1.3, 2 }
function C.sidePct(k: string): number
	local id, t, z = C.parseKey(k)
	if not id or not C.NETA_BY[id].side then
		return 0
	end
	-- 小数 1 けたに まるめる（9.6000000001% のように 出ないように）
	return math.floor((C.NETA_BY[id].pct or 0) * C.SIDE_TIER[t + 1] * (C.SIDE_SIZE[z] or 1) * 10 + 0.5) / 10
end
-- 棚ぜんぶの +%（定食ボーナスこみ）
function C.shelfPct(shelf: { string }): (number, boolean, number)
	local sum = 0
	local ids: { [string]: boolean } = {}
	local kinds = 0
	for _, k in shelf do
		if k ~= "" then
			sum += C.sidePct(k)
			local id = C.parseKey(k)
			if id and not ids[id] then
				ids[id] = true
				kinds += 1
			end
		end
	end
	local tp = C.TEI_PCT[math.min(kinds, C.SHELF_MAX)] or 0
	sum += tp
	return math.floor(sum * 10 + 0.5) / 10, tp > 0, tp
end
-- そのエリアで 出るサイド（そのエリアまでの 新しい 3 つ）
function C.sidePool(area: number): { string }
	local l = {}
	for _, nt in C.NETA do
		if nt.side and not nt.xmas and (nt.area or 1) <= area then
			table.insert(l, nt.id)
		end
	end
	local out = {}
	for i = math.max(1, #l - 2), #l do
		table.insert(out, l[i])
	end
	return out
end

-- エリアのゲート（2 番目のエリアから。開けるまで寿司はそこで止まる）
C.GATE_COST = { 0, 100, 500, 2500, 6000, 12000, 25000, 70000, 150000, 350000, 900000, 2500000 }
function C.gateX(opened: number): number
	-- ゲートはなくした（どこまでも飛べる。遠くへ行けるかは強化しだい）
	local _ = opened
	return math.huge
end

-- 回転レーン
C.LANE_START = 5 -- 最初の皿の数
C.LANE_MAX = 25 -- 増やせる回数
function C.laneCost(lv: number): number
	return math.floor(150 * 2.1 ^ lv)
end
-- 陣地と下駄（6 人まで。広場を 北 2・南 2・西 2 で かこむ。入口は どれも 広場がわ）
-- 広場：x は PLAZA_W 〜 5、z は ±PLAZA_HZ（東の はしに 屋台、その先が コース）
C.PLAZA_W = -145
C.PLAZA_HZ = 44
C.PLOT_SIZE = 52
C.PLOTS = {
	Vector3.new(-47, 0, 73), -- 1 北・東（屋台に いちばん近い）
	Vector3.new(-47, 0, -73), -- 2 南・東
	Vector3.new(-107, 0, 73), -- 3 北・西
	Vector3.new(-107, 0, -73), -- 4 南・西
	Vector3.new(-174, 0, 31), -- 5 西・北
	Vector3.new(-174, 0, -31), -- 6 西・南
}
-- 入口から 奥への 向き（区画の中の「奥」）
C.PLOT_BACK = {
	Vector3.new(0, 0, 1),
	Vector3.new(0, 0, -1),
	Vector3.new(0, 0, 1),
	Vector3.new(0, 0, -1),
	Vector3.new(-1, 0, 0),
	Vector3.new(-1, 0, 0),
}
-- 区画の 向きつきの 座標：ローカルの +Z が 奥、-Z が 入口（広場がわ）、+X が よこ
function C.plotCF(i: number): CFrame
	local b = C.PLOT_BACK[i] or Vector3.new(0, 0, 1)
	return CFrame.new(C.PLOTS[i]) * CFrame.Angles(0, math.atan2(b.X, b.Z), 0)
end
C.GETA_COLS = 8
C.GETA_MAX = 40
C.TAP_MUL = 3 -- レーンの寿司をつつくと、その皿の 3 秒分（v80 から つついても コインは出ない）
C.BANK_CAP = 3 * 3600 -- 下駄に たまる かせぎは 3 時間ぶんまで（ゲームを ぬけている あいだも たまる）
C.SUCK_R = 3.6 -- 下駄に これだけ近づくと 吸い取る

-- ネタのレア：ふつう → ゴールド → ダイヤ → 虹（3 つ合体で 1 つ上）
-- 大きさ：小・中・大・特大（お礼でもらうときに決まる。合体しても同じ）
-- 持ち物のキー："maguro"（ふつう・中） "maguro+1"（ゴールド・中） "maguro+31"（虹・小）
C.TIER_MUL = { 1, 3, 10, 30 }
C.TIER_NAME = { "", "ゴールド", "ダイヤ", "虹" }
C.TIER_COL = {
	Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(255, 205, 40),
	Color3.fromRGB(90, 200, 255),
	Color3.fromRGB(255, 120, 220),
}
C.TIER_MAX = 3
C.SIZE_MUL = { 1, 1.5, 2.5, 5 }
C.SIZE_NAME = { "小", "中", "大", "特大" }
C.SIZE_SCALE = { 0.75, 1, 1.7, 4.5 } -- 大は大きく、特大は ずばぬけて 大きく
C.GLOW_RATE = 0.025 -- ダイヤの出やすさ（むかしの「光る」）
-- 突然変異「赤シャリ」：まれに出る。シャリが ピンク・点の目の顔・かせぎ ×1.5（キーの さいごに "r"）
C.MUT_RATE = 0.03
C.MUT_MUL = 1.5
function C.parseKey(k: string): (string?, number, number, boolean)
	local id, t, z, r = string.match(k, "^(%a+)%+(%d)(%d?)(r?)$")
	if id then
		local tn = tonumber(t) or 0
		local zn = if z == "" then 2 else (tonumber(z) or 0)
		local mut = r == "r"
		if C.NETA_BY[id] and tn >= 0 and tn <= C.TIER_MAX and zn >= 1 and zn <= 4 then
			-- 書き方はひとつだけ（同じ寿司が別のキーにならないように）
			if C.keyOf(id, tn, zn, mut) ~= k then
				return nil, 0, 2, false
			end
			return id, tn, zn, mut
		end
		return nil, 0, 2, false
	end
	if C.NETA_BY[k] then
		return k, 0, 2, false
	end
	return nil, 0, 2, false
end
function C.keyOf(id: string, tier: number, size: number?, mut: boolean?): string
	local z = size or 2
	if mut then
		return id .. "+" .. tier .. (if z == 2 then "" else tostring(z)) .. "r"
	end
	if z == 2 then
		return if tier > 0 then id .. "+" .. tier else id
	end
	return id .. "+" .. tier .. z
end
function C.incOf(k: string): number
	local id, t, z, mut = C.parseKey(k)
	if not id then
		return 0
	end
	return C.NETA_BY[id].inc * C.TIER_MUL[t + 1] * C.SIZE_MUL[z] * (if mut then C.MUT_MUL else 1)
end
function C.netaName(k: string): string
	local id, t, z, mut = C.parseKey(k)
	if not id then
		return "?"
	end
	local sz = if z == 2 then "" else C.SIZE_NAME[z] .. " "
	return sz .. (if mut then "赤シャリ" else "") .. C.TIER_NAME[t + 1] .. C.NETA_BY[id].n
end
-- かばん・トレードの マスに出す「どれだけ いいか」（寿司は 1 皿で 毎秒、サイドは 店の +%）
function C.valText(k: string, mul: number?): string
	if C.isSide(k) then
		return "+" .. C.sidePct(k) .. "%"
	end
	return "+" .. C.fmt(C.incOf(k) * (mul or 1)) .. "/秒"
end
-- マスの すみに出す 大きさ・赤シャリの しるし（ふつうの「中」は出さない）
function C.tagText(k: string): string
	local id, _, z, mut = C.parseKey(k)
	if not id then
		return ""
	end
	local s = if z == 2 then "" else C.SIZE_NAME[z]
	if mut then
		s ..= "赤"
	end
	return s
end
-- マスの しるしを まとめて つける（かばん・トレード・ぜんぶ見る窓で 同じ見た目）
-- size はマスの一辺。z は ZIndex の 土台
function C.cellInfo(b: GuiObject, k: string, size: number, z: number, mul: number?)
	local _, tier = C.parseKey(k)
	-- 下に かせぎ（数字）
	local v = Instance.new("TextLabel")
	v.Name = "Val"
	v.BackgroundColor3 = if C.isSide(k) then Color3.fromRGB(200, 100, 20) else Color3.fromRGB(40, 110, 40)
	v.BackgroundTransparency = 0.1
	v.AnchorPoint = Vector2.new(0.5, 1)
	v.Position = UDim2.new(0.5, 0, 1, -2)
	v.Size = UDim2.fromOffset(size - 4, math.max(13, math.floor(size * 0.22)))
	v.Font = Enum.Font.GothamBlack
	v.TextScaled = true
	v.TextColor3 = Color3.new(1, 1, 1)
	v.Text = C.valText(k, mul)
	v.ZIndex = z + 2
	v.Parent = b
	local vc = Instance.new("UICorner")
	vc.CornerRadius = UDim.new(0, 5)
	vc.Parent = v
	local vp = Instance.new("UIPadding")
	vp.PaddingLeft, vp.PaddingRight = UDim.new(0, 2), UDim.new(0, 2)
	vp.Parent = v
	-- 右上に レア（ゴールド・ダイヤ・虹）と 大きさ・赤シャリ
	local tg = ({ "", "金", "ダイヤ", "虹" })[tier + 1] .. C.tagText(k)
	if tg ~= "" then
		local t = Instance.new("TextLabel")
		t.Name = "Tag"
		t.BackgroundColor3 = if tier > 0 then C.TIER_COL[tier + 1] else Color3.fromRGB(90, 60, 30)
		t.AnchorPoint = Vector2.new(1, 0)
		t.Position = UDim2.new(1, -2, 0, 2)
		t.Size = UDim2.fromOffset(math.floor(size * 0.42), math.max(12, math.floor(size * 0.2)))
		t.Font = Enum.Font.GothamBlack
		t.TextScaled = true
		t.TextColor3 = if tier == 1 or tier == 3 then Color3.fromRGB(60, 30, 10) else Color3.new(1, 1, 1)
		t.Text = tg
		t.ZIndex = z + 3
		t.Parent = b
		local tc = Instance.new("UICorner")
		tc.CornerRadius = UDim.new(0, 5)
		tc.Parent = t
	end
end
-- お礼のレア（boost：ぴったり・おまつりで上がる）
function C.rollTier(boost: number): number
	local r = math.random()
	if r < 0.004 * boost then
		return 3
	elseif r < (0.004 + C.GLOW_RATE) * boost then
		return 2
	elseif r < (0.004 + C.GLOW_RATE + 0.12) * boost then
		return 1
	end
	return 0
end
-- お礼の大きさ（遠いエリアほど 大きいのが出やすい）
function C.rollSize(area: number): number
	local r = math.random()
	local xl = 0.02 + 0.006 * area
	local l = xl + 0.1 + 0.015 * area
	if r < xl then
		return 4
	elseif r < l then
		return 3
	elseif r < l + 0.4 then
		return 2
	end
	return 1
end
-- そのネタの 持っているキー（かせぎの多い順）
function C.keysOf(inv: { [string]: number }, id: string): { string }
	local out = {}
	for k, n in inv do
		if n > 0 and C.parseKey(k) == id then
			table.insert(out, k)
		end
	end
	table.sort(out, function(a, b)
		return C.incOf(a) > C.incOf(b)
	end)
	return out
end

-- 回転レーンに乗る皿（かせぎの多い順に、皿の数まで）
function C.laneList(inv: { [string]: number }, lane: number): { string }
	local keys = {}
	for k, n in inv do
		if n > 0 and C.isSushi(k) then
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
C.NOREN_GATE = 7 -- 山の上まで飛んだらできる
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
	{ k = "x2", id = 2128564553, n = "コイン2倍", d = "ずっと、もらえるコインがぜんぶ 2 倍", price = 99, icon = "s_x2" },
	{ k = "vip", id = 2128184580, n = "VIP", d = "わさび +2 回・コイン ×1.25・名前に VIP", price = 149, icon = "s_vip" },
	{ k = "plates", id = 2125734052, n = "レーン拡張", d = "下駄が ずっと +10 まい", price = 79, icon = "s_plates" },
	{ k = "auto", id = 2129996661, n = "自動回収", d = "下駄の寿司のかせぎが さわらなくても 自動でコインに入る", price = 99, icon = "s_coins" },
} :: { { k: string, id: number, n: string, d: string, price: number, icon: string } }
C.PROD = {
	{ k = "coins", id = 3747185014, n = "コインぶくろ", d = "下駄の 10 分ぶんのコイン（さいてい 5000）", price = 25, icon = "s_coins" },
	{ k = "glow", id = 3747185016, n = "光るネタ", d = "いま行けるエリアの いちばんいいネタ（光る）", price = 49, icon = "s_glow" },
	{ k = "boost", id = 3747185020, n = "スーパーわさび", d = "15 分間 コイン ×3", price = 39, icon = "s_boost" },
} :: { { k: string, id: number, n: string, d: string, price: number, icon: string } }
C.VIP_WAS = 2
C.PLATES_PASS = 10
C.BOOST_SEC = 15 * 60

-- ===== イベント =====
-- 4 つの タイムを 10 分ずつ 休みなしで まわす（40 分で 1 しゅう）
C.EV_LEN = 600
C.EVENTS = {
	{ k = "fest", n = "おまつりタイム", d = "コイン×2", col = Color3.fromRGB(255, 120, 90) },
	{ k = "kaze", n = "追い風タイム", d = "飛ぶきょり×1.3", col = Color3.fromRGB(140, 230, 255) },
	{ k = "tairyo", n = "大漁タイム", d = "光るネタ×3・大きいネタが出やすい", col = Color3.fromRGB(90, 170, 255) },
	{ k = "moon", n = "満月タイム", d = "レア演出×3・サイド×2", col = Color3.fromRGB(255, 230, 140) },
	-- クリスマスの あいだだけ 5 つめとして まわる
	{ k = "xmas", n = "クリスマスタイム", d = "クリスマス寿司・ケーキが出る・コイン×1.5", col = Color3.fromRGB(120, 230, 140) },
} :: { { k: string, n: string, d: string, col: Color3 } }
-- クリスマスの 期間（日本時間 12/19 0:00 〜 12/27 0:00）
C.XMAS_FROM = 1797606000
C.XMAS_TO = 1798297200
C.XMAS_DROP = 0.4 -- クリスマスタイムに お礼が クリスマス寿司になる 確率
C.XMAS_CAKE = 0.5 -- クリスマスタイムに サイドが ケーキになる 確率
C.XMAS_COIN = 1.5
function C.isXmas(t: number): boolean
	return t >= C.XMAS_FROM and t < C.XMAS_TO
end
-- いま まわっている タイムの 数（クリスマスの あいだは 5、ふだんは 4）
function C.evCount(t: number): number
	return if C.isXmas(t) then #C.EVENTS else #C.EVENTS - 1
end
-- そのエリアで 出る クリスマス寿司（出はじめた中で いちばん 新しいもの）
function C.xmasNeta(area: number): string
	local id = "xchicken"
	for _, nt in C.NETA do
		if nt.xmas and not nt.side and (nt.area or 1) <= area then
			id = nt.id
		end
	end
	return id
end
C.WIND = 1.3
-- いまの タイム（番号）と のこり秒
-- クリスマスの あいだは ふだんの タイムの あいだに 1 回ずつ クリスマスタイムを はさむ（半分が クリスマスタイム）
C.XMAS_SEQ = { 1, 5, 2, 5, 3, 5, 4, 5 }
function C.eventAt(t: number): (number, number)
	local slot = math.floor(t / C.EV_LEN)
	local left = C.EV_LEN - (t % C.EV_LEN)
	if C.isXmas(t) then
		return C.XMAS_SEQ[slot % #C.XMAS_SEQ + 1], left
	end
	return slot % (#C.EVENTS - 1) + 1, left
end
function C.eventKey(t: number): string
	local i = C.eventAt(t)
	return C.EVENTS[i].k
end
-- おまつりタイムの のこり（ちがう タイムなら 0）
function C.festLeft(t: number): number
	local i, left = C.eventAt(t)
	return if C.EVENTS[i].k == "fest" then left else 0
end
-- 金のお客さん：つかまえると お代 ×10 と特上ネタ
C.GOLD_PAY = 10
C.GOLD_EVERY = 90

-- コード
C.CODES = {
	SUSHI = { coins = 1000 },
	TOBASHI = { neta = "salmon+2" },
	WASABI = { coins = 3000 },
	-- VIP を ずっと使える（パスを買ったのと 同じ）。人に 教えるときだけ 使う
	VIPSUSHI8K = { pass = "vip" },
	AUTOSUSHI5R = { pass = "auto" },
} :: { [string]: { coins: number?, neta: string?, pass: string? } }

-- コイン
C.DIST_COIN = 0.1 -- 1m あたり

-- 強化
C.ARM_MAX = 200
C.WAS_MAX = 9 -- わさびは 1 + レベル 回
function C.armCost(lv: number): number
	return math.floor(15 * 1.27 ^ lv)
end
function C.wasCost(lv: number): number
	return math.floor(150 * 3.2 ^ lv)
end

-- 大きな数を みじかく：1234 → 1.23K、23854296 → 23.8M（切り捨て。持っている以上に見せない）
local UNITS = { "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }
function C.fmt(n: number): string
	n = math.floor(n)
	local neg = n < 0
	if neg then
		n = -n
	end
	local out: string
	if n < 1000 then
		out = tostring(n)
	else
		local u = math.min(#UNITS, math.floor(math.log10(n) / 3))
		local x = n / 10 ^ (u * 3)
		local dec = if x < 10 then 2 elseif x < 100 then 1 else 0
		local f = 10 ^ dec
		x = math.floor(x * f + 1e-9) / f
		out = string.format("%." .. dec .. "f", x)
		if dec > 0 then
			out = string.gsub(string.gsub(out, "0+$", ""), "%.$", "")
		end
		out ..= UNITS[u]
	end
	return if neg then "-" .. out else out
end

-- レア投げ演出（ゲージのあとの 投げるシーン）：出たら その投げの コイン ×mul
-- w は 100 回に何回くらいか（おまつりタイムは 2 倍出やすい）
export type Rare = { k: string, n: string, mul: number, w: number }
C.RARE = {
	{ k = "moon", n = "月夜の一投", mul = 2, w = 7 },
	{ k = "sakura", n = "桜吹雪の一投", mul = 2.5, w = 5 },
	{ k = "fire", n = "炎の一投", mul = 3, w = 4 },
	{ k = "ice", n = "氷結の一投", mul = 4, w = 2.5 },
	{ k = "thunder", n = "雷神の一投", mul = 5, w = 1.5 },
	{ k = "dragon", n = "昇り龍の一投", mul = 7, w = 1 },
	{ k = "niji", n = "伝説の虹投げ", mul = 10, w = 0.5 },
} :: { Rare }
function C.rare(k: string?): Rare?
	for _, r in C.RARE do
		if r.k == k then
			return r
		end
	end
	return nil
end
function C.rollRare(boost: number): string
	local x = math.random() * 100
	-- まれなものから 順に
	for i = #C.RARE, 1, -1 do
		local r = C.RARE[i]
		local w = r.w * boost
		if x < w then
			return r.k
		end
		x -= w
	end
	return ""
end

return C
