--!strict
-- みんなで巨大コイン落とし！ サーバー
-- ・押し台は 物理（PrismaticConstraint のサーボ）で動かす。コインも 押し台も サーバーが 持ち主
-- ・コインを 落とすのは タダ（クールダウンつき）。お金で コインや 確率は 売らない
-- ・回収した分は 落とした人 70% / のこり 30% は その場の みんなで 山分け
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
-- モニター用：みんなの 合計・協力ミッション・コンボ
root:SetAttribute("Total", 0)
root:SetAttribute("MisN", 1)
root:SetAttribute("MisGoal", 150)
root:SetAttribute("MisProg", 0)
root:SetAttribute("Combo", 0)
local total, misN, misGoal, misProg = 0, 1, 150, 0
local combo, lastGot = 0, 0

local HW = Cfg.W / 2
local X_LIM = HW - 2.2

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
		while math.abs(pr.CurrentPosition - target) > 0.06 and os.clock() - t0 < 6 do
			task.wait()
		end
		out = not out
		task.wait(0.15)
	end
end)

-- ================= プレイヤーの 状態 =================
type St = {
	slot: number,
	launcher: Model?,
	last: number, -- 手で落とした 時刻
	lastAuto: number,
	auto: boolean,
	aimX: number,
	lastAim: number,
	gOwn: number, -- まだ 知らせていない かせぎ
	gShare: number,
	ls: IntValue?,
}
local st: { [Player]: St } = {}

local PAL = {
	Color3.fromRGB(255, 92, 168),
	Color3.fromRGB(70, 200, 255),
	Color3.fromRGB(120, 230, 110),
	Color3.fromRGB(255, 170, 50),
	Color3.fromRGB(170, 120, 255),
	Color3.fromRGB(255, 90, 90),
	Color3.fromRGB(60, 230, 200),
	Color3.fromRGB(250, 230, 80),
}

local function freeSlot(): number
	local used = {}
	for _, s in st do
		used[s.slot] = true
	end
	for i = 1, 8 do
		if not used[i] then
			return i
		end
	end
	return math.random(1, 8)
end

local function sendMe(plr: Player)
	local p = Data.get(plr)
	local s = st[plr]
	if not p or not s then
		return
	end
	ev:FireClient(plr, { t = "me", c = math.floor(p.c), te = math.floor(p.te), rb = p.rb, dr = p.dr, cv = p.cv, au = p.au, slot = s.slot, auto = s.auto })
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
type Rec = { p: BasePart, o: number, v: number, k: string }
local live: { Rec } = {}
local pot = 0 -- みんなで 山分けする分
local fxQ: { { number } } = {} -- 受け皿の 演出 { x, 種類番号 }
local KN = { coin = 1, bar = 2, orb = 3, nugget = 4 }

local function feverOn(): boolean
	return now() < (root:GetAttribute("FeverEnd") :: number? or 0)
end

local startFever: () -> ()

local function byId(id: number): Player?
	if id == 0 then
		return nil
	end
	return Players:GetPlayerByUserId(id)
end

local function collect(i: number, quiet: boolean?)
	local r = live[i]
	table.remove(live, i)
	local pos = r.p.Position
	r.p:Destroy()
	local v = r.v * (feverOn() and Cfg.FEVER_MUL or 1)
	local o = byId(r.o)
	if o and st[o] then
		local mine = v * Cfg.OWN_SHARE
		addCoins(o, mine, false)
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
		misGoal = math.min(600, 150 + 50 * (misN - 1))
		for plr, _ in st do
			local p = Data.get(plr)
			if p then
				addCoins(plr, 40 * Cfg.value(p.cv, p.rb), true)
			end
		end
		ev:FireAllClients({ t = "mission", n = done })
		if not feverOn() then
			local g = (root:GetAttribute("Gauge") :: number? or 0) + 20
			if g >= Cfg.GAUGE_MAX then
				root:SetAttribute("Gauge", Cfg.GAUGE_MAX)
				task.defer(startFever)
			else
				root:SetAttribute("Gauge", g)
			end
		end
	end
	if r.k == "orb" then
		-- にじ玉：その場の 全員に ボーナス
		for plr, _ in st do
			local p = Data.get(plr)
			if p then
				addCoins(plr, (k.everyone or 0) * Cfg.value(p.cv, p.rb), true)
			end
		end
		local who = o and o.DisplayName or "だれか"
		ev:FireAllClients({ t = "orb", who = who })
	end
	if not feverOn() and k and k.gauge > 0 then
		local g = (root:GetAttribute("Gauge") :: number? or 0) + k.gauge
		if g >= Cfg.GAUGE_MAX then
			root:SetAttribute("Gauge", Cfg.GAUGE_MAX)
			startFever()
		else
			root:SetAttribute("Gauge", g)
		end
	end
end

local function spawnCoin(kind: string, cf: CFrame, vel: Vector3, ownerId: number, value: number)
	while #live >= Cfg.MAX_COINS do
		collect(1, true) -- あふれた分は その場で 回収（なくならない）
	end
	local p = Machine.coin(kind)
	if kind ~= "coin" then
		cf = CFrame.new(cf.Position) * CFrame.Angles(0, math.random() * 6, 0) -- 延べ棒や 玉は 寝かせて 置く
	end
	p.CFrame = cf
	p.AssemblyLinearVelocity = vel
	p.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 6
	p:SetAttribute("O", ownerId)
	p.Parent = B.coins
	own(p)
	table.insert(live, { p = p, o = ownerId, v = value, k = kind })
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

-- 最初に 台へ 並べる
do
	local n = 0
	local layer = 0
	while n < Cfg.START_COINS do
		for _ = 1, 40 do
			if n >= Cfg.START_COINS then
				break
			end
			local x = (math.random() * 2 - 1) * (HW - 2.5)
			local z = Cfg.PUSH_FRONT_IN + 2 + math.random() * (Cfg.FRONT - Cfg.PUSH_FRONT_IN - 4)
			if layer % 3 == 2 then
				z = Cfg.BACK_WALL + 2 + math.random() * 5 -- 押し台の上にも
			end
			local y = Cfg.Y0 + 0.4 + layer * 0.7
			if layer % 3 == 2 then
				y = Cfg.Y0 + Cfg.PUSH_H + 0.5
			end
			spawnCoin("coin", CFrame.new(x, y, z) * Machine.FLAT * CFrame.Angles(math.random() * 6, 0, 0), Vector3.zero, 0, 1)
			n += 1
		end
		layer += 1
	end
end

-- ================= 大なだれ =================
local function avgValue(): number
	local s, n = 0, 0
	for plr, _ in st do
		local p = Data.get(plr)
		if p then
			s += Cfg.value(p.cv, p.rb)
			n += 1
		end
	end
	return n > 0 and s / n or 1
end

startFever = function()
	if feverOn() then
		return
	end
	root:SetAttribute("FeverEnd", now() + Cfg.FEVER_TIME)
	ev:FireAllClients({ t = "fever" })
	B.prism.Speed = Cfg.PUSH_SPEED * 1.6
	task.spawn(function()
		task.wait(1.2)
		local v = avgValue()
		for i = 1, Cfg.FEVER_RAIN + Cfg.FEVER_NUGGETS do
			local kind = i % math.max(1, (Cfg.FEVER_RAIN + Cfg.FEVER_NUGGETS) // Cfg.FEVER_NUGGETS) == 0 and "nugget" or "coin"
			local x = (math.random() * 2 - 1) * (HW - 4)
			local z = Cfg.PUSH_FRONT_IN + 3 + math.random() * 12
			spawnCoin(kind, CFrame.new(x, 40 + math.random() * 6, z) * Machine.FLAT, Vector3.new(0, -20, 0), 0, v * Cfg.KIND[kind].mul)
			task.wait(2.6 / (Cfg.FEVER_RAIN + Cfg.FEVER_NUGGETS))
		end
		task.wait(Cfg.FEVER_TIME - 4)
		B.prism.Speed = Cfg.PUSH_SPEED
		root:SetAttribute("FeverEnd", 0)
		root:SetAttribute("Gauge", 0)
	end)
end

-- ================= 落とす =================
local function moveLauncher(s: St, x: number)
	local m = s.launcher
	if m and m.PrimaryPart then
		local c = m:GetPivot()
		m:PivotTo(CFrame.new(x, c.Y, c.Z) * c.Rotation)
	end
end

local function shoot(plr: Player, x: number, isAuto: boolean)
	local s = st[plr]
	local p = Data.get(plr)
	if not s or not p then
		return
	end
	local t = os.clock()
	if isAuto then
		s.lastAuto = t
	else
		if t - s.last < Cfg.cooldown(p.dr) - 0.03 then
			return
		end
		s.last = t
	end
	x = math.clamp(x, -X_LIM, X_LIM)
	s.aimX = x
	moveLauncher(s, x)
	local base = Cfg.value(p.cv, p.rb)
	for i = 1, Cfg.perShot(p.dr) do
		local kind = roll()
		local xx = math.clamp(x + (i - 1) * (math.random() - 0.5) * 3, -X_LIM, X_LIM)
		-- 手前の 発射口から 奥の 押し台へ 山なりに 飛ばす
		local y0, z0 = Cfg.LAUNCH_Y + (i - 1) * 0.6, Cfg.LAUNCH_Z - 1
		local T = Cfg.FLIGHT * (0.95 + math.random() * 0.1)
		local g = workspace.Gravity
		local landY = Cfg.Y0 + Cfg.PUSH_H + 0.6
		local landZ = Cfg.DROP_Z + (math.random() - 0.5) * 3
		local vel = Vector3.new((math.random() - 0.5) * 1.5, (landY - y0 + 0.5 * g * T * T) / T, (landZ - z0) / T)
		local cf = CFrame.new(xx, y0, z0) * Machine.FLAT * CFrame.Angles(math.random() * 6, 0, 0)
		spawnCoin(kind, cf, vel, plr.UserId, base * Cfg.KIND[kind].mul)
		if kind ~= "coin" then
			ev:FireClient(plr, { t = "rare", k = kind })
			ev:FireAllClients({ t = "cut", who = plr.DisplayName, k = kind })
		end
	end
	p.shots += 1
	ev:FireAllClients({ t = "shot", s = s.slot, x = x, a = isAuto })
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
	if m.t == "shoot" then
		local x = tonumber(m.x)
		if x and x == x then
			shoot(plr, x, false)
		end
	elseif m.t == "aim" then
		local x = tonumber(m.x)
		local t = os.clock()
		if x and x == x and t - s.lastAim > 0.06 then
			s.lastAim = t
			s.aimX = math.clamp(x, -X_LIM, X_LIM)
			moveLauncher(s, s.aimX)
		end
	elseif m.t == "auto" then
		s.auto = m.on == true and p.au > 0
		sendMe(plr)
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
		end
		sendMe(plr)
	elseif m.t == "rebirth" then
		if p.c >= Cfg.rebirthNeed(p.rb) then
			p.c = 0
			p.dr, p.cv, p.au = 0, 0, 0
			p.rb += 1
			s.auto = false
			local lsF = plr:FindFirstChild("leaderstats")
			local rbv = lsF and lsF:FindFirstChild("転生") :: IntValue?
			if rbv then
				rbv.Value = p.rb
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
	local slot = freeSlot()
	local s: St = { slot = slot, launcher = nil, last = 0, lastAuto = 0, auto = false, aimX = 0, lastAim = 0, gOwn = 0, gShare = 0, ls = nil }
	s.launcher = Machine.launcher(B.launchers, slot, PAL[slot], plr.DisplayName)
	s.aimX = s.launcher:GetPivot().X
	s.launcher:SetAttribute("Owner", plr.UserId)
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
	st[plr] = s
	sendMe(plr)
end
Players.PlayerAdded:Connect(onJoin)
for _, plr in Players:GetPlayers() do
	task.spawn(onJoin, plr)
end

Players.PlayerRemoving:Connect(function(plr)
	local s = st[plr]
	st[plr] = nil
	if s and s.launcher then
		s.launcher:Destroy()
	end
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
			table.remove(live, i)
		elseif pos.Z > Cfg.FRONT + 0.3 and pos.Y < Cfg.Y0 - 1.2 then
			collect(i)
		elseif pos.Y < -10 or math.abs(pos.X) > HW + 8 or pos.Z < -45 then
			r.p:Destroy()
			table.remove(live, i)
		else
			i += 1
		end
	end
end)

-- ================= 自動発射・山分け・お知らせ =================
task.spawn(function()
	local tick = 0
	while true do
		task.wait(0.1)
		tick += 1
		local t = os.clock()
		for plr, s in st do
			local p = Data.get(plr)
			if p and s.auto and p.au > 0 then
				if t - s.lastAuto >= Cfg.autoEvery(p.au) then
					-- 自動は ねらいの まわりに 少し ゆらす
					shoot(plr, s.aimX + (math.random() - 0.5) * 6, true)
				end
			end
		end
		if tick % 3 == 0 then
			-- 山分け
			local n = 0
			for _ in st do
				n += 1
			end
			if n > 0 and pot > 0 then
				local each = pot / n
				pot = 0
				for plr, _ in st do
					addCoins(plr, each, true)
				end
			end
			-- かせぎの お知らせ
			for plr, s in st do
				if s.gOwn > 0 or s.gShare > 0 then
					local p = Data.get(plr)
					ev:FireClient(plr, { t = "gain", own = s.gOwn, share = s.gShare, c = p and math.floor(p.c) or 0 })
					s.gOwn, s.gShare = 0, 0
				end
				local p = Data.get(plr)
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
