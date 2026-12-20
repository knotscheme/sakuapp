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

local function now()
	return os.clock()
end

-- 森の 中の ランダムな 場所（まん中の あずまやは 避ける）
local function randomSpot(minR)
	local a = rng:NextNumber(0, math.pi * 2)
	local r = math.sqrt(rng:NextNumber(((minR or 16) / (Cfg.MEADOW_R - 8)) ^ 2, 1)) * (Cfg.MEADOW_R - 8)
	return Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
end

local function pickKind()
	local total = 0
	for _, d in Cfg.CREATURES do
		total += d.w
	end
	local x = rng:NextNumber(0, total)
	for k, d in Cfg.CREATURES do
		x -= d.w
		if x <= 0 then
			return k
		end
	end
	return "buta"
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
	local p = randomSpot(boss and 30 or 16)
	local fy = m:GetAttribute("FloorY")
	m:PivotTo(CFrame.new(p + Vector3.new(0, fy, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))
	local root = m.PrimaryPart
	local ap, ao = W.mover(root, boss and 1e9 or 1e8)
	m.Parent = ctx.world.creatures
	pcall(function()
		root:SetNetworkOwner(nil)
	end)
	local players = #Players:GetPlayers()
	local hp = def.hp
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
	-- ぴょこぴょこ 跳ねる
	local moving = rec.pause <= 0
	local hop = moving and math.abs(math.sin(rec.t * (rec.boss and 4 or 9))) * (rec.boss and 1.4 or 0.7) or 0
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
	R.Msg:FireAllClients({ t = "pop", x = pos.X, y = pos.Y, z = pos.Z, v = rec.def.v, boss = rec.boss or false, k = rec.kind })
	for _, d in rec.model:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Fluff") then
			d:Destroy()
		end
	end
	for _, d in rec.model:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("PointLight") then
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
	for plr, _ in rec.contrib do
		if plr.Parent then
			for _ = 1, rec.def.n do
				dropHide(plr, rec.def.v, pos)
			end
			if rec.boss and rec.def.extra then
				for _ = 1, rec.def.extraN do
					dropHide(plr, rec.def.extra, pos)
				end
			end
			table.insert(names, plr.DisplayName)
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
	elseif rec.def.v ~= "n" and #names > 0 then
		ctx.toastAll("✨ " .. table.concat(names, "・") .. " が " .. rec.def.name .. "の ぬけがらを ゲット！", "rare")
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

local function findTarget(origin, dir, range)
	rayParams.FilterDescendantsInstances = { ctx.world.creatures }
	local res = workspace:Raycast(origin, dir * range, rayParams)
	if res then
		local m = res.Instance:FindFirstAncestorOfClass("Model")
		while m and not byModel[m] and m.Parent ~= ctx.world.creatures do
			m = m.Parent and m.Parent:FindFirstAncestorOfClass("Model")
		end
		local rec = m and byModel[m]
		if rec and rec.state ~= "popped" then
			return rec, res.Position
		end
	end
	local best, bestAlong = nil, math.huge
	for rec in recs do
		if rec.state ~= "popped" then
			local v = rec.root.Position - origin
			local along = v:Dot(dir)
			if along > 0 and along < range then
				local perp = (v - dir * along).Magnitude
				local tol = rec.root.Size.Magnitude * 0.4 + 2.5
				if perp < tol and along < bestAlong then
					best, bestAlong = rec, along
				end
			end
		end
	end
	if best then
		return best, best.root.Position
	end
	return nil, origin + dir * range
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
	if not tool or tool.Name ~= "ふわふわ銃" then
		return
	end
	local lv = prof.Upgrades.gun
	local t = now()
	if t - (lastShot[plr] or 0) < Cfg.gunCd(lv) * 0.8 then
		return
	end
	lastShot[plr] = t
	local origin = head.Position
	local dir = target - origin
	if dir.Magnitude < 0.5 then
		return
	end
	dir = dir.Unit
	local range = Cfg.gunRange(lv)
	local rec, hitPos = findTarget(origin, dir, range)
	local tip = tool:FindFirstChild("Handle") and tool.Handle:FindFirstChild("Tip")
	local from = tip and tip.WorldPosition or origin
	-- 他の人の 画面にも 弾を 見せる
	for _, p in Players:GetPlayers() do
		if p ~= plr then
			R.Msg:FireClient(p, { t = "shot", ax = from.X, ay = from.Y, az = from.Z, bx = hitPos.X, by = hitPos.Y, bz = hitPos.Z })
		end
	end
	if not rec then
		return
	end
	local dmg = Cfg.gunDmg(lv)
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
	R.Msg:FireAllClients({ t = "hit", x = hitPos.X, y = hitPos.Y, z = hitPos.Z, u = plr.UserId, boss = rec.boss or false })
	if rec.hp <= 0 then
		pop(rec)
	end
end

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
				if t:IsA("Tool") and t.Name == "ふわふわ銃" then
					if c == char then
						wasEquipped = true
					end
					t:Destroy()
				end
			end
		end
	end
	local tool = W.makeGun(prof.Upgrades.gun)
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
			local n = 0
			for rec in recs do
				if not rec.boss and rec.state ~= "popped" then
					n += 1
				end
			end
			if n < want then
				spawnCreature(pickKind(), false)
			end
			if players > 0 and not bossRec and now() - lastBoss > Cfg.BOSS_CHECK then
				lastBoss = now()
				if rng:NextNumber() < Cfg.BOSS_CHANCE then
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
