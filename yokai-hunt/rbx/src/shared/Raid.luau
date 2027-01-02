--!strict
-- 催しの討伐（レイド）の決まり。催しごとに、ここと、旗・絵を入れ替える
local Stage = require(script.Parent:WaitForChild("Stage")) :: any
local Raid = {
	id = "shishi",
	name = "正月の討伐",
	boss = "大獅子",
	from = 1798297200, -- 二〇二六年十二月二十七日 零時（日本）
	to = 1799679600, -- 二〇二七年一月十二日 零時（日本）
	eve = 14 * 86400, -- 始まる何秒前から、祭り場を飾るか
	live = true, -- 討伐の場ができているか。false の間は、門の前で日取りだけを知らせる
	skin = "shogatsu", -- もらえる装い（shared/Outfit）。模型ができたら、展示台に立つ
	party = 8, -- 一緒に行ける人数
	blade = "hatsuhi", -- もらえる刀（shared/Swords）
	after = 1, -- この章を終えた人だけが、討伐へ出られる
	-- 替えるのに要る刀：手に入れたうえで、ここまで鍛えてあること
	need = { { "yakusoku", "約束", 5 }, { "hyoka", "氷華", 5 } } :: { any },
	-- 替えるのに要る獅子の品（刀はなくならない）。並で二十回、鬼で十四回、地獄で十回ほど
	cost = { kinba = 40, karakusa = 60, hatsuhi = 20 } :: { [string]: number },
}
-- 討伐へ出られる人か。cleared: 属性 "Cleared"。画面でも、送り出すサーバーでも、同じこれで決める
function Raid.may(cleared: any): boolean return table.find(string.split(tostring(cleared or ""), ","), Stage.ids[Raid.after]) ~= nil end
-- 刀の条件。gear: 刀の名 → 鍛えた段。全部満たしたか と、一つずつの { 名, 要る段, いまの段（無ければ nil）, 済 }
function Raid.check(gear: any): (boolean, { any })
	local all, l = true, {}
	for _, q in Raid.need do
		local lv = type(gear) == "table" and tonumber(gear[q[1]]) or nil
		local ok = lv ~= nil and lv >= q[3]
		all = all and ok
		table.insert(l, { q[2], q[3], lv, ok })
	end
	return all, l
end
-- 飾りを出す間か
function Raid.dressed(now: number): boolean return now >= Raid.from - Raid.eve and now < Raid.to end
function Raid.open(now: number): boolean return Raid.live and now >= Raid.from and now < Raid.to end
-- あと何日（始まる前だけ）
function Raid.days(now: number): number return math.max(0, math.ceil((Raid.from - now) / 86400)) end
return Raid
