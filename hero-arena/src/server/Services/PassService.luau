--!strict
-- ゲームパス（Robux）：もっているかを しらべて、見た目（オーラ・VIPマーク）を わたす
-- 売るのは 見た目だけ。つよさ・コイン・ガチャの 確率には さわらない
local MarketplaceService = game:GetService("MarketplaceService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local PassConfig = require(Shared:WaitForChild("Config"):WaitForChild("PassConfig"))

local PassService = {}
PassService.__index = PassService

function PassService.new(deps: any)
	local self = setmetatable({}, PassService)
	self.data = deps.data
	self.onGrant = deps.onGrant
	self.owned = {} :: { [any]: { [string]: boolean } }
	self.owns = deps.owns or function(userId: number, passId: number): boolean
		return MarketplaceService:UserOwnsGamePassAsync(userId, passId)
	end
	self.retryWait = deps.retryWait or 2
	return self
end

function PassService:has(plr: any, key: string): boolean
	local o = self.owned[plr]
	return o ~= nil and o[key] == true
end

-- パスの 中身を わたす（何回 よんでも 同じ）
function PassService:grant(plr: any, pass: any): boolean
	local p = self.data:get(plr)
	if not p then
		return false
	end
	self.owned[plr] = self.owned[plr] or {}
	local first = not self.owned[plr][pass.Key]
	self.owned[plr][pass.Key] = true
	if typeof(plr) == "Instance" then
		plr:SetAttribute("Pass_" .. pass.Key, true)
	end
	local newAura = nil
	for _, a in pass.Auras do
		if not p.OwnedAuras[a] then
			p.OwnedAuras[a] = true
			newAura = newAura or a
		end
	end
	p.OwnedNumbers = p.OwnedNumbers or { classic = true }
	local newNum = false
	for _, n in pass.Numbers or {} do
		if not p.OwnedNumbers[n] then
			p.OwnedNumbers[n] = true
			newNum = true
		end
	end
	if newAura or newNum then
		self.data:markDirty(plr)
	end
	if self.onGrant then
		self.onGrant(plr, pass, newAura, first)
	end
	return true
end

-- 入ったときに しらべる（失敗したら 少し まって やりなおす）
function PassService:check(plr: any)
	for _, pass in PassConfig.List do
		for try = 1, 3 do
			local ok, has = pcall(self.owns, plr.UserId, pass.Id)
			if ok then
				if has then
					self:grant(plr, pass)
				end
				break
			end
			task.wait(self.retryWait * try)
		end
	end
end

function PassService:remove(plr: any)
	self.owned[plr] = nil
end

function PassService:bind()
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, id, bought)
		if not bought then
			return
		end
		local pass = PassConfig.byId(id)
		if pass then
			self:grant(plr, pass)
		end
	end)
end

return PassService
