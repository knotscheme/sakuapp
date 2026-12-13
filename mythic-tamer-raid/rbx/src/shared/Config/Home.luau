-- マイルーム（館の自分の部屋）：家具・壁紙・床・BGM・広さ。サーバー（server/Home.luau）とクライアント（client/Home.luau）で同じものを使う
-- 部屋の座標：床は左上が (0,0)、右へ x（0〜w）、手前へ y（0〜d）。壁は床の上にあり、壁の座標は左下が (0,0)、上へ y（0〜WALL_H）
-- 家具の絵（Home/<id>）は表示の2倍の大きさで描いてある（tools/cut_home.py）。表示は絵の半分
local M = {}

M.CELL = 8 -- 床のマス（家具の位置はこのマスにそろう）
M.WCELL = 4 -- 壁のマス（ポスター・窓・時計。床より細かい）
M.WALL_H = 150 -- 奥の壁の高さ
M.DOOR = 40 -- 手前のまん中（ドアの前）は家具を置けない幅（左右あわせて）。入ったときに立つ所
M.DOOR_D = 32 -- ドアの前の奥行き
M.MAX_ITEMS = 80 -- 部屋に置ける家具の数（床と壁をあわせて）
M.MAX_OWN = 20 -- 同じ家具を持てる数

-- 広さ（4段階。コインで広げる）
M.SIZES = {
	{ w = 480, d = 208, cost = 0 },
	{ w = 640, d = 240, cost = 30000 },
	{ w = 800, d = 280, cost = 100000 },
	{ w = 960, d = 320, cost = 300000 },
}

-- 家具。fw×fd＝床の上で場所をとる大きさ（当たり判定）。wall＝壁にかけるもの。rug＝上を歩ける（ほかの家具とも重ねられる）
-- act：sit＝座る（sy＝座ったときに体を上げる高さ）／lie＝寝ころぶ／toggle＝つける・消す（Home/<id>_off が消えた絵。なければ暗くする）／use＝その場で使う（use＝ボタンの名前、said＝使ったときの言葉）／closet＝着せかえ／pet＝ペットが寝る／clock＝時計／chest＝家具をしまう箱
-- bath＝お風呂に入る（服をぬいで、首から下は泡の中）
-- use の said は、いくつか入れると毎回どれか1つ（ガチャなど）。fx.jolt＝使ったときにガタガタゆれる
-- give＝使うと手に持つのみもの（coffee・juice。「のむ」で3回のむとなくなる）
-- tl＝つける・消すのボタンの名前（ないときは「つける」「けす」）
-- fx：家電の見た目（数字は絵の左上からの割合）。light＝{x, y, 大きさ} の明かり（lightC＝光の色）／screen＝{x0, y0, x1, y1} の画面（つけると映る）／notes＝{x, y} 音符／wind＝{x, y} 風（sway＝首をふる）／puff＝{x, y} 使ったときの湯気（cold＝冷気）／mist＝{x, y} ついている間ずっと出る水蒸気（加湿器）／roam＝ついている間、部屋をうろうろ動く（ロボット掃除機）／shake＝ついている間ゆれる／bubbles＝{x, y} ついている間あわが出る（洗濯機）
M.ORDER = { "chair", "stable", "plant", "rug", "lamp", "table", "desk", "sofa", "bed", "shelf", "wardrobe", "chest", "petbed", "tv", "fire", "partition", "byobu", "shoji", "wscreen", "pscreen", "flscreen", "stscreen", "decoscreen", "seascreen", "poster", "clock", "window", "painting", "upiano", "tank", "mirror", "sunflower", "fridge", "pcdesk", "record", "fan", "wshelf", "rmirror", "wreath", "garland", "cuckoo", "photo", "window2", "cork", "armchair", "stool", "bench", "zabuton", "hsofa", "bchair", "eggchair", "rtable", "kotatsu", "mtable", "marble", "sbed", "pbed", "drawers", "pwardrobe", "vanity", "cloudrug", "monstera", "starlamp", "arclamp", "csofa", "oakchair", "ctable", "sideboard", "ishelf", "mbed", "blamp", "olive", "bsofa", "canechair", "wtable", "rdtable", "wwardrobe", "wbed", "tvboard", "ltable", "wart", "bmirror", "wclock", "oshelf", "awindow", "frames3", "ivy", "sconce", "lxsofa", "lxchair", "lxtable", "lxbed", "lxcabinet", "lxbook", "lxvanity", "lxlamp", "cfsofa", "cfchair", "cftable", "cfbed", "cfshelf", "cfcounter", "cflamp", "cfplant", "ubsofa", "ubchair", "ubtable", "ubbed", "ubshelf", "ubtv", "ublamp", "ubplant", "ubisland", "ubstool", "ubdesk", "ubpchair", "ubside", "ubflamp", "ubrug", "ubcart", "ubfridge", "ubrobo", "ubhumid", "ubpc", "ubmicro", "ubpure", "ubwash", "ubkettle", "gtsofa", "gtthrone", "gttable", "gtbed", "gtshelf", "gtwardrobe", "gtvanity", "gtcandle", "gtorgan", "gtwindow", "gtportrait", "gtsconce", "gtclock", "gtwreath", "gttv", "gtpc", "gtcafe", "gtdead", "gtlowshelf", "gtfire", "gtlamp", "gtrug", "gtcoffin", "bath", "sbath", "cauldron", "shellbath", "toilet", "skeleton", "mimic", "maneki", "gacha", "tanuki", "armor" }
-- 家具のカテゴリ（家具屋・模様替えのタブ）。{ キー, 名前, 短い名前 }
M.CATS = {
	{ "seat", "いす・ソファ", "いす" },
	{ "table", "テーブル・つくえ", "つくえ" },
	{ "bed", "ベッド", "ベッド" },
	{ "store", "収納・ドレッサー", "収納" },
	{ "light", "ライト・だんろ", "ライト" },
	{ "elec", "家電", "家電" },
	{ "plant", "植物", "植物" },
	{ "deco", "かざり・ラグ", "かざり" },
	{ "wall", "壁かざり", "壁" },
	{ "plush", "ぬいぐるみ", "ぬいぐるみ" },
	{ "bath", "お風呂・トイレ", "お風呂" },
	{ "fun", "おもしろ家具", "おもしろ" },
}
M.ITEMS = {
	chair = { n = "いす", cat = "seat", price = 2500, fw = 24, fd = 16, act = "sit", sy = 14 },
	stable = { n = "サイドテーブル", cat = "table", price = 3000, fw = 24, fd = 16 },
	plant = { n = "かんようしょくぶつ", cat = "plant", price = 2000, fw = 32, fd = 16 },
	rug = { n = "ラグ", cat = "deco", price = 3000, fw = 96, fd = 56, rug = true },
	lamp = { n = "スタンドライト", cat = "light", price = 4000, fw = 16, fd = 16, act = "toggle", fx = { light = { 0.5, 0.22, 90 } } },
	table = { n = "テーブル", cat = "table", price = 7000, fw = 64, fd = 32 },
	desk = { n = "つくえ", cat = "table", price = 6000, fw = 56, fd = 24 },
	sofa = { n = "ソファ", cat = "seat", price = 9000, fw = 80, fd = 24, act = "sit", sy = 12 },
	bed = { n = "ベッド", cat = "bed", price = 10000, fw = 96, fd = 48, act = "lie" },
	shelf = { n = "本だな", cat = "store", price = 8000, fw = 48, fd = 16 },
	wardrobe = { n = "クローゼット", cat = "store", price = 10000, fw = 48, fd = 16, act = "closet" },
	chest = { n = "たからばこ", cat = "store", price = 4000, fw = 40, fd = 16, act = "chest" },
	petbed = { n = "ペットベッド", cat = "deco", price = 5000, fw = 40, fd = 24, act = "pet" },
	tv = { n = "テレビ", cat = "elec", price = 12000, fw = 48, fd = 16, act = "toggle" },
	fire = { n = "だんろ", cat = "light", price = 15000, fw = 64, fd = 16, act = "toggle", fx = { light = { 0.5, 0.62, 130 } } },
	partition = { n = "しきり", cat = "deco", price = 3000, fw = 56, fd = 8 },
	poster = { n = "ポスター", cat = "wall", price = 2000, wall = true, act = nil },
	clock = { n = "かけ時計", cat = "wall", price = 3000, wall = true, act = "clock" },
	window = { n = "まど", cat = "wall", price = 4000, wall = true },
	painting = { n = "絵画", cat = "wall", price = 5000, wall = true },
	upiano = { n = "アップライトピアノ", cat = "deco", price = 14000, fw = 60, fd = 20, act = "piano" }, -- piano＝ラウンジと同じ鍵盤でひける
	tank = { n = "水そう", cat = "deco", price = 9000, fw = 54, fd = 18 },
	mirror = { n = "スタンドミラー", cat = "store", price = 6000, fw = 28, fd = 10, act = "closet" },
	sunflower = { n = "ひまわりの花かざり", cat = "plant", price = 3000, fw = 26, fd = 14 },
	fridge = { n = "れいぞうこ", cat = "elec", price = 8000, fw = 34, fd = 16, act = "use", use = "のみものをとる", said = "ジュースをとった", give = "juice", fx = { puff = { 0.5, 0.35, cold = true } } },
	pcdesk = { n = "パソコンデスク", cat = "elec", price = 12000, fw = 56, fd = 24, act = "toggle", fx = { screen = { 0.38, 0.13, 0.64, 0.31 } } },
	record = { n = "レコードプレーヤー", cat = "elec", price = 7000, fw = 42, fd = 16, act = "toggle", tl = { "レコードをかける", "とめる" }, fx = { notes = { 0.3, 0.1 } } },
	fan = { n = "せんぷうき", cat = "elec", price = 3000, fw = 22, fd = 12, act = "toggle", fx = { wind = { 0.5, 0.18 }, sway = true } },
	wshelf = { n = "かべのたな", cat = "wall", price = 3000, wall = true },
	rmirror = { n = "まるいかがみ", cat = "wall", price = 3000, wall = true },
	wreath = { n = "リース", cat = "wall", price = 2500, wall = true },
	garland = { n = "ガーランド", cat = "wall", price = 2000, wall = true },
	cuckoo = { n = "はと時計", cat = "wall", price = 5000, wall = true, act = "clock" },
	photo = { n = "家族の写真", cat = "wall", price = 2000, wall = true },
	window2 = { n = "レースのまど", cat = "wall", price = 6000, wall = true },
	cork = { n = "コルクボード", cat = "wall", price = 3000, wall = true },
	armchair = { n = "ひじかけいす", cat = "seat", price = 5000, fw = 36, fd = 18, act = "sit" },
	stool = { n = "まるいスツール", cat = "seat", price = 1500, fw = 18, fd = 12, act = "sit" },
	bench = { n = "木のベンチ", cat = "seat", price = 6000, fw = 60, fd = 16, act = "sit" },
	zabuton = { n = "ざぶとん", cat = "seat", price = 1000, fw = 28, fd = 16, act = "sit" },
	hsofa = { n = "ハートのソファ", cat = "seat", price = 12000, fw = 56, fd = 20, act = "sit" },
	bchair = { n = "うさみみチェア", cat = "seat", price = 4000, fw = 22, fd = 14, act = "sit" },
	eggchair = { n = "たまごチェア", cat = "seat", price = 11000, fw = 38, fd = 18, act = "sit" },
	rtable = { n = "まるいテーブル", cat = "table", price = 6000, fw = 46, fd = 22 },
	kotatsu = { n = "こたつ", cat = "table", price = 8000, fw = 54, fd = 26 },
	mtable = { n = "マカロンテーブル", cat = "table", price = 5000, fw = 30, fd = 16 },
	marble = { n = "大理石のカフェテーブル", cat = "table", price = 6000, fw = 28, fd = 14 },
	sbed = { n = "ハートまくらのベッド", cat = "bed", price = 9000, fw = 90, fd = 40, act = "lie" }, -- 横向きに作り直した
	pbed = { n = "てんがいつきベッド", cat = "bed", price = 20000, fw = 96, fd = 44, act = "lie" },
	drawers = { n = "たんす", cat = "store", price = 6000, fw = 44, fd = 16 },
	pwardrobe = { n = "白いクローゼット", cat = "store", price = 14000, fw = 44, fd = 16, act = "closet" },
	vanity = { n = "ドレッサー", cat = "store", price = 12000, fw = 50, fd = 18, act = "closet" },
	cloudrug = { n = "くものラグ", cat = "deco", price = 6000, fw = 84, fd = 40, rug = true },
	monstera = { n = "モンステラ", cat = "plant", price = 5000, fw = 36, fd = 16 },
	starlamp = { n = "星のライト", cat = "light", price = 4000, fw = 24, fd = 14, act = "toggle", fx = { light = { 0.5, 0.2, 80 } } },
	arclamp = { n = "アーチライト", cat = "light", price = 7000, fw = 40, fd = 14, act = "toggle", fx = { light = { 0.76, 0.2, 90 } } },
	-- シンプル・シック（assets/raw/home/furn7.jpg）
	csofa = { n = "グレーのソファ", cat = "seat", price = 13000, fw = 132, fd = 24, act = "sit" },
	oakchair = { n = "オークのラウンジチェア", cat = "seat", price = 6000, fw = 34, fd = 18, act = "sit" },
	ctable = { n = "大理石のサイドテーブル", cat = "table", price = 3000, fw = 22, fd = 14 },
	sideboard = { n = "オークのサイドボード", cat = "store", price = 9000, fw = 64, fd = 18 },
	ishelf = { n = "アイアンの棚", cat = "store", price = 7000, fw = 32, fd = 16 },
	mbed = { n = "シンプルなベッド", cat = "bed", price = 12000, fw = 96, fd = 48, act = "lie" },
	blamp = { n = "モダンなアーチライト", cat = "light", price = 6000, fw = 40, fd = 14, act = "toggle", fx = { light = { 0.25, 0.22, 90 } } },
	olive = { n = "オリーブの木", cat = "plant", price = 5000, fw = 34, fd = 16 },
	-- シック2（assets/raw/home/furn8.jpg）・シックな壁かざり（wall3.jpg）
	bsofa = { n = "ベージュの2人がけソファ", cat = "seat", price = 11000, fw = 66, fd = 22, act = "sit" },
	canechair = { n = "籐のチェア", cat = "seat", price = 4000, fw = 26, fd = 14, act = "sit" },
	wtable = { n = "ウォルナットのローテーブル", cat = "table", price = 6000, fw = 60, fd = 20 },
	rdtable = { n = "白いまるテーブル", cat = "table", price = 6000, fw = 46, fd = 20 },
	wwardrobe = { n = "ウォルナットのクローゼット", cat = "store", price = 12000, fw = 46, fd = 16, act = "closet" },
	wbed = { n = "ウォルナットのベッド", cat = "bed", price = 12000, fw = 92, fd = 46, act = "lie" },
	tvboard = { n = "うすいテレビ", cat = "elec", price = 14000, fw = 62, fd = 16, act = "toggle", fx = { screen = { 0.2, 0.04, 0.8, 0.44 } } },
	ltable = { n = "ランプのサイドテーブル", cat = "light", price = 4000, fw = 26, fd = 14, act = "toggle", fx = { light = { 0.5, 0.15, 70 } } },
	wart = { n = "アートポスター", cat = "wall", price = 4000, wall = true },
	bmirror = { n = "真ちゅうのまるいかがみ", cat = "wall", price = 5000, wall = true },
	wclock = { n = "シンプルな時計", cat = "wall", price = 3000, wall = true, act = "clock" },
	oshelf = { n = "オークのかべだな", cat = "wall", price = 4000, wall = true },
	awindow = { n = "アーチのまど", cat = "wall", price = 7000, wall = true },
	frames3 = { n = "3まいのアート", cat = "wall", price = 4000, wall = true },
	ivy = { n = "アイビーのハンギング", cat = "wall", price = 4000, wall = true },
	sconce = { n = "かべのランプ", cat = "wall", price = 4000, wall = true },
	-- プレミアム（ダイヤで買う）：月夜のラグジュアリー（assets/raw/home/furn9.jpg）
	lxsofa = { n = "月夜のチェスターソファ", cat = "seat", price = 0, gem = 250, fw = 82, fd = 24, act = "sit" },
	lxchair = { n = "月夜のウィングチェア", cat = "seat", price = 0, gem = 150, fw = 48, fd = 20, act = "sit" },
	lxtable = { n = "大理石のまるテーブル", cat = "table", price = 0, gem = 120, fw = 54, fd = 22 },
	lxbed = { n = "月夜の天がいベッド", cat = "bed", price = 0, gem = 300, fw = 76, fd = 46, act = "lie" },
	lxcabinet = { n = "金のかざり棚", cat = "store", price = 0, gem = 200, fw = 46, fd = 16 },
	lxbook = { n = "金の本だな", cat = "store", price = 0, gem = 200, fw = 52, fd = 16 },
	lxvanity = { n = "月夜のドレッサー", cat = "store", price = 0, gem = 200, fw = 58, fd = 18, act = "closet" },
	lxlamp = { n = "三日月のランプ", cat = "light", price = 0, gem = 80, fw = 26, fd = 14, act = "toggle", fx = { light = { 0.65, 0.17, 80 } } },
	-- プレミアム（ダイヤ）：カフェモダン
	cfsofa = { n = "カフェのクラシックソファ", cat = "seat", price = 0, gem = 250, fw = 82, fd = 24, act = "sit" },
	cfchair = { n = "カフェのアームチェア", cat = "seat", price = 0, gem = 150, fw = 44, fd = 20, act = "sit" },
	cftable = { n = "カフェのまるテーブル", cat = "table", price = 0, gem = 120, fw = 54, fd = 18 },
	cfbed = { n = "籐のデイベッド", cat = "bed", price = 0, gem = 300, fw = 84, fd = 46, act = "lie" },
	cfshelf = { n = "カフェのかざりだな", cat = "store", price = 0, gem = 200, fw = 44, fd = 14 },
	cfcounter = { n = "コーヒーカウンター", cat = "elec", price = 0, gem = 250, fw = 62, fd = 18, act = "use", use = "コーヒーをいれる", said = "コーヒーをいれた", give = "coffee", fx = { puff = { 0.2, 0.04 } } },
	cflamp = { n = "籐のアーチライト", cat = "light", price = 0, gem = 80, fw = 36, fd = 14, act = "toggle", fx = { light = { 0.69, 0.27, 90 } } },
	cfplant = { n = "カフェのフィカス", cat = "plant", price = 0, gem = 60, fw = 38, fd = 14 },
	-- プレミアム（ダイヤ）：アーバンモダン
	ubsofa = { n = "アーバンのブークレソファ", cat = "seat", price = 0, gem = 250, fw = 80, fd = 24, act = "sit" },
	ubchair = { n = "ラウンジチェアとオットマン", cat = "seat", price = 0, gem = 200, fw = 74, fd = 20, act = "sit" },
	ubtable = { n = "ガラスのローテーブル", cat = "table", price = 0, gem = 120, fw = 60, fd = 18 },
	ubbed = { n = "アーバンのローベッド", cat = "bed", price = 0, gem = 300, fw = 104, fd = 50, act = "lie" },
	ubshelf = { n = "アイアンのオープンラック", cat = "store", price = 0, gem = 200, fw = 42, fd = 14 },
	ubtv = { n = "大きいテレビ", cat = "elec", price = 0, gem = 300, fw = 70, fd = 18, act = "toggle", fx = { screen = { 0.12, 0.03, 0.88, 0.53 } } },
	ublamp = { n = "まるいアーチライト", cat = "light", price = 0, gem = 80, fw = 40, fd = 14, act = "toggle", fx = { light = { 0.69, 0.1, 90 } } },
	ubplant = { n = "サンスベリア", cat = "plant", price = 0, gem = 60, fw = 30, fd = 14 },
	-- プレミアム（ダイヤ）：アーバンモダン2
	ubisland = { n = "キッチンアイランド", cat = "table", price = 0, gem = 250, fw = 74, fd = 22 },
	ubstool = { n = "バースツール", cat = "seat", price = 0, gem = 60, fw = 22, fd = 12, act = "sit" },
	ubdesk = { n = "ウォルナットのワークデスク", cat = "table", price = 0, gem = 200, fw = 68, fd = 20, act = "toggle", tl = { "ライトをつける", "ライトをけす" }, fx = { light = { 0.92, 0.12, 60 } } },
	ubpchair = { n = "メッシュのデスクチェア", cat = "seat", price = 0, gem = 150, fw = 32, fd = 14, act = "sit" },
	ubside = { n = "レコードのサイドボード", cat = "elec", price = 0, gem = 200, fw = 72, fd = 18, act = "toggle", tl = { "レコードをかける", "とめる" }, fx = { notes = { 0.4, 0.12 } } },
	ubflamp = { n = "グローブのフロアライト", cat = "light", price = 0, gem = 80, fw = 36, fd = 14, act = "toggle", fx = { light = { 0.75, 0.27, 90 } } },
	ubrug = { n = "ジオメトリックラグ", cat = "deco", price = 0, gem = 120, fw = 84, fd = 44, rug = true },
	ubcart = { n = "バーカート", cat = "deco", price = 0, gem = 150, fw = 42, fd = 16, act = "use", use = "のみものをとる", said = "ジュースをとった", give = "juice" },
	-- アーバンの家電（ダイヤ）
	ubfridge = { n = "ブラックの冷蔵庫", cat = "elec", price = 0, gem = 200, fw = 38, fd = 16, act = "use", use = "のみものをとる", said = "ジュースをとった", give = "juice", fx = { puff = { 0.5, 0.4, cold = true } } },
	ubrobo = { n = "ロボット掃除機", cat = "elec", price = 0, gem = 150, fw = 30, fd = 16, act = "toggle", tl = { "そうじする", "とめる" }, fx = { roam = true } },
	ubhumid = { n = "ミニマルな加湿器", cat = "elec", price = 0, gem = 100, fw = 24, fd = 12, act = "toggle", fx = { mist = { 0.5, 0.03 }, light = { 0.5, 0.45, 36 }, lightC = Color3.fromRGB(140, 200, 255) } },
	ubpc = { n = "ゲーミングPCデスク", cat = "elec", price = 0, gem = 300, fw = 74, fd = 20, act = "toggle", fx = { screen = { 0.14, 0.04, 0.66, 0.37 } } },
	ubmicro = { n = "電子レンジ", cat = "elec", price = 0, gem = 120, fw = 48, fd = 16, act = "use", use = "あたためる", said = "チン！あたたまった", fx = { puff = { 0.45, 0.12 } } },
	ubpure = { n = "空気清浄機", cat = "elec", price = 0, gem = 100, fw = 24, fd = 12, act = "toggle", fx = { light = { 0.5, 0.15, 40 }, lightC = Color3.fromRGB(150, 255, 170) } },
	ubwash = { n = "ドラム式洗濯機", cat = "elec", price = 0, gem = 200, fw = 38, fd = 16, act = "toggle", tl = { "せんたくする", "とめる" }, fx = { shake = true, bubbles = { 0.49, 0.55 } } },
	ubkettle = { n = "ケトルとトースター", cat = "elec", price = 0, gem = 120, fw = 52, fd = 16, act = "use", use = "コーヒーをいれる", said = "コーヒーをいれた", give = "coffee", fx = { puff = { 0.22, 0.02 } } },
	-- ゴシック（assets/raw/home/furn22.jpg・furn23.jpg）
	gtsofa = { n = "ゴシックのソファ", cat = "seat", price = 0, gem = 250, fw = 96, fd = 28, act = "sit" },
	gtthrone = { n = "玉座", cat = "seat", price = 0, gem = 200, fw = 46, fd = 22, act = "sit" },
	gttable = { n = "レースのまるテーブル", cat = "table", price = 0, gem = 100, fw = 48, fd = 20 },
	gtshelf = { n = "ゴシックの本だな", cat = "store", price = 0, gem = 200, fw = 52, fd = 18 },
	gtwardrobe = { n = "ゴシックのクローゼット", cat = "store", price = 0, gem = 200, fw = 60, fd = 18, act = "closet" },
	gtcandle = { n = "しょく台", cat = "light", price = 0, gem = 100, fw = 30, fd = 12, act = "toggle", fx = { light = { 0.5, 0.1, 90 } } },
	gtorgan = { n = "パイプオルガン", cat = "deco", price = 0, gem = 300, fw = 70, fd = 22, act = "piano" },
	gtvanity = { n = "ゴシックのドレッサー", cat = "store", price = 0, gem = 200, fw = 66, fd = 20, act = "closet" },
	gtbed = { n = "ゴシックの天がいベッド", cat = "bed", price = 0, gem = 300, fw = 114, fd = 52, act = "lie" },
	gtwindow = { n = "バラのステンドグラス", cat = "wall", price = 0, gem = 150, wall = true },
	gtportrait = { n = "なぞの貴族の肖像画", cat = "wall", price = 0, gem = 100, wall = true },
	gtsconce = { n = "しょく台のかべランプ", cat = "wall", price = 0, gem = 80, wall = true },
	gtclock = { n = "コウモリの時計", cat = "wall", price = 0, gem = 100, wall = true, act = "clock" },
	gtwreath = { n = "黒バラのリース", cat = "wall", price = 0, gem = 80, wall = true },
	-- ゴシック2（assets/raw/home/furn24.jpg）・棺おけ（furn25.jpg）
	gttv = { n = "ゴシックのテレビ", cat = "elec", price = 0, gem = 200, fw = 72, fd = 20, act = "toggle", fx = { screen = { 0.31, 0.19, 0.68, 0.52 } } },
	gtpc = { n = "ゴシックのパソコンデスク", cat = "elec", price = 0, gem = 200, fw = 70, fd = 24, act = "toggle", fx = { screen = { 0.32, 0.05, 0.8, 0.29 } } },
	gtcafe = { n = "ゴシックのカフェカウンター", cat = "elec", price = 0, gem = 250, fw = 74, fd = 20, act = "use", use = "コーヒーをいれる", said = "コーヒーをいれた", give = "coffee", fx = { puff = { 0.18, 0.03 } } },
	gtdead = { n = "かれた木のはち", cat = "plant", price = 0, gem = 60, fw = 34, fd = 14 },
	gtlowshelf = { n = "ゴシックのひくい本だな", cat = "store", price = 0, gem = 150, fw = 64, fd = 18 },
	gtfire = { n = "ゴシックのだんろ", cat = "light", price = 0, gem = 250, fw = 66, fd = 18, act = "toggle", fx = { light = { 0.5, 0.62, 130 }, lightC = Color3.fromRGB(170, 130, 255) } }, -- Home/gtfire_off＝消した絵（tools/cut_home.py で炎をぬいて作る）
	gtlamp = { n = "ゴシックのフロアランプ", cat = "light", price = 0, gem = 100, fw = 28, fd = 12, act = "toggle", fx = { light = { 0.5, 0.1, 90 }, lightC = Color3.fromRGB(255, 150, 130) } },
	gtrug = { n = "ゴシックのだ円ラグ", cat = "deco", price = 0, gem = 120, fw = 84, fd = 46, rug = true },
	gtcoffin = { n = "棺おけ", cat = "bed", price = 0, gem = 200, fw = 96, fd = 40, act = "lie", actN = "入る", coffin = true }, -- coffin＝入っている間はふたの開いた絵（Home/gtcoffin_off）
	-- おもしろ家具（assets/raw/home/furn15.jpg）
	skeleton = { n = "人体模型", cat = "fun", price = 6000, fw = 30, fd = 12, act = "use", use = "さわる", said = { "ガラガラガラッ！", "くずれちゃった…", "ホネッ！" }, fx = { crumble = true } }, -- さわると骨の山（Home/skeleton_off）になって、5秒で元にもどる
	toilet = { n = "トイレ", cat = "bath", price = 5000, fw = 30, fd = 16, act = "sit", lid = true }, -- lid＝ふたを開けてから座る（Home/toilet_off がふたの開いた絵）
	cauldron = { n = "魔女の大釜ぶろ", cat = "bath", price = 0, gem = 200, fw = 80, fd = 28, act = "bath" },
	shellbath = { n = "貝がらのバスタブ", cat = "bath", price = 0, gem = 200, fw = 88, fd = 28, act = "bath" },
	sbath = { n = "シンプルなバスタブ", cat = "bath", price = 8000, fw = 88, fd = 28, act = "bath" },
	-- ついたて（assets/raw/home/furn19.jpg・furn20.jpg）
	byobu = { n = "金びょうぶ", cat = "deco", price = 9000, fw = 56, fd = 8 },
	shoji = { n = "しょうじのついたて", cat = "deco", price = 4000, fw = 56, fd = 8 },
	wscreen = { n = "シックなついたて", cat = "deco", price = 4000, fw = 56, fd = 8 },
	pscreen = { n = "パステルのついたて", cat = "deco", price = 4000, fw = 56, fd = 8 },
	flscreen = { n = "お花のついたて", cat = "deco", price = 5000, fw = 56, fd = 8 },
	stscreen = { n = "ステンドグラスのついたて", cat = "deco", price = 0, gem = 150, fw = 56, fd = 8 },
	decoscreen = { n = "アールデコのついたて", cat = "deco", price = 0, gem = 120, fw = 56, fd = 8 },
	seascreen = { n = "海辺のついたて", cat = "deco", price = 5000, fw = 56, fd = 8 },
	bath = { n = "猫足のバスタブ", cat = "bath", price = 12000, fw = 90, fd = 28, act = "bath" },
	mimic = { n = "ミミック", cat = "fun", price = 8000, fw = 40, fd = 16, act = "use", use = "あける", said = { "ガブッ！", "かまれた！", "中はからっぽだった…" }, fx = { jolt = true } },
	maneki = { n = "まねきねこ", cat = "fun", price = 4000, fw = 28, fd = 12, act = "toggle", tl = { "手をふる", "とめる" }, fx = { sway = true } },
	gacha = { n = "ガチャガチャ", cat = "fun", price = 7000, fw = 30, fd = 14, act = "use", use = "まわす", said = { "中身は…ドングリ", "中身は…からっぽ", "中身は…「アタリ」と書いた紙", "中身は…小さいスライム（すぐ逃げた）", "中身は…ボタン1こ" }, fx = { jolt = true } },
	tanuki = { n = "たぬきの置物", cat = "fun", price = 5000, fw = 34, fd = 14, act = "use", use = "なでる", said = { "ポンポコ♪", "なんだかいいことがありそう" }, fx = { jolt = true } },
	armor = { n = "よろいの置物", cat = "fun", price = 9000, fw = 32, fd = 12, act = "use", use = "さわる", said = { "…ガシャン", "中にだれかいる…？", "目が光った気がする" }, fx = { jolt = true } },
	-- ぬいぐるみ：ラウンジのクレーンゲームの景品（お店では買えない）
	plush_slime = { n = "スライムのぬいぐるみ", cat = "plush", price = 0, crane = true, fw = 32, fd = 16 },
	plush_rabbit = { n = "ラビットのぬいぐるみ", cat = "plush", price = 0, crane = true, fw = 32, fd = 16 },
	plush_mush = { n = "マッシュのぬいぐるみ", cat = "plush", price = 0, crane = true, fw = 32, fd = 16 },
	plush_cat = { n = "キャットのぬいぐるみ", cat = "plush", price = 0, crane = true, fw = 32, fd = 16 },
	plush_owl = { n = "オウルのぬいぐるみ", cat = "plush", price = 0, crane = true, fw = 32, fd = 16 },
	plush_ghost = { n = "ゴーストのぬいぐるみ", cat = "plush", price = 0, crane = true, fw = 32, fd = 16 },
	plush_dragon = { n = "ドラゴンのぬいぐるみ", cat = "plush", price = 0, crane = true, fw = 32, fd = 16 },
	plush_white = { n = "白竜のぬいぐるみ", cat = "plush", price = 0, crane = true, fw = 32, fd = 16 },
}
-- テレビのチャンネル（画面のあるテレビ：tvboard・ubtv・pcdesk）。Roblox にアップロードした画像・動画の ID
-- { n = "名前", img = 画像（デカール）の ID } か { n = "名前", vid = 動画の ID }。0 番目はいつもの色の番組
M.TV_CH = {
	{ n = "ゲームの紹介動画", vid = 135474191494658 }, -- 動画（Video）。ゲームの「使ってよい」許可つき
}
-- 持ち物（しまってある家具）の並び：お店の家具＋ぬいぐるみ
M.CRANE_ORDER = { "plush_slime", "plush_rabbit", "plush_mush", "plush_cat", "plush_owl", "plush_ghost", "plush_dragon", "plush_white" }
M.ALL = table.clone(M.ORDER)
for _, k in M.CRANE_ORDER do
	table.insert(M.ALL, k)
end

-- 壁紙・床（Home/wall_<n>・Home/floor_<n>。tools/cut_home_tiles.py。部屋では 128×128 のタイル）。price＝コイン（0＝はじめから使える）
M.WALLS = {
	{ n = "クリーム", price = 0 },
	{ n = "ストライプ", price = 2000 },
	{ n = "水玉", price = 2000 },
	{ n = "木の板", price = 3000 },
	{ n = "れんが", price = 4000 },
	{ n = "夜空", price = 6000 },
	{ n = "ピンクのハート", price = 3000 },
	{ n = "ミントのギンガム", price = 3000 },
	{ n = "月と星", price = 4000 },
	{ n = "白い腰板", price = 5000, full = true },
	{ n = "リーフ", price = 3000 },
	{ n = "青空とくも", price = 4000 },
	-- ゴシック（assets/raw/home/walls3.jpg）
	{ n = "むらさきのダマスク", price = 6000 },
	{ n = "赤と黒のストライプ", price = 6000 },
	{ n = "古城の石かべ", price = 6000 },
	{ n = "黒レースとワイン色", price = 6000 },
	{ n = "コウモリと三日月", price = 6000 },
	{ n = "黒バラとイバラ", price = 6000 },
}
M.FLOORS = {
	{ n = "フローリング", price = 0 },
	{ n = "チェック", price = 2000 },
	{ n = "じゅうたん", price = 3000 },
	{ n = "石だたみ", price = 3000 },
	{ n = "たたみ", price = 4000 },
	{ n = "タイル", price = 4000 },
	{ n = "ヘリンボーン", price = 4000 },
	{ n = "大理石", price = 6000 },
	{ n = "ピンクのチェック", price = 3000 },
	{ n = "ふわふわじゅうたん", price = 4000 },
	{ n = "テラゾー", price = 5000 },
	{ n = "グレーの木の床", price = 4000 },
	-- ゴシック（assets/raw/home/floors3.jpg）
	{ n = "白と黒の大理石", price = 6000 },
	{ n = "黒たんの木の床", price = 6000 },
	{ n = "古城の石だたみ", price = 6000 },
	{ n = "赤と金のじゅうたん", price = 6000 },
	{ n = "黒とむらさきのタイル", price = 6000 },
	{ n = "ワイン色のバラのじゅうたん", price = 6000 },
}
-- 部屋の BGM（Audio の場面名。off＝なし）
M.BGMS = {
	{ k = "town", n = "街の曲" },
	{ k = "battle", n = "冒険の曲" },
	{ k = "xmas", n = "聖夜の曲" },
	{ k = "party1", n = "トランス1" },
	{ k = "party2", n = "トランス2" },
	{ k = "party3", n = "トランス3" },
	{ k = "off", n = "なし" },
}

-- 館（街の絵の右下。サーバーの TownMap と、クライアントの絵の場所が同じ）：足もとのまん中 x,y。ドアの前に立つと「入る」
M.MANSION = { x = 1590, y = 1000, z = 975, door = { 1568, 995 } } -- z＝重なりの基準（これより手前の人は館の前に出る）

function M.default()
	return { lv = 1, wall = 1, floor = 1, bgm = "town", it = {}, wi = {}, ownW = { ["1"] = true }, ownF = { ["1"] = true } }
end

-- 家具の表示の大きさ（絵の半分）。ok でなければ 40×40
function M.size(w: number, h: number): (number, number)
	return math.floor(w / 2 + 0.5), math.floor(h / 2 + 0.5)
end

-- 壁の家具の大きさ（当たり判定用。表示の大きさと同じ。絵の大きさを入れておく）
M.WSIZE = { poster = { 36, 40 }, clock = { 32, 32 }, window = { 54, 50 }, painting = { 52, 40 }, wshelf = { 50, 30 }, rmirror = { 32, 32 }, wreath = { 36, 39 }, garland = { 60, 20 }, cuckoo = { 30, 54 }, photo = { 36, 30 }, window2 = { 56, 57 }, cork = { 50, 36 }, wart = { 34, 43 }, bmirror = { 36, 36 }, wclock = { 30, 30 }, oshelf = { 52, 34 }, awindow = { 40, 64 }, frames3 = { 56, 24 }, ivy = { 40, 53 }, sconce = { 32, 27 }, gtwindow = { 44, 70 }, gtportrait = { 44, 52 }, gtsconce = { 40, 46 }, gtclock = { 52, 37 }, gtwreath = { 40, 44 } }

-- 床の家具 it = { k, x, y, f, on }（x,y＝場所の左上）が部屋の中で、ドアの前にかからず、ほかの家具と重ならないか
function M.fits(it, list, w: number, d: number, skip: number?): boolean
	local c = M.ITEMS[it[1]]
	if not c or c.wall then
		return false
	end
	local x, y = it[2], it[3]
	if x < 0 or y < 0 or x + c.fw > w or y + c.fd > d then
		return false
	end
	if c.rug then
		return true
	end
	-- ドアの前（手前のまん中）
	if x < w / 2 + M.DOOR / 2 and x + c.fw > w / 2 - M.DOOR / 2 and y + c.fd > d - M.DOOR_D then
		return false
	end
	for i, o in list do
		if i ~= skip then
			local oc = M.ITEMS[o[1]]
			if oc and not oc.wall and not oc.rug then
				if x < o[2] + oc.fw and x + c.fw > o[2] and y < o[3] + oc.fd and y + c.fd > o[3] then
					return false
				end
			end
		end
	end
	return true
end

-- 壁の家具のまん中を壁のマス（WCELL）にそろえて、壁の中に入るようにする
-- （大きさの半分がマスの倍数でない家具は、端でそろえると はみ出すので、内側のマスにする）
function M.wsnap(k: string, x: number, y: number, w: number): (number, number)
	local s = M.WSIZE[k]
	if not s then
		return x, y
	end
	local g = M.WCELL
	local x0, x1 = math.ceil(s[1] / 2 / g) * g, math.floor((w - s[1] / 2) / g) * g
	local y0, y1 = math.ceil(s[2] / 2 / g) * g, math.floor((M.WALL_H - s[2] / 2) / g) * g
	x = math.clamp(math.floor(x / g + 0.5) * g, x0, math.max(x0, x1))
	y = math.clamp(math.floor(y / g + 0.5) * g, y0, math.max(y0, y1))
	return x, y
end

-- 壁の家具 wi = { k, x, y }（x,y＝絵のまん中）
function M.wfits(it, list, w: number, skip: number?): boolean
	local s = M.WSIZE[it[1]]
	if not s then
		return false
	end
	local x, y = it[2], it[3]
	if x - s[1] / 2 < 0 or x + s[1] / 2 > w or y - s[2] / 2 < 0 or y + s[2] / 2 > M.WALL_H then
		return false
	end
	for i, o in list do
		local os_ = M.WSIZE[o[1]]
		if i ~= skip and os_ then
			if math.abs(x - o[2]) * 2 < s[1] + os_[1] and math.abs(y - o[3]) * 2 < s[2] + os_[2] then
				return false
			end
		end
	end
	return true
end

return M
