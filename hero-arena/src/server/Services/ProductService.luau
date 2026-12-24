--!strict
-- ダイヤの 購入（開発者プロダクト）
--  * わたす → 保存できた → はじめて PurchaseGranted。保存できない ときは Roblox が あとで もう一度 よぶ
--  * レシート番号を いっしょに 保存するので、2回 よばれても 1回しか わたさない
local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local DiamondConfig = require(Shared:WaitForChild("Config"):WaitForChild("DiamondConfig"))

local EvoConfig = require(Shared.Config:WaitForChild("EvoConfig"))
local OfferConfig = require(Shared.Config:WaitForChild("OfferConfig"))

local ProductService = {}
ProductService.__index = ProductService

local GRANTED = Enum.ProductPurchaseDecision.PurchaseGranted
local LATER = Enum.ProductPurchaseDecision.NotProcessedYet

function ProductService.new(deps: any)
	local self = setmetatable({}, ProductService)
	self.data = deps.data
	self.onGrant = deps.onGrant
	self.playerOf = deps.playerOf or function(id: number)
		return Players:GetPlayerByUserId(id)
	end
	self.policy = deps.policy or function(plr: any)
		return PolicyService:GetPolicyInfoForPlayerAsync(plr)
	end
	self.limited = setmetatable({}, { __mode = "k" }) :: any
	return self
end

function ProductService:process(info: any): Enum.ProductPurchaseDecision
	local pack = DiamondConfig.pack(info.ProductId)
	local offer = OfferConfig.Id ~= 0 and info.ProductId == OfferConfig.Id
	local plr = self.playerOf(info.PlayerId)
	local sess = plr and self.data:session(plr)
	if not (pack or offer) or not sess or sess.saveBlocked or sess.released then
		return LATER
	end
	local p = sess.profile
	local id = tostring(info.PurchaseId)
	local new = not table.find(p.Receipts, id)
	if new then
		local fresh = false
		if pack then
			p.Diamonds += pack.Amount
		elseif p.Skins[OfferConfig.Skin] then
			p.Diamonds += OfferConfig.Back -- もう もっている：かわりに ダイヤ
		else
			fresh = true
			p.Skins[OfferConfig.Skin] = true
			EvoConfig.wear(p, OfferConfig.Skin, true)
		end
		table.insert(p.Receipts, id)
		while #p.Receipts > DiamondConfig.ReceiptMax do
			table.remove(p.Receipts, 1)
		end
		self.data:markDirty(plr)
		local tell = if pack then self.onGrant else self.onSkin
		if tell then
			-- 見た目の しらせで こけても 購入は とめない
			local ok, err = pcall(tell, plr, pack or EvoConfig.skin(OfferConfig.Skin), fresh)
			if not ok then
				warn("[Product] notify: " .. tostring(err))
			end
		end
	end
	return self.data:save(plr) and GRANTED or LATER
end

-- 有料の ランダムアイテムが 使えない 国・年れいか（わからない ときは 使えない あつかい）
-- 追加プレイの コインは ガチャに 使えるので、そこでは 追加プレイを 売らない
function ProductService:randomLimited(plr: any): boolean
	if self.limited[plr] == nil then
		local ok, r = pcall(self.policy, plr)
		if not ok or typeof(r) ~= "table" then
			return true
		end
		self.limited[plr] = r.ArePaidRandomItemsRestricted ~= false
	end
	return self.limited[plr]
end

function ProductService:bind()
	MarketplaceService.ProcessReceipt = function(info)
		return self:process(info)
	end
end

return ProductService
