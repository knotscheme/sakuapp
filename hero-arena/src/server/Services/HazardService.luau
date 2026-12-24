--!strict
-- ステージの 仕掛け：いつ・どこで うごくか と 当たり。画面は HazardFX が 見せる だけ
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local TwistConfig = require(Shared:WaitForChild("Config"):WaitForChild("TwistConfig"))
local HazardConfig = require(Shared:WaitForChild("Config"):WaitForChild("HazardConfig"))
local B = GameConfig.Body

local HazardService = {}
HazardService.__index = HazardService

-- deps: { net, fighters, match, clock, rng }
function HazardService.new(deps: any)
	return setmetatable({
		net = deps.net,
		fighters = deps.fighters,
		match = deps.match,
		clock = deps.clock or os.clock,
		rng = deps.rng or Random.new(),
		seq = 0,
		state = setmetatable({}, { __mode = "k" }) :: any, -- 試合 → { nextAt, live }
	}, HazardService)
end

function HazardService:_send(m: any, info: any)
	if self.net then
		self.net:fireList(self.fighters:viewers(m.slot), "Hazard", info)
	end
end

-- 場所：1つは だれかの 足もと、のこりは はなれた ところ
function HazardService:_spots(m: any, c: any): { number }
	local r, half = self.rng, m.stage.Main.W / 2 - c.R * 0.8
	local who = {}
	for _, f in m.fighters do
		local root = not f.out and not f.dead and self.fighters:rootOf(f)
		if root then
			table.insert(who, root.Position.X - m.center.X)
		end
	end
	local xs = {}
	for i = 1, c.N do
		for try = 1, 12 do
			local x = (i == 1 and try < 4 and #who > 0) and who[r:NextInteger(1, #who)] + r:NextNumber(-3, 3) or r:NextNumber(-half, half)
			x = math.clamp(x, -half, half)
			local ok = true
			for _, o in xs do
				ok = ok and math.abs(o - x) > c.R * 2 + 3.5
			end
			if ok then
				table.insert(xs, math.floor(x * 10) / 10)
				break
			end
		end
	end
	return xs
end

function HazardService:start(m: any, now: number): any
	local c = HazardConfig.get(m.stage.Id)
	if not c then
		return nil
	end
	self.seq += 1
	local half = m.stage.Main.W / 2
	local h: any = { id = self.seq, c = c, half = half, at = now + HazardConfig.Warn, hit = {} }
	if c.Shape == "run" then
		h.dir = self.rng:NextNumber() < 0.5 and 1 or -1
		h.ends = h.at + HazardConfig.runTime(c, half)
	else
		h.xs = self:_spots(m, c)
		h.ends = h.at + c.T
	end
	self:_send(m, { e = "warn", id = h.id, k = m.stage.Id, xs = h.xs, dir = h.dir, half = half, pos = m.center, warn = HazardConfig.Warn })
	return h
end

-- 当てる 人の かわり（だれの KO にも ならない）
local function ghost(m: any, c: any): any
	return { id = 0, name = "", player = {}, job = c.El, arena = m.slot, isBot = true, dummy = true, meter = 0, pct = 0, kos = 0, falls = 0, facing = 1 }
end

function HazardService:_strike(m: any, h: any, f: any, dirX: number, now: number)
	local c = h.c
	local by, at = f.lastHitBy, f.lastHitAt
	local root = self.fighters:rootOf(f)
	h.ghost = h.ghost or ghost(m, c)
	h.hit[f] = true
	-- 巨大の さいごの ひとおしは 人の 手で（仕掛けでは たおれない）
	local rb = f.raidBoss
	if rb and rb.hp <= c.Damage then
		return
	end
	self.fighters:_hit(h.ghost, f, { Damage = c.Damage, Base = c.Base, Growth = c.Growth, Angle = c.Angle, Heavy = true, Fx = "hazard" }, root.Position, dirX, now)
	-- 直前に なぐった 人の KO に する（仕掛けに うばわれない）
	f.lastHitBy, f.lastHitAt = by, at
	if rb and rb.dmgBy then
		rb.dmgBy[h.ghost] = nil
	end
end

function HazardService:_run(m: any, h: any, now: number, last: number)
	local c = h.c
	if now < h.at then
		return
	end
	local att = h.ghost or ghost(m, c)
	h.ghost = att
	for _, f in m.fighters do
		local root = not h.hit[f] and not f.out and not f.dead and self.fighters:rootOf(f)
		if not root or not self.fighters:_canHit(att, f, now) then
			continue
		end
		local p = root.Position - m.center
		local big = f.hurtR or 0
		local w = c.R + B.Radius + big
		local foot, top = p.Y - B.Low - big, p.Y + B.High + big
		if top < 0 and c.Shape ~= "run" then
			continue
		end
		if c.Shape == "run" then
			for i = 1, c.N do
				local x0 = HazardConfig.runX(c, h.half, h.dir, math.max(0, last - h.at), i)
				local x1 = HazardConfig.runX(c, h.half, h.dir, now - h.at, i)
				local y = HazardConfig.hop(x1, h.half)
				if p.X >= math.min(x0, x1) - w and p.X <= math.max(x0, x1) + w and foot <= y + c.H and top >= y then
					self:_strike(m, h, f, h.dir, now)
					break
				end
			end
		else
			for _, x in h.xs do
				if math.abs(p.X - x) <= w and foot <= c.H then
					self:_strike(m, h, f, p.X >= x and 1 or -1, now)
					break
				end
			end
		end
	end
end

-- NPC：あぶない とき（にげる むき, とぶか）
function HazardService:danger(f: any, from: Vector3): (number?, boolean?)
	local m = self.match.byFighter[f]
	local s = m and self.state[m]
	local h = s and s.live
	if not h then
		return nil
	end
	h.sense = h.sense or {}
	if h.sense[f] == nil then
		h.sense[f] = self.rng:NextNumber() < HazardConfig.BotSense
	end
	if not h.sense[f] then
		return nil
	end
	local c, now, x = h.c, self.clock(), from.X - m.center.X
	if c.Shape == "run" then
		for i = 1, c.N do
			local rx = HazardConfig.runX(c, h.half, h.dir, now - h.at, i)
			local gap = (x - rx) * h.dir
			if now >= h.at and gap > 0 and gap < c.R + c.Speed * 0.32 then
				return 0, true
			end
		end
		return nil
	end
	for _, z in h.xs do
		if math.abs(x - z) < c.R + 1.6 then
			local d = x >= z and 1 or -1
			if math.abs(z + d * (c.R + 2)) > h.half - 1 then
				d = -d -- 外へは にげない
			end
			return d, c.R > 6
		end
	end
	return nil
end

function HazardService:tick()
	local now = self.clock()
	for _, m in self.match.matches do
		local s = self.state[m]
		if m.hazards and m.state == "fight" and HazardConfig.get(m.stage.Id) then
			if not s then
				s = { nextAt = now + (m.twist == "trap" and TwistConfig.Trap.First or HazardConfig.First), last = now }
				self.state[m] = s
			end
			-- 奥義の 時間停止の あいだは 仕掛けも とまる
			if now < (self.fighters.freezeUntil[m.slot] or 0) then
				local d = now - s.last
				s.nextAt += d
				if s.live then
					s.live.at += d
					s.live.ends += d
				end
			else
				if s.live then
					self:_run(m, s.live, now, s.last)
					if now >= s.live.ends then
						s.live = nil
						local ev = m.twist == "trap" and TwistConfig.Trap.Every or HazardConfig.Every
						s.nextAt = now + self.rng:NextNumber(ev[1], ev[2])
					end
				elseif now >= s.nextAt and m.endsAt - now > HazardConfig.Clear then
					s.live = self:start(m, now)
				end
			end
			s.last = now
		elseif s and m.state ~= "countdown" then
			self.state[m] = nil
			self:_send(m, { e = "clear" })
		end
	end
end

return HazardService
