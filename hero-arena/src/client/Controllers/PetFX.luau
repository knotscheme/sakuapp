--!strict
-- ペット：もち主の うしろを ついて くる（じぶんの 画面だけで うごかす。当たり判定は ない）
--  * キャラに タグ「HA_Pet」と 属性 HA_Pet（ペットの Id）が ついて いると 出る
--  * 地面では ぴょんぴょん はねる。足場の ない ところでは あわに 入って うかぶ
--  * PetFX.act(キャラ, "win" / "hurt" / "ult" / "pet") … しぐさ
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")

local PetFX = {}
PetFX.TAG = "HA_Pet"
PetFX.lane = false -- 対戦中（よこから 見る）：すこし 小さく、キャラの おくがわに いる
PetFX.others = true -- ほかの 人の ペットを 見せるか
PetFX.mine = nil :: Model?
PetFX.onPet = nil :: ((Model) -> ())?

local V, CN, A = Vector3.new, CFrame.new, CFrame.Angles
local rnd = math.random
local SCALE = { lobby = 0.72, lane = 0.6 }
local FAR = 26 -- これより はなれたら ポンと あらわれる
local ACT = { win = 2.7, hurt = 0.85, ult = 1.9, pet = 2.3 }
PetFX.ACT = ACT

local pets: { [Model]: any } = {}
PetFX.pets = pets
local bits: { any } = {}
local folder: Folder? = nil
local function home(): Folder
	if not folder or not folder.Parent then
		local f = Instance.new("Folder")
		f.Name = "HA_Pets"
		f.Parent = workspace
		folder = f
	end
	return folder :: Folder
end

local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
ray.RespectCanCollide = true

local function meshes(kind: string): Instance?
	local f = Shared:FindFirstChild("PetMeshes")
	return f and f:FindFirstChild(kind)
end
local function copy(t: Instance): MeshPart
	local p = t:Clone() :: MeshPart
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	return p
end

------------------------------------------------------------ 小さな つぶ（しずく・ハート・あわ）
local function bit(kind: string, name: string, pos: Vector3, vel: Vector3, size: number, life: number, grav: number, rise: number?)
	local set = meshes(kind)
	local t = set and set:FindFirstChild(name)
	if not t or #bits > 70 then
		return
	end
	local p = copy(t)
	p.Parent = home()
	table.insert(bits, { p = p, base = (t :: MeshPart).Size, pos = pos, vel = vel, size = size, life = life, t = 0, g = grav, sway = rise and rnd() * 6 or nil })
end
local function splash(q: any, n: number, pow: number)
	for i = 1, n do
		local a = i / n * math.pi * 2 + rnd()
		bit(q.kind, "Drop", q.pos + V(0, 0.15, 0), V(math.cos(a) * pow, pow * (0.7 + rnd() * 0.6), math.sin(a) * pow), (0.1 + rnd() * 0.12) * q.k / 0.6, 0.45 + rnd() * 0.15, 26)
	end
end
local function stepBits(dt: number)
	for i = #bits, 1, -1 do
		local b = bits[i]
		b.t += dt
		local u = b.t / b.life
		if u >= 1 or not b.p.Parent then
			b.p:Destroy()
			table.remove(bits, i)
		else
			b.vel -= V(0, b.g * dt, 0)
			b.pos += b.vel * dt
			local s = b.size * math.min(1, u / 0.15) * math.min(1, (1 - u) / 0.35)
			local at = b.pos + (b.sway and V(math.sin(b.t * 5 + b.sway) * 0.14, 0, 0) or Vector3.zero)
			b.p.Size = b.base * math.max(s, 0.01)
			b.p.CFrame = CN(at) * A(0, 0, b.sway and math.sin(b.t * 4 + b.sway) * 0.25 or 0)
		end
	end
end

------------------------------------------------------------ 出す・しまう
local function flat(v: Vector3): Vector3
	local f = V(v.X, 0, v.Z)
	return f.Magnitude > 0.01 and f.Unit or V(0, 0, 1)
end
local function rootOf(char: Model): BasePart?
	local r = char:FindFirstChild("HumanoidRootPart")
	return r and r:IsA("BasePart") and r or nil
end
local function feetOf(char: Model, root: BasePart): number
	local h = char:FindFirstChildOfClass("Humanoid")
	return root.Position.Y - root.Size.Y / 2 - (h and h.HipHeight or 2)
end
local function spot(char: Model, root: BasePart): Vector3
	local look = flat(root.CFrame.LookVector)
	local feet = feetOf(char, root)
	local at = V(root.Position.X, feet, root.Position.Z)
	if PetFX.lane then
		return at - look * 3.7 + V(0, 0, -1.3)
	end
	return at - look * 2.4 + look:Cross(Vector3.yAxis) * 2
end

function PetFX.drop(char: Model)
	local q = pets[char]
	if q then
		pets[char] = nil
		q.model:Destroy()
	end
end

function PetFX.add(char: Model): any
	local kind = tostring(char:GetAttribute("HA_Pet") or "")
	local set = meshes(kind)
	local root = rootOf(char)
	PetFX.drop(char)
	if not set or not root then
		return nil
	end
	local m = Instance.new("Model")
	m.Name = "Pet_" .. kind
	local parts = {}
	for _, t in set:GetChildren() do
		if t:IsA("MeshPart") and t.Name ~= "Drop" and t.Name ~= "Heart" and t.Name ~= "Bubble" then
			local p = copy(t)
			p.Parent = m
			parts[t.Name] = { p = p, size = t.Size, off = t:GetAttribute("Off") or Vector3.zero, a = p.Transparency }
		end
	end
	local bt = set:FindFirstChild("Bubble")
	if bt then
		local p = copy(bt)
		p.Transparency = 1
		p.Parent = m
		parts.Bubble = { p = p, size = (bt :: MeshPart).Size, off = Vector3.zero, a = 1 }
	end
	if parts.Body then
		parts.Body.p.Transparency = 0.2
		parts.Body.p.Reflectance = 0.04
		parts.Body.p.CastShadow = true
		-- ロビーでは さわると なでられる
		local cd = Instance.new("ClickDetector")
		cd.MaxActivationDistance = 18
		cd.Parent = parts.Body.p
		cd.MouseClick:Connect(function()
			PetFX.act(char, "pet")
			if PetFX.onPet then
				PetFX.onPet(char)
			end
		end)
	end
	m.Parent = home()
	local pos = spot(char, root)
	local q = {
		char = char, kind = kind, model = m, parts = parts, pos = pos, k = 0.01, yaw = 0, s = 0, sv = 0, lean = 0, bub = 0, face = "Eyes",
		blink = 1 + rnd() * 2, idle = 2 + rnd() * 2, still = 0, born = 0, seed = rnd() * 10, gy = pos.Y,
	}
	pets[char] = q
	return q
end

-- しぐさ。おなじ ものは つづけて かさねない
function PetFX.act(char: Model?, name: string)
	local q = char and pets[char]
	if not q or not (ACT :: any)[name] then
		return
	end
	if q.act and (q.act == name or (name == "hurt" and q.act ~= "pet")) and q.at < (ACT :: any)[q.act] * 0.7 then
		return
	end
	q.act, q.at, q.beat = name, 0, 0
	q.still = 0
	q.hop = nil
end

------------------------------------------------------------ うごき
local function ground(p: Vector3, feet: number): number?
	local hit = workspace:Raycast(V(p.X, feet + 3.2, p.Z), V(0, -12, 0), ray)
	return hit and hit.Position.Y or nil
end
local function out(u: number): number
	return 1 - (1 - u) ^ 3
end

local function step(q: any, dt: number, now: number): boolean
	local char: Model = q.char
	local root = char.Parent and rootOf(char)
	if not root then
		return false
	end
	local show = (PetFX.others or char == PetFX.mine) and char:GetAttribute("HA_Pet") == q.kind
	if not show then
		q.model.Parent = nil
		return char:GetAttribute("HA_Pet") == q.kind
	elseif q.model.Parent == nil then
		q.model.Parent = home()
	end
	local feet = feetOf(char, root)
	local want = spot(char, root)
	local lastRoot = q.lastRoot or root.Position
	local ov = (root.Position - lastRoot) / math.max(dt, 1e-3)
	q.lastRoot = root.Position
	q.ov = (q.ov or Vector3.zero):Lerp(V(ov.X, 0, ov.Z), 1 - math.exp(-10 * dt))
	q.born += dt
	local base = PetFX.lane and SCALE.lane or SCALE.lobby
	q.k += (base - q.k) * (1 - math.exp(-9 * dt))

	local d = V(want.X - q.pos.X, 0, want.Z - q.pos.Z)
	if d.Magnitude > FAR or math.abs(want.Y - q.pos.Y) > FAR then
		splash(q, 6, 5)
		q.pos, q.hop, q.k, q.sv = want, nil, 0.05, 7
		d = Vector3.zero
	end
	local g = ground(want, feet)
	local air = g == nil or math.abs((g :: number) - feet) > 7
	local yawTo = q.yaw
	local spin, jump, sizeUp, shake = 0, 0, 1, 0
	local face = "Eyes"
	local moving = false

	if q.act then ------------------------------------------ しぐさ
		q.at += dt
		local T = (ACT :: any)[q.act]
		local u = q.at / T
		if q.act == "win" then
			-- 3かい、くるくる まわって とびはねる
			local n = q.at / (T / 3)
			local i, f = math.floor(n), n % 1
			jump = 4 * 1.9 * f * (1 - f)
			spin = out(f) * math.pi * 2
			face = "Happy"
			if i ~= q.beat then
				q.beat = i
				q.sv = -9
				splash(q, 5, 5)
			end
		elseif q.act == "ult" then
			-- ぎゅっと ちぢんで、大きく とび上がって 光る
			if q.at < 0.3 then
				q.s += (-0.42 - q.s) * (1 - math.exp(-22 * dt))
				q.sv = 0
			else
				local f = math.min(1, (q.at - 0.3) / 1.0)
				jump = 4 * 3.1 * f * (1 - f)
				sizeUp = 1 + 0.4 * math.sin(math.pi * math.min(1, (q.at - 0.3) / 1.5))
				if q.beat == 0 then
					q.beat = 1
					q.sv = 13
					splash(q, 8, 7)
				elseif q.beat == 1 and f >= 1 then
					q.beat = 2
					q.sv = -13
					splash(q, 9, 7)
				end
			end
		elseif q.act == "hurt" then
			if q.beat == 0 then
				q.beat = 1
				q.sv = -14
				splash(q, 4, 5)
			end
			shake = (1 - u) * 0.12
		else -- pet：なでられて うっとり
			face = "Happy"
			q.lean += (math.sin(q.at * 6.5) * 0.2 - q.lean) * (1 - math.exp(-14 * dt))
			if q.at > q.beat * 0.36 and q.beat < 5 then
				q.beat += 1
				q.sv += 2.2
				bit(q.kind, "Heart", q.pos + V((rnd() - 0.5) * 1.1, 2.2 * q.k, 0.3), V(0, 1.5, 0), 0.36, 1.15, 0, 1)
			end
		end
		if u >= 1 then
			q.act = nil
			q.idle = 1.5
		end
	end

	if air then --------------------------------------------- あわに 入って うかぶ
		q.bub += (1 - q.bub) * (1 - math.exp(-9 * dt))
		q.hop = nil
		local to = want + V(0, 1.5 + math.sin(now * 2.2 + q.seed) * 0.25, 0)
		q.pos = q.pos:Lerp(to, 1 - math.exp(-7 * dt))
		q.gy = q.pos.Y
		yawTo = math.atan2(root.CFrame.LookVector.X, root.CFrame.LookVector.Z)
		q.still = 0
	else
		if q.bub > 0.5 and q.pos.Y - (g :: number) < 2.2 then
			q.bubPop = true
		end
		q.bub *= math.exp(-14 * dt)
		if q.bubPop and q.bub < 0.4 then
			q.bubPop = nil
			splash(q, 6, 4)
		end
		if q.hop then
			local h = q.hop
			h.t += dt
			local u = math.min(1, h.t / h.T)
			h.b = V(h.b.X, h.gy, h.b.Z)
			local p = h.a:Lerp(h.b, u)
			q.pos = V(p.X, h.a.Y + (h.b.Y - h.a.Y) * u + 4 * h.h * u * (1 - u), p.Z)
			q.s = 0.26 * math.abs(1 - 2 * u) ^ 1.4 * math.min(1, u * 6)
			q.sv = 0
			moving = true
			if u >= 1 then
				q.hop = nil
				q.sv = -(5 + math.min(6, h.h * 4))
				if h.h > 0.9 then
					splash(q, 3, 3)
				end
			end
		elseif not q.act and d.Magnitude > 1.1 then
			-- つぎの 一歩：もち主が 速いほど 大きく とぶ
			local T = 0.34
			local lead = V(q.ov.X, 0, q.ov.Z) * T
			local go = d + lead
			local len = math.min(go.Magnitude, 13)
			local to = q.pos + go.Unit * len
			q.hop = { a = q.pos, b = to, gy = ground(to, feet) or g, t = 0, T = T, h = 0.45 + math.min(0.9, len * 0.13) }
			q.yawGo = math.atan2(go.X, go.Z)
			moving = true
			q.still = 0
		else
			local gg = ground(q.pos, feet) or g :: number
			q.pos = V(q.pos.X, q.pos.Y + (gg - q.pos.Y) * (1 - math.exp(-16 * dt)), q.pos.Z)
			q.still += dt
		end
		if moving then
			yawTo = q.yawGo or q.yaw
		elseif PetFX.lane then
			-- よこから 見る ときは 顔を すこし 画面へ
			local l = root.CFrame.LookVector
			yawTo = math.atan2(l.X, l.Z + 1.15)
		else
			local to = root.Position - q.pos
			local cam = workspace.CurrentCamera
			if cam and char == PetFX.mine and (q.still > 0.7 or q.act) then
				to = cam.CFrame.Position - q.pos -- じぶんの ペットは こちらを 見て くれる
			end
			yawTo = math.atan2(to.X, to.Z)
		end
	end

	-- じっと して いる ときの しぐさ：まわりを 見る・小さく はねる・のびを する。長く とまると ねむる
	local asleep = q.still > 16 and not q.act
	if asleep then
		face = "Sleep"
		q.s += (math.sin(now * 1.7) * 0.05 - 0.07 - q.s) * (1 - math.exp(-5 * dt))
		q.sv = 0
		q.zz = (q.zz or 0) + dt
		if q.zz > 2.2 then
			q.zz = 0
			bit(q.kind, "Bubble", q.pos + CFrame.Angles(0, q.yaw, 0):VectorToWorldSpace(V(0.3, 1.5, 0.9) * q.k), V(0.2, 0.7, 0), 0.3, 1.7, 0, 1)
		end
	elseif not moving and not q.act and not air then
		q.idle -= dt
		if q.idle <= 0 then
			q.idle = 2.6 + rnd() * 3
			local r = rnd(3)
			if r == 1 then
				q.peek = { t = 0, w = (rnd() < 0.5 and -1 or 1) * 0.9 }
			elseif r == 2 then
				q.hop = { a = q.pos, b = q.pos, gy = g, t = 0, T = 0.34, h = 0.55 }
				q.yawGo = yawTo
			else
				q.sv = 5.5
			end
		end
	end
	if q.peek then
		q.peek.t += dt
		local u = q.peek.t / 1.7
		yawTo += q.peek.w * math.sin(math.min(1, u) * math.pi * 2)
		if u >= 1 then
			q.peek = nil
		end
	end

	-- ぷるぷる（ばね）
	local steps = math.max(1, math.ceil(dt / 0.012))
	for _ = 1, steps do
		local h = dt / steps
		q.sv += (-250 * q.s - 9.5 * q.sv) * h
		q.s = math.clamp(q.s + q.sv * h, -0.5, 0.5)
	end
	if not asleep then
		q.s += math.sin(now * 3.4 + q.seed) * 0.0009
	end
	if q.act ~= "pet" then
		q.lean *= math.exp(-8 * dt)
	end
	local dy = (yawTo - q.yaw + math.pi) % (2 * math.pi) - math.pi
	q.yaw += dy * (1 - math.exp(-11 * dt))

	-- まばたき
	q.blink -= dt
	local lid = 1
	if q.blink < 0 then
		lid = math.abs(1 - math.min(1, -q.blink / 0.16) * 2)
		if q.blink < -0.16 then
			q.blink = (rnd() < 0.2) and 0.12 or 2 + rnd() * 3
		end
	end

	-- 部品を ならべる（足もとが まん中）
	local k = q.k * sizeUp
	local sy = 1 + q.s
	local sx = 1 / math.sqrt(sy)
	local sc = V(sx, sy, sx) * k
	local pos = q.pos + V(shake > 0 and math.sin(now * 70) * shake or 0, jump * q.k / 0.6, 0)
	local cf = CN(pos) * A(0, q.yaw + spin, 0) * A(0, 0, q.lean)
	for name, t in q.parts do
		local s, a = sc, t.a
		if name == "Bubble" then
			local r = 2.75 * q.k * (0.3 + 0.7 * q.bub)
			t.p.Transparency = 1 - 0.32 * math.clamp(q.bub * 1.4 - 0.4, 0, 1)
			t.p.Size = t.size * r
			t.p.CFrame = CN(pos + V(0, 1.02 * q.k, 0)) * A(0, now * 0.5, 0)
			continue
		elseif name == "Eyes" or name == "Happy" or name == "Sleep" then
			a = name == face and 0 or 1
			if name == "Eyes" then
				local big = q.act == "hurt" and 1.25 or 1
				s = V(sc.X * big, sc.Y * math.max(0.08, lid) * big, sc.Z)
			end
		elseif name == "Core_N" then
			a = q.act == "ult" and q.at > 0.3 and 0.8 or 1 -- 光る 核は 絵で かいて ある（球を くっきり 見せると 口に 見える）
			s = sc * 1.6
		end
		if t.p.Transparency ~= a and name ~= "Body" then
			t.p.Transparency = a
		end
		t.p.Size = t.size * s
		t.p.CFrame = cf * CN(t.off * sc)
	end
	local body = q.parts.Body
	if body and body.p.CanQuery ~= not PetFX.lane then
		body.p.CanQuery = not PetFX.lane
	end
	return true
end
PetFX._step = function(dt: number, now: number)
	local skip: { Instance } = { home() }
	for char in pets do
		table.insert(skip, char)
	end
	ray.FilterDescendantsInstances = skip
	for char, q in pets do
		if not step(q, dt, now) then
			PetFX.drop(char)
		end
	end
	stepBits(dt)
end

function PetFX.clear()
	for char in pets do
		PetFX.drop(char)
	end
	for _, b in bits do
		b.p:Destroy()
	end
	table.clear(bits)
end

local started = false
function PetFX.start()
	if started then
		return
	end
	started = true
	local me = game:GetService("Players").LocalPlayer
	RunService.RenderStepped:Connect(function(dt)
		local lane = me and me:GetAttribute("HA_PetLane")
		if lane ~= nil then
			PetFX.lane = lane == true
		end
		-- 新しい もち主・ペットの とりかえ・体の 作り直し
		for _, c in CollectionService:GetTagged(PetFX.TAG) do
			local q = pets[c]
			if c:IsA("Model") and c.Parent and (not q or q.kind ~= c:GetAttribute("HA_Pet")) and c:GetAttribute("HA_Pet") then
				PetFX.add(c)
			end
		end
		if next(pets) or #bits > 0 then
			PetFX._step(math.min(dt, 0.05), os.clock())
		end
	end)
end

return PetFX
