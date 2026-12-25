-- ServerInit の 中の ローカル変数（fighters など）を つかって ためす
local out = {}
local function log(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring((select(i, ...))) end table.insert(out, table.concat(t, " ")) end
local __fire, __fireList = net.fire, net.fireList
function net:fire(plr, ...) if typeof(plr) == "Instance" then return __fire(self, plr, ...) end end
function net:fireList(list, ...) local l = {} for _, p in list do if typeof(p) == "Instance" then table.insert(l, p) end end return __fireList(self, l, ...) end
local rig = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
rig.Parent = workspace
local P = { UserId = 4242, Name = "P", DisplayName = "P", Parent = game, Character = rig, FindFirstChild = function() return nil end }
local f = fighters:add(P, "beast", LOBBY, LC, LS)
fighters:respawn(f, 1)
task.wait(3.2)
local dummy
for _, v in fighters.byPlayer do if v.dummy then dummy = v break end end
log("dummy", dummy and dummy.name, dummy and dummy.dead, dummy and dummy.arena)
local dr = fighters:rootOf(dummy)
log("dummy root", dr and dr.Position)
local pr = rig.HumanoidRootPart
pr.Anchored = true
pr.CFrame = CFrame.new(dr.Position + Vector3.new(2.5, 0, 0))
task.wait(0.4)
for i, key in { "attack", "side", "attack" } do
	local ok, why = fighters:attack(P, key, -1, i)
	task.wait(0.8)
	log("atk", key, ok, why, "pct", dummy.pct, "vel", dr.AssemblyLinearVelocity)
end
-- 練習部屋：本物の サーバーの まわりで
pr.Anchored = false
log("practice", practice:enter(P), f.arena, "stage", workspace:FindFirstChild("Practice", true) ~= nil)
practice:set(P, "mode", 3)
task.wait(1)
local pd = practice.who[P].dummy
local top, low = -1e9, 1e9
for _ = 1, 20 do task.wait(0.1); local y = fighters:rootOf(pd).Position.Y; top = math.max(top, y); low = math.min(low, y) end
log("practice jump", top - low, "meter", f.meter, "me y", pr.Position.Y)
practice:set(P, "mode", 1)
task.wait(1.5)
practice:set(P, "reset")
task.wait(0.3)
log("practice atk", fighters:attack(P, "side", f.facing, 50))
task.wait(0.7)
log("practice pct", pd.pct, "guard", pd.guard)
log("practice leave", practice:leave(P), f.arena)
-- ベリーハードの レイドと スライム
local m = raids:start({ P }, "gigarock", nil, 3)
log("raid vh hp", m and m.raid.boss.raidBoss.maxHp, "enrage", m and m.raid.cfg.Enrage)
task.wait(9)
log("raid state", m and m.state, "err", stepErrN, stepErr)
match:quit(P)
task.wait(0.5)
local m2 = farms:start({ P }, nil, 3)
task.wait(7)
log("farm vh", m2 and m2.state, "diff", m2 and m2.diff, "err", stepErrN, stepErr)
match:quit(P)
task.wait(0.5)
-- はじめての ストーリー1：立って いる 敵 → 当てると うごく。落ちても 負けない
do
	local tm = match:start({ P }, { slot = 30, tutor = true, stageId = "lab", size = 2, foes = { { Job = "flame", Skill = 0.05, Stocks = 1, Name = "x" } }, foeDamage = 0.5, foeLaunch = 1.4, time = 600, story = { chapter = "beast", stage = 1, player = P, diff = 1 } })
	task.wait(5)
	local bot = tm.bots[1]
	local bf = fighters:get(bot)
	local a0, k0 = bot.ai, bf.kbMul
	match:onKO(f)
	log("tutor", a0 == "dummy" and k0 < 1 and f.stocks == nil and not f.out and tm.state == "fight" and "good" or "BAD", a0, k0, f.stocks, f.out, tm.state)
	f.dealt = 30
	task.wait(0.3)
	log("tutor wakes", bot.ai == nil and bf.kbMul > 2 and "good" or "BAD", bot.ai, bf.kbMul)
	match:quit(P)
	task.wait(0.5)
end
-- ストーリーの ほうびは ダイヤ（はじめて だけ）・管理者は アバター ぜんぶ
do
	local prof = { Coins = 10, Diamonds = 1, OwnedJobs = {}, OwnedEvo = {}, Skins = {}, Story = { beast = 2 }, StoryHard = {}, StoryVH = {}, Stars = { moon1 = "10300" } }
	local get0, save0, dirty0 = data.get, data.save, data.markDirty
	data.get = function(s, p) if p == P then return prof end return get0(s, p) end
	data.save = function(s, p) if p == P then return true end return save0(s, p) end
	data.markDirty = function(s, p) if p ~= P then return dirty0(s, p) end end
	local function clear(stage, diff) return match.onStory({ story = { chapter = "beast", stage = stage, player = P, diff = diff } }, { { player = P, out = false } }) end
	local a, b, c = clear(3, 1), clear(3, 1), clear(1, 3)
	log((a.diamonds == 7 and a.unlock == "plant" and b.diamonds == 0 and c.diamonds == 5 and prof.Diamonds == 13 and prof.Coins == 10) and "story diamonds good" or "FAIL story diamonds", prof.Diamonds, prof.Coins)
	-- 月影の章：もって いなくても 忍を 借りる → おわったら じぶんの タイプに もどる
	do
		local SP = require(game:GetService("ReplicatedStorage").Shared.Config.SeasonPassConfig)
		prof.Job, prof.Pass, prof.OwnedJobs.beast = "beast", { Season = 1, Xp = 0, Paid = false, Got = {} }, true
		fighters:setJob(f, "beast")
		lend(P, prof, f, "shadow", "moon")
		local j1, e1, v1 = f.job, f.evo, lent[prof]
		local mu = P.Character and P.Character:FindFirstChild("Mutation")
		local s1 = mu and mu:GetAttribute("Skin")
		unlend(P, f)
		-- テストプレイ：もって いない タイプも 練習部屋の あいだだけ
		do
			local own0 = prof.OwnedJobs.ice
			prof.OwnedJobs.ice = nil
			local ar = f.arena
			f.arena = "practice"
			trial(P, f, "ice")
			local a1, a2 = f.job, prof.Job
			trial(P, f, "beast")
			local a3, a4 = f.job, f.lend
			trial(P, f, "ice")
			f.arena = LOBBY
			;(fighters :: any).onArena(f)
			log((a1 == "ice" and a2 == "beast" and a3 == "beast" and not a4 and f.job == "beast" and not f.lend and not lent[prof] and prof.OwnedJobs.ice == nil) and "test play good" or "FAIL test play", a1, a2, a3, a4, f.job)
			f.arena, prof.OwnedJobs.ice = ar, own0
		end
		log((prof.Job == "beast" and j1 == "shadow" and e1 == "moon" and v1 == "shadow" and f.job == "beast" and not f.evo and not lent[prof] and not f.evoForce) and "moon lend good" or "FAIL moon lend", j1, e1, s1, f.job)
		prof.Story.moon = 4
		local r = match.onStory({ story = { chapter = "moon", stage = 5, player = P, diff = 1 } }, { { player = P, out = false, falls = 1, kos = 2 } })
		log((r.diamonds == 17 and r.stars == 2 and prof.Stars.moon1 == "10302" and prof.Story.moon == 5 and (r.pass == 60) and (not SP.season(os.time()) or prof.Pass.Xp == 60)) and "moon reward good" or "FAIL moon reward", r.diamonds, prof.Pass.Xp)
	end
	table.clear(prof.OwnedEvo); table.clear(prof.Skins); table.clear(prof.OwnedJobs)
	local bad = redeem(P, "NOPE")
	local none = next(prof.OwnedEvo) == nil
	local old = redeem(P, " mutant-all-open ") -- やめた コードは もう きかない
	local shut = not old.ok and next(prof.OwnedEvo) == nil
	local uid = tostring(P.UserId)
	admins.gifts[uid] = "P"
	if typeof(P) == "table" and not rawget(P, "GetAttribute") then P.GetAttribute = function() return nil end end
	syncAdmin(P)
	admins.gifts[uid] = nil
	local res = { ok = shut }
	local n, nj = 0, 0
	for _ in prof.OwnedEvo do n += 1 end
	for _ in prof.OwnedJobs do nj += 1 end
	log((not bad.ok and none and res.ok and n == #JobConfig.List and nj == #JobConfig.List and prof.Skins.moon and prof.Skins.moong) and "gift opens all good" or "FAIL gift opens all", n, nj)
	-- 管理者は 見た目そうびも ぜんぶ（プレゼントの 人は キャラと アバターだけ）
	do
		local g0 = prof.Gacha
		prof.Gacha, prof.OwnedAuras, prof.OwnedNumbers = { Owned = {} }, {}, {}
		local own = prof.Gacha.Owned
		local before = own.c_helmet == nil or own.p_hat == nil
		unlockAll(prof, true)
		local miss = {}
		for _, list in { GachaConfig.Items, GachaConfig.Pass, GachaConfig.Extra, GachaConfig.Shop } do
			for _, it in list do
				if table.find(GachaConfig.Slots, it.Kind) and not own[it.Id] then table.insert(miss, it.Id) end
				if it.Kind == "aura" and not prof.OwnedAuras[it.Ref] then table.insert(miss, it.Id) end
				if it.Kind == "num" and not prof.OwnedNumbers[it.Ref] then table.insert(miss, it.Id) end
			end
		end
		log((before and #miss == 0 and not unlockAll(prof, true)) and "admin wears all good" or "FAIL admin wears all", before, table.concat(miss, ","))
		prof.Gacha, prof.OwnedAuras, prof.OwnedNumbers = g0, nil, nil
	end
	-- 練習部屋：タイプも 見た目も その場で かわる（へんしん中は へんしんの まま）
	do
		local arena, max = f.arena, f.powerUntil
		local function mu() local m = P.Character:FindFirstChild("Mutation") return m and m:GetAttribute("Job"), m and m:GetAttribute("Evo") == true, m and m:GetAttribute("Full") == true end
		prof.EvoOn, prof.SkinOn = prof.EvoOn or {}, prof.SkinOn or {}
		applyJob(P, prof, f, "beast")
		practice.who[P] = { f = f }
		f.arena = "practice"
		EvoConfig.wear(prof, "beast", true); reEvo(P, "beast")
		local j1, e1 = mu()
		EvoConfig.wear(prof, "beast", false); reEvo(P, "beast")
		local _, e2 = mu()
		applyJob(P, prof, f, "flame")
		local j3 = mu()
		f.powerUntil = os.clock() + 9
		EvoConfig.wear(prof, "flame", true); reEvo(P, "flame")
		local _, e4, full = mu()
		f.powerUntil = max
		practice.who[P] = nil
		EvoConfig.wear(prof, "flame", false); reEvo(P, "flame")
		local _, e5 = mu()
		f.arena = arena
		log((j1 == "beast" and e1 and not e2 and j3 == "flame" and e4 and full and e5) and "practice look good" or "FAIL practice look", j1, e1, e2, j3, e4, full, e5)
	end
	log(n == #JobConfig.List and "owner avatars good" or "FAIL owner avatars", n)
	data.get, data.save, data.markDirty = get0, save0, dirty0
end
-- 管理者の イベント：雨＋クラブ・巨大化・攻撃で コイン
local DropConfigT = require(game:GetService("ReplicatedStorage").Shared.Config.DropConfig)
do
	local own = { UserId = 11694137373, Name = "O", DisplayName = "O" }
	f.arena = LOBBY
	pr.Anchored = true
	pr.CFrame = CFrame.new(LC + Vector3.new(60, 4, 0))
	local sent = {}
	local fa0 = net.fireAll
	function net:fireAll(n, d) sent[n] = d; return fa0(self, n, d) end
	local no = admins:run({ UserId = 5, Name = "x", DisplayName = "x" }, "coin")
	local r1 = admins:run(own, "coin")
	local left = (workspace:GetAttribute("HA_ClubEnd") or 0) - workspace:GetServerTimeNow()
	log(not no.ok and r1.ok and sent.Drops and #sent.Drops > 30 and left > 30 and "admin rain good" or "FAIL admin rain", no.err, r1.ok, sent.Drops and #sent.Drops, left)
	do
		local at = 1798207200 + 300
		workspace:SetAttribute("HA_Ev_dia", nil)
		sent.Drops = nil
		local a1, a2, a3 = admins.weekly(at + 2), admins.weekly(at + 3), admins.weekly(at + 100000)
		local ev = workspace:GetAttribute("HA_Ev_dia")
		log(a1 and not a2 and not a3 and sent.Drops and sent.Drops[1][2] == "dia" and ev and ev - workspace:GetServerTimeNow() > 25 and "weekly rain good" or "FAIL weekly rain", a1, a2, a3, ev)
		admins.sendDrops(P)
	end
	do -- じぶんの 雨・フレンドへ プレゼント
		local get0, save0, dirty0, list0, ok0 = data.get, data.save, data.markDirty, admins.isFriend, DropConfigT.ownOk
		local A = { Diamonds = 350, OwnedEvo = {}, EvoOn = {}, SkinOn = {}, Drop = nil, Coins = 0 }
		local B = { Diamonds = 0, OwnedEvo = {}, EvoOn = {}, SkinOn = {}, Drop = nil, Coins = 0 }
		local Q = { UserId = 77, Name = "Q", DisplayName = "Q" }
		function data:get(x) return x == P and A or x == Q and B or nil end
		function data:save() end
		function data:markDirty() end
		workspace:SetAttribute("HA_Ev_coin", nil); workspace:SetAttribute("HA_Ev_dia", nil)
		DropConfigT.ownOk = function(t, ends) return t >= ends end -- 時こくに よらず しらべる
		sent.Drops = nil
		local r1 = admins.ownRain(P)
		local by = workspace:GetAttribute("HA_Ev_coinBy")
		local r2 = admins.ownRain(P)
		log(r1.ok and A.Diamonds == 320 and by == P.DisplayName and sent.Drops and #sent.Drops > 30 and sent.Notice.args[1] == P.DisplayName and not r2.ok and r2.err == "RAIN_BUSY" and "own rain good" or "FAIL own rain", r1.err, A.Diamonds, by, r2.err)
		admins.isFriend = function() return false end
		local g0 = admins.gift(P, "beast", Q)
		admins.isFriend = function() return true end
		local g1 = admins.gift(P, "beast", Q)
		local g2 = admins.gift(P, "beast", Q)
		log(g0.err == "FRIEND_GONE" and g1.ok and A.Diamonds == 20 and B.OwnedEvo.beast and g2.err == "FRIEND_OWNED" and admins.gift(P, "flame", Q).err == "NO_DIAMONDS" and admins.gift(P, "flame", P).err == "FRIEND_GONE" and "gift good" or "FAIL gift", g0.err, g1.err, A.Diamonds, g2.err)
		DropConfigT.ownOk, admins.isFriend = ok0, list0
		data.get, data.save, data.markDirty = get0, save0, dirty0
		workspace:SetAttribute("HA_Ev_coin", nil); workspace:SetAttribute("HA_Ev_coinBy", nil)
	end
	local r2 = admins:run(own, "giant")
	local big = rig:GetScale()
	fighters.leaveLobby(P)
	log(r2.ok and big > 1.6 and math.abs(rig:GetScale() - 1) < 0.01 and "admin giant good" or "FAIL admin giant", r2.ok, big, rig:GetScale())
	sent.Drops = nil
	admins.list["4242"] = "P"
	fighters.onHit({ isBot = false }, f)
	local off = sent.Drops
	admins:run(own, "hit")
	fighters.onHit({ isBot = true }, f)
	local bot = sent.Drops
	fighters.onHit({ isBot = false }, f)
	log(not off and not bot and sent.Drops and #sent.Drops >= 2 and "admin hit good" or "FAIL admin hit", off, bot, sent.Drops and #sent.Drops)
	admins:run(own, "hit")
	admins.list["4242"] = nil
	net.fireAll = nil
	pr.Anchored = false
end
-- 巨大戦：人が 巨大に なり、おわると もとの 大きさ・見た目に もどる
do
	if match:matchOf(P) then match:leaveSpectate(P); match:quit(P); match:ackResults(P) end
	local f = fighters:get(P)
	local mg = match:start({ P }, { slot = 2, stageId = "lab", size = 4, bots = true, giant = { plr = P } })
	task.wait(4)
	local ch = P.Character
	local mu = ch and ch:FindFirstChild("Mutation")
	local big, full, reach = ch and ch:GetScale(), mu and mu:GetAttribute("Full"), ch and ch:GetAttribute("HA_Giant")
	f.powerFrom, f.powerUntil = 0, 1
	task.wait(0.4)
	local still = ch:FindFirstChild("Mutation") and ch.Mutation:GetAttribute("Full")
	local q = match:quit(P)
	match:ackResults(P)
	task.wait(0.3)
	-- NPC が 巨大の とき（P は 3人の がわ）
	local m2 = match:start({ P }, { slot = 3, stageId = "lab", size = 4, bots = true, giant = {} })
	task.wait(4)
	local bot = m2 and m2.giant.boss
	local bs = bot and bot.player.Character and bot.player.Character:GetScale()
	match:quit(P)
	match:ackResults(P)
	task.wait(0.3)
	log(mg and big == 2 and full == true and reach and still == true and q and math.abs(ch:GetScale() - 1) < 0.01 and ch:GetAttribute("HA_Giant") == nil and not (ch.Mutation:GetAttribute("Full")) and bot ~= f and bs == 2 and "giant good" or "FAIL giant", mg ~= nil, big, full, reach, still, q, ch and ch:GetScale(), bot ~= f, bs, stepErr)
end
-- ストーリーの ボス：奥義の あと 覚醒 → 時間で もどる
do
	local m3 = match:start({ P }, { slot = 11, stageId = "rock", size = 2, foes = { { Job = "rock", Skill = 0.1, Stocks = 1, Boss = true, Model = "bastion", Name = "B" } }, playerStocks = 5, time = 240, story = { chapter = "beast", stage = 7, player = P, diff = 1 } })
	local bf
	for _, v in m3 and m3.fighters or {} do if v.isBot then bf = v end end
	task.wait(7)
	local ch = bf and bf.player.Character
	local mu = ch and ch:FindFirstChild("Mutation")
	log("boss", m3 and m3.state, bf and bf.face, "meter", bf and bf.meter, "scale", ch and ch:GetScale(), mu and mu:GetAttribute("Boss"))
	if bf then
		bf.meter = 100
		bf.busyUntil = 0
		local ok, why = fighters:attack(bf.player, "ult", bf.facing, 900)
		task.wait(1)
		log("boss mid ult", ok, why, mu:GetAttribute("Awake"))
		task.wait(3.5)
		log("boss awake", mu:GetAttribute("Awake"), ch:GetScale(), "power", bf.powerUntil ~= nil, "y", ch.HumanoidRootPart.Position.Y)
		if bf.powerUntil then bf.powerUntil = 0 end
		task.wait(0.5)
		log("boss back", mu:GetAttribute("Awake"), ch:GetScale(), bf.powerUntil, "err", stepErrN, stepErr)
	end
end
for _, e in __logErr do log("ERR", e:sub(1, 300)) end
return table.concat(out, "\n")
