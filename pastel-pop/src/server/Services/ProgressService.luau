--!strict
-- ログインボーナス・デイリーミッション・レベル/称号・★アップ。
-- ぜんぶサーバーで計算。もらえるのはコインと見た目だけ（強さは変わらない）。
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local PC = require(Shared:WaitForChild("Config"):WaitForChild("ProgressConfig"))
local WeaponConfig = require(Shared:WaitForChild("Config"):WaitForChild("WeaponConfig"))

local ProgressService = {}
ProgressService.__index = ProgressService

-- deps: { data, economy, net, now = () -> number, onLevel = (plr, level) -> () }
function ProgressService.new(deps: any)
	local self = setmetatable({}, ProgressService)
	self.data = deps.data
	self.economy = deps.economy
	self.net = deps.net
	self.now = deps.now or os.time
	self.onLevel = deps.onLevel
	return self
end

function ProgressService:today(): number
	return (self.now() + PC.DayOffset) // 86400
end

local function poolDef(id: string): any
	for _, d in PC.MissionPool do
		if d.Id == id then
			return d
		end
	end
	return nil
end

-- 今日のミッション（日がかわったら えらびなおす。ユーザーと日で決まるので 入り直しても同じ）
function ProgressService:_missions(plr: any, p: any): any
	local day = self:today()
	if p.Missions.Day ~= day or #p.Missions.List == 0 then
		local rng = Random.new((plr.UserId % 1000003) * 7919 + day)
		local ids = {}
		for _, d in PC.MissionPool do
			table.insert(ids, d.Id)
		end
		local list = {}
		for _ = 1, math.min(PC.MissionsPerDay, #ids) do
			local i = rng:NextInteger(1, #ids)
			table.insert(list, { Id = ids[i], Prog = 0, Done = false })
			table.remove(ids, i)
		end
		p.Missions = { Day = day, List = list }
		self.data:markDirty(plr)
	end
	return p.Missions
end

-- ログインボーナス：その日はじめてなら もらえる。もらった内容を返す（もう もらっていたら nil）
function ProgressService:login(plr: any): any?
	local p = self.data:get(plr)
	if not p then
		return nil
	end
	local day = self:today()
	if p.Login.Last == day then
		return nil
	end
	if p.Login.Last == day - 1 then
		p.Login.Day = p.Login.Day % #PC.LoginRewards + 1
	else
		p.Login.Day = 1
	end
	p.Login.Last = day
	local coins = PC.LoginRewards[p.Login.Day]
	self.economy:grant(plr, coins, "login")
	self.data:markDirty(plr)
	return { day = p.Login.Day, coins = coins, rewards = PC.LoginRewards }
end

-- ミッションの すすみ（終わったら その場で コインを わたす）
function ProgressService:bump(plr: any, stat: string, n: number)
	if n <= 0 then
		return
	end
	local p = self.data:get(plr)
	if not p then
		return
	end
	local ms = self:_missions(plr, p)
	local changed = false
	for _, m in ms.List do
		local d = poolDef(m.Id)
		if d and d.Stat == stat and not m.Done then
			m.Prog = math.min(d.Goal, m.Prog + n)
			changed = true
			if m.Prog >= d.Goal then
				m.Done = true
				self.economy:grant(plr, d.Reward, "mission")
				if self.net then
					self.net:fire(plr, "ProgressEvent", { kind = "Mission", text = d.Text:format(d.Goal), coins = d.Reward })
				end
			end
		end
	end
	if changed then
		self.data:markDirty(plr)
		self:send(plr)
	end
end

-- けいけんち。レベルアップした回数を返す
function ProgressService:addXp(plr: any, xp: number): number
	local p = self.data:get(plr)
	if not p or xp <= 0 then
		return 0
	end
	local ups = 0
	p.Xp += xp
	while p.Level < PC.MaxLevel and p.Xp >= PC.need(p.Level) do
		p.Xp -= PC.need(p.Level)
		p.Level += 1
		ups += 1
		self.economy:grant(plr, PC.LevelUpCoins, "level")
		local before = PC.title(p.Level - 1)
		local t = PC.title(p.Level)
		if self.net then
			self.net:fire(plr, "ProgressEvent", { kind = "Level", level = p.Level, title = t.Name, newTitle = before.Name ~= t.Name, coins = PC.LevelUpCoins })
		end
	end
	if p.Level >= PC.MaxLevel then
		p.Xp = math.min(p.Xp, PC.need(p.Level))
	end
	self.data:markDirty(plr)
	if ups > 0 and self.onLevel then
		self.onLevel(plr, p.Level)
	end
	return ups
end

-- 試合の あと（1試合1回だけ呼ぶこと：MatchService の報酬と同じ一度きりの中から呼ぶ）
function ProgressService:onMatch(plr: any, s: any): number
	local X = PC.Xp
	local xp = X.Play + math.min(X.KOCap, (s.KOs or 0) * X.PerKO) + (s.Won and X.Win or 0) + (s.Specials or 0) * X.Special
	self:bump(plr, "Play", 1)
	self:bump(plr, "KOs", s.KOs or 0)
	self:bump(plr, "Specials", s.Specials or 0)
	self:bump(plr, "Pickups", s.Pickups or 0)
	if s.Won then
		self:bump(plr, "Wins", 1)
	end
	self:addXp(plr, xp)
	self:send(plr)
	return xp
end

-- かぶり：★を ふやす（さいだいに なったら そのまま）
function ProgressService:addStar(plr: any, weaponId: string): number
	local p = self.data:get(plr)
	if not p or not WeaponConfig.get(weaponId) then
		return 0
	end
	local n = math.min(PC.MaxStars, (p.Stars[weaponId] or 0) + 1)
	p.Stars[weaponId] = n
	self.data:markDirty(plr)
	return n
end

function ProgressService:stars(plr: any, weaponId: string): number
	local p = self.data:get(plr)
	return p and p.Stars[weaponId] or 0
end

function ProgressService:payload(plr: any): any
	local p = self.data:get(plr)
	if not p then
		return nil
	end
	local ms = self:_missions(plr, p)
	local list = {}
	for _, m in ms.List do
		local d = poolDef(m.Id)
		if d then
			table.insert(list, { id = m.Id, text = d.Text:format(d.Goal), prog = m.Prog, goal = d.Goal, done = m.Done, coins = d.Reward })
		end
	end
	local t = PC.title(p.Level)
	return { level = p.Level, xp = p.Xp, need = PC.need(p.Level), title = t.Name, missions = list, loginDay = p.Login.Day, stars = p.Stars }
end

function ProgressService:send(plr: any)
	if self.net then
		local pl = self:payload(plr)
		if pl then
			self.net:fire(plr, "Progress", pl)
		end
	end
end

return ProgressService
