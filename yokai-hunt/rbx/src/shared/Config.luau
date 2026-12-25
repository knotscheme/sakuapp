--!strict
-- 調整する数字はここに集める。長さは m、時間は秒（動きの中の時刻）
local C = {}
C.M = 3.2 -- 1m = 3.2 stud
C.entry = { x = 0, y = -24 } -- 主人公が現れる所（鳥居の手前）
C.bossHome = { x = 0, y = 7 }
C.path = {
	start = { 0, -160 }, trace = { 0, -136 }, glade = { 0, -111 }, fork = { 0, -111 }, yard = { 0, -78 }, last = { 0, -47 }, -- 倒れた時に戻る所
	waves = { glade = { { "katashiro", "katashiro", "katashiro" }, { "katashiro", "katashiro", "katashiro", "katashiro" } }, yard = { { "gaki", "gaki", "gaki" }, { "karakasa", "gaki", "karakasa", "gaki" }, { "kamaitachi" } } },
	gates = { trace = -119.5, yard = -49.5 }, forks = 3, calm = 40,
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
-- 奥義の気：斬る・見切る・避ける・打たれると溜まり、満ちると無双に入れる
C.musou = { need = 100, sec = 11, dmg = 1.35, speed = 1.3, guard = 0.4, parry = 14, dodge = 7, hurt = 0.35 }
-- 無双の締めの技。at: 押してから各太刀が当たるまでの秒数。最後の一つが止めの一撃
C.ougi = { at = { 0.32, 0.46, 0.60, 0.74, 0.88, 1.02, 1.16, 1.30, 2.02 }, dmg = 48, last = 330, reach = 9, free = 2.75 }

-- from〜to: 刃が当たる時刻。cancel: 次の太刀へ。free: 動ける。jinki: 気の溜まり
C.slash = {
	slash1 = { dmg = 30, posture = 2, jinki = 1.6, from = 0.24, to = 0.47, cancel = 0.51, free = 0.70, speed = 1.70, next = "slash2" },
	slash2 = { dmg = 32, posture = 2, jinki = 1.6, from = 0.21, to = 0.50, cancel = 0.54, free = 0.72, speed = 1.70, next = "slash3" },
	slash3 = { dmg = 64, posture = 4, jinki = 3.2, from = 0.38, to = 0.62, cancel = 0.86, free = 0.96, speed = 1.60, next = "slash1" },
	heavy = { dmg = 125, posture = 14, jinki = 6, from = 0.96, to = 1.16, cancel = 1.45, free = 1.50, speed = 1.95, next = "slash1" },
}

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
C.drops = { { "赤鬼の角", 1 }, { "鉄錆の鋲", 3 }, { "煤けた野良着の切れ端", 2 } }
return C
