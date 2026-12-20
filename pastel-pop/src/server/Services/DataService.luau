--!strict
-- プレイヤーデータの読み書き。
--  * UpdateAsync のみ使用（読み→変換→書きを原子的に）
--  * セッションロック { JobId, Time } で同時プレイの上書き事故を防ぐ
--  * 読み込み失敗時はデフォルトで遊べるが SaveBlocked=true にして絶対に保存しない（本物のデータを守る）
--  * BindToClose で全員分を保存してロック解除
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local WeaponConfig = require(Shared:WaitForChild("Config"):WaitForChild("WeaponConfig"))
local CostumeConfig = require(Shared:WaitForChild("Config"):WaitForChild("CostumeConfig"))
local Types = require(Shared:WaitForChild("Types"))

type Profile = Types.Profile

local D = GameConfig.Data

local DataService = {}
DataService.__index = DataService

export type Session = {
	player: any,
	profile: Profile,
	saveBlocked: boolean,
	dirty: boolean,
	loadedAt: number,
	released: boolean,
}

function DataService.defaultProfile(): Profile
	return {
		SchemaVersion = D.SchemaVersion,
		Coins = GameConfig.StartingCoins,
		OwnedWeapons = { [GameConfig.StarterWeaponId] = true },
		EquippedWeaponId = GameConfig.StarterWeaponId,
		Settings = { Sensitivity = 0.5, Volume = 0.7, AimAssist = true, ControlMode = "Tap", KiraColor = 1 },
		Stats = { Wins = 0, KOs = 0, Matches = 0 },
		PityCount = 0,
		ClaimedMatches = {},
		Level = 1,
		Xp = 0,
		Login = { Day = 0, Last = 0 },
		Missions = { Day = 0, List = {} },
		Stars = {},
		OwnedCostumes = {},
		Wearing = {},
	}
end

local function num(v: any, def: number, lo: number, hi: number): number
	if typeof(v) ~= "number" or v ~= v then
		return def
	end
	return math.clamp(v, lo, hi)
end

-- 古い/壊れたデータを現在のスキーマに直す（足りない項目を補い、型をそろえる）
function DataService.migrate(raw: any): Profile
	local p = DataService.defaultProfile()
	if typeof(raw) ~= "table" then
		return p
	end
	-- 将来のスキーマ移行はここに追加: if (raw.SchemaVersion or 0) < 2 then ... end
	p.Coins = math.floor(num(raw.Coins, p.Coins, 0, 1e9))
	if typeof(raw.OwnedWeapons) == "table" then
		for id, v in raw.OwnedWeapons do
			if v == true and WeaponConfig.get(id) then
				p.OwnedWeapons[id] = true
			end
		end
	end
	if typeof(raw.EquippedWeaponId) == "string" and p.OwnedWeapons[raw.EquippedWeaponId] then
		p.EquippedWeaponId = raw.EquippedWeaponId
	end
	if typeof(raw.Settings) == "table" then
		p.Settings.Sensitivity = num(raw.Settings.Sensitivity, 0.5, 0.1, 1)
		p.Settings.Volume = num(raw.Settings.Volume, 0.7, 0, 1)
		if typeof(raw.Settings.AimAssist) == "boolean" then
			p.Settings.AimAssist = raw.Settings.AimAssist
		end
		if raw.Settings.ControlMode == "Tap" or raw.Settings.ControlMode == "Shoot" then
			p.Settings.ControlMode = raw.Settings.ControlMode
		end
		p.Settings.KiraColor = math.floor(num(raw.Settings.KiraColor, 1, 1, #GameConfig.KiraColors))
	end
	if typeof(raw.Stats) == "table" then
		p.Stats.Wins = math.floor(num(raw.Stats.Wins, 0, 0, 1e9))
		p.Stats.KOs = math.floor(num(raw.Stats.KOs, 0, 0, 1e9))
		p.Stats.Matches = math.floor(num(raw.Stats.Matches, 0, 0, 1e9))
	end
	p.PityCount = math.floor(num(raw.PityCount, 0, 0, 10000))
	if typeof(raw.ClaimedMatches) == "table" then
		for _, id in raw.ClaimedMatches do
			if typeof(id) == "string" and #id <= 64 then
				table.insert(p.ClaimedMatches, id)
			end
		end
		while #p.ClaimedMatches > D.ClaimedMatchesKeep do
			table.remove(p.ClaimedMatches, 1)
		end
	end
	p.Level = math.floor(num(raw.Level, 1, 1, 999))
	p.Xp = math.floor(num(raw.Xp, 0, 0, 1e9))
	if typeof(raw.Login) == "table" then
		p.Login.Day = math.floor(num(raw.Login.Day, 0, 0, 7))
		p.Login.Last = math.floor(num(raw.Login.Last, 0, 0, 1e7))
	end
	if typeof(raw.Missions) == "table" and typeof(raw.Missions.List) == "table" then
		p.Missions.Day = math.floor(num(raw.Missions.Day, 0, 0, 1e7))
		for _, m in raw.Missions.List do
			if typeof(m) == "table" and typeof(m.Id) == "string" and #m.Id <= 32 and #p.Missions.List < 5 then
				table.insert(p.Missions.List, { Id = m.Id, Prog = math.floor(num(m.Prog, 0, 0, 1000)), Done = m.Done == true })
			end
		end
	end
	if typeof(raw.Stars) == "table" then
		for id, n in raw.Stars do
			if typeof(id) == "string" and p.OwnedWeapons[id] then
				p.Stars[id] = math.floor(num(n, 0, 0, 5))
			end
		end
	end
	if typeof(raw.OwnedCostumes) == "table" then
		for id, v in raw.OwnedCostumes do
			if v == true and CostumeConfig.get(id) then
				p.OwnedCostumes[id] = true
			end
		end
	end
	if typeof(raw.Wearing) == "table" then
		for slot, id in raw.Wearing do
			local def = CostumeConfig.get(id)
			if def and def.Slot == slot and p.OwnedCostumes[id] then
				p.Wearing[slot] = id
			end
		end
	end
	p.SchemaVersion = D.SchemaVersion
	return p
end

-- deps: { store = DataStore 互換 (UpdateAsync), jobId, now = () -> number, wait = (n) -> (), kick = (plr, msg) -> () }
function DataService.new(deps: any)
	local self = setmetatable({}, DataService)
	self.store = deps.store
	self.jobId = deps.jobId or game.JobId
	self.now = deps.now or os.time
	self.wait = deps.wait or task.wait
	self.kick = deps.kick or function(plr, msg)
		plr:Kick(msg)
	end
	self.sessions = {} :: { [any]: Session }
	self.onLoaded = nil :: ((any, Profile) -> ())?
	return self
end

local function keyOf(plr: any): string
	return "u_" .. tostring(plr.UserId)
end

-- 読み込み（ロック取得）。戻り値: session（キック時は nil）
function DataService:load(plr: any): Session?
	local lockedBy: string? = nil
	local loaded: any = nil
	local ok = false
	for attempt = 1, D.LoadRetries do
		lockedBy = nil
		local success, err = pcall(function()
			self.store:UpdateAsync(keyOf(plr), function(old)
				local now = self.now()
				if typeof(old) == "table" and typeof(old.Lock) == "table" then
					local lk = old.Lock
					if lk.JobId ~= self.jobId and typeof(lk.Time) == "number" and now - lk.Time < D.LockTimeout then
						lockedBy = tostring(lk.JobId)
						return nil -- 書き込まない
					end
				end
				loaded = typeof(old) == "table" and old.Data or nil
				return { Data = DataService.migrate(loaded), Lock = { JobId = self.jobId, Time = now } }
			end)
		end)
		if success and not lockedBy then
			ok = true
			break
		end
		if not success then
			warn("[Data] load failed (" .. attempt .. "): " .. tostring(err))
		end
		if plr.Parent == nil and typeof(plr) == "Instance" then
			return nil
		end
		self.wait(lockedBy and 3 or attempt)
	end

	local sess: Session
	if ok then
		sess = { player = plr, profile = DataService.migrate(loaded), saveBlocked = false, dirty = false, loadedAt = self.now(), released = false }
	elseif lockedBy then
		-- 別サーバーがまだ使用中（ふつうは離脱直後の保存待ち）。安全のため入れ直してもらう
		self.kick(plr, "データを読みこみ中です。少し待ってから もう一度入ってね。")
		return nil
	else
		-- DataStore 障害：遊べるが保存しない
		warn("[Data] using fallback profile, saves blocked for " .. tostring(plr.UserId))
		sess = { player = plr, profile = DataService.defaultProfile(), saveBlocked = true, dirty = false, loadedAt = self.now(), released = false }
	end
	self.sessions[plr] = sess
	if self.onLoaded then
		self.onLoaded(plr, sess.profile)
	end
	return sess
end

function DataService:get(plr: any): Profile?
	local s = self.sessions[plr]
	return s and s.profile or nil
end

function DataService:session(plr: any): Session?
	return self.sessions[plr]
end

function DataService:markDirty(plr: any)
	local s = self.sessions[plr]
	if s then
		s.dirty = true
	end
end

-- 保存。release=true でロック解除（退出時）
function DataService:save(plr: any, release: boolean?): boolean
	local s = self.sessions[plr]
	if not s or s.released then
		return false
	end
	if s.saveBlocked then
		return false
	end
	local snapshot = table.clone(s.profile)
	snapshot.OwnedWeapons = table.clone(s.profile.OwnedWeapons)
	snapshot.Settings = table.clone(s.profile.Settings)
	snapshot.Stats = table.clone(s.profile.Stats)
	snapshot.ClaimedMatches = table.clone(s.profile.ClaimedMatches)
	snapshot.Stars = table.clone(s.profile.Stars)
	snapshot.Login = table.clone(s.profile.Login)
	snapshot.OwnedCostumes = table.clone(s.profile.OwnedCostumes)
	snapshot.Wearing = table.clone(s.profile.Wearing)
	do
		local list = {}
		for i, m in s.profile.Missions.List do
			list[i] = table.clone(m)
		end
		snapshot.Missions = { Day = s.profile.Missions.Day, List = list }
	end
	local lostLock = false
	for attempt = 1, D.SaveRetries do
		lostLock = false
		local success, err = pcall(function()
			self.store:UpdateAsync(keyOf(plr), function(old)
				if typeof(old) == "table" and typeof(old.Lock) == "table" and old.Lock.JobId ~= self.jobId then
					lostLock = true -- 別サーバーにロックを奪われている：上書きしない
					return nil
				end
				return { Data = snapshot, Lock = (not release) and { JobId = self.jobId, Time = self.now() } or nil }
			end)
		end)
		if success then
			if lostLock then
				warn("[Data] lock lost; save skipped for " .. tostring(plr.UserId))
				s.saveBlocked = true
				return false
			end
			s.dirty = false
			if release then
				s.released = true
			end
			return true
		end
		warn("[Data] save failed (" .. attempt .. "): " .. tostring(err))
		self.wait(attempt)
	end
	return false
end

function DataService:unload(plr: any)
	self:save(plr, true)
	self.sessions[plr] = nil
end

function DataService:saveAll(release: boolean?)
	local pending = 0
	for plr in self.sessions do
		pending += 1
		task.spawn(function()
			self:save(plr, release)
			pending -= 1
		end)
	end
	local t0 = os.clock()
	while pending > 0 and os.clock() - t0 < 25 do
		task.wait(0.1)
	end
end

-- テスト用のメモリ DataStore（UpdateAsync の意味論を再現。failNext で障害を起こせる）
function DataService.memoryStore()
	local st = { data = {}, failNext = 0, calls = 0 }
	function st:UpdateAsync(key, fn)
		self.calls += 1
		if self.failNext > 0 then
			self.failNext -= 1
			error("simulated DataStore outage")
		end
		local old = self.data[key]
		local copy = old and table.clone(old) or nil
		local new = fn(copy)
		if new ~= nil then
			self.data[key] = new
		end
		return new
	end
	return st
end

return DataService
