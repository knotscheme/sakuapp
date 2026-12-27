--!strict
-- 大獅子の見せ方：足が雪を打つ、歯が鳴る、鬣が風を起こす、口に光を溜めて薙ぎ払う、崩れて顎から落ちる
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C, Rules, Stage, Assets = require(Shared.Config), require(Shared.Rules), require(Shared.Stage), require(Shared.Assets)
local Fx = require(script.Parent:WaitForChild("Fx"))
local M = C.M
local L = {}
local RED, GOLD, WHITE = Color3.fromRGB(255, 88, 40), Color3.fromRGB(255, 200, 104), Color3.fromRGB(255, 246, 224)
local rng = Random.new()
local K = C.size.shishi -- 体の大きさ（数字は、大きさ一の時のメートル）
local TOE, WIDE = 0.20 * K, 0.185 * K -- 足の骨から爪の付け根まで、足の半分の幅
local PAW = { "FPawL", "FPawR", "HPawL", "HPawR" }
local function ground(x: number, z: number): Vector3 return Vector3.new(x, Stage.y(z), z) end
local function near(p: Vector3, far: number): number return math.clamp(1 - (workspace.CurrentCamera.CFrame.Position - p).Magnitude / (far * M), 0, 1) end
-- 倒れて、顔に刃が届く間か
function L.felled(m: any): boolean
	if m.over then return true end
	local f = m.def.fell
	local t = m.plan and m.plan.clip == "kneel" and m.e / m.plan.s or -1
	return t > f.from and t < f.to
end
function L.mouth(m: any): Vector3 return (m.p:at("Head") * CFrame.new(0, -0.175 * K * M, -0.283 * K * M)).Position end
-- 足の真ん中を通る線（踵から爪の付け根）の上で、p にいちばん近い所
local function sole(m: any, o: Vector3, p: Vector3): Vector3
	local f = Vector3.new(m.cf.LookVector.X, 0, m.cf.LookVector.Z).Unit
	return o + f * math.clamp((p - o):Dot(f), 0, TOE * M)
end
-- 刃が届く所。いちばん近い脚（倒れている間は顔）を返す
function L.reach(m: any, p: Vector3): (Vector3, number)
	local face = L.felled(m)
	local best, bd, rad, key = m.cf.Position, 1e9, m.def.body, 0
	for i, q in m.def.limbs do
		if (q[6] == "face") ~= face then continue end
		local o = m.p:at(q[2]).Position
		if q[6] == "face" then o = m.p:at(q[1]).Position + m.cf.LookVector * q[5] * M else o = sole(m, o, p) end
		local d = Vector3.new(o.X - p.X, 0, o.Z - p.Z).Magnitude - (i == m.limb and 1.5 * M or 0)
		if d < bd then best, bd, rad, key = o, d, q[6] == "face" and q[3] or WIDE, i end
	end
	m.limb = key
	return ground(best.X, best.Z), rad
end
-- 刃の線が触れた所。返り値: 当たった点, 所の名
function L.touch(m: any, a: Vector3, b: Vector3): (Vector3?, string?)
	local face = L.felled(m)
	local best, bd, tag = nil :: Vector3?, 1e9, nil :: string?
	for _, q in m.def.limbs do
		local ahead = m.cf.LookVector * q[5] * M - Vector3.new(0, q[4] * M, 0)
		local p1, p2 = m.p:at(q[1]).Position + ahead, m.p:at(q[2]).Position + ahead
		local d, at = Rules.segDist(a, b, p1, p2)
		d -= (q[3] + 0.28) * M
		if q[6] ~= "face" then -- 足の甲と爪
			local o = m.p:at(q[2]).Position
			local d2, at2 = Rules.segDist(a, b, o, sole(m, o, o + m.cf.LookVector * 99))
			d2 -= WIDE * M
			if d2 < d then d, at = d2, at2 end
		end
		if d < 0 and (q[6] == "face") == face then d -= 100 end -- いま刃の通る所を、先に取る
		if d < 0 and d < bd then best, bd, tag = at, d, q[6] end
	end
	return best, tag
end
-- 体に埋まらないように押し戻す向きと深さ
function L.push(m: any, p: Vector3): Vector3
	local out = Vector3.zero
	for _, q in m.def.limbs do
		local face = q[6] == "face"
		if face and not L.felled(m) then continue end
		local o = m.p:at(face and q[1] or q[2]).Position + (face and m.cf.LookVector * 0.117 * K * M or Vector3.zero)
		if not face then
			if o.Y - p.Y > 0.34 * K * M then continue end -- 上がっている足の下は通れる
			o = sole(m, o, p)
		end
		local v, r = Vector3.new(p.X - o.X, 0, p.Z - o.Z), (face and 0.283 * K or WIDE + 0.35) * M
		if v.Magnitude < r and v.Magnitude > 0.01 then out += v.Unit * (r - v.Magnitude) end
	end
	return out
end

-- 視点と狩人の間に、脚や顔が入らない所まで。返り値: 0.4〜1（引く長さの割合）
function L.clear(m: any, a: Vector3, b: Vector3): number
	local k, len = 1, (b - a).Magnitude
	for _, q in m.def.limbs do
		local lift = q[6] == "face" and Vector3.zero or Vector3.new(0, 0.183 * K * M, 0)
		local d, at = Rules.segDist(a, b, m.p:at(q[1]).Position + lift, m.p:at(q[2]).Position)
		if d < (q[3] + 0.35) * M then k = math.min(k, ((at - a).Magnitude - (q[3] + 0.6) * M) / len) end
	end
	return math.clamp(k, 0.4, 1)
end

---------------------------------------------------------------- 口からの光
local function lane(p: Part, w: number, w1: number, color: ColorSequence, alpha: number, speed: number, z: number): (Beam, Attachment, Attachment)
	local a, b, l = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
	a.Parent, b.Parent = p, p
	l.Attachment0, l.Attachment1, l.FaceCamera, l.Segments, l.LightEmission, l.LightInfluence = a, b, true, 1, 1, 0
	l.Texture = "rbxassetid://" .. tostring((Assets.img :: any).fx_beam or 0)
	l.TextureMode, l.TextureLength, l.TextureSpeed = Enum.TextureMode.Static, 34, speed
	l.Width0, l.Width1, l.Color, l.Transparency, l.ZOffset, l.Brightness = w, w1, color, NumberSequence.new(alpha), z, 3
	l.Parent = p
	return l, a, b
end
local function light(p: BasePart, range: number): PointLight
	local g = Instance.new("PointLight")
	g.Color, g.Range, g.Brightness, g.Shadows, g.Parent = GOLD, range, 0, false, p
	return g
end
local function neon(shape: Enum.PartType, color: Color3): Part
	local o = Fx.spot(Vector3.zero) :: any
	o.Shape, o.Material, o.Color, o.Transparency = shape, Enum.Material.Neon, color, 0
	return o
end
local function wipe(q: any)
	if not q then return end
	for _, o in q.all do o:Destroy() end
end
-- 着いた所：雪が爆ぜ、湯気が立ち、焼けた跡がしばらく赤く残る
local function scorch(p: Vector3, yaw: number)
	local o = neon(Enum.PartType.Block, Color3.fromRGB(255, 120, 48))
	o.Size, o.CFrame = Vector3.new(rng:NextNumber(4.4, 6.4), 0.12, rng:NextNumber(4.4, 6.4)), CFrame.new(p + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, yaw + rng:NextNumber(-0.5, 0.5), 0)
	game:GetService("TweenService"):Create(o, TweenInfo.new(2.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Color = Color3.fromRGB(60, 14, 8), Transparency = 1 }):Play()
	game:GetService("Debris"):AddItem(o, 2.7)
end
local function breath(m: any, a: any, dt: number)
	local t0, t1, t2 = a.breath[1], a.breath[2], a.breath[3]
	local e, h = m.e, a.hits[1]
	local q = m.ray
	if q and (q.id ~= m.plan.id or e > t2 + 0.25) then wipe(q); m.ray = nil; q = nil end
	if e < t0 or e > t2 + 0.2 then return end
	if not q then
		local host = Fx.spot(Vector3.zero)
		host.CFrame = CFrame.identity
		q = { id = m.plan.id, host = host, orb = neon(Enum.PartType.Ball, GOLD), next = 0, burst = 0, all = { host } :: { Instance } }
		q.lamp = light(q.orb, 60)
		table.insert(q.all, q.orb)
		-- 狙いの線：最初に光が落ちる向き
		q.aim = neon(Enum.PartType.Block, RED)
		q.aim.Transparency = 1
		table.insert(q.all, q.aim)
		m.ray = q
		Fx.sound("tame", m.spot, 1.2)
	end
	local mouth = L.mouth(m)
	local size = 0
	if e < t1 then -- 溜める：四方の光が口へ吸い込まれ、玉が育つ
		local u = (e - t0) / (t1 - t0)
		size = (0.3 + 2.0 * u ^ 1.6) * M * (1 + 0.07 * math.sin(os.clock() * 40)) * (u > 0.94 and 1 - (u - 0.94) / 0.06 * 0.7 or 1) -- 放つ直前、いちど小さく締まる
		q.orb.Color = GOLD:Lerp(WHITE, u)
		q.lamp.Brightness = 1 + 7 * u
		q.next -= dt
		if q.next <= 0 then
			q.next = 0.10 - 0.06 * u
			local d = rng:NextUnitVector()
			local far = rng:NextNumber(4, 8) * M
			Fx.streak(mouth + d * far, mouth + d * size * 0.4, 0.5 + u * 0.7, u > 0.5 and GOLD or RED, 0.24)
			q.beat = (q.beat or 0) + 1
			if q.beat % 6 == 0 then Fx.hoop(mouth, 9 * M * (0.5 + 0.5 * u), 0.5 * M, 0.42, 0.7, GOLD, m.p:at("Head").Rotation * CFrame.Angles(math.pi / 2, 0, 0)) end
		end
		local v = math.clamp((e - 1.25) / 0.5, 0, 1)
		if v > 0 then
			local len = Rules.beamLen(h, m.plan, M)
			local dx, dz = Rules.dir(m.face + Rules.beamAt(h, 0))
			local c, low = m.cf.Position, Rules.beamLow(len)
			local p = ground(c.X + dx * (low + len) / 2 * M, c.Z + dz * (low + len) / 2 * M)
			q.aim.Size, q.aim.CFrame = Vector3.new(0.35 + h.r * 0.6 * M * v, 0.1, (len - low) * M), CFrame.lookAt(p + Vector3.new(0, 0.12, 0), p + Vector3.new(dx, 0.12 / 9, dz) * 9)
			q.aim.Transparency = 1 - 0.45 * v * (0.7 + 0.3 * math.sin(os.clock() * 22))
		end
		Fx.shake = math.max(Fx.shake, 0.32 * u * near(mouth, 60))
	else -- 放つ：太い火の束が、左から右へ雪を焼く
		q.aim.Transparency = 1
		local u = math.clamp((e - t1) / 0.10, 0, 1) * math.clamp((t2 + 0.15 - e) / 0.22, 0, 1)
		if not q.fire then
			q.fire = {}
			for i, k in { { 4.8, RED, 0.35, 2.2, 0 }, { 3.0, GOLD, 0.12, 3.2, 0.4 }, { 1.5, WHITE, 0, 4.4, 0.8 } } do
				local l, p1, p2 = lane(q.host, k[1] * M * 0.55, k[1] * M * 1.15, ColorSequence.new(k[2] :: Color3), k[3] :: number, k[4] :: number, k[5] :: number)
				q.fire[i] = { l, p1, p2, l.Width0, l.Width1 }
			end
			q.core = neon(Enum.PartType.Cylinder, WHITE)
			q.foot = Fx.spot(Vector3.zero)
			q.glow = light(q.foot, 60)
			table.insert(q.all, q.core); table.insert(q.all, q.foot)
			Fx.sound("kousen", m.spot, 1.4)
			Fx.hoop(mouth, 0.5 * M, 9 * M, 0.4, 1.6, GOLD, m.p:at("Head").Rotation * CFrame.Angles(math.pi / 2, 0, 0))
			Fx.hit(1.2 * near(mouth, 70) + 0.2)
		end
		local len, w = Rules.beamLen(h, m.plan, M), m.face + Rules.beamAt(h, e)
		local dx, dz = Rules.dir(w)
		local c = m.cf.Position
		local hit = ground(c.X + dx * len * M, c.Z + dz * len * M)
		local dir = (hit - mouth).Unit
		local flick = 1 + 0.10 * math.noise(os.clock() * 18, 3)
		for _, f in q.fire do f[2].Position, f[3].Position = mouth, hit + dir * 0.6; f[1].Width0, f[1].Width1 = f[4] * u * flick, f[5] * u * flick end
		q.core.Size = Vector3.new((hit - mouth).Magnitude, 0.75 * M * u * flick, 0.75 * M * u * flick)
		q.core.CFrame = CFrame.lookAt((mouth + hit) / 2, hit) * CFrame.Angles(0, math.pi / 2, 0)
		q.core.Transparency = u < 0.05 and 1 or 0
		size = 2.1 * M * u * flick
		q.orb.Color, q.lamp.Brightness = WHITE, 8 * u
		q.foot.Position = hit + Vector3.new(0, 3, 0)
		q.glow.Brightness = 9 * u
		q.burst -= dt
		if q.burst <= 0 and u > 0.5 then
			q.burst = 0.055
			scorch(hit, w)
			Fx.sparks(hit + Vector3.new(0, 1, 0), 1.6)
			q.n = (q.n or 0) + 1
			if q.n % 2 == 0 then Fx.dust(hit, 1.7); Fx.motes("ember", hit, Vector3.yAxis * 2, 1.2) end
			if q.n % 5 == 0 then Fx.rocks(hit, 2, 1.1) end
		end
		Fx.shake = math.max(Fx.shake, 0.35 + 0.5 * near(hit, 40))
	end
	q.orb.Size, q.orb.Position = Vector3.one * math.max(0.05, size), mouth
end

---------------------------------------------------------------- 毎コマ
function L.update(m: any, dt: number)
	local a = m.plan.attack and m.def.attacks[m.plan.attack]
	local id, e = m.plan.id, m.e
	-- 足：持ち上がった脚が雪へ落ちるたびに、地が鳴る
	m.paws = m.paws or {}
	for i, n in PAW do
		local o = m.p:at(n).Position
		local y = (o.Y - Stage.y(o.Z)) / M
		local q = m.paws[i] or { top = 0 }
		m.paws[i] = q
		q.top = math.max(q.top, y)
		if q.top > 0.2375 * K and y < 0.208 * K then
			local k = math.clamp((q.top - 0.208 * K) / 2.3, 0.35, 1.6)
			q.top = 0
			local p = ground(o.X, o.Z)
			Fx.dust(p, 1.1 + 0.9 * k)
			Fx.sound("oni_step", p, 0.45 + 0.35 * k, 0.78 - 0.1 * k)
			if k > 1 then Fx.sound("slam", p, 0.7, 0.8); Fx.rocks(p, 4, 0.9) end
			Fx.hit((0.25 + 0.55 * k) * near(p, 45))
		elseif y < 0.208 * K then q.top = 0 end
	end
	if a and a.clack then -- 歯
		for i, t in a.clack do
			local key = id .. "c" .. i
			if e > t and m.clacked ~= key and (i > 1 or m.clackId ~= id) then
				if i == 1 then m.clackId = id end
				m.clacked = key
				local p = L.mouth(m)
				Fx.sound("hagami", m.spot, 1); Fx.sparks(p, 1.4); Fx.hit(0.7 * near(p, 30))
			end
		end
	end
	if a and a.mane then -- 鬣が起こす風と雪
		for i, h in a.hits do
			if e > h.from - 0.12 and m.whirl ~= id .. "w" .. i and (m.whirlN or 0) < i then
				m.whirl, m.whirlN = id .. "w" .. i, i
				local c = m.cf.Position
				for k = -3, 3 do
					local dx, dz = Rules.dir(m.face + math.rad(h.ang) * k / 3.4)
					local p = ground(c.X + dx * h.r * 0.45 * M, c.Z + dz * h.r * 0.45 * M) + Vector3.new(0, 2.5, 0)
					local f = Vector3.new(dx, 0, dz)
					Fx.streak(p - f * 9, p + f * h.r * 0.5 * M, 1.1, WHITE, 0.32)
					if k % 2 == 0 then Fx.dust(p - Vector3.new(0, 2.4, 0), 1.2) end
				end
				Fx.sound("musou", m.spot, 0.35, 1.5); Fx.sound("rustle", m.spot, 1, 0.6)
				Fx.hit(0.6 * near(c, 40))
			end
		end
	elseif m.whirlN then m.whirlN = nil end
	if a and a.breath and m.alive and not m.over then breath(m, a, dt) elseif m.ray then wipe(m.ray); m.ray = nil end
	-- 崩れ落ちる：顎が雪を割る
	if m.plan.clip == "kneel" and not m.plan.from and e > 0.82 and m.fellId ~= id then
		m.fellId = id
		local p = L.reach(m, m.cf.Position + m.cf.LookVector * 1.17 * K * M)
		for _, k in { -1, 0, 1 } do Fx.dust(p + m.cf.RightVector * k * 2.3 * M, 2.4) end
		Fx.rocks(p, 9, 1.4); Fx.ring(p, 10 * M, 0.7)
		Fx.sound("slam", p, 1.1, 0.7); Fx.sound("hagami", p, 0.7, 0.8)
		Fx.hit(0.4 + 1.2 * near(p, 50))
	end
end
function L.drop(m: any) if m.ray then wipe(m.ray); m.ray = nil end end
return L
