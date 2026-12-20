--!strict
-- 変異タイプ（スタイル）と わざの データ。
-- わざは すべて ここの 数字で きまる。新ジョブは ここに たすだけで「参戦」できる。
--  Startup / Active / Recovery … 出るまで / 当たっている / すき（秒）
--  Damage … たまる%   Base / Growth … 吹っとびの きほんと のび   Angle … 前むきを 0 とした 角度（度）
--  Hit … 当たりの 中心（X = 前、Y = 上）と 半径   Lunge … 前に とびだす速さ   SelfVel … じぶんが とぶ速さ（X 前, Y 上）
--  Proj … とびどうぐ（Speed, Life, Radius）
local JobConfig = {}

export type Move = {
	Name: string,
	Startup: number,
	Active: number,
	Recovery: number,
	Damage: number,
	Base: number,
	Growth: number,
	Angle: number,
	Hit: { X: number, Y: number, R: number }?,
	Lunge: number?,
	SelfVel: { X: number, Y: number }?,
	Proj: { Speed: number, Life: number, Radius: number }?,
	PullTo: number?, -- 引きよせ：じぶんの 前 これだけの ところで とめる
	Heavy: boolean?,
	Fx: string,
	-- ここから 特性わざ（くわしくは FighterService）
	Multi: any?, -- れんだ { N, Every, Weak = {…} }（さいごの 1発だけ ほんらいの 吹っとび）
	Place: any?, -- あいての 足もと／頭上／前に 出す { At, Range, Delay, R, H, Fx, Hold, Then, Linger }
	Wave: any?, -- 地面を 走る れんぞく { N, Start, Step, Every, R, H, Fx }
	Script: string?, -- 奥義の しかけ（UltScripts）
	Parts: any?, -- 奥義の 1発ずつの ダメージ
	ProjFx: string?,
	UltRange: number?,
}

export type Job = {
	Id: string,
	Name: string,
	Icon: string,
	Desc: string,
	Color: Color3,
	Weight: number,
	Speed: number,
	Stats: { Power: number, Speed: number, Weight: number },
	Moves: { [string]: Move },
	Elem: string?, -- 新タイプの エフェクトの 種類（goo / zap / vine / ice / rock / wind）
	Locked: boolean?, -- ストーリーで かいほう
	Unlock: string?,
}

JobConfig.MoveKeys = { "attack", "attack2", "attack3", "side", "up", "special", "special2", "special3", "recover", "ult" }

-- れんぞく わざ：まえの わざが おわって すぐ（Window 秒いない）に おなじ ボタンで 次の だんへ
JobConfig.Chain = {
	Window = 0.45,
	Next = { attack = "attack2", attack2 = "attack3", special = "special2", special2 = "special3" },
	Prev = { attack2 = "attack", attack3 = "attack2", special2 = "special", special3 = "special2" },
	Base = { attack2 = "attack", attack3 = "attack", special2 = "special", special3 = "special" },
}

-- 奥義ゲージ（当てる・当てられると たまる）
JobConfig.Ult = { Max = 100, PerDamageDealt = 1.6, PerDamageTaken = 0.9, Freeze = 0.8 }

JobConfig.List = {
	{
		Id = "beast",
		Name = "ビースト",
		Icon = "🐾",
		Desc = "けものの 変異。のびる ツメで リーチが 長く つかいやすい",
		Color = Color3.fromRGB(70, 140, 255),
		Weight = 100,
		Speed = 1,
		Stats = { Power = 3, Speed = 3, Weight = 3 },
		Moves = {
			attack = { Name = "ひっかき", Startup = 0.08, Active = 0.1, Recovery = 0.18, Damage = 5, Base = 22, Growth = 18, Angle = 35, Hit = { X = 3.2, Y = 0.5, R = 2.6 }, Fx = "slash" },
			attack2 = { Name = "逆手ひっかき", Startup = 0.07, Active = 0.1, Recovery = 0.2, Damage = 5, Base = 20, Growth = 16, Angle = 30, Hit = { X = 3.2, Y = 0.7, R = 2.6 }, Fx = "slash2" },
			attack3 = { Name = "回しげり", Startup = 0.1, Active = 0.12, Recovery = 0.3, Damage = 8, Base = 30, Growth = 55, Angle = 38, Hit = { X = 3.4, Y = 0.2, R = 2.9 }, Lunge = 14, Fx = "kickSpin" },
			special2 = { Name = "回転クロー", Startup = 0.1, Active = 0.2, Recovery = 0.3, Damage = 11, Base = 32, Growth = 65, Angle = 50, Hit = { X = 2, Y = 0.8, R = 3.4 }, Lunge = 30, Heavy = true, Fx = "spinClaw" },
			special3 = { Name = "大地さき", Startup = 0.2, Active = 0.14, Recovery = 0.42, Damage = 15, Base = 42, Growth = 100, Angle = 70, Hit = { X = 3, Y = -0.2, R = 3.6 }, Heavy = true, Fx = "slam" },
			side = { Name = "トリプル クロー", Startup = 0.14, Active = 0.3, Recovery = 0.34, Damage = 8, Base = 34, Growth = 92, Angle = 40, Hit = { X = 3.4, Y = 0.5, R = 3 }, Lunge = 26, Multi = { N = 3, Every = 0.1, Weak = { Damage = 3, Base = 16, Growth = 0, Angle = 25 } }, Heavy = true, Fx = "tripleClaw" },
			up = { Name = "クローアッパー", Startup = 0.12, Active = 0.14, Recovery = 0.26, Damage = 9, Base = 32, Growth = 70, Angle = 88, Hit = { X = 0.8, Y = 3.5, R = 3 }, Fx = "slashUp" },
			special = { Name = "とびかかり", Startup = 0.15, Active = 0.18, Recovery = 0.35, Damage = 10, Base = 30, Growth = 60, Angle = 30, Hit = { X = 2.5, Y = 0.3, R = 2.8 }, Lunge = 60, Fx = "dash" },
			ult = { Name = "ビースト・ハント", Startup = 0.12, Active = 1.0, Recovery = 0.3, Damage = 28, Base = 64, Growth = 118, Angle = 82, Script = "hunt", UltRange = 30, Heavy = true, Fx = "ultBeast",
				Parts = { Slash = { Damage = 3, Base = 0, Growth = 0, Angle = 90 }, Finish = { Damage = 10, Base = 64, Growth = 118, Angle = 82 } } },
			recover = { Name = "ワイルドジャンプ", Startup = 0.08, Active = 0.3, Recovery = 0.4, Damage = 7, Base = 28, Growth = 40, Angle = 80, Hit = { X = 1.5, Y = 1.5, R = 3 }, SelfVel = { X = 8, Y = 75 }, Fx = "slashUp" },
		},
	},
	{
		Id = "flame",
		Name = "フレイム",
		Icon = "🔥",
		Desc = "炎の 変異。はなれて 火の玉。ちかづかれたら 大爆発",
		Color = Color3.fromRGB(255, 110, 40),
		Weight = 85,
		Speed = 0.95,
		Stats = { Power = 4, Speed = 2, Weight = 2 },
		Moves = {
			attack = { Name = "ひのこ", Startup = 0.1, Active = 0.08, Recovery = 0.2, Damage = 4, Base = 24, Growth = 15, Angle = 40, Hit = { X = 3, Y = 0.5, R = 2.4 }, Fx = "magic" },
			attack2 = { Name = "ひのこ・れんだ", Startup = 0.08, Active = 0.08, Recovery = 0.2, Damage = 4, Base = 22, Growth = 15, Angle = 38, Hit = { X = 3, Y = 0.6, R = 2.4 }, Fx = "magic2" },
			attack3 = { Name = "火炎キック", Startup = 0.11, Active = 0.12, Recovery = 0.3, Damage = 8, Base = 30, Growth = 55, Angle = 40, Hit = { X = 3.3, Y = 0.3, R = 2.8 }, Lunge = 12, Fx = "flameKick" },
			special2 = { Name = "ツイン ファイア", Startup = 0.12, Active = 0.16, Recovery = 0.3, Damage = 6, Base = 24, Growth = 32, Angle = 30, Proj = { Speed = 78, Life = 1.0, Radius = 1.7, Count = 2, Gap = 0.13, Angles = { 5, -3 } }, ProjFx = "fire", Fx = "fireball" },
			special3 = { Name = "ばくえん ピラー", Startup = 0.18, Active = 0.5, Recovery = 0.4, Damage = 14, Base = 40, Growth = 102, Angle = 86, Place = { At = "feet", Range = 32, Delay = 0.42, R = 3, H = 14, Fx = "firePillar", Linger = { Life = 1.2, Every = 0.35, R = 2.6, H = 10, Damage = 2, Base = 16, Growth = 0, Angle = 80 } }, Heavy = true, Fx = "cast" },
			side = { Name = "かえん ほうしゃ", Startup = 0.14, Active = 0.38, Recovery = 0.32, Damage = 7, Base = 34, Growth = 92, Angle = 36, Hit = { X = 1.5, Y = 0.5, R = 1.9, L = 7 }, Multi = { N = 5, Every = 0.075, Weak = { Damage = 2, Base = 12, Growth = 0, Angle = 20 } }, Heavy = true, Fx = "flamethrower" },
			up = { Name = "ほのおの はしら", Startup = 0.14, Active = 0.12, Recovery = 0.28, Damage = 10, Base = 30, Growth = 75, Angle = 90, Hit = { X = 0, Y = 4, R = 3.2 }, Fx = "pillar" },
			special = { Name = "ファイアボール", Startup = 0.18, Active = 0, Recovery = 0.3, Damage = 8, Base = 26, Growth = 35, Angle = 30, Proj = { Speed = 70, Life = 1.1, Radius = 1.8 }, ProjFx = "fire", Fx = "fireball" },
			ult = { Name = "フェニックス・ダイブ", Startup = 0.12, Active = 1.0, Recovery = 0.35, Damage = 26, Base = 62, Growth = 118, Angle = 70, Script = "phoenix", UltRange = 34, Heavy = true, Fx = "ultFlame",
				Parts = { Blast = { Damage = 22, Base = 62, Growth = 118, Angle = 68 }, Burn = { Damage = 2, Base = 18, Growth = 0, Angle = 80 } } },
			recover = { Name = "ジェットフレイム", Startup = 0.1, Active = 0.12, Recovery = 0.45, Damage = 5, Base = 25, Growth = 30, Angle = 80, Hit = { X = 0, Y = 0.5, R = 3.2 }, SelfVel = { X = 10, Y = 85 }, Fx = "magic" },
		},
	},
	{
		Id = "magnet",
		Name = "マグネット",
		Icon = "🧲",
		Desc = "磁力の 変異。相手を 引きよせて、はじき とばす",
		Color = Color3.fromRGB(235, 60, 80),
		Weight = 105,
		Speed = 0.98,
		Stats = { Power = 4, Speed = 3, Weight = 4 },
		Moves = {
			attack = { Name = "マグネパンチ", Startup = 0.07, Active = 0.08, Recovery = 0.16, Damage = 4, Base = 20, Growth = 14, Angle = 32, Hit = { X = 2.8, Y = 0.6, R = 2.3 }, Fx = "punch" },
			attack2 = { Name = "マグネストレート", Startup = 0.07, Active = 0.08, Recovery = 0.18, Damage = 5, Base = 22, Growth = 16, Angle = 30, Hit = { X = 3, Y = 0.6, R = 2.4 }, Fx = "punch2" },
			attack3 = { Name = "マグネキック", Startup = 0.1, Active = 0.12, Recovery = 0.3, Damage = 8, Base = 30, Growth = 58, Angle = 36, Hit = { X = 3.3, Y = 0.2, R = 2.8 }, Lunge = 10, Fx = "kick" },
			special2 = { Name = "マグネスマッシュ", Startup = 0.13, Active = 0.12, Recovery = 0.32, Damage = 11, Base = 32, Growth = 65, Angle = 60, Hit = { X = 3, Y = 0.5, R = 3.2 }, Lunge = 20, Heavy = true, Fx = "smash" },
			special3 = { Name = "フルはんぱつ", Startup = 0.22, Active = 0.12, Recovery = 0.45, Damage = 15, Base = 44, Growth = 105, Angle = 25, Hit = { X = 4, Y = 0.5, R = 4 }, Heavy = true, Fx = "bigRepel" },
			side = { Name = "じりょく パルス", Startup = 0.16, Active = 0.3, Recovery = 0.34, Damage = 12, Base = 42, Growth = 100, Angle = 22, Hit = { X = 3.5, Y = 0.5, R = 4.2 }, Multi = { N = 2, Every = 0.2, Weak = { Damage = 2, Base = 0, Growth = 0, Angle = 170, PullTo = 2 } }, Heavy = true, Fx = "pulse" },
			up = { Name = "マグネアッパー", Startup = 0.1, Active = 0.12, Recovery = 0.26, Damage = 10, Base = 32, Growth = 75, Angle = 88, Hit = { X = 1.2, Y = 3, R = 2.8 }, Fx = "punchUp" },
			-- 引きよせ：じぶんの 前（PullTo）で とまるように 引っぱる
			special = { Name = "マグネプル", Startup = 0.16, Active = 0.16, Recovery = 0.26, Damage = 3, Base = 46, Growth = 0, Angle = 170, Hit = { X = 9, Y = 0.5, R = 4.2 }, PullTo = 3, Fx = "pull" },
			ult = { Name = "グラビティ・コア", Startup = 0.12, Active = 1.0, Recovery = 0.35, Damage = 26, Base = 64, Growth = 116, Angle = 35, Script = "gravity", UltRange = 40, Heavy = true, Fx = "ultMagnet",
				Parts = { Grab = { Damage = 4, Base = 0, Growth = 0, Angle = 90 }, Burst = { Damage = 22, Base = 64, Growth = 116, Angle = 35 } } },
			recover = { Name = "マグネリフト", Startup = 0.06, Active = 0.25, Recovery = 0.42, Damage = 6, Base = 28, Growth = 40, Angle = 85, Hit = { X = 0.5, Y = 1.2, R = 3 }, SelfVel = { X = 6, Y = 82 }, Fx = "repel" },
		},
	},
	{
		Id = "plant",
		Name = "プラント",
		Icon = "",
		Desc = "植物の 変異。ツタが 長く のびて、はなれた あいても つかまえる",
		Color = Color3.fromRGB(80, 200, 90),
		Weight = 95,
		Speed = 0.97,
		Stats = { Power = 3, Speed = 3, Weight = 3 },
		Elem = "vine",
		Locked = true,
		Unlock = "ビーストの ストーリー 3を クリア",
		Moves = {
			attack = { Name = "ツタ ムチ", Startup = 0.09, Active = 0.1, Recovery = 0.18, Damage = 4, Base = 20, Growth = 15, Angle = 32, Hit = { X = 4, Y = 0.5, R = 2.6 }, Fx = "slash" },
			attack2 = { Name = "ツタ ムチ・かえし", Startup = 0.08, Active = 0.1, Recovery = 0.2, Damage = 4, Base = 20, Growth = 15, Angle = 30, Hit = { X = 4, Y = 0.5, R = 2.6 }, Fx = "slash2" },
			attack3 = { Name = "はっぱ げり", Startup = 0.1, Active = 0.12, Recovery = 0.3, Damage = 7, Base = 30, Growth = 55, Angle = 38, Hit = { X = 3.4, Y = 0.5, R = 2.9 }, Lunge = 10, Fx = "kick" },
			side = { Name = "ツル スパイク", Startup = 0.14, Active = 0.36, Recovery = 0.36, Damage = 13, Base = 36, Growth = 92, Angle = 76, Place = { At = "feet", Range = 20, Delay = 0.28, R = 2.6, H = 9, Fx = "vineSpike" }, Heavy = true, Fx = "cast" },
			up = { Name = "ツタ アッパー", Startup = 0.12, Active = 0.14, Recovery = 0.26, Damage = 9, Base = 32, Growth = 72, Angle = 88, Hit = { X = 0.8, Y = 3.6, R = 3 }, Fx = "slashUp" },
			special = { Name = "ツタ キャッチ", Startup = 0.16, Active = 0.16, Recovery = 0.26, Damage = 3, Base = 46, Growth = 0, Angle = 170, Hit = { X = 10, Y = 0.5, R = 4.2 }, PullTo = 3, Fx = "pull" },
			special2 = { Name = "いばら スピン", Startup = 0.1, Active = 0.24, Recovery = 0.3, Damage = 8, Base = 32, Growth = 66, Angle = 50, Hit = { X = 1, Y = 0.8, R = 3.8 }, Multi = { N = 3, Every = 0.08, Weak = { Damage = 2, Base = 12, Growth = 0, Angle = 60 } }, Heavy = true, Fx = "thornSpin" },
			special3 = { Name = "いばらの おり", Startup = 0.16, Active = 0.5, Recovery = 0.4, Damage = 5, Base = 0, Growth = 0, Angle = 90, Place = { At = "feet", Range = 30, Delay = 0.34, R = 3, H = 10, Fx = "vineCage", Hold = { T = 0.6, Lift = 3 }, Then = { After = 0.6, Damage = 10, Base = 44, Growth = 104, Angle = 62, Fx = "vineSlam" } }, Heavy = true, Fx = "cast" },
			recover = { Name = "ツタ ロープ", Startup = 0.08, Active = 0.3, Recovery = 0.4, Damage = 6, Base = 28, Growth = 40, Angle = 82, Hit = { X = 0.5, Y = 1.5, R = 3 }, SelfVel = { X = 8, Y = 80 }, Fx = "pillar" },
			ult = { Name = "ジャングル・プリズン", Startup = 0.12, Active = 1.3, Recovery = 0.35, Damage = 26, Base = 62, Growth = 116, Angle = 75, Script = "jungle", UltRange = 32, Heavy = true, Fx = "ultPlant",
				Parts = { Grab = { Damage = 6, Base = 0, Growth = 0, Angle = 90 }, Slam = { Damage = 20, Base = 62, Growth = 116, Angle = 75 } } },
		},
	},
	{
		Id = "rock",
		Name = "ロック",
		Icon = "",
		Desc = "岩の 変異。おもくて とばされにくい。一発が とにかく 重い",
		Color = Color3.fromRGB(170, 120, 80),
		Weight = 128,
		Speed = 0.88,
		Stats = { Power = 5, Speed = 1, Weight = 5 },
		Elem = "rock",
		Locked = true,
		Unlock = "ビーストの ストーリー 7を クリア",
		Moves = {
			attack = { Name = "いわ パンチ", Startup = 0.1, Active = 0.1, Recovery = 0.22, Damage = 6, Base = 24, Growth = 18, Angle = 32, Hit = { X = 2.9, Y = 0.5, R = 2.4 }, Fx = "punch" },
			attack2 = { Name = "いわ ストレート", Startup = 0.1, Active = 0.1, Recovery = 0.24, Damage = 6, Base = 24, Growth = 18, Angle = 30, Hit = { X = 3, Y = 0.5, R = 2.5 }, Fx = "punch2" },
			attack3 = { Name = "ロック ハンマー", Startup = 0.14, Active = 0.12, Recovery = 0.36, Damage = 10, Base = 34, Growth = 62, Angle = 55, Hit = { X = 3, Y = 0.5, R = 3 }, Heavy = true, Fx = "smash" },
			side = { Name = "グランド ウェーブ", Startup = 0.22, Active = 0.45, Recovery = 0.42, Damage = 15, Base = 40, Growth = 96, Angle = 72, Wave = { N = 6, Start = 3, Step = 3.3, Every = 0.065, R = 2, H = 7, Fx = "rockSpike" }, Heavy = true, Fx = "groundPound" },
			up = { Name = "いわ つきあげ", Startup = 0.14, Active = 0.12, Recovery = 0.3, Damage = 11, Base = 34, Growth = 78, Angle = 88, Hit = { X = 1, Y = 3, R = 2.9 }, Fx = "punchUp" },
			special = { Name = "いわ なげ", Startup = 0.2, Active = 0, Recovery = 0.34, Damage = 11, Base = 30, Growth = 45, Angle = 35, Proj = { Speed = 56, Life = 1.2, Radius = 2.2, Angles = { 16 }, Gravity = 55 }, ProjFx = "rock", Fx = "fireball" },
			special2 = { Name = "ダブル ロック", Startup = 0.16, Active = 0.18, Recovery = 0.34, Damage = 9, Base = 28, Growth = 42, Angle = 40, Proj = { Speed = 58, Life = 1.2, Radius = 2, Count = 2, Gap = 0.14, Angles = { 30, 10 }, Gravity = 60 }, ProjFx = "rock", Fx = "fireball" },
			special3 = { Name = "ロック ピラー", Startup = 0.2, Active = 0.45, Recovery = 0.45, Damage = 17, Base = 46, Growth = 106, Angle = 84, Place = { At = "feet", Range = 32, Delay = 0.38, R = 2.8, H = 11, Fx = "rockPillar" }, Heavy = true, Fx = "cast" },
			recover = { Name = "マグマ ジャンプ", Startup = 0.1, Active = 0.25, Recovery = 0.5, Damage = 7, Base = 28, Growth = 40, Angle = 82, Hit = { X = 0, Y = 1, R = 3 }, SelfVel = { X = 6, Y = 78 }, Fx = "pillar" },
			ult = { Name = "ゴーレム・フィスト", Startup = 0.12, Active = 1.1, Recovery = 0.4, Damage = 28, Base = 66, Growth = 118, Angle = 75, Script = "golem", UltRange = 36, Heavy = true, Fx = "ultRock",
				Parts = { Fist = { Damage = 22, Base = 64, Growth = 116, Angle = 76 }, Pillar = { Damage = 8, Base = 42, Growth = 92, Angle = 82 } } },
		},
	},
	{
		Id = "ice",
		Name = "アイス",
		Icon = "",
		Desc = "氷の 変異。とがった 氷を とばす。とおくから じわじわ せめる",
		Color = Color3.fromRGB(120, 210, 255),
		Weight = 92,
		Speed = 0.98,
		Stats = { Power = 3, Speed = 3, Weight = 2 },
		Elem = "ice",
		Locked = true,
		Unlock = "フレイムの ストーリー 3を クリア",
		Moves = {
			attack = { Name = "つらら つき", Startup = 0.08, Active = 0.08, Recovery = 0.18, Damage = 4, Base = 20, Growth = 14, Angle = 32, Hit = { X = 3, Y = 0.5, R = 2.4 }, Fx = "punch" },
			attack2 = { Name = "つらら ぎり", Startup = 0.08, Active = 0.1, Recovery = 0.2, Damage = 4, Base = 20, Growth = 15, Angle = 30, Hit = { X = 3.2, Y = 0.5, R = 2.5 }, Fx = "slash2" },
			attack3 = { Name = "アイス キック", Startup = 0.1, Active = 0.12, Recovery = 0.3, Damage = 7, Base = 30, Growth = 55, Angle = 38, Hit = { X = 3.4, Y = 0.5, R = 2.9 }, Fx = "kickSpin" },
			side = { Name = "アイス リンク", Startup = 0.18, Active = 0.3, Recovery = 0.36, Damage = 9, Base = 30, Growth = 84, Angle = 78, Place = { At = "front", X = 6, Delay = 0.08, R = 5.5, H = 4, Life = 1.6, Every = 0.6, Fx = "iceFloor" }, Heavy = true, Fx = "groundPound" },
			up = { Name = "こおりの はしら", Startup = 0.14, Active = 0.12, Recovery = 0.28, Damage = 9, Base = 30, Growth = 74, Angle = 90, Hit = { X = 0, Y = 4, R = 3.2 }, Fx = "pillar" },
			special = { Name = "アイス シャード", Startup = 0.16, Active = 0, Recovery = 0.28, Damage = 7, Base = 24, Growth = 32, Angle = 25, Proj = { Speed = 90, Life = 0.9, Radius = 1.6 }, ProjFx = "ice", Fx = "fireball" },
			special2 = { Name = "トライ シャード", Startup = 0.12, Active = 0, Recovery = 0.3, Damage = 5, Base = 22, Growth = 30, Angle = 25, Proj = { Speed = 86, Life = 0.75, Radius = 1.5, Angles = { 14, 0, -14 } }, ProjFx = "ice", Fx = "fireball" },
			special3 = { Name = "アイス スパイア", Startup = 0.16, Active = 0.5, Recovery = 0.4, Damage = 8, Base = 0, Growth = 0, Angle = 90, Place = { At = "feet", Range = 30, Delay = 0.36, R = 2.8, H = 9, Fx = "iceSpire", Hold = { T = 0.65, Fx = "ice" }, Then = { After = 0.65, Damage = 8, Base = 42, Growth = 102, Angle = 70, Fx = "iceShatter" } }, Heavy = true, Fx = "cast" },
			recover = { Name = "アイス リフト", Startup = 0.1, Active = 0.12, Recovery = 0.45, Damage = 5, Base = 25, Growth = 30, Angle = 80, Hit = { X = 0, Y = 0.5, R = 3.2 }, SelfVel = { X = 9, Y = 84 }, Fx = "magic" },
			ult = { Name = "アブソリュート・ゼロ", Startup = 0.12, Active = 1.3, Recovery = 0.35, Damage = 26, Base = 62, Growth = 116, Angle = 65, Script = "zero", UltRange = 60, Heavy = true, Fx = "ultIce",
				Parts = { Freeze = { Damage = 8, Base = 0, Growth = 0, Angle = 90 }, Shatter = { Damage = 16, Base = 62, Growth = 116, Angle = 62 } } },
		},
	},
	{
		Id = "volt",
		Name = "ボルト",
		Icon = "",
		Desc = "電気の 変異。とても はやい。いなずまの ように とびこむ",
		Color = Color3.fromRGB(255, 220, 60),
		Weight = 88,
		Speed = 1.12,
		Stats = { Power = 2, Speed = 5, Weight = 2 },
		Elem = "zap",
		Locked = true,
		Unlock = "フレイムの ストーリー 7を クリア",
		Moves = {
			attack = { Name = "でんげき ジャブ", Startup = 0.06, Active = 0.08, Recovery = 0.15, Damage = 4, Base = 20, Growth = 13, Angle = 32, Hit = { X = 2.8, Y = 0.5, R = 2.3 }, Fx = "punch" },
			attack2 = { Name = "でんげき ストレート", Startup = 0.06, Active = 0.08, Recovery = 0.16, Damage = 4, Base = 20, Growth = 14, Angle = 30, Hit = { X = 3, Y = 0.5, R = 2.4 }, Fx = "punch2" },
			attack3 = { Name = "いなずま げり", Startup = 0.09, Active = 0.12, Recovery = 0.28, Damage = 7, Base = 30, Growth = 55, Angle = 40, Hit = { X = 3.3, Y = 0.5, R = 2.8 }, Lunge = 14, Fx = "flameKick" },
			side = { Name = "でんげき ビーム", Startup = 0.2, Active = 0.1, Recovery = 0.34, Damage = 12, Base = 34, Growth = 92, Angle = 25, Hit = { X = 1.2, Y = 0.6, R = 1.6, L = 12 }, Heavy = true, Fx = "beam" },
			up = { Name = "サンダー アッパー", Startup = 0.1, Active = 0.12, Recovery = 0.24, Damage = 9, Base = 32, Growth = 72, Angle = 88, Hit = { X = 1.2, Y = 3, R = 2.8 }, Fx = "punchUp" },
			special = { Name = "スパーク ダッシュ", Startup = 0.12, Active = 0.18, Recovery = 0.32, Damage = 9, Base = 30, Growth = 55, Angle = 30, Hit = { X = 2.5, Y = 0.5, R = 2.8 }, Lunge = 75, Fx = "dash" },
			special2 = { Name = "プラズマ スピン", Startup = 0.1, Active = 0.2, Recovery = 0.3, Damage = 10, Base = 32, Growth = 62, Angle = 50, Hit = { X = 2, Y = 0.8, R = 3.4 }, Heavy = true, Fx = "spinClaw" },
			special3 = { Name = "らくらい", Startup = 0.16, Active = 0.5, Recovery = 0.4, Damage = 15, Base = 42, Growth = 100, Angle = 76, Place = { At = "sky", Range = 34, Delay = 0.42, R = 2.6, H = 40, Fx = "thunder" }, Heavy = true, Fx = "cast" },
			recover = { Name = "ライトニング ジャンプ", Startup = 0.06, Active = 0.25, Recovery = 0.4, Damage = 6, Base = 28, Growth = 40, Angle = 82, Hit = { X = 0.5, Y = 1.2, R = 3 }, SelfVel = { X = 10, Y = 88 }, Fx = "slashUp" },
			ult = { Name = "ギガ・サンダーストーム", Startup = 0.12, Active = 1.3, Recovery = 0.35, Damage = 26, Base = 60, Growth = 116, Angle = 75, Script = "storm", UltRange = 60, Heavy = true, Fx = "ultVolt",
				Parts = { Bolt1 = { Damage = 10, Base = 40, Growth = 80, Angle = 80 }, Bolt2 = { Damage = 14, Base = 58, Growth = 114, Angle = 75 } } },
		},
	},
	{
		Id = "slime",
		Name = "スライム",
		Icon = "",
		Desc = "ねばねばの 変異。のびる うでで つかまえ、ベトベト だまで ぶつける",
		Color = Color3.fromRGB(180, 90, 255),
		Weight = 110,
		Speed = 0.93,
		Stats = { Power = 3, Speed = 2, Weight = 4 },
		Elem = "goo",
		Locked = true,
		Unlock = "マグネットの ストーリー 3を クリア",
		Moves = {
			attack = { Name = "ぷにぷに パンチ", Startup = 0.08, Active = 0.1, Recovery = 0.2, Damage = 5, Base = 22, Growth = 15, Angle = 32, Hit = { X = 3, Y = 0.5, R = 2.6 }, Fx = "punch" },
			attack2 = { Name = "びよーん パンチ", Startup = 0.08, Active = 0.1, Recovery = 0.22, Damage = 5, Base = 22, Growth = 16, Angle = 30, Hit = { X = 3.4, Y = 0.5, R = 2.6 }, Fx = "punch2" },
			attack3 = { Name = "ボヨン キック", Startup = 0.1, Active = 0.12, Recovery = 0.3, Damage = 8, Base = 30, Growth = 56, Angle = 40, Hit = { X = 3.3, Y = 0.5, R = 2.9 }, Fx = "kick" },
			side = { Name = "のびーる ムチ", Startup = 0.18, Active = 0.12, Recovery = 0.38, Damage = 13, Base = 36, Growth = 92, Angle = 35, Hit = { X = 1.5, Y = 0.5, R = 2, L = 8 }, Heavy = true, Fx = "gooWhip" },
			up = { Name = "ぐにゅっと アッパー", Startup = 0.12, Active = 0.12, Recovery = 0.26, Damage = 10, Base = 32, Growth = 74, Angle = 88, Hit = { X = 1.2, Y = 3, R = 2.9 }, Fx = "punchUp" },
			special = { Name = "ベトベト だま", Startup = 0.18, Active = 0, Recovery = 0.3, Damage = 8, Base = 26, Growth = 35, Angle = 40, Proj = { Speed = 56, Life = 1.2, Radius = 2.2, Angles = { 10 }, Gravity = 35 }, ProjFx = "goo", Fx = "fireball" },
			special2 = { Name = "ボヨヨン だま", Startup = 0.14, Active = 0, Recovery = 0.32, Damage = 9, Base = 30, Growth = 46, Angle = 50, Proj = { Speed = 42, Life = 1.6, Radius = 2.8, Angles = { 38 }, Gravity = 75, Bounce = 3 }, ProjFx = "gooBig", Fx = "fireball" },
			special3 = { Name = "スライム ドロップ", Startup = 0.16, Active = 0.5, Recovery = 0.4, Damage = 10, Base = 0, Growth = 0, Angle = 90, Place = { At = "sky", Range = 30, Delay = 0.46, R = 3.2, H = 14, Fx = "gooDrop", Hold = { T = 0.75, Fx = "goo" }, Then = { After = 0.75, Damage = 5, Base = 40, Growth = 100, Angle = 72, Fx = "gooPop" } }, Heavy = true, Fx = "cast" },
			recover = { Name = "トランポリン", Startup = 0.08, Active = 0.3, Recovery = 0.4, Damage = 6, Base = 28, Growth = 40, Angle = 82, Hit = { X = 0.5, Y = 1.2, R = 3 }, SelfVel = { X = 6, Y = 86 }, Fx = "pillar" },
			ult = { Name = "タイダル・スライム", Startup = 0.12, Active = 1.2, Recovery = 0.35, Damage = 24, Base = 64, Growth = 116, Angle = 25, Script = "tidal", UltRange = 60, Heavy = true, Fx = "ultSlime",
				Parts = { Wave = { Damage = 22, Base = 64, Growth = 116, Angle = 28 } } },
		},
	},
	{
		Id = "wind",
		Name = "ウインド",
		Icon = "",
		Desc = "風の 変異。かるくて よく とぶ。風で あいてを ふきとばす",
		Color = Color3.fromRGB(120, 255, 200),
		Weight = 80,
		Speed = 1.06,
		Stats = { Power = 2, Speed = 4, Weight = 1 },
		Elem = "wind",
		Locked = true,
		Unlock = "マグネットの ストーリー 7を クリア",
		Moves = {
			attack = { Name = "かぜ きり", Startup = 0.07, Active = 0.1, Recovery = 0.16, Damage = 4, Base = 20, Growth = 14, Angle = 34, Hit = { X = 3.2, Y = 0.5, R = 2.6 }, Fx = "slash" },
			attack2 = { Name = "かぜ きり・かえし", Startup = 0.07, Active = 0.1, Recovery = 0.18, Damage = 4, Base = 20, Growth = 15, Angle = 32, Hit = { X = 3.2, Y = 0.5, R = 2.6 }, Fx = "slash2" },
			attack3 = { Name = "せんぷう げり", Startup = 0.09, Active = 0.12, Recovery = 0.28, Damage = 7, Base = 30, Growth = 56, Angle = 40, Hit = { X = 3.4, Y = 0.5, R = 3 }, Fx = "kickSpin" },
			side = { Name = "とっぷう", Startup = 0.2, Active = 0.12, Recovery = 0.36, Damage = 5, Base = 72, Growth = 74, Angle = 16, Hit = { X = 1.5, Y = 0.5, R = 2.6, L = 7 }, Heavy = true, Fx = "gust" },
			up = { Name = "たつまき アッパー", Startup = 0.1, Active = 0.14, Recovery = 0.26, Damage = 9, Base = 32, Growth = 74, Angle = 88, Hit = { X = 0.8, Y = 3.5, R = 3 }, Fx = "slashUp" },
			special = { Name = "エア カッター", Startup = 0.14, Active = 0, Recovery = 0.26, Damage = 6, Base = 26, Growth = 34, Angle = 28, Proj = { Speed = 85, Life = 0.8, Radius = 1.8 }, ProjFx = "cutter", Fx = "fireball" },
			special2 = { Name = "ダブル カッター", Startup = 0.12, Active = 0.12, Recovery = 0.28, Damage = 5, Base = 24, Growth = 32, Angle = 28, Proj = { Speed = 88, Life = 0.8, Radius = 1.8, Count = 2, Gap = 0.1, Angles = { 6, -6 } }, ProjFx = "cutter", Fx = "fireball" },
			special3 = { Name = "トルネード", Startup = 0.18, Active = 0, Recovery = 0.4, Damage = 12, Base = 46, Growth = 104, Angle = 84, Proj = { Speed = 30, Life = 1.5, Radius = 3, Pierce = true, Ground = true }, ProjFx = "tornado", Heavy = true, Fx = "fireball" },
			recover = { Name = "そらとび", Startup = 0.06, Active = 0.25, Recovery = 0.38, Damage = 5, Base = 26, Growth = 36, Angle = 82, Hit = { X = 0.5, Y = 1.2, R = 3 }, SelfVel = { X = 10, Y = 95 }, Fx = "slashUp" },
			ult = { Name = "テンペスト", Startup = 0.12, Active = 1.3, Recovery = 0.35, Damage = 26, Base = 66, Growth = 118, Angle = 88, Script = "tempest", UltRange = 24, Heavy = true, Fx = "ultWind",
				Parts = { Grab = { Damage = 2, Base = 0, Growth = 0, Angle = 90 }, Launch = { Damage = 18, Base = 66, Growth = 118, Angle = 88 } } },
		},
	},
}

-- ダメージを まとめて 調整（%が すぐ たまりすぎないように）
do
	local GameConfig = require(script.Parent:WaitForChild("GameConfig"))
	local k = GameConfig.Knockback.DamageScale or 1
	local function scale(t: any)
		for key, v in t do
			if key == "Damage" and type(v) == "number" then
				t.Damage = math.max(1, math.floor(v * k + 0.5))
			elseif type(v) == "table" then
				scale(v)
			end
		end
	end
	for _, j in JobConfig.List do
		for _, m in j.Moves do
			scale(m)
		end
	end
end

local byId: { [string]: Job } = {}
for _, j in JobConfig.List do
	byId[j.Id] = j :: any
end

function JobConfig.get(id: any): Job?
	if typeof(id) ~= "string" then
		return nil
	end
	return byId[id]
end

function JobConfig.move(jobId: any, key: any): Move?
	local j = JobConfig.get(jobId)
	if not j or typeof(key) ~= "string" then
		return nil
	end
	return j.Moves[key]
end

-- 1回で 入る ダメージの 合計（れんだ こみ）
function JobConfig.totalDamage(m: Move): number
	local d = m.Damage
	if m.Multi then
		d += (m.Multi.N - 1) * m.Multi.Weak.Damage
	end
	return d
end

-- わざ全体の 長さ
function JobConfig.total(m: Move): number
	return m.Startup + m.Active + m.Recovery
end

return JobConfig
