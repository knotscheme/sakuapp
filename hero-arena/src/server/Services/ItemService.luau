--!strict
-- 対戦中の アイテム：おとす・ひろう・ききめ。ぜんぶ サーバーが きめる（画面は 見せるだけ）
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local TwistConfig = require(Shared:WaitForChild("Config"):WaitForChild("TwistConfig"))
local ItemConfig = require(Shared:WaitForChild("Config"):WaitForChild("ItemConfig"))
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local Combat = require(Shared:WaitForChild("Combat"))

local ItemService = {}
ItemService.__index = ItemService

-- deps: { net, fighters, match, clock, rng }
function ItemService.new(deps: any)
	return setmetatable({
		net = deps.net,
		fighters = deps.fighters,
		match = deps.match,
		clock = deps.clock or os.clock,
		rng = deps.rng or Random.new(),
		seq = 0,
		state = setmetatable({}, { __mode = "k" }) :: any, -- 試合 → { list, nextAt, rainbowAt }
	}, ItemService)
end

function ItemService:_send(m: any, info: any)
	if self.net then
		self.net:fireList(self.fighters:viewers(m.slot), "Item", info)
	end
end

local function alive(m: any): { any }
	local out = {}
	for _, f in m.fighters do
		if not f.out and not f.dead then
			table.insert(out, f)
		end
	end
	return out
end

-- いちばん まけて いる 人（ストックが 少ない → ％が 高い）
local function behind(list: { any }): any
	local best = nil
	for _, f in list do
		if f.giant then
			continue -- 巨大の 役には 助けは いらない
		end
		if not best or (f.stocks or 0) < (best.stocks or 0) or ((f.stocks or 0) == (best.stocks or 0) and f.pct > best.pct) then
			best = f
		end
	end
	return best
end

-- おちる 場所（中心から）：x と、その x の どれかの 足場の 高さ
function ItemService:_spot(m: any, kind: string): (number, number)
	local st, r = m.stage, self.rng
	local half = st.Main.W / 2 - 5
	if kind == "rainbow" then
		return r:NextNumber(-half * 0.35, half * 0.35), 0
	end
	local x = r:NextNumber(-half, half)
	local low = behind(alive(m))
	local root = low and self.fighters:rootOf(low)
	if root and r:NextNumber() < ItemConfig.Help then
		x = math.clamp(root.Position.X - m.center.X + r:NextNumber(-9, 9), -half, half)
	end
	local ys = { 0 }
	for _, s in st.Soft or {} do
		if math.abs(x - s.X) <= s.W / 2 - 1.5 then
			table.insert(ys, s.Y)
		end
	end
	return x, ys[r:NextInteger(1, #ys)]
end

function ItemService:drop(m: any, kind: string, x: number?, y: number?): any
	local s, now = self:_state(m), self.clock()
	local K = ItemConfig.get(kind)
	if not x or not y then
		x, y = self:_spot(m, kind)
	end
	self.seq += 1
	local land = now + ItemConfig.Warn + ItemConfig.Fall
	local d = { id = self.seq, kind = kind, x = x, y = y, land = land, die = land + (kind == "rainbow" and ItemConfig.RainbowLife or ItemConfig.Life), hp = K.Hp, hits = setmetatable({}, { __mode = "k" }) }
	s.list[d.id] = d
	self:_send(m, { e = "drop", id = d.id, k = kind, pos = m.center + Vector3.new(x :: number, y :: number, 0), warn = ItemConfig.Warn, fall = ItemConfig.Fall, life = d.die - land })
	return d
end

function ItemService:_state(m: any): any
	local s = self.state[m]
	if not s then
		local now = self.clock()
		local len = math.max(0, m.endsAt - now)
		local R = ItemConfig.RainbowAt
		s = { list = {}, nextAt = now + (m.twist == "item" and TwistConfig.Item.First or ItemConfig.First), rainbowAt = now + len * self.rng:NextNumber(R[1], R[2]) }
		self.state[m] = s
	end
	return s
end

----------------------------------------------------------------- ききめ
function ItemService:apply(m: any, f: any, kind: string)
	local K, now = ItemConfig.get(kind), self.clock()
	local fa, hit = f :: any, nil
	if kind == "heal" then
		f.pct = math.max(0, f.pct - K.Heal)
		if fa.giant and fa.raidBoss and fa.raidBoss.hp > 0 then
			fa.raidBoss.hp = math.min(fa.raidBoss.maxHp, fa.raidBoss.hp + K.Heal) -- 巨大戦：巨大は HP が もどる
		end
	elseif kind == "power" or kind == "speed" then
		-- 強化は 重ねない：あたらしい ほうに かわる
		fa.itPower, fa.itSpeed = nil, nil
		fa[kind == "power" and "itPower" or "itSpeed"] = now + K.Time
	elseif kind == "shield" then
		fa.itShield = true
	elseif kind == "bomb" then
		fa.itBomb = true
	elseif kind == "charge" then
		f.meter = math.min(JobConfig.Ult.Max, f.meter + K.Meter)
	elseif kind == "slow" then
		hit = {}
		for _, o in alive(m) do
			if o ~= f and not (o.team ~= nil and o.team == f.team) then
				(o :: any).slowUntil = math.max((o :: any).slowUntil or 0, now + K.Time)
				table.insert(hit, o.id)
			end
		end
	elseif kind == "rainbow" then
		self.fighters:itemPower(f, K.Time)
	end
	self.fighters:markDirty(f.arena)
	return hit
end

function ItemService:_give(m: any, d: any, f: any)
	self:_state(m).list[d.id] = nil
	local hit = self:apply(m, f, d.kind)
	self:_send(m, { e = "got", id = d.id, k = d.kind, by = f.id, hit = hit, dur = hit and ItemConfig.get("slow").Time or nil })
end

-- 攻撃が 虹色カプセルに 当たったか（FighterService の extraHit から）
function ItemService:strike(att: any, c: Vector3, r: number, mv: any, now: number, hitSet: any): boolean
	local m = self.match.byFighter[att]
	local s = m and m.state == "fight" and self.state[m]
	if not s then
		return false
	end
	for _, d in s.list do
		if d.kind == "rainbow" and now >= d.land and not (hitSet and hitSet[d]) then
			local at = m.center + Vector3.new(d.x, d.y + 2.4, 0)
			if Combat.touches(c, r + 0.9, at) then
				if hitSet then
					hitSet[d] = true
				end
				d.hp -= mv.Damage
				if d.hp <= 0 then
					self:_give(m, d, att)
				else
					self:_send(m, { e = "hp", id = d.id, hp = d.hp / ItemConfig.get("rainbow").Hp })
				end
				return true
			end
		end
	end
	return false
end

-- NPC が 取りに いく もの（人より すこし おそく 気づく）
function ItemService:goal(f: any, from: Vector3): any
	local m = self.match.byFighter[f]
	local s = m and m.state == "fight" and self.state[m]
	if not s then
		return nil
	end
	local now, best, bd = self.clock(), nil, 24
	for _, d in s.list do
		if now >= d.land + 1.2 then
			local at = m.center + Vector3.new(d.x, d.y + 3, 0)
			local n = (at - from).Magnitude
			if n < bd then
				best, bd = { pos = at, hit = d.kind == "rainbow" }, n
			end
		end
	end
	return best
end

----------------------------------------------------------------- 0.1秒ごと
function ItemService:tick()
	local now = self.clock()
	for _, m in self.match.matches do
		if m.items and m.state == "fight" then
			self:_step(m, now)
		elseif self.state[m] and m.state ~= "countdown" then
			self.state[m] = nil
			self:_send(m, { e = "clear" })
		end
	end
end

function ItemService:_step(m: any, now: number)
	local s = self:_state(m)
	local who = alive(m)
	local n = 0
	for id, d in s.list do
		if now >= d.die then
			s.list[id] = nil
			self:_send(m, { e = "end", id = id })
			continue
		end
		n += 1
		if now < d.land or d.kind == "rainbow" then
			continue
		end
		local best, near = nil, math.huge
		for _, f in who do
			local root = not f.frozen and self.fighters:rootOf(f)
			if root then
				local p = root.Position - m.center
				local dx = math.abs(p.X - d.x)
				if dx <= ItemConfig.Reach.X and math.abs(p.Y - d.y - 2.8 - (f.giant and 3 or 0)) <= ItemConfig.Reach.Y and dx < near then
					best, near = f, dx
				end
			end
		end
		if best then
			self:_give(m, d, best)
			n -= 1
		end
	end
	-- 虹色カプセル：1試合に 1回。さいごの 1対1（どちらも のこり 1つ）では 出さない
	if s.rainbowAt and now >= s.rainbowAt then
		local left, last = 0, true
		for _, f in m.fighters do
			if not f.out then
				left += 1
				last = last and (f.stocks or 1) <= 1
			end
		end
		s.rainbowAt = nil
		if not (left <= 2 and last) then
			self:drop(m, "rainbow")
		end
	end
	if now >= s.nextAt then
		local lots = m.twist == "item" and TwistConfig.Item or nil -- 今日のルール「アイテム大量」
		s.nextAt = now + (lots and lots.Every or ItemConfig.Every)
		if n < (lots and lots.Max or ItemConfig.Max) and #who > 0 then
			self:drop(m, ItemConfig.pick(self.rng:NextNumber()))
		end
	end
end

return ItemService
