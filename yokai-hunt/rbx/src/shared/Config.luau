--!strict
-- 調整する数字はここに集める。長さは m、時間は秒（動きの中の時刻）
local C = {}
C.M = 3.2 -- 1m = 3.2 stud
C.entry = { x = 0, y = -24 } -- 主人公が現れる所（鳥居の手前）
C.bossHome = { x = 0, y = 7 }
C.path = {
	-- 倒れた時に戻る所
	start = { 0, -160 }, trace = { 0, -136 }, glade = { 0, -111 }, fork = { 0, -111 }, yard = { 0, -78 }, hut = { -16, -62 }, out = { -17, -62 }, rain = { 0, -71 }, axe = { 0, -71 }, wind = { 3.5, -54 }, name = { 12, -43 }, last = { 10, -39 },
	waves = {
		glade = { { "katashiro", "katashiro", "katashiro" }, { "katashiro", "katashiro", "katashiro", "katashiro" } },
		yard = { { "gaki", "gaki", "gaki" }, { "gaki", "gaki", "gaki", "gaki" } },
		rain = { { "karakasa", "karakasa" }, { "karakasa", "gaki", "karakasa" } },
		wind = { { "kamaitachi" } },
	},
	-- 先へ進めない所。その段階の間、霧が道をふさぐ。ax の向きに lim を越えられない（from より奥にいる時だけ効く）
	gates = {
		{ x = 0, y = -118.7, yaw = 0, on = { trace = true }, ax = "y+", lim = -119.5 },
		{ x = 6, y = -50.6, yaw = -29, on = { yard = true, hut = true, out = true, rain = true, axe = true }, ax = "y+", lim = -51 },
		{ x = -13.4, y = -62, yaw = 90, on = { yard = true, rain = true }, ax = "x-", lim = -12.4 },
		{ x = 3.4, y = -35, yaw = 60, on = { wind = true, name = true }, ax = "x-", lim = 4.6, from = -46 },
	},
	forks = 3, calm = 40, door = { 0, -33 },
}
C.gate = -14.5 -- ここを越えたら戦い開始
C.radius = 16.0

C.player = {
	hp = 100, drinks = 4, heal = 60, lives = 3,
	parry = 0.38, parryTouch = 0.48, parryLate = 0.7, grace = 0.15, -- 見切り：合図が出てから当たるまでの秒数。合図の間に押せば必ず成功。触れた後も grace 秒は間に合う
	dodgeFrom = 0.0, dodgeTo = 0.42, dodgeDist = 4.2, dodgeSec = 0.32,
	run = 6.6, drawn = 4.3, brisk = 3.1, walk = 2.0, -- m/s。run: 駆ける（息を使う）、brisk: ふだんの早歩き
	safe = 1.4, -- 打たれた後の無敵
}
C.dash = { hold = 0.2, sec = 7, back = 4.5, wait = 0.5, again = 0.3, dodge = 0.2 } -- 「避」を押し続けて駆け出すまで、息の続く秒数、満ちるまでの秒数、休み始めるまで、切れた後にまた駆けられる量、一回避けるのに使う量
-- 奥義の気：斬る・見切る・避ける・打たれると溜まり、満ちると奥義を放てる。奥義のあと、そのまま無双が続く
-- 人の持ち味。speed: 太刀の速さ、hand: 一太刀の重さ（奥義には掛けない）。掛け合わせて、どちらも同じくらいの強さにする。数字はここだけ
C.hito = {
	nanashi = { speed = 1, hand = 1, line = "一撃が重い" },
	yoko = { speed = 1.12, hand = 0.9, line = "太刀が速い。一撃は軽い" },
} :: { [string]: { speed: number, hand: number, line: string } }
C.musou = { need = 100, sec = 10, dmg = 1.35, speed = 1.3, guard = 0.4, parry = 14, dodge = 7, hurt = 0.35 }
-- 奥義。at: 押してから各太刀が当たるまでの秒数。最後の一つが止めの一撃
C.ougi = { reach = 9, of = {
	mumei = { name = "百夜断ち", at = { 0.32, 0.46, 0.60, 0.74, 0.88, 1.02, 1.16, 1.30, 2.02 }, dmg = 48, last = 330, free = 2.75 },
	shiranagashi = { name = "千枚流し", at = { 0.30, 0.39, 0.48, 0.57, 0.66, 0.75, 0.84, 0.93, 1.02, 1.11, 1.20, 1.95 }, dmg = 30, last = 384, free = 2.7 },
	uemura = { name = "喰い尽くし", at = { 0.35, 0.55, 0.75, 0.95, 1.15, 1.35, 2.05 }, dmg = 60, last = 354, free = 2.8, heal = 40 },
	honeshigure = { name = "骨の雨", at = { 0.55, 0.66, 0.77, 0.88, 0.99, 1.10, 1.21, 1.32, 1.43, 2.15 }, dmg = 42, last = 336, free = 2.95 },
	tsujikaze = { name = "薬忘れ", at = { 0.35, 0.65, 0.95, 1.85, 1.90, 1.95, 2.00, 2.05, 2.15 }, dmg = 49, last = 322, free = 2.8 },
	yakusoku = { name = "遠い約束", at = { 0.55, 1.25, 2.25 }, dmg = 140, last = 360, free = 3.1 },
	nureba = { name = "百羽鴉", at = { 0.30, 0.37, 0.44, 0.51, 0.58, 0.65, 0.72, 0.79, 0.86, 0.93, 1.00, 1.07, 1.14, 1.95 }, dmg = 28, last = 350, free = 2.75 },
	yamaoroshi = { name = "山崩し", at = { 0.50, 0.60, 0.70, 1.15, 1.25, 1.35, 2.25 }, dmg = 52, last = 402, free = 3.1 },
	mizukagami = { name = "鏡割り", at = { 0.35, 0.55, 0.75, 0.95, 1.15, 1.35, 2.10 }, dmg = 58, last = 366, free = 2.9 },
	yonaki = { name = "八つ脚", at = { 0.50, 0.60, 0.70, 0.80, 0.90, 1.00, 1.10, 1.20, 2.10 }, dmg = 44, last = 362, free = 2.9 },
	hataori = { name = "織り仕舞い", at = { 0.30, 0.42, 0.54, 0.66, 0.78, 0.90, 1.02, 1.14, 1.26, 1.38, 2.35 }, dmg = 36, last = 372, free = 3.1 },
	kyubi = { name = "千年狐", at = { 0.32, 0.48, 0.64, 0.80, 1.20, 1.30, 1.40, 1.50, 2.80 }, dmg = 46, last = 372, free = 3.8, wide = 1.6 },
	pc = { name = "機神降臨", at = { 0.34, 0.52, 0.70, 0.88, 1.06, 1.24, 1.42, 3.10 }, dmg = 51, last = 378, free = 4.4, wide = 1.3, turn = { 0.75, 0.34 }, lift = 2.4, early = 1.5 },
	hyoka = { name = "椿落とし", at = { 0.32, 0.50, 0.68, 0.86, 1.04, 1.22, 1.40, 2.55 }, dmg = 51, last = 374, free = 3.5, wide = 1.3 },
	yuibi = { name = "三十一の灯", at = { 0.32, 0.50, 0.68, 0.86, 1.04, 1.22, 1.40, 2.75 }, dmg = 50, last = 372, free = 3.8, wide = 1.55, heal = 40 },
	wadachi = { name = "朧月夜行", at = { 0.38, 0.58, 0.78, 0.98, 1.18, 1.38, 2.75 }, dmg = 59, last = 380, free = 3.7, wide = 1.5 },
	yatsuka = { name = "八握脛", at = { 0.44, 0.68, 0.92, 1.16, 1.40, 2.45 }, dmg = 66, last = 372, free = 3.5, wide = 1.5 },
	kaeribi = { name = "入り船", at = { 0.40, 0.60, 0.80, 1.00, 1.20, 1.40, 2.70 }, dmg = 61, last = 384, free = 3.7, wide = 1.55 },
	kumoi = { name = "雲裂き", at = { 0.42, 0.64, 0.86, 1.08, 1.30, 1.52, 2.75 }, dmg = 62, last = 388, free = 3.8, wide = 1.55 },
	yugane = { name = "居残り", at = { 0.40, 0.60, 0.80, 1.00, 1.20, 1.40, 2.75 }, dmg = 61, last = 386, free = 3.9, wide = 1.6 },
	jusanya = { name = "月の十三段", at = { 0.38, 0.57, 0.76, 0.95, 1.14, 1.33, 2.70 }, dmg = 62, last = 392, free = 3.8, wide = 1.6 },
	-- 伝説の四振り。god: 止めの前に、宿る神を見せる分だけ延ばした秒（手合わせでは引く）
	kaminari = { name = "八重鳴り", at = { 0.36, 0.52, 0.68, 0.84, 1.00, 1.16, 1.32, 1.48, 4.40 }, god = 1.6, dmg = 54, last = 416, free = 6.0, wide = 1.65 },
	naraku = { name = "骨楼", at = { 0.50, 0.76, 1.02, 1.28, 1.54, 4.50 }, god = 1.6, dmg = 88, last = 430, free = 6.1, wide = 1.7 },
	namidaame = { name = "時止めの雨", at = { 0.36, 0.49, 0.62, 0.75, 0.88, 1.01, 1.14, 1.27, 1.40, 4.35 }, god = 1.6, dmg = 48, last = 410, free = 6.0, wide = 1.6 },
	ieji = { name = "百灯の帰り道", at = { 0.40, 0.58, 0.76, 0.94, 1.12, 1.30, 1.48, 4.40 }, god = 1.6, dmg = 62, last = 418, free = 6.0, wide = 1.7, heal = 40 },
	meigen = { name = "五つの弦", at = { 0.38, 0.57, 0.76, 0.95, 1.14, 1.33, 2.70 }, dmg = 60, last = 396, free = 3.8, wide = 1.6 },
	muen = { name = "骨塚", at = { 0.42, 0.62, 0.82, 1.02, 1.22, 1.42, 2.60 }, dmg = 60, last = 384, free = 3.6, wide = 1.55 },
	shirasawari = { name = "開かずの間", at = { 0.46, 0.60, 0.74, 0.88, 1.02, 1.16, 1.30, 2.70 }, dmg = 52, last = 372, free = 3.7, wide = 1.5 },
	guren = { name = "業火の拳", at = { 0.40, 0.62, 0.84, 1.06, 1.28, 1.50, 2.80 }, dmg = 60, last = 384, free = 4.0, wide = 1.55 },
	mukaebi = { name = "送り火", at = { 0.38, 0.58, 0.78, 0.98, 1.18, 1.38, 2.75 }, dmg = 60, last = 384, free = 4.0, wide = 1.6 },
	hatsuhi = { name = "初日の出", at = { 0.34, 0.54, 0.86, 1.10, 1.30, 1.62, 2.75 }, dmg = 60, last = 378, free = 4.9, wide = 1.35, turn = { 1.25, 0.24 }, lift = 2.4 }, -- wide: 大狐が収まるまで、カメラを引く。turn: 回り込む角（始め→止め）。陽を正面に捉える。lift: 止めの後に見上げる高さ
} }
-- 刀の技。mei: 鳴弦 { 重なる音の上限, 放つ時の一つごとの傷, 届き(m), 音一つで増す割合, 拍が合う始まりと終わり（次を振れるようになってからの秒） } / jusan: 十三夜 { 数え切る数, 月の輪の傷, 届き(m), 溜め斬りで進む数 } / pile: 同じ相手を斬り続けた時に増す割合と、重なる上限 / gale: 見切った時の突風 { 傷, 届き(m) } / shadow: かわした時の水の影 { 傷, 斬り返すまでの秒 } / venom: 毒が弾けるまでの太刀数と傷 / weave: 掛かる糸の上限と、締めた時の一本ごとの傷 / fires: 狐火が飛ぶまでの数と傷、見切った時に灯る数 / dawn: 刃にこもる熱の上限、放つ時の一つごとの傷、光の届き(m) / sanju: 走る獣の一つごとの傷、届き(m)、三つ揃った時の雷の傷、雷の落ちる秒 / tsubaki: 咲いていられる数、ひとりでに砕けるまでの秒、その傷、溜め斬りで砕いた時の一つごとの傷、砕ける広さ(m)
-- shin: 伝説の四振り { こもる力の上限, 放つ時の一つごとの傷, 届き(m), 当たるまでの秒 }
C.arts = { shin = { 8, 34, 9, 0.36 }, mei = { 8, 30, 7.5, 0.07, 0.07, 0.38 }, pile = { 0.04, 8 }, gale = { 45, 5.5 }, shadow = { 85, 0.42 }, venom = { 8, 160 }, weave = { 10, 26 }, fires = { 9, 170, 3 }, dawn = { 8, 30, 10 }, meguri = { 8, 26, 7.5 }, geko = { 8, 9, 7.5, 0.18, 0.24 }, jusan = { 13, 300, 9.5, 3 }, kitsunebi = { 8, 7, 0, 38, 2.6, 0 }, sanju = { 24, 9, 75, 0.40 }, tsubaki = { 8, 1.1, 10, 25, 2.6 }, tomoru = { 8, 7, 0, 33, 2.6, 1.2 }, wadachi = { 8, 7, 0, 36, 2.6, 0 }, jiware = { 8, 7, 0, 35, 2.6, 0 }, onibi = { 8, 7, 0, 38, 2.6, 0 }, kage = { 8, 7, 0, 36, 2.6, 0 }, yakedo = { 8, 7, 0, 38, 2.6, 0 }, bug = { 10, 26, 3.4 } }
-- 無双の間の、刀ごとの性質。gale: 締めの太刀の竜巻, shadow: 締めの太刀を水の影が繰り返す, venom: 毒の回る速さ。hand: 一緒に戦う妖怪の一撃 { 傷, 届き(m), 太刀を出してから当たるまでの秒 }。heal: 斬るたびに戻る体力, rain: 遅れて降る骨の割合, wind: 太刀ごとの風の刃, quake: 締めの太刀の地割れ
C.musou.of = {
	mumei = { name = "無明", sec = 10, dmg = 1.2, speed = 1.3, hand = { 16, 3.6, 0.34 } },
	shiranagashi = { name = "雛流し", sec = 10, dmg = 1.05, speed = 1.55, hand = { 13, 4.5, 0.30 } },
	uemura = { name = "餓え", sec = 10, dmg = 1.15, speed = 1.25, heal = 2, hand = { 18, 4.8, 0.34 } },
	honeshigure = { name = "本降り", sec = 10, dmg = 1.2, speed = 1.15, rain = 0.4 },
	tsujikaze = { name = "三番風", sec = 10, dmg = 1.15, speed = 1.4, wind = 18 },
	yakusoku = { name = "鬼の腕", sec = 10, dmg = 1.35, speed = 1.1, quake = 60, hand = { 48, 6, 0.40 } },
	nureba = { name = "夜鴉", sec = 10, dmg = 1.05, speed = 1.5, hand = { 14, 4.6, 0.32 } },
	yamaoroshi = { name = "大颪", sec = 10, dmg = 1.25, speed = 1.15, gale = 46, hand = { 28, 6, 0.40 } },
	mizukagami = { name = "淵遊び", sec = 10, dmg = 1.15, speed = 1.35, shadow = 44, hand = { 16, 4.6, 0.34 } },
	yonaki = { name = "子守唄", sec = 10, dmg = 1.15, speed = 1.3, venom = 2, hand = { 24, 5, 0.38 } },
	hataori = { name = "糸繰り芝居", sec = 10, dmg = 1.1, speed = 1.4, weave = 2, hand = { 17, 5, 0.34 } },
	kyubi = { name = "狐の嫁入り", sec = 10, dmg = 1.2, speed = 1.35, fires = 2, hand = { 22, 5, 0.38 } },
	pc = { name = "全機起動", sec = 10, dmg = 1.2, speed = 1.35, bug = 2, hand = { 22, 5, 0.38 } },
	hyoka = { name = "雪の座敷", sec = 10, dmg = 1.15, speed = 1.35, tsubaki = 2, hand = { 20, 5, 0.38 } },
	yuibi = { name = "里灯り", sec = 10, dmg = 1.15, speed = 1.35, tsubaki = 2, heal = 1, hand = { 20, 5, 0.38 } },
	wadachi = { name = "送り車", sec = 10, dmg = 1.2, speed = 1.3, tsubaki = 2, hand = { 22, 5, 0.38 } },
	yatsuka = { name = "土籠り", sec = 10, dmg = 1.25, speed = 1.2, tsubaki = 2, hand = { 25, 5, 0.38 } },
	kaeribi = { name = "夜通し", sec = 10, dmg = 1.2, speed = 1.3, dawn = 2, hand = { 24, 5, 0.38 } },
	kumoi = { name = "黒雲", sec = 10, dmg = 1.2, speed = 1.3, hand = { 25, 5, 0.38 } },
	yugane = { name = "点呼", sec = 10, dmg = 1.2, speed = 1.3, dawn = 2, hand = { 24, 5, 0.38 } },
	jusanya = { name = "段数え", sec = 10, dmg = 1.2, speed = 1.3, dawn = 2, hand = { 25, 5, 0.38 } },
	kaminari = { name = "雷鼓", sec = 10, dmg = 1.3, speed = 1.35, dawn = 2 },
	naraku = { name = "底鳴り", sec = 10, dmg = 1.4, speed = 1.2, dawn = 2, quake = 60 },
	namidaame = { name = "花時雨", sec = 10, dmg = 1.25, speed = 1.45, dawn = 2, heal = 1 },
	ieji = { name = "送り灯", sec = 10, dmg = 1.3, speed = 1.3, dawn = 2, heal = 1 },
	meigen = { name = "夜鳴き", sec = 10, dmg = 1.2, speed = 1.3, dawn = 2, hand = { 25, 5, 0.38 } },
	muen = { name = "野辺送り", sec = 10, dmg = 1.25, speed = 1.2, tsubaki = 2, hand = { 26, 5, 0.38 } },
	shirasawari = { name = "影障子", sec = 10, dmg = 1.15, speed = 1.4, tsubaki = 2, hand = { 20, 5, 0.38 } },
	guren = { name = "焦熱", sec = 10, dmg = 1.25, speed = 1.3, tsubaki = 2, hand = { 24, 5, 0.38 } },
	mukaebi = { name = "狐の嫁入り", sec = 10, dmg = 1.2, speed = 1.35, tsubaki = 2, hand = { 22, 5, 0.38 } },
	hatsuhi = { name = "連獅子", sec = 10, dmg = 1.2, speed = 1.35, dawn = 2, hand = { 22, 5, 0.38 } },
} :: { [string]: any }

-- from〜to: 刃が当たる時刻。cancel: 次の太刀へ。free: 動ける。jinki: 気の溜まり
C.slash = {
	slash1 = { dmg = 30, posture = 2, jinki = 1.6, from = 0.24, to = 0.47, cancel = 0.51, free = 0.70, speed = 1.70, next = "slash2" },
	slash2 = { dmg = 32, posture = 2, jinki = 1.6, from = 0.21, to = 0.50, cancel = 0.54, free = 0.72, speed = 1.70, next = "slash3" },
	slash3 = { dmg = 64, posture = 4, jinki = 3.2, from = 0.38, to = 0.62, cancel = 0.86, free = 0.96, speed = 1.60, next = "slash1" },
	heavy = { dmg = 125, posture = 14, jinki = 6, from = 0.96, to = 1.16, cancel = 1.45, free = 1.50, speed = 1.95 },
}
for i = 1, 3 do local s: any = (C.slash :: any)["slash" .. i]; s.of, s.step, s.last, s.high = "mumei", i, i == 3, i == 3 end
-- 刀ごとの型（動きは tools/styles.py）。{ 傷, 崩し, 気, from, to, cancel, free, speed, 角に届くか }
C.first = { mumei = "slash1" } :: { [string]: string }
for blade, list in {
	shiranagashi = { { 28, 2, 1.4, 0.24, 0.39, 0.46, 0.62, 1.75 }, { 28, 2, 1.4, 0.24, 0.39, 0.48, 0.64, 1.75 }, { 30, 2, 1.4, 0.25, 0.39, 0.48, 0.64, 1.75 }, { 55, 3, 2.6, 0.33, 0.56, 0.72, 0.86, 1.75 } },
	uemura = { { 33, 2, 1.6, 0.37, 0.52, 0.58, 0.78, 2.0 }, { 34, 2, 1.6, 0.37, 0.52, 0.60, 0.80, 2.0 }, { 62, 4, 3.0, 0.50, 0.64, 0.88, 1.00, 1.95, true } },
	honeshigure = { { 38, 3, 1.8, 0.32, 0.46, 0.60, 0.80, 1.85 }, { 38, 3, 1.8, 0.35, 0.50, 0.64, 0.84, 1.85 }, { 69, 5, 3.4, 0.55, 0.71, 0.94, 1.08, 1.9, true } },
	tsujikaze = { { 34, 2, 1.6, 0.29, 0.45, 0.56, 0.74, 1.8 }, { 34, 2, 1.6, 0.29, 0.45, 0.56, 0.74, 1.8 }, { 60, 3, 3.0, 0.38, 0.74, 0.92, 1.06, 1.8 } },
	yakusoku = { { 48, 4, 2.6, 0.49, 0.66, 0.86, 1.06, 2.0 }, { 72, 7, 4.0, 0.62, 0.80, 1.06, 1.24, 2.0, true } },
	nureba = { { 21, 1.4, 1.1, 0.22, 0.37, 0.43, 0.62, 1.8 }, { 21, 1.4, 1.1, 0.19, 0.36, 0.43, 0.62, 1.8 }, { 22, 1.4, 1.1, 0.25, 0.42, 0.48, 0.64, 1.8 }, { 23, 1.4, 1.1, 0.25, 0.40, 0.47, 0.64, 1.8 }, { 46, 3, 2.6, 0.36, 0.60, 0.80, 0.96, 1.8 } },
	yamaoroshi = { { 44, 5, 2.4, 0.42, 0.60, 0.78, 0.98, 1.95, true }, { 38, 5, 2.2, 0.27, 0.46, 0.64, 0.84, 1.8 }, { 72, 8, 4.0, 0.58, 0.77, 1.04, 1.22, 1.95, true } },
	mizukagami = { { 28, 2, 1.6, 0.15, 0.34, 0.46, 0.64, 1.75 }, { 30, 2, 1.6, 0.28, 0.46, 0.56, 0.74, 1.8 }, { 30, 2, 1.6, 0.21, 0.40, 0.50, 0.68, 1.75 }, { 52, 3, 3.0, 0.32, 0.52, 0.74, 0.90, 1.75 } },
	yonaki = { { 28, 3, 1.6, 0.22, 0.42, 0.54, 0.74, 1.85 }, { 28, 2, 1.6, 0.27, 0.45, 0.56, 0.76, 1.85 }, { 28, 2, 1.6, 0.27, 0.46, 0.56, 0.76, 1.85 }, { 50, 4, 3.0, 0.44, 0.64, 0.86, 1.02, 1.9, true } },
	hataori = { { 27, 2, 1.5, 0.19, 0.40, 0.46, 0.66, 1.8 }, { 27, 2, 1.5, 0.19, 0.40, 0.46, 0.66, 1.8 }, { 30, 3, 1.7, 0.26, 0.46, 0.54, 0.74, 1.8 }, { 54, 4, 3.0, 0.42, 0.62, 0.86, 1.02, 1.85, true } },
	kyubi = { { 28, 2, 1.5, 0.22, 0.41, 0.48, 0.70, 1.8 }, { 28, 2, 1.5, 0.22, 0.42, 0.45, 0.68, 1.8 }, { 30, 2, 1.7, 0.14, 0.38, 0.45, 0.70, 1.8 }, { 55, 4, 3.0, 0.42, 0.62, 0.88, 1.04, 1.85, true } },
	pc = { { 30, 2, 1.6, 0.31, 0.44, 0.52, 0.70, 1.6 }, { 30, 2, 1.6, 0.32, 0.48, 0.56, 0.76, 1.6 }, { 56, 4, 3.0, 0.48, 0.64, 0.92, 1.10, 1.7, true } },
	hyoka = { { 28, 2, 1.5, 0.20, 0.41, 0.48, 0.68, 1.8 }, { 28, 2, 1.5, 0.22, 0.43, 0.49, 0.70, 1.8 }, { 31, 3, 1.7, 0.36, 0.57, 0.62, 0.84, 1.95 }, { 56, 4, 3.0, 0.49, 0.68, 0.90, 1.06, 1.9, true } },
	yuibi = { { 28, 2, 1.5, 0.26, 0.46, 0.52, 0.74, 1.85 }, { 28, 2, 1.5, 0.22, 0.42, 0.48, 0.70, 1.8 }, { 31, 3, 1.7, 0.41, 0.59, 0.66, 0.88, 2.0 }, { 55, 4, 3.0, 0.42, 0.62, 0.86, 1.02, 1.85, true } },
	wadachi = { { 31, 3, 1.6, 0.31, 0.50, 0.57, 0.80, 1.85 }, { 31, 3, 1.6, 0.31, 0.50, 0.57, 0.80, 1.85 }, { 33, 3, 1.8, 0.41, 0.59, 0.66, 0.90, 2.0 }, { 60, 5, 3.1, 0.52, 0.72, 0.98, 1.14, 1.9, true } },
	yatsuka = { { 40, 4, 2.0, 0.42, 0.60, 0.68, 0.92, 1.95 }, { 41, 4, 2.0, 0.40, 0.58, 0.68, 0.92, 1.95 }, { 71, 7, 3.6, 0.57, 0.76, 1.02, 1.20, 2.0, true } },
	kaeribi = { { 33, 3, 1.7, 0.30, 0.48, 0.56, 0.78, 1.9 }, { 33, 3, 1.7, 0.30, 0.47, 0.54, 0.76, 1.85 }, { 36, 4, 1.9, 0.42, 0.58, 0.66, 0.90, 2.0 }, { 64, 6, 3.3, 0.54, 0.73, 0.98, 1.14, 1.95, true } },
	kumoi = { { 40, 5, 2.1, 0.36, 0.54, 0.64, 0.88, 1.95, true }, { 38, 4, 2.0, 0.32, 0.52, 0.60, 0.84, 1.95 }, { 68, 6, 3.5, 0.44, 0.64, 0.96, 1.12, 2.0 } },
	yugane = { { 35, 4, 1.8, 0.24, 0.43, 0.50, 0.72, 1.85 }, { 35, 4, 1.8, 0.26, 0.44, 0.52, 0.74, 1.85 }, { 37, 4, 1.9, 0.26, 0.54, 0.62, 0.84, 1.95 }, { 64, 6, 3.2, 0.46, 0.66, 0.92, 1.08, 1.95 } },
	jusanya = { { 33, 3, 1.7, 0.19, 0.38, 0.46, 0.66, 1.85 }, { 33, 3, 1.7, 0.20, 0.39, 0.48, 0.68, 1.85 }, { 36, 4, 1.8, 0.23, 0.42, 0.52, 0.74, 1.85 }, { 64, 6, 3.2, 0.42, 0.61, 0.88, 1.04, 1.95, true } },
	kaminari = { { 32, 3, 1.7, 0.10, 0.30, 0.38, 0.60, 1.85 }, { 32, 3, 1.7, 0.14, 0.32, 0.38, 0.62, 1.85 }, { 35, 4, 1.8, 0.17, 0.38, 0.48, 0.70, 1.85 }, { 66, 6, 3.2, 0.44, 0.64, 0.92, 1.08, 1.95, true } },
	naraku = { { 46, 6, 2.2, 0.42, 0.58, 0.64, 0.92, 1.95, true }, { 44, 5, 2.2, 0.42, 0.64, 0.72, 0.98, 1.95 }, { 80, 9, 4.0, 0.61, 0.82, 1.10, 1.28, 2.0, true } },
	namidaame = { { 25, 1.8, 1.3, 0.20, 0.36, 0.42, 0.62, 1.8 }, { 25, 1.8, 1.3, 0.08, 0.30, 0.46, 0.64, 1.8 }, { 26, 1.8, 1.3, 0.22, 0.37, 0.40, 0.62, 1.8 }, { 27, 2, 1.4, 0.22, 0.42, 0.50, 0.70, 1.8 }, { 54, 3.6, 2.8, 0.26, 0.56, 0.80, 0.96, 1.85 } },
	ieji = { { 35, 4, 1.8, 0.24, 0.42, 0.48, 0.70, 1.85 }, { 35, 4, 1.8, 0.20, 0.40, 0.46, 0.68, 1.85 }, { 38, 4, 2.0, 0.22, 0.50, 0.60, 0.84, 1.9 }, { 66, 6, 3.3, 0.48, 0.68, 0.96, 1.12, 1.95, true } },
	meigen = { { 30, 3, 1.7, 0.20, 0.40, 0.48, 0.68, 1.85 }, { 30, 3, 1.7, 0.20, 0.40, 0.48, 0.68, 1.85 }, { 33, 4, 1.8, 0.24, 0.43, 0.52, 0.74, 1.85 }, { 58, 6, 3.2, 0.44, 0.63, 0.88, 1.04, 1.95, true } },
	mukaebi = { { 21, 1.5, 1.1, 0.16, 0.31, 0.34, 0.54, 1.85 }, { 23, 2.2, 1.2, 0.17, 0.36, 0.41, 0.60, 1.9 }, { 23, 2.2, 1.2, 0.16, 0.32, 0.35, 0.54, 1.85 }, { 44, 3.8, 2.2, 0.36, 0.54, 0.72, 0.90, 1.95, true } },
	muen = { { 42, 4, 2.0, 0.40, 0.58, 0.66, 0.90, 1.95 }, { 44, 5, 2.2, 0.45, 0.63, 0.72, 0.96, 2.05 }, { 73, 8, 3.8, 0.57, 0.76, 1.02, 1.20, 2.05, true } },
	shirasawari = { { 27, 2, 1.5, 0.22, 0.42, 0.48, 0.70, 1.8 }, { 27, 2, 1.5, 0.20, 0.41, 0.48, 0.68, 1.8 }, { 30, 3, 1.7, 0.26, 0.46, 0.52, 0.74, 1.85 }, { 54, 4, 3.0, 0.32, 0.52, 0.74, 0.90, 1.8 } },
	guren = { { 30, 3, 1.6, 0.21, 0.39, 0.46, 0.68, 1.85 }, { 29, 2, 1.5, 0.24, 0.41, 0.48, 0.68, 1.85 }, { 32, 3, 1.7, 0.28, 0.46, 0.53, 0.74, 1.85 }, { 58, 5, 3.0, 0.49, 0.68, 0.90, 1.06, 1.9, true } },
	hatsuhi = { { 28, 2, 1.5, 0.26, 0.46, 0.52, 0.74, 1.85 }, { 28, 2, 1.5, 0.28, 0.46, 0.54, 0.76, 1.85 }, { 31, 3, 1.7, 0.41, 0.59, 0.66, 0.88, 2.0 }, { 55, 4, 3.0, 0.49, 0.68, 0.90, 1.06, 1.9, true } },
} do
	C.first[blade] = blade .. "_1"
	for i, v: any in list do
		(C.slash :: any)[blade .. "_" .. i] = { dmg = v[1], posture = v[2], jinki = v[3], from = v[4], to = v[5], cancel = v[6], free = v[7], speed = v[8], high = v[9], of = blade, step = i, last = i == #list, next = blade .. "_" .. (i % #list + 1) }
	end
end

-- 溜め斬り（居合）：鞘に納めて溜める。at: 段が上がる秒, reach: 刃の届きが伸びる(m), step: 踏み込み(m)。start: 離した時に、抜く動きを始める時刻
C.charge = { at = { 0.35, 0.8, 1.35 }, dmg = { 105, 175, 300 }, posture = { 12, 20, 34 }, reach = { 0, 0.35, 0.9 }, step = { 0, 0.8, 1.8 }, start = 0.80 }

C.boss = {
	hp = 4600, perPlayer = 0.6, posture = 100, postureDecay = 1.6, rageAt = 0.5,
	parryPosture = 24, weak = 1.5, kneelHold = 3.4, hornHp = 320, walk = 1.75, rageSpeed = 1.08, body = 1.15,
}
-- kind: club=金棒そのもの, circle=叩いた所の衝撃, ring=広がる輪, lines=地割れ, body=体当たり, push=押し返すだけ
C.attacks = {
	sweep = { clip = "sweep", lean = 0.2, lock = 0.85, stop = 4.4, range = { 1.2, 4.6 }, hits = { { kind = "club", from = 0.90, to = 1.40, dmg = 18, parry = true } } },
	backhand = { clip = "backhand", lean = 0.2, lock = 0.45, stop = 3.1, hits = { { kind = "club", from = 0.50, to = 0.96, dmg = 16, parry = true } } },
	slam = { clip = "slam", lean = 0.1, lock = 0.95, stop = 4.4, range = { 1.5, 4.4 }, hits = {
		{ kind = "club", from = 0.97, to = 1.30, dmg = 26, parry = true },
		{ kind = "circle", from = 1.31, to = 1.36, r = 2.3, dmg = 11 },
		{ kind = "lines", from = 1.36, to = 2.20, n = 3, spread = 24, len = 13, speed = 17, width = 0.75, dmg = 13, rage = true },
	} },
	stomp = { clip = "stomp", lock = 0.7, stop = 2.1, range = { 0, 3.4 }, hits = { { kind = "ring", from = 1.05, to = 1.55, r = 6.0, speed = 13, dmg = 11 } } },
	charge = { clip = "charge", lock = 0.5, stop = 3.5, range = { 5.5, 15 }, v = 6.6, speed = 1.5, hits = { { kind = "body", from = 0.5, to = 3.3, r = 1.45, dmg = 17, parry = true } } },
	roar = { clip = "roar", lock = 0.3, stop = 2.7, hits = { { kind = "push", from = 1.0, to = 1.9, r = 7, dmg = 0 } } },
}
-- 小さな敵。v: 歩く速さ(m/s), near: 構える間合い, body: 体の太さ, 攻撃の数字は鬼と同じ読み方（arc=前だけ, body=体ごと）
C.mobs = {
	katashiro = { name = "形代", hp = 80, body = 0.36, move = "walk", v = 1.5, near = 2.0, gain = 5, flinch = 1,
		attacks = { { clip = "attack", speed = 0.92, lock = 0.5, stop = 1.3, range = { 0, 2.1 }, w = 1, hits = { { kind = "arc", from = 0.56, to = 0.74, r = 2.0, ang = 65, dmg = 5, parry = true } } } } },
	gaki = { name = "餓鬼", hp = 95, body = 0.34, move = "run", v = 3.3, near = 2.9, gain = 6, flinch = 1,
		attacks = { { clip = "leap", speed = 0.92, lock = 0.5, stop = 1.6, range = { 1.2, 3.8 }, v = 4.4, delay = 0.52, dur = 0.44, w = 1, hits = { { kind = "body", from = 0.62, to = 1.02, r = 0.95, dmg = 7, parry = true } } } } },
	karakasa = { name = "唐傘", hp = 150, body = 0.40, move = "hop", v = 1.1, near = 2.6, gain = 8, flinch = 1, guard = 0.15,
		attacks = { { clip = "spin", speed = 0.92, lock = 0.45, stop = 1.75, range = { 0, 3.6 }, v = 3.0, delay = 0.52, dur = 0.66, w = 1, hits = { { kind = "body", from = 0.62, to = 1.24, r = 1.15, dmg = 8, parry = true } } } } },
	kamaitachi = { name = "鎌鼬", hp = 1200, body = 0.46, move = "run", v = 4.6, near = 3.0, gain = 30, flinch = 260, big = true,
		attacks = {
			{ clip = "slash", speed = 0.95, lock = 0.55, stop = 1.75, range = { 0, 3.1 }, w = 3, hits = { { kind = "arc", from = 0.62, to = 0.80, r = 2.7, ang = 75, dmg = 9, parry = true }, { kind = "arc", from = 1.02, to = 1.20, r = 2.9, ang = 75, dmg = 10, parry = true } } },
			{ clip = "whirl", speed = 0.95, lock = 0.5, stop = 2.0, range = { 2.2, 8 }, v = 8.6, delay = 0.56, dur = 0.62, w = 2, hits = { { kind = "body", from = 0.62, to = 1.24, r = 1.5, dmg = 12 } } },
		} },
}
-- 二章・三章の妖怪。boss: 体勢の計りと祓いのある大物, mid: 章の途中の大物, react: 斬られた時・見切られた時の動き { 名, 秒, 速さ }
-- hits の poison: 毒, bind: 足を取られる秒, at: 攻撃の中心を前へずらす(m)
for k, v in {
	mokugyo = { name = "木魚", hp = 110, body = 0.42, move = "walk", v = 0.95, near = 2.1, gain = 6, flinch = 1, low = "Hips",
		attacks = {
			{ clip = "bite", speed = 0.95, lock = 0.5, stop = 1.7, range = { 0, 2.8 }, w = 3, hits = { { kind = "arc", from = 0.70, to = 0.94, r = 1.7, ang = 70, dmg = 8, parry = true } } },
			{ clip = "call", speed = 1, lock = 0.4, stop = 2.3, range = { 2.0, 9 }, w = 1, call = true, hits = { { kind = "ring", from = 1.60, to = 2.0, r = 3.4, speed = 9, dmg = 5 } } },
		} },
	karasu = { name = "烏天狗", hp = 210, body = 0.40, move = "run", v = 3.6, near = 2.9, gain = 9, flinch = 60,
		attacks = {
			{ clip = "stab", speed = 0.95, lock = 0.45, stop = 1.55, range = { 0, 3.0 }, w = 3, hits = { { kind = "arc", from = 0.56, to = 0.72, r = 2.4, ang = 55, dmg = 8, parry = true }, { kind = "arc", from = 0.90, to = 1.06, r = 2.6, ang = 55, dmg = 8, parry = true } } },
			{ clip = "dive", speed = 1, lock = 0.40, stop = 2.3, range = { 2.4, 8 }, v = 4.4, delay = 0.62, dur = 1.0, w = 2, high = { 0.62, 1.60 }, hits = { { kind = "body", from = 1.58, to = 1.84, r = 1.35, dmg = 11, parry = true } } },
		} },
	datara = { name = "一本だたら", hp = 1500, body = 0.62, move = "hop", v = 1.35, near = 2.9, gain = 34, flinch = 330, big = true, mid = true, low = "Foot", react = { hit = { "hit", 0.95, 1 }, parry = { "kneel", 3.0, 1.1 } },
		attacks = {
			{ clip = "smash", speed = 1, lock = 0.85, stop = 2.45, range = { 0, 3.4 }, w = 3, cry = 0.4, hits = { { kind = "arc", from = 0.98, to = 1.12, r = 3.2, ang = 45, dmg = 14, parry = true }, { kind = "circle", at = 2.2, from = 1.12, to = 1.20, r = 1.9, dmg = 8, slam = 1.2 } } },
			{ clip = "sweep", speed = 1, lock = 0.70, stop = 2.15, range = { 0, 3.4 }, w = 3, hits = { { kind = "arc", from = 0.84, to = 1.08, r = 3.2, ang = 95, dmg = 12, parry = true } } },
			{ clip = "stomp", speed = 1, lock = 0.60, stop = 2.3, range = { 2.6, 7.5 }, v = 5.0, delay = 0.72, dur = 0.62, w = 2, hits = { { kind = "ring", from = 1.38, to = 1.86, r = 4.6, speed = 11, dmg = 12, slam = 1.5 } } },
		} },
	tengu = { name = "大天狗", hp = 4700, body = 0.72, move = "walk", v = 1.75, near = 3.1, gain = 60, flinch = 1e9, big = true, boss = true, area = { 0, 12, 13.6 }, react = { parry = { "hit", 1.1, 0.95 }, kneel = { "kneel", 3.2, 0.85 } },
		attacks = {
			{ clip = "claw", speed = 1, lock = 0.50, stop = 1.95, range = { 0, 3.7 }, w = 4, hits = { { kind = "arc", from = 0.60, to = 0.78, r = 3.3, ang = 75, dmg = 12, parry = true }, { kind = "arc", from = 0.96, to = 1.14, r = 3.5, ang = 75, dmg = 13, parry = true } } },
			{ clip = "fan", speed = 1, lock = 0.62, stop = 1.85, range = { 2.4, 11 }, w = 3, wind = 0.84, hits = { { kind = "lines", from = 0.84, to = 1.60, n = 3, spread = 20, len = 12, speed = 17, width = 0.85, dmg = 12 } } },
			{ clip = "dive", speed = 1, lock = 0.55, stop = 1.95, range = { 0, 99 }, w = 0, v = 9, leap = 0.9, delay = 0.50, dur = 0.50, high = { 0, 0.90 }, hits = { { kind = "body", from = 0.86, to = 1.08, r = 2.1, dmg = 18, parry = true }, { kind = "ring", from = 1.04, to = 1.5, r = 5.2, speed = 12, dmg = 9, slam = 1.6 } } },
			{ clip = "storm", speed = 1, lock = 0.4, stop = 2.2, range = { 0, 99 }, w = 0, wind = 0.62, high = { 0, 9 }, hits = {
				{ kind = "lines", from = 0.62, to = 1.12, n = 3, spread = 30, len = 14, speed = 24, width = 0.9, dmg = 10 }, { kind = "lines", from = 1.17, to = 1.67, n = 4, spread = 24, len = 14, speed = 24, width = 0.9, dmg = 10 }, { kind = "lines", from = 1.72, to = 2.2, n = 5, spread = 20, len = 14, speed = 24, width = 0.9, dmg = 10 } } },
		} },
	kappa = { name = "河童", hp = 230, body = 0.42, move = "run", v = 2.9, near = 2.4, gain = 9, flinch = 70, react = { parry = { "spill", 3.3, 1 } },
		attacks = {
			{ clip = "palm", speed = 1, lock = 0.42, stop = 1.8, range = { 0, 2.6 }, w = 3, hits = { { kind = "arc", from = 0.50, to = 0.64, r = 2.1, ang = 60, dmg = 6, parry = true }, { kind = "arc", from = 0.78, to = 0.92, r = 2.2, ang = 60, dmg = 6, parry = true }, { kind = "arc", from = 1.08, to = 1.22, r = 2.4, ang = 60, dmg = 8, parry = true } } },
			{ clip = "ram", speed = 1, lock = 0.55, stop = 2.4, range = { 2.2, 5.5 }, w = 2, v = 5.4, delay = 1.05, dur = 0.55, hits = { { kind = "body", from = 1.08, to = 1.60, r = 1.05, dmg = 11, parry = true } } },
		} },
	dorotabo = { name = "泥田坊", hp = 260, body = 0.50, move = "walk", v = 0.85, near = 2.6, gain = 10, flinch = 90, born = "rise", low = "Hips",
		attacks = {
			{ clip = "slam", speed = 0.95, lock = 0.55, stop = 1.85, range = { 0, 3.0 }, w = 3, hits = { { kind = "arc", from = 0.72, to = 0.90, r = 2.7, ang = 55, dmg = 10, parry = true }, { kind = "circle", at = 1.9, from = 0.86, to = 0.94, r = 1.3, dmg = 6, slam = 0.8 } } },
			{ clip = "grab", speed = 1, lock = 0.5, stop = 2.3, range = { 2.4, 8 }, w = 2, reach = 0.6, hits = { { kind = "spot", from = 1.05, to = 1.45, r = 1.2, dmg = 6, bind = 1.5 } } },
		} },
	gama = { name = "大蝦蟇", hp = 2100, body = 1.15, move = "hop", v = 2.0, near = 4.0, gain = 40, flinch = 480, big = true, mid = true, low = "Hips", area = { 0, -83, 11.4 }, react = { hit = { "hit", 0.85, 1 }, parry = { "kneel", 3.0, 1.05 } },
		attacks = {
			{ clip = "tongue", speed = 0.95, lock = 0.55, stop = 2.1, range = { 2.2, 5.6 }, w = 3, hits = { { kind = "lines", from = 0.72, to = 0.98, n = 1, spread = 0, len = 5.4, speed = 24, width = 0.75, dmg = 13, parry = true } } },
			{ clip = "slam", speed = 1, lock = 0.70, stop = 2.5, range = { 0, 7 }, w = 3, hits = { { kind = "body", from = 1.40, to = 1.54, r = 2.2, dmg = 15 }, { kind = "ring", from = 1.46, to = 1.95, r = 5.0, speed = 11, dmg = 9, slam = 1.7 } } },
			{ clip = "spit", speed = 1, lock = 0.6, stop = 2.1, range = { 3.0, 10 }, w = 2, spray = 0.92, hits = { { kind = "arc", from = 0.95, to = 1.45, r = 7.0, ang = 24, dmg = 7, poison = 5 } } },
		} },
	ushioni = { name = "牛鬼", hp = 5200, body = 1.05, move = "walk", v = 2.1, near = 3.9, gain = 70, flinch = 1e9, big = true, boss = true, area = { 0, 110, 12.2 }, react = { parry = { "hit", 1.1, 0.95 }, kneel = { "kneel", 3.4, 0.9 } },
		attacks = {
			{ clip = "gore", speed = 1, lock = 0.55, stop = 1.95, range = { 0, 5.0 }, w = 3, hits = { { kind = "arc", from = 0.72, to = 0.90, r = 4.2, ang = 55, dmg = 15, parry = true } } },
			{ clip = "stab", speed = 1, lock = 0.45, stop = 1.95, range = { 0, 4.8 }, w = 3, hits = { { kind = "arc", from = 0.62, to = 0.76, r = 4.1, ang = 65, dmg = 11, parry = true }, { kind = "arc", from = 0.92, to = 1.06, r = 4.3, ang = 65, dmg = 12, parry = true } } },
			{ clip = "spit", speed = 1, lock = 0.55, stop = 2.45, range = { 3.6, 12 }, w = 2, spray = 0.93, hits = { { kind = "arc", from = 0.98, to = 1.75, r = 8.0, ang = 26, dmg = 8, poison = 6 } } },
			{ clip = "spit", speed = 1, lock = 0.2, stop = 2.5, range = { 0, 99 }, w = 0, spray = 0.93, hits = { { kind = "spot", from = 1.25, to = 1.75, r = 1.9, dmg = 8, poison = 5 } } }, -- 壁の上から
			{ clip = "pounce", speed = 1, lock = 0.55, stop = 2.3, range = { 4.0, 9.5 }, w = 2, v = 6, leap = 1.6, delay = 0.62, dur = 0.62, high = { 0.70, 1.18 }, hits = { { kind = "body", from = 1.14, to = 1.40, r = 2.3, dmg = 17, parry = true }, { kind = "ring", from = 1.30, to = 1.75, r = 5.4, speed = 12, dmg = 9, slam = 1.6 } } },
		} },
	momen = { name = "一反木綿", hp = 170, body = 0.40, move = "fly", v = 1.9, near = 2.3, gain = 9, flinch = 60, low = "Tail4",
		attacks = {
			{ clip = "whip", speed = 1, lock = 0.55, stop = 1.6, range = { 0, 2.8 }, w = 3, hits = { { kind = "arc", from = 0.66, to = 0.84, r = 2.5, ang = 80, dmg = 9, parry = true } } },
			{ clip = "bind", speed = 1, lock = 0.62, stop = 2.6, range = { 2.2, 6.5 }, v = 6.2, delay = 0.80, dur = 0.50, w = 2, hits = { { kind = "body", from = 0.86, to = 1.30, r = 1.0, dmg = 7, bind = 1.4, parry = true } } },
		} },
	ningyo = { name = "糸繰り人形", hp = 190, body = 0.36, move = "run", v = 2.3, near = 2.3, gain = 9, flinch = 70, low = "Hips",
		attacks = {
			{ clip = "spin", speed = 1, lock = 0.55, stop = 2.0, range = { 0, 3.4 }, v = 3.2, delay = 0.70, dur = 0.62, w = 3, hits = { { kind = "body", from = 0.74, to = 1.32, r = 1.15, dmg = 9, parry = true } } },
			{ clip = "drop", speed = 1, lock = 0.40, stop = 2.2, range = { 2.6, 8 }, v = 6, leap = 0.5, delay = 0.44, dur = 0.66, high = { 0.40, 1.06 }, w = 2, hits = { { kind = "body", from = 1.10, to = 1.30, r = 1.25, dmg = 11, parry = true } } },
		} },
	tsuchigumo = { name = "土蜘蛛", hp = 2500, body = 1.00, move = "walk", v = 1.7, near = 2.3, gain = 42, flinch = 520, big = true, mid = true, low = "Hips", area = { 0, 40, 9.8 }, react = { hit = { "hit", 0.9, 1 }, parry = { "kneel", 3.2, 1.0 } },
		attacks = {
			{ clip = "bite", speed = 1, lock = 0.55, stop = 1.8, range = { 0, 3.2 }, w = 4, hits = { { kind = "arc", from = 0.66, to = 0.84, r = 2.7, ang = 55, dmg = 14, parry = true } } },
			{ clip = "quake", speed = 1, lock = 0.70, stop = 2.4, range = { 0, 5.5 }, w = 2, cry = 0.3, hits = { { kind = "ring", from = 1.12, to = 1.62, r = 4.8, speed = 11, dmg = 12, slam = 1.6 } } },
			{ clip = "web", speed = 1, lock = 0.75, stop = 2.2, range = { 3.4, 11 }, w = 2, thread = 1.0, hits = { { kind = "spot", from = 1.34, to = 1.70, r = 1.7, dmg = 5, bind = 1.6 } } },
			{ clip = "erupt", speed = 1, lock = 0.10, stop = 1.6, range = { 0, 99 }, w = 0, hits = { { kind = "body", from = 0.10, to = 0.46, r = 1.9, dmg = 17 }, { kind = "ring", from = 0.72, to = 1.12, r = 4.6, speed = 12, dmg = 9, slam = 1.8 } } },
		} },
	jorogumo = { name = "絡新婦", hp = 5900, body = 0.92, move = "walk", v = 1.9, near = 2.7, gain = 74, flinch = 1e9, big = true, boss = true, low = "Hips", area = { 0, 150, 13.4, 8.4 }, react = { parry = { "hit", 1.1, 0.95 }, kneel = { "kneel", 3.4, 0.95 } },
		attacks = {
			{ clip = "claw", speed = 1, lock = 0.55, stop = 2.0, range = { 0, 3.6 }, w = 3, hits = { { kind = "arc", from = 0.64, to = 0.82, r = 3.3, ang = 70, dmg = 13, parry = true }, { kind = "arc", from = 1.00, to = 1.18, r = 3.5, ang = 70, dmg = 14, parry = true } } },
			{ clip = "stab", speed = 1, lock = 0.50, stop = 2.0, range = { 0, 3.6 }, w = 3, hits = { { kind = "arc", from = 0.64, to = 0.76, r = 3.3, ang = 45, dmg = 10, parry = true }, { kind = "arc", from = 0.94, to = 1.08, r = 3.4, ang = 45, dmg = 14, parry = true } } },
			{ clip = "reel", speed = 1, lock = 0.60, stop = 2.4, range = { 3.4, 12 }, w = 3, thread = 0.76, hits = { { kind = "lines", from = 0.76, to = 1.20, n = 3, spread = 17, len = 9, speed = 22, width = 0.7, dmg = 9, pull = true } } },
			{ clip = "drop", speed = 1, lock = 0.10, stop = 1.8, range = { 0, 99 }, w = 0, hits = { { kind = "body", from = 0.48, to = 0.72, r = 2.0, dmg = 16 }, { kind = "ring", from = 0.56, to = 1.02, r = 4.8, speed = 12, dmg = 9, slam = 1.6 } } },
		} },
	chochin = { name = "提灯お化け", hp = 210, body = 0.42, move = "fly", v = 1.7, near = 2.2, gain = 9, flinch = 70, low = "Hips",
		attacks = {
			{ clip = "bite", speed = 1, lock = 0.55, stop = 1.6, range = { 0, 3.0 }, v = 3.0, delay = 0.62, dur = 0.26, w = 3, hits = { { kind = "arc", from = 0.76, to = 0.94, r = 2.0, ang = 70, dmg = 10, parry = true } } },
			{ clip = "spit", speed = 1, lock = 0.70, stop = 2.2, range = { 2.0, 6.5 }, w = 2, fire = 0.95, hits = { { kind = "arc", from = 1.00, to = 1.65, r = 4.4, ang = 24, dmg = 8 } } },
		} },
	shamisen = { name = "三味線の付喪神", hp = 250, body = 0.40, move = "run", v = 2.4, near = 2.3, gain = 10, flinch = 85, low = "Hips",
		attacks = {
			{ clip = "slash", speed = 1, lock = 0.45, stop = 1.9, range = { 0, 3.0 }, w = 3, hits = { { kind = "arc", from = 0.56, to = 0.70, r = 2.4, ang = 70, dmg = 9, parry = true }, { kind = "arc", from = 0.98, to = 1.12, r = 2.6, ang = 70, dmg = 11, parry = true } } },
			{ clip = "chord", speed = 1, lock = 0.40, stop = 2.2, range = { 1.8, 7 }, w = 2, hits = { { kind = "ring", from = 0.95, to = 1.50, r = 4.6, speed = 8.4, dmg = 8 } } },
		} },
	oboro = { name = "朧車", hp = 2900, body = 1.10, move = "walk", v = 2.0, near = 3.0, gain = 46, flinch = 600, big = true, mid = true, low = "Hips", area = { 0, -66, 16, 5.2 }, react = { hit = { "hit", 1.0, 1 }, parry = { "kneel", 3.2, 1.0 } },
		attacks = {
			{ clip = "bite", speed = 1, lock = 0.60, stop = 2.0, range = { 0, 3.4 }, w = 4, hits = { { kind = "arc", from = 0.88, to = 1.04, r = 2.9, ang = 60, dmg = 14, parry = true } } },
			{ clip = "turn", speed = 1, lock = 0.30, stop = 2.4, range = { 0, 3.4 }, w = 2, hits = { { kind = "body", from = 0.92, to = 1.62, r = 2.1, dmg = 13 } } },
			{ clip = "stomp", speed = 1, lock = 0.60, stop = 2.2, range = { 0, 5.5 }, w = 2, hits = { { kind = "ring", from = 1.12, to = 1.62, r = 4.6, speed = 11, dmg = 11, slam = 1.6 } } },
			{ clip = "ram", speed = 1, lock = 0.95, stop = 3.0, range = { 3.4, 14 }, v = 7.7, delay = 1.16, dur = 0.94, w = 4, burn = true, hits = { { kind = "body", from = 1.18, to = 2.08, r = 1.55, dmg = 17, parry = true } } },
		} },
	honeonna = { name = "骨女", hp = 6600, body = 0.86, move = "walk", v = 1.6, near = 2.7, gain = 78, flinch = 1e9, big = true, boss = true, low = "Hips", area = { 0, 104, 16 }, react = { parry = { "hit", 1.1, 1 }, kneel = { "kneel", 3.4, 0.95 } },
		attacks = {
			{ clip = "sweep", speed = 1, lock = 0.60, stop = 2.4, range = { 0, 3.6 }, w = 4, hits = { { kind = "arc", from = 0.83, to = 0.99, r = 2.8, ang = 80, dmg = 13, parry = true }, { kind = "arc", from = 1.39, to = 1.55, r = 3.0, ang = 80, dmg = 15, parry = true } } },
			{ clip = "thrust", speed = 1, lock = 0.62, stop = 2.1, range = { 0, 4.4 }, w = 3, hits = { { kind = "arc", from = 0.87, to = 1.02, r = 3.4, ang = 34, dmg = 16, parry = true } } },
			{ clip = "whirl", speed = 1, lock = 0.70, stop = 2.6, range = { 2.6, 9 }, v = 5.2, delay = 0.95, dur = 0.75, w = 2, hits = { { kind = "body", from = 1.0, to = 1.7, r = 1.8, dmg = 14 } } },
			{ clip = "play", speed = 1, lock = 0.50, stop = 3.2, range = { 2.4, 14 }, w = 3, ice = true, hits = { { kind = "lines", from = 0.94, to = 1.36, n = 3, spread = 26, len = 10, speed = 24, width = 0.8, dmg = 10 }, { kind = "lines", from = 1.44, to = 1.86, n = 4, spread = 22, len = 10, speed = 24, width = 0.8, dmg = 10 }, { kind = "ring", from = 1.96, to = 2.46, r = 5.2, speed = 12, dmg = 13 } } },
			{ clip = "ambush", speed = 1, lock = 0.45, stop = 2.0, range = { 0, 99 }, w = 0, hits = { { kind = "arc", from = 0.68, to = 0.86, r = 3.0, ang = 75, dmg = 18, parry = true } } },
		} },
	-- 裏ノ里。布で顔を巻かれた者・障子の格子から手を伸ばす者・家を背負った主・名も無く埋められた者たちの骨
	nunobito = { name = "布人", hp = 250, body = 0.36, move = "run", v = 1.9, near = 1.9, gain = 10, flinch = 80, low = "Hips",
		attacks = {
			{ clip = "swipe", speed = 1, lock = 0.55, stop = 1.45, range = { 0, 2.6 }, w = 3, hits = { { kind = "arc", from = 0.70, to = 0.86, r = 2.3, ang = 75, dmg = 10, parry = true } } },
			{ clip = "grab", speed = 1, lock = 0.60, stop = 1.7, range = { 1.4, 3.6 }, v = 2.6, delay = 0.60, dur = 0.36, w = 2, hits = { { kind = "arc", from = 0.80, to = 0.96, r = 2.1, ang = 50, dmg = 9, bind = 1.0, parry = true } } },
		} },
	teshoji = { name = "手障子", hp = 330, body = 0.52, move = "walk", v = 1.5, near = 2.1, gain = 12, flinch = 120, low = "Hips",
		attacks = {
			{ clip = "reach", speed = 1, lock = 0.60, stop = 1.8, range = { 0, 3.8 }, w = 3, hits = { { kind = "arc", from = 0.82, to = 1.02, r = 3.2, ang = 50, dmg = 11, parry = true } } },
			{ clip = "slam", speed = 1, lock = 0.70, stop = 2.4, range = { 0, 2.8 }, w = 2, hits = { { kind = "arc", from = 1.00, to = 1.12, r = 2.6, ang = 60, dmg = 14, slam = 0.8 } } },
		} },
	yanushi = { name = "家主", hp = 3300, body = 1.05, move = "walk", v = 1.7, near = 2.9, gain = 50, flinch = 700, big = true, mid = true, low = "Hips", area = { 0, 27, 6.8 }, react = { hit = { "hit", 1.0, 1 }, parry = { "kneel", 3.2, 1.0 } },
		attacks = {
			{ clip = "smash", speed = 1, lock = 0.85, stop = 2.8, range = { 0, 3.8 }, w = 4, hits = { { kind = "arc", from = 1.24, to = 1.38, r = 3.1, ang = 45, dmg = 17, slam = 1.5, parry = true } } },
			{ clip = "sweep", speed = 1, lock = 0.70, stop = 2.5, range = { 0, 3.8 }, w = 3, hits = { { kind = "arc", from = 1.08, to = 1.34, r = 3.2, ang = 95, dmg = 14, parry = true } } },
			{ clip = "stomp", speed = 1, lock = 0.60, stop = 2.2, range = { 0, 5.0 }, w = 2, hits = { { kind = "ring", from = 1.12, to = 1.64, r = 4.6, speed = 10.5, dmg = 12, slam = 1.6 } } },
		} },
	gashadokuro = { name = "がしゃどくろ", hp = 7600, body = 1.10, move = "walk", v = 1.8, near = 3.0, gain = 84, flinch = 1e9, big = true, boss = true, born = "rise", bornSec = 4.0, low = "Hips", area = { 0, 108, 15.2 }, react = { parry = { "hit", 1.1, 1 }, kneel = { "kneel", 3.6, 0.95 } },
		attacks = {
			{ clip = "slam", speed = 1, lock = 0.85, stop = 2.6, range = { 0, 4.2 }, w = 4, hits = { { kind = "arc", from = 1.20, to = 1.34, r = 3.4, ang = 45, dmg = 18, slam = 1.8, parry = true } } },
			{ clip = "sweep", speed = 1, lock = 0.70, stop = 2.6, range = { 0, 4.0 }, w = 3, hits = { { kind = "arc", from = 1.10, to = 1.44, r = 3.3, ang = 100, dmg = 15, parry = true } } },
			{ clip = "bite", speed = 1, lock = 0.65, stop = 2.1, range = { 0, 3.6 }, w = 3, hits = { { kind = "arc", from = 0.96, to = 1.12, r = 3.2, ang = 50, dmg = 16, parry = true } } },
			{ clip = "fire", speed = 1, lock = 1.10, stop = 3.2, range = { 2.2, 14 }, w = 3, souls = 1.4, hits = { { kind = "lines", from = 1.40, to = 1.90, n = 3, spread = 24, len = 10, speed = 20, width = 0.8, dmg = 11 }, { kind = "lines", from = 1.96, to = 2.46, n = 4, spread = 22, len = 10, speed = 20, width = 0.8, dmg = 11 } } },
			{ clip = "slam", speed = 1.25, lock = 0.95, stop = 2.6, range = { 0, 99 }, v = 6.0, delay = 0.45, dur = 0.75, w = 0, hits = { { kind = "arc", from = 1.20, to = 1.36, r = 3.6, ang = 60, dmg = 20, slam = 1.8, parry = true } } }, -- 闇の中で、動いた者へ
		} },
	-- 忘れ浜。水を撒く者・歩く甲羅・針の尾で薙ぐ鮫・灯籠を抱いた、見上げる黒い影
	funayurei = { name = "船幽霊", hp = 270, body = 0.38, move = "run", v = 2.0, near = 2.2, gain = 11, flinch = 90, low = "HemF",
		attacks = {
			{ clip = "swing", speed = 1, lock = 0.62, stop = 1.5, range = { 0, 2.8 }, w = 3, hits = { { kind = "arc", from = 0.88, to = 1.04, r = 2.5, ang = 55, dmg = 11, parry = true } } },
			{ clip = "scoop", speed = 1, lock = 0.80, stop = 1.9, range = { 1.8, 6.0 }, w = 2, water = true, hits = { { kind = "lines", from = 1.06, to = 1.52, n = 3, spread = 24, len = 5.6, speed = 13, width = 0.6, dmg = 9 } } },
		} },
	bakegani = { name = "化け蟹", hp = 460, body = 0.95, move = "walk", v = 1.6, near = 2.5, gain = 14, flinch = 190, guard = 0.25, low = "Hips",
		attacks = {
			{ clip = "snip", speed = 1, lock = 0.74, stop = 1.8, range = { 0, 3.4 }, w = 3, hits = { { kind = "arc", from = 0.98, to = 1.14, r = 3.0, ang = 55, dmg = 12, parry = true } } },
			{ clip = "slam", speed = 1, lock = 0.80, stop = 2.0, range = { 0, 3.2 }, w = 2, hits = { { kind = "arc", from = 1.08, to = 1.20, r = 2.9, ang = 60, dmg = 15, slam = 1.0 } } },
		} },
	isonade = { name = "磯撫で", hp = 3700, body = 1.35, move = "walk", v = 1.9, near = 3.4, gain = 52, flinch = 760, big = true, mid = true, born = "rise", bornSec = 1.7, low = "Hips", react = { hit = { "hit", 0.9, 1 }, parry = { "kneel", 3.2, 1.0 } },
		attacks = {
			{ clip = "bite", speed = 1, lock = 0.72, stop = 1.7, range = { 0, 4.4 }, w = 4, hits = { { kind = "arc", from = 0.92, to = 1.08, r = 3.9, ang = 45, dmg = 17, parry = true } } },
			{ clip = "swipe", speed = 1, lock = 0.40, stop = 2.4, range = { 0, 4.4 }, w = 3, hits = { { kind = "body", from = 1.24, to = 1.60, r = 3.9, dmg = 16, parry = true } } }, -- 尾の針は、体のまわりを全部薙ぐ
			{ clip = "leap", speed = 1, lock = 0.52, stop = 2.2, range = { 4.0, 10 }, w = 2, v = 6, leap = 1.8, delay = 0.62, dur = 0.58, high = { 0.70, 1.06 }, water = true, hits = { { kind = "body", from = 1.12, to = 1.36, r = 2.6, dmg = 18, parry = true }, { kind = "ring", from = 1.26, to = 1.72, r = 5.0, speed = 11, dmg = 10, slam = 1.6 } } },
		} },
	umibozu = { name = "海坊主", hp = 8200, body = 1.10, move = "walk", v = 1.5, near = 3.0, gain = 90, flinch = 1e9, big = true, boss = true, born = "rise", bornSec = 4.3, low = "Hips", react = { parry = { "hit", 1.1, 1 }, kneel = { "kneel", 3.8, 0.95 } },
		attacks = {
			{ clip = "slam", speed = 1, lock = 1.00, stop = 2.6, range = { 0, 4.2 }, w = 4, water = true, hits = { { kind = "arc", from = 1.38, to = 1.52, r = 3.7, ang = 45, dmg = 19, slam = 1.8, parry = true } } },
			{ clip = "sweep", speed = 1, lock = 0.85, stop = 2.5, range = { 0, 4.0 }, w = 3, water = true, hits = { { kind = "arc", from = 1.30, to = 1.66, r = 3.7, ang = 100, dmg = 16, parry = true } } },
			{ clip = "wave", speed = 1, lock = 1.20, stop = 3.1, range = { 2.0, 14 }, w = 3, water = true, hits = { { kind = "lines", from = 1.68, to = 2.68, n = 1, spread = 0, len = 9, speed = 9, width = 2.0, dmg = 17, slam = 1.4 } } }, -- 津波。横へ走って抜ける
			{ clip = "uzu", speed = 1, lock = 0.90, stop = 3.8, range = { 2.0, 16 }, w = 2, water = true, whirl = 0.95, hits = { { kind = "spot", from = 2.10, to = 3.10, r = 2.3, dmg = 14, bind = 0.8 } } }, -- 潮渦。足元に渦が見えたら、離れる
		} },
	-- 鵺の宿。濡れた床を滑る舌・笠を薙ぐ狸・空の茶釜
	akaname = { name = "垢嘗め", hp = 340, body = 0.40, move = "run", v = 2.4, near = 2.0, gain = 12, flinch = 100, low = "Hips",
		attacks = {
			{ clip = "lick", speed = 1, lock = 0.62, stop = 1.75, range = { 0, 2.6 }, w = 3, hits = { { kind = "arc", from = 0.78, to = 0.98, r = 2.4, ang = 32, dmg = 12, parry = true } } },
			{ clip = "sweep", speed = 1, lock = 0.66, stop = 2.0, range = { 0, 2.4 }, w = 2, hits = { { kind = "arc", from = 0.84, to = 1.16, r = 2.2, ang = 95, dmg = 11, parry = true } } },
			{ clip = "slide", speed = 1, lock = 0.56, stop = 2.2, range = { 2.0, 4.6 }, w = 4, wet = true, hits = { { kind = "body", from = 0.88, to = 1.42, r = 0.95, dmg = 13, parry = true } } }, -- 床が濡れている間だけ。脇を抜けて、背後へ回る
		} },
	-- 陽子編一章：机と椅子が組み合わさった獣。低く跳んで噛み、近いと前脚で薙ぐ
	yotsuashi = { name = "四つ脚", hp = 380, body = 0.45, move = "run", v = 2.8, near = 2.0, gain = 12, flinch = 120, low = "Hips", born = "rise", bornSec = 2.4,
		attacks = {
			{ clip = "tsume", speed = 1, lock = 0.62, stop = 1.75, range = { 0, 2.4 }, w = 3, hits = { { kind = "arc", from = 0.76, to = 0.98, r = 2.2, ang = 75, dmg = 12, parry = true } } },
			{ clip = "tobi", speed = 1, lock = 0.62, stop = 2.1, range = { 1.8, 4.6 }, w = 4, hits = { { kind = "body", from = 0.84, to = 1.20, r = 1.05, dmg = 14, parry = true } } },
		} },
	-- 影法師：三本足の古い写真機。皿を上げたら閃光（音が高くなって、一拍）。蛇腹を縮めたら突く
	kageboshi = { name = "影法師", hp = 620, body = 0.45, move = "run", v = 2.2, near = 2.2, gain = 18, flinch = 170, low = "Hips", born = "rise", bornSec = 2.4,
		attacks = {
			{ clip = "harai", speed = 1, lock = 0.58, stop = 1.7, range = { 0, 2.3 }, w = 3, hits = { { kind = "arc", from = 0.76, to = 0.98, r = 2.2, ang = 85, dmg = 12, parry = true } } },
			{ clip = "tsuki", speed = 1, lock = 0.68, stop = 1.9, range = { 1.4, 3.4 }, w = 4, hits = { { kind = "arc", from = 0.82, to = 1.02, r = 2.0, ang = 32, dmg = 15, parry = true } } },
			{ clip = "senko", speed = 1, lock = 0.84, stop = 2.1, range = { 1.2, 6.0 }, w = 3, flash = { 0.40, 1.00 }, hits = { { kind = "arc", from = 1.00, to = 1.12, r = 4.6, ang = 42, dmg = 13, parry = true } } },
		} },
	-- 点呼：人の名を呼んだら返事をして静める。自分の名には、返事をしない（呼ぶ・引き寄せるは Quest と Kosha が決める）
	tenko = { name = "点呼", hp = 9200, body = 0.55, move = "run", v = 2.3, near = 2.6, gain = 95, flinch = 1e9, big = true, boss = true, yobu = true, float = true, born = "rise", bornSec = 3.0, low = "Hips", area = { 0, -189, 8.2 }, react = { parry = { "hit", 0.8, 1 }, kneel = { "kneel", 3.8, 1 } },
		attacks = {
			{ clip = "nagi", speed = 1, lock = 0.80, stop = 2.1, range = { 0, 3.4 }, w = 4, hits = { { kind = "arc", from = 0.92, to = 1.12, r = 3.0, ang = 95, dmg = 16, parry = true } } }, -- 指し棒を、床すれすれに薙ぐ
			{ clip = "tsuki", speed = 1, lock = 0.84, stop = 2.0, range = { 1.6, 5.6 }, w = 4, v = 5, delay = 0.90, dur = 0.22, hits = { { kind = "arc", from = 0.94, to = 1.12, r = 3.3, ang = 26, dmg = 18, parry = true } } },
			{ clip = "kane", speed = 1, lock = 1.10, stop = 2.7, range = { 0, 6 }, w = 3, hits = { { kind = "ring", from = 1.26, to = 1.72, r = 4.4, speed = 10, dmg = 10 }, { kind = "ring", from = 1.80, to = 2.30, r = 4.8, speed = 10, dmg = 10 } } }, -- 胸の鐘を二度振る。音の輪が二つ
			{ clip = "tataki", speed = 1, lock = 1.10, stop = 3.0, range = { 0, 4.4 }, w = 3, v = 4, delay = 1.14, dur = 0.20, hits = { { kind = "circle", from = 1.32, to = 1.44, r = 1.7, at = 2.0, dmg = 22 }, { kind = "ring", from = 1.36, to = 1.86, r = 4.2, speed = 11, dmg = 11, slam = 1.6 } } },
		} },
	-- 陽子編二章。上履き：左だけ・右だけで来る。左右を続けて祓うと揃い、仲間も一瞬止まる（ashi）
	uwabaki = { name = "上履き", hp = 190, body = 0.50, move = "run", v = 2.3, near = 1.5, gain = 8, flinch = 70, low = "Hips", ashi = true, squat = 0.7, born = "rise", bornSec = 2.0, react = { hit = { "hit", 0.55, 1 }, parry = { "kneel", 2.4, 1 }, kneel = { "kneel", 2.9, 1 } },
		attacks = {
			{ clip = "kami", speed = 1, lock = 0.56, stop = 1.7, range = { 0, 2.6 }, w = 4, v = 3.4, delay = 0.60, dur = 0.38, hits = { { kind = "body", from = 0.72, to = 1.00, r = 0.85, dmg = 9, parry = true } } }, -- つま先の口を開けて、突っこむ
			{ clip = "fumi", speed = 1, lock = 0.52, stop = 2.0, range = { 1.2, 4.2 }, w = 3, v = 4, leap = 0.3, delay = 0.56, dur = 0.56, high = { 0.74, 1.06 }, hits = { { kind = "body", from = 1.12, to = 1.24, r = 0.95, dmg = 12, parry = true } } }, -- 跳んで、踏みつける
		} },
	-- 跳び箱：段を二つ飛ばして、九つ数えるほどで積み直し、上から落ちる（boo）。先に二つとも斬ると、崩れる
	tobibako = { name = "跳び箱", hp = 4400, body = 0.72, move = "run", v = 2.3, near = 2.3, gain = 56, flinch = 900, big = true, mid = true, low = "Hips", nage = 3, boo = { 5, 4 }, born = "rise", bornSec = 2.4, area = { 0, -108, 5.4 }, react = { hit = { "hit", 0.65, 1 }, parry = { "hit", 1.9, 0.4 }, kneel = { "kneel", 3.0, 1 } },
		attacks = {
			{ clip = "mawashi", speed = 1, lock = 0.56, stop = 1.9, range = { 0, 3.0 }, w = 4, hits = { { kind = "arc", from = 0.72, to = 1.00, r = 2.5, ang = 105, dmg = 15, parry = true } } }, -- 真ん中の段が、ぐるりと回って打つ
			{ clip = "tsubushi", speed = 1, lock = 0.60, stop = 2.4, range = { 2.0, 8.0 }, w = 3, v = 5, leap = 0.6, delay = 0.64, dur = 0.66, high = { 0.84, 1.24 }, hits = { { kind = "body", from = 1.32, to = 1.46, r = 1.5, dmg = 18 }, { kind = "ring", from = 1.36, to = 1.80, r = 3.4, speed = 9, dmg = 10, slam = 1.5 } } },
			{ clip = "mawashi", speed = 1, lock = 0.56, stop = 1.9, range = { 0, 99 }, w = 0, hits = { { kind = "arc", from = 0.72, to = 1.00, r = 2.5, ang = 105, dmg = 13, parry = true } } }, -- 段を、二つ飛ばす
			{ clip = "tsubushi", speed = 0.9, lock = 0.60, stop = 2.4, range = { 0, 99 }, w = 0, v = 5, leap = 0.2, delay = 0.64, dur = 0.66, high = { 0.84, 1.24 }, hits = { { kind = "body", from = 1.32, to = 1.46, r = 1.5, dmg = 18 }, { kind = "ring", from = 1.36, to = 1.90, r = 4.2, speed = 9, dmg = 11, slam = 1.6 } } }, -- 一段足りない
			{ clip = "tsubushi", speed = 0.85, lock = 0.60, stop = 2.6, range = { 0, 99 }, w = 0, v = 5, leap = 0.2, delay = 0.64, dur = 0.66, high = { 0.84, 1.24 }, hits = { { kind = "body", from = 1.32, to = 1.46, r = 1.8, dmg = 26 }, { kind = "ring", from = 1.36, to = 2.00, r = 6.0, speed = 9.5, dmg = 16, slam = 2.2 } } }, -- 七段まで、積み直した
		} },
	danhen = { name = "跳び箱の段", like = "tobibako", hp = 1, body = 0.70, move = "idle", v = 0, near = 1, gain = 0, flinch = 1e9, big = true, still = "idle", hen = true, low = "Hips", attacks = {} },
	-- 段数え：一から十三まで数え、十三で体ごと打ちつける（jusan）。いま光った段を斬ると、数え直しになる。数えは Mobs と Dan13 が決める
	dankazoe = { name = "段数え", hp = 9600, body = 0.60, reach = 3.2, move = "run", v = 2.2, near = 2.6, gain = 95, flinch = 1e9, big = true, boss = true, jusan = 4, born = "rise", bornSec = 3.0, low = "Hips", area = { 0, 260, 9.4 }, react = { parry = { "hit", 0.8, 1 }, kneel = { "kneel", 3.8, 1 } },
		attacks = {
			{ clip = "kami", speed = 1, lock = 0.66, stop = 1.9, range = { 0, 5.0 }, w = 4, v = 5.5, delay = 0.68, dur = 0.20, hits = { { kind = "arc", from = 0.78, to = 0.96, r = 3.4, ang = 30, dmg = 17, parry = true } } }, -- 首を縮めて、低く突き出す
			{ clip = "nagi", speed = 1, lock = 0.70, stop = 2.0, range = { 0, 3.8 }, w = 4, hits = { { kind = "arc", from = 0.84, to = 1.14, r = 3.5, ang = 100, dmg = 16, parry = true } } }, -- 首を横へ、大きく振る
			{ clip = "uchi", speed = 1, lock = 0.96, stop = 2.5, range = { 0, 4.6 }, w = 3, hits = { { kind = "circle", from = 1.14, to = 1.26, r = 1.8, at = 2.1, dmg = 20 }, { kind = "ring", from = 1.18, to = 1.66, r = 4.0, speed = 10, dmg = 10, slam = 1.6 } } },
			{ clip = "uchi", speed = 0.9, lock = 0.96, stop = 2.7, range = { 0, 99 }, w = 0, hits = { { kind = "circle", from = 1.14, to = 1.26, r = 2.4, at = 2.1, dmg = 30 }, { kind = "ring", from = 1.18, to = 2.00, r = 8.0, speed = 10.5, dmg = 18, slam = 2.4 } } }, -- 十三：体ごと
		} },
	-- 音符の虫：一列に並んで走る。先頭を祓うと、後ろがつまずく（retsu）。列のつながりは Mobs が決める
	onpumushi = { name = "音符の虫", hp = 170, body = 0.48, move = "run", v = 2.6, near = 1.5, gain = 7, flinch = 60, low = "Hips", retsu = 1.05, squat = 0.7, born = "rise", bornSec = 2.0, react = { hit = { "hit", 0.55, 1 }, parry = { "kneel", 2.2, 1 }, kneel = { "kneel", 3.0, 1 } },
		attacks = {
			{ clip = "kami", speed = 1, lock = 0.54, stop = 1.6, range = { 0, 2.0 }, w = 4, hits = { { kind = "arc", from = 0.68, to = 0.84, r = 1.7, ang = 50, dmg = 9, parry = true } } }, -- 頭を引いて、かみつく
			{ clip = "koro", speed = 1, lock = 0.60, stop = 2.1, range = { 1.4, 5.6 }, w = 3, v = 4.6, delay = 0.70, dur = 0.66, hits = { { kind = "body", from = 0.72, to = 1.36, r = 0.80, dmg = 11, parry = true } } }, -- 丸まって、転がって来る
		} },
	-- 大きな音符の虫：七匹が、一本の曲のようにつながる。端から祓うと短くなり、真ん中を祓うと二つに分かれて怒る（kusari）
	onpuren = { name = "大きな音符の虫", like = "onpumushi", hp = 520, body = 0.48, move = "run", v = 3.0, near = 1.8, gain = 11, flinch = 1e9, big = true, low = "Hips", retsu = 1.0, kusari = true, squat = 0.3, born = "rise", bornSec = 2.0, area = { 0, -101, 5.4 }, react = { hit = { "hit", 0.6, 1 }, parry = { "kneel", 2.4, 1 }, kneel = { "kneel", 3.0, 1 } },
		attacks = {
			{ clip = "kami", speed = 1, lock = 0.54, stop = 1.6, range = { 0, 2.2 }, w = 4, hits = { { kind = "arc", from = 0.68, to = 0.84, r = 1.7, ang = 55, dmg = 13, parry = true } } },
			{ clip = "koro", speed = 1, lock = 0.60, stop = 2.1, range = { 1.6, 7.0 }, w = 4, v = 6.0, delay = 0.70, dur = 0.66, hits = { { kind = "body", from = 0.72, to = 1.36, r = 0.85, dmg = 15, parry = true } } },
		} },
	-- 夜鳴き：ピアノの獣。子守唄が流れている間だけ、足が止まる（uta）。唄は、床に残った五つの鍵を順に踏むと流れる。数えは Quest と Kyoku が決める
	yopiano = { name = "夜鳴き", hp = 10400, body = 0.78, reach = 1.5, move = "run", v = 2.9, near = 2.8, gain = 98, flinch = 1e9, big = true, boss = true, yobu = true, naki = true, born = "rise", bornSec = 3.2, low = "Hips", area = { 0, -61.9, 5.6 }, react = { parry = { "hit", 0.8, 1 }, kneel = { "kneel", 3.6, 0.85 } },
		attacks = {
			{ clip = "kami", speed = 1, lock = 0.80, stop = 2.2, range = { 1.4, 5.0 }, w = 4, hits = { { kind = "arc", from = 0.98, to = 1.14, r = 2.9, ang = 42, dmg = 18, parry = true } } }, -- 鍵の牙で、かみつく
			{ clip = "nagi", speed = 1, lock = 0.84, stop = 2.4, range = { 0, 3.8 }, w = 4, hits = { { kind = "arc", from = 1.03, to = 1.28, r = 3.7, ang = 115, dmg = 16, parry = true } } }, -- 弦の尾で、横になぐ
			{ clip = "futa", speed = 1, lock = 0.90, stop = 3.0, range = { 0, 5.6 }, w = 3, hits = { { kind = "ring", from = 1.00, to = 1.40, r = 4.4, speed = 11, dmg = 11, slam = 1.2 }, { kind = "ring", from = 1.50, to = 1.94, r = 4.8, speed = 11, dmg = 11, slam = 1.2 }, { kind = "ring", from = 2.00, to = 2.56, r = 6.2, speed = 11, dmg = 13, slam = 1.8 } } }, -- 蓋を三度打ち合わせて、音の輪を広げる
			{ clip = "fumi", speed = 1, lock = 0.46, stop = 2.2, range = { 2.4, 99 }, w = 3, kami = true, hits = { { kind = "circle", from = 0.50, to = 0.60, r = 1.5, at = 0.9, dmg = 9 }, { kind = "circle", from = 0.88, to = 0.98, r = 1.5, at = 0.9, dmg = 9 }, { kind = "lines", from = 1.50, to = 2.30, n = 5, spread = 20, len = 10, speed = 12.5, width = 0.55, dmg = 12 } } }, -- 脚を踏み鳴らし、譜面の紙を飛ばす
		} },
	bakedanuki = { name = "化け狸", hp = 4300, body = 0.62, move = "run", v = 1.5, near = 2.4, gain = 56, flinch = 860, big = true, mid = true, low = "Hips", yield = true, boo = 3, area = { 0, -100, 5.6 }, react = { hit = { "hit", 0.8, 1 }, parry = { "kneel", 3.4, 1.5 }, kneel = { "kneel", 5.2, 1 } },
		attacks = {
			{ clip = "kasa", speed = 1, lock = 0.84, stop = 2.4, range = { 0, 3.0 }, w = 4, hits = { { kind = "arc", from = 1.10, to = 1.36, r = 2.5, ang = 95, dmg = 17, parry = true } } }, -- 笠を外し、右から左へ薙ぐ
			{ clip = "shiri", speed = 1, lock = 0.60, stop = 2.9, range = { 2.2, 8.0 }, w = 3, v = 5, leap = 1.4, delay = 0.70, dur = 0.66, high = { 0.80, 1.24 }, hits = { { kind = "body", from = 1.32, to = 1.44, r = 1.5, dmg = 19 }, { kind = "ring", from = 1.36, to = 1.80, r = 3.8, speed = 11, dmg = 11, slam = 1.8 } } },
			{ clip = "hara", speed = 1, lock = 0.90, stop = 2.6, range = { 0, 5.2 }, w = 3, hits = { { kind = "ring", from = 1.66, to = 2.16, r = 4.6, speed = 11, dmg = 13, slam = 0.9 } } }, -- 腹鼓。二つ目の音で、輪が広がる
		} },
	kama = { name = "茶釜", hp = 1, body = 0.66, move = "idle", v = 0, near = 1, gain = 0, flinch = 1e9, big = true, still = "kama", low = "Hips", attacks = {} },
	-- 雲外鏡：直前に見せられた技だけを返す（echo）。軽い技を返している隙の溜め斬りで、ひびが入る
	ungaikyo = { name = "雲外鏡", hp = 4600, body = 0.60, move = "run", v = 2.0, near = 2.3, gain = 52, flinch = 940, big = true, mid = true, float = true, low = "Hips", crack = true, born = "rise", bornSec = 2.1, area = { 0, -36, 6 }, react = { hit = { "hit", 0.7, 1 }, parry = { "kneel", 2.4, 1.4 }, kneel = { "kneel", 3.4, 1 } },
		attacks = {
			{ clip = "naguri", speed = 1, lock = 0.50, stop = 2.0, range = { 0, 2.8 }, w = 4, echo = "karui", hits = { { kind = "arc", from = 0.60, to = 0.76, r = 2.4, ang = 75, dmg = 12, parry = true }, { kind = "arc", from = 1.08, to = 1.24, r = 2.5, ang = 75, dmg = 13, parry = true } } }, -- 右の袖、左の袖
			{ clip = "tobi", speed = 1, lock = 0.58, stop = 2.1, range = { 2.4, 12 }, w = 3, echo = "karui", hits = { { kind = "body", from = 0.70, to = 1.10, r = 1.05, dmg = 15, parry = true } } }, -- 縁を立てて、滑って突く
			{ clip = "tataki", speed = 1, lock = 1.05, stop = 2.8, range = { 0, 3.6 }, w = 4, echo = "tame", hits = { { kind = "circle", from = 1.26, to = 1.38, r = 1.5, at = 0.9, dmg = 22 }, { kind = "ring", from = 1.32, to = 1.74, r = 3.8, speed = 10, dmg = 11, slam = 1.5 } } }, -- 高く浮き、鏡ごと倒れ込む
			{ clip = "hikari", speed = 1, lock = 1.06, stop = 3.0, range = { 0, 13 }, w = 4, echo = "ougi", light = 1.06, hits = { { kind = "lines", from = 1.40, to = 1.74, n = 3, spread = 24, len = 11, speed = 42, width = 0.62, dmg = 20 } } }, -- 目を見開くと、三筋の光
		} },
	-- 鵺：猿の腕（澪）・虎の跳び（源次）・蛇の尾（おたま）。名を呼ばれて離れた動きは、二度と出ない。最後に残るのは、立ち上がって両の拳を落とす、泣き声だけの技
	nue = { name = "鵺", hp = 9800, body = 0.85, move = "run", v = 2.4, near = 2.7, gain = 95, flinch = 1e9, big = true, boss = true, souls = true, born = "roar", bornSec = 3.1, low = "Hips", area = { 0, 43, 9 }, react = { parry = { "hit", 0.9, 1 }, kneel = { "kneel", 3.4, 1 } },
		attacks = {
			{ clip = "ude", speed = 1, lock = 0.84, stop = 2.25, range = { 0, 3.8 }, w = 4, soul = "mio", hits = { { kind = "arc", from = 1.03, to = 1.28, r = 3.5, ang = 75, dmg = 18, parry = true } } }, -- 左の手だけで、外から内へ薙ぐ
			{ clip = "tobi", speed = 1, lock = 0.60, stop = 2.45, range = { 0, 14 }, w = 4, soul = "genji", v = 6, leap = 1.2, delay = 0.86, dur = 0.54, high = { 0.96, 1.26 }, isle = true, hits = { { kind = "body", from = 1.24, to = 1.42, r = 1.6, dmg = 20 }, { kind = "ring", from = 1.38, to = 1.80, r = 4.0, speed = 11, dmg = 11, slam = 1.8 } } }, -- 湯に触れず、いちばん近い畳へ跳ぶ
			{ clip = "haku", speed = 1, lock = 0.60, stop = 2.40, range = { 0, 3.8 }, w = 4, soul = "otama", hits = { { kind = "ring", from = 1.20, to = 1.62, r = 3.5, speed = 9, dmg = 15 } } }, -- 伏せて一回り。蛇の尾が、足元だけを払う。跳べば、下を抜ける
			{ clip = "naki", speed = 1, lock = 1.30, stop = 2.9, range = { 0, 4.6 }, w = 2, water = true, bolt = true, hits = { { kind = "circle", from = 1.66, to = 1.78, r = 1.7, at = 2.4, dmg = 24 }, { kind = "ring", from = 1.70, to = 2.20, r = 5.2, speed = 11, dmg = 12, slam = 2.0 } } },
		} },
	-- 絡新婦の影：天井から糸で吊られた、中身の無い写し。斬ると、糸になって弾ける
	kage = { name = "", like = "jorogumo", fake = true, hp = 9999, body = 0.92, move = "walk", v = 1.5, near = 2.7, gain = 0, flinch = 1e9, big = true, low = "Hips", area = { 0, 150, 13.4, 8.4 },
		attacks = {
			{ clip = "claw", speed = 0.92, lock = 0.55, stop = 2.0, range = { 0, 3.6 }, w = 1, hits = { { kind = "arc", from = 0.64, to = 0.82, r = 3.1, ang = 60, dmg = 8, parry = true } } },
			{ clip = "hit", speed = 1, lock = 0.10, stop = 0.75, range = { 0, 99 }, w = 0, thread = 0.02, hits = { { kind = "ring", from = 0.12, to = 0.60, r = 4.2, speed = 11, dmg = 7 } } },
		} },
} :: { [string]: any } do
	(C.mobs :: any)[k] = v
end
-- 大物の仕掛け。tengu: 飛ぶまでの秒・宙にいる長さ・鐘が鳴らせる回数 / ushioni: 壁を回る半径・速さ・高さ
C.ch7 = true -- 七章を出すか。2026-12-29 から公開
C.ch8 = true -- 八章と、おようを出す
C.kitsunebi = true -- 陽子の着せ替え「妖狐・狐火」と、刀「迎え火」を出すか
C.maga = true -- 勾玉（課金の装いと替えられる、めったに手に入らない石）を出すか
C.zeni = true -- 銭（銭丸の店・祓った時の銭・依頼の銭）と番付を出すか
C.omen = true -- お面屋（名無しの札・おようの飾り）。絵が審査を通った札だけが並ぶ
C.duel = true -- 一騎打ち（里の中の試合場）を出すか
C.dan = true -- 一騎打ちの段位（月ごと・番付・褒美の色）を出すか
C.yo1 = true -- 陽子編一章「席のない教室」を出すか。八章の後
C.yo2 = true -- 陽子編二章「十三段目」を出すか。絵は 2027-01-01 に全部審査を通った
C.yo3 = true -- 陽子編三章「弾く人のいない曲」を出すか。絵と模型の審査が全部通ってから
C.jo = true -- 序章「白い着物」（三分の手ほどき）を出すか。見せて、許しをもらってから
C.shin = { kaminari = -2, naraku = 0.35, namidaame = -2, ieji = 0.35 } :: { [string]: number } -- 伝説の四振り。放った力の届く向き（sweep の最後。-2 はまわり全部、0.35 は前）
C.tou = false -- 無限の塔「百灯の塔」を出すか。作りかけ
C.joZeni = 100 -- 序章を初めて終えた人（飛ばした人も）への銭
C.foe = { tenko = { fall = 5.2 }, tobibako = { every = 15, sec = 9, fall = 5.4 }, dankazoe = { every = 15, pace = 0.62, fast = 0.78, fall = 4.7 }, posture = 100, decay = 1.4, parry = 26, tengu = { land = 21, air = 30, bells = 3, fall = 6.2 }, ushioni = { floor = 20, wall = 34, r = 12.4, v = 4.8, h = 4.8, fall = 6.4 }, tsuchigumo = { every = 16, under = 3.2, v = 6.4 }, jorogumo = { every = 26, sec = 14, fall = 5.6 }, honeonna = { every = 20, sec = 8.5, v = 3.4, fall = 5.4 }, gashadokuro = { every = 24, warn = 1.5, sec = 3.6, move = 0.55, fall = 5.6 }, bakedanuki = { every = 18, sec = 11, fall = 5.2 }, nue = { fall = 5.0, cut = 0.14, low = 0.08, rest = 0.25, cry = 9 }, poison = 2 }
-- 大物の大きさ（模型の何倍か）。上の表は等倍の数字なので、間合いと当たりを、ここで一度に広げる。
-- 触れて当たる物は体と同じだけ、地を伝う物は控えめに。歩みは大股になるが、足の運びは重く
C.size = { oni = 2.2, tengu = 2.5, ushioni = 2.6, gama = 2.3, datara = 2.3, kamaitachi = 2.1, tsuchigumo = 2.45, jorogumo = 2.6, kage = 2.6, oboro = 2.5, honeonna = 3.2, yanushi = 2.5, gashadokuro = 3.4, isonade = 1.6, umibozu = 2, bakedanuki = 1.5, kama = 1.5, ungaikyo = 1.3, nue = 1.5, tenko = 1.35 } :: { [string]: number }
do
	local function grow(k: number, a: any)
		local soft = 1 + (k - 1) * 0.6
		if a.range then a.range = { a.range[1] * k * 0.9, a.range[2] > 50 and a.range[2] or math.max(a.range[2], math.min(a.range[2] * k * 0.92, a.range[2] + 4)) } end
		if a.v then a.v *= soft end
		if a.leap then a.leap *= k end
		a.speed = (a.speed or 1) * 0.93
		for _, h in a.hits do
			if h.at then h.at *= k end
			if h.width then h.width *= soft end
			if h.n == 1 then h.len *= k; h.speed *= k end
			if h.r then h.r *= (h.kind == "body" or h.kind == "arc" and h.r < 6) and k * 0.96 or h.kind == "spot" and 1.35 or h.kind == "ring" and math.min(soft, 1.5) or soft end
			if h.kind == "ring" then h.speed *= soft end
			if h.slam then h.slam *= soft end
		end
	end
	for kind, k in C.size do
		local d: any = kind == "oni" and C.boss or (C.mobs :: any)[kind]
		d.size = k
		d.body *= k * 0.88
		if d.near then d.near *= k * 0.74; d.v *= k * 0.72 else d.walk *= k * 0.72 end
		for _, a in (kind == "oni" and C.attacks or d.attacks) :: any do grow(k, a) end
	end
end
-- 催しの討伐：大獅子。高さ十八メートル。下の数字は、十二倍（二十四メートル）の時のメートル。最後に、いまの大きさへ縮める
-- limbs: 刃が届く所 { 骨, 骨, 太さ, 下げる, 前へ, 所 }、turn: 向き直る速さ（ラジアン/秒）、view: 画面を引く時の大きさ、sight: 追ってくる距離、out: 縁の外へも出てくる余地
-- room: 前へ走る長さ（場の外へは走り出さない）、back: 後ろにいる相手へも使う、far: 遠くの一人を狙う
-- fell: 脚を斬ると崩れが溜まり、満ちると倒れる。傷が入るのは、倒れている間の顔だけ。need: 崩すのに要る傷の量, at: 倒れた顔までの距離, r: 顔の広さ, from・to: 顔が地にある間（秒）, rest: 起きてから次に崩せるまで
C.size.shishi = 9
;(C.mobs :: any).shishi = { name = "大獅子", hp = 10500, size = 12, view = 4, body = 6.2, reach = 17, sight = 90, out = 18, turn = 1.3, giant = true, move = "walk", v = 6.4, near = 12, gain = 90, flinch = 1e9, big = true, boss = true, rest = 2.4, area = { 0, 0, 29 },
	-- 登り筋：{ 骨（* は左右）, 体の外へ, 高さ, 前後（−が前）, 面の向き 外・上 }。join: 背のどこへ出るか。back: { 骨, 高さ, 前後, 半分の幅 }
	climb = { grab = 3.4, head = 6, patience = 6.5, linger = 13, shake = "whirl", throw = 1.30, weak = 1.6,
		legs = {
			{ join = 7.0, at = { { "FPaw*", 0.45, 0.06, -0.44 }, { "FLower*", 0.345, 0.34, -0.36 }, { "FLower*", 0.385, 0.52, -0.36 }, { "FUpper*", 0.51, 0.68, -0.38 }, { "Chest", 0.44, 0.88, -0.38 }, { "Chest", 0.42, 1.08, -0.36 }, { "Neck", 0.46, 1.25, -0.34 }, { "Head", 0.46, 1.42, -0.32 }, { "Head", 0.40, 1.57, -0.30, 1, 0.3 }, { "Head", 0.29, 1.70, -0.30, 1, 0.7 } } },
			{ join = 2.0, at = { { "HPaw*", 0.46, 0.06, 0.60 }, { "HMeta*", 0.39, 0.30, 0.58 }, { "HLower*", 0.445, 0.46, 0.56 }, { "HUpper*", 0.54, 0.58, 0.54 }, { "HUpper*", 0.50, 0.72, 0.52 }, { "Rump", 0.47, 0.90, 0.48 }, { "Rump", 0.44, 1.06, 0.46 }, { "Rump", 0.39, 1.18, 0.44, 1, 0.3 }, { "Rump", 0.30, 1.29, 0.42, 1, 0.8 } } },
		},
		back = { { "Rump", 1.30, 0.62, 0.14 }, { "Rump", 1.37, 0.42, 0.17 }, { "Spine", 1.375, 0.22, 0.16 }, { "Chest", 1.50, 0.06, 0.13 }, { "Neck", 1.63, -0.06, 0.12 }, { "Head", 1.72, -0.16, 0.13 }, { "Head", 1.77, -0.30, 0.15 }, { "Head", 1.78, -0.45, 0.15 }, { "Head", 1.78, -0.58, 0.11 } },
	},
	under = 9, fell = { need = 800, leg = 0.2, at = 12, r = 6.5, from = 1.05, to = 9.4, rest = 5, parry = 14, ougi = 60 },
	limbs = {
		{ "FLowerL", "FPawL", 1.7, 1.8, 0, "leg" }, { "FLowerR", "FPawR", 1.7, 1.8, 0, "leg" }, { "HMetaL", "HPawL", 1.7, 1.8, 0, "leg" }, { "HMetaR", "HPawR", 1.7, 1.8, 0, "leg" },
		{ "Head", "Jaw", 3.4, 1.8, 3.0, "face" },
	},
	react = { parry = { "hit", 1.05, 1 }, kneel = { "kneel", 10.7, 0.6 } },
	attacks = {
		{ clip = "bite", speed = 1, lock = 0.62, stop = 2.15, range = { 7, 19 }, w = 4, clack = { 1.0, 1.28 }, hits = { { kind = "circle", at = 12.8, from = 0.95, to = 1.08, r = 4.6, dmg = 17, parry = true }, { kind = "circle", at = 12.8, from = 1.23, to = 1.36, r = 4.6, dmg = 13, parry = true } } },
		{ clip = "claw", speed = 1, lock = 0.60, stop = 2.2, range = { 0, 14 }, w = 4, hits = { { kind = "circle", at = 8.4, from = 0.94, to = 1.12, r = 5.4, dmg = 16, parry = true } } },
		{ clip = "stomp", speed = 1, lock = 0.80, stop = 2.7, range = { 0, 20 }, w = 3, cry = 0.4, hits = { { kind = "circle", at = 8, from = 1.38, to = 1.50, r = 5.4, dmg = 20 }, { kind = "ring", at = 8, from = 1.44, to = 2.74, r = 22, speed = 16, dmg = 11, slam = 3.6 } } },
		{ clip = "whirl", speed = 1, lock = 0.70, stop = 4.2, range = { 10, 20 }, w = 3, mane = true, hits = { { kind = "arc", from = 1.28, to = 1.42, r = 18, ang = 56, dmg = 9, parry = true }, { kind = "arc", from = 1.88, to = 2.02, r = 18, ang = 56, dmg = 9, parry = true }, { kind = "arc", from = 2.48, to = 2.62, r = 18, ang = 56, dmg = 9, parry = true }, { kind = "arc", from = 3.16, to = 3.34, r = 19, ang = 50, dmg = 15, parry = true } } },
		{ clip = "ram", speed = 1, lock = 1.05, stop = 3.2, range = { 18, 44 }, w = 3, room = 32, hits = { { kind = "body", from = 1.28, to = 2.40, r = 6.6, at = 6, dmg = 22 } } },
		{ clip = "spin", speed = 1, lock = 0.10, stop = 2.4, range = { 0, 12 }, w = 0, back = true, hits = { { kind = "body", from = 0.86, to = 1.46, r = 12.4, dmg = 15 } } },
		{ clip = "leap", speed = 1, lock = 0.95, stop = 3.2, range = { 18, 40 }, w = 3, room = 24, high = { 1.05, 1.92 }, hits = { { kind = "body", from = 1.93, to = 2.10, r = 9, dmg = 24 }, { kind = "ring", from = 2.0, to = 3.3, r = 24, speed = 17, dmg = 11, slam = 4.4 } } },
		{ clip = "breath", speed = 1, lock = 1.2, stop = 5.4, range = { 18, 70 }, w = 0, far = true, breath = { 0.15, 2.30, 4.35 }, hits = { { kind = "beam", from = 2.36, to = 4.30, a0 = 30, a1 = -30, t0 = 2.45, t1 = 4.20, r = 2.2, near = 21, far = 46, dmg = 26 } } },
	} }
do
	local d = (C.mobs :: any).shishi
	local k = C.size.shishi / 12
	d.size, d.body, d.reach, d.near, d.v, d.under = 12 * k, d.body * k, d.reach * k, d.near * k, d.v * k, d.under * k
	d.fell.at, d.fell.r = d.fell.at * k, d.fell.r * k
	for _, q in d.limbs do for i = 3, 5 do q[i] *= k end end
	for _, a in d.attacks do
		a.range = { a.range[1] * k, a.breath and a.range[2] or a.range[2] * k }
		if a.room then a.room *= k end
		for _, h in a.hits do
			for _, n in { "at", "r", "near" } do if h[n] then h[n] *= k end end
			if h.kind == "ring" then h.speed *= k; h.slam *= k end
		end
	end
end
C.foe.shishi = { every = 17, first = 9 } -- 溜め光線の間（秒）
-- 村の門：集まれる人数、待つ秒数、門からの距離(m)
C.group = 341221787 -- コミュニティ。入った人は、里の開発者から結灯をもらえる
C.village = { party = 4, near = 13 }
-- 難しさ。hp・dmg: 敵の体力と傷の倍率、pace: 次に攻めてくるまでの間、speed: 振りの速さ、
-- crowd: 同時に攻めてくる数の上乗せ、more: 群れに足す数（2 は毎回、1 は最後だけ）、gift: 素材の倍率
C.level = {
	{ name = "並", line = "かんたん", hp = 1, dmg = 1, pace = 1, speed = 1, crowd = 0, more = 0, gift = 1 },
	{ name = "鬼", line = "むずかしい", hp = 1.5, dmg = 1.7, pace = 0.72, speed = 1.05, crowd = 1, more = 1, gift = 1.5 },
	{ name = "地獄", line = "とてもむずかしい", hp = 2.1, dmg = 2.6, pace = 0.5, speed = 1.1, crowd = 1, more = 2, gift = 2 },
} :: { any }
-- その章を、どの難しさまで越えたか（Cleared の印から）
function C.beaten(cleared: any, id: string, lv: number): boolean
	return table.find(string.split(tostring(cleared or ""), ","), lv == 1 and id or id .. "_" .. lv) ~= nil
end
return C
