--!strict
-- きせかえ（見た目だけ。強さは かわらない）。コインで買う／レベルで もらえる。ガチャとは べつ。
local CostumeConfig = {}

CostumeConfig.Slots = { "Head", "Back", "Float" }
CostumeConfig.SlotName = { Head = "あたま", Back = "せなか", Float = "うかぶ" }

CostumeConfig.List = {
	{ Id = "ribbon", Name = "おおきなリボン", Slot = "Head", Price = 200, ReqLevel = 1, Icon = "🎀" },
	{ Id = "cat_ears", Name = "ねこみみ", Slot = "Head", Price = 300, ReqLevel = 1, Icon = "🐱" },
	{ Id = "bunny_ears", Name = "うさみみ", Slot = "Head", Price = 300, ReqLevel = 1, Icon = "🐰" },
	{ Id = "tiara", Name = "きらきらティアラ", Slot = "Head", Price = 500, ReqLevel = 5, Icon = "👑" },
	{ Id = "star_pack", Name = "おほしさまリュック", Slot = "Back", Price = 400, ReqLevel = 1, Icon = "⭐" },
	{ Id = "angel_wings", Name = "てんしのはね", Slot = "Back", Price = 800, ReqLevel = 1, Icon = "🪽" },
	{ Id = "fairy_wings", Name = "ようせいのはね", Slot = "Back", Price = 1000, ReqLevel = 3, Icon = "🧚" },
	{ Id = "halo", Name = "てんしのわっか", Slot = "Float", Price = 0, ReqLevel = 10, Icon = "😇" },
	-- 季節げんてい（その季節の あいだだけ 買える。買ったら ずっと つかえる）
	{ Id = "snow_beanie", Name = "ゆきのニットぼう", Slot = "Head", Price = 300, ReqLevel = 1, Icon = "❄️", Season = "winter" },
}

local byId: { [string]: any } = {}
for _, c in CostumeConfig.List do
	byId[c.Id] = c
end
function CostumeConfig.get(id: any): any?
	if typeof(id) ~= "string" then
		return nil
	end
	return byId[id]
end

return CostumeConfig
