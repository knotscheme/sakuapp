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
local SET = Shared:FindFirstChild("ItemMeshes")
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
	local src = SET and SET:FindFirstChild("items") and SET.items:FindFirstChild(name)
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
	TweenService:Create(p, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CN(at + V(0, 2.4, 0)) }):Play()
	task.delay(1.35, function()
		p:Destroy()
	end)
end

local function shards(at: Vector3, col: Color3?, n: number) -- 色なし … 虹色
	for i = 1, n do
		local x = mesh("Shard_N", not col and Color3.fromHSV(i / n, 0.75, 1) or i % 3 == 0 and WHITE or col)
		local a = i / n * math.pi * 2 + rnd()
		x.at, x.v, x.t, x.life = at, V(math.cos(a) * (13 + rnd() * 9), math.sin(a) * 13 + 9, -2 - rnd() * 6), 0, 0.5 + rnd() * 0.25
		x.k, x.rot, x.spin = 0.7 + rnd() * 0.6, A(rnd() * 6, rnd() * 6, rnd() * 6), (rnd() - 0.5) * 22
		table.insert(bits, x)
	end
end
local function ringOut(at: Vector3, col: Color3, r: number, life: number, tilt: CFrame?)
	local x = mesh("Ring_N", col)
	x.at, x.t, x.life, x.r, x.rot = at, 0, life, r, tilt or CFrame.identity
	table.insert(bits, x)
end

local function mark(id: any): any
	local m = ItemFX.marks[id]
	if not m then
		m = { icons = {} }
		ItemFX.marks[id] = m
	end
	return m
end

-- 取った 人：体が アイテムの 色に 光って、足もとから かけらが 立ちのぼる
local function glow(char: Model, root: BasePart, col: Color3?)
	local h = Instance.new("Highlight")
	h.FillColor, h.OutlineColor, h.FillTransparency, h.OutlineTransparency = col or WHITE, WHITE, 0.25, 0
	h.DepthMode, h.Adornee, h.Parent = Enum.HighlightDepthMode.Occluded, char, home()
	TweenService:Create(h, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { FillTransparency = 1, OutlineTransparency = 1 }):Play()
	task.delay(0.6, function()
		h:Destroy()
	end)
	for i = 1, 12 do
		local x = mesh("Shard_N", not col and Color3.fromHSV(i / 12, 0.75, 1) or i % 4 == 0 and WHITE or col)
		local a = i / 12 * math.pi * 2
		x.at, x.v, x.t, x.life = root.Position + V(math.cos(a) * 2.4, -2.4 - rnd() * 0.8, math.sin(a) * 1.8), V(0, 10 + rnd() * 8, 0), 0, 0.6 + rnd() * 0.3
		x.k, x.rot, x.spin, x.up = 0.55 + rnd() * 0.4, CFrame.identity, (rnd() - 0.5) * 8, true
		table.insert(bits, x)
	end
end

----------------------------------------------------------------- おちて くる
local function begin(info: any)
	local K = ItemConfig.get(info.k)
	if not K or typeof(info.pos) ~= "Vector3" then
		return
	end
	local rb = info.k == "rainbow"
	local d = { id = info.id, kind = info.k, K = K, pos = info.pos + BACK, t = 0, warn = info.warn, fall = info.fall, life = info.life, rb = rb, k = rb and 1.45 or 0.86, shake = 0, body = {}, sign = { mesh("Ring_N", K.Color), mesh("Ring_N", WHITE) } }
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
	local g = SET and SET:FindFirstChild("items") and SET.items:FindFirstChild(d.kind .. "_N")
	if g then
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
		put(d.sign[1], CN(ground), r)
		put(d.sign[2], CN(ground), r * (1 + (1 - (t * 1.4) % 1) * 0.9))
		d.sign[1].p.Transparency = 0.15 + 0.35 * (0.5 + 0.5 * math.sin(t * 12))
		d.sign[2].p.Transparency = 0.35 + 0.6 * (1 - (t * 1.4) % 1)
		d.beam.Transparency = 0.9 - 0.2 * u
	elseif d.sign[1] then
		kill(d.sign)
		d.beam:Destroy()
		d.beam = nil
		d.landed = t
		ringOut(ground, d.K.Color, d.rb and 5 or 3.4, 0.32)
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
	if m.buff then
		local col = ItemConfig.get(m.buff).Color
		m.ring = m.ring or mesh("Ring_N", col)
		m.ring.p.Color = col
		local feet = (hum and hum.HipHeight or 2) + root.Size.Y / 2
		put(m.ring, CN(root.Position - V(0, feet - 0.15, 0)), 2 + math.sin(now * 5) * 0.08)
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
		elseif x.r then
			local e = 1 - (1 - u) ^ 3
			x.p.Size = V(x.size.X * x.r * e, x.size.Y * (1 - u) * 2.4 + 0.02, x.size.Z * x.r * e)
			x.p.CFrame = CN(x.at) * x.rot
			x.p.Transparency = u * u
		elseif x.follow then
			-- 取った ものが 頭の 上へ ポンと 出る
			local root = x.follow()
			if root then
				x.at = root.Position + V(0, x.top, 0)
			end
			local k = (u < 0.25 and 1.3 * math.sin(u / 0.25 * math.pi / 2) or 1.3 - math.min(1, (u - 0.25) / 0.15) * 0.3) * (u > 0.8 and (1 - u) / 0.2 or 1)
			put(x, CN(x.at + V(0, math.min(1, u * 4) * 1.6, 0)) * A(0, math.sin(u * 6) * 0.5, 0), k * 1.05)
		else
			x.v += V(0, x.up and -4 * dt or -46 * dt, 0)
			x.at += x.v * dt
			put(x, CN(x.at) * x.rot * A(x.spin * x.t, x.spin * x.t, 0), x.k * (1 - u * u))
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
		ringOut(d.pos + V(0, 1.6, 0), d.K.Color, 2.6, 0.25, A(math.pi / 2, 0, 0))
		stop(d)
	elseif info.e == "hp" and d then
		d.shake = 1
		shards(d.pos + V(0, 2.5, 0), Color3.fromHSV(rnd(), 0.6, 1), 4)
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
			shards(at, info.k ~= "rainbow" and K.Color or nil, info.k == "rainbow" and 28 or 9)
			ringOut(at, K.Color, info.k == "rainbow" and 7 or 3.6, 0.3, A(math.pi / 2, 0, 0))
		end
		play("pop", 1.3, 0.7)
		local s = SOUND[info.k]
		play(s[1], s[2], s[3])
		if root and char then
			glow(char, root, info.k ~= "rainbow" and K.Color or nil)
			if info.k == "rainbow" then
				for i = 1, 3 do
					ringOut(root.Position - V(0, 2.6 - i * 1.4, 0), Color3.fromHSV(i / 3.5, 0.7, 1), 3 + i, 0.35 + i * 0.1)
				end
			end
			local top = Gear.headY(char) + 1.2
			mark(info.by).hush = os.clock() + 0.95 -- ポンと 出て いる 間は 小さな 印を 出さない
			if info.k ~= "rainbow" then
				local x = mesh(info.k)
				x.at, x.t, x.life, x.top = root.Position + V(0, top, 0), 0, 0.95, top
				x.follow = function()
					return root.Parent and root or nil
				end
				table.insert(bits, x)
			end
			text(root.Position + V(0, top + 2.6, 0), K.Name, K.Short, K.Color)
		end
		for _, id in info.hit or {} do
			local m = modelOf(id)
			local r = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
			if r then
				ringOut(r.Position - V(0, 2.4, 0), K.Color, 4, 0.5)
			end
		end
	elseif info.e == "block" and typeof(info.pos) == "Vector3" then
		local c = ItemConfig.get("shield").Color
		local m = modelOf(info.by)
		local r = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
		local at = r and r.Position or info.pos
		shards(at, c, 14)
		ringOut(at, c, 5, 0.3, A(math.pi / 2, 0, 0))
		play("glass", 1.5, 0.7)
	elseif info.e == "boom" and typeof(info.pos) == "Vector3" then
		-- 爆発は キャラの 奥。わと かけらだけ 手前
		local c = ItemConfig.get("bomb").Color
		for i = 1, 16 do
			local b = Instance.new("Part")
			b.Shape, b.Material, b.Color = Enum.PartType.Ball, Enum.Material.Neon, i % 3 == 0 and Color3.fromRGB(255, 226, 130) or i % 2 == 0 and c or Color3.fromRGB(232, 74, 36)
			b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch, b.CastShadow = true, false, false, false, false
			local a, far = i * 2.4, i <= 6 and 0.8 or 2.6 + rnd() * 1.6
			b.Size, b.CFrame = V(1, 1, 1), CN(info.pos + V(math.cos(a), math.sin(a), 0) * far + V(0, 0, -5))
			b.Parent = home()
			local s = i <= 6 and 7 + rnd() * 2 or 3 + rnd() * 2.5
			TweenService:Create(b, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = V(s, s, s), CFrame = b.CFrame + V(math.cos(a), math.sin(a), 0) * far }):Play()
			task.delay(0.2, function() -- おなじ ものを 2つ 同時に うごかすと 先の ほうが 止まる
				TweenService:Create(b, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = V(0.1, 0.1, 0.1), Color = Color3.fromRGB(120, 50, 40) }):Play()
			end)
			task.delay(0.52, function()
				b:Destroy()
			end)
		end
		ringOut(info.pos, c, 7, 0.4, A(math.pi / 2, 0, 0))
		shards(info.pos, c, 16)
		play("bigBoom", 1.25, 0.8)
	elseif info.e == "clear" then
		ItemFX.clear()
	end
end

return ItemFX
