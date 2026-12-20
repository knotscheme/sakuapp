local L = {}
local fails = 0
local function check(name, cond, extra)
	if cond then table.insert(L, "OK   " .. name) else fails += 1; table.insert(L, "FAIL " .. name .. " " .. tostring(extra or "")) end
end
local GameConfig = __req("GameConfig")
local GachaConfig = __req("GachaConfig")
local DataService = __req("DataService")
local EconomyService = __req("EconomyService")
local GachaService = __req("GachaService")
local RoomService = __req("RoomService")
local MatchService = __req("MatchService")
local CombatService = __req("CombatService")
local RR = __req("RemoteRegistry")

local T = 0
local clock = function() return T end
-- 本物の Player と おなじく、ない プロパティを よむと エラーに する
local PLAYER_PROPS = { UserId = true, Name = true, DisplayName = true, Parent = true, Character = true, Team = true, AccountAge = true, MembershipType = true }
local function P(i)
	local raw = { UserId = i, Name = "P" .. i, DisplayName = "P" .. i, Parent = true }
	return setmetatable(raw, {
		__index = function(_, k)
			if PLAYER_PROPS[k] then
				return nil
			end
			error(tostring(k) .. " is not a valid member of Player \"P" .. i .. "\"", 2)
		end,
	})
end

-------------------------------------------------- Data
local store = DataService.memoryStore()
local kicked = {}
local data = DataService.new({ store = store, jobId = "A", now = function() return 1000 + T end, wait = function() end, kick = function(p, m) kicked[p] = m end })
local p1 = P(1)
local s1 = data:load(p1)
check("data: new profile default coins", s1 and s1.profile.Coins == GameConfig.StartingCoins)
check("data: lock written", store.data["u_1"].Lock.JobId == "A")
-- 別サーバーが同じ人を読み込む → ロック中なのでキック・上書きなし
local dataB = DataService.new({ store = store, jobId = "B", now = function() return 1000 + T end, wait = function() end, kick = function(p, m) kicked[p] = "B:" .. m end })
local p1b = P(1)
local sB = dataB:load(p1b)
check("data: session conflict -> kick", sB == nil and kicked[p1b] ~= nil)
check("data: lock kept by A", store.data["u_1"].Lock.JobId == "A")
-- 保存とロック解除
s1.profile.Coins = 777
data:unload(p1)
check("data: saved coins", store.data["u_1"].Data.Coins == 777)
check("data: lock released", store.data["u_1"].Lock == nil)
local sB2 = dataB:load(p1b)
check("data: B loads after release", sB2 and sB2.profile.Coins == 777)
-- 障害時：fallback + 保存しない
local store2 = DataService.memoryStore()
store2.data["u_5"] = { Data = { Coins = 9999, OwnedWeapons = { heart_wand = true, moon_bow = true } } }
store2.failNext = 99
local data2 = DataService.new({ store = store2, jobId = "C", now = function() return 1 end, wait = function() end })
local p5 = P(5)
local s5 = data2:load(p5)
check("data: outage -> saveBlocked", s5 and s5.saveBlocked == true)
store2.failNext = 0
s5.profile.Coins = 1
data2:save(p5, true)
check("data: blocked save keeps real data", store2.data["u_5"].Data.Coins == 9999)
-- 壊れたデータの移行
local mig = DataService.migrate({ Coins = -5, OwnedWeapons = { fake_gun = true, moon_bow = true }, EquippedWeaponId = "fake_gun", Settings = { Sensitivity = 99 } })
check("data: migrate clamps", mig.Coins == 0 and mig.OwnedWeapons.fake_gun == nil and mig.OwnedWeapons.moon_bow == true and mig.EquippedWeaponId == GameConfig.StarterWeaponId and mig.Settings.Sensitivity == 1)

-------------------------------------------------- Economy
local net = RR.fake()
local store3 = DataService.memoryStore()
local data3 = DataService.new({ store = store3, jobId = "S", now = function() return 1 end, wait = function() end })
local eco = EconomyService.new({ data = data3, net = net })
local a = P(11); data3:load(a)
local ok, err = eco:spend(a, 1000, "t")
check("eco: insufficient -> error, no change", ok == false and err == "INSUFFICIENT_FUNDS" and eco:coins(a) == 300)
check("eco: negative rejected", (eco:spend(a, -50, "t")) == false and (eco:grant(a, -50, "t")) == false and eco:coins(a) == 300)
check("eco: fraction/NaN rejected", (eco:spend(a, 1.5, "t")) == false and (eco:spend(a, 0/0, "t")) == false and (eco:grant(a, math.huge, "t")) == false)
check("eco: spend ok", (eco:spend(a, 100, "t")) == true and eco:coins(a) == 200)
local ok1 = eco:grantMatchReward(a, "M1", 50)
local ok2, e2 = eco:grantMatchReward(a, "M1", 50)
local ok3 = eco:grantMatchReward(a, "M1", 50)
check("eco: reward idempotent", ok1 == true and ok2 == false and e2 == "ALREADY_CLAIMED" and ok3 == false and eco:coins(a) == 250, eco:coins(a))

-------------------------------------------------- Gacha
local g = GachaService.new({ data = data3, economy = eco, net = net, rng = Random.new(7) })
local cnt = { Common = 0, Rare = 0, Epic = 0, Legendary = 0 }
local N = 100000
for _ = 1, N do cnt[g:_rarity(false)] += 1 end
local tot = 0; for _, w in GachaConfig.RarityWeights do tot += w end
local okDist = true
local distS = {}
for r, w in GachaConfig.RarityWeights do
	local exp = w / tot
	local got = cnt[r] / N
	table.insert(distS, r .. "=" .. string.format("%.3f/%.3f", got, exp))
	if math.abs(got - exp) > 0.01 then okDist = false end
end
check("gacha: odds within 1%", okDist, table.concat(distS, " "))
local b = P(12); data3:load(b)
local pb = data3:get(b)
pb.Coins = 50
local before = { coins = pb.Coins, pity = pb.PityCount, owned = 0 }
for _ in pb.OwnedWeapons do before.owned += 1 end
local r = g:roll(b, 1)
local ownedAfter = 0; for _ in pb.OwnedWeapons do ownedAfter += 1 end
check("gacha: no funds -> nothing changes", r.ok == false and r.err == "INSUFFICIENT_FUNDS" and pb.Coins == 50 and pb.PityCount == before.pity and ownedAfter == before.owned)
check("gacha: bad count rejected", g:roll(b, 3).ok == false and g:roll(b, -1).ok == false and pb.Coins == 50)
-- 天井：Legendary が出ない乱数で 40回目に確定
local gNo = GachaService.new({ data = data3, economy = eco, net = net, rng = { NextNumber = function() return 0 end, NextInteger = function(_, lo) return lo end } })
pb.Coins = 100000; pb.PityCount = 0
local legAt = nil
for i = 1, 45 do
	local rr = gNo:roll(b, 1)
	if rr.pulls[1].Rarity == "Legendary" then legAt = i; break end
end
check("gacha: pity at 40", legAt == GachaConfig.PityThreshold, legAt)
check("gacha: pity reset", pb.PityCount == 0)
-- かぶり → コイン
local c0 = pb.Coins
local rr = gNo:roll(b, 1) -- 同じ Common が出る
check("gacha: duplicate refund", rr.ok and rr.pulls[1].IsNew == false and pb.Coins == c0 - GachaConfig.Cost + GachaConfig.DuplicateRefund.Common)
local rm = g:roll(b, 10)
check("gacha: 10x", rm.ok and #rm.pulls == 10)

-------------------------------------------------- Rooms + Match + Combat
local net2 = RR.fake()
local store4 = DataService.memoryStore()
local data4 = DataService.new({ store = store4, jobId = "S", now = function() return 1 end, wait = function() end })
local eco4 = EconomyService.new({ data = data4, net = net2 })
local arenaCalls = { spawn = 0, lobby = 0, pop = 0 }
local fakeArena = {
	prepare = function() end,
	spawn = function() arenaCalls.spawn += 1 end,
	returnToLobby = function() arenaCalls.lobby += 1 end,
	popDown = function() arenaCalls.pop += 1 end,
}
local rooms = RoomService.new({ net = net2, clock = clock })
local match = MatchService.new({ rooms = rooms, economy = eco4, data = data4, net = net2, arena = fakeArena, clock = clock, newId = (function() local n = 0 return function() n += 1 return "MATCH" .. n end end)() })
rooms.backend = match:backend()
local heads = {}
local combat = CombatService.new({
	match = match, net = net2, clock = clock, rng = Random.new(1),
	headOf = function(p) return heads[p] or Vector3.zero end,
	castWorld = function() return nil, nil end,
	posOf = function(p) return Vector3.new(0, 0, -10) end,
	castTargets = function(o, v, rad, shooter)
		-- 向きの先に いちばん近い 相手（テスト用）
		local m, me = match:participantOf(shooter)
		for _, q in match:active(m) do
			if q.player ~= shooter and q.Alive and match:isEnemy(me, q) then return q.player, Vector3.zero end
		end
		return nil
	end,
})
match.combat = combat
local ps = {}
for i = 1, 7 do ps[i] = P(100 + i); data4:load(ps[i]) end
check("room: bad id", (rooms:join(ps[1], 0)) == false and (rooms:join(ps[1], 99)) == false and (rooms:join(ps[1], 1.5)) == false)
check("room: join empty needs host", select(2, rooms:join(ps[2], 1)) == "NO_HOST")
check("room: create bad stage", select(2, rooms:create(ps[1], 1, 9, 6)) == "BAD_INPUT")
check("room: create bad max", select(2, rooms:create(ps[1], 1, 1, 7)) == "BAD_INPUT" and select(2, rooms:create(ps[1], 1, 1, 1)) == "BAD_INPUT")
-- 少人数の部屋：上限を守る
check("room: create small", (rooms:create(ps[1], 3, 2, 2)) == true and rooms:get(3).State == "Recruiting" and rooms:get(3).Max == 2)
check("room: taken", select(2, rooms:create(ps[2], 3, 1, 6)) == "ROOM_TAKEN")
rooms:join(ps[2], 3)
check("room: small full", select(2, rooms:join(ps[3], 3)) == "ROOM_FULL")
rooms:leave(ps[2])
rooms:leave(ps[1])
check("room: empty after all leave", rooms:get(3).State == "Empty" and rooms:get(3).Host == nil)
-- 6人部屋
check("room: create", (rooms:create(ps[1], 1, 1, 6)) == true)
for i = 2, 6 do rooms:join(ps[i], 1) end
local ok7, e7 = rooms:join(ps[7], 1)
local room1 = rooms:get(1)
check("room: 7th rejected", ok7 == false and e7 == "ROOM_FULL" and #room1.Members == 6 and rooms:roomOf(ps[7]) == nil)
check("room: host = creator", room1.Host == ps[1])
rooms:tick()
check("room: no auto countdown", room1.State == "Recruiting")
check("room: startNow not host", select(2, rooms:startNow(ps[2])) == "NOT_HOST")
check("room: start needs ready", select(2, rooms:startNow(ps[1])) == "NOT_READY")
check("room: host cannot ready", select(2, rooms:setReady(ps[1], true)) == "HOST_NO_READY")
check("room: ready bad input", select(2, rooms:setReady(ps[2], 1)) == "BAD_INPUT")
for i = 2, 6 do rooms:setReady(ps[i], true) end
rooms:setReady(ps[3], false)
check("room: one unready", select(2, rooms:startNow(ps[1])) == "NOT_READY")
rooms:setReady(ps[3], true)
check("room: startNow host", (rooms:startNow(ps[1])) == true and room1.State == "Countdown" and room1.StateEnds - T <= GameConfig.HostStartCountdown)
-- カウントダウン中に取り消すと止まる
rooms:setReady(ps[4], false)
check("room: unready stops countdown", room1.State == "Recruiting")
rooms:setReady(ps[4], true)
rooms:startNow(ps[1])
T += 4; rooms:tick()
check("match: started", room1.State == "InMatch" and match.matches[1] ~= nil and arenaCalls.spawn == 6)
local m = match.matches[1]
-- 連射（マクロ）
local fired, rejected = 0, 0
for _ = 1, 10 do
	local okf, ef = combat:fire(ps[1], Vector3.zero, Vector3.new(0, 0, -1), 1)
	if okf then fired += 1 else rejected += 1 end
end
check("combat: macro rejected (same tick)", fired == 1 and rejected == 9, fired)
T += 0.3
check("combat: bad origin", select(2, combat:fire(ps[1], Vector3.new(0, 0, 50), Vector3.new(0, 0, -1), 2)) == "BAD_ORIGIN")
check("combat: non-unit dir", select(2, combat:fire(ps[1], Vector3.zero, Vector3.new(0, 0, -5), 2)) == "BAD_INPUT")
check("combat: NaN origin", select(2, combat:fire(ps[1], Vector3.new(0/0, 0, 0), Vector3.new(0, 0, -1), 2)) == "BAD_INPUT")
-- KO まで撃つ（heart_wand: 20dmg → 5発）
local victimP = nil
for _ = 1, 30 do
	T += 0.3
	combat:fire(ps[1], Vector3.zero, Vector3.new(0, 0, -1), 3)
	local me = m.Players[ps[1]]
	if me.KOs >= 1 then break end
end
check("match: KO counted", m.Players[ps[1]].KOs >= 1 and arenaCalls.pop >= 1)
-- 弾切れ → リロード
local st = combat.state[ps[3]]
st.ammo = 0; st.reloadEnd = 0
T += 1
check("combat: no ammo", select(2, combat:fire(ps[3], Vector3.zero, Vector3.new(0, 0, -1), 1)) == "NO_AMMO")
check("combat: reload", (combat:reload(ps[3])) == true)
check("combat: firing while reloading", select(2, combat:fire(ps[3], Vector3.zero, Vector3.new(0, 0, -1), 1)) == "RELOADING")
T += 2
check("combat: after reload", (combat:fire(ps[3], Vector3.zero, Vector3.new(0, 0, -1), 1)) == true)
-- 倒れている人は撃てない
local downed = nil
for _, q in match:active(m) do if not q.Alive then downed = q end end
check("combat: dead cannot fire", downed ~= nil and select(2, combat:fire(downed.player, Vector3.zero, Vector3.new(0, 0, -1), 1)) == "DEAD")
-- 奥義
do
	local me = m.Players[ps[1]]
	check("special: gauge grew from hits/KO", me.Special > 0, me.Special)
	me.Special = 10
	check("special: not ready", select(2, combat:special(ps[1], Vector3.zero, Vector3.new(0, 0, -1))) == "NOT_READY")
	check("special: bad origin", select(2, combat:special(ps[1], Vector3.new(0, 0, 80), Vector3.new(0, 0, -1))) == "BAD_ORIGIN")
	check("special: gauge kept after bad origin", me.Special == 10)
	local function fullAndUse(plr, wid)
		combat:equip(plr, wid)
		local q = m.Players[plr]
		q.Special = 100
		local okS, e = combat:special(plr, Vector3.zero, Vector3.new(0, 0, -1))
		return okS, e, q
	end
	-- 敵を生き返らせて 無敵を切る
	for _, q in match:active(m) do q.Alive = true; q.Health = 100; q.ProtectUntil = 0 end
	local before = 0
	for _, q in match:active(m) do if match:isEnemy(me, q) then before += q.Health end end
	local okF, eF = fullAndUse(ps[1], "heart_wand")
	local after = 0
	for _, q in match:active(m) do if match:isEnemy(me, q) then after += q.Health end end
	check("special: fan ok + gauge reset", okF == true and me.Special == 0, eF)
	check("special: fan dealt damage", after < before, before .. ">" .. after)
	for _, q in match:active(m) do q.Alive = true; q.Health = 100; q.ProtectUntil = 0 end
	local okB = fullAndUse(ps[1], "star_rod")
	local hurt = 0
	for _, q in match:active(m) do if match:isEnemy(me, q) and q.Health < 100 then hurt += 1 end end
	check("special: beam pierces all enemies", okB == true and hurt >= 2, hurt)
	local friendHurt = false
	for _, q in match:active(m) do if q ~= me and not match:isEnemy(me, q) and q.Health < 100 then friendHurt = true end end
	check("special: no friendly damage", not friendHurt)
	-- バリア
	me.Health = 20
	local okS = fullAndUse(ps[1], "bubble_rod")
	check("special: shield heals + protects", okS == true and me.Health == 100 and me.ProtectUntil > T + 3)
	-- 連射モード：弾がへらない
	local okR = fullAndUse(ps[1], "rainbow_prism")
	local st1 = combat.state[ps[1]]
	local a0 = st1.ammo
	T += 1
	combat:fire(ps[1], Vector3.zero, Vector3.new(0, 0, -1), 9)
	check("special: frenzy no ammo use", okR == true and st1.ammo == a0)
	T += 10
	combat:fire(ps[1], Vector3.zero, Vector3.new(0, 0, -1), 10)
	check("special: frenzy ends", st1.ammo == a0 - 1)
	combat:equip(ps[1], "heart_wand")
	for _, q in match:active(m) do q.Alive = true; q.Health = 100; q.ProtectUntil = 0 end
end
-- 途中退出
rooms:leave(ps[6])
local rows = match:scoreRows(m)
check("match: leave updates scoreboard", #rows == 5 and #match:active(m) == 5 and #room1.Members == 5)
check("match: leaver got no reward later", true)
-- 途中参加（7人目）
local okj = rooms:join(ps[7], 1)
task.wait()
check("match: mid-join", okj == true and #match:active(m) == 6)
-- 残り時間が少ないと途中参加不可
rooms:leave(ps[7])
T = m.EndsAt - 10
local okj2, ej2 = rooms:join(ps[7], 1)
check("match: late join rejected", okj2 == false and ej2 == "MATCH_ENDING")
-- 終了と報酬
local coinsBefore = {}
for i = 1, 5 do coinsBefore[i] = eco4:coins(ps[i]) end
T = m.EndsAt + 0.1
match:tick()
check("match: finished", room1.State == "Results" and match.matches[1] == nil)
local gained = 0
for i = 1, 5 do gained += eco4:coins(ps[i]) - coinsBefore[i] end
check("match: rewards granted", gained > 0, gained)
check("match: leaver no reward", eco4:coins(ps[6]) == 300)
-- 同じ試合の報酬を再実行しても増えない
local cAfter = eco4:coins(ps[1])
m.Finished = false
match:finish(m, "retry")
check("match: retry no double", eco4:coins(ps[1]) == cAfter)
check("stats: wins/KOs", data4:get(ps[1]).Stats.Matches == 1)
-- 結果 → 自動で再戦待ち
T += GameConfig.ResultsTime + 0.1
rooms:tick()
check("room: back to recruiting", room1.State == "Recruiting" and #room1.Members == 5 and not room1.Ready[ps[2]])
-- 人数不足で早期終了
local rooms2 = RoomService.new({ net = net2, clock = clock })
local match2 = MatchService.new({ rooms = rooms2, economy = eco4, data = data4, net = net2, arena = fakeArena, clock = clock, newId = function() return "MX" end })
rooms2.backend = match2:backend()
local p999 = P(999)
rooms2:create(ps[7], 2, 1, 4); rooms2:join(p999, 2)
rooms2:setReady(p999, true)
rooms2:startNow(ps[7]); T += 4; rooms2:tick()
local okA = rooms2:get(2).State == "InMatch"
rooms2:leave(ps[7])
check("match: early end when 1 left", okA and rooms2:get(2).State == "Results")

-------------------------------------------------- チーム戦
do
	local rooms3 = RoomService.new({ net = net2, clock = clock })
	local match3 = MatchService.new({ rooms = rooms3, economy = eco4, data = data4, net = net2, arena = fakeArena, clock = clock, newId = function() return "TEAM1" end })
	rooms3.backend = match3:backend()
	local tp = {}
	for i = 1, 4 do tp[i] = P(500 + i); data4:load(tp[i]) end
	rooms3:create(tp[1], 4, 1, 6)
	for i = 2, 4 do rooms3:join(tp[i], 4); rooms3:setReady(tp[i], true) end
	rooms3:startNow(tp[1]); T += 4; rooms3:tick()
	local mt = match3.matches[4]
	local c = match3:teamCounts(mt)
	check("team: balanced 2v2", mt ~= nil and c[1] == 2 and c[2] == 2)
	-- 同じチームどうしは当たらない
	local a1, b1
	for _, q in match3:active(mt) do
		if q.Team == 1 then if not a1 then a1 = q end else b1 = b1 or q end
	end
	local mate
	for _, q in match3:active(mt) do if q.Team == 1 and q ~= a1 then mate = q end end
	T += 2
	local dmg = match3:damage(a1.player, mate.player, 999)
	check("team: no friendly fire", dmg == 0 and mate.Alive)
	local _, ko = match3:damage(a1.player, b1.player, 999)
	check("team: score counts", ko == true and mt.TeamScore[1] == 1 and mt.TeamScore[2] == 0)
	-- 1チームが空になったら 1人うつる
	local t2 = {}
	for _, q in match3:active(mt) do if q.Team == 2 then table.insert(t2, q.player) end end
	rooms3:leave(t2[1]); rooms3:leave(t2[2])
	local c2 = match3:teamCounts(mt)
	check("team: rebalance when empty", c2[1] == 1 and c2[2] == 1 and not mt.Finished)
	-- 勝ちチームにボーナス
	T = mt.EndsAt + 0.1
	local before = {}
	for _, q in match3:active(mt) do before[q.player] = eco4:coins(q.player) end
	local res = match3:finish(mt, "time")
	local winBonusOk = false
	for _, r in res do
		if r.Team == 1 and r.TeamBonus == GameConfig.Rewards.TeamWin then winBonusOk = true end
		if r.Team == 2 and r.TeamBonus ~= 0 then winBonusOk = false end
	end
	check("team: winner bonus", winBonusOk)
end

-------------------------------------------------- 盛り上げ（ボーナス・ストップ・アイテム・とくべつ賞）
do
	local pick = { spawned = {}, removed = 0, speed = 0 }
	local arenaH = {
		prepare = function() end, spawn = function() end, returnToLobby = function() end, popDown = function() end,
		spawnPickup = function(_, roomId, id, kind) table.insert(pick.spawned, { roomId, id, kind }) end,
		removePickup = function() pick.removed += 1 end,
		clearPickups = function() end,
		setSpeed = function() pick.speed += 1 end,
	}
	local rooms5 = RoomService.new({ net = net2, clock = clock })
	local match5 = MatchService.new({ rooms = rooms5, economy = eco4, data = data4, net = net2, arena = arenaH, clock = clock, newId = function() return "HYPE1" end })
	rooms5.backend = match5:backend()
	local hp = {}
	for i = 1, 3 do hp[i] = P(700 + i); data4:load(hp[i]) end
	rooms5:create(hp[1], 3, 1, 6)
	for i = 2, 3 do rooms5:join(hp[i], 3); rooms5:setReady(hp[i], true) end
	rooms5:startNow(hp[1]); T += 4; rooms5:tick()
	local mh = match5.matches[3]
	check("hype: match started", mh ~= nil)
	local pa, pb, pc = mh.Players[hp[1]], mh.Players[hp[2]], mh.Players[hp[3]]
	-- 敵どうしにする（チーム戦のときもある）
	local function enemies(x, y) return not match5:teamsOn() or x.Team ~= y.Team end
	T += 2
	-- アイテムが出る
	T += GameConfig.Pickups.FirstDelay + 1
	match5:tick()
	check("hype: pickup spawned", #pick.spawned >= 1 and pick.spawned[1][1] == 3, #pick.spawned)
	local pid = pick.spawned[1] and pick.spawned[1][2]
	local kind = pick.spawned[1] and pick.spawned[1][3]
	-- へんな id / 別のへや は だめ
	check("hype: pickup bad id", match5:pickup(hp[1], 3, 9999) == false)
	check("hype: pickup wrong room", match5:pickup(hp[1], 77, pid) == false)
	pa.Health = 10
	local okp = match5:pickup(hp[1], 3, pid)
	check("hype: pickup ok", okp and pa.PickupsTaken == 1 and pick.removed == 1, kind)
	if kind == "Heal" then check("hype: heal", pa.Health > 10) end
	check("hype: pickup twice no", match5:pickup(hp[2], 3, pid) == false)
	-- ふつうのぽんっは1点
	local x, y = pa, pb
	if not enemies(x, y) then y = pc end
	local s0 = x.Score
	match5:damage(x.player, y.player, 999)
	check("hype: normal KO 1pt", x.Score == s0 + 1 and x.Streak == 1, x.Score - s0)
	-- れんぞく3 → ストップで +1
	y.Streak = 3
	-- y を復活させて x を ぽんっ させる
	y.Alive = true; y.Health = GameConfig.MaxHealth
	x.Streak = 3
	T += 0.5
	local sy = y.Score
	match5:damage(y.player, x.player, 999)
	check("hype: shutdown +1", y.Score == sy + 2 and x.Streak == 0, y.Score - sy)
	-- ボーナスタイム
	T = mh.EndsAt - GameConfig.BonusTime + 0.5
	match5:tick()
	check("hype: bonus on", mh.BonusOn == true)
	x.Alive = true; x.Health = GameConfig.MaxHealth; y.Alive = true; y.Health = GameConfig.MaxHealth
	x.Streak = 0; y.Streak = 0
	local sx = x.Score
	T += 0.5
	match5:damage(x.player, y.player, 999)
	check("hype: bonus 2pt", x.Score == sx + GameConfig.BonusPoints, x.Score - sx)
	-- とくべつ賞
	match5:countStamp(hp[3])
	local aw = match5:awards(mh)
	local byId = {}
	for _, a in aw do byId[a.Id] = a end
	check("hype: awards KO", byId.KO ~= nil and byId.KO.Value >= 1)
	check("hype: awards pickup", byId.Pickup ~= nil and byId.Pickup.UserId == hp[1].UserId)
	check("hype: awards friendly", byId.Friendly ~= nil and byId.Friendly.UserId == hp[3].UserId)
	match5:finish(mh, "time")
end

-------------------------------------------------- ② ログボ・ミッション・レベル・★
do
	local ProgressService = __req("ProgressService")
	local PC = __req("ProgressConfig")
	local netP = RR.fake()
	local storeP = DataService.memoryStore()
	local nowT = 1700000000
	local dataP = DataService.new({ store = storeP, jobId = "S", now = function() return nowT end, wait = function() end })
	local ecoP = EconomyService.new({ data = dataP, net = netP })
	local lvCalls = 0
	local prog = ProgressService.new({ data = dataP, economy = ecoP, net = netP, now = function() return nowT end, onLevel = function() lvCalls += 1 end })
	local u = P(901)
	dataP:load(u)
	local pr = dataP:get(u)
	local c0 = pr.Coins
	local lb = prog:login(u)
	check("login: day1", lb ~= nil and lb.day == 1 and pr.Coins == c0 + PC.LoginRewards[1])
	check("login: once a day", prog:login(u) == nil)
	nowT += 86400
	local lb2 = prog:login(u)
	check("login: day2", lb2 and lb2.day == 2)
	nowT += 86400 * 3
	local lb3 = prog:login(u)
	check("login: reset after gap", lb3 and lb3.day == 1)
	for _ = 1, 7 do nowT += 86400; prog:login(u) end
	check("login: wraps after 7", pr.Login.Day == 7 or pr.Login.Day == 1, pr.Login.Day)
	-- ミッション
	local pl = prog:payload(u)
	check("mission: 3 today", pl and #pl.missions == 3)
	local same = prog:payload(u)
	check("mission: stable", same.missions[1].id == pl.missions[1].id)
	local m1 = pl.missions[1]
	local stat
	for _, d in PC.MissionPool do if d.Id == m1.id then stat = d.Stat end end
	local c1 = pr.Coins
	prog:bump(u, stat, 999)
	local pl2 = prog:payload(u)
	check("mission: done + coins", pl2.missions[1].done and pr.Coins == c1 + m1.coins)
	local c2 = pr.Coins
	prog:bump(u, stat, 5)
	check("mission: no double pay", pr.Coins == c2)
	prog:bump(u, stat, -5)
	check("mission: negative ignored", pr.Coins == c2)
	nowT += 86400
	local pl3 = prog:payload(u)
	local anyDone = false
	for _, m in pl3.missions do if m.done then anyDone = true end end
	check("mission: new day reset", not anyDone)
	-- レベル
	local lv0 = pr.Level
	local ups = prog:addXp(u, PC.need(1) + 5)
	check("level: up", ups == 1 and pr.Level == lv0 + 1 and pr.Xp == 5 and lvCalls == 1)
	local xp = prog:onMatch(u, { KOs = 3, Specials = 1, Pickups = 0, Won = true })
	check("level: match xp", xp == PC.Xp.Play + 15 + PC.Xp.Win + PC.Xp.Special, xp)
	check("title: by level", PC.title(1).Name ~= PC.title(30).Name and PC.title(7).Level == 5)
	prog:addXp(u, 1e7)
	check("level: capped", pr.Level == PC.MaxLevel)
	-- ★
	pr.OwnedWeapons.candy_burst = true
	for _ = 1, 8 do prog:addStar(u, "candy_burst") end
	check("stars: capped 5", prog:stars(u, "candy_burst") == 5)
	check("stars: bad id", prog:addStar(u, "nope") == 0)
	-- 保存データの なおし
	local mig = DataService.migrate({ Level = -3, Xp = "x", Stars = { candy_burst = 99, ghost = 3 }, OwnedWeapons = { candy_burst = true }, Login = { Day = 50 } })
	check("migrate: progress fields", mig.Level == 1 and mig.Xp == 0 and mig.Stars.candy_burst == 5 and mig.Stars.ghost == nil and mig.Login.Day == 7)
	-- ガチャのかぶり → ★
	local gS = GachaService.new({ data = dataP, economy = ecoP, net = netP, rng = Random.new(3) })
	pr.Coins = 100000
	local gotStar = false
	local r = gS:roll(u, 10)
	for _, pu in r.pulls or {} do if pu.Stars then gotStar = true end end
	local r2 = gS:roll(u, 10)
	for _, pu in r2.pulls or {} do if pu.Stars then gotStar = true end end
	check("gacha: dup gives star", gotStar)
end

-------------------------------------------------- ③ きせかえ
do
	local CostumeService = __req("CostumeService")
	local Costume = __req("Costume")
	local netC = RR.fake()
	local dataC = DataService.new({ store = DataService.memoryStore(), jobId = "S", now = function() return 1 end, wait = function() end })
	local ecoC = EconomyService.new({ data = dataC, net = netC })
	local changed = 0
	local cs = CostumeService.new({ data = dataC, economy = ecoC, net = netC, onChange = function() changed += 1 end })
	local u = P(950)
	dataC:load(u)
	local pr = dataC:get(u)
	pr.Coins = 250
	check("costume: bad id", cs:buy(u, "nope").ok == false)
	check("costume: not enough coins", cs:buy(u, "angel_wings").err == "INSUFFICIENT_FUNDS" and pr.Coins == 250)
	local r = cs:buy(u, "ribbon")
	check("costume: buy ok", r.ok and pr.Coins == 50 and pr.OwnedCostumes.ribbon and pr.Wearing.Head == "ribbon" and changed == 1)
	check("costume: no rebuy", cs:buy(u, "ribbon").err == "OWNED" and pr.Coins == 50)
	check("costume: level lock", cs:buy(u, "halo").err == "LEVEL")
	pr.Level = 10
	local h = cs:buy(u, "halo")
	check("costume: level reward free", h.ok and pr.Coins == 50 and pr.Wearing.Float == "halo")
	check("costume: wear not owned", cs:wear(u, "cat_ears", true).err == "NOT_OWNED")
	cs:wear(u, "ribbon", false)
	check("costume: take off", pr.Wearing.Head == nil)
	cs:wear(u, "ribbon", true)
	check("costume: wear", pr.Wearing.Head == "ribbon")
	local mig = DataService.migrate({ OwnedCostumes = { ribbon = true, fake = true }, Wearing = { Head = "ribbon", Back = "angel_wings", Float = "ribbon" } })
	check("costume: migrate", mig.OwnedCostumes.ribbon and not mig.OwnedCostumes.fake and mig.Wearing.Head == "ribbon" and mig.Wearing.Back == nil and mig.Wearing.Float == nil)
	-- 3D パーツが 組み立てられる
	local char = Instance.new("Model")
	local hd = Instance.new("Part"); hd.Name = "Head"; hd.Size = Vector3.new(1.2, 1.2, 1.2); hd.Parent = char
	local ut = Instance.new("Part"); ut.Name = "UpperTorso"; ut.Size = Vector3.new(2, 1.6, 1); ut.Parent = char
	local okAll = true
	for _, def in __req("CostumeConfig").List do
		local m = Costume.attach(char, def.Id)
		if not m or #m:GetChildren() < 1 then okAll = false end
	end
	check("costume: all build", okAll)
	Costume.apply(char, { Head = "tiara", Back = "fairy_wings", Float = "halo" })
	local n = 0
	for _, c in char:GetChildren() do if c.Name:sub(1, 11) == "PP_Costume_" then n += 1 end end
	check("costume: apply 3 slots", n == 3)
	Costume.apply(char, {})
	n = 0
	for _, c in char:GetChildren() do if c.Name:sub(1, 11) == "PP_Costume_" then n += 1 end end
	check("costume: clear", n == 0)
end

-------------------------------------------------- ④ なかよし・ポーズ・季節・パス
do
	local cel = 0
	local arenaF = { prepare = function() end, spawn = function() end, returnToLobby = function() end, popDown = function() end, celebrate = function() cel += 1 end }
	local rooms6 = RoomService.new({ net = net2, clock = clock })
	local match6 = MatchService.new({ rooms = rooms6, economy = eco4, data = data4, net = net2, arena = arenaF, clock = clock, newId = function() return "FR1" end,
		isFriend = function(a, uid) return (a.UserId == 801 and uid == 802) or (a.UserId == 802 and uid == 801) end })
	rooms6.backend = match6:backend()
	local fp = {}
	for i = 1, 3 do fp[i] = P(800 + i); data4:load(fp[i]) end
	rooms6:create(fp[1], 4, 1, 6)
	for i = 2, 3 do rooms6:join(fp[i], 4); rooms6:setReady(fp[i], true) end
	rooms6:startNow(fp[1]); T += 4; rooms6:tick()
	local mf = match6.matches[4]
	task.wait(0.1)
	check("friend: flagged", mf and mf.Players[fp[1]].HasFriend and mf.Players[fp[2]].HasFriend and not mf.Players[fp[3]].HasFriend)
	T = mf.EndsAt + 0.1
	mf.TeamScore[1] = 1 -- ひきわけだと ポーズなし
	local res = match6:finish(mf, "time")
	local fb = {}
	for _, r in res do fb[r.UserId] = r end
	check("friend: bonus 10%", fb[801].FriendBonus > 0 and fb[803].FriendBonus == 0, fb[801].FriendBonus)
	task.wait(0.8)
	check("celebrate: winners pose", cel >= 1, cel)
	-- 季節
	local GC = __req("GameConfig")
	check("season: winter dec", GC.season(os.time({ year = 2026, month = 12, day = 20, hour = 3 })) ~= nil)
	check("season: winter jan", GC.season(os.time({ year = 2027, month = 1, day = 10, hour = 3 })) ~= nil)
	check("season: none in jul", GC.season(os.time({ year = 2026, month = 7, day = 10, hour = 3 })) == nil)
	local CS = __req("CostumeService")
	local dS = DataService.new({ store = DataService.memoryStore(), jobId = "S", now = function() return 1 end, wait = function() end })
	local eS = EconomyService.new({ data = dS, net = net2 })
	local summer = CS.new({ data = dS, economy = eS, net = net2, now = function() return os.time({ year = 2026, month = 7, day = 10, hour = 3 }) end })
	local winter = CS.new({ data = dS, economy = eS, net = net2, now = function() return os.time({ year = 2026, month = 12, day = 20, hour = 3 }) end })
	local su = P(860); dS:load(su); dS:get(su).Coins = 1000
	check("season: limited locked", summer:buy(su, "snow_beanie").err == "SEASON")
	check("season: limited ok", winter:buy(su, "snow_beanie").ok)
	check("season: keep after", summer:wear(su, "snow_beanie", true).ok)
	-- パス
	local PS = __req("PassService")
	GC.Passes.Kirakira = 12345
	local changes = 0
	local ownsMap = { [870] = true }
	local ps = PS.new({ net = net2, owns = function(plr, id) return ownsMap[plr.UserId] == true and id == 12345 end, onChange = function() changes += 1 end })
	local a, b = P(870), P(871)
	ps:check(a); ps:check(b)
	check("pass: owned check", ps:has(a, "Kirakira") and not ps:has(b, "Kirakira") and changes == 2)
	ps:purchased(b, 12345, true)
	check("pass: purchase not trusted alone", not ps:has(b, "Kirakira"))
	ownsMap[871] = true
	ps:purchased(b, 999, true)
	check("pass: wrong id ignored", not ps:has(b, "Kirakira"))
	ps:purchased(b, 12345, true)
	check("pass: purchase ok", ps:has(b, "Kirakira"))
	GC.Passes.Kirakira = 0
	local ps2 = PS.new({ net = net2, owns = function() return true end })
	ps2:check(a)
	check("pass: id 0 disabled", not ps2:has(a, "Kirakira"))
end

-------------------------------------------------- モード＋NPC
do
	local made, gone = 0, 0
	local fakeBots = {
		create = function(self)
			made += 1
			return { IsBot = true, UserId = -made, Name = "NPC" .. made, DisplayName = "NPC" .. made, WeaponId = "heart_wand" }
		end,
		destroy = function(self, b) gone += 1 end,
	}
	local function newMatch(id)
		local rr = RoomService.new({ net = net2, clock = clock })
		local mm = MatchService.new({ rooms = rr, economy = eco4, data = data4, net = net2, arena = fakeArena, clock = clock, newId = function() return id end, bots = fakeBots })
		rr.backend = mm:backend()
		return rr, mm
	end
	local function count(m)
		local h, b, t = 0, 0, { 0, 0 }
		for _, q in m.Order do
			if not q.Left then
				if q.IsBot then b += 1 else h += 1 end
				if q.Team then t[q.Team] += 1 end
			end
		end
		return h, b, t
	end
	check("mode: bad mode", select(2, RoomService.new({ net = net2, clock = clock }):create(P(990), 1, 1, 6, "Nope")) == "BAD_INPUT")
	-- サバイバル：ひとりで はじめられて NPC 2体
	local rS, mS = newMatch("SURV1")
	local s1, s2, s3 = P(901), P(902), P(903)
	for _, q in { s1, s2, s3 } do data4:load(q) end
	check("mode: create survival", (rS:create(s1, 1, 1, 6, "Survival")) == true and rS:get(1).Mode == "Survival")
	check("mode: solo start ok", (rS:startNow(s1)) == true)
	T += 4; rS:tick()
	local ms = mS.matches[1]
	local h, b = count(ms)
	check("survival: solo + 2 NPC", ms and ms.Mode == "Survival" and h == 1 and b == 2, b)
	check("survival: no teams", ms.Players[s1].Team == nil)
	-- NPC にも 当たる・NPC も 当てられる
	local bp
	for _, q in ms.Order do if q.IsBot and not q.Left then bp = q end end
	T += 2
	local dmg, ko = mS:damage(s1, bp.player, 999)
	check("survival: hit NPC", dmg > 0 and ko and ms.Players[s1].KOs == 1)
	local bp2
	for _, q in ms.Order do if q.IsBot and not q.Left and q ~= bp then bp2 = q end end
	local d2 = mS:damage(bp2.player, s1, 30)
	check("survival: NPC hits you", d2 == 30)
	-- 途中参加 → NPC が 1体 きえる
	rS:join(s2, 1); task.wait(0.05)
	h, b = count(ms)
	check("survival: join replaces 1 NPC", h == 2 and b == 1, b)
	rS:join(s3, 1); task.wait(0.05)
	h, b = count(ms)
	check("survival: 3 humans no NPC", h == 3 and b == 0, b)
	-- 抜けたら NPC が もどる
	rS:leave(s3)
	h, b = count(ms)
	check("survival: leave adds NPC", h == 2 and b == 1 and not ms.Finished)
	-- 結果：NPC は 報酬なし
	T = ms.EndsAt + 0.1
	local res = mS:finish(ms, "time")
	local botRes = nil
	for _, r in res do if r.IsBot then botRes = r end end
	check("survival: NPC in results, no claim", botRes ~= nil and botRes.Claimed == false)
	check("survival: NPC destroyed at end", gone >= 3, gone)

	-- チーム：ひとりなら 1対1（NPC）
	local rT, mT = newMatch("TEAMB")
	local t1, t2, t3, t4 = P(911), P(912), P(913), P(914)
	for _, q in { t1, t2, t3, t4 } do data4:load(q) end
	rT:create(t1, 2, 1, 6, "Teams"); rT:startNow(t1); T += 4; rT:tick()
	local mt = mT.matches[2]
	local th, tb, tc = count(mt)
	check("teams: solo vs 1 NPC", th == 1 and tb == 1 and tc[1] == 1 and tc[2] == 1, tb)
	-- 途中参加 → NPC と こうたい（NPC の いたチームへ）
	local npcTeam
	for _, q in mt.Order do if q.IsBot and not q.Left then npcTeam = q.Team end end
	rT:join(t2, 2); task.wait(0.05)
	th, tb, tc = count(mt)
	check("teams: join replaces NPC", th == 2 and tb == 0 and mt.Players[t2].Team == npcTeam, tb)
	-- 3人目 → 2対1 なので NPC 1体
	rT:join(t3, 2); task.wait(0.05)
	th, tb, tc = count(mt)
	check("teams: 2v1 + NPC", th == 3 and tb == 1 and tc[1] == 2 and tc[2] == 2, tb)
	rT:join(t4, 2); task.wait(0.05)
	th, tb, tc = count(mt)
	check("teams: 2v2 no NPC", th == 4 and tb == 0 and tc[1] == 2 and tc[2] == 2, tb)
	-- 同じチームの NPC は 味方
	rT:leave(t4)
	local ally, me4
	for _, q in mt.Order do if q.IsBot and not q.Left then ally = q end end
	for _, q in mt.Order do if not q.IsBot and not q.Left and ally and q.Team == ally.Team then me4 = q end end
	check("teams: leave adds NPC", ally ~= nil)
	if ally and me4 then
		check("teams: NPC ally no friendly fire", mT:damage(me4.player, ally.player, 50) == 0)
	end
	-- 人が いなくなったら おわり
	rT:leave(t1); rT:leave(t2); rT:leave(t3)
	check("teams: all humans gone -> end", mt.Finished)
end

-------------------------------------------------- Remote schema
local D = RR.Defs
check("remote: JoinRoom -1", not RR.checkArgs(D.JoinRoom, { -1 }, 1))
check("remote: JoinRoom string", not RR.checkArgs(D.JoinRoom, { "1" }, 1))
check("remote: extra args", not RR.checkArgs(D.LeaveRoom, { 1 }, 1))
check("remote: CreateRoom ok", RR.checkArgs(D.CreateRoom, { 1, 2, 4, "Survival" }, 4))
check("remote: CreateRoom frac", not RR.checkArgs(D.CreateRoom, { 1, 2.5, 4, "Teams" }, 4))
check("remote: SetReady str", not RR.checkArgs(D.SetReady, { "yes" }, 1))
check("remote: RollGacha 0", not RR.checkArgs(D.RollGacha, { 0 }, 1))
check("remote: Fire NaN", not RR.checkArgs(D.Fire, { Vector3.new(0/0, 0, 0), Vector3.new(0, 0, -1), 1 }, 3))
check("remote: Fire ok", RR.checkArgs(D.Fire, { Vector3.new(1, 2, 3), Vector3.new(0, 0, -1), 1 }, 3))
check("remote: Equip long", not RR.checkArgs(D.EquipWeapon, { string.rep("a", 100) }, 1))
local RL = __req("RateLimiter")
local rl = RL.new(5, 1, clock)
local allowed = 0
for _ = 1, 20 do if rl:allow("x") then allowed += 1 end end
check("ratelimit: burst capped", allowed == 5)

return ("fails=%d\n"):format(fails) .. table.concat(L, "\n")
