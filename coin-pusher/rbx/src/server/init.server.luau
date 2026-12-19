--!strict
-- 小人になって 巨大コイン落とし！ サーバー
-- ・プレイヤーは 台の上の 小人。押し台は 物理（PrismaticConstraint のサーボ）で 往復する
-- ・コインは 空から タダで 降ってくる。「ドンッ！」の 衝撃波や 体あたりで 手前の ふちへ 押し出す
-- ・回収の 分け方：さいごに 押した人 60% / のこりは その場の みんなで 山分け（各自の コインみがき が かかる）
-- ・お金で コインや 確率は 売らない
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Cfg = require(RS:WaitForChild("Shared"):WaitForChild("Cfg"))
local Machine = require(script:WaitForChild("Machine"))
local Data = require(script:WaitForChild("Data"))

local ev = Instance.new("RemoteEvent")
ev.Name = "CP"
ev.Parent = RS

local B = Machine.build()
local root = B.root
root:SetAttribute("Gauge", 0)
root:SetAttribute("FeverEnd", 0)
root:SetAttribute("Total", 0)
root:SetAttribute("MisN", 1)
root:SetAttribute("MisGoal", 120)
root:SetAttribute("MisProg", 0)
root:SetAttribute("Combo", 0)
local total, misN, misGoal, misProg = 0, 1, 120, 0
local combo, lastGot = 0, 0

local HW = Cfg.W / 2

local function now(): number
	return workspace:GetServerTimeNow()
end

local function own(p: BasePart)
	pcall(function()
		p:SetNetworkOwner(nil)
	end)
end
own(B.pusher)

-- ================= 押し台 =================
task.spawn(function()
	local pr = B.prism
	local out = true
	while true do
		local target = out and Cfg.PUSH_STROKE or 0
		pr.TargetPosition = target
		local t0 = os.clock()
		while math.abs(pr.CurrentPosition - target) > 0.1 and os.clock() - t0 < 10 do
			task.wait()
		end
		out = not out
		task.wait(0.3)
	end
end)

-- ================= プレイヤーの 状態 =================
type St = {
	lastPush: number,
	gOwn: number,
	gShare: number,
	ls: IntValue?,
	rbv: IntValue?,
	lastFall: number,
}
local st: { [Player]: St } = {}

local function sendMe(plr: Player)
	local p = Data.get(plr)
	if not p or not st[plr] then
		return
	end
	ev:FireClient(plr, { t = "me", c = math.floor(p.c), te = math.floor(p.te), rb = p.rb, pw = p.pw, rg = p.rg, sp = p.sp, cv = p.cv })
end

local function applySpeed(plr: Player)
	local p = Data.get(plr)
	local ch = plr.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if p and hum then
		hum.WalkSpeed = Cfg.walkSpeed(p.sp)
		hum.JumpPower = 55
		hum.UseJumpPower = true
	end
end

local function addCoins(plr: Player, n: number, share: boolean)
	local p = Data.get(plr)
	local s = st[plr]
	if not p or not s then
		return
	end
	p.c += n
	p.te += n
	if share then
		s.gShare += n
	else
		s.gOwn += n
	end
end

-- ================= コイン =================
type Rec = { p: BasePart, k: string, v: number, tId: number, tT: number, who: { [number]: boolean } }
local live: { Rec } = {}
local recOf: { [BasePart]: Rec } = {}
local pot = 0 -- みんなで 山分けする分（価値の 倍率を かける前の 数）
local fxQ: { { number } } = {}
local KN = { coin = 1, bar = 2, orb = 3, nugget = 4, chest = 5 }

local function feverOn(): boolean
	return now() < (root:GetAttribute("FeverEnd") :: number? or 0)
end

local startFever: () -> ()

local function addGauge(n: number)
	if feverOn() or n <= 0 then
		return
	end
	local g = (root:GetAttribute("Gauge") :: number? or 0) + n
	if g >= Cfg.GAUGE_MAX then
		root:SetAttribute("Gauge", Cfg.GAUGE_MAX)
		task.defer(startFever)
	else
		root:SetAttribute("Gauge", g)
	end
end

local function playerOf(hit: BasePart): Player?
	local m = hit:FindFirstAncestorOfClass("Model")
	while m do
		local plr = Players:GetPlayerFromCharacter(m)
		if plr then
			return plr
		end
		m = m:FindFirstAncestorOfClass("Model")
	end
	return nil
end

local function mark(r: Rec, plr: Player)
	r.tId = plr.UserId
	r.tT = os.clock()
	r.who[plr.UserId] = true
end

local function collect(i: number, quiet: boolean?)
	local r = live[i]
	table.remove(live, i)
	recOf[r.p] = nil
	local pos = r.p.Position
	r.p:Destroy()
	local v = r.v * (feverOn() and Cfg.FEVER_MUL or 1)
	local o = (r.tId ~= 0 and os.clock() - r.tT < Cfg.TOUCH_KEEP) and Players:GetPlayerByUserId(r.tId) or nil
	if o and st[o] then
		local p = Data.get(o)
		local mine = v * Cfg.OWN_SHARE
		if p then
			addCoins(o, mine * Cfg.value(p.cv, p.rb), false)
		end
		pot += v - mine
	else
		pot += v
	end
	if quiet then
		return
	end
	table.insert(fxQ, { math.floor(pos.X * 10) / 10, KN[r.k] or 1 })
	local k = Cfg.KIND[r.k]
	-- 合計・コンボ・ミッション
	total += 1
	local tn = os.clock()
	combo = (tn - lastGot < 0.9) and combo + 1 or 1
	lastGot = tn
	misProg += 1
	if misProg >= misGoal then
		local done = misN
		misN += 1
		misProg = 0
		misGoal = math.min(500, 120 + 40 * (misN - 1))
		for plr, _ in st do
			local p = Data.get(plr)
			if p then
				addCoins(plr, 40 * Cfg.value(p.cv, p.rb), true)
			end
		end
		ev:FireAllClients({ t = "mission", n = done })
		addGauge(20)
	end
	if r.k == "orb" then
		for plr, _ in st do
			local p = Data.get(plr)
			if p then
				addCoins(plr, (k.everyone or 0) * Cfg.value(p.cv, p.rb), true)
			end
		end
		ev:FireAllClients({ t = "orb", who = o and o.DisplayName or "だれか" })
	elseif r.k == "chest" then
		-- 宝箱：押した人 みんなに 手柄ボーナス
		local names = {}
		for id, _ in r.who do
			local plr = Players:GetPlayerByUserId(id)
			local p = plr and Data.get(plr)
			if plr and p then
				addCoins(plr, 60 * Cfg.value(p.cv, p.rb), false)
				table.insert(names, plr.DisplayName)
			end
		end
		ev:FireAllClients({ t = "chestGot", who = table.concat(names, "・") })
	end
	if k then
		addGauge(k.gauge)
	end
end

local function spawnCoin(kind: string, cf: CFrame, vel: Vector3, value: number): Rec
	while #live >= Cfg.MAX_COINS do
		collect(1, true) -- あふれた分は その場で 回収（なくならない）
	end
	local p = Machine.coin(kind)
	if kind ~= "coin" then
		cf = CFrame.new(cf.Position) * CFrame.Angles(0, math.random() * 6, 0)
	end
	p.CFrame = cf
	p.AssemblyLinearVelocity = vel
	p.Parent = B.coins
	Machine.placeDeco(p)
	own(p)
	local r: Rec = { p = p, k = kind, v = value, tId = 0, tT = 0, who = {} }
	table.insert(live, r)
	recOf[p] = r
	-- 体あたりでも 手柄に なる
	p.Touched:Connect(function(hit)
		local rr = recOf[p]
		if rr and hit:IsA("BasePart") then
			local plr = playerOf(hit)
			if plr then
				mark(rr, plr)
			end
		end
	end)
	return r
end

local function roll(): string
	local r = math.random()
	if r < Cfg.KIND.orb.chance then
		return "orb"
	elseif r < Cfg.KIND.orb.chance + Cfg.KIND.bar.chance then
		return "bar"
	end
	return "coin"
end

-- 空から 降らせる（投入口の 下から）
local function dropOne(kind: string)
	local x = (math.random() * 2 - 1) * (HW - 10)
	local z = Cfg.BACK_WALL + 18 + math.random() * 8
	local y = Cfg.WALL_TOP - 24
	spawnCoin(kind, CFrame.new(x, y, z) * Machine.FLAT * CFrame.Angles(math.random() * 6, 0, 0), Vector3.new(0, -10, 2), Cfg.KIND[kind].mul)
end

-- 最初に 台へ 並べる
do
	for n = 1, Cfg.START_COINS do
		local layer = n // 45
		local x = (math.random() * 2 - 1) * (HW - 8)
		local z = Cfg.PUSH_FRONT_IN + 8 + math.random() * (Cfg.FRONT - Cfg.PUSH_FRONT_IN - 16)
		local y = Cfg.Y0 + 1.4 + layer * 2.6
		if n % 4 == 0 then
			z = Cfg.BACK_WALL + 10 + math.random() * 16
			y = Cfg.Y0 + Cfg.PUSH_H + 1.4
		end
		spawnCoin("coin", CFrame.new(x, y, z) * Machine.FLAT * CFrame.Angles(math.random() * 6, 0, 0), Vector3.zero, 1)
	end
end

-- ================= 大なだれ =================
startFever = function()
	if feverOn() then
		return
	end
	root:SetAttribute("FeverEnd", now() + Cfg.FEVER_TIME)
	ev:FireAllClients({ t = "fever" })
	B.prism.Speed = Cfg.PUSH_SPEED * 1.5
	task.spawn(function()
		task.wait(1.2)
		local n = Cfg.FEVER_RAIN + Cfg.FEVER_NUGGETS
		local every = math.max(1, n // Cfg.FEVER_NUGGETS)
		for i = 1, n do
			local kind = i % every == 0 and "nugget" or "coin"
			local x = (math.random() * 2 - 1) * (HW - 10)
			local z = Cfg.PUSH_FRONT_IN + 6 + math.random() * 36
			spawnCoin(kind, CFrame.new(x, Cfg.Y0 + 70 + math.random() * 10, z) * Machine.FLAT, Vector3.new(0, -30, 0), Cfg.KIND[kind].mul)
			task.wait(3 / n)
		end
		task.wait(Cfg.FEVER_TIME - 4.2)
		B.prism.Speed = Cfg.PUSH_SPEED
		root:SetAttribute("FeverEnd", 0)
		root:SetAttribute("Gauge", 0)
	end)
end

-- ================= ドンッ！ =================
local function push(plr: Player)
	local s = st[plr]
	local p = Data.get(plr)
	local ch = plr.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not s or not p or not hrp then
		return
	end
	local t = os.clock()
	if t - s.lastPush < Cfg.pushCooldown(p.pw) - 0.05 then
		return
	end
	s.lastPush = t
	local look = hrp.CFrame.LookVector
	local dir = Vector3.new(look.X, 0, look.Z)
	if dir.Magnitude < 0.1 then
		return
	end
	dir = dir.Unit
	local R = Cfg.pushRange(p.rg)
	local P = Cfg.pushPower(p.pw)
	local c = hrp.Position + dir * (R * 0.35)
	local hits = 0
	for _, r in live do
		local q = r.p.Position
		local d = Vector3.new(q.X - c.X, 0, q.Z - c.Z)
		local dist = d.Magnitude
		if dist < R and math.abs(q.Y - hrp.Position.Y) < 14 then
			local toward = Vector3.new(q.X - hrp.Position.X, 0, q.Z - hrp.Position.Z)
			if toward.Magnitude < 1 or toward.Unit:Dot(dir) > 0.1 then
				local f = 1 - 0.5 * dist / R
				local k = r.k == "chest" and 0.4 or 1
				r.p.AssemblyLinearVelocity += (dir * P * f + Vector3.new(0, 12 * f, 0)) * k
				mark(r, plr)
				hits += 1
			end
		end
	end
	p.shots += 1
	ev:FireAllClients({ t = "push", u = plr.UserId, x = hrp.Position.X, y = hrp.Position.Y, z = hrp.Position.Z, dx = dir.X, dz = dir.Z, r = R, n = hits })
end

-- ================= 受けとり =================
ev.OnServerEvent:Connect(function(plr: Player, m: any)
	if type(m) ~= "table" or type(m.t) ~= "string" then
		return
	end
	local s = st[plr]
	local p = Data.get(plr)
	if not s or not p then
		return
	end
	if m.t == "push" then
		push(plr)
	elseif m.t == "buy" then
		local k = m.k
		if type(k) ~= "string" or not Cfg.UP[k] then
			return
		end
		local lv = (p :: any)[k] :: number
		if lv >= Cfg.UP[k].max then
			return
		end
		local c = Cfg.cost(k, lv)
		if p.c >= c then
			p.c -= c;
			(p :: any)[k] = lv + 1
			ev:FireClient(plr, { t = "bought", k = k, lv = lv + 1 })
			if (lv + 1) % 5 == 0 then
				ev:FireAllClients({ t = "cele", s = plr.DisplayName .. " さんの " .. Cfg.UP[k].name .. " が Lv" .. (lv + 1) .. "！" })
			end
			if k == "sp" then
				applySpeed(plr)
			end
		end
		sendMe(plr)
	elseif m.t == "rebirth" then
		if p.c >= Cfg.rebirthNeed(p.rb) then
			p.c = 0
			p.pw, p.rg, p.sp, p.cv = 0, 0, 0, 0
			p.rb += 1
			applySpeed(plr)
			if s.rbv then
				s.rbv.Value = p.rb
			end
			ev:FireClient(plr, { t = "reborn", rb = p.rb })
			ev:FireAllClients({ t = "msg", s = plr.DisplayName .. " さんが 転生！ コインの価値 ×" .. string.format("%.1f", 1 + 0.5 * p.rb) })
		end
		sendMe(plr)
	end
end)

local function onJoin(plr: Player)
	local p = Data.load(plr)
	if not plr.Parent then
		return
	end
	local s: St = { lastPush = 0, gOwn = 0, gShare = 0, ls = nil, rbv = nil, lastFall = 0 }
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	local iv = Instance.new("IntValue")
	iv.Name = "コイン"
	iv.Value = math.floor(p.c)
	iv.Parent = folder
	local rv = Instance.new("IntValue")
	rv.Name = "転生"
	rv.Value = p.rb
	rv.Parent = folder
	folder.Parent = plr
	s.ls = iv
	s.rbv = rv
	st[plr] = s
	plr.CharacterAdded:Connect(function()
		task.wait(0.2)
		applySpeed(plr)
	end)
	applySpeed(plr)
	sendMe(plr)
end
Players.PlayerAdded:Connect(onJoin)
for _, plr in Players:GetPlayers() do
	task.spawn(onJoin, plr)
end

Players.PlayerRemoving:Connect(function(plr)
	st[plr] = nil
	Data.drop(plr)
end)

-- ================= 毎フレーム：回収の判定 =================
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.08 then
		return
	end
	acc = 0
	local i = 1
	while i <= #live do
		local r = live[i]
		local pos = r.p.Position
		if not r.p.Parent then
			recOf[r.p] = nil
			table.remove(live, i)
		elseif pos.Z > Cfg.FRONT + 1 and pos.Y < Cfg.Y0 - 3 then
			collect(i)
		elseif pos.Y < -20 or math.abs(pos.X) > HW + 30 or pos.Z < -110 then
			recOf[r.p] = nil
			r.p:Destroy()
			table.remove(live, i)
		else
			i += 1
		end
	end
end)

-- ================= 降らせる・宝箱・落ちた人・山分け・お知らせ =================
task.spawn(function()
	local nextDrop = 0
	local nextChest = os.clock() + 60
	local tick = 0
	while true do
		task.wait(0.1)
		tick += 1
		local t = os.clock()
		local n = 0
		for _ in st do
			n += 1
		end
		-- 空から コイン
		if n > 0 and t >= nextDrop then
			nextDrop = t + math.max(0.5, Cfg.DROP_EVERY - Cfg.DROP_PER_PLAYER * (n - 1))
			dropOne(roll())
		end
		-- 巨大な 宝箱
		if n > 0 and t >= nextChest then
			nextChest = t + Cfg.CHEST_EVERY
			local x = (math.random() * 2 - 1) * (HW - 20)
			spawnCoin("chest", CFrame.new(x, Cfg.WALL_TOP - 24, Cfg.BACK_WALL + 22), Vector3.new(0, -10, 2), Cfg.KIND.chest.mul)
			ev:FireAllClients({ t = "chest" })
		end
		-- 落ちた 小人は スタート台へ
		if tick % 2 == 0 then
			for plr, s in st do
				local ch = plr.Character
				local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
				if hrp then
					local q = hrp.Position
					if (q.Y < Cfg.Y0 - 6 and t - s.lastFall > 1) or q.Y < -10 or math.abs(q.X) > HW + 60 then
						s.lastFall = t
						hrp.AssemblyLinearVelocity = Vector3.zero
						ch:PivotTo(B.spawnCF)
						ev:FireClient(plr, { t = "fell" })
					end
				end
			end
		end
		if tick % 3 == 0 then
			-- 山分け（各自の コインみがき と 転生 が かかる）
			if n > 0 and pot > 0 then
				local each = pot / n
				pot = 0
				for plr, _ in st do
					local p = Data.get(plr)
					if p then
						addCoins(plr, each * Cfg.value(p.cv, p.rb), true)
					end
				end
			end
			for plr, s in st do
				local p = Data.get(plr)
				if s.gOwn > 0 or s.gShare > 0 then
					ev:FireClient(plr, { t = "gain", own = s.gOwn, share = s.gShare, c = p and math.floor(p.c) or 0 })
					s.gOwn, s.gShare = 0, 0
				end
				if p and s.ls then
					s.ls.Value = math.floor(p.c)
				end
			end
			root:SetAttribute("Total", total)
			root:SetAttribute("MisN", misN)
			root:SetAttribute("MisGoal", misGoal)
			root:SetAttribute("MisProg", misProg)
			root:SetAttribute("Combo", (os.clock() - lastGot < 0.9) and combo or 0)
			if #fxQ > 0 then
				ev:FireAllClients({ t = "fx", l = fxQ })
				fxQ = {}
			end
		end
	end
end)
