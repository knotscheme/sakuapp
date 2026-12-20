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
}

StageConfig.List = {
	{
		Id = "sky",
		Name = "天空の闘技場",
		Main = { W = 62, H = 6 },
		Soft = { { X = -19, Y = 12, W = 16 }, { X = 19, Y = 12, W = 16 }, { X = 0, Y = 24, W = 14 } },
		Blast = { X = 88, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-21, 18), Vector2.new(21, 18), Vector2.new(-8, 8), Vector2.new(8, 8) },
		Theme = "sky",
	},
	{
		Id = "castle",
		Name = "剣の国の城",
		Main = { W = 72, H = 8 },
		Soft = { { X = -25, Y = 11, W = 14 }, { X = 25, Y = 11, W = 14 } },
		Blast = { X = 95, Top = 95, Bottom = -45 },
		Spawns = { Vector2.new(-25, 17), Vector2.new(25, 17), Vector2.new(-9, 8), Vector2.new(9, 8) },
		Theme = "castle",
	},
}

-- ロビー（れんしゅう場）
StageConfig.Lobby = {
	Id = "lobby",
	Name = "れんしゅう場",
	Main = { W = 90, H = 6 },
	Soft = { { X = -26, Y = 12, W = 18 }, { X = 26, Y = 12, W = 18 } },
	Blast = { X = 110, Top = 100, Bottom = -45 },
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
