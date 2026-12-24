--!strict
-- ステージの 仕掛け：床が うっすら 光って 予告 → うごく。数字は ここだけ
--  Shape … floor 床の ひろい 帯、rise 地面から 柱、col 空から おちる、run 横から 走って くる
--  R … 横の 半径、H … 高さ、N … 数、T … 当たりが のこる 秒、El … 当たった ときの エフェクトの タイプ
local HazardConfig = {}

HazardConfig.First = 14 -- 試合が はじまって から 1回目まで（秒）
HazardConfig.Every = { 15, 20 } -- つぎまで
HazardConfig.Warn = 1.5 -- 予告の 長さ
HazardConfig.Clear = 3.5 -- 終わりぎわは 出さない
HazardConfig.BotSense = 0.65 -- NPC が 気づいて よける わりあい

HazardConfig.List = {
	lab = { Name = "電気の床", Shape = "floor", El = "volt", Color = "7fe9ff", N = 1, R = 11, H = 3.4, T = 0.8, Damage = 9, Base = 48, Growth = 38, Angle = 82 },
	roof = { Name = "落ちてくる看板", Shape = "col", El = "volt", Color = "ff5fd0", N = 2, R = 2.7, H = 26, T = 0.12, Damage = 11, Base = 44, Growth = 50, Angle = 62 },
	mine = { Name = "水晶のとげ", Shape = "rise", El = "galaxy", Color = "b46bff", N = 3, R = 2.5, H = 5.4, T = 0.4, Damage = 10, Base = 46, Growth = 48, Angle = 78 },
	beast = { Name = "狼の群れ", Shape = "run", El = "beast", Color = "6fd8ff", N = 3, R = 1.9, H = 3.2, Speed = 42, Gap = 7, Damage = 8, Base = 40, Growth = 46, Angle = 48 },
	flame = { Name = "火柱", Shape = "rise", El = "flame", Color = "ff7a2a", N = 3, R = 2.3, H = 11, T = 0.4, Damage = 10, Base = 46, Growth = 48, Angle = 84 },
	magnet = { Name = "プレス機", Shape = "col", El = "magnet", Color = "ffc21a", N = 2, R = 3.1, H = 26, T = 0.2, Damage = 13, Base = 42, Growth = 52, Angle = 40 },
	plant = { Name = "巨大いばら", Shape = "rise", El = "plant", Color = "8cff5a", N = 3, R = 1.9, H = 6, T = 0.5, Damage = 9, Base = 45, Growth = 46, Angle = 76 },
	rock = { Name = "転がる大岩", Shape = "run", El = "rock", Color = "ffb060", N = 1, R = 2.9, H = 5.8, Speed = 29, Damage = 12, Base = 52, Growth = 54, Angle = 42 },
	ice = { Name = "つらら", Shape = "col", El = "ice", Color = "9fe6ff", N = 4, R = 1.5, H = 26, T = 0.1, Damage = 8, Base = 40, Growth = 44, Angle = 58 },
	volt = { Name = "落雷", Shape = "col", El = "volt", Color = "ffe95a", N = 3, R = 2.0, H = 30, T = 0.12, Damage = 10, Base = 46, Growth = 48, Angle = 74 },
	slime = { Name = "スライムの噴水", Shape = "rise", El = "slime", Color = "7dff4a", N = 2, R = 2.7, H = 10, T = 0.6, Damage = 7, Base = 62, Growth = 34, Angle = 88 },
	wind = { Name = "竜巻", Shape = "run", El = "wind", Color = "a8ffe0", N = 1, R = 2.6, H = 11, Speed = 17, Damage = 7, Base = 62, Growth = 34, Angle = 84 },
	galaxy = { Name = "いん石", Shape = "col", El = "galaxy", Color = "ff9a5a", N = 3, R = 2.7, H = 26, T = 0.12, Damage = 11, Base = 44, Growth = 50, Angle = 60 },
	shadow = { Name = "大手裏剣", Shape = "run", El = "shadow", Color = "c07aff", N = 1, R = 2.3, H = 4.6, Speed = 46, Damage = 10, Base = 46, Growth = 50, Angle = 46 },
	chrono = { Name = "転がる歯車", Shape = "run", El = "chrono", Color = "ffd070", N = 1, R = 2.9, H = 5.8, Speed = 27, Damage = 11, Base = 50, Growth = 52, Angle = 46 },
	melody = { Name = "重低音スピーカー", Shape = "col", El = "melody", Color = "54e0f0", N = 2, R = 3.6, H = 26, T = 0.3, Damage = 11, Base = 44, Growth = 48, Angle = 74 },
	papillon = { Name = "りんぷんの雨", Shape = "col", El = "papillon", Color = "b48cff", N = 3, R = 3, H = 26, T = 0.45, Damage = 8, Base = 38, Growth = 42, Angle = 70 },
	mirror = { Name = "落ちる鏡", Shape = "col", El = "mirror", Color = "bfe6ff", N = 2, R = 3.4, H = 26, T = 0.24, Damage = 12, Base = 46, Growth = 50, Angle = 70 },
	oni = { Name = "鬼の金棒", Shape = "col", El = "oni", Color = "ff5040", N = 1, R = 4.6, H = 26, T = 0.18, Damage = 15, Base = 52, Growth = 56, Angle = 66 },
	moon = { Name = "月の光", Shape = "rise", El = "shadow", Color = "ffe9a0", N = 3, R = 2.2, H = 18, T = 0.5, Damage = 9, Base = 46, Growth = 46, Angle = 86 },
	duck = { Name = "あばれ牛", Shape = "run", El = "rock", Color = "ffb84a", N = 1, R = 2.9, H = 4.2, Speed = 36, Damage = 12, Base = 54, Growth = 54, Angle = 46 },
	hive = { Name = "ハチの群れ", Shape = "run", El = "papillon", Color = "ffc040", N = 2, R = 2.4, H = 4.4, Speed = 34, Gap = 12, Damage = 9, Base = 46, Growth = 46, Angle = 52 },
	cathedral = { Name = "落ちるステンドグラス", Shape = "col", El = "mirror", Color = "8fdcff", N = 2, R = 3.2, H = 26, T = 0.2, Damage = 11, Base = 46, Growth = 50, Angle = 68 },
	moonlive = { Name = "流れ星", Shape = "col", El = "galaxy", Color = "ffe08a", N = 4, R = 1.9, H = 26, T = 0.12, Damage = 9, Base = 42, Growth = 46, Angle = 62 },
	onigiri = { Name = "熱い鉄板", Shape = "floor", El = "flame", Color = "ff5a2a", N = 1, R = 13, H = 3.2, T = 1, Damage = 9, Base = 48, Growth = 38, Angle = 84 },
} :: { [string]: any }

function HazardConfig.get(stageId: any): any
	return HazardConfig.List[stageId]
end

-- 走って くる ものの、はしから d だけ 外での 高さ（下から とび出て、下へ とびおりる）
function HazardConfig.hop(x: number, half: number): number
	local d = math.max(0, math.abs(x) - half + 1)
	return -0.09 * d * d
end
HazardConfig.Out = 16 -- 走りだす 場所（はしから 外へ）

-- 走る ものの 中心から 見た 横の いち（t … 走りだして からの 秒、i … 何番目）
function HazardConfig.runX(c: any, half: number, dir: number, t: number, i: number): number
	return dir * (-(half + HazardConfig.Out) + c.Speed * t - (i - 1) * (c.Gap or 0))
end
function HazardConfig.runTime(c: any, half: number): number
	return (2 * (half + HazardConfig.Out) + (c.N - 1) * (c.Gap or 0)) / c.Speed
end

return HazardConfig
