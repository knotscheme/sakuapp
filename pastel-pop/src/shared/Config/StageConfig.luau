--!strict
-- ステージ定義。ArenaService が見た目をプロシージャル生成する。
export type StageDef = {
	StageId: string,
	Name: string,
	Emoji: string,
	Floor: Color3,
	Wall: Color3,
	Accent: { Color3 },
	Sky: Color3,
}

local function c(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local list: { StageDef } = {
	{
		StageId = "castle", Name = "ほしぞらのお城", Emoji = "🏰",
		Floor = c(255, 224, 232), Wall = c(255, 246, 236),
		Accent = { c(255, 130, 160), c(255, 255, 255), c(150, 220, 170), c(255, 200, 120) },
		Sky = c(255, 228, 240),
	},
	{
		StageId = "park", Name = "ゆめいろゆうえんち", Emoji = "🎠",
		Floor = c(206, 246, 226), Wall = c(236, 250, 255),
		Accent = { c(140, 200, 255), c(255, 180, 210), c(255, 236, 140), c(190, 160, 255) },
		Sky = c(220, 240, 255),
	},
	{
		StageId = "candy", Name = "おかしの魔法の国", Emoji = "🍭",
		Floor = c(232, 220, 255), Wall = c(255, 240, 250),
		Accent = { c(255, 120, 190), c(120, 220, 230), c(255, 230, 110), c(170, 255, 170) },
		Sky = c(240, 225, 255),
	},
}

local byId: { [string]: StageDef } = {}
for _, s in list do
	byId[s.StageId] = s
end

return {
	List = list,
	ById = byId,
}
