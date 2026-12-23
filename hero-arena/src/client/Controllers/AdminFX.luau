--!strict
-- 管理者イベントの 見た目：ロビーに おちる コイン・ダイヤ と 花火
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local RunService = game:GetService("RunService")
local StageConfig = require(Shared:WaitForChild("Config"):WaitForChild("StageConfig"))
local Art = require(Shared:WaitForChild("Art"))

local AdminFX = {}
AdminFX.live = {} :: { [number]: any }

local PIC = { coin = Art.Icon.coin, dia = Art.Dia.one }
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

local function kill(id: number)
	local d = AdminFX.live[id]
	if d then
		AdminFX.live[id] = nil
		d.part:Destroy()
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
		end
		d.gui.Enabled = k >= 0 and (t < d.t0 + d.fall + d.life - 2.5 or math.floor(t * 8) % 2 == 0)
		if k < 0 then
			continue
		end
		local x, y = d.x, d.y + 1.3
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
		d.part.CFrame = CFrame.new(C + Vector3.new(x, y, -1.5 + (id % 7) * 0.4))
		-- くるくる：よこ はばを ちぢめて まわって いる ように
		d.img.Size = UDim2.fromScale(d.kind == "coin" and math.max(0.12, math.abs(math.cos(t * 5 + id))) or 1, 1)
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
	local t, f = os.clock(), home()
	for _, it in list do
		local p = part()
		local g = Instance.new("BillboardGui")
		g.Size = UDim2.fromScale(2.3, 2.3)
		g.LightInfluence = 0
		g.MaxDistance = 400
		g.Enabled = false
		g.Adornee = p
		g.Parent = p
		local im = Instance.new("ImageLabel")
		im.BackgroundTransparency = 1
		im.AnchorPoint = Vector2.new(0.5, 0.5)
		im.Position = UDim2.fromScale(0.5, 0.5)
		im.Size = UDim2.fromScale(1, 1)
		im.Image = PIC[it[2]] or PIC.coin
		im.Parent = g
		p.Parent = f
		AdminFX.live[it[1]] = { part = p, gui = g, img = im, kind = it[2], x0 = it[3], y0 = it[4], x = it[5], y = it[6], t0 = t + it[7], fall = it[8], life = it[9], pop = it[10] == 1 }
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
