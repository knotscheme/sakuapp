--!strict
-- コインの増減。全操作は yield しない同期処理なので、チェックと更新の間に割り込まれない（原子的）。
-- 試合報酬は MatchId+UserId で一度きり（プロフィールの ClaimedMatches に記録して永続化）。
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local Validate = require(Shared:WaitForChild("Validate"))

local MAX_GRANT = 100000

local EconomyService = {}
EconomyService.__index = EconomyService

-- deps: { data = DataService, net = ServerNet }
function EconomyService.new(deps: any)
	local self = setmetatable({}, EconomyService)
	self.data = deps.data
	self.net = deps.net
	return self
end

function EconomyService:coins(plr: any): number
	local p = self.data:get(plr)
	return p and p.Coins or 0
end

function EconomyService:_changed(plr: any, reason: string)
	self.data:markDirty(plr)
	if self.net then
		self.net:fire(plr, "ProfileChanged", { Coins = self:coins(plr), reason = reason })
	end
end

-- 支払い。成功: true / 失敗: false, "INSUFFICIENT_FUNDS" など（失敗時は何も変わらない）
function EconomyService:spend(plr: any, amount: any, reason: string): (boolean, string?)
	if not Validate.amount(amount, MAX_GRANT) then
		return false, "BAD_AMOUNT"
	end
	local p = self.data:get(plr)
	if not p then
		return false, "NO_PROFILE"
	end
	if p.Coins < amount then
		return false, "INSUFFICIENT_FUNDS"
	end
	p.Coins -= amount
	self:_changed(plr, reason)
	return true
end

function EconomyService:grant(plr: any, amount: any, reason: string): (boolean, string?)
	if not Validate.amount(amount, MAX_GRANT) then
		return false, "BAD_AMOUNT"
	end
	local p = self.data:get(plr)
	if not p then
		return false, "NO_PROFILE"
	end
	p.Coins += amount
	self:_changed(plr, reason)
	return true
end

function EconomyService:hasClaimed(plr: any, matchId: string): boolean
	local p = self.data:get(plr)
	if not p then
		return false
	end
	return table.find(p.ClaimedMatches, matchId) ~= nil
end

-- 試合報酬（冪等）。同じ matchId で何度呼ばれても1回分だけ。
-- onClaim は初回だけ呼ばれる（戦績の加算など、報酬と同じく一度きりにしたい処理）
function EconomyService:grantMatchReward(plr: any, matchId: any, amount: any, onClaim: ((any) -> ())?): (boolean, string?)
	if not Validate.string(matchId, 64) then
		return false, "BAD_MATCH"
	end
	if not Validate.int(amount, 0, MAX_GRANT) then
		return false, "BAD_AMOUNT"
	end
	local p = self.data:get(plr)
	if not p then
		return false, "NO_PROFILE"
	end
	if table.find(p.ClaimedMatches, matchId) then
		return false, "ALREADY_CLAIMED"
	end
	table.insert(p.ClaimedMatches, matchId)
	while #p.ClaimedMatches > GameConfig.Data.ClaimedMatchesKeep do
		table.remove(p.ClaimedMatches, 1)
	end
	p.Coins += amount
	if onClaim then
		onClaim(p)
	end
	self:_changed(plr, "match")
	return true
end

return EconomyService
