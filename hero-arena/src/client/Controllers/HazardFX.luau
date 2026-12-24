--!strict
-- ステージの 仕掛けの 見た目：床が 光る 予告 → うごく。当たりは サーバーが きめる
--  * 体を かくさない：予告は 床だけ、あとは すばやく 出て すぐ ひっこむ
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local HazardConfig = require(Shared:WaitForChild("Config"):WaitForChild("HazardConfig"))
local MoveFX: any = require(script.Parent:WaitForChild("MoveFX"))
local _ = require(script.Parent:WaitForChild("RichFX"))
local K = MoveFX._r

local HazardFX = {}
HazardFX.live = nil :: any
HazardFX.told = false

local V, CN, A = Vector3.new, CFrame.new, CFrame.Angles
local WHITE = Color3.new(1, 1, 1)
local PI, rnd = math.pi, math.random
local SETS = {} :: { Instance }
for _, k in { { "HazardMeshes", "hazards" }, { "ItemFxMeshes", "itemfx" }, { "FxMeshes", "melodyfx" }, { "FxMeshes", "papillonfx" }, { "FxMeshes", "mirrorfx" }, { "PassSets", "beefx" }, { "PassSets", "glassfx" }, { "PassSets", "divafx" } } do
	local f = Shared:FindFirstChild(k[1])
	local g = f and f:FindFirstChild(k[2])
	if g then
		table.insert(SETS, g)
	end
end

local folder: Folder? = nil
local loop: RBXScriptConnection? = nil
local bits: { any } = {}
local step: (number) -> ()
local play: (string, number?, number?) -> () = function() end

local function home(): Folder
	if not folder or not folder.Parent then
		local f = Instance.new("Folder")
		f.Name = "HA_Hazard"
		f.Parent = workspace
		folder = f
	end
	if not loop then
		loop = RunService.Heartbeat:Connect(step)
	end
	return folder :: Folder
end
local function quiet(p: BasePart)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = home()
end
local function mesh(name: string, col: Color3?, alpha: number?): any
	local p: BasePart? = nil
	for _, s in SETS do
		local src = s:FindFirstChild(name)
		if src then
			p = src:Clone() :: BasePart
			break
		end
	end
	local q = p or Instance.new("Part")
	if name == "Puff" then
		(q :: any).TextureID = "" -- けむりは 1色
		q.Color = Color3.fromRGB(226, 208, 182)
	end
	if col then
		q.Color = col
	end
	q.Transparency = alpha or 0
	quiet(q)
	return { p = q, size = q.Size, off = q:GetAttribute("Off") or Vector3.zero }
end
local function put(x: any, cf: CFrame, k: Vector3 | number)
	local s = typeof(k) == "number" and V(k, k, k) or k :: Vector3
	s = V(math.max(s.X, 0.01), math.max(s.Y, 0.01), math.max(s.Z, 0.01))
	x.p.Size = x.size * s
	x.p.CFrame = cf * CN(x.off * s)
end
local function block(col: Color3, alpha: number, shape: Enum.PartType?, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Material, p.Color, p.Transparency = mat or Enum.Material.Neon, col, alpha
	if shape then
		p.Shape = shape
	end
	quiet(p)
	return p
end
-- さいごに かたづける
local function own(h: any, x: any): any
	table.insert(h.parts, x)
	return x
end

-- fn(u 0〜1, t 秒) → 場所, 大きさ, すけぐあい
local function add(name: string, col: Color3?, life: number, wait: number, fn: (number, number) -> (CFrame, Vector3 | number, number))
	local x = mesh(name, col, 1)
	x.t, x.life, x.fn = -wait, life, fn
	table.insert(bits, x)
end
local function out(u: number): number
	return 1 - (1 - math.clamp(u, 0, 1)) ^ 3
end
local function back(u: number): number
	local k = math.clamp(u, 0, 1) - 1
	return 1 + 2.7 * k ^ 3 + 1.7 * k ^ 2
end
local function wave(at: Vector3, col: Color3, r: number, life: number, wait: number?)
	local a = rnd() * 6
	add("Stroke_N", col, life, wait or 0, function(u)
		local k = r * (0.25 + 0.75 * out(u))
		return CN(at) * A(0, a + u * 2.4, 0), V(k, 1.6, k), math.clamp((u - 0.35) / 0.65, 0, 1)
	end)
end
local function crackle(at: Vector3, col: Color3, r: number, life: number)
	local a = rnd() * 6
	add("Crack_N", col, life, 0, function(u)
		local k = r * out(u * 5)
		return CN(at) * A(0, a, 0), V(k, 1, k), math.clamp((u - 0.4) / 0.6, 0, 1)
	end)
end
local function bitsOf(name: string, at: Vector3, col: Color3?, n: number, k: number, sp: number, up: number, life: number)
	for i = 1, n do
		local a = i / n * PI * 2 + rnd()
		local v = V(math.cos(a) * sp * (0.6 + rnd() * 0.7), up * (0.6 + rnd() * 0.7), math.sin(a) * sp * 0.35 - 1)
		local r, w, q = V(rnd() * 6, rnd() * 6, rnd() * 6), V(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5) * 16, k * (0.6 + rnd() * 0.7)
		add(name, col, life * (0.75 + rnd() * 0.4), 0, function(u, t)
			return CN(at + v * t + V(0, -36 * t * t, 0)) * A(r.X + w.X * t, r.Y + w.Y * t, r.Z + w.Z * t), q * (1 - math.clamp((u - 0.6) / 0.4, 0, 1)), 0
		end)
	end
end
-- ゆらめく 炎の かたまり（根もと at、はば r、高さ hh）
local function blaze(at: Vector3, r: number, hh: number, life: number, wait: number?)
	for i, q in { { 1, 1, "ff4a14", 0.12 }, { 0.72, 0.8, "ff9a1e", 0.05 }, { 0.42, 0.55, "ffe37a", 0 } } do
		local a = rnd() * 6
		add("Aura_N", Color3.fromHex(q[3] :: string), life, (wait or 0) + (i - 1) * 0.02, function(u, t)
			local up = back(u * 4.5) * (1 - out((u - 0.55) / 0.45))
			local w = r * (q[1] :: number) * (0.75 + 0.25 * out(u * 4)) * (1 - 0.5 * math.max(0, u - 0.5))
			return CN(at + V(0, -0.2 + math.max(0, u - 0.5) * hh * 0.3, 0)) * A(0, a + t * (i % 2 == 0 and -9 or 9), 0), V(w, hh / 1.9 * (q[2] :: number) * up, w), (q[4] :: number) + 0.9 * math.clamp((u - 0.7) / 0.3, 0, 1)
		end)
	end
end
local function slam(at: Vector3, col: Color3, r: number, rock: boolean?)
	wave(at + V(0, 0.15, 0), WHITE, r * 1.5, 0.35)
	wave(at + V(0, 0.15, 0), col, r * 2.1, 0.5, 0.04)
	crackle(at + V(0, 0.1, 1.5), col, r * 1.5, 0.9)
	if rock ~= false then
		bitsOf("Rock", at + V(0, 0.4, 0), nil, 7, 0.36, r * 3, 17, 0.7)
	end
end

----------------------------------------------------------------- 予告：床の 帯
local function band(h: any, x: number, r: number)
	local g = h.pos + V(x, 0.07, 0)
	local w = r * 2
	local fill = own(h, block(h.col, 1))
	fill.Size, fill.CFrame = V(w, 0.06, 17), CN(g)
	local edges = {}
	for _, s in { -1, 1 } do
		local e = own(h, block(h.col:Lerp(WHITE, 0.35), 0))
		e.Size, e.CFrame = V(0.22, 0.14, 17.4), CN(g + V(s * r, 0.03, 0))
		table.insert(edges, e)
	end
	-- 手前の ふちも 光らせる（横から 見ても わかる）
	local f = own(h, block(h.col:Lerp(WHITE, 0.2), 0))
	f.Size, f.CFrame = V(w, 0.5, 0.12), CN(g + V(0, -0.25, 9.05))
	return function(t: number)
		local u = math.clamp(t / h.warn, 0, 1)
		local b = 0.5 + 0.5 * math.sin(t * (9 + 13 * u))
		local gone = math.clamp((t - h.warn - (h.c.T or 0.2)) / 0.25, 0, 1)
		fill.Transparency = math.max(gone, 0.9 - 0.26 * u - 0.16 * b)
		f.Transparency = math.max(gone, 0.45 - 0.4 * b)
		for _, e in edges do
			e.Transparency = gone
		end
	end
end
-- 予告：走って くる むきの 矢じるし
local function arrows(h: any)
	local n = 7
	local list = {}
	for i = 1, n do
		list[i] = own(h, mesh("Arrow_N", h.col:Lerp(WHITE, 0.15)))
	end
	local line = own(h, block(h.col, 0.6))
	line.Size, line.CFrame = V(h.half * 2, 0.06, 6), CN(h.pos + V(0, 0.06, 0))
	return function(t: number)
		local gone = math.clamp((t - h.warn - 0.1) / 0.4, 0, 1)
		line.Transparency = math.max(gone, 0.84 - 0.12 * math.sin(t * 14))
		for i, x in list do
			local u = ((i - 1) / n + t * 0.55) % 1
			local e = math.min(1, u * 6, (1 - u) * 6)
			put(x, CN(h.pos + V(h.dir * (u * 2 - 1) * (h.half - 1.5), 0.16, 0)) * A(0, h.dir > 0 and 0 or PI, 0), V(3, 1, 3.2) * e)
			x.p.Transparency = math.max(gone, 0.15)
		end
	end
end

----------------------------------------------------------------- かたち ごとの うごき。 draw(h, t) t … 予告が 出てからの 秒
local MAKE = {} :: { [string]: (any) -> (number) -> () }

-- 研究所：床から 電極が 出て、あいだに 電気
function MAKE.lab(h)
	local c, x = h.c, h.xs[1]
	local g = h.pos + V(x, 0, 0)
	local coils = {}
	for _, s in { -1, 1 } do
		table.insert(coils, { x = s * c.R, m = own(h, mesh("Tesla")), n = own(h, mesh("Tesla_N", h.col)) })
	end
	local nextZ = 0
	return function(t)
		local up = back(t / 0.45) * (1 - out((t - h.warn - c.T) / 0.35))
		for _, q in coils do
			local cf = CN(g + V(q.x, -4.2 * (1 - up), -1.6))
			put(q.m, cf, 1)
			put(q.n, cf, 1 + 0.12 * math.sin(t * 40))
		end
		if t >= nextZ and t < h.warn + c.T then
			local on = t >= h.warn
			nextZ = t + (on and 0.07 or 0.2)
			local a, b = g + V(-c.R, 3.6, -1.6), g + V(c.R, 3.6, -1.6)
			if on then
				K.zbolt(a, b, h.col, 12, 1.5, 0.13, 0.5)
				local y = 0.4 + rnd() * 2.2
				K.zbolt(g + V(-c.R, y, -1), g + V(c.R, 0.3 + rnd() * 2, -1), WHITE, 13, 1.1, 0.12, 0.32)
				local s = (rnd() * 2 - 1) * c.R * 0.9
				K.zbolt(g + V(s, 0.1, 0.8), g + V(s + rnd() * 3 - 1.5, 3, 0.8), h.col, 5, 0.8, 0.12, 0.3)
			else
				local q = rnd() < 0.5 and a or b
				K.zbolt(q, q + V(rnd() * 5 - 2.5, rnd() * 2.6 - 1.6, 0), h.col, 4, 0.7, 0.14, 0.22)
			end
		end
	end
end
-- 台所：電熱線が 赤く なって、鉄板が ジューッ
function MAKE.onigiri(h)
	local c, g = h.c, h.pos + V(h.xs[1], 0, 0)
	local n = math.floor(c.R * 2 / 5.2)
	local coils = {}
	for i = 1, n do
		coils[i] = own(h, mesh("Coil_N", Color3.fromRGB(90, 20, 14)))
		put(coils[i], CN(g + V((i - (n + 1) / 2) * 5.2, 0.16, 0)), V(2.45, 2.2, 7.6))
	end
	local plate = own(h, block(Color3.fromRGB(48, 42, 46), 0, nil, Enum.Material.Metal))
	plate.Size, plate.CFrame = V(c.R * 2, 0.1, 17), CN(g + V(0, 0.06, 0))
	local nextF, sizzled, nextB = 0, false, h.warn
	return function(t)
		local heat = math.clamp(t / h.warn, 0, 1) ^ 1.6
		local cool = math.clamp((t - h.warn - c.T) / 0.5, 0, 1)
		plate.Transparency = cool
		for _, x in coils do
			x.p.Color = Color3.fromRGB(110, 22, 14):Lerp(Color3.fromRGB(255, 120, 30), heat * (1 - cool))
			x.p.Transparency = cool
		end
		if t >= h.warn and not sizzled then
			sizzled = true
			play("sizzle", 1, 1.6)
		end
		if t >= nextB and t < h.warn + c.T - 0.1 then
			nextB = t + 0.09
			blaze(g + V((rnd() * 2 - 1) * (c.R - 1.4), 0.1, -1.6 - rnd() * 2.5), 1.1 + rnd() * 0.5, 2.6 + rnd() * 1.4, 0.4)
		end
		if t >= h.warn - 0.5 and t < h.warn + c.T and t >= nextF then
			nextF = t + (t >= h.warn and 0.05 or 0.16)
			local p = g + V((rnd() * 2 - 1) * c.R * 0.95, 0.1, -1.4 - rnd() * 2)
			if t >= h.warn then
				K.tongue(p, V(rnd() - 0.5, 2 + rnd() * 1.8, 0), 1, K.FIRE[2 + rnd(0, 2)], 0.34, 0, V(0, 1.4, 0))
			else
				add("Puff", nil, 0.7, 0, function(u)
					return CN(p + V(0, 0.3 + u * 3.4, 0)) * A(0, u * 2, u), 0.35 + u * 0.9, 0.45 + 0.55 * u
				end)
			end
		end
	end
end

-- 地面から つき出る 形（水晶・いばら）
local function risers(name: string, k: number, peek: number, sound: string)
	return function(h: any)
		local c, list = h.c, {}
		for i, x in h.xs do
			local a = rnd() * 0.8 - 0.4
			list[i] = { m = own(h, mesh(name)), g = h.pos + V(x, 0, -0.6), a = a }
		end
		local done, cracked = false, false
		return function(t: number)
			local a = t - h.warn
			if not cracked and t > 0.15 then
				cracked = true
				for _, q in list do
					crackle(q.g + V(0, 0.12, 1.6), h.col, c.R * 1.35, h.warn + 0.4)
				end
			end
			if a >= 0 and not done then
				done = true
				play(sound, 0.8, 1)
				for _, q in list do
					wave(q.g + V(0, 0.2, 0), h.col, c.R * 2, 0.45)
					bitsOf("Rock", q.g + V(0, 0.3, 0), nil, 6, 0.32, 8, 20, 0.7)
				end
			end
			for _, q in list do
				local up = a < 0 and peek * out(t / 0.5) or peek + (1 - peek) * back(a / 0.13)
				up *= 1 - out((a - c.T) / 0.3)
				local sh = a < 0 and math.sin(t * 60) * 0.05 * math.min(1, t) or 0
				local w = k * (0.55 + 0.45 * math.clamp(up, 0, 1))
				put(q.m, CN(q.g + V(sh, 0, 0)) * A(0, q.a + (name == "Thorn" and a > 0 and a * 3 or 0), 0), V(w, k * up, w))
				q.m.p.Transparency = up < 0.02 and 1 or 0
			end
		end
	end
end
MAKE.mine = risers("Geode", 1.08, 0.16, "glass")
MAKE.plant = risers("Thorn", 1.25, 0.2, "claw")

-- 火山：足もとが 赤く われて 火柱
function MAKE.flame(h)
	local c, k, nextE = h.c, 0, 0
	return function(t)
		if t >= nextE and t < h.warn then
			nextE = t + 0.13
			for _, x in h.xs do
				K.tongue(h.pos + V(x + rnd() * c.R - c.R / 2, 0, -0.8), V(rnd() - 0.5, 0.7 + t * 0.9, 0), 0.7, K.FIRE[3], 0.25, 0)
			end
		end
		if k < 3 and t >= h.warn + k * 0.13 then
			k += 1
			for _, x in h.xs do
				blaze(h.pos + V(x, 0, -1.2), c.R * 0.95, c.H * (k == 1 and 1 or 0.75), 0.42)
				K.firePillar(h.pos + V(x, 0, -1), c.H * (k == 1 and 1 or 0.8), 1.7)
				if k == 1 then
					slam(h.pos + V(x, 0, 0), h.col, c.R, true)
				end
			end
			play("fire", 0.8, 1.2)
		end
	end
end
-- 下水道：スライムが ブシャーッ
function MAKE.slime(h)
	local c, nextB, hit = h.c, 0, false
	local GOO = Color3.fromRGB(110, 220, 60)
	local cols = {}
	for i, x in h.xs do
		cols[i] = { g = h.pos + V(x, 0, -1), a = rnd() * 6, m = own(h, mesh("Geyser")) }
	end
	return function(t)
		local a = t - h.warn
		if a >= 0 and not hit then
			hit = true
			play("bigSplash", 1, 1.2)
			for _, q in cols do
				wave(q.g + V(0, 0.2, 0), GOO, c.R * 2, 0.5)
				wave(q.g + V(0, 0.2, 0), WHITE, c.R * 1.4, 0.35)
				bitsOf("GooDrop", q.g + V(0, 1, 0), nil, 10, 0.42, 9, 26, 0.9)
			end
		end
		local up = a < 0 and 0.05 + 0.025 * math.sin(t * 16) or back(a / 0.2) + 0.03 * math.sin(a * 26)
		up *= 1 - out((a - c.T) / 0.35)
		for _, q in cols do
			local w = a < 0 and 1.05 * out(t) or 1.15 - 0.12 * back(a / 0.2) + 0.05 * math.sin(a * 30)
			put(q.m, CN(q.g) * A(0, q.a + math.max(a, 0) * 2.2, 0), V(w, math.max(up, 0.01) * c.H / 10, w))
			q.m.p.Transparency = up < 0.015 and 1 or 0
			if t >= nextB then
				if a < 0 then
					bitsOf("GooDrop", q.g + V(0, 0.4, 0), nil, 2, 0.26, 4, 11, 0.5)
				elseif a < c.T then
					bitsOf("GooDrop", q.g + V(0, c.H * 0.85, 0), nil, 2, 0.4, 9, 6, 0.8)
				end
			end
		end
		if t >= nextB then
			nextB = t + (a < 0 and 0.2 or 0.09)
		end
	end
end
-- 天守：月の 光が 柱に なる
function MAKE.moon(h)
	local c, cols, hit = h.c, {}, false
	for i, x in h.xs do
		cols[i] = { g = h.pos + V(x, 0, -1.6), a = own(h, block(h.col, 1, Enum.PartType.Cylinder)), b = own(h, block(WHITE, 1, Enum.PartType.Cylinder)) }
	end
	return function(t)
		local a = t - h.warn
		if a >= 0 and not hit then
			hit = true
			play("charge", 1.5, 1)
			play("boom", 1.6, 0.7)
			for _, q in cols do
				for j = 0, 3 do
					add("Stroke_N", j % 2 == 0 and h.col or WHITE, 0.55, j * 0.05, function(u)
						local r = c.R * (1.2 + 0.5 * u)
						return CN(q.g + V(0, 0.3 + (j * 3.4 + 5 * u), 0)) * A(0, u * 5 + j, 0), V(r, 2, r), u
					end)
				end
				for j = 1, 8 do
					local ax = (rnd() * 2 - 1) * c.R
					add("Glint_N", j % 2 == 0 and WHITE or h.col, 0.6, rnd() * 0.2, function(u)
						return CN(q.g + V(ax, u * 9 + j * 0.4, 0.5)) * A(0, 0, u * 3), 0.9 * math.sin(PI * u), 0
					end)
				end
			end
		end
		local on = a >= 0 and 1 - out((a - c.T) / 0.35) or 0
		for _, q in cols do
			local w = a < 0 and 0.25 + 0.5 * math.clamp(t / h.warn, 0, 1) or c.R * 1.9 * out(a / 0.08) * (0.4 + 0.6 * on)
			for i, p in { q.a, q.b } do
				local r = w * (i == 1 and 1 or 0.55)
				p.Size, p.CFrame = V(30, r, r), CN(q.g + V(0, 15, 0)) * A(0, 0, PI / 2)
				p.Transparency = a < 0 and 0.7 or 1 - on * (i == 1 and 0.28 or 0.32)
			end
		end
	end
end

-- 空から おちる 形
local FALL = 0.32
local function fallers(name: string, k: number, o: any)
	return function(h: any)
		local c, list = h.c, {}
		for i, x in h.xs do
			local q: any = { m = own(h, mesh(name)), g = h.pos + V(x, 0, o.z or -0.4), r = rnd() * 6 }
			if o.neon then
				q.n = own(h, mesh(o.neon, o.neonCol or h.col))
			end
			list[i] = q
		end
		local hit, nextT = false, 0
		return function(t: number)
			local a = t - h.warn
			local top = 22
			for i, q in list do
				local y, sq = top, 1
				if a < -FALL then
					y = top + 14 * (1 - out(t / 0.6)) + math.sin(t * 45 + i) * 0.12 * math.min(1, t)
				elseif a < 0 then
					y = top * (1 - ((a + FALL) / FALL) ^ 2)
				else
					y = o.lift and top * out((a - 0.45) / 0.5) or 0
					sq = 1 - math.exp(-a * 12) * math.cos(a * 34) * (o.squash or 0)
				end
				local gone = math.clamp((a - (o.stay or 0.35)) / 0.3, 0, 1)
				local cf = CN(q.g + V(0, y * 1 + (o.up or 0) * k, 0)) * A(0, o.face and PI or 0, 0)
				if o.spin and a < 0 then
					cf *= A(t * 7 + q.r, t * 5, 0)
				elseif o.tilt then
					cf *= A(0, 0, a < 0 and math.sin(t * 9 + i) * 0.07 or o.tilt * (i % 2 == 0 and 1 or -1) * out(a / 0.1))
				end
				put(q.m, cf, V(k, k * sq, k))
				q.m.p.Transparency = gone
				if q.n then
					put(q.n, cf, V(k, k * sq, k))
					q.n.p.Transparency = math.max(gone, o.neonCol == nil and math.floor(t * 17) % 5 == 0 and 0.8 or 0)
				end
				if o.trail and a >= -FALL and a < 0 and t >= nextT then
					o.trail(q.g + V(0, y + 1, -0.3), h)
				end
			end
			if t >= nextT then
				nextT = t + 0.035
			end
			if a >= 0 and not hit then
				hit = true
				play(o.sound, o.pitch or 1, o.vol or 1)
				for _, q in list do
					slam(q.g, h.col, c.R, o.rock)
					if o.boom then
						o.boom(q.g, h)
					end
				end
			end
		end
	end
end
MAKE.roof = fallers("Sign", 1.25, { neon = "Sign_N", up = 1.3, tilt = 0.13, sound = "glass", pitch = 0.8, stay = 0.4, rock = false, boom = function(g, h)
	bitsOf("Chip_N", g + V(0, 1, 0), h.col, 8, 0.6, 14, 17, 0.6)
	K.zbolt(g + V(-2.5, 0.4, 0.6), g + V(2.5, 2.6, 0.6), WHITE, 6, 1, 0.2, 0.3)
end })
MAKE.magnet = fallers("Press", 1.55, { sound = "heavy", pitch = 0.55, vol = 1.3, lift = true, stay = 0.9, squash = 0.05 })
MAKE.ice = fallers("Icicle", 1.35, { sound = "glass", pitch = 1.15, stay = 0.16, rock = false, boom = function(g, h)
	bitsOf("Chip_N", g + V(0, 1.2, 0), h.col:Lerp(WHITE, 0.4), 8, 0.65, 11, 18, 0.65)
end })
MAKE.oni = fallers("Kanabo", 3.1, { sound = "bigBoom", vol = 1.2, lift = true, stay = 0.95, z = -1.4 })
MAKE.galaxy = fallers("Rock", 2.2, { neon = "Rock_N", neonCol = Color3.fromRGB(255, 130, 40), up = 0.7, spin = true, sound = "boom", vol = 1.2, stay = 0.25, trail = function(p, _h)
	K.tongue(p, V(rnd() - 0.5, 5, 0), 3.2, K.FIRE[2 + rnd(0, 2)], 0.28, 0, V(0, 2, 0))
	local a = rnd() * 6
	for i, c in { "ff5a1a", "ffc040" } do
		add("Aura_N", Color3.fromHex(c), 0.16, 0, function(u)
			local w = (2.5 - i * 0.7) * (1 - 0.6 * u)
			return CN(p + V(0, -1.4 + u * 2, 0)) * A(0, a, 0), V(w, (4.4 - i) * (1 - 0.3 * u), w), 0.15 + 0.85 * u
		end)
	end
end, boom = function(g, _h)
	blaze(g + V(0, 0, -0.8), 2.4, 5, 0.45)
	for i = -2, 2 do
		K.tongue(g + V(i * 0.8, 0.2, 0.2), V(i * 1.6, 3.4 - math.abs(i) * 0.8, 0), 1.5, K.FIRE[3 + math.abs(i) % 2], 0.35, 0)
	end
end })
-- ライブ会場：つり下げた 巨大スピーカーが ズドン
MAKE.melody = fallers("Speaker", 1.9, { neon = "Speaker_N", face = true, up = 1.7, sound = "bigBoom", vol = 1.1, lift = true, stay = 0.9, z = -1, squash = 0.06, boom = function(g, h)
	for i = 0, 2 do
		wave(g + V(0, 0.3 + i * 0.7, 0), i == 1 and WHITE or h.col, 7 - i * 1.4, 0.5, i * 0.07)
	end
end })
-- 鏡の迷宮：天井の 鏡が 落ちて くだける
MAKE.mirror = fallers("Shield", 3.6, { face = true, up = 0.62, tilt = 0.12, sound = "glass", pitch = 0.9, vol = 1.3, stay = 0.1, rock = false, boom = function(g, h)
	bitsOf("Shard", g + V(0, 1.6, 0), nil, 12, 1.1, 14, 19, 0.75)
	bitsOf("Chip_N", g + V(0, 1.2, 0), h.col, 6, 0.5, 11, 15, 0.6)
end })
-- 大聖堂：バラ窓の ステンドグラスが 落ちて くだける
MAKE.cathedral = fallers("Rose", 3.4, { face = true, up = 0.9, tilt = 0.1, sound = "glass", pitch = 0.8, vol = 1.3, stay = 0.1, rock = false, boom = function(g, h)
	for _, n in { "ShardB", "ShardG", "ShardY", "ShardR" } do
		bitsOf(n, g + V(0, 1.6, 0), nil, 4, 1, 14, 19, 0.75)
	end
	bitsOf("Chip_N", g + V(0, 1.2, 0), h.col, 5, 0.5, 11, 15, 0.6)
end })
-- 月夜の ライブ：流れ星
MAKE.moonlive = fallers("Star_N", 2.6, { up = 0.4, spin = true, sound = "boom", pitch = 1.5, vol = 0.9, stay = 0.16, trail = function(p, _h)
	add("Glint_N", rnd() < 0.5 and WHITE or Color3.fromHex("ffe08a"), 0.3, 0, function(u)
		return CN(p + V((rnd() - 0.5) * 0.1, 1 + u * 2, -0.2)) * A(0, 0, u * 3), 1.6 * (1 - u), 0.1
	end)
end, boom = function(g, h)
	bitsOf("Chip_N", g + V(0, 1, 0), h.col, 8, 0.6, 13, 18, 0.6)
	wave(g + V(0, 0.4, 0), WHITE, 4.5, 0.4, 0)
end })
-- 夜光の温室：毒の りんぷんが カーテンの ように ふる
function MAKE.papillon(h)
	local c, hit, nextT = h.c, false, 0
	return function(t)
		local on = t >= h.warn - 0.25 and t < h.warn + (c.T or 0.4)
		if t >= nextT and (on or t < h.warn) then
			nextT = t + (on and 0.03 or 0.14)
			for _, x in h.xs do
				local g = h.pos + V(x, 0, 0)
				local dx, z, a = (rnd() * 2 - 1) * c.R, -0.5 - rnd() * 1.4, rnd() * 6
				if on then
					add("Chip_N", rnd() < 0.3 and WHITE or h.col, 0.5, 0, function(u)
						return CN(g + V(dx + math.sin(a + u * 9) * 0.4, 17 * (1 - u), z)) * A(a, u * 9, 0), 0.4 * (1 - 0.5 * u), 0.1
					end)
				end
				if rnd() < (on and 0.3 or 0.5) then
					local flip = rnd() < 0.5 and 1 or -1
					add("Fly", nil, 0.9, 0, function(u, q)
						return CN(g + V(dx + flip * u * 2, on and 13 * (1 - u) or 0.6 + u * 3, z)) * A(-0.2, 0, flip * 0.4), V(0.7 * (0.35 + 0.65 * math.abs(math.cos(q * 17))), 0.7, 0.7) * math.min(1, (1 - u) * 4), 0
					end)
				end
			end
		end
		if t >= h.warn and not hit then
			hit = true
			play("swing", 0.6, 1.2)
			for _, x in h.xs do
				wave(h.pos + V(x, 0.3, 0), h.col, c.R * 1.5, 0.5)
			end
		end
	end
end
-- 発電所：空から 落雷
function MAKE.volt(h)
	local c, hit, nextZ = h.c, false, 0
	return function(t)
		if t >= nextZ and t < h.warn then
			nextZ = t + 0.17
			for _, x in h.xs do
				local p = h.pos + V(x + rnd() * 2 - 1, 0.2, 0)
				K.zbolt(p, p + V(rnd() * 2 - 1, 1 + 1.8 * t, 0), h.col, 4, 0.5, 0.13, 0.2)
			end
		end
		if t >= h.warn and not hit then
			hit = true
			play("zap", 0.7, 1.4)
			play("boom", 1.2, 0.8)
			for i, x in h.xs do
				local g = h.pos + V(x, 0, -0.8)
				for j = 0, 1 do
					local a = i * 2 + j
					add("Bolt_N", j == 0 and h.col or WHITE, 0.34 - j * 0.08, 0, function(u)
						return CN(g + V(0, 0, j * 0.3)) * A(0, a * 0.7, 0), V(j == 0 and 34 or 17, 30, 14), (u * 5) % 1 > 0.62 and 0.7 or u ^ 3
					end)
				end
				slam(g, h.col, c.R, true)
			end
		end
	end
end

-- 横から 走って くる
local function runner(h: any, build: (any, number) -> (CFrame, number, number) -> (), hz: number?)
	local c, list = h.c, {}
	for i = 1, c.N do
		list[i] = build(h, i)
	end
	return function(t: number)
		local a = t - h.warn
		for i, fn in list do
			local x = HazardConfig.runX(c, h.half, h.dir, math.max(a, 0), i)
			local y = HazardConfig.hop(x, h.half)
			-- 坂の かたむき（とび出る・とびおりる）
			local d = math.max(0, math.abs(x) - h.half + 1)
			local slope = math.clamp(0.18 * d * (x * h.dir < 0 and 1 or -1), -1.1, 1.1)
			fn(CN(h.pos + V(x, a < 0 and -60 or y, hz or 0)) * A(0, h.dir > 0 and 0 or PI, 0) * A(0, 0, d > 0 and math.atan(slope) or 0), a, d)
		end
	end
end
-- 足もとの 土けむり
local function dusty(col: Color3?, gap: number): (Vector3, number, number) -> ()
	local nextD = 0
	return function(at, a, d)
		if d < 1 and a >= nextD then
			nextD = a + gap
			local up = 0.6 + rnd()
			add("Puff", col, 0.42, 0, function(u)
				return CN(at + V(0, 0.3 + up * out(u), -1)) * A(u, rnd() * 0.02, u), (0.3 + 0.7 * out(u)) * (1 - u * 0.4), 0.3 + 0.7 * u
			end)
		end
	end
end
local function beastRun(body: string, leg: string, k: number, hips: { number }, eye: string?, sound: string, rate: number)
	return function(h: any)
		return runner(h, function(_, i)
			local b, e = own(h, mesh(body)), eye and own(h, mesh(eye, h.col)) or nil
			local legs = {}
			for j = 1, 4 do
				legs[j] = own(h, mesh(leg))
			end
			local dust, cried, nextH = dusty(nil, 0.07), false, 0
			return function(cf, a, d)
				if a > 0 and not cried then
					cried = true
					play(sound, 0.8 + i * 0.08, 1)
				end
				if a >= nextH and d < 1 then
					nextH = a + 0.16
					play("geta", 0.55, 0.5)
				end
				local w = a * rate + i * 1.7
				local air = d > 0 and 1 or 0
				local up = math.abs(math.sin(w)) * 0.45 * k
				local cf2 = cf * CN(0, up, 0) * A(0, 0, math.sin(w) * 0.09)
				put(b, cf2, k)
				if e then
					put(e, cf2, k)
				end
				for j, l in legs do
					local front = j <= 2
					local s = j % 2 == 0 and 1 or -1
					local sw = air > 0 and (front and 0.9 or -0.9) or math.sin(w * 1 + (front and 0 or 2.3) + s * 0.35) * 0.95
					put(l, cf2 * CN(V(front and hips[1] or -hips[2], hips[3], s * hips[4]) * k) * A(0, 0, sw), k)
				end
				dust((cf * CN(-2.6 * k, 0, 0)).Position, a, d)
				-- 目の 光が あとを ひく
				if e and a > 0 and math.floor(a * 40) % 2 == 0 then
					local p = cf2 * CN(2.2 * k, 3 * k, 0.5)
					add("Glint_N", h.col, 0.22, 0, function(u)
						return p, V(1.1, 0.35, 0.5) * (1 - u), 0.2 + 0.8 * u
					end)
				end
			end
		end)
	end
end
-- 蜂の巣の 王宮：ハチの 群れが ブーンと よこぎる
function MAKE.hive(h)
	return runner(h, function(_, i)
		local list, cried = {}, false
		for j = 1, 7 do
			list[j] = { m = own(h, mesh("Bee")), a = j * 0.9, r = j == 1 and 0 or 1.1 + (j % 3) * 0.45, k = 1.15 + (j % 3) * 0.3 }
		end
		return function(cf, a, _d)
			if a > 0 and not cried then
				cried = true
				play("swing", 1.7 + i * 0.1, 1)
			end
			for _, q in list do
				local w = a * 5 + q.a
				put(q.m, cf * CN(math.cos(w) * q.r * 1.3, 2.2 + math.sin(w * 1.3) * q.r * 0.8 + math.sin(a * 66 + q.a) * 0.07, math.sin(w) * 0.8) * A(0, -PI / 2 + 0.3 * math.sin(w), 0) * A(-0.15, 0, 0), q.k)
			end
		end
	end)
end
MAKE.duck = beastRun("Bull", "BullLeg", 1, { 1.15, 1.6, 1.95, 0.55 }, nil, "heavy", 17)
MAKE.beast = beastRun("Wolf", "WolfLeg", 1, { 0.75, 1.2, 1.8, 0.4 }, "Wolf_N", "claw", 21)
-- ごろごろ ころがる（大岩・歯車）
local function roller(name: string, sound: string, spark: boolean)
	return function(h: any)
		local R = h.c.R
		return runner(h, function()
			local m, dust, nextS = own(h, mesh(name)), dusty(nil, 0.06), 0
			return function(cf, a, d)
				local ang = -(h.c.Speed * a) / R
				local bump = name == "Rock" and math.abs(math.sin(ang * 1.5)) * 0.25 or 0
				put(m, CN(cf.Position + V(0, R + bump, -0.3)) * A(0, spark and 0.22 or 0, 0) * A(0, 0, ang * h.dir), name == "Rock" and R or V(R, R, R * 1.5))
				dust(cf.Position - V(h.dir * R * 0.5, 0, 0), a, d)
				if a >= nextS and a > 0 and d < 1 then
					nextS = a + 0.2
					play(sound, 0.7, 0.7)
					if spark then
						for _ = 1, 3 do
							local p, v = cf.Position + V(0, 0.2, 0.6), V(-h.dir * (8 + rnd() * 9), 4 + rnd() * 7, 0)
							add("Glint_N", h.col, 0.35, 0, function(u, t)
								return CN(p + v * t - V(0, 20 * t * t, 0)) * A(0, 0, u * 4), 0.7 * (1 - u), 0
							end)
						end
					else
						bitsOf("Rock", cf.Position + V(0, 0.2, 0), nil, 2, 0.25, 6, 10, 0.5)
					end
				end
			end
		end)
	end
end
MAKE.rock = roller("Rock", "boom", false)
MAKE.chrono = roller("Gear", "geta", true)
-- 忍者屋敷：大手裏剣
function MAKE.shadow(h)
	return runner(h, function()
		local m, n = own(h, mesh("Shuriken")), own(h, mesh("Shuriken_N", h.col))
		local nextT, nextS = 0, 0
		return function(cf, a, _d)
			local at = CN(cf.Position + V(0, h.c.R, -0.2)) * A(0, h.dir * 0.3, 0) * A(0, 0, -a * 26 * h.dir)
			put(m, at, V(2.5, 2.5, 4))
			put(n, at, V(2.5, 2.5, 4))
			if a > 0 and a >= nextT then
				nextT = a + 0.035
				local p, r = cf.Position + V(0, h.c.R, -0.8), a * 9
				add("Stroke_N", h.col, 0.2, 0, function(u)
					return CN(p) * A(PI / 2, 0, 0) * A(0, -r * h.dir, 0), V(2.7, 0.8, 2.7) * (1 - u * 0.35), 0.35 + 0.65 * u
				end)
			end
			if a > 0 and a >= nextS then
				nextS = a + 0.22
				play("swing", 1.3, 1)
			end
		end
	end)
end
-- 空の 島：竜巻
function MAKE.wind(h)
	return runner(h, function()
		local rings = {}
		for i = 1, 7 do
			rings[i] = { own(h, mesh("Stroke_N", i % 2 == 0 and h.col or WHITE)), own(h, mesh("Stroke_N", h.col, 0.45)) }
		end
		-- らせんの 風が 下から 上へ ひろがる
		local coils = {}
		for i = 1, 4 do
			coils[i] = own(h, mesh("Swirl_N", i % 2 == 0 and WHITE or h.col, 0.12))
		end
		local dust, nextS = dusty(Color3.fromRGB(200, 240, 225), 0.09), 0
		return function(cf, a, d)
			local grow = out(a / 0.3)
			for i, r in rings do
				local u = (i - 1) / 6
				local w = (0.8 + 2.7 * u ^ 1.2) * grow
				local at = cf.Position + V(math.sin(a * 4 + i * 0.7) * 0.5 * (0.4 + u) - h.dir * u * 1.6, 0.4 + u * (h.c.H - 0.8), -0.9)
				put(r[1], CN(at) * A(0.12 + 0.14 * math.sin(i * 2.1), a * (13 - i) + i, 0.12 * math.cos(i * 1.7)), V(w, 2.6, w))
				put(r[2], CN(at + V(0, 0.7, 0)) * A(-0.1, a * (11 - i) + i * 2, 0.1), V(w * 0.8, 3.4, w * 0.8))
			end
			for i, q in coils do
				local u = (i - 0.5) / 4
				local w = (0.75 + 2.5 * u ^ 1.2) * grow
				put(q, CN(cf.Position + V(math.sin(a * 4 + u * 4.2) * 0.5 * (0.4 + u) - h.dir * u * 1.6, u * h.c.H, -0.9)) * A(0.1, a * (15 - i * 2) + i * 1.7, 0.08), V(w, h.c.H / 6.4, w))
			end
			dust(cf.Position, a, d)
			if a > 0 and a >= nextS then
				nextS = a + 0.4
				play("swing", 0.5, 0.9)
			end
		end
	end, -0.6)
end

----------------------------------------------------------------- 入口
local function stop()
	local h = HazardFX.live
	HazardFX.live = nil
	if h then
		for _, x in h.parts do
			local p = typeof(x) == "Instance" and x or x.p
			p:Destroy()
		end
	end
end
function HazardFX.clear()
	stop()
	HazardFX.told = false
	for _, x in bits do
		x.p:Destroy()
	end
	table.clear(bits)
end

-- はじめての ときは 仕掛けの 名前を かえす
function HazardFX.on(info: any, sound: any): string?
	play = sound or play
	if info.e == "clear" then
		HazardFX.clear()
		return nil
	end
	local c = HazardConfig.get(info.k)
	if info.e ~= "warn" or not c or typeof(info.pos) ~= "Vector3" then
		return nil
	end
	stop()
	local h: any = { c = c, col = Color3.fromHex(c.Color), pos = info.pos, xs = info.xs or {}, dir = info.dir or 1, half = info.half or 30, warn = tonumber(info.warn) or HazardConfig.Warn, t = 0, parts = {}, draw = {} }
	h.life = h.warn + (c.Shape == "run" and HazardConfig.runTime(c, h.half) or c.T + 1.1)
	if c.Shape == "run" then
		table.insert(h.draw, arrows(h))
	else
		for _, x in h.xs do
			table.insert(h.draw, band(h, x, c.R))
		end
	end
	table.insert(h.draw, MAKE[info.k](h))
	HazardFX.live = h
	home()
	play("click", 0.6, 1.4)
	play("charge", 0.8, 0.5)
	if HazardFX.told then
		return nil
	end
	HazardFX.told = true
	return c.Name
end

-- 奥義の 時間停止の あいだは とまる
function HazardFX.pause(dur: number)
	local h = HazardFX.live
	if h then
		h.t -= dur
		h.hold = dur
	end
end

local function advance(dt: number)
	local h = HazardFX.live
	if h then
		h.t += dt
		if h.hold then
			h.hold -= dt
			if h.hold <= 0 then
				h.hold = nil
			end
		else
			for _, fn in h.draw do
				fn(h.t)
			end
			if h.t > h.life then
				stop()
			end
		end
	end
	for i = #bits, 1, -1 do
		local x = bits[i]
		x.t += dt
		if x.t >= x.life then
			x.p:Destroy()
			table.remove(bits, i)
		elseif x.t >= 0 then
			local cf, k, al = x.fn(x.t / x.life, x.t)
			put(x, cf, k)
			x.p.Transparency = math.clamp(al, 0, 1)
		end
	end
end
function step(dt: number)
	local ok, err = pcall(advance, math.min(dt, 0.1))
	if not ok then
		warn("[Hazard] " .. tostring(err))
		stop()
		table.clear(bits)
	end
	if not HazardFX.live and #bits == 0 and loop then
		loop:Disconnect()
		loop = nil
	end
end
HazardFX.MAKE = MAKE
HazardFX.step = advance

return HazardFX
