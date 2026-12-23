--!strict
-- 進化アバター（ダイヤで 買う 見た目）。強さは おなじ。モデル（EvoSets）が できた タイプだけ お店に ならぶ
local EvoConfig = {}

export type Evo = { Id: string, Name: string, Price: number, Desc: string, Color: Color3 }

EvoConfig.List = {
	{ Id = "beast", Name = "白銀の獣王", Price = 300, Desc = "白銀の装甲と金のたてがみ。奥義で巨大な銀の狼が現れる", Color = Color3.fromRGB(196, 218, 255) },
	{ Id = "flame", Name = "蒼炎の魔人", Price = 300, Desc = "黒い鎧の割れ目から青い炎。奥義で青い太陽を落とす", Color = Color3.fromRGB(70, 180, 255) },
	{ Id = "shadow", Name = "深紅の死神", Price = 400, Desc = "赤い目だけが光る黒衣の死神。大鎌で切りさく", Color = Color3.fromRGB(255, 60, 74) },
} :: { Evo }

function EvoConfig.get(id: any): Evo?
	for _, e in EvoConfig.List do
		if e.Id == id then
			return e
		end
	end
	return nil
end

-- 買う（p＝プロフィール）。まだ 仲間に していない タイプも 買える
function EvoConfig.buy(p: any, id: any): (boolean, string?)
	local e = EvoConfig.get(id)
	if not e then
		return false, "BAD_ITEM"
	elseif p.OwnedEvo[e.Id] then
		return false, "OWNED"
	elseif p.Diamonds < e.Price then
		return false, "NO_DIAMONDS"
	end
	p.Diamonds -= e.Price
	p.OwnedEvo[e.Id] = true
	p.EvoOn[e.Id] = true
	return true, nil
end

return EvoConfig
