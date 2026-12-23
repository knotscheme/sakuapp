--!strict
-- 進化アバターだけの 追加エフェクト（見た目だけ。当たりは ノーマルと おなじ）
--  ビースト … 空中に のこる ツメあと・巨大な 銀の 狼／フレイム … 青い 火の粉・青い 太陽／シャドウ … 大鎌を 手に とって ふる・巨大な 死神
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Mutation: any = require(Shared:WaitForChild("Mutation"))
local Theme = require(script.Parent:WaitForChild("FxTheme"))
local task = Theme.task
local MoveFX: any = require(script.Parent:WaitForChild("MoveFX"))
local _ = require(script.Parent:WaitForChild("RichFX"))
local H, K = MoveFX._h, MoveFX._r
local V, CN, A = Vector3.new, CFrame.new, CFrame.Angles
local WHITE, NEON = Color3.new(1, 1, 1), Enum.Material.Neon
local BALL = Enum.PartType.Ball
local rgb, rnd = Color3.fromRGB, math.random
local CYAN, VIOLET, PURPLE = rgb(90, 235, 255), rgb(150, 60, 255), rgb(190, 70, 255) -- もとの 色。テーマで 銀・金・紅に かわる
local function r1(): number
	return rnd() * 2 - 1
end

local Evo = {}

local function rootPos(m: Model?, b: Vector3): Vector3
	local r = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
	return r and r.Position or b
end
local function sets(name: string): Instance?
	local all = Shared:FindFirstChild("EvoSets")
	return all and all:FindFirstChild(name)
end
local function clean(t: MeshPart): MeshPart
	local p = t:Clone()
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	return p
end

------------------------------------------------------------ 巨大な 分身（コスチュームの 形を 大きく すかして 出す）
-- c … こしの いち、s … 何ばい、f … むき、life … のこる 時間、arms(u) … 右うで・左うでの かくど（0〜1 の すすみ）
local function spirit(set: string, c: Vector3, s: number, f: number, life: number, col: Color3, arms: (number) -> (number, number), withScythe: boolean?)
	local folder = sets(set)
	if not folder then
		return
	end
	local list: { { p: BasePart, rel: CFrame, side: number, a: number } } = {}
	local function add(t: MeshPart, rel: CFrame, side: number)
		local p = clean(t)
		local shine = t.Material == NEON
		p.TextureID = ""
		p.Material = NEON
		p.Color = shine and t.Color or Theme.col(col)
		p.Size = t.Size * s
		p.Transparency = 1
		p.Parent = H.folder()
		table.insert(list, { p = p, rel = rel, side = side, a = shine and 0 or 0.3 })
	end
	for _, t in folder:GetChildren() do
		local key = t:GetAttribute("Part")
		if t:IsA("MeshPart") and typeof(key) == "string" then
			local left = string.sub(key, 1, 4) == "Left"
			local bare = string.gsub(string.gsub(key, "^Left", ""), "^Right", "")
			local ctr = Mutation.CENTER[bare]
			if ctr and not string.find(bare, "Leg") and bare ~= "Foot" then
				local at = V(left and -ctr.X or ctr.X, ctr.Y, ctr.Z) + (t:GetAttribute("Off") :: Vector3)
				local arm = string.find(bare, "Arm") or bare == "Hand"
				add(t, CN(at), arm and (left and -1 or 1) or 0)
			end
		end
	end
	if withScythe then
		local sc = sets("evofx")
		for _, t in sc and sc:GetChildren() or {} do
			if t:IsA("MeshPart") then
				-- 右手で もつ（刃は 前へ）
				add(t, CN(1.5, -0.9, 0) * A(math.rad(-38), 0, 0) * CFrame.fromMatrix(Vector3.zero, V(0, 1, 0), V(0, 0, -1), V(-1, 0, 0)) * CN((t:GetAttribute("Off") :: Vector3) * 1.35 + V(0, 0.8, 0)), 1)
				list[#list].p.Size = t.Size * 1.35 * s
			end
		end
	end
	local base = CN(c) * A(0, math.rad(-90 * f), 0)
	local t0 = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.Heartbeat:Connect(Theme.bind(function()
		local u = (os.clock() - t0) / life
		if u >= 1 then
			conn:Disconnect()
			for _, q in list do
				q.p:Destroy()
			end
			return
		end
		local ra, la = arms(u)
		local vis = math.clamp(u / 0.12, 0, 1) * math.clamp((1 - u) / 0.3, 0, 1)
		local lean = base * A(math.rad(-10 - 12 * u), 0, 0)
		for _, q in list do
			local rel = q.rel
			if q.side ~= 0 then
				local piv = CN(q.side, 0.79, 0)
				rel = piv * A(math.rad(q.side > 0 and ra or la), 0, 0) * piv:Inverse() * rel
			end
			q.p.CFrame = lean * CN(rel.Position * s) * rel.Rotation
			q.p.Transparency = 1 - (1 - q.a) * vis
		end
	end))
end

------------------------------------------------------------ ビースト：白銀の 獣王
-- 空中に しばらく のこる 3本の ツメあと
local function marks(c: Vector3, len: number, deg: number, hold: number)
	local rot = A(0, 0, math.rad(deg))
	for i = -1, 1 do
		local l = len * (i == 0 and 1 or 0.74)
		local at = CN(c) * rot * CN(i * 0.25, i * len * 0.2, 0.2)
		for k, L in { { 0.3, VIOLET, 0.25 }, { 0.11, WHITE, 0 } } do
			-- まん中が ふとく、はしが 細い
			for _, sg in { { 0, 0.5, 1 }, { 0.34, 0.24, 0.6 }, { -0.34, 0.24, 0.6 } } do
				local p = H.part(V(l * (sg[2] :: number), (L[1] :: number) * (sg[3] :: number) * len / 5, 0.08), at * CN(l * (sg[1] :: number), 0, k * 0.06), L[2] :: Color3)
				p.Transparency = L[3] :: number
				task.delay(hold + math.abs(i) * 0.05, H.fade, p, 0.3, { Size = V(p.Size.X * 1.1, 0.02, 0.08) })
			end
		end
	end
end

------------------------------------------------------------ フレイム：蒼炎の 魔人
local function blueSparks(c: Vector3, n: number, r: number)
	for _ = 1, n do
		local s = 0.12 + rnd() * 0.2
		local p = H.part(V(s, s, s), CN(c + V(r1() * r, r1() * r * 0.7, r1())), rnd() < 0.35 and WHITE or K.FIRE[2 + rnd(2)], BALL)
		H.fade(p, 0.5 + rnd() * 0.5, { CFrame = p.CFrame + V(r1() * 2, 2 + rnd() * 3.5, 0), Size = V(0.03, 0.03, 0.03) }, Enum.EasingStyle.Sine)
	end
end
-- 通った ところに 青い 火が ゆらゆら のこる
local function afterfire(c: Vector3, n: number, w: number)
	for i = 1, n do
		task.delay(i * 0.05, function()
			K.tongue(c + V(r1() * w, r1() * w * 0.4, -0.3), V(r1() * 0.3, 1.6 + rnd(), 0), 1.1, K.FIRE[2 + i % 3], 0.4, 0, V(0, 0.6, 0))
		end)
	end
end
local function sun(from: Vector3, to: Vector3, d: number, t: number)
	for i, L in { { 1.5, K.FIRE[4], 0.72 }, { 1.2, K.FIRE[3], 0.45 }, { 1, K.FIRE[2], 0 } } do
		local sz = d * (L[1] :: number)
		local p = H.part(V(sz, sz, sz), CN(from + V(0, 0, i * 0.2)), L[2] :: Color3, BALL)
		p.Transparency = L[3] :: number
		TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CN(to) }):Play()
		task.delay(t, H.fade, p, 0.3, { Size = V(sz, sz, sz) * 1.7 })
	end
end

------------------------------------------------------------ シャドウ：深紅の 死神（大鎌）
-- 手の なかの むき：うでを 前に のばすと 柄が 上、刃が 前
local GRIP = A(math.rad(-38), 0, 0) * CFrame.fromMatrix(Vector3.zero, V(0, 1, 0), V(0, 0, -1), V(-1, 0, 0))
type Held = { parts: { BasePart }, back: { BasePart }, till: number }
local held: { [Model]: Held } = setmetatable({}, { __mode = "k" }) :: any
local function release(m: Model)
	local h = held[m]
	if not h then
		return
	end
	held[m] = nil :: any
	for _, p in h.parts do
		p:Destroy()
	end
	for _, p in h.back do
		p.LocalTransparencyModifier = 0
	end
end
-- せなかから ぬいて 手に もつ（dur 秒 たったら せなかへ もどす。つづけて ふれば のびる）
local function grab(m: Model?, dur: number)
	local mut = m and m:FindFirstChild("Mutation")
	local hand = m and (m:FindFirstChild("RightHand") or m:FindFirstChild("Right Arm")) :: BasePart?
	local set = sets("evofx")
	if not m or not mut or not hand or not set then
		return
	end
	local till = os.clock() + dur
	local h = held[m]
	if h and (not h.parts[1] or not h.parts[1].Parent) then
		release(m)
		h = nil :: any
	end
	if h then
		h.till = math.max(h.till, till)
	else
		local new: Held = { parts = {}, back = {}, till = till }
		local k = 1.2
		for _, b in mut:GetChildren() do
			if b.Name == "HA_Scythe" and b:IsA("BasePart") then
				k = b:GetAttribute("K") :: number or k
				b.LocalTransparencyModifier = 1
				table.insert(new.back, b)
			end
		end
		for _, t in set:GetChildren() do
			if t:IsA("MeshPart") then
				local p = clean(t)
				local off = t:GetAttribute("Off") :: Vector3
				p.Name = "HA_Held"
				p.Massless = true
				p.Size = t.Size * k
				p.CFrame = hand.CFrame * GRIP * CN((off + V(0, 0.55, 0)) * k)
				p.Anchored = false
				p.Parent = mut
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = hand, p
				w.Parent = p
				table.insert(new.parts, p)
			end
		end
		held[m] = new
		h = new
	end
	local function check()
		local now = held[m :: Model]
		if now ~= h then
			return
		end
		local left = h.till - os.clock()
		if left > 0.02 then
			task.delay(left, check)
		else
			release(m :: Model)
		end
	end
	task.delay(dur, check)
end
Evo.grab = grab
Evo.release = release

-- なげた 鎌が まわりながら とんで もどる
local function throw(m: Model?, b: Vector3, f: number, dur: number, dist: number)
	local set = sets("evofx")
	if not m or not set then
		return
	end
	grab(m, dur + 0.5)
	local h = held[m]
	for _, p in h and h.parts or {} do
		p.LocalTransparencyModifier = 1
	end
	local ps = {}
	for _, t in set:GetChildren() do
		if t:IsA("MeshPart") then
			local p = clean(t)
			p.Size = t.Size * 1.5
			p.Parent = H.folder()
			table.insert(ps, { p = p, off = CN(((t:GetAttribute("Off") :: Vector3) + V(0.5, -0.4, 0)) * 1.5) })
		end
	end
	local t0, nextCut = os.clock(), 0
	local conn: RBXScriptConnection
	conn = RunService.Heartbeat:Connect(Theme.bind(function()
		local u = (os.clock() - t0) / dur
		if u >= 1 then
			conn:Disconnect()
			for _, q in ps do
				q.p:Destroy()
			end
			for _, p in h and h.parts or {} do
				p.LocalTransparencyModifier = 0
			end
			return
		end
		local at = rootPos(m, b) + V(f * (1.2 + math.sin(u * math.pi) * dist), 0.5, 0.9)
		local spin = -f * u * math.pi * 7
		for _, q in ps do
			q.p.CFrame = CN(at) * A(0, f > 0 and math.pi or 0, 0) * A(0, 0, spin * -f) * q.off
		end
		if u >= nextCut then
			nextCut = u + 0.14
			H.crescent(at, 2.7, 2.7, math.deg(spin), 0, -150 * f, 0.5, PURPLE, 0.03, 0.26, rgb(24, 6, 40))
		end
	end))
end

-- 刃の 通り道：大きな 三日月（鎌らしく 外がわが あつい）
local function reap(c: Vector3, r: number, a0: number, a1: number, f: number, w: number)
	if f < 0 then
		a0, a1 = 180 - a0, 180 - a1
	end
	H.crescent(c, r, r * 0.92, 0, a0, a1, w, PURPLE, 0.05, 0.36, rgb(24, 6, 40))
	task.delay(0.02, H.crescent, c + V(0, 0, 0.15), r * 1.06, r * 0.98, 0, a0, a1, w * 0.2, rgb(255, 60, 140), 0.05, 0.42, WHITE)
end
local REAP: { [string]: { number } } = { -- 大きさ, はじめ, おわり, ふとさ
	attack = { 3.6, 140, -45, 1.1 }, attack2 = { 3.7, -75, 110, 1.1 }, attack3 = { 4.2, 170, -80, 1.4 }, side = { 4.3, 200, -20, 1.3 }, up = { 4.2, -60, 150, 1.4 },
	special = { 4.4, 170, -30, 1.4 }, charge = { 5, 170, -40, 1.7 }, special3 = { 5, 165, -75, 1.9 }, recover = { 3.6, 0, 340, 1 },
}

------------------------------------------------------------ 入口（FXController から。もう テーマの 中）
function Evo.swing(m: Model?, job: string, key: string, mv: any, f: number, b: Vector3)
	local hit = mv.Hit or { X = 2, Y = 0.5, R = 2 }
	local total = mv.Startup + mv.Active + mv.Recovery
	local function center(): Vector3
		return rootPos(m, b) + V(hit.X * f, hit.Y, 0.9)
	end
	if job == "shadow" then
		grab(m, total + (key == "ult" and 0.6 or 0.4))
		local w = REAP[key]
		if key == "special2" then
			task.delay(mv.Startup, throw, m, b, f, mv.Active + mv.Recovery * 0.75, 5)
		elseif w then
			task.delay(mv.Startup, function()
				reap(rootPos(m, b) + V(f * 0.8, 0.5, 0.5), w[1], w[2], w[3], f, w[4])
			end)
		end
	elseif key ~= "ult" and not mv.Dive then
		task.delay(mv.Startup + mv.Active * 0.5, function()
			local c = center()
			if job == "beast" then
				marks(c, 2.2 + hit.R * (mv.Heavy and 1.3 or 0.95), (key == "attack2" and -48 or key == "up" and 80 or 48) * f, mv.Heavy and 0.55 or 0.34)
			elseif job == "flame" then
				blueSparks(c, mv.Heavy and 22 or 11, hit.R)
				afterfire(c - V(0, 0.6, 0), mv.Heavy and 8 or 4, hit.R * 0.8)
			end
		end)
	end
end

-- 巨大な 分身の 色（月や 太陽の まえで シルエットに なる こい色。テーマで かわる まえの 色）
local SHADE: { [string]: Color3 } = { beast = rgb(30, 80, 190), flame = rgb(120, 24, 6), shadow = rgb(60, 14, 96) }
-- 奥義の はじまり：うしろに 巨大な すがたが うかぶ
function Evo.pre(m: Model?, job: string, b: Vector3, f: number, t: number)
	local set, col = job .. "2", SHADE[job]
	if not col then
		return
	end
	spirit(set, b + V(-f * 1, 3.6, -5), 2.5, f, t + 1.0, col, function(u)
		local e = math.min(1, u * 2.4)
		return -20 + 190 * e, -20 + (job == "beast" and 190 or 60) * e
	end, job == "shadow")
end
function Evo.fin(m: Model?, job: string, b0: Vector3, f: number)
	local b = rootPos(m, b0)
	local g = K.ground(m, b)
	local function chop(u: number): number
		local e = math.clamp((u - 0.08) / 0.26, 0, 1)
		return 195 - 165 * (1 - (1 - e) ^ 3)
	end
	if job == "beast" then
		spirit("beast2", b + V(-f * 2, 3.2, -3.5), 2.8, f, 0.95, SHADE.beast, function(u)
			return chop(u), chop(u - 0.1)
		end)
		task.delay(0.2, marks, b + V(f * 5, 2.5, 0.8), 15, 56 * f, 0.6)
	elseif job == "flame" then
		sun(g + V(-f * 15, 32, 0.2), g + V(f, 4, 0), 10, 0.17)
		task.delay(0.18, function()
			for i = 1, 4 do
				task.delay(i * 0.09, blueSparks, g + V(0, 4, 0), 22, 11)
			end
			afterfire(g + V(0, 0.6, 0), 16, 13)
		end)
	elseif job == "shadow" then
		spirit("shadow2", b + V(-f * 2, 3.2, -3.5), 2.8, f, 1.0, SHADE.shadow, function(u)
			return chop(u), 40
		end, true)
		task.delay(0.16, reap, b + V(f * 1, 4, 0.6), 15, 160, -60, f, 4)
		-- 四方から 紅い 影が いっせいに 斬る
		for i = 0, 6 do
			task.delay(0.1 + i * 0.045, function()
				MoveFX.afterimage(m, PURPLE, V((i % 2 == 0 and 1 or -1) * (3 + i), rnd() * 3, -0.6), 0.45, 0.35)
			end)
		end
	end
end

return Evo
