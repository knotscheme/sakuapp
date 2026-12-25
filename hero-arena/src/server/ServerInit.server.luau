--!strict
-- サーバーの 入口：サービスを つなぐ
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local DataStoreService = game:GetService("DataStoreService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local StoryConfig = require(Shared:WaitForChild("Config"):WaitForChild("StoryConfig"))
local DiffConfig = require(Shared:WaitForChild("Config"):WaitForChild("DiffConfig"))
local SeasonPassConfig = require(Shared:WaitForChild("Config"):WaitForChild("SeasonPassConfig"))
local MasteryConfig = require(Shared:WaitForChild("Config"):WaitForChild("MasteryConfig"))
local PetConfig = require(Shared:WaitForChild("Config"):WaitForChild("PetConfig"))
local MissionConfig = require(Shared:WaitForChild("Config"):WaitForChild("MissionConfig"))
local QuestConfig = require(Shared:WaitForChild("Config"):WaitForChild("QuestConfig"))
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local StageConfig = require(Shared:WaitForChild("Config"):WaitForChild("StageConfig"))
local RemoteRegistry = require(Shared:WaitForChild("Remotes"):WaitForChild("RemoteRegistry"))
local Mutation = require(Shared:WaitForChild("Mutation"))
local CosmeticConfig = require(Shared:WaitForChild("Config"):WaitForChild("CosmeticConfig"))
local GachaConfig = require(Shared:WaitForChild("Config"):WaitForChild("GachaConfig"))
local GuideConfig = require(Shared:WaitForChild("Config"):WaitForChild("GuideConfig"))
local DiamondConfig = require(Shared:WaitForChild("Config"):WaitForChild("DiamondConfig"))
local EventConfig = require(Shared:WaitForChild("Config"):WaitForChild("EventConfig"))
local WeekConfig = require(Shared:WaitForChild("Config"):WaitForChild("WeekConfig"))
local EvoConfig = require(Shared:WaitForChild("Config"):WaitForChild("EvoConfig"))
local Gear = require(Shared:WaitForChild("Gear"))

local Services = script.Parent:WaitForChild("Services")
local DataService = require(Services:WaitForChild("DataService"))
local StageService = require(Services:WaitForChild("StageService"))
local FighterService = require(Services:WaitForChild("FighterService"))
local BotService = require(Services:WaitForChild("BotService"))
local MatchService = require(Services:WaitForChild("MatchService"))
local RoomService = require(Services:WaitForChild("RoomService"))
local GachaService = require(Services:WaitForChild("GachaService"))
local RaidService = require(Services:WaitForChild("RaidService"))
local FarmService = require(Services:WaitForChild("FarmService"))
local PracticeService = require(Services:WaitForChild("PracticeService"))
local PassService = require(Services:WaitForChild("PassService"))
local ProductService = require(Services:WaitForChild("ProductService"))
local RankService = require(Services:WaitForChild("RankService"))
local RaidConfig = require(Shared:WaitForChild("Config"):WaitForChild("RaidConfig"))
local BossConfig = require(Shared:WaitForChild("Config"):WaitForChild("BossConfig"))
local gacha = GachaService.new()

-- たたかう人どうしは すりぬける
pcall(function()
	PhysicsService:RegisterCollisionGroup("Fighters")
end)
PhysicsService:CollisionGroupSetCollidable("Fighters", "Fighters", false)

local net = RemoteRegistry.server()

-- データ（Studio で API が つかえない ときは 保存しない モード）
local store: any
do
	local ok, s = pcall(function()
		return DataStoreService:GetDataStore(GameConfig.Data.StoreName)
	end)
	store = ok and s or {
		UpdateAsync = function()
			error("no datastore")
		end,
	}
end
local data = DataService.new({ store = store })

local stages = StageService.new()
stages:buildLobby()
do
	local sp = Instance.new("SpawnLocation")
	sp.Name = "LobbySpawn"
	sp.Anchored = true
	sp.CanCollide = false
	sp.Transparency = 1
	sp.Neutral = true
	sp.Duration = 0
	sp.Size = Vector3.new(6, 1, 6)
	sp.CFrame = CFrame.new(StageConfig.LobbyCenter + Vector3.new(0, 2, 0))
	sp.Parent = workspace
end

local botFolder = Instance.new("Folder")
botFolder.Name = "Bots"
botFolder.Parent = workspace

local match: any
local rooms: any
local raids: any
local farms: any
local applyJob: (Player, any, any, string) -> ()
-- 管理者（ぜんぶ 解放・ADMIN の しるし・管理者メニュー）。持ち主が ゲームの 中から ふやせる
local admins = require(Services:WaitForChild("AdminService")).new({ net = net, store = DataStoreService:GetDataStore("HA_Admins"), msg = game:GetService("MessagingService") })
local function isAdmin(plr: any): boolean
	return admins:is(plr.UserId)
end
local refreshStats: (Player) -> ()
local diagLogJoin: ((Player) -> ())? = nil
local fighters: any -- さきに 名前だけ（中の 関数からも 見える ように）
fighters = FighterService.new({
	net = net,
	onKO = function(f, by)
		if match then
			match:onKO(f, by)
		end
	end,
	onBossDown = function(f, by)
		if match then
			match:onBossDown(f, by)
		end
	end,
	extraHit = function(att, c, r, mv, facing, now, hit)
		if (fighters :: any).items and (fighters :: any).items:strike(att, c, r, mv, now, hit) then
			return true
		end
		if farms then
			return farms:strike(att, c, r, mv, facing, now, hit)
		end
		return false
	end,
})
local bots = BotService.new({ fighters = fighters, folder = botFolder })
-- Roblox の 友だちか（同じ 組みあわせは おぼえておく）
local friendCache: { [string]: boolean } = {}
local function isFriends(a: Player, b: Player): boolean
	local lo, hi = math.min(a.UserId, b.UserId), math.max(a.UserId, b.UserId)
	local k = lo .. "_" .. hi
	if friendCache[k] == nil then
		friendCache[k] = a:IsFriendsWith(b.UserId)
	end
	return friendCache[k]
end
-- シーズンパスの ポイント
local function passGain(plr: Player, p: any, n: number)
	local a, b = SeasonPassConfig.add(p, n, os.time())
	if a then
		net:fire(plr, "ProfileChanged", { Pass = p.Pass })
		net:fire(plr, "PassUp", { gain = n, from = a, to = b })
	end
end
-- ペット：試合の あと、なつき度と たまごを すすめる
local function petPlayed(plr: Player)
	local p = data:get(plr)
	if not p then
		return
	end
	local r = PetConfig.played(p)
	data:markDirty(plr)
	PetConfig.wear(plr.Character, p)
	net:fire(plr, "ProfileChanged", { Pets = p.Pets })
	if r.lv or r.ready then
		net:fire(plr, "PetUp", r)
	end
end
-- はじめての道を すすめて、本人に 知らせる
local function guide(plr: Player, kind: string): boolean
	local p = data:get(plr)
	if not p or not GuideConfig.advance(p, kind) then
		return false
	end
	data:markDirty(plr)
	net:fire(plr, "ProfileChanged", { Guide = p.Guide, Coins = p.Coins, Raid = p.Raid, Gacha = p.Gacha })
	return true
end
match = MatchService.new({
	isFriends = isFriends,
	net = net,
	fighters = fighters,
	bots = bots,
	stages = stages,
	data = data,
	onMastery = function(plr, job, won, kos)
		local p: any = data:get(plr)
		if not p then
			return
		end
		if p.OwnedJobs[job] then -- 借りて いる だけの ミュータントは 上がらない
			local n = MasteryConfig.gain(won, kos)
			local a, b, coins = MasteryConfig.add(p, job, n)
			data:markDirty(plr)
			net:fire(plr, "ProfileChanged", { Mastery = p.Mastery, Coins = p.Coins })
			net:fire(plr, "MasteryUp", { job = job, gain = n, from = a, to = b, coins = coins })
		end
		passGain(plr, p, SeasonPassConfig.gain(won, kos))
	end,
	onStory = function(m, rank)
		local st = m.story
		local plr = st.player
		local p = data:get(plr)
		local c = StoryConfig.get(st.chapter)
		local sd = StoryConfig.stage(st.chapter, st.stage)
		local won = rank[1] ~= nil and rank[1].player == plr and not rank[1].out
		local res = { chapter = st.chapter, stage = st.stage, won = won, first = false, diamonds = 0, unlock = nil, line = sd and sd.Win or "" }
		-- せいせき・星（クリア 1、落ちたのが 1回まで 2、0回 3）
		for _, f in rank do
			if f.player == plr then
				res.kos, res.falls, res.combo, res.job = f.kos, f.falls, (f :: any).bestCombo or 0, f.job
				res.stars = won and (f.falls == 0 and 3 or f.falls == 1 and 2 or 1) or 0
			end
		end
		res.time = math.max(0, os.clock() - (m.startAt or os.clock()))
		if won and p and c then
			local diff = DiffConfig.id(st.diff)
			local prog = p[DiffConfig.StoryKey[diff]]
			local prev = prog[c.Id] or 0
			-- 星は いちばん よい きろくを のこす
			local key = c.Id .. diff
			local old = p.Stars[key] or ""
			local new = ""
			for i = 1, #c.Stages do
				local n = tonumber(string.sub(old, i, i)) or 0
				new ..= i == st.stage and math.max(n, res.stars or 1) or n
			end
			if new ~= old then
				p.Stars[key] = new
				data:markDirty(plr)
				net:fire(plr, "ProfileChanged", { Stars = p.Stars })
			end
			if st.stage > prev then
				prog[c.Id] = st.stage
				res.first = true
				res.diamonds += DiffConfig.get(diff).Story.First
				local bonus = diff == 1 and c.Bonus and c.Bonus[st.stage]
				if bonus then
					res.diamonds += bonus
					res.bonus = bonus
				end
				local u = c.Unlock[st.stage]
				if u and not p.OwnedJobs[u] then
					p.OwnedJobs[u] = true
					res.unlock = u
					res.diamonds += StoryConfig.Reward.Unlock
				end
				p.Diamonds += res.diamonds
				if c.Pass then
					res.pass = c.Pass
					passGain(plr, p, c.Pass)
				end
				data:markDirty(plr)
				task.spawn(function()
					data:save(plr)
				end)
				net:fire(plr, "ProfileChanged", { Diamonds = p.Diamonds, OwnedJobs = p.OwnedJobs, Story = p.Story, StoryHard = p.StoryHard, StoryVH = p.StoryVH })
			end
			guide(plr, "story")
		end
		return res
	end,
	onRaid = function(m, heroes)
		return raids:reward(m, heroes)
	end,
	onFarm = function(m)
		return farms:reward(m)
	end,
	onQuit = function(plr, m)
		-- 退会した 人は へやからも ぬける（のこりの 人で へやは つづく）
		if rooms and rooms:roomOf(plr) then
			rooms:leave(plr, true)
			net:fire(plr, "MyRoom", nil)
		end
	end,
	onFinish = function(m)
		if not m.practice then
			for _, plr in m.humans do
				task.spawn(petPlayed, plr)
			end
		end
		if not m.story and not m.farm then
			for _, list in { m.humans, m.gone } do
				for _, plr in list do
					guide(plr, m.raid and "raid" or "match")
				end
			end
		end
		if raids then
			raids:ended(m)
		end
		if farms then
			farms:ended(m)
		end
		for _, list in { m.humans, m.gone } do
			for _, plr in list do
				if plr.Parent then
					refreshStats(plr)
				end
			end
		end
		if m.roomId and rooms then
			rooms:matchEnded(m.roomId)
		end
	end,
})
-- ランク戦（BP・シーズン・ランキング）
local rank = RankService.new({ data = data })
match.rank = rank
local clans = require(Services:WaitForChild("ClanService")).new({ data = data }) -- チーム
;(rank :: any).clans = clans
task.spawn(function()
	while true do
		task.wait(30)
		rank:flush()
		clans:flush()
	end
end)
game:BindToClose(function()
	match.closing = true
	rank:flush()
	clans:flush()
end)
-- 今日の 報酬が もう ない 人に はじまる とき 知らせる
local function tellNoReward(list: { Player }, kind: string): boolean
	for _, plr in list do
		local p = data:get(plr)
		if p and DiamondConfig.left(p.Daily, kind, os.time()) <= 0 then
			net:fire(plr, "Notice", "今日の報酬は受け取り済み。報酬なしで遊べます")
		end
	end
	return true
end
rooms = RoomService.new({
	net = net,
	startMatch = function(room)
		for _, plr in room.Members do
			raids:leave(plr)
			farms:leave(plr)
			match:leaveQueue(plr)
		end
		if room.Kind == "raid" then
			return raids:start(room.Members, nil, room.Id, room.Diff) ~= nil and tellNoReward(room.Members, "raid")
		elseif room.Kind == "farm" then
			return farms:start(room.Members, room.Id, room.Diff) ~= nil and tellNoReward(room.Members, "farm")
		end
		-- へや番号 = しあい会場の 番号
		local m = match:start(room.Members, { slot = room.Id, stageId = room.StageId, size = room.Max, bots = room.Bots, roomId = room.Id, teams = room.Team and room.Teams or nil, items = room.Items, hazards = (room :: any).Hazards, twist = (room :: any).Twist and require(Shared:WaitForChild("Config"):WaitForChild("TwistConfig")).today(os.time()).Id or nil, giant = (room :: any).Giant and rooms:takeGiant(room) or nil })
		return m ~= nil
	end,
})

raids = RaidService.new({ net = net, fighters = fighters, match = match, data = data })
farms = FarmService.new({ net = net, fighters = fighters, match = match, data = data })
do -- 対戦中の アイテム
	local items = require(Services:WaitForChild("ItemService")).new({ net = net, fighters = fighters, match = match })
	;(fighters :: any).items = items
	bots.itemGoal = function(f: any, from: Vector3): any
		return items:goal(f, from)
	end
	-- ステージの 仕掛け
	local hazards = require(Services:WaitForChild("HazardService")).new({ net = net, fighters = fighters, match = match })
	bots.danger = function(f: any, from: Vector3): (number?, boolean?)
		return hazards:danger(f, from)
	end
	task.spawn(function()
		while true do
			task.wait(0.05)
			local ok, err = pcall(hazards.tick, hazards)
			if not ok then
				warn("[Hazard] " .. tostring(err))
				task.wait(5)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.1)
			local ok, err = pcall(items.tick, items)
			if not ok then
				warn("[Item] " .. tostring(err))
				task.wait(5)
			end
		end
	end)
end
local practice = PracticeService.new({ fighters = fighters, bots = bots, stages = stages })

-- ロビーの レイドゲートの 看板に きょうの ボスの 顔
task.spawn(function()
	local Art = require(Shared:WaitForChild("Art"))
	while true do
		local gate = stages.lobbyFolder and stages.lobbyFolder:FindFirstChild("RaidGate")
		local sign = gate and gate:FindFirstChild("RaidSign")
		if sign then
			local b = RaidConfig.today(os.time())
			local face = sign:FindFirstChild("Face", true) :: ImageLabel?
			local title = sign:FindFirstChild("Title", true) :: TextLabel?
			if face then
				face.Image = Art.Raid.Key[b.Id] or Art.Raid.Face[b.Id] or Art.Raid.Gate
			end
			if title then
				title.Text = b.Name
			end
		end
		task.wait(60)
	end
end)

local LOBBY, LC, LS = FighterService.lobby()

-- 遠くの 背景を すこし ぼかす（手前の キャラが 見やすく なる）
do
	local Lighting = game:GetService("Lighting")
	if not Lighting:FindFirstChild("HA_DoF") then
		local dof = Instance.new("DepthOfFieldEffect")
		dof.Name = "HA_DoF"
		dof.FocusDistance = 40
		dof.InFocusRadius = 40
		dof.FarIntensity = 0.3
		dof.NearIntensity = 0
		dof.Parent = Lighting
	end
end

-- 進化アバター（見た目と エフェクトだけ。強さは おなじ）を 使うか。evoForce … ストーリーの ステージ7
local function evoOn(plr: Player, f: any, job: string?): any
	local id = job or f.job
	local p: any = data:get(plr)
	local on = EvoConfig.using(p, id)
	if not Mutation.hasEvo(id, on) then
		on = false
	end
	if on == false and f.evoForce == true then
		on = Mutation.hasEvo(id)
	elseif typeof(f.evoForce) == "string" and Mutation.hasEvo(id, f.evoForce) then
		on = f.evoForce -- シーズンの 章：借りて いる 見た目
	end
	f.evo = on or nil
	return on
end

-- ガチャの 見た目そうびを つける（キャラ ＋ わざの 見た目）
local passes: any = nil -- ゲームパス（下で 作る）
local products: any = nil
local function applyLook(plr: Player)
	local p = data:get(plr)
	local f = fighters:get(plr)
	if not p then
		return
	end
	local look = GachaService.look(p)
	if passes and passes:has(plr, "vip") then
		look.vip = "1"
	end
	if isAdmin(plr) then
		look.admin = "1"
	end
	if WeekConfig.crown(p, os.time()) then
		look.crown = "1"
	end
	if f and (f :: any).lend then
		look.metal, look.tone = nil, nil -- 色ちがいは じぶんの タイプの もの
	end
	if f then
		(f :: any).look = look
	end
	if plr.Character then
		Gear.apply(plr.Character, look)
	end
end
-- 週間ランキング：前の 週の ほうび（入った とき・遊んで いる あいだに 週が かわった とき）と 王冠の つけはずし
local crowned: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function settleWeek(plr: Player)
	local r = rank:settle(plr)
	local p = data:get(plr)
	if not p then
		return
	end
	if r then
		net:fire(plr, "ProfileChanged", { Coins = p.Coins, Diamonds = p.Diamonds })
		net:fire(plr, "WeekResult", r)
		task.spawn(function()
			data:save(plr)
		end)
	end
	local cr = clans:settle(plr)
	if cr then
		net:fire(plr, "ProfileChanged", { Coins = p.Coins, Diamonds = p.Diamonds })
		net:fire(plr, "Notice", { fmt = "先週のチームランキング %d位！ ダイヤ +%d、コイン +%d", args = { cr.place, cr.dia, cr.coins } })
		task.spawn(function()
			data:save(plr)
		end)
	end
	local on = WeekConfig.crown(p, os.time())
	local f = fighters:get(plr)
	if on ~= (crowned[plr] == true) and f and f.arena == LOBBY then
		crowned[plr] = on
		applyLook(plr)
	end
end
task.spawn(function()
	while true do
		task.wait(30)
		for _, plr in Players:GetPlayers() do
			task.spawn(settleWeek, plr)
		end
	end
end)

-- 奥義で 全身 へんしん → しばらく つづく → おわったら じぶんの アバターに もどる
local function bossAwake(f: any, on: boolean)
	local char = f.player and f.player.Character
	if char and char.Parent and Mutation.awaken(char, on) then
		net:fireList(fighters:viewers(f.arena), "BossAwake", { id = f.id, boss = f.face, on = on })
	end
end
;(fighters :: any).onUlt = function(f: any, dur: number)
	local plr = f.player
	local char = plr and plr.Character
	if f.face then
		-- ストーリーの ボス：奥義を うちおわったら 覚醒
		task.delay(dur, function()
			if f.powerUntil and not f.dead and not f.out then
				bossAwake(f, true)
			end
		end)
	end
	if f.isBot or not char then
		return
	end
	local m = char:FindFirstChild("Mutation")
	if m and m:GetAttribute("Full") and m:GetAttribute("Job") == f.job then
		return -- もう へんしん中
	end
	Mutation.apply(char, f.job, true, nil, evoOn(plr, f))
	applyLook(plr)
end
-- シーズンの 章だけ、もって いない ミュータントと 見た目を 借りる（きろくの Job は かえない）
local lent: { [any]: string } = setmetatable({}, { __mode = "k" }) :: any
local function swapJob(plr: Player, f: any, id: string)
	fighters:setJob(f, id)
	local char = plr.Character
	if char then
		Mutation.apply(char, id, nil, nil, evoOn(plr, f, id))
		local hum = char:FindFirstChildOfClass("Humanoid")
		local job = JobConfig.get(id)
		if hum and job then
			hum.WalkSpeed = GameConfig.Move.WalkSpeed * job.Speed
		end
	end
	applyLook(plr)
	net:fire(plr, "ProfileChanged", { Job = id })
end
local function lend(plr: Player, p: any, f: any, id: string, skin: string?)
	lent[p] = id
	f.lend, f.evoForce = true, skin or true
	swapJob(plr, f, id)
end
local function unlend(plr: Player, f: any)
	f.lend, f.evoForce = nil, nil
	local p = data:get(plr)
	if p then
		lent[p] = nil
		swapJob(plr, f, p.Job)
	end
end
-- 管理者の イベント（ロビーだけ）：コイン・ダイヤの 雨、攻撃で おちる コイン、みんな 巨大化
do
	local drops = require(Services:WaitForChild("DropService")).new({ net = net, data = data, fighters = fighters, center = LC, stage = LS })
	local DropConfig = require(Shared:WaitForChild("Config"):WaitForChild("DropConfig"))
	local giants: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	local function shrink(plr: any)
		local char = giants[plr] and plr.Character
		giants[plr] = nil
		if char then
			pcall(char.ScaleTo, char, 1)
		end
	end
	local function lobbyPeople(): { any }
		local out = {}
		for plr, f in fighters.byPlayer do
			if f.arena == LOBBY and not f.isBot and plr.Character then
				table.insert(out, plr)
			end
		end
		return out
	end
	local function news(fmt: string, icon: string?)
		net:fireAll("Notice", { fmt = fmt, args = {}, icon = icon })
	end
	-- 雨の あいだ、ロビーが クラブに なる（画面が 見て いる しるし）
	-- HA_Ev_… は 画面の カウント（おわる 時こく）
	local function rain(kind: string, secs: number?, by: string?)
		local s, now, list = secs or DropConfig.RainTime, workspace:GetServerTimeNow(), lobbyPeople()
		workspace:SetAttribute("HA_ClubEnd", math.max(workspace:GetAttribute("HA_ClubEnd") or 0, now + s + DropConfig.ClubTail))
		workspace:SetAttribute("HA_Ev_" .. kind .. "By", by)
		workspace:SetAttribute("HA_Ev_" .. kind, now + s)
		drops:rain(kind, #list, s)
		if by then
			net:fireAll("Notice", { fmt = "%sさんがロビーにコインの雨を降らせた！", args = { by }, icon = "coin" })
		else
			news(kind == "dia" and "ロビーにダイヤの雨！ 拾いに行こう" or "ロビーにコインの雨！ 拾いに行こう", kind)
		end
		for _, plr in list do
			local p = data:get(plr)
			if p then
				drops:tell(plr, p, kind, true)
			end
		end
	end
	admins.act.coin = function(secs: number?)
		rain("coin", secs)
	end
	admins.act.dia = function(secs: number?)
		rain("dia", secs)
	end
	-- じぶんで コインの 雨（ダイヤ）
	admins.ownRain = function(plr: Player): any
		local p, f = data:get(plr), fighters:get(plr)
		if not p then
			return { ok = false, err = "LOADING" }
		elseif not f or f.arena ~= LOBBY then
			return { ok = false, err = "IN_MATCH" }
		elseif p.Diamonds < DropConfig.OwnCost then
			return { ok = false, err = "NO_DIAMONDS" }
		end
		local ends = math.max(workspace:GetAttribute("HA_Ev_coin") or 0, workspace:GetAttribute("HA_Ev_dia") or 0)
		if not DropConfig.ownOk(workspace:GetServerTimeNow(), ends) then
			return { ok = false, err = "RAIN_BUSY" }
		end
		p.Diamonds -= DropConfig.OwnCost
		data:markDirty(plr)
		rain("coin", nil, plr.DisplayName)
		task.spawn(function()
			data:save(plr)
		end)
		return { ok = true, profile = { Diamonds = p.Diamonds } }
	end
	net:on("OwnRain", admins.ownRain)
	admins.sendDrops = function(plr: Player)
		drops:sendTo(plr)
	end
	-- 毎週の 雨（金・土の 夜と 土曜の 朝）。どの サーバーも おなじ 時こくに ふる
	admins.weekly = function(t: number): boolean
		local kind, at = DropConfig.weekly(t)
		if not kind or not at or admins.weekAt == at or t - at > 20 then
			return false
		end
		admins.weekAt = at
		rain(kind)
		return true
	end
	task.spawn(function()
		while true do
			task.wait(1)
			pcall(admins.weekly, os.time())
		end
	end)
	admins.act.giant = function()
		news("ロビーのみんなが巨大化！")
		workspace:SetAttribute("HA_Ev_giant", workspace:GetServerTimeNow() + admins.GiantTime)
		local list = lobbyPeople()
		for _, plr in list do
			if pcall(plr.Character.ScaleTo, plr.Character, 1.7) then
				giants[plr] = true
			end
		end
		task.delay(admins.GiantTime, function()
			for _, plr in list do
				shrink(plr)
			end
		end)
	end
	local lastHit = 0
	;(fighters :: any).onHit = function(att: any, vic: any)
		local plr = vic.player
		if not admins.hit or vic.arena ~= LOBBY or att == vic or att.isBot or vic.isBot or not plr or not isAdmin(plr) then
			return
		end
		local root = fighters:rootOf(vic)
		if root and os.clock() - lastHit > 0.35 then
			lastHit = os.clock()
			drops:burst(root.Position)
		end
	end
	;(fighters :: any).leaveLobby = shrink
	task.spawn(function()
		local n = 0
		while true do
			task.wait(0.1)
			local ok, err = pcall(drops.tick, drops)
			n += 1
			if not ok and n % 100 == 0 then
				warn("[Drop] " .. tostring(err))
			end
		end
	end)
end
-- 最終ステージだけの 進化：ロビーに もどったら もとの 見た目
;(fighters :: any).onArena = function(f: any)
	if f.arena ~= LOBBY and not f.isBot and (fighters :: any).leaveLobby then
		(fighters :: any).leaveLobby(f.player) -- 巨大化は ロビーだけ
	end
	if (f.evoForce or f.lend) and f.arena == LOBBY then
		f.evoForce = nil
		local plr = f.player
		if f.lend then
			unlend(plr, f)
			return
		end
		local char = plr and plr.Character
		if char then
			Mutation.apply(char, f.job, nil, nil, evoOn(plr, f))
			applyLook(plr)
		end
	end
end
;(fighters :: any).onPowerEnd = function(f: any, shed: boolean?)
	local plr = f.player
	local char = plr and plr.Character
	if f.face then
		bossAwake(f, false)
	end
	if f.giant then
		return -- 巨大の 役は 試合の あいだ ずっと 変身した まま
	end
	if f.isBot or not char or not char.Parent then
		return
	end
	local function back()
		if plr.Character == char and char.Parent and not f.powerUntil then
			Mutation.apply(char, f.job, nil, nil, evoOn(plr, f))
			applyLook(plr)
		end
	end
	if shed then
		-- 画面の ほうで ピカッと 光って われる → その しゅんかんに もとの アバターへ
		net:fireList(fighters:viewers(f.arena), "PowerEnd", { id = f.id, job = f.job })
		task.delay(JobConfig.Ult.Shed, back)
	else
		back()
	end
end

-- 巨大戦の 巨大ミュータント：全身 へんしん ＋ からだが 大きく なる
do
	local GiantConfig = require(Shared:WaitForChild("Config"):WaitForChild("GiantConfig"))
	local function look(f: any, grow: boolean)
		local plr = f.player
		local char = plr and plr.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum then
			return
		end
		if not f.isBot then
			Mutation.apply(char, f.job, true, nil, evoOn(plr, f))
			applyLook(plr)
		elseif not char:GetAttribute("HA_Giant") then
			hum.WalkSpeed *= GiantConfig.Speed
		end
		char:SetAttribute("HA_Giant", GiantConfig.Reach)
		if grow then
			net:fireList(fighters:viewers(f.arena), "GiantFx", { kind = "grow", id = f.id, job = f.job })
		end
		local root = char:FindFirstChild("HumanoidRootPart")
		local n = grow and 5 or 1
		local old = 1
		for i = 1, n do
			if not f.giant or plr.Character ~= char or not char.Parent then
				return
			end
			local k = 1 + (GiantConfig.Scale - 1) * i / n
			pcall(char.ScaleTo, char, k)
			if root then
				root.CFrame += Vector3.new(0, 3 * (k - old), 0)
			end
			old = k
			if i < n then
				task.wait(GiantConfig.GrowTime / n)
			end
		end
	end
	match.giantLook = look
	match.onGiant = function(f: any, on: boolean, wait: number)
		if on then
			task.delay(wait, function()
				if f.giant then
					look(f, true)
				end
			end)
			return
		end
		local plr = f.player
		local char = plr and plr.Character
		if f.isBot or not char then
			return
		end
		char:SetAttribute("HA_Giant", nil)
		pcall(char.ScaleTo, char, 1)
		Mutation.apply(char, f.job, nil, nil, evoOn(plr, f))
		applyLook(plr)
	end
end

-- キャラの じゅんび（毎回 出るたび）
local function setupCharacter(plr: Player, char: Model)
	local f = fighters:get(plr)
	char:SetAttribute("FighterId", plr.UserId)
	local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
	if hum then
		hum.BreakJointsOnDeath = false
		hum.RequiresNeck = false
		hum.UseJumpPower = true
		hum.JumpPower = GameConfig.Move.JumpPower
		local job = f and JobConfig.get(f.job)
		hum.WalkSpeed = GameConfig.Move.WalkSpeed * (job and job.Speed or 1)
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
	char:WaitForChild("HumanoidRootPart", 10)
	for _, d in char:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = "Fighters"
		end
	end
	char.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") then
			d.CollisionGroup = "Fighters"
		end
	end)
	-- アバターの そうび（アクセサリー）が つき おわるまで まつ。
	-- つく まえに 体を うごかすと、そうびが その場に のこって 落ちる
	if not plr:HasAppearanceLoaded() then
		local done = false
		local cn = plr.CharacterAppearanceLoaded:Connect(function()
			done = true
		end)
		local t0 = os.clock()
		while not done and os.clock() - t0 < 8 and char.Parent do
			task.wait(0.1)
		end
		cn:Disconnect()
	end
	task.wait(0.1)
	if plr.Character ~= char then
		return
	end
	local prof = data:get(plr)
	if prof then
		CosmeticConfig.applyAura(char, prof.Aura)
		PetConfig.wear(char, prof)
	end
	if f then
		Mutation.apply(char, f.job, nil, nil, evoOn(plr, f))
		applyLook(plr)
		if (f :: any).giant then
			match.giantLook(f, false)
		end
		task.defer(function()
			if fighters:get(plr) == f and not f.out then
				fighters:respawn(f)
			end
		end)
	end
end

local function profileView(p: any)
	MissionConfig.roll(p, os.time())
	SeasonPassConfig.roll(p, os.time())
	return { Pets = p.Pets, Skins = p.Skins, SkinOn = p.SkinOn, Pass = p.Pass, Mission = p.Mission, Coins = p.Coins, Diamonds = p.Diamonds, NewYear = p.NewYear, Offer = p.Offer, Daily = p.Daily, Job = lent[p] or p.Job, OwnedJobs = p.OwnedJobs, Stats = p.Stats, Aura = p.Aura, OwnedAuras = p.OwnedAuras, Number = p.Number, OwnedNumbers = p.OwnedNumbers, Settings = p.Settings, Tutorial = p.Tutorial, Intro = p.Intro, Guide = p.Guide, GuideJob = p.GuideJob, Story = p.Story, StoryHard = p.StoryHard, StoryVH = p.StoryVH, Stars = p.Stars, Quests = p.Quests, Drop = p.Drop, Gacha = p.Gacha, GachaDay = GachaConfig.day(os.time()), Raid = p.Raid, Farm = p.Farm, Rank = p.Rank, OwnedEvo = p.OwnedEvo, EvoOn = p.EvoOn, Mastery = p.Mastery }
end

-- ゲームパス：買ったら すぐ、もっている人は 入ったときに 見た目を わたす
passes = PassService.new({
	data = data,
	onGrant = function(plr: Player, pass: any, newAura: string?, first: boolean)
		local p = data:get(plr)
		if newAura and p then
			p.Aura = newAura
			data:markDirty(plr)
			if plr.Character then
				CosmeticConfig.applyAura(plr.Character, newAura)
			end
		end
		applyLook(plr)
		if p then
			net:fire(plr, "ProfileChanged", profileView(p))
		end
		if newAura then
			net:fire(plr, "Notice", "オーラをゲット！")
		end
	end,
})
passes:bind()

-- ダイヤ：購入 と、報酬つきの 追加プレイ
products = ProductService.new({
	data = data,
	onGrant = function(plr: Player, pack: any)
		local p = data:get(plr)
		if p then
			net:fire(plr, "ProfileChanged", { Diamonds = p.Diamonds })
			net:fire(plr, "Notice", { fmt = "ダイヤを%d個 手に入れた！", args = { pack.Amount }, icon = "dia" })
		end
	end,
})
products:bind()
local reEvo: (Player, string) -> ()
products.onSkin = function(plr: Player, sk: any, new: boolean)
	local p = data:get(plr)
	if p then
		net:fire(plr, "ProfileChanged", { Diamonds = p.Diamonds, Skins = p.Skins, SkinOn = p.SkinOn, EvoOn = p.EvoOn })
		if new then
			reEvo(plr, sk.Job)
			net:fire(plr, "Notice", { fmt = "「%s」を手に入れた！", args = { sk.Name }, icon = "gift", tr = 1 })
		else
			net:fire(plr, "Notice", { fmt = "ダイヤを%d個 手に入れた！", args = { require(Shared.Config.OfferConfig).Back }, icon = "dia" })
		end
	end
end
-- 進化アバター：見た目だけ。ロビーと 練習部屋では すぐ きがえる（しあい中は つぎの 復活から）
function reEvo(plr: Player, id: string)
	local f = fighters:get(plr)
	if f and f.job == id and (f.arena == LOBBY or practice:has(plr)) and plr.Character then
		-- 奥義の あとの へんしん中は、へんしんした まま 見た目だけ かえる
		Mutation.apply(plr.Character, id, (f :: any).powerUntil ~= nil or nil, nil, evoOn(plr, f))
		applyLook(plr)
	end
end
net:on("BuyEvo", function(plr, id: string)
	local p = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	local sk = EvoConfig.skin(id)
	if not Mutation.hasEvo(sk and sk.Job or id, sk and sk.Id or nil) then
		return { ok = false, err = "BAD_ITEM" }
	end
	local ok, err = EvoConfig.buy(p, id)
	if not ok then
		return { ok = false, err = err }
	end
	data:markDirty(plr)
	task.spawn(function()
		data:save(plr)
	end)
	reEvo(plr, sk and sk.Job or id)
	return { ok = true, profile = { Diamonds = p.Diamonds, OwnedEvo = p.OwnedEvo, EvoOn = p.EvoOn, Skins = p.Skins, SkinOn = p.SkinOn } }
end)
-- フレンドに 進化アバターを おくる（おなじ サーバーに いる フレンドだけ）
do
	local function isFriend(a: Player, b: Player): boolean
		local ok, r = pcall(function()
			return a:IsFriendsWith(b.UserId)
		end)
		return ok and r == true
	end
	admins.isFriend = isFriend
	admins.giftList = function(plr: Player, id: string): any
		local out = {}
		for _, o in game:GetService("Players"):GetPlayers() do
			local q = o ~= plr and data:get(o)
			if q and #out < 30 and admins.isFriend(plr, o) then
				table.insert(out, { uid = tostring(o.UserId), name = o.DisplayName, has = q.OwnedEvo[id] == true or q.Skins[id] == true })
			end
		end
		return { ok = true, list = out }
	end
	admins.gift = function(plr: Player, id: string, o: any): any
		local sk: any = EvoConfig.skin(id)
		if not data:get(plr) then
			return { ok = false, err = "LOADING" }
		elseif not Mutation.hasEvo(sk and sk.Job or id, sk and sk.Id or nil) then
			return { ok = false, err = "BAD_ITEM" }
		elseif not o or o == plr or not admins.isFriend(plr, o) then
			return { ok = false, err = "FRIEND_GONE" }
		end
		local p, q = data:get(plr), data:get(o) -- フレンドの 確認で まつので、ここで とりなおす
		if not p or not q then
			return { ok = false, err = "FRIEND_GONE" }
		end
		for _, x in { plr, o } do -- 保存できない 状態の 人が いたら やめる（ダイヤだけ へる・ふえるを ふせぐ）
			local ss = data.sessions[x]
			if ss and (ss.saveBlocked or ss.released) then
				return { ok = false, err = "LOADING" }
			end
		end
		local ok, err = EvoConfig.gift(p, q, id)
		if not ok then
			return { ok = false, err = err }
		end
		for _, x in { o, plr } do
			data:markDirty(x)
			task.spawn(function()
				data:save(x)
			end)
		end
		reEvo(o, sk and sk.Job or id)
		net:fire(o, "ProfileChanged", { OwnedEvo = q.OwnedEvo, EvoOn = q.EvoOn, Skins = q.Skins, SkinOn = q.SkinOn })
		net:fire(o, "Notice", { fmt = "%sさんから進化アバター「%s」が届いた！", args = { plr.DisplayName, (sk or EvoConfig.get(id) :: any).Name }, tr = 2 })
		return { ok = true, profile = { Diamonds = p.Diamonds } }
	end
	net:on("GiftList", admins.giftList)
	net:on("GiftEvo", function(plr, id: string, uid: string)
		return admins.gift(plr, id, game:GetService("Players"):GetPlayerByUserId(tonumber(uid) or 0))
	end)
end
net:on("EquipEvo", function(plr, id: string, on: boolean)
	local p: any = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	if not EvoConfig.wear(p, id, on) then
		return { ok = false, err = "BAD_ITEM" }
	end
	data:markDirty(plr)
	local sk = EvoConfig.skin(id)
	reEvo(plr, sk and sk.Job or id)
	return { ok = true, profile = { OwnedEvo = p.OwnedEvo, EvoOn = p.EvoOn, SkinOn = p.SkinOn } }
end)
-- シーズンパス
net:on("PassBuy", function(plr)
	local p: any = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	local ok, err = SeasonPassConfig.buy(p, os.time())
	if not ok then
		return { ok = false, err = err }
	end
	data:markDirty(plr)
	task.spawn(function()
		data:save(plr)
	end)
	local sn = SeasonPassConfig.byId(p.Pass.Season)
	local sk = sn and EvoConfig.skin(sn.Skin)
	if sk then
		reEvo(plr, sk.Job)
	end
	return { ok = true, profile = profileView(p) }
end)
net:on("PassClaim", function(plr, lane: string, tier: number)
	local p: any = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	SeasonPassConfig.roll(p, os.time())
	if lane == "all" then
		if #SeasonPassConfig.claimAll(p) == 0 then
			return { ok = false, err = "NOT_YET" }
		end
	else
		local ok, err = SeasonPassConfig.claim(p, lane, tier, os.time())
		if not ok then
			return { ok = false, err = err }
		end
	end
	data:markDirty(plr)
	return { ok = true, profile = profileView(p) }
end)
-- 熟練度：称号・色ちがいを つける（もう つけて いれば はずす）
net:on("MasteryEquip", function(plr, job: string, kind: string, lv: number)
	local p: any = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	local s = p.Mastery
	if kind == "Title" and MasteryConfig.canTitle(s, job, lv) then
		local on = s.Title and s.Title.Job == job and s.Title.Lv == lv
		s.Title = not on and { Job = job, Lv = lv } or nil
	elseif kind == "Pose" and MasteryConfig.canPose(s, job) then
		s.Pose[job] = not s.Pose[job] or nil
	else
		local c = kind == "Color" and MasteryConfig.Reward[lv] and MasteryConfig.Reward[lv].Color
		if not c or not MasteryConfig.canColor(s, job, c) then
			return { ok = false, err = "BAD_ITEM" }
		end
		s.Color[job] = s.Color[job] ~= c and c or nil
	end
	data:markDirty(plr)
	local f = fighters:get(plr)
	if kind == "Color" and f and f.job == job and f.arena == LOBBY and plr.Character then
		-- 色を もとに もどしてから つけなおす
		Mutation.apply(plr.Character, job, nil, nil, evoOn(plr, f, job))
	end
	applyLook(plr)
	return { ok = true, profile = { Mastery = s } }
end)
net:on("BuyRun", function(plr, kind: string)
	local p = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	if products:randomLimited(plr) then
		return { ok = false, err = "REGION" }
	end
	local ok, err = DiamondConfig.buy(p, kind, os.time())
	if not ok then
		return { ok = false, err = err }
	end
	data:markDirty(plr)
	task.spawn(function()
		data:save(plr)
	end)
	return { ok = true, profile = { Diamonds = p.Diamonds, Daily = p.Daily } }
end)

-- ランキング（プレイヤー一覧の となりに 出る）
local function setupStats(plr: Player, p: any)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local w = Instance.new("IntValue")
	w.Name = "勝ち"
	w.Value = p.Stats.Wins
	w.Parent = ls
	local k = Instance.new("IntValue")
	k.Name = "KO"
	k.Value = p.Stats.KOs
	k.Parent = ls
	local b = Instance.new("IntValue")
	b.Name = "BP"
	b.Value = p.Rank and p.Rank.BP or 0
	b.Parent = ls
	ls.Parent = plr
end

refreshStats = function(plr: Player)
	local p = data:get(plr)
	local ls = plr:FindFirstChild("leaderstats")
	if p and ls then
		local w = ls:FindFirstChild("勝ち") :: IntValue?
		local k = ls:FindFirstChild("KO") :: IntValue?
		if w then
			w.Value = p.Stats.Wins
		end
		if k then
			k.Value = p.Stats.KOs
		end
		local b = ls:FindFirstChild("BP") :: IntValue?
		if b then
			b.Value = p.Rank and p.Rank.BP or 0
		end
	end
end

-- 管理者（ゲームの 持ち主）は ミュータントと 進化アバターを ぜんぶ つかえる
-- あたらしく 開いた ものが あれば true。wear … 頭・背中・KO演出などの 見た目そうびも（管理者だけ）
local function unlockAll(prof: any, wear: boolean?): boolean
	local new = false
	local function open(t: any, id: string)
		if not t[id] then
			t[id] = true
			new = true
		end
	end
	for _, j in JobConfig.List do
		open(prof.OwnedJobs, j.Id)
	end
	for _, e in EvoConfig.List do
		if Mutation.hasEvo(e.Id) then
			open(prof.OwnedEvo, e.Id)
		end
	end
	for _, sk in EvoConfig.Skins do
		open(prof.Skins, sk.Id)
	end
	if wear then
		if prof.Pets then
			for _, d in PetConfig.List do
				open(prof.Pets.Own, d.Id)
				if (prof.Pets.Xp[d.Id] or 0) < PetConfig.Need[PetConfig.Max] then -- 進化した すがたも 見られる
					prof.Pets.Xp[d.Id] = PetConfig.Need[PetConfig.Max]
					new = true
				end
			end
		end
		for _, a in CosmeticConfig.Auras do
			open(prof.OwnedAuras, a.Id)
		end
		for _, n in CosmeticConfig.Numbers do
			open(prof.OwnedNumbers, n.Id)
		end
		for _, list in { GachaConfig.Items, GachaConfig.Pass, GachaConfig.Extra, GachaConfig.Shop } do
			for _, it in list :: { any } do
				if table.find(GachaConfig.Slots, it.Kind) and not prof.Gacha.Owned[it.Id] then
					prof.Gacha.Owned[it.Id] = 1
					new = true
				end
			end
		end
	end
	return new
end

-- 管理者の しるし・メニュー・ぜんぶ 解放を つける／はずす（解放した ものは 外しても のこる）
local function syncAdmin(plr: Player)
	-- 全開放の プレゼント（持ち主が えらんだ 人。管理者には ならない）
	local gp = admins:gifted(plr.UserId) and data:get(plr)
	if gp and unlockAll(gp) then
		data:markDirty(plr)
		net:fire(plr, "ProfileChanged", { OwnedJobs = gp.OwnedJobs, OwnedEvo = gp.OwnedEvo, EvoOn = gp.EvoOn, Skins = gp.Skins, SkinOn = gp.SkinOn })
		net:fire(plr, "Notice", { fmt = "プレゼント！ 全キャラと全アバターが使えるようになったよ", args = {}, icon = "gift" })
	end
	local on = isAdmin(plr) or nil
	if plr:GetAttribute("HA_Admin") == on then
		return
	end
	local p = data:get(plr)
	if not p then
		return -- よみこみの あとで
	end
	plr:SetAttribute("HA_Admin", on)
	if on then
		unlockAll(p, true)
		data:markDirty(plr)
		net:fire(plr, "ProfileChanged", {
			OwnedJobs = p.OwnedJobs,
			OwnedEvo = p.OwnedEvo,
			EvoOn = p.EvoOn,
			Skins = p.Skins,
			SkinOn = p.SkinOn,
			Pets = p.Pets,
			OwnedAuras = p.OwnedAuras,
			OwnedNumbers = p.OwnedNumbers,
			Gacha = p.Gacha,
		})
	end
	applyLook(plr)
end
admins.onChange = function()
	for _, plr in Players:GetPlayers() do
		task.spawn(syncAdmin, plr)
	end
end
admins:start()
net:on("AdminDo", function(plr, act: string, a: string?, all: boolean?)
	return admins:run(plr, act, a, all)
end)

local function onPlayerAdded(plr: Player)
	if fighters:get(plr) then
		return
	end
	if diagLogJoin then
		diagLogJoin(plr)
	end
	-- セーブの よみこみを またずに すぐ たたかえるように する
	local f = fighters:add(plr, GameConfig.DefaultJob, LOBBY, LC, LS)
	f.spawnIndex = math.random(1, 4)
	plr.CharacterAdded:Connect(function(char)
		setupCharacter(plr, char)
	end)
	if plr.Character then
		task.spawn(setupCharacter, plr, plr.Character)
	end
	task.spawn(function()
		admins:refresh()
	end)
	local sess = data:load(plr)
	if not sess or not plr.Parent then
		return
	end
	local prof = sess.profile
	if prof.Offer.At == 0 then
		prof.Offer.At = os.time() -- はじめて 遊んだ とき（ここから 3日。オフラインでも すすむ）
		data:markDirty(plr)
	end
	if isAdmin(plr) then
		unlockAll(prof, true)
		plr:SetAttribute("HA_Admin", true)
	end
	-- 新しい シーズン：前の ランクの ほうび
	local seasonReward = rank:touch(prof)
	if seasonReward then
		data:markDirty(plr)
	end
	setupStats(plr, prof)
	if fighters:get(plr) == f and f.job ~= prof.Job and f.arena == LOBBY then
		fighters:setJob(f, prof.Job)
		local char = plr.Character
		if char then
			Mutation.apply(char, f.job, nil, nil, evoOn(plr, f))
			local hum = char:FindFirstChildOfClass("Humanoid")
			local job = JobConfig.get(f.job)
			if hum and job then
				hum.WalkSpeed = GameConfig.Move.WalkSpeed * job.Speed
			end
		end
	end
	if plr.Character then
		CosmeticConfig.applyAura(plr.Character, prof.Aura)
		PetConfig.wear(plr.Character, prof)
	end
	plr:SetAttribute("HA_Num", prof.Number)
	applyLook(plr)
	net:fire(plr, "ProfileChanged", profileView(prof))
	admins.sendDrops(plr)
	task.spawn(syncAdmin, plr) -- 全開放の プレゼントが とどいて いれば わたす
	task.spawn(settleWeek, plr)
	if seasonReward then
		local sid = tostring(seasonReward.season)
		net:fire(plr, "Notice", { fmt = "シーズン %s 終了！ %s の報酬 +%d コイン", args = { string.sub(sid, 1, 4) .. "/" .. string.sub(sid, 5), seasonReward.name, seasonReward.coins } })
	end
	-- ランダムの 有料アイテムを 売れるか（たまごの 画面が 見る）
	task.spawn(function()
		plr:SetAttribute("HA_EggPick", products:randomLimited(plr))
	end)
	-- ゲームパス（見た目）を しらべる
	task.spawn(function()
		passes:check(plr)
	end)
	-- 友だちが 来たら おたがいに しらせる（いっしょに 遊ぶと ボーナス）
	for _, other in Players:GetPlayers() do
		if other ~= plr then
			task.spawn(function()
				local ok, fr = pcall(isFriends, plr, other)
				if ok and fr and plr.Parent and other.Parent then
					local fmt = "友だちの%sが来た！ いっしょに遊ぶとコイン+25%%"
					net:fire(other, "Notice", { fmt = fmt, args = { plr.DisplayName } })
					net:fire(plr, "Notice", { fmt = fmt, args = { other.DisplayName } })
				end
			end)
		end
	end
end
Players.PlayerAdded:Connect(onPlayerAdded)

Players.PlayerRemoving:Connect(function(plr)
	passes:remove(plr)
	raids:leave(plr)
	farms:leave(plr)
	rooms:leave(plr, true)
	practice:drop(plr)
	match:leave(plr)
	fighters:remove(plr)
	net:forget(plr)
	task.spawn(function()
		data:unload(plr)
	end)
end)

----------------------------------------------------------------- リモート
net:on("GetProfile", function(plr)
	local p = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	return { ok = true, profile = profileView(p) }
end)

-- タイプを かえる（ほぞん ＋ 見た目 ＋ はやさ）
applyJob = function(plr: Player, p: any, f: any, id: string)
	p.Job = id
	data:markDirty(plr)
	swapJob(plr, f, id)
end

net:on("SelectJob", function(plr, id: string)
	local p = data:get(plr)
	local f = fighters:get(plr)
	if not p or not f then
		return { ok = false, err = "LOADING" }
	end
	if not JobConfig.get(id) or not p.OwnedJobs[id] then
		return { ok = false, err = "BAD_JOB" }
	end
	if f.arena ~= LOBBY and not practice:has(plr) then
		return { ok = false, err = "IN_MATCH" }
	end
	if f.lend then -- テストプレイ中に じぶんの タイプを えらんだ
		f.lend, lent[p] = nil, nil
	end
	applyJob(plr, p, f, id)
	return { ok = true, profile = profileView(p) }
end)

----------------------------------------------------------------- クエスト
net:on("ClaimQuest", function(plr, id: string)
	local p = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	local q = QuestConfig.get(id)
	if not q then
		return { ok = false, err = "BAD_QUEST" }
	end
	if p.Quests[q.Id] then
		return { ok = false, err = "CLAIMED" }
	end
	if QuestConfig.progress(p, q.Kind) < q.Goal then
		return { ok = false, err = "NOT_DONE" }
	end
	p.Quests[q.Id] = true
	p.Coins += q.Reward
	data:markDirty(plr)
	return { ok = true, reward = q.Reward, profile = profileView(p) }
end)

-- ログインボーナス・今日のミッション
net:on("ClaimDaily", function(plr, id: string)
	local p = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	if id == "newyear" then -- お年玉（1月1日〜3日）
		local dia, err = EventConfig.claim(p, EventConfig.clock())
		if not dia then
			return { ok = false, err = err }
		end
		data:markDirty(plr)
		return { ok = true, diamonds = dia, profile = profileView(p) }
	end
	local got, why = MissionConfig.claim(p, id, os.time())
	if not got then
		return { ok = false, err = why }
	end
	data:markDirty(plr)
	passGain(plr, p, SeasonPassConfig.Mission)
	return { ok = true, reward = got, profile = profileView(p) }
end)
-- 遊んで いる あいだに 0時を すぎたら、新しい ミッションを しらせる
task.spawn(function()
	while true do
		task.wait(15)
		for _, plr in Players:GetPlayers() do
			local p = data:get(plr)
			if p and MissionConfig.roll(p, os.time()) then
				net:fire(plr, "ProfileChanged", { Mission = p.Mission })
			end
		end
	end
end)

----------------------------------------------------------------- ストーリー
local STORY_SLOT0 = 10 -- ストーリー用の 会場（へやの 会場と かぶらない）
net:on("StoryStart", function(plr, chapterId: string, n: number, diffId: number?)
	local p = data:get(plr)
	local f = fighters:get(plr)
	if not p or not f then
		return { ok = false, err = "LOADING" }
	end
	local c = StoryConfig.get(chapterId)
	local st = StoryConfig.stage(chapterId, n)
	if not c or not st then
		return { ok = false, err = "BAD_STAGE" }
	end
	-- ガチャの 目玉キャラ・仲間の 章は、その キャラを もっている 人だけ
	if not StoryConfig.canPlay(c, p.OwnedJobs) then
		return { ok = false, err = "CHAPTER_LOCKED" }
	end
	local diff = DiffConfig.id(diffId)
	local D = DiffConfig.get(diff).Story
	if not DiffConfig.storyOpen(p, diff, c.Id, n) then
		return { ok = false, err = "STAGE_LOCKED" }
	end
	if f.arena ~= LOBBY or match:matchOf(plr) then
		return { ok = false, err = "IN_MATCH" }
	end
	if rooms and rooms:roomOf(plr) then
		rooms:leave(plr, true)
	end
	match:leaveQueue(plr)
	raids:leave(plr)
	farms:leave(plr)
	-- その ミュータントで たたかう
	if not c.Season and p.Job ~= c.Id and p.OwnedJobs[c.Id] then
		applyJob(plr, p, f, c.Id)
	end
	local slot = nil
	for i = STORY_SLOT0 + 1, STORY_SLOT0 + 40 do
		if not match.matches[i] then
			slot = i
			break
		end
	end
	if not slot then
		return { ok = false, err = "FULL" }
	end
	local foes = {}
	for _, fo in st.Foes do
		local jc = JobConfig.get(fo.Job)
		local bc = BossConfig.get((fo :: any).Model)
		local nm = bc and bc.Name or jc and jc.Name or fo.Job
		table.insert(foes, {
			Job = fo.Job,
			Skill = math.clamp(fo.Skill * D.SkillMul + D.SkillAdd, 0.04, 1),
			Stocks = diff == 1 and math.min(fo.Stocks, D.FoeStocks) or math.min(3, math.max(fo.Stocks, D.FoeStocks - (fo.Boss and 0 or 1))),
			Boss = fo.Boss,
			Model = bc and bc.Id or nil,
			Name = fo.Boss and nm or (nm .. "兵"),
		})
	end
	if c.Season then
		lend(plr, p, f, c.Job or c.Id, c.Skin)
	end
	local tutor = GuideConfig.isTutor(p, c.Id, n, diff) or nil
	local m = match:start({ plr }, {
		slot = slot,
		tutor = tutor,
		stageId = st.Stage,
		size = 1 + #foes,
		foes = foes,
		playerStocks = D.PlayerStocks,
		foeDamage = D.FoeDamage,
		foeLaunch = D.FoeLaunch,
		playerLaunch = D.PlayerLaunch,
		time = tutor and 600 or StoryConfig.Time,
		title = ("%s %d. %s"):format(c.Title, n, st.Title),
		story = { chapter = c.Id, stage = n, player = plr, diff = diff },
		diff = diff,
	})
	if not m then
		if f.lend then
			unlend(plr, f)
		end
		return { ok = false, err = "FULL" }
	end
	-- 最終ステージ：もって いなくても 進化した すがたで たたかう（強さは おなじ）
	if n == #c.Stages and not c.Season and Mutation.hasEvo(f.job) then
		f.evoForce = true
		if plr.Character then
			Mutation.apply(plr.Character, f.job, nil, nil, evoOn(plr, f))
			applyLook(plr)
		end
		net:fire(plr, "EvoIntro", { job = f.job })
	end
	return { ok = true, profile = profileView(p) }
end)

local function roomCall(fn)
	return function(plr, ...)
		if not fighters:get(plr) then
			return { ok = false, err = "LOADING" }
		end
		local ok, err = fn(plr, ...)
		return { ok = ok == true, err = err }
	end
end
-- 試合中・リザルト中は へやに 入れない（練習部屋からは OK）
local function busyInMatch(plr: Player): boolean
	local f = fighters:get(plr)
	return match:matchOf(plr) ~= nil or (f ~= nil and f.arena ~= LOBBY and not practice:has(plr))
end
net:on("GetRooms", function()
	return { ok = true, rooms = rooms:list() }
end)
net:on("RoomCreate", roomCall(function(plr, id, stageId, max, useBots, diff, team, items, giant, hazards, twist)
	if busyInMatch(plr) then
		return false, "IN_MATCH"
	end
	raids:leave(plr)
	farms:leave(plr)
	match:leaveQueue(plr)
	local ok, err = rooms:create(plr, id, stageId, max, useBots, diff, team, items, giant, hazards, twist)
	if ok then
		practice:leave(plr)
	end
	return ok, err
end))
net:on("RoomJoin", roomCall(function(plr, id)
	if busyInMatch(plr) then
		return false, "IN_MATCH"
	end
	raids:leave(plr)
	farms:leave(plr)
	match:leaveQueue(plr)
	local ok, err = rooms:join(plr, id)
	if ok then
		practice:leave(plr) -- 練習中に 招待で 入った
	end
	return ok, err
end))
-- よべる 人の 一覧（いま なにを しているか）
local function personState(q: Player): string
	local f = fighters:get(q)
	if not f then
		return "loading"
	elseif practice:has(q) then
		return "practice"
	elseif f.arena ~= LOBBY or match:matchOf(q) then
		return "match"
	end
	local r = rooms:roomOf(q)
	return r and "room" or "free"
end
net:on("RoomPeople", function(plr)
	local out = {}
	local mine = rooms:roomOf(plr)
	for _, q in Players:GetPlayers() do
		if q ~= plr then
			local st = personState(q)
			if mine and rooms:roomOf(q) == mine then
				st = "here"
			end
			table.insert(out, { id = q.UserId, name = q.DisplayName, state = st })
		end
	end
	return { ok = true, people = out }
end)
net:on("RoomInvite", roomCall(function(plr, id)
	return rooms:invite(plr, Players:GetPlayerByUserId(id), os.clock(), function(q)
		local s = personState(q)
		return s == "free" or s == "room" or s == "practice"
	end)
end))
net:on("RoomLeave", roomCall(function(plr)
	return rooms:leave(plr)
end))
net:on("RoomReady", roomCall(function(plr, on)
	return rooms:setReady(plr, on)
end))
net:on("RoomTeam", roomCall(function(plr, t)
	return rooms:setTeam(plr, t)
end))
net:on("RoomStart", roomCall(function(plr)
	return rooms:start(plr)
end))

----------------------------------------------------------------- すぐ遊ぶ（NPCで うめて すぐ 対戦）
net:on("QuickPlay", function(plr, on: boolean)
	local f = fighters:get(plr)
	if not data:get(plr) or not f then
		return { ok = false, err = "LOADING" }
	end
	if not on then
		match:leaveQueue(plr)
		return { ok = true, inQueue = false }
	end
	if f.arena ~= LOBBY or match:matchOf(plr) then
		return { ok = false, err = "IN_MATCH" }
	end
	if rooms and rooms:roomOf(plr) then
		rooms:leave(plr, true)
	end
	raids:leave(plr)
	farms:leave(plr)
	local ok, err = match:join(plr)
	return { ok = ok, err = err, inQueue = ok }
end)

----------------------------------------------------------------- 練習部屋（いつでも 入れる）
-- テストプレイ：練習部屋の あいだだけ その タイプに なる（きろくは かえない。出ると onArena で もどる）
local function trial(plr: Player, f: any, id: string)
	local p: any = data:get(plr)
	if id ~= p.Job then
		lent[p] = id
		f.lend = true
		swapJob(plr, f, id)
	elseif f.lend then
		unlend(plr, f)
	end
end
net:on("Practice", function(plr, on: boolean, job: string?)
	local f = fighters:get(plr)
	if not f then
		return { ok = false, err = "LOADING" }
	end
	if not on then
		return { ok = practice:leave(plr) }
	end
	local jc: any = job and JobConfig.get(job)
	if job and (not jc or jc.Soon or not data:get(plr)) then
		return { ok = false, err = "BAD_JOB" }
	end
	if practice:has(plr) then
		if job then
			trial(plr, f, job)
		end
		return { ok = true }
	end
	if f.arena ~= LOBBY or match:matchOf(plr) then
		return { ok = false, err = "IN_MATCH" }
	end
	rooms:leave(plr, true)
	raids:leave(plr)
	farms:leave(plr)
	match:leaveQueue(plr)
	local ok, err = practice:enter(plr)
	if ok and job then
		trial(plr, f, job)
	end
	return { ok = ok, err = err }
end)
net:on("PracticeSet", function(plr, act: string, n: number?)
	local ok, err = practice:set(plr, act, n)
	return { ok = ok, err = err }
end)

----------------------------------------------------------------- ランク戦
net:on("GetRanking", function(plr)
	if not data:get(plr) then
		return { ok = false, err = "LOADING" }
	end
	return { ok = true, info = rank:info(plr) }
end)

-- チーム
do
	local function reply(plr: Player, ok: boolean, err: string?): any
		local p = data:get(plr)
		if ok and p then
			net:fire(plr, "ProfileChanged", { Coins = p.Coins })
			task.spawn(function()
				data:save(plr)
			end)
		end
		return { ok = ok, err = err, info = ok and clans:info(plr) or nil }
	end
	net:on("ClanInfo", function(plr)
		local i = clans:info(plr)
		return { ok = i ~= nil, err = i == nil and "LOADING" or nil, info = i }
	end)
	net:on("ClanCreate", function(plr, name: string, emb: string, col: number)
		return reply(plr, clans:create(plr, name, emb, col))
	end)
	net:on("ClanJoin", function(plr, code: string)
		return reply(plr, clans:join(plr, code))
	end)
	net:on("ClanLeave", function(plr)
		return reply(plr, clans:leave(plr))
	end)
	net:on("ClanKick", function(plr, uid: number)
		return reply(plr, clans:kick(plr, uid))
	end)
end

----------------------------------------------------------------- レイド
net:on("RaidInfo", function(plr)
	if not data:get(plr) then
		return { ok = false, err = "LOADING" }
	end
	return { ok = true, info = raids:info(plr) }
end)
net:on("RaidJoin", function(plr, on: boolean)
	if not data:get(plr) or not fighters:get(plr) then
		return { ok = false, err = "LOADING" }
	end
	if on then
		if rooms and rooms:roomOf(plr) then
			rooms:leave(plr, true)
		end
		match:leaveQueue(plr)
		farms:leave(plr)
		local ok, err = raids:join(plr)
		return { ok = ok, err = err, info = raids:info(plr) }
	end
	raids:leave(plr)
	return { ok = true, info = raids:info(plr) }
end)

----------------------------------------------------------------- スライム・ラッシュ（コインかせぎ）
net:on("FarmInfo", function(plr)
	if not data:get(plr) then
		return { ok = false, err = "LOADING" }
	end
	return { ok = true, info = farms:info(plr) }
end)
net:on("FarmJoin", function(plr, on: boolean)
	if not data:get(plr) or not fighters:get(plr) then
		return { ok = false, err = "LOADING" }
	end
	if on then
		if rooms and rooms:roomOf(plr) then
			rooms:leave(plr, true)
		end
		match:leaveQueue(plr)
		raids:leave(plr)
		local ok, err = farms:join(plr)
		return { ok = ok, err = err, info = farms:info(plr) }
	end
	farms:leave(plr)
	return { ok = true, info = farms:info(plr) }
end)

net:on("BuyAura", function(plr, id: string)
	local p = data:get(plr)
	local a = CosmeticConfig.aura(id)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	if not a or a.Gacha then
		return { ok = false, err = "BAD_ITEM" }
	end
	if a.Pass then
		-- Robux の パスで だけ 手に入る（コインでは かえない）
		return { ok = false, err = "NEED_PASS" }
	end
	if p.OwnedAuras[id] then
		return { ok = false, err = "OWNED" }
	end
	if a.Medal then
		-- レイド限定：メダルで こうかん
		if p.Raid.Medals < a.Medal then
			return { ok = false, err = "NO_MEDALS" }
		end
		p.Raid.Medals -= a.Medal
	elseif p.Coins < a.Price then
		return { ok = false, err = "NO_COINS" }
	else
		p.Coins -= a.Price
	end
	p.OwnedAuras[id] = true
	p.Aura = id
	data:markDirty(plr)
	if plr.Character then
		CosmeticConfig.applyAura(plr.Character, id)
	end
	return { ok = true, profile = profileView(p) }
end)

net:on("EquipAura", function(plr, id: string)
	local p = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	if not CosmeticConfig.aura(id) or not p.OwnedAuras[id] then
		return { ok = false, err = "NOT_OWNED" }
	end
	p.Aura = id
	data:markDirty(plr)
	if plr.Character then
		CosmeticConfig.applyAura(plr.Character, id)
	end
	return { ok = true, profile = profileView(p) }
end)

-- ％の 数字の きせかえ
net:on("BuyNumber", function(plr, id: string)
	local p = data:get(plr)
	local n = CosmeticConfig.number(id)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	if not n or n.Gacha then
		return { ok = false, err = "BAD_ITEM" }
	end
	if n.Pass then
		return { ok = false, err = "NEED_PASS" }
	end
	if p.OwnedNumbers[id] then
		return { ok = false, err = "OWNED" }
	end
	if n.Medal then
		if p.Raid.Medals < n.Medal then
			return { ok = false, err = "NO_MEDALS" }
		end
		p.Raid.Medals -= n.Medal
	elseif p.Coins < n.Price then
		return { ok = false, err = "NO_COINS" }
	else
		p.Coins -= n.Price
	end
	p.OwnedNumbers[id] = true
	p.Number = id
	data:markDirty(plr)
	plr:SetAttribute("HA_Num", id)
	return { ok = true, profile = profileView(p) }
end)

net:on("EquipNumber", function(plr, id: string)
	local p = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	if not CosmeticConfig.number(id) or not p.OwnedNumbers[id] then
		return { ok = false, err = "NOT_OWNED" }
	end
	p.Number = id
	data:markDirty(plr)
	plr:SetAttribute("HA_Num", id)
	return { ok = true, profile = profileView(p) }
end)

----------------------------------------------------------------- ガチャ
local function gachaReply(plr: Player, p: any, ok: boolean, res: any)
	if not ok then
		return { ok = false, err = res }
	end
	data:markDirty(plr)
	-- ★5 は サーバーの みんなに おしらせ
	for _, r in res do
		local it = GachaConfig.get(r.id)
		if it and it.Rarity >= 5 then
			net:fireAll("GachaNews", { name = plr.DisplayName, id = it.Id, userId = plr.UserId })
		end
		if it and it.Kind == "aura" and r.new and p.Aura == "none" then
			p.Aura = it.Ref
			if plr.Character then
				CosmeticConfig.applyAura(plr.Character, p.Aura)
			end
		end
	end
	applyLook(plr)
	return { ok = true, results = res, profile = profileView(p) }
end

net:on("GachaPull", function(plr, mode: string, banner: string?)
	local p = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	local ok, res = gacha:pull(p, mode, banner, p.Guide == 2 and mode == "free")
	if ok then
		GuideConfig.advance(p, "gacha")
	end
	return gachaReply(plr, p, ok, res)
end)

net:on("GachaPity", function(plr, id: string)
	local p = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	local ok, res = gacha:claimPity(p, id)
	return gachaReply(plr, p, ok, res)
end)

net:on("GachaEquip", function(plr, slot: string, id: string)
	local p = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	local ok, err = gacha:equip(p, slot, id)
	if not ok then
		return { ok = false, err = err }
	end
	data:markDirty(plr)
	applyLook(plr)
	return { ok = true, profile = profileView(p) }
end)

-- コインショップ：KO演出 と 日替わり 3品。買ったら すぐ つける
net:on("ShopBuy", function(plr, id: string)
	local p = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	local ok, res = gacha:buy(p, id)
	if not ok then
		return { ok = false, err = res }
	end
	if res.Kind == "aura" and plr.Character then
		CosmeticConfig.applyAura(plr.Character, p.Aura)
	elseif res.Kind == "num" then
		plr:SetAttribute("HA_Num", p.Number)
	end
	data:markDirty(plr)
	applyLook(plr)
	return { ok = true, profile = profileView(p) }
end)

-- はじめての道：オープニングで えらんだ キャラで はじめる
net:on("GuideStart", function(plr, job: string)
	local p = data:get(plr)
	local f = fighters:get(plr)
	if not p or not f then
		return { ok = false, err = "LOADING" }
	end
	if not GuideConfig.start(p, job) then
		return { ok = false, err = "BAD_JOB" }
	end
	if p.Job ~= job then
		applyJob(plr, p, f, job)
	end
	data:markDirty(plr)
	return { ok = true, profile = profileView(p) }
end)

net:on("OfferSeen", function(plr)
	local p = data:get(plr)
	if p and not p.Offer.Seen then
		p.Offer.Seen = true
		data:markDirty(plr)
	end
	return { ok = p ~= nil }
end)
net:on("NewsSeen", function(plr)
	local p = data:get(plr)
	if p and p.Offer.News ~= require(Shared.Config.OfferConfig).News then
		p.Offer.News = require(Shared.Config.OfferConfig).News
		data:markDirty(plr)
	end
	return { ok = p ~= nil }
end)

-- オープニングを さいごまで 見た（スキップも ふくむ）
net:on("IntroDone", function(plr)
	local p = data:get(plr)
	if p and not p.Intro then
		p.Intro = true
		data:markDirty(plr)
	end
	return { ok = p ~= nil }
end)

-- さいごの 案内（友だちを さそう 画面を ひらいた）
net:on("GuideFriend", function(plr)
	local ok = guide(plr, "friend")
	if ok then
		applyLook(plr) -- 称号
	end
	return { ok = ok }
end)

-- ペット：つれて いく・コインで むかえる・ほかの 人の ペットを 見るか
net:on("PetEquip", function(plr, id: string)
	local p = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	local ok, err = PetConfig.equip(p, id)
	if not ok then
		return { ok = false, err = err }
	end
	data:markDirty(plr)
	PetConfig.wear(plr.Character, p)
	return { ok = true, profile = { Pets = p.Pets } }
end)
net:on("PetBuy", function(plr, id: string)
	local p = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	local ok, err = PetConfig.buy(p, id)
	if not ok then
		return { ok = false, err = err }
	end
	data:markDirty(plr)
	PetConfig.wear(plr.Character, p)
	return { ok = true, profile = { Pets = p.Pets, Coins = p.Coins } }
end)
local petRng = Random.new()
net:on("PetEgg", function(plr, id: string, pick: string)
	local limited = products:randomLimited(plr) -- まつ ことが あるので 先に
	local p = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	local ok, err = PetConfig.buyEgg(p, id, pick, limited)
	if not ok then
		return { ok = false, err = err }
	end
	data:markDirty(plr)
	task.spawn(function()
		data:save(plr)
	end)
	return { ok = true, profile = { Pets = p.Pets, Coins = p.Coins, Diamonds = p.Diamonds } }
end)
net:on("PetHatch", function(plr)
	local p = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	local ok, r = PetConfig.hatch(p, petRng:NextNumber())
	if not ok then
		return { ok = false, err = r }
	end
	data:markDirty(plr)
	task.spawn(function()
		data:save(plr)
	end)
	PetConfig.wear(plr.Character, p)
	return { ok = true, pet = r, profile = { Pets = p.Pets } }
end)
net:on("PetStroke", function(plr)
	local p = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	local ok, a, b = PetConfig.stroke(p, GachaConfig.day(os.time()))
	if not ok then
		return { ok = false }
	end
	data:markDirty(plr)
	if b and a and b > a then
		PetConfig.wear(plr.Character, p)
		net:fire(plr, "PetUp", { id = p.Pets.On, lv = b })
	end
	return { ok = true, profile = { Pets = p.Pets } }
end)
-- 進化した ペットに 乗る。ロビーを 出たら おりる
net:on("PetRide", function(plr, on: boolean)
	local p, f, char = data:get(plr), fighters:get(plr), plr.Character
	if not p or not f or not char then
		return { ok = false, err = "LOADING" }
	end
	local ok, err = PetConfig.ride(char, p, f.arena == LOBBY and match:matchOf(plr) == nil, on)
	return { ok = ok, err = err }
end)
task.spawn(function()
	while true do
		task.wait(0.4)
		for _, plr in game:GetService("Players"):GetPlayers() do
			local c, f = plr.Character, fighters:get(plr)
			if c and c:GetAttribute("HA_Ride") and (not f or f.arena ~= LOBBY) then
				c:SetAttribute("HA_Ride", nil)
			end
		end
	end
end)
net:on("SetPets", function(plr, on: boolean)
	local p = data:get(plr)
	if p then
		p.Settings.Pets = on
		data:markDirty(plr)
	end
	return { ok = p ~= nil }
end)

net:on("SetCam3D", function(plr, on: boolean)
	local p = data:get(plr)
	if p then
		p.Settings.Cam3D = on
		data:markDirty(plr)
	end
	return { ok = p ~= nil }
end)

net:on("SetShake", function(plr, on: boolean)
	local p = data:get(plr)
	if p then
		p.Settings.Shake = on
		data:markDirty(plr)
	end
	return { ok = p ~= nil }
end)

net:on("SetMusic", function(plr, on: boolean)
	local p = data:get(plr)
	if p then
		p.Settings.Music = on
		data:markDirty(plr)
	end
	return { ok = p ~= nil }
end)

-- ひみつの コード（サーバーだけが 知っている）。全開放は 管理者メニューの プレゼントで わたす
local CODES: { [string]: string } = {
	["OSHOGATSU"] = "EVENT", -- 持ち主だけ：お正月と 週末の 見た目を ためす（もらえる ものは ない）
	["HAJIMETE"] = "GUIDE", -- 持ち主だけ：はじめての 人の ながれを もう一度 ためす
}
local function redeem(plr: Player, code: string): any
	local p = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	local key = string.upper((code:gsub("%s", "")))
	local kind = CODES[key]
	if kind == "GUIDE" and (isAdmin(plr)) then
		p.Guide, p.GuideJob, p.Intro = 0, "", false
		data:markDirty(plr)
		return { ok = true, kind = kind }
	end
	if kind == "EVENT" and (isAdmin(plr)) then
		return { ok = true, kind = kind }
	end
	return { ok = false, err = "BAD_CODE" }
end
net:on("RedeemCode", redeem)

net:on("TutorialDone", function(plr)
	local p = data:get(plr)
	if p and not p.Tutorial then
		p.Tutorial = true
		data:markDirty(plr)
	end
	return { ok = p ~= nil }
end)

-- しんだん：作者（または 属性 HA_Debug の 人）にだけ サーバーの 判定を 見せる
local stepErr: string? = nil
local stepErrN = 0
local function isDebug(plr: Player): boolean
	-- 画面の しんだん表示は 属性 HA_Debug を つけた 人だけ（ふだんは 出さない）
	return plr:GetAttribute("HA_Debug") == true
end

-- しんだんログ：本番サーバーの ようすを DataStore に のこす（さいごの 60件）
local diagStore = DataStoreService:GetDataStore("HA_Diag")
local diagLog: { string } = {}
local diagDirty = false
local diagAtk: { [Player]: number } = {}
local function diag(msg: string)
	table.insert(diagLog, ("%d v%d %s"):format(os.time(), game.PlaceVersion, msg))
	while #diagLog > 60 do
		table.remove(diagLog, 1)
	end
	diagDirty = true
end
task.spawn(function()
	while true do
		task.wait(8)
		if diagDirty then
			diagDirty = false
			local copy = table.clone(diagLog)
			pcall(function()
				diagStore:SetAsync("log_" .. string.sub(game.JobId, 1, 8), { job = game.JobId, t = os.time(), log = copy })
				diagStore:SetAsync("latest", { job = game.JobId, t = os.time(), log = copy })
			end)
		end
	end
end)
net.onReject = function(plr: Player, name: string, why: string)
	if name ~= "ClientLog" then
		diag(("REJECT %d %s %s"):format(plr.UserId, name, why))
	end
end
net:on("ClientLog", function(plr, text: string)
	diag(("CLIENT %d %s"):format(plr.UserId, text))
end)
diag("server start")
local diagHits = 0
local origHit = fighters._hit
fighters._hit = function(selfF, att, vic, mv, at, facing, now)
	diagHits += 1
	if diagHits <= 30 then
		diag(("HIT %s -> %s pct=%s"):format(tostring(att.name), tostring(vic.name), tostring(vic.pct)))
	end
	return origHit(selfF, att, vic, mv, at, facing, now)
end
diagLogJoin = function(plr: Player)
	diag(("JOIN %d"):format(plr.UserId))
end

match.sigOf = function(f: any): boolean?
	local p: any = not f.isBot and data:get(f.player)
	return p and p.Mastery.Pose[f.job] or nil
end
fighters.canPose = function(plr: any, job: string): boolean
	local p: any = data:get(plr)
	return p ~= nil and MasteryConfig.canPose(p.Mastery, job)
end
net:on("DoEmote", function(plr, id: string)
	local ok, why = fighters:emote(plr, id)
	return { ok = ok, err = why }
end)

-- 空中ジャンプの 見た目を ほかの 人へ（ふわふわ タイプだけ）
net:on("ResultsOk", function(plr)
	match:ackResults(plr)
end)

net:on("QuitMatch", function(plr)
	if not fighters:get(plr) then
		return { ok = false, err = "LOADING" }
	end
	if practice:leave(plr) then
		return { ok = true }
	end
	local ok = match:quit(plr)
	return { ok = ok, err = (not ok) and "NOT_IN_MATCH" or nil }
end)
net:on("LeaveSpectate", function(plr)
	match:leaveSpectate(plr)
end)

net:on("AirJump", function(plr)
	local f = fighters:get(plr)
	local jc = f and JobConfig.get(f.job)
	if not f or not jc or not jc.Float or f.dead then
		return
	end
	local list = {}
	for _, p in fighters:viewers(f.arena) do
		if p ~= plr then
			table.insert(list, p)
		end
	end
	net:fireList(list, "AirJumpFx", { id = f.id, job = f.job })
end)

net:on("Guard", function(plr, on: boolean)
	fighters:guard(plr, on)
end)

net:on("Attack", function(plr, key: string, facing: number, seq: number)
	local ok, why = fighters:attack(plr, key, facing, seq)
	diagAtk[plr] = (diagAtk[plr] or 0) + 1
	if diagAtk[plr] <= 40 then
		local f = fighters:get(plr)
		local root = f and fighters:rootOf(f)
		local best = math.huge
		if f and root then
			for _, v in fighters.byPlayer do
				local r = v ~= f and v.arena == f.arena and fighters:rootOf(v)
				if r then
					best = math.min(best, (r.Position - root.Position).Magnitude)
				end
			end
		end
		diag(("ATK %d %s f=%s seq=%s ok=%s %s job=%s arena=%s pos=%s near=%.1f stepErr=%d %s"):format(plr.UserId, key, tostring(facing), tostring(seq), tostring(ok), tostring(why or ""),
			f and f.job or "nil", tostring(f and f.arena), root and tostring(root.Position) or "nil", best, stepErrN, stepErr or ""))
	end
	if isDebug(plr) then
		local f = fighters:get(plr)
		local root = f and fighters:rootOf(f)
		local best, bestName = math.huge, "-"
		if f and root then
			for _, v in fighters.byPlayer do
				local r = v ~= f and v.arena == f.arena and fighters:rootOf(v)
				if r then
					local d = (r.Position - root.Position).Magnitude
					if d < best then
						best, bestName = d, v.name
					end
				end
			end
		end
		net:fire(plr, "Dbg", ("%s %s %s | job=%s arena=%s | srv=%s | near=%s %.1f | stepErr=%d %s"):format(
			key, tostring(ok), tostring(why or ""), f and f.job or "nil", tostring(f and f.arena), root and ("%.1f,%.1f,%.1f"):format(root.Position.X, root.Position.Y, root.Position.Z) or "nil",
			bestName, best, stepErrN, stepErr or ""))
	end
end)

----------------------------------------------------------------- ロビーの 練習人形
for i = 1, GameConfig.Bots.Dummies do
	local d = bots:create(JobConfig.List[i].Id, true)
	local f = fighters:add(d, d.job, LOBBY, LC, LS)
	f.dummy = true
	f.spawnIndex = 2 + i
	fighters:respawn(f, i == 1 and 3 or 4)
	local root = d.Character and d.Character:FindFirstChild("HumanoidRootPart")
	if root then
		-- 人形は すこし はなれた ところ
		local xs = StageConfig.Lobby.Dummies or { -30, 30 }
		local x = xs[(i - 1) % #xs + 1]
		;(root :: BasePart).CFrame = CFrame.new(LC + Vector3.new(x, 4, 0))
	end
end

----------------------------------------------------------------- まいフレーム
local qAcc = 0
RunService.Heartbeat:Connect(function(dt)
	local okS, eS = pcall(fighters.step, fighters, dt)
	if not okS then
		stepErrN += 1
		stepErr = tostring(eS):sub(1, 160)
		if stepErrN % 300 == 1 then
			warn("[Fighter] step error: " .. stepErr)
			diag("STEPERR " .. stepErr)
		end
	end
	bots:step()
	local okR, eR = pcall(raids.tick, raids, dt)
	if not okR then
		stepErrN += 1
		stepErr = "raid: " .. tostring(eR):sub(1, 150)
	end
	local okF, eF = pcall(farms.tick, farms, dt)
	if not okF then
		stepErrN += 1
		stepErr = "farm: " .. tostring(eF):sub(1, 150)
	end
	local okP, eP = pcall(practice.tick, practice)
	if not okP then
		stepErrN += 1
		stepErr = "practice: " .. tostring(eP):sub(1, 150)
	end
	local okM, eM = pcall(match.tick, match)
	if not okM then
		stepErrN += 1
		stepErr = "match: " .. tostring(eM):sub(1, 150)
	end
	qAcc += dt
	if qAcc >= 0.25 then
		qAcc = 0
		rooms:flush()
	end
end)

-- 自動保存
task.spawn(function()
	while true do
		task.wait(GameConfig.Data.AutoSave)
		for _, plr in Players:GetPlayers() do
			task.spawn(function()
				data:save(plr)
			end)
		end
	end
end)

game:BindToClose(function()
	if RunService:IsStudio() then
		return
	end
	data:saveAll(true)
end)

-- スクリプトより 先に 入っていた 人
for _, plr in Players:GetPlayers() do
	task.spawn(onPlayerAdded, plr)
end
