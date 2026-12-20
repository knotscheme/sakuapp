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
JobConfig.Ult = { Max = 100, PerDamageDealt = 1.6, PerDamageTaken = 0.9 }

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
			side = { Name = "ビッグクロー", Startup = 0.2, Active = 0.12, Recovery = 0.35, Damage = 13, Base = 34, Growth = 90, Angle = 38, Hit = { X = 4, Y = 0.3, R = 3 }, Lunge = 18, Heavy = true, Fx = "slash" },
			up = { Name = "クローアッパー", Startup = 0.12, Active = 0.14, Recovery = 0.26, Damage = 9, Base = 32, Growth = 70, Angle = 88, Hit = { X = 0.8, Y = 3.5, R = 3 }, Fx = "slashUp" },
			special = { Name = "とびかかり", Startup = 0.15, Active = 0.18, Recovery = 0.35, Damage = 10, Base = 30, Growth = 60, Angle = 30, Hit = { X = 2.5, Y = 0.3, R = 2.8 }, Lunge = 60, Fx = "dash" },
			ult = { Name = "ビースト・ラッシュ", Startup = 0.3, Active = 0.35, Recovery = 0.45, Damage = 24, Base = 60, Growth = 120, Angle = 40, Hit = { X = 4, Y = 0.5, R = 4.6 }, Lunge = 75, Heavy = true, Fx = "ultBeast" },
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
			special2 = { Name = "炎アッパー", Startup = 0.12, Active = 0.14, Recovery = 0.3, Damage = 11, Base = 32, Growth = 70, Angle = 80, Hit = { X = 2, Y = 2, R = 3.2 }, Heavy = true, Fx = "flameUpper" },
			special3 = { Name = "大爆発", Startup = 0.22, Active = 0.12, Recovery = 0.45, Damage = 16, Base = 44, Growth = 105, Angle = 42, Hit = { X = 3.5, Y = 0.5, R = 4.2 }, Heavy = true, Fx = "bigBurst" },
			side = { Name = "フレイムバースト", Startup = 0.26, Active = 0.1, Recovery = 0.4, Damage = 15, Base = 36, Growth = 95, Angle = 40, Hit = { X = 4.5, Y = 0.5, R = 3.2 }, Heavy = true, Fx = "burst" },
			up = { Name = "ほのおの はしら", Startup = 0.14, Active = 0.12, Recovery = 0.28, Damage = 10, Base = 30, Growth = 75, Angle = 90, Hit = { X = 0, Y = 4, R = 3.2 }, Fx = "pillar" },
			special = { Name = "ファイアボール", Startup = 0.18, Active = 0, Recovery = 0.3, Damage = 8, Base = 26, Growth = 35, Angle = 30, Proj = { Speed = 70, Life = 1.1, Radius = 1.8 }, Fx = "fireball" },
			ult = { Name = "メテオ・インフェルノ", Startup = 0.42, Active = 0.25, Recovery = 0.5, Damage = 26, Base = 62, Growth = 118, Angle = 72, Hit = { X = 1, Y = 1, R = 9 }, Heavy = true, Fx = "ultFlame" },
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
			side = { Name = "はんぱつブラスト", Startup = 0.24, Active = 0.1, Recovery = 0.36, Damage = 14, Base = 40, Growth = 100, Angle = 20, Hit = { X = 4.2, Y = 0.5, R = 3.2 }, Heavy = true, Fx = "repel" },
			up = { Name = "マグネアッパー", Startup = 0.1, Active = 0.12, Recovery = 0.26, Damage = 10, Base = 32, Growth = 75, Angle = 88, Hit = { X = 1.2, Y = 3, R = 2.8 }, Fx = "punchUp" },
			-- 引きよせ：じぶんの 前（PullTo）で とまるように 引っぱる
			special = { Name = "マグネプル", Startup = 0.16, Active = 0.16, Recovery = 0.26, Damage = 3, Base = 46, Growth = 0, Angle = 170, Hit = { X = 9, Y = 0.5, R = 4.2 }, PullTo = 3, Fx = "pull" },
			ult = { Name = "グラビティ・クラッシュ", Startup = 0.45, Active = 0.25, Recovery = 0.5, Damage = 25, Base = 64, Growth = 115, Angle = 45, Hit = { X = 2, Y = 1, R = 10 }, Heavy = true, Fx = "ultMagnet" },
			recover = { Name = "マグネリフト", Startup = 0.06, Active = 0.25, Recovery = 0.42, Damage = 6, Base = 28, Growth = 40, Angle = 85, Hit = { X = 0.5, Y = 1.2, R = 3 }, SelfVel = { X = 6, Y = 82 }, Fx = "repel" },
		},
	},
}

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

-- わざ全体の 長さ
function JobConfig.total(m: Move): number
	return m.Startup + m.Active + m.Recovery
end

return JobConfig
