--!strict
-- スライム・ラッシュ（コインかせぎ）：まち列 → 1〜4人 → 3分間 スライムを たおしまくる
--  * スライムは サーバーの ボール（見た目の ぷよぷよは 画面がわ）
--  * 当たり・コイン・ほうびは ぜんぶ サーバーが きめる
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local PhysicsService = game:GetService("PhysicsService")
local FarmConfig = require(Shared:WaitForChild("Config"):WaitForChild("FarmConfig"))
local DiffConfig = require(Shared:WaitForChild("Config"):WaitForChild("DiffConfig"))
local DiamondConfig = require(Shared:WaitForChild("Config"):WaitForChild("DiamondConfig"))
local PetConfig = require(Shared:WaitForChild("Config"):WaitForChild("PetConfig"))
local EventConfig = require(Shared:WaitForChild("Config"):WaitForChild("EventConfig"))
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local Combat = require(Shared:WaitForChild("Combat"))

local C = FarmConfig

local FarmService = {}
FarmService.__index = FarmService

local groupReady = false
local function setupGroup()
	if groupReady then
		return
	end
	groupReady = true
	pcall(function()
		PhysicsService:RegisterCollisionGroup("Slimes")
	end)
	pcall(function()
		PhysicsService:RegisterCollisionGroup("Fighters")
	end)
	pcall(function()
		-- スライムは たたかう人を おしのけない（すりぬける）。スライムどうしも すりぬける
		PhysicsService:CollisionGroupSetCollidable("Slimes", "Fighters", false)
		PhysicsService:CollisionGroupSetCollidable("Slimes", "Slimes", false)
	end)
end

-- deps: { net, clock, fighters, match, data, folder }
function FarmService.new(deps: any)
	local self = setmetatable({}, FarmService)
	self.net = deps.net
	self.clock = deps.clock or os.clock
	self.fighters = deps.fighters
	self.match = deps.match
	self.data = deps.data
	self.queue = {} :: { any }
	self.queueEnds = nil :: number?
	self.active = {} :: { [any]: any } -- match -> ようす
	self.byArena = {} :: { [any]: any } -- 会場番号 -> ようす
	self.rng = Random.new()
	self.seq = 0
	local folder = deps.folder
	if not folder then
		folder = workspace:FindFirstChild("Slimes")
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = "Slimes"
			folder.Parent = workspace
		end
	end
	self.folder = folder
	setupGroup()
	return self
end

----------------------------------------------------------------- ようす
function FarmService:info(plr: any)
	local p = self.data and self.data:get(plr)
	local fs = p and p.Farm
	return {
		best = fs and fs.Best or 0,
		plays = fs and fs.Plays or 0,
		earned = fs and fs.Earned or 0,
		inQueue = table.find(self.queue, plr) ~= nil,
		count = #self.queue,
		qleft = self.queueEnds and math.max(0, self.queueEnds - self.clock()) or nil,
	}
end

----------------------------------------------------------------- まち列
function FarmService:inQueue(plr: any): boolean
	return table.find(self.queue, plr) ~= nil
end

function FarmService:join(plr: any): (boolean, string?)
	local f = self.fighters:get(plr)
	if not f then
		return false, "LOADING"
	end
	if f.arena ~= "lobby" or (self.match and self.match:matchOf(plr)) then
		return false, "IN_MATCH"
	end
	if self:inQueue(plr) then
		return true
	end
	table.insert(self.queue, plr)
	if not self.queueEnds then
		self.queueEnds = self.clock() + C.QueueWait
	end
	self:_sendQueue()
	return true
end

function FarmService:leave(plr: any)
	local i = table.find(self.queue, plr)
	if i then
		table.remove(self.queue, i)
		if self.net then
			self.net:fire(plr, "FarmQueue", { inQueue = false })
		end
	end
	if #self.queue == 0 then
		self.queueEnds = nil
	end
	self:_sendQueue()
end

function FarmService:_sendQueue()
	if not self.net then
		return
	end
	local left = self.queueEnds and math.max(0, self.queueEnds - self.clock()) or nil
	for _, plr in self.queue do
		self.net:fire(plr, "FarmQueue", { inQueue = true, count = #self.queue, size = C.Size, left = left })
	end
end

function FarmService:_freeSlot(): number?
	for i = C.Slot0 + 1, C.Slot0 + C.Slots do
		if not self.match.matches[i] then
			return i
		end
	end
	return nil
end

function FarmService:start(players: { any }, roomId: number?, diff: number?): any
	local slot = self:_freeSlot()
	if not slot then
		return nil
	end
	local m = self.match:start(players, {
		slot = slot,
		stageId = C.Stage,
		size = #players,
		bots = false,
		time = C.Time,
		title = C.Name,
		farm = true,
		diff = DiffConfig.id(diff),
		roomId = roomId,
	})
	if not m then
		return nil
	end
	local f = Instance.new("Folder")
	f.Name = "Farm" .. slot
	f:SetAttribute("Slot", slot)
	f.Parent = self.folder
	local st = {
		m = m,
		slot = slot,
		folder = f,
		slimes = {} :: { [number]: any },
		count = 0,
		nextSpawn = 0,
		lastBump = 0,
		seeded = false,
		mul = DiffConfig.get(diff).Farm,
	}
	self.active[m] = st
	self.byArena[slot] = st
	return m
end

function FarmService:ended(m: any)
	local st = self.active[m]
	if not st then
		return
	end
	self.active[m] = nil
	self.byArena[st.slot] = nil
	for id in st.slimes do
		self:_remove(st, id)
	end
	st.folder:Destroy()
end

----------------------------------------------------------------- スライム
function FarmService:_spawn(st: any, x: number?, y: number?)
	local m = st.m
	self.seq += 1
	local id = self.seq
	local big = self.rng:NextNumber() < C.Big.Chance
	local r = big and C.Big.Radius or C.Radius
	local col = C.Colors[self.rng:NextInteger(1, #C.Colors)]
	local half = m.stage.Main.W / 2 - 4
	local px = x or (m.center.X + self.rng:NextNumber(-half, half))
	local py = y or (m.center.Y + self.rng:NextNumber(38, 52))
	local p = Instance.new("Part")
	p.Name = "S" .. id
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(r * 2, r * 2, r * 2)
	p.Transparency = 1
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CollisionGroup = "Slimes"
	p.CustomPhysicalProperties = PhysicalProperties.new(0.6, 0.3, 0.45, 1, 1)
	p.CFrame = CFrame.new(px, py, m.center.Z)
	p:SetAttribute("Color", col.Id)
	p:SetAttribute("Big", big)
	p:SetAttribute("R", r)
	p:SetAttribute("Id", id)
	p.Parent = st.folder
	pcall(function()
		p:SetNetworkOwner(nil)
	end)
	p.AssemblyLinearVelocity = Vector3.new(0, -20, 0)
	st.slimes[id] = {
		id = id,
		part = p,
		hp = (big and C.Big.Hp or C.Hp) * st.mul.Hp,
		maxHp = (big and C.Big.Hp or C.Hp) * st.mul.Hp,
		r = r,
		big = big,
		color = col.Id,
		hopAt = self.clock() + self.rng:NextNumber(0.6, 1.4),
		dir = self.rng:NextNumber() < 0.5 and -1 or 1,
		stunUntil = 0,
		lastBy = nil,
		lastAt = 0,
		bumpAt = self.clock() + self.rng:NextNumber(math.min(2, st.mul.BumpEvery), st.mul.BumpEvery),
	}
	st.count += 1
end

function FarmService:_remove(st: any, id: number)
	local s = st.slimes[id]
	if not s then
		return
	end
	st.slimes[id] = nil
	st.count -= 1
	if s.part then
		s.part:Destroy()
	end
end

-- たおした：コインを 落とす（合計に たす）
function FarmService:_pop(st: any, s: any, by: any?, why: string)
	local pos = s.part and s.part.Position or st.m.center
	local coins = 0
	local m = st.m
	if by and m.farm and m.state == "fight" then
		coins = math.floor((self.rng:NextInteger(C.Coins[1], C.Coins[2]) + (s.big and C.Big.Bonus or 0)) * st.mul.Coins + 0.5)
		m.farm.total = math.min(C.MaxTotal * st.mul.Coins, m.farm.total + coins)
		m.farm.pops[by] = (m.farm.pops[by] or 0) + 1
		m.farm.coinsBy[by] = (m.farm.coinsBy[by] or 0) + coins
	end
	self:_remove(st, s.id)
	if self.net then
		self.net:fireList(self.fighters:viewers(st.slot), "FarmFx", {
			kind = "pop",
			id = s.id,
			pos = pos,
			coins = coins,
			color = s.color,
			big = s.big,
			by = by and by.id or nil,
			total = m.farm and m.farm.total or 0,
			why = why,
		})
	end
end

-- わざが スライムに 当たるか（FighterService から よぶ）。hit = すでに 当てた もの
function FarmService:strike(att: any, c: Vector3, r: number, mv: any, facing: number, now: number, hit: { [any]: boolean }?): boolean
	local st = self.byArena[att.arena]
	if not st or st.m.state ~= "fight" then
		return false
	end
	local any = false
	for id, s in st.slimes do
		if hit and hit[s] then
			continue
		end
		local p = s.part
		if not p then
			continue
		end
		local d = p.Position - c
		local rr = r + s.r
		if d.X * d.X + d.Y * d.Y <= rr * rr then
			any = true
			if hit then
				hit[s] = true
			end
			self:_damage(st, s, att, mv, facing, now)
		end
	end
	return any
end

function FarmService:_damage(st: any, s: any, att: any, mv: any, facing: number, now: number)
	local base = mv.Damage or 5
	local dmg = base * self.fighters:powerOf(att, self.clock())
	s.hp -= dmg
	s.lastBy = att
	s.lastAt = now
	local U = JobConfig.Ult
	if not mv.Hits then
		att.meter = math.min(U.Max, att.meter + base * U.PerDamageDealt)
		self.fighters:markDirty(att.arena)
	end
	local p = s.part
	local pos = p.Position
	local heavy = mv.Heavy == true
	if s.hp <= 0 then
		if self.net then
			self.net:fireList(self.fighters:viewers(st.slot), "FarmFx", { kind = "hit", id = s.id, pos = pos, by = att.id, heavy = true, fx = mv.Fx, job = att.job, kill = true })
		end
		self:_pop(st, s, att, "ko")
		return
	end
	-- ふっとぶ（へった ぶんだけ とびやすい）
	local lost = 100 * (1 - s.hp / s.maxHp)
	local speed = Combat.launch(mv.Base or 30, mv.Growth or 40, dmg, lost * 0.8, s.big and 180 or 100)
	speed = math.min(speed, 150)
	local dir = Combat.dir(mv.Angle or 40, facing)
	local v = dir * speed
	if v.Y < 14 then
		v = Vector3.new(v.X, 14, 0)
	end
	p.AssemblyLinearVelocity = v
	s.stunUntil = now + 0.45
	if self.net then
		self.net:fireList(self.fighters:viewers(st.slot), "FarmFx", { kind = "hit", id = s.id, pos = pos, by = att.id, heavy = heavy, fx = mv.Fx, job = att.job, hp = s.hp, maxHp = s.maxHp })
	end
end

----------------------------------------------------------------- まいフレーム
function FarmService:tick(dt: number)
	local now = self.clock()
	if self.queueEnds and #self.queue > 0 and (now >= self.queueEnds or #self.queue >= C.Size) then
		if self:_freeSlot() then
			local players = {}
			while #self.queue > 0 and #players < C.Size do
				local plr = table.remove(self.queue, 1)
				local f = self.fighters:get(plr)
				if f and f.arena == "lobby" and plr.Parent then
					table.insert(players, plr)
				end
			end
			self.queueEnds = #self.queue > 0 and now + C.QueueWait or nil
			for _, plr in players do
				if self.net then
					self.net:fire(plr, "FarmQueue", { inQueue = false })
				end
			end
			if #players > 0 then
				self:start(players)
			end
			self:_sendQueue()
		end
	end
	for _, st in self.active do
		local ok, err = pcall(self._step, self, st, now, dt)
		if not ok then
			warn("[Farm] " .. tostring(err))
		end
	end
end

local function sign(x: number): number
	return x > 0 and 1 or (x < 0 and -1 or 0)
end

function FarmService:_players(st: any): { Vector3 }
	local out = {}
	for _, f in st.m.fighters do
		if not f.dead and not f.out then
			local r = self.fighters:rootOf(f)
			if r then
				table.insert(out, r.Position)
			end
		end
	end
	return out
end

function FarmService:_step(st: any, now: number, dt: number)
	local m = st.m
	if m.state == "countdown" then
		-- カウントダウンの あいだに さいしょの スライムを ふらせておく
		if not st.seeded then
			st.seeded = true
			for _ = 1, C.FirstWave do
				self:_spawn(st)
			end
		end
		return
	end
	if m.state ~= "fight" then
		return
	end
	-- 奥義の 時間停止の あいだは スライムも とまる
	local frozen = now < (self.fighters.freezeUntil[st.slot] or 0)
	-- へった ぶんを うめる
	if st.count < C.Max and now >= st.nextSpawn and not frozen then
		st.nextSpawn = now + C.SpawnEvery
		self:_spawn(st)
	end
	local center = m.center
	local blast = m.stage.Blast
	local half = m.stage.Main.W / 2
	local heroes = self:_players(st)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { self.folder }
	for id, s in st.slimes do
		local p = s.part
		if not p or not p.Parent then
			st.slimes[id] = nil
			st.count -= 1
			continue
		end
		local pos = p.Position
		-- 場外：たおした ことに（さいごに 当てた 人の てがら）
		if Combat.outOfBlast(pos, center, blast) then
			local by = (s.lastBy and now - s.lastAt < 6) and s.lastBy or nil
			self:_pop(st, s, by, "out")
			continue
		end
		if frozen then
			p.AssemblyLinearVelocity = Vector3.zero
			p.Anchored = true
			continue
		elseif p.Anchored then
			p.Anchored = false
		end
		-- 平面に のせる・まわらない
		local v = p.AssemblyLinearVelocity
		if math.abs(pos.Z - center.Z) > 0.05 or p.AssemblyAngularVelocity.Magnitude > 0.1 or math.abs(v.Z) > 0.01 then
			p.CFrame = CFrame.new(pos.X, pos.Y, center.Z)
			p.AssemblyLinearVelocity = Vector3.new(v.X, v.Y, 0)
			p.AssemblyAngularVelocity = Vector3.zero
		end
		if now < s.stunUntil then
			continue
		end
		-- ぴょんぴょん：近くに 人が いたら にげる。はしに 来たら もどる
		if now >= s.hopAt then
			local hit = workspace:Raycast(pos, Vector3.new(0, -(s.r + 0.8), 0), params)
			if hit then
				local near, nd = nil, math.huge
				for _, hp in heroes do
					local d = math.abs(hp.X - pos.X)
					if d < nd and math.abs(hp.Y - pos.Y) < 9 then
						near, nd = hp, d
					end
				end
				local dir = s.dir
				local fleeing = false
				if near and nd < C.Flee then
					dir = sign(pos.X - near.X)
					if dir == 0 then
						dir = s.dir
					end
					fleeing = true
				elseif self.rng:NextNumber() < 0.35 then
					dir = -dir
				end
				local rel = pos.X - center.X
				if rel > half - 6 and dir > 0 then
					dir = -1
				elseif rel < -half + 6 and dir < 0 then
					dir = 1
				end
				s.dir = dir
				local spd = fleeing and self.rng:NextNumber(16, 22) or self.rng:NextNumber(6, 13)
				local up = fleeing and self.rng:NextNumber(48, 62) or self.rng:NextNumber(34, 50)
				if s.big then
					spd *= 0.7
					up *= 0.85
				end
				p.AssemblyLinearVelocity = Vector3.new(dir * spd, up, 0)
				local lo, hi = C.HopEvery[1], C.HopEvery[2]
				s.hopAt = now + (fleeing and lo * 0.6 or self.rng:NextNumber(lo, hi))
			else
				s.hopAt = now + 0.15
			end
		end
		-- たまに 体当たり（よわい。ほとんど しない）
		if now >= s.bumpAt then
			s.bumpAt = now + st.mul.BumpEvery
			if self.rng:NextNumber() < st.mul.BumpChance then
				self:_bump(st, s, now)
			end
		end
	end
end

function FarmService:_bump(st: any, s: any, now: number)
	local pos = s.part.Position
	for _, f in st.m.fighters do
		if not f.dead and not f.out and now >= f.invulnUntil then
			local r = self.fighters:rootOf(f)
			if r and Combat.touches(pos, s.r, r.Position) then
				local B = C.Bump
				local mv = { Damage = st.mul.BumpDamage, Base = B.Base, Growth = B.Growth, Angle = B.Angle, Fx = "slime_bump" }
				local att = st.bumper
				if not att then
					att = { id = -7, name = "スライム", job = "plant", arena = st.slot, dummy = true, meter = 0, kos = 0 }
					st.bumper = att
				end
				self.fighters:_hit(att, f, mv, pos, sign(r.Position.X - pos.X) ~= 0 and sign(r.Position.X - pos.X) or 1, now)
				if self.net then
					self.net:fireList(self.fighters:viewers(st.slot), "FarmFx", { kind = "bump", id = s.id, pos = pos })
				end
				return
			end
		end
	end
end

----------------------------------------------------------------- ほうび
-- MatchService の finish から よぶ：みんなの 合計 = みんなの ほうび
function FarmService:reward(m: any): { [any]: any }
	local out = {}
	local total = math.clamp(math.floor(m.farm.total), 0, math.floor(C.MaxTotal * DiffConfig.get(m.diff).Farm.Coins))
	for _, f in m.fighters do
		if not f.isBot and self.fighters:get(f.player) == f then
			local res = { coins = total, pops = m.farm.pops[f] or 0, best = false }
			local p = self.data and self.data:get(f.player)
			if p then
				local fs = p.Farm
				local got = total
				if not DiamondConfig.use(p.Daily, "farm", os.time()) then
					got = 0 -- 今日の 報酬は もう おわり（きろくは のこる）
					res.none = true
				end
				local wk = EventConfig.coinMul() -- 週末は 2倍（きろくの コインは そのまま）
				if wk > 1 and got > 0 then
					got *= wk
					res.mul = wk
				end
				res.coins = got
				fs.Plays += 1
				res.pet = p.Pets and PetConfig.rushed(p) or nil -- はじめての クリア：ミニスライム
				fs.Earned += got
				if total > fs.Best then
					fs.Best = total
					res.best = total > 0
				end
				res.bestTotal = fs.Best
				p.Coins += got
				p.Stats.Matches += 1
				self.data:markDirty(f.player)
				if self.net then
					self.net:fire(f.player, "ProfileChanged", { Coins = p.Coins, Stats = p.Stats, Farm = fs, Daily = p.Daily, Pets = p.Pets })
				end
			end
			out[f] = res
		end
	end
	return out
end

return FarmService
