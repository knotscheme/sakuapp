--!strict
-- 対戦中の アイテムの 見た目：地面の 印 → カプセルが おちる → われて 中身が ポン。ききめ中は 足もとの わ と 頭の上の 小さな 印
--  * 体を かくさない：わは 足もとだけ、印は 頭の 上、カプセルは キャラの すこし 奥
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local ItemConfig = require(Shared:WaitForChild("Config"):WaitForChild("ItemConfig"))
local Art = require(Shared:WaitForChild("Art"))
local Gear = require(Shared:WaitForChild("Gear"))
local Lang = require(Shared:WaitForChild("Lang"))
local Snd = require(Shared:WaitForChild("Snd"))

local ItemFX = {}
ItemFX.live = {} :: { [number]: any }
ItemFX.marks = {} :: { [any]: any }

local V, CN, A = Vector3.new, CFrame.new, CFrame.Angles
local WHITE = Color3.new(1, 1, 1)
local SETS = {} :: { Instance }
for _, k in { { "ItemFxMeshes", "itemfx" }, { "ItemMeshes", "items" }, { "FxMeshes", "clockfx" }, { "FxMeshes", "onifx" } } do
	local f = Shared:FindFirstChild(k[1])
	local g = f and f:FindFirstChild(k[2])
	if g then
		table.insert(SETS, g)
	end
end
local function find(name: string): Instance?
	for _, f in SETS do
		local x = f:FindFirstChild(name)
		if x then
			return x
		end
	end
	return nil
end
local BACK = V(0, 0, -1.2)
local rnd = math.random

local folder: Folder? = nil
local loop: RBXScriptConnection? = nil
local bits: { any } = {}
local step: (number) -> ()

local function home(): Folder
	if not folder or not folder.Parent then
		local f = Instance.new("Folder")
		f.Name = "HA_Items"
		f.Parent = workspace
		folder = f
	end
	if not loop then
		loop = RunService.Heartbeat:Connect(step)
	end
	return folder :: Folder
end

-- 部品と、もとの 大きさ・ずれ
local function mesh(name: string, col: Color3?): any
	local src = find(name)
	local p: BasePart
	if src then
		p = src:Clone() :: BasePart
	else
		p = Instance.new("Part")
		p.Size = Vector3.one
	end
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	if col then
		p.Color = col
	end
	p.Parent = home()
	return { p = p, size = p.Size, off = p:GetAttribute("Off") or Vector3.zero }
end
local function put(x: any, cf: CFrame, k: number)
	x.p.Size = x.size * math.max(k, 0.01)
	x.p.CFrame = cf * CN(x.off * k)
end
local function kill(list: { any })
	for _, x in list do
		x.p:Destroy()
	end
	table.clear(list)
end

local function text(at: Vector3, big: string, small: string?, col: Color3)
	local p = Instance.new("Part")
	p.Transparency, p.Size, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = 1, V(0.1, 0.1, 0.1), true, false, false, false
	p.CFrame = CN(at)
	p.Parent = home()
	local b = Instance.new("BillboardGui")
	b.Size, b.AlwaysOnTop, b.LightInfluence = UDim2.fromScale(13, 3.2), true, 0
	b.Parent = p
	for i, s in { big, small or "" } do
		local t = Instance.new("TextLabel")
		t.Size, t.Position = UDim2.fromScale(1, i == 1 and 0.56 or 0.42), UDim2.fromScale(0, i == 1 and 0 or 0.57)
		t.BackgroundTransparency, t.TextScaled, t.Text = 1, true, Lang.t(s)
		t.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy)
		t.TextColor3 = i == 1 and col:Lerp(WHITE, 0.25) or WHITE
		t.Parent = b
		local st = Instance.new("UIStroke")
		st.Thickness, st.Color = 2.5, Color3.fromRGB(20, 12, 36)
		st.Parent = t
		TweenService:Create(t, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.95), { TextTransparency = 1 }):Play()
		TweenService:Create(st, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.95), { Transparency = 1 }):Play()
	end
	TweenService:Create(p, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CN(at + V(0, 0.9, 0)) }):Play()
	task.delay(1.35, function()
		p:Destroy()
	end)
end

----------------------------------------------------------------- 部品を うごかす
-- fn(u 0〜1, t 秒) → 場所, 大きさ, すけぐあい（0 見える 〜 1 見えない）
type Fn = (number, number) -> (CFrame, number | Vector3, number)
local function add(name: string, col: Color3?, life: number, wait: number, fn: Fn)
	local x = mesh(name, col)
	x.t, x.life, x.fn = -wait, life, fn
	x.p.Transparency = 1
	table.insert(bits, x)
	return x
end
local function out(u: number): number
	return 1 - (1 - math.clamp(u, 0, 1)) ^ 3
end
local function back(u: number): number -- すこし 行きすぎて もどる
	local k = math.clamp(u, 0, 1) - 1
	return 1 + 2.7 * k ^ 3 + 1.7 * k ^ 2
end
local function tail(u: number, from: number): number -- さいごだけ きえていく
	return math.clamp((u - from) / (1 - from), 0, 1)
end
local FLAT = A(math.pi / 2, 0, 0)
local function hue(i: number, n: number): Color3
	return Color3.fromHSV((i / n) % 1, 0.55, 1)
end

-- 筆の わ：ひろがりながら まわって 細く きえる
local function wave(at: Vector3, col: Color3, r: number, life: number, tilt: CFrame?, wait: number?)
	local a, rot = rnd() * 6, tilt or CFrame.identity
	add("Stroke_N", col, life, wait or 0, function(u)
		local k = r * (0.25 + 0.75 * out(u))
		return CN(at) * rot * A(0, a + u * 2.4, 0), V(k, 1 + r * 0.3 * (1 - u), k), tail(u, 0.35)
	end)
end
-- きらっと 光る 十字の 星
local function glint(at: Vector3, col: Color3, k: number, life: number, wait: number?, v: Vector3?)
	local a, w = rnd() * 1.5, v or Vector3.zero
	add("Glint_N", col, life, wait or 0, function(u, t)
		return CN(at + w * out(u)) * A(0, 0, a + t * 1.6), k * math.sin(math.pi * math.min(1, u ^ 0.6)), 0
	end)
end
-- とびちる かけら（重さが ある）
local function toss(name: string, at: Vector3, col: Color3?, n: number, k: number, sp: number, up: number, life: number)
	for i = 1, n do
		local a = i / n * math.pi * 2 + rnd()
		local v = V(math.cos(a) * sp * (0.6 + rnd() * 0.7), math.sin(a) * sp * 0.6 + up, (rnd() - 0.7) * sp * 0.5)
		local r, w, q = V(rnd() * 6, rnd() * 6, rnd() * 6), V(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5) * 18, k * (0.6 + rnd() * 0.7)
		add(name, col or hue(i, n), life * (0.75 + rnd() * 0.4), 0, function(u, t)
			return CN(at + v * t + V(0, -34 * t * t, 0)) * A(r.X + w.X * t, r.Y + w.Y * t, r.Z + w.Z * t), q * (1 - tail(u, 0.6)), 0
		end)
	end
end
-- やわらかい 光の つぶ と まわりを てらす あかり
local function sparkle(at: Vector3, col: Color3, n: number, sp: number, light: number?)
	local p = Instance.new("Part")
	p.Transparency, p.Size, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CFrame = 1, V(1, 1, 1), true, false, false, false, CN(at)
	p.Parent = home()
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color, e.LightEmission = "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(WHITE, col), 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 0) })
	e.Speed, e.Lifetime, e.SpreadAngle, e.Drag, e.Rate = NumberRange.new(sp * 0.4, sp), NumberRange.new(0.4, 0.8), Vector2.new(180, 180), 4, 0
	e.Acceleration = V(0, 6, 0)
	e.Parent = p
	e:Emit(n)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = col, light or 14, 4
	l.Parent = p
	TweenService:Create(l, TweenInfo.new(0.5), { Brightness = 0 }):Play()
	task.delay(0.9, function()
		p:Destroy()
	end)
end

----------------------------------------------------------------- アイテムごとの エフェクト。o() … 足もと（人に ついて いく）
local GET = {} :: { [string]: (() -> Vector3, Color3) -> () }
-- 回復：みどりの 水が らせんに つつんで、十字の 光が のぼる
function GET.heal(o, c)
	for i = 0, 1 do
		add("Swirl_N", i == 0 and c or c:Lerp(WHITE, 0.55), 0.95 - i * 0.12, i * 0.1, function(u)
			local r = (2.7 - i * 0.35) * (0.6 + 0.4 * out(u * 2))
			return CN(o() + V(0, 1.6 + 2.6 * out(u), 0)) * A(0, i * 2.4 - u * 8, 0), V(r, 2.4 * out(u * 1.6), r), 0.1 + 0.9 * tail(u, 0.55)
		end)
	end
	for i = 1, 8 do
		local a, r, k = i * 2.4, 1.6 + rnd() * 1.4, 0.8 + rnd() * 0.9
		add("Plus_N", i % 3 == 0 and WHITE or c, 0.8 + rnd() * 0.3, i * 0.045, function(u)
			return CN(o() + V(math.cos(a) * r, 0.6 + 6 * out(u), math.sin(a) * r * 0.7)) * A(0, u * 3 + i, 0), k * back(u * 4) * (1 - tail(u, 0.6)), 0
		end)
	end
	wave(o() + V(0, 0.15, 0), c, 4.2, 0.5)
end
-- パワー：地面が われて 赤い 気が ふきあがる
function GET.power(o, c)
	local f = o()
	for i = 0, 1 do
		add("Crack_N", i == 0 and c or Color3.fromRGB(255, 226, 150), 1.1, 0, function(u)
			local k = (i == 0 and 5 or 3.2) * out(u * 6)
			return CN(f + V(0, 0.1 + i * 0.04, 0)) * A(0, 0.4, 0), V(k, 1, k), tail(u, 0.45)
		end)
	end
	for i, q in { { c, 3, 2.3 }, { Color3.fromRGB(255, 150, 60), 2.6, 1.7 }, { Color3.fromRGB(255, 232, 150), 2.25, 1.1 } } do
		add("Aura_N", q[1] :: Color3, 0.95, (i - 1) * 0.05, function(u, t)
			local h = (q[3] :: number) * out(u * 3) * (1 - tail(u, 0.55)) * (1 + math.sin(t * 34 + i) * 0.1)
			local r = (q[2] :: number) * (0.75 + 0.25 * out(u * 2))
			return CN(o() + V(0, 0.95 * h, 0)) * A(0, i * 0.7 + t * 1.6, 0), V(r, h, r), 0.12 + 0.88 * tail(u, 0.7)
		end)
	end
	toss("Rock", f + V(0, 0.6, 0), Color3.fromRGB(120, 96, 92), 7, 0.55, 8, 15, 0.8)
	wave(f + V(0, 0.2, 0), c, 5.4, 0.4)
end
-- スピード：風が まきついて、白い 羽が まう
function GET.speed(o, c)
	for i = 0, 2 do
		add(i == 1 and "Swirl_N" or "Wisp_N", i == 1 and c or WHITE, 0.75, i * 0.07, function(u)
			local r = 1.9 + 1.3 * out(u) + i * 0.2
			return CN(o() + V(0, 2.9, 0)) * A(0.12, i * 2.1 - u * 15, 0.1), V(r, 2.5, r), 0.05 + 0.95 * tail(u, 0.5)
		end)
	end
	for i = 1, 10 do
		local a, h, k = i * 0.63, rnd() * 3.4, 0.55 + rnd() * 0.35
		add("Feather", nil, 0.95 + rnd() * 0.35, rnd() * 0.12, function(u, t)
			local b, r = a - out(u) * 4.2, 1.4 + 3.2 * out(u)
			return CN(o() + V(math.cos(b) * r, 1.4 + h + out(u) * 1.6 - u * u * 1.8, math.sin(b) * r * 0.7)) * A(t * 2 + i, -b, 0.9 + math.sin(t * 5 + i) * 0.5), k * back(u * 5), tail(u, 0.7)
		end)
	end
	wave(o() + V(0, 0.2, 0), c, 5, 0.4)
end
-- バリア：六角の かべが あつまって ドームに なる
local DOME: { Vector3 } = {}
for i = 0, 25 do
	local y = 1 - (i + 0.5) / 26 * 2
	local r, a = math.sqrt(1 - y * y), i * 2.39996
	table.insert(DOME, V(math.cos(a) * r, y, math.sin(a) * r))
end
function GET.shield(o, c)
	for i, d in DOME do
		local w = (1 - d.Y) * 0.12
		add("Hex_N", c, 0.95, w, function(u)
			local r = 3.7 + 4.5 * (1 - out(u * 3))
			return CFrame.lookAt(o() + V(0, 3, 0) + d * r, o() + V(0, 3, 0) + d * (r + 1)) * A(0, 0, (1 - out(u * 3)) * 2), 1.02 * back(u * 3), 0.15 + 0.85 * tail(u, 0.45)
		end)
		if i % 2 == 0 then
			add("Pane_N", c, 0.4, w + 0.26, function(u)
				return CFrame.lookAt(o() + V(0, 3, 0) + d * 3.7, o() + V(0, 3, 0) + d * 5), 1, 0.45 + 0.55 * u
			end)
		end
	end
	wave(o() + V(0, 0.15, 0), c, 4.6, 0.45, nil, 0.25)
end
-- 爆弾：火花が まわりを はしる
function GET.bomb(o, c)
	for i = 1, 16 do
		local a, k = i * 0.42, 0.45 + rnd() * 0.4
		add("Glint_N", i % 3 == 0 and WHITE or c, 0.45, i * 0.025, function(u, t)
			local r = 2.5 + out(u) * 1.1
			return CN(o() + V(math.cos(a * 2) * r, 0.4 + i * 0.34 + u, math.sin(a * 2) * r * 0.6)) * A(0, 0, t * 9), k * math.sin(math.pi * u ^ 0.5) * 1.4, 0
		end)
	end
	add("Swirl_N", Color3.fromRGB(255, 190, 90), 0.6, 0, function(u)
		return CN(o() + V(0, 2.9, 0)) * A(0, -u * 8, 0), V(2.5, 2.7 * out(u * 2), 2.5), 0.1 + 0.9 * tail(u, 0.4)
	end)
	wave(o() + V(0, 0.15, 0), c, 4.4, 0.45)
end
-- 奥義チャージ：空から いなずまが おちて、体に 電気が はしる
function GET.charge(o, c)
	for i = 0, 2 do
		local x, w = (i - 1) * 0.9, i * 0.09
		for j, q in { { c, 9 }, { WHITE, 4.5 } } do
			add("Bolt_N", q[1] :: Color3, 0.34, w, function(u)
				return CN(o() + V(x, 13, -1.6 + j * 0.1)) * A(0, i * math.pi, 0), V(q[2] :: number, 26, 4) * V(1 - u * 0.5, 1, 1), u > 0.35 and u < 0.5 and 0.8 or tail(u, 0.6)
			end)
		end
	end
	for i = 1, 14 do
		local a, h, z = rnd() * 6, rnd() * 5, rnd() * 3
		add("Arc_N", i % 3 == 0 and WHITE or c, 0.13, 0.05 + i * 0.055, function()
			return CN(o() + V(math.cos(a) * 1.7, 0.5 + h, math.sin(a) * 1.5)) * A(0, -a + 1.57, z), V(2.2, 1.8, 2), 0
		end)
	end
	local f = o()
	add("Crack_N", c, 0.7, 0.05, function(u)
		local k = 4.4 * out(u * 6)
		return CN(f + V(0, 0.12, 0)), V(k, 1, k), tail(u, 0.4)
	end)
	wave(f + V(0, 0.2, 0), c, 5.6, 0.45, nil, 0.05)
	wave(f + V(0, 0.2, 0), WHITE, 4, 0.45, nil, 0.18)
end
-- スロー：つかった人の うしろに 時計。あいての 足もとにも（SLOW）
local function clock(o: () -> Vector3, c: Color3, r: number, dur: number, rot: CFrame, turn: number)
	local function a(u: number): number
		return tail(u, 1 - 0.3 / dur)
	end
	local function k(u: number): number
		return r * back(u * dur * 4)
	end
	add("Dial_N", c, dur, 0, function(u)
		return CN(o()) * rot * A(0, 0, -u * 0.5), k(u), 0.05 + a(u)
	end)
	add("Blade_N", WHITE, dur, 0, function(u)
		local q = k(u) * 0.82
		return CN(o()) * rot * A(0, 0, -turn * u) * CN(0, 0, 0.06), q, a(u)
	end)
	add("Blade_N", c:Lerp(WHITE, 0.5), dur, 0, function(u)
		local q = k(u) * 0.54
		return CN(o()) * rot * A(0, 0, -1 - turn * u / 12) * CN(0, 0, 0.04), q, a(u)
	end)
end
function GET.slow(o, c)
	clock(function()
		return o() + V(0, 3.4, -2.6)
	end, c, 4, 1, CFrame.identity, 7)
	for i = 0, 2 do
		wave(o() + V(0, 0.2, 0), i == 1 and WHITE or c, 5 + i * 3, 0.6, nil, i * 0.12)
	end
end
-- 虹色：虹の 帯が たつまきの ように のぼって、光が はじける
function GET.rainbow(o)
	for i = 0, 5 do
		add("Wisp_N", hue(i, 6), 1.15, i * 0.06, function(u)
			local r = 2.5 + i * 0.16 + 1.2 * out(u)
			return CN(o() + V(0, 1.4 + 3.6 * out(u) + i * 0.12, 0)) * A(0, i * 1.05 - u * 12, 0), V(r, 3.2 * out(u * 2), r), 0.05 + 0.95 * tail(u, 0.6)
		end)
	end
	for i = 1, 18 do
		local a = i / 18 * math.pi * 2
		glint(o() + V(0, 3, -0.6), i % 3 == 0 and WHITE or hue(i, 18), 0.9 + rnd() * 0.8, 0.7 + rnd() * 0.3, 0.12, V(math.cos(a), math.sin(a), 0) * (4.5 + rnd() * 3.5))
	end
	add("Glint_N", WHITE, 0.4, 0.05, function(u)
		return CN(o() + V(0, 3, -3)) * A(0, 0, u * 0.8), 6 * math.sin(math.pi * u ^ 0.5), 0
	end)
	for i = 1, 4 do
		wave(o() + V(0, i * 1.1 - 0.9, 0), hue(i, 4), 4 + i * 0.9, 0.6, nil, i * 0.06)
	end
end

-- カプセルが 上下に パカッと われて、ガラスが とびちる
local function crack(at: Vector3, col: Color3?, k: number)
	if col then
		for i, n in { "CapT", "CapB" } do
			local s = i == 1 and 1 or -1
			add(n, nil, 0.7, 0, function(u, t)
				return CN(at + V(s * -5 * t, s * 0.5 + (i == 1 and 17 or 4) * t - 30 * t * t, -1.5 * t)) * A(0, 0, s * t * 9), k * (1 - tail(u, 0.75)), 0
			end)
		end
	end
	toss("Chip_N", at, col and col:Lerp(WHITE, 0.4) or nil, col and 9 or 22, col and 0.5 or 0.75, col and 12 or 17, 7, 0.6)
	glint(at + V(0, 0, 1), WHITE, col and 1.7 or 3, 0.2)
end

-- 取った 人：体が アイテムの 色に 光って、アイテムごとの エフェクト
local function glow(char: Model, root: BasePart, kind: string)
	local K = ItemConfig.get(kind)
	local h = Instance.new("Highlight")
	h.FillColor, h.OutlineColor, h.FillTransparency, h.OutlineTransparency = K.Color, WHITE, 0.35, 0
	h.DepthMode, h.Adornee, h.Parent = Enum.HighlightDepthMode.Occluded, char, home()
	TweenService:Create(h, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { FillTransparency = 1, OutlineTransparency = 1 }):Play()
	task.delay(0.55, function()
		h:Destroy()
	end)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local feet = (hum and hum.HipHeight or 2) + root.Size.Y / 2
	local last = root.Position
	GET[kind](function()
		last = root.Parent and root.Position or last
		return last - V(0, feet, 0)
	end, K.Color)
	sparkle(root.Position, K.Color, 16, 22)
end

----------------------------------------------------------------- ききめ中の 印の もと
local function mark(id: any): any
	local m = ItemFX.marks[id]
	if not m then
		m = { icons = {} }
		ItemFX.marks[id] = m
	end
	return m
end

----------------------------------------------------------------- おちて くる
local function begin(info: any)
	local K = ItemConfig.get(info.k)
	if not K or typeof(info.pos) ~= "Vector3" then
		return
	end
	local rb = info.k == "rainbow"
	local d = { id = info.id, kind = info.k, K = K, pos = info.pos + BACK, t = 0, warn = info.warn, fall = info.fall, life = info.life, rb = rb, k = rb and 1.45 or 0.86, shake = 0, body = {}, sign = { mesh("Stroke_N", K.Color), mesh("Stroke_N", WHITE) } }
	local beam = Instance.new("Part")
	beam.Shape, beam.Material, beam.Color, beam.Transparency = Enum.PartType.Cylinder, Enum.Material.Neon, K.Color, 0.82
	beam.Anchored, beam.CanCollide, beam.CanQuery, beam.CanTouch, beam.CastShadow = true, false, false, false, false
	beam.Size = V(26, 0.7, 0.7)
	beam.CFrame = CN(d.pos + V(0, 13, -1)) * A(0, 0, math.pi / 2)
	beam.Parent = home()
	;(d :: any).beam = beam
	ItemFX.live[info.id] = d
end

local function build(d: any)
	d.inner = { mesh(d.kind) }
	if find(d.kind .. "_N") then
		table.insert(d.inner, mesh(d.kind .. "_N"))
	end
	if not d.rb then
		local glass = mesh("Glass_N", d.K.Color:Lerp(WHITE, 0.35))
		glass.p.Material, glass.p.Transparency = Enum.Material.SmoothPlastic, 0.72
		d.body = { mesh("Cap"), glass }
	end
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = d.K.Color, d.rb and 18 or 11, d.rb and 2.4 or 1.4
	l.Parent = d.inner[1].p
end

local function stop(d: any)
	ItemFX.live[d.id] = nil
	kill(d.sign)
	kill(d.body)
	kill(d.inner or {})
	if d.beam then
		d.beam:Destroy()
	end
end

local function drawDrop(d: any, dt: number)
	d.t += dt
	local t = d.t
	local ground = d.pos + V(0, 0.12, 0)
	local landT = d.warn + d.fall
	if t < landT then
		-- 印：わが すぼまりながら またたく
		local u = math.clamp(t / landT, 0, 1)
		local r = d.rb and 2.6 or 1.7
		put(d.sign[1], CN(ground) * A(0, t * 3, 0), r)
		put(d.sign[2], CN(ground) * A(0, -t * 2, 0), r * (1 + (1 - (t * 1.4) % 1) * 0.9))
		d.sign[1].p.Transparency = 0.15 + 0.35 * (0.5 + 0.5 * math.sin(t * 12))
		d.sign[2].p.Transparency = 0.35 + 0.6 * (1 - (t * 1.4) % 1)
		d.beam.Transparency = 0.9 - 0.2 * u
	elseif d.sign[1] then
		kill(d.sign)
		d.beam:Destroy()
		d.beam = nil
		d.landed = t
		wave(ground, d.K.Color, d.rb and 6 or 4, 0.4)
		wave(ground, WHITE, d.rb and 4 or 2.6, 0.3)
		if ItemFX.play then
			ItemFX.play("pop", d.rb and 0.7 or 1.1, 0.8)
		end
	end
	if t < d.warn then
		return
	end
	if not d.inner then
		build(d)
	end
	local h = 1.76 * d.k -- 中心の 高さ
	local y, sq = h, 1
	if t < landT then
		local u = (t - d.warn) / d.fall
		y = h + 34 * (1 - u * u)
	else
		local a = t - landT
		sq = 1 - math.exp(-a * 9) * math.cos(a * 26) * 0.22 -- ぷにっと
		y = h * sq + (a > 0.5 and math.sin((a - 0.5) * 2.4) * 0.16 or 0) + 0.1
	end
	local left = landT + d.life - t
	local on = left > ItemConfig.Blink or math.floor(left * 7) % 2 == 0
	d.shake = math.max(0, d.shake - dt * 3)
	local base = CN(d.pos + V(math.sin(t * 70) * d.shake * 0.5, y, 0)) * A(0, 0, d.rb and math.sin(t * 2) * 0.12 or 0)
	for _, x in d.body do
		x.p.Size = V(x.size.X * d.k / math.sqrt(sq), x.size.Y * d.k * sq, x.size.Z * d.k / math.sqrt(sq))
		x.p.CFrame = base * CN(x.off * d.k)
	end
	-- 中身：ゆっくり 首を ふる（うしろむきに ならない）
	local spin = d.rb and t * 1.6 or math.sin(t * 1.7) * 0.6
	for _, x in d.inner do
		put(x, base * A(0, spin, 0), d.k * (d.rb and 1 or 0.72) * (1 + d.shake * 0.12))
	end
	for _, l in { d.body, d.inner } do
		for _, x in l do
			x.p.LocalTransparencyModifier = on and 0 or 0.65
		end
	end
	if left < -1.5 then
		stop(d) -- しらせが 来なくても のこさない
	end
end

----------------------------------------------------------------- ききめ中の 印（足もとの わ・頭の 上）
local function dropMark(id: any)
	local m = ItemFX.marks[id]
	if m then
		ItemFX.marks[id] = nil
		for _, x in { m.ring and m.ring.p or false, m.bubble or false, m.gui or false } do
			if x then
				(x :: Instance):Destroy()
			end
		end
	end
end

local ORDER = { "power", "speed", "shield", "bomb" }
local function drawMark(id: any, m: any, now: number)
	local char = ItemFX.modelOf and ItemFX.modelOf(id)
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local left = m.ends and m.ends - now or 0
	if m.ends and left <= 0 then
		m.ends, m.buff = nil, nil
	end
	if root and now < (m.hush or 0) and not (m.buff or m.shield or m.bomb) then
		return
	end
	if not root or not (m.buff or m.shield or m.bomb) then
		dropMark(id)
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if m.ring and m.ringOf ~= m.buff then
		m.ring.p:Destroy()
		m.ring = nil
	end
	if m.buff then
		m.ringOf = m.buff
		local col = ItemConfig.get(m.buff).Color
		m.ring = m.ring or mesh("Stroke_N", col)
		m.ring.p.Color = col
		local feet = (hum and hum.HipHeight or 2) + root.Size.Y / 2
		put(m.ring, CN(root.Position - V(0, feet - 0.15, 0)) * A(0, now * (m.buff == "speed" and 9 or 2.5), 0), 2.3 + math.sin(now * 5) * 0.08)
		m.ring.p.Transparency = (left < 2 and math.floor(left * 8) % 2 == 1) and 0.85 or 0.2
	elseif m.ring then
		m.ring.p:Destroy()
		m.ring = nil
	end
	if m.shield then
		if not m.bubble then
			local b = Instance.new("Part")
			b.Shape, b.Material, b.Color, b.Transparency = Enum.PartType.Ball, Enum.Material.ForceField, ItemConfig.get("shield").Color, 0.35
			b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch, b.CastShadow = true, false, false, false, false
			b.Size = V(7.4, 7.4, 7.4)
			b.Parent = home()
			m.bubble = b
		end
		m.bubble.CFrame = CN(root.Position + V(0, 0.2, 0))
	elseif m.bubble then
		m.bubble:Destroy()
		m.bubble = nil
	end
	-- 頭の 上：小さな アイコンと のこり時間の 線
	if not m.gui or m.gui.Adornee ~= root then
		if m.gui then
			m.gui:Destroy()
		end
		table.clear(m.icons)
		local g = Instance.new("BillboardGui")
		g.Name, g.Size, g.AlwaysOnTop, g.LightInfluence, g.Adornee = "HA_ItemMark", UDim2.fromScale(6, 1.9), true, 0, root
		g.StudsOffsetWorldSpace = V(0, Gear.headY(char) + 3.1, 0)
		local l = Instance.new("UIListLayout")
		l.FillDirection, l.HorizontalAlignment, l.Padding = Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, UDim.new(0.02, 0)
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Parent = g
		for i, k in ORDER do
			local f = Instance.new("Frame")
			f.Size, f.BackgroundTransparency, f.LayoutOrder = UDim2.fromScale(0.3, 1), 1, i
			f.Parent = g
			local im = Instance.new("ImageLabel")
			im.Size, im.BackgroundTransparency, im.Image, im.ScaleType = UDim2.fromScale(1, 0.84), 1, (Art.Item :: any)[k], Enum.ScaleType.Fit
			im.Parent = f
			local bar = Instance.new("Frame")
			bar.Name, bar.BorderSizePixel, bar.AnchorPoint, bar.Position, bar.BackgroundColor3 = "Bar", 0, Vector2.new(0.5, 1), UDim2.fromScale(0.5, 1), ItemConfig.get(k).Color
			bar.Parent = f
			m.icons[k] = f
		end
		g.Parent = home()
		m.gui = g
	end
	m.gui.Enabled = now >= (m.hush or 0)
	for _, k in ORDER do
		local f = m.icons[k]
		local on = k == m.buff or (k == "shield" and m.shield) or (k == "bomb" and m.bomb)
		f.Visible = on and true or false
		f.Bar.Size = UDim2.fromScale(k == m.buff and 0.9 * math.clamp(left / ItemConfig.get(k).Time, 0, 1) or 0, 0.11)
	end
end

-- サーバーの 一覧（Fighters）から
function ItemFX.status(list: { any })
	local seen, now = {}, os.clock()
	for _, f in list do
		local it = not f.dead and not f.out and f.it
		if it then
			seen[f.id] = true
			local m = mark(f.id)
			m.buff = it.p and "power" or it.s and "speed" or nil
			m.ends = (it.p or it.s) and now + (it.p or it.s) or nil
			m.shield, m.bomb = it.g, it.b
			home()
		end
	end
	for id, m in ItemFX.marks do
		if not seen[id] then
			if now < (m.hush or 0) then
				m.buff, m.ends, m.shield, m.bomb = nil, nil, nil, nil
			else
				dropMark(id)
			end
		end
	end
end

----------------------------------------------------------------- まいフレーム
function step(dt: number)
	dt = math.min(dt, 0.1)
	for _, d in ItemFX.live do
		drawDrop(d, dt)
	end
	for i = #bits, 1, -1 do
		local x = bits[i]
		x.t += dt
		local u = x.t / x.life
		if u >= 1 then
			x.p:Destroy()
			bits[i] = bits[#bits]
			bits[#bits] = nil
		elseif x.t >= 0 then
			local cf, k, a = x.fn(u, x.t)
			local v = typeof(k) == "number" and V(k, k, k) or k
			v = V(math.max(v.X, 0.01), math.max(v.Y, 0.01), math.max(v.Z, 0.01))
			x.p.Size = x.size * v
			x.p.CFrame = cf * CN(x.off * v)
			x.p.Transparency = math.clamp(a, 0, 1)
		end
	end
	local now = os.clock()
	for id, m in ItemFX.marks do
		drawMark(id, m, now)
	end
	if next(ItemFX.live) == nil and #bits == 0 and next(ItemFX.marks) == nil and loop then
		loop:Disconnect()
		loop = nil
	end
end
ItemFX.step = step

function ItemFX.clear()
	for _, d in table.clone(ItemFX.live) do
		stop(d)
	end
	for id in table.clone(ItemFX.marks) do
		dropMark(id)
	end
	kill(bits)
end

-- 取った ときの 音 { 名前, 速さ, 音量 }
local SOUND = { heal = { "splash", 1.5, 0.7 }, power = { "charge", 1.1, 0.8 }, speed = { "jump", 1.3, 1.6 }, shield = { "magnet", 1.4, 0.9 }, bomb = { "click", 0.7, 1.4 }, slow = { "tick", 0.8, 1 }, charge = { "charge", 1.4, 0.9 }, rainbow = { "cheer", 1.1, 1 } }
if not Snd.Sfx["tick"] then
	SOUND.slow = { "magnet", 0.6, 1 }
end

-- サーバーからの しらせ。play(音, 速さ, 音量)、modelOf(id)
function ItemFX.on(info: any, play: (string, number?, number?) -> (), modelOf: (any) -> Model?)
	ItemFX.play, ItemFX.modelOf = play, modelOf
	local d = ItemFX.live[info.id]
	if info.e == "drop" then
		begin(info)
	elseif info.e == "end" and d then
		wave(d.pos + V(0, 1.6, 0), d.K.Color, 2.8, 0.3, FLAT)
		glint(d.pos + V(0, 1.6, 0), WHITE, 1.6, 0.3)
		stop(d)
	elseif info.e == "hp" and d then
		d.shake = 1
		toss("Chip_N", d.pos + V(0, 2.5, 0), nil, 7, 0.5, 12, 6, 0.5)
		glint(d.pos + V(0, 2.5, 2), WHITE, 3, 0.2)
		wave(d.pos + V(0, 2.5, 0), hue(rnd(), 1), 3.6, 0.3, FLAT)
		play("hit", 1.5, 0.7)
	elseif info.e == "got" then
		local K = ItemConfig.get(info.k)
		if not K then
			return
		end
		local at = d and d.pos + V(0, 1.7 * d.k, 0)
		if d then
			stop(d)
		end
		local char = modelOf(info.by)
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		at = at or root and root.Position
		if at then
			crack(at, info.k ~= "rainbow" and K.Color or nil, d and d.k or 0.86)
		end
		play("pop", 1.3, 0.7)
		local s = SOUND[info.k]
		play(s[1], s[2], s[3])
		if root and char then
			glow(char, root, info.k)
			local top = Gear.headY(char) + 1.2
			mark(info.by).hush = os.clock() + 0.95 -- ポンと 出て いる 間は 小さな 印を 出さない
			if info.k ~= "rainbow" then
				-- 取った ものが 頭の 上へ ポンと 出る
				local last = root.Position
				add(info.k, nil, 0.95, 0, function(u)
					last = root.Parent and root.Position or last
					local k = (u < 0.25 and 1.3 * math.sin(u / 0.25 * math.pi / 2) or 1.3 - math.min(1, (u - 0.25) / 0.15) * 0.3) * (u > 0.8 and (1 - u) / 0.2 or 1)
					return CN(last + V(0, top + math.min(1, u * 4) * 1.6, 0)) * A(0, math.sin(u * 6) * 0.5, 0), k * 1.05, 0
				end)
			end
			text(root.Position + V(0, top + 3.5, 0), K.Name, K.Short, K.Color)
		end
		for _, id in info.hit or {} do
			local m = modelOf(id)
			local r = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
			if r then
				local hum = (m :: Model):FindFirstChildOfClass("Humanoid")
				local y, last = (hum and hum.HipHeight or 2) + r.Size.Y / 2 - 0.2, r.Position
				clock(function()
					last = r.Parent and r.Position or last
					return last - V(0, y, 0)
				end, K.Color, 3.4, tonumber(info.dur) or 3, A(-math.pi / 2, 0, 0), 5)
			end
		end
	elseif info.e == "block" and typeof(info.pos) == "Vector3" then
		local c = ItemConfig.get("shield").Color
		local m = modelOf(info.by)
		local r = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
		local at = r and r.Position or info.pos
		-- 六角の かべが くだけちる
		for i, d in DOME do
			local spin, sp = (rnd() - 0.5) * 12, 9 + rnd() * 7
			add(i % 3 == 0 and "Pane_N" or "Hex_N", c, 0.5 + rnd() * 0.2, 0, function(u, t)
				local p = at + d * (3.6 + sp * out(u) * 0.55) - V(0, 12 * t * t, 0)
				return CFrame.lookAt(p, p + d) * A(spin * t, spin * t, 0), 0.95 * (1 - u * 0.7), (i % 3 == 0 and 0.4 or 0.05) + tail(u, 0.5)
			end)
		end
		toss("Chip_N", at, c, 10, 0.45, 15, 6, 0.5)
		wave(at, c, 6, 0.35, FLAT)
		glint(info.pos + V(0, 0, 1.5), WHITE, 2.4, 0.2)
		sparkle(at, c, 20, 30)
		play("glass", 1.5, 0.7)
	elseif info.e == "boom" and typeof(info.pos) == "Vector3" then
		-- 爆発は キャラの 奥（Z が マイナス）。わと かけらだけ 手前
		local c, at = ItemConfig.get("bomb").Color, info.pos
		add("Glint_N", Color3.fromRGB(255, 244, 200), 0.24, 0, function(u)
			return CN(at + V(0, 0, -3)) * A(0, 0, 0.4), 9 * (1 - u * 0.6), tail(u, 0.5)
		end)
		for i, q in { { 0, 0.4, 4.6, 0 }, { -3.4, 1.6, 2.7, 0.05 }, { 3.3, 2, 2.9, 0.07 }, { 0.4, 4.2, 2.6, 0.1 }, { -2.2, -1.4, 2, 0.08 }, { 2.6, -1.2, 2.1, 0.04 } } do
			local r0 = rnd() * 6
			add("Blast", nil, 0.62, q[4], function(u)
				local k = q[3] * (u < 0.3 and back(u / 0.3) or 1 - tail(u, 0.3) ^ 1.6)
				return CN(at + V(q[1] * out(u * 3), q[2] * out(u * 3) + u * 1.2, -6 - q[3])) * A(r0 + u, r0, i + u * 0.8), k, 0
			end)
		end
		for i = 1, 9 do
			local a, r, k = i * 0.7 + rnd() * 0.3, 2.6 + rnd() * 2.2, 1.1 + rnd() * 1.1
			add("Puff", nil, 0.8 + rnd() * 0.4, 0.2 + rnd() * 0.12, function(u)
				return CN(at + V(math.cos(a) * r * (0.6 + 0.6 * out(u)), math.sin(a) * r * 0.6 + 4 * u, -8.5)) * A(i, u * 1.5 + i, 0), k * back(u * 4) * (1 - tail(u, 0.45)), 0.1 + 0.5 * u
			end)
		end
		wave(at, Color3.fromRGB(255, 232, 170), 8, 0.36, FLAT)
		wave(at, c, 10, 0.5, FLAT, 0.05)
		toss("Rock", at, Color3.fromRGB(96, 70, 66), 8, 0.6, 15, 12, 0.8)
		for i = 1, 14 do
			local a = i / 14 * math.pi * 2 + rnd() * 0.3
			glint(at, i % 3 == 0 and WHITE or c, 0.7 + rnd() * 0.7, 0.55 + rnd() * 0.25, 0.04, V(math.cos(a), math.sin(a) + 0.2, 0) * (6 + rnd() * 4))
		end
		sparkle(at, c, 34, 46, 26)
		play("bigBoom", 1.25, 0.8)
	elseif info.e == "clear" then
		ItemFX.clear()
	end
end

return ItemFX
