--!strict
-- 跳ぶ・よじ登る・背に乗る。相手を選ばない共通の仕組み
--   大きな妖怪：Config の mobs.<名>.climb に、脚の登り筋と背の道を書けば、同じ動きで登れる（大獅子が手本）
--   はしご・崖：{ base = 足元, top = 上の縁, face = 面へ向かう向き(水平) } を Climb.ladders に入れる
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C, Rules = require(Shared.Config), require(Shared.Rules)
local Fx = require(script.Parent:WaitForChild("Fx"))
local M = C.M
local FOOT = 2.8 -- 体の中心から足元まで（stud）
local UP = Vector3.yAxis
local J = { up = 30, pull = 92, wind = 0.095, run = 0.035 } -- 踏み切りの速さ、重さを減らす分（ふわりと跳ばせる）、その場で沈み込む秒数、駆けながら踏み切る秒数
local T0, T1 = 0.10, 0.66 -- 跳ぶ動きの、足が離れる時と着く時（tools/motion.py の JT0, JT1 と同じ）
local STEP, GAP = 1.165, 0.31 -- 手足が一巡りする高さ(m)、面と体の間(m)。tools/motion.py の climb と同じ
local MANTLE = 0.8
local Climb: any = { ladders = {} :: { any } }
Climb.__index = Climb
local function flat(v: Vector3): Vector3 local f = Vector3.new(v.X, 0, v.Z); return f.Magnitude > 1e-3 and f.Unit or Vector3.zAxis end
local function ease(u: number): number u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end

---------------------------------------------------------------- 登る相手
-- 骨に付いた点。o: 休みの姿勢での位置（大きさ1の時の m）
local rests: { [string]: any } = {}
local function rest(kind: string, bone: string): Vector3
	local r = rests[kind]
	if not r then
		local info = require(Shared.Motion[kind])
		r = {}
		for i, n in info.names do r[n] = Vector3.new(info.rest[i][1], info.rest[i][2], info.rest[i][3]) end
		rests[kind] = r
	end
	return r[bone]
end
local function pin(m: any, bone: string, o: Vector3): (Vector3, CFrame)
	local cf = m.p:at(bone)
	return cf * ((o - rest(m.def.like or m.kind, bone)) * m.p.m), cf
end
-- 登り筋 i の折れ線。{ 点, 面の外向き } の並び
local function rail(src: any, i: number): { { Vector3 } }
	if src.base then local n = -flat(src.face); return { { src.base, n }, { src.top, n } } end
	local d = src.def.climb
	local g = d.legs[math.ceil(i / 2)]
	local side = i % 2 == 1 and -1 or 1 -- 左の脚は −X
	local out = {}
	for k, q in g.at do
		local p, cf = pin(src, (string.gsub(q[1], "*", side < 0 and "L" or "R")), Vector3.new(side * q[2], q[3], q[4]))
		out[k] = { p, cf:VectorToWorldSpace(Vector3.new(side * (q[5] or 1), q[6] or 0, 0)).Unit }
	end
	return out
end
local function along(line: { { Vector3 } }, d: number): (Vector3, Vector3, Vector3, number) -- 点, 外向き, 上る向き, 全長
	local sum, p, n, t = 0, line[1][1], line[1][2], UP
	for i = 1, #line - 1 do
		local v = line[i + 1][1] - line[i][1]
		local l = math.max(v.Magnitude, 0.01)
		if d >= sum then
			local u = math.clamp((d - sum) / l, 0, 1)
			p, n, t = line[i][1] + v * u, line[i][2]:Lerp(line[i + 1][2], u).Unit, v / l
		end
		sum += l
	end
	return p, n, t, sum
end
-- 背の道。k: 何番目の節か（小数）
local function spine(m: any, k: number): (Vector3, Vector3, number, number) -- 点, 頭への向き, 半分の幅(stud), この節の長さ
	local b = m.def.climb.back
	local i = math.clamp(math.floor(k), 1, #b - 1)
	local u = math.clamp(k - i, 0, 1)
	local p0 = pin(m, b[i][1], Vector3.new(0, b[i][2], b[i][3]))
	local p1 = pin(m, b[i + 1][1], Vector3.new(0, b[i + 1][2], b[i + 1][3]))
	local v = p1 - p0
	return p0 + v * u, flat(v), (b[i][4] + (b[i + 1][4] - b[i][4]) * u) * m.p.m, math.max(0.5, Vector3.new(v.X, 0, v.Z).Magnitude)
end

---------------------------------------------------------------- 一人ぶん
function Climb.new(): any return setmetatable({ hop = 0 }, Climb) end
function Climb.top(self: any): boolean return self.ride ~= nil and self.ride.on == "top" end
function Climb.head(self: any): boolean return self:top() and self.ride.k >= self.ride.src.def.climb.head end
-- 手足がふさがっているか（登っている・宙にいる）
function Climb.busy(self: any): boolean return self.air ~= nil and not self.air.land or self.ride ~= nil and self.ride.on ~= "top" end
-- 地を這う衝撃波を、跳び越えているか
function Climb.over(self: any): boolean local a = self.air; return a ~= nil and not a.land and a.t > (a.wind or 0) + 0.02 end
-- 手の届く登り筋：相手, 何本目, そこまでの長さ
function Climb.near(self: any, p: Vector3, mobs: any?): (any, number, number)
	local best, bs, bi, bd = 1e9, nil :: any, 0, 0
	for _, l in Climb.ladders do
		for _, e in { { l.base, 0 }, { l.top, (l.top - l.base).Magnitude } } do
			local v = p - Vector3.new(0, FOOT, 0) - e[1]
			local d = Vector3.new(v.X, 0, v.Z).Magnitude
			if d < 1.5 * M and math.abs(v.Y) < 1.2 * M and d < best then best, bs, bi, bd = d, l, 1, e[2] end
		end
	end
	for _, m in mobs or {} do
		local c = m.def.climb
		if not c or not m.alive or m.over or not m.top then continue end
		for i = 1, #c.legs * 2 do
			local q = rail(m, i)
			local v = p - q[1][1]
			local d = Vector3.new(v.X, 0, v.Z).Magnitude
			if d < c.grab * M and math.abs(v.Y) < 4 * M and d < best then best, bs, bi, bd = d, m, i, 0 end
		end
	end
	return bs, bi, bd
end
local function loose(self: any, r: BasePart, h: Humanoid, v: Vector3)
	self.ride = nil
	h.PlatformStand = false
	h:ChangeState(Enum.HumanoidStateType.Freefall)
	local _, y = r.CFrame:ToOrientation()
	r.CFrame = CFrame.new(r.Position) * CFrame.Angles(0, y, 0)
	r.AssemblyLinearVelocity, r.AssemblyAngularVelocity = v, Vector3.zero
	self.air = { t = 0.2, sent = true, drop = true }
end
-- 自分から飛び降りる
function Climb.off(self: any, r: BasePart, h: Humanoid, dir: Vector3?)
	local q = self.ride
	if not q then return end
	local out = q.n or r.CFrame.RightVector
	local d = dir and dir.Magnitude > 0.1 and dir.Unit or q.on == "top" and (q.w >= 0 and q.right or -q.right) or flat(out)
	loose(self, r, h, d * (q.on == "top" and 26 or 13) + UP * (q.on == "top" and 26 or 6))
	Fx.sound("dodge", r, 0.5)
end
-- 振り落とされる
function Climb.throw(self: any, r: BasePart, h: Humanoid, dir: Vector3)
	loose(self, r, h, flat(dir) * 40 + UP * 40)
end
-- 「跳」を押した。返り値：何が起きたか
function Climb.press(self: any, r: BasePart, h: Humanoid, mobs: any?): string?
	local q = self.ride
	if q then
		if q.on == "top" then self:off(r, h, h.MoveDirection); return "off" end
		if q.on == "leg" and (q.rush or 0) <= 0 then q.rush = 0.30; Fx.sound("rustle", r, 0.7); return "rush" end
		return nil
	end
	if r.Anchored or self.air and not (self.air.land and self.air.land > 0.12) and not (self.air.drop and self.air.t > 0.35) then return nil end
	local src, i, d = self:near(r.Position, mobs)
	if src then
		self.air = nil
		self.ride = { src = src, i = i, d = d, on = "leg", t = 0, rush = 0, from = r.CFrame, mob = src.def ~= nil }
		h.PlatformStand = true
		Fx.sound("rustle", r, 0.9)
		return "grab"
	end
	if self.air and not self.air.land or h.FloorMaterial == Enum.Material.Air then return nil end
	local v = r.AssemblyLinearVelocity
	local run = Vector3.new(v.X, 0, v.Z).Magnitude > 1.5 * M or h.MoveDirection.Magnitude > 0.5 and v.Magnitude > 0.8 * M -- 動いている時は、駆ける一歩のまま跳ぶ
	self.air = { t = 0, run = run, wind = run and J.run or J.wind }
	Fx.sound("dodge", r, run and 0.22 or 0.3)
	return "jump"
end
-- 毎コマ。before: 太刀の踏み込みなどで体が動く前の位置。返り値：いま起きた事（"top" 背へ上がった, "lost" 相手が消えた）
function Climb.step(self: any, r: BasePart, h: Humanoid, dt: number, before: Vector3?): string?
	local a = self.air
	if a then
		a.t += dt
		local v0 = r.AssemblyLinearVelocity
		a.vy, a.sp, a.go = v0.Y, Vector3.new(v0.X, 0, v0.Z).Magnitude / M, h.MoveDirection.Magnitude > 0.1
		if not a.sent and a.t >= a.wind then
			a.sent = true
			h:ChangeState(Enum.HumanoidStateType.Freefall)
			local v = r.AssemblyLinearVelocity
			r.AssemblyLinearVelocity = Vector3.new(v.X, J.up, v.Z)
			a.vy = J.up
		elseif a.land then
			a.land += dt
			if a.land > 0.44 or a.land > (a.run and not self.drawn and 0 or 0.1) and a.go then self.air = nil end
		elseif a.sent then
			if not a.drop then r.AssemblyLinearVelocity += UP * J.pull * dt end
			if a.t > 0.3 and (h.FloorMaterial ~= Enum.Material.Air and r.AssemblyLinearVelocity.Y < 4 or a.t > 4) then
				a.land = 0
				if a.drop or not a.go then Fx.dust(r.Position - Vector3.new(0, FOOT - 0.1, 0), a.drop and 0.6 or 0.16) end -- 土は、強く降りた時だけ立つ
				Fx.sound("rustle", r, 0.45); Fx.sound(Fx.floor(r.Position), r, 0.7, 0.85)
				if a.drop then Fx.sound(Fx.floor(r.Position), r, 0.9, 0.8); Fx.hit(0.35) end
			end
		end
	end
	local q = self.ride
	if not q then return nil end
	local src, m = q.src, q.mob and q.src or nil
	if m and (not m.alive or m.over or not m.p.model.Parent) then self:off(r, h); return "lost" end
	q.t += dt
	r.AssemblyLinearVelocity, r.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	local dir = h.MoveDirection
	if q.on == "leg" then
		local line = rail(src, q.i)
		local _, n0, _, full = along(line, q.d)
		local want = -dir:Dot(flat(n0))
		local go = m and (want < -0.5 and -1 or 1) or (want > 0.25 and 1 or want < -0.25 and -1 or 0) -- 生き物の脚は、つかめば自分から登り続ける
		q.rush = math.max(0, (q.rush or 0) - dt)
		if q.t < 0.18 then go = 0 end
		q.d += (q.rush > 0 and go >= 0 and 7.5 or go * 2.7) * M * dt
		if q.d < -0.05 * M and go < 0 then self:off(r, h); return "off" end
		q.d = math.max(q.d, 0)
		local p, n, t = along(line, q.d)
		q.n = n
		local feet = p + n * GAP * M
		local look = -n
		local up = (t - look * t:Dot(look)).Unit
		local cf = CFrame.fromMatrix(feet, look:Cross(up).Unit, up)
		q.cf = cf
		r.CFrame = q.from:Lerp(cf * CFrame.new(0, FOOT, 0), ease(q.t / 0.18))
		q.beat = (q.beat or 0) + math.abs(go) * dt * (q.rush > 0 and 2 or 1)
		if q.beat > 0.24 then q.beat = 0; Fx.sound("rustle", r, 0.35, 0.9 + math.random() * 0.2) end
		if q.d >= full - 0.95 * M then q.on, q.t, q.from = "mantle", 0, cf; Fx.sound("rustle", r, 0.8) end
		return nil
	end
	if q.on == "mantle" then
		local u = q.t / MANTLE
		local goal: CFrame
		if m then
			q.k = m.def.climb.legs[math.ceil(q.i / 2)].join
			local p, f, half = spine(m, q.k)
			local right = f:Cross(UP)
			q.w = (q.i % 2 == 1 and -1 or 1) * half * 0.7
			goal = CFrame.lookAlong(p + right * q.w, -right * math.sign(q.w))
		else goal = CFrame.lookAlong(src.top + flat(src.face) * 0.5 * M, flat(src.face)) end
		local rise, go = ease(q.t / 0.45), ease((q.t - 0.2) / 0.5)
		local a0, b0 = q.from.Position, goal.Position
		local at = Vector3.new(a0.X + (b0.X - a0.X) * go, a0.Y + (b0.Y - a0.Y) * rise, a0.Z + (b0.Z - a0.Z) * go)
		r.CFrame = CFrame.new(at) * q.from.Rotation:Lerp(goal.Rotation, ease(q.t / 0.35)) * CFrame.new(0, FOOT, 0)
		if u >= 1 then
			if not m then self.ride = nil; h.PlatformStand = false; h:ChangeState(Enum.HumanoidStateType.Running); return "stand" end
			q.on, q.t, q.place, q.yaw = "top", 0, r.Position, select(2, m.cf:ToOrientation())
			return "top"
		end
		return nil
	end
	-- 背の上：前後は頭と尾、左右は背の幅の中だけ
	local p, f, half, len = spine(m, q.k)
	local right = f:Cross(UP)
	local move = dir * (q.pace or C.player.run * 0.85) * M * dt
	if q.still then move = Vector3.zero end
	if before then local v = r.Position - before; move += Vector3.new(v.X, 0, v.Z) end -- 斬る時の踏み込み
	q.v = move.Magnitude / math.max(dt, 1e-3) / M
	q.k = math.clamp(q.k + move:Dot(f) / len, 1, #m.def.climb.back)
	q.w = math.clamp(q.w + move:Dot(right), -half, half)
	p, f, half = spine(m, q.k)
	right = f:Cross(UP)
	q.right = right
	local _, y = r.CFrame:ToOrientation()
	local _, my = m.cf:ToOrientation()
	y += Rules.wrap(my - q.yaw) -- 相手が向きを変えたら、一緒に回る
	q.turned = Rules.wrap(my - q.yaw)
	q.yaw = my
	local roll = (q.w / math.max(half, 0.1)) ^ 2
	r.CFrame = CFrame.new(p + right * q.w + UP * (FOOT - roll * 0.035 * m.p.m)) * CFrame.Angles(0, y, 0)
	return nil
end

---------------------------------------------------------------- 見せ方
-- 宙にいる・登っている間の体。返り値：足だけ差し替える時の指定, 体の動きを決めたか
function Climb.pose(self: any, p: any, drawn: boolean): (any, boolean)
	local q, a = self.ride, self.air
	if q and q.on == "leg" then
		p:play("climb", { fade = 0.16, speed = 0 })
		p.time = (q.d / M / STEP) % 1
		return nil, true
	elseif q and q.on == "mantle" then
		p:play("mantle", { fade = 0.1, speed = 0 })
		p.time = math.min(q.t, MANTLE)
		return nil, true
	elseif q and q.cling and not drawn then
		p:play("cling", { fade = 0.14, speed = 1 })
		return nil, true
	elseif a then
		self.drawn = drawn
		if not a.clip then -- 走りの、いま浮いている足から選ぶ。足が入れ替わらず、一歩が伸びたように見える
			local n = p.name
			local f = (n == "run" and p.time / 0.6 or n == "brisk" and p.time / 0.8 or p.legN == "run" and (p.legT or 0) / 0.6 or 0.8) % 1
			a.clip = a.run and (f >= 0.5 and "boundR" or "boundL") or "jump"
		end
		-- 上がる速さから、宙のどこにいるかを決める（高い所から落ちる時は、着く手前の形で待つ）
		a.u = math.max(a.u or 0, a.drop and math.clamp(a.t * 1.6, 0, 1) or a.t < (a.wind or 0) and 0 or math.clamp((J.up - (a.vy or 0)) / (2 * J.up), 0, 1))
		local t = a.t < (a.wind or 0) and T0 * a.t / a.wind or T0 + (T1 - T0) * a.u * 0.97
		if a.land then
			if a.run and a.go and not drawn then -- 着いた足から、そのまま駆け続ける
				local k = (a.sp or 0) > 3.7 and "run" or "brisk"
				p:play(k, { from = a.clip == "boundR" and 0 or k == "run" and 0.3 or 0.4, restart = true, fade = 0.1 })
				return nil, true
			end
			if a.clip ~= "jump" and not drawn then a.clip = "jump" end -- 駆けて跳んで、着いて止まる
			t = math.min(T1 + a.land, a.clip == "jump" and 1.1 or 0.76)
		end
		if drawn then return { name = a.clip, time = t, yaw = 0, w = a.land and math.clamp(1 - a.land / (a.go and 0.12 or 0.4), 0, 1) or math.min(1, a.t / 0.05) }, true end
		if p.name ~= a.clip then p:play(a.clip, { fade = a.land and 0.12 or a.run and 0.09 or 0.06, speed = 0 }) end
		p.time = t
		return nil, true
	end
	return nil, false
end
-- ほかの狩人：届いた位置と速さから、同じ姿を出す。o: 相手ごとの覚え書き
function Climb.other(o: any, p: any, q: BasePart, perch: string?, drawn: boolean, dt: number): (any, boolean)
	local vy = q.AssemblyLinearVelocity.Y
	local s = o.climb
	if not s then s = Climb.new(); o.climb = s end
	if perch == "leg" then
		s.air = nil
		local y = q.Position.Y
		s.ride = s.ride or { on = "leg", d = 0 }
		s.ride.d += math.clamp(y - (s.y or y), -1, 1)
		s.y = y
		return s:pose(p, false)
	end
	s.ride, s.y = nil, nil
	if perch then return nil, false end
	local a = s.air
	if not a then
		local v = q.AssemblyLinearVelocity
		if vy > 16 then s.air = { t = 0, wind = 0, run = Vector3.new(v.X, 0, v.Z).Magnitude > 1.5 * M } end
	else
		a.t += dt
		local v = q.AssemblyLinearVelocity
		a.vy, a.sp = v.Y, Vector3.new(v.X, 0, v.Z).Magnitude / M
		a.go = a.sp > 1
		if a.land then a.land += dt; if a.land > (a.go and (a.run and not drawn and 0 or 0.1) or 0.4) then s.air = nil end
		elseif a.t > 0.3 and math.abs(vy) < 3 then a.land = 0 end
	end
	return s:pose(p, drawn)
end
return Climb
