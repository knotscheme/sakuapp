--!strict
-- 催しの討伐（レイド）の決まり。催しごとに、ここと、旗・絵を入れ替える
local Raid = {
	id = "shishi",
	name = "正月の討伐",
	boss = "大獅子",
	from = 1798642800, -- 二〇二六年十二月三十一日 零時（日本）
	to = 1799679600, -- 二〇二七年一月十二日 零時（日本）
	eve = 14 * 86400, -- 始まる何秒前から、祭り場を飾るか
	live = false, -- 討伐の場ができているか。できるまでは、門の前で日取りだけを知らせる
	skin = "shogatsu", -- もらえる装い（shared/Outfit）。模型ができたら、展示台に立つ
	blade = "hatsuhi", -- もらえる刀（shared/Swords）
}
-- 飾りを出す間か
function Raid.dressed(now: number): boolean return now >= Raid.from - Raid.eve and now < Raid.to end
function Raid.open(now: number): boolean return Raid.live and now >= Raid.from and now < Raid.to end
-- あと何日（始まる前だけ）
function Raid.days(now: number): number return math.max(0, math.ceil((Raid.from - now) / 86400)) end
return Raid
