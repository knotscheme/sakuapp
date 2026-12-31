--!strict
--!native
-- 陽子の髪の流れ。tools/yoko_kami.py と同じ式（動きは利用者が決定済み。強さを変えない）。表は tools/yoko_kami_dasu.py が書く。
-- 骨ごとの表は shared/Nagares。体の動きは止まった場所からの差で解き、走る速さは風として当てる
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local FU = { 1, 0.7, 0.4 } -- 節の先と真ん中で体に当てる
local TARE, TARE_Y = { 0.3, 0.6, 0.8, 0.92, 1 }, { 0.75, 0.9, 1, 1, 1 }
local OYA, FAST = 0.18, 9 -- 親の節につられる割合、風として当てる速さの上限（m/s）
local function unit(v: Vector3): Vector3 local m = v.Magnitude; return m > 1e-6 and v / m or Vector3.new(0, -1, 0) end
local function between(a: Vector3, b: Vector3): CFrame
	local c = a:Cross(b)
	local s = c.Magnitude
	return s > 1e-6 and CFrame.fromAxisAngle(c / s, math.atan2(s, a:Dot(b))) or CFrame.identity
end
-- 衣装ごとの表から、その衣装を着た時の髪を作る
local function make(D: any): any
	local Nagare = {}
	Nagare.__index = Nagare
	local grid: { number }
	local NX, NY, NZ = D.size[1], D.size[2], D.size[3]
	local function decode()
		grid = table.create(NX * NY * NZ, 0)
		local function digit(i: number): number local c = string.byte(D.grid, i); return (c == 126 and 92 or c) - 48 end
		for i = 1, #D.grid / 2 do grid[i] = (digit(i * 2 - 1) * 78 + digit(i * 2)) * D.step + D.low end -- 二文字で一つの数
	end
	-- 体の外までの距離と、外向き（どちらも設計図の単位。x は左右同じ）
	local function at(x: number, y: number, z: number): (number, number, number, number)
		local side = x < 0 and -1 or 1
		local a, b, c = (x * side - D.from[1]) / D.cell, (y - D.from[2]) / D.cell, (z - D.from[3]) / D.cell
		if a < 0 or b < 0 or c < 0 or a > NX - 1.1 or b > NY - 1.1 or c > NZ - 1.1 then return 99, 0, 0, 0 end
		local i, j, k = math.floor(a), math.floor(b), math.floor(c)
		local f, g, h = a - i, b - j, c - k
		local n = (i * NY + j) * NZ + k + 1
		local dy, dx = NZ, NY * NZ
		local p000, p001, p010, p011 = grid[n], grid[n + 1], grid[n + dy], grid[n + dy + 1]
		local p100, p101, p110, p111 = grid[n + dx], grid[n + dx + 1], grid[n + dx + dy], grid[n + dx + dy + 1]
		local q00, q01, q10, q11 = p000 + (p001 - p000) * h, p010 + (p011 - p010) * h, p100 + (p101 - p100) * h, p110 + (p111 - p110) * h
		local r0, r1 = q00 + (q01 - q00) * g, q10 + (q11 - q10) * g
		local vz = ((p001 - p000) * (1 - g) + (p011 - p010) * g) * (1 - f) + ((p101 - p100) * (1 - g) + (p111 - p110) * g) * f
		return r0 + (r1 - r0) * f, (r1 - r0) * side, (q01 - q00) * (1 - f) + (q11 - q10) * f, vz
	end
	Nagare.at = function(x: number, y: number, z: number) if not grid then decode() end; return at(x, y, z) end
	-- rest: 骨の休みの位置（stud）, m: 1m の長さ
	function Nagare.new(rest: { [string]: Vector3 }, m: number): any
		if not grid then decode() end
		local u = m / D.unit
		local function pos(p: { number }): Vector3 return Vector3.new(-p[1], p[3], p[2]) * u end
		local self: any = setmetatable({ list = {}, by = {}, u = u, m = m, vel = Vector3.zero, clock = 0, chest = CFrame.new(-rest.Chest), cap = {} }, Nagare)
		for i, c in D.cap do self.cap[i] = { up = c[1], a = pos(c[2]) - rest[c[1]], b = pos(c[3]) - rest[c[1]], r = c[4] * u } end
		local joint = table.clone(rest)
		for i, q in D.bones do
			local a, b = pos(q.a), pos(q.b)
			joint[q.name] = a
			local free = {}
			for j, v in q.free do free[j] = math.min(self.cap[j].r, v * u * 0.985) end
			local o = { name = q.name, up = q.up, off = a - joint[q.up], L = unit(b - a), l = (b - a).Magnitude, k = q.k, c = q.c, ca = math.cos(math.rad(q.lim)), sa = math.sin(math.rad(q.lim)), lv = q.lv + 1, tare = q.yoko and TARE_Y or TARE, of = q.lv > 0 and OYA or 0.5, free = free, near = q.near, suki = q.suki, i = i - 1, x = Vector3.zero, v = Vector3.zero, p = Vector3.zero, rest = {} }
			for j, f in FU do o.rest[j] = a + (b - a) * f end
			self.list[i] = o
			self.by[q.name] = o
		end
		self.pair = {}
		for i, q in D.pair do local a, b = self.by[q[1]], self.by[q[2]]; self.pair[i] = { a, b, pos(D.bones[a.i + 1].b) - pos(D.bones[b.i + 1].b) } end
		return self
	end
	-- 着いた所や場面が変わった所で、揺れを休みへ戻す
	function Nagare.reset(self: any) self.root = nil; self.ready = false end
	-- get(骨) → 体の中での姿勢, put(骨, 姿勢)。wind は確かめる時だけ（決まった速さを当てる）
	function Nagare.step(self: any, dt: number, root: CFrame, get: (string) -> CFrame, put: (string, CFrame) -> (), wind: Vector3?)
		if dt <= 0 and self.ready then for _, o in self.list do put(o.name, o.now) end; return end -- 止めている間は、そのままの形
		dt = math.clamp(dt, 1 / 1000, 0.05)
		local moved = self.root and root.Position - self.root or Vector3.zero
		if not self.root or moved.Magnitude > 6 then self.ready, self.vel, moved = false, Vector3.zero, Vector3.zero end
		self.root = root.Position
		self.vel = self.vel:Lerp(moved / dt, math.min(1, dt * 12))
		local vel = wind or self.vel
		if vel.Magnitude > FAST * self.m then vel = vel.Unit * FAST * self.m end
		self.clock += dt
		local sub = math.max(2, math.floor(dt * 90 + 0.5))
		local h, u, t = dt / sub, self.u, self.clock
		local turn = root.Rotation
		local W: { [string]: CFrame } = { Chest = turn * get("Chest"), Neck = turn * get("Neck"), Head = turn * get("Head") }
		local body = W.Chest * self.chest
		local back = body:Inverse()
		local R2 = W.Head.Rotation
		-- 頭の向きから、体の向きのまま真下へ垂れた向きまでの回り
		local right = W.Chest.RightVector
		local lean = CFrame.Angles(0, math.atan2(-right.Z, right.X), 0) * R2:Inverse()
		local axis, angle = lean:ToAxisAngle()
		local hang: { [any]: { CFrame } } = {}
		for _, T in { TARE, TARE_Y } do local q = {}; for i, v in T do q[i] = (angle > 1e-4 and CFrame.fromAxisAngle(axis, angle * v) or CFrame.identity) * R2 end; hang[T] = q end
		local capA, capE, capD = {}, {}, {}
		for i, c in self.cap do local w = W[c.up]; local a = w * c.a; local e = w * c.b - a; capA[i], capE[i], capD[i] = a, e, e:Dot(e) end
		local first = not self.ready
		self.ready = true
		for _, o in self.list do
			local up = W[o.up]
			local piv, l = up * o.off, o.l
			local hr = hang[o.tare][o.lv]:VectorToWorldSpace(o.L)
			local r = unit(unit(up:VectorToWorldSpace(o.L)) * o.of + hr * (1 - o.of))
			if first then o.x, o.v, o.p = piv + r * l, Vector3.zero, piv end
			local x, v, p0 = o.x, o.v, o.p
			local flow = 1 + 0.55 * math.sin(t * 7.3 + o.i * 0.9) + 0.3 * math.sin(t * 12.1 + o.i * 2.1)
			local force = vel * (-D.wind * flow) - Vector3.new(0, D.weight * u * math.max(0, 0.97 - unit(x - p0):Dot(hr)), 0)
			local damp = math.exp(-o.c * h)
			for s = 1, sub do
				local p = p0:Lerp(piv, s / sub)
				v = (v + (force + (p + r * l - x) * o.k) * h) * damp
				local d = unit(x + v * h - p)
				local q = d:Dot(hr)
				if q < o.ca then d = hr * o.ca + unit(d - hr * q) * o.sa end
				local y = p + d * l
				for i, rr in o.free do -- 首と頭
					local w = y - capA[i]
					w -= capE[i] * math.clamp(w:Dot(capE[i]) / capD[i], 0, 1)
					local g = w.Magnitude
					if g < rr and g > 1e-6 then y = p + unit(y + w / g * (rr - g) - p) * l end
				end
				for i, f in FU do -- 肩・襟・胸。休みの所から動いた分だけ、体から離す
					local e = back * (p + (y - p) * f)
					local g, nx, ny, nz = at(-e.X / u, e.Z / u, e.Y / u)
					if g < o.suki then
						local lm = math.min(o.suki, o.near[i] + 0.3 * (e - o.rest[i]).Magnitude / u)
						if g < lm then y = p + unit(y + body:VectorToWorldSpace(unit(Vector3.new(-nx, nz, ny))) * ((lm - g) * u / f) - p) * l end
					end
				end
				local n = (y - x) / h
				local a, b = n.Magnitude, v.Magnitude
				v = a > b and n * (b / a) or n -- 押し戻しで勢いを付けない
				x = y
			end
			o.x, o.v, o.p = x, v, piv
			local w = between(R2:VectorToWorldSpace(o.L), unit(x - piv)) * R2 + piv
			W[o.name] = w
			o.now = turn:Inverse() * w
			put(o.name, o.now)
		end
		local e = 0.5 * (1 - 0.88 ^ (dt * 30)) -- となりの列と軽く引き合う
		for _, q in self.pair do
			local a, b = q[1], q[2]
			local gap = ((a.x - b.x) - R2:VectorToWorldSpace(q[3])) * e
			a.x -= gap
			b.x += gap
		end
	end
	return Nagare
end
local kept = {} :: { [string]: any }
local Rack = {}
-- skin: 着せ替えの名。その衣装の表（shared/Nagares_名）が無ければ、制服の表
function Rack.of(skin: string?): any
	local at = skin and Shared:FindFirstChild("Nagares_" .. skin)
	local k = at and skin :: string or ""
	kept[k] = kept[k] or make(require(at or Shared:WaitForChild("Nagares")) :: any)
	return kept[k]
end
function Rack.new(rest: any, m: number, skin: string?): any return Rack.of(skin).new(rest, m) end
function Rack.at(x: number, y: number, z: number): (number, number, number, number) return Rack.of().at(x, y, z) end
return Rack
