--!strict
-- 画像の ID（art/ の PNG を アップロードしたもの）
local function id(n: number): string
	return "rbxassetid://" .. tostring(n)
end

local Art = {
	Bg = {
		lab = id(115795486263321),
		roof = id(82055130867860),
		mine = id(132859025119491),
	},
	Banner = id(116538816389871),
	Type = {
		flame = id(70958568849148),
		beast = id(93952111299609),
		magnet = id(132046513017863),
		slime = id(108827526766220),
		volt = id(117607160680377),
		plant = id(90870035265452),
		ice = id(84726001594910),
		rock = id(86107550035137),
	},
	Icon = {
		attack = id(102971651399691),
		special = id(104233484642094),
		jump = id(76346084608214),
		coin = id(84693638599335),
		timer = id(140057945875875),
		crown = id(93677375261943),
		trophy = id(129242659649713),
		bot = id(73399888410393),
		burst = id(135302152862912),
		shield = id(98193160185244),
		gem = id(112125811777610),
		gear = id(100417028138223),
	},
}

return Art
