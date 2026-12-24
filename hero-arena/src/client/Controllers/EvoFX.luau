--!strict
-- 進化アバターだけの 追加エフェクト（見た目だけ。当たりは ノーマルと おなじ）
--  マグネット … 重力波と 黒い 球／プラント … 光る トゲ・巨大な 光る木／ロック … 溶岩・マグマの 柱／アイス … オーロラ・画面を こおらせて わる
--  ボルト … 紫の 雷・雷の竜／スライム … 金の つぶ・王冠の キングスライム／ウインド … 黒い 嵐・大竜巻から 竜／ギャラクシー … 星が 生まれて 爆発
--  ビースト … 空中に のこる ツメあと・巨大な 銀の 狼／フレイム … 青い 火の粉・青い 太陽／シャドウ … 大鎌を 手に とって ふる・巨大な 死神
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Mutation: any = require(Shared:WaitForChild("Mutation"))
local Theme = require(script.Parent:WaitForChild("FxTheme"))
local task = Theme.task
local os, TweenInfo = Theme.os, Theme.TweenInfo -- スローに あわせる
local MoveFX: any = require(script.Parent:WaitForChild("MoveFX"))
local _ = require(script.Parent:WaitForChild("RichFX"))
local Heroine: any = require(script.Parent:WaitForChild("HeroineFX"))
local H, K = MoveFX._h, MoveFX._r
local V, CN, A = Vector3.new, CFrame.new, CFrame.Angles
local WHITE, NEON = Color3.new(1, 1, 1), Enum.Material.Neon
local BALL = Enum.PartType.Ball
local rgb, rnd = Color3.fromRGB, math.random
local CYAN, VIOLET, PURPLE = rgb(90, 235, 255), rgb(150, 60, 255), rgb(190, 70, 255)
local RED, BLUE, GREEN, YELLOW = rgb(255, 60, 80), rgb(70, 140, 255), rgb(120, 235, 110), rgb(255, 230, 60) -- もとの 色。テーマで 銀・金・紅に かわる
local function r1(): number
	return rnd() * 2 - 1
end

local Evo = {}

local function rootPos(m: Model?, b: Vector3): Vector3
	local r = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
	return r and r.Position + Theme.back() or b
end
local function sets(name: string): Instance?
	local all = Shared:FindFirstChild("EvoSets")
	return all and all:FindFirstChild(name) or Mutation.passSet(name) -- PassSets＝シーズンの 限定アバター
end
local function clean(t: MeshPart): MeshPart
	local p = t:Clone()
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	return p
end

------------------------------------------------------------ 巨大な 分身（コスチュームの 形を 大きく すかして 出す）
-- c … こしの いち、s … 何ばい、f … むき、life … のこる 時間、arms(u) … 右うで・左うでの かくど（0〜1 の すすみ）
local function spirit(set: string, c: Vector3, s: number, f: number, life: number, col: Color3, arms: (number) -> (number, number), weapon: string?)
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
	if weapon then
		local sc = sets(weapon)
		local scythe = weapon == "evofx"
		local wk, wy = scythe and 1.35 or 1.5, scythe and 0.8 or 0.68
		for _, t in sc and sc:GetChildren() or {} do
			if t:IsA("MeshPart") and string.sub(t.Name, 1, 4) ~= "Moon" then
				-- 右手で もつ（刃は 前へ）
				add(t, CN(1.5, -0.9, 0) * A(math.rad(-38), 0, 0) * CFrame.fromMatrix(Vector3.zero, V(0, 1, 0), V(0, 0, -1), V(-1, 0, 0)) * CN((t:GetAttribute("Off") :: Vector3) * wk + V(0, wy, 0)), 1)
				list[#list].p.Size = t.Size * wk * s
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
	local skin = mut and mut:GetAttribute("Skin")
	local set = sets(skin and skin .. "fx" or "evofx")
	if not m or not mut or not hand or not set then
		return
	end
	local till = Theme.real() + dur * Theme.scale() -- スローの ちがう わざが つづいても ずれない 本当の 時こく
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
			if t:IsA("MeshPart") and string.sub(t.Name, 1, 4) ~= "Moon" then
				local p = clean(t)
				local off = t:GetAttribute("Off") :: Vector3
				p.Name = "HA_Held"
				p.Massless = true
				p.Size = t.Size * k
				p.CFrame = hand.CFrame * GRIP * CN((off + V(0, skin and 0.45 or 0.55, 0)) * k)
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
		local left = h.till - Theme.real()
		if left > 0.02 then
			task.delay(left / Theme.scale(), check)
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
------------------------------------------------------------ 竜（ボルト＝雷の竜、ウインド＝嵐の竜）
-- path(u) に そって とぶ 長い 竜。頭は 天空竜の かぶとの 形、体は 玉を つなげる
local function dragon(path: (number) -> Vector3, dur: number, s: number, col: Color3, fin_: Color3, spark: boolean?)
	local folder = sets("wind2")
	local head: { { p: BasePart, off: CFrame } } = {}
	for _, t in folder and folder:GetChildren() or {} do
		if t:IsA("MeshPart") and t:GetAttribute("Part") == "Head" then
			local p = clean(t)
			local shine = t.Material == NEON
			p.TextureID = ""
			p.Material = NEON
			p.Color = if shine then WHITE else Theme.col(col)
			p.Size = t.Size * s
			p.CFrame = CN(path(0))
			p.Parent = H.folder()
			table.insert(head, { p = p, off = CN((t:GetAttribute("Off") :: Vector3) * s) })
		end
	end
	local N = 26
	local body = {}
	for i = 1, N do
		local d = s * (0.95 * math.sin(math.pi * math.clamp(0.22 + 0.78 * (1 - i / N), 0, 1)) ^ 0.7 + 0.12)
		local p = H.part(V(d, d, d * 1.5), CN(path(0)), if i % 2 == 0 then col else fin_, BALL)
		p.Transparency = 0.08
		local w: BasePart? = nil
		if i % 2 == 1 and i < N - 3 then
			w = H.part(V(d * 0.12, d * 0.7, d * 0.34), CN(path(0)), fin_)
		end
		body[i] = { p = p, fin = w, d = d }
	end
	local t0, nextZ = os.clock(), 0
	local conn: RBXScriptConnection
	conn = RunService.Heartbeat:Connect(Theme.bind(function()
		local u = (os.clock() - t0) / dur
		if u >= 1 then
			conn:Disconnect()
			for _, q in head do
				H.fade(q.p, 0.25, {})
			end
			for _, q in body do
				H.fade(q.p, 0.25, { Size = q.p.Size * 0.4 })
				if q.fin then
					H.fade(q.fin, 0.2, {})
				end
			end
			return
		end
		local function at(v: number): CFrame
			local a, b = path(math.max(v, 0)), path(math.max(v, 0) + 0.02)
			local dirn = b - a
			if dirn.Magnitude < 0.01 then
				dirn = V(1, 0, 0)
			end
			return CFrame.lookAt(a, a + dirn, if math.abs(dirn.Unit.Y) > 0.98 then V(1, 0, 0) else V(0, 1, 0))
		end
		local hc = at(u)
		for _, q in head do
			q.p.CFrame = hc * q.off
		end
		for i, q in body do
			local c = at(u - i * 0.017 - 0.012)
			q.p.CFrame = c
			if q.fin then
				q.fin.CFrame = c * CN(0, q.d * 0.7, 0) * A(math.rad(-30), 0, 0)
			end
		end
		if spark and u >= nextZ then
			nextZ = u + 0.07
			local a = body[rnd(N)].p.Position
			K.zbolt(a, a + V(r1() * 5, r1() * 5, 0.5), YELLOW, 4, 1.2, 0.16, 0.5)
		end
	end))
end

------------------------------------------------------------ 8タイプの 追加エフェクト
-- かがやく つぶが ふわっと のぼる
local function motes(c: Vector3, n: number, r: number, col: Color3, up: number, size: number)
	for _ = 1, n do
		local s = size * (0.5 + rnd() * 0.9)
		local p = H.part(V(s, s, s), CN(c + V(r1() * r, r1() * r * 0.7, r1())), rnd() < 0.3 and WHITE or col, BALL)
		H.fade(p, 0.55 + rnd() * 0.5, { CFrame = p.CFrame + V(r1() * r * 0.6, up * (0.5 + rnd()), 0), Size = V(0.04, 0.04, 0.04) }, Enum.EasingStyle.Sine)
	end
end
-- 重力波：外から 中へ すいこまれる 輪と 黒い 球
local function gravity(c: Vector3, r: number, t: number)
	local d = r * 0.7
	local p = H.part(V(d, d, d), CN(c + V(0, 0, 0.4)), rgb(6, 2, 12), BALL, Enum.Material.SmoothPlastic)
	task.delay(t, H.fade, p, 0.18, { Size = V(0.1, 0.1, 0.1) })
	for i = 0, 2 do
		task.delay(i * t * 0.28, K.oval, c, r * (1.9 - i * 0.2), r * (0.7 + i * 0.45), r * 0.3, r * 0.2, i == 1 and BLUE or RED, t * 0.8, 0.22, i * 34 - 30)
	end
	K.scrap(c, math.floor(5 + r * 2), r * 1.7, true, t)
end
-- 四方に つき出す 光る トゲ
local function thorns(c: Vector3, n: number, len: number, hold: number)
	for i = 1, n do
		local a = i / n * 360 + r1() * 14
		K.spike(c + V(math.cos(math.rad(a)), math.sin(math.rad(a)), 0) * len * 0.2, a, len * (0.7 + rnd() * 0.5), len * 0.13, WHITE, NEON, 0.05, hold, i * 0.008)
	end
	motes(c, n, len * 0.7, GREEN, 1.6, 0.26)
end
local function lava(c: Vector3, n: number, r: number)
	K.toss(c, n, 0.55, rgb(255, 200, 90), NEON, r * 4, r * 4, 0.6, BALL)
	K.toss(c, math.floor(n * 0.6), 0.6, rgb(60, 50, 44), Enum.Material.Slate, r * 4, r * 3.4, 0.7)
	for i = 1, 4 do
		K.tongue(c + V(r1() * r, -0.3, -0.2), V(r1(), 3 + rnd() * 2, 0), 1.3, K.FIRE[2 + i % 3], 0.3, 0, V(0, 1, 0))
	end
end
-- オーロラの カーテン（ゆらゆら ゆれる 光の おび）
local AURORA = { rgb(70, 230, 150), rgb(110, 240, 190), rgb(90, 190, 255), rgb(60, 220, 160) }
local function aurora(c: Vector3, w: number, h: number, hold: number, rows: number)
	for k = 1, rows do
		local n = 24
		for i = 0, n do
			local x = (i / n - 0.5) * w
			local y = math.sin(i * 0.34 + k * 1.9) * h * 0.2 + k * h * 0.24
			local hh = h * (0.6 + 0.16 * math.sin(i * 0.5 + k * 2) + 0.07 * (i % 2))
			local p = H.part(V(w / n * 0.8, hh, 0.1), CN(c + V(x, y, -k * 0.7)), AURORA[k % 4 + 1]:Lerp(AURORA[(k + 1) % 4 + 1], i / n))
			p.Transparency = 1
			TweenService:Create(p, TweenInfo.new(0.3 + i * 0.012), { Transparency = 0.74 }):Play()
			TweenService:Create(p, TweenInfo.new(hold, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { CFrame = p.CFrame + V(math.sin(i * 0.7) * 1.4, math.cos(i * 0.6 + k) * h * 0.16, 0) }):Play()
			task.delay(hold, H.fade, p, 0.4, {})
		end
	end
end
-- 画面 いっぱいの 氷。hold 秒 たったら いっせいに われて とびちる
local function freeze(c: Vector3, hold: number)
	local sx, sy, W_, H_ = 8, 5, 5.4, 5
	for i = 0, sx - 1 do
		for j = 0, sy - 1 do
			local at = c + V((i - (sx - 1) / 2) * W_, (j - (sy - 1) / 2) * H_, r1() * 0.12)
			local p = H.part(V(W_ * 1.06, H_ * 1.06, 0.18), CN(at) * A(r1() * 0.06, r1() * 0.06, 0), if (i + j) % 2 == 0 then rgb(130, 220, 255) else rgb(205, 244, 255), nil, Enum.Material.Glass)
			p.Transparency = 1
			local far = math.abs(i - (sx - 1) / 2) + math.abs(j - (sy - 1) / 2)
			task.delay(0.02 * (6 - far), function()
				if p.Parent then
					TweenService:Create(p, TweenInfo.new(0.1), { Transparency = 0.58 }):Play()
				end
			end)
			task.delay(hold + rnd() * 0.04, function()
				local d = at - c
				H.fade(p, 0.5, { CFrame = CN(at + V(d.X * 0.7 + r1() * 3, d.Y * 0.6 - 5 - rnd() * 5, 2 + rnd() * 4)) * A(r1() * 4, r1() * 4, r1() * 4), Size = V(W_ * 0.4, H_ * 0.45, 0.15) })
			end)
		end
	end
	-- ひび
	task.delay(hold * 0.62, function()
		for i = 1, 7 do
			local a = math.rad(i * 51 + r1() * 12)
			K.zbolt(c + V(0, 0, 0.3), c + V(math.cos(a) * 20, math.sin(a) * 13, 0.3), WHITE, 6, 1.6, hold * 0.4, 0.3)
		end
	end)
end
-- 巨大な 光る木：みきが のびて、葉が ひらく
local function tree(g: Vector3, s: number, hold: number)
	local function branch(a: Vector3, b: Vector3, w: number, dl: number)
		local len = (b - a).Magnitude
		local cf = CFrame.lookAt((a + b) / 2, b, V(0, 0, 1))
		local p = H.part(V(w, w * 0.8, 0.1), CFrame.lookAt(a, b, V(0, 0, 1)), rgb(230, 190, 130), nil, Enum.Material.SmoothPlastic)
		p.Transparency = 1
		task.delay(dl, function()
			p.Transparency = 0
			TweenService:Create(p, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Size = V(w, w * 0.8, len * 1.08), CFrame = cf }):Play()
			task.delay(hold, H.fade, p, 0.4, {})
		end)
	end
	local top = g + V(0, 9 * s, 0)
	branch(g - V(0, 1, 0), g + V(0.4, 5 * s, 0), 2.3 * s, 0)
	branch(g + V(0.4, 4.6 * s, 0), top, 1.6 * s, 0.08)
	for i, L in { { -6, 3, 0 }, { 6, 3.4, 0 }, { -3.4, 6, 0 }, { 3.6, 6.4, 0 }, { 0, 7.4, 0 }, { -8.4, 0.4, -2 }, { 8.6, 0.8, -2 }, { -2.6, 2.6, 0 }, { 2.8, 2.9, 0 }, { 0.2, 4.4, 0 } } do
		local tip = top + V(L[1] * s, L[2] * s, 0)
		branch(g + V(0, (6.4 + L[3]) * s, 0), tip, 0.7 * s, 0.13)
		task.delay(0.18 + i * 0.015, function()
			for k = 0, 2 do
				local d = (5.6 - k * 1.3) * s
				local p = H.part(V(d, d * 0.8, d * 0.5) * 0.2, CN(tip + V(r1() * 0.8, k * 0.7 * s, k * 0.8 - 1)), ({ rgb(40, 130, 50), rgb(90, 210, 80), rgb(190, 255, 150) })[k + 1], BALL)
				p.Transparency = 0.12 + k * 0.1
				TweenService:Create(p, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Size = V(d, d * 0.8, d * 0.5) }):Play()
				task.delay(hold - 0.1, H.fade, p, 0.5, { Size = V(d, d * 0.8, d * 0.5) * 1.15 })
			end
		end)
	end
	for i = 0, 5 do
		task.delay(0.2 + i * hold / 6, motes, top + V(0, 2 * s, 1), 14, 9 * s, GREEN, -5, 0.45)
	end
end
-- 金の 王冠（ひらたい 形。キングスライムと いっしょに うごかす）
local function royalCrown(c: Vector3, w: number): { BasePart }
	local o = {}
	local gold, deep = rgb(255, 215, 90), rgb(214, 150, 40)
	table.insert(o, H.part(V(w, w * 0.2, w * 0.2), CN(c), gold, nil, Enum.Material.SmoothPlastic))
	for i = -2, 2 do
		local h = w * (i % 2 == 0 and 0.34 or 0.24)
		local at = c + V(i * w * 0.22, w * 0.1, 0)
		table.insert(o, H.part(V(w * 0.17, w * 0.17, w * 0.14), CN(at) * A(0, 0, math.rad(45)), gold, nil, Enum.Material.SmoothPlastic))
		table.insert(o, H.part(V(w * 0.07, h, w * 0.1), CN(at + V(0, h * 0.5, 0)), gold, nil, Enum.Material.SmoothPlastic))
		table.insert(o, H.part(V(w * 0.12, w * 0.12, w * 0.12), CN(at + V(0, h, 0)), rgb(255, 245, 200), BALL))
		table.insert(o, H.part(V(w * 0.09, w * 0.09, w * 0.1), CN(c + V(i * w * 0.2, 0, w * 0.08)), i == 0 and rgb(110, 230, 60) or deep, BALL))
	end
	return o
end
-- 黒い 雷雲
local function stormClouds(c: Vector3, w: number, hold: number)
	for i = -4, 4 do
		local d = w * (0.2 + rnd() * 0.09)
		local p = H.part(V(d, d * 0.6, 3) * 0.3, CN(c + V(i * w / 8, r1() * 1.2, i % 2)), i % 2 == 0 and rgb(22, 24, 40) or rgb(44, 48, 72), BALL, Enum.Material.SmoothPlastic)
		p.Transparency = 0.05
		TweenService:Create(p, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Size = V(d, d * 0.6, 3) }):Play()
		task.delay(hold, H.fade, p, 0.5, {})
	end
end
-- 星が 生まれて（小さな 光が あつまる）→ 大ばくはつ
local function supernova(o: Vector3, s: number, born: number)
	for i = 1, 26 do
		local a = rnd() * math.pi * 2
		local r = s * (0.7 + rnd() * 0.6)
		local p = H.part(V(0.35, 0.35, 0.35), CN(o + V(math.cos(a) * r, math.sin(a) * r, 0)), i % 3 == 0 and WHITE or YELLOW, BALL)
		TweenService:Create(p, TweenInfo.new(born * (0.6 + rnd() * 0.4), Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CN(o) }):Play()
		task.delay(born, H.fade, p, 0.05, {})
	end
	for i, L in { { 1.5, YELLOW, 0.6 }, { 1, WHITE, 0 } } do
		local d = s * 0.42 * (L[1] :: number)
		local p = H.part(V(0.4, 0.4, 0.4), CN(o + V(0, 0, i * 0.3)), L[2] :: Color3, BALL)
		p.Transparency = L[3] :: number
		TweenService:Create(p, TweenInfo.new(born, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Size = V(d, d, d) }):Play()
		task.delay(born, H.fade, p, 0.4, { Size = V(d, d, d) * 3.4 })
	end
	task.delay(born, function()
		K.star(o + V(0, 0, 1.2), s * 1.05, YELLOW, 0.55, 0.3)
		for i = 0, 2 do
			task.delay(i * 0.06, K.oval, o, 2, 0.7, s * (2.3 - i * 0.4), s * (0.62 - i * 0.12), i == 1 and WHITE or YELLOW, 0.6, 0.6, 14 + i * 4)
		end
		motes(o, 44, s * 1.4, YELLOW, 4, 0.55)
	end)
end

------------------------------------------------------------ 月影の忍（シーズンの 限定アバター）
local CUT = V(0.62, 0.785, 0).Unit -- 月の きれめの むき
type Moon = { a: BasePart?, b: BasePart?, glow: BasePart, at: Vector3, r: number, offA: Vector3, offB: Vector3 }
-- 満月が ふわっと のぼる（r … 半径）
local function moonUp(skin: string, at: Vector3, r: number, t: number): Moon
	local set = sets(skin .. "fx")
	local o: any = { at = at, r = r, offA = Vector3.zero, offB = Vector3.zero }
	local glow = H.part(V(0.2, r, r), CN(at - V(0, 0, r * 0.4)) * A(0, math.rad(90), 0), rgb(170, 90, 255), Enum.PartType.Cylinder)
	glow.Transparency = 0.72
	TweenService:Create(glow, TweenInfo.new(t, Enum.EasingStyle.Back), { Size = V(0.2, r * 2.45, r * 2.45) }):Play()
	o.glow = glow
	for k, n in { a = "MoonA", b = "MoonB" } do
		local m = set and set:FindFirstChild(n)
		if m and m:IsA("MeshPart") then
			local p = clean(m)
			local off = m:GetAttribute("Off") :: Vector3
			p.Size = m.Size * r * 0.4
			p.CFrame = CN(at - V(0, r * 0.5, 0) + off * r * 0.4)
			p.Parent = H.folder()
			TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = m.Size * r, CFrame = CN(at + off * r) }):Play()
			o[k] = p
			o[k == "a" and "offA" or "offB"] = off
		end
	end
	return o
end
-- ひとすじの 光 → 2つに ずれて おちる
local function moonSplit(o: Moon)
	local r = o.r
	local ang = math.atan2(CUT.Y, CUT.X)
	for i, L in { { 0.34, rgb(190, 70, 255), 0.25 }, { 0.12, WHITE, 0 } } do
		local p = H.part(V(0.5, r * 0.02, 0.2), CN(o.at + V(0, 0, r * 0.4 + i * 0.1) - CUT * r * 1.5) * A(0, 0, ang), L[2] :: Color3)
		p.Transparency = L[3] :: number
		TweenService:Create(p, TweenInfo.new(0.09), { Size = V(r * 3.4, r * 0.3 * (L[1] :: number), 0.2), CFrame = CN(o.at + V(0, 0, r * 0.4 + i * 0.1)) * A(0, 0, ang) }):Play()
		task.delay(0.16, H.fade, p, 0.34, { Size = V(r * 4, 0.03, 0.2) })
	end
	task.delay(0.14, function()
		local out = V(-CUT.Y, CUT.X, 0)
		for i, q in { { o.a, 1, o.offA }, { o.b, -1, o.offB } } do
			local p, sg, off = q[1] :: BasePart?, q[2] :: number, q[3] :: Vector3
			if p then
				local to = o.at + off * r + out * sg * r * 0.24 + CUT * sg * r * 0.2
				TweenService:Create(p, TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { CFrame = CN(to) * A(0, 0, math.rad(7 * sg)) }):Play()
				task.delay(0.55, H.fade, p, 0.4, { CFrame = CN(to - V(0, r * 0.35, 0)) * A(0, 0, math.rad(16 * sg)) }, Enum.EasingStyle.Sine)
			end
			_ = i
		end
		H.fade(o.glow, 0.7, { Size = o.glow.Size * 1.25 })
		-- くだけた 月の かけら
		for i = 1, 18 do
			local d = (i / 18 - 0.5) * 2 * r * 0.95
			local s = r * (0.03 + rnd() * 0.05)
			local at = o.at + CUT * d + V(0, 0, r * 0.35)
			local p = H.part(V(s * 1.7, s, s * 0.6), CN(at) * A(rnd() * 6, rnd() * 6, rnd() * 6), i % 3 == 0 and WHITE or rgb(196, 140, 255))
			H.fade(p, 0.6 + rnd() * 0.4, { CFrame = CN(at + out * (i % 2 == 0 and 1 or -1) * r * (0.3 + rnd() * 0.6) - V(0, r * (0.2 + rnd() * 0.5), 0)) * A(rnd() * 6, rnd() * 6, rnd() * 6), Size = V(0.05, 0.05, 0.05) })
		end
	end)
end
-- KO演出「月断ち」
function Evo.koMoon(spot: Vector3)
	-- だれが つかっても 青白い 月の 色
	Theme.with("moon", function()
		local o = moonUp("moon", spot + V(0, 4, -5), 9, 0.26)
		motes(spot + V(0, 2, 0), 20, 9, rgb(170, 90, 255), 5, 0.4)
		task.delay(0.46, moonSplit, o)
	end)
end
-- とんで いく 三日月の 刃
local function wave(c: Vector3, f: number, r: number, dist: number, t: number, tilt: number)
	local rot = CN(c) * A(0, 0, math.rad(tilt))
	for i = -5, 5 do
		local a = math.rad(i * 14)
		local cf = rot * CN(math.cos(a) * r * f - r * 0.6 * f, math.sin(a) * r, 0) * A(0, 0, a * f)
		local fat = 0.62 * (1 - (math.abs(i) / 5.6) ^ 2)
		local len = r * 0.27
		for _, L in { { 1, PURPLE, 0.3, 0 }, { 0.4, WHITE, 0, 0.12 } } do
			local p = H.part(V(math.max(0.05, fat * (L[1] :: number)), len, 0.14), cf + V(0, 0, L[4] :: number), L[2] :: Color3)
			p.Transparency = L[3] :: number
			TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Linear), { CFrame = p.CFrame + V(f * dist, 0, 0) }):Play()
			task.delay(t * 0.72, H.fade, p, 0.2, { Size = V(0.03, len, 0.14) })
		end
	end
end
local risen: { [Model]: Moon } = setmetatable({}, { __mode = "k" }) :: any

local HITS: { [string]: (Vector3, number, boolean, string, number) -> () } = {
	magnet = function(c, r, heavy)
		gravity(c, r * (heavy and 1.25 or 0.8), heavy and 0.34 or 0.22)
	end,
	plant = function(c, r, heavy)
		thorns(c, heavy and 12 or 7, r * (heavy and 1.7 or 1.1), heavy and 0.4 or 0.24)
	end,
	rock = function(c, r, heavy)
		lava(c, heavy and 16 or 8, r)
	end,
	ice = function(c, r, heavy, _key, f)
		K.crystals(c - V(f * r * 0.5, 0, 0), 90 - 78 * f, 50, heavy and 7 or 4, r * (heavy and 1.9 or 1.2), heavy and 0.9 or 0.6, heavy and 0.36 or 0.22)
		aurora(c + V(0, r * 0.2, -1.6), r * (heavy and 4.4 or 2.8), r * (heavy and 2 or 1.3), 0.4, heavy and 2 or 1)
	end,
	volt = function(c, r, heavy)
		if heavy then
			K.strike(c + V(0, 14, -0.5), c - V(0, 0.6, 0), 1.5)
		end
		for i = 1, heavy and 6 or 3 do
			local a = rnd() * math.pi * 2
			K.zbolt(c, c + V(math.cos(a), math.sin(a), 0) * r * (heavy and 2.2 or 1.4), i % 2 == 0 and YELLOW or WHITE, 5, 0.9, 0.24, heavy and 0.55 or 0.36)
		end
	end,
	slime = function(c, r, heavy)
		K.toss(c, heavy and 16 or 8, 0.36, rgb(255, 215, 90), NEON, r * 4, r * 4, 0.6, BALL)
		H.halo(c, r * 0.5, r * (heavy and 3 or 2), rgb(255, 205, 80), 0.3)
	end,
	wind = function(c, r, heavy)
		for i = 1, heavy and 4 or 2 do
			K.zbolt(c + V(r1() * r, r * 1.5, 0.3), c + V(r1() * r, -r, 0.3), i % 2 == 0 and WHITE or CYAN, 5, 0.8, 0.22, heavy and 0.5 or 0.34)
		end
		if heavy then
			K.tornado(c - V(0, r + 1, 0.5), r * 3.4, 0.6, r * 1.3, 0.4)
		end
		motes(c, heavy and 14 or 7, r, CYAN, 2, 0.24)
	end,
	galaxy = function(c, r, heavy)
		K.star(c + V(0, 0, 0.5), r * (heavy and 2.6 or 1.6), YELLOW, heavy and 0.42 or 0.28, 0.4)
		K.oval(c, r * 0.4, r * 0.14, r * (heavy and 2.6 or 1.7), r * (heavy and 0.8 or 0.5), YELLOW, 0.36, 0.24, 18)
		motes(c, heavy and 16 or 8, r, YELLOW, 1, 0.26)
	end,
}

HITS.chrono = function(c, r, heavy)
	K.dial(c - V(0, 0, 0.8), r * (heavy and 1.7 or 1.15), 0.5, { face = heavy and 0.8 or nil, turn = -360, spin = 60 })
	K.gears(c, heavy and 9 or 4, heavy and 1.2 or 0.8, 12, 13, 0.8)
end

HITS.oni = function(c, r, heavy)
	K.oniTomoe(c - V(0, 0, 0.6), r * (heavy and 1.7 or 1.1), 0.46, { turn = -240, col = rgb(255, 60, 40) })
	K.toss(c, heavy and 14 or 7, 0.3, rgb(255, 122, 36), NEON, r * 3.6, r * 3.4, 0.6, BALL)
	if heavy then
		K.oniBeat(c, r * 1.8)
	end
end

local REAP: { [string]: { number } } = { -- 大きさ, はじめ, おわり, ふとさ
	attack = { 3.6, 140, -45, 1.1 }, attack2 = { 3.7, -75, 110, 1.1 }, attack3 = { 4.2, 170, -80, 1.4 }, side = { 4.3, 200, -20, 1.3 }, up = { 4.2, -60, 150, 1.4 },
	special = { 4.4, 170, -30, 1.4 }, charge = { 5, 170, -40, 1.7 }, special3 = { 5, 165, -75, 1.9 }, recover = { 3.6, 0, 340, 1 },
	upSm = { 4.8, -60, 170, 1.7 },
}

------------------------------------------------------------ 入口（FXController から。もう テーマの 中）
function Evo.swing(m: Model?, job: string, key: string, mv: any, f: number, b: Vector3)
	local hit = mv.Hit or { X = 2, Y = 0.5, R = 2 }
	local total = mv.Startup + mv.Active + mv.Recovery
	local function center(): Vector3
		return rootPos(m, b) + V(hit.X * f, hit.Y, 0.9)
	end
	if job == "shadow" and Theme.moon() then
		-- 刀を ぬいて 斬る。必殺2は 三日月の 刃を とばす
		grab(m, total + (key == "ult" and 0.7 or 0.45))
		local w = REAP[key]
		if key == "special2" then
			for i = 0, 2 do
				task.delay(mv.Startup + i * 0.09, function()
					wave(rootPos(m, b) + V(f * 1.6, 0.5, 0.8), f, 2.4 + i * 0.35, 6.5, 0.3, (i - 1) * 16)
				end)
			end
		end
		if w then
			task.delay(mv.Startup, function()
				local c = rootPos(m, b) + V(f * 0.8, 0.5, 0.5)
				reap(c, w[1] * 1.04, w[2], w[3], f, w[4] * 0.62)
				-- おくれて もう ひとすじ（月の のこり光）
				task.delay(0.07, reap, c + V(0, 0.2, -0.3), w[1] * 0.84, w[2] - 12, w[3] + 12, f, w[4] * 0.34)
				motes(c + V(f * w[1] * 0.5, 0, 0.4), mv.Heavy and 14 or 7, w[1] * 0.6, rgb(200, 120, 255), 2.4, 0.22)
			end)
		end
	elseif job == "shadow" then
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
				marks(c, 2.2 + hit.R * (mv.Heavy and 1.3 or 0.95), (key == "attack2" and -48 or (key == "up" or key == "upSm") and 80 or string.sub(key, 1, 3) == "low" and 12 or 48) * f, mv.Heavy and 0.55 or 0.34)
			elseif job == "flame" then
				blueSparks(c, mv.Heavy and 22 or 11, hit.R)
				afterfire(c - V(0, 0.6, 0), mv.Heavy and 8 or 4, hit.R * 0.8)
			elseif HITS[job] then
				HITS[job](c, hit.R, mv.Heavy == true, key, f)
			end
		end)
	end
end

-- 巨大な 分身の 色（月や 太陽の まえで シルエットに なる こい色。テーマで かわる まえの 色）
for job, fn in Heroine.HITS do
	HITS[job] = fn
end
local SHADE: { [string]: Color3 } = { beast = rgb(30, 80, 190), flame = rgb(120, 24, 6), shadow = rgb(60, 14, 96), magnet = rgb(150, 20, 40), rock = rgb(255, 160, 60), ice = rgb(90, 200, 255), volt = rgb(190, 150, 20), wind = rgb(30, 130, 110), galaxy = rgb(90, 60, 200), chrono = rgb(40, 150, 200), oni = rgb(240, 110, 30), melody = rgb(255, 90, 40), papillon = rgb(120, 220, 230), mirror = rgb(255, 200, 80), glass = rgb(150, 206, 255) }
-- 奥義の はじまり：うしろに 巨大な すがたが うかぶ
function Evo.pre(m: Model?, job: string, b: Vector3, f: number, t: number)
	local skin = Theme.now() or "moon"
	if job == "shadow" and Theme.moon() then
		-- 大きな 満月が のぼり、その まえに 忍の かげ
		local o = moonUp(skin, b + V(f * 2.5, 8.5, -10), 11.5, math.min(0.5, t))
		if m then
			risen[m] = o
		end
		task.delay(t + 1.8, function()
			if m and risen[m] == o then
				risen[m] = nil :: any
				moonSplit(o)
			end
		end)
		motes(b + V(0, 4, 0), 26, 12, rgb(170, 90, 255), 5, 0.4)
		return
	end
	local set, col = (Heroine.HITS[job] and Mutation.passSet(Theme.now() or "") and Theme.now() :: string) or job .. "2", SHADE[skin] or SHADE[job]
	if job == "plant" then
		tree(K.ground(m, b) + V(-f * 1, 0, -6), 1.25, t + 0.9)
	elseif job == "slime" then
		for _, q in royalCrown(K.ground(m, b) + V(0, 15.6, -9.4), 9) do
			task.delay(t + 0.6, H.fade, q, 0.4, {})
		end
	elseif job == "ice" then
		aurora(b + V(0, 5, -7), 46, 13, t + 1, 3)
	elseif job == "wind" or job == "volt" then
		stormClouds(b + V(0, 14.5, -6.5), 44, t + 1)
	end
	if not col then
		return
	end
	spirit(set, b + V(-f * 1, 3.6, -5), 2.5, f, t + 1.0, col, function(u)
		local e = math.min(1, u * 2.4)
		return -20 + 190 * e, -20 + (job == "beast" and 190 or 60) * e
	end, job == "shadow" and "evofx" or nil)
end
function Evo.fin(m: Model?, job: string, b0: Vector3, f: number)
	local b = rootPos(m, b0)
	local g = K.ground(m, b)
	local function chop(u: number): number
		local e = math.clamp((u - 0.08) / 0.26, 0, 1)
		return 195 - 165 * (1 - (1 - e) ^ 3)
	end
	local skin = Theme.now() or "moon"
	if job == "shadow" and Theme.moon() then
		-- 分身が いっせいに 斬り、うしろの 満月ごと まっぷたつ
		for i = 0, 4 do
			task.delay(i * 0.05, function()
				local s = i % 2 == 0 and 1 or -1
				MoveFX.afterimage(m, PURPLE, V(s * (2.5 + i * 0.9), rnd() * 3.4, -0.6), 0.45, 0.3)
				wave(b + V(-s * (3 + rnd() * 3), 1 + r1() * 2.4, 0.9), s, 2.6 + rnd(), 7, 0.24, r1() * 40)
			end)
		end
		task.delay(0.14, reap, b + V(f * 1, 4, 0.6), 15, 160, -60, f, 2.4)
		local o = m and risen[m] or moonUp(skin, b + V(f * 2.5, 8.5, -10), 11.5, 0.1)
		if m then
			risen[m] = nil :: any
		end
		task.delay(0.6, moonSplit, o)
		task.delay(0.72, motes, b + V(0, 3, 1), 40, 14, rgb(200, 120, 255), 3, 0.4)
	elseif job == "beast" then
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
	elseif job == "magnet" then
		-- 巨大な 黒い 球が すいこみ、重力波が ひろがる
		local o = g + V(f, 5, -0.5)
		gravity(o, 9, 0.2)
		spirit("magnet2", b + V(-f * 3, 3.4, -5), 2.8, f, 1.0, SHADE.magnet, function(u)
			return chop(u), chop(u)
		end)
		task.delay(0.22, function()
			for i = 0, 3 do
				task.delay(i * 0.08, K.oval, o, 3, 1.4, 24 - i * 3, 9 - i, i % 2 == 0 and RED or BLUE, 0.6, 0.8, i * 26 - 30)
			end
			K.scrap(o, 26, 17, false, 0.6)
		end)
	elseif job == "plant" then
		tree(g + V(f * 1, 0, -3), 1.7, 0.85)
		task.delay(0.16, thorns, g + V(f, 5, 0), 18, 13, 0.4)
	elseif job == "rock" then
		spirit("rock2", b + V(-f * 3, 3.4, -5), 2.9, f, 1.0, SHADE.rock, function(u)
			return chop(u), chop(u)
		end)
		task.delay(0.18, function()
			for i = -5, 5 do
				task.delay(math.abs(i) * 0.045, function()
					K.firePillar(g + V(i * 3.4, 0, -1.4), 20 - math.abs(i) * 2.2, 2.6)
					lava(g + V(i * 3.4, 1.4, 0), 5, 2)
				end)
			end
		end)
	elseif job == "ice" then
		aurora(b + V(0, 5, -6), 48, 14, 1.0, 3)
		freeze(b + V(0, 3, 6.5), 0.44)
		task.delay(0.46, motes, b + V(0, 3, 3), 40, 16, CYAN, -6, 0.4)
	elseif job == "volt" then
		-- 雷の竜が うねりながら とびこみ、天へ のぼる
		dragon(function(u)
			local x = -26 + 52 * u
			return b + V(f * x, 5 + 7 * math.cos(u * math.pi * 2.1) + (if u > 0.75 then (u - 0.75) * 46 else 0), 1.4)
		end, 0.95, 3.1, rgb(190, 130, 10), rgb(255, 240, 150), true)
		for i = 1, 5 do
			task.delay(0.1 + i * 0.1, K.strike, g + V(f * (-14 + i * 5), 30, -1), g + V(f * (-13 + i * 5), 0, -0.6), 1.7)
		end
	elseif job == "slime" then
		-- おちてくる キングスライムの 王冠
		for _, q in royalCrown(g + V(0, 38.6, -0.4), 8) do
			local to = q.CFrame - V(0, 26.5, 0)
			TweenService:Create(q, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = to }):Play()
			task.delay(0.17, function()
				TweenService:Create(q, TweenInfo.new(0.22, Enum.EasingStyle.Back), { CFrame = to - V(0, 4.8, 0) }):Play()
			end)
			task.delay(0.6, H.fade, q, 0.45, { CFrame = to + V(r1() * 6, 3 + rnd() * 5, 1) })
		end
		task.delay(0.18, function()
			K.toss(g + V(0, 3, 0.5), 40, 0.7, rgb(255, 215, 90), NEON, 22, 15, 1.1, BALL)
			for i = 0, 1 do
				task.delay(i * 0.1, K.oval, g + V(0, 1, 0), 3, 0.8, 22, 3.4, rgb(255, 205, 80), 0.5, 0.7, 0)
			end
		end)
	elseif job == "wind" then
		-- 大竜巻の なかから 竜が うずを まいて のぼる
		dragon(function(u)
			local a = u * math.pi * 4.6
			local w = 3 + 7 * u
			return g + V(math.cos(a) * w * f, 1 + 25 * u, math.sin(a) * w * 0.35 + 1.5)
		end, 1.15, 3.1, rgb(40, 160, 130), rgb(200, 255, 235))
		for i = 1, 6 do
			task.delay(0.08 + i * 0.09, K.zbolt, g + V(r1() * 5, 25, 1), g + V(r1() * 7, 0, 1), i % 2 == 0 and WHITE or CYAN, 9, 2.4, 0.26, 1.1)
		end
	elseif job == "oni" then
		-- 黄金の 鬼神が うしろに 立ち、太鼓の 輪が なりひびく
		spirit("oni2", b + V(-f * 3, 3.4, -5), 2.9, f, 1.1, SHADE.oni, function(u)
			return chop(u), chop(u)
		end)
		for i = 0, 6 do
			local a = math.rad(-15 + i * 35)
			task.delay(i * 0.03, K.oniDrum, b + V(-f * 3 + math.cos(a) * 13, 8 + math.sin(a) * 11, -7), 2.4, 0.95 - i * 0.03)
		end
		task.delay(0.2, function()
			for i = 0, 5 do
				task.delay(i * 0.05, K.firePillar, g + V(f * (i * 4 - 3), 0, -1.4), 21 - i * 1.6, 2.6)
			end
			K.oniTomoe(g + V(f * 5, 0.5, 1), 15, 1, { tilt = A(math.rad(-74), 0, 0), turn = 200 })
			K.toss(g + V(f * 4, 3, 0.5), 34, 0.6, rgb(255, 122, 36), NEON, 22, 16, 1.1, BALL)
		end)
	elseif Heroine.HITS[job] then
		-- 巨大な すがたが うしろに 立つ（メロディ・パピヨン・ミラー）
		spirit(Mutation.passSet(skin) and skin or job .. "2", b + V(-f * 3, 3.4, -5), 2.9, f, 1.1, SHADE[skin] or SHADE[job], function(u)
			return chop(u), 50
		end)
		task.delay(0.2, Heroine.evoFin, job, b, f)
	elseif job == "chrono" then
		-- 巨大な 時の皇帝が 針を ふりおろす
		spirit("chrono2", b + V(-f * 3, 3.4, -5), 2.9, f, 1.0, SHADE.chrono, function(u)
			return chop(u), 60
		end)
		local o = b + V(-f * 1, 4, -2.4)
		local put, ps = K.clockBlade(17)
		K.clockAnim(0.26, function(u)
			local d = 130 - 140 * u * u
			put(K.clockAim(o, f > 0 and d or 180 - d))
		end, function()
			for _, q in ps do
				H.fade(q, 0.5, {})
			end
		end)
		task.delay(0.26, function()
			for i = 0, 2 do
				task.delay(i * 0.1, K.dial, g + V(f * (4 + i * 5), 0.5, 0.6), 7 - i, 0.7, { tilt = A(math.rad(-76), 0, 0) })
			end
			K.gears(g + V(f * 8, 1, 0.4), 22, 1.8, 26, 24, 1.2)
		end)
	elseif job == "galaxy" then
		supernova(b + V(f * 1, 5, 0.6), 11, 0.3)
	elseif job == "shadow" then
		spirit("shadow2", b + V(-f * 2, 3.2, -3.5), 2.8, f, 1.0, SHADE.shadow, function(u)
			return chop(u), 40
		end, "evofx")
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
