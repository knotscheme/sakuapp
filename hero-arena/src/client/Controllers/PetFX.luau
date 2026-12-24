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
PetFX.off = false -- リプレイ中は みんな けす
PetFX.any = false -- ためし：プレイヤーで ない キャラにも 出す
PetFX.others = true -- ほかの 人の ペットを 見せるか
PetFX.mine = nil :: Model?
PetFX.onPet = nil :: ((Model) -> ())?

local V, CN, A = Vector3.new, CFrame.new, CFrame.Angles
local rnd = math.random
local SCALE = { lobby = 0.72, lane = 0.6 }
local FAR = 26 -- これより はなれたら ポンと あらわれる
local ACT = { win = 2.7, hurt = 0.85, ult = 1.9, pet = 2.3, love = 2.5 }
PetFX.ACT = ACT

-- ペットごとの くらしかた：fly … うかぶ 高さ（rest … じっと して いる とき）、T・hop … 一歩の はやさと 高さ、lie … ねる ときの ふせかた
local KIND: { [string]: any } = {
	slime = { T = 0.34, hop = 1, bit = "Drop" },
	wolf = { T = 0.25, hop = 0.34, lie = 0.34, size = 0.95 },
	rabbit = { T = 0.36, hop = 1.25, lie = 0.26, size = 0.95 },
	fire = { fly = 0.55, rest = 0.4, bit = "HandFireL", size = 0.85 },
	bee = { fly = 1.05, rest = 0.75, bit = "Honey", size = 0.85 },
	dragon = { fly = 1.25, rest = 0, bit = "Crystal", size = 0.92 },
}
PetFX.KIND = KIND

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
	if name == "Heart" or name == "Bubble" then
		set = meshes(name == "Heart" and "fx" or "slime")
		t = set and set:FindFirstChild(name)
	end
	if not t or #bits > 70 then
		return
	end
	local p = copy(t)
	p.Parent = home()
	table.insert(bits, { p = p, base = (t :: MeshPart).Size, pos = pos, vel = vel, size = size, life = life, t = 0, g = grav, sway = rise and rnd() * 6 or nil })
end
local function splash(q: any, n: number, pow: number)
	local name = KIND[q.kind] and KIND[q.kind].bit
	if not name then
		return
	end
	for i = 1, n do
		local a = i / n * math.pi * 2 + rnd()
		bit(q.kind, name, q.pos + V(0, 0.15, 0), V(math.cos(a) * pow, pow * (0.7 + rnd() * 0.6), math.sin(a) * pow), (0.1 + rnd() * 0.12) * q.k / 0.6, 0.45 + rnd() * 0.15, 26)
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
			parts[t.Name] = { p = p, size = t.Size, off = t:GetAttribute("Off") or Vector3.zero, a = p.Transparency, h = t:GetAttribute("Hinge"), up = t:GetAttribute("Up") }
			if kind == "bee" and t.Name:sub(1, 4) == "Wing" then
				parts[t.Name].a = 0.22
			end
		end
	end
	local bt = meshes("slime") and (meshes("slime") :: Instance):FindFirstChild("Bubble")
	if bt then
		local p = copy(bt)
		p.Transparency = 1
		p.Parent = m
		parts.Bubble = { p = p, size = (bt :: MeshPart).Size, off = Vector3.zero, a = 1 }
	end
	if parts.Body then
		if kind == "slime" then
			parts.Body.p.Transparency = 0.2
		end
		parts.Body.p.Reflectance = kind == "slime" and 0.04 or 0
		parts.Body.p.CastShadow = true
		-- ロビーでは さわると なでられる
		for _, n in { "Body", "Head" } do
			if parts[n] then
				local cd = Instance.new("ClickDetector")
				cd.MaxActivationDistance = 18
				cd.Parent = parts[n].p
				cd.MouseClick:Connect(function()
					PetFX.act(char, (char:GetAttribute("HA_PetLv") or 1) >= 5 and "love" or "pet") -- なつき度 Lv5 から
					if PetFX.onPet then
						PetFX.onPet(char)
					end
				end)
			end
		end
	end
	m.Parent = home()
	local pos = spot(char, root)
	local q = {
		char = char, kind = kind, model = m, parts = parts, pos = pos, k = 0.01, yaw = 0, s = 0, sv = 0, lean = 0, bub = 0, face = "Eyes",
		blink = 1 + rnd() * 2, idle = 2 + rnd() * 2, still = 0, born = 0, mv = 0, ph = 0, fh = 0, lie = 0, seed = rnd() * 10, gy = pos.Y,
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

-- 止まって いる ときの むき
local function rest(q: any, root: BasePart, char: Model): number
	if PetFX.lane then
		-- よこから 見る ときは 顔を すこし 画面へ
		local l = root.CFrame.LookVector
		return math.atan2(l.X, l.Z + 1.15)
	end
	local to = root.Position - q.pos
	local cam = workspace.CurrentCamera
	if cam and char == PetFX.mine and (q.still > 0.7 or q.act) then
		to = cam.CFrame.Position - q.pos -- じぶんの ペットは こちらを 見て くれる
	end
	return math.atan2(to.X, to.Z)
end

-- 部品の まわしかた。前は +Z。rx が プラス … 上が 前へ たおれる（足は 後ろへ）
local function pose(q: any, now: number, dt: number, asleep: boolean): { [string]: CFrame }
	local R: { [string]: CFrame } = {}
	local k, mv, act, at = q.kind, q.mv, q.act, q.at or 0
	local s, c = math.sin, math.cos
	local t = now + q.seed
	local joy = act == "win" or act == "pet" or act == "love"
	local howl = act == "ult" and math.clamp((at - 0.25) / 0.25, 0, 1) * math.clamp((1.8 - at) / 0.3, 0, 1) or 0
	local look = (1 - mv) * (asleep and 0 or 1)
	local tilt = act == "pet" and s(at * 6.5) * 0.22 or 0
	local nod = act == "hurt" and 0.3 or 0
	if k == "wolf" or k == "rabbit" then
		local lie = q.lie
		R.Head = A(-0.75 * howl + nod + lie * 0.25 + s(t * 1.9) * 0.03 - mv * 0.08, s(t * 0.7) * 0.18 * look, tilt + s(t * 0.9) * 0.05 * look)
		if k == "wolf" then
			q.ph += dt * 21 * mv
			local a = s(q.ph)
			local b = s(q.ph + 2.5)
			R.LegFL = A(-a * 0.85 * mv - lie * 1.35, 0, 0)
			R.LegFR = A(-s(q.ph + 0.5) * 0.85 * mv - lie * 1.35, 0, 0)
			R.LegBL = A(-b * 0.85 * mv - lie * 1.2, 0, 0)
			R.LegBR = A(-s(q.ph + 3) * 0.85 * mv - lie * 1.2, 0, 0)
			R.Body = A(c(q.ph) * 0.1 * mv - howl * 0.12, 0, 0)
			local wag = joy and 22 or 8
			R.Tail = A(-mv * 0.5 + (act == "hurt" and -1.2 or 0) - lie * 0.7, s(now * wag) * (joy and 0.6 or 0.28) * (1 - lie), 0)
			local e = (act == "hurt" and 0.7 or 0) + mv * 0.25 + (s(t * 1.3) > 0.97 and 0.3 or 0)
			R.EarL, R.EarR = A(-e, 0, -e * 0.4), A(-e, 0, e * 0.4)
		else
			local h = q.hop
			local u = h and math.min(1, h.t / h.T) or 0
			local up = h and (1 - 2 * u) or 0 -- 上がる ＋1 … 下がる −1
			local str = h and s(math.pi * u) or 0
			R.Body = A(-up * 0.32 - howl * 0.2, 0, 0)
			R.LegFL, R.LegFR = A(-str * 1.1 - lie * 1.2, 0, 0), A(-str * 0.95 - lie * 1.2, 0, 0)
			R.LegBL, R.LegBR = A(str * 1.0, 0, 0), A(str * 0.85, 0, 0)
			q.ear = (q.ear or 0) + (-up * 0.75 - (q.ear or 0)) * (1 - math.exp(-13 * dt))
			local e = q.ear - lie * 0.7 + (act == "hurt" and -0.7 or 0)
			R.EarL = A(e, 0, s(t * 1.6) * 0.06 + (joy and s(at * 13) * 0.22 or 0))
			R.EarR = A(e * 0.8, 0, s(t * 1.6 + 1) * 0.07 - (joy and s(at * 13) * 0.22 or 0))
			R.Tail = A(0, s(now * (joy and 25 or 9)) * (joy and 0.35 or 0.1), 0)
			R.Ribbon = A(q.ear * 0.12, 0, 0)
		end
	elseif k == "bee" then
		local f = asleep and s(t * 2) * 0.06 or s(now * 47) * 0.42
		R.WingL, R.WingR = A(0, 0, f), A(0, 0, -f)
		R.Wing2L, R.Wing2R = A(0, 0, -f * 0.8), A(0, 0, f * 0.8)
		R.Body = A(mv * 0.3 - howl * 0.3, 0, s(t * 2.1) * 0.05)
		R.Head = A(nod - mv * 0.16 + s(t * 2.3) * 0.04, s(t * 0.8) * 0.16 * look, tilt)
		R.Antenna = A(-mv * 0.35 + s(t * 3.1) * 0.08, 0, joy and s(at * 14) * 0.2 or 0)
		R.LegL, R.LegR = A(mv * 0.6 + s(t * 2.6) * 0.15, 0, 0), A(mv * 0.6 + s(t * 2.6 + 1) * 0.15, 0, 0)
		R.Honey = A(s(t * 2.4) * 0.06, 0, s(t * 1.9) * 0.05)
	elseif k == "fire" then
		local w = s(t * 5.3) * 0.07 + s(t * 8.1) * 0.04
		R.Body = A(mv * 0.32, 0, s(t * 1.7) * 0.05 + tilt * 0.6)
		R.Flame = A(-mv * 0.5 + s(t * 6.2) * 0.05, 0, w)
		R.HandFireL, R.HandFireR = A(0, 0, s(t * 7.1) * 0.14), A(0, 0, s(t * 6.7 + 1) * 0.14)
		local arm = joy and s(at * 15) * 0.45 or asleep and -0.9 or s(t * 2.2) * 0.12
		R.ArmL, R.ArmR = A(0, 0, arm - mv * 0.3), A(0, 0, -(arm - mv * 0.3))
		q.big = { Flame = 1 + s(t * 7.7) * 0.05 + howl * 0.55 - (asleep and 0.25 or 0), HandFireL = 1 + s(t * 9) * 0.09 + howl * 0.7, HandFireR = 1 + s(t * 8.3) * 0.09 + howl * 0.7 }
	elseif k == "dragon" then
		local air = math.clamp(q.fh / 0.5, 0, 1)
		q.ph += dt * (7 + 7 * air)
		local f = s(q.ph) * (0.1 + 0.62 * air) + howl * 0.35 + (joy and s(at * 20) * 0.3 or 0)
		local fold = (1 - air) * (1 - howl) * 0.55
		R.WingL, R.WingR = A(0, fold, f), A(0, -fold, -f)
		R.Body = A(air * mv * 0.45 - howl * 0.18, 0, 0)
		R.Head = A(-air * mv * 0.35 - howl * 0.2 + nod + (asleep and 0.35 or 0) + s(t * 1.8) * 0.03, s(t * 0.7) * 0.2 * look, tilt)
		R.LegL, R.LegR = A(air * 0.7 + s(t * 3) * 0.1 * air, 0, 0), A(air * 0.55 + s(t * 3 + 1.4) * 0.1 * air, 0, 0)
		R.ArmL, R.ArmR = A(-air * 0.3 - howl * 0.8, 0, howl * 0.7 + (joy and 0.5 + s(at * 14) * 0.4 or 0)), A(-air * 0.3 - howl * 0.8, 0, -howl * 0.7 - (joy and 0.5 + s(at * 14) * 0.4 or 0))
		R.Tail = A(-air * 0.2, s(t * (joy and 12 or 2.1)) * (joy and 0.4 or 0.22), 0)
		local e = act == "hurt" and 0.6 or s(t * 1.4) * 0.08
		R.EarFinL, R.EarFinR = A(0, e, 0), A(0, -e, 0)
	end
	return R
end

local function step(q: any, dt: number, now: number): boolean
	local char: Model = q.char
	local root = char.Parent and rootOf(char)
	if not root then
		return false
	end
	local show = not PetFX.off and (PetFX.others or char == PetFX.mine) and char:GetAttribute("HA_Pet") == q.kind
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
	local base = (PetFX.lane and SCALE.lane or SCALE.lobby) * ((KIND[q.kind] or KIND.slime).size or 1)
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
	local spin, jump, sizeUp, shake, flip = 0, 0, 1, 0, 0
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
		elseif q.act == "love" then
			-- なついた しぐさ：2かい 宙がえりして、ハートを ふりまく
			face = "Happy"
			local n = q.at / (T / 2)
			local i, f = math.floor(n), n % 1
			local w = math.clamp((f - 0.12) / 0.62, 0, 1)
			jump = 4 * 2.3 * w * (1 - w)
			flip = -math.pi * 2 * w * w * (3 - 2 * w)
			if i ~= q.beat - 1 and i < 2 then
				q.beat = i + 1
				q.sv = -9
				for j = 1, 6 do
					local a = j / 6 * math.pi * 2
					bit(q.kind, "Heart", q.pos + V(math.cos(a) * 0.8, 1.2 * q.k, math.sin(a) * 0.8), V(math.cos(a) * 1.5, 2.4, math.sin(a) * 1.5), 0.4, 1.3, 0, 1)
				end
			end
		else -- pet：なでられて うっとり
			face = "Happy"
			q.lean += (math.sin(q.at * 6.5) * (q.kind == "slime" and 0.2 or 0.06) - q.lean) * (1 - math.exp(-14 * dt))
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

	local K = KIND[q.kind] or KIND.slime
	if K.fly then ------------------------------------------ とぶ：すうっと ついて くる
		local gy = air and feet or g :: number
		local far = d.Magnitude > (q.go and 0.35 or 1.1)
		q.go = far and not q.act
		moving = q.go or air
		local hi = (moving or q.act == "ult") and K.fly or K.rest
		q.still = moving and 0 or q.still + dt
		if q.still > 16 then
			hi = q.kind == "bee" and -0.28 or 0
		end
		q.fh += (hi - q.fh) * (1 - math.exp(-5 * dt))
		local vel = (q.go or air) and V(q.ov.X, 0, q.ov.Z) * 0.75 + d * 3.4 or Vector3.zero
		q.fv = (q.fv or Vector3.zero):Lerp(vel, 1 - math.exp(-9 * dt))
		q.gy += (gy - q.gy) * (1 - math.exp(-7 * dt))
		local bob = math.sin(now * 3 + q.seed) * 0.12 * math.clamp(q.fh / 0.4, 0, 1)
		q.pos = V(q.pos.X, 0, q.pos.Z) + V(q.fv.X, 0, q.fv.Z) * dt + V(0, q.gy + math.max(q.fh, -0.28) * q.k / 0.6 + bob, 0)
		if q.go and q.fv.Magnitude > 1.5 then
			yawTo = math.atan2(q.fv.X, q.fv.Z)
		elseif not moving then
			yawTo = rest(q, root, char)
		end
		if air and not q.go then
			yawTo = math.atan2(root.CFrame.LookVector.X, root.CFrame.LookVector.Z)
		end
	elseif air then --------------------------------------------- あわに 入って うかぶ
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
			q.s = (q.kind == "slime" and 0.26 or 0.09) * math.abs(1 - 2 * u) ^ 1.4 * math.min(1, u * 6)
			q.sv = 0
			moving = true
			if u >= 1 then
				q.hop = nil
				q.sv = -(5 + math.min(6, h.h * 4)) * (q.kind == "slime" and 1 or 0.45)
				if h.h > 0.9 then
					splash(q, 3, 3)
				end
			end
		elseif not q.act and d.Magnitude > 1.1 then
			-- つぎの 一歩：もち主が 速いほど 大きく とぶ
			local T = K.T
			local lead = V(q.ov.X, 0, q.ov.Z) * T
			local go = d + lead
			local len = math.min(go.Magnitude, 13)
			local to = q.pos + go.Unit * len
			q.hop = { a = q.pos, b = to, gy = ground(to, feet) or g, t = 0, T = T, h = (0.45 + math.min(0.9, len * 0.13)) * K.hop }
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
		else
			yawTo = rest(q, root, char)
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
			elseif r == 2 and not K.fly then
				q.hop = { a = q.pos, b = q.pos, gy = g, t = 0, T = 0.34, h = 0.55 }
				q.yawGo = yawTo
			else
				q.sv = q.kind == "slime" and 5.5 or 3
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

	q.mv += ((moving and 1 or 0) - q.mv) * (1 - math.exp(-12 * dt))
	q.lie += ((asleep and 1 or 0) - q.lie) * (1 - math.exp(-5 * dt))
	q.big = nil
	local R = q.kind ~= "slime" and pose(q, now, dt, asleep) or nil

	-- 部品を ならべる（足もとが まん中）
	local k = q.k * sizeUp
	local sy = 1 + (q.kind == "slime" and q.s or q.s * 0.55)
	local sx = 1 / math.sqrt(sy)
	local sc = V(sx, sy, sx) * k
	local pos = q.pos - V(0, (K.lie or 0) * q.lie * q.k, 0) + V(shake > 0 and math.sin(now * 70) * shake or 0, jump * q.k / 0.6, 0)
	local cf = CN(pos) * A(0, q.yaw + spin, 0) * A(0, 0, q.lean)
	if flip ~= 0 then
		cf = cf * CN(0, 1.1 * q.k, 0) * A(flip, 0, 0) * CN(0, -1.1 * q.k, 0)
	end
	local F: { [string]: CFrame } = {}
	local function frame(name: string): CFrame
		local t = q.parts[name]
		if not R or not t or not t.h then
			return cf
		end
		local f = F[name]
		if not f then
			f = t.up and t.up ~= "" and frame(t.up) or cf
			local rot = R[name]
			if rot then
				f = f * CN(t.h * sc) * rot * CN(-t.h * sc)
			end
			F[name] = f
		end
		return f
	end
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
		local big = q.big and q.big[name]
		if big then
			t.p.Size *= big
			t.p.CFrame = frame(name) * CN((t.h + (t.off - t.h) * big) * sc)
		else
			t.p.CFrame = frame(name) * CN(t.off * sc)
		end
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
	local Players = game:GetService("Players")
	local me = Players.LocalPlayer
	RunService.RenderStepped:Connect(function(dt)
		local lane = me and me:GetAttribute("HA_PetLane")
		if lane ~= nil then
			PetFX.lane = lane == true
		end
		-- 新しい もち主・ペットの とりかえ・体の 作り直し
		for _, c in CollectionService:GetTagged(PetFX.TAG) do
			local q = pets[c]
			-- 写し（リプレイ・リザルト）にも しるしが つくので、本人の 体だけ
			if c:IsA("Model") and c.Parent and (PetFX.any or Players:GetPlayerFromCharacter(c)) and (not q or q.kind ~= c:GetAttribute("HA_Pet")) and c:GetAttribute("HA_Pet") then
				PetFX.add(c)
			end
		end
		if next(pets) or #bits > 0 then
			PetFX._step(math.min(dt, 0.05), os.clock())
		end
	end)
end

return PetFX
