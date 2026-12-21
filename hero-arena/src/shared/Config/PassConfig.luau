--!strict
-- ゲームパス（Robux）：見た目だけ。つよさ・コイン・ガチャの 確率は 売らない
local PassConfig = {}

export type Pass = { Key: string, Id: number, Name: string, Price: number, Icon: string, Auras: { string }, Numbers: { string }?, Vip: boolean? }

PassConfig.List = {
	{ Key = "vip", Id = 2129559614, Name = "VIP", Price = 199, Icon = "rbxassetid://77501337481938", Auras = { "gold" }, Numbers = { "gold" }, Vip = true },
	{ Key = "auras", Id = 2130473790, Name = "Aura Pack", Price = 99, Icon = "rbxassetid://129273751001156", Auras = { "neon", "sakura" } },
} :: { Pass }

function PassConfig.get(key: any): Pass?
	for _, p in PassConfig.List do
		if p.Key == key then
			return p
		end
	end
	return nil
end

function PassConfig.byId(id: any): Pass?
	for _, p in PassConfig.List do
		if p.Id == id then
			return p
		end
	end
	return nil
end

-- その オーラを くれる パス
function PassConfig.forAura(auraId: string): Pass?
	for _, p in PassConfig.List do
		if table.find(p.Auras, auraId) then
			return p
		end
	end
	return nil
end

return PassConfig
