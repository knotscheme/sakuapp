--!strict
-- レイドボスの 見た目：赤い よこく → こうげきの えんしゅつ、ぼうそう、たおれる
--  当たりは サーバーが きめる。ここは 見た目だけ
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Pose = require(script.Parent:WaitForChild("Pose"))
local MoveFX: any = require(script.Parent:WaitForChild("MoveFX"))
local _ = require(script.Parent:WaitForChild("RichFX")) -- MoveFX._r（作りこんだ エフェクトの 部品）を つかえる ように する
local H, K = MoveFX._h, MoveFX._r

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

-- つめたい いき（やわらかい けむりの つぶ。前へ ながれる）
local function mist(at: Vector3, f: number, color: Color3, size: number)
	local p = part(Vector3.new(0.2, size, 0.2), CFrame.new(at), color)
	p.Transparency = 1
	local em = Instance.new("ParticleEmitter")
	em.Texture = "rbxasset://textures/particles/smoke_main.dds"
	em.Color = ColorSequence.new(color)
	em.LightEmission = 0.4
	em.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.6), NumberSequenceKeypoint.new(1, size * 1.5) })
	em.Speed = NumberRange.new(14, 26)
	em.Lifetime = NumberRange.new(0.4, 0.75)
	em.SpreadAngle = Vector2.new(12, 12)
	em.EmissionDirection = f > 0 and Enum.NormalId.Right or Enum.NormalId.Left
	em.Rate = 0
	em.Drag = 2
	em.Parent = p
	em:Emit(9)
	Debris:AddItem(p, 1.5)
end

-- ボスの わざの ため（からだに 力が あつまって 光る）
function RaidFX.charge(info: any, model: Model?, dur: number)
	local root = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not model or not root then
		return
	end
	local col = COLORS[info.boss] or COLORS.gigarock
	local atk = info.atk
	local limb = (atk == "laser" or atk == "laser2" or atk == "missile") and "UpperTorso" or (atk == "breath" and "Head" or "RightHand")
	local src = (model:FindFirstChild(limb) or root) :: BasePart
	local n = math.max(2, math.floor(dur / 0.16))
	for i = 0, n - 1 do
		task.delay(i * dur / n, function()
			if not src.Parent then
				return
			end
			local k = (i + 1) / n
			local c = src.Position + Vector3.new(0, 0, 2.2)
			H.halo(c, 5 * k + 2, 0.6, col.main, 0.2)
			if info.boss == "gigarock" then
				K.tongue(c, Vector3.new((math.random() - 0.5) * 3, 3 + 3 * k, 0), 1 + k, K.FIRE[3], 0.3, 0, Vector3.new(0, 1, 0))
			elseif info.boss == "gigaice" then
				K.snow(c, 5, 3)
			else
				K.magArcs(c, 2 + 3 * k, 2)
			end
		end)
	end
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
	RaidFX.charge(info, model, dur)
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
					obj = K.boulder(top, 4.4, fall + 0.05)
				else
					obj = part(Vector3.new(1.2, 1.2, 4.4), CFrame.lookAt(top, to), rgb(70, 70, 85), Enum.Material.Metal)
					local tail = part(Vector3.new(0.8, 0.8, 3), obj.CFrame * CFrame.new(0, 0, 3.4), rgb(255, 120, 60))
					local w = Instance.new("WeldConstraint")
					tail.Anchored = false
					w.Part0, w.Part1 = obj, tail
					w.Parent = obj
					Debris:AddItem(tail, fall + 0.05)
				end
				if info.atk == "missile" then
					-- けむりの すじ
					for q = 1, 5 do
						task.delay(fall * q / 6, function()
							dust(top:Lerp(to, (q / 6) ^ 2), rgb(120, 120, 130), 2)
						end)
					end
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
	local boss = info.boss
	local V = Vector3.new
	local bx = model and model:GetPivot().Position.X or nil
	for _, z in info.zones or {} do
		local w = z.x1 - z.x0
		local cx = (z.x0 + z.x1) / 2
		local cy = (z.y0 + z.y1) / 2
		local face = cx >= (bx or cx) and 1 or -1
		local g = V(cx, gy, z0)
		local c = V(cx, cy, z0)
		if atk == "slam" or atk == "wave" then
			-- 地面が われて 左右へ はしる
			local from = atk == "slam" and g or V(math.clamp(bx or cx, z.x0, z.x1), gy, z0)
			K.quake(from, math.min(w * 0.5, 9))
			for _, f in { 1, -1 } do
				local len = f == 1 and z.x1 - from.X or from.X - z.x0
				if len > 2 then
					if boss == "gigaice" then
						local n = math.max(2, math.floor(len / 3))
						for q = 1, n do
							task.delay(q * 0.03, K.crystals, V(from.X + f * len * q / n, gy - 0.4, z0 - 0.6), 90 - f * 22, 16, 2, atk == "wave" and 3.4 or 5.5, 1.6, 0.25)
						end
					else
						K.slabs(from, f, len, math.clamp(math.floor(len / 2.4), 3, 9), atk == "wave" and 3 or 5.5, col.main)
					end
				end
			end
			if boss == "nullmech" then
				K.scrap(g + V(0, 1, 0), 8, 7, false, 0.5)
				K.magArcs(g + V(0, 2, 1), 7, 5)
			elseif boss == "gigarock" then
				K.firePillar(from, atk == "wave" and 4 or 7, 1.8)
			end
			shake = atk == "wave" and 1.1 or 1.3
		elseif atk == "swipe" then
			-- からだごと なぎはらう 大きな 三日月
			local o = V(cx - face * w * 0.25, cy, z0 + 1)
			for q = 0, 2 do
				task.delay(q * 0.05, K.arc, o, w * (0.62 - q * 0.08), (z.y1 - z.y0) * (0.62 - q * 0.08), -14 + q * 10, 105, -65, 1.7 - q * 0.4, q == 1 and Color3.new(1, 1, 1) or col.main, 0.1, 0.34, face)
			end
			if boss == "gigarock" then
				K.toss(c, 9, 1, col.dark, Enum.Material.Slate, 8, 5, 0.6, nil, face)
			elseif boss == "gigaice" then
				K.crystals(V(z.x0 < cx and (face > 0 and z.x0 or z.x1) or cx, cy, z0), face > 0 and 0 or 180, 26, 4, w * 0.7, 1.8, 0.16)
			else
				K.magArcs(c, 5, 5)
				K.scrap(c, 8, 6, false, 0.4, face)
			end
			sparks(V(cx, cy, z0 + 1), col.main, 24, 40, 1.4)
			shake = 0.9
		elseif atk == "rockrain" then
			K.quake(g, w * 0.55)
			K.toss(g + V(0, 1, 0), 7, 1.3, rgb(120, 92, 70), Enum.Material.Slate, 6, 6, 0.65)
			K.tongue(g, V(0, 5, 0), 2, K.FIRE[3], 0.4, 0.4, V(0, 1, 0))
			shake = 0.9
		elseif atk == "missile" then
			K.explode(g + V(0, 1.6, 0), 2.6, 2)
			dust(g + V(0, 0.5, 0), rgb(60, 60, 70), 8)
			shake = 1
		elseif atk == "icespike" then
			K.crystals(g + V(0, -0.5, 0), 90, 26, 5, 9, 2.4, 0.5)
			K.snow(g + V(0, 4, 0), 8, 5)
			sparks(V(cx, gy + 3, z0 + 1), Color3.new(1, 1, 1), 16, 30, 1)
			shake = 0.7
		elseif atk == "breath" then
			-- ふぶき：口から 先へ ひろがる
			local x0 = face > 0 and z.x0 or z.x1
			local h = z.y1 - z.y0
			for q = 0, 6 do
				task.delay(q * 0.035, function()
					local u = q / 6
					local at = V(x0 + face * w * u, cy, z0)
					K.snow(at, 9, 1.5 + h * 0.5 * u)
					mist(at, face, q % 2 == 0 and col.main or Color3.new(1, 1, 1), 1.5 + h * 0.45 * u)
					if q % 2 == 1 then
						K.crystals(V(at.X, gy - 0.3, z0 - 0.6), 90 - face * 30, 14, 2, 3 + u * 2, 1.4, 0.5)
					end
				end)
			end
			K.flake(V(x0 + face * w * 0.85, cy, z0 - 0.5), h * 0.7, 0.5, Color3.new(1, 1, 1))
			shake = 0.7
		elseif atk == "laser" or atk == "laser2" then
			-- 太い ビーム：白い しん・赤い 光・まきつく 電気・先で ばくはつ
			local h = z.y1 - z.y0
			local core = part(V(w, h * 0.35, 1), CFrame.new(c + V(0, 0, 0.6)), Color3.new(1, 1, 1))
			local glow = part(V(w, h * 0.8, 1.6), CFrame.new(c), col.main)
			local aura = part(V(w, h * 1.25, 1), CFrame.new(c - V(0, 0, 0.8)), col.main)
			glow.Transparency = 0.15
			aura.Transparency = 0.7
			tween(core, 0.1, { Size = V(w, h * 0.6, 1.2) })
			task.delay(0.3, function()
				for _, b in { core, glow, aura } do
					tween(b, 0.3, { Size = V(w, 0.1, 0.4), Transparency = 1 })
				end
			end)
			for _, b in { core, glow, aura } do
				Debris:AddItem(b, 0.75)
			end
			-- むねの コアから ビームの はじまりへ
			local tor = model and model:FindFirstChild("UpperTorso") :: BasePart?
			if tor then
				local a = Vector3.new(tor.Position.X, tor.Position.Y, z0 + 1)
				local b = V(face > 0 and z.x0 or z.x1, cy, z0 + 1)
				for q, wd in { h * 0.7, h * 0.35 } do
					local j = part(V(wd, wd, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), q == 1 and col.main or Color3.new(1, 1, 1))
					j.CFrame += V(0, 0, q * 0.3)
					task.delay(0.3, tween, j, 0.3, { Size = V(0.1, 0.1, (b - a).Magnitude), Transparency = 1 })
					Debris:AddItem(j, 0.75)
				end
			end
			for q = 0, 2 do
				task.delay(q * 0.08, K.zbolt, V(z.x0, cy, z0 + 1.4), V(z.x1, cy, z0 + 1.4), q % 2 == 0 and rgb(255, 130, 130) or rgb(120, 200, 255), 10, h * 0.6, 0.2, 0.35)
			end
			local far = V(face > 0 and z.x1 or z.x0, cy, z0 + 1)
			K.explode(far, 2, 1)
			sparks(far, col.main, 20, 40, 1.4)
			K.oval(V(bx or cx, cy, z0 + 1), 0.4, 1, 2, h * 1.6, Color3.new(1, 1, 1), 0.3, 0.4)
			shake = 1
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

-- ストーリーの ボスの 覚醒：光の わ・火花・からだの 色（もどる ときは 色を とる）
function RaidFX.awake(model: Model?, col: Color3, on: boolean)
	local root = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not model or not root then
		return
	end
	local old = model:FindFirstChild("BossAwake")
	if old then
		old:Destroy()
	end
	sparks(root.Position, col, on and 60 or 24, 60, 2, 0.9)
	if not on then
		return
	end
	local h = Instance.new("Highlight")
	h.Name = "BossAwake"
	h.FillColor = col
	h.OutlineColor = col:Lerp(Color3.new(1, 1, 1), 0.6)
	h.FillTransparency = 0
	h.OutlineTransparency = 0.1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = model
	tween(h, 0.7, { FillTransparency = 0.68 })
	task.delay(0.75, function()
		while h.Parent do
			h.FillTransparency = 0.68 + math.sin(os.clock() * 5) * 0.08
			task.wait(0.05)
		end
	end)
	for i = 0, 2 do
		task.delay(i * 0.14, function()
			local ring = part(Vector3.new(0.4, 4, 4), CFrame.new(root.Position - Vector3.new(0, 0, 4)) * CFrame.Angles(0, math.rad(90), 0), i == 1 and Color3.new(1, 1, 1) or col, nil, Enum.PartType.Cylinder)
			ring.Transparency = 0.72
			tween(ring, 0.5, { Size = Vector3.new(0.4, 18 + i * 4, 18 + i * 4), Transparency = 1 })
			Debris:AddItem(ring, 0.65)
		end)
	end
end

-- 巨大戦：巨大化（足もとの 地ひびき・土けむり・からだが 光る）／down … たおれた（すがたは のこす）
function RaidFX.giant(model: Model?, col: Color3, down: boolean?)
	local root = model and model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not model or not root then
		return
	end
	local h = Instance.new("Highlight")
	h.Name = "GiantGlow"
	h.FillColor = down and Color3.new(1, 1, 1) or col
	h.OutlineColor = Color3.new(1, 1, 1)
	h.FillTransparency = 0.15
	h.OutlineTransparency = 0.1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = model
	tween(h, 1.1, { FillTransparency = 1, OutlineTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(h, 1.2)
	local function foot(): Vector3
		return root.Position - Vector3.new(0, root.Size.Y * 1.5, 0)
	end
	for i = 0, 2 do
		task.delay((down and 0.5 or 0.1) + i * 0.22, function()
			if root.Parent then
				if i == 0 then
					K.quake(foot(), 5)
				end
				K.toss(foot(), 7 + i * 3, 1.1 + i * 0.3, rgb(120, 105, 95), Enum.Material.Slate, 9, 7, 0.8)
			end
		end)
	end
	if down then
		sparks(root.Position, col, 40, 55, 1.6, 0.8)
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
		local gd = pos - Vector3.new(0, 5, 0)
		if boss == "gigaice" then
			K.crystals(gd, 90, 60, 7, 14, 5, 0.25)
			K.snow(pos, 30, 12)
			H.chunks(pos, 26, 1.6, col.main, Enum.Material.Glass, 18, 0.9, nil, true)
		elseif boss == "nullmech" then
			K.explode(pos, 6, 6)
			K.scrap(pos, 24, 16, false, 0.8)
			K.magArcs(pos, 12, 8)
		else
			K.quake(gd, 14)
			K.toss(pos, 26, 2.4, col.dark, Enum.Material.Slate, 14, 12, 1)
			K.firePillar(gd, 14, 3)
		end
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
