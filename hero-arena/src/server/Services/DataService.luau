--!strict
-- プレイヤーデータの読み書き。
--  * UpdateAsync のみ使用（読み→変換→書きを原子的に）
--  * セッションロック { JobId, Time } で同時プレイの上書き事故を防ぐ
--  * 読み込み失敗時はデフォルトで遊べるが SaveBlocked=true にして絶対に保存しない（本物のデータを守る）
--  * BindToClose で全員分を保存してロック解除
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local CosmeticConfig = require(Shared:WaitForChild("Config"):WaitForChild("CosmeticConfig"))
local StoryConfig = require(Shared:WaitForChild("Config"):WaitForChild("StoryConfig"))
local RaidConfig = require(Shared:WaitForChild("Config"):WaitForChild("RaidConfig"))
local GuideConfig = require(Shared:WaitForChild("Config"):WaitForChild("GuideConfig"))
local FarmConfig = require(Shared:WaitForChild("Config"):WaitForChild("FarmConfig"))
local QuestConfig = require(Shared:WaitForChild("Config"):WaitForChild("QuestConfig"))
local RankConfig = require(Shared:WaitForChild("Config"):WaitForChild("RankConfig"))
local WeekConfig = require(Shared:WaitForChild("Config"):WaitForChild("WeekConfig"))
local ClanConfig = require(Shared:WaitForChild("Config"):WaitForChild("ClanConfig"))
local DropConfig = require(Shared:WaitForChild("Config"):WaitForChild("DropConfig"))
local DiamondConfig = require(Shared:WaitForChild("Config"):WaitForChild("DiamondConfig"))
local EventConfig = require(Shared:WaitForChild("Config"):WaitForChild("EventConfig"))
local OfferConfig = require(Shared:WaitForChild("Config"):WaitForChild("OfferConfig"))
local MasteryConfig = require(Shared:WaitForChild("Config"):WaitForChild("MasteryConfig"))
local EvoConfig = require(Shared:WaitForChild("Config"):WaitForChild("EvoConfig"))
local SeasonPassConfig = require(Shared:WaitForChild("Config"):WaitForChild("SeasonPassConfig"))
local MissionConfig = require(Shared:WaitForChild("Config"):WaitForChild("MissionConfig"))
local PetConfig = require(Shared:WaitForChild("Config"):WaitForChild("PetConfig"))
local GachaService = require(script.Parent:WaitForChild("GachaService"))

export type Profile = {
	SchemaVersion: number,
	Coins: number,
	Diamonds: number, -- Robux で 買う お金
	Daily: any, -- 1日の 報酬の 回数（DiamondConfig）
	Mission: any, -- ログインボーナス・今日のミッション（MissionConfig）
	Receipts: { string }, -- わたした レシート（2重に わたさない）
	Job: string,
	OwnedJobs: { [string]: boolean },
	Stats: { Matches: number, Wins: number, KOs: number },
	Settings: { Volume: number, Music: boolean, Shake: boolean, Cam3D: boolean, Pets: boolean },
	Aura: string,
	OwnedAuras: { [string]: boolean },
	Number: string, -- ％の 数字の きせかえ
	OwnedNumbers: { [string]: boolean },
	Tutorial: boolean,
	Guide: number,
	Intro: boolean,
	GuideJob: string,
	Story: { [string]: number }, -- ミュータントごとの クリアした ステージ数（0〜7）
	StoryHard: { [string]: number }, -- おなじく ハード
	StoryVH: { [string]: number }, -- おなじく ベリーハード
	Stars: { [string]: string }, -- 章＋むずかしさ → ステージごとの 星（"3210000"）
	Quests: { [string]: boolean }, -- ほうしゅうを もらった クエスト
	Gacha: any, -- ガチャ（天井・もちもの・そうび）
	Raid: any, -- 日替わりレイド（メダル・クリア日・週の かず）
	Farm: any, -- スライム・ラッシュ（ベスト・回数・かせいだ合計）
	OwnedEvo: { [string]: boolean }, -- 進化アバター（もっている）
	Pets: any, -- ペット（PetConfig）
	Mastery: any, -- 熟練度（MasteryConfig）
	EvoOn: { [string]: boolean }, -- 進化アバターを 使っている タイプ
	Skins: { [string]: boolean }, -- シーズンの 限定アバター（もっている）
	SkinOn: { [string]: string }, -- タイプ → つかっている 限定アバター
	Pass: any, -- シーズンパス（SeasonPassConfig）
	NewYear: any, -- お年玉（EventConfig）
	Offer: any, -- はじめての 人だけの お店（OfferConfig）
	Drop: any, -- 今日 ひろった コイン・ダイヤ
	Week: any, -- 週間ランキング
	Rank: any, -- ランク戦（シーズン・BP・最高ランク）
}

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
	local owned = {}
	-- さいしょは 3 タイプ。のこりは ストーリーで かいほう
	for _, j in JobConfig.List do
		if not j.Locked then
			owned[j.Id] = true
		end
	end
	return {
		SchemaVersion = D.SchemaVersion,
		Coins = GameConfig.StartingCoins,
		Diamonds = 0,
		Daily = DiamondConfig.defaultDaily(),
		Mission = MissionConfig.defaultState(),
		Receipts = {},
		Job = GameConfig.DefaultJob,
		OwnedJobs = owned,
		Stats = { Matches = 0, Wins = 0, KOs = 0 },
		Settings = { Volume = 0.7, Music = true, Shake = true, Cam3D = false, Pets = true },
		Aura = "none",
		OwnedAuras = { none = true },
		Number = "classic",
		OwnedNumbers = { classic = true },
		Tutorial = false,
		Guide = 0,
		Intro = false,
		GuideJob = "",
		Story = {},
		StoryHard = {},
		StoryVH = {},
		Stars = {},
		Quests = {},
		Gacha = GachaService.defaultState(),
		Raid = RaidConfig.defaultState(),
		Farm = FarmConfig.defaultState(),
		Rank = RankConfig.defaultState(),
		Week = WeekConfig.defaultState(),
		Clan = ClanConfig.defaultState(),
		TwistDay = 0,
		Drop = DropConfig.migrate(nil),
		OwnedEvo = {},
		EvoOn = {},
		Skins = {},
		SkinOn = {},
		Pass = SeasonPassConfig.defaultState(),
		NewYear = EventConfig.defaultState(),
		Offer = OfferConfig.migrate(nil, false),
		Mastery = MasteryConfig.migrate(nil),
		Pets = PetConfig.defaultState(),
	}
end

local function num(v: any, def: number, lo: number, hi: number): number
	if typeof(v) ~= "number" or v ~= v then
		return def
	end
	return math.clamp(v, lo, hi)
end

-- 古い／こわれた データを いまの 形に なおす
function DataService.migrate(raw: any): Profile
	local p = DataService.defaultProfile()
	if typeof(raw) ~= "table" then
		return p
	end
	p.Coins = math.floor(num(raw.Coins, p.Coins, 0, 1e9))
	p.Diamonds = math.floor(num(raw.Diamonds, 0, 0, 1e9))
	p.Daily = DiamondConfig.migrateDaily(raw.Daily)
	p.NewYear = EventConfig.migrate(raw.NewYear)
	p.Offer = OfferConfig.migrate(raw.Offer, true)
	p.Mission = MissionConfig.migrate(raw.Mission)
	if typeof(raw.Receipts) == "table" then
		for _, id in raw.Receipts do
			if typeof(id) == "string" then
				table.insert(p.Receipts, id)
			end
		end
	end
	if typeof(raw.OwnedJobs) == "table" then
		for id, v in raw.OwnedJobs do
			if v == true and JobConfig.get(id) then
				p.OwnedJobs[id] = true
			end
		end
	end
	if JobConfig.get(raw.Job) and p.OwnedJobs[raw.Job] then
		p.Job = raw.Job
	end
	if typeof(raw.Stats) == "table" then
		p.Stats.Matches = math.floor(num(raw.Stats.Matches, 0, 0, 1e9))
		p.Stats.Wins = math.floor(num(raw.Stats.Wins, 0, 0, 1e9))
		p.Stats.KOs = math.floor(num(raw.Stats.KOs, 0, 0, 1e9))
	end
	if typeof(raw.Settings) == "table" then
		p.Settings.Volume = num(raw.Settings.Volume, 0.7, 0, 1)
		p.Settings.Music = raw.Settings.Music ~= false
		p.Settings.Shake = raw.Settings.Shake ~= false
		p.Settings.Cam3D = raw.Settings.Cam3D == true
		p.Settings.Pets = raw.Settings.Pets ~= false
	end
	if typeof(raw.OwnedAuras) == "table" then
		for id, v in raw.OwnedAuras do
			if v == true and CosmeticConfig.aura(id) then
				p.OwnedAuras[id] = true
			end
		end
	end
	if CosmeticConfig.aura(raw.Aura) and p.OwnedAuras[raw.Aura] then
		p.Aura = raw.Aura
	end
	if typeof(raw.OwnedNumbers) == "table" then
		for id, v in raw.OwnedNumbers do
			if v == true and CosmeticConfig.number(id) then
				p.OwnedNumbers[id] = true
			end
		end
	end
	if CosmeticConfig.number(raw.Number) and p.OwnedNumbers[raw.Number] then
		p.Number = raw.Number
	end
	-- はじめての道：まえから 遊んで いる 人には 出さない
	local old = raw.Tutorial == true or p.Stats.Matches > 0
	p.Guide = math.floor(num(raw.Guide, old and GuideConfig.Done or 0, 0, GuideConfig.Done))
	p.GuideJob = if typeof(raw.GuideJob) == "string" and JobConfig.get(raw.GuideJob) then raw.GuideJob else ""
	p.Tutorial = raw.Tutorial == true or p.Guide > 0
	p.Intro = raw.Intro == true -- オープニングを 見た（まえから いる 人にも 1回は 流す）
	if typeof(raw.Quests) == "table" then
		for id, v in raw.Quests do
			if v == true and QuestConfig.get(id) then
				p.Quests[id] = true
			end
		end
	end
	for _, key in { "StoryHard", "StoryVH" } do
		if typeof(raw[key]) == "table" then
			for _, c in StoryConfig.List do
				local n = math.floor(num(raw[key][c.Id], 0, 0, #c.Stages))
				if n > 0 then
					p[key][c.Id] = n
				end
			end
		end
	end
	if typeof(raw.Stars) == "table" then
		for _, c in StoryConfig.List do
			for d = 1, 3 do
				local v = raw.Stars[c.Id .. d]
				if typeof(v) == "string" and #v <= 7 and string.match(v, "^[0-3]+$") then
					p.Stars[c.Id .. d] = v
				end
			end
		end
	end
	if typeof(raw.Story) == "table" then
		for _, c in StoryConfig.List do
			local n = math.floor(num(raw.Story[c.Id], 0, 0, #c.Stages))
			if n > 0 then
				p.Story[c.Id] = n
			end
			-- かいほう ずみの なかまは かならず もっている
			for at, jid in c.Unlock do
				if n >= at and JobConfig.get(jid) then
					p.OwnedJobs[jid] = true
				end
			end
		end
	end
	p.Gacha = GachaService.migrate(raw.Gacha)
	p.Raid = RaidConfig.migrate(raw.Raid)
	p.Farm = FarmConfig.migrate(raw.Farm)
	p.Rank = RankConfig.migrate(raw.Rank)
	p.Week = WeekConfig.migrate(raw.Week)
	p.Clan = ClanConfig.migrate(raw.Clan)
	p.TwistDay = typeof(raw.TwistDay) == "number" and raw.TwistDay == raw.TwistDay and math.floor(math.clamp(raw.TwistDay, 0, 1e6)) or 0
	p.Drop = DropConfig.migrate(raw.Drop)
	p.Mastery = MasteryConfig.migrate(raw.Mastery)
	p.Pets = PetConfig.migrate(raw.Pets)
	-- 進化アバター（もっている・使っている）
	for _, key in { "OwnedEvo", "EvoOn" } do
		if typeof(raw[key]) == "table" then
			for id, v in raw[key] do
				if v == true and JobConfig.get(id) and (key == "OwnedEvo" or p.OwnedEvo[id]) then
					(p :: any)[key][id] = true
				end
			end
		end
	end
	-- シーズンの 限定アバター
	for _, sk in EvoConfig.Skins do
		if typeof(raw.Skins) == "table" and raw.Skins[sk.Id] == true then
			p.Skins[sk.Id] = true
			p.OwnedJobs[sk.Job] = true
			if typeof(raw.SkinOn) == "table" and raw.SkinOn[sk.Job] == sk.Id then
				EvoConfig.wear(p, sk.Id, true)
			end
		end
	end
	p.Pass = SeasonPassConfig.migrate(raw.Pass)
	-- ガチャの ★5 を もっているなら つかえる
	for id, n in p.Gacha.Owned do
		if n > 0 and string.sub(id, 1, 2) == "j_" and JobConfig.get(string.sub(id, 3)) then
			p.OwnedJobs[string.sub(id, 3)] = true
		end
	end
	if JobConfig.get(raw.Job) and p.OwnedJobs[raw.Job] then
		p.Job = raw.Job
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
	self.left = setmetatable({}, { __mode = "k" }) :: any -- よみこみ中に ぬけた 人
	self.lockN = 0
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
	self.lockN += 1
	local lockId = self.lockN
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
				return { Data = DataService.migrate(loaded), Lock = { JobId = self.jobId, Time = now, N = lockId } }
			end)
		end)
		if success and not lockedBy then
			ok = true
			break
		end
		if not success then
			warn("[Data] load failed (" .. attempt .. "): " .. tostring(err))
		end
		if self.left[plr] or (plr.Parent == nil and typeof(plr) == "Instance") then
			return nil
		end
		self.wait(lockedBy and 3 or attempt)
	end

	-- よみこみの あいだに ぬけていた：じぶんが かけた ロックを すぐ はずす（つぎの サーバーで すぐ 遊べる）
	if self.left[plr] or (plr.Parent == nil and typeof(plr) == "Instance") then
		if ok then
			self:_unlock(plr, lockId)
		end
		return nil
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

-- この よみこみが かけた ロックだけを はずす（データは さわらない）
function DataService:_unlock(plr: any, lockId: number)
	for attempt = 1, D.SaveRetries do
		local success, err = pcall(function()
			self.store:UpdateAsync(keyOf(plr), function(old)
				local lk = typeof(old) == "table" and old.Lock
				if typeof(lk) ~= "table" or lk.JobId ~= self.jobId or lk.N ~= lockId then
					return nil
				end
				return { Data = old.Data, Lock = nil }
			end)
		end)
		if success then
			return
		end
		warn("[Data] unlock failed (" .. attempt .. "): " .. tostring(err))
		self.wait(attempt)
	end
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
	-- 書く しゅんかんの データを うつす（やりなおしで 古い データを 上書き しない）
	local function snap(): any
		local snapshot = table.clone(s.profile)
		snapshot.OwnedJobs = table.clone(s.profile.OwnedJobs)
		snapshot.Stats = table.clone(s.profile.Stats)
		snapshot.NewYear = EventConfig.migrate(s.profile.NewYear)
		snapshot.Offer = OfferConfig.migrate(s.profile.Offer, true)
		snapshot.Settings = table.clone(s.profile.Settings)
		snapshot.OwnedAuras = table.clone(s.profile.OwnedAuras)
		snapshot.OwnedNumbers = table.clone(s.profile.OwnedNumbers)
		snapshot.Story = table.clone(s.profile.Story)
		snapshot.StoryHard = table.clone(s.profile.StoryHard)
		snapshot.StoryVH = table.clone(s.profile.StoryVH)
		snapshot.Stars = table.clone(s.profile.Stars)
		snapshot.Quests = table.clone(s.profile.Quests)
		snapshot.Gacha = GachaService.clone(s.profile.Gacha)
		snapshot.Raid = table.clone(s.profile.Raid)
		snapshot.Drop = DropConfig.migrate(s.profile.Drop)
		snapshot.Week = WeekConfig.migrate(s.profile.Week)
		snapshot.Clan = ClanConfig.migrate(s.profile.Clan)
		snapshot.Farm = table.clone(s.profile.Farm)
		snapshot.OwnedEvo = table.clone(s.profile.OwnedEvo)
		snapshot.EvoOn = table.clone(s.profile.EvoOn)
		snapshot.Skins = table.clone(s.profile.Skins)
		snapshot.SkinOn = table.clone(s.profile.SkinOn)
		snapshot.Pass = SeasonPassConfig.migrate(s.profile.Pass)
		snapshot.Mastery = MasteryConfig.migrate(s.profile.Mastery)
		snapshot.Daily = DiamondConfig.cloneDaily(s.profile.Daily)
		snapshot.Mission = MissionConfig.migrate(s.profile.Mission)
		snapshot.Receipts = table.clone(s.profile.Receipts)
		return snapshot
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
				return { Data = snap(), Lock = (not release) and { JobId = self.jobId, Time = self.now() } or nil }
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
	self.left[plr] = true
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
