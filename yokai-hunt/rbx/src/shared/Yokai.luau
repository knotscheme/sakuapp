--!strict
-- 妖怪図鑑の中身と、初めて出会う時の短い映像。
-- 映像の場面: clip 動き, sec 長さ, from→to カメラの位置 { 右, 高さ, 前 }（頭の高さを 1 とした倍数）, look 見る骨, go 歩み寄る量, speed, fov, turn 右へ振る角度, name この場面で名を出す
export type Shot = { [string]: any }
local Y = {}
Y.order = { "katashiro", "gaki", "karakasa", "kamaitachi", "oni" }
Y.list = {
	katashiro = { name = "形代", yomi = "かたしろ", line = "身代わりに流された紙", text = "人の災いを移され、川へ流された紙の人形。\n返る家が無く、似た姿の者に群がる。", hint = "一枚ずつは弱い。囲まれる前に斬る。",
		shots = {
			{ clip = "idle", sec = 1.9, from = { -0.9, 0.18, 1.5 }, to = { -0.5, 0.3, 1.25 }, sound = "paper", fov = 42 },
			{ clip = "walk", sec = 1.7, from = { 1.5, 0.75, 2.6 }, to = { 1.1, 0.8, 2.3 }, go = 0.6, sound = "rustle", fov = 46 },
			{ clip = "attack", sec = 3.6, stop = 0.62, go = 0.6, was = 0.6, from = { 0.25, 0.7, 3.0 }, to = { 0.2, 0.8, 2.7 }, voice = true, fov = 48, turn = 14, name = true },
		} },
	gaki = { name = "餓鬼", yomi = "がき", line = "満たされなかった空腹", text = "食べても食べても、腹の満ちぬ者。\nかつて誰かが、分けてやれなかった飯の数だけいる。", hint = "低く構えたら、跳びつく合図。横へ避けて斬る。",
		shots = {
			{ clip = "eat", sec = 2.3, from = { -0.7, 0.35, 2.3 }, to = { -0.35, 0.3, 1.8 }, voice = true, fov = 40 },
			{ clip = "idle", sec = 1.5, from = { 0.75, 1.0, 1.35 }, to = { 0.55, 1.0, 1.1 }, sound = "grunt", vol = 0.25, fov = 38 },
			{ clip = "leap", sec = 3.7, stop = 0.72, from = { 0.3, 0.55, 3.4 }, to = { 0.25, 0.65, 3.0 }, voice = true, fov = 52, turn = 14, name = true },
		} },
	karakasa = { name = "唐傘", yomi = "からかさ", line = "捨てられた傘", text = "雨の日に置き去りにされ、骨だけになるまで待った傘。\n持ち主の顔は、もう思い出せない。", hint = "開いた傘は刃を弾く。溜め斬りか、見切りで崩す。",
		shots = {
			{ clip = "hop", sec = 2.2, from = { -1.0, 0.15, 2.4 }, to = { -0.7, 0.2, 2.0 }, go = 0.7, sound = "rustle", fov = 44 },
			{ clip = "idle", sec = 1.6, go = 0.7, was = 0.7, from = { 0.35, 0.9, 1.9 }, to = { 0.25, 0.95, 1.6 }, look = "Eye", voice = true, fov = 36 },
			{ clip = "guard", sec = 3.6, stop = 0.8, go = 0.7, was = 0.7, from = { 0.4, 0.7, 3.8 }, to = { 0.3, 0.75, 3.4 }, sound = "dodge", fov = 52, turn = 14, name = true },
		} },
	kamaitachi = { name = "鎌鼬", yomi = "かまいたち", line = "風に化けた獣", text = "霧竹の森に棲んでいた、親子の獣。\n子を失くした日から、風より速く走るようになった。", hint = "駆ける前に、尾が止まる。見切れば大きく崩れる。",
		shots = {
			{ clip = "run", sec = 1.5, from = { 2.6, 0.5, -0.5 }, to = { 2.2, 0.5, 1.5 }, back = 7, go = 3, sound = "rustle", fov = 58 },
			{ clip = "walk", sec = 2.0, from = { -1.7, 0.5, 2.4 }, to = { -1.3, 0.6, 2.0 }, go = 0.8, voice = true, fov = 44 },
			{ clip = "slash", sec = 3.7, stop = 0.75, go = 0.8, was = 0.8, from = { 0.5, 0.7, 4.0 }, to = { 0.4, 0.8, 3.6 }, sound = "swing_heavy", voice = true, fov = 54, turn = 14, name = true },
		} },
	oni = { name = "赤鬼", yomi = "あかおに", line = "約束を待ち続けた者", text = "帰ると約束した。だから、待った。\n霧の奥で、名も、姿も、忘れるほどに。", hint = "金棒が当たる寸前に見切る。膝をついたら、斬り込む。",
		shots = {
			{ clip = "idle", sec = 2.3, from = { 0.5, 0.06, 1.5 }, to = { 0.35, 0.08, 1.2 }, look = "Hips", sound = "drag", vol = 0.5, fov = 46 },
			{ clip = "walk", sec = 2.1, from = { -0.7, 0.35, 2.2 }, to = { -0.6, 0.35, 1.9 }, go = 0.7, sound = "oni_step", fov = 44 },
			{ clip = "roar", sec = 4.2, stop = 1.5, go = 0.7, was = 0.7, from = { 0.35, 0.45, 2.6 }, to = { 0.28, 0.5, 2.3 }, sound = "roar", fov = 50, turn = 14, name = true },
		} },
} :: { [string]: any }
return Y
