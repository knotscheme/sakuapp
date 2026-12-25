--!strict
-- 無双の間、刀の元になった妖怪が背後に現れ、太刀に合わせて一緒に斬る（傷はサーバーが決める。ここは姿だけ）
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local M = require(Shared.Config).M
local Fx, Puppet = require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Puppet")) :: any
local Spirit = {}
local TAU = math.pi * 2
-- at: 打つ動き { 名前, 当たる時刻, 速さ, 前へ出る m, 横へ出る m }。hit: 太刀を出してから当たるまでの秒（サーバーの hand.at と同じ）
-- home(i, t): 控えている所（右, 上, 後ろ m）。see: 透け具合
local KIND: { [string]: any } = {
	yakusoku = { who = "oni", n = 1, idle = "idle", wake = { "roar", 0.35, 1.0 }, hit = 0.40, heavy = true, smoke = 7, fill = { 16, 4, 5, 0.22 }, eyes = { 0.052, 0.085, -0.135 },
		home = function(_, t) return Vector3.new(-1.75, 0, -0.2 + 0.05 * math.sin(t * 1.3)) end, rise = Vector3.new(0, 0, 0.6),
		at = { { "sweep", 1.16, 1.75, 0.5, 0.35 }, { "slam", 1.29, 1.85, 0.4, 0.9 }, { "backhand", 0.74, 1.4, 0.5, 0.35 } } },
	mumei = { who = "hero", n = 2, idle = "guard", wake = { "guard", 0, 1 }, fill = { 5, 4, 7, 0.04 }, smoke = 2.4, hit = 0.34, lead = 0, same = true,
		home = function(i, _) return Vector3.new(i == 1 and -1.5 or 1.5, 0, 0.7) end, rise = Vector3.new(0, 0, 0), at = {} },
	shiranagashi = { who = "katashiro", n = 3, idle = "idle", wake = { "idle", 0, 1 }, fill = { 214, 234, 255, 0.72 }, hit = 0.30, one = true,
		home = function(i, t) local a = t * 1.5 + i * TAU / 3; return Vector3.new(math.cos(a) * 1.9, 0.35 + 0.18 * math.sin(t * 2.3 + i), math.sin(a) * 0.7 - 0.35) end, rise = Vector3.new(0, 1.5, 0),
		at = { { "attack", 0.65, 1.6, 2.3, 0 } } },
	uemura = { who = "gaki", n = 4, idle = "idle", wake = { "leap", 0.3, 1 }, fill = { 20, 2, 5, 0.25 }, smoke = 2.6, hit = 0.34,
		home = function(i, _) return Vector3.new((i % 2 * 2 - 1) * (i > 2 and 1.0 or 1.9), 0, i > 2 and 0.55 or -0.25) end, rise = Vector3.new(0, 0, 2.2), over = 0.9,
		at = { { "leap", 0.80, 1.7, 2.3, 0.5 } } },
	honeshigure = { who = "karakasa", n = 1, idle = "idle", wake = { "spin", 0.2, 1 }, fill = { 16, 4, 5, 0.3 }, dim = 0.35, hit = 0.34,
		home = function(_, t) return Vector3.new(-1.35, 0.75 + 0.12 * math.sin(t * 1.9), 0.35) end, rise = Vector3.new(0, 2, 0),
		at = { { "spin", 0.90, 1.7, 2.9, 0.35 } } },
	tsujikaze = { who = "kamaitachi", n = 3, idle = "run", wake = { "run", 0, 1 }, fill = { 10, 26, 42, 0.3 }, hit = 0.30, one = true, pass = 6.5, ring = true,
		home = function(i, t) local a = -t * 3.4 + i * TAU / 3; return Vector3.new(math.cos(a) * 2.4, 0, math.sin(a) * 1.0 - 1.5) end, rise = Vector3.new(0, 0, 3),
		at = { { "slash", 0.70, 1.6, 2.6, 0 } } },
}
local TIP = { oni = { "Weapon", 1.55 }, hero = { "Weapon", 0.66 }, kamaitachi = { "SickleR", 0.5 } } :: { [string]: any }
local live: { [any]: any } = {}
local OUT = 0.9 -- 消えるまでの秒
local function ease(u: number): number u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function shade(s: any, a: number)
	for _, p in s.parts do p.Transparency = 1 - a end
	s.glow.FillTransparency, s.glow.OutlineTransparency = 1 - (1 - s.def.fill[4]) * math.sqrt(a), 1 - 0.95 * a
	for _, e in s.smoke do e.Enabled = a > 0.25 and not s.gone end
	s.lamp.Brightness = 1.7 * (s.def.dim or 1) * a
	for _, e in s.eyes do e.part.Transparency = 1 - a; e.trail.Enabled = a > 0.9 end
end
local function make(d: any, i: number, y: any, blade: string): any
	local p = Puppet.new(d.who)
	if d.who == "hero" then p:wield(blade) end
	local s = { p = p, def = d, i = i, parts = {}, smoke = {}, eyes = {}, act = nil, pos = nil :: Vector3?, yaw = 0 }
	for _, o in p.model:GetDescendants() do
		if o:IsA("BasePart") then
			o.CastShadow = false
			if o.Transparency > 0.9 then o.Transparency = 1 else table.insert(s.parts, o) end
		end
	end
	local g = Instance.new("Highlight")
	g.DepthMode, g.FillColor, g.OutlineColor = Enum.HighlightDepthMode.Occluded, Color3.fromRGB(d.fill[1], d.fill[2], d.fill[3]), y.hot
	g.Parent = p.model
	s.glow = g
	s.spot = Fx.spot(Vector3.zero)
	s.low = Fx.spot(Vector3.zero)
	s.low.Size = Vector3.new(d.smoke or 1.6, 0.4, d.smoke or 1.6)
	local e = Fx.aura(s.low, y.ink, Color3.new(0, 0, 0)) -- 足元から湧く、墨の煙。光らせない
	e.Rate, e.LightEmission, e.Speed, e.Lifetime = d.smoke and 7 * d.smoke or 7, 0, NumberRange.new(1, 4), NumberRange.new(0.8, 1.5)
	table.insert(s.smoke, e)
	if d.eyes then -- 闇の中で、眼だけが光り、尾を引く
		for i = 1, 2 do
			local t = Fx.trail(1, y.hot, 0.28)
			t.part.Shape, t.part.Size, t.part.Material, t.part.Color = Enum.PartType.Ball, Vector3.one * 0.17, Enum.Material.Neon, y.hot:Lerp(y.core, 0.55)
			t.trail.LightEmission, t.trail.LightInfluence = 1, 0
			s.eyes[i] = t
		end
	end
	local fire = Fx.embers(s.spot, y.hot, d.heavy and 16 or 6) -- 立ちのぼる火の粉（刀の色）
	table.insert(s.smoke, fire)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = y.hot, d.heavy and 16 or 9, 0, false, s.spot
	s.lamp = l
	if TIP[d.who] then s.trail = Fx.trail(1, y.hot, d.heavy and 0.3 or 0.2); s.trail.trail.Color = ColorSequence.new(y.hot, y.deep) end
	p:play(d.wake[1], { from = d.wake[2], speed = d.wake[3] })
	shade(s, 0)
	return s
end
local function drop(a: any) for _, s in a.list do s.p:destroy(); game:GetService("Debris"):AddItem(s.spot, 1.5); s.low:Destroy(); for _, e in s.eyes do e.part:Destroy() end; if s.trail then s.trail.part:Destroy() end end end
-- 太刀を出した。step: 何太刀目（奥義では何度目か）, last: 締めの太刀, clip/speed: 本人の動き
function Spirit.strike(key: any, step: number, last: boolean, clip: string?, speed: number?)
	local a = live[key]
	if not a or a.off then return end
	local d = a.def
	for _, s in a.list do
		if d.one and s.i ~= (step - 1) % d.n + 1 and not last then continue end
		if d.same then
			if clip then s.act = { m = { clip, 0, speed or 1, 1.0, 0 }, t = -0.09 * s.i, hit = d.hit, go = false } end
		else
			local m = d.at[d.heavy and (last and 2 or (step - 1) % 2 == 0 and 1 or 3) or 1]
			s.act = { m = m, t = d.one and last and -0.07 * (s.i - 1) or 0, hit = d.hit, go = false, wide = last }
		end
	end
	if d.heavy then a.boom = { t = d.hit, last = last } end
end
-- 毎コマ。on: 無双か奥義の間, cf: 足元, wake: 目覚めてからの秒
function Spirit.update(key: any, on: boolean, blade: string, y: any, cf: CFrame, dt: number, mine: boolean)
	local a = live[key]
	if a and a.blade ~= blade then drop(a); live[key] = nil; a = nil end
	if not a then
		if not on then return end
		local d = KIND[blade] or KIND.mumei
		a = { def = d, blade = blade, list = {}, t = 0, a = 0 }
		for i = 1, d.n do a.list[i] = make(d, i, y, blade) end
		live[key] = a
	end
	local d = a.def
	a.t += dt
	if on then a.off = nil elseif not a.off then a.off = 0 end
	if a.off then
		if a.off == 0 then for _, s in a.list do s.gone = true; Fx.motes(y.motes or "ember", s.spot.Position + Vector3.new(0, 3, 0), Vector3.yAxis, 2.4) end; Fx.sound("soul", a.list[1].spot, 0.55, d.heavy and 0.7 or 1.1) end
		a.off += dt
		if a.off > OUT then drop(a); live[key] = nil; return end
	end
	local see = a.off and 1 - ease(a.off / OUT) or ease((a.t - 0.18) / 0.4)
	local born = ease((a.t - 0.15) / 0.5)
	for _, s in a.list do
		local h = d.home(s.i, a.t)
		local face = a.t < 0.75 -- 目覚めの間は、真後ろに立ち上がる
		if d.rise and born < 1 then h += d.rise * (1 - born) end
		if d.over then h += Vector3.new(0, d.over * math.sin(born * math.pi), 0) end
		if d.heavy and face then h = Vector3.new(0.35, 0, 2.5) end
		if d.who == "katashiro" and face then h += Vector3.new(0, 0, 1.5) end
		local out, side = 0, 0
		local c = s.act
		if c then
			c.t += dt
			if c.t >= 0 and not c.go then
				c.go = true
				s.p:play(c.m[1], { from = d.same and 0 or math.max(0, c.m[2] - c.hit * c.m[3]), speed = c.m[3], fade = 0.07, restart = true })
			end
			if c.go then
				local u = c.t < c.hit and ease(c.t / c.hit) or 1 - ease((c.t - c.hit - 0.18) / 0.42)
				out, side = c.m[4] * u, c.m[5] * u
				if d.pass and c.t >= c.hit then out = c.m[4] + (d.pass - c.m[4]) * ease((c.t - c.hit) / 0.22) end
				if c.t > c.hit + 0.62 then s.act = nil; s.p:play(d.idle, { fade = 0.2 }) end
			end
		elseif s.p.name ~= d.idle and s.p:done() then s.p:play(d.idle, { fade = 0.25 }) end
		local x = h.X
		if side > 0 then x = x - math.sign(x) * math.min(math.abs(x), side) end
		local up = h.Y
		if d.who == "karakasa" and out > 0 then up = h.Y * (1 + 0.5 * math.sin(math.min(1, out / 2.9) * math.pi)) end
		local back = d.ring and out > 0 and h.Z * (1 - math.min(1, out / 2.6)) or h.Z
		if d.ring and out > 0 then x += ((c and c.wide and (s.i - 2) * 1.5 or 0) - x) * math.min(1, out / 2.6) end
		if a.off then up += 0.7 * ease(a.off / OUT) end -- 煙のように、昇りながらほどける
		local want = cf * Vector3.new(x * M, up * M, (back - out) * M)
		s.pos = s.pos and s.pos:Lerp(want, 1 - math.exp(-dt * (c and 26 or 12))) or want
		local _, yaw = cf:ToOrientation()
		if d.ring and not c and s.was then local v = want - s.was; if v.Magnitude > 0.01 then yaw = math.atan2(-v.X, -v.Z) end end
		s.was = want
		s.yaw += math.atan2(math.sin(yaw - s.yaw), math.cos(yaw - s.yaw)) * math.min(1, dt * 16)
		s.p:update(dt, CFrame.new(s.pos) * CFrame.Angles(0, s.yaw, 0))
		s.spot.CFrame = CFrame.new(s.p:at("Hips").Position)
		s.low.CFrame = CFrame.new(s.pos + Vector3.new(0, 0.3, 0))
		for i, e in s.eyes do
			local q, h_ = d.eyes, s.p:at("Head")
			local v = h_ * (Vector3.new(i == 1 and -q[1] or q[1], q[2], q[3]) * M)
			e.part.CFrame = CFrame.new(v)
			e.a.Position, e.b.Position = Vector3.new(0, 0.07, 0), Vector3.new(0, -0.07, 0)
		end
		if s.trail then
			local q = TIP[d.who]
			local w = s.p:at(q[1])
			local t0, t1 = w * Vector3.new(0, q[2] * 0.45 * M, 0), w * Vector3.new(0, q[2] * M, 0)
			Fx.edge(s.trail, t0, t1, c ~= nil and c.go and c.t < c.hit + 0.16 and c.t > c.hit - 0.24)
		end
		if c and c.go and not c.arc and d.heavy and c.t > c.hit - 0.10 then -- 金棒が風を割る、墨の大きな弧
			c.arc = true
			local down = c.m[1] == "slam"
			Fx.slash(CFrame.new(s.pos + Vector3.new(0, 1.35 * M, 0)) * CFrame.Angles(0, s.yaw, 0), down and 86 or c.m[1] == "sweep" and 6 or -8, down and 11 or 12, down and 4 or 3.4, y.hot, 0.34, c.m[1] ~= "sweep", y.ink, y.core)
			Fx.sound("swing_heavy", s.spot, 1, 0.66)
		end
		shade(s, see)
	end
	if a.boom then
		a.boom.t -= dt
		if a.boom.t <= 0 then -- 金棒が地を打つ
			local last = a.boom.last
			a.boom = nil
			local w = a.list[1].p:at("Weapon") * Vector3.new(0, 1.5 * M, 0)
			local g = Vector3.new(w.X, cf.Y + 0.1, w.Z)
			Fx.sound(last and "slam" or "club", w, last and 1 or 0.8, last and 0.85 or 0.95)
			Fx.dust(g, last and 2 or 1); Fx.rocks(g, last and 8 or 3, last and 1 or 0.6)
			if last then Fx.ring(g, 13, 0.4) end
			if mine then Fx.hit(last and 1.6 or 0.9) end
		end
	end
end
function Spirit.drop(key: any) local a = live[key]; if a then drop(a); live[key] = nil end end
return Spirit
