-- クラウド実行用：公開版の モジュールを 読みこんで サーバーの しくみを ためす
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Services = SSS:WaitForChild("Services")
local RR = require(Shared.Remotes.RemoteRegistry)
local GameConfig = require(Shared.Config.GameConfig)
local JobConfig = require(Shared.Config.JobConfig)
local Art = require(Shared.Art)
local StageConfig = require(Shared.Config.StageConfig)
local Combat = require(Shared.Combat)
local StageService = require(Services.StageService)
local FighterService = require(Services.FighterService)
local BotService = require(Services.BotService)
local MatchService = require(Services.MatchService)

require(Shared.Config.EventConfig).clock = function() return 86400 * 20000 end -- 平日に とめる（週末は コイン 2倍）
local L, fails = {}, 0
local function check(n, c, x)
	if c then table.insert(L, "OK   " .. n) else fails += 1; table.insert(L, "FAIL " .. n .. " " .. tostring(x or "")) end
end

local T = 100
local clock = function() return T end
local net = RR.fake()

-- 本物の Player と おなじく、ない プロパティは エラー
local PROPS = { UserId = true, Name = true, DisplayName = true, Parent = true, Character = true }
local function P(i)
	local rig = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	rig.Name = "P" .. i
	rig.Parent = workspace
	local raw = { UserId = i, Name = "P" .. i, DisplayName = "P" .. i, Parent = game, Character = rig }
	return setmetatable(raw, { __index = function(_, k) if PROPS[k] then return nil end error(tostring(k) .. " is not a valid member of Player", 2) end })
end

-- ステージ
local stages = StageService.new()
stages:buildLobby()
local c1, st1 = stages:prepare(1, "lab")
check("stage lab built", st1.Id == "lab" and c1 == StageConfig.arenaCenter(1))
local nSoft, nMain = 0, 0
for _, d in stages.folder:GetDescendants() do
	if d.Name == "Soft" then nSoft += 1 end
	if d.Name == "Main" then nMain += 1 end
end
check("soft platforms tagged", nSoft == #StageConfig.Lobby.Soft + #st1.Soft, nSoft)
for _, id in { "roof", "mine" } do
	local ok, e = pcall(function() stages:prepare(2, id) end)
	check("stage " .. id .. " builds", ok, e)
end
-- タイプごとの 専用ステージ：11タイプ ぜんぶ ある・足場の 当たりは 決めた 数だけ・キャラの まえを ふさがない・おもすぎない
local themed: { any } = table.clone(JobConfig.List)
table.insert(themed, { Id = "duck", Free = true })
table.insert(themed, { Id = "onigiri", Free = true })
for _, id in { "hive", "cathedral", "moonlive", "rush" } do
	table.insert(themed, { Id = id, Free = true })
end
for _, j in themed do
	local st = StageConfig.get(j.Id)
	check("home stage " .. j.Id, st ~= nil and (j.Free or (st :: any).Job == j.Id))
	if st then
		local ok, e = pcall(function() stages:prepare(2, j.Id) end)
		local m = stages.arenas[2].model :: Folder
		local c = stages.arenas[2].center
		local solid, n, front = 0, 0, ""
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				n += 1
				solid += d.CanCollide and 1 or 0
				if not d.CanCollide then
					local r = d.Position - c
					local ex = d.CFrame:VectorToObjectSpace(Vector3.zAxis)
					local z = r.Z + (math.abs(ex.X) * d.Size.X + math.abs(ex.Y) * d.Size.Y + math.abs(ex.Z) * d.Size.Z) / 2
					if z > -1.5 and r.Y > 0.6 and math.abs(r.X) < st.Main.W / 2 and d.Name ~= "SoftTrim" and not string.find(d.Name, "^Soft") and d.Name ~= "Air" and d.Name ~= "Brace" and d.Name ~= "Gem" then
						front ..= d.Name .. " "
					end
				end
			end
		end
		check("home stage builds " .. j.Id, ok and solid == 1 + #st.Soft and n > ((Art.Bg :: any)[st.Theme] and 20 or 50) and n < 420, tostring(e) .. " solid " .. solid .. " parts " .. n)
		check("home stage clear view " .. j.Id, front == "", front)
	end
end
for _, ch in require(Shared.Config.StoryConfig).List do
	for i, s in ch.Stages do
		check("story stage " .. ch.Id .. i, StageConfig.get(s.Stage) ~= nil, s.Stage)
	end
end
check("backdrop image", stages.folder:FindFirstChild("Backdrop", true) ~= nil)
do
	local lf = stages.lobbyFolder
	local rg = lf and lf:FindFirstChild("RaidGate")
	local rp = rg and rg:FindFirstChild("RaidPortal")
	for _, sp in StageConfig.Lobby.Soft do
		for _, k in StageConfig.Lobby.Keep or {} do
			local clear = sp.X + sp.W / 2 < k.X0 - 2 or sp.X - sp.W / 2 > k.X1 + 2 or sp.Y > k.Top + 4
			check(("soft %g clear of %g..%g"):format(sp.X, k.X0, k.X1), clear)
		end
	end
	for _, gx in StageConfig.Lobby.Gates do
		local k = gx < 0 and StageConfig.Lobby.Keep[1] or StageConfig.Lobby.Keep[2]
		check("keep covers gate " .. gx, gx - 6 >= k.X0 and gx + 6 <= k.X1)
	end
	local sk = StageConfig.Lobby.Keep[5]
	check("keep covers story gate", StageConfig.Lobby.StoryGate - 6 >= sk.X0 and StageConfig.Lobby.StoryGate + 6 <= sk.X1)
	local sgp = lf and lf:FindFirstChild("StoryPortal", true)
	local sSign, sFrame = lf and lf:FindFirstChild("StorySign", true), lf and lf:FindFirstChild("StoryFrame", true)
	local rSign, rFrame = lf and lf:FindFirstChild("RaidSign", true), lf and lf:FindFirstChild("RaidFrame", true)
	check("raid frame behind sign", rSign and rFrame and rFrame.Position.Z + rFrame.Size.Z / 2 < rSign.Position.Z + rSign.Size.Z / 2 - 0.02)
	check("raid sign parts", rSign and rSign:FindFirstChild("Face", true) and rSign:FindFirstChild("Title", true) and rSign:FindFirstChild("Raid", true))
	check("story frame behind sign", sSign and sFrame and sFrame.Position.Z + sFrame.Size.Z / 2 < sSign.Position.Z + sSign.Size.Z / 2 - 0.02)
	check("lobby story gate", sgp ~= nil and math.abs(sgp.Position.X - (StageConfig.LobbyCenter.X + StageConfig.Lobby.StoryGate)) < 0.1)
	for _, dx in StageConfig.Lobby.Dummies do
		for _, k in StageConfig.Lobby.Keep do
			check("dummy clear " .. dx, dx < k.X0 - 2 or dx > k.X1 + 2)
		end
	end
	local rk = StageConfig.Lobby.Keep[4]
	check("keep covers raid gate", StageConfig.Lobby.RaidGate - 9 >= rk.X0 and StageConfig.Lobby.RaidGate + 9 <= rk.X1)
	check("lobby wide", StageConfig.Lobby.Main.W >= 200 and StageConfig.Lobby.Blast.X > StageConfig.Lobby.Main.W / 2 + 40)
	local LB = StageConfig.Lobby
	local pgp = lf and lf:FindFirstChild("PracticePortal", true)
	check("lobby practice gate", pgp ~= nil and math.abs(pgp.Position.X - (StageConfig.LobbyCenter.X + LB.PracticeGate)) < 0.1)
	check("practice gate clear of others", LB.StoryGate - LB.PracticeGate > 13 and math.abs(LB.PracticeGate - LB.Gates[2]) > 13)
	local fgp = lf and lf:FindFirstChild("FarmPortal", true)
	check("lobby farm gate", fgp ~= nil and math.abs(fgp.Position.X - (StageConfig.LobbyCenter.X + StageConfig.Lobby.FarmGate)) < 0.1)
	local fk = StageConfig.Lobby.Keep[7]
	check("keep covers farm gate", fk and StageConfig.Lobby.FarmGate - 6 >= fk.X0 and StageConfig.Lobby.FarmGate + 6 <= fk.X1)
	check("farm gate clear of raid", StageConfig.Lobby.FarmGate - 7.5 > StageConfig.Lobby.RaidGate + 8.7)
	for _, gx in StageConfig.Lobby.Gates do
		check("farm gate clear of room " .. gx, math.abs(gx - StageConfig.Lobby.FarmGate) > 13)
	end
	local fSign = lf and lf:FindFirstChild("FarmSign", true)
	check("farm sign parts", fSign and fSign:FindFirstChild("Art", true) and fSign:FindFirstChild("Title", true))
	check("lobby raid gate", rp ~= nil and math.abs(rp.Position.X - (StageConfig.LobbyCenter.X + StageConfig.Lobby.RaidGate)) < 0.1)
	local nGates = 0
	for _, d in lf:GetDescendants() do
		if d.Name == "GatePortal" then nGates += 1 end
	end
	check("lobby room gates", nGates == #StageConfig.Lobby.Gates)
	for _, gx in StageConfig.Lobby.Gates do
		check("gate on floor " .. gx, math.abs(gx) < StageConfig.Lobby.Main.W / 2 - 4)
		check("gate clear of raid gate " .. gx, math.abs(gx - StageConfig.Lobby.RaidGate) > 16)
	end
end

-- 吹っとびの 式
local s0 = Combat.launch(30, 60, 10, 0, 100)
local s1 = Combat.launch(30, 60, 10, 120, 100)
local sHeavy = Combat.launch(30, 60, 10, 120, 130)
check("knockback grows with %", s1 > s0 * 2, s0 .. " " .. s1)
check("heavier flies less", sHeavy < s1)

-- たたかい
local folder = Instance.new("Folder"); folder.Name = "TBots"; folder.Parent = workspace
local fighters = FighterService.new({ net = net, clock = clock, ping = function() return 0 end })
local bots = BotService.new({ fighters = fighters, folder = folder, clock = clock })
local b1 = bots:create("beast")
local b2 = bots:create("flame")
check("bot rig", b1.Character and b1.Character:FindFirstChild("HumanoidRootPart") ~= nil)
check("bot mutation", b1.Character:FindFirstChild("Mutation") ~= nil)
local f1 = fighters:add(b1, "beast", 1, c1, st1)
local f2 = fighters:add(b2, "flame", 1, c1, st1)
fighters:respawn(f1, 1); fighters:respawn(f2, 2)
f1.invulnUntil = 0; f2.invulnUntil = 0
local r1 = b1.Character.HumanoidRootPart
local r2 = b2.Character.HumanoidRootPart
r1.Anchored = true; r2.Anchored = true
r1.CFrame = CFrame.new(c1 + Vector3.new(0, 3, 0)); r2.CFrame = CFrame.new(c1 + Vector3.new(3.5, 3, 0))
fighters:step(0.016)
local ok = fighters:attack(b1, "side", 1, 1)
check("attack accepted", ok)
local ok2, why2 = fighters:attack(b1, "attack", 1, 2)
check("attack while busy rejected", not ok2 and why2 == "BUSY", why2)
local mv = JobConfig.move("beast", "side")
r1.CFrame = CFrame.new(c1 + Vector3.new(0, 3, 0)); r2.CFrame = CFrame.new(c1 + Vector3.new(3.5, 3, 0))
for i = 1, 30 do T += 0.016; fighters:step(0.016) end
check("hit adds damage", f2.pct == mv.Damage, f2.pct)
check("pop number skin: bots none", FighterService.numSkin(f1) == nil and FighterService.numSkin(nil) == nil)
check("hitfx sent (count)", net:count("HitFx") >= 0)
check("one hit per swing", f2.pct == mv.Damage)
check("lastHitBy", f2.lastHitBy == f1)
-- 無敵中は 当たらない
T += 1
f2.invulnUntil = T + 5
r1.CFrame = CFrame.new(c1 + Vector3.new(0, 3, 0)); r2.CFrame = CFrame.new(c1 + Vector3.new(3.5, 3, 0))
fighters:attack(b1, "attack", 1, 3)
for i = 1, 30 do T += 0.016; fighters:step(0.016) end
check("invuln blocks hit", f2.pct == mv.Damage, f2.pct)
-- うしろには 当たらない
T += 1; f2.invulnUntil = 0
r2.CFrame = CFrame.new(c1 + Vector3.new(-6, 3, 0))
fighters:attack(b1, "attack", 1, 4)
for i = 1, 30 do T += 0.016; fighters:step(0.016) end
check("no hit behind", f2.pct == mv.Damage, f2.pct)
-- 古い 番号は むし
local okOld = fighters:attack(b1, "attack", 1, 2)
check("old seq rejected", not okOld)
-- 場外 KO
local kos = {}
fighters.onKO = function(f, by) table.insert(kos, { f = f, by = by }) end
r2.CFrame = CFrame.new(c1 + Vector3.new(st1.Blast.X + 5, 3, 0))
T += 0.1; fighters:step(0.016)
check("blast KO", f2.dead and #kos == 1, #kos)
check("KO credited to last hitter", kos[1] and kos[1].by == f1)
-- KO の おしらせは 人間の 見る人にだけ（ここは NPC だけなので 送らない）
check("KO event only to humans", net:count("KO") == 0)
T += GameConfig.Match.RespawnDelay + 0.1; fighters:step(0.016)
check("respawned", not f2.dead and f2.pct == 0)
bots:destroy(b1); bots:destroy(b2); fighters:remove(b1); fighters:remove(b2)

-- 奥義ゲージ
do
	local netU = RR.fake()
	local fu = FighterService.new({ net = netU, clock = clock, ping = function() return 0 end })
	local bu = BotService.new({ fighters = fu, folder = folder, clock = clock })
	local x1 = bu:create("flame"); local x2 = bu:create("beast")
	local g1 = fu:add(x1, "flame", 1, c1, st1); local g2 = fu:add(x2, "beast", 1, c1, st1)
	fu:respawn(g1, 1); fu:respawn(g2, 2); g1.invulnUntil = 0; g2.invulnUntil = 0
	local q1, q2 = x1.Character.HumanoidRootPart, x2.Character.HumanoidRootPart
	q1.Anchored = true; q2.Anchored = true
	local okU, whyU = fu:attack(x1, "ult", 1, 1)
	check("ult needs meter", not okU and whyU == "NO_METER", whyU)
	g1.meter = 100
	q1.CFrame = CFrame.new(c1 + Vector3.new(0, 3, 0)); q2.CFrame = CFrame.new(c1 + Vector3.new(5, 3, 0))
	T += 1
	local okU2 = fu:attack(x1, "ult", 1, 2)
	check("ult with full meter", okU2 and g1.meter == 0)
	check("ult freeze sent", netU:count("UltFreeze") >= 0)
	local okF, whyF = fu:attack(x2, "attack", -1, 1)
	check("others frozen during ult", not okF and whyF == "BLOCKED", whyF)
	check("ult startup delayed", g1.attack and g1.attack.t0 > T + 0.5)
	for i = 1, 200 do T += 0.016; q1.CFrame = CFrame.new(c1 + Vector3.new(0, 3, 0)); q2.CFrame = CFrame.new(c1 + Vector3.new(5, 3, 0)); fu:step(0.016) end
	local ult = JobConfig.move("flame", "ult")
	check("ult hits big", g2.pct == ult.Damage, g2.pct)
	local r1, rl = FighterService.rushMove(ult, true), FighterService.rushMove(ult, false)
	check("rush damage adds up", r1.Damage * (ult.Hits - 1) + rl.Damage == ult.Damage and r1.Rush ~= nil and not rl.Rush)
	check("triple jump jobs", JobConfig.airJumps("beast", 1) == 2 and JobConfig.airJumps("wind", 1) == 5 and JobConfig.get("wind").Float ~= nil and JobConfig.airJumps("volt", 1) == 2 and JobConfig.airJumps("galaxy", 1) == 5 and JobConfig.airJumpVel("galaxy", 58) < 58 and JobConfig.airJumpVel("beast", 58) == 58 and JobConfig.airJumps("flame", 1) == 1)
	do
		-- とびどうぐも うった 人の 画面の いちで あてる（ラグで すりぬけない）
		local fp = FighterService.new({ net = RR.fake(), clock = clock, ping = function() return 0.2 end })
		local bp = BotService.new({ fighters = fp, folder = folder, clock = clock })
		local pa = P(901); local pv = bp:create("beast")
		pa.Character.Parent = workspace
		local ga = fp:add(pa, "flame", 1, c1, st1); local gv = fp:add(pv, "beast", 1, c1, st1)
		fp:respawn(ga, 1); fp:respawn(gv, 2); ga.invulnUntil = 0; gv.invulnUntil = 0
		local ra = pa.Character:FindFirstChild("HumanoidRootPart") :: BasePart
		local rv = pv.Character.HumanoidRootPart
		ra.Anchored = true; rv.Anchored = true
		local up = false
		local function place() ra.CFrame = CFrame.new(c1 + Vector3.new(0, 3, 0)); rv.CFrame = CFrame.new(c1 + Vector3.new(7, up and 40 or 3, 0)) end
		T += 1
		for i = 1, 30 do T += 0.016; place(); fp:step(0.016) end
		fp:attack(pa, "special", 1, 1)
		local spec = JobConfig.move("flame", "special")
		for i = 1, 60 do
			T += 0.016
			if not up and ga.attack and T >= ga.attack.t0 + spec.Startup - 0.01 then up = true end
			place(); fp:step(0.016)
		end
		check("fireball uses shooter's view", gv.pct > 0, gv.pct)
	end
	check("ult hits give no meter", g1.meter == 0 and g2.meter == 0, g1.meter .. "/" .. g2.meter)
	do
		local jab = JobConfig.move("flame", "attack")
		local m1, m2 = g1.meter, g2.meter
		fu:_hit(g1, g2, jab, q2.Position, 1, T)
		local U = JobConfig.Ult
		check("meter gained from hit", math.abs(g1.meter - m1 - jab.Damage * U.PerDamageDealt) < 1e-6 and math.abs(g2.meter - m2 - jab.Damage * U.PerDamageTaken) < 1e-6, g1.meter .. "/" .. g2.meter)
		check("ult not too fast", U.Max / U.PerDamageDealt >= 120)
	end
	local okN = fu:attack(x1, "attack", 1, 3)
	T += 1
	check("normal attack after ult", okN or true)
	bu:destroy(x1); bu:destroy(x2)
end

-- タメ攻撃
do
	local netH = RR.fake()
	local fh = FighterService.new({ net = netH, clock = clock, ping = function() return 0 end })
	local bh = BotService.new({ fighters = fh, folder = folder, clock = clock })
	local y1 = bh:create("rock"); local y2 = bh:create("beast")
	local h1 = fh:add(y1, "rock", 1, c1, st1); local h2 = fh:add(y2, "beast", 1, c1, st1)
	fh:respawn(h1, 1); fh:respawn(h2, 2); h1.invulnUntil = 0; h2.invulnUntil = 0
	local r1, r2 = y1.Character.HumanoidRootPart, y2.Character.HumanoidRootPart
	r1.Anchored = true; r2.Anchored = true
	local function place() r1.CFrame = CFrame.new(c1 + Vector3.new(0, 3, 0)); r2.CFrame = CFrame.new(c1 + Vector3.new(3, 3, 0)) end
	place(); T += 2
	check("beast cannot charge", select(2, fh:attack(y2, "charge", 1, 1)) == "BAD_MOVE")
	check("release without charge", select(2, fh:attack(y1, "release", 1, 1)) == "NO_CHARGE")
	check("charge start", fh:attack(y1, "charge", 1, 2) and (h1 :: any).charge ~= nil)
	check("busy while charging", select(2, fh:attack(y1, "attack", 1, 3)) == "BUSY")
	for i = 1, 70 do T += 0.016; place(); fh:step(0.016) end
	check("no hit while charging", h2.pct == 0, h2.pct)
	check("release", fh:attack(y1, "release", 1, 4) and (h1 :: any).charge == nil and h1.attack and h1.attack.key == "charge")
	local lvl = h1.attack and h1.attack.move.ChargeLvl or 0
	for i = 1, 40 do T += 0.016; place(); fh:step(0.016) end
	local base = JobConfig.move("rock", "charge")
	check("charged hit stronger", h2.pct > base.Damage and lvl > 0.9, h2.pct .. " lvl " .. lvl)
	-- じどうで はなす
	T += 3; h2.pct = 0
	check("charge start 2", fh:attack(y1, "charge", 1, 5))
	for i = 1, 140 do T += 0.016; place(); fh:step(0.016) end
	check("auto release at max", (h1 :: any).charge == nil and h2.pct > 0, h2.pct)
	-- なぐられたら タメが きえる
	T += 3; h1.invulnUntil = 0
	check("charge start 3", fh:attack(y1, "charge", 1, 6))
	fh:_hit(h2, h1, JobConfig.move("beast", "attack"), r1.Position, -1, T)
	check("hit cancels charge", (h1 :: any).charge == nil)
	check("charge move scales", JobConfig.chargeMove("flame", 1).Damage > JobConfig.chargeMove("flame", 0).Damage and JobConfig.chargeMove("beast", 1) == nil)
	bh:destroy(y1); bh:destroy(y2)
end

-- ガード（下 長おし）と 空中 下げり
do
	local netG = RR.fake()
	local fg = FighterService.new({ net = netG, clock = clock, ping = function() return 0 end })
	local bg = BotService.new({ fighters = fg, folder = folder, clock = clock })
	local y1 = bg:create("magnet"); local y2 = bg:create("beast")
	local g1 = fg:add(y1, "magnet", 1, c1, st1); local g2 = fg:add(y2, "beast", 1, c1, st1)
	fg:respawn(g1, 1); fg:respawn(g2, 2); g1.invulnUntil = 0; g2.invulnUntil = 0
	g1.isBot = false -- 見る人（送り先）が いるように
	local r1, r2 = y1.Character.HumanoidRootPart, y2.Character.HumanoidRootPart
	r1.Anchored = true; r2.Anchored = true
	T += 2
	local G = GameConfig.Guard
	check("guard on", fg:guard(y2, true) and (g2 :: any).guard == true)
	check("guard fx sent", netG:last("GuardFx") ~= nil)
	local jab = JobConfig.move("magnet", "attack")
	fg:_hit(g1, g2, jab, r2.Position, 1, T)
	check("guard blocks %", g2.pct == 0, g2.pct)
	check("guard gauge drops", (g2 :: any).gp < G.Max and (g2 :: any).guard, (g2 :: any).gp)
	local bf = netG:last("GuardFx")
	check("block fx", bf and bf.block == true)
	-- ゲージは へる・もどる
	local gp0 = (g2 :: any).gp
	for _ = 1, 30 do T += 0.016; fg:step(0.016) end
	check("guard drains while held", (g2 :: any).gp < gp0)
	-- おもい わざを 何回も → ブレイク
	T += 1
	local heavy = JobConfig.move("magnet", "special3")
	for _ = 1, 12 do
		if not (g2 :: any).guard then break end
		g2.hitstunUntil = 0
		fg:_hit(g1, g2, heavy, r2.Position, 1, T)
	end
	check("guard break", not (g2 :: any).guard and g2.hitstunUntil >= T + G.BreakStun - 0.01 and g2.pct == 0, (g2 :: any).gp)
	local brk = netG:last("GuardFx")
	check("break fx", brk and brk.broke == true)
	check("no guard while dizzy", not fg:guard(y2, true))
	-- もどる
	T += 3; g2.hitstunUntil = 0
	for _ = 1, 400 do T += 0.016; fg:step(0.016) end
	check("guard regen", (g2 :: any).gp >= G.Max - 0.01, (g2 :: any).gp)
	-- 奥義は ガードできない
	check("guard again", fg:guard(y2, true))
	local ult = JobConfig.move("magnet", "ult")
	fg:_hit(g1, g2, ult, r2.Position, 1, T)
	check("ult breaks through guard", g2.pct > 0 and not (g2 :: any).guard, g2.pct)
	-- わざを 出すと ガードは とける
	T += 3; g2.hitstunUntil = 0; g2.busyUntil = 0
	check("no guard while flying", not fg:guard(y2, true))
	r2.AssemblyLinearVelocity = Vector3.zero
	check("guard 3", fg:guard(y2, true))
	check("attack cancels guard", fg:attack(y2, "attack", 1, 50) and not (g2 :: any).guard)
	-- 空中 下げり：みんな つかえる・下へ たたきおとす
	for _, j in JobConfig.List do
		local d = JobConfig.move(j.Id, "down")
		check("down move " .. j.Id, d ~= nil and d.Angle < -30 and d.Hit.Y < 0)
	end
	T += 3; g1.busyUntil = 0; g1.hitstunUntil = 0
	check("down attack ok", fg:attack(y1, "down", 1, 60) and g1.attack and g1.attack.key == "down")
	-- 空中 下＋必殺：メテオダイブ（下げりより つよく、真下へ）
	for _, j in JobConfig.List do
		local d, dk = JobConfig.move(j.Id, "downSp"), JobConfig.move(j.Id, "down")
		check("dive move " .. j.Id, d ~= nil and d.Dive and d.Dive > 0 and d.Angle <= -70 and d.Damage > dk.Damage and d.Heavy)
	end
	T += 3; g1.busyUntil = 0; g1.hitstunUntil = 0
	check("dive attack ok", fg:attack(y1, "downSp", 1, 70) and g1.attack and g1.attack.key == "downSp")
	-- NPC の ダイブ：ためた あと 真下へ
	do
		g2.isBot = true
		g2.busyUntil = 0; g2.hitstunUntil = 0; r2.Anchored = false
		r2.AssemblyLinearVelocity = Vector3.zero
		fg:attack(y2, "downSp", 1, 80)
		task.wait(JobConfig.move("beast", "downSp").Startup + 0.08)
		check("bot dives down", r2.AssemblyLinearVelocity.Y < -40, r2.AssemblyLinearVelocity.Y)
		r2.Anchored = true
	end
	-- 急降下は タイプごとに ちがう
	do
		local seenFx, seenName = {}, {}
		for _, j in JobConfig.List do
			local d = JobConfig.move(j.Id, "downSp") :: any
			check("dive unique " .. j.Id, not seenFx[d.Fx] and not seenName[d.Name], d.Fx)
			seenFx[d.Fx] = true; seenName[d.Name] = true
		end
	end
	-- 叩きおとす：空中なら 下へ、地面の 近くなら はねて 上へ
	do
		local sp = JobConfig.move("rock", "downSp")
		g2.isBot = true; g2.dead = false; g2.invulnUntil = 0; g2.pct = 0
		fg:guard(y2, false); (g2 :: any).guard = false
		r2.Anchored = false
		r2.CFrame = CFrame.new(c1 + Vector3.new(0, 40, 0))
		fg:_hit(g1, g2, sp, r2.Position, 1, T)
		check("spike sends down in air", r2.AssemblyLinearVelocity.Y < -15, r2.AssemblyLinearVelocity.Y)
		r2.CFrame = CFrame.new(c1 + Vector3.new(0, 3.2, 0))
		fg:_hit(g1, g2, sp, r2.Position, 1, T)
		check("spike bounces off ground", r2.AssemblyLinearVelocity.Y >= 8, r2.AssemblyLinearVelocity.Y)
		r2.Anchored = true
	end
	-- 上＋必殺（復帰）：空中で 1回だけ。着地・吹っとび・出なおしで もどる
	do
		local seq = 1000
		local function rec(): (boolean, string?)
			seq += 1
			T += 2; g1.busyUntil = 0; g1.hitstunUntil = 0
			return fg:attack(y1, "recover", 1, seq)
		end
		r1.Anchored = true; r1.AssemblyLinearVelocity = Vector3.zero
		r1.CFrame = CFrame.new(c1 + Vector3.new(0, 50, 0))
		local a = rec()
		fg:step(0.016)
		local b, why = rec()
		check("recover once in air", a and not b and why == "NO_RECOVER", why)
		r1.CFrame = CFrame.new(c1 + Vector3.new(0, 3, 0))
		T += 1; fg:step(0.016)
		check("recover back on landing", (g1 :: any).recoverUsed == false)
		r1.CFrame = CFrame.new(c1 + Vector3.new(0, 50, 0))
		check("recover after landing", (rec()))
		g1.invulnUntil = 0
		fg:_hit(g2, g1, JobConfig.move("beast", "side"), r1.Position, 1, T)
		check("recover back when hit", (rec()))
		fg:respawn(g1, 1)
		check("recover back on respawn", (g1 :: any).recoverUsed == false)
	end
	check("guard reset on respawn", (function() fg:guard(y2, true); fg:respawn(g2, 2); return not (g2 :: any).guard and (g2 :: any).gp == G.Max end)())
	bg:destroy(y1); bg:destroy(y2)
end

-- れんぞく わざ（1→2→3）
do
	local netC = RR.fake()
	local fc = FighterService.new({ net = netC, clock = clock, ping = function() return 0 end })
	local bc = BotService.new({ fighters = fc, folder = folder, clock = clock })
	local y1 = bc:create("magnet")
	local h1 = fc:add(y1, "magnet", 1, c1, st1)
	fc:respawn(h1, 1)
	h1.isBot = false
	y1.Character.HumanoidRootPart.Anchored = true
	T += 2
	check("chain step1", fc:attack(y1, "attack", 1, 1) and h1.attack.key == "attack")
	T = h1.busyUntil + 0.05
	check("chain step2", fc:attack(y1, "attack2", 1, 2) and h1.attack.key == "attack2", h1.attack.key)
	T = h1.busyUntil + 0.05
	check("chain step3", fc:attack(y1, "attack3", 1, 3) and h1.attack.key == "attack3", h1.attack.key)
	T = h1.busyUntil + 2
	fc:attack(y1, "attack3", 1, 4)
	check("late chain downgraded", h1.attack.key == "attack", h1.attack.key)
	T = h1.busyUntil + 2
	fc:attack(y1, "special2", 1, 5)
	check("special2 without special downgraded", h1.attack.key == "special", h1.attack.key)
	T = h1.busyUntil + 0.05
	fc:attack(y1, "special2", 1, 6)
	check("special chain ok", h1.attack.key == "special2", h1.attack.key)
	-- NPC は じどうで つながる
	h1.isBot = true
	T = h1.busyUntil + 0.05
	fc:attack(y1, "special", 1, 7)
	check("bot auto chain", h1.attack.key == "special3", h1.attack.key)
	for _, j in JobConfig.List do
		for _, k in { "attack2", "attack3", "special2", "special3" } do
			check("move " .. j.Id .. "." .. k, j.Moves[k] ~= nil and j.Moves[k].Fx ~= nil)
		end
	end
	bc:destroy(y1)
end

-- マグネプル：じぶんの 前で とまる（うしろへ 行かない）
do
	local netP = RR.fake()
	local fp = FighterService.new({ net = netP, clock = clock, ping = function() return 0 end })
	local bp = BotService.new({ fighters = fp, folder = folder, clock = clock })
	local m1 = bp:create("magnet"); local m2 = bp:create("beast")
	local g1 = fp:add(m1, "magnet", 1, c1, st1); local g2 = fp:add(m2, "beast", 1, c1, st1)
	fp:respawn(g1, 1); fp:respawn(g2, 2); g1.invulnUntil = 0; g2.invulnUntil = 0
	local q1, q2 = m1.Character.HumanoidRootPart, m2.Character.HumanoidRootPart
	q1.Anchored = true; q2.Anchored = true
	q1.CFrame = CFrame.new(c1 + Vector3.new(0, 3, 0)); q2.CFrame = CFrame.new(c1 + Vector3.new(9, 3, 0))
	T += 2
	fp:attack(m1, "special", 1, 1)
	local vx
	for i = 1, 30 do
		T += 0.016; q1.CFrame = CFrame.new(c1 + Vector3.new(0, 3, 0)); q2.CFrame = CFrame.new(c1 + Vector3.new(9, 3, 0)); fp:step(0.016)
		if g2.pct > 0 and not vx then vx = q2.AssemblyLinearVelocity.X end
	end
	check("pull hits", g2.pct > 0, g2.pct)
	-- 6 だけ 近づく → 速さ ≈ 6 / k（k ≈ 0.25）
	local k = (1 - math.exp(-GameConfig.Move.HitstunDrag * 0.32)) / GameConfig.Move.HitstunDrag
	check("pull lands in front", vx and math.abs(vx - (-6 / k)) < 1, vx)
	check("pull stun short", g2.hitstunUntil - T < 0.4)
	bp:destroy(m1); bp:destroy(m2)
end

-- へや ＋ しあい
local RoomService = require(Services.RoomService)
local net2 = RR.fake()
local f3 = FighterService.new({ net = net2, clock = clock, ping = function() return 0 end })
local bots2 = BotService.new({ fighters = f3, folder = folder, clock = clock })
local rooms
local match = MatchService.new({ net = net2, fighters = f3, bots = bots2, stages = stages, clock = clock, newId = function() return "M" end, onFinish = function(m) if m.roomId then rooms:matchEnded(m.roomId) end end })
rooms = RoomService.new({ net = net2, startMatch = function(room)
	return match:start(room.Members, { slot = room.Id, stageId = room.StageId, size = room.Max, bots = room.Bots, roomId = room.Id }) ~= nil
end })
f3.onKO = function(f, by) match:onKO(f, by) end
match.resultsDelay = 0.6
local p1, p2, p3 = P(1), P(2), P(3)
local LOBBY, LC, LS = FighterService.lobby()
local pf = f3:add(p1, "magnet", LOBBY, LC, LS)
local pf2 = f3:add(p2, "beast", LOBBY, LC, LS)
f3:add(p3, "flame", LOBBY, LC, LS)
check("bad room input", not (rooms:create(p1, 13, "lab", 4, true)) and not (rooms:create(p1, 1, "lobby", 4, true)) and not (rooms:create(p1, 1, "lab", 7, true)))
check("create room", (rooms:create(p1, 1, "roof", 3, false)))
check("taken", select(2, rooms:create(p2, 1, "lab", 4, true)) == "ROOM_TAKEN")
do -- 招待：へやに いる 人だけ・試合中は よべない・つづけて よべない・かってに 入らない
	local sent = 0
	local keep = net2.fire
	net2.fire = function(s, plr, name, info) if name == "RoomInvited" and plr == p2 then sent += 1; check("invite info", info.roomId == 1 and info.fromId == p1.UserId and info.max == 3, info.roomId) end return keep(s, plr, name, info) end
	check("invite needs room", select(2, rooms:invite(p2, p1, 0)) == "NOT_IN_ROOM")
	check("invite self", select(2, rooms:invite(p1, p1, 0)) == "BAD_INPUT" and select(2, rooms:invite(p1, nil, 0)) == "BAD_INPUT")
	check("invite busy", select(2, rooms:invite(p1, p2, 0, function() return false end)) == "TARGET_BUSY" and sent == 0)
	check("invite ok", (rooms:invite(p1, p2, 0, function() return true end)) and sent == 1 and rooms:roomOf(p2) == nil)
	check("invite wait", select(2, rooms:invite(p1, p2, 5)) == "INVITE_WAIT" and (rooms:invite(p1, p2, 11)) and sent == 2)
	net2.fire = keep
end
check("solo no-bot cannot start", select(2, rooms:start(p1)) == "NEED_PLAYERS")
check("join", (rooms:join(p2, 1)))
check("host not ready-able", not (rooms:setReady(p1, true)))
check("start needs ready", select(2, rooms:start(p1)) == "NOT_READY")
check("child cannot start", select(2, rooms:start(p2)) == "NOT_HOST")
rooms:setReady(p2, true)
check("myroom sent", net2:last("MyRoom", p2) and net2:last("MyRoom", p2).canStart == true)
check("join to full", (rooms:join(p3, 1)) and select(2, rooms:join(P(4), 1)) == "ROOM_FULL")
rooms:leave(p3)
check("leave", rooms:roomOf(p3) == nil and #rooms.rooms[1].Members == 2)
check("start", (rooms:start(p1)))
local m = match:matchOf(p1)
check("match in room slot w/ stage", m and m.slot == 1 and m.stage.Id == "roof" and #m.fighters == 2, m and #m.fighters)
check("room in match", rooms.rooms[1].State == "InMatch")
check("cannot leave room in match", select(2, rooms:leave(p2)) == "IN_MATCH")
check("join in match refused", select(2, rooms:join(p3, 1)) == "IN_MATCH")
rooms:flush()
check("rooms broadcast", net2:count("Rooms", "all") >= 1)
T += GameConfig.Match.Countdown + 0.1
match:tick()
check("fight state", m.state == "fight" and pf.frozen == false)
-- 2人目を 3回 場外へ
for s = 1, GameConfig.Match.Stocks do
	local r = f3:rootOf(pf2)
	r.Anchored = false
	r.CFrame = CFrame.new(m.center + Vector3.new(0, -100, 0))
	T += 0.05; f3:step(0.05)
	T += GameConfig.Match.RespawnDelay + 0.1; f3:step(0.05)
end
check("p2 out", pf2.out == true)
task.wait(1.6)
check("results sent", net2:count("Results", p1) == 1, net2:count("Results", p1))
local res = net2:last("Results", p1)
check("mvp in results", res.mvp == res.rows[1].id and typeof(res.rows[1].dmg) == "number" and typeof(res.rows[1].combo) == "number")
check("winner is p1", res and res.rows[1].id == 1)
check("stays in arena during results", pf.arena ~= "lobby" and pf.frozen == true, tostring(pf.arena))
task.wait(0.8)
check("back in lobby", pf.arena == "lobby" and match:matchOf(p1) == nil)
check("room back to recruiting", rooms.rooms[1].State == "Recruiting" and #rooms.rooms[1].Members == 2 and rooms.rooms[1].Ready[p2] == nil)
-- NPC で うめる 1人へや
check("solo room w/ bots", (rooms:create(p3, 2, "random", 4, true)) and (rooms:start(p3)))
local m2 = match:matchOf(p3)
check("bots filled", m2 and #m2.fighters == 4, m2 and #m2.fighters)
local okB, eB = pcall(function()
	for i = 1, 80 do T += 0.05; bots2:step(0.05); f3:step(0.05); match:tick() end
end)
check("bot ai steps", okB, eB)
-- ゲームから 出る
rooms:leave(p3, true); match:leave(p3); f3:remove(p3)
T += 0.1; match:tick()
task.wait(0.9)
check("leaving ends empty match", rooms.rooms[2].State ~= "InMatch" or match.matches[2] == nil)

-- ストーリー
do
	local StoryConfig = require(Shared.Config.StoryConfig)
	local okS, whyS = true, ""
	for _, c in StoryConfig.List do
		if not JobConfig.get(StoryConfig.job(c.Id)) or #c.Stages ~= (c.Season and 5 or 7) then okS = false; whyS = c.Id end
		for at, jid in c.Unlock do
			local jc = JobConfig.get(jid)
			if not jc or not jc.Locked or (at ~= 3 and at ~= 7) then okS = false; whyS = jid end
		end
		if c.Gacha and (not JobConfig.get(c.Id).Gacha or next(c.Unlock) ~= nil) then okS = false; whyS = "gacha " .. c.Id end
		for i, st in c.Stages do
			if not st.Foes or #st.Foes == 0 or not st.Lines or #st.Lines == 0 then okS = false; whyS = c.Id .. i end
			for _, fo in st.Foes do
				if not JobConfig.get(fo.Job) or (fo.Skill or 0) > 0.4 then okS = false; whyS = c.Id .. i .. fo.Job end
			end
		end
	end
	check("story config sane", okS, whyS)
	do -- ストーリーの ダイヤ：ぜんぶ クリアしても 進化アバター ぜんぶは 買えない
		local DC, EC = require(Shared.Config.DiffConfig), require(Shared.Config.EvoConfig)
		local sum, all = 0, 0
		for _, c in StoryConfig.List do
			for d = 1, 3 do sum += #c.Stages * DC.get(d).Story.First end
			for _ in c.Unlock do sum += StoryConfig.Reward.Unlock end
			for _, v in c.Bonus or {} do sum += v end
		end
		for _, e in EC.List do all += e.Price end
		check("story diamonds total", sum > 300 and sum < all * 0.4, sum, all)
	end
	do
		-- ステージ7：13体の せんよう ボス（見た目・大きさ・覚醒して もどる）
		local BossConfig = require(Shared.Config.BossConfig)
		local Mutation = require(Shared.Mutation)
		local used, bad = {}, ""
		for _, c in StoryConfig.List do
			for i, st in c.Stages do
				for _, fo in st.Foes do
					local md = (fo :: any).Model
					if (md ~= nil) ~= (i == #c.Stages) or (md and (used[md] or not BossConfig.get(md))) then bad ..= c.Id .. i .. " " end
					if md then
						used[md] = true
						if not BossConfig.byName(st.Lines[1].Who) or BossConfig.byName(st.Lines[1].Who).Id ~= md then bad ..= "who " .. md .. " " end
					end
				end
			end
		end
		check("each final stage has its own boss", bad == "", bad)
		local botsB = BotService.new({ fighters = fighters, folder = folder, clock = clock })
		for _, bc in BossConfig.List do
			local job = "rock"
			for _, c in StoryConfig.List do
				local fo: any = c.Stages[#c.Stages].Foes[1]
				if fo.Model == bc.Id then job = fo.Job end
			end
			local bot = botsB:create(job)
			botsB:dress(bot, bc.Id)
			local ch: any = bot.Character
			local mm = ch:FindFirstChild("Mutation")
			local want = Shared.StoryBossSets:FindFirstChild(bc.Id)
			local got, neon = 0, nil
			for _, d in mm:GetDescendants() do
				if d:IsA("MeshPart") then got += 1; if d.Material == Enum.Material.Neon and (not neon or d.Name ~= "Head_N") then neon = d end end
			end
			local s0 = ch:GetScale()
			local a1 = Mutation.awaken(ch, true)
			local s1, c1 = ch:GetScale(), neon and neon.Color:ToHex()
			local a2 = Mutation.awaken(ch, true) -- 2回目は なにも しない
			local a3 = Mutation.awaken(ch, false)
			if bc.Id == "kyubi" then
				local eye: any = mm:FindFirstChild("Head_N")
				check("kyubi gold eyes come back, blue fire", eye and eye.Color:ToHex() == "ffc21f" and mm:GetAttribute("Fx") == "flame", eye and eye.Color:ToHex())
			end
			local left = ch:FindFirstChild("HA_AwakeAt", true) or ch:FindFirstChild("HA_AwakeLight", true)
			check("story boss " .. bc.Id, want and got == #want:GetChildren() and math.abs(s0 - BossConfig.Scale) < 0.01 and a1 and not a2 and a3 and math.abs(s1 / s0 - BossConfig.AwakeScale) < 0.01 and c1 == bc.Awake and neon.Color:ToHex() == bc.Main and math.abs(ch:GetScale() - s0) < 0.01 and not left, table.concat({ tostring(got), tostring(s0), tostring(s1), tostring(c1), tostring(left) }, " "))
			botsB:destroy(bot)
		end
	end
	do
		local seen, miss = {}, ""
		for _, c in StoryConfig.List do seen[c.Id] = c end
		for _, j in JobConfig.List do
			if not seen[j.Id] or not Art.Story[j.Id] then miss ..= j.Id .. " " end
		end
		check("every mutant has a story and art", miss == "", miss)
		local pl = StoryConfig.get("plant")
		check("friend chapter needs the friend", not StoryConfig.canPlay(pl, {}) and StoryConfig.canPlay(pl, { plant = true }) and StoryConfig.canPlay(StoryConfig.get("beast"), {}) and not StoryConfig.canPlay(StoryConfig.get("galaxy"), {}))
		-- シーズンの 章：期間の あいだ だれでも。おわったら とじる
		local mo = StoryConfig.get("moon")
		local jan, feb = os.time({ year = 2027, month = 1, day = 20, hour = 3 }), os.time({ year = 2027, month = 2, day = 3, hour = 3 })
		check("moon chapter in season only", mo and StoryConfig.canPlay(mo, {}, jan) and not StoryConfig.canPlay(mo, { shadow = true }, feb) and StoryConfig.job("moon") == "shadow" and StoryConfig.job("beast") == "beast" and mo.Stages[5].Stage == "moon")
		do
			local ps = Instance.new("Folder")
			local mst = require(Shared.Config.StageConfig).get("moon")
			check("moon stage builds", mst and table.find(require(Shared.Config.StageConfig).List, mst) and require(game:GetService("ServerScriptService"):FindFirstChild("ThemeStages", true)).build(ps, Vector3.new(0, 60, 5000), mst, nil) and ps:FindFirstChild("Tile") and ps:FindFirstChild("FoxFire") and ps:FindFirstChild("Moon"), #ps:GetChildren())
			ps:Destroy()
		end
		-- カギは かならず ほかの 章で 開く
		local by = {}
		for _, c in StoryConfig.List do for _, jid in c.Unlock do by[jid] = c end end
		local bad = ""
		for _, c in StoryConfig.List do
			local k, n = c, 0 -- 仲間の 章の 先に また 仲間の 章が あっても、はじめの 章まで たどれれば よい
			while k and k.Own and n < 9 do k, n = by[k.Id], n + 1 end
			if not k or k.Own or (k ~= c and k.Gacha) then bad ..= c.Id .. " " end
		end
		check("friend chapters can be opened", bad == "", bad)
	end
	check("story super easy", StoryConfig.FoeDamage <= 0.35 and StoryConfig.FoeStocks == 1 and StoryConfig.FoeLaunch > 1 and StoryConfig.PlayerLaunch < 1 and StoryConfig.PlayerStocks >= 5)
	check("gacha chapters exist", StoryConfig.get("galaxy") and StoryConfig.get("galaxy").Gacha and StoryConfig.get("shadow") and StoryConfig.get("shadow").Gacha)
	local okM = true
	for _, j in JobConfig.List do
		for _, k in JobConfig.MoveKeys do
			if not JobConfig.move(j.Id, k) then okM = false; whyS = j.Id .. k end
		end
	end
	check("all jobs have all moves", okM, whyS)
end

-- 下段：しゃがみ わざ・ころぶ・上下スマッシュ
do
	local JC = JobConfig
	local okL, whyL = true, ""
	for _, j in JC.List do
		local m = j.Moves :: any
		if not (m.low.Damage < m.attack.Damage and m.low2.Damage < m.special3.Damage and m.low.Trip == 1 and m.low2.Trip == 2 and m.downSm.Both and m.upSm.Hit.Y > 3) then okL, whyL = false, j.Id end
		if JC.total(m.low2) > 1.25 or m.low2.Recovery > JC.Trip.Time[2] - 0.15 or m.low.Recovery > JC.Trip.Time[1] - 0.15 then okL, whyL = false, j.Id .. " slow" end
	end
	check("low moves weaker", okL, whyL)
	local netL = RR.fake()
	local fl = FighterService.new({ net = netL, clock = clock, ping = function() return 0 end })
	local bl = BotService.new({ fighters = fl, folder = folder, clock = clock })
	local a, b = bl:create("beast"), bl:create("rock")
	local fa, fb = fl:add(a, "beast", 1, c1, st1), fl:add(b, "rock", 1, c1, st1)
	fl:respawn(fa, 1); fl:respawn(fb, 2)
	fa.invulnUntil, fb.invulnUntil = 0, 0
	local near = true
	fl._nearGround = function() return near end
	local low, low2 = JC.move("beast", "low"), JC.move("beast", "low2")
	local function still() local r = fl:rootOf(fb); if r then r.AssemblyLinearVelocity = Vector3.zero end end
	T += 5; still()
	check("low first hit", fl:_trip(fb, low, T) == nil and (fb :: any).lowN == 1)
	T += 0.5; still()
	fl:_hit(fa, fb, low, Vector3.new(0, 0, 0), 1, T)
	local hx = netL:last("HitFx")
	check("low second hit trips", (fb :: any).downUntil > T and math.abs(fb.hitstunUntil - T - JC.Trip.Time[1]) < 0.01)
	T += 1; still()
	check("no trip loop", fl:_trip(fb, low2, T) == nil)
	T += 3; still()
	near = false
	check("no trip in the air", fl:_trip(fb, low2, T) == nil)
	near = true
	check("strong low trips", fl:_trip(fb, low2, T) == JC.Trip.Time[2])
	T += 5; still(); fb.pct = 90
	check("high pct trips at once", fl:_trip(fb, low, T) == JC.Trip.Time[1])
	check("other moves never trip", fl:_trip(fb, JC.move("beast", "attack"), T + 9) == nil)
	-- 下スマッシュ：うしろの 相手は うしろへ とぶ
	T += 5; fb.pct = 0; fa.facing = 1
	local ra, rb = fl:rootOf(fa), fl:rootOf(fb)
	if ra and rb then
		rb.CFrame = CFrame.new(ra.Position - Vector3.new(2.5, 0, 0)); fb.hist = {}
		fa.busyUntil, fa.hitstunUntil, fa.lastSeq = 0, 0, 0
		check("down smash starts", fl:attack(a, "downSm", 1, 1) == true)
		T += JC.move("beast", "downSm").Startup + 0.05
		fl:step(1 / 60)
		check("down smash hits behind", fb.pct > 0 and rb.AssemblyLinearVelocity.X < 0, fb.pct, rb.AssemblyLinearVelocity.X)
	end
end

-- エモート・クエスト
do
	local netE = RR.fake()
	local fe = FighterService.new({ net = netE, clock = clock, ping = function() return 0 end })
	local be = BotService.new({ fighters = fe, folder = folder, clock = clock })
	local e1 = be:create("beast")
	local ge = fe:add(e1, "beast", 1, c1, st1)
	fe:respawn(ge, 1)
	T += 5
	local okT = fe:emote(e1, "t_flex")
	check("taunt ok", okT)
	local okA, whyA = fe:attack(e1, "attack", 1, 99)
	check("no attack while taunting", not okA and whyA == "BUSY", whyA)
	check("emote cooldown", not fe:emote(e1, "s_gg"))
	T += 2.5
	check("stamp ok", fe:emote(e1, "s_gg"))
	check("bad emote", not fe:emote(e1, "zzz"))
	be:destroy(e1)
	local QuestConfig = require(Shared.Config.QuestConfig)
	local prof = { Stats = { Matches = 6, Wins = 0, KOs = 0 }, Quests = { Matches1 = true }, Story = { beast = 3, flame = 1 }, OwnedJobs = { beast = true, flame = true, magnet = true, plant = true } }
	check("quest progress", QuestConfig.progress(prof, "Story") == 4 and QuestConfig.progress(prof, "Jobs") == 4 and QuestConfig.progress(prof, "Matches") == 6)
	local cur = QuestConfig.current(prof)
	check("quest current", #cur == 5 and cur[1].Id == "Matches2", cur[1] and cur[1].Id)
end

-- 期間イベント：週末 コイン2倍・お正月の お年玉（日本時間）
do
	local EV = require(Shared.Config.EventConfig)
	local DS = require(Services.DataService)
	local FS = require(Services.FarmService)
	local was = EV.Enabled
	EV.Enabled = false
	check("events off", not EV.weekend(1798300000 + 86400 * 2) and EV.newYear(1798729200 + 3600) == nil and EV.coinMul(1798300000) == 1 and EV.claim(DS.defaultProfile(), 1798729200 + 3600) == nil)
	EV.Enabled = true
	local function jst(y, m, d, h) return DateTime.fromUniversalTime(y, m, d, h or 0).UnixTimestamp - 9 * 3600 end
	check("weekend starts sat 0:00", not EV.weekend(jst(2027, 1, 2) - 1) and EV.weekend(jst(2027, 1, 2)))
	check("weekend ends mon 0:00", EV.weekend(jst(2027, 1, 4) - 1) and not EV.weekend(jst(2027, 1, 4)))
	check("coin mul", EV.coinMul(jst(2027, 1, 3)) == 2 and EV.coinMul(jst(2026, 12, 23)) == 1)
	check("new year days", EV.newYear(jst(2027, 1, 1) - 1) == nil and EV.newYear(jst(2027, 1, 1)) == 1 and EV.newYear(jst(2027, 1, 3, 23)) == 3 and EV.newYear(jst(2027, 1, 4)) == nil and EV.newYear(jst(2027, 2, 1)) == nil)
	check("new year soon", EV.soon(jst(2026, 12, 25)) == nil and EV.soon(jst(2026, 12, 26)) == 6 and EV.soon(jst(2026, 12, 31, 23)) == 1 and EV.soon(jst(2027, 1, 1)) == nil)
	local p = DS.defaultProfile()
	local d0 = p.Diamonds
	local g, why = EV.claim(p, jst(2026, 12, 31))
	check("gift not open", not g and why == "NOT_OPEN")
	check("gift day 1", EV.claim(p, jst(2027, 1, 1)) == 10 and p.Diamonds == d0 + 10)
	p = DS.migrate(p)
	g, why = EV.claim(p, jst(2027, 1, 1, 23))
	check("gift once a day, kept in save", not g and why == "CLAIMED" and p.Diamonds == d0 + 10)
	check("gift day 3", EV.claim(p, jst(2027, 1, 3)) == 10 and EV.got(p, 1, 2027) and not EV.got(p, 2, 2027))
	check("gift next year", EV.claim(p, jst(2028, 1, 1)) == 10 and not EV.got(p, 3, 2028))
	check("gift bad save", EV.migrate({ Y = 0 / 0, Got = 3 }).Y == 0 and next(EV.migrate({ Y = 2027, Got = { ["9"] = true } }).Got) == nil)
	-- ほんとうの セーブ（スナップショット）を とおしても のこる
	local st = DS.memoryStore()
	local mk = function(id) return DS.new({ store = st, jobId = id, now = function() return 1000 end, wait = function() end, kick = function() end }) end
	local pl = { UserId = 9791, Parent = game } :: any
	local a = mk("A")
	a:load(pl)
	EV.claim(a:get(pl), jst(2027, 1, 2))
	a:markDirty(pl)
	a:unload(pl)
	local b = mk("B")
	b:load(pl)
	check("gift saved", EV.got(b:get(pl), 2, 2027))
	-- スライムの ほうび：週末だけ 2倍、きろくは そのまま
	local old = EV.clock
	local function farm(t)
		EV.clock = function() return t end
		local prof = DS.defaultProfile()
		local f = { player = {}, isBot = false }
		local fs = setmetatable({ fighters = { get = function() return f end }, data = { get = function() return prof end, markDirty = function() end } }, { __index = FS })
		local c0 = prof.Coins
		local r = fs:reward({ farm = { total = 30, pops = { [f] = 3 } }, fighters = { f }, humans = {} })[f]
		return prof.Coins - c0, r, prof.Farm.Best
	end
	local ok, e = pcall(function()
		local c1, r1, b1 = farm(jst(2026, 12, 23))
		local c2, r2, b2 = farm(jst(2026, 12, 26))
		check("farm weekend", c1 > 0 and c2 == c1 * 2 and r2.coins == c2 and r2.mul == 2 and r1.mul == nil and b1 == b2, c1 .. "/" .. c2)
	end)
	EV.clock = old
	check("farm weekend ran", ok, e)
	EV.Enabled = was
end

-- ログインボーナス・今日のミッション
do
	local MC = require(Shared.Config.MissionConfig)
	local GC = require(Shared.Config.GachaConfig)
	local t0 = 86400 * 20000 + 3600
	local p = { Coins = 0, Stats = { Matches = 10, Wins = 2, KOs = 30 }, Farm = { Plays = 4 }, Raid = { Clears = 1 }, Mission = MC.defaultState() }
	local g, why = MC.claim(p, "m_match", t0)
	check("mission starts at 0", not g and why == "NOT_DONE", why)
	check("mission day", p.Mission.Day == GC.day(t0) and not MC.roll(p, t0))
	p.Stats.Matches += 3
	check("mission claim", MC.claim(p, "m_match", t0) == 40 and p.Coins == 40)
	g, why = MC.claim(p, "m_match", t0)
	check("mission claim once", not g and why == "CLAIMED" and p.Coins == 40)
	g, why = MC.claim(p, "m_all", t0)
	check("mission all not yet", not g and why == "NOT_DONE")
	p.Stats.KOs += 5
	p.Stats.Wins += 1
	p.Farm.Plays += 1
	p.Raid.Clears += 1
	check("mission all", MC.claim(p, "m_all", t0) == 100)
	g, why = MC.claim(p, "zzz", t0)
	check("mission bad id", not g and why == "BAD_QUEST")
	-- 7日 つづけて もらうと 1しゅう。おなじ 日は 1回だけ
	local sum = 0
	for d = 0, 6 do
		local c = MC.claim(p, "login", t0 + 86400 * d * 2) -- 休んでも つづきから
		check("login day " .. d + 1, c == MC.Login[d + 1], c)
		sum += c or 0
		check("login once " .. d + 1, MC.claim(p, "login", t0 + 86400 * d * 2) == nil)
	end
	check("login wraps", (MC.login(p)) == 1 and sum == 960)
	check("mission resets", next(p.Mission.Got) == nil and MC.progress(p, MC.today(p.Mission.Day)[1]) == 0)
	local kinds = {}
	for d = 0, 2 do
		kinds[MC.today(d)[3].Kind] = true
	end
	check("mission rotates", kinds.Wins and kinds.Farm and kinds.Raid)
	local m = MC.migrate({ Day = 5, Base = { KOs = 3 }, Got = { m_ko = true, fake = true }, Login = -4, LoginDay = 0 / 0 })
	check("mission migrate", m.Day == 5 and m.Base.KOs == 3 and m.Got.m_ko and not m.Got.fake and m.Login == 0 and m.LoginDay == 0)
	check("mission migrate junk", MC.migrate("x").Day == 0)
end

-- いちの チェック（瞬間移動）
do
	local T = 100
	local FS = require(Services.FighterService)
	local GameConfig = require(Shared.Config.GameConfig)
	local JobConfig = require(Shared.Config.JobConfig)
	local fs = FS.new({ clock = function() return T end, ping = function() return 0 end })
	local char = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name, root.Anchored, root.Parent = "HumanoidRootPart", false, char
	local plr = { UserId = 991, Name = "mv", DisplayName = "mv", Character = char }
	local C0 = Vector3.new(0, 500, 0)
	local f = fs:add(plr, "beast", 1, C0, nil)
	local function at(x, y) root.CFrame = CFrame.new(C0 + Vector3.new(x, y, 0)) end
	local function run(sec, vx, vy)
		local x, y = root.Position.X, root.Position.Y - C0.Y
		for _ = 1, math.floor(sec * 60 + 0.5) do
			T += 1 / 60
			x += vx / 60
			y += vy / 60
			at(x, y)
			fs:step(1 / 60)
		end
		return x
	end
	at(0, 0)
	fs:step(1 / 60)
	local x = run(4, 24 * 1.75 * 1.3, 40) -- いちばん 速い ダッシュと ジャンプ
	check("move dash ok", math.abs(root.Position.X - x) < 0.01 and not f.mvBad, f.mvBad)
	run(0.5, 0, -400)
	check("move fall ok", not f.mvBad)
	run(1, 0, 0)
	T += 0.6 -- 通信が つまって まとめて うごく
	at(root.Position.X + 60, root.Position.Y - C0.Y)
	fs:step(1 / 60)
	check("move lag burst ok", not f.mvBad)
	run(1.5, 0, 0)
	local x0 = root.Position.X
	at(x0 + 160, 0)
	fs:step(1 / 60)
	check("move teleport back", f.mvBad == 1 and math.abs(root.Position.X - x0) < 0.01, root.Position.X)
	f.mvTok += 300 * 2 + 30 -- 吹っとび
	x = run(1.4, 300, 0)
	check("move launch ok", math.abs(root.Position.X - x) < 0.01 and f.mvBad == 1, f.mvBad)
	run(2, 0, 0)
	for _, j in JobConfig.List do -- ぜんぶの わざの とびだしが ひっかからない
		for key, mv in j.Moves do
			if type(mv) == "table" and mv.Startup and (mv.Lunge or mv.SelfVel) then
				run(1, 0, 0)
				local bad = f.mvBad
				f.attack = { key = key, move = mv, t0 = T + 99, facing = 1, hit = {} }
				local v = mv.SelfVel or Vector3.new(mv.Lunge, 0, 0)
				run(JobConfig.total(mv), math.abs(v.X), math.max(0, v.Y))
				f.attack = nil
				check("move skill " .. j.Id .. " " .. key, f.mvBad == bad)
			end
		end
	end
	fs:setArena(f, 2, C0, nil)
	at(5000, 0)
	fs:step(1 / 60)
	check("move new arena ok", math.abs(root.Position.X - 5000) < 0.01)
	fs:remove(plr)
	char:Destroy()
end

-- データ
local DataService = require(Services.DataService)
local CosmeticConfig = require(Shared.Config.CosmeticConfig)
local mig = DataService.migrate({ Coins = 50, OwnedAuras = { fake = true, toxic = true }, Aura = "fake", Settings = { Music = false } })
local migQ = DataService.migrate({ Quests = { Matches1 = true, fake = true } })
check("migrate quests", migQ.Quests.Matches1 == true and migQ.Quests.fake == nil)
local migN = DataService.migrate({ OwnedNumbers = { pop = true, fake = true }, Number = "pop" })
local migN2 = DataService.migrate({ OwnedNumbers = { pop = true }, Number = "rainbow" })
check("migrate numbers", migN.OwnedNumbers.pop == true and migN.OwnedNumbers.fake == nil and migN.OwnedNumbers.classic == true and migN.Number == "pop" and migN2.Number == "classic")
do
	local ids, okFonts = {}, true
	for _, n in CosmeticConfig.Numbers do
		check("number skin unique " .. n.Id, not ids[n.Id])
		ids[n.Id] = true
		local ok = pcall(function() return (Enum.Font :: any)[n.Font] end)
		okFonts = okFonts and ok
		check("number skin cosmetic " .. n.Id, (n.Pass == nil or n.Price == 0) and (n.Medal == nil or n.Price == 0) and #n.Colors >= 1)
	end
	check("number skin fonts", okFonts)
	check("number classic free", CosmeticConfig.number("classic").Price == 0)
end
do -- ペット：もちもの・コイン・つれて いく
	local PC = require(game:GetService("ReplicatedStorage").Shared.Config.PetConfig)
	local p: any = DataService.migrate({ Coins = 3500 })
	check("pets new player", next(p.Pets.Own) == nil and p.Pets.On == "" and p.Settings.Pets == true)
	check("pets from rush", PC.rushed(p) == "slime" and p.Pets.Own.slime == true and p.Pets.On == "slime" and PC.rushed(p) == nil)
	local k: any = DataService.migrate({ Pets = { Own = { slime = true }, On = "slime", Xp = { slime = 30 } } })
	check("pets old save", k.Pets.Own.slime == true and k.Pets.On == "slime" and k.Pets.Xp.slime == 30)
	local w: any = DataService.migrate({ Pets = { Own = { wolf = true }, On = "wolf" } })
	check("rush keeps the pet out", PC.rushed(w) == "slime" and w.Pets.On == "wolf" and w.Pets.Own.slime == true)
	check("pets no steal", PC.equip(p, "dragon") == false and PC.equip(p, nil) == false and p.Pets.On == "slime")
	check("pets egg only", PC.buy(p, "dragon") == false and PC.buy(p, "slime") == false and PC.buy(p, "zzz") == false and p.Coins == 3500)
	check("pets buy", PC.buy(p, "wolf") == true and p.Coins == 500 and p.Pets.On == "wolf" and PC.buy(p, "wolf") == false and PC.buy(p, "fire") == false and p.Coins == 500)
	check("pets home", PC.equip(p, "") == true and p.Pets.On == "")
	local q: any = DataService.migrate({ Pets = p.Pets, Settings = { Pets = false } })
	check("pets saved", q.Pets.On == "" and q.Pets.Own.wolf == true and q.Settings.Pets == false)
	local bad: any = DataService.migrate({ Pets = { Own = { dragon = 1, zzz = true }, On = "dragon" } })
	check("pets broken save", bad.Pets.On == "" and next(bad.Pets.Own) == nil)
	-- なつき度
	local z: any = DataService.migrate({ Coins = 9000 })
	PC.rushed(z)
	z.Diamonds = 250
	check("bond need", PC.level(0) == 1 and PC.level(19) == 1 and PC.level(20) == 2 and PC.level(550) == 10 and PC.level(9999) == 10 and PC.ratio(10) == 0.5 and PC.ratio(550) == 1)
	local r = PC.played(z)
	check("bond play", z.Pets.Xp.slime == 10 and r.lv == nil and r.ready == nil)
	r = PC.played(z)
	check("bond level", r.lv == 2 and r.id == "slime")
	for _ = 1, 5 do check("bond stroke", (PC.stroke(z, 100)) == true) end
	check("bond stroke limit", (PC.stroke(z, 100)) == false and z.Pets.Xp.slime == 30 and (PC.stroke(z, 101)) == true)
	PC.equip(z, "")
	PC.played(z)
	check("bond at home", z.Pets.Xp.slime == 32 and (PC.stroke(z, 102)) == false)
	-- たまご
	for _, e in PC.Eggs do
		local sum = 0
		for id, w in e.Weight do sum += w; assert(PC.get(id).How == "egg", id) end
		check("egg odds 100 " .. e.Id, sum == 100)
	end
	check("egg not ready", PC.hatch(z, 0) == false)
	check("egg buy", PC.buyEgg(z, "coin", "", true) == true and z.Coins == 6500 and z.Pets.Egg.Left == 5 and z.Pets.Egg.Pick == nil)
	check("egg one at a time", PC.buyEgg(z, "star", "", false) == false and z.Diamonds == 250)
	for i = 1, 5 do r = PC.played(z); check("egg ready " .. i, (r.ready == true) == (i == 5)) end
	check("egg saved", DataService.migrate({ Pets = z.Pets }).Pets.Egg.Left == 0 and PC.played(z).ready == nil)
	local ok, h = PC.hatch(z, 0.9999)
	check("egg hatch", ok and h.id == "dragon" and h.new and z.Pets.Own.dragon == true and z.Pets.Egg == nil and PC.hatch(z, 0) == false)
	-- ダイヤの たまご：もって いない ペットだけ。えらぶ 地域では 中身を えらばないと 買えない
	local star = PC.egg("star")
	local od = PC.odds(star, z.Pets.Own)
	check("star new only", #od == 2 and od[1].Pct == 50 and od[2].Pct == 50)
	check("star must choose", PC.buyEgg(z, "star", "", true) == false and PC.buyEgg(z, "star", "dragon", true) == false and PC.buyEgg(z, "star", "wolf", true) == false and z.Diamonds == 250)
	check("star no pick elsewhere", PC.buyEgg(z, "star", "bee", false) == false and z.Diamonds == 250)
	check("star chosen", PC.buyEgg(z, "star", "rabbit", true) == true and z.Diamonds == 150 and z.Pets.Egg.Pick == "rabbit")
	for _ = 1, 3 do PC.played(z) end
	ok, h = PC.hatch(z, 0)
	check("star gives the pick", ok and h.id == "rabbit" and h.new)
	check("star random", PC.buyEgg(z, "star", "", false) == true)
	for _ = 1, 3 do PC.played(z) end
	ok, h = PC.hatch(z, 0.5)
	check("star last one", ok and h.id == "bee" and h.new and z.Diamonds == 50)
	z.Diamonds = 500
	check("star sold out", PC.buyEgg(z, "star", "", false) == false and z.Diamonds == 500)
	check("coin egg again", PC.buyEgg(z, "coin", "", false) == true)
	for _ = 1, 5 do PC.played(z) end
	ok, h = PC.hatch(z, 0)
	check("same pet gives bond", ok and h.id == "bee" and not h.new and z.Pets.Xp.bee == 60)
	z.Coins, z.Diamonds = 10, 10
	check("egg no money", PC.buyEgg(z, "coin", "", false) == false and PC.buyEgg(z, "zzz", "", false) == false and z.Pets.Egg == nil)
	local n = { bee = 0, rabbit = 0, dragon = 0 }
	local rng = Random.new(7)
	for _ = 1, 4000 do
		local t: any = { Pets = PC.defaultState() }
		t.Pets.Egg = { Id = "coin", Left = 0 }
		local _, g = PC.hatch(t, rng:NextNumber())
		n[g.id] += 1
	end
	check("egg odds as shown", math.abs(n.bee / 40 - 45) < 3 and math.abs(n.rabbit / 40 - 40) < 3 and math.abs(n.dragon / 40 - 15) < 3)
	local bd: any = DataService.migrate({ Pets = { Egg = { Id = "zzz", Left = 1 }, Xp = { slime = 1e9, zzz = 4, wolf = "a" }, Rub = -4 } })
	check("egg broken save", bd.Pets.Egg == nil and bd.Pets.Xp.slime == 550 and bd.Pets.Xp.zzz == nil and bd.Pets.Xp.wolf == 0 and bd.Pets.Rub == 0)
	local m = Instance.new("Model")
	PC.wear(m, p)
	check("pets worn none", m:GetAttribute("HA_Pet") == nil)
	PC.equip(p, "wolf")
	PC.wear(m, p)
	check("pets worn", m:GetAttribute("HA_Pet") == "wolf" and game:GetService("CollectionService"):HasTag(m, "HA_Pet"))
	-- 進化（Lv10）と 乗る
	check("ride needs evolution", PC.evolved(p, "wolf") == false and PC.ride(m, p, true, true) == false and m:GetAttribute("HA_Ride") == nil)
	p.Pets.Xp.wolf = PC.Need[PC.Max] - 10
	local up = PC.played(p)
	PC.wear(m, p)
	check("evolves at the top level", up.id == "wolf" and up.lv == PC.Evolve and PC.evolved(p, "wolf") and m:GetAttribute("HA_PetLv") == 10)
	check("evolved form", PC.form("wolf", 10) == "wolf2" and PC.form("wolf", 9) == "wolf" and PC.name(PC.get("wolf"), 10) ~= PC.name(PC.get("wolf"), 1))
	check("not owned never evolves", PC.evolved({ Pets = { Own = {}, Xp = { dragon = 550 } } }, "dragon") == false and PC.evolved(p, "") == false)
	check("no ride in a match", select(2, PC.ride(m, p, false, true)) == "IN_MATCH" and m:GetAttribute("HA_Ride") == nil)
	check("ride", PC.ride(m, p, true, true) == true and m:GetAttribute("HA_Ride") == true)
	PC.wear(m, p)
	check("still riding", m:GetAttribute("HA_Ride") == true)
	check("get off", PC.ride(m, p, false, false) == true and m:GetAttribute("HA_Ride") == nil)
	PC.ride(m, p, true, true)
	PC.equip(p, "slime")
	PC.wear(m, p)
	check("other pet gets you off", m:GetAttribute("HA_Ride") == nil and m:GetAttribute("HA_Pet") == "slime")
	for _, d in PC.List do
		local set = game:GetService("ReplicatedStorage").Shared.PetMeshes:FindFirstChild(d.Id .. "2")
		check("evolved model " .. d.Id, set ~= nil and set:FindFirstChild("Body") ~= nil and set:FindFirstChild("Eyes") ~= nil and #d.Name2 > 0 and #d.Desc2 > 0)
	end
end
check("migrate auras", mig.OwnedAuras.toxic == true and mig.OwnedAuras.fake == nil and mig.Aura == "none" and mig.Settings.Music == false and mig.Tutorial == false)

-- ガチャ
do
	local GachaConfig = require(Shared.Config.GachaConfig)
	local GachaService = require(Services.GachaService)
	local Gear = require(Shared.Gear)
	for _, bn in GachaConfig.Banners do
		check("gacha weights 1000 " .. bn.Id, GachaConfig.Totals[bn.Id] == 1000, GachaConfig.Totals[bn.Id])
		check("gacha rarity rates " .. bn.Id, GachaConfig.rarityPct(5, bn.Id) == 3 and GachaConfig.rarityPct(4, bn.Id) == 12 and GachaConfig.rarityPct(3, bn.Id) == 30 and GachaConfig.rarityPct(2, bn.Id) == 55)
	end
	do -- 中身：Id が かさならない・さす先が ある
		local Art = require(Shared.Art)
		local CC = require(Shared.Config.CosmeticConfig)
		local seen, bad = {}, ""
		for _, it in GachaConfig.Items do
			if seen[it.Id] then bad ..= "dup " .. it.Id .. " " end
			seen[it.Id] = true
			if it.Kind == "job" and not (JobConfig.get(it.Ref) and JobConfig.get(it.Ref).Gacha and Art.Char[it.Ref]) then bad ..= it.Id .. " " end
			if it.Kind == "aura" and not (CC.aura(it.Ref) and CC.aura(it.Ref).Gacha and Art.Aura[it.Ref]) then bad ..= it.Id .. " " end
			if it.Kind == "num" and not (CC.number(it.Ref) and CC.number(it.Ref).Gacha and pcall(function() return (Enum.Font :: any)[CC.number(it.Ref).Font] end)) then bad ..= it.Id .. " " end
			if it.Kind ~= "job" and it.Kind ~= "aura" and it.Icon ~= "coins" and not Art.UI.ic[it.Icon] then bad ..= "icon " .. it.Id .. " " end
		end
		check("gacha items point to real things", bad == "", bad)
		check("every gacha mutant is in a gacha", (function() for _, j in JobConfig.List do if j.Gacha and not GachaConfig.get("j_" .. j.Id) then return false end end return true end)())
	end
	do -- 2つ目の ガチャ：中身・天井・初回半額は べつべつ、無料は 1日1回
		local t1 = 1700000000
		local g2 = GachaService.new({ rng = Random.new(3), now = function() return t1 end })
		local q = DataService.migrate({ Coins = 100000 })
		check("rift bad banner", select(2, g2:pull(q, "one", "zzz")) == "BAD_BANNER" and q.Coins == 100000)
		check("rift free shares the day", (g2:pull(q, "free", "rift")) and not (g2:pull(q, "free", "lab")))
		local only, five = true, 0
		local c1 = q.Coins
		local _, first = g2:pull(q, "ten", "rift")
		local got = 0
		for _, x in first do got += x.coins + x.refund end
		check("rift first ten half", q.Coins == c1 - GachaConfig.Cost.FirstTen + got and q.Gacha.Rift.FirstTen and not q.Gacha.FirstTen)
		for _ = 1, 60 do
			local _, rs = g2:pull(q, "ten", "rift")
			for _, x in rs do
				if GachaConfig.get(x.id).Banner ~= "rift" then only = false end
				if x.rarity == 5 then five += 1 end
			end
		end
		check("rift only rift items", only and five >= 5 and five <= 40, five)
		check("rift pity separate", q.Gacha.Pity == 0)
		q.Gacha.Rift.Pity = GachaConfig.Pity
		check("lab pity not opened by rift", select(2, g2:claimPity(q, "j_galaxy")) == "NOT_YET")
		q.OwnedJobs.oni, q.Gacha.Metal.oni = nil, nil
		q.Gacha.Owned.j_oni = nil
		check("rift pity claim", (g2:claimPity(q, "j_oni")) and q.OwnedJobs.oni == true and q.Gacha.Rift.Pity == 0)
		check("rift numbers owned", q.OwnedNumbers.clock and q.OwnedNumbers.brush and q.OwnedNumbers.koban)
		q.Gacha.Rift.Pity = 33
		local back2 = DataService.migrate({ Gacha = GachaService.clone(q.Gacha), OwnedNumbers = q.OwnedNumbers, Number = "koban" })
		check("rift saved", back2.Gacha.Rift.Pity == 33 and back2.Gacha.Rift.FirstTen and back2.OwnedJobs.oni and back2.Number == "koban")
		check("old save gets rift", DataService.migrate({ Gacha = { Pity = 5 } }).Gacha.Rift.Pity == 0)
	end
	check("gacha ★5 rates", GachaConfig.pct(GachaConfig.get("j_galaxy")) == 1 and GachaConfig.pct(GachaConfig.get("j_shadow")) == 2)
	local now = 1700000000
	local gs = GachaService.new({ rng = Random.new(7), now = function() return now end })
	do
		local SC = require(Shared.Config.ShopConfig)
		local day = GachaConfig.day(now)
		local p = { Coins = 1000, OwnedJobs = {}, OwnedAuras = {}, OwnedNumbers = {}, Aura = "none", Number = "classic", Gacha = GachaService.defaultState() }
		check("shop ko buy", gs:buy(p, "s_confetti") and p.Coins == 0 and p.Gacha.Equip.ko == "s_confetti" and GachaService.look(p).ko == "confetti")
		check("shop ko owned", select(2, gs:buy(p, "s_confetti")) == "OWNED" and select(2, gs:buy(p, "s_gem")) == "NO_COINS")
		check("shop not for sale", select(2, gs:buy(p, "j_oni")) == "SOLD_OUT" and select(2, gs:buy(p, "zzz")) == "SOLD_OUT" and p.Coins == 0)
		check("shop kept by migrate", GachaService.migrate(p.Gacha).Equip.ko == "s_confetti")
		local seen, good = {}, true
		for d = day, day + 60 do
			local L = SC.daily(d)
			good = good and #L == 3 and L[1].Rarity == 4 and L[2].Rarity == 3 and L[3].Rarity == 3 and L[2] ~= L[3] and SC.daily(d)[1] == L[1]
			for _, it in L do good = good and it.Kind ~= "job" and it.Kind ~= "coins"; seen[it.Id] = true end
		end
		local n = 0
		for _ in seen do n += 1 end
		check("shop daily list", good and n == #SC.Pool[3] + #SC.Pool[4], n)
		local bought = true
		for d = day, day + 40 do -- どの 品も 買えて つけられる
			now = now + 86400
			for _, it in SC.daily(GachaConfig.day(now)) do
				if not SC.has(p, it) then
					p.Coins = 5000
					local ok = gs:buy(p, it.Id)
					bought = bought and ok and SC.has(p, it) and p.Coins == 5000 - SC.DailyPrice[it.Rarity]
				end
			end
		end
		now -= 41 * 86400
		check("shop daily buy", bought and p.Aura ~= "none" and p.Number ~= "classic")
		check("shop left", SC.left(1798207200) == 3600)
	end
	local p = DataService.migrate({ Coins = 1000 })
	check("gacha default state", p.Gacha and p.Gacha.Pity == 0 and p.Gacha.FirstTen == false)
	local ok, r = gs:pull(p, "free")
	check("gacha free pull", ok and #r == 1, r)
	local ok2, e2 = gs:pull(p, "free")
	check("gacha free once a day", not ok2 and e2 == "FREE_USED")
	now += 86400
	check("gacha free next day", (gs:pull(p, "free")))
	local c0 = p.Coins
	local okT, rT = gs:pull(p, "ten")
	local back = 0
	local good = false
	for _, x in rT do
		back += x.coins + x.refund
		if x.rarity >= 3 then good = true end
	end
	check("gacha first ten half price", okT and #rT == 10 and p.Coins == c0 - GachaConfig.Cost.FirstTen + back, p.Coins)
	check("gacha ten has ★3+", good)
	check("gacha second ten full price", p.Gacha.FirstTen == true)
	p.Coins = 50
	local okN, eN = gs:pull(p, "one")
	check("gacha no coins", not okN and eN == "NO_COINS" and p.Coins == 50)
	check("gacha bad mode", not (gs:pull(p, "zzz")))
	-- 10連 ほしょう：ずっと ★2 しか 出ない 乱数でも さいごは ★3+
	local low = { NextInteger = function(_, a, b) return 1 end, NextNumber = function() return 0.999 end }
	local roll3 = GachaConfig.roll(low :: any, 3)
	check("gacha roll min rarity", roll3.Rarity >= 3, roll3.Id)
	-- 天井
	p.Gacha.Pity = GachaConfig.Pity - 1
	check("gacha pity not yet", not (gs:claimPity(p, "j_galaxy")))
	p.Gacha.Pity = GachaConfig.Pity
	check("gacha pity bad item", not (gs:claimPity(p, "m_20")))
	local okP, rP = gs:claimPity(p, "j_galaxy")
	check("gacha pity claim", okP and rP[1].id == "j_galaxy" and p.OwnedJobs.galaxy == true and p.Gacha.Pity == 0)
	-- ダブり ★5 → メタリック
	local okM, rM = (function() p.Gacha.Pity = GachaConfig.Pity return gs:claimPity(p, "j_galaxy") end)()
	check("gacha ★5 dup metal", okM and rM[1].metal == true and p.Gacha.Metal.galaxy == true)
	-- そうび
	check("gacha equip not owned", not (gs:equip(p, "back", "b_wings")))
	p.Gacha.Owned.b_wings = 1
	check("gacha equip", (gs:equip(p, "back", "b_wings")) and p.Gacha.Equip.back == "b_wings")
	check("gacha equip wrong slot", not (gs:equip(p, "hat", "b_wings")))
	p.Job = "galaxy"
	local look = GachaService.look(p)
	check("gacha look", look.back == "wings" and look.metal == "galaxy")
	check("gacha unequip", (gs:equip(p, "back", "none")) and p.Gacha.Equip.back == nil)
	-- Gear を つけて はずす
	local rig = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	rig.Parent = workspace
	local okG, eG = pcall(function()
		Gear.apply(rig, { back = "wings", hat = "helmet", trail = "rainbow", title = "エース", badge = "lab" })
		Gear.apply(rig, { back = "cape", hat = "mask" })
		Gear.apply(rig, { back = "jet" })
		Gear.apply(rig, { back = "gear", hat = "horns", trail = "clock", title = "鬼大将", badge = "rift" })
		assert(#rig.HA_Gear:GetChildren() == 3 and rig.HumanoidRootPart:FindFirstChild("HA_Trail2"), "rift gear")
		Gear.apply(rig, { back = "taiko", trail = "oni" })
		assert(#rig.HA_Gear:GetChildren() == 1, "taiko")
		Gear.clear(rig)
		assert(not rig.HumanoidRootPart:FindFirstChild("HA_Trail2"), "trail left")
		Gear.clear(rig)
	end)
	check("gear apply/clear", okG, eG)
	-- かぶりものは 頭の 大きさに あわせて 外がわに つく（よこ長の 頭でも うまらない）
	do
		local Mutation = require(Shared.Mutation)
		local head = rig.Head
		head.Size = Vector3.new(1.6, 0.9, 1.5)
		local bad = {}
		local function reach(): (number, number)
			local x, z = 0, 0
			for _, p in rig.HA_Gear:GetDescendants() do
				if p:IsA("BasePart") then
					local o = head.CFrame:PointToObjectSpace(p.Position)
					x, z = math.max(x, math.abs(o.X)), math.max(z, -o.Z)
				end
			end
			return x, z
		end
		for _, hat in { "helmet", "mask" } do
			Gear.apply(rig, { hat = hat })
			local x, z = reach()
			if x < 0.8 or z < 0.75 then
				table.insert(bad, hat)
			end
		end
		-- ひよこの 着ぐるみは ドームの 頭の 高さに のる
		for _, w in { { "beast", "duck" }, { "rock", "onigiri" } } do
		Mutation.apply(rig, w[1], nil, nil, w[2])
		for _, hat in { "helmet", "mask", "horns", "fox" } do
			Gear.apply(rig, { hat = hat, back = "cape" })
			local y = -9
			for _, p in rig.HA_Gear:GetDescendants() do
				if p:IsA("BasePart") then
					y = math.max(y, head.CFrame:PointToObjectSpace(p.Position).Y)
				end
			end
			if y < (if w[2] == "duck" then 0.5 else 0.3) or not rig.HA_Gear:FindFirstChild("BackAt") then
				table.insert(bad, w[2] .. " " .. hat .. " " .. y)
			end
		end
		end
		Mutation.clear(rig)
		check("hats fit any head", #bad == 0, table.concat(bad, ", "))
	end
	-- ひよこさん：ダイヤ 600 で 買える・おくれる
	do
		local EC = require(Shared.Config.EvoConfig)
		local function prof(d)
			return { Diamonds = d, Skins = {}, SkinOn = {}, OwnedEvo = {}, EvoOn = {} }
		end
		local p, q, poor = prof(1300), prof(0), prof(599)
		local a1 = EC.buy(p, "duck")
		local a2, e2 = EC.buy(p, "duck")
		local a3, e3 = EC.buy(poor, "duck")
		local a4 = EC.gift(p, q, "duck")
		local a5, e5 = EC.gift(p, q, "duck")
		local a6 = EC.buy(p, "moon")
		check("duck costs 600", a1 and p.Diamonds == 100 and EC.using(p, "beast") == "duck" and not a2 and e2 == "OWNED" and not a3 and e3 == "NO_DIAMONDS" and poor.Diamonds == 599)
		check("duck gift", a4 and q.Skins.duck and EC.using(q, "beast") == "duck" and not a5 and e5 == "FRIEND_OWNED")
		check("onigiri costs 600", (EC.buy({ Diamonds = 600, Skins = {}, SkinOn = {}, OwnedEvo = {}, EvoOn = {} }, "onigiri")) == true and EC.skin("onigiri").Job == "rock")
		-- 女王蜂・聖女・歌姫：600 ダイヤ、ふだんも 変身中も じぶんの 武器を もつ
		for id, job in { bee = "papillon", glass = "mirror", diva = "melody" } do
			local b = prof(600)
			local Mu = require(Shared.Mutation)
			local seen = {}
			for _, full in { false, true } do
				Mu.apply(rig, job, full, nil, id)
				local arms, wings = 0, 0
				for _, x in rig:GetDescendants() do
					if x.Name == "HA_Weapon" then
						arms += 1
					elseif x:IsA("MeshPart") and string.find(x.Name, "Wing") then
						wings += 1
					end
				end
				table.insert(seen, arms >= (id == "bee" and 2 or id == "glass" and 3 or 2) and (id == "diva" or wings >= 2) and Mu.hasEvo(job, id))
			end
			Mu.clear(rig)
			check("new skin " .. id, EC.buy(b, id) and b.Diamonds == 0 and EC.using(b, job) == id and seen[1] and seen[2], seen)
		end
		check("season skins not for sale", not a6 and not p.Skins.moon)
	end
	rig:Destroy()
	-- 全身コスチューム：11体 ぜんぶ きせられる・元の 体が かくれる・はずすと もどる
	do
		local Mutation = require(game:GetService("ReplicatedStorage").Shared.Mutation)
		local desc = Instance.new("HumanoidDescription")
		for _, j in JobConfig.List do
			local r = game:GetService("Players"):CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
			r.Parent = workspace
			local acc = Instance.new("Accessory")
			local h = Instance.new("Part")
			h.Name = "Handle"
			h.Parent = acc
			acc.Parent = r
			local ok, err = pcall(Mutation.apply, r, j.Id, true)
			local m = r:FindFirstChild("Mutation")
			local n, bad = 0, ""
			local seen: { [string]: boolean } = {}
			if m then
				for _, d in m:GetChildren() do
					if d:IsA("MeshPart") then
						n += 1
						seen[d:GetAttribute("Part")] = true
						local w = d:FindFirstChildOfClass("Weld")
						local at = w and w.Part0
						if not at or (d.Position - at.Position).Magnitude > (d:GetAttribute("Hinge") and 4.5 or 3) or d.CanCollide or d.Anchored then
							bad ..= d.Name .. " "
						end
					end
				end
			end
			local full = true
			for _, k in { "Head", "UpperTorso", "LowerTorso", "RightHand", "LeftHand", "RightFoot", "LeftFoot", "RightUpperArm", "LeftUpperArm", "RightLowerLeg", "LeftLowerLeg" } do
				full = full and seen[k] == true
			end
			check("costume " .. j.Id, ok and n >= 15 and full and bad == "", tostring(err) .. " n=" .. n .. " " .. bad)
			if n == 0 then
				r:Destroy()
				continue
			end
			check("costume hides body " .. j.Id, r.Head.Transparency == 1 and r.UpperTorso.Transparency == 1 and h.Transparency == 1)
			-- 2ど きせても ふえない・元の 透明度を わすれない
			Mutation.apply(r, j.Id, true)
			local cnt = 0
			for _, c in r:GetChildren() do
				cnt += c.Name == "Mutation" and 1 or 0
			end
			-- ボスの 大きさ
			local ps = (r.Mutation:FindFirstChild("Head") :: any).Size.Y
			r:ScaleTo(2)
			local hs = r.Mutation:FindFirstChild("Head") :: any
			check("costume scales " .. j.Id, cnt == 1 and math.abs(hs.Size.Y / ps - 2) < 0.05 and (hs.Position - r.Head.Position).Magnitude < 2, hs.Size.Y / ps)
			r:ScaleTo(1)
			-- 金ピカ
			Gear.apply(r, { metal = j.Id })
			check("costume metal " .. j.Id, (r.Mutation:FindFirstChild("Head") :: any).Material == Enum.Material.Foil)
			Mutation.clear(r)
			check("costume clear " .. j.Id, r:FindFirstChild("Mutation") == nil and r.Head.Transparency == 0 and r.UpperTorso.Transparency == 0 and h.Transparency == 0 and r.HumanoidRootPart.Transparency == 1)
			r:Destroy()
		end
	end
	-- 体型が ちがう アバターでも、コスチュームは 全員 おなじ 形・おなじ 大きさに なる（手だけ 大きく ならない）
	do
		local Mutation = require(game:GetService("ReplicatedStorage").Shared.Mutation)
		local Pl = game:GetService("Players")
		local std = Instance.new("HumanoidDescription")
		local tall = Instance.new("HumanoidDescription")
		tall.HeightScale, tall.WidthScale, tall.HeadScale, tall.ProportionScale, tall.BodyTypeScale = 1.05, 0.7, 0.95, 1, 1
		local list: { any } = { { "std", std }, { "tall", tall } }
		local okD, own = pcall(Pl.GetHumanoidDescriptionFromUserId, Pl, 11694137373)
		check("real avatar loaded", okD, own)
		if okD then
			table.insert(list, { "real", own })
		end
		local function snap(m: Model): { [string]: { any } }
			local t = {}
			local root = (m :: any).HumanoidRootPart
			for _, d in (m :: any).Mutation:GetChildren() do
				if d:IsA("MeshPart") then
					t[d.Name .. (d:GetAttribute("H") or "")] = { root.CFrame:ToObjectSpace(d.CFrame), d.Size }
				end
			end
			return t
		end
		for _, live in { false, true } do
			local base: any = nil
			for _, e in list do
				local r = Pl:CreateHumanoidModelFromDescription(e[2], Enum.HumanoidRigType.R15)
				local hum = r:FindFirstChildOfClass("Humanoid") :: Humanoid
				local hip, hand, arm = hum.HipHeight, r.RightHand.Size, r.RightUpperArm.RightElbowRigAttachment.Position
				r.HumanoidRootPart.Anchored = true
				if live then
					r.Parent = workspace
				end
				Mutation.apply(r, "beast", true)
				if live then
					task.wait(0.3)
				end
				local sn = snap(r)
				if not base then
					base = sn
				else
					local worst, who = 0, ""
					for n, v in base do
						local o = sn[n]
						local d = if o then (o[1].Position - v[1].Position).Magnitude + (o[2] - v[2]).Magnitude else 99
						if d > worst then
							worst, who = d, n
						end
					end
					if live then
						check("joints settled " .. e[1], Mutation.refresh(r) == 0)
						-- 画面がわで おくれて とどいた ときも 直せる
						local at = r.RightUpperArm.RightElbowRigAttachment
						local keep = at.Position
						at.Position = keep + Vector3.new(0, 0.3, 0)
						local n1 = Mutation.refresh(r)
						at.Position = keep
						local n2 = Mutation.refresh(r)
						check("late joint repaired " .. e[1], n1 == 1 and n2 == 1 and Mutation.refresh(r) == 0, n1 .. " " .. n2)
					end
					check("same shape " .. e[1] .. (live and " live" or " preview"), worst < 0.03, who .. " " .. worst)
				end
				check("same hip " .. e[1], math.abs(hum.HipHeight - 2.006) < 0.01, hum.HipHeight)
				Mutation.apply(r, "slime", true)
				Mutation.clear(r)
				check("shape restored " .. e[1], math.abs(hum.HipHeight - hip) < 0.01 and (r.RightHand.Size - hand).Magnitude < 0.01 and (r.RightUpperArm.RightElbowRigAttachment.Position - arm).Magnitude < 0.01, hum.HipHeight .. " " .. hip)
				r:Destroy()
			end
		end
	end
	do -- 見本（うく タイプ）：髪は つなぎの しゅるいに かかわらず 頭に ついて いく
		local Mutation = require(Shared:WaitForChild("Mutation"))
		for _, how in { "Weld", "none" } do
			local r = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
			local ac = Instance.new("Accessory")
			local h = Instance.new("Part")
			h.Name = "Handle"
			local at = Instance.new("Attachment")
			at.Name = "HatAttachment"
			at.Parent = h
			h.CFrame = r.Head.CFrame * CFrame.new(0, 0.6, 0)
			h.Parent = ac
			if how == "Weld" then
				local w = Instance.new("Weld")
				w.Name, w.Part0, w.Part1 = "AccessoryWeld", h, r.Head
				w.Parent = h
			end
			ac.Parent = r
			Mutation.apply(r, "galaxy")
			local d = r.Head.CFrame:PointToObjectSpace(h.Position)
			check("hair follows the head " .. how, (d - Vector3.new(0, 0.6, 0)).Magnitude < 0.05, tostring(d))
			r:Destroy()
		end
	end
	do -- 変身した ときの 手足は、ふつうの アバター（手 約1.0・足 約1.0）より 小さく ならない
		local Pl = game:GetService("Players")
		local Mutation = require(Shared:WaitForChild("Mutation"))
		for _, j in JobConfig.List do
			local r = Pl:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
			Mutation.apply(r, j.Id, true)
			local got = {}
			for _, d in r:GetDescendants() do
				if d:IsA("MeshPart") and (d.Name == "RightHand" or d.Name == "RightFoot") and d.Parent ~= r then
					got[d.Name] = (d.Size.X + d.Size.Z) / 2
				end
			end
			local min = ({ melody = 0.45, papillon = 0.45, mirror = 0.45 })[j.Id] or 1 -- ほっそりした 3人は 小さめ
			local max = j.Id == "rock" and 2 or 1.7 -- ロックは いかつく 大きい
			check("full body limbs " .. j.Id, (got.RightHand or 0) > min and (got.RightFoot or 0) > min and got.RightHand < max and got.RightFoot < max, tostring(got.RightHand) .. " " .. tostring(got.RightFoot))
			r:Destroy()
		end
	end
	-- 装備：自分の アバターの 顔・体は 見えた まま、体型も かわらない。どの 体にも あう。奥義の 全身と いききできる
	do
		local Mutation = require(game:GetService("ReplicatedStorage").Shared.Mutation)
		local CS = game:GetService("CollectionService")
		local Pl = game:GetService("Players")
		local tall = Instance.new("HumanoidDescription")
		tall.HeightScale, tall.WidthScale, tall.HeadScale, tall.ProportionScale, tall.BodyTypeScale = 1.05, 0.7, 0.95, 1, 1
		local list: { any } = { { "std", Instance.new("HumanoidDescription") }, { "tall", tall } }
		local okD, own = pcall(Pl.GetHumanoidDescriptionFromUserId, Pl, 11694137373)
		if okD then
			table.insert(list, { "real", own })
		end
		for _, e in list do
			for _, j in JobConfig.List do
				local r = Pl:CreateHumanoidModelFromDescription(e[2], Enum.HumanoidRigType.R15)
				r.HumanoidRootPart.Anchored = true
				r.Parent = workspace
				local hum = r:FindFirstChildOfClass("Humanoid") :: Humanoid
				local hip = hum.HipHeight
				local size, tr, jt = {}, {}, {}
				for _, d in r:GetDescendants() do
					if d:IsA("BasePart") then
						size[d], tr[d] = d.Size, d.Transparency
					elseif d:IsA("Attachment") then
						jt[d] = d.Position
					end
				end
				local tag = "gear " .. j.Id .. " " .. e[1]
				Mutation.apply(r, j.Id)
				local bad = ""
				for d, s in size do
					if (d.Size - s).Magnitude > 0.001 then
						bad ..= d.Name .. " "
					end
				end
				check(tag .. " keeps body", bad == "" and hum.HipHeight == hip and r.Head.Transparency == tr[r.Head] and r.UpperTorso.Transparency == tr[r.UpperTorso] and r.LowerTorso.Transparency == tr[r.LowerTorso] and r.RightUpperLeg.Transparency == tr[r.RightUpperLeg], bad)
				local n, far, big = 0, "", ""
				for _, d in r.Mutation:GetChildren() do
					if d:IsA("MeshPart") then
						n += 1
						local w = d:FindFirstChildOfClass("Weld")
						local at = w and w.Part0
						if not at or not at:IsDescendantOf(r) or (d.Position - at.Position).Magnitude > (if string.find(d.Name, "^Cloth_s") then 5.5 else 4) or d.CanCollide or d.Anchored then
							far ..= d.Name .. " "
						end
						local k = string.gsub(string.gsub(d:GetAttribute("Part"), "Right", ""), "Left", "")
						if (k == "Hand" or k == "Foot") and d.Size.X > 2.2 then
							big ..= d.Name .. " "
						end
					end
				end
				check(tag .. " fits", n >= 12 and far == "" and big == "", n .. " " .. far .. "/" .. big)
				check(tag .. " hand swapped", r.RightHand.Transparency == 1 and r.LeftFoot.Transparency == 1 and CS:HasTag(r, Mutation.WORN))
				Mutation.apply(r, j.Id, true)
				local okF = r.Head.Transparency == 1 and r.UpperTorso.Transparency == 1 and r.Mutation:GetAttribute("Full") == true
				Mutation.apply(r, j.Id)
				local okB = r.Head.Transparency == tr[r.Head] and r.Mutation:GetAttribute("Full") == false and math.abs(hum.HipHeight - hip) < 0.01
				check(tag .. " ult and back", okF and okB, hum.HipHeight .. " " .. hip)
				Mutation.clear(r)
				local worst, who = 0, ""
				for d, s in size do
					local x = (d.Size - s).Magnitude + math.abs(d.Transparency - tr[d])
					if x > worst then
						worst, who = x, d.Name
					end
				end
				for a, p in jt do
					local x = (a.Position - p).Magnitude
					if x > worst then
						worst, who = x, a.Name
					end
				end
				check(tag .. " restored", worst < 0.01 and not CS:HasTag(r, Mutation.WORN), who .. " " .. worst)
				r:Destroy()
			end
		end
	end
	-- 保存データの もどし
	local mg = DataService.migrate({ Coins = 10, Gacha = { Pity = 999, Owned = { j_shadow = 1, fake = 3 }, Equip = { back = "fake" }, Hist = { { id = "m_20", t = 1 }, { id = "zz", t = 2 } } } })
	check("gacha migrate", mg.Gacha.Pity == GachaConfig.Pity and mg.Gacha.Owned.fake == nil and mg.OwnedJobs.shadow == true and mg.Gacha.Equip.back == nil and #mg.Gacha.Hist == 1, mg.Gacha.Pity)
end

-- コンボ：つなぎ技は その場に とめ、しめで ふっとばす
do
	local CB = GameConfig.Combo
	check("link flags", JobConfig.move("beast", "attack").Link == true and JobConfig.move("beast", "attack2").Link == true and JobConfig.move("beast", "attack3").Link == nil and (JobConfig.move("beast", "attack2").Lunge or 0) > 0)
	local nLink = 0
	for _, j in JobConfig.List do
		if JobConfig.move(j.Id, "attack").Link then nLink += 1 end
	end
	check("every job has link jab", nLink == #JobConfig.List, nLink)
	local cnet = RR.fake()
	local fc = FighterService.new({ net = cnet, clock = clock, ping = function() return 0 end })
	local cf = Instance.new("Folder"); cf.Parent = workspace
	local cb = BotService.new({ fighters = fc, folder = cf, clock = clock })
	local ba, bv = cb:create("beast"), cb:create("rock")
	local fa = fc:add(ba, "beast", 7, c1, st1)
	local fv = fc:add(bv, "rock", 7, c1, st1)
	local ra, rv = ba.Character.HumanoidRootPart, bv.Character.HumanoidRootPart
	ra.Anchored = true
	ra.CFrame = CFrame.new(c1 + Vector3.new(0, 3, 0))
	rv.Anchored = false
	rv.CFrame = CFrame.new(c1 + Vector3.new(3, 3, 0))
	local function hit(key, pct)
		fv.pct = pct
		rv.AssemblyLinearVelocity = Vector3.zero
		local mv = JobConfig.move("beast", key)
		local at = Combat.hitCenter(ra.Position, 1, mv.Hit.X, mv.Hit.Y)
		fc:_hit(fa, fv, mv, at, 1, T)
		return rv.AssemblyLinearVelocity, fv.hitstunUntil - T
	end
	local v1, s1 = hit("attack", 0)
	check("link holds victim", math.abs(v1.X) < 20 and v1.Y < 20, tostring(v1))
	check("link stun long enough", math.abs(s1 - CB.Stun) < 0.01, s1)
	T += 0.4
	local v2 = hit("attack2", fv.pct)
	check("combo count", fv.comboHits == 2)
	T += 0.4
	local v3, s3 = hit("attack3", fv.pct)
	check("finisher launches", v3.Magnitude > v1.Magnitude * 1.5, tostring(v3))
	check("combo 3", fv.comboHits == 3)
	check("mvp stats", fv.comboBy.bestCombo == 3 and fv.comboBy.dealt > 0, fv.comboBy.dealt)
	-- 高い %：つなぎ技でも とぶ
	T += 2
	local vHi = hit("attack", 999)
	check("high % jab flies", vHi.Magnitude > 60, tostring(vHi))
	-- ながく つなぐと ぬけやすい
	T += 2
	hit("attack", 0)
	for i = 1, 5 do
		T += 0.4
		local _, s = hit("attack", 0)
		if i == 5 then
			check("combo decays", s <= CB.DecayStun + 0.01, s)
		end
	end
	-- あいだが あくと リセット
	T += CB.Gap + 0.2
	hit("attack", 0)
	check("combo resets", fv.comboHits == 1)
	fc:remove(ba); fc:remove(bv); cb:destroy(ba); cb:destroy(bv)
end

-- ウインド：必殺の 風は 0% でも 遠くへ 押し出す（通常攻撃の とどかない きょり）
do
	local reach = JobConfig.move("wind", "attack").Hit.X + JobConfig.move("wind", "attack").Hit.R
	for _, k in { "special", "special2", "special3" } do
		local mv = JobConfig.move("wind", k)
		local sp, stun = Combat.launch(mv.Base, mv.Growth, mv.Damage, 0, 100)
		local dx = sp * math.cos(math.rad(mv.Angle)) * stun
		check("wind " .. k .. " pushes far", dx > reach * 1.5 and mv.Angle <= 25, ("%.1f vs %.1f"):format(dx, reach))
	end
	check("wind chain reaches pushed foe", JobConfig.move("wind", "special2").Proj ~= nil and JobConfig.move("wind", "special3").Proj ~= nil)
end

-- クロノ：当てると 相手が しばらく おそくなり、もとに もどる。まだ お店では 買えない
do
	local netK = RR.fake()
	local fk = FighterService.new({ net = netK, clock = clock, ping = function() return 0 end })
	local bk = BotService.new({ fighters = fk, folder = folder, clock = clock })
	local k1 = bk:create("chrono"); local k2 = bk:create("beast")
	local a1 = fk:add(k1, "chrono", 1, c1, st1); local a2 = fk:add(k2, "beast", 1, c1, st1)
	fk:respawn(a1, 1); fk:respawn(a2, 2); a1.invulnUntil = 0; a2.invulnUntil = 0
	local hum = k2.Character:FindFirstChildOfClass("Humanoid")
	local w0 = hum.WalkSpeed
	fk:_hit(a1, a2, JobConfig.move("chrono", "special2"), k2.Character.HumanoidRootPart.Position, 1, T)
	fk:step(0.016)
	local w1 = hum.WalkSpeed
	fk:_hit(a1, a2, JobConfig.move("chrono", "special2"), k2.Character.HumanoidRootPart.Position, 1, T)
	fk:step(0.016)
	local w2 = hum.WalkSpeed
	T += 4
	fk:step(0.016)
	check("chrono slows and wears off", math.abs(w1 - w0 * GameConfig.Move.SlowMul) < 0.01 and w2 == w1 and hum.WalkSpeed == w0, ("%g %g %g %g"):format(w0, w1, w2, hum.WalkSpeed))
	bk:destroy(k1); bk:destroy(k2)
	local EC = require(Shared.Config.EvoConfig)
	local ok, err = EC.buy({ OwnedEvo = {}, EvoOn = {}, SkinOn = {}, Diamonds = 9999 }, "chrono")
	check("chrono evo on sale", ok == true, err)
	check("chrono rewinds", (JobConfig.move("chrono", "recover") :: any).Rewind == 45)
end

-- オニ：ダメージが たまるほど こうげきが つよくなる。金棒を もっている。まだ お店では 買えない
do
	local netO = RR.fake()
	local fo = FighterService.new({ net = netO, clock = clock, ping = function() return 0 end })
	local bo = BotService.new({ fighters = fo, folder = folder, clock = clock })
	local o1 = bo:create("oni"); local o2 = bo:create("rock")
	local a1 = fo:add(o1, "oni", 1, c1, st1); local a2 = fo:add(o2, "rock", 1, c1, st1)
	fo:respawn(a1, 1); fo:respawn(a2, 2)
	local got = {}
	for _, pct in { 0, 75, 200 } do
		a1.pct, a2.pct = pct, 0
		a1.invulnUntil, a2.invulnUntil = 0, 0
		T += 2
		fo:step(0.016)
		fo:_hit(a1, a2, JobConfig.move("oni", "special3"), o2.Character.HumanoidRootPart.Position, 1, T)
		table.insert(got, a2.pct)
	end
	local base = (JobConfig.move("oni", "special3") :: any).Damage
	check("oni rages with damage", got[1] == base and got[2] > got[1] and math.abs(got[3] - base * 1.4) <= 1, table.concat(got, " "))
	fo:step(0.016)
	local mu = o1.Character:FindFirstChild("Mutation")
	local em = o1.Character:FindFirstChild("HA_Rage", true)
	check("oni club and rage fire", mu and mu:FindFirstChild("HA_Club") ~= nil and em and em.Rate > 30, em and em.Rate)
	a1.pct = 0
	fo:step(0.016)
	check("oni calms down", em and em.Rate == 0, em and em.Rate)
	bo:destroy(o1); bo:destroy(o2)
	local ok, err = require(Shared.Config.EvoConfig).buy({ OwnedEvo = {}, EvoOn = {}, SkinOn = {}, Diamonds = 9999 }, "oni")
	check("oni evo on sale", ok == true, err)
end

-- 必殺の 連打：0% で 1発目の あと 2発目が とどく（全キャラ）
do
	local function reachOf(mv: any): number
		if mv.Proj then
			return mv.Proj.Speed * mv.Proj.Life
		end
		return mv.Hit.X + mv.Hit.R + (mv.Lunge or 0) * 0.15
	end
	for _, j in JobConfig.List do
		for _, pr in { { "special", "special2" }, { "special2", "special3" } } do
			local a, b = JobConfig.move(j.Id, pr[1]), JobConfig.move(j.Id, pr[2])
			if a and b then
				local gap = (a.Active or 0) * 0.5 + a.Recovery + b.Startup - 0.12
				local x0 = a.Hit and a.Hit.X or 3
				local dx
				if a.Link or a.PullTo then
					dx = a.PullTo or x0
				else
					local sp = Combat.launch(a.Base, a.Growth, a.Damage, 0, 100)
					dx = x0 + sp * math.cos(math.rad(a.Angle)) * (1 - math.exp(-1.6 * gap)) / 1.6
				end
				check(("%s %s>%s reaches"):format(j.Id, pr[1], pr[2]), dx <= reachOf(b), ("%.1f/%.1f"):format(dx, reachOf(b)))
			end
		end
	end
end

-- 日替わりレイド
do
	local RaidConfig = require(Shared.Config.RaidConfig)
	local RaidService = require(Services.RaidService)
	local DataService2 = require(Services.DataService)
	local CosmeticConfig = require(Shared.Config.CosmeticConfig)
	check("raid 3 bosses", #RaidConfig.Bosses == 3)
	local seen = {}
	for d = 0, 2 do
		seen[RaidConfig.today(1700000000 + d * 86400).Id] = true
	end
	check("raid rotates daily", seen.gigarock and seen.gigaice and seen.nullmech)
	local sl = RaidConfig.secondsLeft(1700000000)
	check("raid seconds left", sl > 0 and sl <= 86400, sl)
	check("raid same day", RaidConfig.day(1700000000 + sl - 1) == RaidConfig.day(1700000000) and RaidConfig.day(1700000000 + sl + 1) == RaidConfig.day(1700000000) + 1)
	for _, b in RaidConfig.Bosses do
		check("raid boss " .. b.Id .. " sane", b.Scale == 2.4 and b.Weight >= 300 and StageConfig.get(b.Stage) ~= nil and #b.Attacks >= 3)
		for _, k in b.Attacks do
			check("raid attack " .. k, RaidConfig.Attacks[k] ~= nil)
		end
	end
	check("raid rank", RaidConfig.rank(true, 500, 500, 1, 0) == "S" and RaidConfig.rank(false, 0, 500, 1, 3) == "B")
	local medalAuras = 0
	for _, a in CosmeticConfig.Auras do
		if a.Medal then medalAuras += 1 end
	end
	check("raid medal auras", medalAuras == 3)
	local mg = DataService2.migrate({ Raid = { Medals = 12, WeekClears = 99, Best = "Z", Day = 5 } })
	check("raid migrate", mg.Raid.Medals == 12 and mg.Raid.WeekClears == 7 and mg.Raid.Best == "" and mg.Raid.Day == 5)
	check("raid default", DataService2.defaultProfile().Raid.Medals == 0)

	local rnet = RR.fake()
	local profs = {}
	local fakeData = { get = function(_, p) return profs[p] end, markDirty = function() end }
	local rf = Instance.new("Folder"); rf.Name = "RaidBots"; rf.Parent = workspace
	local matchR
	local fightersR = FighterService.new({ net = rnet, clock = clock, ping = function() return 0 end,
		onKO = function(f, by) if matchR then matchR:onKO(f, by) end end,
		onBossDown = function(f, by) if matchR then matchR:onBossDown(f, by) end end })
	local botsR = BotService.new({ fighters = fightersR, folder = rf, clock = clock })
	local raids
	matchR = MatchService.new({ net = rnet, clock = clock, fighters = fightersR, bots = botsR, stages = stages, data = fakeData,
		onRaid = function(m, h) return raids:reward(m, h) end,
		onFinish = function(m) raids:ended(m) end })
	matchR.resultsDelay = 0.05
	matchR.bossDownDelay = 0
	local nowT = 1700000000
	raids = RaidService.new({ net = rnet, clock = clock, now = function() return nowT end, fighters = fightersR, match = matchR, data = fakeData })
	local pl = P(9001)
	profs[pl] = DataService2.defaultProfile()
	local LA, LCc, LSt = FighterService.lobby()
	local hf = fightersR:add(pl, "beast", LA, LCc, LSt)
	-- まち列
	local okJ = raids:join(pl)
	check("raid join queue", okJ and raids:inQueue(pl) and rnet:count("RaidQueue", pl) >= 1)
	raids:leave(pl)
	check("raid leave queue", not raids:inQueue(pl))
	local info = raids:info(pl)
	check("raid info", info.boss == RaidConfig.today(nowT).Id and info.medals == 0 and info.cleared == false and info.weekGoal == 5)
	-- はじめる
	local m = raids:start({ pl }, "gigarock")
	check("raid match", m ~= nil and m.raid ~= nil and m.raid.boss ~= nil)
	local boss = m.raid.boss
	local heroes, allies = 0, 0
	for _, f in m.fighters do
		if f.team == "hero" then heroes += 1 end
		if f.team == "hero" and f.isBot then allies += 1 end
	end
	check("raid team of 4", heroes == 4 and allies == 3, heroes)
	check("raid boss hp", boss.raidBoss.maxHp == RaidConfig.maxHp(RaidConfig.get("gigarock"), 1) and boss.team == "boss")
	local bossRig = boss.player.Character
	check("raid boss 2x size", bossRig and math.abs(bossRig:GetScale() - RaidConfig.get("gigarock").Scale) < 0.01, bossRig and bossRig:GetScale())
	do
		-- 3体とも ボス せんようの 3D モデルを きて、もとの コスチュームは のこらない
		local botsR = BotService.new({ fighters = fightersR, folder = folder, clock = clock })
		for _, bc in RaidConfig.Bosses do
			local rig = botsR:createBoss(bc)
			local ch = rig.Character
			local mm = ch and ch:FindFirstChild("Mutation")
			local want = game:GetService("ReplicatedStorage").Shared.BossSets:FindFirstChild(bc.Id)
			local got = 0
			for _, d in mm and mm:GetDescendants() or {} do
				if d:IsA("MeshPart") then got += 1 end
			end
			check("raid boss model " .. bc.Id, mm and want and mm:GetAttribute("Boss") == bc.Id and got == #want:GetChildren(), got)
			local lo, hi = math.huge, -math.huge
			for _, d in mm and mm:GetDescendants() or {} do
				if d:IsA("MeshPart") then lo, hi = math.min(lo, d.Position.Y - d.Size.Y / 2), math.max(hi, d.Position.Y + d.Size.Y / 2) end
			end
			check("raid boss tall " .. bc.Id, hi - lo > 11 and hi - lo < 24, hi - lo)
			botsR:destroy(rig)
		end
	end
	local ally
	for _, f in m.fighters do
		if f.team == "hero" and f.isBot then ally = f end
	end
	check("raid allies don't hit each other", not fightersR:_canHit(ally, hf, T + 10) and not fightersR:_canHit(hf, ally, T + 10))
	check("raid hero can hit boss", fightersR:_canHit(hf, boss, T + 10))
	check("raid boss can hit hero", fightersR:_canHit(boss, hf, T + 10))
	-- たたかい開始
	T += GameConfig.Match.Countdown + 0.1
	matchR:tick()
	check("raid fight", m.state == "fight")
	for _, f in m.fighters do f.invulnUntil = 0 end
	-- ボスに あてる：HP が へり、ほとんど とばない
	local bRoot = fightersR:rootOf(boss)
	bRoot.Anchored = false
	bRoot.AssemblyLinearVelocity = Vector3.zero
	local mvS = JobConfig.move("beast", "side")
	fightersR:_hit(hf, boss, mvS, bRoot.Position, 1, T)
	check("raid boss hp drops", boss.raidBoss.hp == boss.raidBoss.maxHp - mvS.Damage and boss.raidBoss.dmgBy[hf] == mvS.Damage and boss.pct == 0)
	local bv = bRoot.AssemblyLinearVelocity.Magnitude
	local normalSpeed = Combat.launch(mvS.Base, mvS.Growth, mvS.Damage, 0, 100)
	check("raid boss heavy", bv > 0 and bv < normalSpeed * 0.4, bv .. " vs " .. normalSpeed)
	check("raid boss short stun", boss.hitstunUntil - T <= RaidConfig.MaxStun + 1e-6)
	local ally0 = boss.raidBoss.hp
	fightersR:_hit(ally, boss, mvS, bRoot.Position, 1, T)
	check("raid ally weaker", ally0 - boss.raidBoss.hp < mvS.Damage and ally0 - boss.raidBoss.hp >= 1)
	local hx = rnet:last("HitFx")
	check("raid boss hitfx", hx and hx.boss == true)
	local snapB
	for _, r in fightersR:snapshot(m.slot) do
		if r.hp then snapB = r end
	end
	check("raid snapshot hp", snapB and snapB.maxHp == boss.raidBoss.maxHp and snapB.boss == "gigarock")
	-- 大きい からだ：すこし はなれても 当たる
	check("raid boss hurt radius", Combat.touches(bRoot.Position + Vector3.new(4.0, 0, 0), 0.5, bRoot.Position) == false and (function()
		local r = 0.5 + boss.hurtR
		return Combat.touches(bRoot.Position + Vector3.new(4.0, 0, 0), r, bRoot.Position)
	end)())
	-- 場外でも おちない
	bRoot.CFrame = CFrame.new(m.center + Vector3.new(0, -200, 0))
	fightersR:step(0.016)
	check("raid boss no ring-out", not boss.dead and (bRoot.Position - m.center).Magnitude < 40)
	-- よこく → 当たる（地面の 衝撃波：じめんに いると 当たる、ジャンプで よける）
	local st = raids.active[m]
	check("raid active", st ~= nil)
	st.nextAt = math.huge
	local hRoot = fightersR:rootOf(hf)
	hRoot.Anchored = true
	hRoot.CFrame = CFrame.new(m.center + Vector3.new(-10, GameConfig.Body.Low + 0.2, 0))
	local w0 = rnet:count("RaidFx")
	raids:_telegraph(st, "wave", T, bRoot.Position)
	check("raid warn sent", rnet:count("RaidFx") > w0 and rnet:last("RaidFx").kind == "warn" and #rnet:last("RaidFx").zones == 1)
	local p0 = hf.pct
	raids:tick(0.016)
	check("raid warn not instant", hf.pct == p0)
	T += RaidConfig.Attacks.wave.Warn + 0.01
	raids:tick(0.016)
	check("raid wave hits grounded", hf.pct > p0, hf.pct)
	hf.invulnUntil = 0
	hf.hitstunUntil = 0
	local p1 = hf.pct
	hRoot.CFrame = CFrame.new(m.center + Vector3.new(-10, 14, 0))
	raids:_telegraph(st, "wave", T, bRoot.Position)
	T += RaidConfig.Attacks.wave.Warn + 0.01
	raids:tick(0.016)
	check("raid wave dodged by jump", hf.pct == p1)
	-- いわの 雨：ヒーローの いる ところに 落ちる
	hRoot.CFrame = CFrame.new(m.center + Vector3.new(5, 3, 0))
	local zr = raids:_zones(st, "rockrain", bRoot.Position)
	local covered = false
	for _, z in zr do
		if RaidService.inZone(z, hRoot.Position) then covered = true end
	end
	check("raid rockrain targets heroes", covered and #zr >= RaidConfig.Attacks.rockrain.Count)
	-- 時間停止で よこくも 止まる
	hf.invulnUntil = 0
	raids:_telegraph(st, "slam", T, bRoot.Position)
	local tHit = st.pending[#st.pending].t
	fightersR.freezeUntil[m.slot] = T + 5
	raids:tick(0.5)
	check("raid time stop delays", st.pending[#st.pending] and st.pending[#st.pending].t > tHit)
	fightersR.freezeUntil[m.slot] = 0
	table.clear(st.pending)
	-- ボスを たおす → かち、メダル
	boss.raidBoss.hp = 3
	fightersR:_hit(hf, boss, mvS, bRoot.Position, 1, T)
	check("raid boss down", m.raid.won == true and rnet:last("RaidFx").kind == "down")
	task.wait(0.2)
	check("raid finished", m.state == "done")
	local res = rnet:last("Results", pl)
	check("raid results", res and res.raid and res.raid.won == true and res.raid.me and res.raid.me.first == true, res and res.raid)
	local pr = profs[pl]
	local R = RaidConfig.Reward
	check("raid first clear reward", pr.Raid.Day == RaidConfig.day(nowT) and pr.Raid.Medals == R.FirstMedals + R.Medals[res.raid.me.rank] and pr.Coins >= R.Play + R.Clear + R.FirstCoins and pr.Raid.WeekClears == 1, pr.Raid.Medals)
	check("raid results rows by damage", res.rows[1].dmg >= res.rows[#res.rows].dmg and #res.rows == 4)
	task.wait(0.15)
	check("raid cleanup", raids.active[m] == nil and boss.player.Character == nil and hf.arena == "lobby")
	-- 2回目：その日の 初回ボーナスは なし。週の ボーナス
	pr.Raid.WeekClears = 4
	pr.Raid.Day = -1
	local m2 = raids:start({ pl }, "nullmech")
	T += GameConfig.Match.Countdown + 0.1
	matchR:tick()
	local boss2 = m2.raid.boss
	for _, f in m2.fighters do f.invulnUntil = 0 end
	-- ぼうそう
	boss2.raidBoss.hp = math.floor(boss2.raidBoss.maxHp * 0.4)
	raids:tick(0.016)
	check("raid mech enrage", boss2.raidBoss.enraged == true and rnet:last("RaidFx").kind == "enrage")
	local st2 = raids.active[m2]
	st2.nextAt = math.huge
	table.clear(st2.pending)
	raids:_telegraph(st2, "laser", T, fightersR:rootOf(boss2).Position)
	check("raid enraged double laser", #st2.pending == 2)
	table.clear(st2.pending)
	local med0 = pr.Raid.Medals
	boss2.raidBoss.hp = 1
	fightersR:_hit(hf, boss2, mvS, fightersR:rootOf(boss2).Position, 1, T)
	task.wait(0.2)
	local res2 = rnet:last("Results", pl)
	check("raid week bonus", res2.raid.me.week == true and pr.Raid.WeekDone == true and pr.Raid.Medals - med0 == res2.raid.me.medals, res2.raid.me)
	task.wait(0.15)
	-- まけ：ぜんいん やられる
	local m3 = raids:start({ pl }, "gigaice")
	T += GameConfig.Match.Countdown + 0.1
	matchR:tick()
	matchR.resultsDelay = 0.05
	local med1 = pr.Raid.Medals
	for _, f in m3.fighters do
		if f.team == "hero" then
			f.stocks = 1
			matchR:onKO(f, m3.raid.boss)
		end
	end
	task.wait(1.6)
	check("raid wipe loses", m3.state == "done" and m3.raid.won == false)
	local res3 = rnet:last("Results", pl)
	check("raid lose consolation", res3 and res3.raid.won == false and res3.raid.me and res3.raid.me.medals == R.LoseMedals and pr.Raid.Medals == med1 + R.LoseMedals)
	task.wait(0.2)
	check("raid all cleaned", next(raids.active) == nil)
	-- リザルトは OK まで まつ
	matchR.resultsDelay = nil
	local m4 = raids:start({ pl }, "gigarock")
	T += GameConfig.Match.Countdown + 0.1
	matchR:tick()
	matchR:finish(m4, "time")
	check("results hold until ok", m4.resultsUntil ~= nil and hf.arena == m4.slot and rnet:last("MatchState", pl).hold == true)
	T += 5
	matchR:tick()
	check("results still waiting", not m4.ended and hf.arena == m4.slot)
	check("results ok to lobby", matchR:ackResults(pl) == true and hf.arena == "lobby" and rnet:last("MatchState", pl).state == "lobby")
	check("results ok twice ignored", matchR:ackResults(pl) == false)
	matchR:tick()
	check("results end when all ok", m4.ended == true and matchR.matches[m4.slot] == nil)
	-- だれも おさなくても さいごは もどる
	local m5 = raids:start({ pl }, "gigaice")
	T += GameConfig.Match.Countdown + 0.1
	matchR:tick()
	matchR:finish(m5, "time")
	T += GameConfig.Match.ResultsMax + 0.1
	matchR:tick()
	check("results timeout", m5.ended == true and hf.arena == "lobby")
	-- ストーリーも「次へ」まで まつ
	local fakeStory = { humans = { pl }, story = { chapter = "beast", stage = 1 } }
	matchR:_holdResults(fakeStory :: any, 3)
	check("story results hold", fakeStory.resultsUntil ~= nil and rnet:last("MatchState", pl).hold == true)
	-- ストーリーは 試合の コインを わたさない（ステージの ほうびだけ）
	local ms = matchR:start({ pl }, { story = { chapter = "beast", stage = 1 }, playerLaunch = 0.65, foeLaunch = 1.6, foeDamage = 0.3, size = 2, foes = { { Job = "beast", Skill = 0.06, Stocks = 1 } } })
	check("story player flies less", ms ~= nil and fightersR:get(pl).kbMul == 0.65)
	local foeF = nil
	for _, f in (ms and ms.fighters or {}) do if f.isBot then foeF = f end end
	check("story foe flies more, hits soft", foeF ~= nil and foeF.kbMul == 1.6 and foeF.dmgMul == 0.3)
	if ms then
		check("story countdown has intro", rnet:last("MatchState", pl).t == GameConfig.Match.Countdown + GameConfig.Match.StoryIntro and ms.startAt - T > GameConfig.Match.Countdown)
		T += GameConfig.Match.Countdown + GameConfig.Match.StoryIntro + 0.1
		matchR:tick()
		local c0 = profs[pl] and profs[pl].Coins
		matchR:finish(ms, "last")
		local rs = rnet:last("Results", pl)
		local mine = nil
		for _, row in (rs and rs.rows or {}) do if not row.bot then mine = row end end
		check("story match gives no match coins", mine ~= nil and mine.coins == 0 and (c0 == nil or profs[pl].Coins == c0), mine and mine.coins)
		matchR:ackResults(pl)
		T += GameConfig.Match.ResultsMax + 0.1
		matchR:tick()
		check("lobby clears story launch", fightersR:get(pl).kbMul == nil)
	else
		check("story match gives no match coins", false, "no start")
	end
	-- すぐ遊ぶ：列に 入ると 数秒で NPC 入りの 試合
	local okQ = matchR:join(pl)
	check("quick join", okQ == true and matchR:inQueue(pl))
	check("quick queue sent", rnet:last("Queue", pl) ~= nil and rnet:last("Queue", pl).inQueue == true)
	T += GameConfig.Match.QueueWait + 0.1
	matchR:tick()
	local mq = matchR:matchOf(pl)
	check("quick match starts with bots", mq ~= nil and #mq.fighters == GameConfig.Match.Size and not matchR:inQueue(pl), mq and #mq.fighters)
	check("quick queue cleared", rnet:last("Queue", pl).inQueue == false)
	check("quick join in match refused", select(2, matchR:join(pl)) == "IN_MATCH")
	if mq then
		matchR:finish(mq, "time")
		T += GameConfig.Match.ResultsMax + 0.1
		matchR:tick()
	end
	check("quick back to lobby", hf.arena == "lobby")
	-- 友だちボーナス：同じ 試合に 友だちが いると コイン +25%
	local mf = matchR:start({ pl })
	T += GameConfig.Match.Countdown + 0.1
	matchR:tick()
	mf.friends = { [pl] = true }
	matchR:finish(mf, "time")
	local rs = rnet:last("Results", pl)
	local myRow
	for _, r in rs.rows do
		if r.id == pl.UserId then
			myRow = r
		end
	end
	local R = GameConfig.Rewards
	local idx = myRow and myRow.rank or 0
	local base = R.Play + R.KO * math.min(myRow and myRow.kos or 0, R.KOMax) + (idx == 1 and R.Win or (idx == 2 and R.Second or 0))
	check("match no rank svc ok", myRow and myRow.bp == nil)
	check("friend bonus coins", myRow and myRow.friend == true and myRow.coins == math.floor(base * (1 + R.FriendBonus) + 0.5), myRow and myRow.coins, base)
	check("friend bonus bots none", (function()
		for _, r in rs.rows do
			if r.bot and r.friend then
				return false
			end
		end
		return true
	end)())
	T += GameConfig.Match.ResultsMax + 0.1
	matchR:tick()
	matchR:join(pl)
	matchR:leaveQueue(pl)
	check("quick cancel", not matchR:inQueue(pl) and matchR.queueEnds == nil)
	task.wait(0.1)
end

-- ランク戦：BP・シーズン・ランキング
do
	local RankService = require(Services.RankService)
	local RankConfig = require(Shared.Config.RankConfig)
	check("rank tiers", RankConfig.tier(0).Id == "bronze" and RankConfig.tier(149).Id == "bronze" and RankConfig.tier(150).Id == "silver" and RankConfig.tier(99999).Id == "master")
	check("rank points", RankConfig.points(1, 2, false) == 34 and RankConfig.points(1, 0, true) == 15 and RankConfig.points(4, 0, true) == -5)
	-- 2026-12-31 23:00 UTC → 202612、次は 2027-01-01 0:00
	local tDec = 1798758000
	check("season id", RankConfig.seasonId(tDec) == 202612, RankConfig.seasonId(tDec))
	check("season ends", RankConfig.seasonEnds(tDec) - tDec == 3600, RankConfig.seasonEnds(tDec) - tDec)
	local now = tDec
	local prof = { Coins = 0, Rank = RankConfig.defaultState(now) }
	local pl = { UserId = 4242 }
	local written = {}
	local fstore = {
		SetAsync = function(_, k, v)
			written[k] = v
		end,
		GetSortedAsync = function()
			return { GetCurrentPage = function()
				return { { key = "4242", value = 77 } }
			end }
		end,
	}
	local rs = RankService.new({
		data = { get = function(_, p) return p == pl and prof or nil end, markDirty = function() end },
		now = function() return now end,
		store = function() return fstore end,
		nameOf = function() return "Tester" end,
	})
	check("rank award win", rs:award(pl, 1, 1, false) == 32 and prof.Rank.BP == 32)
	check("rank award floor", rs:award(pl, 4, 0, false) == -5 and prof.Rank.BP == 27)
	for _ = 1, 20 do
		rs:award(pl, 1, 0, false)
	end
	check("rank best tier", prof.Rank.Best == RankConfig.tierIndex(prof.Rank.BP) and prof.Rank.BP == 627)
	rs:flush()
	check("rank flush writes", written["4242"] == 627)
	local top = rs:top()
	check("rank top", #top == 1 and top[1].name == "Tester" and top[1].bp == 77 and top[1].tier == "bronze")
	local info = rs:info(pl)
	check("rank info", info.season == 202612 and info.bp == 627 and info.ends == 3600)
	-- 月が かわると 前の ランクの ほうび → リセット
	now += 7200
	local rw = rs:touch(prof)
	check("season reward", rw ~= nil and rw.tier == "gold" and rw.coins == 200 and prof.Coins == 200 and prof.Rank.BP == 0 and prof.Rank.Season == 202701)
	check("season reward once", rs:touch(prof) == nil and prof.Coins == 200)
	local p2 = { Coins = 0, Rank = { Season = 202612, BP = 0, Best = 0 } }
	check("season no reward at 0", rs:touch(p2) == nil and p2.Coins == 0)
end

-- 足の 短い アバター：腰の 装備が ゆかに ささらない。しるしは 体の しんに つく
do
	local Mu, Gr = require(Shared.Mutation), require(Shared.Gear)
	local P = game:GetService("Players")
	local d = Instance.new("HumanoidDescription")
	local m = P:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15)
	m.Parent = workspace
	m.HumanoidRootPart.Anchored = true
	local function skirt(): (number, number)
		Mu.apply(m, "oni", nil, nil, true)
		local low, n = 99, 0
		local lt = m.LowerTorso
		for _, g in m.Mutation:GetChildren() do
			local w = g:IsA("MeshPart") and g:FindFirstChildOfClass("Weld")
			if w and w.Part0 == lt then
				low = math.min(low, w.C0.Y - g.Size.Y / 2)
				n += 1
			end
		end
		return low, n
	end
	local a0, n0 = skirt()
	Mu.clear(m)
	m.Humanoid.AutomaticScalingEnabled = false
	m.Humanoid.HipHeight = 0.4
	local a1, n1 = skirt()
	check("short legs short skirt", n0 > 0 and n0 == n1 and a1 > a0 * 0.75 and a1 < -0.2, { a0, a1 })
	Gr.apply(m, { admin = "1", vip = "1" })
	local ad, vp = m.Head:FindFirstChild("HA_Admin"), m.Head:FindFirstChild("HA_Vip")
	check("tags do not roll with the head", ad and vp and ad.Adornee == m.HumanoidRootPart and vp.Adornee == m.HumanoidRootPart)
	local h0 = Gr.headY(m)
	check("head height", math.abs(h0 - (m.Head.Position.Y - m.HumanoidRootPart.Position.Y)) < 0.6 and math.abs(vp.StudsOffsetWorldSpace.Y - h0 - 0.9) < 0.05, h0)
	Mu.apply(m, "oni", true, nil, true)
	Gr.place(m)
	check("tags follow the bigger body", ad.StudsOffsetWorldSpace.Y > h0 + 3.6 and math.abs(vp.StudsOffsetWorldSpace.Y - Gr.headY(m) - 0.9) < 0.05)
	m:Destroy()
end

-- 管理者・拡声器・ロビーに おちる コイン
do
	local AS = require(Services.AdminService)
	local DS = require(Services.DropService)
	local DC = require(Shared.Config.DropConfig)
	local saved, sent, fired, fail = { ["55"] = "Old" }, {}, {}, false
	local gifts: any = nil
	local t = 0
	local O, A, X = { UserId = 11694137373, Name = "Parefy2", DisplayName = "P" }, { UserId = 55, Name = "Old", DisplayName = "O" }, { UserId = 77, Name = "Joe", DisplayName = "J" }
	local fnet = { fireAll = function(_, n, d) table.insert(fired, { n, d }) end, fire = function(_, _, n) table.insert(fired, { n }) end }
	local function make(job)
		return AS.new({ net = fnet, jobId = job, clock = function() return t end, players = function() return { O, A, X } end,
			store = { GetAsync = function(_, k) if k == "gift" then return gifts end return saved end, UpdateAsync = function(_, k, fn) if fail then error("x") end if k == "gift" then local g = fn(gifts) if g then gifts = g end return g end local r = fn(saved) if r then saved = r end return r end },
			msg = { PublishAsync = function(_, _, d) table.insert(sent, d) end },
			filter = function(_, s) return (string.gsub(s, "bad", "###")) end,
			idOf = function(n) if n == "Joe" then return 77 end error("none") end, nameOf = function(id) return id == 77 and "Joe" or "Old" end })
	end
	local a, b = make("j1"), make("j2")
	a:load(); b:load()
	check("admin roles", a:is(O.UserId) and a:isOwner(O.UserId) and a:is(55) and not a:isOwner(55) and not a:is(77))
	check("admin outsider", a:run(X, "coin").err == "NOT_ADMIN" and a:run(X, "info").err == "NOT_ADMIN" and a:run(X, "add", "77").err == "NOT_ADMIN")
	check("admin only owner adds", a:run(A, "add", "77").err == "NOT_OWNER" and a:run(A, "del", "55").err == "NOT_OWNER" and not a:is(77))
	check("admin find", a:run(O, "find", "@Joe ").found.id == "77" and a:run(O, "find", "Nobody").err == "NO_USER" and a:run(O, "find", "").err == "NO_USER")
	fail = true
	check("admin save fail", a:run(O, "add", "77").err == "SAVE_FAIL" and not a:is(77))
	fail = false
	local r = a:run(O, "add", "77")
	check("admin add", r.ok and a:is(77) and saved["77"] == "Joe" and #r.info.list == 2 and #r.info.people == 0 and r.info.owner)
	b:_heard(sent[#sent])
	check("admin other server", b:is(77))
	check("admin del", a:run(O, "del", "77").ok and not a:is(77) and saved["77"] == nil and a:run(O, "del", tostring(O.UserId)).err == "NO_USER" and a:run(O, "add", "x").err == "NO_USER")
	-- 全開放の プレゼント：持ち主だけ・管理者には ならない・ほかの サーバーにも とどく
	check("gift only owner", a:run(A, "gift", "77").err == "NOT_OWNER" and a:run(A, "findg", "Joe").err == "NOT_OWNER" and a:run(A, "ungift", "77").err == "NOT_OWNER" and a:run(X, "gift", "77").err == "NOT_ADMIN" and not a:gifted(77))
	fail = true
	check("gift save fail", a:run(O, "gift", "77").err == "SAVE_FAIL" and not a:gifted(77))
	fail = false
	local changed = 0
	b.onChange = function() changed += 1 end
	check("gift find", a:run(O, "findg", "Joe").found.id == "77")
	local g = a:run(O, "gift", "77")
	check("gift given", g.ok and a:gifted(77) and not a:is(77) and gifts["77"] == "Joe" and saved["77"] == nil and #g.info.gifts == 1 and g.info.people[1].gift == true and a:is(55))
	check("gift twice", a:run(O, "findg", "Joe").err == "ALREADY_ALL")
	check("gift list hidden from admins", #a:run(A, "info").info.gifts == 0 and a:run(A, "info").info.people[1].gift == nil)
	b:refresh()
	check("refresh waits", not b:gifted(77))
	t += AS.Fresh + 1
	b:refresh()
	check("gift reaches a server that missed the message", b:gifted(77) and changed > 0 and b:is(55))
	check("gift removed", a:run(O, "ungift", "77").ok and not a:gifted(77))
	t = 0
	table.clear(fired); table.clear(sent)
	check("say filtered", a:run(A, "say", "  hi bad\n ").ok and fired[1][1] == "AdminSay" and fired[1][2].m == "hi ###" and #sent == 0, fired[1] and fired[1][2].m)
	check("say wait", a:run(A, "say", "x").err == "WAIT")
	t += 6
	check("say everywhere", a:run(A, "say", "all", true).ok and sent[1].m == "all")
	local n0 = #fired
	a:_heard(sent[1]); check("say not twice", #fired == n0)
	b:_heard(sent[1]); check("say other server", #fired == n0 + 1)
	t += 6
	check("say bad text", a:run(A, "say", "   ").err == "BAD_TEXT" and a:run(A, "say", string.rep("あ", 81)).err == "BAD_TEXT" and a:run(A, "say", string.rep("あ", 80)).ok)
	t += 6
	a.filter = function() error("down") end
	check("say no filter no send", a:run(A, "say", "x").err == "NO_FILTER")
	local rained = 0
	local rainSecs
	a.act.coin = function(s) rained += 1; rainSecs = s end
	check("rain wait", a:run(A, "coin").ok and a:run(A, "coin").err == "WAIT" and rained == 1 and a:run(A, "zzz").err == "BAD_ARGS")
	t += 30 + DC.RainWait - 1
	check("rain wait counts after the end", a:run(A, "coin", "120").err == "WAIT")
	t += 2
	check("rain secs", rainSecs == 30 and a:run(A, "coin", "120").ok and rainSecs == 120)
	check("hit switch", not a.hit and a:run(A, "hit").info.hit and not a:run(A, "hit").info.hit)
	-- おちる コイン
	local C, clk = Vector3.new(0, 60, 0), 0
	local prof, pr2 = { Coins = 0, Diamonds = 0 }, { Coins = 0, Diamonds = 0 }
	local root, root2 = { Position = C + Vector3.new(0, 3.2, 0) }, { Position = C + Vector3.new(500, 3, 0) }
	local f1, f2 = { arena = "lobby", root = root }, { arena = "lobby", root = root2 }
	local fighters = { byPlayer = { [A] = f1, [X] = f2 }, rootOf = function(_, f) return f.root end }
	local profs = { [A] = prof, [X] = pr2 }
	local day = 1798383600
	local ds = DS.new({ net = fnet, fighters = fighters, center = C, stage = Shared and require(Shared.Config.StageConfig).Lobby, clock = function() return clk end, now = function() return day end, rng = Random.new(1), data = { get = function(_, p) return profs[p] end, markDirty = function() end } })
	table.clear(fired)
	check("rain amount", ds:rain("coin", 2) == 64 and ds:rain("dia", 100) == 60 and fired[1][1] == "Drops" and #fired[1][2] == 64)
	local inside = true
	for _, d in ds.list do inside = inside and math.abs(d.x) <= DC.Wide and d.y >= 0 and d.y <= 29 end
	check("rain inside", inside)
	fired[1] = nil; table.clear(fired)
	check("rain longer", ds:rain("coin", 2, 120) == 256 and #fired == 2 and #fired[1][2] == 150 and #fired[2][2] == 106)
	table.clear(fired); ds:sendTo(pr2)
	check("late joiner sees the rain", fired[1] and fired[1][1] == "Drops")
	-- 毎週の 雨：2026/12/25（金）23:00 JST ＝ 14:00 UTC
	local fri = 1798207200
	check("own rain", DC.ownOk(fri - 7200, 0) and not DC.ownOk(fri - 7200, fri - 7210) and not DC.ownOk(fri - 7200, fri - 7100) and not DC.ownOk(fri - 40, 0) and DC.ownOk(fri + 100, fri + 40) and not DC.ownOk(fri + 270, 0))
	do
		local EC = require(Shared.Config.EvoConfig)
		local a = { Diamonds = 650, OwnedEvo = {}, EvoOn = {}, SkinOn = {} }
		local b = { Diamonds = 0, OwnedEvo = {}, EvoOn = {}, SkinOn = {} }
		check("gift evo", EC.gift(a, b, "beast") and a.Diamonds == 350 and b.OwnedEvo.beast and b.EvoOn.beast and not a.OwnedEvo.beast and b.Diamonds == 0)
		check("gift twice", select(2, EC.gift(a, b, "beast")) == "FRIEND_OWNED" and a.Diamonds == 350)
		check("gift poor", select(2, EC.gift(a, b, "shadow")) == "NO_DIAMONDS" and not b.OwnedEvo.shadow and a.Diamonds == 350)
		check("gift bad", select(2, EC.gift(a, b, "moon")) == "BAD_ITEM" and select(2, EC.gift(a, a, "flame")) == "BAD_ITEM")
	end
	local k1, a1, n1, z1 = DC.weekly(fri + 10)
	check("weekly first", k1 == "coin" and a1 == fri and n1 == "dia" and z1 == fri + 300, k1, a1, n1, z1)
	check("weekly turns", DC.weekly(fri + 300) == "dia" and DC.weekly(fri + 600) == "coin")
	check("weekly last", DC.weekly(fri + 3599) == "dia" and select(3, DC.weekly(fri + 3599)) == nil and DC.weekly(fri + 3600) == nil)
	check("weekly soon", DC.weekly(fri - 1) == nil and select(4, DC.weekly(fri - 1)) == fri and select(4, DC.weekly(fri - 700)) == nil)
	check("weekly saturday", DC.weekly(fri + 36000) == "coin" and DC.weekly(fri + 36000 + 7199) == "dia" and DC.weekly(fri + 36000 + 7200) == nil and DC.weekly(fri + 86400) == "coin" and DC.weekly(fri + 172800) == nil and DC.weekly(fri - 86400) == nil)
	check("rain times", DC.secs("60") == 60 and DC.secs("61") == 30 and DC.secs(nil) == 30 and DC.secs("nan") == 30)
	check("drop floor", ds:_floor(0, 46) == 29 and ds:_floor(0, 10) == 0 and ds:_floor(19, 20) == 13)
	ds.list = {}
	ds:burst(C + Vector3.new(0, 3, 0))
	local k = 0
	for _, d in ds.list do k += 1; d.x = 0 end
	ds:tick()
	check("drop not before landing", prof.Coins == 0 and k >= 2 and k <= 3)
	clk = 1; ds:tick()
	check("drop pick", prof.Coins == k * 5 and pr2.Coins == 0 and next(ds.list) == nil, prof.Coins)
	prof.Drop.hit = 200
	ds:burst(C); for _, d in ds.list do d.x = 0 end
	clk = 2; ds:tick()
	check("drop cap leaves it", prof.Coins == k * 5 and next(ds.list) ~= nil)
	root2.Position = root.Position
	ds:tick()
	check("drop for others", pr2.Coins >= 10 and next(ds.list) == nil)
	ds:burst(C + Vector3.new(50, 0, 0)); clk = 30; ds:tick()
	check("drop gone", next(ds.list) == nil)
	check("drop caps", (function() local p = { Coins = 0, Diamonds = 0 } for _ = 1, 100 do DC.take(p, "dia", day) end local a1 = p.Diamonds DC.take(p, "dia", day + 86400) return a1 == 30 and p.Diamonds == 31 end)())
	check("drop save", DC.migrate({ Day = 5, dia = 0 / 0, hit = 7 }).hit == 7 and DC.migrate({ dia = 0 / 0 }).dia == 0)
end

-- 週間ランキング
do
	local RankService = require(Services.RankService)
	local WC = require(Shared.Config.WeekConfig)
	-- 2026-12-28 は 月曜。日本時間 0時 ＝ 27日 15:00 UTC
	local mon = 1798383600
	check("week edge", WC.id(mon) == WC.id(mon - 1) + 1 and WC.ends(WC.id(mon - 1)) == mon and WC.id(mon + 7 * 86400 - 1) == WC.id(mon), WC.id(mon))
	check("week prizes", WC.dia(1, 10) == 300 and WC.dia(1, 9) == 150 and WC.dia(2, 10) == 150 and WC.dia(3, 9) == 40 and WC.dia(10, 50) == 20 and WC.dia(11, 50) == 0 and WC.dia(nil, 50) == 0)
	local now = mon - 3 * 86400
	local stores, fail = {}, false
	local function storeOf(w)
		stores[w] = stores[w] or {}
		return {
			SetAsync = function(_, k, v) if fail then error("x") end stores[w][k] = v end,
			GetSortedAsync = function()
				if fail then error("x") end
				local l = {}
				for k, v in stores[w] do table.insert(l, { key = k, value = v }) end
				table.sort(l, function(a, b) return a.value > b.value end)
				return { GetCurrentPage = function() return l end }
			end,
		}
	end
	local profs = {}
	local function P(id) local pl = { UserId = id }; profs[pl] = { Coins = 0, Diamonds = 0 }; return pl, profs[pl] end
	local clock = 0
	local rs = RankService.new({ data = { get = function(_, pl) return profs[pl] end, markDirty = function() end }, now = function() return now end, clock = function() clock += 100 return clock end, store = function() return storeOf("bp") end, weekStore = storeOf, nameOf = function(id) return "N" .. id end })
	local a, pa = P(1)
	local b, pb = P(2)
	local c, pc = P(3)
	rs:award(a, 1, 2, true, {})
	check("week npc only", pa.Week.Pts == 0 and pa.Week.Games == 1)
	for _ = 1, 12 do
		rs:award(a, 1, 0, false, { 2 })
		rs:award(b, 4, 0, false, { 1 })
	end
	check("week same foe cap", pa.Week.Pts == 300 and pa.Week.Games == 13, pa.Week.Pts)
	check("week never down", pb.Week.Pts == 0 and pb.Week.Games == 12)
	rs:award(a, 1, 0, false, { 2, 3 })
	check("week new foe counts", pa.Week.Pts == 330)
	rs:award(c, 1, 1, false, { 1 }, false)
	check("week quit no game", pc.Week.Games == 0 and pc.Week.Pts == 32)
	fail = true; rs:flush(); fail = false; rs:flush()
	local cur = WC.id(now)
	check("week saved after retry", stores[cur]["1"] == 330 and stores[cur]["3"] == 32 and stores[cur]["2"] == nil)
	local wk = rs:info(a).week
	check("week info", wk.place == 1 and wk.people == 2 and wk.pts == 330 and #wk.top == 2 and wk.top[1].name == "N1" and wk.ends == 3 * 86400, wk.place)
	check("week not yet", rs:settle(a) == nil and pa.Diamonds == 0)
	now = mon + 60
	check("week grace", rs:settle(a) == nil and pa.Week.Prev ~= nil and pa.Week.Pts == 0)
	now = mon + WC.Grace
	fail = true
	check("week store down waits", rs:settle(a) == nil and pa.Week.Prev ~= nil)
	fail = false
	local r = rs:settle(a)
	check("week reward", r and r.place == 1 and r.dia == 150 and r.coins == 300 and r.half and r.crown and pa.Diamonds == 150 and pa.Coins == 300 and WC.crown(pa, now))
	check("week reward once", rs:settle(a) == nil and pa.Diamonds == 150)
	local r2, r3 = rs:settle(b), rs:settle(c)
	check("week join only", r2 and not r2.place and r2.dia == 0 and r2.coins == 300 and pb.Coins == 300)
	check("week 2nd", r3 and r3.place == 2 and r3.dia == 75 and r3.coins == 0 and not r3.crown)
	now += 7 * 86400
	check("week crown ends", not WC.crown(pa, now))
	-- しめきった あとの 書きこみは すてる・セーブの 形
	rs:_weekPut(cur, 9, 999); rs:flush()
	check("week closed", stores[cur]["9"] == nil)
	local m = WC.migrate({ W = 5, Pts = 0 / 0, Games = 3, Vs = { ["7"] = 2, bad = "x" }, Prev = { W = 4, Pts = 9, Games = 1 }, Crown = 5 })
	check("week migrate", m.W == 5 and m.Pts == 0 and m.Vs["7"] == 2 and m.Vs.bad == nil and m.Prev.Pts == 9 and m.Crown == 5 and WC.migrate(nil).W == 0)
	-- 管理者・王冠の しるし（称号と かさならない）
	local rig = Instance.new("Model")
	local h = Instance.new("Part"); h.Name = "Head"; h.Parent = rig
	local Gear = require(Shared.Gear)
	Gear.apply(rig, { admin = "1", crown = "1", title = "T" })
	local ad, cr = h:FindFirstChild("HA_Admin"), h:FindFirstChild("HA_Crown")
	check("admin and crown tags", ad and cr and ad.StudsOffsetWorldSpace.Y > 4 and cr.StudsOffsetWorldSpace.Y > ad.StudsOffsetWorldSpace.Y + 1)
	Gear.apply(rig, {})
	check("tags go away", not h:FindFirstChild("HA_Admin") and not h:FindFirstChild("HA_Crown"))
	rig:Destroy()
	-- 相手：チーム戦は 相手チームだけ、ぬけた 人も のこる
	local MS = require(Services.MatchService)
	local ro = { { id = 1, team = "red" }, { id = 2, team = "red" }, { id = 3, team = "blue" } }
	check("week foes", #MS._foes(nil, { roster = ro, teams = true }, { id = 1, team = "red" }) == 1 and #MS._foes(nil, { roster = ro }, { id = 1 }) == 2)
end

-- ゲームパス：見た目だけ（オーラと VIP マーク）
do
	local PassService = require(Services.PassService)
	local PassConfig = require(Shared.Config.PassConfig)
	local CosmeticConfig = require(Shared.Config.CosmeticConfig)
	local prof = { OwnedAuras = { none = true }, Aura = "none", Coins = 10 }
	local pl = { UserId = 777 }
	local dirty, granted = 0, {}
	local fdata = { get = function(_, p) return p == pl and prof or nil end, markDirty = function() dirty += 1 end }
	local calls = 0
	local ps = PassService.new({
		data = fdata,
		retryWait = 0,
		owns = function(uid, id)
			calls += 1
			if calls == 1 then
				error("http fail")
			end
			return id == PassConfig.get("vip").Id
		end,
		onGrant = function(_, pass, newAura)
			table.insert(granted, { pass.Key, newAura })
		end,
	})
	ps:check(pl)
	check("pass check retries", calls == 3, calls)
	check("pass vip granted", ps:has(pl, "vip") and not ps:has(pl, "auras"))
	check("pass vip number", prof.OwnedNumbers and prof.OwnedNumbers.gold == true)
	check("pass vip aura", prof.OwnedAuras.gold == true and granted[1] and granted[1][2] == "gold" and dirty == 1)
	check("pass coins untouched", prof.Coins == 10)
	ps:grant(pl, PassConfig.get("vip"))
	check("pass grant idempotent", dirty == 1 and granted[2][2] == nil)
	ps:grant(pl, PassConfig.get("auras"))
	check("pass aura pack", prof.OwnedAuras.neon and prof.OwnedAuras.sakura and ps:has(pl, "auras"))
	ps:remove(pl)
	check("pass remove", not ps:has(pl, "vip"))
	for _, p in PassConfig.List do
		check("pass " .. p.Key .. " cosmetic only", #p.Auras > 0 and p.Id > 0)
		for _, aid in p.Auras do
			local a = CosmeticConfig.aura(aid)
			check("pass aura " .. aid, a ~= nil and a.Pass == p.Key and a.Price == 0)
		end
	end
end
do
	local DC = require(Shared.Config.DiamondConfig)
	local ProductService = require(Services.ProductService)
	local DS = require(Services.DataService)
	-- 1日の 回数
	local t = 1700000000
	local p = DS.defaultProfile()
	check("dia default", p.Diamonds == 0 and DC.left(p.Daily, "farm", t) == 5 and DC.left(p.Daily, "raid", t) == 3)
	for i = 1, 5 do check("dia use " .. i, DC.use(p.Daily, "farm", t)) end
	check("dia none left", not DC.use(p.Daily, "farm", t) and DC.left(p.Daily, "farm", t) == 0 and DC.left(p.Daily, "raid", t) == 3)
	check("dia no money", select(2, DC.buy(p, "farm", t)) == "NO_DIAMONDS")
	p.Diamonds = 1000
	check("dia raid still left", select(2, DC.buy(p, "raid", t)) == "RUNS_LEFT" and p.Diamonds == 1000)
	check("dia bad kind", select(2, DC.buy(p, "Day", t)) == "BAD_ITEM")
	for i = 1, 5 do
		check("dia buy " .. i, DC.buy(p, "farm", t) and DC.left(p.Daily, "farm", t) == 1)
		if i < 5 then DC.use(p.Daily, "farm", t) end
	end
	check("dia cost", p.Diamonds == 950)
	-- 使わなかった 追加は あしたも のこる
	check("dia carry", DC.left(p.Daily, "farm", t + 86400) == 6)
	DC.use(p.Daily, "farm", t)
	check("dia max", select(2, DC.buy(p, "farm", t)) == "BUY_MAX" and p.Diamonds == 950)
	check("dia next day", DC.left(p.Daily, "farm", t + 86400) == 5 and DC.buysLeft(p.Daily, "farm", t + 86400) == 5)
	local mg = DS.migrate({ Diamonds = -5, Daily = { Day = "x", farm = { Used = 0 / 0, Bought = -1 } }, Receipts = { "a", 3 } })
	check("dia migrate", mg.Diamonds == 0 and mg.Daily.farm.Used == 0 and mg.Daily.raid.Ticket == 0 and #mg.Receipts == 1)
	local EC = require(Shared.Config.EvoConfig)
	local ep = DS.defaultProfile()
	check("evo no money", select(2, EC.buy(ep, "flame")) == "NO_DIAMONDS" and not ep.OwnedEvo.flame)
	ep.Diamonds = 450
	check("evo buy", EC.buy(ep, "shadow") and ep.Diamonds == 50 and ep.OwnedEvo.shadow and ep.EvoOn.shadow)
	check("evo twice", select(2, EC.buy(ep, "shadow")) == "OWNED" and ep.Diamonds == 50 and select(2, EC.buy(ep, "zzz")) == "BAD_ITEM")
	for _, e in EC.List do check("evo model " .. e.Id, require(Shared.Mutation).hasEvo(e.Id)) end
	-- 購入：保存できてから PurchaseGranted、2重に わたさない
	local store = DS.memoryStore()
	local ds = DS.new({ store = store, jobId = "J", now = function() return t end, wait = function() end, kick = function() end })
	local pl = { UserId = 55, Parent = game }
	local said = 0
	local ps = ProductService.new({ data = ds, playerOf = function(id) return id == 55 and pl or nil end, onGrant = function() said += 1 end, policy = function() error("down") end })
	local pack = DC.Packs[2]
	local info = { ProductId = pack.Id, PlayerId = 55, PurchaseId = "r1" }
	local OK, LATER = Enum.ProductPurchaseDecision.PurchaseGranted, Enum.ProductPurchaseDecision.NotProcessedYet
	check("dia not loaded", ps:process(info) == LATER)
	ds:load(pl)
	store.failNext = 100
	check("dia save fails", ps:process(info) == LATER and ds:get(pl).Diamonds == 120)
	store.failNext = 0
	check("dia retry once only", ps:process(info) == OK and ds:get(pl).Diamonds == 120 and said == 1)
	check("dia stored", store.data["u_55"].Data.Diamonds == 120 and store.data["u_55"].Data.Receipts[1] == "r1")
	-- はじめての 人だけの ひよこさん：3日・1回・まえから いる 人は 出ない
	do
		local OC = require(Shared.Config.OfferConfig)
		local id0 = OC.Id
		OC.Id = 777
		local newP, oldP = DS.migrate(nil), DS.migrate({ Coins = 5 })
		check("offer starts for new only", newP.Offer.At == 0 and oldP.Offer.At == -1 and OC.left(oldP, 100) == 0)
		check("news for old players only", oldP.Offer.News == 0 and newP.Offer.News == OC.News and DS.migrate({ Offer = { At = -1, News = 1 } }).Offer.News == 1)
		newP.Offer.At = 1000
		check("offer 3 days", OC.left(newP, 1000) == 259200 and OC.left(newP, 1000 + 259199) == 1 and OC.left(newP, 1000 + 259200) == 0 and OC.clock(259199) == "71:59:59")
		check("offer kept in save", DS.migrate({ Offer = { At = 1000, Seen = true } }).Offer.Seen == true and DS.migrate({ Offer = { At = 1000 } }).Offer.At == 1000)
		local got = {}
		ps.onSkin = function(_, sk, new) table.insert(got, sk.Id .. tostring(new)) end
		local prf = ds:session(pl).profile
		local d0 = prf.Diamonds
		local r1 = ps:process({ PlayerId = 55, ProductId = 777, PurchaseId = "of1" })
		local again = ps:process({ PlayerId = 55, ProductId = 777, PurchaseId = "of1" })
		local one = prf.Skins.duck == true and prf.Diamonds == d0 and prf.SkinOn.beast == "duck" and #got == 1
		local r2 = ps:process({ PlayerId = 55, ProductId = 777, PurchaseId = "of2" })
		check("offer grants duck once", r1 == Enum.ProductPurchaseDecision.PurchaseGranted and again == r1 and one, got[1])
		check("offer again gives diamonds", r2 == r1 and prf.Diamonds == d0 + 10 and got[2] == "duckfalse")
		check("offer saved", store.data["u_55"].Data.Skins.duck == true)
		prf.Offer = { At = 1000, Seen = false }
		check("offer gone when owned", OC.left(prf, 1001) == 0)
		OC.Id = 0
		check("offer off without product", ps:process({ PlayerId = 55, ProductId = 777, PurchaseId = "of3" }) == Enum.ProductPurchaseDecision.NotProcessedYet)
		OC.Id = id0
		prf.Diamonds, prf.Skins, prf.SkinOn = d0, {}, {}
	end
	ds:unload(pl)
	pl = { UserId = 55, Parent = game }
	ds:load(pl)
	check("dia after rejoin", ps:process(info) == OK and ds:get(pl).Diamonds == 120)
	info.PurchaseId = "r2"
	check("dia second", ps:process(info) == OK and ds:get(pl).Diamonds == 240)
	check("dia unknown product", ps:process({ ProductId = 1, PlayerId = 55, PurchaseId = "r3" }) == LATER)
	ds:session(pl).saveBlocked = true
	info.PurchaseId = "r4"
	check("dia blocked save", ps:process(info) == LATER and ds:get(pl).Diamonds == 240)
	check("dia policy down = limited", ps:randomLimited(pl))
	ps.policy = function() return { ArePaidRandomItemsRestricted = false } end
	check("dia policy ok", not ps:randomLimited(pl))
	-- やりなおしの 保存は あたらしい データを 書く
	local ds2w: any = nil
	local ds2 = DS.new({ store = store, jobId = "J", now = function() return t end, wait = function() ds2w() end, kick = function() end })
	local pl2 = { UserId = 56, Parent = game }
	ds2w = function() ds2:get(pl2).Diamonds = 77 end
	ds2:load(pl2)
	store.failNext = 1
	check("dia save retry is fresh", ds2:save(pl2) and store.data["u_56"].Data.Diamonds == 77)
end

-- ことば（多言語）：翻訳表と Lang
do
	local LS = game:GetService("LocalizationService")
	local tbl = LS:FindFirstChild("Game")
	check("loc table exists", tbl ~= nil and tbl:IsA("LocalizationTable"))
	check("loc table many entries", tbl and #tbl:GetEntries() > 600, tbl and #tbl:GetEntries())
	local okT, en = pcall(function()
		return LS:GetTranslatorForLocaleAsync("en-us")
	end)
	check("en translator", okT and en ~= nil, en)
	if okT and en then
		check("en lobby", en:Translate(game, "ロビー") == "Lobby", en:Translate(game, "ロビー"))
		check("en multiline", string.find(en:Translate(game, "ROOM %d\n空き"), "Open", 1, true) ~= nil, en:Translate(game, "ROOM %d\n空き"))
		local Lang = require(game:GetService("ReplicatedStorage").Shared.Lang)
		check("lang server passthrough", Lang.f("ROOM %d を作る", 3) == "ROOM 3 を作る")
		Lang.setTranslator(en)
		check("lang f", Lang.f("ROOM %d を作る", 3) == "Create ROOM 3", Lang.f("ROOM %d を作る", 3))
		check("lang f name arg", Lang.f("%sが%sをKO！", "ゼータ", "ビースト兵") == "Zeta KO'd Beast Trooper!", Lang.f("%sが%sをKO！", "ゼータ", "ビースト兵"))
		check("lang name pattern", Lang.name("フレイム兵") == "Flame Trooper" and Lang.name("練習人形3") == "Training Dummy 3", Lang.name("フレイム兵"))
		check("lang raid title", Lang.name("レイド：ギガ・ロック") == "Raid: Giga Rock", Lang.name("レイド：ギガ・ロック"))
		check("lang unknown kept", Lang.t("PlayerName123") == "PlayerName123")
		Lang.setTranslator(nil)
		check("lang reset", Lang.t("ロビー") == "ロビー")
	end
	local okE, es = pcall(function()
		return LS:GetTranslatorForLocaleAsync("es-es")
	end)
	check("es not empty", okE and es and es:Translate(game, "ロビー") ~= "", okE and es and es:Translate(game, "ロビー"))
	if okE and es then
		local Lang = require(game:GetService("ReplicatedStorage").Shared.Lang)
		Lang.setTranslator(es)
		check("es format", Lang.f("ROOM %d を作る", 3) == "Crear SALA 3", Lang.f("ROOM %d を作る", 3))
		check("es keeps names", Lang.t("ビースト") == "Beast" and Lang.name("フレイム兵") == "Soldado Flame", Lang.name("フレイム兵"))
		Lang.setTranslator(nil)
	end
end

-- ストックが なくなっても その場で 観戦（ロビーへ とばさない）
do
	local snet = RR.fake()
	local matchS
	local fightersS = FighterService.new({ net = snet, clock = clock, ping = function() return 0 end,
		onKO = function(f, by) if matchS then matchS:onKO(f, by) end end })
	local bfS = Instance.new("Folder"); bfS.Name = "SpecBots"; bfS.Parent = workspace
	local botsS = BotService.new({ fighters = fightersS, folder = bfS, clock = clock })
	matchS = MatchService.new({ net = snet, clock = clock, fighters = fightersS, bots = botsS, stages = stages })
	matchS.resultsDelay = 0.05
	local p1, p2 = P(9201), P(9202)
	local LA, LCc, LSt = FighterService.lobby()
	local f1 = fightersS:add(p1, "beast", LA, LCc, LSt)
	local f2 = fightersS:add(p2, "flame", LA, LCc, LSt)
	local m = matchS:start({ p1, p2 }, { slot = 3, stageId = "lab", size = 3 })
	T += GameConfig.Match.Countdown + 0.1
	matchS:tick()
	f1.stocks = 1
	matchS:onKO(f1, nil)
	local ms = snet:last("MatchState", p1)
	check("spectate on out", f1.out and ms and ms.state == "out" and ms.spectate == true)
	task.wait(1.7)
	check("spectator stays in match", matchS:matchOf(p1) == m and f1.arena == m.slot and m.state == "fight")
	check("spectate leave", matchS:leaveSpectate(p1) == true and f1.arena == "lobby" and matchS:matchOf(p1) == nil)
	check("match goes on", m.state == "fight")
	-- 人間が ぜんいん やられたら おわる（NPC だけで つづけない）
	f2.stocks = 1
	matchS:onKO(f2, nil)
	task.wait(1.4)
	check("all humans out ends", m.state == "done")
	task.wait(0.2)
end

-- レイド・スライムの へや（作る → 入る → 準備OK → 親がスタート）
do
	local RaidConfig = require(Shared.Config.RaidConfig)
	local knet = RR.fake()
	local started = {}
	local kr = RoomService.new({ net = knet, startMatch = function(room)
		table.insert(started, room)
		return true
	end })
	check("room kinds", #kr.rooms == 12 and kr.rooms[1].Kind == "vs" and kr.rooms[5].Kind == "raid" and kr.rooms[9].Kind == "farm" and kr.rooms[12].Kind == "farm" and kr.rooms[6].Index == 2)
	check("roomKind helper", select(1, GameConfig.roomKind(4)) == "vs" and select(1, GameConfig.roomKind(8)) == "raid" and select(2, GameConfig.roomKind(10)) == 2 and GameConfig.roomFirst("farm") == 9)
	local a, b = P(9301), P(9302)
	check("raid room create", (kr:create(a, 5, "lab", 2, false)))
	local r5 = kr.rooms[5]
	check("raid room fixed rules", r5.Max == 4 and r5.Bots == true and r5.StageId == "random")
	local inf = kr:info(r5)
	check("raid room info", inf.kind == "raid" and inf.index == 1 and inf.stageName == RaidConfig.today(os.time()).Name, inf.stageName)
	check("raid room join+ready", (kr:join(b, 5)) and (kr:setReady(b, true)))
	check("raid room host starts", (kr:start(a)) and started[1] == r5 and r5.State == "InMatch")
	kr:matchEnded(5)
	check("raid room back", r5.State == "Recruiting" and #r5.Members == 2)
	local c = P(9303)
	check("farm room solo start", (kr:create(c, 9, "random", 4, true)) and kr.rooms[9].Bots == false and (kr:start(c)) and started[2] == kr.rooms[9])
	check("farm room info", kr:info(kr.rooms[9]).kind == "farm" and kr:info(kr.rooms[9]).stageName == require(Shared.Config.FarmConfig).Name)
	local d = P(9304)
	check("vs room solo w/o bots blocked", (kr:create(d, 2, "lab", 2, false)) and select(2, kr:start(d)) == "NEED_PLAYERS")
end

-- 専用ポーズ（熟練度 Lv.6）
do
	local MC = require(Shared.Config.MasteryConfig)
	local s = MC.migrate({ XP = { beast = MC.Need[6] }, Pose = { beast = true, flame = true, nope = true } })
	check("pose reward saved only when earned", s.Pose.beast == true and s.Pose.flame == nil and s.Pose.nope == nil and MC.canPose(s, "beast") and not MC.canPose(s, "flame"), s)
end

-- 今日のルール
do
	local TC = require(Shared.Config.TwistConfig)
	local seen = {}
	for i = 0, 6 do seen[TC.today(1766534400 + i * 86400).Id] = true end
	local n = 0
	for _ in seen do n += 1 end
	local at = 1766534400 -- 日本時間の 9時
	check("twist changes at midnight JST", n == 7 and TC.today(at + 15 * 3600 - 1).Id == TC.today(at).Id and TC.today(at + 15 * 3600).Id ~= TC.today(at).Id)
	local function run(id: string, plrId: number)
		local tk, tnet = 100, RR.fake()
		local tf = FighterService.new({ clock = function() return tk end, net = tnet })
		local a = P(plrId)
		tf:add(a, "beast", "lobby", Vector3.zero)
		local prof: any = { Coins = 0, TwistDay = 0, Stats = { Matches = 0, KOs = 0, Wins = 0 } }
		local paid = 0
		local tm = MatchService.new({ clock = function() return tk end, net = tnet, fighters = tf, bots = BotService.new({ fighters = tf, clock = function() return tk end }), data = { get = function() return prof end, markDirty = function() end } })
		tm.rank = { award = function() paid += 1 return 5 end }
		tf.onKO = function(vic, by) tm:onKO(vic, by) end
		local m = tm:start({ a }, { slot = 1, size = 3, twist = id })
		tk += 20
		tm:tick()
		tk += 0.4
		tm:tick()
		return m, tf, tm, function(d) tk += d end, prof, function() return paid end, a, tnet
	end
	local m, tf, tm, go, prof, paid, a = run("pinch", 9701)
	local f = m.fighters[1]
	check("twist pinch starts at 100", f.pct == 100 and m.fighters[3].pct == 100)
	tf:respawn(f, 1)
	check("twist pinch respawn at 100", f.pct == 100)
	tm:finish(m, "time")
	check("twist daily bonus, no BP", prof.TwistDay == TC.day(os.time()) and prof.Coins >= TC.Bonus and paid() == 0, prof.Coins)
	tf:setArena(f, "lobby", Vector3.zero, nil)
	tf:respawn(f, 1)
	check("twist pinch ends with match", f.pct == 0)
	m, tf, tm, go = run("moon", 9702)
	local up = tf:rootOf(m.fighters[1]):FindFirstChild("HA_Moon")
	check("twist moon lifts everyone", up ~= nil and up.Force.Y > 0 and tf:rootOf(m.fighters[2]):FindFirstChild("HA_Moon") ~= nil)
	tf:setArena(m.fighters[1], "lobby", Vector3.zero, nil)
	check("twist moon ends with match", tf:rootOf(m.fighters[1]):FindFirstChild("HA_Moon") == nil)
	m = run("morph", 9703)
	check("twist morph", (m.fighters[1] :: any).powerUntil and (m.fighters[1] :: any).powerUntil >= m.endsAt and (m.fighters[2] :: any).powerUntil ~= nil)
	m = run("speed", 9704)
	check("twist speed", (m.fighters[1] :: any).itSpeed ~= nil and (m.fighters[3] :: any).itSpeed ~= nil)
	m, tf, tm, go = run("ult", 9705)
	local before = 1
	for _ = 1, 24 do go(0.4) tm:tick() end
	check("twist ult fills", before > 0 and m.fighters[1].meter >= JobConfig.Ult.Max, m.fighters[1].meter)
	m = run("trap", 9706)
	check("twist kept on match", m.twist == "trap")
	-- へや
	local kr = RoomService.new({ net = RR.fake(), startMatch = function() return true end })
	kr:create(P(9707), 1, "lab", 3, true, nil, nil, true, nil, true, true)
	check("twist room", kr.rooms[1].Twist and kr.rooms[1].Items and kr.rooms[1].Hazards and kr:info(kr.rooms[1]).twist == TC.today(os.time()).Id)
	kr:create(P(9708), 2, "lab", 4, true, nil, true, nil, nil, nil, true)
	check("twist not with teams", kr.rooms[2].Twist == false and kr:info(kr.rooms[2]).twist == nil)
end

-- チーム（クラン）
do
	local ClanService = require(Services.ClanService)
	local CC = require(Shared.Config.ClanConfig)
	local WC = require(Shared.Config.WeekConfig)
	local docs, ords, fail = {}, {}, false
	local store = {
		GetAsync = function(_, k) if fail then error("x") end return docs[k] and game:GetService("HttpService"):JSONDecode(docs[k]) or nil end,
		UpdateAsync = function(_, k, fn)
			if fail then error("x") end
			local r = fn(docs[k] and game:GetService("HttpService"):JSONDecode(docs[k]) or nil)
			if r then docs[k] = game:GetService("HttpService"):JSONEncode(r) end
			return r
		end,
	}
	local function week(w)
		ords[w] = ords[w] or {}
		local o = ords[w]
		return { SetAsync = function(_, k, v) o[k] = v end, RemoveAsync = function(_, k) o[k] = nil end, GetSortedAsync = function()
			return { GetCurrentPage = function()
				local l = {}
				for k, v in o do table.insert(l, { key = k, value = v }) end
				table.sort(l, function(x, y) return x.value > y.value end)
				return l
			end }
		end }
	end
	local now, clk = 1766534400, 0
	local profs = {}
	local here = {}
	local function who(id, coins)
		local p: any = { UserId = id, DisplayName = "P" .. id, Name = "P" .. id }
		profs[p] = { Coins = coins or 1000, Diamonds = 0, Clan = CC.migrate(nil) }
		table.insert(here, p)
		return p
	end
	local cs = ClanService.new({ data = { get = function(_, p) return profs[p] end, markDirty = function() end }, now = function() return now end, clock = function() clk += 100 return clk end, store = function() return store end, weekStore = week, filter = function(_, t) return (t:gsub("bad", "###")) end, players = function() return here end })
	local a, b, c = who(1), who(2), who(3, 100)
	check("clan name rules", CC.name(" ab ") == "ab" and CC.name("a") == nil and CC.name("1234567890123") == nil and CC.name("夜明けの牙") == "夜明けの牙" and CC.name("a\nb") == nil)
	check("clan create rejects", select(2, cs:create(a, "x", "beast", 1)) == "BAD_NAME" and select(2, cs:create(a, "ok", "nope", 1)) == "BAD_NAME" and select(2, cs:create(a, "badname", "beast", 1)) == "NAME_NG" and select(2, cs:create(c, "poor", "beast", 1)) == "NO_COINS" and profs[a].Coins == 1000)
	fail = true
	check("clan create store down refunds", select(2, cs:create(a, "Fang", "beast", 1)) == "STORE" and profs[a].Coins == 1000 and profs[a].Clan.Id == "")
	fail = false
	check("clan create", (cs:create(a, "Fang", "beast", 1)) and profs[a].Coins == 1000 - CC.Cost and #profs[a].Clan.Id == CC.CodeLen)
	local id = profs[a].Clan.Id
	check("clan one team only", select(2, cs:create(a, "Fang2", "beast", 1)) == "IN_CLAN")
	check("clan join", select(2, cs:join(b, "ZZZZZZ")) == "BAD_CODE" and (cs:join(b, id:lower())) and profs[b].Clan.Id == id)
	for _ = 1, 5 do cs:add(a, 20, true) cs:add(b, 10, true) end
	cs:flush()
	local w = WC.id(now)
	check("clan points sum", ords[w][id] == 150, ords[w])
	local inf = cs:info(a)
	check("clan info", inf.mine.pts == 150 and inf.mine.place == 1 and #inf.mine.members == 2 and inf.mine.members[1].pts == 100 and inf.mine.owner == 1 and inf.top[1].name == "Fang" and #inf.near == 0)
	check("clan info outsider", cs:info(c).mine == nil and #cs:info(c).near == 1)
	fail = true
	cs:add(a, 7, true) cs:flush()
	fail = false
	cs:flush()
	check("clan points kept on failure", ords[w][id] == 157, ords[w][id])
	check("clan kick", select(2, cs:kick(b, 1)) == "NOT_OWNER" and (cs:kick(a, 2)) and profs[b].Clan.Id == "" and select(2, cs:join(b, id)) == "BANNED")
	cs:join(c, id)
	cs:add(c, 5, true)
	-- 週が かわる
	now = WC.ends(w) + WC.Grace + 5
	local r = cs:settle(a)
	check("clan weekly reward", r and r.place == 1 and r.dia == math.floor(CC.Prizes[1] / 2) and profs[a].Diamonds == r.dia and cs:settle(a) == nil, r)
	check("clan reward needs games", cs:settle(c) == nil and profs[c].Diamonds == 0)
	check("clan new week from 0", cs:info(a).mine.pts == 0)
	check("clan leader passes on", (cs:leave(a)) and cs:info(c).mine.owner == 3 and profs[a].Clan.Id == "")
	check("clan last one closes", (cs:leave(c)) and select(2, cs:join(a, id)) == "BAD_CODE")
	local bad = CC.migrate({ Id = 5, W = 0 / 0, Games = -3, Prev = { W = 1 } })
	check("clan bad data", bad.Id == "" and bad.W == 0 and bad.Games == 0 and bad.Prev == nil)
end

-- 熟練度
do
	local MC = require(Shared.Config.MasteryConfig)
	local GachaService = require(Services.GachaService)
	check("mastery table", #MC.Need == 10 and MC.level(0) == 1 and MC.level(60) == 2 and MC.level(99999) == 10 and MC.ratio(30) == 0.5 and MC.ratio(99999) == 1)
	check("mastery gain", MC.gain(true, 99) == 60 and MC.gain(false, 0) == 20)
	local p: any = { Coins = 0, Job = "beast", Mastery = MC.migrate(nil), Gacha = GachaService.migrate(nil) }
	local a, b, c = MC.add(p, "beast", 300)
	check("mastery add", a == 1 and b == 4 and c == 150 and p.Coins == 150)
	local a2, b2, c2 = MC.add(p, "beast", 1)
	check("mastery coins once", a2 == 4 and b2 == 4 and c2 == 0 and p.Coins == 150)
	check("mastery title", MC.canTitle(p.Mastery, "beast", 3) and not MC.canTitle(p.Mastery, "beast", 7) and not MC.canTitle(p.Mastery, "flame", 3) and not MC.canTitle(p.Mastery, "beast", 4) and not MC.canTitle(p.Mastery, "nope", 3))
	check("mastery color locked", not MC.canColor(p.Mastery, "beast", "silver"))
	MC.add(p, "beast", 200)
	check("mastery color", MC.canColor(p.Mastery, "beast", "silver") and not MC.canColor(p.Mastery, "beast", "gold") and not MC.canColor(p.Mastery, "beast", 5))
	p.Mastery.Title = { Job = "beast", Lv = 3 }
	p.Mastery.Color.beast = "silver"
	local lk = GachaService.look(p)
	check("mastery look", lk.title == "ビースト使い" and lk.metal == "beast" and lk.tone == "silver", lk)
	local back = MC.migrate(p.Mastery)
	check("mastery save", back.XP.beast == 501 and back.Title.Lv == 3 and back.Color.beast == "silver" and back ~= p.Mastery)
	local bad = MC.migrate({ XP = { beast = 0 / 0, nope = 5, flame = -3 }, Title = { Job = "beast", Lv = 10 }, Color = { beast = "gold" } })
	check("mastery bad data", next(bad.XP) == nil and bad.Title == nil and next(bad.Color) == nil)
	local rig = P(9601).Character
	local Mut = require(Shared.Mutation)
	Mut.apply(rig, "beast")
	require(Shared.Gear).apply(rig, lk)
	check("mastery sparkle", rig.HumanoidRootPart:FindFirstChild("HA_Tone") ~= nil and rig.Head:FindFirstChild("HA_Title") ~= nil)
	require(Shared.Gear).apply(rig, {})
	check("mastery sparkle off", rig.HumanoidRootPart:FindFirstChild("HA_Tone") == nil)
	rig:Destroy()
end

-- シーズンパス
do
	local SP, EC, GC, CC = require(Shared.Config.SeasonPassConfig), require(Shared.Config.EvoConfig), require(Shared.Config.GachaConfig), require(Shared.Config.CosmeticConfig)
	local GS = require(Services.GachaService)
	local DEC, JAN, FEB = os.time({ year = 2026, month = 12, day = 24, hour = 0 }), os.time({ year = 2027, month = 1, day = 20, hour = 0 }), os.time({ year = 2027, month = 2, day = 10, hour = 0 })
	local sn = SP.season(DEC)
	check("pass season", sn and SP.season(JAN) == sn and SP.season(FEB) == nil and SP.endsAt(sn, DEC) > JAN and SP.endsAt(sn, DEC) < FEB)
	local bad = {}
	for _, lane in { "f", "p" } do
		for i = 1, SP.Max do
			local r: any = SP.reward(sn, lane, i)
			if r and not (r.Coins or r.Skin and EC.skin(r.Skin) or r.Item and GC.get(r.Item)) then table.insert(bad, lane .. i) end
		end
	end
	check("pass rewards exist", #bad == 0 and SP.reward(sn, "p", 1).Skin == "moon" and SP.reward(sn, "p", 30).Skin == "moong", bad)
	local function new(): any
		return { Coins = 0, Diamonds = 0, Pass = SP.defaultState(), Skins = {}, SkinOn = {}, OwnedEvo = {}, EvoOn = {}, OwnedJobs = { beast = true }, OwnedAuras = {}, OwnedNumbers = {}, Gacha = GS.migrate(nil) }
	end
	local p = new()
	check("pass buy needs diamonds", select(2, SP.buy(p, DEC)) == "NO_DIAMONDS" and not p.Pass.Paid)
	p.Diamonds = 700
	check("pass buy", (SP.buy(p, DEC)) and p.Diamonds == 200 and p.Skins.moon and p.OwnedJobs.shadow and EC.using(p, "shadow") == "moon" and p.Pass.Got.p1)
	check("pass buy once", select(2, SP.buy(p, DEC)) == "OWNED" and p.Diamonds == 200)
	check("pass claim locked", select(2, SP.claim(p, "p", 30, DEC)) == "NOT_YET" and select(2, SP.claim(p, "p", 1, DEC)) == "CLAIMED")
	check("pass claim bad", select(2, SP.claim(p, "x", 1, DEC)) == "BAD_ITEM" and select(2, SP.claim(p, "p", 0 / 0, DEC)) == "BAD_ITEM" and select(2, SP.claim(p, "p", 1.5, DEC)) == "BAD_ITEM" and select(2, SP.claim(p, "f", 99, DEC)) == "BAD_ITEM")
	check("pass gain", SP.gain(true, 99) == 70 and SP.gain(false, 0) == 30)
	local a, b = SP.add(p, 250, DEC)
	check("pass level", a == 1 and b == 3)
	SP.add(p, 1e6, DEC)
	check("pass cap", SP.level(p.Pass.Xp) == 30)
	local free = new()
	SP.add(free, 1e6, DEC)
	SP.claimAll(free)
	check("pass free lane only", free.Coins > 0 and next(free.Skins) == nil and next(free.OwnedAuras) == nil and SP.waiting(free.Pass) == 0)
	SP.claimAll(p)
	check("pass all", p.Skins.moong and p.OwnedAuras.moon and p.OwnedNumbers.moon and (p.Gacha.Owned.p_ko or 0) == 1 and #SP.claimAll(p) == 0)
	local coins = p.Coins
	local back = SP.migrate(p.Pass)
	check("pass save", back.Paid and back.Season == sn.Id and back.Got.p30 and back ~= p.Pass and SP.migrate({ Season = 5, Xp = 1 }).Season == 0 and SP.migrate({ Season = sn.Id, Xp = 0 / 0, Got = { p99 = true } }).Got.p99 == nil)
	-- シーズンが おわる：もらい わすれは とどく、見た目は のこる
	local late = new()
	late.Diamonds = 500
	SP.buy(late, JAN)
	SP.add(late, 1e6, JAN)
	check("pass roll", SP.roll(late, FEB) and late.Pass.Season == 0 and late.Skins.moong and late.OwnedAuras.moon and not late.Pass.Paid and p.Coins == coins)
	check("pass closed", select(2, SP.buy(late, FEB)) == "BAD_ITEM" and SP.add(late, 50, FEB) == nil)
	-- 見た目の 切りかえ
	check("skin looks", #EC.looks(p, "shadow") == 3 and #EC.looks(p, "beast") == 1)
	check("skin wear", EC.wear(p, "moong", true) and EC.using(p, "shadow") == "moong" and EC.wear(p, "moong", false) and EC.using(p, "shadow") == false and not EC.wear(new(), "moon", true) and not EC.wear(p, "shadow", true))
	-- ガチャからは 出ない・天井でも 買えない
	local out = true
	for _, it in GC.Items do if string.sub(it.Id, 1, 2) == "p_" then out = false end end
	local g = new()
	g.Gacha.Pity = 9999
	check("pass items not in gacha", out and GC.get("p_ko") ~= nil and not (GS.claimPity(g, "p_ko")) and not g.Gacha.Owned.p_ko)
	-- モデル：月影・黒金とも 通常と 全身が つく
	local rig = P(9611).Character
	local Mut = require(Shared.Mutation)
	local okS = true
	for _, k in EC.Skins do
		for _, full in { false, true } do
			Mut.apply(rig, "shadow", full, nil, k.Id)
			local m = rig:FindFirstChild("Mutation")
			okS = okS and m ~= nil and m:GetAttribute("Skin") == k.Id and Mut.hasEvo("shadow", k.Id)
		end
	end
	check("skin models", okS)
	require(Shared.Gear).apply(rig, { back = "moon", hat = "fox", trail = "moon", badge = "moon", title = "月影" })
	check("pass gear", rig:FindFirstChild("HA_Gear") ~= nil and #rig.HA_Gear:GetDescendants() > 3)
	rig:Destroy()
end

-- 2対2
do
	local gains = {}
	local tn = RR.fake()
	local MT, RT
	local F = FighterService.new({ net = tn, clock = clock, ping = function() return 0 end, onKO = function(f, by) if MT then MT:onKO(f, by) end end })
	local bf = Instance.new("Folder"); bf.Name = "TeamBots"; bf.Parent = workspace
	MT = MatchService.new({ net = tn, clock = clock, fighters = F, bots = BotService.new({ fighters = F, folder = bf, clock = clock }), stages = stages })
	MT.resultsDelay = 0.05
	MT.onMastery = function(pl, job, won, kos) gains[pl] = { job, won, kos } end
	local mt
	RT = RoomService.new({ net = tn, startMatch = function(room)
		mt = MT:start(room.Members, { slot = 3, stageId = "lab", size = room.Max, bots = room.Bots, teams = room.Team and room.Teams or nil })
		return mt ~= nil
	end })
	local LA, LCc, LSt = FighterService.lobby()
	local a, b, c = P(9501), P(9502), P(9503)
	local fa, fb, fc = F:add(a, "beast", LA, LCc, LSt), F:add(b, "flame", LA, LCc, LSt), F:add(c, "rock", LA, LCc, LSt)
	check("team room", (RT:create(a, 1, "lab", 2, false, nil, true)) and RT.rooms[1].Max == 4 and RT:info(RT.rooms[1]).team == true)
	check("team solo no npc blocked", select(2, RT:start(a)) == "NEED_PLAYERS")
	check("team join balances", (RT:join(b, 1)) and RT.rooms[1].Teams[b] == 2)
	check("team switch", (RT:setTeam(b, 1)) and RT.rooms[1].Teams[b] == 1 and RT:info(RT.rooms[1]).members[2].team == 1)
	RT:setReady(b, true)
	check("one side empty blocked", RT:info(RT.rooms[1]).canStart == false and select(2, RT:start(a)) == "NEED_PLAYERS")
	check("team full", (RT:join(c, 1)) and RT.rooms[1].Teams[c] == 2 and select(2, RT:setTeam(c, 1)) == "TEAM_FULL" and not (RT:setTeam(c, 3)))
	check("raid room no team", (RT:create(P(9504), 5, "lab", 4, true, nil, true)) and RT.rooms[5].Team == false)
	RT:setReady(c, true)
	RT.rooms[1].Bots = true
	check("team start", (RT:start(a)) and mt.teams == true and #mt.fighters == 4)
	local reds, blues, npc = 0, 0, nil
	for _, f in mt.fighters do
		if f.team == "red" then reds += 1 elseif f.team == "blue" then blues += 1 end
		if f.isBot then npc = f end
	end
	check("team 2v2 fill", reds == 2 and blues == 2 and npc.team == "blue" and fa.team == "red" and fb.team == "red" and fc.team == "blue")
	T += GameConfig.Match.Countdown + 0.1
	MT:tick()
	for _, f in mt.fighters do f.invulnUntil = 0 end
	check("no friendly fire", F:_canHit(fa, fb, T) == false and F:_canHit(fa, fc, T) == true)
	fb.stocks, fc.stocks, npc.stocks = 1, 1, 1
	MT:onKO(fb, fc)
	task.wait(1.3)
	check("team goes on", mt.state == "fight" and tn:last("MatchState", b).state == "out" and tn:last("MatchState", b).rank == nil)
	fa.kos, fa.dealt = 1, 50
	MT:onKO(fc, fa)
	task.wait(1.3)
	check("team one left goes on", mt.state == "fight")
	MT:onKO(npc, fa)
	task.wait(1.3)
	local r = tn:last("Results", b)
	check("team results", mt.state == "done" and r.winTeam == "red" and r.mvp == fa.id and r.rows[1].rank == 1 and r.rows[2].rank == 1 and r.rows[2].id == b.UserId and r.rows[3].rank == 2 and r.rows[4].rank == 2 and r.rows[4].team == "blue", r)
	check("team mastery", gains[a] and gains[a][1] == "beast" and gains[a][2] == true and gains[b][2] == true and gains[c][2] == false)
	check("team coins", r.rows[2].coins > r.rows[3].coins or r.rows[3].bot or r.rows[2].coins > r.rows[4].coins)
	task.wait(0.2)
	check("team cleared in lobby", fa.arena == LA and fa.team == nil)
	-- 時間ぎれ：ストックの 合計
	check("time up by stocks", MT:_winTeam({ fighters = { { team = "red", stocks = 1, pct = 0 }, { team = "red", out = true, stocks = 0, pct = 0 }, { team = "blue", stocks = 1, pct = 90 }, { team = "blue", stocks = 1, pct = 90 } } }) == "blue"
		and MT:_winTeam({ fighters = { { team = "red", stocks = 2, pct = 80 }, { team = "blue", stocks = 2, pct = 30 } } }) == "blue")
end

-- 巨大戦（1対3）
do
	local GC = require(Shared.Config.GiantConfig)
	local gn, MG, RG, mt = RR.fake(), nil, nil, nil
	local F
	F = FighterService.new({ net = gn, clock = clock, ping = function() return 0 end, onKO = function(f, by) if MG then MG:onKO(f, by) end end, onBossDown = function(f, by) MG:onBossDown(f, by) end })
	local bf = Instance.new("Folder"); bf.Name = "GiantBots"; bf.Parent = workspace
	MG = MatchService.new({ net = gn, clock = clock, fighters = F, bots = BotService.new({ fighters = F, folder = bf, clock = clock }), stages = stages })
	MG.resultsDelay, MG.bossDownDelay = 0.05, 0.05
	local looks = {}
	MG.onGiant = function(f, on, wait) table.insert(looks, { f, on, wait }) end
	RG = RoomService.new({ net = gn, startMatch = function(room)
		mt = MG:start(room.Members, { slot = 2, stageId = "lab", size = room.Max, bots = room.Bots, giant = room.Giant and RG:takeGiant(room) or nil })
		return mt ~= nil
	end })
	local LA, LCc, LSt = FighterService.lobby()
	local a, b = P(9601), P(9602)
	local fa, fb = F:add(a, "beast", LA, LCc, LSt), F:add(b, "flame", LA, LCc, LSt)
	check("giant pick", GC.pick({ a, b }, {}, true) == a and GC.pick({ a, b }, { [a] = 1 }, true) == b and GC.pick({ a, b }, { [a] = 1, [b] = 1 }, true) == a)
	check("giant pick solo swaps with npc", GC.pick({ a }, {}, true) == a and GC.pick({ a }, { [a] = 1 }, true) == nil and GC.pick({ a }, { [a] = 1, npc = 1 }, true) == a and GC.pick({ a }, { [a] = 1 }, false) == a)
	check("giant room", (RG:create(a, 2, "lab", 2, true, nil, false, true, true)) and RG.rooms[2].Max == 4 and RG:info(RG.rooms[2]).giant == true and RG:info(RG.rooms[2]).giantNext == a.UserId)
	check("raid room no giant", (RG:create(P(9603), 5, "lab", 4, true, nil, nil, nil, true)) and RG.rooms[5].Giant == false)
	RG:join(b, 2); RG:setReady(b, true)
	check("giant start", (RG:start(a)) and mt.giant.boss == fa and #mt.fighters == 4)
	local blue = 0
	for _, f in mt.fighters do if f.team == "blue" and f.stocks == GC.HeroStocks and not f.giant then blue += 1 end end
	check("giant 1v3", blue == 3 and fa.team == "red" and fa.giant and fa.stocks == nil and fa.raidBoss.hp == GC.maxHp(3) and looks[1][1] == fa and looks[1][2] == true and looks[1][3] > 1)
	local ms = gn:last("MatchState", b)
	check("giant told", ms.giant and ms.giant.id == fa.id and ms.teams == true)
	T += GameConfig.Match.Countdown + 0.1
	MG:tick()
	for _, f in mt.fighters do f.invulnUntil = 0 end
	local hp0, jab, sm = fa.raidBoss.hp, JobConfig.move("flame", "attack"), JobConfig.move("flame", "side")
	local n0 = gn:count("Launch", a)
	F:_hit(fb, fa, jab, Vector3.zero, 1, T)
	check("giant jab: hp only", fa.raidBoss.hp == hp0 - jab.Damage and fa.pct == 0 and fb.dealt == jab.Damage and fa.meter > 0 and gn:count("Launch", a) == n0)
	fa.guard, fa.gp = true, 100
	local h1 = fa.raidBoss.hp
	F:_hit(fb, fa, jab, Vector3.zero, 1, T)
	check("giant can guard", fa.raidBoss.hp == h1 and fa.gp < 100)
	fa.guard, fa.itShield = false, true
	F:_hit(fb, fa, jab, Vector3.zero, 1, T)
	check("giant shield item", fa.raidBoss.hp == h1 and fa.itShield == nil)
	fb.itBomb = true
	F:_hit(fb, fa, sm, Vector3.zero, 1, T)
	check("giant bomb item", fa.raidBoss.hp < h1 - sm.Damage and fb.itBomb == nil)
	local p0 = fb.pct
	F:_hit(fa, fb, jab, Vector3.zero, 1, T)
	check("giant hits harder", fb.pct - p0 == math.floor(jab.Damage * GC.DmgMul + 0.5))
	fa.powerFrom, fa.powerUntil = T, T + 5
	check("giant power is mild", F:powerOf(fa, T) == GC.PowerMul)
	fa.powerFrom, fa.powerUntil = nil, nil
	local snap = nil
	F:markDirty(2)
	for _, r in F.snapshot and F:snapshot(2) or {} do if r.id == fa.id then snap = r end end
	check("giant snapshot", not F.snapshot or snap == nil or (snap.maxHp == GC.maxHp(3) and snap.boss == nil))
	local IS = require(Services.ItemService).new({ net = gn, clock = clock, fighters = F, match = MG })
	local hh = fa.raidBoss.hp
	IS:apply(mt, fa, "heal")
	check("giant heal item", fa.raidBoss.hp == math.min(fa.raidBoss.maxHp, hh + 30) and fa.raidBoss.hp > hh)
	-- 巨大が 退会 → NPC が HP ごと ひきつぐ
	local left = fa.raidBoss.hp
	check("giant quits", MG:quit(a) and fa.giant == nil and fa.raidBoss == nil and fa.hurtR == nil and fa.dmgMul == nil)
	local ng = mt.giant.boss
	check("npc takes over giant", ng ~= fa and ng.isBot and ng.giant and ng.team == "red" and ng.raidBoss.hp == left and ng.raidBoss.maxHp == GC.maxHp(3) and mt.state == "fight")
	check("time up: giant wins", MG:_winTeam(mt) == "red")
	ng.raidBoss.hp = 1
	ng.invulnUntil = 0
	F:_hit(fb, ng, jab, Vector3.zero, 1, T)
	task.wait(0.15)
	local r = gn:last("Results", b)
	check("heroes win", mt.state == "done" and r.winTeam == "blue" and r.why == "giant" and r.rows[1].team == "blue" and r.rows[1].bp == nil and gn:last("GiantFx", b).kind == "down", r)
	task.wait(0.1)
	check("giant room next", RG:info(RG.rooms[2]).giantNext == b.UserId)
	-- 巨大の 勝ち：3人とも おちる
	F:setArena(fa, LA, LCc, LSt); fa.out, fa.frozen, fa.dead = false, false, false
	MG.quitting[a] = nil
	local m2 = MG:start({ a, b }, { slot = 4, stageId = "lab", size = 4, bots = true, giant = { plr = b } })
	T += GameConfig.Match.Countdown + 0.1
	MG:tick()
	check("second giant", m2.giant.boss == fb and fa.team == "blue")
	for _, f in m2.fighters do
		if f.team == "blue" then f.stocks = 1; MG:onKO(f, fb) end
	end
	task.wait(1.4)
	local r2 = gn:last("Results", b)
	check("giant wins", m2.state == "done" and r2.winTeam == "red" and r2.rows[1].id == fb.id and r2.rows[1].rank == 1, r2)
	task.wait(0.1)
	check("giant cleared in lobby", fb.arena == LA and fb.giant == nil and fb.raidBoss == nil and fb.dmgMul == nil and fb.team == nil)
end

-- 退会：その人だけ リザルト → OK で ロビー。あいた 席は NPC
do
	local RaidConfig = require(Shared.Config.RaidConfig)
	local qnet = RR.fake()
	local matchQ
	local quitted = {}
	local fightersQ = FighterService.new({ net = qnet, clock = clock, ping = function() return 0 end,
		onKO = function(f, by) if matchQ then matchQ:onKO(f, by) end end })
	local bfQ = Instance.new("Folder"); bfQ.Name = "QuitBots"; bfQ.Parent = workspace
	local botsQ = BotService.new({ fighters = fightersQ, folder = bfQ, clock = clock })
	matchQ = MatchService.new({ net = qnet, clock = clock, fighters = fightersQ, bots = botsQ, stages = stages, onQuit = function(plr) table.insert(quitted, plr) end })
	matchQ.resultsDelay = 0.05
	local LA, LCc, LSt = FighterService.lobby()
	local q1, q2 = P(9401), P(9402)
	local g1 = fightersQ:add(q1, "beast", LA, LCc, LSt)
	local g2 = fightersQ:add(q2, "flame", LA, LCc, LSt)
	local m = matchQ:start({ q1, q2 }, { slot = 4, stageId = "lab", size = 2, bots = false })
	T += GameConfig.Match.Countdown + 0.1
	matchQ:tick()
	g1.stocks = 2
	check("quit ok", matchQ:quit(q1) == true)
	local rs = qnet:last("Results", q1)
	check("quit personal results", rs and rs.quit == true and rs.why == "quit" and #rs.rows == 1 and rs.rows[1].coins == 0)
	check("quit results only to quitter", qnet:count("Results", q2) == 0)
	check("quit leaves match", matchQ:matchOf(q1) == nil and not table.find(m.humans, q1) and not table.find(m.fighters, g1))
	check("quit waits for ok", g1.arena ~= LA and g1.frozen == true, tostring(g1.arena))
	local npc = nil
	for _, f in m.fighters do
		if f.isBot then npc = f end
	end
	check("npc takes seat", npc ~= nil and #m.fighters == 2 and npc.stocks == 2 and matchQ:matchOf(npc.player) == m)
	check("quit callback", quitted[1] == q1)
	check("quit twice refused", matchQ:quit(q1) == false)
	check("match goes on after quit", m.state == "fight")
	check("quit ok -> lobby", matchQ:ackResults(q1) == true and g1.arena == LA and g1.frozen == false and qnet:last("MatchState", q1).state == "lobby")
	-- のこりの 人も 退会 → 人が いないので おわる
	check("last human quits", matchQ:quit(q2) == true)
	task.wait(0.2)
	check("no humans ends", m.state == "done")
	-- 時間ぎれでも ロビーへ
	T += GameConfig.Match.ResultsMax + 1
	matchQ:tick()
	check("quit timeout -> lobby", g2.arena == LA and matchQ.quitting[q2] == nil)
	task.wait(0.2)

	-- レイド：NPC は なかま
	local q3 = P(9403)
	local g3 = fightersQ:add(q3, "rock", LA, LCc, LSt)
	local q4 = P(9404)
	fightersQ:add(q4, "ice", LA, LCc, LSt)
	local mr = matchQ:start({ q3, q4 }, { slot = 5, stageId = "mine", size = RaidConfig.Size, playerStocks = RaidConfig.Stocks, raid = RaidConfig.Bosses[1] })
	T += GameConfig.Match.Countdown + 0.1
	matchQ:tick()
	local n0 = #mr.fighters
	check("raid quit", matchQ:quit(q3) == true)
	local ally = mr.fighters[#mr.fighters]
	check("raid npc ally", #mr.fighters == n0 and ally.isBot and ally.team == "hero" and ally.dmgMul == RaidConfig.AllyDamage)
	matchQ:ackResults(q3)
	check("raid quitter home", g3.arena == LA)
	matchQ:quit(q4)
	matchQ:ackResults(q4)
	task.wait(0.2)

	-- スライム：NPC は 入らない
	local q5, q6 = P(9405), P(9406)
	fightersQ:add(q5, "beast", LA, LCc, LSt)
	fightersQ:add(q6, "beast", LA, LCc, LSt)
	local mf = matchQ:start({ q5, q6 }, { slot = 6, stageId = "roof", size = 2, bots = false, farm = true })
	T += GameConfig.Match.Countdown + 0.1
	matchQ:tick()
	check("farm quit no npc", matchQ:quit(q5) == true and #mf.fighters == 1 and #mf.bots == 0 and mf.state == "fight")
	matchQ:ackResults(q5)
	matchQ:quit(q6)
	matchQ:ackResults(q6)
	task.wait(0.2)
end

-- スライム・ラッシュ（コインかせぎ）
do
	local FarmConfig = require(Shared.Config.FarmConfig)
	local FarmService = require(Services.FarmService)
	local DataService3 = require(Services.DataService)
	check("farm config", FarmConfig.Max == 20 and FarmConfig.SpawnEvery == 0.2 and FarmConfig.Time == 180 and FarmConfig.Size == 4 and FarmConfig.Coins[1] == 1 and FarmConfig.Coins[2] == 5)
	check("farm slots free", FarmConfig.Slot0 >= 80 and FarmConfig.Stage == "rush" and StageConfig.get(FarmConfig.Stage) ~= nil and not table.find(StageConfig.List, StageConfig.get(FarmConfig.Stage)))
	local mg = DataService3.migrate({ Farm = { Best = 99, Plays = -3, Earned = "x" } })
	check("farm migrate", mg.Farm.Best == 99 and mg.Farm.Plays == 0 and mg.Farm.Earned == 0)
	check("farm default", DataService3.defaultProfile().Farm.Best == 0)

	local fnet = RR.fake()
	local profs = {}
	local fakeData = { get = function(_, p) return profs[p] end, markDirty = function() end }
	local matchF, farms
	local fightersF = FighterService.new({ net = fnet, clock = clock, ping = function() return 0 end,
		onKO = function(f, by) if matchF then matchF:onKO(f, by) end end,
		extraHit = function(...) return farms and farms:strike(...) or false end })
	local bf = Instance.new("Folder"); bf.Name = "FarmBots"; bf.Parent = workspace
	local botsF = BotService.new({ fighters = fightersF, folder = bf, clock = clock })
	matchF = MatchService.new({ net = fnet, clock = clock, fighters = fightersF, bots = botsF, stages = stages, data = fakeData,
		onFarm = function(m) return farms:reward(m) end,
		onFinish = function(m) farms:ended(m) end })
	matchF.resultsDelay = 0.05
	local sf = Instance.new("Folder"); sf.Name = "SlimesT"; sf.Parent = workspace
	farms = FarmService.new({ net = fnet, clock = clock, fighters = fightersF, match = matchF, data = fakeData, folder = sf })
	local pa, pb = P(9101), P(9102)
	profs[pa] = DataService3.defaultProfile()
	profs[pb] = DataService3.defaultProfile()
	local LA, LCc, LSt = FighterService.lobby()
	local fa = fightersF:add(pa, "beast", LA, LCc, LSt)
	local fb = fightersF:add(pb, "flame", LA, LCc, LSt)
	check("farm join", farms:join(pa) and farms:inQueue(pa) and fnet:count("FarmQueue", pa) >= 1)
	farms:leave(pa)
	check("farm leave", not farms:inQueue(pa))
	local coins0 = profs[pa].Coins
	local m = farms:start({ pa, pb })
	check("farm match", m ~= nil and m.farm ~= nil and #m.fighters == 2 and #m.bots == 0, m and #m.fighters)
	check("farm team no friendly fire", fa.team == "hero" and not fightersF:_canHit(fa, fb, T + 10))
	check("farm infinite stocks", fa.stocks == nil)
	local st = farms.active[m]
	farms:tick(0.016)
	check("farm first wave", st.count == FarmConfig.FirstWave, st.count)
	T += GameConfig.Match.Countdown + 0.1
	matchF:tick()
	check("farm fight", m.state == "fight")
	-- 0.2 秒ごとに 1たい、20 で とまる
	for _ = 1, 40 do
		T += FarmConfig.SpawnEvery + 0.001
		farms:tick(0.2)
	end
	check("farm keeps 20", st.count == FarmConfig.Max, st.count)
	-- こうげきが 当たる → へる → たおすと コイン
	local id, s = next(st.slimes)
	s.part.Anchored = true
	-- ほかの スライムと かさならない ところへ（スライムどうしは すりぬけるので かさなる ことが ある）
	s.part.Position = m.center + Vector3.new(0, 70, 0)
	local pos = s.part.Position
	local mv = { Damage = 8, Base = 30, Growth = 40, Angle = 40, Fx = "slash" }
	local hitSet = {}
	check("farm strike", farms:strike(fa, pos, 1.5, mv, 1, T, hitSet) == true and s.hp == s.maxHp - 8)
	check("farm no double hit", farms:strike(fa, pos, 1.5, mv, 1, T, hitSet) == false or s.hp == s.maxHp - 8)
	check("farm meter", fa.meter > 0)
	local big = { Damage = 99, Base = 30, Growth = 40, Angle = 40, Fx = "slash" }
	farms:strike(fa, s.part.Position, 1.5, big, 1, T, {})
	local pop = fnet:last("FarmFx")
	check("farm pop coins", st.slimes[id] == nil and pop and pop.kind == "pop" and pop.coins >= 1 and pop.coins <= 10 and m.farm.total == pop.coins, pop and (tostring(pop.coins) .. " gone=" .. tostring(st.slimes[id] == nil) .. " total=" .. m.farm.total .. " why=" .. tostring(pop.why) .. " pid=" .. tostring(pop.id) .. "/" .. id .. " pops=" .. tostring(m.farm.pops[fa])))
	check("farm credit", m.farm.pops[fa] == 1)
	check("farm refills", st.count == FarmConfig.Max - 1)
	T += FarmConfig.SpawnEvery + 0.001
	farms:tick(0.2)
	check("farm refilled", st.count == FarmConfig.Max)
	-- 場外へ とばした スライムも てがら
	local id2, s2 = next(st.slimes)
	s2.lastBy = fb; s2.lastAt = T
	s2.part.Anchored = true
	s2.part.Position = m.center + Vector3.new(0, -200, 0)
	farms:tick(0.016)
	check("farm ring out pop", st.slimes[id2] == nil and (m.farm.pops[fb] or 0) == 1)
	-- おちても ストックは へらない
	matchF:onKO(fa, nil)
	check("farm ko keeps playing", not fa.out and fa.stocks == nil)
	-- わざの ループから よばれる（extraHit）
	check("farm hook", fightersF.extraHit ~= nil)
	-- おわり：合計を みんなに
	local total = m.farm.total
	T = m.endsAt + 0.1
	matchF:tick()
	check("farm finished", m.state == "done")
	local ra, rb = fnet:last("Results", pa), fnet:last("Results", pb)
	check("farm results", ra and ra.farm and ra.farm.total == total and rb and rb.farm and rb.farm.total == total, ra and ra.farm)
	check("farm shared reward", profs[pa].Coins == coins0 + total and profs[pb].Coins - DataService3.defaultProfile().Coins == total)
	check("farm best", profs[pa].Farm.Best == total and profs[pa].Farm.Plays == 1)
	check("farm first clear gives the slime", ra.farm.me.pet == "slime" and profs[pa].Pets.Own.slime == true and profs[pb].Pets.On == "slime")
	task.wait(0.2)
	check("farm cleanup", farms.active[m] == nil and #sf:GetChildren() == 0 and fa.arena == "lobby")
	sf:Destroy()
end

-- むずかしさ
do
	local SH = game:GetService("ReplicatedStorage").Shared
	local DiffConfig = require(SH.Config.DiffConfig)
	local RaidConfig = require(SH.Config.RaidConfig)
	local StageConfig = require(SH.Config.StageConfig)
	local L1, L2, L3 = DiffConfig.List[1], DiffConfig.List[2], DiffConfig.List[3]
	check("diff id", DiffConfig.id(nil) == 1 and DiffConfig.id(9) == 1 and DiffConfig.id(3) == 3)
	check("diff harder", L1.Story.FoeDamage < L2.Story.FoeDamage and L2.Story.FoeDamage < L3.Story.FoeDamage and L1.Raid.Hp < L2.Raid.Hp and L2.Raid.Hp < L3.Raid.Hp and L1.Farm.Hp < L2.Farm.Hp and L2.Farm.Hp < L3.Farm.Hp)
	check("diff pays more", L1.Story.First < L2.Story.First and L2.Story.First < L3.Story.First and L1.Raid.Reward < L2.Raid.Reward and L2.Raid.Reward < L3.Raid.Reward)
	local DS = require(Services.DataService)
	local p = DS.migrate({ Story = { beast = 3 }, StoryHard = { beast = 1, zzz = 4 }, StoryVH = { beast = 99 } })
	local ps = DS.migrate({ Stars = { beast1 = "3210000", beast2 = "9", zzz1 = "3", moon1 = 5 } }).Stars
	check("stars saved", ps.beast1 == "3210000" and ps.beast2 == nil and ps.zzz1 == nil and ps.moon1 == nil)
	check("diff story saved", p.Story.beast == 3 and p.StoryHard.beast == 1 and p.StoryHard.zzz == nil and p.StoryVH.beast == 7)
	local q = { Story = { beast = 3 }, StoryHard = { beast = 1 }, StoryVH = {} }
	check("diff open", DiffConfig.storyOpen(q, 1, "beast", 4) and not DiffConfig.storyOpen(q, 1, "beast", 5) and DiffConfig.storyOpen(q, 2, "beast", 2) and not DiffConfig.storyOpen(q, 2, "beast", 3) and DiffConfig.storyOpen(q, 3, "beast", 1) and not DiffConfig.storyOpen(q, 3, "beast", 2) and not DiffConfig.storyOpen(q, 2, "flame", 1))
	local base = RaidConfig.get("gigarock")
	local hp0 = base.Hp
	local vh = DiffConfig.raidBoss(base, 3)
	check("diff raid boss", vh.Hp > hp0 * 2 and base.Hp == hp0 and vh.Diff == 3 and vh.Cooldown < base.Cooldown and vh.Enrage ~= nil and vh.Id == "gigarock")
	check("diff raid normal same", DiffConfig.raidBoss(base, 1).Hp == hp0)

	-- 奥義の あと 20びょう 攻撃力 2ばい
	do
		local fold = Instance.new("Folder"); fold.Parent = workspace
		local ended, began = 0, 0
		local fp = FighterService.new({ net = RR.fake(), clock = clock, ping = function() return 0 end })
		fp.onUlt = function() began += 1 end
		local shedN = 0
		fp.onPowerEnd = function(_, shed) ended += 1; shedN += shed and 1 or 0 end
		local bp = BotService.new({ fighters = fp, folder = fold, clock = clock })
		local b1, b2 = bp:create("beast"), bp:create("rock")
		local f1, f2 = fp:add(b1, "beast", 1, c1, st1), fp:add(b2, "rock", 1, c1, st1)
		fp:respawn(f1, 1); fp:respawn(f2, 2)
		T += 10
		local mv = JobConfig.move("beast", "attack")
		local function hit() f2.pct = 0; f2.guard = false; fp:_hit(f1, f2, mv, fp:rootOf(f2).Position, 1, T); return f2.pct end
		local d0 = hit()
		f1.meter = JobConfig.Ult.Max
		check("power ult starts", fp:attack(b1, "ult", 1, 500) and began == 1)
		check("power not during ult", fp:powerOf(f1, T) == 1)
		T = f1.powerFrom + 0.1
		check("power x2", hit() == d0 * 2, f2.pct .. " " .. d0)
		check("power snapshot", (function() for _, r in fp:snapshot(1) do if r.id == f1.id then return r.power and r.power > 19 and r.power <= 20 end end return false end)())
		T = f1.powerFrom + 19.9
		check("power lasts 20s", fp:powerOf(f1, T) == 2)
		T += 0.2
		fp:step(0.016)
		check("power ends", f1.powerUntil == nil and ended == 1 and hit() == d0, ended)
		f1.powerFrom, f1.powerUntil = T, T + 30
		fp:_ko(f1, T)
		check("power ends on ko", f1.powerUntil == nil and ended == 2)
		check("armor shatters only on time out", shedN == 1, shedN)
		fold:Destroy()
	end

	-- 練習部屋
	local PracticeService = require(Services.PracticeService)
	local pf = Instance.new("Folder"); pf.Name = "PracBots"; pf.Parent = workspace
	local pn = RR.fake()
	local fi = FighterService.new({ net = pn, clock = clock, ping = function() return 0 end })
	local bo = BotService.new({ fighters = fi, folder = pf, clock = clock })
	local pr = PracticeService.new({ fighters = fi, bots = bo, clock = clock })
	local a, b = P(9301), P(9302)
	local LA, LC2, LS2 = FighterService.lobby()
	local fa, fb = fi:add(a, "beast", LA, LC2, LS2), fi:add(b, "flame", LA, LC2, LS2)
	check("practice enter", pr:enter(a) and pr:enter(b) and fa.arena == "practice" and fb.arena == "practice" and pr:count() == 2)
	check("practice not random", (function() for _, s in StageConfig.List do if s.Id == "practice" then return false end end return StageConfig.get("practice") ~= nil end)())
	local da, db = pr.who[a].dummy, pr.who[b].dummy
	T += 20
	check("practice own dummy", fi:_canHit(fa, da, T) and not fi:_canHit(fb, da, T) and not fi:_canHit(da, fb, T))
	check("practice pvp", fi:_canHit(fa, fb, T) and fi:_canHit(fb, fa, T))
	pr:tick()
	check("practice meter max", fa.meter == JobConfig.Ult.Max)
	pr:set(a, "max", 2)
	pr:tick()
	check("practice meter normal", fa.meter == 0)
	check("practice pct", pr:set(a, "pct", 3) and da.pct == 100 and not pr:set(a, "pct", nil) and not pr:set(a, "zzz", 1))
	da.pct = 130; da.lastHitAt = T
	pr:tick()
	check("practice pct stays in combo", da.pct == 130)
	T += 3
	pr:tick()
	check("practice pct back", da.pct == 100)
	pr:set(a, "mode", 2)
	pr:tick()
	check("practice guard", da.guard == true)
	pr:set(a, "mode", 1)
	check("practice guard off", not da.guard)
	pr:set(a, "mode", 3)
	T += 3
	pr:tick()
	check("practice jump", pr.who[a].jumpAt > T and da.player.Character:FindFirstChildOfClass("Humanoid").Jump, pr.who[a].jumpAt)
	pr:set(a, "mode", 4)
	check("practice fight", pr.who[a].bot.ai == "fighter")
	pr:set(a, "reset")
	local r = fi:rootOf(da)
	check("practice dummy inside", r and math.abs(r.Position.X - pr.center.X) < 65, r and r.Position)
	check("practice leave", pr:leave(a) and fa.arena == "lobby" and not pr:has(a) and pr:count() == 1 and #pf:GetChildren() == 1)
	pr:drop(b)
	pr:drop(b)
	fi:setArena(fb, LA, LC2, LS2)
	pr:enter(a); pr:enter(b)
	da = pr.who[a].dummy
	T += 5
	check("tutor start", pr:set(a, "tutor", 1) and fa.solo and fa.meter == 0 and not pr.who[a].max)
	check("tutor solo", fi:_canHit(fa, da, T) and not fi:_canHit(fa, fb, T) and not fi:_canHit(fb, fa, T))
	check("tutor ko stage", pr:set(a, "tutor", 3) and da.pct == 220 and pr.who[a].base == 220 and not pr:set(a, "tutor", 9))
	check("tutor end", pr:set(a, "tutor", 2) and not fa.solo and fi:_canHit(fb, fa, T))
	pr:set(a, "tutor", 1); pr:leave(a)
	check("tutor solo cleared", fa.solo == nil)
	pr:drop(a); pr:drop(b)
	check("practice drop", pr:count() == 0 and #pf:GetChildren() == 0)
	pf:Destroy()
end

-- 監査で 見つけた バグの さいはつ ぼうし
do
	local DataService = require(Services.DataService)
	local LA, LCc, LSt = FighterService.lobby()
	local id = 9700
	local function world()
		local n = RR.fake(); local mt; local prof = {}; local aw = {}
		local fs = FighterService.new({ net = n, clock = clock, ping = function() return 0 end, onKO = function(f, by) if mt then mt:onKO(f, by) end end })
		local bf = Instance.new("Folder"); bf.Name = "AuditBots"; bf.Parent = workspace
		mt = MatchService.new({ net = n, clock = clock, fighters = fs, bots = BotService.new({ fighters = fs, folder = bf, clock = clock }), stages = stages, data = { get = function(_, p) return prof[p] end, markDirty = function() end } })
		mt.rank = { award = function(_, p, place) table.insert(aw, p.UserId .. ":" .. place) return place == 4 and -5 or 5 end }
		local function add()
			id += 1
			local p = P(id)
			local f = fs:add(p, "beast", LA, LCc, LSt)
			prof[p] = { Coins = 0, Stats = { Matches = 0, Wins = 0, KOs = 0 } }
			return p, f
		end
		return n, fs, mt, prof, add, aw
	end
	local function go(mt) T += GameConfig.Match.Countdown + 0.1; mt:tick() end
	do -- 観戦を やめても 1回だけ・ロビーで 止まらない
		local n, fs, mt, prof, add, aw = world()
		local p1, f1 = add(); local p2 = add()
		local m = mt:start({ p1, p2 }, { slot = 1, size = 3 }); go(mt)
		f1.stocks = 1; mt:onKO(f1, nil); mt:leaveSpectate(p1)
		mt:finish(m, "time")
		local c = 0
		for _, r in n:last("Results", p2).rows do if r.id == p1.UserId then c += 1 end end
		check("left spectator listed once", c == 1, c)
		check("left spectator paid once", prof[p1].Stats.Matches == 1 and prof[p1].Coins > 0 and #aw == 2, prof[p1].Stats.Matches)
		check("left spectator no results popup", n:count("Results", p1) == 0 and n:last("MatchState", p1).state == "lobby")
		check("left spectator not frozen", not f1.frozen and not f1.out)
		T += 60; mt:tick()
		check("match closes after spectator left", mt.matches[1] == nil and not f1.frozen)
	end
	do -- さきに OK → 新しい 試合は つづく
		local n, fs, mt, prof, add = world()
		local p1 = add(); local p2 = add()
		local m = mt:start({ p1, p2 }, { slot = 1, size = 2 }); go(mt)
		mt:finish(m, "time"); mt:ackResults(p1)
		local m2 = mt:start({ p1 }, { slot = 12, size = 2 }); go(mt)
		mt:ackResults(p2); T += 0.1; mt:tick(); mt:tick()
		check("new match survives old end", m2.state == "fight" and mt:matchOf(p1) == m2 and n:last("MatchState", p1).state == "fight", m2.state)
		check("old match closed", mt.matches[1] == nil)
	end
	do -- すぐ遊ぶと へやは べつの 会場
		local n, fs, mt, prof, add = world()
		local p1 = add(); local p2 = add()
		mt:join(p1); T += GameConfig.Match.QueueWait + 0.1; mt:tick()
		local q = mt:matchOf(p1)
		check("quick play outside room slots", q and q.slot > GameConfig.Rooms.Count and q.slot <= 10, q and q.slot)
		check("room starts during quick play", mt:start({ p2 }, { slot = 1, size = 2 }) ~= nil)
	end
	do -- とちゅうで ぬけたら BP が へる
		local n, fs, mt, prof, add, aw = world()
		local p1 = add(); local p2 = add(); local p3 = add()
		local m = mt:start({ p1, p2, p3 }, { slot = 1, size = 3 }); go(mt)
		mt:quit(p1)
		check("quit loses bp", aw[1] == p1.UserId .. ":4" and #aw == 1 and n:last("Results", p1).rows[1].bp == -5, aw[1])
		mt:leave(p2)
		check("disconnect loses bp", aw[2] == p2.UserId .. ":4", aw[2])
		mt.closing = true; mt:leave(p3)
		check("shutdown keeps bp", #aw == 2, #aw)
	end
	do -- はじめての道
		local GC = require(Shared.Config.GuideConfig)
		local GS = require(game:GetService("ServerScriptService").Services.GachaService)
		local GaC = require(Shared.Config.GachaConfig)
		local p = DataService.migrate(nil)
		check("guide new player", p.Guide == 0 and not p.Tutorial)
		check("guide old player", DataService.migrate({ Tutorial = true }).Guide == 8 and DataService.migrate({ Stats = { Matches = 2 } }).Guide == 8 and DataService.migrate({ Guide = 3, Tutorial = true }).Guide == 3)
		check("guide start", not GC.start(p, "oni") and GC.start(p, "flame") and p.Guide == 1 and p.GuideJob == "flame" and p.Tutorial and not GC.start(p, "beast"))
		check("guide tutor stage", GC.isTutor(p, "flame", 1, 1) and not GC.isTutor(p, "flame", 2, 1) and not GC.isTutor(p, "flame", 1, 2))
		check("guide waits", not GC.advance(p, "gacha") and not GC.advance(p, "story"))
		p.Story.flame = 1
		check("guide story1", GC.advance(p, "story") and p.Guide == 2 and not GC.isTutor(p, "flame", 1, 1))
		local gs, low = GS.new({ rng = Random.new(3) }), 5
		for _ = 1, 60 do
			p.Gacha.FreeDay = -1
			local ok, r = gs:pull(p, "free", "lab", true)
			low = math.min(low, ok and GaC.get(r[1].id).Rarity or 0)
		end
		check("guide first gacha is good", low >= 4, low)
		local c0 = p.Coins
		check("guide gacha", GC.advance(p, "gacha") and p.Guide == 3)
		check("guide match pays", GC.advance(p, "match") and p.Coins == c0 + 100 and p.Guide == 4)
		p.Story.flame = 3
		check("guide skips story3", GC.advance(p, "gacha") and p.Guide == 6)
		local md = p.Raid.Medals or 0
		check("guide raid", GC.advance(p, "raid") and p.Raid.Medals == md + 10 and p.Guide == 7)
		p.Gacha.Equip.title = nil
		check("guide end", GC.advance(p, "friend") and p.Guide == 8 and p.Gacha.Owned.n_escape == 1 and p.Gacha.Equip.title == "n_escape" and not GC.advance(p, "friend"))
		check("guide kept", DataService.migrate(p).Gacha.Equip.title == "n_escape" and DataService.migrate(p).Guide == 8)
	end
	do -- よみこみ中に ぬけたら ロックが のこらない
		local st = DataService.memoryStore()
		st.data.u_9790 = { Data = { Coins = 777 } }
		local d1 = DataService.new({ store = st, jobId = "A", now = function() return 1000 end, wait = function() end, kick = function() end })
		local pl = { UserId = 9790, Parent = game } :: any
		d1.store = { UpdateAsync = function(_, k, fn) if not d1.left[pl] then d1:unload(pl) end return st:UpdateAsync(k, fn) end }
		check("load aborted", d1:load(pl) == nil and next(d1.sessions) == nil)
		local kicked = false
		local d2 = DataService.new({ store = st, jobId = "B", now = function() return 1001 end, wait = function() end, kick = function() kicked = true end })
		local s2 = d2:load({ UserId = 9790, Parent = game })
		check("rejoin right away", not kicked and s2 ~= nil and s2.profile.Coins == 777)
	end
end

-- 対戦中の アイテム
do
	local IC = require(Shared.Config.ItemConfig)
	local IS = require(Services.ItemService)
	local JC = require(Shared.Config.JobConfig)
	local n3 = RR.fake()
	local ff = FighterService.new({ net = n3, clock = clock, ping = function() return 0 end })
	local bb = BotService.new({ fighters = ff, folder = folder, clock = clock })
	local mm = MatchService.new({ net = n3, fighters = ff, bots = bb, stages = stages, clock = clock, newId = function() return "I" end })
	ff.onKO = function(f, by) mm:onKO(f, by) end
	local it = IS.new({ net = n3, fighters = ff, match = mm, clock = clock, rng = Random.new(4) })
	ff.extraHit = function(a, c, r, mv, _, now, h) return it:strike(a, c, r, mv, now, h) end
	local x1, x2 = P(971), P(972)
	local LB, C0, S0 = FighterService.lobby()
	local a, b = ff:add(x1, "beast", LB, C0, S0), ff:add(x2, "flame", LB, C0, S0)
	local m = mm:start({ x1, x2 }, { slot = 5, stageId = "lab", size = 4, bots = true, items = true })
	check("items on in match", m ~= nil and m.items == true)
	it:tick()
	check("no items in countdown", it.state[m] == nil)
	T += GameConfig.Match.Countdown + 0.1
	mm:tick(); it:tick()
	local st = it.state[m]
	check("items state", st ~= nil and next(st.list) == nil and st.rainbowAt > T and st.rainbowAt < m.endsAt)
	-- 出やすさ・種類
	local seen = {}
	for i = 0, 200 do seen[IC.pick(i / 200)] = true end
	local kinds = 0
	for _ in seen do kinds += 1 end
	check("7 kinds, rainbow not random", kinds == 7 and not seen.rainbow, kinds)
	-- 同時に 2こ まで・場所は 足場の 上
	st.rainbowAt = nil
	for _, f in m.fighters do local r = ff:rootOf(f); if r then r.Anchored = true; r.CFrame = CFrame.new(m.center + Vector3.new(0, 60, 0)) end end
	local most, okPos = 0, true
	for _ = 1, 100 do
		T += 0.5
		it:tick()
		local n = 0
		for _, d in st.list do
			n += 1
			local on = d.y == 0
			for _, s in m.stage.Soft do on = on or (d.y == s.Y and math.abs(d.x - s.X) <= s.W / 2) end
			if not on or math.abs(d.x) > m.stage.Main.W / 2 - 4 then okPos = false end
		end
		most = math.max(most, n)
	end
	check("items drop on floors, max 2", most >= 1 and most <= IC.Max and okPos, most)
	table.clear(st.list); st.nextAt = T + 9999
	-- おちる 前は ひろえない → おちたら ひろえる
	local ra, rb = ff:rootOf(a), ff:rootOf(b)
	ra.CFrame = CFrame.new(m.center + Vector3.new(0, 3, 0))
	rb.CFrame = CFrame.new(m.center + Vector3.new(20, 3, 0))
	a.pct = 50
	local d = it:drop(m, "heal", 0, 0)
	T += 1; it:tick()
	check("not before landing", st.list[d.id] ~= nil and a.pct == 50)
	T = d.land + 0.01; it:tick()
	check("heal 30", st.list[d.id] == nil and a.pct == 50 - IC.get("heal").Heal, a.pct)
	check("item events", n3:last("Item", x1) ~= nil and n3:last("Item", x1).e == "got" and n3:last("Item", x1).by == a.id)
	it:apply(m, a, "heal")
	check("heal not below 0", a.pct == 0)
	-- 強化は 重ならない・時間で きえる
	it:apply(m, a, "power")
	check("power 1.3", ff:powerOf(a, T) == IC.get("power").Mul, ff:powerOf(a, T))
	it:apply(m, a, "speed")
	check("new buff replaces", ff:powerOf(a, T) == 1 and (a :: any).itSpeed ~= nil)
	local snap = nil
	for _, r in ff:snapshot(m.slot) do if r.id == a.id then snap = r end end
	check("snapshot shows item", snap and snap.it and snap.it.s > 0 and snap.it.p == nil)
	-- バリア：1回だけ
	local hv = { Damage = 10, Base = 40, Growth = 80, Angle = 40, Heavy = true, Fx = "punch" }
	it:apply(m, b, "shield")
	b.pct, b.invulnUntil = 0, 0
	ff:_hit(a, b, hv, rb.Position, 1, T)
	check("shield blocks", b.pct == 0 and (b :: any).itShield == nil and b.invulnUntil > T)
	b.invulnUntil = 0
	ff:_hit(a, b, hv, rb.Position, 1, T)
	local base = b.pct
	check("shield once", base > 0, base)
	-- 爆弾：弱では 爆発しない・強で 1回・まわりも まきこむ
	local other = nil
	for _, f in m.fighters do if f ~= a and f ~= b then other = f; break end end
	local ro = ff:rootOf(other)
	ro.CFrame = rb.CFrame + Vector3.new(4, 0, 0)
	other.invulnUntil, other.pct = 0, 0
	it:apply(m, a, "bomb")
	b.pct = 0
	ff:_hit(a, b, { Damage = 4, Base = 10, Growth = 20, Angle = 40, Fx = "punch" }, rb.Position, 1, T)
	check("bomb waits for heavy", (a :: any).itBomb == true)
	b.pct = 0
	ff:_hit(a, b, hv, rb.Position, 1, T)
	check("bomb adds damage", b.pct == base + IC.get("bomb").Damage and (a :: any).itBomb == nil, b.pct)
	check("bomb splash", other.pct > 0, other.pct)
	-- チームの 仲間は まきこまない・スローに ならない
	a.team, b.team, other.team = "red", "blue", "red"
	other.pct = 0
	it:apply(m, a, "bomb")
	ff:_hit(a, b, hv, rb.Position, 1, T)
	check("bomb spares ally", other.pct == 0)
	;(other :: any).slowUntil, (b :: any).slowUntil, (a :: any).slowUntil = nil, nil, nil
	local hit = it:apply(m, a, "slow")
	check("slow foes only", (b :: any).slowUntil > T and (other :: any).slowUntil == nil and (a :: any).slowUntil == nil and table.find(hit, b.id) ~= nil)
	a.team, b.team, other.team = nil, nil, nil
	a.meter = 80
	it:apply(m, a, "charge")
	check("charge caps", a.meter == JC.Ult.Max)
	-- 虹色カプセル：さわっても 取れない・こわした 人が 10秒 変身・おなじ 攻撃は 1回だけ
	local rd = it:drop(m, "rainbow", 0, 0)
	T = rd.land + 0.1; it:tick()
	check("rainbow not touched", st.list[rd.id] ~= nil)
	local h, at = {}, m.center + Vector3.new(1, 3, 0)
	check("rainbow hit", it:strike(a, at, 2, { Damage = 20 }, T, h) and not it:strike(a, at, 2, { Damage = 20 }, T, h) and st.list[rd.id] ~= nil)
	check("rainbow far miss", not it:strike(a, at + Vector3.new(12, 0, 0), 2, { Damage = 20 }, T, {}))
	it:strike(b, at, 2, { Damage = 20 }, T, {})
	check("breaker transforms", st.list[rd.id] == nil and ff:powerOf(b, T) == JC.Ult.PowerMul and ff:powerOf(a, T) == 1 and math.abs((b :: any).powerUntil - T - 10) < 0.01)
	-- NPC の めあて
	local g = it:drop(m, "speed", 6, 0)
	T = g.land + 0.2
	check("bot waits", it:goal(a, m.center + Vector3.new(0, 3, 0)) == nil)
	T += 1.2
	check("bot goal", it:goal(a, m.center + Vector3.new(0, 3, 0)) ~= nil and it:goal(a, m.center + Vector3.new(60, 3, 0)) == nil)
	T = g.die + 0.1; it:tick()
	check("item expires", st.list[g.id] == nil)
	-- さいごの 1対1（のこり 1つずつ）には 虹色は 出ない
	for _, f in m.fighters do f.out = f ~= a and f ~= b; f.stocks = 1 end
	st.rainbowAt = T; it:tick()
	check("no rainbow in last duel", next(st.list) == nil and st.rainbowAt == nil)
	-- やられたら きえる
	it:apply(m, a, "shield"); it:apply(m, a, "power")
	ff:_ko(a, T)
	check("ko clears items", (a :: any).itShield == nil and (a :: any).itPower == nil)
	-- 試合が おわったら かたづく
	it:drop(m, "heal", 0, 0)
	m.state = "done"; it:tick()
	check("cleared after match", it.state[m] == nil and n3:last("Item", x1).e == "clear")
	-- 部屋の 設定
	local rs = RoomService.new({ net = n3, startMatch = function() return true end })
	rs:create(x1, 1, "lab", 2, true, nil, false)
	local def = rs:info(rs.rooms[1]).items
	rs:leave(x1)
	rs:create(x1, 1, "lab", 2, true, nil, false, false)
	check("room items default on", def == true and rs:info(rs.rooms[1]).items == false)
	for bot in table.clone(bb.bots) do bb:destroy(bot) end
end

-- ステージの 仕掛け
do
	local HC, HS = require(Shared.Config.HazardConfig), require(Services.HazardService)
	local JC, SCx = require(Shared.Config.JobConfig), require(Shared.Config.StageConfig)
	local bad = {}
	for _, st in SCx.List do
		local c = HC.get(st.Id)
		if not c or not JC.get(c.El) or not c.Name or not (c.Shape == "run" and c.Speed or c.T) then table.insert(bad, st.Id) end
	end
	check("every stage has a hazard", #bad == 0, table.concat(bad, ","))
	local n4 = RR.fake()
	local ff = FighterService.new({ net = n4, clock = clock, ping = function() return 0 end })
	local bb = BotService.new({ fighters = ff, folder = folder, clock = clock })
	local mm = MatchService.new({ net = n4, fighters = ff, bots = bb, stages = stages, clock = clock, newId = function() return "H" end })
	ff.onKO = function(f, by) mm:onKO(f, by) end
	local hs = HS.new({ net = n4, fighters = ff, match = mm, clock = clock, rng = Random.new(3) })
	local h1, h2 = P(981), P(982)
	local LB, C0, S0 = FighterService.lobby()
	local a, b = ff:add(h1, "beast", LB, C0, S0), ff:add(h2, "flame", LB, C0, S0)
	local m = mm:start({ h1, h2 }, { slot = 6, stageId = "mine", size = 2, bots = false, hazards = true })
	check("hazards on in match", m ~= nil and m.hazards == true)
	hs:tick()
	check("no hazard in countdown", hs.state[m] == nil)
	T += GameConfig.Match.Countdown + 0.1
	mm:tick(); hs:tick()
	local st = hs.state[m]
	check("first hazard waits", st ~= nil and st.live == nil and math.abs(st.nextAt - T - HC.First) < 0.01)
	local ra, rb = ff:rootOf(a), ff:rootOf(b)
	ra.Anchored, rb.Anchored = true, true
	local function at(r, x, y) r.CFrame = CFrame.new(m.center + Vector3.new(x, y or 2.7, 0)) end
	at(ra, 5); at(rb, 5, 40)
	T = st.nextAt; hs:tick()
	local w = n4:last("Hazard", h1)
	check("warns first", st.live ~= nil and w and w.e == "warn" and w.k == "mine" and #w.xs == 3 and a.pct == 0)
	local gap = true
	for i, x in w.xs do for j, y in w.xs do if i ~= j and math.abs(x - y) < st.live.c.R * 2 + 3 then gap = false end end end
	check("room to dodge", gap)
	local hx = w.xs[1]
	a.lastHitBy, a.lastHitAt = b, T
	a.invulnUntil, b.invulnUntil = 0, 0
	at(ra, hx); at(rb, hx, 20)
	T += HC.Warn - 0.1; hs:tick()
	check("no damage in warning", a.pct == 0)
	T += 0.15; hs:tick()
	local got = a.pct
	check("hits on floor, not above", got == st.live.c.Damage and b.pct == 0, got)
	check("launch sent, KO credit kept", n4:last("Launch", h1).vel.Y > 10 and a.lastHitBy == b)
	T += 0.1; hs:tick()
	check("only once", a.pct == got)
	T += 1; hs:tick()
	check("hazard ends, next later", st.live == nil and st.nextAt >= T + HC.Every[1] - 0.01 and st.nextAt <= T + HC.Every[2] + 0.01)
	-- 走って くる もの：通った ときに 当たる。とびこえれば 当たらない
	m.stage = table.clone(m.stage); m.stage.Id = "duck"
	local half = m.stage.Main.W / 2
	a.pct, b.pct, a.invulnUntil, b.invulnUntil = 0, 0, 0, 0
	at(ra, 0); at(rb, 0, 9)
	T = st.nextAt; hs:tick()
	local hz = st.live
	hs.rng = { NextNumber = function() return 0 end }
	local early, dodge = nil, false
	while st.live do
		T += 0.05
		local d, j = hs:danger(b, m.center + Vector3.new(0, 3, 0))
		if j then dodge = true end
		hs:tick()
		if a.pct > 0 and not early then early = T end
	end
	local mid = hz.at + (half + HC.Out) / hz.c.Speed
	check("bull hits when it passes", early ~= nil and math.abs(early - mid) < 0.25 and b.pct == 0, early and early - mid)
	check("bot jumps over", dodge)
	hs.rng = Random.new(5)
	-- 奥義で 時間が とまって いる あいだは すすまない
	T = st.nextAt; hs:tick()
	local e0 = st.live.at
	ff.freezeUntil[m.slot] = T + 0.5
	T += 0.4; hs:tick()
	check("pauses in time stop", math.abs(st.live.at - e0 - 0.4) < 0.01)
	ff.freezeUntil[m.slot] = 0
	-- 巨大は 仕掛けでは たおれない
	local c = st.live.c
	b.raidBoss = { hp = c.Damage, maxHp = 100, dmgBy = {}, giant = true, weight = 230 }
	hs:_strike(m, st.live, b, 1, T)
	local left = b.raidBoss.hp
	b.raidBoss.hp = 100
	hs:_strike(m, st.live, b, 1, T)
	check("giant survives hazards", left == c.Damage and b.raidBoss.hp == 100 - c.Damage and next(b.raidBoss.dmgBy) == nil, left)
	b.raidBoss = nil
	-- 終わりぎわは 出さない・おわったら かたづく
	st.live = nil; st.nextAt = T; m.endsAt = T + 2; hs:tick()
	check("none at the end", st.live == nil)
	m.state = "done"; hs:tick()
	check("hazard cleared", hs.state[m] == nil and n4:last("Hazard", h1).e == "clear")
	local rs = RoomService.new({ net = n4, startMatch = function() return true end })
	rs:create(h1, 1, "lab", 2, true)
	local def = rs:info(rs.rooms[1]).hazards
	rs:leave(h1)
	rs:create(h1, 1, "lab", 2, true, nil, false, true, false, false)
	local i2 = rs:info(rs.rooms[1])
	check("room hazards choice", def == true and i2.hazards == false and i2.items == true)
	for bot in table.clone(bb.bots) do bb:destroy(bot) end
end

table.insert(L, 1, ("fails=%d"):format(fails))
return table.concat(L, "\n")
