--!strict
-- 花の着物の女の子：歩く道と、くれる物。十五分に一度、拾った物を一つくれる
local G = {}
G.wait = 15 * 60
-- 立つ所, 見る方, 休む秒（m）
G.beat = { { -1.5, 6.6, 0, 2, 6 }, { 1.7, 2.2, 5, 0.6, 5 }, { 1.3, -3.4, 0, -10, 4 }, { -1.7, -6.0, -6, -6.2, 6 }, { -1.2, -10.6, 0, -16, 5 }, { 1.4, -6.4, 5, -5.2, 4 }, { -1.3, 0.4, 0, 6, 4 } } :: { { number } }
-- 章ごとの、里のまわりで拾える物。行ける章のぶんだけ混ざる
G.goods = { { "kami", "tsume", "hone", "abura", "ke" }, { "ware", "fusa", "kuroba", "sarashi", "kana" }, { "sara", "kora", "doro", "wara", "ami" }, { "kire", "ito", "te", "kuri", "tsuchi" }, { "aka", "takeb", "hizara", "gen", "ya" } } :: { { string } }
-- 何をくれるか。done: 終えた章の数
function G.pick(rng: Random, done: number): (string, number)
	local r = rng:NextNumber()
	if r < 0.08 then return "tama", 5 end -- 大当たり
	if r < 0.25 then return "tama", 2 end
	local l = G.goods[rng:NextInteger(1, math.clamp(done + 1, 1, #G.goods))]
	return l[rng:NextInteger(1, #l)], rng:NextInteger(1, 3)
end
-- 道からの遠さ（m）
function G.far(x: number, y: number): number
	local best = 1e9
	for i, a in G.beat do
		local b = G.beat[i % #G.beat + 1]
		local dx, dy = b[1] - a[1], b[2] - a[2]
		local t = math.clamp(((x - a[1]) * dx + (y - a[2]) * dy) / math.max(1e-6, dx * dx + dy * dy), 0, 1)
		best = math.min(best, math.sqrt((a[1] + dx * t - x) ^ 2 + (a[2] + dy * t - y) ^ 2))
	end
	return best
end
return G
