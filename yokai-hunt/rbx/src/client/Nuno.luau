--!strict
--!native
-- 陽子の布：スカート（ぐるり16列×3節）とスカーフ（左右×2節）の揺れ。tools/yoko_nuno.py と同じ式。表は tools/yoko_nuno_dasu.py が書く。
-- 計算は設計図の単位（x=左, y=後ろ, z=上）で行い、骨へ渡す時だけゲームの向きに直す。使い方は Nagare と同じ
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local D = require(Shared.Nunos) :: any
local Nuno = {}
Nuno.__index = Nuno
local N, H = 16, 3 -- 列と節
local K, C = { 150, 62, 40 }, { 11, 8, 6.5 } -- 戻る強さ・空気の抵抗
local TARE = { 0.35, 0.7, 0.9 } -- 腰が傾いた時に、真下へ垂れる割合
local HINERI = { 0.95, 0.85, 0.72 } -- 腰のひねりに付いて回る割合
local HIRO = { 1.6, 2.4, 3 } -- となりの列との幅の上限
local KAGIRI = { math.rad(84), math.rad(68), math.rad(36) } -- 裾が上へ返らないように
local FU = { 1, 0.66, 0.33 }
local FAST = 9 -- 風として当てる速さの上限（m/s）
local LEG = { { "Thigh", "Shin", 47, 52 }, { "Shin", "Foot", 52, 26 } }
local SIDE = { "L", "R" }
local sqrt, sin, cos, atan2, clamp, max, min = math.sqrt, math.sin, math.cos, math.atan2, math.clamp, math.max, math.min
-- 数の並びは vector（ゲームの Vector3 と同じ物）、回りは三つの列（a, b, c）で持つ。CFrame を通すのは、骨の受け渡しだけ
local V3, dot, cross, mag = vector.create, vector.dot, vector.cross, vector.magnitude
type V = any
type M3 = { a: V, b: V, c: V }
local ZERO = V3(0, 0, 0)
local function unit(v: V): V return v / (mag(v) + 1e-9) end
local function mul(m: M3, v: V): V return m.a * v.X + m.b * v.Y + m.c * v.Z end
local function join(m: M3, n: M3): M3 return { a = mul(m, n.a), b = mul(m, n.b), c = mul(m, n.c) } end
local function spin(t: number): M3 local c, s = cos(t), sin(t); return { a = V3(c, s, 0), b = V3(-s, c, 0), c = V3(0, 0, 1) } end
-- 向き a を b へ回した時の、v の行き先を出す回り
local function between(a: V, b: V): M3
	local w, d = cross(a, b), max(dot(a, b), -0.98)
	local s = mag(w)
	if s < 1e-9 then return spin(0) end
	local n, l = w / s, sqrt(s * s + d * d)
	local co, si = d / l, s / l
	local function f(v: V): V return v * co + cross(n, v) * si + n * (dot(n, v) * (1 - co)) end
	return { a = f(V3(1, 0, 0)), b = f(V3(0, 1, 0)), c = f(V3(0, 0, 1)) }
end
local Z, FLAT = V3(0, 0, 1), V3(1, 1, 0)
local function vec(t: { number }, i: number): V return V3(t[i], t[i + 1], t[i + 2]) end
local X0, LEN, WIDE, DOWN, OUT, TH = {}, {}, {}, {}, {}, {} -- 休みの形
local TURN = {} :: { M3 } -- 休みの向きの逆
for i = 1, N do
	TH[i] = (i - 1) * 2 * math.pi / N
	OUT[i] = V3(sin(TH[i]), -cos(TH[i]), 0)
	X0[i], LEN[i], WIDE[i], DOWN[i] = {}, {}, {}, {}
	for j = 1, H + 1 do X0[i][j] = vec(D.x, ((i - 1) * (H + 1) + j - 1) * 3 + 1) end
	for j = 1, H do
		local n = (i - 1) * H + j
		LEN[i][j], WIDE[i][j], DOWN[i][j] = D.len[n], D.wide[n], X0[i][j + 1] - X0[i][j]
		local t = (n - 1) * 9
		TURN[n] = { a = vec(D.turn, t + 1), b = vec(D.turn, t + 4), c = vec(D.turn, t + 7) } -- 行を列に置く＝逆
	end
end
local J = {} :: { [string]: V }
for k, v in D.joint do J[k] = vec(v, 1) end
local HO, HOM = {}, {} -- 列の外向き（自分・となりとの間）
for i = 1, N do HO[i] = unit(OUT[i]); HOM[i] = unit(OUT[i] + OUT[i % N + 1]) end
-- 設計図の向き ⇔ ゲームの向き（x は裏返り、y と z が入れ替わる）
local S = CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)
local function yawOf(m: M3): number return atan2(m.a.Y, m.a.X) end

-- rest: 使わない（ほかの揺れ物と同じ呼び方にするため）, m: 1m の長さ
function Nuno.new(_rest: any, m: number): any
	local self: any = setmetatable({ u = m / D.unit, m = m, vel = Vector3.zero, clock = 0, x = table.create(N), v = table.create(N), p = table.create(N), s = {}, now = {} }, Nuno)
	for k, q in D.scarf do
		local a, b, c = vec(q, 1), vec(q, 4), vec(q, 7)
		self.s[k] = { { a = a, d = unit(b - a), l = mag(b - a), name = k .. "0" }, { a = b, d = unit(c - b), l = mag(c - b), name = k .. "1" } }
	end
	return self
end
-- 骨の休みの位置（stud）。書き出した模型の骨と同じ所
function Nuno.names(): { string }
	local l = {}
	for i = 0, N - 1 do for j = 0, H - 1 do table.insert(l, "Suso" .. i .. "_" .. j) end end
	for _, k in { "SukaL0", "SukaL1", "SukaR0", "SukaR1" } do table.insert(l, k) end
	return l
end
function Nuno.reset(self: any) self.root = nil; self.ready = false end

-- get(骨) → 体の中での姿勢, put(骨, 姿勢)。wind は確かめる時だけ（設計図の向き・単位の速さ）
function Nuno.step(self: any, dt: number, root: CFrame, get: (string) -> CFrame, put: (string, CFrame) -> (), wind: Vector3?)
	if dt <= 0 and self.ready then for k, c in self.now do put(k, c) end; return end
	dt = clamp(dt, 1 / 1000, 0.05)
	local u = self.u
	local moved = self.root and root.Position - self.root or Vector3.zero
	if not self.root or moved.Magnitude > 6 then self.ready, self.vel, moved = false, Vector3.zero, Vector3.zero end
	self.root = root.Position
	self.vel = self.vel:Lerp(moved / dt, min(1, dt * 12))
	local vel: V
	if wind then vel = V3(wind.X, wind.Y, wind.Z) else
		local w = self.vel
		if w.Magnitude > FAST * self.m then w = w.Unit * FAST * self.m end
		vel = V3(-w.X, w.Z, w.Y) / u
	end
	local turn = root.Rotation
	local base = S * turn -- S は自分が逆でもある
	local function bone(k: string): (M3, V)
		local c = get(k)
		local w = turn * c
		local p = w.Position
		local _, _, _, a, b, d, e, f, g, i, j, l = (base * c.Rotation * S):GetComponents()
		return { a = V3(a, e, i), b = V3(b, f, j), c = V3(d, g, l) }, V3(-p.X, p.Z, p.Y) / u
	end
	self.clock += dt
	local clock = self.clock
	local sub = max(2, math.floor(dt * 120 + 0.5))
	local h = dt / sub
	local Rh, Ph = bone("Hips")
	local yaw = yawOf(Rh)
	local Ry = spin(yaw)
	-- 腰に付いて回る付け根と、戻る先
	local top, goal, oh, flow = table.create(N), table.create(N), table.create(N), table.create(N)
	local lim = table.create(N)
	for i = 1, N do
		top[i] = mul(Rh, X0[i][1] - J.Hips) + Ph
		local g = {}
		for j = 1, H do local d, t = DOWN[i][j], TARE[j]; g[j] = unit(mul(Rh, d) * (1 - t) + mul(Ry, d) * t) * LEN[i][j] end
		goal[i] = g
		oh[i] = unit(mul(Rh, OUT[i]) * FLAT)
		flow[i] = vel * (-D.wind * (1 + 0.5 * sin(clock * 6.1 + TH[i] * 1.7) + 0.3 * sin(clock * 10.7 + TH[i] * 3.1)))
		lim[i] = { KAGIRI[1], KAGIRI[2], KAGIRI[3] }
	end
	-- 脚
	local P = {} :: { [string]: V }
	for _, b in { "Thigh", "Shin", "Foot" } do for _, k in SIDE do local _, p = bone(b .. k); P[b .. k] = p end end
	local caps = {}
	for s, q in LEG do
		for t, k in SIDE do
			local E0 = J[q[2] .. k] - J[q[1] .. k]
			local l0, l1 = unit(mul(Rh, J["Shin" .. k] - J["Thigh" .. k])), unit(P["Shin" .. k] - P["Thigh" .. k])
			local Q = join(between(l0, l1), Rh)
			local a = P[q[1] .. k]
			local e = P[q[2] .. k] - a
			local Q2 = join(between(unit(mul(Rh, E0)), unit(e)), Rh)
			local o, om, um = table.create(N), table.create(N), table.create(N)
			for i = 1, N do
				local back = OUT[i].Y > 0.3
				local R = back and Q2 or Q
				o[i], om[i], um[i] = mul(R, HO[i]), mul(R, HOM[i]), s == 2 and (back and 0.9 or D.sune) or 1.01
			end
			table.insert(caps, { a = a, e = e, d = dot(e, e), r = q[3], dr = q[4] - q[3], o = o, om = om, um = um, near = D.near[(s - 1) * 2 + t] })
		end
	end
	local back = Rh.b
	for t, k in SIDE do
		local sg = t == 1 and 1 or -1
		local d, f = unit(P["Shin" .. k] - P["Thigh" .. k]), unit(P["Foot" .. k] - P["Shin" .. k])
		local a = min(math.acos(clamp(-d.Z, -1, 1)) + math.rad(8), math.rad(112))
		local b = min(math.acos(clamp(-f.Z, -1, 1)), math.rad(78))
		local kick = dot(f, back) > 0
		for i = 1, N do
			if OUT[i].X * sg > -0.45 then
				if dot(mul(Rh, OUT[i]), d * FLAT) > -0.05 then lim[i][1] = max(lim[i][1], a); lim[i][2] = max(lim[i][2], a) end
				if kick and OUT[i].Y > 0.3 then lim[i][3] = max(lim[i][3], b) end
			end
		end
	end
	local x, v, p0 = self.x, self.v, self.p
	if not self.ready then
		for i = 1, N do
			local q = top[i]
			x[i], v[i], p0[i] = {}, {}, top[i]
			for j = 1, H do q += goal[i][j]; x[i][j] = q; v[i][j] = ZERO end
		end
		self.yaw, self.at = yaw, Ph
	end
	do -- 腰のひねりに付いて回る
		local dy = (yaw - self.yaw + math.pi) % (2 * math.pi) - math.pi
		local at = self.at
		for j = 1, H do
			local r = spin(dy * HINERI[j])
			for i = 1, N do x[i][j] = mul(r, x[i][j] - at) + at; v[i][j] = mul(r, v[i][j]) end
		end
		self.yaw, self.at = yaw, Ph
	end
	local y = table.create(N)
	for i = 1, N do y[i] = { x[i][1], x[i][2], x[i][3] } end
	local p = table.create(N)
	local push = table.create(N, 0)
	-- 布の節を、脚の表側へ押し出す。どれだけ深く入っても、必ず表へ戻る
	local function osu(j: number)
		for _, c in caps do
			local A0, e, d, r1, dr, um, near = c.a, c.e, c.d, c.r, c.dr, c.um, c.near
			for g = 0, 1 do
				local o = g == 0 and c.o or c.om
				for n, f in FU do
					local lm = near[g * 3 + n]
					local hit = false
					for i = 1, N do
						local a = j == 1 and p[i] or y[i][j - 1]
						local q = a + (y[i][j] - a) * f
						if g == 1 then local i2 = i % N + 1; local b = j == 1 and p[i2] or y[i2][j - 1]; q = (q + b + (y[i2][j] - b) * f) * 0.5 end
						local w = q - A0
						local t = clamp(dot(w, e) / d, 0, 1)
						local z = 0
						if t < um[i] then
							w -= e * t
							local rr = min(r1 + dr * t, lm[(i - 1) * H + j])
							local ww = dot(w, w)
							local k = dot(w, o[i])
							local l2 = ww - k * k -- 押す向きから外れた分
							if l2 < rr * rr and (k < 0 or ww < rr * rr) then z = clamp(sqrt(rr * rr - max(l2, 0)) - k, 0, 30) / f; hit = hit or z > 0 end
						end
						push[i] = z
					end
					if hit then
						for i = 1, N do
							local z = push[i]
							if z > 0 then
								local m = o[i] * z
								y[i][j] += m
								if g == 1 then local i2 = i % N + 1; y[i2][j] += m end
							end
						end
					end
				end
			end
		end
	end
	local damp = { math.exp(-C[1] * h), math.exp(-C[2] * h), math.exp(-C[3] * h) }
	local tug = table.create(N, ZERO)
	for it = 1, sub do
		for i = 1, N do
			local a = p0[i] + (top[i] - p0[i]) * (it / sub)
			p[i] = a
			local xi, vi, yi, gi = x[i], v[i], y[i], goal[i]
			for j = 1, H do
				local up = j == 1 and a or xi[j - 1]
				vi[j] = (vi[j] + (flow[i] + (up + gi[j] - xi[j]) * K[j]) * h) * damp[j]
				yi[j] = xi[j] + vi[j] * h
			end
		end
		for _ = 1, 3 do
			for j = 1, H do
				for i = 1, N do local a = j == 1 and p[i] or y[i][j - 1]; y[i][j] = a + unit(y[i][j] - a) * LEN[i][j] end
				osu(j)
				for i = 1, N do
					local e = y[i % N + 1][j] - y[i][j]
					local n, w = mag(e), WIDE[i][j]
					tug[i] = e * ((n - clamp(n, w * 0.42, w * HIRO[j])) * 0.5 / (n + 1e-6))
				end
				for i = 1, N do
					local a = j == 1 and p[i] or y[i][j - 1]
					local d = unit(y[i][j] + tug[i] - tug[(i - 2) % N + 1] - a)
					local o = dot(d, oh[i])
					if o < -0.3 then d = unit(d + oh[i] * (-0.3 - o)) end -- 体の方へ折れ返らない
					local ca = cos(lim[i][j])
					if -d.Z < ca then d = unit(d * FLAT) * sqrt(1 - ca * ca) - Z * ca end
					y[i][j] = a + d * LEN[i][j]
				end
			end
		end
		for j = 1, H do osu(j) end -- 幅と角度の決まりで戻された分を、もう一度
		for i = 1, N do
			local xi, vi, yi = x[i], v[i], y[i]
			for j = 1, H do
				local q = yi[j]
				if q.Z < D.floor then q = V3(q.X, q.Y, D.floor) end
				local n = (q - xi[j]) / h
				local a, b = mag(n), mag(vi[j])
				vi[j] = n * min(1, (b + 1e-6) / (a + 1e-6)) -- 押し戻しで勢いを付けない
				xi[j] = q
			end
		end
	end
	local home = turn:Inverse() * S
	local now = self.now
	local function out(k: string, r: M3, q: V)
		local a, b, d = r.a, r.b, r.c
		local c = home * CFrame.new(q.X * u, q.Y * u, q.Z * u, a.X, b.X, d.X, a.Y, b.Y, d.Y, a.Z, b.Z, d.Z) * S
		now[k] = c
		put(k, c)
	end
	for i = 1, N do p0[i] = top[i] end
	for i = 1, N do
		local a, b = x[i % N + 1], x[(i - 2) % N + 1]
		for j = 1, H do
			local s = j == 1 and top[i] or x[i][j - 1]
			local d = unit(x[i][j] - s)
			local t = a[j] - b[j]
			t = unit(t - d * dot(t, d))
			out("Suso" .. (i - 1) .. "_" .. (j - 1), join({ a = d, b = t, c = cross(d, t) }, TURN[(i - 1) * H + j]), s)
		end
	end
	-- スカーフ：胸に下がる二節の振り子。胸の内へは入らない
	local Rc, Pc = bone("Chest")
	local front = Rc.b * -1
	local Yc = spin(yawOf(Rc))
	for _, q in self.s do
		local s = Pc + mul(Rc, q[1].a - J.Chest)
		for j, o in q do
			local a = unit(mul(Rc, o.d))
			local lo = dot(a, front) - 0.03
			local g = unit(a * 0.35 + mul(Yc, o.d) * 0.65) * o.l
			if not self.ready or not o.x then o.x, o.v, o.p = s + g, ZERO, s end
			local k, c = j == 1 and 110 or 70, math.exp(-(j == 1 and 7 or 6) * h)
			local air = vel * (-1.3 * (1 + 0.5 * sin(clock * 6.1 + TH[j] * 1.7) + 0.3 * sin(clock * 10.7 + TH[j] * 3.1)))
			for it = 1, sub do
				local a0 = o.p + (s - o.p) * (it / sub)
				o.v = (o.v + ((a0 + g - o.x) * k + air) * h) * c
				local d = unit(o.x + o.v * h - a0)
				local e = dot(d, front)
				if e < lo then d = unit(d + front * (lo - e)) end
				local w = a0 + d * o.l
				local n = (w - o.x) / h
				o.v = n * min(1, (mag(o.v) + 1e-6) / (mag(n) + 1e-6))
				o.x = w
			end
			o.p = s
			out(o.name, join(between(a, unit(o.x - s)), Rc), s)
			s = o.x
		end
	end
	self.ready = true
end
return Nuno
