--!strict
-- ペット：見た目だけの なかま（強さは かわらない）。1匹だけ ついて くる
--  * 手に入れかた：start … さいしょから／coins … コインで むかえる／egg … たまごから
local CollectionService = game:GetService("CollectionService")

local PetConfig = {}

export type Pet = { Id: string, Name: string, Desc: string, How: string, Price: number?, Color: Color3 }

PetConfig.TAG = "HA_Pet"
PetConfig.First = "slime"
PetConfig.List = {
	{ Id = "slime", Name = "ミニスライム", Desc = "研究所で生まれた最初の仲間。ぷるぷるはねてついてくる", How = "start", Color = Color3.fromRGB(120, 235, 80) },
	{ Id = "wolf", Name = "子オオカミ", Desc = "走るのが大好き。奥義を使うと遠ぼえで応援する", How = "coins", Price = 3000, Color = Color3.fromRGB(130, 200, 255) },
	{ Id = "fire", Name = "ひのたま", Desc = "ふわふわ浮かぶ小さな炎。うれしいと大きく燃える", How = "coins", Price = 5000, Color = Color3.fromRGB(255, 150, 60) },
	{ Id = "bee", Name = "こばち", Desc = "はちみつが大好物。勝つとくるくる飛び回る", How = "egg", Color = Color3.fromRGB(255, 205, 60) },
	{ Id = "rabbit", Name = "月うさぎ", Desc = "月の光を集めるうさぎ。ぴょんと高くはねる", How = "egg", Color = Color3.fromRGB(150, 160, 255) },
	{ Id = "dragon", Name = "ミニドラゴン", Desc = "いちばん珍しい仲間。小さなつばさで空を飛ぶ", How = "egg", Color = Color3.fromRGB(80, 215, 220) },
} :: { Pet }

local byId: { [string]: Pet } = {}
for _, p in PetConfig.List do
	byId[p.Id] = p
end

function PetConfig.get(id: any): Pet?
	return typeof(id) == "string" and byId[id] or nil
end

-- Own[Id] = true（もっている）、On = つれて いる ペット（"" は お留守番）
function PetConfig.defaultState(): any
	return { Own = { [PetConfig.First] = true }, On = PetConfig.First }
end

function PetConfig.migrate(raw: any): any
	local s = PetConfig.defaultState()
	if typeof(raw) ~= "table" then
		return s
	end
	if typeof(raw.Own) == "table" then
		for id, v in raw.Own do
			if v == true and byId[id] then
				s.Own[id] = true
			end
		end
	end
	if raw.On == "" or typeof(raw.On) == "string" and s.Own[raw.On] then
		s.On = raw.On
	end
	return s
end

-- つれて いく（"" で お留守番）
function PetConfig.equip(p: any, id: any): (boolean, string?)
	if id ~= "" and not (typeof(id) == "string" and p.Pets.Own[id]) then
		return false, "NOT_OWNED"
	end
	p.Pets.On = id
	return true
end

-- コインで むかえる。すぐ つれて いく
function PetConfig.buy(p: any, id: any): (boolean, string?)
	local d = PetConfig.get(id)
	if not d or d.How ~= "coins" or not d.Price then
		return false, "BAD_ITEM"
	elseif p.Pets.Own[d.Id] then
		return false, "OWNED"
	elseif p.Coins < d.Price then
		return false, "NO_COINS"
	end
	p.Coins -= d.Price
	p.Pets.Own[d.Id] = true
	p.Pets.On = d.Id
	return true
end

-- キャラに しるしを つける（見た目は みんなの 画面の PetFX が 出す）
function PetConfig.wear(char: Instance?, p: any)
	if not char or not p or not p.Pets then
		return
	end
	local on = p.Pets.On
	char:SetAttribute("HA_Pet", on ~= "" and on or nil)
	CollectionService:AddTag(char, PetConfig.TAG)
end

return PetConfig
