--!strict
-- Robux の ゲームパス（見た目だけ）。持っているかは サーバーで たしかめる。
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))

local PassService = {}
PassService.__index = PassService

-- deps: { net, owns = (plr, passId) -> boolean, onChange = (plr, owned) -> () }
function PassService.new(deps: any)
	local self = setmetatable({}, PassService)
	self.net = deps.net
	self.owns = deps.owns
	self.onChange = deps.onChange
	self.owned = {} :: { [any]: { [string]: boolean } }
	return self
end

function PassService:has(plr: any, name: string): boolean
	local o = self.owned[plr]
	return o ~= nil and o[name] == true
end

function PassService:_send(plr: any)
	if self.net then
		self.net:fire(plr, "PassState", { owned = self.owned[plr] or {}, ids = GameConfig.Passes })
	end
	if self.onChange then
		self.onChange(plr, self.owned[plr] or {})
	end
end

-- 入ったとき：ぜんぶ たしかめる
function PassService:check(plr: any)
	local o = {}
	for name, id in GameConfig.Passes do
		if id and id > 0 and self.owns then
			local ok, has = pcall(self.owns, plr, id)
			o[name] = ok and has == true
		end
	end
	self.owned[plr] = o
	self:_send(plr)
end

-- 買い物が おわった（Roblox の 通知から。id は こちらの 設定と くらべる）
function PassService:purchased(plr: any, passId: number, ok: boolean)
	if not ok then
		return
	end
	for name, id in GameConfig.Passes do
		if id == passId and id > 0 then
			-- 念のため もう一度 たしかめる
			local good = true
			if self.owns then
				local okc, has = pcall(self.owns, plr, id)
				good = okc and has == true
			end
			if good then
				self.owned[plr] = self.owned[plr] or {}
				self.owned[plr][name] = true
				self:_send(plr)
			end
		end
	end
end

function PassService:forget(plr: any)
	self.owned[plr] = nil
end

return PassService
