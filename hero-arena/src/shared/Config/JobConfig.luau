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
	Slow: number?, -- 当てた 相手の あるきを おそく する 秒（クロノ）
	Erase: boolean?, -- 当たりの 中の とびどうぐを かき消す（メロディ）
	Mirror: boolean?, -- 出している あいだ とびどうぐを はね返す（ミラー）
	Rewind: number?, -- 出した とき すこし まえに いた ところへ もどる（これより 遠ければ もどらない）
	Hits: number?, -- れんぞくヒット（奥義）：Active の あいだに この回数 あてる。さいごの 1発で 吹っとばす
	HitDmg: number?, -- れんぞくヒットの 1発ぶんの ダメージ
	Trip: number?, -- 下段：ころびやすさ（LowMoves）
	Low: boolean?,
	Both: boolean?, -- 両がわに 当たる（じぶんから 外へ とばす）
	Fx: string,
	T: number?, -- スロー：何倍 ゆっくりか（JobConfig.Slow）
	Raw: any, -- スローに する まえの わざ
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
	Gacha: boolean?, -- ガチャで 手に入る
	Tempo: number?, -- テンポアップ：つづけて 当てると この だんまで はやく なる（くらうと もどる）
	Poison: number?, -- りんぷん：当てた 相手の ％が じわじわ この回数 ふえる
	Reflect: boolean?, -- とびどうぐを はね返す（ガード中・Mirror の わざの あいだ）
	Rage: number?, -- ダメージが たまるほど つよく なる（さいごは 1 + これ 倍。RagePct の はんいで）
	Soon: boolean?, -- まだ くばって いない（新ガチャまち）。お店にも ださない
	AirJumps: number?, -- 空中ジャンプの 回数（なければ GameConfig の MaxAirJumps）
	AirJumpVel: number?, -- 空中ジャンプの 上むき速度（なければ DoubleJump）
	Float: number?, -- ふわふわ：これより 速く おちない（早おちは べつ）
	Unlock: string?,
	Style: string?, -- 弱こうげきの スタイル（JobConfig.Styles の キー）
}

-- 弱こうげき（attack / attack2 / attack3）の うごきの タイプ。カードに 名前が でる
JobConfig.Styles = {
	claw = { Name = "ツメ", Color = Color3.fromRGB(70, 170, 255) },
	blast = { Name = "遠距離", Color = Color3.fromRGB(255, 130, 40) },
	power = { Name = "パワー", Color = Color3.fromRGB(230, 60, 80) },
	whip = { Name = "ムチ", Color = Color3.fromRGB(70, 190, 90) },
	brute = { Name = "怪力", Color = Color3.fromRGB(160, 110, 60) },
	thrust = { Name = "つき", Color = Color3.fromRGB(120, 210, 240) },
	speed = { Name = "スピード", Color = Color3.fromRGB(240, 200, 30) },
	stretch = { Name = "のびる", Color = Color3.fromRGB(240, 110, 190) },
	kick = { Name = "けり", Color = Color3.fromRGB(60, 200, 170) },
	star = { Name = "遠距離", Color = Color3.fromRGB(150, 110, 255) },
	club = { Name = "金棒", Color = Color3.fromRGB(230, 70, 40) },
	clock = { Name = "時あやつり", Color = Color3.fromRGB(60, 200, 225) },
	mic = { Name = "音の槍", Color = Color3.fromRGB(50, 200, 220) },
	rapier = { Name = "レイピア", Color = Color3.fromRGB(150, 100, 240) },
	mirror = { Name = "鏡と短剣", Color = Color3.fromRGB(130, 170, 210) },
	ninja = { Name = "忍び", Color = Color3.fromRGB(130, 60, 200) },
}

JobConfig.MoveKeys = { "attack", "attack2", "attack3", "side", "up", "special", "special2", "special3", "recover", "ult", "low", "low2", "downSm", "upSm" }

-- れんぞく わざ：まえの わざが おわって すぐ（Window 秒いない）に おなじ ボタンで 次の だんへ
JobConfig.Chain = {
	Window = 0.45,
	Next = { attack = "attack2", attack2 = "attack3", special = "special2", special2 = "special3" },
	Prev = { attack2 = "attack", attack3 = "attack2", special2 = "special", special3 = "special2" },
	Base = { attack2 = "attack", attack3 = "attack", special2 = "special", special3 = "special" },
}

-- タメ攻撃（Moves.charge が ある タイプだけ）：ひっさつボタンを ながおし → はなすと 出る
--  Hold … これより 長く おすと タメに なる   Full … ここで 最大   Max … これを こえたら じどうで 出る
--  Dmg / Kb … 最大タメで ダメージ・吹っとびが これだけ ふえる（1 + x）
JobConfig.Charge = { Hold = 0.22, Full = 1.0, Max = 1.6, Dmg = 0.8, Kb = 0.35 }

-- 奥義ゲージ（当てる・当てられると たまる）
-- ゲージ：あたえた ダメージ 約140（＝相手を 1回 ふっとばすくらい）で たまる。奥義の ヒットでは たまらない
JobConfig.Ult = { Max = 100, PerDamageDealt = 0.7, PerDamageTaken = 0.4, Freeze = 0.8, PowerTime = 20, PowerMul = 2, Shed = 0.2 }

JobConfig.List = {
	{
		Id = "beast",
		Style = "claw",
		AirJumps = 2,
		Name = "ビースト",
		Icon = "🐾",
		Desc = "けものの変異。のびるツメでリーチが長く、使いやすい",
		Color = Color3.fromRGB(70, 140, 255),
		Weight = 100,
		Speed = 1,
		Stats = { Power = 3, Speed = 3, Weight = 3 },
		Moves = {
			attack = { Name = "ひっかき", Startup = 0.08, Active = 0.1, Recovery = 0.18, Damage = 5, Base = 22, Growth = 18, Angle = 35, Hit = { X = 3.2, Y = 0.5, R = 2.6 }, Fx = "beast1" },
			attack2 = { Name = "逆手ひっかき", Startup = 0.07, Active = 0.1, Recovery = 0.2, Damage = 5, Base = 20, Growth = 16, Angle = 30, Hit = { X = 3.2, Y = 0.7, R = 2.6 }, Fx = "beast2" },
			attack3 = { Name = "回しげり", Startup = 0.1, Active = 0.12, Recovery = 0.3, Damage = 8, Base = 30, Growth = 55, Angle = 38, Hit = { X = 3.4, Y = 0.2, R = 2.9 }, Lunge = 14, Fx = "beast3" },
			special2 = { Name = "回転クロー", Startup = 0.1, Active = 0.2, Recovery = 0.3, Damage = 11, Base = 32, Growth = 65, Angle = 50, Hit = { X = 2, Y = 0.8, R = 3.4 }, Lunge = 30, Link = true, Heavy = true, Fx = "beastSpin" },
			special3 = { Name = "大地さき", Startup = 0.2, Active = 0.14, Recovery = 0.42, Damage = 15, Base = 42, Growth = 100, Angle = 70, Hit = { X = 3, Y = -0.2, R = 3.6 }, Heavy = true, Fx = "beastSlam" },
			side = { Name = "ビッグクロー", Startup = 0.2, Active = 0.12, Recovery = 0.35, Damage = 13, Base = 34, Growth = 90, Angle = 38, Hit = { X = 4, Y = 0.3, R = 3 }, Lunge = 18, Heavy = true, Fx = "beastSide" },
			up = { Name = "クローアッパー", Startup = 0.12, Active = 0.14, Recovery = 0.26, Damage = 9, Base = 32, Growth = 70, Angle = 88, Hit = { X = 0.8, Y = 3.5, R = 3 }, Fx = "beastUp" },
			special = { Name = "とびかかり", Startup = 0.15, Active = 0.18, Recovery = 0.35, Damage = 10, Base = 30, Growth = 60, Angle = 30, Hit = { X = 2.5, Y = 0.3, R = 2.8 }, Lunge = 60, Fx = "beastPounce" },
			ult = { Name = "ビースト・ラッシュ", Startup = 0.3, Active = 1.2, Hits = 6, HitDmg = 2, Recovery = 0.45, Damage = 24, Base = 60, Growth = 120, Angle = 40, Hit = { X = 4, Y = 0.5, R = 4.6 }, Lunge = 75, Heavy = true, Fx = "beastUlt" },
			recover = { Name = "ワイルドジャンプ", Startup = 0.08, Active = 0.3, Recovery = 0.4, Damage = 7, Base = 28, Growth = 40, Angle = 80, Hit = { X = 1.5, Y = 1.5, R = 3 }, SelfVel = { X = 8, Y = 75 }, Fx = "beastRise" },
		},
	},
	{
		Id = "flame",
		Style = "blast",
		Name = "フレイム",
		Icon = "🔥",
		Desc = "炎の変異。はなれて火の玉、近づかれたら大爆発。必殺長押しでタメ攻撃",
		Color = Color3.fromRGB(255, 110, 40),
		Weight = 85,
		Speed = 0.95,
		Stats = { Power = 4, Speed = 2, Weight = 2 },
		Moves = {
			attack = { Name = "ひのこ", Startup = 0.1, Active = 0.08, Recovery = 0.2, Damage = 4, Base = 24, Growth = 15, Angle = 40, Hit = { X = 3.3, Y = 0.5, R = 2.7 }, Fx = "flame1" },
			attack2 = { Name = "ひのこ・れんだ", Startup = 0.08, Active = 0.08, Recovery = 0.2, Damage = 4, Base = 22, Growth = 15, Angle = 38, Hit = { X = 3.3, Y = 0.6, R = 2.7 }, Fx = "flame2" },
			attack3 = { Name = "火炎キック", Startup = 0.11, Active = 0.12, Recovery = 0.3, Damage = 8, Base = 30, Growth = 55, Angle = 40, Hit = { X = 3.3, Y = 0.3, R = 2.8 }, Lunge = 12, Fx = "flame3" },
			special2 = { Name = "炎アッパー", Startup = 0.12, Active = 0.14, Recovery = 0.3, Damage = 11, Base = 32, Growth = 70, Angle = 80, Hit = { X = 2, Y = 2, R = 3.2 }, Lunge = 26, Heavy = true, Fx = "flameSp2" },
			special3 = { Name = "大爆発", Startup = 0.22, Active = 0.12, Recovery = 0.45, Damage = 16, Base = 44, Growth = 105, Angle = 42, Hit = { X = 3.5, Y = 0.5, R = 4.2 }, Heavy = true, Fx = "flameSp3" },
			side = { Name = "フレイムバースト", Startup = 0.26, Active = 0.1, Recovery = 0.4, Damage = 15, Base = 36, Growth = 95, Angle = 40, Hit = { X = 4.5, Y = 0.5, R = 3.2 }, Heavy = true, Fx = "flameSide" },
			up = { Name = "炎の柱", Startup = 0.14, Active = 0.12, Recovery = 0.28, Damage = 10, Base = 30, Growth = 75, Angle = 90, Hit = { X = 0, Y = 4, R = 3.2 }, Fx = "flameUp" },
			special = { Name = "ファイアボール", Startup = 0.18, Active = 0, Recovery = 0.3, Damage = 8, Base = 26, Growth = 35, Angle = 30, Proj = { Speed = 70, Life = 1.1, Radius = 2.1 }, Link = true, Fx = "flameSp1" },
			charge = { Name = "フレア・チャージ", Startup = 0.06, Active = 0.16, Recovery = 0.4, Damage = 12, Base = 36, Growth = 88, Angle = 40, Hit = { X = 3.6, Y = 0.5, R = 3.6 }, Heavy = true, Fx = "flameSp3" },
			ult = { Name = "メテオ・インフェルノ", Startup = 0.42, Active = 1.2, Hits = 6, HitDmg = 2, Recovery = 0.5, Damage = 26, Base = 62, Growth = 118, Angle = 72, Hit = { X = 1, Y = 1, R = 9 }, Heavy = true, Fx = "flameUlt" },
			recover = { Name = "ジェットフレイム", Startup = 0.1, Active = 0.12, Recovery = 0.45, Damage = 5, Base = 25, Growth = 30, Angle = 80, Hit = { X = 0, Y = 0.5, R = 3.2 }, SelfVel = { X = 10, Y = 85 }, Fx = "flameRise" },
		},
	},
	{
		Id = "magnet",
		Style = "power",
		Name = "マグネット",
		Icon = "🧲",
		Desc = "磁力の変異。相手を引きよせて、はじき飛ばす",
		Color = Color3.fromRGB(235, 60, 80),
		Weight = 105,
		Speed = 0.98,
		Stats = { Power = 4, Speed = 3, Weight = 4 },
		Moves = {
			attack = { Name = "マグネパンチ", Startup = 0.07, Active = 0.08, Recovery = 0.16, Damage = 4, Base = 20, Growth = 14, Angle = 32, Hit = { X = 2.8, Y = 0.6, R = 2.3 }, Fx = "magnet1" },
			attack2 = { Name = "マグネストレート", Startup = 0.07, Active = 0.08, Recovery = 0.18, Damage = 5, Base = 22, Growth = 16, Angle = 30, Hit = { X = 3, Y = 0.6, R = 2.4 }, Fx = "magnet2" },
			attack3 = { Name = "マグネキック", Startup = 0.1, Active = 0.12, Recovery = 0.3, Damage = 8, Base = 30, Growth = 58, Angle = 36, Hit = { X = 3.3, Y = 0.2, R = 2.8 }, Lunge = 10, Fx = "magnet3" },
			special2 = { Name = "マグネスマッシュ", Startup = 0.13, Active = 0.12, Recovery = 0.32, Damage = 11, Base = 32, Growth = 65, Angle = 60, Hit = { X = 3, Y = 0.5, R = 3.2 }, Lunge = 20, Heavy = true, Fx = "magnetSp2" },
			special3 = { Name = "フル反発", Startup = 0.22, Active = 0.12, Recovery = 0.45, Damage = 15, Base = 44, Growth = 105, Angle = 25, Hit = { X = 4, Y = 0.5, R = 4 }, Heavy = true, Fx = "magnetSp3" },
			side = { Name = "反発ブラスト", Startup = 0.24, Active = 0.1, Recovery = 0.36, Damage = 14, Base = 40, Growth = 100, Angle = 20, Hit = { X = 4.2, Y = 0.5, R = 3.2 }, Heavy = true, Fx = "magnetSide" },
			up = { Name = "マグネアッパー", Startup = 0.1, Active = 0.12, Recovery = 0.26, Damage = 10, Base = 32, Growth = 75, Angle = 88, Hit = { X = 1.2, Y = 3, R = 2.8 }, Fx = "magnetUp" },
			-- 引きよせ：じぶんの 前（PullTo）で とまるように 引っぱる
			special = { Name = "マグネプル", Startup = 0.16, Active = 0.16, Recovery = 0.26, Damage = 3, Base = 46, Growth = 0, Angle = 170, Hit = { X = 9, Y = 0.5, R = 4.2 }, PullTo = 3, Fx = "magnetSp1" },
			ult = { Name = "グラビティ・クラッシュ", Startup = 0.45, Active = 1.2, Hits = 6, HitDmg = 2, Recovery = 0.5, Damage = 25, Base = 64, Growth = 115, Angle = 45, Hit = { X = 2, Y = 1, R = 10 }, Heavy = true, Fx = "magnetUlt" },
			recover = { Name = "マグネリフト", Startup = 0.06, Active = 0.25, Recovery = 0.42, Damage = 6, Base = 28, Growth = 40, Angle = 85, Hit = { X = 0.5, Y = 1.2, R = 3 }, SelfVel = { X = 6, Y = 82 }, Fx = "magnetRise" },
		},
	},
	{
		Id = "plant",
		Style = "whip",
		Name = "プラント",
		Icon = "",
		Desc = "植物の変異。ツタが長くのびて、はなれた相手もつかまえる",
		Color = Color3.fromRGB(80, 200, 90),
		Weight = 95,
		Speed = 0.97,
		Stats = { Power = 3, Speed = 3, Weight = 3 },
		Elem = "vine",
		Locked = true,
		Unlock = "ビーストのストーリー3をクリア",
		Moves = {
			attack = { Name = "ツタ ムチ", Startup = 0.09, Active = 0.1, Recovery = 0.18, Damage = 4, Base = 20, Growth = 15, Angle = 32, Hit = { X = 4, Y = 0.5, R = 2.6 }, Fx = "plant1" },
			attack2 = { Name = "ツタムチ・返し", Startup = 0.08, Active = 0.1, Recovery = 0.2, Damage = 4, Base = 20, Growth = 15, Angle = 30, Hit = { X = 4, Y = 0.5, R = 2.6 }, Fx = "plant2" },
			attack3 = { Name = "葉っぱげり", Startup = 0.1, Active = 0.12, Recovery = 0.3, Damage = 7, Base = 30, Growth = 55, Angle = 38, Hit = { X = 3.4, Y = 0.5, R = 2.9 }, Lunge = 10, Fx = "plant3" },
			side = { Name = "ローズ ウィップ", Startup = 0.22, Active = 0.12, Recovery = 0.38, Damage = 13, Base = 36, Growth = 92, Angle = 35, Hit = { X = 5, Y = 0.5, R = 3.2 }, Heavy = true, Fx = "plantSide" },
			up = { Name = "ツタ アッパー", Startup = 0.12, Active = 0.14, Recovery = 0.26, Damage = 9, Base = 32, Growth = 72, Angle = 88, Hit = { X = 0.8, Y = 3.6, R = 3 }, Fx = "plantUp" },
			special = { Name = "ツタ キャッチ", Startup = 0.16, Active = 0.16, Recovery = 0.26, Damage = 3, Base = 46, Growth = 0, Angle = 170, Hit = { X = 10, Y = 0.5, R = 4.2 }, PullTo = 3, Fx = "plantSp1" },
			special2 = { Name = "いばら スピン", Startup = 0.1, Active = 0.2, Recovery = 0.3, Damage = 10, Base = 32, Growth = 64, Angle = 50, Hit = { X = 2, Y = 0.8, R = 3.4 }, Link = true, Heavy = true, Fx = "plantSp2" },
			special3 = { Name = "大輪 ブルーム", Startup = 0.22, Active = 0.12, Recovery = 0.45, Damage = 15, Base = 44, Growth = 104, Angle = 45, Hit = { X = 3.5, Y = 0.5, R = 4.2 }, Heavy = true, Fx = "plantSp3" },
			recover = { Name = "ツタ ロープ", Startup = 0.08, Active = 0.3, Recovery = 0.4, Damage = 6, Base = 28, Growth = 40, Angle = 82, Hit = { X = 0.5, Y = 1.5, R = 3 }, SelfVel = { X = 8, Y = 80 }, Fx = "plantRise" },
			ult = { Name = "フォレスト・バインド", Startup = 0.42, Active = 1.2, Hits = 6, HitDmg = 2, Recovery = 0.5, Damage = 24, Base = 62, Growth = 115, Angle = 60, Hit = { X = 2, Y = 1, R = 9.5 }, Heavy = true, Fx = "plantUlt" },
		},
	},
	{
		Id = "rock",
		Style = "brute",
		Name = "ロック",
		Icon = "",
		Desc = "岩の変異。重くて飛ばされにくい。一発がとにかく重い。必殺長押しでタメ攻撃",
		Color = Color3.fromRGB(170, 120, 80),
		Weight = 128,
		Speed = 0.88,
		Stats = { Power = 5, Speed = 1, Weight = 5 },
		Elem = "rock",
		Locked = true,
		Unlock = "ビーストのストーリー7をクリア",
		Moves = {
			attack = { Name = "岩パンチ", Startup = 0.1, Active = 0.1, Recovery = 0.22, Damage = 6, Base = 24, Growth = 18, Angle = 32, Hit = { X = 2.9, Y = 0.5, R = 2.4 }, Fx = "rock1" },
			attack2 = { Name = "岩 うらけん", Startup = 0.1, Active = 0.1, Recovery = 0.24, Damage = 6, Base = 24, Growth = 18, Angle = 30, Hit = { X = 3, Y = 0.5, R = 2.5 }, Fx = "rock2" },
			attack3 = { Name = "ロック ハンマー", Startup = 0.14, Active = 0.12, Recovery = 0.36, Damage = 10, Base = 34, Growth = 62, Angle = 55, Hit = { X = 3, Y = 0.5, R = 3 }, Heavy = true, Fx = "rock3" },
			side = { Name = "ボルダー タックル", Startup = 0.24, Active = 0.16, Recovery = 0.42, Damage = 16, Base = 40, Growth = 98, Angle = 35, Hit = { X = 3, Y = 0.5, R = 3 }, Lunge = 40, Heavy = true, Fx = "rockSide" },
			up = { Name = "岩つき上げ", Startup = 0.14, Active = 0.12, Recovery = 0.3, Damage = 11, Base = 34, Growth = 78, Angle = 88, Hit = { X = 1, Y = 3, R = 2.9 }, Fx = "rockUp" },
			special = { Name = "岩投げ", Startup = 0.22, Active = 0, Recovery = 0.36, Damage = 11, Base = 30, Growth = 45, Angle = 35, Proj = { Speed = 52, Life = 1.0, Radius = 2.2 }, Link = true, Fx = "rockSp1" },
			special2 = { Name = "グランド パンチ", Startup = 0.16, Active = 0.14, Recovery = 0.36, Damage = 13, Base = 36, Growth = 70, Angle = 70, Hit = { X = 2.5, Y = -0.3, R = 3.4 }, Lunge = 26, Heavy = true, Fx = "rockSp2" },
			special3 = { Name = "地われ", Startup = 0.26, Active = 0.14, Recovery = 0.5, Damage = 18, Base = 46, Growth = 108, Angle = 60, Hit = { X = 3.5, Y = 0, R = 4.4 }, Heavy = true, Fx = "rockSp3" },
			recover = { Name = "マグマ ジャンプ", Startup = 0.1, Active = 0.25, Recovery = 0.5, Damage = 7, Base = 28, Growth = 40, Angle = 82, Hit = { X = 0, Y = 1, R = 3 }, SelfVel = { X = 6, Y = 78 }, Fx = "rockRise" },
			charge = { Name = "ため岩パンチ", Startup = 0.06, Active = 0.14, Recovery = 0.45, Damage = 14, Base = 40, Growth = 95, Angle = 35, Hit = { X = 3.4, Y = 0.5, R = 3.4 }, Lunge = 26, Heavy = true, Fx = "rock3" },
			ult = { Name = "メテオ・クエイク", Startup = 0.48, Active = 1.2, Hits = 6, HitDmg = 2, Recovery = 0.55, Damage = 27, Base = 66, Growth = 120, Angle = 70, Hit = { X = 1, Y = 1, R = 10 }, Heavy = true, Fx = "rockUlt" },
		},
	},
	{
		Id = "ice",
		Style = "thrust",
		Name = "アイス",
		Icon = "",
		Desc = "氷の変異。とがった氷を飛ばす。遠くからじわじわ攻める",
		Color = Color3.fromRGB(120, 210, 255),
		Weight = 92,
		Speed = 0.98,
		Stats = { Power = 3, Speed = 3, Weight = 2 },
		Elem = "ice",
		Locked = true,
		Unlock = "フレイムのストーリー3をクリア",
		Moves = {
			attack = { Name = "つらら つき", Startup = 0.08, Active = 0.08, Recovery = 0.18, Damage = 4, Base = 20, Growth = 14, Angle = 32, Hit = { X = 3, Y = 0.5, R = 2.4 }, Fx = "ice1" },
			attack2 = { Name = "つらら つきあげ", Startup = 0.08, Active = 0.1, Recovery = 0.2, Damage = 4, Base = 20, Growth = 15, Angle = 30, Hit = { X = 3.2, Y = 0.5, R = 2.5 }, Fx = "ice2" },
			attack3 = { Name = "アイス スライド", Startup = 0.1, Active = 0.12, Recovery = 0.3, Damage = 7, Base = 30, Growth = 55, Angle = 38, Hit = { X = 3.4, Y = 0.5, R = 2.9 }, Fx = "ice3" },
			side = { Name = "氷河ブラスト", Startup = 0.24, Active = 0.1, Recovery = 0.38, Damage = 13, Base = 36, Growth = 92, Angle = 38, Hit = { X = 4.5, Y = 0.5, R = 3.2 }, Heavy = true, Fx = "iceSide" },
			up = { Name = "氷の柱", Startup = 0.14, Active = 0.12, Recovery = 0.28, Damage = 9, Base = 30, Growth = 74, Angle = 90, Hit = { X = 0, Y = 4, R = 3.2 }, Fx = "iceUp" },
			special = { Name = "アイス シャード", Startup = 0.16, Active = 0, Recovery = 0.28, Damage = 7, Base = 24, Growth = 32, Angle = 25, Proj = { Speed = 90, Life = 0.9, Radius = 1.6 }, Link = true, Fx = "iceSp1" },
			special2 = { Name = "フロスト アッパー", Startup = 0.12, Active = 0.14, Recovery = 0.3, Damage = 10, Base = 32, Growth = 68, Angle = 80, Hit = { X = 2, Y = 2, R = 3.2 }, Lunge = 26, Heavy = true, Fx = "iceSp2" },
			special3 = { Name = "ダイヤモンド ダスト", Startup = 0.22, Active = 0.12, Recovery = 0.45, Damage = 15, Base = 44, Growth = 104, Angle = 30, Hit = { X = 4, Y = 0.5, R = 4 }, Heavy = true, Fx = "iceSp3" },
			recover = { Name = "アイス リフト", Startup = 0.1, Active = 0.12, Recovery = 0.45, Damage = 5, Base = 25, Growth = 30, Angle = 80, Hit = { X = 0, Y = 0.5, R = 3.2 }, SelfVel = { X = 9, Y = 84 }, Fx = "iceRise" },
			ult = { Name = "アブソリュート・ゼロ", Startup = 0.44, Active = 1.2, Hits = 6, HitDmg = 2, Recovery = 0.5, Damage = 25, Base = 62, Growth = 116, Angle = 50, Hit = { X = 2, Y = 1, R = 10 }, Heavy = true, Fx = "iceUlt" },
		},
	},
	{
		Id = "volt",
		Style = "speed",
		AirJumps = 2,
		Name = "ボルト",
		Icon = "",
		Desc = "電気の変異。とても速い。いなずまのように飛びこむ。必殺長押しでタメ攻撃",
		Color = Color3.fromRGB(255, 220, 60),
		Weight = 88,
		Speed = 1.12,
		Stats = { Power = 2, Speed = 5, Weight = 2 },
		Elem = "zap",
		Locked = true,
		Unlock = "フレイムのストーリー7をクリア",
		Moves = {
			attack = { Name = "電げきジャブ", Startup = 0.06, Active = 0.08, Recovery = 0.15, Damage = 4, Base = 20, Growth = 13, Angle = 32, Hit = { X = 2.8, Y = 0.5, R = 2.3 }, Fx = "volt1" },
			attack2 = { Name = "電げきエルボー", Startup = 0.06, Active = 0.08, Recovery = 0.16, Damage = 4, Base = 20, Growth = 14, Angle = 30, Hit = { X = 3, Y = 0.5, R = 2.4 }, Fx = "volt2" },
			attack3 = { Name = "いなずま ひざげり", Startup = 0.09, Active = 0.12, Recovery = 0.28, Damage = 7, Base = 30, Growth = 55, Angle = 40, Hit = { X = 3.3, Y = 0.5, R = 2.8 }, Lunge = 14, Fx = "volt3" },
			side = { Name = "ボルト タックル", Startup = 0.18, Active = 0.16, Recovery = 0.36, Damage = 12, Base = 34, Growth = 88, Angle = 32, Hit = { X = 2.5, Y = 0.5, R = 2.8 }, Lunge = 70, Heavy = true, Fx = "voltSide" },
			up = { Name = "サンダー アッパー", Startup = 0.1, Active = 0.12, Recovery = 0.24, Damage = 9, Base = 32, Growth = 72, Angle = 88, Hit = { X = 1.2, Y = 3, R = 2.8 }, Fx = "voltUp" },
			special = { Name = "スパーク ダッシュ", Startup = 0.12, Active = 0.18, Recovery = 0.32, Damage = 9, Base = 30, Growth = 55, Angle = 30, Hit = { X = 2.5, Y = 0.5, R = 2.8 }, Lunge = 60, Link = true, Fx = "voltSp1" },
			special2 = { Name = "プラズマ スピン", Startup = 0.1, Active = 0.2, Recovery = 0.3, Damage = 10, Base = 32, Growth = 62, Angle = 50, Hit = { X = 0.5, Y = 0.8, R = 5 }, Link = true, Heavy = true, Fx = "voltSp2" },
			special3 = { Name = "雷落とし", Startup = 0.2, Active = 0.14, Recovery = 0.42, Damage = 15, Base = 42, Growth = 100, Angle = 70, Hit = { X = 3, Y = -0.2, R = 3.6 }, Heavy = true, Fx = "voltSp3" },
			recover = { Name = "ライトニング ジャンプ", Startup = 0.06, Active = 0.25, Recovery = 0.4, Damage = 6, Base = 28, Growth = 40, Angle = 82, Hit = { X = 0.5, Y = 1.2, R = 3 }, SelfVel = { X = 10, Y = 88 }, Fx = "voltRise" },
			charge = { Name = "ディスチャージ", Startup = 0.05, Active = 0.16, Recovery = 0.4, Damage = 11, Base = 34, Growth = 90, Angle = 45, Hit = { X = 2.4, Y = 0.6, R = 4 }, Heavy = true, Fx = "voltCharge" },
			ult = { Name = "ギガ・サンダーボルト", Startup = 0.32, Active = 1.2, Hits = 6, HitDmg = 2, Recovery = 0.45, Damage = 24, Base = 60, Growth = 118, Angle = 42, Hit = { X = 4, Y = 0.5, R = 4.8 }, Lunge = 80, Heavy = true, Fx = "voltUlt" },
		},
	},
	{
		Id = "slime",
		Style = "stretch",
		Name = "スライム",
		Icon = "",
		Desc = "ねばねばの変異。のびる腕でつかまえ、ベトベト玉でぶつける",
		Color = Color3.fromRGB(135, 235, 55),
		Weight = 110,
		Speed = 0.93,
		Stats = { Power = 3, Speed = 2, Weight = 4 },
		Elem = "goo",
		Locked = true,
		Unlock = "マグネットのストーリー3をクリア",
		Moves = {
			attack = { Name = "ぷにぷに パンチ", Startup = 0.08, Active = 0.1, Recovery = 0.2, Damage = 5, Base = 22, Growth = 15, Angle = 32, Hit = { X = 3.6, Y = 0.5, R = 2.6 }, Fx = "slime1" },
			attack2 = { Name = "びよーん パンチ", Startup = 0.08, Active = 0.1, Recovery = 0.22, Damage = 5, Base = 22, Growth = 16, Angle = 30, Hit = { X = 3.9, Y = 0.5, R = 2.6 }, Fx = "slime2" },
			attack3 = { Name = "ボヨン キック", Startup = 0.1, Active = 0.12, Recovery = 0.3, Damage = 8, Base = 30, Growth = 56, Angle = 40, Hit = { X = 3.3, Y = 0.5, R = 2.9 }, Fx = "slime3" },
			side = { Name = "スライム プレス", Startup = 0.22, Active = 0.12, Recovery = 0.4, Damage = 14, Base = 38, Growth = 94, Angle = 50, Hit = { X = 3.5, Y = 0.5, R = 3.2 }, Lunge = 18, Heavy = true, Fx = "slimeSide" },
			up = { Name = "ぐにゅっと アッパー", Startup = 0.12, Active = 0.12, Recovery = 0.26, Damage = 10, Base = 32, Growth = 74, Angle = 88, Hit = { X = 1.2, Y = 3, R = 2.9 }, Fx = "slimeUp" },
			special = { Name = "ベトベト玉", Startup = 0.18, Active = 0, Recovery = 0.3, Damage = 8, Base = 26, Growth = 35, Angle = 40, Proj = { Speed = 55, Life = 1.2, Radius = 2.2 }, Fx = "slimeSp1" },
			special2 = { Name = "のびーる キャッチ", Startup = 0.14, Active = 0.16, Recovery = 0.28, Damage = 5, Base = 46, Growth = 0, Angle = 170, Hit = { X = 8, Y = 0.5, R = 4 }, PullTo = 3, Fx = "slimeSp2" },
			special3 = { Name = "ビッグ ボヨヨン", Startup = 0.22, Active = 0.12, Recovery = 0.45, Damage = 15, Base = 44, Growth = 104, Angle = 40, Hit = { X = 4, Y = 0.5, R = 4 }, Heavy = true, Fx = "slimeSp3" },
			recover = { Name = "トランポリン", Startup = 0.08, Active = 0.3, Recovery = 0.4, Damage = 6, Base = 28, Growth = 40, Angle = 82, Hit = { X = 0.5, Y = 1.2, R = 3 }, SelfVel = { X = 6, Y = 86 }, Fx = "slimeRise" },
			ult = { Name = "スライム・タイダルウェーブ", Startup = 0.42, Active = 1.2, Hits = 6, HitDmg = 2, Recovery = 0.5, Damage = 25, Base = 62, Growth = 116, Angle = 45, Hit = { X = 3, Y = 0.5, R = 10 }, Heavy = true, Fx = "slimeUlt" },
		},
	},
	{
		Id = "wind",
		Style = "kick",
		-- 羽ばたき ジャンプ：ギャラクシーと おなじ しくみ。1回が すこし 高く、おちるのは すこし 早い
		AirJumps = 5,
		AirJumpVel = 44,
		Float = 38,
		Name = "ウインド",
		Icon = "",
		Desc = "風の変異。羽でうかび、空中で5回はばたける。必殺の風で相手を遠くへ押し出す",
		Color = Color3.fromRGB(120, 255, 200),
		Weight = 80,
		Speed = 1.06,
		Stats = { Power = 2, Speed = 4, Weight = 1 },
		Elem = "wind",
		Locked = true,
		Unlock = "マグネットのストーリー7をクリア",
		Moves = {
			attack = { Name = "風の ハイキック", Startup = 0.07, Active = 0.1, Recovery = 0.16, Damage = 4, Base = 20, Growth = 14, Angle = 34, Hit = { X = 3.2, Y = 0.5, R = 2.6 }, Fx = "wind1" },
			attack2 = { Name = "風の よこげり", Startup = 0.07, Active = 0.1, Recovery = 0.18, Damage = 4, Base = 20, Growth = 15, Angle = 32, Hit = { X = 3.2, Y = 0.5, R = 2.6 }, Fx = "wind2" },
			attack3 = { Name = "せんぷうげり", Startup = 0.09, Active = 0.12, Recovery = 0.28, Damage = 7, Base = 30, Growth = 56, Angle = 40, Hit = { X = 3.4, Y = 0.5, R = 3 }, Fx = "wind3" },
			side = { Name = "ガスト ブラスト", Startup = 0.22, Active = 0.1, Recovery = 0.36, Damage = 12, Base = 44, Growth = 96, Angle = 22, Hit = { X = 4.6, Y = 0.5, R = 3.4 }, Heavy = true, Fx = "windSide" },
			up = { Name = "たつまきアッパー", Startup = 0.1, Active = 0.14, Recovery = 0.26, Damage = 9, Base = 32, Growth = 74, Angle = 88, Hit = { X = 0.8, Y = 3.5, R = 3 }, Fx = "windUp" },
			-- 必殺の 3段は「おし出す → とどく 風で 追う → 大きな 竜巻で しめ」。0% でも 遠くへ 運ぶ（通常攻撃では 追えない）
			special = { Name = "ガスト ウォール", Startup = 0.12, Active = 0.14, Recovery = 0.28, Damage = 6, Base = 54, Growth = 34, Angle = 8, Hit = { X = 4, Y = 0.6, R = 3.8 }, Heavy = true, Fx = "windSp1" },
			special2 = { Name = "エア カッター", Startup = 0.12, Active = 0, Recovery = 0.26, Damage = 5, Base = 50, Growth = 28, Angle = 10, Proj = { Speed = 90, Life = 0.8, Radius = 2 }, Fx = "windSp2" },
			special3 = { Name = "ハリケーン", Startup = 0.2, Active = 0, Recovery = 0.42, Damage = 12, Base = 48, Growth = 104, Angle = 24, Proj = { Speed = 60, Life = 1.1, Radius = 3.4 }, Heavy = true, Fx = "windSp3" },
			recover = { Name = "空とび", Startup = 0.06, Active = 0.25, Recovery = 0.38, Damage = 5, Base = 26, Growth = 36, Angle = 82, Hit = { X = 0.5, Y = 1.2, R = 3 }, SelfVel = { X = 10, Y = 95 }, Fx = "windRise" },
			ult = { Name = "テンペスト・ストーム", Startup = 0.42, Active = 1.2, Hits = 6, HitDmg = 2, Recovery = 0.5, Damage = 24, Base = 62, Growth = 118, Angle = 60, Hit = { X = 2, Y = 1.5, R = 10 }, Heavy = true, Fx = "windUlt" },
		},
	},
	{
		Id = "galaxy",
		Style = "star",
		-- ふわふわ ジャンプ：空中で 何回も（1回は ひくめ）、ゆっくり おちる
		AirJumps = 5,
		AirJumpVel = 40,
		Float = 32,
		Name = "ギャラクシー",
		Icon = "",
		Desc = "宇宙の変異。わく星といん石をあやつり、遠くから攻める。空中で5回ふわふわジャンプ",
		Color = Color3.fromRGB(150, 110, 255),
		Weight = 95,
		Speed = 1.0,
		Stats = { Power = 4, Speed = 3, Weight = 3 },
		Elem = "cosmic",
		Locked = true,
		Gacha = true,
		Unlock = "ガチャ（★5）で手に入る",
		Moves = {
			attack = { Name = "スター スロー", Startup = 0.08, Active = 0.08, Recovery = 0.18, Damage = 4, Base = 20, Growth = 14, Angle = 32, Hit = { X = 3.5, Y = 0.5, R = 2.4 }, Fx = "galaxy1" },
			attack2 = { Name = "スター スロー・返し", Startup = 0.07, Active = 0.08, Recovery = 0.2, Damage = 5, Base = 22, Growth = 16, Angle = 30, Hit = { X = 3.6, Y = 0.5, R = 2.5 }, Fx = "galaxy2" },
			attack3 = { Name = "メテオ コール", Startup = 0.1, Active = 0.12, Recovery = 0.3, Damage = 8, Base = 30, Growth = 56, Angle = 40, Hit = { X = 3.4, Y = 0.4, R = 2.9 }, Lunge = 12, Fx = "galaxy3" },
			side = { Name = "ワープ ストライク", Startup = 0.16, Active = 0.14, Recovery = 0.36, Damage = 13, Base = 36, Growth = 94, Angle = 36, Hit = { X = 2.5, Y = 0.5, R = 3 }, Lunge = 85, Heavy = true, Fx = "galaxySide" },
			up = { Name = "スター アッパー", Startup = 0.12, Active = 0.12, Recovery = 0.26, Damage = 10, Base = 32, Growth = 74, Angle = 88, Hit = { X = 1, Y = 3.2, R = 3 }, Fx = "galaxyUp" },
			special = { Name = "プラネット ショット", Startup = 0.16, Active = 0, Recovery = 0.28, Damage = 7, Base = 26, Growth = 34, Angle = 30, Proj = { Speed = 66, Life = 1.1, Radius = 2 }, Fx = "galaxySp1" },
			special2 = { Name = "メテオ ショット", Startup = 0.12, Active = 0, Recovery = 0.3, Damage = 8, Base = 28, Growth = 40, Angle = 32, Proj = { Speed = 92, Life = 0.9, Radius = 1.7 }, Fx = "galaxySp2" },
			special3 = { Name = "ビッグ スター", Startup = 0.2, Active = 0, Recovery = 0.42, Damage = 14, Base = 42, Growth = 100, Angle = 40, Proj = { Speed = 52, Life = 1.2, Radius = 3.2 }, Heavy = true, Fx = "galaxySp3" },
			recover = { Name = "グラビティ ジャンプ", Startup = 0.06, Active = 0.25, Recovery = 0.4, Damage = 6, Base = 28, Growth = 40, Angle = 82, Hit = { X = 0.5, Y = 1.2, R = 3 }, SelfVel = { X = 8, Y = 92 }, Fx = "galaxyRise" },
			ult = { Name = "スーパーノヴァ", Startup = 0.44, Active = 1.2, Hits = 6, HitDmg = 2, Recovery = 0.5, Damage = 26, Base = 64, Growth = 118, Angle = 55, Hit = { X = 3, Y = 1, R = 11 }, Heavy = true, Fx = "galaxyUlt" },
		},
	},
	{
		Id = "shadow",
		Style = "ninja",
		Name = "シャドウ",
		Icon = "",
		Desc = "影の変異。とても速く、影の分身といっしょに攻める。必殺長押しでタメ攻撃",
		Color = Color3.fromRGB(170, 70, 255),
		Weight = 88,
		Speed = 1.1,
		Stats = { Power = 3, Speed = 5, Weight = 2 },
		Elem = "shadow",
		Locked = true,
		Gacha = true,
		Unlock = "ガチャ（★5）で手に入る",
		Moves = {
			attack = { Name = "影ぎり", Startup = 0.06, Active = 0.08, Recovery = 0.15, Damage = 4, Base = 20, Growth = 13, Angle = 32, Hit = { X = 3, Y = 0.5, R = 2.4 }, Fx = "shadow1" },
			attack2 = { Name = "影ぎり・返し", Startup = 0.06, Active = 0.08, Recovery = 0.16, Damage = 4, Base = 20, Growth = 14, Angle = 30, Hit = { X = 3.1, Y = 0.5, R = 2.5 }, Fx = "shadow2" },
			attack3 = { Name = "やみげり", Startup = 0.09, Active = 0.12, Recovery = 0.28, Damage = 7, Base = 30, Growth = 55, Angle = 40, Hit = { X = 3.3, Y = 0.5, R = 2.8 }, Lunge = 14, Fx = "shadow3" },
			side = { Name = "影つらぬき", Startup = 0.18, Active = 0.16, Recovery = 0.36, Damage = 13, Base = 36, Growth = 92, Angle = 34, Hit = { X = 2.6, Y = 0.5, R = 2.9 }, Lunge = 60, Heavy = true, Fx = "shadowSide" },
			up = { Name = "シャドウ アッパー", Startup = 0.1, Active = 0.12, Recovery = 0.24, Damage = 9, Base = 32, Growth = 72, Angle = 88, Hit = { X = 1, Y = 3.2, R = 2.9 }, Fx = "shadowUp" },
			special = { Name = "シャドウ ステップ", Startup = 0.1, Active = 0.18, Recovery = 0.3, Damage = 9, Base = 30, Growth = 55, Angle = 30, Hit = { X = 2.5, Y = 0.5, R = 2.8 }, Lunge = 78, Fx = "shadowSp1" },
			special2 = { Name = "分身スピン", Startup = 0.1, Active = 0.2, Recovery = 0.3, Damage = 10, Base = 32, Growth = 64, Angle = 50, Hit = { X = 2, Y = 0.8, R = 3.6 }, Lunge = 24, Link = true, Heavy = true, Fx = "shadowSp2" },
			special3 = { Name = "やみのツメ", Startup = 0.18, Active = 0.14, Recovery = 0.42, Damage = 15, Base = 42, Growth = 102, Angle = 68, Hit = { X = 3, Y = -0.2, R = 3.8 }, Heavy = true, Fx = "shadowSp3" },
			recover = { Name = "影わたり", Startup = 0.06, Active = 0.25, Recovery = 0.38, Damage = 6, Base = 28, Growth = 40, Angle = 82, Hit = { X = 0.5, Y = 1.2, R = 3 }, SelfVel = { X = 12, Y = 90 }, Fx = "shadowRise" },
			charge = { Name = "やみの一せん", Startup = 0.05, Active = 0.18, Recovery = 0.38, Damage = 11, Base = 34, Growth = 90, Angle = 32, Hit = { X = 2.6, Y = 0.5, R = 3 }, Lunge = 85, Heavy = true, Fx = "shadowSp1" },
			ult = { Name = "ナイトメア・パレード", Startup = 0.34, Active = 1.2, Hits = 6, HitDmg = 2, Recovery = 0.45, Damage = 25, Base = 62, Growth = 118, Angle = 45, Hit = { X = 4, Y = 0.5, R = 6 }, Lunge = 70, Heavy = true, Fx = "shadowUlt" },
		},
	},
	{
		Id = "chrono",
		Style = "clock",
		Name = "クロノ",
		Icon = "",
		Desc = "時の変異。針の剣で斬り、当てた相手の時間をおそくする。上＋強で少し前の場所へ戻る",
		Color = Color3.fromRGB(60, 205, 230),
		Weight = 94,
		Speed = 1,
		Stats = { Power = 3, Speed = 4, Weight = 3 },
		Elem = "clock",
		Locked = true,
		Gacha = true,
		Unlock = "ガチャ（★5）で手に入る",
		Moves = {
			attack = { Name = "セコンド スラッシュ", Startup = 0.07, Active = 0.08, Recovery = 0.17, Damage = 4, Base = 20, Growth = 13, Angle = 32, Hit = { X = 3.3, Y = 0.5, R = 2.5 }, Fx = "chrono1" },
			attack2 = { Name = "セコンド スラッシュ・返し", Startup = 0.07, Active = 0.08, Recovery = 0.18, Damage = 4, Base = 20, Growth = 15, Angle = 32, Hit = { X = 3.4, Y = 0.6, R = 2.6 }, Fx = "chrono2" },
			attack3 = { Name = "ロング ハンド", Startup = 0.1, Active = 0.12, Recovery = 0.3, Damage = 8, Base = 30, Growth = 54, Angle = 40, Hit = { X = 3, Y = 0.5, R = 3.2 }, Lunge = 12, Slow = 0.6, Fx = "chrono3" },
			side = { Name = "タイム スキップ", Startup = 0.17, Active = 0.15, Recovery = 0.36, Damage = 12, Base = 34, Growth = 90, Angle = 34, Hit = { X = 2.7, Y = 0.5, R = 3 }, Lunge = 82, Heavy = true, Slow = 0.8, Fx = "chronoSide" },
			up = { Name = "アワー アッパー", Startup = 0.11, Active = 0.12, Recovery = 0.26, Damage = 9, Base = 32, Growth = 72, Angle = 88, Hit = { X = 1, Y = 3.2, R = 3 }, Fx = "chronoUp" },
			special = { Name = "クロック ダーツ", Startup = 0.14, Active = 0, Recovery = 0.26, Damage = 6, Base = 22, Growth = 26, Angle = 30, Proj = { Speed = 82, Life = 0.9, Radius = 1.6 }, Slow = 0.9, Fx = "chronoSp1" },
			special2 = { Name = "スロウ ゾーン", Startup = 0.12, Active = 0.16, Recovery = 0.26, Damage = 8, Base = 28, Growth = 46, Angle = 45, Hit = { X = 2.2, Y = 0.5, R = 3.9 }, Lunge = 18, Link = true, Slow = 1.6, Fx = "chronoSp2" },
			special3 = { Name = "ミッドナイト", Startup = 0.22, Active = 0.14, Recovery = 0.44, Damage = 15, Base = 42, Growth = 102, Angle = 58, Hit = { X = 4, Y = 0.2, R = 4 }, Heavy = true, Slow = 1, Fx = "chronoSp3" },
			recover = { Name = "リワインド", Startup = 0.14, Active = 0.22, Recovery = 0.36, Damage = 6, Base = 28, Growth = 40, Angle = 82, Hit = { X = 0.5, Y = 1.2, R = 3 }, SelfVel = { X = 8, Y = 86 }, Rewind = 45, Fx = "chronoRise" },
			ult = { Name = "クロノ・ストップ", Startup = 0.4, Active = 1.2, Hits = 6, HitDmg = 2, Recovery = 0.5, Damage = 25, Base = 62, Growth = 118, Angle = 48, Hit = { X = 3.6, Y = 1, R = 8 }, Lunge = 40, Heavy = true, Fx = "chronoUlt" },
		},
	},
	{
		Id = "oni",
		Style = "club",
		Name = "オニ",
		Icon = "",
		Desc = "鬼の変異。大きな金棒で地面ごとたたき割る。ダメージを受けるほど怒って攻撃が強くなる",
		Color = Color3.fromRGB(226, 48, 44),
		Weight = 122,
		Speed = 0.9,
		Stats = { Power = 5, Speed = 2, Weight = 5 },
		Elem = "oni",
		Rage = 0.4,
		Locked = true,
		Gacha = true,
		Unlock = "ガチャ（★5）で手に入る",
		Moves = {
			attack = { Name = "金棒 ふりおろし", Startup = 0.1, Active = 0.1, Recovery = 0.21, Damage = 5, Base = 23, Growth = 16, Angle = 32, Hit = { X = 3.3, Y = 0.5, R = 2.6 }, Fx = "oni1" },
			attack2 = { Name = "金棒 ふりあげ", Startup = 0.1, Active = 0.1, Recovery = 0.23, Damage = 5, Base = 23, Growth = 17, Angle = 32, Hit = { X = 3.4, Y = 0.6, R = 2.7 }, Fx = "oni2" },
			attack3 = { Name = "鬼くだき", Startup = 0.14, Active = 0.12, Recovery = 0.36, Damage = 9, Base = 33, Growth = 60, Angle = 48, Hit = { X = 3.4, Y = 0.3, R = 3.2 }, Heavy = true, Fx = "oni3" },
			side = { Name = "金棒 フルスイング", Startup = 0.25, Active = 0.15, Recovery = 0.44, Damage = 14, Base = 39, Growth = 98, Angle = 34, Hit = { X = 3.4, Y = 0.5, R = 3.4 }, Lunge = 36, Heavy = true, Fx = "oniSide" },
			up = { Name = "かちあげ", Startup = 0.15, Active = 0.12, Recovery = 0.32, Damage = 10, Base = 34, Growth = 76, Angle = 88, Hit = { X = 1.2, Y = 3.1, R = 3.1 }, Fx = "oniUp" },
			special = { Name = "鬼太鼓", Startup = 0.19, Active = 0, Recovery = 0.33, Damage = 9, Base = 28, Growth = 40, Angle = 34, Proj = { Speed = 58, Life = 0.95, Radius = 2.1 }, Link = true, Fx = "oniSp1" },
			special2 = { Name = "四股ふみ", Startup = 0.17, Active = 0.14, Recovery = 0.36, Damage = 11, Base = 35, Growth = 66, Angle = 72, Hit = { X = 2.4, Y = -0.4, R = 3.8 }, Lunge = 22, Heavy = true, Fx = "oniSp2" },
			special3 = { Name = "鬼神 大金棒", Startup = 0.27, Active = 0.14, Recovery = 0.5, Damage = 17, Base = 45, Growth = 106, Angle = 56, Hit = { X = 4.2, Y = 0, R = 4.4 }, Heavy = true, Fx = "oniSp3" },
			recover = { Name = "鬼火のぼり", Startup = 0.11, Active = 0.25, Recovery = 0.46, Damage = 7, Base = 28, Growth = 42, Angle = 82, Hit = { X = 0, Y = 1.2, R = 3.2 }, SelfVel = { X = 7, Y = 80 }, Fx = "oniRise" },
			ult = { Name = "鬼神 百貫落とし", Startup = 0.45, Active = 1.2, Hits = 6, HitDmg = 2, Recovery = 0.55, Damage = 26, Base = 65, Growth = 120, Angle = 56, Hit = { X = 3, Y = 1, R = 9 }, Lunge = 24, Heavy = true, Fx = "oniUlt" },
		},
	},
	{
		Id = "melody",
		Style = "mic",
		Name = "メロディ",
		Icon = "",
		Desc = "音の変異。マイクスタンドの槍で戦う。続けて当てるほど攻撃が速くなり、くらうと元に戻る",
		Color = Color3.fromRGB(84, 216, 236),
		Weight = 92,
		Speed = 1.05,
		Stats = { Power = 3, Speed = 5, Weight = 2 },
		Elem = "melody",
		Tempo = 5,
		Locked = true,
		Unlock = "ボルトのストーリー7をクリア",
		Moves = {
			attack = { Name = "ワン・ビート", Startup = 0.07, Active = 0.08, Recovery = 0.16, Damage = 4, Base = 20, Growth = 13, Angle = 32, Hit = { X = 3.4, Y = 0.5, R = 2.4 }, Fx = "melody1" },
			attack2 = { Name = "ツー・ビート", Startup = 0.07, Active = 0.08, Recovery = 0.17, Damage = 4, Base = 20, Growth = 14, Angle = 32, Hit = { X = 3.5, Y = 0.6, R = 2.5 }, Fx = "melody2" },
			attack3 = { Name = "スピン・コーラス", Startup = 0.1, Active = 0.13, Recovery = 0.29, Damage = 7, Base = 30, Growth = 54, Angle = 40, Hit = { X = 2.4, Y = 0.5, R = 3.3 }, Lunge = 12, Fx = "melody3" },
			side = { Name = "サビ・スラスト", Startup = 0.17, Active = 0.15, Recovery = 0.36, Damage = 12, Base = 35, Growth = 92, Angle = 34, Hit = { X = 3.6, Y = 0.5, R = 2.9 }, Lunge = 58, Heavy = true, Fx = "melodySide" },
			up = { Name = "ハイトーン", Startup = 0.1, Active = 0.12, Recovery = 0.25, Damage = 9, Base = 32, Growth = 72, Angle = 88, Hit = { X = 0.9, Y = 3.3, R = 2.9 }, Fx = "melodyUp" },
			special = { Name = "ビート・ショット", Startup = 0.13, Active = 0, Recovery = 0.26, Damage = 6, Base = 22, Growth = 28, Angle = 32, Proj = { Speed = 78, Life = 0.9, Radius = 1.6 }, Fx = "melodySp1" },
			special2 = { Name = "音の壁", Startup = 0.12, Active = 0.24, Recovery = 0.28, Damage = 8, Base = 30, Growth = 52, Angle = 40, Hit = { X = 2.8, Y = 0.8, R = 3.8 }, Link = true, Erase = true, Fx = "melodySp2" },
			special3 = { Name = "ドロップ・ザ・ベース", Startup = 0.22, Active = 0.14, Recovery = 0.44, Damage = 15, Base = 42, Growth = 102, Angle = 58, Hit = { X = 3.8, Y = 0, R = 4.1 }, Heavy = true, Fx = "melodySp3" },
			recover = { Name = "クレッシェンド", Startup = 0.08, Active = 0.25, Recovery = 0.38, Damage = 6, Base = 28, Growth = 40, Angle = 82, Hit = { X = 0.3, Y = 1.2, R = 3 }, SelfVel = { X = 9, Y = 86 }, Fx = "melodyRise" },
			ult = { Name = "アンコール・ライブ", Startup = 0.38, Active = 1.2, Recovery = 0.5, Damage = 25, Base = 62, Growth = 118, Angle = 46, Hit = { X = 3.2, Y = 1, R = 8 }, Hits = 6, HitDmg = 2, Lunge = 30, Heavy = true, Fx = "melodyUlt" },
		},
	},
	{
		Id = "papillon",
		Style = "rapier",
		Name = "パピヨン",
		Icon = "",
		Desc = "蝶の変異。レイピアで舞うように刺す。当てた相手は毒のりんぷんで、しばらくダメージが増え続ける",
		Color = Color3.fromRGB(150, 104, 240),
		Weight = 88,
		Speed = 1.08,
		Stats = { Power = 2, Speed = 5, Weight = 2 },
		Elem = "papillon",
		Poison = 4,
		AirJumps = 4,
		AirJumpVel = 42,
		Float = 40,
		Locked = true,
		Unlock = "プラントのストーリー7をクリア",
		Moves = {
			attack = { Name = "フルーレ", Startup = 0.06, Active = 0.08, Recovery = 0.15, Damage = 4, Base = 20, Growth = 12, Angle = 30, Hit = { X = 3.5, Y = 0.5, R = 2.2 }, Fx = "papillon1" },
			attack2 = { Name = "フルーレ・返し", Startup = 0.06, Active = 0.08, Recovery = 0.16, Damage = 4, Base = 20, Growth = 13, Angle = 32, Hit = { X = 3.5, Y = 0.6, R = 2.3 }, Fx = "papillon2" },
			attack3 = { Name = "バタフライ・キス", Startup = 0.1, Active = 0.12, Recovery = 0.28, Damage = 6, Base = 29, Growth = 52, Angle = 42, Hit = { X = 3.6, Y = 0.5, R = 2.6 }, Lunge = 18, Fx = "papillon3" },
			side = { Name = "アゲハ・ランジュ", Startup = 0.16, Active = 0.16, Recovery = 0.36, Damage = 11, Base = 34, Growth = 90, Angle = 32, Hit = { X = 3.4, Y = 0.5, R = 2.7 }, Lunge = 78, Heavy = true, Fx = "papillonSide" },
			up = { Name = "花びら上げ", Startup = 0.1, Active = 0.12, Recovery = 0.24, Damage = 8, Base = 31, Growth = 70, Angle = 88, Hit = { X = 0.9, Y = 3.3, R = 2.9 }, Fx = "papillonUp" },
			special = { Name = "りんぷんの蝶", Startup = 0.14, Active = 0, Recovery = 0.26, Damage = 5, Base = 20, Growth = 24, Angle = 34, Proj = { Speed = 56, Life = 1.25, Radius = 1.7 }, Fx = "papillonSp1" },
			special2 = { Name = "蝶のワルツ", Startup = 0.11, Active = 0.2, Recovery = 0.27, Damage = 8, Base = 28, Growth = 48, Angle = 48, Hit = { X = 1.8, Y = 0.8, R = 3.8 }, Lunge = 24, Link = true, Fx = "papillonSp2" },
			special3 = { Name = "毒の花吹雪", Startup = 0.2, Active = 0.16, Recovery = 0.42, Damage = 14, Base = 41, Growth = 100, Angle = 60, Hit = { X = 3.4, Y = 0.6, R = 4.2 }, Heavy = true, Fx = "papillonSp3" },
			recover = { Name = "羽化", Startup = 0.08, Active = 0.26, Recovery = 0.36, Damage = 5, Base = 27, Growth = 38, Angle = 84, Hit = { X = 0.2, Y = 1.2, R = 3.1 }, SelfVel = { X = 8, Y = 84 }, Fx = "papillonRise" },
			ult = { Name = "千の蝶の舞踏会", Startup = 0.38, Active = 1.2, Recovery = 0.5, Damage = 24, Base = 62, Growth = 116, Angle = 46, Hit = { X = 3.2, Y = 1, R = 8 }, Hits = 6, HitDmg = 2, Lunge = 36, Heavy = true, Fx = "papillonUlt" },
		},
	},
	{
		Id = "mirror",
		Style = "mirror",
		Name = "ミラー",
		Icon = "",
		Desc = "鏡の変異。短剣と鏡の盾で戦う。ガード中や鏡の技の間は、飛んできた技をはね返す",
		Color = Color3.fromRGB(176, 206, 232),
		Weight = 101,
		Speed = 0.98,
		Stats = { Power = 3, Speed = 3, Weight = 4 },
		Elem = "mirror",
		Reflect = true,
		Locked = true,
		Unlock = "アイスのストーリー7をクリア",
		Moves = {
			attack = { Name = "ミラー・カット", Startup = 0.07, Active = 0.08, Recovery = 0.17, Damage = 4, Base = 20, Growth = 13, Angle = 32, Hit = { X = 3, Y = 0.5, R = 2.4 }, Fx = "mirror1" },
			attack2 = { Name = "返し刃", Startup = 0.07, Active = 0.08, Recovery = 0.18, Damage = 4, Base = 20, Growth = 15, Angle = 32, Hit = { X = 3.1, Y = 0.6, R = 2.5 }, Fx = "mirror2" },
			attack3 = { Name = "シールド・バッシュ", Startup = 0.11, Active = 0.12, Recovery = 0.31, Damage = 8, Base = 31, Growth = 56, Angle = 38, Hit = { X = 3, Y = 0.5, R = 2.8 }, Lunge = 20, Fx = "mirror3" },
			side = { Name = "鏡わたり", Startup = 0.18, Active = 0.15, Recovery = 0.37, Damage = 13, Base = 36, Growth = 92, Angle = 34, Hit = { X = 2.8, Y = 0.5, R = 3 }, Lunge = 74, Heavy = true, Fx = "mirrorSide" },
			up = { Name = "プリズム・アッパー", Startup = 0.11, Active = 0.12, Recovery = 0.26, Damage = 9, Base = 32, Growth = 73, Angle = 88, Hit = { X = 1, Y = 3.2, R = 2.9 }, Fx = "mirrorUp" },
			special = { Name = "かけらの矢", Startup = 0.14, Active = 0, Recovery = 0.27, Damage = 7, Base = 23, Growth = 28, Angle = 30, Proj = { Speed = 80, Life = 0.9, Radius = 1.5 }, Fx = "mirrorSp1" },
			special2 = { Name = "はね返しの鏡", Startup = 0.09, Active = 0.34, Recovery = 0.26, Damage = 8, Base = 29, Growth = 50, Angle = 38, Hit = { X = 2.4, Y = 0.6, R = 3.5 }, Link = true, Mirror = true, Fx = "mirrorSp2" },
			special3 = { Name = "万華鏡ブレイク", Startup = 0.22, Active = 0.14, Recovery = 0.45, Damage = 16, Base = 43, Growth = 103, Angle = 58, Hit = { X = 3.9, Y = 0.2, R = 4 }, Heavy = true, Fx = "mirrorSp3" },
			recover = { Name = "鏡ぬけ", Startup = 0.09, Active = 0.25, Recovery = 0.38, Damage = 6, Base = 28, Growth = 40, Angle = 82, Hit = { X = 0.4, Y = 1.2, R = 3 }, SelfVel = { X = 9, Y = 87 }, Fx = "mirrorRise" },
			ult = { Name = "鏡の国", Startup = 0.4, Active = 1.2, Recovery = 0.5, Damage = 25, Base = 63, Growth = 119, Angle = 46, Hit = { X = 3.4, Y = 1, R = 8 }, Hits = 6, HitDmg = 2, Lunge = 30, Heavy = true, Fx = "mirrorUlt" },
		},
	},
}

-- ダメージを まとめて 調整（%が すぐ たまりすぎないように）
do
	local GameConfig = require(script.Parent:WaitForChild("GameConfig"))
	local k = GameConfig.Knockback.DamageScale or 1
	local LowMoves = require(script.Parent:WaitForChild("LowMoves"))
	JobConfig.Trip = LowMoves.Trip
	for _, j in JobConfig.List do
		LowMoves.add(j.Id, j.Moves)
		for _, m in j.Moves do
			m.Damage = math.max(1, math.floor(m.Damage * k + 0.5))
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

-- 空中で 下＋攻撃：下げり（ななめ下へ たたきおとす メテオ）。キャラに Moves.down が なければ これ
JobConfig.DownAir = { Name = "メテオキック", Startup = 0.11, Active = 0.14, Recovery = 0.3, Damage = 9, Base = 26, Growth = 70, Angle = -65, Hit = { X = 0.8, Y = -2.4, R = 2.9 }, Fx = "downKick", Air = true }

-- 空中で 下＋必殺：メテオダイブ（一瞬 ためて 真下へ つっこみ、まきこんで 叩きおとす 強わざ）
--  Dive … 真下へ おちる 速さ（空中ジャンプは のこる）
JobConfig.DownSpecial = { Name = "メテオダイブ", Startup = 0.18, Active = 0.32, Recovery = 0.42, Damage = 14, Base = 34, Growth = 95, Angle = -80, Hit = { X = 0.6, Y = -1.8, R = 3.6 }, Dive = 95, Heavy = true, Fx = "diveSlam", Air = true }

-- タイプごとの 空中 下＋必殺。見た目（MoveFX.dive）と ポーズは Fx の 名前で きまる
--  DiveX … 前へ すすむ 速さ   Bounce … 着地で はねかえる 速さ
local function dive(o: any): any
	o.Heavy = true
	o.Air = true
	return o
end
JobConfig.Dives = {
	-- ツメの 車輪に なって ななめ下へ
	beast = dive({ Name = "ホイールクロー", Startup = 0.14, Active = 0.4, Recovery = 0.36, Damage = 12, Base = 32, Growth = 88, Angle = -72, Hit = { X = 1.2, Y = -1.2, R = 3.4 }, Dive = 88, DiveX = 38, Fx = "diveClaw" }),
	-- 頭から つっこむ 火の玉
	flame = dive({ Name = "フレアコメット", Startup = 0.2, Active = 0.4, Recovery = 0.44, Damage = 14, Base = 34, Growth = 96, Angle = -76, Hit = { X = 1, Y = -1.8, R = 3.8 }, Dive = 98, DiveX = 22, Fx = "diveComet" }),
	-- 足の下の 大きな 磁石で ふみつぶす
	magnet = dive({ Name = "マグネスタンプ", Startup = 0.2, Active = 0.38, Recovery = 0.44, Damage = 15, Base = 36, Growth = 96, Angle = -86, Hit = { X = 0, Y = -2.8, R = 3.6 }, Dive = 112, Fx = "diveMagnet" }),
	-- 足が 長い トゲの ツルに なって つきさす（はばは せまい、下へ 長い）
	plant = dive({ Name = "ソーンスピア", Startup = 0.18, Active = 0.42, Recovery = 0.42, Damage = 13, Base = 32, Growth = 92, Angle = -88, Hit = { X = 0.2, Y = -5, R = 2.4 }, Dive = 82, Fx = "diveThorn" }),
	-- 石の かたまりに なって おしつぶす（いちばん 重い）
	rock = dive({ Name = "ロックプレス", Startup = 0.28, Active = 0.42, Recovery = 0.56, Damage = 18, Base = 40, Growth = 108, Angle = -88, Hit = { X = 0, Y = -1, R = 4.4 }, Dive = 125, Fx = "diveRock" }),
	-- 巨大な つららに なって おちる
	ice = dive({ Name = "つららドロップ", Startup = 0.22, Active = 0.4, Recovery = 0.44, Damage = 14, Base = 34, Growth = 95, Angle = -86, Hit = { X = 0, Y = -3.4, R = 3 }, Dive = 108, Fx = "diveIcicle" }),
	-- いなずまに なって 一瞬で おちる（いちばん 速い）
	volt = dive({ Name = "サンダーフォール", Startup = 0.12, Active = 0.32, Recovery = 0.4, Damage = 12, Base = 32, Growth = 88, Angle = -84, Hit = { X = 0, Y = -1.6, R = 3.2 }, Dive = 185, Fx = "diveBolt" }),
	-- 大きな しずくに なって つぶし、ボヨンと はねる
	slime = dive({ Name = "ぷるぷるプレス", Startup = 0.22, Active = 0.42, Recovery = 0.34, Damage = 13, Base = 34, Growth = 92, Angle = -80, Hit = { X = 0, Y = -1.2, R = 4.1 }, Dive = 84, Bounce = 52, Fx = "diveSlime" }),
	-- 回る 竜巻の ドリル
	wind = dive({ Name = "トルネードドリル", Startup = 0.14, Active = 0.44, Recovery = 0.34, Damage = 11, Base = 34, Growth = 92, Angle = -74, Hit = { X = 0.4, Y = -2.4, R = 3.4 }, Dive = 80, DiveX = 20, Fx = "diveDrill" }),
	-- わく星に のって おちる
	galaxy = dive({ Name = "プラネットフォール", Startup = 0.26, Active = 0.42, Recovery = 0.48, Damage = 15, Base = 36, Growth = 100, Angle = -85, Hit = { X = 0, Y = -3.2, R = 4 }, Dive = 92, Fx = "divePlanet" }),
	-- 影に とけて まっさかさまに つらぬく
	shadow = dive({ Name = "影おとし", Startup = 0.1, Active = 0.34, Recovery = 0.38, Damage = 12, Base = 32, Growth = 90, Angle = -80, Hit = { X = 0.6, Y = -2, R = 3 }, Dive = 140, DiveX = 16, Fx = "diveShadow" }),
	-- 金棒ごと おちて 地面を わる
	oni = dive({ Name = "鬼おとし", Startup = 0.24, Active = 0.42, Recovery = 0.52, Damage = 16, Base = 37, Growth = 102, Angle = -86, Hit = { X = 0.4, Y = -2, R = 4 }, Dive = 118, Fx = "diveClub" }),
	-- 大きな 時計の 針に なって まっすぐ つきささる
	chrono = dive({ Name = "タイム ドロップ", Startup = 0.18, Active = 0.36, Recovery = 0.4, Damage = 13, Base = 33, Growth = 92, Angle = -84, Hit = { X = 0, Y = -2.8, R = 3.2 }, Dive = 120, Slow = 0.9, Fx = "diveClock" }),
	-- マイクスタンドごと 客席へ ダイブ
	melody = dive({ Name = "ステージ・ダイブ", Startup = 0.16, Active = 0.38, Recovery = 0.4, Damage = 13, Base = 33, Growth = 92, Angle = -82, Hit = { X = 0.3, Y = -2.4, R = 3.4 }, Dive = 112, Fx = "diveMic" }),
	-- 羽を とじて きりもみで つきさす
	papillon = dive({ Name = "モルフォ・ダイブ", Startup = 0.13, Active = 0.4, Recovery = 0.36, Damage = 11, Base = 32, Growth = 88, Angle = -76, Hit = { X = 0.8, Y = -2.6, R = 2.9 }, Dive = 104, DiveX = 24, Fx = "diveFly" }),
	-- 大きな 鏡の かけらに のって おちる
	mirror = dive({ Name = "ミラー・フォール", Startup = 0.19, Active = 0.4, Recovery = 0.43, Damage = 14, Base = 34, Growth = 95, Angle = -86, Hit = { X = 0, Y = -2.8, R = 3.4 }, Dive = 116, Fx = "diveMirror" }),
} :: { [string]: any }

-- 鬼の 怒り：いまの ダメージ％から 0〜1
JobConfig.RagePct = { 30, 120 }
function JobConfig.rage(jobId: any, pct: number): number
	local j = JobConfig.get(jobId)
	local P = JobConfig.RagePct
	return j and j.Rage and math.clamp((pct - P[1]) / (P[2] - P[1]), 0, 1) or 0
end

function JobConfig.move(jobId: any, key: any): Move?
	local j = JobConfig.get(jobId)
	if not j or typeof(key) ~= "string" then
		return nil
	end
	if key == "down" then
		return (j.Moves :: any).down or JobConfig.DownAir
	end
	if key == "downSp" then
		return JobConfig.Dives[j.Id] or JobConfig.DownSpecial
	end
	return j.Moves[key]
end

-- 空中ジャンプの 回数（3だんとび = 2）
function JobConfig.airJumps(jobId: any, default: number): number
	local j = JobConfig.get(jobId)
	return j and j.AirJumps or default
end

function JobConfig.airJumpVel(jobId: any, default: number): number
	local j = JobConfig.get(jobId)
	return j and j.AirJumpVel or default
end

-- タメ攻撃：タメの 長さ（秒）から つよさを きめた わざを つくる。lvl は 0〜1
function JobConfig.chargeLevel(held: number): number
	local C = JobConfig.Charge
	return math.clamp(held / C.Full, 0, 1)
end
function JobConfig.chargeMove(jobId: any, lvl: number): Move?
	local mv = JobConfig.move(jobId, "charge")
	if not mv then
		return nil
	end
	local C = JobConfig.Charge
	local m = table.clone(mv) :: any
	m.Damage = math.floor(mv.Damage * (1 + C.Dmg * lvl) + 0.5)
	m.Base = mv.Base * (1 + C.Kb * lvl)
	m.Growth = mv.Growth * (1 + C.Kb * lvl)
	if mv.Lunge then
		m.Lunge = mv.Lunge * (0.7 + 0.5 * lvl)
	end
	m.ChargeLvl = lvl
	return m
end

-- わざ全体の 長さ
function JobConfig.total(m: Move): number
	return m.Startup + m.Active + m.Recovery
end

-- つなぎ技（Link）の しるしを つける：よわい 1・2だんめ（とびどうぐ・ひきよせ・おもい わざは のぞく）
JobConfig.LinkKeys = { attack = true, attack2 = true, special2 = true }
for _, j in JobConfig.List do
	for k in JobConfig.LinkKeys do
		local mv = (j.Moves :: any)[k]
		if mv and not mv.Proj and not mv.PullTo and not mv.Heavy and not mv.SelfVel and mv.Hit then
			mv.Link = true
			-- 2だんめは すこし ふみこんで とどく ように
			if k ~= "attack" and not mv.Lunge then
				mv.Lunge = 6
			end
		end
	end
end

-- スロー：強（強ボタン・タメ・スマッシュ）は 少し、奥義は はっきり ゆっくり。何が おきたか 見える ように
--  ふりかぶり・当たり・すき・とびどうぐ・急降下を まるごと のばす。通常攻撃と 上＋強（復帰）は そのまま
--  T … 何倍 ゆっくりか、Raw … もとの 時間（エフェクトは これを T 倍で ながす）
-- テンポアップ（メロディ）：n だんめの わざ。ぜんぶの 時間を みじかく する（奥義は かわらない）
JobConfig.TempoStep = 0.055 -- 1だんごとに この ぶん はやい
JobConfig.TempoKeep = 4 -- この秒 当てないと もどる
local fast: { [any]: { any } } = setmetatable({}, { __mode = "k" }) :: any
function JobConfig.tempoMove(mv: any, n: number?): any
	if not mv or not n or n < 1 or mv.Hits then
		return mv
	end
	local memo = fast[mv]
	if not memo then
		memo = {}
		fast[mv] = memo
	end
	if not memo[n] then
		local k = 1 - JobConfig.TempoStep * n
		local m = table.clone(mv)
		m.Raw = mv.Raw or mv
		m.T = (mv.T or 1) * k
		m.Startup *= k
		m.Active *= k
		m.Recovery *= k
		memo[n] = m
	end
	return memo[n]
end
-- その 人の いまの テンポで（サーバーが Mutation に 書く）
function JobConfig.live(mv: any, char: any): any
	local mu = typeof(char) == "Instance" and char:FindFirstChild("Mutation")
	local n = mu and mu:GetAttribute("Tempo")
	return if typeof(n) == "number" then JobConfig.tempoMove(mv, n) else mv
end

JobConfig.Slow = { Strong = 1.3, Ult = 1.6, Hit = 1.3 }
-- chain … つぎの だんが ある わざ：すきは のばさない（連打の 2発目が とどく ように）
local function slowDown(mv: any, k: number, chain: boolean?)
	if not mv or mv.T then
		return
	end
	mv.Raw = table.clone(mv)
	mv.T = k
	mv.Startup *= k
	mv.Active *= k
	if not chain then
		mv.Recovery *= k
	end
	if mv.Proj then
		mv.Proj = table.clone(mv.Proj)
		mv.Proj.Speed /= k
		mv.Proj.Life *= k
	end
	if mv.Dive then
		mv.Dive /= k
	end
end
for _, j in JobConfig.List do
	for _, key in { "special", "special2", "special3", "side", "charge", "downSp", "low2", "downSm", "upSm" } do
		slowDown(JobConfig.move(j.Id, key), JobConfig.Slow.Strong, JobConfig.Chain.Next[key] ~= nil)
	end
	-- 2・3だんめは 半歩 ふみこむ（ゆっくりに なった ぶん とんだ 相手にも とどく）
	for _, key in { "special2", "special3" } do
		local mv = (j.Moves :: any)[key]
		if mv and not mv.Proj and not mv.SelfVel and not mv.PullTo then
			mv.Lunge = (mv.Lunge or 0) + 5
		end
	end
	slowDown((j.Moves :: any).ult, JobConfig.Slow.Ult)
end
return JobConfig
