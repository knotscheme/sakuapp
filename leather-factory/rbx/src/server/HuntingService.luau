-- もふもふの森：動物の 出現・ふわふわ銃の 当たり判定（サーバーで 確かめる）・ぬけがらの 落下と 回収
-- 動物は 倒れない。毛（ぬけがら）が ポンッ！と ぬけて ツルツルになって 逃げていく
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Cfg = require(RS:WaitForChild("Shared"):WaitForChild("GameConfig"))

local H = {}
local ctx
local W, D, R
local recs = {} -- 動物の 記録
local byModel = {}
local lastShot = {}
local drops = {}
local rng = Random.new()
local bossRec = nil
local lastBoss = 0 -- 最後に ボスを 判定した（倒した）時間
local event = nil -- いまの 〇〇タイム（キー）

local function now()
	return os.clock()
end

-- 森の 中の ランダムな 場所（まん中の あずまやは 避ける）
local function randomSpot(minR)
	local a = rng:NextNumber(0, math.pi * 2)
	local r = math.sqrt(rng:NextNumber(((minR or 16) / (Cfg.MEADOW_R - 8)) ^ 2, 1)) * (Cfg.MEADOW_R - 8)
	return Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
end

-- レアタイムは めずらしい 動物（星3以上）が 4倍
local function weightOf(d)
	if event == "rare" and (d.rare or 1) >= 3 then
		return d.w * 4
	end
	return d.w
end
local function pickKind()
	local total = 0
	for _, d in Cfg.CREATURES do
		total += weightOf(d)
	end
	local x = rng:NextNumber(0, total)
	for k, d in Cfg.CREATURES do
		x -= weightOf(d)
		if x <= 0 then
			return k
		end
	end
	return "buta"
end

function H.event()
	return event
end

local function setHP(rec)
	local bb = rec.root:FindFirstChild("HP")
	if bb then
		local fill = bb.Bg.Fill
		fill.Size = UDim2.fromScale(math.clamp(rec.hp / rec.maxhp, 0, 1), 1)
	end
end

local function spawnCreature(kind, boss)
	local def = boss and Cfg.BOSS or Cfg.CREATURES[kind]
	local m = W.makeCreature(kind, boss)
	-- 変異（ふだんは まれ、変異タイムは たくさん）
	local mut = nil
	if not boss and rng:NextNumber() < (event == "mutant" and Cfg.MUTANT_EVENT_P or Cfg.MUTANT_P) then
		mut = Cfg.MUTANTS[rng:NextInteger(1, #Cfg.MUTANTS)]
		W.mutate(m, mut, def.name)
	end
	local p = randomSpot(boss and 30 or 16)
	local fy = m:GetAttribute("FloorY") + (def.fly or 0)
	m:PivotTo(CFrame.new(p + Vector3.new(0, fy, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))
	local root = m.PrimaryPart
	local ap, ao = W.mover(root, boss and 1e9 or 1e8)
	m.Parent = ctx.world.creatures
	pcall(function()
		root:SetNetworkOwner(nil)
	end)
	local players = #Players:GetPlayers()
	local hp = def.hp * (mut and 2 or 1)
	if boss then
		hp = math.floor(def.hp * (1 + 0.6 * math.max(0, players - 1)))
	end
	local rec = {
		model = m,
		root = root,
		ap = ap,
		ao = ao,
		kind = kind,
		boss = boss,
		mut = mut,
		fly = def.fly,
		def = def,
		hp = hp,
		maxhp = hp,
		contrib = {},
		pos = p,
		fy = fy,
		dir = root.CFrame.LookVector,
		target = randomSpot(),
		speed = def.speed,
		state = "walk",
		t = rng:NextNumber(0, 10),
		pause = 0,
		flee = 0,
	}
	recs[rec] = true
	byModel[m] = rec
	return rec
end

-- 1匹ぶんの 動き（0.1秒ごと）
local function step(rec, dt)
	rec.t += dt
	if rec.state == "popped" then
		local to = rec.target - rec.pos
		if to.Magnitude > 1 then
			rec.dir = to.Unit
			rec.pos += rec.dir * math.min(to.Magnitude, rec.speed * 2.4 * dt)
		end
	else
		if rec.pause > 0 then
			rec.pause -= dt
		else
			local to = rec.target - rec.pos
			if to.Magnitude < 3 then
				rec.target = randomSpot()
				rec.pause = rng:NextNumber(0.5, 3)
			else
				local sp = rec.speed * (rec.flee > 0 and 1.7 or 1)
				rec.dir = rec.dir:Lerp(to.Unit, 0.35).Unit
				rec.pos += rec.dir * sp * dt
			end
		end
		if rec.flee > 0 then
			rec.flee -= dt
		end
	end
	-- ぴょこぴょこ 跳ねる（空の 動物は ふわふわ 上下）
	local moving = rec.pause <= 0
	local hop = moving and math.abs(math.sin(rec.t * (rec.boss and 4 or 9))) * (rec.boss and 1.4 or 0.7) or 0
	if rec.fly then
		hop = rec.fly + math.sin(rec.t * 1.6) * 1.4
	end
	rec.ap.Position = rec.pos + Vector3.new(0, rec.fy + hop, 0)
	local flat = Vector3.new(rec.dir.X, 0, rec.dir.Z)
	if flat.Magnitude > 0.05 then
		rec.ao.CFrame = CFrame.lookAt(Vector3.zero, flat)
	end
end

local function remove(rec)
	recs[rec] = nil
	byModel[rec.model] = nil
	if bossRec == rec then
		bossRec = nil
		ctx.world.world:SetAttribute("BossHP", nil)
	end
	rec.model:Destroy()
end

-- ぬけがら（毛皮）を 落とす（持ち主だけが ひろえる＝取り合いなし）
local function dropHide(plr, v, pos)
	local m = W.makeHideBox(v)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true -- 物理に まかせない（地面に 埋まらない）
			d.CanCollide = false
		end
	end
	local off = Vector3.new(rng:NextNumber(-5, 5), 0, rng:NextNumber(-5, 5))
	local land = pos + off
	-- 着地点の 地面の 高さを しらべる
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { ctx.world.drops }
	local cf = workspace:FindFirstChild("Creatures")
	if cf then
		table.insert(ex, cf)
	end
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ex, p.Character)
		end
	end
	rp.FilterDescendantsInstances = ex
	local hit = workspace:Raycast(Vector3.new(land.X, pos.Y + 30, land.Z), Vector3.new(0, -80, 0), rp)
	local gy = hit and hit.Position.Y or 0.1
	local start = Vector3.new(pos.X, math.max(pos.Y, gy + 1), pos.Z)
	local stop = Vector3.new(land.X, gy + 0.3, land.Z)
	local yaw0, yaw1 = rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28) + rng:NextNumber(4, 8)
	m:PivotTo(CFrame.new(start) * CFrame.Angles(0, yaw0, 0))
	m:SetAttribute("Owner", plr.UserId)
	m.Parent = ctx.world.drops
	local root = m.PrimaryPart
	drops[m] = { plr = plr, v = v, t = now(), root = root }
	-- ふわっと 山なりに とんで、ひらひら 回って 着地
	task.spawn(function()
		local T, h = 0.7, 6
		local t0 = os.clock()
		while m.Parent do
			local a = math.min(1, (os.clock() - t0) / T)
			local p = start:Lerp(stop, a) + Vector3.new(0, h * 4 * a * (1 - a), 0)
			local tilt = math.sin(a * math.pi * 3) * (1 - a) * 0.5
			m:PivotTo(CFrame.new(p) * CFrame.Angles(0, yaw0 + (yaw1 - yaw0) * a, 0) * CFrame.Angles(tilt, 0, 0))
			if a >= 1 then
				break
			end
			RunService.Heartbeat:Wait()
		end
	end)
end

local PINKSKIN = Color3.fromRGB(255, 206, 206)
local KEEP = { Eye = true, Shine = true, Cheek = true, Tongue = true, Hoof = true, Crown = true, CrownTip = true }

-- ポンッ！ 毛が ぬけて ツルツルに
local function pop(rec)
	rec.state = "popped"
	local pos = rec.root.Position
	R.Msg:FireAllClients({ t = "pop", x = pos.X, y = pos.Y, z = pos.Z, v = rec.mut and Cfg.upVariant(rec.def.v) or rec.def.v, boss = rec.boss or false, k = rec.kind, mut = rec.mut and rec.mut.k or nil })
	for _, d in rec.model:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Fluff") then
			d:Destroy()
		end
	end
	for _, d in rec.model:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("PointLight") or d:IsA("Highlight") then
			d:Destroy()
		elseif d:IsA("BasePart") and d.Name ~= "Root" and not KEEP[d.Name] then
			d.Color = d.Color:Lerp(PINKSKIN, 0.75)
			d.Material = Enum.Material.SmoothPlastic
		elseif d:IsA("BillboardGui") and d.Name == "HP" then
			d.Bg.Visible = false
			local tl = d:FindFirstChild("Title")
			if tl then
				tl.Text = "ツルツル〜♪"
			end
		end
	end
	if rec.root.Transparency < 1 then
		rec.root.Color = rec.root.Color:Lerp(PINKSKIN, 0.75)
		rec.root.Material = Enum.Material.SmoothPlastic
	end
	-- 森の 外へ にげる
	local out = Vector3.new(pos.X, 0, pos.Z)
	if out.Magnitude < 1 then
		out = Vector3.new(1, 0, 0)
	end
	rec.target = out.Unit * (Cfg.MEADOW_R + 40)
	rec.pause = 0
	-- 手伝った 全員に ぬけがら
	local names = {}
	local dexKey = rec.boss and "boss" or rec.kind
	local def = rec.def
	local baseV = rec.mut and Cfg.upVariant(def.v) or def.v
	local n = def.n + (rec.mut and 1 or 0)
	if event == "fluff" then
		n *= 2
	end
	local best = baseV
	for plr, _ in rec.contrib do
		local prof = D.get(plr)
		if plr.Parent and prof then
			local g = Cfg.GUN[prof.Gun] or Cfg.GUNS[1]
			local luck = (g.luck or 0) + (event == "rare" and 0.06 or 0)
			for _ = 1, math.min(n, 12) do
				local v = baseV
				if luck > 0 and rng:NextNumber() < luck then
					v = Cfg.upVariant(v)
				end
				if Cfg.VARIANTS[v].order > Cfg.VARIANTS[best].order then
					best = v
				end
				dropHide(plr, v, pos)
			end
			if def.bonus and rng:NextNumber() < def.bonus.p * (event == "rare" and 2 or 1) then
				dropHide(plr, def.bonus.v, pos)
				if Cfg.VARIANTS[def.bonus.v].order > Cfg.VARIANTS[best].order then
					best = def.bonus.v
				end
			end
			if rec.boss and def.extra then
				for _ = 1, def.extraN do
					dropHide(plr, def.extra, pos)
				end
			end
			table.insert(names, plr.DisplayName)
			-- 図鑑に 登録
			local first = (prof.Dex[dexKey] or 0) == 0
			prof.Dex[dexKey] = (prof.Dex[dexKey] or 0) + 1
			local firstM = rec.mut ~= nil and not prof.DexM[dexKey]
			if firstM then
				prof.DexM[dexKey] = true
			end
			if first then
				local rw = Cfg.dexReward(dexKey)
				prof.Money += rw
				prof.Earned += rw
				ctx.toast(plr, "📖 図鑑に 登録！「" .. def.name .. "」 ごほうび 💰" .. Cfg.fmt(rw), "gold")
			elseif firstM then
				ctx.toast(plr, "📖 図鑑：変異の " .. def.name .. " を 記録！", "rare")
			end
			R.Msg:FireClient(plr, { t = "dex", k = dexKey, first = first, mut = firstM })
			ctx.notify(plr)
		end
	end
	if rec.boss then
		-- 倒したら すぐ バーを 消す。次の ボスまで しばらく 空ける
		if bossRec == rec then
			bossRec = nil
		end
		ctx.world.world:SetAttribute("BossHP", nil)
		lastBoss = now() + 120
		ctx.toastAll("👑 " .. rec.def.name .. " が ツルツルに！ 手伝った " .. #names .. "人 全員に ゴールデンの ぬけがら！", "gold")
		-- ボスラッシュ中は すぐ 次の ボス
		if event == "boss" then
			lastBoss = now() - Cfg.BOSS_CHECK + 12
		end
	elseif (best ~= "n" or rec.mut) and #names > 0 then
		local nm = (rec.mut and (rec.mut.name .. "の ") or "") .. def.name
		ctx.toastAll("✨ " .. table.concat(names, "・") .. " が " .. nm .. "の ぬけがらを ゲット！", "rare")
	end
	task.delay(4.5, function()
		if recs[rec] then
			remove(rec)
		end
	end)
end

-- ねらった 先に いる 動物を 探す（レイ → 外れたら ゆるい補正）
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include

-- 弾の 線に そって 当たる 動物を 近い順に（max 匹まで）
local function findTargets(origin, dir, range, max)
	rayParams.FilterDescendantsInstances = { ctx.world.creatures }
	local list = {}
	local seen = {}
	local res = workspace:Raycast(origin, dir * range, rayParams)
	if res then
		local m = res.Instance:FindFirstAncestorOfClass("Model")
		while m and not byModel[m] and m.Parent ~= ctx.world.creatures do
			m = m.Parent and m.Parent:FindFirstAncestorOfClass("Model")
		end
		local rec = m and byModel[m]
		if rec and rec.state ~= "popped" then
			table.insert(list, { rec = rec, along = (res.Position - origin):Dot(dir), pos = res.Position })
			seen[rec] = true
		end
	end
	-- ゆるい 補正（細い 弾でも 当たりやすく）
	for rec in recs do
		if rec.state ~= "popped" and not seen[rec] then
			local v = rec.root.Position - origin
			local along = v:Dot(dir)
			if along > 0 and along < range then
				local perp = (v - dir * along).Magnitude
				local tol = rec.root.Size.Magnitude * 0.4 + 2.5
				if perp < tol then
					table.insert(list, { rec = rec, along = along, pos = rec.root.Position })
				end
			end
		end
	end
	table.sort(list, function(a, b)
		return a.along < b.along
	end)
	while #list > max do
		table.remove(list)
	end
	return list
end

-- 1匹に 当てる
local function hurt(plr, rec, dmg, origin, hitPos)
	if rec.state == "popped" then
		return
	end
	rec.hp -= dmg
	rec.contrib[plr] = (rec.contrib[plr] or 0) + dmg
	-- にげる
	local away = rec.pos - Vector3.new(origin.X, 0, origin.Z)
	if away.Magnitude > 0.1 and not rec.boss then
		local dest = rec.pos + away.Unit * 24
		if dest.Magnitude > Cfg.MEADOW_R - 8 then
			dest = randomSpot()
		end
		rec.target = dest
		rec.flee = 1.5
		rec.pause = 0
	end
	setHP(rec)
	if rec.boss then
		ctx.world.world:SetAttribute("BossHP", math.max(0, rec.hp) / rec.maxhp)
	end
	R.Msg:FireAllClients({ t = "hit", x = hitPos.X, y = hitPos.Y, z = hitPos.Z, u = plr.UserId, boss = rec.boss or false, m = rec.model })
	if rec.hp <= 0 then
		pop(rec)
	end
end

local function onShoot(plr, target)
	if typeof(target) ~= "Vector3" or target ~= target then
		return
	end
	local prof = D.get(plr)
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local head = char and char:FindFirstChild("Head")
	if not prof or not hum or hum.Health <= 0 or not head then
		return
	end
	local tool = char:FindFirstChildOfClass("Tool")
	if not tool or not tool:GetAttribute("LFGun") then
		return
	end
	-- 工房（お店）の 中では うてない
	if Cfg.inPlot(head.Position) then
		return
	end
	local g = Cfg.GUN[prof.Gun] or Cfg.GUNS[1]
	local t = now()
	if t - (lastShot[plr] or 0) < g.cd * 0.8 then
		return
	end
	lastShot[plr] = t
	local origin = head.Position
	local aim = target - origin
	if aim.Magnitude < 0.5 then
		return
	end
	aim = aim.Unit
	local tip = tool:FindFirstChild("Handle") and tool.Handle:FindFirstChild("Tip")
	local from = tip and tip.WorldPosition or origin
	for _, dir in Cfg.shotDirs(g, aim) do
		local hits = findTargets(origin, dir, g.range, g.pierce or 1)
		local endPos = #hits > 0 and hits[#hits].pos or origin + dir * g.range
		-- 他の人の 画面にも 弾を 見せる
		for _, p in Players:GetPlayers() do
			if p ~= plr then
				R.Msg:FireClient(p, { t = "shot", g = g.k, ax = from.X, ay = from.Y, az = from.Z, bx = endPos.X, by = endPos.Y, bz = endPos.Z })
			end
		end
		local done = {}
		for _, h in hits do
			done[h.rec] = true
			hurt(plr, h.rec, g.dmg, origin, h.pos)
		end
		-- はんい：着弾の まわりにも
		if g.splash and #hits > 0 then
			local c = hits[#hits].pos
			for rec in recs do
				if not done[rec] and rec.state ~= "popped" and (rec.root.Position - c).Magnitude < g.splash + rec.root.Size.Magnitude * 0.3 then
					done[rec] = true
					hurt(plr, rec, g.dmg * 0.6, origin, rec.root.Position)
				end
			end
			R.Msg:FireAllClients({ t = "splash", x = c.X, y = c.Y, z = c.Z, r = g.splash, g = g.k })
		end
	end
end

H.shoot = onShoot -- テスト用

function H.giveGun(plr)
	local prof = D.get(plr)
	if not prof then
		return
	end
	local bp = plr:FindFirstChildOfClass("Backpack")
	local char = plr.Character
	local wasEquipped = false
	for _, c in { bp, char } do
		if c then
			for _, t in c:GetChildren() do
				if t:IsA("Tool") and t:GetAttribute("LFGun") then
					if c == char then
						wasEquipped = true
					end
					t:Destroy()
				end
			end
		end
	end
	local tool = W.makeGun(prof.Gun)
	tool.Parent = bp
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and (wasEquipped or not plr:GetAttribute("GunGiven")) then
		plr:SetAttribute("GunGiven", true)
		task.defer(function()
			if tool.Parent == bp then
				hum:EquipTool(tool)
			end
		end)
	end
end

function H.dropPlayer(plr)
	lastShot[plr] = nil
	for m, d in drops do
		if d.plr == plr then
			drops[m] = nil
			m:Destroy()
		end
	end
	for rec in recs do
		rec.contrib[plr] = nil
	end
end

-- 〇〇タイムを 始める
function H.startEvent(k)
	local e = Cfg.EVENTS[k]
	if not e then
		return
	end
	event = k
	local wa = ctx.world.world
	wa:SetAttribute("Event", k)
	wa:SetAttribute("EventEnd", workspace:GetServerTimeNow() + Cfg.EVENT_LEN)
	ctx.toastAll(e.icon .. " " .. e.name .. " スタート！ " .. e.desc, "gold")
	R.Msg:FireAllClients({ t = "event", k = k })
	if k == "boss" then
		lastBoss = 0
	end
end

function H.init(c)
	ctx = c
	W, D, R = c.W, c.D, c.R
	R.Shoot.OnServerEvent:Connect(onShoot)

	-- 動き
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then
			return
		end
		local d = acc
		acc = 0
		for rec in recs do
			step(rec, d)
		end
	end)

	-- 数を たもつ・ボス
	task.spawn(function()
		lastBoss = now()
		while true do
			task.wait(1)
			local players = #Players:GetPlayers()
			local want = math.min(Cfg.CREATURE_MAX, Cfg.CREATURE_BASE + Cfg.CREATURE_PER_PLAYER * players)
			if event == "fluff" then
				want += 14
			end
			local n = 0
			for rec in recs do
				if not rec.boss and rec.state ~= "popped" then
					n += 1
				end
			end
			for _ = 1, (event == "fluff" or event == "mutant") and 3 or 1 do
				if n < want then
					spawnCreature(pickKind(), false)
					n += 1
				end
			end
			if players > 0 and not bossRec and now() - lastBoss > Cfg.BOSS_CHECK then
				lastBoss = now()
				if event == "boss" or rng:NextNumber() < Cfg.BOSS_CHANCE then
					bossRec = spawnCreature("moo", true)
					ctx.world.world:SetAttribute("BossHP", 1)
					ctx.toastAll("👑 " .. Cfg.BOSS.name .. " が 森に 出た！ みんなで うって ツルツルに しよう！", "boss")
					R.Msg:FireAllClients({ t = "boss" })
				end
			end
			-- ボスは 4分で 帰る
			if bossRec and bossRec.state ~= "popped" and now() - (bossRec.born or now()) > 240 then
				ctx.toastAll(Cfg.BOSS.name .. " は 帰って いった…", "info")
				remove(bossRec)
			end
			if bossRec and not bossRec.born then
				bossRec.born = now()
			end
		end
	end)

	-- 〇〇タイム（10分ごと）
	task.spawn(function()
		local wa = ctx.world.world
		local function st()
			return workspace:GetServerTimeNow()
		end
		local nextAt = st() + Cfg.EVENT_FIRST
		local last = nil
		wa:SetAttribute("NextEvent", nextAt)
		while true do
			task.wait(1)
			if not event and st() >= nextAt then
				local pool = {}
				for _, k in Cfg.EVENT_ORDER do
					if k ~= last then
						table.insert(pool, k)
					end
				end
				H.startEvent(pool[rng:NextInteger(1, #pool)])
				last = event
				nextAt += Cfg.EVENT_EVERY
				wa:SetAttribute("NextEvent", nextAt)
			elseif event and st() >= (wa:GetAttribute("EventEnd") or 0) then
				ctx.toastAll(Cfg.EVENTS[event].icon .. " " .. Cfg.EVENTS[event].name .. " おしまい！ 次は 10分後", "info")
				event = nil
				wa:SetAttribute("Event", nil)
				R.Msg:FireAllClients({ t = "event" })
			end
		end
	end)

	-- 工房（お店）の 中では 銃を しまう
	task.spawn(function()
		while true do
			task.wait(0.25)
			for _, plr in Players:GetPlayers() do
				local char = plr.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local tool = char and char:FindFirstChildOfClass("Tool")
				if hrp and tool and tool:GetAttribute("LFGun") and Cfg.inPlot(hrp.Position) then
					local hum = char:FindFirstChildOfClass("Humanoid")
					if hum then
						hum:UnequipTools()
					end
				end
			end
		end
	end)

	-- ぬけがらの 回収（近づくと 吸いこむ）
	task.spawn(function()
		while true do
			task.wait(0.15)
			local t = now()
			for m, d in drops do
				local plr = d.plr
				local char = plr.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local far = d.root.Position.Y < -30
				if not plr.Parent then
					drops[m] = nil
					m:Destroy()
				elseif t - d.t > 0.6 and hrp and ((hrp.Position - d.root.Position).Magnitude <= Cfg.MAGNET or far or t - d.t > 60) then
					drops[m] = nil
					local p = d.root.Position
					m:Destroy()
					D.add(plr, Cfg.kHide(d.v), 1)
					R.Msg:FireClient(plr, { t = "pick", x = p.X, y = p.Y, z = p.Z, v = d.v })
					ctx.notify(plr)
				end
			end
		end
	end)
end

return H
