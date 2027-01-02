--!strict
-- 赤鬼戦の進行。ボスの考えと位置、体力、報酬はサーバーが決める。
-- 当たり・見切りは各自の画面で即座に判定し、ここで時刻と距離を確かめる（遅延で見切りが失敗しないように）
local Players, RS, Http, Run = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("HttpService"), game:GetService("RunService")
local Shared = RS.Shared
local C, Rules, A, Forge, Buff = require(Shared.Config), require(Shared.Rules), require(Shared.Arena), require(Shared.Forge), require(Shared.Buff)
local Maga = require(game:GetService("ReplicatedStorage").Shared.Maga) :: any
local Zeni, Ban, Banzuke = require(game:GetService("ReplicatedStorage").Shared.Zeni) :: any, require(game:GetService("ReplicatedStorage").Shared.Ban) :: any, require(script.Parent.Banzuke)
local Najimi = require(game:GetService("ReplicatedStorage").Shared.Najimi) :: any
local M = C.M
local rng = Random.new()
local clock = function() return workspace:GetServerTimeNow() end

local net = Instance.new("Folder")
net.Name = "Net"
local function remote(n: string): RemoteEvent local r = Instance.new("RemoteEvent"); r.Name = n; r.Parent = net; return r end
local Act, Hit, Struck, Fx = remote("Act"), remote("Hit"), remote("Struck"), remote("Fx")
local State = Instance.new("Folder")
State.Name = "State"
State:SetAttribute("Phase", "loading")
State.Parent = RS
net.Parent = RS

-- 専用サーバー（村の門から開いた物）なら狩り、みんなのサーバーなら村
local hunting = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
State:SetAttribute("Mode", hunting and "hunt" or "village")
local Stage, Otomo = require(Shared.Stage), require(Shared.Otomo) :: any
local World, Travel, Body, Save, Back = require(script.Parent.World), require(script.Parent.Travel), require(script.Parent.Body), require(script.Parent.Save), require(script.Parent.Back)
Save.start()
if hunting then -- 最初に着いた人の行き先で、舞台が決まる
	local p = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
	Stage.use(Stage.of(Travel.data(p).chapter))
	local lv = Travel.data(p).level
	State:SetAttribute("Level", typeof(lv) == "number" and C.level[lv] and lv or 1)
end
State:SetAttribute("Chapter", Stage.n)
local snap, snapped = nil :: any, not hunting -- 前に全員が落ちた狩りなら、その続き
if hunting then Back.start(); task.spawn(function() snap = Back.load(); snapped = true end) end
World.build(hunting and "hunt" or "village", Stage.n)
Travel.tell = function(p, s) Fx:FireClient(p, "tell", s) end
Travel.watch()
require(script.Parent.Talk)(Act, Fx)
if not hunting then require(script.Parent.Village)(Act, Fx, State, World) return end
local Mobs, Chapter = require(script.Parent.Mobs), require(script.Parent.Chapter)
local Yose, Tasuke = require(Shared.Yose) :: any, require(script.Parent.Tasuke) :: any
local LV = C.level[State:GetAttribute("Level")]
Mobs.level, Chapter.level = LV, LV
if Stage.n == Stage.tou then -- 百灯の塔：階ごとに強さを替え、倒れたら全員で立ち直る
	(Chapter :: any).tou = { level = function(l: any) LV = l; Mobs.level, Chapter.level = l, l end }
end
local motion = {}
for _, n in { "idle", "walk", "sweep", "backhand", "slam", "stomp", "charge", "roar", "stagger", "kneel", "release" } do motion[n] = require(Shared.Motion.oni[n]) end
local blades = { sweep = require(Shared.Motion.oni.sweep_blade), backhand = require(Shared.Motion.oni.backhand_blade), slam = require(Shared.Motion.oni.slam_blade) }

---------------------------------------------------------------- 狩人
type Hunter = { saved: boolean?, breath: number?, poison: number, bind: number, bite: number?, hp: number, jinki: number, musou: number, drinks: number, act: string, actAt: number, used: { [string]: boolean }, lastParry: number, lastDodge: number, safe: number, down: boolean, ready: boolean, reports: { [string]: boolean }, sure: { [string]: number } }
local hunters: { [Player]: Hunter } = {}
local lives, fightId = C.player.lives, 0
local setPhase, bossDamage

local function topOf(p: Player): number return C.player.hp + Forge.of(p).hp end
local function show(p: Player, h: Hunter)
	p:SetAttribute("HP", h.hp)
	p:SetAttribute("Top", topOf(p))
	p:SetAttribute("Jinki", h.jinki)
	p:SetAttribute("Musou", h.musou)
	p:SetAttribute("Drinks", h.drinks)
	p:SetAttribute("Down", h.down)
	p:SetAttribute("Poison", h.poison or 0)
	p:SetAttribute("Bind", h.bind or 0)
end
local function gain(h: Hunter, v: number, p: Player?) if clock() >= h.musou then h.jinki = math.min(C.musou.need, h.jinki + v * (p and Forge.of(p).gain or 1)) end end
local function rootOf(p: Player): BasePart?
	local c = p.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function spawnAt(p: Player)
	local sx, sy = C.entry.x, C.entry.y
	if State:GetAttribute("Phase") == "path" then sx, sy = Chapter.spot() end
	Body(p, CFrame.new(World.at(sx + rng:NextNumber(-0.7, 0.7), sy + rng:NextNumber(-1.5, 0.5), 0) + Vector3.new(0, 2.9 + (Stage.n > 1 and Stage.h(sy) * M + 0.4 or 0), 0)) * CFrame.Angles(0, math.pi, 0), hunters[p].ready)
end
local function refresh(p: Player)
	local h = hunters[p]
	h.poison, h.bind = 0, 0
	p:SetAttribute("Buffs", ""); p:SetAttribute("Fires", 0); p:SetAttribute("Heat", 0)
	h.saved = false
	h.hp, h.jinki, h.drinks, h.down, h.safe, h.reports, h.sure, h.used, h.musou = topOf(p), math.min(C.musou.need, Forge.of(p).start / 100 * C.musou.need), C.player.drinks + Forge.of(p).water, false, 0, {}, {}, {}, 0
	show(p, h)
end
-- 落ちた人：戻った時に、傷と水を引き継ぐ。roster は、この狩りに来た事のある人
local gone: { [number]: { hp: number, drinks: number } }, roster: { [number]: boolean } = {}, {}
local function others(p: Player, s: string) for q in hunters do if q ~= p then Fx:FireClient(q, "tell", s) end end end
local function join(p: Player)
	if hunters[p] then return end
	roster[p.UserId] = true
	hunters[p] = { poison = 0, bind = 0, hp = 100, jinki = 0, musou = 0, drinks = 3, act = "", actAt = 0, used = {}, lv = 0, lastParry = 0, lastDodge = 0, safe = 0, down = false, ready = false, reports = {}, sure = {} }
	Save.load(p)
	refresh(p)
	local was = gone[p.UserId]
	if was then
		gone[p.UserId] = nil
		local h = hunters[p]
		h.hp, h.drinks = math.max(topOf(p) * 0.4, math.min(topOf(p), was.hp)), was.drinks
		show(p, h)
		others(p, "はぐれた仲間が、戻ってきた")
	end
	spawnAt(p)
	if State:GetAttribute("Phase") == "win" then task.delay(3, function() if p.Parent then Travel.home({ p }) end end) end -- 戻った時には、終わっていた
	p:GetAttributeChangedSignal("Loaded"):Connect(function() -- 記録が届いたら、守りの効き目を入れる
		local h = hunters[p]
		if h and p:GetAttribute("Loaded") and not h.down then h.hp = math.min(topOf(p), h.hp + Forge.of(p).hp); h.jinki = math.max(h.jinki, Forge.of(p).start / 100 * C.musou.need); show(p, h) end
	end)
end

---------------------------------------------------------------- ボス
local home = World.at(C.bossHome.x, C.bossHome.y, 0)
local BIG = C.boss.size
local BM = M * BIG -- 金棒の位置は、体の大きさに合わせる
local plan: any = nil
local boss = { hp = 0, max = 1, posture = 0, rage = false, horns = { L = 0, R = 0 }, broken = false, struck = false }
local serial = 0
local function put(p: any)
	serial += 1
	p.id, p.s, p.lock = serial, p.s or 1, p.lock or 0
	p.yaw1, p.k = p.yaw1 or p.yaw0, BIG
	plan = p
	State:SetAttribute("Plan", Http:JSONEncode(p))
end
local function where(): (number, number, number, number) return Rules.pose(plan, clock(), motion[plan.clip], M) end
local function inside(x: number, z: number): (number, number) -- 広場の外へ出さない
	local d, r = math.sqrt(x * x + z * z), (C.radius - 1.5) * M
	if d > r then return x * r / d, z * r / d end
	return x, z
end
local function start(clip: string, extra: any?)
	local x, z, yaw = where()
	x, z = inside(x, z)
	local p = extra or {}
	p.clip, p.t0, p.x, p.z, p.yaw0 = clip, clock(), x, z, yaw
	p.s = (p.s or 1) * (boss.rage and clip ~= "kneel" and clip ~= "stagger" and clip ~= "idle" and C.boss.rageSpeed or 1)
	p.rage = boss.rage
	put(p)
end
local function syncBoss()
	State:SetAttribute("HP", math.max(0, boss.hp))
	State:SetAttribute("MaxHP", boss.max)
	State:SetAttribute("Posture", boss.posture)
	State:SetAttribute("Rage", boss.rage)
	State:SetAttribute("Lives", lives)
end
local function living(): { Player }
	local o = {}
	for p, h in hunters do
		local r = rootOf(p)
		if r and not h.down and r.Position.Z > C.gate * M - 6 then table.insert(o, p) end
	end
	return o
end
local function nearest(): (Player?, number, number, number) -- 相手, 距離(m), 向き
	local x, z = where()
	local best, bd, by = nil, 1e9, 0
	for _, p in living() do
		local q = (rootOf(p) :: BasePart).Position
		local d = math.sqrt((q.X - x) ^ 2 + (q.Z - z) ^ 2) / M
		if d < bd then best, bd, by = p, d, Rules.yawTo(q.X - x, q.Z - z) end
	end
	return best, bd, by, 0
end
local tally: { [Player]: { parry: number, hurt: number, fell: number } } = {} -- 鬼との戦いの跡（結果の画面に出す）
local function mark(p: Player, k: string)
	if State:GetAttribute("Phase") ~= "fight" and not (Stage.n > 1 and Chapter.step == "boss") then return end
	local t: any = tally[p] or { parry = 0, hurt = 0, fell = 0 }
	t[k] += 1
	tally[p] = t
end
Players.PlayerRemoving:Connect(function(p) tally[p] = nil end)
local function hurt(p: Player, dmg: number, kind: string)
	local h = hunters[p]
	if not h or not h.ready or h.down or clock() < h.safe or dmg <= 0 then return end
	h.safe = clock() + C.player.safe
	dmg = math.min(dmg * LV.dmg, topOf(p) * 0.75) -- どれほど難しくても、一撃では倒れない
	if clock() < h.musou then dmg = math.ceil(dmg * C.musou.guard * Forge.of(p).hold) end
	dmg = math.max(1, math.floor(dmg * Forge.of(p).guard + 0.5))
	if dmg >= h.hp and h.hp > 1 and Forge.of(p).last and not h.saved then h.saved = true; h.hp, dmg = 1, 0; h.safe = clock() + 2.4; Fx:FireClient(p, "saved") end -- 了念の文：一度だけ、こらえる
	h.hp = math.max(0, h.hp - dmg)
	if kind ~= "block" then mark(p, "hurt") end
	gain(h, dmg * C.musou.hurt, p)
	if h.hp <= 0 then
		h.down = true
		p:SetAttribute("Buffs", "") -- 倒れると、恵みは消える
		local ph = State:GetAttribute("Phase")
		mark(p, "fell")
		if ph ~= "path" then lives -= 1 end
		syncBoss()
		p:SetAttribute("Clip", "down|" .. clock())
		if Stage.n == Stage.tou then p:SetAttribute("Down", true); (Chapter :: any).fell() end
		local id = fightId
		local sugu = Stage.n == Stage.jo -- 序章：その場で、すぐ起き上がる
		task.delay(sugu and 1.7 or 4.2, function()
			if hunters[p] ~= h or fightId ~= id or Stage.n == Stage.tou then return end -- 塔では、全員で立ち直る
			if State:GetAttribute("Phase") == "path" or lives > 0 and (State:GetAttribute("Phase") == "fight" or State:GetAttribute("Phase") == "intro") then
				local drinks = h.drinks
				refresh(p)
				h.drinks = math.max(1, drinks)
				show(p, h)
				if sugu then h.safe = clock() + 2.5 else spawnAt(p) end
			end
		end)
	end
	show(p, h)
	Fx:FireAllClients("hurt", p, dmg, kind)
end
Chapter.owari = function() if State:GetAttribute("Phase") == "path" then setPhase("win") end end -- 祓いの無い章の、終わり
Chapter.hurt = function(x: number, y: number, dmg: number) -- 仕掛けの傷：その所に立っている人へ
	for p, h in hunters do
		local r = rootOf(p)
		if r and h.ready and (-r.Position.X / M - x) ^ 2 + (r.Position.Z / M - y) ^ 2 < 0.5 then hurt(p, dmg, "hit") end
	end
end

Chapter.karani = function() for p, h in hunters do if h.jinki > 0 then h.jinki = 0; show(p, h) end end end
Chapter.michiru = function(now: boolean?) -- 奥義の気を、一気に満たす。now: 無双の途中でも、切り上げて満たす
	for p, h in hunters do if now then h.musou = 0 end; if clock() >= h.musou and h.jinki < C.musou.need then h.jinki = C.musou.need; show(p, h) end end
end
Chapter.kizu = function() -- 序章：水の飲み方を教えるために、傷を負った所から始める
	for p, h in hunters do if not h.down then h.hp = math.min(h.hp, math.floor(topOf(p) * 0.45)); h.drinks = math.max(h.drinks, 1); show(p, h) end end
end
Chapter.jo = function(only: Player?) -- 序章の終わり。銭は、初めての一度だけ。飛ばした人にも渡す
	for p, h in hunters do
		if only and p ~= only or not h.ready or p:GetAttribute("Going") then continue end
		if not Save.won(p, "jo") then
			Save.win(p, "jo")
			if C.zeni then Save.give(p, { zeni = (C :: any).joZeni }); Fx:FireClient(p, "got", { zeni = (C :: any).joZeni }) end
		end
		task.spawn(Travel.home, { p }, "jo")
	end
end
-- 中断（見切られた・体勢が崩れた・怒り）を待ちながら進む
local interrupt: string? = nil
local function waitClip(untilE: number): boolean
	local id = plan.id
	while interrupt == nil and plan.id == id and Rules.clipTime(plan, clock()) < untilE and State:GetAttribute("Phase") == "fight" do Run.Heartbeat:Wait() end
	return interrupt == nil and State:GetAttribute("Phase") == "fight"
end
local current: any = nil -- いま出している攻撃（plan の番号と設定）
local recent: { [number]: any } = {}
local function attack(name: string): boolean
	local a = C.attacks[name]
	local _, d, yaw = nearest()
	if name == "backhand" then yaw = plan.yaw1 + Rules.wrap(yaw - plan.yaw1) * 0.6 end
	local s = (a.speed or 1) * LV.speed
	local ex: any = { attack = name, yaw1 = yaw, lock = a.lock, s = s }
	if a.v then
		ex.v, ex.delay = a.v * (boss.rage and 1.12 or 1), 0.33
		ex.dur = (a.hits[1].to / (s * (boss.rage and C.boss.rageSpeed or 1))) - 0.33
		ex.dur = math.min(ex.dur, (d + 4.5) / ex.v)
	end
	start(a.clip, ex)
	current = { plan = plan, def = a, t = clock() }
	recent[plan.id] = current
	recent[plan.id - 12] = nil
	-- 狙い直し：振り出す直前に一度だけ、相手の動いた方へ
	if not a.v then
		if not waitClip(a.lock * 0.62) then return false end
		local _, _, y2 = nearest()
		local e = Rules.clipTime(plan, clock())
		local now = Rules.yaw(plan, e)
		local p2 = table.clone(plan)
		-- 進んだ分の基準は向きで変わるので、いまの位置が続くように始点をずらす
		local x0, z0 = where()
		p2.yaw1 = now + math.clamp(Rules.wrap(y2 - now), -0.75, 0.75)
		local u = math.clamp(e / a.lock, 0, 1)
		u = u * u * (3 - 2 * u)
		p2.yaw0 = p2.yaw1 - Rules.wrap(p2.yaw1 - now) / math.max(0.05, 1 - u)
		local rx, rz = Rules.root(motion[p2.clip], e)
		local c, sn = math.cos(p2.yaw1), math.sin(p2.yaw1)
		p2.x, p2.z = x0 - (rx * c + rz * sn) * BM, z0 - (-rx * sn + rz * c) * BM
		plan = p2
		current.plan = p2
		State:SetAttribute("Plan", Http:JSONEncode(p2))
	end
	return true
end

-- 当たりを報告しない相手には、確実に当たっている時だけサーバーが当てる
local function audit()
	local now = clock()
	for id, r in recent do
		local p, a = r.plan, r.def
		local e = Rules.clipTime(p, now)
		for hi, h in a.hits do
			if h.dmg > 0 and e >= h.from and e <= h.to and plan.id == id and not (h.rage and not p.rage) then
				local x, z, yaw = Rules.pose(p, now, motion[p.clip], M)
				for _, q in living() do
					local rt, key = rootOf(q) :: BasePart, id .. ":" .. hi
					local st = hunters[q]
					local hit = false
					if h.kind == "club" then
						local x1, y1, z1, x2, y2, z2 = Rules.blade(blades[p.clip], e, a)
						local cf = CFrame.new(p.x, 0, p.z) * CFrame.Angles(0, p.yaw1, 0)
						local d = Rules.segDist(cf * (Vector3.new(x1, y1, z1) * BM), cf * (Vector3.new(x2, y2, z2) * BM), rt.Position - Vector3.new(0, 1.4, 0), rt.Position + Vector3.new(0, 1.4, 0))
						hit = d < 0.16 * BM
					else
						local cx, cz = x, z
						if h.kind == "circle" then local t = r.tip or Vector3.new(x, 0, z); cx, cz = t.X, t.Z end
						hit = Rules.areaHit(h, e, (rt.Position.X - cx) / M * 1.25, (rt.Position.Z - cz) / M * 1.25, yaw)
					end
					if hit and not st.reports[key] and not st.sure[key] then st.sure[key] = now end
				end
			end
		end
	end
	for p, st in hunters do
		for key, t in st.sure do
			if st.reports[key] then st.sure[key] = nil
			elseif now - t > 0.55 then
				st.sure[key] = nil
				st.reports[key] = true
				local id, hi = string.match(key, "(%d+):(%d+)")
				local r = recent[tonumber(id) :: number]
				if r and math.abs(t - st.lastDodge) > 0.6 and math.abs(t - st.lastParry) > 1.2 then hurt(p, r.def.hits[tonumber(hi) :: number].dmg, "late") end
			end
		end
	end
end

local function nearHouse(p: Player): boolean
	local q = (rootOf(p) :: BasePart).Position
	return (q - World.at(A.house[1], A.house[2], 0)).Magnitude < 6.0 * M
end
local function face(yaw: number, sec: number) -- 大きく向き直る時は、足を運ぶ
	local _, _, cur = where()
	if math.abs(Rules.wrap(yaw - cur)) > 0.45 then start("walk", { yaw1 = yaw, lock = sec, v = 0.2, s = 0.9 }) else start("idle", { yaw1 = yaw, lock = sec }) end
end

local function brain(id: number)
	local last, stare = nil, 0
	while fightId == id and State:GetAttribute("Phase") == "fight" do
		if interrupt then
			local k = interrupt
			interrupt = nil
			current = nil
			if k == "break" then
				boss.posture = 0
				syncBoss()
				Fx:FireAllClients("break")
				start("kneel", { hold = { 1.9, C.boss.kneelHold } })
				waitClip(4.2)
				if interrupt == "break" or interrupt == "parry" then interrupt = nil end
			elseif k == "parry" then
				start("stagger")
				waitClip(1.2)
			elseif k == "rage" then
				boss.rage = true
				syncBoss()
				attack("roar")
				waitClip(C.attacks.roar.stop)
			end
			continue
		end
		local target, d, yaw = nearest()
		if not target then
			if plan.clip ~= "idle" then start("idle") end
			task.wait(0.3)
			continue
		end
		local _, _, cur = where()
		local pick = Rules.choose({ d = d / BIG, rage = boss.rage, nearHouse = nearHouse(target), stare = stare, last = last, roll = rng:NextNumber() })
		if pick == "stare" then
			stare += 0.4 / LV.pace
			if plan.clip ~= "idle" or math.abs(Rules.wrap(yaw - cur)) > 0.3 then face(yaw, 0.7) end
			task.wait(0.4)
		elseif pick == "approach" then
			local v = C.boss.walk * (boss.rage and 1.25 or 1)
			local step = math.min(0.5, math.max(0.15, (d - 2.6 * BIG * 0.85) / v))
			local dy = Rules.wrap(yaw - cur)
			start("walk", { yaw1 = cur + math.clamp(dy, -0.7, 0.7), lock = step * 1.4, v = v, s = v / (motion.walk.speed * BIG) / (boss.rage and C.boss.rageSpeed or 1) })
			waitClip(step * plan.s)
			last = nil
		else
			stare = 0
			last = pick
			if attack(pick) then
				local a = C.attacks[pick]
				local stop = a.stop
				-- 薙ぎ払いは、二段目の返し振りにつながることがある
				if pick == "sweep" and (boss.rage and rng:NextNumber() < 0.6 or boss.hp < boss.max * 0.8 and rng:NextNumber() < 0.35) then
					if waitClip(1.60) and attack("backhand") then waitClip(C.attacks.backhand.stop) end
				elseif pick == "charge" then
					local s = plan
					local ok = true
					while ok and clock() < s.t0 + s.delay + s.dur do
						ok = interrupt == nil and State:GetAttribute("Phase") == "fight"
						local x, z = where()
						local st = World.at(A.stump[1], A.stump[2], 0)
						if ok and clock() > s.t0 + 0.7 and (Vector3.new(x, 0, z) - st).Magnitude < (A.stump[3] + 0.9 * BIG) * M then -- 大きな切り株に突っ込むと、自分で体勢を崩す
							Fx:FireAllClients("crash", Vector3.new(x, 0, z))
							boss.posture = math.min(99, boss.posture + 45)
							syncBoss()
							interrupt = "parry"
							break
						end
						if math.sqrt(x * x + z * z) > (C.radius - 1.6) * M then break end
						Run.Heartbeat:Wait()
					end
					if not interrupt then start("idle"); task.wait(0.55) end
				else
					waitClip(stop)
				end
				if interrupt == nil and State:GetAttribute("Phase") == "fight" and not boss.rage then
					local _, _, y = nearest()
					face(y, 0.6)
					task.wait(rng:NextNumber(0.6, 1.2))
				end
			end
		end
	end
end

local function way(p: Player): any return C.musou.of[Forge.of(p).blade] end
local function might(p: Player, h: any, name: string): any return (clock() < h.musou or name == "ougi") and way(p).dmg or false end
-- 無双の間、太刀が当たるたびに起こる事。飢村は喰い、骨時雨は骨が降る
local function echo(p: Player, h: any, name: string, again: (number) -> ())
	local s = (C.slash :: any)[name]
	if not s or clock() >= h.musou then return end
	local w = way(p)
	if w.heal and not h.down then h.hp = math.min(topOf(p), h.hp + w.heal) end
	if w.rain then task.delay(0.24, function() if hunters[p] == h and not h.down then again(s.dmg * w.rain) end end) end
end
-- お供の猫又：斬り合いの中へ、飛びかかる
local function leap(p: Player, h: any, pos: Vector3, again: (number) -> ())
	local id = p:GetAttribute("Tomo") or ""
	local q = Otomo.of[id] and Otomo.of[id].leap
	if not q or clock() < (h.pounce or 0) then return end
	h.pounce = clock() + q[3]
	Fx:FireAllClients("tomo", p, "leap", nil, pos)
	task.delay(q[4], function() if hunters[p] == h and not h.down then again(q[1] + q[2] * Otomo.bond(id, p:GetAttribute("Gave"))) end end)
end
-- お供の豆狸：傷が深くなると、握り飯を差し出す
local function feed(p: Player, h: any)
	local id = p:GetAttribute("Tomo") or ""
	local q = Otomo.of[id] and Otomo.of[id].heal
	if not q or h.down or h.hp <= 0 or h.hp > topOf(p) * q[1] or clock() < (h.meal or 0) then return end
	h.meal = clock() + q[4]
	Fx:FireAllClients("tomo", p, "heal")
	task.delay(1.3, function()
		if hunters[p] ~= h or h.down then return end
		h.hp = math.min(topOf(p), h.hp + q[2] + q[3] * Otomo.bond(id, p:GetAttribute("Gave")))
		show(p, h)
	end)
end
-- 白流し：避けた直後の、最初の一太刀だけ強い
local function edge(p: Player, h: any, name: string, who: any, pos: Vector3): number
	local base = h.hp < topOf(p) * 0.3 and Forge.of(p).edge or 1 -- 柳の木札：追い詰められるほど、深く
	local g_ = Forge.of(p) :: any
	if Najimi.fits(g_.blade, who == "boss" and "oni" or Mobs.live[who] and Mobs.live[who].kind) then base *= Najimi.dmg end -- 効く刀
	if name ~= "ougi" and rng:NextNumber() < Forge.of(p).crit then base *= 1.5 end -- 会心
	if clock() < (h.bloom or 0) then base *= Forge.of(p).bloom end -- 椿の飾り：見切ったあとの、五秒
	if name ~= "ougi" then base *= Forge.of(p).hand end -- 人の持ち味：一太刀の重さ
	if name == "heavy" then base *= Forge.of(p).deep end
	if who == "boss" and plan.clip == "kneel" or Mobs.live[who] and clock() < (Mobs.live[who].open or 0) then base *= Forge.of(p).split end
	if (Forge.of(p).blade == "nureba" or Forge.of(p).blade == "namidaame") and C.slash[name] then -- 濡羽：同じ相手を斬り続けるほど、深く
		h.pile = h.prey == who and clock() - h.preyAt < 5 and math.min(C.arts.pile[2], h.pile + 1) or 0
		h.prey, h.preyAt = who, clock()
		if h.pile >= 2 then Fx:FireAllClients("pile", p, h.pile, nil, pos) end
		base *= 1 + C.arts.pile[1] * h.pile
	end
	if g_.pile and C.slash[name] then -- 濡羽を宿した刀：同じ相手を斬り続けると、少しずつ深く
		h.pile = h.prey == who and clock() - h.preyAt < 5 and math.min(g_.pile[2], h.pile + 1) or 0
		h.prey, h.preyAt = who, clock()
		base *= 1 + g_.pile[1] * h.pile
	end
	if g_.jusan and C.slash[name] then -- 十三夜を宿した刀：十三太刀目だけ、重い（一振りで幾人斬っても、数は一つ）
		if clock() - (h.tallyAt or 0) > 0.08 then h.tallyAt = clock(); h.tally = (h.tally or 0) % 13 + 1 end
		if h.tally == 13 then base *= g_.jusan end
	end
	if g_.blade == "meigen" and C.slash[name] and name ~= "heavy" then base *= 1 + C.arts.mei[4] * (h.heat or 0) end -- 鳴弦：重なった音の数だけ、深い
	if g_.blade ~= "shiranagashi" and (g_.after or 1) <= 1 or not C.slash[name] or h.act ~= name or h.lastDodge <= (h.spent or 0) or h.actAt - h.lastDodge > 1.1 then return base end
	h.spent = h.lastDodge
	return (g_.blade == "shiranagashi" and 1.5 or 1) * (g_.after or 1) * base
end
-- 夜泣き：太刀ごとに毒が回り、溜まり切ると弾ける
local function venom(p: Player, h: any, name: string, who: any, pos: Vector3, again: (number) -> ())
	if Forge.of(p).blade ~= "yonaki" or not C.slash[name] then return end
	h.venom = h.venom or {}
	local n = (h.venom[who] or 0) + (clock() < h.musou and way(p).venom or 1)
	h.venom[who] = n >= C.arts.venom[1] and 0 or n
	if n < C.arts.venom[1] then return end
	Fx:FireAllClients("burst", p, nil, nil, pos)
	task.delay(0.12, function() if hunters[p] == h then again(C.arts.venom[2]) end end)
end
-- 開発者：打ち込むたびにバグが溜まり、溜め打ち（無双の間は締めの一打も）で、一度に落ちる
local function bug(p: Player, h: any, name: string, who: any, pos: Vector3, again: (number) -> ())
	local s = (C.slash :: any)[name]
	if Forge.of(p).blade ~= "pc" or not s then return end
	h.weave = h.weave or {}
	local on = clock() < h.musou
	local n = h.weave[who] or 0
	if name == "heavy" or on and s.last then
		if n < 1 then return end
		h.weave[who] = 0
		Fx:FireAllClients("bugout", p, n, nil, pos)
		task.delay(0.10, function() if hunters[p] == h then again(C.arts.bug[2] * n) end end)
		return
	end
	n = math.min(C.arts.bug[1], n + (on and way(p).bug or 1))
	h.weave[who] = n
	Fx:FireAllClients("bug", p, n, nil, pos)
end
-- 機織：太刀ごとに糸が掛かり、溜め斬りが当たると、掛かった数だけ一度に締まる。無双の間は、締めの太刀でも締まる
local function weave(p: Player, h: any, name: string, who: any, pos: Vector3, again: (number) -> ())
	local s = (C.slash :: any)[name]
	if Forge.of(p).blade ~= "hataori" or not s then return end
	h.weave = h.weave or {}
	local on = clock() < h.musou
	local n = h.weave[who] or 0
	if name == "heavy" or on and s.last then
		if n < 1 then return end
		h.weave[who] = 0
		Fx:FireAllClients("reel", p, n, nil, pos)
		task.delay(0.16, function() if hunters[p] == h then again(C.arts.weave[2] * n) end end)
		return
	end
	n = math.min(C.arts.weave[1], n + (on and way(p).weave or 1))
	h.weave[who] = n
	Fx:FireAllClients("weave", p, n, nil, pos)
end
-- 九つ火：太刀ごとに狐火が灯り（見切れば三つ）、九つそろうと、斬った相手へ飛ぶ
local function kindle(p: Player, h: any, n: number, pos: Vector3, again: (number) -> ())
	if Forge.of(p).blade ~= "kyubi" then return end
	h.fires = (h.fires or 0) + n * (clock() < h.musou and way(p).fires or 1)
	local full = h.fires >= C.arts.fires[1]
	if full then h.fires = 0 end
	p:SetAttribute("Fires", h.fires)
	if not full then return end
	Fx:FireAllClients("nine", p, nil, nil, pos)
	task.delay(0.48, function() if hunters[p] == h then again(C.arts.fires[2]) end end)
end
-- 初日：当てた太刀ごとに刃が熱を持ち、溜め斬り（無双の間は締めの太刀も）で、前へ光の一線を放つ
local sweep: (Player, string, number, number, number) -> ()
local function dawn(p: Player, h: any, name: string)
	local s = (C.slash :: any)[name]
	local blade = Forge.of(p).blade
	if s and C.shin[blade] then -- 伝説の四振り：斬るたびに力がこもり、溜め斬り（無双の間は締めの太刀も）で、残らず放つ
		local a, on = C.arts.shin, clock() < h.musou
		if name == "heavy" or on and s.last then
			local n = h.heat or 0
			if n < 1 then return end
			h.heat = 0; p:SetAttribute("Heat", 0)
			Fx:FireAllClients("shin", p, n)
			task.delay(a[4], function() if hunters[p] == h then sweep(p, "dawn", a[2] * n, a[3], C.shin[blade]) end end)
		elseif clock() - (h.heatAt or 0) > 0.08 then
			h.heatAt = clock()
			h.heat = math.min(a[1], (h.heat or 0) + (on and way(p).dawn or 1)); p:SetAttribute("Heat", h.heat)
		end
		return
	end
	if s and blade == "jusanya" then -- 十三夜：斬った数を刀が数え、十三に届いた太刀で、月の輪が前へ走る。溜め斬りは三つ進める
		if clock() - (h.heatAt or 0) <= 0.08 then return end -- 一振りで幾人斬っても、数は一つ
		h.heatAt = clock()
		local a = C.arts.jusan
		local n = (h.heat or 0) + (name == "heavy" and a[4] or clock() < h.musou and way(p).dawn or 1)
		h.heat = n >= a[1] and 0 or n; p:SetAttribute("Heat", h.heat)
		if n >= a[1] then
			Fx:FireAllClients("jusan", p)
			task.delay(0.10, function() if hunters[p] == h then sweep(p, "dawn", a[2], a[3], 0.35) end end)
		end
		return
	end
	if s and blade == "meigen" then -- 鳴弦：拍に合った太刀が当たると、音が一つ重なる。溜め斬り（無双の間は締めの太刀も）で、残らず放つ
		local a, on = C.arts.mei, clock() < h.musou
		if name == "heavy" or on and s.last then
			local n = h.heat or 0
			if n < 1 then return end
			h.heat = 0; p:SetAttribute("Heat", 0)
			Fx:FireAllClients("hibiki", p, n)
			task.delay(0.16, function() if hunters[p] == h then sweep(p, "dawn", a[2] * n, a[3], -2) end end)
		elseif (h.mei and h.mei.on or on) and clock() - (h.heatAt or 0) > 0.08 then
			h.heatAt = clock()
			h.heat = math.min(a[1], (h.heat or 0) + (on and way(p).dawn or 1)); p:SetAttribute("Heat", h.heat)
		end
		return
	end
	if not s or blade ~= "hatsuhi" and blade ~= "kaeribi" and blade ~= "yugane" then return end
	local on, a = clock() < h.musou, blade == "kaeribi" and C.arts.meguri or blade == "yugane" and C.arts.geko or C.arts.dawn
	if name == "heavy" or on and s.last then
		local n = h.heat or 0
		if n < 1 then return end
		h.heat = 0; p:SetAttribute("Heat", 0)
		if blade == "kaeribi" then -- 返り灯：灯台の光が一周し、まわりの敵へ残らず当たる
			Fx:FireAllClients("meguri", p, n)
			task.delay(0.30, function() if hunters[p] == h then sweep(p, "dawn", a[2] * n, a[3], -2) end end)
			return
		end
		if blade == "yugane" then -- 夕鐘：下校の鐘が三度鳴り、輪がだんだん遠くまで届く
			Fx:FireAllClients("geko", p, n)
			for i = 1, 3 do task.delay(a[4] + (i - 1) * a[5], function() if hunters[p] == h then sweep(p, "dawn", a[2] * n, a[3] * (0.52 + 0.16 * i), -2) end end) end
			return
		end
		Fx:FireAllClients("dawn", p, n)
		task.delay(0.14, function() if hunters[p] == h then sweep(p, "dawn", a[2] * n, a[3], 0.5) end end)
	elseif clock() - (h.heatAt or 0) > 0.08 then -- 一振りで幾人斬っても、熱は一つ
		h.heatAt = clock()
		h.heat = math.min(a[1], (h.heat or 0) + (on and way(p).dawn or 1)); p:SetAttribute("Heat", h.heat)
	end
end
-- 雲居：三太刀が、猿(1)・虎(2)・蛇(4) を一つずつ溜め、溜め斬り（無双の間は締めの太刀も）で、溜まった物が同時に前へ走る。三つ揃っていれば、斬った相手へ雷が落ちる
local prick: (Player, { Vector3 }, number) -> ()
local function sanju(p: Player, h: any, name: string, pos: Vector3)
	local s, a = (C.slash :: any)[name], C.arts.sanju
	if not s or Forge.of(p).blade ~= "kumoi" then return end
	local go = name == "heavy" or clock() < h.musou and s.last
	if s.step and s.of == "kumoi" then h.heat = bit32.bor(h.heat or 0, 2 ^ (s.step - 1)) end
	local m = h.heat or 0
	if not go then if p:GetAttribute("Heat") ~= m then p:SetAttribute("Heat", m) end return end
	if m < 1 then return end
	h.heat = 0; p:SetAttribute("Heat", 0)
	Fx:FireAllClients("sanju", p, m, nil, pos)
	local n = m % 2 + m // 2 % 2 + m // 4
	task.delay(0.20, function() if hunters[p] == h then sweep(p, "dawn", a[1] * n, a[2], 0.72) end end)
	if n == 3 then task.delay(a[4], function() if hunters[p] == h then prick(p, { pos }, a[3]) end end) end
end
-- 氷華：当てた太刀ごとに、その所へ氷の椿が咲き、少し遅れてひとりでに砕ける。溜め斬り（無双の間は締めの太刀も）で、残らず一度に砕ける
local bud = 0
local BUD: { [string]: any } = { hyoka = C.arts.tsubaki, yuibi = C.arts.tomoru, wadachi = C.arts.wadachi, yatsuka = C.arts.jiware, muen = C.arts.onibi, shirasawari = C.arts.kage, guren = C.arts.yakedo, mukaebi = C.arts.kitsunebi } -- 斬った所に残る物。椿・灯籠・轍・地割れ
local function camellia(p: Player, h: any, name: string, pos: Vector3)
	local blade = Forge.of(p).blade
	local s, a = (C.slash :: any)[name], BUD[blade]
	if not s or not a then return end
	h.hana = h.hana or {}
	local on = clock() < h.musou
	if name == "heavy" or on and s.last then
		local l, ids, at = h.hana, {}, {}
		if #l == 0 then return end
		h.hana = {}
		for i, q in l do ids[i], at[i] = q.id, q.pos end
		if blade ~= "hyoka" then -- 灯籠は、斬った相手へ飛び、灯りの数だけ体力が戻る。車輪は轢き、岩の爪は突き上がる
			for i in at do at[i] = pos end
			Fx:FireAllClients("scatter", p, ids, true, pos)
			task.delay(0.24, function() if hunters[p] == h then prick(p, at, a[4]); if a[6] > 0 and not h.down then h.hp = math.min(topOf(p), h.hp + a[6] * #at); show(p, h) end end end)
			return
		end
		Fx:FireAllClients("scatter", p, ids, true)
		task.delay(0.12, function() if hunters[p] == h then prick(p, at, a[4]) end end)
		return
	end
	for i = 1, on and way(p).tsubaki or 1 do
		if #h.hana >= a[1] then return end
		bud += 1
		local q = { id = bud, pos = pos + Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.7, 1), rng:NextNumber(-1, 1)) * (i == 1 and 0.7 or 1.8) }
		table.insert(h.hana, q)
		Fx:FireAllClients("tsubaki", p, q.id, nil, q.pos)
		task.delay(a[2], function()
			local j = hunters[p] == h and table.find(h.hana, q)
			if not j then return end
			table.remove(h.hana, j)
			if blade ~= "hyoka" then return end -- 灯籠・轍・地割れは、静かに消える
			Fx:FireAllClients("scatter", p, { q.id }, false)
			prick(p, { q.pos }, a[3])
		end)
	end
end
-- 炎の追い打ち（紅蓮の恵み）：斬った所から、少し遅れて炎が噴く。どの刀を差していても効く
local function flare(p: Player, h: any, s: any, pos: Vector3, again: (number) -> ())
	local b = Buff.sum(p)
	if not b or b.fire <= 0 or clock() < (h.flare or 0) then return end
	h.flare = clock() + Buff.fireWait
	Fx:FireAllClients("flare", p, nil, nil, pos)
	task.delay(0.22, function() if hunters[p] == h then again(s.dmg * b.fire) end end)
end
function bossDamage(p: Player, name: string, part: string, pos: Vector3, amount: number?)
	local h = hunters[p]
	local weak = plan.clip == "kneel" or part == "horn"
	local s, g = C.slash[name], Forge.of(p)
	local n = Rules.damage(C, g.atk * edge(p, h, name, "boss", pos) * (amount or name == "heavy" and C.charge.dmg[math.max(1, h.lv)] or s.dmg), might(p, h, name), weak)
	boss.hp -= n
	if s then gain(h, s.jinki, p) end
	echo(p, h, name, function(d) if State:GetAttribute("Phase") == "fight" then local bx, bz = where(); bossDamage(p, "rain", "body", Vector3.new(bx, 2 * M, bz), d) end end)
	venom(p, h, name, "boss", pos, function(d) if State:GetAttribute("Phase") == "fight" then bossDamage(p, "venom", "body", pos, d) end end)
	weave(p, h, name, "boss", pos, function(d) if State:GetAttribute("Phase") == "fight" then bossDamage(p, "reel", "body", pos, d) end end)
	bug(p, h, name, "boss", pos, function(d) if State:GetAttribute("Phase") == "fight" then bossDamage(p, "reel", "body", pos, d) end end)
	if s then kindle(p, h, 1, pos, function(d) if State:GetAttribute("Phase") == "fight" then bossDamage(p, "nine", "body", pos, d) end end) end
	if s then flare(p, h, s, pos, function(d) if State:GetAttribute("Phase") == "fight" then bossDamage(p, "flare", "body", pos, d) end end) end
	if s then dawn(p, h, name); sanju(p, h, name, pos); camellia(p, h, name, pos); leap(p, h, pos, function(d) if State:GetAttribute("Phase") == "fight" then bossDamage(p, "tomo", "body", pos, d) end end) end
	if (name == "venom" or name == "tsubaki" and (amount or 0) > 40 or name == "dawn" or name == "gale" or name == "nine" or name == "reel") and plan.clip ~= "kneel" then boss.posture = math.min(C.boss.posture, boss.posture + 9 * g.post) end
	if s and plan.clip ~= "kneel" then boss.posture = math.min(C.boss.posture, boss.posture + (name == "heavy" and C.charge.posture[math.max(1, h.lv)] or s.posture) * g.post) end
	if part == "horn" and boss.horns.L >= 0 then
		boss.horns.L += n
		if boss.horns.L >= C.boss.hornHp then
			boss.horns.L = -1
			State:SetAttribute("HornBroken", true)
			Fx:FireAllClients("horn", pos)
			boss.posture = C.boss.posture
		end
	end
	show(p, h)
	syncBoss()
	Fx:FireAllClients("cut", p, name, part, pos, n)
	if boss.hp <= 0 then
		setPhase("purge")
	elseif not boss.rage and s and boss.hp < boss.max * C.boss.rageAt and plan.clip ~= "kneel" then
		interrupt = "rage"
		boss.rage = true
	elseif boss.posture >= C.boss.posture and plan.clip ~= "kneel" then
		interrupt = "break"
	end
end

local function spots(): { BasePart }
	local o = {}
	for p, h in hunters do local r = rootOf(p); if r and h.ready and not h.down then table.insert(o, r) end end
	return o
end
local function cast(...: any) Fx:FireAllClients(...) end
Mobs.init(State, spots, cast)
Chapter.init(State, cast, function() -- 切り抜けたら、水を満たして少し癒やす
	for p, h in hunters do if not h.down then h.poison = 0; h.hp, h.drinks = math.min(topOf(p), h.hp + 60), C.player.drinks + Forge.of(p).water; show(p, h) end end
end, World)
local function mend() for p, h in hunters do if not h.down then h.poison = 0; h.hp, h.drinks = math.min(topOf(p), h.hp + 60), C.player.drinks + Forge.of(p).water; show(p, h) end end end
if Stage.n > 1 then require(script.Parent.Quest)(Chapter, State, cast, mend) end
if (Chapter :: any).tou then
	(Chapter :: any).tou.list = function(): { Player } local l = {}; for p, h in hunters do if h.ready then table.insert(l, p) end end; return l end
	;(Chapter :: any).tou.rise = function() for p in hunters do refresh(p); spawnAt(p) end end
	Act.OnServerEvent:Connect(function(p, name, what, v) if name == "tou" and hunters[p] then (Chapter :: any).act(p, what, v) end end)
end
-- 初めて出会う妖怪：まだ見ていない人にだけ短い映像を流し、見終えるか飛ばすまで敵を出さない
local watching: { [Player]: boolean } = {}
local function meet(kind: string, x: number, y: number): boolean
	local any = false
	for p, h in hunters do
		if h.ready and not Save.seen(p, kind) then
			any = true
			watching[p] = true
			Save.see(p, kind)
			Fx:FireClient(p, "movie", kind, x, y)
		end
	end
	if not any then return false end
	for p in hunters do if not watching[p] then Fx:FireClient(p, "tell", "仲間が、初めての妖怪と向き合っている") end end
	local t = 0
	while t < 15 do
		local n = 0
		for p in watching do if hunters[p] then n += 1 end end
		if n == 0 then break end
		t += task.wait(0.1)
	end
	table.clear(watching)
	return true
end
Chapter.meet = meet
-- 手紙・帳面・選ぶ札・言葉を読んでいる人。閉じて一息つくまで、敵は現れない。仲間がいる時だけ、長くても 45 秒で進む
local reading: { [Player]: { on: boolean, at: number } } = {}
function Chapter.quiet(): boolean
	local n = 0
	for _, h in hunters do if h.ready then n += 1 end end
	for p, q in reading do
		local h = hunters[p]
		if not h then reading[p] = nil; continue end
		local sec = clock() - q.at
		if not h.down and (q.on and (n < 2 or sec < 45) or not q.on and sec < 1.2) then return false end
	end
	return true
end
Act.OnServerEvent:Connect(function(p, name, what)
	if not hunters[p] then return end
	if name == "read" and typeof(what) == "boolean" then reading[p] = { on = what == true, at = clock() }
	elseif name == "look" and not (reading[p] and reading[p].on) then reading[p] = { on = false, at = clock() } end -- 調べた知らせが先に届いても、待つ
end)
-- 大きな妖怪の体に乗った・降りた。位置を確かめてから、覚えておく
Act.OnServerEvent:Connect(function(p, name, on, id)
	if name ~= "perch" or not hunters[p] then return end
	local r = rootOf(p)
	local m = typeof(id) == "number" and Mobs.live[id]
	local old = Mobs.perch[p.Name]
	local ok = m and r and m.def.climb and (on == "leg" or on == "back" or on == "head")
	if ok then
		local x, z = Mobs.where(m)
		local y = (r.Position.Y - Stage.y(r.Position.Z)) / M
		ok = Vector3.new(r.Position.X - x, 0, r.Position.Z - z).Magnitude < (m.def.reach or 10) * 1.3 * M and (on == "leg" or y > m.def.climb.back[3][2] * m.def.size * 0.25)
	end
	Mobs.perch[p.Name] = ok and { id = id, on = on, t = clock(), up = old and old.id == id and old.on ~= "leg" and old.up or clock() } or nil
	p:SetAttribute("Perch", ok and on or nil)
end)
Players.PlayerRemoving:Connect(function(p) Mobs.perch[p.Name] = nil end)
Act.OnServerEvent:Connect(function(p, name) if name == "seen" then watching[p] = nil end end)
-- 今日の頼みが進んだら、その人にだけ知らせる
local function task_(p: Player, k: string) local i, v = Save.kill(p, k); if i then Fx:FireClient(p, "irai", i, v) end end
local function count(kind: string) -- 祓った数と、素材
	for p, h in hunters do
		if not h.ready then continue end
		if Stage.n == Stage.tou then -- 塔の褒美は、階ごとに渡す。刀の癒やしだけは、いつもどおり
			local eat = (Forge.of(p).blade == "uemura" and { 8, 40 } or (Forge.of(p) :: any).eat) :: any
			if eat and not h.down then h.hp = math.min(topOf(p), h.hp + eat[C.mobs[kind].big and 2 or 1]); show(p, h) end
			continue
		end
		task_(p, kind)
		local got = table.clone(Forge.drops[kind])
		if kind == "oni" and State:GetAttribute("HornBroken") then got.tsuno += 1 end
		for k, v in got do local n = v * LV.gift; got[k] = math.floor(n) + (rng:NextNumber() < n % 1 and 1 or 0) end -- 難しいほど、実りが多い
		local big = kind == "oni" or C.mobs[kind].big == true
		if Save.lucky(p) then for k, v in got do got[k] = v * Najimi.gift end end -- 今日の刀：素材が二倍
		if C.zeni then got.zeni = Zeni.kill(kind, big, LV.gift) end
		local full = Save.tame(p, big)
		Save.give(p, got)
		Fx:FireClient(p, "got", got)
		if full then Fx:FireClient(p, "najimi", full) end
		if Forge.of(p).blade == "uemura" and not h.down and kind ~= "oni" then h.hp = math.min(topOf(p), h.hp + (C.mobs[kind].big and 40 or 8)); show(p, h) end -- 飢村：祓うたびに満ちる
		local eat = (Forge.of(p) :: any).eat
		if eat and not h.down then h.hp = math.min(topOf(p), h.hp + eat[big and 2 or 1]); show(p, h) end -- 飢村を宿した刀
	end
end
local strike: (Player, string, number, number, Vector3) -> ()
function strike(p: Player, name: string, id: number, dmg: number, pos: Vector3)
	local h, r = hunters[p], rootOf(p)
	local m = Mobs.live[id]
	if not m or not r then return end
	local s = C.slash[name]
	local g = Forge.of(p)
	local n, blocked, dead, where_ = Mobs.damage(id, Rules.damage(C, dmg * g.atk * edge(p, h, name, id, pos) * (s and Mobs.crown(m, p.Name) or 1), might(p, h, name), false), s and r.Position or nil, name == "heavy" or g.blade == "honeshigure" and s ~= nil, (name == "heavy" and C.charge.posture[math.max(1, h.lv)] or s and s.posture or name == "ougi" and 0 or 4) * g.post * 0.55, m.def.fell and (s and Mobs.face(m, pos, nil, p.Name) or not s and Mobs.face(m, r.Position, 5)) or false, name == "ougi")
	if s and not blocked then gain(h, s.jinki * 1.4, p) end
	if name == "heavy" and Chapter.did then Chapter.did("heavy") end
	if not blocked then echo(p, h, name, function(d) if Mobs.live[id] then local x, z = Mobs.where(m); strike(p, "rain", id, d, Vector3.new(x, Stage.y(z) + 1.0 * M, z)) end end) end
	if not blocked and not dead then venom(p, h, name, id, pos, function(d) if Mobs.live[id] then local x, z = Mobs.where(m); strike(p, "venom", id, d, Vector3.new(x, Stage.y(z) + 1.0 * M, z)) end end) end
	if not blocked and not dead then weave(p, h, name, id, pos, function(d) if Mobs.live[id] then local x, z = Mobs.where(m); strike(p, "reel", id, d, Vector3.new(x, Stage.y(z) + 1.0 * M, z)) end end) end
	if not blocked and not dead then bug(p, h, name, id, pos, function(d) if Mobs.live[id] then local x, z = Mobs.where(m); strike(p, "reel", id, d, Vector3.new(x, Stage.y(z) + 1.0 * M, z)) end end) end
	if s and not blocked then kindle(p, h, 1, pos, function(d) local q = Mobs.live[id] and m or r and Mobs.near(r.Position); if q then local x, z = Mobs.where(q); strike(p, "nine", q.uid, d, Vector3.new(x, Stage.y(z) + 1.0 * M, z)) end end) end
	if s and not blocked then flare(p, h, s, pos, function(d) local q = Mobs.live[id] and m; if q then local x, z = Mobs.where(q); strike(p, "flare", q.uid, d, Vector3.new(x, Stage.y(z) + 1.0 * M, z)) end end) end
	if s and not blocked then dawn(p, h, name); sanju(p, h, name, pos); camellia(p, h, name, pos) end
	if s and not blocked and not dead then leap(p, h, pos, function(d) if Mobs.live[id] then local x, z = Mobs.where(m); strike(p, "tomo", id, d, Vector3.new(x, Stage.y(z) + 0.9 * M, z)) end end) end
	if dead then gain(h, m.def.gain, p); count(m.kind) end
	show(p, h)
	Fx:FireAllClients("cut", p, name, blocked and "guard" or where_ or "mob", pos, n)
end

-- 技の当たる所。見上げる体なら、中心ではなく、自分に近い側
local function close(m: any, r: BasePart): Vector3
	local x, z = Mobs.where(m)
	local v = Vector3.new(x - r.Position.X, 0, z - r.Position.Z)
	if m.def.reach and v.Magnitude > 3 * M then local q = r.Position + v.Unit * 3 * M; x, z = q.X, q.Z end
	return Vector3.new(x, Stage.y(z) + 1.0 * M, z)
end
-- 刀の技：辻風は三太刀目のあとに風の刃、約束は溜め切った時に地割れ。前の扇の中の敵へ、まとめて当てる
-- 砕けた椿の傷。同じ相手の近くの花は、一つの傷にまとめる
function prick(p: Player, at: { Vector3 }, dmg: number)
	local ph, far = State:GetAttribute("Phase"), C.arts.tsubaki[5]
	if ph == "path" then
		local hit, order = {}, {}
		for _, q in at do for _, m in Mobs.around(q, far) do if not hit[m] then hit[m] = { 0, q }; table.insert(order, m) end; hit[m][1] += 1 end end
		for _, m in order do if Mobs.live[m.uid] then strike(p, "tsubaki", m.uid, dmg * hit[m][1], hit[m][2]) end end
	elseif ph == "fight" then
		local x, z = where()
		local n = 0
		for _, q in at do if (Vector3.new(x - q.X, 0, z - q.Z)).Magnitude < (far + 1) * M then n += 1 end end
		if n > 0 then bossDamage(p, "tsubaki", "body", at[1], dmg * n) end
	end
end
function sweep(p: Player, name: string, dmg: number, far: number, wide: number)
	local h, r = hunters[p], rootOf(p)
	if not h or h.down or not r then return end
	local look = r.CFrame.LookVector
	local function inside(x: number, z: number, extra: number): boolean
		local v = Vector3.new(x - r.Position.X, 0, z - r.Position.Z)
		return v.Magnitude < 2 or v.Magnitude < (far + extra) * M and v.Unit:Dot(look) > wide
	end
	local ph = State:GetAttribute("Phase")
	if ph == "path" then
		for _, m in Mobs.around(r.Position, far) do local x, z = Mobs.where(m); if inside(x, z, m.def.big and math.max(1, m.def.reach or m.def.body) or 0) then strike(p, name, m.uid, dmg, close(m, r)) end end
	elseif ph == "fight" then
		local x, z = where()
		if inside(x, z, 1) then bossDamage(p, name, "body", Vector3.new(x, 1.6 * M, z), dmg) end
	end
end
-- 山颪：見切ると突風が立ち、受けた相手のほかも、まとめて吹き飛ばす
local function gale(p: Player, main: any)
	local r, g = rootOf(p), C.arts.gale
	if not r then return end
	Fx:FireAllClients("gale", p)
	if State:GetAttribute("Phase") == "fight" then local x, z = where(); bossDamage(p, "gale", "body", Vector3.new(x, 1.6 * M, z), g[1]) return end
	for _, m in Mobs.around(r.Position, g[2]) do
		local x, z = Mobs.where(m)
		strike(p, "gale", m.uid, g[1], Vector3.new(x, Stage.y(z) + 1.0 * M, z))
		if m ~= main and Mobs.live[m.uid] then Mobs.blow(m, r.Position) end
	end
end
-- 水鏡：かわした所に水の影が残り、斬り返す
local function shadow(p: Player, h: any, m: any)
	local r, a = rootOf(p), C.arts.shadow
	if not r or clock() - (h.shadeAt or 0) < 0.7 then return end
	h.shadeAt = clock()
	local function at(): (number, number) if m then return Mobs.where(m) end return where() end
	local x, z = at()
	local from = h.dodgeFrom or r.Position
	if Vector3.new(x - from.X, 0, z - from.Z).Magnitude > 8 * M then return end
	Fx:FireAllClients("shadow", p, from - Vector3.new(0, 2.8, 0), Vector3.new(x, Stage.n > 1 and Stage.y(z) or from.Y - 2.8, z))
	task.delay(a[2], function()
		if hunters[p] ~= h then return end
		local bx, bz = at()
		if m then if Mobs.live[m.uid] then strike(p, "shadow", m.uid, a[1], Vector3.new(bx, Stage.y(bz) + 1.0 * M, bz)) end
		elseif State:GetAttribute("Phase") == "fight" then bossDamage(p, "shadow", "body", Vector3.new(bx, 1.6 * M, bz), a[1]) end
	end)
end
---------------------------------------------------------------- 通信（受け取った物は必ず確かめる）
local CLIPS = { charge = 1, heavy = 1, parry = 1, dodge = 1, draw = 1, sheathe = 1, drink = 1, hurt = 1, ougi = 1 }
local function number(v: any): boolean return typeof(v) == "number" and v == v and math.abs(v) < 1e12 end
Act.OnServerEvent:Connect(function(p, name, t)
	local h = hunters[p]
	if not h or h.down or typeof(name) ~= "string" or not number(t) then return end
	local move = (C.slash :: any)[name]
	if not CLIPS[name] and not (move and move.of == Forge.of(p).blade) then return end -- 手にしている刀の型だけ
	local now = clock()
	t = math.clamp(t, now - 0.4, now + 0.05)
	if name == "parry" then h.lastParry = t elseif name == "dodge" then h.lastDodge = t end -- 斬った直後の受けや避けも、必ず認める
	if name ~= "hurt" and name ~= "parry" and name ~= "dodge" and now - h.actAt < 0.16 then return end
	if name == "ougi" then -- 気をすべて使って奥義。終わると、そのまま無双が続く
		local r = rootOf(p)
		local path = State:GetAttribute("Phase") == "path"
		if not r or not path and State:GetAttribute("Phase") ~= "fight" then return end
		local x, z = where()
		local foe
		if path then
			foe = Mobs.near(r.Position)
			if not foe then return end
			x, z = Mobs.where(foe)
		end
		local far = Vector3.new(r.Position.X - x, 0, r.Position.Z - z).Magnitude
		do
			if h.jinki < C.musou.need or now < h.musou or far > (C.ougi.reach + 1.5 + (foe and foe.def.reach or 0)) * M then return end
			local O = C.ougi.of[Forge.of(p).blade]
			h.jinki, h.musou, h.safe = Forge.of(p).keep * C.musou.need, now + O.free + way(p).sec + Forge.of(p).musou, now + O.free + 0.3
			show(p, h)
			p:SetAttribute("Ougi", now + O.free)
			Fx:FireAllClients("ougi", p)
			if Chapter.did then Chapter.did("ougi") end
			task_(p, "#ougi")
			if path then for _, m in Mobs.around(Vector3.new(x, 0, z), 7) do Mobs.parried(m, true) end elseif plan.clip ~= "kneel" then interrupt = "break" end
			local id = fightId
			local own = Forge.of(p).blade
			task.delay(O.at[#O.at], function() -- 奥義の恵み：止めと同時に、その場の全員へ
				for q, k in hunters do
					if not k.ready or k.down then continue end
					Buff.give(q, own)
					for _, b in Buff.blade[own] or {} do if Buff.of[b].full then k.hp, k.poison = topOf(q), 0 end end
					show(q, k)
				end
				Fx:FireAllClients("buff", p)
			end)
			if O.heal then task.delay(O.at[#O.at], function() if hunters[p] == h and not h.down then h.hp = math.min(topOf(p), h.hp + O.heal); show(p, h) end end) end
			for i, at in O.at do
				task.delay(at, function()
					if hunters[p] ~= h or h.down or fightId ~= id then return end
					if path then
						for _, m in Mobs.around(Vector3.new(x, 0, z), 6.5) do
							local mx, mz = Mobs.where(m)
							strike(p, "ougi", m.uid, i == #O.at and O.last or O.dmg, Vector3.new(mx, Stage.y(mz) + 1.1 * M, mz))
						end
						return
					end
					if State:GetAttribute("Phase") ~= "fight" then return end
					local bx, bz = where()
					bossDamage(p, "ougi", "body", Vector3.new(bx, 2 * M, bz), i == #O.at and O.last or O.dmg)
				end)
			end
		end
	end
	h.lv = name == "heavy" and h.act == "charge" and Rules.level(C, now - h.actAt + 0.1) or 0 -- 溜めの段はサーバーの時計で決める
	h.act, h.actAt = name, now
	h.used = {}
	local blade = Forge.of(p).blade
	local hot = now < h.musou and way(p) or {}
	if blade == "meigen" then -- 前の太刀から数えて、早すぎても遅すぎても、音は止む。受けや避けをはさんだ時は、止まず、重ならない
		local k, a = h.mei, C.arts.mei
		if move and name ~= "heavy" then
			local late = k and now - k.at - k.cancel or 99
			local on = k ~= nil and not k.free and late >= a[5] and late <= a[6]
			if (h.heat or 0) > 0 and not on and now >= h.musou and (not (k and k.free) or late > 4) then h.heat = 0; p:SetAttribute("Heat", 0) end
			h.mei = { at = now, cancel = move.cancel, on = on }
		elseif k then k.free = true end
	end
	if hot.hand and move then -- 背後の妖怪が、続けて打つ。避けや見切りに移っても、もう振り下ろしている
		task.delay(hot.hand[3], function() if hunters[p] == h and not h.down then sweep(p, "hand", hot.hand[1], hot.hand[2], 0.35) end end)
	end
	if blade == "tsujikaze" and move and (move.last or hot.wind) then
		task.delay(move.last and 0.5 or 0.24, function() if hunters[p] == h and h.act == name and h.actAt == now then Fx:FireAllClients("wind", p, move.last and 3 or 1); sweep(p, "wind", move.last and 46 or hot.wind, 5.5, 0.55) end end)
	elseif hot.quake and move and move.last then
		task.delay(0.44, function() if hunters[p] == h and h.actAt == now then Fx:FireAllClients("crack", p); sweep(p, "crack", hot.quake, 8, 0.8) end end)
	elseif hot.gale and move and move.last then
		task.delay(0.46, function() if hunters[p] == h and h.actAt == now then Fx:FireAllClients("gale", p); sweep(p, "gale", hot.gale, 5.5, -2) end end)
	elseif hot.shadow and move and move.last then
		local r = rootOf(p)
		if r then local f = r.CFrame.LookVector; Fx:FireAllClients("shadow", p, r.Position + r.CFrame.RightVector * 6 - Vector3.new(0, 2.8, 0), r.Position + f * 7 - Vector3.new(0, 2.8, 0)) end
		task.delay(C.arts.shadow[2], function() if hunters[p] == h then sweep(p, "shadow", hot.shadow, 5, 0.3) end end)
	elseif blade == "kaminari" and move and move.last then -- 神鳴：締めの太刀のあと、遅れて雷が落ちる（辻風の気）
		task.delay(0.5, function() if hunters[p] == h and h.act == name and h.actAt == now then Fx:FireAllClients("raku", p); sweep(p, "wind", 46, 5.5, 0.55) end end)
	elseif (blade == "yakusoku" or blade == "ieji") and name == "heavy" and h.lv >= 3 then
		task.delay(0.30, function() if hunters[p] == h and h.actAt == now then Fx:FireAllClients("crack", p); sweep(p, "crack", 90, 8, 0.8) end end)
	end
	if name == "parry" then h.lastParry = t elseif name == "dodge" then h.lastDodge = t; local r = rootOf(p); h.dodgeFrom = r and r.Position; if Chapter.did then Chapter.did("dodge") end end
	if name == "drink" then
		if h.drinks <= 0 then return end
		h.drinks -= 1
		show(p, h)
		task.delay(1.0, function()
			if hunters[p] == h and not h.down and h.act == "drink" then
				h.poison = 0
				h.hp = math.min(topOf(p), h.hp + C.player.heal * Forge.of(p).heal)
				show(p, h)
				if Chapter.did then Chapter.did("drink") end
			end
		end)
	end
	p:SetAttribute("Drawn", name ~= "sheathe" and name ~= "drink")
	p:SetAttribute("Clip", name .. "|" .. t)
end)
Hit.OnServerEvent:Connect(function(p, name, part, pos, mob)
	local h, r = hunters[p], rootOf(p)
	if not h or h.down or not r or typeof(name) ~= "string" or not C.slash[name] or typeof(part) ~= "string" or typeof(pos) ~= "Vector3" or pos ~= pos then return end
	local ph = State:GetAttribute("Phase")
	local key = number(mob) and name .. mob or name
	if h.act ~= name or h.used[key] then return end
	local s: any, el = (C.slash :: any)[name], clock() - h.actAt
	local quick = s.speed * Forge.of(p).speed
	if el > (s.to / quick) + 0.6 or el < (s.from - (h.lv > 0 and C.charge.start or 0)) / quick - 0.35 then return end
	if ph == "path" then
		local m = number(mob) and Mobs.live[mob]
		if not m then return end
		local mx, mz = Mobs.where(m)
		if Vector3.new(r.Position.X - mx, 0, r.Position.Z - mz).Magnitude > (5 + (m.def.reach or m.def.body)) * M or (pos - r.Position).Magnitude > (5 + m.def.body) * M then return end
		h.used[key] = true
		if part == "dan" then Mobs.tomeru(m) end -- 段数え：光った段を斬った
		strike(p, name, mob, name == "heavy" and C.charge.dmg[math.max(1, h.lv)] or C.slash[name].dmg, pos)
		return
	end
	local x, z = where()
	if (Vector3.new(r.Position.X - x, 0, r.Position.Z - z)).Magnitude > (4.6 + (BIG - 1) * 2.6 + (name == "heavy" and h.lv > 0 and C.charge.reach[h.lv] or 0)) * M or (pos - r.Position).Magnitude > 4 * M then return end
	h.used[key] = true
	if ph == "fight" then
		if part == "horn" and plan.clip ~= "kneel" and not s.high then part = "body" end
		bossDamage(p, name, part, pos)
	end
end)
Struck.OnServerEvent:Connect(function(p, id, hi, result)
	local h, r = hunters[p], rootOf(p)
	if not h or h.down or not r or not number(id) or not number(hi) then return end
	local rec = recent[id] or Mobs.recent[id]
	local hit = rec and rec.def.hits[hi]
	if not hit then return end
	local key = id .. ":" .. hi
	if h.reports[key] then return end
	local now = clock()
	local e = Rules.clipTime(rec.plan, now)
	if e < hit.from - 0.3 or e > hit.to + 0.9 then return end
	h.reports[key] = true
	if result == "parry" and now - h.lastParry >= 1.7 then task.wait(0.2) end -- 受けの知らせが、結果より後に届く事がある
	if result == "parry" and hit.parry and now - h.lastParry < 1.7 then
		task_(p, "#parry")
		gain(h, C.musou.parry * Forge.of(p).parry, p)
		h.bloom = now + 5
		if rec.mob then
			mark(p, "parry")
			show(p, h)
			Fx:FireAllClients("parry", p)
			Mobs.parried(rec.mob)
			if Chapter.did then Chapter.did("parry") end
			if Forge.of(p).blade == "yamaoroshi" or Forge.of(p).blade == "naraku" then gale(p, rec.mob) end
			do local x, z = Mobs.where(rec.mob); kindle(p, h, C.arts.fires[3], Vector3.new(x, Stage.y(z) + 1.0 * M, z), function(d) local q = Mobs.live[rec.mob.uid]; if q then local u, v = Mobs.where(q); strike(p, "nine", q.uid, d, Vector3.new(u, Stage.y(v) + 1.0 * M, v)) end end) end
			return
		end
		mark(p, "parry")
		boss.posture = math.min(C.boss.posture, boss.posture + C.boss.parryPosture)
		show(p, h)
		syncBoss()
		Fx:FireAllClients("parry", p)
		if plan.id == id and State:GetAttribute("Phase") == "fight" then interrupt = boss.posture >= C.boss.posture and "break" or "parry" end
		if Forge.of(p).blade == "yamaoroshi" or Forge.of(p).blade == "naraku" then gale(p) end
		do local x, z = where(); kindle(p, h, C.arts.fires[3], Vector3.new(x, 1.6 * M, z), function(d) if State:GetAttribute("Phase") == "fight" then local u, v = where(); bossDamage(p, "nine", "body", Vector3.new(u, 1.6 * M, v), d) end end) end
	elseif result == "block" and hit.parry and now - h.lastParry < 1.2 then
		hurt(p, math.floor(hit.dmg * 0.35), "block")
	elseif result == "dodge" and now - h.lastDodge < 1.4 then
		gain(h, C.musou.dodge * Forge.of(p).dodge, p)
		if Forge.of(p).blade == "mizukagami" then shadow(p, h, rec.mob) end
		show(p, h)
	else
		if not h.down and now >= h.safe and now >= h.musou then
			if hit.poison then h.poison = now + hit.poison end
			if hit.bind then h.bind = now + hit.bind * Forge.of(p).free end
			if hit.pull and rec.mob then local x, z = Mobs.where(rec.mob); Fx:FireClient(p, "pull", Vector3.new(x, 0, z)) end
		end
		hurt(p, hit.dmg, hit.kind)
	end
end)

---------------------------------------------------------------- 進行
local purged: { [Player]: boolean } = {}
local fightAt, fightSec, leaving = 0, 0, {} :: { [Player]: boolean }
local fightCs, crowd = 0, #Players:GetPlayers() > 1 -- crowd: この狩りに、二人以上いた事があるか（番付の速さは、一人の時だけ）
Players.PlayerAdded:Connect(function() if #Players:GetPlayers() > 1 then crowd = true end end)
function setPhase(ph: string)
	State:SetAttribute("Phase", ph)
	State:SetAttribute("PhaseAt", clock())
	local id = fightId
	if Stage.n > 1 and ph == "path" then tally = {} end
	if ph == "fight" then tally, fightAt = {}, clock() elseif ph == "purge" then fightSec, fightCs = math.floor(clock() - fightAt), math.floor((clock() - fightAt) * 100) end
	if ph == "wait" or ph == "path" then
		if ph == "path" then Chapter.begin() else Chapter.stop() end
		fightId += 1
		lives, interrupt, current, recent, purged = C.player.lives, nil, nil, {}, {}
		boss.hp, boss.posture, boss.rage, boss.horns.L = C.boss.hp, 0, false, 0
		boss.max = boss.hp
		State:SetAttribute("HornBroken", false)
		plan = { clip = "idle", t0 = clock(), x = home.X, z = home.Z, yaw0 = 0, s = 1 }
		put(plan)
		syncBoss()
		for p in hunters do p:SetAttribute("Again", nil); refresh(p); spawnAt(p) end
	elseif ph == "intro" then -- 引きずる音が止まり、振り向いて吼える
		boss.max = math.floor(Rules.bossHp(C, #Players:GetPlayers()) * LV.hp)
		boss.hp = boss.max
		syncBoss()
		task.spawn(function()
			if meet("oni", C.bossHome.x, C.bossHome.y) then -- 映像の中で吼え終えている
				if fightId == id then setPhase("fight"); brain(id) end
				return
			end
			local _, _, yaw = nearest()
			face(yaw, 1.6)
			task.wait(1.9)
			if fightId ~= id then return end
			start("roar", { yaw1 = plan.yaw1 })
			task.wait(2.9)
			if fightId ~= id then return end
			setPhase("fight")
			brain(id)
		end)
	elseif ph == "purge" then
		start("release", { hold = { 3.3, 25 } })
		task.delay(20, function() if fightId == id and State:GetAttribute("Phase") == "purge" then setPhase("win") end end)
	elseif ph == "win" or ph == "lose" then
		if ph == "win" then
			count(Stage.boss[Stage.n])
			if Stage.n > 1 then
				Chapter.purged()
				fightSec, fightCs = Chapter.fightSec or 0, (Chapter :: any).fightCs or 0
				Fx:FireAllClients("purged", Chapter.at or Vector3.zero)
			else
				local x, z = where()
				Fx:FireAllClients("purged", Vector3.new(x, 0, z))
			end
			for p, h in hunters do
				if not h.ready then continue end
				local had = Save.maga(p)
				for i = 1, State:GetAttribute("Level") do Save.win(p, Stage.key(Stage.n) .. (i > 1 and "_" .. i or "")) end
				if Maga.on and State:GetAttribute("Level") >= 3 and rng:NextNumber() < Maga.rare then Save.give(p, { maga = 1 }) end -- 地獄の主が、まれに落とす
				local n = Save.maga(p) - had
				if n > 0 then Fx:FireClient(p, "got", { maga = n }) end
			end
			local koto = State:GetAttribute("Kotoba") or 0 -- 八章：澪にかけた言葉。はじめに選んだ方を、十二章まで覚えておく
			if Stage.n == 8 and koto > 0 then for p, h in hunters do if h.ready and not Save.won(p, "koto1") and not Save.won(p, "koto2") then Save.win(p, "koto" .. koto) end end end
			local ids = {}
			for id in roster do table.insert(ids, id) end
			Back.clear(ids); Back.keep(nil, true); roster, gone = {}, {} -- 終わった狩りへは、戻らない
			local list = {}
			for p, h in hunters do
				local t: any = tally[p] or { parry = 0, hurt = 0, fell = 0 }
				if h.ready and t.fell == 0 then task_(p, "#clean") end
				if h.ready then table.insert(list, { id = p.UserId, name = p.DisplayName, parry = t.parry, hurt = t.hurt, fell = t.fell, rank = Rules.rank(fightSec, t.parry, t.hurt, t.fell) }) end
			end
			for p, h in hunters do -- 番付
				if not h.ready or not C.zeni then continue end
				Banzuke.post(p, "kills", Save.total(p))
				local id = Ban.id(Stage.n, State:GetAttribute("Level") or 1)
				if crowd or fightCs < 100 or Stage.n == Stage.raid then continue end
				if Save.best(p, id, fightCs) then
					Banzuke.post(p, id, fightCs)
					for _, q in list do if q.id == p.UserId then (q :: any).best = true end end
				end
			end
			Fx:FireAllClients("result", { sec = fightSec, list = list })
			leaving = {}
			State:SetAttribute("Leave", 0)
			State:SetAttribute("LeaveAt", clock() + 150)
			for p in hunters do p:SetAttribute("Again", nil) end
		end
		task.spawn(function()
			if ph == "lose" then
				task.wait(7)
				if fightId == id then setPhase("wait") end
				return
			end
			-- 残る全員が「もう一度」に印を付けたら、その人数で道の始めから。帰る人は、そろい次第、先に帰る
			local since = nil :: number?
			while fightId == id do
				task.wait(0.2)
				if fightId ~= id then return end
				local over, back, again, open = clock() >= (State:GetAttribute("LeaveAt") :: number), {}, 0, 0
				for p, h in hunters do
					if p:GetAttribute("Going") then continue end
					if leaving[p] or over and not p:GetAttribute("Again") then table.insert(back, p) elseif p:GetAttribute("Again") then again += 1 elseif h.ready then open += 1 end
				end
				if #back > 0 then
					since = since or clock()
					if open == 0 or over or clock() - (since :: number) > 5 then
						since = nil
						task.spawn(function()
							if Travel.home(back, Stage.key(Stage.n)) then return end
							for _, p in back do leaving[p] = nil end -- 出発できなかった。選び直せるように
							State:SetAttribute("LeaveAt", clock() + 60)
						end)
					end
				elseif again > 0 and open == 0 then for p in hunters do roster[p.UserId] = true; Back.hold(p.UserId, false) end; setPhase("path") return end
			end
		end)
	end
end
-- 結果を見終えて、帰るか、もう一度か。最初の一人が選んでから、ほかの人を待つのは一分まで
Act.OnServerEvent:Connect(function(p, name)
	if name ~= "leave" and name ~= "again" or State:GetAttribute("Phase") ~= "win" or not hunters[p] or leaving[p] or clock() - (State:GetAttribute("PhaseAt") :: number) < 8 then return end
	if name == "leave" then leaving[p] = true; p:SetAttribute("Again", nil) else p:SetAttribute("Again", not p:GetAttribute("Again") or nil) end
	local n, of = 0, 0
	for q, h in hunters do if h.ready then of += 1; if leaving[q] then n += 1 end end end
	State:SetAttribute("Leave", n)
	State:SetAttribute("LeaveAt", math.min(State:GetAttribute("LeaveAt") :: number, clock() + 60))
end)
-- 祓い：全員が最後の一太刀を振る
Act.OnServerEvent:Connect(function(p, name)
	local far = Stage.n > 1 and State:GetAttribute("Phase") == "path" and Chapter.step == "purge" -- 二章からは、道の続きのまま祓う
	if name ~= "purge" or not far and State:GetAttribute("Phase") ~= "purge" or not hunters[p] or hunters[p].down then return end
	if not far and clock() - (State:GetAttribute("PhaseAt") :: number) < 1.5 then return end
	purged[p] = true
	Fx:FireAllClients("purgeCut", p)
	for q, h in hunters do if h.ready and not h.down and not purged[q] then return end end
	local id = fightId
	task.delay(1.1, function() if fightId == id and (State:GetAttribute("Phase") == "purge" or far and State:GetAttribute("Phase") == "path") then setPhase("win") end end)
end)

-- 絵が届かなかった端末の記録（原因を調べるため、結果だけを残す）
local told: { [Player]: number } = {}
Act.OnServerEvent:Connect(function(p, name, s)
	if name ~= "img" or typeof(s) ~= "string" or #s > 400 or (told[p] or 0) > 8 then return end
	told[p] = (told[p] or 0) + 1
	pcall(function() game:GetService("MemoryStoreService"):GetSortedMap("ImgLog"):SetAsync(os.time() .. "-" .. told[p], "v" .. game.PlaceVersion .. " " .. s, 604800) end)
end)
Players.PlayerRemoving:Connect(function(p) told[p] = nil end)

-- 途中で灯ノ里へ帰る
Act.OnServerEvent:Connect(function(p, name)
	local h = hunters[p]
	if name ~= "home" or not h or not h.ready or p:GetAttribute("Going") then return end
	Travel.home({ p })
end)

-- 名寄せの答え合わせ。何か所合っているかだけを、答えた本人へ返す
local asked: { [Player]: number } = {}
Act.OnServerEvent:Connect(function(p, name, list, miss)
	if name ~= "name" or not hunters[p] or State:GetAttribute("Phase") ~= "path" or clock() - (asked[p] or 0) < 0.8 then return end
	asked[p] = clock()
	local n = Chapter.name(list)
	if n >= 3 then
		if miss == 0 and C.zeni then -- 一度も外さずに寄せた人へ
			local got = { zeni = Stage.n == 8 and Yose.page or Yose.zeni }
			Save.give(p, got)
			Fx:FireClient(p, "got", got)
		end
		Fx:FireAllClients("named", p)
	elseif n >= 0 then Fx:FireClient(p, "count", n) end
end)
Act.OnServerEvent:Connect(function(p, name) if name == "tasuke" and hunters[p] and State:GetAttribute("Phase") == "path" then Tasuke.call(State) end end) -- 綴に頼む
Players.PlayerRemoving:Connect(function(p) asked[p] = nil end)

-- 道端の物：地蔵で休む、道しるべで広場へ（試し遊び用の近道）
Act.OnServerEvent:Connect(function(p, name, what)
	local h, r = hunters[p], rootOf(p)
	if name ~= "look" or not h or not r or h.down or not h.ready or State:GetAttribute("Phase") ~= "path" then return end
	if what == "jizo" and Mobs.count == 0 then
		h.hp, h.drinks, h.poison = topOf(p), C.player.drinks + Forge.of(p).water, 0
		show(p, h)
	elseif typeof(what) == "string" and what ~= "skip" and what ~= "jizo" then
		Chapter.look(what, -r.Position.X / M, r.Position.Z / M)
	elseif what == "skip" and Stage.n == Stage.jo then Chapter.jo(p) -- 序章は、いつでも飛ばせる
	elseif what == "skip" and Chapter.step == "start" and Stage.n == 1 then -- 名寄せは済んだ事にする
		setPhase("wait")
	end
end)

Act.OnServerEvent:Connect(function(p, name)
	local h = hunters[p]
	if name ~= "ready" or not h or h.ready then return end
	h.ready = true
	local r = rootOf(p)
	if r then r.Anchored = false; pcall(function() r:SetNetworkOwner(p) end) end
end)
Players.PlayerAdded:Connect(join)
for _, p in Players:GetPlayers() do task.spawn(join, p) end
Players.PlayerRemoving:Connect(function(p)
	local h = hunters[p]
	hunters[p] = nil; purged[p] = nil
	if h and State:GetAttribute("Phase") ~= "win" then
		if p:GetAttribute("Going") then roster[p.UserId] = nil; Back.clear({ p.UserId }) -- 自分で帰った
		else
			gone[p.UserId] = { hp = h.hp, drinks = h.drinks }
			Back.hold(p.UserId, true)
			others(p, "仲間が一人、霧にはぐれた。戻れば、続きから加われる")
		end
	end
	Save.leave(p)
end)
do local t = 0; while not snapped and t < 4 do t += task.wait(0.1) end end
if snap and snap.step ~= "wait" then Chapter.from = snap end
setPhase(snap and snap.step == "wait" and "wait" or "path")
if hunting then task.spawn(function() -- 進み具合を控える
	while task.wait(1) do
		local ph = State:GetAttribute("Phase")
		if next(hunters) == nil then continue end
		if ph == "path" then local s = Chapter.snap(); if s then Back.keep(s) end
		elseif ph ~= "win" and ph ~= "lose" then Back.keep({ step = "wait" }) end
	end
end) end
if hunting and Stage.n ~= Stage.raid and Stage.n ~= Stage.jo and Stage.n ~= Stage.tou then task.spawn(function() -- 地図：歩いた所を、人ごとに控える
	while task.wait(0.4) do
		for p, h in hunters do
			local r = h.ready and rootOf(p)
			if r then Save.walk(p, Stage.key(Stage.n), Stage.n, -r.Position.X / M, r.Position.Z / M) end
		end
	end
end) end
Run.Heartbeat:Connect(function(dt)
	for p in hunters do -- 万一地面の下へ落ちたら、入口へ戻す
		local r = rootOf(p)
		if (r and r.Position.Y < (Stage.n > 1 and Stage.y(r.Position.Z) or 0) - 15) or (p.Character and not r) then spawnAt(p) end
	end
	local ph = State:GetAttribute("Phase")
	Mobs.tick(dt)
	local hot = ph == "fight" or Mobs.count > 0
	for p, h in hunters do feed(p, h) end
	for p, h in hunters do -- 黒髪の組紐：斬り合いの間、少しずつ戻る
		if hot and not h.down and h.hp > 0 and h.hp < topOf(p) and clock() > (h.breath or 0) then
			local v = Forge.of(p).regen
			h.breath = clock() + 1
			if v > 0 then h.hp = math.min(topOf(p), h.hp + v); show(p, h) end
		end
	end
	for p, h in hunters do -- 毒。斬り結ぶ力は奪うが、とどめは刺さない
		if h.poison > 0 and not h.down then
			if clock() > h.poison then h.poison = 0; show(p, h)
			elseif clock() > (h.bite or 0) then h.bite = clock() + 0.5; h.hp = math.max(1, h.hp - C.foe.poison * LV.dmg * 0.5); show(p, h) end
		end
	end
	if ph == "path" then
		if Stage.n > 1 and Chapter.step == "purge" and clock() - (Chapter.over or clock()) > 25 then setPhase("win") return end
		if Chapter.step ~= "purge" then Chapter.over = nil elseif not Chapter.over then Chapter.over = clock() end
		local l = {}
		for _, r in spots() do table.insert(l, { -r.Position.X / M, r.Position.Z / M }) end
		if #l > 0 and Chapter.tick(l, clock()) then setPhase("wait")
		elseif #l > 0 then Tasuke.tick(Chapter, State, cast, Mobs.count > 0, l, clock(), dt) end
	elseif ph == "wait" then
		for p in hunters do local r = rootOf(p); if r and r.Position.Z > C.gate * M then setPhase("intro") break end end
	elseif ph == "fight" then
		if current and current.plan.id == plan.id and plan.clip == "slam" then
			local e = Rules.clipTime(plan, clock())
			if e > 1.30 and not current.tip then
				local _, _, _, x2, _, z2 = Rules.blade(blades.slam, 1.31, C.attacks.slam)
				current.tip = CFrame.new(plan.x, 0, plan.z) * CFrame.Angles(0, plan.yaw1, 0) * Vector3.new(x2 * BM, 0, z2 * BM)
			end
		end
		audit()
		if plan.clip ~= "kneel" and boss.posture > 0 and boss.posture < C.boss.posture then
			boss.posture = math.max(0, boss.posture - C.boss.postureDecay * dt)
			State:SetAttribute("Posture", boss.posture)
		end
		local any = false
		for _, h in hunters do if h.ready and not h.down then any = true end end
		if lives <= 0 and not any then setPhase("lose") end
		if next(hunters) == nil then setPhase("path") end
	end
end)
