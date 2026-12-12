-- 館のラウンジ：街のワールドの右の外（x=X0〜）にある、みんなで集まる部屋。街と同じしくみで動く（位置はサーバーが送る・お互い見える）
-- 館のドア → ラウンジの入口。受付の横のエレベーター → 自分の部屋（client/Home.luau）。入口のマット → 街の館の前
-- 座標はワールド。絵（assets/pixel/lounge/bg.png・2560×756）の画素に X0 を足したもの（tools/cut_lounge.py）
local M = {}
local X0 = 2400
M.X0 = X0
M.W, M.H = 2560, 756
M.BOUNDS = { x0 = X0, x1 = X0 + 2560, y0 = 0, y1 = 756 } -- カメラ
M.FLOOR = { X0 + 44, 300, X0 + 2512, 706 } -- 歩ける床（x0, y0, x1, y1）
M.SPAWN = { X0 + 1208, 672 } -- 入口のマットの前（入ってきたときに立つ所）
M.EXIT = { X0 + 1208, 700 } -- 入口のマット（ここで「出る」）
M.DESK = { X0 + 1208, 362 } -- 受付の机の手前（足もと）
M.RECEP = { X0 + 1208, 274 } -- 受付の人の足もと（机のうしろ）
M.ELEV = { X0 + 1640, 286 } -- エレベーターの絵の足もと（壁ぎわ）
M.ELEV_FRONT = { X0 + 1640, 318 } -- エレベーターの前（「乗る」・部屋から戻ったときに立つ所）

-- 家具：{ 絵の名前（Lounge/<k>）, 足もとのまん中 x, 足もとの y }。立てない四角（block）はあとで足もとから作る
M.ITEMS = {
	{ k = "fire", x = X0 + 650, y = 300, wall = true },
	{ k = "sofa", x = X0 + 650, y = 450, bw = 78, bd = 28 },
	{ k = "table", x = X0 + 650, y = 524, bw = 38, bd = 18 },
	{ k = "armchair", x = X0 + 530, y = 532, bw = 34, bd = 22 },
	{ k = "armchair", x = X0 + 770, y = 532, bw = 34, bd = 22 },
	{ k = "piano", x = X0 + 900, y = 512, bw = 70, bd = 40 },
	{ k = "vending", x = X0 + 1850, y = 304, wall = true },
	{ k = "aquarium", x = X0 + 2110, y = 322, wall = true },
	{ k = "photo", x = X0 + 260, y = 430, bw = 64, bd = 16 }, -- 記念撮影の背景パネル
	{ k = "camera", x = X0 + 380, y = 560, bw = 12, bd = 8 },
	{ k = "cafe", x = X0 + 2270, y = 560, bw = 88, bd = 60 }, -- カフェのカウンター
	{ k = "stool", x = X0 + 2228, y = 600, nob = true },
	{ k = "stool", x = X0 + 2300, y = 600, nob = true },
	{ k = "fount_a", x = X0 + 1610, y = 660, bw = 60, bd = 42 }, -- 噴水（2コマ）
	{ k = "vase", x = X0 + 1392, y = 300, bw = 12, bd = 10 },
	{ k = "dstatue", x = X0 + 1030, y = 672, bw = 18, bd = 10 },
	{ k = "palm", x = X0 + 520, y = 312, bw = 22, bd = 12 },
	{ k = "champ", x = X0 + 920, y = 640, bw = 16, bd = 8 },
	{ k = "gclock", x = X0 + 1012, y = 300, bw = 18, bd = 12 },
	{ k = "bust", x = X0 + 2290, y = 302, bw = 14, bd = 10 },
}
M.FOUNT = { X0 + 1610, 684 } -- 噴水の前（コインを投げる）
-- 座る所：{ x, y（足もと＝家具のすぐ手前）, lift＝体を上げる高さ }
M.SEATS = {
	{ X0 + 615, 452, 21 },
	{ X0 + 650, 452, 21 },
	{ X0 + 685, 452, 21 },
	{ X0 + 530, 534, 22 },
	{ X0 + 770, 534, 22 },
	{ X0 + 2228, 602, 30, "カフェのいす" },
	{ X0 + 2300, 602, 30, "カフェのいす" },
}
M.PHOTO = { X0 + 260, 456 } -- 記念撮影：ここに立って「撮る」
M.CAFE = { X0 + 2370, 576 } -- カフェの注文（カウンターの右はし）
M.BARISTA = { X0 + 2210, 492 } -- カフェの店員の足もと（カウンターのうしろ）
M.PIANO = { X0 + 900, 520 } -- ピアノの前（ひく所）
M.VEND = { X0 + 1850, 318 } -- 自販機の前
M.TANK = { X0 + 2110 - 104, 322 - 210, X0 + 2110 + 104, 322 - 120 } -- 水槽の水の中（魚が泳ぐ所）

-- 豪華な飾り：赤じゅうたん（入口〜受付のラグ）・窓（昼と夜で絵が変わる）・シャンデリア（天井からつるす。人より手前）・ロープの柵・看板
M.CARPET = { X0 + 1208, 706 } -- 足もとのまん中
M.WINDOWS = { { X0 + 384, 224 }, { X0 + 1490, 224 } } -- 足もと（壁）
M.CHANDS = { X0 + 820, X0 + 1360 } -- まん中の x（上は天井 y=0）
M.ROPES = { { X0 + 1122, 690, false }, { X0 + 1294, 690, true } } -- 足もと・左右反転
M.SIGN = { X0 + 1392, 664 }

-- クレーンゲーム：1回 CRANE_COST コイン。取れたぬいぐるみはマイルームの家具（Config/Home の plush_*）
M.CRANES = { X0 + 1900, X0 + 1996 } -- 2台（足もとのまん中 x）
M.CRANE_Y = 560 -- 台の足もとの y（台の前＝+24 で「あそぶ」）
M.CRANE_FRONT = { X0 + 1948, 584 } -- 2台のまん中の前（サーバーの「近くにいるか」・画面を閉じる距離）
M.CRANE_COST = 500
M.PRIZES = {
	{ k = "plush_slime", p = 0.3 },
	{ k = "plush_rabbit", p = 0.3 },
	{ k = "plush_mush", p = 0.3 },
	{ k = "plush_cat", p = 0.25 },
	{ k = "plush_owl", p = 0.25 },
	{ k = "plush_ghost", p = 0.25 },
	{ k = "plush_dragon", p = 0.08, rare = true },
	{ k = "plush_white", p = 0.08, rare = true },
}

-- 立てない所（四角 x0, y0, x1, y1）
M.BLOCK = {
	{ X0 + 1084, 280, X0 + 1333, 362 }, -- 受付の机
	{ X0 + 1556, 280, X0 + 1724, 296 }, -- エレベーター
	{ X0 + 44, 280, X0 + 150, 316 }, -- すみの植木
	{ X0 + 44, 636, X0 + 178, 706 },
	{ X0 + 2440, 280, X0 + 2512, 316 },
	{ X0 + 2380, 636, X0 + 2512, 706 },
	{ X0 + 1852, 534, X0 + 2044, 562 }, -- クレーンゲーム（2台）
	{ X0 + 1097, 680, X0 + 1147, 692 }, -- ロープの柵
	{ X0 + 1269, 680, X0 + 1319, 692 },
	{ X0 + 1378, 654, X0 + 1406, 666 }, -- 看板
}
for _, it in M.ITEMS do
	if it.wall then
		local w = ({ fire = 70, vending = 38, aquarium = 112 })[it.k] or 40
		table.insert(M.BLOCK, { it.x - w, 280, it.x + w, it.y + 2 })
	elseif not it.nob then
		table.insert(M.BLOCK, { it.x - it.bw, it.y - it.bd, it.x + it.bw, it.y - 2 })
	end
end

-- ピアノの音（ド〜ドの半音13。合成したピアノの音 p_*：tools/make_sfx.py）。BLACK＝黒鍵
M.NOTES = { "p_c", "p_cs", "p_d", "p_ds", "p_e", "p_f", "p_fs", "p_g", "p_gs", "p_a", "p_as", "p_b", "p_c2" }
M.NOTE_NAMES = { "ド", "ド#", "レ", "レ#", "ミ", "ファ", "ファ#", "ソ", "ソ#", "ラ", "ラ#", "シ", "ド" }
M.BLACK = { [2] = true, [4] = true, [7] = true, [9] = true, [11] = true }

-- 自販機（1日1本・無料）：{ 名前, コイン, 出やすさ }
M.DRINKS = {
	{ id = "milk", n = "いちごミルク", coins = 300, w = 15 },
	{ id = "orange", n = "オレンジ", coins = 300, w = 15 },
	{ id = "lemon", n = "レモンスカッシュ", coins = 300, w = 15 },
	{ id = "cocoa", n = "ホットココア", coins = 500, w = 11 },
	{ id = "grape", n = "グレープ", coins = 500, w = 11 },
	{ id = "matcha", n = "抹茶ラテ", coins = 500, w = 11 },
	{ id = "melon", n = "メロンソーダ", coins = 800, w = 8 },
	{ id = "ramune", n = "ラムネ", coins = 800, w = 8 },
	{ id = "gold", n = "ゴールドエナジー", coins = 3000, w = 5 },
	{ id = "rainbow", n = "レインボー", coins = 10000, w = 1 },
}

function M.inLounge(x: number): boolean
	return x >= X0 - 100
end

function M.walkable(x: number, y: number): boolean
	local f = M.FLOOR
	if x < f[1] or x > f[3] or y < f[2] or y > f[4] then
		return false
	end
	for _, b in M.BLOCK do
		if x > b[1] and x < b[3] and y > b[2] and y < b[4] then
			return false
		end
	end
	return true
end

return M
