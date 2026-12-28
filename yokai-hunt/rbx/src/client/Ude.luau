--!strict
-- 刀「紅蓮の刀」の鬼の腕：無双では、地を割って生え、太刀に合わせて払い、つかみ、叩き潰す。奥義では、見上げる一本が拳を落とす
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local M = require(Shared.Config).M
local Fx, Puppet = require(script.Parent:WaitForChild("Fx")) :: any, require(script.Parent:WaitForChild("Puppet")) :: any
local Guren, Homura = require(script.Parent:WaitForChild("Guren")) :: any, require(script.Parent:WaitForChild("Homura")) :: any
local Ude = {}
local HOT, DEEP, CORE = Guren.HOT, Guren.DEEP, Guren.CORE
local FAR = CFrame.new(0, -400, 0)
local function ease(u: number): number u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function out(a: number): Vector3 return Vector3.new(math.cos(a), 0, math.sin(a)) end
local HIT = { harau = 0.30, nigiru = 0.36, tsubusu = 0.46, ougi = 1.30 } -- 当たる時刻（tools/oniude.py の HIT と同じ）
local TIP = { harau = "Middle2", nigiru = "Hand", tsubusu = "Hand", ougi = "Middle1" } -- 相手に当てる所

-- 腕を一本。使わない時は、地の底に置いておく
local function make(size: number): any
	if not RS:WaitForChild("Models"):FindFirstChild("oniude") then return nil end
	local s: any = { p = Puppet.new("oniude", size), size = size, parts = {}, see = -1, t = 0, reach = {} }
	for _, o in s.p.model:GetDescendants() do
		if o:IsA("BasePart") then if o.Transparency > 0.9 then o.Transparency = 1 else o.CastShadow = false; table.insert(s.parts, o) end end
	end
	s.spot = Fx.spot(Vector3.new(0, -400, 0))
	s.lamp = Instance.new("PointLight")
	s.lamp.Color, s.lamp.Range, s.lamp.Brightness, s.lamp.Shadows, s.lamp.Parent = HOT, 7 * size + 6, 0, false, s.spot
	s.ash = Fx.embers(s.spot, HOT, 12)
	s.ash.Enabled = false
	function s.look(a: number)
		a = math.floor(a * 20 + 0.5) / 20
		if a == s.see then return end
		s.see = a
		for _, q in s.parts do q.Transparency = 1 - a end
		s.lamp.Brightness, s.ash.Enabled = 1.9 * a, a > 0.3
	end
	-- 当たる瞬間の手の位置。立つ所を逆に決める
	function s.hand(clip: string): Vector3
		if not s.reach[clip] then
			s.p:play(clip, { from = (HIT :: any)[clip], restart = true, fade = 0 })
			s.p:update(0, CFrame.identity)
			s.reach[clip] = s.p:at((TIP :: any)[clip]).Position
		end
		return s.reach[clip]
	end
	function s.act(clip: string, base: CFrame, speed: number, from: number?)
		s.clip, s.base, s.speed, s.t, s.busy = clip, base, speed, from or 0, true
		s.p:play(clip, { restart = true, fade = 0, from = from or 0, speed = speed })
		s.spot.CFrame = base + Vector3.new(0, 0.5, 0)
	end
	function s.step(dt: number, show: number)
		if not s.busy then return end
		s.t += dt * s.speed
		s.p:update(dt, s.base)
		local eye = workspace.CurrentCamera.CFrame.Position
		local d = math.min((s.p:at("Fore").Position - eye).Magnitude, (s.p:at("Hand").Position - eye).Magnitude) / (s.size * M)
		local len = s.p.clip.len
		s.look(show * (0.15 + 0.85 * ease((d - 0.55) / 0.5)) * (s.p.clip.loop and 1 or 1 - ease((s.t - len + 0.12) / 0.10))) -- 視点のすぐ前では、透ける
		if not s.p.clip.loop and s.t >= len then s.rest() end
	end
	function s.rest() s.busy, s.clip = false, nil; s.p:update(0, FAR); s.spot.CFrame = FAR; s.look(0) end
	function s.drop() s.p:destroy(); s.spot:Destroy() end
	s.p:play("idle"); s.rest()
	return s
end
-- 地を割って生える所
local function birth(g: Vector3, k: number)
	Fx.geyser(g, 0.55 * k, HOT, DEEP); Fx.rocks(g, math.ceil(3 * k), 0.6 * k); Fx.dust(g, 0.8 * k)
	Fx.hoop(g + Vector3.new(0, 0.25, 0), 0.8 * k, 4.6 * k, 0.36, 0.7 * k, HOT)
	for i = 0, 5 do local a = i * 1.05 + k; Guren.blaze(g + out(a) * 0.62 * k * M, (0.55 + 0.2 * (i % 3)) * k * M, 0.38 + 0.06 * (i % 3), out(a) * 0.16 * M) end
end
---------------------------------------------------------------- 無双「焦熱」
local live: { [any]: any } = {}
-- 太刀に合わせる：右から払う・左からつかむ・締めは正面で叩き潰す。{ 動き, 立つ向き(度・相手から見て), 大きさの割合 }
local MOVE = { { "harau", 52 }, { "nigiru", -58 } }
function Ude.follow(key: any, on: boolean, cf: CFrame, dt: number)
	local a = live[key]
	if not a then
		if not on then return end
		local l = make(1.0)
		if not l then return end
		a = { list = { l, make(1.0) }, big = make(1.45), t = 0, still = 0, quiet = 0, n = 0, trail = 0 }
		live[key] = a
		Fx.sound("honoo_wareru", cf.Position, 0.9, 0.9)
	end
	a.t += dt; a.quiet += dt
	if a.hide then a.hide -= dt; if a.hide <= 0 then a.hide = nil end end
	local was = a.cf or cf
	a.cf = cf
	local v = (cf.Position - was.Position).Magnitude / math.max(dt, 1e-3)
	a.still = v < 0.8 * M and a.still + dt or 0
	local able = on and not a.hide
	-- 控えの一本は、立ち止まると横に生え、離れると沈む
	local g = a.list[1]
	local home = cf * CFrame.new(-1.75 * M, 0, 0.35 * M)
	if g.busy and (g.clip == "idle" or g.clip == "deru") then
		if not able or (g.base.Position - home.Position).Magnitude > 1.5 * M then g.act("shizumu", g.base, 1.2); Fx.dust(g.base.Position, 0.6)
		elseif g.clip == "deru" and g.t >= g.p.clip.len - 0.18 then g.clip, g.t = "idle", 0; g.p:play("idle", { fade = 0.25, speed = 1 }) end
	elseif able and not g.busy and a.still > 0.25 and a.quiet > (a.n == 0 and 0.2 or 0.9) then
		g.act("deru", home, 1.15); birth(home.Position, 1); Fx.sound("ji_wareru", home.Position, 0.7, 1.1)
	end
	if able and v > 1.2 * M then -- 走る間は、火の筋が地の下を付いてくる
		a.trail -= v * dt
		if a.trail <= 0 then a.trail = 0.55 * M; local q = (cf * CFrame.new(-0.95 * M, 0, 0.5 * M)).Position; Guren.blaze(q, (0.34 + math.random() * 0.2) * M, 0.42, Vector3.new(0, 0.05 * M, 0)) end
	end
	local any = false
	for _, s in { a.list[1], a.list[2], a.big } do s.step(dt, a.hide and 0 or 1); any = any or s.busy end
	if not on and not any then Ude.drop(key) end
end
-- 太刀を出してから 0.38 秒後に当たる（サーバーの hand.at と同じ）
function Ude.strike(key: any, step: number, last: boolean)
	local a = live[key]
	if not a or a.hide or not a.cf then return end
	if a.quiet < 0.3 and not last then return end -- 奥義の速い連ね斬りでは、間を置く
	a.n += 1; a.quiet = 0
	local f: CFrame = a.cf
	local to = (f * CFrame.new(0, 0, -2.3 * M)).Position
	local s = last and a.big or (a.list[2].busy and not a.list[1].busy) and a.list[1] or a.list[1].busy and not a.list[2].busy and a.list[2] or a.list[a.n % 2 + 1]
	local m = last and { "tsubusu", a.n % 2 == 0 and 72 or -72 } or MOVE[a.n % 2 + 1]
	local clip, hit = m[1] :: string, 0.38
	local lead = (HIT :: any)[clip] -- 動きの当たりを、傷の時刻に合わせる
	local w = s.hand(clip)
	local function stand(deg: number): CFrame
		local q = f.Rotation * CFrame.Angles(0, math.rad(deg), 0)
		return CFrame.new(to - q:VectorToWorldSpace(Vector3.new(w.X, 0, w.Z))) * q
	end
	-- 主人公と相手を隠さないよう、視点の手前になる側には立てない
	local base, other = stand(m[2] :: number), stand(-m[2] :: number)
	local eye = workspace.CurrentCamera.CFrame.Position
	local near, far = (base.Position - eye).Magnitude, (other.Position - eye).Magnitude
	if far > near and (last or near < (to - eye).Magnitude * 0.8) then base = other end
	local face = base.Rotation
	local wait, speed = math.max(0, hit - lead), math.max(1, lead / hit)
	task.delay(wait, function()
		if live[key] ~= a or a.hide then return end
		s.act(clip, base, speed)
		birth(base.Position, last and 1.3 or 0.85)
		Fx.sound(last and "honoo_wareru" or "ji_wareru", base.Position, last and 0.9 or 0.55, last and 0.85 or 1.15)
	end)
	task.delay(hit, function()
		if live[key] ~= a or a.hide then return end
		local p = to + Vector3.new(0, last and 0.3 or 0.95 * M, 0)
		local d = face.LookVector
		if last then
			s.p.freeze = 0.07
			for i = -1, 1 do Homura.split(to, CFrame.Angles(0, i * 0.7, 0):VectorToWorldSpace(d), 2.2 - math.abs(i) * 0.5, 0.9) end
			Fx.impact(p, d, 1.5, HOT); Fx.geyser(to, 1.0, HOT, DEEP); Fx.rocks(to, 8, 0.9); Fx.dust(to, 2); Fx.hoop(to + Vector3.new(0, 0.3, 0), 1.5, 12, 0.45, 1.1, HOT); Fx.card(p, "burst", 9, math.random(0, 360), HOT, 0.24, 1.7, 3, true)
			Fx.sound("slam", p, 1, 0.8); Fx.sound("honoo_fuku", p, 0.9, 0.85)
		elseif clip == "harau" then
			Homura.claw(p, 1.5 * M, 74, false, 0.42); Fx.sparks(p, 0.7); Fx.impact(p, d, 0.8, HOT)
			for i = -1, 1 do Guren.blaze(p + face.RightVector * i * 0.42 * M, 0.7 * M, 0.34, -face.RightVector * 0.5 * M) end
			Fx.sound("cut_heavy", p, 0.7, 0.8); Fx.sound("honoo_hashiru", p, 0.7, 0.9)
		else
			Fx.card(p, "burst", 5.5, math.random(0, 360), CORE, 0.2, 1.7, 3, true); Fx.impact(p, d, 0.9, HOT)
			for i = 0, 5 do Guren.blaze(p + out(i * 1.05) * 0.18 * M, 0.55 * M, 0.40, out(i * 1.05) * 0.55 * M + Vector3.new(0, 0.2 * M, 0)) end -- 指の間から、炎が漏れる
			Fx.sound("honoo_fuku", p, 0.75, 1.15); Fx.sound("slam", p, 0.5, 1.2)
		end
	end)
end
function Ude.hide(key: any, sec: number) local a = live[key]; if a then a.hide = sec; for _, s in { a.list[1], a.list[2], a.big } do if s.busy then s.rest() end end end end
function Ude.drop(key: any)
	local a = live[key]
	if not a then return end
	live[key] = nil
	for _, s in { a.list[1], a.list[2], a.big } do s.drop() end
end
---------------------------------------------------------------- 奥義「業火の拳」：斬るたびに地が割れ、巨きな腕が生えて、開き、握り、落とす
function Ude.new(mid: Vector3?): any
	local s = make(2.7)
	if not s then return nil end
	local o: any = { alive = true }
	function o.stop() if o.alive then o.alive = false; s.drop() end end
	function o.hand(n: number)
		if not mid then return end
		local low = Homura.floor(mid)
		Homura.split(low, out(n * 2.4), 2.6 + n % 3 * 0.5, 0.75) -- 割れ目が、斬るごとに増える
		Fx.sound("ji_naru", low, 0.5 + n * 0.06, 0.8 + n * 0.03)
	end
	-- low: 相手の足元, yaw: 主人公の向き, left: 当たるまでの秒
	function o.rise(low: Vector3, yaw: number, left: number)
		local w = s.hand("ougi")
		-- 視点から見て相手の向こうに立ち、手前へ倒れてくる。主人公とは反対の側へ、少し開く
		local c = workspace.CurrentCamera.CFrame
		local look = Vector3.new(c.LookVector.X, 0, c.LookVector.Z)
		look = look.Magnitude > 0.1 and look.Unit or CFrame.Angles(0, yaw, 0).LookVector
		local hero = CFrame.Angles(0, yaw, 0).LookVector -- 主人公から相手への向き
		local side = c.RightVector:Dot(hero) >= 0 and 1 or -1
		local away = (look + c.RightVector * side * 0.42).Unit
		local face = CFrame.lookAt(Vector3.zero, -away)
		local base = CFrame.new(low - face:VectorToWorldSpace(Vector3.new(w.X, 0, w.Z))) * face
		s.act("ougi", base, HIT.ougi / left)
		birth(base.Position, 2.6); Fx.rocks(base.Position, 12, 1.5); Fx.shake = math.max(Fx.shake, 0.9)
		Fx.sound("ji_wareru", nil, 1, 0.72); Fx.sound("honoo_wareru", nil, 1, 0.7); Fx.sound("roar_oni", nil, 0.8, 0.72)
		task.spawn(function()
			local t, lick, shut, done = 0, 0, false, false
			while o.alive and s.busy do
				local dt = math.min(0.05, task.wait())
				if not o.alive then return end
				t += dt; lick -= dt
				if not done then s.step(dt, 1) end
				local u = t * s.speed
				if lick <= 0 and u < 1.9 then -- 腕のまわりを、炎が昇る
					lick = 0.07
					local a = math.random() * 6.28
					Guren.blaze(base.Position + out(a) * (0.95 + 0.5 * math.random()) * M * 1.5, (1.1 + math.random()) * M, 0.5, Vector3.new(0, 0.8 * M, 0))
				end
				if u > 0.84 and not shut then -- 握った瞬間
					shut = true
					local p = s.p:at("Middle1").Position
					Fx.card(p, "burst", 13, 20, CORE, 0.2, 1.6, 3, true); Fx.sparks(p, 1.2); Fx.hoop(p, 1, 10, 0.35, 0.9, HOT); Fx.sound("honoo_fuku", nil, 0.9, 0.9)
					for i = 0, 7 do Guren.blaze(p + out(i * 0.79) * 0.4 * M, 1.1 * M, 0.45, out(i * 0.79) * 1.2 * M) end
				end
				if t >= left and not done then -- 拳は、地に食い込んで止まる
					done = true
					s.p.freeze = 0.12
				end
				if done then
					s.step(dt, 1 - ease((t - left - 0.75) / 0.45))
					if t > left + 1.25 then break end
				end
			end
			o.stop()
		end)
	end
	return o
end
-- 拳が落ちたあと：割れ目が八方へ走り、火柱が輪になって立ち、鬼の爪が十字に裂く
function Ude.boom(low: Vector3, mid: Vector3, f: Vector3, off: () -> boolean)
	for i = 0, 6 do Homura.split(low, CFrame.Angles(0, i / 7 * math.pi * 2 + 0.3, 0):VectorToWorldSpace(f), 4.6 + i % 2 * 1.4, 1.5) end
	for r = 1, 3 do task.delay(r * 0.09, function()
		if off() then return end
		local n = 5 + r * 2
		for i = 1, n do
			local d = out(i / n * math.pi * 2 + r)
			local p = low + d * r * 1.35 * M
			Fx.geyser(p, 1.35 - r * 0.2, r == 2 and CORE or HOT, DEEP)
			Guren.blaze(p, (2.5 - r * 0.35 + 0.5 * math.random()) * M, 0.75 + 0.1 * r, d * 0.5 * M + Vector3.new(0, 0.5 * M, 0))
		end
	end) end
	for i = 0, 1 do task.delay(0.10 + i * 0.09, function() if not off() then Homura.claw(mid + Vector3.new(0, 0.4 * M, 0), 5.2 * M, i == 0 and -28 or 28, i == 1, 0.7) end end) end
	for i = 1, 14 do task.delay(0.35 + i * 0.05, function() if not off() then local d = out(i * 2.4) * (1 + i * 0.22) * M; Fx.motes("ember", low + d, Vector3.yAxis, 1.2); if i % 3 == 0 then Guren.blaze(low + d, 0.8 * M, 0.7) end end end) end
end
return Ude
