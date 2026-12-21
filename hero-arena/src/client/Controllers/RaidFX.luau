--!strict
-- レイドボスの 見た目：赤い よこく → こうげきの えんしゅつ、ぼうそう、たおれる
--  当たりは サーバーが きめる。ここは 見た目だけ
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Pose = require(script.Parent:WaitForChild("Pose"))

local RaidFX = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local RED = rgb(255, 40, 60)
local COLORS = {
	gigarock = { main = rgb(230, 140, 60), dark = rgb(110, 70, 40) },
	gigaice = { main = rgb(150, 225, 255), dark = rgb(60, 120, 220) },
	nullmech = { main = rgb(255, 60, 80), dark = rgb(50, 50, 65) },
}
-- こうげきの ポーズ
local POSE = { swipe = "slash", slam = "slam", wave = "slam", rockrain = "burst", icespike = "pillar", breath = "magic", laser = "repel", laser2 = "repel", missile = "fireball" }

local folder: Folder? = nil
local function fold(): Folder
	if folder and folder.Parent then
		return folder
	end
	local f = Instance.new("Folder")
	f.Name = "RaidFX"
	f.Parent = workspace
	folder = f
	return f
end

local function part(size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = mat or Enum.Material.Neon
	p.Size = size
	p.CFrame = cf
	p.Color = color
	if shape then
		p.Shape = shape
	end
	p.Parent = fold()
	return p
end

local function tween(o: Instance, t: number, goal: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal):Play()
end

local function sparks(at: Vector3, color: Color3, n: number, speed: number, size: number, life: number?)
	local p = part(Vector3.new(0.2, 0.2, 0.2), CFrame.new(at), color)
	p.Transparency = 1
	local em = Instance.new("ParticleEmitter")
	em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	em.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	em.LightEmission = 1
	em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	em.Speed = NumberRange.new(speed * 0.4, speed)
	em.Lifetime = NumberRange.new(0.25, life or 0.6)
	em.SpreadAngle = Vector2.new(180, 180)
	em.Rate = 0
	em.Drag = 3
	em.Parent = p
	em:Emit(n)
	Debris:AddItem(p, 1.5)
end

local function dust(at: Vector3, color: Color3, n: number)
	local p = part(Vector3.new(0.2, 0.2, 0.2), CFrame.new(at), color)
	p.Transparency = 1
	local em = Instance.new("ParticleEmitter")
	em.Texture = "rbxasset://textures/particles/smoke_main.dds"
	em.Color = ColorSequence.new(color)
	em.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 6) })
	em.Speed = NumberRange.new(6, 16)
	em.Lifetime = NumberRange.new(0.5, 0.9)
	em.SpreadAngle = Vector2.new(70, 20)
	em.EmissionDirection = Enum.NormalId.Top
	em.Rate = 0
	em.Drag = 2
	em.Parent = p
	em:Emit(n)
	Debris:AddItem(p, 2)
end

-- 赤い よこく：帯は うすい 赤い 板＋ふち、柱は 地面の まると うすい 柱。だんだん こく なる
function RaidFX.warn(info: any, model: Model?)
	local z0 = tonumber(info.z) or 0
	local gy = tonumber(info.gy) or 0
	local dur = math.max(0.2, tonumber(info.dur) or 1)
	for _, z in info.zones or {} do
		local w = z.x1 - z.x0
		local cx = (z.x0 + z.x1) / 2
		if z.s == "col" then
			local r = w / 2
			local disc = part(Vector3.new(0.3, r * 2, r * 2), CFrame.new(cx, gy + 0.2, z0) * CFrame.Angles(0, 0, math.rad(90)), RED, nil, Enum.PartType.Cylinder)
			disc.Transparency = 0.75
			tween(disc, dur, { Transparency = 0.25 }, Enum.EasingStyle.Linear)
			local ring = part(Vector3.new(0.35, 0.6, 0.6), disc.CFrame, Color3.new(1, 1, 1), nil, Enum.PartType.Cylinder)
			ring.Transparency = 0.2
			tween(ring, dur, { Size = Vector3.new(0.35, r * 2, r * 2), Transparency = 0.6 }, Enum.EasingStyle.Linear)
			local h = math.min(z.y1 - gy, 16)
			local colp = part(Vector3.new(w, h, 0.4), CFrame.new(cx, gy + h / 2, z0), RED)
			colp.Transparency = 0.88
			Debris:AddItem(disc, dur + 0.15)
			Debris:AddItem(ring, dur + 0.15)
			Debris:AddItem(colp, dur + 0.15)
		else
			local h = z.y1 - z.y0
			local cy = (z.y0 + z.y1) / 2
			local slab = part(Vector3.new(w, h, 5), CFrame.new(cx, cy, z0), RED)
			slab.Transparency = 0.85
			slab.Material = Enum.Material.ForceField
			local edge = part(Vector3.new(w, 0.25, 5.2), CFrame.new(cx, z.y1, z0), RED)
			edge.Transparency = 0.3
			local edge2 = part(Vector3.new(w, 0.25, 5.2), CFrame.new(cx, z.y0, z0), RED)
			edge2.Transparency = 0.3
			-- 点めつ
			task.spawn(function()
				local t0 = os.clock()
				while slab.Parent and os.clock() - t0 < dur do
					local k = (os.clock() - t0) / dur
					slab.Transparency = 0.82 - 0.35 * k + math.sin(os.clock() * (10 + k * 20)) * 0.08
					task.wait()
				end
			end)
			Debris:AddItem(slab, dur + 0.1)
			Debris:AddItem(edge, dur + 0.1)
			Debris:AddItem(edge2, dur + 0.1)
		end
	end
	-- ボスの ためポーズ
	local pose = POSE[info.atk]
	if model and pose then
		Pose.play(model, pose, dur, 0.25, 0.3)
	end
	-- 空から ふってくる もの（当たる 瞬間に とどく）
	if info.atk == "rockrain" or info.atk == "missile" then
		local fall = 0.38
		task.delay(math.max(0, dur - fall), function()
			for _, z in info.zones or {} do
				local cx = (z.x0 + z.x1) / 2
				local top = Vector3.new(cx + (info.atk == "missile" and 10 or 0), gy + 45, z0)
				local to = Vector3.new(cx, gy + 1, z0)
				local obj
				if info.atk == "rockrain" then
					obj = part(Vector3.new(4, 3.4, 3.6), CFrame.new(top) * CFrame.Angles(math.random() * 3, math.random() * 3, 0), rgb(125, 95, 70), Enum.Material.Slate)
				else
					obj = part(Vector3.new(1.2, 1.2, 4.4), CFrame.lookAt(top, to), rgb(70, 70, 85), Enum.Material.Metal)
					local tail = part(Vector3.new(0.8, 0.8, 3), obj.CFrame * CFrame.new(0, 0, 3.4), rgb(255, 120, 60))
					local w = Instance.new("WeldConstraint")
					tail.Anchored = false
					w.Part0, w.Part1 = obj, tail
					w.Parent = obj
					Debris:AddItem(tail, fall + 0.05)
				end
				tween(obj, fall, { CFrame = CFrame.new(to) * (obj.CFrame - obj.Position) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				Debris:AddItem(obj, fall + 0.05)
			end
		end)
	end
end

-- こうげきが 当たる しゅんかん
function RaidFX.impact(info: any, model: Model?): number
	local z0 = tonumber(info.z) or 0
	local gy = tonumber(info.gy) or 0
	local col = COLORS[info.boss] or COLORS.gigarock
	local atk = info.atk
	local shake = 0.6
	for _, z in info.zones or {} do
		local w = z.x1 - z.x0
		local cx = (z.x0 + z.x1) / 2
		local cy = (z.y0 + z.y1) / 2
		if atk == "slam" or atk == "wave" then
			-- 地面を はしる しょうげき波
			for i = 0, 1 do
				local ring = part(Vector3.new(0.4, 2, 2), CFrame.new(cx, gy + 0.4, z0) * CFrame.Angles(0, 0, math.rad(90)), i == 0 and Color3.new(1, 1, 1) or col.main, nil, Enum.PartType.Cylinder)
				ring.Transparency = 0.1
				tween(ring, 0.35 + i * 0.15, { Size = Vector3.new(0.4, w, w * 0.25), Transparency = 1 })
				Debris:AddItem(ring, 0.6)
			end
			local band = part(Vector3.new(4, 3, 3), CFrame.new(cx, gy + 1.5, z0), col.main)
			band.Transparency = 0.3
			tween(band, 0.3, { Size = Vector3.new(w, 0.6, 3), Transparency = 1 })
			Debris:AddItem(band, 0.4)
			for k = -2, 2 do
				dust(Vector3.new(cx + k * w / 5, gy + 0.5, z0), col.dark, 6)
			end
			shake = atk == "wave" and 1.1 or 1.2
		elseif atk == "swipe" then
			local face = (cx >= (model and model:GetPivot().Position.X or cx)) and 1 or -1
			for i = 0, 2 do
				local arc = part(Vector3.new(w * 0.9, 0.5, 1), CFrame.new(cx, cy + 3 - i * 2.2, z0) * CFrame.Angles(0, 0, math.rad(-25 * face + i * 12 * face)), i == 1 and Color3.new(1, 1, 1) or col.main)
				arc.Transparency = 0.15
				tween(arc, 0.22, { Size = Vector3.new(w * 1.1, 0.1, 1), Transparency = 1 })
				Debris:AddItem(arc, 0.3)
			end
			sparks(Vector3.new(cx, cy, z0 + 1), col.main, 24, 40, 1.4)
			shake = 0.8
		elseif atk == "rockrain" then
			sparks(Vector3.new(cx, gy + 1, z0 + 1), col.main, 14, 30, 1.4)
			dust(Vector3.new(cx, gy + 0.5, z0), col.dark, 10)
			for k = 1, 4 do
				local chip = part(Vector3.new(1, 0.8, 0.9), CFrame.new(cx, gy + 1, z0), rgb(120, 90, 65), Enum.Material.Slate)
				tween(chip, 0.45, { CFrame = CFrame.new(cx + (math.random() - 0.5) * 8, gy + 0.3, z0 + (math.random() - 0.5) * 3) * CFrame.Angles(math.random() * 3, math.random() * 3, 0), Transparency = 1 })
				Debris:AddItem(chip, 0.5)
			end
			shake = 0.9
		elseif atk == "missile" then
			local boom = part(Vector3.new(2, 2, 2), CFrame.new(cx, gy + 1.5, z0), rgb(255, 150, 60), nil, Enum.PartType.Ball)
			tween(boom, 0.3, { Size = Vector3.new(w * 1.4, w * 1.4, w * 1.4), Transparency = 1 })
			Debris:AddItem(boom, 0.35)
			sparks(Vector3.new(cx, gy + 2, z0 + 1), rgb(255, 120, 60), 26, 45, 1.6)
			dust(Vector3.new(cx, gy + 0.5, z0), rgb(60, 60, 70), 8)
			shake = 1
		elseif atk == "icespike" then
			for k = -1, 1 do
				local h = 6 + math.random() * 2 - math.abs(k) * 2
				local sp = part(Vector3.new(1.6, 0.2, 1.6), CFrame.new(cx + k * 1.6, gy, z0) * CFrame.Angles(0, math.rad(45), 0), col.main, Enum.Material.Ice)
				sp.Transparency = 0.15
				tween(sp, 0.12, { Size = Vector3.new(1.4, h, 1.4), CFrame = CFrame.new(cx + k * 1.6, gy + h / 2, z0) * CFrame.Angles(0, math.rad(45), math.rad(k * 10)) }, Enum.EasingStyle.Back)
				task.delay(0.55, function()
					tween(sp, 0.3, { Transparency = 1, Size = Vector3.new(0.4, h * 0.6, 0.4) })
				end)
				Debris:AddItem(sp, 0.9)
			end
			sparks(Vector3.new(cx, gy + 3, z0 + 1), Color3.new(1, 1, 1), 16, 30, 1)
			shake = 0.7
		elseif atk == "breath" then
			local cone = part(Vector3.new(4, z.y1 - z.y0, 3), CFrame.new(cx, cy, z0), col.main)
			cone.Material = Enum.Material.ForceField
			cone.Transparency = 0.1
			tween(cone, 0.45, { Size = Vector3.new(w, (z.y1 - z.y0) * 1.1, 4), Transparency = 1 })
			Debris:AddItem(cone, 0.5)
			for k = 0, 4 do
				sparks(Vector3.new(z.x0 + w * k / 4, cy, z0 + 1), Color3.new(1, 1, 1), 8, 18, 1.2, 0.9)
			end
			shake = 0.6
		elseif atk == "laser" or atk == "laser2" then
			local beam = part(Vector3.new(w, 0.6, 0.6), CFrame.new(cx, cy, z0), Color3.new(1, 1, 1))
			local glow = part(Vector3.new(w, z.y1 - z.y0, 2), CFrame.new(cx, cy, z0), col.main)
			glow.Transparency = 0.2
			tween(beam, 0.1, { Size = Vector3.new(w, 2.2, 2.2) })
			task.delay(0.25, function()
				tween(beam, 0.25, { Size = Vector3.new(w, 0.1, 0.1), Transparency = 1 })
				tween(glow, 0.3, { Size = Vector3.new(w, 0.2, 2), Transparency = 1 })
			end)
			Debris:AddItem(beam, 0.6)
			Debris:AddItem(glow, 0.6)
			sparks(Vector3.new(z.x0 < cx and z.x1 or z.x0, cy, z0 + 1), col.main, 20, 40, 1.4)
			shake = 0.9
		end
	end
	return shake
end

-- ぼうそう：赤く 光って 火花
function RaidFX.enrage(model: Model?, boss: string?)
	if not model then
		return
	end
	local col = COLORS[boss or ""] or COLORS.nullmech
	local hl = model:FindFirstChild("RaidRage")
	if not hl then
		local h = Instance.new("Highlight")
		h.Name = "RaidRage"
		h.FillColor = col.main
		h.OutlineColor = Color3.new(1, 1, 1)
		h.FillTransparency = 0.6
		h.OutlineTransparency = 0
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = model
		task.spawn(function()
			while h.Parent do
				h.FillTransparency = 0.55 + math.sin(os.clock() * 8) * 0.15
				task.wait(0.05)
			end
		end)
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		sparks(root.Position, col.main, 60, 70, 2.2, 0.9)
		local ring = part(Vector3.new(0.4, 4, 4), CFrame.new(root.Position) * CFrame.Angles(0, math.rad(90), 0), col.main, nil, Enum.PartType.Cylinder)
		tween(ring, 0.6, { Size = Vector3.new(0.4, 40, 40), Transparency = 1 })
		Debris:AddItem(ring, 0.7)
	end
end

-- たおれた：光って ばくはつ、すこしずつ きえる
function RaidFX.down(model: Model?, boss: string?)
	if not model then
		return
	end
	local col = COLORS[boss or ""] or COLORS.gigarock
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local pos = root.Position
	for i = 0, 5 do
		task.delay(i * 0.18, function()
			local o = pos + Vector3.new((math.random() - 0.5) * 8, (math.random() - 0.3) * 8, 2)
			sparks(o, i % 2 == 0 and col.main or Color3.new(1, 1, 1), 30, 60, 2)
			local b = part(Vector3.new(2, 2, 2), CFrame.new(o), Color3.new(1, 1, 1), nil, Enum.PartType.Ball)
			tween(b, 0.3, { Size = Vector3.new(9, 9, 9), Transparency = 1 })
			Debris:AddItem(b, 0.35)
		end)
	end
	task.delay(1.1, function()
		local b = part(Vector3.new(4, 4, 4), CFrame.new(pos), col.main, nil, Enum.PartType.Ball)
		tween(b, 0.5, { Size = Vector3.new(50, 50, 50), Transparency = 1 })
		Debris:AddItem(b, 0.6)
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 then
				tween(d, 0.8, { Transparency = 1 })
			end
		end
	end)
end

-- ボスへの ダメージ数字
function RaidFX.dmg(pos: Vector3, n: number, heavy: boolean)
	local anchor = part(Vector3.new(0.2, 0.2, 0.2), CFrame.new(pos + Vector3.new((math.random() - 0.5) * 2, 3, 3)), Color3.new(1, 1, 1))
	anchor.Transparency = 1
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(heavy and 130 or 100, heavy and 56 or 44)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Adornee = anchor
	bb.Parent = anchor
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.Bangers
	t.TextScaled = true
	t.Text = tostring(math.floor(n))
	t.TextColor3 = heavy and rgb(255, 220, 60) or Color3.new(1, 1, 1)
	t.Parent = bb
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = rgb(150, 20, 30)
	st.Parent = t
	tween(anchor, 0.7, { CFrame = anchor.CFrame + Vector3.new(0, 4, 0) })
	task.delay(0.45, function()
		tween(t, 0.3, { TextTransparency = 1 })
		tween(st, 0.3, { Transparency = 1 })
	end)
	Debris:AddItem(anchor, 1)
end

function RaidFX.folder(): Folder
	return fold()
end

return RaidFX
