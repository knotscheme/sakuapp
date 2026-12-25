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
	run = 6.0, drawn = 4.3, walk = 2.0, -- m/s
	safe = 1.4, -- 打たれた後の無敵
}
-- 奥義の気：斬る・見切る・避ける・打たれると溜まり、満ちると奥義を放てる。奥義のあと、そのまま無双が続く
C.musou = { need = 100, sec = 10, dmg = 1.35, speed = 1.3, guard = 0.4, parry = 14, dodge = 7, hurt = 0.35 }
-- 奥義。at: 押してから各太刀が当たるまでの秒数。最後の一つが止めの一撃
C.ougi = { reach = 9, of = {
	mumei = { name = "百夜断ち", at = { 0.32, 0.46, 0.60, 0.74, 0.88, 1.02, 1.16, 1.30, 2.02 }, dmg = 48, last = 330, free = 2.75 },
	shiranagashi = { name = "千枚流し", at = { 0.30, 0.39, 0.48, 0.57, 0.66, 0.75, 0.84, 0.93, 1.02, 1.11, 1.20, 1.95 }, dmg = 30, last = 384, free = 2.7 },
	uemura = { name = "喰い尽くし", at = { 0.35, 0.55, 0.75, 0.95, 1.15, 1.35, 2.05 }, dmg = 60, last = 354, free = 2.8, heal = 40 },
	honeshigure = { name = "骨の雨", at = { 0.55, 0.66, 0.77, 0.88, 0.99, 1.10, 1.21, 1.32, 1.43, 2.15 }, dmg = 42, last = 336, free = 2.95 },
	tsujikaze = { name = "薬忘れ", at = { 0.35, 0.65, 0.95, 1.85, 1.90, 1.95, 2.00, 2.05, 2.15 }, dmg = 49, last = 322, free = 2.8 },
	yakusoku = { name = "遠い約束", at = { 0.55, 1.25, 2.25 }, dmg = 140, last = 360, free = 3.1 },
} }
-- 無双の間の、刀ごとの性質。hand: 一緒に戦う妖怪の一撃 { 傷, 届き(m), 太刀を出してから当たるまでの秒 }。heal: 斬るたびに戻る体力, rain: 遅れて降る骨の割合, wind: 太刀ごとの風の刃, quake: 締めの太刀の地割れ
C.musou.of = {
	mumei = { name = "無明", sec = 10, dmg = 1.2, speed = 1.3, hand = { 16, 3.6, 0.34 } },
	shiranagashi = { name = "雛流し", sec = 10, dmg = 1.05, speed = 1.55, hand = { 13, 4.5, 0.30 } },
	uemura = { name = "餓え", sec = 10, dmg = 1.15, speed = 1.25, heal = 2, hand = { 18, 4.8, 0.34 } },
	honeshigure = { name = "本降り", sec = 10, dmg = 1.2, speed = 1.15, rain = 0.4 },
	tsujikaze = { name = "三番風", sec = 10, dmg = 1.15, speed = 1.4, wind = 18 },
	yakusoku = { name = "鬼の腕", sec = 10, dmg = 1.35, speed = 1.1, quake = 60, hand = { 48, 6, 0.40 } },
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
	sweep = { clip = "sweep", lock = 0.85, stop = 4.4, range = { 1.2, 4.6 }, hits = { { kind = "club", from = 0.90, to = 1.40, dmg = 18, parry = true } } },
	backhand = { clip = "backhand", lock = 0.45, stop = 3.1, hits = { { kind = "club", from = 0.50, to = 0.96, dmg = 16, parry = true } } },
	slam = { clip = "slam", lock = 0.95, stop = 4.4, range = { 1.5, 4.4 }, hits = {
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
-- 村の門：集まれる人数、待つ秒数、門からの距離(m)
C.village = { party = 4, wait = 20, near = 13 }
return C
