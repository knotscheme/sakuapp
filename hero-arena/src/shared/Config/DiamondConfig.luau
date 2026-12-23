--!strict
-- ダイヤ（Robux で 買う お金）と、1日の 報酬の 回数
--  * 使いみち：進化アバター・報酬つきの 追加プレイ。つよさは 売らない
--  * 回数が なくなっても 遊べる（報酬が ないだけ）。日本時間の 0時に もどる
local GachaConfig = require(script.Parent:WaitForChild("GachaConfig"))

local DiamondConfig = {}

export type Pack = { Id: number, Amount: number, Price: number, Icon: string, Best: boolean? }

-- Price は 見せる ため だけ（ほんとうの 値段は Roblox の 商品 ページ）
DiamondConfig.Packs = {
	{ Id = 3750315352, Amount = 50, Price = 49, Icon = "small" },
	{ Id = 3750315364, Amount = 120, Price = 99, Icon = "mid" },
	{ Id = 3750315376, Amount = 300, Price = 229, Icon = "large" },
	{ Id = 3750315385, Amount = 800, Price = 549, Icon = "huge", Best = true },
} :: { Pack }

-- Free＝1日の 回数、Cost＝+1回の ダイヤ、MaxBuy＝1日に 足せる 回数
DiamondConfig.Daily = {
	farm = { Free = 5, Cost = 10, MaxBuy = 5 },
	raid = { Free = 3, Cost = 20, MaxBuy = 5 },
} :: { [string]: { Free: number, Cost: number, MaxBuy: number } }

DiamondConfig.ReceiptMax = 100 -- おぼえて おく レシートの 数

function DiamondConfig.pack(id: any): Pack?
	for _, p in DiamondConfig.Packs do
		if p.Id == id then
			return p
		end
	end
	return nil
end

-- Used＝きょう 使った ぶん、Bought＝きょう 足した ぶん、Ticket＝のこっている 追加（日が かわっても 消えない）
function DiamondConfig.defaultDaily(): any
	local d: any = { Day = 0 }
	for k in DiamondConfig.Daily do
		d[k] = { Used = 0, Bought = 0, Ticket = 0 }
	end
	return d
end

local function int(v: any, hi: number): number
	if typeof(v) ~= "number" or v ~= v then
		return 0
	end
	return math.floor(math.clamp(v, 0, hi))
end

function DiamondConfig.migrateDaily(raw: any): any
	local d = DiamondConfig.defaultDaily()
	if typeof(raw) ~= "table" then
		return d
	end
	d.Day = int(raw.Day, 1e7)
	for k in DiamondConfig.Daily do
		local r = raw[k]
		if typeof(r) == "table" then
			d[k].Used = int(r.Used, 1000)
			d[k].Bought = int(r.Bought, 1000)
			d[k].Ticket = int(r.Ticket, 1000)
		end
	end
	return d
end

function DiamondConfig.cloneDaily(d: any): any
	return DiamondConfig.migrateDaily(d)
end

-- 日が かわって いたら もどす（追加の のこりは もちこし）
function DiamondConfig.roll(d: any, t: number)
	local day = GachaConfig.day(t)
	if d.Day ~= day then
		d.Day = day
		for k in DiamondConfig.Daily do
			d[k].Used = 0
			d[k].Bought = 0
		end
	end
end

-- あと 何回 報酬が もらえるか（d は さわらない）
function DiamondConfig.left(d: any, kind: string, t: number): number
	local c = DiamondConfig.Daily[kind]
	local s = d and d[kind]
	if not s then
		return c.Free
	end
	local used = d.Day == GachaConfig.day(t) and s.Used or 0
	return math.max(0, c.Free - used) + s.Ticket
end

function DiamondConfig.buysLeft(d: any, kind: string, t: number): number
	local c = DiamondConfig.Daily[kind]
	local s = d and d[kind]
	local b = s and d.Day == GachaConfig.day(t) and s.Bought or 0
	return math.max(0, c.MaxBuy - b)
end

-- 報酬を もらう とき 1回 使う。もう ない なら false
function DiamondConfig.use(d: any, kind: string, t: number): boolean
	DiamondConfig.roll(d, t)
	local s = d[kind]
	if s.Used < DiamondConfig.Daily[kind].Free then
		s.Used += 1
		return true
	elseif s.Ticket > 0 then
		s.Ticket -= 1
		return true
	end
	return false
end

-- ダイヤで +1回（p＝プロフィール）
function DiamondConfig.buy(p: any, kind: any, t: number): (boolean, string?)
	local c = DiamondConfig.Daily[kind]
	if not c then
		return false, "BAD_ITEM"
	end
	DiamondConfig.roll(p.Daily, t)
	if DiamondConfig.left(p.Daily, kind, t) > 0 then
		return false, "RUNS_LEFT"
	elseif DiamondConfig.buysLeft(p.Daily, kind, t) <= 0 then
		return false, "BUY_MAX"
	elseif p.Diamonds < c.Cost then
		return false, "NO_DIAMONDS"
	end
	p.Diamonds -= c.Cost
	p.Daily[kind].Bought += 1
	p.Daily[kind].Ticket += 1
	return true, nil
end

return DiamondConfig
