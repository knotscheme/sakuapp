--!strict
-- ロビーに おちて いる コイン・ダイヤ。場所と「ひろった」は サーバーが きめる（画面は 見せるだけ）
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local DropConfig = require(Shared:WaitForChild("Config"):WaitForChild("DropConfig"))

local DropService = {}
DropService.__index = DropService

-- deps: { net, data, fighters, center, stage, clock, now, rng }
function DropService.new(deps: any)
	return setmetatable({
		net = deps.net,
		data = deps.data,
		fighters = deps.fighters,
		center = deps.center,
		stage = deps.stage,
		clock = deps.clock or os.clock,
		now = deps.now or os.time,
		rng = deps.rng or Random.new(),
		list = {} :: { [number]: any },
		seq = 0,
		told = setmetatable({}, { __mode = "k" }) :: any, -- 上限の おしらせは 1日 1回
	}, DropService)
end

-- その 場所の ゆか（below より 下で いちばん 上）。center からの 高さ
function DropService:_floor(x: number, below: number): number
	local y = 0
	for _, s in self.stage.Soft or {} do
		if math.abs(x - s.X) <= s.W / 2 and s.Y <= below and s.Y > y then
			y = s.Y
		end
	end
	return y
end

-- items: { { kind, x0, y0, x, wait, fall } }（center から）
function DropService:_put(items: { any })
	local out, t = {}, self.clock()
	for _, it in items do
		self.seq += 1
		local K = DropConfig.Kinds[it.kind]
		local y = self:_floor(it.x, it.y0 + 0.5)
		local d = { id = self.seq, kind = it.kind, x = it.x, y = y, x0 = it.x0, y0 = it.y0, fall = it.fall, pop = it.pop, land = t + it.wait + it.fall, die = t + it.wait + it.fall + K.Life }
		self.list[d.id] = d
		table.insert(out, { d.id, K.Item, it.x0, it.y0, it.x, y, it.wait, it.fall, K.Life, it.pop and 1 or 0 })
		if #out >= 150 then
			self.net:fireAll("Drops", out)
			out = {}
		end
	end
	if #out > 0 then
		self.net:fireAll("Drops", out)
	end
end

-- とちゅうで 入った 人にも、いまの 雨を 見せる
function DropService:sendTo(plr: any)
	local out, t = {}, self.clock()
	for id, d in self.list do
		if d.die - t > 0.5 and #out < 150 then
			local K = DropConfig.Kinds[d.kind]
			table.insert(out, { id, K.Item, d.x0, d.y0, d.x, d.y, d.land - d.fall - t, d.fall, K.Life, d.pop and 1 or 0 })
		end
	end
	if #out > 0 then
		self.net:fire(plr, "Drops", out)
	end
end

-- 上限の おしらせ「コイン500個獲得済み、本日の上限に達しました」
function DropService:tell(plr: any, p: any, kind: string, force: boolean?): boolean
	local K, now = DropConfig.Kinds[kind], self.now()
	if DropConfig.today(p.Drop, kind, now) < K.Cap then
		return false
	end
	local mine = self.told[p] or {}
	self.told[p] = mine
	if force or mine[kind] ~= DropConfig.day(now) then
		mine[kind] = DropConfig.day(now)
		self.net:fire(plr, "Notice", { fmt = K.Item == "dia" and "ダイヤ%d個獲得済み、本日の上限に達しました" or "コイン%d個獲得済み、本日の上限に達しました", args = { K.Cap }, icon = K.Item })
	end
	return true
end

function DropService:rain(kind: string, people: number, secs: number?): number
	local K, r = DropConfig.Kinds[kind], self.rng
	local time = secs or DropConfig.RainTime
	local n = math.floor(math.min(K.Max, K.Base + K.Per * people) * time / DropConfig.RainTime + 0.5)
	local items = {}
	for _ = 1, n do
		local x = r:NextNumber(-DropConfig.Wide, DropConfig.Wide)
		table.insert(items, { kind = kind, x0 = x, y0 = 46, x = x, wait = r:NextNumber(0, time), fall = r:NextNumber(1.3, 2) })
	end
	self:_put(items)
	return n
end

-- 管理者に 当たった：2〜3まい とびちる
function DropService:burst(at: Vector3)
	local r, items = self.rng, {}
	local p = at - self.center
	local half = self.stage.Main.W / 2 - 2
	for _ = 1, r:NextInteger(2, 3) do
		table.insert(items, { kind = "hit", x0 = p.X, y0 = math.max(p.Y, 1), x = math.clamp(p.X + r:NextNumber(-7, 7), -half, half), wait = 0, fall = r:NextNumber(0.45, 0.65), pop = true })
	end
	self:_put(items)
end

-- ときどき よぶ：ひろう・きえる
function DropService:tick()
	if next(self.list) == nil then
		return
	end
	local t, got = self.clock(), {}
	local who = {}
	for plr, f in self.fighters.byPlayer do
		if f.arena == "lobby" and not f.isBot and not f.dead then
			local root = self.fighters:rootOf(f)
			local p = root and self.data:get(plr)
			if p then
				table.insert(who, { plr = plr, p = p, at = root.Position - self.center })
			end
		end
	end
	local R = DropConfig.Reach
	for id, d in self.list do
		if t >= d.die then
			self.list[id] = nil
			continue
		elseif t < d.land then
			continue
		end
		-- いちばん 近い 人が ひろう（上限の 人は のぞく）
		local best, near = nil, math.huge
		for _, w in who do
			local dx = math.abs(w.at.X - d.x)
			if dx <= R.X and math.abs(w.at.Y - d.y - 3) <= R.Y and dx < near and not self:tell(w.plr, w.p, d.kind) then
				best, near = w, dx
			end
		end
		if best then
			local n = DropConfig.take(best.p, d.kind, self.now())
			if n > 0 then
				self.list[id] = nil
				best.n = (best.n or 0) + 1
				table.insert(got, { id, best.plr.UserId, n })
				self:tell(best.plr, best.p, d.kind) -- ちょうど 上限に なった
			end
		end
	end
	for _, w in who do
		if w.n then
			self.data:markDirty(w.plr)
			self.net:fire(w.plr, "ProfileChanged", { Coins = w.p.Coins, Diamonds = w.p.Diamonds, Drop = w.p.Drop })
		end
	end
	if #got > 0 then
		self.net:fireAll("DropGot", got)
	end
end

return DropService
