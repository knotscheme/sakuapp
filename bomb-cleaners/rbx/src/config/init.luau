--!strict
-- BOMB CLEANERS の設定値（すべて仮。あとから変える数値はここにまとめる）
local M = {}

-- 盤面
M.Board = {
	W = 15, -- 内側の横マス数（外壁込みは W+2）
	H = 13, -- 内側の縦マス数（外壁込みは H+2）
	TILE = 4, -- 1マスの大きさ（スタッド）
	BOX_RATE = 0.6, -- 空きマスに壊せる箱を置く割合
	-- 初期位置（内側の座標、1始まり）。左チーム3か所・右チーム3か所
	SPAWNS = {
		{ 1, 1 }, { 1, 7 }, { 1, 13 },
		{ 15, 1 }, { 15, 7 }, { 15, 13 },
	},
}

-- 基本ルール
M.Rule = {
	HP = 3,
	SPEED = 4, -- 毎秒のマス数
	MAX_BOMBS = 1, -- 同時に置ける爆弾
	FUSE = 2.5, -- 爆発までの秒数
	RED_AT = 0.5, -- 爆発の何秒前から赤くするか
	BLAST_LEN = 2, -- 爆風の長さ（中心から）
	BLAST_TIME = 0.5, -- 爆風の持続
	HIT_INVULN = 1.5, -- 被弾後の無敵
	RESPAWN_INVULN = 2, -- 再出現後の無敵
	CORNER = 0.6, -- 曲がり角の自動合わせ：となりの通路までこれ以内なら、そちらへよせて曲がる（マス単位）
}

-- 試合（3v3。足りない分はCPU）
M.Match = {
	TIME = 180, -- 試合時間（秒）
	READY = 3, -- 始まる前の READY の秒数
	RESULT = 7, -- 結果を見せる秒数（そのあと次の試合）
	LOBBY = 20, -- （使わない）
	LOBBY_MIN = 8, -- （使わない）
	START_CD = 10, -- チーム画面の全員が準備OKになってから始まるまでの秒数
	START_CD_SOLO = 5, -- ひとりのとき
	LOBBY_AUTO = 180, -- だれも始めなくても、この秒数たったら自動で始める
	FORCE_CD = 3, -- リーダーの強制スタートから始まるまでの秒数
	RESPAWN = 3, -- 気絶から再出現までの秒数
	TEAM_SIZE = 3,
	-- 夜明け：残り30秒から、外周から10秒ごとに1周ずつ壁になる（最大3周）
	DAWN_AT = 30,
	DAWN_EVERY = 10,
	DAWN_RINGS = 3,
	DAWN_DAMAGE = 1,
}

-- キャラ（性能差は設定値。同じチーム内は重複不可）
M.Characters = {
	-- grow*：Lv が1上がるごとに足す量。blastAt：この Lv から爆風さらに +1。cost：使わない（昔の雇う値段）。unlock：この編のこのステージをクリアすると仲間になる
	{ id = "minato", name = "ミナト", color = Color3.fromRGB(242, 118, 46), speed = 1.1, growSpeed = 0.02, cost = 0, trait = "足が速い" },
	{ id = "chloe", name = "クロエ", color = Color3.fromRGB(42, 79, 201), blast = 1, blastAt = 5, cost = 500, trait = "爆風が長い", unlock = { who = "minato", stage = "3-3", text = "ミナト編 3-3 をクリア" } },
	{ id = "rin", name = "リン", color = Color3.fromRGB(120, 200, 80), fuse = 2.2, growFuse = -0.05, cost = 800, trait = "爆発が早い", unlock = { who = "chloe", stage = "3-3", text = "クロエ編 3-3 をクリア" } },
	{ id = "serena", name = "セレナ", color = Color3.fromRGB(245, 225, 160), itemRate = 1.3, growItem = 0.05, cost = 1200, trait = "アイテムが出やすい", unlock = { who = "rin", stage = "3-3", text = "リン編 3-3 をクリア" } },
	-- コード限定（ストーリーの編はない）
	{ id = "hanachan", name = "はなちん", color = Color3.fromRGB(255, 150, 190), speed = 1.05, growSpeed = 0.01, itemRate = 1.1, growItem = 0.02, cost = 0, trait = "足とアイテムがちょっとずつ", noStory = true, unlock = { code = "HANACHAN", text = "コード「HANACHAN」を入力" } },
	{ id = "surao", name = "SURAO", color = Color3.fromRGB(110, 215, 195), blast = 1, blastAt = 8, fuse = 2.4, growFuse = -0.03, cost = 0, trait = "爆風と爆発がちょっとずつ", noStory = true, unlock = { code = "SURAO", text = "コード「SURAO」を入力" } },
	{ id = "nqserena", name = "クイーンセレナ", color = Color3.fromRGB(170, 110, 230), speed = 1.05, growSpeed = 0.01, blast = 1, blastAt = 7, itemRate = 1.15, growItem = 0.02, cost = 0, trait = "足・爆風・アイテムがちょっとずつ", noStory = true, unlock = { gacha = true, text = "ガチャで手に入る" } },
	{ id = "kaito", name = "カイト", color = Color3.fromRGB(60, 190, 190), speed = 1.12, growSpeed = 0.015, fuse = 2.4, growFuse = -0.02, cost = 0, trait = "足が速く、爆発もちょっと早い", noStory = true, unlock = { gacha = true, text = "ガチャで手に入る" } },
	{ id = "sanen", name = "SANEN", color = Color3.fromRGB(200, 225, 70), speed = 1.08, growSpeed = 0.01, fuse = 2.3, growFuse = -0.03, cost = 0, trait = "足と爆発がちょっとずつ", noStory = true, unlock = { code = "SANEN", text = "コード「SANEN」を入力" } },
}
M.PLAYER_CHAR = 1 -- 最初のキャラ

-- 育成（フェーズ6）
M.Progress = {
	MAX_LV = 9,
	UP_COST = { 100, 150, 200, 300, 400, 500, 650, 800 }, -- Lv1→2 … Lv8→9
	TIER_AT = { 1, 4, 7 }, -- この Lv から Tier1 / 2 / 3
	HP_PER_TIER = 1, -- Tier が上がるごとに最大HP +1
}

-- 強化ボード（キャラごとに中身がちがう）。まん中から、となりのマスへ「強化ポイント」で開けていく
-- 形（POS）は全員同じ：q,r は六角形の座標、ring 1〜3。ring ごとに必要なキャラ Lv とポイントがちがう
-- 中身（CH）はキャラごと：マス2〜25の効果の種類。小マス（1・2周目）と大マス（3周目）で量がちがう
-- 対戦（人どうし）では CAP までしか効かない（ストーリー・レイドは全部効く）
M.Upg = {
	START_PT = 3, -- はじめから持っているポイント（キャラごと）
	PT_WIN = 2, PT_LOSE = 1, PT_DRAW = 1, -- 対戦のあと（使ったキャラに入る）
	PT_STORY = 2, PT_STORY_FIRST = 3, -- ストーリーをクリア（はじめては多め）
	RING = { { cost = 1, lv = 1 }, { cost = 2, lv = 4 }, { cost = 4, lv = 7 } },
	SP_COST = 5,
	-- 効果：n 名前、ic アイコン、s 小マスの量、b 大マスの量、fmt 説明
	KIND = {
		spd = { n = "速さ", ic = "biSpd", s = 0.02, b = 0.04, fmt = "移動 +%d%%", pct = true },
		fuse = { n = "導火線", ic = "biFuse", s = 0.04, b = 0.1, fmt = "導火線 -%.2f秒" },
		gauge = { n = "奥義", ic = "biGauge", s = 0.08, b = 0.15, fmt = "奥義ゲージのたまり +%d%%", pct = true },
		item = { n = "アイテム時間", ic = "biItem", s = 1.5, b = 3, fmt = "アイテムの時間 +%.1f秒" },
		irate = { n = "アイテム運", ic = "biItem", s = 0.1, b = 0.25, fmt = "アイテムが出やすい +%d%%", pct = true },
		inv = { n = "無敵", ic = "biInv", s = 0.3, b = 0.6, fmt = "やられた後の無敵 +%.1f秒" },
		blast = { n = "爆風", ic = "biBlast", s = 1, b = 1, fmt = "爆風 +%d" },
		bomb = { n = "ボム", ic = "biBomb", s = 1, b = 1, fmt = "置けるボム +%d" },
		hp = { n = "HP", ic = "biHp", s = 1, b = 1, fmt = "最大HP +%d（ストーリー・レイド）" },
		gstart = { n = "スタート奥義", ic = "biGstart", s = 30, b = 30, fmt = "奥義ゲージ %d%% から始まる" },
	},
	CAP = { spd = 0.06, fuse = 0.12, gauge = 0.16, item = 3, irate = 0.2, inv = 0.6, blast = 1, bomb = 1, hp = 0, gstart = 30 },
	POS = {
		{ 0, 0, 0 },
		{ 1, 0, 1 }, { 1, -1, 1 }, { 0, -1, 1 }, { -1, 0, 1 }, { -1, 1, 1 }, { 0, 1, 1 },
		{ 2, 0, 2 }, { 2, -1, 2 }, { 2, -2, 2 }, { 1, -2, 2 }, { 0, -2, 2 }, { -1, -1, 2 },
		{ -2, 0, 2 }, { -2, 1, 2 }, { -2, 2, 2 }, { -1, 2, 2 }, { 0, 2, 2 }, { 1, 1, 2 },
		{ 3, 0, 3 }, { 3, -3, 3 }, { 0, -3, 3 }, { -3, 0, 3 }, { -3, 3, 3 }, { 0, 3, 3 },
	},
	-- マス2〜25（1周目6・2周目12・3周目6）。"sp" はそのキャラの「とくべつ」
	CH = {
		minato = { "spd", "spd", "fuse", "gauge", "inv", "item", "spd", "spd", "fuse", "gauge", "gstart", "item", "inv", "inv", "spd", "fuse", "spd", "gauge", "bomb", "blast", "o1", "sp", "hp", "o2" },
		chloe = { "gauge", "fuse", "gauge", "inv", "spd", "item", "fuse", "gauge", "fuse", "gauge", "gstart", "item", "inv", "inv", "spd", "fuse", "spd", "gauge", "blast", "bomb", "o1", "sp", "hp", "o2" },
		rin = { "fuse", "fuse", "gauge", "item", "inv", "spd", "fuse", "fuse", "fuse", "gauge", "gstart", "item", "inv", "inv", "spd", "fuse", "spd", "gauge", "bomb", "blast", "o1", "sp", "hp", "o2" },
		hanachan = { "item", "irate", "gauge", "item", "inv", "spd", "irate", "item", "fuse", "gauge", "gstart", "irate", "inv", "item", "spd", "fuse", "spd", "irate", "irate", "bomb", "o1", "sp", "hp", "o2" },
		surao = { "gauge", "gauge", "fuse", "item", "inv", "spd", "gauge", "fuse", "fuse", "gauge", "gstart", "item", "inv", "inv", "spd", "gauge", "spd", "gauge", "blast", "bomb", "o1", "sp", "hp", "o2" },
		sanen = { "spd", "gauge", "fuse", "gauge", "inv", "spd", "spd", "spd", "fuse", "gauge", "gstart", "item", "inv", "inv", "spd", "fuse", "spd", "gauge", "spd", "bomb", "o1", "sp", "hp", "o2" },
		kaito = { "spd", "fuse", "gauge", "spd", "inv", "irate", "spd", "fuse", "gauge", "spd", "gstart", "item", "inv", "fuse", "spd", "gauge", "spd", "fuse", "blast", "bomb", "o1", "sp", "hp", "o2" },
		nqserena = { "gauge", "spd", "irate", "item", "inv", "fuse", "gauge", "spd", "fuse", "gauge", "gstart", "irate", "inv", "item", "spd", "fuse", "spd", "gauge", "blast", "bomb", "o1", "sp", "hp", "o2" },
		serena = { "irate", "gauge", "irate", "item", "inv", "spd", "irate", "irate", "fuse", "gauge", "gstart", "item", "inv", "gauge", "spd", "fuse", "spd", "irate", "irate", "bomb", "o1", "sp", "hp", "o2" },
	},
	-- 奥義を強くするマス（o1・o2）。対戦では先に開けた方だけ効く
	OUGI_COST = 5,
	OU = {
		minato = { o1 = { n = "ロングダッシュ", ic = "bcDash", desc = "スターダッシュの距離が5→7マス" }, o2 = { n = "ダッシュガード", ic = "biInv", desc = "突進したあと1秒無敵" } },
		chloe = { o1 = { n = "ダブル十字", ic = "bcBlastL", desc = "蒼の十字が2回当たる（2ダメージ）" }, o2 = { n = "ワイド十字", ic = "biBlast", desc = "十字の幅が3マスになる" } },
		rin = { o1 = { n = "メカボム増量", ic = "biBomb", desc = "メカボムが6→9個" }, o2 = { n = "早爆メカ", ic = "bcTimer", desc = "メカボムの爆発が1秒→0.6秒" } },
		hanachan = { o1 = { n = "おみやげダッシュ", ic = "bcGift", desc = "ヒョウの通り道にアイテムが落ちる（3個まで）" }, o2 = { n = "ワイドヒョウ", ic = "biSpd", desc = "ヒョウの幅が3→5マス" } },
		surao = { o1 = { n = "ビッグバン", ic = "bcFire", desc = "ファイアシュートの爆発が3×3→5×5" }, o2 = { n = "スルーパス", ic = "bcDash", desc = "ボールが敵を2人までつらぬく" } },
		kaito = { o1 = { n = "ワイド爆発", ic = "bcKaBox", desc = "ボックスの爆発が2マス→3マス" }, o2 = { n = "まとめて配達", ic = "bcKaWheel", desc = "置くボックスが3個→5個" } },
		nqserena = { o1 = { n = "ロイヤルクラウン", ic = "bcNqCrown", desc = "王冠が落ちる所が1マス→3×3" }, o2 = { n = "クイックドロップ", ic = "bcNqMoon", desc = "王冠が落ちるまで1秒→0.6秒" } },
		serena = { o1 = { n = "グランドフィナーレ", ic = "bcFinale", desc = "ゴールデンフィナーレの範囲が5×5→7×7" }, o2 = { n = "ゴールドシールド", ic = "bcShield", desc = "フィナーレのあと2秒無敵" } },
		sanen = { o1 = { n = "うさぎの往復", ic = "bcEars", desc = "うさぎが走って戻ってくる（戻りでもう1ダメージ）" }, o2 = { n = "ワイドうさぎ", ic = "bcPaw", desc = "うさぎの幅が3→5マス" } },
	},
	-- キャラらしいアイコン（その種類のマスだけ差しかえ）
	ICON = {
		minato = { spd = "bcDash" },
		chloe = { blast = "bcBlastL" },
		rin = { fuse = "bcTimer" },
		hanachan = { item = "bcGift", irate = "bcGift" },
		surao = { gauge = "bcFire" },
		sanen = { spd = "bcEars" },
		serena = { irate = "bcClover" },
		nqserena = { gauge = "bcNqRose" },
		kaito = { spd = "bcKaScarf" },
	},
	-- キャラごとの「とくべつ」マス
	SP = {
		minato = { id = "respawn", n = "ふっかつダッシュ", ic = "bcRespawn", desc = "復活したあとの無敵が1.5秒のびる" },
		chloe = { id = "pierce", n = "つらぬく爆風", ic = "bcPierce", desc = "爆風が箱を1つつらぬく" },
		rin = { id = "quick", n = "超はや導火線", ic = "bcQuick", desc = "導火線がさらに0.2秒みじかい" },
		hanachan = { id = "itemGauge", n = "おはなパワー", ic = "bcFlower", desc = "アイテムを拾うと奥義ゲージ +15" },
		surao = { id = "boxGauge", n = "ゴールハンター", ic = "bcGoal", desc = "箱を壊したときの奥義ゲージが2倍" },
		kaito = { id = "bombDash", n = "夜のはや足", ic = "bcKaShoe", desc = "ボムを置くと1.5秒、移動 +30%" },
		nqserena = { id = "royalGuard", n = "ロイヤルガード", ic = "bcNqGuard", desc = "試合ごとに最初の1回だけダメージを受けない" },
		serena = { id = "luckyBox", n = "ラッキーボックス", ic = "bcLucky", desc = "箱からアイテムが出る確率が1.5倍" },
		sanen = { id = "ougiDash", n = "うさぎの足", ic = "bcPaw", desc = "奥義のあと4秒、移動 +30%" },
	},
}

-- コイン（いいね・お気に入りには報酬をつけない）
M.Coins = {
	WIN = 100,
	DRAW = 60,
	LOSE = 40,
	KO = 10, -- 撃破1回
	TREASURE_RATE = 0.3, -- 自分が壊した箱からお宝が出る確率
	TREASURE = { { kind = "coin", n = 1, w = 60 }, { kind = "gold", n = 5, w = 30 }, { kind = "diamond", n = 10, w = 10 } },
}

-- CPU（ふつう：爆弾から逃げる・箱を壊す・近くの敵をねらう）
M.Cpu = {
	THINK = 0.15, -- 考える間かく（秒）
	REACT = 0.2, -- 気づくまでの遅れ（秒）
	PICKUP_RANGE = 6, -- これ以内のマス数ならアイテム・ソウルを取りに行く
	SAFE_MARGIN = 0.35, -- 逃げるときの余ゆう（秒）
	SPECIAL_MIN = 1, -- 必殺技は範囲に敵がこれ以上いたら使う
}

-- スキルゲージ（最大100。満タンで必殺技、使うと0）
M.Gauge = {
	MAX = 100,
	BOX = 8, -- 箱を壊す
	SOUL = 35, -- ソウルを拾う
	PER_SEC = 1, -- 時間経過（毎秒）
	HIT = 10, -- 敵に当てる
	HURT = 5, -- 被弾する
}

-- 必殺技「スターバースト」：自分を中心に半径2マス（5×5）の敵に1ダメージ
M.Special = {
	NAME = "スターバースト",
	RADIUS = 2,
	DAMAGE = 1,
}
-- ストーリー（フェーズ7）。敵を全員気絶させたらクリア（敵は再出現しない）。自分が気絶・時間切れで失敗
M.Enemies = {
	thug = { name = "同業者", hp = 1, speed = 0.9, blast = 0, react = 0.45 },
	guard = { name = "警備員", hp = 2, speed = 1.0, blast = 0, react = 0.35 },
	broker = { name = "謎の仲介人", hp = 4, speed = 1.1, blast = 1, react = 0.25 },
	punk = { name = "ゲーセン不良", hp = 2, speed = 1.15, blast = 0, react = 0.3 },
	collector = { name = "取り立て屋", hp = 3, speed = 0.95, blast = 1, react = 0.28 },
	promoter = { name = "地下の興行主", hp = 6, speed = 1.1, blast = 1, react = 0.2 },
	dockman = { name = "倉庫番", hp = 3, speed = 1.0, blast = 1, react = 0.28 },
	courier = { name = "運び屋", hp = 3, speed = 1.2, blast = 1, react = 0.24 },
	harborboss = { name = "港の顔役", hp = 8, speed = 1.1, blast = 2, react = 0.18 },
	bellhop = { name = "見張りのベルボーイ", hp = 3, speed = 1.25, blast = 1, react = 0.24 },
	concierge = { name = "コンシェルジュ", hp = 4, speed = 1.05, blast = 2, react = 0.22 },
	madam = { name = "ホテルの女主人", hp = 10, speed = 1.15, blast = 2, react = 0.16 },
	researcher = { name = "白衣の研究員", hp = 4, speed = 1.15, blast = 2, react = 0.22 },
	secchief = { name = "セキュリティ主任", hp = 5, speed = 1.2, blast = 2, react = 0.2 },
	director = { name = "施設の所長", hp = 12, speed = 1.15, blast = 3, react = 0.15 },
	footman = { name = "洋館の使用人", hp = 4, speed = 1.2, blast = 2, react = 0.2 },
	keykeeper = { name = "金庫番", hp = 6, speed = 1.05, blast = 3, react = 0.18 },
	patriarch = { name = "財閥の当主", hp = 14, speed = 1.15, blast = 3, react = 0.14 },
	crew = { name = "ヘリポートの誘導員", hp = 5, speed = 1.25, blast = 2, react = 0.18 },
	rightarm = { name = "当主の右腕", hp = 7, speed = 1.2, blast = 3, react = 0.16 },
	lastboss = { name = "財閥の当主", hp = 18, speed = 1.2, blast = 3, react = 0.12 },
}
-- ストーリーのやさしさ調整（敵の強さにかける）
M.StoryEase = {
	-- 子どもでもクリアできるくらいに
	HP = 0.3, -- 敵の体力（切り上げ・最低1）
	SPEED = 0.35, -- 敵の歩く速さ（もとの約1/3）
	BLAST = 1, -- 敵の火力をこれだけ下げる（0未満にはしない）
	REACT = 1.2, -- 敵の考える遅れを足す（秒）。ボムを置くのもゆっくりに
	PLAYER_HP = 4, -- ストーリー・レイドでは、自分たちのハートをこれだけ増やす
	INVULN = 3, -- ストーリーで当たったあとの無敵（秒）
	TIME = 1.5, -- 制限時間をこれだけ長くする（星3の「半分以内」は元の時間で数える）
	NO_SELF = true, -- ストーリーでは自分のボムに当たらない
	NO_ENEMY_OUGI = true, -- ストーリーの敵は奥義を使わない
}
-- スキン（ストーリーなどで手に入る着がえ）。spr：絵の名前の頭（<spr>_f_idle1 など）、act_<spr> がアクション絵
M.Skins = {
	{ id = "kimono", char = "minato", name = "姉御の着物", spr = "minatokimono", unlock = { who = "minato", stage = "7-3", text = "ミナト編 7-3 をクリア" } },
	{ id = "goth", char = "chloe", name = "ゴスロリドレス", spr = "chloegoth", unlock = { who = "chloe", stage = "7-3", text = "クロエ編 7-3 をクリア" } },
	{ id = "china", char = "rin", name = "チャイナドレス", spr = "rinchina", unlock = { who = "rin", stage = "7-3", text = "リン編 7-3 をクリア" } },
	{ id = "thief", char = "serena", name = "怪盗スタイル", spr = "serenathief", unlock = { who = "serena", stage = "7-3", text = "セレナ編 7-3 をクリア" } },
}
-- 章（ch）ごとの名前・見た目（theme：箱・壁・床の絵）
M.Chapters = {
	{ name = "ネオンの路地裏" },
	{ name = "地下ゲームセンター" },
	{ name = "港の倉庫街" },
	{ name = "高級ホテル" },
	{ name = "サーバー施設" },
	{ name = "旧財閥の洋館" },
	{ name = "湾岸ブリッジ・ヘリポート" },
}
-- ストーリーの難しさ：敵の数（ステージの enemies の前から）と、クリアのコイン倍率
M.StoryDiff = {
	{ name = "ノーマル", n = 1, coin = 1 },
	{ name = "ハード", n = 2, coin = 1.5 },
	{ name = "ベリーハード", n = 3, coin = 2 },
}
M.Story = {
	{ id = "1-1", ch = 1, title = "第1章 ネオンの路地裏", sub = "潜入・下働き排除", enemies = { "thug", "thug", "thug" }, time = 180, dawn = false, coins = 300, again = 60 },
	{ id = "1-2", ch = 1, title = "第1章 ネオンの路地裏", sub = "黒服の乱入", enemies = { "guard", "guard", "thug" }, time = 180, dawn = false, coins = 400, again = 80 },
	{ id = "1-3", ch = 1, title = "第1章 ネオンの路地裏", sub = "章ボス・謎の仲介人", enemies = { "broker", "guard", "guard" }, time = 150, dawn = true, coins = 600, again = 120, boss = "broker" },
	{ id = "2-1", ch = 2, title = "第2章 地下ゲームセンター", sub = "地下への階段", enemies = { "punk", "punk", "thug" }, time = 180, dawn = false, coins = 700, again = 140 },
	{ id = "2-2", ch = 2, title = "第2章 地下ゲームセンター", sub = "取り立て屋の縄張り", enemies = { "collector", "punk", "punk" }, time = 180, dawn = false, coins = 850, again = 170 },
	{ id = "2-3", ch = 2, title = "第2章 地下ゲームセンター", sub = "章ボス・地下の興行主", enemies = { "promoter", "collector", "punk" }, time = 150, dawn = true, coins = 1100, again = 220, boss = "promoter" },
	{ id = "3-1", ch = 3, title = "第3章 港の倉庫街", sub = "コンテナの迷路", enemies = { "dockman", "dockman", "punk" }, time = 180, dawn = false, coins = 1300, again = 260 },
	{ id = "3-2", ch = 3, title = "第3章 港の倉庫街", sub = "運び屋を追え", enemies = { "courier", "dockman", "collector" }, time = 180, dawn = false, coins = 1500, again = 300 },
	{ id = "3-3", ch = 3, title = "第3章 港の倉庫街", sub = "章ボス・港の顔役", enemies = { "harborboss", "courier", "dockman" }, time = 150, dawn = true, coins = 1900, again = 380, boss = "harborboss" },
	{ id = "4-1", ch = 4, title = "第4章 高級ホテル", sub = "きらびやかなロビー", enemies = { "bellhop", "bellhop", "dockman" }, time = 180, dawn = false, coins = 2100, again = 420 },
	{ id = "4-2", ch = 4, title = "第4章 高級ホテル", sub = "会員専用フロア", enemies = { "concierge", "bellhop", "courier" }, time = 180, dawn = false, coins = 2400, again = 480 },
	{ id = "4-3", ch = 4, title = "第4章 高級ホテル", sub = "章ボス・ホテルの女主人", enemies = { "madam", "concierge", "bellhop" }, time = 150, dawn = true, coins = 3000, again = 600, boss = "madam" },
	{ id = "5-1", ch = 5, title = "第5章 サーバー施設", sub = "冷たい機械の森", enemies = { "researcher", "researcher", "bellhop" }, time = 180, dawn = false, coins = 3300, again = 660 },
	{ id = "5-2", ch = 5, title = "第5章 サーバー施設", sub = "封鎖された区画", enemies = { "secchief", "researcher", "concierge" }, time = 180, dawn = false, coins = 3700, again = 740 },
	{ id = "5-3", ch = 5, title = "第5章 サーバー施設", sub = "章ボス・施設の所長", enemies = { "director", "secchief", "researcher" }, time = 150, dawn = true, coins = 4500, again = 900, boss = "director" },
	{ id = "6-1", ch = 6, title = "第6章 旧財閥の洋館", sub = "月明かりの大広間", enemies = { "footman", "footman", "researcher" }, time = 180, dawn = false, coins = 5000, again = 1000 },
	{ id = "6-2", ch = 6, title = "第6章 旧財閥の洋館", sub = "金庫番の鍵束", enemies = { "keykeeper", "footman", "secchief" }, time = 180, dawn = false, coins = 5600, again = 1120 },
	{ id = "6-3", ch = 6, title = "第6章 旧財閥の洋館", sub = "章ボス・財閥の当主", enemies = { "patriarch", "keykeeper", "footman" }, time = 150, dawn = true, coins = 6500, again = 1300, boss = "patriarch" },
	{ id = "7-1", ch = 7, title = "第7章 湾岸ブリッジ・ヘリポート", sub = "夜明け前の滑走", enemies = { "crew", "crew", "footman" }, time = 180, dawn = false, coins = 7000, again = 1400 },
	{ id = "7-2", ch = 7, title = "第7章 湾岸ブリッジ・ヘリポート", sub = "当主の右腕", enemies = { "rightarm", "crew", "keykeeper" }, time = 180, dawn = false, coins = 8000, again = 1600 },
	{ id = "7-3", ch = 7, title = "第7章 湾岸ブリッジ・ヘリポート", sub = "最終決戦・財閥の当主", enemies = { "lastboss", "rightarm", "crew" }, time = 150, dawn = true, coins = 10000, again = 2000, boss = "lastboss" },
}
M.StoryScore = { BASE = 1000, HP = 200, SEC = 5 } -- スコア＝基本＋残りHP×200＋残り秒×5

-- 必殺技の種類（Tier の条件を満たしたらアジトでコインを払って解放。試合前に1つ選ぶ）
M.Specials = {
	{ id = "burst", name = "スターバースト", tier = 1, cost = 0, desc = "まわり5×5の敵に1ダメージ" },
	{ id = "line", name = "ブレイクライン", tier = 2, cost = 600, desc = "向いている方へ一直線（7マス）の敵に1ダメージ", LEN = 7 },
	{ id = "rain", name = "スターレイン", tier = 3, cost = 1500, desc = "盤面の敵全員に1ダメージ" },
}

-- キャラ専用の奥義（ゲージ満タンで使う。キャラごとに効果がちがう）
M.Ougi = {
	minato = { name = "スターダッシュ", desc = "向いている方へ最大5マス突進。通り道の敵に1ダメージ", LEN = 5, color = Color3.fromRGB(255, 96, 64) },
	chloe = { name = "蒼の十字", desc = "上下左右、盤面の端まで届く十字の光。当たった敵に1ダメージ", color = Color3.fromRGB(80, 150, 255) },
	rin = { name = "メカボム・カーニバル", desc = "敵の近くにメカボムを6個ばらまく。1秒後に十字に爆発", N = 6, DELAY = 1.0, color = Color3.fromRGB(130, 230, 90) },
	hanachan = { name = "ピンクヒョウ・ダッシュ", desc = "向いている方へピンクのヒョウが盤面の端まで走る。幅3マスの敵に1ダメージ", color = Color3.fromRGB(255, 120, 180) },
	nqserena = { name = "ミッドナイト・クラウン", desc = "敵全員の足元に王冠の影。1秒後に王冠が落ちて、そこにいる敵に1ダメージ", DELAY = 1.0, color = Color3.fromRGB(190, 120, 255) },
	kaito = { name = "ナイトデリバリー", desc = "向いている方へ自転車で走りぬけ、配達ボックスを3個置く。1秒後に十字に爆発して敵に1ダメージ", DELAY = 1.0, N = 3, LEN = 2, color = Color3.fromRGB(70, 210, 210) },
	sanen = { name = "ラビット・ダッシュ", desc = "向いている方へうさぎが盤面の端まで走る。幅3マスの敵に1ダメージ", color = Color3.fromRGB(190, 230, 80) },
	surao = { name = "ファイアシュート", desc = "向いている方へ燃えるボールをける。壁か敵に当たると3×3で爆発して1ダメージ", color = Color3.fromRGB(255, 140, 40) },
	serena = { name = "ゴールデンフィナーレ", desc = "まわり5×5の敵に1ダメージ。範囲の箱はこわれてアイテムが必ず出る", R = 2, color = Color3.fromRGB(255, 214, 90) },
}
M.OUGI_WAIT = 0.8 -- 奥義：カットインのあと発動するまでの秒数

-- ストーリーの星（★1 クリア / ★2 ノーダメージ / ★3 制限時間の半分以内）と、キャラごとの星の報酬
M.StoryStars = {
	REWARDS = { { n = 3, coins = 200 }, { n = 6, coins = 400 }, { n = 9, coins = 800 }, { n = 12, coins = 1000 }, { n = 15, coins = 1400 }, { n = 18, coins = 2000 }, { n = 21, coins = 2400 }, { n = 24, coins = 3000 }, { n = 27, coins = 4000 }, { n = 30, coins = 4500 }, { n = 33, coins = 5500 }, { n = 36, coins = 7000 }, { n = 39, coins = 7500 }, { n = 42, coins = 9000 }, { n = 45, coins = 11000 }, { n = 48, coins = 12000 }, { n = 51, coins = 14000 }, { n = 54, coins = 17000 }, { n = 57, coins = 18000 }, { n = 60, coins = 21000 }, { n = 63, coins = 25000 } },
}

-- 実績（ずっと数える。達成したらホームの「実績」で受け取る）
M.Achievements = {
	{ id = "box100", key = "box", n = 100, coins = 300, dia = 30, name = "箱を100個こわす" },
	{ id = "box1000", key = "box", n = 1000, coins = 1500, dia = 150, name = "箱を1000個こわす" },
	{ id = "ko50", key = "ko", n = 50, coins = 500, dia = 50, name = "50人撃破する" },
	{ id = "ko300", key = "ko", n = 300, coins = 2000, dia = 200, name = "300人撃破する" },
	{ id = "ougi20", key = "ougi", n = 20, coins = 300, dia = 30, name = "奥義を20回使う" },
	{ id = "ougiko10", key = "ougiko", n = 10, coins = 500, dia = 50, name = "奥義で10人撃破する" },
	{ id = "win10", key = "win", n = 10, coins = 400, dia = 40, name = "対戦で10回勝つ" },
	{ id = "win100", key = "win", n = 100, coins = 3000, dia = 300, name = "対戦で100回勝つ" },
	{ id = "play50", key = "play", n = 50, coins = 500, dia = 50, name = "対戦を50回遊ぶ" },
	{ id = "star9", key = "stars", n = 9, coins = 500, dia = 50, name = "ストーリーの星を9個集める" },
	{ id = "star36", key = "stars", n = 36, coins = 2000, dia = 200, name = "ストーリーの星を36個集める" },
	{ id = "hire4", key = "hire", n = 4, coins = 1000, dia = 100, name = "4人全員を仲間にする" },
}

-- ショップ（Robux）。id＝Creator Hub で作った番号（0 のあいだは「準備中」）、rb＝値段（表示用）
-- 買えるのはコインだけ（Lv の上限は同じなので、ずっと強くなりつづけることはない）
M.Shop = {
	PACKS = { -- 開発者製品
		{ id = 0, coins = 1000, bonus = 0, rb = 49, name = "コイン 小" },
		{ id = 0, coins = 3000, bonus = 300, rb = 129, name = "コイン 中" },
		{ id = 0, coins = 7500, bonus = 1500, rb = 299, name = "コイン 大" },
	},
	STARTER = { id = 0, coins = 4000, rb = 99, name = "スターターパック", desc = "1回だけ買える。4000コイン（コイン中より約3割お得）" },
	VIP = { id = 0, rb = 249, name = "VIP パス", desc = "対戦・ストーリーの報酬コイン1.5倍（お宝は別）、ログインボーナス2倍、名前の横に VIP" },
	VIP_MUL = 1.5,
	-- ダイヤ（ガチャ用）。有料ランダムアイテムが使えない地域では、買う・ダイヤで引くを止める
	DIA_PACKS = {
		{ id = 0, dia = 300, bonus = 0, rb = 80, name = "ダイヤ 小" },
		{ id = 0, dia = 1000, bonus = 100, rb = 240, name = "ダイヤ 中" },
		{ id = 0, dia = 3000, bonus = 600, rb = 700, name = "ダイヤ 大" },
	},
}

-- 協力レイド：みんなで章ボスを倒してコインをかせぐ（最大3人。足りない分は CPU の味方）
M.Coop = {
	MAX = 3, -- 1チームの人数
	QUEUE_WAIT = 20, -- 募集の待ち時間（秒）。3人そろうか、これをすぎたら出発
	JOIN_WAIT = 15, -- レイド用サーバーで仲間を待つ最大の時間（秒）
	TIME = 240, -- 制限時間（秒）
	HP_MUL = 2.5, -- ボスの体力（ストーリーの何倍か）
	HP_PER_PLAYER = 0.5, -- 人が1人ふえるごとにボスの体力をこれだけ増やす
	REINF_EVERY = 20, -- 手下の増援（秒）
	REINF_MAX = 3, -- 手下は同時にこれまで
	KO_COINS = 30, -- 敵を1体倒すごとのコイン
	FAIL_RATE = 0.2, -- 失敗でも、ボスに与えたダメージの割合に応じて報酬のこれだけ
	Raids = {
		{ id = "r1", ch = 1, boss = "broker", mobs = { "guard", "thug" }, coins = 400 }, -- 第1章はだれでも,
		{ id = "r2", ch = 2, boss = "promoter", mobs = { "collector", "punk" }, coins = 650, need = "2-3" },
		{ id = "r3", ch = 3, boss = "harborboss", mobs = { "courier", "dockman" }, coins = 900, need = "3-3" },
		{ id = "r4", ch = 4, boss = "madam", mobs = { "concierge", "bellhop" }, coins = 1150, need = "4-3" },
		{ id = "r5", ch = 5, boss = "director", mobs = { "secchief", "researcher" }, coins = 1400, need = "5-3" },
		{ id = "r6", ch = 6, boss = "patriarch", mobs = { "keykeeper", "footman" }, coins = 1700, need = "6-3" },
		{ id = "r7", ch = 7, boss = "lastboss", mobs = { "rightarm", "crew" }, coins = 2000, need = "7-3" },
	},
}

-- ボムの着せかえ（ショップでコインで買う。見た目と爆風の色・飛び散る粒が変わる。強さは同じ）
-- ガチャ（コインで引く。確率は画面に出す）
-- w：重み（合計100 = %）。soon：絵が届くまで出ない（その分はコインへ）
-- kind：char（キャラ。持っていたら強化ポイント DUP_PT）/ bomb（ボム。持っていたら DUP_COINS）/ coins / bpt（使っているキャラに強化ポイント）
M.Gacha = {
	NAME = "ナイトクイーン・ガチャ",
	-- ダイヤかチケットで引く（コインでは引けない）
	DIA1 = 300,
	DIA10 = 3000,
	TK1 = 1,
	TK10 = 10,
	TEN_RARE = 2, -- 10回引くと、このレア度以上が1つは出る
	FREE_DAILY = true, -- 1日1回、無料で1回引ける（ピックアップ）
	HIST = 50, -- 引いた記録をこの数まで残す
	-- ステップアップ（ダイヤで10回ずつ。5まで行くと1にもどる）
	STEP = {
		{ cost = 1500, minRare = 2, note = "10回が半額！　レア以上1つ確定" },
		{ cost = 3000, minRare = 3, note = "スーパーレア以上1つ確定" },
		{ cost = 3000, jpMul = 2, note = "大当たりの確率2倍！" },
		{ cost = 1500, minRare = 2, note = "10回が半額！　レア以上1つ確定" },
		{ cost = 3000, minRare = 4, note = "大当たり（クイーンセレナ）確定！" },
	},
	PITY = 100, -- この回数で大当たり確定（大当たりが出たら0から）
	DUP_PT = 10,
	DUP_COINS = 500,
	POOL = {
		{ id = "nqserena", kind = "char", rare = 4, w = 1, name = "クイーンセレナ" },
		{ id = "kaito", kind = "char", rare = 3, w = 3, name = "カイト" },
		{ id = "crown", kind = "bomb", rare = 2, w = 7, name = "クラウンボム" },
		{ id = "parcel", kind = "bomb", rare = 2, w = 7, name = "小包ボム" },
		{ id = "mirror", kind = "bomb", rare = 2, w = 6, name = "ミラーボールボム" },
		{ id = "bpt", kind = "bpt", rare = 1, w = 20, n = 1, name = "強化ポイント +1" },
		{ id = "c500", kind = "coins", rare = 1, w = 16, n = 500, name = "500コイン" },
		{ id = "c300", kind = "coins", rare = 1, w = 20, n = 300, name = "300コイン" },
		{ id = "c200", kind = "coins", rare = 1, w = 20, n = 200, name = "200コイン" },
	},
	SOON_TO = "c300", -- まだ出ないものの確率はここへ足す
	RARE = { { n = "ふつう", c = Color3.fromRGB(170, 180, 210) }, { n = "レア", c = Color3.fromRGB(90, 200, 255) }, { n = "スーパーレア", c = Color3.fromRGB(255, 210, 30) }, { n = "大当たり", c = Color3.fromRGB(200, 120, 255) } },
	-- メダル（1回で1枚）で交換
	MEDAL_EX = {
		{ id = "nqserena", cost = 150 },
		{ id = "kaito", cost = 80 },
		{ id = "crown", cost = 30 },
		{ id = "parcel", cost = 30 },
		{ id = "mirror", cost = 30 },
	},
}

M.BombSkins = {
	{ id = "panda", name = "パンダボム", price = 3000 },
	{ id = "sakura", name = "さくらボム", price = 3000 },
	{ id = "melon", name = "スイカボム", price = 3000 },
	{ id = "ice", name = "こおりボム", price = 5000 },
	{ id = "cyber", name = "サイバーボム", price = 5000 },
	{ id = "gold", name = "ゴールドボム", price = 8000 },
	{ id = "hana", name = "はなちんボム", price = 0, code = "HANACHAN" },
	{ id = "soccer", name = "サッカーボム", price = 0, code = "SURAO" },
	{ id = "parcel", name = "小包ボム", price = 0, gacha = true },
	{ id = "crown", name = "クラウンボム", price = 0, gacha = true },
	{ id = "mirror", name = "ミラーボールボム", price = 0, gacha = true },
}

-- プレゼントコード（大文字で書く。1人1回）。coins：コイン、char：仲間になるキャラ、bomb：ボムの着せかえ
M.Codes = {
	START = { coins = 1000 },
	HANACHAN = { char = "hanachan", bomb = "hana" },
	SURAO = { char = "surao", bomb = "soccer" },
	SANEN = { char = "sanen" },
}

-- 試合中の文字スタンプ
M.Stamps = { "ナイス！", "ありがとう！", "ごめん！", "いくよ！", "たすけて！", "おつかれさま！", "ドンマイ！", "やったー！" } -- 絵は stamp1〜8

-- 対戦ルール（試合ごとに順番に変わる）
M.Rules = {
	{ id = "normal", name = "ノーマル", desc = "3分間で撃破数が多いチームの勝ち" },
	{ id = "first5", name = "5撃破先取", desc = "先に5撃破したチームの勝ち", KO = 5 },
	{ id = "onehit", name = "一撃ルール", desc = "全員HP1。1回当たるとダウン", hp = 1 },
}

-- ソウル（画面上の名前）
M.Soul = {
	NAME = "ソウル",
	EVERY = 20, -- 何秒ごとに出るか
	WARN = 2, -- 何秒前に影で予告するか
	MAX = 2, -- 盤面に最大いくつ
}

-- 箱の再出現（人・爆弾・アイテムの上と、人の隣には出さない）
M.BoxRespawn = {
	EVERY = 20,
	COUNT = 4, -- 1回に最大いくつ
}

-- 時限アイテム（箱1個あたりの出現率。倒されたら解除）
-- 同じアイテムをまた拾うと、時間が足される（最大 ITEM_MAX_TIME 秒）。stack まで効果も重なる
M.Items = {
	fire = { name = "火力アップ", rate = 0.08, time = 10, add = 2, addStk = 1, stack = 3 }, -- 爆風 +2マス（重ねるごとに +1）
	speed = { name = "スピードアップ", rate = 0.08, time = 8, mul = 1.3, mulStk = 0.1, stack = 3 }, -- 移動 1.3倍（重ねるごとに +0.1）
	bomb = { name = "ボム数アップ", rate = 0.08, add = 1, max = 5 }, -- 同時に置ける爆弾 +1（試合中ずっと・気絶で戻る。最大+5）
	glove = { name = "手ぶくろ", rate = 0.04, time = 10, dist = 3 }, -- ボムボタンで足元か前のボムを3マス先へ投げる
	kick = { name = "キック", rate = 0.04, time = 20 }, -- ボムに向かって歩くとけって転がす
	star = { name = "スター", rate = 0.02, time = 10, dist = 5 }, -- 大きいボムを5マス先へ投げる。5×5で爆発
}
M.ITEM_ORDER = { "fire", "speed", "bomb", "glove", "kick", "star" }
M.ITEM_MAX_TIME = 30
-- 箱がひとつもないとき、ときどき床にアイテムが落ちる
M.ItemRain = { EVERY = 6, CHANCE = 0.35 }
M.ITEM_BLINK = 3 -- 切れる何秒前からアイコンを点滅

-- サーバーでの移動の検証
M.Net = {
	SEND_HZ = 20, -- クライアントが位置を送る回数（毎秒）
	SLACK = 1.35, -- 速さの許容倍率（通信のゆらぎ分）
	SLACK_ADD = 0.25, -- 1回あたりの許容マス（通信のゆらぎ分）
}

-- カメラ（斜め上からの固定）
M.Camera = {
	PITCH = 58, -- 見下ろす角度（度）
	FOV = 30,
	MARGIN = 1.0, -- 盤面のまわりの余白（倍率）
	HUD_TOP = 0.1, -- 画面上部のHUD分（割合）
}

-- 仮パーツの色（素材ができたら Assets で差しかえ）
M.Colors = {
	FloorA = Color3.fromRGB(58, 46, 92),
	FloorB = Color3.fromRGB(66, 53, 104),
	Wall = Color3.fromRGB(27, 31, 59),
	Hard = Color3.fromRGB(120, 116, 140),
	Box = Color3.fromRGB(176, 118, 62),
	Bomb = Color3.fromRGB(30, 30, 40),
	BombRed = Color3.fromRGB(232, 48, 58),
	Blast = Color3.fromRGB(245, 185, 66),
	BlastCore = Color3.fromRGB(255, 241, 201),
	Minato = Color3.fromRGB(242, 118, 46),
	RingRed = Color3.fromRGB(232, 48, 58),
	RingBlue = Color3.fromRGB(53, 214, 232),
	Dawn = Color3.fromRGB(150, 110, 140), -- 夜明けで閉じる壁
	Soul = Color3.fromRGB(150, 230, 255),
	SoulShadow = Color3.fromRGB(20, 18, 40),
	ItemFire = Color3.fromRGB(242, 118, 46),
	ItemSpeed = Color3.fromRGB(42, 79, 201),
	ItemBomb = Color3.fromRGB(40, 40, 60),
	Burst = Color3.fromRGB(255, 79, 154),
	Gauge = Color3.fromRGB(255, 79, 154),
	GaugeFull = Color3.fromRGB(245, 185, 66),
}

-- 画像ID（素材をアップロードしたらここに入れる。0 のあいだは仮パーツ）
M.Assets = {
	CharacterSheet = 0,
	Floor = 0,
	HardBlock = 0,
	SoftBlock = 0,
	BombSheet = 0,
	BlastSheet = 0,
}

-- デイリーミッション（日本時間の0時に更新）とログインボーナス（7日でひとまわり）
M.Daily = {
	-- 日ごとにこの中から4つ（同じ種類は1日1つ）。key は数えるもの
	POOL = {
		{ id = "play3", key = "play", name = "対戦を3回あそぶ", n = 3, coins = 100 },
		{ id = "play5", key = "play", name = "対戦を5回あそぶ", n = 5, coins = 180 },
		{ id = "box30", key = "box", name = "箱を30個こわす", n = 30, coins = 80 },
		{ id = "box60", key = "box", name = "箱を60個こわす", n = 60, coins = 150 },
		{ id = "ko5", key = "ko", name = "相手を5回気絶させる", n = 5, coins = 100 },
		{ id = "ko10", key = "ko", name = "相手を10回気絶させる", n = 10, coins = 180 },
		{ id = "story1", key = "story", name = "ストーリーを1回クリア", n = 1, coins = 120 },
		{ id = "win2", key = "win", name = "対戦で2回勝つ", n = 2, coins = 150 },
		{ id = "ougi3", key = "ougi", name = "奥義を3回使う", n = 3, coins = 100 },
		{ id = "ougiko1", key = "ougiko", name = "奥義で1人撃破する", n = 1, coins = 120 },
	},
	COUNT = 4,
	LOGIN = { 50, 60, 80, 100, 120, 150, 300 },
	LOGIN_DIA = { 10, 10, 20, 20, 30, 30, 100 }, -- ログインボーナスのダイヤ
	LOGIN_TK = { 0, 0, 0, 0, 0, 0, 1 }, -- ログインボーナスのガチャチケット（7日目）
	ALL_TK = 1, -- その日のミッションを全部クリアするとガチャチケット
	TZ = 9 * 3600, -- 日本時間
}

-- その日のミッション（日の番号から決まる。サーバーと画面で同じになる）
function M.Daily.missions(day: number): { any }
	local rng = Random.new(day * 7919 + 13)
	local idx = {}
	for i = 1, #M.Daily.POOL do
		idx[i] = i
	end
	for i = #idx, 2, -1 do
		local j = rng:NextInteger(1, i)
		idx[i], idx[j] = idx[j], idx[i]
	end
	local out, used = {}, {}
	for _, i in idx do
		local m = M.Daily.POOL[i]
		if not used[m.key] then
			used[m.key] = true
			table.insert(out, m)
			if #out >= M.Daily.COUNT then
				break
			end
		end
	end
	return out
end

-- お知らせ（新しい順）
M.News = {
	{ date = "12/16", title = "ストーリーを「みんなで」遊べるように", body = "ストーリー画面の「みんなで」を押すと、同じステージを遊ぶ仲間を20秒募集します（最大3人）。募集中のストーリーは画面の下に出るので、タップで参加できます。人数が多いと敵が少し強くなります。まだ進んでいないステージに参加してクリアした場合は、コインだけもらえます（記録と★は付きません）。" },
	{ date = "12/16", title = "新モード「協力レイド」", body = "ホームの「協力レイド」から、最大3人でストーリーの章ボスに挑めます。足りない分は CPU が味方になります。ボスをたおすと討伐コイン、敵を1体たおすごとにもコインがもらえます。第1章のレイドはだれでも参加できます。第2章からは、ストーリーでその章のボス（X-3）をクリアすると参加できます。" },
	{ date = "12/16", title = "ショップ オープン！ボムの着せかえ", body = "ホームの「ショップ」で、コインを使ってボムの着せかえが買えます。パンダ・さくら・スイカ・こおり・サイバー・ゴールドの6種類。爆風の色や、飛び散るエフェクトも変わります（強さは同じ）。" },
	{ date = "12/16", title = "セレナのスキン「怪盗スタイル」", body = "セレナ編の最終章 7-3 をクリアすると、セレナのスキン「怪盗スタイル」が手に入ります。これで4人全員のスキンがそろいました。キャラ画面の「着がえ」で切りかえられます。" },
	{ date = "12/16", title = "リンのスキン「チャイナドレス」", body = "リン編の最終章 7-3 をクリアすると、リンのスキン「チャイナドレス」が手に入ります。キャラ画面の「着がえ」で切りかえられます。" },
	{ date = "12/16", title = "クロエのスキン「ゴスロリドレス」", body = "クロエ編の最終章 7-3 をクリアすると、クロエのスキン「ゴスロリドレス」が手に入ります。キャラ画面の「着がえ」で切りかえられます。" },
	{ date = "12/16", title = "ミナトのスキン「姉御の着物」", body = "ミナト編の最終章 7-3 をクリアすると、ミナトのスキン「姉御の着物」が手に入ります。キャラ画面の「着がえ」で切りかえられます。" },
	{ date = "12/16", title = "最終章「湾岸ブリッジ・ヘリポート」", body = "6-3 をクリアすると最終章が遊べます。4人それぞれの物語の結末を見届けてください。仲間の開放は各編の 3-3 クリアに変わりました。" },
	{ date = "12/16", title = "ストーリー第6章「旧財閥の洋館」", body = "5-3 をクリアすると第6章が遊べます。すべての始まりの屋敷で、黒幕と向き合います。" },
	{ date = "12/16", title = "ストーリー第5章「サーバー施設」", body = "4-3 をクリアすると第5章が遊べます。冷たい機械の森で、それぞれの過去の記録に近づきます。" },
	{ date = "12/16", title = "ストーリー第4章「高級ホテル」", body = "3-3 をクリアすると第4章が遊べます。きらびやかな最上階で、物語の黒幕に近づきます。" },
	{ date = "12/16", title = "ストーリー第3章「港の倉庫街」", body = "2-3 をクリアすると第3章が遊べます。港のコンテナの間で、4人それぞれの物語が大きく動きます。" },
	{ date = "12/16", title = "仲間はストーリーで開放", body = "仲間はコインで雇うのではなく、ストーリーのクリアで仲間になるようになりました。ミナト編 3-3 でクロエ、クロエ編 3-3 でリン、リン編 3-3 でセレナが仲間になります。もう雇った仲間はそのままです。" },
	{ date = "12/16", title = "ストーリー第2章「地下ゲームセンター」", body = "第1章の 1-3 をクリアすると第2章が遊べます。4人それぞれの物語のつづきです。ストーリー画面の左右の矢印で章を切りかえられます。" },
	{ date = "12/16", title = "キャラ専用の奥義・ランキングなど", body = "4人それぞれの奥義を追加しました。ほかに週間ランキング、実績、ストーリーの星、文字スタンプ、日替わりのデイリーミッション、試合ごとに変わるルールが入りました。" },
	{ date = "12/16", title = "クロエ・リン・セレナのストーリー公開", body = "第1章「ネオンの路地裏」を、クロエ・リン・セレナでも遊べるようになりました。ストーリー画面の上でキャラを選んでください。" },
	{ date = "12/16", title = "デイリーミッションとログインボーナス", body = "毎日のミッションをクリアするとコインがもらえます。ログインボーナスは7日でひとまわりです。" },
	{ date = "12/16", title = "BOMB CLEANERS 公開", body = "夜の街のお片付け、はじめました。3対3の対戦とストーリーを楽しんでください。" },
}


-- リーダーランク（遊ぶと経験値。上がるとコイン）
M.Rank = {
	MATCH = 30, -- 対戦を最後まで遊ぶ
	WIN = 20, -- 勝ったら追加
	KO = 5, -- 1撃破ごと
	STORY_CLEAR = 50,
	STORY_FAIL = 10,
	NEED_BASE = 100, -- ランク1→2 に必要な経験値
	NEED_STEP = 50, -- ランクが1上がるごとに必要量がこれだけ増える
	REWARD = 50, -- ランクアップのコイン ×新しいランク
	DIA = 20, -- ランクアップのダイヤ
	MAX = 99,
}

return M
