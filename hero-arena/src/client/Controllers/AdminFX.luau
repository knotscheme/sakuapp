--!strict
-- 管理者イベントの 見た目：ロビーに おちる コイン・ダイヤ と 花火
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local RunService = game:GetService("RunService")
local StageConfig = require(Shared:WaitForChild("Config"):WaitForChild("StageConfig"))

local AdminFX = {}
AdminFX.live = {} :: { [number]: any }

local folder: Folder? = nil
local loop: RBXScriptConnection? = nil

local function part(): Part
	local p = Instance.new("Part")
	p.Size = Vector3.new(0.1, 0.1, 0.1)
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	return p
end

local function home(): Folder
	local f = folder
	if not f or not f.Parent then
		f = Instance.new("Folder")
		f.Name = "HA_Drops"
		f.Parent = workspace
		folder = f
	end
	return f :: Folder
end

-- 3Dの コインと ダイヤ（DropMeshes）：本体 ＋ 光る 部品 ＋ まわりの 光
local SET = Shared:FindFirstChild("DropMeshes")
local BIG = { coin = 1.12, dia = 1.12 }
local GOLD = Color3.fromRGB(255, 205, 70)

local function halo(p: Instance, size: number, rate: number, alpha: number, color: ColorSequence): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = color
	e.LightEmission, e.LightInfluence = 1, 0
	e.Rate, e.Lifetime, e.Speed = rate, NumberRange.new(0.6, 0.9), NumberRange.new(0)
	e.LockedToPart = true
	e.Rotation = NumberRange.new(0, 360)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.7), NumberSequenceKeypoint.new(0.5, size), NumberSequenceKeypoint.new(1, size * 0.7) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, alpha), NumberSequenceKeypoint.new(1, 1) })
	e.Parent = p
	return e
end

local RAINBOW = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 120, 200)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(120, 230, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 255, 130)) })

local lights = 0
local function make(d: any)
	local ps: { any } = {}
	local set = SET and SET:FindFirstChild("drops")
	for _, n in { d.kind, d.kind .. "_N" } do
		local src = set and set:FindFirstChild(n)
		local p: BasePart = if src then src:Clone() :: BasePart else part()
		if src then
			p.Size *= BIG[d.kind] or 1
		end
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Parent = home()
		table.insert(ps, p)
	end
	local dia = d.kind == "dia"
	halo(ps[1], 5.6, 4, 0.45, dia and RAINBOW or ColorSequence.new(GOLD))
	local tw = halo(ps[1], 1.1, 5, 0, ColorSequence.new(Color3.new(1, 1, 1)))
	tw.LockedToPart, tw.Speed, tw.SpreadAngle = false, NumberRange.new(1.5, 3), Vector2.new(180, 180)
	if lights < 16 then -- あかりは 16こ まで（重く しない）
		lights += 1
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Color = 11, 2.2, dia and Color3.fromRGB(190, 230, 255) or GOLD
		l.Parent = ps[1]
		d.light = l
	end
	d.parts = ps
end

local function kill(id: number)
	local d = AdminFX.live[id]
	if d then
		AdminFX.live[id] = nil
		if d.light then
			lights -= 1
		end
		for _, p in d.parts or {} do
			p:Destroy()
		end
	end
end

-- 1フレーム：おちる → ゆかで まわる → きえる まえに 点めつ
function AdminFX.step(sound: ((string) -> ())?)
	local t, C = os.clock(), StageConfig.LobbyCenter
	local rang = false
	for id, d in AdminFX.live do
		local k = (t - d.t0) / d.fall
		if k >= 1 + d.life / d.fall then
			kill(id)
			continue
		elseif k < 0 then
			continue -- ふって くる ときに 作る
		end
		if not d.parts then
			make(d)
		end
		local x, y = d.x, d.y + 1.5
		if k < 1 then
			x = d.x0 + (d.x - d.x0) * k
			y = d.y0 + (y - d.y0) * (d.pop and k or k * k) + (d.pop and math.sin(k * math.pi) * 6 or 0)
		else
			y += math.abs(math.sin((t - d.t0 - d.fall) * 3)) * 0.35
			if not d.rang then
				d.rang = true
				rang = rang or d.pop
			end
		end
		local cf = CFrame.new(C + Vector3.new(x, y, -1.5 + (id % 7) * 0.4)) * CFrame.Angles(d.kind == "dia" and 0.22 or 0, t * (k < 1 and 6 or 2.6) + id, 0)
		local hide = t > d.t0 + d.fall + d.life - 2.5 and math.floor(t * 8) % 2 == 1
		for _, p in d.parts do
			p.CFrame = cf
			p.Transparency = hide and 0.75 or 0
		end
		if d.kind == "dia" then -- ふちが 虹色に うつる
			local c = Color3.fromHSV((t * 0.35 + id * 0.13) % 1, 0.45, 1)
			d.parts[2].Color = c
			if d.light then
				d.light.Color = c
			end
		end
	end
	if rang and sound then
		sound("coin")
	end
	if next(AdminFX.live) == nil and loop then
		loop:Disconnect()
		loop = nil
	end
end

-- list：DropService の _put と おなじ ならび
function AdminFX.drops(list: { any }, sound: ((string) -> ())?)
	local t = os.clock()
	for _, it in list do
		if not AdminFX.live[it[1]] then
			AdminFX.live[it[1]] = { kind = it[2] == "dia" and "dia" or "coin", x0 = it[3], y0 = it[4], x = it[5], y = it[6], t0 = t + it[7], fall = it[8], life = it[9], pop = it[10] == 1 }
		end
	end
	if not loop then
		loop = RunService.Heartbeat:Connect(function()
			AdminFX.step(sound)
		end)
	end
end

-- ひろわれた。じぶんが ひろった 数を かえす
function AdminFX.got(list: { any }, me: number): number
	local n = 0
	for _, g in list do
		kill(g[1])
		if g[2] == me then
			n += g[3]
		end
	end
	return n
end

local COLORS = { Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 210, 80), Color3.fromRGB(110, 230, 140), Color3.fromRGB(100, 190, 255), Color3.fromRGB(210, 130, 255), Color3.fromRGB(255, 255, 255) }

local function emitter(p: Instance, c: Color3, size: number, speed: NumberRange, life: NumberRange): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.new(1, 1, 1), c)
	e.LightEmission = 1
	e.Rate = 0
	e.Lifetime = life
	e.Speed = speed
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 2.2
	e.Acceleration = Vector3.new(0, -14, 0)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(0.6, size * 0.7), NumberSequenceKeypoint.new(1, 0) })
	e.Parent = p
	return e
end

-- ロビーの 空に 花火（10秒）
function AdminFX.fireworks(sound: ((string, number, number) -> ())?)
	task.spawn(function()
		local r = Random.new()
		for i = 1, 22 do
			local c, c2 = COLORS[r:NextInteger(1, #COLORS)], COLORS[r:NextInteger(1, #COLORS)]
			local at = StageConfig.LobbyCenter + Vector3.new(r:NextNumber(-60, 60), r:NextNumber(30, 48), r:NextNumber(-26, -14))
			local p = part()
			p.CFrame = CFrame.new(at)
			p.Parent = home()
			emitter(p, c, 1.6, NumberRange.new(34, 42), NumberRange.new(1, 1.5)):Emit(70)
			emitter(p, c2, 1.1, NumberRange.new(14, 22), NumberRange.new(0.8, 1.2)):Emit(35)
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness = c, 50, 4
			l.Parent = p
			game:GetService("TweenService"):Create(l, TweenInfo.new(0.7), { Brightness = 0 }):Play()
			if sound then
				sound("heavy", 0.7 + r:NextNumber(0, 0.4), 0.45)
			end
			game:GetService("Debris"):AddItem(p, 2.2)
			task.wait(i % 4 == 0 and 0.75 or 0.38)
		end
	end)
end

return AdminFX
