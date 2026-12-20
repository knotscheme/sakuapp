--!strict
-- 魔法アイテムの3Dモデル（tools/make_wands.py で生成 → Model としてアップロード）
-- パーツ名が色キー。サーバーが読み込んで色を塗り、ReplicatedStorage.WandModels に置く。
local Wands = {}

Wands.AssetId = {
	heart_wand = 122689395349553,
	bubble_rod = 95385505791117,
	candy_burst = 86972785127235,
	star_rod = 75323340335491,
	moon_bow = 134960065963888,
	dream_bell = 118684083295646,
	rainbow_prism = 123036632774445,
	unicorn_scepter = 122532559774598,
}

local function c(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

Wands.Palette = {
	pink = c(255, 110, 160),
	pinkbow = c(255, 140, 180),
	pinkheart = c(255, 90, 140),
	white = c(250, 248, 252),
	gold = c(255, 200, 60),
	mint = c(120, 222, 180),
	aqua = c(80, 210, 225),
	yellow = c(255, 222, 60),
	bubble = c(200, 240, 255),
	lavender = c(180, 145, 240),
	silver = c(220, 225, 235),
	rb_red = c(255, 105, 120),
	rb_orange = c(255, 170, 85),
	rb_yellow = c(255, 230, 95),
	rb_green = c(135, 225, 135),
	rb_blue = c(115, 175, 255),
	rb_purple = c(190, 135, 255),
}

Wands.FOLDER = "WandModels"
Wands.OutlineColor = c(70, 30, 90)

return Wands
