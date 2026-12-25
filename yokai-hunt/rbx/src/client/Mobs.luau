--!strict
-- 小さな敵の表示。位置はサーバーの約束（Plan）から毎コマ求める
local RS, Http = game:GetService("ReplicatedStorage"), game:GetService("HttpService")
local Shared = RS:WaitForChild("Shared")
local C, Rules = require(Shared.Config), require(Shared.Rules)
local Fx, Puppet = require(script.Parent:WaitForChild("Fx")), require(script.Parent:WaitForChild("Puppet"))
local M = C.M
local Mobs = { list = {} :: { [any]: any } }
local TOP = { karakasa = "Eye" }
local VOICE = { katashiro = { "step", 1.6 }, gaki = { "grunt", 1.75 }, karakasa = { "swing", 0.7 }, kamaitachi = { "roar", 1.7 } }

local function add(o: Instance): any
	local kind = o:GetAttribute("Kind") :: string
	local m = { o = o, id = o:GetAttribute("Uid"), kind = kind, def = C.mobs[kind], p = Puppet.new(kind), cf = CFrame.identity, slip = Vector3.zero, e = 0, freeze = 0, stamp = "", alive = true, cues = {}, born = os.clock(), hp = o:GetAttribute("Max") }
	local b = Instance.new("BillboardGui") -- 斬ると出る、細い体力
	b.Size, b.StudsOffsetWorldSpace, b.AlwaysOnTop, b.Enabled, b.LightInfluence = UDim2.fromOffset(54, 5), Vector3.new(0, 0, 0), true, false, 0
	local back, fill = Instance.new("Frame"), Instance.new("Frame")
	back.Size, back.BackgroundColor3, back.BackgroundTransparency, back.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromRGB(14, 14, 16), 0.35, 0
	fill.Size, fill.BackgroundColor3, fill.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromRGB(176, 58, 44), 0
	back.Parent, fill.Parent = b, back
	local spot = Fx.spot(Vector3.zero)
	b.Parent = spot
	m.bar, m.fill, m.spot = b, fill, spot
	return m
end
local function drop(m: any)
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
	m.root = Puppet.load(m.kind, p.clip)
	if old then
		local x, z = Rules.pose(p, now, m.root, M)
		local v = Vector3.new(m.cf.X - x, 0, m.cf.Z - z)
		m.slip = v.Magnitude < 12 and v or Vector3.zero
	end
	m.cues = {}
	m.p:play(p.clip, { fade = (p.clip == "hit" or p.clip == "die" or p.clip == "broken") and 0.06 or 0.16, speed = p.s })
	if p.attack then local c = (VOICE :: any)[m.kind]; Fx.sound(c[1], m.spot, m.kind == "katashiro" and 0.5 or 0.45, c[2]) end
end
function Mobs.update(State: Instance, now: number, dt: number)
	for _, o in State:GetChildren() do
		if o.Name == "Mob" and not Mobs.list[o] and o:GetAttribute("Plan") and o:GetAttribute("Uid") then Mobs.list[o] = add(o) end
	end
	for o, m in Mobs.list do
		if o.Parent ~= State then
			if m.alive == false then Fx.papers(m.cf.Position, m.def.big and 40 or 7); Fx.dust(m.cf.Position, m.def.big and 1.4 or 0.6) end
			drop(m)
			continue
		end
		read(m, now)
		local x, z, y, e = Rules.pose(m.plan, now, m.root, M)
		m.slip *= math.exp(-dt * 10)
		local _, cy = m.cf:ToOrientation()
		m.yaw = os.clock() - m.born < 0.1 and y or cy + Rules.wrap(y - cy) * math.min(1, dt * 14)
		m.cf = CFrame.new(x + m.slip.X, 0, z + m.slip.Z) * CFrame.Angles(0, m.yaw, 0)
		m.e, m.face = e, y
		if m.freeze > 0 then
			m.freeze -= dt
			m.p:update(0, m.cf * CFrame.new(math.noise(os.clock() * 60, m.id) * 0.3, 0, 0))
		else m.p:update(dt, m.cf) end
		m.top = m.p:at((TOP :: any)[m.kind] or "Head").Position
		m.chest = m.top:Lerp(m.p:at("Hips").Position, 0.45)
		m.spot.Position = m.top + Vector3.new(0, 1.6, 0)
		local hp = o:GetAttribute("HP") or 0
		if hp ~= m.hp then
			m.hp = hp
			m.fill.Size = UDim2.fromScale(math.clamp(hp / m.o:GetAttribute("Max"), 0, 1), 1)
			m.bar.Enabled = not m.def.big and hp > 0
		end
		if m.alive and o:GetAttribute("Dead") then m.alive = false; m.bar.Enabled = false end
		local a = m.plan.attack and m.def.attacks[m.plan.attack]
		if a then for i, h in a.hits do if e > h.from - 0.05 and not m.cues[i] then m.cues[i] = true; Fx.sound(m.def.big and "swing_heavy" or "swing", m.spot, 0.55, m.def.big and 1.25 or 0.85) end end end
	end
end
-- 刃の線が触れた相手を、まとめて返す
function Mobs.touch(a: Vector3, b: Vector3): { any }
	local o = {}
	for _, m in Mobs.list do
		if m.alive and m.top then
			local low = m.p:at("Hips").Position
			local d, at = Rules.segDist(a, b, m.top, m.kind == "kamaitachi" and low or low - Vector3.new(0, 0.35 * M, 0))
			if d < (m.def.body + 0.28) * M then table.insert(o, { m, at }) end
		end
	end
	return o
end
-- いま向き合う相手。いちど選んだ相手は、離れるまで替えない
function Mobs.pick(p: Vector3, cur: any): any
	local best, bd = nil, 15 * M
	for _, m in Mobs.list do
		if m.alive and m.top then
			local d = Vector3.new(m.cf.X - p.X, 0, m.cf.Z - p.Z).Magnitude * (m == cur and 0.55 or 1)
			if d < bd then best, bd = m, d end
		end
	end
	return best
end
return Mobs
