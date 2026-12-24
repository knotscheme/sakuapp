--!strict
-- はじめての 人だけの お店：ひよこさんを 10 Robux で（はじめて 遊んだ ときから 3日・1人 1回）。見た目だけ
local OfferConfig = {}

OfferConfig.Id = 3751130363 -- 開発者プロダクトの 番号。0 に すると どこにも 出ない
OfferConfig.Skin = "duck"
OfferConfig.Price = 10 -- 見せる ため だけ（ほんとうの 値段は Roblox の 商品 ページ）
OfferConfig.Time = 3 * 86400
OfferConfig.Back = 10 -- もう もっている ときに 買った 人へ、かわりの ダイヤ

OfferConfig.News = 2 -- 大きな お知らせの 番号（あたらしく したら 1つ ふやす）
OfferConfig.NewSkins = { "bee", "diva", "glass" } -- 絵の 並び（EvoConfig.Skins）

-- まえから いる 人は -1（たいしょうがい）、0＝これから はじまる
function OfferConfig.migrate(raw: any, old: boolean): any
	local at = typeof(raw) == "table" and raw.At
	local news = typeof(raw) == "table" and typeof(raw.News) == "number" and raw.News == raw.News and math.clamp(math.floor(raw.News), 0, 999) or old and 0 or OfferConfig.News -- はじめての 人には 出さない
	if typeof(at) ~= "number" or at ~= at then
		return { At = old and -1 or 0, Seen = false, News = news }
	end
	return { At = math.floor(math.clamp(at, -1, 1e11)), Seen = raw.Seen == true, News = news }
end

-- のこりの 秒。0＝買えない（時間切れ・もっている・まえから いる 人）
function OfferConfig.left(p: any, now: number): number
	local o = p and p.Offer
	if OfferConfig.Id == 0 or typeof(o) ~= "table" or (o.At or -1) <= 0 or (p.Skins or {})[OfferConfig.Skin] then
		return 0
	end
	return math.clamp(math.floor(o.At + OfferConfig.Time - now), 0, OfferConfig.Time)
end

function OfferConfig.clock(sec: number): string
	return string.format("%02d:%02d:%02d", sec // 3600, sec // 60 % 60, sec % 60)
end

return OfferConfig
