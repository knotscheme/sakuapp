--!strict
-- ステージ。いちは 「中心」からの ずれ（X 横, Y 上）。たたかうのは Z = 中心の Z の 平面だけ。
local StageConfig = {}

export type Plat = { X: number, Y: number, W: number }
export type Stage = {
	Id: string,
	Name: string,
	Main: { W: number, H: number },
	Soft: { Plat },
	Blast: { X: number, Top: number, Bottom: number },
	Spawns: { Vector2 },
	Theme: string,
	Gates: { number }?,
	RaidGate: number?,
	StoryGate: number?,
	FarmGate: number?,
	PracticeGate: number?,
	Keep: { { X0: number, X1: number, Top: number } }?,
	Dummies: { number }?,
	Job: string?,
}

StageConfig.List = {
	{
		Id = "lab",
		Name = "ミュータジェン研究所",
		Main = { W = 64, H = 6 },
		Soft = { { X = -20, Y = 12, W = 16 }, { X = 20, Y = 12, W = 16 }, { X = 0, Y = 24, W = 14 } },
		Blast = { X = 88, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-21, 18), Vector2.new(21, 18), Vector2.new(-8, 8), Vector2.new(8, 8) },
		Theme = "lab",
	},
	{
		Id = "roof",
		Name = "ネオン街の屋上",
		Main = { W = 74, H = 8 },
		Soft = { { X = -25, Y = 11, W = 14 }, { X = 25, Y = 11, W = 14 } },
		Blast = { X = 95, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-25, 17), Vector2.new(25, 17), Vector2.new(-9, 8), Vector2.new(9, 8) },
		Theme = "roof",
	},
	{
		Id = "mine",
		Name = "クリスタル鉱山",
		Main = { W = 58, H = 6 },
		Soft = { { X = -24, Y = 13, W = 12 }, { X = 24, Y = 13, W = 12 }, { X = 0, Y = 20, W = 16 } },
		Blast = { X = 85, Top = 90, Bottom = -45 },
		Spawns = { Vector2.new(-24, 19), Vector2.new(24, 19), Vector2.new(-8, 8), Vector2.new(8, 8) },
		Theme = "mine",
	},
	-- タイプごとの 専用ステージ
	{
		Id = "beast",
		Name = "月夜の森",
		Main = { W = 62, H = 6 },
		Soft = { { X = -22, Y = 12, W = 15 }, { X = 22, Y = 12, W = 15 }, { X = 0, Y = 23, W = 12 } },
		Blast = { X = 87, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-22, 18), Vector2.new(22, 18), Vector2.new(-8, 8), Vector2.new(8, 8) },
		Theme = "beast",
		Job = "beast", -- この タイプの ホーム
	},
	{
		Id = "flame",
		Name = "溶岩の火山",
		Main = { W = 66, H = 6 },
		Soft = { { X = -24, Y = 10, W = 13 }, { X = 24, Y = 10, W = 13 }, { X = 0, Y = 18, W = 18 } },
		Blast = { X = 89, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-24, 16), Vector2.new(24, 16), Vector2.new(-8, 8), Vector2.new(8, 8) },
		Theme = "flame",
		Job = "flame", -- この タイプの ホーム
	},
	{
		Id = "magnet",
		Name = "鉄の工場",
		Main = { W = 70, H = 6 },
		Soft = { { X = -26, Y = 13, W = 14 }, { X = 0, Y = 13, W = 14 }, { X = 26, Y = 13, W = 14 } },
		Blast = { X = 91, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-26, 19), Vector2.new(26, 19), Vector2.new(-8, 8), Vector2.new(8, 8) },
		Theme = "magnet",
		Job = "magnet", -- この タイプの ホーム
	},
	{
		Id = "plant",
		Name = "巨大な植物園",
		Main = { W = 64, H = 6 },
		Soft = { { X = -21, Y = 11, W = 14 }, { X = 21, Y = 17, W = 14 }, { X = 0, Y = 25, W = 12 } },
		Blast = { X = 88, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-21, 17), Vector2.new(21, 23), Vector2.new(-8, 8), Vector2.new(8, 8) },
		Theme = "plant",
		Job = "plant", -- この タイプの ホーム
	},
	{
		Id = "papillon",
		Name = "夜光の温室",
		Main = { W = 66, H = 6 },
		Soft = { { X = -25, Y = 12, W = 14 }, { X = 25, Y = 12, W = 14 }, { X = -9, Y = 21, W = 12 }, { X = 9, Y = 21, W = 12 } },
		Blast = { X = 89, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-25, 18), Vector2.new(25, 18), Vector2.new(-8, 8), Vector2.new(8, 8) },
		Theme = "papillon",
		Job = "papillon", -- この タイプの ホーム
	},
	{
		Id = "rock",
		Name = "岩山の遺跡",
		Main = { W = 60, H = 8 },
		Soft = { { X = -22, Y = 14, W = 14 }, { X = 22, Y = 14, W = 14 } },
		Blast = { X = 86, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-22, 20), Vector2.new(22, 20), Vector2.new(-8, 8), Vector2.new(8, 8) },
		Theme = "rock",
		Job = "rock", -- この タイプの ホーム
	},
	{
		Id = "ice",
		Name = "氷の城",
		Main = { W = 72, H = 6 },
		Soft = { { X = -27, Y = 12, W = 12 }, { X = 27, Y = 12, W = 12 }, { X = -10, Y = 22, W = 12 }, { X = 10, Y = 22, W = 12 } },
		Blast = { X = 92, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-27, 18), Vector2.new(27, 18), Vector2.new(-8, 8), Vector2.new(8, 8) },
		Theme = "ice",
		Job = "ice", -- この タイプの ホーム
	},
	{
		Id = "mirror",
		Name = "鏡の迷宮",
		Main = { W = 68, H = 6 },
		Soft = { { X = -22, Y = 11, W = 15 }, { X = 22, Y = 11, W = 15 }, { X = 0, Y = 20, W = 14 } },
		Blast = { X = 90, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-22, 17), Vector2.new(22, 17), Vector2.new(-8, 8), Vector2.new(8, 8) },
		Theme = "mirror",
		Job = "mirror", -- この タイプの ホーム
	},
	{
		Id = "volt",
		Name = "雷の発電所",
		Main = { W = 64, H = 6 },
		Soft = { { X = 0, Y = 12, W = 20 }, { X = -24, Y = 21, W = 11 }, { X = 24, Y = 21, W = 11 } },
		Blast = { X = 88, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-24, 27), Vector2.new(24, 27), Vector2.new(-8, 8), Vector2.new(8, 8) },
		Theme = "volt",
		Job = "volt", -- この タイプの ホーム
	},
	{
		Id = "melody",
		Name = "ミュータント・ライブ会場",
		Main = { W = 70, H = 6 },
		Soft = { { X = -24, Y = 11, W = 16 }, { X = 24, Y = 11, W = 16 }, { X = 0, Y = 21, W = 18 } },
		Blast = { X = 91, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-24, 17), Vector2.new(24, 17), Vector2.new(-8, 8), Vector2.new(8, 8) },
		Theme = "melody",
		Job = "melody", -- この タイプの ホーム
	},
	{
		Id = "slime",
		Name = "ネバネバの下水道",
		Main = { W = 68, H = 6 },
		Soft = { { X = -25, Y = 11, W = 15 }, { X = 25, Y = 11, W = 15 }, { X = 0, Y = 11, W = 10 } },
		Blast = { X = 90, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-25, 17), Vector2.new(25, 17), Vector2.new(-8, 8), Vector2.new(8, 8) },
		Theme = "slime",
		Job = "slime", -- この タイプの ホーム
	},
	{
		Id = "wind",
		Name = "空に浮かぶ島",
		Main = { W = 56, H = 6 },
		Soft = { { X = -24, Y = 13, W = 13 }, { X = 24, Y = 13, W = 13 }, { X = 0, Y = 22, W = 14 } },
		Blast = { X = 84, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-24, 19), Vector2.new(24, 19), Vector2.new(-8, 8), Vector2.new(8, 8) },
		Theme = "wind",
		Job = "wind", -- この タイプの ホーム
	},
	{
		Id = "galaxy",
		Name = "宇宙ステーション",
		Main = { W = 66, H = 6 },
		Soft = { { X = -20, Y = 12, W = 12 }, { X = 20, Y = 12, W = 12 }, { X = -28, Y = 23, W = 10 }, { X = 28, Y = 23, W = 10 } },
		Blast = { X = 89, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-20, 18), Vector2.new(20, 18), Vector2.new(-8, 8), Vector2.new(8, 8) },
		Theme = "galaxy",
		Job = "galaxy", -- この タイプの ホーム
	},
	{
		Id = "shadow",
		Name = "夜の忍者屋敷",
		Main = { W = 70, H = 6 },
		Soft = { { X = -24, Y = 12, W = 18 }, { X = 24, Y = 12, W = 18 }, { X = 0, Y = 23, W = 14 } },
		Blast = { X = 91, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-24, 18), Vector2.new(24, 18), Vector2.new(-8, 8), Vector2.new(8, 8) },
		Theme = "shadow",
		Job = "shadow", -- この タイプの ホーム
	},
	{
		Id = "chrono",
		Name = "止まった時計塔",
		Main = { W = 66, H = 6 },
		Soft = { { X = -23, Y = 12, W = 14 }, { X = 23, Y = 12, W = 14 }, { X = 0, Y = 22, W = 15 } },
		Blast = { X = 89, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-23, 18), Vector2.new(23, 18), Vector2.new(-8, 8), Vector2.new(8, 8) },
		Theme = "chrono",
		Job = "chrono", -- この タイプの ホーム
	},
	{
		Id = "oni",
		Name = "赤い月の鬼ヶ山",
		Main = { W = 72, H = 6 },
		Soft = { { X = -25, Y = 11, W = 17 }, { X = 25, Y = 11, W = 17 } },
		Blast = { X = 92, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-25, 17), Vector2.new(25, 17), Vector2.new(-8, 8), Vector2.new(8, 8) },
		Theme = "oni",
		Job = "oni", -- この タイプの ホーム
	},
	-- 「月影の章」の 決戦の場（対戦でも えらべる）
	{
		Id = "moon",
		Name = "満月の天守",
		Main = { W = 68, H = 6 },
		Soft = { { X = -27, Y = 11, W = 14 }, { X = 27, Y = 11, W = 14 }, { X = -10, Y = 21, W = 12 }, { X = 10, Y = 21, W = 12 } },
		Blast = { X = 90, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-27, 17), Vector2.new(27, 17), Vector2.new(-9, 8), Vector2.new(9, 8) },
		Theme = "moon",
	},
	-- 着ぐるみの ステージ（だれでも えらべる）
	{
		Id = "duck",
		Name = "ひよこさん牧場",
		Main = { W = 66, H = 6 },
		Soft = { { X = -23, Y = 12, W = 14 }, { X = 23, Y = 12, W = 14 }, { X = 0, Y = 22, W = 16 } },
		Blast = { X = 89, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-23, 18), Vector2.new(23, 18), Vector2.new(-8, 8), Vector2.new(8, 8) },
		Theme = "duck",
	},
	{
		Id = "onigiri",
		Name = "おにぎりの台所",
		Main = { W = 70, H = 6 },
		Soft = { { X = -25, Y = 11, W = 15 }, { X = 25, Y = 11, W = 15 } },
		Blast = { X = 91, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-25, 17), Vector2.new(25, 17), Vector2.new(-9, 8), Vector2.new(9, 8) },
		Theme = "onigiri",
	},
	-- 新アバターの ステージ（だれでも えらべる）
	{
		Id = "hive",
		Name = "蜂の巣の王宮",
		Main = { W = 68, H = 6 },
		Soft = { { X = -24, Y = 11, W = 15 }, { X = 24, Y = 11, W = 15 }, { X = 0, Y = 21, W = 18 } },
		Blast = { X = 90, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-24, 17), Vector2.new(24, 17), Vector2.new(-9, 8), Vector2.new(9, 8) },
		Theme = "hive",
	},
	{
		Id = "cathedral",
		Name = "彩光の大聖堂",
		Main = { W = 72, H = 6 },
		Soft = { { X = -26, Y = 12, W = 16 }, { X = 26, Y = 12, W = 16 } },
		Blast = { X = 92, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-26, 18), Vector2.new(26, 18), Vector2.new(-9, 8), Vector2.new(9, 8) },
		Theme = "cathedral",
	},
	{
		Id = "moonlive",
		Name = "月夜のライブ会場",
		Main = { W = 70, H = 6 },
		Soft = { { X = -26, Y = 12, W = 13 }, { X = 26, Y = 12, W = 13 }, { X = -9, Y = 22, W = 12 }, { X = 9, Y = 22, W = 12 } },
		Blast = { X = 91, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-26, 18), Vector2.new(26, 18), Vector2.new(-9, 8), Vector2.new(9, 8) },
		Theme = "moonlive",
	},
}

-- ロビー（れんしゅう場）
StageConfig.Lobby = {
	Id = "lobby",
	Name = "研究所の訓練室",
	Main = { W = 200, H = 6 },
	-- 足場は ゲート・ポッドと 横から 見て かさならない 位置に（Keep を 参照）
	Soft = {
		{ X = -20, Y = 13, W = 12 },
		{ X = 0, Y = 29, W = 16 },
		{ X = 19, Y = 13, W = 12 },
	},
	-- 横から 見て あける 場所（X0..X1、高さ Top まで）
	Keep = {
		{ X0 = -97, X1 = -65, Top = 20 }, -- へやの ゲート
		{ X0 = 65, X1 = 97, Top = 20 },
		{ X0 = -8.5, X1 = 8.5, Top = 23 }, -- ガチャ ポッド
		{ X0 = 30, X1 = 50, Top = 31 }, -- レイド ゲート
		{ X0 = -47, X1 = -33, Top = 22 }, -- ストーリーの 扉
		{ X0 = -63, X1 = -49, Top = 24 }, -- 練習部屋の 扉
		{ X0 = 50.5, X1 = 63.5, Top = 22 }, -- スライム・ラッシュの 扉
	},
	Blast = { X = 165, Top = 100, Bottom = -45 },
	Gates = { -90, -72, 72, 90 },
	RaidGate = 40, -- 日替わりレイドの 大きな ゲート
	StoryGate = -40, -- ストーリーの 扉
	FarmGate = 57, -- スライム・ラッシュ（コインかせぎ）の 扉
	PracticeGate = -56, -- 練習部屋の 扉（ROOM 2 と ストーリーの あいだ）
	Dummies = { -22, 22 }, -- 練習人形
	Spawns = { Vector2.new(-6, 6), Vector2.new(6, 6), Vector2.new(-14, 6), Vector2.new(14, 6) },
	Theme = "lobby",
}

StageConfig.LobbyCenter = Vector3.new(0, 60, 0)

-- 練習部屋（ランダムの ステージ えらびには 出ない）
StageConfig.Practice = {
	Id = "practice",
	Name = "練習部屋",
	Main = { W = 130, H = 6 },
	Soft = { { X = -40, Y = 12, W = 16 }, { X = 40, Y = 12, W = 16 }, { X = 0, Y = 22, W = 16 } },
	Blast = { X = 125, Top = 100, Bottom = -45 },
	Spawns = { Vector2.new(-10, 6), Vector2.new(10, 6), Vector2.new(-32, 6), Vector2.new(32, 6) },
	Theme = "practice",
}
StageConfig.PracticeCenter = Vector3.new(-900, 60, 0)

-- スライム・ラッシュの 部屋（対戦の えらびには 出ない）
StageConfig.Rush = {
	Id = "rush",
	Name = "スライム研究室",
	Main = { W = 74, H = 8 },
	Soft = { { X = -25, Y = 11, W = 14 }, { X = 25, Y = 11, W = 14 } },
	Blast = { X = 95, Top = 95, Bottom = -45 },
	Spawns = { Vector2.new(-25, 17), Vector2.new(25, 17), Vector2.new(-9, 8), Vector2.new(9, 8) },
	Theme = "rush",
}

-- しあい会場 i の 中心（ロビーと かさならない よう 横に ならべる）
function StageConfig.arenaCenter(i: number): Vector3
	return Vector3.new(600 * i, 60, 0)
end

local byId: { [string]: Stage } = {}
for _, s in StageConfig.List do
	byId[s.Id] = s :: any
end
byId.lobby = StageConfig.Lobby :: any
byId.practice = StageConfig.Practice :: any
byId.rush = StageConfig.Rush :: any

function StageConfig.get(id: string): Stage?
	return byId[id]
end

return StageConfig
