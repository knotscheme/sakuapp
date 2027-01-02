--!strict
-- 衣装の揺れる骨（袖・房・縄・鈴・帯の垂れ）。tools/dangle.py と同じ式を、世界の中で解く
local Dangles = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Dangles) :: any
local Dangle = {}
Dangle.__index = Dangle
local G = Vector3.new(0, -9.8 * 3.2, 0)
local WIND = 0.9 -- 走る速さに応じて、後ろへ流す強さ
local function unit(v: Vector3): Vector3 local m = v.Magnitude; return m > 1e-6 and v / m or Vector3.new(0, -1, 0) end
local function between(a: Vector3, b: Vector3): CFrame
	local c = a:Cross(b)
	local s = c.Magnitude
	return s > 1e-5 and CFrame.fromAxisAngle(c / s, math.atan2(s, a:Dot(b))) or CFrame.identity
end
-- rest: 骨の休みの位置（stud）, m: 1m の長さ
function Dangle.new(id: string, rest: { [string]: Vector3 }, m: number): any
	local d = Dangles[id]
	if not d then return nil end
	local self: any = setmetatable({ list = {}, by = {}, cap = d.cap, m = m, vel = Vector3.zero }, Dangle)
	local at = table.clone(rest)
	for _, q in d.bones do
		local a, b = Vector3.new(q.a[1], q.a[2], q.a[3]) * m, Vector3.new(q.b[1], q.b[2], q.b[3]) * m
		at[q.name] = a
		local o: any = { name = q.name, up = q.up, off = a - at[q.up], r = unit(b - a), l = (b - a).Magnitude, k = q.k, c = q.c, g = q.g, lim = math.cos(math.rad(q.lim)), sin = math.sin(math.rad(q.lim)), soft = q.soft }
		if q.out then o.out, o.chest = Vector3.new(q.out[1], q.out[2], q.out[3]), q.up == "Chest" or q.chest end
		o.gust, o.hit = q.gust, q.hit or (q.soft and "Sode")
		if q.roll then local k = string.sub(q.name, -1); o.ax = unit(rest["Hand" .. k] - rest["Forearm" .. k]) end
		table.insert(self.list, o)
		self.by[q.name] = o
	end
	return self
end
-- get(骨) → 体の中での姿勢, put(骨, 姿勢)
function Dangle.step(self: any, dt: number, root: CFrame, get: (string) -> CFrame, put: (string, CFrame) -> ())
	local moved = self.root and root.Position - self.root or Vector3.zero
	local jump = not self.root or moved.Magnitude > 6
	self.root = root.Position
	if dt > 0 and not jump then self.vel = self.vel:Lerp(moved / dt, math.min(1, dt * 12)) elseif jump then self.vel = Vector3.zero end
	local run, sub = self.vel, 3
	local pull = G - run * WIND
	local h = math.min(dt, 0.05) / sub
	local W: { [string]: CFrame } = {}
	local function world(n: string): CFrame local w = W[n]; if not w then w = root * get(n); W[n] = w end; return w end
	local cap = {}
	for i, c in self.cap do local a, b = world(c[1]).Position, world(c[2]).Position; cap[i] = { a, b - a, (b - a):Dot(b - a), c[3] * self.m, c[4] * self.m, c[5] } end
	self.clock = (self.clock or 0) + dt
	local gust = 2.2 * self.m * (0.55 + 0.45 * math.sin(self.clock * 1.1)) * (0.8 + 0.35 * math.sin(self.clock * 2.7 + 1.3)) -- 肩掛けだけに当てる弱い風
	for _, o in self.list do
		local up = world(o.up)
		local piv, r = up * o.off, up:VectorToWorldSpace(o.r)
		if jump or not o.x then o.x, o.v, o.p = piv + r * o.l, Vector3.zero, piv end
		local out = o.out and world(o.chest and "Chest" or "Hips"):VectorToWorldSpace(o.out)
		local x, v, l = o.x, o.v, o.l
		local air = o.soft and dt > 0 and (piv - o.p) / math.max(dt, 1 / 240) or run -- 袖は腕に引かれて一緒に動く
		local force = pull * o.g + (o.gust and out and out * gust or Vector3.zero)
		for i = 1, sub do
			local p = o.p:Lerp(piv, i / sub)
			v = air + (v - air + (force + (p + r * l - x) * o.k) * h) * math.exp(-o.c * h)
			local d = unit(x + v * h - p)
			local q = d:Dot(r)
			if q < o.lim then d = r * o.lim + unit(d - r * q) * o.sin end
			if out then
				local m = r:Dot(out) - 0.04
				local e = d:Dot(out)
				if e < m then d = unit(d + out * (m - e)) end
			end
			local y = p + d * l
			if o.hit then
				for _, c in cap do -- 体へめり込まないように避ける。つけ根が体の近くなら、その分だけ許す
					if c[6] and c[6] ~= o.hit then continue end
					local u = math.clamp((y - c[1]):Dot(c[2]) / c[3], 0, 1)
					local w = y - c[1] - c[2] * u
					local e = w.Magnitude
					local up_ = math.clamp((p - c[1]):Dot(c[2]) / c[3], 0, 1)
					local lim = c[4] + (c[5] - c[4]) * u
					if not c[6] then lim = math.min(lim, (p - c[1] - c[2] * up_).Magnitude * 0.96) end
					if e < lim and e > 1e-4 then y = p + unit(y + w / e * (lim - e) * 0.35 - p) * l end
				end
			end
			if h > 1e-6 then
				local n = (y - x) / h
				local a, b = n.Magnitude, v.Magnitude
				v = a > b and n * (b / a) or n -- 押し戻しで勢いを付けない
			end
			x = y
		end
		o.x, o.v, o.p = x, v, piv
		local d = unit(x - piv)
		local rot
		if o.ax then -- 腕の軸まわりにだけ回す。腕が真下を向くほど回さない
			local ax = up:VectorToWorldSpace(o.ax)
			local a0, d0 = r - ax * r:Dot(ax), d - ax * d:Dot(ax)
			rot = CFrame.fromAxisAngle(ax, math.atan2(a0:Cross(d0):Dot(ax), a0:Dot(d0) + 0.06))
		else rot = between(r, d) end
		local w = rot * up.Rotation + piv
		W[o.name] = w
		put(o.name, root:ToObjectSpace(w))
	end
	-- 両手で握ると左右の袖が重なるので、互いに押しのける
	for _, n in { "SodeW", "SodeT" } do
		local a, b = self.by[n .. "L"], self.by[n .. "R"]
		if a and b then
			local gap = a.x - b.x
			local need = (0.178 * self.m - gap.Magnitude) * 0.2
			if need > 0 then local e = unit(gap - world("Chest").RightVector * 0.056 * self.m) * need; a.x += e; b.x -= e end
		end
	end
end
return Dangle
