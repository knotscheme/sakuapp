--!strict
-- 行き先の矢印：迷って足が止まった時や、次の目当てに変わった時に、足元の先へ筆の跡が三つ、道なりに浮かぶ
-- 壁や家を抜けて指さないよう、歩ける所だけをたどって向きを決める
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C, Rules, Assets = require(Shared.Config), require(Shared.Rules), require(Shared.Assets)
local M, G = C.M, 0.5
local GOLD = Color3.fromRGB(236, 196, 116)
local Way = { d = nil :: number?, on = false }

local marks: { any } = {}
for i = 1, 3 do
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency = "Way", true, false, false, false, false, 1
	p.Size = Vector3.new(0.62, 0.02, 0.62) * M
	local g = Instance.new("SurfaceGui")
	g.Face, g.LightInfluence, g.CanvasSize, g.AlwaysOnTop, g.Enabled = Enum.NormalId.Top, 0, Vector2.new(256, 256), false, false
	g.Adornee, g.ResetOnSpawn = p, false
	local function pic(color: Color3, grow: number, z: number): ImageLabel
		local o = Instance.new("ImageLabel")
		o.BackgroundTransparency, o.AnchorPoint, o.Position, o.Size = 1, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(grow, grow)
		o.Image, o.ImageColor3, o.ImageTransparency, o.ZIndex, o.Parent = "rbxassetid://" .. tostring((Assets.img :: any).fx_way or 0), color, 1, z, g
		return o
	end
	local dark, lit = pic(Color3.new(), 1.12, 1), pic(GOLD, 1, 2)
	g.Parent, p.Parent = p, workspace
	marks[i] = { p = p, g = g, dark = dark, lit = lit, a = 0 }
end

---------------------------------------------------------------- 道のり
local free: { [number]: boolean } = {}
local path: any, solid: { any }, hgt: (number) -> number = nil, {}, function(_: number): number return 0 end
local field: { [number]: number }, fkey, run = {}, "", 0
local function id(i: number, j: number): number return (i + 1000) * 4000 + j + 2000 end
function Way.use(p: any, s: { any }?, h: (number) -> number) path, solid, hgt, free, fkey = p, s or {}, h, {}, "" end
local function open(i: number, j: number): boolean
	local k = id(i, j)
	if free[k] ~= nil then return free[k] end
	local x, y = i * G, j * G
	local ok = Rules.edge(path, x, y) < -0.25
	if ok then
		local lo = hgt(y) + 0.7
		for _, b in solid do
			if b[9] ~= "Floor" and b[3] - b[8] / 2 < lo + 1 and b[3] + b[8] / 2 > lo then
				local q = math.rad(b[4])
				local dx, dy = x - b[1], y - b[2]
				if math.abs(dx * math.cos(q) + dy * math.sin(q)) < b[6] / 2 + 0.3 and math.abs(-dx * math.sin(q) + dy * math.cos(q)) < b[7] / 2 + 0.3 then ok = false; break end
			end
		end
	end
	free[k] = ok
	return ok
end
local SIDE = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }
local function spread(gx: number, gy: number) -- 目当てから、道のりを広げる（重くならないよう、少しずつ）
	run += 1
	local my = run
	local a, b = math.round(gx / G), math.round(gy / G)
	local list: { any }, td = {}, 1e9
	for i = a - 8, a + 8 do for j = b - 8, b + 8 do
		local d = (i - a) ^ 2 + (j - b) ^ 2
		if d < td and open(i, j) then list, td = { { i, j } }, d end
	end end
	local f: { [number]: number } = {}
	if list[1] then f[id(list[1][1], list[1][2])] = 0 end
	local h = 1
	while h <= #list and h < 60000 do
		local c = list[h]
		h += 1
		local d = f[id(c[1], c[2])]
		for n, o in SIDE do
			local i, j = c[1] + o[1], c[2] + o[2]
			local k = id(i, j)
			local s = d + (n > 4 and 1.41 or 1)
			if (f[k] == nil or f[k] > s + 0.01) and open(i, j) and (n <= 4 or open(i, c[2]) and open(c[1], j)) then f[k] = s; table.insert(list, { i, j }) end
		end
		if h % 260 == 0 then task.wait(); if run ~= my then return end end
	end
	field = f
end
local function nearest(x: number, y: number): (number?, number, number)
	local i, j = math.round(x / G), math.round(y / G)
	local best, bi, bj = nil :: number?, i, j
	for a = -2, 2 do for b = -2, 2 do
		local d = field[id(i + a, j + b)]
		if d then local s = d + math.sqrt((i + a - x / G) ^ 2 + (j + b - y / G) ^ 2); if not best or s < best then best, bi, bj = s, i + a, j + b end end
	end end
	return best, bi, bj
end

Way.cell, Way.free = G, open -- 検査用

---------------------------------------------------------------- 毎コマ
local low, still, asked, shown, t = 1e9, 0, -99, false, 0
function Way.ask() asked = os.clock() end -- 上の目当ての帯を押すと、すぐ出る
-- x, y: 足元（m）, goal: 行き先（無ければ消える）, key: 目当ての名
function Way.step(dt: number, x: number, y: number, goal: { number }?, key: string, on: boolean)
	t += dt
	local d: number?, i, j = nil, 0, 0
	if goal and path then
		local k = string.format("%s %.0f %.0f", key, goal[1] / 2, goal[2] / 2)
		if k ~= fkey then
			fkey, field, low, still, shown = k, {}, 1e9, 3, false
			task.spawn(spread, goal[1], goal[2])
		end
		d, i, j = nearest(x, y)
	end
	Way.d = d and d * G or nil
	if d then
		local m = d * G
		if m < low - 2 then low = m; still = math.min(still, 0); if low == m and not shown then still = 0 end
		elseif on then still += dt end
		if m < 2.6 then shown, still, low = false, 0, m elseif still > 7 or os.clock() - asked < 6 then shown = true end
	end
	local want = on and shown and d ~= nil
	Way.on = want
	local pts: { any } = {}
	if want then -- 道のりを下りながら、足元から 1.5・2.3・3.1 m の所へ
		local px, py, len = x, y, 0
		local at, n = 1.5, 1
		local f = field[id(i, j)] or 0
		for _ = 1, 14 do
			local qx, qy = i * G, j * G
			local s = math.sqrt((qx - px) ^ 2 + (qy - py) ^ 2)
			while n <= 3 and s > 0.01 and len + s >= at do
				local u = (at - len) / s
				pts[n] = { px + (qx - px) * u, py + (qy - py) * u }
				n += 1; at += 0.8
			end
			len += s; px, py = qx, qy
			local bi, bj, bf = i, j, f
			for a = -2, 2 do for b = -2, 2 do -- 二つ先まで見て、升目の角ばりをならす
				local v = field[id(i + a, j + b)]
				if v and v < bf - 0.01 and (f - v) / math.max(1, math.sqrt(a * a + b * b)) > 0.92 and (bf == f or v < bf) then bi, bj, bf = i + a, j + b, v end
			end end
			if bi == i and bj == j then
				for _, o in SIDE do local v = field[id(i + o[1], j + o[2])]; if v and v < bf then bi, bj, bf = i + o[1], j + o[2], v end end
			end
			if bi == i and bj == j or n > 3 then break end
			i, j, f = bi, bj, bf
		end
	end
	for n, q in marks do
		local p = pts[n]
		q.a += ((p and 1 or 0) - q.a) * math.min(1, dt * 5)
		q.g.Enabled = q.a > 0.02
		if not q.g.Enabled then q.x = nil; continue end
		if p then
			local a = pts[n - 1] or { x, y }
			local e = math.min(1, dt * 9)
			q.x, q.y = q.x and q.x + (p[1] - q.x) * e or p[1], q.y and q.y + (p[2] - q.y) * e or p[2]
			local v = Vector3.new(-(p[1] - a[1]), hgt(p[2]) - hgt(a[2]), p[2] - a[2])
			q.v = q.v and v.Magnitude > 0.01 and ((q.v :: Vector3):Lerp(v.Unit, e)) or v.Magnitude > 0.01 and v.Unit or q.v or Vector3.zAxis
			local o = Vector3.new(-q.x, hgt(q.y) + 0.07, q.y) * M
			q.p.CFrame = CFrame.lookAt(o, o + q.v) * CFrame.Angles(0, -math.pi / 2, 0) -- 上の面に貼った絵は、部品の左(-X)が絵の上になる
		end
		local w = math.clamp(1.25 - math.abs((t * 1.5 - (n - 1) * 0.42) % 2.2 - 0.5) * 1.3, 0.28, 1) -- 手前から奥へ、順に灯る
		q.lit.ImageTransparency = 1 - q.a * w * 0.95
		q.dark.ImageTransparency = 1 - q.a * 0.55
	end
end
---------------------------------------------------------------- 狩り場の行き先
-- 目印が出ていれば、いちばん近い物へ。無ければ、段階ごとに決めた場所へ
local GOAL: { any } = {
	{ start = { 0, -130 }, trace = { 0, -126 }, yard = { 0, -62 }, rain = { 0, -62 }, hut = { -30, -62 }, out = { 0, -62 }, wind = { 12, -40 }, name = { 12, -41 }, last = { 0, -20 } },
	{ start = { 0, -112 }, chant = { 0, -44 }, last = { 0, 0 } },
	{ start = { 0, -120 }, boat = { 0, -92 }, mud = { 0, -54 }, wheel = "wheel1", smithy = "anvil", low = "wheel2", last = "well" },
	{ start = { 0, -150 }, field = { 0, -144 }, web = "webout", house = "door", kura = { 0, 38 }, stair = "kuraOut", loom = "peg", wish = "desk", last = "ladder" },
	{ start = { 0, -184 }, street = { 0, -174 }, lamp = "fall", shami = { 0, -146 }, door = "door", hall = { 0, -74 }, oboro = { 0, -60 }, inn = "sham", guest = "kettle", mirror = "roomOut", snow = "oka", name = "tea", last = "call" },
	{ start = { 0, -220 }, sato = "smith", ura = { 0, -197 }, door = "door", zen = "zen", rise = { 0, -120 }, zenOut = "zenOut", rooms = { 0, -62 }, rouka = { 0, 21 }, nushi = { 0, 27 }, kane = "bell2", hole = "hole", name = "dochou", last = { 0, 98.6 } },
	{ start = { 0, -190 }, mura = "namie", shio = "shell", watari = { 0, -112 }, funa = { 0, -99 }, iso = { 0, -94 }, haka = { 0, -66 }, kani = { 0, -61 }, fune = "fune", todai = "door", toma = "hi", last = { 0, 32 } },
}
GOAL[20] = { start = { 0, -40 } }
GOAL[30] = { start = "katana", hi = "mon", hokora = "owari" }
function Way.track(dt: number, Stage: any, r: BasePart, flags: { any }, step: string, on: boolean, own: { number }?)
	local x, y = -r.Position.X / M, r.Position.Z / M
	local goal, best, key = own :: any, own and 0 or 1e9, step
	for _, f in flags do
		if f.on and not f.skip then
			local fx, fy = -f.part.Position.X / M, f.part.Position.Z / M
			local d = (fx - x) ^ 2 + (fy - y) ^ 2
			if d < best then goal, best, key = { fx, fy }, d, step .. "f" end
		end
	end
	if not goal then
		goal = GOAL[Stage.n] and GOAL[Stage.n][step]
		if typeof(goal) == "string" then goal = Stage.data.pt[goal] end
		if not goal and step == "name" and Stage.P.name then goal = Stage.P.name end
	end
	Way.step(dt, x, y, goal, key, on)
end
return Way
