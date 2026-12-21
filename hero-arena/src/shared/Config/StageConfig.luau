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
	Keep: { { X0: number, X1: number, Top: number } }?,
	Dummies: { number }?,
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
		{ X0 = 50.5, X1 = 63.5, Top = 22 }, -- スライム・ラッシュの 扉
	},
	Blast = { X = 165, Top = 100, Bottom = -45 },
	Gates = { -90, -72, 72, 90 },
	RaidGate = 40, -- 日替わりレイドの 大きな ゲート
	StoryGate = -40, -- ストーリーの 扉
	FarmGate = 57, -- スライム・ラッシュ（コインかせぎ）の 扉
	Dummies = { -22, 22 }, -- 練習人形
	Spawns = { Vector2.new(-6, 6), Vector2.new(6, 6), Vector2.new(-14, 6), Vector2.new(14, 6) },
	Theme = "lobby",
}

StageConfig.LobbyCenter = Vector3.new(0, 60, 0)

-- しあい会場 i の 中心（ロビーと かさならない よう 横に ならべる）
function StageConfig.arenaCenter(i: number): Vector3
	return Vector3.new(600 * i, 60, 0)
end

local byId: { [string]: Stage } = {}
for _, s in StageConfig.List do
	byId[s.Id] = s :: any
end
byId.lobby = StageConfig.Lobby :: any

function StageConfig.get(id: string): Stage?
	return byId[id]
end

return StageConfig
