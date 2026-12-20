--!strict
-- きせかえ：コインで買う／レベルで もらう／着る・はずす。ぜんぶサーバーで チェック。
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local CostumeConfig = require(Shared:WaitForChild("Config"):WaitForChild("CostumeConfig"))
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))

local CostumeService = {}
CostumeService.__index = CostumeService

-- deps: { data, economy, net, onChange = (plr, wearing) -> () }
function CostumeService.new(deps: any)
	local self = setmetatable({}, CostumeService)
	self.data = deps.data
	self.economy = deps.economy
	self.net = deps.net
	self.onChange = deps.onChange
	self.now = deps.now or os.time
	return self
end

function CostumeService:state(plr: any): any
	local p = self.data:get(plr)
	if not p then
		return nil
	end
	return { ok = true, OwnedCostumes = p.OwnedCostumes, Wearing = p.Wearing }
end

function CostumeService:_changed(plr: any, p: any)
	self.data:markDirty(plr)
	if self.onChange then
		self.onChange(plr, p.Wearing)
	end
end

-- 買う（レベルで もらえるものは 0コイン）。買ったら そのまま着る
function CostumeService:buy(plr: any, id: any): any
	local def = CostumeConfig.get(id)
	if not def then
		return { ok = false, err = "BAD_ITEM" }
	end
	local p = self.data:get(plr)
	if not p then
		return { ok = false, err = "NO_PROFILE" }
	end
	if p.OwnedCostumes[def.Id] then
		return { ok = false, err = "OWNED" }
	end
	if (p.Level or 1) < def.ReqLevel then
		return { ok = false, err = "LEVEL" }
	end
	if def.Season then
		local s = GameConfig.season(self.now())
		if not s or s.Id ~= def.Season then
			return { ok = false, err = "SEASON" }
		end
	end
	if def.Price > 0 then
		local ok, err = self.economy:spend(plr, def.Price, "costume")
		if not ok then
			return { ok = false, err = err }
		end
	end
	p.OwnedCostumes[def.Id] = true
	p.Wearing[def.Slot] = def.Id
	self:_changed(plr, p)
	return self:state(plr)
end

-- 着る（on=false で はずす）
function CostumeService:wear(plr: any, id: any, on: boolean): any
	local def = CostumeConfig.get(id)
	if not def then
		return { ok = false, err = "BAD_ITEM" }
	end
	local p = self.data:get(plr)
	if not p then
		return { ok = false, err = "NO_PROFILE" }
	end
	if not p.OwnedCostumes[def.Id] then
		return { ok = false, err = "NOT_OWNED" }
	end
	if on then
		p.Wearing[def.Slot] = def.Id
	elseif p.Wearing[def.Slot] == def.Id then
		p.Wearing[def.Slot] = nil
	end
	self:_changed(plr, p)
	return self:state(plr)
end

return CostumeService
