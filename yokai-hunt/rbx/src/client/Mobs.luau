--!strict
-- 小さな敵の表示。位置はサーバーの約束（Plan）から毎コマ求める
local RS, Http, Tween = game:GetService("ReplicatedStorage"), game:GetService("HttpService"), game:GetService("TweenService")
local Shared = RS:WaitForChild("Shared")
local C, Rules, Stage = require(Shared.Config), require(Shared.Rules), require(Shared.Stage)
local Fx, Puppet = require(script.Parent:WaitForChild("Fx")), require(script.Parent:WaitForChild("Puppet"))
local Lion = require(script.Parent:WaitForChild("Lion")) :: any
local Shio = require(script.Parent:WaitForChild("Shio")) :: any
local Nue = require(script.Parent:WaitForChild("Nue")) :: any
local Yo2 = require(script.Parent:WaitForChild("Yo2")) :: any
local Yo3 = require(script.Parent:WaitForChild("Yo3")) :: any
local Dan13 = require(Shared.Dan13) :: any
local M = C.M
local Mobs = { list = {} :: { [any]: any } }
local TOP = { kageboshi = "Lens", karakasa = "Eye", mokugyo = "Crown", bakegani = "StalkL", uwabaki = "Tab", tobibako = "Za", danhen = "Hips", onpumushi = "Kuki", onpuren = "Kuki", yopiano = "Futa" }
local SILK = Color3.fromRGB(226, 228, 222)
local p_walk = { walk = true, run = true, hop = true }
local WALL = 16.1 -- 見えている井戸の壁までの半径(m)。判定に使う円より外側
local function ground(x: number, z: number): Vector3 return Vector3.new(x, Stage.y(z) + Stage.lift(-x / M, z / M) * M, z) end
-- 攻撃が、目に見える形で届く：風の筋・飛沫・地を打つ波・舌
local function show(m: any, h: any)
	local dx, dz = Rules.dir(m.face)
	local at = m.cf.Position
	if h.kind == "lines" and m.def.attacks[m.plan.attack].water then -- 海の水が、壁になって走る／柄杓の水が、筋になって飛ぶ
		for i = 1, h.n do
			local lx, lz = Rules.dir(Rules.lineYaw(m.face, i, h.n, h.spread))
			Fx.surge(ground(at.X, at.Z), Vector3.new(lx, 0, lz), h.len * M, h.speed * M * m.plan.s, h.width * M)
		end
		Fx.sound(h.n == 1 and "surge" or "splash", m.spot, h.n == 1 and 1.2 or 0.8)
	elseif h.slam then
		local cx, cz = Rules.center(h, m.plan, m.cf.X, m.cf.Z, m.face, M)
		local p = ground(cx, cz)
		Fx.dust(p, h.slam); Fx.rocks(p, math.floor(4 * h.slam), 0.55 * h.slam)
		Fx.sound(m.def.big and "slam" or "stomp", p, math.min(1.1, 0.5 + 0.25 * h.slam), math.max(0.8, 1.12 - 0.12 * h.slam))
		Fx.hit(0.45 * h.slam)
		if h.kind == "ring" then Fx.ring(p, h.r * M, (h.to - h.from) / m.plan.s) end
		if Stage.n == 3 and m.kind ~= "ushioni" or m.plan.attack and m.def.attacks[m.plan.attack].water then Fx.splash(p, h.slam) end
		if m.kind == "tsuchigumo" and m.plan.clip == "erupt" then Fx.rocks(p, 9, 1.2); Fx.hit(1) end
	elseif h.kind == "lines" and m.def.attacks[m.plan.attack].light then -- 鏡の目から放つ、三筋の光
		local eye = m.p:at("Hitomi").Position
		for i = 1, h.n do
			local lx, lz = Rules.dir(Rules.lineYaw(m.face, i, h.n, h.spread))
			local tip = ground(at.X, at.Z) + Vector3.new(lx, 0, lz) * h.len * M + Vector3.new(0, 1.6, 0)
			Fx.streak(eye, tip, 2.1, Color3.fromRGB(96, 178, 190), 0.5); Fx.streak(eye, tip, 0.8, Color3.fromRGB(232, 250, 250), 0.42)
		end
		Fx.impact(eye, Vector3.new(dx, 0, dz), 1, Color3.fromRGB(170, 230, 236)); Fx.sound("break", m.spot, 0.6, 1.7); Fx.sound("swing_heavy", m.spot, 0.9, 1.5); Fx.hit(0.7)
	elseif h.kind == "lines" and h.pull then -- 指先から放つ、三筋の絹糸。張って、手元へ引き戻す
		local hand = m.p:at("HandR").Position
		for i = 1, h.n do
			local lx, lz = Rules.dir(Rules.lineYaw(m.face, i, h.n, h.spread))
			local tip = ground(at.X, at.Z) + Vector3.new(lx, 0, lz) * h.len * M + Vector3.new(0, 1.2, 0)
			local sec = h.len / h.speed / m.plan.s
			for k = 1, 3 do task.delay(sec * (k - 1) / 3, function() Fx.streak(hand:Lerp(tip, (k - 1) / 3), hand:Lerp(tip, k / 3), 0.42, SILK, 0.9 - 0.15 * k) end) end
			task.delay(sec, function() Fx.streak(hand, tip, 0.2, SILK, 0.55); Fx.motes("ash", tip, Vector3.yAxis, 1) end)
		end
		Fx.sound("rustle", at, 1, 1.5)
	elseif h.kind == "lines" and m.def.attacks[m.plan.attack].ice then -- 撥のひと打ちが、霜の筋になって走る
		for i = 1, h.n do
			local lx, lz = Rules.dir(Rules.lineYaw(m.face, i, h.n, h.spread))
			Fx.frost(ground(at.X, at.Z), Vector3.new(lx, 0, lz), h.len * M, h.speed * M * m.plan.s, 0.75)
		end
		Fx.sound("sham" .. h.n % 3 + 1, m.spot, 1.2)
	elseif h.kind == "lines" and m.def.attacks[m.plan.attack].souls then -- 口から吐く、青い人魂。地を這って走る
		local from = m.p:at("Head").Position
		for i = 1, h.n do
			local lx, lz = Rules.dir(Rules.lineYaw(m.face, i, h.n, h.spread))
			local dir = Vector3.new(lx, 0, lz)
			local sec = h.len / h.speed / m.plan.s
			local o = Fx.spot(from, sec + 0.9)
			Fx.aura(o, Color3.fromRGB(150, 214, 240), Color3.fromRGB(40, 90, 150)); local e = Fx.embers(o, Color3.fromRGB(130, 200, 235), 60)
			local g = Instance.new("PointLight"); g.Color, g.Range, g.Brightness, g.Shadows, g.Parent = Color3.fromRGB(120, 190, 225), 16, 2.4, false, o
			local a, b = ground(at.X, at.Z) + dir * 1.6 * M + Vector3.new(0, 1.9, 0), ground(at.X, at.Z) + dir * h.len * M + Vector3.new(0, 1.9, 0)
			Tween:Create(o, TweenInfo.new(sec * 0.16, Enum.EasingStyle.Linear), { Position = a }):Play()
			task.delay(sec * 0.16, function() Tween:Create(o, TweenInfo.new(sec * 0.84, Enum.EasingStyle.Linear), { Position = b }):Play() end)
			task.delay(sec, function() e.Rate = 0; Tween:Create(g, TweenInfo.new(0.5), { Brightness = 0 }):Play() end)
		end
		Fx.sound("rustle", m.spot, 0.9, 0.7)
	elseif h.kind == "ring" and m.def.attacks[m.plan.attack].ice then
		for k = 1, 3 do task.delay((h.to - h.from) / m.plan.s * (k - 0.4) / 3, function()
			for i = 1, 4 + k * 3 do local a = i / (4 + k * 3) * 6.283 + k; Fx.bloom(ground(at.X, at.Z) + Vector3.new(math.cos(a), 0, math.sin(a)) * h.r * M * k / 3, 0.7 + 0.16 * k, 0.6) end
		end) end
		Fx.sound("sham3", m.spot, 1.4, 0.7); Fx.sound("break", at, 0.6, 1.4); Fx.hit(0.8)
	elseif h.kind == "lines" and m.def.attacks[m.plan.attack].wind then
		for i = 1, h.n do
			local lx, lz = Rules.dir(Rules.lineYaw(m.face, i, h.n, h.spread))
			Fx.gust(ground(at.X, at.Z) + Vector3.new(0, 2.6, 0), Vector3.new(lx, 0, lz), h.len * M, h.speed * M * m.plan.s)
		end
	elseif h.kind == "ring" then
		Fx.wave(ground(at.X, at.Z), h.r * M, (h.to - h.from) / m.plan.s)
	elseif h.kind == "spot" and m.plan.tx then
		local p = ground(m.plan.tx, m.plan.tz)
		if m.kind == "tsuchigumo" then Fx.web(p, h.r * M, SILK, h.to - h.from + 0.9); Fx.sound("rustle", p, 1, 0.8) elseif h.poison then Fx.venom(p, h.r * M, 1.6) elseif m.def.attacks[m.plan.attack].whirl then Fx.splash(p, 1.6) else Fx.mudhand(p, h.r * M) end
	end
	if h.kind == "circle" and m.plan.attack and m.def.attacks[m.plan.attack].bolt then Nue.bolt(ground(at.X + dx * h.at * M, at.Z + dz * h.at * M)); Fx.hit(1.1) end
	local _ = dx + dz
end

local function add(o: Instance): any
	local kind = o:GetAttribute("Kind") :: string
	local m = { o = o, id = o:GetAttribute("Uid"), kind = kind, def = C.mobs[kind], p = Puppet.new(C.mobs[kind].like or kind, C.mobs[kind].size), cf = CFrame.identity, slip = Vector3.zero, e = 0, freeze = 0, stamp = "", alive = true, cues = {}, born = os.clock(), hp = o:GetAttribute("Max") }
	local b = Instance.new("BillboardGui") -- 斬ると出る、細い体力
	b.Size, b.StudsOffsetWorldSpace, b.AlwaysOnTop, b.Enabled, b.LightInfluence = UDim2.fromOffset(54, 5), Vector3.new(0, 0, 0), true, false, 0
	local back, fill = Instance.new("Frame"), Instance.new("Frame")
	back.Size, back.BackgroundColor3, back.BackgroundTransparency, back.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromRGB(14, 14, 16), 0.35, 0
	fill.Size, fill.BackgroundColor3, fill.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromRGB(176, 58, 44), 0
	back.Parent, fill.Parent = b, back
	local spot = Fx.spot(Vector3.zero)
	b.Parent = spot
	m.bar, m.fill, m.spot = b, fill, spot
	if kind == "umibozu" then m.shio = Shio.new(m) end
	if m.def.souls then m.nue = Nue.new(m) end
	if m.def.ashi or kind == "tobibako" or m.def.hen then Yo2.new(m) end
	if m.def.retsu then Yo3.new(m, Mobs.list) end
	return m
end
-- 雲外鏡のひび：鏡の面に貼り付いた、青白い細い筋。割れると広がる（骨 Head から見た位置、m）
local HIBI = { { -0.06, 0.17, -0.21, 0.27 }, { -0.21, 0.27, -0.20, 0.35 }, { -0.21, 0.27, -0.32, 0.25 }, { 0.08, -0.12, 0.20, -0.21 }, { 0.20, -0.21, 0.20, -0.31 }, { 0.20, -0.21, 0.33, -0.17 }, { -0.10, -0.11, -0.17, -0.22 }, { -0.17, -0.22, -0.28, -0.22 }, { -0.17, -0.22, -0.13, -0.33 }, { 0.10, 0.14, 0.19, 0.28 }, { 0.10, 0.14, 0.33, 0.12 } }
local function hibi(m: any, dt: number)
	if not m.hibi then
		m.hibi, m.ware = {}, 0
		for i in HIBI do
			local p = Fx.spot(Vector3.zero) :: any
			p.Material, p.Color, p.Transparency = Enum.Material.Neon, Color3.fromRGB(150, 226, 232), 0.15
			m.hibi[i] = p
		end
	end
	m.ware = math.min(1, m.ware + dt / 0.35)
	local h, k = m.p:at("Head"), m.p.m
	for i, q in HIBI do
		local a, b = Vector3.new(q[1], q[2], 0), Vector3.new(q[3], q[4], 0)
		local u = math.clamp(m.ware * 2 - (i % 3 == 1 and 0 or 1), 0, 1)
		local z = function(v: Vector3): Vector3 return Vector3.new(v.X, v.Y, -0.084 - 0.020 * (1 - (v.Magnitude / 0.36) ^ 2)) end -- 鏡のふくらみに沿わせる
		local s, e = h * (z(a) * k), h * (z(a:Lerp(b, math.max(u, 0.01))) * k)
		m.hibi[i].Size = Vector3.new(0.012 * k, 0.006 * k, (e - s).Magnitude)
		m.hibi[i].CFrame = CFrame.lookAt(s, e, h.LookVector)
	end
end
local function clear(m: any) if m.hibi then for _, p in m.hibi do p:Destroy() end; m.hibi = nil end end
-- 天井から吊る糸。from: 骨の名 / 上の端は、真上へ h
local function strings(m: any, bones: { string }, h: number, w: number, alpha: number)
	if not m.lines then
		local p = Fx.spot(Vector3.zero)
		p.CFrame = CFrame.identity
		m.lines = { p = p }
		for _, n in bones do
			local a, b, l = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
			a.Parent, b.Parent = p, p
			l.Attachment0, l.Attachment1, l.FaceCamera, l.Segments, l.LightEmission, l.LightInfluence, l.Color = a, b, true, 4, 0.7, 0.25, ColorSequence.new(SILK)
			l.CurveSize0, l.CurveSize1 = 0, 0
			l.Parent = p
			table.insert(m.lines, { n, a, b, l })
		end
	end
	for i, q in m.lines do
		if type(i) == "number" then
			local from = m.p:at(q[1]).Position
			local sway = Vector3.new(math.noise(os.clock() * 0.6, i, m.id), 0, math.noise(os.clock() * 0.5, m.id, i)) * 1.1
			q[2].Position, q[3].Position = from, Vector3.new(m.cf.X + (from.X - m.cf.X) * 0.35, m.cf.Y + h, m.cf.Z + (from.Z - m.cf.Z) * 0.35) + sway
			q[4].Width0, q[4].Width1, q[4].Transparency = w, w * 0.6, NumberSequence.new(alpha, math.min(1, alpha + 0.35))
		end
	end
end
local function drop(m: any)
	if m.def.still or m.def.yield then Fx.dust(m.cf.Position, 1.5); Fx.sound("rustle", m.cf.Position, 0.9, 0.7) end
	if m.tan then m.tan:destroy() end
	if m.lines then m.lines.p:Destroy() end
	clear(m)
	if m.def.giant then Lion.drop(m) end
	if m.shio then Shio.drop(m.shio) end
	if m.nue then Nue.drop(m.nue) end
	if m.yo2 then Yo2.drop(m) end
	if m.yo3 then Yo3.drop(m) end
	m.p:destroy()
	m.spot:Destroy()
	Mobs.list[m.o] = nil
end
local function read(m: any, now: number)
	local s = m.o:GetAttribute("Plan")
	if not s or s == m.stamp then return end
	m.stamp = s
	local old, p = m.plan, Http:JSONDecode(s :: string)
	m.plan = p
	m.root = Puppet.load(m.def.like or m.kind, p.clip)
	if old then
		local x, z = Rules.pose(p, now, m.root, M)
		local v = Vector3.new(m.cf.X - x, 0, m.cf.Z - z)
		m.slip = v.Magnitude < 12 and v or Vector3.zero
	end
	m.cues = {}
	if m.kind == "bakedanuki" and (p.clip == "kama") ~= (m.tan ~= nil) then -- 化ける：体ごと、偽物と同じ茶釜に替える。的の高さでも見分けられない
		if m.tan then m.p:destroy(); m.p, m.tan = m.tan, nil; m.p.model.Parent = workspace
		else m.tan = m.p; m.tan.model.Parent = nil; m.p = Puppet.new("kama", C.mobs.kama.size) end
		Fx.dust(m.cf.Position, 1.6); Fx.sound("rustle", m.cf.Position, 1, 0.7)
	end
	m.p:play(p.clip, { from = p.from, fade = m.def.giant and (p.clip == "die" and 0.9 or p.from and 0 or 0.2) or (p.clip == "hit" or p.clip == "die" or p.clip == "broken") and 0.06 or 0.16, speed = p.s })
	m.sprayed = false
	if m.def.size and (p.clip == "roar" or not m.cried and p.clip ~= "idle") then -- 大物は、姿を見せた時と怒った時に、腹に響く声で吠える
		m.cried = true
		Fx.sound("roar_" .. m.kind, m.spot, 1); Fx.hit(m.def.boss and 1.1 or 0.6)
	elseif p.attack or p.clip == "die" or p.clip == "roar" or p.clip == "rise" or p.clip == "fall" then Fx.sound("v_" .. m.kind, m.spot, m.def.boss and 0.9 or 0.6, p.clip == "die" and 0.8 or p.clip == "fall" and 1.12 or 1) end
end
function Mobs.update(State: Instance, now: number, dt: number)
	for _, o in State:GetChildren() do
		if o.Name == "Mob" and not Mobs.list[o] and o:GetAttribute("Plan") and o:GetAttribute("Uid") then Mobs.list[o] = add(o) end
	end
	for o, m in Mobs.list do
		if o.Parent ~= State then
			drop(m)
			continue
		end
		read(m, now)
		local x, z, y, e = Rules.pose(m.plan, now, m.root, M)
		m.slip *= math.exp(-dt * 10)
		local _, cy = m.cf:ToOrientation()
		m.yaw = os.clock() - m.born < 0.1 and y or cy + Rules.wrap(y - cy) * math.min(1, dt * 14)
		m.lift = (m.lift or 0) + (Stage.lift(-(x + m.slip.X) / M, (z + m.slip.Z) / M) * M - (m.lift or 0)) * math.min(1, dt * 12)
		local flat = CFrame.new(x + m.slip.X, Stage.y(z + m.slip.Z) + m.lift, z + m.slip.Z) * CFrame.Angles(0, m.yaw, 0)
		m.cf = flat
		-- 井戸の壁：腹を壁へ向けて貼り付く。走る時は壁に沿い、毒を落とす時は頭を下へ
		local w = m.plan.wall
		m.stick = math.clamp((m.stick or 0) + (w and dt / 0.75 or -dt / 0.45), 0, 1)
		if w then
			local a = w[4] + w[5] * math.max(0, now - m.plan.t0)
			local n = Vector3.new(math.cos(a), 0, -math.sin(a)) -- 壁から中心へ
			local side = Vector3.new(math.sin(a), 0, math.cos(a)) * (w[5] < 0 and -1 or 1)
			local look = w[5] ~= 0 and side or (Vector3.new(0, -1, 0) + side * 0.25).Unit
			m.high = CFrame.fromMatrix(Vector3.new(-w[1], Stage.h(w[2]) + w[6], w[2]) * M - n * WALL * M, look:Cross(n), n)
			m.hang = m.hang and m.hang:Lerp(m.high, math.min(1, dt * 7)) or m.high
		end
		if m.stick > 0 and m.hang then
			local u = m.stick * m.stick * (3 - 2 * m.stick)
			m.cf = flat:Lerp(m.hang, u)
		else m.hang = nil end
		m.up, m.over = o:GetAttribute("Air") == true, o:GetAttribute("Over") == true
		m.e, m.face = e, y
		if m.yo2 then m.cf = Yo2.step(m, dt) end
		if m.yo3 then Yo3.step(m) end
		if m.freeze > 0 then
			m.freeze -= dt
			m.p:update(0, m.cf * CFrame.new(math.noise(os.clock() * 60, m.id) * 0.3, 0, 0))
		else
			local hold = m.plan.hold -- 膝をついたまま、待つ
			m.p.speed = hold and m.p.time >= hold[1] and m.e <= hold[1] + 0.02 and 0 or m.plan.s
			if m.def.fake then -- 影は、糸に引かれて、かくかくと動く
				m.jerk = (m.jerk or 0) + dt
				if m.jerk >= 0.085 then m.p:update(m.jerk, m.cf); m.jerk = 0 end
			elseif m.kind == "bakedanuki" and m.up then -- 煙に巻かれて、姿が消えている
				if not m.gone then m.gone = true; Fx.dust(m.cf.Position, 2.2); Fx.sound("rustle", m.cf.Position, 1.1, 0.6) end
				m.p:update(dt, m.cf * CFrame.new(0, -900, 0))
			else m.gone = nil; m.p:update(dt, m.cf) end
		end
		if m.def.crack then if m.alive and o:GetAttribute("Ware") then hibi(m, dt) else clear(m) end end
		if m.kind == "ningyo" and m.alive then -- 倒れている間、残った糸が光る。もう一度斬る印
			local low = o:GetAttribute("Down") == true
			m.glow = (m.glow or 0) + ((low and 1 or 0) - (m.glow or 0)) * math.min(1, dt * 6)
			strings(m, { "HandL", "HandR", "Head" }, 7 * M, 0.05 + 0.14 * m.glow, 0.45 - 0.4 * m.glow)
		elseif m.def.fake and m.alive then strings(m, { "HandL", "HandR", "Head", "Hips" }, 8.5 * M, 0.13, 0.12)
		elseif m.lines and not m.alive then m.lines.p:Destroy(); m.lines = nil end
		if m.kind == "honeonna" and m.alive then -- 打掛を翻すと、姿が消える。足あとと、爪弾く音だけが残る
			local hid = o:GetAttribute("Veil") == true
			if hid ~= (m.veil == true) then
				m.veil = hid
				Fx.chill(m.cf.Position + Vector3.new(0, 2 * M, 0), hid and 3 or 4); Fx.sound("rustle", m.spot, 1.1, hid and 0.8 or 1.1)
				if not m.shell then m.shell = {}; for _, q in m.p.model:GetDescendants() do if q:IsA("BasePart") and q.Transparency < 1 then table.insert(m.shell, q) end end end
			end
			local v = math.clamp((m.fade or 0) + (hid and dt / 0.45 or -dt / 0.22), 0, 1)
			if v ~= m.fade and m.shell then for _, q in m.shell do q.Transparency = v; q.CastShadow = v < 0.5 end end
			m.fade = v
			if hid then
				local gone = Vector3.new(m.cf.X - (m.fx or m.cf.X), 0, m.cf.Z - (m.fz or m.cf.Z)).Magnitude
				if not m.fx or gone > 1.15 * M then
					m.fx, m.fz, m.side = m.cf.X, m.cf.Z, -(m.side or 1)
					local q = Fx.spot(ground(m.cf.X, m.cf.Z) + m.cf.RightVector * 0.28 * M * m.side + Vector3.new(0, 0.04, 0), 5.5) :: any
					q.Size, q.CFrame, q.Color, q.Material, q.Transparency = Vector3.new(0.34 * M, 0.05, 0.72 * M), CFrame.new(q.Position) * m.cf.Rotation, Color3.fromRGB(92, 108, 132), Enum.Material.Snow, 0.1
					Fx.chill(q.Position + Vector3.new(0, 0.4, 0), 0.7); Fx.sound("step_snow", q.Position, 0.7, 0.8)
				end
				m.pl = (m.pl or 0.2) - dt
				if m.pl <= 0 then m.pl = 0.8 + math.random() * 0.5; Fx.sound("sham" .. math.random(1, 3), m.cf.Position + Vector3.new(0, 4, 0), 1.1, 0.96 + math.random() * 0.08) end
			else m.fx = nil end
		end
		local ab = m.plan.attack and m.def.attacks[m.plan.attack]
		if ab and ab.burn and m.alive and e > 1.12 and e < 2.1 then -- 朧車：燃える輪が、床に火のわだちを引く
			m.rut = (m.rut or 0) - dt
			if m.rut <= 0 then
				m.rut = 0.05
				for i = -1, 1, 2 do Fx.scorch(ground(m.cf.X, m.cf.Z) + m.cf.RightVector * i * 0.62 * (m.def.size or 1) * M, 1.3) end
				Fx.hit(0.25)
			end
		end
		if m.kind == "tsuchigumo" then -- 地にもぐっている間：盛り上がる土と、ひびが走る
			if m.up and not m.under then Fx.dust(m.cf.Position, 1.8); Fx.rocks(m.cf.Position, 7, 0.9); Fx.sound("slam", m.cf.Position, 0.6, 0.8) end
			m.under = m.up
			m.trail = (m.trail or 0) - dt
			if m.up and m.trail <= 0 then
				m.trail = 0.11
				local q = ground(m.cf.X, m.cf.Z)
				Fx.dust(q, m.plan.v and 0.7 or 0.45); Fx.rocks(q, 2, 0.42); Fx.hit(0.16)
				if math.random() < 0.4 then Fx.sound("oni_step", q, 0.4, 0.7) end
			end
		end
		local ta = m.plan.attack and m.def.attacks[m.plan.attack] -- 糸を吐く前：口や手元へ、白い糸が集まる
		if ta and ta.thread and m.kind == "tsuchigumo" and e > ta.thread and m.thrown ~= m.stamp and m.alive and m.plan.tx then
			m.thrown = m.stamp
			local j, q = m.p:at("Head").Position, ground(m.plan.tx, m.plan.tz)
			for i = -2, 2 do local side = Vector3.new(math.cos(i), 0, math.sin(i)) * i * 0.7; Fx.streak(j, q + side, 0.3, SILK, 0.7) end
			Fx.sound("rustle", m.spot, 1, 1.2)
		end
		m.top = m.p:at((TOP :: any)[m.kind] or "Head").Position
		m.chest = m.top:Lerp(m.p:at("Hips").Position, 0.45)
		m.spot.Position = m.top + Vector3.new(0, 1.6, 0)
		if m.def.giant and m.alive then Lion.update(m, dt) end
		if m.shio then Shio.step(m.shio, m, dt) end
		if m.nue then Nue.step(m.nue, m) end
		local k = m.def.size
		if k and not m.def.giant and not m.def.float and (p_walk[m.plan.clip] or m.plan.v and m.kind == "tengu" and not m.up) and m.alive then -- 大きな足音
			m.tread = (m.tread or 0) + math.min(1, Vector3.new(m.cf.X - (m.px or m.cf.X), 0, m.cf.Z - (m.pz or m.cf.Z)).Magnitude / M)
			if m.tread > 0.85 * k and not w then m.tread = 0; Fx.sound("oni_step", m.cf.Position, 0.5, m.kind == "ushioni" and 1.15 or 0.95); Fx.hit(0.2); Fx.dust(m.cf.Position, 0.7) end
		end
		m.px, m.pz = m.cf.X, m.cf.Z
		local hp = o:GetAttribute("HP") or 0
		if hp ~= m.hp then
			m.hp = hp
			m.fill.Size = UDim2.fromScale(math.clamp(hp / m.o:GetAttribute("Max"), 0, 1), 1)
			m.bar.Enabled = not m.def.big and hp > 0
		end
		if m.alive and o:GetAttribute("Dead") then 
			m.alive = false; m.bar.Enabled = false
			local low = m.kind == "karakasa" and "Foot" or m.def.low or "Hips"
			if m.def.giant then -- 深く頭を垂れてから、青い火に包まれる
				local q = m.p
				task.delay(m.def.rest, function() if q.model.Parent then Fx.burn(q.model, function() return { q:at("Hips").Position, q:at("Head").Position, q:at("Chest").Position, q:at("FPawL").Position, q:at("FPawR").Position, q:at("Rump").Position } end, 7, 4) end end)
			elseif not m.def.yield then Fx.burn(m.p.model, function() return { m.p:at("Hips").Position, m.top or m.cf.Position, m.p:at(low).Position - Vector3.new(0, 0.8, 0) } end, (m.def.boss and 2.4 or m.def.big and 1.6 or 0.9) * (m.def.size or 1), m.def.boss and 4.0 or m.def.big and 3.3 or 2.2) end
		end
		local a = m.plan.attack and m.def.attacks[m.plan.attack]
		if a and a.spray and e > a.spray and e < a.spray + 0.7 and m.alive then -- 口から吐く毒の霧
			local j = m.p.index.Jaw and m.p:at("Jaw").Position or m.top
			local dx, dz = Rules.dir(m.face)
			local dir = m.plan.tx and (Vector3.new(m.plan.tx, Stage.y(m.plan.tz), m.plan.tz) - j).Unit or Vector3.new(dx, -0.12, dz)
			if not m.sprayed then m.sprayed = true; Fx.sound("spit", m.spot, 1) end
			m.puff = (m.puff or 0) - dt
			if m.puff <= 0 then m.puff = 0.07; Fx.spray(j, dir, (m.plan.wall and 1.3 or 1) * (m.def.size and 1.4 or 1)) end
		end
		if a and a.flash and m.alive and e > a.flash[m.sprayed and 2 or 1] and m.sprayed ~= 2 then -- 影法師の閃光：皿の上で、火薬が一度ちりっと鳴り、狙ってから一度だけ光る
			local p = m.puppet:at("Arm2").Position + Vector3.new(0, 0.28 * M, 0)
			if not m.sprayed then m.sprayed = 1; Fx.card(p, "glint", 1.1, 20, Color3.fromRGB(255, 214, 150), 0.35, 1.2); Fx.sound("suzu", m.spot, 0.6, 1.3)
			else
				m.sprayed = 2
				Fx.card(p, "glint", 7, 0, Color3.fromRGB(255, 246, 226), 0.34, 1.5, 4)
				Fx.sound("stamp", m.spot, 0.8, 1.5)
			end
		end
		if a and a.light and e > a.light and not m.sprayed and m.alive then -- 光の通る筋が、先に細く見える
			m.sprayed = true
			local h = a.hits[1]
			for i = 1, h.n do
				local lx, lz = Rules.dir(Rules.lineYaw(m.face, i, h.n, h.spread))
				local g = ground(m.cf.X, m.cf.Z) + Vector3.new(0, 0.25, 0)
				Fx.string(g + Vector3.new(lx, 0, lz) * 0.8 * M, g + Vector3.new(lx, 0, lz) * h.len * M, 0.28, Color3.fromRGB(150, 220, 228), (h.from - a.light) / m.plan.s + 0.1)
			end
			Fx.sound("suzu", m.spot, 0.7, 0.7)
		end
		if a and a.whirl and e > a.whirl and not m.sprayed and m.plan.tx and m.alive then -- 足元に、潮渦の口が開く。噛む前に見える
			m.sprayed = true
			local h = a.hits[1]
			Fx.whirl(ground(m.plan.tx, m.plan.tz), h.r * M, (h.from - a.whirl) / m.plan.s, (h.to - h.from) / m.plan.s); Fx.sound("surge", ground(m.plan.tx, m.plan.tz), 0.9, 1.15)
		end
		if a and a.fire and e > a.fire and e < a.fire + 0.72 and m.alive then -- 破れた口から噴く、朱の炎
			local dx, dz = Rules.dir(m.face)
			if not m.sprayed then m.sprayed = true; Fx.sound("musou", m.spot, 0.35, 1.7) end
			m.puff = (m.puff or 0) - dt
			if m.puff <= 0 then m.puff = 0.05; Fx.flame(m.p:at("Jaw").Position, Vector3.new(dx, -0.10, dz), 1.05) end
		end
		if a then for i, h in a.hits do if e > h.from - (h.kind == "spot" and 0.02 or 0.05) and not m.cues[i] then m.cues[i] = true; show(m, h); Fx.sound(m.def.big and "swing_heavy" or "swing", m.spot, 0.55, m.def.big and 1.25 or 0.85) end end end
	end
end
-- 刃の線が触れた相手を、まとめて返す
function Mobs.touch(a: Vector3, b: Vector3): { any }
	local o = {}
	for _, m in Mobs.list do
		if m.alive and m.top and not m.over and m.def.limbs then
			local at, tag = Lion.touch(m, a, b)
			if at then table.insert(o, { m, at, tag }) end
		elseif m.alive and m.top and not m.over and m.kind == "dankazoe" then -- 長い体：十三枚の段の、どこでも斬れる。いま光った段なら、数えが止まる
			local lit = m.plan.clip == "kazoe" and Dan13.lit(m.e) or 0
			local best, bd, tag = nil, 1e9, nil :: string?
			for i = 1, 13 do
				local p = m.p:at("Dan" .. i).Position
				local foot = Vector3.new(p.X, math.min(p.Y, (a.Y + b.Y) / 2), p.Z)
				local d, at = Rules.segDist(a, b, p, foot)
				local now_ = lit > 0 and (i == lit or i == lit - 1)
				if d < ((now_ and 0.62 or 0.46) + 0.28) * M and (now_ and not tag or d < bd and (tag == nil) == not now_) then best, bd, tag = at, d, now_ and "dan" or nil end
			end
			if best then table.insert(o, { m, best, tag }) end
		elseif m.alive and m.top and not m.over and not m.up then
			local low = m.p:at(m.def.low or "Hips").Position
			local top, foot = m.top, m.kind == "kamaitachi" and low or low - Vector3.new(0, 0.35 * M, 0)
			if m.def.squat then top += Vector3.new(0, m.def.squat * M, 0) end -- 床の上の小さな相手：振り下ろした刃が、上を抜けないように
			if m.def.size then -- 見上げる大物は、足元から背まで、どの高さでも斬れる
				local y = (a.Y + b.Y) / 2
				top, foot = Vector3.new(top.X, math.min(top.Y, y), top.Z), Vector3.new(foot.X, math.min(foot.Y, y), foot.Z)
			end
			local d, at = Rules.segDist(a, b, top, foot)
			if d < (m.def.body + 0.28) * M then table.insert(o, { m, at }) end
		end
	end
	return o
end
-- いま向き合う相手。いちど選んだ相手は、離れるまで替えない
function Mobs.pick(p: Vector3, cur: any): any
	local best, bd = nil, (cur and (cur.def.sight or cur.def.boss and 30) or 15) * M
	for _, m in Mobs.list do
		if m.alive and m.top and not m.over and not m.veil then
			local d = Vector3.new(m.cf.X - p.X, 0, m.cf.Z - p.Z).Magnitude * (m == cur and not m.tan and not m.def.still and 0.55 or 1)
			if d < bd or m.def.sight and d < m.def.sight * M and not best then best, bd = m, d end
		end
	end
	return best
end
Mobs.lion = Lion
return Mobs
